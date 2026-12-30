"""Titre du site (Compagnon / Forever et son ornement) en texture transparente pour l'en-tête de l'addon : media/title.tga (512 x 256)."""
import os, io, struct, base64
from PIL import Image
from playwright.sync_api import sync_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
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
