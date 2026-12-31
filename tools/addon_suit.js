// Pièces de raid proposées en Smart SR (« Ma spé », « Me proposer » et réponses !sr de l'addon) : uniquement la pièce n° 1 de chaque
// emplacement dans les listes BiS phase 1 de wowtbc.gg (lettre y du catalogue) et de ConquestCapped (lettre p), pour la spé exacte.
// Les pièces de remplacement de wowtbc.gg, les autres sources et le calcul selon les poids ne comptent pas (demande du 31 décembre).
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
module.exports = { bisOf, ARMOR, OWN };
