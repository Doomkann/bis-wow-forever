-- Effets : reflets sur les filets dorés, fin d'incantation, gain d'expérience, montée de niveau, passage en combat.
-- Règles : un effet répond à quelque chose (une cible, un sort, un gain, une fenêtre ouverte) ou passe rarement, au calme, un seul à la fois.
-- En combat, aucun reflet. Rien n'est calculé entre deux effets : l'horloge s'arrête dès qu'il n'y a plus rien à animer.
local _, V = ...
local C = V.C

-------------------------------------------------------------------------------
-- Horloge commune
-------------------------------------------------------------------------------
local actifs, horloge = {}, CreateFrame("Frame"); horloge:Hide()
horloge:SetScript("OnUpdate", function(_, dt)
  for cle, a in pairs(actifs) do
    a.t = a.t + dt; local p = math.min(1, a.t / a.duree)
    local ok = V.essai("effet", a.pas, p)
    if p >= 1 or not ok then actifs[cle] = nil; if a.fin then V.essai("effet", a.fin) end end
  end
  if not next(actifs) then horloge:Hide() end
end)
-- une animation par clé : la relancer la reprend du début
local function anime(cle, duree, pas, fin) actifs[cle] = { t = 0, duree = duree, pas = pas, fin = fin }; horloge:Show() end
local function doux(p) return p * p * (3 - 2 * p) end
local function calme() return not InCombatLockdown() end

-------------------------------------------------------------------------------
-- Reflet : deux traînées de lumière partent du même point, chacune de son côté, et se rejoignent en face
-------------------------------------------------------------------------------
local N = 34
-- chemin d'un cadre à coins ronds, depuis le coin haut gauche ; cote 1 : par le haut, 2 : par la gauche
local function bord(cote, d, w, h, R)
  local a, q = (cote == 1 and w or h) - 2 * R, R * math.pi / 2; local x, y
  if d < a then x, y = R + d, 0
  elseif d < a + q then local g = (d - a) / R; x, y = a + R + R * math.sin(g), R - R * math.cos(g)
  else x, y = a + 2 * R, R + d - a - q end
  if cote == 1 then return x, -y end
  return y, -x
end
-- o.rayon : coins du cadre ; o.cercle : rayon d'un anneau (la lumière part du haut) ; o.trou : { x, y, rayon } du portrait, derrière lequel la lumière passe
local function reflet(hote, o)
  o = o or {}
  local f = CreateFrame("Frame", nil, o.parent or hote); f:SetAllPoints(hote); f:SetFrameLevel((o.parent or hote):GetFrameLevel() + (o.niveau or 3)); f:Hide()
  local P, R, grain = {}, o.rayon or 10, o.grain or 12
  for c = 1, 2 do P[c] = {}; for i = 1, N do
    local k = (i - 1) / (N - 1); local x = V.texture(f, "eclat", "OVERLAY", 4); x:SetBlendMode("ADD"); local z = grain * (1 - 0.38 * k); x:SetSize(z, z); x:SetVertexColor(1, 0.90 - 0.14 * k, 0.62 - 0.27 * k); P[c][i] = x
  end end
  local long
  local function pas(p)
    local w, h = f:GetWidth(), f:GetHeight()
    if o.cercle then long = math.pi * o.cercle else w, h = V.clair(w), V.clair(h); if not w or not h or w < 2 * R or h < 2 * R then return end; long = w + h - 4 * R + R * math.pi / 2 end
    local tete, force = long * doux(p), math.min(1, p * 8, (1 - p) * 6) * (o.force or 0.5)
    for c = 1, 2 do for i = 1, N do
      local d, x = tete - (i - 1) * (o.pas or 2.8), P[c][i]
      if d < 0 or d > long then x:Hide() else
        x:ClearAllPoints()
        if o.cercle then local g = d / o.cercle * (c == 1 and 1 or -1); x:SetPoint("CENTER", f, "CENTER", o.cercle * math.sin(g), o.cercle * math.cos(g))
          x:SetAlpha(force * (1 - (i - 1) / N) ^ 1.4); x:Show()
        else
          local px, py = bord(c, d, w, h, R); x:SetPoint("CENTER", f, "TOPLEFT", px, py); x:SetAlpha(force * (1 - (i - 1) / N) ^ 1.4)
          x:SetShown(not (o.trou and (px - o.trou[1]) ^ 2 + (py - o.trou[2]) ^ 2 < o.trou[3] ^ 2))
        end
      end
    end end
  end
  return function(duree) if not hote:IsVisible() then return end; f:Show(); pas(0); anime(f, duree or 2.6, pas, function() f:Hide() end) end
