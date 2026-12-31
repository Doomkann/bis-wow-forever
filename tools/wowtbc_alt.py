"""Pièces de remplacement des listes T1 (phase 1) de wowtbc.gg, avec leur écart à la pièce n° 1, dans sources/wowtbc_alt.json.
Lu par tools/addon_suit.js pour les pièces « intéressantes » des Smart SR. Appelé par merge_sources.py ; seul : python3 tools/wowtbc_alt.py
(pages lues dans $WTBC_DIR ou /tmp/wtbc, téléchargées par fetch_sources.sh)"""
import json, os, re, datetime
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WDIR = os.environ.get('WTBC_DIR', '/tmp/wtbc')
src = open(f'{REPO}/tools/merge_sources.py', encoding='utf-8').read()
WTBC = eval(re.search(r'^WTBC = (\{.*?\})', src, re.S | re.M)[1])
out = {}
for sp, slug in WTBC.items():
    f = f'{WDIR}/{slug}.json'
    if not os.path.exists(f): continue
    best = {}
    for arr in json.load(open(f))['result']['pageContext']['bisList'].get('t1', {'gear': {}})['gear'].values():
        for e in arr:
            if e.get('alternative'): best[e['id']] = max(best.get(e['id'], -99), e.get('delta') or 0)
    out[sp] = sorted(best.items(), key=lambda x: (-x[1], x[0]))
if len(out) == len(WTBC):
    json.dump({'source': 'https://wowtbc.gg/warcraftforever/bis-list/', 'read': datetime.date.today().isoformat(), 'specs': out}, open(f'{REPO}/sources/wowtbc_alt.json', 'w'), separators=(',', ':'))
print('remplacements wowtbc.gg :', sum(map(len, out.values())), 'pour', len(out), 'spés', '' if len(out) == len(WTBC) else '(incomplet, fichier gardé)')
