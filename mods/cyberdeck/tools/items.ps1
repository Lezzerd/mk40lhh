# Рисует icons/cyber_items.dmi из items.txt (без Python). Запуск: powershell -File items.ps1
# Стиль и палитра -- как у ядра: augment.dmi, datadisks.dmi, modular_components.dmi.
# Команды в items.txt: C буква=цвет; S имя; G x y -- куда класть строки рисунка, сами строки с |, точка -- пусто;
# W светлый тёмный x,y x,y ... -- провод; D буква x,y ... -- точки; MACRO ... END и USE.
# Новое состояние впишите и в items_dmi.txt, в том же порядке.
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;using System.IO;using System.Collections.Generic;using System.Drawing;using System.Drawing.Imaging;
public static class A{
 static Dictionary<char,string> P=new Dictionary<char,string>();
 public static List<string> Names=new List<string>();
 static Color Hex(string h){return Color.FromArgb(255,Convert.ToInt32(h.Substring(0,2),16),Convert.ToInt32(h.Substring(2,2),16),Convert.ToInt32(h.Substring(4,2),16));}
 static void Line(int x0,int y0,int x1,int y1,Action<int,int> f){int dx=Math.Abs(x1-x0),dy=-Math.Abs(y1-y0),sx=x0<x1?1:-1,sy=y0<y1?1:-1,e=dx+dy;while(true){f(x0,y0);if(x0==x1&&y0==y1)break;int q=2*e;if(q>=dy){e+=dy;x0+=sx;}if(q<=dx){e+=dx;y0+=sy;}}}
 public static void Run(string file,string sheet,string view,int z,int cols){
  var spr=new List<Color[,]>();Color[,] F=null;var mac=new Dictionary<string,List<string>>();List<string> rec=null;int gx=0,gy=0;
  Action<char,int,int> put=(c,x,y)=>{if(c=='.'||c==' ')return;if(x<0||y<0||x>31||y>31)throw new Exception(Names[Names.Count-1]+" out "+x+","+y);if(!P.ContainsKey(c))throw new Exception(Names[Names.Count-1]+" char "+c);F[x,y]=Hex(P[c]);};
  Action<string> ex=null;ex=raw=>{var s=raw.TrimEnd();if(s==""||s.StartsWith("# "))return;
   if(s=="END"){rec=null;return;}if(s.StartsWith("MACRO ")){rec=new List<string>();mac[s.Substring(6)]=rec;return;}if(rec!=null){rec.Add(s);return;}
   var t=s.Split(new[]{' '},StringSplitOptions.RemoveEmptyEntries);
   if(s[0]=='|'){for(int i=1;i<s.Length;i++)put(s[i],gx+i-1,gy);gy++;return;}
   switch(t[0]){
    case "C":for(int i=1;i<t.Length;i++)P[t[i][0]]=t[i].Substring(2);break;
    case "S":Names.Add(t[1]);F=new Color[32,32];spr.Add(F);break;
    case "G":gx=int.Parse(t[1]);gy=int.Parse(t[2]);break;
    case "USE":foreach(var l in mac[t[1]].ToArray())ex(l);break;
    // провод: светлый, тёмный, точки; W -- пара сразу
    case "W":{for(int ps=0;ps<2;ps++)for(int i=3;i<t.Length-1;i++){var a=t[i].Split(',');var b=t[i+1].Split(',');int p=ps;Line(int.Parse(a[0]),int.Parse(a[1]),int.Parse(b[0]),int.Parse(b[1]),(x,y)=>{if(p==0){put(t[2][0],x,y+1);}else put(((x+y)%5==4)?t[2][0]:t[1][0],x,y);});}break;}
    case "D":for(int i=2;i<t.Length;i++){var a=t[i].Split(',');put(t[1][0],int.Parse(a[0]),int.Parse(a[1]));}break;
    default:throw new Exception("? "+s);}};
  foreach(var l in File.ReadAllLines(file))ex(l);
  int N=spr.Count,sc=(int)Math.Ceiling(Math.Sqrt(N));var b1=new Bitmap(32*sc,32*((N+sc-1)/sc),PixelFormat.Format32bppArgb);
  int rows=(N+cols-1)/cols;var b2=new Bitmap(cols*34*z,rows*34*z);using(var g=Graphics.FromImage(b2))g.Clear(Color.FromArgb(92,94,98));
  for(int n=0;n<N;n++)for(int x=0;x<32;x++)for(int y=0;y<32;y++){var c=spr[n][x,y];if(c.A==0)continue;b1.SetPixel(n%sc*32+x,n/sc*32+y,c);for(int i=0;i<z;i++)for(int j=0;j<z;j++)b2.SetPixel((n%cols*34+x+1)*z+i,(n/cols*34+y+1)*z+j,c);}
  b1.Save(sheet,ImageFormat.Png);b2.Save(view,ImageFormat.Png);}}
'@
$png = Join-Path $env:TEMP 'cyber_items.png'
[A]::Run("$PSScriptRoot\items.txt", $png, (Join-Path $env:TEMP 'cyber_items_view.png'), 6, 7)
& "$PSScriptRoot\dmi.ps1" write $png "$PSScriptRoot\items_dmi.txt" "$PSScriptRoot\..\icons\cyber_items.dmi"
