// Génère addon/CompagnonForever/Data.lua à partir des données du site (index.html, catalog.json, items.json, classes.json, strats.json).
// Usage : node tools/addon_data.js
// Les listes sont calculées comme sur le site (listSelection / consensusSel), pour chaque faction.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const ROOT = path.join(__dirname, '..');
const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');

// Extrait « const NOM = <littéral> » d'index.html et l'évalue.
function literal(name) {
  const m = new RegExp('const ' + name + ' = ').exec(html);
  if (!m) throw new Error('introuvable : ' + name);
  let i = m.index + m[0].length, depth = 0, start = i, str = null;
  for (; i < html.length; i++) {
    const ch = html[i];
    if (str) { if (ch === '\\') { i++; continue; } if (ch === str) str = null; continue; }
    if (ch === '"' || ch === "'" || ch === '`') { str = ch; continue; }
    if (ch === '{' || ch === '[') depth++;
    else if (ch === '}' || ch === ']') { depth--; if (depth === 0) { i++; break; } }
  }
  const src = html.slice(start, i);
  return vm.runInNewContext('(' + src + ')');
}
const SPECS = literal('SPECS'), HASH = literal('HASH'), CLASSES = literal('CLASSES'), CFG = literal('CFG'), LISTS = literal('LISTS');
const TIER_SRC = literal('TIER_SRC'), TIER_LISTS = literal('TIER_LISTS'), SLOTS = literal('SLOTS'), GROUPS = literal('GROUPS');
const ENCH = literal('ENCH'), ENCH_INFO = literal('ENCH_INFO'), ROLE = literal('ROLE'), W_DEF = literal('W_DEF'), CRAFT = new Set(['lw', 'tailor', 'bs', 'ench', 'craft']);
const BUILD = /const BUILD = '([^']+)'/.exec(html)[1];
const read = f => JSON.parse(fs.readFileSync(path.join(ROOT, f), 'utf8'));
const items = read('items.json'), catalog = read('catalog.json'), cdata = read('classes.json'), strats = read('strats.json');
Object.assign(GROUPS, cdata.groups);
for (const sp in cdata.ench) ENCH[sp] = cdata.ench[sp];
const ITEMS = {}; for (const it of items) ITEMS[it.i] = it;
const CAT = Object.fromEntries(Object.keys(SPECS).map(s => [s, {}]));
for (const r of catalog) if (CAT[r.s]) (CAT[r.s][r.k] = CAT[r.s][r.k] || []).push(r);
const keyOK = (spec, k) => ['2h', 'mh'].includes(k) ? CFG[spec].w.includes(k) : k === 'oh' ? CFG[spec].oh : (k === 'relic' || k === 'ranged') ? CFG[spec].last === k : true;
const hasList = (spec, p) => (p === 'k' || p === 'K') ? [...TIER_SRC[p === 'K' ? 'raid' : 'pre']].filter(f => hasList(spec, f)).length >= 2
  : Object.values(CAT[spec]).some(arr => arr.some(r => (r.p || '').includes(p)));

