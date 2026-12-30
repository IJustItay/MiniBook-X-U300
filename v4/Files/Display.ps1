param([ValidateSet(0,50,60)][int]$Hz=0, [switch]$ReadOnly, [switch]$Details)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
if (-not ('MiniBook.ScreenMode' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
namespace MiniBook {
    public static class ScreenMode {
        // DEVMODEW has a fixed 220-byte public structure on both x86 and x64.
        [DllImport("user32.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
        static extern bool EnumDisplaySettingsW(string name, int index, [In, Out] byte[] dm);
        [DllImport("user32.dll", CharSet=CharSet.Unicode, ExactSpelling=true)]
        static extern int ChangeDisplaySettingsExW(string name, [In] byte[] dm, IntPtr hwnd, int flags, IntPtr arg);
        public static byte[] Get(string name, int index) {
            byte[] dm = new byte[220];
            dm[68]=220;
            if(!EnumDisplaySettingsW(name,index,dm)) return null;
            return dm;
        }
        static int Field(byte[] dm,int pos) {return BitConverter.ToInt32(dm,pos);}
        public static int Width(byte[] dm) {return Field(dm,172);}
        public static int Height(byte[] dm) {return Field(dm,176);}
        public static int Rate(byte[] dm) {return Field(dm,184);}
        public static bool SameShape(byte[] a, byte[] b) {
            return Width(a)==Width(b) && Height(a)==Height(b) && Field(a,84)==Field(b,84)
                && Field(a,168)==Field(b,168) && (Field(a,180)&2)==(Field(b,180)&2);
        }
        public static int[] Available(string name,byte[] current) {
            SortedSet<int> rates=new SortedSet<int>();
            for(int i=0;i<10000;i++) {
                byte[] dm=Get(name,i);
                if(dm==null) break;
                if(SameShape(dm,current) && Rate(dm)>1) rates.Add(Rate(dm));
            }
            int[] result=new int[rates.Count]; rates.CopyTo(result); return result;
        }
        public static int Set(string name,byte[] original,int rate,int flags) {
            byte[] dm=(byte[])original.Clone();
            // Request only a frequency change. Never supply a custom timing or EDID.
            BitConverter.GetBytes(0x00400000).CopyTo(dm,72);
            BitConverter.GetBytes(rate).CopyTo(dm,184);
            return ChangeDisplaySettingsExW(name,dm,IntPtr.Zero,flags,IntPtr.Zero);
        }
    }
}
'@
}
$screens = @([Windows.Forms.Screen]::AllScreens)
if ($screens.Count -ne 1) {throw 'Use the built-in screen alone. Disconnect external monitors and try again.'}
$device = $screens[0].DeviceName
$old = [MiniBook.ScreenMode]::Get($device,-1)
if (!$old) { throw 'Windows could not report an active display mode.' }
$width = [MiniBook.ScreenMode]::Width($old)
$height = [MiniBook.ScreenMode]::Height($old)
$before = [MiniBook.ScreenMode]::Rate($old)
$available = @([MiniBook.ScreenMode]::Available($device,$old))
$info = "$width x $height at $before Hz."
$native = ($width -eq 1920 -and $height -eq 1200) -or ($width -eq 1200 -and $height -eq 1920)
$choices = @()
if (!$native) { $info += ' Set the panel to native resolution (1920 x 1200 or rotated).' }
elseif ($before -le 1) { $info += ' Windows could not confirm the current refresh rate.' }
else {
    foreach ($rate in 60,50) {
        if ($rate -eq $before) {continue}
        if ($available -notcontains $rate) {
            $info += " The driver does not offer $rate Hz at this resolution."
        } elseif ([MiniBook.ScreenMode]::Set($device,$old,$rate,2) -ne 0) {
            $info += " Windows rejected the $rate Hz test."
        } else { $choices += $rate }
    }
}
if ($choices.Count) {
    $panels = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorConnectionParams | Where-Object Active)
    if ($panels.Count -ne 1 -or ([long]$panels[0].VideoOutputTechnology -notin @(6,11,13,16,2147483648))) {
        throw "Cannot confirm the internal panel. Nothing changed. $info"
    }
    $info += ' A test reverts after 15 seconds unless you choose Keep.'
}
if ($Details) {return [pscustomobject]@{Text=$info;Current=$before;Choices=$choices;Listed=$available}}
if ($ReadOnly -or $Hz -eq 0) {return $info}
if ($before -eq $Hz) {return "Already at $Hz Hz. $info"}
if ($choices -notcontains $Hz) {return "Nothing changed. $info"}
$prompt = New-Object Windows.Forms.Form
$prompt.Text = 'MiniBook  |  Display test'
$prompt.StartPosition = 'CenterScreen'
$prompt.FormBorderStyle = 'FixedDialog'
$prompt.TopMost = $true
$prompt.MaximizeBox = $false
$prompt.MinimizeBox = $false
$prompt.ClientSize = New-Object Drawing.Size(430,152)
$prompt.Font = New-Object Drawing.Font('Segoe UI',10)
$prompt.AutoScaleMode = 'Dpi'
$msg = New-Object Windows.Forms.Label
$msg.SetBounds(20,15,390,75)
$keep = New-Object Windows.Forms.Button
$keep.Text = "Keep $Hz Hz"
$keep.SetBounds(215,100,103,35)
$keep.DialogResult='OK'
$back=New-Object Windows.Forms.Button
$back.Text='Revert'
$back.SetBounds(322,100,92,35)
$back.DialogResult='Cancel'
$prompt.Controls.AddRange(@($msg,$keep,$back))
$prompt.CancelButton=$back
$prompt.ActiveControl=$back
$timer=New-Object Windows.Forms.Timer
$timer.Interval=200
$timer.Add_Tick({
    $left = [Math]::Ceiling(15-$watch.Elapsed.TotalSeconds)
    $msg.Text = "Is the image stable and free of lines at $Hz Hz?" + [Environment]::NewLine + "Restoring $before Hz in $left seconds."
    if ($left -le 0) { $prompt.DialogResult='Cancel'; $prompt.Close() }
})
$saved=$false
$switched=$false
try {
    if ([MiniBook.ScreenMode]::Set($device,$old,$Hz,0) -ne 0) {throw 'Windows declined the temporary display change.'}
    $switched=$true
    $actual=[MiniBook.ScreenMode]::Get($device,-1)
    if (!$actual -or ![MiniBook.ScreenMode]::SameShape($old,$actual) -or [MiniBook.ScreenMode]::Rate($actual) -ne $Hz) {
        throw 'The driver did not apply the requested mode.'
    }
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $timer.Start()
    if ($prompt.ShowDialog() -eq 'OK' -and $watch.Elapsed.TotalSeconds -lt 15) {
        if ([MiniBook.ScreenMode]::Set($device,$old,$Hz,1) -ne 0) {throw 'Windows could not save this mode.'}
        $actual=[MiniBook.ScreenMode]::Get($device,-1)
        if (!$actual -or ![MiniBook.ScreenMode]::SameShape($old,$actual) -or [MiniBook.ScreenMode]::Rate($actual) -ne $Hz) {
            $null=[MiniBook.ScreenMode]::Set($device,$old,$before,1)
            throw 'The saved mode could not be confirmed. Check Advanced display.'
        }
        $saved=$true
    }
} finally {
    $timer.Stop()
    $timer.Dispose()
    $prompt.Dispose()
    if ($switched -and !$saved) {
        if ([MiniBook.ScreenMode]::Set($device,$old,$before,0) -ne 0) {
            throw "The driver could not restore $before Hz. Restart to reload the saved mode."
        }
    }
}
if ($saved) { "Saved $Hz Hz." } else { "Returned to $before Hz." }
