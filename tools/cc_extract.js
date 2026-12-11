// À exécuter dans un onglet ouvert sur conquestcapped.com (le site bloque les requêtes hors navigateur).
// Résultat : l'objet JSON attendu dans sources/conquestcapped.json (champ "specs").
(async () => {
  const S = { arms: 'arms-warrior', fury: 'fury-warrior', prot: 'protection-warrior', assa: 'assassination-rogue', combat: 'combat-rogue', sub: 'subtlety-rogue',
    bal: 'balance-druid', cat: 'feral-dps-druid', bear: 'feral-tank-druid', rdru: 'restoration-druid', bm: 'beast-mastery-hunter', mm: 'marksmanship-hunter', sv: 'survival-hunter',
    hpal: 'holy-paladin', ppal: 'protection-paladin', ret: 'retribution-paladin', shock: 'shockadin-paladin', disc: 'discipline-priest', hpri: 'holy-priest', spri: 'shadow-priest',
    aff: 'affliction-warlock', demo: 'demonology-warlock', destro: 'destruction-warlock' };
  const id = a => { const m = ((a.getAttribute('href') || '') + ' ' + (a.getAttribute('data-wowhead') || '')).match(/item[=\/](\d+)/); return m ? +m[1] : null; };
  const out = {};
  for (const [k, slug] of Object.entries(S)) {
    const r = await fetch(`https://conquestcapped.com/guides/wow-forever/wow-forever-${slug}-bis/`, { credentials: 'include' });
    if (!r.ok) { out[k] = { err: r.status }; continue; }
    const doc = new DOMParser().parseFromString(await r.text(), 'text/html');
    const panels = [...doc.querySelectorAll('.tabs [role=tabpanel], .tabs .tabs__panel')];
    const rows = p => [...p.querySelectorAll('tr')].slice(1).map(tr => { const td = [...tr.children]; return [td[0]?.textContent.trim(), [...(td[1]?.querySelectorAll('a') || [])].map(id).filter(Boolean).join('/'), (td[2]?.textContent.trim() || '').slice(0, 90)]; });
    const o = {};
    doc.querySelectorAll('details').forEach(d => { const s = d.querySelector('summary')?.textContent.trim(); const ids = [...new Set([...d.querySelectorAll('table a')].map(id).filter(Boolean))]; if (s && ids.length) o[s] = ids; });
    out[k] = { m: doc.querySelector('meta[property="article:modified_time"], meta[property="og:article:modified_time"]')?.content || '', b: panels[0] ? rows(panels[0]) : [], r: panels[1] ? rows(panels[1]) : [], o };
  }
  return out;
})()
