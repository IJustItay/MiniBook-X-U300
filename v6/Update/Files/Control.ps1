param([switch]$ValidateOnly)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName System.Windows.Forms
$base = $PSScriptRoot
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="MiniBook Control   /   U300" FontFamily="Segoe UI" FontSize="14" Width="630" Height="702"
        WindowStartupLocation="CenterScreen" Background="#F3F6F7" Foreground="#182E35">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="11,8"/>
      <Setter Property="Foreground" Value="#124F52"/>
      <Setter Property="Background" Value="White"/>
      <Setter Property="BorderBrush" Value="#B7CED1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,3,8,3"/>
      <Setter Property="MinHeight" Value="36"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="heading" TargetType="TextBlock">
      <Setter Property="FontSize" Value="18"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,14,0,5"/>
    </Style>
    <Style TargetType="TabItem">
      <Setter Property="Padding" Value="15,9"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Background" Value="#E0EBEC"/>
      <Setter Property="BorderBrush" Value="#C6DADA"/>
      <Setter Property="Foreground" Value="#123D42"/>
      <Setter Property="Cursor" Value="Hand"/>
    </Style>
    <Style TargetType="ScrollViewer">
      <Setter Property="VerticalScrollBarVisibility" Value="Auto"/>
      <Setter Property="HorizontalScrollBarVisibility" Value="Disabled"/>
      <Setter Property="PanningMode" Value="VerticalOnly"/>
    </Style>
    <Style x:Key="note" TargetType="TextBlock">
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Foreground" Value="#435D65"/>
      <Setter Property="Margin" Value="0,0,7,7"/>
    </Style>
    <Style x:Key="primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#15635D"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="#15635D"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="#103A3F"/></Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <DockPanel>
    <Border DockPanel.Dock="Top" Background="#11383F" Padding="22,13,22,14">
      <StackPanel>
        <TextBlock Text="CHUWI     /     MINIBOOK X     /     U300     /     V6" Foreground="#A9EAD8" FontSize="12" FontWeight="SemiBold"/>
        <TextBlock Text="MiniBook Control" FontSize="25" Foreground="White" FontWeight="SemiBold"/>
        <TextBlock Name="PowerState" Text="Checking battery" TextWrapping="Wrap" Foreground="#D3ECEB" Margin="0,3,0,0"/>
      </StackPanel>
    </Border>
    <Border DockPanel.Dock="Bottom" Background="#E3F3EE" Padding="20,10">
      <TextBlock Name="Status" Text="Ready. Plugged-in power settings stay unchanged." TextWrapping="Wrap" Foreground="#145951"/>
    </Border>
    <TabControl Name="Pages" Margin="12,12,12,10" Padding="0" Background="White" BorderBrush="#C6DADA">
      <TabItem Header="Modes">
        <ScrollViewer><StackPanel TextElement.FontWeight="Normal" Margin="17,0,9,14">
          <TextBlock Text="Battery presets" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="Select a preset to apply it to the current Windows power plan."/>
          <Grid>
            <Grid.ColumnDefinitions><ColumnDefinition Width="126"/><ColumnDefinition Width="75"/><ColumnDefinition Width="63"/><ColumnDefinition Width="64"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <Grid.RowDefinitions><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/></Grid.RowDefinitions>
            <TextBlock Grid.Column="0" Text="Mode" FontSize="12" Foreground="#526970" Margin="0,3,0,4" FontWeight="SemiBold"/>
            <TextBlock Grid.Column="1" Text="Screen off" FontSize="12" Foreground="#526970" Margin="0,3,0,4" FontWeight="SemiBold"/>
            <TextBlock Grid.Column="2" Text="Sleep" FontSize="12" Foreground="#526970" Margin="0,3,0,4" FontWeight="SemiBold"/>
            <TextBlock Grid.Column="3" Text="Saver" FontSize="12" Foreground="#526970" Margin="0,3,0,4" FontWeight="SemiBold"/>
            <TextBlock Grid.Column="4" Text="Use" FontSize="12" Foreground="#526970" Margin="0,3,0,4" FontWeight="SemiBold"/>
            <Button Name="Everyday" Grid.Row="1" Content="Everyday" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="1" Grid.Column="1" Text="4 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="1" Grid.Column="2" Text="8 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="1" Grid.Column="3" Text="40%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="1" Grid.Column="4" Text="Mixed tasks" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <Button Name="Endurance" Grid.Row="2" Content="Endurance" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="2" Grid.Column="1" Text="2 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="2" Grid.Column="2" Text="5 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="2" Grid.Column="3" Text="80%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="2" Grid.Column="4" Text="Longest runtime target" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <Button Name="Quiet" Grid.Row="3" Content="Quiet" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="3" Grid.Column="1" Text="5 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="3" Grid.Column="2" Text="10 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="3" Grid.Column="3" Text="50%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="3" Grid.Column="4" Text="Light work, boost off" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <Button Name="Reader" Grid.Row="4" Content="Reader" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="4" Grid.Column="1" Text="10 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="4" Grid.Column="2" Text="15 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="4" Grid.Column="3" Text="60%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="4" Grid.Column="4" Text="Reading, boost off" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <Button Name="Studio" Grid.Row="5" Content="Studio" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="5" Grid.Column="1" Text="8 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="5" Grid.Column="2" Text="20 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="5" Grid.Column="3" Text="30%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="5" Grid.Column="4" Text="Sketching and editing" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <Button Name="Responsive" Grid.Row="6" Content="Responsive" Margin="0,3,12,3"/>
            <TextBlock Grid.Row="6" Grid.Column="1" Text="5 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="6" Grid.Column="2" Text="12 min" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="6" Grid.Column="3" Text="25%" TextWrapping="Wrap" VerticalAlignment="Center"/>
            <TextBlock Grid.Row="6" Grid.Column="4" Text="Faster bursts" TextWrapping="Wrap" VerticalAlignment="Center"/>
          </Grid>
          <TextBlock Style="{StaticResource note}" Margin="0,10,7,7" Text="Saver is the battery level at which Windows starts conserving energy. Endurance, Quiet and Reader disable CPU boost where supported. Fan control stays automatic."/>
          <WrapPanel><Button Name="Restore" Content="Restore power settings"/><Button Name="Battery" Content="Battery report"/><Button Name="Startup" Content="Startup apps"/></WrapPanel>
        </StackPanel></ScrollViewer>
      </TabItem>
      <TabItem Header="Apps">
        <ScrollViewer><StackPanel TextElement.FontWeight="Normal" Margin="17,0,9,14">
          <TextBlock Text="Choose your tools" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="Download saves installers in Downloads. Install uses WinGet. Both ArtCraft apps are download only. Point to a name for details."/>
          <WrapPanel><Button Name="Download" Content="Download selected" Style="{StaticResource primary}"/><Button Name="Install" Content="Install with WinGet"/><Button Name="ClearApps" Content="Clear"/><TextBlock Name="Counter" VerticalAlignment="Center" Foreground="#17665F"/></WrapPanel>
          <StackPanel Name="Catalog"/>
          <WrapPanel Margin="0,9,0,0"><Button Name="CraftSite" Content="ArtCraft apps"/><Button Name="AppInstaller" Content="Get App Installer"/></WrapPanel>
        </StackPanel></ScrollViewer>
      </TabItem>
      <TabItem Header="Dual boot">
        <ScrollViewer><StackPanel TextElement.FontWeight="Normal" Margin="17,0,9,14">
          <TextBlock Text="Windows + CachyOS GNOME" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="Start with a full backup and your recovery key. Read the guide before changing encryption, Secure Boot or partitions."/>
          <WrapPanel><Button Name="Guide" Content="Read guide" Style="{StaticResource primary}"/><Button Name="ExportKit" Content="Save GNOME kit"/><Button Name="CachySite" Content="CachyOS site"/></WrapPanel>
          <TextBlock Text="1   Check the Windows disk" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="Choose the total space for Linux. The check needs administrator access and only reads settings. It never resizes or formats drives."/>
          <WrapPanel>
            <ComboBox Name="Space" SelectedIndex="1" Width="108" FontSize="14" Padding="9,5" VerticalContentAlignment="Center" Margin="0,3,8,3">
              <ComboBoxItem>64 GiB</ComboBoxItem><ComboBoxItem>96 GiB</ComboBoxItem><ComboBoxItem>128 GiB</ComboBoxItem><ComboBoxItem>192 GiB</ComboBoxItem>
            </ComboBox>
            <Button Name="Review" Content="Check readiness"/><Button Name="Drives" Content="Disk Management"/>
          </WrapPanel>
          <TextBlock Text="2   Prepare a separate USB" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="Verify a Desktop ISO (261123 or 260809). Use Rufus from Apps to write it to a spare USB. This erases the USB."/>
          <WrapPanel><Button Name="Verify" Content="Verify ISO"/><Button Name="Linux" Content="Get Desktop 261123 (3.3 GB)"/></WrapPanel>
          <TextBlock Text="3   Choose a boot device" Style="{StaticResource heading}"/>
          <TextBlock Style="{StaticResource note}" Text="In Windows Advanced startup, select Use a device if available. After installation, use the Limine menu to switch systems."/>
          <WrapPanel><Button Name="BootMenu" Content="Restart to Advanced startup"/><Button Name="Recovery" Content="Recovery settings"/></WrapPanel>
        </StackPanel></ScrollViewer>
      </TabItem>
      <TabItem Header="Device">
        <ScrollViewer><StackPanel TextElement.FontWeight="Normal" Margin="17,0,9,14">
        <TextBlock Style="{StaticResource heading}" Text="Internal display"/>
        <TextBlock Name="DisplayState" TextWrapping="Wrap" Foreground="#50636A" Margin="0,0,8,6"/>
        <WrapPanel>
          <Button Name="Normal" Content="50 Hz  /  Default" ToolTip="Restore the original timing and remove automatic 60 Hz"/>
          <Button Name="Fast" Content="60 Hz  /  Experimental" ToolTip="Test on this screen and save for sign-in"/>
        </WrapPanel>
        <TextBlock Style="{StaticResource note}" Text="A brief blink is normal. Keep 60 Hz only if the picture stays clear. Esc or a 35-second timeout returns to 50 Hz. Hold Esc during sign-in to disable 60 Hz."/>
        <TextBlock Style="{StaticResource heading}" Text="Privacy and background activity"/>
        <TextBlock Name="PrivacyState" TextWrapping="Wrap" Foreground="#50636A" Margin="0,0,8,6"/>
        <WrapPanel><Button Name="Apply" Content="Apply preferences"/><Button Name="Undo" Content="Undo preferences"/><Button Name="Diagnostics" Content="Diagnostics"/></WrapPanel>
        <TextBlock Text="Maintenance" Style="{StaticResource heading}"/>
        <WrapPanel><Button Name="Repair" Content="Repair drivers"/><Button Name="Logs" Content="Logs and files"/><Button Name="Update" Content="Windows Update"/></WrapPanel>
          <TextBlock Text="Help" Style="{StaticResource heading}"/>
          <WrapPanel><Button Name="Manual" Content="MiniBook guide"/><Button Name="Touch" Content="Touchpad"/><Button Name="Rotation" Content="Scale and rotation"/></WrapPanel>
        </StackPanel></ScrollViewer>
      </TabItem>
    </TabControl>
  </DockPanel>
