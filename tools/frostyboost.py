"""Lit les tableaux BiS pré-raid de Frostyboost et écrit sources/frostyboost.json.
Usage : python3 tools/frostyboost.py page.html"""
import re, html, json, sys
SPEC = {'Fury Warrior': 'fury', 'Arms Warrior': 'arms', 'Protection Warrior': 'prot', 'Beast Mastery Hunter': 'bm', 'Marksmanship Hunter': 'mm', 'Survival Hunter': 'sv',
        'Assassination Rogue': 'assa', 'Combat Rogue': 'combat', 'Subtlety Rogue': 'sub', 'Elemental Shaman': 'elem', 'Enhancement Shaman': 'enh', 'Restoration Shaman': 'resto',
        'Balance Druid': 'bal', 'Feral Druid (Cat)': 'cat', 'Feral Druid (Bear)': 'bear', 'Restoration Druid': 'rdru',
        'Holy Paladin': 'hpal', 'Protection Paladin': 'ppal', 'Retribution Paladin': 'ret', 'Shockadin Paladin': 'shock',
        'Discipline Priest': 'disc', 'Holy Priest': 'hpri', 'Shadow Priest': 'spri',
        'Affliction Warlock': 'aff', 'Demonology Warlock': 'demo', 'Destruction Warlock': 'destro',
        'Arcane Mage': 'arc', 'Fire Mage': 'fire', 'Frost Mage': 'frost'}
t = open(sys.argv[1], encoding='utf-8').read()
upd = re.search(r'"dateModified"\s*:\s*"([^"]+)"', t)
parts = re.split(r'<h3[^>]*>(.*?)</h3>', t, flags=re.S)
out = {}
txt = lambda s: re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', s))).strip()
def ids(cell):
    res = []
    for m in re.finditer(r'data-wowhead="item=(\d+)[^"]*"[^>]*>(.*?)</a>\s*(\((?:A|H)\))?', cell, re.S):
        res.append({'i': int(m.group(1)), 'n': txt(m.group(2)), 'fac': (m.group(3) or '').strip('()')})
    return res
for k in range(1, len(parts), 2):
    name = txt(parts[k]); sp = SPEC.get(name)
    if not sp: continue
    body = parts[k + 1]; tb = re.search(r'<table>(.*?)</table>', body, re.S)
    if not tb: continue
    rows = []
    for tr in re.findall(r'<tr>(.*?)</tr>', tb.group(1), re.S):
        tds = re.findall(r'<td>(.*?)</td>', tr, re.S)
        if len(tds) < 4: continue
        rows.append({'slot': txt(tds[0]), 'bis': ids(tds[1]), 'alt': ids(tds[2]), 'src': txt(tds[3])})
    out[sp] = rows
json.dump({'source': 'https://frostyboost.com/blog/guides/wow-forever-bis-list', 'updated': upd.group(1) if upd else '', 'specs': out}, open(sys.argv[2] if len(sys.argv) > 2 else 'sources/frostyboost.json', 'w'), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in out.items()}, upd.group(1) if upd else 'no date')
