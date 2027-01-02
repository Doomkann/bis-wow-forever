-- Compagnon Forever : outils de guilde. Calendrier des soirées de raid (inscriptions et soft réserve de chaque soirée),
-- historique du butin, présence et préparation du raid.
-- Tout passe par les messages d'addon (préfixe CmpFvr1) entre les membres qui ont l'addon ; rien n'est envoyé ailleurs.
--
-- Messages (champs séparés par |) :
--   E|1|soirée|raid|heure|réserves par joueur|bonus SR+|meneur|verrou|titre   création ou réglages d'une soirée (meneur)
--   I|1|soirée|joueur|statut|spé                                              inscription d'un joueur (yes, maybe, late, no)
--   R|1|soirée|joueur|id.id                                                   réserves d'un joueur (0 : aucune)
--   X|1|soirée                                                                soirée supprimée (meneur)
--   K|1|soirée|verrouillée(1/0)|quotas (CLASSE=n.CLASSE=n)                    composition : verrou et places par classe (meneur)
--   A|1|soirée|joueur|in/bench/-                                              un joueur retenu, remplaçant, ou rien (meneur)
--   L|1|date|joueur|id|type|raid|soirée                                       une pièce attribuée (partage de l'historique)
--   M|1|raid|nombre|date                                                      nombre de Smart SR par joueur pour un raid (meneur)
--   C|1|rang|date                                                                  rang de guilde minimum pour mener (maître de guilde)
--   P|1|soirée|joueur|id.id|statut|spé                                        PU (joueur sans l'addon) : réserves et inscription, par un officier ; statut x : retiré
local CF = CompagnonForever
local Tr = CF.Tr
local D = CompagnonForeverData
local G = {}
CF.guild = G

CF.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("CompagnonForever", "Version"))
  or (GetAddOnMetadata and GetAddOnMetadata("CompagnonForever", "Version")) or "0.7"

local function short(n) return CF.short(n) end
local function now() return CF.now() end

-------------------------------------------------------------------------------
-- Données de la guilde (sauvegardées par personnage dans CompagnonForeverDB, par guilde)
-------------------------------------------------------------------------------
function G.data()
  local db = CF.db; db.guilds = db.guilds or {}
  local k = CF.guildKey()
  local g = db.guilds[k]
  if not g then g = { events = {}, loot = {}, att = {}, cfg = { rank = 1 } }; db.guilds[k] = g end
  g.events = g.events or {}; g.loot = g.loot or {}; g.att = g.att or {}; g.cfg = g.cfg or { rank = 1 }
  g.sessions = nil   -- soft réserves de la 0.7, sans soirée : remplacées par les soirées
  return g
end

-- Raids : clé, nom, pièces
G.RAIDS = {}
for _, r in ipairs(D.raids or {}) do
  local set = {}; for _, id in ipairs(r.ids) do set[id] = true end
  G.RAIDS[r.k] = { k = r.k, n = r.n, m = r.m, ids = r.ids, set = set }
end
G.RAID_ORDER = {}; for _, r in ipairs(D.raids or {}) do G.RAID_ORDER[#G.RAID_ORDER + 1] = r.k end
function CF.onLanguage() for _, r in pairs(G.RAIDS) do r.n = Tr(r.n) end end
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
-- Rangs : qui peut mener (soirées, composition, historique) : officiers et maître de guilde
-------------------------------------------------------------------------------
local ranks, firsts = {}, {}   -- nom complet -> rang de guilde (0 = maître de guilde) ; prénoms seuls : rang, ou false si plusieurs
local function full(name) return CF.short(name) end
G.rosterLoaded = false
G.roster = { old = 0, club = 0, sample = "" }   -- pour /cf diag
local claims = {}   -- grade annoncé par chaque membre avec sa liste (canal de guilde)
local function plain(v) if type(v) ~= "string" or v == "" or (issecretvalue and issecretvalue(v)) then return nil end return v end
-- autre écriture du nom, tirée de l'identifiant du personnage : prénom, puis nom (ou royaume)
local function guidName(guid)
  if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) or not GetPlayerInfoByGUID then return nil end
  local ok, _, _, _, _, _, n, r = pcall(GetPlayerInfoByGUID, guid)
  n, r = ok and plain(n) or nil, ok and plain(r) or nil
  return n and (r and not string.find(n, " ", 1, true) and (n .. " " .. r) or n) or nil
end
-- Membres et grades. Deux sources : GetGuildRosterInfo (ancienne) et C_Club, celle qu'utilise l'interface de Forever.
-- G.members : { nom = { online, cls, level, rank } }, pour l'onglet Guilde et pour savoir à qui redemander sa ligne
local function guildRows()
  local out, mem = {}, {}
  local function member(name, guid, online, cls, level, rank)
    local best = name and string.find(name, " ", 1, true) and name or guid or name
    if not best then return end
    CF.learnName(best); best = full(best)
    local m = mem[best]; if not m then m = {}; mem[best] = m end
    m.online = m.online or online or false; m.cls = m.cls or plain(cls); m.level = m.level or level; m.rank = m.rank or rank
  end
  local n = GetNumGuildMembers and GetNumGuildMembers() or 0
  G.roster.old, G.roster.club = 0, 0
  for i = 1, n do
    local ok, r = pcall(function() return { GetGuildRosterInfo(i) } end)
    local name = ok and plain(r[1])
    if name and type(r[3]) == "number" then
      out[#out + 1] = { name, r[3] }; G.roster.old = G.roster.old + 1
      local g = guidName(r[17]); if g then out[#out + 1] = { g, r[3], true } end
      member(name, g, r[9] == true or r[9] == 1, r[11], r[4], r[3])
      if i == 1 then G.roster.sample = name end
    end
  end
  pcall(function()
    local id = C_Club and C_Club.GetGuildClubId and C_Club.GetGuildClubId(); if not id then return end
    local rows, base = {}, 1
    for _, mid in ipairs(C_Club.GetClubMembers(id) or {}) do
      local m = C_Club.GetMemberInfo(id, mid)
      if m and type(m.guildRankOrder) == "number" then
        rows[#rows + 1] = m
        -- numérotation des grades recalée sur le mien
        if m.isSelf then local _, _, mine = GetGuildInfo("player"); if mine then base = m.guildRankOrder - mine end end
      end
    end
    for _, m in ipairs(rows) do
      local r, name, g = m.guildRankOrder - base, plain(m.name), guidName(m.guid)
      if name then out[#out + 1] = { name, r } end
      if g then out[#out + 1] = { g, r, true } end
      if name or g then
        local cls; if m.classID and GetClassInfo then pcall(function() cls = select(2, GetClassInfo(m.classID)) end) end
        member(name, g, m.presence == 1 or m.presence == 4 or m.presence == 5, cls, m.level, r)
      end
      if name or g then G.roster.club = G.roster.club + 1; if G.roster.old == 0 and G.roster.club == 1 then G.roster.sample = name or g end end
    end
  end)
  if next(mem) then G.members = mem end
  return out
end
G.members = {}
function G.scanRoster()
  local rowsG = guildRows()
  for _, x in ipairs(rowsG) do CF.learnName(x[1]) end
  wipe(ranks); wipe(firsts)
  for _, x in ipairs(rowsG) do
    local name = CF.bareName(x[1])
    if string.find(name, " ", 1, true) then ranks[full(name)] = x[2]
    elseif not x[3] then
      -- prénoms seuls : le même membre peut venir des deux sources, deux grades différents sous un même prénom sont ambigus
      if firsts[name] == nil then firsts[name] = x[2] elseif firsts[name] ~= x[2] then firsts[name] = false end
    end
  end
  if #rowsG > 0 then G.rosterLoaded = true end
end
-- rang de guilde d'un joueur (nom complet) ; nil s'il n'est pas connu. strict : sans le grade annoncé
function G.rankOf(name, strict)
  if not name then return nil end
  name = full(name)
  if name == CF.me() then local _, _, ri = GetGuildInfo("player"); return ri end
  if ranks[name] then return ranks[name] end
  -- liste de guilde sans nom de famille : accepté seulement si ce prénom n'a qu'un grade
  local f = firsts[string.match(name, "^(%S+)") or ""]
  if f then return f end
  -- la liste de guilde ne dit rien de ce joueur : son addon annonce son grade. Seuls des membres parlent sur le canal de guilde.
  if strict then return nil end
  return claims[name]
end
-- grade annoncé avec la liste d'un membre
function G.claim(name, r)
  if type(r) ~= "number" or r < 0 or r > 9 or claims[name] == r then return end
  claims[name] = r
  if G.release then G.release() end
end

-- Ramène les données enregistrées à « Prénom Nom » : avant la 0.14 elles étaient sous « Prénom-Royaume », d'où des joueurs en double.
-- Un PU saisi par son seul prénom prend aussi son nom complet quand il rejoint le groupe.
local rekeyed
function G.rekey(force)
  if not CF.char or (rekeyed == CF.nameVer and not force) then return end
  rekeyed = CF.nameVer
  local me = CF.me()
  local first = string.match(me, "^(%S+)")
  -- « monPrénom-Royaume » : c'est l'ancienne clé de mon personnage, même si un autre membre a le même prénom
  local function key(k) if string.find(k, "-", 1, true) and CF.bareName(k) == first then return me end return full(k) end
  local function move(t, stamp)
    local ks = {}; for k in pairs(t or {}) do ks[#ks + 1] = k end
    for _, k in ipairs(ks) do
      local nk = key(k)
      if nk ~= k then
        local cur, old = t[nk], t[k]
        if cur == nil or (stamp and (old[stamp] or 0) > (cur[stamp] or 0)) then t[nk] = old end
        t[k] = nil
      end
    end
  end
  -- toutes les guildes enregistrées : à la connexion, le jeu ne donne pas encore le nom de la guilde
  for _, r in pairs(CF.db.roster or {}) do
    move(r, "t")
    for who, e in pairs(r) do e.self = who == me or nil end
  end
  for _, g in pairs(CF.db.guilds or {}) do
    for _, e in pairs(g.events or {}) do
      move(e.sign, "t"); move(e.gone); move(e.res); move(e.pug); move(e.lineup)
      if e.owner and e.owner ~= "" then e.owner = key(e.owner) end
      if e.editor then e.editor = key(e.editor) end
    end
    for _, b in pairs(g.smart or {}) do
      move(b, "ver"); b[me] = nil
      for _, e in pairs(b) do if e.editor then e.editor = key(e.editor) end end
    end
    for _, x in ipairs(g.loot or {}) do x.p = key(x.p) end
    for _, d in pairs(g.att or {}) do move(d.names) end
  end
  G.lootVer = (G.lootVer or 0) + 1
end
-- Grades qui gèrent (1 = maître de guilde, comme dans le jeu). Dans l'ordre : « CF:3 » écrit dans les informations de guilde (grades 1 à 3,
-- lu par tout le monde, même si le maître de guilde n'a pas l'addon), sinon le réglage du maître de guilde, sinon les grades 1 et 2
-- (ou la valeur de GUILD_GRADES pour les guildes qui l'ont demandé).
local GUILD_GRADES = { ["clients fidèles"] = 3 }   -- nom en minuscules ; maître de guilde, raid leader, officiers
local infoGrade
function G.readInfoText()
  local ok, t = pcall(function() return (GetGuildInfoText and GetGuildInfoText()) or (C_GuildInfo and C_GuildInfo.GetInfoText and C_GuildInfo.GetInfoText()) end)
  if not ok or type(t) ~= "string" or t == "" then return end
  local n = tonumber(string.match(t, "%f[%w]CF%s*:%s*(%d+)"))
  infoGrade = n and n >= 1 and n <= 10 and n or nil
end
function G.gradeFromInfo() return infoGrade end
function G.maxGrade()
  if infoGrade then return infoGrade end
  local cfg = G.data().cfg
  if cfg.rankT or (cfg.rank and cfg.rank ~= 1) then return cfg.rank + 1 end
  return GUILD_GRADES[string.lower(CF.guildKey())] or 2
end
function G.myGrade() local _, name, ri = GetGuildInfo("player"); if not ri then return nil end return ri + 1, name end
-- officiers et maître de guilde seulement
function G.canLead(name)
  name = name or CF.me()
  local r = G.rankOf(name)
  return r ~= nil and r < G.maxGrade()
end
function G.isGM(name) local r = G.rankOf(name or CF.me()); return r == 0 end
function G.myRank() local _, _, ri = GetGuildInfo("player"); return ri end

-------------------------------------------------------------------------------
-- Envoi : file d'attente pour ne pas dépasser le débit permis
-------------------------------------------------------------------------------
local function post(msg, chans) for _, c in ipairs(chans) do CF.send(msg, c) end end
G.post = function(m, c) return post(m, c) end
-- le canal de guilde suffit, sauf si le raid compte des joueurs d'ailleurs (ils ne lisent que le canal de raid)
local function outsiders()
  if not G.rosterLoaded then return false end
  for i = 1, GetNumGroupMembers() do local n = CF.raidName(i); if n and G.rankOf(n) == nil then return true end end
  return false
end
local function chansFor(raidToo)
  local out = {}
  if IsInGuild() then out[#out + 1] = "GUILD" end
  if raidToo and IsInRaid() and (#out == 0 or outsiders()) then out[#out + 1] = "RAID"
  elseif raidToo and #out == 0 and IsInGroup() then out[#out + 1] = "PARTY" end
  return out
end

G.chansFor = function(r) return chansFor(r) end

-------------------------------------------------------------------------------
-- Soirées de raid : date et heure du pull, inscriptions, soft réserve
-------------------------------------------------------------------------------
G.STATUS = CF.late{ yes = "Présent", maybe = "Peut-être", late = "En retard", no = "Absent" }
G.STATUS_ORDER = { "yes", "late", "maybe", "no" }
local function evts() return G.data().events end
function G.event(id) return id and evts()[id] or nil end
-- la soft réserve est ouverte jusqu'à l'heure du pull, sauf si le meneur l'a fermée ou rouverte à la main
function G.isOpen(e)
  if not e then return false end
  if e.lock == "open" then return true end
  if e.lock == "closed" then return false end
  return now() < (e.t or 0)
end
-- soirées à venir (et celles de moins de 6 h), les plus proches d'abord ; puis les passées si demandé
function G.events(past)
  local up, old = {}, {}
  for _, e in pairs(evts()) do if not e.deleted then if (e.t or 0) > now() - 6 * 3600 then up[#up + 1] = e else old[#old + 1] = e end end end
  table.sort(up, function(a, b) return a.t < b.t end)
  table.sort(old, function(a, b) return a.t > b.t end)
  if past then for _, e in ipairs(old) do if #up >= 12 then break end; up[#up + 1] = e end end
  return up
end
-- soirée en cours (le butin et la présence s'y rattachent) : commencée depuis moins de 6 h, ou qui commence dans moins de 2 h
function G.active(raid)
  local best, bd
  for _, e in pairs(evts()) do
    if not e.deleted and (not raid or e.raid == raid) then
      local d = now() - (e.t or 0)
      if d > -2 * 3600 and d < 6 * 3600 and (not bd or math.abs(d) < bd) then best, bd = e, math.abs(d) end
    end
  end
  return best
end
-- soirée choisie dans le calendrier (sinon la prochaine)
function G.selected()
  local g = G.data()
  local e = G.event(g.sel)
  -- un raid passé ne reste choisi que si on vient de cliquer dessus : à la connexion suivante, on revient au prochain
  if e and not e.deleted and (e.t > now() - 6 * 3600 or G.picked == g.sel) then return e end
  return G.events()[1]
end
function G.select(id) G.picked = id; G.data().sel = id; G.changed() end

local function sendEvent(e)
  post(table.concat({ "E", "1", e.id, e.raid, e.t, e.max or 1, e.plus or 0, e.owner or "", e.lock or "auto", (e.title or ""):gsub("|", "/"):sub(1, 60), e.ver or 0, e.lockT or 0 }, "|"), { "GUILD" })
end
-- Inscription retirée : la date reste dans e.gone, sinon la copie plus ancienne d'un autre joueur réinscrirait l'absent
local function dropSign(e, who, t)
  e.gone = e.gone or {}; e.gone[who] = t
  e.sign[who] = nil; e.res[who] = nil
  local k = short(who); if e.lineup and e.lineup[k] then e.lineup[k] = nil; e.cver = math.max(e.cver or 0, math.floor(t)) end
end
-- date d'une réponse : celle du joueur lui-même, toujours plus récente que sa réponse ou son retrait précédents
local function stamp(e, who)
  local last = math.max(e.sign[who] and e.sign[who].t or 0, e.gone and e.gone[who] or 0)
  return math.max(now(), last + 1)
end
local function backSign(e, who) if e.gone then e.gone[who] = nil end end
local function sendSign(e)
  local me = CF.playerKey(); local x = e.sign[me]
  -- le « x » final veut dire « retirée » ; les versions d'avant 0.28 ne le lisent pas et affichent Absent
  if not x and e.gone and e.gone[me] then post(table.concat({ "I", "1", e.id, me, "no", "", "x", math.floor(e.gone[me]) }, "|"), chansFor(true)) end
  if not x then return end
  post(table.concat({ "I", "1", e.id, me, x.s, x.spec or "", "", math.floor(x.t or now()) }, "|"), chansFor(true))
end
local function sendMine(e)
  local me = CF.playerKey()
  local ids = (e.res[me] and #e.res[me] > 0) and table.concat(e.res[me], ".") or "0"
  post(table.concat({ "R", "1", e.id, me, ids }, "|"), chansFor(true))
end
local function newEvent(id) local e = { id = id, sign = {}, res = {}, lock = "auto", max = 1, plus = 10, lineup = {}, quota = {} }; evts()[id] = e; return e end
local function fix(e) e.lineup = e.lineup or {}; e.quota = e.quota or {}; return e end

-- Composition : places par classe, joueurs retenus ou remplaçants, verrou (officiers)
G.SIZE = { barrow = 10, hyjal = 20, ony = 40 }
G.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
function G.classOfSpec(spec) return spec and D.specs[spec] and D.specs[spec].c end
function G.lineState(e, name)
  if not e then return nil end
  local x = e.sign[full(name)]; if x and x.s == "no" then return nil end   -- un absent n'a pas de place
  return fix(e).lineup[short(name)]
end
-- le joueur a répondu Absent : sa place est libérée, chez tout le monde de la même façon
local function freeLine(e, who, t)
  local k = short(who); if not e.lineup or not e.lineup[k] then return false end
  local held = e.lineup[k] == "in"; e.lineup[k] = nil; e.cver = math.max(e.cver or 0, math.floor(t)); return held
end
local function tellFreed(e, who, why)
  if G.canLead() and (e.t or 0) > now() then print(Tr"|cffe8c26aCompagnon Forever|r : " .. short(who) .. why .. " (" .. G.raidName(e.raid) .. " " .. date(Tr"%d/%m", e.t) .. ").") end
end
local function sendComp(e, all)
  local q = {}
  for c, n in pairs(fix(e).quota) do q[#q + 1] = c .. "=" .. n end
  post(table.concat({ "K", "1", e.id, e.locked and "1" or "0", table.concat(q, "."), e.cver or 0, all and "1" or "" }, "|"), { "GUILD" })
end
local function sendLine(e, name) post(table.concat({ "A", "1", e.id, short(name), fix(e).lineup[short(name)] or "-", e.cver or 0 }, "|"), { "GUILD" }) end
function G.setLine(e, name, state)
  if not e or not G.canLead() then return end
  fix(e).lineup[short(name)] = state; e.editor, e.cver = CF.me(), math.max(now(), (e.cver or 0) + 1)
  sendLine(e, name); G.changed()
end
function G.setQuota(e, cls, n)
  if not e or not G.canLead() then return end
  fix(e).quota[cls] = n; e.editor, e.cver = CF.me(), math.max(now(), (e.cver or 0) + 1)
  sendComp(e); G.changed()
end
function G.setLocked(e, on)
  if not e or not G.canLead() then return end
  e.locked = on and true or nil; e.editor, e.cver = CF.me(), math.max(now(), (e.cver or 0) + 1)
  sendComp(e); G.changed()
end
-- Ma place a changé : on me le dit, une fois, quand les messages des officiers se sont calmés (une composition arrive en plusieurs morceaux)
local placeWait
local function watchPlace()
  if placeWait then return end
  placeWait = true
  C_Timer.After(4, function()
    placeWait = nil
    for _, e in ipairs(G.events()) do
      local st = G.lineState(e, CF.me()) or nil
      if e.t > now() and st ~= e.told then
        local was = e.told; e.told = st
        if st or (was and e.sign[CF.playerKey()] and e.sign[CF.playerKey()].s ~= "no") then
          print(Tr"|cffe8c26aCompagnon Forever|r : " .. G.raidName(e.raid) .. " " .. date(Tr"%d/%m à %H:%M", e.t) .. Tr" : " .. (st == "in" and Tr"vous êtes retenu." or st == "bench" and Tr"vous êtes remplaçant." or Tr"vous n'avez plus de place pour l'instant."))
        end
      end
    end
  end)
end
-- compte des retenus et des inscrits par classe
function G.lineCounts(e)
  local c = { total = 0, bench = 0, cls = {}, signed = {} }
  if not e then return c end
  fix(e)
  for who, x in pairs(e.sign) do
    local cls = G.classOfSpec(x.spec)
    if cls and x.s ~= "no" then c.signed[cls] = (c.signed[cls] or 0) + 1 end
    local st = x.s ~= "no" and e.lineup[short(who)]
    if st == "in" then c.total = c.total + 1; if cls then c.cls[cls] = (c.cls[cls] or 0) + 1 end elseif st == "bench" then c.bench = c.bench + 1 end
  end
  return c
end
-- retenir automatiquement : Présent, puis En retard, puis Peut-être, par ordre d'inscription, dans les places par classe et la taille du raid
function G.autoFill(e)
  if not e or not G.canLead() then return end
  fix(e)
  local list = {}
  for who, x in pairs(e.sign) do if x.s ~= "no" then list[#list + 1] = { name = short(who), s = x.s, t = x.t or 0, cls = G.classOfSpec(x.spec) } end end
  local rk = { yes = 1, late = 2, maybe = 3 }
  table.sort(list, function(a, b) if rk[a.s] ~= rk[b.s] then return rk[a.s] < rk[b.s] end return a.t < b.t end)
  local size, n, per = G.SIZE[e.raid] or 40, 0, {}
  e.lineup = {}
  for _, x in ipairs(list) do
    local q = x.cls and e.quota[x.cls]
    if n < size and (not q or (per[x.cls] or 0) < q) then e.lineup[x.name] = "in"; n = n + 1; if x.cls then per[x.cls] = (per[x.cls] or 0) + 1 end
    else e.lineup[x.name] = "bench" end
  end
  e.editor, e.cver = CF.me(), math.max(now(), (e.cver or 0) + 1)
  sendComp(e, true)
  for name in pairs(e.lineup) do sendLine(e, name) end
  G.changed()
end

-- créer une soirée (meneur)
function G.create(raid, t, max, plus, title)
  if not G.canLead() then return nil end
  local id = CF.me() .. "-" .. now()
  local n = 1; while evts()[id] do n = n + 1; id = CF.me() .. "-" .. now() .. "-" .. n end
  local e = newEvent(id)
  e.raid, e.t, e.max, e.plus, e.owner, e.title = raid, t, max or 1, plus or 0, CF.me(), title or ""
  if t < now() + 60 then e.lock = "open" end   -- raid créé pour tout de suite : les Smart SR se verrouillent au premier boss
  e.ver = now(); G.data().sel = e.id
  sendEvent(e); G.changed()
  return e
end
function G.update(e, fields)
  if not e or not G.canLead() then return end
  for k, v in pairs(fields) do e[k] = v end
  e.ver = math.max(now(), (e.ver or 0) + 1)
  sendEvent(e); G.changed()
end
-- Smart SR d'un raid : verrouillées à l'heure prévue, plus tôt par un officier ou au premier boss engagé ; un officier peut les rouvrir
function G.close(e) if e and G.canLead() then e.lockT = now(); G.update(e, { lock = "closed" }) end end
function G.reopen(e) G.update(e, { lock = "open" }) end
function G.remove(e)
  if not e or not G.canLead() then return end
  e.deleted, e.ver = true, math.max(now(), (e.ver or 0) + 1)
  post("X|1|" .. e.id .. "|" .. e.ver, { "GUILD" }); G.changed()
end

-- s'inscrire
function G.sign(e, status)
  if not e then return end
  local t = stamp(e, CF.playerKey()); backSign(e, CF.playerKey())
  e.sign[CF.playerKey()] = { s = status, spec = CF.mainSpec(), t = t }
  if status == "no" then freeLine(e, CF.playerKey(), t) end
  if status == "no" and e.res[CF.playerKey()] then e.res[CF.playerKey()] = {}; sendMine(e) end
  sendSign(e); G.changed()
end
-- retirer mon inscription : comme si je n'avais pas répondu (la place donnée par les officiers est perdue, ma liste Smart SR reste)
function G.unsign(e)
  local me = CF.playerKey()
  if not e or not e.sign[me] then return end
  dropSign(e, me, stamp(e, me)); sendSign(e); G.changed()
end
function G.withdrew(e) return e and e.gone and e.gone[CF.playerKey()] ~= nil or false end
-- ma spé 1 a changé : mes inscriptions aux soirées à venir suivent
function G.respec()
  local me, sp = CF.me(), CF.mainSpec()
  for _, e in ipairs(G.events()) do
    local x = e.sign[me]
    if x and x.spec ~= sp and (e.t or 0) > now() then x.spec = sp; sendSign(e) end
  end
  G.changed()
end
function G.myStatus(e) local x = e and e.sign[CF.playerKey()]; return x and x.s end
function G.signups(e)
  local out = {}
  if not e then return out end
  for who, x in pairs(e.sign) do out[#out + 1] = { name = who, s = x.s, spec = x.spec, t = x.t } end
  local rank = { yes = 1, late = 2, maybe = 3, no = 4 }
  table.sort(out, function(a, b) if rank[a.s] ~= rank[b.s] then return (rank[a.s] or 9) < (rank[b.s] or 9) end return a.name < b.name end)
  return out
end
-- composition prévue : rôles des inscrits présents, en retard ou peut-être
function G.planned(e)
  local c = { tank = 0, healer = 0, melee = 0, ranged = 0, yes = 0, maybe = 0, no = 0 }
  for _, x in ipairs(G.signups(e)) do
    if x.s == "no" then c.no = c.no + 1
    else
      if x.s == "maybe" then c.maybe = c.maybe + 1 else c.yes = c.yes + 1 end
      local role = x.spec and D.specs[x.spec] and D.specs[x.spec].role
      if role == "tank" then c.tank = c.tank + 1 elseif role == "healer" then c.healer = c.healer + 1
      elseif role == "melee" then c.melee = c.melee + 1 elseif role then c.ranged = c.ranged + 1 end
    end
  end
  return c
end

-- soft réserve de la soirée
function G.mine(e) e = e or G.selected(); return e and e.res[CF.playerKey()] or {} end
function G.reserve(id, e)
  e = e or G.selected()
  if not e then return false, Tr"Aucune soirée choisie." end
  if not G.isOpen(e) then return false, Tr"La soft réserve de cette soirée est fermée." end
  local st = G.myStatus(e)
  if not st or st == "no" then return false, Tr"Inscrivez-vous à la soirée avant de réserver." end
  if e.locked and G.lineState(e, CF.me()) ~= "in" then return false, Tr"Composition verrouillée : seuls les joueurs retenus réservent." end
  local me = CF.playerKey(); e.res[me] = e.res[me] or {}
  local l = e.res[me]
  for _, x in ipairs(l) do if x == id then return false, Tr"Déjà réservée." end end
  if #l >= (e.max or 1) then table.remove(l, 1) end
  l[#l + 1] = id
  sendMine(e); G.changed()
  return true
end
function G.unreserve(id, e)
  e = e or G.selected(); if not e or not G.isOpen(e) then return end
  local l = e.res[CF.playerKey()] or {}
  for i, x in ipairs(l) do if x == id then table.remove(l, i); break end end
  sendMine(e); G.changed()
end

-- Joueurs sans l'addon (PU) : un officier enregistre leurs réserves, à la main ou sur un « !sr [pièce] » en chuchotement ou en raid.
-- Le PU est compté inscrit (Présent) et marqué PU ; ses réserves passent au butin comme les autres.
function G.isPug(e, name) return e and e.pug and e.pug[full(name)] or false end
local function sendProxy(e, name, removed)
  local l = e.res[name] or {}
  local sg = e.sign[name] or {}
  post(table.concat({ "P", "1", e.id, name, #l > 0 and table.concat(l, ".") or "0", removed and "x" or (sg.s or "yes"), sg.spec or "" }, "|"), { "GUILD" })
end
-- spé représentative d'une classe et d'un rôle (pour compter un PU dans la composition)
function G.specFor(cls, role)
  local c = D.classes[cls]; if not c then return nil end
  for _, sp in ipairs(c.specs) do
    local r = D.specs[sp] and D.specs[sp].role
    if r == role or (role == "ranged" and r == "caster") then return sp end
  end
  return nil
end
-- inscrire un PU (sans réserve), ou changer son statut, sa classe ou son rôle
function G.proxySign(e, name, status, spec)
  if not e or not G.canLead() then return false, Tr"Seuls les officiers inscrivent les PU." end
  if not name or name == "" then return false, Tr"Indiquez le nom du joueur." end
  name = full(name)
  e.pug = e.pug or {}; e.pug[name] = true
  local old, t = e.sign[name] or {}, stamp(e, name)
  backSign(e, name)
  e.sign[name] = { s = status or old.s or "yes", spec = spec or old.spec, t = t, pug = true }
  sendProxy(e, name); G.changed()
  return true
end
-- retirer un PU de la soirée (inscription, réserves, place dans la composition)
function G.proxyRemove(e, name)
  if not e or not G.canLead() then return end
  name = full(name)
  if not (e.pug and e.pug[name]) then return end
  local t = stamp(e, name); dropSign(e, name, t); e.pug[name] = nil
  post(table.concat({ "P", "1", e.id, name, "0", "x", "", math.floor(t) }, "|"), { "GUILD" })
  G.changed()
end
function G.proxyReserve(e, name, id, remove)
  if not e or not G.canLead() then return false, Tr"Seuls les officiers enregistrent les réserves des PU." end
  if not name or name == "" then return false, Tr"Indiquez le nom du joueur." end
  name = full(name)
  e.pug = e.pug or {}; e.pug[name] = true
  local t = stamp(e, name); backSign(e, name)
  e.sign[name] = e.sign[name] or { s = "yes", t = t, pug = true }
  e.res[name] = e.res[name] or {}
  local l = e.res[name]
  if remove then
    if id then for i, x in ipairs(l) do if x == id then table.remove(l, i); break end end else wipe(l) end
  elseif id then
    for _, x in ipairs(l) do if x == id then return false, Tr"Déjà réservée." end end
    if #l >= (e.max or 1) then table.remove(l, 1) end
    l[#l + 1] = id
  end
  sendProxy(e, name); G.changed()
  return true
end

-- bonus SR+ : soirées précédentes du même raid, consécutives, où le joueur réservait déjà la pièce sans l'obtenir
local function received(player, id, after)
  for _, x in ipairs(G.data().loot) do if x.id == id and short(x.p) == short(player) and x.t >= after then return true end end
  return false
end
-- date à laquelle le joueur a reçu la pièce (après une date donnée), ou nil
local function receivedAt(player, id, after)
  local best
  for _, x in ipairs(G.data().loot) do if x.id == id and short(x.p) == short(player) and x.t >= after and (not best or x.t < best) then best = x.t end end
  return best
end
-- mon historique de soft réserves : une ligne par pièce et par raid, soirées où je l'ai réservée, et si je l'ai eue
function G.myHistory()
  local me, by = CF.playerKey(), {}
  for _, e in pairs(evts()) do
    local l = not e.deleted and e.res[me]
    if l then
      for _, id in ipairs(l) do
        local k = (e.raid or "") .. ":" .. id
        local h = by[k] or { id = id, raid = e.raid, dates = {}, events = {} }
        table.insert(h.dates, e.t); table.insert(h.events, e); by[k] = h
      end
    end
  end
  local out = {}
  for _, h in pairs(by) do
    table.sort(h.dates)
    h.first, h.last = h.dates[1], h.dates[#h.dates]
    h.got = receivedAt(me, h.id, h.first - 3600)
    out[#out + 1] = h
  end
  table.sort(out, function(a, b) if (a.got and 1 or 0) ~= (b.got and 1 or 0) then return not a.got end return a.last > b.last end)
  return out
end
-- pièces que j'ai déjà réservées sans les obtenir : id -> nombre de soirées
function G.pendingMine(raid)
  local out = {}
  for _, h in ipairs(G.myHistory()) do if not h.got and (not raid or h.raid == raid) then out[h.id] = #h.dates end end
  return out
end
function G.bonus(player, id, e)
  e = e or G.selected(); if not e or (e.plus or 0) <= 0 then return 0 end
  local list = {}
  for _, x in pairs(evts()) do if not x.deleted and x.raid == e.raid and (x.t or 0) < (e.t or 0) then list[#list + 1] = x end end
  table.sort(list, function(a, b) return a.t > b.t end)
  local n = 0
  for _, x in ipairs(list) do
    local had = false
    for who, ids in pairs(x.res) do if short(who) == short(player) then for _, i in ipairs(ids) do if i == id then had = true end end end end
    if not had or received(player, id, x.t - 3600) then break end
    n = n + 1
  end
  return n * e.plus
end
-- réserves sur cette pièce (soirée en cours par défaut) : { {nom, bonus}, ... }, plus gros bonus d'abord
function G.reservers(id, e)
  e = e or G.active(G.raidOfItem(id)) or G.active() or G.selected(); local out = {}
  if not e then return out end
  for who, ids in pairs(e.res) do
    if not e.locked or G.lineState(e, who) == "in" then
      for _, i in ipairs(ids) do if i == id then out[#out + 1] = { name = who, bonus = G.bonus(who, id, e) } end end
    end
  end
  table.sort(out, function(a, b) if a.bonus ~= b.bonus then return a.bonus > b.bonus end return a.name < b.name end)
  return out
end
function G.byItem(e)
  e = e or G.selected(); local m, out = {}, {}
  if not e then return out end
  for _, ids in pairs(e.res) do for _, i in ipairs(ids) do m[i] = true end end
  for id in pairs(m) do out[#out + 1] = { id = id, who = G.reservers(id, e) } end
  table.sort(out, function(a, b) if #a.who ~= #b.who then return #a.who > #b.who end return a.id < b.id end)
  return out
end

-- présence réelle comparée aux inscriptions (soirées passées) : venus, inscrits absents, venus sans inscription
function G.turnout(e)
  if not e or (e.t or 0) > now() then return nil end
  local day = G.data().att[date("%Y-%m-%d", e.t - 6 * 3600)]
  if not day then return nil end
  local out = { came = {}, noshow = {}, unsigned = {} }
  for name in pairs(day.names) do
    local signed
    for who, x in pairs(e.sign) do if short(who) == name and x.s ~= "no" then signed = true end end
    if signed then out.came[#out.came + 1] = name else out.unsigned[#out.unsigned + 1] = name end
  end
  for who, x in pairs(e.sign) do if (x.s == "yes" or x.s == "late") and not day.names[short(who)] then out.noshow[#out.noshow + 1] = short(who) end end
  return out
end

-- Calendrier du jeu : les événements de guilde dont le titre nomme un raid deviennent des soirées (lecture seule)
local CAL_WORDS = { barrow = { "profondeurs", "barrow", "saisons" }, hyjal = { "hyjal" }, ony = { "onyxia", "ony " } }
local function raidFromTitle(t)
  t = " " .. string.lower(t or "") .. " "
  for k, words in pairs(CAL_WORDS) do for _, w in ipairs(words) do if string.find(t, w, 1, true) then return k end end end
end
local seenCal = {}
local CAL_STATUS = { [1] = "yes", [3] = "yes", [6] = "yes", [8] = "maybe", [2] = "no", [4] = "no" }
function G.readCalendar()
  if not (C_Calendar and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent and C_Calendar.GetMonthInfo) then return 0 end
  local found = 0
  seenCal = {}
  local ok = pcall(function()
    local cur = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
    for off = 0, 1 do
      local mi = C_Calendar.GetMonthInfo(off)
      if mi then
        for day = 1, mi.numDays or 31 do
          local past = off == 0 and cur and day < (cur.monthDay or 0) - 1
          if not past then
            for i = 1, (C_Calendar.GetNumDayEvents(off, day) or 0) do
              local ev = C_Calendar.GetDayEvent(off, day, i)
              local kind = ev and ev.calendarType
              local by = ev and ev.invitedBy
              local fromOfficer = (by and by ~= "" and G.canLead(by)) or ((not by or by == "") and kind == "GUILD_ANNOUNCEMENT")
              if ev and (kind == "GUILD_EVENT" or kind == "GUILD_ANNOUNCEMENT") and fromOfficer then
                local raid = raidFromTitle(ev.title)
                local st = ev.startTime
                if raid and st then
                  local t = time({ year = st.year or mi.year, month = st.month or mi.month, day = st.monthDay or day, hour = st.hour or 20, min = st.minute or 0 })
                  local id = "cal-" .. date("%Y%m%d%H%M", t) .. "-" .. raid
                  seenCal[id] = true
                  local e = G.event(id) or newEvent(id)
                  e.raid, e.t, e.title, e.cal = raid, t, ev.title, true; if e.calGone then e.deleted, e.calGone = nil, nil end
                  e.owner = by or e.owner or ""
                  local mine = CAL_STATUS[ev.inviteStatus or -1]
                  if mine and not e.sign[CF.playerKey()] and not G.withdrew(e) then e.sign[CF.playerKey()] = { s = mine, spec = CF.mainSpec(), t = now(), cal = true } end
                  found = found + 1
                end
              end
            end
          end
        end
      end
    end
  end)
  -- soirées du calendrier à venir qui n'y sont plus (supprimées dans le jeu) : retirées aussi
  if ok and G.rosterLoaded then
    for id, e in pairs(evts()) do
      if e.cal and not e.deleted and (e.t or 0) > now() and not seenCal[id] then e.deleted, e.calGone = true, true; found = found + 1 end
    end
  end
  if ok and found > 0 then G.changed() end
  return found
end

-- rappel à la connexion : soirée dans les 48 h sans inscription
function G.remind()
  for _, e in ipairs(G.events()) do
    if e.t > now() and e.t - now() < 48 * 3600 and not G.myStatus(e) and not G.withdrew(e) then
      print(Tr"|cffe8c26aCompagnon Forever|r : " .. G.raidName(e.raid) .. " " .. date(Tr"%d/%m à %H:%M", e.t) .. Tr": vous n'avez pas encore répondu. Tapez /cf, onglet Raids.")
      -- une fois par jour et par raid, hors combat : la question, avec ses réponses
      local day = date("%Y-%m-%d", now())
      if CF.guildUI and CF.char and CF.char.asked ~= day .. e.id and not (InCombatLockdown and InCombatLockdown()) and not IsInRaid() then
        CF.char.asked = day .. e.id
        local function ans(s) return function() G.sign(e, s); if s ~= "no" and CF.smart and #CF.smart.mine(e.raid).ids == 0 then print(Tr"|cffe8c26aCompagnon Forever|r : " .. Tr"c'est noté. Pensez à votre liste Smart SR : /cf, onglet Mes Smart SR.") end end end
        CF.guildUI.ask("raid" .. e.id, G.raidName(e.raid) .. ", " .. date(Tr"%d/%m à %H:%M", e.t), Tr"Votre guilde prévoit ce raid. Viendrez-vous ? Vous pourrez changer d'avis dans l'onglet Raids.",
          { { Tr"Présent", "green", ans("yes") }, { Tr"Peut-être", "dark", ans("maybe") }, { Tr"Absent", "dark", ans("no") }, { Tr"Plus tard", "dark", function() end } })
      end
      return
    end
  end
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
  if CF.smart then local r = CF.smart.rank(player, id); if r then return "sr", r end end
  for _, r in ipairs(G.reservers(id)) do if short(r.name) == short(player) then return "sr" end end
  for _, n in ipairs(CF.needers(id)) do if short(n.name) == short(player) and not n.has then return "bis" end end
  return ""
end
function G.addLoot(e, silent)
  local g = G.data()
  for _, x in ipairs(g.loot) do
    if x.id == e.id and short(x.p) == short(e.p) and math.abs(x.t - e.t) < 600 then return false end
  end
  local k = 1; while g.loot[k] and g.loot[k].t > e.t do k = k + 1 end   -- une ligne reçue d'un officier se range à sa date
  table.insert(g.loot, k, e)
  while #g.loot > 400 do table.remove(g.loot) end
  G.lootVer = (G.lootVer or 0) + 1
  if not silent then G.changed() end
  return true
end
local function onLootMsg(msg)
  if not IsInRaid() then return end
  local who, link = nil, nil
  if P_OTHER then who, link = string.match(msg, P_OTHER) end
  if not who and P_OTHER_N then who, link = string.match(msg, P_OTHER_N) end
  if not who and P_SELF then link = string.match(msg, P_SELF); if link then who = CF.me() end end
  if not who and P_SELF_N then link = string.match(msg, P_SELF_N); if link then who = CF.me() end end
  local id = itemId(link); if not id or not who then return end
  local raid = G.raidOfItem(id) or G.currentRaid()
  if not raid and (quality(id) or 0) < 4 then return end   -- hors raid connu : les pièces épiques seulement
  if (quality(id) or 0) < 3 then return end
  if CF.loot then CF.loot.received(who, id) end
  local ev = G.active(raid)
  G.addLoot({ t = now(), p = short(who), id = id, k = G.kindFor(who, id), r = raid or "", ev = ev and ev.id or nil })
end
-- partager l'historique (meneur) : les 60 dernières lignes
function G.shareLoot()
  if not G.canLead() then return 0 end
  local n = 0
  for i = 1, math.min(60, #G.data().loot) do
    local e = G.data().loot[i]
    post(table.concat({ "L", "1", e.t, e.p, e.id, e.k or "", e.r or "", e.ev or "" }, "|"), { "GUILD" }); n = n + 1
  end
  return n
end
-- À la connexion de quelqu'un, un officier (un seul : les autres l'entendent) renvoie les pièces reçues depuis 15 jours dans nos raids :
-- une pièce déjà obtenue fait remonter les suivantes, tout le monde doit donc avoir le même historique pour voir les mêmes rangs.
--   Z|1|heure:joueur:pièce:raid;…   (0.38 et plus)
local lootAt, lootWait = -999, false
function G.relayLoot()
  if lootWait or not G.canLead() then return end
  lootWait = true
  C_Timer.After(math.max(0, 120 - (GetTime() - lootAt)) + 12 + math.random() * 20, function()
    lootWait = false
    if GetTime() - lootAt < 60 then return end
    local n, cur = 0, ""
    for _, e in ipairs(G.data().loot) do
      if n < 40 and e.k == "sr" and e.t > now() - 15 * 86400 then
        local part = table.concat({ math.floor(e.t), e.p, e.id, e.r or "" }, ":"); n = n + 1
        if #cur + #part > 225 then post("Z|1|" .. cur, { "GUILD" }); cur = "" end
        cur = cur .. (cur ~= "" and ";" or "") .. part
      end
    end
    if cur ~= "" then lootAt = GetTime(); post("Z|1|" .. cur, { "GUILD" }) end
  end)
end
-- corriger le type d'une attribution (SR, BiS, autre)
function G.setKind(e, k) e.k = k; G.changed() end
function G.removeLoot(e) local g = G.data(); G.lootVer = (G.lootVer or 0) + 1; for i, x in ipairs(g.loot) do if x == e then table.remove(g.loot, i); break end end; G.changed() end

-------------------------------------------------------------------------------
-- Présence : relevée à chaque boss vaincu, ou à la main
-------------------------------------------------------------------------------
local function today() return date("%Y-%m-%d", now() - 6 * 3600) end
function G.snapshot(raidKey)
  if not IsInRaid() then return 0 end
  local g, day = G.data(), today()
  g.att[day] = g.att[day] or { raid = raidKey or G.currentRaid() or "", names = {} }
  local n = 0
  for i = 1, GetNumGroupMembers() do
    local _, _, _, _, _, _, _, online = GetRaidRosterInfo(i)
    local name = CF.raidName(i)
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
function G.missingEnchants(spec)
  spec = spec or CF.spec(); local out = {}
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
function CF.prepInfo(spec)
  spec = spec or CF.spec(); if not spec or not D.opt or not D.opt[spec] or not CF.opt then return "" end
  local ok, res = pcall(function()
    local th = CF.opt.talentHit(spec)
    local _, tot = CF.opt.score(spec, CF.opt.worn(spec), th)
    local hit = (tot.hit or 0) + th
    local cap = D.specs[spec].role == "healer" and 0 or (D.specs[spec].cap or 0)
    return #G.missingEnchants(spec) .. "." .. math.floor(hit * 10 + 0.5) .. "." .. cap .. "." .. tostring(CF.VERSION):gsub("[^%w]", "_")
  end)
  return ok and res or ""
end

-- Composition et buffs du groupe de raid
G.BUFFS = CF.late{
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
      local name = CF.unitName(u); local _, cls = UnitClass(u)
      if name then out[#out + 1] = { name = name, cls = cls, group = 1, online = true, e = byShort[name] } end
    end
    return out
  end
  for i = 1, n do
    local _, rank, sub, _, _, cls, _, online = GetRaidRosterInfo(i)
    local name = CF.raidName(i)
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
-- Messages de gestion arrivés avant que la liste de guilde soit chargée : le grade de l'expéditeur est inconnu, on les garde un moment
local held = {}
local function askRoster() if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() elseif GuildRoster then GuildRoster() end end
G.refreshRoster = function() askRoster() end
local function release()
  local h = held; held = {}
  for _, m in ipairs(h) do if GetTime() - m[5] < 120 then CF.onGuildMsg(m[1], m[2], m[3], m[4], m[5]) end end
end
G.release = function() if #held > 0 then release() end end
local MANAGE = { E = true, X = true, K = true, A = true, L = true, C = true, P = true, M = true, N = true, Z = true }
function CF.onGuildMsg(tag, msg, chan, sender, since)
  local f = { strsplit("|", msg) }
  local g = G.data()
  -- gestion (soirées, composition, historique, rang) : seulement par le canal de guilde, donc d'un membre de la guilde
  if (tag == "W" or tag == "V") and CF.smart then CF.smart.onMsg(tag, f, chan, sender); return end
  if tag == "F" then if CF.aid then CF.aid.onMsg(f, chan, sender) end return end
  if tag == "O" or tag == "U" or tag == "T" or tag == "Y" then if CF.craft then CF.craft.onMsg(tag, f, chan, sender) end return end
  if (tag == "B" or tag == "J") and CF.loot then CF.loot.onMsg(tag, f, chan, sender); return end
  if tag == "S" then if chan == "GUILD" then G.heardAsk(); G.answerRaids() end return end
  if tag == "D" then if chan == "GUILD" then G.onBeat(f[3], sender) end return end
  if MANAGE[tag] and chan ~= "GUILD" then return end
  if MANAGE[tag] and (G.rankOf(sender) == nil or not GetGuildInfo("player")) then
    if not since then CF.netLog(tag .. " de " .. sender .. Tr" : grade pas encore connu, gardé"); askRoster() end
    if #held < 200 then held[#held + 1] = { tag, msg, chan, sender, since or GetTime() } end
    return
  end
  if MANAGE[tag] and tag ~= "C" and not G.canLead(sender) then CF.netLog(tag .. " de " .. sender .. Tr" refusé : grade " .. G.rankOf(sender) + 1 .. Tr", autorisés 1 à " .. G.maxGrade()); return end
  if tag == "E" then
    local id, raid, t = f[3], f[4], tonumber(f[5])
    if not id or not G.RAIDS[raid] or not t then return end
    local e = G.event(id)
    if not G.canLead(sender) then return end
    -- version : un officier peut renvoyer le raid d'un autre ; une copie plus ancienne ou un raid supprimé ne revient pas
    local ver = tonumber(f[11]) or 0
    if e and (ver < (e.ver or 0) or (e.deleted and ver <= (e.ver or 0))) then return end
    if not e then CF.netLog(Tr"raid reçu de " .. sender .. Tr" : " .. raid .. " " .. date("%d/%m %H:%M", t)) end
    e = e or newEvent(id)
    e.ver, e.heard = ver, GetTime()
    local lt = tonumber(f[12]); if lt then e.lockT = lt > 0 and lt or nil end
    e.raid, e.t, e.max, e.plus, e.owner, e.lock = raid, t, tonumber(f[6]) or 1, tonumber(f[7]) or 0, full(f[8]), f[9] or "auto"
    if f[10] and f[10] ~= "" then e.title = f[10] end
    e.deleted = nil
    G.changed()
  elseif tag == "I" then
    local e, who = G.event(f[3]), f[4]
    if not e or not who or not G.STATUS[f[5]] then return end   -- inscrit sous le nom de l'expéditeur, jamais celui du message
    -- date donnée par le joueur (0.30 et plus) ; sinon, ou si son horloge est folle, celle de la réception
    local t = tonumber(f[8]); if not t or math.abs(t - now()) > 90 * 86400 or t > now() + 3600 then t = nil end
    if f[7] == "x" then
      if e.sign[sender] or not (e.gone and e.gone[sender]) then
        local held = G.lineState(e, sender) == "in"
        dropSign(e, sender, t or now())
        if held then tellFreed(e, sender, Tr" avait une place et retire son inscription") end
        G.changed()
      end
      return
    end
    backSign(e, sender)
    e.sign[sender] = { s = f[5], spec = f[6] ~= "" and f[6] or nil, t = t or now() }
    if f[5] == "no" and freeLine(e, sender, t or now()) then tellFreed(e, sender, Tr" avait une place et ne vient plus") end
    G.changed()
  elseif tag == "R" then
    local e, who, ids = G.event(f[3]), f[4], f[5]
    if not e or not who then return end
    local l = {}
    for x in string.gmatch(ids or "", "[^%.]+") do local n = tonumber(x); if n and n > 0 and #l < (e.max or 1) then l[#l + 1] = n end end
    e.res[sender] = l
    G.changed()
  elseif tag == "K" then
    local e = G.event(f[3]); if not e or not G.canLead(sender) then return end
    local cv = tonumber(f[6]) or 0; if cv < (e.cver or 0) then return end
    e.cver = math.max(cv, e.cver or 0)
    fix(e); e.locked = f[4] == "1" or nil; e.quota = {}
    if f[7] == "1" then e.lineup = {} end   -- composition complète : les places suivent
    for k, n in string.gmatch(f[5] or "", "(%u+)=(%d+)") do e.quota[k] = tonumber(n) end
    e.editor = short(sender); G.changed()
  elseif tag == "A" then
    local e = G.event(f[3]); if not e or not f[4] or not G.canLead(sender) then return end
    local cv = tonumber(f[6]) or 0; if cv < (e.cver or 0) then return end
    e.cver = math.max(cv, e.cver or 0)
    fix(e).lineup[short(f[4])] = (f[5] == "in" or f[5] == "bench") and f[5] or nil
    if short(f[4]) == CF.me() then watchPlace() end
    e.editor = short(sender); G.changed()
  elseif tag == "P" then
    local e, who = G.event(f[3]), f[4]
    if not e or not who or not G.canLead(sender) then return end
    who = full(who)
    e.pug = e.pug or {}
    if f[6] == "x" then
      e.pug[who] = nil; dropSign(e, who, tonumber(f[8]) or stamp(e, who))
      G.changed(); return
    end
    e.pug[who] = true
    local old, t = e.sign[who] or {}, stamp(e, who)
    backSign(e, who)
    e.sign[who] = { s = G.STATUS[f[6] or ""] and f[6] or old.s or "yes", spec = (f[7] and f[7] ~= "" and D.specs[f[7]]) and f[7] or old.spec, t = old.t or t, pug = true }
    local l = {}
    for x in string.gmatch(f[5] or "", "[^%.]+") do local n = tonumber(x); if n and n > 0 and #l < (e.max or 1) then l[#l + 1] = n end end
    e.res[who] = l
    G.changed()
  elseif tag == "X" then
    local e = G.event(f[3])
    if e and G.canLead(sender) and (tonumber(f[4]) or now()) >= (e.ver or 0) then e.deleted = true; e.ver = tonumber(f[4]) or now(); G.changed() end
  elseif tag == "N" then
    -- réponses relayées par un officier : celles des absents parviennent à ceux qui se connectent ; la plus récente gagne
    local e = G.event(f[3]); if not e or not G.canLead(sender) then return end
    for name, st, spec, t0, pug in string.gmatch(f[4] or "", "([^:;]+):(%a+):([^:;]*):(%d+):(%d)") do
      local who, t = full(name), tonumber(t0)
      local g0 = e.gone and e.gone[who]
      if who == CF.me() or t > now() + 3600 then   -- ma réponse ne vient que de moi
      elseif st == "gone" then
        if t > (g0 or 0) and t > (e.sign[who] and e.sign[who].t or 0) then dropSign(e, who, t) end
      -- un officier resté sur une ancienne version relaie un retrait comme une absence, datée de sa réception
      elseif g0 and (t <= g0 or (st == "no" and spec == "" and t < g0 + 300)) then
      elseif G.STATUS[st] and (not e.sign[who] or (e.sign[who].t or 0) < t) then
        backSign(e, who)
        e.sign[who] = { s = st, spec = D.specs[spec] and spec or nil, t = t, pug = pug == "1" or nil }
        if pug == "1" then e.pug = e.pug or {}; e.pug[who] = true end
      end
    end
    G.changed()
  elseif tag == "L" then
    if not G.canLead(sender) then return end
    local t, p, id = tonumber(f[3]), f[4], tonumber(f[5])
    if t and p and id then G.addLoot({ t = t, p = p, id = id, k = f[6] or "", r = f[7] or "", ev = f[8] ~= "" and f[8] or nil }, true); G.changed() end
  elseif tag == "Z" then
    lootAt = GetTime()   -- un officier s'en charge, inutile de répéter
    local any
    for t0, p, id0, r in string.gmatch(f[3] or "", "(%d+):([^:;]+):(%d+):(%a*)") do
      local t, id = tonumber(t0), tonumber(id0)
      if t <= now() + 3600 and t > now() - 20 * 86400 and G.addLoot({ t = t, p = p, id = id, k = "sr", r = r }, true) then any = true end
    end
    if any then G.changed() end
  elseif tag == "M" then
    if G.canLead(sender) and CF.smart then CF.smart.onLimit(f[3], tonumber(f[4]), tonumber(f[5])) end
  elseif tag == "C" then
    -- du maître de guilde, ou relayé par un officier déjà reconnu si le réglage est plus récent que le mien
    local r, t = tonumber(f[3]), tonumber(f[4])
    if not r or r < 0 or r > 9 then return end
    if t and t > now() + 3600 then return end
    -- sans date : simple valeur par défaut d'une ancienne version, qui ne remplace pas un vrai réglage
    if not t then if G.isGM(sender) and not g.cfg.rankT then g.cfg.rank = r; G.changed() end return end
    if (G.isGM(sender) and t >= (g.cfg.rankT or 0)) or (G.canLead(sender) and t > (g.cfg.rankT or 0)) then g.cfg.rank, g.cfg.rankT = r, t; G.changed() end
  end
end
-- tout ce qu'il faut pour connaître un raid : le raid, la composition, les réponses
local function sendAll(e)
  sendEvent(e); e.heard = GetTime()
  if e.cver or (e.lineup and next(e.lineup)) then sendComp(e, true); for name in pairs(fix(e).lineup) do sendLine(e, name) end end
  local cur, parts = "", {}
  for who, x in pairs(e.sign) do parts[#parts + 1] = who .. ":" .. x.s .. ":" .. (x.spec or "") .. ":" .. math.floor(x.t or 0) .. ":" .. (x.pug and 1 or 0) end
  for who, t in pairs(e.gone or {}) do parts[#parts + 1] = who .. ":gone::" .. math.floor(t) .. ":0" end
  for _, part in ipairs(parts) do
    if #cur + #part > 190 then post("N|1|" .. e.id .. "|" .. cur, { "GUILD" }); cur = "" end
    cur = cur .. (cur ~= "" and ";" or "") .. part
  end
  if cur ~= "" then post("N|1|" .. e.id .. "|" .. cur, { "GUILD" }) end
end
-- le créateur répond tout de suite ; s'il est absent, un autre officier le fait après quelques secondes (un seul : les autres l'entendent)
function G.answerRaids()
  if not G.canLead() then return end
  local n = 0
  for _, e in pairs(evts()) do
    if not e.cal and (e.t or 0) > now() - 6 * 3600 and n < 8 then
      n = n + 1
      local function go()
        if e.deleted then if (e.t or 0) > now() then post("X|1|" .. e.id .. "|" .. (e.ver or now()), { "GUILD" }) end else sendAll(e) end
      end
      if short(e.owner or "") == CF.me() then if GetTime() - (e.sentAt or -99) > 20 then e.sentAt = GetTime(); go() end
      else C_Timer.After(5 + math.random() * 6, function() if GetTime() - (e.heard or -99) > 15 then e.heard = GetTime(); go() end end) end
    end
  end
end
-- demande légère des raids (ouverture de l'onglet Raids), au plus toutes les 2 minutes
local askedAt = -999
function G.heardAsk() askedAt = math.max(askedAt, GetTime() - 95) end   -- la réponse va à toute la guilde : inutile de redemander aussitôt
function G.askRaids()
  if not IsInGuild() or GetTime() - askedAt < 120 then return end
  askedAt = GetTime(); post("S|1", { "GUILD" })
end
-------------------------------------------------------------------------------
-- Synchronisation automatique : toutes les 3 minutes, un officier connecté (un seul, les autres l'entendent et se taisent) envoie un
-- résumé D des raids à venir. Celui à qui il manque un raid, une composition ou des réponses les demande (S), sans rien cliquer.
--   D|1|raid~version~version de la composition~réponses~supprimé~retraits;…   (retraits : 0.28 et plus)
-------------------------------------------------------------------------------
local BEAT = 180
local beatAt = 0
local function countSigns(e) local n = 0; for _ in pairs(e.sign) do n = n + 1 end return n end
local function countGone(e) local n = 0; for _ in pairs(e.gone or {}) do n = n + 1 end return n end
function G.beat()
  if not IsInGuild() or not G.canLead() or GetTime() - beatAt < BEAT - 20 then return end
  local cur = ""
  for _, e in pairs(evts()) do
    if not e.cal and (e.t or 0) > now() - 6 * 3600 then
      local part = table.concat({ e.id, e.ver or 0, e.cver or 0, countSigns(e), e.deleted and 1 or 0, countGone(e) }, "~")
      if #cur + #part > 230 then post("D|1|" .. cur, { "GUILD" }); cur = "" end
      cur = cur .. (cur ~= "" and ";" or "") .. part
    end
  end
  if cur ~= "" then post("D|1|" .. cur, { "GUILD" }); beatAt = GetTime() end
end
local function onBeat(list, sender)
  if G.canLead(sender) then beatAt = GetTime() end
  local miss
  for id, ver, cver, n, del, gone in string.gmatch(list or "", "([^~;]+)~(%d+)~(%d+)~(%d+)~(%d)~?(%d*)") do
    local e = G.event(id)
    if not e then if del == "0" then miss = true end
    elseif tonumber(ver) > (e.ver or 0) or (del == "0" and not e.deleted and (tonumber(cver) > (e.cver or 0) or tonumber(n) > countSigns(e) or (tonumber(gone) or 0) > countGone(e))) then miss = true
    elseif G.canLead() and tonumber(ver) < (e.ver or 0) then
      -- c'est lui qui est en retard : je lui envoie ma version
      C_Timer.After(2 + math.random() * 4, function() if GetTime() - (e.heard or -99) > 15 then e.heard = GetTime(); if e.deleted then post("X|1|" .. e.id .. "|" .. e.ver, { "GUILD" }) else sendAll(e) end end end)
    end
  end
  if miss then
    CF.netLog(Tr"il me manque des informations sur un raid, demandées")
    C_Timer.After(1 + math.random() * 8, function() if GetTime() - askedAt > 25 then askedAt = GetTime(); post("S|1", { "GUILD" }) end end)
  end
end
G.onBeat = onBeat
local function loop() C_Timer.After(BEAT + math.random() * 20, function() pcall(G.beat); loop() end) end
G.startBeat = function() C_Timer.After(45 + math.random() * 30, function() pcall(G.beat) end); loop() end

-- quelqu'un se connecte (Q) : raids d'abord, puis mes réponses, mes listes et les réglages
function CF.onQuery()
  local me = CF.playerKey()
  G.answerRaids()
  for i, e in ipairs(G.events()) do
    if i > 6 then break end
    if e.cal and G.canLead() and e.editor and short(e.editor) == me then sendComp(e, true); for name in pairs(fix(e).lineup) do sendLine(e, name) end end
    sendSign(e)
  end
  local cfg = G.data().cfg
  if G.isGM() or (cfg.rankT and G.canLead()) then post("C|1|" .. (G.gradeFromInfo() and cfg.rank or G.maxGrade() - 1) .. (cfg.rankT and ("|" .. cfg.rankT) or ""), { "GUILD" }) end
  if CF.smart then CF.smart.onQuery() end
  G.relayLoot()
  if CF.craft then CF.craft.announce() end
  if CF.aid then CF.aid.announce() end
end
-- /cf diag : pourquoi un raid ou un joueur n'apparaît pas
function G.diag()
  local L, n = {}, CF.net
  local function P(k, v) L[#L + 1] = k .. Tr" : " .. tostring(v) end
  local g, gn = G.myGrade()
  P(Tr"Version", CF.VERSION); P(Tr"Personnage", CF.me())
  P(Tr"Guilde", (GetGuildInfo("player") or Tr"aucune") .. Tr", grade " .. (g or "?") .. " " .. (gn or "")); P(Tr"Grades qui gèrent", Tr"1 à " .. G.maxGrade())
  P(Tr"Liste de guilde", G.roster.old .. Tr" membres lus par l'ancienne source, " .. G.roster.club .. Tr" par la nouvelle, exemple « " .. G.roster.sample .. Tr" »")
  local worn = {}; for i = 1, 18 do local id = i ~= 4 and GetInventoryItemID("player", i); if id then worn[#worn + 1] = id .. " " .. CF.itemName(id) end end
  P(Tr"Pièces portées", #worn > 0 and table.concat(worn, ", ") or Tr"aucune lue")
  P(Tr"En attente", #held .. Tr" messages dont l'expéditeur n'a pas de grade connu")
  local codes = {}; for c, k in pairs(n.codes) do codes[#codes + 1] = "code " .. c .. " x" .. k end
  P("Messages", n.ok .. Tr" envoyés, " .. n.late .. Tr" remis à plus tard" .. (#codes > 0 and (Tr", REFUSÉS : " .. table.concat(codes, ", ")) or ""))
  local spec = CF.spec()
  if spec and D.opt[spec] then
    local th, t = CF.opt.talentHit(spec), {}
    for slot, id in pairs(CF.opt.worn(spec)) do local h = CF.opt.vecOf(spec, id).hit or 0; if h ~= 0 then t[#t + 1] = CF.itemName(id) .. " " .. slot .. " " .. string.format("%.1f", h) .. (D.items[id] and "" or Tr" (lu dans le jeu)") end end
    P(Tr"Toucher", Tr"talents " .. th .. (#t > 0 and (", " .. table.concat(t, ", ")) or Tr", aucune pièce"))
  end
  local rx = {}; for k, c in pairs(n.rx) do rx[#rx + 1] = k .. " x" .. c end; table.sort(rx)
  P(Tr"Messages reçus", #rx > 0 and table.concat(rx, ", ") or "AUCUN"); P(Tr"Demandes de membres", n.asked .. ", " .. CF.heardCount() .. Tr" membres ont répondu depuis la connexion" .. (n.errs and (Tr", ERREURS x" .. n.errs) or ""))
  local seen = {}; for who, e in pairs(CF.roster()) do if not e.self then seen[#seen + 1] = who .. " (" .. (e.prep and e.prep.ver or "?") .. ", " .. math.floor((now() - (e.t or 0)) / 60) .. Tr" min, grade " .. ((G.rankOf(who) or -2) + 1) .. (G.rankOf(who, true) == nil and claims[who] and Tr" annoncé" or "") .. ")" end end
  local on, no = 0, {}; for who, m in pairs(G.members) do if m.online and who ~= CF.me() then on = on + 1; if not CF.hasHeard(who) then no[#no + 1] = who end end end
  P(Tr"Connectés selon le jeu", on .. Tr" autres membres" .. (#no > 0 and (Tr", sans réponse : " .. table.concat(no, ", ")) or Tr", tous ont répondu"))
  P(Tr"Membres vus avec l'addon", #seen > 0 and table.concat(seen, " ; ") or Tr"aucun")
  for _, e in pairs(evts()) do P(Tr"Raid", (e.raid or "?") .. " " .. date("%d/%m %H:%M", e.t or 0) .. Tr" par " .. (e.owner or "?") .. (e.deleted and Tr" SUPPRIMÉ" or "")) end
  P("Journal", #n.log == 0 and Tr"vide" or ""); for _, l in ipairs(n.log) do L[#L + 1] = "  " .. l end
  CF.showText(Tr"Diagnostic de la synchronisation", Tr"Ctrl+A puis Ctrl+C pour copier, et envoyez le texte.", table.concat(L, "\n"))
end
function G.setRank(r)
  if not G.isGM() then return end
  r = math.max(0, math.min(9, r))
  local cfg = G.data().cfg
  cfg.rank, cfg.rankT = r, math.max(now(), (cfg.rankT or 0) + 1)
  post("C|1|" .. r .. "|" .. cfg.rankT, { "GUILD" }); G.changed()
end

-------------------------------------------------------------------------------
-- Annonces dans la discussion du raid
-------------------------------------------------------------------------------
-- « !sr [pièce] » en chuchotement ou dans le canal de raid : pris en charge par un seul officier,
-- le chef du raid s'il est officier, sinon l'officier qui a créé la soirée.
-- Officier qui enregistre les « !sr » : le chef du raid s'il est officier, sinon le créateur de la soirée s'il est là,
-- sinon le premier officier du raid par ordre alphabétique. Chaque client fait le même calcul.
function G.handlerName(e)
  if not e or not IsInRaid() then return nil end
  local leader, owner, first
  for i = 1, GetNumGroupMembers() do
    local _, rank = GetRaidRosterInfo(i)
    local n = CF.raidName(i)
    if n and G.canLead(n) and (n == CF.me() or CF.hasHeard(n)) then
      local s2 = short(n)
      if rank == 2 then leader = s2 end
      if e.owner and short(e.owner) == s2 then owner = s2 end
      if not first or s2 < first then first = s2 end
    end
  end
  return leader or owner or first
end
local function handlesChat(e)
  if not e or not G.canLead() then return false end
  return G.handlerName(e) == CF.me()
end
-- 255 caractères au plus par message (un lien de pièce en prend 80 environ) : coupé après une virgule ou une phrase
local function pieces(text)
  local out = {}
  while #text > 240 do
    local cut, skip
    for i in string.gmatch(text, "(), ") do if i > 240 then break end; cut, skip = i, 2 end
    for i in string.gmatch(text, "()%. ") do if i > 240 then break end; if not cut or i > cut then cut, skip = i, 2 end end
    if not cut then break end
    out[#out + 1] = string.sub(text, 1, cut); text = string.sub(text, cut + skip)
  end
  out[#out + 1] = text
  return out
end
local function whisper(to, text) for _, t in ipairs(pieces("[Compagnon Forever] " .. text)) do CF.chat(t, "WHISPER", nil, to) end end
-- le joueur est-il dans mon groupe de raid ? (nom complet, royaume compris)
function G.inRaid(name)
  if not name or not IsInRaid() then return false end
  local want = full(name)
  for i = 1, GetNumGroupMembers() do
    local n = CF.raidName(i)
    if n and full(n) == want then return true end
  end
  return false
end
-- soirée concernée par un « !sr » : celle du raid où l'on se trouve, ouverte de préférence, la plus proche de l'heure
function G.chatEvent()
  local here, best, bs = G.currentRaid(), nil, nil
  for _, e in pairs(evts()) do
    local d = now() - (e.t or 0)
    if not e.deleted and d > -2 * 3600 and d < 6 * 3600 then
      local sc = math.abs(d) - (here and e.raid == here and 1e6 or 0) - (G.isOpen(e) and 1e5 or 0)
      if not bs or sc < bs then best, bs = e, sc end
    end
  end
  return best
end
-- Aide aux joueurs sans l'addon : pièces numérotées à choisir. menus[nom] = { raid, ids, t }
local menus = {}
local ROLE_FR = CF.late{ tank = "Tank", healer = "Soins", melee = "Dégâts mêlée", ranged = "Dégâts distance", caster = "Dégâts magiques" }
local ROLE_ORDER = { "tank", "healer", "melee", "ranged", "caster" }
local function classInRaid(name)
  for i = 1, GetNumGroupMembers() do
    local n = CF.raidName(i)
    if n and full(n) == full(name) then local _, _, _, _, _, cls = GetRaidRosterInfo(i); return cls end
  end
end
-- pièces de ce raid pour la spé (O.suits : BiS d'abord, puis intéressantes), ou de toute la classe si on ne connaît pas la spé ;
-- par rôle, les plus souvent citées d'abord
function G.srIdeas(raid, name, spec)
  local cls, set, out = classInRaid(name), G.RAIDS[raid].set, {}
  for _, role in ipairs(ROLE_ORDER) do
    local n, l = {}, {}
    for sp, d in pairs(D.specs) do
      if d.role == role and ((spec and sp == spec) or (not spec and d.c == cls)) then
        for id, v in pairs(CF.opt.suits(sp)) do
          if set[id] then if not n[id] then n[id] = 0; l[#l + 1] = id end; n[id] = n[id] + (v == 3 and 2 or v == 4 and 0.1 or 1) end
        end
      end
    end
    table.sort(l, function(a, b) if n[a] ~= n[b] then return n[a] > n[b] end return a < b end)
    if #l > 0 then out[#out + 1] = { role = role, ids = l } end
  end
  return out
end
local function sendIdeas(raid, name, sender, e)
  local x = e and e.sign[name]
  local groups, have, ids, lines = G.srIdeas(raid, name, x and D.specs[x.spec or ""] and x.spec), {}, {}, {}
  for _, id in ipairs(CF.smart.listOf(raid, name) or {}) do have[id] = true end
  local cap = #groups > 2 and 6 or 10
  for _, g in ipairs(groups) do
    local t = {}
    for _, id in ipairs(g.ids) do
      if not have[id] and #t < cap then ids[#ids + 1] = id; t[#t + 1] = #ids .. " = " .. CF.itemName(id) end
    end
    if #t > 0 then lines[#lines + 1] = (#groups > 1 and ROLE_FR[g.role] or Tr"Pièces conseillées") .. Tr" : " .. table.concat(t, ", ") .. "." end
  end
  if #ids == 0 then whisper(sender, Tr"écrivez !sr suivi du nom de la pièce voulue, même incomplet."); return end
  menus[name] = { raid = raid, ids = ids, t = now() }
  for _, l in ipairs(lines) do whisper(sender, l) end
  whisper(sender, Tr"répondez avec les numéros, la priorité d'abord. Exemple : !sr 3 1. Autre pièce : !sr et son nom, même incomplet.")
end
-- pièces du raid dont le nom contient le texte ; un nom exact l'emporte
local function findItems(raid, text)
  local q, out = CF.norm(text), {}
  if #q < 3 then return out end
  for _, id in ipairs(G.RAIDS[raid].ids) do
    local it, hit = D.items[id] or {}, false
    for _, nm in ipairs({ CF.itemName(id), it[1] or "", it[2] or "" }) do
      nm = CF.norm(nm)
      if nm == q then return { id } end
      if string.find(nm, q, 1, true) then hit = true end
    end
    if hit then out[#out + 1] = id end
  end
  return out
end
local function numbersOnly(t) return string.find(t, "%d") and not string.find(string.gsub(string.lower(t), "%f[%a]et%f[%A]", ""), "[^%d%s,;%.%+%-/]") end
-- réponse en chuchotement par de simples numéros, sans !sr, dans les 10 minutes qui suivent la proposition
function G.isPick(msg, sender)
  local m = sender and menus[full(sender)]
  return m and now() - m.t < 600 and numbersOnly(msg or "") and true or false
end
function G.onChatSR(msg, sender)
  local body = string.match(msg or "", "^%s*![sS][rR]%s*(.-)%s*$")
  if not body or not sender then return end
  -- seulement les joueurs présents dans le raid : un chuchotement de n'importe qui d'autre est ignoré, sans réponse
  if not G.inRaid(sender) then return end
  local e = G.chatEvent()
  local raid = (e and e.raid) or G.currentRaid()
  if not raid or not handlesChat(e or {}) then return end
  local S = CF.smart
  local name = full(sender)
  -- il a l'addon : sa liste ne vient que de lui, une seconde liste écrite par un officier le contredirait
  if CF.hasHeard(name) then whisper(sender, Tr"vous avez l'addon : faites votre liste avec /cf, onglet Mes Smart SR."); return end
  local max = S.limit(raid, name)
  local function listText()
    local t = {}
    for _, x in ipairs(S.effective(raid, name)) do t[#t + 1] = "SR" .. x.rank .. " " .. CF.itemName(x.id) end
    return #t > 0 and table.concat(t, ", ") or nil
  end
  local low = string.lower(body)
  if low:match("^annul") or low:match("^effac") or low:match("^cancel") or low:match("^clear") or low:match("^reset") then
    if S.locked(raid) then whisper(sender, Tr"les Smart SR sont verrouillées, votre liste ne change plus."); return end
    S.setPug(raid, name, {})
    whisper(sender, Tr"liste Smart SR effacée pour " .. G.raidName(raid) .. Tr". Vous pouvez la refaire avec !sr.")
    return
  end
  local ids = {}
  for id in string.gmatch(body, "item:(%d+)") do ids[#ids + 1] = tonumber(id) end
  if #ids == 0 and body == "" then
    local t, n = listText(), #S.effective(raid, name)
    if t then whisper(sender, Tr"votre liste (" .. n .. " / " .. max .. Tr") : " .. t .. "." .. (S.locked(raid) and Tr" Les Smart SR sont verrouillées." or Tr" !sr annuler pour recommencer.")) end
    if n < max and not (t and S.locked(raid)) then sendIdeas(raid, name, sender, e) end
    return
  elseif #ids == 0 and numbersOnly(body) then
    local m = menus[name]
    if not m or m.raid ~= raid then sendIdeas(raid, name, sender, e); return end
    for x in string.gmatch(body, "%d+") do
      local id = m.ids[tonumber(x)]
      if id then ids[#ids + 1] = id else whisper(sender, Tr"le numéro " .. string.sub(x, 1, 6) .. Tr" n'est pas dans la proposition.") end
    end
    if #ids == 0 then return end
  elseif #ids == 0 then
    -- noms écrits à la main, séparés par des virgules
    local parts = {}
    if #findItems(raid, body) > 0 then parts[1] = body else for x in string.gmatch(body, "[^,;]+") do parts[#parts + 1] = x end end
    local many
    for i, x in ipairs(parts) do
      if i > 5 then break end
      x = string.gsub(string.gsub(x, "|", ""), "^%s+", "")
      if #x > 60 then x = string.gsub(string.sub(x, 1, 60), "[\192-\247][\128-\191]*$", "") end
      local l = findItems(raid, x)
      if #l == 1 then ids[#ids + 1] = l[1]
      elseif #l == 0 then whisper(sender, Tr"aucune pièce « " .. x .. Tr" » dans " .. G.raidName(raid) .. Tr". Écrivez !sr seul pour voir les pièces conseillées.")
      elseif #l > 10 then whisper(sender, #l .. Tr" pièces contiennent « " .. x .. Tr" », précisez le nom.")
      elseif not many then many = { x = x, ids = l } end
    end
    if many then
      local t = {}; for i, id in ipairs(many.ids) do t[i] = i .. " = " .. CF.itemName(id) end
      menus[name] = { raid = raid, ids = many.ids, t = now() }
      whisper(sender, Tr"plusieurs pièces pour « " .. many.x .. " ». " .. table.concat(t, ", ") .. Tr". Répondez avec le numéro, par exemple !sr 1.")
    end
    if #ids == 0 then return end
  end
  if e and e.locked and G.lineState(e, name) ~= "in" then
    whisper(sender, Tr"composition verrouillée : demandez à un officier de vous retenir."); return
  end
  -- après le verrou : seulement une première liste, que l'on peut donner en plusieurs messages pendant 3 minutes
  if S.locked(raid) then
    G.late = G.late or {}
    local k = raid .. name
    if #(S.listOf(raid, name) or {}) > 0 and not (G.late[k] and now() - G.late[k] < 180) then
      whisper(sender, Tr"les Smart SR sont verrouillées, votre liste ne change plus. Votre liste : " .. (listText() or Tr"vide") .. "."); return
    end
    G.late[k] = G.late[k] or now()
  end
  local ok, bad, dup, over = S.chatAdd(raid, name, ids)
  if e and ok > 0 and not (e.sign[name] and e.sign[name].s ~= "no") then G.proxySign(e, name, "yes") end
  for _, id in ipairs(bad) do whisper(sender, CF.itemName(id) .. Tr" ne tombe pas dans " .. G.raidName(raid) .. Tr", je ne l'ai pas ajoutée.") end
  local n = #S.effective(raid, name)
  if ok > 0 then whisper(sender, Tr"ajouté. Votre liste (" .. n .. " / " .. max .. Tr") : " .. (listText() or "") .. ".")
  elseif dup > 0 and over == 0 then whisper(sender, Tr"déjà dans votre liste : " .. (listText() or "") .. ".") end
  if over > 0 then whisper(sender, max .. Tr" pièces au maximum pour ce raid : " .. over .. Tr" non ajoutée" .. (over > 1 and "s" or "") .. Tr". !sr annuler pour recommencer.") end
end

local function say(text)
  local chan = IsInRaid() and "RAID" or (IsInGroup() and "PARTY" or nil)
  if not chan then print(Tr"|cffe8c26aCompagnon Forever|r : " .. text); return end
  for _, t in ipairs(pieces(text)) do CF.chat(t, chan) end
end
G.say = function(t) say(t) end
function G.canAnnounce() return IsInRaid() and (G.canLead() or (UnitIsGroupLeader and UnitIsGroupLeader("player")) or false) end
function G.announcePug()
  if not G.canAnnounce() then return false, Tr"Réservé au chef du raid et aux officiers, en raid." end
  local e = G.chatEvent()
  local raid = (e and e.raid) or G.currentRaid()
  if not raid then say(Tr"Pas de raid en cours pour les Smart SR."); return true end
  local who = G.handlerName(e or {})
  say("Smart SR " .. G.raidName(raid) .. Tr" : sans l'addon, " .. (who and (Tr"chuchotez !sr à " .. who) or Tr"écrivez !sr") .. Tr". Vous recevez les pièces conseillées pour votre classe, répondez avec les numéros. Autre pièce : !sr et son nom. Joueurs hors guilde : " .. CF.smart.limit("pu") .. Tr" pièces au maximum. !sr seul pour vérifier, !sr annuler pour recommencer. Au butin : la meilleure SR gagne, à égalité /rand.")
  if not who then print(Tr"|cffe8c26aCompagnon Forever|r : aucun officier avec l'addon dans le raid, les !sr ne seront pas enregistrés.") end
  return true
end

function G.announceEvent(e)
  e = e or G.selected(); if not e then return end
  local c = G.planned(e)
  if e.locked then
    local by = {}
    for name, st in pairs(fix(e).lineup) do
      if st == "in" and G.lineState(e, name) then
        local cls; for who, x in pairs(e.sign) do if short(who) == name then cls = G.classOfSpec(x.spec) end end
        cls = cls or "?"; by[cls] = by[cls] or {}; table.insert(by[cls], name)
      end
    end
    local lc = G.lineCounts(e)
    say(G.raidName(e.raid) .. " " .. date(Tr"%d/%m à %H:%M", e.t) .. Tr" : composition arrêtée, " .. lc.total .. " / " .. (G.SIZE[e.raid] or 40) .. Tr" retenus" .. (lc.bench > 0 and (", " .. lc.bench .. Tr" remplaçant" .. (lc.bench > 1 and not CF.english and "s" or "")) or "") .. ".")
    local line = ""
    for _, cls in ipairs(G.CLASS_ORDER) do
      if by[cls] then
        table.sort(by[cls])
        local part = ((D.classes[cls] and D.classes[cls].n) or cls) .. Tr" : " .. table.concat(by[cls], ", ")
        if #line + #part > 230 then say(line); line = "" end
        line = line .. (line ~= "" and " · " or "") .. part
      end
    end
    if line ~= "" then say(line) end
    return
  end
  say(G.raidName(e.raid) .. " " .. date(Tr"%d/%m à %H:%M", e.t) .. Tr" : inscriptions ouvertes dans l'addon Compagnon Forever (/cf, onglet Raids), pensez à votre liste Smart SR. Inscrits : " .. c.yes .. " (" .. c.tank .. Tr" tanks, " .. c.healer .. Tr" soigneurs).")
end
function G.announceItem(id, link)
  if CF.smart then say(CF.smart.announceText(id, link)); if CF.loot then CF.loot.announced(id) end; return end
  link = link or select(2, CF.GetItemInfo(id)) or CF.itemName(id)
  local sr, bis = {}, {}
  for _, r in ipairs(G.reservers(id)) do if CF.inGroup(r.name) then sr[#sr + 1] = short(r.name) .. (r.bonus > 0 and (" (+" .. r.bonus .. ")") or "") end end
  local seen = {}; for _, r in ipairs(G.reservers(id)) do seen[short(r.name)] = true end
  for _, n in ipairs(CF.needers(id)) do if not n.has and CF.inGroup(n.name) and not seen[short(n.name)] then bis[#bis + 1] = short(n.name) end end
  local parts = { link .. " :" }
  if #sr > 0 then parts[#parts + 1] = "SR " .. table.concat(sr, ", ") end
  if #bis > 0 then parts[#parts + 1] = (#sr > 0 and "· " or "") .. "BiS " .. table.concat(bis, ", ") end
  if #sr == 0 and #bis == 0 then parts[#parts + 1] = Tr"personne ne l'a réservée, jet libre" end
  say(table.concat(parts, " "))
end

-------------------------------------------------------------------------------
-- Événements
-------------------------------------------------------------------------------
function G.changed() if CF.onGuildChanged then CF.onGuildChanged() end end
local function onRosterEvent()
  G.rosterAt = GetTime()
  local was, g0 = G.rosterLoaded, infoGrade
  G.readInfoText()
  G.scanRoster()
  G.rekey()
  if #held > 0 then release() end
  if g0 ~= infoGrade then G.changed() end
  if CF.onRoster then CF.onRoster() end
  if G.rosterLoaded and not was then G.readCalendar() end
end
local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "GUILD_ROSTER_UPDATE", "CLUB_MEMBER_UPDATED", "INITIAL_CLUBS_LOADED", "CHAT_MSG_LOOT", "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL", "GROUP_ROSTER_UPDATE", "CALENDAR_UPDATE_EVENT_LIST",
  "CHAT_MSG_WHISPER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4, a5)
  if ev == "PLAYER_LOGIN" then
    askRoster(); C_Timer.After(8, function() G.scanRoster(); G.rekey(); G.release(); if not G.rosterLoaded then askRoster() end end)
    if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
    -- Core a déjà chargé le personnage (son cadre reçoit l'événement avant celui-ci) ; sinon le premier rang de guilde s'en charge
    CF.learnGroup(); G.rekey(true); G.startBeat()
    C_Timer.After(20, function() CF.learnGroup(); G.rekey(); G.readCalendar(); G.remind() end)
  elseif ev == "CLUB_MEMBER_UPDATED" or ev == "INITIAL_CLUBS_LOADED" then
    if not G.clubWait then G.clubWait = true; C_Timer.After(5, function() G.clubWait = nil; G.scanRoster(); G.rekey(); G.release() end) end
  elseif ev == "GUILD_ROSTER_UPDATE" and G.rosterLoaded and GetTime() - (G.rosterAt or -99) < 5 then
    -- déjà lue il y a moins de 5 s : une seule relecture à la fin du délai (les grades écrits dans les infos de guilde, eux, tout de suite)
    local g0 = infoGrade; G.readInfoText(); if g0 ~= infoGrade then G.changed() end
    if not G.rosterWait then G.rosterWait = true; C_Timer.After(5, function() G.rosterWait = nil; G.rosterAt = nil; onRosterEvent() end) end
  elseif ev == "GUILD_ROSTER_UPDATE" then onRosterEvent()
  elseif ev == "CHAT_MSG_LOOT" then a1 = plain(a1); if a1 then onLootMsg(a1) end
  elseif ev == "CHAT_MSG_WHISPER" or ev == "CHAT_MSG_RAID" or ev == "CHAT_MSG_RAID_LEADER" or ev == "CHAT_MSG_PARTY" or ev == "CHAT_MSG_PARTY_LEADER" then
    a1, a2 = plain(a1), plain(a2); if not a1 or not a2 then return end
    if string.find(a1, "^%s*![sS][rR]") then pcall(G.onChatSR, a1, a2)
    elseif ev == "CHAT_MSG_WHISPER" and G.isPick(a1, a2) then pcall(G.onChatSR, "!sr " .. a1, a2) end
  elseif ev == "ENCOUNTER_START" then
    -- raid commencé en avance : le premier boss engagé verrouille
    local e = G.currentRaid() and G.active(G.currentRaid())
    if e and G.canLead() and IsInRaid() and G.isOpen(e) and not e.lockT then G.close(e) end
  elseif ev == "ENCOUNTER_END" then if a5 == 1 or a5 == true then G.snapshot(G.currentRaid()) end
  elseif ev == "BOSS_KILL" then G.snapshot(G.currentRaid())
  elseif ev == "GROUP_ROSTER_UPDATE" then CF.learnGroup(); G.rekey()
    -- un raid qui se forme en envoie des dizaines : un seul affichage
    if not G.groupWait then G.groupWait = true; C_Timer.After(0.2, function() G.groupWait = nil; G.changed() end) end
  elseif ev == "CALENDAR_UPDATE_EVENT_LIST" then G.readCalendar()
  end
end)
