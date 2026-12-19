#!/bin/sh
# Télécharge les listes wowtbc.gg (29 spés) et la page Frostyboost, puis relit Frostyboost.
# ConquestCapped bloque les requêtes hors navigateur : voir tools/cc_extract.js.
set -e
cd "$(dirname "$0")/.."
W=${WTBC_DIR:-/tmp/wtbc}; mkdir -p "$W"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130 Safari/537.36"
for s in enhancement-shaman restoration-shaman elemental-shaman arms-warrior fury-warrior protection-warrior assassination-rogue combat-rogue subtlety-rogue balance-druid feral-dps-druid feral-tank-druid restoration-druid beast-mastery-hunter marksmanship-hunter survival-hunter holy-paladin protection-paladin retribution-paladin shockadin-paladin discipline-priest holy-priest shadow-priest affliction-warlock demonology-warlock destruction-warlock arcane-mage fire-mage frost-mage; do
  curl -sfL -A "$UA" -o "$W/$s.json" "https://wowtbc.gg/page-data/warcraftforever/bis-list/$s/page-data.json" || echo "wowtbc.gg : échec pour $s"
done
curl -sfL -A "$UA" -o /tmp/frostyboost.html "https://frostyboost.com/blog/guides/wow-forever-bis-list"
python3 tools/frostyboost.py /tmp/frostyboost.html sources/frostyboost.json
