"""Arbres de talents de l'addon : addon/CompagnonForever/Talents.lua et media/talents_<classe>.tga, depuis talents.json et talents2.json.
  python3 tools/addon_talents.py      (à relancer quand les talents du site changent)
Une ligne par talent : { arbre, rangée, colonne, rang max, case de l'icône, nom, numéro du talent requis, description au rang max }
"""
import json, os
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = os.path.join(R, 'addon', 'CompagnonForever')
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'
one, two = json.load(open(R + '/talents.json')), json.load(open(R + '/talents2.json'))
out = ['-- Fichier généré par tools/addon_talents.py. Ne pas modifier à la main.', 'CompagnonForeverTalents = {']
for c, v in {'shaman': dict(one, sheet='talents.webp'), **two}.items():
    T = v['talents']; ix = {t['id']: i + 1 for i, t in enumerate(T)}
    out.append(c.upper() + '={ic={' + ','.join(map(str, v['icons'])) + '},t={')
    for t in T:
        out.append('{%d,%d,%d,%d,%d,%s,%s,%s},' % (t['t'] + 1, t['r'] + 1, t['c'] + 1, t['m'], t['ic'], q(t['n']), ix.get(t.get('req')) or 0, q(t.get('dm') or t.get('d1') or '')))
    out.append('}},')
    im = Image.new('RGB', (512, 256)); im.paste(Image.open(os.path.join(R, v['sheet'])).convert('RGB'), (0, 0)); im.save(f'{A}/media/talents_{c}.tga')
open(A + '/Talents.lua', 'w').write('\n'.join(out) + '\n}\n'); print('Talents.lua', os.path.getsize(A + '/Talents.lua') // 1024, 'Ko')
