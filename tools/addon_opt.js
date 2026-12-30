// Relève, sur le site lui-même, ce dont l'addon a besoin pour calculer les listes selon les poids des stats :
// poids de chaque spé, pièces proposées par emplacement, effets estimés, bonus de set, toucher des talents par défaut,
// et les listes « calcul selon les poids » du site (c en pré-raid, C en phase 1) pour chaque faction.
// Usage : node tools/addon_opt.js   (écrit tools/addon_opt.json, lu ensuite par tools/addon_data.js)
// Le site est servi en local dans une copie instrumentée d'index.html ; rien n'est modifié dans le dépôt hormis addon_opt.json.
'use strict';
const fs = require('fs'), path = require('path'), http = require('http');
const { chromium } = require('playwright');
const ROOT = path.join(__dirname, '..');

const INJECT = `
window.__cfx = (fac) => {
  state.fac = fac; optCache = {};
  const out = {}, allIds = Object.keys(ITEMS).map(Number);
  for (const spec of Object.keys(SPECS)) {
    const w = W(spec), slots = slotsOf(spec), pool = {}, raid = [], fx = {}, seen = new Set();
    for (const s of slots) {
      pool[s.id] = [];
      for (const o of optionsFor(spec, s.id)) {
        if (!o.item) continue;
        const k = s.id === 'weapon' && o.kind === '2h' ? -o.id : o.id;
        if (!pool[s.id].includes(k)) pool[s.id].push(k);
        if (isRaidRec(o.rec)) raid.push(o.id);
        if (!seen.has(o.id)) { seen.add(o.id); const f = fxv(spec, +o.id); if (f) fx[o.id] = f; }
      }
    }
    const sets = setsFor(spec).map(st => ({ n: st.name, ids: allIds.filter(i => st.has(i)), b: st.b.map(([n, v]) => [n, mapStats(spec, v)]) }));
    const toIds = sel => Object.fromEntries(selPairs(spec, sel).map(([s, it]) => [s, it.i]));
    const c = optimize(spec, 'pre'), C = optimize(spec, 'raid'), sc = scoreSel(spec, c, w), sC = scoreSel(spec, C, w);
    const vec = {}; for (const id of seen) vec[id] = itemVec(spec, ITEMS[id]);
    out[spec] = { w, th: talentHit(spec), slots: slots.map(s => [s.id, s.pair || null]), pool, raid: [...new Set(raid)], fx, sets,
      c: toIds(c), C: toIds(C), test: { cs: sc.score, Cs: sC.score, chit: sc.hit, Chit: sC.hit, vec } };
  }
  return JSON.stringify(out);
};
`;

const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');
const anchor = 'start();\n\n})();';
if (html.split(anchor).length !== 2) throw new Error('point d\'injection introuvable dans index.html');
const page = html.replace(anchor, INJECT + anchor);
const TYPES = { '.json': 'application/json', '.html': 'text/html', '.webp': 'image/webp', '.png': 'image/png', '.svg': 'image/svg+xml' };
const server = http.createServer((req, res) => {
  const u = decodeURIComponent(req.url.split('?')[0]);
  if (u === '/' || u === '/index.html') { res.writeHead(200, { 'Content-Type': 'text/html' }); return res.end(page); }
  const f = path.join(ROOT, path.normalize(u));
  if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(res);
});

(async () => {
  await new Promise(r => server.listen(0, '127.0.0.1', r));
  const port = server.address().port;
  const browser = await chromium.launch(), p = await browser.newPage();
  p.on('pageerror', e => console.error('erreur de page :', e.message));
  await p.route(/^https?:\/\/(?!127\.0\.0\.1)/, r => r.abort());   // pas de Supabase ni de réseau extérieur
  await p.goto(`http://127.0.0.1:${port}/`, { waitUntil: 'load' });
  await p.waitForFunction(() => window.__cfx && document.querySelector('.slot'), null, { timeout: 60000 });
  const res = {};
  for (const fac of ['H', 'A']) res[fac] = JSON.parse(await p.evaluate(f => window.__cfx(f), fac));
  await browser.close(); server.close();

  // Mise en commun des deux factions : seules les pièces et les listes changent d'une faction à l'autre.
  const out = { build: /const BUILD = '([^']+)'/.exec(html)[1], specs: {} }, test = {};
  for (const spec of Object.keys(res.H)) {
    const h = res.H[spec], a = res.A[spec], same = (x, y) => JSON.stringify(x) === JSON.stringify(y);
    const both = (x, y) => same(x, y) ? { B: x } : { H: x, A: y };
    out.specs[spec] = { w: h.w, th: h.th, slots: h.slots, fx: Object.assign({}, a.fx, h.fx), sets: h.sets.concat(a.sets.filter(x => !h.sets.some(y => y.n === x.n))),
      raid: [...new Set(h.raid.concat(a.raid))], pool: both(h.pool, a.pool), c: both(h.c, a.c), C: both(h.C, a.C) };
    test[spec] = { H: h.test, A: a.test };
  }
  fs.writeFileSync(path.join(__dirname, 'addon_opt.json'), JSON.stringify(out));
  if (process.argv[2]) fs.writeFileSync(process.argv[2], JSON.stringify(test));   // contrôles pour les tests de l'addon
  console.log('addon_opt.json :', Object.keys(out.specs).length, 'spés, build', out.build);
})().catch(e => { console.error(e); process.exit(1); });
