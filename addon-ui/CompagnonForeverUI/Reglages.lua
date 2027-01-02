-- La seule fenêtre des cadres : clics, buffs, affichage, tout sur une page. Chaque choix s'applique aussitôt.
local _, V = ...
local T = V.T
local C = V.C
local F, maj = nil, {}
local L, MARGE = 640, 22

local function texte(p, t, taille, couleur) local s = p:CreateFontString(nil, "ARTWORK"); V.ecrire(s, taille or 12, "", couleur or C.encre); s:SetText(t or ""); s:SetJustifyH("LEFT"); return s end
local function bouton(p, l, h)
  local b = CreateFrame("Button", nil, p); b:SetSize(l, h or 30)
  b.fond = V.decoupe(b, "bouton", "BACKGROUND", -1); b.fond:SetAllPoints(b); local s = V.decoupe(b, "bouton_survol", "HIGHLIGHT", 0); s:SetAllPoints(b)
  b.texte = texte(b, "", 11); b.texte:SetWordWrap(false)
  return b
end
-- case à image : icône à gauche, texte coupé s'il est trop long
local function case(p, l, h)
  local b = bouton(p, l, h)
  b.icone = b:CreateTexture(nil, "ARTWORK"); b.icone:SetSize(18, 18); b.icone:SetPoint("LEFT", 6, 0); b.icone:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  function b:montre(t, ic, couleur)
    self.icone:SetShown(ic and true or false); if ic then self.icone:SetTexture(ic) end
    self.texte:ClearAllPoints(); self.texte:SetPoint("LEFT", ic and 11 + self.icone:GetWidth() or 9, 0); self.texte:SetPoint("RIGHT", -6, 0)
    self.texte:SetText(t); self.texte:SetTextColor(V.rgb(couleur or C.encre))
  end
  return b
