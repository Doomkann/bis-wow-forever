-- Compagnon Forever : listes BiS du site en jeu, et synchronisation des besoins BiS dans la guilde.
local ADDON = ...
local CF = {}
_G.CompagnonForever = CF
local D = CompagnonForeverData

CF.PREFIX = "CmpFvr1"          -- préfixe des messages d'addon (protocole version 1)
CF.PROTO = "1"
-- emplacements du site -> emplacements d'inventaire du jeu
CF.INV = { head = 1, neck = 2, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10, waist = 6, legs = 7, feet = 8,
  ring1 = 11, ring2 = 12, trinket1 = 13, trinket2 = 14, weapon = 16, offhand = 17, relic = 18, ranged = 18 }
CF.SLOT_ORDER = {}
for i, s in ipairs(D.slots) do CF.SLOT_ORDER[i] = s[1] end

local FR = GetLocale() == "frFR"
-- Compatibilité : les clients récents rangent ces fonctions dans C_Item (GetItemIcon n'existe plus).
local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
local GetItemIcon = GetItemIcon or (C_Item and C_Item.GetItemIconByID)
CF.GetItemInfo = GetItemInfo
local function now() return time() end
local function short(name) return (name or ""):gsub("%-.*$", "") end
CF.short = short

-------------------------------------------------------------------------------
-- Données du personnage
-------------------------------------------------------------------------------
local db, char
local function playerKey() return UnitName("player") .. "-" .. (GetRealmName() or "") end

function CF.classToken() local _, c = UnitClass("player"); return c end
function CF.faction() return UnitFactionGroup("player") == "Alliance" and "A" or "H" end

-- Spé proposée d'après les talents (l'arbre qui a le plus de points).
function CF.guessSpec()
  local c = CF.classToken(); local trees = D.trees[c]; if not trees then return nil end
  local best, bestPts = 1, -1
  for i = 1, (GetNumTalentTabs and GetNumTalentTabs() or 3) do
    local a, b, c3, d, e = GetTalentTabInfo(i)
    local pts = (type(c3) == "number" and c3) or (type(e) == "number" and e) or 0
    if pts > bestPts then best, bestPts = i, pts end
  end
  return trees[best] or trees[1]
end

function CF.spec() return char and char.spec end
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
  return (FR and it[1] ~= "" and it[1]) or it[2] or it[1]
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
-- Plusieurs formes de l'API existent selon les clients : on lit les valeurs par leur type.
local function talentInfo(tab, i)
  local r = { GetTalentInfo(tab, i) }
  if type(r[1]) == "table" then local t = r[1]; return t.name, t.tier or t.row, t.column, t.rank or t.currentRank, t.maxRank end
  -- forme classique : nom, icône, rangée, colonne, rang, rang max
  if type(r[1]) == "string" then return r[1], r[3], r[4], r[5], r[6] end
  -- forme avec identifiant en premier : id, nom, icône, rangée, colonne, rang, rang max
  if type(r[1]) == "number" and type(r[2]) == "string" then return r[2], r[4], r[5], r[6], r[7] end
end
local function tabPoints(tab)
  local r = { GetTalentTabInfo(tab) }
  if type(r[3]) == "number" then return r[3] end
  if type(r[5]) == "number" then return r[5] end
  return nil
end
function CF.myTalents()
  local out, pts, byName = {}, {}, {}
  local tabs = GetNumTalentTabs and GetNumTalentTabs() or 0
  for tab = 1, tabs do
    out[tab] = {}; pts[tab] = 0; byName[tab] = {}
    for i = 1, (GetNumTalents and GetNumTalents(tab) or 0) do
      local name, tier, col, rank = talentInfo(tab, i)
      rank = tonumber(rank) or 0
      if tier and col then out[tab][tier] = out[tab][tier] or {}; out[tab][tier][col] = rank end
      if name then byName[tab][name] = rank end
      pts[tab] = pts[tab] + rank
    end
    local tp = tabPoints(tab)
    if tp and tp > pts[tab] then pts[tab] = tp; pts.fromTabs = true end
  end
  return out, pts, byName
