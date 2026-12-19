"""Vérifie le site en local : chaque spé charge, chaque liste remplit la feuille, aucune erreur JavaScript.
Usage : python3 tools/check_site.py   (lance un petit serveur sur le port 8799)"""
import subprocess, sys, os, time, shutil
from playwright.sync_api import sync_playwright
repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
srv = subprocess.Popen([sys.executable, '-m', 'http.server', '8799'], cwd=repo, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1)
chrome = shutil.which('google-chrome') or shutil.which('chromium')
bad = []
try:
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path=chrome) if chrome else p.chromium.launch()
        pg = b.new_page(viewport={'width': 1400, 'height': 1000})
        errs = []; pg.on('pageerror', lambda e: errs.append(str(e)))
        pg.goto('http://localhost:8799/'); pg.wait_for_selector('#sheet button', timeout=30000)
        for c, sps in [('shaman', ['enh', 'resto', 'elem']), ('warrior', ['arms', 'fury', 'prot']), ('rogue', ['assa', 'combat', 'sub']), ('druid', ['bal', 'cat', 'bear', 'rdru']), ('hunter', ['bm', 'mm', 'sv']), ('paladin', ['hpal', 'ppal', 'ret', 'shock']), ('priest', ['disc', 'hpri', 'spri']), ('warlock', ['aff', 'demo', 'destro']), ('mage', ['arc', 'fire', 'frost'])]:
            pg.click(f'#cls-{c}'); pg.wait_for_timeout(150)
            for sp in sps:
              pg.click(f'#tab-{sp}'); pg.wait_for_timeout(150)
              # chaque palier de BiS (pré-raid, puis raid) avec ses propres listes
              for tier in ('pre', 'raid'):
                if pg.locator(f'#tier-{tier}[aria-pressed="false"]').count():
                    pg.click(f'#tier-{tier}'); pg.wait_for_timeout(200)
                    if pg.locator('#list-ok').count(): pg.click('#list-ok'); pg.wait_for_timeout(100)
                if pg.locator('#lists-toggle[aria-expanded="false"]').count(): pg.click('#lists-toggle'); pg.wait_for_timeout(100)
                ids = pg.evaluate("[...document.querySelectorAll('#listbar .list-btn')].map(b=>b.id).filter(x=>/^list-[a-zA-Z]$/.test(x) && x !== 'list-c' && x !== 'list-C')")
                if tier == 'raid' and not any(x in ids for x in ('list-y', 'list-p')): bad.append(f'{sp} : aucune liste de raid')
                for lid in ids:
                    if pg.locator('#lists-toggle[aria-expanded="false"]').count(): pg.click('#lists-toggle'); pg.wait_for_timeout(100)
                    pg.click('#' + lid); pg.wait_for_timeout(120)
                    if pg.locator('#list-ok').count(): pg.click('#list-ok'); pg.wait_for_timeout(100)
                    empty = pg.evaluate("[...document.querySelectorAll('#sheet .slot')].filter(e=>/Aucune option/.test(e.innerText)).length")
                    if empty: bad.append(f'{sp} {lid}: {empty} emplacement(s) vide(s)')
                print(sp, tier, 'listes', ' '.join(i[5:] for i in ids))
        if errs: bad += ['erreur JavaScript : ' + e for e in errs]
        b.close()
finally:
    srv.terminate()
print('OK' if not bad else '\n'.join(bad))
sys.exit(1 if bad else 0)
