using System;
using System.IO;
using System.Security.Cryptography;
using System.Collections.Generic;
using System.IO.Compression;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
public static class MiniBookMedia {
    [DllImport("shlwapi.dll", CharSet=CharSet.Unicode, PreserveSig=false)]
    static extern void SHCreateStreamOnFileEx(string path,uint mode,uint attr,bool create,IStream template,out IStream stream);

    // COM objects for the Windows IMAPI image writer must be created on an STA.
    static dynamic Create(string id){return Activator.CreateInstance(Type.GetTypeFromProgID("IMAPI2FS."+id,true));}
    static dynamic Boot(string path,int platform){
        dynamic option=Create("BootOptions");
        option.PlatformId=platform;
        option.Manufacturer="Microsoft";
        IStream input;
        SHCreateStreamOnFileEx(path,0x20,0,false,null,out input);
        option.AssignBootImage(input);
        option.Emulation=0; // IMAPI otherwise infers floppy emulation for 1.44 MB EFI images.
        return option;
    }
    public static void WriteImage(string folder,string destination,Action<int> progress){
        dynamic image=Create("MsftFileSystemImage");
        image.FileSystemsToCreate=4;
        image.UDFRevision=0x102;
        image.FreeMediaBlocks=16000000;
        image.VolumeName="MINIBOOK6";
        image.BootImageOptionsArray=new object[]{
          Boot(Path.Combine(folder,@"boot\etfsboot.com"),0),
          Boot(Path.Combine(folder,@"efi\microsoft\boot\efisys.bin"),239)};
        image.Root.AddTree(folder,false);
        dynamic result=image.CreateResultImage();
        long total=(long)result.TotalBlocks * (long)result.BlockSize;
        var stream=(IStream)result.ImageStream;
        var count=Marshal.AllocHGlobal(4);
        try {
            using(var file=new FileStream(destination,FileMode.CreateNew,FileAccess.Write,FileShare.None)){
                var buf=new byte[1024*1024];
                int last=-1;
                while(file.Position<total){
                    int length=(int)Math.Min(buf.Length,total-file.Position);
                    stream.Read(buf,length,count);
                    int n=Marshal.ReadInt32(count);
                    if(n<=0 || n>length)throw new IOException("Incomplete ISO stream");
                    file.Write(buf,0,n);
                    int pct=(int)(100*file.Position/total);
                    if(pct!=last){progress(pct);last=pct;}
                }
                file.Flush(true);
            }
        } finally {
            Marshal.FreeHGlobal(count);
            Marshal.FinalReleaseComObject(stream);
            Marshal.FinalReleaseComObject(result);
            Marshal.FinalReleaseComObject(image);
        }
    }

    public static void CheckBootCatalog(string path) {
        using(var reader=new BinaryReader(File.OpenRead(path))){
            reader.BaseStream.Position=17*2048+71;
            long catalog=reader.ReadUInt32()*2048L;
            reader.BaseStream.Position=catalog;
            byte[] entries=reader.ReadBytes(128);
            if(entries.Length!=128 || entries[0]!=1 || entries[32]!=0x88 || entries[33]!=0 ||
               entries[64]!=0x91 || entries[65]!=0xef || entries[96]!=0x88 || entries[97]!=0 ||
               BitConverter.ToUInt16(entries,102)==0)
                throw new InvalidDataException("The ISO boot catalog is missing BIOS or UEFI startup data.");
        }
    }

    // Read only the approved files. Ignore vendor utilities outside this list.
    public static void Pack(string source,string destination,string[] names,string[] hashes,Action<int> progress){
        if(names.Length!=932 || names.Length!=hashes.Length)throw new InvalidDataException("Incorrect manifest");
        const string prefix="MiniBook_RP11D_U300_DriverPackage_20260720/Drivers/";
        using(var input=ZipFile.OpenRead(source))
        using(var output=ZipFile.Open(destination,ZipArchiveMode.Create))
        using(var sha=SHA256.Create()){
            var entries=new Dictionary<string,ZipArchiveEntry>(StringComparer.OrdinalIgnoreCase);
            foreach(var entry in input.Entries) {
                if(entry.Name.Length>0)entries.Add(entry.FullName.Replace('\\','/'),entry);
            }
            byte[] buffer=new byte[1024*1024];
            int last=-1;
            for(int i=0;i<names.Length;i++){
                string name=names[i];
                if(name.Contains("..")||name.Contains(":")||name.Contains("\\")||name.StartsWith("/"))
                    throw new InvalidDataException("Invalid path in manifest");
                ZipArchiveEntry entry;
                if(!entries.TryGetValue(prefix+name,out entry) && !entries.TryGetValue(name,out entry))
                    throw new InvalidDataException("Missing "+name);
                using(var src=entry.Open())
                using(var dest=output.CreateEntry(name,CompressionLevel.Fastest).Open()){
                    sha.Initialize();
                    int n;
                    while((n=src.Read(buffer,0,buffer.Length))>0){
                        sha.TransformBlock(buffer,0,n,null,0);
                        dest.Write(buffer,0,n);
                    }
                    sha.TransformFinalBlock(buffer,0,0);
                    if(!String.Equals(BitConverter.ToString(sha.Hash).Replace("-",""),hashes[i],StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException("Unexpected driver hash: "+name);
                }
                int pct=(i+1)*100/names.Length;
                if(pct!=last){progress(pct);last=pct;}
            }
        }
    }
}
