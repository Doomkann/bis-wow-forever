-- Compagnon Forever : listes BiS du site en jeu, et synchronisation des besoins BiS dans la guilde.
local ADDON = ...
local CF = {}
_G.CompagnonForever = CF
local D = CompagnonForeverData

-------------------------------------------------------------------------------
-- Langue : le code est écrit en français, Tr(texte) donne l'anglais quand l'addon est en anglais (English.lua, fait par
-- tools/addon_english.py). Un client français est en français, les autres en anglais ; /cf langue change ce choix.
-- Les tables écrites au chargement passent par CF.late : elles sont traduites une fois la langue connue.
-------------------------------------------------------------------------------
local EN, late = CompagnonForeverEnglish, {}
local function Tr(s) return CF.english and EN.ui[s] or s end
CF.Tr = Tr
function CF.late(t) late[#late + 1] = t; return t end
local function walk(t)
  for k, v in pairs(t) do
    if type(v) == "table" then walk(v)
    elseif type(v) == "string" then
      local c, rest = string.match(v, "^(|c%x%x%x%x%x%x%x%x)(.+)$")
      local e = EN.ui[v] or (rest and EN.ui[rest] and c .. EN.ui[rest]); if e then t[k] = e end
    end
  end
end
local function source(s)
  local base, p = string.match(s, "^(.-) %((%d[%d,]*) %%%)$"); base = base or s
  base = EN.src[base] or base
  return p and (base .. " (" .. string.gsub(p, ",", ".") .. "%)") or base
end
function CF.setLanguage(want)
  CF.english = EN ~= nil and (want or (GetLocale() == "frFR" and "fr" or "en")) == "en"
  if not CF.english then   -- en français, les traductions quittent la mémoire ; un client anglais garde le nom des talents, qui sert à les reconnaître
    EN = EN and GetLocale() ~= "frFR" and { tal = EN.tal } or nil; CompagnonForeverEnglish = nil; return
  end
  for _, t in ipairs(late) do walk(t) end
  walk(D.slots); walk(D.classes); walk(D.lists); walk(D.strats); walk(CompagnonForeverStrats or {})
  for _, r in ipairs(D.raids or {}) do r.n = Tr(r.n) end
  for _, sp in pairs(D.specs) do
    sp.n = Tr(sp.n); walk(sp.ench or {})
    for _, b in ipairs(sp.builds or {}) do b.n, b.d, b.pop = Tr(b.n), b.d and Tr(b.d), b.pop and Tr(b.pop) end
  end
  for _, it in pairs(D.items) do it[4] = source(it[4] or "") end
  -- talents : noms et descriptions officiels en anglais, dans le même ordre
  local at = {}
  for cls, T in pairs(CompagnonForeverTalents or {}) do
    at[cls] = {}
    for i, x in ipairs(T.t) do local e = EN.tal[cls] and EN.tal[cls][i]; if e then x[6], x[8] = e[1], e[2]; at[cls][x[1] .. "." .. x[2] .. "." .. x[3]] = e[1] end end
  end
  for _, sp in pairs(D.specs) do for _, b in ipairs(sp.builds or {}) do for _, x in ipairs(b.t) do x[6] = at[sp.c] and at[sp.c][x[1] .. "." .. x[2] .. "." .. x[3]] or x[6] end end end
  EN.src = nil   -- déjà recopiées
  if CF.onLanguage then CF.onLanguage() end
end

-- Fonctions de discussion : le client récent les a rangées ailleurs, les anciens noms peuvent manquer.
function CF.chat(...) local f = SendChatMessage or (C_ChatInfo and C_ChatInfo.SendChatMessage); if f then pcall(f, ...) end end
function CF.insertLink(l) local f = ChatEdit_InsertLink or (ChatFrameUtil and ChatFrameUtil.InsertLink); return f and l and f(l) end
-- texte lisible, ou nil : pendant un combat de boss, le jeu peut cacher la discussion aux addons (valeur « secrète »)
function CF.plain(v) if type(v) ~= "string" or (issecretvalue and issecretvalue(v)) then return nil end return v end
-- heure du serveur quand le jeu la donne : deux PC dont les horloges diffèrent restent d'accord sur la version la plus récente
function CF.now() local ok, t = pcall(GetServerTime or time); return ok and type(t) == "number" and t or time() end

CF.PREFIX = "CmpFvr1"          -- préfixe des messages d'addon (protocole version 1)
CF.PROTO = "1"
-- emplacements du site -> emplacements d'inventaire du jeu
CF.INV = { head = 1, neck = 2, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10, waist = 6, legs = 7, feet = 8,
  ring1 = 11, ring2 = 12, trinket1 = 13, trinket2 = 14, weapon = 16, offhand = 17, relic = 18, ranged = 18 }
CF.SLOT_ORDER = {}
for i, s in ipairs(D.slots) do CF.SLOT_ORDER[i] = s[1] end

-- Compatibilité : les clients récents rangent ces fonctions dans C_Item (GetItemIcon n'existe plus).
local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
local GetItemIcon = GetItemIcon or (C_Item and C_Item.GetItemIconByID)
CF.GetItemInfo = GetItemInfo
local function now() return CF.now() end

-------------------------------------------------------------------------------
-- Noms : dans WoW Forever un personnage s'appelle « Prénom Nom ». UnitName renvoie le prénom puis le nom (pas le royaume),
-- les messages arrivent signés « Prénom Nom », et deux joueurs peuvent avoir le même prénom.
-- CF.short(nom) ramène toutes les écritures (Prénom Nom, Prénom-Nom, Prénom Nom-Royaume, Prénom-Royaume, prénom seul)
-- à une seule : « Prénom Nom ». Un prénom seul n'est complété que si un seul joueur connu (guilde, groupe) le porte.
-------------------------------------------------------------------------------
local known, byFirst, byGlue, memo = {}, {}, {}, {}
CF.nameVer = 0
local function glue(n) return string.lower((n:gsub("%s", ""))) end
-- écriture ramenée à « Prénom Nom », sans compléter un prénom seul
local bare, bareN = {}, 0   -- déjà lus
function CF.bareName(name)
  local was = bare[name]; if was then return was end
  local n = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " "):gsub("%-+$", "")   -- « Prénom- » : royaume vide (cas de WoW Forever)
  local a, b = string.match(n, "^(.-)%-(.+)$")
  if a and a ~= "" then
    if string.find(a, " ", 1, true) or string.find(b, " ", 1, true) or glue(b) == glue(GetRealmName() or "") then n = a else n = a .. " " .. b end
  end
  if bareN > 3000 then bare, bareN = {}, 0 end
  if (GetRealmName() or "") ~= "" then bare[name] = n; bareN = bareN + 1 end   -- le nom du royaume sert à lire « Prénom-Royaume »
  return n
end
local function short(name)
  if not name or name == "" then return "" end
  local m = memo[name]; if m then return m end
  local n = CF.bareName(name)
  n = (not string.find(n, " ", 1, true) and byFirst[n]) or byGlue[glue(n)] or n
  memo[name] = n
  return n
end
CF.short = short
-- retient un nom complet ; vrai s'il est nouveau
function CF.learnName(name)
  local n = short(name)
  if known[n] or not string.find(n, " ", 1, true) then return false end
  local first = string.match(n, "^(%S+)")
  known[n] = true; byGlue[glue(n)] = n
  if byFirst[first] == nil then byFirst[first] = n else byFirst[first] = false end
  memo = {}; CF.nameVer = CF.nameVer + 1
  return true
end
function CF.unitName(u)
  local first, last = UnitName(u)
  if not first then return nil end
  if type(last) == "string" and last ~= "" then return first .. " " .. last end
  return short(first)
end
-- mon nom ne change pas : gardé dès que le jeu le donne en entier (il est demandé des centaines de fois dans une grande guilde)
local myName
function CF.me()
  if myName then return myName end
  local n = CF.unitName("player"); if n and string.find(n, " ", 1, true) then myName = n end
  return n or ""
end
-- nom complet du i-ème joueur du raid
function CF.raidName(i) return CF.unitName("raid" .. i) or (GetRaidRosterInfo and GetRaidRosterInfo(i) and short((GetRaidRosterInfo(i)))) or nil end
function CF.learnGroup()
  local new = CF.learnName(CF.me())
  if IsInRaid() then for i = 1, GetNumGroupMembers() do local n = CF.raidName(i); if n and CF.learnName(n) then new = true end end
  elseif IsInGroup() then for i = 1, GetNumSubgroupMembers() do local n = CF.unitName("party" .. i); if n and CF.learnName(n) then new = true end end end
  return new
end

-------------------------------------------------------------------------------
-- Données du personnage
-------------------------------------------------------------------------------
local db, char
local function playerKey() return CF.me() end

function CF.classToken() local _, c = UnitClass("player"); return c end
function CF.faction() return UnitFactionGroup("player") == "Alliance" and "A" or "H" end

-- Spé proposée d'après les talents (l'arbre qui a le plus de points).
function CF.guessSpec()
  local c = CF.classToken(); local trees = D.trees[c]; if not trees then return nil end
  local best, bestPts = 1, -1
  local ok, _, P = pcall(CF.myTalents)
  for i = 1, 3 do
    local pts = ok and P and P[i] or 0
    if pts > bestPts then best, bestPts = i, pts end
  end
  return trees[best] or trees[1]
