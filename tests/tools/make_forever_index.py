"""Write forever_index.lua: the WoW Forever client's constants as its UI code holds them, for the mock's globals.
Usage: make_forever_index.py <framexml_index.lua> <forever_index.lua>
numbers: a constant's number; exprs: a constant its code works out from others; colors: the *_COLOR tables it
makes; tables: the other tables it makes; names: every other capital name its code knows (frames, functions, fonts,
the client's own: its global strings), one a line."""
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
s = open(src, encoding="utf-8").read()


def section(name):
    i = s.find("\n" + name + " = ")
    j = s.find("\n", i + 1)
    return s[i + len(name) + 4:j].rstrip(",")


CAPS = re.compile(r"^[A-Z_][A-Z0-9_]+$")
numbers = dict(re.findall(r'\["([^"]+)"\]=(-?[0-9.e+-]+)', section("numbers")))
exprs = dict(re.findall(r'\["([^"]+)"\]="((?:[^"\\]|\\.)*)"', section("exprs")))
tables = set(re.findall(r'\["([^"]+)"\]=true', section("tables")))
names = set()
for sec in ("native", "frames", "functions", "fonts", "strings"):
    names |= {n for n in re.findall(r'\["([^"]+)"\]=', section(sec)) if CAPS.match(n) and len(n) > 2}
build = re.search(r"_(\d+)\.lua$", src)
out = ["-- The WoW Forever client's constants%s, from its FrameXML index (fullenv): made by make_forever_index.py."
       % (" (build %s)" % build.group(1) if build else ""), "return {", "numbers = {"]
out += ['  ["%s"] = %s,' % (k, v) for k, v in sorted(numbers.items()) if CAPS.match(k)]
out += ["},", "exprs = {"]
out += ['  ["%s"] = "%s",' % (k, v) for k, v in sorted(exprs.items()) if CAPS.match(k)]
out += ["},", "colors = {"]
out += ['  ["%s"] = true,' % k for k in sorted(tables) if CAPS.match(k) and re.search(r"_COLORS?$", k)]
out += ["},", "tables = {"]
out += ['  ["%s"] = true,' % k for k in sorted(tables) if CAPS.match(k) and not re.search(r"_COLORS?$", k)]
out += ["},", "names = [[", *sorted(names - tables), "]],", "}"]
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(numbers), "numbers,", len(exprs), "exprs,", len(names), "names")
