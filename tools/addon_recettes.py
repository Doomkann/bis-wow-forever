"""Toutes les recettes de chaque métier (identifiants de sorts) : addon/CompagnonForever/RecettesData.lua.
  python3 tools/addon_recettes.py DIR    (DIR : tables DB2 de wago.tools, produit « wowf » : SkillLineAbility.csv, SpellEffect.csv, SpellNameenUS.csv, Item.csv,
                                          SpellEquippedItems.csv ;
                                          https://wago.tools/db2/SpellEffect/csv?build=…)
L'addon demande au jeu, recette par recette, si le joueur la connaît (IsPlayerSpell) : pas besoin d'ouvrir la fenêtre du métier.
Contrôle : 507 recettes de forge, comme C_TradeSkillUI.GetAllRecipeIDs en jeu (DisasterZoneForever, PR 14)."""
import collections, csv, os, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); d = sys.argv[1]; rd = lambda n: csv.DictReader(open(f'{d}/{n}.csv', encoding='utf-8'))
LINES = [333, 171, 164, 165, 197, 202, 185, 129]
MAKE = {24, 53, 54, 92, 157, 288}   # crée un objet, pose un enchantement
ef = collections.defaultdict(set); [ef[int(r['SpellID'])].add(int(r['Effect'])) for r in rd('SpellEffect')]
named = {int(r['ID']) for r in rd('SpellNameenUS') if r['Name_lang']}
by = collections.defaultdict(set)
for r in rd('SkillLineAbility'):
    i = int(r['Spell'])
    if int(r['SkillLine']) in LINES and i in named and ef[i] & MAKE: by[int(r['SkillLine'])].add(i)
# type de chaque recette, une lettre (titres : K.CATS dans Metiers.lua). Enchantement : emplacement visé ; le reste : objet fabriqué
item = {int(r['ID']): (int(r['ClassID']), int(r['SubclassID']), int(r['InventoryType'])) for r in rd('Item')}
made = {}; [made.setdefault(int(r['SpellID']), int(r['EffectItemType'])) for r in rd('SpellEffect') if int(r['EffectItemType'])]
equip = {int(r['SpellID']): (int(r['EquippedItemClass']), int(r['EquippedItemInvTypes']), int(r['EquippedItemSubclass'])) for r in rd('SpellEquippedItems')}
SLOT = {1: 'h', 3: 'e', 4: 'v', 5: 't', 20: 't', 6: 'c', 7: 'j', 8: 'p', 9: 'b', 10: 'g', 16: 'k', 11: 'r', 2: 'r', 12: 'r', 14: 's', 23: 's', 19: 'v'}   # type d'emplacement du jeu -> lettre
TWO = 1 << 1 | 1 << 5 | 1 << 6 | 1 << 8 | 1 << 10   # haches, masses, armes d'hast, épées à deux mains, bâtons
def kind(i):
    if ef[i] & {53, 54, 92} and i in equip:
        c, inv, sub = equip[i]
        if c == 2: return 'd' if sub and not sub & ~TWO or inv == 1 << 17 else 'a'
        if sub == 1 << 6: return 's'
        for k, v in SLOT.items():
            if inv & 1 << k: return v
    c, sub, inv = item.get(made.get(i, 0), (-1, 0, 0))
    if c == 2: return 'w' if sub == 19 else 'd' if 1 << sub & TWO else 'a'
    if c == 4: return SLOT.get(inv, 'z')
    if c == 0: return {1: 'P', 2: 'E', 3: 'F', 5: 'N', 7: 'B'}.get(sub, 'U')
    return {1: 'S', 6: 'M', 7: 'C', 5: 'C', 3: 'C', 11: 'S'}.get(c, 'z')
def b36(n):
    s = ''
    while True:
        n, k = divmod(n, 36); s = '0123456789abcdefghijklmnopqrstuvwxyz'[k] + s
        if not n: return s
def pack(l): return '.'.join(b36(b - a) for a, b in zip([0] + l, l))
o = ['-- Généré par tools/addon_recettes.py : recettes de chaque métier, identifiants triés, écarts en base 36. Ne pas modifier à la main.', 'CompagnonForeverRecettes = {']
for k in LINES: o.append(f'[{k}]="{pack(sorted(by[k]))}",')
o.append('}'); o.append('CompagnonForeverRecettesType = {')
for k in LINES: o.append(f'[{k}]="{"".join(kind(i) for i in sorted(by[k]))}",')
f = R + '/addon/CompagnonForever/RecettesData.lua'; open(f, 'w', encoding='utf-8').write('\n'.join(o) + '\n}\n')
print({k: len(by[k]) for k in LINES}, os.path.getsize(f) // 1024, 'Ko')
if 'voir' in sys.argv:
    en = {int(r['ID']): r['Name_lang'] for r in rd('SpellNameenUS')}
    for k in LINES:
        g = collections.defaultdict(list); [g[kind(i)].append(en[i]) for i in sorted(by[k])]
        print(k, {c: len(v) for c, v in g.items()}); [print('   ', c, v[:6]) for c, v in g.items()]
