-- Compagnon Forever : volets de l'onglet Guilde (soft réserve, butin et présence, préparation du raid).
local CF = CompagnonForever
local D = CompagnonForeverData
local U = CF._ui
local G = CF.guild
local hex, C, text, skinButton, card, fill, border, up = U.hex, U.C, U.text, U.skinButton, U.card, U.fill, U.border, U.up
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
local function nameCol(name)
  for who, e in pairs(CF.roster()) do if short(who) == short(name) then return CF.classColor(e.spec) .. short(name) .. "|r" end end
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
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(i % 2 == 0 and C.tile or "#0d262d"))
    r.i = i
    r:SetScript("OnEnter", function(self) self.bg:SetColorTexture(hex(C.tileH)); if self.tip then self:tip() end end)
    r:SetScript("OnLeave", function(self) self.bg:SetColorTexture(hex(self.i % 2 == 0 and C.tile or "#0d262d")); GameTooltip_Hide() end)
    make(r); L.r[i] = r
  end
  L.more = text(parent, 10, C.muted)
  L.more:SetPoint("TOPRIGHT", L.f, "BOTTOMRIGHT", 0, -4); L.more:SetJustifyH("RIGHT")
  function L:set(items, fillRow)
    self.items, self.fillRow = items, fillRow
    self.off = math.max(0, math.min(self.off, #items - self.n))
    for i, r in ipairs(self.r) do local x = items[i + self.off]; if x then r.x = x; fillRow(r, x); r:Show() else r.x = nil; r:Hide() end end
    self.more:SetText(#items > self.n and (MUTED .. (self.off + 1) .. "-" .. math.min(#items, self.off + self.n) .. " sur " .. #items .. " · molette|r") or "")
  end
  L.f:SetScript("OnMouseWheel", function(_, d) L.off = math.max(0, math.min(#L.items - L.n, L.off - d * 3)); L:set(L.items, L.fillRow) end)
  return L
end

-------------------------------------------------------------------------------
-- Soft réserve
-------------------------------------------------------------------------------
local chooser
local function mySlotsOf(spec)
  local o = D.opt[spec]; if not o then return {} end
  local P = o.pool.B or o.pool[CF.faction()] or o.pool.H
  local m = {}
  for slot, ix in pairs(P) do for x in string.gmatch(D.pools[ix] or "", "%S+") do local id = math.abs(tonumber(x)); m[id] = m[id] or {}; table.insert(m[id], slot) end end
  return m
end
-- gain pour moi d'une pièce, par rapport à ma liste affichée
local function gainFor(id, slots, base, sel, th)
  local spec = CF.spec(); local best
  for _, slot in ipairs(slots or {}) do
    local keep = sel[slot]; sel[slot] = id
    local v = CF.opt.score(spec, sel, th); sel[slot] = keep
    local g = (v - base) / math.max(1, math.abs(base)) * 100
    if not best or g > best then best = g end
  end
  return best
end
local function openChooser(cb, forName)
  local s = G.selected(); if not s then return end
  if not chooser then
    chooser = CreateFrame("Frame", "CompagnonForeverSRChooser", UIParent); chooser:SetSize(440, 512); chooser:SetFrameStrata("DIALOG")
    chooser:SetPoint("CENTER", 0, 20); chooser:EnableMouse(true); chooser:SetMovable(true); chooser:RegisterForDrag("LeftButton")
    chooser:SetScript("OnDragStart", chooser.StartMoving); chooser:SetScript("OnDragStop", chooser.StopMovingOrSizing); chooser:SetClampedToScreen(true)
    fill(chooser, C.bgTop, C.bgBot); border(chooser, C.bronze); border(chooser, "#000000", 0.6, 1)
    chooser.title = text(chooser, 13, C.gold, TITLE7); chooser.title:SetPoint("TOPLEFT", 12, -12)
    chooser.sub = text(chooser, 10, C.muted); chooser.sub:SetPoint("TOPLEFT", 12, -30); chooser.sub:SetWidth(400); chooser.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, chooser); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() chooser:Hide() end)
    -- recherche : nom de la pièce (français ou anglais) ou du boss ; Maj+clic sur un lien de pièce pour la choisir directement
    local sb = CreateFrame("Frame", nil, chooser); sb:SetPoint("TOPLEFT", 12, -60); sb:SetSize(220, 22); fill(sb, "#061114"); sb.edge = border(sb, C.bronze)
    local eb = CreateFrame("EditBox", nil, sb); eb:SetPoint("TOPLEFT", 6, -1); eb:SetPoint("BOTTOMRIGHT", -20, 1)
    eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, ""); eb:SetTextColor(hex(C.ink)); eb:SetAutoFocus(false)
    eb.ph = text(sb, 11, C.muted); eb.ph:SetPoint("LEFT", 7, 0); eb.ph:SetText("Rechercher : pièce ou boss")
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function() sb.edge:color(C.bronzeL) end)
    eb:SetScript("OnEditFocusLost", function() sb.edge:color(C.bronze) end)
    eb:SetScript("OnTextChanged", function(self, user)
      if user then chooser.st.only = nil end
      if (self:GetText() or "") == "" then self.ph:Show() else self.ph:Hide() end
      chooser.list.off = 0; UI.fillChooser()
    end)
    local clr = CreateFrame("Button", nil, sb); clr:SetSize(18, 18); clr:SetPoint("RIGHT", -2, 0)
    clr.x = text(clr, 13, C.muted); clr.x:SetPoint("CENTER"); clr.x:SetText("×")
    clr:SetScript("OnClick", function() chooser.st.only = nil; eb:SetText(""); eb:ClearFocus() end)
    chooser.search = eb
    chooser.mine = skinButton(chooser, 90, 22, "Pour ma spé", function() chooser.all = false; UI.fillChooser() end, 10)
    chooser.allB = skinButton(chooser, 100, 22, "Toutes", function() chooser.all = true; UI.fillChooser() end, 10)
    chooser.allB:SetPoint("TOPRIGHT", -12, -60)
    chooser.mine:SetPoint("RIGHT", chooser.allB, "LEFT", -4, 0)
    chooser.count = text(chooser, 10, C.muted); chooser.count:SetPoint("TOPLEFT", 12, -86)
    chooser.list = rows(chooser, 11, 34, 416, function(r)
      r.box = iconBox(r, 28); r.box:SetPoint("LEFT", 4, 0)
      r.name = text(r, 12, C.ink); r.name:SetPoint("TOPLEFT", 38, -3); r.name:SetWidth(280)
      r.src = text(r, 10, C.muted); r.src:SetPoint("TOPLEFT", 38, -18); r.src:SetWidth(280)
      r.d = text(r, 11, C.ink); r.d:SetPoint("RIGHT", -8, 0); r.d:SetJustifyH("RIGHT")
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:Show() end
      r:SetScript("OnClick", function(self)
        local ok, err
        if chooser.st.cb then ok, err = chooser.st.cb(self.x.id) else ok, err = G.reserve(self.x.id) end
        if not ok and err then print(GOLD .. "Compagnon Forever|r : " .. err) end
        chooser:Hide()
      end)
    end)
    chooser.list.f:SetPoint("TOPLEFT", 12, -100)
  end
  chooser.all = cb ~= nil; chooser.st = { cb = cb, name = forName }
  chooser.search:SetText(""); chooser.search.ph:Show()
  UI.fillChooser(); chooser:Show()
  if cb then chooser.search:SetFocus() end
end
function UI.fillChooser()
  local s = G.selected(); local R = s and G.RAIDS[s.raid]; if not R then return end
  local spec = CF.spec(); local slots = mySlotsOf(spec)
  local sel = {}; for k, v in pairs(CF.mySelection()) do sel[k] = v end
  local inList = {}; for _, v in pairs(sel) do inList[v] = true end
  local th = CF.opt.talentHit(spec); local base = CF.opt.score(spec, sel, th)
  local mine = {}; for _, x in ipairs(G.mine()) do mine[x] = true end
  local pu = chooser.st.cb ~= nil   -- réserve d'un PU : pas de BiS ni de gain (ceux de l'officier n'ont pas de sens)
  local before = pu and {} or G.pendingMine(s.raid)   -- mes pièces déjà réservées sans les obtenir
  local q = UI.norm(chooser.search:GetText() or "")
  local items = {}
  for _, id in ipairs(R.ids) do
    local usable = slots[id] ~= nil
    local keep = chooser.all or usable or before[id] ~= nil
    if chooser.st.only then keep = id == chooser.st.only
    elseif keep and q ~= "" then
      local it = D.items[id]
      local src = CF.itemSource(id)
      local enc = ""; for npc, name in pairs(UI.ENCOUNTER) do if string.find(src, npc, 1, true) then enc = name end end
      keep = string.find(UI.norm(CF.itemName(id)), q, 1, true) or string.find(UI.norm(it and it[2] or ""), q, 1, true) or string.find(UI.norm(src), q, 1, true) or string.find(UI.norm(enc), q, 1, true)
    end
    if keep then
      items[#items + 1] = { id = id, bis = not pu and inList[id], gain = (not pu and usable) and gainFor(id, slots[id], base, sel, th) or nil, mine = not pu and mine[id], src = CF.itemSource(id), again = before[id] }
    end
  end
  table.sort(items, function(a, b)
    if pu then if a.src ~= b.src then return a.src < b.src end return CF.itemName(a.id) < CF.itemName(b.id) end
    if (a.again and 1 or 0) ~= (b.again and 1 or 0) then return a.again and true or false end
    if (a.bis and 1 or 0) ~= (b.bis and 1 or 0) then return a.bis and true or false end
    if (a.gain or -999) ~= (b.gain or -999) then return (a.gain or -999) > (b.gain or -999) end
    return CF.itemName(a.id) < CF.itemName(b.id)
  end)
  chooser.count:SetText(#items .. " pièce" .. (#items > 1 and "s" or "") .. (pu and ", rangées par boss" or "") .. (q ~= "" and " pour « " .. (chooser.search:GetText() or "") .. " »" or "") .. (#items == 0 and " · essayez un autre mot, ou « Toutes »" or ""))
  chooser.title:SetText(up((chooser.st.name and ("Réserve de " .. short(chooser.st.name)) or "Réserver") .. " · " .. R.n))
  chooser.sub:SetText(pu and ("Tapez le nom de la pièce ou du boss, ou Maj+clic sur le lien que le joueur a posté. " .. (s.max or 1) .. " réserve" .. ((s.max or 1) > 1 and "s" or "") .. " par joueur.")
    or (date("%d/%m", s.t) .. " · vos pièces BiS d'abord, puis le gain pour " .. CF.specShort(spec) .. " selon les poids des stats. " .. (s.max or 1) .. " réserve" .. ((s.max or 1) > 1 and "s" or "") .. " par joueur : la plus ancienne est remplacée."))
  chooser.mine:Style(chooser.all and "dark" or "ribbon"); chooser.allB:Style(chooser.all and "ribbon" or "dark")
  chooser.list.off = 0
  chooser.list:set(items, function(r, x)
    r.box:SetItem(x.id)
    r.name:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r" .. (x.mine and (" " .. CHECK) or ""))
    r.src:SetText(x.again and (GOLD .. "Déjà réservée " .. (x.again > 1 and (x.again .. " fois") or "une fois") .. ", pas obtenue|r" .. MUTED .. " · " .. CF.itemSource(x.id) .. "|r") or CF.itemSource(x.id))
    r.d:SetText(pu and "" or (x.bis and (GOLD .. "BiS|r" .. (x.gain and ("  " .. GREEN .. pct(x.gain) .. "|r") or "")) or (x.gain and ((x.gain >= 0.05 and GREEN or MUTED) .. pct(x.gain) .. "|r") or (MUTED .. "autre spé|r"))))
  end)
end

local ACC = { ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ö"] = "o",
  ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ç"] = "c", ["œ"] = "oe", ["À"] = "a", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o", ["Ç"] = "c" }
-- rencontres dont le butin porte le nom d'un autre personnage : la recherche trouve aussi le nom de la rencontre
UI.ENCOUNTER = { ["Valdrus Noirépine"] = "Le Roi sauvage", ["Mave Whisperwind"] = "Conseil des Épines", ["Lady Starsong"] = "Conseil des Épines",
  ["Vaelorian"] = "Bataillon perdu dans le temps", ["Kathris"] = "Kathris la Hantée", ["Darlissa"] = "Ravus et Darlissa", ["Khalith"] = "Khalith la Tisseffroi et Arrax" }
function UI.norm(t)
  t = string.lower(t or "")
  for k, v in pairs(ACC) do t = t:gsub(k, v) end
  return (t:gsub("’", "'"):gsub("^%s+", ""):gsub("%s+$", ""))
end
-- Maj+clic sur une pièce (discussion, sacs) pendant que la recherche a le curseur : la pièce est choisie directement
if hooksecurefunc and ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(link)
    if not chooser or not chooser:IsShown() or not chooser.search:HasFocus() then return end
    local id = link and tonumber(string.match(link, "item:(%d+)")); if not id then return end
    chooser.st.only = id; chooser.all = true
    chooser.search:SetText(CF.itemName(id)); chooser.search.ph:Hide()
    UI.fillChooser()
  end)
end

local JOURS = { "dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam." }
local JOURS_L = { "dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi" }
local MOIS = { "janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre" }
local function hm(t) return date("%H", t) .. " h " .. date("%M", t) end
local function dayShort(t) return JOURS[tonumber(date("%w", t)) + 1] .. " " .. date("%d/%m", t) end
local function dayLong(t) return JOURS_L[tonumber(date("%w", t)) + 1] .. " " .. tonumber(date("%d", t)) .. " " .. MOIS[tonumber(date("%m", t))] end
local function countdown(t)
  local d = t - time()
  if d < -6 * 3600 then return MUTED .. "terminée|r" end
  if d < 0 then return GREEN .. "en cours|r" end
  if d < 3600 then return GOLD .. "dans " .. math.floor(d / 60) .. " min|r" end
  if d < 86400 then return GOLD .. "dans " .. math.floor(d / 3600) .. " h|r" end
  return MUTED .. "dans " .. math.floor(d / 86400) .. " j " .. math.floor((d % 86400) / 3600) .. " h|r"
end
local ST_COL = { yes = GREEN, late = GOLD, maybe = "|cff9db3ae", no = WARN }
local function stTag(st) if not st then return WARN .. "à inscrire|r" end return (ST_COL[st] or "") .. G.STATUS[st] .. "|r" end
local RAID_SHORT = { barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }

-- PU saisi par un officier : nom (cible proposée), classe et rôle pour la composition, puis inscription seule ou avec une réserve
local pugF
local ROLES = { { "tank", "Tank" }, { "healer", "Soins" }, { "melee", "Mêlée" }, { "ranged", "Distance" } }
function UI.openPug()
  local e = G.selected(); if not e or not G.canLead() then return end
  if not pugF then
    pugF = CreateFrame("Frame", "CompagnonForeverPug", UIParent); pugF:SetSize(360, 262); pugF:SetFrameStrata("DIALOG"); pugF:SetPoint("CENTER", 0, 120)
    pugF:EnableMouse(true); pugF:SetMovable(true); pugF:RegisterForDrag("LeftButton"); pugF:SetClampedToScreen(true)
    pugF:SetScript("OnDragStart", pugF.StartMoving); pugF:SetScript("OnDragStop", pugF.StopMovingOrSizing)
    fill(pugF, C.bgTop, C.bgBot); border(pugF, C.bronze); border(pugF, "#000000", 0.6, 1)
    pugF.st = {}
    pugF.title = text(pugF, 13, C.gold, TITLE7); pugF.title:SetPoint("TOPLEFT", 12, -12); pugF.title:SetText(up("Ajouter un PU"))
    pugF.sub = text(pugF, 10, C.muted); pugF.sub:SetPoint("TOPLEFT", 12, -30); pugF.sub:SetWidth(336); pugF.sub:SetWordWrap(true)
    pugF.sub:SetText("Prénom et nom du joueur (ou ciblez-le avant). Il rejoint les inscrits ; sa liste Smart SR se saisit ensuite, ou il l'envoie avec !sr et les liens de ses pièces, dans l'ordre.")
    local close = CreateFrame("Button", nil, pugF); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() pugF:Hide() end)
    label(pugF, "Joueur", 12, -70)
    local box = CreateFrame("Frame", nil, pugF); box:SetPoint("TOPLEFT", 76, -64); box:SetSize(270, 24); fill(box, "#061114"); border(box, C.bronze)
    local eb = CreateFrame("EditBox", nil, box); eb:SetPoint("TOPLEFT", 6, -2); eb:SetPoint("BOTTOMRIGHT", -6, 2)
    eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, ""); eb:SetTextColor(hex(C.ink)); eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end); eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    pugF.eb = eb
    label(pugF, "Classe", 12, -102)
    pugF.clsB = {}
    for i, cls in ipairs(G.CLASS_ORDER) do
      local b = skinButton(pugF, 88, 20, (D.classes[cls] and D.classes[cls].n) or cls, function() pugF.st.cls = cls; UI.fillPug() end, 10)
      b:SetPoint("TOPLEFT", 76 + ((i - 1) % 3) * 90, -98 - math.floor((i - 1) / 3) * 22); b.cls = cls; pugF.clsB[i] = b
    end
    label(pugF, "Rôle", 12, -172)
    pugF.roleB = {}
    for i, r in ipairs(ROLES) do
      local b = skinButton(pugF, 66, 20, r[2], function() pugF.st.role = r[1]; UI.fillPug() end, 10)
      b:SetPoint("TOPLEFT", 76 + (i - 1) * 68, -168); b.role = r[1]; pugF.roleB[i] = b
    end
    pugF.hint = text(pugF, 10, C.muted); pugF.hint:SetPoint("TOPLEFT", 76, -194); pugF.hint:SetWidth(270)
    local function nameOf() return strtrim(pugF.eb:GetText() or "") end
    local function signIt()
      local name = nameOf()
      if name == "" then print(GOLD .. "Compagnon Forever|r : indiquez le prénom et le nom du joueur."); return nil end
      local ok, err = G.proxySign(G.selected(), name, "yes", G.specFor(pugF.st.cls, pugF.st.role))
      if not ok then print(GOLD .. "Compagnon Forever|r : " .. err); return nil end
      return name
    end
    pugF.sign = skinButton(pugF, 140, 26, "Inscrire", function() if signIt() then pugF:Hide() end end, 11, TITLE7)
    pugF.sign:SetPoint("BOTTOMLEFT", 12, 14)
    pugF.go = skinButton(pugF, 190, 26, "Inscrire et faire sa liste", function()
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
  pugF.hint:SetText(sp and ("Compté dans la composition : " .. ((D.classes[pugF.st.cls] and D.classes[pugF.st.cls].n) or pugF.st.cls) .. ", " .. string.lower(rl or "") .. ".") or (pugF.st.cls and "Choisissez son rôle." or "Classe et rôle facultatifs, mais utiles pour la composition."))
  pugF.sign:Style("plate"); pugF.go:Style("plate")
end

-- Mes soft réserves des soirées passées
local histF
function UI.openHistory()
  if not histF then
    histF = CreateFrame("Frame", "CompagnonForeverMySR", UIParent); histF:SetSize(460, 452); histF:SetFrameStrata("DIALOG"); histF:SetPoint("CENTER", 0, 20)
    histF:EnableMouse(true); histF:SetMovable(true); histF:RegisterForDrag("LeftButton"); histF:SetClampedToScreen(true)
    histF:SetScript("OnDragStart", histF.StartMoving); histF:SetScript("OnDragStop", histF.StopMovingOrSizing)
    fill(histF, C.bgTop, C.bgBot); border(histF, C.bronze); border(histF, "#000000", 0.6, 1)
    histF.title = text(histF, 13, C.gold, TITLE7); histF.title:SetPoint("TOPLEFT", 12, -12); histF.title:SetText(up("Mes soft réserves"))
    histF.sub = text(histF, 10, C.muted); histF.sub:SetPoint("TOPLEFT", 12, -30); histF.sub:SetWidth(436); histF.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, histF); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() histF:Hide() end)
    histF.list = rows(histF, 10, 36, 436, function(r)
      r.box = iconBox(r, 30); r.box:SetPoint("LEFT", 4, 0)
      r.name = text(r, 12, C.ink); r.name:SetPoint("TOPLEFT", 40, -3); r.name:SetWidth(290)
      r.info = text(r, 10, C.muted); r.info:SetPoint("TOPLEFT", 40, -19); r.info:SetWidth(290)
      r.go = skinButton(r, 86, 22, "Réserver", function()
        local x = r.x; if not x then return end
        local ok, err = G.reserve(x.id)
        if not ok and err then print(GOLD .. "Compagnon Forever|r : " .. err) end
        UI.fillHistory()
      end, 10)
      r.go:SetPoint("RIGHT", -6, 0)
      r.tag = text(r, 11, C.ink); r.tag:SetPoint("RIGHT", -10, 0); r.tag:SetJustifyH("RIGHT")
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:Show() end
    end)
    histF.list.f:SetPoint("TOPLEFT", 12, -62)
    histF.empty = text(histF, 12, C.muted); histF.empty:SetPoint("TOP", 0, -140); histF.empty:SetWidth(400); histF.empty:SetWordWrap(true); histF.empty:SetJustifyH("CENTER")
  end
  UI.fillHistory(); histF:Show()
