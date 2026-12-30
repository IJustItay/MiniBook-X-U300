$optionalApps=@('Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.Copilot','Microsoft.MicrosoftSolitaireCollection','Microsoft.PowerAutomateDesktop','Microsoft.Windows.DevHome')
$privacyChoices=@('Recommended','Basic','Strict','Windows')
$powerChoices=@('Everyday','Endurance','Quiet','Responsive','Reader','Studio','Windows')
$accounts=@('MiniBook','Windows')
$languages=@('en-US','en-GB','de-DE','fr-FR','es-ES','it-IT','pt-BR','he-IL','ja-JP','zh-CN')
function Read-Options([string]$Json) {
    if (!$Json) {
        return [pscustomobject]@{Account='MiniBook';Power='Everyday';Privacy='Recommended';Remove=$optionalApps;Apps=@();Language='en-US';MediaHash=''}
    }
    if ($Json.Length -gt 8192) {throw 'Preset too large.'}
    $p=$Json|ConvertFrom-Json
    foreach($key in 'Account','Power','Privacy','Language','MediaHash') {if ($p.$key -isnot [string]) {throw "Invalid $key"}}
    if ($p.Account -cnotin $accounts -or $p.Power -cnotin $powerChoices -or $p.Privacy -cnotin $privacyChoices -or
        $p.Language -cnotin $languages -or $p.MediaHash -notmatch '^([a-f0-9]{64})?$' -or
        ($p.Language -ne 'en-US' -and !$p.MediaHash)) {throw 'Use the original language and its Microsoft SHA-256.'}
    foreach ($name in @($p.Remove)) {if ($name -isnot [string] -or $name -cnotin $optionalApps) {throw 'Unknown app removal.'}}
    foreach ($index in @($p.Apps)) {if ([string]$index -notmatch '^([2-9]|1[0-8])$') {throw 'Unknown app choice.'}}
    [pscustomobject]@{Account=$p.Account;Power=$p.Power;Privacy=$p.Privacy;Language=$p.Language;MediaHash=$p.MediaHash;Remove=@($p.Remove);Apps=@($p.Apps)}
}
function Add-Dashboard($Destination,$payload,$config) {
    foreach ($file in 'Dashboard.ps1','Fans.ps1','Cooling.ps1','Insights.ps1','Downloads.ps1','Preferences.ps1','Version.txt','FanSession.ps1','SystemTools.ps1') {
        Copy-Item -LiteralPath "$root\v7\$file" -Destination $payload
    }
    Copy-Item -LiteralPath "$root\bootstrap\drivers.csv" -Destination $payload
    Copy-Item -LiteralPath "$root\v7\FirstBoot.ps1" -Destination "$payload\Setup.ps1" -Force
    [IO.File]::WriteAllText("$payload\BuildOptions.json",($config | ConvertTo-Json -Compress))
    $xmlPath=Join-Path $Destination 'Autounattend.xml'
    [xml]$answer=Get-Content -LiteralPath $xmlPath -Raw
    if ($config.Account -eq 'Windows') {
        $shell=$answer.unattend.settings | Where-Object pass -eq 'oobeSystem'
        foreach ($name in 'OOBE','UserAccounts','AutoLogon') {$null=$shell.component.RemoveChild($shell.component.$name)}
    }
    if ($config.Language -ne 'en-US') {
        foreach ($node in $answer.SelectNodes("//*[local-name()='UILanguage' or local-name()='UserLocale' or local-name()='SystemLocale' or local-name()='InputLocale']")) {
            $node.InnerText=$config.Language
        }
    }
    $answer.Save($xmlPath)
    $cmd=[IO.File]::ReadAllText("$root\bootstrap\MiniBook Control.cmd").Replace('Control.ps1','Dashboard.ps1')
    [IO.File]::WriteAllText("$payload\MiniBook Control.cmd",$cmd,[Text.Encoding]::ASCII)
}
