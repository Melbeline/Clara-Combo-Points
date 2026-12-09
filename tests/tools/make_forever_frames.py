"""Write forever_frames.lua: every named frame, texture and font string the WoW Forever client's own UI makes as it
starts (not the load-on-demand addons', which come with their addon), from its Interface/AddOns as the client loads
them for WoW Forever: game type "camelot" (and "mainline", whose client it is), [Family] = Mainline, [Game] = Camelot,
the game (not the login screen), English texts, the global environment.
Each: name = { widget type, parent's global name or "", hidden (the XML's hidden="true", its own or its templates'), the type it is made of (an
intrinsic type of the client's: the built-in type under it), its templates (inherits), its parentKey (when its parent
is the named frame given) }.
Usage: make_forever_frames.py <Interface/AddOns> <forever_frames.lua>"""
import os
import re
import sys
import xml.etree.ElementTree as ET

root, dst = sys.argv[1], sys.argv[2]
GAME_TYPES = {"camelot", "mainline"}
WIDGETS = {"Frame", "Button", "CheckButton", "ScrollFrame", "EditBox", "StatusBar", "Slider", "Cooldown", "GameTooltip",
           "Model", "PlayerModel", "DressUpModel", "TabardModel", "CinematicModel", "ModelScene", "MessageFrame",
           "ScrollingMessageFrame", "SimpleHTML", "ColorSelect", "MovieFrame", "Minimap", "Browser", "OffScreenFrame",
           "EventFrame", "DropdownButton", "ArchaeologyDigSiteFrame", "QuestPOIFrame", "ScenarioPOIFrame",
           "UnitPositionFrame", "FogOfWarFrame", "ItemButton", "ContainedAlertFrame", "WorldFrame", "Checkout",
           "MapScene", "ScrollingMessageFrame", "Texture", "FontString", "MaskTexture", "Line"}
INTRINSIC = {}  # the client's own frame types made in its XML (intrinsic="true"): name -> the type it is made of
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith(".xml"):
            for m in re.finditer(r'<(\w+)\s+name="(\w+)"[^>]*\bintrinsic="true"', open(os.path.join(d, f), encoding="utf-8",
                                                                                     errors="replace").read()):
                INTRINSIC[m.group(2)] = m.group(1)


def base_type(tag):
    seen = set()
    while tag in INTRINSIC and tag not in seen:
        seen.add(tag)
        tag = INTRINSIC[tag]
    return tag


WIDGETS |= set(INTRINSIC)
COND = re.compile(r"\[(AllowLoadGameType|ExcludeLoadGameType|AllowLoadTextLocale|AllowLoadEnvironment|AllowLoad|"
                  r"LoadIntoEnvironment|Bootstrap)\b\s*:?\s*([^\]]*)\]", re.I)


def words(v):
    return {w.lower() for w in re.split(r"[\s,]+", v.strip()) if w}


def allowed(conds, secure_addon=False):
    """Whether a toc line (or header) with these [conditions] loads in WoW Forever's game UI."""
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
        boot = any(k.lower() == "bootstrap" for k, _ in conds)
        p = COND.sub("", line).strip().replace("[Family]", "Mainline").replace("[Game]", "Camelot").replace("\\", "/")
        files.append((p, conds, boot))
    return head, files


frames = {}  # name -> (type, parent, hidden)
array_n = {}  # (a parent's path, its parentArray) -> how many it holds so far
rel_names = {}  # (a template's child named "$parent...": its path -> its name, "$" for the frame made from it)
base_addons, lod_addons = [], []  # the client's addons it loads as it starts; those it loads on demand


def local(tag):
    return tag.split("}", 1)[1] if "}" in tag else tag


TEXTURE_TAGS = {"NormalTexture", "PushedTexture", "DisabledTexture", "HighlightTexture", "CheckedTexture",
                "DisabledCheckedTexture", "ThumbTexture", "BarTexture", "SwipeTexture", "EdgeTexture", "BlingTexture"}
FONT_TAGS = {"ButtonText"}
TEMPLATES = {}  # a virtual frame (or intrinsic type) of the files the client loads: name -> its element
xml_files = []  # the XML files the client loads, in order


