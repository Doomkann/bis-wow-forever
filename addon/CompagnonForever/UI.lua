-- Compagnon Forever : interface.
local CF = CompagnonForever
local Tr = CF.Tr
local D = CompagnonForeverData

-------------------------------------------------------------------------------
-- Thèmes : « moderne » (ardoise et filets dorés, menu à gauche), « site » (le même avec les onglets en haut), « classique » (textures du jeu).
-- Tout ce qui est dessiné passe par les outils ci-dessous, qui gardent la trace des couleurs, polices et cadres :
-- CF.setTheme(id) repeint les fenêtres ouvertes sans recharger l'interface.
-- Une couleur est soit "#rrggbb" ou "#rrggbbaa", soit un nom de la palette du thème (C.gold vaut "gold").
-------------------------------------------------------------------------------
local FONT0 = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local MEDIA = "Interface\\AddOns\\CompagnonForever\\media\\"
local FONT, TITLE, TITLE7 = "body", "title", "title7"   -- rôles : la police vient du thème
local GOLD, GREEN, MUTED = "|cffe8c26a", "|cff1eff00", "|cff9db3ae"   -- traduites par le thème à l'affichage (dress)
local QUALITY = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "3d8cff", [4] = "b55cff", [5] = "ff8000" }
local DOWN = " |TInterface\\Buttons\\Arrow-Down-Up:14|t"   -- flèche des menus déroulants
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t"
local LOGO = "Interface\\AddOns\\CompagnonForever\\media\\shield"   -- le logo du site (bouclier et épée)

local THEMES, T = {}, nil
local SIDE = 194   -- largeur de la fiche de gauche (thème Moderne)
local C = setmetatable({}, { __index = function(_, k) return k end })
-- couleurs déjà lues (vidé à chaque changement de thème), et numéro du thème affiché : ce qui est déjà peint n'est pas repeint
local rgb, skin = {}, 1
local function hex(n)
  local c = rgb[n]
  if not c then
    local h = n
    if h:byte(1) ~= 35 then h = T.c[h] or "#ff00ff" end
    c = { tonumber(h:sub(2, 3), 16) / 255, tonumber(h:sub(4, 5), 16) / 255, tonumber(h:sub(6, 7), 16) / 255, #h > 7 and tonumber(h:sub(8, 9), 16) / 255 or 1 }
    rgb[n] = c
  end
  return c[1], c[2], c[3], c[4]
end
local painted, tinted, inked, fonts, raws, panels, buttons, closes = {}, {}, {}, {}, {}, {}, {}, {}

local function fmt(v) local t = string.format("%.1f", v or 0):gsub("%.0$", ""); return CF.english and t or (t:gsub("%.", ",")) end
local function pct(v) return (v >= 0.05 and "+" or (v <= -0.05 and "-" or "")) .. fmt(math.abs(v)) .. Tr" %" end

-- couleurs -------------------------------------------------------------------
local function paint(tex, p)
  if p.v then      -- dégradé vertical posé sur une image (coins arrondis), sans remplacer l'image
    local r1, g1, b1, a1 = hex(p[1]); local r2, g2, b2, a2 = hex(p[2])
    if tex.SetGradient and CreateColor then tex:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a2), CreateColor(r1, g1, b1, a1))
    elseif tex.SetGradientAlpha then tex:SetGradientAlpha("VERTICAL", r2, g2, b2, a2, r1, g1, b1, a1) else tex:SetVertexColor(r1, g1, b1, a1) end
    return
  end
  local r1, g1, b1, a1 = hex(p[1]); local a = p[3] or 1
  if not p[2] then tex:SetColorTexture(r1, g1, b1, a1 * a); return end
  tex:SetColorTexture(1, 1, 1, 1)
  local r2, g2, b2, a2 = hex(p[2])
  if tex.SetGradient and CreateColor then tex:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a2 * a), CreateColor(r1, g1, b1, a1 * a))
  elseif tex.SetGradientAlpha then tex:SetGradientAlpha("VERTICAL", r2, g2, b2, a2 * a, r1, g1, b1, a1 * a)
  else tex:SetColorTexture(r1, g1, b1, a1 * a) end
end
local function put(tex, h, bot, a)
  local p = painted[tex]
  if not p then p = { h, bot, a }; painted[tex] = p elseif p.skin == skin and p[1] == h and p[2] == bot and p[3] == a then return else p[1], p[2], p[3] = h, bot, a end
  p.skin = skin; paint(tex, p)
end
local function solid(tex, h, a) put(tex, h, nil, a) end
local function gradient(tex, top, bot, a) put(tex, top, bot, a) end   -- haut -> bas
local function shade(tex, top, bot) local p = painted[tex]; if p then p[1], p[2] = top, bot else p = { top, bot, v = true }; painted[tex] = p end; paint(tex, p) end
local function retint(tex, t) local r, g, b, a = hex(t[1]); tex:SetVertexColor(r, g, b, a * (t[2] or 1)) end
local function tint(tex, h, a) local t = { h, a }; tinted[tex] = t; retint(tex, t) end
local function ink(fs, h) inked[fs] = h; local r, g, b = hex(h); fs:SetTextColor(r, g, b) end
local function fill(f, top, bot, layer)
  local t = f:CreateTexture(nil, layer or "BACKGROUND"); t:SetAllPoints(); put(t, top, bot); return t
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
  function L.color(_, hh, aa) for k = 1, 4 do solid(L[k], hh, aa) end end
  L:color(h, a)
  return L
end

-- textes ---------------------------------------------------------------------
-- up(t) marque un titre : le thème l'affiche en majuscules (avec les accents français) ou tel quel.
local ACC = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["â"] = "Â", ["ô"] = "Ô", ["î"] = "Î", ["û"] = "Û", ["ç"] = "Ç" }
local function up(t) return "\1" .. (t or "") .. "\2" end
local function caps(t) t = string.upper(t); for k, v in pairs(ACC) do t = t:gsub(k, v) end; return t end
local function plain(t) return t end
local function dress(t)
  if type(t) ~= "string" then return t end
  if t:find("\1", 1, true) then t = t:gsub("\1([^\2]*)\2", T.caps and caps or plain) end
  if T.esc and t:find("|cff", 1, true) then t = t:gsub("|cff%x%x%x%x%x%x", T.esc) end
  return t
end
-- textes écrits avec la police du jeu en attendant celle de l'addon, que le jeu charge parfois après coup (voir fontWatch)
local lost = {}
local function applyFont(fs, r)
  local fo = T.font[r[1]]
  fs:SetFont(fo[1], math.floor(r[2] * (fo[2] or 1) + 0.5), r[3] or "")
  lost[fs] = nil
  if fs.GetFont and not fs:GetFont() then fs:SetFont(FONT0, r[2], r[3] or ""); lost[fs] = true end
  if fs.SetShadowOffset then fs:SetShadowOffset(T.shadow and 1 or 0, T.shadow and -1 or 0); fs:SetShadowColor(0, 0, 0, T.shadow and 1 or 0) end
end
local function setFont(fs, role, size, flags) local r = { role, size, flags }; fonts[fs] = r; applyFont(fs, r) end
-- Le jeu charge la police de l'addon avec du retard, surtout juste après son lancement. Un texte écrit avant reste vide à l'écran jusqu'à
-- ce qu'on le réécrive : croix invisible, compteurs et phrases manquants. Chaque nouveau texte est donc redonné au jeu plusieurs fois
-- pendant les 30 secondes qui suivent sa création, puis laissé tranquille.
local young   -- textes créés dans le même instant : une série de rappels pour tous
local STEPS = { 0.3, 0.7, 2, 7, 20 }   -- attentes : 0, 0.3, 1, 3, 10 et 30 s après
local function pass(batch, i)
  for fs in pairs(batch) do if lost[fs] then applyFont(fs, fonts[fs]) end; fs:Redraw() end
  if STEPS[i] then C_Timer.After(STEPS[i], function() pass(batch, i + 1) end) end
end
local function settle(fs)
  if not young then young = {}; C_Timer.After(0, function() local b = young; young = nil; pass(b, 1) end) end
  young[fs] = true
end
local function text(parent, size, color, font, flags)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  setFont(fs, font or FONT, size or 12, flags)
  if color then ink(fs, color) end
  fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
  -- le texte est toujours redonné au jeu, même identique (voir settle) ; seule sa mise en forme est gardée d'une fois sur l'autre
  local set, shown, out = fs.SetText, nil, nil
  fs.SetText = function(self, t)
    if shown ~= skin or raws[self] ~= t then shown = skin; raws[self] = t; self.plain = t; out = dress(t) end
    set(self, out)
  end
  fs.Redraw = function(self) if out and out ~= "" then set(self, ""); set(self, out) end end
  settle(fs)
  return fs
end

-- textures d'un cadre, une série par thème : celles des autres thèmes sont cachées --------------------------------
local function series(o, key, make)
  local all = rawget(o, "_sk"); if not all then all = {}; o._sk = all end
  local s = all[key]
  for k, x in pairs(all) do if k ~= key then for _, t in ipairs(x) do t:Hide() end end end
  if not s then s = make(); all[key] = s end
  for _, t in ipairs(s) do t:Show() end
  return s
end
-- forme à coins arrondis en 9 morceaux (texture carrée de media, coins = quart de l'image), teintée
local function nine(s, f, file, px, out, layer, sub, h, a, q)
  q = q or 0.25; local o = out or 0
  local function t(u1, u2, v1, v2) local x = f:CreateTexture(nil, layer, nil, sub); x:SetTexture(MEDIA .. file); x:SetTexCoord(u1, u2, v1, v2); if h then tint(x, h, a) end; s[#s + 1] = x; return x end
  local x
  x = t(0, q, 0, q); x:SetSize(px, px); x:SetPoint("TOPLEFT", f, "TOPLEFT", -o, o)
  x = t(1 - q, 1, 0, q); x:SetSize(px, px); x:SetPoint("TOPRIGHT", f, "TOPRIGHT", o, o)
  x = t(0, q, 1 - q, 1); x:SetSize(px, px); x:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -o, -o)
  x = t(1 - q, 1, 1 - q, 1); x:SetSize(px, px); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o, -o)
  x = t(q, 1 - q, 0, q); x:SetPoint("TOPLEFT", f, "TOPLEFT", px - o, o); x:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", o - px, o - px)
  x = t(q, 1 - q, 1 - q, 1); x:SetPoint("TOPLEFT", f, "BOTTOMLEFT", px - o, px - o); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o - px, -o)
  x = t(0, q, q, 1 - q); x:SetPoint("TOPLEFT", f, "TOPLEFT", -o, o - px); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", px - o, px - o)
  x = t(1 - q, 1, q, 1 - q); x:SetPoint("TOPLEFT", f, "TOPRIGHT", o - px, o - px); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o, px - o)
  x = t(q, 1 - q, q, 1 - q); x:SetPoint("TOPLEFT", f, "TOPLEFT", px - o, o - px); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o - px, px - o)
  return s
end
-- texture du jeu ; si le client ne l'a pas, une couleur unie à la place (sinon : un carré vert)
local function game(f, layer, sub, file, wrap, h)
  local x = f:CreateTexture(nil, layer, nil, sub)
  if wrap then x:SetTexture(file, "REPEAT", "REPEAT") else x:SetTexture(file) end
  if x.GetTexture and not x:GetTexture() then solid(x, h or "#00000000") end
  return x