// Copies des fonctions du site (listSelection, consensusSel) : renvoient { emplacement: ligne du catalogue }.
function consensus(spec, tr, fac) {
  const src = TIER_SRC[tr], votes = r => [...src].filter(f => (r.p || '').includes(f)).length;
  const cat = CAT[spec], ok = r => !r.fac || r.fac === fac;
  const top = (k, n) => (cat[k] || []).filter(r => ok(r) && votes(r) > 0 && keyOK(spec, k)).map((r, i) => ({ r, v: votes(r), i })).sort((a, b) => b.v - a.v || a.i - b.i).slice(0, n);
  const sel = {};
  for (const s of SLOTS) { if (s.pair || s.key === 'weapon' || s.key === 'oh') continue; const t = top(s.key, 1)[0]; if (t) sel[s.id] = t.r; }
  for (const k of ['ring', 'trinket']) { const t = top(k, 2); if (t[0]) sel[k + '1'] = t[0].r; if (t[1]) sel[k + '2'] = t[1].r; }
  const two = top('2h', 1)[0], mh = top('mh', 1)[0], oh = CFG[spec].oh ? top('oh', 1)[0] : null;
  const dw = mh ? (mh.v + (oh ? oh.v : 0)) / (oh ? 2 : 1) : 0;
  if (two && (two.v >= dw || !mh)) sel.weapon = two.r; else if (mh) { sel.weapon = mh.r; if (oh) sel.offhand = oh.r; }
  return sel;
}
function selection(spec, p, fac) {
  if (p === 'k') return consensus(spec, 'pre', fac);
  if (p === 'K') return consensus(spec, 'raid', fac);
  const sel = {}, has = r => (r.p || '').includes(p) && (!r.fac || r.fac === fac), cat = CAT[spec];
  for (const s of SLOTS) { if (s.pair || s.key === 'weapon' || s.key === 'oh') continue; const r = (cat[s.key] || []).find(has); if (r) sel[s.id] = r; }
  for (const k of ['ring', 'trinket']) { const rs = (cat[k] || []).filter(has); if (rs[0]) sel[k + '1'] = rs[0]; if (rs[1]) sel[k + '2'] = rs[1]; }
  const two = (cat['2h'] || []).find(has), mh = (cat.mh || []).find(has), oh = (cat.oh || []).find(has);
  if (two) sel.weapon = two; else if (mh) sel.weapon = mh;
  if (oh && !two) sel.offhand = oh;
  return sel;
}
const num = x => String(Math.round(x * 100) / 100).replace('.', ',');
function srcText(r, fac) {
  const it = ITEMS[r.i] || {};
  if (r.g === 't05') return `Suite T0.5, étape ${r.step}`;
  if (r.g === 'pix') return `Pix Xizzix, ${r.tur} Réals`;
  if (it.d && !CRAFT.has(r.g)) return `${GROUPS[r.g] || ''}, ${it.d[1]}${it.d[2] ? ` (${num(it.d[2])} %)` : ''}`;
  if (r.g === 'quest' && r.ln && r.ln.length) { const l = r.ln.find(x => !x[0] || x[0] === fac) || r.ln[0]; return 'Quête « ' + l[2] + ' »'; }
  if (r.src && (['quest', 'rep', 'rare', 'vendor', 'pvp'].includes(r.g) || /^o_/.test(r.g)) && !it.d) return r.src.replace(/\.$/, '');
  return GROUPS[r.g] || r.src || '';
}

