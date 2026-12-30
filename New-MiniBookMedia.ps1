#Requires -Version 7.2
# Assemble a setup overlay, or a complete local ISO with the Windows ADK.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Drivers,
    [Parameter(Mandatory)][string]$Output,
    [string]$WindowsMedia,
    [string]$Oscdimg
)
$ErrorActionPreference='Stop'
if ([bool]$WindowsMedia -ne [bool]$Oscdimg) {throw 'Provide both WindowsMedia and Oscdimg for ISO creation.'}
$inputPath=(Resolve-Path -LiteralPath $Drivers).Path
$root=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
if (Test-Path -LiteralPath $root) {throw 'Choose a new output folder.'}
if ($WindowsMedia) {
    $media=(Resolve-Path -LiteralPath $WindowsMedia).Path
    $tool=(Resolve-Path -LiteralPath $Oscdimg).Path
    if ($root.StartsWith($media.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) {throw 'Place output outside Windows media.'}
    foreach ($entry in 'boot\etfsboot.com','efi\microsoft\boot\efisys.bin','sources\boot.wim','setup.exe') {
        if (!(Test-Path -LiteralPath (Join-Path $media $entry))) {throw "Missing $entry"}
    }
    if ((Test-Path -LiteralPath (Join-Path $media 'Autounattend.xml')) -or
        (Test-Path -LiteralPath (Join-Path $media 'sources\$OEM$'))) {throw 'Use unmodified Windows media.'}
}
$payload=Join-Path $root 'Media\sources\$OEM$\$$\Setup\Scripts\MiniBook'
$pack=Join-Path $payload 'U300.zip'
$inventory=Import-Csv -LiteralPath "$PSScriptRoot\bootstrap\drivers.csv"
if ($inventory.Count -ne 932) {throw 'Incomplete driver manifest.'}
if (Test-Path -LiteralPath $inputPath -PathType Leaf) {
    if ((Get-FileHash -LiteralPath $inputPath).Hash -ne '5941FB149A78B8B473252B65D24B7EC1FE6AB65A44703DE878E834F6181899D8') {
        throw 'For the original vendor ZIP, extract it first and supply the directory containing the driver files.'
    }
    $null=[IO.Directory]::CreateDirectory($payload)
    [IO.File]::Copy($inputPath,$pack)
} else {
    $index=@{}
    Get-ChildItem -LiteralPath $inputPath -File -Recurse -Force | ForEach-Object {
        $index[(Get-FileHash -LiteralPath $_.FullName).Hash]=$_.FullName
    }
    foreach ($row in $inventory) {if (!$index.ContainsKey($row.SHA256)) {throw "Missing driver content for $($row.Path)"}}
    $null=[IO.Directory]::CreateDirectory($payload)
    $z=[IO.Compression.ZipFile]::Open($pack,'Create')
    try {
        foreach ($row in $inventory) {
            if ($row.Path -match '(^/|\\|:|(^|/)\.\.(/|$))') {throw 'Unsafe driver entry'}
            $null=[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$index[$row.SHA256],$row.Path,[IO.Compression.CompressionLevel]::Fastest)
        }
    } finally {$z.Dispose()}
}
$z=[IO.Compression.ZipFile]::OpenRead($pack)
try {
    $expected=@{}
    foreach ($row in $inventory) {$expected[$row.Path]=$row.SHA256}
    foreach ($e in $z.Entries) {
        if (!$e.Name) {continue}
        $stream=$e.Open()
        try {$digest=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream))} finally {$stream.Dispose()}
        $name=$e.FullName.Replace('\','/')
        if ($expected[$name] -ne $digest) {throw "Driver verification failed for $name"}
        $expected.Remove($name)
    }
    if ($expected.Count) {throw 'Incomplete driver package.'}
} finally {$z.Dispose()}
(Get-FileHash -LiteralPath $pack).Hash | Set-Content -LiteralPath "$payload\U300.sha256" -Encoding ascii
Copy-Item -LiteralPath "$PSScriptRoot\v6\Autounattend.xml" -Destination "$root\Media"
foreach ($name in 'Apps.ps1','BootCheck.ps1','Control.ps1','Display.ps1','Drivers.ps1','Power.ps1','Privacy.ps1','Setup.ps1','Start here.txt') {
    Copy-Item -LiteralPath "$PSScriptRoot\v6\Files\$name" -Destination $payload
}
foreach ($name in 'RunSetup.cmd','MiniBook Control.cmd') {Copy-Item -LiteralPath "$PSScriptRoot\bootstrap\$name" -Destination $payload}
foreach ($name in 'Dual boot.txt','MiniBook-CachyOS-GNOME.zip') {Copy-Item -LiteralPath "$PSScriptRoot\$name" -Destination $payload}
& "$payload\Drivers.ps1" -VerifyOnly
if (!$WindowsMedia) {Write-Output "Setup overlay ready in $root\Media";return}
& "$env:SystemRoot\System32\robocopy.exe" $media "$root\Media" /E /XJ /R:1 /W:1 /NFL /NDL /NP
if ($LASTEXITCODE -ge 8) {throw 'Windows media copy failed.'}
$boot="-bootdata:2#p0,e,b$root\Media\boot\etfsboot.com#pEF,e,b$root\Media\efi\microsoft\boot\efisys.bin"
& $tool -m -o -u2 -udfver102 -lMINIBOOK6 $boot "$root\Media" "$root\MiniBook-v6.iso"
if ($LASTEXITCODE -ne 0) {throw 'Oscdimg failed.'}
Get-FileHash -LiteralPath "$root\MiniBook-v6.iso"