end
-- bordure du jeu : l'image contient 8 cases (gauche, droite, haut, bas, puis les 4 coins)
local function edges(s, f, file, sz, out, h)
  local o, p = out or 0, {}
  local function t(k) local x = game(f, "BORDER", 2, file, true); if h then tint(x, h) end; s[#s + 1] = x; p[k] = x; return x end
  local function u(k) return k / 8 + 0.0078125, (k + 1) / 8 - 0.0078125 end
  for k, pt in pairs({ [4] = "TOPLEFT", [5] = "TOPRIGHT", [6] = "BOTTOMLEFT", [7] = "BOTTOMRIGHT" }) do
    local x = t(k); local a, b = u(k); x:SetTexCoord(a, b, 0.0625, 0.9375); x:SetSize(sz, sz)
    x:SetPoint(pt, f, pt, (k % 2 == 0 and -o or o), (k < 6 and o or -o))
  end
  local x = t(0); x:SetPoint("TOPLEFT", f, "TOPLEFT", -o, o - sz); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", sz - o, sz - o)
  x = t(1); x:SetPoint("TOPLEFT", f, "TOPRIGHT", o - sz, o - sz); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o, sz - o)
  x = t(2); x:SetPoint("TOPLEFT", f, "TOPLEFT", sz - o, o); x:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", o - sz, o - sz)
  x = t(3); x:SetPoint("TOPLEFT", f, "BOTTOMLEFT", sz - o, sz - o); x:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o - sz, -o)
  -- les côtés se répètent selon la taille du cadre (haut et bas sont rangés couchés dans l'image)
  local function fit()
    local rx, ry = math.max(1, ((f:GetWidth() or 0) + 2 * o) / sz - 2), math.max(1, ((f:GetHeight() or 0) + 2 * o) / sz - 2)
    local a, b = u(0); p[0]:SetTexCoord(a, b, 0, ry); a, b = u(1); p[1]:SetTexCoord(a, b, 0, ry)
    a, b = u(2); p[2]:SetTexCoord(a, rx, b, rx, a, 0, b, 0); a, b = u(3); p[3]:SetTexCoord(a, rx, b, rx, a, 0, b, 0)
  end
  fit(); if f.HookScript then f:HookScript("OnSizeChanged", fit) end
  return s
end
-- cadre d'un élément. kind : main (fenêtre principale), window, pop (menu), card, doll, input, bar, field, head (en-tête de tableau), title (bandeau)
local function dressPanel(f) series(f, T.id, function() return T.panel(f, f._kind) end) end
local function panel(f, kind) f._kind = kind; panels[f] = true; dressPanel(f); return f end
local function add(s, ...) for i = 1, select("#", ...) do s[#s + 1] = (select(i, ...)) end return s end
local function lines(s, L) for i = 1, 4 do s[#s + 1] = L[i] end return s end

-------------------------------------------------------------------------------
-- Thème « site »
-------------------------------------------------------------------------------
-- la fenêtre aux onglets en haut, sous le grand titre ; formes, polices et couleurs du Moderne, données plus bas une fois écrites
THEMES.site = { id = "site", name = "Compagnon", c = {} }

-------------------------------------------------------------------------------
-- Thème « classique » : les textures et la police du jeu
-------------------------------------------------------------------------------
local RED = "Interface\\Buttons\\UI-Panel-Button-Up"
THEMES.classique = { id = "classique", name = "Classique", shadow = true,
  font = { body = { FONT0 }, title = { FONT0 }, title7 = { FONT0 } },
  esc = { ["|cffe8c26a"] = "|cffffd100", ["|cff9db3ae"] = "|cffb8ab94", ["|cffff8a57"] = "|cffff7f3f", ["|cff5cc8d6"] = "|cff71d5ff", ["|cff3d8cff"] = "|cff0070dd", ["|cffb55cff"] = "|cffa335ee" },
  c = { talWant = "#ffd100", bgTop = "#2a2520", bgBot = "#14110e", headTop = "#00000000", headBot = "#00000000", frame = "#1a1612", edge = "#7a6a52", navedge = "#7a6a52",
    bronze = "#c9a35a", bronzeL = "#ffd100", gold = "#ffd100", ink = "#ffffff", muted = "#b8ab94", plA = "#3a3027", plB = "#241d17", plHA = "#4a3d30", plHB = "#33291f",
    plateA = "#5a4224", plateB = "#33240f", plateInk = "#ffd100", ribA = "#7a1410", ribB = "#4a0a08", ribInk = "#ffffff", headInk = "#ffd100",
    tile = "#00000038", tile2 = "#ffffff0a", tileH = "#ffd10026", teal = "#1f5fa8", tealL = "#71d5ff", green = "#1eff00", warn = "#ff7f3f", glow = "#ffd1001f", input = "#000000b0" },
  panel = function(f, kind)
    local s = {}
    local function rock(h, a) local x = game(f, "BACKGROUND", -6, "Interface\\FrameGeneral\\UI-Background-Rock", true, "#221d18"); x:SetAllPoints(); if x.SetHorizTile then x:SetHorizTile(true); x:SetVertTile(true) end; tint(x, h, a); add(s, x) end
    local function dark(h) local x = f:CreateTexture(nil, "BACKGROUND", nil, -5); x:SetAllPoints(); solid(x, h); add(s, x) end
    if kind == "main" or kind == "window" or kind == "pop" then
      rock("#b0a698"); if kind == "pop" then dark("#000000a0") else dark("#00000030") end
      edges(s, f, kind == "pop" and "Interface\\Tooltips\\UI-Tooltip-Border" or "Interface\\DialogFrame\\UI-DialogBox-Border", kind == "pop" and 16 or 32, kind == "pop" and 4 or 9, kind == "pop" and "#c8b48c" or nil)
    elseif kind == "card" or kind == "doll" then dark("#00000080"); edges(s, f, "Interface\\Tooltips\\UI-Tooltip-Border", 12, 2, "#6e6250")
    elseif kind == "input" or kind == "field" then dark("input"); edges(s, f, "Interface\\Tooltips\\UI-Tooltip-Border", 12, 2, "#a8957a")
    elseif kind == "bar" then dark("input"); lines(s, border(f, "#7a6a52"))
    elseif kind == "head" then local x = fill(f, "plateA", "plateB"); add(s, x)
    elseif kind == "title" then
      local x = fill(f, "#000000a0", "#00000040"); local l = f:CreateTexture(nil, "OVERLAY"); solid(l, "#7a6a52"); l:SetPoint("BOTTOMLEFT", 2, 0); l:SetPoint("BOTTOMRIGHT", -2, 0); l:SetHeight(1); add(s, x, l)
    end
    return s
  end,
  makeButton = function(b)
    local s = {}
    local w = math.min(12, (b:GetWidth() or 24) / 3)
    local function t(u1, u2) local x = game(b, "BACKGROUND", 0, RED, false, "#7a1410"); x:SetTexCoord(u1, u2, 0, 0.6875); add(s, x); return x end
    local l, r = t(0, 0.09375), t(0.53125, 0.625); l:SetWidth(w); l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); r:SetWidth(w); r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT")
    local m = t(0.09375, 0.53125); m:SetPoint("TOPLEFT", l, "TOPRIGHT"); m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
    s.hi = game(b, "BACKGROUND", 3, "Interface\\Buttons\\UI-Panel-Button-Highlight", false); s.hi:SetTexCoord(0, 0.625, 0, 0.6875); s.hi:SetAllPoints(); if s.hi.SetBlendMode then s.hi:SetBlendMode("ADD") end; add(s, s.hi)
    return s
  end,
  button = function(b, s, kind, over)
    -- ce qui n'est pas choisi reste éteint ; le choix en cours et l'action principale sont en pleine lumière
    local h = (kind == "plate" or kind == "ribbon" or kind == "red" or kind == "green") and "#ffffff" or over and "#e0e0e0" or "#9a9a9a"
    for i = 1, 3 do tint(s[i], h) end
    s.hi:SetAlpha((over or kind == "ribbon" or kind == "green") and 0.9 or kind == "plate" and 0.5 or 0)
    ink(b.label, kind == "green" and "green" or (kind == "ribbon" or kind == "red") and "#ffffff" or "gold")
  end }

-------------------------------------------------------------------------------
-- Thème « Moderne » : du gris ardoise au bleu noir, en fondu un peu transparent ; filets dorés fins à coins ronds qui s'effacent vers le
-- bas (media/cadre et cadre_fin, dessinés par tools/addon_theme_art.py). Palette : 06141B 11212D 253745 4A5C6A 9BA8AB CCD0CF.
-- À gauche, la fiche du personnage : portrait sur l'illustration de sa spé (lue dans le client), son nom à la couleur de sa classe,
-- pièces BiS, Smart SR, prochain raid, puis le menu. Icônes : Lucide (licence ISC), texte : Figtree (OFL), titres : police du jeu.
-------------------------------------------------------------------------------
local function mix(a, b, k)
  local r1, g1, b1, a1 = hex(a); local r2, g2, b2, a2 = hex(b)
  local function n(x, y) return math.floor((x + (y - x) * k) * 255 + 0.5) end
  return string.format("#%02x%02x%02x%02x", n(r1, r2), n(g1, g2), n(b1, b2), n(a1, a2))
end
-- cadre doré : image en 9 morceaux ; si le fichier n'est pas encore connu du jeu (mise à jour sans relancer), un simple trait doré
local function gilt(s, f, file, px, out, sub)
  local probe = f:CreateTexture(nil, "BORDER"); local ok = probe:SetTexture(MEDIA .. file); probe:Hide()
  if ok == false then return lines(s, border(f, "accent", 0.6)) end
  return nine(s, f, file, px, out, "BORDER", sub or 3)
end
-- dégradé continu sur les 9 morceaux d'une forme arrondie (h : hauteur, px : coin)
local function nineShade(s, from, px, h, top, bot)
  local k = math.min(0.5, px / (h and h > 1 and h or 260)); local a, b = mix(top, bot, k), mix(top, bot, 1 - k)
  for i, x in ipairs({ { top, a }, { top, a }, { b, bot }, { b, bot }, { top, a }, { b, bot }, { a, b }, { a, b }, { a, b } }) do shade(s[from + i], x[1], x[2]) end
end
-- Reflet qui court le long du filet doré : deux traînées partent du coin haut gauche, chacune de son côté, et se rejoignent en bas à
-- droite. 2,6 s toutes les 9 s, rien n'est calculé entre deux passages. Point lumineux : case 15 de media/icones.
CF.animOn = function() return not (CF.db and CF.db.noAnim) end
local function shine(rim, f)
  local R, N, LAP, WAIT = 14, 34, 2.8, 9
  local dots, clock, busy = {}, WAIT - 0.7, false
  for c = 1, 2 do dots[c] = {}; for i = 1, N do
    local x = rim:CreateTexture(nil, "OVERLAY", nil, 2); x:SetTexture(MEDIA .. "icones"); x:SetTexCoord(0.875, 1, 0.5, 1); if x.SetBlendMode then x:SetBlendMode("ADD") end
    local k = (i - 1) / (N - 1); local z = 13 - 6 * k; x:SetSize(z, z); x:SetVertexColor(1, 0.9 - 0.14 * k, 0.62 - 0.27 * k); x:Hide(); dots[c][i] = x
  end end
  local function off() busy = false; for c = 1, 2 do for i = 1, N do dots[c][i]:Hide() end end end
  local function at(c, d, w, h)
    local a, q = (c == 1 and w or h) - 2 * R, R * math.pi / 2; local x, y
    if d < a then x, y = R + d, 0
    elseif d < a + q then local g = (d - a) / R; x, y = a + R + R * math.sin(g), R - R * math.cos(g)
    else x, y = a + 2 * R, R + d - a - q end
    if c == 1 then return x, -y end
    return y, -x
  end
  function rim.sweep(p)      -- p : avancement de 0 à 1
    local w, h = f:GetWidth(), f:GetHeight(); local len = w + h - 4 * R + R * math.pi / 2
    local d0, glow = len * p * p * (3 - 2 * p), math.min(1, p * 8, (1 - p) * 6)
    for c = 1, 2 do for i = 1, N do
      local d, x = d0 - (i - 1) * 3.5, dots[c][i]
      if d < 0 or d > len then x:Hide() else
        local px, py = at(c, d, w, h); x:ClearAllPoints(); x:SetPoint("CENTER", f, "TOPLEFT", px, py); x:SetAlpha(glow * 0.46 * (1 - (i - 1) / N) ^ 1.4); x:Show()
      end
    end end
  end
  rim:SetScript("OnUpdate", function(_, dt)
    clock = clock + (dt or 0)
    if clock < WAIT then return end
    local p = (clock - WAIT) / LAP
    if p >= 1 or not CF.animOn() then clock = 0; if busy then off() end; return end
    busy = true; rim.sweep(p)
  end)
  rim:SetScript("OnShow", function() clock = WAIT - 0.7; off() end)
end
THEMES.moderne = { id = "moderne", name = "Moderne", layout = "dock",
  font = { body = { MEDIA .. "Figtree-600.ttf" }, title = { FONT0 }, title7 = { FONT0 } },
  esc = { ["|cffe8c26a"] = "|cffe6cd98", ["|cff9db3ae"] = "|cffb4bfc2", ["|cffff8a57"] = "|cfff0957c", ["|cff5cc8d6"] = "|cffb9cbd6", ["|cff1eff00"] = "|cff8fd3a4", ["|cff3d8cff"] = "|cff78b0f2", ["|cffb55cff"] = "|cffc79bf5", ["|cff0070dd"] = "|cff4fa0ee" },
  c = { talWant = "#ffd100", accent = "#d9bd84", bronzeL = "#d9bd84", tealL = "#b9cbd6", teal = "#4a5c6a",
    bgTop = "#182631f7", bgBot = "#050e14fc", side = "#06141b", headTop = "#00000000", headBot = "#00000000", frame = "#11212d", edge = "#9ba8ab26", navedge = "#9ba8ab26",
    bronze = "#d9bd8459", gold = "#ecdcb6", ink = "#eef1f0", muted = "#b4bfc2", plA = "#41535f", plB = "#293b47", plHA = "#647986", plHB = "#445a68", headInk = "#c3b48f",
    plateA = "#ecd6a4", plateB = "#c39f62", plateInk = "#1a1509", ribA = "#d6dad9", ribB = "#a9b5b8", ribInk = "#06141b",
    tile = "#9ba8ab0f", tile2 = "#ffffff00", tileH = "#ccd0cf1f", green = "#8fd3a4", warn = "#f0957c", glow = "#ccd0cf1a", input = "#06141bb8", class = "#d9bd84",
    winA = "#1e2f3b", winB = "#07131a", popA = "#263846", popB = "#0e1c26", cardA = "#3a4b5838", cardB = "#0b171f59", hair = "#9ba8ab", btnInk = "#dfe4e3" },
  -- la couleur de la classe ne sert qu'au nom du personnage
  tune = function(c)
    local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[CF.classToken() or ""]; local s = col and col.colorStr
    c.class = CF.classToken() == "SHAMAN" and "#4fa0ee" or s and ("#" .. s:sub(3)) or "#d9bd84"
  end,
  panel = function(f, kind)
    local s = {}
    local function sheet(px, top, bot, sub) local n = #s; nine(s, f, "rond", px, 0, "BACKGROUND", sub or -7); nineShade(s, n, px, kind ~= "card" and kind ~= "doll" and f:GetHeight() or nil, top, bot) end   -- blocs : taille pas encore connue, même fondu pour tous
    if kind == "main" then
      nine(s, f, "ombre", 40, 26, "BACKGROUND", -8, "#000000", 0.85, 0.375); sheet(14, "bgTop", "bgBot")
      -- le filet est posé sur un calque au-dessus de la fiche de gauche, sans gêner la souris
      local rim = CreateFrame("Frame", nil, f); rim:SetAllPoints(); if rim.EnableMouse then rim:EnableMouse(false) end
      local l = f.GetFrameLevel and f:GetFrameLevel(); if type(l) == "number" then rim:SetFrameLevel(l + 8) end
      gilt({}, rim, "cadre", 32, 8, 7); shine(rim, f); CF._rim = rim; add(s, rim)
    elseif kind == "window" then nine(s, f, "ombre", 40, 26, "BACKGROUND", -8, "#000000", 0.95, 0.375); sheet(14, "winA", "winB"); gilt(s, f, "cadre", 32, 8, 7)
    elseif kind == "pop" then nine(s, f, "ombre", 40, 26, "BACKGROUND", -8, "#000000", 0.95, 0.375); sheet(10, "popA", "popB"); gilt(s, f, "cadre_fin", 16, 0)
    elseif kind == "card" or kind == "doll" then sheet(10, "cardA", "cardB", -6); gilt(s, f, "cadre_fin", 16, 0)
    elseif kind == "slot" then
      local l = f:CreateTexture(nil, "BACKGROUND"); solid(l, "hair", 0.13); l:SetHeight(1); l:SetPoint("BOTTOMLEFT", 2, -3); l:SetPoint("BOTTOMRIGHT", -2, -3); add(s, l)
    elseif kind == "field" then nine(s, f, "rond", 9, 0, "BACKGROUND", 0, "plB")
    elseif kind == "input" then nine(s, f, "rond", 9, 0, "BACKGROUND", 0, "input")
    elseif kind == "bar" then nine(s, f, "rond", 5, 0, "BACKGROUND", 0, "input")
    elseif kind == "head" then local l = f:CreateTexture(nil, "BACKGROUND", nil, 1); solid(l, "accent", 0.4); l:SetHeight(1); l:SetPoint("BOTTOMLEFT"); l:SetPoint("BOTTOMRIGHT"); add(s, l)
    elseif kind == "title" and T.layout ~= "dock" and (f:GetHeight() or 0) > 50 then   -- bandeau du titre : un filet fin
      local l = f:CreateTexture(nil, "BACKGROUND", nil, 1); solid(l, "accent", 0.28); l:SetHeight(1); l:SetPoint("BOTTOMLEFT", 14, 0); l:SetPoint("BOTTOMRIGHT", -14, 0); add(s, l)
    end
    return s
  end,
  makeButton = function(b)
    if b.tab and T.layout == "dock" then return {} end
    local s = {}
    if b.nav and b.nav ~= "chip" then nine(s, b, "rond", 10, 0, "BACKGROUND", 0, "accent"); return s end
    s.px = math.min(10, math.floor((b:GetHeight() or 20) / 2.2))   -- un nombre entier, sinon une couture se voit
    return nine(s, b, "rond", s.px, 0, "BACKGROUND", 0)
  end,
  button = function(b, s, kind, over)
    if b.tab and T.layout == "dock" then return end
    if b.nav and b.nav ~= "chip" then      -- lignes du menu et boutons ronds de la fiche
      local on = kind == "plate"
      for k = 1, 9 do tint(s[k], on and "#9ba8ab" or "#ccd0cf", on and 0.26 or over and 0.10 or 0) end
      ink(b.label, on and "#ffffff" or over and "#ffffff" or "#c5cecf"); if b.icon then tint(b.icon, on and "accent" or over and "#ffffff" or "#9ba8ab") end
      return
    end
    local top, bot, i = "plA", "plB", "btnInk"
    if over then top, bot, i = "plHA", "plHB", "#ffffff" end
    if b.nav == "chip" then top, bot, i = over and "#4a5c6a99" or "#4a5c6a59", over and "#35495899" or "#25374573", over and "#ffffff" or "#b4bfc2"
    elseif kind == "plate" then top, bot, i = "plateA", "plateB", "plateInk"
    elseif kind == "ribbon" then top, bot, i = "ribA", "ribB", "ribInk"
    elseif kind == "green" then top, bot, i = "#6fae88", "#447a5d", "#ffffff"
    elseif kind == "red" then top, bot, i = "#c4705f", "#8a4438", "#ffffff" end
    nineShade(s, 0, s.px, b:GetHeight(), top, bot)
    ink(b.label, i)
  end }


-- Thème « Compagnon » : tout du Moderne (formes, polices, couleurs), sauf la disposition : les onglets restent en haut, sous le grand titre
for _, k in ipairs({ "panel", "makeButton", "button", "font", "esc", "c", "tune" }) do THEMES.site[k] = THEMES.moderne[k] end

-- Images du jeu pour la bannière : rien n'est embarqué dans l'addon, le client les a déjà.
-- L'illustration de l'onglet de talents de la spé ; pour les raids, celle du journal de donjons si le client en a un.
local TALENT_ART = { arms = "WarriorArms", fury = "WarriorFury", prot = "WarriorProtection", hpal = "PaladinHoly", shock = "PaladinHoly", ppal = "PaladinProtection", ret = "PaladinCombat",
  bm = "HunterBeastMastery", mm = "HunterMarksmanship", sv = "HunterSurvival", assa = "RogueAssassination", combat = "RogueCombat", sub = "RogueSubtlety", disc = "PriestDiscipline", hpri = "PriestHoly", spri = "PriestShadow",
  elem = "ShamanElementalCombat", enh = "ShamanEnhancement", resto = "ShamanRestoration", arc = "MageArcane", fire = "MageFire", frost = "MageFrost", aff = "WarlockCurses", demo = "WarlockSummoning", destro = "WarlockDestruction",
  bal = "DruidBalance", cat = "DruidFeralCombat", bear = "DruidFeralCombat", rdru = "DruidRestoration" }
local journal
local function raidArt(name)
  if not journal then
    journal = {}
    pcall(function()
      for tier = 1, math.min(4, EJ_GetNumTiers and EJ_GetNumTiers() or 1) do
        if EJ_SelectTier then EJ_SelectTier(tier) end
        for i = 1, 40 do
          local id, n, _, bg, _, lore = EJ_GetInstanceByIndex(i, true); if not id then break end
          if n then journal[n] = lore or bg end
        end
      end
    end)
  end
  return name and journal[name]
end
CF.THEMES = { "moderne", "classique", "site" }
function CF.themeName(id) return Tr(THEMES[id].name) end
function CF.theme() return T.id end
T = THEMES.site

-- Bouton. kind : "plate" (action principale, onglet ouvert), "ribbon" (choix en cours), "dark" (le reste), "green", "red".
local function dressButton(b, over)
  over = over or false
  local h = b:GetHeight()
  if b.skin == skin and b.worn == b.kind and b.over == over and b.tall == h and b.wornIcon == b.icon then return end   -- déjà habillé ainsi
  b.skin, b.worn, b.over, b.tall, b.wornIcon = skin, b.kind, over, h, b.icon
  local s = series(b, T.id, function() return T.makeButton(b) end)
  T.button(b, s, b.kind, over)
end
local function skinButton(parent, w, h, label, onClick, size, font, tab, nav)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h); b.tab = tab or false; b.nav = nav or false; b.icon = false; buttons[b] = true
  b.label = text(b, size or 12, C.ink, font or FONT); b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER"); b.label:SetText(label or "")
  function b:SetLabel(t) self.label:SetText(t) end
  function b:Style(kind) self.kind = kind; dressButton(self) end
  b:SetScript("OnEnter", function(self) if self.kind == "dark" then dressButton(self, true) end; if self.tip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.tip, 1, 1, 1, true); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function(self) dressButton(self); GameTooltip_Hide() end)
  b:SetScript("OnClick", onClick)
  b:Style("dark")
  return b
