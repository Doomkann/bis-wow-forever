# Compagnon Forever : notes de version

Chaque section « ## version » est reprise telle quelle comme note de version sur CurseForge.

## 0.38.0

- New: when two players tie on a Smart SR, each of them gets a small window with a "Roll the dice" button.
- New: when you log in, a small window asks if you are coming to a raid planned within 48 hours (once a day). The addon also tells you when officers give you a spot or put you on the bench.
- Raids and Smart SR: a player who answers Absent loses their spot; removed players no longer come back; officers whose PC clocks differ no longer overwrite each other; a raid that ends after midnight counts as one night; reopening a corpse no longer duplicates loot; loot history is shared automatically, so everyone sees the same ranks.
- Spell priority: no longer gets stuck on one spell during a boss fight, and no longer suggests the spell you are already casting.
- BiS: wrong stats fixed on 5 items (an idol was counted as 10% hit); bank items are read again while the bank is open; your spec is detected even if talents load late.
- Windows: Escape closes them, a raid deletion no longer stays armed, the Raids tab opens on the next raid.
- Nouveau : à égalité de Smart SR, chaque joueur concerné reçoit une petite fenêtre avec un bouton « Lancer les dés ».
- Nouveau : à la connexion, une petite fenêtre demande si vous venez au raid prévu dans les 48 heures (une fois par jour). L'addon prévient aussi quand un officier vous retient ou vous met remplaçant.
- Raids et Smart SR : un joueur qui répond Absent perd sa place ; un joueur retiré ne revient plus ; deux officiers dont les PC ne sont pas à la même heure ne s'écrasent plus ; un raid qui finit après minuit compte pour une seule soirée ; rouvrir un corps ne double plus le butin ; l'historique du butin se partage tout seul, tout le monde voit donc les mêmes rangs.
- Ordre des sorts : ne reste plus bloqué sur un sort pendant un boss, et ne propose plus le sort déjà en cours.
- BiS : stats corrigées sur 5 objets (une idole comptait pour 10 % de toucher) ; la banque est relue tant qu'elle est ouverte ; votre spé est reconnue même si les talents se chargent tard.
- Fenêtres : Échap les ferme, la suppression d'un raid ne reste plus armée, l'onglet Raids s'ouvre sur le prochain raid.

## 0.37.6

- Fixed: the Talents tab could miss points you had already spent. Talents are now recognised by their game ID, in every language, no longer by their name.
- Smart SR now follows the BiS list you chose: its items come first in the suggestions (marked "My list"), including the ones you picked by hand, then the other BiS and useful items. The "Based on" button goes back to wowtbc.gg and ConquestCapped only.
- Smart SR lists can always hold 15 items, even if the officers set a lower limit. Only the first ones count, up to the limit; the rest is in reserve, in your order, and gives no priority on loot. The loot window shows who has an item in reserve, in brackets.
- Other players' Smart SR lists are now hidden until the raid starts and the lists are locked. Then everyone can see them all, reserve included. Before that, only the number of items is shown, even to officers.
- Corrigé : l'onglet Talents pouvait oublier des points déjà mis. Les talents sont maintenant reconnus par leur identifiant dans le jeu, quelle que soit la langue, et plus par leur nom.
- Corrigé : 122 noms de talents en français, qui reprennent maintenant ceux du jeu (Cœur de fauve, Peau épaisse, Lacis...).
- Le Smart SR suit maintenant la liste BiS que vous avez choisie : ses pièces passent en premier dans les propositions (marquées « Ma liste »), y compris celles choisies à la main, puis viennent les autres BiS et les pièces intéressantes. Le bouton « D'après » revient à wowtbc.gg et ConquestCapped seuls.
- La liste Smart SR accepte toujours 15 pièces, même si les officiers fixent une limite plus basse. Seules les premières comptent, jusqu'à la limite ; la suite est en réserve, dans votre ordre, et ne donne aucune priorité au butin. La fenêtre du butin montre entre parenthèses qui a la pièce en réserve.
- Les listes Smart SR des autres restent cachées jusqu'au début du raid, quand elles sont verrouillées. Ensuite, tout le monde les voit, réserve comprise. Avant, seul le nombre de pièces est affiché, même aux officiers.

