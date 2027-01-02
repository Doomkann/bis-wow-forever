-- Ce que fait chaque clic sur un cadre : 5 boutons de souris, seuls ou avec Maj, Ctrl ou Alt.
-- Les choix sont propres à chaque personnage. Le jeu interdit de les changer en combat : ils s'appliquent à la fin.
local _, V = ...
local T = V.T
V.BOUTONS = { T("Clic gauche"), T("Clic droit"), T("Molette"), T("Bouton 4"), T("Bouton 5") }
V.TOUCHES = { { "", T("Seul") }, { "shift-", T("Maj") }, { "ctrl-", "Ctrl" }, { "alt-", "Alt" } }
local TYPES = { cible = { T("Sélectionner"), "target" }, menu = { T("Menu du joueur"), "togglemenu" } }

-- réglages du personnage
function V.perso()
  local db = V.db; db.persos = db.persos or {}
  local cle = V.clair(UnitGUID("player")) or "?"
  local p = db.persos[cle]
  if not p then p = {}; db.persos[cle] = p end
  p.clics = p.clics or { ["1"] = { t = "cible" }, ["2"] = { t = "menu" } }
  p.buffs = p.buffs or {}; p.benedictions = p.benedictions or {}
  return p
end

-- texte et image d'un choix ; manque : sort que le personnage ne connaît pas (encore)
function V.decrireClic(c)
  if not c then return "" end
  if TYPES[c.t] then return TYPES[c.t][1] end
  local nom = V.nomSort(c.id) or T("Sort inconnu")
  return nom .. (c.rang and " (" .. c.rang .. ")" or ""), V.iconeSort(c.id), not V.connu(c.id)
end

-- les attributs d'un cadre, lus par le jeu au moment du clic
local function poser(b)
  local L = V.perso().clics
  for n = 1, #V.BOUTONS do for _, m in ipairs(V.TOUCHES) do
    local c = L[m[1] .. n]; local genre, sort = nil, nil
    if c then
      if TYPES[c.t] then genre = TYPES[c.t][2]
      else sort = c.exact and c.id or V.nomSort(c.id); genre = sort and "spell" or nil end       -- par son nom : toujours le rang le plus haut
    end
    b:SetAttribute(m[1] .. "type" .. n, genre); b:SetAttribute(m[1] .. "spell" .. n, sort)
  end end
end
V.poserClics = poser
function V.appliquerClics()
  if InCombatLockdown() then V.clicsEnAttente = true; return end
  V.clicsEnAttente = nil
  for _, c in ipairs(V.cadres) do poser(c) end
end

-- on doit toujours pouvoir sélectionner un joueur : si plus aucun clic ne le fait, le premier libre le prend
local function garderSelection(L)
  for _, c in pairs(L) do if c.t == "cible" then return end end
  for _, k in ipairs({ "ctrl-1", "alt-1", "shift-3", "3", "alt-3", "ctrl-3" }) do if not L[k] then L[k] = { t = "cible" }; return k end end
  L["ctrl-1"] = { t = "cible" }; return "ctrl-1"
end
local function nomClic(k) local m, n = k:match("^(%a*%-?)(%d)$"); for _, t in ipairs(V.TOUCHES) do if t[1] == m then return (m == "" and "" or t[2] .. " + ") .. V.BOUTONS[tonumber(n)]:lower() end end end
function V.choisirClic(k, c)
  local L = V.perso().clics; L[k] = c
  local mis = garderSelection(L)
  if mis then V.dire(T("« Sélectionner » est maintenant sur ") .. nomClic(mis) .. T(", pour toujours pouvoir cibler un joueur.")) end
  V.appliquerClics(); if V.majReglages then V.majReglages() end
end

-- réglage conseillé, avec ce que le personnage connaît. Pour chaque clic, le premier sort connu de la liste
local CONSEIL = {
  SHAMAN = { ["1"] = { 331 }, ["shift-1"] = { 8004 }, ["2"] = { 526 }, ["3"] = { 2870 }, ["shift-2"] = { 1064 }, ["shift-3"] = { 408521 } },
  PRIEST = { ["1"] = { 2060, 2054, 2050 }, ["shift-1"] = { 2061 }, ["2"] = { 527 }, ["3"] = { 552, 528 }, ["shift-2"] = { 139 }, ["shift-3"] = { 17 } },
  DRUID = { ["1"] = { 5185 }, ["shift-1"] = { 8936 }, ["2"] = { 2782 }, ["3"] = { 2893, 8946 }, ["shift-2"] = { 774 }, ["shift-3"] = { 18562 } },
  PALADIN = { ["1"] = { 19750, 635 }, ["shift-1"] = { 635 }, ["2"] = { 4987, 1152 }, ["3"] = { 1022 }, ["shift-2"] = { 20473 }, ["shift-3"] = { 1044 } },
  MAGE = { ["2"] = { 475 } },
}
function V.conseil() return CONSEIL[select(2, UnitClass("player"))] end
function V.appliquerConseil()
  local x = V.conseil(); if not x then return end
  local L = {}
  for k, ids in pairs(x) do for _, id in ipairs(ids) do if V.connu(id) then L[k] = { t = "sort", id = id }; break end end end
  if L["1"] then L["ctrl-1"] = { t = "cible" } else L["1"] = { t = "cible" } end
  if L["2"] then L["ctrl-2"] = { t = "menu" } else L["2"] = { t = "menu" } end
  V.perso().clics = L; V.appliquerClics(); if V.majReglages then V.majReglages() end
end

-- le menu de choix, ouvert en cliquant sur une case des réglages
function V.menuClic(case, k)
  MenuUtil.CreateContextMenu(case, function(_, m)
    m:CreateTitle(nomClic(k))
    m:CreateButton(T("Sélectionner le joueur"), function() V.choisirClic(k, { t = "cible" }) end)
    m:CreateButton(T("Menu du joueur"), function() V.choisirClic(k, { t = "menu" }) end)
    m:CreateButton(T("Ne rien faire"), function() V.choisirClic(k, nil) end)
    for g, x in ipairs(V.GENRES) do
      local titre = false
      for _, s in ipairs(V.sorts()) do if s.genre == g then
        if not titre then titre = true; m:CreateDivider(); m:CreateTitle(x[1]) end
        local b = m:CreateButton("|T" .. s.icone .. ":16:16:0:0:64:64:5:59:5:59|t " .. s.nom, function() V.choisirClic(k, { t = "sort", id = s.id }); return MenuResponse and MenuResponse.CloseAll end)
        if #s.rangs > 1 then
          b:CreateButton(T("Rang le plus haut, toujours à jour"), function() V.choisirClic(k, { t = "sort", id = s.id }) end)
          for i = #s.rangs, 1, -1 do local r = s.rangs[i]; b:CreateButton(r.sous or (T("Rang ") .. i), function() V.choisirClic(k, { t = "sort", id = r.id, exact = true, rang = r.sous }) end) end
        end
      end end
    end
    if m.SetScrollMode then m:SetScrollMode(460) end
  end)
end
-- un sort du grimoire déposé sur une case
function V.deposerClic(k)
  local genre, _, _, id = GetCursorInfo()
  if genre ~= "spell" or not id then return false end
  ClearCursor()
  if C_Spell.IsSpellPassive(id) then return true end
  V.choisirClic(k, { t = "sort", id = id }); return true
end
