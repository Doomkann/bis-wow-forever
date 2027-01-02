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
  for _, spec in ipairs((D.classes[CF.classToken()] or {}).specs or {}) do for _, L in ipairs({ R.list(spec) or {}, DATA.aoe and DATA.aoe[spec] or {} }) do for _, x in ipairs(L) do for _, id in ipairs(DATA.spells[x[1]][5]) do keyOf[id] = x[1] end end end end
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
local durOf = {}   -- durées relevées dans le jeu (les talents les changent), sinon celles de RotaData
local castEnd, gcdEnd = 0, 0
local castId       -- numéro de l'incantation en cours : l'échec d'une autre touche ne l'arrête pas
local sim          -- { clé, temps } : on suppose ce sort lancé, pour trouver le suivant
local seen = { aura = false, cd = false, usable = false, power = false, combo = false, guid = false, cast = false, range = false, plates = false }   -- lus au moins une fois en combat
-- affaiblissements communs à tout le raid : peu importe qui les a posés
local COMMON = { ["warrior|Sunder Armor"] = true, ["warrior|Demoralizing Shout"] = true, ["warrior|Thunder Clap"] = true, ["druid|Faerie Fire"] = true, ["druid|Demoralizing Roar"] = true, ["warlock|Curse of the Elements"] = true, ["hunter|Hunter's Mark"] = true }
-- l'effet posé ne porte pas le nom du sort : suivi par l'addon seulement
local BLIND = { ["mage|Scorch"] = true, ["mage|Arcane Blast"] = true, ["hunter|Summon Hawk"] = true }
-- sorts qui n'occupent pas le temps de recharge commun, points de combo gagnés, effets dont la durée dépend des points
local FREE = { ["warrior|Bloodrage"] = true, ["warrior|Heroic Strike"] = true, ["druid|Maul"] = true, ["warrior|Shield Block"] = true, ["rogue|Cold Blood"] = true }
local BUILD = { ["rogue|Sinister Strike"] = 1, ["rogue|Mutilate"] = 2, ["rogue|Hemorrhage"] = 1, ["rogue|Ghostly Strike"] = 1, ["rogue|Backstab"] = 1, ["rogue|Garrote"] = 1, ["rogue|Premeditation"] = 2, ["druid|Shred"] = 1, ["druid|Rake"] = 1 }
local BYCOMBO = { ["rogue|Slice and Dice"] = { 6, 3 }, ["rogue|Rupture"] = { 6, 2 } }
local ENERGY = { assa = true, combat = true, sub = true, cat = true }
local function fight() return InCombatLockdown and InCombatLockdown() or false end
local readable = {}   -- effets vraiment lus pendant ce combat : seuls ceux-là peuvent être dits « absents »
local function note(k) if fight() then seen[k] = true end end
local function target() local g = val(call(UnitGUID, "target")); if g then note("guid"); return g end return here end
local lastCombo, comboAt = 0, -9   -- le jeu a parfois déjà repris les points quand il annonce le coup de grâce
local function combo()
  local n = val(call(GetComboPoints, "player", "target")) or val(call(UnitPower, "player", 4)); if n then note("combo"); if n > 0 then lastCombo, comboAt = n, GetTime() end end
  if sim and n then if sim.spend then return 0 end; return math.min(5, n + (BUILD[sim.key] or 0)) end
  return n
end
local function power(kind) local p = val(call(UnitPower, "player", kind)); if p then note("power") end; return p end
-- temps d'incantation du moment (hâte et talents compris quand le jeu le dit)
local castOf = {}
local function castTime(key, id, code)
  if code == "proc" then return 0 end
  local c = castOf[id]; if c and GetTime() - c[2] < 1 then return c[1] end
  local s = C_Spell and C_Spell.GetSpellInfo and call(C_Spell.GetSpellInfo, id); local ms = type(s) == "table" and val(s.castTime)
  c = { ms and ms / 1000 or DATA.spells[key][6] or 0, GetTime() }; castOf[id] = c; return c[1]
end
-- dans combien de temps le joueur pourra lancer autre chose : fin du sort en cours ou du temps de recharge commun
local function ahead()
  local t = GetTime(); local h = math.max(casting and castEnd - t or 0, gcdEnd - t, 0)
  return math.min(6, h + (sim and sim.t or 0))
end
-- durée restante et charges d'un effet ; nil si le jeu ne dit rien
local function aura(unit, key)
  local f = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
  local filter = unit == "player" and "HELPFUL" or COMMON[key] and "HARMFUL" or "HARMFUL|PLAYER"
  if f then
    local a = call(f, unit, (R.name(key)), filter)
    if type(a) == "table" and not secret(a) then
      local d = val(a.duration); if d and d > 0 and not BYCOMBO[key] and not COMMON[key] then durOf[key] = d end
      local e = val(a.expirationTime); if e then note("aura"); if fight() then readable[unit .. key] = true end; return e == 0 and 9999 or e - GetTime(), val(a.applications) or 1 end
    elseif a == nil and (not fight() or readable[unit .. key]) then return 0, 0 end
  elseif UnitAura and not fight() then
    for i = 1, 40 do local ok, n, _, c, _, _, e = pcall(UnitAura, unit, i, filter); if not ok or not n then break end; if val(n) == R.name(key) then return val(e) == 0 and 9999 or (val(e) or 0) - GetTime(), val(c) or 1 end end
    return 0, 0
  end
end
local function tracked(t, key) local x = t and t[key]; if x and x.e > GetTime() then return x.e - GetTime(), x.n end return 0, 0 end
local function onTarget(key)
  local e, n; if not BLIND[key] then e, n = aura("target", key) end
  local te, tn = tracked(dots[target()], key)
  if e and (e > 0 or GetTime() - (last[key] or -9) > 1) then n = math.max(n, tn) else e, n = te, tn end
  if casting == key then e, n = 99, n + 1 end
  if sim and sim.key == key then e, n = 99, n + 1 end
  return e, n
