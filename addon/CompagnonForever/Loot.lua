-- Compagnon Forever : butin en maître du butin. Celui qui ouvre le corps envoie la liste des pièces au raid ; la fenêtre s'ouvre chez
-- le maître du butin, le chef du raid et les officiers ; les autres la consultent avec /cf butin. Les /rand sont lus dans la discussion.
--
-- Messages (canal de raid) :
--   B|1|corps|id:n.id:n     pièces d'un corps, envoyées par le maître du butin
--   J|1|id                  jet demandé pour cette pièce (annonce d'une égalité ou d'un jet libre)
local CF = CompagnonForever
local Tr = CF.Tr
local G = CF.guild
local L = {}
CF.loot = L
CF.lootItems = {}   -- { id, link, n, src, t, rolls = { nom = valeur }, given = nom }

-- maître du butin : (vrai, nom) ; faux si un autre mode est actif ; nil si le client ne le dit pas
function L.master()
  local ok, m, p, r = pcall(function()
    if C_PartyInfo and C_PartyInfo.GetLootMethod then return C_PartyInfo.GetLootMethod() end
    if GetLootMethod then return GetLootMethod() end
  end)
  if not ok or m == nil then return nil end
  if m ~= "master" and m ~= 2 then return false end
  if p == 0 then return true, CF.me() end
  if r and r > 0 then return true, CF.raidName(r) end
  if p and p > 0 then return true, CF.unitName("party" .. p) end
  return true
end
local function leads() return UnitIsGroupLeader and UnitIsGroupLeader("player") and true or false end
-- ceux chez qui la fenêtre s'ouvre toute seule
function L.manager()
  local on, who = L.master()
  return G.canLead() or leads() or (on and who == CF.me()) or false
end

local hinted
-- ajoute les pièces d'un corps ; seules celles que quelqu'un veut sont gardées
function L.add(src, items, quiet)
  local t, any = GetTime(), false
  for i = #CF.lootItems, 1, -1 do if t - CF.lootItems[i].t > 1800 then table.remove(CF.lootItems, i) end end
  for _, it in ipairs(items) do
    local old
    for _, x in ipairs(CF.lootItems) do if x.id == it.id and x.src == src then old = x end end
    if old then old.link = old.link or it.link; any = true
    else
      local want = #CF.smart.candidates(it.id) > 0
      for _, n in ipairs(CF.needers(it.id)) do if not n.has then want = true end end
      if want then
        any = true
        table.insert(CF.lootItems, 1, { id = it.id, link = it.link, n = it.n or 1, src = src, t = t, rolls = {} })
      end
    end
  end
  while #CF.lootItems > 15 do table.remove(CF.lootItems) end
  if not any then return end
  if quiet then
    if CF.lootShown and CF.lootShown() then CF.showLoot()
    elseif not hinted then hinted = true; print(Tr"|cffe8c26aCompagnon Forever|r : des pièces réservées sont tombées. Tapez /cf butin pour voir le classement des Smart SR.") end
  elseif CF.db.lootFrame ~= false or (CF.lootShown and CF.lootShown()) then CF.showLoot() end
end
function CF.clearLoot() wipe(CF.lootItems) end

