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
  'mage': {'name': "Magister's Regalia", 'nf': 'Tenue de magistère', 'ids': {'head': 16686, 'shoulder': 16689, 'chest': 16688, 'wrist': 16683, 'hands': 16684, 'waist': 16685, 'legs': 16687, 'feet': 16682}},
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
have = {s['id']: s for s in classes['sets']}; added = 0; updated = []
found = {}
SETRE = r'\((\d+)\) Set : (?:<a[^>]*>)?(.*?)(?:</a>)?</span>'
clean = lambda x: html.unescape(re.sub(r'<[^>]+>', '', x))
for i in items:
    fe = f'{CACHE}/{i}_0.json'
    if not os.path.exists(fe): continue
    de = json.load(open(fe)); t = de.get('tooltip', '')
    m = re.search(r'item-set=(\d+)[^>]*>([^<]+)</a>', t)
    if not m: continue
    sid = int(m.group(1)); s = found.setdefault(sid, {'id': sid, 'n': html.unescape(m.group(2)), 'ids': set(), 'en': None, 'fr': None})
    s['ids'].add(i)
    be = re.findall(SETRE, t)
    if be and (s['en'] is None or len(be) > len(s['en'])): s['en'] = be
    ff = f'{CACHE}/{i}_2.json'
    if os.path.exists(ff):
        tf = json.load(open(ff)).get('tooltip', '')
        bf = re.findall(SETRE, tf); mf = re.search(r'item-set=\d+[^>]*>([^<]+)</a>', tf)
        if mf: s['nf'] = html.unescape(mf.group(1))
        if bf and (s['fr'] is None or len(bf) > len(s['fr'])): s['fr'] = bf
for s in found.values():
    en, fr = s['en'] or [], s['fr'] or []
    # français pris sur n'importe quelle pièce du set, seulement si les bonus correspondent un à un
    s['b'] = [[int(n), clean(x), clean(fr[k][1]) if len(fr) == len(en) and fr[k][0] == n else ''] for k, (n, x) in enumerate(en)] or None
for sid, s in found.items():
    ids = sorted(s['ids'])
    if len(ids) < 2 or not s['b'] or s['n'] in ('The Elements', 'The Five Thunders'): continue
    if sid in have:
        h = have[sid]; h['ids'] = sorted(set(h['ids']) | set(ids))
        # bonus relus à chaque passage (Blizzard les modifie) ; la traduction déjà connue est gardée quand le texte anglais est le même
        old = {(n, en): fr for n, en, fr in h['b']}
        nb = [[n, en, fr or old.get((n, en), '')] for n, en, fr in s['b']]
        if [x[:2] for x in nb] != [x[:2] for x in h['b']]: h['b'] = nb; updated.append(s['n'])
        elif any(fr and not ofr for (n, en, fr), (_, _, ofr) in zip(nb, h['b'])): h['b'] = nb
        if s.get('nf') and h.get('nf') in (None, '', h['n']): h['nf'] = s['nf']
    else: classes['sets'].append({'id': sid, 'n': s['n'], 'nf': s.get('nf') or s['n'], 'ids': ids, 'b': s['b']}); added += 1
SLOT_EN = {'head': 'head', 'neck': 'neck', 'back': 'back', 'chest': 'chest', 'wrist': 'wrist', 'hands': 'hands', 'legs': 'legs', 'feet': 'feet', 'weapon': 'weapon', 'off hand': 'offhand', 'shoulder': 'shoulder', 'ranged': 'ranged'}
# Enchantements relus seulement pour la dernière classe ajoutée : ceux des autres spés ont été annotés à la main.
NEW = {'arc': 'arcane-mage', 'fire': 'fire-mage', 'frost': 'frost-mage'}
for sp, slug in NEW.items():
    f = f'{WDIR}/{slug}.json'
    if os.path.exists(f):
        d = json.load(open(f))['result']['pageContext']
        classes['ench'][sp] = {SLOT_EN[k]: v['name'] for k, v in (d['bisList']['pre-raid'].get('enchants') or {}).items() if k in SLOT_EN and v and v.get('name')}
json.dump(classes, open(f'{REPO}/classes.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('sets ajoutés', added, '; bonus relus', updated, '; T0', {c: len(classes['t0'][c]['rows']) for c in T0})
print([ (s['n'], s['nf'], len(s['ids'])) for s in classes['sets'] if any(i in (16690, 16726, 226945, 226969) for i in s['ids'])])
