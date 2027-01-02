-- La police de l'addon dans toute l'interface : on la donne aux styles de texte du jeu, tailles et couleurs d'importance conservées.
local _, V = ...
local SAUF = { "^Chat", "^CombatLog", "^Console", "^IME", "^System_IME", "^Commentator", "^Glue", "^Splash", "NamePlate" }   -- le chat garde la taille choisie par le joueur, les plaques de nom la police du jeu
V.module("polices", "Police de l'interface", function()
  if not V.LATIN then return end       -- notre police n'a que l'alphabet latin
  if not GetFonts then return end
  local L = {}
  for _, nom in ipairs(GetFonts()) do
    local o = _G[nom]; local garde = type(o) == "table" and o.GetFont and o.SetFont
    if garde then for _, p in ipairs(SAUF) do if nom:find(p) then garde = false end end end
    if garde then local _, taille, style = o:GetFont(); if taille and taille > 0 then L[#L + 1] = { o, taille, style or "" } end end
  end
  -- deux passes : on lit toutes les tailles avant d'en changer une seule, car ces styles héritent les uns des autres
  local function donne(ecart) for _, x in ipairs(L) do pcall(x[1].SetFont, x[1], V.POLICE, x[2] + (ecart or 0), x[3]) end end
  local couleurs = {}
  for _, x in ipairs(L) do couleurs[#couleurs + 1] = { x[1], V.couleurTexte(x[1]:GetTextColor()) } end
  donne()
  for _, c in ipairs(couleurs) do if c[2] then c[1]:SetTextColor(c[2], c[3], c[4]) end end
  for _, s in ipairs({ 0.3, 1, 3, 10 }) do C_Timer.After(s, function() donne(0.01); donne() end) end   -- la police arrive parfois en retard
end)
