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
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="MiniBook Control" Width="984" Height="686" Background="#F2F5F9"
 FontFamily="Segoe UI" FontSize="14" Foreground="#172842" WindowStartupLocation="CenterScreen">
 <Window.Resources>
  <Style TargetType="Button">
   <Setter Property="Margin" Value="0,4,7,2"/><Setter Property="Padding" Value="14,8"/>
   <Setter Property="Background" Value="#EAF1FF"/><Setter Property="Foreground" Value="#174DA4"/>
   <Setter Property="FontWeight" Value="SemiBold"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border Name="Face" CornerRadius="7" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
     <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
    </Border>
    <ControlTemplate.Triggers>
     <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="Opacity" Value="0.72"/></Trigger>
     <Trigger Property="IsPressed" Value="True"><Setter TargetName="Face" Property="Opacity" Value="0.52"/></Trigger>
     <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Face" Property="Opacity" Value="0.44"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
  <Style TargetType="TabItem">
   <Setter Property="Foreground" Value="#B8C7DE"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem">
    <Border Name="Chip" Width="163" Padding="13,10" Margin="0,2" CornerRadius="8" Background="Transparent">
     <ContentPresenter ContentSource="Header"/>
    </Border>
    <ControlTemplate.Triggers>
     <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Chip" Property="Background" Value="#253959"/></Trigger>
     <Trigger Property="IsSelected" Value="True"><Setter TargetName="Chip" Property="Background" Value="#285AD3"/><Setter Property="Foreground" Value="White"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <TabControl Name="Tabs" TabStripPlacement="Left">
  <TabControl.Template><ControlTemplate TargetType="TabControl">
   <Grid Background="#F2F5F9">
    <Grid.ColumnDefinitions><ColumnDefinition Width="189"/><ColumnDefinition/></Grid.ColumnDefinitions>
    <DockPanel Background="#101F38" LastChildFill="True">
     <StackPanel DockPanel.Dock="Top" Margin="23,25,0,22">
      <TextBlock Foreground="White" FontWeight="Bold" FontSize="21" Text="MiniBook"/>
      <TextBlock Foreground="#84B4FF" FontSize="12" FontWeight="SemiBold" Text="CONTROL    /    7.1"/>
     </StackPanel>
     <StackPanel DockPanel.Dock="Bottom" Margin="23,12,8,22">
      <TextBlock Text="CHUWI MiniBook X" Foreground="#E2EAFF" FontWeight="SemiBold"/>
      <TextBlock Text="Intel U300" Foreground="#97ADC9" FontSize="12"/>
     </StackPanel>
     <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel IsItemsHost="True" Margin="0,0,0,8"/></ScrollViewer>
    </DockPanel>
    <ContentPresenter Grid.Column="1" Name="PART_SelectedContentHost" ContentSource="SelectedContent"/>
   </Grid>
  </ControlTemplate></TabControl.Template>
 </TabControl>