end
local function coche(p, t, lit, ecrit)
  local b = CreateFrame("Button", nil, p); b:SetSize(170, 22)
  local c = V.texture(b, "case", "ARTWORK", 0); c:SetSize(18, 18); c:SetPoint("LEFT")
  local x = V.texture(b, "coche", "ARTWORK", 1, C.or_); x:SetSize(18, 18); x:SetPoint("CENTER", c, "CENTER")
  local s = texte(b, t, 12); s:SetPoint("LEFT", c, "RIGHT", 7, 0); b:SetWidth(30 + math.ceil(V.clair(s:GetStringWidth()) or 130))
  maj[#maj + 1] = function() x:SetShown(lit() and true or false) end
  b:SetScript("OnClick", function() ecrit(not lit()); V.majReglages() end)
  b:SetScript("OnEnter", function() s:SetTextColor(1, 1, 1) end); b:SetScript("OnLeave", function() s:SetTextColor(V.rgb(C.encre)) end)
  return b
end
local function titre(p, t, y)
  local s = texte(p, t, 14, C.orClair); s:SetPoint("TOPLEFT", MARGE, y)
  local f = V.texture(p, "filet_plein", "ARTWORK", 0); f:SetPoint("TOPLEFT", MARGE, y - 20); f:SetPoint("TOPRIGHT", -MARGE, y - 20); f:SetHeight(1); f:SetAlpha(0.35)
end
local function menu(b, t, choix)        -- choix : { texte, actif, action }
  MenuUtil.CreateContextMenu(b, function(_, m) m:CreateTitle(t); for _, c in ipairs(choix) do m:CreateRadio(c[1], function() return c[2] end, c[3]) end end)
end
local function image(id) return "|T" .. V.iconeSort(id) .. ":16:16:0:0:64:64:5:59:5:59|t " end

local function construire()
  F = CreateFrame("Frame", "CompagnonForeverUIReglages", UIParent); F:SetFrameStrata("DIALOG"); F:SetPoint("CENTER", 0, 30); F:SetWidth(L); F:EnableMouse(true); F:SetMovable(true); F:SetClampedToScreen(true); F:SetDontSavePosition(true); F:Hide()
  V.panneau(F, { grand = true, alpha = 1, coin = 14 })
  F:RegisterForDrag("LeftButton"); F:SetScript("OnDragStart", F.StartMoving); F:SetScript("OnDragStop", F.StopMovingOrSizing)
  tinsert(UISpecialFrames, "CompagnonForeverUIReglages")                                   -- Échap la ferme
  local t = texte(F, T("Cadres de groupe et de raid"), 16, C.orClair); t:SetPoint("TOPLEFT", MARGE, -18)
  local x = CreateFrame("Button", nil, F); x:SetSize(26, 26); x:SetPoint("TOPRIGHT", -12, -12); local xi = V.texture(x, "croix", "ARTWORK", 0, C.or_); xi:SetAllPoints(x)
  x:SetScript("OnEnter", function() xi:SetVertexColor(1, 1, 1) end); x:SetScript("OnLeave", function() xi:SetVertexColor(V.rgb(C.or_)) end); x:SetScript("OnClick", function() F:Hide() end)

  -- clics
  local y = -56
  titre(F, T("Clics"), y)
  local aide = texte(F, T("Cliquez sur une case pour choisir, ou déposez-y un sort du grimoire."), 11, C.gris); aide:SetPoint("TOPLEFT", MARGE + 62, y - 2)
  y = y - 28
  local lc, hc = 125, 36
  for j, m in ipairs(V.TOUCHES) do local s = texte(F, m[2], 11, C.gris); s:SetPoint("TOPLEFT", MARGE + 78 + (j - 1) * (lc + 4) + 9, y) end
  y = y - 17
  for n, nom in ipairs(V.BOUTONS) do
    local s = texte(F, nom, 12); s:SetPoint("TOPLEFT", MARGE, y - 11)
    for j, m in ipairs(V.TOUCHES) do
      local k = m[1] .. n; local b = case(F, lc, hc); b.icone:SetSize(22, 22); b.texte:SetWordWrap(true); if b.texte.SetMaxLines then b.texte:SetMaxLines(2) end; b:SetPoint("TOPLEFT", MARGE + 78 + (j - 1) * (lc + 4), y)
      b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:SetScript("OnClick", function() if not V.deposerClic(k) then V.menuClic(b, k) end end)
      b:SetScript("OnReceiveDrag", function() V.deposerClic(k) end)
      b:SetScript("OnEnter", function()
        local c = V.perso().clics[k]; if not c then return end
        local t, _, absent = V.decrireClic(c); GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:AddLine(t, V.rgb(C.orClair)); if absent then GameTooltip:AddLine(T("Sort pas encore appris"), V.rgb(C.gris)) end; GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      maj[#maj + 1] = function() local c = V.perso().clics[k]; local t, ic, absent = V.decrireClic(c); b:montre(c and t or "–", ic, (not c or absent) and C.trait or c.t ~= "sort" and C.orClair or C.encre) end
    end
    y = y - hc - 4
  end
  if V.conseil() then
    local b = bouton(F, 150, 26); b:SetPoint("TOPLEFT", MARGE + 78, y - 4); b.texte:SetPoint("CENTER"); b.texte:SetText(T("Réglage conseillé")); b:SetScript("OnClick", V.appliquerConseil); y = y - 34
  end

  -- buffs
  if V.aDesBuffs() then
    y = y - 14; titre(F, T("Bouton de buffs"), y)
    local touche = texte(F, "", 11, C.gris); touche:SetPoint("TOPLEFT", MARGE + 128, y - 2)
    maj[#maj + 1] = function() local t = V.clair(GetBindingKey("CLICK CompagnonForeverUIBuff:LeftButton")); touche:SetText(t and T("Touche : ") .. (GetBindingText and GetBindingText(t) or t) or T("Une touche ? Échap, Raccourcis, Compagnon Forever UI.")) end
    y = y - 32
    if V.estPaladin() then
      local lb = 144; local qui = { unpack(V.CLASSES) }; qui[#qui + 1] = "TANK"
      for i, q in ipairs(qui) do
        local col, lig = (i - 1) % 4, math.floor((i - 1) / 4)
        local nom = q == "TANK" and "Tanks" or V.nomClasse(q)
        local b = case(F, lb, 40); b:SetPoint("TOPLEFT", MARGE + col * (lb + 6), y - lig * 46); b.icone:SetSize(26, 26)
        local haut = texte(b, nom, 11); local cc = RAID_CLASS_COLORS[q]; if cc then haut:SetTextColor(cc.r, cc.g, cc.b) else haut:SetTextColor(V.rgb(C.orClair)) end
        haut:SetPoint("TOPLEFT", 39, -6); haut:SetPoint("RIGHT", -5, 0); haut:SetWordWrap(false)
        b.texte:SetPoint("BOTTOMLEFT", 39, 6); b.texte:SetPoint("RIGHT", -5, 0)
        local function court(id) local n = V.nomSort(id) or ""; return (n:gsub("^Bénédiction d[eu]s? ?", ""):gsub("^Blessing of ", ""):gsub("^%l", string.upper)) end
        maj[#maj + 1] = function()
          local comme = q == "TANK" and V.perso().benedictions.TANK == "classe"; local x = not comme and V.benediction(q)
          b.icone:SetShown(x and true or false); if x then b.icone:SetTexture(V.iconeSort(x.solo)) end
          b.texte:SetText(comme and T("Comme leur classe") or x and court(x.solo) or T("Aucune")); b.texte:SetTextColor(V.rgb(x and C.encre or C.trait))
        end
        b:SetScript("OnClick", function()
          local choix, x = {}, V.benediction(q); local comme = q == "TANK" and V.perso().benedictions.TANK == "classe"
          for _, o in ipairs(V.benedictionsConnues()) do choix[#choix + 1] = { image(o.solo) .. V.nomSort(o.solo), x == o and not comme, function() V.reglerBenediction(q, o.cle) end } end
          if q == "TANK" then choix[#choix + 1] = { T("Comme leur classe"), comme, function() V.reglerBenediction(q, "classe") end } end
          choix[#choix + 1] = { T("Aucune"), not x and not comme, function() V.reglerBenediction(q, false) end }
          menu(b, nom, choix)
        end)
      end
      y = y - 3 * 46 + 2
    else
      local col = 0
      for _, f in ipairs(V.familles()) do
        if f.choix and (#f.choix > 1) then
          local b = case(F, 290, 28); b:SetPoint("TOPLEFT", MARGE + col * 302, y)
          maj[#maj + 1] = function() local e = V.etatFamille(f); b:montre(f.titre .. T(" : ") .. (e and V.nomSort(e) or T("aucun")), e and V.iconeSort(e), not e and C.trait or nil) end
          b:SetScript("OnClick", function()
            local choix, e = {}, V.etatFamille(f)
            for _, id in ipairs(f.choix) do if V.connu(id) then choix[#choix + 1] = { image(id) .. V.nomSort(id), e == id, function() V.reglerBuff(f.cle, id) end } end end
            choix[#choix + 1] = { T("Aucun"), not e, function() V.reglerBuff(f.cle, false) end }; menu(b, f.titre, choix)
          end)
        else
          local id = f.solo or f.choix[1]
          local b = coche(F, V.nomSort(id) .. (f.tank and " (tanks)" or ""), function() return V.etatFamille(f) end, function(v) V.reglerBuff(f.cle, v and (f.choix and id or true) or false) end); b:SetPoint("TOPLEFT", MARGE + col * 302, y - 3)
        end
        col = col + 1; if col == 2 then col = 0; y = y - 34 end
      end
      if col > 0 then y = y - 34 end
    end
  end

  -- affichage
  y = y - 14; titre(F, T("Affichage"), y); y = y - 32
  local D = V.db.cadres
  local t2 = texte(F, T("Taille"), 12); t2:SetPoint("TOPLEFT", MARGE, y - 5)
  local moins, plus = bouton(F, 26, 24), bouton(F, 26, 24); local val = texte(F, "", 12, C.orClair); val:SetJustifyH("CENTER"); val:SetWidth(46)
  moins:SetPoint("TOPLEFT", MARGE + 44, y); val:SetPoint("LEFT", moins, "RIGHT", 0, 0); plus:SetPoint("LEFT", val, "RIGHT", 0, 0)
  for _, z in ipairs({ { moins, "moins", -0.1 }, { plus, "plus", 0.1 } }) do local i = V.texture(z[1], z[2], "ARTWORK", 0, C.or_); i:SetSize(18, 18); i:SetPoint("CENTER"); z[1]:SetScript("OnClick", function() V.tailleCadres(math.floor((D.taille + z[3]) * 10 + 0.5) / 10); V.majReglages() end) end
  maj[#maj + 1] = function() val:SetText(math.floor(D.taille * 100 + 0.5) .. " %") end
  local function option(t, cle) return coche(F, t, function() return D[cle] end, function(v) D[cle] = v or nil; V.majCadres() end) end
  local a, b, c = option(T("En colonne"), "colonne"), option(T("Vie couleur de classe"), "classe"), option(T("Visibles en solo"), "seul")
  a:SetPoint("TOPLEFT", MARGE + 168, y - 1); b:SetPoint("TOPLEFT", MARGE + 282, y - 1); c:SetPoint("TOPLEFT", MARGE + 454, y - 1)
  y = y - 34
  local d = texte(F, T("Pour déplacer les cadres, tirez l'engrenage placé au-dessus d'eux."), 11, C.gris); d:SetPoint("TOPLEFT", MARGE, y)
  F:SetHeight(-y + 32)
  F:SetScript("OnShow", V.majCadres); F:SetScript("OnHide", V.majCadres)
end

function V.reglagesOuverts() return F and F:IsShown() end
function V.majReglages() if F and F:IsShown() then for _, f in ipairs(maj) do V.essai("réglages", f) end end end
function V.fermerReglages(combat) if F and F:IsShown() then F:Hide(); if combat then V.dire(T("les réglages se rouvriront après le combat avec /cfui cadres.")) end end end
function V.ouvrirReglages()
  if InCombatLockdown() then V.dire(T("attendez la fin du combat pour régler les cadres.")); return end
  if F and F:IsShown() then F:Hide(); return end
  -- les sorts appris depuis peuvent ajouter des lignes : on reconstruit à chaque ouverture si la liste a changé
  local cle = #V.sorts()
  if F and F.cle ~= cle then F = nil; maj = {} end
  if not F then construire(); F.cle = cle end
  F:Show(); V.majReglages()
end
