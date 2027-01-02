-- Compagnon Forever : aide en jeu (bouton « Aide » de l'en-tête, /cf aide). Sujets à gauche, texte à droite.
-- Mise en forme des textes : « # » titre, « - » puce, « 1. » étape, `texte` en doré (commandes et boutons), {pu} {max} {grades} valeurs réglées par la guilde.
local CF = CompagnonForever
local Tr = CF.Tr
local U = CF._ui
local C, text, skinButton, card, up = U.C, U.text, U.skinButton, U.card, U.up
local GOLD, GREEN, MUTED = U.GOLD, U.GREEN, U.MUTED

-- { id, titre, onglet concerné, texte }
local T = CF.late{
  { "debut", "Bien commencer", 1, [[
Compagnon Forever montre les pièces à viser pour votre personnage et aide la guilde à organiser ses raids et à répartir le butin.

# À faire la première fois
1. Onglet `Ma liste BiS` : choisissez votre spé et votre phase.
2. Onglet `Membres` (`Guilde` dans les autres apparences) : sur votre ligne, choisissez votre spé 1, et votre spé 2 si vous en jouez une autre.
3. Onglet `Raids` : répondez aux raids prévus.
4. Onglet `Mes Smart SR` : cliquez sur `Me proposer`, puis changez l'ordre si besoin.

C'est tout. Le reste se fait tout seul.

# À savoir
- Un chiffre orange sur `Raids` : des raids attendent votre réponse.
- Un ! orange sur `Mes Smart SR` : votre liste est vide.
- La guilde se synchronise toute seule, à la connexion puis toutes les 3 minutes. Seuls les membres connectés qui ont l'addon échangent leurs données.
- Bouton de la minicarte : clic gauche pour ouvrir l'addon, clic droit pour le butin du raid, glisser pour le déplacer.
- Trois apparences au choix dans `Options` : Moderne (ardoise sombre et filets dorés), Classique et Compagnon.
- Moderne montre votre personnage en 3D : molette sur le portrait pour le rapprocher. Les animations se coupent dans `Options`.
- Une question sur un bouton : laissez la souris dessus.
- L'addon existe aussi en anglais : bouton en bas des `Options`, ou `/cf langue`.]] },
  { "bis", "Ma liste BiS", 1, [[
« BiS » veut dire la meilleure pièce pour un emplacement. L'onglet montre une pièce par emplacement, où la trouver et l'enchantement conseillé.

# Choisir sa liste
- `Spé` et `Phase de BiS` en haut : pré-raid ou phase 1.
- `BiS list personnelle` est la liste conseillée. Elle tient compte des pièces que vous portez, de vos talents et du cap de toucher.
- Les autres listes viennent du site : consensus, calcul selon les poids des stats, et les guides connus.

# Lire la liste
- « n°3 +7 % » : troisième pièce la plus utile à obtenir, et le gain estimé.
- Coche verte : vous l'avez, sur vous, dans vos sacs ou à la banque. Ouvrez votre banque une fois pour qu'elle soit lue.
- `À obtenir` : ce qui vous manque, du plus gros gain au plus petit.
- `Stats de la liste` : les stats totales et le cap de toucher.

# Les clics sur une pièce
- Clic : en choisir une autre.
- Clic droit : la marquer comme obtenue.
- Maj+clic : mettre son lien dans la discussion.

L'infobulle des objets indique aussi pour qui la pièce est BiS dans la guilde.]] },
  { "talents", "Talents", 2, [[
L'onglet montre vos trois arbres, avec le build conseillé pour la spé choisie dans `Ma liste BiS`.

# Par où commencer
La ligne du haut donne le `Prochain talent` à prendre et le nombre de points à y mettre. C'est tout ce qu'il faut suivre.

# Raid ou JcJ
En haut à droite, choisissez `Build de raid` ou `JcJ`. L'addon garde votre choix pour chaque spé. Le build JcJ est, quand le chiffre existe, celui que jouent le plus les joueurs du top des victoires honorables. Sinon, c'est le build de champ de bataille d'un guide.

# Les couleurs
- Jaune : à prendre. 0/5 veut dire 0 point mis sur les 5 conseillés.
- Vert : c'est bon.
- Orange : des points que ce build n'utilise pas. Ils se reprennent chez le maître de votre classe, en ville.
- Gris : pas utile pour ce build.

Passez la souris sur un talent pour savoir ce qu'il fait.

Un build conseillé est un point de départ : votre raid peut demander autre chose.]] },
  { "sorts", "Ordre des sorts", 8, [[
L'onglet montre l'ordre de priorité des sorts de votre spé, et peut le montrer pendant le combat.

# Le mettre en marche
- `Activer la surbrillance` : quand vous ciblez un ennemi, le prochain sort à lancer brille dans vos barres d'action. Un second clic coupe tout.
- `Style de surbrillance` : 6 styles, 8 couleurs et la taille. Les images bougent comme en combat.
- `Icône à l'écran` : le prochain sort au milieu de l'écran, et le suivant en petit. Onglet ouvert, glissez l'icône pour la déplacer.
- `Gros sorts` : sur un boss, ceux qui sont prêts reçoivent un second repère.

# Comment ça marche
L'addon lit la liste de haut en bas et s'arrête au premier sort possible au moment où vous pourrez agir : fin du sort en cours, recharge, effets qui tombent.
- Vous bougez ? Il propose d'abord un sort instantané.
- Repère plus pâle : vous êtes trop loin, ou il faut attendre un peu d'énergie.
- Un sort ne vous concerne pas ? Cliquez sur sa ligne pour l'ignorer.

# Plusieurs ennemis
Certaines spés ont un second ordre. En `Automatique`, il s'active dès 3 ennemis en combat dont la barre de vie est affichée (touche V). Clic droit sur l'icône à l'écran pour changer à la main.

# Les limites
- Le sort doit être dans une de vos barres. L'ordre vient des guides de wowtbc.gg.
- Les sorts marqués `à vous de choisir` ne font pas partie des conseils : gros temps de recharge, défense, mana.
- Le jeu cache certaines données en combat. Un sort raté ou résisté peut être compté comme réussi.
- Soigneurs : la liste seulement. Le jeu cache la vie des joueurs aux addons en combat.
- La surbrillance ne suit pas ? Après un combat, tapez `/cf sorts`, copiez le texte et envoyez-le.]] },
  { "consos", "Consos de raid", 9, [[
L'onglet calcule ce qu'il vous faut comme flacons, élixirs, nourriture et potions, et ce que coûtent les composants.

# Préparer
1. Choisissez combien de raids vous préparez et leur durée.
2. Réglez la quantité par raid avec + et - (Maj+clic : de 5 en 5). `Quantités conseillées` remet celles du guide de votre spé.
3. À droite : les composants à réunir, ceux que vous avez déjà, et le coût de ce qui manque.

# Ce que vous avez
Les sacs et la banque sont comptés. Ouvrez votre banque une fois pour qu'elle soit lue.

# Les prix
- Avec Auctionator ou TradeSkillMaster, leurs prix sont repris tout seuls.
- Sinon, ouvrez l'hôtel des ventes et cliquez sur `Relever les prix à l'hôtel des ventes`. Ils sont gardés jusqu'au prochain relevé.
- Fioles et épices : le prix du marchand.

L'infobulle d'un consommable donne sa recette, qui sait le faire dans la guilde, et si l'acheter tout fait revient moins cher.]] },
  { "sr", "Smart SR", 5, [[
Vous classez à l'avance les pièces que vous voulez dans un raid : SR1 pour celle que vous voulez le plus, puis SR2, SR3, et ainsi de suite.

# Qui gagne une pièce ?
1. On regarde les joueurs présents dans le raid.
2. La meilleure priorité gagne : une SR1 passe avant une SR2.
3. À égalité, les joueurs concernés font /rand.
4. Si personne ne l'a mise dans sa liste, le jet est libre.

Exemple : Anna l'a en SR2, Paul et Léa en SR4. Anna gagne. Sans Anna, Paul et Léa font /rand.

# Faire sa liste
- `Ma spé` montre d'abord les pièces de la liste phase 1 choisie dans « Ma liste BiS », puis les autres `BiS` (wowtbc.gg et ConquestCapped) et les pièces intéressantes pour votre spé 1. `Toutes` montre tout le raid.
- `D'après` rappelle la liste suivie. Un clic passe aux deux sites seuls, un autre revient à votre liste.
- `Me proposer` les met dans votre liste, dans le même ordre. Dans chaque groupe, de celle qui vous apporte le plus à celle qui vous apporte le moins.
- `Trier` remet une liste déjà faite dans cet ordre. Vos choix déjà faits restent en haut.
- `+ Ajouter` met une pièce à la fin. Les flèches changent l'ordre, Maj+clic sur la flèche du haut la met en SR1.
- Tout est enregistré et envoyé à la guilde tout seul. Les autres voient seulement le nombre de pièces. Les listes se découvrent pour tout le monde au début du raid, quand elles sont verrouillées.
- Une liste par raid, jusqu'à 15 pièces. Les {max} premières comptent : c'est la limite que les officiers peuvent changer.
- La suite est en réserve : aucune priorité au butin, mais l'ordre est prêt. Une pièce obtenue laisse sa place à la suivante dès la prochaine soirée.

# Les subtilités
- Une pièce reçue pendant le raid garde sa place ce soir-là : votre SR2 reste SR2. Au raid suivant, vos pièces remontent d'un rang.
- La liste se verrouille à l'heure du raid, ou au premier boss si le raid commence plus tôt. Ensuite, plus aucun changement ne compte.
- Un officier peut rouvrir les listes en cas de besoin.
- Avant le verrou, personne ne voit la liste des autres, pas même un officier. Il saisit et voit seulement celles des PU. Après le verrou, cliquez sur le nom d'un joueur pour voir la sienne, réserve comprise.]] },
  { "raids", "Raids", 6, [[
# Répondre
Choisissez un raid à gauche, puis `Présent`, `En retard`, `Peut-être` ou `Absent`. Un clic suffit et vous pouvez changer d'avis.

`Retirer mon inscription` vous enlève complètement de la liste des inscrits, comme si vous n'aviez pas répondu. Si vous étiez retenu, vous perdez votre place. Votre liste Smart SR est gardée.

L'addon vous le rappelle à la connexion si un raid prévu dans les 48 heures attend votre réponse.

# À préparer
À gauche, sous les raids : votre réponse, votre liste Smart SR, vos enchantements et votre toucher. Une croix : il reste quelque chose à faire, cliquez dessus.

# Les trois vues
- `Inscrits` : qui vient, avec quelle spé, et le nombre de Smart SR de chacun. Cliquez sur un nom pour voir sa liste, une fois les SR verrouillées.
- `Préparation` : la composition, les buffs disponibles, les enchantements manquants et le toucher de chacun.
- `Butin et présence` : les pièces données et les présences. La présence est relevée à chaque boss vaincu.

# Retenu ou remplaçant
Répondre Présent ne garantit pas une place : les officiers choisissent les retenus. Votre place s'affiche dans la colonne `Place`.

# Pendant le raid
Onglet `Stratégies` : cliquez sur un boss pour voir ce que vous devez faire selon votre rôle, votre classe et votre spé.]] },
  { "butin", "Le butin", 6, [[
Le raid doit être en maître du butin.

# Ce qui se passe quand un boss tombe
1. Le maître du butin ouvre le corps.
2. Une fenêtre s'ouvre chez lui, chez le chef du raid et chez les officiers : pour chaque pièce, on voit qui la gagne.
3. En cas d'égalité, le bouton `Demander les /rand` l'annonce au raid.
4. L'addon lit les /rand et montre le meilleur.
5. Le maître du butin donne la pièce. Elle s'inscrit dans l'historique.

# Pour les autres joueurs
- `/cf butin`, ou un clic droit sur le bouton de la minicarte, ouvre la même fenêtre.
- Ne faites /rand que si on vous le demande.

# Les subtilités
- Seul votre premier /rand compte, et seulement un jet de 1 à 100.
- À égalité de SR, les jets des autres joueurs sont ignorés.
- L'addon ne donne aucune pièce lui-même : la décision reste au maître du butin.]] },
  { "guilde", "Guilde", 3, [[
L'onglet montre les membres connectés, puis les absents déjà vus avec l'addon.

- `Addon non détecté` : ce joueur est connecté, mais il n'a pas l'addon, ou une version trop ancienne.

- `Spé 1` et `Spé 2` : cliquez sur les deux boutons de votre ligne pour les choisir. La spé 1 sert à la composition des raids.
- `BiS` : le nombre de pièces obtenues sur la liste du joueur.
- `Version` en orange : ce joueur doit mettre à jour son addon.
- Souris sur un nom : les pièces qui lui manquent. Clic : sa liste Smart SR.

# Les métiers
- `Métiers de la guilde` : qui sait faire quoi, même parmi les joueurs déconnectés. Choisissez un métier, puis un joueur ou `Toute la guilde`.
- Vos recettes sont lues toutes seules. S'il en manque, ouvrez une fois la fenêtre du métier.
- Les recettes sont rangées par type : arme, cape, plastron... Clic sur un titre pour le replier, `Tout replier` pour n'en garder que les titres. Votre choix est gardé.
- Clic sur une recette : prépare un message à un joueur connecté qui sait la faire. Rien n'est envoyé sans vous.
- En jaune, tout en haut : les enchantements conseillés à votre spé.

# Mise à jour
Un bouton `Mise à jour` apparaît en haut de la fenêtre quand un membre a une version plus récente. Prenez-la sur CurseForge.]] },
  { "entraide", "Aidez-moi !", 7, [[
Besoin d'un accès, d'une clé, d'un donjon ? Demandez à la guilde, même à ceux qui se connecteront plus tard.

# Demander
1. À gauche, choisissez une catégorie, puis dans la liste.
2. Choisissez quand : `Maintenant` (3 heures), `Ce soir` ou `Cette semaine`.
3. Ajoutez une précision si besoin, puis `Demander à la guilde`.

Trois demandes au maximum par joueur. Elles disparaissent toutes seules à la fin du délai.

# Répondre
- `J'y vais` : vous venez aider, l'auteur est prévenu.
- `Moi aussi` : vous en avez besoin aussi, autant y aller ensemble.
- Clic sur la demande : écrire à son auteur.

# Sur votre demande
- `Inviter` : invite dans votre groupe les volontaires connectés.
- `Dire en guilde` : l'écrit dans la discussion, pour ceux qui n'ont pas l'addon.
- `C'est réglé` : la retire chez tout le monde.

# Les clés
L'addon indique qui, dans la guilde, possède déjà chaque clé. Souvent, une seule clé suffit pour tout le groupe. Un joueur y apparaît quand il a l'addon à jour.]] },
  { "pu", "Sans l'addon (PU)", 6, [[
Un joueur sans l'addon donne ses Smart SR dans la discussion, une fois dans le raid.

# Le plus simple
1. Il chuchote `!sr` à l'officier qui enregistre, ou l'écrit dans le raid.
2. Il reçoit les pièces conseillées pour sa classe, avec des numéros.
3. Il répond `3 1` en chuchotement, ou `!sr 3 1` dans le raid : la 3 devient sa SR1, la 1 sa SR2.

# Les autres façons
- `!sr` et un nom, même incomplet : `!sr bough`.
- `!sr` et des liens d'objets (Maj+clic).
- `!sr` seul : revoir sa liste.
- `!sr annuler` : tout effacer et recommencer.

# Les règles
- Un joueur hors guilde a droit à {pu} pièces. Un membre de la guilde sans l'addon garde la limite normale.
- Seuls les joueurs présents dans le raid sont écoutés.
- Après le verrou, un joueur qui n'avait pas de liste peut encore en donner une, en 3 minutes.
- L'officier qui enregistre est le chef du raid s'il est officier, sinon le créateur du raid s'il est là, sinon un autre officier présent.]] },
  { "off", "Pour les officiers", 6, [[
Les grades {grades} de la guilde gèrent les raids. Les autres membres peuvent s'inscrire et préparer leur liste, mais ne modifient rien d'autre.

# Avant le raid
- `Créer un raid`, en bas à gauche de l'onglet Raids. Les événements de guilde du calendrier du jeu qui nomment un raid s'ajoutent tout seuls.
- Colonne `Place` : un clic pour retenu, un autre pour remplaçant.
- `Gérer` puis `Choisir les retenus et les places` : places par classe et choix automatique.
- `Gérer` puis `Verrouiller la composition` : l'annonce donne alors les retenus.

# Au début du raid
- `Gérer` puis `Expliquer !sr au groupe` : le message pour les joueurs sans l'addon. Aussi avec `/cf sr`.
- `Gérer` puis `Ajouter un joueur sans l'addon (PU)` : saisir un joueur et sa liste vous-même.
- `Gérer` puis `Annoncer enchantements et toucher` : ce qui manque au raid.

# Les Smart SR
- Verrou à l'heure du raid. `Gérer` permet de verrouiller plus tôt ou de rouvrir.
- `Options` : la limite par raid et celle des joueurs hors guilde.

# Pour le maître de guilde
`Options` règle les grades qui gèrent les raids. Autre moyen : écrire CF:3 dans les informations de guilde pour les grades 1 à 3.]] },
  { "cmd", "Les commandes", nil, [[
À taper dans la discussion. `/compagnon` marche comme `/cf`.

# Tous les jours
- `/cf` : ouvrir ou fermer la fenêtre.
- `/cf aide` : ouvrir cette aide.
- `/cf butin` : les pièces tombées et qui les gagne.
- `/cf site` : l'adresse du site.

# Réglages
- `/cf langue` : passer de l'anglais au français.
- `/cf theme moderne` : changer d'apparence (moderne, classique ou compagnon).
- `/cf centrer` : remettre la fenêtre au centre, à sa taille normale.
- `/cf minicarte` : afficher ou masquer le bouton de la minicarte.
- `/cf infobulle` : afficher ou masquer les besoins BiS dans les infobulles.

# Officiers et maître de guilde
- `/cf sr` : expliquer !sr au raid.
- `/cf grade` : voir quels grades gèrent les raids.
- `/cf grade 3` : maître de guilde seulement, donne la gestion aux grades 1 à 3.

# En cas de souci
- `/cf sync` : forcer une synchronisation.
- `/cf metiers` : ouvrir les métiers de la guilde. `/cf metiers diag` : ce que l'addon lit de vos métiers, à copier et à envoyer.
- `/cf aidez` : ouvrir `Aidez-moi !`.
- `/cf consos` : ouvrir `Consos de raid`.
- `/cf sorts` : ce que l'addon lit de vos sorts en combat, à copier et à envoyer.
- `/cf diag` : l'état de la synchronisation, à copier et à envoyer.
- `/cf verif` : contrôler que chaque pièce des listes est au bon emplacement.
- `/cf talents` : ce que l'addon lit de vos talents, à copier et à envoyer.

# Joueurs sans l'addon, dans le raid
- `!sr` : voir les pièces conseillées, ou sa liste.
- `!sr 3 1` : choisir par numéros.
- `!sr nom de la pièce` : choisir par nom.
- `!sr annuler` : recommencer.]] },
  { "souci", "Un souci ?", nil, [[
# Je ne vois pas les raids de la guilde
1. Vérifiez que vous avez la même version que les autres : elle est écrite en bas à gauche de la fenêtre (en haut à droite dans les autres apparences).
2. Restez connecté 3 minutes en même temps qu'un officier qui a l'addon.
3. Toujours rien : tapez `/cf diag`, copiez le texte (Ctrl+A puis Ctrl+C) et envoyez-le à un officier.

# Je ne peux pas créer de raid
Seuls les grades {grades} le peuvent. Le maître de guilde change ce réglage dans `Options`.

# Je ne peux plus changer ma liste Smart SR
Le raid a commencé, elle est verrouillée. Demandez à un officier de la rouvrir.

# Une pièce que j'ai n'est pas cochée
Ouvrez votre banque une fois. Sinon, clic droit sur la pièce pour la marquer comme obtenue.

# Le bouton de la minicarte a disparu
Tapez `/cf minicarte`.

# La fenêtre du butin ne s'ouvre pas
Elle s'ouvre seule chez les officiers, le chef du raid et le maître du butin, si l'option est sur Oui dans `Options`. Sinon, tapez `/cf butin`.

# Après une mise à jour
Relancez le jeu : /reload ne suffit pas toujours.]] },
}
local byPage = { [1] = "bis", [2] = "talents", [3] = "guilde", [4] = "raids", [5] = "sr", [6] = "raids", [7] = "entraide", [8] = "sorts", [9] = "consos" }

local function vars()
  local v = { pu = "2", max = "15", grades = "1 à 2" }
  if CF.smart then v.pu = tostring(CF.smart.limit("pu")); v.max = tostring(CF.smart.limit(CF.guild.currentRaid() or "hyjal")) end
  if CF.guild then v.grades = Tr"1 à " .. CF.guild.maxGrade() end
  return v
end
local function format_(body)
  local v, out = vars(), {}
  body = body:gsub("{(%a+)}", v):gsub("`([^`]+)`", GOLD .. "%1|r")
  for line in string.gmatch(body .. "\n", "(.-)\n") do
    local l = line
    local h, n, rest = l:match("^# (.+)$"), l:match("^(%d+)%. (.+)$")
    if h then l = "|cffe8c26a" .. up(h) .. "|r"
    elseif n then l = GREEN .. n .. ".|r " .. rest
    elseif l:sub(1, 2) == "- " then l = GOLD .. "-|r " .. l:sub(3) end
    out[#out + 1] = l
  end
  return table.concat(out, "\n")
end

local F
local function show(id)
  for i, t in ipairs(T) do
    F.b[i]:Style(t[1] == id and "ribbon" or "dark")
    if t[1] == id then
      F.at = i; F.right.title:SetText(up(t[2])); F.body:Fill(format_(CF.english and CompagnonForeverEnglish.help[t[1]] or t[4]))
      F.go.page = t[3]
      if t[3] then F.go:Show() else F.go:Hide() end
    end
  end
  F.prev:SetAlpha(F.at > 1 and 1 or 0.35); F.next:SetAlpha(F.at < #T and 1 or 0.35)
end
-- id : sujet à ouvrir ; sans sujet, celui de l'onglet affiché. Un second clic sur le bouton referme.
function CF.openHelp(id)
  if F and F:IsShown() and not id then F:Hide(); return end
  if not F then
    F = U.window("CompagnonForeverAide", 760, 560, Tr"Aide")
    F:SetFrameStrata("DIALOG"); F:SetPoint("CENTER", 0, 10); F.b = {}
    F.left = card(F, Tr"Sujets"); F.left:SetPoint("TOPLEFT", 12, -44); F.left:SetSize(200, 464)
    for i, t in ipairs(T) do
      local b = skinButton(F.left, 180, 27, t[2], function() show(t[1]) end, 12); b:SetPoint("TOPLEFT", 10, -30 - (i - 1) * 30.4); F.b[i] = b
    end
    F.right = card(F, " "); F.right:SetPoint("TOPLEFT", 220, -44); F.right:SetSize(528, 464)
    F.body = U.scrollText(F.right, 500, 400); F.body:SetPoint("TOPLEFT", 14, -40)
    F.prev = skinButton(F, 34, 28, "<", function() if F.at > 1 then show(T[F.at - 1][1]) end end, 14); F.prev:SetPoint("BOTTOMLEFT", 220, 12); F.prev.tip = Tr"Sujet précédent"
    F.next = skinButton(F, 34, 28, ">", function() if F.at < #T then show(T[F.at + 1][1]) end end, 14); F.next:SetPoint("LEFT", F.prev, "RIGHT", 4, 0); F.next.tip = Tr"Sujet suivant"
    F.go = skinButton(F, 170, 28, Tr"Voir l'onglet", function(self) local p = F.go.page; F:Hide(); CF.showTab(p) end, 12, U.TITLE7); F.go:SetPoint("BOTTOMRIGHT", -12, 12)
    F.foot = text(F, 10, C.muted); F.foot:SetPoint("BOTTOMLEFT", 14, 20); F.foot:SetText(Tr"Pour revenir ici : /cf aide")
    CF.escape("CompagnonForeverAide")
  end
  CF.db.helpSeen = true
  show(id or byPage[CF.page and CF.page() or 0] or "debut"); F:Show(); F:Raise()
end
CF.helpTopics = T
