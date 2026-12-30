-- Compagnon Forever : outils de guilde. Soft réserve, historique du butin, présence et préparation du raid.
-- Tout passe par les messages d'addon (préfixe CmpFvr1) entre les membres qui ont l'addon ; rien n'est envoyé ailleurs.
--
-- Messages (champs séparés par |) :
--   S|1|session|raid|ouverte(1/0)|réserves par joueur|bonus SR+|meneur|date   ouverture, réglages ou fermeture d'une soft réserve
--   R|1|session|joueur|id.id                                                réserves d'un joueur (0 : aucune)
--   L|1|date|joueur|id|type|raid                                            une pièce attribuée (partage de l'historique)
--   C|1|rang                                                                rang de guilde minimum pour mener (envoyé par le maître de guilde)
local CF = CompagnonForever
local D = CompagnonForeverData
local G = {}
CF.guild = G

CF.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("CompagnonForever", "Version"))
  or (GetAddOnMetadata and GetAddOnMetadata("CompagnonForever", "Version")) or "0.7"

local function short(n) return CF.short(n) end
local function now() return time() end

-------------------------------------------------------------------------------
-- Données de la guilde (sauvegardées par personnage dans CompagnonForeverDB, par guilde)
-------------------------------------------------------------------------------
function G.data()
  local db = CF.db; db.guilds = db.guilds or {}
  local k = CF.guildKey()
  local g = db.guilds[k]
  if not g then g = { sessions = {}, loot = {}, att = {}, cfg = { rank = 1 } }; db.guilds[k] = g end
  g.sessions = g.sessions or {}; g.loot = g.loot or {}; g.att = g.att or {}; g.cfg = g.cfg or { rank = 1 }
  return g
end

-- Raids : clé, nom, pièces
G.RAIDS = {}
for _, r in ipairs(D.raids or {}) do
  local set = {}; for _, id in ipairs(r.ids) do set[id] = true end
  G.RAIDS[r.k] = { k = r.k, n = r.n, m = r.m, ids = r.ids, set = set }
