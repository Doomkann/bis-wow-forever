"""Thème clair : relit la feuille de style d'index.html et écrit, entre les repères /* thème clair (généré) */,
les règles :root[data-theme="light"] qui remplacent chaque couleur écrite en dur ou chaque variable de couleur.
- couleurs neutres (peu saturées) : clarté inversée, teinte gardée ;
- couleurs vives utilisées comme texte ou filet : assombries pour rester lisibles sur fond clair ;
- couleurs vives en fond : gardées (boutons, pastilles), sauf les voiles transparents, éclaircis ;
- infobulles (.tip, .tt…) : laissées sombres, comme en jeu.
Seule la dernière déclaration de chaque (sélecteur, propriété) compte : une règle déjà passée en variable n'est pas recopiée.
Usage : python3 tools/light_theme.py"""
import re, os, colorsys
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.join(REPO, 'index.html')
html = open(P, encoding='utf-8').read()
A, B = '/* thème clair (généré) */', '/* fin du thème clair (généré) */'
a0 = html.index('<style>') + len('<style>')
if A in html: css = html[a0:html.index(A)] + html[html.index(B) + len(B):html.index('</style>')]
else: css = html[a0:html.index('</style>')]
css_nc = re.sub(r'/\*.*?\*/', '', css, flags=re.S)

COL = re.compile(r'#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)')
def parse(c):
    c = c.strip()
    if c.startswith('#'):
        h = c[1:]
        if len(h) in (3, 4): h = ''.join(x * 2 for x in h)
        r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)); a = int(h[6:8], 16) / 255 if len(h) == 8 else 1
        return r, g, b, a
    nums = re.findall(r'[\d.]+%?', c)
    v = [float(n[:-1]) / 100 if n.endswith('%') else float(n) for n in nums]
    r, g, b = (x / 255 for x in v[:3]); a = v[3] if len(v) > 3 else 1
    return r, g, b, a
def fmt(r, g, b, a):
    r, g, b = (max(0, min(255, round(x * 255))) for x in (r, g, b))
    return f'#{r:02x}{g:02x}{b:02x}' if a >= 0.999 else f'rgb({r} {g} {b} / {round(a, 3)})'
def lum(r, g, b): return 0.2126 * r + 0.7152 * g + 0.0722 * b
TEXT_PROPS = ('color', 'border', 'outline', 'text-decoration', 'caret', 'fill', 'stroke', 'column-rule')
def mapc(c, prop):
    r, g, b, a = parse(c)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    is_text = prop.startswith(TEXT_PROPS) or prop.startswith('--') and False
    if s < 0.28 or l < 0.12:  # neutre : on inverse la clarté
        nl = 1 - l
        if 'shadow' in prop: return fmt(0, 0, 0, min(a, 0.18))  # ombres : légères en clair
        if a < 0.999 and not is_text: return fmt(*colorsys.hls_to_rgb(h, nl, s), a)
        return fmt(*colorsys.hls_to_rgb(h, nl, s), a)
    # couleur vive
    if is_text or prop == 'background-clip':
        nl = min(l, 0.36 if lum(r, g, b) > 0.5 else 0.42)
        return fmt(*colorsys.hls_to_rgb(h, nl, min(1, s * 1.05)), a)
    if a < 0.5: return fmt(r, g, b, a)          # voile coloré léger : gardé
    return fmt(r, g, b, a)                       # fond vif (bouton, pastille) : gardé
SKIP = re.compile(r'\.tip\b|#tip\b|\.tt\b|tooltip|data-theme')

