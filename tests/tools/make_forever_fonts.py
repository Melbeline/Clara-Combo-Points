"""Write forever_fonts.lua: every font object of the WoW Forever client, from the FrameXML index of its build.
Usage: make_forever_fonts.py <framexml_index.lua> <forever_fonts.lua>"""
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
s = open(src, encoding="utf-8").read()
i = s.find("\nfonts = ")
j = s.find("\n", i + 1)
names = sorted(set(re.findall(r'\["([A-Za-z0-9_]+)"\]=true', s[i:j])))
info = {}
for m in re.finditer(r'\["([A-Za-z0-9_]+)"\]=\{"(Font|FontFamily)","([^"]*)","([^"]*)"\}', s):
    info.setdefault(m.group(1), (m.group(2), m.group(3)))
build = re.search(r"_(\d+)\.lua$", src)
out = ["-- Every font object of the WoW Forever client%s, from its FrameXML index (the fonts list):"
       % (" (build %s)" % build.group(1) if build else ""),
       "-- name = { kind, inherits }. Made by make_forever_fonts.py; read by wowmock.lua.", "return {"]
for n in names:
    kind, inherits = info.get(n, ("Font", ""))
    out.append('  %s = { "%s", "%s" },' % (n, kind, inherits))
out.append("}")
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(names), "fonts")
