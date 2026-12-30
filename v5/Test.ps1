# Read-only tests for v5 media sources and local Windows utilities. No display changes.
$ErrorActionPreference='Stop'
$base=Join-Path $PSScriptRoot 'Files'
foreach ($file in Get-ChildItem -Path $base,(Join-Path $PSScriptRoot 'Update') -Filter *.ps1) {
    $parseErrors=$null
    [void][Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$null,[ref]$parseErrors)
    if ($parseErrors) {throw ($parseErrors -join ' ')}
}
[xml]$xml=Get-Content (Join-Path $PSScriptRoot 'Autounattend.xml') -Raw
$ns=[Xml.XmlNamespaceManager]::new($xml.NameTable)
$ns.AddNamespace('u','urn:schemas-microsoft-com:unattend')
$shell=$xml.SelectSingleNode("//u:settings[@pass='oobeSystem']/u:component[@name='Microsoft-Windows-Shell-Setup']",$ns)
$user=$shell.SelectSingleNode('u:UserAccounts/u:LocalAccounts/u:LocalAccount',$ns)
$auto=$shell.SelectSingleNode('u:AutoLogon',$ns)
if ($user.Name -ne 'MiniBook' -or $user.Group -ne 'Administrators' -or
    $auto.Username -ne $user.Name -or $auto.Enabled -ne 'true' -or $auto.LogonCount -ne '1' -or
    $shell.OOBE.HideOnlineAccountScreens -ne 'true' -or $shell.OOBE.HideWirelessSetupInOOBE -ne 'true') {throw 'Unexpected setup account'}
foreach ($node in $user,$auto) {
    $value=$node.SelectSingleNode('u:Password/u:Value',$ns)
    if ($null -eq $value -or $value.InnerText.Length -ne 0 -or $node.Password.PlainText -ne 'true') {throw 'Expected blank password'}
}
$setup=Get-Content "$base\Setup.ps1" -Raw
if ($setup -match 'logonpasswordchg' -or $setup -notmatch 'AutoLogonCount -Type DWord -Value 0' -or
    $shell.FirstLogonCommands.SynchronousCommand.CommandLine -notlike '*RunSetup.cmd FirstLogon') {throw 'Incorrect first logon'}
'Setup XML, account, first-logon hooks and script syntax passed.'
$catalog=@(& "$base\Apps.ps1" -Mode Plan -Pick (0..18 -join ','))
if ($catalog.Count -ne 19) {throw 'App plan mismatch'}
$plans='Everyday','Quiet','Studio','Reader','Endurance','Responsive'
foreach ($mode in $plans) {
    $values=@(& "$base\Power.ps1" -Mode $mode -Preview)
    if ($values.Count -ne 6) {throw "$mode did not report six settings"}
}
'All 19 app selections and six power presets passed preview checks.'
if (Test-Path -LiteralPath "$base\Display.ps1") {throw 'Obsolete display helper present'}
foreach ($file in 'Control.ps1','Start here.txt','Setup.ps1') {
    if (Select-String -LiteralPath "$base\$file" -Pattern 'Display\.ps1|DisplayState|Update-Display|\d+\s*Hz|refresh rate|Internal display') {
        throw "Obsolete display controls in $file"
    }
}
& "$base\Control.ps1" -ValidateOnly