// --- calcul ---
const used = {}, sel = {}, specOut = {};
const SLOT_IDS = SLOTS.map(s => s.id);
for (const spec of Object.keys(SPECS)) {
  const lists = [...new Set(TIER_LISTS.pre.concat(TIER_LISTS.raid))].filter(p => !['c', 'C'].includes(p) && hasList(spec, p));
  sel[spec] = {};
  for (const p of lists) {
    const per = {};
    for (const fac of ['H', 'A']) {
      const s = selection(spec, p, fac), o = {};
      for (const id of SLOT_IDS) {
        const r = s[id]; if (!r) continue;
        const iid = fac === 'A' && r.ia ? r.ia : r.i;
        o[id] = iid;
        const key = spec + ':' + iid;
        if (!used[key]) used[key] = { r, fac };
      }
      per[fac] = o;
    }
    sel[spec][p] = JSON.stringify(per.H) === JSON.stringify(per.A) ? { B: per.H } : per;
  }
  const cls = Object.keys(CLASSES).find(c => CLASSES[c].specs.includes(spec));
  const ench = {};
  for (const [k, t] of Object.entries(ENCH[spec] || {})) {
    const cand = Object.keys(ENCH_INFO).map(n => { const i = t.indexOf(n), j = i < 0 ? t.indexOf(n.replace(/^Enchant /, '')) : i; return [j, n]; })
      .filter(([j]) => j >= 0).sort((a, b) => a[0] - b[0]).map(x => x[1]).filter((n, i, L) => !L.some(o => o !== n && o.startsWith(n) && t.includes(o)));
    const pick = two => cand.find(n => /2H/.test(n) === two) || cand[0];
    const e = n => n && ENCH_INFO[n] ? [ENCH_INFO[n].fx, ENCH_INFO[n].fr, ENCH_INFO[n].w] : [t, '', ''];
    ench[k] = k === 'weapon' && cand.length > 1 ? { two: e(pick(true)), one: e(pick(false)) } : e(cand[0]);
  }
  specOut[spec] = { n: SPECS[spec], c: cls, h: HASH[spec], lists, ench };
}
// builds de talents conseillés (builds.json, relevés sur wowtbc.gg) avec la place de chaque talent dans l'arbre
const builds = fs.existsSync(path.join(ROOT, 'builds.json')) ? read('builds.json') : { builds: {} };
// un build JcJ par spé, à la suite des builds de raid (builds_pvp.json, tools/pvp_builds.py)
if (fs.existsSync(path.join(ROOT, 'builds_pvp.json'))) for (const [s, l] of Object.entries(read('builds_pvp.json').builds)) builds.builds[s] = (builds.builds[s] || []).concat(l);
const tal1 = read('talents.json'), tal2 = read('talents2.json');
const TAL = { shaman: { trees: ['Élémentaire', 'Amélioration', 'Restauration'], talents: tal1.talents } };
for (const [c, v] of Object.entries(tal2)) TAL[c] = v;
const treesOut = {};
for (const [spec, arr] of Object.entries(builds.builds || {})) {
  if (!specOut[spec]) continue;
  const cls = Object.keys(CLASSES).find(c => CLASSES[c].specs.includes(spec)), T = TAL[cls];
  if (!T) continue;
  treesOut[cls] = T.trees;
  const byId = {}; for (const t of T.talents) byId[t.id] = t;
  specOut[spec].builds = arr.map(b => ({ n: b.n, d: b.d || '', pts: b.pts, url: b.url || '', ...(b.pvp ? { pvp: 1, src: b.src, read: b.read, pop: b.pop || '' } : {}),
    t: Object.entries(b.tal).map(([id, rk]) => { const t = byId[id]; return t ? [t.t + 1, t.r + 1, t.c + 1, rk, t.m, t.n] : null; })
      .filter(Boolean).sort((a, b2) => a[0] - b2[0] || a[1] - b2[1] || a[2] - b2[2]) }));
}
// stats d'un objet (champ st d'items.json), sans les dégâts d'arme
function statsOf(st) {
  const o = {};
  for (const tok of String(st || '').split(' ')) { const m = /^([a-z]+)(-?[\d.]+)$/.exec(tok); if (m && !['dmg', 'spd', 'dps'].includes(m[1])) o[{ mpf: 'mp5', hpf: 'hp5' }[m[1]] || m[1]] = +m[2]; }
  return o;
}
// rôle, plafond de toucher et toucher des talents de chaque spé (ROLE et W_DEF du site)
const DEF_TAL = { ppal: 20, prot: 20 };  // Anticipation : +20 en défense
for (const spec of Object.keys(specOut)) {
  const w = W_DEF[spec] || {}, role = ROLE[spec] || 'melee';
  specOut[spec].role = role;
  specOut[spec].cap = w.cap || (role === 'caster' ? 17 : 8);
  specOut[spec].thit = w.thit != null ? w.thit : ({ enh: 2, elem: 5 }[spec] || 0);
  if (role === 'tank') specOut[spec].tdef = DEF_TAL[spec] || 0;
}
// Calcul selon les poids (relevé sur le site par tools/addon_opt.js) : listes c et C, et de quoi refaire le calcul en jeu
// à partir des pièces que porte le joueur (liste « m »).
const OPT = fs.existsSync(path.join(__dirname, 'addon_opt.json')) ? read('tools/addon_opt.json') : null;
if (!OPT) console.warn('tools/addon_opt.json absent : lancez d\'abord node tools/addon_opt.js');
const optOut = {}, poolStr = [], poolIx = {};
const poolRef = l => { const k = l.slice().sort((a, b) => Math.abs(a) - Math.abs(b)).join(' '); if (poolIx[k] == null) { poolIx[k] = poolStr.length + 1; poolStr.push(k); } return poolIx[k]; };
const optIds = new Set();
const { bisOf, useful, ARMOR, OWN } = require('./addon_suit.js');
if (OPT) for (const [spec, o] of Object.entries(OPT.specs)) {
  if (!specOut[spec]) continue;
  for (const p of ['c', 'C']) { sel[spec][p] = o[p]; if (!specOut[spec].lists.includes(p)) specOut[spec].lists.push(p); }
  const pool = {};
  for (const [f, P] of Object.entries(o.pool)) { pool[f] = {}; for (const [slot, l0] of Object.entries(P)) {
    // un tank ne porte que son type d'armure : le calcul en jeu ne lui propose pas les pièces des autres spés de la classe
    const cl = specOut[spec].c, l = specOut[spec].role !== 'tank' ? l0 : l0.filter(i => { const a = ARMOR[ITEMS[Math.abs(i)].t]; return a == null || a === OWN[cl]; });
    pool[f][slot] = poolRef(l); for (const i of l) optIds.add(Math.abs(i)); } }
  const raid = {}; for (const i of o.raid) raid[i] = 1;
  optOut[spec] = { w: o.w, th: o.th, slots: o.slots.map(([a, b]) => b ? [a, b] : [a]), fx: o.fx, raid, pool,
    sets: o.sets.map(st => ({ n: st.n, ids: st.ids, b: st.b })) };
  specOut[spec].lists.push('m');
}
// recette du catalogue (pour la source) de chaque objet
const recOf = {};
for (const r of catalog) { if (!recOf[r.i]) recOf[r.i] = { r, fac: 'H' }; if (r.ia && !recOf[r.ia]) recOf[r.ia] = { r, fac: 'A' }; }
for (const { r, fac } of Object.values(used)) { const id = fac === 'A' && r.ia ? r.ia : r.i; recOf[id] = { r, fac }; }
// infos des objets : nom FR, nom EN, qualité, source, deux mains, stats (avec les stats d'appoint « ua » comme le site),
// DPS de l'arme, type (1 arme à distance, 2 arme de jet ou relique)
const itemOut = {};
for (const it of items) {
  const x = recOf[it.i], src = x ? srcText(x.r, x.fac) : (it.d ? it.d[1] : '');
  const st = statsOf(it.st);
  for (const tok of String(it.ua || '').split(' ')) { const m = /^([a-z]+)([\d.]+)$/.exec(tok); if (m) st[m[1]] = (st[m[1]] || 0) + parseFloat(m[2]); }
  const dps = (/(?:^| )dps([\d.]+)/.exec(it.st || '') || [])[1];
  itemOut[it.i] = [it.f || it.n || '', it.n || '', it.q || 1, src, it.s === 'Two-Hand' ? 1 : 0, st, dps ? +dps : 0, it.s === 'Ranged' ? 1 : /^(Thrown|Relic)$/.test(it.s) ? 2 : 0];
}
// talents qui donnent du toucher : [arbre, rangée, colonne, toucher par rang] (positions du jeu, à partir de 1)
const CLASS_TOKEN_OF = { shaman: 'SHAMAN', warrior: 'WARRIOR', rogue: 'ROGUE', druid: 'DRUID', hunter: 'HUNTER', paladin: 'PALADIN', priest: 'PRIEST', warlock: 'WARLOCK', mage: 'MAGE' };
const hitTal = { SHAMAN: [[3, 1, 3, [1, 2, 3, 4, 5]]] };
// nom français de chaque talent -> [arbre, rangée, colonne, rang max] (positions du jeu, à partir de 1), pour les clients
// qui ne donnent que le nom et le rang (talents lus par C_Traits ou C_SpecializationInfo)
// pièces de chaque raid (catalogue, groupes hyjal / barrow / ony, puis les autres pièces des mêmes boss), pour la soft réserve
const RAIDS = [['barrow', 'Profondeurs des Saisons', ['Profondeurs des Saisons', 'Barrow Deeps']], ['hyjal', "Sommet d'Hyjal", ["Sommet d'Hyjal", 'Hyjal Summit', 'Hyjal']], ['ony', "Repaire d'Onyxia", ['Onyxia']]];
const raidIds = {}, bossRaid = {};
for (const [k] of RAIDS) raidIds[k] = new Set();
for (const r of catalog) if (raidIds[r.g]) for (const i of [r.i, r.ia]) if (i && ITEMS[i]) { raidIds[r.g].add(i); const d = ITEMS[i].d; if (d) bossRaid[d[0]] = r.g; }
for (const it of items) if (it.d && bossRaid[it.d[0]]) raidIds[bossRaid[it.d[0]]].add(it.i);
const raidsOut = RAIDS.map(([k, n, m]) => ({ k, n, m, ids: [...raidIds[k]].sort((a, b) => a - b) }));
// pièces de raid des listes BiS phase 1 de chaque spé : wowtbc.gg (srw) et ConquestCapped (src)
const alt1 = read('sources/wowtbc_alt.json').specs, bis1 = bisOf(catalog), RAID_ALL = new Set(raidsOut.flatMap(R => R.ids));
for (const spec of Object.keys(optOut)) {
  const o = bis1[spec] || { wt: [], cc: [] };
  optOut[spec].srw = poolRef(o.wt.filter(i => RAID_ALL.has(i))); optOut[spec].src = poolRef(o.cc.filter(i => RAID_ALL.has(i)));
  // autres pièces intéressantes : { id, écart × 10, … }, de la meilleure à la moins bonne
  optOut[spec].sra = (alt1[spec] || []).filter(([i, d]) => d >= -2 && RAID_ALL.has(i) && ITEMS[i] && !o.wt.includes(i) && !o.cc.includes(i)
    && useful(spec, specOut[spec].c, specOut[spec].role, ITEMS[i], statsOf(ITEMS[i].st))).flatMap(([i, d]) => [i, Math.round(d * 10)]);
}
const talNames = {};
for (const [c, T] of Object.entries(TAL)) { const k = CLASS_TOKEN_OF[c]; talNames[k] = {}; for (const t of T.talents) talNames[k][t.n] = [t.t + 1, t.r + 1, t.c + 1, t.m]; }
for (const [c, v] of Object.entries(tal2)) for (const t of v.talents) if (t.hit) (hitTal[{ shaman: 'SHAMAN', warrior: 'WARRIOR', rogue: 'ROGUE', druid: 'DRUID', hunter: 'HUNTER', paladin: 'PALADIN', priest: 'PRIEST', warlock: 'WARLOCK', mage: 'MAGE' }[c]] = hitTal[{ shaman: 'SHAMAN', warrior: 'WARRIOR', rogue: 'ROGUE', druid: 'DRUID', hunter: 'HUNTER', paladin: 'PALADIN', priest: 'PRIEST', warlock: 'WARLOCK', mage: 'MAGE' }[c]] || []).push([t.t + 1, t.r + 1, t.c + 1, t.hit]);

