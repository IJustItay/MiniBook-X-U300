param([switch]$VerifyOnly)
$ErrorActionPreference = 'Stop'
$pack = Join-Path $PSScriptRoot 'U300.zip'
$expected = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'U300.sha256') -Raw).Trim()
if ((Get-FileHash -LiteralPath $pack -Algorithm SHA256).Hash -ne $expected) {
    throw 'The U300 driver archive failed its checksum. Copy it again from the installation media.'
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
if ($VerifyOnly) {
    $archive = [IO.Compression.ZipFile]::OpenRead($pack)
    try {
        $infs = @($archive.Entries | Where-Object { $_.Name -like '*.inf' })
        if ($infs.Count -ne 84) { throw 'Unexpected INF count.' }
        return "Verified package with $($infs.Count) driver INF files."
    } finally { $archive.Dispose() }
}
if ($PSScriptRoot -ne (Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook')) {
    throw 'Run driver installation from the installed MiniBook tools.'
}
$processor = [Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0','ProcessorNameString','')
if ($processor -notmatch '\bU300\b') { throw 'Intel U300 CPU not detected. Driver staging was skipped.' }
$dir = Join-Path $PSScriptRoot ('Stage-' + [guid]::NewGuid().ToString('N'))
$log = Join-Path $PSScriptRoot 'Drivers.log'
$pnp = Join-Path $env:SystemRoot 'System32\pnputil.exe'
function Write-DriverLog([string]$Message) {
    "$(Get-Date -Format s)  $Message" | Out-File -FilePath $log -Append -Encoding utf8
}
function Add-DriverTree([string]$RelativeFolder) {
    $infPath = Join-Path (Join-Path $dir $RelativeFolder) '*.inf'
    Write-DriverLog "Processing $RelativeFolder"
    & $pnp /add-driver $infPath /subdirs /install 2>&1 | Out-File -FilePath $log -Encoding utf8 -Append
    $rc = $LASTEXITCODE
    Write-DriverLog "PnPUtil returned $rc"
    if ($rc -eq 259) {
        Write-DriverLog 'No matching device or a preferred driver is already installed. Check device status after restart.'
        return
    }
    if ($rc -notin @(0,3010,1641)) { return $RelativeFolder }
}
Write-DriverLog 'Starting RP11D U300 driver staging'
try {
    [IO.Compression.ZipFile]::ExtractToDirectory($pack,$dir)
    $infs = @(Get-ChildItem -LiteralPath $dir -File -Filter *.inf -Recurse)
    if ($infs.Count -ne 84) { throw 'The expanded driver list was incomplete.' }
    $issues = @()
    foreach ($tree in 'RaptorLake_System','Intel_Serial_IO','hideventfilter','ME','ISH','DTT','Gensor',
        '6_Intel_Smart_Sound_Technology','Audio','mipiCameraDrv_new','Wifi_BT','12-SD','gfx_win_101.7085') {
        $result = Add-DriverTree $tree
        if ($result) { $issues += $result }
    }
    & $pnp /scan-devices 2>&1 | Out-File -FilePath $log -Encoding utf8 -Append
    if ($issues.Count) {throw "Review these groups in Drivers.log after restart - $($issues -join ', ')"}
    Write-DriverLog 'Driver staging complete'
    'The driver packages were processed. Restart Windows and check Device Manager.'
} finally {
    # Remove only this run's uniquely named, freshly extracted working folder.
    if (Test-Path -LiteralPath $dir) {
        $actual = (Resolve-Path -LiteralPath $dir).ProviderPath
        if ((Split-Path $actual -Parent) -eq $PSScriptRoot -and (Split-Path $actual -Leaf) -match '^Stage-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $actual -Force -Recurse -ErrorAction SilentlyContinue
        }
    }
}
