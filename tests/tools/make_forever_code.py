"""Write forever_code.lua: the Lua files of the WoW Forever client's own addons that the mock runs as they are (their
code works on the client's API alone, as the mock gives it: Blizzard_ObjectAPI's Item, Spell, ItemLocation...), in the
order its TOC loads them for WoW Forever (game type "camelot" and "mainline", the game, English texts: the same rules
as make_forever_frames.py).
Usage: make_forever_code.py <Interface/AddOns> <forever_code.lua>"""
import os
import re
import sys

root, dst = sys.argv[1], sys.argv[2]
# (the client's addons whose code the mock runs: all their Lua files, or only those named; "fill": the mock runs them
# for what it does not write out itself, its own functions and tables kept, the ones of theirs it lacks added)
ADDONS = [
    ("Blizzard_SharedXMLBase", ["TableUtil.lua", "EnumUtil.lua", "LocaleUtil.lua", "FunctionUtil.lua", "MathUtil.lua",
                                "Mixin.lua", "Flags.lua", "Rectangle.lua", "FrameUtil.lua"], "fill"),
    ("Blizzard_SharedXML", ["Shared/Scroll/ScrollUtil.lua"], "fill"),
    ("Blizzard_ObjectAPI", None, "run"),
]
GAME_TYPES = {"camelot", "mainline"}
COND = re.compile(r"\[(AllowLoadGameType|ExcludeLoadGameType|AllowLoadTextLocale|AllowLoadEnvironment|AllowLoad|"
                  r"LoadIntoEnvironment|Bootstrap)\b\s*:?\s*([^\]]*)\]", re.I)


def words(v):
    return {w.lower() for w in re.split(r"[\s,]+", v.strip()) if w}


def allowed(conds):
    for key, val in conds:
        key, w = key.lower(), words(val)
        if key == "allowloadgametype" and not (w & GAME_TYPES):
            return False
        if key == "excludeloadgametype" and (w & GAME_TYPES):
            return False
        if key == "allowload" and not (w & {"game", "both"}):
            return False
        if key == "allowloadtextlocale" and "enus" not in w:
            return False
    return True


out = ["-- The Lua files of the WoW Forever client's own addons that the mock runs as they are, in the order the client",
       "-- loads them: { its path, its code, \"run\" or \"fill\" }. Made by make_forever_code.py (forever_tree/Interface/AddOns).",
       "return {"]
n = 0
for addon, only, mode in ADDONS:
    toc = os.path.join(root, addon, addon + ".toc")
    for line in open(toc, encoding="utf-8", errors="replace"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        conds = COND.findall(line)
        if conds and not allowed(conds):
            continue
        rel = COND.sub("", line).strip().replace("[Family]", "Mainline").replace("[Game]", "Camelot").replace("\\", "/")
        if not rel.lower().endswith(".lua"):
            continue
        if only is not None and rel not in only:
            continue
        full = os.path.join(root, addon, rel)
        if not os.path.exists(full):
            continue
        src = open(full, encoding="utf-8", errors="replace").read()
        eq = "=="
        while ("]" + eq + "]") in src:
            eq += "="
        out.append('{ "Interface/AddOns/%s/%s", [%s[%s]%s], "%s" },' % (addon, rel, eq, src, eq, mode))
        n += 1
out.append("}")
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(n, "files")
