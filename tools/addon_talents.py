"""Arbres de talents de l'addon : addon/CompagnonForever/Talents.lua et media/talents_<classe>.tga, depuis talents.json et talents2.json.
  python3 tools/addon_talents.py      (à relancer quand les talents du site changent)
Une ligne par talent : { arbre, rangée, colonne, rang max, case de l'icône, nom, numéro du talent requis, description au rang max, sort, nœud, autre nom en jeu }
Sort et nœud viennent de tools/talents_ids.json (tables du jeu, même ordre que les talents du site) : l'addon reconnaît les talents par ces
identifiants, le nom ne sert qu'en secours. Un nom du site différent du nom du jeu est signalé.
"""
import json, os, unicodedata
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = os.path.join(R, 'addon', 'CompagnonForever')
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'
one, two = json.load(open(R + '/talents.json')), json.load(open(R + '/talents2.json'))
ids = json.load(open(R + '/tools/talents_ids.json'))
fold = lambda s: unicodedata.normalize('NFD', s.replace('œ', 'oe').replace('Œ', 'Oe')).encode('ascii', 'ignore').decode().lower()
out = ['-- Fichier généré par tools/addon_talents.py. Ne pas modifier à la main.', 'CompagnonForeverTalents = {']
for c, v in {'shaman': dict(one, sheet='talents.webp'), **two}.items():
    T = v['talents']; ix = {t['id']: i + 1 for i, t in enumerate(T)}
    out.append(c.upper() + '={ic={' + ','.join(map(str, v['icons'])) + '},t={')
    assert len(ids[c]) == len(T), c
    for t, (spell, node, game) in zip(T, ids[c]):
        other = '' if fold(game) == fold(t['n']) else ',' + q(game)
        if other: print('nom différent du jeu :', c, t['n'], '/', game)
        out.append('{%d,%d,%d,%d,%d,%s,%s,%s,%d,%d%s},' % (t['t'] + 1, t['r'] + 1, t['c'] + 1, t['m'], t['ic'], q(t['n']), ix.get(t.get('req')) or 0, q(t.get('dm') or t.get('d1') or ''), spell, node, other))
    out.append('}},')
    im = Image.new('RGB', (512, 256)); im.paste(Image.open(os.path.join(R, v['sheet'])).convert('RGB'), (0, 0)); im.save(f'{A}/media/talents_{c}.tga')
open(A + '/Talents.lua', 'w').write('\n'.join(out) + '\n}\n'); print('Talents.lua', os.path.getsize(A + '/Talents.lua') // 1024, 'Ko')