end
local function onMe(key)
  if casting == key or sim and sim.key == key then return 99, 99 end
  local e, n = aura("player", key)
  if e then if not fight() then buffs[key] = { e = GetTime() + e, n = n } end; return e, n end
  if not buffs[key] then return key == "rogue|Slice and Dice" and 0 or 99, 1 end   -- inconnu en combat : ne pas insister
  return tracked(buffs, key)
end
-- prêt au moment où le joueur pourra agir
local function ready(key, id)
  local cd, t, h = DATA.spells[key][3], GetTime(), ahead()
  local group = SHARED[key]
  if cd > 0 and (casting == key or sim and (sim.key == key or group and SHARED[sim.key] == group)) then return false end
  local since, busy = last[group or key], nil
  local c = C_Spell and C_Spell.GetSpellCooldown and call(C_Spell.GetSpellCooldown, id)
  if type(c) == "table" and not secret(c) then
    local s, d = val(c.startTime), val(c.duration); if s and d then note("cd"); return d <= 1.6 or s + d - t <= h + 0.3 end
    busy = val(c.isActive)
    if busy ~= nil then note("cd"); if not busy or val(c.isOnGCD) == true then return true end; return h > 0.2 and since ~= nil and since + cd - t <= h + 0.3 end
  elseif GetSpellCooldown then
    local ok, s, d = pcall(GetSpellCooldown, id); s, d = val(s), val(d); if ok and s and d then note("cd"); return d <= 1.6 or s + d - t <= h + 0.3 end
  end
  return not since or since + cd - t <= h + 0.3
end
-- utilisable maintenant ? deuxième valeur : il ne manque que le mana, la rage ou l'énergie. nil si le jeu ne dit rien
local function usable(id)
  local u, p
  if C_Spell and C_Spell.IsSpellUsable then u, p = call(C_Spell.IsSpellUsable, id) else u, p = call(IsUsableSpell, id) end
  u, p = val(u), val(p); if u == nil then return nil end
  note("usable"); return u and true or false, p and true or false
end
local function lit(key, id)
  if sim and sim.key == key then return false end
  -- la réponse du jeu d'abord ; le signal reçu ne sert que s'il ne répond pas (un signal de fin manqué laisserait le sort allumé)
  local v = val(call(C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed, id)); if v == nil then v = val(call(IsSpellOverlayed, id)) end
  if v ~= nil then return v and true or false end
  return glow[key] or false
end
local UNDEAD = { ["Mort-vivant"] = true, ["Démon"] = true, Undead = true, Demon = true }
-- en déplacement depuis un instant (un pas de côté ne compte pas)
local movedAt
local function moving()
  local v = val(call(GetUnitSpeed, "player"))
  if not v or v == 0 or casting then movedAt = nil; return false end
  movedAt = movedAt or GetTime(); return GetTime() - movedAt > 0.35
end
local function boss()
  return val(call(UnitIsBossMob, "target")) or val(call(UnitClassification, "target")) == "worldboss" or val(call(UnitLevel, "target")) == -1 or false
end

-------------------------------------------------------------------------------
-- Une cible ou plusieurs ennemis
-------------------------------------------------------------------------------
-- ennemis en combat dont la barre de vie est affichée au-dessus de la tête
local crowdN, crowdAt, manyAt = 0, -9, -9
function R.crowd()
  if GetTime() - crowdAt < 0.5 then return crowdN end
  crowdAt = GetTime(); local n, l = 0, call(C_NamePlate and C_NamePlate.GetNamePlates)
  for _, p in ipairs(type(l) == "table" and l or {}) do
    local u = val(p.namePlateUnitToken) or val(p.unitToken) or (type(p.UnitFrame) == "table" and val(p.UnitFrame.unit))
    if u and val(call(UnitCanAttack, "player", u)) and val(call(UnitAffectingCombat, u)) and not val(call(UnitIsDead, u)) then n = n + 1 end
  end
  if n > 0 then note("plates") end; if n >= 3 then manyAt = GetTime() end
  crowdN = n; return n
end
function R.hasMany(spec) return DATA ~= nil and DATA.aoe ~= nil and DATA.aoe[spec or R.spec() or ""] ~= nil end
function R.mode() return CF.char and CF.char.rotaMode or "auto" end
function R.many()
  if not R.hasMany() then return false end
  local m = R.mode(); if m ~= "auto" then return m == "many" end
  return R.crowd() >= 3 or GetTime() - manyAt < 2   -- deux secondes de marge : le conseil ne saute pas d'une liste à l'autre
end
function R.active() return R.many() and DATA.aoe[R.spec()] or R.list(R.spec()) end
function R.skipped(key) return CF.char and CF.char.rotaSkip and CF.char.rotaSkip[key] or false end

