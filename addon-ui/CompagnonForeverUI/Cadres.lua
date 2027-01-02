-- Cadres de groupe et de raid. Ce sont nos propres cadres, à la place de ceux du jeu.
-- Vie, effets et portée sont des valeurs secrètes en combat : on les donne au jeu, qui les dessine, sans jamais les lire ni les comparer.
-- Les icônes d'effets viennent du composant AuraContainer du jeu, seul à pouvoir les trier et les dater en combat.
local _, V = ...
local T = V.T
local C, M = V.C, V.MEDIA
local secret = issecretvalue or function() return false end
local GENRES = {
  groupe = { l = 96, h = 66, icone = 20, nb = 3, nom = 12, mana = 6, duree = 11, ecart = 6, image = "cell_groupe" },
  raid = { l = 76, h = 42, icone = 14, nb = 2, nom = 10, mana = 4, duree = 9, ecart = 4, image = "cell_raid" },
}
local COULEUR = { MANA = C.mana, RAGE = C.rage, ENERGY = C.energie, FOCUS = C.focus }
V.cadres = {}                                                  -- tous les cadres cliquables
local parUnite, visuels = {}, {}

local function police(fs, taille, style) fs:SetFont(V.POLICE, taille, style or "OUTLINE"); fs:SetShadowColor(0, 0, 0, 0.9); fs:SetShadowOffset(1, -1) end
local function contour(f, fichier, calque, rang, couleur, marge)
  local t = V.texture(f, fichier, calque, rang, couleur); t:SetTextureSliceMargins(marge or 9, marge or 9, marge or 9, marge or 9); return t
end

-- ---------------------------------------------------------------- le dessin d'un cadre (sert aussi aux exemples des réglages)
local function dessiner(f, genre)
  local G = GENRES[genre]; local v = { f = f, G = G }
  local d = CreateFrame("Frame", nil, f); d:SetAllPoints(f); v.d = d                     -- tout le dessin : pâlit d'un bloc, hors de portée
  local masque = d:CreateMaskTexture(); masque:SetTexture(M .. G.image, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); masque:SetPoint("TOPLEFT", 1, -1); masque:SetPoint("BOTTOMRIGHT", -1, 1)
  local fond = V.texture(d, G.image, "BACKGROUND", 0, C.creux, 0.92); fond:SetAllPoints(d)
  local function barre(parent, couleur)
    local b = CreateFrame("StatusBar", nil, parent); b:SetStatusBarTexture(M .. "barre"); b:SetMinMaxValues(0, 1); b:SetValue(1)
    if couleur then b:SetStatusBarColor(V.rgb(couleur)) end
    b:GetStatusBarTexture():AddMaskTexture(masque); return b
  end
  v.vie = barre(d); v.vie:SetPoint("TOPLEFT", 1, -1); v.vie:SetPoint("BOTTOMRIGHT", -1, G.mana + 2)
  v.mana = barre(d); v.mana:SetPoint("TOPLEFT", v.vie, "BOTTOMLEFT", 0, -1); v.mana:SetPoint("BOTTOMRIGHT", -1, 1)
  -- soins en approche puis boucliers, à la suite de la vie ; le masque coupe ce qui dépasse
  local function suite(apres, couleur, a)
    local b = barre(v.vie, couleur); b:SetPoint("TOPLEFT", apres:GetStatusBarTexture(), "TOPRIGHT"); b:SetPoint("BOTTOMLEFT", apres:GetStatusBarTexture(), "BOTTOMRIGHT"); b:SetWidth(G.l - 2); b:SetAlpha(a); b:SetValue(0); return b
  end
  v.soins = suite(v.vie, "#a9e6b9", 0.55); v.bouclier = suite(v.soins, "#cfe4f2", 0.5)
  local h = CreateFrame("Frame", nil, d); h:SetAllPoints(d); h:SetFrameLevel(d:GetFrameLevel() + 6); v.h = h
  v.nom = h:CreateFontString(nil, "ARTWORK"); police(v.nom, G.nom, "OUTLINE"); v.nom:SetPoint("LEFT", 4, G.mana / 2); v.nom:SetPoint("RIGHT", -4, G.mana / 2); v.nom:SetWordWrap(false); v.nom:SetJustifyH("CENTER")
  v.etat = h:CreateFontString(nil, "ARTWORK"); police(v.etat, G.nom - 2, "OUTLINE"); v.etat:SetPoint("TOP", v.nom, "BOTTOM", 0, -1); v.etat:SetTextColor(V.rgb(C.gris))
  v.bord = contour(h, "cell_bord", "BORDER", 0, C.or_); v.bord:SetAllPoints(d); v.bord:SetAlpha(0.7)
  v.aggro = contour(h, "cell_fort", "BORDER", 2, C.rouge); v.aggro:SetAllPoints(d); v.aggro:SetAlpha(0)
  v.survol = V.texture(h, G.image, "ARTWORK", -1, "#ffffff", 0); v.survol:SetAllPoints(d)
  v.cible = contour(h, "cell_fort", "OVERLAY", 3, "#ffffff", 10); v.cible:SetPoint("TOPLEFT", -2, 2); v.cible:SetPoint("BOTTOMRIGHT", 2, -2); v.cible:SetAlpha(0)
  v.manque = V.texture(h, "losange", "OVERLAY", 1); v.manque:SetSize(G.icone * 0.7, G.icone * 0.7); v.manque:SetPoint("TOPLEFT", 2, -2); v.manque:Hide()
  return v
