param([Parameter(Mandatory=$true)][ValidateSet('Specialize','FirstLogon')][string]$Phase)
$ErrorActionPreference='Stop'
if ($PSScriptRoot -ne (Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook')) { throw 'This file runs only inside the new Windows installation.' }
$log = Join-Path $PSScriptRoot 'Setup.log'
function Write-SetupLog([string]$Message) {
    "$(Get-Date -Format s)  $Message" | Out-File -FilePath $log -Append -Encoding utf8
}
function Invoke-SetupStep([string]$StepLabel,[scriptblock]$Action) {
    try {
        Write-SetupLog "Starting $StepLabel"
        & $Action | ForEach-Object { Write-SetupLog "$_" }
        Write-SetupLog "Finished $StepLabel"
    } catch {
        Write-SetupLog "Check $StepLabel - $($_.Exception.Message)"
    }
}
Write-SetupLog $Phase
$config=Get-Content -LiteralPath "$PSScriptRoot\BuildOptions.json" -Raw | ConvertFrom-Json
if ($Phase -eq 'Specialize') {
    if ($config.Privacy -ne 'Windows') {
        Invoke-SetupStep 'Device preferences' { & "$PSScriptRoot\Preferences.ps1" -Mode Apply -Scope Device -Level $config.Privacy }
    }
    Invoke-SetupStep 'RP11D driver installation' { & "$PSScriptRoot\Drivers.ps1" }
    exit 0
}
if ($config.Account -eq 'MiniBook') {
Invoke-SetupStep 'Finish one-time setup sign-in' {
    # Setup increments positive LogonCount values. Do not retry after a user adds a password.
    $key='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty -LiteralPath $key -Name AutoLogonCount -Type DWord -Value 0
    Set-ItemProperty -LiteralPath $key -Name AutoAdminLogon -Type String -Value '0'
}
}
Invoke-SetupStep 'MiniBook Control shortcuts' {
    $shell = New-Object -ComObject WScript.Shell
    foreach ($place in 'CommonDesktopDirectory','CommonPrograms') {
        $folder = [Environment]::GetFolderPath($place)
        $link = $shell.CreateShortcut((Join-Path $folder 'MiniBook Control.lnk'))
        $link.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $link.Arguments = "-NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File $PSScriptRoot\Dashboard.ps1"
        $link.IconLocation = "$env:SystemRoot\System32\powercpl.dll,0"
        $link.WorkingDirectory = $PSScriptRoot
        $link.Description = 'Battery profiles, privacy settings and U300 driver repair'
        $link.Save()
    }
}
Invoke-SetupStep 'Battery preset' {
    if ($config.Power -ne 'Windows' -and !(Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'original-*.json')) {
        & "$PSScriptRoot\Power.ps1" -Mode $config.Power
    }
}
Invoke-SetupStep 'Privacy, suggestions and background activity' {
    if ($config.Privacy -ne 'Windows') { & "$PSScriptRoot\Preferences.ps1" -Mode Apply -Level $config.Privacy }
}
$targets = @('Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.Copilot',
             'Microsoft.MicrosoftSolitaireCollection','Microsoft.PowerAutomateDesktop','Microsoft.Windows.DevHome')
$targets=@($targets | Where-Object {$_ -in $config.Remove})
Invoke-SetupStep 'Optional app provisioning' {
    $list = Get-AppxProvisionedPackage -Online | Where-Object { $targets -contains $_.DisplayName }
    foreach ($entry in $list) {
        Invoke-SetupStep "Deprovision $($entry.DisplayName)" {
            Remove-AppxProvisionedPackage -Online -PackageName $entry.PackageName -ErrorAction Stop | Out-Null
        }
    }
}
foreach ($name in $targets) {
    Invoke-SetupStep "Clean $name for this user" {
        Get-AppxPackage -Name $name | Where-Object { !$_.NonRemovable -and !$_.IsFramework } |
            ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -ErrorAction Stop }
    }
}
Write-SetupLog 'First sign-in tasks finished'
exit 0