## 0.37.2

- Fixed: right after installing the addon, the window could open in the Classic look. It now always opens in the Modern look, unless you choose another one in Options.
- Corrigé : juste après l'installation, la fenêtre pouvait s'ouvrir avec l'apparence Classique. Elle s'ouvre maintenant toujours en Moderne, sauf si vous en choisissez une autre dans Options.
- Coming from 0.36.3 or older? Restart the game after updating. / Vous venez de la 0.36.3 ou d'avant ? Relancez le jeu après la mise à jour.

## 0.37.1

**English**

- Restart the game after updating: this version adds images, /reload is not enough.
- Spell priority, smarter: it now plans for the moment you can act (end of the current cast, cooldowns, effects about to drop), suggests instant spells while you move, waits for energy when it is worth it, and follows the finer rules of the guides (energy, rage, combo points, bosses).
- Several enemies: a second order for Arcane, Fire, Demonology, Combat, Survival, Protection and Retribution Paladin. Automatic with 3 enemies or more, or chosen by hand.
- Raid-wide debuffs already placed by someone else (Sunder Armor, curse, Hunter's Mark...) are taken into account.
- 6 highlight styles, 8 colors and the size, with live previews. The screen icon also shows the spell after next. Big cooldowns that are ready get a second marker on bosses.
- Click a spell in the list to ignore it.
- Guild professions: recipes are sorted by type (weapon, cloak, chest, potions...), and each type can be collapsed.
- Fixed missing text: when the addon's font finished loading late, usually right after starting the game, some text stayed blank (close button, talent counters, sentences). The close button has its own image.
- Fixed buttons covering text in the Members tab and near the update button.

**Français**

- Relancez le jeu après la mise à jour : cette version ajoute des images, /reload ne suffit pas.
- Ordre des sorts, plus malin : il prépare le moment où vous pourrez agir (fin du sort en cours, recharges, effets qui tombent), propose des sorts instantanés quand vous bougez, attend l'énergie quand ça vaut le coup et suit les règles fines des guides (énergie, rage, points de combo, boss).
- Plusieurs ennemis : un second ordre pour Arcanes, Feu, Démonologie, Combat, Survie et paladin Protection et Vindicte. Automatique dès 3 ennemis, ou au choix.
- Les affaiblissements communs déjà posés par un autre (Fracasser armure, malédiction, Marque du chasseur...) sont pris en compte.
- 6 styles de surbrillance, 8 couleurs et la taille, avec un aperçu animé. L'icône à l'écran montre aussi le sort suivant. Sur un boss, les gros sorts prêts reçoivent un second repère.
- Cliquez sur un sort de la liste pour l'ignorer.
- Métiers de la guilde : les recettes sont rangées par type (arme, cape, plastron, potions...), et chaque type peut être replié.
- Textes manquants corrigés : quand la police de l'addon se chargeait en retard, surtout juste après le lancement du jeu, des textes restaient vides (croix de fermeture, compteurs des talents, phrases). La croix a sa propre image.
- Boutons qui recouvraient du texte corrigés, dans l'onglet Membres et près du bouton de mise à jour.

## 0.36.3

- "Companion" look redesigned: it now has the slate and gold colors, rounded shapes, thin golden frames and clear font of the Modern look, and keeps its tabs at the top. Choose it in Options.
- Apparence « Compagnon » refaite : elle prend les couleurs ardoise et or, les coins arrondis, les filets dorés fins et la police lisible du Moderne, et garde ses onglets en haut. À choisir dans Options.

## 0.36.1

**English**

- Restart the game after updating: this version adds files, /reload is not enough.
- New "Help me!" tab: ask your guild for an attunement, a key, the weekly dungeon quest, a dungeon or a group quest. Members answer "I'm in" or "Me too", even if they log in later. The addon also shows who in the guild already has each key.
- New "Spell priority" tab: the order of your spells for your spec, with a button to highlight the next spell on your action bars during combat. Off by default. The addon shows, it never casts for you. Healers get the list only.
- New "Raid consumables" tab: amounts per raid for your spec, what you already have in your bags and bank, the materials to gather and what they cost. Prices come from Auctionator or TradeSkillMaster, or from a button to use at the auction house.
- Guild professions: a player's recipes could show every recipe of the profession instead of the ones they know. Fixed. Every member must update for their recipes to show correctly.
- Faster: the window opens quicker, tabs redraw with about half the work, switching specs takes less time, and bursts of bag, gear, group and guild changes are handled once.
- The new tabs are recent: if something looks wrong, please tell me in the comments.

**Français**

- Relancez le jeu après la mise à jour : cette version ajoute des fichiers, /reload ne suffit pas.
- Nouvel onglet « Aidez-moi ! » : demandez à la guilde un accès, une clé, la quête hebdo de donjon, un donjon ou une quête de groupe. Les membres répondent « J'y vais » ou « Moi aussi », même s'ils se connectent plus tard. L'addon indique aussi qui, dans la guilde, possède déjà chaque clé.
- Nouvel onglet « Ordre des sorts » : la priorité des sorts de votre spé, avec un bouton pour faire briller le prochain sort dans vos barres pendant le combat. Coupé au départ. L'addon montre, il ne lance rien à votre place. Les soigneurs ont seulement la liste.
- Nouvel onglet « Consos de raid » : quantités par raid pour votre spé, ce que vous avez déjà dans vos sacs et à la banque, les composants à réunir et leur coût. Les prix viennent d'Auctionator ou de TradeSkillMaster, sinon d'un bouton à utiliser à l'hôtel des ventes.
- Métiers de la guilde : les recettes d'un joueur pouvaient afficher toutes celles du métier au lieu de celles qu'il connaît. Corrigé. Chaque membre doit mettre à jour pour que ses recettes s'affichent correctement.
- Plus rapide : la fenêtre s'ouvre plus vite, les onglets se redessinent avec environ deux fois moins de travail, changer de spé prend moins de temps, et les rafales de changements (sacs, équipement, groupe, guilde) sont traitées une seule fois.
- Les nouveaux onglets sont récents : si quelque chose ne va pas, dites-le-moi dans les commentaires.

## 0.34.0

- Restart the game after updating: this version adds a file, /reload is not enough. / Relancez le jeu après la mise à jour : cette version ajoute un fichier, /reload ne suffit pas.
- English version: the whole addon is now in English for every non-French game client (interface, help, talents, boss strategies, item sources, chat messages). The website stays in French.
- Switch language at any time: button at the bottom of Options, or /cf language.
- English commands: /cf help, loot, center, minimap, tooltip, check, professions, rank, theme modern. Raid members can also write "!sr cancel".
- Version anglaise : l'addon est en anglais sur les jeux qui ne sont pas en français. Rien ne change pour un jeu en français. Pour changer de langue : bouton en bas des Options, ou /cf langue.
- Les talents d'un joueur dont le jeu est en anglais sont maintenant reconnus par leur nom anglais.

## 0.33.1

- Ma liste BiS : une pièce portée est cochée toute seule dès que vous l'équipez, même si le jeu lui donne un autre identifiant (version de l'autre faction, ou même pièce améliorée à une étape supérieure). Une version plus faible ne compte pas.
- L'équipement est relu à la connexion et à chaque ouverture de la fenêtre.
- /cf diag donne la liste des pièces portées, pour vérifier une coche qui manque.