def walk_xml(path, seen):
    """First pass: the files (Include followed) and their templates; the Lua files they run."""
    path = os.path.normpath(path)
    if path in seen or not os.path.exists(path):
        return
    seen.add(path)
    try:
        tree = ET.parse(path)
    except ET.ParseError:
        return
    xml_files.append(tree.getroot())
    base = os.path.dirname(path)
    for el in tree.getroot():
        tag = local(el.tag)
        if tag == "Include":
            walk_xml(os.path.join(base, el.attrib.get("file", "").replace("\\", "/")), seen)
        elif tag == "Script" and el.attrib.get("file"):
            lua(os.path.join(base, el.attrib["file"].replace("\\", "/")))
        elif tag in WIDGETS and el.attrib.get("name") and (el.attrib.get("virtual") == "true" or
                                                            el.attrib.get("intrinsic") == "true"):
            TEMPLATES[el.attrib["name"]] = el


def make_all():
    """Second pass: every concrete frame of those files, in order (a later one of a name over an earlier one)."""
    for xroot in xml_files:
        for el in xroot:
            tag = local(el.tag)
            if tag in WIDGETS and el.attrib.get("virtual") != "true" and el.attrib.get("intrinsic") != "true":
                widget(el, tag, "", el.attrib.get("parent", ""))


def children(el, me_name, me_global, depth, path):
    for ch in el:
        sub = local(ch.tag)
        if sub in ("Frames", "Layers", "Layer", "ScrollChild"):
            children(ch, me_name, me_global, depth, path)
        elif sub in WIDGETS or sub in TEXTURE_TAGS or sub in FONT_TAGS:
            widget(ch, sub, me_name, me_global, depth + 1, path)


FONT_PROPS = {"NormalFont": "normalFont", "HighlightFont": "highlightFont", "DisabledFont": "disabledFont"}


def props_of(el):
    """What a frame's (or a template's) XML sets on it but children and mixins: its KeyValues (key -> ("n", number) /
    ("s", string) / ("b", bool) / ("g", a global's name)) and its button fonts (normalFont... -> ("s", font object))."""
    props = {}
    for ch in el:
        sub = local(ch.tag)
        if sub == "KeyValues":
            for kv in ch:
                k, v, ty = kv.attrib.get("key"), kv.attrib.get("value", ""), kv.attrib.get("type", "string")
                if not k or not re.match(r"^[A-Za-z_]\w*$", k):
                    continue
                if ty == "number" and re.match(r"^-?[0-9.]+(e-?\d+)?$", v):
                    props[k] = ("n", v)
                elif ty == "boolean":
                    props[k] = ("b", "true" if v.lower() == "true" else "false")
                elif ty == "global" and re.match(r"^[A-Za-z_]\w*$", v):
                    props[k] = ("g", v)
                elif ty == "string":
                    props[k] = ("s", v)
        elif sub in FONT_PROPS and ch.attrib.get("style"):
            props[FONT_PROPS[sub]] = ("s", ch.attrib["style"])
    return props


def lua_props(props):
    out = []
    for k, (ty, v) in sorted(props.items()):
        if k.startswith("@"):  # (what its XML sets on the frame itself: its parentArray and place in it, its id)
            out.append('["%s"] = %s' % (k, ('{ "%s", %d }' % v) if ty == "a" else v))
        elif ty == "n" or ty == "b":
            out.append("%s = %s" % (k, v))
        elif ty == "g":
            out.append('%s = { g = "%s" }' % (k, v))
        else:
            out.append('%s = "%s"' % (k, v.replace("\\", "\\\\").replace('"', '\\"')))
    return "{ " + ", ".join(out) + " }" if out else "{}"


def mixins_of(el):
    return [x.strip() for k in ("mixin", "secureMixin") for x in el.attrib.get(k, "").split(",") if x.strip()]


def inherit(tag, inherits, me_name, me_global, depth, path, mixins, props=None):
    """A frame's templates' children (and its intrinsic type's), with its name for $parent, as the game makes them; their
    mixins added to mixins (a template's before the frame's own)."""
    if depth > 40:
        return
    names = ([tag] if tag in INTRINSIC else []) + [t.strip() for t in inherits.split(",") if t.strip()]
    for t in names:
        tel = TEMPLATES.get(t)
        if tel is None:
            continue
        inherit("", tel.attrib.get("inherits", ""), me_name, me_global, depth + 1, path, mixins, props)
        for mx in mixins_of(tel):
            if mx not in mixins:
                mixins.append(mx)
        if props is not None:
            props.update(props_of(tel))
        children(tel, me_name, me_global, depth + 1, path)