</Window>
'@
$w=[Windows.Markup.XamlReader]::Parse($xaml)
$w.Width=[Math]::Min($w.Width,[Windows.SystemParameters]::WorkArea.Width)
$w.Height=[Math]::Min($w.Height,[Windows.SystemParameters]::WorkArea.Height)
$tabs=$w.FindName('Tabs')
$controls=@{}
$icons=@(0xE80F,0xE9CA,0xE83F,0xE7F4,0xEA18,0xE772,0xE713,0xE8D7,0xE946)
function Page($title) {
    $tab=New-Object Windows.Controls.TabItem
    $label=New-Object Windows.Controls.StackPanel
    $label.Orientation='Horizontal'
    $symbol=New-Object Windows.Controls.TextBlock
    $symbol.FontFamily='Segoe MDL2 Assets';$symbol.Text=[char]$icons[$tabs.Items.Count];$symbol.Width=29;$symbol.VerticalAlignment='Center'
    $caption=New-Object Windows.Controls.TextBlock
    $caption.Text=$title;$caption.FontWeight='SemiBold'
    $null=$label.Children.Add($symbol);$null=$label.Children.Add($caption)
    $tab.Header=$label
    $dock=New-Object Windows.Controls.DockPanel
    [Windows.Documents.TextElement]::SetForeground($dock,[Windows.Media.BrushConverter]::new().ConvertFromString('#172842'))
    $dock.Margin='21,14,14,10'
    $headline=New-Object Windows.Controls.TextBlock
    $headline.Text=$title;$headline.FontSize=26;$headline.FontWeight='SemiBold';$headline.Margin='1,0,0,12'
    [Windows.Controls.DockPanel]::SetDock($headline,'Top')
    $null=$dock.Children.Add($headline)
    $feedback=New-Object Windows.Controls.TextBlock
    $feedback.Margin='1,8,8,0';$feedback.Foreground='#415678'
    if (!$script:status) {$script:status=$feedback;$feedback.Text='Ready'} else {
        $binding=New-Object Windows.Data.Binding 'Text';$binding.Source=$status
        $null=$feedback.SetBinding([Windows.Controls.TextBlock]::TextProperty,$binding)
    }
    [Windows.Controls.DockPanel]::SetDock($feedback,'Bottom')
    $null=$dock.Children.Add($feedback)
    $scroll=New-Object Windows.Controls.ScrollViewer
    $scroll.VerticalScrollBarVisibility='Auto'
    $script:stack=New-Object Windows.Controls.StackPanel
    $stack.Margin='0,0,7,0'
    $scroll.Content=$stack
    $null=$dock.Children.Add($scroll)
    $tab.Content=$dock
    $null=$tabs.Items.Add($tab)
}
function Row($title,$detail) {
    $card=New-Object Windows.Controls.Border
    $card.CornerRadius=12;$card.Padding='17,13,12,13';$card.Margin='0,0,0,11'
    $card.Background='White';$card.BorderBrush='#DFE6F0';$card.BorderThickness=1
    $body=New-Object Windows.Controls.StackPanel
    $card.Child=$body
    $null=$stack.Children.Add($card)
    $heading=New-Object Windows.Controls.TextBlock
    $heading.Text=$title;$heading.Foreground='#172842';$heading.FontWeight='SemiBold';$heading.FontSize=17;$heading.Margin='0,0,0,3'
    $null=$body.Children.Add($heading)
    $note=New-Object Windows.Controls.TextBlock
    $note.Text=$detail;$note.Foreground='#526781';$note.Margin='0,0,0,6'
    $null=$body.Children.Add($note)
    $script:row=New-Object Windows.Controls.WrapPanel
    $null=$body.Children.Add($row)
    $script:note=$note
}
function Btn($id,$text) {
    $b=New-Object Windows.Controls.Button
    $b.Content=$text;$b.Tag=$id
    $b.Add_Click({param($sender,$e) Dispatch $sender.Tag})
    if ($id -in 'Prepare','Scan','Licenses','Brightness','Fast','History','Security','Devices','Updates') {$b.Background='#285AD3';$b.Foreground='White'}
    $controls.Add($id,$b)
    $null=$row.Children.Add($b)
}
function Toggle($id,$text) {
    $c=New-Object Windows.Controls.CheckBox
    $c.Content=$text;$c.Margin='0,9,16,7'
    $controls.Add($id,$c)
    $null=$row.Children.Add($c)
}
Page 'Overview'
$summary=[Windows.Markup.XamlReader]::Parse(@'
<Border xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" CornerRadius="14" Padding="21,16" Margin="0,0,0,12">
 <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0.6"><GradientStop Color="#16459B"/><GradientStop Color="#166A94" Offset="1"/></LinearGradientBrush></Border.Background>
 <StackPanel>
  <TextBlock Text="DEVICE STATUS" Foreground="#BBDAFF" FontWeight="Bold" FontSize="12"/>
  <TextBlock Name="Live" FontSize="22" Foreground="White" FontWeight="SemiBold" Margin="0,6"/>
  <TextBlock Name="Policy" Foreground="#E2F1FF"/>
 </StackPanel>
</Border>
'@)
$null=$stack.Children.Add($summary)
$live=$summary.FindName('Live');$policy=$summary.FindName('Policy')
Row 'Power mode' 'Change the Windows performance preference for the current power source.'
$modeText=$note
Btn Eco 'Best efficiency'
Btn NormalMode 'Balanced'
Btn Boost 'Best performance'
Row 'Display brightness' 'Adjust the built-in display without leaving Control.'
$slider=New-Object Windows.Controls.Slider
$slider.Minimum=10;$slider.Maximum=100;$slider.Width=220;$slider.Margin='0,12,12,2'
$slider.Value=50
$null=$row.Children.Add($slider)
Btn Brightness 'Apply 50%'
$slider.Add_ValueChanged({$controls.Brightness.Content="Apply $([int]$slider.Value)%"})
try {$slider.Value=(Get-CimInstance WmiMonitorBrightness -Namespace root/wmi -ErrorAction Stop|Where-Object Active|Select-Object -First 1).CurrentBrightness}
catch {$controls.Brightness.IsEnabled=$false;$note.Text='Windows did not expose brightness control.'}
Row 'Quick actions' 'Compare battery drain, inspect cooling or check your Windows license.'
Btn GoHistory 'Battery health'
Btn GoFan 'Fan controls'
Btn GoLicense 'License status'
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
Btn Profiles 'Battery profiles'
Row 'Fan Control  /  optional hardware plugin' 'Checking compatibility...'
$fanNote=$note
Btn Prepare 'Prepare sensor plugin'
Btn Open 'Live sensors'
Btn Profile 'Boost for 30 s'
Btn StopFan 'Return to firmware'
$controls.StopFan.IsEnabled=$false
Btn Thermal 'Windows sensors'
Row 'Hardware requirements' 'Requires PawnIO and the verified plugin. Preparation downloads dependencies without starting Fan Control. Sensor mode lasts two minutes. Boost requests full cooling only with confirmed rotation. Stop other fan controllers first.'

Page 'Battery'
Row 'Battery health and sleep' 'Battery estimates use the current discharge rate. Light workloads, charging and firmware rounding can make them unreliable.'
Btn History 'Health and sleep drain'
Btn Benchmark 'Start discharge test'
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

Btn Defender 'Windows Security'
Page 'Devices'
Row 'Drivers and hardware' 'Check device status and compare installed OEM driver INF files with the RP11D manifest. An unfamiliar version can be legitimate.'
Btn Devices 'Hardware diagnostics'
Btn Drivers 'Driver signatures'
Btn Pack 'Check offline archive'
Btn Repair 'Repair drivers'
Btn DriverUpdate 'Optional updates'
Row 'Functional checks' 'Open each Windows test and check the actual picture, input or sound. Connect an accessory to test Bluetooth.'
Btn Camera 'Camera'
Btn Sound 'Speakers and mic'
Btn Wifi 'Wi-Fi'
Btn Bluetooth 'Bluetooth'
Btn TouchTest 'Touch calibration'
Page 'Customize'
Row 'File Explorer' 'Select an individual change. Restore brings back saved settings and keeps later edits.'
Btn HideFileExt 'Show file extensions'
Btn Hidden 'Show hidden files'
Btn LaunchTo 'Open This PC'
Btn TaskbarAl 'Left-align taskbar'
Btn ShowTaskViewButton 'Hide Task View'
Btn RevertStyle 'Restore'
Row 'Optional Windows apps' 'Remove an app for this account only. Local app data may be lost. Reinstall from Microsoft Store if needed.'
$inventory=$note
$picker=New-Object Windows.Controls.ComboBox
$picker.MinWidth=210;$picker.Margin='0,4,9,2';$picker.Padding='7'
$null=$row.Children.Add($picker)
Btn Scan 'Scan apps'
Btn Remove 'Remove selected'
$controls.Remove.IsEnabled=$false
Row 'Battery profiles' 'Apply one of the original battery presets. These affect processor preference and idle timers on battery.'
foreach ($preset in 'Everyday','Endurance','Reader','Studio','Quiet','Responsive','Restore') {Btn "Preset$preset" $preset}
Page 'Licensing'
Row 'Windows and Office' 'Check the activation state and license channel reported by Windows. No key is displayed or saved.'
Btn Licenses 'Check licenses'
Btn Retry 'Retry Windows activation'
Row 'Activation support' 'Retry uses your installed Windows license through Microsoft Software Protection. It may contact the activation server. A new product key or purchase requires Windows setup. Subscription-based Office may be absent from this report.'
Page 'Tools'
Row 'MiniBook updates' 'Online checks happen only on request. Verify the downloaded ZIP against the project README before running Setup.'
Btn Updates 'Check version'
Btn Setup 'Download Setup'
Btn Picks 'Install selected ISO apps'
Row 'Integrated features' 'Power modes, battery reports and cooling are built into Control. Customize manages apps and Explorer. Licensing uses Windows services. The U300 sensor adapter uses the moneytoo plugin through its public interface.'
Btn Credits 'About integrations'
$links=@{
    Pad='ms-settings:devices-touchpad';Scale='ms-settings:display';Power='ms-settings:powersleep';HDR='ms-settings:display'
    Wifi='ms-settings:network-wifi';Bluetooth='ms-settings:bluetooth';Sound='ms-settings:sound';Camera='microsoft.windows.camera:'
    Defender='windowsdefender:';Keyboard='osk.exe'
    DriverUpdate='ms-settings:windowsupdate-optionalupdates';Color='colorcpl.exe';Calibrate='dccw.exe';TouchTest='TabletPC.cpl'
}
$script:pending=$null
$script:bench=$null
$script:tint=$null
$script:presenting=$false
$script:priorAC=$null
$script:lastLow=$script:lastHigh=$false
$script:child=$null
$reportPanel=New-Object Windows.Controls.Border
$reportPanel.Background='White';$reportPanel.CornerRadius=9;$reportPanel.Padding=10;$reportPanel.Margin='0,0,0,12'
$reportContent=New-Object Windows.Controls.StackPanel
$reportTitle=New-Object Windows.Controls.TextBlock
$reportTitle.FontWeight='SemiBold';$reportTitle.FontSize=16;$reportTitle.Foreground='#172842'
$box=New-Object Windows.Controls.TextBox
$box.IsReadOnly=$true;$box.MaxHeight=270;$box.MinHeight=68;$box.FontFamily='Consolas';$box.VerticalScrollBarVisibility='Auto';$box.HorizontalScrollBarVisibility='Auto'
$box.BorderThickness=0;$box.Padding='0,8'
$close=New-Object Windows.Controls.Button
$close.Content='Dismiss';$close.HorizontalAlignment='Left'
$close.Add_Click({$reportPanel.Visibility='Collapsed'})
foreach ($el in $reportTitle,$box,$close) {$null=$reportContent.Children.Add($el)}
$reportPanel.Child=$reportContent
function Show-Report($title,$text) {
    $scroll=$tabs.SelectedItem.Content.Children[2]
    if ($reportPanel.Parent) {$reportPanel.Parent.Children.Remove($reportPanel)}
    $scroll.Content.Children.Insert(0,$reportPanel)
    $reportPanel.Visibility='Visible'
    $reportTitle.Text=$title
    $box.Text=$text
    $scroll.ScrollToTop()
}
function Read-Mode {
    try {$modeText.Text=& "$base\SystemTools.ps1" Current} catch {$modeText.Text='Windows power preference unavailable.'}
}
function Scan-Apps {
    $installedApps=@(& "$base\SystemTools.ps1" Inventory)
    $picker.ItemsSource=$installedApps
    $picker.SelectedIndex=0
    $controls.Remove.IsEnabled=$installedApps.Count -gt 0
    $inventory.Text="$($installedApps.Count) matching optional apps. Removal can erase app data."
}
Read-Mode
$stopFan=New-Object Threading.EventWaitHandle($false,[Threading.EventResetMode]::ManualReset,"Local\MiniBookStop$PID")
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
        $fanNote.Text=if (!$f.Compatible) {'Unsupported BIOS or model. Hardware controls are locked.'}
            elseif (!$f.Prepared) {'Matching BIOS. Prepare the verified plugin to enable sensor access.'}
            elseif (!$f.PawnIO) {'Plugin ready. Install PawnIO separately and reopen Control to enable sensors.'}
            elseif ($f.Running) {'Close Fan Control before using the embedded sensors.'}
            else {'Plugin ready. Start a sensor session to check temperature and RPM.'}
        $controls.Prepare.IsEnabled=$f.Compatible -and !$f.Prepared
        $controls.Open.IsEnabled=$controls.Profile.IsEnabled=$f.Compatible -and $f.Prepared -and $f.PawnIO -and !$f.Running
    } catch {$fanNote.Text=$_.Exception.Message}
    try {$script:screen=& "$base\Display.ps1" -Action Inspect} catch {$script:screen=$null}
    $controls.Pack.IsEnabled=$controls.Repair.IsEnabled=Test-Path -LiteralPath "$base\U300.zip"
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
            Setup {Start-JobView $id Downloads Package $id}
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
            GoFan {$tabs.SelectedIndex=1}
            GoHistory {$tabs.SelectedIndex=2;Dispatch History}
            GoLicense {$tabs.SelectedIndex=7;Dispatch Licenses}
            Profiles {$tabs.SelectedIndex=6}
            Credits {Show-Report 'Integration notes' (@(
                'MiniBook Toolkit   /   geladons   /   independent power and battery controls'
                'Winhance   /   memstechtips   /   native Explorer and app management'
                'MAS   /   massgravel   /   license diagnostics via Windows only'
                'FanControl.MiniBookXU300 v0.1   /   moneytoo   /   optional plugin'
                'FanControl.Plugins V291   /   Rem0o   /   optional interface'
                'No third-party activation scripts run in this panel.'
            ) -join [Environment]::NewLine)}
            {$_ -in 'Eco','NormalMode','Boost'} {
                $pick=if ($id -eq 'NormalMode') {'Normal'} else {$id}
                if(Ask "Change the current Windows power preference to $pick?") {$modeText.Text=& "$base\SystemTools.ps1" $pick}
            }
            Brightness {$status.Text=& "$base\SystemTools.ps1" Brightness -Level ([int]$slider.Value)}
            Licenses {Start-JobView Licenses SystemTools Action Licenses}
            Retry {if(Ask 'Ask Microsoft to activate the installed Windows license?') {Run-Helper SystemTools '-Action Retry' -Admin}}
            Scan {Scan-Apps}
            Repair {if (Ask 'Reinstall matching drivers from the offline pack? The screen can blink. Restart afterward.') {Run-Helper Drivers '' -Admin}}
            Remove {
                $app=$picker.SelectedItem
                if($app -and (Ask "Remove $app from this account? Its data may be lost.")) {
                    $status.Text=& "$base\SystemTools.ps1" Remove -Selection $app
                    Scan-Apps
                }
            }
            {$_ -in 'Hidden','HideFileExt','LaunchTo','TaskbarAl','ShowTaskViewButton','RevertStyle'} {
                if($id -eq 'RevertStyle') {$status.Text=& "$base\SystemTools.ps1" Restore}
                else {$status.Text=& "$base\SystemTools.ps1" Style -Selection $id}
            }
            {$_ -like 'Preset*'} {
                $level=$id.Substring(6)
                if (Ask "Apply $level battery settings?") {Run-Helper Power "-Mode $level" -Admin}
            }
            StopFan {$null=$stopFan.Set()}
            {$_ -in 'Open','Profile'} {
                $tabs.SelectedIndex=1
                if (!$controls[$id].IsEnabled) {throw 'Check plugin readiness and install PawnIO separately.'}
                $op=if ($id -eq 'Open') {'Monitor'} else {'Boost'}
                if (Ask "Start $op with the U300 plugin? Close other fan controllers first. Boost requests maximum fan duty for up to 30 seconds.") {
                    if ($child) {throw 'A MiniBook operation is already running.'}
                    $null=$stopFan.Reset()
                    Run-Helper FanSession "-Mode $op -ParentId $PID" -Admin
                    $controls.StopFan.IsEnabled=$true
                }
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
    if ($tabs.Items.Count -ne 9 -or $controls.Count -lt 54 -or !$controls.Profile) {throw 'Incomplete dashboard.'}
    "Loaded $($controls.Count) controls. $($live.Text)  $($policy.Text)"
    $fanNote.Text
    $stopFan.Dispose();$w.Close();return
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
        if ($child -and !$child.HasExited -and [IO.File]::Exists("$base\Fan-$PID.txt")) {
            $fanNote.Text=[IO.File]::ReadAllText("$base\Fan-$PID.txt")
        }
        if ($child -and $child.HasExited) {
            $controls.StopFan.IsEnabled=$false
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
    $null=$stopFan.Set();$stopFan.Dispose()
    $tray.Dispose();$menu.Dispose()
}
