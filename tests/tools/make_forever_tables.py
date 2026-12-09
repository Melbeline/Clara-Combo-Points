"""Write forever_tables.lua: the source of each global table the WoW Forever client's own UI code makes at the top of a
file as it starts (BACKDROP_DIALOG_32_32 = { ... }, not the load-on-demand addons'), from its Interface/AddOns as the
client loads them for WoW Forever (the same addons and files as make_forever_frames.py: game type "camelot" and
"mainline", the game, English texts, the global environment). The mock builds such a table from its source the first
time it is read (its globals as the mock has them), in place of an empty table.
Usage: make_forever_tables.py <Interface/AddOns> <forever_index.lua> <forever_tables.lua>"""
import os
import re
import sys

root, index, dst = sys.argv[1], sys.argv[2], sys.argv[3]
GAME_TYPES = {"camelot", "mainline"}
COND = re.compile(r"\[(AllowLoadGameType|ExcludeLoadGameType|AllowLoadTextLocale|AllowLoadEnvironment|AllowLoad|"
                  r"LoadIntoEnvironment|Bootstrap)\b\s*:?\s*([^\]]*)\]", re.I)

# the tables the index knows (forever_index.lua's tables and colors)
idx = open(index, encoding="utf-8").read()
wanted = set()
for sec in ("colors", "tables"):
    i = idx.find("\n" + sec + " = {")
    j = idx.find("\n},", i)
    wanted |= set(re.findall(r'\["([^"]+)"\] = true', idx[i:j]))


def words(v):
    return {w.lower() for w in re.split(r"[\s,]+", v.strip()) if w}


def allowed(conds, secure_addon=False):
    env_global = False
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
        if key in ("allowloadenvironment", "loadintoenvironment") and "global" in w:
            env_global = True
    return env_global or not secure_addon


def read_toc(path):
    head, files = {}, []
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.strip()
        if not line or (line.startswith("#") and not line.startswith("##")):
            continue
        if line.startswith("##"):
            k, _, v = line[2:].partition(":")
            conds = COND.findall(v)
            if conds and not allowed(conds):
                continue
            head.setdefault(k.strip().lower(), COND.sub("", v).strip())
            continue
        conds = COND.findall(line)
        p = COND.sub("", line).strip().replace("[Family]", "Mainline").replace("[Game]", "Camelot").replace("\\", "/")
        files.append((p, conds))
    return head, files


def constructor(s, start):
    """The text of the Lua table constructor whose { is at s[start] (strings, long strings and comments skipped)."""
    depth, i, n = 0, start, len(s)
    while i < n:
        c = s[i]
        if c == "-" and s.startswith("--", i):
            m = re.match(r"--\[(=*)\[", s[i:])
            if m:
                end = s.find("]" + m.group(1) + "]", i)
                i = n if end < 0 else end + len(m.group(1)) + 2
            else:
                end = s.find("\n", i)
                i = n if end < 0 else end + 1
            continue
        if c == "[":
            m = re.match(r"\[(=*)\[", s[i:])
            if m:
                end = s.find("]" + m.group(1) + "]", i)
                i = n if end < 0 else end + len(m.group(1)) + 2
                continue
        if c in "\"'":
            j = i + 1
            while j < n and s[j] != c:
                j += 2 if s[j] == "\\" else 1
            i = j + 1
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return s[start:i + 1]
        i += 1
    return None


TOP = re.compile(r"^([A-Za-z_]\w*)\s*=\s*\{", re.M)
tables = {}  # name -> its constructor (the last file the client loads that sets it wins, as in the game)
# a capital global its code sets to a text at the top of a file (BNET_CLIENT_WOW = "WoW";): its text, as written
TEXT = re.compile(r'^([A-Z][A-Z0-9_]+)\s*=\s*"((?:[^"\\\n]|\\.)*)"\s*;?[ \t]*(?:--[^\n]*)?$', re.M)
texts = {}
INCLUDE = re.compile(r'<(Include|Script)\s+file\s*=\s*"([^"]+)"', re.I)


def lua_file(full):
    if not os.path.exists(full):
        return
    s = open(full, encoding="utf-8", errors="replace").read()
    local = set(re.findall(r"^local\s+(?:function\s+)?([A-Za-z_]\w*)", s, re.M))
    for m in TOP.finditer(s):
        name = m.group(1)
        # (the index's tables, and any other global table its code makes at the top of a file: Name = { ... })
        if name not in wanted and (not name[0].isupper() or name in local):
            continue
        src = constructor(s, m.end() - 1)
        if src and "]==]" not in src:
            # (its keys made of its values, as its code does next: Name = CopyValuesAsKeys(Name))
            if re.search(r"^%s\s*=\s*CopyValuesAsKeys\(\s*%s\s*\)" % (name, name), s[m.end():], re.M):
                src = "CopyValuesAsKeys(" + src + ")"
            tables[name] = src
    for m in TEXT.finditer(s):
        if m.group(1) not in local:
            texts[m.group(1)] = m.group(2)


