"""Recettes des pièces fabriquées : composants, métier, niveau, patron. Source : outof.games (pages d'objets WoW Forever),
noms français et icônes des composants : infobulles Wowhead. Écrit crafts.json.
Usage : python3 tools/crafts.py"""
import json, re, html, os, sys, time, urllib.request, concurrent.futures as cf
sys.path.insert(0, os.path.dirname(__file__))
import common as C
REPO = C.REPO; CACHE = os.environ.get('TT_CACHE', '/tmp/tt'); OOG = os.environ.get('OOG_CACHE', '/tmp/oog'); os.makedirs(OOG, exist_ok=True); os.makedirs(CACHE, exist_ok=True)
UA = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130 Safari/537.36'}
cat = json.load(open(f'{REPO}/catalog.json'))
CG = {'lw', 'bs', 'tailor', 'ench', 'eng', 'craft'}
ids = sorted({r['i'] for r in cat if r.get('g') in CG} | {r['ia'] for r in cat if r.get('g') in CG and r.get('ia')})
def get(url, fn):
    if os.path.exists(fn) and os.path.getsize(fn) > 500: return open(fn, encoding='utf-8', errors='replace').read()
    for t in range(3):
        try:
            b = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read()
            open(fn, 'wb').write(b); return b.decode('utf-8', 'replace')
        except Exception: time.sleep(2 + 3 * t)
    return ''
def parse(i):
    t = get(f'https://outof.games/realms/forever/item/{i}/', f'{OOG}/{i}.html')
    a = t.find('id="created-by"')
    if a < 0: return i, []
    b = t.find('</table>', a); seg = t[a:b]; out = []
    for tr in re.findall(r'<tr>(.*?)</tr>', seg, re.S):
        tds = re.findall(r'<td[^>]*>(.*?)</td>', tr, re.S)
        if len(tds) < 4: continue
        txt = lambda s: re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', s))).strip()
        pat = re.search(r'data-forever-item="(\d+)"[^>]*>.*?fdb-link-name">([^<]+)<', tds[0], re.S)
        reag = [[int(m.group(1)), html.unescape(m.group(2)).strip(), int(m.group(3))] for m in re.finditer(r'data-forever-item="(\d+)".*?<span class="sr-only">([^<]+)</span><span class="fdb-reagent-n"><span class="sr-only"> x</span>(\d+)</span>', tds[2], re.S)]
        sk = re.findall(r'\d+', txt(tds[3]))
        out.append({'p': txt(tds[1]), 'sk': int(sk[0]) if sk else 0, 'pat': [int(pat.group(1)), html.unescape(pat.group(2)).strip()] if pat else None, 'r': reag})
    return i, out
with cf.ThreadPoolExecutor(4) as ex: res = dict(ex.map(parse, ids))
# noms français et icônes des composants et des patrons
need = sorted({x[0] for v in res.values() for rc in v for x in rc['r']} | {rc['pat'][0] for v in res.values() for rc in v if rc['pat']})
def tip(i, loc):
    fn = f'{CACHE}/{i}_{loc}.json'
    if os.path.exists(fn) and os.path.getsize(fn) > 20: return json.load(open(fn))
    for t in range(3):
        try:
            b = urllib.request.urlopen(urllib.request.Request(f'https://nether.wowhead.com/tooltip/item/{i}?dataEnv=16&locale={loc}', headers=UA), timeout=25).read()
            open(fn, 'wb').write(b); return json.loads(b)
        except Exception: time.sleep(2)
    return {}
with cf.ThreadPoolExecutor(6) as ex: en = dict(zip(need, ex.map(lambda i: tip(i, 0), need))); fr = dict(zip(need, ex.map(lambda i: tip(i, 2), need)))
names = {}
for i in need:
    n = en.get(i, {}).get('name', ''); f = fr.get(i, {}).get('name', '')
    names[i] = {'n': n, 'f': f if f and not f.startswith('[') and f != n else '', 'ic': en.get(i, {}).get('icon', ''), 'q': en.get(i, {}).get('quality', 1)}
# où trouver chaque patron : butin, marchand, quête (pages outof.games)
def patsrc(pid):
    t = get(f'https://outof.games/realms/forever/item/{pid}/', f'{OOG}/p{pid}.html'); out = {}
    for panel, key in (('dropped-by', 'd'), ('sold-by', 's'), ('reward-from', 'q'), ('contained-in', 'c')):
        a = t.find(f'id="{panel}"')
        if a < 0: continue
        b = t.find('</table>', a); rows = []
        for tr in re.findall(r'<tr>(.*?)</tr>', t[a:b], re.S):
            cells = [re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', c))).strip() for c in re.findall(r'<td[^>]*>(.*?)</td>', tr, re.S)]
            if cells and cells[0]: rows.append(cells[:4])
        if rows: out[key] = rows[:4]
    return pid, out
pids = sorted({rc['pat'][0] for v in res.values() for rc in v if rc['pat']})
with cf.ThreadPoolExecutor(4) as ex: psrc = dict(ex.map(patsrc, pids))
for v in res.values():
    for rc in v:
        if rc['pat']: rc['ps'] = psrc.get(rc['pat'][0], {})
crafts = {str(i): v for i, v in res.items() if v}
json.dump({'read': time.strftime('%Y-%m-%d'), 'source': 'https://outof.games/realms/forever/', 'items': crafts, 'mats': {str(k): v for k, v in names.items()}}, open(f'{REPO}/crafts.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('recettes', len(crafts), '/', len(ids), '; composants', len(names))
