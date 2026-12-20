#!/usr/bin/env python3
"""Статический аудит мода: баланс скобок, typepath'ы, внешние символы -> по исходникам билда."""
import re, sys, os, glob
SRC = sys.argv[1]            # корень распакованных исходников
MOD = sys.argv[2]            # корень мода
files = sorted(glob.glob(MOD + "/**/*.dm", recursive=True))

def strip(text):
    """убрать строки, комментарии (грубо, но корректно для этого кода)"""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            while i < n and text[i] != "\n": i += 1
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2); i = n if j < 0 else j + 2
        elif c == '"':
            i += 1
            depth = 0
            while i < n:
                if text[i] == "\\": i += 2; continue
                if text[i] == "[": depth += 1
                elif text[i] == "]": depth -= 1
                elif text[i] == '"' and depth <= 0: break
                i += 1
            i += 1; out.append('""')
        elif c == "'":
            j = text.find("'", i + 1); i = j + 1; out.append("''")
        else:
            out.append(c); i += 1
    return "".join(out)

# ---------------------------------------------------------------- 1. скобки/отступы
bad = 0
for f in files:
    t = strip(open(f, encoding="utf8").read())
    for a, b in ("()", "[]", "{}"):
        if t.count(a) != t.count(b):
            print("СКОБКИ", os.path.basename(f), a, t.count(a), b, t.count(b)); bad += 1
    for ln, line in enumerate(open(f, encoding="utf8").read().split("\n"), 1):
        if re.match(r"^ +\S", line) and not line.lstrip().startswith(("*", "/*")):
            print("ПРОБЕЛЬНЫЙ ОТСТУП", os.path.basename(f), ln); bad += 1; break

# ---------------------------------------------------------------- 2. индекс типов
def index_defs(paths):
    idx = set()
    for f in paths:
        try: txt = open(f, encoding="utf8", errors="ignore").read()
        except: continue
        for line in txt.split("\n"):
            if line.startswith("/") and not line.startswith(("//", "/*")):
                tok = re.split(r"[\s(=]", line.strip("\r"), 1)[0]
                parts = [p for p in tok.split("/") if p]
                for k in range(1, len(parts) + 1):
                    idx.add("/" + "/".join(parts[:k]))
    return idx
src_files = glob.glob(SRC + "/**/*.dm", recursive=True)
src_idx = index_defs(src_files)
mod_idx = index_defs(files)
known = src_idx | mod_idx | {"/proc", "/verb", "/list", "/datum", "/obj", "/mob", "/turf", "/area", "/atom", "/image", "/client", "/icon", "/matrix", "/world"}

used = {}
rx = re.compile(r"(?<![\w.\"'\]\)])(/(?:obj|turf|mob|area|datum|atom|singleton|decl)(?:/[a-z_0-9]+)+)")
for f in files:
    t = strip(open(f, encoding="utf8").read())
    for m in rx.finditer(t):
        p = m.group(1)
        p = re.split(r"/(?:proc|verb)\b", p)[0]
        used.setdefault(p, set()).add(os.path.basename(f))
missing = {p: f for p, f in used.items() if p not in known}
for p, f in sorted(missing.items()):
    print("НЕТ ТИПА", p, sorted(f)); bad += 1
print("typepath'ов проверено:", len(used), "| не найдено:", len(missing))