-------------------------------------------------------------------------------
-- Prochain sort : le premier de la liste dont les conditions sont remplies
-------------------------------------------------------------------------------
-- conditions de RotaData : e<70, r<75, c<4, boss, mv, hold:sort, no:sort. Une valeur que le jeu cache ne bloque pas
local condOf = {}
local function conds(txt)
  local c = condOf[txt]; if c then return c end
  c = {}; condOf[txt] = c
  local k, s = string.match(txt, "^(%a+):(.+)$")
  if k then c[1] = { k, s } else for w in string.gmatch(txt, "%S+") do local a, n = string.match(w, "^(%a)<(%d+)$"); c[#c + 1] = { a or w, tonumber(n) } end end
  return c
end
local function allowed(txt, mov)
  if not txt then return true end
  for _, c in ipairs(conds(txt)) do
    local k, n = c[1], c[2]
    if k == "e" or k == "r" then local p = power(k == "e" and 3 or 1); if p and p >= n then return false end
    elseif k == "c" then local p = combo(); if p and p >= n then return false end
    elseif k == "boss" then if not boss() or not fight() then return false end
    elseif k == "mv" then if not mov then return false end
    elseif k == "no" then if R.known(n) and onTarget(n) > 1 then return false end
    elseif k == "hold" and R.known(n) and not R.skipped(n) then if (DATA.spells[n][4] > 0 and not BYCOMBO[n] and onTarget(n) or onMe(n)) < ahead() + 4 then return false end end
  end
  return true
end
local function pick(L, mov)
  local wait; local pool = ENERGY[R.spec()]; local h = ahead()
  for _, x in ipairs(L) do
    local key, code, n = x[1], string.match(x[2], "^(%a*):?(%d*)$"); n = tonumber(n)
    local id = not MANUAL[code] and not R.skipped(key) and R.known(key)
    local ct = id and castTime(key, id, code)
    if id and not (mov and (ct > 0.1 or DATA.spells[key][7] == 1)) then
      local u, poor = usable(id); local ok = (u ~= false or poor and (pool or code == "fill")) and ready(key, id) and allowed(x[3], mov)
      if code == "react" or code == "exec" then ok = ok and u == true end
      -- un effet se remet quand il va tomber, incantation comprise : plus tôt, on en perd la fin
      if ok then
        if code == "up" then ok = onTarget(key) <= h + ct + 0.5 and (not n or (combo() or 0) >= n)
        elseif code == "buff" then ok = onMe(key) <= (fight() and 2 or 60) and (DATA.spells[key][4] > 0 or onMe(key) <= 0)
        elseif code == "snd" then ok = onMe(key) <= h + 2 and (combo() or 0) >= 1
        elseif code == "fin" then ok = (combo() or 0) >= n
        elseif code == "stack" then local e, c = onTarget(key); ok = c < n or (key ~= "mage|Arcane Blast" and key ~= "hunter|Summon Hawk" and e < h + ct + 4)
        elseif code == "proc" then ok = lit(key, id)
        elseif code == "undead" then ok = UNDEAD[val(call(UnitCreatureType, "target")) or ""] or false
        elseif code == "rage" then local p = power(1) or power(); ok = p ~= nil and p >= 60 end
      end
      if ok then
        if not (u == false and poor) then return key, id, false, code, n end
        -- énergie : mieux vaut attendre ce sort que dépenser pour un moins bon ; ailleurs, seulement s'il ne reste rien à faire
        if pool then return key, id, true, code, n end
        wait = wait or { key, id, true, code, n }
      end
    end
  end
  if wait then return wait[1], wait[2], wait[3], wait[4], wait[5] end
end
function R.next()
  if not R.list(R.spec()) or R.healer() then return end
  local L, mov = R.active(), moving()
  local key, id, wait, code, n = pick(L, mov)
  if not key and mov then key, id, wait, code, n = pick(L, false) end
  return key, id, wait, code, n
end
-- le sort d'après, en supposant le premier lancé
function R.after(key, id, code, n)
  if not key then return end
  sim = { key = key, t = math.max(castTime(key, id, code), FREE[key] and 0 or ENERGY[R.spec()] and 1 or 1.5), spend = code == "fin" or code == "snd" or (code == "up" and n ~= nil) }
  local ok, k = pcall(pick, R.active(), false); sim = nil
  if ok then return k end
  error(k, 0)
end
-- gros sort prêt à lancer, sur un boss seulement
function R.burst()
  if not fight() or not boss() then return end
  for _, x in ipairs(R.active()) do if x[2] == "burst" and not R.skipped(x[1]) then
    local id = R.known(x[1]); if id and usable(id) ~= false and ready(x[1], id) then return x[1], id end
  end end
end

local function cast(key)
  local t, s = GetTime(), DATA.spells[key]; last[key] = t; if SHARED[key] then last[SHARED[key]] = t end
  local cp, dur = combo() or 5, durOf[key] or s[4]
  if cp == 0 and BYCOMBO[key] and t - comboAt < 1.5 then cp = lastCombo end
  local by = BYCOMBO[key]; if by then dur = by[1] + by[2] * cp end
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
-------------------------------------------------------------------------------
-- Styles de surbrillance, au choix dans la page : R.glow(parent) donne un calque à poser sur un bouton, :Use(style, couleur, taille) l'habille.
-- Un style : textures et fonction at(t, w, h) qui les place et les anime. Rien n'est calculé quand le calque est caché.
-------------------------------------------------------------------------------
R.STYLES = CF.late{ { "halo", "Halo" }, { "feu", "Pointillés" }, { "cadre", "Cadre net" }, { "reflet", "Reflet" }, { "coins", "Coins" }, { "fleche", "Flèche" } }
R.COLORS = { { "or", 1, 0.82, 0.3 }, { "blanc", 1, 1, 1 }, { "vert", 0.35, 1, 0.45 }, { "bleu", 0.35, 0.85, 1 }, { "orange", 1, 0.55, 0.2 }, { "rouge", 1, 0.3, 0.28 }, { "rose", 1, 0.5, 0.8 }, { "classe", 1, 1, 1 } }
local function rgbOf(id)
  if id == "classe" then local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[CF.classToken() or ""]; if c and c.r then return c.r, c.g, c.b end; if c and c.colorStr then return U.hex("#" .. c.colorStr:sub(3)) end end
  for _, c in ipairs(R.COLORS) do if c[1] == id then return c[2], c[3], c[4] end end
  return 1, 0.82, 0.3
end
R.rgb = rgbOf
function R.style() return CF.db.rotaStyle or "halo" end
function R.color() return CF.db.rotaColor or "or" end
function R.size() return CF.db.rotaSize or 1 end
local function wave(t, speed) return 0.5 + 0.5 * math.sin(t * speed) end
-- image teintée, ou rectangle de couleur
local function img(g, L, file, layer, add) local x = g:CreateTexture(nil, layer or "OVERLAY"); x:SetTexture(file); if add and x.SetBlendMode then x:SetBlendMode("ADD") end; L[#L + 1] = { x, true }; return x end
local function bar(g, L, dark, sub) local x = g:CreateTexture(nil, "OVERLAY", nil, sub or 1); L[#L + 1] = { x, false, dark }; return x end
local function box(x, g, l, t, w, h) x:ClearAllPoints(); x:SetPoint("TOPLEFT", g, "TOPLEFT", l, -t); x:SetSize(math.max(0.5, w), math.max(0.5, h)) end
-- contour de 4 traits, d'épaisseur e, à o pixels du bouton
local function outline(B, g, w, h, e, o) box(B[1], g, -o, -o, w + 2 * o, e); box(B[2], g, -o, h + o - e, w + 2 * o, e); box(B[3], g, -o, -o, e, h + 2 * o); box(B[4], g, w + o - e, -o, e, h + 2 * o) end
local MAKE = {
  halo = function(g, L)
    local x = img(g, L, "Interface\\Buttons\\UI-ActionButton-Border", nil, true); x:SetPoint("CENTER")
    return function(t, w, h, k) x:SetSize(w * 1.8 * k, h * 1.8 * k); x:SetAlpha(0.45 + 0.55 * wave(t, 6)) end
  end,
  -- les pointillés qui tournent autour des sorts déclenchés dans le jeu : une planche de 22 images de 48 pixels
  feu = function(g, L)
    local x = img(g, L, "Interface\\SpellActivationOverlay\\IconAlertAnts"); x:SetPoint("CENTER"); if x.SetDesaturated then x:SetDesaturated(true) end
    return function(t, w, h, k)
      local i = math.floor(t * 30) % 22; local c, l = i % 5, math.floor(i / 5)
      x:SetTexCoord(c * 48 / 256, (c + 1) * 48 / 256, l * 48 / 256, (l + 1) * 48 / 256); x:SetSize(w * 1.3 * k, h * 1.3 * k)
    end
  end,
  cadre = function(g, L)
    local D1, B = {}, {}; for i = 1, 4 do D1[i] = bar(g, L, true, 0) end; for i = 1, 4 do B[i] = bar(g, L) end
    return function(t, w, h, k) local e = math.max(2, w * 0.085 * k); outline(D1, g, w, h, e + 2, e); outline(B, g, w, h, e, e - 1); g:SetAlpha((g.dim or 1) * (0.8 + 0.2 * wave(t, 5))) end
  end,
  reflet = function(g, L)
    local B, P = {}, {}; for i = 1, 4 do B[i] = bar(g, L) ; B[i]:SetAlpha(0.45) end
    for c = 1, 2 do for i = 1, 9 do local x = img(g, L, U.MEDIA .. "icones", nil, true); x:SetTexCoord(0.875, 1, 0.5, 1); x:SetAlpha(1 - (i - 1) / 9); P[#P + 1] = { x, c, i } end end
    return function(t, w, h, k)
      outline(B, g, w, h, math.max(1, 1.5 * k), 1); local len = 2 * (w + h)
      for _, p in ipairs(P) do
        local d = ((t / 1.5 + (p[2] - 1) / 2) * len - (p[3] - 1) * w * 0.06) % len; local x, y
        if d < w then x, y = d, 0 elseif d < w + h then x, y = w, d - w elseif d < 2 * w + h then x, y = 2 * w + h - d, h else x, y = 0, len - d end
        local z = w * (0.42 - 0.02 * p[3]) * k; p[1]:SetSize(z, z); p[1]:ClearAllPoints(); p[1]:SetPoint("CENTER", g, "TOPLEFT", x, -y)
      end
    end
  end,
  coins = function(g, L)
    local D1, B = {}, {}; for i = 1, 8 do D1[i] = bar(g, L, true, 0) end; for i = 1, 8 do B[i] = bar(g, L) end
    return function(t, w, h, k)
      local o, e, l = 2 + w * 0.08 * wave(t, 6), math.max(2, w * 0.085 * k), w * 0.3 * k
      for q = 0, 3 do
        local right, low = q % 2 == 1, q > 1
        local x1, y1 = right and w + o - l or -o, low and h + o - e or -o
        local x2, y2 = right and w + o - e or -o, low and h + o - l or -o
        box(B[q * 2 + 1], g, x1, y1, l, e); box(B[q * 2 + 2], g, x2, y2, e, l); box(D1[q * 2 + 1], g, x1 - 1, y1 - 1, l + 2, e + 2); box(D1[q * 2 + 2], g, x2 - 1, y2 - 1, e + 2, l + 2)
      end
    end
  end,
  fleche = function(g, L)
    local B = {}; for i = 1, 4 do B[i] = bar(g, L) end; local x = img(g, L, U.MEDIA .. "fleche")
    return function(t, w, h, k) outline(B, g, w, h, math.max(1.5, 2 * k), 1); local z = w * 0.72 * k; x:SetSize(z, z); x:ClearAllPoints(); x:SetPoint("BOTTOM", g, "TOP", 0, 1 + w * 0.16 * wave(t, 7)) end
  end,
}
function R.glow(parent)
  local g = CreateFrame("Frame", nil, parent); g.sets, g.clock = {}, 0
  function g:Use(style, color, size)
    if not MAKE[style] then style = "halo" end
    if self.now == style and self.col == color and self.k == size then return end
    self.now, self.col, self.k = style, color, size
    for id, set in pairs(self.sets) do if id ~= style then for _, x in ipairs(set.L) do x[1]:Hide() end end end
    local set = self.sets[style]; if not set then set = { L = {} }; set.at = MAKE[style](self, set.L); self.sets[style] = set end
    local red, green, blue = rgbOf(color)
    for _, x in ipairs(set.L) do if x[3] then x[1]:SetColorTexture(0, 0, 0, 0.8) elseif x[2] then x[1]:SetVertexColor(red, green, blue) else x[1]:SetColorTexture(red, green, blue, 1) end; x[1]:Show() end
    self:SetAlpha(self.dim or 1); self:Step(0)
  end
  function g:Step(dt) self.clock = self.clock + dt; local f = self.on or self; local w, h = f:GetWidth() or 36, f:GetHeight() or 36; if self.now and w > 1 then self.sets[self.now].at(self.clock, w, h, self.k or 1) end end
  function g:Dim(a) if self.dim ~= a then self.dim = a; self:SetAlpha(a) end end
  g:SetScript("OnUpdate", function(self, dt) self:Step(dt or 0) end)
  return g
end

local halo, halo2, icon
local function buildHalo() local g = R.glow(UIParent); g:SetFrameStrata("HIGH"); g:Hide(); return g end
local function put(g, f) if g.on ~= f then g.on = f; g:ClearAllPoints(); g:SetAllPoints(f) end end
local function buildIcon()
  icon = CreateFrame("Frame", "CompagnonForeverNextSpell", UIParent); icon:SetSize(54, 54); icon:SetFrameStrata("MEDIUM"); icon:EnableMouse(true); icon:SetMovable(true); icon:RegisterForDrag("LeftButton"); icon:SetClampedToScreen(true)
  U.fill(icon, "#000000"); icon.e = U.border(icon, "#d9bd84")
  icon.i = icon:CreateTexture(nil, "ARTWORK"); icon.i:SetPoint("TOPLEFT", 2, -2); icon.i:SetPoint("BOTTOMRIGHT", -2, 2); icon.i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  -- le sort d'après, en petit, et le mode en cours
  icon.b = CreateFrame("Frame", nil, icon); icon.b:SetSize(28, 28); icon.b:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 5, 0); U.fill(icon.b, "#000000"); U.border(icon.b, "#8a949a")
  icon.a = icon.b:CreateTexture(nil, "ARTWORK"); icon.a:SetPoint("TOPLEFT", 1, -1); icon.a:SetPoint("BOTTOMRIGHT", -1, 1); icon.a:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  icon.m = text(icon, 11, "#ffffff", nil, "OUTLINE"); icon.m:SetPoint("TOP", icon, "BOTTOM", 0, -3); icon.m:SetJustifyH("CENTER")
  icon:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then R.cycle() end end)
  icon:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:AddLine(Tr"Prochain sort"); GameTooltip:AddLine(Tr"Le petit carré montre le suivant. Glisser : déplacer." .. (R.hasMany() and " " .. Tr"Clic droit : une cible, plusieurs ennemis ou automatique." or ""), 1, 1, 1, true); GameTooltip:Show() end)
  icon:SetScript("OnLeave", GameTooltip_Hide)
  icon:SetScript("OnDragStart", function(s) s:StartMoving() end)
  icon:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local a, _, b, x, y = s:GetPoint(); if a and x then CF.db.rotaPos = { a, b or a, x, y } end end)
  local p = CF.db.rotaPos; if p then icon:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else icon:SetPoint("CENTER", 0, -170) end; icon:Hide()
