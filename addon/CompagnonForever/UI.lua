-- Compagnon Forever : interface, dans l'habillage du site (sarcelle profonde, cadres bronze, plaques dorées).
local CF = CompagnonForever
local D = CompagnonForeverData

-------------------------------------------------------------------------------
-- Palette et petits outils de dessin
-------------------------------------------------------------------------------
local function hex(h) h = h:gsub("#", ""); return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local C = {
  bgTop = "#0f2a31", bgBot = "#08171c", headTop = "#0f4652", headBot = "#0b2d35",
  frame = "#0d2026", edge = "#2c4a4e", navedge = "#4d8f95", bronze = "#b08447", bronzeL = "#e3c27d",
  gold = "#e8c26a", ink = "#f2e8d2", muted = "#9db3ae", plA = "#1d4a56", plB = "#12313a", plHA = "#2a6473", plHB = "#1a4551",
  plateA = "#ecd093", plateB = "#b88a4c", plateInk = "#2a1a0c", ribA = "#1f9ab0", ribB = "#0e5664", ribInk = "#f6eedb",
  tile = "#0b2228", tileH = "#10313a", teal = "#1d8ea2", tealL = "#5cc8d6", green = "#1eff00", warn = "#ff8a57",
}
local GOLD, GREEN, MUTED = "|cffe8c26a", "|cff1eff00", "|cff9db3ae"
local QUALITY = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "3d8cff", [4] = "b55cff", [5] = "ff8000" }
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local MEDIA = "Interface\\AddOns\\CompagnonForever\\media\\"
local TITLE = MEDIA .. "Cinzel-800.ttf"   -- police des titres du site (Cinzel, licence OFL)
local TITLE7 = MEDIA .. "Cinzel-700.ttf"
local DOWN = " |TInterface\\Buttons\\Arrow-Down-Up:14|t"   -- flèche des menus déroulants
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t"
local LOGO = "Interface\\AddOns\\CompagnonForever\\media\\shield"   -- le logo du site (bouclier et épée)

local function fmt(v) local t = string.format("%.1f", v or 0):gsub("%.0$", ""); return (t:gsub("%.", ",")) end
local function pct(v) return (v >= 0.05 and "+" or (v <= -0.05 and "-" or "")) .. fmt(math.abs(v)) .. " %" end
local function solid(tex, h, a) local r, g, b = hex(h); tex:SetColorTexture(r, g, b, a or 1) end
-- dégradé vertical : haut -> bas
local function gradient(tex, top, bot, a)
  tex:SetColorTexture(1, 1, 1, 1)
  local r1, g1, b1 = hex(top); local r2, g2, b2 = hex(bot)
  if tex.SetGradient and CreateColor then
    tex:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a or 1), CreateColor(r1, g1, b1, a or 1))
  elseif tex.SetGradientAlpha then
    tex:SetGradientAlpha("VERTICAL", r2, g2, b2, a or 1, r1, g1, b1, a or 1)
  else solid(tex, top, a) end
end
local function fill(f, top, bot, layer)
  local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetAllPoints()
  if bot then gradient(t, top, bot) else solid(t, top) end
  return t
end
-- cadre d'un pixel (4 traits), éventuellement en retrait
local function border(f, h, a, inset)
  local i = inset or 0
  local L = {}
  local function line(p1, x1, y1, p2, x2, y2, w, hh)
    local t = f:CreateTexture(nil, "BORDER"); t:SetPoint(p1, x1, y1); t:SetPoint(p2, x2, y2)
    if w then t:SetWidth(w) else t:SetHeight(hh) end
    L[#L + 1] = t
  end
  line("TOPLEFT", i, -i, "TOPRIGHT", -i, -i, nil, 1)
  line("BOTTOMLEFT", i, i, "BOTTOMRIGHT", -i, i, nil, 1)
  line("TOPLEFT", i, -i, "BOTTOMLEFT", i, i, 1, nil)
  line("TOPRIGHT", -i, -i, "BOTTOMRIGHT", -i, i, 1, nil)
  function L.color(_, hh, aa) local r, g, b = hex(hh); for k = 1, 4 do L[k]:SetColorTexture(r, g, b, aa or 1) end end
  L:color(h, a)
  return L
end
-- majuscules avec les accents français (string.upper ne les connaît pas)
local ACC = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["â"] = "Â", ["ô"] = "Ô", ["î"] = "Î", ["û"] = "Û", ["ç"] = "Ç" }
local function up(t) t = string.upper(t or ""); for k, v in pairs(ACC) do t = t:gsub(k, v) end; return t end
local function text(parent, size, color, font, flags)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(font or FONT, size or 12, flags or "")
  if color then fs:SetTextColor(hex(color)) end
  fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
  return fs
end

-- Bouton « plaque » (style des onglets et boutons du site). kind : "plate" (doré), "dark" (sarcelle), "ribbon" (actif).
local function skinButton(parent, w, h, label, onClick, size, font)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints()
  b.edge = border(b, C.navedge)
  b.label = text(b, size or 12, C.ink, font or FONT); b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER"); b.label:SetText(label or "")
  function b:SetLabel(t) self.label:SetText(t) end
  function b:Style(kind)
    self.kind = kind
    if kind == "plate" then gradient(self.bg, C.plateA, C.plateB); self.edge:color(C.bronzeL); self.label:SetTextColor(hex(C.plateInk))
    elseif kind == "ribbon" then gradient(self.bg, C.ribA, C.ribB); self.edge:color(C.bronzeL); self.label:SetTextColor(hex(C.ribInk))
    elseif kind == "green" then gradient(self.bg, "#3c9a4b", "#1e5c2a"); self.edge:color("#8fe39c"); self.label:SetTextColor(hex("#ffffff"))
    elseif kind == "red" then gradient(self.bg, "#a8472f", "#642213"); self.edge:color("#f0a48c"); self.label:SetTextColor(hex("#ffffff"))
    else gradient(self.bg, C.plA, C.plB); self.edge:color(C.navedge); self.label:SetTextColor(hex(C.ink)) end
  end
  b:SetScript("OnEnter", function(self) if self.kind == "dark" then gradient(self.bg, C.plHA, C.plHB); self.edge:color(C.bronze) end; if self.tip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.tip, 1, 1, 1, true); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function(self) self:Style(self.kind); GameTooltip_Hide() end)
  b:SetScript("OnClick", onClick)
  b:Style("dark")
  return b
end

-- Fenêtre habillée : fond dégradé, cadre bronze, bandeau de titre, bouton fermer.
local function window(name, w, h, title, sub)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetSize(w, h); f:SetFrameStrata("HIGH"); f:SetClampedToScreen(true); f:SetToplevel(true)
  f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  fill(f, C.bgTop, C.bgBot)
  border(f, C.bronze); border(f, "#000000", 0.6, 1)
  local head = CreateFrame("Frame", nil, f); head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(sub and 74 or 34)
  fill(head, C.headTop, C.headBot, "ARTWORK")
  local line = head:CreateTexture(nil, "OVERLAY"); line:SetColorTexture(hex(C.bronze)); line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(1)
  local lx = 14
  if sub then
    -- titre principal : celui du site, avec son ornement (texture faite par tools/addon_title.py)
    f.title = head:CreateTexture(nil, "OVERLAY"); f.title:SetTexture(MEDIA .. "title"); f.title:SetTexCoord(0, 1, 0.2, 0.8); f.title:SetSize(216, 65); f.title:SetPoint("CENTER", 0, 0)
  else
    f.title = text(head, 15, C.gold, TITLE7); f.title:SetPoint("TOPLEFT", lx, -9); f.title:SetText(up(title)); f.title:SetShadowOffset(0, -1)
  end
  if sub then f.sub = text(head, 10, C.muted); f.sub:SetPoint("LEFT", lx, 10); f.sub:SetText(sub) end
  local close = CreateFrame("Button", nil, head); close:SetSize(24, 24); close:SetPoint("TOPRIGHT", -6, sub and -25 or -5)
  close.x = text(close, 18, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×")
  close:SetScript("OnEnter", function(s) s.x:SetTextColor(hex(C.bronzeL)) end)
  close:SetScript("OnLeave", function(s) s.x:SetTextColor(hex(C.muted)) end)
  close:SetScript("OnClick", function() f:Hide() end)
  f.head = head
  return f
end

-- Carte (bloc du site) : fond sombre, cadre sarcelle, titre en petites capitales dorées.
local function card(parent, title)
  local c = CreateFrame("Frame", nil, parent)
  fill(c, "#0d2026", "#091a1f"); c.edge = border(c, C.edge)
  if title then c.title = text(c, 11, C.gold, TITLE7); c.title:SetPoint("TOPLEFT", 10, -9); c.title:SetText(up(title)) end
  return c
end

-------------------------------------------------------------------------------
-- Fenêtre des liens (un addon ne peut pas ouvrir de navigateur : adresse à copier)
-------------------------------------------------------------------------------
local urlFrame
function CF.showURL(url, what)
  if not urlFrame then
    urlFrame = window("CompagnonForeverURL", 480, 124, "Ouvrir sur le site")
    urlFrame:SetFrameStrata("DIALOG"); urlFrame:SetPoint("CENTER", 0, 160)
    urlFrame.what = text(urlFrame, 12, C.ink); urlFrame.what:SetPoint("TOPLEFT", 16, -46)
    local box = CreateFrame("Frame", nil, urlFrame); box:SetPoint("TOPLEFT", 14, -66); box:SetPoint("TOPRIGHT", -14, -66); box:SetHeight(26)
    fill(box, "#061114"); border(box, C.bronze)
    local eb = CreateFrame("EditBox", nil, box); eb:SetPoint("TOPLEFT", 8, -2); eb:SetPoint("BOTTOMRIGHT", -8, 2)
    eb:SetFont(FONT, 12, ""); eb:SetTextColor(hex(C.tealL)); eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() urlFrame:Hide() end)
    eb:SetScript("OnEnterPressed", function() urlFrame:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.url); self:HighlightText() end end)
    eb:SetScript("OnKeyUp", function(_, key) if IsControlKeyDown() and (key == "C" or key == "X") then urlFrame.hint:SetText(GREEN .. "Copié !|r Collez l'adresse dans votre navigateur.") ; C_Timer.After(1.2, function() urlFrame:Hide() end) end end)
    urlFrame.eb = eb
    urlFrame.hint = text(urlFrame, 11, C.muted); urlFrame.hint:SetPoint("TOPLEFT", 16, -100)
  end
  urlFrame.what:SetText(what or "Adresse de la page")
  urlFrame.hint:SetText("Ctrl+C pour copier, puis collez l'adresse dans votre navigateur.")
  urlFrame.eb.url = url; urlFrame.eb:SetText(url); urlFrame:Show(); urlFrame.eb:SetFocus(); urlFrame.eb:HighlightText()
