// Pièces de raid proposées en Smart SR (« Ma spé », « Me proposer » et réponses !sr de l'addon), pour la spé exacte :
//   1. BiS : la pièce n° 1 de chaque emplacement dans les listes phase 1 de wowtbc.gg (lettre y) et de ConquestCapped (lettre p) ;
//   2. intéressantes : les remplacements de wowtbc.gg à 2 points au plus de la pièce n° 1 (sources/wowtbc_alt.json), si la pièce est du type
//      d'armure de la classe, avec peu de stats perdues, et de l'endurance ou de la défense pour un tank (useful).
// Sans le filtre de la 2e règle, wowtbc.gg donne du tissu à un paladin Vindicte ; sans la 2e règle, il y a trop peu de choix.
'use strict';
const ARMOR = { Cloth: 0, Leather: 1, Mail: 2, Plate: 3 };
const OWN = { warrior: 3, paladin: 3, hunter: 2, shaman: 2, rogue: 1, druid: 1, priest: 0, warlock: 0, mage: 0 };
// { spé: { wt: [ids], cc: [ids] } }
function bisOf(catalog) {
  const out = {};
  for (const r of catalog) for (const [k, ch] of [['wt', 'y'], ['cc', 'p']]) {
    if (!(r.p || '').includes(ch)) continue;
    const o = out[r.s] = out[r.s] || { wt: [], cc: [] };
    for (const i of [r.i, r.ia]) if (i && !o[k].includes(i)) o[k].push(i);
  }
  return out;
}
// coût approché d'un point de stat, pour comparer des stats différentes
const COST = { str: 1, agi: 1, sta: 1, int: 1, spi: 1, mp5: 2.5, hp5: 2.5, ap: 0.5, rap: 0.4, fap: 0.4, crit: 14, mcrit: 14, scrit: 14, hit: 10, shit: 10, exp: 10, haste: 10,
  sp: 0.85, sd: 0.85, dmag: 0.85, heal: 0.45, def: 1.5, dodge: 12, parry: 15, blkp: 5, blk: 0.65 };
const DEF = ['sta', 'def', 'dodge', 'parry', 'blkp', 'blk', 'hp5'], SPELL = ['sp', 'sd', 'dmag', 'heal', 'scrit', 'shit'];
function wasted(spec, cls, role) {
  const w = new Set();
  // Choc sacré : lanceur en plaques, la force lui sert aussi
  if (spec === 'shock') return new Set(['agi', 'ap', 'rap', 'fap', 'mcrit', 'def', 'dodge', 'parry', 'blkp', 'blk', 'heal']);
  if (role === 'caster' || role === 'healer') { for (const k of ['str', 'agi', 'ap', 'rap', 'fap', 'exp', 'mcrit', 'def', 'dodge', 'parry', 'blkp', 'blk']) w.add(k); if (role === 'caster') w.add('heal'); return w; }
  const hybrid = ['ret', 'enh', 'ppal'].includes(spec);
  if (!hybrid) for (const k of SPELL) w.add(k); else w.add('heal');
  w.add('spi');
  if (!hybrid && role !== 'ranged' && cls !== 'druid') { w.add('int'); w.add('mp5'); }
  if (role === 'ranged') w.add('str');
  if (role !== 'tank') for (const k of ['def', 'dodge', 'parry', 'blkp', 'blk']) w.add(k);
  return w;
}
// it : objet d'items.json ; st : ses stats lues
function useful(spec, cls, role, it, st) {
  if (it.cls && !it.cls.includes(cls)) return false;
  const a = ARMOR[it.t], armor = a != null;
  if (armor && a !== OWN[cls]) return false;
  // une pièce de soin donne aussi un peu de dégâts des sorts : la part commune compte comme dégâts
  const s = Object.assign({}, st); if (s.heal && s.sd) { if (role === 'healer') delete s.sd; else s.heal = Math.max(0, s.heal - s.sd); }
  if (role !== 'healer' && s.heal && s.heal + (st.sd || 0) > 1.5 * (st.sd || 0)) return false;   // pièce de soigneur
  const w = wasted(spec, cls, role);
  let tot = 0, bad = 0, def = 0;
  for (const [k, x] of Object.entries(s)) { const c = COST[k] && x > 0 ? COST[k] * x : 0; tot += c; if (w.has(k)) bad += c; if (DEF.includes(k)) def += c; }
  const fx = (it.fx || []).join(' ');
  if (it.s === 'Trinket') {
    if ((role === 'caster' || role === 'healer') ? /melee|ranged attack|attack power/i.test(fx) : /spellcast|spells? /i.test(fx)) return false;
  }
  if (tot && bad / tot > 0.15) return false;
  const weapon = /Hand|Ranged|Thrown|Relic/.test(it.s) && it.t !== 'Shield' && it.s !== 'Hands' && it.s !== 'Held In Off-hand';
  if (role === 'tank' && !weapon && it.s !== 'Trinket' && def / (tot || 1) < 0.3) return false;
  return true;
}
module.exports = { bisOf, useful, ARMOR, OWN };