end

-- une icône d'effet : image à coins ronds, contour, temps restant, nombre
local function icone(b, G, affaibli)
  b:SetSize(G.icone, G.icone); b:EnableMouse(false)                                      -- le clic doit atteindre le cadre
  local i = b:CreateTexture(nil, "ARTWORK"); i:SetAllPoints(b); i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local m = b:CreateMaskTexture(); m:SetTexture(M .. "masque_icone", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:SetAllPoints(b); i:AddMaskTexture(m)
  local c = b:CreateTexture(nil, "OVERLAY", nil, 1); c:SetTexture(M .. "bord_icone"); c:SetPoint("TOPLEFT", -1, 1); c:SetPoint("BOTTOMRIGHT", 1, -1); c:SetVertexColor(0.02, 0.05, 0.08, 1)
  local t = b:CreateFontString(nil, "OVERLAY"); police(t, G.duree); t:SetPoint("CENTER", 1, 0)
  local n = b:CreateFontString(nil, "OVERLAY"); police(n, G.duree - 1); n:SetPoint("BOTTOMRIGHT", 3, -3); n:SetTextColor(V.rgb(C.orClair))
  return i, t, n, c
end
local function effets(v, cadre, unite)
  local G = v.G
  local function bac(filtre, cle, coin, sens, x, y, limites, tri, affaibli)
    local a = CreateFrame("AuraContainer", nil, v.h, "CustomAuraContainerTemplate"); a:SetPoint(coin, v.d, coin, x, y); a:SetFrameLevel(v.h:GetFrameLevel() + 2)
    a:SetFlowLayoutAnchorPoint(coin); a:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection[sens], coin:find("^TOP") and AnchorUtil.FlowDirection.Down or AnchorUtil.FlowDirection.Up)
    a:AddAuraGroup(cle, filtre, { maxFrameCount = G.nb, candidateFilters = limites, sortMethod = tri, layout = { elementSpacing = 2, elementWidth = G.icone, elementHeight = G.icone },
      initializeFrame = function(b)
        local i, t, n, c = icone(b, G)
        b:SetIcon(i); b:SetDurationText(t); b:SetApplicationCount(n)
        -- la couleur du type (magie, maladie, malédiction, poison) est posée par le jeu
        if affaibli then b:AddDispelTypeTexture(c, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset, showWithoutDispelType = true }) end
      end })
    a:SetUnit(unite); return a
  end
  -- vos améliorations de moins de 2 minutes : soins dans la durée, boucliers, protections. Les buffs d'une heure encombreraient
  v.buffs = bac("HELPFUL|PLAYER", "miens", "TOPRIGHT", "Left", -3, -3, { maxDuration = 120 }, AuraContainerSortMethod.Expiration)
  v.debuffs = bac("HARMFUL", "subis", "BOTTOMLEFT", "Right", 3, G.mana + 4, nil, AuraContainerSortMethod.UnitFrameDebuff, true)
  -- ce que VOUS pouvez dissiper : tout le contour du cadre prend la couleur du type
  local a = CreateFrame("AuraContainer", nil, v.h, "CustomAuraContainerTemplate"); a:SetPoint("TOPLEFT", v.d); a:SetSize(1, 1); a:SetFrameLevel(v.h:GetFrameLevel() + 1)
  a:AddAuraSlot("dissipable", "HARMFUL|RAID", { initializeFrame = function(b)
    b:SetSize(G.l, G.h); b:SetPoint("TOPLEFT", v.d, "TOPLEFT"); b:EnableMouse(false)
    for _, x in ipairs({ { "cell_halo", 16 }, { "cell_fort", 9 } }) do
      local t = b:CreateTexture(nil, "BORDER"); t:SetTexture(M .. x[1]); t:SetTextureSliceMargins(x[2], x[2], x[2], x[2]); t:SetAllPoints(b)
      b:AddDispelTypeTexture(t, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset })
    end
  end })
  a:SetUnit(unite); v.dissipe = a
