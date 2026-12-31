"""Fusionne les listes ConquestCapped (b, r) et Frostyboost (f) dans catalog.json, items.json et icons.webp.
Usage : python3 tools/merge_sources.py   (lit sources/conquestcapped.json et sources/frostyboost.json)"""
import json, re, os, html, subprocess, collections, urllib.request, concurrent.futures as cf, time, sys
sys.path.insert(0, os.path.dirname(__file__))
import common as C
from PIL import Image
REPO = C.REPO
CACHE = os.environ.get('TT_CACHE', '/tmp/tt'); os.makedirs(CACHE, exist_ok=True)
ICONS = os.environ.get('ICON_CACHE', '/tmp/icons'); os.makedirs(ICONS, exist_ok=True)
items = json.load(open(f'{REPO}/items.json')); by = {x['i']: x for x in items}
catalog = json.load(open(f'{REPO}/catalog.json'))
classes = json.load(open(f'{REPO}/classes.json'))
cc_file = json.load(open(f'{REPO}/sources/conquestcapped.json')); cc = cc_file['specs']
cc_sham = cc_file.get('chaman_p1', {})   # chaman : seulement la liste de raid (p), ses listes pré-raid restent à la main
WTBC = {'enh': 'enhancement-shaman', 'resto': 'restoration-shaman', 'elem': 'elemental-shaman', 'arms': 'arms-warrior', 'fury': 'fury-warrior', 'prot': 'protection-warrior',
        'assa': 'assassination-rogue', 'combat': 'combat-rogue', 'sub': 'subtlety-rogue', 'bal': 'balance-druid', 'cat': 'feral-dps-druid', 'bear': 'feral-tank-druid',
        'rdru': 'restoration-druid', 'bm': 'beast-mastery-hunter', 'mm': 'marksmanship-hunter', 'sv': 'survival-hunter',
        'hpal': 'holy-paladin', 'ppal': 'protection-paladin', 'ret': 'retribution-paladin', 'shock': 'shockadin-paladin',
        'disc': 'discipline-priest', 'hpri': 'holy-priest', 'spri': 'shadow-priest',
        'aff': 'affliction-warlock', 'demo': 'demonology-warlock', 'destro': 'destruction-warlock',
        'arc': 'arcane-mage', 'fire': 'fire-mage', 'frost': 'frost-mage'}
WDIR = os.environ.get('WTBC_DIR', '/tmp/wtbc')
wt = {}
for sp, slug in WTBC.items():
    f = os.path.join(WDIR, slug + '.json')
    # Le chaman garde ses listes relevées à la main (Wowhead, wowtbc.gg, ConquestCapped) : pas de relecture automatique.
    if not os.path.exists(f): continue
    bl_ = json.load(open(f))['result']['pageContext']['bisList']
    if sp not in ('enh', 'resto', 'elem'): wt[sp] = bl_
    elif 't1' in bl_: wt[sp] = {'t1': bl_['t1']}  # chaman : seulement la liste de raid (y), ses listes pré-raid restent à la main
fb = json.load(open(f'{REPO}/sources/frostyboost.json'))['specs']
# Warcraft Logs : équipement des meilleurs joueurs de chaque spé (tools/wcl_gear.js), liste « l ».
WLF = f'{REPO}/sources/warcraftlogs.json'
wl = {sp: d for sp, d in (json.load(open(WLF))['specs'] if os.path.exists(WLF) else {}).items() if sp in WTBC and d.get('n')}

def ids_of(v): return [int(x) for x in str(v).split('/') if x.strip().isdigit()]
need = set()
for sp in cc.values():
    for L in ('b', 'r', 'p1'):
        for row in sp.get(L, []): need |= set(ids_of(row[1]))
    for arr in sp['o'].values(): need |= set(arr)
for sp in cc_sham.values():
    for row in sp['p1']: need |= set(ids_of(row[1]))
for rows in fb.values():
    for r in rows:
        need |= {x['i'] for x in r['bis'] + r['alt']}
for bl in wt.values():
    for L in ('pre-raid', 'pre-raid-realistic', 't1'):
        if L in bl:
            for arr in bl[L]['gear'].values(): need |= {e['id'] for e in arr}
for d in wl.values():
    for arr in list(d['f'].values()) + list(d['t'].values()): need |= {i for i, c in arr}