// --- écriture Lua ---
const q = s => '"' + String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n') + '"';
const lua = v => {
  if (v === null || v === undefined) return 'nil';
  if (typeof v === 'number') return String(v);
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'string') return q(v);
  if (Array.isArray(v)) return '{' + v.map(lua).join(',') + '}';
  return '{' + Object.entries(v).map(([k, x]) => (/^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : '[' + (/^\d+$/.test(k) ? k : q(k)) + ']') + '=' + lua(x)).join(',') + '}';
};
const CLASS_TOKEN = { shaman: 'SHAMAN', warrior: 'WARRIOR', rogue: 'ROGUE', druid: 'DRUID', hunter: 'HUNTER', paladin: 'PALADIN', priest: 'PRIEST', warlock: 'WARLOCK', mage: 'MAGE' };
// spé associée à chaque arbre de talents (ordre du jeu), pour proposer la spé au premier lancement
const TREES = { SHAMAN: ['elem', 'enh', 'resto'], WARRIOR: ['arms', 'fury', 'prot'], ROGUE: ['assa', 'combat', 'sub'], DRUID: ['bal', 'cat', 'rdru'], HUNTER: ['bm', 'mm', 'sv'],
  PALADIN: ['hpal', 'ppal', 'ret'], PRIEST: ['disc', 'hpri', 'spri'], WARLOCK: ['aff', 'demo', 'destro'], MAGE: ['arc', 'fire', 'frost'] };
