#!/usr/bin/env python3
"""
Генератор placeholder-спрайтов Веба -> icons/cyberweb.dmi.

Все спрайты белые/полупрозрачные: в игре они красятся через `color` образа
(см. code/web_render.dm). Когда появятся настоящие спрайты, достаточно заменить
icons/cyberweb.dmi, сохранив ИМЕНА СОСТОЯНИЙ (список в icons/README.md).
Запуск:  python3 tools/gen_placeholders.py   (нужен Pillow)
"""
import math, random, os
from PIL import Image, ImageDraw, PngImagePlugin

S = 32
COLS = 8
states = []          # (name, [frames], delay)

def new():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im, "RGBA")

def A(a, c=(255, 255, 255)):
    return (c[0], c[1], c[2], int(a))

def add(name, frames, delay=2):
    states.append((name, frames, delay if len(frames) > 1 else None))

def hexpts(cx, cy, r, rot=30):
    return [(cx + r * math.cos(math.radians(rot + 60 * i)),
             cy + r * math.sin(math.radians(rot + 60 * i))) for i in range(6)]

# ---------------------------------------------------------------- void / floor
im, d = new()
d.rectangle([0, 0, 31, 31], fill=(3, 6, 12, 255))
d.line([(0, 0), (31, 0)], fill=(8, 18, 30, 255))
d.line([(0, 0), (0, 31)], fill=(8, 18, 30, 255))
for p in [(7, 9), (22, 20), (14, 27), (27, 5)]:
    d.point(p, fill=(40, 70, 100, 255))
add("void", [im])

im, d = new()
d.rectangle([0, 0, 31, 31], outline=A(55))
for p in [(0, 0), (31, 0), (0, 31), (31, 31)]:
    d.rectangle([p[0] - 1, p[1] - 1, p[0] + 1, p[1] + 1], fill=A(170))
add("floor", [im])
im, d = new()
d.rectangle([0, 0, 31, 31], outline=A(55))
d.line([(16, 12), (16, 20)], fill=A(70)); d.line([(12, 16), (20, 16)], fill=A(70))
d.line([(0, 0), (6, 6)], fill=A(60)); d.line([(31, 31), (25, 25)], fill=A(60))
add("floor_alt", [im])

# ---------------------------------------------------------------- ICE
def ice(f, hard):
    im, d = new()
    d.rectangle([1, 1, 30, 30], fill=(190, 235, 255, 105 if hard else 75))
    d.polygon([(1, 1), (17, 1), (1, 17)], fill=A(70))
    d.polygon([(30, 30), (14, 30), (30, 14)], fill=(110, 190, 255, 85))
    d.line([(1, 30), (30, 1)], fill=A(90))
    d.line([(8, 1), (1, 8)], fill=A(120)); d.line([(30, 23), (23, 30)], fill=A(120))
    if hard:
        for k in range(8, 32, 8):
            d.line([(k, 1), (k, 30)], fill=A(75)); d.line([(1, k), (30, k)], fill=A(75))
        d.rectangle([0, 0, 31, 31], outline=A(235), width=2)
        for p in [(2, 2), (29, 2), (2, 29), (29, 29)]:
            d.rectangle([p[0] - 1, p[1] - 1, p[0] + 1, p[1] + 1], fill=A(255))
    else:
        d.rectangle([0, 0, 31, 31], outline=A(200))
    g = (f * 12) - 12
    d.line([(g, 30), (g + 18, 12)], fill=A(210), width=1)
    d.line([(g + 4, 30), (g + 22, 12)], fill=A(90), width=1)
    return im
add("ice", [ice(f, False) for f in range(4)], 3)
add("ice_hard", [ice(f, True) for f in range(4)], 3)

