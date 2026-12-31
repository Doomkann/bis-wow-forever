"""Contrôle des emplacements du catalogue : une pièce doit être rangée là où elle se porte (items.json, champ s).
  python3 tools/slots_check.py            liste les erreurs (code de sortie 1 s'il y en a)
  python3 tools/slots_check.py --corriger retire les lignes fausses de catalog.json
merge_sources.py appelle clean() avant d'écrire le catalogue : une source qui se trompe d'emplacement ne passe plus.
"""
import json, os, sys, collections
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FITS = {'head': {'Head'}, 'neck': {'Neck'}, 'shoulder': {'Shoulder'}, 'back': {'Back'}, 'chest': {'Chest'}, 'wrist': {'Wrist'}, 'hands': {'Hands'}, 'waist': {'Waist'}, 'legs': {'Legs'}, 'feet': {'Feet'},
        'ring': {'Finger'}, 'trinket': {'Trinket'}, 'weapon': {'Two-Hand', 'One-Hand', 'Main Hand'}, 'offhand': {'Held In Off-hand', 'Off Hand', 'One-Hand'}, 
        'mh': {'One-Hand', 'Main Hand'}, 'oh': {'Held In Off-hand', 'Off Hand', 'One-Hand'}, '2h': {'Two-Hand'}, 'wand': {'Ranged'}, 'thrown': {'Ranged', 'Thrown'}, 'relic': {'Relic'}, 'ranged': {'Ranged', 'Thrown'}}
RANK = {'Cloth': 0, 'Leather': 1, 'Mail': 2, 'Plate': 3}
def wrong(catalog, items):
    by = {x['i']: x for x in items}
    for r in catalog:
        for k in ('i', 'ia'):
            x = by.get(r.get(k))
            if x and r['k'] in FITS and x.get('s', '') not in FITS[r['k']]: yield r, x; break
def clean(catalog, items):
    # un bouclier ou un objet tenu rangé en main droite va en main gauche ; le reste est retiré
    for r, x in list(wrong(catalog, items)):
        if r['k'] == 'mh' and x.get('s') in ('Off Hand', 'Held In Off-hand'): r['k'] = 'oh'; print('main gauche :', x['n'], r['s'])
    bad = {id(r) for r, _ in wrong(catalog, items)}
    kept = [r for r in catalog if id(r) not in bad]
    if bad: print('lignes retirées, mauvais emplacement :', len(bad))
    return kept
if __name__ == '__main__':
    items, catalog = json.load(open(R + '/items.json')), json.load(open(R + '/catalog.json')); classes = json.load(open(R + '/classes.json'))
    n = collections.Counter((x['n'], x.get('s') or 'pas un équipement', r['k']) for r, x in wrong(catalog, items))
    for (a, s, k), c in n.most_common(): print(f'{c:3} x {a} : {s}, rangé dans {k}')
    print(len(catalog), 'lignes contrôlées,', sum(n.values()), 'fausses')
    if '--corriger' in sys.argv and n:
        json.dump(clean(catalog, items), open(R + '/catalog.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    elif n: sys.exit(1)
