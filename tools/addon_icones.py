"""Icônes du thème Moderne (Lucide, licence ISC) -> media/icones.tga, 8 x 2 cases de 64 px.
  npm pack lucide-static ; décompresser ; python3 tools/addon_icones.py <dossier package/icons>
"""
import sys, os
import glob,re
from playwright.sync_api import sync_playwright
S=sys.argv[1]
names=['shield-check','network','star','swords','users','book-open','settings','circle-question-mark','external-link','refresh-cw','calendar-days','crown','sparkles','ticket','skull','x']
h='<body style="margin:0;background:transparent">'
for k,n in enumerate(names):
    s=open(os.path.join(S, n + '.svg')).read(); s=re.sub(r'<!--.*?-->','',s,flags=re.S); s=re.sub(r'width="24"\s+height="24"','width="56" height="56"',s).replace('currentColor','#fff').replace('stroke-width="2"','stroke-width="1.9"')
    h+=f'<div style="position:absolute;left:{(k%8)*64+4}px;top:{k//8*64+4}px">{s}</div>'
with sync_playwright() as p:
    b=p.chromium.launch(); g=b.new_page(viewport={'width':512,'height':128}); g.set_content(h); g.screenshot(path='/tmp/icones.png',omit_background=True); b.close()
from PIL import Image
im=Image.open('/tmp/icones.png').convert('RGBA'); w=Image.new('RGBA',im.size,(255,255,255,0)); w.putalpha(im.getchannel('A')); w.save(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'addon/CompagnonForever/media/icones.tga')); print(w.size)
