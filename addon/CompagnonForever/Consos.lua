-- Compagnon Forever : consommables de raid. Combien en prendre, ce qu'on a déjà (sacs et banque), les composants qui manquent et leur prix.
-- Données : ConsoData.lua (guides de wowtbc.gg pour chaque spé, recettes du jeu).
-- Prix d'un composant, dans cet ordre : marchand, Auctionator ou TradeSkillMaster s'ils sont installés, sinon le dernier relevé fait avec le
-- bouton de la page, hôtel des ventes ouvert.
local CF = CompagnonForever
local Tr = CF.Tr
local U = CF._ui
local C, text, skinButton, card, up = U.C, U.text, U.skinButton, U.card, U.up
local GOLD, GREEN, MUTED, WARN, TITLE7 = U.GOLD, U.GREEN, U.MUTED, "|cffff8a57", U.TITLE7
local DATA = CompagnonForeverConsos
local X = {}
CF.conso = X

X.CATS = CF.late{ flask = "Flacon", elixir = "Élixir", food = "Nourriture", potion = "Potion", weapon = "Arme", misc = "Autre", surv = "Survie" }
X.FROM = CF.late{ q = "se gagne par une quête", b = "se ramasse sur des ennemis", v = "se vend chez un marchand" }
local ORDER = { flask = 1, elixir = 2, food = 3, potion = 4, weapon = 5, misc = 6, surv = 7 }

-------------------------------------------------------------------------------
-- Ce que j'ai : sacs et banque
-------------------------------------------------------------------------------
local atBank, bankSeen = false, false
local function count(id, bank)
  local f = (C_Item and C_Item.GetItemCount) or GetItemCount; if not f then return 0 end
  local ok, n = pcall(f, id, bank and true or false, false, bank and true or false); return ok and tonumber(n) or 0
end
local function memo() local c = CF.char; c.consoBank = c.consoBank or {}; return c.consoBank end
-- sacs, banque. La banque lue par le jeu, sinon celle notée à la dernière visite
function X.have(id)
  local bags = count(id); local bank = math.max(0, count(id, true) - bags)
  if bank == 0 and not bankSeen then bank = memo()[id] or 0 end
  return bags, bank
end
local function noteBank()
  if not DATA or not CF.char then return end
  bankSeen = true; local m = memo(); wipe(m)
  for _, t in ipairs({ DATA.items, DATA.mats }) do for id in pairs(t) do local n = count(id, true) - count(id); if n > 0 then m[id] = n end end end
  CF.char.consoBankAt = time()
end

-------------------------------------------------------------------------------
-- Prix, en pièces de cuivre
-------------------------------------------------------------------------------
local function prices() CF.db.prices = CF.db.prices or {}; local k = (GetRealmName and GetRealmName() or "?") .. "|" .. (UnitFactionGroup and UnitFactionGroup("player") or "?"); CF.db.prices[k] = CF.db.prices[k] or {}; return CF.db.prices[k] end
function X.source()
  if Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.GetAuctionPriceByItemID then return "Auctionator" end
  if TSM_API and TSM_API.GetCustomPriceValue then return "TradeSkillMaster" end
end
-- prix à l'unité, et s'il vient d'un marchand
function X.price(id)
  local m = DATA.mats[id]; if m and m[3] then return m[3], true end
  local s, p = X.source()
  if s == "Auctionator" then local ok, v = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "Compagnon Forever", id); p = ok and v
  elseif s then local ok, v = pcall(TSM_API.GetCustomPriceValue, "dbmarket", "i:" .. id); p = ok and v end
  if type(p) == "number" and p > 0 then return p end
  local o = prices()[id]; if o then return o.p end