end
function CF.talentDebug()
  local P = function(...) local t = { ... }; for k = 1, select("#", ...) do t[k] = tostring(t[k]) end; print("|cffe8c26aCF|r", table.concat(t, " | ")) end
  local ok = function(f, ...) local r = { pcall(f, ...) }; if not r[1] then return "erreur: " .. tostring(r[2]) end; table.remove(r, 1); for k = 1, #r do r[k] = tostring(r[k]) end; return table.concat(r, ", ") end
  P("version client", GetBuildInfo and ok(GetBuildInfo))
  P("NumTabs", GetNumTalentTabs and ok(GetNumTalentTabs), "Points libres", UnitCharacterPoints and ok(UnitCharacterPoints, "player"))
  P("Groupe actif", GetActiveTalentGroup and ok(GetActiveTalentGroup), "NumGroupes", GetNumTalentGroups and ok(GetNumTalentGroups))
  for tab = 1, 3 do P("TabInfo(" .. tab .. ")", GetTalentTabInfo and ok(GetTalentTabInfo, tab)) end
  P("NumTalents(1)", GetNumTalents and ok(GetNumTalents, 1))
  for i = 1, 3 do P("TalentInfo(1," .. i .. ")", GetTalentInfo and ok(GetTalentInfo, 1, i)) end
  P("TalentInfo(1,1,false,false,1)", GetTalentInfo and ok(GetTalentInfo, 1, 1, false, false, 1))
  P("APIs", "C_ClassTalents=" .. tostring(C_ClassTalents ~= nil), "C_Traits=" .. tostring(C_Traits ~= nil), "C_SpecializationInfo=" .. tostring(C_SpecializationInfo ~= nil), "C_Talent=" .. tostring(C_Talent ~= nil), "GetTalentTabInfo=" .. tostring(GetTalentTabInfo ~= nil))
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
function CF.scan()
  wipe(owned)
  for inv = 1, 19 do local id = GetInventoryItemID("player", inv); if id then owned[id] = "equip" end end
  for bag = 0, 4 do for s = 1, bagSlots(bag) do local id = bagItem(bag, s); if id and not owned[id] then owned[id] = "bag" end end end
  if char and char.bank then for id in pairs(char.bank) do if not owned[id] then owned[id] = "bank" end end end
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

local function encode()
  local sel, ids, mask = CF.mySelection(), {}, 0
  for i, slot in ipairs(CF.SLOT_ORDER) do
    local id = sel[slot]; ids[i] = id or 0
    if id and CF.ownState(id) then mask = mask + 2 ^ (i - 1) end
  end
  return table.concat({ "H", CF.PROTO, CF.spec() or "", CF.list(), CF.tier(), table.concat(ids, "."), string.format("%x", mask) }, "|")
end

local function send(msg, chan)
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then C_ChatInfo.SendAddonMessage(CF.PREFIX, msg, chan)
  elseif SendAddonMessage then SendAddonMessage(CF.PREFIX, msg, chan) end
end

local lastSent, pending = 0, false
function CF.broadcast(force)
  if not char or not CF.spec() then return end
  local t = GetTime()
  if not force and t - lastSent < 8 then
    if not pending then pending = true; C_Timer.After(8 - (t - lastSent), function() pending = false; CF.broadcast(true) end) end
    return
  end
  lastSent = t
  local msg = encode()
  if IsInGuild() then send(msg, "GUILD") end
  if IsInRaid() then send(msg, "RAID") elseif IsInGroup() then send(msg, "PARTY") end
  -- ma propre ligne, pour la vue Guilde
  CF.store(playerKey(), msg, true)
end

function CF.request()
  if IsInGuild() then send("Q|" .. CF.PROTO, "GUILD") end
  if IsInRaid() then send("Q|" .. CF.PROTO, "RAID") end
end

function CF.store(who, msg, self)
  local tag, proto, spec, list, tier, ids, mask = strsplit("|", msg)
  if tag ~= "H" or not D.specs[spec] then return end
  local e = { spec = spec, list = list, tier = tier, ids = {}, own = {}, t = now(), self = self or nil }
  local m = tonumber(mask or "0", 16) or 0
  local i = 0
  for id in string.gmatch(ids or "", "[^%.]+") do
    i = i + 1; local slot = CF.SLOT_ORDER[i]; local n = tonumber(id)
    if slot and n and n > 0 then e.ids[slot] = n; e.own[slot] = math.floor(m / 2 ^ (i - 1)) % 2 == 1 end
  end
  CF.roster()[who] = e
  if CF.onRoster then CF.onRoster() end
