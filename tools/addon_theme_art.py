"""Formes du thème « Moderne » de l'addon (ombre, coins arrondis, disque) et vignettes du choix de thème.
  python3 tools/addon_theme_art.py [vignettes]     écrit dans addon/CompagnonForever/media (32 bits, puissances de 2)
"""
import os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'addon', 'CompagnonForever', 'media')
def save(im, name): im.convert('RGBA').save(os.path.join(OUT, name + '.tga')); print(name, im.size, os.path.getsize(os.path.join(OUT, name + '.tga')) // 1024, 'Ko')

def ombre():
    """ombre portée autour d'une fenêtre à coins ronds ; vide à l'intérieur, car la fenêtre est un peu transparente"""
    from PIL import ImageDraw, ImageFilter
    k = 4; sh = Image.new('L', (512, 512)); ImageDraw.Draw(sh).rounded_rectangle((32 * k, 34 * k, 96 * k, 98 * k), 16 * k, fill=255); sh = sh.filter(ImageFilter.GaussianBlur(10 * k))
    ImageDraw.Draw(sh).rounded_rectangle((31.6 * k, 31.6 * k, 96.4 * k, 96.4 * k), 17 * k, fill=0)
    im = Image.new('RGBA', (128, 128), (255, 255, 255, 0)); im.putalpha(sh.resize((128, 128), Image.LANCZOS)); save(im, 'ombre')

def rond():
    from PIL import ImageDraw
    im = Image.new('L', (512, 512)); ImageDraw.Draw(im).rounded_rectangle((0, 0, 511, 511), 128, fill=255); o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'rond')
    im = Image.new('L', (512, 512)); ImageDraw.Draw(im).ellipse((2, 2, 509, 509), fill=255); o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'disque')

# --- filets dorés du thème Moderne, dessinés ici (aucune image du jeu) : traits fins, coins ronds, l'or s'efface vers le bas ---
def _filet(size, inset, radius, width, a_top, a_bot, glow=0, k=8):
    """size : côté de l'image ; inset, radius, width en pixels de l'image ; opacité du trait en haut et en bas"""
    from PIL import ImageDraw, ImageFilter, ImageChops
    n = size * k; m = Image.new('L', (n, n)); w = max(1, round(width * k)); e = round(inset * k) - w // 2
    ImageDraw.Draw(m).rounded_rectangle((e, e, n - 1 - e, n - 1 - e), round(radius * k) + w // 2, outline=255, width=w)
    m = m.resize((size, size), Image.LANCZOS)
    if glow: m = ImageChops.lighter(m, m.filter(ImageFilter.GaussianBlur(glow)).point(lambda v: int(v * .55)))
    o = Image.new('RGBA', (size, size)); px, src = o.load(), m.load()
    hi, lo = (243, 226, 184), (196, 160, 98)
    for y in range(size):
        t = y / (size - 1); t = t * t * (3 - 2 * t); c = tuple(round(hi[i] + (lo[i] - hi[i]) * t) for i in range(3)); a = a_top + (a_bot - a_top) * t
        for x in range(size): px[x, y] = c + (round(src[x, y] * a),)
    return o

def cadre():
    """fenêtres : 256 px, coins de 64 px affichés sur 32 ; bord de la fenêtre à 8 unités du bord de l'image, rayon 14"""
    save(_filet(256, 16, 28, 2.4, 1, .38, glow=3), 'cadre')

def cadre_fin():
    """blocs : 128 px, coins de 32 px affichés sur 16, rayon 10"""
    save(_filet(128, 1, 19, 1.7, .62, .16), 'cadre_fin')

def eclat():
    """point lumineux du reflet, rangé dans la dernière case d'icones.tga (pas de fichier en plus : rien à relancer pour le voir)"""
    f = os.path.join(OUT, 'icones.tga'); im = Image.open(f).convert('RGBA'); c = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); px = c.load()
    for y in range(64):
        for x in range(64): r = min(1, ((x - 31.5) ** 2 + (y - 31.5) ** 2) ** .5 / 30); px[x, y] = (255, 255, 255, round(255 * (1 - r * r) * 2.718 ** (-(r * 1.6) ** 2)))
    im.paste(c, (448, 64)); im.save(f); print('éclat dans icones.tga')

def thumbs():
    """vignettes du choix de thème : la vraie fenêtre, dessinée par addon_render"""
    import addon_render as a, tempfile
    d = tempfile.mkdtemp()
    for t in ('moderne', 'classique', 'site'):
        a.shot(d, 'soiree', name=t, pre=f'CF.setTheme("{t}")', own=11); im = Image.open(f'{d}/{t}.png').convert('RGB'); m = 20
        im = im.crop((m, m, im.width - m, im.height - m)); h = int(im.width * .65); save(im.crop((0, 0, im.width, h)).resize((256, 256), Image.LANCZOS), 'theme_' + t)
def croix():
    """croix de fermeture, blanche, teintée par le thème"""
    from PIL import ImageDraw
    k = 8; im = Image.new('L', (64 * k, 64 * k)); d = ImageDraw.Draw(im); a, b, r = 17 * k, 47 * k, 3.6 * k
    for p, q in (((a, a), (b, b)), ((a, b), (b, a))):
        d.line((p, q), fill=255, width=int(2 * r)); [d.ellipse((x - r, y - r, x + r, y + r), fill=255) for x, y in (p, q)]
    o = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); o.putalpha(im.resize((64, 64), Image.LANCZOS)); save(o, 'croix')
def fleche():
    """flèche vers le bas, blanche à bord sombre, teintée par la couleur choisie (ordre des sorts)"""
    from PIL import ImageDraw
    k = 8; pts = [(22, 6), (42, 6), (42, 28), (56, 28), (32, 58), (8, 28), (22, 28)]
    o = Image.new('RGBA', (64 * k, 64 * k)); d = ImageDraw.Draw(o); q = [(x * k, y * k) for x, y in pts]
    d.line(q + q[:2], fill=(0, 0, 0, 230), width=7 * k, joint='curve'); d.polygon(q, fill=(255, 255, 255, 255)); save(o.resize((64, 64), Image.LANCZOS), 'fleche')
if __name__ == '__main__':
    import sys
    ombre(); rond(); cadre(); cadre_fin(); croix(); fleche(); eclat()
    if 'vignettes' in sys.argv: thumbs()