end

-- les deux infinis de la barre : la lumière quitte la barre, fait la grande boucle, repasse au croisement et s'éteint dans le crochet, des deux côtés à la fois
local function refletInfini(fond)
  local T, P = V.traitInfini, {}; local nb = #T / 3; local long = (nb - 1) * T.pas
  local f = CreateFrame("Frame", nil, fond); f:SetAllPoints(fond); f:SetFrameLevel(fond:GetFrameLevel() + 3); f:Hide()
  for c = 1, 2 do P[c] = {}; for i = 1, N do local k = (i - 1) / (N - 1); local x = V.texture(f, "eclat", "OVERLAY", 4); x:SetBlendMode("ADD"); x:SetVertexColor(1, 0.90 - 0.22 * k, 0.60 - 0.40 * k); P[c][i] = x end end
  -- la tête : un halo chaud qui déborde du trait et un point presque blanc ; sur de l'or déjà clair, la traînée seule ne se voit pas
  local tetes = {}; for c = 1, 2 do tetes[c] = {}; for i, x in ipairs({ { 46, 0.55, 1, 0.74, 0.36 }, { 17, 1, 1, 0.97, 0.86 } }) do
    local t = V.texture(f, "eclat", "OVERLAY", 4 + i); t:SetBlendMode("ADD"); t:SetVertexColor(x[3], x[4], x[5]); tetes[c][i] = { t = t, z = x[1], a = x[2] } end end
  local function pas(p)
    local e = V.accroches.infini; if not e then f:Hide(); return end
    local tete, force = (long + 60) * doux(p), math.min(1, p * 8) * 0.85
    for i = 1, N do
      local d, k = tete - (i - 1) * 2.8, (i - 1) / N; local g, r = P[1][i], P[2][i]
      if d < 0 or d > long then g:Hide(); r:Hide() else
        local n = math.min(nb - 2, math.floor(d / T.pas)); local u, j = d / T.pas - n, n * 3
        local x, y, l = T[j + 1] + (T[j + 4] - T[j + 1]) * u, T[j + 2] + (T[j + 5] - T[j + 2]) * u, T[j + 3] + (T[j + 6] - T[j + 3]) * u
        local z, a = (9 + 2 * l) * (1 - 0.45 * k) * e, force * (1 - k) ^ 1.4 * math.min(1, d / 25)
        for c, t in ipairs({ g, r }) do t:SetSize(z, z); t:ClearAllPoints(); t:SetPoint("CENTER", f, c == 1 and "TOPLEFT" or "TOPRIGHT", (c == 1 and -x or x) * e, -y * e); t:SetAlpha(a); t:Show() end
        if i == 1 then for c = 1, 2 do for _, h in ipairs(tetes[c]) do
          h.t:SetSize(h.z * e, h.z * e); h.t:ClearAllPoints(); h.t:SetPoint("CENTER", P[c][1], "CENTER"); h.t:SetAlpha(h.a * force * math.min(1, d / 40, (long - d) / 30)); h.t:Show()
        end end end
      end
    end
    if tete > long then for c = 1, 2 do for _, h in ipairs(tetes[c]) do h.t:Hide() end end end
  end
  return function(duree) if not V.accroches.infini or not fond:IsVisible() then return end; f:Show(); pas(0); anime(f, duree and duree * 1.3 or 3.4, pas, function() f:Hide() end) end
end

