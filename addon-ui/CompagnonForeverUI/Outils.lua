-- Compagnon Forever UI : outils de dessin.
-- Principe : les cadres du jeu restent en place et gardent leur fonctionnement (clics, combat, Mode édition). On cache leurs décors et on
-- pose les nôtres. Trois règles, pour ne jamais gêner les actions protégées en combat :
--   1. aucun champ n'est écrit sur un cadre du jeu (nos données sont dans des tables à part) ;
--   2. aucun cadre protégé n'est déplacé, montré ou caché ;
--   3. en combat, certaines valeurs sont secrètes : on n'en compare aucune sans passer par V.clair().
local _, V = ...
CompagnonForeverUI = V
V.modules, V.erreurs = {}, {}
V.aNous = setmetatable({}, { __mode = "k" })            -- nos propres textures et cadres, à ne pas habiller
-- les fenêtres qui s'ajustent à leur contenu ne doivent pas compter nos décors
local function nous(x) V.aNous[x] = true; x.ignoreInLayout = true; return x end
V.nous = nous
V.accroches = { experience = {}, incantations = {} }      -- cadres que les effets animent (Effets.lua)
function V.ouverture() end

local MEDIA = "Interface\\AddOns\\CompagnonForeverUI\\media\\"
V.MEDIA = MEDIA
V.POLICE = V.LATIN and MEDIA .. "Figtree-600.ttf" or STANDARD_TEXT_FONT
V.C = { haut = "#1e2f3b", bas = "#07131a", creux = "#050e14", or_ = "#d9bd84", orClair = "#ecdcb6", encre = "#eef1f0", gris = "#b4bfc2", trait = "#9ba8ab",
  vie = "#7cc394", mana = "#4f9fe6", rage = "#cf5a4a", energie = "#e6cd78", focus = "#e0955c", rouge = "#c4604f", repos = "#6fa9dc" }

local cache = {}
function V.rgb(h)
  local c = cache[h]
  if not c then c = { tonumber(h:sub(2, 3), 16) / 255, tonumber(h:sub(4, 5), 16) / 255, tonumber(h:sub(6, 7), 16) / 255 }; cache[h] = c end
  return c[1], c[2], c[3]
end
local rgb = V.rgb
local secret = issecretvalue or function() return false end
function V.clair(v) if not secret(v) then return v end end      -- nil si la valeur est secrète

-- chaque module tourne à part : une erreur dans l'un laisse les autres travailler (/cfui diag pour la liste)
local dites = {}
function V.essai(nom, f, ...)
  local ok, err = pcall(f, ...)
  if not ok then local t = nom .. " : " .. tostring(err); if not dites[t] and #V.erreurs < 60 then dites[t] = true; V.erreurs[#V.erreurs + 1] = t end end
  return ok
end
function V.actif(nom) return not (V.db and V.db.non and V.db.non[nom]) end
function V.module(nom, titre, f) V.modules[#V.modules + 1] = { nom = nom, titre = titre, f = f } end
-- suit une fonction du jeu (globale ou méthode), si elle existe
function V.suivre(objet, nom, f)
  if type(objet) == "string" then
    if type(_G[objet]) == "function" then hooksecurefunc(objet, function(...) V.essai(objet, nom, ...) end) end
  elseif objet and type(objet[nom]) == "function" then hooksecurefunc(objet, nom, function(...) V.essai(nom, f, ...) end) end
end

-- caché pour de bon, sans toucher à Show et Hide : le jeu continue de s'en servir
local placard = CreateFrame("Frame"); placard:Hide()
function V.cacher(...) for i = 1, select("#", ...) do local r = select(i, ...); if r and r.SetAlpha then r:SetAlpha(0) end end end
function V.ranger(...) for i = 1, select("#", ...) do local r = select(i, ...); if r and r.SetParent then r:SetParent(placard) end end end   -- pour les textures dont le jeu règle lui-même l'opacité

function V.texture(f, fichier, calque, rang, couleur, alpha)
  local t = nous(f:CreateTexture(nil, calque or "BACKGROUND", nil, rang or 0)); t:SetTexture(MEDIA .. fichier)
  if couleur then local r, g, b = rgb(couleur); t:SetVertexColor(r, g, b, alpha or 1) elseif alpha then t:SetAlpha(alpha) end
  return t
end
-- image à coins fixes, en 9 morceaux. q : part de l'image occupée par un coin ; px : taille d'un coin ; deb : débord
local function neuf(f, ancre, fichier, px, deb, calque, rang, q)
  local s, o = {}, deb or 0; q = q or 0.25
  local function t(a, b, c, d) local x = nous(f:CreateTexture(nil, calque, nil, rang)); x:SetTexture(MEDIA .. fichier); x:SetTexCoord(a, b, c, d); s[#s + 1] = x; return x end
  local x
  x = t(0, q, 0, q); x:SetSize(px, px); x:SetPoint("TOPLEFT", ancre, "TOPLEFT", -o, o)
  x = t(1 - q, 1, 0, q); x:SetSize(px, px); x:SetPoint("TOPRIGHT", ancre, "TOPRIGHT", o, o)
  x = t(0, q, 1 - q, 1); x:SetSize(px, px); x:SetPoint("BOTTOMLEFT", ancre, "BOTTOMLEFT", -o, -o)
  x = t(1 - q, 1, 1 - q, 1); x:SetSize(px, px); x:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", o, -o)
  x = t(q, 1 - q, 0, q); x:SetPoint("TOPLEFT", ancre, "TOPLEFT", px - o, o); x:SetPoint("BOTTOMRIGHT", ancre, "TOPRIGHT", o - px, o - px)
  x = t(q, 1 - q, 1 - q, 1); x:SetPoint("TOPLEFT", ancre, "BOTTOMLEFT", px - o, px - o); x:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", o - px, -o)
  x = t(0, q, q, 1 - q); x:SetPoint("TOPLEFT", ancre, "TOPLEFT", -o, o - px); x:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMLEFT", px - o, px - o)
  x = t(1 - q, 1, q, 1 - q); x:SetPoint("TOPLEFT", ancre, "TOPRIGHT", o - px, o - px); x:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", o, px - o)
  x = t(q, 1 - q, q, 1 - q); x:SetPoint("TOPLEFT", ancre, "TOPLEFT", px - o, o - px); x:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", o - px, px - o)
  return s
end
V.neuf = neuf
local function melange(a, b, k) local r1, g1, b1 = rgb(a); local r2, g2, b2 = rgb(b); return r1 + (r2 - r1) * k, g1 + (g2 - g1) * k, b1 + (b2 - b1) * k end
-- panneau : ombre, fond ardoise en fondu, filet doré qui s'efface vers le bas. o.ancre : région à entourer (sinon le cadre lui-même) ; o.trait : coin du filet, à réduire pour un cadre de moins de 32 de haut
function V.panneau(f, o)
  o = o or {}
  local ancre, rang, px = o.ancre or f, o.rang or -7, o.coin or 12
  local P = {}
  if o.ombre ~= false then P.ombre = neuf(f, ancre, "ombre", o.petit and 22 or 40, o.petit and 14 or 26, "BACKGROUND", rang - 1, 0.375); for _, x in ipairs(P.ombre) do x:SetVertexColor(0, 0, 0, o.petit and 0.7 or 0.85) end end
  P.fond = neuf(f, ancre, "rond", px, 0, "BACKGROUND", rang)
  local a = o.alpha or 0.94
  for i, k in ipairs({ { 0, .2 }, { 0, .2 }, { .8, 1 }, { .8, 1 }, { 0, .2 }, { .8, 1 }, { .2, .8 }, { .2, .8 }, { .2, .8 } }) do
    local x = P.fond[i]; local r1, g1, b1 = melange(V.C.haut, V.C.bas, k[1]); local r2, g2, b2 = melange(V.C.haut, V.C.bas, k[2])
    if x.SetGradient and CreateColor then x:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a), CreateColor(r1, g1, b1, a)) else x:SetVertexColor(r1, g1, b1, a) end
  end
  local h = o.filetSur or f
  P.filet = o.grand and neuf(h, ancre, "cadre", 32, 8, o.calque or "BORDER", o.rangFilet or 3) or neuf(h, ancre, "cadre_fin", o.trait or 16, 0, o.calque or "BORDER", o.rangFilet or 3)
  function P.teinte(h, al) local r, g, b = 1, 1, 1; if h then r, g, b = rgb(h) end; for _, x in ipairs(P.filet) do x:SetVertexColor(r, g, b, al or 1) end end
  return P
