-- Le bouton de buffs : chaque clic lance la prochaine amélioration manquante, sur la bonne personne. Hors combat seulement (règle du jeu).
local _, V = ...
local T = V.T
local C = V.C
local SANSMANA = { WARRIOR = true, ROGUE = true }
V.CLASSES = { "WARRIOR", "ROGUE", "HUNTER", "MAGE", "WARLOCK", "PRIEST", "DRUID", "PALADIN", "SHAMAN" }
-- solo : sort sur une personne ; groupe : version de groupe ; mana : seulement les classes à mana ; tank : seulement les tanks ;
-- choix : amélioration sur soi, parmi plusieurs ; arme : enchantement d'arme ; non : éteint au départ
local FAMILLES = {
  PRIEST = { { cle = "robustesse", solo = 1243, groupe = 21562 }, { cle = "esprit", solo = 14752, groupe = 27681, mana = true }, { cle = "ombre", solo = 976, groupe = 27683, non = true }, { cle = "feu", choix = { 588 } } },
  DRUID = { { cle = "marque", solo = 1126, groupe = 21849 }, { cle = "epines", solo = 467, tank = true } },
  MAGE = { { cle = "intelligence", solo = 1459, groupe = 23028, mana = true }, { cle = "armure", titre = T("Armure"), choix = { 6117, 7302, 168 } } },
  WARLOCK = { { cle = "armure", titre = T("Armure"), choix = { 706, 687 } } },
  SHAMAN = { { cle = "bouclier", titre = T("Bouclier"), choix = { 408510, 324 } }, { cle = "arme", titre = T("Arme"), choix = { 8232, 8024, 8033, 8017 }, arme = true, non = true } },
}
-- bénédictions : solo, supérieure. Salut n'en est plus une dans Forever
V.BENEDICTIONS = { { cle = "puissance", solo = 19740, groupe = 25782 }, { cle = "sagesse", solo = 19742, groupe = 25894 }, { cle = "rois", solo = 20217, groupe = 25898 }, { cle = "lumiere", solo = 19977, groupe = 25890 }, { cle = "sanctuaire", solo = 20911, groupe = 25899 } }
local DEPART = { WARRIOR = "puissance", ROGUE = "puissance", HUNTER = "puissance", TANK = "rois" }      -- les autres : Sagesse
local parCle = {}; for _, b in ipairs(V.BENEDICTIONS) do parCle[b.cle] = b end