end

local answered = 0
local function onAddonMsg(prefix, msg, chan, sender)
  if prefix ~= CF.PREFIX then return end
  if sender == playerKey() or short(sender) == UnitName("player") then return end
  local tag = strsplit("|", msg)
  if tag == "Q" then
    if GetTime() - answered > 30 then answered = GetTime(); C_Timer.After(1 + math.random() * 6, function() CF.broadcast(true) end) end
  elseif tag == "H" then
    if not string.find(sender, "-", 1, true) then sender = sender .. "-" .. (GetRealmName() or "") end
    CF.store(sender, msg)
  end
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
  if UnitName("player") == n then return true end
  if IsInRaid() then for i = 1, GetNumGroupMembers() do if UnitName("raid" .. i) == n then return true end end
  elseif IsInGroup() then for i = 1, GetNumSubgroupMembers() do if UnitName("party" .. i) == n then return true end end end
  return false
end

function CF.classColor(spec)
  local c = D.specs[spec] and D.specs[spec].c
  local col = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
  return col and col.colorStr and ("|c" .. col.colorStr) or "|cffffffff"
end
function CF.specShort(spec) local s = D.specs[spec]; return s and s.n or spec end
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
    tt:AddLine("BiS pour vous : " .. CF.specShort(CF.spec()) .. " (" .. CF.listName(CF.list()) .. ")" .. (st and " |cff1eff00|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t obtenue|r" or " |cffff8040à obtenir|r"), 1, 1, 1, true)
  end
  local shown, parts = 0, {}
  for _, n in ipairs(needs) do
    if not n.e.self then
      shown = shown + 1
      if shown <= 8 then
        parts[#parts + 1] = CF.classColor(n.e.spec) .. short(n.name) .. "|r" .. (n.has and " |cff1eff00|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t|r" or "") .. (CF.inGroup(n.name) and "" or " |cff808080(absent)|r")
      end
    end
  end
  if shown > 0 then
    tt:AddLine("BiS dans la guilde : " .. table.concat(parts, ", ") .. (shown > 8 and (" +" .. (shown - 8)) or ""), 1, 1, 1, true)
  end
  tt:Show()
end

local function hookTooltips()
  if TooltipDataProcessor and Enum and Enum.TooltipDataType and TooltipDataProcessor.AddTooltipPostCall then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
      local id = data and data.id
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
CF.lootItems = {}
local function addLoot(link)
  local id = itemIdFromLink(link); if not id then return end
  for _, x in ipairs(CF.lootItems) do if x.id == id then return end end
  local needs = CF.needers(id)
  local missing = 0
  for _, n in ipairs(needs) do if not n.has then missing = missing + 1 end end
  if missing == 0 then return end
  table.insert(CF.lootItems, 1, { id = id, link = link, t = GetTime() })
  while #CF.lootItems > 12 do table.remove(CF.lootItems) end
  if CF.showLoot and db.lootFrame ~= false then CF.showLoot() end
end
function CF.clearLoot() wipe(CF.lootItems) end

local function onLootOpened()
  if not IsInGroup() then return end
  for i = 1, GetNumLootItems() do local link = GetLootSlotLink(i); if link then addLoot(link) end end
end
local function onRoll(rollID) local link = GetLootRollItemLink(rollID); if link then addLoot(link) end end

-------------------------------------------------------------------------------
-- Changements et événements
-------------------------------------------------------------------------------
function CF.changed()
  CF.scan()
  if CF.refresh then CF.refresh() end
  CF.broadcast()
end

function CF.setSpec(spec) char.spec = spec; local ls = CF.listsFor(spec, CF.tier()); if not tContains(ls, char.list) then char.list = ls[1] or "k" end; CF.changed() end
function CF.setTier(t) char.tier = t; local ls = CF.listsFor(CF.spec(), t); char.list = ls[1] or (t == "raid" and "K" or "k"); CF.changed() end
function CF.setList(p) char.list = p; CF.changed() end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4)
  if ev == "ADDON_LOADED" and a1 == ADDON then
    CompagnonForeverDB = CompagnonForeverDB or {}
    db = CompagnonForeverDB; db.chars = db.chars or {}
    CF.db = db
  elseif ev == "PLAYER_LOGIN" then
    local k = playerKey(); db.chars[k] = db.chars[k] or {}; char = db.chars[k]; CF.char = char
    if not char.spec or not D.specs[char.spec] or D.specs[char.spec].c ~= CF.classToken() then char.spec = CF.guessSpec() end
    char.tier = char.tier or "pre"
    -- version 0.6 : la liste calculée pour le personnage (poids des stats, cap de toucher, pièces portées) devient la liste par défaut
    if (char.v or 0) < 6 then char.v = 6; char.list = "m" end
    if not tContains(CF.listsFor(char.spec, char.tier), char.list or "") then char.list = CF.listsFor(char.spec, char.tier)[1] or "k" end
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(CF.PREFIX) elseif RegisterAddonMessagePrefix then RegisterAddonMessagePrefix(CF.PREFIX) end
    hookTooltips()
    for _, e in ipairs({ "CHAT_MSG_ADDON", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "CHARACTER_POINTS_CHANGED", "LOOT_OPENED", "START_LOOT_ROLL", "GROUP_JOINED", "PLAYER_GUILD_UPDATE" }) do f:RegisterEvent(e) end
    CF.scan()
    C_Timer.After(10, function() CF.broadcast(true); CF.request() end)
    if CF.onLogin then CF.onLogin() end
  elseif ev == "CHAT_MSG_ADDON" then onAddonMsg(a1, a2, a3, a4)
  elseif ev == "PLAYER_EQUIPMENT_CHANGED" or ev == "BAG_UPDATE_DELAYED" then CF.changed()
  elseif ev == "BANKFRAME_OPENED" then CF.scanBank(); CF.changed()
  elseif ev == "CHARACTER_POINTS_CHANGED" then if CF.refresh then CF.refresh() end
  elseif ev == "LOOT_OPENED" then onLootOpened()
  elseif ev == "START_LOOT_ROLL" then onRoll(a1)
  elseif ev == "GROUP_JOINED" then C_Timer.After(3, function() CF.broadcast(true) end)
  elseif ev == "PLAYER_GUILD_UPDATE" then CF.broadcast()
  end