need |= {int(x) for x in os.environ.get('EXTRA_IDS', '').split() if x.isdigit()}
missing = sorted(i for i in need if i not in by)
print('objets à ajouter :', len(missing))

def get(i, loc):
    fn = f'{CACHE}/{i}_{loc}.json'
    if os.path.exists(fn) and os.path.getsize(fn) > 20: return 'cached'
    err = ''
    for t in range(4):
        try:
            r = urllib.request.urlopen(urllib.request.Request(f"https://nether.wowhead.com/tooltip/item/{i}?dataEnv=16&locale={loc}", headers={'User-Agent': 'Mozilla/5.0'}), timeout=25).read()
            open(fn, 'wb').write(r); return 'ok'
        except Exception as e: err = str(e); time.sleep(2 + 3 * t)
    return 'fail ' + err
with cf.ThreadPoolExecutor(6) as ex: print('infobulles', collections.Counter(r.split(' ')[0] for r in ex.map(lambda a: get(*a), [(i, l) for i in missing for l in (0, 2)])))

raw = {}
for i in missing:
    fe, ff = f'{CACHE}/{i}_0.json', f'{CACHE}/{i}_2.json'
    if not os.path.exists(fe): continue
    de = json.load(open(fe)); dfr = json.load(open(ff)) if os.path.exists(ff) else {}
    if 'error' in de or not de.get('tooltip'): print('introuvable', i); continue
    raw[i] = (de, dfr)
