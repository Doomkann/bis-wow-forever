"""Titre du site (Compagnon / Forever et son ornement) en texture transparente pour l'en-tête de l'addon : media/title.tga (512 x 256),
et sa petite version media/title_petit.tga (256 x 64) pour la fiche du thème Moderne : le jeu réduit une image sans la lisser, il lui en faut
une proche de la taille affichée.   python3 tools/addon_title.py [petit]   (petit : refait seulement la petite, depuis title.tga)"""
import os, io, struct, base64, sys
from PIL import Image
from playwright.sync_api import sync_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def petit():
    import numpy as np
    d = ROOT + '/addon/CompagnonForever/media/'; a = np.asarray(Image.open(d + 'title.tga').convert('RGBA').crop((0, 51, 512, 205))).astype('f'); a = a.copy(); a[..., :3] *= a[..., 3:] / 255
    b = np.clip(np.stack([np.asarray(Image.fromarray(a[..., k]).resize((208, 62), Image.LANCZOS)) for k in range(4)], -1), 0, 255); b[..., :3] /= np.maximum(b[..., 3:], 1e-3) / 255
    o = Image.new('RGBA', (256, 64)); o.paste(Image.fromarray(np.clip(b, 0, 255).astype('u1')), (24, 1)); o.save(d + 'title_petit.tga'); print('title_petit.tga 208 x 62 sur 256 x 64')
if 'petit' in sys.argv: petit(); sys.exit()
with sync_playwright() as p:
    b = p.chromium.launch(); pg = b.new_page(viewport={'width': 1400, 'height': 900}, device_scale_factor=3)
    pg.route('**/*', lambda r: r.continue_() if r.request.url.startswith(('file:', 'data:')) else r.abort())
    pg.goto('file://' + ROOT + '/index.html'); pg.wait_for_selector('.title-wrap h1')
    pg.evaluate("document.documentElement.dataset.theme='dark'")
    font = lambda w: base64.b64encode(open(f'{ROOT}/addon/CompagnonForever/media/Cinzel-{w}.ttf', 'rb').read()).decode()
    pg.add_style_tag(content=''.join(f"@font-face{{font-family:Cinzel;font-weight:{w};src:url(data:font/ttf;base64,{font(w)})}}" for w in (700, 800)))
    pg.add_style_tag(content="*{visibility:hidden!important;transition:none!important;animation:none!important}html,body,.top,.top *{background-color:transparent!important}html,body{background:none!important}.title-wrap h1,.title-wrap h1 *,.title-wrap h1::after{visibility:visible!important}")
    pg.evaluate("Promise.all([document.fonts.load('700 40px Cinzel'),document.fonts.load('800 40px Cinzel')])"); pg.wait_for_timeout(800)
    r = pg.evaluate("(()=>{const r=document.querySelector('.title-wrap h1').getBoundingClientRect();return [r.x,r.y,r.width,r.height]})()")
    m = 8; png = pg.screenshot(omit_background=True, clip={'x': r[0] - m, 'y': r[1] - m, 'width': r[2] + 2 * m, 'height': r[3] + 2 * m}); b.close()
im = Image.open(io.BytesIO(png)).convert('RGBA'); im = im.crop(im.getbbox())
k = min(512 / im.width, 256 / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
out = Image.new('RGBA', (512, 256)); out.paste(im, ((512 - im.width) // 2, (256 - im.height) // 2))
raw = b''.join(bytes((B, G, R, A)) for R, G, B, A in out.transpose(Image.FLIP_TOP_BOTTOM).get_flattened_data())
open(ROOT + '/addon/CompagnonForever/media/title.tga', 'wb').write(struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, 512, 256, 32, 8) + raw)
print('title.tga', im.size, 'sur 512 x 256')
petit()
