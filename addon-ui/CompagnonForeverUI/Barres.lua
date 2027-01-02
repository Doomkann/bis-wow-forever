-- Barres de sorts, micro-menu, sacs, barre d'expérience.
local _, V = ...
local T = V.T
local C, M = V.C, V.MEDIA

local faits = setmetatable({}, { __mode = "k" })
local function plein(t, fichier, hex, alpha, b, deb)
  if not t then return end
  t:SetTexture(M .. fichier); t:SetTexCoord(0, 1, 0, 1); t:ClearAllPoints(); t:SetPoint("TOPLEFT", b, "TOPLEFT", -(deb or 0), deb or 0); t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", deb or 0, -(deb or 0))
  if hex then local r, g, bl = V.rgb(hex); t:SetVertexColor(r, g, bl, alpha or 1) end
end
-- raccourcis : « Bouton 4 » et « Molette haut » ne tiennent pas dans une case et sortaient coupés. S4 = bouton 4 de la souris, MH et MB = molette
local function abrege(b)
  local a = b.bindingAction; local key = a and (GetBindingKey(a) or GetBindingKey("CLICK " .. (b:GetName() or "") .. ":LeftButton"))
  if type(key) ~= "string" then return end
  local n = key:match("BUTTON(%d+)$"); local t = n and (V.FR and "S" or "M") .. n or key:find("MOUSEWHEELUP$") and T("MH") or key:find("MOUSEWHEELDOWN$") and T("MB")
  if t and not key:find("^PAD") and not key:find("%-PAD") then b.HotKey:SetText((key:find("SHIFT%-") and "s-" or "") .. (key:find("CTRL%-") and "c-" or "") .. (key:find("ALT%-") and "a-" or "") .. t) end
end
local function bouton(b)
  if not b or faits[b] then return end
  faits[b] = true
  local ic = b.icon
  V.cacher(b.NormalTexture, b.SlotArt, b.SlotBackground)
  -- case : fond sombre, icône à coins ronds, filet
  local fond = V.texture(b, "masque_icone", "BACKGROUND", -2, "#0b171f", 0.85); fond:SetAllPoints(b)
  if b.IconMask then b.IconMask:SetTexture(M .. "masque_icone", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); b.IconMask:ClearAllPoints(); b.IconMask:SetAllPoints(b) end
  if ic then ic:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
  local filet = V.texture(b, "bord_icone", "OVERLAY", 1); filet:SetAllPoints(b)
  if filet.SetGradient and CreateColor then filet:SetGradient("VERTICAL", CreateColor(0.42, 0.37, 0.27, 1), CreateColor(0.85, 0.74, 0.52, 1)) end
  local function art()
    V.cacher(b.NormalTexture, b.SlotArt, b.SlotBackground)
    plein(b.PushedTexture, "bord_fort", C.orClair, 1, b, 1)
  end
  art(); V.suivre(b, "UpdateButtonArt", art)
  plein(b.HighlightTexture, "bord_fort", "#ffffff", 0.75, b, 1); plein(b.CheckedTexture, "bord_fort", C.or_, 0.95, b, 1)
  plein(b.SpellHighlightTexture, "bord_fort", C.orClair, nil, b, 2); plein(b.NewActionTexture, "bord_fort", C.orClair, 1, b, 1); plein(b.Border, "bord_fort", nil, nil, b, 1)
  plein(b.Flash, "masque_icone", C.rouge, 0.45, b)
  for _, c in ipairs({ b.cooldown or false, b.lossOfControlCooldown or false }) do if c and c.SetSwipeTexture then c:SetSwipeTexture(M .. "masque_icone"); c:SetSwipeColor(0, 0, 0, 0.68) end end
  V.ecrire(b.HotKey, 11, "OUTLINE"); V.ecrire(b.Count, 13, "OUTLINE", "#ffffff"); V.ecrire(b.Name, 9, "OUTLINE", C.gris)
  if b.UpdateHotkeys and b.HotKey then local function suit() V.essai("raccourci", abrege, b) end; V.suivre(b, "UpdateHotkeys", suit); suit() end
end

