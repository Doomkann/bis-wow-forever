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
local function openChooser()
  local s = G.session(); if not s then return end
  if not chooser then
    chooser = CreateFrame("Frame", "CompagnonForeverSRChooser", UIParent); chooser:SetSize(440, 500); chooser:SetFrameStrata("DIALOG")
    chooser:SetPoint("CENTER", 0, 20); chooser:EnableMouse(true); chooser:SetMovable(true); chooser:RegisterForDrag("LeftButton")
    chooser:SetScript("OnDragStart", chooser.StartMoving); chooser:SetScript("OnDragStop", chooser.StopMovingOrSizing); chooser:SetClampedToScreen(true)
    fill(chooser, C.bgTop, C.bgBot); border(chooser, C.bronze); border(chooser, "#000000", 0.6, 1)
    chooser.title = text(chooser, 13, C.gold, TITLE7); chooser.title:SetPoint("TOPLEFT", 12, -12)
    chooser.sub = text(chooser, 10, C.muted); chooser.sub:SetPoint("TOPLEFT", 12, -30); chooser.sub:SetWidth(400); chooser.sub:SetWordWrap(true)
    local close = CreateFrame("Button", nil, chooser); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×"); close:SetScript("OnClick", function() chooser:Hide() end)
    chooser.mine = skinButton(chooser, 140, 22, "Pour ma spé", function() chooser.all = false; UI.fillChooser() end, 10)
    chooser.mine:SetPoint("TOPLEFT", 12, -60)
    chooser.allB = skinButton(chooser, 140, 22, "Toutes les pièces", function() chooser.all = true; UI.fillChooser() end, 10)
    chooser.allB:SetPoint("LEFT", chooser.mine, "RIGHT", 6, 0)
    chooser.list = rows(chooser, 11, 34, 416, function(r)
      r.box = iconBox(r, 28); r.box:SetPoint("LEFT", 4, 0)
      r.name = text(r, 12, C.ink); r.name:SetPoint("TOPLEFT", 38, -3); r.name:SetWidth(280)
      r.src = text(r, 10, C.muted); r.src:SetPoint("TOPLEFT", 38, -18); r.src:SetWidth(280)
      r.d = text(r, 11, C.ink); r.d:SetPoint("RIGHT", -8, 0); r.d:SetJustifyH("RIGHT")
      r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:Show() end
      r:SetScript("OnClick", function(self)
        local ok, err = G.reserve(self.x.id)
        if not ok then print(GOLD .. "Compagnon Forever|r : " .. err) end
        chooser:Hide()
      end)
    end)
    chooser.list.f:SetPoint("TOPLEFT", 12, -90)
  end
  chooser.all = false
  UI.fillChooser(); chooser:Show()
