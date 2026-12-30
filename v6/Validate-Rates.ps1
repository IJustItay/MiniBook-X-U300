# Read-only mode validation on the integrated panel. No changes are applied.
$ErrorActionPreference='Stop'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Collections.Generic;
public static class ModeCheck {
 [DllImport("user32")] static extern int GetDisplayConfigBufferSizes(uint flags,out uint paths,out uint modes);
 [DllImport("user32")] static extern int QueryDisplayConfig(uint flags,ref uint paths,[Out] byte[] path,ref uint modes,[Out] byte[] mode,IntPtr top);
 [DllImport("user32")] static extern int SetDisplayConfig(uint paths,byte[] path,uint modes,byte[] mode,uint flags);
 [DllImport("user32",CharSet=CharSet.Unicode,ExactSpelling=true)] static extern bool EnumDisplaySettingsExW(string dev,int idx,[In,Out] byte[] dm,uint flags);
 static uint Read(byte[] a,int at){return BitConverter.ToUInt32(a,at);}
 static void Write(byte[] a,int at,uint v){BitConverter.GetBytes(v).CopyTo(a,at);}
 [DllImport("user32",CharSet=CharSet.Unicode,ExactSpelling=true)] static extern int ChangeDisplaySettingsExW(string device, [In]byte[] dm,IntPtr hwnd,int flags,IntPtr args);
 public static void Probe(){
  foreach(uint flags in new uint[]{0,1}) {
   var rates=new SortedSet<uint>();
   for(int i=0;i<10000;i++) {
    byte[] d=new byte[220]; d[68]=220;
    if(!EnumDisplaySettingsExW(null,i,d,flags)) break;
    if((Read(d,172)==1920 && Read(d,176)==1200)||(Read(d,172)==1200 && Read(d,176)==1920))rates.Add(Read(d,184));
   }
   Console.WriteLine("Native rates (raw={0}): {1}",flags,String.Join(",",rates));
  }
  byte[] cur=new byte[220];cur[68]=220;
  if(EnumDisplaySettingsExW(null,-1,cur,0)){
   Write(cur,72,0x400000);
   foreach(uint hz in new uint[]{50,60,61,62,63,64,65,66,67,68,69,70,72,75,90}){Write(cur,184,hz);Console.WriteLine("CDS_TEST {0}Hz: {1}",hz,ChangeDisplaySettingsExW(null,cur,IntPtr.Zero,2,IntPtr.Zero));}
  }
  uint pn,mn;
  if(GetDisplayConfigBufferSizes(2,out pn,out mn)!=0)throw new Exception("size");
  var path=new byte[pn*72];var mode=new byte[mn*64];
  if(QueryDisplayConfig(2,ref pn,path,ref mn,mode,IntPtr.Zero)!=0||pn!=1) throw new Exception("expected one active path");
  int k=checked((int)Read(path,32)*64);
  if(k<0 || k>=mn*64|| Read(mode,k)!=2)throw new Exception("target index");
  Console.WriteLine("Output {0:X}, active {1}x{2}, total {3}x{4}, pixel clock {5} Hz, H {6}/{7}, V {8}/{9}, path {10}/{11}",Read(path,36), Read(mode,k+40),Read(mode,k+44),Read(mode,k+48),Read(mode,k+52),BitConverter.ToUInt64(mode,k+16),Read(mode,k+24),Read(mode,k+28),Read(mode,k+32),Read(mode,k+36),Read(path,48),Read(path,52));
  const uint validateOnly=0x40 | 0x20;
  Console.WriteLine("Current configuration validation: "+SetDisplayConfig(pn,path,mn,mode,validateOnly));
  if(Read(mode,k+40)!=1200||Read(mode,k+44)!=1920) return;
  foreach(uint px in new uint[]{138267000,165920000,168685000,171450000,174216000,176981000,179746000,182512000,185277000,188042000,190808000,193573000,199104000,207400000,248880000}){
    var m=(byte[])mode.Clone();var p=(byte[])path.Clone();
    Write(m,k+16,px);Write(m,k+20,0);
    Write(m,k+24,px/10);Write(m,k+28,127);
    Write(m,k+32,px/10);Write(m,k+36,276532);
    Write(p,48,px/10);Write(p,52,276532);
    Console.WriteLine("SDC_VALIDATE clock {0}: {1}",px,SetDisplayConfig(pn,p,mn,m,validateOnly));
  }
 }
}
'@
[ModeCheck]::Probe()