-- deux signes infini couchés aux bouts de la barre principale, à la place des griffons. La bordure de la barre s'y prolonge.
local LARGE, HAUT, COIN, LIGNE, BARRE, AXE, RACCORD = 192, 96, 40, 16.5, 63, 109, 30       -- toile, position du coin de la barre dedans, hauteur de barre prévue, milieu de la grande boucle, début du raccord
-- le trait doré, un point tous les 5 : x, y depuis le coin de la barre, épaisseur (sorti d'infini.py). Le reflet le suit (Effets.lua)
V.traitInfini = { pas = 5, -19.9, 0.5, 1.2, -14.9, 0.5, 1.3, -9.9, 0.7, 1.4, -4.9, 0.9, 1.7, 0.1, 1.3, 2.1, 5, 2.2, 2.7, 9.7, 3.7, 3.6, 14.4, 5.5, 4.5, 18.9, 7.6, 5.4, 23.3, 10.1, 6.1, 27.5, 12.8, 6.8, 31.6, 15.7, 7.4, 35.7, 18.6, 8, 39.8, 21.4, 8.4, 44, 24.1, 8.7, 48.2, 26.8, 8.8, 52.4, 29.5, 8.9, 56.6, 32.1, 9, 61, 34.5, 9, 65.4, 36.9, 9, 69.9, 39.1, 9, 74.5, 41.2, 9, 79.1, 43, 8.9, 83.9, 44.6, 8.7, 88.7, 45.9, 8.5, 93.6, 47, 8.2, 98.5, 47.7, 7.9, 103.5, 48, 7.4, 108.5, 47.8, 6.9, 113.5, 47.1, 6.3, 118.3, 45.9, 5.6, 123, 44.1, 4.9, 127.3, 41.5, 4.2, 131.1, 38.4, 3.6, 134.3, 34.5, 3, 136.1, 29.9, 2.6, 135.2, 25.1, 2.9, 132.2, 21.1, 3.7, 128.2, 18.2, 4.6, 123.6, 16.2, 5.5, 118.7, 15, 6.3, 113.8, 14.5, 6.9, 108.8, 14.7, 7.4, 103.8, 15.3, 7.8, 98.9, 16.3, 8.2, 94.2, 17.8, 8.4, 89.5, 19.7, 8.6, 84.9, 21.6, 8.7, 80.3, 23.7, 8.8, 75.9, 26, 8.8, 71.5, 28.3, 8.8, 67.1, 30.8, 8.8, 62.7, 33.2, 8.7, 58.3, 35.5, 8.7, 53.9, 37.9, 8.6, 49.5, 40.3, 8.5, 45, 42.4, 8.4, 40.3, 44.2, 8.2, 35.6, 45.6, 7.8, 30.7, 46.6, 7.4, 25.7, 46.8, 7, 20.7, 46.2, 6.4, 15.9, 44.7, 5.8, 12, 41.7, 5.1, 9.3, 37.5, 4.5, 9.4, 32.7, 3.9, 12.4, 28.7, 3.4, 16.9, 27, 2.7, 21.8, 28.2, 2, 25.3, 31.6, 0.8 }
local function infinis(fond, B)
  local g, d = V.texture(fond, "infini", "ARTWORK", 2), V.texture(fond, "infini", "ARTWORK", 2)
  g:SetTexCoord(1, 0, 0, 1)
  -- corps de la barre dans la même matière que les infinis : le fond s'efface juste où le leur commence, les filets courent d'un infini à l'autre
  local F, fg, fd = V.texture(fond, "barre_fond", "BACKGROUND", 0), V.texture(fond, "barre_bout", "BACKGROUND", 0), V.texture(fond, "barre_bout", "BACKGROUND", 0); fg:SetTexCoord(1, 0, 0, 1)
  local filets = {}
  for _, k in ipairs({ "h", "b" }) do for _, cote in ipairs({ "LEFT", "RIGHT" }) do
    local t = V.texture(fond, "lisere_" .. k, "BORDER", 4); filets[#filets + 1] = { t = t, cote = cote, y = k == "h" and 0.6 or 62.4 }
    local fin, milieu = CreateColor and CreateColor(1, 1, 1, 1), CreateColor and CreateColor(1, 1, 1, k == "h" and 0.75 or 0.40)        -- plus discret vers le milieu
    if fin then if cote == "LEFT" then t:SetGradient("HORIZONTAL", fin, milieu) else t:SetGradient("HORIZONTAL", milieu, fin) end end
  end end
  local corps = { F, fg, fd, filets[1].t, filets[2].t, filets[3].t, filets[4].t, g, d }
  for _, t in ipairs(corps) do if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0) end end      -- sinon chaque pièce s'arrondit de son côté et les raccords se décalent
  local N, coupe = B.ActionBarPageNumber, false
  local function place()
    local l, h = V.clair(fond:GetWidth()) or 0, V.clair(fond:GetHeight()) or 0
    local e = h / BARRE; local voir = h > 20 and l > h * 4; V.accroches.infini = voir and e or nil                -- barre sur une seule ligne, à l'horizontale
    for _, t in ipairs(corps) do t:SetShown(voir) end
    for _, L in ipairs({ fond.P.fond, fond.P.filet }) do for _, t in ipairs(L) do t:SetShown(not voir) end end                     -- le panneau ordinaire ne sert que si les infinis sont absents
    if not voir then return end
    F:ClearAllPoints(); F:SetPoint("TOPLEFT", fond, "TOPLEFT", RACCORD * e, 0); F:SetPoint("BOTTOMRIGHT", fond, "BOTTOMRIGHT", -RACCORD * e, 0)
    fg:ClearAllPoints(); fg:SetPoint("TOPRIGHT", F, "TOPLEFT"); fg:SetPoint("BOTTOMRIGHT", F, "BOTTOMLEFT"); fg:SetWidth(24 * e)
    fd:ClearAllPoints(); fd:SetPoint("TOPLEFT", F, "TOPRIGHT"); fd:SetPoint("BOTTOMLEFT", F, "BOTTOMRIGHT"); fd:SetWidth(24 * e)
    for _, x in ipairs(filets) do
      local s = x.cote == "LEFT" and 1 or -1
      x.t:ClearAllPoints(); x.t:SetHeight(12 * e); x.t:SetPoint(x.cote, fond, "TOP" .. x.cote, s * 8 * e, -x.y * e); x.t:SetPoint(x.cote == "LEFT" and "RIGHT" or "LEFT", fond, "TOP", 0, -x.y * e)
    end
    for _, t in ipairs({ g, d }) do t:SetSize(LARGE * e, HAUT * e); t:ClearAllPoints() end
    d:SetPoint("TOPLEFT", fond, "TOPRIGHT", -COIN * e, LIGNE * e); g:SetPoint("TOPRIGHT", fond, "TOPLEFT", COIN * e, LIGNE * e)
    -- numéro de page dans la grande boucle de gauche, entre ses deux flèches (jamais pendant un combat)
    if N and coupe ~= e and not (InCombatLockdown and InCombatLockdown()) then
      coupe = e
      local function pose(x, dx, dy) if x then x:ClearAllPoints(); x:SetPoint("CENTER", fond, "LEFT", -dx * e, dy * e) end end
      pose(N, AXE, 0); pose(N.UpButton, AXE - 12, 0); pose(N.DownButton, AXE + 12, 0); pose(N.Text, AXE, 0)
    end
  end
  fond:HookScript("OnSizeChanged", place); place(); for _, s in ipairs({ 0, 1, 5 }) do C_Timer.After(s, place) end
  for _, x in ipairs({ { "UpButton", "fleche_h" }, { "DownButton", "fleche_b" } }) do
    local b = N and N[x[1]]
    if b then
      for _, m in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do V.cacher(b[m] and b[m](b)) end
      local t = V.texture(b, x[2], "ARTWORK", 3, C.or_); t:SetSize(20, 20); t:SetPoint("CENTER")
      b:HookScript("OnEnter", function() t:SetVertexColor(1, 1, 1) end); b:HookScript("OnLeave", function() t:SetVertexColor(V.rgb(C.or_)) end)
    end
  end
end

V.module("barres", "Barres de sorts", function()
  for _, x in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button", "PetActionButton", "StanceButton", "PossessButton" }) do
    for i = 1, 12 do if _G[x .. i] then V.essai(x .. i, bouton, _G[x .. i]) end end
  end
  local B = MainActionBar
  if B then
    V.cacher(B.BorderArt, B.EndCaps)
    local function separateurs() for _, k in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do if B[k] then for d in B[k]:EnumerateActive() do d:SetAlpha(0) end end end end
    V.suivre(B, "UpdateDividers", separateurs); separateurs()
    local fond = V.derriere(B, 9, 9, 9, 9, { grand = false, alpha = 0.88 }); V.accroches.barre = fond
    local o = V.texture(fond, "ornement", "ARTWORK", 1); o:SetSize(152, 19); o:SetPoint("CENTER", fond, "TOP", 0, 0)      -- l'ornement du logo, au milieu du filet
    V.essai("infinis", infinis, fond, B)
    if B.ActionBarPageNumber then V.ecrire(B.ActionBarPageNumber.Text, 12, "", C.orClair) end
  end
end)

V.module("menu", "Micro-menu et sacs", function()
  if MicroMenu then
    V.cacher(MicroMenu.BorderArt, MicroMenu.BackgroundArt); V.derriere(MicroMenu, 9, 7, 9, 7, { petit = true, alpha = 0.88 })
    for _, b in ipairs({ MicroMenu:GetChildren() }) do
      if b.Background then V.cacher(b.Background, b.PushedBackground) end
      local n = b.GetNormalTexture and b:GetNormalTexture(); if n then n:SetDesaturation(0.75); n:SetVertexColor(V.rgb("#dfe4e3"))
        b:HookScript("OnEnter", function() n:SetVertexColor(V.rgb(C.orClair)) end); b:HookScript("OnLeave", function() n:SetVertexColor(V.rgb("#dfe4e3")) end) end
    end
  end
  if BagsBar then
    V.cacher(BagsBar.BorderArt); V.derriere(BagsBar, 8, 8, 8, 8, { petit = true, alpha = 0.88 })
    for _, k in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do if BagsBar[k] then for d in BagsBar[k]:EnumerateActive() do d:SetAlpha(0) end end end
  end
  for _, n in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }) do
    local b = _G[n]
    if b then
      local nt = b.GetNormalTexture and b:GetNormalTexture(); V.cacher(nt)
      if b.SquareMask then b.SquareMask:SetTexture(M .. "masque_icone", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); b.SquareMask:ClearAllPoints(); b.SquareMask:SetAllPoints(b) end
      local filet = V.texture(b, "bord_icone", "OVERLAY", 2, C.or_, 0.8); filet:SetAllPoints(b)
      if b.Count then V.ecrire(b.Count, 12, "OUTLINE", "#ffffff") end
    end
  end
end)

V.module("experience", "Expérience et réputation", function()
  for _, n in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do
    local K = _G[n]
    if K then
      V.cacher(K.BarFrameTexture)
      for _, bar in pairs(K.bars or {}) do
        local s = bar.StatusBar
        if s then
          V.cacher(s.Background); V.fondBarre(s, s, -3); if bar.UpdateStatusBarTextures then V.accroches.experience[#V.accroches.experience + 1] = s end
          -- repos en bleu, expérience en or ; la réputation garde les couleurs du jeu
          local function teinte(_, atlas)
            atlas = type(atlas) == "string" and V.clair(atlas) or ""
            if atlas:find("Reputation") or atlas:find("Faction") then return end
            V.remplir(s, atlas:find("Rested") and not atlas:find("Unrested") and C.repos or C.or_)
          end
          V.suivre(s, "SetBarTexture", teinte)
          if bar.UpdateStatusBarTextures then teinte(nil, V.clair(GetRestState and GetRestState()) == 1 and "Rested" or "") end
          if bar.OverlayFrame then V.ecrire(bar.OverlayFrame.Text, 10, "OUTLINE", "#ffffff") end
        end
      end
    end
  end
end)
