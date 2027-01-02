-- Habillage commun à toutes les fenêtres. On parcourt une fenêtre, cadre par cadre ; chaque image du jeu est reconnue par son nom
-- (Regles.lua) et reçoit partout le même traitement. Une même croix, un même bouton, un même onglet, où que l'on soit.
local _, V = ...
local C, M, rgb, nous = V.C, V.MEDIA, V.rgb, V.nous
local faible = function() return setmetatable({}, { __mode = "k" }) end
local lower, find, gsub, floor, min, max = string.lower, string.find, string.gsub, math.floor, math.min, math.max

-- ---------------------------------------------------------------- reconnaître une image
local memo, parNumero = {}, {}
local function classe(nom)
  local c = memo[nom]
  if c == nil then
    c = false
    for _, r in ipairs(V.REGLES) do
      for i = 2, #r do if find(nom, r[i]) then c = r[1]; break end end
      if c then break end
    end
    memo[nom] = c
  end
  return c
end
V.classe = classe
local function propre(s) s = gsub(lower(s), "/", "\\"); s = gsub(s, "^interface\\", ""); s = gsub(s, "%.blp$", ""); return (gsub(s, "%.tga$", "")) end
function V.numeros()
  if not GetFileIDFromPath then return end
  for l in V.FICHIERS:gmatch("[^\n]+") do local ok, id = pcall(GetFileIDFromPath, "Interface\\" .. l); if ok and id then parNumero[id] = l end end
end
local brut = {}
-- nom de l'image du jeu portée par une texture ; rien si c'est une des nôtres
local function nomDe(t)
  local a = V.clair(t:GetAtlas()); if a and a ~= "" then local n = brut[a]; if not n then n = lower(a); brut[a] = n end; return n end
  local f = V.clair(t:GetTexture()); if f == nil then return end
  if type(f) == "number" or tonumber(f) then return parNumero[tonumber(f)] end
  local n = brut[f]
  if n == nil then n = propre(f); if find(n, "compagnonforever", 1, true) then n = false end; brut[f] = n end
  return n or nil
end
V.nomDe = nomDe

-- ---------------------------------------------------------------- redessiner une image sur place
local SUR = {   -- fichier, marge de découpe (nil : image étirée), couleur, opacité
  CREUX = { "creux", 10 }, CARTE = { "carte", 10 }, TITRE = { "filet_bas" }, RAYURE = { "rayure", 10 }, SURVOL = { "survol", 10 }, CHOIX = { "choix", 10 }, BOUTONPLACE = { "bouton", 10 }, CHAMPPLACE = { "champ", 10 }, CONTOUR = { "contour", 10 }, ANNEAU = { "contour_actif", 10 },
  POUCE = { "pouce", 5, nil, 3 }, RAIL = { "rail", 5, nil, 3 }, COCHE = { "coche", nil, C.or_ }, RADIO = { "radio", nil, C.or_ }, RADIO_PLEIN = { "radio_plein", nil, C.orClair }, LUEUR = { "lueur" }, FILET = { "filet" }, BARRE = { "barre" }, BORD = { "bord_icone" },
}
local ICONES = { CROIX = "croix", AGRANDIR = "agrandir", REDUIRE = "reduire", FLECHE_G = "fleche_g", FLECHE_D = "fleche_d", FLECHE_H = "fleche_h", FLECHE_B = "fleche_b", PLUS = "plus", MOINS = "moins" }
local etat, suivies, nomVu, caches, enPose = faible(), faible(), faible(), faible(), false        -- image -> classe appliquée, image observée, dernier nom vu, image cachée par nous
local function cache(t) caches[t] = true; V.cacher(t) end
local traite
-- le jeu change l'image (survol, appui, ouvert ou fermé) : on la retraite aussitôt
local function surveille(t, cadre)
  if suivies[t] then return end
  suivies[t] = true
  local function encore() if not enPose then V.essai("image", traite, t, cadre, true); nomVu[t] = nomDe(t) or false end end
  hooksecurefunc(t, "SetTexture", encore); hooksecurefunc(t, "SetAtlas", encore)