def hidden_of(el, depth=0):
    """Whether a frame starts hidden, as the game reads its XML: its own hidden="..." if it has one, else its templates'
    (in the order inherits names them, each one's own templates first: the last that says wins), else not said (None)."""
    own = el.attrib.get("hidden")
    if own is not None:
        return own == "true"
    hidden = None
    if depth < 40:
        for t in [t.strip() for t in el.attrib.get("inherits", "").split(",") if t.strip()]:
            tel = TEMPLATES.get(t)
            if tel is not None:
                h = hidden_of(tel, depth + 1)
                if h is not None:
                    hidden = h
    return hidden


def widget(el, tag, parent_name, parent_global, depth=0, parent_path=""):
    """A frame or region. $parent in its name: its nearest named ancestor's name (as the game reads it). Its path: its
    global name, else (a child its parent keys) its parent's path and its parentKey ("QuestMapFrame.DetailsFrame"), else
    none (not reachable by name or key: left out). Kept: { type, its parent's path (else its nearest named ancestor),
    hidden, built-in type, templates, parentKey (when its parent has a path) }."""
    a = el.attrib
    if a.get("virtual") == "true" or a.get("intrinsic") == "true" or depth > 40:
        return
    name = a.get("name", "")
    rel = ""  # (in a template: its name, "$" for its nearest named ancestor's, as a frame made from it names it)
    if name.lower().startswith("$parent"):
        if parent_name.startswith("$"):
            rel, name = parent_name + name[7:], ""
        else:
            name = (parent_name + name[7:]) if parent_name else ""
    # (a button's or a slider's own region, NormalTexture, ButtonText...: its tag kept as its type, a region as its
    # built-in type; one without a name or a key gets "#" and its tag as its key: the frame sets it, no field holds it)
    special = tag in TEXTURE_TAGS or tag in FONT_TAGS
    kind = "Texture" if tag in ("MaskTexture", "Line") else tag
    base = "Texture" if tag in TEXTURE_TAGS or kind == "Texture" else ("FontString" if tag in FONT_TAGS else base_type(kind))
    key = a.get("parentKey", "") if parent_path else ""
    if special and not key and not name and parent_path:
        key = "#" + tag
    # (one its parent holds in a list, parentArray: its place there, in the order the game makes them; one with neither
    # a name nor a parentKey gets "@", the list's name and its place as its key: no field holds it but the list's)
    arr = a.get("parentArray", "") if parent_path else ""
    place = 0
    if re.match(r"^[A-Za-z_]\w*$", arr):
        place = array_n[(parent_path, arr)] = array_n.get((parent_path, arr), 0) + 1
        if not key and not name:
            key = "@%s%d" % (arr, place)
    path = name or (parent_path + "." + key if key else "")
    me_name = name or rel or parent_name
    me_global = name or parent_global
    mixins = []
    props = {}
    if path and rel:
        rel_names[path] = rel
    if path:
        frames[path] = [kind, parent_path or parent_global, hidden_of(el) is True, base, a.get("inherits", ""), key,
                        mixins, props]
    if base not in ("Texture", "FontString"):
        inherit(tag, a.get("inherits", ""), me_name, me_global, depth, path, mixins, props)
        props.update(props_of(el))
        for mx in mixins_of(el):
            if mx not in mixins:
                mixins.append(mx)
    if place:
        props["@array"] = ("a", (arr, place))
    if re.match(r"^-?\d+$", a.get("id", "")):
        props["@id"] = ("n", a["id"])
    children(el, me_name, me_global, depth, path)


CF = re.compile(r'^(?:local\s+)?[\w.]*\s*=?\s*CreateFrame\(\s*"(\w+)"\s*,\s*"([A-Za-z_]\w*)"\s*(?:,\s*([A-Za-z_][\w.]*))?',
                re.M)


ALIAS = re.compile(r'^[ \t]*([A-Z]\w*(?:\.[A-Za-z_]\w*)*)\.([A-Za-z_]\w*)[ \t]*=[ \t]*([A-Z]\w*(?:\.[A-Za-z_]\w*)+)[ \t]*;?[ \t]*$',
                   re.M)