# ---------------------------------------------------------------- nodes
def g_generic(d): d.polygon([(16, 9), (23, 16), (16, 23), (9, 16)], outline=A(255), width=1)
def g_door(d):
    d.line([(10, 22), (10, 13), (16, 8), (22, 13), (22, 22)], fill=A(255), width=2)
    d.line([(10, 22), (22, 22)], fill=A(255), width=1)
def g_door_open(d):
    d.line([(10, 22), (10, 13), (13, 10)], fill=A(255), width=2)
    d.line([(22, 22), (22, 13), (19, 10)], fill=A(255), width=2)
    d.line([(10, 22), (22, 22)], fill=A(120), width=1)
def g_power(d): d.polygon([(17, 7), (10, 17), (15, 17), (13, 25), (22, 14), (17, 14)], fill=A(255))
def g_camera(d):
    d.ellipse([8, 11, 24, 21], outline=A(255), width=2); d.ellipse([13, 13, 19, 19], fill=A(255))
def g_turret(d):
    d.ellipse([9, 9, 23, 23], outline=A(255), width=1)
    d.line([(16, 5), (16, 27)], fill=A(255)); d.line([(5, 16), (27, 16)], fill=A(255))
def g_console(d):
    d.rectangle([9, 10, 23, 20], outline=A(255), width=2)
    d.line([(16, 20), (16, 24)], fill=A(255)); d.line([(11, 24), (21, 24)], fill=A(255))
def g_alarm(d):
    d.polygon([(16, 8), (24, 23), (8, 23)], outline=A(255), width=2)
    d.line([(16, 13), (16, 18)], fill=A(255)); d.point((16, 21), fill=A(255))
def g_comms(d):
    d.line([(16, 24), (16, 12)], fill=A(255), width=2)
    d.arc([9, 5, 23, 19], 200, 340, fill=A(255)); d.arc([5, 1, 27, 23], 210, 330, fill=A(200))
def g_switch(d):
    d.rectangle([9, 13, 23, 19], outline=A(255), width=1); d.rectangle([17, 14, 22, 18], fill=A(255))
def g_intercom(d):
    d.rectangle([10, 9, 22, 23], outline=A(255), width=2)
    for y in (13, 16, 19): d.line([(13, y), (19, y)], fill=A(220))
    d.point((16, 21), fill=A(255))
def g_proxy(d):
    d.ellipse([12, 12, 20, 20], outline=A(255), width=2)
    d.line([(16, 5), (16, 11)], fill=A(255)); d.line([(16, 21), (16, 27)], fill=A(255))
    d.line([(5, 16), (11, 16)], fill=A(255)); d.line([(21, 16), (27, 16)], fill=A(255))
    d.point((16, 16), fill=A(255))
def g_aug(d):
    d.polygon([(16, 7), (25, 16), (16, 25), (7, 16)], fill=A(255))
    d.line([(16, 11), (16, 21)], fill=(0, 0, 0, 255)); d.line([(11, 16), (21, 16)], fill=(0, 0, 0, 255))

for nm, fn in [("node_generic", g_generic), ("node_door", g_door), ("node_door_open", g_door_open),
               ("node_power", g_power), ("node_camera", g_camera), ("node_turret", g_turret),
               ("node_console", g_console), ("node_alarm", g_alarm), ("node_comms", g_comms),
               ("node_switch", g_switch), ("node_aug", g_aug), ("node_intercom", g_intercom), ("node_proxy", g_proxy)]:
    fr = []
    for f in range(4):
        im, d = new()
        a = [150, 200, 255, 200][f]
        hp = hexpts(15.5, 15.5, 14)
        d.polygon(hp, fill=A(35))
        d.line(hp + [hp[0]], fill=A(a), width=2)
        fn(d)
        fr.append(im)
    add(nm, fr, 3)