end
-- croix de fermeture : celle du jeu en thème classique, sinon media/croix. Le caractère « × » ne sert que si l'image n'est pas encore
-- connue du jeu (mise à jour sans relancer) : selon la police, il pouvait rester invisible alors que le bouton marchait.
local function dressClose(b)
  local on = T.id == "classique"
  if on and not b.tex then b.tex = game(b, "ARTWORK", 0, "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"); b.tex:SetPoint("CENTER"); b.tex:SetSize(30, 30) end
  if b.tex then if on then b.tex:Show() else b.tex:Hide() end end
  if on or not b.ok then b.im:Hide() else b.im:Show() end
  b.x:SetText((on or b.ok) and "" or "×")
end
local function closeSkin(b, size)
  b.tex = false
  b.x = text(b, size, C.muted); b.x:SetPoint("CENTER")
  b.im = b:CreateTexture(nil, "OVERLAY"); b.ok = b.im:SetTexture(MEDIA .. "croix") ~= false and (not b.im.GetTexture or b.im:GetTexture() ~= nil); b.im:SetPoint("CENTER"); b.im:SetSize(size + 4, size + 4); tint(b.im, "ink")
  -- au-dessus de tout ce que contient la fenêtre
  local l = b.GetFrameLevel and b:GetFrameLevel(); if type(l) == "number" then b:SetFrameLevel(l + 12) end
  closes[b] = true; dressClose(b)
  local function light(c) return function(s) ink(s.x, c); tint(s.im, c) end end
  b:SetScript("OnEnter", light("accent")); b:SetScript("OnLeave", light("ink"))
end

-- Échap ferme la fenêtre (pas celle du butin, qui sert pendant qu'on distribue)
function CF.escape(name) if name and name ~= "CompagnonForeverLoot" and not tContains(UISpecialFrames, name) then tinsert(UISpecialFrames, name) end end
-- Fenêtre habillée : fond, cadre, bandeau de titre, bouton fermer.
local function window(name, w, h, title, sub)
  local f = CreateFrame("Frame", name, UIParent)
  CF.escape(name)
  f:SetSize(w, h); f:SetFrameStrata("HIGH"); f:SetClampedToScreen(true); f:SetToplevel(true)
  f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  panel(f, sub and "main" or "window")
  local head = CreateFrame("Frame", nil, f); head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(sub and 74 or 34)
  panel(head, "title")
  local lx = 14
  if sub then
    -- titre principal : celui du site, avec son ornement (texture faite par tools/addon_title.py) ; en toutes lettres dans les autres thèmes
    f.title = head:CreateTexture(nil, "OVERLAY"); f.title:SetTexture(MEDIA .. "title"); f.title:SetTexCoord(0, 1, 0.2, 0.8); f.title:SetSize(216, 65); f.title:SetPoint("CENTER", 0, 0)
    f.sub = text(head, 10, C.muted); f.sub:SetPoint("LEFT", lx, 10); f.sub:SetText(sub)
  else
    f.title = text(head, 15, C.gold, TITLE7); f.title:SetPoint("TOPLEFT", lx, -9); f.title:SetText(up(title))
  end
  local close = CreateFrame("Button", nil, head); close:SetSize(24, 24); close:SetPoint("TOPRIGHT", -6, sub and -25 or -5)
  closeSkin(close, 18); f.close = close
  close:SetScript("OnClick", function() f:Hide() end)
  f.head = head
  return f
end

-- Carte (bloc du site) : fond sombre, cadre, titre.
local function card(parent, title)
  local c = CreateFrame("Frame", nil, parent)
  panel(c, "card")
  if title then c.title = text(c, 11, C.gold, TITLE7); c.title:SetPoint("TOPLEFT", 10, -9); c.title:SetText(up(title)) end
  return c
end

-- Changer de thème : tout ce qui est déjà dessiné est repeint
function CF.setTheme(id, quiet, keep)   -- keep : appliquer sans enregistrer comme choix du joueur
  if not THEMES[id] then return end
  T = THEMES[id]; if T.tune then T.tune(T.c) end; rgb, skin = {}, skin + 1; if CF.db and not keep then CF.db.theme = id end
  for f in pairs(panels) do dressPanel(f) end
  for b in pairs(buttons) do dressButton(b) end
  for b in pairs(closes) do dressClose(b) end
  for t, p in pairs(painted) do paint(t, p) end
  for t, p in pairs(tinted) do retint(t, p) end
  for fs, h in pairs(inked) do local r, g, b = hex(h); fs:SetTextColor(r, g, b) end
  for fs, r in pairs(fonts) do applyFont(fs, r) end
  for fs, t in pairs(raws) do fs:SetText(t); settle(fs) end
  if CF._layout then CF._layout() end
  if not quiet then if CF.refresh then CF.refresh() end; if CF.guildUI and CF.guildUI.changed then CF.guildUI.changed() end end
end

-------------------------------------------------------------------------------
-- Fenêtre des liens (un addon ne peut pas ouvrir de navigateur : adresse à copier)
-------------------------------------------------------------------------------
local urlFrame
function CF.showURL(url, what)
  if not urlFrame then
    urlFrame = window("CompagnonForeverURL", 480, 124, Tr"Ouvrir sur le site")
    urlFrame:SetFrameStrata("DIALOG"); urlFrame:SetPoint("CENTER", 0, 160)
    urlFrame.what = text(urlFrame, 12, C.ink); urlFrame.what:SetPoint("TOPLEFT", 16, -46)
    local box = CreateFrame("Frame", nil, urlFrame); box:SetPoint("TOPLEFT", 14, -66); box:SetPoint("TOPRIGHT", -14, -66); box:SetHeight(26)
    panel(box, "input")
    local eb = CreateFrame("EditBox", nil, box); eb:SetPoint("TOPLEFT", 8, -2); eb:SetPoint("BOTTOMRIGHT", -8, 2)
    setFont(eb, "body", 12); ink(eb, C.tealL); eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() urlFrame:Hide() end)
    eb:SetScript("OnEnterPressed", function() urlFrame:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.url); self:HighlightText() end end)
    eb:SetScript("OnKeyUp", function(_, key) if IsControlKeyDown() and (key == "C" or key == "X") then urlFrame.hint:SetText(GREEN .. Tr"Copié !|r Collez l'adresse dans votre navigateur.") ; C_Timer.After(1.2, function() urlFrame:Hide() end) end end)
    urlFrame.eb = eb
    urlFrame.hint = text(urlFrame, 11, C.muted); urlFrame.hint:SetPoint("TOPLEFT", 16, -100)
  end
  urlFrame.what:SetText(what or Tr"Adresse de la page")
  urlFrame.hint:SetText(Tr"Ctrl+C pour copier, puis collez l'adresse dans votre navigateur.")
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
    panel(box, "input")
    local sc = CreateFrame("ScrollFrame", "CompagnonForeverTextScroll", box, "UIPanelScrollFrameTemplate")
    sc:SetPoint("TOPLEFT", 8, -6); sc:SetPoint("BOTTOMRIGHT", -28, 6)
    local eb = CreateFrame("EditBox", nil, sc); eb:SetMultiLine(true); eb:SetWidth(490); eb:SetAutoFocus(false)
    setFont(eb, "body", 11); ink(eb, C.ink)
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
local main, tabs, navs, pages = nil, {}, {}, {}
CF._dup = {}   -- titres de page que le thème Moderne affiche déjà en haut : { titre, sous-titre, x, y, y sans titre }
local W, H = 860, 742

-- Disposition de la feuille, comme sur le site : colonne gauche et colonne droite.
local LEFT = { "head", "neck", "shoulder", "back", "chest", "wrist", "weapon", "offhand", "last" }
local RIGHT = { "hands", "waist", "legs", "feet", "ring1", "ring2", "trinket1", "trinket2" }
local LABEL = CF.late{}
for _, s in ipairs(D.slots) do LABEL[s[1]] = s[2] end

local SLOTS = {}
local function slotCard(parent, right)
  local s = CreateFrame("Button", nil, parent)
  s:SetSize(300, 50); s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  panel(s, "slot")   -- fond de ligne, dessiné par le thème Moderne seulement
  s.hl = s:CreateTexture(nil, "BACKGROUND", nil, 1); s.hl:SetAllPoints(); solid(s.hl, C.tileH); s.hl:SetAlpha(0)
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
      -- qui sait poser l'enchantement conseillé, dans la guilde
      local en = CF.craft and CF.craft.spellOf(self.enchE); local l = en and CF.craft.who(en) or {}
      GameTooltip:AddLine(" "); if self.enchE then GameTooltip:AddLine(GREEN .. Tr"Enchantement conseillé : " .. self.enchE[1] .. "|r", 1, 1, 1, true) end
      if #l > 0 then GameTooltip:AddLine(Tr"Dans la guilde : " .. CF.craft.namesText(l), 1, 1, 1, true) end GameTooltip:AddLine(MUTED .. Tr"Clic : choisir une autre pièce · Clic droit : marquer comme obtenue · Maj+clic : lien dans la discussion|r", 1, 1, 1, true); GameTooltip:Show()
    elseif self.slotReal then
      GameTooltip:SetOwner(self, right and "ANCHOR_LEFT" or "ANCHOR_RIGHT"); GameTooltip:AddLine(MUTED .. Tr"Clic : choisir une pièce|r"); GameTooltip:Show()
    end
  end)
  s:SetScript("OnLeave", function(self) self.hl:SetAlpha(0); GameTooltip_Hide() end)
  s:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then if self.itemId then CF.toggleManual(self.itemId) end
    elseif IsModifiedClick("CHATLINK") then if self.itemId then local _, link = CF.GetItemInfo(self.itemId); if link then CF.insertLink(link) end end
    elseif CF.openPicker then CF.openPicker(self, right) end
  end)
  return s
end

-- Menu déroulant des listes
local menu
local function openListMenu(anchor)
  if not menu then
    menu = CreateFrame("Frame", nil, main); menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetWidth(330)
    panel(menu, "pop"); menu.items = {}; menu:Hide()
  end
  if menu:IsShown() then menu:Hide(); return end
  local ls = CF.listsFor(CF.spec(), CF.tier())
  for i, p in ipairs(ls) do
    local it = menu.items[i]
    if not it then
      it = CreateFrame("Button", nil, menu); it:SetSize(322, 34); it:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 35)
      it.hl = it:CreateTexture(nil, "BACKGROUND"); it.hl:SetAllPoints(); solid(it.hl, C.tileH); it.hl:SetAlpha(0)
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
        r.icon:SetTexture("Interface\\Buttons\\UI-RefreshButton"); r.name:SetText(GOLD .. Tr"Revenir au choix de la liste|r")
        r.src:SetText(MUTED .. (x.id and CF.itemName(x.id) or "") .. "|r"); r.d:SetText("")
      else
        r.icon:SetTexture(CF.itemIcon(x.id))
        local q = CF.itemQuality(x.id)
        local own = CF.ownState(x.id)
        r.name:SetText("|cff" .. (QUALITY[q] or "ffffff") .. CF.itemName(x.id) .. "|r" .. (own and (" " .. CHECK) or ""))
        r.src:SetText(MUTED .. (x.worn and Tr"Portée · " or "") .. CF.itemSource(x.id) .. "|r")
        if x.cur then r.d:SetText(GOLD .. Tr"choisie|r")
        else r.d:SetText((x.d >= 0.05 and GREEN or (x.d <= -0.05 and "|cffff8a57" or MUTED)) .. pct(x.d) .. "|r") end
      end
      r.hl:SetAlpha(x.cur and 0.6 or 0); r.cur = x.cur == true
      r:Show()
    else r:Hide() end
  end
  local n = #P.items
  P.more:SetText(n > PROWS and (MUTED .. (P.off + 1) .. "-" .. math.min(n, P.off + PROWS) .. Tr" sur " .. n .. Tr" · molette pour faire défiler|r") or "")