# découpe en règles, @media compris (un niveau)
out_rules = []  # (media, selector, prop, value, order)
order = 0
def walk(block, media):
    global order
    i = 0
    while i < len(block):
        j = block.find('{', i)
        if j < 0: break
        head = block[i:j].strip()
        if head.startswith('@media') or head.startswith('@supports'):
            depth, k = 1, j + 1
            while depth and k < len(block):
                depth += {'{': 1, '}': -1}.get(block[k], 0); k += 1
            walk(block[j + 1:k - 1], head); i = k; continue
        if head.startswith('@'):
            depth, k = 1, j + 1
            while depth and k < len(block):
                depth += {'{': 1, '}': -1}.get(block[k], 0); k += 1
            i = k; continue
        k = block.find('}', j)
        body = block[j + 1:k]
        for decl in body.split(';'):
            if ':' not in decl: continue
            p, v = decl.split(':', 1); p = p.strip().lower(); v = v.strip()
            order += 1
            out_rules.append((media, head, p, v, order))
        i = k + 1
walk(css_nc, '')
last = {}
for m, sel, p, v, o in out_rules:
    for s in sel.split(','):
        last[(m, ' '.join(s.split()), p)] = (v, o)
def vivid_bg(v):
    if re.search(r'var\(--(gold|cc|tab|accent|bnet|bnet-d|q[234]|green|enh|resto|elem)\b', v): return True
    for c in COL.findall(v):
        r, g, b, a = parse(c); h, l, s_ = colorsys.rgb_to_hls(r, g, b)
        if a >= 0.5 and s_ >= 0.28 and l >= 0.12: return True
    return False
bg_of = {}
for (m, s, p), (v, o) in last.items():
    if p in ('background', 'background-color'): bg_of[(m, s)] = v
COLOR_PROPS = re.compile(r'^(color|background(-[a-z]+)?|border(-[a-z]+)*|box-shadow|outline(-[a-z]+)?|fill|stroke|text-decoration(-[a-z]+)?|accent-color|caret-color|text-shadow|column-rule(-[a-z]+)?)$')
emit = {}
for (m, s, p), (v, o) in last.items():
    if SKIP.search(s) or p in ('--font-display', '--font-body'): continue
    is_var = p.startswith('--')
    if not is_var and not COLOR_PROPS.match(p): continue
    if is_var and not COL.search(v): continue
    if s.startswith(':root'): sel2 = ':root[data-theme="light"]' + s[5:]
    elif s == 'html': sel2 = ':root[data-theme="light"]'
    else: sel2 = f':root[data-theme="light"] {s}'
    nv = v
    if is_var:
        kind = 'color' if p in ('--ink', '--muted', '--gold', '--q2', '--q3', '--q4', '--green', '--good', '--warn') else 'background'
        if p in ('--enh', '--resto', '--elem', '--accent', '--bnet', '--bnet-d', '--cc', '--tab', '--tip', '--tip-edge', '--qc'): continue
        nv = COL.sub(lambda mm: mapc(mm.group(0), kind), v)
        if nv == v: continue
    elif p == 'color' and vivid_bg(bg_of.get((m, s), '')):
        pass  # texte posé sur un fond vif gardé : recopié tel quel pour garder l'ordre des règles
    elif p == 'color' and re.search(r'var\(--(cc|tab|accent)\)', v):
        nv = re.sub(r'var\(--(cc|tab|accent)\)', r'color-mix(in oklab, var(--\1) 58%, #000)', v)
    else:
        nv = COL.sub(lambda mm: mapc(mm.group(0), p), v)
    # recopié même s'il ne change pas : toutes les règles de couleur gagnent la même priorité, l'ordre d'origine est gardé
    emit.setdefault(m, []).append((o, sel2, p, nv))
lines = [A]
for m, rules in emit.items():
    rules.sort()
    body = '\n'.join(f'{s} {{ {p}: {v}; }}' for o, s, p, v in rules)
    lines.append(f'{m} {{\n{body}\n}}' if m else body)
lines.append(B)
block = '\n'.join(lines)
st = html.index('</style>')
if A in html: html = html[:html.index(A)] + block + html[html.index(B) + len(B):]
else: html = html[:st] + block + '\n' + html[st:]
open(P, 'w', encoding='utf-8').write(html)
print('règles écrites :', sum(len(r) for r in emit.values()))