end
-- panneau derrière un cadre protégé ou mis en page par le jeu : un cadre à nous, accroché à lui, qui suit son affichage
function V.derriere(cible, g, h, d, b, o)
  local f = CreateFrame("Frame", nil, UIParent); f:SetFrameStrata("BACKGROUND")
  f:SetPoint("TOPLEFT", cible, "TOPLEFT", -g, h); f:SetPoint("BOTTOMRIGHT", cible, "BOTTOMRIGHT", d, -b)
  f.P = V.panneau(f, o)
  local function suit() f:SetShown(cible:IsVisible() and true or false) end
  cible:HookScript("OnShow", suit); cible:HookScript("OnHide", suit); suit()
  return f
end

-- Le jeu charge une police d'addon avec du retard : un texte écrit avant reste vide à l'écran. On redonne donc police et texte plusieurs
-- fois pendant les 30 premières secondes (V.relire), puis on n'y touche plus.
local ecrits = setmetatable({}, { __mode = "k" })
function V.relire()
  for fs, x in pairs(ecrits) do pcall(function()
    fs:SetFont(V.POLICE, x[1], x[2]); local t = V.clair(fs:GetText()); if t and t ~= "" then fs:SetText(""); fs:SetText(t) end
  end) end
end
function V.ecrire(fs, taille, style, couleur)
  if not fs or not fs.SetFont then return end
  ecrits[fs] = { taille, style or "" }; fs:SetFont(V.POLICE, taille, style or ""); if couleur then fs:SetTextColor(rgb(couleur)) end
  if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9); fs:SetShadowOffset(1, -1) end
end

-- barre : remplissage, couleur (facultative), creux sombre et coins ronds. masque : le masque du jeu, remodelé
local creux = setmetatable({}, { __mode = "k" })
function V.remplir(bar, couleur)
  if not bar or not bar.SetStatusBarTexture then return end
  bar:SetStatusBarTexture(MEDIA .. "barre")
  if couleur then bar:SetStatusBarColor(rgb(couleur)) end
end
function V.arrondir(masque, ancre)
  if not masque or not masque.SetTexture then return end
  masque:SetTexture(MEDIA .. "masque_barre", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  masque:ClearAllPoints(); masque:SetPoint("TOPLEFT", ancre, "TOPLEFT", 0, 0); masque:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", 0, 0)
end
function V.fondBarre(f, ancre, rang)
  if creux[ancre] then return end
  local t = f:CreateTexture(nil, "BACKGROUND", nil, rang or 0); t:SetTexture(MEDIA .. "masque_barre"); local r, g, b = rgb(V.C.creux); t:SetVertexColor(r, g, b, 0.95)
  t:SetPoint("TOPLEFT", ancre, "TOPLEFT", -1, 1); t:SetPoint("BOTTOMRIGHT", ancre, "BOTTOMRIGHT", 1, -1); creux[ancre] = t
end