end
G.RAID_ORDER = {}; for _, r in ipairs(D.raids or {}) do G.RAID_ORDER[#G.RAID_ORDER + 1] = r.k end
function G.raidName(k) return G.RAIDS[k] and G.RAIDS[k].n or (k or "") end
function G.raidOfItem(id) for k, r in pairs(G.RAIDS) do if r.set[id] then return k end end end
-- raid dans lequel on se trouve (nom de l'instance)
function G.currentRaid()
  if not GetInstanceInfo then return nil end
  local name, kind = GetInstanceInfo()
  if kind ~= "raid" or not name then return nil end
  for k, r in pairs(G.RAIDS) do for _, m in ipairs(r.m) do if string.find(name, m, 1, true) then return k end end end
end

-------------------------------------------------------------------------------
-- Rangs : qui peut mener (ouvrir une soft réserve, partager l'historique)
-------------------------------------------------------------------------------
local ranks = {}   -- nom court -> rang de guilde (0 = maître de guilde)
function G.scanRoster()
  wipe(ranks)
  local n = GetNumGuildMembers and GetNumGuildMembers() or 0
  for i = 1, n do
    local name, _, rankIndex = GetGuildRosterInfo(i)
    if name then ranks[short(name)] = rankIndex end
  end
end
function G.rankOf(name)
  name = short(name)
  if name == UnitName("player") then local _, _, ri = GetGuildInfo("player"); return ri end
  return ranks[name]
end
local function isLeaderOfGroup(name)
  if not IsInGroup() then return false end
  if UnitIsGroupLeader then
    if short(name) == UnitName("player") then return UnitIsGroupLeader("player") end
    return UnitIsGroupLeader(short(name)) or false
  end
  return false
end
-- peut mener : rang de guilde suffisant, ou chef du groupe de raid
function G.canLead(name)
  name = name or UnitName("player")
  local r = G.rankOf(name)
  if r and r <= (G.data().cfg.rank or 1) then return true end
  return isLeaderOfGroup(name)
end
function G.isGM(name) local r = G.rankOf(name or UnitName("player")); return r == 0 end

-------------------------------------------------------------------------------
-- Envoi : file d'attente pour ne pas dépasser le débit permis
-------------------------------------------------------------------------------
local queue, busy = {}, false
local function pump()
  local m = table.remove(queue, 1)
  if not m then busy = false; return end
  CF.send(m[1], m[2])
  C_Timer.After(0.25, pump)
end
local function post(msg, chans)
  for _, c in ipairs(chans) do queue[#queue + 1] = { msg, c } end
  if not busy then busy = true; C_Timer.After(0.05, pump) end
end
local function chansFor(raidToo)
  local out = {}
  if IsInGuild() then out[#out + 1] = "GUILD" end
  if raidToo then if IsInRaid() then out[#out + 1] = "RAID" elseif IsInGroup() then out[#out + 1] = "PARTY" end end
  return out
end

-------------------------------------------------------------------------------
-- Soft réserve
-------------------------------------------------------------------------------
function G.session()
  local g = G.data()
  return g.current and g.sessions[g.current] or nil
end
local function sendSession(s)
  post(table.concat({ "S", "1", s.sid, s.raid, s.open and "1" or "0", s.max, s.plus, s.owner, s.t }, "|"), chansFor(true))
end
local function sendMine(s)
  local me = CF.playerKey()
  local ids = (s.res[me] and #s.res[me] > 0) and table.concat(s.res[me], ".") or "0"
  post(table.concat({ "R", "1", s.sid, me, ids }, "|"), chansFor(true))
end
-- ouvrir une soft réserve (meneur)
function G.open(raid, max, plus)
  if not G.canLead() then return false end
  local g = G.data()
  local s = { sid = UnitName("player") .. "-" .. now(), raid = raid, max = max or 1, plus = plus or 0, owner = UnitName("player"), t = now(), open = true, res = {} }
  g.sessions[s.sid] = s; g.current = s.sid
  sendSession(s)
  G.changed()
  return true
end
function G.update(s, fields)
  if not s or not G.canLead() then return end
  for k, v in pairs(fields) do s[k] = v end
  sendSession(s); G.changed()
end
function G.close() local s = G.session(); if s then G.update(s, { open = false }) end end
function G.reopen() local s = G.session(); if s then G.update(s, { open = true }) end end
-- mes réserves (liste d'ids)
function G.mine() local s = G.session(); return s and s.res[CF.playerKey()] or {} end
function G.reserve(id)
  local s = G.session(); if not s or not s.open then return false, "Aucune soft réserve ouverte." end
  local me = CF.playerKey(); s.res[me] = s.res[me] or {}
  local l = s.res[me]
  for _, x in ipairs(l) do if x == id then return false, "Déjà réservée." end end
  if #l >= s.max then table.remove(l, 1) end
  l[#l + 1] = id
  sendMine(s); G.changed()
  return true
end
function G.unreserve(id)
  local s = G.session(); if not s or not s.open then return end
  local l = s.res[CF.playerKey()] or {}
  for i, x in ipairs(l) do if x == id then table.remove(l, i); break end end
  sendMine(s); G.changed()
end

-- bonus SR+ : sessions précédentes du même raid, consécutives, où le joueur réservait déjà la pièce sans l'obtenir
local function received(player, id, after)
  for _, e in ipairs(G.data().loot) do if e.id == id and short(e.p) == short(player) and e.t >= after then return true end end
  return false
end
function G.bonus(player, id, s)
  s = s or G.session(); if not s or (s.plus or 0) <= 0 then return 0 end
  local list = {}
  for _, x in pairs(G.data().sessions) do if x.raid == s.raid and x.t < s.t then list[#list + 1] = x end end
  table.sort(list, function(a, b) return a.t > b.t end)
  local n = 0
  for _, x in ipairs(list) do
    local had = false
    for who, ids in pairs(x.res) do if short(who) == short(player) then for _, i in ipairs(ids) do if i == id then had = true end end end end
    if not had or received(player, id, x.t) then break end
    n = n + 1
  end
  return n * s.plus
end
-- qui a réservé cette pièce : { {nom, bonus}, ... }, plus gros bonus d'abord
function G.reservers(id, s)
  s = s or G.session(); local out = {}
  if not s then return out end
  for who, ids in pairs(s.res) do for _, i in ipairs(ids) do if i == id then out[#out + 1] = { name = who, bonus = G.bonus(who, id, s) } end end end
  table.sort(out, function(a, b) if a.bonus ~= b.bonus then return a.bonus > b.bonus end return a.name < b.name end)
  return out
end
-- toutes les réserves de la session, par pièce
function G.byItem(s)
  s = s or G.session(); local m, out = {}, {}
  if not s then return out end
  for who, ids in pairs(s.res) do for _, i in ipairs(ids) do m[i] = m[i] or {}; table.insert(m[i], who) end end
  for id in pairs(m) do out[#out + 1] = { id = id, who = G.reservers(id, s) } end
  table.sort(out, function(a, b) if #a.who ~= #b.who then return #a.who > #b.who end return a.id < b.id end)
  return out
end

-------------------------------------------------------------------------------
-- Historique du butin : relevé dans la discussion (« X reçoit le butin : [pièce] »)
-------------------------------------------------------------------------------
local function pattern(fmt)
  if not fmt then return nil end
  fmt = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "%%d+")
  return "^" .. fmt .. "$"
end
local P_OTHER, P_SELF = pattern(LOOT_ITEM), pattern(LOOT_ITEM_SELF)
local P_OTHER_N, P_SELF_N = pattern(LOOT_ITEM_MULTIPLE), pattern(LOOT_ITEM_SELF_MULTIPLE)
local function itemId(link) return link and tonumber(string.match(link, "item:(%d+)")) end
local function quality(id)
  local q = select(3, CF.GetItemInfo(id))
  return q or CF.itemQuality(id)
end

function G.kindFor(player, id)
  for _, r in ipairs(G.reservers(id)) do if short(r.name) == short(player) then return "sr" end end
  for _, n in ipairs(CF.needers(id)) do if short(n.name) == short(player) and not n.has then return "bis" end end
  return ""
end
function G.addLoot(e, silent)
  local g = G.data()
  for _, x in ipairs(g.loot) do
    if x.id == e.id and short(x.p) == short(e.p) and math.abs(x.t - e.t) < 600 then return false end
  end
  table.insert(g.loot, 1, e)
  while #g.loot > 400 do table.remove(g.loot) end
  if not silent then G.changed() end
  return true
end
local function onLootMsg(msg)
  if not IsInRaid() then return end
  local who, link = nil, nil
  if P_OTHER then who, link = string.match(msg, P_OTHER) end
  if not who and P_OTHER_N then who, link = string.match(msg, P_OTHER_N) end
  if not who and P_SELF then link = string.match(msg, P_SELF); if link then who = UnitName("player") end end
  if not who and P_SELF_N then link = string.match(msg, P_SELF_N); if link then who = UnitName("player") end end
  local id = itemId(link); if not id or not who then return end
  local raid = G.raidOfItem(id) or G.currentRaid()
  if not raid and (quality(id) or 0) < 4 then return end   -- hors raid connu : les pièces épiques seulement
  if (quality(id) or 0) < 3 then return end
  G.addLoot({ t = now(), p = short(who), id = id, k = G.kindFor(who, id), r = raid or "" })
end
-- partager l'historique (meneur) : les 60 dernières lignes
function G.shareLoot()
  if not G.canLead() then return 0 end
  local n = 0
  for i = 1, math.min(60, #G.data().loot) do
    local e = G.data().loot[i]
    post(table.concat({ "L", "1", e.t, e.p, e.id, e.k or "", e.r or "" }, "|"), { "GUILD" }); n = n + 1
  end
  return n
end
-- corriger le type d'une attribution (SR, BiS, autre)
function G.setKind(e, k) e.k = k; G.changed() end
function G.removeLoot(e) local g = G.data(); for i, x in ipairs(g.loot) do if x == e then table.remove(g.loot, i); break end end; G.changed() end

-------------------------------------------------------------------------------
-- Présence : relevée à chaque boss vaincu, ou à la main
-------------------------------------------------------------------------------
local function today() return date("%Y-%m-%d") end
function G.snapshot(raidKey)
  if not IsInRaid() then return 0 end
  local g, day = G.data(), today()
  g.att[day] = g.att[day] or { raid = raidKey or G.currentRaid() or "", names = {} }
  local n = 0
  for i = 1, GetNumGroupMembers() do
    local name, _, _, _, _, _, _, online = GetRaidRosterInfo(i)
    if name and online ~= false then g.att[day].names[short(name)] = true; n = n + 1 end
  end
  if raidKey and g.att[day].raid == "" then g.att[day].raid = raidKey end
  G.changed()
  return n
end
-- présence des 8 dernières soirées : { {nom, soirées, total, pièces reçues, dernière pièce} }
function G.attendance(nights)
  nights = nights or 8
  local g, days = G.data(), {}
  for d in pairs(g.att) do days[#days + 1] = d end
  table.sort(days, function(a, b) return a > b end)
  while #days > nights do table.remove(days) end
  local m = {}
  for _, d in ipairs(days) do for name in pairs(g.att[d].names) do m[name] = m[name] or { name = name, n = 0 }; m[name].n = m[name].n + 1 end end
  local first = days[#days]
  local out = {}
  for name, x in pairs(m) do
    x.total = #days; x.items = 0
    for _, e in ipairs(g.loot) do
      if short(e.p) == name and (not first or date("%Y-%m-%d", e.t) >= first) then x.items = x.items + 1; if not x.last or e.t > x.last then x.last = e.t end end
    end
    out[#out + 1] = x
  end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end if a.items ~= b.items then return a.items < b.items end return a.name < b.name end)
  return out, #days
end

-------------------------------------------------------------------------------
-- Préparation : ce que j'envoie aux autres (enchantements manquants, toucher, cap, version)
-------------------------------------------------------------------------------
local ENCH_SLOTS = { head = 1, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10, legs = 7, feet = 8, weapon = 16 }
function G.missingEnchants()
  local spec = CF.spec(); local out = {}
  if not spec or not D.specs[spec] then return out end
  for slot, inv in pairs(ENCH_SLOTS) do
    local link = GetInventoryItemLink and GetInventoryItemLink("player", inv)
    if link and CF.enchant(spec, slot, CF.isTwoHand(itemId(link))) then
      local ench = tonumber(string.match(link, "item:%d+:(%d*)") or "") or 0
      if ench == 0 then out[#out + 1] = slot end
    end
  end
  return out
end
function CF.prepInfo()
  local spec = CF.spec(); if not spec or not D.opt or not D.opt[spec] or not CF.opt then return "" end
  local ok, res = pcall(function()
    local th = CF.opt.talentHit(spec)
    local _, tot = CF.opt.score(spec, CF.opt.worn(spec), th)
    local hit = (tot.hit or 0) + th
    local cap = D.specs[spec].role == "healer" and 0 or (D.specs[spec].cap or 0)
    return #G.missingEnchants() .. "." .. math.floor(hit * 10 + 0.5) .. "." .. cap .. "." .. tostring(CF.VERSION):gsub("[^%w]", "_")
  end)
  return ok and res or ""
end

-- Composition et buffs du groupe de raid
G.BUFFS = {
  { "PRIEST", "Robustesse" }, { "MAGE", "Intelligence des Arcanes" }, { "DRUID", "Marque du fauve" },
  { "WARRIOR", "Cri de guerre" }, { "WARLOCK", "Pierres de soins" }, { "HUNTER", "Aura de précision" },
  { "PALADIN", "Bénédictions" }, { "SHAMAN", "Totems" },
}
function G.group()
  local out = {}
  local n = IsInRaid() and GetNumGroupMembers() or 0
  local roster = CF.roster()
  local byShort = {}; for who, e in pairs(roster) do byShort[short(who)] = e end
  if n == 0 then
    -- hors raid : soi-même et son groupe
    local units = { "player" }
    if IsInGroup() then for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end end
    for _, u in ipairs(units) do
      local name = UnitName(u); local _, cls = UnitClass(u)
      if name then out[#out + 1] = { name = name, cls = cls, group = 1, online = true, e = byShort[name] } end
    end
    return out
  end
  for i = 1, n do
    local name, rank, sub, _, _, cls, _, online = GetRaidRosterInfo(i)
    if name then out[#out + 1] = { name = short(name), cls = cls, group = sub, rank = rank, online = online, e = byShort[short(name)] } end
  end
  table.sort(out, function(a, b) if a.group ~= b.group then return a.group < b.group end return a.name < b.name end)
  return out
end
function G.composition(list)
  local c = { tank = 0, healer = 0, melee = 0, ranged = 0, unknown = 0, classes = {} }
  for _, x in ipairs(list) do
    if x.cls then c.classes[x.cls] = (c.classes[x.cls] or 0) + 1 end
    local role = x.e and D.specs[x.e.spec] and D.specs[x.e.spec].role
    if role == "tank" then c.tank = c.tank + 1 elseif role == "healer" then c.healer = c.healer + 1
    elseif role == "melee" then c.melee = c.melee + 1 elseif role == "ranged" or role == "caster" then c.ranged = c.ranged + 1
    else c.unknown = c.unknown + 1 end
  end
  return c
end

-------------------------------------------------------------------------------
-- Messages reçus
-------------------------------------------------------------------------------
function CF.onGuildMsg(tag, msg, chan, sender)
  local f = { strsplit("|", msg) }
  local g = G.data()
  if tag == "S" then
    local sid, raid, open, max, plus, owner, t = f[3], f[4], f[5], tonumber(f[6]) or 1, tonumber(f[7]) or 0, f[8], tonumber(f[9]) or now()
    if not sid or not G.RAIDS[raid] then return end
    if not G.canLead(sender) and not (g.sessions[sid] and short(g.sessions[sid].owner) == short(sender)) then return end
    local s = g.sessions[sid] or { sid = sid, res = {} }
    s.raid, s.open, s.max, s.plus, s.owner, s.t = raid, open == "1", max, plus, owner, t
    g.sessions[sid] = s
    local cur = G.session()
    if not cur or cur.t <= s.t then g.current = sid end
    G.changed()
  elseif tag == "R" then
    local sid, who, ids = f[3], f[4], f[5]
    local s = g.sessions[sid]; if not s or not who then return end
    if short(who) ~= short(sender) then return end   -- chacun ne parle que pour lui
    local l = {}
    for x in string.gmatch(ids or "", "[^%.]+") do local n = tonumber(x); if n and n > 0 and #l < s.max then l[#l + 1] = n end end
    s.res[sender] = l
    G.changed()
  elseif tag == "L" then
    if not G.canLead(sender) then return end
    local t, p, id = tonumber(f[3]), f[4], tonumber(f[5])
    if t and p and id then G.addLoot({ t = t, p = p, id = id, k = f[6] or "", r = f[7] or "" }, true); G.changed() end
  elseif tag == "C" then
    if G.isGM(sender) then g.cfg.rank = tonumber(f[3]) or g.cfg.rank; G.changed() end
  end
end
-- quelqu'un demande les données (Q) : je renvoie mes réserves, et la session si je la mène
function CF.onQuery()
  local s = G.session(); if not s then return end
  if short(s.owner) == UnitName("player") then sendSession(s) end
  if s.res[CF.playerKey()] then sendMine(s) end
end
function G.setRank(r)
  if not G.isGM() then return end
  G.data().cfg.rank = r
  post("C|1|" .. r, { "GUILD" }); G.changed()
end

-------------------------------------------------------------------------------
-- Annonces dans la discussion du raid
-------------------------------------------------------------------------------
local function say(text)
  local chan = IsInRaid() and "RAID" or (IsInGroup() and "PARTY" or nil)
  if not chan then print("|cffe8c26aCompagnon Forever|r : " .. text); return end
  SendChatMessage(text, chan)
end
function G.announceSession()
  local s = G.session(); if not s then return end
  if s.open then
    say("Soft réserve ouverte : " .. G.raidName(s.raid) .. ", " .. s.max .. " pièce" .. (s.max > 1 and "s" or "") .. " par joueur" .. ((s.plus or 0) > 0 and (", SR+ +" .. s.plus .. " par semaine") or "") .. ". Réservez avec l'addon Compagnon Forever (/cf, onglet Guilde).")
  else
    local n = 0; for _ in pairs(s.res) do n = n + 1 end
    say("Soft réserve fermée : " .. n .. " joueur" .. (n > 1 and "s ont" or " a") .. " réservé.")
  end
end
function G.announceItem(id, link)
  link = link or select(2, CF.GetItemInfo(id)) or CF.itemName(id)
  local sr, bis = {}, {}
  for _, r in ipairs(G.reservers(id)) do if CF.inGroup(r.name) then sr[#sr + 1] = short(r.name) .. (r.bonus > 0 and (" (+" .. r.bonus .. ")") or "") end end
  local seen = {}; for _, r in ipairs(G.reservers(id)) do seen[short(r.name)] = true end
  for _, n in ipairs(CF.needers(id)) do if not n.has and CF.inGroup(n.name) and not seen[short(n.name)] then bis[#bis + 1] = short(n.name) end end
  local parts = { link .. " :" }
  if #sr > 0 then parts[#parts + 1] = "SR " .. table.concat(sr, ", ") end
  if #bis > 0 then parts[#parts + 1] = (#sr > 0 and "· " or "") .. "BiS " .. table.concat(bis, ", ") end
  if #sr == 0 and #bis == 0 then parts[#parts + 1] = "personne ne l'a réservée, jet libre" end
  say(table.concat(parts, " "))
end

-------------------------------------------------------------------------------
-- Événements
-------------------------------------------------------------------------------
function G.changed() if CF.onGuildChanged then CF.onGuildChanged() end end
local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "GUILD_ROSTER_UPDATE", "CHAT_MSG_LOOT", "ENCOUNTER_END", "BOSS_KILL", "GROUP_ROSTER_UPDATE" }) do f:RegisterEvent(e) end
f:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4, a5)
  if ev == "PLAYER_LOGIN" then
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() elseif GuildRoster then GuildRoster() end
  elseif ev == "GUILD_ROSTER_UPDATE" then G.scanRoster()
  elseif ev == "CHAT_MSG_LOOT" then onLootMsg(a1 or "")
  elseif ev == "ENCOUNTER_END" then if a5 == 1 or a5 == true then G.snapshot(G.currentRaid()) end
  elseif ev == "BOSS_KILL" then G.snapshot(G.currentRaid())
  elseif ev == "GROUP_ROSTER_UPDATE" then G.changed()
  end
end)