## 0.33.0

- Relancez le jeu après la mise à jour : cette version ajoute un fichier, /reload ne suffit pas.
- Nouveau : « Métiers de la guilde », dans l'onglet Membres. On y voit le niveau et les recettes de chaque membre, même déconnecté, avec une recherche. Les enchantements conseillés à votre spé sont en haut de la liste.
- À faire une fois : ouvrez la fenêtre de chacun de vos métiers pour partager vos recettes. Le jeu ne les donne qu'à ce moment-là.
- Clic sur une recette : prépare un message à un joueur connecté qui sait la faire. Maj+clic : lien dans la discussion.
- Membres : nouvelle colonne « Métiers ». La liste Smart SR d'un joueur a aussi un bouton « Ses métiers ».
- Ma liste BiS : l'infobulle d'une pièce indique qui, dans la guilde, sait poser l'enchantement conseillé.
- La liste « Pour mon personnage » s'appelle maintenant « BiS list personnelle ».

## 0.32.2

- Relancez le jeu après la mise à jour : cette version ajoute une image, /reload ne suffit pas.
- Apparence Moderne : le logo n'est plus pixelisé, et il est un peu plus grand.

## 0.32.1

- Mes Smart SR : les pièces proposées sont classées par ce qu'elles vous apportent vraiment. Un chasseur a maintenant son arc ou son arbalète en SR1, et non plus une hache portée pour ses stats.
- Nouveau bouton « Trier » au-dessus de votre liste : il remet une liste déjà faite dans l'ordre conseillé. Un second clic confirme.

