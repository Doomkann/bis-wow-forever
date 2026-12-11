"""Section T0, sets et enchantements d'une classe ajoutée. Lit les infobulles en cache (TT_CACHE) et les listes wowtbc.gg (WTBC_DIR).
Usage : python3 tools/class_extras.py"""
import json, re, html, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import common as C
REPO = C.REPO; CACHE = os.environ.get('TT_CACHE', '/tmp/tt'); WDIR = os.environ.get('WTBC_DIR', '/tmp/wtbc')
items = {x['i']: x for x in json.load(open(f'{REPO}/items.json'))}
classes = json.load(open(f'{REPO}/classes.json'))
T0 = {
  'priest': {'name': 'Vestments of the Devout', 'nf': 'Habits de dévotion', 'ids': {'head': 16693, 'shoulder': 16695, 'chest': 16690, 'wrist': 16697, 'hands': 16692, 'waist': 16696, 'legs': 16694, 'feet': 16691}},
  'warlock': {'name': 'Dreadmist Raiment', 'nf': 'Grande tenue de Brume-funeste', 'ids': {'head': 16698, 'shoulder': 16701, 'chest': 16700, 'wrist': 16703, 'hands': 16705, 'waist': 16702, 'legs': 16699, 'feet': 16704}},
  'paladin': {'name': 'Lightforge Armor', 'nf': 'Armure de Forgelumière', 'ids': {'head': 16727, 'shoulder': 16729, 'chest': 16726, 'wrist': 16722, 'hands': 16724, 'waist': 16723, 'legs': 16728, 'feet': 16725}},
}
TRASH = {16696: ('Blackrock Spire', 'Blackhand Summoner, Bloodaxe Summoner, Firebrand Darkweaver et Dreadweaver, Scarshield Spellbinder, Smolderthorn Shadow Priest (Pic Rochenoire)'),
         16697: ('Stratholme', 'Crimson Conjuror, Initiate et Priest, Thuzadin Necromancer et Shadowcaster (Stratholme)'),
         16723: ('Stratholme', 'Crimson Elite, Gallant et Guardsman, Rockwing Gargoyle et Screecher (Stratholme)'),
         16702: ('Stratholme, Scholomance', 'Crimson Conjuror et Sorcerer, Thuzadin Necromancer et Shadowcaster (Stratholme), Scholomance Necromancer (Scholomance)'),
         16703: ('Blackrock Spire', 'Blackhand Dreadweaver, Bloodaxe Summoner, Firebrand Darkweaver et Dreadweaver, Scarshield Warlock, Smolderthorn Seer (Pic Rochenoire)'),
         16722: ('Scholomance, Stratholme', 'Lord Alexei Barov, Risen Protector et Warrior (Scholomance), Rockwing Gargoyle et Screecher (Stratholme)')}
BOOTS = {16725: ('Balnazzar', 'strat'), 16705: ('Lorekeeper Polkelt', 'scholo')}
C.BOSS_ZONE.update({'Darkmaster Gandling': 'scholo', 'Jandice Barov': 'scholo', 'Baroness Anastari': 'strat', 'Baron Rivendare': 'strat', 'General Drakkisath': 'ubrs', 'The Beast': 'ubrs', 'Solakar Flamewreath': 'ubrs', 'Archivist Galford': 'strat', 'Maleki the Pallid': 'strat'})
for cls, c in T0.items():
    rows = []
    for k, i in c['ids'].items():
        it = items.get(i)
        if not it: print('T0 absent', i); continue
        r = {'i': i, 'k': k, 'step': C.STEP[k], 'b': it.get('b', '')}
        if it.get('d'): r['boss'] = it['d'][0]; r['wh'] = it['d'][2]; r['g'] = C.BOSS_ZONE.get(it['d'][0], 'unk')
        elif i in BOOTS: r['boss'] = BOOTS[i][0]; r['g'] = BOOTS[i][1]
        elif i in TRASH: r['boss'] = 'Monstres'; r['mobs'] = TRASH[i][1]; r['zones'] = TRASH[i][0]
        rows.append(r)
    classes['t0'][cls] = {'name': c['name'], 'nf': c['nf'], 'rows': rows}
# sets : relus dans les infobulles de tous les objets connus
have = {s['id']: s for s in classes['sets']}; added = 0
found = {}
for i in items:
    fe = f'{CACHE}/{i}_0.json'
    if not os.path.exists(fe): continue
    de = json.load(open(fe)); t = de.get('tooltip', '')
    m = re.search(r'item-set=(\d+)[^>]*>([^<]+)</a>', t)
    if not m: continue
    sid = int(m.group(1)); s = found.setdefault(sid, {'id': sid, 'n': html.unescape(m.group(2)), 'ids': set(), 'b': None})
    s['ids'].add(i)
    if s['b'] is None:
        ff = f'{CACHE}/{i}_2.json'; dfr = json.load(open(ff)) if os.path.exists(ff) else {}
        be = re.findall(r'\((\d+)\) Set : (?:<a[^>]*>)?(.*?)(?:</a>)?</span>', t)
        bf = re.findall(r'\((\d+)\) Set : (?:<a[^>]*>)?(.*?)(?:</a>)?</span>', dfr.get('tooltip', ''))
        mf = re.search(r'item-set=\d+[^>]*>([^<]+)</a>', dfr.get('tooltip', ''))
        if mf: s['nf'] = html.unescape(mf.group(1))
        s['b'] = [[int(n), html.unescape(re.sub(r'<[^>]+>', '', x)), html.unescape(re.sub(r'<[^>]+>', '', bf[k][1])) if k < len(bf) else ''] for k, (n, x) in enumerate(be)]
for sid, s in found.items():
    ids = sorted(s['ids'])
    if len(ids) < 2 or not s['b'] or s['n'] in ('The Elements', 'The Five Thunders'): continue
    if sid in have: have[sid]['ids'] = sorted(set(have[sid]['ids']) | set(ids))
    else: classes['sets'].append({'id': sid, 'n': s['n'], 'nf': s.get('nf') or s['n'], 'ids': ids, 'b': s['b']}); added += 1
SLOT_EN = {'head': 'head', 'neck': 'neck', 'back': 'back', 'chest': 'chest', 'wrist': 'wrist', 'hands': 'hands', 'legs': 'legs', 'feet': 'feet', 'weapon': 'weapon', 'off hand': 'offhand', 'shoulder': 'shoulder', 'ranged': 'ranged'}
# Enchantements relus seulement pour la dernière classe ajoutée : ceux des autres spés ont été annotés à la main.
NEW = {'aff': 'affliction-warlock', 'demo': 'demonology-warlock', 'destro': 'destruction-warlock'}
for sp, slug in NEW.items():
    f = f'{WDIR}/{slug}.json'
    if os.path.exists(f):
        d = json.load(open(f))['result']['pageContext']
        classes['ench'][sp] = {SLOT_EN[k]: v['name'] for k, v in (d['bisList']['pre-raid'].get('enchants') or {}).items() if k in SLOT_EN and v and v.get('name')}
json.dump(classes, open(f'{REPO}/classes.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('sets ajoutés', added, '; T0', {c: len(classes['t0'][c]['rows']) for c in T0})
print([ (s['n'], s['nf'], len(s['ids'])) for s in classes['sets'] if any(i in (16690, 16726, 226945, 226969) for i in s['ids'])])
