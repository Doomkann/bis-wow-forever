"""Images du thème « Nuit d'Hyjal » de l'addon, entièrement dessinées ici : paysage de nuit, phases de la lune, formes arrondies.
  python3 tools/addon_theme_art.py        écrit addon/CompagnonForever/media/*.tga (32 bits, dimensions en puissances de 2)
"""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'addon', 'CompagnonForever', 'media')
W, H, K = 1040, 688, 2          # taille de la fenêtre, et suréchantillonnage
rng = np.random.default_rng(7); random.seed(7)
col = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
def save(im, name): im.convert('RGBA').save(os.path.join(OUT, name + '.tga')); print(name, im.size, os.path.getsize(os.path.join(OUT, name + '.tga')) // 1024, 'Ko')
def noise1(n, octaves, seed, base=3):
    r = np.random.default_rng(seed); x = np.linspace(0, 1, n); y = np.zeros(n)
    for o in range(octaves):
        k = base * 2 ** o; p = r.uniform(-1, 1, k + 2); t = x * k; i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f); y += (p[i] * (1 - f) + p[i + 1] * f) / 2 ** o
    return y
def noise2(w, h, seed, cells=6, octaves=5):
    r = np.random.default_rng(seed); a = np.zeros((h, w)); amp = 1
    for o in range(octaves):
        k = cells * 2 ** o; g = Image.fromarray(r.uniform(0, 1, (max(2, k * h // w + 2), k + 2)).astype('f')); a += np.asarray(g.resize((w, h), Image.BICUBIC)) * amp; amp /= 2
    return (a - a.min()) / (a.max() - a.min())

def night():
    w, h = W * K, H * K
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(0, 1, w)[None, :]
    stops = [(0, '#0b0d28'), (.30, '#15174040'[:7]), (.58, '#2a2763'), (.78, '#4d3f86'), (.90, '#8a6aa6'), (1, '#b78fb0')]
    img = np.stack([np.interp(y[:, 0], [s[0] for s in stops], [col(s[1])[c] for s in stops]) for c in range(3)], -1)[:, None, :].repeat(w, 1)
    # voie lactée, en diagonale depuis le haut gauche
    n = noise2(w, h, 3); d = np.abs((y - .05) - (x * .55)) / .20
    img += (np.exp(-d ** 2) * (n ** 2.2) * .34)[..., None] * col('#8f9bff')
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype('u1')).convert('RGBA')
    st = Image.new('RGBA', (w, h)); sd = ImageDraw.Draw(st)
    for _ in range(1100):
        px, py = random.random() * w, random.random() ** 1.5 * h * .72; r = random.choice([.7, .7, .9, 1.1, 1.5]); a = int(random.uniform(60, 235) * (1 if px < 178 * K or py < 50 * K else .16))   # presque rien derrière les textes
        sd.ellipse((px - r, py - r, px + r, py + r), fill=random.choice([(255, 255, 255, a), (206, 220, 255, a), (255, 238, 214, a)]))
    im.alpha_composite(st)
    # montagnes, de la plus lointaine à la plus proche
    for i, (yb, amp, c, seed) in enumerate([(.80, .075, '#5a4c92', 11), (.86, .065, '#40397a', 12), (.925, .05, '#262659', 13)]):
        prof = yb * h - np.abs(noise1(w, 7, seed, 4 + i)) * amp * h * 1.5
        lay = Image.new('RGBA', (w, h)); ld = ImageDraw.Draw(lay)
        ld.polygon([(0, h)] + [(k, prof[k]) for k in range(0, w, 2)] + [(w, h)], fill=tuple(int(v * 255) for v in col(c)) + (255,)); im.alpha_composite(lay)
        mist = np.zeros((h, w, 4), 'u1'); mist[..., :3] = (np.array(col('#a58cc4')) * 255).astype('u1'); mist[..., 3] = (np.clip(1 - np.abs(y * h - (yb + .03) * h) / (.06 * h), 0, 1) ** 2 * 60).astype('u1').repeat(w, 1); im.alpha_composite(Image.fromarray(mist))
    # l'Arbre-Monde : tronc, racines et branches récursives, puis le feuillage en nappes éclairées par la lune
    cx, base = 92 * K, 682 * K
    clear = lambda h_: Image.new('RGBA', (w, h), tuple(int(v * 255) for v in col(h_)) + (0,))      # transparent de la bonne teinte : pas de liseré sombre au flou
    halo = clear('#96aaff'); ImageDraw.Draw(halo).ellipse((cx - 170 * K, base - 270 * K, cx + 170 * K, base - 10 * K), fill=(150, 170, 255, 78)); im.alpha_composite(halo.filter(ImageFilter.GaussianBlur(46 * K)))
    tree = clear('#121230'); td = ImageDraw.Draw(tree); bark = (18, 18, 48, 255); tips = []
    def branch(px, py, ang, ln, wd, depth, bend):
        steps = 14
        for _ in range(steps):
            nx, ny = px + math.cos(ang) * ln / steps, py - math.sin(ang) * ln / steps
            td.line((px, py, nx, ny), fill=bark, width=max(1, int(wd))); td.ellipse((nx - wd / 2, ny - wd / 2, nx + wd / 2, ny + wd / 2), fill=bark)
            px, py = nx, ny; ang += bend / steps + random.uniform(-.04, .04); wd *= .972
        if depth <= 3: tips.append((px, py))
        if depth == 0 or wd < 1.1: return
        for s in (-1, 1): branch(px, py, ang + s * random.uniform(.22, .50), ln * random.uniform(.68, .86), wd * random.uniform(.58, .74), depth - 1, s * random.uniform(-.1, .5))
    # tronc : colonne torsadée qui s'évase en racines
    for k in range(-5, 6):
        x0, xt = cx + k * 8.4 * K * (1 + .10 * abs(k)), cx + k * 2.0 * K
        pts_ = [(xt + (x0 - xt) * (1 - u) ** 3.2 + math.sin(u * 5 + k) * 1.6 * K, base + 6 * K - u * 104 * K) for u in np.linspace(0, 1, 40)]
        td.line(pts_, fill=bark, width=int(6.5 * K), joint='curve')
    for s, ln in ((-1.28, 40), (-.82, 46), (-.38, 52), (.05, 56), (.46, 52), (.88, 46), (1.32, 40)): branch(cx + s * 7 * K, base - 92 * K, math.pi / 2 - s, ln * K * .80, 9.5 * K, 6, s * -.35)
    pts = [t for t in tips if t[1] < base - 84 * K]
    def leaves(c, off, rr, a, dens, n, spread):
        l = clear(c); ld = ImageDraw.Draw(l); cc = tuple(int(v * 255) for v in col(c))
        for px, py in pts:
            for _ in range(n):
                if random.random() > dens: continue
                qx, qy = px + random.gauss(0, spread * K), py + off * K + random.gauss(0, spread * .6 * K); r = rr * K * random.uniform(.5, 1.2); ld.ellipse((qx - r, qy - r * .7, qx + r, qy + r * .7), fill=cc + (a,))
        return l
    im.alpha_composite(leaves('#232a6e', 4, 13, 120, .8, 2, 7).filter(ImageFilter.GaussianBlur(5 * K)))
    im.alpha_composite(tree)
    for c, off, rr, a, dens, n, sp in (('#2a3580', 3, 3.6, 180, .95, 7, 8), ('#3f56ac', -1, 2.7, 175, .9, 8, 9), ('#6b93d8', -5, 1.9, 165, .7, 7, 9), ('#b9dcfa', -9, 1.2, 170, .35, 7, 9)): im.alpha_composite(leaves(c, off, rr, a, dens, n, sp).filter(ImageFilter.GaussianBlur(.35 * K)))
    wisps = clear('#96e2ff'); wd_ = ImageDraw.Draw(wisps); core = clear('#ebfcff'); cd = ImageDraw.Draw(core)
    for _ in range(34):
        px, py = cx + random.gauss(0, 62 * K), base - random.uniform(6, 230) * K; r = random.uniform(2, 4.4) * K
        wd_.ellipse((px - r, py - r, px + r, py + r), fill=(150, 226, 255, 170)); r *= .24; cd.ellipse((px - r, py - r, px + r, py + r), fill=(235, 252, 255, 255))
    im.alpha_composite(wisps.filter(ImageFilter.GaussianBlur(2.2 * K))); im.alpha_composite(core)
    # à droite, là où se lisent les pages, le paysage s'assombrit
    a = np.asarray(im.convert('RGB')).astype(float) / 255; xs = np.linspace(0, W, w)[None, :]; ys = np.linspace(0, H, h)[:, None]
    t = np.clip((xs - 160) / 90, 0, 1); t = t * t * (3 - 2 * t)
    dim = 1 - t * (.50 + .10 * ys / H); navy = col('#0d1030'); a = a * dim[..., None] + navy * (1 - dim)[..., None]
    a += rng.normal(0, .006, a.shape[:2])[..., None]           # léger grain : pas de bandes dans les dégradés
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('u1')).convert('RGBA')
    m = Image.new('L', (w, h)); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), 14 * K, fill=255); im.putalpha(m)
    save(im.resize((1024, 1024), Image.LANCZOS), 'nuit')