## 0.32.0

- Relancez le jeu après la mise à jour : une image a changé.
- Apparence Moderne : votre personnage apparaît en 3D animé à la place du portrait fixe, devant l'illustration de votre spé. Molette sur le portrait pour le rapprocher ou l'éloigner.
- Apparence Moderne : un reflet court de temps en temps le long du filet doré.
- Les deux se coupent dans Options, « Animations de l'apparence Moderne ».

## 0.31.0

- Mes Smart SR : « Ma spé » montre de nouveau plus de pièces. Vos pièces BiS (wowtbc.gg et ConquestCapped) sont en tête, avec la mention « BiS ». Viennent ensuite les autres pièces intéressantes, celles que wowtbc.gg classe juste derrière pour votre spé, à condition qu'elles soient de votre type d'armure et que leurs stats vous servent.
- « Me proposer » remplit la liste dans cet ordre, jusqu'à la limite des officiers. Une pièce intéressante qui n'améliore pas ce que vous portez n'est pas proposée.
- Même choix pour les joueurs sans l'addon avec !sr, les BiS en premier.

## 0.30.3

- Apparence Moderne : l'illustration de votre spé est de nouveau bien visible derrière le portrait.

## 0.30.2

- Apparence Moderne : fond plus sombre et presque opaque, les textes du décor ne passent plus à travers. Textes gris plus clairs, joueurs hors ligne mieux lisibles.

## 0.30.1

- Relancez le jeu après la mise à jour : des images ont changé, /reload ne suffit pas.
- Apparence Moderne revue : le bleu nuit laisse la place à un fondu ardoise légèrement transparent, avec des filets dorés fins aux coins arrondis. Boutons plus ronds, choix en cours en gris clair, actions principales en or doux.

## 0.30.0

- Relancez le jeu après la mise à jour : cette version ajoute des images, /reload ne suffit pas.
- Apparence Moderne redessinée : fond bleu nuit en dégradé, cadres dorés aux coins ouvragés, boutons bleus et or. La couleur de votre classe reste sur le nom de votre personnage.
- Classique et Compagnon ne changent pas. Le choix se fait dans Options, ou avec /cf theme.
- Correction : après un retrait d'inscription suivi aussitôt d'une nouvelle réponse, certains joueurs pouvaient garder l'ancien état. Chaque réponse porte maintenant l'heure du joueur, et tout le monde finit d'accord.

## 0.29.2

- Correction : le toucher affiché pouvait être beaucoup trop haut (18 % par exemple). Pour une pièce que l'addon ne connaît pas, il lisait dans le jeu 10 points de score et les prenait pour 10 %, au lieu de 1 %. Même correction pour le critique, la hâte, l'expertise, l'esquive, la parade et le blocage.
- La liste « Pour mon personnage » surestimait aussi ces pièces : elle est recalculée correctement.
- Onglet Raids, Préparation : un toucher impossible envoyé par une ancienne version s'affiche « ? ».
- /cf diag montre le toucher de chaque pièce portée.

