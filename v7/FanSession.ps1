param([ValidateSet('Monitor','Boost','Test')][string]$Mode='Monitor',[int]$ParentId,[string]$TestFolder)
$ErrorActionPreference='Stop'
$dir=Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'MiniBook Fan V291'
if ($Mode -eq 'Test') {$dir=$TestFolder}
else {
    if ($PSScriptRoot -ne "$env:SystemRoot\Setup\Scripts\MiniBook" -or $ParentId -le 0) {throw 'Use installed controls.'}
    $f=& "$PSScriptRoot\Fans.ps1" -Action Inspect
    if (!$f.Prepared -or !$f.Compatible -or !$f.PawnIO -or $f.Running) {throw 'Check BIOS, driver and other controllers.'}
    $parent=Get-Process -Id $ParentId
    $null=$parent.Handle
}
$api="$dir\FanControl.Plugins.dll"
$plugin="$dir\Plugins\FanControl.MiniBookXU300.dll"
if ((Get-FileHash -LiteralPath $api).Hash -ne 'AF77494C930A5A0162829F89D2E00FC69BA4CD03C2F053B526892D2EB9C2BD6D' -or
    (Get-FileHash -LiteralPath $plugin).Hash -ne 'E6260B6D95B75C1F08A02BB60D520E253982774687BE458C0A38870834987C08') {throw 'Unexpected plugin version.'}
$null=[Reflection.Assembly]::LoadFrom($api)
Add-Type -ReferencedAssemblies $api,'netstandard' -TypeDefinition @'
using System.Collections.Generic;
using FanControl.Plugins;
public class PanelFanBus : IPluginLogger, IPluginSensorsContainer {
 public List<IPluginControlSensor> ControlSensors {get; private set;}
 public List<IPluginSensor> FanSensors {get; private set;}
 public List<IPluginSensor> TempSensors {get; private set;}
 public string Message;
 public void Log(string text){Message=text;}
 public PanelFanBus(){
   ControlSensors=new List<IPluginControlSensor>();
   FanSensors=new List<IPluginSensor>();
   TempSensors=new List<IPluginSensor>();
 }
 public void Read(IPlugin2 p){p.Update();}
 public float? Temp(){return TempSensors[0].Value;}
 public float? RPM(){return FanSensors[0].Value;}
 public void Boost(){ControlSensors[0].Set(100);}
 public void Reset(){if(ControlSensors.Count==1)ControlSensors[0].Reset();}
}
'@
$bus=[PanelFanBus]::new()
$assembly=[Reflection.Assembly]::LoadFrom($plugin)
$type=$assembly.GetType('FanControl.MiniBookXU300.MiniBookXU300Plugin',$true)
$hostPlugin=[Activator]::CreateInstance($type,[object[]]@($bus))
if ($Mode -eq 'Test') {
    if ($hostPlugin.Name -ne 'MiniBook X') {throw 'Unexpected plugin'}
    $hostPlugin.Close()
    return 'Plugin interface and constructor verified. No EC initialization.'
}
$guard=[IO.File]::Open("$PSScriptRoot\FanSession.lock",'OpenOrCreate','ReadWrite','None')
$path="$PSScriptRoot\Fan-$ParentId.txt"
$event=[Threading.EventWaitHandle]::OpenExisting("Local\MiniBookStop$ParentId")
function Check-Owner {
    if ((Get-Process FanControl -ErrorAction SilentlyContinue) -or
        (Get-Service minibook-toolkit-hw,power-mode-hw -ErrorAction SilentlyContinue|Where-Object Status -ne 'Stopped')) {throw 'Other controller detected.'}
}
try {
    Check-Owner
    $hostPlugin.Initialize()
    $hostPlugin.Load($bus)
    if ($bus.ControlSensors.Count -ne 1 -or $bus.FanSensors.Count -ne 1 -or $bus.TempSensors.Count -ne 1) {throw 'Plugin reported no sensors.'}
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $limit=if($Mode -eq 'Boost'){30}else{120}
    while (!$parent.HasExited -and !$event.WaitOne(0) -and $watch.Elapsed.TotalSeconds -lt $limit) {
        Check-Owner
        $bus.Read($hostPlugin)
        $temp=$bus.Temp();$rpm=$bus.RPM()
        if (!$temp -or $temp -lt 5 -or $temp -gt 105 -or $null -eq $rpm -or $rpm -lt 0 -or $rpm -gt 20000) {throw 'Sensor unavailable.'}
        if ($Mode -eq 'Boost') {
            if ($rpm -le 0) {throw 'Rotation not confirmed.'}
            $bus.Boost()
        }
        [IO.File]::WriteAllText($path,"$temp C    /    $rpm RPM    /    $Mode    $($limit-[int]$watch.Elapsed.TotalSeconds) s")
        if ($event.WaitOne(1000)) {break}
    }
} finally {
    try {try {$bus.Reset()} finally {$hostPlugin.Close()}}
    finally {$guard.Dispose();$event.Dispose();if ([IO.File]::Exists($path)) {[IO.File]::Delete($path)}}
}