local function idOf(link) return link and tonumber(string.match(link, "item:(%d+)")) end
local sent = {}
function L.opened()
  if not IsInGroup() then return end
  local items, by = {}, {}
  for i = 1, GetNumLootItems() do
    local link = GetLootSlotLink(i); local id = idOf(link)
    if id then
      if by[id] then by[id].n = by[id].n + 1 else by[id] = { id = id, link = link, n = 1 }; items[#items + 1] = by[id] end
    end
  end
  if #items == 0 then return end
  local parts = {}
  for _, it in ipairs(items) do if #parts < 20 and (G.raidOfItem(it.id) or (CF.itemQuality(it.id) or 0) >= 4) then parts[#parts + 1] = it.id .. ":" .. it.n end end
  local src; if GetLootSourceInfo then for i = 1, GetNumLootItems() do src = src or (GetLootSourceInfo(i)) end end; src = src or table.concat(parts, ".")
  src = tostring(src):gsub("|", "")
  local on, who = L.master()
  L.add(src, items, on and not L.manager())
  if IsInRaid() and #parts > 0 and not sent[src] and ((on and who == CF.me()) or (on == nil and G.canLead())) then
    sent[src] = true
    G.post("B|1|" .. src .. "|" .. table.concat(parts, "."), { "RAID" })
  end
end
function L.roll(rollID)
  local link = GetLootRollItemLink and GetLootRollItemLink(rollID); local id = idOf(link)
  if id then L.add("jet" .. rollID, { { id = id, link = link, n = 1 } }) end
end

local active   -- pièce dont on attend les jets
function L.entry(id) for _, x in ipairs(CF.lootItems) do if x.id == id and not x.given then return x end end end
-- égalité et je suis concerné : une petite fenêtre avec un seul bouton, pour ceux qui ne connaissent pas /rand
local function offerRoll(x)
  local best, win = CF.smart.verdict(x.id, CF.smart.inRaidFilter()); if not best or #win < 2 then return end
  local mine, names = false, {}
  for _, w in ipairs(win) do if CF.short(w.name) == CF.me() then mine = true else names[#names + 1] = CF.short(w.name) end end
  if not mine or not CF.guildUI or not RandomRoll then return end
  CF.guildUI.ask("jet" .. x.id, CF.itemName(x.id), Tr"Même rang de Smart SR : c'est entre vous et " .. table.concat(names, ", ") .. Tr". Le plus grand nombre gagne.", {
    { Tr"Lancer les dés", "plate", function() RandomRoll(1, 100) end } })
end
function L.start(id) local x = L.entry(id); if x then active = x; x.rolls = {}; pcall(offerRoll, x) end end
-- annonce faite d'ici : les jets qui suivent sont pour cette pièce, chez tous ceux qui ont la fenêtre
function L.announced(id)
  local x = L.entry(id); if not x then return end
  local best, win = CF.smart.verdict(id, CF.smart.inRaidFilter())
  if best and #win == 1 then return end
  L.start(id)
  if IsInRaid() then G.post("J|1|" .. id, { "RAID" }) end
end
function L.onMsg(tag, f, chan, sender)
  if chan ~= "RAID" or not G.inRaid(sender) then return end
  local on, who = L.master()
  local ok = on and (who == nil or who == sender) or G.canLead(sender)
  if not ok then return end
  if tag == "J" then L.start(tonumber(f[3]) or 0); if CF.lootShown() then CF.showLoot() end; return end
  local items = {}
  for id, n in string.gmatch(f[4] or "", "(%d+):(%d+)") do if #items < 20 then items[#items + 1] = { id = tonumber(id), n = math.min(9, tonumber(n)) } end end
  if f[3] and #items > 0 then L.add(f[3], items, not L.manager()) end
end

-------------------------------------------------------------------------------
-- /rand : « X obtient un 87 (1-100) »
-------------------------------------------------------------------------------
local function rollPattern()
  local fmt = RANDOM_ROLL_RESULT or Tr"%s obtient un %d (%d-%d)."
  fmt = fmt:gsub("%%%d%$", "%%"):gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. fmt
end
local P
function L.onSystem(msg)
  P = P or rollPattern()
  local ok, who, v, lo, hi = pcall(string.match, msg or "", P)
  if not ok or not who or tonumber(lo) ~= 1 or tonumber(hi) ~= 100 then return end
  who = CF.short(who)
  if not (G.inRaid(who) or CF.inGroup(who)) then return end
  local x = active and not active.given and active or (CF.lootSelected and CF.lootSelected())
  if not x or x.given or x.rolls[who] then return end   -- seul le premier jet compte
  -- à égalité de SR, seuls les joueurs à égalité peuvent jeter ; sans SR, tout le monde
  local best, win = CF.smart.verdict(x.id, CF.smart.inRaidFilter())
  if best then
    if #win < 2 then return end
    local can; for _, w in ipairs(win) do if CF.short(w.name) == who then can = true end end
    if not can then return end
  end
  x.rolls[who] = tonumber(v)
  if who == CF.me() and CF.guildUI then CF.guildUI.askClose("jet" .. x.id) end
  if CF.lootShown() then CF.showLoot() end
end
-- meilleur jet : { noms }, valeur, jets manquants parmi les joueurs à égalité
function L.leader(x, win)
  local top, names, miss = nil, {}, 0
  for who, v in pairs(x.rolls) do
    if not top or v > top then top, names = v, { who } elseif v == top then names[#names + 1] = who end
  end
  for _, w in ipairs(win or {}) do if not x.rolls[CF.short(w.name)] then miss = miss + 1 end end
  table.sort(names)
  return names, top, miss
end
-- pièce donnée (« X reçoit le butin »)
function L.received(who, id)
  local x = L.entry(id); if not x then return end
  if x.n > 1 then x.n = x.n - 1; x.last = CF.short(who); x.rolls = {} else x.given = CF.short(who) end
  if active == x then active = nil end
  if CF.guildUI then CF.guildUI.askClose("jet" .. id) end
  if CF.lootShown() then CF.showLoot() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_SYSTEM")
f:SetScript("OnEvent", function(_, ev, msg) if #CF.lootItems > 0 then L.onSystem(msg) end end)