end

function CF.spec() return char and char.spec end
-- Spé 1 et spé 2 déclarées à la guilde (liste des membres). Tant que la spé 1 n'est pas choisie, c'est la spé affichée dans « Ma liste ».
function CF.mainSpec() return char and (char.s1 or char.spec) end
function CF.offSpec() return char and char.s2 end
function CF.setGuildSpec(n, spec)
  local s1, s2 = CF.mainSpec(), char.s2
  if n == 1 then if spec == s2 then s2 = s1 end; s1 = spec
  else if spec == s1 then return end; s2 = spec end
  char.s1, char.s2 = s1, s2
  if n == 1 then CF.setSpec(spec) else CF.changed() end
  if CF.guild and CF.guild.respec then CF.guild.respec() end
  CF.broadcast(true)
end
function CF.list() return char and char.list or "k" end
function CF.tier() return char and char.tier or "pre" end
-- liste « pour mon personnage » : atteindre le cap de toucher avant tout (réglage par personnage, activé par défaut)
function CF.capFirst() return not (char and char.capFree) end
function CF.setCapFirst(on) char.capFree = (not on) or nil; CF.changed() end

-- Listes possibles pour une spé et un palier (pré-raid ou phase 1).
function CF.listsFor(spec, tier)
  local out, s = {}, D.specs[spec]; if not s then return out end
  local order = tier == "raid" and { "m", "C", "K", "y", "p", "l" } or { "m", "c", "k", "w", "x", "t", "b", "r", "f", "l" }
  for _, p in ipairs(order) do if tContains(s.lists, p) and D.lists[p] then out[#out + 1] = p end end
  return out
end

-- Sélection d'une liste : { emplacement = id d'objet }.
-- « m » : calculée en jeu à partir des pièces portées (Opt.lua).
function CF.selection(spec, list, fac, tier)
  if list == "m" and CF.opt and D.opt[spec] then return (CF.opt.forMe(spec, tier or CF.tier(), fac or CF.faction())) end
  local s = D.sel[spec] and D.sel[spec][list]; if not s then return {} end
  return s.B or s[fac or CF.faction()] or s.H or {}
end

function CF.itemName(id)
  local n = GetItemInfo and GetItemInfo(id)
  if n then return n end
  local it = D.items[id]; if not it then return "#" .. id end
  return (not CF.english and it[1] ~= "" and it[1]) or it[2] or it[1]
end
function CF.itemQuality(id) local it = D.items[id]; return it and it[3] or 1 end
function CF.itemSource(id) local it = D.items[id]; return it and it[4] or "" end
function CF.isTwoHand(id) local it = D.items[id]; return it and it[5] == 1 end

-- Icône d'un objet, selon les fonctions que le client propose
function CF.itemIcon(id)
  if not id then return nil end
  local ic
  if C_Item and C_Item.GetItemIconByID then ic = C_Item.GetItemIconByID(id) end
  if not ic and GetItemIcon then ic = GetItemIcon(id) end
  if not ic and GetItemInfoInstant then ic = select(5, GetItemInfoInstant(id)) end
  if not ic and GetItemInfo then ic = select(10, GetItemInfo(id)) end
  return ic or 134400
end

-- Mes talents : rangs[arbre][rangée][colonne], rangs par nom, et points par arbre.
-- Plusieurs formes de l'API existent selon les clients (GetTalentInfo global, ou C_SpecializationInfo.GetTalentInfo
-- dans les clients récents) : on les essaie toutes et on garde, pour chaque talent, le rang le plus haut lu.
local function fromTable(t)
  if type(t) ~= "table" then return end
  return t.name, t.tier or t.row, t.column or t.col, t.rank or t.currentRank or t.spent, t.maxRank or t.maxRanks, t.icon or t.iconID or t.fileID
end
local function groupIndex()
  local g
  if C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup then pcall(function() g = C_SpecializationInfo.GetActiveSpecGroup(false, false) end) end
  if not g and GetActiveTalentGroup then pcall(function() g = GetActiveTalentGroup(false, false) end) end
  return g or 1
end
local function legacyRead(tab, i, grp)
  if not GetTalentInfo then return nil end
  local ok, r = pcall(function() return { GetTalentInfo(tab, i, false, false, grp) } end)
  if not ok or not r then return nil end
  if type(r[1]) == "table" then return { fromTable(r[1]) } end
  if type(r[1]) == "string" then return { r[1], r[3], r[4], r[5], r[6], r[2] } end   -- nom, icône, rangée, colonne, rang, max
  if type(r[1]) == "number" and type(r[2]) == "string" then return { r[2], r[4], r[5], r[6], r[7], r[3] } end
end
local function numTalents(tab)
  local n = 0
  if GetNumTalents then pcall(function() n = GetNumTalents(tab) or 0 end) end
  if n == 0 then n = 40 end   -- on essaie jusqu'au premier vide
  return n
end
local function spellName(id)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellName then local ok, n = pcall(C_Spell.GetSpellName, id); if ok and n then return n end end
  if GetSpellInfo then local ok, n = pcall(GetSpellInfo, id); if ok and n then return n end end
end
-- Méthode « traits » (clients récents) : configuration active, nœuds de l'arbre, rang et nom de chaque talent.
local broken = {}   -- méthodes qui ont renvoyé une erreur : on ne les rappelle plus pendant la session
local function traitsRead(push)
  if broken.traits or not (C_ClassTalents and C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo) then return 0 end
  local found = 0
  local ok, err = pcall(function()
    local cfg = C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
    if not cfg and C_ClassTalents.GetConfigIDsBySpecID and C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
      local spec = C_SpecializationInfo.GetSpecializationInfo(1)
      local ids = spec and C_ClassTalents.GetConfigIDsBySpecID(spec); cfg = ids and ids[1]
    end
    if not cfg then return end
    local info = C_Traits.GetConfigInfo(cfg)
    for _, tree in ipairs(info and info.treeIDs or {}) do
      for _, node in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
        local n = C_Traits.GetNodeInfo(cfg, node)
        if n and (n.isVisible ~= false) then
          local rank = n.currentRank or n.activeRank or n.ranksPurchased or 0
          local entry = (n.activeEntry and n.activeEntry.entryID) or (n.entryIDs and n.entryIDs[1])
          local name, icon, spell
          if entry and C_Traits.GetEntryInfo then
            local e = C_Traits.GetEntryInfo(cfg, entry)
            local d = e and e.definitionID and C_Traits.GetDefinitionInfo and C_Traits.GetDefinitionInfo(e.definitionID)
            spell = d and d.spellID
            name = d and (d.overrideName ~= "" and d.overrideName or nil) or (d and spellName(d.spellID))
            icon = d and ((d.overrideIcon and d.overrideIcon ~= 0 and d.overrideIcon) or (d.spellID and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(d.spellID)))
          end
          if name or spell or rank > 0 then push(name, nil, nil, nil, rank, icon, node, spell); found = found + 1 end
        end
      end
    end
  end)
  if not ok then broken.traits = tostring(err) end
  return found
