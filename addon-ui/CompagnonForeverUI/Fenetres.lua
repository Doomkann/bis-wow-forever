-- Toutes les fenêtres du jeu : même cadre (ardoise et or), même titre, puis l'habillage commun du contenu (Communs.lua).
local _, V = ...
local C = V.C
local NOMS = [[AchievementFrame AddonList ArchaeologyFrame AuctionHouseFrame AuctionHouseMultisellProgressFrame BankCleanUpConfirmationPopup BankFrame CalendarFrame CharacterFrame ChatConfigFrame ClassTalentLoadoutCreateDialog ClassTalentLoadoutEditDialog ClassTalentLoadoutImportDialog
ChannelFrame ClassTrainerFrame CoinPickupFrame ColorPickerFrame CollectionsJournal CommunitiesAvatarPickerDialog CommunitiesFrame CommunitiesGuildLogFrame CommunitiesGuildNewsFiltersFrame CommunitiesGuildTextEditFrame CommunitiesSettingsDialog CommunitiesTicketManagerDialog ContainerFrameCombinedBags
ContainerFrame1 ContainerFrame2 ContainerFrame3 ContainerFrame4 ContainerFrame5 ContainerFrame6 ContainerFrame7 CraftFrame CurrencyTransferMenu DressUpFrame EditModeManagerFrame EncounterJournal FlightMapFrame FriendsFrame FriendsFriendsFrame GameMenuFrame GearManagerPopupFrame GossipFrame GroupLootFrame1 GroupLootFrame2 GroupLootFrame3 GroupLootFrame4
GroupLootHistoryFrame GuildBankFrame GuildBankPopupFrame GuildInviteFrame GuildRegistrarFrame HelpFrame HeroTalentsSelectionDialog InspectFrame InspectRecipeFrame ItemInteractionFrame ItemSocketingFrame ItemTextFrame KeyBindingFrame LFDRoleCheckPopup LFGDungeonReadyPopup LFGListApplicationDialog LFGListInviteDialog LFGReadyCheckPopup LFGParentFrame LootFrame
MacroFrame MacroPopupFrame MailFrame MerchantFrame OpenMailFrame PVEFrame PVPMatchResults PVPReadyDialog PetStableFrame PetitionFrame PlayerSpellsFrame ProfessionsBookFrame ProfessionsCustomerOrdersFrame ProfessionsFrame QuestFrame QuestLogFrame QuestLogPopupDetailFrame RaidInfoFrame ReadyCheckFrame ReportCheatingDialog
ReportFrame RolePollPopup SettingsPanel SideDressUpFrame SpellBookFrame StableFrame StackSplitFrame StaticPopup1 StaticPopup2 StaticPopup3 StaticPopup4 TabardFrame TaxiFrame TimeManagerFrame TradeFrame TradeSkillFrame TutorialFrame WorldMapFrame WorldStateScoreFrame]]
-- fenêtres que le jeu ouvre avec ShowUIPanel mais qui ne sont pas à habiller
local SAUF = { CompagnonForeverFrame = true }

