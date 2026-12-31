# Mise à jour des listes

1. `sh tools/fetch_sources.sh` : télécharge les listes wowtbc.gg (dans /tmp/wtbc) et relit Frostyboost (`sources/frostyboost.json`).
2. ConquestCapped bloque les requêtes hors navigateur : ouvrir une page de conquestcapped.com dans un navigateur, exécuter `tools/cc_extract.js` dans la console et remplacer le champ `specs` de `sources/conquestcapped.json` par le résultat (sans les spés du chaman, gérées à la main). Les onglets sont choisis par leur nom (« Pre-Raid BiS », « Realistic Pre-Raid BiS ») : depuis le 11 décembre, 17 pages ouvrent sur « Phase 1 Raid BiS ». Cette liste de raid est gardée dans le champ `p1` et devient la liste p (Phase 1). Le druide farouche est à `wow-forever-feral-druid-bis` depuis décembre.
3. `python3 tools/merge_sources.py` : relit aussi les noms français manquants, complète les sources inconnues (tools/fill_sources.py, outof.games), relit les recettes des pièces fabriquées (crafts.json, via outof.games) ; ajoute les objets manquants (infobulles Wowhead, icônes) et remet à jour les listes x, t (wowtbc.gg), b, r (ConquestCapped) et f (Frostyboost). Le chaman garde ses listes w, t, b, r relevées à la main ; seule Frostyboost (f) est relue pour lui.
4. `python3 tools/check_site.py` : vérifie chaque spé et chaque liste.
5. Changer `BUILD` dans index.html (et le `?v=` d'icons.webp) pour forcer les navigateurs à recharger les données.

# Ajouter une classe

1. Ajouter ses spés dans `WTBC` (merge_sources.py), `SPEC` (frostyboost.py), `S` (cc_extract.js) et la liste de fetch_sources.sh.
2. `EXTRA_IDS="<ids du set T0>" python3 tools/merge_sources.py`, puis compléter `T0`, `TRASH` et `NEW` dans `tools/class_extras.py` et le lancer.
3. Talents : traduire les talents de la page `wowtbc.gg/page-data/warcraftforever/talent-calculator/<classe>/page-data.json` dans `talents2.json` (champs t, r, c, m, id, n, d1, dm, ds, ic, req, hit) avec une planche d'icônes `talents-<classe>.webp`.
4. Dans index.html : CLASSES, SPECS, HASH, ROLE, CFG, SPEC_ICON, WTBC, W_DEF, W_UNIT, W_WHY, couleurs (CA), SHORT, repères (N), GAME_CLS.

# Notes de patch

- `patchnotes.json` : `updated` (date de relecture) et `entries`, la plus récente en premier. Chaque entrée : `d` (AAAA-MM-JJ), `t` (titre), `src` (liste de [nom, url]), `site` (facultatif : ce qui a changé sur le site), `b` (liste de [classe, texte] ; classe = shaman, warrior, rogue, druid, hunter, paladin, priest, warlock, mage ou all).
- Sources : l'article de correctifs WoW Forever de Blizzard (news.blizzard.com, mis à jour en continu) et le résumé de ConquestCapped (conquestcapped.com/guides/wow-forever/wow-forever-patch-notes/).
- Le site affiche le bouton « Notes de patch » sous le titre, avec « nouveau » tant que le visiteur n'a pas ouvert la dernière entrée.
- Consigne de Doomkann (12 décembre) : à chaque lancement, quelle que soit la tâche, faire d'abord un petit check des notes de patch (date de entries[0] contre l'article de correctifs Blizzard) et les ajouter s'il y en a de nouvelles.
- Tâche planifiée « Notes de patch WoW Forever pour le site BiS » (mardi et mercredi, 21 h 13, Paris) : ajoute les nouvelles entrées, lance `tools/refresh_stats.py`, publie.

# Stats des objets

`python3 tools/refresh_stats.py` relit l'infobulle Wowhead de chaque objet et affiche les stats qui ont changé ; `--write` les enregistre dans items.json. Quelques lignes connues pour être mal lues (pénétration des sorts, armure d'enchantement aléatoire, chances de proc) gardent l'ancienne valeur.

# Classement des spés (bouton « Classement des spés », sous les notes de patch)

- `ranking.json` : statistiques par spé de Warcraft Logs Forever (forever.warcraftlogs.com), raids Sommet d'Hyjal (20), Barrow Deeps (10) et Onyxia (40), DPS et soins, médiane (50) et 95e centile, score normalisé sur les deux dernières semaines. Uniquement des logs réels, aucune simulation.
- Mise à jour : ouvrir une page de forever.warcraftlogs.com dans un navigateur, exécuter `tools/wcl_extract.js`, enregistrer le résultat dans `ranking.json` en ajoutant `read` (date du jour) et `note`. Puis changer `BUILD`.
- Un nouveau raid : l'ajouter dans `Z` de wcl_extract.js (id de zone et taille du raid, visibles dans l'adresse des statistiques).

# Liste « Warcraft Logs · meilleurs joueurs » (l)

