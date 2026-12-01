# Mise à jour des listes

1. `sh tools/fetch_sources.sh` : télécharge les listes wowtbc.gg (dans /tmp/wtbc) et relit Frostyboost (`sources/frostyboost.json`).
2. ConquestCapped bloque les requêtes hors navigateur : ouvrir une page de conquestcapped.com dans un navigateur, exécuter `tools/cc_extract.js` dans la console et remplacer le champ `specs` de `sources/conquestcapped.json` par le résultat (sans les spés du chaman, gérées à la main).
3. `python3 tools/merge_sources.py` : relit aussi les noms français manquants, complète les sources inconnues (tools/fill_sources.py, outof.games), relit les recettes des pièces fabriquées (crafts.json, via outof.games) ; ajoute les objets manquants (infobulles Wowhead, icônes) et remet à jour les listes x, t (wowtbc.gg), b, r (ConquestCapped) et f (Frostyboost). Le chaman garde ses listes w, t, b, r relevées à la main ; seule Frostyboost (f) est relue pour lui.
4. `python3 tools/check_site.py` : vérifie chaque spé et chaque liste.
5. Changer `BUILD` dans index.html (et le `?v=` d'icons.webp) pour forcer les navigateurs à recharger les données.

# Ajouter une classe

1. Ajouter ses spés dans `WTBC` (merge_sources.py), `SPEC` (frostyboost.py), `S` (cc_extract.js) et la liste de fetch_sources.sh.
2. `EXTRA_IDS="<ids du set T0>" python3 tools/merge_sources.py`, puis compléter `T0`, `TRASH` et `NEW` dans `tools/class_extras.py` et le lancer.
3. Talents : traduire les talents de la page `wowtbc.gg/page-data/warcraftforever/talent-calculator/<classe>/page-data.json` dans `talents2.json` (champs t, r, c, m, id, n, d1, dm, ds, ic, req, hit) avec une planche d'icônes `talents-<classe>.webp`.
4. Dans index.html : CLASSES, SPECS, HASH, ROLE, CFG, SPEC_ICON, WTBC, W_DEF, W_UNIT, W_WHY, couleurs (CA), SHORT, repères (N), GAME_CLS.
