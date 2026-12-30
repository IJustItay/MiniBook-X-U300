# PowerShell 7. Only for the original, byte-identical v3 UDF 1.02 media.
# Keep the boot records, Windows images and all other content intact.
$ErrorActionPreference='Stop'
$base=Join-Path (Split-Path $PSScriptRoot) 'MiniBook-X-U300-Win11-26H2-en-US'
$src="$base-v3.iso"
$dest="$base-v6.iso"
$expected='198EF0059CBE592BA57AA1B3534D5710BAA6AD4E1902A87016D3A41F2F9A07ED'
$entries=@{1291='Autounattend.xml';2287='Files\Control.ps1';2288='Files\Display.ps1';
    2290='Files\Drivers.ps1';2297='Files\Setup.ps1';2298='Files\Start here.txt'}
function Get-DescriptorCrc([byte[]]$b) {
    $crc=0
    $end=16+[BitConverter]::ToUInt16($b,10)
    for ($i=16;$i -lt $end;$i++) {
        $crc=$crc -bxor ([int]$b[$i] -shl 8)
        for ($k=0;$k -lt 8;$k++) {
            if ($crc -band 32768) {$crc=(($crc -shl 1) -bxor 0x1021) -band 65535}
            else {$crc=($crc -shl 1) -band 65535}
        }
    }
    [uint16]$crc
}
function Get-TagSum([byte[]]$b) {
    $sum=0
    for ($i=0;$i -lt 16;$i++) { if ($i -ne 4) {$sum+=$b[$i]} }
    [byte]($sum -band 255)
}
if (Test-Path -LiteralPath $dest) { throw "Already exists: $dest" }
$source=[IO.File]::OpenRead($src)
try {
    if ((Get-FileHash -InputStream $source).Hash -ne $expected) {throw 'Wrong base image'}
    $changes=@{}
    # Grow the last partition immediately before its backup anchor.
    $anchor=5088731
    $next=$anchor
    $append=[IO.MemoryStream]::new()
    foreach ($lba in ($entries.Keys | Sort-Object)) {
        $header=[byte[]]::new(2048)
        $source.Position=$lba*2048L
        if ($source.Read($header,0,2048) -ne 2048) {throw 'Short descriptor'}
        $old=[BitConverter]::ToInt64($header,56)
        $blocks=[BitConverter]::ToInt64($header,64)
        $dataLba=304+[BitConverter]::ToUInt32($header,236)
        if ([BitConverter]::ToUInt16($header,0) -ne 261 -or
            [BitConverter]::ToUInt16($header,10) -ne 224 -or
            [BitConverter]::ToUInt32($header,12) -ne ($lba-304) -or
            [BitConverter]::ToUInt32($header,172) -ne 8 -or
            [BitConverter]::ToUInt32($header,232) -ne $old -or
            [BitConverter]::ToUInt16($header,8) -ne (Get-DescriptorCrc $header) -or
            $header[4] -ne (Get-TagSum $header)) {throw "Unexpected file entry at $lba"}
        $file=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $entries[$lba]))
        $used=[long][Math]::Ceiling($file.Length/2048)
        if (!$used -or $used -gt 256) {throw 'Invalid replacement length'}
        if ($used -gt $blocks) {
            [BitConverter]::GetBytes([int]($next-304)).CopyTo($header,236)
            $pad=[byte[]]::new($used*2048)
            $file.CopyTo($pad,0)
            $append.Write($pad,0,$pad.Length)
            $next+=$used
        }
        [BitConverter]::GetBytes($used).CopyTo($header,64)
        [BitConverter]::GetBytes([long]$file.Length).CopyTo($header,56)
        [BitConverter]::GetBytes([int]$file.Length).CopyTo($header,232)
        [BitConverter]::GetBytes((Get-DescriptorCrc $header)).CopyTo($header,8)
        $header[4]=Get-TagSum $header
        $data=[byte[]]::new($blocks*2048)
        if ($used -le $blocks) {$file.CopyTo($data,0)}
        $changes.Add($lba*2048L,$header)
        $changes.Add($dataLba*2048L,$data)
    }
    # Keep the ISO bridge size and both copies of the UDF partition
    # descriptor in sync with the logical volume and relocated final anchor.
    foreach ($lba in 16,259,273,277,$anchor) {
        $block=[byte[]]::new(2048)
        $source.Position=$lba*2048L
        if ($source.Read($block,0,2048) -ne 2048) {throw 'Short volume descriptor'}
        if ($lba -eq 16) {
            if ([BitConverter]::ToUInt32($block,80) -ne $anchor+1) {throw 'Wrong volume size'}
            $size=[BitConverter]::GetBytes([int]($next+1))
            $size.CopyTo($block,80)
            [Array]::Reverse($size)
            $size.CopyTo($block,84)
        } else {
            if ([BitConverter]::ToUInt16($block,8) -ne (Get-DescriptorCrc $block) -or
                [BitConverter]::ToUInt32($block,12) -ne $lba -or $block[4] -ne (Get-TagSum $block)) {throw "Invalid tag $lba"}
            if ($lba -eq $anchor) {
                [BitConverter]::GetBytes([int]$next).CopyTo($block,12)
            } else {
                $field=if ($lba -eq 273) {84} else {192}
                if ([BitConverter]::ToUInt32($block,$field) -ne ($anchor+1-304)) {throw 'Unexpected partition length'}
                [BitConverter]::GetBytes([int]($next+1-304)).CopyTo($block,$field)
            }
            [BitConverter]::GetBytes((Get-DescriptorCrc $block)).CopyTo($block,8)
            $block[4]=Get-TagSum $block
        }
        $changes.Add($lba*2048L,$block)
    }
    $part=$dest+'.partial'
    $out=[IO.File]::Open($part,'CreateNew','Write','None')
    try {
        $source.Position=0
        $buf=[byte[]]::new(4MB)
        foreach ($offset in ($changes.Keys | Sort-Object)) {
            if ($source.Position -gt $offset) { throw 'Overlapping files' }
            while ($source.Position -lt $offset) {
                $read=$source.Read($buf,0,[int][Math]::Min(4MB,[long]($offset-$source.Position)))
                if (!$read) {throw 'Short input'}
                $out.Write($buf,0,$read)
            }
            $span=$changes[$offset]
            if ($offset -eq $anchor*2048L) {
                $append.Position=0
                $append.CopyTo($out)
            }
            $out.Write($span,0,$span.Length)
            $source.Position+=$span.Length
        }
        $source.CopyTo($out,4MB)
        if ($out.Length -ne ($source.Length+$append.Length)) {throw 'Incorrect output size'}
    } finally {$out.Dispose()}
    [IO.File]::Move($part,$dest)
    (Get-FileHash -LiteralPath $dest).Hash
} finally {$source.Dispose()}
