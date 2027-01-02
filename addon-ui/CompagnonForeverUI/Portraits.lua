-- Joueur, cible, focalisation, cible de la cible, familier, groupe.
local _, V = ...
local C = V.C
local COULEUR = { MANA = C.mana, RAGE = C.rage, ENERGY = C.energie, FOCUS = C.focus }

-- le jeu remet sa texture à chaque changement de ressource : on repasse derrière lui
local manas = setmetatable({}, { __mode = "k" })
local function mana(bar)
  if not bar then return end
  local jeton = V.clair(bar.powerToken)
  V.remplir(bar, COULEUR[jeton or ""] or C.mana)
end
local function suivreMana(bar) if bar then manas[bar] = true; mana(bar) end end
local function textes(bloc, taille, ...)
  for i = 1, select("#", ...) do V.ecrire(bloc and bloc[(select(i, ...))], taille, "OUTLINE", "#ffffff") end
end
local function anneau(f, portrait, taille, rang)
  local t = V.texture(f, "anneau_portrait", "ARTWORK", rang or 3); t:SetSize(taille, taille); t:SetPoint("CENTER", portrait, "CENTER", 0, 0); return t
end
-- pastille du niveau
local function niveau(rond, texte)
  if rond then rond:SetTexture(V.MEDIA .. "disque"); rond:SetTexCoord(0, 1, 0, 1); rond:SetVertexColor(V.rgb("#13222c")); rond:SetSize(25, 25) end
  V.ecrire(texte, 12, "", C.orClair)
end

V.combat = {}      -- filets qui rougissent en combat
function V.enCombat(oui) for _, p in ipairs(V.combat) do p.teinte(oui and "#ff7a66" or nil) end end      -- en fondu avec les effets (Effets.lua)

V.module("joueur", "Votre portrait", function()
  local P = PlayerFrame; local boite, main = P.PlayerFrameContainer, P.PlayerFrameContent.PlayerFrameContentMain
  local vie, zone = main.HealthBarsContainer, main.ManaBarArea
  V.cacher(boite.FrameTexture, boite.AlternatePowerFrameTexture)
  V.ranger(main.StatusTexture, boite.FrameFlash)
  local fond = CreateFrame("Frame", nil, boite); fond:SetFrameLevel(boite:GetFrameLevel()); fond:SetPoint("TOPLEFT", boite, "TOPLEFT", 50, -25); fond:SetPoint("BOTTOMRIGHT", boite, "TOPLEFT", 219, -77)
  local pan = V.panneau(boite, { ancre = fond, petit = true, rang = -7, calque = "BACKGROUND", rangFilet = -5 }); V.combat[#V.combat + 1] = pan; V.accroches.joueur, V.accroches.portrait = fond, boite.PlayerPortrait
  anneau(boite, boite.PlayerPortrait, 70)
  V.fondBarre(boite, vie, -4); V.fondBarre(boite, zone.ManaBar, -4)
  local function vies() V.remplir(vie.HealthBar, C.vie); V.arrondir(vie.HealthBarMask, vie) end
  local function manaJoueur() mana(zone.ManaBar); V.arrondir(zone.ManaBar.ManaBarMask, zone.ManaBar) end
  manas[zone.ManaBar] = true; vies(); manaJoueur()
  V.suivre("PlayerFrame_UpdateHealthBarVisuals", vies); V.suivre("PlayerFrame_UpdateManaBarVisuals", manaJoueur)
  V.ecrire(PlayerName, 12, "", C.orClair)
  textes(vie, 10, "HealthBarText", "LeftText", "RightText"); textes(zone.ManaBar, 9, "ManaBarText", "LeftText", "RightText")
  niveau(main.LevelBackgroundCircle, PlayerLevelText)
end)

local function cible(T)
  if not T then return end
  local boite, main = T.TargetFrameContainer, T.TargetFrameContent.TargetFrameContentMain
  local vie, bar = main.HealthBarsContainer, main.ManaBar
  V.cacher(boite.FrameTexture); V.ranger(boite.Flash)
  local fond = CreateFrame("Frame", nil, boite); fond:SetFrameLevel(boite:GetFrameLevel()); fond:SetPoint("TOPLEFT", boite, "TOPLEFT", 12, -25); fond:SetPoint("BOTTOMRIGHT", boite, "TOPLEFT", 180, -77)
  V.panneau(boite, { ancre = fond, petit = true, rang = -7, calque = "BACKGROUND", rangFilet = -5 })
  anneau(boite, boite.Portrait, 68, 1); if T == TargetFrame then V.accroches.cible = fond end
  V.fondBarre(boite, vie, -4); V.fondBarre(boite, bar, -4)
  -- la couleur de réaction (ennemi, neutre, ami) reste celle du jeu : seule la forme change
  local bande = main.ReputationColor
  local function forme() bande:SetTexture(V.MEDIA .. "bande"); bande:SetTexCoord(0, 1, 0, 1); bande:SetAlpha(0.55) end
  local function vies() V.remplir(vie.HealthBar, C.vie); V.arrondir(vie.HealthBarMask, vie); forme() end
  vies(); suivreMana(bar); V.arrondir(bar.ManaBarMask, bar)
  V.suivre(T, "UpdateHealthBarVisuals", vies); V.suivre(T, "CheckClassification", vies)
  V.ecrire(main.Name, 12, "", "#ffffff"); niveau(main.LevelBackgroundCircle, main.LevelText)
  textes(vie, 10, "HealthBarText", "LeftText", "RightText", "DeadText"); textes(bar, 9, "ManaBarText", "LeftText", "RightText")
end

-- petits portraits (120 x 49) : cible de la cible, familier, membres du groupe
local function petit(f, portrait, vie, masqueVie, bar, masqueMana, nom, decor, bas)
  if not f or not portrait then return end
  V.cacher(decor)
  local fond = CreateFrame("Frame", nil, f); fond:SetFrameLevel(f:GetFrameLevel()); fond:SetPoint("TOPLEFT", portrait, "TOP", -4, 3); fond:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 5, bas or 7)
  V.panneau(f, { ancre = fond, petit = true, coin = 9, rang = -7, calque = "BACKGROUND", rangFilet = -5 })
  anneau(f, portrait, 43, 3)
  if vie then V.fondBarre(f, vie, -4); V.remplir(vie, C.vie); V.arrondir(masqueVie, vie) end
  if bar then V.fondBarre(f, bar, -4); suivreMana(bar); V.arrondir(masqueMana, bar) end
  V.ecrire(nom, 10, "", C.orClair)