end
function UI.fillChooser()
  local s = G.session(); local R = s and G.RAIDS[s.raid]; if not R then return end
  local spec = CF.spec(); local slots = mySlotsOf(spec)
  local sel = {}; for k, v in pairs(CF.mySelection()) do sel[k] = v end
  local inList = {}; for _, v in pairs(sel) do inList[v] = true end
  local th = CF.opt.talentHit(spec); local base = CF.opt.score(spec, sel, th)
  local mine = {}; for _, x in ipairs(G.mine()) do mine[x] = true end
  local items = {}
  for _, id in ipairs(R.ids) do
    local usable = slots[id] ~= nil
    if chooser.all or usable then
      items[#items + 1] = { id = id, bis = inList[id], gain = usable and gainFor(id, slots[id], base, sel, th) or nil, mine = mine[id] }
    end
  end
  table.sort(items, function(a, b)
    if (a.bis and 1 or 0) ~= (b.bis and 1 or 0) then return a.bis and true or false end
    if (a.gain or -999) ~= (b.gain or -999) then return (a.gain or -999) > (b.gain or -999) end
    return CF.itemName(a.id) < CF.itemName(b.id)
  end)
  chooser.title:SetText(up("Réserver · " .. R.n))
  chooser.sub:SetText("Vos pièces BiS d'abord, puis le gain pour " .. CF.specShort(spec) .. " selon les poids des stats. " .. s.max .. " réserve" .. (s.max > 1 and "s" or "") .. " par joueur : la plus ancienne est remplacée.")
  chooser.mine:Style(chooser.all and "dark" or "ribbon"); chooser.allB:Style(chooser.all and "ribbon" or "dark")
  chooser.list.off = 0
  chooser.list:set(items, function(r, x)
    r.box:SetItem(x.id)
    r.name:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r" .. (x.mine and (" " .. CHECK) or ""))
    r.src:SetText(CF.itemSource(x.id))
    r.d:SetText(x.bis and (GOLD .. "BiS|r" .. (x.gain and ("  " .. GREEN .. pct(x.gain) .. "|r") or "")) or (x.gain and ((x.gain >= 0.05 and GREEN or MUTED) .. pct(x.gain) .. "|r") or (MUTED .. "autre spé|r")))
  end)
end

local function buildSR(v)
  v.st = {}   -- choix du meneur avant d'ouvrir : raid, réserves par joueur, SR+
  v.sess = card(v, "Session"); v.sess:SetPoint("TOPLEFT", 10, 0); v.sess:SetSize(330, 236)
  v.status = text(v.sess, 12, C.ink); v.status:SetPoint("TOPLEFT", 10, -28); v.status:SetWidth(310); v.status:SetWordWrap(true); v.status:SetSpacing(3)
  v.lead = CreateFrame("Frame", nil, v.sess); v.lead:SetPoint("TOPLEFT", 0, -84); v.lead:SetSize(330, 150)
  label(v.lead, "Raid", 10, -6)
  v.raidB = {}
  for i, k in ipairs(G.RAID_ORDER) do
    local nm = ({ barrow = "Profondeurs", hyjal = "Hyjal", ony = "Onyxia" })[k] or k
    local b = skinButton(v.lead, 78, 22, nm, function() v.st.raid = k; UI.refresh("sr", v) end, 10); b:SetPoint("TOPLEFT", 82 + (i - 1) * 80, -2); b.k = k; v.raidB[i] = b
  end
  label(v.lead, "Par joueur", 10, -36)
  v.max1 = skinButton(v.lead, 78, 22, "1 pièce", function() v.st.max = 1; UI.applySettings(v) end, 10); v.max1:SetPoint("TOPLEFT", 82, -32)
  v.max2 = skinButton(v.lead, 78, 22, "2 pièces", function() v.st.max = 2; UI.applySettings(v) end, 10); v.max2:SetPoint("LEFT", v.max1, "RIGHT", 2, 0)
  label(v.lead, "SR+", 10, -66)
  v.plus0 = skinButton(v.lead, 78, 22, "Sans", function() v.st.plus = 0; UI.applySettings(v) end, 10); v.plus0:SetPoint("TOPLEFT", 82, -62)
  v.plus10 = skinButton(v.lead, 78, 22, "+10 / sem.", function() v.st.plus = 10; UI.applySettings(v) end, 10); v.plus10:SetPoint("LEFT", v.plus0, "RIGHT", 2, 0)
  v.plus10.tip = "SR+ : chaque semaine où un joueur réserve la même pièce sans l'obtenir lui donne +10 au jet."
  v.openB = skinButton(v.lead, 150, 26, "Ouvrir la réserve", function()
    local s = G.session()
    if s and s.open then G.close() elseif s and s.raid == (v.st.raid or s.raid) and (s.t or 0) > time() - 12 * 3600 then G.reopen()
    else G.open(v.st.raid or G.currentRaid() or "hyjal", v.st.max or 1, v.st.plus or 10) end
  end, 11, TITLE7)
  v.openB:SetPoint("TOPLEFT", 10, -100)
  v.newB = skinButton(v.lead, 70, 26, "Nouvelle", function() G.open(v.st.raid or G.currentRaid() or "hyjal", v.st.max or 1, v.st.plus or 10) end, 10)
  v.newB:SetPoint("LEFT", v.openB, "RIGHT", 4, 0); v.newB.tip = "Ouvrir une nouvelle soft réserve (la précédente reste dans l'historique pour le SR+)."
  v.sayB = skinButton(v.lead, 82, 26, "Annoncer", function() G.announceSession() end, 10); v.sayB:SetPoint("LEFT", v.newB, "RIGHT", 4, 0)
  v.who = text(v.sess, 10, C.muted); v.who:SetPoint("TOPLEFT", 10, -96); v.who:SetWidth(310); v.who:SetWordWrap(true)

  v.mineC = card(v, "Mes réserves"); v.mineC:SetPoint("TOPLEFT", 10, -246); v.mineC:SetSize(330, 250)
  v.mineR = {}
  for i = 1, 2 do
    local r = CreateFrame("Button", nil, v.mineC); r:SetSize(310, 46); r:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 50)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(C.tile))
    r.box = iconBox(r, 36); r.box:SetPoint("LEFT", 4, 0)
    r.name = text(r, 12, C.ink); r.name:SetPoint("TOPLEFT", 46, -6); r.name:SetWidth(220)
    r.src = text(r, 10, C.muted); r.src:SetPoint("TOPLEFT", 46, -24); r.src:SetWidth(220)
    r.del = skinButton(r, 26, 22, "×", function(self) local id = self:GetParent().id; if id then G.unreserve(id) end end, 14); r.del:SetPoint("RIGHT", -6, 0)
    r:SetScript("OnEnter", function(self) if self.id then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    v.mineR[i] = r
  end
  v.pick = skinButton(v.mineC, 310, 28, "Réserver une pièce", function() openChooser() end, 12, TITLE7); v.pick:SetPoint("TOPLEFT", 10, -134)
  v.mineHint = text(v.mineC, 10, C.muted); v.mineHint:SetPoint("TOPLEFT", 10, -172); v.mineHint:SetWidth(310); v.mineHint:SetWordWrap(true); v.mineHint:SetSpacing(2)

  v.allC = card(v, "Réserves du raid"); v.allC:SetPoint("TOPLEFT", 350, 0); v.allC:SetPoint("TOPRIGHT", -10, 0); v.allC:SetHeight(496)
  v.count = text(v.allC, 10, C.muted); v.count:SetPoint("TOPRIGHT", -10, -10); v.count:SetJustifyH("RIGHT")
  v.list = rows(v.allC, 14, 30, 476, function(r)
    r.box = iconBox(r, 26); r.box:SetPoint("LEFT", 3, 0)
    r.name = text(r, 11, C.ink); r.name:SetPoint("TOPLEFT", 34, -2); r.name:SetWidth(300)
    r.who = text(r, 10, C.ink); r.who:SetPoint("TOPLEFT", 34, -16); r.who:SetWidth(430)
    r.n = text(r, 12, C.gold); r.n:SetPoint("TOPRIGHT", -6, -3); r.n:SetJustifyH("RIGHT")
    r.tip = function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id); GameTooltip:Show() end
    r:SetScript("OnClick", function(self) if IsModifiedClick("CHATLINK") then local _, l = CF.GetItemInfo(self.x.id); if l then ChatEdit_InsertLink(l) end elseif G.canLead() then G.announceItem(self.x.id) end end)
  end)
  v.list.f:SetPoint("TOPLEFT", 10, -30)
  v.empty = text(v.allC, 12, C.muted); v.empty:SetPoint("TOP", 0, -120); v.empty:SetJustifyH("CENTER"); v.empty:SetWidth(440); v.empty:SetWordWrap(true)
