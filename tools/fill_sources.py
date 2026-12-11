"""Complète les sources inconnues (g = 'unk') du catalogue avec les pages d'objets d'outof.games :
butin (monstre, zone, chance), marchand, quête, coffre. Usage : python3 tools/fill_sources.py"""
import json, re, html, os, sys, time, urllib.request, concurrent.futures as cf, collections
sys.path.insert(0, os.path.dirname(__file__))
import common as C
REPO = C.REPO; OOG = os.environ.get('OOG_CACHE', '/tmp/oog'); os.makedirs(OOG, exist_ok=True)
UA = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130 Safari/537.36'}
ZONE = {'Stratholme': 'strat', 'Scholomance': 'scholo', 'Blackrock Depths': 'brd', 'Maraudon': 'mara', 'Sunken Temple': 'st', "Zul'Farrak": 'zf', 'Blackmaw Hold': 'bmh',
        "The Shaper's Terrace": 'shaper', 'Alcaz Prison': 'alcaz', 'Silithus': 'sil', 'Western Plaguelands': 'wpl',
        'Hyjal Summit': 'hyjal', 'Barrow Deeps': 'barrow', "Onyxia's Lair": 'ony'}
ZFR = {'Hyjal Summit': "Sommet d'Hyjal", "Onyxia's Lair": "Repaire d'Onyxia", 'Blackrock Spire': 'Pic Rochenoire', 'Blackrock Depths': 'Profondeurs de Rochenoire', 'Dire Maul': 'Hache-Tripes', 'Sunken Temple': 'Temple englouti', 'Western Plaguelands': "Maleterres de l'Ouest",
       'Eastern Plaguelands': "Maleterres de l'Est", 'Burning Steppes': 'Steppes ardentes', 'Searing Gorge': 'Gorge des Vents brûlants', "Un'Goro Crater": "Cratère d'Un'Goro", 'Winterspring': 'Berceau-de-l\'Hiver',
       'Felwood': 'Gangrebois', 'Feralas': 'Féralas', 'Tanaris': 'Tanaris', 'Azshara': 'Azshara', 'Silithus': 'Silithus', 'Stranglethorn Vale': 'Vallée de Strangleronce', 'Badlands': 'Terres ingrates'}
def get(i):
    fn = f'{OOG}/{i}.html'
    if os.path.exists(fn) and os.path.getsize(fn) > 500: return open(fn, encoding='utf-8', errors='replace').read()
    for t in range(3):
        try:
            b = urllib.request.urlopen(urllib.request.Request(f'https://outof.games/realms/forever/item/{i}/', headers=UA), timeout=30).read()
            open(fn, 'wb').write(b); return b.decode('utf-8', 'replace')
        except Exception: time.sleep(2 + 3 * t)
    return ''
def panel(t, pid):
    a = t.find(f'id="{pid}"')
    if a < 0: return []
    b = t.find('</table>', a); rows = []
    for tr in re.findall(r'<tr>(.*?)</tr>', t[a:b], re.S):
        cells = [re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', c))).strip() for c in re.findall(r'<td[^>]*>(.*?)</td>', tr, re.S)]
        if cells and cells[0]: rows.append(cells)
    return rows
def zfr(z): return ZFR.get(z, z)
def source(i):
    t = get(i); d = panel(t, 'dropped-by'); s = panel(t, 'sold-by'); q = panel(t, 'reward-from'); c = panel(t, 'contained-in')
    if d:
        d = [r for r in d]; names = [re.sub(r' (Elite|Rare Elite|Rare|Boss)$', '', r[0]) for r in d]; zones = [r[1] for r in d if len(r) > 1]
        z = collections.Counter(zones).most_common(1)[0][0] if zones else ''
        g = ZONE.get(z) or ('ubrs' if z == 'Blackrock Spire' and any('Upper' in x for x in zones) else 'lbrs' if z == 'Blackrock Spire' else 'dm' if z == 'Dire Maul' else 'world')
        chance = d[0][-1] if len(d) == 1 and re.search(r'\d', d[0][-1]) else ''
        who = ', '.join(names[:3]) + (' et d\'autres monstres' if len(names) > 3 else '')
        return {'g': g, 'src': f"Butin : {who}{f' ({zfr(z)})' if z else ''}{f', {chance}' if chance else ''}."}
    if q: return {'g': 'quest', 'src': f"Quête « {q[0][0]} »" + (f" ({zfr(q[0][1])})" if len(q[0]) > 1 and q[0][1] else '') + '.'}
    if s:
        who = re.sub(r'\s*<[^>]*>', '', s[0][0]).strip(); where = re.sub(r'\s*[\d.,]+\s*,\s*[\d.,]+', '', s[0][1]).strip() if len(s[0]) > 1 else ''
        if 'Quartermaster' in s[0][0]:
            rep = re.search(r'<([^>]*?) Quartermaster>', s[0][0]); rep = rep.group(1) if rep else ''
            out = {'g': 'rep', 'src': f"Réputation {rep} : intendant {who}" + (f" ({zfr(where)})" if where else '') + '.'}
            if 'Darkspear' in rep: out['fac'] = 'H'
            if 'Theramore' in rep: out['fac'] = 'A'
            return out
        return {'g': 'vendor', 'src': f"Vendu par {who}" + (f" ({zfr(where)})" if where else '') + '.'}
    if c: return {'g': 'world', 'src': f"Dans : {c[0][0]}" + (f" ({zfr(c[0][1])})" if len(c[0]) > 1 and c[0][1] else '') + '.'}
    return None
cat = json.load(open(f'{REPO}/catalog.json'))
for r in cat:
    if r.get('g') == 'vendor' and 'Quartermaster' in r.get('src', ''): r['g'] = 'unk'
ids = sorted({r['i'] for r in cat if r.get('g') == 'unk'})
with cf.ThreadPoolExecutor(4) as ex: found = dict(zip(ids, ex.map(source, ids)))
n = 0
for r in cat:
    if r.get('g') == 'unk' and found.get(r['i']):
        f = dict(found[r['i']])
        if r.get('fac') or r.get('ia'): f.pop('fac', None)
        r.update(f); n += 1
json.dump(cat, open(f'{REPO}/catalog.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('sources trouvées', sum(1 for v in found.values() if v), '/', len(ids), 'objets ;', n, 'lignes complétées')
