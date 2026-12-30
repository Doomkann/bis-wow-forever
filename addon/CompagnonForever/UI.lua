-- Compagnon Forever : fenêtres (ma liste, guilde, stratégies), fenêtre du butin et fenêtre des liens.
local CF = CompagnonForever
local D = CompagnonForeverData
local GOLD, GREEN, GREY = "|cffe3c27d", "|cff1eff00", "|cff9d9d9d"
local QUALITY = { [0] = "ff9d9d9d", [1] = "ffffffff", [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee", [5] = "ffff8000" }

local function button(parent, w, h, text, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, h); b:SetText(text); b:SetScript("OnClick", onClick)
  return b
end
local function label(parent, size, text, r, g, b)
  local fs = parent:CreateFontString(nil, "OVERLAY", size == "big" and "GameFontNormalLarge" or size == "small" and "GameFontHighlightSmall" or "GameFontHighlight")
  if text then fs:SetText(text) end
  if r then fs:SetTextColor(r, g, b) end
  return fs
end
-- bouton à bascule (onglet, spé, liste) : enfoncé si actif
local function toggle(parent, w, text, onClick)
  local b = button(parent, w, 22, text, onClick)
  function b:SetActive(on) if on then self:LockHighlight(); self:GetFontString():SetTextColor(1, 0.82, 0) else self:UnlockHighlight(); self:GetFontString():SetTextColor(1, 1, 1) end end
  return b
end

-------------------------------------------------------------------------------
-- Fenêtre des liens : un addon ne peut pas ouvrir de navigateur, on donne l'adresse à copier.
-------------------------------------------------------------------------------
local urlFrame
function CF.showURL(url)
  if not urlFrame then
    urlFrame = CreateFrame("Frame", "CompagnonForeverURL", UIParent, "BasicFrameTemplateWithInset")
    urlFrame:SetSize(460, 110); urlFrame:SetPoint("CENTER", 0, 120); urlFrame:SetFrameStrata("DIALOG")
    urlFrame:EnableMouse(true); urlFrame:SetMovable(true); urlFrame:RegisterForDrag("LeftButton")
    urlFrame:SetScript("OnDragStart", urlFrame.StartMoving); urlFrame:SetScript("OnDragStop", urlFrame.StopMovingOrSizing)
    urlFrame.title = label(urlFrame, nil, "Adresse du site"); urlFrame.title:SetPoint("TOP", 0, -6)
    local hint = label(urlFrame, "small", "Ctrl+C pour copier, puis collez l'adresse dans votre navigateur."); hint:SetPoint("TOPLEFT", 16, -34)
    local eb = CreateFrame("EditBox", nil, urlFrame, "InputBoxTemplate")
    eb:SetSize(420, 24); eb:SetPoint("TOPLEFT", 20, -56); eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() urlFrame:Hide() end)
    eb:SetScript("OnEnterPressed", function() urlFrame:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.url); self:HighlightText() end end)
    eb:SetScript("OnKeyUp", function(self, key) if IsControlKeyDown() and (key == "C" or key == "X") then urlFrame:Hide(); print(GOLD .. "Compagnon Forever|r : adresse copiée.") end end)
    urlFrame.eb = eb
  end
  urlFrame.eb.url = url; urlFrame.eb:SetText(url); urlFrame:Show(); urlFrame.eb:SetFocus(); urlFrame.eb:HighlightText()
end

-------------------------------------------------------------------------------
-- Fenêtre principale
-------------------------------------------------------------------------------
local main, tabs, pages = nil, {}, {}
local ROWS = {}
local function tipItem(self)
  if not self.itemId then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.itemId); GameTooltip:Show()
end

