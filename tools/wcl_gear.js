// À exécuter dans un onglet ouvert sur forever.warcraftlogs.com (outil javascript du navigateur ou console).
// Relève l'équipement des 10 meilleurs joueurs de chaque boss (pages « All Stars » des classements),
// pour chaque spé et chaque raid de WoW Forever. Un joueur ne compte qu'une fois par spé (sa meilleure place).
// Résultat : le champ « specs » de sources/warcraftlogs.json :
//   { spé: { n: joueurs, z: {raid: lignes lues}, f: { position: [[id, joueurs], ...] }, t: { "longueur.rang": [[id, joueurs], ...] } } }
// f : les 14 premiers emplacements, chemise et tabard retirés (0 tête, 1 cou, 2 épaules, 3 torse, 4 taille, 5 jambes, 6 pieds,
// 7 poignets, 8 mains, 9-10 doigts, 11-12 bijoux, 13 dos). t : les armes qui suivent (main droite, main gauche, distance ou relique),
// rangées selon leur nombre ; tools/merge_sources.py les classe d'après le type de l'objet.
(async () => {
  const Z = [[3002, 20], [3003, 10], [3001, 40]];
  const S = { arms: ['Warrior', 'Arms', 'dps'], fury: ['Warrior', 'Fury', 'dps'], prot: ['Warrior', 'Protection', 'dps'],
    assa: ['Rogue', 'Assassination', 'dps'], combat: ['Rogue', 'Combat', 'dps'], sub: ['Rogue', 'Subtlety', 'dps'],
    bal: ['Druid', 'Balance', 'dps'], cat: ['Druid', 'Feral', 'dps'], bear: ['Druid', 'Guardian', 'dps'], rdru: ['Druid', 'Restoration', 'hps'],
    bm: ['Hunter', 'Beast Mastery', 'dps'], mm: ['Hunter', 'Marksmanship', 'dps'], sv: ['Hunter', 'Survival', 'dps'],
    hpal: ['Paladin', 'Holy', 'hps'], ppal: ['Paladin', 'Protection', 'dps'], ret: ['Paladin', 'Retribution', 'dps'],
    disc: ['Priest', 'Discipline', 'hps'], hpri: ['Priest', 'Holy', 'hps'], spri: ['Priest', 'Shadow', 'dps'],
    enh: ['Shaman', 'Enhancement', 'dps'], elem: ['Shaman', 'Elemental', 'dps'], resto: ['Shaman', 'Restoration', 'hps'],
    aff: ['Warlock', 'Affliction', 'dps'], demo: ['Warlock', 'Demonology', 'dps'], destro: ['Warlock', 'Destruction', 'dps'],
    arc: ['Mage', 'Arcane', 'dps'], fire: ['Mage', 'Fire', 'dps'], frost: ['Mage', 'Frost', 'dps'] };
  const only = (window.WCL_ONLY || Object.keys(S));
  const out = {};
  for (const sp of only) {
    const [cls, spec, metric] = S[sp];
    const players = new Map(), perZone = {};
    for (const [z, size] of Z) {
      const url = `/zone/rankings/table/${z}/${metric}/0/3/${size}/1/${cls}/${encodeURIComponent(spec)}/0/0/0/0/0/?search=&page=1&affixes=0&faction=0&dpstype=rdps&restricted=0&includeProgressMap=true&externalBuffs=0`;
      const r = await fetch(url, { credentials: 'include' });
      if (!r.ok) { perZone[z] = 'err ' + r.status; continue; }
      const t = await r.text();
      // équipement de chaque ligne (row-<boss>-<rang>), dans l'ordre de la page
      const gear = {};
      for (const m of t.matchAll(/talentsAndGear\["(row-\d+-\d+)"\]\.gear\.push\(\{\s*name: "[^"]*",\s*icon: "([^"]*)",[^}]*?id: (\d+),/g)) {
        if (/^inv_shirt/.test(m[2]) || !+m[3]) continue;
        (gear[m[1]] = gear[m[1]] || []).push(+m[3]);
      }
      // noms des joueurs : les lignes des tableaux de boss suivent l'ordre de l'équipement ; les premiers tableaux de la page sont des résumés
      const doc = new DOMParser().parseFromString(t, 'text/html');
      const names = [...doc.querySelectorAll('tr[id^="row-"]')].map(tr => (tr.querySelector('a.main-table-player') || {}).textContent || '').map(s => s.trim());
      const keys = Object.keys(gear), off = names.length - keys.length;
      let seen = 0;
      keys.forEach((k, i) => {
        const nm = names[off + i] || k, g = gear[k];
        if (!g || g.length < 15) return;
        seen++;
        if (!players.has(nm)) players.set(nm, g);
      });
      perZone[z] = seen;
    }
    const F = {}, T = {}, add = (o, k, id) => { o[k] = o[k] || {}; o[k][id] = (o[k][id] || 0) + 1; };
    for (const g of players.values()) {
      g.slice(0, 14).forEach((id, pos) => add(F, pos, id));
      const tail = g.slice(14);
      tail.forEach((id, i) => add(T, tail.length + '.' + i, id));
    }
    const top = o => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, Object.entries(v).map(([id, c]) => [+id, c]).sort((a, b) => b[1] - a[1]).slice(0, 8)]));
    out[sp] = { n: players.size, z: perZone, f: top(F), t: top(T) };
  }
  return out;
})()
