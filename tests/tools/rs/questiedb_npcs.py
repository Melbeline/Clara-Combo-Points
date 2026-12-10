# Reads QuestieDB (Forever) NPC rows from its TOC metadata store: base64 + CBOR (+ zlib for the ID list and
# the translation blocks). Data only: nothing of the addon is run. Writes every NPC's name, rank, levels,
# zone and spawn zones, with the French and German names.
import base64, zlib, struct, json, sys
toc, out = sys.argv[1], sys.argv[2]
meta = {}
with open(toc, encoding="utf-8") as f:
    for line in f:
        if line.startswith("## X-"):
            k, _, v = line[3:].rstrip("\n").partition(": ")
            meta[k] = v
def stored(key):
    v = meta.get(key)
    if v is None or not v.startswith("~"): return v
    n = int(v.strip("~"))
    return "".join(meta[f"{key}-{i}"] for i in range(1, n + 1))
def cbor(b):
    pos = 0
    def arg(ai):
        nonlocal pos
        if ai < 24: return ai
        size = {24: 1, 25: 2, 26: 4, 27: 8}[ai]
        v = int.from_bytes(b[pos:pos + size], "big"); pos += size; return v
    def item():
        nonlocal pos
        ib = b[pos]; pos += 1
        mt, ai = ib >> 5, ib & 31
        if mt == 0: return arg(ai)
        if mt == 1: return -1 - arg(ai)
        if mt in (2, 3):
            if ai == 31:
                parts = []
                while b[pos] != 0xff: parts.append(item())
                pos += 1
                return "".join(parts) if mt == 3 else b"".join(parts)
            n = arg(ai); s = b[pos:pos + n]; pos += n
            return s.decode("utf-8", "replace") if mt == 3 else s
        if mt == 4:
            if ai == 31:
                l = []
                while b[pos] != 0xff: l.append(item())
                pos += 1; return l
            return [item() for _ in range(arg(ai))]
        if mt == 5:
            d = {}
            if ai == 31:
                while b[pos] != 0xff:
                    k = item(); d[k] = item()
                pos += 1; return d
            for _ in range(arg(ai)):
                k = item(); d[k] = item()
            return d
        if mt == 6: arg(ai); return item()
        if mt == 7:
            if ai == 20: return False
            if ai == 21: return True
            if ai in (22, 23): return None
            if ai == 25:
                h = int.from_bytes(b[pos:pos + 2], "big"); pos += 2
                return struct.unpack(">e", h.to_bytes(2, "big"))[0]
            if ai == 26: v = struct.unpack(">f", b[pos:pos + 4])[0]; pos += 4; return v
            if ai == 27: v = struct.unpack(">d", b[pos:pos + 8])[0]; pos += 8; return v
            return arg(ai)
    return item()
ids = cbor(zlib.decompress(base64.b64decode(stored("X-Npc-IDS"))))
def block(locale):
    s = stored(f"X-l10n-{locale}-Npc")
    return cbor(zlib.decompress(base64.b64decode(s))) if s else None
names = {loc: block(loc) for loc in ("frFR", "deDE")}
def col(blk, pos):
    if blk is None: return None
    c = blk[0] if isinstance(blk, list) else blk.get(1)
    if isinstance(c, list): return c[pos] if pos < len(c) else None
    if isinstance(c, dict): return c.get(pos + 1)
    return None
res = {}
for pos, npc in enumerate(ids):
    s = stored(f"X-Npc-{npc}-S")
    if not s: continue
    row = cbor(base64.b64decode(s))
    if isinstance(row, list): row = {i + 1: v for i, v in enumerate(row) if v is not None}
    sp = stored(f"X-Npc-{npc}-7")
    spv = cbor(base64.b64decode(sp)) if sp else {}
    zones = sorted(spv.keys()) if isinstance(spv, dict) else [i + 1 for i, v in enumerate(spv) if v]
    res[npc] = {"n": row.get(1), "r": row.get(6, 0), "l": [row.get(4), row.get(5)], "z": row.get(9), "sz": zones,
                "fr": col(names["frFR"], pos), "de": col(names["deDE"], pos), "sub": row.get(14)}
json.dump(res, open(out, "w"), ensure_ascii=False, default=lambda o: o.decode("utf-8", "replace") if isinstance(o, bytes) else str(o))
print(len(ids), "ids;", len(res), "rows;", sum(1 for v in res.values() if v["r"] in (2, 4)), "rare or rare elite")
print("types of l10n blocks:", {k: type(v).__name__ + (str(len(v)) if hasattr(v, '__len__') else '') for k, v in names.items()})