end
-- Méthode C_SpecializationInfo.GetTalentInfo({ tier, column, ... }) : la requête exige la rangée et la colonne.
local function specRead(push, grp)
  if broken.spec or not (C_SpecializationInfo and C_SpecializationInfo.GetTalentInfo) then return 0 end
  local found = 0
  for tab = 1, 3 do
    for tier = 1, 11 do
      for col = 1, 4 do
        local ok, t = pcall(C_SpecializationInfo.GetTalentInfo, { tier = tier, column = col, specializationIndex = tab, tabIndex = tab, groupIndex = grp, isInspect = false })
        if not ok then broken.spec = tostring(t); return found end
        if type(t) == "table" and t.name then push(t.name, tab, tier, col, t.rank or t.currentRank or (t.selected and 1) or 0, t.icon or t.iconID or t.fileID); found = found + 1 end
      end
    end
  end
  return found
end
local function tabPoints(tab)
  local best
  if GetTalentTabInfo then
    local ok, r = pcall(function() return { GetTalentTabInfo(tab) } end)
    if ok and r then
      if type(r[1]) == "table" then best = tonumber(r[1].pointsSpent)
      elseif type(r[3]) == "number" then best = r[3]
      elseif type(r[5]) == "number" then best = r[5] end
    end
  end
  return best
end
-- Reconnaître un talent : par l'identifiant du nœud ou du sort (valable dans toutes les langues), sinon par son nom,
-- sans tenir compte des majuscules, des accents ni de la forme des apostrophes.
local ACC = { ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["ç"] = "c", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ö"] = "o",
  ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["œ"] = "oe", ["À"] = "a", ["Â"] = "a", ["Ç"] = "c", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o", ["Û"] = "u", ["Œ"] = "oe",
  ["’"] = "'", ["\194\160"] = " ", ["\226\128\175"] = " " }
local function fold(s) return (tostring(s):gsub("[\194-\244][\128-\191]*", ACC):lower()) end
local find   -- { cls, node, spell, name } : position de chaque talent de la classe
local function finder(cls)
  if find and find.cls == cls then return find end
  local T, E = CompagnonForeverTalents and CompagnonForeverTalents[cls], EN and EN.tal[cls]
  if not T then return { node = {}, spell = {}, name = {} } end
  find = { cls = cls, node = {}, spell = {}, name = {} }
  for i, x in ipairs(T.t) do
    if x[9] then find.spell[x[9]] = x end
    if x[10] then find.node[x[10]] = x end
    for _, n in ipairs({ x[6], E and E[i] and E[i][1] or x[6], x[11] }) do find.name[fold(n)] = x end
  end
  for n, p in pairs(D.talNames and D.talNames[cls] or {}) do local k = fold(n); find.name[k] = find.name[k] or p end
  return find
end
function CF.myTalents()
  local out, pts, byName = { {}, {}, {} }, { 0, 0, 0 }, { {}, {}, {} }
  local F, lost = finder(CF.classToken()), {}
  local seen, icons = {}, { {}, {}, {} }
  local function push(name, tab, tier, col, rank, icon, node, spell)
    rank = tonumber(rank) or 0
    local pos = (node and F.node[node]) or (spell and F.spell[spell]) or (name and F.name[fold(name)])
    if pos then tab, tier, col = pos[1], pos[2], pos[3] end
    tier, col = tonumber(tier), tonumber(col)
    if not tab or not out[tab] then
      if rank > 0 then pts.lost = (pts.lost or 0) + rank; lost[#lost + 1] = tostring(name) .. " (" .. tostring(node) .. ", " .. tostring(spell) .. ") = " .. rank end
      return
    end
    if icon and icon ~= 0 and icon ~= "" and tier and col then icons[tab][tier * 10 + col] = icon end
    local key = tab .. ":" .. (tier or name) .. ":" .. (col or "")
    local prev = seen[key] or 0
    if rank <= prev then return end
    seen[key] = rank
    if tier and col then out[tab][tier] = out[tab][tier] or {}; out[tab][tier][col] = rank end
    if name then byName[tab][name] = rank end
    pts[tab] = pts[tab] + rank - prev
  end
  local grp = groupIndex()
  -- 1) anciennes fonctions (GetTalentInfo, GetNumTalents)
  if GetTalentInfo and not broken.legacy then
    for tab = 1, 3 do
      for i = 1, numTalents(tab) do
        local x = legacyRead(tab, i, grp)
        if not x or (not x[1] and not x[2]) then break end
        push(x[1], tab, x[2], x[3], x[4], x[6])
      end
    end
  end
  -- 2) clients récents : arbre de traits, puis C_SpecializationInfo par rangée et colonne
  if pts[1] + pts[2] + pts[3] == 0 then traitsRead(push) end
  if pts[1] + pts[2] + pts[3] == 0 then specRead(push, grp) end
  for tab = 1, 3 do
    local tp = tabPoints(tab)
    if tp and tp > pts[tab] then pts[tab] = tp; pts.fromTabs = true end
  end
  CF.talentLost = lost   -- points que l'addon ne sait pas placer, montrés par /cf talents
  return out, pts, byName, icons
end
-- même lecture, gardée le temps d'une image : un seul affichage la demande des dizaines de fois
local kept = {}
function CF.talentsNow()
  local t = GetTime(); if kept.at ~= t or kept.cls ~= CF.classToken() then kept = { at = t, cls = CF.classToken(), CF.myTalents() } end
  return kept[1], kept[2]
end
-- points de talent pas encore dépensés (nil si le jeu ne le dit pas)
function CF.freeTalents()
  local n
  pcall(function() if UnitCharacterPoints then n = UnitCharacterPoints("player") end end)
  if not n then pcall(function() if GetUnspentTalentPoints then n = GetUnspentTalentPoints() end end) end
  return type(n) == "number" and n or nil
