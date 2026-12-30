# Windows power policies only. Never write to a fan controller.
param([ValidateSet('Inspect','Passive','Active','Silent','Ultra','Performance','Restore','SelfTest')][string]$Mode='Inspect',
      [ValidateSet('AC','DC','Both')][string]$Source='Both',[switch]$Preview)
$ErrorActionPreference='Stop'
if (!('BookCooling' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class BookCooling {
    static Guid group=new Guid("54533251-82be-4824-96c1-47b60b740d00");
    [DllImport("powrprof.dll")] static extern uint PowerGetActiveScheme(IntPtr p,out IntPtr s);
    [DllImport("powrprof.dll")] static extern uint PowerDuplicateScheme(IntPtr p,ref Guid s,out IntPtr d);
    [DllImport("powrprof.dll")] static extern uint PowerDeleteScheme(IntPtr p,ref Guid s);
    [DllImport("powrprof.dll")] static extern uint PowerSetActiveScheme(IntPtr p,ref Guid s);
    [DllImport("powrprof.dll")] static extern uint PowerReadACValueIndex(IntPtr p,ref Guid s,ref Guid g,ref Guid key,out uint val);
    [DllImport("powrprof.dll")] static extern uint PowerReadDCValueIndex(IntPtr p,ref Guid s,ref Guid g,ref Guid key,out uint val);
    [DllImport("powrprof.dll")] static extern uint PowerWriteACValueIndex(IntPtr p,ref Guid s,ref Guid g,ref Guid key,uint val);
    [DllImport("powrprof.dll")] static extern uint PowerWriteDCValueIndex(IntPtr p,ref Guid s,ref Guid g,ref Guid key,uint val);
    [DllImport("kernel32.dll")] static extern IntPtr LocalFree(IntPtr p);
    static void Check(uint e){if(e!=0)throw new System.ComponentModel.Win32Exception((int)e);}
    static Guid Take(IntPtr p){try{return (Guid)Marshal.PtrToStructure(p,typeof(Guid));}finally{LocalFree(p);}}
    public static Guid Active(){IntPtr p; Check(PowerGetActiveScheme(IntPtr.Zero,out p));return Take(p);}
    public static Guid Clone(Guid s){IntPtr p;Check(PowerDuplicateScheme(IntPtr.Zero,ref s,out p));return Take(p);}
    public static void Remove(Guid s){if(s==Active())throw new Exception("Test plan is in use");Check(PowerDeleteScheme(IntPtr.Zero,ref s));}
    public static void Apply(Guid s){if(s!=Active())throw new Exception("Active plan changed");Check(PowerSetActiveScheme(IntPtr.Zero,ref s));}
    public static uint Read(Guid s,bool ac,Guid key){
        uint n;Check(ac?PowerReadACValueIndex(IntPtr.Zero,ref s,ref group,ref key,out n):PowerReadDCValueIndex(IntPtr.Zero,ref s,ref group,ref key,out n));return n;
    }
    public static void Write(Guid s,bool ac,Guid key,uint n){
        Check(ac?PowerWriteACValueIndex(IntPtr.Zero,ref s,ref group,ref key,n):PowerWriteDCValueIndex(IntPtr.Zero,ref s,ref group,ref key,n));
        if(Read(s,ac,key)!=n)throw new Exception("Power setting did not persist");
    }
}
'@
}
$keys=[ordered]@{Cooling='94d3a615-a899-4ac5-ae2b-e4d8f634367f';CPU='bc5038f7-23e0-4960-96da-33abaf5935ec';CPU1='bc5038f7-23e0-4960-96da-33abaf5935ed'}
function Run-Policy($plan,$preset,$supply,$folder,$test) {
    $items=@()
    foreach ($side in 'AC','DC') {
        if ($supply -ne 'Both' -and $side -ne $supply) {continue}
        $ac=$side -eq 'AC'
        foreach ($key in $keys.Keys) {
            if ($key -ne 'Cooling' -and $preset -in 'Passive','Active') {continue}
            try {$v=[BookCooling]::Read($plan,$ac,$keys[$key])} catch {if ($key -eq 'CPU1') {continue};throw}
            $file=Join-Path $folder "$plan-$side-$key.txt"
            $value=$v
            if ($preset -eq 'Restore') {
                if (![IO.File]::Exists($file)) {continue}
                $value=[uint32][IO.File]::ReadAllText($file)
                if (($key -eq 'Cooling' -and $value -gt 1) -or $value -gt 100) {throw 'Invalid saved value.'}
            } elseif ($preset -ne 'Inspect') {
                if ($key -eq 'Cooling') {$value=[int]($preset -in 'Performance','Active')}
                else {$value=@{Ultra=50;Silent=70;Performance=100}[$preset]}
            }
            $items+=[pscustomobject]@{Source=$side;Setting=$key;Before=$v;After=$value;Backup=$file}
        }
    }
    if ($preset -eq 'Inspect' -or $Preview) {return $items}
    if (!$items.Count) {throw 'No original values saved for this plan and power source.'}
    $changed=@()
    try {
        foreach ($i in $items) {
            if (![IO.File]::Exists($i.Backup)) {
                $tmp=$i.Backup+'.'+[guid]::NewGuid()
                [IO.File]::WriteAllText($tmp,[string]$i.Before)
                [IO.File]::Move($tmp,$i.Backup)
            }
            if ($i.Before -eq $i.After) {continue}
            $changed+=$i
            [BookCooling]::Write($plan,($i.Source -eq 'AC'),$keys[$i.Setting],$i.After)
        }
        if (!$test) {[BookCooling]::Apply($plan)}
    } catch {
        $reason=$_.Exception.Message
        foreach ($i in $changed) {
            try {[BookCooling]::Write($plan,($i.Source -eq 'AC'),$keys[$i.Setting],$i.Before)} catch {Write-Warning $_}
        }
        if (!$test -and $plan -eq [BookCooling]::Active()) {[BookCooling]::Apply($plan)}
        throw "Rollback attempted. $reason"
    }
    if ($preset -eq 'Restore') {foreach($i in $items){[IO.File]::Delete($i.Backup)}}
    return $items
}
$active=[BookCooling]::Active()
$dir=Join-Path $env:LOCALAPPDATA 'MiniBook\Cooling'
if ($Mode -eq 'Inspect' -or $Preview) {Run-Policy $active $Mode $Source $dir $false;return}
$null=[IO.Directory]::CreateDirectory($dir)
$guard=[IO.File]::Open("$dir\policy.lock",'OpenOrCreate','ReadWrite','None')
try {
    if ($Mode -eq 'SelfTest') {
        $clone=[BookCooling]::Clone($active)
        try {
            $before=Run-Policy $clone Inspect Both $dir $true
            foreach ($preset in 'Ultra','Silent','Performance','Passive','Active','Restore') {
                if ($clone -eq [BookCooling]::Active()) {throw 'Test plan activated externally.'}
                $null=Run-Policy $clone $preset Both $dir $true
            }
            $after=Run-Policy $clone Inspect Both $dir $true
            if (Compare-Object $before $after -Property Source,Setting,Before) {throw 'Restore mismatch.'}
            'Verified cooling presets and restore on an inactive copy.'
        } finally {[BookCooling]::Remove($clone)}
    } else {Run-Policy $active $Mode $Source $dir $false}
} finally {$guard.Dispose()}