def moons():
    n, c, s = 16, 128, 4; sheet = Image.new('RGBA', (1024, 256)); q = c * s
    yy, xx = np.mgrid[0:q, 0:q]; R = .36 * q; X, Y = (xx - q / 2) / R, (yy - q / 2) / R; rr = np.sqrt(X * X + Y * Y); inside = np.clip((1 - rr) * R / s + .5, 0, 1); Z = np.sqrt(np.clip(1 - rr ** 2, 0, 1))
    maria = noise2(q, q, 21, 3, 5); fine = noise2(q, q, 22, 14, 3); tex = 1 - .30 * np.clip((maria - .48) * 5, 0, 1) - .10 * fine
    for i in range(n):
        ang = math.pi * (1 - i / (n - 1)); lx, lz = math.sin(ang), math.cos(ang)      # nouvelle lune -> pleine lune, croissant à droite
        lit = np.clip((X * lx + Z * lz) * 5 + .15, 0, 1) if i < n - 1 else np.ones_like(X); shade = (.80 + .20 * Z) * tex
        warm, cold = col('#fbf0d2'), col('#5a63a8'); rgb = warm * (lit * shade)[..., None] + cold * ((1 - lit) * .62 * (.6 + .4 * tex))[..., None]
        al = inside * (lit + (1 - lit) * .55); k = i / (n - 1); g = np.exp(-np.clip(rr - 1, 0, None) * 5.2) * (.10 + .42 * k) * (rr > .97) * np.clip((1.36 - rr) / .3, 0, 1)
        side = np.clip(.5 + .5 * (X / np.maximum(rr, .01)) * (1 if k < .97 else 0) + (.5 if k >= .97 else 0) + (k - .5) * .6, 0, 1); g = g * side
        rim = np.exp(-((rr - .965) / .035) ** 2) * inside * (.55 + .45 * X) * (1 - lit); rgb = rgb + col('#cfd8ff') * rim[..., None] * .75; al = np.clip(al + rim * .5, 0, 1)
        A = al + g * (1 - inside); C = np.where((inside > .5)[..., None], rgb, col('#d9dcff')[None, None, :])
        cell = Image.fromarray((np.clip(np.dstack([C, A]), 0, 1) * 255).astype('u1'), 'RGBA').resize((c, c), Image.LANCZOS); sheet.paste(cell, ((i % 8) * c, (i // 8) * c))
    save(sheet, 'lunes')

def shapes():
    s = 8
    def rr(size, r, **k): im = Image.new('L', (size * s,) * 2); ImageDraw.Draw(im).rounded_rectangle((0, 0, size * s - 1, size * s - 1), r * s, **k); return im.resize((size, size), Image.LANCZOS)
    def white(a): im = Image.new('RGBA', a.size, (255, 255, 255, 0)); im.putalpha(a); return im
    save(white(rr(64, 16, fill=255)), 'rond'); save(white(rr(64, 16, outline=255, width=int(1.6 * s))), 'rond_trait')
    sh = Image.new('L', (128, 128)); ImageDraw.Draw(sh).rounded_rectangle((32, 32, 95, 95), 14, fill=255); save(white(sh.filter(ImageFilter.GaussianBlur(11))), 'ombre')
    x = np.linspace(0, 1, 256)[None, :].repeat(32, 0); y = np.linspace(-1, 1, 32)[:, None]; b = (1 - x) ** 1.7 * (1 - .35 * np.abs(y) ** 2)
    save(white(Image.fromarray((b * 255).astype('u1'))), 'rayon')
def thumbs():
    """vignettes du choix de thème : la vraie fenêtre, dessinée par addon_render"""
    import addon_render as a, tempfile
    d = tempfile.mkdtemp()
    for t in ('site', 'classique', 'hyjal'):
        a.shot(d, 'soiree', name=t, pre=f'CF.setTheme("{t}")', own=11); im = Image.open(f'{d}/{t}.png').convert('RGB'); m = 24
        im = im.crop((m, m, im.width - m, im.height - m)); h = min(im.height, int(im.width * .65)); save(im.crop((0, 0, im.width, h)).resize((256, 256), Image.LANCZOS), 'theme_' + t)
if __name__ == '__main__': night(); moons(); shapes(); thumbs()
