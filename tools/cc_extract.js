// À exécuter dans un onglet ouvert sur conquestcapped.com (le site bloque les requêtes hors navigateur).
// Résultat : l'objet JSON attendu dans sources/conquestcapped.json (champ "specs").
(async () => {
  const S = { arms: 'arms-warrior', fury: 'fury-warrior', prot: 'protection-warrior', assa: 'assassination-rogue', combat: 'combat-rogue', sub: 'subtlety-rogue',
    bal: 'balance-druid', cat: 'feral-dps-druid', bear: 'feral-tank-druid', rdru: 'restoration-druid', bm: 'beast-mastery-hunter', mm: 'marksmanship-hunter', sv: 'survival-hunter',
    hpal: 'holy-paladin', ppal: 'protection-paladin', ret: 'retribution-paladin', shock: 'shockadin-paladin', disc: 'discipline-priest', hpri: 'holy-priest', spri: 'shadow-priest',
    aff: 'affliction-warlock', demo: 'demonology-warlock', destro: 'destruction-warlock',
    arc: 'arcane-mage', fire: 'fire-mage', frost: 'frost-mage' };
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
    // Les onglets sont repérés par leur nom : depuis le 11 décembre, certaines pages ouvrent sur « Phase 1 Raid BiS » avant le pré-raid.
    const tabs = [...doc.querySelectorAll('.tabs [role=tab], .tabs .tabs__tab')].map(t => t.textContent.trim());
    const pick = re => { const i = tabs.findIndex(t => re.test(t)); return i >= 0 && panels[i] ? rows(panels[i]) : []; };
    const b = tabs.length ? pick(/^pre-raid bis/i) : (panels[0] ? rows(panels[0]) : []);
    const rr = tabs.length ? pick(/^realistic pre-raid/i) : (panels[1] ? rows(panels[1]) : []);
    const p1 = pick(/phase 1 raid/i);
    out[k] = { m: doc.querySelector('meta[property="article:modified_time"], meta[property="og:article:modified_time"]')?.content || '', b, r: rr, o, ...(p1.length ? { p1 } : {}), tabs };
  }
  return out;
})()
