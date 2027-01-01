-- Compagnon Forever : ordre des sorts. Met en surbrillance, dans les barres d'action, le prochain sort à lancer selon la spé.
-- L'addon montre, le joueur appuie : aucun sort n'est lancé à sa place.
--
-- En combat, le jeu cache une partie des données aux addons (valeurs « secrètes » : issecretvalue). Chaque lecture passe donc par val(),
-- et ce qui n'est pas lisible est suivi d'après les sorts que le joueur lance (UNIT_SPELLCAST_SUCCEEDED) : effets posés, recharges.
-- Vies et soins ne sont pas lisibles : pas de surbrillance pour les soigneurs, seulement la liste. /cf sorts : ce que l'addon arrive à lire.
local CF = CompagnonForever
local Tr = CF.Tr
local D, DATA = CompagnonForeverData, CompagnonForeverRota
local U = CF._ui
local C, text, skinButton, card, up, solid = U.C, U.text, U.skinButton, U.card, U.up, U.solid
local GOLD, GREEN, MUTED, WARN, TITLE7 = U.GOLD, U.GREEN, U.MUTED, "|cffff8a57", U.TITLE7
local R = {}
CF.rota = R

-- ce que veut dire chaque code de RotaData.lua
R.WHY = CF.late{ [""] = "dès qu'il est prêt", up = "à garder sur la cible", buff = "à garder sur vous", snd = "à garder sur vous (points de combo)", fin = "à 5 points de combo",
  proc = "quand il brille : effet déclenché", stack = "à monter au maximum, puis à entretenir", react = "dès que le jeu l'allume", exec = "cible sous 20 % de vie", undead = "sur les morts-vivants et les démons",
  rage = "avec la rage en trop", fill = "le reste du temps", burst = "à garder pour le bon moment", def = "en cas de danger", mana = "quand le mana baisse", totem = "à poser avant, puis à renouveler",
  hot = "sur le tank et ceux qui prennent des dégâts", aoe = "quand le groupe prend des dégâts", one = "sur une seule cible", urg = "en urgence" }
-- codes montrés dans la liste, jamais mis en surbrillance : c'est au joueur de choisir le moment
local MANUAL = { burst = true, def = true, mana = true, totem = true, hot = true, aoe = true, one = true, urg = true }
-- sorts qui partagent leur recharge
local SHARED = { ["shaman|Flame Shock"] = "choc", ["shaman|Earth Shock"] = "choc", ["hunter|Arcane Shot"] = "tir", ["hunter|Summon Hawk"] = "tir" }

local secret = issecretvalue or function() return false end
local function val(v) if v ~= nil and not secret(v) then return v end end
local function call(f, ...) if not f then return end; local ok, a, b = pcall(f, ...); if ok then return a, b end end

-------------------------------------------------------------------------------
-- Sorts du joueur
-------------------------------------------------------------------------------
local keyOf, knownId, nameOf = {}, {}, {}
function R.list(spec) return DATA and DATA.specs[spec or CF.mainSpec() or ""] end
function R.spec() return CF.mainSpec() or CF.spec() end
function R.healer(spec) local s = D.specs[spec or R.spec() or ""]; return s and s.role == "healer" or false end
local function spell(id)
  if C_Spell and C_Spell.GetSpellInfo then local s = call(C_Spell.GetSpellInfo, id); if s then return s.name, s.iconID, s.spellID end
  elseif GetSpellInfo then local ok, n, _, ic, _, _, _, sid = pcall(GetSpellInfo, id); if ok and n then return n, ic, sid end end
end
function R.name(key)
  if nameOf[key] then return nameOf[key][1], nameOf[key][2] end
  local s = DATA.spells[key]; local n, ic = spell(s[5][1]); if n then nameOf[key] = { n, ic } end
  return n or (CF.english and s[2] or s[1]), ic
end
local function has(id) return val(call(IsPlayerSpell, id)) or val(call(IsSpellKnown, id)) or val(call(C_SpellBook and C_SpellBook.IsSpellKnown, id)) or false end
-- meilleur rang connu, ou false
function R.known(key)
  local k = knownId[key]; if k ~= nil then return k end
  local s, out = DATA.spells[key], false
  local _, _, id = spell((R.name(key)))   -- par son nom, le jeu rend le rang le plus haut du grimoire
  if id and has(id) then out = id end
  if not out then for i = #s[5], 1, -1 do if has(s[5][i]) then out = s[5][i]; break end end end
  knownId[key] = out; return out