end
function UI.applySettings(v)
  local s = G.session()
  if s and G.canLead() and s.open then G.update(s, { max = v.st.max or s.max, plus = v.st.plus ~= nil and v.st.plus or s.plus }) else UI.refresh("sr", v) end
end
local function refreshSR(v)
  local s, lead = G.session(), G.canLead()
  local recent = s and (s.t or 0) > time() - 12 * 3600
  if s and s.open then
    v.status:SetText(GREEN .. "Ouverte|r · " .. G.raidName(s.raid) .. "\n" .. s.max .. " pièce" .. (s.max > 1 and "s" or "") .. " par joueur" .. ((s.plus or 0) > 0 and (" · SR+ +" .. s.plus .. " par semaine") or " · sans SR+") .. "\n" .. MUTED .. "Menée par " .. short(s.owner or "?") .. "|r")
  elseif s then
    v.status:SetText(WARN .. "Fermée|r · " .. G.raidName(s.raid) .. "\n" .. MUTED .. "Menée par " .. short(s.owner or "?") .. ", le " .. date("%d/%m à %H:%M", s.t or 0) .. "|r")
  else
    v.status:SetText(MUTED .. "Aucune soft réserve pour l'instant.|r")
  end
  if lead then
    v.lead:Show(); v.who:Hide()
    v.st.raid = v.st.raid or (s and s.raid) or G.currentRaid() or "hyjal"
    v.st.max = v.st.max or (s and s.max) or 1
    if v.st.plus == nil then v.st.plus = s and s.plus or 10 end
    for _, b in ipairs(v.raidB) do b:Style(b.k == v.st.raid and "ribbon" or "dark") end
    v.max1:Style(v.st.max == 1 and "ribbon" or "dark"); v.max2:Style(v.st.max == 2 and "ribbon" or "dark")
    v.plus0:Style(v.st.plus == 0 and "ribbon" or "dark"); v.plus10:Style(v.st.plus > 0 and "ribbon" or "dark")
    v.openB:SetLabel(s and s.open and "Fermer la réserve" or (s and recent and s.raid == v.st.raid and "Rouvrir" or "Ouvrir la réserve"))
    v.openB:Style(s and s.open and "dark" or "plate")
  else
    v.lead:Hide(); v.who:Show()
    v.who:SetText("Les officiers (rang " .. (G.data().cfg.rank or 1) .. " ou plus haut) et le chef du raid ouvrent les réserves. Vous réservez ici dès qu'elles sont ouvertes.")
  end
  -- mes réserves
  local mine = G.mine()
  for i, r in ipairs(v.mineR) do
    local id = mine[i]
    if s and i <= (s.max or 1) then
      r:Show(); r.id = id
      if id then
        r.box:SetItem(id); r.box:Show(); r.del:Show()
        local b = G.bonus(CF.playerKey(), id, s)
        r.name:SetText(qcol(id) .. CF.itemName(id) .. "|r" .. (b > 0 and (GOLD .. "  +" .. b .. "|r") or ""))
        r.src:SetText(CF.itemSource(id))
      else
        r.box:Hide(); r.del:Hide(); r.name:SetText(MUTED .. "Réserve " .. i .. " libre|r"); r.src:SetText("")
      end
      if not s.open then r.del:Hide() end
    else r:Hide() end
  end
  local max = s and s.max or 1
  v.pick:SetPoint("TOPLEFT", 10, -28 - max * 50 - 6)
  v.mineHint:SetPoint("TOPLEFT", 10, -28 - max * 50 - 42)
  if s and s.open then v.pick:Show(); v.pick:Style("plate")
  else v.pick:Hide() end
  v.mineHint:SetText(not s and "Une fois la réserve ouverte, choisissez ici vos pièces : vos BiS sont proposées en premier." or
    (s.open and "Vos réserves sont envoyées au raid et à la guilde. Elles comptent en premier quand la pièce tombe ; à réserve égale, le jet départage (SR+ ajouté)." or "Réserve fermée : vos choix restent valables pour ce raid."))
  -- réserves du raid
  local items = G.byItem(s)
  local players = 0; if s then for _ in pairs(s.res) do players = players + 1 end end
  v.count:SetText(s and (players .. " joueur" .. (players > 1 and "s" or "") .. " · " .. #items .. " pièce" .. (#items > 1 and "s" or "")) or "")
  v.list:set(items, function(r, x)
    r.box:SetItem(x.id)
    r.name:SetText(qcol(x.id) .. CF.itemName(x.id) .. "|r  " .. MUTED .. (CF.itemSource(x.id):gsub("^[^,]*, ", "")) .. "|r")
    local p = {}
    for _, w in ipairs(x.who) do p[#p + 1] = nameCol(w.name) .. (w.bonus > 0 and (GOLD .. " +" .. w.bonus .. "|r") or "") .. (CF.inGroup(w.name) and "" or (MUTED .. " (absent)|r")) end
    r.who:SetText(table.concat(p, MUTED .. " · |r"))
    r.n:SetText(#x.who > 1 and (#x.who .. " SR") or "")
  end)
  v.empty:SetText(not s and "Pas encore de réserve." or (#items == 0 and "Personne n'a encore réservé." or ""))
  if #items == 0 then v.empty:Show() else v.empty:Hide() end
end

-------------------------------------------------------------------------------
-- Butin et présence
-------------------------------------------------------------------------------
local KIND = { [""] = MUTED .. "-|r", sr = GOLD .. "SR|r", bis = GREEN .. "BiS|r", os = MUTED .. "hors spé|r" }
local NEXT = { [""] = "sr", sr = "bis", bis = "os", os = "" }
local function buildLoot(v)
  v.hist = card(v, "Historique du butin"); v.hist:SetPoint("TOPLEFT", 10, 0); v.hist:SetSize(546, 496)
  v.share = skinButton(v.hist, 150, 22, "Partager à la guilde", function()
    local n = G.shareLoot(); print(GOLD .. "Compagnon Forever|r : " .. n .. " attribution" .. (n > 1 and "s envoyées" or " envoyée") .. " à la guilde.")
  end, 10)
  v.share:SetPoint("TOPRIGHT", -8, -5); v.share.tip = "Envoie les 60 dernières attributions aux membres qui ont l'addon (fusionnées avec les leurs)."
  local head = CreateFrame("Frame", nil, v.hist); head:SetPoint("TOPLEFT", 8, -30); head:SetSize(530, 20); fill(head, C.plateA, C.plateB)
  for _, h in ipairs({ { "DATE", 6 }, { "JOUEUR", 58 }, { "PIÈCE", 170 }, { "TYPE", 470 } }) do local fs = text(head, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1]) end
  v.hl = rows(v.hist, 16, 25, 530, function(r)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.d = text(r, 10, C.muted); r.d:SetPoint("LEFT", 6, 0)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 58, 0); r.p:SetWidth(108)
    r.box = iconBox(r, 20); r.box:SetPoint("LEFT", 168, 0)
    r.it = text(r, 11, C.ink); r.it:SetPoint("LEFT", 194, 0); r.it:SetWidth(270)
    r.k = text(r, 11, C.ink); r.k:SetPoint("LEFT", 470, 0)
    r.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink("item:" .. self.x.id)
      if G.canLead() then GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "Clic : changer le type (SR, BiS, hors spé) · Maj+clic droit : retirer la ligne|r", 1, 1, 1, true) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self, btn)
      if not G.canLead() then return end
      if btn == "RightButton" and IsShiftKeyDown() then G.removeLoot(self.x) elseif btn == "LeftButton" then G.setKind(self.x, NEXT[self.x.k or ""] or "") end
    end)
  end)
  v.hl.f:SetPoint("TOPLEFT", 8, -52)
  v.hEmpty = text(v.hist, 12, C.muted); v.hEmpty:SetPoint("TOP", 0, -140); v.hEmpty:SetWidth(480); v.hEmpty:SetWordWrap(true); v.hEmpty:SetJustifyH("CENTER")
  v.hEmpty:SetText("Rien pour l'instant. En raid, chaque pièce rare ou épique reçue (« X reçoit le butin ») s'inscrit ici, avec SR ou BiS quand c'est le cas.")

  v.att = card(v, "Présence"); v.att:SetPoint("TOPLEFT", 566, 0); v.att:SetPoint("TOPRIGHT", -10, 0); v.att:SetHeight(496)
  v.attSub = text(v.att, 10, C.muted); v.attSub:SetPoint("TOPLEFT", 10, -26); v.attSub:SetWidth(260); v.attSub:SetWordWrap(true)
  v.snap = skinButton(v.att, 260, 24, "Relever la présence maintenant", function()
    local n = G.snapshot(G.currentRaid()); print(GOLD .. "Compagnon Forever|r : présence relevée (" .. n .. " joueurs).")
  end, 10)
  v.snap:SetPoint("TOPLEFT", 10, -54)
  local head2 = CreateFrame("Frame", nil, v.att); head2:SetPoint("TOPLEFT", 8, -86); head2:SetSize(264, 20); fill(head2, C.plateA, C.plateB)
  for _, h in ipairs({ { "JOUEUR", 6 }, { "SOIRÉES", 130 }, { "PIÈCES", 205 } }) do local fs = text(head2, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1]) end
  v.al = rows(v.att, 14, 25, 264, function(r)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(120)
    r.barBg = r:CreateTexture(nil, "ARTWORK"); r.barBg:SetPoint("LEFT", 130, -6); r.barBg:SetSize(60, 4); r.barBg:SetColorTexture(hex("#061114"))
    r.bar = r:CreateTexture(nil, "OVERLAY"); r.bar:SetPoint("LEFT", r.barBg, "LEFT"); r.bar:SetHeight(4); U.gradient(r.bar, C.tealL, C.teal)
    r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 130, 3)
    r.it = text(r, 11, C.ink); r.it:SetPoint("LEFT", 205, 0)
    r.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(self.x.name)
      GameTooltip:AddLine("Présent " .. self.x.n .. " soirée" .. (self.x.n > 1 and "s" or "") .. " sur " .. self.x.total, 1, 1, 1)
      GameTooltip:AddLine(self.x.items .. " pièce" .. (self.x.items > 1 and "s" or "") .. " reçue" .. (self.x.items > 1 and "s" or "") .. (self.x.last and (", la dernière le " .. date("%d/%m", self.x.last)) or ""), 1, 1, 1)
      GameTooltip:Show()
    end
  end)
  v.al.f:SetPoint("TOPLEFT", 8, -108)
