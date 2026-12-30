param(
    [Parameter(Mandatory=$true)][ValidateSet('Inspect','Apply','Undo')][string]$Mode,
    [ValidateSet('Device','All')][string]$Scope='All',
    [ValidateSet('Basic','Recommended','Strict')][string]$Level='Recommended'
)
$ErrorActionPreference='Stop'
# The recovery journal stores numbers and fixed IDs, never registry paths or commands.
function New-Preference($Id,$Hive,$Path,$Name,[int]$Value,[bool]$Policy=$false) {
    [pscustomobject]@{Id=$Id;Hive=$Hive;Path=$Path;Name=$Name;Value=$Value;Policy=$Policy}
}
$prefs=@(
    New-Preference WinData M 'SOFTWARE\Policies\Microsoft\Windows\DataCollection' AllowTelemetry 1 $true
    New-Preference DataChoice M 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' AllowTelemetry 1
    New-Preference PenData M 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\TextInput' AllowLinguisticDataCollection 0
    New-Preference Feedback M 'SOFTWARE\Policies\Microsoft\Windows\DataCollection' DoNotShowFeedbackNotifications 1 $true
    New-Preference SearchHighlights M 'SOFTWARE\Policies\Microsoft\Windows\Windows Search' EnableDynamicContentInWSB 0 $true
    New-Preference UpdatePeers M 'SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' DODownloadMode 0 $true
    New-Preference EdgeData M 'SOFTWARE\Policies\Microsoft\Edge' DiagnosticData 1 $true
    New-Preference EdgePersonalization M 'SOFTWARE\Policies\Microsoft\Edge' PersonalizationReportingEnabled 0 $true
    New-Preference EdgePreload M 'SOFTWARE\Policies\Microsoft\Edge\Recommended' StartupBoostEnabled 0 $true
    New-Preference EdgeBackground M 'SOFTWARE\Policies\Microsoft\Edge\Recommended' BackgroundModeEnabled 0 $true
    New-Preference EdgeSleep M 'SOFTWARE\Policies\Microsoft\Edge\Recommended' SleepingTabsEnabled 1 $true
    New-Preference EdgeIdle M 'SOFTWARE\Policies\Microsoft\Edge\Recommended' SleepingTabsTimeout 300 $true
    New-Preference AdvertId U 'Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' Enabled 0
    New-Preference Offers U 'Software\Microsoft\Windows\CurrentVersion\Privacy' TailoredExperiencesWithDiagnosticDataEnabled 0
    New-Preference Suggestions U 'Software\Policies\Microsoft\Windows\CloudContent' DisableTailoredExperiencesWithDiagnosticData 1 $true
    New-Preference TypingData U 'Software\Microsoft\Input\TIPC' Enabled 0
    New-Preference SearchFeed U 'Software\Microsoft\Windows\CurrentVersion\SearchSettings' IsDynamicSearchBoxEnabled 0
    New-Preference Capture U 'Software\Microsoft\Windows\CurrentVersion\GameDVR' HistoricalCaptureEnabled 0
    New-Preference Promotions U 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' SilentInstalledAppsEnabled 0
    New-Preference Tips U 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' SoftLandingEnabled 0
    New-Preference MoreTips U 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338389Enabled' 0
    New-Preference WidgetsButton U 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' TaskbarDa 0
)
if ($Mode -ne 'Undo') {
    if ($Level -eq 'Basic') {$prefs=@($prefs|Where-Object Id -in 'AdvertId','Offers','TypingData','Tips','MoreTips')}
    if ($Level -eq 'Recommended') {$prefs=@($prefs|Where-Object Id -notin 'WidgetsButton','Capture','EdgeBackground','EdgePreload')}
}
function Get-BaseKey($Item) {
    if ($Item.Hive -eq 'M') {return [Microsoft.Win32.Registry]::LocalMachine}
    return [Microsoft.Win32.Registry]::CurrentUser
}
function Read-Value($Item) {
    $key = (Get-BaseKey $Item).OpenSubKey($Item.Path,$false)
    if ($null -eq $key) {return $null}
    try {
        $v=$key.GetValue($Item.Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -eq $v) {return $null}
        if ($key.GetValueKind($Item.Name) -ne [Microsoft.Win32.RegistryValueKind]::DWord) {throw 'Unexpected registry type'}
        return [int]$v
    } finally { $key.Dispose() }
}
function Write-Value($Item,$Value) {
    $key=(Get-BaseKey $Item).CreateSubKey($Item.Path)
    try {
        if ($null -eq $Value) { $key.DeleteValue($Item.Name,$false) }
        else { $key.SetValue($Item.Name,[int]$Value,[Microsoft.Win32.RegistryValueKind]::DWord) }
    } finally { $key.Dispose() }
    if ((Read-Value $Item) -ne $Value) {throw 'Write verification failed'}
}
function Save-Journal($File,$Values) {
    $tmp=$File+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    [IO.File]::WriteAllText($tmp,($Values | ConvertTo-Json -Compress))
    if ([IO.File]::Exists($File)) { [IO.File]::Replace($tmp,$File,$File+'.bak') }
    else { [IO.File]::Move($tmp,$File) }
}
function Test-Target($Item,$Current) {
    return ($Current -eq $Item.Value -or ($Item.Id -in 'WinData','DataChoice','EdgeData' -and $Current -eq 0))
}
function Read-Journal($File) {
    $saved=@{}
    if ([IO.File]::Exists($File)) {
        $text=[IO.File]::ReadAllText($File)
        if ($text.Trim() -notmatch '^\{.*\}$') { throw 'Unexpected backup format. Keeping existing settings.' }
        $obj=ConvertFrom-Json -InputObject $text
        foreach ($entry in $obj.PSObject.Properties) {
            if ($null -ne $entry.Value -and $entry.Value -isnot [long] -and $entry.Value -isnot [int]) {
                throw 'Unexpected recovery value. Keeping existing settings.'
            }
            $saved[$entry.Name]=$entry.Value
        }
    }
    return $saved
}
function Set-Preferences($Hive,$File) {
    $saved=Read-Journal $File
    foreach ($item in $prefs) {
        if ($item.Hive -ne $Hive) {continue}
        $id=$item.Id
        if ($Mode -eq 'Undo' -and !$saved.ContainsKey($id)) { continue }
        try {
            $now=Read-Value $item
            if ($Mode -eq 'Undo') {
                if ($now -eq $item.Value) {
                    Write-Value $item $saved[$id]
                    "$id - restored"
                } else { "$id - kept later change" }
                $saved.Remove($id)
                Save-Journal $File $saved
                continue
            }
            if (Test-Target $item $now) { "$id - already set"; continue }
            if ($item.Policy -and $null -ne $now) { "$id - respected existing policy"; continue }
            if ($item.Id -eq 'WinData' -and (Read-Value $prefs[1]) -eq 0) {
                "$id - kept lower diagnostic preference"; continue
            }
            if ($item.Id -eq 'DataChoice') {
                $policy=Read-Value $prefs[0]
                if ($null -ne $policy -and $policy -ne 1) { "$id - respected existing diagnostic policy"; continue }
            }
            if (!$saved.ContainsKey($id)) {
                $saved[$id]=$now
                Save-Journal $File $saved
            }
            Write-Value $item $item.Value
            "$id - applied"
        } catch {
            $script:failed++
            "$id - skipped. $($_.Exception.Message)"
        }
    }
}
if ($Mode -eq 'Inspect') {
    foreach ($item in $prefs) {
        if ($Scope -eq 'Device' -and $item.Hive -eq 'U') {continue}
        try {
            $current=Read-Value $item
            $match=Test-Target $item $current
        } catch {$current='Unavailable';$match=$false}
        [pscustomobject]@{Setting=$item.Id;Stored=$current;Target=$item.Value;Matches=$match}
    }
    return
}
if ($PSScriptRoot -ne (Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook') -or
    ![Environment]::Is64BitProcess -or
    !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Use the installed MiniBook Control as an administrator.'
}
$guard=[IO.File]::Open((Join-Path $PSScriptRoot 'Privacy.lock'),'OpenOrCreate','ReadWrite','None')
try {
    $script:failed=0
    $sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $log=Join-Path $PSScriptRoot 'Privacy.log'
    "$(Get-Date -Format s)  $Mode  $Scope" | Out-File -FilePath $log -Encoding utf8 -Append
    Set-Preferences M (Join-Path $PSScriptRoot 'Privacy-Device.json') | Out-File -FilePath $log -Encoding utf8 -Append
    if ($Scope -eq 'All') {
        Set-Preferences U (Join-Path $PSScriptRoot "Privacy-$sid.json") | Out-File -FilePath $log -Encoding utf8 -Append
    }
    if ($script:failed) {throw "$script:failed setting(s) skipped. See Privacy.log for details."}
    "Privacy and background preferences - $Mode complete."
} finally { $guard.Dispose() }