end

-- ---------------------------------------------------------------- mise à jour
local function majVie(v)
  local u = v.u; local m = UnitHealthMax(u)
  v.vie:SetMinMaxValues(0, m); v.vie:SetValue(UnitHealth(u))
  v.soins:SetMinMaxValues(0, m); v.bouclier:SetMinMaxValues(0, m)
  local s = UnitGetIncomingHeals(u); if not secret(s) then s = s or 0 end; v.soins:SetValue(s)
  local b = UnitGetTotalAbsorbs(u); if not secret(b) then b = b or 0 end; v.bouclier:SetValue(b)
end
local function majMana(v)
  local _, jeton = UnitPowerType(v.u)
  v.mana:SetStatusBarColor(V.rgb(COULEUR[V.clair(jeton) or ""] or C.mana)); v.mana:SetMinMaxValues(0, UnitPowerMax(v.u)); v.mana:SetValue(UnitPower(v.u))
end
local function couleurClasse(u) local _, c = UnitClass(u); c = V.clair(c); local x = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]; if x then return x.r, x.g, x.b end end
local function majNom(v)
  local u = v.u; v.nom:SetText((UnitName(u)))
  local absent = not UnitIsConnected(u); local mort = UnitIsDeadOrGhost(u)
  v.etat:SetText(absent and T("Hors ligne") or mort and (UnitHasIncomingResurrection and V.clair(UnitHasIncomingResurrection(u)) and T("Relevé…") or T("Mort")) or "")
  v.vie:SetAlpha((absent or mort) and 0.15 or 1); v.mana:SetAlpha((absent or mort) and 0.15 or 1)
  local r, g, b = couleurClasse(u)
  local parClasse = V.db.cadres.classe
  if parClasse and r then v.vie:SetStatusBarColor(r * 0.72, g * 0.72, b * 0.72) else v.vie:SetStatusBarColor(0.33, 0.60, 0.44) end
  if absent or mort then v.nom:SetTextColor(V.rgb(C.trait)) elseif r and not parClasse then v.nom:SetTextColor(0.35 + r * 0.65, 0.35 + g * 0.65, 0.35 + b * 0.65) else v.nom:SetTextColor(1, 1, 1) end
end
local function majPortee(v)
  if V.clair(UnitIsUnit(v.u, "player")) then v.d:SetAlpha(1); return end
  v.d:SetAlphaFromBoolean((UnitInRange(v.u)), 1, 0.42)
end
local function majAggro(v) local s = V.clair(UnitThreatSituation(v.u)); v.aggro:SetAlpha(s and s >= 2 and 1 or 0) end
local function majCible(v)
  local m = UnitExists("target") and UnitIsUnit(v.u, "target")
  if secret(m) then v.cible:SetAlphaFromBoolean(m, 1, 0) else v.cible:SetAlpha(m and 1 or 0) end
end
local function majTout(v)
  if not UnitExists(v.u) then return end
  for nom, f in pairs({ vie = majVie, mana = majMana, nom = majNom, portee = majPortee, aggro = majAggro, cible = majCible }) do V.essai("cadre " .. nom, f, v) end