local function buildMine(p)
  -- spé
  p.specBtns = {}
  local specs = (D.classes[CF.classToken()] or {}).specs or {}
  local x = 0
  for i, sp in ipairs(specs) do
    local b = toggle(p, 112, D.specs[sp].n, function() CF.setSpec(sp) end)
    b:SetPoint("TOPLEFT", 10 + x, -6); x = x + 116; b.spec = sp; p.specBtns[i] = b
  end
  -- palier
  p.tierPre = toggle(p, 90, "Pré-raid", function() CF.setTier("pre") end); p.tierPre:SetPoint("TOPRIGHT", -104, -6)
  p.tierRaid = toggle(p, 90, "Phase 1", function() CF.setTier("raid") end); p.tierRaid:SetPoint("TOPRIGHT", -10, -6)
  -- listes
  p.listBtns = {}
  p.listLbl = label(p, "small", "Liste :"); p.listLbl:SetPoint("TOPLEFT", 12, -38)
  for i = 1, 8 do
    local b = toggle(p, 80, "", function(self) CF.setList(self.list) end)
    b:SetPoint("TOPLEFT", 54 + (i - 1) * 82, -34); p.listBtns[i] = b
  end
  p.listSub = label(p, "small", ""); p.listSub:SetPoint("TOPLEFT", 12, -62); p.listSub:SetTextColor(0.7, 0.7, 0.7)
  p.progress = label(p, nil, ""); p.progress:SetPoint("TOPRIGHT", -12, -62)
  -- emplacements
  for i, s in ipairs(D.slots) do
    local r = CreateFrame("Button", nil, p)
    r:SetSize(640, 22); r:SetPoint("TOPLEFT", 8, -80 - (i - 1) * 23)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.03 or 0)
    r.slot = label(r, "small", s[2]); r.slot:SetPoint("LEFT", 4, 0); r.slot:SetWidth(74); r.slot:SetJustifyH("LEFT"); r.slot:SetTextColor(0.6, 0.6, 0.6)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 80, 0)
    r.name = label(r, nil, ""); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetWidth(220); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.src = label(r, "small", ""); r.src:SetPoint("LEFT", r.name, "RIGHT", 6, 0); r.src:SetWidth(170); r.src:SetJustifyH("LEFT"); r.src:SetWordWrap(false); r.src:SetTextColor(0.75, 0.75, 0.75)
    r.ench = label(r, "small", ""); r.ench:SetPoint("LEFT", r.src, "RIGHT", 6, 0); r.ench:SetWidth(120); r.ench:SetJustifyH("LEFT"); r.ench:SetWordWrap(false); r.ench:SetTextColor(0.12, 1, 0)
    r.check = label(r, nil, ""); r.check:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnEnter", tipItem); r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", function(self, btn)
      if not self.itemId then return end
      if btn == "RightButton" then CF.toggleManual(self.itemId)
      elseif IsModifiedClick("CHATLINK") then local _, link = GetItemInfo(self.itemId); if link then ChatEdit_InsertLink(link) end end
    end)
    r.slotId = s[1]; ROWS[i] = r
  end
  local help = label(p, "small", "Clic droit : cocher ou décocher une pièce obtenue ailleurs. Maj+clic : lien dans la discussion.")
  help:SetPoint("BOTTOMLEFT", 12, 34); help:SetTextColor(0.6, 0.6, 0.6)
  p.siteBtn = button(p, 150, 22, "Page de la spé", function() CF.showURL(CF.url("spec", CF.spec())) end); p.siteBtn:SetPoint("BOTTOMLEFT", 10, 6)
  p.guideBtn = button(p, 150, 22, "Guide de classe", function() CF.showURL(CF.url("guide", CF.spec())) end); p.guideBtn:SetPoint("LEFT", p.siteBtn, "RIGHT", 6, 0)
  p.ver = label(p, "small", "Données du site : " .. D.version); p.ver:SetPoint("BOTTOMRIGHT", -12, 10); p.ver:SetTextColor(0.5, 0.5, 0.5)
end

