# Рисует icons/datajack.dmi -- датаджек в руках (без Python). Запуск: powershell -File hands.ps1
# Свой датаджек -- часть руки: гнездо нейропорта на предплечье, из него петлёй двойной кабель, штекер в пальцах.
# Сервисный -- просто кабель в кулаке. Точки заданы для правой руки; левая -- зеркало. Порядок: юг, север, восток, запад.
Add-Type -AssemblyName System.Drawing
$c2 = New-Object 'System.Collections.Hashtable' ([StringComparer]::Ordinal)
'b 3f79c1','B 353e7b','r c1293f','R 632834','l c2c1c9','M a3a3a3','S 515151','o 333941','c c6ac70','C b88430','i 79f8e6','g ff8a70','y d8b860','Y 806733','k 242424' | % { $p = $_.Split(' '); $c2[$p[0]] = [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($p[1].Substring(0,2),16), [Convert]::ToInt32($p[1].Substring(2,2),16), [Convert]::ToInt32($p[1].Substring(4,2),16)) }
$own = @{
 S = 'o 7,13 8,13 9,14 9,15 l 7,14 M 8,14 g 7,15 S 8,15 o 7,16 8,16 b 6,14 5,15 4,16 3,18 3,19 4,21 B 3,17 3,20 5,22 6,22 r 6,15 4,18 4,19 5,21 R 5,16 4,17 4,20 6,21 S 7,21 M 7,22 i 8,21 l 8,22 7,23 M 8,23 c 7,24 C 8,24'
 E = 'o 11,13 12,13 13,14 13,15 l 11,14 M 12,14 g 11,15 S 12,15 o 11,16 12,16 b 10,14 9,15 8,16 7,18 7,19 9,21 B 7,17 8,20 10,22 11,22 r 10,15 8,17 8,18 9,20 11,21 R 9,16 8,19 10,21 12,21 S 13,21 13,20 M 14,21 i 14,20 l 15,20 16,20 M 15,21 16,21 c 17,20 C 17,21'
 W = 'S 11,20 M 10,20 i 10,19 l 9,19 M 9,20 c 8,19 C 8,20 b 11,21 11,23 B 11,22 12,24 13,24 r 12,21 12,23 R 12,22 13,23'
}
$svc = @{
 S = 'S 7,20 M 7,21 g 8,20 l 8,21 7,22 M 8,22 c 7,23 C 8,23 y 6,20 5,21 4,23 5,25 Y 4,22 4,24 6,26 7,26 k 6,21 5,22 5,23 5,24 6,25 y 8,26 9,25 Y 10,24 10,23'
 E = 'S 13,21 13,20 M 14,21 g 14,20 l 15,20 16,20 M 15,21 16,21 c 17,20 C 17,21 y 12,21 11,22 10,24 11,26 Y 10,23 10,25 12,27 13,27 k 12,22 11,23 11,24 11,25 12,26 y 14,26 Y 15,25 15,24'
 W = 'S 11,20 M 10,20 g 10,19 l 9,19 M 9,20 c 8,19 C 8,20 y 11,21 10,23 Y 10,22 10,24 11,25 k 11,22 11,23 11,24 y 12,25'
}
$sheet = New-Object Drawing.Bitmap 128, 128, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
# axis 30 -- вид спереди и сзади, 31 -- сбоку
function Put-Hand($text, $frame, $axis) {
	$key = $null
	foreach ($t in $text.Split(' ')) {
		if ($t -notmatch ',') { $key = $t; continue }
		$x, $y = $t.Split(',') | % { [int]$_ }
		if ($axis) { $x = $axis - $x }
		$sheet.SetPixel(($frame % 4) * 32 + $x, [math]::Floor($frame / 4) * 32 + $y, $c2[$key])
	}
}
$n = 0
foreach ($set in $own, $svc) {
	# левая
	Put-Hand $set.S $n 30; Put-Hand $set.S ($n + 1) 0; Put-Hand $set.W ($n + 2) 31; Put-Hand $set.E ($n + 3) 31
	# правая
	Put-Hand $set.S ($n + 4) 0; Put-Hand $set.S ($n + 5) 30; Put-Hand $set.E ($n + 6) 0; Put-Hand $set.W ($n + 7) 0
	$n += 8
}
$png = Join-Path $env:TEMP 'cyber_hands.png'; $txt = Join-Path $env:TEMP 'cyber_hands.txt'
$sheet.Save($png)
$d = "# BEGIN DMI`nversion = 4.0`n`twidth = 32`n`theight = 32`n"
foreach ($s in 'datajack_l', 'datajack_r', 'datajack_service_l', 'datajack_service_r') { $d += "state = `"$s`"`n`tdirs = 4`n`tframes = 1`n" }
[IO.File]::WriteAllText($txt, $d + "# END DMI`n")
& "$PSScriptRoot\dmi.ps1" write $png $txt "$PSScriptRoot\..\icons\datajack.dmi"