end
local EV = {
  UNIT_HEALTH = majVie, UNIT_MAXHEALTH = majVie, UNIT_HEAL_PREDICTION = majVie, UNIT_ABSORB_AMOUNT_CHANGED = majVie,
  UNIT_POWER_UPDATE = majMana, UNIT_MAXPOWER = majMana, UNIT_DISPLAYPOWER = majMana,
  UNIT_NAME_UPDATE = majNom, UNIT_CONNECTION = majTout, UNIT_FLAGS = majNom, INCOMING_RESURRECT_CHANGED = majNom,
  UNIT_IN_RANGE_UPDATE = majPortee, UNIT_THREAT_SITUATION_UPDATE = majAggro,
}

-- ---------------------------------------------------------------- les cadres cliquables
-- Modèle SecureActionButton et non SecureUnitButton : ce dernier refuse « cibler » et « menu » sur un autre bouton que celui prévu par le jeu.
local function creer(genre, unite, parent)
  local G = GENRES[genre]
  local f = CreateFrame("Button", "CompagnonForeverUI_" .. unite, parent, "SecureActionButtonTemplate"); f:SetSize(G.l, G.h)
  f:SetAttribute("unit", unite); f:SetAttribute("useOnKeyDown", false); f:RegisterForClicks("AnyUp")
  local v = dessiner(f, genre); v.u = unite; visuels[#visuels + 1] = v; parUnite[unite] = v
  V.essai("effets " .. unite, effets, v, f, unite)
  V.poserClics(f); V.cadres[#V.cadres + 1] = f
  f:HookScript("OnEnter", function()
    v.survol:SetAlpha(0.10)
    if not InCombatLockdown() then GameTooltip_SetDefaultAnchor(GameTooltip, f); GameTooltip:SetUnit(unite); GameTooltip:Show() end
  end)
  f:HookScript("OnLeave", function() v.survol:SetAlpha(0); GameTooltip:Hide() end)
  f:HookScript("OnShow", function() majTout(v) end)
  local e = CreateFrame("Frame", nil, v.d)
  for ev in pairs(EV) do pcall(e.RegisterUnitEvent, e, ev, unite) end
  e:SetScript("OnEvent", function(_, ev) if f:IsVisible() then V.essai("cadre " .. ev, EV[ev], v) end end)
  RegisterUnitWatch(f)
  return v
end

-- ---------------------------------------------------------------- disposition (hors combat)
local ancre, entete, groupe, raid, apercu, aFaire
local solo = { "player", "party1", "party2", "party3", "party4" }
local function place(f, parent, col, lig, G) f:ClearAllPoints(); f:SetPoint("TOPLEFT", parent, "TOPLEFT", col * (G.l + G.ecart), -lig * (G.h + G.ecart)) end
local function disposer()
  if InCombatLockdown() then aFaire = true; return end
  aFaire = nil
  local D = V.db.cadres
  ancre:SetScale(D.taille)
  for i, u in ipairs(solo) do local v = parUnite[u]; if v then place(v.f, groupe, D.colonne and 0 or i - 1, D.colonne and i - 1 or 0, GENRES.groupe) end end
  for i, x in ipairs(apercu.L) do place(x.f, apercu, D.colonne and 0 or i - 1, D.colonne and i - 1 or 0, GENRES.groupe) end
  -- raid : une colonne par groupe, sans laisser de place aux groupes vides
  if IsInRaid() then
    local par = {}
    for i = 1, GetNumGroupMembers() do local g = select(3, GetRaidRosterInfo(i)) or 1; par[g] = par[g] or {}; table.insert(par[g], i) end
    local col = 0
    for g = 1, 8 do if par[g] then for k, i in ipairs(par[g]) do local v = parUnite["raid" .. i]; if v then place(v.f, raid, D.colonne and k - 1 or col, D.colonne and col or k - 1, GENRES.raid) end end; col = col + 1 end end
  end
end
-- quand montrer quoi : le jeu s'en charge, même en combat
local function affichage()
  if InCombatLockdown() then aFaire = true; return end
  local s, ouvert = V.db.cadres.seul, V.reglagesOuverts and V.reglagesOuverts()
  RegisterStateDriver(groupe, "visibility", "[group:raid] hide; [group:party] show; " .. (s and "show" or "hide"))
  RegisterStateDriver(raid, "visibility", "[group:raid] show; hide")
  RegisterStateDriver(entete, "visibility", (s or ouvert) and "show" or "[group] show; hide")
  apercu:SetShown(ouvert and not IsInGroup() and not s or false)
end
-- 40 cadres de raid d'un coup feraient un à-coup : 4 par image, et seulement la première fois
local function peuplerRaid()
  if not IsInRaid() or parUnite.raid40 then return end
  if InCombatLockdown() then aFaire = true; return end
  local n = 0
  for i = 1, 40 do if not parUnite["raid" .. i] then creer("raid", "raid" .. i, raid); n = n + 1; if n == 4 then break end end end
  disposer(); if not parUnite.raid40 then C_Timer.After(0, function() V.essai("raid", peuplerRaid) end) end
end
function V.majCadres()
  V.essai("disposition", disposer); V.essai("affichage", affichage)
  for _, v in ipairs(visuels) do if v.f:IsVisible() then majTout(v) end end
end
-- un losange doré sur ceux à qui il manque un buff
function V.marquer(manques) for _, v in ipairs(visuels) do v.manque:SetShown(manques[v.u] ~= nil) end end

-- position, en unités de l'écran : elle ne bouge pas quand on change la taille
local function ranger() local D, k = V.db.cadres, ancre:GetScale(); ancre:ClearAllPoints(); ancre:SetPoint("TOPLEFT", UIParent, "TOPLEFT", D.x / k, D.y / k) end
function V.tailleCadres(k) if InCombatLockdown() then return end; V.db.cadres.taille = math.max(0.6, math.min(1.6, k)); ancre:SetScale(V.db.cadres.taille); ranger(); V.majCadres() end
local function lacher()
  if not ancre.bouge then return end
  ancre.bouge = nil; ancre:StopMovingOrSizing()
  local k = ancre:GetScale(); V.db.cadres.x = ancre:GetLeft() * k; V.db.cadres.y = (ancre:GetTop() * k) - UIParent:GetHeight()
  if not InCombatLockdown() then ranger() end
end

-- exemples, montrés pendant les réglages quand on est seul
local EXEMPLES = { { "Tank", "WARRIOR", .92, .4, C.rage, 2 }, { "Mage", "MAGE", .58, .7, C.mana, 0, "#3c8cff" }, { T("Prêtre"), "PRIEST", .74, .88, C.mana, 1 }, { T("Voleur"), "ROGUE", .35, .6, C.energie, 0 }, { T("Chasseur"), "HUNTER", 1, .95, C.mana, 0 } }
local function exemples()
  apercu.L = {}
  for i, x in ipairs(EXEMPLES) do
    local f = CreateFrame("Frame", nil, apercu); f:SetSize(GENRES.groupe.l, GENRES.groupe.h); local v = dessiner(f, "groupe"); apercu.L[i] = v
    v.nom:SetText(x[1]); v.vie:SetValue(x[3]); v.mana:SetValue(x[4]); v.mana:SetStatusBarColor(V.rgb(x[5])); v.vie:SetStatusBarColor(0.33, 0.60, 0.44)
    for k = 1, x[6] do local b = CreateFrame("Frame", nil, v.h); local ic, t = icone(b, v.G); b:SetPoint("TOPRIGHT", -3 - (k - 1) * 22, -3); ic:SetTexture(k == 1 and 136081 or 135940); t:SetText(k == 1 and "9" or "24") end
    if x[7] then
      local b = CreateFrame("Frame", nil, v.h); local ic, t, _, c = icone(b, v.G); b:SetPoint("BOTTOMLEFT", 3, v.G.mana + 4); ic:SetTexture(136071); t:SetText("6"); c:SetVertexColor(V.rgb(x[7]))
      contour(v.h, "cell_halo", "BORDER", 1, x[7], 16):SetAllPoints(v.d); contour(v.h, "cell_fort", "BORDER", 3, x[7]):SetAllPoints(v.d)
    end
    if i == 3 then v.cible:SetAlpha(1) elseif i == 4 then v.aggro:SetAlpha(1) elseif i == 5 then v.d:SetAlpha(0.42) end
  end
end

V.module("groupe", "Cadres de groupe et de raid", function()
  local D = V.db.cadres or {}; V.db.cadres = D
  D.taille = D.taille or 1; D.x = D.x or 24; D.y = D.y or -300
  V.lireGrimoire()
  ancre = CreateFrame("Frame", "CompagnonForeverUICadres", UIParent); ancre:SetSize(300, 28); ancre:SetFrameStrata("LOW"); ancre:SetMovable(true); ancre:SetClampedToScreen(true); ancre:SetDontSavePosition(true); ancre:SetScale(D.taille); ranger()
  local function bloc(modele) local f = CreateFrame("Frame", nil, ancre, modele); f:SetPoint("TOPLEFT", ancre, "BOTTOMLEFT", 0, -6); f:SetSize(10, 10); return f end
  groupe, raid, apercu = bloc("SecureHandlerStateTemplate"), bloc("SecureHandlerStateTemplate"), bloc()
  entete = CreateFrame("Frame", nil, ancre, "SecureHandlerStateTemplate"); entete:SetAllPoints(ancre)
  exemples()
  for _, u in ipairs(solo) do creer("groupe", u, groupe) end

  -- en-tête : bouton de buffs, puis l'engrenage. On déplace le tout en le tirant
  local r, aBuffs = CreateFrame("Button", nil, entete), nil; r:SetSize(20, 20); r:SetPoint("LEFT", 0, 0)
  -- le bouton de buffs n'existe que si la classe en a ; il arrive avec le premier appris
  local function boutonBuffs()
    if aBuffs or InCombatLockdown() or not V.aDesBuffs() then return end
    aBuffs = V.boutonBuffs(entete); aBuffs:SetPoint("LEFT", 0, 0); r:ClearAllPoints(); r:SetPoint("LEFT", 182, 0)
  end
  boutonBuffs()
  local i = V.texture(r, "engrenage", "ARTWORK", 0, C.or_); i:SetAllPoints(r); i:SetAlpha(0.45)
  r:SetScript("OnEnter", function() i:SetAlpha(1); GameTooltip:SetOwner(r, "ANCHOR_TOPLEFT", 0, 6); GameTooltip:AddLine(T("Réglages des cadres"), V.rgb(C.orClair)); GameTooltip:AddLine(T("Cliquer pour ouvrir, tirer pour déplacer"), V.rgb(C.gris)); GameTooltip:Show() end)
  r:SetScript("OnLeave", function() i:SetAlpha(0.45); GameTooltip:Hide() end)
  r:SetScript("OnClick", function() V.ouvrirReglages() end)
  r:RegisterForDrag("LeftButton")
  r:SetScript("OnDragStart", function() if not InCombatLockdown() then ancre.bouge = true; ancre:StartMoving() end end)
  r:SetScript("OnDragStop", lacher)

  -- les cadres du jeu laissent la place : rangés sous un cadre caché, le jeu continue de les tenir à jour
  V.ranger(PartyFrame, CompactRaidFrameContainer)

  local e = CreateFrame("Frame")
  for _, x in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELLS_CHANGED", "PLAYER_ROLES_ASSIGNED" }) do e:RegisterEvent(x) end
  local lire
  e:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_TARGET_CHANGED" then for _, v in ipairs(visuels) do if v.f:IsVisible() then V.essai("cadre cible", majCible, v) end end
    elseif ev == "PLAYER_REGEN_DISABLED" then lacher(); if V.fermerReglages then V.fermerReglages(true) end
    elseif ev == "SPELLS_CHANGED" then
      if not lire then lire = true; C_Timer.After(0.5, function() lire = nil; V.essai("grimoire", V.lireGrimoire); V.appliquerClics(); V.essai("bouton de buffs", boutonBuffs); V.revoirBuffs(); if V.majReglages then V.majReglages() end end) end
    elseif ev == "PLAYER_REGEN_ENABLED" then
      if V.clicsEnAttente then V.appliquerClics() end
      if aFaire then V.majCadres() end; V.essai("raid", peuplerRaid)
    else
      -- le joueur derrière « party2 » a pu changer : on relit aussi ses effets
      for _, v in ipairs(visuels) do for _, a in ipairs({ v.buffs or false, v.debuffs or false, v.dissipe or false }) do if a and v.f:IsVisible() then V.essai("effets", a.UpdateAllAuras, a) end end end
      V.majCadres(); V.essai("raid", peuplerRaid)
    end
  end)
  V.majCadres(); V.essai("raid", peuplerRaid)
  if not D.dit then D.dit = true; V.dire(T("nouveaux cadres de groupe et de raid. /cfui cadres pour choisir vos clics et vos buffs.")) end
end)