end

-- Fenêtre de texte à copier (diagnostics)
local textFrame
function CF.showText(title, hint, body)
  if not textFrame then
    textFrame = window("CompagnonForeverText", 560, 360, title)
    textFrame:SetFrameStrata("DIALOG"); textFrame:SetPoint("CENTER", 0, 80)
    textFrame.hint = text(textFrame, 11, C.muted); textFrame.hint:SetPoint("TOPLEFT", 16, -46)
    local box = CreateFrame("Frame", nil, textFrame); box:SetPoint("TOPLEFT", 14, -66); box:SetPoint("BOTTOMRIGHT", -14, 14)
    fill(box, "#061114"); border(box, C.bronze)
    local sc = CreateFrame("ScrollFrame", "CompagnonForeverTextScroll", box, "UIPanelScrollFrameTemplate")
    sc:SetPoint("TOPLEFT", 8, -6); sc:SetPoint("BOTTOMRIGHT", -28, 6)
    local eb = CreateFrame("EditBox", nil, sc); eb:SetMultiLine(true); eb:SetWidth(490); eb:SetAutoFocus(false)
    eb:SetFont(FONT, 11, ""); eb:SetTextColor(hex(C.ink))
    eb:SetScript("OnEscapePressed", function() textFrame:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.body); self:HighlightText() end end)
    sc:SetScrollChild(eb)
    textFrame.eb = eb
  end
  textFrame.hint:SetText(hint or "")
  textFrame.eb.body = body; textFrame.eb:SetText(body); textFrame:Show(); textFrame.eb:SetFocus(); textFrame.eb:HighlightText()
end

-------------------------------------------------------------------------------
-- Fenêtre principale
-------------------------------------------------------------------------------
local main, tabs, pages = nil, {}, {}
local W, H = 860, 742

-- Disposition de la feuille, comme sur le site : colonne gauche et colonne droite.
local LEFT = { "head", "neck", "shoulder", "back", "chest", "wrist", "weapon", "offhand", "last" }
local RIGHT = { "hands", "waist", "legs", "feet", "ring1", "ring2", "trinket1", "trinket2" }
local LABEL = {}
for _, s in ipairs(D.slots) do LABEL[s[1]] = s[2] end

local SLOTS = {}
local function slotCard(parent, right)
  local s = CreateFrame("Button", nil, parent)
  s:SetSize(300, 50); s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  s.hl = s:CreateTexture(nil, "BACKGROUND"); s.hl:SetAllPoints(); s.hl:SetColorTexture(hex(C.tileH)); s.hl:SetAlpha(0)
  -- icône avec cadre de qualité
  s.iconBox = CreateFrame("Frame", nil, s); s.iconBox:SetSize(40, 40)
  s.iconBox:SetPoint(right and "RIGHT" or "LEFT", right and -2 or 2, 0)
  s.qual = fill(s.iconBox, "#000000"); s.qedge = border(s.iconBox, "#555555")
  s.icon = s.iconBox:CreateTexture(nil, "ARTWORK"); s.icon:SetPoint("TOPLEFT", 2, -2); s.icon:SetPoint("BOTTOMRIGHT", -2, 2); s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  s.done = s.iconBox:CreateTexture(nil, "OVERLAY"); s.done:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); s.done:SetSize(18, 18); s.done:SetPoint("BOTTOMRIGHT", 4, -4)
  -- textes
  local anchor, x = right and "TOPRIGHT" or "TOPLEFT", right and -50 or 50
  s.lbl = text(s, 9, C.muted); s.lbl:SetPoint(anchor, x, -2)
  s.name = text(s, 12, C.ink); s.name:SetPoint(anchor, x, -13); s.name:SetWidth(246)
  s.src = text(s, 10, C.muted); s.src:SetPoint(anchor, x, -27); s.src:SetWidth(246)
  s.ench = text(s, 10, C.green); s.ench:SetPoint(anchor, x, -39); s.ench:SetWidth(246)
  if right then for _, fs in ipairs({ s.lbl, s.name, s.src, s.ench }) do fs:SetJustifyH("RIGHT") end end
  s:SetScript("OnEnter", function(self)
    self.hl:SetAlpha(0.9)
    if self.itemId then
      GameTooltip:SetOwner(self, right and "ANCHOR_LEFT" or "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.itemId)
      GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "Clic : choisir une autre pièce · Clic droit : marquer comme obtenue · Maj+clic : lien dans la discussion|r", 1, 1, 1, true); GameTooltip:Show()
    elseif self.slotReal then
      GameTooltip:SetOwner(self, right and "ANCHOR_LEFT" or "ANCHOR_RIGHT"); GameTooltip:AddLine(MUTED .. "Clic : choisir une pièce|r"); GameTooltip:Show()
    end
  end)
  s:SetScript("OnLeave", function(self) self.hl:SetAlpha(0); GameTooltip_Hide() end)
  s:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then if self.itemId then CF.toggleManual(self.itemId) end
    elseif IsModifiedClick("CHATLINK") then if self.itemId then local _, link = CF.GetItemInfo(self.itemId); if link then ChatEdit_InsertLink(link) end end
    elseif CF.openPicker then CF.openPicker(self, right) end
  end)
  return s
end

