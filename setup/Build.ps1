#Requires -Version 5.1
# Windows PowerShell, STA. No elevation, driver installation or disk formatting.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Output,[string]$Iso,[string]$Drivers,
      [hashtable]$Status,[switch]$SourcesOnly,[string]$Options='',[switch]$OverlayTest)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root=Split-Path $PSScriptRoot
. "$PSScriptRoot\Options.ps1"
$config=Read-Options $Options
$isoHash='BD4307DF32BC8AF33B39CCECB1174AEB345386630F89A2B86C7A4E36B55EA650'
$vendorHash='1EDF945D3B489B2FAC0E234E9FB60C10F0703103D28543B243B3B12BB9ACEB5E'
$packHash='5941FB149A78B8B473252B65D24B7EC1FE6AB65A44703DE878E834F6181899D8'
$page='https://www.microsoft.com/en-us/software-download/windows11'
$pcCode='XZePR5JZwEj1x9woIKhkO568B7AKp7RJayzk'
$downloads=Join-Path $env:USERPROFILE 'Downloads'
$key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$special=(Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
if ($special) {$downloads=[Environment]::ExpandEnvironmentVariables($special)}
function Report([string]$Text,[int]$Percent=-1) {
    if ($null -ne $Status) {
        $Status.Message=$Text
        $Status.Percent=$Percent
        if ($Status.Cancel) {throw 'Cancelled.'}
    } elseif ($Percent -le 0 -or $Percent -eq 100) {Write-Host $Text}
}
function Check-File([string]$Path,[string[]]$Hashes) {
    if (![IO.File]::Exists($Path)) {throw "File not found. Choose $Path again."}
    Report ('Verifying SHA-256 of '+[IO.Path]::GetFileName($Path))
    $hash=(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    if ($hash -notin $Hashes) {throw "Unexpected SHA-256 for $Path. Use original Windows 11 26H2 English (US) x64 media and the July 2026 RP11D driver ZIP."}
    return $hash
}
function Require-Link([uri]$Link,[string]$Kind) {
    $allowed=if ($Kind -eq 'Windows') {'^(software\.download\.prss|software-download|download|software\.download)\.microsoft\.com$'} else {'^[a-z0-9.-]+\.pcloud\.com$'}
    if (!$Link.IsAbsoluteUri -or $Link.Scheme -ne 'https' -or !$Link.IsDefaultPort -or $Link.UserInfo -or $Link.Host -notmatch $allowed) {
        throw "Unexpected $Kind download host."
    }
}
function Get-WindowsLink {
    $html=(Invoke-WebRequest -UseBasicParsing -Uri $page -TimeoutSec 25).Content
    $edition=[regex]::Match($html,'<option value="(\d+)">Windows 11 \(multi-edition ISO for x64 devices\)').Groups[1].Value
    if (!$edition -or !$html.Contains($isoHash)) {throw 'Windows release changed.'}
    $api='https://www.microsoft.com/software-download-connector/api/'
    $q='profile=606624d44113&Locale=en-us&sessionID='+[guid]::NewGuid()
    $headers=@{Referer=$page}
    $data=Invoke-RestMethod -Uri ($api+'getskuinformationbyproductedition?'+$q+'&ProductEditionId='+$edition) -Headers $headers -TimeoutSec 25
    $sku=($data.Skus | Where-Object Language -eq 'English' | Select-Object -First 1).Id
    if ($sku -notmatch '^\d+$') {throw 'Choose the ISO in your browser.'}
    $result=Invoke-RestMethod -Uri ($api+'GetProductDownloadLinksBySku?'+$q+'&SKU='+$sku) -Headers $headers -TimeoutSec 25
    $option=$result.ProductDownloadOptions | Where-Object {$_.Uri -match '(?i)x64.*\.iso(\?|$)|\.iso(\?|$)' -and $_.Uri -notmatch 'arm64|x86'} | Select-Object -First 1
    if (!$option.Uri) {throw 'Microsoft requires a browser confirmation.'}
    Require-Link $option.Uri Windows
    return $option.Uri
}
function Get-DriverLink {
    $info=Invoke-RestMethod -Uri ("https://api.pcloud.com/getpublinkdownload?code="+$pcCode) -TimeoutSec 30
    if ($info.result -ne 0 -or !$info.hosts -or !$info.path) {throw 'pCloud link unavailable. Browse to the original RP11D driver ZIP.'}
    $link='https://'+$info.hosts[0]+$info.path
    Require-Link $link Drivers
    return $link
}
function Save-Download([uri]$Link,[string]$Kind,[string]$Name,[string]$Expected) {
    Require-Link $Link $Kind
    $part=$Name+'.'+[guid]::NewGuid().ToString('N')+'.part'
    Report "Connecting to $Kind download..."
    $request=[Net.HttpWebRequest]::Create($Link)
    $request.AllowAutoRedirect=$false
    $request.Timeout=45000
    $request.ReadWriteTimeout=60000
    try {
        $response=$request.GetResponse()
        try {
            $limit=if ($Kind -eq 'Windows') {12GB} else {2GB}
            if ([int]$response.StatusCode -ne 200 -or $response.ContentLength -gt $limit) {throw "Invalid $Kind response."}
            $src=$response.GetResponseStream()
            $file=[IO.File]::Open($part,'CreateNew','Write','None')
            try {
                $buf=[byte[]]::new(1MB)
                $last=0
                while (($n=$src.Read($buf,0,$buf.Length)) -gt 0) {
                    $file.Write($buf,0,$n)
                    if ($file.Position -gt $limit) {throw 'Unexpected download size.'}
                    if ($file.Position-$last -gt 2MB) {
                        $last=$file.Position
                        $pct=if ($response.ContentLength -gt 0) {[int](100*$last/$response.ContentLength)} else {-1}
                        Report ("Downloading $Kind   /   {0:N0} MB" -f ($last/1MB)) $pct
                    }
                }
            } finally {$file.Dispose();$src.Dispose()}
        } finally {$response.Dispose()}
        $null=Check-File $part $Expected
        [IO.File]::Move($part,$Name)
    } finally {if ([IO.File]::Exists($part)) {[IO.File]::Delete($part)}}
}
function Wait-WindowsFile {
    if ($null -eq $Status) {throw "Microsoft requests browser confirmation. Download the English (US) x64 ISO at $page and use -Iso."}
    $Status.Waiting=$true
    try {
        $start=[DateTime]::UtcNow.AddMinutes(-1)
        Report 'In your browser choose the x64 ISO, English (United States), then 64-bit Download. Waiting for the ISO in Downloads. You can also browse below.'
        Start-Process -FilePath $page
        while (!$Status.Cancel) {
            if ($Status.Picked) {return $Status.Picked}
            $found=Get-ChildItem -LiteralPath $downloads -Filter '*.iso' -File -ErrorAction SilentlyContinue |
                Where-Object {$_.LastWriteTimeUtc -ge $start -and $_.Name -match '^Win(dows)?11.*(x64|en-us)' -and $_.Length -gt 4GB} |
                Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
            if ($found) {
                try {$probe=[IO.File]::Open($found.FullName,'Open','Read','None');$probe.Dispose();return $found.FullName} catch {}
            }
            Start-Sleep -Milliseconds 1500
        }
        throw 'Cancelled.'
    } finally {$Status.Waiting=$false}
}
function Resolve-Input([string]$Selection,[string]$Kind,[string]$Name,[string[]]$Hashes) {
    $path=Join-Path $cache $Name
    if (!$Selection) {
        foreach ($candidate in $path,(Join-Path $downloads $Name)) {
            if ([IO.File]::Exists($candidate)) {$Selection=$candidate;break}
        }
    }
    if ($Selection -and $Selection -notmatch '^https://') {
        $path=(Resolve-Path -LiteralPath $Selection).Path
    } else {
        if ([IO.File]::Exists($path)) {throw "A cached file exists at $path. Choose it directly or use another output folder."}
        if ($Selection) {$link=$Selection}
        elseif ($Kind -eq 'Drivers') {$link=Get-DriverLink}
        else {
            Report 'Checking Microsoft for Windows 11 English (US) x64...'
            try {$link=Get-WindowsLink} catch { $link=$null;$path=Wait-WindowsFile }
        }
        if ($link) {
            Save-Download $link $Kind $path $Hashes[0]
            return $path
        }
    }
    $null=Check-File $path $Hashes
    return $path
}
function New-Overlay([string]$Destination,[string]$Archive) {
    $payload=Join-Path $Destination 'sources\$OEM$\$$\Setup\Scripts\MiniBook'
    $null=[IO.Directory]::CreateDirectory($payload)
    $target=Join-Path $payload 'U300.zip'
    $manifest=Import-Csv -LiteralPath "$root\bootstrap\drivers.csv"
    Report 'Checking and packing 932 driver files...'
    [MiniBookMedia]::Pack($Archive,$target,$manifest.Path,$manifest.SHA256,{param($n) Report "Preparing verified drivers   /   $n%" $n})
    (Get-FileHash -LiteralPath $target).Hash | Set-Content -LiteralPath "$payload\U300.sha256" -Encoding ascii
    Copy-Item -LiteralPath "$root\v6\Autounattend.xml" -Destination $Destination
    foreach ($n in 'Control.ps1','Drivers.ps1','Power.ps1','Display.ps1','Apps.ps1','Privacy.ps1','BootCheck.ps1','Setup.ps1','Start here.txt') {
        Copy-Item -LiteralPath "$root\v6\Files\$n" -Destination $payload
    }
    foreach ($n in 'MiniBook Control.cmd','RunSetup.cmd') {Copy-Item -LiteralPath "$root\bootstrap\$n" -Destination $payload}
    foreach ($n in 'Dual boot.txt','MiniBook-CachyOS-GNOME.zip') {Copy-Item -LiteralPath "$root\$n" -Destination $payload}
    Add-Dashboard $Destination $payload $config
    $null=& "$payload\Drivers.ps1" -VerifyOnly
}
function Copy-Installer([string]$Source,[string]$Destination) {
    if ((Test-Path -LiteralPath (Join-Path $Source 'Autounattend.xml')) -or (Test-Path -LiteralPath (Join-Path $Source 'sources\$OEM$'))) {throw 'Expected original Microsoft media.'}
    Report 'Copying Windows setup files...'
    & "$env:SystemRoot\System32\robocopy.exe" ($Source.TrimEnd('\')+'\.') $Destination /E /XJ /R:1 /W:1 /NFL /NDL /NP /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) {throw 'Could not copy the Windows files. Check free space.'}
    foreach ($n in 'boot\etfsboot.com','efi\microsoft\boot\efisys.bin','efi\boot\bootx64.efi','sources\boot.wim','sources\install.wim','setup.exe') {
        if (![IO.File]::Exists((Join-Path $Destination $n))) {throw "Missing Windows media file $n"}
    }
}
function Build {
    $outputDir=[IO.Path]::GetFullPath($Output)
    $drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($outputDir))
    if ($drive.DriveType -ne 'Fixed' -or $drive.DriveFormat -eq 'FAT32') {throw 'Choose a folder on an internal NTFS drive.'}
    if (!$SourcesOnly -and $drive.AvailableFreeSpace -lt 36GB) {throw 'Allow 36 GB of free space for the image, downloads and temporary files.'}
    $cache=Join-Path $outputDir 'Downloads'
    $null=[IO.Directory]::CreateDirectory($cache)
    if ($config.MediaHash) {
        if (!$Iso -or ![IO.File]::Exists($Iso)) {throw 'Select a local Microsoft ISO for the alternate build.'}
        $isoPath=(Resolve-Path -LiteralPath $Iso).Path
        Report 'Checking alternate media against your Microsoft SHA-256...'
        if ((Get-FileHash -LiteralPath $isoPath).Hash -ne $config.MediaHash) {throw 'Alternate Windows ISO hash mismatch.'}
    } else {$isoPath=Resolve-Input $Iso Windows 'Windows11_Client_x64_en-us_26300_9457.iso' @($isoHash)}
    $zipPath=Resolve-Input $Drivers Drivers 'MiniBook_RP11D_U300_DriverPackage_20260720.zip' @($vendorHash,$packHash)
    if ($SourcesOnly) {return @($isoPath,$zipPath)}
    Add-Type -Path "$PSScriptRoot\Media.cs" -ReferencedAssemblies System.Core,System.IO.Compression,System.IO.Compression.FileSystem,Microsoft.CSharp
    $name='MiniBook-U300-v7-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.iso'
    $dest=Join-Path $outputDir $name
    $work=Join-Path $outputDir ('MiniBook-build-'+[guid]::NewGuid().ToString('N'))
    $folder=Join-Path $work 'Media'
    $null=New-Item -ItemType Directory -Path $work
    try {
        Report 'Opening Windows ISO read-only...'
        $mounted=$false
        try {
            $disk=Get-DiskImage -ImagePath $isoPath
            if (!$disk.Attached) {
                $disk=Mount-DiskImage -ImagePath $isoPath -Access ReadOnly -PassThru
                $mounted=$true
            }
            $letter=($disk|Get-Volume).DriveLetter
            if (!$letter) {throw 'The Windows ISO needs a drive letter.'}
            Copy-Installer ($letter+':\') $folder
        } finally {if ($mounted) {Dismount-DiskImage -ImagePath $isoPath | Out-Null}}
        New-Overlay $folder $zipPath
        Report 'Creating bootable ISO...'
        $part=Join-Path $work 'image.partial'
        [MiniBookMedia]::WriteImage($folder,$part,{param($n) Report "Writing bootable ISO   /   $n%" $n})
        Report 'Checking boot entries and calculating the ISO checksum...'
        [MiniBookMedia]::CheckBootCatalog($part)
        $hash=(Get-FileHash -LiteralPath $part).Hash
        Report 'Saving ISO and checksum...'
        [IO.File]::Move($part,$dest)
        [IO.File]::WriteAllText($dest+'.sha256',($hash+'  '+$name))
        return $dest
    } finally {
        [GC]::Collect()
        [GC]::WaitForPendingFinalizers()
        $actual=(Resolve-Path -LiteralPath $work).Path
        if ($actual -eq $work -and (Split-Path $actual -Leaf) -match '^MiniBook-build-[a-f0-9]{32}$' -and
            !((Get-Item -LiteralPath $work).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
if (!$OverlayTest) {Build}