# ---------------------------------------------------------------- 3. внешние символы
alltext = "\n".join(open(f, encoding="utf8", errors="ignore").read() for f in src_files)
def has(pattern): return re.search(pattern, alltext) is not None
symbols = {
 "SetName proc": r"proc/SetName\(", "sparks()": r"/proc/sparks\(", "GetConnectedZlevels": r"proc/GetConnectedZlevels",
 "GetAbove": r"proc/GetAbove\(", "reverse_direction": r"reverse_direction\(", "dir2text": r"proc/dir2text\(",
 "QDEL_NULL_LIST": r"define QDEL_NULL_LIST\(", "QDEL_NULL": r"define QDEL_NULL\(", "QDEL_IN": r"define QDEL_IN\(",
 "CHECK_TICK": r"define CHECK_TICK", "get_machinery_of_type": r"proc/get_machinery_of_type", "inoperable": r"proc/inoperable\(",
 "canAIControl": r"proc/canAIControl", "AddRenderer": r"proc/AddRenderer\(", "RemoveRenderer": r"proc/RemoveRenderer\(",
 "set_sight": r"proc/set_sight\(", "adjustBrainLoss": r"proc/adjustBrainLoss\(",
 "ITEM_SIZE_TINY": r"define ITEM_SIZE_TINY", "ITEM_SIZE_SMALL": r"define ITEM_SIZE_SMALL", "HUD_ITEM_LAYER": r"define\s+HUD_ITEM_LAYER",
 "HUD_ABOVE_ITEM_LAYER": r"define\s+HUD_ABOVE_ITEM_LAYER", "HUD_PLANE": r"define\s+HUD_PLANE", "INCAPACITATION_DEFAULT": r"define INCAPACITATION_DEFAULT",
 "INITIALIZE_HINT_QDEL": r"define INITIALIZE_HINT_QDEL", "MOUSE_OPACITY_UNCLICKABLE": r"define MOUSE_OPACITY_UNCLICKABLE",
 "STATUS_INTERACTIVE": r"define STATUS_INTERACTIVE", "STATUS_CLOSE": r"define STATUS_CLOSE",
 "PUB_FREQ": r"const/PUB_FREQ", "COMM_FREQ": r"const/COMM_FREQ", "SEC_FREQ": r"const/SEC_FREQ", "MED_FREQ": r"const/MED_FREQ",
 "ENG_FREQ": r"const/ENG_FREQ", "SCI_FREQ": r"const/SCI_FREQ", "SUP_FREQ": r"const/SUP_FREQ", "SRV_FREQ": r"const/SRV_FREQ", "EXP_FREQ": r"const/EXP_FREQ",
 "RENDER_GROUP_SCENE": r"define RENDER_GROUP_SCENE", "RENDERER_FLAG_OPTIONAL": r"define RENDERER_FLAG_OPTIONAL",
 "DAMAGE_BURN": r"define DAMAGE_BURN", "BP_IS_ROBOTIC": r"define BP_IS_ROBOTIC", "GLOB.cardinal": r"cardinal",
 "MOVEMENT_HANDLED": r"MOVEMENT_HANDLED", "SEE_INVISIBLE_OBSERVER": r"define SEE_INVISIBLE_OBSERVER",
 "INVISIBILITY_OBSERVER": r"define INVISIBILITY_OBSERVER", "GHOST_IMAGE_NONE": r"GHOST_IMAGE_NONE",
 "get_all_station_access": r"proc/get_all_station_access", "shared_tgui_interaction": r"proc/shared_tgui_interaction",
 "default_can_use_tgui_topic": r"proc/default_can_use_tgui_topic", "check_physical_distance": r"proc/check_physical_distance",
 "direct_machine_interface": r"proc/direct_machine_interface", "shared_nano_interaction": r"proc/shared_nano_interaction",
 "do_after": r"proc/do_after\(", "Callback": r"datum/callback", "PROC_REF": r"define PROC_REF", "put_in_hands": r"proc/put_in_hands",
 "is_broken": r"proc/is_broken", "take_internal_damage": r"proc/take_internal_damage", "apply_damage": r"proc/apply_damage",
 "SPAN_NOTICE": r"define SPAN_NOTICE", "SPAN_WARNING": r"define SPAN_WARNING", "SPAN_DANGER": r"define SPAN_DANGER",
 "GET_SINGLETON": r"define GET_SINGLETON\(", "GET_SINGLETON_SUBTYPE_LIST": r"define GET_SINGLETON_SUBTYPE_LIST",
 "ntnet_global": r"var/datum/ntnet/ntnet_global|ntnet_global =", "add_log_with_ids_check": r"proc/add_log_with_ids_check",
 "INITIALIZE_HINT": r"INITIALIZE_HINT_QDEL", "set_light": r"proc/set_light\(", "uppertext": r"uppertext", "FLY_LAYER": r"FLY_LAYER",
 "ismob get_dist": r"get_dist", "SECONDS": r"define SECONDS", "MINUTES": r"define MINUTES", "alert": r"alert\(",
}
for name, pat in symbols.items():
    if not has(pat) and name not in ("uppertext", "FLY_LAYER", "ismob get_dist", "alert", "GLOB.cardinal"):
        print("НЕТ СИМВОЛА", name, "::", pat); bad += 1