-- Menu déroulant des listes
local menu
local function openListMenu(anchor)
  if not menu then
    menu = CreateFrame("Frame", nil, main); menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetWidth(330)
    fill(menu, "#0f2a31", "#08171c"); border(menu, C.bronze); menu.items = {}
  end
  if menu:IsShown() then menu:Hide(); return end
  local ls = CF.listsFor(CF.spec(), CF.tier())
  for i, p in ipairs(ls) do
    local it = menu.items[i]
    if not it then
      it = CreateFrame("Button", nil, menu); it:SetSize(322, 34); it:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 35)
      it.hl = it:CreateTexture(nil, "BACKGROUND"); it.hl:SetAllPoints(); it.hl:SetColorTexture(hex(C.tileH)); it.hl:SetAlpha(0)
      it.n = text(it, 12, C.ink); it.n:SetPoint("TOPLEFT", 10, -4)
      it.s = text(it, 10, C.muted); it.s:SetPoint("TOPLEFT", 10, -19)
      it.on = text(it, 12, C.gold); it.on:SetPoint("RIGHT", -10, 0)
      it:SetScript("OnEnter", function(self) self.hl:SetAlpha(1) end)
      it:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) end)
      it:SetScript("OnClick", function(self) menu:Hide(); CF.setList(self.p) end)
      menu.items[i] = it
    end
    it.p = p; it.n:SetText(D.lists[p].n); it.s:SetText(D.lists[p].s); it.on:SetText(p == CF.list() and CHECK or ""); it:Show()
  end
  for i = #ls + 1, #menu.items do menu.items[i]:Hide() end
  menu:SetHeight(8 + #ls * 35); menu:ClearAllPoints(); menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2); menu:Show()
end

-- Choix d'une autre pièce pour un emplacement, comme sur le site : toutes les pièces proposées à la spé,
-- classées selon les poids des stats et le cap de toucher, avec ce que chacune change par rapport à la liste affichée.
local picker
local PROWS = 10
local function pickerFill()
  local P = picker
  for i, r in ipairs(P.rows) do
    local x = P.items[i + P.off]
    if x then
      r.id, r.reset = x.id, x.reset == true
      if x.reset then
        r.icon:SetTexture("Interface\\Buttons\\UI-RefreshButton"); r.name:SetText(GOLD .. "Revenir au choix de la liste|r")
        r.src:SetText(MUTED .. (x.id and CF.itemName(x.id) or "") .. "|r"); r.d:SetText("")
      else
        r.icon:SetTexture(CF.itemIcon(x.id))
        local q = CF.itemQuality(x.id)
        local own = CF.ownState(x.id)
        r.name:SetText("|cff" .. (QUALITY[q] or "ffffff") .. CF.itemName(x.id) .. "|r" .. (own and (" " .. CHECK) or ""))
        r.src:SetText(MUTED .. (x.worn and "Portée · " or "") .. CF.itemSource(x.id) .. "|r")
        if x.cur then r.d:SetText(GOLD .. "choisie|r")
        else r.d:SetText((x.d >= 0.05 and GREEN or (x.d <= -0.05 and "|cffff8a57" or MUTED)) .. pct(x.d) .. "|r") end
      end
      r.hl:SetAlpha(x.cur and 0.6 or 0); r.cur = x.cur == true
      r:Show()
    else r:Hide() end
  end
  local n = #P.items
  P.more:SetText(n > PROWS and (MUTED .. (P.off + 1) .. "-" .. math.min(n, P.off + PROWS) .. " sur " .. n .. " · molette pour faire défiler|r") or "")
end
function CF.openPicker(card, right)
  local slot = card.slotReal; if not slot then return end
  if menu then menu:Hide() end
  if not picker then
    picker = CreateFrame("Frame", "CompagnonForeverPicker", main); picker:SetFrameStrata("FULLSCREEN_DIALOG"); picker:SetWidth(380)
    picker:SetClampedToScreen(true); picker:EnableMouse(true); picker:EnableMouseWheel(true)
    fill(picker, "#0f2a31", "#08171c"); border(picker, C.bronze)
    picker.title = text(picker, 12, C.gold, TITLE7); picker.title:SetPoint("TOPLEFT", 10, -9)
    picker.sub = text(picker, 10, C.muted); picker.sub:SetPoint("TOPLEFT", 10, -26); picker.sub:SetWidth(330); picker.sub:SetJustifyH("LEFT")
    local close = CreateFrame("Button", nil, picker); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×")
    close:SetScript("OnClick", function() picker:Hide() end)
    picker.rows = {}
    for i = 1, PROWS do
      local r = CreateFrame("Button", nil, picker); r:SetSize(368, 32); r:SetPoint("TOPLEFT", 6, -44 - (i - 1) * 33)
      r.hl = r:CreateTexture(nil, "BACKGROUND"); r.hl:SetAllPoints(); r.hl:SetColorTexture(hex(C.tileH)); r.hl:SetAlpha(0)
      r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(26, 26); r.icon:SetPoint("LEFT", 4, 0); r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      r.name = text(r, 12, C.ink); r.name:SetPoint("TOPLEFT", 36, -3); r.name:SetWidth(250); r.name:SetWordWrap(false)
      r.src = text(r, 10, C.muted); r.src:SetPoint("TOPLEFT", 36, -18); r.src:SetWidth(250); r.src:SetWordWrap(false)
      r.d = text(r, 12, C.ink); r.d:SetPoint("RIGHT", -8, 0); r.d:SetJustifyH("RIGHT")
      r:SetScript("OnEnter", function(self)
        self.hl:SetAlpha(1)
        if self.id and self.reset ~= true then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end
      end)
      r:SetScript("OnLeave", function(self) self.hl:SetAlpha(self.cur == true and 0.6 or 0); GameTooltip_Hide() end)
      r:SetScript("OnClick", function(self)
        picker:Hide()
        if self.reset == true then CF.pick(picker.slot, CF.listSelection()[picker.slot])
        elseif self.id then CF.pick(picker.slot, self.id) end
      end)
      picker.rows[i] = r
    end
    picker.more = text(picker, 10, C.muted); picker.more:SetPoint("BOTTOMLEFT", 10, 8)
    picker:SetScript("OnMouseWheel", function(self, delta)
      self.off = math.max(0, math.min(#self.items - PROWS, self.off - delta * 3)); pickerFill()
    end)
  end
  if picker:IsShown() and picker.slot == slot then picker:Hide(); return end
  local spec, tier, fac = CF.spec(), CF.tier(), CF.faction()
  local O, o = CF.opt, D.opt[spec]
  local sel = {}; for k, v in pairs(CF.mySelection()) do sel[k] = v end
  local items, seen = {}, {}
  local pairSlot
  for _, s in ipairs(o and o.slots or {}) do if s[1] == slot then pairSlot = s[2] end end
  local worn = O.worn(spec)
  local cand = O.options(spec, slot, tier, fac)
  if worn[slot] then table.insert(cand, 1, worn[slot]) end
  if sel[slot] then table.insert(cand, 1, sel[slot]) end
  local th = O.talentHit(spec)
  local cur = O.score(spec, sel, th)
  local ref = math.abs(cur) > 1 and math.abs(cur) or 1
  local curId, offOpts = sel[slot], O.options(spec, "offhand", tier, fac)
  for _, id in ipairs(cand) do
    if not seen[id] and (not pairSlot or id ~= sel[pairSlot] or id == curId) then
      seen[id] = true
      local keep, keepOff = sel[slot], sel.offhand
      sel[slot] = id
      local v
      if slot == "weapon" and o.pool and #offOpts > 0 and not O.isTwo(id) and (not keepOff or O.isTwo(keep)) then
        v = -math.huge
        for _, oh in ipairs(offOpts) do sel.offhand = oh; v = math.max(v, (O.score(spec, sel, th))) end
      else v = O.score(spec, sel, th) end
      sel[slot] = keep; sel.offhand = keepOff
      items[#items + 1] = { id = id, d = (v - cur) / ref * 100, cur = id == curId, worn = id == worn[slot] }
    end
  end
  table.sort(items, function(a, b) if a.cur ~= b.cur then return a.cur end return a.d > b.d end)
  if CF.picks()[slot] then table.insert(items, 1, { reset = true, id = CF.listSelection()[slot] }) end
  picker.items, picker.off, picker.slot = items, 0, slot
  picker.title:SetText(up("Choisir : " .. (LABEL[slot] or slot)))
  picker.sub:SetText("Classées selon les poids des stats de " .. CF.specShort(spec) .. " et le cap de toucher. L'écart compare chaque pièce à celle de la liste.")
  local n = math.min(PROWS, #items)
  picker:SetHeight(44 + n * 33 + 24)
  picker:ClearAllPoints()
  if right then picker:SetPoint("TOPRIGHT", card, "TOPLEFT", -4, 0) else picker:SetPoint("TOPLEFT", card, "TOPRIGHT", 4, 0) end
  pickerFill(); picker:Show()
end

local function buildMine(p)
  -- ligne 1 : spés de la classe (segment comme le sélecteur de phase du site), phase à droite
  p.specLbl = text(p, 10, C.muted); p.specLbl:SetPoint("TOPLEFT", 14, -16); p.specLbl:SetText("SPÉ")
  p.specBtns = {}
  local specs = (D.classes[CF.classToken()] or {}).specs or {}
  for i, sp in ipairs(specs) do
    local b = skinButton(p, 118, 26, D.specs[sp].n, function() CF.setSpec(sp) end, 12, TITLE7)
    b:SetPoint("TOPLEFT", 46 + (i - 1) * 119, -8); b.spec = sp; p.specBtns[i] = b
  end
  p.phaseLbl = text(p, 10, C.muted); p.phaseLbl:SetPoint("TOPRIGHT", -232, -16); p.phaseLbl:SetText("PHASE DE BIS")
  p.pre = skinButton(p, 104, 26, "Pré-raid", function() CF.setTier("pre") end, 12, TITLE7); p.pre:SetPoint("TOPRIGHT", -119, -8)
  p.raid = skinButton(p, 104, 26, "Phase 1", function() CF.setTier("raid") end, 12, TITLE7); p.raid:SetPoint("TOPRIGHT", -14, -8)
  -- ligne 2 : liste (menu déroulant)
  p.listBtn = CreateFrame("Button", nil, p); p.listBtn:SetSize(380, 28); p.listBtn:SetPoint("TOPLEFT", 14, -44)
  fill(p.listBtn, C.plA, C.plB); p.listBtn.edge = border(p.listBtn, C.navedge)
  p.listBtn.k = text(p.listBtn, 10, C.muted); p.listBtn.k:SetPoint("LEFT", 10, 0); p.listBtn.k:SetText("LISTE")
  p.listBtn.v = text(p.listBtn, 12, C.ink); p.listBtn.v:SetPoint("LEFT", 54, 0); p.listBtn.v:SetWidth(300)
  p.listBtn.arrow = text(p.listBtn, 12, C.bronzeL); p.listBtn.arrow:SetPoint("RIGHT", -10, 0); p.listBtn.arrow:SetText(DOWN)
  p.listBtn:SetScript("OnEnter", function(self) self.edge:color(C.bronze) end)
  p.listBtn:SetScript("OnLeave", function(self) self.edge:color(C.navedge) end)
  p.listBtn:SetScript("OnClick", function(self) openListMenu(self) end)
  p.phaseSub = text(p, 11, C.muted); p.phaseSub:SetPoint("TOPRIGHT", -16, -53); p.phaseSub:SetJustifyH("RIGHT")
  p.statsBtn = skinButton(p, 150, 28, "Stats de la liste", function() CF.db.statsHidden = not CF.db.statsHidden; CF.refresh() end, 11, TITLE7)
  p.statsBtn:SetPoint("LEFT", p.listBtn, "RIGHT", 10, 0)
  -- la feuille : deux colonnes de pièces et une colonne centrale
  local doll = CreateFrame("Frame", nil, p); doll:SetPoint("TOPLEFT", 10, -80); doll:SetPoint("BOTTOMRIGHT", -10, 10)
  fill(doll, "#0f282f", "#09191e"); border(doll, C.bronze, 0.8)
  for i, id in ipairs(LEFT) do local s = slotCard(doll, false); s:SetPoint("TOPLEFT", 8, -18 - (i - 1) * 56); s.slotId = id; SLOTS[#SLOTS + 1] = s end
  for i, id in ipairs(RIGHT) do local s = slotCard(doll, true); s:SetPoint("TOPRIGHT", -8, -18 - (i - 1) * 56); s.slotId = id; SLOTS[#SLOTS + 1] = s end
  -- colonne centrale : progression et liens
  local mid = card(doll, "Progression"); mid:SetPoint("TOP", 0, -18); mid:SetSize(196, 150)
  p.count = text(mid, 26, C.ink, TITLE); p.count:SetPoint("TOPLEFT", 10, -26)
  p.countSub = text(mid, 11, C.muted); p.countSub:SetPoint("TOPLEFT", 10, -58)
  local bar = CreateFrame("Frame", nil, mid); bar:SetPoint("TOPLEFT", 10, -78); bar:SetSize(176, 10)
  fill(bar, "#061114"); border(bar, C.edge)
  p.barFill = bar:CreateTexture(nil, "ARTWORK"); p.barFill:SetPoint("TOPLEFT", 1, -1); p.barFill:SetHeight(8); gradient(p.barFill, C.tealL, C.teal)
  p.missing = text(mid, 11, C.ink); p.missing:SetPoint("TOPLEFT", 10, -98); p.missing:SetWidth(176); p.missing:SetWordWrap(true)
  local todo = card(doll, "À obtenir"); todo:SetPoint("TOP", mid, "BOTTOM", 0, -10); todo:SetSize(196, 204)
  p.todo = {}
  for i = 1, 9 do
    local fs = text(todo, 11, C.ink); fs:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 19); fs:SetWidth(176)
    p.todo[i] = fs
  end
  local legend = card(doll); legend:SetPoint("TOP", todo, "BOTTOM", 0, -10); legend:SetSize(196, 124)
  local lg = text(legend, 10, C.muted); lg:SetPoint("TOPLEFT", 10, -10); lg:SetWidth(176); lg:SetWordWrap(true); lg:SetSpacing(3)
  lg:SetText(CHECK .. " portée, dans vos sacs ou à la banque. |cff1eff00Vert|r : enchantement conseillé.\nClic : choisir une autre pièce.\nClic droit : marquer obtenue.\nMaj+clic : lier dans la discussion.\n|cff9db3aeDonnées du site du " .. D.version:gsub("^(%d+)-(%d+)-(%d+).*$", "%3/%2/%1") .. ".|r")
end

local function setQuality(s, q)
  local c = QUALITY[q] or "ffffff"
  s.qedge:color("#" .. c, 0.9)
end

local function refreshMine(p)
  local spec, tier, list = CF.spec(), CF.tier(), CF.list()
  for _, b in ipairs(p.specBtns) do b:Style(b.spec == spec and "ribbon" or "dark"); b:SetLabel((b.spec == spec and CHECK .. " " or "") .. D.specs[b.spec].n) end
  p.pre:Style(tier == "pre" and "ribbon" or "dark"); p.raid:Style(tier == "raid" and "ribbon" or "dark")
  p.statsBtn:Style(CF.db.statsHidden and "dark" or "ribbon")
  p.phaseSub:SetText(tier == "raid" and "Sommet d'Hyjal, Profondeurs des Saisons, Onyxia" or "Donjons, artisanat, quêtes, réputations")
  p.listBtn.v:SetText(CF.listName(list))
  local sel = CF.mySelection()
  local two = sel.weapon and CF.isTwoHand(sel.weapon)
  local last = sel.relic and "relic" or "ranged"
  for _, x in ipairs(D.opt[spec] and D.opt[spec].slots or {}) do if x[1] == "relic" or x[1] == "ranged" then last = x[1] end end
  local left = {}
  local picks = CF.picks()
  local info = list == "m" and select(2, CF.opt.forMe(spec, tier, CF.faction())) or {}
  local worn = list == "m" and CF.opt.worn(spec) or {}
  for _, s in ipairs(SLOTS) do
    local ok, err = pcall(function()
    local slot = s.slotId == "last" and last or s.slotId
    local id = sel[slot]
    s.itemId = id; s.slotReal = slot
    local tag = ""
    if picks[slot] then tag = GOLD .. "  ·  choix perso|r"
    elseif info[slot] then tag = GOLD .. "  ·  n°" .. info[slot].rank .. "  " .. pct(info[slot].gain) .. "|r"
    elseif list == "m" and id and worn[slot] == id then tag = GREEN .. "  ·  portée, à garder|r" end
    s.lbl:SetText(up(LABEL[slot] or slot) .. tag)
    if id then
      s.icon:SetTexture(CF.itemIcon(id)); s.icon:SetDesaturated(false); s.icon:SetAlpha(1)
      local q = CF.itemQuality(id); setQuality(s, q)
      s.name:SetText("|cff" .. (QUALITY[q] or "ffffff") .. CF.itemName(id) .. "|r")
      s.src:SetText(CF.itemSource(id))
      local e = CF.enchant(spec, slot, two)
      s.ench:SetText(e and ("Enchanté : " .. e[1]) or "")
      local st = CF.ownState(id)
      if st then s.done:Show() else s.done:Hide(); left[#left + 1] = id end
      s.name:SetAlpha(1)
    else
      s.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot"); s.icon:SetAlpha(0.5); s.qedge:color(C.edge)
      s.name:SetText(MUTED .. (slot == "offhand" and two and "Libre avec une arme à deux mains" or "Aucune pièce dans cette liste") .. "|r")
      s.src:SetText(""); s.ench:SetText(""); s.done:Hide()
    end
    end)
    if not ok and not CF.warned then CF.warned = true; print(GOLD .. "Compagnon Forever|r : erreur d'affichage (" .. tostring(err) .. "). Envoyez ce message pour correction.") end
  end
  -- liste « pour mon personnage » : les pièces qui rapportent le plus d'abord
  local gainOf = {}
  for slot, x in pairs(info) do if type(x) == "table" and x.rank and sel[slot] then gainOf[sel[slot]] = x end end
  if list == "m" then table.sort(left, function(a, b) return (gainOf[a] and gainOf[a].rank or 99) < (gainOf[b] and gainOf[b].rank or 99) end) end
  for i, fs in ipairs(p.todo) do
    local id = left[i]
    fs:SetWordWrap(false)
    if i == 9 and #left > 9 then fs:SetText(MUTED .. "et " .. (#left - 8) .. " autres...|r")
    elseif id then fs:SetText((gainOf[id] and (GOLD .. pct(gainOf[id].gain) .. "|r ") or "") .. "|cff" .. (QUALITY[CF.itemQuality(id)] or "ffffff") .. CF.itemName(id) .. "|r")
    elseif i == 1 then fs:SetText(GREEN .. "Rien : liste complète !|r") else fs:SetText("") end
  end
  local have, n = CF.myProgress()
  p.count:SetText(have .. " / " .. n)
  p.countSub:SetText("pièces obtenues")
  p.barFill:SetWidth(math.max(1, 174 * (n > 0 and have / n or 0)))
  local miss = n - have
  p.missing:SetText(miss == 0 and (GREEN .. "Liste complète, bravo !|r") or ("Encore " .. GOLD .. miss .. "|r pièce" .. (miss > 1 and "s" or "") .. " à obtenir pour " .. CF.specShort(spec) .. "."))
end

-- Onglet Talents : build conseillé pour la spé, comparé à vos talents
local function buildTal(p)
  p.title = text(p, 15, C.gold, TITLE7); p.title:SetPoint("TOPLEFT", 16, -14)
  p.sub = text(p, 11, C.muted); p.sub:SetPoint("TOPLEFT", 16, -34)
  p.desc = text(p, 11, C.ink); p.desc:SetPoint("TOPLEFT", 16, -52); p.desc:SetWidth(W - 40); p.desc:SetWordWrap(true)
  p.buildBtns = {}
  for i = 1, 3 do local b = skinButton(p, 150, 24, "", function() p.sel = i; CF.refresh() end, 11, TITLE7); b:SetPoint("TOPRIGHT", -14 - (3 - i) * 154, -10); p.buildBtns[i] = b end
  p.trees = {}
  for t = 1, 3 do
    local c = card(p); c:SetPoint("TOPLEFT", 10 + (t - 1) * 282, -84); c:SetSize(276, 446)
    c.name = text(c, 13, C.gold, TITLE7); c.name:SetPoint("TOPLEFT", 10, -9)
    c.pts = text(c, 11, C.muted); c.pts:SetPoint("TOPRIGHT", -10, -11); c.pts:SetJustifyH("RIGHT")
    c.rows = {}
    for i = 1, 24 do
      local r = CreateFrame("Frame", nil, c); r:SetSize(260, 17); r:SetPoint("TOPLEFT", 8, -30 - (i - 1) * 17)
      r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 2, 0); r.n:SetWidth(180)
      r.v = text(r, 11, C.ink); r.v:SetPoint("RIGHT", -2, 0); r.v:SetJustifyH("RIGHT")
      c.rows[i] = r
    end
    p.trees[t] = c
  end
  p.summary = text(p, 12, C.ink); p.summary:SetPoint("BOTTOMLEFT", 16, 18)
end
local function refreshTal(p)
  local spec = CF.spec(); local sd = D.specs[spec]; local builds = sd and sd.builds or {}
  local trees = (D.classes[CF.classToken()] or {}).trees or {}
  p.title:SetText("TALENTS CONSEILLÉS · " .. up(CF.specShort(spec)))
  if p.spec ~= spec then p.sel = 1; p.spec = spec end
  local b = builds[p.sel or 1] or builds[1]; p.cur = b
  for i, btn in ipairs(p.buildBtns) do
    if builds[i] and #builds > 1 then btn:SetLabel(builds[i].n); btn:Style(i == (p.sel or 1) and "ribbon" or "dark"); btn:Show() else btn:Hide() end
  end
  if not b then
    p.sub:SetText("Pas de build relevé pour cette spé."); p.desc:SetText("")
    for _, c in ipairs(p.trees) do c:Hide() end; p.summary:SetText(""); return
  end
  p.sub:SetText(b.n .. " · d'après les guides de classe de wowtbc.gg" .. (D.builds ~= "" and (", relevés le " .. D.builds:gsub("^(%d+)-(%d+)-(%d+)$", "%3/%2/%1")) or ""))
  p.desc:SetText(b.d or "")
  local mine, mpts, byName = CF.myTalents()
  local readable = false
  for t = 1, 3 do for _, rk in pairs(byName[t] or {}) do if rk > 0 then readable = true end end end
  local inBuild, diff = {}, 0
  for t = 1, 3 do
    local c = p.trees[t]; c:Show()
    c.name:SetText(up(trees[t] or ("Arbre " .. t)))
    c.pts:SetText("build " .. (b.pts[t] or 0) .. "  ·  vous " .. ((mpts and mpts[t]) or 0))
    local i = 0
    for _, x in ipairs(b.t) do
      if x[1] == t then
        i = i + 1; local r = c.rows[i]
        if r then
          local have = (mine[t] and mine[t][x[2]] and mine[t][x[2]][x[3]]) or (byName[t] and byName[t][x[6]]) or 0
          inBuild[t .. ":" .. x[2] .. ":" .. x[3]] = true
          r.n:SetText(x[6])
          if have >= x[4] then r.v:SetText(GREEN .. x[4] .. " sur " .. x[4] .. "|r " .. CHECK); r.n:SetTextColor(hex(C.ink))
          else r.v:SetText("|cffff8a57" .. have .. "|r" .. MUTED .. " sur " .. x[4] .. "  (max " .. x[5] .. ")|r"); r.n:SetTextColor(hex(C.ink)); diff = diff + (x[4] - have) end
          r:Show()
        end
      end
    end
    -- vos points hors du build
    for tier, cols in pairs(mine[t] or {}) do
      for col, rk in pairs(cols) do
        if rk > 0 and not inBuild[t .. ":" .. tier .. ":" .. col] then
          i = i + 1; local r = c.rows[i]
          if r then
            local name = "Talent"
            if GetTalentInfo then pcall(function() for k = 1, (GetNumTalents and GetNumTalents(t) or 0) do local n2, _, tr, cl = GetTalentInfo(t, k); if tr == tier and cl == col then name = n2 end end end) end
            r.n:SetText(MUTED .. name .. " (hors build)|r"); r.v:SetText(MUTED .. rk .. "|r"); r:Show()
          end
        end
      end
    end
    for k = i + 1, #c.rows do c.rows[k]:Hide() end
  end
  local tot = (mpts[1] or 0) + (mpts[2] or 0) + (mpts[3] or 0)
  if tot == 0 and ((UnitLevel and UnitLevel("player")) or 0) >= 10 then
    p.summary:SetText("|cffff8a57Vos talents n'ont pas pu être lus sur ce client.|r Tapez /cf talents : une fenêtre s'ouvre, copiez le texte (Ctrl+A, Ctrl+C) et envoyez-le pour correction.")
    return
  end
  if tot > 0 and not readable then
    p.summary:SetText("|cffff8a57Vos talents ne se lisent pas encore sur ce client.|r Tapez /cf talents et envoyez le résultat pour que je corrige.")
    return
  end
  p.summary:SetText(tot == 0 and (MUTED .. "Aucun point de talent dépensé pour l'instant.|r") or diff == 0 and (GREEN .. "Vous suivez ce build.|r " .. CHECK) or ("Il manque " .. GOLD .. diff .. "|r point" .. (diff > 1 and "s" or "") .. " pour suivre ce build."))
end

-- Onglet Guilde
local GROWS = {}
local function buildMembers(p)
  local head = CreateFrame("Frame", nil, p); head:SetPoint("TOPLEFT", 10, 0); head:SetPoint("TOPRIGHT", -38, 0); head:SetHeight(24)
  fill(head, C.plateA, C.plateB); border(head, C.bronzeL)
  for _, h in ipairs({ { "JOUEUR", 10 }, { "SPÉ 1", 206 }, { "SPÉ 2", 352 }, { "BIS", 498 }, { "PRÉSENCE", 558 }, { "PIÈCES", 628 }, { "VERSION", 684 }, { "VU", 748 } }) do
    local fs = text(head, 10, C.plateInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(h[1])
  end
  local sf = CreateFrame("ScrollFrame", nil, p, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 10, -26); sf:SetPoint("BOTTOMRIGHT", -30, 12); p.sf = sf
  local c = CreateFrame("Frame", nil, sf); c:SetSize(W - 50, 10); sf:SetScrollChild(c); p.content = c
  p.empty = text(p, 12, C.muted); p.empty:SetPoint("TOP", 0, -70); p.empty:SetJustifyH("CENTER")
  p.empty:SetText("Personne d'autre pour l'instant : les membres apparaissent quand ils se connectent avec l'addon.")
end
local function buildGuild(p)
  p.title = text(p, 17, C.gold, TITLE7); p.title:SetPoint("TOPLEFT", 12, -12); p.title:SetWidth(560)
  p.sub = text(p, 11, C.muted); p.sub:SetPoint("TOPLEFT", 12, -36); p.sub:SetWidth(W - 230)
  p.sub:SetText("Vos spés se choisissent sur votre ligne. Clic sur un joueur : ses Smart SR. Survol : ses pièces BiS manquantes.")
  p.only = skinButton(p, 180, 28, "Seulement mon groupe", function() p.onlyGroup = not p.onlyGroup; CF.refresh() end, 12); p.only:SetPoint("TOPRIGHT", -12, -14)
  p.members = CreateFrame("Frame", nil, p); p.members:SetPoint("TOPLEFT", 0, -58); p.members:SetPoint("BOTTOMRIGHT", 0, 0)
  buildMembers(p.members)
end
-- choix de ma spé 1 ou 2
local specMenu
local function openSpecMenu(anchor, n)
  if not specMenu then
    specMenu = CreateFrame("Frame", nil, anchor:GetParent()); specMenu:SetWidth(148); specMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    fill(specMenu, "#0f2a31", "#08171c"); border(specMenu, C.bronze); specMenu.b = {}; specMenu.st = {}
    specMenu:Hide()
  end
  if specMenu:IsShown() and specMenu.st.n == n then specMenu:Hide(); return end
  specMenu.st.n = n
  local ls = {}
  for _, sp in ipairs((D.classes[CF.classToken()] or {}).specs or {}) do if n == 1 or sp ~= CF.mainSpec() then ls[#ls + 1] = sp end end
  if n == 2 then ls[#ls + 1] = "" end
  local cur = n == 1 and CF.mainSpec() or CF.offSpec() or ""
  for i, sp in ipairs(ls) do
    local b = specMenu.b[i]
    if not b then b = skinButton(specMenu, 140, 24, "", function(self) specMenu:Hide(); CF.setGuildSpec(specMenu.st.n, self.sp ~= "" and self.sp or nil) end, 11); b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 26); specMenu.b[i] = b end
    b.sp = sp; b:SetLabel(sp == "" and "Aucune" or CF.specShort(sp)); b:Style(sp == cur and "ribbon" or "dark"); b:Show()
  end
  for i = #ls + 1, #specMenu.b do specMenu.b[i]:Hide() end
  specMenu:SetHeight(6 + #ls * 26); specMenu:ClearAllPoints(); specMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2); specMenu:Show()
end
local function ago(t) local d = time() - (t or 0); if d < 3600 then return math.max(1, math.floor(d / 60)) .. " min" elseif d < 86400 then return math.floor(d / 3600) .. " h" end return math.floor(d / 86400) .. " j" end
local function refreshMembers(p, m)
  local list = {}
  for who, e in pairs(CF.roster()) do if not p.onlyGroup or CF.inGroup(who) then list[#list + 1] = { who = who, e = e } end end
  local att, nights = {}, 0
  if CF.guild then local l; l, nights = CF.guild.attendance(8); for _, x in ipairs(l) do att[x.name] = x end end
  -- moi en premier, puis par ordre alphabétique
  table.sort(list, function(a, b) if (a.e.self and 1 or 0) ~= (b.e.self and 1 or 0) then return a.e.self and true or false end return a.who < b.who end)
  for i, x in ipairs(list) do
    local r = GROWS[i]
    if not r then
      r = CreateFrame("Frame", nil, m.content); r:SetSize(W - 52, 26); r:SetPoint("TOPLEFT", 0, -(i - 1) * 27); r:EnableMouse(true)
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(i % 2 == 0 and C.tile or "#0d262d"))
      r.name = text(r, 12, C.ink); r.name:SetPoint("LEFT", 10, 0); r.name:SetWidth(188)
      r.spec = text(r, 11, C.ink); r.spec:SetPoint("LEFT", 206, 0); r.spec:SetWidth(138)
      r.spec2 = text(r, 11, C.muted); r.spec2:SetPoint("LEFT", 352, 0); r.spec2:SetWidth(138)
      r.b1 = skinButton(r, 138, 20, "", function(self) openSpecMenu(self, 1) end, 11); r.b1:SetPoint("LEFT", 202, 0); r.b1.tip = "Votre spé principale : c'est elle que la guilde voit, avec sa progression BiS. Cliquez pour la changer."
      r.b2 = skinButton(r, 138, 20, "", function(self) openSpecMenu(self, 2) end, 11); r.b2:SetPoint("LEFT", 346, 0); r.b2.tip = "Votre seconde spé, si vous pouvez dépanner dans un autre rôle. Cliquez pour la choisir."
      r.count = text(r, 11, C.ink); r.count:SetPoint("LEFT", 498, 0); r.count:SetWidth(58)
      r.att = text(r, 11, C.ink); r.att:SetPoint("LEFT", 558, 0); r.att:SetWidth(64)
      r.items = text(r, 11, C.ink); r.items:SetPoint("LEFT", 628, 0); r.items:SetWidth(50)
      r.ver = text(r, 11, C.ink); r.ver:SetPoint("LEFT", 684, 0); r.ver:SetWidth(60)
      r.seen = text(r, 11, C.muted); r.seen:SetPoint("LEFT", 748, 0); r.seen:SetWidth(60)
      r:SetScript("OnEnter", function(self)
        self.bg:SetColorTexture(hex(C.tileH))
        local e = self.e; if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(CF.short(self.who) .. " · " .. CF.specShort(e.spec))
        GameTooltip:AddLine(MUTED .. "Pièces manquantes, liste " .. CF.listName(e.list) .. (e.tier == "raid" and " · phase 1" or " · pré-raid") .. "|r", 1, 1, 1)
        local any
        for _, slot in ipairs(CF.SLOT_ORDER) do local id = e.ids[slot]; if id and not e.own[slot] then any = true; GameTooltip:AddLine("|cff" .. (QUALITY[CF.itemQuality(id)] or "ffffff") .. CF.itemName(id) .. "|r  " .. MUTED .. CF.itemSource(id) .. "|r", 1, 1, 1) end end
        if not any then GameTooltip:AddLine(GREEN .. "Liste complète|r") end
        GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. "Clic : voir sa liste Smart SR|r", 1, 1, 1)
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function(self) self.bg:SetColorTexture(hex(self.i % 2 == 0 and C.tile or "#0d262d")); GameTooltip_Hide() end)
      r:SetScript("OnMouseUp", function(self) if self.who and CF.guildUI then CF.guildUI.openBoard({ player = self.who }) end end)
      GROWS[i] = r
    end
    r.i = i
    local have, n = 0, 0
    for slot in pairs(x.e.ids) do n = n + 1; if x.e.own[slot] then have = have + 1 end end
    r.who, r.e = x.who, x.e
    r.name:SetText(CF.classColor(x.e.spec) .. CF.short(x.who) .. "|r" .. (x.e.self and (MUTED .. "  (vous)|r") or ""))
    if x.e.self then
      r.b1:SetLabel(CF.specShort(CF.mainSpec()) .. DOWN); r.b2:SetLabel((CF.offSpec() and CF.specShort(CF.offSpec()) or "Choisir") .. DOWN)
      r.b1:Show(); r.b2:Show(); r.spec:SetText(""); r.spec2:SetText("")
    else
      r.b1:Hide(); r.b2:Hide(); r.spec:SetText(CF.specShort(x.e.spec)); r.spec2:SetText(x.e.s2 and CF.specShort(x.e.s2) or "-")
    end
    r.count:SetText((n > 0 and have == n and GREEN or "") .. have .. " / " .. n .. (n > 0 and have == n and "|r" or ""))
    -- version de l'addon : orange si elle est plus ancienne que la plus récente connue
    local v = x.e.self and CF.VERSION or (x.e.prep and x.e.prep.ver)
    r.ver:SetText(not v and (MUTED .. "?|r") or ((CF.newer(CF.update() or CF.VERSION, v) and "|cffff8a57" or GREEN) .. v .. "|r"))
    r.seen:SetText(x.e.self and "en ligne" or ago(x.e.t))
    local a = att[CF.short(x.who)]
    r.att:SetText(nights == 0 and (MUTED .. "-|r") or ((a and a.n or 0) .. " / " .. nights))
    r.items:SetText(a and (((a.items == 0 and a.n >= 3) and GOLD or "") .. a.items .. ((a.items == 0 and a.n >= 3) and "|r" or "")) or (MUTED .. "0|r"))
    r:Show()
  end
  for i = #list + 1, #GROWS do GROWS[i]:Hide() end
  m.content:SetHeight(math.max(10, #list * 27))
  local bar = m.sf and rawget(m.sf, "ScrollBar")
  if type(bar) == "table" and bar.SetShown then pcall(bar.SetShown, bar, #list * 27 > 480) end
  if #list <= 1 then m.empty:Show() else m.empty:Hide() end
end
local function refreshGuild(p)
  p.title:SetText(GetGuildInfo("player") or "Sans guilde")
  if IsInGroup() or p.onlyGroup then p.only:Show() else p.only:Hide() end
  p.only:Style(p.onlyGroup and "ribbon" or "dark")
  refreshMembers(p, p.members)
end

-- Onglet Stratégies : tuiles de boss qui renvoient vers le site
-------------------------------------------------------------------------------
-- Stratégie d'un boss : à gauche ce qui concerne le joueur (rôle, puis classe et spé), à droite le déroulé du combat et les techniques
-- (Strats.lua, fait par tools/addon_strat.py). Le site reste à un clic pour les vidéos et le détail.
-------------------------------------------------------------------------------
local stratF
local ROLE_FR = { tank = "Tank", heal = "Soins", dps = "DPS" }
-- zone de texte qui défile à la molette
local function scrollText(parent, w, h)
  local sf = CreateFrame("ScrollFrame", nil, parent); sf:SetSize(w, h); sf:EnableMouseWheel(true)
  local c = CreateFrame("Frame", nil, sf); c:SetSize(w, 10); sf:SetScrollChild(c)
  local fs = text(c, 12, C.ink); fs:SetPoint("TOPLEFT"); fs:SetWidth(w); fs:SetWordWrap(true); fs:SetSpacing(3)
  sf.more = text(parent, 10, C.muted); sf.more:SetPoint("TOPRIGHT", sf, "BOTTOMRIGHT", 0, -3)
  sf.st = { y = 0, max = 0 }
  local function show() sf:SetVerticalScroll(sf.st.y); sf.more:SetText(sf.st.max > 4 and (sf.st.y < sf.st.max - 4 and "suite : molette" or "fin") or "") end
  function sf:Fill(t)
    fs:SetText(t); local hh = (fs:GetStringHeight() or 0) + 4
    c:SetHeight(hh); self.st.y, self.st.max = 0, math.max(0, hh - h); show()
  end
  sf:SetScript("OnMouseWheel", function(self, d) self.st.y = math.max(0, math.min(self.st.max, self.st.y - d * 40)); show() end)
  return sf
end
-- « Phrase. Phrase. » -> une ligne par phrase, plus facile à lire en jeu
local function bullets(t)
  local out = {}
  t = (t or ""):gsub("([%.!%?]) (%u)", "%1\n%2"):gsub("([%.!%?]) (\195[\128-\159])", "%1\n%2")
  for l in string.gmatch(t, "[^\n]+") do out[#out + 1] = GOLD .. "-|r " .. l end
  return table.concat(out, "\n")
end
local function headline(t) return "|cffe8c26a" .. up(t) .. "|r" end
local function roleOf(spec) local r = D.specs[spec] and D.specs[spec].role; return r == "tank" and "tank" or r == "healer" and "heal" or "dps" end
local function bossList() local l = {}; for _, R in ipairs(D.strats) do for _, B in ipairs(R.b) do l[#l + 1] = { id = B[1], n = B[2], raid = R.n } end end return l end
function CF.openStrat(id)
  local data = CompagnonForeverStrats
  if not data or not data.b[id] then CF.showURL(CF.url("strat", id), "Stratégie") return end
  if not stratF then
    local f = window("CompagnonForeverStrat", 760, 560, "Stratégie"); stratF = f
    f:SetFrameStrata("DIALOG"); f:SetPoint("CENTER", 0, 10); f.st = {}
    f.raid = text(f, 11, C.muted); f.raid:SetPoint("TOPLEFT", 14, -44)
    f.sum = text(f, 12, C.ink); f.sum:SetPoint("TOPLEFT", 14, -62); f.sum:SetWidth(732); f.sum:SetWordWrap(true); f.sum:SetSpacing(2)
    f.left = card(f, "Pour vous"); f.left:SetPoint("TOPLEFT", 12, -108); f.left:SetSize(362, 400)
    f.right = card(f, "Le combat"); f.right:SetPoint("TOPLEFT", 382, -108); f.right:SetSize(366, 400)
    f.roleB = {}
    for i, r in ipairs({ "tank", "heal", "dps" }) do
      local b = skinButton(f.left, 58, 20, ROLE_FR[r], function() f.st.role = r; CF.fillStrat() end, 10); b:SetPoint("TOPRIGHT", -8 - (3 - i) * 60, -6); b.r = r; f.roleB[i] = b
    end
    f.mine = scrollText(f.left, 340, 340); f.mine:SetPoint("TOPLEFT", 12, -36)
    f.all = scrollText(f.right, 344, 340); f.all:SetPoint("TOPLEFT", 12, -36)
    f.prev = skinButton(f, 34, 28, "<", function() CF.stepStrat(-1) end, 14); f.prev:SetPoint("BOTTOMLEFT", 12, 12); f.prev.tip = "Boss précédent"
    f.next = skinButton(f, 34, 28, ">", function() CF.stepStrat(1) end, 14); f.next:SetPoint("LEFT", f.prev, "RIGHT", 4, 0); f.next.tip = "Boss suivant"
    f.src = text(f, 10, C.muted); f.src:SetPoint("LEFT", f.next, "RIGHT", 12, 0); f.src:SetWidth(400)
    f.site = skinButton(f, 230, 28, "Approfondir sur le site", function() CF.showURL(CF.url("strat", f.st.id), f.st.n) end, 12, TITLE7); f.site:SetPoint("BOTTOMRIGHT", -12, 12)
    f.site.tip = "Vidéos, détails et sources de ce boss : une fenêtre donne l'adresse à copier."
    tinsert(UISpecialFrames, "CompagnonForeverStrat")
  end
  stratF.st = { id = id, role = roleOf(CF.mainSpec()) }
  CF.fillStrat(); stratF:Show(); stratF:Raise()
end
function CF.stepStrat(d)
  local l, at = bossList(), 1
  for i, b in ipairs(l) do if b.id == stratF.st.id then at = i end end
  local b = l[(at - 1 + d) % #l + 1]
  stratF.st.id = b.id; CF.fillStrat()
end
function CF.fillStrat()
  local f, data = stratF, CompagnonForeverStrats
  local st = f.st; local b = data.b[st.id]; if not b then return end
  local info; for _, x in ipairs(bossList()) do if x.id == st.id then info = x end end
  st.n = info and info.n or st.id
  f.title:SetText(up(st.n)); f.raid:SetText(info and info.raid or ""); f.sum:SetText(b.s)
  local spec = CF.mainSpec(); local mine = roleOf(spec) == st.role
  for _, x in ipairs(f.roleB) do x:Style(x.r == st.role and "ribbon" or "dark") end
  local T = { headline(ROLE_FR[st.role]), bullets(b[st.role]) }
  if mine then
    local tips = {}
    for _, i in ipairs(b.sp[spec] or {}) do tips[#tips + 1] = GREEN .. "-|r " .. data.tips[i] end
    local cls = D.classes[CF.classToken()]
    T[#T + 1] = "\n" .. headline((cls and cls.n or "") .. " · " .. CF.specShort(spec))
    T[#T + 1] = #tips > 0 and table.concat(tips, "\n") or (MUTED .. "Rien de particulier pour votre classe : suivez les conseils de votre rôle.|r")
  end
  f.mine:Fill(table.concat(T, "\n"))
  local A = {}
  for _, p in ipairs(b.ph) do
    A[#A + 1] = headline(p[1])
    for _, l in ipairs(p[2]) do A[#A + 1] = GOLD .. "-|r " .. l end
    A[#A + 1] = ""
  end
  A[#A + 1] = headline("Techniques du boss")
  for _, x in ipairs(b.ab) do A[#A + 1] = "|cff5cc8d6" .. x[1] .. "|r : " .. x[2] end
  f.all:Fill(table.concat(A, "\n"))
  f.site:Style("plate")
  f.src:SetText((b.sure == "basse" and "Peu de sources. " or "") .. "Résumé du site, relevé le " .. data.read:gsub("^(%d+)-(%d+)-(%d+)$", "%3/%2/%1") .. ".")
end
local function buildStrat(p)
  local t = text(p, 15, C.gold, TITLE7); t:SetPoint("TOPLEFT", 16, -14); t:SetText("STRATÉGIES DE BOSS")
  local s = text(p, 11, C.muted); s:SetPoint("TOPLEFT", 16, -34); s:SetText("Cliquez sur un boss : l'essentiel pour votre classe et votre spé. Les vidéos et le détail sont sur le site.")
  local y = -60
  for _, R in ipairs(D.strats) do
    local c = card(p, R.n); c:SetPoint("TOPLEFT", 10, y); c:SetPoint("TOPRIGHT", -10, y)
    local all = skinButton(c, 120, 22, "Tout le raid", function() CF.showURL(CF.url("strat", R.id), R.n) end); all:SetPoint("TOPRIGHT", -8, -6); all:SetLabel("Voir sur le site")
    local col, row = 0, 0
    for _, B in ipairs(R.b) do
      local b = skinButton(c, 202, 26, B[2], function() CF.openStrat(B[1]) end, 11)
      b.label:SetWidth(190)
      b:SetPoint("TOPLEFT", 8 + col * 206, -32 - row * 30)
      col = col + 1; if col == 4 then col = 0; row = row + 1 end
    end
    if col == 0 then row = row - 1 end
    local hgt = 32 + (row + 1) * 30 + 6
    c:SetHeight(hgt); y = y - hgt - 10
  end
end

-------------------------------------------------------------------------------
-- Panneau « Stats de la liste », accolé à droite de la fenêtre : total des pièces et caps
-------------------------------------------------------------------------------
local stats
local function listStats()
  local t = setmetatable({}, { __index = function() return 0 end })
  for _, id in pairs(CF.mySelection()) do
    local it = D.items[id]; local st = it and it[6]
    if st then for k, v in pairs(st) do t[k] = t[k] + v end end
  end
  return t
end
local function buildStats()
  stats = CreateFrame("Frame", "CompagnonForeverStats", main)
  stats:SetSize(250, 520); stats:SetPoint("TOPLEFT", main, "TOPRIGHT", 6, -86)
  fill(stats, C.bgTop, C.bgBot); border(stats, C.bronze); border(stats, "#000000", 0.6, 1)
  stats.title = text(stats, 13, C.gold, TITLE7); stats.title:SetPoint("TOPLEFT", 12, -12); stats.title:SetText("STATS DE LA LISTE")
  stats.sub = text(stats, 10, C.muted); stats.sub:SetPoint("TOPLEFT", 12, -30)
  local close = CreateFrame("Button", nil, stats); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
  close.x = text(close, 16, C.muted); close.x:SetPoint("CENTER"); close.x:SetText("×")
  close:SetScript("OnClick", function() CF.db.statsHidden = true; stats:Hide(); if CF.refresh then CF.refresh() end end)
  -- caps
  stats.capCard = card(stats, "Caps"); stats.capCard:SetPoint("TOPLEFT", 8, -48); stats.capCard:SetPoint("TOPRIGHT", -8, -48); stats.capCard:SetHeight(118)
  stats.caps = {}
  for i = 1, 2 do
    local l = text(stats.capCard, 12, C.ink); l:SetPoint("TOPLEFT", 10, -26 - (i - 1) * 46); l:SetWidth(214)
    local d = text(stats.capCard, 10, C.muted); d:SetPoint("TOPLEFT", 10, -42 - (i - 1) * 46); d:SetWidth(214); d:SetWordWrap(true)
    stats.caps[i] = { l, d }
  end
  -- lignes de stats
  stats.lines = {}
  for i = 1, 10 do
    local r = CreateFrame("Frame", nil, stats); r:SetSize(230, 20); r:SetPoint("TOPLEFT", 10, -176 - (i - 1) * 22)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(hex(i % 2 == 0 and C.tile or "#0d262d"))
    r.k = text(r, 11, C.muted); r.k:SetPoint("LEFT", 6, 0)
    r.v = text(r, 12, C.ink); r.v:SetPoint("RIGHT", -6, 0); r.v:SetJustifyH("RIGHT")
    stats.lines[i] = r
  end
  stats.note = text(stats, 10, C.muted); stats.note:SetPoint("BOTTOMLEFT", 12, 10); stats.note:SetWidth(226); stats.note:SetWordWrap(true)
  -- réglage de la liste « pour mon personnage » : cap de toucher d'abord, ou poids des stats seuls
  stats.capBtn = skinButton(stats, 230, 24, "", function() CF.setCapFirst(not CF.capFirst()) end, 11, TITLE7)
  stats.capBtn:SetPoint("BOTTOMLEFT", 10, 58)
  stats.capInfo = text(stats, 10, C.muted); stats.capInfo:SetPoint("BOTTOMLEFT", stats.capBtn, "TOPLEFT", 2, 4); stats.capInfo:SetWidth(226); stats.capInfo:SetWordWrap(true)

end
local function capLine(slot, label, have, items, tal, cap, unit, extra)
  local l, d = slot[1], slot[2]
  local ok = have >= cap
  l:SetText(label .. " : " .. (ok and GREEN or "|cffff8a57") .. fmt(have) .. unit .. "|r" .. MUTED .. " / " .. fmt(cap) .. unit .. "|r  " .. (ok and CHECK or ""))
  d:SetText((ok and (GREEN .. "Cap atteint|r") or ("|cffff8a57Il manque " .. fmt(cap - have) .. unit .. "|r")) .. MUTED .. " · objets " .. fmt(items) .. unit .. (tal > 0 and (" + talents " .. fmt(tal) .. unit) or "") .. (extra or "") .. "|r")
end
local function refreshStats()
  if not stats then buildStats() end
  if CF.db.statsHidden or not main:IsShown() or main.page ~= 1 then stats:Hide(); return end
  stats:Show()
  local sp = D.specs[CF.spec()]; if not sp then return end
  local t, role = listStats(), sp.role
  local _, realTal = CF.opt.talentHit(CF.spec())
  if CF.list() == "m" and sp.cap and role ~= "healer" and role ~= "tank" then
    local _, info = CF.opt.forMe(CF.spec(), CF.tier(), CF.faction())
    stats.capBtn:SetLabel(CF.capFirst() and "Cap de toucher prioritaire : oui" or "Cap de toucher prioritaire : non")
    stats.capBtn:Style(CF.capFirst() and "ribbon" or "dark"); stats.capBtn:Show()
    local c = info.capCost
    stats.capInfo:SetText(not CF.capFirst() and "Toucher compté selon son poids seulement : il peut rester sous le cap."
      or (c and ("Pour atteindre le cap, la liste perd environ " .. fmt(c) .. " % de valeur selon les poids des stats.")
      or (c == false and "Le cap n'est pas atteignable avec les pièces de ce palier." or "Le calcul atteint déjà le cap sans rien sacrifier.")))
    stats.capInfo:Show()
  else stats.capBtn:Hide(); stats.capInfo:Hide() end
  stats.note:SetText("Pièces de la liste seules : sans enchantements, buffs ni bonus raciaux. " .. (realTal and "Toucher des talents lu sur votre personnage." or "Toucher des talents : celui du build conseillé (vos talents n'ont pas pu être lus)."))
  stats.sub:SetText(CF.specShort(CF.spec()) .. " · " .. CF.listName(CF.list()) .. (CF.tier() == "raid" and " · phase 1" or " · pré-raid"))
  -- caps
  local caps = 0
  if role ~= "healer" then
    caps = caps + 1
    local O, spec = CF.opt, CF.spec()
    local th = O.talentHit(spec)
    local _, tot = O.score(spec, CF.mySelection(), th)
    local _, totW = O.score(spec, O.worn(spec), th)
    local hit, worn = tot.hit or 0, (totW.hit or 0) + th
    capLine(stats.caps[caps], role == "caster" and "Toucher des sorts" or "Toucher", hit + th, hit, th, sp.cap, " %",
      " · porté maintenant : " .. (worn >= sp.cap and GREEN or "|cffff8a57") .. fmt(worn) .. " %|r" .. MUTED)
  end
  if role == "tank" then
    caps = caps + 1
    local def = 300 + t.def + (sp.tdef or 0)
    capLine(stats.caps[caps], "Défense", def, 300 + t.def, sp.tdef or 0, 440, "", " · plus de coup critique d'un boss à 440")
  end
  if caps == 0 then
    stats.caps[1][1]:SetText(GREEN .. "Pas de cap de toucher|r " .. CHECK); stats.caps[1][2]:SetText(MUTED .. "Un soin ne rate jamais : le toucher ne sert pas à un soigneur.|r"); caps = 1
  end
  for i = 1, 2 do local on = i <= caps; if on then stats.caps[i][1]:Show(); stats.caps[i][2]:Show() else stats.caps[i][1]:Hide(); stats.caps[i][2]:Hide() end end
  local capH = caps == 1 and 76 or 118
  stats.capCard:SetHeight(capH)
  -- lignes selon le rôle
  local L
  if role == "caster" then
    L = { { "Puissance des sorts", fmt(t.sp + t.sd + t.dmag) }, { "Dégâts de Feu / Nature / Arcanes", fmt(t.dfir) .. " / " .. fmt(t.dnat) .. " / " .. fmt(t.darc) },
      { "Critique des sorts", fmt(t.crit + t.scrit) .. " %" }, { "Intelligence", fmt(t.int) }, { "Esprit", fmt(t.spi) }, { "Mana toutes les 5 s", fmt(t.mp5) },
      { "Endurance", fmt(t.sta) }, { "Pénétration des sorts", fmt(t.spen) }, { "Hâte", fmt(t.haste) .. " %" } }
  elseif role == "healer" then
    L = { { "Soins", fmt(t.sp + t.heal) }, { "Intelligence", fmt(t.int) }, { "Esprit", fmt(t.spi) }, { "Mana toutes les 5 s", fmt(t.mp5) },
      { "Critique des sorts", fmt(t.crit + t.scrit) .. " %" }, { "Endurance", fmt(t.sta) }, { "Hâte", fmt(t.haste) .. " %" }, { "Armure", fmt(t.arm) } }
  elseif role == "tank" then
    L = { { "Endurance", fmt(t.sta) }, { "Armure", fmt(t.arm) }, { "Défense (objets)", "+" .. fmt(t.def) }, { "Esquive", fmt(t.dodge) .. " %" }, { "Parade", fmt(t.parry) .. " %" },
      { "Blocage", fmt(t.blkp) .. " %  ·  valeur " .. fmt(t.blk) }, { "Force", fmt(t.str) }, { "Agilité", fmt(t.agi) }, { "Expertise", fmt(t.exp) .. " %" }, { "Puissance des sorts", fmt(t.sp + t.sd) } }
  else
    L = { { "Force", fmt(t.str) }, { "Agilité", fmt(t.agi) }, { role == "ranged" and "Puissance d'attaque (distance)" or "Puissance d'attaque", fmt(t.ap + (role == "ranged" and t.rap or 0)) },
      { "Critique", fmt(t.crit + t.mcrit) .. " %" }, { "Expertise", fmt(t.exp) .. " %" }, { "Hâte", fmt(t.haste) .. " %" }, { "Endurance", fmt(t.sta) },
      { "Intelligence", fmt(t.int) }, { "Puissance des sorts", fmt(t.sp + t.sd) } }
  end
  local y = -48 - capH - 10
  for i, r in ipairs(stats.lines) do
    local x = L[i]
    if x then r.k:SetText(x[1]); r.v:SetText(x[2]); r:SetPoint("TOPLEFT", 10, y - (i - 1) * 22); r:Show() else r:Hide() end
  end
end

local function selectTab(i)
  for j, pg in ipairs(pages) do if j == i then pg:Show() else pg:Hide() end; tabs[j]:Style(j == i and "plate" or "dark") end
  if menu then menu:Hide() end
  if picker then picker:Hide() end
  main.page = i; CF.refresh()
end

local function build()
  main = window("CompagnonForeverFrame", W, H, "Compagnon Forever", "Guides, stratégies et classements :")
  -- lien principal vers le site, juste sous le titre ; il ouvre la page qui correspond à l'onglet affiché
  local link = CreateFrame("Button", nil, main.head); link:SetHeight(14); link:SetPoint("TOPLEFT", main.sub, "BOTTOMLEFT", 0, -5)
  link.t = text(link, 11, C.tealL); link.t:SetPoint("LEFT"); link.t:SetText("le site Compagnon Forever  »")
  link:SetWidth(170)
  link.u = link:CreateTexture(nil, "OVERLAY"); link.u:SetColorTexture(hex(C.tealL)); link.u:SetHeight(1); link.u:SetPoint("BOTTOMLEFT", link.t, "BOTTOMLEFT", 0, -1); link.u:SetPoint("BOTTOMRIGHT", link.t, "BOTTOMRIGHT", 0, -1); link.u:SetAlpha(0)
  link:SetScript("OnEnter", function(self) self.t:SetTextColor(hex(C.bronzeL)); self.u:SetColorTexture(hex(C.bronzeL)); self.u:SetAlpha(1) end)
  link:SetScript("OnLeave", function(self) self.t:SetTextColor(hex(C.tealL)); self.u:SetAlpha(0) end)
  link:SetScript("OnClick", function()
    local pg, sp = main.page, CF.spec()
    if pg == 2 then CF.showURL(CF.url("spec", sp) .. "-talents", "Talents conseillés : " .. CF.specShort(sp))
    elseif pg == 4 then CF.showURL(CF.url("strat"), "Stratégies de boss")
    elseif pg == 3 or pg == 5 or pg == 6 then CF.showURL(CF.url("site"), "Compagnon Forever")
    else CF.showURL(CF.url("spec", sp), "Liste BiS : " .. CF.specShort(sp)) end
  end)

  main.ver = text(main.head, 12, C.gold); main.ver:SetPoint("BOTTOMRIGHT", -42, 7); main.ver:SetWidth(90); main.ver:SetJustifyH("CENTER")
  -- nouvelle version vue dans la guilde : bouton doré à gauche du titre
  main.upd = skinButton(main.head, 124, 40, "", function() CF.showURL(CF.CURSE, "Nouvelle version sur CurseForge") end, 11, TITLE7); main.upd:SetPoint("LEFT", 192, 0)
  main.upd.tip = "Un membre de la guilde a une version plus récente. Mettez à jour avec l'application CurseForge, puis relancez le jeu. Cliquez pour l'adresse."
  main.upd:Hide()
  main:SetPoint("CENTER")
  -- petit écran ou interface agrandie : la fenêtre se réduit pour tenir en hauteur
  local room = UIParent:GetHeight() or 768
  if room > 100 and room < H + 24 then main:SetScale((room - 24) / H) end
  tinsert(UISpecialFrames, "CompagnonForeverFrame")
  -- { page, nom } dans l'ordre d'affichage
  for pos, t0 in ipairs({ { 1, "Ma liste BiS" }, { 2, "Talents" }, { 5, "Mes Smart SR" }, { 6, "Raids" }, { 3, "Guilde" }, { 4, "Stratégies" } }) do
    local i, name = t0[1], t0[2]
    local t = skinButton(main, 136, 30, up(name), function() selectTab(i) end, 12, TITLE7)
    t:SetPoint("TOPLEFT", 12 + (pos - 1) * 140, -82); tabs[i] = t; t.name = up(name)
    local pg = CreateFrame("Frame", nil, main); pg:SetPoint("TOPLEFT", 2, -116); pg:SetPoint("BOTTOMRIGHT", -2, 2); pages[i] = pg
  end
  buildMine(pages[1]); buildTal(pages[2]); buildGuild(pages[3]); buildStrat(pages[4])
  if CF.guildUI then CF.guildUI.buildMySmart(pages[5]); CF.guildUI.buildRaids(pages[6]) end
  main.opt = skinButton(main.head, 90, 26, "Options", function() if CF.guildUI then CF.guildUI.openOptions() end end, 11); main.opt:SetPoint("RIGHT", -42, 0)
  main.opt.tip = "Vos réglages, la limite de Smart SR et les grades qui gèrent la guilde."
  main.help = skinButton(main.head, 70, 26, "Aide", function() CF.help() end, 11); main.help:SetPoint("RIGHT", main.opt, "LEFT", -6, 0)
  main.help.tip = "Comment marche l'addon : chaque onglet, les Smart SR, le butin et toutes les commandes."
  main:Hide()
  main:SetScript("OnShow", function() CF.refresh() end)
  main:SetScript("OnHide", function() if menu then menu:Hide() end; if picker then picker:Hide() end; if stats then stats:Hide() end end)
  selectTab(1)
end

CF._selectTab = function(i) selectTab(i) end
-- ce qui attend une action se voit sur l'onglet : « RAIDS (2) » en orange, liste Smart SR vide
local function tabBadges()
  if not CF.guildUI or not tabs[6] then return end
  local ask, empty = CF.guildUI.badges()
  tabs[6]:SetLabel(tabs[6].name .. (ask > 0 and (main.page == 6 and " (" .. ask .. ")" or " |cffff8a57(" .. ask .. ")|r") or ""))
  tabs[5]:SetLabel(tabs[5].name .. (empty and (main.page == 5 and " !" or " |cffff8a57!|r") or ""))
end
function CF.refresh()
  if not main or not main:IsShown() then return end
  local upd = CF.update()
  main.ver:SetText((upd and "|cffff8a57" or GREEN) .. "v" .. CF.VERSION .. "|r")
  if upd then main.upd:SetLabel("Mise à jour\n" .. upd); main.upd:Style("plate"); main.upd:Show() else main.upd:Hide() end
  refreshStats()
  if main.page == 1 then refreshMine(pages[1]) elseif main.page == 2 then refreshTal(pages[2]) elseif main.page == 3 then refreshGuild(pages[3]) elseif main.page == 5 then CF.guildUI.refreshMySmart() elseif main.page == 6 then CF.guildUI.refresh("sr", pages[6]) end
  tabBadges()
end
function CF.onRoster() if main and main:IsShown() and (main.page == 3 or main.page == 6) then CF.refresh() end end
function CF.onGuildChanged()
  if main and main:IsShown() and (main.page == 3 or main.page == 6) then CF.refresh() elseif main and main:IsShown() then tabBadges() end
  if CF.lootShown and CF.lootShown() then CF.showLoot() end
  if CF.guildUI and CF.guildUI.changed then CF.guildUI.changed() end
end
function CF.showTab(i) if not main then build() end; if not main:IsShown() then main:Show() end; selectTab(i) end
function CF.toggle() if not main then build() end; if main:IsShown() then main:Hide() else main:Show()
    -- première ouverture après l'installation : l'aide s'ouvre une seule fois
    if not CF.db.helpSeen and CF.openHelp then CF.openHelp("debut") end end end
-- Aide.lua est un fichier ajouté en 0.24 : après une mise à jour, /reload ne le charge pas, il faut relancer le jeu
function CF.help(id)
  if CF.openHelp then CF.openHelp(id) else print(GOLD .. "Compagnon Forever|r : relancez le jeu une fois pour finir la mise à jour, l'aide sera alors disponible.") end
end
function CF.page() return main and main:IsShown() and main.page or nil end

function CF.onLogin()
  CF.buildMinimap()
  print(GOLD .. "Compagnon Forever|r chargé (données du " .. D.version .. "). Clic sur le bouton de la minicarte ou /cf pour ouvrir la fenêtre, /cf aide pour le mode d'emploi.")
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
  local icon = mini:CreateTexture(nil, "ARTWORK"); icon:SetTexture(LOGO); icon:SetSize(20, 20); icon:SetPoint("TOPLEFT", 6, -5)
  local ring = mini:CreateTexture(nil, "OVERLAY"); ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); ring:SetSize(53, 53); ring:SetPoint("TOPLEFT")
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

-- Outils de dessin partagés avec GuildUI.lua
CF._ui = { DOWN = DOWN, scrollText = scrollText, window = window, hex = hex, C = C, text = text, skinButton = skinButton, card = card, fill = fill, border = border, up = up, gradient = gradient,
  QUALITY = QUALITY, GOLD = GOLD, GREEN = GREEN, MUTED = MUTED, CHECK = CHECK, TITLE = TITLE, TITLE7 = TITLE7, W = W, fmt = fmt, pct = pct }
