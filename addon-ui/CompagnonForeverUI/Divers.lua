-- Barres d'incantation, discussion, infobulles.
local _, V = ...
local C = V.C

local function incantation(b, mienne)
  if not b then return end
  V.cacher(b.Background, b.Border, b.TextBorder, b.DropShadow)
  local fond = CreateFrame("Frame", nil, b); fond:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1)); fond:SetPoint("TOPLEFT", -5, 5); fond:SetPoint("BOTTOMRIGHT", 5, -5)
  V.panneau(fond, { petit = true, coin = 7, trait = 9 }); V.fondBarre(fond, b, 0)
  -- les éclats du jeu (orange, aux formes de l'ancien cadre) laissent la place aux nôtres ; le rouge d'une interruption est gardé
  V.ranger(b.Flash, b.EnergyGlow, b.Flakes01, b.Flakes02, b.Flakes03, b.BaseGlow, b.WispGlow, b.Sparkles01, b.Sparkles02, b.Shine, b.StandardGlow, b.CraftGlow, b.ChannelShadow)
  local acc = { fond = fond, barre = b }; if mienne then V.accroches.incantations[#V.accroches.incantations + 1] = acc end
  -- pointe de lumière au bout de la barre
  local function pointe() local s = b.Spark; if s then s:SetTexture(V.MEDIA .. "eclat"); s:SetTexCoord(0, 1, 0, 1); s:SetBlendMode("ADD"); s:SetVertexColor(1, 0.93, 0.74); s:SetSize(mienne and 20 or 14, mienne and 30 or 22) end end
  V.suivre(b, "ShowSpark", pointe); pointe()
  -- pour la cible, le type du sort peut être secret en combat : une seule couleur, et le bouclier du jeu signale ce qui ne s'interrompt pas
  local function couleur(_, pleine)
    if pleine and mienne and acc.fini and V.clair(b.barType) ~= "interrupted" then acc.fini() end
    local t = mienne and V.clair(b.barType)
    V.remplir(b, t == "interrupted" and C.rouge or t == "channel" and C.repos or C.or_)
  end
  V.suivre(b, "UpdateBarFillTexture", couleur); couleur()
  V.ecrire(b.Text, mienne and 12 or 10, "", C.encre); if b.CastTimeText then V.ecrire(b.CastTimeText, 12, "", C.orClair) end
end
V.module("incantation", "Barres d'incantation", function()
  incantation(PlayerCastingBarFrame, true); incantation(TargetFrame and TargetFrame.spellbar); incantation(FocusFrame and FocusFrame.spellbar); incantation(PetCastingBarFrame)
end)

-- temps entre deux coups d'arme
V.module("attaque", "Compteur d'attaque", function()
  for n, coul in pairs({ SwingTimerMainHandFrame = C.or_, SwingTimerOffHandFrame = C.trait, SwingTimerRangedFrame = C.repos }) do
    local f = _G[n]; local b = f and f.StatusBar
    if b then
      V.cacher(f.Background, f.Border, b.TypeLabelShadow)
      local fond = V.nous(CreateFrame("Frame", nil, f)); fond:SetAllPoints(f); fond:SetFrameLevel(f:GetFrameLevel())
      V.panneau(fond, { petit = true, coin = 7, trait = 9 }); V.fondBarre(fond, b, 0); V.remplir(b, coul)
      if b.Pip then b.Pip:SetTexture(V.MEDIA .. "eclat"); b.Pip:SetTexCoord(0, 1, 0, 1); b.Pip:SetBlendMode("ADD"); b.Pip:SetSize(14, 24) end
      V.ecrire(b.TypeLabel, 11, "OUTLINE", C.encre); V.ecrire(b.TimeLabel, 11, "OUTLINE", C.orClair)
    end
  end
end)

-- améliorations et affaiblissements : icônes à coins ronds ; la couleur des affaiblissements reste celle du jeu
V.module("effetsactifs", "Améliorations et affaiblissements", function()
  local faits = setmetatable({}, { __mode = "k" })
  local function icone(a)
    if not a or faits[a] or type(a.Icon) ~= "table" or not a.Icon.AddMaskTexture or not a.CreateMaskTexture then return end
    faits[a] = true
    V.cadreIcone(a, a.Icon)
    if a.Duration and a.Duration.SetFont then V.ecrire(a.Duration, 11, "OUTLINE") end
    if a.Count and a.Count.SetFont then V.ecrire(a.Count, 12, "OUTLINE", "#ffffff") end
  end
  for _, n in ipairs({ "BuffFrame", "DebuffFrame" }) do
    local f = _G[n]
    if f and f.auraFrames then
      local function toutes() for _, a in ipairs(f.auraFrames) do V.essai("aura", icone, a) end; V.essai("aura", icone, f.ConsolidatedBuffs) end
      V.suivre(f, "UpdateAuraButtons", toutes); toutes()
    end
  end
end)

V.module("discussion", "Discussion", function()
  local f = ChatFrame1
  if f then
    local fond = V.derriere(f, 9, 8, 24, 10, { alpha = 0.62 })
    fond.P.teinte(nil, 0.7)
  end
  for i = 1, 10 do
    local t, e = _G["ChatFrame" .. i .. "Tab"], _G["ChatFrame" .. i .. "EditBox"]
    if t then
      V.cacher(t.Left, t.Middle, t.Right, t.ActiveLeft, t.ActiveMiddle, t.ActiveRight, t.HighlightLeft, t.HighlightMiddle, t.HighlightRight)
      if t.Text then local _, taille = t.Text:GetFont(); V.ecrire(t.Text, V.clair(taille) or 12) end
    end
    if e then
      local n = "ChatFrame" .. i .. "EditBox"
      V.cacher(_G[n .. "Left"], _G[n .. "Mid"], _G[n .. "Right"], e.focusLeft, e.focusMid, e.focusRight)
      V.panneau(e, { petit = true, coin = 8, trait = 10, rang = -6 })
    end
    -- bordures d'origine de la fenêtre
    for _, k in ipairs({ "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }) do
      local x = _G["ChatFrame" .. i .. k]; if x then V.ranger(x) end
    end
  end
  if ChatFrame1Background then V.ranger(ChatFrame1Background) end
end)

V.module("infobulles", "Infobulles", function()
  local faits = setmetatable({}, { __mode = "k" })
  local function habille(t)
    if not t or (t.IsForbidden and t:IsForbidden()) or not t.NineSlice then return end
    t.NineSlice:SetAlpha(0)
    if not faits[t] then faits[t] = V.panneau(t, { petit = true, coin = 9, alpha = 1, rang = -6 }) end
    -- infobulle incluse dans une autre : pas de second cadre
    local on = t.NineSlice:IsShown() and 1 or 0
    for _, k in ipairs({ "ombre", "fond", "filet" }) do for _, x in ipairs(faits[t][k] or {}) do x:SetShown(on == 1) end end
  end
  for _, n in ipairs({ "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip" }) do if _G[n] then V.essai(n, habille, _G[n]) end end
  V.suivre("SharedTooltip_SetBackdropStyle", habille)
end)
