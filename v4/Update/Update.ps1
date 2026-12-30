param([switch]$CheckOnly,[switch]$Apply)
$ErrorActionPreference='Stop'
$target=Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook'
$payload=Join-Path $PSScriptRoot 'Files'
$old=@{
    'Control.ps1'='C45B07CFE0D3BE10ACED042F5FA91FBADA730D545AC1649724DF3505F7A8B905'
    'Display.ps1'='4A36932EC264E333E35D33585C45D296560FB550353F1550780EB411453AB7DF'
    'Drivers.ps1'='6811F4A0228514036C992F22BA755F47EBE7328F821C688A84A5CBDB94C43237'
}
$new=@{
    'Drivers.ps1'='AC352174DD31041113D670825D76D48CEDA656F87F1266026CEBB5CFC6388A48'
    'Display.ps1'='0BA433F4714CF436266649E367E4BCA0CF5F23010FD66847822451F4FDB8E1B8'
    'Control.ps1'='7BB29092111764F03AEE2ACE50C01459676D1EA8860A887F59102E62958ABCA0'
    'Start here v4.txt'='2335DF80156776CB9CA1BB402F46E872DF704B6E6EBE5EBF05E83CC93E10798D'
}
function Test-File([string]$Dir,[string]$Name,[string]$Expected) {
    $p=Join-Path $Dir $Name
    if (!(Test-Path -LiteralPath $p -PathType Leaf)) { throw "Missing $Name. No matching installation or incomplete update." }
    if ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unexpected file link - $Name" }
    if ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $Expected) {throw "Unexpected version of $Name."}
}
foreach ($n in $new.Keys) {Test-File $payload $n $new[$n]}
$cpu=[Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0','ProcessorNameString','')
if ($cpu -notmatch '\bU300\b') {throw 'This update is only for the MiniBook X U300.'}

foreach ($level in 'Setup','Setup\Scripts','Setup\Scripts\MiniBook') {
    $p=Join-Path $env:SystemRoot $level
    if (!(Test-Path -LiteralPath $p -PathType Container) -or ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'This update requires the previous MiniBook installation.'
    }
}
if ((Get-FileHash -LiteralPath (Join-Path $target 'Control.ps1')).Hash -eq $new['Control.ps1']) {
    foreach ($n in $old.Keys) { Test-File $target $n $new[$n] }
    'MiniBook Control v4 already installed.'
    return
}
foreach ($n in $old.Keys) { Test-File $target $n $old[$n] }
foreach ($n in $new.Keys) {
    if (!$old.ContainsKey($n) -and (Test-Path -LiteralPath (Join-Path $target $n))) {throw "Already present - $n"}
}
if ($CheckOnly) { 'Verified v4 files and matching v3 installation.'; return }
if (![Environment]::Is64BitProcess -or !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Right-click Update.cmd and choose Run as administrator.'
}
if (!$Apply) {
    Write-Host 'Close MiniBook Control. This updates the display controls, driver helper and guide.'
    Write-Host 'Your sign-in, drivers, power and privacy settings stay unchanged.'
    if ((Read-Host 'Type Y to continue or press Enter to cancel') -ne 'Y') { return }
}
$backup=Join-Path $target ('Backup-before-v4-'+[guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $backup
foreach ($n in $old.Keys) {
    [IO.File]::Copy((Join-Path $target $n),(Join-Path $backup $n))
    Test-File $backup $n $old[$n]
}
$done=@()
try {
    foreach ($n in 'Start here v4.txt','Drivers.ps1','Display.ps1','Control.ps1') {
        if ($old.ContainsKey($n) -and $old[$n] -eq $new[$n]) {continue}
        $dest=Join-Path $target $n
        $tmp=Join-Path $target ([guid]::NewGuid().ToString('N')+'.tmp')
        [IO.File]::Copy((Join-Path $payload $n),$tmp)
        Test-File $target (Split-Path $tmp -Leaf) $new[$n]
        if ($old.ContainsKey($n)) {
            [IO.File]::Replace($tmp,$dest,(Join-Path $backup ($n+'.previous')))
        } else { [IO.File]::Move($tmp,$dest) }
        $done+=$n
        Test-File $target $n $new[$n]
    }
} catch {
    $reason=$_.Exception.Message
    foreach ($n in $done) {
        $dest=Join-Path $target $n
        if ($old.ContainsKey($n)) { [IO.File]::Copy((Join-Path $backup $n),$dest,$true) }
        elseif ((Get-FileHash -LiteralPath $dest).Hash -eq $new[$n]) { Remove-Item -LiteralPath $dest -Force }
    }
    throw "Could not update the controls. $reason  Backup folder - $backup"
}
Write-Host "Previous controls saved in $backup"
Write-Host 'Done. Reopen MiniBook Control from the desktop or Start menu.'

