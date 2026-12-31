"""Images des thèmes « Midnight » et vignettes du choix de thème.
Images du thème « Midnight » de l'addon : fond prune presque noir, cadre doré à losanges, filet et lueur d'onglet. Pas d'illustration.
  python3 tools/addon_theme_art.py        écrit addon/CompagnonForever/media/mid_*.tga ; avec « vignettes », aussi theme_*.tga (32 bits, puissances de 2)
"""
import os
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'addon', 'CompagnonForever', 'media')
col = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
rng = np.random.default_rng(4)
def save(im, name): im.convert('RGBA').save(os.path.join(OUT, name + '.tga')); print(name, im.size, os.path.getsize(os.path.join(OUT, name + '.tga')) // 1024, 'Ko')
def ramp(t, stops):
    xs = [s[0] for s in stops]; cs = np.array([col(s[1]) for s in stops]); return np.stack([np.interp(t, xs, cs[:, k]) for k in range(3)], -1)
def rgba(rgb, a): return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + .5).astype('u1'), 'RGBA')
smooth = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
GOLD = [(0, '#fff0bd'), (.35, '#e9bd68'), (.7, '#a8742f'), (1, '#5f3c17')]

def fond(n=512):
    y, x = np.mgrid[0:n, 0:n] / (n - 1)
    rgb = ramp(y, [(0, '#1b1326'), (.35, '#130e1c'), (1, '#0b0810')])
    aura = np.exp(-(((x - .5) / .34) ** 2 + ((y + .02) / .20) ** 2)); rgb += aura[..., None] * col('#5a2f96') * .42
    rgb *= (1 - .34 * smooth((np.maximum(np.abs(x - .5), np.abs(y - .5)) * 2 - .62) / .38) * (1 - aura))[..., None]
    rgb += rng.uniform(-.5, .5, (n, n, 1)) / 255 * 1.6          # tramage : aucun palier visible dans le dégradé
    save(rgba(rgb, np.ones((n, n))), 'mid_fond')

def cadre(n=256, u=2.0, s=4):
    """9 morceaux, coins de 64 px (32 à l'écran). Bord extérieur à 5 unités, pour laisser dépasser les losanges."""
    m = n * s; yy, xx = (np.mgrid[0:m, 0:m] + .5) / s / u; w = n / u; X, Y = np.minimum(xx, w - xx), np.minimum(yy, w - yy)
    rgb, a = np.zeros((m, m, 3)), np.zeros((m, m))
    def over(c, al): nonlocal rgb, a; na = al + a * (1 - al); rgb = np.where(na[..., None] > 0, (c * al[..., None] + rgb * (a * (1 - al))[..., None]) / np.maximum(na, 1e-6)[..., None], 0); a = na
    band = lambda d, lo, hi: ((d >= lo) & (d < hi)).astype(float)
    flat = lambda h: np.broadcast_to(col(h), rgb.shape)
    d = np.minimum(X, Y) - 5
    over(flat('#040206'), band(d, -1, 4)); lit = np.where(yy < xx * 0 + w / 2, 0, .22) * (Y < X)
    over(ramp(np.clip((d) / 2.4 + lit, 0, 1), GOLD), band(d, 0, 2.4))
    over(flat('#8a6231'), band(d, 6, 6.7) * .55)
    q = np.abs(X - 6.2) + np.abs(Y - 6.2)                      # losange de coin
    over(flat('#040206'), (q < 8.6).astype(float)); over(ramp(np.clip(.5 + ((yy - np.where(yy < w / 2, 6.2, w - 6.2)) + (xx - np.where(xx < w / 2, 6.2, w - 6.2)) * .4) / 11, 0, 1), GOLD), (q < 7.4).astype(float))
    over(flat('#040206'), (q < 4.9).astype(float)); over(ramp(np.clip(.5 + (yy - np.where(yy < w / 2, 6.2, w - 6.2)) / 7, 0, 1), [(0, '#d9b8ff'), (.5, '#8d4fe0'), (1, '#4a1f8f')]), (q < 3.9).astype(float))
    pre = Image.fromarray((np.dstack([rgb * a[..., None], a]) * 255).astype('u1'), 'RGBA').resize((n, n), Image.BOX); p = np.asarray(pre).astype(float) / 255
    save(rgba(p[..., :3] / np.maximum(p[..., 3:], 1e-6), p[..., 3]), 'mid_cadre')

def filet():
    w, h, s = 512, 32, 4; yy, xx = (np.mgrid[0:h * s, 0:w * s] + .5) / s; x, y = xx - w / 2, yy - h / 2
    t = np.abs(x) / (w / 2); half = 1.1 * (1 - t) ** .5; line = (np.abs(y) < half) * (np.abs(x) > 15) * (1 - t) ** .9
    q = np.abs(x) + np.abs(y); dia = ((q < 9) & (q > 5.6)).astype(float); dot = (q < 3).astype(float); side = ((np.abs(np.abs(x) - 17) + np.abs(y)) < 3.4).astype(float)
    a = np.clip(line + dia + dot + side, 0, 1); rgb = ramp(np.clip(.5 + y / 14, 0, 1), GOLD)
    p = np.asarray(Image.fromarray((np.dstack([rgb * a[..., None], a]) * 255).astype('u1'), 'RGBA').resize((w, h), Image.BOX)).astype(float) / 255
    save(rgba(p[..., :3] / np.maximum(p[..., 3:], 1e-6), p[..., 3]), 'mid_filet')

def lueur():
    """onglet ouvert : trait doré qui s'efface aux bouts, et sa lumière au-dessus (blanc, teinté par l'addon)"""
    w, h = 256, 64; y, x = np.mgrid[0:h, 0:w]; t = np.abs(x + .5 - w / 2) / (w / 2); b = (h - 3 - y)
    a = np.where(b >= 0, np.exp(-b / 15) * .42, 0) * np.clip(1 - t ** 2, 0, 1) ** 1.6 + (np.abs(b) <= 1) * np.clip(1 - t ** 3, 0, 1) ** 1.2
    save(rgba(np.ones((h, w, 3)), np.clip(a, 0, 1)), 'mid_lueur')

def ombre():
    from PIL import ImageDraw, ImageFilter
    sh = Image.new('L', (128, 128)); ImageDraw.Draw(sh).rectangle((32, 32, 95, 95), fill=255); im = Image.new('RGBA', (128, 128), (255, 255, 255, 0)); im.putalpha(sh.filter(ImageFilter.GaussianBlur(11))); save(im, 'ombre')

def rond():
    from PIL import ImageDraw
    im = Image.new('L', (512, 512)); ImageDraw.Draw(im).rounded_rectangle((0, 0, 511, 511), 128, fill=255); o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'rond')

def thumbs():
    """vignettes du choix de thème : la vraie fenêtre, dessinée par addon_render"""
    import addon_render as a, tempfile
    d = tempfile.mkdtemp()
    for t in ('moderne', 'midnight', 'classique', 'site'):
        a.shot(d, 'soiree', name=t, pre=f'CF.setTheme("{t}")', own=11); im = Image.open(f'{d}/{t}.png').convert('RGB'); m = 20
        im = im.crop((m, m, im.width - m, im.height - m)); h = int(im.width * .65); save(im.crop((0, 0, im.width, h)).resize((256, 256), Image.LANCZOS), 'theme_' + t)
if __name__ == '__main__':
    import sys
    fond(); cadre(); filet(); lueur(); ombre(); rond()
    if 'vignettes' in sys.argv: thumbs()
