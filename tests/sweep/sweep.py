"""Missing-API sweep: every call of an addon's code checked against what WoW Forever's client provides.

usage: python -I sweep.py <fullenv dir> <forever_tree dir> <out json> <name>=<addon dir> ...
Reports, per addon (its own code, its libraries aside):
  cns:     C_Namespace.Function used, not in the client (API documentation, its own Lua) nor made by the addon
  global:  a global function called, defined nowhere (client, Lua, the addon's own files)
  mixin:   SomeMixin.Method / SomeMixin:Method, the mixin or its method not in the client's Lua
  method:  obj:Method(...), a method name no widget, client table or addon file has
"""
import json
import os
import re
import sys

import lupa

FULLENV, TREE, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
ADDONS = dict(a.split("=", 1) for a in sys.argv[4:])

ID = r"[A-Za-z_][A-Za-z0-9_]*"


def strip_lua(src):
    """the code with its comments and strings blanked (same length, lines kept)"""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                end = src.find("]" + m.group(1) + "]", i + len(m.group(0)))
                end = n if end < 0 else end + len(m.group(1)) + 2
            else:
                end = src.find("\n", i)
                end = n if end < 0 else end
            out.append(re.sub(r"[^\n]", " ", src[i:end]))
            i = end
            continue
        m = re.match(r"\[(=*)\[", src[i:]) if c == "[" else None
        if m:
            end = src.find("]" + m.group(1) + "]", i + len(m.group(0)))
            end = n if end < 0 else end + len(m.group(1)) + 2
            out.append('""' + re.sub(r"[^\n]", " ", src[i + 2:end]))
            i = end
            continue
        if c in "\"'":
            j = i + 1
            while j < n and src[j] != c and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            out.append(c + " " * (j - i - 1) + (c if j < n else ""))
            i = j + 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def lua_files(root, skip_libs=False):
    for dp, dn, fn in os.walk(root):
        dn[:] = [d for d in dn if not d.startswith(".")]
        for f in fn:
            if f.endswith(".lua"):
                p = os.path.join(dp, f)
                lib = re.search(r"(^|/)(Libs?|libs?|Ace[^/]*|LibStub|CallbackHandler[^/]*)(/|$)", os.path.relpath(p, root)) is not None
                if skip_libs and lib:
                    continue
                yield p, lib


def defs_of(code):
    """what a file defines: globals, methods per table, method names, C_ functions, locals"""
    g, meth, mnames, locs = set(), {}, set(), set()
    for m in re.finditer(r"(?m)^\s*function\s+(" + ID + r")\s*\(", code):
        g.add(m.group(1))
    for m in re.finditer(r"function\s+(" + ID + r")((?:\." + ID + r")*)[.:](" + ID + r")\s*\(", code):
        t = m.group(1) + m.group(2)
        meth.setdefault(t, set()).add(m.group(3))
        mnames.add(m.group(3))
    for m in re.finditer(r"(" + ID + r")((?:\." + ID + r")*)\.(" + ID + r")\s*=(?!=)", code):
        t = m.group(1) + m.group(2)
        meth.setdefault(t, set()).add(m.group(3))
        mnames.add(m.group(3))
    for m in re.finditer(r"(?:[{,;]|^)\s*(" + ID + r")\s*=(?!=)", code, re.M):
        mnames.add(m.group(1))  # (a table constructor's field, or a global)
    for m in re.finditer(r"\[\s*[\"'](" + ID + r")[\"']\s*\]\s*=", code):
        mnames.add(m.group(1))
    for m in re.finditer(r"(?m)^(" + ID + r")\s*(?:,\s*" + ID + r"\s*)*=(?!=)", code):
        g.add(m.group(1))
    for m in re.finditer(r"_G\s*(?:\.\s*(" + ID + r")|\[\s*[\"'](" + ID + r")[\"']\s*\])\s*=(?!=)", code):
        g.add(m.group(1) or m.group(2))
    for m in re.finditer(r"\blocal\s+function\s+(" + ID + r")", code):
        locs.add(m.group(1))
    for m in re.finditer(r"\blocal\s+((?:" + ID + r"\s*,\s*)*" + ID + r")", code):
        for v in m.group(1).split(","):
            locs.add(v.strip())
    for m in re.finditer(r"\bfunction\b[^(]*\(([^)]*)\)", code):
        for v in m.group(1).split(","):
            v = v.strip()
            if re.fullmatch(ID, v):
                locs.add(v)
    for m in re.finditer(r"\bfor\s+([^=]+?)\s+in\b", code):
        for v in m.group(1).split(","):
            locs.add(v.strip())
    for m in re.finditer(r"\bfor\s+(" + ID + r")\s*=", code):
        locs.add(m.group(1))
    return g, meth, mnames, locs


# ---------------------------------------------------------------------------- the client
L = lupa.LuaRuntime(unpack_returned_tuples=True)
dofile = L.eval("dofile")
D = dofile(FULLENV + "/apidoc.lua")
F = dofile(FULLENV + "/framexml_index.lua")

ns_funcs, cglobal = {}, set()
for s in D.systems.values():
    names = set(s.functions.keys()) if s.functions else set()
    if s.ns:
        ns_funcs.setdefault(s.ns, set()).update(names)
    else:
        cglobal |= names