# ---------------------------------------------------------------- avatar / entry / elevator
fr = []
for f in range(4):
    im, d = new()
    d.ellipse([9, 24, 23, 30], outline=A([60, 110, 160, 110][f]))
    sh = 1 if f == 3 else 0
    d.ellipse([13, 4, 19, 10], outline=A(255), width=1)
    d.line([(16, 10), (16, 19)], fill=A(255), width=1)
    d.line([(9, 13), (23, 13)], fill=A(255)); d.line([(9, 13), (11, 19)], fill=A(200)); d.line([(23, 13), (21, 19)], fill=A(200))
    d.line([(16 + sh, 19), (12 + sh, 27)], fill=A(255)); d.line([(16 + sh, 19), (20 + sh, 27)], fill=A(255))
    d.point((16, 7), fill=A(255))
    fr.append(im)
add("avatar", fr, 3)

fr = []
for f in range(6):
    im, d = new()
    for k in range(3):
        r = 4 + ((f * 2 + k * 5) % 14)
        d.ellipse([15.5 - r, 15.5 - r, 15.5 + r, 15.5 + r], outline=A(255 - r * 14), width=1)
    d.polygon([(16, 11), (21, 16), (16, 21), (11, 16)], outline=A(255))
    fr.append(im)
add("entry", fr, 2)

def elev(f, up, down):
    im, d = new()
    d.rectangle([4, 4, 27, 27], outline=A(150)); d.rectangle([2, 2, 29, 29], outline=A(60))
    d.line([(16, 4), (16, 27)], fill=A(50))
    off = (f * 4) % 12
    for k in range(3):
        y = 6 + ((k * 8 + off) % 24)
        if up: d.line([(11, y + 3), (16, y), (21, y + 3)], fill=A(255 - (y * 5)), width=1)
        if down:
            y2 = 28 - ((k * 8 + off) % 24)
            d.line([(11, y2 - 3), (16, y2), (21, y2 - 3)], fill=A(255 - ((28 - y2) * 5)), width=1)
    return im
add("elevator_u", [elev(f, True, False) for f in range(6)], 2)
add("elevator_d", [elev(f, False, True) for f in range(6)], 2)
add("elevator_ud", [elev(f, True, True) for f in range(6)], 2)

# ---------------------------------------------------------------- comm lines (маска: N=1 S=2 E=4 W=8)
def line_frame(mask, f):
    im, d = new()
    arms = {1: ((15, 0, 16, 15), (0, -1)), 2: ((15, 16, 16, 31), (0, 1)),
            4: ((16, 15, 31, 16), (1, 0)), 8: ((0, 15, 15, 16), (-1, 0))}
    for bit, (box, vec) in arms.items():
        if not mask & bit:
            continue
        gx0, gy0, gx1, gy1 = box
        d.rectangle([gx0 - (1 if vec[0] == 0 else 0), gy0 - (1 if vec[1] == 0 else 0),
                     gx1 + (1 if vec[0] == 0 else 0), gy1 + (1 if vec[1] == 0 else 0)], fill=A(45))
        d.rectangle(box, fill=A(150))
        dist = 2 + (f * 4) % 16
        px, py = 15.5 + vec[0] * dist, 15.5 + vec[1] * dist
        d.rectangle([px - 1 - (1 if vec[0] else 0), py - 1 - (1 if vec[1] else 0),
                     px + 1 + (1 if vec[0] else 0), py + 1 + (1 if vec[1] else 0)], fill=A(255))
    d.rectangle([14, 14, 17, 17], fill=A(230))
    return im
for m in range(1, 16):
    add("line_%d" % m, [line_frame(m, f) for f in range(4)], 2)

# ---------------------------------------------------------------- decor
fr = []
for f in range(6):
    im, d = new()
    for k, (x, ph) in enumerate([(8, 0), (17, 2), (25, 4)]):
        y = 28 - ((f * 5 + ph * 4) % 26)
        d.point((x, y), fill=A(240)); d.point((x, y + 1), fill=A(110))
    fr.append(im)
add("mote", fr, 3)