aliases = {}  # a frame's field its code sets to another of its frames: "QuestMapFrame.DetailsFrame" -> its path
METHOD = re.compile(r'^function\s+([A-Za-z_]\w*)[:.]([A-Za-z_]\w*)\s*\(', re.M)
FROM_MIXINS = re.compile(r'^([A-Za-z_]\w*)\s*=\s*CreateFromMixins\(([^)]*)\)', re.M)
GLOBAL_FN = re.compile(r'^(?:function\s+([A-Za-z_]\w*)\s*\(|([A-Za-z_]\w*)\s*=\s*function\s*\()', re.M)
functions = set()  # the global functions its code makes as it loads (at the top of a file)
called = set()  # the global names its code calls
mixin_methods, mixin_parents = {}, {}  # a table its code fills with functions: their names; its CreateFromMixins parts
EVENTS = re.compile(r'^([A-Za-z_]\w*):GenerateCallbackEvents\(\s*\{(.*?)\}', re.M | re.S)
mixin_events = {}  # a table its code gives callback events (GenerateCallbackEvents): their names (its .Event)
LOCALS = re.compile(r'^\s*local\s+(?:function\s+([A-Za-z_]\w*)|([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*))', re.M)


TOKEN = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|'
                   r'0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|[A-Za-z_]\w*|\.\.\.|==|~=|<=|>=|\.\.|\S', re.S)
OPENERS = {"function", "if", "do", "repeat"}  # (while/for open with their "do")
DIALOG = re.compile(r'^StaticPopupDialogs\[\s*"([A-Z0-9_]+)"\s*\]\s*=\s*\{', re.M)
dialogs = {}  # a dialog the game's code defines: its fields (a literal, a global's name, or a function)


def table_fields(s, start):
    """The top-level fields of the Lua table whose { is at s[start]: key -> ("n", number) / ("s", string) /
    ("b", bool) / ("g", a global's name) / ("f", a function) / ("x", any other expression)."""
    fields, depth, i = {}, 0, start
    toks = []
    for m in TOKEN.finditer(s, start):
        t = m.group(0)
        if t.startswith("--"):
            continue
        toks.append(t)
        if t in ("{", "(", "[") or t in OPENERS:
            depth += 1
        elif t in ("}", ")", "]") or t in ("end", "until"):
            depth -= 1
            if depth == 0:
                break
    # split the top level (depth 1) into "key = value" pieces
    depth, piece, pieces = 0, [], []
    for t in toks[1:-1]:
        if t in ("{", "(", "[") or t in OPENERS:
            depth += 1
        elif t in ("}", ")", "]") or t in ("end", "until"):
            depth -= 1
        if depth == 0 and t in (",", ";"):
            pieces.append(piece)
            piece = []
            continue
        piece.append(t)
    if piece:
        pieces.append(piece)
    for pc in pieces:
        if len(pc) >= 3 and re.match(r"^[A-Za-z_]\w*$", pc[0]) and pc[1] == "=":
            v = pc[2:]
            if v[0] == "function":
                fields[pc[0]] = ("f", "")
            elif len(v) == 1 and re.match(r"^-?[\d.]", v[0]):
                fields[pc[0]] = ("n", v[0])
            elif len(v) == 2 and v[0] == "-" and re.match(r"^[\d.]", v[1]):
                fields[pc[0]] = ("n", "-" + v[1])
            elif len(v) == 1 and v[0][0] in "\"'":
                fields[pc[0]] = ("s", v[0])
            elif len(v) == 1 and v[0] in ("true", "false"):
                fields[pc[0]] = ("b", v[0])
            elif len(v) == 1 and v[0] == "nil":
                continue
            elif len(v) == 1 and re.match(r"^[A-Za-z_]\w*$", v[0]):
                fields[pc[0]] = ("g", v[0])
            else:
                fields[pc[0]] = ("x", "")
    return fields


