"""Version anglaise de l'addon : addon/CompagnonForever/English.lua, depuis tools/english/ et les noms officiels anglais.
  python3 tools/addon_english.py          (après addon_data.js, addon_strat.py et addon_talents.py ; signale tout texte sans traduction)
  python3 tools/addon_english.py talents  (relit d'abord les talents anglais sur wowtbc.gg, dans tools/english/talents.json)
- ui.txt : textes de l'interface, « français⇒anglais » (le texte exact du code Lua, espaces compris). Dans le code, ces textes sont entre Tr"…".
- data.txt, sources.txt : textes de Data.lua ; aide.txt : l'aide ; strat*.en.json : les stratégies.
Les noms de boss viennent de tools/boss_fr.json et d'items.json (champ d)."""
import glob, json, os, re, sys, urllib.request
from lupa import lua51
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = R + '/addon/CompagnonForever/'; E = R + '/tools/english/'
CLS = ['shaman', 'warrior', 'rogue', 'druid', 'hunter', 'priest', 'paladin', 'warlock', 'mage']
if 'talents' in sys.argv[1:]:
    T = dict(json.load(open(R + '/talents2.json')), shaman=json.load(open(R + '/talents.json'))); out = {}
    TREE = {'shaman': ['Elemental', 'Enhancement', 'Restoration'], 'warrior': ['Arms', 'Fury', 'Protection'], 'rogue': ['Assassination', 'Combat', 'Subtlety'], 'druid': ['Balance', 'Feral Combat', 'Restoration'],
            'hunter': ['Beast Mastery', 'Marksmanship', 'Survival'], 'priest': ['Discipline', 'Holy', 'Shadow'], 'paladin': ['Holy', 'Protection', 'Retribution'], 'warlock': ['Affliction', 'Demonology', 'Destruction'], 'mage': ['Arcane', 'Fire', 'Frost']}
    for c in CLS:
        url = f'https://wowtbc.gg/page-data/warcraftforever/talent-calculator/{c}/page-data.json'
        d = json.load(urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 CompagnonForever'}), timeout=30))['result']['pageContext']['talentData']
        pos = {(TREE[c].index(x['tree']), int(x['row'][1:]) - 1, int(x['column'][1:]) - 1): x for x in d}
        out[c] = []
        for t in T[c]['talents']:
            x = pos[t['t'], t['r'], t['c']]; assert int(x['total_ranks']) == t['m'], (c, t['n'], x['name'])
            v = x.get('value') or x.get('description') or ''; out[c].append([x['name'], (v[-1] if isinstance(v, list) else v).strip()])
    json.dump(out, open(E + 'talents.json', 'w'), ensure_ascii=False, indent=0)
def pairs(f):
    o = {}
    for l in open(E + f, encoding='utf-8').read().split('\n'):
        if '⇒' in l: a, b = l.split('⇒', 1); assert a not in o, a; o[a] = b
    return o
L = lua51.LuaRuntime()
for f in ('Data', 'Strats'): L.execute(open(A + f + '.lua', encoding='utf-8').read())
D, S = L.globals().CompagnonForeverData, L.globals().CompagnonForeverStrats
ui, tal = pairs('ui.txt'), json.load(open(E + 'talents.json'))
unesc = lambda s: s.replace('\\n', '\n').replace('\\\\', '\\')
s = {unesc(a): unesc(b) for a, b in ui.items()}; miss = []
def add(a, b):
    if a != b: assert s.get(a, b) == b, (a, s[a], b); s[a] = b
names = {n for l in tal.values() for n, _ in l}
for a, b in pairs('data.txt').items():
    for n in re.findall(r'\[([^\]]+)\]', b):
        if n not in names: miss.append('talent inconnu : ' + n)
    add(re.sub(r'\[([^\]]+)\]', r'\1', a), re.sub(r'\[([^\]]+)\]', r'\1', b))
for f in sorted(glob.glob(E + 'strat*.en.json')):
    for a, b in json.load(open(f)).items(): s.setdefault(a, re.sub(r' ([:;!?])(?= |$)', r'\1', b))
# boss
boss = {}
for x in json.load(open(R + '/items.json')):
    if 'd' in x: boss[x['d'][1]] = x['d'][0]
for v in json.load(open(R + '/tools/boss_fr.json')).values():
    if isinstance(v, dict):
        for e, f in v.items(): boss[f] = e
# sources des pièces
src, SRC = {}, pairs('sources.txt')
def part(p):
    if p in SRC: return SRC[p]
    if p in boss: return boss[p]
    m = re.match(r'^Quête « (.*) »(.*)$', p)
    if m: return f'Quest "{m[1]}"{m[2]}'
    m = re.match(r'^Réputation (.*)$', p)
    if m: return m[1] + ' reputation'
    m = re.match(r'^Monstre rare(.*)$', p)
    if m: return 'Rare mob' + m[1]
    m = re.match(r'^[Vv]endu par (.*)$', p)
    if m: return 'Sold by ' + m[1]
    return p
for _, it in D['items'].items():
    p = re.sub(r' \(\d[\d,]* %\)$', '', it[4] or '')
    e = part(p) if p in SRC or p.startswith('Quête') else ', '.join(part(x) for x in p.split(', '))
    if e != p: src[p] = e
    if re.search(r'[éèêàùçôîûÉÈ«»]| (de|du|des|le|la|les|et|par) ', e) and not re.search(r"Ras Frostwhisper|Marduk|Gri'lek", e): miss.append('source : ' + e)
def walk(t, path=''):
    for k, v in t.items():
        if isinstance(v, str): yield path + '.' + str(k), v
        elif hasattr(v, 'items'): yield from walk(v, path + '.' + str(k))
pop = re.compile(r'^(?:(\d+) des|La moitié des) (\d+) (\S+) du top')
PL = {'chamans': 'shamans', 'druides': 'druids', 'mages': 'mages', 'paladins': 'paladins', 'prêtres': 'priests', 'voleurs': 'rogues', 'guerriers': 'warriors'}
for sec in ('slots', 'classes', 'lists', 'specs', 'strats', 'raids'):
    for p, v in walk(D[sec], sec):
        if v in s or v == '': continue
        if v in boss: add(v, boss[v]); continue
        m = pop.match(v)
        if m: add(v, f"{m[1] or 'Half'} of the {m[2]} {PL[m[3]]} in the honorable-kill top play this build or a close one."); continue
        if re.search(r'\.t\.\d+\.6$|\.(url|c|h|read|src|role|m\.\d)$', p) or not re.search('[À-ÿ«]| de | du | et ', v): continue
        miss.append(p + ' : ' + v)
for p, v in walk(S):
    if v not in s and re.search(r"[À-ÿ«]| (de|du|et|le|la|les|dans|sur) ", v): miss.append('strat : ' + v)
for f, e in boss.items():
    if f in s: continue
    if f in open(A + 'GuildUI.lua', encoding='utf-8').read(): s[f] = e
# textes Tr"…" du code
for f in glob.glob(A + '*.lua'):
    if f.endswith(('English.lua', 'Data.lua', 'Strats.lua', 'Talents.lua', 'RotaData.lua', 'RecettesData.lua', 'ConsoData.lua')): continue
    for t in re.findall(r'\bTr"((?:\\.|[^"\\])*)"', open(f, encoding='utf-8').read()):
        if t not in ui: miss.append(os.path.basename(f) + ' : ' + t)
aide, cur = {}, None
for l in open(E + 'aide.txt', encoding='utf-8').read().split('\n'):
    if l.startswith('=== '): cur = l[4:]; aide[cur] = []
    elif cur: aide[cur].append(l)
q = lambda t: '"' + t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
o = ['-- Généré par tools/addon_english.py (textes dans tools/english). Ne pas modifier à la main.', 'CompagnonForeverEnglish = {', 'ui = {']
o += [f'[{q(a)}]={q(b)},' for a, b in s.items()]
o += ['},', 'src = {'] + [f'[{q(a)}]={q(b)},' for a, b in sorted(src.items())] + ['},', 'help = {'] + [f"{k}={q(chr(10).join(v).strip())}," for k, v in aide.items()] + ['},', 'tal = {']
for c in CLS: o.append(c.upper() + '={' + ','.join('{%s,%s}' % (q(n), q(d)) for n, d in tal[c]) + '},')
open(A + 'English.lua', 'w', encoding='utf-8').write('\n'.join(o) + '\n} }\n')
print('English.lua', os.path.getsize(A + 'English.lua') // 1024, 'Ko ;', len(s), 'textes,', len(src), 'sources ; sans traduction :', len(miss)); [print('  ', m[:200]) for m in miss]
