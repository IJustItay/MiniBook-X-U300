param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('Everyday','Endurance','Responsive','Reader','Studio','Quiet','Restore','Inspect')]
    [string]$Mode,
    [switch]$Preview
)
$ErrorActionPreference = 'Stop'
if (-not ('MiniBook.PowerApi' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace MiniBook {
    public static class PowerApi {
        [DllImport("powrprof.dll")] static extern uint PowerGetActiveScheme(IntPtr root, out IntPtr p);
        [DllImport("kernel32.dll")] static extern IntPtr LocalFree(IntPtr handle);
        [DllImport("powrprof.dll")] static extern uint PowerReadDCValueIndex(IntPtr root, ref Guid scheme, ref Guid group, ref Guid key, out uint val);
        [DllImport("powrprof.dll")] static extern uint PowerWriteDCValueIndex(IntPtr root, ref Guid scheme, ref Guid group, ref Guid key, uint val);
        [DllImport("powrprof.dll")] static extern uint PowerSetActiveScheme(IntPtr root, ref Guid scheme);
        public static Guid Active() {
            IntPtr p;
            uint status = PowerGetActiveScheme(IntPtr.Zero, out p);
            if(status!=0) throw new System.ComponentModel.Win32Exception((int)status);
            try { return (Guid)Marshal.PtrToStructure(p, typeof(Guid)); }
            finally { LocalFree(p); }
        }
        public static long Read(Guid scheme, Guid group, Guid key) {
            uint result;
            uint status = PowerReadDCValueIndex(IntPtr.Zero,ref scheme,ref group,ref key,out result);
            if(status!=0) return -1;
            return result;
        }
        public static void Write(Guid scheme, Guid group, Guid key, uint val) {
            uint status = PowerWriteDCValueIndex(IntPtr.Zero,ref scheme,ref group,ref key,val);
            if(status!=0) throw new System.ComponentModel.Win32Exception((int)status);
            if(Read(scheme,group,key)!=val) throw new InvalidOperationException("Power setting did not persist");
        }
        public static void Apply(Guid scheme) {
            if(Active()!=scheme) throw new InvalidOperationException("Active plan changed. Please retry.");
            uint status = PowerSetActiveScheme(IntPtr.Zero,ref scheme);
            if(status!=0) throw new System.ComponentModel.Win32Exception((int)status);
        }
    }
}
'@
}
$plan = [MiniBook.PowerApi]::Active()
$saved = Join-Path $PSScriptRoot "original-$plan.json"
$statusFile = Join-Path $PSScriptRoot "mode-$plan.txt"
$cpu = '54533251-82be-4824-96c1-47b60b740d00'
# Only battery (DC) values are edited. Null means the user's original value.
$settings = @(
    @{Name='Display off (s)'; Group='7516b95f-f776-4464-8c53-06167f40cc99'; Id='3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e'; Everyday=240; Endurance=120; Responsive=300; Reader=600; Studio=480; Quiet=300}
    @{Name='Sleep (s)'; Group='238c9fa8-0aad-41ed-83f4-97be242c8f20'; Id='29f6c1db-86da-48c5-9fdb-f2b67b1f44da'; Everyday=480; Endurance=300; Responsive=720; Reader=900; Studio=1200; Quiet=600}
    @{Name='Energy saver (%)'; Group='de830923-a562-41af-a086-e3a2c6bad2da'; Id='e69653ca-cf7f-4f05-aa73-cb833fa90ad4'; Everyday=40; Endurance=80; Responsive=25; Reader=60; Studio=30; Quiet=50}
    @{Name='CPU energy preference'; Group=$cpu; Id='36687f9e-e3a5-4dbf-b1dc-15eb381c6863'; Everyday=70; Endurance=85; Responsive=45; Reader=82; Studio=60; Quiet=70}
    @{Name='CPU class 1 preference'; Group=$cpu; Id='36687f9e-e3a5-4dbf-b1dc-15eb381c6864'; Everyday=55; Endurance=85; Responsive=35; Reader=75; Studio=42; Quiet=65}
    @{Name='CPU boost policy'; Group=$cpu; Id='be337238-0d82-4146-a960-4f3749d470c7'; Everyday=$null; Endurance=0; Responsive=$null; Reader=0; Studio=$null; Quiet=0}
)
$readings = @()
foreach ($s in $settings) {
    $v = [MiniBook.PowerApi]::Read($plan,$s.Group,$s.Id)
    if ($v -ge 0) {
        $readings += [pscustomobject]@{Name=$s.Name; Group=$s.Group; Id=$s.Id; Value=$v}
    } else { Write-Warning ("Unavailable on this plan - " + $s.Name) }
}
if (!$readings.Count) { throw 'The active power plan has no readable battery settings.' }
if ($Mode -eq 'Inspect') { $readings; return }
if (!$Preview -and !([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Open MiniBook Control as administrator.'
}
if (Test-Path -LiteralPath $saved) {
    $original = Get-Content -LiteralPath $saved -Raw | ConvertFrom-Json
} elseif ($Mode -eq 'Restore') {
    throw 'No backup exists for this power plan. Select the plan you previously used.'
} else {
    $original = $readings
    if (!$Preview) {
        $readings | ConvertTo-Json | Set-Content -LiteralPath $saved -Encoding UTF8
        if (!(Test-Path -LiteralPath $saved)) {throw 'Could not save the original power settings.'}
    }
}
$changes = @()
foreach ($v in $readings) {
    $spec = $settings | Where-Object { $_.Id -eq $v.Id }
    $before = $original | Where-Object { $_.Id -eq $v.Id }
    if ($null -eq $before) { Write-Warning "Skipping unbacked setting $($v.Name)"; continue }
    $target = $spec[$Mode]
    if ($null -eq $target) { $target = $before.Value }
    $changes += [pscustomobject]@{Name=$v.Name; Group=$v.Group; Id=$v.Id; Old=$v.Value; New=[uint32]$target}
}
if ($changes.Count -eq 0) {throw 'No backed-up settings could be applied.'}
if ($Preview) { $changes; return }
$touched = @()
try {
    foreach ($c in $changes) {
        if ($c.Old -eq $c.New) { continue }
        $touched += $c
        [MiniBook.PowerApi]::Write($plan,$c.Group,$c.Id,$c.New)
    }
    [MiniBook.PowerApi]::Apply($plan)
    $Mode | Set-Content -LiteralPath $statusFile -Encoding Ascii
    "Applied $Mode on battery. Plugged-in settings are unchanged."
} catch {
    $why = $_.Exception.Message
    foreach ($c in $touched) {
        try { [MiniBook.PowerApi]::Write($plan,$c.Group,$c.Id,$c.Old) } catch { Write-Warning $_.Exception.Message }
    }
    try { [MiniBook.PowerApi]::Apply($plan) } catch { Write-Warning $_.Exception.Message }
    throw "Could not apply $Mode. Attempted to restore prior values. $why"
}
