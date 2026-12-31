"""Formes du thème « Moderne » de l'addon (ombre, coins arrondis, disque) et vignettes du choix de thème.
  python3 tools/addon_theme_art.py [vignettes]     écrit dans addon/CompagnonForever/media (32 bits, puissances de 2)
"""
import os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'addon', 'CompagnonForever', 'media')
def save(im, name): im.convert('RGBA').save(os.path.join(OUT, name + '.tga')); print(name, im.size, os.path.getsize(os.path.join(OUT, name + '.tga')) // 1024, 'Ko')

def ombre():
    from PIL import ImageDraw, ImageFilter
    sh = Image.new('L', (128, 128)); ImageDraw.Draw(sh).rectangle((32, 32, 95, 95), fill=255); im = Image.new('RGBA', (128, 128), (255, 255, 255, 0)); im.putalpha(sh.filter(ImageFilter.GaussianBlur(11))); save(im, 'ombre')

def rond():
    from PIL import ImageDraw
    im = Image.new('L', (512, 512)); ImageDraw.Draw(im).rounded_rectangle((0, 0, 511, 511), 128, fill=255); o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'rond')
    im = Image.new('L', (512, 512)); ImageDraw.Draw(im).ellipse((2, 2, 509, 509), fill=255); o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'disque')

# --- cadres dorés du thème Moderne, dessinés ici (aucune image du jeu) ---
def _gold(mask, hi=(250, 230, 172), mid=(214, 172, 92), lo=(140, 100, 44)):
    """or métallique : dégradé vertical continu sur toute l'image, posé sur un masque"""
    w, h = mask.size; col = Image.new('RGB', (1, h))
    for y in range(h):
        k = y / (h - 1); a, b, t = (hi, mid, k / .45) if k < .45 else (mid, lo, (k - .45) / .55); col.putpixel((0, y), tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)))
    o = col.resize((w, h)).convert('RGBA'); o.putalpha(mask); return o

def _mirror(d_corner, n):
    """un coin haut gauche (masque n x n) répété aux quatre coins"""
    from PIL import ImageOps
    a = d_corner; return a, ImageOps.mirror(a), ImageOps.flip(a), ImageOps.flip(ImageOps.mirror(a))

def _frame(size, q, line, corner, k=8):
    """cadre en 9 morceaux : line(d, u) trace les traits d'un côté à l'autre, corner(d, u) l'ornement du coin ; u = taille d'une unité à l'écran"""
    from PIL import ImageDraw, ImageChops
    n = size * k; full = Image.new('L', (n, n)); line(ImageDraw.Draw(full), k * 2, n)
    c = Image.new('L', (q * k, q * k)); corner(ImageDraw.Draw(c), k * 2)
    for im, at in zip(_mirror(c, q * k), ((0, 0), (n - q * k, 0), (0, n - q * k), (n - q * k, n - q * k))):
        base = full.crop((at[0], at[1], at[0] + q * k, at[1] + q * k)); full.paste(ImageChops.lighter(base, im), at)
    return full.resize((size, size), Image.LANCZOS)

def cadre():
    """grand cadre (fenêtres) : 256 px, coins de 64 px affichés sur 32 ; le bord de la fenêtre passe à 8 unités du bord de l'image"""
    from PIL import ImageDraw
    def line(d, u, n):
        def box(a, w, v): d.rectangle((a * u, a * u, n - a * u - 1, n - a * u - 1), outline=v, width=round(w * u))
        box(6.2, 1.8, 255); box(10.2, .7, 120)
    def corner(d, u):
        # l'écoinçon : deux barres effilées qui partent d'un losange, et un filet intérieur en équerre
        z = 7.1
        d.polygon([((z) * u, (z - 1.9) * u), (31 * u, (z - .5) * u), (31 * u, (z + .5) * u), (z * u, (z + 1.9) * u)], fill=255)
        d.polygon([((z - 1.9) * u, z * u), ((z - .5) * u, 31 * u), ((z + .5) * u, 31 * u), ((z + 1.9) * u, z * u)], fill=255)
        for a, l, w in ((13.2, 24, 1.1),):
            d.line((a * u, a * u, l * u, a * u), fill=235, width=round(w * u)); d.line((a * u, a * u, a * u, l * u), fill=235, width=round(w * u))
            for x, y in ((l, a), (a, l)): r = 1.35; d.polygon([((x - r) * u, y * u), (x * u, (y - r) * u), ((x + r) * u, y * u), (x * u, (y + r) * u)], fill=235)
        def los(r, v): d.polygon([((z - r) * u, z * u), (z * u, (z - r) * u), ((z + r) * u, z * u), (z * u, (z + r) * u)], fill=v)
        los(6.6, 0); los(6.2, 255); los(4.5, 0); los(3.1, 255)
    m = _frame(256, 64, line, corner); o = _gold(m)
    # cœur du losange et son liseré : bleu nuit, pour que la pierre ressorte sur le jeu comme sur la fenêtre
    b = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); from PIL import ImageDraw as D
    for cx, cy in ((14.2, 14.2), (241.8, 14.2), (14.2, 241.8), (241.8, 241.8)): D.Draw(b).polygon([(cx - 11, cy), (cx, cy - 11), (cx + 11, cy), (cx, cy + 11)], fill=(10, 17, 38, 255))
    b.alpha_composite(o); save(b, 'cadre')

def cadre_fin():
    """cadre fin (blocs) : 128 px, coins de 32 px affichés sur 16 : un filet, et une équerre avec un point aux coins"""
    def line(d, u, n): d.rectangle((0, 0, n - 1, n - 1), outline=105, width=round(1 * u))
    def corner(d, u):
        d.rectangle((0, 0, 11 * u, 1.5 * u), fill=255); d.rectangle((0, 0, 1.5 * u, 11 * u), fill=255)
        d.polygon([(11 * u, 0), (14.5 * u, 0), (11 * u, 1.5 * u)], fill=255); d.polygon([(0, 11 * u), (0, 14.5 * u), (1.5 * u, 11 * u)], fill=255)
        z, r = 4.4, 1.35; d.polygon([((z - r) * u, z * u), (z * u, (z - r) * u), ((z + r) * u, z * u), (z * u, (z + r) * u)], fill=230)
    save(_gold(_frame(128, 32, line, corner)), 'cadre_fin')

def thumbs():
    """vignettes du choix de thème : la vraie fenêtre, dessinée par addon_render"""
    import addon_render as a, tempfile
    d = tempfile.mkdtemp()
    for t in ('moderne', 'classique', 'site'):
        a.shot(d, 'soiree', name=t, pre=f'CF.setTheme("{t}")', own=11); im = Image.open(f'{d}/{t}.png').convert('RGB'); m = 20
        im = im.crop((m, m, im.width - m, im.height - m)); h = int(im.width * .65); save(im.crop((0, 0, im.width, h)).resize((256, 256), Image.LANCZOS), 'theme_' + t)
if __name__ == '__main__':
    import sys
    ombre(); rond(); cadre(); cadre_fin()
    if 'vignettes' in sys.argv: thumbs()