end)

-- Adresse d'une page du site
function CF.url(kind, v)
  if kind == "spec" then return D.site .. "#" .. (D.specs[v] and D.specs[v].h or "") end
  if kind == "guide" then return D.site .. "#" .. (D.specs[v] and D.specs[v].h or "") .. "-guide" end
  if kind == "strat" then return D.site .. "#strategies" .. (v and ("-" .. v) or "") end
  return D.site
end

SLASH_COMPAGNONFOREVER1 = "/cf"
SLASH_COMPAGNONFOREVER2 = "/compagnon"
SlashCmdList.COMPAGNONFOREVER = function(msg)
  msg = strlower(strtrim(msg or ""))
  if msg == "butin" or msg == "loot" then if CF.showLoot then CF.showLoot(true) end
  elseif msg == "sync" then CF.broadcast(true); CF.request(); print("|cffe3c27dCompagnon Forever|r : demande de synchronisation envoyée à la guilde.")
  elseif msg == "site" then if CF.showURL then CF.showURL(CF.url("spec", CF.spec())) end
  elseif msg == "talents" then CF.talentDebug()
  elseif msg == "minicarte" or msg == "minimap" then if CF.toggleMinimap then CF.toggleMinimap() end
  elseif msg == "infobulle" then db.tooltip = db.tooltip == false and true or false; print("|cffe3c27dCompagnon Forever|r : lignes dans les infobulles " .. (db.tooltip == false and "désactivées." or "activées."))
  elseif msg == "aide" or msg == "help" then
    print("|cffe3c27dCompagnon Forever|r : /cf (fenêtre), /cf butin (pièces BiS tombées en raid), /cf sync (synchroniser la guilde), /cf site (adresse du site), /cf infobulle (lignes dans les infobulles), /cf minicarte (afficher ou masquer le bouton de la minicarte).")
  elseif CF.toggle then CF.toggle() end
end
