// À exécuter dans un onglet ouvert sur forever.warcraftlogs.com (outil javascript du navigateur ou console).
// Relève les statistiques par spé (score normalisé, max, nombre de parses) des raids de WoW Forever,
// en DPS et en soins, à la médiane (50) et au 95e centile, sur les deux dernières semaines.
// Résultat : le contenu de ranking.json (champ "read" à compléter par la date du jour).
(async () => {
  const Z = [[3002, 'Sommet d\'Hyjal', 20], [3003, 'Profondeurs des Saisons', 10], [3001, 'Onyxia', 40]];
  const M = [['dps', 'DPS'], ['hps', 'Healers']];
  const P = [50, 95];
  const num = s => +String(s).replace(/[^\d.]/g, '');
  const out = { source: 'https://forever.warcraftlogs.com/', zones: [], data: {} };
  for (const [z, n, size] of Z) {
    out.zones.push({ id: z, n, size });
    out.data[z] = {};
    for (const [m, cls] of M) {
      out.data[z][m] = {};
      for (const p of P) {
        const url = `/zone/statistics/table/${z}/${m}/0/3/${size}/1/${p}/1/14/0/${cls}/Any/All/0/normalized/single/0/-1/?keystone=15&dpstype=rdps`;
        const r = await fetch(url, { credentials: 'include' });
        if (!r.ok) { out.data[z][m][p] = { err: r.status }; continue; }
        const doc = new DOMParser().parseFromString(await r.text(), 'text/html');
        out.data[z][m][p] = [...doc.querySelectorAll('table.summary-table tbody tr')].map(tr => {
          const td = [...tr.querySelectorAll('td')];
          return [td[0].textContent.trim(), td[1].textContent.trim(), num(td[2].textContent), num(td[3].textContent), num(td[4].textContent)];
        });
      }
    }
  }
  return out;
})()
