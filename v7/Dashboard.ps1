param([switch]$ValidateOnly)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,System.Windows.Forms,System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class BookDesk {
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint flags);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h,int i);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h,int i,int val);
    public static void Transparent(IntPtr h){SetWindowLong(h,-20,GetWindowLong(h,-20)|0x80020|0x8000000);}
    public static void Present(bool on){if(SetThreadExecutionState(on?0x80000003u:0x80000000u)==0)throw new Exception("Windows rejected presentation mode");}
}
'@
$base=$PSScriptRoot
$engine="$PSHOME\powershell.exe"
$installed=$base -eq "$env:SystemRoot\Setup\Scripts\MiniBook"
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 Title="MiniBook Control  /  U300" Width="850" Height="674" Background="#F0F5F5"
 FontFamily="Segoe UI" FontSize="14" Foreground="#163945" WindowStartupLocation="CenterScreen">
 <Window.Resources>
  <Style TargetType="Button">
   <Setter Property="Margin" Value="0,3,7,4"/><Setter Property="Padding" Value="13,8"/>
   <Setter Property="Background" Value="#E2F2F0"/><Setter Property="Foreground" Value="#005952"/>
   <Setter Property="BorderBrush" Value="#A9D4CC"/><Setter Property="FontWeight" Value="SemiBold"/>
  </Style>
  <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
  <Style TargetType="TabItem"><Setter Property="Padding" Value="11,8"/></Style>
 </Window.Resources>
 <DockPanel Margin="17">
  <Border DockPanel.Dock="Top" Padding="18,12" Background="#103740" CornerRadius="10" Margin="0,0,0,12">
   <StackPanel>
    <TextBlock Foreground="#80DFCD" Text="CHUWI    /    MINIBOOK X U300      +      CONTROL 7" FontWeight="Bold" FontSize="12"/>
    <TextBlock Name="Live" FontSize="22" Foreground="White" FontWeight="SemiBold" Margin="0,4"/>
    <TextBlock Name="Policy" Foreground="#D0E9EA"/>
   </StackPanel>
  </Border>
  <TextBlock DockPanel.Dock="Bottom" Name="Status" Margin="2,10,2,0" Text="Choose an action. Changes are opt-in."/>
  <TabControl Name="Tabs" BorderBrush="#D3E2E4" Padding="0"/>
 </DockPanel>