end
local function learn()
  wipe(keyOf); wipe(knownId)
  for _, spec in ipairs((D.classes[CF.classToken()] or {}).specs or {}) do for _, x in ipairs(R.list(spec) or {}) do for _, id in ipairs(DATA.spells[x[1]][5]) do keyOf[id] = x[1] end end end
end
local function keyFor(id)
  if not id then return end
  if keyOf[id] then return keyOf[id] end
  local n = spell(id); if not n then return end
  for _, k in pairs(keyOf) do if R.name(k) == n then keyOf[id] = k; return k end end
end

-------------------------------------------------------------------------------
-- Ce que le jeu laisse lire, et ce qu'on suit soi-même
-------------------------------------------------------------------------------
local last, dots, buffs, glow, casting, here = {}, {}, {}, {}, nil, "?"
local seen = { aura = false, cd = false, usable = false, power = false, combo = false, guid = false, cast = false }   -- lus au moins une fois en combat
local function fight() return InCombatLockdown and InCombatLockdown() or false end
local function note(k) if fight() then seen[k] = true end end
local function target() local g = val(call(UnitGUID, "target")); if g then note("guid"); return g end return here end
local function combo()
  local n = val(call(GetComboPoints, "player", "target")) or val(call(UnitPower, "player", 4)); if n then note("combo") end; return n
end
-- durée restante et charges d'un effet ; nil si le jeu ne dit rien
local function aura(unit, key)
  local f = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
  if f then
    local a = call(f, unit, (R.name(key)), unit == "player" and "HELPFUL" or "HARMFUL|PLAYER")
    if type(a) == "table" and not secret(a) then
      local e = val(a.expirationTime); if e then note("aura"); return e == 0 and 9999 or e - GetTime(), val(a.applications) or 1 end
    elseif a == nil and (not fight() or seen.aura) then return 0, 0 end
  elseif UnitAura and not fight() then
    for i = 1, 40 do local ok, n, _, c, _, _, e = pcall(UnitAura, unit, i, unit == "player" and "HELPFUL" or "HARMFUL|PLAYER"); if not ok or not n then break end; if val(n) == R.name(key) then return val(e) == 0 and 9999 or (val(e) or 0) - GetTime(), val(c) or 1 end end
    return 0, 0
  end
end
local function tracked(t, key) local x = t and t[key]; if x and x.e > GetTime() then return x.e - GetTime(), x.n end return 0, 0 end
local function onTarget(key)
  if casting == key then return 99, 99 end
  local e, n = aura("target", key); local te, tn = tracked(dots[target()], key)
  if e and (e > 0 or GetTime() - (last[key] or -9) > 1) then return e, math.max(n, tn) end
  return te, tn
end
local function onMe(key)
  if casting == key then return 99, 99 end
  local e, n = aura("player", key)
  if e then if not fight() then buffs[key] = { e = GetTime() + e, n = n } end; return e, n end
  if not buffs[key] then return key == "rogue|Slice and Dice" and 0 or 99, 1 end   -- inconnu en combat : ne pas insister
  return tracked(buffs, key)
end
local function ready(key, id)
  if casting == key and DATA.spells[key][3] > 0 then return false end
  local c = C_Spell and C_Spell.GetSpellCooldown and call(C_Spell.GetSpellCooldown, id)
  if type(c) == "table" and not secret(c) then
    local a = val(c.isActive); if a ~= nil then note("cd"); return not a or val(c.isOnGCD) == true end
    local s, d = val(c.startTime), val(c.duration); if s and d then note("cd"); return d <= 1.6 or s + d - GetTime() <= 0.3 end
  elseif GetSpellCooldown then
    local ok, s, d = pcall(GetSpellCooldown, id); s, d = val(s), val(d); if ok and s and d then note("cd"); return d <= 1.6 or s + d - GetTime() <= 0.3 end
  end
  return GetTime() - (last[SHARED[key] or key] or -9999) >= DATA.spells[key][3] - 0.3
end
-- utilisable maintenant ? deuxième valeur : il ne manque que le mana, la rage ou l'énergie. nil si le jeu ne dit rien
local function usable(id)
  local u, p
  if C_Spell and C_Spell.IsSpellUsable then u, p = call(C_Spell.IsSpellUsable, id) else u, p = call(IsUsableSpell, id) end
  u, p = val(u), val(p); if u == nil then return nil end
  note("usable"); return u and true or false, p and true or false