V.module("effets", "Effets (reflets, éclats)", function()
  local A = V.accroches
  -- au calme, un reflet passe de temps en temps, sur un seul élément à la fois
  local tour, k = {}, 0
  if A.barre then tour[#tour + 1] = refletInfini(A.barre) end
  if A.carte then tour[#tour + 1] = reflet(A.carte, { cercle = 100.2, grain = 16, pas = 3.2 }) end
  local soi = A.joueur and reflet(A.joueur, { rayon = 10, parent = A.joueur:GetParent(), niveau = 1, trou = { 4, -24, 35 } }); if soi then tour[#tour + 1] = soi end
  local function suivant() C_Timer.After(14, function() if calme() and #tour > 0 then k = k % #tour + 1; tour[k]() end; suivant() end) end
  suivant()

  -- nouvelle cible : un reflet bref sur son cadre
  local cible = A.cible and reflet(A.cible, { rayon = 10, parent = A.cible:GetParent(), niveau = 1, trou = { 165, -23, 34 } })
  -- montée de niveau : tous les reflets ensemble, et une onde dorée autour du portrait
  local onde
  if A.portrait then onde = V.texture(A.joueur:GetParent(), "anneau_portrait", "ARTWORK", 5, C.or_); onde:SetBlendMode("ADD"); onde:SetPoint("CENTER", A.portrait, "CENTER"); onde:SetSize(70, 70); onde:SetAlpha(0) end
  -- gain d'expérience : une lueur parcourt la barre
  local lueurs = {}
  for i, s in ipairs(A.experience) do local x = V.texture(s, "bande", "OVERLAY", 2, "#fff1cf"); x:SetBlendMode("ADD"); x:SetAlpha(0); lueurs[i] = { s, x } end
  local function gain()
    for i, l in ipairs(lueurs) do
      local s, x = l[1], l[2]
      if s:IsVisible() then anime("xp" .. i, 1.1, function(p)
        local w, h = V.clair(s:GetWidth()), V.clair(s:GetHeight()); if not w or not h then return end
        local L = math.min(150, w * 0.3); x:SetSize(L, h); x:ClearAllPoints(); x:SetPoint("LEFT", s, "LEFT", (w - L) * doux(p), 0); x:SetAlpha(0.6 * math.sin(math.pi * p))
      end, function() x:SetAlpha(0) end) end
    end
  end

  local e = CreateFrame("Frame"); for _, x in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP" }) do e:RegisterEvent(x) end
  e:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_TARGET_CHANGED" then if cible and calme() then C_Timer.After(0, function() if A.cible:IsVisible() then cible(0.9) end end) end
    elseif ev == "PLAYER_XP_UPDATE" then gain()
    elseif ev == "PLAYER_LEVEL_UP" then
      for _, r in ipairs(tour) do r(1.8) end
      if onde then anime(onde, 1.2, function(p) local z = 70 + 54 * (1 - (1 - p) ^ 2); onde:SetSize(z, z); onde:SetAlpha(0.9 * (1 - p)) end, function() onde:SetAlpha(0) end) end
    end
  end)

  -- fin d'une incantation réussie : le cadre de la barre s'illumine, puis s'éteint
  for i, b in ipairs(A.incantations) do
    local f = CreateFrame("Frame", nil, b.fond); f:SetAllPoints(b.fond); f:SetFrameLevel(b.barre:GetFrameLevel() + 2)      -- devant la barre
    local tour2 = V.neuf(f, f, "ombre", 22, 14, "BACKGROUND", 0, 0.375); for _, x in ipairs(tour2) do x:SetBlendMode("ADD"); x:SetVertexColor(V.rgb(C.or_)); x:SetAlpha(0) end
    local halo = V.texture(f, "bande", "ARTWORK", 2, "#fff1cf"); halo:SetBlendMode("ADD"); halo:SetPoint("TOPLEFT", b.barre, "TOPLEFT"); halo:SetPoint("BOTTOMRIGHT", b.barre, "BOTTOMRIGHT"); halo:SetAlpha(0)
    b.fini = function() if actifs["sort" .. i] then return end; anime("sort" .. i, 0.55, function(p) local a = (1 - p) ^ 1.6; for _, x in ipairs(tour2) do x:SetAlpha(a) end; halo:SetAlpha(a * 0.75) end) end
  end

  -- entrée et sortie de combat : le filet passe de l'or au rouge en fondu
  local etat = 0
  function V.enCombat(oui)
    local depart, but = etat, oui and 1 or 0
    anime("combat", oui and 0.35 or 0.9, function(p)
      etat = depart + (but - depart) * doux(p)
      for _, pan in ipairs(V.combat) do for _, x in ipairs(pan.filet) do x:SetVertexColor(1, 1 - 0.52 * etat, 1 - 0.60 * etat, 1) end end
    end)
  end

  -- fenêtre du jeu qui s'ouvre : un reflet, une fois
  function V.ouverture(f)
    local r
    f:HookScript("OnShow", function() if calme() then V.essai("ouverture", function() r = r or reflet(f, { rayon = 14, grain = 14, pas = 3.4, niveau = 20 }); r(1.3) end) end end)
  end
end)
