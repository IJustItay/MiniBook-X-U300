#Requires -Version 5.1
[CmdletBinding(DefaultParameterSetName='Check')]
param([Parameter(ParameterSetName='Check')][switch]$CheckOnly,
      [Parameter(ParameterSetName='Stage',Mandatory)][string]$StageOnly,
      [Parameter(ParameterSetName='Apply',Mandatory)][switch]$Apply)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$target=Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook'
$files=@{
    'v6\Files\Control.ps1'='A0C742FAB948F95869E57EC302EC72D34108DFB3A361EA2513F8D4F099441BBF'
    'v6\Files\Power.ps1'='14936EE7ADE126DD44ECE7EF51838294368500FE31D66E71A003BC7215EA0B24'
    'v6\Files\Privacy.ps1'='3CEAEF3B1AC1B38346489BC3D0C80C88FDE6D0DA8651FF8AAE30AB3EABB09239'
    'v6\Files\BootCheck.ps1'='C3CAA63D14A03F4EC9DD7DBCB83560B14A50D3B39C5BC01B6EC3E1EDA0CCCA35'
    'v6\Files\Display.ps1'='B638CB93406093EAEAAB14AF5EF33776EFFF31E0CDECA0C6E5F3B650DA8184E9'
    'v6\Files\Apps.ps1'='F232AA24B08BE84C5B5FEC16D17979CAA12EA1AC29669B1F9CDA677FF77E616E'
    'bootstrap\MiniBook Control.cmd'='6AC909D8B2F2598E727C64C09255D67360CA181EBEECC8045E2ED13824F3725E'
    'Dual boot.txt'='25BB3F814CB8691B052F3AE0600353FADF31C17654FAD2F1E34328E794308829'
    'MiniBook-CachyOS-GNOME.zip'='670E0673A405C4A9ED752631392793CAC7B6B39694794CF8AD9E58F5EEB1A64A'
    'setup\Standalone.txt'='E1B7988673D3F7D9875D965953D7647C4CA2D04DAE5AA25D61D599922583C4BA'
    'v6\Update\Update.ps1'='B383B9A82E2EEBC257A42C0E30B3A6425F68DE38EF9F9BCA9701E6285CBA6CDB'
}
function Check-Hash($Path,$Expected) {
    if ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint -or
        (Get-FileHash -LiteralPath $Path).Hash -ne $Expected) {throw "Unexpected file. Check the setup ZIP and $Path"}
}
foreach ($p in $files.Keys) {Check-Hash (Join-Path $root $p) $files[$p]}
# Keep the released Control payload unchanged for full installations.
$control=[IO.File]::ReadAllText("$root\v6\Files\Control.ps1").Replace('function Update-Panel {',
    'function Update-Panel { $controls.Repair.Visibility="Collapsed";')
function Copy-Standalone($Dir,[bool]$Write) {
    foreach ($p in $files.Keys) {
        $name=Split-Path $p -Leaf
        if ($name -eq 'Update.ps1') {continue}
        if ($name -eq 'Standalone.txt') {$name='Start here.txt'}
        $path=Join-Path $Dir $name
        if ($name -eq 'Control.ps1') {
            if ($Write) {[IO.File]::WriteAllText($path,$control,[Text.Encoding]::UTF8)}
            if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint -or
                [IO.File]::ReadAllText($path) -cne $control) {throw 'Unexpected Control version.'}
        } else {
            if ($Write) {[IO.File]::Copy((Join-Path $root $p),$path)}
            Check-Hash $path $files[$p]
        }
    }
}
if ($StageOnly) {
    if (![IO.Path]::IsPathRooted($StageOnly)) {throw 'Use an absolute staging path.'}
    $null=New-Item -ItemType Directory -Path $StageOnly
    Copy-Standalone $StageOnly $true
    return
}
$system=Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
$cpu=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString
if ($system.SystemManufacturer -notlike 'CHUWI*' -or $system.SystemProductName.Trim() -ne 'MiniBook X' -or
    $cpu -notmatch '\bU300\b' -or ![Environment]::Is64BitProcess -or [Environment]::OSVersion.Version.Build -lt 22000) {
    throw 'Control requires a CHUWI MiniBook X U300 running Windows 11 x64.'
}
if ($Apply -and !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Administrator approval is required.'
}
foreach ($level in 'Setup','Setup\Scripts','Setup\Scripts\MiniBook') {
    $path=Join-Path $env:SystemRoot $level
    if (Test-Path -LiteralPath $path) {
        $item=Get-Item -LiteralPath $path -Force
        if (!$item.PSIsContainer -or $item.Attributes -band [IO.FileAttributes]::ReparsePoint) {throw "Unexpected folder at $path"}
    }
}
if (Test-Path -LiteralPath $target) {
    if (Test-Path -LiteralPath "$target\Drivers.ps1") {
        $result=& "$root\v6\Update\Update.ps1" -CheckOnly
        if ($result -match 'already installed') {return 'Open'}
        if (!$Apply) {return 'Update'}
        & "$root\v6\Update\Update.ps1" -Apply
        return
    }
    Copy-Standalone $target $false
    if (!$Apply) {return 'Open'}
} else {
    if (!$Apply) {return 'Install'}
    $parent=Split-Path $target
    $null=[IO.Directory]::CreateDirectory($parent)
    $stage=Join-Path $parent ('MiniBook-'+[guid]::NewGuid().ToString('N'))
    $null=New-Item -ItemType Directory -Path $stage
    # Only SYSTEM and administrators may change helpers run with elevation.
    $acl=New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true,$false)
    foreach ($id in 'S-1-5-18','S-1-5-32-544','S-1-5-32-545') {
        $rights=if ($id -eq 'S-1-5-32-545') {'ReadAndExecute'} else {'FullControl'}
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            [Security.Principal.SecurityIdentifier]::new($id),$rights,'ContainerInherit,ObjectInherit','None','Allow'))
    }
    Set-Acl -LiteralPath $stage -AclObject $acl
    Copy-Standalone $stage $true
    [IO.Directory]::Move($stage,$target)
}
$shell=New-Object -ComObject WScript.Shell
foreach ($place in 'CommonDesktopDirectory','CommonPrograms') {
    $path=Join-Path ([Environment]::GetFolderPath($place)) 'MiniBook Control.lnk'
    if (Test-Path -LiteralPath $path) {continue}
    $link=$shell.CreateShortcut($path)
    $link.TargetPath="$PSHOME\powershell.exe"
    $link.Arguments='-NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$target+'\Control.ps1"'
    $link.IconLocation="$env:SystemRoot\System32\powercpl.dll,0"
    $link.WorkingDirectory=$target
    $link.Save()
}
