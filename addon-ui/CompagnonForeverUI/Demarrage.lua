-- Lancement, combat, commande /cfui.
local _, V = ...
local T = V.T
local OR, FIN = "|cffe6cd98", "|r"
local function dire(t) print(OR .. "Compagnon Forever UI" .. FIN .. T(" : ") .. t) end
V.dire = dire

local e, lance = CreateFrame("Frame"), false
local sonde = UIParent:CreateFontString(nil, "OVERLAY"); sonde:SetFont(V.POLICE, 12, ""); sonde:SetPoint("TOPLEFT"); sonde:SetAlpha(0.01); pcall(sonde.SetText, sonde, ".")   -- fait charger la police au plus tôt
for _, x in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do e:RegisterEvent(x) end
local function go()
  if lance then return end
  lance = true
  for _, m in ipairs(V.modules) do if not (V.db.non and V.db.non[m.nom]) then V.essai(m.nom, m.f) end end
  if not V.actif("groupe") then V.portraitsGroupe() end
  for _, s in ipairs({ 0.3, 1, 3, 10, 30 }) do C_Timer.After(s, V.relire) end
  if #V.erreurs > 0 then dire(#V.erreurs .. T(" élément(s) n'ont pas pu être habillés. Tapez /cfui diag et envoyez le texte.")) end
end
e:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_LOGIN" then
    CompagnonForeverUIDB = CompagnonForeverUIDB or {}; V.db = CompagnonForeverUIDB
    if V.db.coupe then dire(T("coupée, c'est l'interface du jeu. /cfui pour la remettre.")); return end
    -- jamais pendant un combat (rechargement en plein combat) : on attend la fin
    if InCombatLockdown() then V.attend = true; dire(T("s'installe à la fin du combat.")) else go() end
    if not V.db.vu then V.db.vu = true; dire(T("chargée. /cfui pour revenir à l'interface du jeu, /cfui aide pour le détail.")) end
  elseif ev == "PLAYER_REGEN_ENABLED" then
    if V.attend then V.attend = nil; go() end
    V.enCombat(false)
    if V.auGroupe then V.essai("groupe", V.auGroupe) end
  elseif ev == "PLAYER_REGEN_DISABLED" then
    if lance then V.enCombat(true) end
  elseif lance and V.auGroupe and not InCombatLockdown() then C_Timer.After(0.1, function() if not InCombatLockdown() then V.essai("groupe", V.auGroupe) end end) end
end)

SLASH_COMPAGNONFOREVERUI1 = "/cfui"
SlashCmdList.COMPAGNONFOREVERUI = function(msg)
  msg = strlower(strtrim(msg or "")); local db = V.db or {}
  if msg == "" then
    if InCombatLockdown() then dire(T("attendez la fin du combat.")); return end
    db.coupe = not db.coupe or nil; ReloadUI(); return
  elseif msg == "cadres" or msg == "frames" then
    if lance and V.actif("groupe") then V.ouvrirReglages() else dire(T("les cadres de groupe sont coupés. /cfui groupe, puis /reload, pour les remettre.")) end
    return
  elseif msg == "diag" then
    local v, b = GetBuildInfo(); dire("version 0.6.1, " .. T("jeu ") .. tostring(v) .. " (" .. tostring(b) .. "), " .. #V.erreurs .. T(" erreur(s)"))
    for _, x in ipairs(V.erreurs) do print("  " .. x) end
    return
  end
  for _, m in ipairs(V.modules) do
    if msg == m.nom or msg == V.ANGLAIS[m.nom] then
      db.non = db.non or {}; db.non[m.nom] = not db.non[m.nom] or nil
      dire(T(m.titre) .. T(" : ") .. (db.non[m.nom] and T("interface du jeu") or T("style Compagnon")) .. T(". /reload pour voir le changement.")); return
    end
  end
  dire(T("/cfui : passer de cette interface à celle du jeu, et inversement."))
  print(T("  /cfui cadres : régler les cadres de groupe et de raid (clics, buffs, affichage)."))
  print(T("  /cfui diag : liste des erreurs à envoyer."))
  print(T("  Pour couper un seul élément, tapez son nom, puis /reload :"))
  for _, m in ipairs(V.modules) do print("  /cfui " .. (V.FR and m.nom or V.ANGLAIS[m.nom] or m.nom) .. T(" : ") .. T(m.titre) .. ((db.non and db.non[m.nom]) and T(" (coupé)") or "")) end
end