end
local function pose(t, cl)
  local s = SUR[cl]; local fichier, marge = s[1], s[2]
  local l, h = V.clair(t:GetWidth()) or 0, V.clair(t:GetHeight()) or 0
  if cl == "FILET" then
    local e = min(l, h); local v = h > l and "_v" or ""
    fichier = (e > 0 and e < 7 and "filet_plein" or e > 24 and "filet_large" or "filet") .. v
    t:SetAlpha(e > 110 and 0 or 1)                             -- un « séparateur » de cette taille est une illustration
  end
  enPose = true
  t:SetTexture(M .. fichier); t:SetTexCoord(0, 1, 0, 1)
  if t.SetHorizTile then t:SetHorizTile(false); t:SetVertTile(false) end
  if marge and t.SetTextureSliceMargins then
    if l > 0 and h > 0 then marge = min(marge, max(3, floor(min(l, h) / 2))) end
    local cote = s[4] or marge; t:SetTextureSliceMargins(cote, marge, cote, marge)
  elseif t.ClearTextureSlice then t:ClearTextureSlice() end
  if t.SetDesaturated then t:SetDesaturated(false) end
  if cl ~= "BORD" and cl ~= "BARRE" then
    t:SetBlendMode("BLEND")
    if s[3] then t:SetVertexColor(rgb(s[3])) else t:SetVertexColor(1, 1, 1) end
  end
  enPose = false; nomVu[t] = false
end

-- ---------------------------------------------------------------- dessiner autour d'un cadre (une seule fois par cadre)
local poses = faible()                                       -- cadre -> { bouton =, champ =, icone =... }
local function de(f) local p = poses[f]; if not p then p = {}; poses[f] = p end; return p end
local function decoupe(f, fichier, calque, rang, marge, cote)
  local t = nous(f:CreateTexture(nil, calque, nil, rang)); t:SetTexture(M .. fichier); marge = marge or 10
  local h = V.clair(f:GetHeight()) or 0; if h > 0 then marge = min(marge, max(3, floor(h / 2))) end
  if t.SetTextureSliceMargins then t:SetTextureSliceMargins(cote or marge, marge, cote or marge, marge) end
  return t
end
V.decoupe = decoupe
local function autour(t, f, g, h, d, b) t:SetPoint("TOPLEFT", f, "TOPLEFT", g or 0, h or 0); t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", d or 0, b or 0) end
local function cliquable(f) return f.IsEnabled and f.GetFontString end
local function sansSurvol(f) if f.GetHighlightTexture then V.cacher(f:GetHighlightTexture()) end end

local function bouton(f)
  local p = de(f); if p.bouton then return end
  local t = decoupe(f, "bouton", "BACKGROUND", -1); autour(t, f, 1, -1, -1, 1); p.bouton = t
  local s = decoupe(f, "bouton_survol", "HIGHLIGHT", 0); autour(s, f, 1, -1, -1, 1)
  if cliquable(f) then
    local function suit() t:SetTexture(M .. (f:IsEnabled() and "bouton" or "bouton_mort")) end
    f:HookScript("OnEnable", suit); f:HookScript("OnDisable", suit); suit()
    sansSurvol(f)
  end
end
local function champ(f)
  local p = de(f); if p.champ then return end
  local t = decoupe(f, "champ", "BACKGROUND", -1); p.champ = t
  local h = V.clair(f:GetHeight()) or 0
  if f:GetObjectType() == "EditBox" and h < 45 then t:SetPoint("LEFT", f, "LEFT", -6, 0); t:SetPoint("RIGHT", f, "RIGHT", 2, 0); t:SetHeight(h > 24 and 24 or 22) else autour(t, f, 0, 0, 0, 0) end