def lua(path):
    if not os.path.exists(path):
        return
    s = open(path, encoding="utf-8", errors="replace").read()
    for m in CF.finditer(s):  # a frame its code makes as it loads (at the top of the file: not in a function)
        kind, name, parent = m.group(1), m.group(2), m.group(3) or ""
        frames[name] = [kind, "" if parent == "nil" else parent, False, base_type(kind), "", "", [], {}]
    for m in DIALOG.finditer(s):
        dialogs[m.group(1)] = table_fields(s, m.end() - 1)
    for m in ALIAS.finditer(s):  # (kept below only when both ends are frames of its)
        aliases[m.group(1) + "." + m.group(2)] = (m.group(1), m.group(2), m.group(3))
    local = set()  # (a table the file keeps local is not the game's global)
    for m in LOCALS.finditer(s):
        local |= {m.group(1)} if m.group(1) else {x.strip() for x in m.group(2).split(",")}
    for m in METHOD.finditer(s):
        if m.group(1) in local:
            continue
        mixin_methods.setdefault(m.group(1), []).append(m.group(2)) if m.group(2) not in mixin_methods.get(
            m.group(1), []) else None
    for m in EVENTS.finditer(s):
        if m.group(1) not in local:
            mixin_events[m.group(1)] = re.findall(r'"([A-Za-z_]\w*)"', m.group(2))
    for m in GLOBAL_FN.finditer(s):
        if not m.group(0).lstrip().startswith("local"):
            functions.add(m.group(1) or m.group(2))
    for m in FROM_MIXINS.finditer(s):
        if m.group(1) in local:
            continue
        mixin_parents[m.group(1)] = [x.strip() for x in m.group(2).split(",") if re.match(r"^[A-Za-z_]\w*$", x.strip())]
    # (a name its code calls, Name(...), as a global: not a method, not one it keeps local, not its comments' or texts')
    prev = ""
    toks = [t.group(0) for t in TOKEN.finditer(s) if not t.group(0).startswith("--")]
    for i, t in enumerate(toks[:-1]):
        if toks[i + 1] == "(" and re.match(r"^[A-Z]\w*$", t) and prev not in (".", ":", "function") and t not in local:
            called.add(t)
        prev = t


# the client's addons, in its own list's order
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
    if head.get("onlybetaandptr") == "1":
        continue
    lod = head.get("loadondemand") == "1"
    secure = "usesecureenvironment" in head
    seen = set()
    d = os.path.dirname(toc)
    aname = os.path.splitext(os.path.basename(toc))[0]
    if lod:
        lod_addons.append((aname, files, secure, d))
    else:
        base_addons.append(aname)
    for p, conds, boot in files:
        if lod and not boot:
            continue
        if not allowed(conds, secure):
            continue
        full = os.path.join(d, p)
        if p.lower().endswith(".xml"):
            walk_xml(full, seen)
        elif p.lower().endswith(".lua"):
            lua(full)
make_all()

# its load-on-demand addons (their files but the bootstrap ones), each as the client loads it, after the others: what
# each brings (frames, templates, global tables, functions, dialogs) exists only once it is loaded
lod_owner = {"frames": {}, "templates": {}, "tables": {}, "functions": {}, "dialogs": {}}
for aname, files, secure, d in lod_addons:
    before = {"frames": set(frames), "templates": set(TEMPLATES),
              "tables": set(mixin_methods) | set(mixin_parents) | set(mixin_events),
              "functions": set(functions), "dialogs": set(dialogs)}
    xml_files[:] = []
    seen = set()
    for p, conds, boot in files:
        if boot or not allowed(conds, secure):
            continue
        full = os.path.join(d, p)
        if p.lower().endswith(".xml"):
            walk_xml(full, seen)
        elif p.lower().endswith(".lua"):
            lua(full)
    make_all()
    after = {"frames": set(frames), "templates": set(TEMPLATES),
             "tables": set(mixin_methods) | set(mixin_parents) | set(mixin_events),
             "functions": set(functions), "dialogs": set(dialogs)}
    for k in lod_owner:
        for n in after[k] - before[k]:
            lod_owner[k][n] = aname

def onloads_of(tel, depth=0):
    """The functions a template's OnLoad runs, as the game runs them (<OnLoad function="X"/>: its templates' first; its
    own OnLoad replaces theirs, or goes before them (inherit="prepend") or after them (inherit="append")). An OnLoad
    written as code in the XML is not a function's name: it is left out (it still replaces its templates')."""
    if depth > 40:
        return []
    res = []
    for t in [x.strip() for x in tel.attrib.get("inherits", "").split(",") if x.strip()]:
        sub = TEMPLATES.get(t)
        if sub is not None:
            res += [f for f in onloads_of(sub, depth + 1) if f not in res]
    for sc in tel:
        if local(sc.tag) != "Scripts":
            continue
        for ev in sc:
            if local(ev.tag) != "OnLoad":
                continue
            fn = ev.attrib.get("function")
            mine = [fn] if fn else []
            how = ev.attrib.get("inherit", "")
            if how == "prepend":
                res = mine + [f for f in res if f not in mine]
            elif how == "append":
                res = [f for f in res if f not in mine] + mine
            else:
                res = mine
    return res


