#Requires -Version 5.1
param([switch]$ValidateOnly)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,System.Windows.Forms
. "$PSScriptRoot\Options.ps1"
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 Title="MiniBook Setup" FontFamily="Segoe UI" FontSize="14" Background="#F3F6F7"
 Foreground="#122E38" Width="656" Height="670" WindowStartupLocation="CenterScreen">
 <Window.Resources>
  <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
  <Style TargetType="RadioButton"><Setter Property="FontSize" Value="17"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
  <Style TargetType="Button"><Setter Property="Background" Value="#E2EDEF"/><Setter Property="Foreground" Value="#113840"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="15,7"/><Setter Property="Margin" Value="6,0,0,0"/></Style>
  <Style TargetType="TextBox"><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="Padding" Value="6,2"/><Setter Property="BorderBrush" Value="#BFCFD2"/></Style>
 </Window.Resources>
 <DockPanel Margin="24,18">
  <StackPanel DockPanel.Dock="Bottom" Margin="0,10,0,0">
   <ProgressBar Name="Bar" Height="5" Foreground="#087669" Visibility="Collapsed"/>
   <TextBlock Name="Note" Margin="0,8,0,12" Foreground="#32505C" MaxHeight="78" TextTrimming="CharacterEllipsis"/>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
    <Button Name="Usb" Content="USB with Rufus" Visibility="Collapsed"/>
    <Button Name="Pick" Content="Select finished ISO" Visibility="Collapsed"/>
    <Button Name="Stop" Content="Cancel" Visibility="Collapsed"/>
    <Button Name="Go" Background="#006C62" Foreground="White" FontWeight="SemiBold" Padding="21,10"/>
   </StackPanel>
  </StackPanel>
  <ScrollViewer VerticalScrollBarVisibility="Auto">
   <StackPanel Name="Options" Margin="0,0,8,0">
    <TextBlock Text="CHUWI   /   MINIBOOK X U300     +     WINDOWS 11" Foreground="#006C62" FontSize="12" FontWeight="Bold"/>
    <TextBlock Text="Choose your setup" FontSize="27" FontWeight="SemiBold" Margin="0,2,0,12"/>
    <Border Padding="14,10" Background="White" CornerRadius="7">
     <StackPanel>
      <RadioButton Name="Panel" Content="Control panel only" GroupName="Mode" IsChecked="True"/>
      <TextBlock Margin="19,4,0,0" Text="Keep Windows and your files. Add power profiles, privacy controls and the optional 60 Hz test. No Windows or driver downloads."/>
     </StackPanel>
    </Border>
    <Border Padding="14,10" Background="White" CornerRadius="7" Margin="0,8,0,10">
     <StackPanel>
      <RadioButton Name="Custom" Content="Build a custom ISO" GroupName="Mode"/>
      <TextBlock Margin="19,4,0,0" Text="Create a Windows 11 installer with U300 drivers, app cleanup and MiniBook Control. Starts at 50 Hz. No disks are erased by this builder."/>
     </StackPanel>
    </Border>
    <StackPanel Name="Inputs">
     <Expander Header="Customize installation and save presets" Margin="0,2,0,9">
      <StackPanel Margin="10,6">
       <TextBlock Text="Account   /   MiniBook signs in once with a blank password. Windows uses standard account setup."/>
       <ComboBox Name="Account" Padding="6"/>
       <TextBlock Text="Battery profile" Margin="0,6,0,0"/><ComboBox Name="Power" Padding="6"/>
       <TextBlock Text="Privacy   /   Basic limits personalization. Strict also changes background settings." Margin="0,6,0,0"/>
       <ComboBox Name="Privacy" Padding="6"/>
       <TextBlock Text="Remove selected packages at first sign-in" Margin="0,8,0,3"/>
       <WrapPanel Name="RemoveApps"/>
       <Expander Header="Offer these apps in Control after setup"><WrapPanel Name="AppList"/></Expander>
       <Expander Header="Other build or language  /  advanced">
        <StackPanel>
         <TextBlock Text="Choose a local original x64 ISO with install.wim. Select the language of that ISO and paste its published Microsoft SHA-256. Alternate images are untested."/>
         <ComboBox Name="Language" Padding="6"/>
         <TextBox Name="MediaHash" ToolTip="Leave blank for the supported English image"/>
        </StackPanel>
       </Expander>
       <WrapPanel Margin="0,7,0,0"><Button Name="Import" Content="Load preset"/><Button Name="Export" Content="Save preset"/></WrapPanel>
      </StackPanel>
     </Expander>
     <CheckBox Name="Auto" Content="Automatically download missing files" IsChecked="True" FontWeight="SemiBold" Foreground="#006C62" Margin="0,0,0,8"/>
     <TextBlock FontWeight="SemiBold" Text="Windows 11 x64   /   English (US)" Margin="0,0,0,4"/>
     <DockPanel>
      <Button Name="BrowseIso" DockPanel.Dock="Right" Content="Browse"/>
      <TextBox Name="Iso" ToolTip="Local .iso file or Microsoft 64-bit Download link"/>
     </DockPanel>
     <TextBlock FontWeight="SemiBold" Text="RP11D U300 drivers   /   original ZIP" Margin="0,7,0,4"/>
     <DockPanel>
      <Button Name="BrowseDrivers" DockPanel.Dock="Right" Content="Browse"/>
      <TextBox Name="Drivers" ToolTip="Choose the original ZIP without extracting it"/>
     </DockPanel>
     <TextBlock Name="Hint" Margin="0,5,0,0" Foreground="#006C62"/>
     <TextBlock FontWeight="SemiBold" Text="Save ISO to   /   36 GB free required" Margin="0,7,0,4"/>
     <DockPanel>
      <Button Name="BrowseFolder" DockPanel.Dock="Right" Content="Browse"/>
      <TextBox Name="Folder"/>
     </DockPanel>
    </StackPanel>
    <TextBlock Name="Info" Margin="5,10,0,0" Text="Control 7 adds cooling policies, optional Fan Control setup, battery reports and a software audit. Existing v6 controls stay available. A new standalone installation skips offline driver repair."/>
   </StackPanel>
  </ScrollViewer>
 </DockPanel>
