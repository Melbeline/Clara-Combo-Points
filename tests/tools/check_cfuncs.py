"""Checks that every C_ function a test makes (C_X.Fn = function ...) is one WoW Forever has: in its API documentation
(Blizzard_APIDocumentationGenerated) or called by its own UI code. A test that makes one the game lacks hides a bug of
the addon's (the addon calls it, the test answers, the game never will). Prints each one found, then "ok" or "N found".
Usage: check_cfuncs.py <tools folder> <wow-ui-source/Interface/AddOns>"""
import re, os, sys, glob
tools, ui = sys.argv[1], sys.argv[2]
doc = os.path.join(ui, "Blizzard_APIDocumentationGenerated")
known = set()
for f in glob.glob(doc + "/*.lua"):
    s = open(f, encoding="utf-8", errors="ignore").read()
    m = re.search(r'Namespace\s*=\s*"(C_\w+)"', s)
    if not m:
        continue
    for fn in re.findall(r'Name\s*=\s*"(\w+)",\s*\n\s*Type\s*=\s*"Function"', s):
        known.add(m.group(1) + "." + fn)
for root, _, files in os.walk(ui):
    for f in files:
        if f.endswith(".lua"):
            text = open(os.path.join(root, f), encoding="utf-8", errors="ignore").read()
            for m in re.finditer(r'(C_\w+)[.:](\w+)\s*\(', text):
                known.add(m.group(1) + "." + m.group(2))
bad = {}
for t in sorted(glob.glob(os.path.join(tools, "test*.lua"))):
    text = open(t, encoding="utf-8", errors="ignore").read()
    for m in re.finditer(r'^\s*(C_\w+)\.(\w+)\s*=\s*function', text, re.M):
        k = m.group(1) + "." + m.group(2)
        if k not in known:
            bad.setdefault(k, set()).add(os.path.basename(t))
for k, v in sorted(bad.items()):
    print(k, " ".join(sorted(v)))
print("ok" if not bad else "%d found" % len(bad))