end

V.module("cible", "Cible et focalisation", function()
  for _, T in ipairs({ TargetFrame or false, FocusFrame or false }) do
    if T then
      cible(T); local t = T.totFrame
      if t then petit(t, t.Portrait, t.HealthBar, t.HealthBar and t.HealthBar.HealthBarMask, t.ManaBar, t.ManaBar and t.ManaBar.ManaBarMask, t.Name, t.FrameTexture) end
    end
  end
end)
V.module("familier", "Familier", function()
  petit(PetFrame, PetPortrait, PetFrameHealthBar, PetFrameHealthBarMask, PetFrameManaBar, PetFrameManaBarMask, PetName, PetFrameTexture)
  for _, x in ipairs({ PetFrameHealthBarText or false, PetFrameHealthBarTextLeft or false, PetFrameHealthBarTextRight or false }) do if x then V.ecrire(x, 9, "OUTLINE", "#ffffff") end end
end)

local faits = setmetatable({}, { __mode = "k" })
local function membres()
  local pool = PartyFrame and PartyFrame.PartyMemberFramePool; if not pool then return end
  for f in pool:EnumerateActive() do
    local h, m = f.HealthBarContainer, f.ManaBar
    local function habit() V.cacher(f.Texture, f.VehicleTexture); V.remplir(h.HealthBar, C.vie); V.arrondir(h.HealthBarMask, h); mana(m); V.arrondir(m.ManaBarMask, m) end
    if not faits[f] then
      faits[f] = true
      petit(f, f.Portrait, nil, nil, nil, nil, f.Name, f.Texture, 10); V.fondBarre(f, h, -4); V.fondBarre(f, m, -4); manas[m] = true
      textes(h, 9, "CenterText", "LeftText", "RightText"); V.suivre(f, "UpdateArt", habit); habit()
    end
  end
end
-- cadres du jeu gardés (/cfui groupe) : on habille au moins ses portraits de groupe
function V.portraitsGroupe() V.essai("portraits de groupe", membres); V.auGroupe = membres end

V.suivre("UnitFrameManaBar_UpdateType", function(bar) if bar and manas[bar] then mana(bar) end end)
