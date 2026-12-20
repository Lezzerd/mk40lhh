#!/usr/bin/env python3
"""
GIF -> DMI (один анимированный state).  Нужен Pillow.
  python3 tools/gif_to_dmi.py tools/glitch_border_source.gif icons/glitch_border.dmi border 640 360
Кадры композитятся с учётом disposal, масштабируются в премультиплицированной альфе
(без тёмных ореолов), задержки берутся из GIF (мс -> тики BYOND, 100 мс = 1 тик).
"""
import sys, math
from PIL import Image, ImageSequence, PngImagePlugin

src, dst, state, W, H = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
im = Image.open(src)
frames, delays = [], []
for fr in ImageSequence.Iterator(im):
    rgba = fr.convert("RGBA")
    small = rgba.convert("RGBa").resize((W, H), Image.LANCZOS).convert("RGBA")
    frames.append(small)
    delays.append(round(fr.info.get("duration", 100) / 100.0, 2))
n = len(frames)
cols = min(n, 3)
rows = math.ceil(n / cols)
sheet = Image.new("RGBA", (cols * W, rows * H), (0, 0, 0, 0))
for i, f in enumerate(frames):
    sheet.paste(f, ((i % cols) * W, (i // cols) * H))
meta = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % W, "\theight = %d" % H,
        'state = "%s"' % state, "\tdirs = 1", "\tframes = %d" % n,
        "\tdelay = " + ",".join(("%g" % d) for d in delays), "# END DMI"]
info = PngImagePlugin.PngInfo()
info.add_text("Description", "\n".join(meta) + "\n", zip=True)
sheet.save(dst, "PNG", pnginfo=info)
print("кадров:", n, "| размер кадра: %dx%d" % (W, H), "| лист: %dx%d" % sheet.size, "| задержки (тики):", delays)