## 0.29.1

- Mes Smart SR : « Ma spé » et « Me proposer » se basent uniquement sur les listes BiS phase 1 de wowtbc.gg et ConquestCapped, pour votre spé exacte. Plus de calcul de l'addon, plus de pièces de remplacement. La liste proposée est donc plus courte.
- Les pièces données par les deux sites passent en premier. Passez la souris sur une pièce pour voir quel site la conseille.
- Nouveau bouton « Retirer les pièces hors BiS » pour nettoyer une liste remplie par une ancienne version. Un second clic confirme.
- Même règle pour les pièces proposées aux joueurs sans l'addon avec !sr.
- Chamans : la liste de raid de ConquestCapped est ajoutée pour les trois spés. Listes de wowtbc.gg relues le 31 décembre.

## 0.29.0

- Onglet Talents : un build JcJ pour chaque spé, à côté du build de raid (bouton « JcJ » en haut à droite). Votre choix est gardé pour chaque spé.
- Quand le chiffre existe, le build choisi est celui que jouent le plus les joueurs du top des victoires honorables, et l'onglet l'indique. Sinon, c'est le build de champ de bataille conseillé par le guide de foreverbattlegrounds.com. Pas encore de build JcJ pour le paladin Choc sacré.
- Volonté de fer (guerrier) passe à 3 points dans l'arbre, comme en jeu depuis le 15 décembre.

## 0.28.1

- Correction : « Ma spé » et « Me proposer » dans Mes Smart SR proposaient les pièces de toute la classe, par exemple de la maille avec agilité et intelligence pour un guerrier tank. Le tri se fait maintenant par spé : votre type d'armure, des stats qui vous servent, et de l'endurance ou de la défense pour un tank.
- Une pièce d'un autre type d'armure n'est gardée que si une liste BiS publiée la conseille pour votre spé, et jamais pour un tank.
- Les pièces déjà dans votre liste qui ne conviennent pas sont signalées « pas pour votre spé 1 ». Rien n'est retiré à votre place.
- Même tri pour les pièces proposées aux joueurs sans l'addon avec !sr, et pour la liste BiS « Pour mon personnage » des tanks.

## 0.28.0

- Onglet Raids : nouveau bouton « Retirer mon inscription ». Vous n'apparaissez plus du tout dans les inscrits, comme si vous n'aviez pas répondu. Un second clic confirme, et vous pouvez vous réinscrire quand vous voulez.
- Votre liste Smart SR est gardée. Si les officiers vous avaient retenu, votre place est libérée et ils en sont prévenus dans la discussion.
- Les joueurs restés sur une version plus ancienne voient « Absent » à la place.

## 0.27.0

- Relancez le jeu après la mise à jour : cette version ajoute des fichiers, /reload ne suffit pas.
- Onglet Talents refait : les trois arbres avec les icônes du jeu, et un bandeau « Prochain talent » qui dit où mettre le point suivant.
- Onglet Guilde : tous les membres connectés sont affichés. Ceux dont l'addon ne répond pas portent la mention « addon non détecté ».
- Correction : des membres connectés avec l'addon n'apparaissaient pas. L'addon redemande maintenant à chaque membre manquant, un par un. Pour que cela marche bien, toute la guilde doit être à jour.
- Correction : des pièces étaient proposées au mauvais emplacement, par exemple les jambières de diablosaure sur les mains. Des armes et des boucliers mal classés sont corrigés aussi.
- Nouvelle commande /cf verif : elle compare l'emplacement de chaque pièce avec celui du jeu et liste les erreurs.

## 0.26.1

- Correction : chez certains joueurs, la liste des membres de la guilde restait vide. L'addon ne la demandait qu'une fois, à la connexion. Il redemande maintenant tout seul jusqu'à obtenir une réponse, y compris si vous venez d'être invité dans la guilde.
- /cf diag indique aussi les messages reçus.

## 0.26.0