local faits = setmetatable({}, { __mode = "k" })
local ouvertes = {}
function V.estFenetre(f) return faits[f] and true or false end
function V.fenetre(f)
  if not f or faits[f] or V.aNous[f] or (f.IsForbidden and f:IsForbidden()) then return end
  faits[f] = true; ouvertes[#ouvertes + 1] = f
  local b = f.BorderFrame and f.pinPools and f.BorderFrame or f         -- cartes : le cadre est par-dessus, le fond derrière
  faits[b] = true                                                       -- cette bordure n'est pas une fenêtre de plus : lui donner un fond voilerait la carte
  -- le filet doré passe au-dessus du contenu, comme la bordure du jeu
  local sur = V.nous(CreateFrame("Frame", nil, b)); sur:SetAllPoints(b)
  local n = b.NineSlice; local niveau = type(n) == "table" and n.GetFrameLevel and n:GetFrameLevel() or 0
  local p = b.PortraitContainer
  if p and p.portrait then sur:SetFrameLevel(math.max(1, p:GetFrameLevel() - 1))          -- sous le portrait : le filet ne le traverse pas
  else sur:SetFrameLevel(math.max(niveau, b:GetFrameLevel() + (b == f and not n and (f.Header and 0 or 12) or 1))) end
  V.panneau(f, { grand = true, alpha = 1, coin = 14, rang = -7, calque = "BORDER", rangFilet = -5, filetSur = sur })
  local t = b.TitleContainer and b.TitleContainer.TitleText; if t then V.ecrire(t, 14, "", C.orClair) end
  if p and p.portrait then
    -- le médaillon : un disque plein sous le portrait (rien du cadre ne transparaît), l'anneau par-dessus. Le masque rond du jeu est décalé de 2 vers le haut
    local d = V.texture(p, "disque", "BACKGROUND", 0, C.bas); d:SetSize(62, 62); d:SetPoint("CENTER", p.portrait, "CENTER", 0, 2)
    local a = V.texture(p, "anneau_portrait", "OVERLAY", 5); a:SetSize(66, 66); a:SetPoint("CENTER", p.portrait, "CENTER", 0, 2)
    local function suit() local v = p.portrait:IsShown() and p:IsShown(); a:SetShown(v); d:SetShown(v) end        -- rien quand la fenêtre n'a pas de portrait
    suit(); f:HookScript("OnShow", suit)
  end
  local function passe() if f:IsVisible() then V.essai(f:GetName() or "fenêtre", V.visite, f, true) end end
  f:HookScript("OnShow", function() passe(); C_Timer.After(0, passe) end)
  V.ouverture(b)
  passe()
end
-- le décor derrière le personnage : gardé, teinté et voilé d'ardoise
local voiles = {}
local function decorPersonnage(m, coins)
  if not m or voiles[m] then return end
  voiles[m] = true
  for _, t in ipairs(coins) do if t and t.SetVertexColor then t:SetVertexColor(0.50, 0.68, 0.80) end end
  local calque, rang = coins[1]:GetDrawLayer()
  local v = V.nous(m:CreateTexture(nil, calque, nil, math.min(7, (rang or 0) + 1))); v:SetPoint("TOPLEFT", coins[1], "TOPLEFT"); v:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT"); v:SetColorTexture(1, 1, 1, 1)
  if CreateColor then v:SetGradient("VERTICAL", CreateColor(0.027, 0.075, 0.10, 0.80), CreateColor(0.10, 0.17, 0.215, 0.42)) else v:SetAlpha(0) end
end
-- un portrait rond dans un onglet carré : on le recadre pour qu'il remplisse la case
local recadres = {}
local function recadre(t)
  if not t or recadres[t] then return end
  recadres[t] = true; local en = false
  local function suit() if en then return end; en = true; t:SetTexCoord(0.16, 0.84, 0.16, 0.84); en = false end
  hooksecurefunc(t, "SetTexCoord", suit); suit()
end
-- hauts faits : titre et points sont posés au-dessus de la fenêtre, on leur donne une plaque
local function hautsFaits()
  local h = AchievementFrame and AchievementFrame.Header; if not h or voiles[h] or not h.PointBorder then return end
  voiles[h] = true
  local t = V.decoupe(h, "plaque", "BACKGROUND", -1); t:SetPoint("TOPLEFT", h.PointBorder, "TOPLEFT", -50, 19); t:SetPoint("BOTTOMRIGHT", h.PointBorder, "BOTTOMRIGHT", 50, 4)
end
local function personnage()
  V.essai("hauts faits", hautsFaits)
  local m = CharacterModelScene
  if m and m.BackgroundTopLeft then V.essai("decor", decorPersonnage, m, { m.BackgroundTopLeft, m.BackgroundTopRight, m.BackgroundBotLeft, m.BackgroundBotRight }) end
  m = InspectModelFrame
  if m and m.BackgroundTopLeft then V.essai("decor", decorPersonnage, m, { m.BackgroundTopLeft, m.BackgroundTopRight, m.BackgroundBotLeft, m.BackgroundBotRight }) end
  recadre(CharacterFrameModeTab1 and CharacterFrameModeTab1.Icon); recadre(PaperDollSidebarTab1 and PaperDollSidebarTab1.Icon)
end
local function toutes()
  for n in NOMS:gmatch("%S+") do local f = _G[n]; if type(f) == "table" and f.GetObjectType then V.essai(n, V.fenetre, f) end end
end
local function revoir() for _, f in ipairs(ouvertes) do if f:IsVisible() then V.essai(f:GetName() or "fenêtre", V.visite, f, true) end end end
V.revoir = revoir

-- menus déroulants et clics droits. Le jeu recycle ses cadres de menu d'un menu et d'un sous-menu à l'autre : on n'accroche donc rien dedans.
-- Notre fond est un cadre à part, calé derrière le menu, qui le suit tant qu'il est ouvert
local fonds = {}
local function suitMenu(h)
  local m = h.menu
  if not m or not m:IsVisible() then h.menu = nil; h:Hide(); return end
  local s, n = m:GetFrameStrata(), m:GetFrameLevel()
  if h:GetFrameStrata() ~= s then h:SetFrameStrata(s) end
  if h:GetFrameLevel() ~= n then h:SetFrameLevel(n) end
end
local function menu(m)
  if not m or (m.IsForbidden and m:IsForbidden()) then return end
  for _, t in ipairs({ m:GetRegions() }) do if t:GetObjectType() == "Texture" and V.classe(V.nomDe(t) or "") == "NUL" then t:SetAlpha(0) end end
  local h
  for _, x in ipairs(fonds) do if x.menu == m then h = x end end
  if not h then for _, x in ipairs(fonds) do if not x.menu then h = x; break end end end
  if not h then
    h = V.nous(CreateFrame("Frame", nil, UIParent)); h:Hide(); fonds[#fonds + 1] = h
    V.panneau(h, { petit = true, coin = 10, rang = -7, alpha = 1, ombre = false }); h:SetScript("OnUpdate", suitMenu)
  end
  h.menu = m; h:SetAllPoints(m); h:SetFrameStrata(m:GetFrameStrata()); h:SetFrameLevel(m:GetFrameLevel()); h:Show()
end

V.module("fenetres", "Fenêtres du jeu", function()
  V.numeros()
  -- textes de quête clairs : c'est un réglage d'accessibilité du jeu, rendu tel quel à la déconnexion
  local avant = C_CVar and C_CVar.GetCVar("questTextContrast")
  if avant then pcall(C_CVar.SetCVar, "questTextContrast", "4") end
  toutes(); personnage()
  local e, prevu, t = CreateFrame("Frame"), false, 0
  e:RegisterEvent("ADDON_LOADED"); e:RegisterEvent("PLAYER_LOGOUT"); e:RegisterEvent("GLOBAL_MOUSE_UP")
  e:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_LOGOUT" then if avant then pcall(C_CVar.SetCVar, "questTextContrast", avant) end
    elseif ev == "GLOBAL_MOUSE_UP" then C_Timer.After(0, revoir)
    elseif not prevu then prevu = true; C_Timer.After(0, function() prevu = false; toutes(); personnage() end) end
  end)
  -- le contenu change pendant que la fenêtre est ouverte (pages, recherches) : un passage léger quatre fois par seconde
  e:SetScript("OnUpdate", function(_, d) t = t + d; if t > 0.25 then t = 0; revoir() end end)
  V.suivre("ShowUIPanel", function(f) if type(f) == "table" and f.GetName and f.NineSlice and not SAUF[f:GetName() or ""] and not (f:GetName() or ""):find("^CompagnonForever") then V.fenetre(f) end end)
  if Menu and Menu.GetManager then
    local g = Menu.GetManager()
    local function ouvre(_, _, d) local m = g:GetOpenMenu(); if m then menu(m); if d and d.AddMenuAcquiredCallback then pcall(d.AddMenuAcquiredCallback, d, menu) end end end
    V.suivre(g, "OpenMenu", ouvre); V.suivre(g, "OpenContextMenu", ouvre)
  end
end)
