# Рисует icons/cyber_items.dmi из items.txt (без Python). Запуск: powershell -File items.ps1
# Вещи собираются из объёмных фигур и снимаются в изометрии; x -- вправо-вниз, y -- влево-вниз, z -- вверх.
# МАШИНЫ -- наоборот, лицом к зрителю, строками пикселей, как portgen и relay ядра.
# MAT буква: правая грань, левая, верх, блик, тень. B материал x y z длина ширина высота -- брусок;
# Y материал ось x y z радиус длина -- цилиндр; O материал x y z радиус -- шар; REND x y [only=буквы] [hide=буквы] [bare] -- снять;
# W светлый тёмный x,y ... -- провод по экрану; D, L -- точки и линии; G x y и строки с | -- рисунок строками; MACRO ... END, USE, CLR.
# Новое состояние впишите и в items_dmi.txt, в том же порядке.
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;using System.IO;using System.Collections.Generic;using System.Drawing;using System.Drawing.Imaging;using System.Globalization;
public class Pr{public char k,m,ax;public double a,b,c,d,e,f;}
public static class A{
 static Dictionary<char,string> P=new Dictionary<char,string>();static Dictionary<char,Color[]> Mt=new Dictionary<char,Color[]>();
 public static List<string> Names=new List<string>();static Color[,] F;static List<Pr> Sc=new List<Pr>();
 static Color Hex(string h){return Color.FromArgb(255,Convert.ToInt32(h.Substring(0,2),16),Convert.ToInt32(h.Substring(2,2),16),Convert.ToInt32(h.Substring(4,2),16));}
 static double N(string s){return double.Parse(s,CultureInfo.InvariantCulture);}
 static void Line(int x0,int y0,int x1,int y1,Action<int,int> f){int dx=Math.Abs(x1-x0),dy=-Math.Abs(y1-y0),sx=x0<x1?1:-1,sy=y0<y1?1:-1,e=dx+dy;while(true){f(x0,y0);if(x0==x1&&y0==y1)break;int q=2*e;if(q>=dy){e+=dy;x0+=sx;}if(q<=dx){e+=dx;y0+=sy;}}}
 static void Put(Color c,int x,int y){if(x>=0&&y>=0&&x<32&&y<32)F[x,y]=c;}
 // луч идёт на зрителя вдоль (1,1,1): видны верх, левая грань (+y) и правая (+x)
 static bool Hit(Pr p,double x,double y,double z,out double t,out double nx,out double ny,out double nz){t=-1e9;nx=ny=nz=0;
  if(p.k=='B'){double lo=Math.Max(Math.Max(p.a-x,p.b-y),p.c-z),hx=p.d-x,hy=p.e-y,hz=p.f-z,hi=Math.Min(Math.Min(hx,hy),hz);if(hi<=lo)return false;t=hi;if(hz<=hx&&hz<=hy)nz=1;else if(hy<=hx)ny=1;else nx=1;return true;}
  if(p.k=='S'){double ox=x-p.a,oy=y-p.b,oz=z-p.c,b=ox+oy+oz,q=b*b-3*(ox*ox+oy*oy+oz*oz-p.d*p.d);if(q<0)return false;t=(-b+Math.Sqrt(q))/3;nx=(ox+t)/p.d;ny=(oy+t)/p.d;nz=(oz+t)/p.d;return true;}
  // цилиндр: центр начала a,b,c; радиус d; длина e вдоль оси
  double u,v,w;if(p.ax=='z'){u=x-p.a;v=y-p.b;w=z-p.c;}else if(p.ax=='x'){u=y-p.b;v=z-p.c;w=x-p.a;}else{u=x-p.a;v=z-p.c;w=y-p.b;}
  double B=u+v,D=B*B-2*(u*u+v*v-p.d*p.d);if(D<0)return false;double s1=(-B-Math.Sqrt(D))/2,s2=(-B+Math.Sqrt(D))/2,l=Math.Max(s1,-w),h=Math.Min(s2,p.e-w);if(h<=l)return false;t=h;
  double nu=0,nv=0,nw=0;if(p.e-w<=s2)nw=1;else{nu=(u+t)/p.d;nv=(v+t)/p.d;}
  if(p.ax=='z'){nx=nu;ny=nv;nz=nw;}else if(p.ax=='x'){ny=nu;nz=nv;nx=nw;}else{nx=nu;nz=nv;ny=nw;}return true;}
 static void Render(int ox,int oy,string only,string hide,bool line){int n=32;var id=new int[n,n];var col=new Color[n,n];var mat=new char[n,n];var fc=new int[n,n];var dp=new double[n,n];var has=new bool[n,n];
  for(int px=0;px<n;px++)for(int py=0;py<n;py++){double sx=px-ox+0.5,sy=py-oy+0.5,x=sx/2,y=-sx/2,z=-sy,bt=-1e8;dp[px,py]=-1e8;
   for(int i=0;i<Sc.Count;i++){double t,a,b,c;if(!Hit(Sc[i],x,y,z,out t,out a,out b,out c)||t<bt-1e-6)continue;bt=t;has[px,py]=true;id[px,py]=i;mat[px,py]=Sc[i].m;dp[px,py]=t;
    double v=Math.Max(0,c)*Math.Max(0,c)+0.55*Math.Max(0,b)*Math.Max(0,b)+0.12*Math.Max(0,a)*Math.Max(0,a);int s=v>0.97?2:v>0.8?3:v>0.62?2:v>0.36?1:0;fc[px,py]=c>0.97?3:b>0.97?2:a>0.97?1:0;col[px,py]=Mt[Sc[i].m][s];}}
  var outc=new Color[n,n];
  for(int px=0;px<n;px++)for(int py=0;py<n;py++){if(!has[px,py])continue;var c=col[px,py];var M=Mt[mat[px,py]];
   if(fc[px,py]==3&&py+1<n){bool e=!has[px,py+1]||fc[px,py+1]==2&&id[px,py+1]==id[px,py];if(e)c=M[3];}          // блик по переднему ребру
   if(py>0&&px>0){bool sh=(has[px,py-1]&&dp[px,py-1]>dp[px,py]+2.2)||(has[px-1,py]&&dp[px-1,py]>dp[px,py]+2.2);if(sh&&line)c=M[4];}   // тень под выступом
   outc[px,py]=c;}
  for(int px=0;px<n;px++)for(int py=0;py<n;py++){
   if(has[px,py]){if(only!=null&&only.IndexOf(mat[px,py])<0)continue;if(hide!=null&&hide.IndexOf(mat[px,py])>=0)continue;Put(outc[px,py],px,py);}
   else if(line&&only==null){bool d=py>0&&has[px,py-1]||px>0&&has[px-1,py]&&false,u=py+1<n&&has[px,py+1],l=px+1<n&&has[px+1,py],r=px>0&&has[px-1,py];if(d)Put(Hex(P['K']),px,py);else if(u||l||r)Put(Hex(P[r&&!u?'K':'o']),px,py);}}}
 public static void Run(string file,string sheet,string view,int z,int cols){
  var spr=new List<Color[,]>();var mac=new Dictionary<string,List<string>>();List<string> rec=null;int gx=0,gy=0;
  Action<string> ex=null;ex=raw=>{var s=raw.Trim();if(s==""||s[0]=='#')return;
   if(s=="END"){rec=null;return;}if(s.StartsWith("MACRO ")){rec=new List<string>();mac[s.Substring(6)]=rec;return;}if(rec!=null){rec.Add(s);return;}
   if(s[0]=='|'){for(int i=1;i<s.Length;i++)if(s[i]!='.')Put(Hex(P[s[i]]),gx+i-1,gy);gy++;return;}
   var t=s.Split(new[]{' '},StringSplitOptions.RemoveEmptyEntries);Pr p;
   switch(t[0]){
    case "C":for(int i=1;i<t.Length;i++)P[t[i][0]]=t[i].Substring(2);break;
    case "MAT":{var c=new Color[5];for(int i=0;i<5;i++)c[i]=Hex(t[2+i]);Mt[t[1][0]]=c;break;}
    case "S":Names.Add(t[1]);F=new Color[32,32];spr.Add(F);Sc.Clear();break;
    case "CLR":Sc.Clear();break;
    case "USE":foreach(var l in mac[t[1]].ToArray())ex(l);break;
    case "B":p=new Pr();p.k='B';p.m=t[1][0];p.a=N(t[2]);p.b=N(t[3]);p.c=N(t[4]);p.d=N(t[2])+N(t[5]);p.e=N(t[3])+N(t[6]);p.f=N(t[4])+N(t[7]);Sc.Add(p);break;
    case "Y":p=new Pr();p.k='C';p.m=t[1][0];p.ax=t[2][0];p.a=N(t[3]);p.b=N(t[4]);p.c=N(t[5]);p.d=N(t[6]);p.e=N(t[7]);Sc.Add(p);break;
    case "O":p=new Pr();p.k='S';p.m=t[1][0];p.a=N(t[2]);p.b=N(t[3]);p.c=N(t[4]);p.d=N(t[5]);Sc.Add(p);break;
    case "REND":{string on=null,hi=null;bool ln=true;for(int i=3;i<t.Length;i++){if(t[i].StartsWith("only="))on=t[i].Substring(5);else if(t[i].StartsWith("hide="))hi=t[i].Substring(5);else if(t[i]=="bare")ln=false;}Render(int.Parse(t[1]),int.Parse(t[2]),on,hi,ln);break;}
    case "W":{for(int ps=0;ps<3;ps++)for(int i=3;i<t.Length-1;i++){var a=t[i].Split(',');var b=t[i+1].Split(',');int q=ps;Line(int.Parse(a[0]),int.Parse(a[1]),int.Parse(b[0]),int.Parse(b[1]),(x,y)=>{if(q==0){Put(Hex(P['K']),x,y+2);}else if(q==1)Put(Hex(P[t[2][0]]),x,y+1);else Put(Hex(P[((x+y)%5==4)?t[2][0]:t[1][0]]),x,y);});}break;}
    case "L":for(int i=2;i<t.Length-1;i++){var a=t[i].Split(',');var b=t[i+1].Split(',');Line(int.Parse(a[0]),int.Parse(a[1]),int.Parse(b[0]),int.Parse(b[1]),(x,y)=>Put(Hex(P[t[1][0]]),x,y));}break;
    case "G":gx=int.Parse(t[1]);gy=int.Parse(t[2]);break;
    case "D":for(int i=2;i<t.Length;i++){var a=t[i].Split(',');Put(Hex(P[t[1][0]]),int.Parse(a[0]),int.Parse(a[1]));}break;
    default:throw new Exception("? "+s);}};
  foreach(var l in File.ReadAllLines(file))ex(l);
  int N0=spr.Count,sc=(int)Math.Ceiling(Math.Sqrt(N0));var b1=new Bitmap(32*sc,32*((N0+sc-1)/sc),PixelFormat.Format32bppArgb);
  int rows=(N0+cols-1)/cols;var b2=new Bitmap(cols*34*z,rows*34*z);using(var g=Graphics.FromImage(b2))g.Clear(Color.FromArgb(92,94,98));
  for(int n=0;n<N0;n++)for(int x=0;x<32;x++)for(int y=0;y<32;y++){var c=spr[n][x,y];if(c.A==0)continue;b1.SetPixel(n%sc*32+x,n/sc*32+y,c);for(int i=0;i<z;i++)for(int j=0;j<z;j++)b2.SetPixel((n%cols*34+x+1)*z+i,(n/cols*34+y+1)*z+j,c);}
  b1.Save(sheet,ImageFormat.Png);b2.Save(view,ImageFormat.Png);}}
'@
$png = Join-Path $env:TEMP 'cyber_items.png'
[A]::Run("$PSScriptRoot\items.txt", $png, (Join-Path $env:TEMP 'cyber_items_view.png'), 6, 6)
& "$PSScriptRoot\dmi.ps1" write $png "$PSScriptRoot\items_dmi.txt" "$PSScriptRoot\..\icons\cyber_items.dmi"