fr = []
for f in range(4):
    im, d = new()
    rnd = random.Random(f * 7 + 3)
    for _ in range(5):
        x, y = rnd.randint(2, 24), rnd.randint(4, 26)
        d.rectangle([x, y, x + rnd.randint(2, 7), y + rnd.randint(1, 2)], fill=A(rnd.randint(70, 200)))
    fr.append(im)
add("glitch", fr, 1)

im, d = new()
hp = hexpts(15.5, 15.5, 12)
d.line(hp + [hp[0]], fill=A(70), width=1)
d.polygon([(16, 8), (23, 20), (9, 20)], outline=A(90))
for p in hp: d.point((int(p[0]), int(p[1])), fill=A(200))
add("sigil", [im])

fr = []
for f in range(4):
    im, d = new()
    d.ellipse([9, 24, 23, 30], outline=A(110))
    for y in range(2, 26):
        a = max(0, 210 - (26 - y) * 7 + (20 if f % 2 else 0))
        d.line([(14, y), (17, y)], fill=A(a))
    fr.append(im)
add("pillar", fr, 3)

fr = []
for f in range(4):
    im, d = new()
    hp = hexpts(15.5, 15.5, 11)
    segs = [0, 1, 3, 4] if f % 2 == 0 else [0, 2, 4]
    for i in segs:
        d.line([hp[i], hp[(i + 1) % 6]], fill=A([120, 60, 160, 40][f]), width=1)
    d.line([(12, 12), (19, 19)], fill=A([140, 40, 90, 0][f]))
    fr.append(im)
add("husk", fr, 4)

# ---------------------------------------------------------------- fx
im, d = new()
d.ellipse([1, 1, 30, 30], outline=A(255)); d.ellipse([3, 3, 28, 28], outline=A(110))
add("ping", [im])

fr = []
for f in range(4):
    im, d = new()
    c = (255, 50, 40)
    r = 6 + f * 2
    d.ellipse([15.5 - r, 15.5 - r, 15.5 + r, 15.5 + r], outline=A(255 - f * 55, c), width=1)
    d.ellipse([13, 13, 18, 18], fill=A(255, c))
    fr.append(im)
add("beacon", fr, 2)

im, d = new()
for p in [(6, 7), (21, 13), (12, 25)]: d.point(p, fill=A(200))
add("dust", [im])

# ---------------------------------------------------------------- HUD
def btn(glyph=None, alert=False):
    im, d = new()
    d.rectangle([0, 0, 31, 31], fill=(4, 12, 20, 215))
    d.line([(0, 0), (31, 0)], fill=A(255)); d.line([(0, 31), (31, 31)], fill=A(255))
    d.line([(0, 0), (0, 31)], fill=A(255)); d.line([(31, 0), (31, 31)], fill=A(255))
    for p in [(0, 0), (31, 0), (0, 31), (31, 31)]:
        d.rectangle([p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2], fill=(0, 0, 0, 0))
    if glyph:
        glyph(d)
    return im
def b_ping(d):
    for r in (4, 8, 12): d.arc([16 - r, 20 - r, 16 + r, 20 + r], 200, 340, fill=A(255))
    d.point((16, 20), fill=A(255))
def b_proxy(d):
    d.ellipse([12, 12, 20, 20], outline=A(255), width=2)
    for r in (7, 11): d.arc([16 - r, 16 - r, 16 + r, 16 + r], 300, 60, fill=A(200)); d.arc([16 - r, 16 - r, 16 + r, 16 + r], 120, 240, fill=A(200))
    d.point((16, 16), fill=A(255))
def b_stop(d):
    d.rectangle([9, 9, 22, 22], fill=A(255))
def b_empty(d):
    for k in range(7, 25, 4):
        d.point((k, 7), fill=A(120)); d.point((k, 24), fill=A(120)); d.point((7, k), fill=A(120)); d.point((24, k), fill=A(120))
