# Run in Windows PowerShell 5.1 with -STA. No device or policy writes.
param([switch]$Hardware)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot
foreach ($dir in "$repo\setup",$PSScriptRoot) {
    foreach ($file in Get-ChildItem -LiteralPath $dir -Filter '*.ps1') {
        $errors=$null
        $null=[Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$null,[ref]$errors)
        if ($errors) {throw "$file $($errors.Message)"}
    }
}
$root=$repo
. "$repo\setup\Options.ps1"
$defaults=Read-Options ''
if ((Read-Options ($defaults|ConvertTo-Json)).Remove.Count -ne 6) {throw 'Removal settings did not round trip.'}
foreach($bad in '{"Remove":["*"]}','{"Power":"run"}',(($defaults|ConvertTo-Json).Replace('Clipchamp.Clipchamp','Microsoft.WindowsStore'))) {
    $stop=$false
    try {$null=Read-Options $bad} catch {$stop=$true}
    if (!$stop) {throw 'Unsafe preset accepted.'}
}
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('MiniBook7-'+[guid]::NewGuid().ToString('N'))
$null=New-Item -Path $tmp -ItemType Directory
try {
    foreach ($account in $accounts) {
        $c=Read-Options ''
        $c.Account=$account
        $c.Apps=@(8,9,14)
        $c.Remove=@()
        $c=Read-Options ($c|ConvertTo-Json)
        if ($c.Remove.Count -or $c.Apps.Count -ne 3) {throw 'Invalid selection'}
        Copy-Item -LiteralPath "$repo\v6\Autounattend.xml" -Destination $tmp -Force
        Add-Dashboard $tmp $tmp $c
        [xml]$answer=Get-Content -LiteralPath "$tmp\Autounattend.xml" -Raw
        if (($account -eq 'MiniBook') -ne [bool]$answer.GetElementsByTagName('AutoLogon').Count) {throw 'Account mismatch'}
        if ($answer.GetElementsByTagName('FirstLogonCommands').Count -ne 1) {throw 'Missing first sign-in step'}
    }
    'Preset checks and both account modes passed.'
    & "$repo\setup\Setup.ps1" -ValidateOnly
    & "$repo\setup\Install.ps1" -StageOnly "$tmp\Panel"
    if ($Hardware) {
        & "$tmp\Panel\Dashboard.ps1" -ValidateOnly
        & "$tmp\Panel\Control.ps1" -ValidateOnly
        foreach($level in 'Basic','Recommended','Strict') {
            $items=@(& "$tmp\Panel\Preferences.ps1" -Mode Inspect -Level $level)
            if ($items.Count -ne @{Basic=5;Recommended=18;Strict=22}[$level]) {throw 'Unexpected privacy selection'}
        }
        foreach ($policy in 'Silent','Performance','Active','Passive','Ultra') {
            foreach($power in 'AC','DC','Both') {
                $v=@(& "$tmp\Panel\Cooling.ps1" -Mode $policy -Source $power -Preview)
                if (!$v.Count -or ($power -ne 'Both' -and $v.Source -ne $power)) {throw 'Unexpected power scope'}
            }
        }
        'Privacy levels and cooling previews passed.'
    }
} finally {
    if ((Split-Path $tmp -Leaf) -match '^MiniBook7-[0-9a-f]{32}$' -and
        (Split-Path $tmp -Parent).TrimEnd('\') -eq [IO.Path]::GetTempPath().TrimEnd('\') -and
        !((Get-Item -LiteralPath $tmp).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}