end
local function refreshLoot(v)
  local lead = G.canLead()
  if lead then v.share:Show(); v.snap:Show() else v.share:Hide(); v.snap:Hide() end
  local loot = G.data().loot
  v.hl:set(loot, function(r, e)
    r.d:SetText(date("%d/%m", e.t)); r.p:SetText(nameCol(e.p))
    r.box:SetItem(e.id); r.it:SetText(qcol(e.id) .. CF.itemName(e.id) .. "|r")
    r.k:SetText(KIND[e.k or ""] or (e.k or ""))
  end)
  if #loot == 0 then v.hEmpty:Show() else v.hEmpty:Hide() end
  local list, nights = G.attendance(8)
  v.attSub:SetText(nights == 0 and "Aucune soirée relevée : la présence se note à chaque boss vaincu en raid." or (nights .. " dernière" .. (nights > 1 and "s" or "") .. " soirée" .. (nights > 1 and "s" or "") .. " relevée" .. (nights > 1 and "s" or "") .. ". Peu de pièces pour beaucoup de présence : à servir en priorité."))
  v.al:set(list, function(r, x)
    r.p:SetText(nameCol(x.name))
    r.n:SetText(x.n .. " / " .. x.total); r.bar:SetWidth(math.max(1, 60 * x.n / math.max(1, x.total)))
    r.it:SetText((x.items == 0 and x.n >= 3) and (GOLD .. "0|r") or tostring(x.items))
  end)