- Nouvelle apparence Moderne : fond graphite, et l'interface prend la couleur de votre classe. À gauche, la fiche de votre personnage : portrait sur l'illustration de votre spé, pièces BiS, Smart SR et prochain raid, puis le menu avec ses icônes. La fenêtre est plus large et moins haute, pour les écrans 16/9.
- Moderne est l'apparence par défaut si vous n'en avez pas choisi. Elle remplace Nuit d'Hyjal. Classique et Compagnon (le design du site) restent au choix dans Options, ou avec /cf theme.
- Classique : cadres intérieurs plus discrets.
- Onglet Raids : un pense-bête « À préparer » (réponse, Smart SR, enchantements, toucher).
- La fenêtre garde sa place et la dernière page ouverte. Sa taille se règle dans Options ; /cf centrer la remet au centre.
- Correction : le menu « Gérer » ne se ferme plus tout seul quand la guilde se synchronise.
- Relancez le jeu après la mise à jour pour avoir les nouvelles images.

## 0.25.0

- Trois apparences au choix, dans Options, avec un aperçu. Le changement est immédiat.
- Compagnon : l'apparence habituelle, inchangée.
- Classique : la pierre, les cadres, les boutons rouges et la police du jeu.
- Nuit d'Hyjal : une interface épurée devant l'Arbre-Monde, avec la navigation à gauche. La lune se remplit à chaque pièce BiS obtenue ; pleine lune quand la liste est complète.
- Aussi avec /cf theme compagnon, /cf theme classique ou /cf theme hyjal. Relancez le jeu après la mise à jour pour avoir les nouvelles images.

## 0.24.1

- Corrige une erreur à l'ouverture de l'addon si on fait /reload au lieu de relancer le jeu après la mise à jour. Relancez le jeu une fois pour avoir l'aide.

## 0.24.0

- Bouton « Aide » en haut de la fenêtre : le mode d'emploi de l'addon, onglet par onglet, avec les règles des Smart SR, le butin, les joueurs sans l'addon, le rôle des officiers et toutes les commandes. Il s'ouvre sur le sujet de l'onglet affiché.
- L'aide s'ouvre seule la première fois. Pour y revenir : /cf aide.

## 0.23.0

- Joueurs sans l'addon : plus besoin de chercher les liens. Ils écrivent !sr, reçoivent les pièces conseillées pour leur classe avec des numéros, et répondent par exemple « 3 1 ».
- Ils peuvent aussi écrire le nom d'une pièce, même incomplet : « !sr bough ». Les liens marchent toujours.

## 0.22.2

- Les PU (joueurs hors guilde) ont leur propre limite de Smart SR : 2 pièces par défaut, réglable par un officier dans Options. Les membres de la guilde sans l'addon gardent la limite normale.

## 0.22.1

- Joueurs sans l'addon : les !sr s'ajoutent maintenant les uns aux autres, au lieu d'effacer la liste précédente. Un message de discussion ne peut contenir que quelques liens, la liste complète se donne donc en plusieurs fois. « !sr annuler » pour recommencer.
- La réponse indique la liste complète avec les rangs, les pièces refusées et la limite. Les réponses longues sont coupées en plusieurs messages.

## 0.22.0

- Stratégies : un clic sur un boss ouvre une fenêtre en jeu. À gauche, ce qui vous concerne : conseils de votre rôle, puis de votre classe et de votre spé (quoi interrompre, dissiper, ralentir...). À droite, le déroulé du combat et les techniques. « Approfondir sur le site » donne l'adresse pour les vidéos et le détail.
- Changer de spé ou de phase ne bloque plus le jeu : le calcul de votre liste est environ 6 fois plus rapide, et immédiat quand vous revenez à une spé déjà affichée.
- L'onglet Talents est maintenant à côté de Ma liste BiS.

## 0.21.0

