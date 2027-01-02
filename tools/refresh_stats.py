"""Relit l'infobulle Wowhead (Forever) de chaque objet de items.json et met à jour ses stats si Blizzard les a changées.
Usage : python3 tools/refresh_stats.py [--write]   (sans --write : affiche seulement les différences)."""
import json, os, re, sys, time, html, subprocess, urllib.request, concurrent.futures as cf
sys.path.insert(0, os.path.dirname(__file__)); import common as C
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.environ.get('TT_FRESH', '/tmp/tt_fresh'); os.makedirs(CACHE, exist_ok=True)
items = json.load(open(f'{REPO}/items.json'))
def get(i, loc=0):
    fn = f'{CACHE}/{i}_{loc}.json'
    if os.path.exists(fn) and os.path.getsize(fn) > 20 and time.time() - os.path.getmtime(fn) < 6 * 3600: return fn
    for t in range(4):
        try:
            r = urllib.request.urlopen(urllib.request.Request(f"https://nether.wowhead.com/tooltip/item/{i}?dataEnv=16&locale={loc}", headers={'User-Agent': 'Mozilla/5.0'}), timeout=25).read()
            open(fn, 'wb').write(r); return fn
        except Exception: time.sleep(2 + 3 * t)
    return None
with cf.ThreadPoolExecutor(8) as ex: list(ex.map(get, [x['i'] for x in items]))
inp = {}
for x in items:
    fn = f'{CACHE}/{x["i"]}_0.json'
    if not os.path.exists(fn): continue
    de = json.load(open(fn))
    if 'error' in de or not de.get('tooltip'): continue
    inp[x['i']] = {'name': de['name'], 'q': de['quality'], 'lines': C.lines_of(de['tooltip'])}
res = json.loads(subprocess.run(['node', os.path.join(os.path.dirname(__file__), 'parse.js')], input=json.dumps(inp), capture_output=True, text=True, check=True).stdout)

def toks(s):
    out = []
    for t in (s or '').split():
        m = re.match(r'([a-z]+)(.*)$', t); out.append((m[1] if m else t, t))
    return out
def merge_st(old, new, tip):
    """Le nouvel analyseur rate certaines lignes : on garde l'ancienne valeur dans ces cas connus."""
    if not new: return old
    o = dict(toks(old)); n = toks(new); keys = [k for k, _ in n]; res = dict(n)
    if 'spen' in o and 'spen' not in res and 'pierce' in tip: res['spen'] = o['spen']; keys.append('spen')
    if '<Random enchantment>' in tip and 'arm' in o: res['arm'] = o['arm']
    if 'hit' in res and 'hit' not in o and 'chance to hit' not in tip: keys.remove('hit'); res.pop('hit')
    # bonus soumis à une condition (un seul sort, cible sous 25 % de vie) ou chance de déclenchement : ce n'est pas une stat
    flat = re.sub(r'critical strike chance of your [^.]*\.|critical strike or heal by [^.]*\.?\d*% against targets below[^.]*\.|hits have a \d+% chance[^.]*\.', ' ', tip)
    for k, words in (('hit', 'chance to hit'), ('crit', 'critical strike')):
        if k in res and words not in flat and words.split()[-1] not in flat.replace('on hit', ''): keys.remove(k); res.pop(k)
    if 'sd' in res and 'dmag' in o and 'sd' not in o: res['dmag'] = res.pop('sd').replace('sd', 'dmag', 1); keys[keys.index('sd')] = 'dmag'
    return ' '.join(res[k] for k in dict.fromkeys(keys) if k in res)
changes = []
for x in items:
    r = res.get(str(x['i']))
    if not r: continue
    it = r['item']; ch = {}
    tip = html.unescape(re.sub(r'<[^>]+>', ' ', json.load(open(f'{CACHE}/{x["i"]}_0.json'))['tooltip']))
    st = merge_st(x.get('st'), it.get('st'), tip)
    if st and st != (x.get('st') or ''): ch['st'] = (x.get('st'), st)
    for k in ('s', 't'):
        new = it.get(k) or ''
        if new and new != (x.get(k) or ''): ch[k] = (x.get(k), new)
    if inp[x['i']]['name'] != x['n']: ch['n'] = (x['n'], inp[x['i']]['name'])
    if ch: changes.append((x, ch))
for x, ch in changes:
    print(x['i'], x['n'], {k: f'{a} -> {b}' for k, (a, b) in ch.items()})
print(len(changes), 'objet(s) modifié(s) sur', len(inp))
if '--write' in sys.argv and changes:
    for x, ch in changes:
        for k, (a, b) in ch.items(): x[k] = b
        if 'n' in ch:
            fn = get(x['i'], 2)
            if fn:
                d = json.load(open(fn)); f = d.get('name', '')
                if f and not f.startswith('[') and f != x['n']: x['f'] = f
    json.dump(items, open(f'{REPO}/items.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print('items.json mis à jour')
