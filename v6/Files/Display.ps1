# MiniBook X U300. Only save stock 50 Hz to the Windows database. Recheck 60 Hz at sign-in.
param([ValidateSet('Inspect','Check','Fast','Normal','SignIn','Guard')][string]$Action='Inspect',[string]$Token)
$ErrorActionPreference='Stop'
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$sid=$identity.User.Value
$taskName="MiniBook Display 60Hz - $sid"
$marker=Join-Path $PSScriptRoot "60Hz-$sid.enabled"
$pending=Join-Path $PSScriptRoot "60Hz-$sid.pending"
$engine="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$arguments='-NoLogo -NoProfile -NonInteractive -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'+$PSCommandPath+'" -Action '
$interactive=$Action -in 'Fast','Normal'
if ($Action -notin 'Check','Inspect') {
    $expected=Join-Path $env:SystemRoot 'Setup\Scripts\MiniBook\Display.ps1'
    if ($PSCommandPath -ne $expected -or ![Environment]::Is64BitProcess -or
        !([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Use the installed MiniBook Control with your administrator account.'
    }
    $env:PSModulePath="$PSHOME\Modules"
    foreach ($path in 'Setup','Setup\Scripts','Setup\Scripts\MiniBook','Setup\Scripts\MiniBook\Display.ps1') {
        if ([IO.File]::GetAttributes((Join-Path $env:SystemRoot $path)) -band [IO.FileAttributes]::ReparsePoint) {throw 'Unexpected file link'}
    }
}
if ($Action -eq 'SignIn' -and ![IO.File]::Exists($marker)) {return}
if (!('PanelSession' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Collections.Generic;
using Microsoft.Win32;
using Microsoft.Win32.SafeHandles;
public sealed class PanelSession {
 [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
 public static bool Cancel(){return GetAsyncKeyState(16)<0 || GetAsyncKeyState(27)<0;}
 [DllImport("advapi32.dll",CharSet=CharSet.Unicode)]
 static extern int RegCreateKeyEx(SafeRegistryHandle h,string sub,int zero,IntPtr cls,uint type,uint rights,IntPtr sa,out SafeRegistryHandle created,out uint disposition);
 public static RegistryKey NewKey(RegistryKey parent){
  SafeRegistryHandle h;uint created;
  int rc=RegCreateKeyEx(parent.Handle,"EDID_OVERRIDE",0,IntPtr.Zero,1,0x2001f,IntPtr.Zero,out h,out created);
  if(rc!=0)throw new System.ComponentModel.Win32Exception(rc);
  if(created!=1){h.Dispose();throw new InvalidOperationException("An override already exists.");}
  return RegistryKey.FromHandle(h);
 }
 [DllImport("user32")] static extern int GetDisplayConfigBufferSizes(uint flags,out uint paths,out uint modes);
 [DllImport("user32")] static extern int QueryDisplayConfig(uint flags,ref uint paths,[Out] byte[] path,ref uint modes,[Out] byte[] mode,IntPtr top);
 [DllImport("user32")] static extern int SetDisplayConfig(uint paths,byte[] path,uint modes,byte[] mode,uint flags);
 [DllImport("user32",CharSet=CharSet.Unicode,ExactSpelling=true)] static extern bool EnumDisplaySettingsExW(string dev,int idx,[In,Out] byte[] dm,uint flags);
 static uint Read(byte[] a,int at){return BitConverter.ToUInt32(a,at);}
 static void Write(byte[] a,int at,uint v){BitConverter.GetBytes(v).CopyTo(a,at);}

 uint np,nm;
 byte[] path,mode;
 int k;
 const uint Use=0x20,Validate=0x40,Apply=0x80,ForceRefresh=0x100;
 public PanelSession(){
  if(GetDisplayConfigBufferSizes(2,out np,out nm)!=0)throw new Exception("Cannot read display topology.");
  path=new byte[np*72];mode=new byte[nm*64];
  if(QueryDisplayConfig(2,ref np,path,ref nm,mode,IntPtr.Zero)!=0||np!=1)throw new Exception("Connect only the built-in screen.");
  k=checked((int)Read(path,32)*64);
  if(k<0||k>=nm*64||Read(mode,k)!=2||Read(path,36)!=0x80000000||Read(mode,k+40)!=1200||Read(mode,k+44)!=1920||
     Read(mode,k+48)!=1272||Read(mode,k+52)!=2174)throw new Exception("Panel geometry mismatch.");
  if(Clock()!=138267000 && Clock()!=165920000)throw new Exception("Unexpected panel timing.");
 }
 public static uint SavedRate(){
  byte[] b=new byte[220]; b[68]=220;
  return EnumDisplaySettingsExW(null,-2,b,0)?Read(b,184):0;
 }
 public long Clock(){return BitConverter.ToInt64(mode,k+16);}
 public void ValidateBaseline(){
  if(Clock()!=138267000||Read(mode,k+24)!=13826700||Read(mode,k+28)!=127||
     Read(mode,k+32)!=13826700||Read(mode,k+36)!=276532||SetDisplayConfig(np,path,nm,mode,Use|Validate)!=0)
      throw new Exception("Expected the known working 50 Hz configuration.");
 }
 public int Trial(bool apply){
  ValidateBaseline();
  byte[] m=(byte[])mode.Clone(),p=(byte[])path.Clone();
  Write(m,k+16,165920000);Write(m,k+24,16592000);Write(m,k+32,16592000);
  Write(p,48,16592000);Write(p,52,276532);
  int r=SetDisplayConfig(np,p,nm,m,Use|Validate);
  if(r!=0||!apply)return r;
  return SetDisplayConfig(np,p,nm,m,Use|Apply);
 }
 public int Stock(bool apply){
  byte[] m=(byte[])mode.Clone(),p=(byte[])path.Clone();
  Write(m,k+16,138267000);Write(m,k+24,13826700);Write(m,k+28,127);
  Write(m,k+32,13826700);Write(m,k+36,276532);
  Write(p,48,13826700);Write(p,52,276532);
  int r=SetDisplayConfig(np,p,nm,m,Use|Validate);
  if(r!=0||!apply)return r;
  const uint Save=0x200;
  return SetDisplayConfig(np,p,nm,m,Use|Apply|Save|ForceRefresh);
 }
 public static void Back(){
  PanelSession view=new PanelSession();
  if(view.Clock()==138267000 && SavedRate()==50){view.ValidateBaseline();return;}
  int r=view.Stock(true);
  if(r!=0 && SavedRate()==50)r=SetDisplayConfig(0,null,0,null,0x0f|Apply|ForceRefresh);
  if(r!=0)throw new Exception("Unable to restore 50 Hz. Restart Windows.");
  System.Threading.Thread.Sleep(850);
  new PanelSession().ValidateBaseline();
 }
}
public static class IntelPanelQuery {
 const string dll=@"C:\Windows\System32\ControlLib.dll";
 [DllImport(dll)] static extern uint ctlInit([In,Out] byte[] desc, out IntPtr handle);
 [DllImport(dll)] static extern uint ctlClose(IntPtr handle);
 [DllImport(dll)] static extern uint ctlEnumerateDevices(IntPtr h, ref uint n, [Out] IntPtr[] items);
 [DllImport(dll)] static extern uint ctlEnumerateDisplayOutputs(IntPtr h, ref uint n, [Out] IntPtr[] items);
 [DllImport(dll)] static extern uint ctlGetDisplayProperties(IntPtr h, [In,Out] byte[] props);
 static uint U(byte[] a, int i){return BitConverter.ToUInt32(a,i);}
 static void Put(byte[] a, int i, uint x){BitConverter.GetBytes(x).CopyTo(a,i);}
 static byte[] Arg(uint n){var a=new byte[n]; Put(a,0,n);return a;}
 static IntPtr[] Handles(IntPtr h,bool gpu){
   uint n=0;
   uint r=gpu?ctlEnumerateDevices(h,ref n,null):ctlEnumerateDisplayOutputs(h,ref n,null);
   if(r!=0||n==0||n>128){Console.WriteLine("enum result {0:X8}, count {1}",r,n);return new IntPtr[0];}
   var a=new IntPtr[n];
   r=gpu?ctlEnumerateDevices(h,ref n,a):ctlEnumerateDisplayOutputs(h,ref n,a);
   if(r!=0)throw new Exception("enum "+r.ToString("X8"));
   return a;
 }
 public static long Clock(){
  var init=Arg(36);Put(init,8,0x10001);
  IntPtr api;
  var r=ctlInit(init,out api);

  if(r!=0)return 0;
  try {
   foreach(var gpu in Handles(api,true))foreach(var output in Handles(gpu,false)){
     var p=Arg(200); Put(p,72,64);
     r=ctlGetDisplayProperties(output,p);
     if(r!=0){Console.WriteLine("properties error {0:X8}",r);continue;}
     if((U(p,48)&1)==0)continue;
     if(U(p,24)==4 && U(p,88)==1200 && U(p,92)==1920 && U(p,96)==1272 && U(p,100)==2174 && U(p,112)==16 && U(p,116)==2) return BitConverter.ToInt64(p,80);
   }
   return 0;
  } finally {ctlClose(api);}
 }
}
public static class Scanout {
 [StructLayout(LayoutKind.Sequential)] struct Adapter {public IntPtr dc;public uint handle,low,high,source;}
 [StructLayout(LayoutKind.Sequential)] struct Wait {public uint handle,device,source;}
 [DllImport("user32.dll")]static extern IntPtr GetDC(IntPtr h);
 [DllImport("user32.dll")]static extern int ReleaseDC(IntPtr w,IntPtr dc);
 [DllImport("gdi32.dll")]static extern uint D3DKMTOpenAdapterFromHdc(ref Adapter a);
 [DllImport("gdi32.dll")]static extern uint D3DKMTWaitForVerticalBlankEvent(ref Wait w);
 [DllImport("gdi32.dll")]static extern uint D3DKMTCloseAdapter(ref uint handle);

 [StructLayout(LayoutKind.Sequential)] struct Scan {public uint handle,source;public byte blank;public uint line;}
 [DllImport("gdi32.dll")]static extern uint D3DKMTGetScanLine(ref Scan state);
 public static double Measure(){
  Adapter a=new Adapter();a.dc=GetDC(IntPtr.Zero);
  if(a.dc==IntPtr.Zero)return 0;
  uint r;
  try {r=D3DKMTOpenAdapterFromHdc(ref a);} finally {ReleaseDC(IntPtr.Zero,a.dc);}
  if(r!=0)return 0;
  try{
   Scan st=new Scan();st.handle=a.handle;st.source=a.source;
   var sw=System.Diagnostics.Stopwatch.StartNew();
   var intervals=new System.Collections.Generic.List<double>();
   double lastTime=0;uint previous=0;int cnt=0;
   while(sw.ElapsedMilliseconds<900){
    r=D3DKMTGetScanLine(ref st); if(r!=0){Console.WriteLine("scanline result {0:X}",r);return 0;}
    if(st.blank==0 && st.line<1920){
     if(st.line+960<previous){
      double t=sw.Elapsed.TotalMilliseconds;
      if(lastTime>0)intervals.Add(t-lastTime);
      lastTime=t;
     }
     previous=st.line;cnt++;
    }
    System.Threading.Thread.SpinWait(4500);
   }
   if(intervals.Count<15){Console.WriteLine("No cycle available. Samples: {0}, last line: {1}",cnt,st.line);return 0;}
   intervals.Sort();double period=0;int hits=0;foreach(double t in intervals){if(t>14 && t<23){period+=t;hits++;}}if(hits<12)return 0;period/=hits;
   Console.WriteLine("Scanline wraps: {0} samples, {1} full cycles. Mean period {2:F2} ms.",cnt,intervals.Count,period);
   return 1000.0/period;
  }finally{D3DKMTCloseAdapter(ref a.handle);}
 }
}
'@
}


function Get-Hash([byte[]]$Bytes) {
    $algorithm=[Security.Cryptography.SHA256]::Create()
    try {return [BitConverter]::ToString($algorithm.ComputeHash($Bytes)).Replace('-','')}
    finally {$algorithm.Dispose()}
}
# Only the exact backed-up monitor data and verified DisplayID 2.0 timing pair are allowed.
$stockHash='1F7C0EDC07945B200AD1B210710920B688F0EC628773054E14C0C9D17FD7D277'
$testedHash='A7BD68B66066A059E21668F62843C5D4C821BBF3F03DAF545B60DFC60C6A91AB'
$tested=[Convert]::FromBase64String('AP///////wA2fwAAAQAAAAAMAQOlDxh4LwAAoFdJmyYQSE8AAAABAQEBAQEBAQEBAQEBAQEBxAngoBCAEyAwIDoAAAAAAAAaAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAWBwIGQCACAAFgAAAAAAAQAAAAACClBhbmVsVHJpYWwhAB3cBWAJsASABwAACleQBJtgAhCABE8AgACAAIASeCIAKBocAoivBEcAJ4APAH8H/QDbgAEAH4gCCK8ERwAngA8Afwf9ANuAAQDQAAAAAAAAAAAAAAAAAAAAAAAAAAAAkA==')
$stock=[byte[]]::new(256)
[Array]::Copy($tested,$stock,126)
$stock[127]=97
if ((Get-Hash $stock) -ne $stockHash -or (Get-Hash $tested) -ne $testedHash) {throw 'Monitor data failed verification.'}
function Get-Timing {
    $raw=@(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorDescriptorMethods -OperationTimeoutSec 5 | Where-Object Active)
    if ($raw.Count -ne 1) {throw 'Connect only the built-in screen.'}
    $block=(Invoke-CimMethod -InputObject $raw[0] -MethodName WmiGetMonitorRawEEdidV1Block -Arguments @{BlockId=[byte]0}).BlockContent
    if ($block[126] -eq 0 -and (Get-Hash $block) -eq (Get-Hash $stock[0..127])) {return 'Stock'}
    if ($block[126] -eq 1) {
        $more=(Invoke-CimMethod -InputObject $raw[0] -MethodName WmiGetMonitorRawEEdidV1Block -Arguments @{BlockId=[byte]1}).BlockContent
        if ((Get-Hash ([byte[]]($block+$more))) -eq $testedHash) {return 'Tested'}
    }
    throw 'Unexpected panel data. Keep the original refresh rate.'
}
function Get-PanelId {
    if ((Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS').BIOSVersion -ne 'ZW.RP11D.26060101.009' -or
        [Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0','ProcessorNameString','') -notmatch '\bU300\b') {
        throw 'This timing requires the tested MiniBook X U300 BIOS.'
    }
    $gpu=@(Get-CimInstance Win32_VideoController)
    $panel=@(Get-CimInstance Win32_PnPEntity -Filter "PNPClass='Monitor'" | Where-Object Present)
    if ($gpu.Count -ne 1 -or $gpu[0].DriverVersion -ne '32.0.101.7085') {throw 'Graphics driver differs from the tested Intel driver. Use 50 Hz.'}
    if ($panel.Count -ne 1 -or $panel[0].DeviceID -notmatch '^DISPLAY\\MS_0000\\[0-9A-F&]+UID8388713$' -or $panel[0].ConfigManagerErrorCode -ne 0) {
        throw 'Connect only the matching integrated panel.'
    }
    return $panel[0].DeviceID
}
function Sync-Panel([string]$Id) {
    $p=Start-Process -FilePath "$env:SystemRoot\System32\pnputil.exe" -WindowStyle Hidden -ArgumentList ('/restart-device "'+$Id+'"') -PassThru
    try {
        if (!$p.WaitForExit(8000) -or $p.ExitCode -ne 0) {throw 'Monitor reload failed. Restart Windows.'}
    } finally {$p.Dispose()}
}
function Prepare-Timing([string]$Id) {
    $path="SYSTEM\CurrentControlSet\Enum\$Id\Device Parameters"
    $parent=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($path,$true)
    if (!$parent) {throw 'Panel key not found.'}
    try {
        if ($parent.GetSubKeyNames() -contains 'EDID_OVERRIDE') {throw 'Existing monitor override. No change.'}
        $initial=Get-Hash $parent.GetValue('EDID')
        if ($initial -notin $stockHash,$testedHash) {throw 'Unrecognized monitor data.'}
        $timing=Get-Timing
        if ($timing -eq 'Stock') {
            if ($initial -ne $stockHash) {throw 'Cache mismatch. Restart Windows.'}
            # The key is volatile. Keep the original timing first. Reload just
            # the monitor, then remove both blocks before attempting a switch.
            $override=[PanelSession]::NewKey($parent)
            try {
                $override.SetValue('1',[byte[]]$tested[128..255],[Microsoft.Win32.RegistryValueKind]::Binary)
                $override.SetValue('0',[byte[]]$tested[0..127],[Microsoft.Win32.RegistryValueKind]::Binary)
                Sync-Panel $Id
                Start-Sleep -Milliseconds 1800
            } finally {
                try {
                    foreach ($i in 0,1) {
                        $v=$override.GetValue([string]$i)
                        if ($v -and (Get-Hash $v) -eq (Get-Hash $tested[($i*128)..($i*128+127)])) {
                            $override.DeleteValue([string]$i,$false)
                        }
                    }
                    $empty=($override.ValueCount -eq 0 -and $override.SubKeyCount -eq 0)
                } finally {$override.Dispose()}
                if ($empty) {$parent.DeleteSubKey('EDID_OVERRIDE',$false)}
            }
        }
    } finally {
        # Intel may cache the trial bytes for this session. Restore only
        # the exact cache written by this method. Never change a foreign EDID.
        try {
            if ($initial -in $stockHash,$testedHash -and $parent.GetSubKeyNames() -notcontains 'EDID_OVERRIDE' -and
                (Get-Hash $parent.GetValue('EDID')) -eq $testedHash) {
                $parent.SetValue('EDID',$stock,[Microsoft.Win32.RegistryValueKind]::Binary)
            }
            if ($parent.GetSubKeyNames() -contains 'EDID_OVERRIDE' -or (Get-Hash $parent.GetValue('EDID')) -ne $stockHash) {
                throw 'Original monitor data could not be confirmed. Check the monitor configuration.'
            }
        } finally {$parent.Dispose()}
    }
    if ((Get-Timing) -ne 'Tested') {throw 'Windows did not load the 60 Hz timing. Staying at 50 Hz.'}
}
function Get-TaskFolder {
    $service=New-Object -ComObject Schedule.Service
    $service.Connect()
    return $service.GetFolder('\')
}
function Find-Task($folder) {
    try {$task=$folder.GetTask($taskName)}
    catch {
        if ($_.Exception.HResult -eq -2147024894 -or $_.Exception.InnerException.HResult -eq -2147024894) {return $null}
        throw
    }
    if ($task.Definition.Actions.Count -ne 1 -or $task.Definition.Actions.Item(1).Path -ne $engine -or
        $task.Definition.Actions.Item(1).Arguments -ne ($arguments+'SignIn')) {throw 'A different task uses this name.'}
    return $task
}
function Clear-Preference {
    if ([IO.File]::Exists($marker)) {[IO.File]::Delete($marker)}
    $folder=Get-TaskFolder
    $task=Find-Task $folder
    if ($task) {$folder.DeleteTask($taskName,0)}
    if ([IO.File]::Exists($pending)) {[IO.File]::Delete($pending)}
}
function Save-Preference {
    $service=New-Object -ComObject Schedule.Service
    $service.Connect()
    $folder=$service.GetFolder('\')
    $existing=Find-Task $folder
    $def=$service.NewTask(0)
    $def.RegistrationInfo.Description='Apply the confirmed MiniBook panel timing at sign-in. Choose 50 Hz in MiniBook Control to remove.'
    $def.Principal.UserId=$sid
    $def.Principal.LogonType=3
    $def.Principal.RunLevel=1
    $trigger=$def.Triggers.Create(9)
    $trigger.UserId=$sid
    $trigger.Delay='PT8S'
    $def.Settings.DisallowStartIfOnBatteries=$false
    $def.Settings.StopIfGoingOnBatteries=$false
    $def.Settings.ExecutionTimeLimit='PT2M'
    $def.Settings.MultipleInstances=2
    $exec=$def.Actions.Create(0)
    $exec.Path=$engine
    $exec.Arguments=$arguments+'SignIn'
    $exec.WorkingDirectory=$PSScriptRoot
    $flags=if ($existing) {4} else {2}
    $null=$folder.RegisterTaskDefinition($taskName,$def,$flags,$sid,$null,3,$null)
    if (!(Find-Task $folder).Enabled) {throw 'The sign-in task is disabled.'}
    [IO.File]::WriteAllText($marker,'60')
    if ([IO.File]::Exists($pending)) {[IO.File]::Delete($pending)}
}


if ($Action -eq 'Inspect') {
    $hz=0
    try {
        switch ([PanelSession]::new().Clock()) {
            138267000 {$hz=50}
            165920000 {$hz=60}
        }
    } catch {}
    return [pscustomobject]@{Hz=$hz; Saved=[IO.File]::Exists($marker)}
}
function Write-Result([string]$Message) {
    if ($Action -eq 'Check') {Write-Host $Message; return}
    try {[IO.File]::AppendAllText((Join-Path $PSScriptRoot 'Display.log'),((Get-Date -Format s)+" $Action $Message"+[Environment]::NewLine))} catch {}
}
function Show-Reading {
    $windows=[PanelSession]::new().Clock()
    $intel=[IntelPanelQuery]::Clock()
    $hz=[Scanout]::Measure()
    Write-Result ("Windows {0} Hz clock, Intel {1} Hz clock, scan interval estimate {2:N2} Hz" -f $windows,$intel,$hz)
    return ($windows -eq 165920000 -and $intel -eq 165920000 -and ($hz -gt 58 -and $hz -lt 62))
}
if ($Action -eq 'Guard') {
    if ($Token -notmatch '^[0-9a-f]{32}$') {throw 'Missing trial identifier'}
    $ready=[Threading.EventWaitHandle]::OpenExisting("Local\PanelReady$Token")
    $go=[Threading.EventWaitHandle]::OpenExisting("Local\PanelGo$Token")
    $finish=[Threading.EventWaitHandle]::OpenExisting("Local\PanelEnd$Token")
    $null=$ready.Set()
    if (!$go.WaitOne(15000)) {exit 2}
    if (!$finish.WaitOne(41000)) {
        [PanelSession]::Back()
        exit 3
    }
    exit 0
}

if ($Action -eq 'Check') {
    $id=Get-PanelId
    $timing=Get-Timing
    $clock=[PanelSession]::new().Clock()
    if ([PanelSession]::new().Stock($false) -ne 0) {throw 'Windows cannot validate the stock mode.'}
    "Validated 50 Hz recovery. Saved mode $([PanelSession]::SavedRate()) Hz."
    $actual=Show-Reading
    if ($clock -eq 165920000 -and (!$actual -or $timing -ne 'Tested')) {throw 'Clock mismatch'}
    if ($clock -eq 138267000) {[PanelSession]::new().ValidateBaseline()}
    "Panel $id, data $timing. No changes."
}
if ($Action -in 'Fast','Check') {
Add-Type -AssemblyName PresentationFramework
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    Title="MiniBook X   /   Display test" Width="600" SizeToContent="Height" WindowStartupLocation="CenterScreen"
    ResizeMode="NoResize" Topmost="True" Background="#12212B" Foreground="#F5F9FC" FontFamily="Segoe UI" FontSize="15">
 <StackPanel Margin="28,25,28,27">
  <TextBlock Text="MINIBOOK X     /     DISPLAY TEST" FontSize="12" FontWeight="SemiBold" Foreground="#98DDCC"/>
  <DockPanel Margin="0,8,0,6">
   <TextBlock Name="TimeLeft" DockPanel.Dock="Right" FontSize="24" Foreground="#FFDC99" VerticalAlignment="Center"/>
   <TextBlock Text="60 Hz" FontWeight="SemiBold" FontSize="36"/>
  </DockPanel>
  <ProgressBar Name="Progress" Height="4" BorderThickness="0" Foreground="#83E5C9" Background="#304653" Maximum="35" Value="35"/>
  <TextBlock Text="Watch the moving dot and the gray bands. If you see repeated flashes, lines or color changes, press Esc." TextWrapping="Wrap" Margin="0,18,0,15"/>
  <UniformGrid Columns="6" Height="68">
    <Border Background="#101010"/><Border Background="#303030"/><Border Background="#606060"/>
    <Border Background="#909090"/><Border Background="#C0C0C0"/><Border Background="#EEEEEE"/>
  </UniformGrid>
  <Canvas Height="44" Background="#203846" ClipToBounds="True">
   <Ellipse Name="Dot" Canvas.Top="13" Canvas.Left="8" Width="18" Height="18" Fill="#83E5C9"/>
  </Canvas>
  <TextBlock Name="Reading" Foreground="#98DDCC" Margin="0,16,0,5" Text="Checking the Intel clock and scan rate..."/>
  <TextBlock Text="Windows will return to 50 Hz when the timer ends unless you choose to keep 60 Hz. Keep applies 60 Hz at sign-in. Esc cancels the test." TextWrapping="Wrap" Foreground="#C8D7DF"/>
  <Grid Margin="0,21,0,0" Height="44">
   <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="13"/><ColumnDefinition Width="1.5*"/></Grid.ColumnDefinitions>
   <Button Name="Back" Content="Return to 50 Hz (Esc)" IsCancel="True" Background="#E6EDF2" BorderThickness="0"/>
   <Button Name="Keep" Grid.Column="2" Content="Keep 60 Hz at sign-in" Background="#83E5C9" FontWeight="SemiBold" BorderThickness="0" IsEnabled="False"/>
  </Grid>
 </StackPanel>
</Window>
'@
$form=[Windows.Markup.XamlReader]::Parse($xaml)
$keep=$form.FindName('Keep')
$back=$form.FindName('Back')
$timeLeft=$form.FindName('TimeLeft')
$progress=$form.FindName('Progress')
$reading=$form.FindName('Reading')
$dot=$form.FindName('Dot')
$motion=New-Object Windows.Media.Animation.DoubleAnimation
$motion.From=8
$motion.To=492
$motion.Duration=[TimeSpan]::FromMilliseconds(1700)
$motion.AutoReverse=$true
$motion.RepeatBehavior=[Windows.Media.Animation.RepeatBehavior]::Forever
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMilliseconds(150)
$script:prechecked=$false
$script:checked=$false
$script:confirmed=$false
$back.Add_Click({$form.DialogResult=$false})
$keep.Add_Click({
    if ($script:checked -and $watch.Elapsed.TotalSeconds -lt 35 -and !$watcher.HasExited) {
        $form.DialogResult=$true
    }
})
$timer.Add_Tick({
    try {
        $seconds=$watch.Elapsed.TotalSeconds
        $left=[Math]::Max(0.0,35.0-$seconds)
        $timeLeft.Text=('{0} s left' -f [math]::Ceiling($left))
        $progress.Value=$left
        if ($left -le 0 -or $watcher.HasExited) { $form.DialogResult=$false; return }
        if ($seconds -gt 2 -and !$script:prechecked) {
            if ([PanelSession]::new().Clock() -ne 165920000 -or [IntelPanelQuery]::Clock() -ne 165920000){throw 'Intel did not accept the timing.'}
            $script:prechecked=$true
            $reading.Text='Intel confirmed 165.920 MHz. Watch the motion for a few seconds.'
        }
        if ($seconds -gt 11 -and !$script:checked) {
            if (!(Show-Reading)) {throw 'Timing verification failed.'}
            $script:checked=$true
            $reading.Text='60 Hz verified. Keep only if the picture has stayed clear.'
            $keep.IsEnabled=$true
        }
    } catch {
        Write-Warning $_.Exception.Message
        $form.DialogResult=$false
    }
})
if ($Action -eq 'Check') {
    $form.Measure([Windows.Size]::new(620,700))
    $form.Close()
    'Countdown window and controls validated. No display change.'
    return
}
}

function Restore-Normal {
    Clear-Preference
    Write-Result '50 Hz selected. Removed automatic 60 Hz.'
    $view=[PanelSession]::new()
    [PanelSession]::Back()
    [PanelSession]::new().ValidateBaseline()
    $null=Show-Reading
}
function Set-ConfirmedRate {
    if ($Action -eq 'SignIn') {
        if (![IO.File]::Exists($marker)) {return}
        $cancel=[IO.File]::Exists($pending)
        for ($i=0; $i -lt 25 -and !$cancel; $i++) {
            $cancel=[PanelSession]::Cancel()
            Start-Sleep -Milliseconds 100
        }
        if ($cancel) {Restore-Normal; return}
    }
    $id=Get-PanelId
    $prior=[PanelSession]::new()
    if ($prior.Stock($false) -ne 0) {throw 'No 50 Hz recovery mode.'}
    if ($prior.Clock() -eq 165920000) {
        if ((Get-Timing) -ne 'Tested' -or !(Show-Reading)) {throw 'Unverified current mode.'}
        if ($Action -eq 'Fast') {Save-Preference}
        Write-Result '60 Hz already active and verified. Sign-in enabled.'
        return
    }
    $prior.ValidateBaseline()
    if ([IntelPanelQuery]::Clock() -ne 138267000) {throw 'Intel baseline mismatch.'}
    if ($Action -eq 'SignIn') {[IO.File]::WriteAllText($pending,'Checking')}
    Prepare-Timing $id
    $prior=[PanelSession]::new()
    if ($prior.Trial($false) -ne 0 -or [IntelPanelQuery]::Clock() -ne 138267000) {throw 'Test timing unavailable. No change.'}
    $script:confirmed=$false
$Token=[guid]::NewGuid().ToString('N')
$ready=[Threading.EventWaitHandle]::new($false,'ManualReset',"Local\PanelReady$Token")
$go=[Threading.EventWaitHandle]::new($false,'ManualReset',"Local\PanelGo$Token")
$finish=[Threading.EventWaitHandle]::new($false,'ManualReset',"Local\PanelEnd$Token")
$watcher=Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -WindowStyle Hidden -ArgumentList ('-NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "'+$PSCommandPath+'" -Action Guard -Token '+$Token) -PassThru
if (!$ready.WaitOne(16000) -or $watcher.HasExited) {throw 'Backup timer could not start. No switch.'}
$watch=[Diagnostics.Stopwatch]::StartNew()
$null=$go.Set()
try {
    if ($prior.Trial($true) -ne 0) {throw 'Windows refused the trial.'}
    if ($watch.Elapsed.TotalSeconds -ge 30) {throw 'Mode change took too long.'}

    if ($Action -eq 'SignIn') {
        # Keep checking the keyboard even if the screen has gone dark.
        for ($i=0; $i -lt 100; $i++) {
            if ([PanelSession]::Cancel() -or $watcher.HasExited) {throw 'Automatic switch cancelled.'}
            Start-Sleep -Milliseconds 100
        }
        $script:confirmed=(Show-Reading) -and [IO.File]::Exists($marker)
    } else {
        $dot.BeginAnimation([Windows.Controls.Canvas]::LeftProperty,$motion)
        $timer.Start()
        if ($form.ShowDialog() -eq $true -and $watch.Elapsed.TotalSeconds -lt 35 -and !$watcher.HasExited) {
            $script:confirmed=Show-Reading
        }
    }
    if ($watch.Elapsed.TotalSeconds -ge 38 -or $watcher.HasExited) {$script:confirmed=$false}
} finally {
    if ($Action -eq 'Fast') {$timer.Stop()}
    if (!$script:confirmed) {[PanelSession]::Back()}
    $null=$finish.Set()
    if (!$watcher.WaitForExit(5000) -or $watcher.ExitCode -ne 0) {throw 'Check the independent recovery timer.'}
}
    if (!$script:confirmed) {
        Clear-Preference
        Write-Result 'Returned to 50 Hz without saving.'
        exit 2
    }
    if ($Action -eq 'Fast') {Save-Preference}
    if ([IO.File]::Exists($pending)) {[IO.File]::Delete($pending)}
    Write-Result '60 Hz confirmed. Sign-in enabled.'
}
$lock=$null
try {
    $lock=[IO.File]::Open((Join-Path $PSScriptRoot 'Display.lock'),'OpenOrCreate','ReadWrite','None')
    if ($Action -eq 'Normal') {Restore-Normal} else {Set-ConfirmedRate}
} catch {
    Write-Result $_.Exception.Message
    if ($lock -and $Action -eq 'SignIn') {
        try {Clear-Preference} catch {Write-Result $_.Exception.Message}
        try {if ([PanelSession]::new().Clock() -eq 165920000) {[PanelSession]::Back()}} catch {Write-Result $_.Exception.Message}
    }
    exit 1
} finally {if ($lock) {$lock.Dispose()}}
