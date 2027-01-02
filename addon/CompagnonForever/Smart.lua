-- Compagnon Forever : « Smart SR ». Chaque joueur prépare, pour chaque raid, une liste de pièces classées SR1, SR2, SR3…
-- Quand une pièce tombe, la meilleure priorité l'emporte parmi les joueurs présents : un seul SR1 gagne, plusieurs SR1 font un /rand,
-- sans SR1 on regarde les SR2, et ainsi de suite. Les PU (sans l'addon) ont la même liste, saisie par un officier ou par « !sr ».
--
-- Les rangs sont figés pendant la soirée : une pièce obtenue dans les 12 dernières heures garde sa place, donc la pièce suivante
-- de la liste reste SR2 (on « passe son tour »). Une pièce obtenue avant ne compte plus et les suivantes remontent.
--
-- Messages (champs séparés par |), envoyés en plusieurs parties si la liste est longue :
--   W|1|raid|joueur|version|partie|parties|id.id.id     liste d'un joueur, envoyée par lui-même
--   V|1|raid|joueur|version|partie|parties|id.id.id     liste d'un PU, envoyée par un officier (canal de guilde)
local CF = CompagnonForever
local Tr = CF.Tr
local D = CompagnonForeverData
local G = CF.guild
local S = {}
CF.smart = S

local function short(n) return CF.short(n) end
local function now() return CF.now() end
local function full(name) return CF.short(name) end
local FRESH = 12 * 3600   -- une pièce obtenue depuis moins de 12 h garde son rang (soirée en cours)

-------------------------------------------------------------------------------
-- Listes
-------------------------------------------------------------------------------
local function store()
  local g = G.data(); g.smart = g.smart or {}
  return g.smart
end
local function bucket(raid) local s = store(); s[raid] = s[raid] or {}; return s[raid] end
-- ma liste pour un raid : { ids = { … }, ver = n }
function S.mine(raid)
  local c = CF.char; if not c then return { ids = {}, ver = 0 } end
  c.smart = c.smart or {}
  c.smart[raid] = c.smart[raid] or { ids = {}, ver = 0 }
  return c.smart[raid]
end
local function isMe(name) return full(name) == CF.me() end
-- liste d'un joueur (moi, un membre, un PU)
function S.listOf(raid, name)
  if isMe(name) then return S.mine(raid).ids end
  local e = bucket(raid)[full(name)]
  return e and e.ids or nil
end
-- PU hors guilde : l'officier qui enregistre la liste le note, pour que tous les addons comptent pareil
function S.outsider(raid, name)
  if isMe(name) then return false end
  local e = bucket(raid)[full(name)]
  if e and e.pug then return not e.guild end
  return G.rosterLoaded and G.rankOf(name) == nil
end
function S.isPug(raid, name) local e = bucket(raid)[full(name)]; return e and e.pug or false end
-- joueurs connus qui ont une liste pour ce raid
function S.players(raid)
  local out = {}
  if #S.mine(raid).ids > 0 then out[#out + 1] = full(CF.me()) end
  for name, e in pairs(bucket(raid)) do if e.ids and #e.ids > 0 and not isMe(name) then out[#out + 1] = name end end
  table.sort(out)
  return out
end

-- Nombre de Smart SR par joueur et par raid (15 par défaut), réglable à tout moment par un officier. Ce qui dépasse reste dans la
-- liste du joueur mais ne compte pas ; ces pièces reviennent si la limite remonte.
S.DEFAULT_MAX, S.PUG_MAX = 15, 2
-- Avec un nom : la limite de ce joueur. Un PU (saisi par un officier ou par !sr, et hors de la guilde) a la sienne, la même pour tous les raids.
function S.limit(raid, name)
  local m = G.data().cfg.srMax or {}
  if raid == "pu" or (name and S.outsider(raid, name)) then return m.pu and m.pu.n or S.PUG_MAX end
  return m[raid] and m[raid].n or S.DEFAULT_MAX
end
-- Nombre de pièces que l'on peut mettre dans sa liste : toujours au moins 15. Au-delà de la limite elles sont « en réserve » : elles ne
-- donnent aucune priorité, et entrent dans la liste dès qu'une place se libère. Un joueur hors guilde garde sa limite courte.
function S.room(raid, name)
  local n = S.limit(raid, name); if name and S.outsider(raid, name) then return n end
  return math.max(S.DEFAULT_MAX, n)
end
local function sendLimit(raid) local m = G.data().cfg.srMax[raid]; G.post(table.concat({ "M", "1", raid, m.n, m.t }, "|"), { "GUILD" }) end
function S.setLimit(raid, n)
  if not G.canLead() or not (G.RAIDS[raid] or raid == "pu") then return false end
  n = math.max(1, math.min(50, math.floor(n)))
  local c = G.data().cfg; c.srMax = c.srMax or {}
  c.srMax[raid] = { n = n, t = now() }
  -- plusieurs clics de suite : un seul message, le dernier réglage
  if not S.limitWait then S.limitWait = true; C_Timer.After(1, function() S.limitWait = nil; for k, m in pairs(G.data().cfg.srMax) do if now() - m.t < 30 then sendLimit(k) end end end) end
  G.changed()
  return true
end
function S.onLimit(raid, n, t)
  if not (G.RAIDS[raid] or raid == "pu") or not n or not t or n < 1 or n > 50 or t > now() + 3600 then return end
  local c = G.data().cfg; c.srMax = c.srMax or {}
  if c.srMax[raid] and c.srMax[raid].t > t then return end
  c.srMax[raid] = { n = math.floor(n), t = t }; G.changed()
end

-- Verrou : pendant un raid (jusqu'à 6 h après l'heure prévue), les listes de ce raid sont figées. Renvoie l'heure du verrou et la soirée.
-- Chaque addon refuse les listes modifiées après cette heure : changer d'avis en plein raid ne sert à rien, même avec une vieille version.
function S.locked(raid)
  for _, e in pairs(G.data().events) do
    if e.raid == raid and not e.deleted and (e.t or 0) > now() - 6 * 3600 and not G.isOpen(e) then
      return (e.lock == "closed" and (e.lockT or e.ver)) or e.t, e
    end
  end
end

-- Les listes des autres restent cachées, officiers compris, jusqu'au verrou (début du raid) : personne ne choisit ses SR d'après celles
-- du voisin. Toujours visibles : la mienne, et pour un officier celles des PU, qu'il saisit lui-même. Sans soirée prévue dans l'addon,
-- il n'y a pas de verrou : on les montre une fois dans le raid.
function S.shown(raid, name)
  if name and (isMe(name) or (G.canLead() and S.isPug(raid, name))) then return true end
  if S.locked(raid) then return true end
  return G.currentRaid() == raid and G.active(raid) == nil
end

-- date à laquelle le joueur a reçu la pièce (historique du butin), la plus récente
local got = {}
function S.gotAt(name, id)
  local loot = G.data().loot
  if got.loot ~= loot or got.ver ~= G.lootVer or got.names ~= CF.nameVer or got.n ~= #loot then
    got = { loot = loot, ver = G.lootVer, names = CF.nameVer, n = #loot, t = {} }
    for _, x in ipairs(loot) do
      local p = full(x.p); local m = got.t[p]; if not m then m = {}; got.t[p] = m end
      if not m[x.id] or x.t > m[x.id] then m[x.id] = x.t end
    end
  end
  local m = got.t[full(name)]
  return m and m[id]
end
-- liste effective : les pièces obtenues avant la soirée en cours sont retirées ; celles obtenues pendant gardent leur rang
function S.effective(raid, name)
  local l, max = S.listOf(raid, name) or {}, S.limit(raid, name)
  local out = {}
  for _, id in ipairs(l) do
    if #out >= max then break end
    local t = S.gotAt(name, id)
    if not t or t >= now() - FRESH then out[#out + 1] = { id = id, rank = #out + 1, got = t } end
  end
  return out
end
-- rang d'une pièce pour un joueur (nil si absente ou déjà obtenue)
function S.rank(name, id, raid)
  raid = raid or G.raidOfItem(id); if not raid then return nil end
  for _, x in ipairs(S.effective(raid, name)) do if x.id == id then return (not x.got) and x.rank or nil end end
  return nil
end

-- pièces en réserve d'un joueur : la suite de sa liste, au-delà de la limite ; rank continue le classement
function S.reserve(raid, name)
  local l, max, room, k, out = S.listOf(raid, name) or {}, S.limit(raid, name), S.room(raid, name), 0, {}
  for _, id in ipairs(l) do
    local t = S.gotAt(name, id)
    if not t or t >= now() - FRESH then k = k + 1; if k > room then break end; if k > max and not t then out[#out + 1] = { id = id, rank = k, reserve = true } end end
  end
  return out
end
-- joueurs présents qui ont cette pièce en réserve : pour information, sans priorité
function S.wishers(id, filter)
  local raid, out = G.raidOfItem(id), {}; if not raid or not S.shown(raid) then return out end
  for _, name in ipairs(S.players(raid)) do if not filter or filter(name) then
    for _, x in ipairs(S.reserve(raid, name)) do if x.id == id then out[#out + 1] = { name = name, rank = x.rank, pug = S.isPug(raid, name), reserve = true } end end
  end end
  table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.name < b.name end)
  return out
end

-- Qui veut cette pièce ? { {name, rank, pug}, … } triés par rang ; filter(nom) limite aux joueurs présents
function S.candidates(id, filter)
  local raid = G.raidOfItem(id); local out = {}
  if not raid then return out end
  for _, name in ipairs(S.players(raid)) do
    if not filter or filter(name) then
      local r = S.rank(name, id, raid)
      if r then out[#out + 1] = { name = name, rank = r, pug = S.isPug(raid, name) } end
    end
  end
  table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.name < b.name end)
  return out
end
-- verdict : meilleure priorité, gagnants (un seul : il gagne ; plusieurs : /rand)
function S.verdict(id, filter)
  local c = S.candidates(id, filter)
  if #c == 0 then return nil, {}, c end
  local best, win = c[1].rank, {}
  for _, x in ipairs(c) do if x.rank == best then win[#win + 1] = x end end
  return best, win, c
end
function S.inRaidFilter() return function(name) return G.inRaid(name) or CF.inGroup(name) end end

-------------------------------------------------------------------------------
-- Envoi et réception
-------------------------------------------------------------------------------
local function send(tag, raid, name, entry)
  local parts, cur = {}, {}
  for _, id in ipairs(entry.ids or {}) do cur[#cur + 1] = id; if #cur == 26 then parts[#parts + 1] = table.concat(cur, "."); cur = {} end end
  if #cur > 0 or #parts == 0 then parts[#parts + 1] = (#cur > 0) and table.concat(cur, ".") or "0" end
  local chans = tag == "V" and { "GUILD" } or G.chansFor(true)
  for i, p in ipairs(parts) do G.post(table.concat({ tag, "1", raid, name, entry.ver or 0, i, #parts, p, entry.guild and "g" or "" }, "|"), chans) end
end
function S.setMine(raid, ids)
  if S.locked(raid) then return false end
  local m = S.mine(raid)
  m.ids = ids; m.ver = math.max(now(), (m.ver or 0) + 1)
  send("W", raid, CF.playerKey(), m); G.changed()
end
-- liste d'un PU (officier)
function S.setPug(raid, name, ids)
  if not G.canLead() then return false, Tr"Seuls les officiers saisissent la liste d'un PU." end
  if not name or name == "" then return false, Tr"Indiquez le nom du joueur." end
  name = full(name)
  local e = { ids = ids, ver = math.max(now(), ((bucket(raid)[name] or {}).ver or 0) + 1), pug = true, editor = CF.me(), guild = G.rankOf(name) ~= nil or nil }
  bucket(raid)[name] = e
  send("V", raid, name, e); G.changed()
  return true
end
local pending, heardV = {}, {}   -- heardV : listes de PU entendues récemment, inutile de les renvoyer
function S.onMsg(tag, f, chan, sender)
  if tag ~= "W" and tag ~= "V" then return false end
  local raid, name, ver, part, total = f[3], f[4], tonumber(f[5]) or 0, tonumber(f[6]) or 1, tonumber(f[7]) or 1
  if not G.RAIDS[raid] or not name then return true end
  if tag == "W" then name = sender end                                             -- chacun ne parle que pour lui
  if tag == "V" and (chan ~= "GUILD" or not G.canLead(sender)) then return true end -- PU : un officier, par la guilde
  name = full(name)
  if tag == "V" then heardV[raid .. name] = GetTime() end
  if name == CF.me() then return true end                                         -- ma liste, c'est moi qui la tiens
  local cur = bucket(raid)[name]
  if cur and (cur.ver or 0) > ver then return true end                            -- plus ancien que ce que j'ai
  -- liste modifiée après le verrou : refusée, la précédente reste (2 min de marge pour les horloges décalées)
  local lk = tag == "W" and S.locked(raid)
  if lk and ver > lk + 120 then
    if part == 1 then CF.netLog(Tr"Smart SR de " .. short(name) .. Tr" refusées : modifiées après le verrou") end
    return true
  end
  local k = tag .. raid .. name .. ver
  local p = pending[k] or { n = 0, parts = {} }; pending[k] = p
  if not p.parts[part] then p.parts[part] = f[8] or "0"; p.n = p.n + 1 end
  if p.n >= total then
    local ids = {}
    for i = 1, total do for x in string.gmatch(p.parts[i] or "", "[^%.]+") do local n = tonumber(x); if n and n > 0 then ids[#ids + 1] = n end end end
    bucket(raid)[name] = { ids = ids, ver = ver, pug = tag == "V" or nil, guild = (tag == "V" and f[9] == "g") or nil, editor = tag == "V" and short(sender) or nil }
    pending[k] = nil
    G.changed()
  end
  return true
end
-- en rejoignant un raid : ma liste de ce raid repart, pour que le maître du butin l'ait à coup sûr
function S.onJoin()
  local e = G.active(G.currentRaid()) or G.active()
  local raid = G.currentRaid() or (e and e.raid); if not raid then return end
  C_Timer.After(5 + math.random() * 25, function() local m = S.mine(raid); if IsInRaid() and #m.ids > 0 then send("W", raid, CF.playerKey(), m) end end)
end
-- renvoi à la demande (Q) : mes listes, et celles des PU que j'ai saisies
function S.onQuery()
  if G.canLead() then for raid in pairs(G.data().cfg.srMax or {}) do sendLimit(raid) end end
  for raid in pairs(G.RAIDS) do
    local m = S.mine(raid); if #m.ids > 0 then send("W", raid, CF.playerKey(), m) end
    for name, e in pairs(bucket(raid)) do if e.pug and G.canLead() and (e.ver or 0) > now() - 15 * 86400 then
      -- l'officier qui l'a saisie répond tout de suite ; s'il est absent, un autre le fait un peu plus tard (un seul)
      if e.editor and short(e.editor) == CF.me() then heardV[raid .. name] = GetTime(); send("V", raid, name, e)
      else C_Timer.After(8 + math.random() * 10, function() local e2 = bucket(raid)[name]; if e2 and GetTime() - (heardV[raid .. name] or -999) > 30 then heardV[raid .. name] = GetTime(); send("V", raid, name, e2) end end) end
    end end
  end
end

-------------------------------------------------------------------------------
-- PU par la discussion : « !sr [pièce] [pièce]… » dans l'ordre de priorité, en raid
-------------------------------------------------------------------------------
-- ajoute les pièces à la fin de la liste du PU, dans l'ordre : un message ne peut contenir que quelques liens.
-- Renvoie le nombre ajouté, les pièces d'un autre raid, le nombre de doublons et le nombre au-delà de la limite
function S.chatAdd(raid, name, ids)
  local R, max = G.RAIDS[raid], S.limit(raid, name)
  local list, have, n, bad, dup, over = {}, {}, 0, {}, 0, 0
  for _, id in ipairs(S.listOf(raid, name) or {}) do list[#list + 1] = id; have[id] = true end
  local count = #S.effective(raid, name)
  for _, id in ipairs(ids) do
    if not R.set[id] then bad[#bad + 1] = id
    elseif have[id] then dup = dup + 1
    elseif count >= max then over = over + 1
    else have[id] = true; list[#list + 1] = id; count = count + 1; n = n + 1 end
  end
  if n > 0 then S.setPug(raid, name, list) end
  return n, bad, dup, over
end

-------------------------------------------------------------------------------
-- Annonce d'une pièce au raid
-------------------------------------------------------------------------------
function S.announceText(id, link)
  link = link or select(2, CF.GetItemInfo(id)) or CF.itemName(id)
  local best, win, all = S.verdict(id, S.inRaidFilter())
  if not best then
    local bis = {}
    for _, n in ipairs(CF.needers(id)) do if not n.has and CF.inGroup(n.name) then bis[#bis + 1] = short(n.name) end end
    return link .. Tr" : aucune Smart SR, jet libre" .. (#bis > 0 and (Tr" (BiS pour " .. table.concat(bis, ", ") .. ")") or "") .. "."
  end
  local names = {}; for _, x in ipairs(win) do names[#names + 1] = short(x.name) end
  local txt = link .. Tr" : SR" .. best .. " " .. table.concat(names, ", ")
  if #win == 1 then txt = txt .. Tr" remporte la pièce."
  else txt = txt .. Tr", /rand entre " .. (#win == 2 and Tr"les deux" or (Tr"les " .. #win)) .. "." end
  local others = {}
  for _, x in ipairs(all) do if x.rank > best and #others < 4 then others[#others + 1] = short(x.name) .. " SR" .. x.rank end end
  if #others > 0 then txt = txt .. Tr" Ensuite : " .. table.concat(others, ", ") .. "." end
  return txt
end
