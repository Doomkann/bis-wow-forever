# Mise à jour des listes

1. `sh tools/fetch_sources.sh` : télécharge les listes wowtbc.gg (dans /tmp/wtbc) et relit Frostyboost (`sources/frostyboost.json`).
2. ConquestCapped bloque les requêtes hors navigateur : ouvrir une page de conquestcapped.com dans un navigateur, exécuter `tools/cc_extract.js` dans la console et remplacer le champ `specs` de `sources/conquestcapped.json` par le résultat (sans les spés du chaman, gérées à la main).
3. `python3 tools/merge_sources.py` : ajoute les objets manquants (infobulles Wowhead, icônes) et remet à jour les listes x, t (wowtbc.gg), b, r (ConquestCapped) et f (Frostyboost). Le chaman garde ses listes w, t, b, r relevées à la main ; seule Frostyboost (f) est relue pour lui.
4. `python3 tools/check_site.py` : vérifie chaque spé et chaque liste.
5. Changer `BUILD` dans index.html (et le `?v=` d'icons.webp) pour forcer les navigateurs à recharger les données.
