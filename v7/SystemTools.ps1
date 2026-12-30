param([ValidateSet('Licenses','Retry','Inventory','Remove','Style','Restore','Inspect','Brightness','Boost','Normal','Eco','Current')][string]$Action,
      [string]$Selection,[ValidateRange(10,100)][int]$Level=50)
$ErrorActionPreference='Stop'
$apps=@('Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.Copilot','Microsoft.MicrosoftSolitaireCollection','Microsoft.PowerAutomateDesktop','Microsoft.Windows.DevHome')
if ($Action -in 'Inventory','Remove') {
    $packages=@(Get-AppxPackage |Where-Object {$_.Name -in $apps -and !$_.NonRemovable -and !$_.IsFramework})
    if ($Action -eq 'Inventory') {return $packages.Name}
    if (!$Selection -or $Selection -notin $apps) {throw 'Unsupported package.'}
    $item=@($packages|Where-Object Name -eq $Selection)
    if ($item.Count -ne 1) {throw 'Refresh the package list first.'}
    Remove-AppxPackage -Package $item[0].PackageFullName
    return "Removed $Selection for the current account."
}
if ($Action -in 'Licenses','Retry') {
    $windows='55c92734-d682-4d71-983e-d6ec3f16059f'
    $products=@(Get-CimInstance SoftwareLicensingProduct -Filter 'PartialProductKey IS NOT NULL' |
        Where-Object {$_.ApplicationID -eq $windows -or $_.Name -like '*Office*'})
    if ($Action -eq 'Retry') {
        $target=@($products|Where-Object {$_.ApplicationID -eq $windows -and !$_.LicenseIsAddon})
        if ($target.Count -ne 1 -or $target[0].LicenseStatus -eq 1) {throw 'No single inactive Windows license found.'}
        $result=Invoke-CimMethod -InputObject $target[0] -MethodName Activate
        if ($result.ReturnValue) {throw 'Windows could not activate this license.'}
        return
    }
    if (!$products.Count) {'No products reported by Windows licensing.'}
    foreach ($p in $products) {
        $state=@('Unlicensed','Licensed','Initial grace','Grace','Non-genuine grace','Notification','Extended grace')[$p.LicenseStatus]
        "$($p.Name)    /    $state"
        "$($p.Description)"
        if ($p.LicenseStatus -ne 1) {'Windows status code  0x{0:X8}' -f $p.LicenseStatusReason}
    }
    'Only products registered with Windows Software Protection are listed.'
    'Microsoft 365 subscription status may be absent.'
    return
}
if ($Action -eq 'Brightness') {
    $screen=@(Get-CimInstance WmiMonitorBrightnessMethods -Namespace root/wmi|Where-Object Active)
    if ($screen.Count -ne 1) {throw 'One supported built-in display required.'}
    $result=Invoke-CimMethod -InputObject $screen[0] -MethodName WmiSetBrightness -Arguments @{Timeout=[uint32]1;Brightness=[byte]$Level}
    if ($result.ReturnValue) {throw 'Brightness request declined.'}
    return "Requested $Level% brightness."
}
if ($Action -in 'Current','Boost','Normal','Eco') {
    if (!('BookOverlay' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class BookOverlay {
 [DllImport("powrprof.dll")] public static extern uint PowerSetActiveOverlayScheme(ref Guid scheme);
 [DllImport("powrprof.dll")] public static extern uint PowerGetEffectiveOverlayScheme(out Guid scheme);
}
'@
    }
    $modes=@{Eco='961cc777-2547-4f9d-8174-7d86181b8a7a';Normal='00000000-0000-0000-0000-000000000000';Boost='ded574b5-45a0-4f42-8737-46345c09c238'}
    if ($Action -ne 'Current') {
        $key=[guid]$modes[$Action]
        if ([BookOverlay]::PowerSetActiveOverlayScheme([ref]$key)) {throw 'Power mode unavailable on this plan.'}
    }
    $actual=[guid]::Empty
    if ([BookOverlay]::PowerGetEffectiveOverlayScheme([ref]$actual)) {throw 'Power mode unavailable.'}
    foreach($k in $modes.Keys) {if ($actual.ToString() -eq $modes[$k]) {return "Windows power mode   /   $k"}}
    return 'Windows power mode   /   Custom'
}
$path='Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$settings=@{Hidden=1;HideFileExt=0;LaunchTo=1;TaskbarAl=0;ShowTaskViewButton=0}
$dir=Join-Path $env:LOCALAPPDATA 'MiniBook'
$file=Join-Path $dir 'Explorer-original.json'
$key=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($path,($Action -ne 'Inspect'))
if (!$key) {throw 'Explorer preferences unavailable.'}
try {
    $saved=@{}
    if ([IO.File]::Exists($file)) {
        $json=Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
        foreach ($p in $json.psobject.Properties) {$saved[$p.Name]=$p.Value}
    }
    if ($Action -eq 'Inspect') {
        foreach ($id in $settings.Keys) {[pscustomobject]@{Id=$id;Enabled=$key.GetValue($id) -eq $settings[$id]}}
        return
    }
    if ($Action -eq 'Style') {
        if (!$settings.ContainsKey($Selection)) {throw 'Unknown preference.'}
        if (!$saved.ContainsKey($Selection)) {
            $old=$key.GetValue($Selection)
            if ($null -ne $old -and $key.GetValueKind($Selection) -ne 'DWord') {throw 'Unsupported setting.'}
            $saved[$Selection]=$old
            $null=[IO.Directory]::CreateDirectory($dir)
            $tmp=$file+'.'+[guid]::NewGuid()
            [IO.File]::WriteAllText($tmp,($saved|ConvertTo-Json -Compress))
            if ([IO.File]::Exists($file)) {[IO.File]::Replace($tmp,$file,($file+'.bak'))} else {[IO.File]::Move($tmp,$file)}
        }
        $key.SetValue($Selection,[int]$settings[$Selection],'DWord')
    } else {
        if (!$saved.Count) {throw 'No saved preferences.'}
        foreach ($id in $settings.Keys) {
            if (!$saved.ContainsKey($id) -or $key.GetValue($id) -ne $settings[$id]) {continue}
            if ($null -eq $saved[$id]) {$key.DeleteValue($id,$false)} else {$key.SetValue($id,[int]$saved[$id],'DWord')}
        }
        [IO.File]::Delete($file)
    }
    'Explorer preferences saved. Some changes appear at next sign-in.'
} finally {$key.Dispose()}