end

-------------------------------------------------------------------------------
-- Préparation du raid
-------------------------------------------------------------------------------
local ENCH_FR = { head = "tête", shoulder = "épaules", back = "dos", chest = "torse", wrist = "poignets", hands = "mains", legs = "jambes", feet = "pieds", weapon = "arme" }
local function buildPrep(v)
  v.comp = card(v, "Composition"); v.comp:SetPoint("TOPLEFT", 10, 0); v.comp:SetSize(250, 156)
  v.compL = {}
  for i = 1, 5 do local l = text(v.comp, 12, C.ink); l:SetPoint("TOPLEFT", 12, -28 - (i - 1) * 22); l:SetWidth(228); v.compL[i] = l end
  v.buffs = card(v, "Buffs du groupe"); v.buffs:SetPoint("TOPLEFT", 270, 0); v.buffs:SetSize(306, 156)
  v.buffL = {}
  for i = 1, 8 do local l = text(v.buffs, 11, C.ink); l:SetPoint("TOPLEFT", 12 + ((i - 1) % 2) * 148, -28 - math.floor((i - 1) / 2) * 28); l:SetWidth(146); v.buffL[i] = l end
  v.act = card(v, "Avant le pull"); v.act:SetPoint("TOPLEFT", 586, 0); v.act:SetPoint("TOPRIGHT", -10, 0); v.act:SetHeight(156)
  v.actT = text(v.act, 11, C.ink); v.actT:SetPoint("TOPLEFT", 12, -28); v.actT:SetWidth(236); v.actT:SetWordWrap(true); v.actT:SetSpacing(3)
  v.sayB = skinButton(v.act, 236, 24, "Annoncer les manques au raid", function() UI.announcePrep() end, 10); v.sayB:SetPoint("BOTTOMLEFT", 12, 10)
  v.tab = card(v); v.tab:SetPoint("TOPLEFT", 10, -166); v.tab:SetPoint("TOPRIGHT", -10, -166); v.tab:SetHeight(330)
  local head = CreateFrame("Frame", nil, v.tab); head:SetPoint("TOPLEFT", 8, -8); head:SetSize(820, 20); fill(head, C.plateA, C.plateB)
  for _, h in ipairs({ { "JOUEUR", 6 }, { "GR.", 150 }, { "SPÉ", 188 }, { "ADDON", 330 }, { "ENCHANTEMENTS", 420 }, { "TOUCHER", 600 }, { "BIS", 720 } }) do
    local fs = text(head, 9, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1])
  end
  v.pl = rows(v.tab, 11, 24, 820, function(r)
    r.p = text(r, 11, C.ink); r.p:SetPoint("LEFT", 6, 0); r.p:SetWidth(140)
    r.g = text(r, 11, C.muted); r.g:SetPoint("LEFT", 150, 0)
    r.s = text(r, 11, C.ink); r.s:SetPoint("LEFT", 188, 0); r.s:SetWidth(136)
    r.a = text(r, 11, C.ink); r.a:SetPoint("LEFT", 330, 0)
    r.e = text(r, 11, C.ink); r.e:SetPoint("LEFT", 420, 0); r.e:SetWidth(176)
    r.h = text(r, 11, C.ink); r.h:SetPoint("LEFT", 600, 0)
    r.b = text(r, 11, C.ink); r.b:SetPoint("LEFT", 720, 0)
  end)
  v.pl.f:SetPoint("TOPLEFT", 8, -30)