- Verrou des Smart SR : elles sont figées à l'heure prévue du raid, ou dès le premier boss engagé si le raid commence en avance. Plus personne ne change son ordre ni ses pièces jusqu'à la fin du raid.
- Une liste modifiée après le verrou est refusée par les addons de tous les autres joueurs : la dernière liste d'avant compte.
- Officiers, bouton Gérer : verrouiller plus tôt ou rouvrir les listes. La liste d'un PU peut toujours être saisie ou corrigée par un officier. Avec !sr, un PU peut donner sa liste après le verrou s'il n'en avait pas, mais pas la changer.

## 0.20.3

- Smart SR du raid : la vue « Par pièce » est retirée, on voit simplement la liste de chaque joueur. Qui veut une pièce s'affiche dans la fenêtre du butin quand elle tombe.

## 0.20.2

- Corrigé : les raids créés par un officier pouvaient rester invisibles chez certains membres, qui ne reconnaissaient pas son grade (plusieurs personnages de même prénom dans la guilde, ou liste de guilde incomplète). Chaque addon annonce maintenant son grade à la guilde.
- Le numéro de version est affiché en haut de la fenêtre, et pour chaque membre dans l'onglet Guilde : vert à jour, orange en retard.

## 0.20.1

- Corrigé : un raid créé par un officier pouvait ne jamais apparaître chez un autre joueur.
- Synchronisation automatique : toutes les 3 minutes, un officier connecté envoie un court résumé des raids, et chaque addon demande tout seul ce qui lui manque. Il n'y a plus rien à cliquer.
- Si le créateur du raid est absent, un autre officier transmet le raid, la composition et les réponses à ceux qui se connectent. Un raid supprimé ne peut plus réapparaître.
- Les messages respectent la limite du jeu : aucun n'est perdu quand beaucoup de joueurs se connectent en même temps.
- /cf diag affiche l'état de la synchronisation, à copier en cas de problème.

## 0.20.0

Fenêtre du butin, pour les raids en maître du butin.

- Quand le maître du butin ouvre un corps, la fenêtre s'ouvre aussi chez le chef du raid et les officiers. Les membres ne sont pas dérangés : ils consultent le même classement avec /cf butin.
- Égalité : « Demander les /rand » l'annonce au raid, les jets s'affichent en face de chaque nom et le gagnant est désigné. Seuls comptent le premier jet de chacun, de 1 à 100, et les joueurs à égalité.
- Une pièce déjà donnée est marquée « donnée à … ». Le dernier corps ouvert est toujours en haut, et une pièce tombée en double affiche x2.

## 0.19.0

- L'addon prévient quand une nouvelle version existe : dès qu'un membre de la guilde l'a installée, un message s'affiche dans la discussion et un bouton doré « Mise à jour » apparaît à côté du titre, avec l'adresse CurseForge.

## 0.18.0

Interface simplifiée.

- Nouvel onglet « Raids », au premier niveau. En haut : votre réponse (Présent, En retard, Peut-être, Absent) en grands boutons de couleur, puis vos Smart SR. En dessous : une seule liste des inscrits, avec spé, réponse, place et Smart SR.
- Les onglets signalent ce qui vous attend : nombre de raids sans réponse, liste Smart SR vide.
- Officiers : toutes les actions sont dans un bouton « Gérer ». Création d'un raid en trois étapes : raid, jour, heure.
- Mes Smart SR : quand la liste est vide, un grand bouton la remplit pour vous.
- Bouton Options accessible depuis tous les onglets ; la synchronisation y est rangée.
- Boutons plus visibles partout, et titre du site en en-tête.
- Corrigé : la liste Smart SR d'un PU pouvait ne pas s'ouvrir après une recherche.

## 0.17.0

- Nouvel onglet « Mes Smart SR » : votre liste pour chaque raid, à côté de « Ma liste BiS ». La carte Smart SR d'une soirée y mène directement.
- « Me proposer une liste » remplit maintenant la liste jusqu'à la limite fixée par les officiers : d'abord vos pièces BiS de ce raid, puis la meilleure pièce du raid pour chaque emplacement, puis les suivantes. Vos choix restent en haut, et une pièce qui n'améliore pas ce que vous portez n'est jamais proposée.
- Le bouton suit la limite : si elle passe à 20, il propose de compléter jusqu'à 20.