</Window>
'@
$form=[Windows.Markup.XamlReader]::Parse($xaml)
$form.Height=[Math]::Min($form.Height,[Windows.SystemParameters]::WorkArea.Height)
$form.Width=[Math]::Min($form.Width,[Windows.SystemParameters]::WorkArea.Width)
$ui=@{}
foreach ($match in [regex]::Matches($xaml,' Name="(\w+)"')) {
    $id=$match.Groups[1].Value
    $ui[$id]=$form.FindName($id)
}
$ui.Folder.Text=Join-Path $env:USERPROFILE 'Downloads\MiniBook'
$ui.Power.ItemsSource=$powerChoices
$ui.Privacy.ItemsSource=$privacyChoices
$ui.Account.ItemsSource=$accounts
$ui.Language.ItemsSource=$languages
$catalog=@(& "$PSScriptRoot\..\v6\Files\Apps.ps1" -Mode Catalog)
foreach ($i in 0..5 + 6..22) {
    $check=New-Object Windows.Controls.CheckBox
    $check.Margin='0,4,12,4'
    if ($i -lt 6) {
        $check.Content=@('Clipchamp','News','Copilot','Solitaire','Power Automate','Dev Home')[$i]
        $check.Tag=$optionalApps[$i]
        $null=$ui.RemoveApps.Children.Add($check)
    } else {
        $check.Tag=$i-4
        $check.Content=$catalog[$check.Tag].Name
        $null=$ui.AppList.Children.Add($check)
    }
}
function Set-Preset($p) {
    foreach ($id in 'Power','Privacy','Account','Language') {$ui[$id].SelectedItem=$p.$id}
    $ui.MediaHash.Text=$p.MediaHash
    foreach ($box in $ui.RemoveApps.Children) {$box.IsChecked=$box.Tag -in $p.Remove}
    foreach ($box in $ui.AppList.Children) {$box.IsChecked=$box.Tag -in $p.Apps}
}
function Get-Preset {
    $p=@{MediaHash=$ui.MediaHash.Text.Trim();Remove=@();Apps=@()}
    foreach ($id in 'Power','Privacy','Account','Language') {$p[$id]=[string]$ui[$id].SelectedItem}
    foreach ($box in $ui.RemoveApps.Children) {if ($box.IsChecked) {$p.Remove+=$box.Tag}}
    foreach ($box in $ui.AppList.Children) {if ($box.IsChecked) {$p.Apps+=$box.Tag}}
    Read-Options ($p|ConvertTo-Json -Compress) | ConvertTo-Json -Compress
}
Set-Preset (Read-Options '')
$ui.Account.Add_SelectionChanged({Mode})
$ui.Export.Add_Click({
    try {
        $dlg=New-Object Microsoft.Win32.SaveFileDialog
        $dlg.Filter='MiniBook preset|*.json'
        if ($dlg.ShowDialog($form)) {[IO.File]::WriteAllText($dlg.FileName,(Get-Preset))}
    } catch {Show-Problem $_.Exception.Message}
})
$ui.Import.Add_Click({
    try {$p=Pick-File json;if ($p) {Set-Preset (Read-Options ([IO.File]::ReadAllText($p)))}}
    catch {Show-Problem $_.Exception.Message}
})
$ui.Usb.Add_Click({
    try {
        $p=Pick-File iso
        if ($p -and [Windows.MessageBox]::Show($form,'Verify the ISO and download and open Rufus? Writing the USB erases its contents. Check the selected drive in Rufus and leave its Windows customizations unchecked.','USB creation','YesNo','Warning','No') -eq 'Yes') {
            $ui.Note.Text='Verifying image and Rufus...'
            $ui.Usb.IsEnabled=$false
            & "$PSScriptRoot\USB.ps1" -Image $p
            $ui.Note.Text='Choose the USB carefully in Rufus. Writing erases it.'
        }
    } catch {Show-Problem $_.Exception.Message} finally {$ui.Usb.IsEnabled=$true}
})
function Mode {
    $ui.Usb.Visibility=if ($ui.Custom.IsChecked) {'Visible'} else {'Collapsed'}
    if ($ui.Custom.IsChecked) {
        $ui.Inputs.Visibility='Visible'
        $ui.Info.Visibility='Collapsed'
        $ui.Go.Content='Build ISO'
        $ui.Note.Text='Installing from this ISO creates a local MiniBook administrator with a blank password. Set a password at first sign-in.'
        if ($ui.Account.SelectedItem -eq 'Windows') {$ui.Note.Text='Windows will guide you through creating an account.'}
    } else {
        $ui.Inputs.Visibility='Collapsed'
        $ui.Info.Visibility='Visible'
        $ui.Go.Content='Set up MiniBook Control'
        $ui.Note.Text='Close MiniBook Control before updating. Your account, drivers and display settings stay unchanged.'
    }
}
function Pick-File([string]$Extension) {
    $dialog=New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter="$Extension files|*.$Extension"
    if ($dialog.ShowDialog($form)) {return $dialog.FileName}
}
$ui.Panel.Add_Checked({Mode})
$ui.Custom.Add_Checked({Mode})
function Input-Hint {
    $ui.Hint.Text=if ($ui.Auto.IsChecked) {
        'Leave fields blank to find or download files from Microsoft and pCloud. Microsoft may ask you to confirm in your browser.'
    } else {'Offline mode. Select both the original Windows ISO and the unextracted driver ZIP.'}
}
$ui.Auto.Add_Checked({Input-Hint})
$ui.Auto.Add_Unchecked({Input-Hint})
Input-Hint
$ui.BrowseIso.Add_Click({$p=Pick-File iso;if ($p) {$ui.Iso.Text=$p}})
$ui.BrowseDrivers.Add_Click({$p=Pick-File zip;if ($p) {$ui.Drivers.Text=$p}})
$ui.BrowseFolder.Add_Click({
    $dialog=New-Object Windows.Forms.FolderBrowserDialog
    try {if ($dialog.ShowDialog() -eq 'OK') {$ui.Folder.Text=$dialog.SelectedPath}} finally {$dialog.Dispose()}
})
function Show-Problem($reason) {
    $ui.Note.Text='Setup stopped. Check the files and try again.'
    $null=[Windows.MessageBox]::Show($form,[string]$reason,'MiniBook Setup','OK','Warning')
}
function Start-Control {
    $install=Join-Path $PSScriptRoot 'Install.ps1'
    $action=& $install -CheckOnly
    if ($action -ne 'Open') {
        $answer=[Windows.MessageBox]::Show($form,"$action MiniBook Control for this PC? Windows will request administrator approval.",'MiniBook Setup','YesNo','Question')
        if ($answer -ne 'Yes') {return}
        $cmd='-NoProfile -NonInteractive -STA -ExecutionPolicy RemoteSigned -File "'+$install+'" -Apply'
        $child=Start-Process -FilePath "$PSHOME\powershell.exe" -ArgumentList $cmd -Verb RunAs -PassThru -Wait -WindowStyle Hidden
        if ($child.ExitCode -ne 0 -or (& $install -CheckOnly) -ne 'Open') {throw 'Control setup failed. Check the extracted files and permissions.'}
    }
    $exe="$env:SystemRoot\Setup\Scripts\MiniBook\Dashboard.ps1"
    Start-Process -FilePath "$PSHOME\powershell.exe" -ArgumentList ('-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$exe+'"') -WindowStyle Hidden
    $form.Close()
}
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMilliseconds(350)
$script:worker=$null
function Finish {
    $timer.Stop()
    if ($script:worker) {$script:worker.Dispose();$script:worker=$null}
    if ($script:space) {$script:space.Dispose();$script:space=$null}
    $ui.Options.IsEnabled=$true
    $ui.Go.IsEnabled=$ui.Usb.IsEnabled=$true
    $ui.Bar.Visibility=$ui.Stop.Visibility=$ui.Pick.Visibility='Collapsed'
}
function Start-Build {
    $preset=Get-Preset
    if (![IO.Path]::IsPathRooted($ui.Folder.Text.Trim())) {throw 'Choose an output folder.'}
    if (!$ui.Auto.IsChecked) {
        foreach ($field in $ui.Iso,$ui.Drivers) {
            $file=$field.Text.Trim().Trim('"')
            if ($file -notmatch '^[a-zA-Z]:\\' -or ![IO.File]::Exists($file)) {throw 'Offline mode requires a local ISO and a local driver ZIP.'}
        }
    }
    $script:status=[hashtable]::Synchronized(@{Message='Checking files...';Percent=-1;Cancel=$false;Waiting=$false;Picked=$null})
    $script:space=[runspacefactory]::CreateRunspace()
    $space.ApartmentState='STA'
    $space.ThreadOptions='ReuseThread'
    $space.Open()
    $script:worker=[PowerShell]::Create()
    $worker.Runspace=$space
    $null=$worker.AddCommand("$PSScriptRoot\Build.ps1").AddParameter('Status',$status).
        AddParameter('Output',$ui.Folder.Text.Trim()).AddParameter('Iso',$ui.Iso.Text.Trim().Trim('"')).
        AddParameter('Drivers',$ui.Drivers.Text.Trim().Trim('"')).AddParameter('Options',$preset)
    $ui.Options.IsEnabled=$ui.Go.IsEnabled=$ui.Usb.IsEnabled=$false
    $ui.Stop.IsEnabled=$true
    $ui.Stop.Visibility=$ui.Bar.Visibility='Visible'
    $script:job=$worker.BeginInvoke()
    $timer.Start()
}
$ui.Pick.Add_Click({$p=Pick-File iso;if ($p -and $status.Waiting) {$status.Picked=$p}})
$ui.Stop.Add_Click({$status.Cancel=$true;$ui.Stop.IsEnabled=$false})
$form.Add_Closing({param($sender,$eventArgs)
    if ($script:worker) {$eventArgs.Cancel=$true;$status.Cancel=$true}
})
$timer.Add_Tick({
    $ui.Note.Text=if ($status.Cancel) {'Stopping after the current operation finishes...'} else {$status.Message}
    $ui.Bar.IsIndeterminate=$status.Percent -lt 0
    if ($status.Percent -ge 0) {$ui.Bar.Value=$status.Percent}
    $ui.Pick.Visibility=if ($status.Waiting) {'Visible'} else {'Collapsed'}
    if (!$job.IsCompleted) {return}
    $timer.Stop()
    try {
        $result=$worker.EndInvoke($job)
        if ($worker.HadErrors) {throw $worker.Streams.Error[0]}
        $path=[string]$result[-1]
        if (!$path -or ![IO.File]::Exists($path+'.sha256')) {throw 'No finished ISO was found.'}
        $ui.Note.Text="Ready. ISO and SHA-256 saved at $path"
        $null=[Windows.MessageBox]::Show($form,"Your ISO is ready. No disks were formatted.`n`n$path",'MiniBook Setup','OK','Information')
    } catch {
        if ($status.Cancel) {$ui.Note.Text='Cancelled. Completed downloads were kept.'}
        else {Show-Problem $_.Exception.GetBaseException().Message}
    } finally {Finish}
})
$ui.Go.Add_Click({
    try {if ($ui.Custom.IsChecked) {Start-Build} else {Start-Control}}
    catch {Finish;Show-Problem $_.Exception.GetBaseException().Message}
})
Mode
if ($ValidateOnly) {
    if ($ui.Inputs.Visibility -ne 'Collapsed') {throw 'Unexpected initial state.'}
    $ui.Custom.IsChecked=$true
    $form.Measure([Windows.Size]::new(640,620))
    if ($ui.Inputs.Visibility -ne 'Visible' -or $ui.Go.Content -ne 'Build ISO') {throw 'Missing build inputs.'}
    $ui.Auto.IsChecked=$false
    if ($ui.Hint.Text -notlike 'Offline*') {throw 'Offline selection failed.'}
    # Exercise the real background worker with deliberately invalid local media.
    $ui.Iso.Text="$PSScriptRoot\Setup.ps1"
    $ui.Drivers.Text="$PSScriptRoot\Setup.ps1"
    $ui.Folder.Text=Join-Path ([IO.Path]::GetTempPath()) ('MiniBook-test-'+[guid]::NewGuid().ToString('N'))
    try {
        Start-Build
        $timer.Stop()
        $rejected=$false
        try {$null=$worker.EndInvoke($job)} catch {
            if ($_.Exception.Message -notmatch 'Unexpected SHA-256|36 GB') {throw}
            $rejected=$true
        }
        if (!$rejected) {throw 'Invalid input accepted.'}
    } finally {
        Finish
        $cache=Join-Path $ui.Folder.Text 'Downloads'
        if ([IO.Directory]::Exists($cache)) {[IO.Directory]::Delete($cache)}
        if ([IO.Directory]::Exists($ui.Folder.Text)) {[IO.Directory]::Delete($ui.Folder.Text)}
    }
    $ui.Panel.IsChecked=$true
    if ($ui.Inputs.Visibility -ne 'Collapsed') {throw 'Control mode failed.'}
    $form.Close()
    'Both setup modes loaded. The background worker rejected invalid input.'
    return
}
$null=$form.ShowDialog()