def xml_file(full, seen):
    """The Lua files an XML file loads, in order (its <Script file> and the XML files it includes)."""
    full = os.path.normpath(full)
    if full in seen or not os.path.exists(full):
        return
    seen.add(full)
    s = open(full, encoding="utf-8", errors="replace").read()
    s = re.sub(r"<!--.*?-->", "", s, flags=re.S)
    d = os.path.dirname(full)
    for m in INCLUDE.finditer(s):
        f = os.path.join(d, m.group(2).replace("\\", "/"))
        if m.group(1).lower() == "include" or f.lower().endswith(".xml"):
            xml_file(f, seen)
        elif f.lower().endswith(".lua"):
            lua_file(f)


order = [l.strip().replace("\\", "/") for l in open(os.path.join(root, "..", "ui-toc-list.txt"), encoding="utf-8")]
for tocrel in order:
    toc = os.path.join(root, "..", "..", tocrel)
    if not os.path.exists(toc):
        continue
    head, files = read_toc(toc)
    if "allowloadgametype" in head and not (words(head["allowloadgametype"]) & GAME_TYPES):
        continue
    if "excludeloadgametype" in head and (words(head["excludeloadgametype"]) & GAME_TYPES):
        continue
    if "allowload" in head and not (words(head["allowload"]) & {"game", "both"}):
        continue
    if head.get("onlybetaandptr") == "1" or head.get("loadondemand") == "1":
        continue
    secure = "usesecureenvironment" in head
    d = os.path.dirname(toc)
    seen = set()
    for p, conds in files:
        if not allowed(conds, secure):
            continue
        full = os.path.join(d, p)
        if p.lower().endswith(".lua"):
            lua_file(full)
        elif p.lower().endswith(".xml"):
            xml_file(full, seen)

# the colors of the client's database (C_UIColor.GetColors: Color.lua makes each a global Color, and NAME_CODE its
# markup): a global its code reads (the index's names) that none of its Lua sets, used as a color (NAME:GetRGB(),
# NAME.r, a field named ...Color set to it) or with a NAME_CODE; their values are the database's, not in its files
i = idx.find("\nnames = [[")
names = set(idx[i + 11:idx.find("]]", i)].split()) if i >= 0 else set()
code = []
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith(".lua"):
            code.append(open(os.path.join(d, f), encoding="utf-8", errors="replace").read())
code = "\n".join(code)
assigned = set(re.findall(r"^\s*([A-Z][A-Z0-9_]+)\s*=", code, re.M))
as_color = set(m.group(1) for m in re.finditer(
    r"\b([A-Z][A-Z0-9_]+)(?::(?:GetRGBA?|GenerateHexColor\w*|WrapTextInColorCode|IsEqualTo|GetRGBAsBytes)\b|\.[rgb]\b)", code))
as_color |= set(re.findall(r"\b\w*[Cc]olor\w*\s*=\s*([A-Z][A-Z0-9_]+)\s*[,;\n}]", code))
as_color |= set(n[:-5] for n in re.findall(r"\b([A-Z][A-Z0-9_]+_CODE)\b", code))
dbcolors = sorted(n for n in names & as_color if n not in assigned and not n.endswith("_CODE"))

out = ["-- The global tables the WoW Forever client's UI code makes as it starts, as its code writes them (tables), the",
       "-- texts it sets its capital globals to (texts: BNET_CLIENT_WOW = \"WoW\"), and the colors of its database its code",
       "-- reads (dbcolors: each a Color, NAME_CODE its markup; their values are not in its files): made by",
       "-- make_forever_tables.py (forever_tree/Interface/AddOns). The mock builds a table from its source when it is read.",
       "return {", "tables = {"]
for name in sorted(tables):
    out.append('["%s"] = [==[%s]==],' % (name, tables[name]))
out.append("},")
out.append("texts = {")
for name in sorted(texts):
    out.append('["%s"] = "%s",' % (name, texts[name]))
out.append("},")
out.append("dbcolors = [[")
out += dbcolors
out.append("]],")
out.append("}")
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(tables), "of", len(wanted), "tables,", len(texts), "texts,", len(dbcolors), "database colors")