def b_exit(d):
    d.line([(11, 6), (24, 6), (24, 26), (11, 26)], fill=A(255), width=2)
    d.line([(5, 16), (18, 16)], fill=A(255), width=2); d.polygon([(18, 11), (23, 16), (18, 21)], fill=A(255))
def b_emerg(d):
    d.polygon([(16, 5), (28, 26), (4, 26)], outline=A(255), width=2)
    d.line([(16, 12), (16, 19)], fill=A(255), width=2); d.point((16, 23), fill=A(255))
def b_script(d):
    d.rectangle([9, 7, 23, 25], outline=A(255), width=1)
    for y in (11, 15, 19): d.line([(12, y), (20, y)], fill=A(200))
add("btn_frame", [btn()])
add("btn_ping", [btn(b_ping)]); add("btn_proxy", [btn(b_proxy)]); add("btn_stop", [btn(b_stop)]); add("btn_empty", [btn(b_empty)])
add("btn_exit", [btn(b_exit)]); add("btn_emerg", [btn(b_emerg)]); add("btn_script", [btn(b_script)])


# ---------------------------------------------------------------- предметы
im, d = new()
d.rectangle([9, 8, 22, 24], outline=A(255), width=1)
for y in (11, 15, 19): d.line([(12, y), (19, y)], fill=A(190))
for x in (11, 14, 17, 20): d.line([(x, 24), (x, 28)], fill=A(255))
d.point((20, 10), fill=A(255))
add("chip", [im])
for nm, mark in (("chip_ping", "ping"), ("chip_proxy", "proxy")):
    im2, d2 = new()
    d2.rectangle([9, 8, 22, 24], outline=A(255), width=1)
    for x in (11, 14, 17, 20): d2.line([(x, 24), (x, 28)], fill=A(255))
    if mark == "ping":
        for r in (3, 6, 9): d2.arc([15.5 - r, 18 - r, 15.5 + r, 18 + r], 200, 340, fill=A(255))
    else:
        d2.ellipse([13, 12, 18, 17], outline=A(255)); d2.line([(15.5, 9), (15.5, 11)], fill=A(255)); d2.line([(15.5, 18), (15.5, 21)], fill=A(255))
        d2.line([(11, 14.5), (13, 14.5)], fill=A(255)); d2.line([(18, 14.5), (20, 14.5)], fill=A(255))
    add(nm, [im2])

im, d = new()
d.arc([5, 5, 27, 27], 20, 300, fill=A(220), width=2)
d.arc([9, 9, 23, 23], 40, 280, fill=A(140), width=1)
d.rectangle([22, 20, 28, 24], fill=A(255)); d.line([(28, 22), (31, 22)], fill=A(255), width=1)
add("datajack", [im])

# ---------------------------------------------------------------- сборка DMI
total = sum(len(fr) for _, fr, _ in states)
rows = (total + COLS - 1) // COLS
sheet = Image.new("RGBA", (COLS * S, rows * S), (0, 0, 0, 0))
meta = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % S, "\theight = %d" % S]
i = 0
for name, fr, delay in states:
    meta.append('state = "%s"' % name)
    meta.append("\tdirs = 1")
    meta.append("\tframes = %d" % len(fr))
    if len(fr) > 1:
        meta.append("\tdelay = " + ",".join([str(delay)] * len(fr)))
    for im in fr:
        sheet.paste(im, ((i % COLS) * S, (i // COLS) * S))
        i += 1
meta.append("# END DMI")
info = PngImagePlugin.PngInfo()
info.add_text("Description", "\n".join(meta) + "\n", zip=True)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons", "cyberweb.dmi")
sheet.save(out, "PNG", pnginfo=info)
# превью (не входит в мод)
prev = Image.new("RGBA", (sheet.width * 3, sheet.height * 3), (6, 10, 18, 255))
prev.alpha_composite(sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST))
prev.save(os.path.join(os.path.dirname(out), "_preview.png"))
print("states:", len(states), "frames:", total, "->", out)