new = {}
if raw:
    inp = {i: {'name': de['name'], 'q': de['quality'], 'lines': C.lines_of(de['tooltip'])} for i, (de, dfr) in raw.items()}
    res = json.loads(subprocess.run(['node', os.path.join(os.path.dirname(__file__), 'parse.js')], input=json.dumps(inp), capture_output=True, text=True, check=True).stdout)
    for i, (de, dfr) in raw.items():
        it = res[str(i)]['item']
        full = html.unescape(re.sub(r'<[^>]+>', ' ', de['tooltip']))
        rec = {'i': i, 'q': de['quality'], 'l': it.get('l') or 0, 's': it.get('s') or '', 'n': de['name'], 'b': it.get('b') or ''}
        fn = dfr.get('name', '')
        if fn and not fn.startswith('[') and fn != de['name']: rec['f'] = fn
        for k in ('t', 'st'):
            if it.get(k): rec[k] = it[k]
        m = re.search(r'Dropped by:\s*(.+?)\s+Drop Chance:\s*([\d.]+)%', full)
        if m: rec['d'] = [m.group(1).strip(), m.group(1).strip(), float(m.group(2))]
        m = re.search(r'Classes:\s*([A-Za-z ,]+?)(?:\s{2,}|Equip|Use|Requires|Sell|$)', full)
        if m: rec['cls'] = [c.strip().lower() for c in m.group(1).split(',') if c.strip()]
        ee = C.effects(C.lines_of(de['tooltip']), False); ef = C.effects(C.lines_of(dfr['tooltip']), True) if dfr.get('tooltip') else []
        fx = []
        for f in (it.get('fx') or []):
            body = f[3:]; idx = next((k for k, l in enumerate(ee) if l.endswith(body) or body in l), None)
            text = ef[idx] if idx is not None and idx < len(ef) and len(ee) == len(ef) else (f[:3] + body)
            text = re.sub(r'^(Équiper|Équipé)\s*:\s*', 'É: ', text); text = re.sub(r'^Utiliser\s*:\s*', 'U: ', text); text = re.sub(r'^Chances? (?:quand vous touchez|de toucher)\s*:\s*', 'T: ', text)
            fx.append(text)
        if fx: rec['fx'] = fx[:6]
        ua = C.use_avg(ee)
        if ua: rec['ua'] = ua
        rec['_icon'] = de['icon']; new[i] = rec
    # icônes
    names = sorted({v['_icon'] for v in new.values()})
    def dl(name):
        fn = f'{ICONS}/{name}.jpg'
        if os.path.exists(fn) and os.path.getsize(fn) > 200: return 'cached'
        for t in range(3):
            try:
                open(fn, 'wb').write(urllib.request.urlopen(urllib.request.Request(f'https://wow.zamimg.com/images/wow/icons/medium/{name}.jpg', headers={'User-Agent': 'Mozilla/5.0'}), timeout=20).read()); return 'ok'
            except Exception: time.sleep(2)
        return 'fail'
    with cf.ThreadPoolExecutor(8) as ex: print('icônes', collections.Counter(ex.map(dl, names)))
    sprite = Image.open(f'{REPO}/icons.webp').convert('RGB'); COLS, CELL = 16, sprite.width // 16
    used = max(x.get('ic', -1) for x in items) + 1; ix = {}
    for n in names:
        if os.path.exists(f'{ICONS}/{n}.jpg') and os.path.getsize(f'{ICONS}/{n}.jpg') > 200: ix[n] = used; used += 1
    out = Image.new('RGB', (COLS * CELL, ((used + COLS - 1) // COLS) * CELL), (11, 14, 19)); out.paste(sprite, (0, 0))
    for n, k in ix.items():
        out.paste(Image.open(f'{ICONS}/{n}.jpg').convert('RGB').resize((CELL, CELL), Image.LANCZOS), ((k % COLS) * CELL, (k // COLS) * CELL))
    out.save(f'{REPO}/icons.webp', 'WEBP', quality=86, method=6)
    for v in new.values():
        n = v.pop('_icon')
        if n in ix: v['ic'] = ix[n]
    items += [new[i] for i in sorted(new)]; by.update(new)

# ---- noms français : Wowhead traduit peu à peu les objets propres à Forever ; on relit ceux qui n'en ont pas encore.
if os.environ.get('SKIP_FR') != '1':
    nofr = [x for x in items if not x.get('f')]
    def fr_name(x):
        try:
            d = json.loads(urllib.request.urlopen(urllib.request.Request(f"https://nether.wowhead.com/tooltip/item/{x['i']}?dataEnv=16&locale=2", headers={'User-Agent': 'Mozilla/5.0'}), timeout=25).read())
            n = d.get('name', '')
            return n if n and not n.startswith('[') and n != x['n'] else ''
        except Exception: return ''
    with cf.ThreadPoolExecutor(6) as ex: names = list(ex.map(fr_name, nofr))
    got = 0
    for x, n in zip(nofr, names):
        if n: x['f'] = n; got += 1
    print('noms français ajoutés', got, '/', len(nofr))

# ---- sources des objets pour les nouvelles lignes du catalogue
gear = {}
for f in os.listdir(os.environ.get('WTBC_DIR', '/tmp/wtbc')) if os.path.isdir(os.environ.get('WTBC_DIR', '/tmp/wtbc')) else []:
    try:
        for x in json.load(open(os.path.join(os.environ.get('WTBC_DIR', '/tmp/wtbc'), f)))['result']['pageContext']['gearData']: gear[x['id']] = x
    except Exception: pass
C.gear = gear; C.item = lambda i: by.get(i); C.groups = dict(classes['groups'])
# raids de Forever (butin repéré par tools/fill_sources.py)
for g, n in (('hyjal', "Sommet d'Hyjal (raid)"), ('barrow', 'Profondeurs des Saisons (raid)'), ('ony', "Repaire d'Onyxia (raid)")): C.groups.setdefault(g, n)
DUNG = {'Stratholme': 'strat', 'Scholomance': 'scholo', 'Upper Blackrock Spire': 'ubrs', 'Lower Blackrock Spire': 'lbrs', 'Blackrock Depths': 'brd', 'Dire Maul North': 'dmn',
        'Dire Maul West': 'dmw', 'Dire Maul East': 'dme', 'Dire Maul': 'dm', 'Blackmaw Hold': 'bmh', "The Shaper's Terrace": 'shaper', 'Maraudon': 'mara', 'Sunken Temple': 'st', "Zul'Farrak": 'zf', 'Alcaz Prison': 'alcaz'}
def src_from_text(i, txt):
    if i in gear: return C.source_rec(i)
    it = by.get(i, {}); t = txt or ''
    if it.get('d') and it['d'][0] in C.BOSS_ZONE: return {'g': C.BOSS_ZONE[it['d'][0]]}
    m = re.search(r'(\d+) Tarnished Undermine Real', t)
    if m or 'Pix Xizzix' in t: return {'g': 'pix', **({'tur': int(m.group(1))} if m else {})}
    if 'Tier 0.5' in t:
        return {'g': 't05'}
    for prof, g in C.PROF.items():
        if prof in t: return {'g': g, 'src': C.PROF_FR[prof] + '.'}
    m = re.match(r'Quest:?\s*(.+)', t)
    if m: return {'g': 'quest', 'src': f"Quête « {m.group(1).strip()} »."}
    if re.search(r'Exalted|Revered|Honored|Friendly', t): return {'g': 'rep', 'src': t.rstrip('.') + '.'}
    if 'World drop' in t: return {'g': 'world'}
    for d, g in DUNG.items():
        if d in t: return {'g': g, 'src': t.rstrip('.') + '.'}
    return {'g': 'unk', **({'src': t.rstrip('.') + '.'} if t else {})}

SLOTK = {'head': 'head', 'neck': 'neck', 'shoulder': 'shoulder', 'shoulders': 'shoulder', 'back': 'back', 'chest': 'chest', 'wrist': 'wrist', 'wrists': 'wrist', 'hands': 'hands',
         'waist': 'waist', 'legs': 'legs', 'feet': 'feet', 'ring 1': 'ring', 'ring 2': 'ring', 'rings': 'ring', 'trinket 1': 'trinket', 'trinket 2': 'trinket', 'trinkets': 'trinket',
         'two-hand': '2h', 'main hand': 'mh', 'main-hand': 'mh', 'off hand': 'oh', 'off-hand': 'oh', 'shield': 'oh', 'ranged': 'ranged', 'wand': 'ranged', 'relic': 'relic', 'idol': 'relic', 'totem': 'relic', 'libram': 'relic', 'weapons': 'mh', 'weapon': 'mh'}
SPEC_IS_SHAMAN = lambda sp: sp in ('enh', 'resto', 'elem')
def key_for(slot, i):
    k = SLOTK.get(slot.lower()); it = by.get(i)
    if not k or not it: return None
    if k in ('mh', '2h'): return '2h' if it['s'] == 'Two-Hand' else 'mh'
    if k == 'oh' and it['s'] == 'Two-Hand': return None
    # une source peut ranger un bijou ou une pièce d'armure dans sa liste « Shield » : la main gauche n'accepte que des armes et objets tenus
    if k == 'oh' and it['s'] not in ('Held In Off-hand', 'One-Hand', 'Off Hand', 'Main Hand', 'Shield'): return None
    if k == 'ranged' and it['s'] == 'Relic': return 'relic'
    return k

FLAGS = set('brflyp')
cc_specs = set(cc)
for r in catalog:
    if r['s'] in wl: r.pop('lg', None)
    p = r.get('p', '')
    if not p: continue
    keep = ''.join(ch for ch in p if not (ch == 'f' or (ch in 'br' and r['s'] in cc_specs) or (ch in 'xt' and r['s'] in wt and not SPEC_IS_SHAMAN(r['s'])) or (ch == 'y' and r['s'] in wt) or (ch == 'p' and (r['s'] in cc_specs or r['s'] in cc_sham)) or (ch == 'l' and r['s'] in wl)))
    if keep: r['p'] = keep
    else: r.pop('p', None)
idx = {(r['s'], r['k'], r['i']): r for r in catalog}
for r in catalog:
    if r.get('ia'): idx.setdefault((r['s'], r['k'], r['ia']), r)
added = collections.Counter()
def ensure(sp, slot, ids, txt, flag=None, pair_a_first=True, facs=None):
    ids = [i for i in ids if i in by]
    if not ids: return
    if len(ids) == 2:
        # deux versions d'une même pièce : Alliance puis Horde (ou selon les marques (A)/(H) de la source)
        fa = facs if facs and set(facs) == {'A', 'H'} else (['A', 'H'] if pair_a_first else ['H', 'A'])
        pairs = list(zip(ids, fa))
    else: pairs = [(ids[0], None)]
    for i, fac in pairs:
        k = key_for(slot, i)
        if not k: continue
        r = idx.get((sp, k, i))
        if not r:
            r = {'s': sp, 'k': k, 'i': i, **src_from_text(i, txt)}
            if r['g'] == 't05' and not r.get('step'):
                if C.STEP.get(k): r['step'] = C.STEP[k]
                else: r['g'] = 'quest'; r['src'] = 'Suite de quêtes T0.5.'
            catalog.append(r); idx[(sp, k, i)] = r; added[sp] += 1
        if fac and not r.get('fac') and not r.get('ia'): r['fac'] = fac
        if flag and flag not in r.get('p', ''): r['p'] = r.get('p', '') + flag

for sp, d in cc.items():
    for L in ('b', 'r'):
        for slot, ids, txt in d[L]: ensure(sp, slot, ids_of(ids), txt, L)
    # liste de raid « Phase 1 Raid BiS » (champ p1 relevé par cc_extract.js) : liste p
    for slot, ids, txt in d.get('p1', []): ensure(sp, slot, ids_of(ids), txt, 'p')
    for slot, arr in d['o'].items():
        for i in arr: ensure(sp, slot, [i], '')
for sp, d in cc_sham.items():
    for slot, ids, txt in d['p1']: ensure(sp, slot, ids_of(ids), txt, 'p')
WSLOT = {'finger 1': 'Ring 1', 'finger 2': 'Ring 2', 'trinket 1': 'Trinket 1', 'trinket 2': 'Trinket 2', 'weapon': 'Main hand', 'off hand': 'Off hand', 'ranged': 'Ranged'}
for sp, bl in wt.items():
    # le chaman garde seulement la liste réaliste de wowtbc.gg (t) ; les autres spés ont les deux (x et t).
    # t1 : liste de raid (palier 1), liste y, pour toutes les spés
    for L, flag in (('pre-raid', 'x'), ('pre-raid-realistic', 't'), ('t1', 'y')):
        if flag == 'x' and SPEC_IS_SHAMAN(sp): continue
        if L not in bl: continue
        for slot, arr in bl[L]['gear'].items():
            for e in arr:
                ensure(sp, WSLOT.get(slot, slot.title()), [e['id']], '', None if e.get('alternative') else flag)
for sp, rows in fb.items():
    for r in rows:
        bis = r['bis']
        if bis: ensure(sp, r['slot'], [x['i'] for x in bis], r['src'], 'f', facs=[x['fac'] for x in bis])
        for x in r['alt']: ensure(sp, r['slot'], [x['i']], '')
# Warcraft Logs : par emplacement, la pièce la plus portée par les meilleurs joueurs (l) ; les autres pièces portées
# par au moins 2 joueurs deviennent des options. lg = part des meilleurs joueurs qui la portent (en %).
WL_TYPE = {'Head': 'head', 'Neck': 'neck', 'Shoulder': 'shoulder', 'Chest': 'chest', 'Robe': 'chest', 'Waist': 'waist', 'Legs': 'legs', 'Feet': 'feet',
           'Wrist': 'wrist', 'Hands': 'hands', 'Finger': 'ring', 'Trinket': 'trinket', 'Back': 'back', 'Two-Hand': '2h', 'Main Hand': 'mh',
           'Off Hand': 'oh', 'Held In Off-hand': 'oh', 'Ranged': 'ranged', 'Thrown': 'ranged', 'Relic': 'relic'}
WL_NAME = {'head': 'Head', 'neck': 'Neck', 'shoulder': 'Shoulders', 'chest': 'Chest', 'waist': 'Waist', 'legs': 'Legs', 'feet': 'Feet', 'wrist': 'Wrists', 'hands': 'Hands',
           'ring': 'Rings', 'trinket': 'Trinkets', 'back': 'Back', '2h': 'Two-hand', 'mh': 'Main hand', 'oh': 'Off hand', 'ranged': 'Ranged', 'relic': 'Relic'}
def wl_key(i, where):
    """Emplacement d'une pièce d'après son type ; une arme à une main va en main droite ou gauche selon sa place parmi les armes
    (les dernières pièces de la liste du joueur : main droite, main gauche, distance)."""
    s = by.get(i, {}).get('s', '')
    if s != 'One-Hand': return WL_TYPE.get(s)
    if where is None: return None
    L, ix = where
    return 'oh' if L >= 3 and ix == L - 2 else 'mh'
wl_flags = collections.Counter()
for sp, d in wl.items():
    n = d['n']; cnt = collections.defaultdict(collections.Counter)
    for pos, arr in d['f'].items():
        for i, c in arr:
            k = wl_key(i, None)
            if k: cnt[k][i] += c
    for key, arr in d['t'].items():
        L, ix = map(int, key.split('.'))
        for i, c in arr:
            k = wl_key(i, (L, ix))
            if k: cnt[k][i] += c
    pick = {}
    for k, ctr in cnt.items():
        top = [i for i, c in ctr.most_common() if c >= 2]
        pick[k] = top[:2] if k in ('ring', 'trinket') else top[:1]
    # arme à deux mains ou main droite (+ main gauche) : la configuration la plus portée l'emporte
    two = cnt['2h'].most_common(1)[0][1] if cnt['2h'] else 0
    one = cnt['mh'].most_common(1)[0][1] if cnt['mh'] else 0
    drop = {'mh', 'oh'} if two > one else {'2h'}
    for k, ctr in cnt.items():
        for i, c in ctr.most_common():
            if c < 2: continue
            flag = 'l' if i in pick.get(k, []) and k not in drop else None
            ensure(sp, WL_NAME[k], [i], '', flag)
            r = idx.get((sp, 'relic' if k == 'relic' else key_for(WL_NAME[k], i), i))
            if r is not None:
                r['lg'] = max(r.get('lg', 0), round(100 * c / n))
                if flag: wl_flags[sp] += 1
print('liste Warcraft Logs', dict(wl_flags))
# Pièces de raid sans source : rattachées au raid de leur boss (boss des raids relevés dans les données wowtbc.gg).
RAID_BOSS = {g_['source']: C.RAID_TYPE[g_['source_type']] for g_ in gear.values() if g_.get('source_type') in C.RAID_TYPE and g_.get('source')}
raid_fixed = 0
for r in catalog:
    d_ = by.get(r['i'], {}).get('d')
    if r.get('g') in ('unk', None, 'world') and d_ and d_[0] in RAID_BOSS:
        r['g'] = RAID_BOSS[d_[0]]; r.pop('src', None); raid_fixed += 1
print('pièces de raid rattachées à leur raid', raid_fixed)
# Les récompenses de la vallée d'Alterac (et autres pièces ouvertes aux deux camps) ne sont pas réservées à une faction.
def both_sides(i, src=''):
    it = by.get(i, {}); rq = (' '.join(it.get('rq') or []) + ' ' + (src or '')).lower()
    return ('foudrepique' in rq and 'loup-de-givre' in rq) or ('stormpike' in rq and 'frostwolf' in rq)
neutral = 0
for r in catalog:
    if r.get('fac') and both_sides(r['i'], r.get('src')): r.pop('fac'); neutral += 1
print('pièces rendues aux deux factions', neutral)
# Pièces miroirs Alliance / Horde (mêmes stats, réputations opposées) : une liste qui choisit l'une choisit aussi l'autre.
grp = collections.defaultdict(list)
for r in catalog:
    if r.get('fac') and by.get(r['i']): grp[(r['s'], r['k'], by[r['i']].get('st', ''), by[r['i']]['s'])].append(r)
mirrored = 0
for rs in grp.values():
    flags = ''.join(sorted(set(''.join(r.get('p', '') for r in rs))))
    if len({r['fac'] for r in rs}) < 2 or not flags: continue
    for r in rs:
        if r.get('p', '') != flags: r['p'] = ''.join(ch for ch in flags); mirrored += 1
print('miroirs alignés', mirrored)
# les choix des listes passent devant les autres options de leur emplacement
ORDER = 'wxtbrflyp'
catalog.sort(key=lambda r: (0 if r.get('p') else 1))
classes['groups'] = C.groups
json.dump(items, open(f'{REPO}/items.json', 'w'), ensure_ascii=False, separators=(',', ':'))
import slots_check; catalog = slots_check.clean(catalog, items)   # une source peut se tromper d'emplacement
json.dump(catalog, open(f'{REPO}/catalog.json', 'w'), ensure_ascii=False, separators=(',', ':'))
json.dump(classes, open(f'{REPO}/classes.json', 'w'), ensure_ascii=False, separators=(',', ':'))
cnt = collections.Counter((r['s'], ch) for r in catalog for ch in r.get('p', '') if ch in FLAGS)
print('listes wowtbc.gg relues', sorted(wt))
print('nouvelles lignes', dict(added)); print('choix par liste', sorted(cnt.items()))

r = subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), 'wowtbc_alt.py')], capture_output=True, text=True); print(r.stdout.strip() or r.stderr.strip()[-300:])
# Sources inconnues complétées avec outof.games
if os.environ.get('SKIP_FILL') != '1':
    r = subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), 'fill_sources.py')], capture_output=True, text=True)
    print(r.stdout.strip() or r.stderr.strip()[-300:])

# Recettes des pièces fabriquées (composants, patrons) : relues après chaque fusion.
if os.environ.get('SKIP_CRAFTS') != '1':
    r = subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), 'crafts.py')], capture_output=True, text=True)
    print(r.stdout.strip() or r.stderr.strip()[-300:])
