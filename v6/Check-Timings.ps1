# Read-only Windows validation of MiniBook X U300 timing candidates.
# No mode switch, EDID edits or write to the display database. A zero result
# only means Windows validated the request with the current driver/mode list.
$ErrorActionPreference='Stop'
$bios=(Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS').BIOSVersion
$panels=@(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorDescriptorMethods | Where-Object Active)
$adapters=@(Get-CimInstance Win32_VideoController)
if ($bios -ne 'ZW.RP11D.26060101.009' -or $panels.Count -ne 1 -or
    $panels[0].InstanceName -notmatch '^DISPLAY\\MS_0000\\[0-9A-F&]+UID8388713_\d+$' -or
    $adapters.Count -ne 1 -or $adapters[0].DriverVersion -ne '32.0.101.7085') {
    throw 'Expected the tested U300 panel alone and the original Intel driver.'
}
function Get-PanelFingerprint {
    $bytes=foreach ($i in 0,1) {
        (Invoke-CimMethod -InputObject $panels[0] -MethodName WmiGetMonitorRawEEdidV1Block -Arguments @{BlockId=[byte]$i}).BlockContent
    }
    $sha=[Security.Cryptography.SHA256]::Create()
    try {[BitConverter]::ToString($sha.ComputeHash([byte[]]$bytes)).Replace('-','')} finally {$sha.Dispose()}
}
if ((Get-PanelFingerprint) -ne 'A7BD68B66066A059E21668F62843C5D4C821BBF3F03DAF545B60DFC60C6A91AB') {
    throw 'Expected the verified 50/60 Hz descriptor already in memory.'
}
if (!('MiniBookTimingProbe' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public sealed class MiniBookTimingProbe {
    [DllImport("user32.dll")]
    static extern int GetDisplayConfigBufferSizes(uint flags,out uint paths,out uint modes);
    [DllImport("user32.dll")]
    static extern int QueryDisplayConfig(uint flags,ref uint paths,[Out] byte[] path,ref uint modes,[Out] byte[] mode,IntPtr top);
    [DllImport("user32.dll")]
    static extern int SetDisplayConfig(uint paths,byte[] path,uint modes,byte[] mode,uint flags);
    const uint SDC_USE_SUPPLIED_DISPLAY_CONFIG=0x20, SDC_VALIDATE=0x40, QDC_ONLY_ACTIVE_PATHS=2;
    static uint Read(byte[] data,int pos){return BitConverter.ToUInt32(data,pos);}
    static void Put(byte[] data,int pos,uint v){BitConverter.GetBytes(v).CopyTo(data,pos);}
    uint paths,modes;
    byte[] path,mode;
    int at;

    public MiniBookTimingProbe(){
        if(GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS,out paths,out modes)!=0)
            throw new Exception("Cannot query topology");
        path=new byte[paths*72];mode=new byte[modes*64];
        if(QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS,ref paths,path,ref modes,mode,IntPtr.Zero)!=0 ||
           paths!=1 || Read(path,36)!=0x80000000 || Read(path,32)>=modes)
            throw new Exception("Expected one integrated output");
        at=checked((int)Read(path,32)*64);
        if(Read(mode,at)!=2 || Read(mode,at+40)!=1200 || Read(mode,at+44)!=1920 ||
           Read(mode,at+48)!=1272 || Read(mode,at+52)!=2174 ||
           BitConverter.ToUInt64(mode,at+16)!=165920000 ||
           Read(mode,at+24)!=16592000 || Read(mode,at+28)!=127 ||
           Read(mode,at+32)!=16592000 || Read(mode,at+36)!=276532 ||
           Read(path,48)!=16592000 || Read(path,52)!=276532 ||
           Check(path,mode)!=0) throw new Exception("Expected the known active 60 Hz timing");
    }
    int Check(byte[] p,byte[] m){
        return SetDisplayConfig(paths,p,modes,m,SDC_USE_SUPPLIED_DISPLAY_CONFIG | SDC_VALIDATE);
    }

    // Preserve the current active size, rotation, source, scan order and all other paths.
    // Compare exact clock fractions with the driver's observed divide-by-ten encoding.
    public int Test(uint clock,uint h,uint v,bool driverStyle){
        if(clock<138000000 || clock>249000000 || h<1233 || h>1272 || v<1955 || v>2174)
            throw new ArgumentOutOfRangeException();
        uint scale=driverStyle?10u:1u;
        if(clock%scale!=0)throw new ArgumentException("Inexact clock");
        var p=(byte[])path.Clone();
        var m=(byte[])mode.Clone();
        Put(m,at+16,clock); Put(m,at+20,0);
        Put(m,at+24,clock/scale); Put(m,at+28,h/scale);
        Put(m,at+32,clock/scale); Put(m,at+36,h*v/scale);
        Put(m,at+48,h); Put(m,at+52,v);
        Put(p,48,clock/scale); Put(p,52,h*v/scale);
        return Check(p,m);
    }
}
'@
}
$probe=[MiniBookTimingProbe]::new()
function Test-Timing([string]$Method,[uint32]$Clock,[uint32]$H,[uint32]$V) {
    $exact=$probe.Test($Clock,$H,$V,$false)
    $observed=$probe.Test($Clock,$H,$V,$true)
    [pscustomobject][ordered]@{
        Method=$Method
        ClockHz=$Clock
        HTotal=$H
        VTotal=$V
        HBlank=$H-1200
        VBlank=$V-1920
        CalculatedHz=[Math]::Round($Clock/($H*$V),6)
        ExactResult=$exact
        DriverStyleResult=$observed
    }
}
$first=Test-Timing 'Reference' 138267000 1272 2174
$second=Test-Timing 'Reference' 165920000 1272 2174
if ($first.DriverStyleResult -ne 0 -or $second.DriverStyleResult -ne 0) {throw 'Reference timings did not validate.'}
$first
$second
# Round clocks to the nearest 10 Hz to allow both representations to use the
# same clock. Also check whole kHz, as used in the 50/60 Hz descriptor.
$rates=@(60.05,60.1,60.2,60.25,60.4,60.49,60.5,60.51,60.6,60.75,60.9,60.99)+(61..75)+@(90)
foreach ($rate in $rates) {
    $value=$rate*1272*2174
    Test-Timing 'Stock totals, nearest 10 Hz' (10*[Math]::Round($value/10)) 1272 2174
    Test-Timing 'Stock totals, nearest kHz' (1000*[Math]::Round($value/1000)) 1272 2174
}
# Keep the clock unchanged and test reductions in one blanking interval at a time.
# These are arithmetic bounds from the two descriptors, not safe panel limits.
# V sync and back porch take 2+32 lines. H sync and back porch take 16+16 pixels.
# Windows validates totals, not individual porch positions.
foreach ($v in 2173..1955) {Test-Timing 'Fixed clock, shorter frame' 165920000 1272 $v}
foreach ($h in 1271..1233) {Test-Timing 'Fixed clock, shorter line' 165920000 $h 2174}
# At 61-66 Hz, stay at or below the known clock by rounding V total down
# and selecting a slightly lower whole-kHz clock for the desired rate.
foreach ($rate in 61..66) {
    $v=[Math]::Floor(165920000/(1272*$rate))
    Test-Timing 'Reduced blanking, adjusted clock' (1000*[Math]::Round($v*1272*$rate/1000)) 1272 $v
}
$null=[MiniBookTimingProbe]::new()
if ((Get-PanelFingerprint) -ne 'A7BD68B66066A059E21668F62843C5D4C821BBF3F03DAF545B60DFC60C6A91AB') {
    throw 'Monitor data changed during validation.'
}
