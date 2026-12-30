#Requires -Version 5.1
[CmdletBinding(DefaultParameterSetName='Check')]
param([Parameter(ParameterSetName='Check')][switch]$CheckOnly,
      [Parameter(ParameterSetName='Stage',Mandatory)][string]$StageOnly,
      [Parameter(ParameterSetName='Apply',Mandatory)][switch]$Apply)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$target=Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook'
$extra=@{
    'v7\FanSession.ps1'='DFDDC27992D79527C12A8C24CD916CACB923E7913B560164C34EF5C76B9C598E'
    'v7\SystemTools.ps1'='68783B2499B3A5335165A1ED28818E7A56ECDA1ED33901174AAA5C77B577DD58'
    'v7\Dashboard.ps1'='83580D18CEC3C6807BC8E2DBF11A4C47DB847F5FBDAA72BFE915ACF183F8D35D'
    'v7\Cooling.ps1'='7C5A30EF1FA5973648A80F8F261AADD8C373C5FE379B0D71BCD9873F48D8EB0C'
    'v7\Fans.ps1'='CF8CCA12F8235FD2B33B69D70C62631836181BEA39BA94337E55F83B1375CCB8'
    'v7\Insights.ps1'='BA6189D6E3F1E4556E7C3772B10DC01031C9A3B9BBB60A9E25750025F1620AD7'
    'v7\Downloads.ps1'='A033CAB3B802C95797046456CD1D7EDCBECF8A485B968C78BEC04E52ED20F883'
    'v7\Preferences.ps1'='165A93F421835CA6AABC142ECDE23A7B2442330DD91260EE5B15084D3411F247'
    'v7\Version.txt'='DA047E879EC2D0884AB8E8937D816ADDDAAD831420C84EACA1A63DB5A9B4436D'
    'bootstrap\drivers.csv'='F27692F693E136323D7B0122D03C12C976565637D78F4520D00300E75896B3A7'
}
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
foreach ($p in $extra.Keys) {Check-Hash (Join-Path $root $p) $extra[$p]}
function Add-Panel($dir,[bool]$write) {
    $old=@{
        'v7\Dashboard.ps1'='DD3E8C11A4EA15D3A7361A5FADE848B3EE0C8EC03742871CBA7C0F4AC6DF5B9D'
        'v7\Version.txt'='746472DE66B936AC885CA6D6E68058242B4E909E3260C6317F3EC719F78F76CC'
    }
    $manifest='drivers.csv'
    if ([IO.File]::Exists("$dir\drivers.csv") -and (Get-FileHash -LiteralPath "$dir\drivers.csv").Hash -ne $extra['bootstrap\drivers.csv']) {
        $manifest='RP11D-manifest.csv'
    }
    $missing=@()
    foreach ($p in $extra.Keys) {
        $path=Join-Path $dir (Split-Path $p -Leaf)
        if ($p -eq 'bootstrap\drivers.csv') {$path=Join-Path $dir $manifest}
        if (Test-Path -LiteralPath $path) {
            if ($old.ContainsKey($p) -and (Get-FileHash -LiteralPath $path).Hash -eq $old[$p]) {
                Check-Hash $path $old[$p]
                $missing+=$p
            } else {Check-Hash $path $extra[$p]}
        } else {$missing+=$p}
    }
    if (!$write) {return ($missing.Count -eq 0)}
    foreach ($p in $missing | Sort-Object {$_ -like '*Dashboard.ps1'}) {
        $temp=Join-Path $dir ([guid]::NewGuid().ToString('N')+'.tmp')
        [IO.File]::Copy((Join-Path $root $p),$temp)
        Check-Hash $temp $extra[$p]
        $name=if ($p -eq 'bootstrap\drivers.csv') {$manifest} else {Split-Path $p -Leaf}
        $dest=Join-Path $dir $name
        if ([IO.File]::Exists($dest) -and $old.ContainsKey($p)) {
            Check-Hash $dest $old[$p]
            [IO.File]::Replace($temp,$dest,($dest+'.v70-'+[guid]::NewGuid()+'.bak'))
        } else {[IO.File]::Move($temp,$dest)}
    }
}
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
    Add-Panel $StageOnly $true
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
        if ($result -notmatch 'already installed') {
            if (!$Apply) {return 'Update'}
            & "$root\v6\Update\Update.ps1" -Apply
        }
    } else {Copy-Standalone $target $false}
    if (Add-Panel $target $false) {return 'Open'}
    if (!$Apply) {return 'Update'}
    Add-Panel $target $true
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
    Add-Panel $stage $true
    [IO.Directory]::Move($stage,$target)
}
$shell=New-Object -ComObject WScript.Shell
foreach ($place in 'CommonDesktopDirectory','CommonPrograms') {
    $path=Join-Path ([Environment]::GetFolderPath($place)) 'MiniBook Control.lnk'
    if (Test-Path -LiteralPath $path) {
        $path=Join-Path ([Environment]::GetFolderPath($place)) 'MiniBook Control 7.lnk'
        if (Test-Path -LiteralPath $path) {continue}
    }
    $link=$shell.CreateShortcut($path)
    $link.TargetPath="$PSHOME\powershell.exe"
    $link.Arguments='-NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$target+'\Dashboard.ps1"'
    $link.IconLocation="$env:SystemRoot\System32\powercpl.dll,0"
    $link.WorkingDirectory=$target
    $link.Save()
}