local function maClasse() return select(2, UnitClass("player")) end
function V.estPaladin() return maClasse() == "PALADIN" end
-- les familles connues du personnage
function V.familles()
  local L = {}
  for _, f in ipairs(FAMILLES[maClasse()] or {}) do
    if f.choix then for _, id in ipairs(f.choix) do if V.connu(id) then L[#L + 1] = f; break end end
    elseif V.connu(f.solo) then L[#L + 1] = f end
  end
  return L
end
function V.aDesBuffs() return V.estPaladin() and V.benedictionsConnues()[1] ~= nil or #V.familles() > 0 end
function V.benedictionsConnues() local L = {}; for _, b in ipairs(V.BENEDICTIONS) do if V.connu(b.solo) then L[#L + 1] = b end end; return L end
-- la bénédiction choisie pour une classe (ou "TANK") ; false : aucune
function V.benediction(qui)
  local c = V.perso().benedictions[qui]
  if c == false then return false end
  local b = parCle[c or DEPART[qui] or "sagesse"]
  if b and V.connu(b.solo) then return b end
  if c then return false end
  return V.benedictionsConnues()[1] or false
end
-- état d'une famille : pour un choix, le sort retenu ; sinon vrai ou faux
function V.etatFamille(f)
  local e = V.perso().buffs[f.cle]
  if f.choix then
    if e and V.connu(e) then return e end
    if e == false or (e == nil and f.non) then return false end
    for _, id in ipairs(f.choix) do if V.connu(id) then return id end end
    return false
  end
  if e == nil then return not f.non end
  return e
end
function V.reglerBuff(cle, e) V.perso().buffs[cle] = e; V.revoirBuffs(); if V.majReglages then V.majReglages() end end
function V.reglerBenediction(qui, e) V.perso().benedictions[qui] = e; V.revoirBuffs(); if V.majReglages then V.majReglages() end end

-- ---------------------------------------------------------------- qui a quoi
local function unites()
  local L = {}
  if IsInRaid() then for i = 1, GetNumGroupMembers() do L[i] = { u = "raid" .. i, g = select(3, GetRaidRosterInfo(i)) } end
  else L[1] = { u = "player", g = 1 }; for i = 1, GetNumSubgroupMembers() do L[#L + 1] = { u = "party" .. i, g = 1 } end end
  local R = {}
  for _, x in ipairs(L) do
    local u = x.u
    if UnitExists(u) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
      x.classe = V.clair((select(2, UnitClass(u)))); x.moi = V.clair(UnitIsUnit(u, "player")) and true or false
      x.tank = V.clair(UnitGroupRolesAssigned(u)) == "TANK" or (GetPartyAssignment and V.clair(GetPartyAssignment("MAINTANK", u))) and true or false
      R[#R + 1] = x
    end
  end
  return R
end
-- l'amélioration est là, et pour encore un moment (un dixième de sa durée, 5 minutes au plus)
local function porte(u, id)
  local nom = id and V.nomSort(id); if not nom then return false end
  local a = C_UnitAuras.GetAuraDataBySpellName(u, nom, "HELPFUL"); if not a then return false end
  local fin, duree = V.clair(a.expirationTime), V.clair(a.duration)
  if not fin or fin == 0 or not duree then return true end
  return fin - GetTime() > math.min(300, duree * 0.1)
end
local ecartes = {}                                            -- "sort|joueur" -> heure : un lancer raté est remis à plus tard, pour passer au suivant
local function lancable(nom, x)
  if (ecartes[nom .. "|" .. x.u] or 0) > GetTime() then return false end
  if x.moi then return true end
  if not UnitIsVisible(x.u) then return false end
  local p = C_Spell.IsSpellInRange(nom, x.u); p = V.clair(p)
  return p ~= false and p ~= 0
end
local function utilisable(nom) local oui, mana = C_Spell.IsSpellUsable(nom); return oui or mana end          -- faux s'il manque le composant

-- ce qui manque : file = ce qu'on peut lancer, dans l'ordre ; manques = { [unité] = { noms } } ; loin = nombre hors de portée
function V.bilanBuffs()
  local file, manques, loin, total = {}, {}, 0, 0
  if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return file, manques, loin, total, true end
  local U = unites()
  -- L : les personnes à qui il manque le sort ; ensemble : clé des gens touchés par la version de groupe
  local function traiter(solo, groupe, L, seuil, ensemble, pour)
    local ns, ng = V.nomSort(solo), groupe and V.connu(groupe) and V.nomSort(groupe)
    local tas = {}
    for _, x in ipairs(L) do total = total + 1; manques[x.u] = manques[x.u] or {}; table.insert(manques[x.u], ns); local k = ensemble and ensemble(x) or 0; tas[k] = tas[k] or {}; table.insert(tas[k], x) end
    for k, T in pairs(tas) do
      local cible
      if ng and #T >= seuil and utilisable(ng) then for _, x in ipairs(T) do if lancable(ng, x) then cible = x; break end end end
      if cible then file[#file + 1] = { sort = ng, id = groupe, u = cible.u, qui = pour and pour(k) or T("Groupe ") .. k, n = #T, rang = 0 }
      else for _, x in ipairs(T) do
        if lancable(ns, x) then file[#file + 1] = { sort = ns, id = solo, u = x.u, qui = V.clair((UnitName(x.u))) or "", n = 1, rang = 1 } else loin = loin + 1 end
      end end
    end
  end
  if V.estPaladin() then
    for _, b in ipairs(V.benedictionsConnues()) do
      local L, T = {}, {}
      for _, x in ipairs(U) do
        local aPart = x.tank and V.perso().benedictions.TANK ~= "classe"
        local voulue = V.benediction(aPart and "TANK" or x.classe or "")
        if voulue == b and not porte(x.u, b.solo) and not porte(x.u, b.groupe) then
          -- un tank réglé autrement que sa classe passe après, seul : la bénédiction supérieure de sa classe effacerait la sienne
          if x.tank and V.benediction(x.classe or "") ~= b then T[#T + 1] = x else L[#L + 1] = x end
        end
      end
      traiter(b.solo, b.groupe, L, 2, function(x) return x.classe or "" end, V.nomClasse)
      traiter(b.solo, nil, T, 99)
      for i = #file, 1, -1 do if T[1] and file[i].rang == 1 then for _, x in ipairs(T) do if file[i].u == x.u then file[i].rang = 2 end end end end
    end
  end
  for _, f in ipairs(V.familles()) do
    local e = V.etatFamille(f)
    if e then
      if f.choix then
        local la
        if f.arme then la = not GetInventoryItemLink("player", INVSLOT_MAINHAND or 16) or C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND or 16) ~= nil else la = porte("player", e) end
        if not la and not UnitIsDeadOrGhost("player") then
          total = total + 1; local nom = V.nomSort(e)
          for _, x in ipairs(U) do if x.moi then manques[x.u] = manques[x.u] or {}; table.insert(manques[x.u], nom); if lancable(nom, x) then file[#file + 1] = { sort = nom, id = e, u = "player", moi = x.u, qui = T("Vous"), n = 1, rang = 3 } end end end
        end
      else
        local L = {}
        for _, x in ipairs(U) do
          if (not f.mana or not SANSMANA[x.classe or ""]) and (not f.tank or x.tank) and not porte(x.u, f.solo) and not porte(x.u, f.groupe) then L[#L + 1] = x end
        end
        traiter(f.solo, f.groupe, L, 3, function(x) return x.g or 1 end)
      end
    end
  end
  for i, x in ipairs(file) do x.i = i end
  table.sort(file, function(a, b) if a.rang ~= b.rang then return a.rang < b.rang end; return a.i < b.i end)
  return file, manques, loin, total
end
function V.nomClasse(c) return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c] or c end

-- ---------------------------------------------------------------- le bouton
local B, dernier, sale, suite, reussi = nil, nil, true, 0, 0
local etat = {}
BINDING_HEADER_COMPAGNONFOREVERUI = "Compagnon Forever UI"
_G["BINDING_NAME_CLICK CompagnonForeverUIBuff:LeftButton"] = T("Lancer le prochain buff manquant")

local function montrer()
  local x = etat.file and etat.file[1]
  local combat = InCombatLockdown()
  B.icone:SetTexture(V.iconeSort(x and x.id or B.repli)); B.icone:SetDesaturated(not x or combat); B.icone:SetAlpha(x and not combat and 1 or 0.4)
  B.nombre:SetText(x and not combat and etat.total > 1 and etat.total or "")
  local t, coul = "", C.gris
  if combat then t = T("Après le combat") elseif etat.secret then t = T("Indisponible ici") elseif x then t, coul = x.qui, C.orClair elseif (etat.loin or 0) > 0 then t = etat.loin .. T(" hors de portée") else t = T("Tous les buffs sont là") end
  B.texte:SetText(t); B.texte:SetTextColor(V.rgb(coul))
  B.eclat:SetShown(x ~= nil and not combat)
end
local function bulle()
  GameTooltip:SetOwner(B, "ANCHOR_TOPLEFT", 0, 6)
  local x = etat.file and etat.file[1]
  GameTooltip:AddLine(T("Buffs du groupe"), V.rgb(C.orClair))
  if x then GameTooltip:AddLine(T("Clic gauche : ") .. x.sort .. ", " .. x.qui, 1, 1, 1, true) end
  -- les noms, rangés par amélioration
  local par, ordre = {}, {}
  for u, L in pairs(etat.manques or {}) do for _, n in ipairs(L) do if not par[n] then par[n] = {}; ordre[#ordre + 1] = n end; table.insert(par[n], V.clair((UnitName(u))) or "?") end end
  table.sort(ordre)
  for _, n in ipairs(ordre) do table.sort(par[n]); local m = #par[n]; GameTooltip:AddLine(n .. T(" : ") .. table.concat(par[n], ", ", 1, math.min(8, m)) .. (m > 8 and T(" et ") .. m - 8 .. T(" autres") or ""), V.rgb(C.gris)) end
  GameTooltip:AddLine(T("Clic droit : choisir les buffs"), V.rgb(C.gris))
  GameTooltip:Show()
end
function V.revoirBuffs()
  if not B or InCombatLockdown() then return end
  sale = false
  etat.file, etat.manques, etat.loin, etat.total, etat.secret = V.bilanBuffs()
  local x = etat.file[1]
  B:SetAttribute("type1", x and "spell" or nil); B:SetAttribute("spell1", x and x.sort or nil); B:SetAttribute("unit", x and x.u or nil)
  dernier = x
  montrer()
  if V.marquer then V.marquer(etat.manques) end
  if GameTooltip:IsOwned(B) then bulle() end
end

function V.boutonBuffs(parent)
  B = CreateFrame("Button", "CompagnonForeverUIBuff", parent, "SecureActionButtonTemplate"); B:SetSize(28, 28)
  B:RegisterForClicks("AnyUp"); B:SetAttribute("useOnKeyDown", false)
  local f = V.familles()[1]; local b = V.benedictionsConnues()[1]
  B.repli = V.estPaladin() and b and b.solo or f and (f.solo or f.choix[1])
  B.icone = B:CreateTexture(nil, "ARTWORK"); B.icone:SetPoint("TOPLEFT", 2, -2); B.icone:SetPoint("BOTTOMRIGHT", -2, 2); B.icone:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  V.cadreIcone(B, B.icone)
  B.eclat = V.texture(B, "cell_bord", "OVERLAY", 2, C.or_); B.eclat:SetAllPoints(B)
  B.nombre = B:CreateFontString(nil, "OVERLAY"); V.ecrire(B.nombre, 11, "OUTLINE", "#ffffff"); B.nombre:SetPoint("BOTTOMRIGHT", -1, 1)
  B.texte = B:CreateFontString(nil, "OVERLAY"); V.ecrire(B.texte, 11, "", C.orClair); B.texte:SetPoint("LEFT", B, "RIGHT", 7, 0); B.texte:SetWordWrap(false); B.texte:SetJustifyH("LEFT"); B.texte:SetWidth(140)
  B:HookScript("OnEnter", bulle); B:HookScript("OnLeave", function() GameTooltip:Hide() end)
  B:HookScript("PostClick", function(_, quoi) if quoi == "RightButton" then V.ouvrirReglages() else B.clic = GetTime(); B.vise = dernier; sale = true; suite = 0.1 end end)

  local e = CreateFrame("Frame")
  for _, x in ipairs({ "UNIT_AURA", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_ROLES_ASSIGNED", "WEAPON_ENCHANT_CHANGED", "UNIT_CONNECTION" }) do pcall(e.RegisterEvent, e, x) end
  e:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player"); e:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
  e:SetScript("OnEvent", function(_, ev, u)
    if ev == "PLAYER_REGEN_DISABLED" then
      B:SetAttribute("type1", nil); B:SetAttribute("spell1", nil)          -- en combat, le bouton ne fait rien plutôt que de lancer un buff périmé
      etat = {}; montrer(); if V.marquer then V.marquer({}) end; C_Timer.After(0, montrer); return
    elseif ev == "UNIT_AURA" then
      if InCombatLockdown() then return end
      u = V.clair(u); if not u or not (u == "player" or u:find("^party%d") or u:find("^raid%d")) then return end
    elseif ev == "UNIT_SPELLCAST_SUCCEEDED" then reussi = GetTime()
    elseif ev == "UNIT_SPELLCAST_FAILED" then
      -- raté juste après un clic sur le bouton (et pas parce que le sort précédent n'est pas fini) : cette personne attendra 8 secondes
      local d = B.vise; if d and B.clic and GetTime() - B.clic < 0.6 and GetTime() - reussi > 1.6 then ecartes[d.sort .. "|" .. (d.moi or d.u)] = GetTime() + 8; B.vise = nil end
    end
    sale = true
  end)
  -- au plus 4 passages par seconde quand quelque chose change, et un toutes les 2 secondes pour la portée
  local t, lent = 0, 0
  e:SetScript("OnUpdate", function(_, d)
    t, lent, suite = t + d, lent + d, suite - d
    if t < 0.25 or suite > 0 then return end
    t = 0
    if InCombatLockdown() or not B:IsVisible() or not (sale or lent > 2) then return end
    lent = 0; V.essai("buffs", V.revoirBuffs)
  end)
  V.essai("buffs", V.revoirBuffs)
  return B
end