local function refreshMine(p)
  local spec, tier, list = CF.spec(), CF.tier(), CF.list()
  for _, b in ipairs(p.specBtns) do b:SetActive(b.spec == spec) end
  p.tierPre:SetActive(tier == "pre"); p.tierRaid:SetActive(tier == "raid")
  local ls = CF.listsFor(spec, tier)
  for i, b in ipairs(p.listBtns) do
    local l = ls[i]
    if l then b.list = l; b:SetText(D.lists[l].n == "Consensus" and "Consensus" or D.lists[l].n); b:SetActive(l == list); b:Show() else b:Hide() end
  end
  p.listSub:SetText(CF.listName(list, true))
  local sel = CF.mySelection()
  local w = sel.weapon and select(9, GetItemInfo(sel.weapon))
  local two = w == "INVTYPE_2HWEAPON"
  local y = -80
  for _, r in ipairs(ROWS) do
    local id = sel[r.slotId]
    r.itemId = id
    local hidden = (r.slotId == "relic" or r.slotId == "ranged" or r.slotId == "offhand") and not id
    if hidden then r:Hide() else r:Show(); r:SetPoint("TOPLEFT", 8, y); y = y - 23 end
    if id then
      r.icon:SetTexture(GetItemIcon(id) or 134400)
      r.name:SetText("|c" .. (QUALITY[CF.itemQuality(id)] or "ffffffff") .. CF.itemName(id) .. "|r")
      r.src:SetText(CF.itemSource(id))
      local e = CF.enchant(spec, r.slotId, two)
      r.ench:SetText(e and e[1] or "")
      local st = CF.ownState(id)
      r.check:SetText(st == "equip" and (GREEN .. "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t portée|r") or st == "bag" and (GREEN .. "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t sac|r") or st == "bank" and (GREEN .. "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t banque|r") or st == "manual" and (GREEN .. "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t obtenue|r") or (GREY .. "à obtenir|r"))
    else
      r.icon:SetTexture(nil); r.name:SetText(GREY .. "-|r"); r.src:SetText(""); r.ench:SetText(""); r.check:SetText("")
    end
  end
  local have, n = CF.myProgress()
  p.progress:SetText(string.format("%d / %d pièces obtenues", have, n))
end

-- Onglet Guilde
local GROWS = {}
local function buildGuild(p)
  p.title = label(p, nil, ""); p.title:SetPoint("TOPLEFT", 12, -10)
  p.sync = button(p, 140, 22, "Synchroniser", function() CF.broadcast(true); CF.request() end); p.sync:SetPoint("TOPRIGHT", -10, -6)
  p.onlyRaid = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate"); p.onlyRaid:SetSize(24, 24); p.onlyRaid:SetPoint("TOPRIGHT", -170, -5)
  p.onlyRaid.text = label(p, "small", "Seulement le groupe"); p.onlyRaid.text:SetPoint("RIGHT", p.onlyRaid, "LEFT", -2, 0)
  p.onlyRaid:SetScript("OnClick", function() CF.refresh() end)
  local head = { { "Joueur", 8 }, { "Spé", 150 }, { "Liste", 270 }, { "BiS obtenues", 440 }, { "Vu", 560 } }
  for _, h in ipairs(head) do local fs = label(p, "small", h[1]); fs:SetPoint("TOPLEFT", h[2], -40); fs:SetTextColor(1, 0.82, 0) end
  local sf = CreateFrame("ScrollFrame", nil, p, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 4, -56); sf:SetPoint("BOTTOMRIGHT", -28, 40)
  local c = CreateFrame("Frame", nil, sf); c:SetSize(620, 10); sf:SetScrollChild(c); p.content = c
  local help = label(p, "small", "Seuls les joueurs qui ont l'addon apparaissent. Survolez un joueur pour voir les pièces qui lui manquent.")
  help:SetPoint("BOTTOMLEFT", 12, 14); help:SetTextColor(0.6, 0.6, 0.6)