- `sources/warcraftlogs.json` : équipement des 10 meilleurs joueurs de chaque boss (Sommet d'Hyjal, Barrow Deeps, Onyxia), pour chaque spé ; un joueur compte une fois par spé. Relevé par `tools/wcl_gear.js`, à exécuter dans un onglet ouvert sur forever.warcraftlogs.com ; remplacer le champ `specs` par le résultat et mettre `read` à la date du jour.
- `merge_sources.py` classe chaque pièce d'après son type (les pièces manquantes décalent les positions) et coche « l » sur la pièce la plus portée de chaque emplacement (deux pour les anneaux et les bijoux) ; les autres pièces portées par au moins 2 joueurs deviennent des options. `lg` = part des meilleurs joueurs qui portent la pièce (étiquette « Logs : x % des meilleurs »).
- Les tanks sont classés par Warcraft Logs sur leurs dégâts : leur liste reflète les tanks qui font le plus de dégâts. Le Choc sacré n'existe pas dans les logs (pas de liste l).

# Démoniste (ajouté le 11 décembre)

- Spés aff, demo, destro ; sources : wowtbc.gg, ConquestCapped, Frostyboost et Warcraft Logs (pas de liste Wowhead).
- Talents : `python3 tools/warlock_talents.py` traduit les 52 talents de Forever (calculateur wowtbc.gg) et refait `talents-warlock.webp`.
- T0 : Grande tenue de Brume-funeste (tools/class_extras.py) ; les enchantements ne sont relus que pour le démoniste, ceux des autres spés ont été annotés à la main.
- Stats de base du démoniste (CLS_BASE) estimées d'après Classic.

# Mage (ajouté le 19 décembre)

- Spés arc, fire, frost ; sources : wowtbc.gg (pré-raid et phase 1), Frostyboost et Warcraft Logs (relevé du 19 décembre) ; ConquestCapped (relevé du 29 décembre) (pas de liste Wowhead).
- Talents : `python3 tools/mage_talents.py` (53 talents, via `tools/class_talents.py`, commun au démoniste) refait `talents-mage.webp`.
- T0 : Tenue de parade de magistère (tools/class_extras.py). Stats de base du mage (CLS_BASE) estimées d'après Classic.

# Phases de BiS

- Le sélecteur au-dessus de la feuille propose Pré-raid, Phase 1 (Sommet d'Hyjal, Barrow Deeps, Onyxia) et Phase 2 (désactivé, « bientôt »). En interne, la phase 1 garde la clé `raid` (localStorage `bis-paliers`, listes y, p, K, C).

# Nom et feu follet

- Le site s'appelle « Compagnon Forever » depuis le 19 décembre (titre, onglet, README).
- Le feu follet autour du titre a été retiré le 23 décembre (jugé trop chargé).

# Bonus de set

- Cartes compactes : une ligne par bonus actif et le prochain bonus à atteindre ; « Tout lire » déplie tout (choix gardé dans `bis-sets-full`).

# Guides de classe

- Onglet « Guide » visible pour les classes qui en ont un (`GUIDES` dans index.html) : contenu dans `<template id="guide-tpl-<classe>">` en bas du `<main>`.
- Chasseur (1er décembre) et paladin (19 décembre : Sacré, Protection, Vindicte, Choc sacré ; correctifs jusqu'au 15 décembre). Les cartes `data-gd-spec` encadrent la spé affichée ; les macros ont une version FR et EN (`pre data-l`).


- Bouton soleil / lune à côté des notes de patch ; le choix est gardé dans le navigateur (`bis-theme`), sinon le site suit le réglage du système.
- `python3 tools/light_theme.py` relit la feuille de style d'index.html et régénère, entre les repères « thème clair (généré) », une copie :root[data-theme="light"] de toutes les déclarations de couleur, de fond et de bordure (couleurs neutres inversées, couleurs vives assombries quand elles servent de texte). À relancer après chaque changement de couleurs dans le CSS.
- Les réglages écrits à la main (infobulles restées sombres, classe active, barres du classement…) suivent le bloc généré et ne sont pas touchés par le script.

# Paliers de BiS (pré-raid / raid)

- Grand sélecteur « Pré-raid | Raid » au-dessus de la feuille ; le palier est propre à chaque spé et gardé dans le navigateur (`bis-paliers`).
- Listes du palier Raid : wowtbc.gg « T1 » (lettre y, relue par merge_sources.py pour toutes les spés, chaman compris), ConquestCapped « Phase 1 Raid BiS » (lettre p, champ p1 de sources/conquestcapped.json relevé par cc_extract.js), Warcraft Logs (l, dans les deux paliers), consensus K (y et p) et calcul selon les poids C.
- Une pièce est « de raid » si son groupe est hyjal, barrow ou ony (source wowtbc.gg ou boss du raid). Le calcul selon les poids du palier pré-raid (c) les écarte ; celui du palier raid (C) prend tout.
- Changer de palier applique la liste par défaut du palier (k en pré-raid, K ou y en raid), sauf si la liste visée a été modifiée sans être sauvegardée : le menu s'ouvre alors sans rien écraser.

# Habillage Forever

- Bloc « Habillage Forever » à la fin de la feuille de style (avant le thème clair généré) : fonds sarcelle de vieille carte, cadres bronze, titres en Cinzel (Google Fonts), onglets actifs en ruban turquoise ou plaque bronze. Aucun logo ni visuel de Blizzard.
- Toutes les surfaces passent par des variables (--pl-a, --tile, --doll-a, --top-a…) ; le thème clair « parchemin » les redéfinit à la main dans le bloc `:root[data-theme="light"]` qui suit le bloc généré. Après un changement de couleur, relancer `python3 tools/light_theme.py`.

# Builds de talents conseillés (onglet Talents, ajouté le 23 décembre)

- `builds.json` : pour chaque spé, les builds de raid des guides de classe de wowtbc.gg (`n` nom français, `en` nom d'origine, `d` conseil traduit, `pts` points par arbre, `tal` id du talent → rang, `url`), avec `read` (date du relevé). Les builds « Leveling 1-60 » sont ignorés ; le Choc sacré vient du guide Vindicte.
- Mise à jour : `python3 tools/talent_builds.py` (télécharge les guides dans /tmp/wtbc_guides ; supprimer ce dossier pour relire). Chaque talent est retrouvé par sa place dans l'arbre et chaque build est vérifié avec les règles de l'onglet. Un conseil anglais nouveau fait échouer le script : l'ajouter traduit dans `DESC_FR`. Puis changer `BUILD`.
- Le bloc « Builds conseillés » s'affiche au-dessus des arbres ; « Appliquer ce build » remplace les talents de la spé (bouton « Annuler » pour revenir aux talents d'avant).

# Fond par classe (ajouté le 23 décembre)

- `bg/<classe>.webp` : une capture du kit presse officiel de WoW Forever (blizzard.gamespress.com, « WoW Forever Launch Press Kit »), réduite en 1920 × 1080. Chaman : Darkspear Islands 091 ; druide : Hyjal 032 ; prêtre : Zephras 049 ; chasseur : Riverglades 040 ; voleur : Shendralas 024 ; guerrier : Mulgore 022 ; paladin : raid Hyjal 085 ; mage : Hyjal 025 ; démoniste : Hyjal 030.
- Affichée dans `#scene` (fixe, sous le contenu) avec un voile de la couleur du fond (`--sc-veil*`, thèmes sombre et clair) ; changée par `sceneSet(classe)` à chaque rendu.
- Droits : © Blizzard Entertainment, usage toléré pour un site de fan non commercial (FAQ juridique de Blizzard) ; la mention est dans le pied de page. Ne pas modifier les images au-delà de la taille.
- Lisibilité : voile `--sc-veil*` renforcé, image un peu désaturée ; « Reste à obtenir » et le pied de page ont leur propre fond translucide.

# Titre (23 décembre)

- `<h1>` en deux lignes : « Compagnon » (petites capitales espacées) au-dessus de « Forever » (grandes capitales Cinzel ivoire, liseré et relief bronze, ombres en `drop-shadow`), puis un ornement original en SVG (losange et volutes). Règles en fin de feuille de style, préfixées `:root[data-theme]` pour passer devant le bloc du thème clair généré.

# Stratégies de boss (bouton sous « Classement des spés », ajouté le 23 décembre)

- `strats.json` : `read` (date du relevé) et `raids` (Barrow Deeps, Sommet d'Hyjal, Repaire d'Onyxia ; `vid` = vidéos de tout le raid). Chaque boss (`b`) : `id`, `n`, `sum` (résumé), `roles` (tank, heal, dps), `phases` ([{n, b: [points]}]), `abil` ([nom anglais, effet]), `nerf` (correctifs), `vid` ([{t, u, c, l}] : titre, URL YouTube, chaîne, langue), `src` ([nom, url]), `sure` (haute, moyenne, basse : « sources partagées » ou « peu de sources » s'affiche).
- Ordre des boss : celui des tables de butin de wowtbc.gg. Textes rédigés en français d'après Method, Warcraft Tavern, Icy Veins, Kami Labs, Mamytwink… (voir `src` de chaque boss) ; correctifs des 10, 16 et 17 décembre compris.
- Vidéos : uniquement des liens YouTube trouvés dans des recherches ou des guides, vérifiés (titre et chaîne) ; intégrées via youtube-nocookie. Mettre à jour après chaque correctif de raid.
- Fenêtre `#strat-dlg` (fonctions `stratHtml`, `stratOpen`, attribut `data-sact`) : le fichier n'est chargé qu'à l'ouverture. Le rôle par défaut suit la spé affichée ; raid, boss et mode (texte ou vidéo) sont gardés dans `bis-strat`.

# Addon et import depuis le jeu (retirés le 23 décembre)

- À la demande de Doomkann, le site n'affiche plus rien sur l'addon BisChamanExport : boutons « Importer depuis le jeu » et « Récupérer l'addon », sections « Dans mes sacs » et « L'addon », tuiles correspondantes. Les fonctions JavaScript (readImport, applyImport, bagHtml, downloadAddon…) restent dans index.html sans être appelées ; les pièces déjà importées par un visiteur restent proposées comme options. Le code de sauvegarde du pied de page (« Importer un code ») n'a rien à voir avec l'addon et reste.
- Le bloc « Liste visée / Porté aujourd'hui » et le mode porté ont aussi été retirés (23 décembre) : `ui.mode` reste toujours 'goal', l'onglet Poids des stats compare toujours à la liste visée. Les fonctions du mode porté (modebarHtml, wornbarHtml, state.sp[spec].worn) restent dans le code sans être affichées.

# Addon Compagnon Forever (ajouté le 30 décembre)

- Dossier `addon/CompagnonForever` (toc, Data.lua, Core.lua, Opt.lua, UI.lua), interface 16001, commande `/cf`, sauvegarde `CompagnonForeverDB`. Archive prête : `addon/CompagnonForever.zip` ; `tools/addon_zip.sh` fait aussi `addon/CompagnonForever-<version>.zip` (version lue dans le .toc, non suivie par git) et met à jour `CompagnonForever.zip`. Logo du site (bouclier et épée) en `media/shield.tga` (bouton de la minicarte, titre) et `media/logo.tga` (icône de la liste des addons), rendus depuis favicon.svg. Titre de la fenêtre : `media/title.tga`, le titre du site rendu en image (Cinzel 800, dégradé doré, ombre). Autres titres, onglets et boutons : police Cinzel (`media/Cinzel-700.ttf`, `Cinzel-800.ttf`, licence OFL dans `Cinzel-OFL.txt`, convertie depuis @fontsource/cinzel).
- Version 0.6 (30 décembre) : calcul selon les poids des stats dans l'addon. `node tools/addon_opt.js` ouvre le site en local (copie d'index.html avec une fonction d'export ajoutée, Playwright, réseau extérieur coupé) et écrit `tools/addon_opt.json` : poids W de chaque spé, pièces proposées par emplacement et par faction (optionsFor), effets estimés (fxv), bonus de set (setsFor), toucher des talents par défaut, et les listes c / C du site. À relancer avant `addon_data.js` quand les listes ou les poids changent. `Opt.lua` refait mapStats / itemVec / scoreSel du site (vérifié hors jeu : 32 999 vecteurs identiques, scores des listes c et C identiques pour les 29 spés et les deux factions).
  - Listes de l'addon : « Pour mon personnage » (m, par défaut, calculée en jeu), « Calcul selon les poids » (c / C du site), puis le consensus et les listes des guides.
  - Liste m : part des pièces portées et de la liste c / C complétée par les pièces portées, applique les améliorations une à une (la plus rentable d'abord) ; toucher des talents lu dans le jeu (talents à toucher de talents2.json, Focalisation des flots pour le chaman, +1 % chaman nain), sinon celui du build conseillé. Chaque pièce à changer reçoit un rang et le gain estimé (« n°1 +5 % »), la carte « À obtenir » suit cet ordre.
  - « Cap de toucher prioritaire » (panneau des stats, activé par défaut, réglage par personnage) : si le calcul reste sous le cap, le poids du toucher manquant est multiplié par paliers (2, 3, 5, 8, 13, 21) jusqu'à l'atteindre ; le panneau affiche ce que cela coûte selon les poids. Pas pour les tanks ni les soigneurs.
  - Clic sur une pièce : choix d'une autre pièce parmi toutes celles proposées à la spé, classées selon les poids, avec l'écart par rapport à la liste. Les choix sont gardés par spé, palier et liste (`char.picks`), « Revenir au choix de la liste » les annule.
- `node tools/addon_data.js` régénère `Data.lua` à partir des données du site (mêmes listes que le site, consensus compris, pour chaque faction ; noms FR/EN, sources, enchantements, stratégies). À relancer après chaque mise à jour des listes, puis refaire l'archive.
- Bouton autour de la minicarte (clic gauche : fenêtre, clic droit : butin, glisser pour déplacer ; `/cf minicarte` pour le masquer).
- Onglet « Talents » : builds de raid de builds.json (wowtbc.gg) comparés aux talents du joueur (GetTalentInfo), points manquants en orange, points hors build en gris.
- Compatibilité : les fonctions d'objet passent par C_Item quand GetItemIcon / GetItemInfo n'existent pas (client Forever : GetItemIcon absent, cause des pièces invisibles en 0.3).
- Panneau « Stats de la liste » (à droite de la fenêtre, bouton pour l'afficher ou le masquer) : total des stats des pièces de la liste et caps (toucher : objets + toucher des talents de W_DEF contre le cap de la spé ; défense des tanks contre 440). Les rôles, caps et toucher des talents viennent de ROLE et W_DEF du site (enh 2 %, elem 5 % ajoutés à la main).
- Fenêtre : onglets « Ma liste BiS » (spé, Pré-raid / Phase 1, liste, pièces cochées si portées, dans les sacs ou vues à la banque ; clic droit pour cocher à la main), « Guilde » (besoins partagés) et « Stratégies » (liens vers le site).
- Synchro : préfixe `CmpFvr1`, canaux GUILD et RAID/PARTY. Message `H|1|spé|liste|palier|ids séparés par des points|masque hexadécimal des pièces obtenues` ; `Q|1` demande aux autres de renvoyer le leur.
- Butin : infobulles (« BiS dans la guilde : … ») et fenêtre « Butin : à qui c'est BiS » à l'ouverture du butin ou d'un jet.
- Le site accepte `#strategies`, `#strategies-<raid>` et `#strategies-<boss>` (ids de strats.json) pour ouvrir les stratégies directement.
- Pas encore testé en jeu (testé hors jeu avec deux clients simulés).

# Noms des boss en français (30 décembre)

- `tools/boss_fr.json` : nom anglais → nom français. « officiels » : relevés dans les infobulles françaises de Wowhead (WoW Forever, `dataEnv=16&locale=2`, ligne « Dépouillé sur »). « forever » : boss propres à WoW Forever que Wowhead ne traduit pas, d'après les guides français (Sommet d'Hyjal : Mamytwink, JudgeHype, wowcalc ; Profondeurs des Saisons : ConquestCapped, en partie confirmé par kami-labs).
- `python3 tools/boss_fr.py` les applique : items.json (`d[1]`), classes.json, strats.json (le nom anglais reste dans `en`, affiché en petit à côté du titre de la stratégie), crafts.json, patchnotes.json et index.html. Les noms d'objets anglais (« Bandalar's Grasp ») et les titres de quêtes (« … Must Die ») ne sont pas touchés. À relancer après l'ajout de nouvelles pièces (merge_sources.py remet le nom anglais), puis `node tools/addon_data.js`.
- Addon 0.6.1 : mêmes noms (sources des pièces, stratégies), lecture des talents par C_SpecializationInfo quand GetTalentInfo / GetTalentTabInfo ne répondent pas, `/cf talents` ouvre une fenêtre dont on peut copier le texte.
- Le raid Barrow Deeps s'appelle « Profondeurs des Saisons » sur le site et dans l'addon (nom des guides français) ; le nom anglais reste dans strats.json (`en`) et dans les titres des vidéos. wcl_extract.js et merge_sources.py écrivent directement le nom français.
- Addon 0.6.3 : le client WoW Forever 1.60.1 (interface 16001) n'a plus GetTalentInfo, GetTalentTabInfo ni GetNumTalents ; C_SpecializationInfo.GetTalentInfo exige `tier` et `column`. L'addon lit les talents par l'arbre de traits (C_ClassTalents.GetActiveConfigID, C_Traits), sinon par C_SpecializationInfo.GetTalentInfo({ tier, column, specializationIndex }) ; le nom français du talent (`talNames` dans Data.lua, tiré de talents.json / talents2.json) donne sa place dans l'arbre. Une méthode qui renvoie une erreur n'est plus rappelée de la session.

# Outils de guilde de l'addon (0.7, 30 décembre)

- Fichiers `Guild.lua` (données, messages, événements) et `GuildUI.lua` (volets de l'onglet Guilde, avec les outils de dessin de UI.lua exposés dans `CF._ui`). Données par guilde dans `CompagnonForeverDB.guilds[guilde]` : `sessions` (soft réserves), `loot` (400 attributions au plus), `att` (présence par soirée), `cfg.rank`.
- Onglet Guilde en quatre volets : Membres (l'ancien tableau), Soft réserve, Butin et présence, Préparation du raid.
- Soft réserve : un meneur (rang de guilde ≤ `cfg.rank`, 1 par défaut, ou chef du groupe de raid) ouvre une session pour un raid (Profondeurs des Saisons, Sommet d'Hyjal, Onyxia), 1 ou 2 réserves par joueur, SR+ (+10 par semaine de réserve consécutive sans obtenir la pièce) ou sans. Chaque joueur choisit parmi les pièces du raid (`raids` dans Data.lua), ses BiS d'abord puis le gain selon les poids. La fenêtre de butin affiche les réserves avant les BiS, et un meneur peut annoncer chaque pièce au raid.
- Messages : `S` (session), `R` (réserves d'un joueur, acceptées seulement de ce joueur), `L` (historique partagé par un meneur), `C` (rang des meneurs, envoyé par le maître de guilde : `/cf rang N`). Le champ 8 du message `H` porte la préparation : enchantements manquants, toucher x10, cap, version.
- Historique : relevé dans la discussion (LOOT_ITEM / LOOT_ITEM_SELF) en raid, pièces rares et plus des raids connus ou épiques ailleurs, type SR / BiS / hors spé modifiable par un meneur. Présence : relevée à chaque boss vaincu (ENCOUNTER_END, BOSS_KILL) ou à la main ; tableau des 8 dernières soirées avec le nombre de pièces reçues.
- Préparation : composition (rôles des spés des membres qui ont l'addon), buffs disponibles selon les classes présentes, et par joueur : version de l'addon, enchantements manquants, toucher contre le cap, progression BiS ; bouton « Annoncer les manques au raid ».
- Testé hors jeu avec deux clients simulés (officier et membre), pas encore en jeu.
- 0.8 : la soft réserve se fait par soirée. Volet « Calendrier » (à la place de « Soft réserve ») : liste des soirées à venir, puis la soirée choisie avec l'inscription (Présent, En retard, Peut-être, Absent), les inscrits et la composition prévue, et sa soft réserve (seuls les inscrits réservent ; ouverte jusqu'à l'heure du pull, fermée ou rouverte à la main par un meneur ; 1 ou 2 réserves, SR+ +10 par soirée consécutive). Un meneur crée une soirée (raid, jour, heure du pull) ; les événements de guilde du calendrier du jeu dont le titre nomme un raid deviennent des soirées (C_Calendar, lecture seule, statut d'invitation repris comme inscription). Messages `E` (soirée), `I` (inscription), `R` (réserves), `X` (suppression) ; données dans `guilds[guilde].events`. Le butin reçu est rattaché à la soirée en cours du même raid ; pour une soirée passée, les inscrits non venus sont marqués « pas venu ». Rappel à la connexion pour une soirée dans les 48 h sans inscription.
- 0.9 : seuls les officiers et le maître de guilde (rang de guilde 0 à `cfg.rank`, 1 par défaut, `/cf rang N`) mènent : soirées, composition, fermeture des réserves, historique partagé, annonces. Le chef de groupe n'a plus de droit particulier. Composition de chaque soirée : places par classe (0 = classe fermée, vide = sans limite), joueurs retenus ou remplaçants (clic d'officier sur un inscrit), « Retenir automatiquement » (Présent, En retard, Peut-être, par ordre d'inscription, dans les places et la taille du raid : 10, 20 ou 40), verrou. Composition verrouillée : seuls les retenus réservent et seules leurs réserves comptent au butin ; l'annonce donne les retenus par classe. Messages `K` (verrou et places) et `A` (un joueur), acceptés seulement d'un officier.
- 0.10 : l'onglet Guilde n'a plus que deux volets, Membres (avec la présence aux 8 dernières soirées et les pièces reçues) et Calendrier des raids. Chaque soirée a trois onglets : Soirée (inscription, inscrits, soft réserve), Préparation (groupe de raid pendant la soirée, sinon les inscrits ou retenus : composition, buffs, enchantements, toucher, BiS ; « Annoncer les manques ») et Butin et présence (pièces rattachées à la soirée, venus, inscrits absents, venus sans inscription ; « Relever la présence » pour les officiers en raid). Fenêtre principale haute de 712 pixels (680 avant) : marges en bas de chaque onglet, légende de « Ma liste BiS » raccourcie. Gain de chaque pièce de la liste « Pour mon personnage » exprimé en part de la valeur de la liste calculée (et non plus de l'équipement porté, presque nul à bas niveau) ; les pièces sans gain n'ont plus de rang.
- 0.10.2 (droits) : messages de gestion (E, X, K, A, L, C) acceptés seulement par le canal de guilde et d'un officier (rang de guilde lu dans la liste de guilde, par nom complet avec le royaume) ; plus d'exception pour le créateur d'une soirée. Calendrier du jeu : seuls les événements de guilde (et annonces de guilde) créés par un officier (`invitedBy`) deviennent des soirées ; un événement à venir disparu du calendrier est retiré. Le maître de guilde renvoie le rang des meneurs (`C`) aux membres qui se connectent. Un joueur qui modifie ses propres données ne change que son affichage : les autres clients refusent ses messages.
- 0.11 (PU) : un joueur sans l'addon réserve en écrivant `!sr` suivi du lien de la pièce, en chuchotement ou dans le canal de raid (`!sr` seul : ses réserves et la consigne ; `!sr annuler`). Seuls les joueurs présents dans le groupe de raid sont pris en compte (nom complet, royaume compris) ; un message de quelqu'un d'autre est ignoré sans réponse. Un seul officier traite la commande : le chef du raid s'il est officier, sinon le créateur de la soirée. La soirée visée est celle du raid où l'on se trouve (dans les 2 h avant ou les 6 h après le pull), ouverte de préférence ; la pièce doit tomber dans ce raid. Réponse par chuchotement. Un officier peut aussi saisir la réserve d'un PU (« Ajouter un PU », la cible est proposée). Le PU est compté inscrit et marqué PU. Message `P` (réserves d'un PU), accepté seulement d'un officier par le canal de guilde. L'annonce d'une soirée ouverte rappelle la commande aux PU quand on est en raid.
- 0.11.1 : bouton « Annonce raid » (soft réserve de la soirée) et `/cf sr`, pour le chef du raid ou un officier, en raid : écrit dans le canal de raid la consigne `!sr` (raid, réserves par joueur, SR+, officier à qui chuchoter). L'officier qui enregistre les `!sr` est le chef du raid s'il est officier, sinon le créateur de la soirée s'il est dans le raid, sinon le premier officier du raid par ordre alphabétique (même calcul sur chaque client).
- 0.11.2 : recherche dans le choix des pièces (nom français ou anglais, boss, ou nom de la rencontre : Le Roi sauvage, Conseil des Épines… ; sans tenir compte des accents ni des majuscules). Maj+clic sur un lien de pièce (discussion, sacs) pendant que la recherche a le curseur : la pièce est choisie directement. Pour la réserve d'un PU, les pièces sont rangées par boss, sans BiS ni gain de l'officier.
- 0.11.3 : « Ajouter un PU » inscrit un joueur sans l'addon, avec sa classe et son rôle (cible proposée ; une spé de la classe pour ce rôle sert au compte de la composition et des places par classe) : « Inscrire » seul, ou « Inscrire et réserver ». Maj+clic droit sur un PU dans les inscrits (officier) : le retirer de la soirée (inscription, réserves, composition). Le message `P` porte aussi le statut et la spé du PU (`x` : retiré).
- 0.12 : historique de mes soft réserves (bouton « Mes SR » à côté de « Réserver une pièce ») : une ligne par pièce et par raid, soirées où je l'ai réservée, obtenue ou non (d'après l'historique du butin) ; « Réserver » (avec le bonus SR+ qu'elle rapporterait) la remet sur la soirée choisie si c'est le même raid, que la réserve est ouverte et que je suis inscrit. Dans le choix des pièces, mes pièces déjà réservées sans être obtenues passent en tête, marquées « déjà réservée ». Fonctions `G.myHistory`, `G.pendingMine`.

# Publication CurseForge (30 décembre)

- Projet « Compagnon Forever » créé sur le compte CurseForge de Doomkann : n° 1921088 (adresse prévue : curseforge.com/wow/addons/compagnon-forever), classe Addons, catégorie Guild (plus Boss Encounters, Bags & Inventory), licence All Rights Reserved, diffusion par d'autres sites autorisée, commentaires ouverts. Résumé en anglais (exigé), description en français avec un paragraphe en anglais.
- Fichier « Compagnon Forever 0.12.0 » (`CompagnonForever-0.12.0.zip`), Beta, versions de jeu WoW Forever 1.60.1 et 1.60.2, publication automatique à l'approbation. En attente de la modération de CurseForge.
- Pas encore de captures d'écran : à ajouter depuis le jeu (onglet Media). Pour une nouvelle version : `tools/addon_zip.sh`, puis « Add File » sur le projet.
- Publication automatique : `.github/workflows/curseforge.yml`. À chaque push qui touche l'addon, si la version du .toc n'a ni étiquette `addon-v<version>` ni ligne dans `addon/curseforge-publiees.txt`, le workflow fait le zip et l'envoie à l'API d'envoi de CurseForge (projet 1921088, versions 1.60.1 et 1.60.2, Beta), avec pour note de version la section « ## <version> » de `addon/CHANGELOG.md`, puis pose l'étiquette. Secret nécessaire : `CF_API_TOKEN` (clé d'envoi CurseForge), à créer par Doomkann dans les secrets du dépôt. Pour publier une mise à jour : changer `## Version` dans le .toc et ajouter sa section dans CHANGELOG.md.
- 0.13 (Smart SR) : `Smart.lua`. Une liste par joueur et par raid, classée (SR1 = premier), gardée dans `CompagnonForeverDB.chars[perso].smart[raid]` (la mienne) et `guilds[guilde].smart[raid][nom-royaume]` (les autres, PU compris). Messages `W` (ma liste, envoyée par moi) et `V` (liste d'un PU, par un officier, canal de guilde), en parties de 26 pièces. Rang effectif : position dans la liste, les pièces obtenues il y a plus de 12 h étant retirées (celles obtenues pendant la soirée gardent leur place, donc la suivante reste SR2). Verdict au butin parmi les joueurs du raid : meilleure SR, seule elle gagne, à égalité /rand. Carte « Smart SR » dans chaque soirée (ma liste, demandes des inscrits), éditeur (liste classée à gauche avec flèches, Maj+flèche du haut = SR1 ; pièces du raid à droite avec recherche), fenêtre de butin et annonces selon le verdict. `!sr` + liens : la liste du PU, dans l'ordre (remplace la précédente). L'ancienne soft réserve par soirée (res, SR+, 1 ou 2 pièces) n'est plus affichée.
- 0.14 : dans WoW Forever un personnage s'appelle « Prénom Nom », le prénom n'est pas unique. `UnitName` renvoie (prénom, nom), pas (prénom, royaume) ; les expéditeurs de messages arrivent en « Prénom Nom ». Toujours passer par `CF.unitName(unité)`, `CF.raidName(i)`, `CF.me()` et `CF.short(nom)` (écriture unique, utilisée comme clé partout), jamais `UnitName("player")` seul. `G.rekey` convertit les anciennes clés « Prénom-Royaume ». Limite de SR : `cfg.srMax[raid] = { n, t }`, 15 par défaut, message `M|1|raid|n|date` (officier, canal de guilde). Fenêtres : `UI.openBoard` (SR par joueur ou par pièce) et `CF.showLoot` (butin), toutes deux dans GuildUI.lua. `GetRealmName()` renvoie une chaîne vide en jeu (anciennes clés « Prénom- », corrigé en 0.14.1). Le format des noms dans GetGuildRosterInfo et dans les messages de butin n'est pas confirmé en jeu : les deux écritures (avec ou sans nom) sont gérées.
- 0.15 : spé 1 / spé 2 (`char.s1`, `char.s2`, `CF.mainSpec`, `CF.setGuildSpec`). Le message `H` porte toujours la spé 1, avec la spé 2 en champ 9 (ignoré par les anciennes versions) ; inscriptions faites avec la spé 1.
- 0.15.1 : `G.maxGrade()` (1 = maître de guilde) : « CF:N » dans les informations de guilde (GetGuildInfoText, non confirmé en jeu), sinon `cfg.rank` + 1 (réglage du maître de guilde, message `C|1|rang|date`, relayé par les officiers reconnus), sinon `GUILD_GRADES` (Clients Fidèles : 3), sinon 2.
- 0.16 : fenêtre Options (`UI.openOptions`, GuildUI.lua) : préférences personnelles, limite de SR (officiers), grades (maître de guilde).
- 0.17 : onglet « Mes Smart SR » (page 5 ; `CF.showTab(5)`). L'éditeur est construit par `buildSmart(page)` : une instance dans l'onglet (la mienne), une fenêtre (PU) ; les fonctions `UI.*Smart` prennent le cadre en premier paramètre. Proposition : `UI.smartRanking(raid)`, selon la spé 1, remplie jusqu'à `CF.smart.limit(raid)`.
- 0.18 : onglet « Raids » (page 6, `CF._raids`, `buildSR`/`refreshSR`), menu « Gérer » (`UI.menu`, `raidActions`), pastilles d'onglets (`UI.badges`). L'interface de l'ancienne soft réserve est retirée. **Avant toute publication touchant l'interface, dessiner les fenêtres : `python3 tools/addon_render.py <dossier> [vue]`** (vrai code, guilde fictive ; signale les textes coupés). Titre de l'en-tête : `python3 tools/addon_title.py` le refait depuis le site.
- 0.19 : avis de nouvelle version (`CF.seenVersion`, `CF.update`, `db.latest`), d'après la version envoyée par les membres dans le message `H` (canal de guilde seulement).
- 0.20 : `Loot.lua` (après Smart.lua). Le maître du butin envoie `B|1|corps|id:n…` au raid, une fois par corps ; `J|1|id` ouvre les jets d'une pièce. Fenêtre automatique pour `CF.loot.manager()` (maître du butin, chef, officiers). /rand lus dans CHAT_MSG_SYSTEM (`RANDOM_ROLL_RESULT`). Non confirmés en jeu : GetLootMethod / C_PartyInfo.GetLootMethod et la forme des noms dans les jets.
- 0.20.1 (synchronisation) : le jeu accepte 10 messages d'addon par préfixe puis 1 par seconde et refuse le reste (code 3) ; tout envoi passe par la file de `CF.send` (Core.lua), jamais par SendAddonMessage directement. Gestion (E, X, K, A, N, P, M, C) sur GUILD seulement ; messages gardés 2 min si le grade de l'expéditeur n'est pas encore connu. Raids et compositions versionnés (`e.ver`, `e.cver`), relayés par n'importe quel officier (`G.answerRaids`), `N` = réponses relayées, `S` = demande des raids, `D` = résumé périodique (`G.beat`, 3 min). Diagnostic : `/cf diag`.
- 0.20.2 : grade d'un membre (`G.rankOf`) : GetGuildRosterInfo, C_Club (source de l'interface de Forever), nom par GUID, et à défaut le grade annoncé par son addon (champ 10 du message `H`, canal de guilde). En jeu, GetGuildRosterInfo fonctionne au moins chez certains (6 membres lus chez Sajang Nim). Version affichée dans l'en-tête et l'onglet Guilde.
- 0.21 : verrou des Smart SR (`S.locked(raid)` : heure du verrou). `e.lock` = auto (heure du raid), closed (`e.lockT`, champ 12 du message `E`) ou open. Les messages `W` datés de plus de 2 min après le verrou sont refusés ; `V` (officier, PU) reste permis.
- 0.22 : `Strats.lua` est généré par `python3 tools/addon_strat.py` depuis strats.json (à relancer quand il change ; besoins de chaque combat dans NEED, conseils de spé dans OWN, sorts de classe dans HAVE). Fenêtre `CF.openStrat(id)`. Opt.lua : `fastScore` (note par différence, même résultat que `O.score`) et cache de 24 résultats.
- 0.22.1 : les `!sr` s'ajoutent (`S.chatAdd`), avec 3 min de grâce après le verrou pour une première liste. 0.22.2 : limite des PU hors guilde `cfg.srMax.pu` (2 par défaut, message `M` avec raid = « pu »), via `S.limit(raid, nom)` et `S.outsider` ; champ 9 du message `V` = « g » pour un membre de la guilde sans l'addon.
- 0.23 : `!sr` seul propose des pièces numérotées (`G.srIdeas` : pièces du raid dans les listes BiS de la classe, par rôle), réponse par numéros (`!sr 3 1`, ou « 3 1 » en chuchotement pendant 10 min, `G.isPick`) ou par nom partiel (`findItems`). La proposition est gardée en mémoire chez l'officier qui enregistre.
- 0.24 : aide en jeu, `Aide.lua` (bouton « Aide », `/cf aide`, `CF.openHelp(sujet)`), ouverte seule une fois (`CF.db.helpSeen`). À chaque nouvelle fonction ou commande, mettre à jour le texte du sujet concerné dans Aide.lua.
- 0.25 : thèmes (début de UI.lua). `THEMES.site/classique/hyjal` : palette `c`, polices, `panel(f, genre)`, `button`. Dessiner seulement avec `solid`, `gradient`, `ink`, `text`, `setFont`, `panel(f, "window|pop|card|input|bar|field|head")`, `closeSkin` et les noms de couleur `C.xxx` ; titres avec `up("Texte normal")`, jamais écrits en majuscules. `CF.setTheme(id)` repeint tout, `CF._layout()` place les onglets (haut ou gauche). Images de Nuit d'Hyjal et vignettes : `python3 tools/addon_theme_art.py`. Les textures du jeu du thème classique sont approchées dans addon_render.py : l'aperçu n'est pas exact.
- Site : bouton « Addon en jeu » sous « Stratégies de boss » (`#addon-btn`), ouvre `#addon-dlg` (présentation, installation, téléchargement de `addon/CompagnonForever.zip`, version lue dans le .toc). Image : `addon/apercu-raids.webp`, faite avec tools/addon_render.py.
- 0.13.1 : éditeur Smart SR simplifié pour les joueurs peu à l'aise : consigne en trois étapes, « + Ajouter » sur chaque pièce, sauvegarde automatique (une seconde après le dernier changement, et à la fermeture), « Me proposer une liste » (pièces du raid de la liste calculée pour le personnage, par gain ; complète la liste sans toucher aux choix déjà faits).