</Window>
'@
$w=[Windows.Markup.XamlReader]::Parse($xaml)
$w.Width=[Math]::Min($w.Width,[Windows.SystemParameters]::WorkArea.Width)
$w.Height=[Math]::Min($w.Height,[Windows.SystemParameters]::WorkArea.Height)
$tabs=$w.FindName('Tabs')
$status=$w.FindName('Status')
$live=$w.FindName('Live')
$policy=$w.FindName('Policy')
$controls=@{}
function Page($title) {
    $tab=New-Object Windows.Controls.TabItem
    $tab.Header=$title
    $scroll=New-Object Windows.Controls.ScrollViewer
    $scroll.VerticalScrollBarVisibility='Auto'
    $script:stack=New-Object Windows.Controls.StackPanel
    $stack.Margin='17,0,12,14'
    $scroll.Content=$stack
    $tab.Content=$scroll
    $null=$tabs.Items.Add($tab)
}
function Row($title,$detail) {
    $heading=New-Object Windows.Controls.TextBlock
    $heading.Text=$title;$heading.FontWeight='SemiBold';$heading.FontSize=18;$heading.Margin='0,13,0,3'
    $null=$stack.Children.Add($heading)
    $note=New-Object Windows.Controls.TextBlock
    $note.Text=$detail;$note.Foreground='#46616B';$note.Margin='0,0,0,6'
    $null=$stack.Children.Add($note)
    $script:row=New-Object Windows.Controls.WrapPanel
    $null=$stack.Children.Add($row)
    $script:note=$note
}
function Btn($id,$text) {
    $b=New-Object Windows.Controls.Button
    $b.Content=$text;$b.Tag=$id
    $b.Add_Click({param($sender,$e) Dispatch $sender.Tag})
    $controls.Add($id,$b)
    $null=$row.Children.Add($b)
}
function Toggle($id,$text) {
    $c=New-Object Windows.Controls.CheckBox
    $c.Content=$text;$c.Margin='0,9,16,7'
    $controls.Add($id,$c)
    $null=$row.Children.Add($c)
}
Page 'Cooling'
Row 'Fan and CPU policy' 'Choose the power source. Passive asks Windows to slow the processor first. Active requests cooling first. Firmware decides the actual fan speed.'
$source=New-Object Windows.Controls.ComboBox
$source.ItemsSource=@('Battery','Plugged in','Both')
$source.SelectedIndex=0;$source.Padding='8,5';$source.Margin='0,4,8,4'
$null=$row.Children.Add($source)
Btn Passive 'Passive'
Btn Active 'Active'
Btn Restore 'Restore original'
Row 'Performance' 'Ultra Saver and Silent request passive cooling with 50% and 70% CPU limits. Performance requests active cooling and a 100% limit. Cooling is never disabled.'
Btn Ultra 'Ultra Saver'
Btn Silent 'Silent'
Btn Performance 'Performance'
Btn Classic 'Battery presets and apps'
Row 'Fan Control  /  optional hardware plugin' 'Checking compatibility...'
$fanNote=$note
Btn Prepare 'Prepare Fan Control'
Btn Pawn 'PawnIO website'
Btn Open 'Open fan controls'
Btn Profile 'Apply saved curve'
Btn Thermal 'Sensors'
Row 'Before enabling a curve' 'Prepare downloads V291 and the U300 plugin v0.1. Install PawnIO separately. Check EC temperature and RPM in Fan Control before enabling any curve. Keep firmware control if readings are missing. Never run two hardware controllers together.'
Btn FanHelp 'Plugin guide'
Btn FanDocs 'Curve editor help'
Page 'Battery'
Row 'Battery health and sleep' 'Battery estimates use the current discharge rate. Light workloads, charging and firmware rounding can make them unreliable.'
Btn History 'Health and sleep drain'
Btn Benchmark 'Start discharge test'
Btn Report 'Windows battery report'
Row 'Charge reminders' 'Alerts operate while Control is open, including in the tray. The 80% alert does not stop charging.'
Toggle Charge 'Notify at 80% on AC'
Toggle Low 'Offer Ultra Saver below 20%'
Row 'Quick controls' 'Minimize to keep the tray menu active. Close the window to exit. Presentation mode keeps this session awake until disabled or Control exits.'
Btn Tray 'Hide to tray'
Btn Present 'Start presentation'
Btn Power 'Energy saver settings'
Page 'Display'
Row 'Refresh rate' 'Use only the internal display. The 60 Hz trial has a recovery timer. Keep only a stable picture. Selecting 50 Hz clears automatic 60 Hz. Restart to fully reset the timing.'
Btn Fast '60 Hz  /  experimental'
Btn Normal '50 Hz  /  stock'
Btn Scale 'Scale and rotation'
Toggle Adaptive 'Offer 60 Hz on AC and 50 Hz on battery'
Row 'Reading tints' 'A temporary screen overlay warms the desktop. Close Control or choose Clear to remove it. Use Windows for color profiles and HDR availability.'
Btn Warm 'Reading'
Btn Night 'Night'
Btn Clear 'Clear'
Btn Color 'Color management'
Btn Calibrate 'Calibrate'
Btn HDR 'HDR settings'
Row 'Convertible shortcuts' 'Touch layout enlarges controls here. Automatic layout follows the hinge state reported by Windows. Cleaning covers the main screen for 20 seconds. Esc ends it early.'
Btn Touch 'Touch layout'
Toggle Fold 'Follow tablet posture'
Btn Clean 'Clean screen'
Btn Keyboard 'On-screen keyboard'
Btn Pad 'Touchpad sensitivity'
Btn Remap 'PowerToys remapping'
Page 'Privacy'
Row 'Privacy presets' 'Basic limits advertising and typing personalization. Recommended also reduces diagnostics and suggestions. Strict adds game recording, Widgets and Edge background settings. Use Undo before switching to a lighter preset.'
Btn Basic 'Basic'
Btn Recommended 'Recommended'
Btn Strict 'Strict'
Btn Undo 'Undo saved changes'
Row 'Local security review' 'Review security status, startup programs, apps, services and scheduled tasks. Inventory results stay on this PC. A listed program or connection is not evidence of malware.'
Btn Security 'Security status'
Btn Inventory 'Software audit'
Btn Network 'TCP snapshot'
Btn Monitor 'Live network monitor'
Btn Defender 'Windows Security'
Page 'Devices'
Row 'Drivers and hardware' 'Check device status and compare installed OEM driver INF files with the RP11D manifest. An unfamiliar version can be legitimate.'
Btn Devices 'Hardware diagnostics'
Btn Drivers 'Driver signatures'
Btn Pack 'Check offline archive'
Btn DriverUpdate 'Optional updates'
Row 'Functional checks' 'Open each Windows test and check the actual picture, input or sound. Connect an accessory to test Bluetooth.'
Btn Camera 'Camera'
Btn Sound 'Speakers and mic'
Btn Wifi 'Wi-Fi'
Btn Bluetooth 'Bluetooth'
Btn TouchTest 'Touch calibration'
Row 'More controls' 'Use the original panel for battery profiles, optional apps, dual boot and driver repair on custom installations.'
Btn Original 'Open classic controls'
Page 'Tools'
Row 'MiniBook updates' 'Online checks happen only on request. Verify the downloaded ZIP against the project README before running Setup.'
Btn Updates 'Check version'
Btn Setup 'Download Setup'
Btn Repo 'GitHub'
Btn Picks 'Install selected ISO apps'
Row 'Optional Windows utilities' 'Downloads are checked against pinned hashes. Review before running. Avoid overlapping power, fan or display controllers. Winhance can change settings managed by this project.'
Btn Toolkit 'Get MiniBook Toolkit'
Btn ToolkitSite 'Toolkit project'
Btn Winhance 'Get Winhance'
Btn WinSite 'Winhance project'
Row 'Licensing' 'Use Windows Activation to check your license or enter a key. The independent MAS project link opens GitHub only.'
Btn Activate 'Windows Activation'
Btn MAS 'MAS repository'
$links=@{
    Pawn='https://pawnio.eu/';FanHelp='https://github.com/moneytoo/FanControl.MiniBookXU300';FanDocs='https://getfancontrol.com/docs/'
    ToolkitSite='https://github.com/geladons/minibook-toolkit';WinSite='https://github.com/memstechtips/winhance'
    MAS='https://github.com/massgravel/Microsoft-Activation-Scripts';Repo='https://github.com/IJustItay/MiniBook-X-U300'
    Remap='https://learn.microsoft.com/windows/powertoys/keyboard-manager'
    Pad='ms-settings:devices-touchpad';Scale='ms-settings:display';Power='ms-settings:powersleep';HDR='ms-settings:display'
    Wifi='ms-settings:network-wifi';Bluetooth='ms-settings:bluetooth';Sound='ms-settings:sound';Camera='microsoft.windows.camera:'
    Monitor='resmon.exe';Activate='ms-settings:activation';Defender='windowsdefender:';Keyboard='osk.exe'
    DriverUpdate='ms-settings:windowsupdate-optionalupdates';Color='colorcpl.exe';Calibrate='dccw.exe';TouchTest='TabletPC.cpl'
}
$script:pending=$null
$script:bench=$null
$script:tint=$null
$script:presenting=$false
$script:priorAC=$null
$script:lastLow=$script:lastHigh=$false
$script:child=$null
function Show-Report($title,$text) {
    $dialog=New-Object Windows.Window
    $dialog.Title="MiniBook   /   $title";$dialog.Owner=$w;$dialog.WindowStartupLocation='CenterOwner'
    $dialog.Width=$w.Width*0.95;$dialog.Height=$w.Height*0.86
    $box=New-Object Windows.Controls.TextBox
    $box.IsReadOnly=$true;$box.VerticalScrollBarVisibility='Auto';$box.HorizontalScrollBarVisibility='Auto'
    $box.FontFamily='Consolas';$box.FontSize=14;$box.Padding='14';$box.Text=$text
    $dialog.Content=$box
    $dialog.Show()
}
function Refresh-Panel {
    try {
        $values=& "$base\Cooling.ps1"
        $labels=foreach($side in 'AC','DC') {
            $v=$values|Where-Object Source -eq $side
            $mode=@('Passive','Active')[($v|Where-Object Setting -eq Cooling).Before]
            "$side   $mode   $(($v|Where-Object Setting -eq CPU).Before)%"
        }
        $policy.Text=$labels -join '      /      '
    } catch {$policy.Text='Power policy unavailable'}
    try {
        $f=& "$base\Fans.ps1"
        $fanNote.Text="BIOS $($f.BIOS)    /    Compatible $($f.Compatible)    /    Prepared $($f.Prepared)    /    PawnIO $($f.PawnIO)"
        $controls.Prepare.IsEnabled=$f.Compatible -and !$f.Prepared
        $controls.Open.IsEnabled=$controls.Profile.IsEnabled=$f.Compatible -and $f.Prepared -and $f.PawnIO
    } catch {$fanNote.Text=$_.Exception.Message}
    try {$script:screen=& "$base\Display.ps1" -Action Inspect} catch {$script:screen=$null}
    $controls.Pack.IsEnabled=Test-Path -LiteralPath "$base\U300.zip"
    $controls.Picks.IsEnabled=$false
    if (Test-Path -LiteralPath "$base\BuildOptions.json") {
        $script:picks=(Get-Content -LiteralPath "$base\BuildOptions.json" -Raw | ConvertFrom-Json).Apps -join ','
        $controls.Picks.IsEnabled=[bool]$picks
    }
}
function Ask($msg) {return [Windows.MessageBox]::Show($w,$msg,'MiniBook Control','YesNo','Question','No') -eq 'Yes'}
function Start-JobView($id,$scriptFile,$parameter,$choice) {
    if ($script:pending) {throw 'Wait for the current report or download.'}
    $ps=[PowerShell]::Create()
    $null=$ps.AddCommand("$base\$scriptFile.ps1").AddParameter($parameter,$choice)
    $script:pending=@{PS=$ps;Handle=$ps.BeginInvoke();Title=$id}
    $status.Text="Working on $id..."
}
function Run-Helper($name,$options,[switch]$Admin) {
    if ($script:child) {throw 'A MiniBook operation is already running.'}
    $argsText='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$base+'\'+$name+'.ps1" '+$options
    $params=@{FilePath=$engine;ArgumentList=$argsText;WindowStyle='Hidden';PassThru=$true}
    if ($Admin) {
        if (!$installed) {throw 'Install MiniBook Control first.'}
        $params.Verb='RunAs'
    }
    $script:child=Start-Process @params
    $status.Text="Running $name. Wait for completion."
}
function Screen-Layer($mode) {
    if ($script:tint) {$script:tint.Close();$script:tint=$null}
    if ($mode -eq 'Clear') {return}
    $layer=New-Object Windows.Window
    $layer.WindowStyle='None';$layer.ResizeMode='NoResize';$layer.WindowState='Maximized'
    $layer.ShowInTaskbar=$false;$layer.Topmost=$true
    if ($mode -eq 'Clean') {
        $layer.Background='#102D34';$layer.Foreground='White';$layer.FontSize=24
        $layer.Content='   Cleaning mode    /    20 seconds    /    Esc to close'
        $layer.Add_KeyDown({param($s,$e) if ($e.Key -eq 'Escape') {$s.Close()}})
        $clock=New-Object Windows.Threading.DispatcherTimer
        $clock.Interval=[timespan]::FromSeconds(20)
        $clock.Add_Tick({$clock.Stop();$layer.Close()}.GetNewClosure())
        $clock.Start()
        try {$null=$layer.ShowDialog()} finally {$clock.Stop()}
    } else {
        $layer.AllowsTransparency=$true;$layer.ShowActivated=$false
        $layer.Background='#FF8C32';$layer.Opacity=if ($mode -eq 'Night') {0.20} else {0.09}
        $layer.Add_SourceInitialized({param($s,$e) [BookDesk]::Transparent([Windows.Interop.WindowInteropHelper]::new($s).Handle)})
        $layer.Show()
        $script:tint=$layer
    }
}
function Dispatch($id) {
    try {
        if ($links.ContainsKey($id)) {
            $link=$links[$id]
            if ($link -match '\.(exe|cpl)$') {$link=Join-Path "$env:SystemRoot\System32" $link}
            Start-Process -FilePath $link;return
        }
        switch ($id) {
            {$_ -in 'Passive','Active','Ultra','Silent','Performance','Restore'} {
                $side=@('DC','AC','Both')[$source.SelectedIndex]
                $plan=@(& "$base\Cooling.ps1" -Mode $id -Source $side -Preview)
                if (!$plan.Count) {throw 'No saved settings for this source.'}
                $changes=($plan | ForEach-Object {"$($_.Source)  $($_.Setting)   $($_.Before) -> $($_.After)"}) -join [Environment]::NewLine
                if (Ask ("Apply $id to this Windows plan? Cooling 0 = passive, 1 = active. CPU limits are percentages."+[Environment]::NewLine+$changes)) {
                    $null=& "$base\Cooling.ps1" -Mode $id -Source $side
                    Refresh-Panel
                    $status.Text="Verified $id on $side. Restore returns to the saved values."
                }
            }
            {$_ -in 'Security','Inventory','Devices','Network','Thermal','History','Pack','Drivers','Updates'} {Start-JobView $id Insights View $id}
            {$_ -in 'Setup','Toolkit','Winhance'} {Start-JobView $id Downloads Package $id}
            {$_ -in 'Classic','Original'} {Run-Helper Control ''}
            {$_ -in 'Basic','Recommended','Strict','Undo'} {
                if (Ask "Apply $id privacy settings? Windows policies and Edge behavior may change. Undo uses the saved values.") {
                    $argsText=if($id -eq 'Undo'){'-Mode Undo'}else{"-Mode Apply -Level $id"}
                    Run-Helper Preferences $argsText -Admin
                }
            }
            {$_ -in 'Fast','Normal'} {
                $msg=if ($id -eq 'Fast') {'Start a 60 Hz trial? Keep saves it for sign-in. Esc cancels.'} else {'Remove automatic 60 Hz and switch to 50 Hz? Restart to reset timing fully.'}
                if (Ask $msg) {Run-Helper Display "-Action $id" -Admin}
            }
            Prepare {
                if (Ask 'Download the verified Fan Control V291 and plugin v0.1 into Program Files? No driver will be installed. No fan setting changes.') {
                    Run-Helper Fans '-Action Prepare' -Admin
                }
            }
            {$_ -in 'Open','Profile'} {
                $file=$null
                if ($id -eq 'Profile') {
                    $dialog=New-Object Microsoft.Win32.OpenFileDialog
                    $dir=Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'MiniBook Fan V291\Configurations'
                    $dialog.InitialDirectory=$dir;$dialog.Filter='Saved Fan Control configurations|*.json'
                    if (!$dialog.ShowDialog($w)) {return}
                    if ((Split-Path $dialog.FileName) -ne $dir) {throw 'Use the prepared Fan Control Configurations folder.'}
                    $file=$dialog.SafeFileName
                }
                if (Ask 'Fan Control may load a saved curve and take hardware control. Close other fan controllers first. Continue?') {& "$base\Fans.ps1" -Action $id -Profile $file}
            }
            Picks {
                $list=@(& "$base\Apps.ps1" -Mode Plan -Pick $picks)
                if (Ask ('Start these WinGet installs? '+($list.Name -join ', '))) {
                    Start-Process -FilePath $engine -ArgumentList ('-NoProfile -ExecutionPolicy RemoteSigned -File "'+$base+'\Apps.ps1" -Mode Install -Pick '+$picks)
                }
            }
            Tray {$w.Hide()}
            Present {
                [BookDesk]::Present(!$script:presenting)
                $script:presenting=!$script:presenting
                $controls.Present.Content=if($presenting){'End presentation'}else{'Start presentation'}
            }
            Report {
                $file=Join-Path $env:TEMP ('Battery-'+[guid]::NewGuid().ToString('N')+'.html')
                & "$env:SystemRoot\System32\powercfg.exe" /batteryreport /output $file | Out-Null
                if ($LASTEXITCODE) {throw 'Battery report unavailable.'}
                Start-Process -FilePath $file
            }
            Benchmark {
                $b=& "$base\Insights.ps1" Battery
                if ($b.AC -or $b.Watts -le 0) {throw 'Unplug the charger before testing.'}
                if (!$script:bench) {
                    $script:bench=@{At=[Diagnostics.Stopwatch]::StartNew();Start=$b.Remaining}
                    $controls.Benchmark.Content='Finish discharge test'
                    $status.Text='Use the same workload and brightness for at least five minutes.'
                } else {
                    $hours=$bench.At.Elapsed.TotalHours
                    $delta=[double]$bench.Start-$b.Remaining
                    if ($hours -lt 1/12 -or $delta -le 0) {throw 'Continue for at least five minutes and wait for capacity to decrease.'}
                    $status.Text='Measured {0:N2} W average over {1:N1} minutes.' -f ($delta/1000/$hours),($hours*60)
                    $script:bench=$null;$controls.Benchmark.Content='Start discharge test'
                }
            }
            Touch {$controls.Fold.IsChecked=$false;$w.FontSize=if($w.FontSize -eq 14){18}else{14}}
            {$_ -in 'Warm','Night','Clear','Clean'} {Screen-Layer $id}
            default {throw "Unknown command $id"}
        }
    } catch {$status.Text=$_.Exception.GetBaseException().Message}
}
function Update-Live {
    $p=[Windows.Forms.SystemInformation]::PowerStatus
    $pct=[int][Math]::Round(100*$p.BatteryLifePercent)
    $ac=$p.PowerLineStatus -eq 'Online'
    $power=if ($ac) {'AC'} else {'Battery'}
    $rate=if ($screen.Hz) {"$($screen.Hz) Hz"} else {'Display unavailable'}
    try {
        $b=& "$base\Insights.ps1" Battery
        if ($null -ne $b.Watts) {$power+='   {0:N1} W' -f [Math]::Abs($b.Watts)}
        if ($b.Minutes -gt 0) {$power+="   ~ $($b.Minutes) min"}
    } catch {}
    $live.Text="$pct%    /    $power    /    $rate"
    if ($controls.Fold.IsChecked) {$w.FontSize=if ([BookDesk]::GetSystemMetrics(0x2003) -eq 0) {18} else {14}}
    if ($ValidateOnly -or $p.PowerLineStatus -eq 'Unknown' -or $pct -gt 100) {return}
    if ($ac -and $bench) {$script:bench=$null;$controls.Benchmark.Content='Start discharge test';$status.Text='Discharge test cancelled on AC.'}
    if ($controls.Charge.IsChecked -and $ac -and $pct -ge 80) {
        if (!$script:lastHigh) {$tray.ShowBalloonTip(5000,'MiniBook battery','Charge is at least 80%. Unplug if desired.','Info')}
        $script:lastHigh=$true
    } else {$script:lastHigh=$false}
    if ($controls.Low.IsChecked -and !$ac -and $pct -le 20) {
        if (!$script:lastLow) {$script:lastLow=$true;Show-Window;$source.SelectedIndex=0;Dispatch Ultra}
    } else {$script:lastLow=$false}
    $changed=$null -ne $script:priorAC -and $script:priorAC -ne $ac
    $script:priorAC=$ac
    if ($changed -and $controls.Adaptive.IsChecked -and !$script:child) {
        Refresh-Panel
        if ($ac -and $screen.Hz -eq 50) {Show-Window;Dispatch Fast}
        elseif (!$ac -and $screen.Hz -eq 60) {Show-Window;Dispatch Normal}
    }
}
function Show-Window {$w.Show();$w.WindowState='Normal';$null=$w.Activate()}
Refresh-Panel
Update-Live
if ($ValidateOnly) {
    foreach ($pageItem in $tabs.Items) {$tabs.SelectedItem=$pageItem;$w.Measure([Windows.Size]::new(760,610));$w.UpdateLayout()}
    if ($tabs.Items.Count -ne 6 -or $controls.Count -lt 54 -or !$controls.Profile) {throw 'Incomplete dashboard.'}
    "Loaded $($controls.Count) controls. $($live.Text)  $($policy.Text)"
    $fanNote.Text
    $w.Close();return
}
$tray=New-Object Windows.Forms.NotifyIcon
$tray.Icon=[Drawing.SystemIcons]::Application
$tray.Text='MiniBook Control'
$tray.Add_DoubleClick({Show-Window})
$menu=New-Object Windows.Forms.ContextMenuStrip
foreach ($choice in 'Show','Silent','Performance','Fast','Normal','Open','Exit') {
    $label=@{Show='Open MiniBook Control';Silent='Silent';Performance='Performance';Fast='60 Hz';Normal='50 Hz';Open='Fan Control';Exit='Exit'}[$choice]
    $item=$menu.Items.Add($label)
    $item.Tag=$choice
    $item.Add_Click({param($s,$e) Show-Window;if ($s.Tag -eq 'Exit') {$w.Close()} elseif ($s.Tag -ne 'Show') {Dispatch $s.Tag}})
}
$tray.ContextMenuStrip=$menu;$tray.Visible=$true
$w.Add_StateChanged({if ($w.WindowState -eq 'Minimized') {$w.Hide()}})
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[timespan]::FromSeconds(1)
$script:tick=0
$timer.Add_Tick({
    $timer.Stop()
    try {
        if ($pending -and $pending.Handle.IsCompleted) {
            $job=$pending;$script:pending=$null
            try {
                $lines=$job.PS.EndInvoke($job.Handle)
                Show-Report $job.Title ($lines -join [Environment]::NewLine)
                $status.Text='Complete.'
            } finally {$job.PS.Dispose()}
        }
        if ($child -and $child.HasExited) {
            $code=$child.ExitCode;$child.Dispose();$script:child=$null
            Refresh-Panel
            $status.Text=if ($code -eq 0) {'Finished.'} else {"Stopped ($code). Check compatibility or setup logs."}
        }
        $script:tick++
        if ($tick%10 -eq 0) {Update-Live}
    } catch {$status.Text=$_.Exception.GetBaseException().Message} finally {$timer.Start()}
})
$timer.Start()
$frame=New-Object Windows.Threading.DispatcherFrame
$w.Add_Closed({$frame.Continue=$false})
try {
    $w.Show()
    [Windows.Threading.Dispatcher]::PushFrame($frame)
} finally {
    $timer.Stop()
    if ($script:pending) {$pending.PS.Stop();$pending.PS.Dispose()}
    if ($presenting) {[BookDesk]::Present($false)}
    Screen-Layer Clear
    $tray.Dispose();$menu.Dispose()
}