end
function R.on() return CF.char and CF.char.rota == true and DATA ~= nil and R.list(R.spec()) ~= nil and not R.healer() end
function R.iconOn() return CF.char and CF.char.rotaIcon ~= false end
function R.burstOn() return CF.char and CF.char.rotaBurst ~= false end
function R.setMode(m) CF.char.rotaMode = m ~= "auto" and m or nil; if R.refresh then R.refresh() end end
function R.cycle() if not R.hasMany() then return end; local m = R.mode(); R.setMode(m == "auto" and "one" or m == "one" and "many" or "auto") end
local function hostile() return val(call(UnitExists, "target")) and val(call(UnitCanAttack, "player", "target")) and not val(call(UnitIsDead, "target")) or false end
local function inRange(id)
  local v = val(call(C_Spell and C_Spell.IsSpellInRange or IsSpellInRange, id, "target")); if v ~= nil then note("range") end
  return not (v == false or v == 0)
end
function R.show()
  -- hors combat, mes effets sont lisibles : on les note pour la suite
  if not fight() and GetTime() - (R.scanAt or -9) > 2 then R.scanAt = GetTime(); for _, x in ipairs(R.active()) do if x[2] == "buff" then onMe(x[1]) end end end
  local key, id, wait, code, n, big
  if hostile() and not val(call(UnitIsDead, "player")) then key, id, wait, code, n = R.next(); big = R.burstOn() and R.burst() or nil end
  R.current, R.big = key, big
  -- trop loin ou pas encore assez d'énergie : plus pâle
  local pale = key and (wait or not inRange(id)) and 0.4 or 1
  local f = key and find(key)
  if f then
    halo = halo or buildHalo(); put(halo, f); halo:Use(R.style(), R.color(), R.size()); halo:Dim(pale); halo:Show()
  elseif halo then halo:Hide(); halo.on = nil end
  local f2 = big and find(big)
  if f2 and f2 ~= f then
    halo2 = halo2 or buildHalo(); put(halo2, f2); halo2:Use(R.style() == "coins" and "cadre" or "coins", R.color() == "blanc" and "orange" or "blanc", 1); halo2:Show()
  elseif halo2 then halo2:Hide(); halo2.on = nil end
  local page = CF.page and CF.page() == 8
  if R.iconOn() and (key or page) then
    if not icon then buildIcon() end
    local _, ic = R.name(key or R.list(R.spec())[1][1]); icon.i:SetTexture(ic); icon:SetAlpha(key and math.max(0.55, pale) or 0.6)
    local nx = key and R.after(key, id, code, n); if nx then local _, i2 = R.name(nx); icon.a:SetTexture(i2); icon.b:Show() else icon.b:Hide() end
    icon.m:SetText(R.many() and Tr"Zone" or ""); icon:Show()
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
  if R.on() then tick:Show() else tick:Hide(); for _, g in ipairs({ halo or false, halo2 or false }) do if g then g:Hide(); g.on = nil end end; if icon then icon:Hide() end end
