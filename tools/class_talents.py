"""Talents d'une classe de WoW Forever en français, d'après le calculateur de wowtbc.gg, et planche d'icônes talents-<classe>.webp.
Utilisé par warlock_talents.py et mage_talents.py : build(classe, FR, arbres, icônes des arbres, talent de toucher)."""
import json, re, os, urllib.request
from PIL import Image
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NUM = re.compile(r'\d+(?:\.\d+)?')
fr_num = lambda s: s.replace('.', ',')
def build(cls, FR, TREES, TREE_FR, tree_icons, hit_id=None, src=None):
    src = src or f'/tmp/wtbc_tal_{cls}.json'
    data = json.load(open(src))['result']['pageContext']['talentData']
    out, icons = [], []
    for x in data:
        i = int(x['id']); name, tpl = FR[i]
        ranks = int(x['total_ranks'])
        if 'value' in x and ranks > 1:
            ds = []
            for v in x['value']:
                nums = [fr_num(n) for n in NUM.findall(v)]
                need = len(set(re.findall(r'\{(\d+)\}', tpl)))
                assert need == len(nums), (i, need, nums)
                ds.append(tpl.format(*nums))
        elif 'value' in x and '{' in tpl:
            ds = [tpl.format(*[fr_num(n) for n in NUM.findall(x['value'][0])])]
        else:
            ds = [tpl]
        r = {'t': TREES[x['tree']], 'r': int(x['row'][1:]) - 1, 'c': int(x['column'][1:]) - 1, 'm': ranks, 'id': i, 'n': name, 'd1': ds[0], 'dm': ds[-1], 'ds': ds, 'ic': len(icons)}
        if x.get('pre_req'): r['req'] = int(x['pre_req'])
        if i == hit_id:  # talent de toucher des sorts : 1 point de % par rang (ou selon le texte)
            r['hit'] = [float(NUM.findall(v)[0]) for v in x['value']]
        icons.append(x['icon']); out.append(r)
    first = len(icons); icons += tree_icons
    CACHE = os.environ.get('ICON_CACHE', '/tmp/icons'); os.makedirs(CACHE, exist_ok=True)
    COLS, CELL = 10, 32
    sheet = Image.new('RGB', (COLS * CELL, ((len(icons) + COLS - 1) // COLS) * CELL), (11, 14, 19))
    for k, n in enumerate(icons):
        fn = f'{CACHE}/{n}.jpg'
        if not (os.path.exists(fn) and os.path.getsize(fn) > 200):
            open(fn, 'wb').write(urllib.request.urlopen(urllib.request.Request(f'https://wow.zamimg.com/images/wow/icons/medium/{n}.jpg', headers={'User-Agent': 'Mozilla/5.0'}), timeout=25).read())
        sheet.paste(Image.open(fn).convert('RGB').resize((CELL, CELL), Image.LANCZOS), ((k % COLS) * CELL, (k // COLS) * CELL))
    sheet.save(f'{REPO}/talents-{cls}.webp', 'WEBP', quality=88, method=6)
    t2 = json.load(open(f'{REPO}/talents2.json'))
    t2[cls] = {'trees': TREE_FR, 'icons': [first, first + 1, first + 2], 'talents': out, 'sheet': f'talents-{cls}.webp'}
    json.dump(t2, open(f'{REPO}/talents2.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(cls, len(out), 'talents ; icônes', len(icons), '; planche', sheet.size)