end
local function lit(key, id)
  if glow[key] then return true end
  return val(call(C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed, id)) or val(call(IsSpellOverlayed, id)) or false
end
local UNDEAD = { ["Mort-vivant"] = true, ["Démon"] = true, Undead = true, Demon = true }

-- prochain sort : le premier de la liste dont la condition est remplie
function R.next()
  local L = R.list(R.spec()); if not L or R.healer() then return end
  local wait
  for _, x in ipairs(L) do
    local key, code, n = x[1], string.match(x[2], "^(%a*):?(%d*)$"); n = tonumber(n)
    local id = not MANUAL[code] and R.known(key)
    if id then
      local u, poor = usable(id); local ok = u ~= false and ready(key, id)
      if code == "react" or code == "exec" then ok = ok and u == true end
      if code == "up" then local e = onTarget(key); ok = ok and e <= 1.5 and (not n or (combo() or 0) >= n)
      elseif code == "buff" then ok = ok and onMe(key) <= (fight() and 2 or 60) and (DATA.spells[key][4] > 0 or onMe(key) <= 0)
      elseif code == "snd" then ok = ok and onMe(key) <= 2 and (combo() or 0) >= 1
      elseif code == "fin" then ok = ok and (combo() or 0) >= n
      elseif code == "stack" then local e, c = onTarget(key); ok = ok and (c < n or (key ~= "mage|Arcane Blast" and key ~= "hunter|Summon Hawk" and e < 5))
      elseif code == "proc" then ok = ok and lit(key, id)
      elseif code == "undead" then ok = ok and (UNDEAD[val(call(UnitCreatureType, "target")) or ""] or false)
      elseif code == "rage" then local p = val(call(UnitPower, "player")); if p then note("power") end; ok = ok and p ~= nil and p >= 60 end
      if ok then return key, id end
      if code == "fill" and poor then wait = { key, id } end   -- rien d'autre à faire : attendre l'énergie
    end
  end
  if wait then return wait[1], wait[2] end
end

local function cast(key)
  local t, s = GetTime(), DATA.spells[key]; last[key] = t; if SHARED[key] then last[SHARED[key]] = t end
  local cp, dur = combo() or 5, s[4]
  if key == "rogue|Slice and Dice" then dur = 6 + 3 * cp elseif key == "rogue|Rupture" then dur = 6 + 2 * cp end
  local g = target(); dots[g] = dots[g] or {}
  local o = dots[g][key]; dots[g][key] = { e = t + (dur > 0 and dur or 0), n = (o and o.e > t and o.n or 0) + 1 }
  buffs[key] = { e = dur > 0 and t + dur or t + 9999, n = 1 }
end

