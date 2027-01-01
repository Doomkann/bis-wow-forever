"""Consommables de raid : addon/CompagnonForever/ConsoData.lua, depuis tools/consos/consos.json.
  python3 tools/addon_consos.py
  python3 tools/addon_consos.py lire DIR   (refait consos.json : DIR contient spec.json, les guides de classe de wowtbc.gg (champ specData de chaque
     page-data), enh.json (une page-data complète, pour consumablesData), et les tables DB2 de wago.tools, produit « wowf » : ItemSparseenUS.csv,
     ItemSparsefrFR.csv, SpellEffect.csv, SpellReagents.csv, SkillLineAbility.csv)
Par spé : les consommables « meilleurs » puis les « autres » du guide ; pour chacun la durée, la recette et ses composants."""
import collections, csv, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); J = R + '/tools/consos/consos.json'
sys.path.insert(0, R + '/tools')
CAT = {'Food': 'food', 'Flask': 'flask', 'Potion': 'potion', 'Weapon': 'weapon', 'misc': 'misc'}
# utiles à tout le monde, proposés à zéro
ALL = ['Major Healing Potion', 'Heavy Runecloth Bandage', 'Greater Fire Protection Potion', 'Greater Frost Protection Potion', 'Greater Nature Protection Potion', 'Greater Shadow Protection Potion', 'Greater Arcane Protection Potion', 'Free Action Potion', 'Limited Invulnerability Potion', 'Restorative Potion']
CLASSE = {'Major Spellstone', 'Major Firestone', 'Mana Ruby'}   # créés par la classe elle-même : rien à préparer
VENDOR = {'Crystal Vial', 'Leaded Vial', 'Empty Vial', 'Imbued Vial', 'Soothing Spices', 'Hot Spices', 'Mild Spices', 'Refreshing Spring Water', 'Shiny Red Apple', 'Instant Poison VI', 'Deadly Poison V'}
LINES = {'171', '333', '164', '185', '197', '202', '129', '165'}
if sys.argv[1:2] == ['lire']:
    from talent_builds import SPEC
    d = sys.argv[2]; rd = lambda n: csv.DictReader(open(f'{d}/{n}.csv', encoding='utf-8'))
    spec = json.load(open(d + '/spec.json')); cons = {}
    for x in json.load(open(d + '/enh.json'))['result']['pageContext']['consumablesData']: cons.setdefault(x['name'], x)
    it = {r['ID']: r for r in rd('ItemSparseenUS')}; fr = {r['ID']: r['Display_lang'].replace('’', "'").replace('\xa0', ' ') for r in rd('ItemSparsefrFR')}
    mk = collections.defaultdict(list); [mk[r['EffectItemType']].append((r['SpellID'], int(float(r['EffectBasePointsF'])))) for r in rd('SpellEffect') if r['Effect'] in ('24', '157')]
    rg = {r['SpellID']: [(r[f'Reagent_{i}'], int(r[f'ReagentCount_{i}'])) for i in range(8) if r[f'Reagent_{i}'] != '0'] for r in rd('SpellReagents')}
    sl = {}; [sl.__setitem__(r['Spell'], r['SkillLine']) for r in rd('SkillLineAbility') if r['SkillLine'] in LINES]
    items, mats, specs = {}, {}, {}
    def mat(i):
        r = it[i]; n = r['Display_lang']; mats[i] = {'en': n, 'fr': fr.get(i) or n}
        if n in VENDOR: mats[i]['v'] = round(int(r['BuyPrice']) / max(1, int(r.get('VendorStackCount') or 1)))
    def add(n, cat):
        x = cons.get(n); assert x, n
        i = str(x['id'])
        if i in items: return i
        if 'Elixir' in x['type'] or (cat == 'flask' and not n.startswith('Flask')): cat = 'elixir'
        u = x.get('use') or ''; ds = [int(a) * (60 if b.startswith('h') else 1) for a, b in re.findall(r'(\d+) (hr|hour|min)', u)]
        o = {'en': n, 'fr': fr.get(i) or n, 'c': cat, 'd': max(ds) if ds else 0}
        rec = [(s, max(1, q)) for s, q in mk.get(i, []) if s in sl and rg.get(s)]
        if rec: s, q = rec[0]; o.update(s=int(s), l=int(sl[s]), y=q, r=rg[s]); [mat(a) for a, _ in rg[s]]
        else:
            o['o'] = 'v' if n in VENDOR else 'q' if x.get('source_type') == 'Quest' else 'b'
            mat(i)
        items[i] = o; return i
    for sp, slug in SPEC.items():
        v, l, seen = spec[slug], [], set()
        for tier, pre in ((1, 'best'), (0, '')):
            for k, c in CAT.items():
                key = (pre + k) if pre else k.lower()
                if k == 'misc': key = 'misc' if tier else None
                for t in (v.get(key) or []) if key else []:
                    for j, n in enumerate(re.findall(r'"consume": "([^"]+)"', t)):
                        if n in CLASSE or n in seen: continue
                        seen.add(n); l.append([add(n, c), 1 if tier and j == 0 else 0])
        specs[sp] = l
    al = [add(n, 'surv') for n in ALL if n in cons]; print('absents :', [n for n in ALL if n not in cons])
    os.makedirs(os.path.dirname(J), exist_ok=True); json.dump({'items': items, 'mats': mats, 'specs': specs, 'all': al}, open(J, 'w'), ensure_ascii=False, indent=0)
D = json.load(open(J)); q = lambda t: '"' + t.replace('\\', '\\\\').replace('"', '\\"') + '"'
o = ['-- Généré par tools/addon_consos.py : consommables de raid par spé (guides de wowtbc.gg), recettes et composants (tables de WoW Forever). Ne pas modifier à la main.',
     '-- items : [objet] = { fr, en, catégorie, durée en minutes, origine (q quête, b butin, v marchand), sort de la recette, métier, quantité produite, { composant, nombre, … } }',
     'CompagnonForeverConsos = { items = {']
for i, x in D['items'].items():
    o.append(f"[{i}]={{{q(x['fr'])},{q(x['en'])},{q(x['c'])},{x['d']},{q(x.get('o', ''))}" + (f",{x['s']},{x['l']},{x['y']},{{{','.join(f'{a},{b}' for a, b in x['r'])}}}" if 's' in x else '') + '},')
o.append('}, mats = {'); o += [f"[{i}]={{{q(x['fr'])},{q(x['en'])}{',' + str(x['v']) if 'v' in x else ''}}}," for i, x in D['mats'].items()]
o.append('}, specs = {'); o += [sp + '={' + ','.join(f'{{{i},{t}}}' for i, t in l) + '},' for sp, l in D['specs'].items()]
o.append('}, all = {' + ','.join(D['all']) + '} }')
f = R + '/addon/CompagnonForever/ConsoData.lua'; open(f, 'w', encoding='utf-8').write('\n'.join(o) + '\n'); print(len(D['items']), 'consommables,', len(D['mats']), 'composants,', len(D['specs']), 'spés,', os.path.getsize(f) // 1024, 'Ko')