vars_ = [("reinf_material", r"var/(?:decl/material/|singleton/material/|/?material/)?reinf_material"), ("target_up", r"var/obj/structure/ladder/target_up"),
 ("target_down", r"var/obj/structure/ladder/target_down"), ("aidisabled", r"var/aidisabled"), ("locked (apc)", r"var/locked"), ("emagged", r"var/emagged"),
 ("broadcasting", r"var/broadcasting"), ("listening", r"var/listening"), ("canhear_range", r"var/canhear_range"), ("last_radio_sound", r"var/last_radio_sound"),
 ("ghost_image_flag", r"var/ghost_image_flag"), ("action_button_name", r"var/action_button_name"), ("augment_slots", r"var/augment_slots"),
 ("augment_flags", r"var/augment_flags"), ("item (active/item)", r"var/obj/item/item"), ("resting", r"var/resting"), ("movement_handlers", r"movement_handlers"),
 ("hud_used renderers", r"AddRenderer"), ("max_damage", r"var/max_damage")]
for name, pat in vars_:
    if not has(pat):
        print("НЕТ ПЕРЕМЕННОЙ", name, "::", pat); bad += 1
# ---------------------------------------------------------------- 4. состояния иконок
import zlib, struct
def dmi_states(path):
    d = open(path, "rb").read(); i = 8
    while i < len(d):
        l = struct.unpack(">I", d[i:i+4])[0]; t = d[i+4:i+8]; b = d[i+8:i+8+l]
        if t == b"zTXt":
            k, r = b.split(b"\0", 1); return set(re.findall(r'state = "([^"]+)"', zlib.decompress(r[1:]).decode()))
        i += 12 + l
    return set()
allstates = set()
for dmi in glob.glob(MOD + "/icons/*.dmi"):
    allstates |= dmi_states(dmi)
pref = ("node_", "btn_", "chip_", "line_", "elevator", "ice", "floor", "avatar", "entry", "mote", "glitch", "sigil", "pillar", "husk", "ping", "beacon", "dust", "void", "chip", "datajack", "border")
lits = set()
for f in files:
    for q in re.findall(r'"([a-z_0-9]+)"', strip(open(f, encoding="utf8").read()) if False else open(f, encoding="utf8").read()):
        if q.startswith(pref):
            lits.add(q)
lits |= {"line_%d" % m for m in range(1, 16)}
for q in sorted(lits):
    if q not in allstates:
        print("НЕТ СОСТОЯНИЯ В DMI", q); bad += 1
print("состояний иконок проверено:", len(lits), "| всего в DMI:", len(allstates))
# ---------------------------------------------------------------- 5. макросы и свои процедуры
defined = set()
for f in files + [MOD + "/_cyberdeck.dm"]:
    defined |= set(re.findall(r"#define\s+(CYBER_[A-Z0-9_]+)", open(f, encoding="utf8").read()))
for f in files:
    for m in set(re.findall(r"\b(CYBER_[A-Z0-9_]+)\b", strip(open(f, encoding="utf8").read()))):
        if m not in defined:
            print("НЕТ МАКРОСА", m, "в", os.path.basename(f)); bad += 1
alltxt = "\n".join(open(f, encoding="utf8").read() for f in files)
calls = set()
for f in files:
    calls |= set(re.findall(r"\b(?:user|C|src|web|owner|deck|S|N|P|B|D|hud_glitch)\.([a-z_]+)\(", strip(open(f, encoding="utf8").read())))
    calls |= set(re.findall(r"PROC_REF\(([a-z_]+)\)", open(f, encoding="utf8").read()))
for name in sorted(calls):
    if not re.search(r"/" + name + r"\(", alltxt) and not re.search(r"proc/" + name + r"\(", alltext):
        print("НЕТ ПРОЦЕДУРЫ", name); bad += 1
print("ПРОВЕРКА ЗАВЕРШЕНА, проблем:", bad)
