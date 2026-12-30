# Rebuild the small public installer from an explicit list. No local media.
param([Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root=Split-Path $PSScriptRoot
$entries=@(
    'v7/FanSession.ps1','v7/SystemTools.ps1',
    'setup/USB.ps1',
    'setup/Options.ps1','v7/FirstBoot.ps1','v7/Fans.ps1','v7/Cooling.ps1','v7/Preferences.ps1',
    'v7/Insights.ps1','v7/Dashboard.ps1','v7/Downloads.ps1','v7/Version.txt',
    'MiniBook Setup.cmd','Dual boot.txt','MiniBook-CachyOS-GNOME.zip',
    'setup/Setup.ps1','setup/Install.ps1','setup/Build.ps1','setup/Media.cs','setup/Standalone.txt',
    'bootstrap/MiniBook Control.cmd','bootstrap/RunSetup.cmd','bootstrap/drivers.csv',
    'v6/Autounattend.xml','v6/Update/Update.ps1','v6/Update/Files/Start here v6.txt',
    'v6/Update/Files/Control.ps1','v6/Update/Files/Display.ps1','v6/Update/Files/Drivers.ps1',
    'v6/Files/Control.ps1','v6/Files/Display.ps1','v6/Files/Apps.ps1','v6/Files/Privacy.ps1',
    'v6/Files/Power.ps1','v6/Files/BootCheck.ps1','v6/Files/Drivers.ps1','v6/Files/Setup.ps1',
    'v6/Files/Start here.txt','setup/Read me.txt'
)
$path=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
$null=[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
$zip=[IO.Compression.ZipFile]::Open($path,'Create')
try {
    foreach ($entry in $entries) {
        $name=if ($entry -eq 'setup/Read me.txt') {'Read me.txt'} else {$entry}
        $item=$zip.CreateEntry($name)
        $item.LastWriteTime=[DateTimeOffset]::new(2026,1,1,0,0,0,[TimeSpan]::Zero)
        $source=[IO.File]::OpenRead((Join-Path $root $entry))
        try {
            $dest=$item.Open()
            try {$source.CopyTo($dest)} finally {$dest.Dispose()}
        } finally {$source.Dispose()}
    }
} finally {$zip.Dispose()}
Get-FileHash -LiteralPath $path
