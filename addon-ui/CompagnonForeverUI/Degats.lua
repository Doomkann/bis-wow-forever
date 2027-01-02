-- Compteur de dégâts du jeu : même panneau, mêmes icônes, mêmes barres que le reste. Les montants peuvent être secrets en combat : on n'en lit aucun.
local _, V = ...
local C = V.C
local faits = setmetatable({}, { __mode = "k" })
local function une(f) if not f or faits[f] then return end; faits[f] = true; return true end

-- une ligne : icône aux coins ronds, barre de l'addon, la couleur reste celle choisie par le jeu (classe, allié, ennemi)
local function ligne(f)
  if not f or not f.StatusBar or not une(f) then return end
  local b = f.StatusBar
  V.ranger(b.Background, b.BackgroundEdge)                                     -- le jeu règle lui-même leur opacité et leur image
  local r, g, bl = b:GetStatusBarTexture():GetVertexColor()
  b:SetStatusBarTexture(V.MEDIA .. "barre"); b:GetStatusBarTexture():SetVertexColor(r, g, bl)
  V.fondBarre(b, b, -1)
  if f.Icon and f.Icon.Icon then V.cadreIcone(f.Icon, f.Icon.Icon) end
end
local function lignes(liste, secours)
  if secours then ligne(secours) end
  local c = liste and liste.ScrollTarget; if c then for _, f in ipairs({ c:GetChildren() }) do ligne(f) end end
end
local function ascenseur(s) if s and une(s) then s:HookScript("OnShow", function() V.essai("ascenseur", V.visite, s, true) end); V.visite(s, true) end end
local function dessin(b, fichier, sur, taille)
  local t = V.texture(b, fichier, "OVERLAY", 3, C.or_); t:SetSize(taille, taille); t:SetPoint("CENTER", sur, "CENTER")
  b:HookScript("OnEnter", function() t:SetVertexColor(1, 1, 1) end); b:HookScript("OnLeave", function() t:SetVertexColor(V.rgb(C.or_)) end)
  return t
end

local function fenetre(w)
  if not w or not w.Header or not une(w) then return end
  local boite, type_, session, regl, mini = w.MinimizeContainer, w.DamageMeterTypeDropdown, w.SessionDropdown, w.SettingsDropdown, w.MinimizeButton
  V.cacher(w.Header)
  local fond = V.nous(CreateFrame("Frame", nil, w)); fond:SetFrameLevel(w:GetFrameLevel()); V.panneau(fond, { petit = true, alpha = 0.88 })
  local trait = V.texture(fond, "filet_plein", "ARTWORK", 1, nil, 0.55); trait:SetHeight(1); trait:SetPoint("LEFT", w.Header, "BOTTOMLEFT", 10, 1); trait:SetPoint("RIGHT", w.Header, "BOTTOMRIGHT", -10, 1)
  -- opacité du fond : celle réglée dans le Mode édition
  local function opacite() V.cacher(boite.Background); fond:SetAlpha(V.clair(w:GetBackgroundAlpha()) or 1) end
  V.suivre(w, "UpdateBackground", opacite); opacite()

  -- réduire ou déplier : le panneau suit
  V.cacher(mini:GetNormalTexture(), mini:GetPushedTexture(), mini:GetHighlightTexture())
  local signe = dessin(mini, "moins", mini, 18)
  local function plie()
    local p = w:IsMinimized(); signe:SetTexture(V.MEDIA .. (p and "plus" or "moins")); trait:SetShown(not p)
    fond:ClearAllPoints(); fond:SetPoint("TOPLEFT", w, "TOPLEFT", -6, 1); fond:SetPoint("BOTTOMRIGHT", p and w.Header or w, "BOTTOMRIGHT", 4, p and 0 or -1)
  end
  V.suivre(w, "SetMinimized", plie); plie()
  if regl and regl.Icon then regl.Icon:SetDesaturated(true); regl.Icon:SetVertexColor(V.rgb(C.or_)) end

  -- choix de la mesure (dégâts, DPS, soins...) : d'origine seule la petite flèche se clique ; on étend la zone à tout le nom
  V.cacher(type_.Arrow); local fl = dessin(type_, "fleche_b", type_.Arrow, 20); fl:ClearAllPoints(); fl:SetPoint("RIGHT", type_.TypeName, "LEFT", 1, -1); V.ecrire(type_.TypeName, 13, "", C.orClair)
  local function zone()
    local l, m = V.clair(type_.TypeName:GetStringWidth()) or 0, V.clair(type_.TypeName:GetWidth()) or 0
    type_:SetHitRectInsets(0, -(math.min(l, m > 0 and m or l) + 4), 0, 0)
  end
  V.suivre(w, "SetDamageMeterType", zone); w:HookScript("OnSizeChanged", zone); zone(); C_Timer.After(1, zone)
  type_:HookScript("OnEnter", function() type_.TypeName:SetTextColor(1, 1, 1) end); type_:HookScript("OnLeave", function() type_.TypeName:SetTextColor(V.rgb(C.orClair)) end)

  -- choix du combat
  V.cacher(session.Background, session.Arrow); V.ecrire(session.SessionName, 12, "", C.orClair)
  for _, x in ipairs({ { "bouton", "BACKGROUND" }, { "bouton_survol", "HIGHLIGHT" } }) do local t = V.decoupe(session, x[1], x[2], 0, 8); t:SetPoint("TOPLEFT", -1, 1); t:SetPoint("BOTTOMRIGHT", 1, -1) end
  V.ecrire(w.SessionTimer, 12, "", C.gris); V.ecrire(boite.NotActive, 12, "", C.gris)

  lignes(boite.ScrollBox, boite.LocalPlayerEntry); V.suivre(w, "SetupEntry", function(_, f) ligne(f) end)
  ascenseur(boite.ScrollBar)

  -- détail par sort, à côté
  local d = boite.SourceWindow
  if d and une(d) then
    V.cacher(d.Background); V.suivre(d, "SetBackgroundAlpha", function() V.cacher(d.Background) end)
    local p = V.nous(CreateFrame("Frame", nil, d)); p:SetAllPoints(d); p:SetFrameLevel(d:GetFrameLevel()); V.panneau(p, { petit = true, alpha = 1 })
    lignes(d.ScrollBox); V.suivre(d, "SetupEntry", function(_, f) ligne(f) end)
    ascenseur(d.ScrollBar); if d.CloseButton then V.visite(d.CloseButton, true) end
    d:HookScript("OnShow", function() V.cacher(d.Background); lignes(d.ScrollBox) end)
  end
end

V.module("degats", "Compteur de dégâts", function()
  local pris = false
  local function toutes()
    if not DamageMeter then return end
    if not pris then pris = true; V.suivre(DamageMeter, "SetupSessionWindow", toutes) end
    for i = 1, 3 do local w = _G["DamageMeterSessionWindow" .. i]; if w then V.essai("compteur " .. i, fenetre, w) end end
  end
  toutes()
  if not pris then local e = CreateFrame("Frame"); e:RegisterEvent("ADDON_LOADED"); e:SetScript("OnEvent", function() toutes(); if pris then e:UnregisterAllEvents() end end) end
end)
