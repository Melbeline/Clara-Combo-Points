"""Run the Lua mock tests with Lua 5.1 (lupa). Usage: run.py <tools_dir> <addon_dir> [script]"""
import sys
from lupa import lua51

tools, addon = sys.argv[1], sys.argv[2]
script = sys.argv[3] if len(sys.argv) > 3 else "test.lua"
L = lua51.LuaRuntime(unpack_returned_tuples=True)
import os as _os
from PIL import ImageFont as _IF
_FONT_CACHE = {}
def measure(path, size, text):
    path = str(path); size = max(1, int(round(float(size))))
    if path.startswith("Interface\\AddOns\\ClaraComboPoints\\"):
        file = _os.path.join(addon, path.split("ClaraComboPoints\\", 1)[1].replace("\\", "/")); squeeze = 1.0
    else:
        file = "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
        squeeze = 0.82 if path.upper().endswith("ARIALN.TTF") else 1.0
        if path.startswith("OBJ:GameFont"):
            squeeze = 1.15  # the game's font objects use Friz Quadrata, wider than this one
    key = (file, size)
    if key not in _FONT_CACHE:
        _FONT_CACHE[key] = _IF.truetype(file, size)
    return _FONT_CACHE[key].getlength(str(text)) * squeeze
import xml.etree.ElementTree as _ET
def _xconv(e):
    t = L.table_from({"tag": e.tag.split("}", 1)[-1], "text": e.text or ""})
    t["attr"] = L.table_from({k.split("}", 1)[-1]: v for k, v in e.attrib.items()})
    for i, c in enumerate(e, 1):
        t[i] = _xconv(c)
    return t
def xmltree(path):
    """an XML file of the addon as the game reads it (None: no such file)"""
    if not _os.path.isfile(str(path)):
        return None
    return _xconv(_ET.parse(str(path)).getroot())
g = L.globals()
g.XMLTREE = xmltree
g.MEASURE = measure
g.ADDON_DIR = addon
g.TOOLS_DIR = tools
L.execute(open(f"{tools}/wowmock.lua").read())
res = L.execute(open(f"{tools}/{script}").read())
# the errors the game's error handler got (as BugSack shows them in game): one line each, so runerr.sh sees them
_seen = {}
for _e in (g.MOCK.luaErrors or {}).values():
    _seen[str(_e)] = _seen.get(str(_e), 0) + 1
for _e, _n in _seen.items():
    print("ERR error handler%s: %s" % (" (x%d)" % _n if _n > 1 else "", _e.splitlines()[0][:300]))
    _st = g.MOCK.luaErrorStacks and g.MOCK.luaErrorStacks[_e]
    if _st:
        print("  at " + str(_st)[:400])
# the actions the game blocked (ADDON_ACTION_BLOCKED: a protected call in a fight, a reload without a click or a key) or
# forbids (ADDON_ACTION_FORBIDDEN: a macro run within a macro): BugSack shows each in game, so one line each here
for _kind, _list in (("blocked", g.MOCK.blockedAll), ("forbidden", g.MOCK.forbidden), ("not the game's", g.MOCK.oddEvents)):
    _seen = {}
    for _e in (_list or {}).values():
        _seen[str(_e)] = _seen.get(str(_e), 0) + 1
    for _e, _n in _seen.items():
        print("ERR %s%s: %s" % (_kind, " (x%d)" % _n if _n > 1 else "", _e[:300]))
# the client's own functions this mock only stands in for (they did nothing): one line, so a test leaning on one shows
_nat = g.MOCK.nativeCalls
if _nat is not None:
    _names = sorted(str(k) for k in _nat.keys())
    if _names:
        print("NATIVE stubs called: " + ", ".join("%s x%d" % (n, _nat[n]) for n in _names))
# the game's global strings this mock gave as their own name, not knowing their text (forever_globalstrings.lua):
# a text Clara formats or compares shows wrong, so a test leaning on one shows it
_ns = g.MOCK.namedStrings
if _ns is not None:
    _names = sorted(str(k) for k in _ns.keys())
    if _names:
        print("STRING names given as their text: " + ", ".join("%s (%s)" % (n, _ns[n]) for n in _names))
# the colors of the client's database read (C_UIColor.GetColors: values not in its files), white here: a test leaning
# on one's value shows it
_dc = g.MOCK.dbColorsRead
if _dc is not None:
    _names = sorted(str(k) for k in _dc.keys())
    if _names:
        print("DBCOLOR read, white here (its value in the client's database): " + ", ".join("%s (%s)" % (n, _dc[n]) for n in _names))
sys.exit(0 if not res else 1)
