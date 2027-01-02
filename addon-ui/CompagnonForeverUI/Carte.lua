-- Minicarte et suivi des quêtes.
local _, V = ...
local C = V.C

V.module("minicarte", "Minicarte", function()
  V.cacher(MinimapCompassTexture, MinimapCompassTextureUnderlay)
  -- deux filets d'or qui se croisent aux quatre points cardinaux (anneau.py), dans le calque du cadre d'origine ; la carte garde sa taille et ses réglages
  local a = V.texture(MinimapBackdrop, "anneau_carte", "OVERLAY", 3); a:SetSize(222, 222); a:SetPoint("CENTER", Minimap, "CENTER"); V.accroches.carte = MinimapBackdrop
  local z = MinimapCluster and MinimapCluster.ZoneTextButton
  if z then V.cacher(z.StateTexture); V.panneau(z, { petit = true, coin = 9, trait = 10, rang = -6, calque = "BORDER" }) end
  V.ecrire(MinimapZoneText, 12)      -- la couleur du lieu (sûr, contesté...) reste celle du jeu
  if TimeManagerClockTicker then V.ecrire(TimeManagerClockTicker, 12, "", C.encre) end
  local co = MinimapCluster and MinimapCluster.MinimapContainer and MinimapCluster.MinimapContainer.PlayerCoords
  if co then V.ecrire(co.CoordText, 11, "", C.gris) end
end)

V.module("quetes", "Suivi des quêtes", function()
  local function tete(h, principal)
    if not h or not h.Text then return end
    V.cacher(h.Background)
    local t = h:CreateTexture(nil, "BACKGROUND"); t:SetColorTexture(1, 1, 1, 1); t:SetHeight(1); t:SetPoint("BOTTOMLEFT", 4, 2); t:SetPoint("BOTTOMRIGHT", -4, 2)
    local r, g, b = V.rgb(C.or_)
    if t.SetGradient and CreateColor then t:SetGradient("HORIZONTAL", CreateColor(r, g, b, principal and 0.9 or 0.5), CreateColor(r, g, b, 0)) else t:SetColorTexture(r, g, b, 0.5) end
    V.ecrire(h.Text, principal and 15 or 13, "", C.orClair)
  end
  if ObjectiveTrackerFrame then tete(ObjectiveTrackerFrame.Header, true) end
  for _, n in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker", "ScenarioObjectiveTracker", "BonusObjectiveTracker", "WorldQuestObjectiveTracker", "AchievementObjectiveTracker", "AdventureObjectiveTracker", "ProfessionsRecipeTracker", "MonthlyActivitiesObjectiveTracker" }) do
    local m = _G[n]; if m then tete(m.Header) end
  end
end)