end
function CF.openPicker(card, right)
  local slot = card.slotReal; if not slot then return end
  if menu then menu:Hide() end
  if not picker then
    picker = CreateFrame("Frame", "CompagnonForeverPicker", main); picker:SetFrameStrata("FULLSCREEN_DIALOG"); picker:SetWidth(380)
    picker:SetClampedToScreen(true); picker:EnableMouse(true); picker:EnableMouseWheel(true)
    panel(picker, "pop")
    picker.title = text(picker, 12, C.gold, TITLE7); picker.title:SetPoint("TOPLEFT", 10, -9)
    picker.sub = text(picker, 10, C.muted); picker.sub:SetPoint("TOPLEFT", 10, -26); picker.sub:SetWidth(330); picker.sub:SetJustifyH("LEFT")
    local close = CreateFrame("Button", nil, picker); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
    closeSkin(close, 16)
    close:SetScript("OnClick", function() picker:Hide() end)
    picker.rows = {}
    for i = 1, PROWS do
      local r = CreateFrame("Button", nil, picker); r:SetSize(368, 32); r:SetPoint("TOPLEFT", 6, -44 - (i - 1) * 33)
      r.hl = r:CreateTexture(nil, "BACKGROUND"); r.hl:SetAllPoints(); solid(r.hl, C.tileH); r.hl:SetAlpha(0)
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
  picker.title:SetText(up(Tr"Choisir : " .. (LABEL[slot] or slot)))
  picker.sub:SetText(Tr"Classées selon les poids des stats de " .. CF.specShort(spec) .. Tr" et le cap de toucher. L'écart compare chaque pièce à celle de la liste.")
  local n = math.min(PROWS, #items)
  picker:SetHeight(44 + n * 33 + 24)
  picker:ClearAllPoints()
  if right then picker:SetPoint("TOPRIGHT", card, "TOPLEFT", -4, 0) else picker:SetPoint("TOPLEFT", card, "TOPRIGHT", 4, 0) end
  pickerFill(); picker:Show()
end

local function buildMine(p)
  -- ligne 1 : spés de la classe (segment comme le sélecteur de phase du site), phase à droite
  p.specLbl = text(p, 10, C.muted); p.specLbl:SetPoint("TOPLEFT", 14, -16); p.specLbl:SetText(up(Tr"Spé"))
  p.specBtns = {}
  local specs = (D.classes[CF.classToken()] or {}).specs or {}
  for i, sp in ipairs(specs) do
    local b = skinButton(p, 118, 26, D.specs[sp].n, function() CF.setSpec(sp) end, 12, TITLE7)
    b:SetPoint("TOPLEFT", 46 + (i - 1) * 119, -8); b.spec = sp; p.specBtns[i] = b
  end
  p.phaseLbl = text(p, 10, C.muted); p.phaseLbl:SetPoint("TOPRIGHT", -232, -16); p.phaseLbl:SetText(up(Tr"Phase de BiS"))
  p.pre = skinButton(p, 104, 26, Tr"Pré-raid", function() CF.setTier("pre") end, 12, TITLE7); p.pre:SetPoint("TOPRIGHT", -119, -8)
  p.raid = skinButton(p, 104, 26, Tr"Phase 1", function() CF.setTier("raid") end, 12, TITLE7); p.raid:SetPoint("TOPRIGHT", -14, -8)
  -- ligne 2 : liste (menu déroulant)
  p.listBtn = CreateFrame("Button", nil, p); p.listBtn:SetSize(380, 28); p.listBtn:SetPoint("TOPLEFT", 14, -44)
  panel(p.listBtn, "field"); p.listBtn.hl = fill(p.listBtn, C.glow, nil, "BORDER"); p.listBtn.hl:SetAlpha(0)
  p.listBtn.k = text(p.listBtn, 10, C.muted); p.listBtn.k:SetPoint("LEFT", 10, 0); p.listBtn.k:SetText(up(Tr"Liste"))
  p.listBtn.v = text(p.listBtn, 12, C.ink); p.listBtn.v:SetPoint("LEFT", 54, 0); p.listBtn.v:SetWidth(300)
  p.listBtn.arrow = text(p.listBtn, 12, C.bronzeL); p.listBtn.arrow:SetPoint("RIGHT", -10, 0); p.listBtn.arrow:SetText(DOWN)
  p.listBtn:SetScript("OnEnter", function(self) self.hl:SetAlpha(1) end)
  p.listBtn:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) end)
  p.listBtn:SetScript("OnClick", function(self) openListMenu(self) end)
  p.phaseSub = text(p, 11, C.muted); p.phaseSub:SetPoint("TOPRIGHT", -16, -53); p.phaseSub:SetJustifyH("RIGHT")
  p.statsBtn = skinButton(p, 150, 28, Tr"Stats de la liste", function() CF.db.statsHidden = not CF.db.statsHidden; CF.refresh() end, 11, TITLE7)
  p.statsBtn:SetPoint("LEFT", p.listBtn, "RIGHT", 10, 0)
  -- la feuille : deux colonnes de pièces et une colonne centrale
  local doll = CreateFrame("Frame", nil, p); doll:SetPoint("TOPLEFT", 10, -80); doll:SetPoint("BOTTOMRIGHT", -10, 10)
  panel(doll, "doll")
  for i, id in ipairs(LEFT) do local s = slotCard(doll, false); s:SetPoint("TOPLEFT", 8, -18 - (i - 1) * 56); s.slotId = id; SLOTS[#SLOTS + 1] = s end
  for i, id in ipairs(RIGHT) do local s = slotCard(doll, true); s:SetPoint("TOPRIGHT", -8, -18 - (i - 1) * 56); s.slotId = id; SLOTS[#SLOTS + 1] = s end
  -- colonne centrale : progression et liens
  local mid = card(doll, Tr"Progression"); mid:SetPoint("TOP", 0, -18); mid:SetSize(196, 150)
  p.count = text(mid, 26, C.ink, TITLE); p.count:SetPoint("TOPLEFT", 10, -26)
  p.countSub = text(mid, 11, C.muted); p.countSub:SetPoint("TOPLEFT", 10, -58)
  local bar = CreateFrame("Frame", nil, mid); bar:SetPoint("TOPLEFT", 10, -78); bar:SetSize(176, 10)
  panel(bar, "bar")
  p.barFill = bar:CreateTexture(nil, "ARTWORK"); p.barFill:SetPoint("TOPLEFT", 1, -1); p.barFill:SetHeight(8); gradient(p.barFill, C.tealL, C.teal)
  p.missing = text(mid, 11, C.ink); p.missing:SetPoint("TOPLEFT", 10, -98); p.missing:SetWidth(176); p.missing:SetWordWrap(true)
  local todo = card(doll, Tr"À obtenir"); todo:SetPoint("TOP", mid, "BOTTOM", 0, -10); todo:SetSize(196, 204)
  p.todo = {}
  for i = 1, 9 do
    local fs = text(todo, 11, C.ink); fs:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 19); fs:SetWidth(176)
    p.todo[i] = fs
  end
  local legend = card(doll); legend:SetPoint("TOP", todo, "BOTTOM", 0, -10); legend:SetSize(196, 124)
  local lg = text(legend, 10, C.muted); lg:SetPoint("TOPLEFT", 10, -10); lg:SetWidth(176); lg:SetWordWrap(true); lg:SetSpacing(3)
  lg:SetText(CHECK .. Tr" portée, dans vos sacs ou à la banque. |cff1eff00Vert|r : enchantement conseillé.\nClic : choisir une autre pièce.\nClic droit : marquer obtenue.\nMaj+clic : lier dans la discussion.\n|cff9db3aeDonnées du site du " .. D.version:gsub("^(%d+)-(%d+)-(%d+).*$", CF.english and "%1-%2-%3" or "%3/%2/%1") .. ".|r")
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
  p.phaseSub:SetText(tier == "raid" and Tr"Sommet d'Hyjal, Profondeurs des Saisons, Onyxia" or Tr"Donjons, artisanat, quêtes, réputations")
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
    if picks[slot] then tag = GOLD .. Tr"  ·  choix perso|r"
    elseif info[slot] then tag = GOLD .. Tr"  ·  n°" .. info[slot].rank .. "  " .. pct(info[slot].gain) .. "|r"
    elseif list == "m" and id and worn[slot] == id then tag = GREEN .. Tr"  ·  portée, à garder|r" end
    s.lbl:SetText(up(LABEL[slot] or slot) .. tag)
    if id then
      s.icon:SetTexture(CF.itemIcon(id)); s.icon:SetDesaturated(false); s.icon:SetAlpha(1)
      local q = CF.itemQuality(id); setQuality(s, q)
      s.name:SetText("|cff" .. (QUALITY[q] or "ffffff") .. CF.itemName(id) .. "|r")
      s.src:SetText(CF.itemSource(id))
      local e = CF.enchant(spec, slot, two)
      s.enchE = e; s.ench:SetText(e and (Tr"Enchanté : " .. e[1]) or "")
      local st = CF.ownState(id)
      if st then s.done:Show() else s.done:Hide(); left[#left + 1] = id end
      s.name:SetAlpha(1)
    else
      s.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot"); s.icon:SetAlpha(0.5); s.qedge:color(C.edge)
      s.name:SetText(MUTED .. (slot == "offhand" and two and Tr"Libre avec une arme à deux mains" or Tr"Aucune pièce dans cette liste") .. "|r")
      s.src:SetText(""); s.enchE = nil; s.ench:SetText(""); s.done:Hide()
    end
    end)
    if not ok and not CF.warned then CF.warned = true; print(GOLD .. Tr"Compagnon Forever|r : erreur d'affichage (" .. tostring(err) .. Tr"). Envoyez ce message pour correction.") end
  end
  -- liste « pour mon personnage » : les pièces qui rapportent le plus d'abord
  local gainOf = {}
  for slot, x in pairs(info) do if type(x) == "table" and x.rank and sel[slot] then gainOf[sel[slot]] = x end end
  if list == "m" then table.sort(left, function(a, b) return (gainOf[a] and gainOf[a].rank or 99) < (gainOf[b] and gainOf[b].rank or 99) end) end
  for i, fs in ipairs(p.todo) do
    local id = left[i]
    fs:SetWordWrap(false)
    if i == 9 and #left > 9 then fs:SetText(MUTED .. Tr"et " .. (#left - 8) .. Tr" autres...|r")
    elseif id then fs:SetText((gainOf[id] and (GOLD .. pct(gainOf[id].gain) .. "|r ") or "") .. "|cff" .. (QUALITY[CF.itemQuality(id)] or "ffffff") .. CF.itemName(id) .. "|r")
    elseif i == 1 then fs:SetText(GREEN .. Tr"Rien : liste complète !|r") else fs:SetText("") end
  end
  local have, n = CF.myProgress()
  p.count:SetText(have .. " / " .. n)
  p.countSub:SetText(Tr"pièces obtenues")
  p.barFill:SetWidth(math.max(1, 174 * (n > 0 and have / n or 0)))
  local miss = n - have
  p.missing:SetText(miss == 0 and (GREEN .. Tr"Liste complète, bravo !|r") or (Tr"Encore " .. GOLD .. miss .. Tr"|r pièce" .. (miss > 1 and "s" or "") .. Tr" à obtenir pour " .. CF.specShort(spec) .. "."))
end

-- Onglet Talents : les trois arbres comme dans le jeu, et le prochain talent à prendre pour suivre le build conseillé.
-- États : "ok" (pris comme conseillé), "todo" (à prendre), "bad" (point hors du build), "off" (rien à faire).
local TS, TX, TY = 38, 60, 58   -- icône, pas des colonnes, pas des rangées
local function talTip(self)
  local x = self.x; if not x then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(x.n, 1, 1, 1)
  if x.want > 0 then GameTooltip:AddLine(Tr"Conseillé : " .. x.want .. (x.want < x.max and (Tr" (sur " .. x.max .. Tr" possibles)") or "") .. Tr" · vous : " .. x.have, 0.95, 0.8, 0.5)
  elseif x.have > 0 then GameTooltip:AddLine(Tr"Pas dans ce build · vous : " .. x.have, 1, 0.55, 0.45) else GameTooltip:AddLine(Tr"Pas dans ce build", 0.6, 0.6, 0.6) end
  if x.d ~= "" then GameTooltip:AddLine((x.max > 1 and (Tr"Rang " .. x.max .. Tr" : ") or "") .. x.d, 1, 0.82, 0, true) end
  if x.st == "todo" then GameTooltip:AddLine(Tr"À prendre : encore " .. (x.want - x.have) .. Tr" point" .. (x.want - x.have > 1 and "s" or "") .. ".", 0.5, 0.9, 0.6, true)
  elseif x.st == "bad" then GameTooltip:AddLine(Tr"Pour récupérer ces points : le maître de votre classe, en ville.", 1, 0.55, 0.45, true) end
  GameTooltip:Show()
end
local function talCell(c)
  local b = CreateFrame("Button", nil, c); b:SetSize(TS, TS)
  b.glow = b:CreateTexture(nil, "BACKGROUND"); b.glow:SetPoint("TOPLEFT", -4, 4); b.glow:SetPoint("BOTTOMRIGHT", 4, -4); solid(b.glow, "talWant")
  b.back = b:CreateTexture(nil, "BACKGROUND", nil, 1); b.back:SetPoint("TOPLEFT", -2, 2); b.back:SetPoint("BOTTOMRIGHT", 2, -2); solid(b.back, "#000000")
  b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 2); b.edge:SetPoint("TOPLEFT", -2, 2); b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints()
  b.tag = b:CreateTexture(nil, "ARTWORK", nil, 3); b.tag:SetSize(26, 14); b.tag:SetPoint("BOTTOMRIGHT", 5, -5); solid(b.tag, "#000000", 0.88)
  b.n = text(b, 11, "#ffffff"); b.n:SetPoint("CENTER", b.tag, "CENTER"); b.n:SetJustifyH("CENTER")
  b:SetScript("OnEnter", talTip); b:SetScript("OnLeave", GameTooltip_Hide)
  return b
end
local function talIcon(tex, cls, k, game)
  if game then tex:SetTexture(game); tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  else local x, y = k % 10, math.floor(k / 10); tex:SetTexture(MEDIA .. "talents_" .. string.lower(cls)); tex:SetTexCoord((x * 32 + 1) / 512, (x * 32 + 31) / 512, (y * 32 + 1) / 256, (y * 32 + 31) / 256) end
end
local function buildTal(p)
  p.title = text(p, 15, C.gold, TITLE7); p.title:SetPoint("TOPLEFT", 14, -8)
  p.sub = text(p, 10, C.muted); p.sub:SetPoint("TOPLEFT", 14, -29)
  p.buildBtns = {}
  for i = 1, 3 do local b = skinButton(p, 150, 26, "", function() p.sel = i; CF.char.talB = CF.char.talB or {}; CF.char.talB[p.spec] = i; CF.refresh() end, 11, TITLE7); b:SetPoint("TOPRIGHT", -10 - (3 - i) * 154, -10); p.buildBtns[i] = b end
  -- ce qu'il faut faire maintenant
  local g = card(p); g:SetPoint("TOPLEFT", 10, -48); g:SetPoint("TOPRIGHT", -10, -48); g:SetHeight(54); p.go = g
  g.icon = g:CreateTexture(nil, "ARTWORK"); g.icon:SetSize(38, 38); g.icon:SetPoint("LEFT", 9, 0)
  g.t = text(g, 15, C.ink); g.t:SetPoint("TOPLEFT", 58, -9); g.t:SetWidth(560)
  g.s = text(g, 11, C.muted); g.s:SetPoint("TOPLEFT", 58, -31); g.s:SetWidth(640)
  g.n = text(g, 20, C.gold, TITLE); g.n:SetPoint("TOPRIGHT", -14, -8); g.n:SetJustifyH("RIGHT")
  g.k = text(g, 10, C.muted); g.k:SetPoint("TOPRIGHT", -14, -34); g.k:SetJustifyH("RIGHT")
  p.trees = {}
  for t = 1, 3 do
    local c = card(p); c:SetPoint("TOPLEFT", 10 + (t - 1) * 281.5, -110); c:SetSize(273, 452)
    c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetSize(20, 20); c.icon:SetPoint("TOPLEFT", 10, -9)
    c.name = text(c, 13, C.gold, TITLE7); c.name:SetPoint("TOPLEFT", 37, -12)
    c.pts = text(c, 12, C.ink); c.pts:SetPoint("TOPRIGHT", -11, -12); c.pts:SetJustifyH("RIGHT")
    c.cells, c.links = {}, {}
    p.trees[t] = c
  end
  -- légende
  p.legend = {}
  for i, x in ipairs({ { "talWant", Tr"à prendre", 14 }, { "green", Tr"pris", 112 }, { "warn", Tr"hors du build", 178 }, { "#5a5c64", Tr"pas utile ici", 292 } }) do
    local q = p:CreateTexture(nil, "ARTWORK"); q:SetSize(12, 12); q:SetPoint("BOTTOMLEFT", x[3], 41); solid(q, x[1])
    local fs = text(p, 11, C.muted); fs:SetPoint("BOTTOMLEFT", x[3] + 18, 41); fs:SetText(x[2]); p.legend[i] = { q, fs }
  end
  p.hint = text(p, 11, C.muted); p.hint:SetPoint("BOTTOMRIGHT", -14, 41); p.hint:SetJustifyH("RIGHT"); p.hint:SetText(Tr"Passez la souris sur un talent pour savoir ce qu'il fait.")
  p.desc = text(p, 11, C.ink); p.desc:SetPoint("BOTTOMLEFT", 14, 5); p.desc:SetWidth(W - 30); p.desc:SetWordWrap(true)
end
-- premier talent du build que l'on peut prendre : l'arbre principal d'abord, de haut en bas, selon les points déjà mis dans l'arbre
local function talNext(L, all, bpts, mpts)
  local order = { 1, 2, 3 }; table.sort(order, function(a, b) if (bpts[a] or 0) ~= (bpts[b] or 0) then return (bpts[a] or 0) > (bpts[b] or 0) end return a < b end)
  local first
  for _, t in ipairs(order) do
    for _, x in ipairs(L[t]) do
      if x.st == "todo" then
        first = first or x
        local need = all[x.req]
        if (mpts[t] or 0) >= 5 * (x.r - 1) and (not need or need.have >= need.max) then return x end
      end
    end
  end
  return first
