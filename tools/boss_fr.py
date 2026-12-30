"""Met les noms des boss en français sur le site (et donc dans l'addon), d'après tools/boss_fr.json.

- items.json : champ d[1] (nom du boss affiché avec le butin) ;
- classes.json : lignes « boss » du T0, et textes ;
- strats.json : nom de chaque boss (le nom anglais, celui du jeu, est gardé dans « en » pour les boss de WoW Forever
  qui n'ont pas de nom français officiel) et textes des stratégies ;
- crafts.json, patchnotes.json, index.html : textes.

Un nom suivi de « 's » (nom d'objet anglais, comme Bandalar's Grasp) n'est pas touché.
Usage : python3 tools/boss_fr.py [--dry]
"""
import json, os, re, sys

ROOT = os.path.join(os.path.dirname(__file__), '..')
M = json.load(open(os.path.join(ROOT, 'tools', 'boss_fr.json'), encoding='utf-8'))
FR = dict(M['officiels']); FR.update(M['forever'])
FR = {k: v for k, v in FR.items() if v and v != k}
FOREVER = set(M['forever'])
DRY = '--dry' in sys.argv
PAT = re.compile(r"(?<![\w-])(" + '|'.join(re.escape(k) for k in sorted(FR, key=len, reverse=True)) + r")(?![\w’-]|\\?'s\b| Must Die)")
count = {}


def tr(s):
    def rep(m):
        count[m.group(1)] = count.get(m.group(1), 0) + 1
        return FR[m.group(1)]
    return PAT.sub(rep, s)


SKIP = {'id', 'url', 'src', 'img', 'en', 'i', 'k', 'g', 'vid', 'source'}


def walk(v, key=None):
    if isinstance(v, dict): return {k: (x if k in SKIP else walk(x, k)) for k, x in v.items()}
    if isinstance(v, list): return [walk(x, key) for x in v]
    if isinstance(v, str): return tr(v)
    return v


def save(name, data, compact=True, indent=None):
    if DRY: return
    with open(os.path.join(ROOT, name), 'w', encoding='utf-8') as f:
        if compact: json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
        else: json.dump(data, f, ensure_ascii=False, indent=indent)


def load(name): return json.load(open(os.path.join(ROOT, name), encoding='utf-8'))


# items.json : nom du boss du butin
items = load('items.json'); n = 0
for it in items:
    d = it.get('d')
    if d and d[0] in FR and d[1] != FR[d[0]]: d[1] = FR[d[0]]; n += 1
save('items.json', items); print('items.json :', n, 'noms de boss traduits')

# strats.json : nom du boss (anglais gardé dans « en ») et textes
st = load('strats.json')
for R in st['raids']:
    for B in R['b']:
        en = B.get('en') or B['n']
        fr = tr(B['n'])
        if fr != B['n']: B['en'] = re.sub(r' \(et [^)]*\)$', '', en)
st = {k: (walk(v) if k == 'raids' else v) for k, v in st.items()}
save('strats.json', st)

for name, compact, indent in (('classes.json', True, None), ('crafts.json', True, None), ('patchnotes.json', False, 1)):
    save(name, walk(load(name)), compact, indent)

# index.html : textes (T0, guides), hors code
html = open(os.path.join(ROOT, 'index.html'), encoding='utf-8').read()
out = tr(html)
if not DRY: open(os.path.join(ROOT, 'index.html'), 'w', encoding='utf-8').write(out)
print('remplacements :', sum(count.values()))
for k, v in sorted(count.items(), key=lambda x: -x[1]): print(f'  {v:3}  {k} -> {FR[k]}')
