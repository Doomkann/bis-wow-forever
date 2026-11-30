const fs = require('fs');
const html = fs.readFileSync(require('path').join(__dirname, '..', 'index.html'), 'utf8');
const a = html.indexOf('/* ---------- import depuis le jeu'), b = html.indexOf('function bagHtml');
const ITEMS = {};
const f = new Function('ITEMS', html.slice(a, b) + '\nreturn { parseTooltip };');
const { parseTooltip } = f(ITEMS);
const input = JSON.parse(fs.readFileSync(0, 'utf8'));
const out = {};
for (const [id, x] of Object.entries(input)) {
  const p = parseTooltip(x.lines.map(t => ({ flag: 'w', text: t })), { i: +id, n: x.name, q: x.q });
  out[id] = { item: p.item, unread: p.unread };
}
process.stdout.write(JSON.stringify(out));