</Window>
'@
$form = [Windows.Markup.XamlReader]::Parse($xaml)
$form.Width = [Math]::Min($form.Width,[System.Windows.SystemParameters]::WorkArea.Width)
$form.Height = [Math]::Min($form.Height,[System.Windows.SystemParameters]::WorkArea.Height)
$controls = @{}
foreach ($id in [regex]::Matches($xaml,' Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }) {
    $controls[$id]=$form.FindName($id)
    if (!$controls[$id]) {throw "Missing control $id"}
}
$items=@(& "$base\Apps.ps1" -Mode Catalog)
$boxes=@()
function Get-Picks {
    foreach ($box in $boxes) { if ($box.IsChecked) { [int]$box.Tag } }
}
function Update-Picks {
    $p=@(Get-Picks)
    $controls.Counter.Text="$($p.Count) selected"
    $controls.Download.IsEnabled=$p.Count -gt 0
    $controls.Install.IsEnabled=@($p | Where-Object { $items[$_].Id -notin 'studio','launcher' }).Count -gt 0
    $controls.ClearApps.IsEnabled=$p.Count -gt 0
}
foreach ($group in 'Creative','Daily','Tools') {
    $label=New-Object Windows.Controls.TextBlock
    $label.Text=$group
    $label.Style=$form.Resources['heading']
    [void]$controls.Catalog.Children.Add($label)
    $grid=New-Object Windows.Controls.Primitives.UniformGrid
    $grid.Columns=3
    [void]$controls.Catalog.Children.Add($grid)
    for ($i=0;$i -lt $items.Count;$i++) {
        $item=$items[$i]
        if ($item.Group -ne $group) {continue}
        $box=New-Object Windows.Controls.CheckBox
        $box.Tag=$i
        $text=New-Object Windows.Controls.TextBlock
        $text.Text=$item.Name
        $text.TextWrapping='Wrap'
        $box.Content=$text
        $box.ToolTip=$item.Hint
        $box.MinHeight=32
        $box.Margin='0,1,4,1'
        $box.VerticalContentAlignment='Center'
        $box.Cursor='Hand'
        $box.Add_Click({Update-Picks})
        $boxes+=$box
        [void]$grid.Children.Add($box)
    }
}
Update-Picks
function Confirm-Choice([string]$Message) {
    return [Windows.MessageBox]::Show($form,$Message,'MiniBook Control','YesNo','Question','No') -eq 'Yes'
}
function Open-Console([string]$Action) {
    $run=@{FilePath="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe";WindowStyle='Normal';WorkingDirectory=$base}
    $options='-NoProfile -NoLogo -STA -ExecutionPolicy RemoteSigned -File "'
    if ($Action -eq 'Review') {
        $size=@(64,96,128,192)[$controls.Space.SelectedIndex]
        $run.Verb='RunAs'
        $run.ArgumentList=$options+$base+'\BootCheck.ps1" -GiB '+$size
    } elseif ($Action -in 'Download','Install','Linux','Verify') {
        $run.ArgumentList=$options+$base+'\Apps.ps1" -Mode '+$Action
        if ($Action -in 'Download','Install') {
            $p=@(Get-Picks)
            if (!$p.Count) {return}
            $list=($items[$p].Name -join ', ')
            if ($Action -eq 'Install' -and !(Confirm-Choice ("Install selected WinGet apps now? ArtCraft installers are saved only. Review any prompts in the console."+[Environment]::NewLine+[Environment]::NewLine+$list))) {return}
            $run.ArgumentList+=' -Pick '+($p -join ',')
        }
        if ($Action -eq 'Linux' -and !(Confirm-Choice 'Download CachyOS Desktop 261123 to Downloads and verify its checksum? Allow at least 4 GB of free space.')) {return}
    } else { throw 'Unknown operation.' }
    Start-Process @run
    $controls.Status.Text='Follow the separate window for progress, prompts and results.'
}
function Open-Guide([string]$Name) {
    Start-Process -FilePath "$env:SystemRoot\System32\notepad.exe" -ArgumentList ('"'+$base+'\'+$Name+'"')
}
function Update-Panel {
    try {
        $panel=& "$base\Display.ps1" -Action Inspect
        $next=if ($panel.Saved) {'60 Hz at sign-in'} else {'Automatic 60 Hz off'}
        $now=if ($panel.Hz) {"Windows reports $($panel.Hz) Hz"} else {'Use the built-in screen alone'}
        $controls.DisplayState.Text="$now    /    $next"
        $controls.Fast.IsEnabled=($panel.Hz -eq 50 -or ($panel.Hz -eq 60 -and !$panel.Saved))
        if ($panel.Hz -eq 60) {$controls.Fast.Content=if ($panel.Saved) {'60 Hz  /  Saved'} else {'Save 60 Hz at sign-in'}}
        else {$controls.Fast.Content='60 Hz  /  Experimental'}
    } catch {
        $controls.DisplayState.Text='Display check unavailable. See the MiniBook guide.'
        $controls.Fast.IsEnabled=$false
    }
    $power = [Windows.Forms.SystemInformation]::PowerStatus
    $pct = [math]::Round($power.BatteryLifePercent*100)
    $battery = if ($pct -ge 0 -and $pct -le 100) {"$pct% remaining"} else {'Battery unavailable'}
    if ($power.PowerLineStatus -eq 'Online') { $battery += '  /  Plugged in' }
    $last = 'Windows defaults'
    try {
        $null = & "$base\Power.ps1" -Mode Inspect -WarningAction SilentlyContinue
        $plan = [MiniBook.PowerApi]::Active()
        $file = Join-Path $base "mode-$plan.txt"
        if (Test-Path -LiteralPath $file) { $last = (Get-Content -LiteralPath $file -Raw).Trim() }
        if ($last -eq 'Restore') { $last='Original settings' }
    } catch { $last = 'Unavailable' }
    $controls.PowerState.Text = "$battery    -    Last preset: $last"
    foreach ($key in 'Everyday','Endurance','Responsive','Quiet','Reader','Studio') {
        $controls[$key].Background = if ($key -eq $last) { '#C9F0E3' } else { '#FFFFFF' }
    }
    try {
        $preferences=@(& "$base\Privacy.ps1" -Mode Inspect)
        $count=@($preferences | Where-Object Matches).Count
        $controls.PrivacyState.Text = "$count of $($preferences.Count) stored settings match."
        if ($count -ne $preferences.Count) {
            $diff=($preferences | Where-Object {!$_.Matches}).Setting -join ', '
            $controls.PrivacyState.Text+=" Check: $diff."
        }
    } catch { $controls.PrivacyState.Text='Could not read preferences. See Privacy.log in Logs and files.' }
}
function Invoke-AdminTask([string]$Task) {
    if ($Task -in 'Fast','Normal') {
        $argsText = '-STA -File "' + $base + '\Display.ps1" -Action ' + $Task
    } elseif ($Task -eq 'Repair') {
        if ([Windows.MessageBox]::Show($form,'Reinstall matching drivers from the U300 archive? The display may blink. Restart afterward.','Repair drivers','YesNo','Question') -ne 'Yes') {return}
        $argsText = '-File "' + $base + '\Drivers.ps1"'
    } elseif ($Task -in 'Apply','Undo') {
        $action = if ($Task -eq 'Apply') {
            'Reduce optional diagnostics, personalization and background work for this device and user? Windows and Edge may mark settings as managed.'
        } else {
            'Restore saved privacy and background settings for this device and user? This may re-enable optional data sharing. Power settings and installed apps stay the same.'
        }
        if ([Windows.MessageBox]::Show($form,$action,'Privacy and background activity','YesNo','Question') -ne 'Yes') {return}
        $argsText = '-File "' + $base + '\Privacy.ps1" -Mode ' + $Task
    } else {
        $argsText = '-File "' + $base + '\Power.ps1" -Mode ' + $Task
    }
    $psFile = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $proc = Start-Process -FilePath $psFile -Verb RunAs -ArgumentList ("-NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned " + $argsText) -PassThru -WindowStyle Hidden
    $form.IsEnabled=$false
    $controls.Status.Text = switch ($Task) {
        'Fast' {'Checking the screen and the 50 Hz fallback. The screen may blink.'}
        'Normal' {'Removing automatic 60 Hz and restoring the original timing.'}
        default {"Applying $Task. Please wait."}
    }
    $script:currentTask=$Task
    $script:child=$proc
    $poll.Start()
}
$poll=New-Object Windows.Threading.DispatcherTimer
$poll.Interval=[TimeSpan]::FromMilliseconds(500)
$poll.Add_Tick({
    if ($script:child.HasExited) {
        $poll.Stop()
        $form.IsEnabled=$true
        if ($script:currentTask -in 'Fast','Normal') {
            if ($script:child.ExitCode -eq 2) {
                $controls.Status.Text='60 Hz cancelled. Restart Windows for a full 50 Hz reset.'
            } elseif ($script:child.ExitCode -ne 0) {
                $controls.Status.Text='Display change incomplete. See Display.log in Logs and files.'
            } elseif ($script:currentTask -eq 'Fast') {
                $controls.Status.Text='60 Hz verified and saved for sign-in. Select 50 Hz to undo.'
            } else {
                $controls.Status.Text='50 Hz selected. Restart Windows to fully reset the Intel driver.'
            }
        } elseif ($script:currentTask -in 'Apply','Undo') {
            if ($script:child.ExitCode -ne 0) {
                $controls.Status.Text = 'Some preferences could not be changed. See Privacy.log in Logs and files.'
            } else {
                $controls.Status.Text = 'Preferences processed. Restart Windows for all supported changes to take effect.'
            }
        } elseif ($script:child.ExitCode -ne 0) {
            $controls.Status.Text = "$script:currentTask failed. Check the active plan or Drivers.log."
        } elseif ($script:currentTask -eq 'Repair') {
            $controls.Status.Text = 'Driver packages processed. Restart Windows now.'
        } else {
            $controls.Status.Text = 'Battery settings updated. Windows may override some CPU preferences.'
        }
        $script:child.Dispose()
        Update-Panel
    }
})
$handler = {
    param($sender,$eventArgs)
    try {
        switch ($sender.Name) {
            'ClearApps' {foreach ($box in $boxes) {$box.IsChecked=$false}; Update-Picks}
            {$_ -in 'Download','Install','Review','Verify','Linux'} {Open-Console $sender.Name}
            'CraftSite' {Start-Process 'https://www.getartcraft.com/apps'}
            'AppInstaller' {Start-Process 'ms-windows-store://pdp/?ProductId=9NBLGGH4NNS1'}
            'CachySite' {Start-Process 'https://cachyos.org/download/'}
            'Guide' {Open-Guide 'Dual boot.txt'}
            'Manual' {
                if (Test-Path -LiteralPath "$base\Start here v6.txt") { Open-Guide 'Start here v6.txt' } else {Open-Guide 'Start here.txt'}
            }
            'ExportKit' {
                $save=New-Object Microsoft.Win32.SaveFileDialog
                $save.Filter='Zip archive (*.zip)|*.zip'
                $save.FileName='MiniBook-CachyOS-GNOME.zip'
                if ($save.ShowDialog($form)) {
                    [IO.File]::Copy((Join-Path $base 'MiniBook-CachyOS-GNOME.zip'),$save.FileName,$false)
                    $controls.Status.Text='Kit saved. Extract it in GNOME and open Dual boot.txt.'
                }
            }
            'Drives' { Start-Process -FilePath "$env:SystemRoot\System32\mmc.exe" -ArgumentList ('"'+$env:SystemRoot+'\System32\diskmgmt.msc"') }
            'Recovery' {Start-Process 'ms-settings:recovery'}
            'Touch' {Start-Process 'ms-settings:devices-touchpad'}
            'Rotation' {Start-Process 'ms-settings:display'}
            'BootMenu' {
                if (Confirm-Choice 'Restart this computer immediately to Advanced startup? Save your work and close all apps before choosing Yes.') {
                    & "$env:SystemRoot\System32\shutdown.exe" /r /o /t 0
                    if ($LASTEXITCODE -ne 0) {throw 'Restart request failed. Try Recovery settings.'}
                }
            }
            'Startup' { Start-Process 'ms-settings:startupapps' }
            'Diagnostics' { Start-Process 'ms-settings:privacy-feedback' }
            'Update' { Start-Process 'ms-settings:windowsupdate' }
            'Logs' { Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList ('"'+$base+'"') }
            'Battery' {
                $report=Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("MiniBook-Battery-{0}.html" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
                & "$env:SystemRoot\System32\powercfg.exe" /batteryreport /output $report | Out-Null
                if ($LASTEXITCODE -ne 0) {throw 'Windows could not create a battery report.'}
                Start-Process -FilePath $report
                $controls.Status.Text='Battery report saved in Documents.'
            }
            default { Invoke-AdminTask $sender.Name }
        }
    } catch { $controls.Status.Text=$_.Exception.Message }
}
foreach ($entry in $controls.Values) {
    if ($entry -is [Windows.Controls.Button]) { $entry.Add_Click($handler) }
}
Update-Panel
if ($ValidateOnly) {
    if ($boxes.Count -ne 19 -or @(Get-Picks).Count -ne 0) {throw 'Unexpected app selection'}
    foreach ($i in 0..3) {
        $controls.Pages.SelectedIndex=$i
        $form.Measure((New-Object Windows.Size(600,620)))
    }
    if ($controls.Count -ne 42 -or !$controls.Rotation -or !$controls.Fast -or !$controls.Normal -or !$controls.DisplayState) {throw 'Unexpected device controls'}
    "Loaded $($controls.Count) controls. $($controls.DisplayState.Text) $($controls.PowerState.Text) $($controls.PrivacyState.Text)"
    $form.Close()
    return
}
[void]$form.ShowDialog()