-------------------------------------------------------------------------------
-- Surbrillance sur les barres d'action, et petite icône déplaçable
-------------------------------------------------------------------------------
local BARS = { { "ActionButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "MultiBarBottomRightButton", 12 }, { "MultiBarRightButton", 12 }, { "MultiBarLeftButton", 12 }, { "MultiBar5Button", 12 }, { "MultiBar6Button", 12 }, { "MultiBar7Button", 12 },
  { "BonusActionButton", 12 }, { "BT4Button", 180 }, { "DominosActionButton", 168 } }
local frames, where, stale
local function collect()
  frames = {}
  for _, b in ipairs(BARS) do for i = 1, b[2] do local f = _G[b[1] .. i]; if f then frames[#frames + 1] = f end end end
  for bar = 1, 10 do for i = 1, 12 do local f = _G["ElvUI_Bar" .. bar .. "Button" .. i]; if f then frames[#frames + 1] = f end end end
end
local function slotOf(f) return tonumber(f.action) or tonumber(f._state_action) or (f.GetAttribute and tonumber(val(call(f.GetAttribute, f, "action")))) end
local function find(key)
  if not where or stale then
    stale = nil; where = {}; if not frames then collect() end
    for _, f in ipairs(frames) do
      local slot = slotOf(f); local ok, kind, id, sub
      if slot then ok, kind, id, sub = pcall(GetActionInfo, slot) end
      if ok and kind == "macro" and sub ~= "spell" then id = call(GetMacroSpell, id) elseif ok and kind ~= "spell" and kind ~= "macro" then id = nil end
      local k = ok and id and keyFor(val(id)); if k then where[k] = where[k] or {}; table.insert(where[k], f) end
    end
  end
  for _, f in ipairs(where[key] or {}) do if f:IsVisible() then return f end end
end
local halo, icon, now = nil, nil, {}
local function pulse(tex) if tex.CreateAnimationGroup then local g = tex:CreateAnimationGroup(); local a = g and g.CreateAnimation and g:CreateAnimation("Alpha"); if a and a.SetFromAlpha then a:SetFromAlpha(0.45); a:SetToAlpha(1); a:SetDuration(0.45); g:SetLooping("BOUNCE"); g:Play() end end end
local function buildHalo()
  halo = CreateFrame("Frame", nil, UIParent); halo:SetFrameStrata("HIGH"); halo:Hide()
  local t = halo:CreateTexture(nil, "OVERLAY"); t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if t.SetBlendMode then t:SetBlendMode("ADD") end; t:SetVertexColor(1, 0.82, 0.3); t:SetPoint("CENTER"); halo.t = t; pulse(t)
end
local function buildIcon()
  icon = CreateFrame("Frame", "CompagnonForeverNextSpell", UIParent); icon:SetSize(54, 54); icon:SetFrameStrata("MEDIUM"); icon:EnableMouse(true); icon:SetMovable(true); icon:RegisterForDrag("LeftButton"); icon:SetClampedToScreen(true)
  U.fill(icon, "#000000"); icon.e = U.border(icon, "#d9bd84")
  icon.i = icon:CreateTexture(nil, "ARTWORK"); icon.i:SetPoint("TOPLEFT", 2, -2); icon.i:SetPoint("BOTTOMRIGHT", -2, 2); icon.i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  icon:SetScript("OnDragStart", function(s) s:StartMoving() end)
  icon:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local a, _, b, x, y = s:GetPoint(); if a and x then CF.db.rotaPos = { a, b or a, x, y } end end)
  local p = CF.db.rotaPos; if p then icon:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else icon:SetPoint("CENTER", 0, -170) end; icon:Hide()
end
function R.on() return CF.char and CF.char.rota == true and DATA ~= nil and R.list(R.spec()) ~= nil and not R.healer() end
function R.iconOn() return CF.char and CF.char.rotaIcon ~= false end
local function hostile() return val(call(UnitExists, "target")) and val(call(UnitCanAttack, "player", "target")) and not val(call(UnitIsDead, "target")) or false end
function R.show()
  -- hors combat, mes effets sont lisibles : on les note pour la suite
  if not fight() and GetTime() - (R.scanAt or -9) > 2 then R.scanAt = GetTime(); for _, x in ipairs(R.list(R.spec())) do if x[2] == "buff" then onMe(x[1]) end end end
  local key, id
  if hostile() and not val(call(UnitIsDead, "player")) then key, id = R.next() end
  R.current = key
  local f = key and find(key)
  if f then
    if not halo then buildHalo() end
    if now.f ~= f then now.f = f; halo:ClearAllPoints(); halo:SetAllPoints(f); local w = (f:GetWidth() or 36) * 1.8; halo.t:SetSize(w, w) end
    halo:Show()
  elseif halo then halo:Hide(); now.f = nil end
  local page = CF.page and CF.page() == 8
  if R.iconOn() and (key or page) then
    if not icon then buildIcon() end
    local _, ic = R.name(key or R.list(R.spec())[1][1]); icon.i:SetTexture(ic); icon:SetAlpha(key and 1 or 0.6); icon:Show()
  elseif icon then icon:Hide() end
end
local ev, tick = CreateFrame("Frame"), CreateFrame("Frame")
tick:Hide(); tick.t = 0
tick:SetScript("OnUpdate", function(s, e)
  s.t = s.t + e; if s.t < 0.12 then return end; s.t = 0
  local ok, err = pcall(R.show); if not ok then R.err = tostring(err); R.errs = (R.errs or 0) + 1; if R.errs > 20 then CF.char.rota = false; R.apply(); print(GOLD .. Tr"Compagnon Forever|r : " .. Tr"l'aide aux sorts s'est arrêtée après une erreur. Tapez /cf sorts et envoyez le texte.") end end
end)
-- met en marche ou arrête tout : rien ne tourne quand l'aide est coupée
function R.apply()
  if R.on() then tick:Show() else tick:Hide(); if halo then halo:Hide() end; if icon then icon:Hide() end; now.f = nil end
end
function R.toggle() CF.char.rota = not CF.char.rota or nil; R.errs = 0; learn(); R.apply() end

for _, e in ipairs({ "PLAYER_LOGIN", "SPELLS_CHANGED", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" }) do pcall(ev.RegisterEvent, ev, e) end
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED" }) do if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, e, "player") else pcall(ev.RegisterEvent, ev, e) end end
ev:SetScript("OnEvent", function(_, e, a1, _, a3)
  if not DATA then return end
  if e == "PLAYER_LOGIN" then C_Timer.After(3, function() learn(); R.apply() end); return end
  if not (CF.char and CF.char.rota) then return end
  if e == "SPELLS_CHANGED" then learn(); stale = true
  elseif e == "PLAYER_TARGET_CHANGED" then here = "c" .. GetTime()   -- cible sans identifiant lisible : on repart de zéro
  elseif e == "PLAYER_REGEN_ENABLED" then wipe(dots); casting = nil
  elseif string.sub(e, 1, 17) == "SPELL_ACTIVATION_" then local k = keyFor(val(a1)); if k then glow[k] = string.find(e, "SHOW", 1, true) and true or nil end
  elseif string.sub(e, 1, 15) == "UNIT_SPELLCAST_" then
    if val(a1) ~= "player" then return end
    local k = keyFor(val(a3)); if k and fight() then seen.cast = true end
    if e == "UNIT_SPELLCAST_START" then casting = k elseif e == "UNIT_SPELLCAST_SUCCEEDED" then casting = nil; if k then cast(k) end else casting = nil end
  else stale = true end
end)

-- /cf sorts : à copier si la surbrillance ne suit pas
function R.diag()
  local L = {}; local function P(k, v) L[#L + 1] = k .. " : " .. tostring(v) end
  P("Version", CF.VERSION); P("Spé", tostring(R.spec())); P("Aide", CF.char.rota and "oui" or "non"); P("Erreur", R.err or "aucune")
  local s = {}; for _, k in ipairs({ "cast", "usable", "cd", "aura", "guid", "combo", "power" }) do s[#s + 1] = k .. "=" .. (seen[k] and "oui" or "non") end
  P("Lu en combat", table.concat(s, ", ")); P("issecretvalue", tostring(issecretvalue ~= nil)); if not frames then collect() end; P("Boutons trouvés", #frames)
  for _, x in ipairs(R.list(R.spec()) or {}) do local id = R.known(x[1]); L[#L + 1] = "  " .. R.name(x[1]) .. " [" .. x[2] .. "] " .. (id and ("connu " .. id .. ", bouton " .. (find(x[1]) and "oui" or "non")) or "non connu") end
  return table.concat(L, "\n")
end

-------------------------------------------------------------------------------
-- Page « Ordre des sorts »
-------------------------------------------------------------------------------
local P
function R.build(page)
  P = page
  local a = card(page, Tr"Aide à l'ordre des sorts"); a:SetPoint("TOPLEFT", 12, -8); a:SetSize(330, 600)
  P.big = skinButton(a, 306, 40, "", function() R.toggle(); R.refresh() end, 14, TITLE7); P.big:SetPoint("TOPLEFT", 12, -34)
  P.ic = skinButton(a, 306, 26, "", function() CF.char.rotaIcon = not R.iconOn(); R.refresh() end, 11); P.ic:SetPoint("TOPLEFT", 12, -80)
  P.ic.tip = Tr"Une icône au milieu de l'écran montre aussi le prochain sort. Ouvrez cette page et glissez l'icône pour la déplacer."
  P.tx = text(a, 12, C.ink); P.tx:SetPoint("TOPLEFT", 14, -122); P.tx:SetWidth(302); P.tx:SetWordWrap(true); P.tx:SetSpacing(3); P.tx:SetJustifyV("TOP")
  local b = card(page, Tr"Ordre de priorité"); b:SetPoint("TOPLEFT", 350, -8); b:SetSize(494, 600); P.right = b
  P.rows = CF.guildUI.rows(b, 13, 40, 474, function(r)
    r.k = text(r, 14, C.gold, TITLE7); r.k:SetPoint("LEFT", 12, 0); r.k:SetWidth(24)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(30, 30); r.ic:SetPoint("LEFT", 42, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.n = text(r, 13, C.ink); r.n:SetPoint("TOPLEFT", 82, -5); r.n:SetWidth(300); r.s = text(r, 11, C.muted); r.s:SetPoint("TOPLEFT", 82, -22); r.s:SetWidth(300)
    r.t = text(r, 10, C.muted); r.t:SetPoint("RIGHT", -10, 0); r.t:SetJustifyH("RIGHT")
    r.tip = function(self) local id = R.known(self.x[1]) or DATA.spells[self.x[1]][5][1]; GameTooltip:SetOwner(self, "ANCHOR_LEFT"); if not (GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, id)) then GameTooltip:AddLine((R.name(self.x[1]))) end; GameTooltip:Show() end
  end); P.rows.f:SetPoint("TOPLEFT", 10, -32)
  P.none = text(b, 12, C.muted); P.none:SetPoint("TOP", 0, -220); P.none:SetWidth(360); P.none:SetWordWrap(true); P.none:SetJustifyH("CENTER")
  P.src = text(b, 10, C.muted); P.src:SetPoint("BOTTOMLEFT", 12, 10)
end
function R.refresh()
  if not P or not P.rows then return end
  local spec = R.spec(); local L, heal, on = R.list(spec), R.healer(spec), CF.char.rota == true
  local can = L ~= nil and not heal
  P.big:SetLabel(not can and Tr"Pas de surbrillance pour cette spé" or on and Tr"Surbrillance activée" or Tr"Activer la surbrillance"); P.big:Style(not can and "dark" or on and "green" or "plate"); P.big.tip = can and (on and Tr"Cliquez pour la couper." or Tr"Cliquez pour l'activer, sur ce personnage.") or nil; if P.big.SetEnabled then P.big:SetEnabled(can) end
  P.ic:SetLabel(R.iconOn() and Tr"Icône du prochain sort : oui" or Tr"Icône du prochain sort : non"); if can then P.ic:Show() else P.ic:Hide() end
  P.tx:SetText(heal and Tr"En combat, le jeu ne montre pas la vie des joueurs aux addons. Impossible donc de dire qui soigner, ni avec quel sort.\n\nLa liste de droite donne quand même l'ordre conseillé par le guide, du plus urgent au plus courant." or
    Tr"Quand vous ciblez un ennemi, le prochain sort à lancer brille en doré dans vos barres d'action.\n\nL'addon lit la liste de droite de haut en bas et s'arrête au premier sort possible : recharge finie, effet absent de la cible, effet déclenché.\n\nVous gardez la main : l'addon montre, il n'appuie jamais à votre place.\n\n|cffe8c26aÀ savoir|r\n- Le sort doit être dans une de vos barres.\n- Les sorts marqués « à vous de choisir » ne brillent pas : gros temps de recharge, défense, mana.\n- C'est un guide pour une seule cible. Votre raid peut demander autre chose.\n- Le jeu cache certaines données en combat : l'addon suit alors les sorts que vous lancez. Un sort raté ou résisté peut donc être compté.")
  P.right.title:SetText(up(Tr"Ordre de priorité") .. "  ·  " .. up(CF.specShort(spec)))
  P.none:SetText(not L and Tr"Pas d'ordre relevé pour cette spé." or ""); P.src:SetText(L and (Tr"Guide de wowtbc.gg, relevé le " .. DATA.read:gsub("^(%d+)-(%d+)-(%d+)$", CF.english and "%1-%2-%3" or "%3/%2/%1") .. ".") or "")
  P.rows:set(L or {}, function(r, x)
    local code = string.match(x[2], "^%a*"); local n, ic = R.name(x[1]); local id = R.known(x[1])
    local i = 0; for j, y in ipairs(L) do if y == x then i = j end end
    r.k:SetText(i); r.ic:SetTexture(ic or "Interface\\Icons\\INV_Misc_QuestionMark"); r.ic:SetDesaturated(not id); r.ic:SetAlpha(id and 1 or 0.5)
    r.n:SetText((id and "" or MUTED) .. n .. (id and "" or "|r")); r.s:SetText(R.WHY[code == "up" and x[2] ~= "up" and "fin" or code] or "")
    r.t:SetText(not id and (WARN .. Tr"pas encore appris|r") or (not heal and MANUAL[code]) and (GOLD .. Tr"à vous de choisir|r") or "")
  end)
  R.apply()
end