end
local function prepRows()
  local out = {}
  for _, x in ipairs(G.group()) do
    local e, p = x.e, x.e and x.e.prep
    if x.name == UnitName("player") then
      e = e or {}; local en = G.missingEnchants()
      local spec = CF.spec(); local th = CF.opt.talentHit(spec); local _, tot = CF.opt.score(spec, CF.opt.worn(spec), th)
      p = { ench = #en, encl = en, hit = (tot.hit or 0) + th, cap = D.specs[spec].role == "healer" and 0 or D.specs[spec].cap, ver = CF.VERSION }
    end
    out[#out + 1] = { x = x, e = e, p = p }
  end
  return out
end
function UI.announcePrep()
  local ench, hit, noaddon = {}, {}, 0
  for _, r in ipairs(prepRows()) do
    if not r.p then noaddon = noaddon + 1
    else
      if (r.p.ench or 0) > 0 then ench[#ench + 1] = r.x.name .. " (" .. r.p.ench .. ")" end
      if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then hit[#hit + 1] = r.x.name .. " (" .. fmt(r.p.hit) .. "/" .. r.p.cap .. " %)" end
    end
  end
  local msg = {}
  msg[#msg + 1] = #ench > 0 and ("Enchantements manquants : " .. table.concat(ench, ", ")) or "Enchantements : tout est bon"
  if #hit > 0 then msg[#msg + 1] = "Sous le cap de toucher : " .. table.concat(hit, ", ") end
  local chan = IsInRaid() and "RAID" or (IsInGroup() and "PARTY" or nil)
  for _, m in ipairs(msg) do if chan then SendChatMessage(m, chan) else print(GOLD .. "Compagnon Forever|r : " .. m) end end
end
local function refreshPrep(v)
  local list = G.group()
  local c = G.composition(list)
  v.compL[1]:SetText("Tanks : " .. GOLD .. c.tank .. "|r")
  v.compL[2]:SetText("Soigneurs : " .. GOLD .. c.healer .. "|r")
  v.compL[3]:SetText("Mêlée : " .. GOLD .. c.melee .. "|r")
  v.compL[4]:SetText("Distance et lanceurs : " .. GOLD .. c.ranged .. "|r")
  v.compL[5]:SetText(MUTED .. #list .. " joueur" .. (#list > 1 and "s" or "") .. (c.unknown > 0 and (" · " .. c.unknown .. " sans l'addon") or "") .. "|r")
  for i, b in ipairs(G.BUFFS) do
    local have = c.classes[b[1]]
    v.buffL[i]:SetText((have and (GREEN .. CHECK .. " ") or (WARN .. "× ")) .. b[2] .. "|r")
  end
  local rowsP = prepRows()
  local ench, under, addon = 0, 0, 0
  for _, r in ipairs(rowsP) do
    if r.p then addon = addon + 1; if (r.p.ench or 0) > 0 then ench = ench + 1 end; if (r.p.cap or 0) > 0 and r.p.hit and r.p.hit < r.p.cap - 0.05 then under = under + 1 end end
  end
  v.actT:SetText("Addon : " .. GOLD .. addon .. "|r / " .. #rowsP .. " joueurs\n" .. (ench > 0 and WARN or GREEN) .. ench .. "|r joueur" .. (ench > 1 and "s" or "") .. " avec un enchantement manquant\n" .. (under > 0 and WARN or GREEN) .. under .. "|r sous le cap de toucher")
  if IsInGroup() then v.sayB:Show() else v.sayB:Hide() end
  v.pl:set(rowsP, function(r, x)
    r.p:SetText(classCol(x.x.cls) .. x.x.name .. "|r" .. (x.x.online == false and (MUTED .. " (hors ligne)|r") or ""))
    r.g:SetText(tostring(x.x.group or ""))
    r.s:SetText(x.e and x.e.spec and CF.specShort(x.e.spec) or (MUTED .. "?|r"))
    local p = x.p
    if not p then
      r.a:SetText(WARN .. "non|r"); r.e:SetText(MUTED .. "-|r"); r.h:SetText(MUTED .. "-|r")
    else
      r.a:SetText(GREEN .. (p.ver or "oui") .. "|r")
      if (p.ench or 0) == 0 then r.e:SetText(GREEN .. CHECK .. " complets|r")
      elseif p.encl then local t = {}; for _, s in ipairs(p.encl) do t[#t + 1] = ENCH_FR[s] or s end; r.e:SetText(WARN .. table.concat(t, ", ") .. "|r")
      else r.e:SetText(WARN .. p.ench .. " manquant" .. (p.ench > 1 and "s" or "") .. "|r") end
      if (p.cap or 0) == 0 then r.h:SetText(MUTED .. "sans cap|r")
      else r.h:SetText((p.hit >= p.cap - 0.05 and GREEN or WARN) .. fmt(p.hit) .. "|r" .. MUTED .. " / " .. p.cap .. " %|r") end
    end
    if x.e and x.e.ids then
      local have, n = 0, 0
      for slot in pairs(x.e.ids) do n = n + 1; if x.e.own and x.e.own[slot] then have = have + 1 end end
      r.b:SetText(n > 0 and (have .. " / " .. n) or (MUTED .. "-|r"))
    else r.b:SetText(MUTED .. "-|r") end
  end)
end

-------------------------------------------------------------------------------
function UI.build(views)
  buildSR(views.sr); buildLoot(views.loot); buildPrep(views.prep)
end
function UI.refresh(kind, v)
  local ok, err = pcall(function()
    if kind == "sr" then refreshSR(v) elseif kind == "loot" then refreshLoot(v) elseif kind == "prep" then refreshPrep(v) end
  end)
  if not ok and not UI.warned then UI.warned = true; print(GOLD .. "Compagnon Forever|r : erreur d'affichage (" .. tostring(err) .. "). Envoyez ce message pour correction.") end
end
