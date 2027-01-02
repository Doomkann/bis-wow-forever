-- Compagnon Forever : onglets Raids et Mes Smart SR, fenêtres des Smart SR, du butin, des PU, de la composition et des options.
local CF = CompagnonForever
local Tr = CF.Tr
local D = CompagnonForeverData
local U = CF._ui
local G = CF.guild
local hex, C, text, skinButton, card, fill, border, up = U.hex, U.C, U.text, U.skinButton, U.card, U.fill, U.border, U.up
local solid, ink, panel, closeSkin, setFont = U.solid, U.ink, U.panel, U.closeSkin, U.setFont
local QUALITY, GOLD, GREEN, MUTED, CHECK, TITLE7, fmt, pct = U.QUALITY, U.GOLD, U.GREEN, U.MUTED, U.CHECK, U.TITLE7, U.fmt, U.pct
local WARN = "|cffff8a57"
local UI = {}
CF.guildUI = UI
local short = function(n) return CF.short(n) end

local function qcol(id) return "|cff" .. (QUALITY[CF.itemQuality(id)] or "ffffff") end
local function classCol(token)
  local col = token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
  return col and col.colorStr and ("|c" .. col.colorStr) or "|cffffffff"
end
local function nameCol(name, spec)
  for who, e in pairs(CF.roster()) do if short(who) == short(name) then return CF.classColor(e.spec) .. short(name) .. "|r" end end
  if spec then return CF.classColor(spec) .. short(name) .. "|r" end
  return short(name)
end
local function iconBox(parent, size)
  local b = CreateFrame("Frame", nil, parent); b:SetSize(size, size)
  fill(b, "#000000"); b.edge = border(b, "#555555")
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  function b:SetItem(id) self.icon:SetTexture(CF.itemIcon(id)); self.edge:color("#" .. (QUALITY[CF.itemQuality(id)] or "ffffff"), 0.9) end
  return b
end
local function label(parent, t, x, y) local fs = text(parent, 10, C.muted); fs:SetPoint("TOPLEFT", x, y); fs:SetText(up(t)); return fs end

