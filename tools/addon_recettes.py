"""Toutes les recettes de chaque métier (identifiants de sorts) : addon/CompagnonForever/RecettesData.lua.
  python3 tools/addon_recettes.py DIR    (DIR : tables DB2 de wago.tools, produit « wowf » : SkillLineAbility.csv, SpellEffect.csv, SpellNameenUS.csv ;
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
def b36(n):
    s = ''
    while True:
        n, k = divmod(n, 36); s = '0123456789abcdefghijklmnopqrstuvwxyz'[k] + s
        if not n: return s
def pack(l): return '.'.join(b36(b - a) for a, b in zip([0] + l, l))
o = ['-- Généré par tools/addon_recettes.py : recettes de chaque métier, identifiants triés, écarts en base 36. Ne pas modifier à la main.', 'CompagnonForeverRecettes = {']
for k in LINES: o.append(f'[{k}]="{pack(sorted(by[k]))}",')
f = R + '/addon/CompagnonForever/RecettesData.lua'; open(f, 'w', encoding='utf-8').write('\n'.join(o) + '\n}\n')
print({k: len(by[k]) for k in LINES}, os.path.getsize(f) // 1024, 'Ko')
