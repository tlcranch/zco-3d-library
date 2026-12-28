using System;
using System.Runtime.InteropServices;
public static class LibraryFileMetadata {
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]
 struct FindData {public uint Attributes;public System.Runtime.InteropServices.ComTypes.FILETIME Created,Accessed,Modified;public uint SizeHigh,SizeLow,Tag,Reserved;[MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)]public string Name;[MarshalAs(UnmanagedType.ByValTStr,SizeConst=14)]public string Alternate;}
 [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]static extern IntPtr FindFirstFile(string path,out FindData data);
 [DllImport("kernel32.dll")]static extern bool FindClose(IntPtr handle);
 public static bool IsCloudFolder(string path){FindData data;var handle=FindFirstFile(path.TrimEnd('\\'),out data);if(handle==new IntPtr(-1))return false;try{return (data.Tag&0xFFFF0FFFu)==0x9000001Au||data.Tag==0x80000015u;}finally{FindClose(handle);}}
}
