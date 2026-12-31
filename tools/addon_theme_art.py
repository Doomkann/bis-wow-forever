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

def thumbs():
    """vignettes du choix de thème : la vraie fenêtre, dessinée par addon_render"""
    import addon_render as a, tempfile
    d = tempfile.mkdtemp()
    for t in ('moderne', 'classique', 'site'):
        a.shot(d, 'soiree', name=t, pre=f'CF.setTheme("{t}")', own=11); im = Image.open(f'{d}/{t}.png').convert('RGB'); m = 20
        im = im.crop((m, m, im.width - m, im.height - m)); h = int(im.width * .65); save(im.crop((0, 0, im.width, h)).resize((256, 256), Image.LANCZOS), 'theme_' + t)
if __name__ == '__main__':
    import sys
    ombre(); rond()
    if 'vignettes' in sys.argv: thumbs()