end
function R.toggle() CF.char.rota = not CF.char.rota or nil; R.errs = 0; wipe(glow); wipe(readable); learn(); R.apply() end

for _, e in ipairs({ "PLAYER_LOGIN", "SPELLS_CHANGED", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" }) do pcall(ev.RegisterEvent, ev, e) end
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED" }) do if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, e, "player") else pcall(ev.RegisterEvent, ev, e) end end
ev:SetScript("OnEvent", function(_, e, a1, a2, a3)
  if not DATA then return end
  if e == "PLAYER_LOGIN" then C_Timer.After(3, function() learn(); R.apply() end); return end
  if not (CF.char and CF.char.rota) then return end
  if e == "SPELLS_CHANGED" then learn(); stale = true
  elseif e == "PLAYER_TARGET_CHANGED" then here = "c" .. GetTime(); tick.t = 1   -- cible sans identifiant lisible : on repart de zéro
  elseif e == "PLAYER_REGEN_ENABLED" then wipe(dots); wipe(readable); wipe(glow); casting, castId = nil, nil; castEnd, gcdEnd = 0, 0
  elseif string.sub(e, 1, 17) == "SPELL_ACTIVATION_" then local k = keyFor(val(a1)); if k then glow[k] = string.find(e, "SHOW", 1, true) and true or nil end
  elseif string.sub(e, 1, 15) == "UNIT_SPELLCAST_" then
    if val(a1) ~= "player" then return end
    local k = keyFor(val(a3)); if k and fight() then seen.cast = true end
    local t = GetTime(); local gcd = ENERGY[R.spec()] and 1 or 1.5
    local id = val(a2); local other = casting and id and castId and id ~= castId
    if e == "UNIT_SPELLCAST_START" then casting, castId = k, id; castEnd = t + (k and castTime(k, val(a3)) or 0); gcdEnd = t + gcd
    elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
      if k then if casting ~= k and not FREE[k] then gcdEnd = t + gcd end; cast(k) end
      if not other then casting, castId = nil, nil end
    elseif not other then casting, castId = nil, nil; if e ~= "UNIT_SPELLCAST_STOP" then gcdEnd = 0 end end
    tick.t = 1   -- le conseil suit tout de suite, sans attendre le prochain passage
  else stale = true end
end)

-- /cf sorts : à copier si la surbrillance ne suit pas
function R.diag()
  local L = {}; local function P(k, v) L[#L + 1] = k .. " : " .. tostring(v) end
  P("Version", CF.VERSION); P("Spé", tostring(R.spec())); P("Aide", CF.char.rota and "oui" or "non"); P("Erreur", R.err or "aucune")
  local s = {}; for _, k in ipairs({ "cast", "usable", "cd", "aura", "guid", "combo", "power", "range", "plates" }) do s[#s + 1] = k .. "=" .. (seen[k] and "oui" or "non") end
  P("Lu en combat", table.concat(s, ", ")); P("issecretvalue", tostring(issecretvalue ~= nil)); if not frames then collect() end; P("Boutons trouvés", #frames)
  P("Mode", R.mode() .. (R.many() and " (plusieurs)" or " (une cible)") .. ", ennemis vus " .. R.crowd()); P("Style", R.style() .. ", " .. R.color() .. ", " .. R.size()); P("Sur un boss", boss() and "oui" or "non")
  for _, x in ipairs(R.active() or {}) do local id = R.known(x[1]); L[#L + 1] = "  " .. R.name(x[1]) .. " [" .. x[2] .. (x[3] and " " .. x[3] or "") .. "] " .. (R.skipped(x[1]) and "ignoré " or "") .. (id and ("connu " .. id .. ", bouton " .. (find(x[1]) and "oui" or "non")) or "non connu") end
  return table.concat(L, "\n")
end

-------------------------------------------------------------------------------
-- Page « Ordre des sorts »
-------------------------------------------------------------------------------
local P
-- texte d'une ligne : code, puis conditions
function R.why(x)
  local code = string.match(x[2], "^%a*"); local t = R.WHY[code == "up" and x[2] ~= "up" and "fin" or code] or ""
  for _, c in ipairs(x[3] and conds(x[3]) or {}) do
    local k, n = c[1], c[2]
    if k == "mv" then t = Tr"en déplacement" elseif k == "boss" then t = t .. ", " .. Tr"sur un boss"
    elseif k == "e" then t = t .. ", " .. string.format(Tr"sous %d d'énergie", n) elseif k == "r" then t = t .. ", " .. string.format(Tr"sous %d de rage", n) elseif k == "c" then t = t .. ", " .. string.format(Tr"sous %d points de combo", n)
    elseif k == "hold" then t = t .. ", " .. string.format(Tr"si %s tient encore", (R.name(n))) elseif k == "no" then t = t .. ", " .. string.format(Tr"sauf avec %s", (R.name(n))) end
  end
  return t
end
function R.build(page)
  P = page
  local a = card(page, Tr"Aide à l'ordre des sorts"); a:SetPoint("TOPLEFT", 12, -8); a:SetSize(330, 600)
  P.big = skinButton(a, 306, 38, "", function() R.toggle(); R.refresh() end, 14, TITLE7); P.big:SetPoint("TOPLEFT", 12, -32)
  P.opts = CreateFrame("Frame", nil, a); P.opts:SetPoint("TOPLEFT", 0, -78); P.opts:SetSize(330, 400); local o = P.opts
  local function head(t, y) local fs = text(o, 11, C.gold, TITLE7); fs:SetPoint("TOPLEFT", 14, y); fs:SetText(t); return fs end
  head(Tr"Ennemis", 0); P.mode = {}
  for i, m in ipairs({ { "auto", Tr"Automatique", Tr"Passe à l'ordre « plusieurs ennemis » dès que 3 ennemis en combat ont leur barre de vie affichée (touche V), et revient tout seul." }, { "one", Tr"Une cible", Tr"Toujours l'ordre pour une seule cible." }, { "many", Tr"Plusieurs", Tr"Toujours l'ordre pour plusieurs ennemis." } }) do
    local b = skinButton(o, 99, 24, m[2], function() R.setMode(m[1]) end, 11); b:SetPoint("TOPLEFT", 12 + (i - 1) * 103.5, -17); b.id, b.tip = m[1], m[3]; P.mode[i] = b
  end
  P.noMany = text(o, 11, C.muted); P.noMany:SetPoint("TOPLEFT", 14, -21); P.noMany:SetWidth(304); P.noMany:SetText(Tr"Le guide ne donne qu'un ordre pour cette spé.")
  P.ic = skinButton(o, 151, 24, "", function() CF.char.rotaIcon = not R.iconOn(); R.refresh() end, 11); P.ic:SetPoint("TOPLEFT", 12, -50)
  P.ic.tip = Tr"Une icône au milieu de l'écran montre le prochain sort, et le suivant en petit. Ouvrez cette page et glissez l'icône pour la déplacer."
  P.bu = skinButton(o, 151, 24, "", function() CF.char.rotaBurst = not R.burstOn(); R.refresh() end, 11); P.bu:SetPoint("TOPLEFT", 167, -50)
  P.bu.tip = Tr"Sur un boss, vos gros sorts prêts (marqués « à vous de choisir ») reçoivent un second repère. Vous choisissez le moment."
  head(Tr"Style de surbrillance", -86); P.st = {}
  for i, x in ipairs(R.STYLES) do
    local b = skinButton(o, 99, 82, x[2], function(s) CF.db.rotaStyle = s.id; R.refresh() end, 11); b:SetPoint("TOPLEFT", 12 + ((i - 1) % 3) * 103.5, -103 - math.floor((i - 1) / 3) * 87); b.id = x[1]
    b.label:ClearAllPoints(); b.label:SetPoint("BOTTOM", 0, 6)
    b.box = CreateFrame("Frame", nil, b); b.box:SetSize(30, 30); b.box:SetPoint("TOP", 0, -25); b.pic = b.box:CreateTexture(nil, "ARTWORK"); b.pic:SetAllPoints(); b.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.g = R.glow(b.box); b.g:SetAllPoints(b.box); b.g.on = b.box; P.st[i] = b
  end
  head(Tr"Couleur et taille", -284); P.co = {}
  for i, c in ipairs(R.COLORS) do
    local b = CreateFrame("Button", nil, o); b:SetSize(22, 22); b:SetPoint("TOPLEFT", 14 + (i - 1) * 25, -302); b.id = c[1]
    b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetPoint("TOPLEFT", -2, 2); b.ring:SetPoint("BOTTOMRIGHT", 2, -2); b.ring:SetColorTexture(1, 1, 1, 1)
    b.edge = b:CreateTexture(nil, "BORDER"); b.edge:SetAllPoints(); b.edge:SetColorTexture(0, 0, 0, 1)
    b.pic = b:CreateTexture(nil, "ARTWORK"); b.pic:SetPoint("TOPLEFT", 1, -1); b.pic:SetPoint("BOTTOMRIGHT", -1, 1)
    b:SetScript("OnClick", function(s) CF.db.rotaColor = s.id; R.refresh() end)
    if c[1] == "classe" then b:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine(Tr"Couleur de votre classe", 1, 1, 1); GameTooltip:Show() end); b:SetScript("OnLeave", GameTooltip_Hide) end
    P.co[i] = b
  end
  local function step(d) return function() CF.db.rotaSize = math.max(0.7, math.min(1.6, math.floor((R.size() + d) * 10 + 0.5) / 10)); R.refresh() end end
  P.minus = skinButton(o, 24, 22, "-", step(-0.1), 13); P.minus:SetPoint("TOPLEFT", 222, -302); P.plus = skinButton(o, 24, 22, "+", step(0.1), 13); P.plus:SetPoint("TOPLEFT", 294, -302)
  P.sz = text(o, 11, C.ink); P.sz:SetPoint("CENTER", o, "TOPLEFT", 270, -313); P.sz:SetJustifyH("CENTER")
  P.tx = text(a, 11, C.muted); P.tx:SetWidth(304); P.tx:SetWordWrap(true); P.tx:SetSpacing(2); P.tx:SetJustifyV("TOP")
  P.more = skinButton(a, 306, 24, Tr"Comment ça marche ?", function() CF.help("sorts") end, 11); P.more:SetPoint("BOTTOMLEFT", 12, 12)
  local b = card(page, Tr"Ordre de priorité"); b:SetPoint("TOPLEFT", 350, -8); b:SetSize(494, 600); P.right = b
  P.v1 = skinButton(b, 92, 20, Tr"Une cible", function() P.view = nil; R.refresh() end, 10); P.v1:SetPoint("TOPRIGHT", -116, -7)
  P.v2 = skinButton(b, 104, 20, Tr"Plusieurs ennemis", function() P.view = "many"; R.refresh() end, 10); P.v2:SetPoint("TOPRIGHT", -8, -7)
  P.rows = CF.guildUI.rows(b, 13, 40, 474, function(r)
    r.k = text(r, 14, C.gold, TITLE7); r.k:SetPoint("LEFT", 12, 0); r.k:SetWidth(24)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(30, 30); r.ic:SetPoint("LEFT", 42, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.n = text(r, 13, C.ink); r.n:SetPoint("TOPLEFT", 82, -5); r.n:SetWidth(290); r.s = text(r, 11, C.muted); r.s:SetPoint("TOPLEFT", 82, -22); r.s:SetWidth(385)
    r.t = text(r, 10, C.muted); r.t:SetPoint("TOPRIGHT", -10, -7); r.t:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self)
      if not self.x or R.healer() then return end
      local k = self.x[1]; local m = CF.char.rotaSkip or {}; m[k] = not m[k] or nil; CF.char.rotaSkip = next(m) and m or nil; R.refresh()
    end)
    r.tip = function(self)
      local id = R.known(self.x[1]) or DATA.spells[self.x[1]][5][1]; GameTooltip:SetOwner(self, "ANCHOR_LEFT"); if not (GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, id)) then GameTooltip:AddLine((R.name(self.x[1]))) end
      if not R.healer() then GameTooltip:AddLine(" "); GameTooltip:AddLine(MUTED .. (R.skipped(self.x[1]) and Tr"Clic : le montrer à nouveau|r" or Tr"Clic : ne plus me le montrer|r"), 1, 1, 1) end
      GameTooltip:Show()
    end
  end); P.rows.f:SetPoint("TOPLEFT", 10, -32)
  P.none = text(b, 12, C.muted); P.none:SetPoint("TOP", 0, -220); P.none:SetWidth(360); P.none:SetWordWrap(true); P.none:SetJustifyH("CENTER")
  P.src = text(b, 10, C.muted); P.src:SetPoint("BOTTOMLEFT", 12, 10)
end
function R.refresh()
  if not P or not P.rows then return end
  local spec = R.spec(); local L, heal, on = R.list(spec), R.healer(spec), CF.char.rota == true
  local can, many = L ~= nil and not heal, R.hasMany(spec)
  local view = many and P.view == "many"; if view then L = DATA.aoe[spec] end
  P.big:SetLabel(not can and Tr"Pas de surbrillance pour cette spé" or on and Tr"Surbrillance activée" or Tr"Activer la surbrillance"); P.big:Style(not can and "dark" or on and "green" or "plate"); P.big.tip = can and (on and Tr"Cliquez pour la couper." or Tr"Cliquez pour l'activer, sur ce personnage.") or nil; if P.big.SetEnabled then P.big:SetEnabled(can) end
  local function show(f, v) if v then f:Show() else f:Hide() end end
  show(P.opts, can); show(P.noMany, not many); show(P.v1, many); show(P.v2, many)
  P.v1:Style(view and "dark" or "ribbon"); P.v2:Style(view and "ribbon" or "dark")
  for _, b in ipairs(P.mode) do show(b, many); b:Style(b.id == R.mode() and "ribbon" or "dark") end
  P.ic:SetLabel(R.iconOn() and Tr"Icône à l'écran : oui" or Tr"Icône à l'écran : non"); P.bu:SetLabel(R.burstOn() and Tr"Gros sorts : oui" or Tr"Gros sorts : non")
  if can then
    local best = L[#L][1]; for _, x in ipairs(L) do if x[2] == "fill" then best = x[1] end end; local _, pic = R.name(best)
    for _, b in ipairs(P.st) do b:Style(b.id == R.style() and "ribbon" or "dark"); b.pic:SetTexture(pic or "Interface\\Icons\\INV_Misc_QuestionMark"); b.g:Use(b.id, R.color(), R.size()) end
    for _, b in ipairs(P.co) do b.pic:SetColorTexture(R.rgb(b.id)); show(b.ring, b.id == R.color()) end
    P.sz:SetText(math.floor(R.size() * 100 + 0.5) .. Tr" %")
  end
  P.tx:ClearAllPoints(); P.tx:SetPoint("TOPLEFT", 14, can and -416 or -86)
  P.tx:SetText(heal and Tr"En combat, le jeu ne montre pas la vie des joueurs aux addons. Impossible donc de dire qui soigner, ni avec quel sort.\n\nLa liste de droite donne quand même l'ordre conseillé par le guide, du plus urgent au plus courant." or
    Tr"Ciblez un ennemi : le prochain sort à lancer brille dans vos barres. Plus pâle : trop loin, ou pas encore assez d'énergie.\n\nVous gardez la main : l'addon montre, il n'appuie jamais à votre place.\n\nUn sort de la liste ne vous concerne pas (malédiction donnée à un autre, par exemple) ? Cliquez dessus pour l'ignorer.")
  P.right.title:SetText(up(Tr"Ordre de priorité") .. "  ·  " .. up(CF.specShort(spec)))
  P.none:SetText(not L and Tr"Pas d'ordre relevé pour cette spé." or ""); P.src:SetText(L and (Tr"Guide de wowtbc.gg, relevé le " .. DATA.read:gsub("^(%d+)-(%d+)-(%d+)$", CF.english and "%1-%2-%3" or "%3/%2/%1") .. ".") or "")
  P.rows:set(L or {}, function(r, x)
    local code = string.match(x[2], "^%a*"); local n, ic = R.name(x[1]); local id, skip = R.known(x[1]), not heal and R.skipped(x[1])
    local i = 0; for j, y in ipairs(L) do if y == x then i = j end end
    r.k:SetText(i); r.ic:SetTexture(ic or "Interface\\Icons\\INV_Misc_QuestionMark"); r.ic:SetDesaturated(not id or skip); r.ic:SetAlpha(id and not skip and 1 or 0.45)
    local off = not id or skip
    r.n:SetText((off and MUTED or "") .. n .. (off and "|r" or "")); r.s:SetText(R.why(x))
    r.t:SetText(not id and (WARN .. Tr"pas encore appris|r") or skip and (MUTED .. Tr"ignoré|r") or (not heal and MANUAL[code]) and (GOLD .. Tr"à vous de choisir|r") or "")
  end)
  R.apply()
end