## 0.16.0

- Nouveau bouton Options dans l'onglet Guilde, avec tous les réglages au même endroit : vos préférences (fenêtre du butin, infobulles, minicarte), la limite de Smart SR de chaque raid (officiers) et les grades qui gèrent la guilde (maître de guilde).

## 0.15.1

- Grades qui gèrent les soirées : par défaut le maître de guilde et le grade 2 (grades 1 à 3 pour Clients Fidèles). Pour en autoriser d'autres, écrire « CF:3 » (grades 1 à 3) dans les informations de guilde : tout le monde le lit, même si le maître de guilde n'a pas l'addon.
- Le maître de guilde peut aussi le régler avec - et + dans le Calendrier des raids, ou avec /cf grade 3.
- Si votre grade ne peut pas créer de soirée, l'addon explique pourquoi et comment l'autoriser.

## 0.15.0

- Liste des membres : chacun choisit sa spé 1 et sa spé 2 sur sa propre ligne, visible en premier. La guilde voit toujours votre spé 1, même quand vous consultez la liste d'une autre spé, et vos inscriptions aux soirées à venir suivent.
- Liste des membres allégée : plus de colonne Liste ni de barre, la progression BiS est un simple chiffre.

## 0.14.1

- Correction : une ancienne ligne à votre nom (« Prénom- ») restait dans la liste des membres. Elle disparaît à la première connexion.

## 0.14.0

- Noms : l'addon utilise maintenant le prénom et le nom des personnages. Vous n'apparaissez plus deux fois dans la liste des membres, et deux joueurs qui ont le même prénom ne sont plus confondus (listes, butin, présence, droits des officiers). Les données déjà enregistrées sont converties toutes seules.
- Smart SR : la soirée montre une ligne par inscrit au lieu d'une ligne par pièce. Un clic sur un joueur ouvre sa liste complète dans une fenêtre, avec une vue « Par pièce » pour voir qui demande quoi. Même clic depuis la liste des inscrits et celle des membres.
- Butin : quand le maître du butin ouvre un corps avec une pièce demandée, une fenêtre s'ouvre avec les pièces tombées, le gagnant et tout le classement SR des joueurs présents.
- Limite de 15 SR par joueur et par raid. Les officiers la changent à tout moment avec les boutons - et + de la carte Smart SR. Au-delà, les pièces restent dans la liste mais ne comptent pas.
- Officiers : pour retenir un inscrit, cliquez sur son statut, à droite de son nom.
- Toute la guilde doit passer à cette version pour voir les mêmes SR.

## 0.13.1

Smart SR : remplace la soft réserve par soirée.

- Chaque joueur prépare, pour chaque raid, sa liste de pièces classées SR1, SR2, SR3… (onglet Guilde, Calendrier des raids, une soirée, « Ma liste Smart SR »). Elle sert à chaque soirée et se partage toute seule avec la guilde.
- Au butin, la meilleure SR des joueurs présents gagne : un seul SR1 l'emporte, plusieurs SR1 font un /rand, sans SR1 on regarde les SR2, etc.
- Les rangs sont figés pendant la soirée (votre SR1 obtenu, la pièce suivante reste SR2) ; les pièces obtenues sortent de la liste à la soirée suivante.
- « Me proposer une liste » : l'addon ajoute les pièces du raid les plus utiles à votre personnage, déjà classées. Tout s'enregistre tout seul.
- PU : un officier saisit leur liste (« Ajouter un PU »), ou le PU écrit !sr suivi des liens de ses pièces dans l'ordre de priorité.

## 0.12.0

Première version publique (bêta).

- Listes BiS de WoW Forever pour les 9 classes, en pré-raid et en phase 1, dont une liste calculée pour votre personnage (pièces portées, talents, cap de toucher).
- Talents conseillés comparés aux vôtres.
- Outils de guilde : calendrier des soirées de raid, inscriptions, composition, soft réserve avec SR+, réserves des PU par `!sr`, fenêtre de butin, historique, présence et préparation du raid.
- Noms des boss en français.