end
function X.money(c)
  c = math.floor((c or 0) + 0.5); local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100; local t = {}
  if g > 0 then t[#t + 1] = g .. "|cffffd700" .. Tr"po" .. "|r" end
  if s > 0 and g < 1000 then t[#t + 1] = s .. "|cffc7c7cf" .. Tr"pa" .. "|r" end
  if k > 0 and g == 0 then t[#t + 1] = k .. "|cffeda55f" .. Tr"pc" .. "|r" end
  return #t > 0 and table.concat(t, " ") or "0"
end

-------------------------------------------------------------------------------
-- Mon plan
-------------------------------------------------------------------------------
local function spec() return CF.mainSpec() or CF.spec() end
function X.plan() local c = CF.char; c.conso = c.conso or { q = {} }; c.conso.raids = c.conso.raids or 1; c.conso.hours = c.conso.hours or 3; return c.conso end
-- liste de la spé, puis les consommables utiles à tous, rangés par catégorie
function X.list(sp)
  local l, seen = {}, {}
  for i, x in ipairs(DATA.specs[sp or spec() or ""] or {}) do seen[x[1]] = true; l[#l + 1] = { id = x[1], best = x[2] == 1, i = i } end
  for i, id in ipairs(DATA.all) do if not seen[id] then l[#l + 1] = { id = id, i = 100 + i } end end
  for _, x in ipairs(l) do x.cat = DATA.items[x.id][3] end
  table.sort(l, function(a, b) local p, q = ORDER[a.cat], ORDER[b.cat]; if p ~= q then return p < q end if (a.best and 1 or 0) ~= (b.best and 1 or 0) then return a.best or false end return a.i < b.i end)
  return l
end
-- quantité conseillée pour un raid : de quoi couvrir la durée ; un seul flacon et un seul plat à la fois
function X.suggest()
  local P, q, once = X.plan(), {}, {}
  for _, x in ipairs(X.list()) do
    local it = DATA.items[x.id]
    if x.best then
      local one = x.cat == "flask" or x.cat == "food" or (x.cat == "weapon" and it[5] ~= "v")
      if not (one and once[x.cat]) then
        once[x.cat] = true
        q[x.id] = (x.cat == "potion" or it[4] == 0) and 5 or math.min(12, math.ceil(P.hours * 60 / it[4]))
      end
    end
  end
  P.q[spec()] = q
end
function X.qty() local P = X.plan(); local s = spec(); if not P.q[s] then X.suggest() end; return P.q[s] end
function X.set(id, n) X.qty()[id] = n > 0 and math.min(n, 200) or nil end
-- bilan : par consommable, puis tout ce qu'il faut réunir
function X.report()
  local P, q, rows, need, order = X.plan(), X.qty(), {}, {}, {}
  local function add(id, n) if not need[id] then need[id] = 0; order[#order + 1] = id end; need[id] = need[id] + n end
  for _, x in ipairs(X.list()) do
    local it, want = DATA.items[x.id], (q[x.id] or 0) * P.raids
    local bags, bank = X.have(x.id); local miss = math.max(0, want - bags - bank)
    local r = { id = x.id, cat = x.cat, best = x.best, q = q[x.id] or 0, want = want, bags = bags, bank = bank, miss = miss }
    if it[9] then
      local crafts = math.ceil(miss / it[8]); r.cost = 0
      for i = 1, #it[9], 2 do local id, n = it[9][i], it[9][i + 1] * crafts; if n > 0 then add(id, n) end; local p = X.price(id); if p then r.cost = r.cost and r.cost + p * n else r.cost = nil; if n > 0 then r.unknown = true end end end
    else if miss > 0 then add(x.id, miss) end; local p = X.price(x.id); if p then r.cost = p * miss elseif miss > 0 then r.unknown = true end end
    r.buy = not (it[5] == "q") and X.price(x.id) or nil
    rows[#rows + 1] = r
  end
  local mats, total, blind = {}, 0, 0
  for _, id in ipairs(order) do
    local bags, bank = X.have(id); if DATA.items[id] and not (DATA.items[id][9]) then bags, bank = 0, 0 end   -- déjà déduit plus haut
    local m = math.max(0, need[id] - bags - bank); local p, vendor = X.price(id)
    mats[#mats + 1] = { id = id, need = need[id], bags = bags, bank = bank, miss = m, price = p, vendor = vendor, cost = p and p * m }
    if m > 0 then if p then total = total + p * m else blind = blind + 1 end end
  end
  table.sort(mats, function(a, b) local x, y = a.miss > 0, b.miss > 0; if x ~= y then return x end if (a.cost or -1) ~= (b.cost or -1) then return (a.cost or -1) > (b.cost or -1) end return a.id < b.id end)
  return rows, mats, total, blind
end

-------------------------------------------------------------------------------
-- Relevé des prix à l'hôtel des ventes (sur clic)
-------------------------------------------------------------------------------
local atAH, asking, batch = false, false, {}
function X.canScan() return atAH and C_AuctionHouse and C_AuctionHouse.SearchForItemKeys and C_AuctionHouse.MakeItemKey and true or false end
function X.scanPrices()
  if not X.canScan() or asking then return false end
  local keys, seen = {}, {}
  local function add(id) if not seen[id] and #keys < 100 and not (DATA.mats[id] and DATA.mats[id][3]) then seen[id] = true; local ok, k = pcall(C_AuctionHouse.MakeItemKey, id); if ok and k then keys[#keys + 1] = k end end end
  local rows, mats = X.report(); for _, m in ipairs(mats) do add(m.id) end
  for _, r in ipairs(rows) do if r.q > 0 then add(r.id); for i = 1, #(DATA.items[r.id][9] or {}), 2 do add(DATA.items[r.id][9][i]) end end end
  if #keys == 0 then return false end
  asking, batch = true, {}
  local ok = pcall(C_AuctionHouse.SearchForItemKeys, keys, {}); if not ok then asking = false end
  C_Timer.After(8, function() if asking then asking = false; X.refresh() end end)
  return ok
end
local function browse()
  if not asking then return end
  local ok, l = pcall(C_AuctionHouse.GetBrowseResults); local n = 0
  for _, r in ipairs(ok and type(l) == "table" and l or {}) do
    local id = r.itemKey and r.itemKey.itemID; local p = tonumber(r.minPrice)
    if id and p and p > 0 and (DATA.items[id] or DATA.mats[id]) then batch[id] = math.min(batch[id] or p, p); prices()[id] = { p = batch[id], t = time() }; n = n + 1 end
  end
  if C_AuctionHouse.HasFullBrowseResults and not C_AuctionHouse.HasFullBrowseResults() then pcall(C_AuctionHouse.RequestMoreBrowseResults) else asking = false end
  if n > 0 then CF.db.pricesAt = time() end
  X.refresh()
end

-------------------------------------------------------------------------------
-- Page « Consos de raid »
-------------------------------------------------------------------------------
local P
local function name(id) local n = CF.GetItemInfo and CF.GetItemInfo(id); if n then return n end; local d = DATA.items[id] or DATA.mats[id]; return d and (CF.english and d[2] or d[1]) or ("#" .. id) end
X.itemName = name
local function link(id) local _, l = CF.GetItemInfo(id); if l and HandleModifiedItemClick then HandleModifiedItemClick(l) end end
local function stepper(parent, w, get, set)
  local s = CreateFrame("Frame", nil, parent); s:SetSize(w, 22)
  s.m = skinButton(s, 20, 20, "-", function() set(get() - (IsShiftKeyDown() and 5 or 1)) end, 12); s.m:SetPoint("LEFT")
  s.p = skinButton(s, 20, 20, "+", function() set(get() + (IsShiftKeyDown() and 5 or 1)) end, 12); s.p:SetPoint("RIGHT")
  s.v = text(s, 12, C.gold); s.v:SetPoint("CENTER"); s.v:SetJustifyH("CENTER"); return s
end
function X.build(page)
  P = page
  local a = card(page, Tr"Mes consommables"); a:SetPoint("TOPLEFT", 12, -8); a:SetSize(520, 600); P.left = a
  local l1 = text(a, 11, C.muted); l1:SetPoint("TOPLEFT", 12, -36); l1:SetText(Tr"Raids à préparer")
  P.raids = stepper(a, 76, function() return X.plan().raids end, function(n) X.plan().raids = math.max(1, math.min(10, n)); X.refresh() end); P.raids:SetPoint("TOPLEFT", 112, -31)
  local l2 = text(a, 11, C.muted); l2:SetPoint("TOPLEFT", 204, -36); l2:SetText(Tr"Durée d'un raid")
  P.hours = stepper(a, 76, function() return X.plan().hours end, function(n) X.plan().hours = math.max(1, math.min(6, n)); X.refresh() end); P.hours:SetPoint("TOPLEFT", 292, -31)
  P.auto = skinButton(a, 132, 24, Tr"Quantités conseillées", function() X.suggest(); X.refresh() end, 11); P.auto:SetPoint("TOPRIGHT", -10, -30)
  P.auto.tip = Tr"Remet les quantités du guide de votre spé, selon la durée du raid. Vos chiffres sont remplacés."
  for _, h in ipairs({ { Tr"Par raid", 262 }, { Tr"Sacs", 348 }, { Tr"Banque", 386 }, { Tr"Manque", 436 }, }) do local fs = text(a, 10, C.gold); fs:SetPoint("TOPLEFT", h[2], -64); fs:SetText(h[1]) end
  P.rows = CF.guildUI.rows(a, 13, 37, 500, function(r)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(28, 28); r.ic:SetPoint("LEFT", 5, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.n = text(r, 12, C.ink); r.n:SetPoint("TOPLEFT", 40, -4); r.n:SetWidth(208); r.s = text(r, 10, C.muted); r.s:SetPoint("TOPLEFT", 40, -20); r.s:SetWidth(208)
    r.q = stepper(r, 76, function() return X.qty()[r.x.id] or 0 end, function(n) X.set(r.x.id, n); X.refresh() end); r.q:SetPoint("LEFT", 250, 0)
    r.bags = text(r, 12, C.ink); r.bags:SetPoint("LEFT", 340, 0); r.bank = text(r, 12, C.ink); r.bank:SetPoint("LEFT", 382, 0); r.miss = text(r, 12, C.ink); r.miss:SetPoint("LEFT", 430, 0)
    r.tip = function(self) X.tip(self, self.x.id, self.x) end
    r:SetScript("OnClick", function(self) link(self.x.id) end)
  end); P.rows.f:SetPoint("TOPLEFT", 10, -80)
  local b = card(page, Tr"Composants à réunir"); b:SetPoint("TOPLEFT", 540, -8); b:SetSize(304, 600); P.right = b
  P.mats = CF.guildUI.rows(b, 12, 33, 284, function(r)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(24, 24); r.ic:SetPoint("LEFT", 4, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.n = text(r, 11, C.ink); r.n:SetPoint("TOPLEFT", 34, -4); r.n:SetWidth(160); r.s = text(r, 10, C.muted); r.s:SetPoint("TOPLEFT", 34, -18); r.s:SetWidth(160)
    r.c = text(r, 11, C.ink); r.c:SetPoint("RIGHT", -6, 0); r.c:SetWidth(88); r.c:SetJustifyH("RIGHT")
    r.tip = function(self) X.tip(self, self.x.id, nil, self.x) end
    r:SetScript("OnClick", function(self) link(self.x.id) end)
  end); P.mats.f:SetPoint("TOPLEFT", 10, -32)
  P.none = text(b, 12, C.muted); P.none:SetPoint("TOP", 0, -180); P.none:SetWidth(240); P.none:SetWordWrap(true); P.none:SetJustifyH("CENTER")
  P.tl = text(b, 11, C.muted); P.tl:SetPoint("TOPLEFT", 12, -460); P.tl:SetText(Tr"Coût des composants qui manquent")
  P.total = text(b, 18, C.gold, TITLE7); P.total:SetPoint("TOPLEFT", 12, -478)
  P.note = text(b, 10, C.muted); P.note:SetPoint("TOPLEFT", 12, -504); P.note:SetWidth(280); P.note:SetWordWrap(true); P.note:SetSpacing(2); P.note:SetJustifyV("TOP")
  P.scan = skinButton(b, 280, 28, Tr"Relever les prix à l'hôtel des ventes", function() if not X.canScan() then print(GOLD .. Tr"Compagnon Forever|r : " .. Tr"ouvrez d'abord l'hôtel des ventes, puis recliquez.") elseif X.scanPrices() then X.refresh() else print(GOLD .. Tr"Compagnon Forever|r : " .. Tr"rien à relever pour l'instant : choisissez d'abord vos quantités.") end end, 11); P.scan:SetPoint("BOTTOMLEFT", 12, 12)
end
function X.tip(self, id, r, m)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. id); local it = DATA.items[id]; GameTooltip:AddLine(" ")
  if r then
    if it[4] > 0 then GameTooltip:AddLine(string.format(Tr"Dure %d min.", it[4]), 1, 1, 1) end
    if r.want > 0 then GameTooltip:AddLine(string.format(Tr"Pour %d raids : %d, il en manque %d.", X.plan().raids, r.want, r.miss), 1, 1, 1, true) end
    if it[9] then
      local t = {}; for i = 1, #it[9], 2 do t[#t + 1] = it[9][i + 1] .. " " .. name(it[9][i]) end
      GameTooltip:AddLine(Tr"Recette : " .. table.concat(t, ", ") .. (it[8] > 1 and string.format(Tr" (en donne %d)", it[8]) or ""), 1, 1, 1, true)
      local who = CF.craft and CF.craft.who(it[6]) or {}; if #who > 0 then GameTooltip:AddLine(Tr"Dans la guilde : " .. CF.craft.namesText(who), 1, 1, 1, true) end
      if r.miss > 0 and r.cost then GameTooltip:AddLine(Tr"Composants pour ceux qui manquent : " .. X.money(r.cost), 1, 1, 1, true) end
      if r.miss > 0 and r.buy then GameTooltip:AddLine(Tr"Achetés tout faits : " .. X.money(r.buy * r.miss) .. (r.cost and r.buy * r.miss < r.cost and (GREEN .. Tr" (moins cher)|r") or ""), 1, 1, 1, true) end
    elseif X.FROM[it[5]] then GameTooltip:AddLine(Tr"Pas de recette : " .. X.FROM[it[5]] .. ".", 1, 1, 1, true) end
  elseif m then
    GameTooltip:AddLine(string.format(Tr"Il en faut %d. Dans vos sacs : %d, en banque : %d.", m.need, m.bags, m.bank), 1, 1, 1, true)
    if m.price then GameTooltip:AddLine((m.vendor and Tr"Chez un marchand, l'unité : " or Tr"Prix relevé, l'unité : ") .. X.money(m.price), 1, 1, 1, true) end
  end
  GameTooltip:AddLine(MUTED .. Tr"Maj+clic : lien, ou recherche si l'hôtel des ventes est ouvert|r", 1, 1, 1, true); GameTooltip:Show()
end
local pend
function X.refresh()
  if not P or not P.rows or not CF.page or CF.page() ~= 9 then return end
  local plan, sp = X.plan(), spec(); local rows, mats, total, blind = X.report()
  P.left.title:SetText(up(Tr"Mes consommables") .. "  ·  " .. up(CF.specShort(sp)))
  P.raids.v:SetText(plan.raids); P.hours.v:SetText(plan.hours .. " h")
  P.rows:set(rows, function(r, x)
    local on = x.q > 0; r.ic:SetTexture(CF.itemIcon(x.id)); r.ic:SetAlpha(on and 1 or 0.45)
    r.n:SetText((on and "" or MUTED) .. name(x.id) .. (on and "" or "|r")); r.s:SetText(X.CATS[x.cat] .. (x.best and (GOLD .. "  ·  " .. Tr"meilleur choix" .. "|r") or "") .. (on and x.miss > 0 and x.cost and x.cost > 0 and ("  ·  " .. X.money(x.cost)) or ""))
    r.q.v:SetText(x.q); r.bags:SetText(x.bags > 0 and x.bags or (MUTED .. "0|r")); r.bank:SetText(x.bank > 0 and x.bank or (MUTED .. "0|r"))
    r.miss:SetText(not on and (MUTED .. "-|r") or x.miss == 0 and (GREEN .. Tr"prêt" .. "|r") or (WARN .. x.miss .. "|r"))
  end)
  P.mats:set(mats, function(r, x)
    r.ic:SetTexture(CF.itemIcon(x.id)); r.n:SetText((x.miss > 0 and "" or MUTED) .. name(x.id) .. (x.miss > 0 and "" or "|r"))
    r.s:SetText(math.min(x.need, x.bags + x.bank) .. " / " .. x.need .. (x.vendor and ("  ·  " .. Tr"marchand") or DATA.items[x.id] and ("  ·  " .. Tr"à trouver") or ""))
    r.c:SetText(x.miss == 0 and (GREEN .. Tr"prêt" .. "|r") or x.cost and X.money(x.cost) or (MUTED .. Tr"prix ?" .. "|r"))
  end)
  local miss = 0; for _, m in ipairs(mats) do if m.miss > 0 then miss = miss + 1 end end
  P.right.title:SetText(up(Tr"Composants à réunir") .. "  " .. miss)
  P.none:SetText(#mats == 0 and (next(X.qty()) and Tr"Tout est prêt pour vos raids." or Tr"Choisissez vos quantités à gauche.") or "")
  P.total:SetText(miss == 0 and (GREEN .. Tr"Rien à acheter" .. "|r") or blind == miss and "?" or (blind > 0 and Tr"au moins " or "") .. X.money(total))
  local src = X.source(); local t = {}
  if blind > 0 then t[#t + 1] = WARN .. string.format(Tr"%d prix inconnus.", blind) .. "|r" end
  t[#t + 1] = src and string.format(Tr"Prix donnés par %s.", src) or CF.db.pricesAt and (Tr"Prix relevés le " .. date(Tr"%d/%m à %H:%M", CF.db.pricesAt) .. ".") or Tr"Ouvrez l'hôtel des ventes et cliquez ci-dessous pour avoir les prix."
  t[#t + 1] = bankSeen and Tr"Banque à jour." or CF.char.consoBankAt and (Tr"Banque vue le " .. date(Tr"%d/%m à %H:%M", CF.char.consoBankAt) .. ".") or Tr"Ouvrez votre banque une fois pour qu'elle soit comptée."
  P.note:SetText(table.concat(t, " "))
  if src then P.scan:Hide() else P.scan:Show(); P.scan:SetLabel(asking and Tr"Relevé en cours..." or Tr"Relever les prix à l'hôtel des ventes"); P.scan:Style(X.canScan() and "plate" or "dark") end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "GET_ITEM_INFO_RECEIVED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, e)
  if not DATA then return end
  if e == "BANKFRAME_OPENED" then atBank = true; C_Timer.After(0.6, function() noteBank(); X.refresh() end)
  elseif e == "BANKFRAME_CLOSED" then atBank = false
  elseif e == "AUCTION_HOUSE_SHOW" then atAH = true elseif e == "AUCTION_HOUSE_CLOSED" then atAH, asking = false, false
  elseif string.find(e, "BROWSE_RESULTS", 1, true) then browse(); return
  elseif atBank and e ~= "GET_ITEM_INFO_RECEIVED" then noteBank() end
  if pend or CF.page() ~= 9 then return end; pend = true; C_Timer.After(0.4, function() pend = nil; X.refresh() end)
end)
