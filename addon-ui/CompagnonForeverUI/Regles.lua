-- Table de correspondance : chaque image du jeu (nom d'atlas ou fichier) -> ce qu'on en fait. Une seule table pour toutes les fenêtres,
-- c'est ce qui les rend cohérentes. La première ligne qui correspond l'emporte ; une image absente d'ici (icône, portrait, illustration) reste telle quelle.
local _, V = ...
-- NUL caché. Sur place, à la même taille : CREUX zone en retrait, CARTE ligne ou carte, TITRE filet sous un titre, RAYURE une ligne sur deux, FILET séparateur,
-- SURVOL, CHOIX, CASE, COCHE, icônes. Autour du cadre parent : BOUTON, CHAMP, ONGLET, POUCE. TEINTE et OR gardent le dessin, recoloré.
V.REGLES = {
  -- icônes et boutons dessinés
  { "CROIX", "redbutton%-exit", "ui%-panel%-minimizebutton", "cancelbutton%-up", "cancelbutton%-down", "common%-search%-clearbutton", "clearbroadcasticon" },
  { "AGRANDIR", "redbutton%-expand", "ui%-panel%-biggerbutton" }, { "REDUIRE", "redbutton%-condense", "redbutton%-minicondense", "ui%-panel%-smallerbutton" },
  { "NUL", "redbutton%-highlight", "cancelbutton%-highlight", "newplayertutorial%-yellowglow", "minimizebutton%-highlight" },
  { "FLECHE_G", "moneyframe\\arrow%-left", "ui%-spellbookicon%-prevpage", "sliderbar_button_left", "common%-dropdown%-icon%-back", "scrollleftbutton" }, { "FLECHE_D", "moneyframe\\arrow%-right", "ui%-spellbookicon%-nextpage", "sliderbar_button_right", "common%-dropdown%-icon%-next", "scrollrightbutton", "categorybutton%-arrow%-right", "sidebar%-nextarrow" },
  { "FLECHE_H", "minimal%-scrollbar%-arrow%-top", "scrollupbutton", "scrollbar_arrow_up", "chaticon%-scrollup" },
  { "FLECHE_B", "minimal%-scrollbar%-arrow%-bottom", "minimal%-scrollbar%-bottom%-top", "scrolldownbutton", "scrollbar_arrow_down", "common%-dropdown%-a%-button", "common%-dropdown%-c%-button", "ui%-dropdown%-arrow", "categorybutton%-arrow%-down", "chaticon%-scrolldown" },
  { "RADIOBOUTON", "ui%-radiobutton" }, { "OR", "^common%-icon%-", "squarebuttontextures", "chatframeexpandarrow", "ui%-achievement%-plusminus" },
  { "MOINS", "ui%-minusbutton", "button%-list%-minus", "collapseexpand%-up", "headericon_open" }, { "PLUS", "ui%-plusbutton%-up", "ui%-plusbutton%-down", "ui%-plusbutton%-disabled", "button%-list%-plus", "collapseexpand%-down", "headericon_closed", "character%-plus" },
  { "NUL", "ui%-plusbutton%-hilight", "collapseexpand%-hover" },
  -- cases et pastilles
  { "COCHE", "ui%-checkbox%-check", "ui%-checkbox%-swordcheck", "checkmark%-yellow" }, { "SURVOL", "ui%-checkbox%-highlight" }, { "CASE", "ui%-checkbox", "ticksquare", "ui%-multicheck", "checkbox%-minimal" },
  { "RADIO_PLEIN", "common%-radiobutton%-dot", "radialtick" }, { "RADIO", "common%-radiobutton%-circle", "tickradial" },
  -- barres de défilement
  { "POUCE", "scrollbar%-small%-thumb", "scrollbar%-knob", "scrollbar_thumb", "ui%-sliderbar%-button", "minimal_sliderbar_button$" },
  { "RAILV", "scrollbar%-track" },
  { "NUL", "ui%-scrollbar", "classicscrollbar", "character%-scrollbar", "scrollbar_background", "macropopup", "classtrainer%-scrollbar", "line_scrollbar" },
  { "RAIL", "minimal_sliderbar_middle" }, { "NUL", "minimal_sliderbar", "ui%-sliderbar" },
  -- champs et menus déroulants
  { "CHAMP", "common%-coinbox", "common%-currencybox", "common%-search%-border", "common%-input%-border", "ui%-inputfield", "common%-searchbar", "searchbar$", "common%-dropdown%-textholder", "common%-dropdown%-b%-button", "ui%-dropdown%-left", "ui%-dropdown%-right", "ui%-dropdown%-middle", "gray%-button%-entrybox", "labelframe", "chatinputborder", "filterborder", "moneyframe%-border", "ui%-tabnameborder", "common\\moneyframe" },
  { "OR", "node%-circle%-gray", "iconframe%-passive", "magnifyingglass", "searchbar%-icon", "icon%-search", "refreshbutton", "rotationleft", "rotationright", "button%-autosort", "settings%-icon", "modelcontrolpanel" },
  -- onglets
  { "ONGLET", "uiframe%-activetab", "uiframe%-tab", "columntabs", "ui%-character%-inactivetab", "ui%-character%-activetab", "tab%-divider", "auctionhouse%-selltab" },
  { "ANNEAU", "common%-sidetab%-selected", "stattab%-selected", "checkbuttonhilight", "checkbuttonglow", "iconframe%-checked" },
  { "CHOIX", "row%-select", "recipe_active", "ui%-silver%-button%-select", "nav%-button%-select", "secondary%-select", "button%-selected", "petlist%-buttonselect", "search%-select", "tab%-highlight%-yellow", "thumbnailborder%-on", "spec%-selected%-background1$" },
  { "LUEUR", "tradeframe%-highlight" },
  { "SURVOL", "ui%-row%-highlight", "recipe_hover", "common%-sidetab%-hover", "ui%-character%-tab%-highlight", "mousehilight", "buttonhilight", "titlehighlight", "highlightbar", "search%-highlight", "nav%-button.*%-highlight", "buttonhighlight$", "button%-highlight", "button.*%-hover", "category%-highlight", "reputationbar%-highlight", "store%-item%-highlight", "spec%-hover", "linemouseover", "customize%-mouseover", "statusbar%-highlight", "questitemhighlight", "invitebutton%-highlight", "iconframe%-hover", "friendslist.*highlight", "button%-.*%-hi$", "iconframe%-mouseover" },
  { "NUL", "spec%-selected%-background", "common%-sidetab%-mask%-", "spellbook%-tab%-frame%-glow" },
  { "CONTOUR", "info%-stattab$" },
  { "BOUTONPLACE", "common%-sidetab$", "spellbook%-tab%-frame", "skilllinetab", "questlog%-tab$", "guildbankframe%-tab", "guildbankframe%-newtab", "button%-square%-gray", "ui%-squarebutton", "squarebuttonbrown", "questlog%-button", "journeys%-.*%-button", "title%-tab$", "pagebutton%-background" },
  -- boutons à texte
  { "BOUTON", "redbutton%-left", "redbutton%-center", "redbutton%-right", "goldredbutton", "%-redbutton", "^redbutton", "ui%-panel%-button", "ui%-dialogbox%-button", "ui%-dialogbox%-goldbutton", "ui%-silver%-button", "ui%-silverbuttonlg", "button%-tertiary", "goldframe%-button", "communities%-nav%-button%-green", "ui%-button%-borders", "map%-filter%-button", "log%-button%-up", "log%-button%-down", "questmap_button", "summonbutton", "calendar%-button" },
  -- emplacements d'objets : le fond et le bord sont posés avec l'icône
  { "SLOT", "loottoast%-itemborder", "iconframe%-large", "square%-box%-c60", "ui%-quickslot2", "ui%-emptyslot", "gearslot", "ui%-slot%-background", "item%-slotframe", "bag%-slotframe", "bag%-slot%-bg", "guildbankframe%-slots", "merchant%-labelslots", "questitemnameframe", "ammoslot", "iconframe%-shadow", "itemicon.*border", "questitemborder", "slot%-frame", "slot%-bg", "slot%-background", "iconframe$", "iconframe%-inactive", "spec%-border", "mailitemborder", "paperdoll%-slot", "ui%-bag%-1slot", "outfiticon%-frame", "thumbnailborder", "iconborder$", "square%-frame", "frame%-item$", "char%-paperdoll" },
  { "SURVOL", "ui%-quickslot%-depress", "iconframe%-down" },
  -- séparateurs
  { "FILET", "devider", "divider", "dividerline", "invoiceline", "horizontalbreak", "ui%-lfg%-separator", "options_horizontal", "talentframe%-horizontal", "talentframe%-vertical", "glues%-announcementpopup%-line", "prestige%-rewardline", "nav%-button%-tertiary%-filterline", "complete%-line" },
  { "NUL", "scrollline", "classtrainer%-horizontalbar", "moneyframe\\ui%-moneyframe$" },
  -- titres de groupe, lignes, cartes
  { "TITRE", "info%-title$", "recipe%-header", "questlog%-header%-glow", "storyheader", "reward%-header", "bonusobjectives%-title%-bg", "ui%-achievement%-recentheader", "collapsibleheader", "slotheader", "ej.*header", "gearmanager%-title", "buy%-noncommodities%-header", "char%-stat%-", "charactercreate%-labelframe", "battleslottitle", "button%-list%-collapseexpand" },
  { "RAYURE", "itemlevel%-bounce", "statscomparisonbackground", "line%-bounce", "search%-rowbg", "list%-backplate", "reputationlines", "ui%-textbackground", "ui%-achievement%-statsbackground", "item%-backplate" },
  { "CARTE", "itementry%-background", "lootframe\\loottoast", "friendship%-parts%-background", "craftingorders%-header%-frame", "nav%-button", "petlist%-button", "followerlistbutton", "categorybutton", "groupfinder%-button%-", "pvpqueue%-button", "itemcard_bg", "category%-background", "parchment%-horizontal", "achievement%-stat%-buttons", "itemheaderframe", "petcard%-bg", "honor%-levelbg", "card%-", "recrafting%-panel", "skillup%-bg", "toast%-background", "iconrow%-background", "loottab%-set%-background", "invitebutton%-", "choicereagent%-frame", "equipment%-background", "achievementbg$", "qualitypane%-bg", "campcollection%-bg%-text", "characterinfo%-border$" },
  -- barres de progression
  { "BARRE", "targetingframe\\ui%-statusbar", "barfill$", "stat%-bar%-white", "timer%-fill" },
  { "CHAMPPLACE", "lootroll%-timer%-background", "stat%-bar%-bg", "bar%-background", "bar%-bg", "barbg", "dependencybar%-bg", "honor%-bar%-bg", "skillbar%-bg" },
  { "NUL", "lootroll%-timer%-border", "bar%-frame", "bar%-border", "skills%-bar$", "skills%-barborder", "progressbar%-frame", "castingbar%-border", "expbar%-left", "expbar%-right", "expbar%-mid", "healthbar%-left", "healthbar%-right", "healthbar%-mid", "qualitybar%-frame", "ui%-character%-reputationbar$", "progressbar%-border" },
  -- grands fonds : zones en retrait
  { "CREUX", "mountjournal%-bg", "ui%-ej%-lorebg", "activities%-container$", "adventureguide%-pane", "guildfinder%-card$", "categories%-background", "spellbook%-page%-.*%-c60", "common%-insideframe", "auctionhouse%-background", "collections%-background%-tile", "groupfinder%-background", "pvpqueue%-.*background", "professions%-.*background", "profession%-background", "minimizedview%-background", "ui%-ej%-journalbg", "transfer%-log%-background", "transfer%-panel%-background", "token%-info%-background", "communities%-widebackground", "options_innerframe", "sideframe$", "questbg", "questdetailsbackgrounds", "questlog%-main%-background", "questlog%-empty", "questlog%-background", "ui%-questlog%-empty%-topleft", "lorebackground", "itemtext%-.*%-topleft", "pvpflyout%-background%-middle", "choicepopup%-background", "activities%-background", "ui%-mailframebg", "stationerytest1", "stationery\\.*1$", "ui%-journeys%-bg", "npcreward", "detailbackground", "summarylist", "ui%-gearmanager%-border", "professions%-book%-left", "spell%-book%-bg", "bank%-frame%-background", "guildvaultbg", "warboard", "qualitywindow" },
  -- tout le reste du décor d'origine : pierre, métal, parchemin, bois, cuir, ombres
  { "NUL", "adventuremap_topborder", "achievement%-achievementbackground", "gamepad%-mapquestlog", "ui%-tutorial%-frame", "guildframe\\guildextra", "battlebar%-swappetshadow", "activities%-container%-shadow", "castingbar%-textbox", "mapcornershadow", "nineslice", "battleslotframe", "battleslot%-shadow", "threeslice", "^[_!]?ui%-frame%-", "uiframebackground", "framegeneral\\", "dialogframe\\dialogframe", "ui%-dialogbox", "shadowoverlay", "thinborder", "bluemenu", "parchment", "stationery", "itemtextframe\\", "questframe\\questbg", "questbookbg", "ui%-questlog%-empty", "questlog%-frame", "questlog%-reward%-t", "questportrait$", "lorebottomshadow",
    "ui%-character%-info%-.*%-bg$", "stat%-stonebg", "racebg%-overlay", "ui%-character%-general", "ui%-character%-honor%-", "paperdollsidebartabs", "ui%-merchant", "merchant%-botframe", "tabardframe", "guildframe\\guildframe", "guildinspect%-parts", "guildbankframe\\corners", "guildbankframe\\horiz", "guildbankframe\\vert", "emblemborder",
    "bank%-frame", "achievement%-header", "achievement%-borders", "metalborder", "woodborder", "rightddlinset", "tsunami", "achievementwatermark", "statwatermark", "comparisonheader", "generalframe%-insetframe", "collections%-background", "insetshadow", "auctionpost", "auctionhousedressup", "char%-paperdoll", "talents%-background%-c60", "talents%-background%-bottombar", "talents%-inner%-frame", "pvpflyout", "talentframe%-parts", "talentframe\\",
    "spellbook%-background", "spellbook%-corner", "spellbook\\spellbook%-page", "spellbook\\spellbook%-parts", "professions%-book", "spellbook\\professionsbook", "calendarframe_", "calendarshadows", "calendarbackground", "vehicleseats_", "chatframe\\chatframetab", "helptextures", "notefram", "trainertextures", "tutorialframebackground", "ui%-tooltip%-border", "ui%-tooltip%-background", "backplate%-minimized", "ui%-background%-rock", "ui%-ej%-bossmodelpaper", "encounterjournaltextures_tile", "petstable%-parts", "party%-border", "party%-background", "allianceframe", "hordeframe", "adventuresframe", "filigree", "gradient%-bottom", "onlinedivider", "currency%-shadow", "bag%-border", "textpanel%-border", "raretybg", "itemcard_stroke", "common%-dropdown%-bg", "common%-dropdown%-c%-bg", "class%-background%-shadow", "backplatefull", "character%-panel%-background", "goldborder", "timerbackground", "plusmanz%-battlenetbg", "ui%-ej%-background", "friends%-main", "spec%-background", "blackmarket" },
}
-- Quand le jeu ne donne que le numéro d'un fichier, on retrouve son nom ici (liste produite à partir du code du jeu).
V.FICHIERS = [[
achievementframe\ui-achievement-achievementwatermark
achievementframe\ui-achievement-borders
achievementframe\ui-achievement-category-background
achievementframe\ui-achievement-category-highlight
achievementframe\ui-achievement-comparisonheader
achievementframe\ui-achievement-header
achievementframe\ui-achievement-iconframe
achievementframe\ui-achievement-metalborder-joint
achievementframe\ui-achievement-metalborder-left
achievementframe\ui-achievement-metalborder-top
achievementframe\ui-achievement-parchment
achievementframe\ui-achievement-parchment-horizontal
achievementframe\ui-achievement-parchment-horizontal-desaturated
achievementframe\ui-achievement-progressbar-border
achievementframe\ui-achievement-progressive-iconborder
achievementframe\ui-achievement-recentheader
achievementframe\ui-achievement-rightddlinset
achievementframe\ui-achievement-stat-buttons
achievementframe\ui-achievement-statsbackground
achievementframe\ui-achievement-statusbar-highlight
achievementframe\ui-achievement-statwatermark
achievementframe\ui-achievement-tsunami-corners
achievementframe\ui-achievement-woodborder
achievementframe\ui-achievement-woodborder-corner
achievementframe\ui-guildachievement-parchment-horizontal
achievementframe\ui-guildachievement-parchment-horizontal-desaturated
artifacts\_artifacts-dependencybar-bg
auctionframe\auctionhousedressupframe-bottom
auctionframe\auctionhousedressupframe-corner
auctionframe\auctionhousedressupframe-top
auctionframe\ui-auctionpost-background
auctionframe\ui-auctionpost-endcaps
auctionframe\ui-auctionpost-middle
buttons\buttonhilight-round
buttons\buttonhilight-square
buttons\cancelbutton-down
buttons\cancelbutton-highlight
buttons\cancelbutton-up
buttons\checkbuttonglow
buttons\checkbuttonhilight
buttons\checkbuttonhilight-blue
buttons\collapsibleheader
buttons\ui-button-borders
buttons\ui-checkbox-check
buttons\ui-checkbox-check-disabled
buttons\ui-checkbox-down
buttons\ui-checkbox-highlight
buttons\ui-checkbox-swordcheck
buttons\ui-checkbox-up
buttons\ui-common-mousehilight
buttons\ui-dialogbox-button-disabled
buttons\ui-dialogbox-button-down
buttons\ui-dialogbox-button-highlight
buttons\ui-dialogbox-button-up
buttons\ui-dialogbox-goldbutton-disabled-left
buttons\ui-dialogbox-goldbutton-disabled-middle
buttons\ui-dialogbox-goldbutton-disabled-right
buttons\ui-dialogbox-goldbutton-down-left
buttons\ui-dialogbox-goldbutton-down-middle
buttons\ui-dialogbox-goldbutton-down-right
buttons\ui-dialogbox-goldbutton-up-left
buttons\ui-dialogbox-goldbutton-up-middle
buttons\ui-dialogbox-goldbutton-up-right
buttons\ui-emptyslot
buttons\ui-emptyslot-disabled
buttons\ui-emptyslot-white
buttons\ui-minusbutton-down
buttons\ui-minusbutton-up
buttons\ui-multicheck-disabled
buttons\ui-multicheck-up
buttons\ui-pagebutton-background
buttons\ui-panel-button-disabled
buttons\ui-panel-button-disabled-down
buttons\ui-panel-button-down
buttons\ui-panel-button-glow
buttons\ui-panel-button-highlight
buttons\ui-panel-button-up
buttons\ui-plusbutton-hilight
buttons\ui-plusbutton-up
buttons\ui-quickslot-depress
buttons\ui-quickslot2
buttons\ui-refreshbutton
buttons\ui-rotationleft-button-down
buttons\ui-rotationleft-button-up
buttons\ui-rotationright-button-down
buttons\ui-rotationright-button-up
buttons\ui-scrollbar-knob
buttons\ui-scrollbar-scrolldownbutton-disabled
buttons\ui-scrollbar-scrolldownbutton-down
buttons\ui-scrollbar-scrolldownbutton-highlight
buttons\ui-scrollbar-scrolldownbutton-up
buttons\ui-scrollbar-scrollupbutton-disabled
buttons\ui-scrollbar-scrollupbutton-down
buttons\ui-scrollbar-scrollupbutton-highlight
buttons\ui-scrollbar-scrollupbutton-up
buttons\ui-silver-button-down
buttons\ui-silver-button-highlight
buttons\ui-silver-button-select
buttons\ui-silver-button-up
buttons\ui-silverbuttonlg-left-down
buttons\ui-silverbuttonlg-left-hi
buttons\ui-silverbuttonlg-left-up
buttons\ui-silverbuttonlg-mid-down
buttons\ui-silverbuttonlg-mid-hi
buttons\ui-silverbuttonlg-mid-up
buttons\ui-silverbuttonlg-right-down
buttons\ui-silverbuttonlg-right-hi
buttons\ui-silverbuttonlg-right-up
buttons\ui-sliderbar-background
buttons\ui-sliderbar-border
buttons\ui-sliderbar-button-horizontal
buttons\ui-slot-background
buttons\ui-spellbookicon-nextpage-disabled
buttons\ui-spellbookicon-nextpage-down
buttons\ui-spellbookicon-nextpage-up
buttons\ui-spellbookicon-prevpage-disabled
buttons\ui-spellbookicon-prevpage-down
buttons\ui-spellbookicon-prevpage-up
buttons\ui-squarebutton-disabled
buttons\ui-squarebutton-down
buttons\ui-squarebutton-up
calendar\calendarbackground
calendar\calendarframe_sides
calendar\calendarframe_topandbottom
calendar\calendarshadows
calendar\ui-calendar-button
castingbar\ui-castingbar-border
castingbar\ui-castingbar-border-small
characterframe\char-paperdoll-horizontal
characterframe\char-paperdoll-parts
characterframe\char-paperdoll-vertical
characterframe\char-stat-middle
characterframe\ui-party-background
characterframe\ui-party-border
chatframe\chatframetab
chatframe\ui-chaticon-scrolldown-disabled
chatframe\ui-chaticon-scrolldown-down
chatframe\ui-chaticon-scrolldown-up
chatframe\ui-chatinputborder-left
chatframe\ui-chatinputborder-left2
chatframe\ui-chatinputborder-mid2
chatframe\ui-chatinputborder-right
chatframe\ui-chatinputborder-right2
classtrainerframe\trainertextures
classtrainerframe\ui-classtrainer-filterborder
classtrainerframe\ui-classtrainer-horizontalbar
classtrainerframe\ui-classtrainer-scrollbar
common\bluemenu-goldborder-horiz
common\bluemenu-main
common\bluemenu-shadowcovers
common\bluemenu-vert
common\common-input-border
common\common-input-border-b
common\common-input-border-bl
common\common-input-border-br
common\common-input-border-l
common\common-input-border-m
common\common-input-border-r
common\common-input-border-t
common\common-input-border-tl
common\common-input-border-tr
common\dark-goldframe-button
common\dark-goldframe-button-pressed
common\moneyframe
common\shadowoverlay-bottom
common\shadowoverlay-corner
common\shadowoverlay-left
common\shadowoverlay-right
common\shadowoverlay-top
common\thinborder-bottom
common\thinborder-bottomleft
common\thinborder-bottomright
common\thinborder-left
common\thinborder-right
common\thinborder-top
common\thinborder-topleft
common\thinborder-topright
common\ui-modelcontrolpanel
common\ui-tooltipdivider-transparent
common\whiteiconframe
containerframe\ui-bag-1slot
dialogframe\dialogframe-bot
dialogframe\dialogframe-corners
dialogframe\dialogframe-left
dialogframe\dialogframe-right
dialogframe\dialogframe-top
dialogframe\ui-dialogbox-background
dialogframe\ui-dialogbox-background-dark
dialogframe\ui-dialogbox-border
dialogframe\ui-dialogbox-corner
dialogframe\ui-dialogbox-divider
dialogframe\ui-dialogbox-gold-border
dialogframe\ui-dialogbox-testwatermark-border
encounterjournal\ui-ej-background-default
encounterjournal\ui-ej-bossmodelpaperframe
encounterjournal\ui-ej-journalbg
encounterjournal\ui-encounterjournaltextures_tile
framegeneral\_ui-frame
framegeneral\ui-background-marble
framegeneral\ui-background-rock
framegeneral\ui-frame
friendsframe\battlenet-friends-main
friendsframe\clearbroadcasticon
friendsframe\plusmanz-battlenetbg
friendsframe\ui-friendsframe-highlightbar
friendsframe\ui-friendsframe-highlightbar-blue
friendsframe\ui-friendsframe-onlinedivider
friendsframe\ui-toast-background
friendsframe\whoframe-columntabs
glues\charactercreate\charactercreate-labelframe
glues\common\textpanel-border
guildbankframe\corners
guildbankframe\guildvaultbg
guildbankframe\horiztile
guildbankframe\ui-guildbankframe-emblemborder
guildbankframe\ui-guildbankframe-newtab
guildbankframe\ui-guildbankframe-slots
guildbankframe\ui-guildbankframe-tab
guildbankframe\ui-tabnameborder
guildbankframe\verttile
guildframe\guildframe
guildframe\guildinspect-parts
helpframe\cs_helptextures
itemtextframe\itemtext-
lfgframe\ui-lfg-separator
mailframe\mailitemborder
mailframe\ui-mailframe-invoiceline
mailframe\ui-mailframebg
merchantframe\ui-merchant-labelslots
minimap\ui-minimap-zoombutton-highlight
moneyframe\ui-moneyframe-border
paperdoll\ui-paperdoll-slot-relic
paperdollinfoframe\character-plus
paperdollinfoframe\paperdollsidebartabs
paperdollinfoframe\ui-character-ammoslot
paperdollinfoframe\ui-character-general-bottomleft
paperdollinfoframe\ui-character-general-bottomright
paperdollinfoframe\ui-character-general-topleft
paperdollinfoframe\ui-character-general-topright
paperdollinfoframe\ui-character-honor-bottomleft
paperdollinfoframe\ui-character-honor-bottomright
paperdollinfoframe\ui-character-honor-topleft
paperdollinfoframe\ui-character-honor-topright
paperdollinfoframe\ui-character-reputation-detailbackground
paperdollinfoframe\ui-character-reputationbar
paperdollinfoframe\ui-character-reputationbar-highlight
paperdollinfoframe\ui-character-reputationlines
paperdollinfoframe\ui-character-scrollbar
paperdollinfoframe\ui-character-skills-bar
paperdollinfoframe\ui-character-skills-barborder
paperdollinfoframe\ui-character-tab-highlight
paperdollinfoframe\ui-character-tab-highlight-yellow
paperdollinfoframe\ui-gearmanager-border
paperdollinfoframe\ui-gearmanager-title-background
petstableframe\petstable-parts
pvpframe\silvericonborder
questframe\questbg
questframe\questbookbg
questframe\questportrait
questframe\skillup-bg
questframe\ui-horizontalbreak
questframe\ui-questitemhighlight
questframe\ui-questitemnameframe
questframe\ui-questlog-empty-botleft
questframe\ui-questlog-empty-botright
questframe\ui-questlog-empty-topleft
questframe\ui-questlog-empty-topright
questframe\ui-questlogtitlehighlight
questframe\ui-questmap_button
questframe\ui-questtitlehighlight
questframe\ui-textbackground-backdropbackground
spellbook\professions-book-left
spellbook\professions-book-right
spellbook\professionsbook
spellbook\spellbook-page-1
spellbook\spellbook-page-2
spellbook\spellbook-parts
spellbook\spellbook-skilllinetab
stationery\stationerytest1
stationery\stationerytest2
store\store-item-highlight
tabardframe\tabardframecustomizationframe
tabardframe\tabardframeouterframe
talentframe\pettalent-shadowoverlay
talentframe\talentframe-horizontal
talentframe\talentframe-horizontal2
talentframe\talentframe-parts
talentframe\talentframe-vertical
talentframe\talentframe-vertical2
timemanager\timerbackground
tooltips\ui-tooltip-background
tooltips\ui-tooltip-border
tradeframe\ui-tradeframe-highlight
tutorialframe\tutorialframebackground
buttons\ui-panel-minimizebutton-up
buttons\ui-panel-minimizebutton-down
buttons\ui-panel-minimizebutton-disabled
buttons\ui-panel-minimizebutton-highlight
paperdollinfoframe\ui-character-activetab
paperdollinfoframe\ui-character-inactivetab
buttons\ui-plusbutton-down
buttons\ui-plusbutton-disabled
buttons\ui-radiobutton
buttons\squarebuttontextures
chatframe\chatframeexpandarrow
achievementframe\ui-achievement-plusminus
buttons\ui-minusbutton-disabled
dialogframe\ui-dialogbox-header
achievementframe\ui-achievement-achievementbackground
achievementframe\ui-achievement-statscomparisonbackground
moneyframe\arrow-left-up
moneyframe\arrow-left-down
moneyframe\arrow-right-up
moneyframe\arrow-right-down
moneyframe\ui-moneyframe
tutorialframe\ui-tutorial-frame
guildframe\guildextra
lootframe\loottoast
petbattles\mountjournal-bg
encounterjournal\ui-ej-lorebg-default
targetingframe\ui-statusbar
targetingframe\ui-targetingframe-barfill
]]