end
local function ago(t) local d = time() - (t or 0); if d < 3600 then return math.floor(d / 60) .. " min" elseif d < 86400 then return math.floor(d / 3600) .. " h" end return math.floor(d / 86400) .. " j" end
local function refreshGuild(p)
  local g = GetGuildInfo("player")
  p.title:SetText(GOLD .. (g or "Sans guilde") .. "|r : besoins BiS partagés")
  local list = {}
  for who, e in pairs(CF.roster()) do if not p.onlyRaid:GetChecked() or CF.inGroup(who) then list[#list + 1] = { who = who, e = e } end end
  table.sort(list, function(a, b) return a.who < b.who end)
  for i, x in ipairs(list) do
    local r = GROWS[i]
    if not r then
      r = CreateFrame("Frame", nil, p.content); r:SetSize(620, 18); r:SetPoint("TOPLEFT", 0, -(i - 1) * 19); r:EnableMouse(true)
      r.cols = {}
      for j, xx in ipairs({ 4, 146, 266, 436, 556 }) do local fs = label(r, "small", ""); fs:SetPoint("LEFT", xx, 0); fs:SetWidth(j == 3 and 165 or 120); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); r.cols[j] = fs end
      r:SetScript("OnEnter", function(self)
        local e = self.e; if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(CF.short(self.who) .. " : pièces à obtenir")
        for _, slot in ipairs(CF.SLOT_ORDER) do local id = e.ids[slot]; if id and not e.own[slot] then GameTooltip:AddLine("|c" .. (QUALITY[CF.itemQuality(id)] or "ffffffff") .. CF.itemName(id) .. "|r", 1, 1, 1) end end
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", GameTooltip_Hide)
      GROWS[i] = r
    end
    local have, n = 0, 0
    for slot, id in pairs(x.e.ids) do n = n + 1; if x.e.own[slot] then have = have + 1 end end
    r.who, r.e = x.who, x.e
    r.cols[1]:SetText(CF.classColor(x.e.spec) .. CF.short(x.who) .. "|r")
    r.cols[2]:SetText(CF.specShort(x.e.spec))
    r.cols[3]:SetText(CF.listName(x.e.list) .. (x.e.tier == "raid" and " (phase 1)" or " (pré-raid)"))
    r.cols[4]:SetText(have .. " / " .. n)
    r.cols[5]:SetText(x.e.self and "vous" or ago(x.e.t))
    r:Show()
  end
  for i = #list + 1, #GROWS do GROWS[i]:Hide() end
  p.content:SetHeight(math.max(10, #list * 19))
end

-- Onglet Stratégies : liens vers les pages de boss du site
local function buildStrat(p)
  local t = label(p, nil, "Stratégies de boss du site, par raid et par rôle, avec vidéos."); t:SetPoint("TOPLEFT", 12, -10)
  local y = -40
  for _, R in ipairs(D.strats) do
    local h = label(p, nil, GOLD .. R.n .. "|r"); h:SetPoint("TOPLEFT", 12, y)
    local all = button(p, 110, 20, "Tout le raid", function() CF.showURL(CF.url("strat", R.id)) end); all:SetPoint("TOPRIGHT", -12, y + 3)
    y = y - 22
    local col = 0
    for _, B in ipairs(R.b) do
      local b = button(p, 205, 20, B[2], function() CF.showURL(CF.url("strat", B[1])) end)
      b:SetPoint("TOPLEFT", 12 + col * 210, y)
      local fs = b:GetFontString(); fs:SetWidth(195); fs:SetWordWrap(false)
      col = col + 1; if col == 3 then col = 0; y = y - 22 end
    end
    if col ~= 0 then y = y - 22 end
    y = y - 10
  end
end

local function selectTab(i)
  for j, pg in ipairs(pages) do if j == i then pg:Show() else pg:Hide() end; tabs[j]:SetActive(j == i) end
  main.page = i; CF.refresh()
end

local function build()
  main = CreateFrame("Frame", "CompagnonForeverFrame", UIParent, "BasicFrameTemplateWithInset")
  main:SetSize(680, 580); main:SetPoint("CENTER"); main:SetFrameStrata("HIGH"); main:SetClampedToScreen(true)
  main:EnableMouse(true); main:SetMovable(true); main:RegisterForDrag("LeftButton")
  main:SetScript("OnDragStart", main.StartMoving); main:SetScript("OnDragStop", main.StopMovingOrSizing)
  tinsert(UISpecialFrames, "CompagnonForeverFrame")
  main.title = label(main, nil, GOLD .. "Compagnon Forever|r"); main.title:SetPoint("TOP", 0, -6)
  for i, name in ipairs({ "Ma liste BiS", "Guilde", "Stratégies" }) do
    local t = toggle(main, 120, name, function() selectTab(i) end)
    t:SetPoint("TOPLEFT", 10 + (i - 1) * 124, -30); tabs[i] = t
    local pg = CreateFrame("Frame", nil, main); pg:SetPoint("TOPLEFT", 4, -56); pg:SetPoint("BOTTOMRIGHT", -4, 4); pages[i] = pg
  end
  buildMine(pages[1]); buildGuild(pages[2]); buildStrat(pages[3])
  main:Hide()
  main:SetScript("OnShow", function() CF.refresh() end)
  selectTab(1)
end

function CF.refresh()
  if not main or not main:IsShown() then return end
  if main.page == 1 then refreshMine(pages[1]) elseif main.page == 2 then refreshGuild(pages[2]) end
end
function CF.onRoster() if main and main:IsShown() and main.page == 2 then refreshGuild(pages[2]) end end
function CF.toggle() if not main then build() end; if main:IsShown() then main:Hide() else main:Show() end end

-------------------------------------------------------------------------------
-- Fenêtre du butin : pièces tombées qui sont BiS pour quelqu'un, et pour qui
-------------------------------------------------------------------------------
local loot, LROWS = nil, {}
local function buildLoot()
  loot = CreateFrame("Frame", "CompagnonForeverLoot", UIParent, "BasicFrameTemplateWithInset")
  loot:SetSize(420, 60); loot:SetPoint("RIGHT", -120, 60); loot:SetFrameStrata("DIALOG"); loot:SetClampedToScreen(true)
  loot:EnableMouse(true); loot:SetMovable(true); loot:RegisterForDrag("LeftButton")
  loot:SetScript("OnDragStart", loot.StartMoving); loot:SetScript("OnDragStop", loot.StopMovingOrSizing)
  loot.title = label(loot, nil, GOLD .. "Butin : à qui c'est BiS|r"); loot.title:SetPoint("TOP", 0, -6)
  loot.clear = button(loot, 70, 18, "Vider", function() CF.clearLoot(); loot:Hide() end); loot.clear:SetPoint("BOTTOMRIGHT", -8, 6)
  loot.hint = label(loot, "small", "Membres présents d'abord ; |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t : déjà obtenue."); loot.hint:SetPoint("BOTTOMLEFT", 10, 10); loot.hint:SetTextColor(0.6, 0.6, 0.6)
end
function CF.showLoot(force)
  if not loot then buildLoot() end
  if #CF.lootItems == 0 then if force then print(GOLD .. "Compagnon Forever|r : aucune pièce BiS de la guilde tombée pour l'instant.") end; loot:Hide(); return end
  local y = -30
  for i, x in ipairs(CF.lootItems) do
    local r = LROWS[i]
    if not r then
      r = CreateFrame("Button", nil, loot); r:SetSize(400, 34)
      r.item = label(r, nil, ""); r.item:SetPoint("TOPLEFT", 4, 0); r.item:SetWidth(392); r.item:SetJustifyH("LEFT"); r.item:SetWordWrap(false)
      r.who = label(r, "small", ""); r.who:SetPoint("TOPLEFT", 14, -16); r.who:SetWidth(382); r.who:SetJustifyH("LEFT"); r.who:SetWordWrap(false)
      r:SetScript("OnEnter", function(self) if self.link then GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetHyperlink(self.link); GameTooltip:Show() end end)
      r:SetScript("OnLeave", GameTooltip_Hide)
      r:SetScript("OnClick", function(self) if self.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.link) end end)
      LROWS[i] = r
    end
    r:SetPoint("TOPLEFT", 10, y); y = y - 36
    r.link = x.link; r.item:SetText(x.link)
    local needs, parts = CF.needers(x.id), {}
    table.sort(needs, function(a, b)
      local ga, gb = CF.inGroup(a.name), CF.inGroup(b.name)
      if a.has ~= b.has then return not a.has end
      if ga ~= gb then return ga end
      return a.name < b.name
    end)
    for _, n in ipairs(needs) do
      parts[#parts + 1] = CF.classColor(n.e.spec) .. CF.short(n.name) .. "|r " .. GREY .. "(" .. CF.specShort(n.e.spec) .. ")|r" .. (n.has and (GREEN .. " |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t|r") or "") .. (CF.inGroup(n.name) and "" or (GREY .. " absent|r"))
    end
    r.who:SetText(table.concat(parts, ", "))
    r:Show()
  end
  for i = #CF.lootItems + 1, #LROWS do LROWS[i]:Hide() end
  loot:SetHeight(30 + #CF.lootItems * 36 + 30)
  loot:Show()
end

function CF.onLogin()
  CF.buildMinimap()
  print(GOLD .. "Compagnon Forever|r chargé (données du " .. D.version .. "). Tapez /cf pour ouvrir la fenêtre, /cf aide pour les commandes.")
end

-------------------------------------------------------------------------------
-- Bouton autour de la minicarte : clic gauche pour la fenêtre, clic droit pour le butin, à glisser pour le déplacer.
-------------------------------------------------------------------------------
local mini
local function placeMini()
  local a = math.rad((CF.db.minimap and CF.db.minimap.angle) or 215)
  local r = (Minimap:GetWidth() / 2) + 10
  mini:ClearAllPoints(); mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
function CF.buildMinimap()
  if mini or not Minimap then return end
  CF.db.minimap = CF.db.minimap or {}
  mini = CreateFrame("Button", "CompagnonForeverMinimapButton", Minimap)
  mini:SetSize(31, 31); mini:SetFrameStrata("MEDIUM"); mini:SetFrameLevel(8)
  mini:RegisterForClicks("LeftButtonUp", "RightButtonUp"); mini:RegisterForDrag("LeftButton")
  mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bg = mini:CreateTexture(nil, "BACKGROUND"); bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background"); bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5)
  local icon = mini:CreateTexture(nil, "ARTWORK"); icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11"); icon:SetSize(17, 17); icon:SetPoint("TOPLEFT", 7, -6)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local border = mini:CreateTexture(nil, "OVERLAY"); border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); border:SetSize(53, 53); border:SetPoint("TOPLEFT")
  mini:SetScript("OnClick", function(_, btn) if btn == "RightButton" then CF.showLoot(true) else CF.toggle() end end)
  mini:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter(); local cx, cy = GetCursorPosition(); local s = Minimap:GetEffectiveScale()
      CF.db.minimap.angle = math.deg(math.atan2(cy / s - my, cx / s - mx)); placeMini()
    end)
  end)
  mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  mini:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine(GOLD .. "Compagnon Forever|r")
    local have, n = CF.myProgress()
    GameTooltip:AddLine(CF.specShort(CF.spec()) .. " · " .. CF.listName(CF.list()) .. " : " .. have .. " / " .. n .. " pièces", 1, 1, 1)
    GameTooltip:AddLine("Clic gauche : ouvrir la fenêtre", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Clic droit : butin du raid (à qui c'est BiS)", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Glisser : déplacer le bouton", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  mini:SetScript("OnLeave", GameTooltip_Hide)
  placeMini()
  if CF.db.minimap.hide then mini:Hide() end
end
function CF.toggleMinimap()
  CF.db.minimap = CF.db.minimap or {}; CF.db.minimap.hide = not CF.db.minimap.hide
  if not mini then CF.buildMinimap() end
  if CF.db.minimap.hide then mini:Hide() else mini:Show() end
  print(GOLD .. "Compagnon Forever|r : bouton de la minicarte " .. (CF.db.minimap.hide and "masqué (/cf minicarte pour le remettre)." or "affiché."))
end