const classes = {}; for (const [c, x] of Object.entries(CLASSES)) classes[CLASS_TOKEN[c]] = { n: x.n, specs: x.specs, trees: treesOut[c] || (TAL[c] && TAL[c].trees) || [] };
for (const s of Object.values(specOut)) s.c = CLASS_TOKEN[s.c];
const listsOut = {}; for (const [k, v] of Object.entries(LISTS)) if (OPT || !['c', 'C'].includes(k)) listsOut[k] = { n: k === 'c' || k === 'C' ? 'Calcul selon les poids' : v.name, s: v.sub, raid: TIER_LISTS.raid.includes(k) && !TIER_LISTS.pre.includes(k) };
if (OPT) listsOut.m = { n: 'BiS list personnelle', s: 'selon vos pièces portées, vos talents et le cap de toucher' };
const slotsOut = SLOTS.map(s => [s.id, s.label]);
const stratOut = strats.raids.map(R => ({ id: R.id, n: R.n, b: R.b.map(B => [B.id, B.n]) }));
const out = `-- Fichier généré par tools/addon_data.js à partir du site Compagnon Forever (build ${BUILD}). Ne pas modifier à la main.
CompagnonForeverData = ${lua({ version: BUILD, builds: builds.read || '', site: 'https://doomkann.github.io/bis-wow-forever/', slots: slotsOut, classes, trees: TREES, lists: listsOut, specs: specOut, sel, items: itemOut, strats: stratOut, opt: optOut, pools: poolStr, hitTal, talNames, raids: raidsOut })}
`;
const dir = path.join(ROOT, 'addon', 'CompagnonForever');
fs.mkdirSync(dir, { recursive: true });
fs.writeFileSync(path.join(dir, 'Data.lua'), out);
console.log('Data.lua :', (out.length / 1024).toFixed(0), 'Ko ;', Object.keys(itemOut).length, 'objets ;', Object.keys(specOut).length, 'spés ; build', BUILD);