# every template of the files the client loads (its virtual frames, its intrinsic types): what a frame made from it has,
# as the game makes it: its kind, its mixins (its templates', then its own), and its children that keys reach, their
# paths under it ("@.TitleContainer.TitleText"), each as a frame's row
# (a child its XML names "$parent...": its name past its nearest named ancestor's, "$" standing for that one's, the
# frame made from the template if no child between them has a name: "$ScrollBarScrollUpButton")
tpl_out = {}
real_frames = frames
for tname, tel in TEMPLATES.items():
    frames = {}
    rel_names.clear()
    array_n.clear()
    mx, props = [], {}
    inherit("", tname, "$", "", 0, "@", mx, props)
    rows = sorted(((p, r + [rel_names.get(p, "")]) for p, r in frames.items() if p.startswith("@.")),
                  key=lambda x: (x[0].count("."), x[0]))
    tpl_out[tname] = (local(tel.tag), [m for m in mx], rows, props, onloads_of(tel))
frames = real_frames

out = ["-- Every frame, texture and font string WoW Forever's own UI makes as it starts that a name or a parentKey reaches (its",
       "-- load-on-demand addons' come with them): path (its global name, else its parent's path and its parentKey) =",
       "-- { type, its parent's path, hidden, built-in type, templates, parentKey, mixins (its templates', then its own),",
       "-- what its XML sets on it (its templates', then its own: KeyValues, normalFont/highlightFont/disabledFont) }.",
       "-- A button's or a slider's own region keeps its tag as its type (NormalTexture, ButtonText...); one without a",
       "-- name or a parentKey has \"#\" and its tag as its parentKey (the frame sets it: no field holds it).",
       "-- dialogs: the StaticPopupDialogs its code defines: their fields (a literal; { g = a global's name };",
       "-- { f = true }: a function; { x = true }: another expression).",
       "-- functions: the global functions its code makes as it loads, one a line.",
       "-- natives: the client's own functions its code calls (none of its code makes them), one a line.",
       "-- mixins: a global table its code fills (a mixin, a util) = { the mixins it is made from (CreateFromMixins), its"
       " functions' names, its callback events (GenerateCallbackEvents: its .Event) }.",
       "-- Made by make_forever_frames.py; read by wowmock.lua.",
       "-- templates: a template of the game (a virtual frame, an intrinsic type) = { its kind, its mixins (its templates',"
       " then its own), { a child keys reach: { its path under the frame (\"TitleContainer.TitleText\"), type, hidden,"
       " templates, parentKey, mixins, what its XML sets } }, what its XML sets, the functions its OnLoad runs"
       " (<OnLoad function=...>: its templates', then its own, as the game runs them) }.",
       "-- fonttemplates: a font string template of the game = the font object it gives.",
       "-- addons: the client's addons it loads as it starts, one a line. lod: each one it loads on demand = what it brings",
       "-- (its frames' paths, its templates, global tables, functions and dialogs), there only once it is loaded.",
       "-- intrinsics: the client's own frame types (intrinsic=\"true\": ItemButton...) = the built-in type each is made of.",
       "-- aliases: a frame's field its code sets to another frame of its (\"QuestMapFrame.DetailsFrame\" ="
       " \"QuestMapFrame.QuestsFrame.DetailsFrame\"): { the frame's path, the field, the other frame's path }.",
       "return {", "frames = {"]
used = set()
for n in sorted(frames):
    k, p, h, b, inh, pk, mx, pr = frames[n]
    mx = [x for x in mx if x in mixin_methods or x in mixin_parents]
    used |= set(mx)
    out.append('  ["%s"] = { "%s", "%s", %s, "%s", "%s", "%s", "%s", %s },' % (n, k, p, "true" if h else "false", b, inh,
                                                                            pk, ",".join(mx), lua_props(pr)))
out.append("},")
todo = list(used)
while todo:
    x = todo.pop()
    for par in mixin_parents.get(x, []):
        if par not in used:
            used.add(par)
            todo.append(par)