end
local rangees = faible()                                     -- cadre parent -> ses onglets
local function onglet(f)
  local p = de(f); if p.onglet then return end
  local t = decoupe(f, "onglet", "BACKGROUND", -1); autour(t, f, 1, -1, -1, 3); p.onglet = t
  local s = decoupe(f, "survol", "HIGHLIGHT", 0); autour(s, f, 1, -1, -1, 3); p.survol = s
  local pere = f:GetParent(); if pere then rangees[pere] = rangees[pere] or {}; table.insert(rangees[pere], f) end
  local a = f.LeftActive or f.LeftDisabled
  if a then
    local function suit() t:SetTexture(M .. (a:IsShown() and "onglet_actif" or "onglet")) end
    for _, m in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(a, m, suit) end
    suit()
  end
end
-- certaines fenêtres font se recouvrir leurs onglets : on resserre les fonds pour garder 4 px entre voisins, à parts égales
local function aere(pere)
  local L = {}
  for _, f in ipairs(rangees[pere]) do local g, d, h = V.clair(f:GetLeft()), V.clair(f:GetRight()), V.clair(f:GetTop()); if f:IsShown() and g and d and h then L[#L + 1] = { f = f, g = g, d = d, h = h, mg = 1, md = 1 } end end
  table.sort(L, function(a, b) return a.g < b.g end)
  for i = 1, #L - 1 do
    local a, b = L[i], L[i + 1]
    if math.abs(a.h - b.h) < 6 and a.d - b.g < 30 then local m = max(1, (a.d - b.g + 4) / 2); a.md, b.mg = m, m end
  end
  for _, x in ipairs(L) do
    local p = de(x.f)
    if p.mg ~= x.mg or p.md ~= x.md then
      p.mg, p.md = x.mg, x.md
      for _, t in ipairs({ p.onglet, p.survol }) do t:ClearAllPoints(); autour(t, x.f, x.mg, -1, -x.md, 3) end
    end
  end
end
local function pouce(f) local p = de(f); if p.pouce then return end; p.pouce = decoupe(f, "pouce", "ARTWORK", 1, 5, 3); p.pouce:SetPoint("TOP"); p.pouce:SetPoint("BOTTOM"); p.pouce:SetWidth(8) end
local function rail(f) local p = de(f); if p.rail then return end; p.rail = decoupe(f, "rail", "BACKGROUND", 0, 5, 3); p.rail:SetPoint("TOP"); p.rail:SetPoint("BOTTOM"); p.rail:SetWidth(8) end
local function coche(f, t)
  local p = de(f); if p.case then return end
  local x = nous(f:CreateTexture(nil, "BACKGROUND", nil, 1)); x:SetTexture(M .. "case"); p.case = x; x:SetPoint("CENTER", t, "CENTER", 0, 0)
  local l = V.clair(t:GetWidth()) or 0; if l <= 0 then l = V.clair(f:GetWidth()) or 24 end; x:SetSize(max(14, l * 0.68), max(14, l * 0.68))
end
-- icône dessinée, centrée sur l'image du jeu, plus claire au survol
local function icone(f, t, cl)
  local p = de(f:GetObjectType() == "Frame" and t or f); local x = p.icone
  if not x then
    x = nous(f:CreateTexture(nil, "ARTWORK", nil, 3)); p.icone = x
    local l, h = V.clair(t:GetWidth()) or 0, V.clair(t:GetHeight()) or 0
    if l <= 0 or h <= 0 then l, h = V.clair(f:GetWidth()) or 24, V.clair(f:GetHeight()) or 24 end
    local c = max(20, min(32, min(l, h) * 1.2)); x:SetSize(c, c); x:SetPoint("CENTER", t, "CENTER", 0, 0)
    local function teinte(h, a) x:SetVertexColor(rgb(h)); x:SetAlpha(a or 1) end
    local function repos() if cliquable(f) and not f:IsEnabled() then teinte(C.trait, 0.45) else teinte(C.or_) end end
    if f:GetObjectType() ~= "Frame" then
      pcall(function() f:HookScript("OnEnter", function() if not cliquable(f) or f:IsEnabled() then teinte("#ffffff") end end); f:HookScript("OnLeave", repos) end)
      if cliquable(f) then f:HookScript("OnEnable", repos); f:HookScript("OnDisable", repos) end
      sansSurvol(f)
    end
    repos()
  end
  x:Show()
  if p.quelle ~= cl then p.quelle = cl; x:SetTexture(M .. ICONES[cl]) end
end
-- icône d'objet ou de sort : coins arrondis, fin contour ; la couleur de qualité du jeu passe par-dessus
local function cadreIcone(f, ic, fond)
  local p = de(f); if p.objet then return end
  p.objet = true
  if fond then local t = nous(f:CreateTexture(nil, "BACKGROUND", nil, 0)); t:SetTexture(M .. "masque_icone"); t:SetVertexColor(0.02, 0.05, 0.07, 0.8); t:SetAllPoints(ic) end
  if f.CreateMaskTexture and ic.AddMaskTexture then
    local m = f:CreateMaskTexture(); V.aNous[m] = true; m:SetTexture(M .. "masque_icone", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:SetAllPoints(ic); pcall(ic.AddMaskTexture, ic, m)
  end
  local b = nous(f:CreateTexture(nil, "OVERLAY", nil, -1)); b:SetTexture(M .. "bord_icone"); b:SetPoint("TOPLEFT", ic, "TOPLEFT", -1, 1); b:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", 1, -1); local r, g, bl = rgb(C.trait); b:SetVertexColor(r, g, bl, 0.55)
end
V.cadreIcone = cadreIcone
-- petit bouton carré (onglet latéral, onglet à icône, commande) : le fond tient dans le cadre, avec un espace entre voisins.
-- Les images d'origine ont des bords transparents qui débordent : les redessiner à leur taille ferait se chevaucher les boutons.
local iconeDe
local function cale(t, f) local r = de(f).petit; if r then t:ClearAllPoints(); autour(t, f, r[1], r[2], r[3], r[4]) end end
local function petit(f, nom)
  local p = de(f); if p.petit then return end
  local g, h, d, b = 0, 0, 0, 0
  if find(nom, "sidetab") then g, h, d, b = 2, -1, -4, 1
  elseif find(nom, "stattab") then g, h, d, b = 3, -3, -3, 3
  elseif f.GetHitRectInsets then local x1, x2, y1, y2 = f:GetHitRectInsets(); g, h, d, b = x1 or 0, -(y1 or 0), -(x2 or 0), y2 or 0 end
  p.petit = { g, h, d, b }
  p.fond = decoupe(f, "bouton", "BACKGROUND", -2); cale(p.fond, f)
  p.survol = decoupe(f, "survol", "HIGHLIGHT", 2); cale(p.survol, f)
  local i = iconeDe(f)
  if i and (find(nom, "tab")) and f.CreateMaskTexture and i.AddMaskTexture then
    local m = type(f.Mask) == "table" and f.Mask.SetTexture and f.Mask or nil
    if not m then m = f:CreateMaskTexture(); V.aNous[m] = true; pcall(i.AddMaskTexture, i, m) end
    m:SetTexture(M .. "masque_icone", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:ClearAllPoints(); autour(m, f, g + 2, h - 2, d - 2, b + 2)
  end
end
function iconeDe(f) local i = f.icon or f.Icon; if type(i) == "table" and i.GetObjectType and i:GetObjectType() == "Texture" then return i end end

-- ---------------------------------------------------------------- une image
-- le jeu range souvent le fond, le survol et la sélection d'une ligne dans la même image : le nom ne suffit pas, on regarde à quoi elle sert
local CHOISI = { "selectedTex", "Selected", "SelectedTexture", "selectedTexture", "Selection", "SelectedBar", "SelectedOverlay", "SelectedHighlight", "selectedHighlight" }
local SURVOLE = { "Highlight", "HighlightBar", "HighlightTexture", "HighlightNameFrame", "MouseOverOverlay" }
local PLANCHES = { "trainertextures", "bluemenu%-main", "rowhighlight", "itemcard_stroke" }
local function role(t, f, nom, cl)
  if cl and cl ~= "NUL" and cl ~= "CARTE" and cl ~= "CREUX" and cl ~= "SURVOL" then return cl end
  if find(nom, "helptextures") or not cl and not find(nom, "pvpmegaqueue") then return cl end
  for _, k in ipairs(CHOISI) do if f[k] == t then
    local l, h = V.clair(t:GetWidth()) or 0, V.clair(t:GetHeight()) or 0
    return l > 0 and l < 80 and math.abs(l - h) < 8 and "ANNEAU" or "CHOIX"
  end end
  if not cl or cl == "SURVOL" then return cl end
  local oui = cl ~= "NUL"; for _, p in ipairs(PLANCHES) do oui = oui or find(nom, p) end
  if oui then
    if f.GetHighlightTexture and f:GetHighlightTexture() == t then return "SURVOL" end
    for _, k in ipairs(SURVOLE) do if f[k] == t then return "SURVOL" end end
  end
  return cl
end
-- listes où la ligne choisie est un survol « verrouillé » (amis, recherche de groupe) : elle prend la même marque que les autres choix
local verrous = faible()
local function verrou(f, t)
  if verrous[f] or not f.LockHighlight or f:GetHighlightTexture() ~= t then return end
  verrous[f] = true
  local function met(cl) return function() if etat[t] == "SURVOL" and not caches[t] then pose(t, cl) end end end
  V.suivre(f, "LockHighlight", met("CHOIX")); V.suivre(f, "UnlockHighlight", met("SURVOL"))
  if f.IsHighlightLocked and V.clair(f:IsHighlightLocked()) then pose(t, "CHOIX") end
end
local AUTOUR = { BOUTON = bouton, CHAMP = champ, ONGLET = onglet }
function traite(t, f, force)
  local nom = nomDe(t); local cl = nom and role(t, f, nom, classe(nom) or nil) or nil
  if etat[t] == "BORD" then cl = "BORD" end
  if cl and cl ~= "OR" and cl ~= "BORD" and not ICONES[cl] and iconeDe(f) == t then cl = nil end      -- l'icône d'un bouton n'est jamais un décor, même tirée d'une planche
  if not cl then if caches[t] then caches[t] = nil; t:SetAlpha(1) end; etat[t] = nil; return end
  local avant = etat[t]
  if avant == cl and not force then return end
  etat[t] = cl
  if cl == "NUL" then cache(t); return end
  if cl == "SLOT" then cache(t); local i = iconeDe(f); if i then cadreIcone(f, i, true) end; return end
  if cl == "BORD" then pose(t, cl); return end
  if cl == "OR" then t:SetDesaturated(true); t:SetVertexColor(rgb(C.or_)); surveille(t, f); return end
  if cl == "RADIOBOUTON" then
    local q = f.GetCheckedTexture and f:GetCheckedTexture() == t and "RADIO_PLEIN" or f.GetHighlightTexture and f:GetHighlightTexture() == t and "NUL" or "RADIO"
    if q == "NUL" then cache(t) else pose(t, q) end
    return
  end
  if cl == "CASE" then cache(t); coche(f, t); return end
  if cl == "RAILV" then cache(t); rail(f); return end
  if cl == "POUCE" and find(nom, "small%-thumb") then cache(t); pouce(f); return end
  if ICONES[cl] then cache(t); icone(f, t, cl); surveille(t, f); return end
  if AUTOUR[cl] then
    -- pièce posée sur un grand cadre : on la redessine seule plutôt que d'entourer tout le cadre
    local h, l = V.clair(f:GetHeight()) or 0, V.clair(f:GetWidth()) or 0
    if h > 70 and l > 200 and f:GetObjectType() == "Frame" then
      local ok, qui = pcall(t.GetDebugName, t); qui = ok and type(qui) == "string" and lower(qui) or ""
      if find(nom, "left") or find(nom, "right") or find(qui, "left$") or find(qui, "right$") or find(nom, "%-[tb][lr]?$") then cache(t) else pose(t, cl == "CHAMP" and "CHAMPPLACE" or "BOUTONPLACE") end
      return
    end
    cache(t); AUTOUR[cl](f); return
  end
  if cl == "BOUTONPLACE" or cl == "CONTOUR" then
    local l, h = V.clair(f:GetWidth()) or 0, V.clair(f:GetHeight()) or 0
    if l < 90 and h < 90 then
      cache(t); petit(f, nom)
      for _, r in ipairs({ f:GetRegions() }) do if etat[r] == "ANNEAU" or etat[r] == "CHOIX" then cale(r, f) elseif etat[r] == "SURVOL" then cache(r) end end
      return
    end
  end
  if cl == "SURVOL" and poses[f] and (poses[f].petit or poses[f].icone or poses[f].bouton or poses[f].onglet) then cache(t); return end
  if cl == "CREUX" or cl == "CARTE" then
    local l, h, L2, h2 = V.clair(t:GetWidth()) or 0, V.clair(t:GetHeight()) or 0, V.clair(f:GetWidth()) or 0, V.clair(f:GetHeight()) or 0
    if L2 > 40 and h2 > 40 and (l > L2 + 16 or h > h2 + 16) then cache(t); return end
  end
  if SUR[cl] then
    if caches[t] then caches[t] = nil; t:SetAlpha(1) end
    pose(t, cl); surveille(t, f)
    if cl == "ANNEAU" or cl == "CHOIX" then cale(t, f); if (V.clair(t:GetAlpha()) or 0) > 0 then t:SetAlpha(1) end elseif cl == "SURVOL" and f.GetHighlightTexture then verrou(f, t) end
  end
end

-- ---------------------------------------------------------------- les textes : police de l'addon (Polices.lua), plus rien de sombre sur fond sombre
function V.couleurTexte(r, g, b)
  r, g, b = V.clair(r), V.clair(g), V.clair(b); if not (r and g and b) then return end
  if r > 0.97 and g > 0.77 and g < 0.86 and b < 0.1 then return rgb(C.orClair) end         -- le jaune du jeu
  local m = max(r, g, b)
  if m < 0.25 then return rgb(C.encre) elseif m < 0.42 and m - min(r, g, b) > 0.03 or m < 0.4 then return rgb(C.gris) end   -- noir et bruns du parchemin
  if m < 0.55 and m - min(r, g, b) < 0.03 then return 0.56, 0.62, 0.65 end                 -- gris « désactivé »
end
local enEncre = false
local function texte(fs)
  local function suit()
    if enEncre then return end
    local r, g, b = V.couleurTexte(fs:GetTextColor()); if r then enEncre = true; fs:SetTextColor(r, g, b); enEncre = false end
  end
  hooksecurefunc(fs, "SetTextColor", suit); suit()
end

-- ---------------------------------------------------------------- un cadre
local visite
local BARRES = { "ui%-statusbar", "skills%-bar", "barfill", "stat%-bar", "raid%-bar", "reputationbar" }
local function dialogue(t) return type(t) == "string" and (find(t, "Dialog") or find(t, "PortraitFrame") or find(t, "ButtonFrame") or find(t, "SimplePanel")) end
local function zone(f) local p = de(f); if p.zone then return end; p.zone = decoupe(f, "creux", "BACKGROUND", -6); autour(p.zone, f) end
local function cadre(f, racine)
  local genre = f:GetObjectType()
  -- objets : bordure de qualité et case
  local b = f.IconBorder
  if type(b) == "table" and b.GetObjectType and b:GetObjectType() == "Texture" then
    etat[b] = "BORD"; pose(b, "BORD"); surveille(b, f)
    local i = iconeDe(f); if i then cadreIcone(f, i, true); b:ClearAllPoints(); b:SetPoint("TOPLEFT", i, "TOPLEFT", -1, 1); b:SetPoint("BOTTOMRIGHT", i, "BOTTOMRIGHT", 1, -1) end
  end
  -- barres
  if genre == "StatusBar" then
    local t = f:GetStatusBarTexture(); local n = t and nomDe(t)
    if n then for _, k in ipairs(BARRES) do if find(n, k) then f:SetStatusBarTexture(M .. "barre"); V.fondBarre(f, f, -1); break end end end
  end
  -- listes : les lignes sont créées au fil du défilement
  if f.ScrollTarget and type(f.Update) == "function" then
    local cible = f.ScrollTarget; hooksecurefunc(f, "Update", function() V.essai("liste", visite, cible) end)
  end
  -- le jeu recoupe les coins du bas de certaines fenêtres (sacs, appel) : l'image perd alors son nom. On les reconnaît à leurs voisins
  for _, k in ipairs({ "BottomLeftCorner", "BottomRightCorner" }) do
    local t, h = f[k], f.TopLeftCorner
    if type(t) == "table" and type(h) == "table" and t.GetAtlas and h.GetAtlas and not nomDe(t) and classe(nomDe(h) or "") == "NUL" then cache(t) end
  end
  -- encadrements emboîtés
  local n = f.NineSlice
  if not racine and not V.aNous[f] then
    if type(n) == "table" and n.GetObjectType and n ~= f then
      if dialogue(n.layoutType) or dialogue(f.layoutType) then V.fenetre(f) elseif genre == "Frame" then zone(f) end
    elseif f.TopLeftCorner and f.BottomEdge and dialogue(f.layoutType) then
      local p = f:GetParent(); if p and not V.estFenetre(p) then V.fenetre(p) end
    elseif f.backdropInfo and genre ~= "Button" then zone(f) end
  end
  if f.backdropInfo then for _, k in ipairs({ "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }) do V.cacher(f[k]) end end
  if f.LeftBG and f.CenterBG and f.Text then local p = de(f); if not p.entete then p.entete = decoupe(f, "plaque", "BACKGROUND", 0); autour(p.entete, f, 10, -7, -10, 5) end end
end

local vus, nbR, nbF, regions, enfants = faible(), faible(), faible(), faible(), faible()
function visite(f, racine)
  if not f or V.aNous[f] or (f.IsForbidden and f:IsForbidden()) or not f.GetNumRegions then return end
  if not vus[f] then vus[f] = true; V.essai(f:GetName() or "cadre", cadre, f, racine) end
  local n = f:GetNumRegions()
  if nbR[f] ~= n then nbR[f] = n; regions[f] = { f:GetRegions() } end
  for _, t in ipairs(regions[f]) do
    if not V.aNous[t] then
      local k = t:GetObjectType()
      if k == "FontString" then if not vus[t] then vus[t] = true; texte(t) end
      elseif k == "Texture" then
        local nom = nomDe(t) or false
        if nom and nomVu[t] ~= nom then nomVu[t] = nom; traite(t, f, true); if etat[t] and not caches[t] and not nomDe(t) then nomVu[t] = false end
        elseif not nom and ICONES[etat[t]] then nomVu[t] = false; etat[t] = nil; local p = poses[f:GetObjectType() == "Frame" and t or f]; if p and p.icone then p.icone:Hide() end      -- le jeu a retiré l'image
        elseif not nom and nomVu[t] == nil then
          -- trait de séparation en couleur unie (brun à l'origine) : en or discret
          nomVu[t] = false
          local l, h = V.clair(t:GetWidth()) or 0, V.clair(t:GetHeight()) or 0
          if h > 0 and h <= 3 and l > 60 then local r, g, b = rgb(C.or_); t:SetColorTexture(r, g, b, 0.22) end
        elseif caches[t] and (V.clair(t:GetAlpha()) or 0) > 0 then V.cacher(t) end
      end
    end
  end
  if rangees[f] then V.essai("onglets", aere, f) end
  n = f:GetNumChildren()
  if nbF[f] ~= n then nbF[f] = n; enfants[f] = { f:GetChildren() } end
  local carte = f.pinPools and f.ScrollContainer                -- le dessin de la carte reste intact
  for _, e in ipairs(enfants[f]) do if e ~= carte and not V.aNous[e] and e.IsShown and not (e.IsForbidden and e:IsForbidden()) and e:IsShown() then visite(e) end end
end
V.visite = visite
