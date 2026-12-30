# Local tests for the two supported EDIDs and the clean-up path.
# Neither the real monitor nor the registry is touched. Run in a separate PS process.
$ErrorActionPreference='Stop'
$source=Join-Path $PSScriptRoot 'Files\Display.ps1'
$null=. $source -Action Inspect
function Get-CimInstance {param($Namespace,$ClassName,$OperationTimeoutSec)
    [pscustomobject]@{Active=$true}
}
function Invoke-CimMethod {param($InputObject,$MethodName,$Arguments)
    $index=$Arguments.BlockId*128
    [pscustomobject]@{BlockContent=[byte[]]$script:loaded[$index..($index+127)]}
}
class TestBlocks {
    [hashtable]$data=@{}
    [int]$ValueCount=0
    [int]$SubKeyCount=0
    [void] SetValue([string]$k,[byte[]]$v,[object]$kind) {$this.data[$k]=$v; $this.ValueCount=$this.data.Count}
    [object] GetValue([string]$k) {return $this.data[$k]}
    [void] DeleteValue([string]$k,[bool]$fail) {$this.data.Remove($k); $this.ValueCount=$this.data.Count}
    [void] Dispose() {}
}
class TestDevice : TestBlocks {
    [TestBlocks]$child
    [string[]] GetSubKeyNames() {if ($null -ne $this.child) {return @('EDID_OVERRIDE')};return @()}
    [TestBlocks] CreateOverride() {$this.child=[TestBlocks]::new();return $this.child}
    [void] DeleteSubKey([string]$k,[bool]$fail) {
        if ($k -ne 'EDID_OVERRIDE' -or $this.child.ValueCount) {throw 'Unexpected deletion'}
        $this.child=$null
    }
}
# Inject test objects at both native access points of the installed algorithm.
$body=(Get-Command Prepare-Timing).ScriptBlock.ToString()
$body=$body.Replace('[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($path,$true)','$script:device')
$body=$body.Replace('[PanelSession]::NewKey($parent)','$parent.CreateOverride()')
if ($body -match 'Registry\]|PanelSession|OpenSubKey|Start-Process') {throw 'Unexpected direct access in test body'}
$simulation=[scriptblock]::Create($body)
function Start-Sleep {param($Milliseconds)}
function Sync-Panel([string]$Id) {
    $script:reloads++
    $bytes=[byte[]]($device.child.data['0']+$device.child.data['1'])
    if ((Get-Hash $bytes) -ne $testedHash) {throw 'Unexpected bytes sent to monitor'}
    $device.data['EDID']=$bytes
    if ($case -eq 'reload failure') {throw 'Simulated error'}
    if ($case -ne 'ignored') {$script:loaded=$bytes}
}
foreach ($case in 'stock','loaded','reload failure','ignored','foreign data','existing override') {
    $device=[TestDevice]::new()
    $loaded=$stock.Clone()
    $reloads=0
    if ($case -eq 'loaded') {$loaded=$tested.Clone()}
    if ($case -eq 'foreign data') {$loaded[1]=7}
    $device.data['EDID']=$loaded.Clone()
    if ($case -eq 'existing override') {$null=$device.CreateOverride();$device.child.SetValue('0',@(123),$null)}
    $problem=$null
    try {& $simulation 'TEST'} catch {$problem=$_.Exception.Message}
    $expected=switch ($case) {
        'reload failure' {'Simulated error'}
        'ignored' {'Windows did not load*'}
        # The final verification reports both unknown states as unverified.
        'foreign data' {'Original monitor data could not be confirmed*'}
        'existing override' {'Original monitor data could not be confirmed*'}
    }
    if (($expected -and $problem -notlike $expected) -or (!$expected -and $problem)) {throw "$case unexpected result - $problem"}
    $shouldReload=$case -in 'stock','reload failure','ignored'
    if ($reloads -ne [int]$shouldReload) {throw "$case incorrect reload count"}
    if ($case -eq 'existing override') {
        if ($device.child.data['0'][0] -ne 123) {throw 'Changed foreign override'}
    } elseif ($device.child) {throw "$case leftover override"}
    $hash=Get-Hash $device.data['EDID']
    if ($case -eq 'foreign data') {
        if ($hash -ne (Get-Hash $loaded)) {throw 'Foreign data changed'}
    } elseif ($hash -ne $stockHash) {throw "$case cache not restored"}
    "Passed simulation - $case"
}