end
local function refreshTal(p)
  local spec, cls = CF.spec(), CF.classToken(); local sd = D.specs[spec]; local builds = sd and sd.builds or {}
  local names, data = (D.classes[cls] or {}).trees or {}, CompagnonForeverTalents and CompagnonForeverTalents[cls]
  p.title:SetText(up(Tr"Talents conseillés · " .. CF.specShort(spec)))
  if p.spec ~= spec then p.sel = (CF.char.talB or {})[spec] or 1; p.spec = spec end   -- le choix raid ou JcJ est gardé par spé
  if not builds[p.sel] then p.sel = 1 end
  local b = builds[p.sel or 1] or builds[1]; p.cur = b
  local nb = math.min(3, #builds)
  for i, btn in ipairs(p.buildBtns) do
    btn:ClearAllPoints(); btn:SetPoint("TOPRIGHT", -10 - (nb - i) * 154, -10)
    if builds[i] and #builds > 1 then btn:SetLabel(builds[i].n); btn:Style(i == (p.sel or 1) and "ribbon" or "dark"); btn:Show() else btn:Hide() end
  end
  local on = b and data
  for _, c in ipairs(p.trees) do if on then c:Show() else c:Hide() end end
  for _, x in ipairs(p.legend) do for _, o in ipairs(x) do if on then o:Show() else o:Hide() end end end
  if on then p.go:Show(); p.hint:Show() else p.go:Hide(); p.hint:Hide() end
  if not on then
    p.sub:SetText(not b and Tr"Pas de build relevé pour cette spé." or Tr"Relancez le jeu une fois pour finir la mise à jour : les arbres de talents s'afficheront ici."); p.desc:SetText(""); return
  end
  local day = (b.read or D.builds or ""):gsub("^(%d+)-(%d+)-(%d+)$", CF.english and "%1-%2-%3" or "%3/%2/%1")
  p.sub:SetText((b.pvp and Tr"JcJ, champs de bataille" or b.n) .. Tr" · d'après " .. (b.src or "wowtbc.gg") .. (day ~= "" and (b.pvp and Tr", guide du " or Tr", relevé le ") .. day or ""))
  p.desc:SetText(b.d ~= "" and (GOLD .. (b.pvp and Tr"En JcJ : |r" or Tr"Conseil du guide : |r") .. b.d .. ((b.pop or "") ~= "" and ("  " .. GREEN .. b.pop .. "|r") or "")) or "")
  local mine, mpts, byName, icons = CF.myTalents()
  local want = {}; for _, x in ipairs(b.t) do want[x[1] * 100 + x[2] * 10 + x[3]] = x[4] end
  local L, all, tot, good, sum, out, readable = { {}, {}, {} }, {}, 0, 0, 0, 0, false
  for i, d in ipairs(data.t) do
    local t, r, col = d[1], d[2], d[3]
    local x = { t = t, r = r, c = col, max = d[4], ic = d[5], n = d[6], req = d[7], d = d[8], want = want[t * 100 + r * 10 + col] or 0 }
    x.have = (mine[t] and mine[t][r] and mine[t][r][col]) or (byName[t] and byName[t][d[6]]) or 0
    x.game = icons and icons[t] and icons[t][r * 10 + col]
    x.st = x.have > x.want and "bad" or x.want > x.have and "todo" or x.want > 0 and "ok" or "off"
    good = good + math.min(x.have, x.want); sum = sum + x.want; out = out + math.max(0, x.have - x.want)
    if x.have > 0 then readable = true end
    all[i] = x; L[t][#L[t] + 1] = x
  end
  for t = 1, 3 do table.sort(L[t], function(x, y) if x.r ~= y.r then return x.r < y.r end return x.c < y.c end); tot = tot + (mpts[t] or 0) end
  local nxt = talNext(L, all, b.pts, mpts)
  for t = 1, 3 do
    local c = p.trees[t]
    talIcon(c.icon, cls, data.ic[t]); c.name:SetText(up(names[t] or (Tr"Arbre " .. t)))
    local ok = 0; for _, x in ipairs(L[t]) do ok = ok + math.min(x.have, x.want) end
    c.pts:SetText((b.pts[t] or 0) == 0 and (MUTED .. Tr"aucun point ici|r") or (ok .. MUTED .. " / " .. b.pts[t] .. Tr" points|r"))
    local k = 0
    for i, x in ipairs(L[t]) do
      local cell = c.cells[i]; if not cell then cell = talCell(c); c.cells[i] = cell end
      cell.x = x; cell:ClearAllPoints(); cell:SetPoint("TOPLEFT", 27 + (x.c - 1) * TX, -44 - (x.r - 1) * TY)
      talIcon(cell.icon, cls, x.ic, x.game)
      local off = x.st == "off"
      cell.icon:SetDesaturated(off); cell.icon:SetAlpha(off and 0.28 or 1); cell.back:SetAlpha(off and 0.4 or 1)
      solid(cell.edge, x.st == "ok" and "green" or x.st == "bad" and "warn" or x.st == "todo" and "talWant" or "#5a5c64", off and 0.35 or 1)
      if x == nxt then cell.glow:Show(); cell.glow:SetAlpha(0.75) else cell.glow:Hide() end
      if off then cell.tag:Hide(); cell.n:SetText("") else
        cell.tag:Show(); cell.n:SetText((x.st == "ok" and GREEN or x.st == "bad" and "|cffff8a57" or "|cffffffff") .. (x.want == 0 and x.have or (x.have .. "/" .. x.want)) .. "|r") end
      cell:Show()
      -- trait vers le talent requis
      local rq = all[x.req]
      if rq and rq.t == t then
        k = k + 1; local ln = c.links[k]; if not ln then ln = { c:CreateTexture(nil, "BORDER"), c:CreateTexture(nil, "BORDER") }; c.links[k] = ln end
        local x1, x2 = 27 + (rq.c - 1) * TX + TS / 2, 27 + (x.c - 1) * TX + TS / 2
        local y1, y2 = -44 - (rq.r - 1) * TY - TS / 2, -44 - (x.r - 1) * TY
        for _, q in ipairs(ln) do solid(q, x.want > 0 and "talWant" or "#5a5c64", x.want > 0 and 0.7 or 0.4); q:ClearAllPoints(); q:Show() end
        ln[1]:SetPoint("TOPLEFT", c, "TOPLEFT", x2 - 1, y1); ln[1]:SetSize(2, math.max(1, y1 - y2 - (x1 == x2 and 0 or 0)))
        if x1 == x2 then ln[2]:Hide() else ln[2]:SetPoint("TOPLEFT", c, "TOPLEFT", math.min(x1, x2), y1 + 1); ln[2]:SetSize(math.abs(x2 - x1), 2) end
      end
    end
    for i = #L[t] + 1, #c.cells do c.cells[i]:Hide() end
    for i = k + 1, #c.links do c.links[i][1]:Hide(); c.links[i][2]:Hide() end
  end
  -- la phrase du haut
  local g, lvl, free = p.go, (UnitLevel and UnitLevel("player")) or 0, CF.freeTalents()
  g.n:SetText(good .. " / " .. sum); g.k:SetText(Tr"points du build pris")
  local function say(x, a, s2) if x then g.icon:Show(); talIcon(g.icon, cls, x.ic, x.game) else g.icon:Hide() end; g.t:SetText(a); g.s:SetText(s2) end
  if (tot == 0 and lvl >= 11 and free ~= lvl - 9) or (tot > 0 and not readable) then
    say(nxt, Tr"|cffff8a57Vos talents n'ont pas pu être lus.|r", Tr"Les arbres montrent quand même le build conseillé. Pour aider à corriger : tapez /cf talents et envoyez le texte.")
  elseif not nxt then
    say(nil, GREEN .. Tr"Vous suivez ce build à la lettre.|r " .. CHECK, out > 0 and (out .. Tr" point" .. (out > 1 and "s" or "") .. Tr" en plus, hors du build.") or Tr"Rien à changer.")
  else
    local m = nxt.want - nxt.have
    say(nxt, Tr"Prochain talent : " .. GOLD .. nxt.n .. "|r", Tr"Arbre " .. (names[nxt.t] or nxt.t) .. Tr", mettez " .. m .. Tr" point" .. (m > 1 and "s" or "") .. "."
      .. (free and free > 0 and (Tr"  Il vous reste " .. free .. Tr" point" .. (free > 1 and "s" or "") .. ".") or "")
      .. (out > 0 and ("  |cffff8a57" .. out .. Tr" de vos points " .. (out > 1 and Tr"sont" or Tr"est") .. Tr" hors du build.|r") or ""))
  end
  if mpts.lost then g.s:SetText((g.s:GetText() or "") .. "  |cffff8a57" .. mpts.lost .. Tr" point(s) non reconnus : tapez /cf talents et envoyez le texte.|r") end
end

-- Onglet Guilde
local GROWS = {}
local function buildMembers(p)
  local head = CreateFrame("Frame", nil, p); head:SetPoint("TOPLEFT", 10, 0); head:SetPoint("TOPRIGHT", -38, 0); head:SetHeight(24)
  panel(head, "head")
  for _, h in ipairs({ { Tr"Joueur", 10 }, { Tr"Spé 1", 162 }, { Tr"Spé 2", 280 }, { "BiS", 398 }, { Tr"Métiers", 450 }, { Tr"Présence", 570 }, { Tr"Pièces", 632 }, { Tr"Version", 680 }, { Tr"Vu", 740 } }) do
    local fs = text(head, 10, C.headInk); fs:SetPoint("LEFT", h[2], 0); fs:SetText(up(h[1]))
  end
  local sf = CreateFrame("ScrollFrame", nil, p, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 10, -26); sf:SetPoint("BOTTOMRIGHT", -30, 12); p.sf = sf
  local c = CreateFrame("Frame", nil, sf); c:SetSize(W - 50, 10); sf:SetScrollChild(c); p.content = c
  p.empty = text(p, 12, C.muted); p.empty:SetPoint("TOP", 0, -70); p.empty:SetJustifyH("CENTER")
  p.empty:SetWidth(600); p.empty:SetWordWrap(true); p.empty:SetSpacing(4)
end
local function buildGuild(p)
  p.title = text(p, 17, C.gold, TITLE7); p.title:SetPoint("TOPLEFT", 12, -10); p.title:SetWidth(430)
  p.sub = text(p, 11, C.muted); p.sub:SetPoint("TOPLEFT", 12, -37); p.sub:SetWidth(W - 28)
  p.sub:SetText(Tr"Vos spés se choisissent sur votre ligne. Clic sur un joueur : ses Smart SR. Survol : ses pièces BiS manquantes.")
  p.jobs = skinButton(p, 180, 26, Tr"Métiers de la guilde", function() if CF.craft then CF.craft.open() else print(GOLD .. Tr"Compagnon Forever|r : relancez le jeu une fois pour finir la mise à jour.") end end, 12, TITLE7); p.jobs:SetPoint("TOPRIGHT", -12, -5)   -- au-dessus de la phrase (p.sub), qui va jusqu'au bord
  p.jobs.tip = Tr"Qui sait faire quoi : niveaux et recettes de chaque membre, même déconnecté."
  p.only = skinButton(p, 180, 26, Tr"Seulement mon groupe", function() p.onlyGroup = not p.onlyGroup; CF.refresh() end, 12); p.only:SetPoint("TOPRIGHT", -200, -5)
  p.members = CreateFrame("Frame", nil, p); p.members:SetPoint("TOPLEFT", 0, -58); p.members:SetPoint("BOTTOMRIGHT", 0, 0)
  buildMembers(p.members)
end
-- choix de ma spé 1 ou 2
local specMenu
local function openSpecMenu(anchor, n)
  if not specMenu then
    specMenu = CreateFrame("Frame", nil, anchor:GetParent()); specMenu:SetWidth(148); specMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    panel(specMenu, "pop"); specMenu.b = {}; specMenu.st = {}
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
    b.sp = sp; b:SetLabel(sp == "" and Tr"Aucune" or CF.specShort(sp)); b:Style(sp == cur and "ribbon" or "dark"); b:Show()
  end
  for i = #ls + 1, #specMenu.b do specMenu.b[i]:Hide() end
  specMenu:SetHeight(6 + #ls * 26); specMenu:ClearAllPoints(); specMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2); specMenu:Show()
end
local function ago(t) local d = time() - (t or 0); if d < 3600 then return math.max(1, math.floor(d / 60)) .. Tr" min" elseif d < 86400 then return math.floor(d / 3600) .. Tr" h" end return math.floor(d / 86400) .. Tr" j" end
local function refreshMembers(p, m)
  local list = {}
  for who, e in pairs(CF.roster()) do if not p.onlyGroup or CF.inGroup(who) then list[#list + 1] = { who = who, e = e } end end
  local att, nights = {}, 0
  if CF.guild then local l; l, nights = CF.guild.attendance(8); for _, x in ipairs(l) do att[x.name] = x end end
  -- connectés selon le jeu : ceux dont on n'a pas la ligne sont montrés aussi
  local mem, seen, first = CF.guild and CF.guild.members or {}, {}, {}
  for _, x in ipairs(list) do seen[x.who] = x; first[string.match(x.who, "^%S+") or ""] = x end
  local onN, withN = 0, 0
  for who, g in pairs(mem) do
    local x = seen[who] or (not string.find(who, " ", 1, true) and first[who]) or nil
    if x then x.on = g.online or CF.hasHeard(x.who) and mem[who].online
    elseif g.online and (not p.onlyGroup or CF.inGroup(who)) and who ~= CF.me() then list[#list + 1] = { who = who, on = true, g = g } end
  end
  for _, x in ipairs(list) do if x.e and x.e.self then x.on = true end; if x.on then onN = onN + 1; if x.e then withN = withN + 1 end end end
  -- moi, puis les connectés avec l'addon, les connectés sans, et les absents
  local function rank(x) return x.e and x.e.self and 0 or x.on and x.e and 1 or x.on and 2 or 3 end
  for _, x in ipairs(list) do x.p = rank(x) end
  table.sort(list, function(a, b) if a.p ~= b.p then return a.p < b.p end return a.who < b.who end)
  p.sub:SetText((next(mem) and (GREEN .. onN .. Tr" en ligne|r, dont " .. withN .. Tr" avec l'addon.  ") or "") .. Tr"Vos spés se choisissent sur votre ligne. Clic sur un joueur : ses Smart SR.")
  for i, x in ipairs(list) do
    local r = GROWS[i]
    if not r then
      r = CreateFrame("Frame", nil, m.content); r:SetSize(W - 52, 26); r:SetPoint("TOPLEFT", 0, -(i - 1) * 27); r:EnableMouse(true)
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); solid(r.bg, i % 2 == 0 and C.tile or C.tile2)
      r.name = text(r, 12, C.ink); r.name:SetPoint("LEFT", 10, 0); r.name:SetWidth(146)
      r.spec = text(r, 11, C.ink); r.spec:SetPoint("LEFT", 162, 0); r.spec:SetWidth(114)
      r.spec2 = text(r, 11, C.muted); r.spec2:SetPoint("LEFT", 280, 0); r.spec2:SetWidth(114)
      r.b1 = skinButton(r, 114, 20, "", function(self) openSpecMenu(self, 1) end, 11); r.b1:SetPoint("LEFT", 158, 0); r.b1.tip = Tr"Votre spé principale : c'est elle que la guilde voit, avec sa progression BiS. Cliquez pour la changer."
      r.b2 = skinButton(r, 114, 20, "", function(self) openSpecMenu(self, 2) end, 11); r.b2:SetPoint("LEFT", 276, 0); r.b2.tip = Tr"Votre seconde spé, si vous pouvez dépanner dans un autre rôle. Cliquez pour la choisir."
      r.count = text(r, 11, C.ink); r.count:SetPoint("LEFT", 398, 0); r.count:SetWidth(50)
      r.att = text(r, 11, C.ink); r.att:SetPoint("LEFT", 570, 0); r.att:SetWidth(58)
      r.items = text(r, 11, C.ink); r.items:SetPoint("LEFT", 632, 0); r.items:SetWidth(44)
      r.ver = text(r, 11, C.ink); r.ver:SetPoint("LEFT", 680, 0); r.ver:SetWidth(56)
      r.seen = text(r, 11, C.muted); r.seen:SetPoint("LEFT", 740, 0); r.seen:SetWidth(64)
      -- métiers : icône et niveau ; la case ouvre la fenêtre des métiers sur ce joueur
      r.job = CreateFrame("Button", nil, r); r.job:SetSize(118, 24); r.job:SetPoint("LEFT", 448, 0)
      r.job.bg = r.job:CreateTexture(nil, "BACKGROUND", nil, 1); r.job.bg:SetAllPoints(); solid(r.job.bg, C.tileH); r.job.bg:SetAlpha(0)
      r.job.t = text(r.job, 11, C.ink); r.job.t:SetPoint("LEFT", 2, 0); r.job.t:SetWidth(116)
      r.job:SetScript("OnEnter", function(self)
        self.bg:SetAlpha(1); local K = CF.craft; if not K or not r.who then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(Tr"Métiers de " .. CF.short(r.who))
        local l = K.linesOf(r.who)
        for _, x in ipairs(l) do GameTooltip:AddLine(K.LINES[x.line][1] .. " " .. x.r .. (x.m > 0 and (MUTED .. " / " .. x.m .. "|r") or "") .. (x.has and (MUTED .. "  ·  " .. x.n .. Tr" recettes|r") or ""), 1, 1, 1) end
        if #l == 0 then GameTooltip:AddLine(Tr"Pas encore connus : il lui faut la version 0.33 de l'addon.", 1, 1, 1, true) end
        GameTooltip:AddLine(MUTED .. Tr"Clic : voir ses recettes|r", 1, 1, 1); GameTooltip:Show()
      end)
      r.job:SetScript("OnLeave", function(self) self.bg:SetAlpha(0); GameTooltip_Hide() end)
      r.job:SetScript("OnClick", function() if CF.craft and r.who then CF.craft.open({ player = r.who }) end end)
      r:SetScript("OnEnter", function(self)
        solid(self.bg, C.tileH)
        local e = self.e
        if not e then
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(CF.short(self.who))
          GameTooltip:AddLine(Tr"Connecté, mais son addon n'a pas répondu : il ne l'a pas, ou il doit le mettre à jour et relancer le jeu. S'il vient d'arriver, attendez une minute.", 1, 1, 1, true); GameTooltip:Show()
          return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(CF.short(self.who) .. " · " .. CF.specShort(e.spec))
        GameTooltip:AddLine(MUTED .. Tr"Pièces manquantes, liste " .. CF.listName(e.list) .. (e.tier == "raid" and Tr" · phase 1" or Tr" · pré-raid") .. "|r", 1, 1, 1)
        local any
        for _, slot in ipairs(CF.SLOT_ORDER) do local id = e.ids[slot]; if id and not e.own[slot] then any = true; GameTooltip:AddLine("|cff" .. (QUALITY[CF.itemQuality(id)] or "ffffff") .. CF.itemName(id) .. "|r  " .. MUTED .. CF.itemSource(id) .. "|r", 1, 1, 1) end end
        if not any then GameTooltip:AddLine(GREEN .. Tr"Liste complète|r") end
        GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. Tr"Clic : voir sa liste Smart SR|r", 1, 1, 1)
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function(self) solid(self.bg, self.i % 2 == 0 and C.tile or C.tile2); GameTooltip_Hide() end)
      r:SetScript("OnMouseUp", function(self) if self.who and CF.guildUI then CF.guildUI.openBoard({ player = self.who }) end end)
      GROWS[i] = r
    end
    r.i = i
    local have, n = 0, 0
    r:SetAlpha(x.on and 1 or 0.78)
    if not x.e then
      local col = RAID_CLASS_COLORS and x.g.cls and RAID_CLASS_COLORS[x.g.cls]
      r.who, r.e = x.who, nil; r.b1:Hide(); r.b2:Hide()
      r.name:SetText((col and col.colorStr and ("|c" .. col.colorStr) or "|cffffffff") .. CF.short(x.who) .. "|r")
      r.spec:SetText(MUTED .. Tr"addon non détecté|r"); r.spec2:SetText(""); r.count:SetText(MUTED .. "-|r"); r.ver:SetText(MUTED .. "-|r"); r.seen:SetText(GREEN .. Tr"en ligne|r")
    else
    for slot in pairs(x.e.ids) do n = n + 1; if x.e.own[slot] then have = have + 1 end end
    r.who, r.e = x.who, x.e
    r.name:SetText(CF.classColor(x.e.spec) .. CF.short(x.who) .. "|r" .. (x.e.self and (MUTED .. Tr"  (vous)|r") or ""))
    if x.e.self then
      r.b1:SetLabel(CF.specShort(CF.mainSpec()) .. DOWN); r.b2:SetLabel((CF.offSpec() and CF.specShort(CF.offSpec()) or Tr"Choisir") .. DOWN)
      r.b1:Show(); r.b2:Show(); r.spec:SetText(""); r.spec2:SetText("")
    else
      r.b1:Hide(); r.b2:Hide(); r.spec:SetText(CF.specShort(x.e.spec)); r.spec2:SetText(x.e.s2 and CF.specShort(x.e.s2) or "-")
    end
    r.count:SetText((n > 0 and have == n and GREEN or "") .. have .. " / " .. n .. (n > 0 and have == n and "|r" or ""))
    -- version de l'addon : orange si elle est plus ancienne que la plus récente connue
    local v = x.e.self and CF.VERSION or (x.e.prep and x.e.prep.ver)
    r.ver:SetText(not v and (MUTED .. "?|r") or ((CF.newer(CF.update() or CF.VERSION, v) and "|cffff8a57" or GREEN) .. v .. "|r"))
    r.seen:SetText(x.on and (GREEN .. Tr"en ligne|r") or ago(x.e.t))
    end
    r.job.t:SetText(CF.craft and CF.craft.brief(x.who) or (MUTED .. "-|r"))
    local a = att[CF.short(x.who)]
    r.att:SetText(nights == 0 and (MUTED .. "-|r") or ((a and a.n or 0) .. " / " .. nights))
    r.items:SetText(a and (((a.items == 0 and a.n >= 3) and GOLD or "") .. a.items .. ((a.items == 0 and a.n >= 3) and "|r" or "")) or (MUTED .. "0|r"))
    r:Show()
  end
  for i = #list + 1, #GROWS do GROWS[i]:Hide() end
  m.content:SetHeight(math.max(10, #list * 27))
  local bar = m.sf and rawget(m.sf, "ScrollBar")
  if type(bar) == "table" and bar.SetShown then pcall(bar.SetShown, bar, #list * 27 > 480) end
  if #list <= 1 then
    m.empty:SetText(p.onlyGroup and Tr"Personne de votre groupe n'a l'addon pour l'instant." or not IsInGuild() and Tr"Vous n'êtes pas dans une guilde."
      or Tr"Aucun autre membre connecté pour l'instant.")
    m.empty:Show()
  else m.empty:Hide() end
end
local function refreshGuild(p)
  p.title:SetText(GetGuildInfo("player") or Tr"Sans guilde")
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
local ROLE_FR = CF.late{ tank = "Tank", heal = "Soins", dps = "DPS" }
-- zone de texte qui défile à la molette
local function scrollText(parent, w, h)
  local sf = CreateFrame("ScrollFrame", nil, parent); sf:SetSize(w, h); sf:EnableMouseWheel(true)
  local c = CreateFrame("Frame", nil, sf); c:SetSize(w, 10); sf:SetScrollChild(c)
  local fs = text(c, 12, C.ink); fs:SetPoint("TOPLEFT"); fs:SetWidth(w); fs:SetWordWrap(true); fs:SetSpacing(3)
  sf.more = text(parent, 10, C.muted); sf.more:SetPoint("TOPRIGHT", sf, "BOTTOMRIGHT", 0, -3)
  sf.st = { y = 0, max = 0 }
  local function show() sf:SetVerticalScroll(sf.st.y); sf.more:SetText(sf.st.max > 4 and (sf.st.y < sf.st.max - 4 and Tr"suite : molette" or Tr"fin") or "") end
  -- police arrivée après coup : la hauteur du texte est remesurée, sans bouger le défilement
  local redraw = fs.Redraw
  function fs.Redraw(self) redraw(self); local hh = (fs:GetStringHeight() or 0) + 4; c:SetHeight(hh); sf.st.max = math.max(0, hh - h); sf.st.y = math.min(sf.st.y, sf.st.max); show() end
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
  if not data or not data.b[id] then CF.showURL(CF.url("strat", id), Tr"Stratégie") return end
  if not stratF then
    local f = window("CompagnonForeverStrat", 760, 560, Tr"Stratégie"); stratF = f
    f:SetFrameStrata("DIALOG"); f:SetPoint("CENTER", 0, 10); f.st = {}
    f.raid = text(f, 11, C.muted); f.raid:SetPoint("TOPLEFT", 14, -44)
    f.sum = text(f, 12, C.ink); f.sum:SetPoint("TOPLEFT", 14, -62); f.sum:SetWidth(732); f.sum:SetWordWrap(true); f.sum:SetSpacing(2)
    f.left = card(f, Tr"Pour vous"); f.left:SetPoint("TOPLEFT", 12, -108); f.left:SetSize(362, 400)
    f.right = card(f, Tr"Le combat"); f.right:SetPoint("TOPLEFT", 382, -108); f.right:SetSize(366, 400)
    f.roleB = {}
    for i, r in ipairs({ "tank", "heal", "dps" }) do
      local b = skinButton(f.left, 58, 20, ROLE_FR[r], function() f.st.role = r; CF.fillStrat() end, 10); b:SetPoint("TOPRIGHT", -8 - (3 - i) * 60, -6); b.r = r; f.roleB[i] = b
    end
    f.mine = scrollText(f.left, 340, 340); f.mine:SetPoint("TOPLEFT", 12, -36)
    f.all = scrollText(f.right, 344, 340); f.all:SetPoint("TOPLEFT", 12, -36)
    f.prev = skinButton(f, 34, 28, "<", function() CF.stepStrat(-1) end, 14); f.prev:SetPoint("BOTTOMLEFT", 12, 12); f.prev.tip = Tr"Boss précédent"
    f.next = skinButton(f, 34, 28, ">", function() CF.stepStrat(1) end, 14); f.next:SetPoint("LEFT", f.prev, "RIGHT", 4, 0); f.next.tip = Tr"Boss suivant"
    f.src = text(f, 10, C.muted); f.src:SetPoint("LEFT", f.next, "RIGHT", 12, 0); f.src:SetWidth(400)
    f.site = skinButton(f, 230, 28, Tr"Approfondir sur le site", function() CF.showURL(CF.url("strat", f.st.id), f.st.n) end, 12, TITLE7); f.site:SetPoint("BOTTOMRIGHT", -12, 12)
    f.site.tip = Tr"Vidéos, détails et sources de ce boss : une fenêtre donne l'adresse à copier."
    CF.escape("CompagnonForeverStrat")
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
    T[#T + 1] = #tips > 0 and table.concat(tips, "\n") or (MUTED .. Tr"Rien de particulier pour votre classe : suivez les conseils de votre rôle.|r")
  end
  f.mine:Fill(table.concat(T, "\n"))
  local A = {}
  for _, p in ipairs(b.ph) do
    A[#A + 1] = headline(p[1])
    for _, l in ipairs(p[2]) do A[#A + 1] = GOLD .. "-|r " .. l end
    A[#A + 1] = ""
  end
  A[#A + 1] = headline(Tr"Techniques du boss")
  for _, x in ipairs(b.ab) do A[#A + 1] = "|cff5cc8d6" .. x[1] .. Tr"|r : " .. x[2] end
  f.all:Fill(table.concat(A, "\n"))
  f.site:Style("plate")
  f.src:SetText((b.sure == "basse" and Tr"Peu de sources. " or "") .. Tr"Résumé du site, relevé le " .. data.read:gsub("^(%d+)-(%d+)-(%d+)$", CF.english and "%1-%2-%3" or "%3/%2/%1") .. ".")
end
local function buildStrat(p)
  local t = text(p, 15, C.gold, TITLE7); t:SetPoint("TOPLEFT", 16, -14); t:SetText(up(Tr"Stratégies de boss"))
  local s = text(p, 11, C.muted); s:SetPoint("TOPLEFT", 16, -34); s:SetText(Tr"Cliquez sur un boss : l'essentiel pour votre classe et votre spé. Les vidéos et le détail sont sur le site.")
  CF._dup[#CF._dup + 1] = { t, s, 16, -34, -26 }
  local y = -60
  for _, R in ipairs(D.strats) do
    local c = card(p, R.n); c:SetPoint("TOPLEFT", 10, y); c:SetPoint("TOPRIGHT", -10, y)
    local all = skinButton(c, 120, 22, Tr"Tout le raid", function() CF.showURL(CF.url("strat", R.id), R.n) end); all:SetPoint("TOPRIGHT", -8, -6); all:SetLabel(Tr"Voir sur le site")
    local col, row = 0, 0
    for _, B in ipairs(R.b) do
      local b = skinButton(c, 202, 30, B[2], function() CF.openStrat(B[1]) end, 11)
      b.label:SetWidth(190)
      b:SetPoint("TOPLEFT", 8 + col * 206, -34 - row * 34)
      col = col + 1; if col == 4 then col = 0; row = row + 1 end
    end
    if col == 0 then row = row - 1 end
    local hgt = 34 + (row + 1) * 34 + 6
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
  panel(stats, "window")
  stats.title = text(stats, 13, C.gold, TITLE7); stats.title:SetPoint("TOPLEFT", 12, -12); stats.title:SetText(up(Tr"Stats de la liste"))
  stats.sub = text(stats, 10, C.muted); stats.sub:SetPoint("TOPLEFT", 12, -30)
  local close = CreateFrame("Button", nil, stats); close:SetSize(20, 20); close:SetPoint("TOPRIGHT", -6, -6)
  closeSkin(close, 16)
  close:SetScript("OnClick", function() CF.db.statsHidden = true; stats:Hide(); if CF.refresh then CF.refresh() end end)
  -- caps
  stats.capCard = card(stats, Tr"Caps"); stats.capCard:SetPoint("TOPLEFT", 8, -48); stats.capCard:SetPoint("TOPRIGHT", -8, -48); stats.capCard:SetHeight(118)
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
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); solid(r.bg, i % 2 == 0 and C.tile or C.tile2)
    r.k = text(r, 11, C.muted); r.k:SetPoint("LEFT", 6, 0)
    r.v = text(r, 12, C.ink); r.v:SetPoint("RIGHT", -6, 0); r.v:SetJustifyH("RIGHT")
    stats.lines[i] = r
  end
  stats.note = text(stats, 10, C.muted); stats.note:SetPoint("BOTTOMLEFT", 12, 10); stats.note:SetWidth(226); stats.note:SetWordWrap(true)
  -- réglage de la liste « pour mon personnage » : cap de toucher d'abord, ou poids des stats seuls
  stats.capBtn = skinButton(stats, 230, 24, "", function() CF.setCapFirst(not CF.capFirst()) end, 11, TITLE7)
  stats.capBtn:SetPoint("BOTTOMLEFT", 10, 72)
  stats.capInfo = text(stats, 10, C.muted); stats.capInfo:SetPoint("BOTTOMLEFT", stats.capBtn, "TOPLEFT", 2, 4); stats.capInfo:SetWidth(226); stats.capInfo:SetWordWrap(true)

end
local function capLine(slot, label, have, items, tal, cap, unit, extra)
  local l, d = slot[1], slot[2]
  local ok = have >= cap
  l:SetText(label .. Tr" : " .. (ok and GREEN or "|cffff8a57") .. fmt(have) .. unit .. "|r" .. MUTED .. " / " .. fmt(cap) .. unit .. "|r  " .. (ok and CHECK or ""))
  d:SetText((ok and (GREEN .. Tr"Cap atteint|r") or (Tr"|cffff8a57Il manque " .. fmt(cap - have) .. unit .. "|r")) .. MUTED .. Tr" · objets " .. fmt(items) .. unit .. (tal > 0 and (Tr" + talents " .. fmt(tal) .. unit) or "") .. (extra or "") .. "|r")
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
    stats.capBtn:SetLabel(CF.capFirst() and Tr"Cap de toucher prioritaire : oui" or Tr"Cap de toucher prioritaire : non")
    stats.capBtn:Style(CF.capFirst() and "ribbon" or "dark"); stats.capBtn:Show()
    local c = info.capCost
    stats.capInfo:SetText(not CF.capFirst() and Tr"Toucher compté selon son poids seulement : il peut rester sous le cap."
      or (c and (Tr"Pour atteindre le cap, la liste perd environ " .. fmt(c) .. Tr" % de valeur selon les poids des stats.")
      or (c == false and Tr"Le cap n'est pas atteignable avec les pièces de ce palier." or Tr"Le calcul atteint déjà le cap sans rien sacrifier.")))
    stats.capInfo:Show()
  else stats.capBtn:Hide(); stats.capInfo:Hide() end
  stats.note:SetText(Tr"Pièces de la liste seules : sans enchantements, buffs ni bonus raciaux. " .. (realTal and Tr"Toucher des talents lu sur votre personnage." or Tr"Toucher des talents : celui du build conseillé (vos talents n'ont pas pu être lus)."))
  stats.sub:SetText(CF.specShort(CF.spec()) .. " · " .. CF.listName(CF.list()) .. (CF.tier() == "raid" and Tr" · phase 1" or Tr" · pré-raid"))
  -- caps
  local caps = 0
  if role ~= "healer" then
    caps = caps + 1
    local O, spec = CF.opt, CF.spec()
    local th = O.talentHit(spec)
    local _, tot = O.score(spec, CF.mySelection(), th)
    local _, totW = O.score(spec, O.worn(spec), th)
    local hit, worn = tot.hit or 0, (totW.hit or 0) + th
    capLine(stats.caps[caps], role == "caster" and Tr"Toucher des sorts" or Tr"Toucher", hit + th, hit, th, sp.cap, Tr" %",
      Tr" · porté maintenant : " .. (worn >= sp.cap and GREEN or "|cffff8a57") .. fmt(worn) .. Tr" %|r" .. MUTED)
  end
  if role == "tank" then
    caps = caps + 1
    local def = 300 + t.def + (sp.tdef or 0)
    capLine(stats.caps[caps], Tr"Défense", def, 300 + t.def, sp.tdef or 0, 440, "", Tr" · plus de coup critique d'un boss à 440")
  end
  if caps == 0 then
    stats.caps[1][1]:SetText(GREEN .. Tr"Pas de cap de toucher|r " .. CHECK); stats.caps[1][2]:SetText(MUTED .. Tr"Un soin ne rate jamais : le toucher ne sert pas à un soigneur.|r"); caps = 1
  end
  for i = 1, 2 do local on = i <= caps; if on then stats.caps[i][1]:Show(); stats.caps[i][2]:Show() else stats.caps[i][1]:Hide(); stats.caps[i][2]:Hide() end end
  local capH = caps == 1 and 76 or 118
  stats.capCard:SetHeight(capH)
  -- lignes selon le rôle
  local L
  if role == "caster" then
    L = { { Tr"Puissance des sorts", fmt(t.sp + t.sd + t.dmag) }, { Tr"Dégâts de Feu / Nature / Arcanes", fmt(t.dfir) .. " / " .. fmt(t.dnat) .. " / " .. fmt(t.darc) },
      { Tr"Critique des sorts", fmt(t.crit + t.scrit) .. Tr" %" }, { Tr"Intelligence", fmt(t.int) }, { Tr"Esprit", fmt(t.spi) }, { Tr"Mana toutes les 5 s", fmt(t.mp5) },
      { Tr"Endurance", fmt(t.sta) }, { Tr"Pénétration des sorts", fmt(t.spen) }, { Tr"Hâte", fmt(t.haste) .. Tr" %" } }
  elseif role == "healer" then
    L = { { Tr"Soins", fmt(t.sp + t.heal) }, { Tr"Intelligence", fmt(t.int) }, { Tr"Esprit", fmt(t.spi) }, { Tr"Mana toutes les 5 s", fmt(t.mp5) },
      { Tr"Critique des sorts", fmt(t.crit + t.scrit) .. Tr" %" }, { Tr"Endurance", fmt(t.sta) }, { Tr"Hâte", fmt(t.haste) .. Tr" %" }, { Tr"Armure", fmt(t.arm) } }
  elseif role == "tank" then
    L = { { Tr"Endurance", fmt(t.sta) }, { Tr"Armure", fmt(t.arm) }, { Tr"Défense (objets)", "+" .. fmt(t.def) }, { Tr"Esquive", fmt(t.dodge) .. Tr" %" }, { Tr"Parade", fmt(t.parry) .. Tr" %" },
      { Tr"Blocage", fmt(t.blkp) .. Tr" %  ·  valeur " .. fmt(t.blk) }, { Tr"Force", fmt(t.str) }, { Tr"Agilité", fmt(t.agi) }, { Tr"Expertise", fmt(t.exp) .. Tr" %" }, { Tr"Puissance des sorts", fmt(t.sp + t.sd) } }
  else
    L = { { Tr"Force", fmt(t.str) }, { Tr"Agilité", fmt(t.agi) }, { role == "ranged" and Tr"Puissance d'attaque (distance)" or Tr"Puissance d'attaque", fmt(t.ap + (role == "ranged" and t.rap or 0)) },
      { Tr"Critique", fmt(t.crit + t.mcrit) .. Tr" %" }, { Tr"Expertise", fmt(t.exp) .. Tr" %" }, { Tr"Hâte", fmt(t.haste) .. Tr" %" }, { Tr"Endurance", fmt(t.sta) },
      { Tr"Intelligence", fmt(t.int) }, { Tr"Puissance des sorts", fmt(t.sp + t.sd) } }
  end
  local y = -48 - capH - 10
  for i, r in ipairs(stats.lines) do
    local x = L[i]
    if x then r.k:SetText(x[1]); r.v:SetText(x[2]); r:SetPoint("TOPLEFT", 10, y - (i - 1) * 22); r:Show() else r:Hide() end
  end
end

local make = {}   -- [page] = fonction qui la construit, retirée une fois faite
local function selectTab(i)
  local todo = make[i]; if todo then make[i] = nil; todo(pages[i]); CF._layout() end
  for j, pg in ipairs(pages) do if j == i then pg:Show() else pg:Hide() end; tabs[j]:Style(j == i and "plate" or "dark"); navs[j]:Style(j == i and "plate" or "dark") end
  if menu then menu:Hide() end
  if picker then picker:Hide() end
  if CF.guildUI and CF.guildUI.closeMenu then CF.guildUI.closeMenu() end
  main.page = i; CF.db.page = i; CF.refresh()
end

-- Place des éléments de la fenêtre principale : bandeau et onglets en haut, ou fiche du personnage à gauche (thème Moderne).
-- Les pages gardent la même taille (856 x 624), seul leur emplacement change.
function CF._layout()
  local m = main; if not m then return end
  local dock, h = T.layout == "dock", m.head
  local function at(f, ...) f:ClearAllPoints(); f:SetPoint(...) end
  local function show(f, on) if on then f:Show() else f:Hide() end end
  local w, hh = dock and W + SIDE or W, dock and 664 or H
  m:SetSize(w, hh)
  -- petit écran ou interface agrandie : la fenêtre se réduit pour tenir
  local sh, sw = UIParent:GetHeight() or 768, UIParent:GetWidth() or 1366
  m:SetScale(sh > 100 and sw > 100 and math.min(CF.db.scale or 1, (sh - 24) / hh, (sw - 16) / w) or 1)
  for _, x in ipairs(CF._dup) do show(x[1], not dock); at(x[2], "TOPLEFT", x[3], dock and x[5] or x[4]) end
  if m.SetClampRectInsets then m:SetClampRectInsets(0, dock and sw > w + 270 and 262 or 0, 0, 0) end   -- place des stats, à droite
  for i, pg in pairs(pages) do
    show(tabs[i], not dock); show(navs[i], dock)
    pg:ClearAllPoints(); pg:SetPoint("TOPLEFT", dock and SIDE + 2 or 2, dock and -36 or -116); pg:SetPoint("BOTTOMRIGHT", -2, dock and 4 or 2)
  end
  for _, x in ipairs(m.dock) do show(x, dock) end
  for _, x in ipairs({ m.sub, m.link, m.opt, m.help }) do show(x, not dock) end
  show(m.title, dock or T.id == "site"); show(m.word, not dock and T.id ~= "site")
  if dock then
    m.title:SetTexture(MEDIA .. "title_petit"); m.title:SetTexCoord(24 / 256, 232 / 256, 1 / 64, 63 / 64); at(m.title, "TOP", m, "TOPLEFT", SIDE / 2 + 1, -8); m.title:SetSize(134, 40); at(m.close, "TOPRIGHT", m, "TOPRIGHT", -8, -8)
    at(m.ver, "BOTTOMLEFT", m, "BOTTOMLEFT", 14, 19); m.ver:SetJustifyH("LEFT"); setFont(m.ver, FONT, 12); at(m.upd, "TOPRIGHT", m, "TOPRIGHT", -40, -5); m.upd:SetSize(190, 28)
  else
    m.title:SetTexture(MEDIA .. "title"); m.title:SetTexCoord(0, 1, 0.2, 0.8); at(m.title, "CENTER", h, "CENTER", 0, 0); m.title:SetSize(216, 65); at(m.word, "CENTER", h, "CENTER", 0, 0)
    at(m.close, "TOPRIGHT", h, "TOPRIGHT", -6, -25); at(m.upd, "LEFT", h, "LEFT", 186, 0); m.upd:SetSize(108, 38)
    at(m.ver, "BOTTOMRIGHT", h, "BOTTOMRIGHT", -42, 7); m.ver:SetJustifyH("CENTER"); setFont(m.ver, FONT, 12)
  end
end
-- fiche du personnage : illustration de la spé (ou du raid affiché), et les trois chiffres utiles
local function band()
  local a, w = main.art, main.who
  local spec = main.page <= 2 and CF.spec() or CF.mainSpec() or CF.spec()
  local t = (main.page == 5 or main.page == 6) and CF.guildUI and raidArt(CF.guildUI.shownRaid())
  if t then a:SetTexture(t); a:SetTexCoord(0.18, 0.54, 0.05, 0.75)
  else a:SetTexture("Interface\\TalentFrame\\" .. (TALENT_ART[spec] or "DruidBalance") .. "-TopLeft"); a:SetTexCoord(0.08, 0.98, 0.04, 0.96) end
  if SetPortraitTexture then pcall(SetPortraitTexture, w.face, "player") end
  w.n:SetText(CF.me()); w.s:SetText(CF.specShort(spec))
  local have, n = CF.myProgress()
  w.c[1].v:SetText(have .. " / " .. n)
  if CF.guildUI then local d, st, sr = CF.guildUI.glance(); w.c[2].v:SetText(sr); w.c[3].v:SetText(d); w.c[3].st:SetText(st) end
  main.pageT:SetText(navs[main.page].label.plain)
end

local function build()
  main = window("CompagnonForeverFrame", W, H, "Compagnon Forever", Tr"Guides, stratégies et classements :")
  -- lien principal vers le site, juste sous le titre ; il ouvre la page qui correspond à l'onglet affiché
  local link = CreateFrame("Button", nil, main.head); link:SetHeight(14); link:SetPoint("TOPLEFT", main.sub, "BOTTOMLEFT", 0, -5)
  link.t = text(link, 11, C.tealL); link.t:SetPoint("LEFT"); link.t:SetText(Tr"le site Compagnon Forever  »")
  link:SetWidth(170)
  link.u = link:CreateTexture(nil, "OVERLAY"); solid(link.u, C.tealL); link.u:SetHeight(1); link.u:SetPoint("BOTTOMLEFT", link.t, "BOTTOMLEFT", 0, -1); link.u:SetPoint("BOTTOMRIGHT", link.t, "BOTTOMRIGHT", 0, -1); link.u:SetAlpha(0)
  link:SetScript("OnEnter", function(self) ink(self.t, C.bronzeL); solid(self.u, C.bronzeL); self.u:SetAlpha(1) end)
  link:SetScript("OnLeave", function(self) ink(self.t, C.tealL); self.u:SetAlpha(0) end)
  link:SetScript("OnClick", function()
    local pg, sp = main.page, CF.spec()
    if pg == 2 then CF.showURL(CF.url("spec", sp) .. "-talents", Tr"Talents conseillés : " .. CF.specShort(sp))
    elseif pg == 4 then CF.showURL(CF.url("strat"), Tr"Stratégies de boss")
    elseif pg == 3 or pg == 5 or pg == 6 then CF.showURL(CF.url("site"), "Compagnon Forever")
    else CF.showURL(CF.url("spec", sp), Tr"Liste BiS : " .. CF.specShort(sp)) end
  end)

  main.ver = text(main.head, 12, C.gold); main.ver:SetPoint("BOTTOMRIGHT", -42, 7); main.ver:SetWidth(90); main.ver:SetJustifyH("CENTER")
  -- nouvelle version vue dans la guilde : bouton doré
  main.upd = skinButton(main.head, 124, 40, "", function() CF.showURL(CF.CURSE, Tr"Nouvelle version sur CurseForge") end, 11, TITLE7); main.upd:SetPoint("LEFT", 192, 0)
  main.upd.tip = Tr"Un membre de la guilde a une version plus récente. Mettez à jour avec l'application CurseForge, puis relancez le jeu. Cliquez pour l'adresse."
  main.upd:Hide()
  main.word = text(main.head, 26, C.gold, TITLE); main.word:SetText("Compagnon Forever")
  main.link = link
  -- thème Moderne : fiche du personnage à gauche
  main.dock = {}
  local function own(x) main.dock[#main.dock + 1] = x; return x end
  local who = own(CreateFrame("Frame", nil, main)); who:SetPoint("TOPLEFT", 0, 0); who:SetPoint("BOTTOMLEFT", 0, 0); who:SetWidth(SIDE); main.who = who
  if main.head.GetFrameLevel then local l = who:GetFrameLevel(); if type(l) == "number" then main.head:SetFrameLevel(l + 3) end end   -- logo et version au-dessus de la fiche
  -- voile sombre à gauche, arrondi du côté de la fenêtre seulement (coins droits : morceaux pris au milieu de l'image)
  local base = nine({}, who, "rond", 14, 0, "BACKGROUND", -5, "side", 0.5); for _, k in ipairs({ 2, 4, 8 }) do base[k]:SetTexCoord(0.4, 0.6, 0.4, 0.6) end
  local rule = who:CreateTexture(nil, "BACKGROUND", nil, 7); rule:SetPoint("TOPRIGHT", 0, -1); rule:SetPoint("BOTTOMRIGHT", 0, 1); rule:SetWidth(1); gradient(rule, "#d9bd8466", "#d9bd8414")
  local art = who:CreateTexture(nil, "BACKGROUND", nil, 1); art:SetPoint("TOPLEFT", 4, -4); art:SetPoint("TOPRIGHT", -1, -4); art:SetHeight(178); main.art = art
  local wash = who:CreateTexture(nil, "BACKGROUND", nil, 2); wash:SetAllPoints(art); solid(wash, "#11212d", 0.12)
  local top = who:CreateTexture(nil, "BACKGROUND", nil, 3); top:SetPoint("TOPLEFT", art); top:SetPoint("TOPRIGHT", art); top:SetHeight(48); gradient(top, "#0a161e99", "#0a161e00")
  -- portrait rond (image fixe), remplacé par le personnage en 3D dès que son modèle est chargé
  who.ring = who:CreateTexture(nil, "BACKGROUND", nil, 6); who.ring:SetTexture(MEDIA .. "disque"); who.ring:SetSize(76, 76); who.ring:SetPoint("TOP", 0, -52); tint(who.ring, "accent")
  who.face = who:CreateTexture(nil, "ARTWORK"); who.face:SetSize(70, 70); who.face:SetPoint("CENTER", who.ring)
  local ok, mod = pcall(CreateFrame, "PlayerModel", nil, who)
  -- voile et nom sur un calque au-dessus du modèle : le buste se fond dans le sombre, sous le nom
  local over = CreateFrame("Frame", nil, who); over:SetPoint("TOPLEFT", art); over:SetPoint("BOTTOMRIGHT", art); if over.EnableMouse then over:EnableMouse(false) end
  local veil = over:CreateTexture(nil, "BACKGROUND"); veil:SetPoint("TOPLEFT", 0, -76); veil:SetPoint("TOPRIGHT", 0, -76); veil:SetHeight(74); gradient(veil, "#0a161e00", "#0a161e")
  local floor = over:CreateTexture(nil, "BACKGROUND"); floor:SetPoint("TOPLEFT", veil, "BOTTOMLEFT"); floor:SetPoint("BOTTOMRIGHT"); gradient(floor, "#0a161e", "#08131b")
  who.n = text(over, 16, "class", TITLE); who.n:SetPoint("TOP", 1, -132); who.n:SetWidth(SIDE - 12); who.n:SetJustifyH("CENTER")
  who.s = text(over, 12, C.ink); who.s:SetPoint("TOP", 1, -153); who.s:SetWidth(SIDE - 12); who.s:SetJustifyH("CENTER")
  if ok and mod and mod.SetUnit and mod.SetPortraitZoom then
    who.mod = mod; mod:SetPoint("TOPLEFT", 3, -48); mod:SetPoint("TOPRIGHT", -3, -48); mod:SetHeight(106)
    local lv = who.GetFrameLevel and who:GetFrameLevel(); if type(lv) == "number" then mod:SetFrameLevel(lv + 1); over:SetFrameLevel(lv + 2) end
    local function frame3d() mod:SetPortraitZoom(CF.db.zoom or 0.9); if mod.SetCamDistanceScale then mod:SetCamDistanceScale(1) end; if mod.SetFacing then mod:SetFacing(0.25) end end
    local function flat(on) if on then who.ring:Show(); who.face:Show() else who.ring:Hide(); who.face:Hide() end end
    local function loaded() if CF.animOn() and mod:IsShown() then pcall(frame3d); flat(false); who.has3d = true end end
    -- le jeu oublie le modèle quand la fenêtre se ferme : on le redemande à chaque ouverture
    function who.load()
      if not CF.animOn() then mod:Hide(); flat(true); return end
      if not who.has3d then flat(true) end; mod:Show()
      if not pcall(function() if mod.ClearModel then mod:ClearModel() end; mod:SetUnit("player"); frame3d() end) then mod:Hide(); flat(true); return end
      C_Timer.After(0.4, function() local id = mod.GetModelFileID and mod:GetModelFileID(); if type(id) == "number" and id > 0 then loaded() end end)
    end
    pcall(mod.SetScript, mod, "OnModelLoaded", loaded)
    who:HookScript("OnShow", function() who.load() end)
    mod:RegisterEvent("UNIT_MODEL_CHANGED"); mod:SetScript("OnEvent", function(_, _, u) if u == "player" and mod:IsVisible() then who.load() end end)
    -- molette sur le portrait : plus près ou plus loin (les races n'ont pas la même taille)
    if mod.EnableMouseWheel then mod:EnableMouseWheel(true); mod:SetScript("OnMouseWheel", function(_, d) CF.db.zoom = math.max(0.4, math.min(1, (CF.db.zoom or 0.9) + d * 0.05)); pcall(frame3d) end) end
    who.load()
  end
  who.c = {}
  for i, x in ipairs({ { 86, 8, -182, 1, Tr"Pièces BiS", Tr"Votre liste BiS. Clic : l'ouvrir." }, { 86, 100, -182, 5, "Smart SR", Tr"Votre liste pour le prochain raid. Clic : la préparer." }, { 178, 8, -232, 6, Tr"Prochain raid", Tr"Le prochain raid et votre réponse. Clic : répondre." } }) do
    local c = skinButton(who, x[1], 44, x[5], function() selectTab(x[4]) end, 10, nil, false, "chip"); c.tip = x[6]
    c:SetPoint("TOPLEFT", x[2], x[3]); c.label:ClearAllPoints(); c.label:SetPoint("TOPLEFT", 10, -7); c.label:SetJustifyH("LEFT")
    c.v = text(c, 14, "#ffffff"); c.v:SetPoint("TOPLEFT", 10, -21); c.v:SetWidth(x[1] - 14); who.c[i] = c
    if i == 3 then c.st = text(c, 11, C.ink); c.st:SetPoint("TOPRIGHT", -10, -6); c.st:SetJustifyH("RIGHT") end
  end
  main.pageT = own(text(main, 17, C.gold, TITLE)); main.pageT:SetPoint("TOPLEFT", SIDE + 14, -12)
  main:SetPoint("CENTER")
  CF.escape("CompagnonForeverFrame")
  -- { page, nom } dans l'ordre d'affichage
  for pos, t0 in ipairs({ { 1, Tr"Liste BiS" }, { 2, Tr"Talents" }, { 8, Tr"Sorts" }, { 9, Tr"Consos" }, { 5, "Smart SR" }, { 6, Tr"Raids" }, { 3, Tr"Guilde" }, { 7, Tr"Aidez-moi !" }, { 4, Tr"Stratégies" } }) do
    local i, name = t0[1], t0[2]
    local t = skinButton(main, 91, 30, up(name), function() selectTab(i) end, 10, TITLE7, true)
    t:SetPoint("TOPLEFT", 12 + (pos - 1) * 93.2, -82); tabs[i] = t; t.name = up(name)
    pages[i] = CreateFrame("Frame", nil, main)
  end
  -- menu : { titre de section } ou { page, nom, case de media/icones }
  local function icon(n, k, size, ...) n.icon = n:CreateTexture(nil, "ARTWORK"); n.icon:SetSize(size, size); n.icon:SetPoint(...); n.icon:SetTexture(MEDIA .. "icones"); n.icon:SetTexCoord((k % 8) / 8, (k % 8 + 1) / 8, k < 8 and 0 or 0.5, k < 8 and 0.5 or 1) end
  local y = -286
  for _, x in ipairs({ { Tr"Personnage" }, { 1, Tr"Ma liste BiS", 0 }, { 2, Tr"Talents", 1 }, { 8, Tr"Ordre des sorts", 9 }, { 9, Tr"Consos de raid", 10 }, { Tr"Guilde" }, { 6, Tr"Raids", 3 }, { 5, Tr"Mes Smart SR", 2 }, { 3, Tr"Membres", 4 }, { 7, Tr"Aidez-moi !", 13 }, { Tr"Combat" }, { 4, Tr"Stratégies", 5 } }) do
    if not x[2] then
      local fs = text(main.who, 11, "#c3b48f"); fs:SetPoint("TOPLEFT", 16, y - 6); fs:SetText(x[1]); y = y - 22
    else
      local n = skinButton(main.who, SIDE - 16, 27, x[2], function() selectTab(x[1]) end, 14, nil, false, "row"); n:SetPoint("TOPLEFT", 8, y); navs[x[1]] = n; y = y - 28
      n.label:ClearAllPoints(); n.label:SetPoint("LEFT", 40, 0); n.label:SetJustifyH("LEFT"); icon(n, x[3], 20, "LEFT", 10, 0); n:Style("dark")
      n.pill = CreateFrame("Frame", nil, n); n.pill:SetSize(20, 17); n.pill:SetPoint("RIGHT", -9, 0); nine({}, n.pill, "rond", 8, 0, "BACKGROUND", 0, "warn")
      n.count = text(n.pill, 11, "#2b0f06"); n.count:SetPoint("CENTER"); n.count:SetJustifyH("CENTER"); n.pill:Hide()
    end
  end
  for i, x in ipairs({ { 8, function() link:Click() end, Tr"Ouvrir la page du site qui correspond : une fenêtre donne l'adresse à copier." }, { 7, function() CF.help() end, Tr"Aide : comment marche l'addon" }, { 6, function() CF.guildUI.openOptions() end, Tr"Options, et choix de l'apparence" } }) do
    local n = skinButton(main.who, 30, 30, "", x[2], 11, nil, false, "tab"); n:SetPoint("BOTTOMLEFT", SIDE - 8 - (4 - i) * 32, 10); icon(n, x[1], 18, "CENTER", 0, 0); n.tip = x[3]; n:Style("dark")
  end
  -- chaque page n'est construite qu'à sa première visite : la fenêtre s'ouvre plus vite
  make[1], make[2], make[3], make[4] = buildMine, buildTal, buildGuild, buildStrat
  if CF.guildUI then make[5], make[6] = CF.guildUI.buildMySmart, CF.guildUI.buildRaids end
  local function late(p) local t = text(p, 12, C.muted); t:SetPoint("TOP", 0, -200); t:SetText(Tr"Relancez le jeu une fois pour finir la mise à jour.") end
  make[7] = CF.aid and CF.aid.build or late; make[8] = CF.rota and CompagnonForeverRota and CF.rota.build or late; make[9] = CF.conso and CompagnonForeverConsos and CF.conso.build or late
  main.opt = skinButton(main.head, 90, 26, Tr"Options", function() if CF.guildUI then CF.guildUI.openOptions() end end, 11); main.opt:SetPoint("RIGHT", -42, 0)
  main.opt.tip = Tr"Vos réglages, la limite de Smart SR et les grades qui gèrent la guilde."
  main.help = skinButton(main.head, 70, 26, Tr"Aide", function() CF.help() end, 11); main.help:SetPoint("RIGHT", main.opt, "LEFT", -6, 0)
  main.help.tip = Tr"Comment marche l'addon : chaque onglet, les Smart SR, le butin et toutes les commandes."
  CF._layout()
  main:Hide()
  main:SetScript("OnShow", function() CF._layout(); CF.scan(); CF.refresh() end)   -- la taille de l'écran a pu changer
  main:SetScript("OnHide", function() if menu then menu:Hide() end; if picker then picker:Hide() end; if stats then stats:Hide() end end)
  -- la fenêtre garde sa place, et s'ouvre sur la dernière page vue
  main:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.GetPoint then local a, _, b, x, y = self:GetPoint(); if a and x then CF.db.pos = { a, b or a, x, y } end end
  end)
  CF.placeMain()
  selectTab(pages[CF.db.page or 1] and CF.db.page or 1)
end
-- animations coupées ou remises dans Options
function CF.animate() if main and main.who and main.who.load then main.who.load() end end
function CF.placeMain(reset)
  if reset then CF.db.pos = nil end
  if not main then return end
  local p = CF.db.pos; main:ClearAllPoints()
  if p then main:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else main:SetPoint("CENTER") end
end

CF._selectTab = function(i) selectTab(i) end
-- Fait charger la police de l'addon dès la connexion, puis reprend les textes écrits avec celle du jeu dès qu'elle est là.
-- Toujours absente après 2 minutes : les fichiers viennent d'une mise à jour faite sans relancer le jeu, on le dit une fois.
local function fontWatch()
  local probe, n = UIParent:CreateFontString(nil, "OVERLAY"), 0
  probe:SetPoint("TOPLEFT"); probe:SetAlpha(0.01)
  local function look()
    n = n + 1; probe:SetFont(THEMES.moderne.font.body[1], 12, "")
    if not probe.GetFont or probe:GetFont() then
      pcall(probe.SetText, probe, ".")
      for fs in pairs(lost) do local f = fonts[fs]; if f then applyFont(fs, f); if fs.Redraw then settle(fs) end end end
      C_Timer.After(60, function() probe:Hide() end); return
    end
    if n == 60 then print(GOLD .. Tr"Compagnon Forever|r : relancez le jeu une fois pour finir la mise à jour et avoir la nouvelle apparence."); return end
    C_Timer.After(2, look)
  end
  look()
end
-- ce qui attend une action se voit sur l'onglet : « RAIDS (2) » en orange, liste Smart SR vide
local function tabBadges()
  if not CF.guildUI or not tabs[6] then return end
  local ask, empty = CF.guildUI.badges()
  local a, b = ask > 0 and (main.page == 6 and " (" .. ask .. ")" or " |cffff8a57(" .. ask .. ")|r") or "", empty and (main.page == 5 and " !" or " |cffff8a57!|r") or ""
  tabs[6]:SetLabel(tabs[6].name .. a); tabs[5]:SetLabel(tabs[5].name .. b)
  local help = CF.aid and CF.aid.badge() or 0; tabs[7]:SetLabel(tabs[7].name .. (help > 0 and " |cffff8a57(" .. help .. ")|r" or ""))
  for i, n in pairs({ [6] = ask > 0 and ask or false, [5] = empty and "!" or false, [7] = help > 0 and help or false }) do if n then navs[i].count:SetText(tostring(n)); navs[i].pill:Show() else navs[i].pill:Hide() end end
end
function CF.refresh()
  if not main or not main:IsShown() then return end
  local upd = CF.update()
  main.ver:SetText((upd and "|cffff8a57" or GREEN) .. "v" .. CF.VERSION .. "|r")
  if upd then main.upd:SetLabel(Tr"Mise à jour" .. (T.layout == "dock" and Tr" disponible : " or "\n") .. upd); main.upd:Style("plate"); main.upd:Show() else main.upd:Hide() end
  if T.layout == "dock" then band() end
  refreshStats()
  if main.page == 1 then refreshMine(pages[1]) elseif main.page == 2 then refreshTal(pages[2]) elseif main.page == 3 then refreshGuild(pages[3]) elseif main.page == 5 then CF.guildUI.refreshMySmart() elseif main.page == 6 then CF.guildUI.refresh("sr", pages[6]) elseif main.page == 7 and CF.aid then CF.aid.refresh() elseif main.page == 8 and CF.rota then CF.rota.refresh() elseif main.page == 9 and CF.conso then CF.conso.refresh() end
  tabBadges()
end
-- plusieurs réponses de membres peuvent arriver dans la même seconde : l'onglet n'est redessiné qu'une fois
local rosterWait
function CF.onRoster()
  if rosterWait or not (main and main:IsShown() and (main.page == 3 or main.page == 6 or main.page == 7)) then return end
  rosterWait = true
  C_Timer.After(0.3, function() rosterWait = nil
    if main:IsShown() and (main.page == 3 or main.page == 6 or main.page == 7) then CF.refresh() end end)
end
-- demande d'aide reçue ou changée
function CF.onAid() if main and main:IsShown() then if main.page == 7 then CF.onRoster() else tabBadges() end end end
function CF.onGuildChanged()
  if main and main:IsShown() and (main.page == 3 or main.page == 6 or main.page == 7) then CF.refresh() elseif main and main:IsShown() then tabBadges() end
  if CF.lootShown and CF.lootShown() then CF.showLoot() end
  if CF.guildUI and CF.guildUI.changed then CF.guildUI.changed() end
end
function CF.showTab(i) if not main then build() end; if not main:IsShown() then main:Show() end; selectTab(i) end
function CF.toggle() if not main then build() end; if main:IsShown() then main:Hide() else main:Show()
    -- première ouverture après l'installation : l'aide s'ouvre une seule fois
    if not CF.db.helpSeen and CF.openHelp then CF.openHelp("debut") end end end
-- Aide.lua est un fichier ajouté en 0.24 : après une mise à jour, /reload ne le charge pas, il faut relancer le jeu
function CF.help(id)
  if CF.openHelp then CF.openHelp(id) else print(GOLD .. Tr"Compagnon Forever|r : relancez le jeu une fois pour finir la mise à jour, l'aide sera alors disponible.") end
end
function CF.page() return main and main:IsShown() and main.page or nil end

function CF.onLogin()
  if CF.db.theme and not THEMES[CF.db.theme] then CF.db.theme = "moderne" end   -- thèmes retirés
  -- Moderne par défaut, toujours : à la première connexion, sa police n'est pas encore chargée, ce n'est pas une raison pour montrer autre chose
  CF.setTheme(CF.db.theme or "moderne", true, true); fontWatch()
  CF.buildMinimap()
  print(GOLD .. Tr"Compagnon Forever|r chargé (données du " .. D.version .. Tr"). Clic sur le bouton de la minicarte ou /cf pour ouvrir la fenêtre, /cf aide pour le mode d'emploi.")
  if not CF.db.theme and CF.db.helpSeen and CF.db.themeSeen ~= 32 then CF.db.themeSeen = 32; print(GOLD .. Tr"Compagnon Forever|r : l'apparence Moderne change : ardoise sombre et filets dorés. Pour en changer : bouton Options, ou /cf theme.") end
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
    GameTooltip:AddLine(CF.specShort(CF.spec()) .. " · " .. CF.listName(CF.list()) .. Tr" : " .. have .. " / " .. n .. Tr" pièces", 1, 1, 1)
    GameTooltip:AddLine(Tr"Clic gauche : ouvrir la fenêtre", 0.8, 0.8, 0.8)
    GameTooltip:AddLine(Tr"Clic droit : butin du raid (à qui c'est BiS)", 0.8, 0.8, 0.8)
    GameTooltip:AddLine(Tr"Glisser : déplacer le bouton", 0.8, 0.8, 0.8)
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
  print(GOLD .. Tr"Compagnon Forever|r : bouton de la minicarte " .. (CF.db.minimap.hide and Tr"masqué (/cf minicarte pour le remettre)." or Tr"affiché."))
end

-- Outils de dessin partagés avec GuildUI.lua
CF._ui = { solid = solid, ink = ink, panel = panel, closeSkin = closeSkin, setFont = setFont, MEDIA = MEDIA, DOWN = DOWN, scrollText = scrollText, window = window, hex = hex, C = C, text = text, skinButton = skinButton, card = card, fill = fill, border = border, up = up, gradient = gradient,
  QUALITY = QUALITY, GOLD = GOLD, GREEN = GREEN, MUTED = MUTED, CHECK = CHECK, TITLE = TITLE, TITLE7 = TITLE7, W = W, fmt = fmt, pct = pct }