end
CF.talentBroken = broken
-- /cf talents : tout ce que le client renvoie, dans une fenêtre où l'on peut copier le texte
function CF.talentDebug()
  local L = {}
  local P = function(...) local t = { ... }; for k = 1, select("#", ...) do t[k] = tostring(t[k]) end; L[#L + 1] = table.concat(t, " | ") end
  local function dump(v, d) d = d or 0; if type(v) ~= "table" or d > 1 then return tostring(v) end; local o = {}; for k, x in pairs(v) do o[#o + 1] = tostring(k) .. "=" .. dump(x, d + 1) end; return "{" .. table.concat(o, ", ") .. "}" end
  local ok = function(f, ...) local r = { pcall(f, ...) }; if not r[1] then return Tr"erreur: " .. tostring(r[2]) end; table.remove(r, 1); for k = 1, #r do r[k] = dump(r[k]) end; return table.concat(r, ", ") end
  P("version client", GetBuildInfo and ok(GetBuildInfo))
  P("NumTabs", GetNumTalentTabs and ok(GetNumTalentTabs), Tr"Points libres", UnitCharacterPoints and ok(UnitCharacterPoints, "player"), "niveau", UnitLevel and UnitLevel("player"))
  P(Tr"Groupe actif", GetActiveTalentGroup and ok(GetActiveTalentGroup), C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup and ok(C_SpecializationInfo.GetActiveSpecGroup) or "-")
  for tab = 1, 3 do P("TabInfo(" .. tab .. ")", GetTalentTabInfo and ok(GetTalentTabInfo, tab) or "absent", C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo and ok(C_SpecializationInfo.GetSpecializationInfo, tab) or "-") end
  P("NumTalents(1)", GetNumTalents and ok(GetNumTalents, 1) or "absent")
  for i = 1, 2 do P("TalentInfo(1," .. i .. ")", GetTalentInfo and ok(GetTalentInfo, 1, i) or "absent") end
  if C_SpecializationInfo and C_SpecializationInfo.GetTalentInfo then
    for _, q in ipairs({ { 1, 1, 1 }, { 1, 1, 2 }, { 2, 1, 1 }, { 3, 1, 1 } }) do
      P(Tr"C_Spec.GetTalentInfo(arbre " .. q[1] .. Tr", rangée " .. q[2] .. Tr", col " .. q[3] .. ")", ok(C_SpecializationInfo.GetTalentInfo, { tier = q[2], column = q[3], specializationIndex = q[1], tabIndex = q[1], groupIndex = 1, isInspect = false }))
    end
  end
  if C_ClassTalents and C_ClassTalents.GetActiveConfigID then
    local cfgOk, cfg = pcall(C_ClassTalents.GetActiveConfigID)
    P(Tr"Config active", cfgOk and tostring(cfg) or (Tr"erreur: " .. tostring(cfg)), "C_Traits", tostring(C_Traits ~= nil))
    if cfgOk and cfg and C_Traits and C_Traits.GetConfigInfo then
      local info = select(2, pcall(C_Traits.GetConfigInfo, cfg))
      P("ConfigInfo", dump(info))
      local tree = type(info) == "table" and info.treeIDs and info.treeIDs[1]
      if tree and C_Traits.GetTreeNodes then
        local nodes = select(2, pcall(C_Traits.GetTreeNodes, tree))
        P(Tr"Nœuds de l'arbre " .. tree, type(nodes) == "table" and #nodes or tostring(nodes))
        for k = 1, math.min(3, type(nodes) == "table" and #nodes or 0) do P(Tr"Nœud " .. nodes[k], ok(C_Traits.GetNodeInfo, cfg, nodes[k])) end
      end
    end
  end
  local fns = {}
  for _, ns in ipairs({ "C_Traits", "C_Talent", "C_TalentInfo" }) do
    local t = _G[ns]; if type(t) == "table" then local n = {}; for k in pairs(t) do n[#n + 1] = k end; table.sort(n); fns[#fns + 1] = ns .. ": " .. table.concat(n, " ") end
  end
  P("APIs", #fns > 0 and table.concat(fns, " ; ") or Tr"aucune")
  local _, pts = CF.myTalents()
  P(Tr"lu par l'addon", (pts[1] or 0) .. " / " .. (pts[2] or 0) .. " / " .. (pts[3] or 0), Tr"méthodes en échec", dump(CF.talentBroken))
  if #(CF.talentLost or {}) > 0 then P(Tr"talents non reconnus", table.concat(CF.talentLost, " ; ")) end
  local txt = table.concat(L, "\n")
  for _, l in ipairs(L) do print("|cffe8c26aCF|r " .. l) end
  if CF.showText then CF.showText(Tr"Diagnostic des talents", Tr"Ctrl+A puis Ctrl+C pour copier, et envoyez le texte à Doomkann.", txt) end
end

-- Enchantement conseillé : { effet, nom français, fiche Wowhead }.
function CF.enchant(spec, slot, twoHand)
  local e = D.specs[spec] and D.specs[spec].ench and D.specs[spec].ench[slot == "ring1" and "ring" or slot]
  if not e then return nil end
  if e.two then return twoHand and e.two or e.one end
  return e
end

-------------------------------------------------------------------------------
-- Objets possédés (équipés, sacs, banque vue récemment) et coches manuelles
-------------------------------------------------------------------------------
local owned = {}
local function bagItem(bag, slot)
  if C_Container and C_Container.GetContainerItemID then return C_Container.GetContainerItemID(bag, slot) end
  if GetContainerItemID then return GetContainerItemID(bag, slot) end
end
local function bagSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) end
  if GetContainerNumSlots then return GetContainerNumSlots(bag) end
  return 0
end
-- même pièce sous un autre identifiant (version alliance ou horde, objet amélioré à l'étape suivante) :
-- elle compte si elle porte le même nom et si son niveau d'objet est au moins égal
local named, STATES = {}, { "equip", "bag", "bank" }
local function info(id) if not CF.GetItemInfo then return end; local n, _, _, lvl = CF.GetItemInfo(id); return n, lvl end
local function sameItem(id)
  local n, lvl = info(id); if not n or not lvl then return end
  if not named.done then
    named.done = true
    for o, st in pairs(owned) do
      local on, ol = info(o)
      if not on then named.done = nil; named.miss = true elseif ol then local x = named[on]; if not x then x = {}; named[on] = x end; x[st] = math.max(x[st] or 0, ol) end
    end
  end
  for _, st in ipairs(STATES) do if named[n] and (named[n][st] or 0) >= lvl then return st end end
end
-- renvoie vrai si quelque chose a changé depuis la dernière lecture : une pièce (ou son enchantement) portée, un objet de plus ou de
-- moins dans les sacs ou la banque. Le nombre d'exemplaires ne compte pas : boire une potion ne change rien ici.
local before, gear = {}, {}
function CF.scan()
  local diff = false
  owned, before = before, owned; wipe(owned)
  for inv = 1, 19 do
    local id = GetInventoryItemID("player", inv); if id then owned[id] = "equip" end
    local l = id and GetInventoryItemLink and GetInventoryItemLink("player", inv) or id or false
    if gear[inv] ~= l then gear[inv] = l; diff = true end
  end
  for bag = 0, 4 do for s = 1, bagSlots(bag) do local id = bagItem(bag, s); if id and not owned[id] then owned[id] = "bag" end end end
  if char and char.bank then for id in pairs(char.bank) do if not owned[id] then owned[id] = "bank" end end end
  if not diff then
    for id, st in pairs(owned) do if before[id] ~= st then diff = true; break end end
    if not diff then for id in pairs(before) do if not owned[id] then diff = true; break end end end
  end
  if diff or named.miss then wipe(named); diff = true end   -- noms pas encore tous connus du jeu : à relire
  return diff
end
function CF.scanBank()
  if not char then return end
  char.bank = {}
  for _, bag in ipairs({ -1, 5, 6, 7, 8, 9, 10, 11 }) do
    for s = 1, bagSlots(bag) do local id = bagItem(bag, s); if id then char.bank[id] = true end end
  end
  CF.scan()
end
-- état d'une pièce pour moi : "equip", "bag", "bank", "manual" ou nil
function CF.ownState(id)
  if not id then return nil end
  if owned[id] then return owned[id] end
  local same = sameItem(id); if same then return same end
  if char and char.manual and char.manual[id] then return "manual" end
end
function CF.toggleManual(id)
  char.manual = char.manual or {}
  char.manual[id] = not char.manual[id] or nil
  CF.changed()
end

-------------------------------------------------------------------------------
-- Ma liste
-------------------------------------------------------------------------------
-- Choix faits à la main sur une liste (comme sur le site) : { emplacement = id }, par spé, palier et liste.
local function pickKey() return (CF.spec() or "") .. "|" .. CF.tier() .. "|" .. CF.list() end
function CF.picks(create)
  if not char then return {} end
  char.picks = char.picks or {}
  local k = pickKey()
  if create and not char.picks[k] then char.picks[k] = {} end
  return char.picks[k] or {}
end
function CF.listSelection() return CF.selection(CF.spec(), CF.list(), CF.faction(), CF.tier()) end
function CF.mySelection()
  local base, p = CF.listSelection(), CF.picks()
  if not next(p) then return base end
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(p) do out[k] = v end
  if out.weapon and CF.isTwoHand(out.weapon) and not p.offhand then out.offhand = nil end
  if p.weapon and not CF.isTwoHand(p.weapon) and not out.offhand then out.offhand = base.offhand end
  -- deux bagues ou deux bijoux identiques : celui qui n'est pas choisi à la main reprend l'autre pièce de la liste
  for _, k in ipairs({ "ring", "trinket" }) do
    local a, b = k .. 1, k .. 2
    if out[a] and out[a] == out[b] then
      local free, other = p[b] and a or b, out[a]
      out[free] = base[a] ~= other and base[a] or base[b] ~= other and base[b] or nil
    end
  end
  return out
end
function CF.pick(slot, id)
  local p = CF.picks(true)
  local base = CF.listSelection()
  p[slot] = (id ~= base[slot]) and id or nil
  if not next(p) then char.picks[pickKey()] = nil end
  CF.changed()
end
function CF.clearPicks() if char and char.picks then char.picks[pickKey()] = nil end; CF.changed() end
function CF.myProgress()
  local sel, n, have = CF.mySelection(), 0, 0
  for _, slot in ipairs(CF.SLOT_ORDER) do local id = sel[slot]; if id then n = n + 1; if CF.ownState(id) then have = have + 1 end end end
  return have, n
end

-------------------------------------------------------------------------------
-- Synchronisation de guilde
-- Message : H|proto|spé|liste|palier|id1.id2...(un par emplacement, 0 si vide)|masque des pièces obtenues (hexadécimal)
-------------------------------------------------------------------------------
local function guildKey() local g = GetGuildInfo("player"); return g or "_sans_guilde" end
function CF.roster()
  db.roster = db.roster or {}
  local k = guildKey(); db.roster[k] = db.roster[k] or {}
  return db.roster[k]
end

-- la guilde voit toujours ma spé 1, même quand je consulte la liste d'une autre spé
local function encodeNow()
  local sel, ids, mask = CF.mySelection(), {}, 0
  for i, slot in ipairs(CF.SLOT_ORDER) do
    local id = sel[slot]; ids[i] = id or 0
    if id and CF.ownState(id) then mask = mask + 2 ^ (i - 1) end
  end
  -- champ 8 (ajouté en 0.7, ignoré par les versions plus anciennes) : préparation au raid
  local prep = CF.prepInfo and CF.prepInfo() or ""
  return table.concat({ "H", CF.PROTO, CF.spec() or "", CF.list(), CF.tier(), table.concat(ids, "."), string.format("%x", mask), prep, char.s2 or "", CF.guild and CF.guild.myRank() or "" }, "|")
end
local function encode()
  local main = CF.mainSpec()
  if main == char.spec then return encodeNow() end
  local spec, list = char.spec, char.list
  local ls, keep = CF.listsFor(main, CF.tier()), char.lists and char.lists[main .. "|" .. CF.tier()]
  char.spec, char.list = main, (keep and tContains(ls, keep)) and keep or ls[1] or "k"
  local ok, msg = pcall(encodeNow)
  char.spec, char.list = spec, list
  if not ok then error(msg, 0) end
  return msg
end

-------------------------------------------------------------------------------
-- Envoi. Le jeu accepte 10 messages d'affilée par addon, puis 1 par seconde ; au-delà il les refuse (code 3) sans les garder.
-- Tout passe donc par une file : les raids et leur gestion d'abord, un refus est renvoyé plus tard, un message déjà en attente
-- n'est pas mis deux fois.
-------------------------------------------------------------------------------
local FIRST = { F = true, Q = true, R = true, S = true, D = true, E = true, X = true, K = true, A = true, N = true, P = true, I = true, C = true, M = true, B = true, J = true }
local hi, lo, waiting, running = {}, {}, {}, false
local tokens, lastT = 8, 0
CF.net = { ok = 0, late = 0, codes = {}, log = {} }   -- pour /cf diag
function CF.netLog(t) local l = CF.net.log; l[#l + 1] = date("%H:%M:%S") .. " " .. t; while #l > 40 do table.remove(l, 1) end end
local function raw(msg, chan)
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then return select(-1, 0, C_ChatInfo.SendAddonMessage(CF.PREFIX, msg, chan)) end
  if SendAddonMessage then return select(-1, 0, SendAddonMessage(CF.PREFIX, msg, chan)) end
end
local function pump(tick)
  local t = GetTime()
  tokens = math.min(8, tokens + math.max(0, t - lastT)); lastT = t
  if tick then tokens = math.max(tokens, 1) end
  while tokens >= 1 and (#hi > 0 or #lo > 0) do
    local q = #hi > 0 and hi or lo
    local m = q[1]
    local sent, r = pcall(raw, m[1], m[2])
    if not sent then CF.netLog(Tr"message impossible à envoyer : " .. tostring(r)); r = nil end   -- abandonné, sinon il bloquerait tous les suivants
    tokens = tokens - 1
    if r == 3 or r == 8 or r == 9 or r == 10 or r == 11 or r == false then
      -- refusé pour l'instant : il reste en tête de file (abandonné après 20 essais ; pendant un combat de boss, code 11, on attend la fin)
      CF.net.late = CF.net.late + 1; tokens = 0; if r ~= 11 then m[3] = (m[3] or 0) + 1 end; m[3] = m[3] or 0
      if m[3] > 20 then table.remove(q, 1); waiting[m[2] .. m[1]] = nil end
      break
    end
    table.remove(q, 1); waiting[m[2] .. m[1]] = nil
    if type(r) == "number" and r ~= 0 then CF.net.codes[r] = (CF.net.codes[r] or 0) + 1 else CF.net.ok = CF.net.ok + 1 end
  end
  if #hi > 0 or #lo > 0 then running = true; C_Timer.After(1.1, function() pump(true) end) else running = false end
end
local function send(msg, chan)
  local k = chan .. msg; if waiting[k] then return end
  local tag = string.match(msg, "^(%u)|") or string.match(msg, "^(%u)$")
  local q = FIRST[tag] and hi or lo
  -- une nouvelle version de ma liste remplace celle qui attendait
  if tag == "H" then for i = #lo, 1, -1 do if lo[i][2] == chan and string.sub(lo[i][1], 1, 2) == "H|" then waiting[chan .. lo[i][1]] = nil; table.remove(lo, i) end end end
  waiting[k] = true; q[#q + 1] = { msg, chan }
  if not running then running = true; C_Timer.After(0.05, function() pump(false) end) end
end
CF.send = send
CF.playerKey = playerKey
CF.guildKey = guildKey

local lastSent, pending, lastMsg = 0, false, nil
function CF.broadcast(force)
  if not char or not CF.spec() then return end
  local t = GetTime()
  if not force and t - lastSent < 8 then
    if not pending then pending = true; C_Timer.After(8 - (t - lastSent), function() pending = false; CF.broadcast() end) end
    return
  end
  local msg = encode()
  -- rien de neuf depuis le dernier envoi : inutile de le répéter (une demande d'un membre, elle, a toujours sa réponse)
  local key = guildKey() .. msg
  if not force and key == lastMsg and t - lastSent < 600 then return end
  lastSent, lastMsg = t, key
  for _, c in ipairs(CF.guild and CF.guild.chansFor(true) or { "GUILD" }) do send(msg, c) end
  -- ma propre ligne, pour la vue Guilde
  CF.store(playerKey(), msg, true)
end

function CF.request()
  if IsInGuild() then send("Q|" .. CF.PROTO, "GUILD") end
  if IsInRaid() then send("Q|" .. CF.PROTO, "RAID") end
end

function CF.store(who, msg, self)
  local tag, proto, spec, list, tier, ids, mask, prep, s2 = strsplit("|", msg)
  if tag ~= "H" or not D.specs[spec] then return end
  local e = { spec = spec, list = list, tier = tier, ids = {}, own = {}, t = now(), self = self or nil, s2 = s2 and D.specs[s2] and D.specs[s2].c == D.specs[spec].c and s2 or nil }
  -- préparation : enchantements manquants . toucher x10 . cap . version de l'addon
  if prep and prep ~= "" then
    local en, hit, cap, ver = strsplit(".", prep)
    e.prep = { ench = tonumber(en), hit = tonumber(hit) and tonumber(hit) / 10, cap = tonumber(cap), ver = ver and ver:gsub("_", ".") }
  end
  local m = tonumber(mask or "0", 16) or 0
  local i = 0
  for id in string.gmatch(ids or "", "[^%.]+") do
    i = i + 1; local slot = CF.SLOT_ORDER[i]; local n = tonumber(id)
    if slot and n and n > 0 then e.ids[slot] = n; e.own[slot] = math.floor(m / 2 ^ (i - 1)) % 2 == 1 end
  end
  CF.roster()[who] = e
  if CF.onRoster then CF.onRoster() end
end

-------------------------------------------------------------------------------
-- Nouvelle version : un addon n'a pas accès à Internet. Chaque membre envoie son numéro de version avec sa liste ;
-- si quelqu'un de la guilde en a une plus récente, on prévient (une fois par version et par session, et à chaque connexion).
-------------------------------------------------------------------------------
CF.CURSE = "https://www.curseforge.com/wow/addons/compagnon-forever"
local function newer(a, b)
  local x, y = {}, {}
  for n in string.gmatch(a or "", "%d+") do x[#x + 1] = tonumber(n) end
  for n in string.gmatch(b or "", "%d+") do y[#y + 1] = tonumber(n) end
  for i = 1, 3 do local p, q = x[i] or 0, y[i] or 0; if p ~= q then return p > q end end
  return false
end
CF.newer = newer
-- version plus récente que la mienne vue dans la guilde, ou nil
function CF.update() return db and db.latest and newer(db.latest, CF.VERSION) and db.latest or nil end
local told
local function tellUpdate()
  local v = CF.update(); if not v or told == v then return end
  told = v
  print(Tr"|cffe8c26aCompagnon Forever|r : la version " .. v .. Tr" est disponible (vous avez la " .. CF.VERSION .. Tr"). Mettez à jour avec l'application CurseForge, puis relancez le jeu.")
  if CF.refresh then CF.refresh() end
end
CF.tellUpdate = tellUpdate
function CF.seenVersion(v)
  if type(v) ~= "string" or not string.match(v, "^%d%d?%.%d%d?%d?%.?%d*$") or #v > 9 then return end
  if newer(v, CF.VERSION) and (not db.latest or newer(v, db.latest)) then db.latest = v; tellUpdate() end
end

-------------------------------------------------------------------------------
-- Veille des membres. Une demande unique à la connexion pouvait se perdre, et la liste restait vide ou incomplète.
-- Toutes les 15 s, on compare les membres connectés (liste de guilde du jeu) à ceux dont on a reçu la ligne H :
--   R|1|nom;nom   « renvoyez votre ligne » : seuls les joueurs nommés répondent (0.27 et plus)
--   Q|1           même demande à tout le monde, comprise par toutes les versions : à la connexion, puis une fois s'il manque quelqu'un
-- Un joueur est redemandé 6 fois au plus (45 s, 90 s, 3 min, 6 min…) : ensuite, c'est qu'il n'a pas l'addon.
-- Chacun renvoie aussi sa ligne toutes les 10 min.
-------------------------------------------------------------------------------
local heard, lastKey, tries, askAt, sayAt, rosterAt = {}, nil, 0, 0, 0, 0
local want = {}   -- nom -> { n = demandes faites, at = prochaine }
CF.net.rx, CF.net.asked = {}, 0
function CF.hasHeard(name) return heard[short(name)] or false end
function CF.heardCount() local n = 0; for _ in pairs(heard) do n = n + 1 end return n end
function CF.watch()
  if not char then return end
  local t, k = GetTime(), guildKey()
  if k ~= lastKey then
    if lastKey == "_sans_guilde" and db.roster then db.roster[lastKey] = nil end
    if lastKey then CF.netLog(Tr"guilde : " .. k) end
    lastKey, heard, want, tries, askAt = k, {}, {}, 0, 0
    if IsInGuild() then sayAt = 0 end
  end
  if not IsInGuild() then return end
  if CF.guild and t >= rosterAt then rosterAt = t + 45; CF.guild.refreshRoster() end
  if t >= sayAt then sayAt = t + 600 + math.random() * 60; CF.broadcast(true) end
  -- personne n'a encore répondu
  if next(heard) == nil and t >= askAt then
    tries = tries + 1; askAt = t + math.min(300, 10 * 2 ^ tries)
    CF.net.asked = CF.net.asked + 1; CF.request(); return
  end
  -- connectés dont il manque la ligne
  local names, again, me = {}, false, CF.me()
  for who, m in pairs(CF.guild and CF.guild.members or {}) do
    if not m.online then want[who] = nil; heard[who] = nil   -- déconnecté : on repartira de zéro à son retour
    elseif who ~= me and not heard[who] then
      local w = want[who]; if not w then w = { n = 0, at = t + 30 }; want[who] = w end
      if w.n < 6 and t >= w.at and #names < 8 then
        w.n = w.n + 1; w.at = t + 45 * 2 ^ (w.n - 1); names[#names + 1] = who
        if w.n == 2 then again = true end
      end
    end
  end
  if #names > 0 then
    CF.net.asked = CF.net.asked + 1
    if again then CF.request() else send("R|" .. CF.PROTO .. "|" .. table.concat(names, ";"), "GUILD") end
  end
end
local function watchLoop() C_Timer.After(15, function() pcall(CF.watch); watchLoop() end) end

local answered = -99
local function readAddonMsg(prefix, msg, chan, sender)
  if prefix ~= CF.PREFIX then return end
  CF.learnName(sender); sender = short(sender)
  if sender == playerKey() then return end   -- mes propres messages me reviennent par la guilde
  local tag = strsplit("|", msg)
  CF.net.rx[tag] = (CF.net.rx[tag] or 0) + 1
  if chan == "GUILD" and tag == "H" then heard[sender] = true end
  if tag == "Q" then
    -- une réponse par demi-minute au plus ; une demande qui tombe entre deux est servie à la fin du délai, pas oubliée
    if not CF.answering then
      CF.answering = true
      local wait = math.max(0, 30 - (GetTime() - answered)) + 1 + math.random() * 4
      C_Timer.After(wait, function() CF.answering = nil; answered = GetTime(); if CF.onQuery then CF.onQuery() end; CF.broadcast(true) end)
    end
  elseif tag == "R" and not string.match(msg, "^R|%d+|[^|]*|") then   -- avec un champ de plus, c'est une réserve (Guild.lua)
    local list = select(3, strsplit("|", msg)); local mine
    for n in string.gmatch(list or "", "[^;]+") do if short(n) == playerKey() then mine = true end end
    if mine and not CF.answering and GetTime() - answered > 20 then
      CF.answering = true
      C_Timer.After(0.5 + math.random() * 3, function() CF.answering = nil; answered = GetTime(); if CF.onQuery then CF.onQuery() end; CF.broadcast(true) end)
    end
  elseif tag == "H" then
    CF.store(sender, msg)
    local e = CF.roster()[sender]
    if chan == "GUILD" and CF.guild then CF.guild.claim(sender, tonumber((select(10, strsplit("|", msg))))) end
    if chan == "GUILD" and e and e.prep then CF.seenVersion(e.prep.ver) end
  elseif CF.onGuildMsg then CF.onGuildMsg(tag, msg, chan, sender)
  end
end

-- une erreur de lecture est notée dans /cf diag au lieu de passer inaperçue
local function onAddonMsg(...)
  local ok, err = pcall(readAddonMsg, ...)
  if not ok then CF.net.errs = (CF.net.errs or 0) + 1; CF.netLog(Tr"ERREUR de lecture : " .. tostring(err)) end
end

-- Qui a besoin de cet objet ? { {nom, entrée, possédé}, ... }, les manquants d'abord.
function CF.needers(itemId)
  local out = {}
  for who, e in pairs(CF.roster()) do
    for slot, id in pairs(e.ids) do
      if id == itemId then out[#out + 1] = { name = who, e = e, has = e.own[slot] }; break end
    end
  end
  table.sort(out, function(a, b) if a.has ~= b.has then return not a.has end return a.name < b.name end)
  return out
end

function CF.inGroup(name)
  local n = short(name)
  if n == CF.me() then return true end
  if IsInRaid() then for i = 1, GetNumGroupMembers() do if CF.raidName(i) == n then return true end end
  elseif IsInGroup() then for i = 1, GetNumSubgroupMembers() do if CF.unitName("party" .. i) == n then return true end end end
  return false
end

function CF.classColor(spec)
  local c = D.specs[spec] and D.specs[spec].c
  local col = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
  return col and col.colorStr and ("|c" .. col.colorStr) or "|cffffffff"
end
function CF.specShort(spec) local s = D.specs[spec]; return s and s.n or spec end
-- Liste phase 1 qui guide les Smart SR, pour ma spé 1 : celle affichée dans « Ma liste BiS », sinon la dernière choisie en phase 1, sinon
-- l'équivalent phase 1 de ma liste pré-raid. Renvoie { pièce = emplacement } (changements faits à la main compris) et la lettre de la liste.
local TO_RAID = { m = "m", c = "C", k = "K", x = "y", t = "y", b = "p", r = "p" }
function CF.raidWish()
  local spec = CF.mainSpec(); local ls, L = CF.listsFor(spec, "raid"), char and char.lists or {}
  local here = char and char.spec == spec
  local p = here and CF.tier() == "raid" and char.list or L[(spec or "") .. "|raid"] or TO_RAID[here and char.list or L[(spec or "") .. "|pre"] or "m"]
  if not p or not tContains(ls, p) then p = ls[1] end
  local out = {}; if not p then return out end
  local sel = {}; for k, v in pairs(CF.selection(spec, p, CF.faction(), "raid")) do sel[k] = v end
  for k, v in pairs(char.picks and char.picks[spec .. "|raid|" .. p] or {}) do sel[k] = v end
  for slot, id in pairs(sel) do out[id] = slot end
  return out, p
end
function CF.listName(p, withSub) local L = D.lists[p]; if not L then return p end; return withSub and (L.n .. " · " .. L.s) or L.n end

-------------------------------------------------------------------------------
-- Infobulles : BiS pour moi et pour la guilde
-------------------------------------------------------------------------------
local function itemIdFromLink(link) return link and tonumber(string.match(link, "item:(%d+)")) end

local function addLines(tt, id)
  if not id or not db or db.tooltip == false then return end
  local mine = CF.mySelection(); local inMine
  for _, x in pairs(mine) do if x == id then inMine = true end end
  local needs = CF.needers(id)
  if not inMine and #needs == 0 then return end
  tt:AddLine(" ")
  tt:AddLine("|cffe3c27dCompagnon Forever|r")
  if inMine then
    local st = CF.ownState(id)
    tt:AddLine(Tr"BiS pour vous : " .. CF.specShort(CF.spec()) .. " (" .. CF.listName(CF.list()) .. ")" .. (st and Tr" |cff1eff00|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t obtenue|r" or Tr" |cffff8040à obtenir|r"), 1, 1, 1, true)
  end
  local shown, parts = 0, {}
  for _, n in ipairs(needs) do
    if not n.e.self then
      shown = shown + 1
      if shown <= 8 then
        parts[#parts + 1] = CF.classColor(n.e.spec) .. short(n.name) .. "|r" .. (n.has and " |cff1eff00|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t|r" or "") .. (CF.inGroup(n.name) and "" or Tr" |cff808080(absent)|r")
      end
    end
  end
  if shown > 0 then
    tt:AddLine(Tr"BiS dans la guilde : " .. table.concat(parts, ", ") .. (shown > 8 and (" +" .. (shown - 8)) or ""), 1, 1, 1, true)
  end
  tt:Show()
end

local function hookTooltips()
  if TooltipDataProcessor and Enum and Enum.TooltipDataType and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
      local id = data and data.id; if issecretvalue and issecretvalue(id) then return end
      if not id and tt.GetItem then local _, link = tt:GetItem(); id = itemIdFromLink(link) end
      addLines(tt, id)
    end)
  else
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
      tt:HookScript("OnTooltipSetItem", function(self) local _, link = self:GetItem(); addLines(self, itemIdFromLink(link)) end)
    end
  end
end

-------------------------------------------------------------------------------
-- Butin de raid : liste des pièces qui tombent et des joueurs à qui elles sont BiS
-------------------------------------------------------------------------------
-- voir Loot.lua

-------------------------------------------------------------------------------
-- Changements et événements
-------------------------------------------------------------------------------
function CF.changed()
  CF.scan()
  if CF.refresh then CF.refresh() end
  CF.broadcast()
end

-- événements du jeu : changer d'ensemble en déclenche un par pièce, un butin un par sac ; on ne redessine qu'une fois,
-- et seulement si une pièce a bougé
local soon
local function noticed()
  if not CF.scan() or soon then return end
  soon = true; C_Timer.After(0.15, function() soon = nil; if CF.refresh then CF.refresh() end; CF.broadcast() end)
end

function CF.setSpec(spec) char.guess = nil; char.spec = spec; local ls = CF.listsFor(spec, CF.tier()); if not tContains(ls, char.list) then char.list = ls[1] or "k" end; CF.changed() end
function CF.setTier(t) char.tier = t; local ls = CF.listsFor(CF.spec(), t); char.list = ls[1] or (t == "raid" and "K" or "k"); CF.changed() end
function CF.setList(p) char.list = p; char.lists = char.lists or {}; char.lists[char.spec .. "|" .. CF.tier()] = p; CF.changed() end

-- Spé proposée à la première connexion : les talents ne sont pas toujours déjà lus, ou pas encore pris. On la revoit tant que le joueur
-- n'a rien choisi lui-même.
function CF.reguess()
  if not char or not char.guess or char.s1 then return end
  local ok, _, P = pcall(CF.myTalents); if not ok or not P or P[1] + P[2] + P[3] == 0 then return end
  local sp = CF.guessSpec(); if sp and sp ~= char.spec then CF.setSpec(sp); char.guess = true end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4)
  if ev == "ADDON_LOADED" and a1 == ADDON then
    CompagnonForeverDB = CompagnonForeverDB or {}
    db = CompagnonForeverDB; db.chars = db.chars or {}
    CF.db = db; CF.setLanguage(db.lang)
  elseif ev == "PLAYER_LOGIN" then
    CF.learnName(CF.me())
    local k = playerKey()
    -- avant la 0.14, le personnage était rangé sous « Prénom-Royaume »
    local old = (UnitName("player")) .. "-" .. (GetRealmName() or "")
    if not db.chars[k] and db.chars[old] then db.chars[k] = db.chars[old]; db.chars[old] = nil end
    db.chars[k] = db.chars[k] or {}; char = db.chars[k]; CF.char = char
    if not char.spec or not D.specs[char.spec] or D.specs[char.spec].c ~= CF.classToken() then char.spec = CF.guessSpec(); char.guess = true end
    for _, k2 in ipairs({ "s1", "s2" }) do if char[k2] and (not D.specs[char[k2]] or D.specs[char[k2]].c ~= CF.classToken()) then char[k2] = nil end end
    char.tier = char.tier or "pre"
    -- version 0.6 : la liste calculée pour le personnage (poids des stats, cap de toucher, pièces portées) devient la liste par défaut
    if (char.v or 0) < 6 then char.v = 6; char.list = "m" end
    if not tContains(CF.listsFor(char.spec, char.tier), char.list or "") then char.list = CF.listsFor(char.spec, char.tier)[1] or "k" end
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(CF.PREFIX) elseif RegisterAddonMessagePrefix then RegisterAddonMessagePrefix(CF.PREFIX) end
    hookTooltips()
    for _, e in ipairs({ "CHAT_MSG_ADDON", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "CHARACTER_POINTS_CHANGED", "LOOT_OPENED", "START_LOOT_ROLL", "GROUP_JOINED", "PLAYER_GUILD_UPDATE" }) do f:RegisterEvent(e) end
    for _, e in ipairs({ "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE" }) do pcall(f.RegisterEvent, f, e) end   -- absents de certains clients
    CF.scan()
    C_Timer.After(10, function() CF.watch(); if not IsInGuild() then CF.broadcast(true); CF.request() end; CF.tellUpdate(); watchLoop() end)
    if CF.onLogin then CF.onLogin() end
  elseif ev == "CHAT_MSG_ADDON" then onAddonMsg(a1, a2, a3, a4)
  elseif ev == "PLAYER_ENTERING_WORLD" then C_Timer.After(4, function() CF.reguess(); CF.changed() end)   -- juste après la connexion, le jeu ne connaît pas toujours l'équipement
  elseif ev == "PLAYER_EQUIPMENT_CHANGED" or ev == "BAG_UPDATE_DELAYED" then if CF.atBank and ev == "BAG_UPDATE_DELAYED" then CF.scanBank(); CF.changed() else noticed() end
  elseif ev == "BANKFRAME_OPENED" then CF.atBank = true; CF.scanBank(); CF.changed(); C_Timer.After(0.6, function() if CF.atBank then CF.scanBank(); CF.changed() end end)
  elseif ev == "BANKFRAME_CLOSED" then CF.atBank = nil
  elseif ev == "PLAYERBANKSLOTS_CHANGED" then if CF.atBank then CF.scanBank(); CF.changed() end
  elseif ev == "TRAIT_CONFIG_UPDATED" or ev == "PLAYER_TALENT_UPDATE" then CF.reguess(); if CF.refresh then CF.refresh() end
  elseif ev == "CHARACTER_POINTS_CHANGED" then if CF.refresh then CF.refresh() end
  elseif ev == "LOOT_OPENED" then CF.loot.opened()
  elseif ev == "START_LOOT_ROLL" then CF.loot.roll(a1)
  elseif ev == "GROUP_JOINED" then C_Timer.After(3, function() CF.broadcast(true); if CF.smart then CF.smart.onJoin() end end)
  elseif ev == "PLAYER_GUILD_UPDATE" then CF.broadcast(); if lastKey then CF.watch() end
  end
end)

-- Adresse d'une page du site
function CF.url(kind, v)
  if kind == "spec" then return D.site .. "#" .. (D.specs[v] and D.specs[v].h or "") end
  if kind == "guide" then return D.site .. "#" .. (D.specs[v] and D.specs[v].h or "") .. "-guide" end
  if kind == "strat" then return D.site .. "#strategies" .. (v and ("-" .. v) or "") end
  return D.site
end

-- /cf verif : contrôle des listes avec les données du jeu lui-même (chaque pièce existe-t-elle, va-t-elle à cet emplacement ?)
local EQUIP = { head = "HEAD", neck = "NECK", shoulder = "SHOULDER", back = "CLOAK", chest = "CHEST ROBE", wrist = "WRIST", hands = "HAND", waist = "WAIST", legs = "LEGS", feet = "FEET",
  ring1 = "FINGER", ring2 = "FINGER", trinket1 = "TRINKET", trinket2 = "TRINKET", weapon = "WEAPON WEAPONMAINHAND 2HWEAPON", offhand = "WEAPON WEAPONOFFHAND SHIELD HOLDABLE", relic = "RELIC", ranged = "RANGED RANGEDRIGHT THROWN" }
function CF.verify()
  local L, seen, n, bad, none = {}, {}, 0, 0, 0
  local function one(slot, id, where)
    id = math.abs(id or 0); if id == 0 or seen[slot .. id] or not EQUIP[slot] then return end
    seen[slot .. id] = true; n = n + 1
    local _, _, _, loc = GetItemInfoInstant(id)
    loc = loc and loc:gsub("^INVTYPE_", "") or ""
    if loc == "" or loc == "NON_EQUIP_IGNORE" then none = none + 1; L[#L + 1] = Tr"inconnue du jeu ou pas un équipement : " .. CF.itemName(id) .. " (" .. id .. "), " .. slot .. ", " .. where
    elseif not string.find(" " .. EQUIP[slot] .. " ", " " .. loc .. " ", 1, true) then bad = bad + 1; L[#L + 1] = Tr"MAUVAIS EMPLACEMENT : " .. CF.itemName(id) .. " (" .. id .. Tr") est " .. loc .. Tr", rangée dans " .. slot .. ", " .. where end
  end
  for sp, s in pairs(D.sel) do for l, f in pairs(s) do for _, sel in pairs(f) do for slot, id in pairs(sel) do one(slot, id, Tr"liste " .. sp .. " " .. l) end end end end
  for sp, o in pairs(D.opt) do for _, P in pairs(o.pool) do for slot, ix in pairs(P) do for x in string.gmatch(D.pools[ix] or "", "%S+") do one(slot, tonumber(x), Tr"choix " .. sp) end end end end
  table.sort(L)
  table.insert(L, 1, "Compagnon Forever " .. CF.VERSION .. Tr" : " .. n .. Tr" pièces contrôlées, " .. bad .. Tr" au mauvais emplacement, " .. none .. Tr" inconnues du jeu.")
  if CF.showText then CF.showText(Tr"Contrôle des listes BiS", Tr"Ctrl+A puis Ctrl+C pour copier, et envoyez le texte.", table.concat(L, "\n")) end
  return bad, none, n
end

SLASH_COMPAGNONFOREVER1 = "/cf"
SLASH_COMPAGNONFOREVER2 = "/compagnon"
SlashCmdList.COMPAGNONFOREVER = function(msg)
  msg = strlower(strtrim(msg or ""))
  -- mots anglais, quelle que soit la langue de l'addon
  local w, rest = msg:match("^(%S+)(.*)$")
  local fr = w and ({ loot = "butin", center = "centrer", tooltip = "infobulle", tooltips = "infobulle", check = "verif", professions = "metiers", rank = "grade", ranks = "grade", language = "langue", lang = "langue", helpme = "entraide", assist = "entraide", spells = "sorts", rotation = "sorts", consumables = "consos" })[w]
  if fr then msg = fr .. rest end
  if msg:match("^langue") then
    local l = msg:match("^langue%s+(%S+)"); l = l and (l:match("^fr") or l:match("^en"))
    db.lang = l or (CF.english and "fr" or "en"); ReloadUI(); return
  end
  if msg == "butin" or msg == "loot" then if CF.showLoot then CF.showLoot(true) end
  elseif msg == "sync" then CF.broadcast(true); CF.request(); print(Tr"|cffe3c27dCompagnon Forever|r : demande de synchronisation envoyée à la guilde.")
  elseif msg == "site" then if CF.showURL then CF.showURL(CF.url("spec", CF.spec())) end
  elseif msg:match("^th[^ ]-me") then
    local w = msg:match("^%S+%s+(%S+)"); local id = w and ((w:match("^mod") and "moderne") or (w:match("^cla") and "classique") or ((w:match("^comp") or w:match("^site")) and "site"))
    if id and CF.setTheme then CF.setTheme(id) else print(Tr"|cffe3c27dCompagnon Forever|r : /cf theme moderne, /cf theme classique ou /cf theme compagnon.") end
  elseif msg == "centrer" or msg == "centre" then db.scale = nil; if CF.placeMain then CF.placeMain(true); CF._layout() end; print(Tr"|cffe3c27dCompagnon Forever|r : fenêtre remise au centre, taille normale.")
  elseif msg == "metiers" or msg == "métiers" then if CF.craft then CF.craft.open() end
  elseif msg == "metiers diag" or msg == "métiers diag" then if CF.craft then CF.showText(Tr"Métiers", Tr"Ctrl+A puis Ctrl+C pour copier, et envoyez le texte.", CF.craft.diag()) end
  elseif msg == "aidez" or msg == "aidez-moi" or msg == "entraide" then if CF.aid then CF.showTab(7) end
  elseif msg == "consos" or msg == "conso" then if CF.conso then CF.showTab(9) end
  elseif msg == "sorts" then if CF.rota then CF.showText(Tr"Ordre des sorts", Tr"Ctrl+A puis Ctrl+C pour copier, et envoyez le texte.", CF.rota.diag()) end
  elseif msg == "diag" then if CF.guild then CF.guild.diag() end
  elseif msg == "verif" then CF.verify()
  elseif msg == "talents" then CF.talentDebug()
  elseif msg == "minicarte" or msg == "minimap" then if CF.toggleMinimap then CF.toggleMinimap() end
  elseif msg == "infobulle" then db.tooltip = db.tooltip == false and true or false; print(Tr"|cffe3c27dCompagnon Forever|r : lignes dans les infobulles " .. (db.tooltip == false and Tr"désactivées." or Tr"activées."))
  elseif msg == "sr" then
    if CF.guild then local ok, err = CF.guild.announcePug(); if not ok and err then print(Tr"|cffe3c27dCompagnon Forever|r : " .. err) end end
  elseif msg:match("^grade") or msg:match("^rang") then
    local G = CF.guild; if not G then return end
    local n, P = tonumber(msg:match("(%d+)")), function(t) print(Tr"|cffe3c27dCompagnon Forever|r : " .. t) end
    if G.gradeFromInfo() then P(Tr"grades 1 à " .. G.maxGrade() .. Tr" (réglé par « CF:" .. G.maxGrade() .. Tr" » dans les informations de guilde).")
    elseif n and n >= 1 and G.isGM() then G.setRank(n - 1); P(Tr"les grades 1 à " .. G.maxGrade() .. Tr" gèrent les raids, la composition et les limites.")
    else P(Tr"les grades 1 à " .. G.maxGrade() .. Tr" gèrent les raids. Votre grade : " .. (G.myGrade() or "?") .. Tr". Le maître de guilde change ce réglage avec /cf grade N, ou en écrivant CF:N dans les informations de guilde.") end
  elseif msg == "aide" or msg == "help" then
    if CF.help then CF.help("cmd") end
  elseif CF.toggle then CF.toggle() end
end
