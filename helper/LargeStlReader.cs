using System;
using System.IO;
using System.Text;
using System.Globalization;
using System.Collections.Generic;
public static class LargeStlReader {
 static void Walk(string path, Action<double[]> visit) {
  using(var s=File.OpenRead(path))using(var r=new BinaryReader(s)) {
   bool binary=false;uint count=0;if(s.Length>=84){s.Position=80;count=r.ReadUInt32();binary=84L+count*50L==s.Length;}
   if(binary){s.Position=84;var v=new double[9];for(uint i=0;i<count;i++){s.Position+=12;for(int j=0;j<9;j++){v[j]=r.ReadSingle();if(double.IsNaN(v[j])||double.IsInfinity(v[j]))throw new FormatException("Invalid STL coordinate.");}r.ReadUInt16();visit(v);}return;}
  }
  using(var reader=new StreamReader(path)){string line;var v=new double[9];int n=0;while((line=reader.ReadLine())!=null){line=line.Trim();if(!line.StartsWith("vertex ",StringComparison.OrdinalIgnoreCase)&&!line.StartsWith("vertex\t",StringComparison.OrdinalIgnoreCase))continue;var parts=line.Split((char[])null,StringSplitOptions.RemoveEmptyEntries);if(parts.Length!=4)throw new FormatException("Invalid ASCII STL vertex.");for(int k=1;k<=3;k++){double x;if(!double.TryParse(parts[k],NumberStyles.Float,CultureInfo.InvariantCulture,out x)||double.IsNaN(x)||double.IsInfinity(x))throw new FormatException("Invalid STL coordinate.");v[n++]=x;}if(n==9){visit(v);n=0;}}if(n!=0)throw new FormatException("Incomplete STL triangle.");}
 }
 public static byte[] Read(string path) {
  double[] min={double.PositiveInfinity,double.PositiveInfinity,double.PositiveInfinity},max={double.NegativeInfinity,double.NegativeInfinity,double.NegativeInfinity};long count=0;
  Walk(path,v=>{count++;for(int i=0;i<9;i++){int k=i%3;min[k]=Math.Min(min[k],v[i]);max[k]=Math.Max(max[k],v[i]);}});if(count==0)throw new FormatException("No STL triangles found.");
  const int N=48;double step=Math.Max(Math.Max(max[0]-min[0],max[1]-min[1]),max[2]-min[2])/N;if(step<=0)throw new FormatException("Empty STL bounds.");var cells=new HashSet<int>();
  Walk(path,v=>{double longest=0;for(int a=0;a<3;a++)for(int b=a+1;b<3;b++){double d=0;for(int k=0;k<3;k++){double t=v[a*3+k]-v[b*3+k];d+=t*t;}longest=Math.Max(longest,Math.Sqrt(d));}int cuts=Math.Max(1,Math.Min(180,(int)Math.Ceiling(longest/step*2)));for(int i=0;i<=cuts;i++)for(int j=0;j<=cuts-i;j++){double u=(double)i/cuts,w=(double)j/cuts;int[] q=new int[3];for(int k=0;k<3;k++){double p=v[k]+u*(v[k+3]-v[k])+w*(v[k+6]-v[k]);q[k]=Math.Max(0,Math.Min(N-1,(int)Math.Floor((p-min[k])/step)));}cells.Add(q[0]+N*(q[1]+N*q[2]));}});
  using(var ms=new MemoryStream())using(var writer=new BinaryWriter(ms)){writer.Write(new byte[80]);writer.Write((uint)0);uint total=0;int[,] directions={{-1,0,0},{1,0,0},{0,-1,0},{0,1,0},{0,0,-1},{0,0,1}};int[,,] faces={{{0,0,0},{0,0,1},{0,1,1},{0,1,0}},{{1,0,0},{1,1,0},{1,1,1},{1,0,1}},{{0,0,0},{1,0,0},{1,0,1},{0,0,1}},{{0,1,0},{0,1,1},{1,1,1},{1,1,0}},{{0,0,0},{0,1,0},{1,1,0},{1,0,0}},{{0,0,1},{1,0,1},{1,1,1},{0,1,1}}};
   foreach(int key in cells){int x=key%N,y=key/N%N,z=key/N/N;int[] c={x,y,z};for(int f=0;f<6;f++){int a=x+directions[f,0],b=y+directions[f,1],d=z+directions[f,2];if(a>=0&&a<N&&b>=0&&b<N&&d>=0&&d<N&&cells.Contains(a+N*(b+N*d)))continue;for(int t=0;t<2;t++){writer.Write(0f);writer.Write(0f);writer.Write(0f);foreach(int corner in (t==0?new[]{0,1,2}:new[]{0,2,3}))for(int k=0;k<3;k++)writer.Write((float)(min[k]+(c[k]+faces[f,corner,k])*step));writer.Write((ushort)0);total++;}}}ms.Position=80;writer.Write(total);return ms.ToArray();}
 }
}