out.append("dialogs = {")
for d in sorted(dialogs):
    parts = []
    for k, (kind, v) in sorted(dialogs[d].items()):
        if kind == "n":
            parts.append("%s = %s" % (k, v))
        elif kind == "s":
            parts.append("%s = %s" % (k, v))
        elif kind == "b":
            parts.append("%s = %s" % (k, v))
        elif kind == "g":
            parts.append('%s = { g = "%s" }' % (k, v))
        elif kind == "f":
            parts.append("%s = { f = true }" % k)
        else:
            parts.append("%s = { x = true }" % k)
    out.append('  ["%s"] = { %s },' % (d, ", ".join(parts)))
out.append("},")
out.append("functions = [[")
out += sorted(functions)
out.append("]],")
# the client's own functions its code calls (a name it calls that none of its code, XML or Lua, makes: the client's)
lod_made = set().union(*(set(lod_owner[k]) for k in lod_owner))
natives = sorted(called - functions - set(frames) - set(TEMPLATES) - set(mixin_methods) - set(mixin_parents)
                 - set(mixin_events) - lod_made)
out.append("natives = [[")
out += natives
out.append("]],")
out.append("mixins = {")
for x in sorted(used | set(mixin_methods) | set(mixin_parents) | set(mixin_events)):
    out.append('  ["%s"] = { "%s", "%s", "%s" },' % (x, ",".join(mixin_parents.get(x, [])),
                                                     " ".join(mixin_methods.get(x, [])), " ".join(mixin_events.get(x, []))))
out.append("},")
# its font string templates: the font object each gives (its font, else its templates', the first that has one)
def font_of(tname, depth=0):
    tel = TEMPLATES.get(tname)
    if tel is None or local(tel.tag) != "FontString" or depth > 20:
        return tname if tel is None else ""
    if tel.attrib.get("font"):
        return tel.attrib["font"]
    for t in [x.strip() for x in tel.attrib.get("inherits", "").split(",") if x.strip()]:
        f = font_of(t, depth + 1)
        if f:
            return f
    return ""


out.append("fonttemplates = {")
nft = 0
for tname in sorted(TEMPLATES):
    if local(TEMPLATES[tname].tag) == "FontString":
        f = font_of(tname)
        if f and re.match(r"^[A-Za-z_]\w*$", f):
            out.append('  ["%s"] = "%s",' % (tname, f))
            nft += 1
out.append("},")
out.append("templates = {")
for tname in sorted(tpl_out):
    kind, mx, rows, tprops, onl = tpl_out[tname]
    used |= set(mx)
    cells = []
    for p, (k, par, h, b, inh, pk, cmx, cpr, rel) in rows:
        cells.append('{ "%s", "%s", %s, "%s", "%s", "%s", %s%s }' % (p[2:], k, "true" if h else "false", inh, pk,
                                                                   ",".join(cmx), lua_props(cpr),
                                                                   (', "%s"' % rel) if rel else ""))
    out.append('  ["%s"] = { "%s", "%s", { %s }, %s, "%s" },' % (tname, kind, ",".join(mx), ", ".join(cells), lua_props(tprops),
                                                             ",".join(onl)))
out.append("},")
out.append("addons = [[")
out += base_addons
out.append("]],")
out.append("lod = {")
for aname, _, _, _ in lod_addons:
    out.append('  ["%s"] = {' % aname)
    for k in ("frames", "templates", "tables", "functions", "dialogs"):
        names = sorted(n for n, a in lod_owner[k].items() if a == aname)
        out.append('    %s = [[%s]],' % (k, " ".join(names)))
    out.append("  },")
out.append("},")
out.append("intrinsics = {")  # (the client's own frame types: CreateFrame makes them as it makes the built-in one under)
for n in sorted(INTRINSIC):
    out.append('  ["%s"] = "%s",' % (n, base_type(n)))
out.append("},")
out.append("aliases = {")
nal = 0
for a in sorted(aliases):
    owner, field, target = aliases[a]
    if owner in frames and target in frames and a not in frames:
        out.append('  ["%s"] = { "%s", "%s", "%s" },' % (a, owner, field, target))
        nal += 1
out.append("},")
out.append("}")
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
kinds = {}
for k, _, _, _, _, _, _, _ in frames.values():
    kinds[k] = kinds.get(k, 0) + 1
print(len(frames), "frames", nal, "aliases", len(dialogs), "dialogs", len(functions), "functions", len(used | set(mixin_methods) | set(mixin_parents) | set(mixin_events)), "tables", sorted(kinds.items(), key=lambda x: -x[1]))