-- Liste à lignes fixes, défilement à la molette
local function rows(parent, n, h, w, make)
  local L = { off = 0, items = {}, n = n }
  L.f = CreateFrame("Frame", nil, parent); L.f:SetSize(w, n * (h + 1)); L.f:EnableMouseWheel(true)
  L.r = {}
  for i = 1, n do
    local r = CreateFrame("Button", nil, L.f); r:SetSize(w, h); r:SetPoint("TOPLEFT", 0, -(i - 1) * (h + 1))
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); solid(r.bg, i % 2 == 0 and C.tile or C.tile2)
    r.i = i
    r:SetScript("OnEnter", function(self) solid(self.bg, C.tileH); if self.tip then self:tip() end end)
    r:SetScript("OnLeave", function(self) solid(self.bg, self.i % 2 == 0 and C.tile or C.tile2); GameTooltip_Hide() end)
    make(r); L.r[i] = r
  end
  L.more = text(parent, 10, C.muted)
  L.more:SetPoint("TOPRIGHT", L.f, "BOTTOMRIGHT", 0, -4); L.more:SetJustifyH("RIGHT")
  function L:set(items, fillRow)
    self.items, self.fillRow = items, fillRow
    self.off = math.max(0, math.min(self.off, #items - self.n))
    for i, r in ipairs(self.r) do local x = items[i + self.off]; if x then r.x = x; fillRow(r, x); r:Show() else r.x = nil; r:Hide() end end
    self.more:SetText(#items > self.n and (MUTED .. (self.off + 1) .. "-" .. math.min(#items, self.off + self.n) .. Tr" sur " .. #items .. Tr" · molette|r") or "")
  end
  L.f:SetScript("OnMouseWheel", function(_, d) L.off = math.max(0, math.min(#L.items - L.n, L.off - d * 3)); L:set(L.items, L.fillRow)
    for _, r in ipairs(L.r) do if r:IsShown() and r.IsMouseOver and r:IsMouseOver() then if r.tip then r:tip() else GameTooltip_Hide() end end end   -- la ligne sous la souris a changé
  end)
  return L
end

UI.rows, UI.nameCol, UI.iconBox = rows, nameCol, iconBox   -- pour les autres fenêtres (Metiers.lua)

-------------------------------------------------------------------------------
-- Soft réserve
-------------------------------------------------------------------------------
local slotCache = {}   -- pièces utilisables par une spé : relu une seule fois
local function mySlotsOf(spec)
  local ck = spec .. CF.faction(); if slotCache[ck] then return slotCache[ck] end
  local o = D.opt[spec]; if not o then return {} end
  local P = o.pool.B or o.pool[CF.faction()] or o.pool.H
  local m = {}
  for slot, ix in pairs(P) do for x in string.gmatch(D.pools[ix] or "", "%S+") do local id = math.abs(tonumber(x)); m[id] = m[id] or {}; table.insert(m[id], slot) end end
  slotCache[ck] = m
  return m
end
local ACC = { ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ö"] = "o",
  ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ç"] = "c", ["œ"] = "oe", ["À"] = "a", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o", ["Ç"] = "c" }
-- rencontres dont le butin porte le nom d'un autre personnage : la recherche trouve aussi le nom de la rencontre
UI.ENCOUNTER = CF.late{ ["Valdrus Noirépine"] = "Le Roi sauvage", ["Mave Whisperwind"] = "Conseil des Épines", ["Lady Starsong"] = "Conseil des Épines",
  ["Vaelorian"] = "Bataillon perdu dans le temps", ["Kathris"] = "Kathris la Hantée", ["Darlissa"] = "Ravus et Darlissa", ["Khalith"] = "Khalith la Tisseffroi et Arrax" }
function UI.norm(t)
  t = string.lower(t or "")
  for k, v in pairs(ACC) do t = t:gsub(k, v) end
  return (t:gsub("’", "'"):gsub("^%s+", ""):gsub("%s+$", ""))
end
CF.norm = UI.norm
local JOURS = CF.late{ "dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam." }
local JOURS_L = CF.late{ "dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi" }
local MOIS = CF.late{ "janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre" }
local function hm(t) return date("%H", t) .. Tr" h " .. date("%M", t) end
local function dayShort(t) return JOURS[tonumber(date("%w", t)) + 1] .. " " .. date(Tr"%d/%m", t) end
local function dayLong(t) return JOURS_L[tonumber(date("%w", t)) + 1] .. " " .. tonumber(date("%d", t)) .. " " .. MOIS[tonumber(date("%m", t))] end
local function countdown(t)
  local d = t - time()
  if d < -6 * 3600 then return MUTED .. Tr"terminée|r" end
  if d < 0 then return GREEN .. Tr"en cours|r" end
  if d < 3600 then return GOLD .. Tr"dans " .. math.floor(d / 60) .. Tr" min|r" end
  if d < 86400 then return GOLD .. Tr"dans " .. math.floor(d / 3600) .. Tr" h|r" end
  return MUTED .. Tr"dans " .. math.floor(d / 86400) .. Tr" j " .. math.floor((d % 86400) / 3600) .. Tr" h|r"
end
local ST_COL = { yes = GREEN, late = GOLD, maybe = "|cff9db3ae", no = WARN }
local function stTag(st) if not st then return WARN .. Tr"à répondre|r" end return (ST_COL[st] or "") .. G.STATUS[st] .. "|r" end
local RAID_SHORT = CF.late{ barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }

-- PU saisi par un officier : nom (cible proposée), classe et rôle pour la composition, puis inscription seule ou avec une réserve
local pugF
local ROLES = CF.late{ { "tank", "Tank" }, { "healer", "Soins" }, { "melee", "Mêlée" }, { "ranged", "Distance" } }
function UI.openPug()
  local e = G.selected(); if not e or not G.canLead() then return end
  if not pugF then
    pugF = CreateFrame("Frame", "CompagnonForeverPug", UIParent); CF.escape("CompagnonForeverPug"); pugF:SetSize(360, 262); pugF:SetFrameStrata("DIALOG"); pugF:SetPoint("CENTER", 0, 120)
    pugF:EnableMouse(true); pugF:SetMovable(true); pugF:RegisterForDrag("LeftButton"); pugF:SetClampedToScreen(true)
    pugF:SetScript("OnDragStart", pugF.StartMoving); pugF:SetScript("OnDragStop", pugF.StopMovingOrSizing)
    panel(pugF, "window")
    pugF.st = {}
    pugF.title = text(pugF, 13, C.gold, TITLE7); pugF.title:SetPoint("TOPLEFT", 12, -12); pugF.title:SetText(up(Tr"Ajouter un PU"))
    pugF.sub = text(pugF, 10, C.muted); pugF.sub:SetPoint("TOPLEFT", 12, -30); pugF.sub:SetWidth(336); pugF.sub:SetWordWrap(true)
    pugF.sub:SetText(Tr"Écrivez son prénom et son nom, ou ciblez-le avant d'ouvrir cette fenêtre.")
    local close = CreateFrame("Button", nil, pugF); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    closeSkin(close, 16); close:SetScript("OnClick", function() pugF:Hide() end)
    label(pugF, Tr"Joueur", 12, -70)
    local box = CreateFrame("Frame", nil, pugF); box:SetPoint("TOPLEFT", 76, -64); box:SetSize(270, 24); panel(box, "input")
    local eb = CreateFrame("EditBox", nil, box); eb:SetPoint("TOPLEFT", 6, -2); eb:SetPoint("BOTTOMRIGHT", -6, 2)
    setFont(eb, "body", 12); ink(eb, C.ink); eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end); eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    pugF.eb = eb
    label(pugF, Tr"Classe", 12, -102)
    pugF.clsB = {}
    for i, cls in ipairs(G.CLASS_ORDER) do
      local b = skinButton(pugF, 88, 20, (D.classes[cls] and D.classes[cls].n) or cls, function() pugF.st.cls = cls; UI.fillPug() end, 10)
      b:SetPoint("TOPLEFT", 76 + ((i - 1) % 3) * 90, -98 - math.floor((i - 1) / 3) * 22); b.cls = cls; pugF.clsB[i] = b
    end
    label(pugF, Tr"Rôle", 12, -172)
    pugF.roleB = {}
    for i, r in ipairs(ROLES) do
      local b = skinButton(pugF, 66, 20, r[2], function() pugF.st.role = r[1]; UI.fillPug() end, 10)
      b:SetPoint("TOPLEFT", 76 + (i - 1) * 68, -168); b.role = r[1]; pugF.roleB[i] = b
    end
    pugF.hint = text(pugF, 10, C.muted); pugF.hint:SetPoint("TOPLEFT", 76, -194); pugF.hint:SetWidth(270)
    local function nameOf() return strtrim(pugF.eb:GetText() or "") end
    local function signIt()
      local name = nameOf()
      if name == "" then print(GOLD .. Tr"Compagnon Forever|r : indiquez le prénom et le nom du joueur."); return nil end
      local ok, err = G.proxySign(G.selected(), name, "yes", G.specFor(pugF.st.cls, pugF.st.role))
      if not ok then print(GOLD .. Tr"Compagnon Forever|r : " .. err); return nil end
      return name
    end
    pugF.sign = skinButton(pugF, 140, 26, Tr"Inscrire", function() if signIt() then pugF:Hide() end end, 11, TITLE7)
    pugF.sign:SetPoint("BOTTOMLEFT", 12, 14)
    pugF.go = skinButton(pugF, 190, 26, Tr"Inscrire et faire sa liste", function()
      local name = signIt(); if not name then return end
      pugF:Hide()
      local e = G.selected(); if e then UI.openSmart(e.raid, name) end
    end, 11, TITLE7)
    pugF.go:SetPoint("LEFT", pugF.sign, "RIGHT", 6, 0)
  end
  local t = CF.unitName("target")
  local isPlayer = t and UnitIsPlayer and UnitIsPlayer("target")
  pugF.eb:SetText(isPlayer and t or "")
  pugF.st = { cls = isPlayer and select(2, UnitClass("target")) or nil, role = nil }
  UI.fillPug(); pugF:Show(); pugF.eb:SetFocus()
end
function UI.fillPug()
  if not pugF then return end
  for _, b in ipairs(pugF.clsB) do b:Style(b.cls == pugF.st.cls and "ribbon" or "dark") end
  for _, b in ipairs(pugF.roleB) do
    local ok = not pugF.st.cls or G.specFor(pugF.st.cls, b.role) ~= nil
    b:Style(b.role == pugF.st.role and "ribbon" or "dark"); b:SetAlpha(ok and 1 or 0.35)
  end
  if pugF.st.role and pugF.st.cls and not G.specFor(pugF.st.cls, pugF.st.role) then pugF.st.role = nil end
  local sp = G.specFor(pugF.st.cls, pugF.st.role)
  local rl; for _, r in ipairs(ROLES) do if r[1] == pugF.st.role then rl = r[2] end end
  pugF.hint:SetText(sp and (Tr"Compté dans la composition : " .. ((D.classes[pugF.st.cls] and D.classes[pugF.st.cls].n) or pugF.st.cls) .. ", " .. string.lower(rl or "") .. ".") or (pugF.st.cls and Tr"Choisissez son rôle." or Tr"Classe et rôle facultatifs, mais utiles pour la composition."))
  pugF.sign:Style("plate"); pugF.go:Style("plate")
end

-- joueurs d'une soirée (inscrits ou retenus), sinon tous ceux qui ont une liste pour ce raid ; ceux qui ont une liste d'abord
function UI.boardPlayers(raid, e)
  local SM, out, seen = CF.smart, {}, {}
  local function add(name, pug)
    name = short(name); if seen[name] then return end; seen[name] = true
    local l = SM.effective(raid, name)
    out[#out + 1] = { name = name, n = #l, first = l[1], pug = pug or SM.isPug(raid, name) }
  end
  if e then for name, x in pairs(e.sign) do if x.s ~= "no" and (not e.locked or G.lineState(e, name) == "in") then add(name, G.isPug(e, name)) end end
  else for _, name in ipairs(SM.players(raid)) do add(name) end end
  table.sort(out, function(a, b) if (a.n > 0) ~= (b.n > 0) then return a.n > 0 end return a.name < b.name end)
  return out, 0
end
-------------------------------------------------------------------------------
-- Fenêtre des Smart SR : à gauche les joueurs, à droite la liste complète de celui qu'on a choisi
-- (qui veut une pièce donnée se voit dans la fenêtre du butin, quand elle tombe)
-------------------------------------------------------------------------------
local board
local RAID_SHORT3 = CF.late{ barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }
function UI.openBoard(o)
  o = o or {}
  if not board then
    board = U.window("CompagnonForeverBoard", 640, 614, Tr"Smart SR du raid")
    board:SetFrameStrata("DIALOG"); board:SetPoint("CENTER", 0, 10); board.st = {}
    board.raidB = {}
    for i, k in ipairs(G.RAID_ORDER) do
      local b = skinButton(board, 92, 22, RAID_SHORT3[k] or k, function() board.st.raid = k; UI.fillBoard() end, 10)
      b:SetPoint("TOPRIGHT", -12 - (3 - i) * 94, -44); b.k = k; board.raidB[i] = b
    end
    board.sub = text(board, 11, C.muted); board.sub:SetPoint("TOPLEFT", 14, -50); board.sub:SetText(Tr"Choisissez un joueur pour voir sa liste.")
    board.left = card(board, Tr"Joueurs"); board.left:SetPoint("TOPLEFT", 12, -74); board.left:SetSize(272, 498)
    board.ll = rows(board.left, 17, 25, 256, function(r)
      r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
      r.n = text(r, 12, C.ink); r.n:SetPoint("LEFT", 12, 0); r.n:SetWidth(160)
      r.c = text(r, 11, C.ink); r.c:SetPoint("RIGHT", -6, 0); r.c:SetJustifyH("RIGHT")
      r:SetScript("OnClick", function(self) board.st.player = self.x.name; board.rl.off = 0; UI.fillBoard() end)
    end)
    board.ll.f:SetPoint("TOPLEFT", 8, -28)
    board.lE = text(board.left, 11, C.muted); board.lE:SetPoint("TOP", 0, -120); board.lE:SetWidth(230); board.lE:SetWordWrap(true); board.lE:SetJustifyH("CENTER")
    board.right = card(board, " "); board.right:SetPoint("TOPLEFT", 292, -74); board.right:SetSize(336, 498)
    board.rl = rows(board.right, 15, 29, 320, function(r)
      r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(42)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 50, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 80, -2); r.t:SetWidth(236)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 80, -16); r.s:SetWidth(236)
      r.tip = function(self) local id = self.x.id; if id then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. id); GameTooltip:Show() end end
    end)
    board.rl.f:SetPoint("TOPLEFT", 8, -28)
    board.rE = text(board.right, 11, C.muted); board.rE:SetPoint("TOP", 0, -120); board.rE:SetWidth(290); board.rE:SetWordWrap(true); board.rE:SetJustifyH("CENTER")
    board.edit = skinButton(board, 150, 24, Tr"Modifier", function()
      local st = board.st; UI.openSmart(st.raid, st.player)
    end, 11); board.edit:SetPoint("BOTTOMRIGHT", -12, 10)
    board.jobs = skinButton(board, 150, 24, Tr"Ses métiers", function() CF.craft.open({ player = board.st.player }) end, 11); board.jobs:SetPoint("BOTTOMRIGHT", -12, 10)
  end
  local e = o.event
  local ev = G.active(G.currentRaid()) or G.selected()
  board.st = { raid = e and e.raid or G.currentRaid() or (ev and ev.raid) or "hyjal", ev = e and e.id, player = o.player and short(o.player) or nil }
  board.ll.off, board.rl.off = 0, 0
  UI.fillBoard(); board:Show(); board:Raise()
end
function UI.fillBoard()
  local st, SM = board.st, CF.smart
  local e = G.event(st.ev); if e and (e.deleted or e.raid ~= st.raid) then e = nil end
  for _, b in ipairs(board.raidB) do b:Style(b.k == st.raid and "ribbon" or "dark") end
  local players = UI.boardPlayers(st.raid, e)
  local who = {}; for _, x in ipairs(players) do who[x.name] = true end
  board.edit:Hide()
  if st.player and not who[st.player] then
    table.insert(players, 1, { name = st.player, n = #SM.effective(st.raid, st.player), pug = SM.isPug(st.raid, st.player) })
  end
  st.player = st.player or (players[1] and players[1].name)
  board.left.title:SetText(up(e and Tr"Inscrits" or Tr"Joueurs") .. "  " .. #players)
  board.ll:set(players, function(r, x)
    r.n:SetText(nameCol(x.name) .. (x.pug and (MUTED .. Tr" PU|r") or ""))
    r.c:SetText(x.n > 0 and (GOLD .. x.n .. Tr" SR|r") or (WARN .. Tr"pas de liste|r"))
    if x.name == st.player then r.mark:Show() else r.mark:Hide() end
  end)
  board.lE:SetText(Tr"Aucune liste pour ce raid.")
  if #players == 0 then board.lE:Show() else board.lE:Hide() end
  local open = st.player and SM.shown(st.raid, st.player)
  board.sub:SetText(SM.shown(st.raid) and Tr"Choisissez un joueur pour voir sa liste." or Tr"Listes cachées jusqu'au début du raid.")
  local l = open and SM.effective(st.raid, st.player) or {}
  if open then for _, x in ipairs(SM.reserve(st.raid, st.player)) do l[#l + 1] = x end end
  board.right.title:SetText(st.player and up(st.player) or "")
  board.rl:set(l, function(r, x)
    r.k:SetText(x.reserve and (MUTED .. x.rank .. "|r") or "SR" .. x.rank); r.box:SetItem(x.id); r.box:SetAlpha(x.reserve and 0.55 or 1)
    r.t:SetText(((x.got or x.reserve) and MUTED or qcol(x.id)) .. CF.itemName(x.id) .. "|r")
    r.s:SetText(x.got and (GREEN .. Tr"obtenue ce soir|r") or (x.reserve and Tr"en réserve  ·  " or "") .. (CF.itemSource(x.id):gsub("^[^,]*, ", "")))
  end)
  board.rE:SetText(st.player and (not open and #SM.effective(st.raid, st.player) > 0 and Tr"Sa liste est prête, mais cachée.\n\nTout le monde verra toutes les listes dès que les Smart SR seront verrouillées, au début du raid." or Tr"Pas encore de liste pour ce raid.") or "")
  if #l == 0 then board.rE:Show() else board.rE:Hide() end
  local pug = st.player and (SM.isPug(st.raid, st.player) or (e and G.isPug(e, st.player)))
  if st.player ~= CF.me() and pug and G.canLead() then board.edit:Show(); board.edit:SetLabel(Tr"Modifier sa liste") end
  if st.player and not pug and CF.craft then board.jobs:Show() else board.jobs:Hide() end
end

-------------------------------------------------------------------------------
-- Fenêtre du butin (maître du butin) : à gauche les pièces tombées et qui gagne, à droite tout le classement SR de la pièce choisie
-------------------------------------------------------------------------------
local loot
function CF.lootShown() return loot and loot:IsShown() end
function CF.lootSelected() return CF.lootShown() and loot.st.e or nil end
local function buildLoot()
  loot = U.window("CompagnonForeverLoot", 620, 372, Tr"Butin : Smart SR")
  loot:SetPoint("CENTER", 0, 120); loot:SetFrameStrata("DIALOG"); loot.st = {}
  loot.left = card(loot, Tr"Pièces tombées"); loot.left:SetPoint("TOPLEFT", 12, -44); loot.left:SetSize(290, 282)
  loot.ll = rows(loot.left, 5, 45, 274, function(r)
    r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r.box = iconBox(r, 36); r.box:SetPoint("LEFT", 7, 0)
    r.t = text(r, 12, C.ink); r.t:SetPoint("TOPLEFT", 50, -6); r.t:SetWidth(220)
    r.s = text(r, 11, C.ink); r.s:SetPoint("TOPLEFT", 50, -25); r.s:SetWidth(220)
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink(self.x.link or ("item:" .. self.x.id)); GameTooltip:Show() end
    r:SetScript("OnClick", function(self)
      if self.x.link and IsModifiedClick("CHATLINK") then CF.insertLink(self.x.link); return end
      loot.st.e = self.x.e; loot.rl.off = 0; CF.showLoot()
    end)
  end)
  loot.ll.f:SetPoint("TOPLEFT", 8, -28)
  loot.right = card(loot, Tr"Qui la veut"); loot.right:SetPoint("TOPLEFT", 310, -44); loot.right:SetSize(298, 282)
  loot.win = text(loot.right, 13, C.ink); loot.win:SetPoint("TOPLEFT", 10, -28); loot.win:SetWidth(278); loot.win:SetWordWrap(true); loot.win:SetHeight(32)
  loot.rl = rows(loot.right, 8, 23, 282, function(r)
    r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(42)
    r.t = text(r, 12, C.ink); r.t:SetPoint("LEFT", 50, 0); r.t:SetWidth(150)
    r.s = text(r, 10, C.muted); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(short(self.x.name)); GameTooltip:AddLine(MUTED .. Tr"Clic : voir toute sa liste Smart SR|r", 1, 1, 1); GameTooltip:Show() end
    r:SetScript("OnClick", function(self) UI.openBoard({ player = self.x.name }) end)
  end)
  loot.rl.f:SetPoint("TOPLEFT", 8, -64)
  loot.say = skinButton(loot, 200, 26, Tr"Annoncer au raid", function()
    local x = loot.st.x; if not x or x.given then return end
    local link = x.link or select(2, CF.GetItemInfo(x.id)) or CF.itemName(x.id)
    if x.rollWin then G.say(link .. Tr" : " .. x.rollWin .. Tr" l'emporte au jet avec " .. x.rollTop .. ".") else G.announceItem(x.id, x.link) end
  end, 11, TITLE7); loot.say:SetPoint("BOTTOMRIGHT", -12, 12)
  loot.clear = skinButton(loot, 80, 26, Tr"Vider", function() CF.clearLoot(); loot:Hide() end, 11); loot.clear:SetPoint("BOTTOMLEFT", 12, 12)
  loot.hint = text(loot, 10, C.muted); loot.hint:SetPoint("LEFT", loot.clear, "RIGHT", 10, 0); loot.hint:SetText(Tr"Seuls les joueurs présents comptent.")
end
function CF.showLoot(force)
  if not loot then buildLoot() end
  if #CF.lootItems == 0 then if force then print(GOLD .. Tr"Compagnon Forever|r : aucune pièce demandée n'est tombée pour l'instant.") end; loot:Hide(); return end
  local present, list = CF.smart.inRaidFilter(), {}
  for i, x in ipairs(CF.lootItems) do
    local best, win, all = CF.smart.verdict(x.id, present)
    local y = { id = x.id, link = x.link, i = i, t = x.t, n = x.n, given = x.given, last = x.last, e = x, best = best, win = win, all = all }
    -- jets : à égalité de SR, ou sans aucune SR
    local names, top, miss = CF.loot.leader(x, win)
    if not x.given and top and (not best or #win > 1) then
      y.lead, y.top, y.miss = names, top, miss
      if #names == 1 and best and miss == 0 then y.rollWin, y.rollTop = names[1], top end
    end
    list[i] = y
  end
  -- le dernier corps d'abord ; dans un corps, les pièces avec une SR en premier
  table.sort(list, function(a, b)
    if a.t ~= b.t then return a.t > b.t end
    if (a.best and 1 or 0) ~= (b.best and 1 or 0) then return a.best ~= nil end
    return a.i < b.i
  end)
  local newest = CF.lootItems[1].t
  if loot.st.seen ~= newest then loot.st.seen, loot.st.e = newest, list[1].e; loot.ll.off, loot.rl.off = 0, 0 end
  local sel; for _, x in ipairs(list) do if x.e == loot.st.e then sel = x end end
  sel = sel or list[1]; loot.st.e, loot.st.x = sel.e, sel
  loot.left.title:SetText(up(Tr"Pièces tombées") .. "  " .. #list)
  loot.ll:set(list, function(r, x)
    r.box:SetItem(x.id); r.t:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r" .. (x.n > 1 and (GOLD .. " x" .. x.n .. "|r") or ""))
    r.s:SetText(x.given and (MUTED .. Tr"donnée à " .. x.given .. "|r")
      or x.rollWin and (GREEN .. Tr"jet " .. x.rollTop .. " · " .. x.rollWin .. "|r")
      or not x.best and (MUTED .. Tr"aucune SR : jet libre" .. (x.top and (" · " .. x.lead[1] .. " " .. x.top) or "") .. "|r")
      or #x.win == 1 and (GREEN .. "SR" .. x.best .. " · " .. short(x.win[1].name) .. "|r")
      or (GOLD .. "SR" .. x.best .. Tr" · /rand à " .. #x.win .. (x.top and (Tr" · en tête : " .. x.top) or "") .. "|r"))
    if x.e == sel.e then r.mark:Show() else r.mark:Hide() end
  end)
  local txt
  if sel.given then txt = MUTED .. Tr"Pièce donnée à " .. sel.given .. ".|r"
  elseif sel.rollWin then txt = GREEN .. sel.rollWin .. Tr" l'emporte au jet avec " .. sel.rollTop .. ".|r"
  elseif sel.best and #sel.win == 1 then txt = GREEN .. short(sel.win[1].name) .. Tr" l'emporte (SR" .. sel.best .. ").|r"
  elseif sel.top and #sel.lead > 1 and sel.miss == 0 then txt = GOLD .. Tr"Égalité au jet (" .. sel.top .. Tr") : relancez l'annonce.|r"
  elseif sel.top then txt = GOLD .. sel.lead[1] .. Tr" en tête avec " .. sel.top .. (sel.best and ("  ·  " .. sel.miss .. Tr" jet" .. (sel.miss > 1 and Tr"s attendus" or Tr" attendu")) or "") .. "|r"
  elseif sel.best then txt = GOLD .. Tr"Égalité en SR" .. sel.best .. Tr" : /rand entre les " .. #sel.win .. Tr" premiers.|r"
  else txt = MUTED .. Tr"Aucune SR parmi les présents : jet libre.|r" end
  loot.win:SetText(txt)
  local rk, seen, rolls = {}, {}, sel.e.rolls
  for _, c in ipairs(sel.all) do seen[short(c.name)] = true; rk[#rk + 1] = c end
  -- à égalité, le meilleur jet monte
  table.sort(rk, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    local ra, rb = rolls[short(a.name)] or 0, rolls[short(b.name)] or 0
    if ra ~= rb then return ra > rb end
    return a.name < b.name
  end)
  -- sans SR : ceux qui ont jeté, puis ceux dont la pièce est dans la liste BiS
  if not sel.best then
    local free = {}; for who in pairs(rolls) do free[#free + 1] = { name = who, free = true }; seen[who] = true end
    table.sort(free, function(a, b) return rolls[a.name] > rolls[b.name] end)
    for _, x in ipairs(free) do rk[#rk + 1] = x end
  end
  local keep = 0; for _, x in ipairs(CF.smart.wishers(sel.id, present)) do if not seen[short(x.name)] then seen[short(x.name)] = true; keep = keep + 1; rk[#rk + 1] = x end end
  loot.hint:SetText(keep > 0 and Tr"Entre parenthèses : en réserve, sans priorité." or Tr"Seuls les joueurs présents comptent.")
  for _, n in ipairs(CF.needers(sel.id)) do if not n.has and not seen[short(n.name)] and CF.inGroup(n.name) then rk[#rk + 1] = { name = n.name, bis = true } end end
  loot.rl:set(rk, function(r, x)
    local v = rolls[short(x.name)]
    r.k:SetText(x.bis and (MUTED .. Tr"BiS|r") or x.free and (MUTED .. Tr"jet|r") or x.reserve and (MUTED .. "(" .. x.rank .. ")|r") or ("SR" .. x.rank))
    r.t:SetText(nameCol(x.name) .. (x.pug and (MUTED .. Tr"  PU|r") or ""))
    local best = v and v == sel.top
    r.s:SetText(sel.given and "" or v and ((best and GREEN or MUTED) .. v .. "|r") or x.bis and Tr"sans SR" or (x.rank and not x.reserve and x.rank == sel.best and (#sel.win == 1 and (GREEN .. Tr"gagne|r") or (GOLD .. Tr"/rand|r")) or ""))
  end)
  loot.say:SetLabel(sel.rollWin and Tr"Annoncer le gagnant" or (sel.best and #sel.win == 1 and Tr"Annoncer au raid" or Tr"Demander les /rand"))
  loot.say:Style("plate"); if CF.loot.manager() and not sel.given then loot.say:Show() else loot.say:Hide() end
  loot:Show()
end

-- Éditeur d'une liste Smart SR : la mienne (onglet « Mes Smart SR »), ou celle d'un PU (fenêtre, officier)
local smartF, mineF, frozen   -- fenêtre d'un PU ; page de l'onglet ; liste verrouillée (plus bas)
local RAID_SHORT2 = CF.late{ barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }
local function arrowButton(parent, up_, onClick)
  local b = CreateFrame("Button", nil, parent); b:SetSize(20, 20)
  b:SetNormalTexture(up_ and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
  b:SetPushedTexture(up_ and "Interface\\Buttons\\Arrow-Up-Down" or "Interface\\Buttons\\Arrow-Down-Down")
  b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  b:SetScript("OnClick", onClick)
  return b
end
local function buildSmart(page)
  local F
  -- largeur des colonnes et nombre de lignes : l'onglet a plus de place que la fenêtre
  local K = page and { lw = 412, rw = 416, h = 512, ml = 15, il = 14, tx = 256, ty = -56, dx = 320 } or { lw = 312, rw = 316, h = 420, ml = 12, il = 11, tx = 156, ty = -66, dx = 188 }
  if page then
    F = CreateFrame("Frame", "CompagnonForeverMySmart", page); F:SetAllPoints()
  else
    F = CreateFrame("Frame", "CompagnonForeverSmart", UIParent); CF.escape("CompagnonForeverSmart"); F:SetSize(660, 540); F:SetFrameStrata("DIALOG"); F:SetPoint("CENTER", 0, 10)
    F:EnableMouse(true); F:SetMovable(true); F:RegisterForDrag("LeftButton"); F:SetClampedToScreen(true)
    F:SetScript("OnDragStart", F.StartMoving); F:SetScript("OnDragStop", F.StopMovingOrSizing)
    panel(F, "window")
  end
    F.st = {}
    F.title = text(F, 14, C.gold, TITLE7); F.title:SetPoint("TOPLEFT", 14, -12)
    F.sub = text(F, 10, C.muted); F.sub:SetPoint("TOPLEFT", 14, -32); F.sub:SetWidth(page and 480 or 330); F.sub:SetWordWrap(true)
    if page then CF._dup[#CF._dup + 1] = { F.title, F.sub, 14, -32, -18 } end
    local close = CreateFrame("Button", nil, F); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    closeSkin(close, 16); close:SetScript("OnClick", function() F:Hide() end)
    if page then close:Hide() end
    F.raidB = {}
    for i, k in ipairs(G.RAID_ORDER) do
      local b = skinButton(F, page and 116 or 92, page and 30 or 22, RAID_SHORT2[k] or k, function() UI.saveSmart(F); F.st.raid = k; F.st.note = nil; UI.loadSmart(F); UI.fillSmart(F) end, page and 12 or 10, page and TITLE7 or nil)
      b:SetPoint("TOPRIGHT", (page and -10 or -34) - (3 - i) * (page and 118 or 94), -10); b.k = k; F.raidB[i] = b
    end
    -- à gauche : la liste classée
    F.left = card(F, Tr"Ma liste"); F.left:SetPoint("TOPLEFT", page and 10 or 12, K.ty); F.left:SetSize(K.lw, K.h)
    F.ml = rows(F.left, K.ml, 30, K.lw - 16, function(r)
      r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(36)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 42, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 72, -2); r.t:SetWidth(K.tx)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 72, -16); r.s:SetWidth(K.tx)
      r.upB = arrowButton(r, true, function() UI.moveSmart(F, r.x.i, -1) end); r.upB:SetPoint("RIGHT", -46, 0)
      r.dnB = arrowButton(r, false, function() UI.moveSmart(F, r.x.i, 1) end); r.dnB:SetPoint("RIGHT", -24, 0)
      r.del = skinButton(r, 20, 20, "×", function() UI.removeSmart(F, r.x.i) end, 12); r.del:SetPoint("RIGHT", -2, 0)
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. Tr"Flèches : monter ou descendre · Maj+clic sur la flèche du haut : passer en SR1|r", 1, 1, 1, true); GameTooltip:Show() end
    end)
    F.ml.f:SetPoint("TOPLEFT", 8, -28)
    F.empty = text(F.left, 11, C.muted); F.empty:SetPoint("TOP", 0, -120); F.empty:SetWidth(270); F.empty:SetWordWrap(true); F.empty:SetJustifyH("CENTER")
    -- à droite : les pièces du raid, avec recherche
    F.right = card(F, Tr"Pièces du raid"); F.right:SetPoint("TOPLEFT", F.left, "TOPRIGHT", 8, 0); F.right:SetSize(K.rw, K.h)
    local sb = CreateFrame("Frame", nil, F.right); sb:SetPoint("TOPLEFT", 8, -26); sb:SetSize(K.rw - 126, 22); panel(sb, "input")
    local eb = CreateFrame("EditBox", nil, sb); eb:SetPoint("TOPLEFT", 6, -1); eb:SetPoint("BOTTOMRIGHT", -6, 1)
    setFont(eb, "body", 11); ink(eb, C.ink); eb:SetAutoFocus(false)
    eb.ph = text(sb, 11, C.muted); eb.ph:SetPoint("LEFT", 7, 0); eb.ph:SetText(Tr"Rechercher : pièce ou boss")
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end); eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnTextChanged", function(self) if (self:GetText() or "") == "" then self.ph:Show() else self.ph:Hide() end; F.il.off = 0; UI.fillSmart(F) end)
    F.search = eb
    F.mineB = skinButton(F.right, 52, 22, Tr"Ma spé", function() F.st.all = false; UI.fillSmart(F) end, 10); F.mineB.tip = Tr"Les pièces de votre liste BiS, puis les autres BiS (wowtbc.gg et ConquestCapped) et les pièces intéressantes pour votre spé 1. « Toutes » montre le reste du raid."; F.mineB:SetPoint("LEFT", sb, "RIGHT", 4, 0)
    F.allB = skinButton(F.right, 52, 22, Tr"Toutes", function() F.st.all = true; UI.fillSmart(F) end, 10); F.allB:SetPoint("LEFT", F.mineB, "RIGHT", 2, 0)
    F.base = skinButton(F.right, 190, 20, "", function() CF.char.srSites = UI.srMine() or nil; UI.fillSmart(F) end, 10); F.base:SetPoint("TOPRIGHT", -8, -3)
    F.base.tip = Tr"Les propositions mettent d'abord les pièces de la liste phase 1 choisie dans « Ma liste BiS », puis les autres BiS de wowtbc.gg et ConquestCapped, puis les pièces intéressantes. Clic : passer de votre liste aux deux sites seuls, et inversement."
    F.il = rows(F.right, K.il, 30, K.rw - 16, function(r)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 2, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 30, -2); r.t:SetWidth(K.dx)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 30, -16); r.s:SetWidth(K.dx)
      r.d = text(r, 10, C.ink); r.d:SetPoint("RIGHT", -6, 0); r.d:SetJustifyH("RIGHT")
      r.add = skinButton(r, 66, 20, Tr"+ Ajouter", function() UI.addSmart(F, r.x.id) end, 10); r.add:SetPoint("RIGHT", -4, 0)
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.x.id); local su, _, wish, wl = UI.srSuits(); local sv = not F.st.pug and CF.opt.suits(CF.mainSpec())[self.x.id]; GameTooltip:AddLine(" "); if not F.st.pug and wish[self.x.id] and su then GameTooltip:AddLine(Tr"Dans votre liste BiS : " .. CF.listName(wl), 0.5, 1, 0.6) end; if sv then GameTooltip:AddLine(CF.opt.SUIT_SRC[sv], sv == 4 and 0.8 or 0.5, sv == 4 and 0.85 or 0.9, sv == 4 and 0.9 or 0.6) end; GameTooltip:AddLine(MUTED .. Tr"« + Ajouter » : la mettre dans votre liste|r", 1, 1, 1); GameTooltip:Show() end
      r:SetScript("OnClick", function(self) UI.addSmart(F, self.x.id) end)
    end)
    F.il.f:SetPoint("TOPLEFT", 8, -54)
    F.auto = skinButton(F, 230, 28, Tr"Me proposer une liste", function() UI.proposeSmart(F) end, 11, TITLE7); F.auto:SetPoint("BOTTOMLEFT", page and 10 or 14, page and 12 or 14)
    F.auto.tip = Tr"Ajoute les pièces de votre liste BiS qui tombent dans ce raid, puis les autres BiS (wowtbc.gg et ConquestCapped), puis les autres pièces intéressantes pour votre spé, jusqu'à la limite. Celles qui vous apportent le plus passent en premier. Ce que vous avez déjà choisi reste en haut."
    -- listes remplies par une ancienne version : enlever d'un coup ce qui n'est dans aucune liste BiS (un second clic confirme)
    F.clean = skinButton(F, 220, 28, "", function(self)
      if frozen(F) then return end
      if not self.armed then self.armed = true; self:SetLabel(Tr"Cliquez encore pour confirmer"); self:Style("red"); return end
      self.armed = nil
      local keep, su = {}, (UI.srSuits()); for _, id in ipairs(F.st.ids) do if su[id] then keep[#keep + 1] = id end end
      F.st.ids = keep; F.st.note = nil; F.st.dirty = true; UI.fillSmart(F)
    end, 11); F.clean:SetPoint("BOTTOMRIGHT", -10, 12); F.clean:Hide()
    F.clean.tip = Tr"Enlève de votre liste les pièces qui ne sont ni BiS ni intéressantes pour votre spé 1. Vos autres choix gardent leur ordre."
    F.sortB = skinButton(F.left, 58, 20, Tr"Trier", function(self)
      if not self.armed then self.armed = true; self:SetLabel(Tr"Sûr ?"); self:Style("red"); C_Timer.After(5, function() if self.armed then self.armed = nil; self:SetLabel(Tr"Trier"); self:Style("dark") end end); return end
      self.armed = nil; self:SetLabel(Tr"Trier"); self:Style("dark"); UI.sortSmart(F)
    end, 10); F.sortB:SetPoint("TOPRIGHT", -8, -5); F.sortB:Hide()
    F.sortB.tip = Tr"Remet votre liste dans l'ordre conseillé : les pièces BiS qui vous apportent le plus en premier. Un second clic confirme."
    F.done = skinButton(F, 110, 28, Tr"Terminé", function() F:Hide() end, 12, TITLE7); F.done:SetPoint("BOTTOMRIGHT", -14, 14)
    if page then F.done:Hide() end
    F.state = text(F, 11, C.muted); F.state:SetPoint("BOTTOMLEFT", page and 252 or 14, 20); F.state:SetWidth(page and 580 or 270)
    F:SetScript("OnHide", function() UI.saveSmart(F) end)
  return F
end
-- la mienne : l'onglet « Mes Smart SR » ; celle d'un PU : une fenêtre
function UI.openSmart(raid, pugName)
  if not pugName then
    CF.showTab(5)
    if raid and mineF.st.raid ~= raid then UI.saveSmart(mineF); mineF.st.raid = raid; UI.loadSmart(mineF); UI.fillSmart(mineF) end
    return
  end
  if not G.canLead() then return end
  if not smartF then smartF = buildSmart() end
  local F = smartF
  UI.saveSmart(F)
  F.st = { raid = raid or G.currentRaid() or "hyjal", pug = pugName, all = true }
  UI.loadSmart(F); F.search:SetText(""); UI.fillSmart(F); F:Show()
end
function UI.buildMySmart(page) mineF = buildSmart(page) end
function UI.refreshMySmart()
  local F = mineF
  if not F.st.raid then local e = G.selected(); F.st.raid = G.currentRaid() or (e and e.raid) or "hyjal"; UI.loadSmart(F); F.search:SetText("") end
  if not F.st.dirty then UI.loadSmart(F) end
  UI.fillSmart(F)
end
if hooksecurefunc and (ChatEdit_InsertLink or (ChatFrameUtil and ChatFrameUtil.InsertLink)) then
  local function hook(f) if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", f) else hooksecurefunc(ChatFrameUtil, "InsertLink", f) end end
  hook(function(link)
    local id = link and tonumber(string.match(link, "item:(%d+)")); if not id then return end
    for _, F in ipairs({ smartF or false, mineF or false }) do
      if F and F:IsVisible() and F.search:HasFocus() and G.RAIDS[F.st.raid].set[id] then UI.addSmart(F, id) end
    end
  end)
end
function UI.loadSmart(F)
  local st = F.st
  local src = st.pug and (CF.smart.listOf(st.raid, st.pug) or {}) or CF.smart.mine(st.raid).ids
  st.ids = {}; for _, id in ipairs(src) do st.ids[#st.ids + 1] = id end
  st.dirty = false
end
function UI.saveSmart(F, force)
  local st = F and F.st; if not st or not st.ids then return end
  if not st.dirty and not force then return end
  if not st.pug and CF.smart.locked(st.raid) then UI.loadSmart(F); if F:IsShown() then UI.fillSmart(F) end return end
  local ids = {}; for _, id in ipairs(st.ids) do ids[#ids + 1] = id end
  if st.pug then CF.smart.setPug(st.raid, st.pug, ids) else CF.smart.setMine(st.raid, ids) end
  st.dirty = false
  if F:IsShown() then UI.fillSmart(F) end
end
function frozen(F)
  if F.st.pug or not CF.smart.locked(F.st.raid) then return false end
  print(GOLD .. Tr"Compagnon Forever|r : les Smart SR sont verrouillées pendant le raid."); return true
end
function UI.addSmart(F, id)
  local st = F.st
  if frozen(F) then return end
  for _, x in ipairs(st.ids) do if x == id then return end end
  if st.full then print(GOLD .. Tr"Compagnon Forever|r : " .. CF.smart.room(st.raid, st.pug) .. Tr" pièces au maximum" .. (st.pug and Tr" pour ce joueur" or Tr" pour ce raid") .. Tr". Retirez-en une avant d'en ajouter."); return end
  st.ids[#st.ids + 1] = id; st.dirty = true; UI.fillSmart(F)
end
function UI.removeSmart(F, i) if frozen(F) then return end; F.st.note = nil; table.remove(F.st.ids, i); F.st.dirty = true; UI.fillSmart(F) end
function UI.moveSmart(F, i, d)
  if frozen(F) then return end
  local l = F.st.ids
  if d < 0 and IsShiftKeyDown() then local id = table.remove(l, i); table.insert(l, 1, id)
  else local j = i + d; if j < 1 or j > #l then return end; l[i], l[j] = l[j], l[i] end
  F.st.dirty = true; UI.fillSmart(F)
end
function UI.fillSmart(F)
  local st = F.st; local R = G.RAIDS[st.raid]; if not R then return end
  for _, b in ipairs(F.raidB) do b:Style(b.k == st.raid and "ribbon" or "dark") end
  F.title:SetText(up(st.pug and (Tr"Smart SR de " .. CF.short(st.pug)) or Tr"Ma liste Smart SR"))
  F.sub:SetText(Tr"Ajoutez des pièces à droite, puis montez en haut celle que vous voulez le plus (SR1).")
  F.left.title:SetText(up(st.pug and Tr"Sa liste" or Tr"Ma liste") .. "  " .. #st.ids)
  -- liste : rangs comme au butin (une pièce obtenue avant la soirée en cours ne compte plus)
  local name = st.pug or CF.me()
  local rows_, rank, rankOf = {}, 0, {}
  local max, room = CF.smart.limit(st.raid, st.pug), CF.smart.room(st.raid, st.pug)
  for i, id in ipairs(st.ids) do
    local got = CF.smart.gotAt(name, id)
    local old = got and got < time() - 12 * 3600
    if not old then rank = rank + 1 end
    local over = not old and rank > max
    rankOf[id] = old and "" or (over and Tr"réserve" or ("SR" .. rank))
    rows_[#rows_ + 1] = { i = i, id = id, rank = (not old and not over) and rank or nil, over = over, pos = rank, got = got }
  end
  st.full = rank >= room
  local lk = not st.pug and CF.smart.locked(st.raid) or nil
  F.left.title:SetText(up(st.pug and Tr"Sa liste" or Tr"Ma liste") .. "  " .. math.min(rank, max) .. " / " .. max .. (rank > max and (MUTED .. "  +  " .. rank - max .. Tr" en réserve|r") or ""))
  local su, _, wish, wl = {}, nil, {}, nil; if not st.pug and D.opt[CF.mainSpec()] then su, _, wish, wl = UI.srSuits() end
  local mySuits = not st.pug and D.opt[CF.mainSpec()] and su
  F.ml:set(rows_, function(r, x)
    for _, b in ipairs({ r.upB, r.dnB, r.del }) do if lk then b:Hide() else b:Show() end end
    r.k:SetText(x.rank and ("SR" .. x.rank) or x.over and (MUTED .. x.pos .. "|r") or "")
    r.box:SetItem(x.id); r.box:SetAlpha(x.over and 0.55 or 1)
    r.t:SetText(((x.got or x.over) and MUTED or qcol(x.id)) .. CF.itemName(x.id) .. "|r")
    r.s:SetText(x.over and not x.got and (MUTED .. Tr"en réserve|r  ·  " .. (CF.itemSource(x.id):gsub("^[^,]*, ", ""))) or x.got and (GREEN .. Tr"obtenue le " .. date(Tr"%d/%m", x.got) .. "|r" .. MUTED .. (x.rank and Tr" · garde son rang ce soir" or Tr" · ne compte plus") .. "|r") or (mySuits and not mySuits[x.id] and (WARN .. Tr"pas pour votre spé 1|r  ·  ") or "") .. (CF.itemSource(x.id):gsub("^[^,]*, ", "")))
  end)
  F.empty:SetText(lk and Tr"Votre liste est vide et les Smart SR sont verrouillées.\n\nDemandez à un officier de les rouvrir." or st.pug and Tr"Ajoutez ses pièces à droite, dans l'ordre qu'il vous a donné." or Tr"Votre liste est vide.\n\nLe plus simple : l'addon y met vos pièces BiS, puis les autres pièces utiles à votre spé, et vous changez ce que vous voulez.")
  if #st.ids == 0 then F.empty:Show() else F.empty:Hide() end
  -- pièces du raid
  local inList = {}; for i, id in ipairs(st.ids) do inList[id] = i end
  local q = UI.norm(F.search:GetText() or "")
  local suits = su
  local items = {}
  for _, id in ipairs(R.ids) do
    local keep = st.all or st.pug or suits[id]
    if keep and q ~= "" then
      local it = D.items[id]; local src = CF.itemSource(id)
      local enc = ""; for npc, n2 in pairs(UI.ENCOUNTER) do if string.find(src, Tr(npc), 1, true) then enc = n2 end end
      keep = string.find(UI.norm(CF.itemName(id)), q, 1, true) or string.find(UI.norm(it and it[2] or ""), q, 1, true) or string.find(UI.norm(src), q, 1, true) or string.find(UI.norm(enc), q, 1, true)
    end
    if keep then items[#items + 1] = { id = id, src = CF.itemSource(id), inList = inList[id], bis = suits[id] and suits[id] < 4 or false, mine = wish[id] ~= nil } end
  end
  table.sort(items, function(a, b) if a.mine ~= b.mine then return a.mine end if a.bis ~= b.bis then return a.bis end if a.src ~= b.src then return a.src < b.src end return CF.itemName(a.id) < CF.itemName(b.id) end)
  F.mineB:Style((st.all or st.pug) and "dark" or "ribbon"); F.allB:Style((st.all or st.pug) and "ribbon" or "dark")
  if st.pug then F.mineB:Hide() else F.mineB:Show() end
  F.right.title:SetText(up(Tr"Pièces du raid") .. "  " .. #items)
  if st.pug then F.base:Hide() else F.base:Show(); F.base:SetLabel(Tr"D'après : " .. (UI.srMine() and wl and CF.listName(wl) or Tr"les deux sites")) end
  F.il:set(items, function(r, x)
    r.box:SetItem(x.id)
    r.t:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
    r.s:SetText((x.mine and (GREEN .. Tr"Ma liste|r  ·  ") or x.bis and (GOLD .. "BiS|r  ·  ") or "") .. (x.src:gsub("^[^,]*, ", "")))
    if x.inList then r.add:Hide(); r.d:SetText(GOLD .. rankOf[x.id] .. "|r") elseif st.full or lk then r.add:Hide(); r.d:SetText("") else r.add:Show(); r.d:SetText("") end
  end)
  F.done:Style("plate")
  local outN = 0; if mySuits and next(mySuits) and not lk and F == mineF then for _, id in ipairs(st.ids) do if not mySuits[id] then outN = outN + 1 end end end
  if F == mineF and #st.ids > 1 and not lk then F.sortB:Show() else F.sortB:Hide() end
  if outN > 0 then
    if F.clean.n ~= outN or F.clean.raid ~= st.raid then F.clean.armed = nil; F.clean.n, F.clean.raid = outN, st.raid end
    if not F.clean.armed then F.clean:SetLabel(Tr"Retirer " .. outN .. (outN > 1 and Tr" pièces" or Tr" pièce") .. Tr" hors spé"); F.clean:Style("dark") end
    F.clean:Show()
  else F.clean.armed = nil; F.clean:Hide() end
  if st.pug or lk then F.auto:Hide() else F.auto:Show()
    -- liste vide : le bouton est au milieu de la liste ; sinon en bas
    F.auto:ClearAllPoints()
    if #st.ids == 0 then F.auto:SetSize(260, 38); F.auto:SetPoint("TOP", F.left, "TOP", 0, -230) else F.auto:SetSize(230, 28); F.auto:SetPoint("BOTTOMLEFT", 10, 12) end
    F.auto:Style(#st.ids == 0 and "plate" or "dark"); F.auto:SetLabel(rank == 0 and (Tr"Me proposer jusqu'à " .. room .. Tr" pièces") or (Tr"Compléter jusqu'à " .. room .. Tr" pièces")); F.auto:SetAlpha(st.full and 0.4 or 1) end
  F.state:ClearAllPoints(); F.state:SetPoint("BOTTOMLEFT", lk and 12 or F == mineF and 252 or 14, 20)
  local msg = (#st.ids == 0 and st.note and not lk) and (GOLD .. st.note .. "|r") or lk and (GOLD .. Tr"Verrouillée depuis " .. hm(lk) .. Tr" : le raid a commencé. Un officier peut rouvrir les listes.|r") or #st.ids == 0 and "" or rank > max and (GOLD .. (max > 1 and string.format(Tr"Les %d premières comptent, la suite est en réserve.|r", max) or Tr"La première compte, la suite est en réserve.|r")) or st.full and (GOLD .. Tr"Liste complète : " .. max .. Tr" pièces au maximum|r") or st.note and (GOLD .. st.note .. "|r") or (GREEN .. CHECK .. Tr" Enregistré automatiquement|r")
  F.state:SetText(msg .. ((F == mineF and #st.ids > 0 and not lk and not CF.smart.shown(st.raid)) and (MUTED .. Tr"  Votre liste reste cachée aux autres jusqu'au début du raid.|r") or ""))
  -- sauvegarde automatique, une seconde après le dernier changement
  if st.dirty and not st.saving then
    st.saving = true
    C_Timer.After(1, function() st.saving = false; if F.st == st then UI.saveSmart(F) end end)
  end
end
-- Pièces de ce raid pour ma spé 1, sans celles que j'ai déjà : ma liste BiS, puis les BiS de wowtbc.gg et ConquestCapped, puis les intéressantes,
-- de la meilleure à la moins bonne selon wowtbc.gg, sauf si elles n'améliorent pas ce que je porte.
-- Ordre : de celle qui m'apporte le plus à celle qui m'apporte le moins ; la deuxième d'un même emplacement compte moins.
-- Ce qui convient à ma spé 1 : O.suits, et les pièces de ma liste BiS (wish), sauf si le joueur préfère les deux sites seuls
function UI.srMine() return CF.char and CF.char.srSites ~= true end
function UI.srSuits()
  local su, gap = CF.opt.suits(CF.mainSpec()); if not UI.srMine() then return su, gap, {} end
  local wish, list = CF.raidWish(); local m = {}; for id, v in pairs(su) do m[id] = v end
  for id in pairs(wish) do m[id] = m[id] or 5 end
  return m, gap, wish, list
end
function UI.smartRanking(raid)
  local O, R, spec = CF.opt, G.RAIDS[raid], CF.mainSpec()
  if not D.opt[spec] then return {} end
  local slots, worn, th = mySlotsOf(spec), O.worn(spec), (O.talentHit(spec)); local suits, gap, wish = UI.srSuits()
  local base = O.score(spec, worn, th)
  local by, list = {}, {}
  for _, id in ipairs(R.ids) do
    if suits[id] and not CF.ownState(id) and not CF.smart.gotAt(CF.me(), id) then
      local best, group
      for _, slot in ipairs(slots[id] or { wish[id] }) do
        if not (slot == "offhand" and O.isTwo(worn.weapon)) then
          local keep = worn[slot]; worn[slot] = id
          local g = O.score(spec, worn, th) - base; worn[slot] = keep
          if not best or g > best then best, group = g, (slot:gsub("%d$", "")) end
        end
      end
      local mine = wish[id] ~= nil; local extra = suits[id] == 4 and not mine
      local x = { id = id, g = best or 0, both = suits[id] == 3 and 1 or 0, mine = mine, extra = extra, gap = gap[id] or 0, group = group or "autre" }
      if not (extra and best and best <= 0) then
        list[#list + 1] = x; local k = (mine and "!" or extra and "+" or "") .. x.group; by[k] = by[k] or {}; table.insert(by[k], x)
      end
    end
  end
  local function better(a, b)
    if a.both ~= b.both then return a.both > b.both end
    if a.gap ~= b.gap then return a.gap > b.gap end
    if a.g ~= b.g then return a.g > b.g end
    return a.id < b.id
  end
  local top = 0
  for grp, l in pairs(by) do
    table.sort(l, better)
    local gn = grp:gsub("[%+!]", ""); local per = (gn == "ring" or gn == "trinket" or gn == "weapon") and 2 or 1
    for i, x in ipairs(l) do x.round = math.ceil(i / per); top = math.max(top, x.g) end
  end
  -- entre emplacements : le gain pour ce personnage d'abord (l'arme à distance d'un chasseur passe devant son arme de mêlée),
  -- avec un petit avantage aux pièces citées par les deux sites. La deuxième pièce d'un même emplacement ne sert que si l'on n'a pas
  -- eu la première : son gain compte pour 60 %, la troisième pour 36 %
  for _, x in ipairs(list) do x.key = (x.g > 0 and x.g * 0.6 ^ (x.round - 1) or x.g - 20 * (x.round - 1)) + (x.round == 1 and x.both * 0.12 * top or 0) end
  table.sort(list, function(a, b)
    if a.mine ~= b.mine then return a.mine end   -- ma liste BiS d'abord
    if a.extra ~= b.extra then return b.extra end
    if a.key ~= b.key then return a.key > b.key end
    return better(a, b)
  end)
  return list
end
-- remet ma liste dans l'ordre conseillé ; ce que l'addon ne conseille pas reste à la suite, dans l'ordre choisi
function UI.sortSmart(F)
  local st = F.st; if st.pug or frozen(F) then return end
  local pos = {}; for i, x in ipairs(UI.smartRanking(st.raid)) do pos[x.id] = i end
  local l = {}; for i, id in ipairs(st.ids) do l[i] = { id = id, i = i, p = pos[id] or 1000 } end
  table.sort(l, function(a, b) if a.p ~= b.p then return a.p < b.p end return a.i < b.i end)
  for i, x in ipairs(l) do st.ids[i] = x.id end
  st.dirty = true; UI.fillSmart(F)
end
-- remplit la liste jusqu'à la limite des officiers
function UI.proposeSmart(F)
  local st = F.st; if st.pug or st.full or frozen(F) then return end
  local have = {}; for _, id in ipairs(st.ids) do have[id] = true end
  local name, n, max, added = CF.me(), 0, CF.smart.room(st.raid), 0
  for _, id in ipairs(st.ids) do local t = CF.smart.gotAt(name, id); if not t or t >= time() - 12 * 3600 then n = n + 1 end end
  for _, x in ipairs(UI.smartRanking(st.raid)) do
    if n >= max then break end
    if not have[x.id] then n = n + 1; added = added + 1; st.ids[#st.ids + 1] = x.id; st.dirty = true end
  end
  st.note = added == 0 and Tr"Rien à ajouter : aucune autre pièce de ce raid ne vous est utile." or n < max and (n .. Tr" pièces : ce sont toutes les pièces utiles à votre spé dans ce raid.") or nil
  UI.fillSmart(F)
end

local comp
function UI.openComp()
  local e = G.selected(); if not e or not G.canLead() then return end
  if not comp then
    comp = CreateFrame("Frame", "CompagnonForeverComp", UIParent); CF.escape("CompagnonForeverComp"); comp:SetSize(340, 404); comp:SetFrameStrata("DIALOG"); comp:SetPoint("CENTER", 220, 20)
    comp:EnableMouse(true); comp:SetMovable(true); comp:RegisterForDrag("LeftButton"); comp:SetClampedToScreen(true)
    comp:SetScript("OnDragStart", comp.StartMoving); comp:SetScript("OnDragStop", comp.StopMovingOrSizing)
    panel(comp, "window")
    comp.title = text(comp, 13, C.gold, TITLE7); comp.title:SetPoint("TOPLEFT", 12, -12)
    comp.sub = text(comp, 10, C.muted); comp.sub:SetPoint("TOPLEFT", 12, -30); comp.sub:SetWidth(316); comp.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, comp); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    closeSkin(close, 16); close:SetScript("OnClick", function() comp:Hide() end)
    local head = CreateFrame("Frame", nil, comp); head:SetPoint("TOPLEFT", 10, -62); head:SetSize(320, 20); panel(head, "head")
    for _, h in ipairs({ { Tr"Classe", 6 }, { Tr"Retenus", 118 }, { Tr"Inscrits", 180 }, { Tr"Places", 252 } }) do local fs = text(head, 9, C.headInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(up(h[1])) end
    comp.rows = {}
    for i, cls in ipairs(G.CLASS_ORDER) do
      local r = CreateFrame("Frame", nil, comp); r:SetSize(320, 28); r:SetPoint("TOPLEFT", 10, -84 - (i - 1) * 29)
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); solid(r.bg, i % 2 == 0 and C.tile or C.tile2)
      r.n = text(r, 12, C.ink); r.n:SetPoint("LEFT", 6, 0)
      r.inn = text(r, 12, C.ink); r.inn:SetPoint("LEFT", 118, 0)
      r.sig = text(r, 12, C.muted); r.sig:SetPoint("LEFT", 180, 0)
      r.minus = skinButton(r, 22, 20, "-", function() local e2 = G.selected(); if not e2 then return end; local q = e2.quota and e2.quota[cls]; if q then G.setQuota(e2, cls, q > 0 and q - 1 or nil) end end, 12); r.minus:SetPoint("LEFT", 232, 0)
      r.q = text(r, 12, C.ink); r.q:SetPoint("LEFT", 258, 0); r.q:SetWidth(30); r.q:SetJustifyH("CENTER")
      r.plus = skinButton(r, 22, 20, "+", function() local e2 = G.selected(); if not e2 then return end; local q = e2.quota and e2.quota[cls]; G.setQuota(e2, cls, q and q + 1 or math.max(1, G.lineCounts(e2).cls[cls] or 0)) end, 12); r.plus:SetPoint("LEFT", 292, 0)
      r.minus.tip = Tr"Moins une place. Sous 0 : plus de limite pour la classe."; r.plus.tip = Tr"Une place de plus pour la classe (0 : classe fermée)."
      r.cls = cls; comp.rows[i] = r
    end
    comp.auto = skinButton(comp, 200, 26, Tr"Retenir automatiquement", function() G.autoFill(G.selected()) end, 11, TITLE7); comp.auto:SetPoint("BOTTOMLEFT", 12, 14)
    comp.auto.tip = Tr"Retient les inscrits Présent, puis En retard, puis Peut-être, par ordre d'inscription, dans les places par classe et la taille du raid. Les autres passent remplaçants."
    comp.clear = skinButton(comp, 106, 26, Tr"Tout effacer", function() local e2 = G.selected(); if not e2 then return end; for name in pairs(e2.lineup or {}) do G.setLine(e2, name, nil) end end, 10); comp.clear:SetPoint("LEFT", comp.auto, "RIGHT", 10, 0)
  end
  UI.fillComp(); comp:Show()
end
function UI.fillComp()
  if not comp then return end
  local e = G.selected(); if not e then comp:Hide(); return end
  local lc = G.lineCounts(e)
  comp.title:SetText(up(Tr"Composition · " .. G.raidName(e.raid)))
  comp.sub:SetText(dayLong(e.t) .. " · " .. lc.total .. " / " .. (G.SIZE[e.raid] or 40) .. Tr" retenus, " .. lc.bench .. Tr" remplaçant" .. (lc.bench > 1 and not CF.english and "s" or "") .. Tr". Places vides : pas de limite pour la classe.")
  for _, r in ipairs(comp.rows) do
    local q = e.quota and e.quota[r.cls]
    local n = lc.cls[r.cls] or 0
    r.n:SetText(classCol(r.cls) .. ((D.classes[r.cls] and D.classes[r.cls].n) or r.cls) .. "|r")
    r.inn:SetText((q and n > q) and (WARN .. n .. "|r") or ((q and n == q) and (GREEN .. n .. "|r") or tostring(n)))
    r.sig:SetText(tostring(lc.signed[r.cls] or 0))
    r.q:SetText(q and tostring(q) or (MUTED .. "-|r"))
  end
end

-- Petite fenêtre : une phrase et un à quatre boutons { { texte, style, fonction } }. Une seule à la fois, fermée par Échap.
local askF
function UI.ask(key, title, body, buttons)
  if not askF then
    askF = CreateFrame("Frame", "CompagnonForeverAsk", UIParent); CF.escape("CompagnonForeverAsk"); askF:SetSize(430, 132); askF:SetFrameStrata("DIALOG"); askF:SetPoint("TOP", 0, -150)
    askF:EnableMouse(true); askF:SetMovable(true); askF:RegisterForDrag("LeftButton"); askF:SetClampedToScreen(true)
    askF:SetScript("OnDragStart", askF.StartMoving); askF:SetScript("OnDragStop", askF.StopMovingOrSizing)
    panel(askF, "window"); askF.b = {}
    askF.title = text(askF, 15, C.gold, TITLE7); askF.title:SetPoint("TOPLEFT", 14, -12); askF.title:SetWidth(370)
    askF.body = text(askF, 12, C.ink); askF.body:SetPoint("TOPLEFT", 14, -38); askF.body:SetWidth(402); askF.body:SetHeight(44); askF.body:SetWordWrap(true); askF.body:SetSpacing(2)
    local close = CreateFrame("Button", nil, askF); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    closeSkin(close, 16); close:SetScript("OnClick", function() askF:Hide() end)
  end
  askF.key = key; askF.title:SetText(title); askF.body:SetText(body)
  local n = #buttons; local w = (402 - (n - 1) * 6) / n
  for i = 1, math.max(n, #askF.b) do
    local b, x = askF.b[i], buttons[i]
    if x and not b then b = skinButton(askF, 90, 28, "", function(self) askF:Hide(); self.fn() end, 12); askF.b[i] = b end
    if x then b:SetSize(w, 28); b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", 14 + (i - 1) * (w + 6), 12); b:SetLabel(x[1]); b:Style(x[2]); b.fn = x[3]; b:Show() elseif b then b:Hide() end
  end
  askF:Show(); askF:Raise()
end
function UI.asking(key) return askF and askF:IsShown() and (not key or askF.key == key) or false end
function UI.askClose(key) if UI.asking(key) then askF:Hide() end end

-- Menu déroulant (actions des officiers) : { { texte, fonction, danger } }
local actMenu
function UI.closeMenu() if actMenu then actMenu:Hide() end end
function UI.menu(anchor, items)
  if not actMenu then
    actMenu = CreateFrame("Frame", nil, anchor:GetParent()); actMenu:SetWidth(236); actMenu:SetFrameStrata("FULLSCREEN_DIALOG"); actMenu:EnableMouse(true)
    panel(actMenu, "pop"); actMenu.b = {}; actMenu:Hide()
    actMenu:SetScript("OnHide", function(s) s:Hide(); for _, b in ipairs(s.b) do b.armed = nil end end)   -- une suppression entamée ne reste pas armée
  end
  if actMenu:IsShown() then actMenu:Hide(); return end
  for i, it in ipairs(items) do
    local b = actMenu.b[i]
    if not b then
      b = skinButton(actMenu, 228, 26, "", function(self)
        -- une action qui efface demande un second clic
        if self.danger and not self.armed then self.armed = true; self:SetLabel(Tr"Cliquez encore pour confirmer"); return end
        actMenu:Hide(); self.fn()
      end, 11)
      b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 28); actMenu.b[i] = b
    end
    b.fn, b.danger, b.armed = it[2], it[3], nil
    b:SetLabel(it[1]); b:Style(it[3] and "red" or "dark"); b:Show()
  end
  for i = #items + 1, #actMenu.b do actMenu.b[i]:Hide() end
  actMenu:SetHeight(6 + #items * 28); actMenu:ClearAllPoints(); actMenu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2); actMenu:Show()
end
local function raidActions(e)
  local out, lead = {}, G.canLead()
  local function P(t) print(GOLD .. Tr"Compagnon Forever|r : " .. t) end
  if lead then
    out[#out + 1] = { Tr"Choisir les retenus et les places", function() UI.openComp() end }
    out[#out + 1] = { e.locked and Tr"Déverrouiller la composition" or Tr"Verrouiller la composition", function() G.setLocked(e, not e.locked) end }
    if G.isOpen(e) then out[#out + 1] = { Tr"Verrouiller les Smart SR maintenant", function() G.close(e) end }
    else out[#out + 1] = { Tr"Rouvrir les Smart SR", function() G.reopen(e) end } end
    out[#out + 1] = { Tr"Ajouter un joueur sans l'addon (PU)", function() UI.openPug() end }
    out[#out + 1] = { Tr"Annoncer le raid dans la discussion", function() G.announceEvent(e) end }
  end
  if G.canAnnounce() then out[#out + 1] = { Tr"Expliquer !sr au groupe", function() local ok, err = G.announcePug(); if not ok and err then P(err) end end } end
  if lead then
    out[#out + 1] = { Tr"Annoncer enchantements et toucher", function() UI.announcePrep(e) end }
    if IsInRaid() then out[#out + 1] = { Tr"Relever la présence maintenant", function() P(Tr"présence relevée (" .. G.snapshot(e.raid) .. Tr" joueurs).") end } end
    out[#out + 1] = { Tr"Limite de Smart SR et réglages", function() UI.openOptions() end }
    out[#out + 1] = { Tr"Supprimer ce raid", function() G.remove(e) end, true }
  end
  return out
end

-- réponse, Smart SR, enchantements et toucher : fait ou à faire
function UI.fillTodo(T, e)
  if not e or e.t < time() - 6 * 3600 or G.myStatus(e) == "no" or G.withdrew(e) then T:Hide(); return end
  local L, st = {}, G.myStatus(e)
  L[1] = { st ~= nil, Tr"Répondre au raid", stTag(st), Tr"Vos boutons de réponse sont à droite." }
  local n, max = #CF.smart.effective(e.raid, CF.me()), CF.smart.limit(e.raid)
  L[2] = { n > 0, Tr"Ma liste Smart SR", n .. " / " .. max, Tr"Clic : ouvrir votre liste pour ce raid.", function() UI.openSmart(e.raid) end }
  local ok, miss = pcall(G.missingEnchants, CF.mainSpec()); miss = ok and miss or {}
  local names = {}; for _, s in ipairs(miss) do for _, x in ipairs(D.slots) do if x[1] == s then names[#names + 1] = x[2] end end end
  L[3] = { #miss == 0, Tr"Enchantements", #miss == 0 and Tr"complets" or (#miss .. Tr" manquant" .. (#miss > 1 and not CF.english and "s" or "")), #miss == 0 and Tr"Toutes vos pièces portées sont enchantées." or (Tr"À enchanter : " .. table.concat(names, ", ") .. Tr". Clic : voir les enchantements conseillés."), function() CF.showTab(1) end }
  local _, hit, cap = string.match(CF.prepInfo and CF.prepInfo(CF.mainSpec()) or "", "^(%d+)%.(%-?%d+)%.(%d+)")
  hit, cap = tonumber(hit), tonumber(cap)
  if hit and cap and cap > 0 then L[4] = { hit / 10 >= cap, Tr"Toucher", fmt(hit / 10) .. " / " .. cap .. Tr" %", Tr"Avec vos pièces portées et vos talents. Clic : voir votre liste.", function() CF.showTab(1) end } end
  for i, r in ipairs(T.r) do
    local x = L[i]
    if x then r.m:SetText(x[1] and CHECK or (WARN .. "×|r")); r.k:SetText(x[2]); r.v:SetText(x[1] and (MUTED .. x[3]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "|r") or (WARN .. x[3]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "|r")); r.tip, r.go = x[4], x[5]; r:Show() else r:Hide() end
  end
  T:Show()
end

local ANSWER = CF.late{ yes = { "Présent", "green" }, late = { "En retard", "plate" }, maybe = { "Peut-être", "ribbon" }, no = { "Absent", "red" } }
local function buildSR(v)
  v.st = {}   -- choix du meneur pour un nouveau raid
  -- à gauche : les raids prévus
  v.listC = card(v, Tr"Raids prévus"); v.listC:SetPoint("TOPLEFT", 10, -8); v.listC:SetSize(300, 606)
  v.evl = rows(v.listC, 7, 46, 280, function(r)
    r.d = text(r, 13, C.ink); r.d:SetPoint("TOPLEFT", 10, -6)
    r.r = text(r, 11, C.muted); r.r:SetPoint("TOPLEFT", 10, -26); r.r:SetWidth(170)
    r.s = text(r, 11, C.ink); r.s:SetPoint("TOPRIGHT", -8, -7); r.s:SetJustifyH("RIGHT")
    r.n = text(r, 10, C.muted); r.n:SetPoint("TOPRIGHT", -8, -26); r.n:SetJustifyH("RIGHT")
    r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r:SetScript("OnClick", function(self) v.mode = nil; v.sub = nil; G.select(self.x.id) end)
  end)
  v.evl.f:SetPoint("TOPLEFT", 10, -30)
  v.noEv = text(v.listC, 11, C.muted); v.noEv:SetPoint("TOPLEFT", 12, -40); v.noEv:SetWidth(276); v.noEv:SetWordWrap(true); v.noEv:SetSpacing(2)
  v.newEv = skinButton(v.listC, 280, 34, Tr"Créer un raid", function() v.mode = v.mode ~= "new" and "new" or nil; UI.refresh("sr", v) end, 13, TITLE7)
  v.newEv:SetPoint("BOTTOMLEFT", 10, 40)
  v.why = text(v.listC, 10, C.muted); v.why:SetPoint("BOTTOMLEFT", 10, 38); v.why:SetWidth(280); v.why:SetWordWrap(true)
  v.calHint = text(v.listC, 10, C.muted); v.calHint:SetPoint("BOTTOMLEFT", 10, 8); v.calHint:SetWidth(280); v.calHint:SetWordWrap(true)
  v.calHint:SetText(Tr"Les événements de guilde du calendrier du jeu qui nomment un raid s'ajoutent tout seuls.")

  -- pense-bête : ce qu'il me reste à préparer pour le raid choisi
  v.todo = CreateFrame("Frame", nil, v.listC); v.todo:SetPoint("BOTTOMLEFT", 10, 88); v.todo:SetSize(280, 138)
  v.todo.t = text(v.todo, 11, C.gold, TITLE7); v.todo.t:SetPoint("TOPLEFT", 2, 0); v.todo.t:SetText(up(Tr"À préparer"))
  v.todo.r = {}
  for i = 1, 4 do
    local r = CreateFrame("Button", nil, v.todo); r:SetSize(280, 27); r:SetPoint("TOPLEFT", 0, -20 - (i - 1) * 28)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); solid(r.bg, C.tile)
    r.m = text(r, 13, C.ink); r.m:SetPoint("LEFT", 8, 0); r.k = text(r, 11, C.ink); r.k:SetPoint("LEFT", 28, 0); r.v = text(r, 11, C.ink); r.v:SetPoint("RIGHT", -8, 0); r.v:SetJustifyH("RIGHT")
    r:SetScript("OnEnter", function(self) solid(self.bg, C.tileH); if self.tip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(self.tip, 1, 1, 1, true); GameTooltip:Show() end end)
    r:SetScript("OnLeave", function(self) solid(self.bg, C.tile); GameTooltip_Hide() end)
    r:SetScript("OnClick", function(self) if self.go then self.go() end end)
    v.todo.r[i] = r
  end

  -- à droite : le raid choisi
  local R = CreateFrame("Frame", nil, v); R:SetPoint("TOPLEFT", 320, -8); R:SetPoint("BOTTOMRIGHT", -10, 10); v.det = R
  R.head = card(R); R.head:SetPoint("TOPLEFT"); R.head:SetPoint("TOPRIGHT"); R.head:SetHeight(174)
  R.title = text(R.head, 17, C.gold, TITLE7); R.title:SetPoint("TOPLEFT", 12, -11); R.title:SetWidth(390)
  R.when = text(R.head, 13, C.ink); R.when:SetPoint("TOPLEFT", 12, -36); R.when:SetWidth(390)
  R.by = text(R.head, 10, C.muted); R.by:SetPoint("TOPLEFT", 12, -56); R.by:SetWidth(500)
  R.manage = skinButton(R.head, 100, 28, Tr"Gérer" .. U.DOWN, function(self) local e = G.selected(); if e then UI.menu(self, raidActions(e)); actMenu.ev = e.id end end, 12, TITLE7); R.manage:SetPoint("TOPRIGHT", -10, -10)
  R.line = R.head:CreateTexture(nil, "ARTWORK"); solid(R.line, C.edge); R.line:SetHeight(1); R.line:SetPoint("TOPLEFT", 12, -74); R.line:SetPoint("TOPRIGHT", -12, -74)
  -- 1. ma réponse
  R.ask = text(R.head, 12, C.ink); R.ask:SetPoint("TOPLEFT", 12, -83); R.ask:SetWidth(500)
  R.signB = {}
  for i, k in ipairs(G.STATUS_ORDER) do
    local b = skinButton(R.head, 122, 32, ANSWER[k][1], function() G.sign(G.selected(), k) end, 13, TITLE7)
    b:SetPoint("TOPLEFT", 12 + (i - 1) * 126, -100); b.k = k; R.signB[i] = b
  end
  -- retirer mon inscription : un second clic confirme
  R.quit = skinButton(R.head, 158, 18, Tr"Retirer mon inscription", function(self)
    local e = G.selected(); if not e then return end
    if self.armed ~= e.id then
      self.armed = e.id; self:SetLabel(Tr"Confirmer le retrait"); self:Style("red")
      C_Timer.After(6, function() if self.armed == e.id then self.armed = nil; self:SetLabel(Tr"Retirer mon inscription"); self:Style("dark") end end)
    else self.armed = nil; G.unsign(e) end
  end, 10); R.quit:SetPoint("TOPRIGHT", -10, -78)
  R.quit.tip = Tr"Vous n'apparaissez plus dans les inscrits. Votre liste Smart SR est gardée."
  -- 2. mes Smart SR
  R.srT = text(R.head, 12, C.ink); R.srT:SetPoint("TOPLEFT", 12, -149); R.srT:SetWidth(330)
  R.srB = skinButton(R.head, 154, 26, Tr"Préparer ma liste", function() local e = G.selected(); if e then UI.openSmart(e.raid) end end, 11, TITLE7); R.srB:SetPoint("TOPRIGHT", -10, -142)
  -- vues du raid
  R.tabsF = CreateFrame("Frame", nil, R); R.tabsF:SetPoint("TOPLEFT", 0, -182); R.tabsF:SetSize(526, 26)
  R.tabB = {}
  for i, t in ipairs({ { "soiree", Tr"Inscrits" }, { "prep", Tr"Préparation" }, { "loot", Tr"Butin et présence" } }) do
    local b = skinButton(R.tabsF, 172, 26, up(t[2]), function() v.sub = t[1]; UI.refresh("sr", v) end, 11, TITLE7)
    b:SetPoint("TOPLEFT", (i - 1) * 177, 0); b.k = t[1]; R.tabB[i] = b
  end
  R.subs = {}
  for _, k in ipairs({ "soiree", "prep", "loot" }) do
    local f = CreateFrame("Frame", nil, R); f:SetPoint("TOPLEFT", 0, -214); f:SetPoint("BOTTOMRIGHT", 0, 0); R.subs[k] = f
  end
  -- inscrits : une seule liste, avec la réponse, la place dans le raid et les Smart SR de chacun
  local S = card(R.subs.soiree); S:SetPoint("TOPLEFT"); S:SetPoint("BOTTOMRIGHT"); R.who = S
  R.comp = text(S, 11, C.ink); R.comp:SetPoint("TOPLEFT", 10, -10); R.comp:SetWidth(380)
  R.byItem = skinButton(S, 124, 22, Tr"Voir les Smart SR", function() local e = G.selected(); if e then UI.openBoard({ event = e }) end end, 10); R.byItem:SetPoint("TOPRIGHT", -8, -6)
  R.byItem.tip = Tr"La liste de chaque joueur. Vous pouvez aussi cliquer sur un nom ci-dessous."
  local head = CreateFrame("Frame", nil, S); head:SetPoint("TOPLEFT", 8, -34); head:SetSize(510, 20); panel(head, "head")
  R.th = {}
  for i, h in ipairs({ { Tr"Joueur", 8 }, { Tr"Spé", 156 }, { Tr"Réponse", 262 }, { Tr"Place", 336 }, { "Smart SR", 432 } }) do local fs = text(head, 9, C.headInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(up(h[1])); R.th[i] = fs end
  R.wl = rows(S, 12, 25, 510, function(r)
    r.n = text(r, 12, C.ink); r.n:SetPoint("LEFT", 8, 0); r.n:SetWidth(144)
    r.sp = text(r, 11, C.muted); r.sp:SetPoint("LEFT", 156, 0); r.sp:SetWidth(102)
    r.s = text(r, 11, C.ink); r.s:SetPoint("LEFT", 262, 0); r.s:SetWidth(72)
    r.pl = text(r, 11, C.ink); r.pl:SetPoint("LEFT", 336, 0); r.pl:SetWidth(88)
    r.pb = skinButton(r, 84, 21, "", function(self)
      local x = r.x; if not x or not G.canLead() then return end
      local e = G.selected(); local st = G.lineState(e, x.name)
      G.setLine(e, x.name, st == nil and "in" or (st == "in" and "bench" or nil))
    end, 10)
    r.pb:SetPoint("LEFT", 334, 0); r.pb.tip = Tr"Clic : retenu, puis remplaçant, puis sans place."
    r.c = text(r, 11, C.ink); r.c:SetPoint("LEFT", 432, 0); r.c:SetWidth(56)
    r.x2 = skinButton(r, 20, 20, "×", function(self)
      if self.armed == r.x.name then self.armed = nil; G.proxyRemove(G.selected(), r.x.name) else self.armed = r.x.name; self:Style("red"); print(GOLD .. Tr"Compagnon Forever|r : cliquez encore sur × pour retirer " .. short(r.x.name) .. Tr" du raid.") end
    end, 12); r.x2:SetPoint("RIGHT", -2, 0)
    r.tip = function(self)
      local e, re = G.selected(), CF.roster()[short(self.x.name)]
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(short(self.x.name) .. (G.isPug(e, self.x.name) and Tr"  (PU, sans l'addon)" or ""))
      if self.x.spec then GameTooltip:AddLine(CF.specShort(self.x.spec) .. (re and re.s2 and (MUTED .. Tr"  ·  spé 2 : " .. CF.specShort(re.s2) .. "|r") or ""), 1, 1, 1) end
      GameTooltip:AddLine(MUTED .. Tr"Clic : voir sa liste Smart SR.|r", 1, 1, 1, true); GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self) UI.openBoard({ event = G.selected(), player = self.x.name }) end)
  end)
  R.wl.f:SetPoint("TOPLEFT", 8, -56)
  R.wE = text(S, 12, C.muted); R.wE:SetPoint("TOP", 0, -130); R.wE:SetText(Tr"Personne n'a encore répondu.")
  R.none = text(R, 13, C.muted); R.none:SetPoint("TOP", 0, -160); R.none:SetWidth(460); R.none:SetWordWrap(true); R.none:SetJustifyH("CENTER")
  UI.buildPrep(R.subs.prep); UI.buildLoot(R.subs.loot)

  -- à droite : création d'un raid (officiers)
  local N = card(v, Tr"Créer un raid"); N:SetPoint("TOPLEFT", 320, -8); N:SetPoint("TOPRIGHT", -10, -8); N:SetHeight(330); v.newC = N
  label(N, Tr"1. Quel raid ?", 14, -36)
  N.raidB = {}
  for i, k in ipairs(G.RAID_ORDER) do
    local b = skinButton(N, 162, 30, RAID_SHORT[k] or k, function() v.st.raid = k; UI.refresh("sr", v) end, 12, TITLE7); b:SetPoint("TOPLEFT", 14 + (i - 1) * 168, -52); b.k = k; N.raidB[i] = b
  end
  label(N, Tr"2. Quel jour ?", 14, -98)
  N.dayB = {}
  for i = 0, 13 do
    local b = skinButton(N, 68, 28, "", function() v.st.day = i; UI.refresh("sr", v) end, 11); b:SetPoint("TOPLEFT", 14 + (i % 7) * 71.5, -114 - math.floor(i / 7) * 32); b.d = i; N.dayB[i + 1] = b
  end
  label(N, Tr"3. Heure du premier combat", 14, -190)
  N.hm = skinButton(N, 34, 30, "-", function() v.st.min = ((v.st.min or 1245) - 15) % 1440; UI.refresh("sr", v) end, 14); N.hm:SetPoint("TOPLEFT", 14, -206)
  N.hour = text(N, 16, C.gold, TITLE7); N.hour:SetPoint("TOPLEFT", 56, -213); N.hour:SetWidth(90); N.hour:SetJustifyH("CENTER")
  N.hp = skinButton(N, 34, 30, "+", function() v.st.min = ((v.st.min or 1245) + 15) % 1440; UI.refresh("sr", v) end, 14); N.hp:SetPoint("TOPLEFT", 154, -206)
  N.info = text(N, 11, C.muted); N.info:SetPoint("TOPLEFT", 14, -250); N.info:SetWidth(498); N.info:SetWordWrap(true)
  N.ok = skinButton(N, 220, 34, Tr"Créer le raid", function()
    local d = date("*t", time() + (v.st.day or 0) * 86400)
    local m = v.st.min or 1245
    local t = time({ year = d.year, month = d.month, day = d.day, hour = math.floor(m / 60), min = m % 60 })
    G.create(v.st.raid or G.currentRaid() or "hyjal", t, 1, 0)
    v.mode = nil; UI.refresh("sr", v)
  end, 13, TITLE7)
  N.ok:SetPoint("BOTTOMLEFT", 14, 14)
  N.cancel = skinButton(N, 100, 34, Tr"Annuler", function() v.mode = nil; UI.refresh("sr", v) end, 12); N.cancel:SetPoint("LEFT", N.ok, "RIGHT", 8, 0)
end

-- la fenêtre des SR suit les changements, même si la fenêtre principale est fermée
local optF
function UI.changed()
  if comp and comp:IsShown() then UI.fillComp() end
  if board and board:IsShown() then UI.fillBoard() end
  if optF and optF:IsShown() then UI.fillOptions() end
  for _, F in ipairs({ smartF or false, mineF or false }) do
    if F and F:IsVisible() and F.st.raid and not F.st.dirty then UI.loadSmart(F); UI.fillSmart(F) end
  end
end

-------------------------------------------------------------------------------
-- Options : mes réglages (tout le monde), limite de Smart SR (officiers), grades qui gèrent (maître de guilde)
-------------------------------------------------------------------------------
function UI.openOptions()
  if optF and optF:IsShown() then optF:Hide(); return end
  if not optF then
    optF = U.window("CompagnonForeverOptions", 420, 680, Tr"Options")
    optF:SetFrameStrata("DIALOG"); optF:SetPoint("CENTER", 0, 30)
    -- apparence : un aperçu par thème, appliqué dès le clic
    local X = card(optF, Tr"Apparence"); X:SetPoint("TOPLEFT", 12, -44); X:SetSize(396, 131)
    optF.th = {}
    for i, id in ipairs(CF.THEMES) do
      local b = CreateFrame("Button", nil, X); b:SetSize(120, 78); b:SetPoint("TOPLEFT", 10 + (i - 1) * 128, -28); b.id = id
      b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetPoint("TOPLEFT", -2, 2); b.ring:SetPoint("BOTTOMRIGHT", 2, -2); solid(b.ring, C.gold)
      b.im = b:CreateTexture(nil, "ARTWORK"); b.im:SetAllPoints(); b.im:SetTexture(U.MEDIA .. "theme_" .. id)
      b.n = text(X, 11, C.ink); b.n:SetPoint("TOP", b, "BOTTOM", 0, -5); b.n:SetText(CF.themeName(id))
      b:SetScript("OnClick", function() CF.setTheme(id); UI.fillOptions() end)
      b:SetScript("OnEnter", function(self) if CF.theme() ~= id then self.ring:SetAlpha(0.45) end end); b:SetScript("OnLeave", function() UI.fillOptions() end)
      optF.th[i] = b
    end
    -- mes réglages
    local A = card(optF, Tr"Mes réglages"); A:SetPoint("TOPLEFT", 12, -183); A:SetSize(396, 170)
    optF.tog = {}
    for i, o in ipairs({
      { Tr"Ouvrir seule la fenêtre du butin (officiers, maître du butin)", function() return CF.db.lootFrame ~= false end, function() if CF.db.lootFrame == false then CF.db.lootFrame = nil else CF.db.lootFrame = false end end },
      { Tr"Afficher les besoins BiS dans les infobulles des objets", function() return CF.db.tooltip ~= false end, function() CF.db.tooltip = CF.db.tooltip == false end },
      { Tr"Afficher le bouton de la minicarte", function() return not (CF.db.minimap and CF.db.minimap.hide) end, function() CF.toggleMinimap() end },
      { Tr"Animations (portrait du Moderne, reflet doré)", CF.animOn, function() CF.db.noAnim = CF.animOn() or nil; CF.animate() end },
    }) do
      local l = text(A, 11, C.ink); l:SetPoint("TOPLEFT", 10, -33 - (i - 1) * 27); l:SetWidth(314); l:SetText(o[1])
      local b = skinButton(A, 54, 20, "", function() o[3](); UI.fillOptions() end, 11); b:SetPoint("TOPRIGHT", -10, -29 - (i - 1) * 27)
      b.get = o[2]; optF.tog[i] = b
    end
    local sl = text(A, 11, C.ink); sl:SetPoint("TOPLEFT", 10, -141); sl:SetText(Tr"Taille de la fenêtre")
    local function size(d) CF.db.scale = math.max(0.7, math.min(1.4, math.floor(((CF.db.scale or 1) + d) * 20 + 0.5) / 20)); CF._layout(); UI.fillOptions() end
    local sp = skinButton(A, 22, 20, "+", function() size(0.05) end, 12); sp:SetPoint("TOPRIGHT", -10, -137)
    optF.size = text(A, 12, C.gold); optF.size:SetPoint("TOPRIGHT", -34, -141); optF.size:SetWidth(44); optF.size:SetJustifyH("CENTER")
    local sm = skinButton(A, 22, 20, "-", function() size(-0.05) end, 12); sm:SetPoint("TOPRIGHT", -80, -137)
    sp.tip = Tr"La fenêtre ne dépasse jamais l'écran. Pour la remettre au centre : /cf centrer."
    -- limite de SR
    local B = card(optF, Tr"Smart SR par joueur"); B:SetPoint("TOPLEFT", 12, -361); B:SetSize(396, 143)
    optF.lim = {}
    for i, k in ipairs({ G.RAID_ORDER[1], G.RAID_ORDER[2], G.RAID_ORDER[3], "pu" }) do
      local y = -29 - (i - 1) * 27
      local l = text(B, 11, C.ink); l:SetPoint("TOPLEFT", 10, y - 4); l:SetWidth(270); l:SetText(k == "pu" and Tr"PU, joueurs hors guilde (tous les raids)" or G.raidName(k))
      local function bump(d) CF.smart.setLimit(k, CF.smart.limit(k) + d * (IsShiftKeyDown() and 5 or 1)) end
      local r = { k = k }
      r.p = skinButton(B, 22, 20, "+", function() bump(1) end, 12); r.p:SetPoint("TOPRIGHT", -10, y)
      r.v = text(B, 12, C.gold); r.v:SetPoint("TOPRIGHT", -36, y - 4); r.v:SetWidth(36); r.v:SetJustifyH("CENTER")
      r.m = skinButton(B, 22, 20, "-", function() bump(-1) end, 12); r.m:SetPoint("TOPRIGHT", -76, y)
      r.p.tip = Tr"Maj+clic : 5 de plus"; r.m.tip = Tr"Maj+clic : 5 de moins"
      optF.lim[i] = r
    end
    -- grades
    local Z = card(optF, Tr"Qui gère la guilde"); Z:SetPoint("TOPLEFT", 12, -512); Z:SetSize(396, 120)
    optF.gt = text(Z, 12, C.ink); optF.gt:SetPoint("TOPLEFT", 10, -32); optF.gt:SetWidth(300)
    optF.gp = skinButton(Z, 22, 20, "+", function() G.setRank(G.maxGrade()) end, 12); optF.gp:SetPoint("TOPRIGHT", -10, -28)
    optF.gm = skinButton(Z, 22, 20, "-", function() G.setRank(G.maxGrade() - 2) end, 12); optF.gm:SetPoint("TOPRIGHT", -36, -28)
    optF.gp.tip = Tr"Autoriser un grade de plus."; optF.gm.tip = Tr"Retirer le droit au dernier grade autorisé."
    optF.gn = text(Z, 11, C.gold); optF.gn:SetPoint("TOPLEFT", 10, -52); optF.gn:SetWidth(376)
    optF.gh = text(Z, 10, C.muted); optF.gh:SetPoint("TOPLEFT", 10, -72); optF.gh:SetWidth(376); optF.gh:SetWordWrap(true); optF.gh:SetSpacing(2)
  end
  if not optF.sync then
    optF.sync = skinButton(optF, 200, 26, Tr"Synchroniser maintenant", function() CF.broadcast(true); CF.request(); print(GOLD .. Tr"Compagnon Forever|r : données envoyées et demandées à la guilde.") end, 11); optF.sync:SetPoint("BOTTOMLEFT", 12, 12)
    optF.sync.tip = Tr"Se fait tout seul, à la connexion puis toutes les 3 minutes. Ce bouton ne sert qu'en cas de doute."
  end
  if not optF.lang then
    optF.lang = skinButton(optF, 184, 26, Tr"Langue : français", function() CF.db.lang = CF.english and "fr" or "en"; ReloadUI() end, 11); optF.lang:SetPoint("BOTTOMRIGHT", -12, 12)
    optF.lang.tip = Tr"Passe l'addon en anglais (English) et recharge l'interface."
  end
  UI.fillOptions(); optF:Show(); optF:Raise()
end
-- raid affiché, pour la bannière du thème Moderne
function UI.shownRaid()
  local e = G.selected(); local k = mineF and mineF:IsVisible() and mineF.st.raid or (e and e.raid)
  return k and G.raidName(k)
end
-- fiche du thème Moderne : prochain raid, ma réponse, Smart SR de ce raid
function UI.glance()
  local e; for _, x in ipairs(G.events()) do if not e and x.t > time() - 3 * 3600 then e = x end end
  local raid = e and e.raid or "hyjal"
  local n = #CF.smart.effective(raid, CF.me())
  return e and (dayShort(e.t) .. Tr" à " .. hm(e.t)) or (MUTED .. Tr"aucun prévu|r"), e and (G.withdrew(e) and (MUTED .. Tr"retiré|r") or stTag(G.myStatus(e))) or "", (n == 0 and WARN .. "0|r" or n) .. " / " .. CF.smart.limit(raid)
end
function UI.fillOptions()
  optF.size:SetText(math.floor((CF.db.scale or 1) * 100 + 0.5) .. Tr" %")
  for _, b in ipairs(optF.th) do local on = b.id == CF.theme(); b.ring:SetAlpha(on and 1 or 0); ink(b.n, on and C.gold or C.muted) end
  for _, b in ipairs(optF.tog) do local on = b.get(); b:SetLabel(on and Tr"Oui" or Tr"Non"); b:Style(on and "ribbon" or "dark") end
  local lead = G.canLead()
  for _, r in ipairs(optF.lim) do
    r.v:SetText(tostring(CF.smart.limit(r.k)))
    if lead then r.p:Show(); r.m:Show() else r.p:Hide(); r.m:Hide() end
  end
  local top, fromInfo = G.maxGrade(), G.gradeFromInfo()
  optF.gt:SetText(top == 1 and Tr"Le maître de guilde seulement" or (Tr"Grades 1 à " .. top))
  local names = {}
  for i = 1, top do local n = GuildControlGetRankName and GuildControlGetRankName(i); if type(n) == "string" and n ~= "" then names[#names + 1] = n end end
  optF.gn:SetText(table.concat(names, ", "))
  if G.isGM() and not fromInfo then optF.gp:Show(); optF.gm:Show() else optF.gp:Hide(); optF.gm:Hide() end
  optF.gh:SetText(Tr"Ils créent les raids, font la composition, ajoutent les PU et règlent la limite de SR. " ..
    (fromInfo and (Tr"Réglé par « CF:" .. top .. Tr" » dans les informations de guilde.") or (G.isGM() and Tr"Vous seul pouvez changer ce réglage." or Tr"Seul le maître de guilde peut changer ce réglage.")))
end


local function refreshSR(v)
  G.askRaids()
  local lead = G.canLead()
  if comp and comp:IsShown() then UI.fillComp() end
  if actMenu and (G.selected() or {}).id ~= actMenu.ev then actMenu:Hide() end   -- reste ouvert pendant les mises à jour de la guilde
  local list = G.events(true)
  local sel = G.selected()
  v.evl:set(list, function(r, e)
    local next = e.t > time() and e == list[1]
    r.d:SetText((next and GOLD or "") .. dayShort(e.t) .. " · " .. hm(e.t) .. (next and "|r" or ""))
    r.r:SetText(G.raidName(e.raid))
    r.s:SetText((e.t < time() - 6 * 3600) and (MUTED .. Tr"terminé|r") or G.withdrew(e) and (MUTED .. Tr"retiré|r") or stTag(G.myStatus(e)))
    local c = G.planned(e)
    r.n:SetText(c.yes .. Tr" inscrit" .. (c.yes > 1 and "s" or "") .. (c.maybe > 0 and (" · " .. c.maybe .. " ?") or ""))
    if sel and e.id == sel.id and v.mode ~= "new" then r.mark:Show() else r.mark:Hide() end
  end)
  if #list == 0 then v.noEv:Show() else v.noEv:Hide() end
  v.noEv:SetText(lead and Tr"Aucun raid prévu. Cliquez sur « Créer un raid » en bas." or Tr"Aucun raid prévu pour l'instant. Les officiers créent les raids ; ils apparaîtront ici.")
  if lead then v.newEv:Show(); v.newEv:Style(v.mode == "new" and "ribbon" or "plate") else v.newEv:Hide() end
  local top = G.maxGrade()
  local mine, mineN = G.myGrade()
  if lead or not mine then v.why:Hide()
  else
    v.why:Show()
    v.why:SetText(Tr"Les grades 1 à " .. top .. Tr" créent les raids ; le vôtre est le " .. mine .. (mineN and (" (" .. mineN .. ")") or "") .. Tr". Le maître de guilde peut changer cela dans " .. GOLD .. Tr"Options|r" .. MUTED .. ".|r")
  end

  -- création
  if v.mode == "new" and lead then
    v.det:Hide(); v.newC:Show()
    local N = v.newC
    v.st.raid = v.st.raid or G.currentRaid() or "hyjal"
    for _, b in ipairs(N.raidB) do b:Style(b.k == v.st.raid and "ribbon" or "dark") end
    for _, b in ipairs(N.dayB) do b:SetLabel(b.d == 0 and Tr"aujourd'hui" or (dayShort(time() + b.d * 86400):gsub("/%d+$", ""))); b:Style(b.d == (v.st.day or 0) and "ribbon" or "dark") end
    local m = v.st.min or 1245
    N.hour:SetText(string.format(CF.english and "%02d:%02d" or "%02d h %02d", math.floor(m / 60), m % 60))
    N.info:SetText(Tr"Raid prévu : " .. GOLD .. G.raidName(v.st.raid) .. "|r, " .. dayLong(time() + (v.st.day or 0) * 86400) .. string.format(Tr" à %02d h %02d", math.floor(m / 60), m % 60) .. Tr". Les membres le voient aussitôt et peuvent répondre.")
    N.ok:Style("plate")
    return
  end
  v.newC:Hide(); v.det:Show()
  UI.fillTodo(v.todo, sel)
  local R, e = v.det, sel
  local parts = { R.head, R.tabsF, R.subs.soiree, R.subs.prep, R.subs.loot }
  if not e then
    for _, x in ipairs(parts) do x:Hide() end
    R.none:SetText(lead and Tr"Aucun raid prévu.\n\nCréez-en un avec le bouton doré à gauche." or not IsInGuild() and Tr"Vous n'êtes pas dans une guilde : les raids prévus par vos officiers s'afficheront ici." or Tr"Aucun raid prévu pour l'instant."); R.none:Show()
    return
  end
  for _, x in ipairs(parts) do x:Show() end
  R.none:Hide()
  local past = e.t < time() - 6 * 3600
  local sub = v.sub or (past and "loot" or "soiree")
  for _, b in ipairs(R.tabB) do b:Style(b.k == sub and "ribbon" or "dark") end
  for k, f in pairs(R.subs) do if k == sub then f:Show() else f:Hide() end end
  R.title:SetText(up(G.raidName(e.raid)))
  R.when:SetText(dayLong(e.t) .. Tr" à " .. hm(e.t) .. "   " .. countdown(e.t))
  local myLine = G.lineState(e, CF.me())
  R.by:SetText((e.cal and Tr"Événement du calendrier du jeu" or (Tr"Créé par " .. short(e.owner or "?"))) .. (e.locked and (GOLD .. Tr"  ·  composition verrouillée|r") or ""))
  if #raidActions(e) > 0 then R.manage:Show() else R.manage:Hide() end
  -- 1. ma réponse
  local ans = G.myStatus(e)
  R.ask:SetText(past and (MUTED .. Tr"Ce raid est passé.|r") or not ans and G.withdrew(e) and Tr"Vous avez retiré votre inscription." .. MUTED .. Tr"  Un clic pour revenir :|r" or not ans and (WARN .. Tr"Viendrez-vous ?|r  Cliquez sur votre réponse :")
    or (Tr"Votre réponse : " .. (ST_COL[ans] or "") .. ANSWER[ans][1] .. "|r" .. (myLine == "in" and (GREEN .. "  ·  " .. CHECK .. Tr" vous êtes retenu|r") or (myLine == "bench" and (GOLD .. Tr"  ·  vous êtes remplaçant|r") or (MUTED .. Tr"  ·  un clic pour changer|r")))))
  for _, b in ipairs(R.signB) do
    if past then b:Hide() else b:Show() end
    b:Style(ans == b.k and ANSWER[b.k][2] or (not ans and not G.withdrew(e) and b.k == "yes" and "plate" or "dark"))
  end
  if ans and not past then
    R.quit:Show(); R.ask:SetWidth(340)
    if R.quit.armed ~= e.id then R.quit.armed = nil; R.quit:SetLabel(Tr"Retirer mon inscription"); R.quit:Style("dark") end
  else R.quit:Hide(); R.quit.armed = nil; R.ask:SetWidth(500) end
  -- 2. mes Smart SR
  local n, max = #CF.smart.effective(e.raid, CF.me()), CF.smart.limit(e.raid)
  if past or ans == "no" then R.srT:SetText(""); R.srB:Hide()
  else
    local lk = CF.smart.locked(e.raid)
    R.srB:Show(); R.srB:SetLabel(lk and Tr"Voir ma liste" or n == 0 and Tr"Préparer ma liste" or Tr"Modifier ma liste"); R.srB:Style((ans and n == 0 and not lk) and "plate" or "dark")
    R.srT:SetText(Tr"Vos Smart SR : " .. (n == 0 and (WARN .. Tr"liste vide|r") or (GREEN .. n .. "|r" .. " / " .. max)) ..
      (lk and (GOLD .. Tr"  ·  verrouillées|r") or (e.lock ~= "open" and (MUTED .. Tr"  ·  verrou à " .. hm(e.t) .. "|r") or (MUTED .. Tr"  ·  verrou au premier boss|r"))))
  end
  if sub == "prep" then UI.refreshPrep(R.subs.prep, e); return end
  if sub == "loot" then UI.refreshLoot(R.subs.loot, e); return end
  -- inscrits
  local c, lc = G.planned(e), G.lineCounts(e)
  R.comp:SetText(GOLD .. c.yes .. Tr"|r inscrit" .. (c.yes > 1 and "s" or "") .. (c.maybe > 0 and (" + " .. c.maybe .. " ?") or "") .. MUTED .. Tr"  :  |r" ..
    c.tank .. Tr" tank" .. (c.tank > 1 and "s" or "") .. ", " .. c.healer .. Tr" soin" .. (c.healer > 1 and "s" or "") .. ", " .. c.melee .. Tr" mêlée, " .. c.ranged .. Tr" distance" ..
    ((lc.total + lc.bench) > 0 and ("  ·  " .. GOLD .. lc.total .. "|r/" .. (G.SIZE[e.raid] or 40) .. Tr" retenus") or ""))
  local signs, turn = G.signups(e), G.turnout(e)
  local absent = {}; if turn then for _, n2 in ipairs(turn.noshow) do absent[n2] = true end end
  -- retenus, puis sans place, puis remplaçants, puis absents
  local ord = { ["in"] = 1, [""] = 2, bench = 3 }
  local function key(x) return x.s == "no" and 4 or ord[G.lineState(e, x.name) or ""] end
  table.sort(signs, function(a, b) local la, lb = key(a), key(b); if la ~= lb then return la < lb end return a.name < b.name end)
  if #signs == 0 then R.wE:Show() else R.wE:Hide() end
  R.wl:set(signs, function(r, x)
    local st, pug = G.lineState(e, x.name), G.isPug(e, x.name)
    r.n:SetText(nameCol(x.name, x.spec) .. (pug and (MUTED .. Tr" PU|r") or ""))
    r.sp:SetText(x.spec and CF.specShort(x.spec) or "-")
    r.s:SetText(absent[short(x.name)] and (WARN .. Tr"pas venu|r") or stTag(x.s))
    if lead and not past and x.s ~= "no" then
      r.pl:SetText(""); r.pb:Show(); r.pb:SetLabel(st == "in" and (CHECK .. Tr" Retenu") or (st == "bench" and Tr"Remplaçant" or Tr"Retenir")); r.pb:Style(st == "in" and "green" or (st == "bench" and "ribbon" or "dark"))
    else
      r.pb:Hide(); r.pl:SetText(st == "in" and (GREEN .. Tr"retenu|r") or (st == "bench" and (GOLD .. Tr"remplaçant|r") or (MUTED .. "-|r")))
    end
    local k = #CF.smart.effective(e.raid, x.name)
    r.c:SetText(x.s == "no" and (MUTED .. "-|r") or k > 0 and (GOLD .. k .. Tr" SR|r") or (WARN .. Tr"aucune|r"))
    if lead and pug then r.x2:Show(); r.x2:Style("dark"); if r.x2.armed ~= x.name then r.x2.armed = nil else r.x2:Style("red") end else r.x2:Hide() end
  end)
end
-- pastilles des onglets : raids à venir sans réponse, et liste Smart SR vide pour un raid où je viens
function UI.badges()
  local ask, empty = 0, false
  for _, e in ipairs(G.events()) do
    if e.t > time() then
      local st = G.myStatus(e)
      if not st then if not G.withdrew(e) then ask = ask + 1 end elseif st ~= "no" and #CF.smart.effective(e.raid, CF.me()) == 0 then empty = true end
    end
  end
  return ask, empty
end

-------------------------------------------------------------------------------
-- Onglet « Butin et présence » d'une soirée
-------------------------------------------------------------------------------
local KIND = CF.late{ [""] = MUTED .. "-|r", sr = GOLD .. "SR|r", bis = GREEN .. "BiS|r", os = MUTED .. "hors spé|r" }
local NEXT = { [""] = "sr", sr = "bis", bis = "os", os = "" }
-- pièces de la soirée : rattachées à la soirée, ou du même raid le même jour
local function lootOf(e)
  local out, day = {}, date("%Y-%m-%d", e.t)
  for _, x in ipairs(G.data().loot) do
    if x.ev == e.id or (not x.ev and x.r == e.raid and date("%Y-%m-%d", x.t) == day) then out[#out + 1] = x end
  end
  return out
end
function UI.buildLoot(S)
  S.hist = card(S, Tr"Pièces attribuées"); S.hist:SetPoint("TOPLEFT"); S.hist:SetSize(330, 388)
  S.share = skinButton(S.hist, 120, 20, Tr"Partager l'historique", function()
    local n = G.shareLoot(); print(GOLD .. Tr"Compagnon Forever|r : " .. n .. Tr" attribution" .. (n > 1 and Tr"s envoyées" or Tr" envoyée") .. Tr" à la guilde.")
  end, 9)
  S.share:SetPoint("TOPRIGHT", -6, -5); S.share.tip = Tr"Envoie les 60 dernières attributions aux membres qui ont l'addon (fusionnées avec les leurs)."
  local head = CreateFrame("Frame", nil, S.hist); head:SetPoint("TOPLEFT", 8, -30); head:SetSize(314, 20); panel(head, "head")
  for _, h in ipairs({ { Tr"Joueur", 6 }, { Tr"Pièce", 100 }, { Tr"Type", 268 } }) do local fs = text(head, 9, C.headInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(up(h[1])) end
  S.hl = rows(S.hist, 12, 24, 314, function(r)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(90)
    r.box = iconBox(r, 20); r.box:SetPoint("LEFT", 98, 0)
    r.it = text(r, 11, C.ink); r.it:SetPoint("LEFT", 122, 0); r.it:SetWidth(142)
    r.k = text(r, 11, C.ink); r.k:SetPoint("LEFT", 268, 0)
    r.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id)
      GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. Tr"Reçue le " .. date(Tr"%d/%m à %H:%M", self.x.t) .. "|r", 1, 1, 1)
      if G.canLead() then GameTooltip:AddLine(MUTED .. Tr"Clic : changer le type (SR, BiS, hors spé) · Maj+clic droit : retirer la ligne|r", 1, 1, 1, true) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self, btn)
      if not G.canLead() then return end
      if btn == "RightButton" and IsShiftKeyDown() then G.removeLoot(self.x) elseif btn == "LeftButton" then G.setKind(self.x, NEXT[self.x.k or ""] or "") end
    end)
  end)
  S.hl.f:SetPoint("TOPLEFT", 8, -52)
  S.hEmpty = text(S.hist, 11, C.muted); S.hEmpty:SetPoint("TOP", 0, -110); S.hEmpty:SetWidth(290); S.hEmpty:SetWordWrap(true); S.hEmpty:SetJustifyH("CENTER")
  S.att = card(S, Tr"Présence"); S.att:SetPoint("TOPLEFT", 338, 0); S.att:SetPoint("TOPRIGHT"); S.att:SetHeight(388)
  S.attSub = text(S.att, 10, C.ink); S.attSub:SetPoint("TOPLEFT", 10, -26); S.attSub:SetWidth(168); S.attSub:SetWordWrap(true); S.attSub:SetSpacing(2)
  S.al = rows(S.att, 12, 22, 172, function(r)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(90)
    r.s = text(r, 10, C.ink); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
  end)
  S.al.f:SetPoint("TOPLEFT", 8, -86)
end
function UI.refreshLoot(S, e)
  local lead = G.canLead()
  if lead then S.share:Show() else S.share:Hide() end
  local list = lootOf(e)
  S.hl:set(list, function(r, x)
    r.p:SetText(nameCol(x.p)); r.box:SetItem(x.id); r.it:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
    r.k:SetText(KIND[x.k or ""] or (x.k or ""))
  end)
  S.hEmpty:SetText(e.t > time() and Tr"Le raid n'a pas encore eu lieu.\n\nChaque pièce reçue s'inscrira ici toute seule." or Tr"Aucune pièce relevée pour ce raid.")
  if #list == 0 then S.hEmpty:Show() else S.hEmpty:Hide() end
  -- présence : venus, inscrits non venus, venus sans inscription
  local t = G.turnout(e)
  local rowsA = {}
  if t then
    for _, n in ipairs(t.came) do rowsA[#rowsA + 1] = { name = n, s = GREEN .. Tr"venu|r" } end
    for _, n in ipairs(t.noshow) do rowsA[#rowsA + 1] = { name = n, s = WARN .. Tr"pas venu|r" } end
    for _, n in ipairs(t.unsigned) do rowsA[#rowsA + 1] = { name = n, s = GOLD .. Tr"non inscrit|r" } end
    S.attSub:SetText(GREEN .. #t.came .. Tr"|r venus · " .. WARN .. #t.noshow .. Tr"|r inscrits absents · " .. GOLD .. #t.unsigned .. Tr"|r sans inscription")
  else
    S.attSub:SetText(MUTED .. (e.t > time() and Tr"Relevée toute seule à chaque boss vaincu." or Tr"Pas de présence relevée ce jour-là.") .. "|r")
  end
  S.al:set(rowsA, function(r, x) r.p:SetText(nameCol(x.name)); r.s:SetText(x.s) end)
end

-------------------------------------------------------------------------------
-- Onglet « Préparation » d'une soirée : groupe de raid pendant la soirée, sinon les inscrits
-------------------------------------------------------------------------------
local ENCH_FR = CF.late{ head = "tête", shoulder = "épaules", back = "dos", chest = "torse", wrist = "poignets", hands = "mains", legs = "jambes", feet = "pieds", weapon = "arme" }
local function prepRows(e)
  local byShort = {}; for who, x in pairs(CF.roster()) do byShort[short(who)] = x end
  local list, fromGroup = {}, IsInRaid() and e and G.active(e.raid) == e
  if fromGroup then
    for _, x in ipairs(G.group()) do list[#list + 1] = { name = x.name, cls = x.cls, group = x.group, online = x.online, e = x.e } end
  elseif e then
    for _, x in ipairs(G.signups(e)) do
      local st = G.lineState(e, x.name)
      if x.s ~= "no" and st ~= "bench" then
        local re = byShort[short(x.name)] or { spec = x.spec }
        list[#list + 1] = { name = short(x.name), cls = G.classOfSpec(x.spec), group = st == "in" and "R" or "", e = re, retenu = st == "in" }
      end
    end
    table.sort(list, function(a, b) if (a.retenu and 1 or 0) ~= (b.retenu and 1 or 0) then return a.retenu and true or false end return a.name < b.name end)
  end
  local out = {}
  for _, x in ipairs(list) do
    local p = x.e and x.e.prep
    if x.name == CF.me() then
      local spec = CF.mainSpec(); local en = G.missingEnchants(spec)
      local th = CF.opt.talentHit(spec); local _, tot = CF.opt.score(spec, CF.opt.worn(spec), th)
      p = { ench = #en, encl = en, hit = (tot.hit or 0) + th, cap = D.specs[spec].role == "healer" and 0 or D.specs[spec].cap, ver = CF.VERSION }
    end
    -- avant la 0.29.2, une pièce inconnue de l'addon comptait dix fois trop : un total impossible n'est pas affiché
    if p and p.hit and (p.cap or 0) > 0 and p.hit > p.cap + 5 and (not p.ver or CF.newer("0.29.2", p.ver)) then p = { ench = p.ench, encl = p.encl, cap = p.cap, ver = p.ver } end
    out[#out + 1] = { x = x, e = x.e, p = p }
  end
  return out, fromGroup
end
function UI.announcePrep(e)
  local ench, hit = {}, {}
  for _, r in ipairs((prepRows(e or G.selected()))) do
    if r.p then
      if (r.p.ench or 0) > 0 then ench[#ench + 1] = r.x.name .. " (" .. r.p.ench .. ")" end
      if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then hit[#hit + 1] = r.x.name .. " (" .. fmt(r.p.hit) .. "/" .. r.p.cap .. Tr" %)" end
    end
  end
  local msg = { #ench > 0 and (Tr"Enchantements manquants : " .. table.concat(ench, ", ")) or Tr"Enchantements : tout est bon" }
  if #hit > 0 then msg[#msg + 1] = Tr"Sous le cap de toucher : " .. table.concat(hit, ", ") end
  for _, m in ipairs(msg) do G.say(m) end   -- coupé en plusieurs messages s'il le faut
end
function UI.buildPrep(S)
  S.comp = card(S, Tr"Composition"); S.comp:SetPoint("TOPLEFT"); S.comp:SetSize(190, 128)
  S.compL = {}
  for i = 1, 5 do local l = text(S.comp, 11, C.ink); l:SetPoint("TOPLEFT", 10, -26 - (i - 1) * 19); l:SetWidth(172); S.compL[i] = l end
  S.buffs = card(S, Tr"Buffs disponibles"); S.buffs:SetPoint("TOPLEFT", 198, 0); S.buffs:SetPoint("TOPRIGHT"); S.buffs:SetHeight(128)
  S.buffL = {}
  for i = 1, 8 do local l = text(S.buffs, 11, C.ink); l:SetPoint("TOPLEFT", 10 + ((i - 1) % 2) * 160, -26 - math.floor((i - 1) / 2) * 23); l:SetWidth(156); S.buffL[i] = l end
  S.tab = card(S); S.tab:SetPoint("TOPLEFT", 0, -136); S.tab:SetPoint("TOPRIGHT", 0, -136); S.tab:SetHeight(252)
  local head = CreateFrame("Frame", nil, S.tab); head:SetPoint("TOPLEFT", 8, -8); head:SetSize(510, 20); panel(head, "head")
  for _, h in ipairs({ { Tr"Joueur", 6 }, { Tr"Spé", 118 }, { Tr"Addon", 222 }, { Tr"Enchantements", 272 }, { Tr"Toucher", 404 }, { "BiS", 470 } }) do
    local fs = text(head, 9, C.headInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(up(h[1]))
  end
  S.pl = rows(S.tab, 8, 24, 510, function(r)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(108)
    r.s = text(r, 11, C.ink); r.s:SetPoint("LEFT", 118, 0); r.s:SetWidth(100)
    r.a = text(r, 11, C.ink); r.a:SetPoint("LEFT", 222, 0)
    r.e = text(r, 11, C.ink); r.e:SetPoint("LEFT", 272, 0); r.e:SetWidth(128)
    r.h = text(r, 11, C.ink); r.h:SetPoint("LEFT", 404, 0)
    r.b = text(r, 11, C.ink); r.b:SetPoint("LEFT", 470, 0)
  end)
  S.pl.f:SetPoint("TOPLEFT", 8, -30)
end
function UI.refreshPrep(S, e)
  local rowsP, fromGroup = prepRows(e)
  local list = {}
  for _, r in ipairs(rowsP) do list[#list + 1] = { cls = r.x.cls, e = r.e } end
  local c = G.composition(list)
  S.compL[1]:SetText(Tr"Tanks : " .. GOLD .. c.tank .. Tr"|r · soigneurs : " .. GOLD .. c.healer .. "|r")
  S.compL[2]:SetText(Tr"Mêlée : " .. GOLD .. c.melee .. Tr"|r · distance : " .. GOLD .. c.ranged .. "|r")
  local ench, under, addon = 0, 0, 0
  for _, r in ipairs(rowsP) do if r.p then addon = addon + 1; if (r.p.ench or 0) > 0 then ench = ench + 1 end; if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then under = under + 1 end end end
  S.compL[3]:SetText((ench > 0 and WARN or GREEN) .. ench .. Tr"|r sans tous leurs enchantements")
  S.compL[4]:SetText((under > 0 and WARN or GREEN) .. under .. Tr"|r sous le cap de toucher")
  S.compL[5]:SetText(MUTED .. (fromGroup and Tr"Groupe de raid actuel" or ((e.locked and Tr"Retenus" or Tr"Inscrits"))) .. Tr" : " .. #rowsP .. (addon < #rowsP and (", " .. (#rowsP - addon) .. Tr" sans l'addon") or "") .. "|r")
  for i, b in ipairs(G.BUFFS) do
    local have = c.classes[b[1]]
    S.buffL[i]:SetText((have and (GREEN .. CHECK .. " ") or (WARN .. "× ")) .. b[2] .. "|r")
  end
  S.pl:set(rowsP, function(r, x)
    r.p:SetText(classCol(x.x.cls) .. x.x.name .. "|r" .. (x.x.online == false and (MUTED .. Tr" (hors ligne)|r") or ""))
    r.s:SetText(x.e and x.e.spec and CF.specShort(x.e.spec) or (MUTED .. "?|r"))
    local p = x.p
    if not p then
      r.a:SetText(WARN .. Tr"non|r"); r.e:SetText(MUTED .. "-|r"); r.h:SetText(MUTED .. "-|r")
    else
      r.a:SetText(GREEN .. (p.ver or Tr"oui") .. "|r")
      if (p.ench or 0) == 0 then r.e:SetText(GREEN .. CHECK .. Tr" complets|r")
      elseif p.encl then local t = {}; for _, s2 in ipairs(p.encl) do t[#t + 1] = ENCH_FR[s2] or s2 end; r.e:SetText(WARN .. table.concat(t, ", ") .. "|r")
      else r.e:SetText(WARN .. p.ench .. Tr" manquant" .. (p.ench > 1 and not CF.english and "s" or "") .. "|r") end
      if (p.cap or 0) == 0 then r.h:SetText(MUTED .. Tr"sans cap|r")
      elseif not p.hit then r.h:SetText(WARN .. "?|r" .. MUTED .. "/" .. p.cap .. "|r")
      else r.h:SetText((p.hit >= p.cap - 0.05 and GREEN or WARN) .. fmt(p.hit) .. "|r" .. MUTED .. "/" .. p.cap .. "|r") end
    end
    if x.e and x.e.ids then
      local have, n = 0, 0
      for slot in pairs(x.e.ids) do n = n + 1; if x.e.own and x.e.own[slot] then have = have + 1 end end
      r.b:SetText(n > 0 and (have .. "/" .. n) or (MUTED .. "-|r"))
    else r.b:SetText(MUTED .. "-|r") end
  end)
end

-------------------------------------------------------------------------------
function UI.buildRaids(page) CF._raids = page; buildSR(page) end
function UI.refresh(kind, v)
  local ok, err = pcall(function()
    if kind == "sr" then refreshSR(v) end
  end)
  if not ok and not UI.warned then UI.warned = true; print(GOLD .. Tr"Compagnon Forever|r : erreur d'affichage (" .. tostring(err) .. Tr"). Envoyez ce message pour correction.") end
end