end
function UI.fillHistory()
  if not histF then return end
  local e = G.selected()
  local list = G.myHistory()
  local open = e and G.isOpen(e)
  local st = e and G.myStatus(e)
  local mine = {}; for _, x in ipairs(G.mine(e)) do mine[x] = true end
  histF.sub:SetText(e and ("« Réserver » ajoute la pièce à votre soft réserve de " .. G.raidName(e.raid) .. " du " .. date("%d/%m", e.t) .. " (pièces de ce raid seulement" .. ((e.max or 1) > 1 and "" or ", votre réserve actuelle est remplacée") .. ").") or "Choisissez une soirée dans le calendrier pour réserver à nouveau une pièce.")
  histF.list:set(list, function(r, h)
    r.box:SetItem(h.id)
    r.name:SetText(qcol(h.id) .. CF.itemName(h.id) .. "|r")
    local d = {}; for i = math.max(1, #h.dates - 3), #h.dates do d[#d + 1] = date("%d/%m", h.dates[i]) end
    r.info:SetText(G.raidName(h.raid) .. " · " .. (#h.dates > 4 and ("… ") or "") .. table.concat(d, ", ") .. " · " .. (h.got and (GREEN .. "obtenue le " .. date("%d/%m", h.got) .. "|r") or (WARN .. "pas obtenue|r")))
    local can = e and not h.got and h.raid == e.raid and open and st and st ~= "no" and not mine[h.id]
    if can then
      r.go:Show(); r.tag:Hide()
      local b = G.bonus(CF.playerKey(), h.id, e)
      r.go:SetLabel(b > 0 and ("Réserver +" .. b) or "Réserver"); r.go:Style("plate")
    else
      r.go:Hide(); r.tag:Show()
      r.tag:SetText(h.got and (GREEN .. CHECK .. "|r") or (mine[h.id] and (GOLD .. "réservée|r") or (MUTED .. (e and h.raid ~= e.raid and "autre raid" or (not open and "fermée" or ((not st or st == "no") and "inscrivez-vous" or ""))) .. "|r")))
    end
  end)
  histF.empty:SetText("Aucune soft réserve pour l'instant : elles s'ajoutent ici à chaque soirée où vous réservez.")
  if #list == 0 then histF.empty:Show() else histF.empty:Hide() end
end

-- Carte « Smart SR » d'une soirée : ma liste pour ce raid, et les demandes des inscrits
function UI.fillSmartCard(M, e, lead)
  local SM = CF.smart
  if lead then M.pu:Show() else M.pu:Hide() end
  if G.canAnnounce() then M.say:Show(); M.say:ClearAllPoints(); if lead then M.say:SetPoint("RIGHT", M.pu, "LEFT", -4, 0) else M.say:SetPoint("TOPRIGHT", -8, -5) end else M.say:Hide() end
  local mine = SM.effective(e.raid, CF.me())
  local max = SM.limit(e.raid)
  M.info:SetText("Votre liste : " .. (#mine > 0 and GOLD or WARN) .. #mine .. "|r / " .. max .. " pièces")
  M.max:SetText(MUTED .. "limite|r " .. max)
  for _, x in ipairs({ M.less, M.moreB, M.max }) do if lead then x:Show() else x:Hide() end end
  for i, r in ipairs(M.mine) do
    local x = mine[i]
    if x then
      r.id = x.id; r.k:SetText("SR" .. x.rank); r.box:SetItem(x.id); r.box:Show()
      r.t:SetText(x.got and (MUTED .. CF.itemName(x.id) .. "  obtenue|r") or (qcol(x.id) .. CF.itemName(x.id) .. "|r")); r:Show()
    elseif i == 1 then r.id = nil; r.k:SetText(""); r.box:Hide(); r.t:SetText(MUTED .. "Aucune pièce.|r"); r:Show()
    else r:Hide() end
  end
  M.edit:Style("plate"); M.edit:SetLabel("Ouvrir l'onglet Mes Smart SR")
  -- une ligne par inscrit (retenus si la composition est verrouillée) : clic = sa liste complète dans une fenêtre
  local list, filled = UI.boardPlayers(e.raid, e)
  for _, x in ipairs(list) do if x.n > 0 then filled = filled + 1 end end
  M.reqT:SetText(up("Listes des inscrits") .. "  " .. filled .. " / " .. #list)
  M.req:set(list, UI.fillPlayerRow)
  if #list == 0 then M.reqE:Show() else M.reqE:Hide() end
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
function UI.fillPlayerRow(r, x)
  r.n:SetText(nameCol(x.name) .. (x.pug and (MUTED .. " PU|r") or ""))
  if x.first then r.box:SetItem(x.first.id); r.box:Show(); r.t:SetText(qcol(x.first.id) .. CF.itemName(x.first.id) .. "|r") else r.box:Hide(); r.t:SetText("") end
  r.c:SetText(x.n > 0 and (GOLD .. x.n .. " SR|r") or (WARN .. "pas de liste|r"))
end

-------------------------------------------------------------------------------
-- Fenêtre des Smart SR : à gauche les joueurs (ou les pièces), à droite la liste complète de celui qu'on a choisi
-------------------------------------------------------------------------------
local board
local RAID_SHORT3 = { barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }
function UI.openBoard(o)
  o = o or {}
  if not board then
    board = U.window("CompagnonForeverBoard", 640, 500, "Smart SR du raid")
    board:SetFrameStrata("DIALOG"); board:SetPoint("CENTER", 0, 10); board.st = {}
    board.raidB = {}
    for i, k in ipairs(G.RAID_ORDER) do
      local b = skinButton(board, 92, 22, RAID_SHORT3[k] or k, function() board.st.raid = k; board.st.item = nil; UI.fillBoard() end, 10)
      b:SetPoint("TOPRIGHT", -12 - (3 - i) * 94, -44); b.k = k; board.raidB[i] = b
    end
    board.byP = skinButton(board, 100, 22, "Par joueur", function() board.st.mode = "player"; UI.fillBoard() end, 11); board.byP:SetPoint("TOPLEFT", 12, -44)
    board.byI = skinButton(board, 100, 22, "Par pièce", function() board.st.mode = "item"; UI.fillBoard() end, 11); board.byI:SetPoint("LEFT", board.byP, "RIGHT", 2, 0)
    board.left = card(board, "Joueurs"); board.left:SetPoint("TOPLEFT", 12, -74); board.left:SetSize(272, 384)
    board.ll = rows(board.left, 13, 25, 256, function(r)
      r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetColorTexture(hex(C.bronzeL)); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
      r.box = iconBox(r, 20); r.box:SetPoint("LEFT", 6, 0)
      r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 32, 0); r.n:SetWidth(150)
      r.c = text(r, 10, C.ink); r.c:SetPoint("RIGHT", -6, 0); r.c:SetJustifyH("RIGHT")
      r:SetScript("OnClick", function(self)
        local st = board.st
        if st.mode == "item" then st.item = self.x.id else st.player = self.x.name end
        board.rl.off = 0; UI.fillBoard()
      end)
      r.tip = function(self) if self.x.id then GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:Show() end end
    end)
    board.ll.f:SetPoint("TOPLEFT", 8, -28)
    board.lE = text(board.left, 11, C.muted); board.lE:SetPoint("TOP", 0, -120); board.lE:SetWidth(230); board.lE:SetWordWrap(true); board.lE:SetJustifyH("CENTER")
    board.right = card(board, " "); board.right:SetPoint("TOPLEFT", 292, -74); board.right:SetSize(336, 384)
    board.rl = rows(board.right, 11, 29, 320, function(r)
      r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(42)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 50, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 80, -2); r.t:SetWidth(236)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 80, -16); r.s:SetWidth(236)
      r.tip = function(self) local id = self.x.id; if id then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. id); GameTooltip:Show() end end
      -- une pièce : qui d'autre la veut ; un joueur : toute sa liste
      r:SetScript("OnClick", function(self)
        local st = board.st
        if st.mode == "item" then st.mode, st.player = "player", self.x.name else st.mode, st.item = "item", self.x.id end
        board.rl.off = 0; UI.fillBoard()
      end)
    end)
    board.rl.f:SetPoint("TOPLEFT", 8, -28)
    board.rE = text(board.right, 11, C.muted); board.rE:SetPoint("TOP", 0, -120); board.rE:SetWidth(290); board.rE:SetWordWrap(true); board.rE:SetJustifyH("CENTER")
    board.hint = text(board, 10, C.muted); board.hint:SetPoint("BOTTOMLEFT", 14, 16)
    board.edit = skinButton(board, 150, 24, "Modifier", function()
      local st = board.st; UI.openSmart(st.raid, st.player)
    end, 11); board.edit:SetPoint("BOTTOMRIGHT", -12, 10)
  end
  local e = o.event
  local ev = G.active(G.currentRaid()) or G.selected()
  board.st = { raid = e and e.raid or G.currentRaid() or (ev and ev.raid) or "hyjal", ev = e and e.id, mode = (o.item or o.byItem) and "item" or "player",
    player = o.player and short(o.player) or nil, item = o.item }
  board.ll.off, board.rl.off = 0, 0
  UI.fillBoard(); board:Show(); board:Raise()
end
function UI.fillBoard()
  local st, SM = board.st, CF.smart
  local e = G.event(st.ev); if e and (e.deleted or e.raid ~= st.raid) then e = nil end
  for _, b in ipairs(board.raidB) do b:Style(b.k == st.raid and "ribbon" or "dark") end
  board.byP:Style(st.mode == "player" and "ribbon" or "dark"); board.byI:Style(st.mode == "item" and "ribbon" or "dark")
  local players = UI.boardPlayers(st.raid, e)
  local who = {}; for _, x in ipairs(players) do who[x.name] = true end
  board.edit:Hide()
  if st.mode == "player" then
    if st.player and not who[st.player] then
      table.insert(players, 1, { name = st.player, n = #SM.effective(st.raid, st.player), pug = SM.isPug(st.raid, st.player) })
    end
    st.player = st.player or (players[1] and players[1].name)
    board.left.title:SetText(up(e and "Inscrits" or "Joueurs") .. "  " .. #players)
    board.ll:set(players, function(r, x)
      r.box:Hide(); r.n:SetPoint("LEFT", 12, 0); r.n:SetText(nameCol(x.name) .. (x.pug and (MUTED .. " PU|r") or ""))
      r.c:SetText(x.n > 0 and (GOLD .. x.n .. " SR|r") or (WARN .. "pas de liste|r"))
      if x.name == st.player then r.mark:Show() else r.mark:Hide() end
    end)
    board.lE:SetText("Aucune liste pour ce raid.")
    if #players == 0 then board.lE:Show() else board.lE:Hide() end
    local l = st.player and SM.effective(st.raid, st.player) or {}
    board.right.title:SetText(st.player and up(st.player) or "")
    board.rl:set(l, function(r, x)
      r.k:SetText("SR" .. x.rank); r.box:SetItem(x.id); r.box:Show()
      r.t:SetPoint("TOPLEFT", 80, -2); r.s:SetPoint("TOPLEFT", 80, -16)
      r.t:SetText((x.got and MUTED or qcol(x.id)) .. CF.itemName(x.id) .. "|r")
      r.s:SetText(x.got and (GREEN .. "obtenue ce soir|r") or (CF.itemSource(x.id):gsub("^[^,]*, ", "")))
    end)
    board.rE:SetText(st.player and "Pas encore de liste pour ce raid." or "")
    if #l == 0 then board.rE:Show() else board.rE:Hide() end
    local mine = st.player == CF.me()
    local pug = st.player and (SM.isPug(st.raid, st.player) or (e and G.isPug(e, st.player)))
    if not mine and pug and G.canLead() then board.edit:Show(); board.edit:SetLabel("Modifier sa liste") end
    board.hint:SetText(#l > 0 and "Clic sur une pièce : voir qui d'autre la veut." or "")
  else
    local items = {}
    for _, id in ipairs(G.RAIDS[st.raid].ids) do
      local c = SM.candidates(id, function(n) return who[short(n)] end)
      if #c > 0 then items[#items + 1] = { id = id, c = c } end
    end
    table.sort(items, function(a, b)
      if a.c[1].rank ~= b.c[1].rank then return a.c[1].rank < b.c[1].rank end
      if #a.c ~= #b.c then return #a.c > #b.c end
      return a.id < b.id
    end)
    st.item = st.item or (items[1] and items[1].id)
    local sel; for _, x in ipairs(items) do if x.id == st.item then sel = x end end
    board.left.title:SetText(up("Pièces demandées") .. "  " .. #items)
    board.ll:set(items, function(r, x)
      r.box:SetItem(x.id); r.box:Show(); r.n:SetPoint("LEFT", 32, 0); r.n:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
      r.c:SetText(GOLD .. "SR" .. x.c[1].rank .. "|r" .. MUTED .. " · " .. #x.c .. "|r")
      if x.id == st.item then r.mark:Show() else r.mark:Hide() end
    end)
    board.lE:SetText("Aucune pièce demandée pour ce raid.")
    if #items == 0 then board.lE:Show() else board.lE:Hide() end
    board.right.title:SetText(st.item and up(CF.itemName(st.item)) or "")
    local c = sel and sel.c or {}
    board.rl:set(c, function(r, x) UI.fillRankRow(r, x, c) end)
    board.rE:SetText(st.item and "Personne ne la demande." or "")
    if #c == 0 then board.rE:Show() else board.rE:Hide() end
    board.hint:SetText(#c > 0 and "Clic sur un joueur : voir toute sa liste." or "")
  end
end
-- un joueur dans le classement d'une pièce
function UI.fillRankRow(r, x, c)
  local top = 0; for _, y in ipairs(c) do if y.rank == c[1].rank then top = top + 1 end end
  r.k:SetText("SR" .. x.rank); r.box:Hide()
  r.t:SetPoint("TOPLEFT", 50, -2); r.s:SetPoint("TOPLEFT", 50, -16)
  r.t:SetText(nameCol(x.name) .. (x.pug and (MUTED .. "  PU|r") or ""))
  r.s:SetText(x.rank == c[1].rank and (top == 1 and (GREEN .. "prioritaire|r") or (GOLD .. "à égalité : /rand|r")) or "ensuite")
end

-------------------------------------------------------------------------------
-- Fenêtre du butin (maître du butin) : à gauche les pièces tombées et qui gagne, à droite tout le classement SR de la pièce choisie
-------------------------------------------------------------------------------
local loot
function CF.lootShown() return loot and loot:IsShown() end
local function buildLoot()
  loot = U.window("CompagnonForeverLoot", 620, 372, "Butin : Smart SR")
  loot:SetPoint("CENTER", 0, 120); loot:SetFrameStrata("DIALOG"); loot.st = {}
  loot.left = card(loot, "Pièces tombées"); loot.left:SetPoint("TOPLEFT", 12, -44); loot.left:SetSize(290, 282)
  loot.ll = rows(loot.left, 5, 45, 274, function(r)
    r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetColorTexture(hex(C.bronzeL)); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r.box = iconBox(r, 36); r.box:SetPoint("LEFT", 7, 0)
    r.t = text(r, 12, C.ink); r.t:SetPoint("TOPLEFT", 50, -6); r.t:SetWidth(220)
    r.s = text(r, 11, C.ink); r.s:SetPoint("TOPLEFT", 50, -25); r.s:SetWidth(220)
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink(self.x.link or ("item:" .. self.x.id)); GameTooltip:Show() end
    r:SetScript("OnClick", function(self)
      if self.x.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.x.link); return end
      loot.st.id = self.x.id; loot.rl.off = 0; CF.showLoot()
    end)
  end)
  loot.ll.f:SetPoint("TOPLEFT", 8, -28)
  loot.right = card(loot, "Qui la veut"); loot.right:SetPoint("TOPLEFT", 310, -44); loot.right:SetSize(298, 282)
  loot.win = text(loot.right, 13, C.ink); loot.win:SetPoint("TOPLEFT", 10, -28); loot.win:SetWidth(278); loot.win:SetWordWrap(true); loot.win:SetHeight(32)
  loot.rl = rows(loot.right, 8, 23, 282, function(r)
    r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(42)
    r.t = text(r, 12, C.ink); r.t:SetPoint("LEFT", 50, 0); r.t:SetWidth(150)
    r.s = text(r, 10, C.muted); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(short(self.x.name)); GameTooltip:AddLine(MUTED .. "Clic : voir toute sa liste Smart SR|r", 1, 1, 1); GameTooltip:Show() end
    r:SetScript("OnClick", function(self) UI.openBoard({ player = self.x.name }) end)
  end)
  loot.rl.f:SetPoint("TOPLEFT", 8, -64)
  loot.say = skinButton(loot, 180, 26, "Annoncer au raid", function() local x = loot.st.x; if x then G.announceItem(x.id, x.link) end end, 11, TITLE7); loot.say:SetPoint("BOTTOMRIGHT", -12, 12)
  loot.clear = skinButton(loot, 80, 26, "Vider", function() CF.clearLoot(); loot:Hide() end, 11); loot.clear:SetPoint("BOTTOMLEFT", 12, 12)
  loot.hint = text(loot, 10, C.muted); loot.hint:SetPoint("LEFT", loot.clear, "RIGHT", 10, 0); loot.hint:SetText("Seuls les joueurs présents comptent.")
end
function CF.showLoot(force)
  if not loot then buildLoot() end
  if #CF.lootItems == 0 then if force then print(GOLD .. "Compagnon Forever|r : aucune pièce demandée n'est tombée pour l'instant.") end; loot:Hide(); return end
  local present, list = CF.smart.inRaidFilter(), {}
  for i, x in ipairs(CF.lootItems) do
    local best, win, all = CF.smart.verdict(x.id, present)
    list[i] = { id = x.id, link = x.link, i = i, t = x.t, best = best, win = win, all = all }
  end
  -- les pièces avec une SR d'abord, puis les plus récentes
  table.sort(list, function(a, b) if (a.best and 1 or 0) ~= (b.best and 1 or 0) then return a.best ~= nil end return a.i < b.i end)
  -- nouvelle pièce : on se place dessus (la première demandée parmi celles du même corps)
  local newest = CF.lootItems[1].t
  if loot.st.seen ~= newest then
    loot.st.seen, loot.st.id = newest, nil; loot.ll.off, loot.rl.off = 0, 0
    for _, x in ipairs(list) do if x.t == newest then loot.st.id = x.id; break end end
  end
  local sel; for _, x in ipairs(list) do if x.id == loot.st.id then sel = x end end
  sel = sel or list[1]; loot.st.id, loot.st.x = sel.id, sel
  loot.left.title:SetText(up("Pièces tombées") .. "  " .. #list)
  loot.ll:set(list, function(r, x)
    r.box:SetItem(x.id); r.t:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
    r.s:SetText(not x.best and (MUTED .. "aucune SR : jet libre|r") or (#x.win == 1 and (GREEN .. "SR" .. x.best .. " · " .. short(x.win[1].name) .. "|r") or (GOLD .. "SR" .. x.best .. " · /rand à " .. #x.win .. "|r")))
    if x.id == sel.id then r.mark:Show() else r.mark:Hide() end
  end)
  if not sel.best then loot.win:SetText(MUTED .. "Aucune SR parmi les présents : jet libre.|r")
  elseif #sel.win == 1 then loot.win:SetText(GREEN .. short(sel.win[1].name) .. " l'emporte (SR" .. sel.best .. ").|r")
  else loot.win:SetText(GOLD .. "Égalité en SR" .. sel.best .. " : /rand entre les " .. #sel.win .. " premiers.|r") end
  local rk, seen = {}, {}
  for _, c in ipairs(sel.all) do seen[short(c.name)] = true; rk[#rk + 1] = c end
  -- sans SR mais la pièce est dans leur liste BiS
  for _, n in ipairs(CF.needers(sel.id)) do if not n.has and not seen[short(n.name)] and CF.inGroup(n.name) then rk[#rk + 1] = { name = n.name, bis = true } end end
  loot.rl:set(rk, function(r, x)
    r.k:SetText(x.bis and (MUTED .. "BiS|r") or ("SR" .. x.rank))
    r.t:SetText(nameCol(x.name) .. (x.pug and (MUTED .. "  PU|r") or ""))
    r.s:SetText(x.bis and "sans SR" or (x.rank == sel.best and (#sel.win == 1 and (GREEN .. "gagne|r") or (GOLD .. "/rand|r")) or ""))
  end)
  loot.say:Style("plate"); if G.canLead() or G.canAnnounce() then loot.say:Show() else loot.say:Hide() end
  loot:Show()
end

-- Éditeur d'une liste Smart SR : la mienne (onglet « Mes Smart SR »), ou celle d'un PU (fenêtre, officier)
local smartF, mineF   -- fenêtre d'un PU ; page de l'onglet
local RAID_SHORT2 = { barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" }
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
    F = CreateFrame("Frame", "CompagnonForeverSmart", UIParent); F:SetSize(660, 540); F:SetFrameStrata("DIALOG"); F:SetPoint("CENTER", 0, 10)
    F:EnableMouse(true); F:SetMovable(true); F:RegisterForDrag("LeftButton"); F:SetClampedToScreen(true)
    F:SetScript("OnDragStart", F.StartMoving); F:SetScript("OnDragStop", F.StopMovingOrSizing)
    fill(F, C.bgTop, C.bgBot); border(F, C.bronze); border(F, "#000000", 0.6, 1)
  end
    F.st = {}
    F.title = text(F, 14, C.gold, TITLE7); F.title:SetPoint("TOPLEFT", 14, -12)
    F.sub = text(F, 10, C.muted); F.sub:SetPoint("TOPLEFT", 14, -32); F.sub:SetWidth(page and 540 or 330); F.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, F); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() F:Hide() end)
    if page then close:Hide() end
    F.raidB = {}
    for i, k in ipairs(G.RAID_ORDER) do
      local b = skinButton(F, 92, 22, RAID_SHORT2[k] or k, function() UI.saveSmart(F); F.st.raid = k; F.st.note = nil; UI.loadSmart(F); UI.fillSmart(F) end, 10)
      b:SetPoint("TOPRIGHT", (page and -12 or -34) - (3 - i) * 94, -10); b.k = k; F.raidB[i] = b
    end
    -- à gauche : la liste classée
    F.left = card(F, "Ma liste"); F.left:SetPoint("TOPLEFT", page and 10 or 12, K.ty); F.left:SetSize(K.lw, K.h)
    F.ml = rows(F.left, K.ml, 30, K.lw - 16, function(r)
      r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.k = text(r, 12, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(36)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 42, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 72, -2); r.t:SetWidth(K.tx)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 72, -16); r.s:SetWidth(K.tx)
      r.upB = arrowButton(r, true, function() UI.moveSmart(F, r.x.i, -1) end); r.upB:SetPoint("RIGHT", -46, 0)
      r.dnB = arrowButton(r, false, function() UI.moveSmart(F, r.x.i, 1) end); r.dnB:SetPoint("RIGHT", -24, 0)
      r.del = skinButton(r, 20, 20, "×", function() UI.removeSmart(F, r.x.i) end, 12); r.del:SetPoint("RIGHT", -2, 0)
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "Flèches : monter ou descendre · Maj+clic sur la flèche du haut : passer en SR1|r", 1, 1, 1, true); GameTooltip:Show() end
    end)
    F.ml.f:SetPoint("TOPLEFT", 8, -28)
    F.empty = text(F.left, 11, C.muted); F.empty:SetPoint("TOP", 0, -120); F.empty:SetWidth(270); F.empty:SetWordWrap(true); F.empty:SetJustifyH("CENTER")
    -- à droite : les pièces du raid, avec recherche
    F.right = card(F, "Pièces du raid"); F.right:SetPoint("TOPLEFT", F.left, "TOPRIGHT", 8, 0); F.right:SetSize(K.rw, K.h)
    local sb = CreateFrame("Frame", nil, F.right); sb:SetPoint("TOPLEFT", 8, -26); sb:SetSize(K.rw - 126, 22); fill(sb, "#061114"); border(sb, C.bronze)
    local eb = CreateFrame("EditBox", nil, sb); eb:SetPoint("TOPLEFT", 6, -1); eb:SetPoint("BOTTOMRIGHT", -6, 1)
    eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, ""); eb:SetTextColor(hex(C.ink)); eb:SetAutoFocus(false)
    eb.ph = text(sb, 11, C.muted); eb.ph:SetPoint("LEFT", 7, 0); eb.ph:SetText("Rechercher : pièce ou boss")
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end); eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnTextChanged", function(self) if (self:GetText() or "") == "" then self.ph:Show() else self.ph:Hide() end; F.il.off = 0; UI.fillSmart(F) end)
    F.search = eb
    F.mineB = skinButton(F.right, 52, 22, "Ma spé", function() F.st.all = false; UI.fillSmart(F) end, 10); F.mineB:SetPoint("LEFT", sb, "RIGHT", 4, 0)
    F.allB = skinButton(F.right, 52, 22, "Toutes", function() F.st.all = true; UI.fillSmart(F) end, 10); F.allB:SetPoint("LEFT", F.mineB, "RIGHT", 2, 0)
    F.il = rows(F.right, K.il, 30, K.rw - 16, function(r)
      r.box = iconBox(r, 24); r.box:SetPoint("LEFT", 2, 0)
      r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 30, -2); r.t:SetWidth(K.dx)
      r.s = text(r, 9, C.muted); r.s:SetPoint("TOPLEFT", 30, -16); r.s:SetWidth(K.dx)
      r.d = text(r, 10, C.ink); r.d:SetPoint("RIGHT", -6, 0); r.d:SetJustifyH("RIGHT")
      r.add = skinButton(r, 66, 20, "+ Ajouter", function() UI.addSmart(F, r.x.id) end, 10); r.add:SetPoint("RIGHT", -4, 0)
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "« + Ajouter » : la mettre dans votre liste|r", 1, 1, 1); GameTooltip:Show() end
      r:SetScript("OnClick", function(self) UI.addSmart(F, self.x.id) end)
    end)
    F.il.f:SetPoint("TOPLEFT", 8, -54)
    F.auto = skinButton(F, 230, 28, "Me proposer une liste", function() UI.proposeSmart(F) end, 11, TITLE7); F.auto:SetPoint("BOTTOMLEFT", page and 10 or 14, page and 12 or 14)
    F.auto.tip = "Remplit votre liste jusqu'à la limite fixée par les officiers : vos pièces BiS de ce raid, puis la meilleure pièce pour chaque emplacement, puis les suivantes. Ce que vous avez déjà choisi reste en haut."
    F.done = skinButton(F, 110, 28, "Terminé", function() F:Hide() end, 12, TITLE7); F.done:SetPoint("BOTTOMRIGHT", -14, 14)
    if page then F.done:Hide() end
    F.state = text(F, 11, C.muted); F.state:SetPoint("LEFT", F.auto, "RIGHT", 12, 0); F.state:SetWidth(page and 580 or 270)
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
  F.search:SetText("")
  UI.loadSmart(F); UI.fillSmart(F); F:Show()
end
function UI.buildMySmart(page) mineF = buildSmart(page) end
function UI.refreshMySmart()
  local F = mineF
  if not F.st.raid then F.search:SetText(""); local e = G.selected(); F.st.raid = G.currentRaid() or (e and e.raid) or "hyjal" end
  if not F.st.dirty then UI.loadSmart(F) end
  UI.fillSmart(F)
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
  local ids = {}; for _, id in ipairs(st.ids) do ids[#ids + 1] = id end
  if st.pug then CF.smart.setPug(st.raid, st.pug, ids) else CF.smart.setMine(st.raid, ids) end
  st.dirty = false
  if F:IsShown() then UI.fillSmart(F) end
end
function UI.addSmart(F, id)
  local st = F.st
  for _, x in ipairs(st.ids) do if x == id then return end end
  if st.full then print(GOLD .. "Compagnon Forever|r : " .. CF.smart.limit(st.raid) .. " pièces au maximum pour ce raid. Retirez-en une avant d'en ajouter."); return end
  st.ids[#st.ids + 1] = id; st.dirty = true; UI.fillSmart(F)
end
function UI.removeSmart(F, i) F.st.note = nil; table.remove(F.st.ids, i); F.st.dirty = true; UI.fillSmart(F) end
function UI.moveSmart(F, i, d)
  local l = F.st.ids
  if d < 0 and IsShiftKeyDown() then local id = table.remove(l, i); table.insert(l, 1, id)
  else local j = i + d; if j < 1 or j > #l then return end; l[i], l[j] = l[j], l[i] end
  F.st.dirty = true; UI.fillSmart(F)
end
function UI.fillSmart(F)
  local st = F.st; local R = G.RAIDS[st.raid]; if not R then return end
  for _, b in ipairs(F.raidB) do b:Style(b.k == st.raid and "ribbon" or "dark") end
  F.title:SetText(up(st.pug and ("Smart SR de " .. CF.short(st.pug)) or "Ma liste Smart SR"))
  F.sub:SetText("1. Ajoutez vos pièces à droite.   2. Mettez en haut celle que vous voulez le plus (SR1).   3. C'est tout : la liste sert à chaque raid.")
  F.left.title:SetText(up(st.pug and "Sa liste" or "Ma liste") .. "  " .. #st.ids)
  -- liste : rangs comme au butin (une pièce obtenue avant la soirée en cours ne compte plus)
  local name = st.pug or CF.me()
  local rows_, rank, rankOf = {}, 0, {}
  local max = CF.smart.limit(st.raid)
  for i, id in ipairs(st.ids) do
    local got = CF.smart.gotAt(name, id)
    local old = got and got < time() - 12 * 3600
    if not old then rank = rank + 1 end
    local over = not old and rank > max
    rankOf[id] = old and "" or (over and "hors limite" or ("SR" .. rank))
    rows_[#rows_ + 1] = { i = i, id = id, rank = (not old and not over) and rank or nil, over = over, got = got }
  end
  st.full = rank >= max
  F.left.title:SetText(up(st.pug and "Sa liste" or "Ma liste") .. "  " .. rank .. " / " .. max)
  F.ml:set(rows_, function(r, x)
    r.k:SetText(x.rank and ("SR" .. x.rank) or "")
    r.box:SetItem(x.id)
    r.t:SetText(((x.got or x.over) and MUTED or qcol(x.id)) .. CF.itemName(x.id) .. "|r")
    r.s:SetText(x.over and (WARN .. "au-delà de la limite : ne compte pas|r") or x.got and (GREEN .. "obtenue le " .. date("%d/%m", x.got) .. "|r" .. MUTED .. (x.rank and " · garde son rang ce soir" or " · ne compte plus") .. "|r") or (CF.itemSource(x.id):gsub("^[^,]*, ", "")))
  end)
  F.empty:SetText(st.pug and "Ajoutez ses pièces à droite, dans l'ordre qu'il vous a donné." or "Votre liste est vide.\n\nPas envie de chercher ? Cliquez sur « Me proposer " .. max .. " pièces » en bas : la liste se remplit toute seule selon votre personnage.")
  if #st.ids == 0 then F.empty:Show() else F.empty:Hide() end
  -- pièces du raid
  local inList = {}; for i, id in ipairs(st.ids) do inList[id] = i end
  local q = UI.norm(F.search:GetText() or "")
  local spec = CF.mainSpec(); local slots = (not st.pug) and mySlotsOf(spec) or {}
  local items = {}
  for _, id in ipairs(R.ids) do
    local keep = st.all or st.pug or slots[id] ~= nil
    if keep and q ~= "" then
      local it = D.items[id]; local src = CF.itemSource(id)
      local enc = ""; for npc, n2 in pairs(UI.ENCOUNTER) do if string.find(src, npc, 1, true) then enc = n2 end end
      keep = string.find(UI.norm(CF.itemName(id)), q, 1, true) or string.find(UI.norm(it and it[2] or ""), q, 1, true) or string.find(UI.norm(src), q, 1, true) or string.find(UI.norm(enc), q, 1, true)
    end
    if keep then items[#items + 1] = { id = id, src = CF.itemSource(id), inList = inList[id] } end
  end
  table.sort(items, function(a, b) if a.src ~= b.src then return a.src < b.src end return CF.itemName(a.id) < CF.itemName(b.id) end)
  F.mineB:Style((st.all or st.pug) and "dark" or "ribbon"); F.allB:Style((st.all or st.pug) and "ribbon" or "dark")
  if st.pug then F.mineB:Hide() else F.mineB:Show() end
  F.right.title:SetText(up("Pièces du raid") .. "  " .. #items)
  F.il:set(items, function(r, x)
    r.box:SetItem(x.id)
    r.t:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
    r.s:SetText((x.src:gsub("^[^,]*, ", "")))
    if x.inList then r.add:Hide(); r.d:SetText(GOLD .. rankOf[x.id] .. "|r") elseif st.full then r.add:Hide(); r.d:SetText("") else r.add:Show(); r.d:SetText("") end
  end)
  F.done:Style("plate")
  if st.pug then F.auto:Hide() else F.auto:Show(); F.auto:Style(#st.ids == 0 and "plate" or "dark"); F.auto:SetLabel(rank == 0 and ("Me proposer " .. max .. " pièces") or ("Compléter jusqu'à " .. max .. " pièces")); F.auto:SetAlpha(st.full and 0.4 or 1) end
  F.state:SetText(#st.ids == 0 and "" or st.full and (GOLD .. "Liste complète : " .. max .. " pièces au maximum|r") or st.note and (GOLD .. st.note .. "|r") or (GREEN .. CHECK .. " Enregistré automatiquement|r"))
  -- sauvegarde automatique, une seconde après le dernier changement
  if st.dirty and not st.saving then
    st.saving = true
    C_Timer.After(1, function() st.saving = false; if F.st == st then UI.saveSmart(F) end end)
  end
end
-- Pièces de ce raid utiles à ma spé 1, de la plus à la moins utile, sans celles que j'ai déjà :
-- d'abord celles de ma liste calculée, puis la meilleure du raid pour chaque emplacement, puis la deuxième, etc.
-- Une pièce qui n'améliore pas ce que je porte n'est jamais proposée.
function UI.smartRanking(raid)
  local O, R, spec = CF.opt, G.RAIDS[raid], CF.mainSpec()
  if not D.opt[spec] then return {} end
  local sel, info = O.forMe(spec, "raid", CF.faction())
  local slots, worn, th = mySlotsOf(spec), O.worn(spec), (O.talentHit(spec))
  local base = O.score(spec, worn, th)
  local pick = {}; for slot, id in pairs(sel) do pick[id] = math.max(pick[id] or 0, info[slot] and info[slot].gain or 0) end
  local by, list = {}, {}
  for _, id in ipairs(R.ids) do
    if slots[id] and not CF.ownState(id) and not CF.smart.gotAt(CF.me(), id) then
      local best, group
      for _, slot in ipairs(slots[id]) do
        if not (slot == "offhand" and O.isTwo(worn.weapon)) then
          local keep = worn[slot]; worn[slot] = id
          local g = O.score(spec, worn, th) - base; worn[slot] = keep
          if not best or g > best then best, group = g, (slot:gsub("%d$", "")) end
        end
      end
      if pick[id] or (best and best > 1e-6) then
        local x = { id = id, g = best or 0, pick = pick[id], group = group or slots[id][1]:gsub("%d$", "") }
        list[#list + 1] = x; by[x.group] = by[x.group] or {}; table.insert(by[x.group], x)
      end
    end
  end
  local function better(a, b)
    if (a.pick and 1 or 0) ~= (b.pick and 1 or 0) then return a.pick ~= nil end
    if a.pick and a.pick ~= b.pick then return a.pick > b.pick end
    if a.g ~= b.g then return a.g > b.g end
    return a.id < b.id
  end
  for grp, l in pairs(by) do
    table.sort(l, better)
    local per = (grp == "ring" or grp == "trinket") and 2 or 1
    for i, x in ipairs(l) do x.round = x.pick and 0 or math.ceil(i / per) end
  end
  table.sort(list, function(a, b) if a.round ~= b.round then return a.round < b.round end return better(a, b) end)
  return list
end
-- remplit la liste jusqu'à la limite des officiers
function UI.proposeSmart(F)
  local st = F.st; if st.pug or st.full then return end
  local have = {}; for _, id in ipairs(st.ids) do have[id] = true end
  local name, n, max, added = CF.me(), 0, CF.smart.limit(st.raid), 0
  for _, id in ipairs(st.ids) do local t = CF.smart.gotAt(name, id); if not t or t >= time() - 12 * 3600 then n = n + 1 end end
  for _, x in ipairs(UI.smartRanking(st.raid)) do
    if n >= max then break end
    if not have[x.id] then n = n + 1; added = added + 1; st.ids[#st.ids + 1] = x.id; st.dirty = true end
  end
  st.note = n < max and (n .. " pièces : les autres de ce raid n'améliorent pas ce que vous portez.") or nil
  UI.fillSmart(F)
end

local comp
function UI.openComp()
  local e = G.selected(); if not e or not G.canLead() then return end
  if not comp then
    comp = CreateFrame("Frame", "CompagnonForeverComp", UIParent); comp:SetSize(340, 404); comp:SetFrameStrata("DIALOG"); comp:SetPoint("CENTER", 220, 20)
    comp:EnableMouse(true); comp:SetMovable(true); comp:RegisterForDrag("LeftButton"); comp:SetClampedToScreen(true)
    comp:SetScript("OnDragStart", comp.StartMoving); comp:SetScript("OnDragStop", comp.StopMovingOrSizing)
    fill(comp, C.bgTop, C.bgBot); border(comp, C.bronze); border(comp, "#000000", 0.6, 1)
    comp.title = text(comp, 13, C.gold, TITLE7); comp.title:SetPoint("TOPLEFT", 12, -12)
    comp.sub = text(comp, 10, C.muted); comp.sub:SetPoint("TOPLEFT", 12, -30); comp.sub:SetWidth(316); comp.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, comp); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() comp:Hide() end)
    local head = CreateFrame("Frame", nil, comp); head:SetPoint("TOPLEFT", 10, -62); head:SetSize(320, 20); fill(head, C.plateA, C.plateB)
    for _, h in ipairs({ { "CLASSE", 6 }, { "RETENUS", 118 }, { "INSCRITS", 180 }, { "PLACES", 252 } }) do local fs = text(head, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1]) end
    comp.rows = {}
    for i, cls in ipairs(G.CLASS_ORDER) do
      local r = CreateFrame("Frame", nil, comp); r:SetSize(320, 28); r:SetPoint("TOPLEFT", 10, -84 - (i - 1) * 29)
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(i % 2 == 0 and C.tile or "#0d262d"))
      r.n = text(r, 12, C.ink); r.n:SetPoint("LEFT", 6, 0)
      r.inn = text(r, 12, C.ink); r.inn:SetPoint("LEFT", 118, 0)
      r.sig = text(r, 12, C.muted); r.sig:SetPoint("LEFT", 180, 0)
      r.minus = skinButton(r, 22, 20, "-", function() local e2 = G.selected(); local q = e2.quota and e2.quota[cls]; if q then G.setQuota(e2, cls, q > 0 and q - 1 or nil) end end, 12); r.minus:SetPoint("LEFT", 232, 0)
      r.q = text(r, 12, C.ink); r.q:SetPoint("LEFT", 258, 0); r.q:SetWidth(30); r.q:SetJustifyH("CENTER")
      r.plus = skinButton(r, 22, 20, "+", function() local e2 = G.selected(); local q = e2.quota and e2.quota[cls]; G.setQuota(e2, cls, q and q + 1 or math.max(1, G.lineCounts(e2).cls[cls] or 0)) end, 12); r.plus:SetPoint("LEFT", 292, 0)
      r.minus.tip = "Moins une place. Sous 0 : plus de limite pour la classe."; r.plus.tip = "Une place de plus pour la classe (0 : classe fermée)."
      r.cls = cls; comp.rows[i] = r
    end
    comp.auto = skinButton(comp, 200, 26, "Retenir automatiquement", function() G.autoFill(G.selected()) end, 11, TITLE7); comp.auto:SetPoint("BOTTOMLEFT", 12, 14)
    comp.auto.tip = "Retient les inscrits Présent, puis En retard, puis Peut-être, par ordre d'inscription, dans les places par classe et la taille du raid. Les autres passent remplaçants."
    comp.clear = skinButton(comp, 106, 26, "Tout effacer", function() local e2 = G.selected(); for name in pairs(e2.lineup or {}) do G.setLine(e2, name, nil) end end, 10); comp.clear:SetPoint("LEFT", comp.auto, "RIGHT", 10, 0)
  end
  UI.fillComp(); comp:Show()
end
function UI.fillComp()
  if not comp then return end
  local e = G.selected(); if not e then comp:Hide(); return end
  local lc = G.lineCounts(e)
  comp.title:SetText(up("Composition · " .. G.raidName(e.raid)))
  comp.sub:SetText(dayLong(e.t) .. " · " .. lc.total .. " / " .. (G.SIZE[e.raid] or 40) .. " retenus, " .. lc.bench .. " remplaçant" .. (lc.bench > 1 and "s" or "") .. ". Places vides : pas de limite pour la classe.")
  for _, r in ipairs(comp.rows) do
    local q = e.quota and e.quota[r.cls]
    local n = lc.cls[r.cls] or 0
    r.n:SetText(classCol(r.cls) .. ((D.classes[r.cls] and D.classes[r.cls].n) or r.cls) .. "|r")
    r.inn:SetText((q and n > q) and (WARN .. n .. "|r") or ((q and n == q) and (GREEN .. n .. "|r") or tostring(n)))
    r.sig:SetText(tostring(lc.signed[r.cls] or 0))
    r.q:SetText(q and tostring(q) or (MUTED .. "-|r"))
  end
end

local function buildSR(v)
  v.st = {}   -- choix du meneur pour une nouvelle soirée
  -- colonne gauche : les soirées
  v.listC = card(v, "Soirées"); v.listC:SetPoint("TOPLEFT", 10, 0); v.listC:SetSize(300, 522)
  v.evl = rows(v.listC, 8, 46, 280, function(r)
    r.d = text(r, 12, C.ink); r.d:SetPoint("TOPLEFT", 8, -6)
    r.r = text(r, 11, C.muted); r.r:SetPoint("TOPLEFT", 8, -25); r.r:SetWidth(170)
    r.s = text(r, 11, C.ink); r.s:SetPoint("TOPRIGHT", -8, -6); r.s:SetJustifyH("RIGHT")
    r.n = text(r, 10, C.muted); r.n:SetPoint("TOPRIGHT", -8, -25); r.n:SetJustifyH("RIGHT")
    r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetColorTexture(hex(C.bronzeL)); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r:SetScript("OnClick", function(self) v.mode = nil; G.select(self.x.id) end)
  end)
  v.evl.f:SetPoint("TOPLEFT", 10, -28)
  v.noEv = text(v.listC, 11, C.muted); v.noEv:SetPoint("TOPLEFT", 12, -40); v.noEv:SetWidth(276); v.noEv:SetWordWrap(true); v.noEv:SetSpacing(2)
  v.newEv = skinButton(v.listC, 280, 28, "Nouvelle soirée", function() v.mode = v.mode == "new" and nil or "new"; UI.refresh("sr", v) end, 12, TITLE7)
  v.newEv:SetPoint("BOTTOMLEFT", 10, 40)
  -- membres : pourquoi le bouton n'est pas là
  v.why = text(v.listC, 10, C.muted); v.why:SetPoint("BOTTOMLEFT", 10, 38); v.why:SetWidth(280); v.why:SetWordWrap(true)
  v.calHint = text(v.listC, 10, C.muted); v.calHint:SetPoint("BOTTOMLEFT", 10, 8); v.calHint:SetWidth(280); v.calHint:SetWordWrap(true)
  v.calHint:SetText("Les événements de guilde du calendrier du jeu qui nomment un raid s'ajoutent tout seuls.")

  -- à droite : la soirée choisie
  local R = CreateFrame("Frame", nil, v); R:SetPoint("TOPLEFT", 320, 0); R:SetPoint("BOTTOMRIGHT", -10, 10); v.det = R
  R.head = card(R); R.head:SetPoint("TOPLEFT"); R.head:SetPoint("TOPRIGHT"); R.head:SetHeight(84)
  R.title = text(R.head, 15, C.gold, TITLE7); R.title:SetPoint("TOPLEFT", 12, -10); R.title:SetWidth(296)
  R.when = text(R.head, 12, C.ink); R.when:SetPoint("TOPLEFT", 12, -34); R.when:SetWidth(296)
  R.by = text(R.head, 10, C.muted); R.by:SetPoint("TOPLEFT", 12, -62); R.by:SetWidth(296)
  R.say = skinButton(R.head, 90, 22, "Annoncer", function() G.announceEvent(G.selected()) end, 10); R.say:SetPoint("TOPRIGHT", -10, -10)
  R.del = skinButton(R.head, 90, 22, "Supprimer", function(self)
    if self.armed then self.armed = nil; G.remove(G.selected()) else self.armed = true; self:SetLabel("Confirmer ?"); C_Timer.After(4, function() self.armed = nil; self:SetLabel("Supprimer") end) end
  end, 10)
  R.del:SetPoint("TOPRIGHT", -10, -36)
  R.lockB = skinButton(R.head, 110, 22, "Verrouiller", function() local e = G.selected(); G.setLocked(e, not e.locked) end, 10); R.lockB:SetPoint("TOPRIGHT", -104, -10)
  R.lockB.tip = "Composition verrouillée : seuls les joueurs retenus réservent, et leurs réserves seules comptent au butin."
  R.clsB = skinButton(R.head, 110, 22, "Composition", function() UI.openComp() end, 10); R.clsB:SetPoint("TOPRIGHT", -104, -36)
  R.clsB.tip = "Places par classe, retenir automatiquement les inscrits."
  -- onglets de la soirée
  R.tabsF = CreateFrame("Frame", nil, R); R.tabsF:SetPoint("TOPLEFT", 0, -92); R.tabsF:SetSize(526, 26)
  R.tabB = {}
  for i, t in ipairs({ { "soiree", "Soirée" }, { "prep", "Préparation" }, { "loot", "Butin et présence" } }) do
    local b = skinButton(R.tabsF, 124, 24, up(t[2]), function() v.sub = t[1]; UI.refresh("sr", v) end, 10, TITLE7)
    b:SetPoint("TOPLEFT", (i - 1) * 126, 0); b.k = t[1]; R.tabB[i] = b
  end
  R.action = skinButton(R.tabsF, 140, 24, "", function(self) if self.fn then self.fn() end end, 10); R.action:SetPoint("TOPRIGHT", 0, 0)
  R.subs = {}
  for _, k in ipairs({ "soiree", "prep", "loot" }) do
    local f = CreateFrame("Frame", nil, R); f:SetPoint("TOPLEFT", 0, -124); f:SetPoint("BOTTOMRIGHT", 0, 0); R.subs[k] = f
  end
  local S = R.subs.soiree
  -- mon inscription
  label(S, "Mon inscription", 4, -6)
  R.signB = {}
  for i, k in ipairs(G.STATUS_ORDER) do
    local b = skinButton(S, 92, 24, G.STATUS[k], function() G.sign(G.selected(), k) end, 11)
    b:SetPoint("TOPLEFT", 130 + (i - 1) * 96, 0); b.k = k; R.signB[i] = b
  end
  -- inscrits
  R.who = card(S, "Inscrits"); R.who:SetPoint("TOPLEFT", 0, -32); R.who:SetSize(200, 356)
  R.comp = text(R.who, 10, C.ink); R.comp:SetPoint("TOPLEFT", 10, -26); R.comp:SetWidth(180); R.comp:SetWordWrap(true); R.comp:SetSpacing(2)
  R.wl = rows(R.who, 12, 21, 184, function(r)
    r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 6, 0); r.n:SetWidth(106)
    r.s = text(r, 10, C.ink); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
    r.sb = CreateFrame("Button", nil, r); r.sb:SetPoint("TOPRIGHT"); r.sb:SetPoint("BOTTOMRIGHT"); r.sb:SetWidth(68)
    r.sb:SetScript("OnClick", function(self)
      local x = self:GetParent().x; if not x or not G.canLead() then return end
      local e = G.selected(); local st = G.lineState(e, x.name)
      G.setLine(e, x.name, st == nil and "in" or (st == "in" and "bench" or nil))
    end)
    r.sb:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(MUTED .. "Clic : retenu, puis remplaçant, puis ni l'un ni l'autre.|r", 1, 1, 1, true); GameTooltip:Show() end)
    r.sb:SetScript("OnLeave", GameTooltip_Hide)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.tip = function(self)
      local e = G.selected()
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(short(self.x.name) .. (G.isPug(e, self.x.name) and "  (PU)" or ""))
      local re = CF.roster()[short(self.x.name)]
      if self.x.spec then GameTooltip:AddLine(CF.specShort(self.x.spec) .. (re and re.s2 and (MUTED .. "  ·  spé 2 : " .. CF.specShort(re.s2) .. "|r") or ""), 1, 1, 1) end
      GameTooltip:AddLine(MUTED .. "Clic : voir sa liste Smart SR.|r", 1, 1, 1, true)
      if G.canLead() then GameTooltip:AddLine(MUTED .. "Clic sur son statut, à droite : retenu, puis remplaçant.|r", 1, 1, 1, true) end
      if G.canLead() and G.isPug(e, self.x.name) then GameTooltip:AddLine(MUTED .. "Maj+clic droit : retirer ce PU de la soirée.|r", 1, 1, 1, true) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self, btn)
      local e = G.selected()
      if btn == "RightButton" then if G.canLead() and IsShiftKeyDown() and G.isPug(e, self.x.name) then G.proxyRemove(e, self.x.name) end; return end
      UI.openBoard({ event = e, player = self.x.name })
    end)
  end)
  R.wl.f:SetPoint("TOPLEFT", 8, -64)
  -- soft réserve de la soirée
  R.sr = card(S, "Soft réserve"); R.sr:SetPoint("TOPLEFT", 210, -32); R.sr:SetPoint("TOPRIGHT", 0, -32); R.sr:SetHeight(356)
  R.pugB = skinButton(R.sr, 90, 18, "Ajouter un PU", function() UI.openPug() end, 9); R.pugB:SetPoint("TOPRIGHT", -8, -5)
  R.sayPug = skinButton(R.sr, 90, 18, "Annonce raid", function() local ok, err = G.announcePug(); if not ok and err then print(GOLD .. "Compagnon Forever|r : " .. err) end end, 9)
  R.sayPug:SetPoint("RIGHT", R.pugB, "LEFT", -4, 0)
  R.sayPug.tip = "Écrit dans le canal de raid la commande !sr pour que chacun envoie sa réserve, même sans l'addon."
  R.pugB.tip = "Enregistrer la réserve d'un joueur sans l'addon. Les PU peuvent aussi réserver eux-mêmes : !sr et le lien de la pièce, en chuchotement ou en raid."
  R.srSt = text(R.sr, 11, C.ink); R.srSt:SetPoint("TOPLEFT", 10, -26); R.srSt:SetWidth(296)
  R.lead = CreateFrame("Frame", nil, R.sr); R.lead:SetPoint("TOPLEFT", 0, -44); R.lead:SetSize(316, 26)
  R.m1 = skinButton(R.lead, 46, 20, "1 SR", function() G.update(G.selected(), { max = 1 }) end, 10); R.m1:SetPoint("TOPLEFT", 10, 0)
  R.m2 = skinButton(R.lead, 46, 20, "2 SR", function() G.update(G.selected(), { max = 2 }) end, 10); R.m2:SetPoint("LEFT", R.m1, "RIGHT", 2, 0)
  R.p0 = skinButton(R.lead, 60, 20, "Sans SR+", function() G.update(G.selected(), { plus = 0 }) end, 10); R.p0:SetPoint("LEFT", R.m2, "RIGHT", 8, 0)
  R.p10 = skinButton(R.lead, 52, 20, "SR+ 10", function() G.update(G.selected(), { plus = 10 }) end, 10); R.p10:SetPoint("LEFT", R.p0, "RIGHT", 2, 0)
  R.p10.tip = "SR+ : chaque soirée où un joueur réserve la même pièce sans l'obtenir lui donne +10 au jet."
  R.lock = skinButton(R.lead, 62, 20, "Fermer", function() local e = G.selected(); if G.isOpen(e) then G.close(e) else G.reopen(e) end end, 10); R.lock:SetPoint("LEFT", R.p10, "RIGHT", 8, 0)
  R.mineR = {}
  for i = 1, 2 do
    local r = CreateFrame("Button", nil, R.sr); r:SetSize(296, 40); r:SetPoint("TOPLEFT", 10, -74 - (i - 1) * 44)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(C.tile))
    r.box = iconBox(r, 32); r.box:SetPoint("LEFT", 4, 0)
    r.name = text(r, 11, C.ink); r.name:SetPoint("TOPLEFT", 42, -5); r.name:SetWidth(214)
    r.src = text(r, 10, C.muted); r.src:SetPoint("TOPLEFT", 42, -21); r.src:SetWidth(214)
    r.del = skinButton(r, 24, 20, "×", function(self) local id = self:GetParent().id; if id then G.unreserve(id) end end, 13); r.del:SetPoint("RIGHT", -6, 0)
    r:SetScript("OnEnter", function(self) if self.id then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    R.mineR[i] = r
  end
  R.pick = skinButton(R.sr, 208, 26, "Réserver une pièce", function() openChooser() end, 11, TITLE7)
  R.hist = skinButton(R.sr, 84, 26, "Mes SR", function() UI.openHistory() end, 11)
  R.hist.tip = "Vos soft réserves des soirées précédentes : obtenues ou non, et en un clic pour réserver à nouveau."
  R.pickHint = text(R.sr, 10, C.muted); R.pickHint:SetWidth(296); R.pickHint:SetWordWrap(true)
  R.allT = label(R.sr, "Réserves de la soirée", 10, -200)
  R.rl = rows(R.sr, 5, 22, 296, function(r)
    r.box = iconBox(r, 18); r.box:SetPoint("LEFT", 2, 0)
    r.t = text(r, 10, C.ink); r.t:SetPoint("LEFT", 24, 0); r.t:SetWidth(268)
    r.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:AddLine(" ")
      for _, w in ipairs(self.x.who) do GameTooltip:AddLine(short(w.name) .. (w.bonus > 0 and (" +" .. w.bonus) or ""), 1, 1, 1) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self) if G.canLead() then G.announceItem(self.x.id) end end)
  end)
  R.rl.f:SetPoint("TOPLEFT", 10, -216)
  R.sr:Hide(); R.sr:SetAlpha(0)   -- ancienne soft réserve par soirée, remplacée par les listes Smart SR
  local M = card(S, "Smart SR"); M:SetPoint("TOPLEFT", 210, -32); M:SetPoint("TOPRIGHT", 0, -32); M:SetHeight(356); R.smart = M
  M.pu = skinButton(M, 90, 18, "Ajouter un PU", function() UI.openPug() end, 9); M.pu:SetPoint("TOPRIGHT", -8, -5)
  M.pu.tip = "Inscrire un joueur sans l'addon, puis saisir sa liste Smart SR."
  M.say = skinButton(M, 90, 18, "Annonce raid", function() local ok, err = G.announcePug(); if not ok and err then print(GOLD .. "Compagnon Forever|r : " .. err) end end, 9)
  M.say.tip = "Écrit dans le canal de raid comment donner sa liste avec !sr (pour les joueurs sans l'addon) et la règle du butin."
  M.info = text(M, 10, C.muted); M.info:SetPoint("TOPLEFT", 10, -27); M.info:SetWidth(180)
  -- nombre de SR par joueur pour ce raid (officiers) ; Maj : 5 par 5
  local function bump(d) local e = G.selected(); if e then CF.smart.setLimit(e.raid, CF.smart.limit(e.raid) + d * (IsShiftKeyDown() and 5 or 1)) end end
  M.moreB = skinButton(M, 18, 15, "+", function() bump(1) end, 11); M.moreB:SetPoint("TOPRIGHT", -8, -25)
  M.max = text(M, 10, C.ink); M.max:SetPoint("TOPRIGHT", -30, -27); M.max:SetWidth(52); M.max:SetJustifyH("CENTER")
  M.less = skinButton(M, 18, 15, "-", function() bump(-1) end, 11); M.less:SetPoint("TOPRIGHT", -86, -25)
  M.less.tip = "Nombre de SR par joueur pour ce raid, appliqué tout de suite à toute la guilde. Maj+clic : 5 de moins. Au-delà, les pièces restent dans la liste du joueur mais ne comptent pas."
  M.moreB.tip = "Nombre de SR par joueur pour ce raid, appliqué tout de suite à toute la guilde. Maj+clic : 5 de plus."
  M.mine = {}
  for i = 1, 5 do
    local r = CreateFrame("Button", nil, M); r:SetSize(296, 22); r:SetPoint("TOPLEFT", 10, -42 - (i - 1) * 23)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(i % 2 == 0 and C.tile or "#0d262d"))
    r.k = text(r, 11, C.gold, TITLE7); r.k:SetPoint("LEFT", 6, 0); r.k:SetWidth(34)
    r.box = iconBox(r, 18); r.box:SetPoint("LEFT", 40, 0)
    r.t = text(r, 11, C.ink); r.t:SetPoint("LEFT", 62, 0); r.t:SetWidth(228)
    r:SetScript("OnEnter", function(self) if self.id then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    M.mine[i] = r
  end
  M.edit = skinButton(M, 296, 26, "Ma liste Smart SR", function() local e = G.selected(); if e then UI.openSmart(e.raid) end end, 11, TITLE7)
  M.edit:SetPoint("TOPLEFT", 10, -162)
  M.reqT = label(M, "Listes des inscrits", 10, -199)
  M.byItem = skinButton(M, 100, 18, "Voir par pièce", function() local e = G.selected(); if e then UI.openBoard({ event = e, byItem = true }) end end, 9); M.byItem:SetPoint("TOPRIGHT", -10, -194)
  M.req = rows(M, 5, 22, 296, function(r)
    r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 6, 0); r.n:SetWidth(112)
    r.box = iconBox(r, 18); r.box:SetPoint("LEFT", 120, 0)
    r.t = text(r, 10, C.ink); r.t:SetPoint("LEFT", 142, 0); r.t:SetWidth(98)
    r.c = text(r, 10, C.ink); r.c:SetPoint("RIGHT", -6, 0); r.c:SetJustifyH("RIGHT")
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(self.x.name); GameTooltip:AddLine(MUTED .. "Clic : voir toute sa liste Smart SR|r", 1, 1, 1); GameTooltip:Show() end
    r:SetScript("OnClick", function(self) UI.openBoard({ event = G.selected(), player = self.x.name }) end)
  end)
  M.reqE = text(M, 11, C.muted); M.reqE:SetPoint("TOPLEFT", 10, -220); M.reqE:SetText("Personne n'est encore inscrit.")
  M.req.f:SetPoint("TOPLEFT", 10, -214)
  R.none = text(R, 12, C.muted); R.none:SetPoint("TOP", 0, -160); R.none:SetWidth(460); R.none:SetWordWrap(true); R.none:SetJustifyH("CENTER")
  UI.buildPrep(R.subs.prep); UI.buildLoot(R.subs.loot)

  -- à droite : création d'une soirée (meneur)
  local N = card(v, "Nouvelle soirée"); N:SetPoint("TOPLEFT", 320, 0); N:SetPoint("TOPRIGHT", -10, 0); N:SetHeight(330); v.newC = N
  label(N, "Raid", 14, -36)
  N.raidB = {}
  for i, k in ipairs(G.RAID_ORDER) do
    local b = skinButton(N, 110, 24, RAID_SHORT[k] or k, function() v.st.raid = k; UI.refresh("sr", v) end, 11); b:SetPoint("TOPLEFT", 120 + (i - 1) * 114, -32); b.k = k; N.raidB[i] = b
  end
  label(N, "Jour", 14, -76)
  N.dm = skinButton(N, 28, 24, "<", function() v.st.day = math.max(0, (v.st.day or 0) - 1); UI.refresh("sr", v) end, 12); N.dm:SetPoint("TOPLEFT", 120, -72)
  N.day = text(N, 12, C.ink); N.day:SetPoint("LEFT", N.dm, "RIGHT", 10, 0); N.day:SetWidth(210)
  N.dp = skinButton(N, 28, 24, ">", function() v.st.day = math.min(30, (v.st.day or 0) + 1); UI.refresh("sr", v) end, 12); N.dp:SetPoint("TOPLEFT", 362, -72)
  label(N, "Heure du pull", 14, -112)
  N.hm = skinButton(N, 28, 24, "<", function() v.st.min = ((v.st.min or 1245) - 15) % 1440; UI.refresh("sr", v) end, 12); N.hm:SetPoint("TOPLEFT", 120, -108)
  N.hour = text(N, 12, C.ink); N.hour:SetPoint("LEFT", N.hm, "RIGHT", 10, 0); N.hour:SetWidth(80)
  N.hp = skinButton(N, 28, 24, ">", function() v.st.min = ((v.st.min or 1245) + 15) % 1440; UI.refresh("sr", v) end, 12); N.hp:SetPoint("TOPLEFT", 232, -108)
  label(N, "Réserves", 14, -148)
  N.m1 = skinButton(N, 110, 24, "1 par joueur", function() v.st.max = 1; UI.refresh("sr", v) end, 11); N.m1:SetPoint("TOPLEFT", 120, -144)
  N.m2 = skinButton(N, 110, 24, "2 par joueur", function() v.st.max = 2; UI.refresh("sr", v) end, 11); N.m2:SetPoint("LEFT", N.m1, "RIGHT", 4, 0)
  label(N, "SR+", 14, -184)
  N.p0 = skinButton(N, 110, 24, "Sans", function() v.st.plus = 0; UI.refresh("sr", v) end, 11); N.p0:SetPoint("TOPLEFT", 120, -180)
  N.p10 = skinButton(N, 110, 24, "+10 par soirée", function() v.st.plus = 10; UI.refresh("sr", v) end, 11); N.p10:SetPoint("LEFT", N.p0, "RIGHT", 4, 0)
  N.info = text(N, 10, C.muted); N.info:SetPoint("TOPLEFT", 14, -222); N.info:SetWidth(490); N.info:SetWordWrap(true)
  N.info:SetText("La soft réserve s'ouvre dès la création et se ferme à l'heure du pull. Les membres qui ont l'addon voient la soirée, s'inscrivent et réservent ; seuls les inscrits peuvent réserver.")
  N.ok = skinButton(N, 200, 28, "Créer la soirée", function()
    local d = date("*t", time() + (v.st.day or 0) * 86400)
    local m = v.st.min or 1245
    local t = time({ year = d.year, month = d.month, day = d.day, hour = math.floor(m / 60), min = m % 60 })
    G.create(v.st.raid or G.currentRaid() or "hyjal", t, v.st.max or 1, v.st.plus or 10)
    v.mode = nil; UI.refresh("sr", v)
  end, 12, TITLE7)
  N.ok:SetPoint("BOTTOMLEFT", 14, 14)
  N.cancel = skinButton(N, 100, 28, "Annuler", function() v.mode = nil; UI.refresh("sr", v) end, 11); N.cancel:SetPoint("LEFT", N.ok, "RIGHT", 8, 0)
end

-- la fenêtre des SR suit les changements, même si la fenêtre principale est fermée
local optF
function UI.changed()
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
    optF = U.window("CompagnonForeverOptions", 420, 424, "Options")
    optF:SetFrameStrata("DIALOG"); optF:SetPoint("CENTER", 0, 30)
    -- mes réglages
    local A = card(optF, "Mes réglages"); A:SetPoint("TOPLEFT", 12, -44); A:SetSize(396, 116)
    optF.tog = {}
    for i, o in ipairs({
      { "Ouvrir la fenêtre du butin quand une pièce demandée tombe", function() return CF.db.lootFrame ~= false end, function() if CF.db.lootFrame == false then CF.db.lootFrame = nil else CF.db.lootFrame = false end end },
      { "Afficher les besoins BiS dans les infobulles des objets", function() return CF.db.tooltip ~= false end, function() CF.db.tooltip = CF.db.tooltip == false end },
      { "Afficher le bouton de la minicarte", function() return not (CF.db.minimap and CF.db.minimap.hide) end, function() CF.toggleMinimap() end },
    }) do
      local l = text(A, 11, C.ink); l:SetPoint("TOPLEFT", 10, -33 - (i - 1) * 27); l:SetWidth(314); l:SetText(o[1])
      local b = skinButton(A, 54, 20, "", function() o[3](); UI.fillOptions() end, 11); b:SetPoint("TOPRIGHT", -10, -29 - (i - 1) * 27)
      b.get = o[2]; optF.tog[i] = b
    end
    -- limite de SR
    local B = card(optF, "Smart SR par joueur"); B:SetPoint("TOPLEFT", 12, -168); B:SetSize(396, 116)
    optF.lim = {}
    for i, k in ipairs(G.RAID_ORDER) do
      local y = -29 - (i - 1) * 27
      local l = text(B, 11, C.ink); l:SetPoint("TOPLEFT", 10, y - 4); l:SetWidth(270); l:SetText(G.raidName(k))
      local function bump(d) CF.smart.setLimit(k, CF.smart.limit(k) + d * (IsShiftKeyDown() and 5 or 1)) end
      local r = { k = k }
      r.p = skinButton(B, 22, 20, "+", function() bump(1) end, 12); r.p:SetPoint("TOPRIGHT", -10, y)
      r.v = text(B, 12, C.gold); r.v:SetPoint("TOPRIGHT", -36, y - 4); r.v:SetWidth(36); r.v:SetJustifyH("CENTER")
      r.m = skinButton(B, 22, 20, "-", function() bump(-1) end, 12); r.m:SetPoint("TOPRIGHT", -76, y)
      r.p.tip = "Maj+clic : 5 de plus"; r.m.tip = "Maj+clic : 5 de moins"
      optF.lim[i] = r
    end
    -- grades
    local Z = card(optF, "Qui gère la guilde"); Z:SetPoint("TOPLEFT", 12, -292); Z:SetSize(396, 120)
    optF.gt = text(Z, 12, C.ink); optF.gt:SetPoint("TOPLEFT", 10, -32); optF.gt:SetWidth(300)
    optF.gp = skinButton(Z, 22, 20, "+", function() G.setRank(G.maxGrade()) end, 12); optF.gp:SetPoint("TOPRIGHT", -10, -28)
    optF.gm = skinButton(Z, 22, 20, "-", function() G.setRank(G.maxGrade() - 2) end, 12); optF.gm:SetPoint("TOPRIGHT", -36, -28)
    optF.gp.tip = "Autoriser un grade de plus."; optF.gm.tip = "Retirer le droit au dernier grade autorisé."
    optF.gn = text(Z, 11, C.gold); optF.gn:SetPoint("TOPLEFT", 10, -52); optF.gn:SetWidth(376)
    optF.gh = text(Z, 10, C.muted); optF.gh:SetPoint("TOPLEFT", 10, -72); optF.gh:SetWidth(376); optF.gh:SetWordWrap(true); optF.gh:SetSpacing(2)
  end
  UI.fillOptions(); optF:Show(); optF:Raise()
end
function UI.fillOptions()
  for _, b in ipairs(optF.tog) do local on = b.get(); b:SetLabel(on and "Oui" or "Non"); b:Style(on and "ribbon" or "dark") end
  local lead = G.canLead()
  for _, r in ipairs(optF.lim) do
    r.v:SetText(tostring(CF.smart.limit(r.k)))
    if lead then r.p:Show(); r.m:Show() else r.p:Hide(); r.m:Hide() end
  end
  local top, fromInfo = G.maxGrade(), G.gradeFromInfo()
  optF.gt:SetText(top == 1 and "Le maître de guilde seulement" or ("Grades 1 à " .. top))
  local names = {}
  for i = 1, top do local n = GuildControlGetRankName and GuildControlGetRankName(i); if type(n) == "string" and n ~= "" then names[#names + 1] = n end end
  optF.gn:SetText(table.concat(names, ", "))
  if G.isGM() and not fromInfo then optF.gp:Show(); optF.gm:Show() else optF.gp:Hide(); optF.gm:Hide() end
  optF.gh:SetText("Ils créent les soirées, font la composition, ajoutent les PU et règlent la limite de SR. " ..
    (fromInfo and ("Réglé par « CF:" .. top .. " » dans les informations de guilde.") or (G.isGM() and "Vous seul pouvez changer ce réglage." or "Seul le maître de guilde peut changer ce réglage.")))
end

local function refreshSR(v)
  local lead = G.canLead()
  if histF and histF:IsShown() then UI.fillHistory() end
  if comp and comp:IsShown() then UI.fillComp() end
  local list = G.events(true)
  local sel = G.selected()
  -- liste des soirées
  v.evl:set(list, function(r, e)
    local next = e.t > time() and e == list[1]
    r.d:SetText((next and GOLD or "") .. dayShort(e.t) .. " · " .. hm(e.t) .. (next and "|r" or ""))
    r.r:SetText(G.raidName(e.raid) .. (e.cal and "  ·  calendrier" or ""))
    r.s:SetText((e.t < time() - 6 * 3600) and (MUTED .. "terminée|r") or stTag(G.myStatus(e)))
    local c = G.planned(e)
    r.n:SetText(c.yes .. " inscrit" .. (c.yes > 1 and "s" or "") .. (c.maybe > 0 and (" · " .. c.maybe .. " ?") or ""))
    if sel and e.id == sel.id then r.mark:Show() else r.mark:Hide() end
  end)
  if #list == 0 then v.noEv:Show() else v.noEv:Hide() end
  v.noEv:SetText(lead and "Aucune soirée prévue. Créez-en une avec « Nouvelle soirée », ou ajoutez un événement de guilde dans le calendrier du jeu (titre avec le nom du raid)." or "Aucune soirée prévue pour l'instant. Les officiers créent les soirées ; elles apparaîtront ici.")
  if lead then v.newEv:Show(); v.newEv:Style(v.mode == "new" and "ribbon" or "plate") else v.newEv:Hide() end
  local top = G.maxGrade()
  local mine, mineN = G.myGrade()
  if lead or not mine then v.why:Hide()
  else
    v.why:Show()
    v.why:SetText("Les grades 1 à " .. top .. " créent les soirées ; le vôtre est le " .. mine .. (mineN and (" (" .. mineN .. ")") or "") .. ". Pour l'autoriser, le maître de guilde ouvre le bouton " .. GOLD .. "Options|r" .. MUTED .. ".|r")
  end

  -- création
  if v.mode == "new" and lead then
    v.det:Hide(); v.newC:Show()
    local N = v.newC
    v.st.raid = v.st.raid or G.currentRaid() or "hyjal"
    for _, b in ipairs(N.raidB) do b:Style(b.k == v.st.raid and "ribbon" or "dark") end
    local t = time() + (v.st.day or 0) * 86400
    N.day:SetText((v.st.day or 0) == 0 and ("aujourd'hui, " .. dayLong(t)) or ((v.st.day == 1 and "demain, " or "") .. dayLong(t)))
    local m = v.st.min or 1245
    N.hour:SetText(string.format("%02d h %02d", math.floor(m / 60), m % 60))
    N.m1:Style((v.st.max or 1) == 1 and "ribbon" or "dark"); N.m2:Style(v.st.max == 2 and "ribbon" or "dark")
    N.p0:Style(v.st.plus == 0 and "ribbon" or "dark"); N.p10:Style((v.st.plus == nil or v.st.plus > 0) and "ribbon" or "dark")
    N.ok:Style("plate")
    return
  end
  v.newC:Hide(); v.det:Show()
  local R, e = v.det, sel
  local parts = { R.head, R.tabsF, R.subs.soiree, R.subs.prep, R.subs.loot }
  if not e then
    for _, x in ipairs(parts) do x:Hide() end
    for _, b in ipairs(R.signB) do b:Hide() end
    R.none:SetText("Choisissez une soirée à gauche." ); R.none:Show()
    return
  end
  for _, x in ipairs(parts) do x:Show() end
  R.none:Hide()
  v.sub = v.sub or "soiree"
  for _, b in ipairs(R.tabB) do b:Style(b.k == v.sub and "ribbon" or "dark") end
  for k, f in pairs(R.subs) do if k == v.sub then f:Show() else f:Hide() end end
  R.action:Hide(); R.action.fn = nil
  R.title:SetText(up(G.raidName(e.raid)))
  R.when:SetText(dayLong(e.t) .. " à " .. hm(e.t) .. "   " .. countdown(e.t))
  local myLine = G.lineState(e, CF.me())
  R.by:SetText((e.cal and "Événement du calendrier du jeu" or ("Créée par " .. short(e.owner or "?"))) .. (e.locked and (GOLD .. "  ·  composition verrouillée|r") or "") ..
    (myLine == "in" and (GREEN .. "  ·  vous êtes retenu|r") or (myLine == "bench" and (GOLD .. "  ·  vous êtes remplaçant|r") or "")))
  if lead then R.say:Show(); R.del:Show(); R.lockB:Show(); R.clsB:Show(); R.lockB:SetLabel(e.locked and "Déverrouiller" or "Verrouiller"); R.lockB:Style(e.locked and "ribbon" or "dark")
  else R.say:Hide(); R.del:Hide(); R.lockB:Hide(); R.clsB:Hide() end
  local past = e.t < time() - 6 * 3600
  local mine = G.myStatus(e)
  for _, b in ipairs(R.signB) do b:Show(); b:Style(b.k == mine and "ribbon" or "dark"); if past then b:Hide() end end
  if v.sub == "prep" then UI.refreshPrep(R.subs.prep, e, R.action); return end
  if v.sub == "loot" then UI.refreshLoot(R.subs.loot, e, R.action); return end
  -- inscrits
  local c, lc = G.planned(e), G.lineCounts(e)
  R.comp:SetText(GOLD .. c.yes .. "|r inscrit" .. (c.yes > 1 and "s" or "") .. (c.maybe > 0 and (", " .. c.maybe .. " peut-être") or "") ..
    ((lc.total + lc.bench) > 0 and (" · " .. GOLD .. lc.total .. "|r/" .. (G.SIZE[e.raid] or 40) .. " retenus") or "") .. "\n" .. c.tank .. " tank" .. (c.tank > 1 and "s" or "") .. " · " .. c.healer .. " soigneur" .. (c.healer > 1 and "s" or "") .. " · " .. c.melee .. " mêlée · " .. c.ranged .. " distance")
  local signs, turn = G.signups(e), G.turnout(e)
  local absent = {}; if turn then for _, n in ipairs(turn.noshow) do absent[n] = true end end
  -- retenus d'abord, puis inscrits sans décision, puis remplaçants
  local ord = { ["in"] = 1, [""] = 2, bench = 3 }
  table.sort(signs, function(a, b)
    local la, lb = ord[G.lineState(e, a.name) or ""], ord[G.lineState(e, b.name) or ""]
    if la ~= lb then return la < lb end
    return a.name < b.name
  end)
  R.wl:set(signs, function(r, x)
    local st = G.lineState(e, x.name)
    r.n:SetText((st == "in" and (CHECK .. " ") or "") .. nameCol(x.name) .. (G.isPug(e, x.name) and (MUTED .. " PU|r") or ""))
    if lead then r.sb:Show() else r.sb:Hide() end
    r.s:SetText(absent[short(x.name)] and (WARN .. "pas venu|r") or (st == "bench" and (GOLD .. "remplaçant|r") or stTag(x.s)))
  end)
  -- Smart SR de la soirée
  UI.fillSmartCard(R.smart, e, lead)
  if true then return end
  local open = G.isOpen(e)
  R.srSt:SetText(open and (GREEN .. "Ouverte|r" .. MUTED .. (e.lock == "open" and " (rouverte à la main)" or (" jusqu'au pull, " .. hm(e.t))) .. " · " .. (e.max or 1) .. " par joueur" .. ((e.plus or 0) > 0 and (", SR+ +" .. e.plus) or "") .. "|r") or (WARN .. "Fermée|r" .. MUTED .. " · " .. (e.max or 1) .. " par joueur" .. ((e.plus or 0) > 0 and (", SR+ +" .. e.plus) or "") .. "|r"))
  local y0 = -74
  if lead then R.pugB:Show() else R.pugB:Hide() end
  if G.canAnnounce() then R.sayPug:Show(); if not lead then R.sayPug:SetPoint("TOPRIGHT", -8, -5) else R.sayPug:SetPoint("RIGHT", R.pugB, "LEFT", -4, 0) end else R.sayPug:Hide() end
  if lead then
    R.lead:Show()
    R.m1:Style((e.max or 1) == 1 and "ribbon" or "dark"); R.m2:Style(e.max == 2 and "ribbon" or "dark")
    R.p0:Style((e.plus or 0) == 0 and "ribbon" or "dark"); R.p10:Style((e.plus or 0) > 0 and "ribbon" or "dark")
    R.lock:SetLabel(open and "Fermer" or "Rouvrir")
  else R.lead:Hide(); y0 = -48 end
  local res = G.mine(e)
  local max = e.max or 1
  for i, r in ipairs(R.mineR) do
    r:SetPoint("TOPLEFT", 10, y0 - (i - 1) * 44)
    if i <= max then
      r:Show(); r.id = res[i]
      if res[i] then
        local id = res[i]; r.box:SetItem(id); r.box:Show()
        local b = G.bonus(CF.playerKey(), id, e)
        r.name:SetText(qcol(id) .. CF.itemName(id) .. "|r" .. (b > 0 and (GOLD .. "  +" .. b .. "|r") or ""))
        r.src:SetText(CF.itemSource(id))
        if open then r.del:Show() else r.del:Hide() end
      else r.box:Hide(); r.del:Hide(); r.name:SetText(MUTED .. "Réserve " .. i .. " libre|r"); r.src:SetText("") end
    else r:Hide() end
  end
  local yb = y0 - max * 44 - 2
  R.pick:SetPoint("TOPLEFT", 10, yb)
  R.hist:SetPoint("TOPLEFT", 222, yb); R.hist:Show()
  local canRes = open and mine and mine ~= "no" and (not e.locked or myLine == "in")
  if canRes then R.pick:Show(); R.pick:Style("plate"); R.pickHint:Hide()
  else
    R.pick:Hide(); R.pickHint:Show(); R.pickHint:SetPoint("TOPLEFT", 10, yb - 4)
    R.pickHint:SetText(not open and "Soft réserve fermée pour cette soirée." or (mine == "no" and "Vous êtes noté absent : pas de réserve." or
      ((mine and e.locked and myLine ~= "in") and "Composition verrouillée : seuls les joueurs retenus réservent." or "Inscrivez-vous à la soirée pour réserver vos pièces.")))
  end
  local items = G.byItem(e)
  R.allT:SetPoint("TOPLEFT", 10, yb - 40)
  R.allT:SetText(up("Réserves de la soirée") .. "  " .. #items)
  R.rl.f:SetPoint("TOPLEFT", 10, yb - 56)
  R.rl:set(items, function(r, x)
    r.box:SetItem(x.id)
    local p = {}
    for _, w in ipairs(x.who) do p[#p + 1] = short(w.name) .. (G.isPug(e, w.name) and " (PU)" or "") .. (w.bonus > 0 and (" +" .. w.bonus) or "") end
    r.t:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r  " .. MUTED .. table.concat(p, ", ") .. "|r")
  end)
end

-------------------------------------------------------------------------------
-- Onglet « Butin et présence » d'une soirée
-------------------------------------------------------------------------------
local KIND = { [""] = MUTED .. "-|r", sr = GOLD .. "SR|r", bis = GREEN .. "BiS|r", os = MUTED .. "hors spé|r" }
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
  S.hist = card(S, "Pièces attribuées"); S.hist:SetPoint("TOPLEFT"); S.hist:SetSize(330, 388)
  S.share = skinButton(S.hist, 120, 20, "Partager l'historique", function()
    local n = G.shareLoot(); print(GOLD .. "Compagnon Forever|r : " .. n .. " attribution" .. (n > 1 and "s envoyées" or " envoyée") .. " à la guilde.")
  end, 9)
  S.share:SetPoint("TOPRIGHT", -6, -5); S.share.tip = "Envoie les 60 dernières attributions aux membres qui ont l'addon (fusionnées avec les leurs)."
  local head = CreateFrame("Frame", nil, S.hist); head:SetPoint("TOPLEFT", 8, -30); head:SetSize(314, 20); fill(head, C.plateA, C.plateB)
  for _, h in ipairs({ { "JOUEUR", 6 }, { "PIÈCE", 100 }, { "TYPE", 268 } }) do local fs = text(head, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1]) end
  S.hl = rows(S.hist, 12, 24, 314, function(r)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(90)
    r.box = iconBox(r, 20); r.box:SetPoint("LEFT", 98, 0)
    r.it = text(r, 11, C.ink); r.it:SetPoint("LEFT", 122, 0); r.it:SetWidth(142)
    r.k = text(r, 11, C.ink); r.k:SetPoint("LEFT", 268, 0)
    r.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id)
      GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "Reçue le " .. date("%d/%m à %H:%M", self.x.t) .. "|r", 1, 1, 1)
      if G.canLead() then GameTooltip:AddLine(MUTED .. "Clic : changer le type (SR, BiS, hors spé) · Maj+clic droit : retirer la ligne|r", 1, 1, 1, true) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self, btn)
      if not G.canLead() then return end
      if btn == "RightButton" and IsShiftKeyDown() then G.removeLoot(self.x) elseif btn == "LeftButton" then G.setKind(self.x, NEXT[self.x.k or ""] or "") end
    end)
  end)
  S.hl.f:SetPoint("TOPLEFT", 8, -52)
  S.hEmpty = text(S.hist, 11, C.muted); S.hEmpty:SetPoint("TOP", 0, -110); S.hEmpty:SetWidth(290); S.hEmpty:SetWordWrap(true); S.hEmpty:SetJustifyH("CENTER")
  S.att = card(S, "Présence"); S.att:SetPoint("TOPLEFT", 338, 0); S.att:SetPoint("TOPRIGHT"); S.att:SetHeight(388)
  S.attSub = text(S.att, 10, C.ink); S.attSub:SetPoint("TOPLEFT", 10, -26); S.attSub:SetWidth(168); S.attSub:SetWordWrap(true); S.attSub:SetSpacing(2)
  S.al = rows(S.att, 12, 22, 172, function(r)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(90)
    r.s = text(r, 10, C.ink); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
  end)
  S.al.f:SetPoint("TOPLEFT", 8, -86)
end
function UI.refreshLoot(S, e, action)
  local lead = G.canLead()
  if lead then S.share:Show() else S.share:Hide() end
  if lead and IsInRaid() then
    action:Show(); action:SetLabel("Relever la présence"); action:Style("dark")
    action.fn = function() local n = G.snapshot(e.raid); print(GOLD .. "Compagnon Forever|r : présence relevée (" .. n .. " joueurs).") end
  end
  local list = lootOf(e)
  S.hl:set(list, function(r, x)
    r.p:SetText(nameCol(x.p)); r.box:SetItem(x.id); r.it:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r")
    r.k:SetText(KIND[x.k or ""] or (x.k or ""))
  end)
  S.hEmpty:SetText(e.t > time() and "La soirée n'a pas encore eu lieu. Pendant le raid, chaque pièce reçue (« X reçoit le butin ») s'inscrit ici, avec SR ou BiS quand c'est le cas." or "Aucune pièce relevée pour cette soirée.")
  if #list == 0 then S.hEmpty:Show() else S.hEmpty:Hide() end
  -- présence : venus, inscrits non venus, venus sans inscription
  local t = G.turnout(e)
  local rowsA = {}
  if t then
    for _, n in ipairs(t.came) do rowsA[#rowsA + 1] = { name = n, s = GREEN .. "venu|r" } end
    for _, n in ipairs(t.noshow) do rowsA[#rowsA + 1] = { name = n, s = WARN .. "pas venu|r" } end
    for _, n in ipairs(t.unsigned) do rowsA[#rowsA + 1] = { name = n, s = GOLD .. "non inscrit|r" } end
    S.attSub:SetText(GREEN .. #t.came .. "|r venus · " .. WARN .. #t.noshow .. "|r inscrits absents · " .. GOLD .. #t.unsigned .. "|r sans inscription")
  else
    S.attSub:SetText(MUTED .. (e.t > time() and "Relevée à chaque boss vaincu pendant la soirée." or "Pas de présence relevée ce jour-là.") .. "|r")
  end
  S.al:set(rowsA, function(r, x) r.p:SetText(nameCol(x.name)); r.s:SetText(x.s) end)
end

-------------------------------------------------------------------------------
-- Onglet « Préparation » d'une soirée : groupe de raid pendant la soirée, sinon les inscrits
-------------------------------------------------------------------------------
local ENCH_FR = { head = "tête", shoulder = "épaules", back = "dos", chest = "torse", wrist = "poignets", hands = "mains", legs = "jambes", feet = "pieds", weapon = "arme" }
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
      local en = G.missingEnchants(); local spec = CF.spec()
      local th = CF.opt.talentHit(spec); local _, tot = CF.opt.score(spec, CF.opt.worn(spec), th)
      p = { ench = #en, encl = en, hit = (tot.hit or 0) + th, cap = D.specs[spec].role == "healer" and 0 or D.specs[spec].cap, ver = CF.VERSION }
    end
    out[#out + 1] = { x = x, e = x.e, p = p }
  end
  return out, fromGroup
end
function UI.announcePrep(e)
  local ench, hit = {}, {}
  for _, r in ipairs((prepRows(e or G.selected()))) do
    if r.p then
      if (r.p.ench or 0) > 0 then ench[#ench + 1] = r.x.name .. " (" .. r.p.ench .. ")" end
      if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then hit[#hit + 1] = r.x.name .. " (" .. fmt(r.p.hit) .. "/" .. r.p.cap .. " %)" end
    end
  end
  local msg = { #ench > 0 and ("Enchantements manquants : " .. table.concat(ench, ", ")) or "Enchantements : tout est bon" }
  if #hit > 0 then msg[#msg + 1] = "Sous le cap de toucher : " .. table.concat(hit, ", ") end
  local chan = IsInRaid() and "RAID" or (IsInGroup() and "PARTY" or nil)
  for _, m in ipairs(msg) do if chan then SendChatMessage(m, chan) else print(GOLD .. "Compagnon Forever|r : " .. m) end end
end
function UI.buildPrep(S)
  S.comp = card(S, "Composition"); S.comp:SetPoint("TOPLEFT"); S.comp:SetSize(190, 128)
  S.compL = {}
  for i = 1, 5 do local l = text(S.comp, 11, C.ink); l:SetPoint("TOPLEFT", 10, -26 - (i - 1) * 19); l:SetWidth(172); S.compL[i] = l end
  S.buffs = card(S, "Buffs disponibles"); S.buffs:SetPoint("TOPLEFT", 198, 0); S.buffs:SetPoint("TOPRIGHT"); S.buffs:SetHeight(128)
  S.buffL = {}
  for i = 1, 8 do local l = text(S.buffs, 11, C.ink); l:SetPoint("TOPLEFT", 10 + ((i - 1) % 2) * 160, -26 - math.floor((i - 1) / 2) * 23); l:SetWidth(156); S.buffL[i] = l end
  S.tab = card(S); S.tab:SetPoint("TOPLEFT", 0, -136); S.tab:SetPoint("TOPRIGHT", 0, -136); S.tab:SetHeight(252)
  local head = CreateFrame("Frame", nil, S.tab); head:SetPoint("TOPLEFT", 8, -8); head:SetSize(510, 20); fill(head, C.plateA, C.plateB)
  for _, h in ipairs({ { "JOUEUR", 6 }, { "SPÉ", 118 }, { "ADDON", 222 }, { "ENCHANTEMENTS", 272 }, { "TOUCHER", 404 }, { "BIS", 470 } }) do
    local fs = text(head, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1])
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
function UI.refreshPrep(S, e, action)
  local rowsP, fromGroup = prepRows(e)
  if #rowsP > 0 and (IsInGroup() or G.canLead()) then
    action:Show(); action:SetLabel("Annoncer les manques"); action:Style("dark"); action.fn = function() UI.announcePrep(e) end
  end
  local list = {}
  for _, r in ipairs(rowsP) do list[#list + 1] = { cls = r.x.cls, e = r.e } end
  local c = G.composition(list)
  S.compL[1]:SetText("Tanks : " .. GOLD .. c.tank .. "|r · soigneurs : " .. GOLD .. c.healer .. "|r")
  S.compL[2]:SetText("Mêlée : " .. GOLD .. c.melee .. "|r · distance : " .. GOLD .. c.ranged .. "|r")
  local ench, under, addon = 0, 0, 0
  for _, r in ipairs(rowsP) do if r.p then addon = addon + 1; if (r.p.ench or 0) > 0 then ench = ench + 1 end; if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then under = under + 1 end end end
  S.compL[3]:SetText((ench > 0 and WARN or GREEN) .. ench .. "|r sans tous leurs enchantements")
  S.compL[4]:SetText((under > 0 and WARN or GREEN) .. under .. "|r sous le cap de toucher")
  S.compL[5]:SetText(MUTED .. (fromGroup and "Groupe de raid actuel" or ((e.locked and "Retenus" or "Inscrits") .. " de la soirée")) .. " : " .. #rowsP .. (addon < #rowsP and (", " .. (#rowsP - addon) .. " sans l'addon") or "") .. "|r")
  for i, b in ipairs(G.BUFFS) do
    local have = c.classes[b[1]]
    S.buffL[i]:SetText((have and (GREEN .. CHECK .. " ") or (WARN .. "× ")) .. b[2] .. "|r")
  end
  S.pl:set(rowsP, function(r, x)
    r.p:SetText(classCol(x.x.cls) .. x.x.name .. "|r" .. (x.x.online == false and (MUTED .. " (hors ligne)|r") or ""))
    r.s:SetText(x.e and x.e.spec and CF.specShort(x.e.spec) or (MUTED .. "?|r"))
    local p = x.p
    if not p then
      r.a:SetText(WARN .. "non|r"); r.e:SetText(MUTED .. "-|r"); r.h:SetText(MUTED .. "-|r")
    else
      r.a:SetText(GREEN .. (p.ver or "oui") .. "|r")
      if (p.ench or 0) == 0 then r.e:SetText(GREEN .. CHECK .. " complets|r")
      elseif p.encl then local t = {}; for _, s2 in ipairs(p.encl) do t[#t + 1] = ENCH_FR[s2] or s2 end; r.e:SetText(WARN .. table.concat(t, ", ") .. "|r")
      else r.e:SetText(WARN .. p.ench .. " manquant" .. (p.ench > 1 and "s" or "") .. "|r") end
      if (p.cap or 0) == 0 then r.h:SetText(MUTED .. "sans cap|r")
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
function UI.build(views)
  buildSR(views.sr)
end
function UI.refresh(kind, v)
  local ok, err = pcall(function()
    if kind == "sr" then refreshSR(v) end
  end)
  if not ok and not UI.warned then UI.warned = true; print(GOLD .. "Compagnon Forever|r : erreur d'affichage (" .. tostring(err) .. "). Envoyez ce message pour correction.") end
end