widget_methods = set()
for api in D.scriptObjects.values():
    widget_methods |= set(api.keys())
for k in F.cfuncs.keys():
    if "." in k:
        a, b = k.split(".", 1)
        ns_funcs.setdefault(a, set()).add(b)
    else:
        cglobal.add(k)
client_globals = set(F.functions.keys()) | set(F.tables.keys()) | set(F.native.keys()) | cglobal \
    | set(F.frames.keys()) | set(F.fonts.keys()) | set(F.numbers.keys()) | set(F.strings.keys()) | set(F.exprs.keys())

game_meth, game_mnames = {}, set()
for p, _ in lua_files(TREE + "/Interface/AddOns"):
    try:
        code = strip_lua(open(p, encoding="utf-8", errors="replace").read())
    except OSError:
        continue
    g, meth, mnames, _ = defs_of(code)
    client_globals |= g
    for t, ms in meth.items():
        game_meth.setdefault(t, set()).update(ms)
        if t.startswith("C_"):
            ns_funcs.setdefault(t, set()).update(ms)
    game_mnames |= mnames

LUA = set("""assert collectgarbage dofile error gcinfo getfenv getmetatable ipairs load loadfile loadstring next pairs pcall
print rawequal rawget rawset rawlen select setfenv setmetatable tonumber tostring type unpack xpcall require module
string table math bit coroutine os debug _G _VERSION newproxy
strsplit strjoin strtrim strconcat strlenutf8 strcmputf8i strsplittable tinsert tremove wipe format gsub strfind strlower
strupper strlen strsub strmatch strrep strrev strbyte strchar gmatch abs ceil floor max min mod sqrt random fastrandom sin
cos tan asin acos atan atan2 deg rad exp log log10 frexp ldexp getn sort foreach foreachi tContains debugstack
debugprofilestop debuglocals securecall securecallfunction secureexecuterange issecure issecurevariable hooksecurefunc
forceinsecure scrub issecretvalue issecrettable canaccessvalue canaccesstable canaccesssecrets hasanysecretvalues
secretwrap dropsecretvalue mapvalues date time difftime""".split())


def report(name, root):
    own_g, own_meth, own_mn, all_code = set(), {}, set(), []
    for p, lib in lua_files(root):
        raw = open(p, encoding="utf-8", errors="replace").read()
        code = strip_lua(raw)
        g, meth, mnames, locs = defs_of(code)
        own_g |= g
        own_mn |= mnames
        for t, ms in meth.items():
            own_meth.setdefault(t, set()).update(ms)
        if not lib:
            all_code.append((os.path.relpath(p, root), raw, code, locs))
    known_m = widget_methods | game_mnames | own_mn
    hits = []
    for rel, raw, code, locs in all_code:
        lines = raw.split("\n")

        def at(pos):
            ln = code.count("\n", 0, pos) + 1
            return ln, lines[ln - 1].strip()[:160]
        # C_ namespaces
        for m in re.finditer(r"(?<![\w.:])(C_" + r"[A-Za-z0-9_]+)\s*\.\s*(" + ID + r")", code):
            ns, fn = m.group(1), m.group(2)
            if ns in locs:
                continue
            ok = fn in ns_funcs.get(ns, set()) or fn in own_meth.get(ns, set())
            if not ok:
                ln, txt = at(m.start())
                hits.append(("cns", rel, ln, ns + "." + fn, txt))
        # global calls
        for m in re.finditer(r"(?<![\w.:])(" + ID + r")\s*\(", code):
            nm = m.group(1)
            if nm in ("function", "if", "elseif", "while", "until", "return", "and", "or", "not", "in", "local", "then", "do", "end"):
                continue
            if nm in locs or nm in LUA or nm in client_globals or nm in own_g:
                continue
            pre = code[max(0, m.start() - 9):m.start()]
            if re.search(r"function\s*$", pre):
                continue
            ln, txt = at(m.start())
            hits.append(("global", rel, ln, nm, txt))
        # mixins
        for m in re.finditer(r"(?<![\w.:])(" + ID + r"Mixin)\s*([.:])\s*(" + ID + r")", code):
            mx, meth = m.group(1), m.group(3)
            if mx in locs or mx in own_meth or mx in own_g:
                continue
            if mx not in client_globals and mx not in game_meth:
                ln, txt = at(m.start())
                hits.append(("mixin", rel, ln, mx + " (no such mixin)", txt))
            elif meth not in game_meth.get(mx, set()) and meth not in game_mnames:
                ln, txt = at(m.start())
                hits.append(("mixin", rel, ln, mx + "." + meth, txt))
        # method names
        for m in re.finditer(r":\s*(" + ID + r")\s*[(\"'{]", code):
            meth = m.group(1)
            if meth in known_m:
                continue
            ln, txt = at(m.start())
            hits.append(("method", rel, ln, meth, txt))
    return hits


res = {}
for name, root in ADDONS.items():
    res[name] = report(name, root)
    kinds = {}
    for h in res[name]:
        kinds[h[0]] = kinds.get(h[0], 0) + 1
    print(name, len(res[name]), kinds)
json.dump(res, open(OUT, "w"), indent=0)
