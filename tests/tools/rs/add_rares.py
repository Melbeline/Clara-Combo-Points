# Adds to Clara's Rares.lua the rares of a RareScanner NPC dump (dump_safe.py's JSON) it does not list yet, with their
# French and German names from QuestieDB (qdb_npcs.json) where it has them, nil where a name is as in English.
# Usage: python -I add_rares.py <Rares.lua> <qdb_npcs.json> <new npcs.json>
import json, re, sys
rares_path = sys.argv[1]
q = json.load(open(sys.argv[2]))
new = json.load(open(sys.argv[3]))
src = open(rares_path, encoding='utf-8').read()
have = set(int(x) for x in re.findall(r'^\s*\[(\d+)\]\s*=', src, re.M))
def lua(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
lines = {}
for d in new:
    i = d['id']
    if i in have: continue
    name = re.sub(r'\s*<.*>$', '', d['name']).strip()
    e = q.get(str(i)) or {}
    fr, de = e.get('fr'), e.get('de')
    if fr == name: fr = None
    if de == name: de = None
    parts = [lua(name)]
    if fr or de: parts.append(lua(fr) if fr else 'nil')
    if de: parts.append(lua(de))
    lines[i] = '  [%d] = { %s },' % (i, ', '.join(parts))
start = src.index('ns.RARES = {\n') + len('ns.RARES = {\n')
end = src.index('\n}', start)
body = src[start:end].split('\n')
entries = {}
for l in body:
    m = re.match(r'\s*\[(\d+)\]', l)
    entries[int(m.group(1))] = l
entries.update(lines)
out = src[:start] + '\n'.join(entries[k] for k in sorted(entries)) + src[end:]
open(rares_path, 'w', encoding='utf-8').write(out)
print(len(lines), 'added;', len(entries), 'in all')
for k in sorted(lines): print(lines[k])
