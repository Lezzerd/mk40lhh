# DMI tool (no Python needed). A .dmi is a PNG with a zTXt "Description" chunk.
#   powershell -File dmi.ps1 read  <file.dmi>                        -> prints the description
#   powershell -File dmi.ps1 write <sheet.png> <desc.txt> <out.dmi>  -> PNG + description = DMI
param([string]$Mode, [string]$A, [string]$B, [string]$C)
$ErrorActionPreference = 'Stop'

Add-Type -ReferencedAssemblies System.IO.Compression -TypeDefinition @'
using System;
using System.IO;
using System.IO.Compression;
using System.Text;

public static class DmiTool {
	static uint[] table;
	static uint Crc(byte[] d, int off, int len) {
		if (table == null) {
			table = new uint[256];
			for (uint n = 0; n < 256; n++) {
				uint c = n;
				for (int k = 0; k < 8; k++) c = (c & 1) != 0 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
				table[n] = c;
			}
		}
		uint crc = 0xFFFFFFFFu;
		for (int i = off; i < off + len; i++) crc = table[(crc ^ d[i]) & 0xFF] ^ (crc >> 8);
		return crc ^ 0xFFFFFFFFu;
	}
	static uint BE(byte[] b, int o) { return ((uint)b[o] << 24) | ((uint)b[o+1] << 16) | ((uint)b[o+2] << 8) | b[o+3]; }
	static void PutBE(Stream s, uint v) { s.WriteByte((byte)(v >> 24)); s.WriteByte((byte)(v >> 16)); s.WriteByte((byte)(v >> 8)); s.WriteByte((byte)v); }

	static byte[] Zlib(byte[] data) {
		var raw = new MemoryStream();
		using (var ds = new DeflateStream(raw, CompressionMode.Compress, true)) ds.Write(data, 0, data.Length);
		uint a = 1, b = 0;
		foreach (byte x in data) { a = (a + x) % 65521; b = (b + a) % 65521; }
		var o = new MemoryStream();
		o.WriteByte(0x78); o.WriteByte(0x9C);
		var r = raw.ToArray(); o.Write(r, 0, r.Length);
		PutBE(o, (b << 16) | a);
		return o.ToArray();
	}
	static byte[] Unzlib(byte[] data, int off, int len) {
		var ms = new MemoryStream(data, off + 2, len - 6);
		var o = new MemoryStream();
		using (var ds = new DeflateStream(ms, CompressionMode.Decompress)) ds.CopyTo(o);
		return o.ToArray();
	}

	public static string Read(string path) {
		var buf = File.ReadAllBytes(path);
		int p = 8;
		while (p < buf.Length) {
			int len = (int)BE(buf, p);
			string type = Encoding.ASCII.GetString(buf, p + 4, 4);
			if (type == "zTXt" || type == "tEXt") {
				int s = p + 8, z = Array.IndexOf(buf, (byte)0, s);
				string key = Encoding.ASCII.GetString(buf, s, z - s);
				if (key == "Description") {
					if (type == "zTXt") return Encoding.UTF8.GetString(Unzlib(buf, z + 2, s + len - (z + 2)));
					return Encoding.UTF8.GetString(buf, z + 1, s + len - (z + 1));
				}
			}
			p += 12 + len;
		}
		throw new Exception("No Description chunk");
	}

	public static void Write(string pngPath, string descPath, string outPath) {
		var png = File.ReadAllBytes(pngPath);
		string desc = File.ReadAllText(descPath).Replace("\r\n", "\n");
		var cd = new MemoryStream();
		var kw = Encoding.ASCII.GetBytes("Description"); cd.Write(kw, 0, kw.Length);
		cd.WriteByte(0); cd.WriteByte(0);
		var z = Zlib(Encoding.UTF8.GetBytes(desc)); cd.Write(z, 0, z.Length);
		var data = cd.ToArray();
		var typed = new byte[4 + data.Length];
		Encoding.ASCII.GetBytes("zTXt").CopyTo(typed, 0); data.CopyTo(typed, 4);
		var o = new MemoryStream();
		o.Write(png, 0, 33);                          // signature + IHDR
		PutBE(o, (uint)data.Length); o.Write(typed, 0, typed.Length); PutBE(o, Crc(typed, 0, typed.Length));
		int p = 33;
		while (p < png.Length) {
			int len = (int)BE(png, p);
			string type = Encoding.ASCII.GetString(png, p + 4, 4);
			if (type != "zTXt" && type != "tEXt" && type != "iTXt") o.Write(png, p, 12 + len);
			p += 12 + len;
		}
		File.WriteAllBytes(outPath, o.ToArray());
	}
}
'@

if ($Mode -eq 'read') { [DmiTool]::Read($A) }
elseif ($Mode -eq 'write') { [DmiTool]::Write($A, $B, $C); "wrote $C ($((Get-Item $C).Length) bytes)" }
else { 'usage: dmi.ps1 read <dmi> | write <png> <desc> <out.dmi>' }
