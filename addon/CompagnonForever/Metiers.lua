-- Compagnon Forever : métiers de la guilde. Niveaux et recettes de chacun, gardés en mémoire : on les voit même si le joueur est déconnecté.
-- Recettes connues : l'addon a la liste complète de chaque métier (RecettesData.lua) et demande au jeu, une par une, si le joueur la connaît
-- (IsPlayerSpell). La fenêtre du métier, quand elle s'ouvre, complète avec les recettes que la liste n'a pas.
--
-- Messages (canal de guilde, champs séparés par |) :
--   O|1|métier:niveau:max:version:nombre:version des recettes;…   mes métiers (à la connexion, sur demande, et quand ils changent)
--   O|1||nom=métier:…;…/nom=…                          métiers de joueurs déconnectés, relayés par un seul membre
--   U|1|nom|métier|version                             « envoyez ces recettes » (celui à qui il en manque)
--   T|1|nom|métier|version|niveau|max|partie|parties|… recettes : identifiants de sorts triés, écarts en base 36
--   Y|1|nombre|somme                                   ce que je connais, en résumé : le relais répond si cela diffère de ce qu'il a
local CF = CompagnonForever
local Tr = CF.Tr
local D = CompagnonForeverData
local G, U = CF.guild, CF._ui
local C, text, skinButton, card, up, solid = U.C, U.text, U.skinButton, U.card, U.up, U.solid
local GOLD, GREEN, MUTED, WARN, TITLE7 = U.GOLD, U.GREEN, U.MUTED, "|cffff8a57", U.TITLE7
local K = {}
CF.craft = K

-- identifiant de métier du jeu -> { nom, icône, a des recettes à partager, métier principal }
local I = "Interface\\Icons\\"
K.LINES = CF.late{
  [333] = { "Enchantement", I .. "Trade_Engraving", true, true }, [171] = { "Alchimie", I .. "Trade_Alchemy", true, true }, [164] = { "Forge", I .. "Trade_BlackSmithing", true, true },
  [165] = { "Travail du cuir", I .. "Trade_LeatherWorking", true, true }, [197] = { "Couture", I .. "Trade_Tailoring", true, true }, [202] = { "Ingénierie", I .. "Trade_Engineering", true, true },
  [185] = { "Cuisine", I .. "INV_Misc_Food_15", true }, [129] = { "Secourisme", I .. "Spell_Holy_SealOfSacrifice", true },
  [182] = { "Herboristerie", I .. "Trade_Herbalism", false, true }, [186] = { "Minage", I .. "Trade_Mining", false, true }, [393] = { "Dépeçage", I .. "INV_Misc_Pelt_Wolf_01", false, true }, [356] = { "Pêche", I .. "Trade_Fishing", false },
}
K.ORDER = { 333, 171, 164, 165, 197, 202, 185, 129, 182, 186, 393, 356 }
-- types de recettes, dans l'ordre affiché ; une lettre par recette dans RecettesData.lua
K.CATS = CF.late{ { "a", "Arme" }, { "d", "Arme à deux mains" }, { "s", "Bouclier" }, { "h", "Tête" }, { "e", "Épaules" }, { "k", "Cape" }, { "t", "Plastron" }, { "v", "Chemise et tabard" }, { "b", "Brassards" }, { "g", "Gants" },
  { "c", "Ceinture" }, { "j", "Jambières" }, { "p", "Bottes" }, { "r", "Bijoux" }, { "w", "Baguettes" }, { "P", "Potions" }, { "E", "Élixirs" }, { "F", "Flacons" }, { "N", "Nourriture" }, { "B", "Bandages" }, { "M", "Munitions" }, { "S", "Sacs" },
  { "U", "Consommables" }, { "C", "Composants" }, { "z", "Autres" } }
local MINVER = "0.33.0"   -- première version qui comprend ces messages

local function now() return time() end
local function short(n) return CF.short(n) end
local function me() return CF.me() end
local function send(m) if IsInGuild() then CF.send(m, "GUILD") end end

-------------------------------------------------------------------------------
-- Listes de recettes en texte court : identifiants triés, écart avec le précédent en base 36
-------------------------------------------------------------------------------
local DIG = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n) local s = ""; repeat local r = n % 36; s = string.sub(DIG, r + 1, r + 1) .. s; n = (n - r) / 36 until n == 0; return s end
function K.pack(ids)
  local l = {}; for _, id in ipairs(ids) do l[#l + 1] = id end
  table.sort(l); local out, last = {}, 0
  for _, id in ipairs(l) do if id ~= last then out[#out + 1] = b36(id - last); last = id end end
  return table.concat(out, "."), #out
end
function K.unpack(t)
  local out, last = {}, 0
  for x in string.gmatch(t or "", "[^%.]+") do local n = tonumber(x, 36); if not n or n < 1 or #out > 800 then break end; last = last + n; out[#out + 1] = last end
  return out
end
local full = {}
local function all(line) if not full[line] then full[line] = K.unpack(CompagnonForeverRecettes and CompagnonForeverRecettes[line]) end return full[line] end
-- liste impossible : presque toutes les recettes du métier. C'est une lecture qui n'a pas su écarter les recettes non apprises (0.33 à 0.35.0)
local function bogus(line, n) local m = #all(line); return m > 30 and n >= m * 0.97 end

-------------------------------------------------------------------------------
-- Mes métiers
-------------------------------------------------------------------------------
-- CF.char.prof[métier] = { r = niveau, m = max, v = version (date), n = nombre de recettes, ids = texte }
function K.mine() local c = CF.char; if not c then return {} end; c.prof = c.prof or {}; return c.prof end
local pubWait
-- p.v change avec le niveau, p.iv seulement avec les recettes : monter son métier ne fait pas renvoyer toute la liste
local function touched(p, list)
  p.v = math.max(now(), (p.v or 0) + 1); if list then p.iv = p.v end; K.stamp = (K.stamp or 0) + 1
  if not pubWait or (list and pubWait == 60) then
    local w = list and 5 or 60; pubWait = w
    C_Timer.After(w, function() if pubWait == w then pubWait = nil; K.announce() end end)
  end
  K.redraw()
end
local function lineByName(name)
  local n = CF.norm(name or "")
  for id, x in pairs(K.LINES) do if CF.norm(x[1]) == n then return id end end
end
-- niveaux : lus sans ouvrir de fenêtre
function K.scanLevels()
  local seen, any = {}, false
  local function put(line, r, m)
    if not K.LINES[line] or type(r) ~= "number" then return end
    any = true; seen[line] = true
    local p = K.mine()[line]; if not p then p = { n = 0, ids = "" }; K.mine()[line] = p end
    if p.r ~= r or p.m ~= m then p.r, p.m = r, m or 0; touched(p) end
  end
  if GetProfessions and GetProfessionInfo then
    for _, i in pairs({ GetProfessions() }) do
      local name, _, r, m, _, _, line = GetProfessionInfo(i)
      put(K.LINES[line or 0] and line or lineByName(name), r, m)
    end
  elseif GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() do local name, head, _, r, _, _, m = GetSkillLineInfo(i); if not head then local l = lineByName(name); if l then put(l, r, m) end end end
  end
  -- métier principal abandonné
  if any then for line in pairs(K.mine()) do if K.LINES[line] and K.LINES[line][4] and not seen[line] then K.mine()[line] = nil; K.stamp = (K.stamp or 0) + 1; K.redraw() end end end
end
-- recettes de la fenêtre de métier ouverte ; rien n'est gardé tant que le jeu n'a pas fini de la remplir
local function readOpen()
  local T, ids = C_TradeSkillUI, {}
  if T and T.GetAllRecipeIDs and T.GetRecipeInfo then
    -- pas le métier de quelqu'un d'autre (lien dans la discussion, liste de guilde, artisan du décor)
    if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild()) or (T.IsNPCCrafting and T.IsNPCCrafting()) then return end
    local b = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo() or {}
    local line = K.LINES[b.professionID or 0] and b.professionID or K.LINES[b.parentProfessionID or 0] and b.parentProfessionID or lineByName(b.professionName) or lineByName(b.parentProfessionName)
    for _, id in ipairs(T.GetAllRecipeIDs() or {}) do local r = T.GetRecipeInfo(id); if r and r.learned == true then ids[#ids + 1] = id end end
    return line, ids, b.skillLevel, b.maxSkillLevel
  end
  local function fromLinks(n, link)
    for i = 1, n do local l = link(i); local id = l and tonumber(string.match(l, "enchant:(%d+)") or string.match(l, "spell:(%d+)")); if id then ids[#ids + 1] = id end end
  end
  if GetNumCrafts and GetNumCrafts() > 0 and GetCraftDisplaySkillLine then
    local name, r, m = GetCraftDisplaySkillLine(); fromLinks(GetNumCrafts(), GetCraftRecipeLink or GetCraftItemLink); return lineByName(name), ids, r, m
  elseif GetNumTradeSkills and GetTradeSkillLine and GetTradeSkillRecipeLink then
    if IsTradeSkillLinked and IsTradeSkillLinked() then return end
    local name, r, m = GetTradeSkillLine(); fromLinks(GetNumTradeSkills(), GetTradeSkillRecipeLink); return lineByName(name), ids, r, m
  end
end
local function knows(id)
  local ok, v = pcall(function() return (IsPlayerSpell and IsPlayerSpell(id)) or (C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id)) or false end)
  return ok and v == true
end
-- recettes connues d'après le jeu, sans ouvrir de fenêtre ; nil si la réponse n'est pas croyable
local function known(line)
  local l = {}; for _, id in ipairs(all(line)) do if knows(id) then l[#l + 1] = id end end
  if #l > 0 and not bogus(line, #l) then return l end
end
local seen1 = {}   -- liste plus courte vue une première fois, par métier
-- range une liste ; sure : le jeu a répondu recette par recette, elle remplace l'ancienne même si elle est plus courte
local function store(line, ids, sure, r, m)
  if #ids == 0 or bogus(line, #ids) then return end
  local p = K.mine()[line]; if not p then p = { n = 0, ids = "", r = 0, m = 0 }; K.mine()[line] = p end
  local t, n = K.pack(ids)
  -- sans cette réponse, une liste plus courte peut venir d'une fenêtre qui se remplit encore : il faut la lire deux fois
  if not sure and n < (p.n or 0) and not (r and p.r and r > 0 and r < p.r) and seen1[line] ~= t then seen1[line] = t; return end
  local first = (p.n or 0) == 0
  if t ~= p.ids or (r and r > 0 and r ~= p.r) then
    local new = t ~= p.ids; p.ids, p.n = t, n; if r and r > 0 then p.r, p.m = r, m or p.m end
    touched(p, new)
    if first and IsInGuild() and not K.quiet then print(GOLD .. Tr"Compagnon Forever|r : " .. n .. Tr" recettes (" .. K.LINES[line][1] .. Tr") partagées avec la guilde.") end
  end
end
-- sans fenêtre : à la connexion, et quand une recette est apprise
function K.scanKnown()
  for line, p in pairs(K.mine()) do
    if K.LINES[line] and K.LINES[line][3] then
      local l = known(line); K.sure = K.sure or {}; K.sure[line] = l ~= nil
      if l then
        -- recettes lues dans la fenêtre et absentes de la liste de l'addon : gardées si le jeu les confirme
        local have = {}; for _, id in ipairs(l) do have[id] = true end
        for _, id in ipairs(K.unpack(p.ids)) do if not have[id] and knows(id) then l[#l + 1] = id end end
        store(line, l, true)
      end
    end
  end
end
-- avec la fenêtre ouverte
function K.scanRecipes()
  local line, ids, r, m = readOpen()
  K.last = { line = line, n = ids and #ids or 0 }
  if not line or not ids or not K.LINES[line][3] then return end
  local base = known(line)
  if base then
    local have = {}; for _, id in ipairs(base) do have[id] = true end
    for _, id in ipairs(ids) do if not have[id] and knows(id) then base[#base + 1] = id end end
    store(line, base, true, r, m)
  else store(line, ids, false, r, m) end
end
-- listes fausses gardées par les versions 0.33 à 0.35.0 : effacées, les miennes et celles des autres
function K.repair()
  local function fix(b, own) for line, p in pairs(b) do if K.LINES[line] and (p.ids or "") ~= "" and bogus(line, #K.unpack(p.ids)) then p.ids, p.n = "", 0; if own then touched(p, true) end end end end
  fix(K.mine(), true); for name, b in pairs(G.data().craft or {}) do if name ~= CF.me() then fix(b) end end
  K.stamp = (K.stamp or 0) + 1
end
-- métiers dont je n'ai pas encore partagé les recettes
function K.toOpen() local out = {}; for _, l in ipairs(K.ORDER) do local p = K.mine()[l]; if p and K.LINES[l][3] and K.LINES[l][4] and (p.n or 0) == 0 then out[#out + 1] = K.LINES[l][1] end end return out end

-------------------------------------------------------------------------------
-- Carnet de la guilde
-------------------------------------------------------------------------------
-- G.data().craft[nom][métier] = { r, m, v, n, ids = texte, iv = version des recettes }
local function book() local g = G.data(); g.craft = g.craft or {}; return g.craft end
local function online(name) if name == me() then return true end; local x = G.members[name]; return x and x.online or false end
K.online = online
local function inGuild(name) return name == me() or not G.rosterLoaded or G.rankOf(name) ~= nil end
-- moi compris, sans les anciens membres
local function everyone()
  local out = {}
  for name, b in pairs(book()) do if name ~= me() and inGuild(name) then out[name] = b end end
  if IsInGuild() or next(K.mine()) then out[me()] = K.mine() end
  return out
end
local function entry(b) local l = {}; for _, id in ipairs(K.ORDER) do local p = b[id]; if p and p.v then l[#l + 1] = table.concat({ id, p.r or 0, p.m or 0, p.v, p.n or 0, p.iv or 0 }, ":") end end return table.concat(l, ";") end
function K.announce()
  if not IsInGuild() then return end
  book()[me()] = K.mine()   -- gardé aussi pour mes autres personnages
  local t = entry(K.mine()); if t ~= "" then K.saidAt = GetTime(); send("O|1|" .. t) end
end
-- un seul membre répond pour les absents : le premier par ordre alphabétique parmi les connectés à jour
local function relay(but, minver)
  local best = me()
  for who, e in pairs(CF.roster()) do
    local n = short(who)
    if n ~= but and n < best and online(n) and CF.hasHeard(n) and e.prep and e.prep.ver and not CF.newer(minver or MINVER, e.prep.ver) then best = n end
  end
  return best == me()
end
K.relay = relay
local function digest() local n, s = 0, 0; for _, b in pairs(everyone()) do for l, p in pairs(b) do if K.LINES[l] and p.v then n = n + 1; s = (s + p.v + (p.iv or 0)) % 1000003 end end end return n .. "|" .. s end
local askedAt = -999
function K.sync() if IsInGuild() and GetTime() - askedAt > 300 then askedAt = GetTime(); send("Y|1|" .. digest()) end end

local moving, sentAt, pend = {}, {}, {}
local function want(name, line, v, try)
  local k = name .. line .. ":" .. v
  if not try then if pend[k] then return end; pend[k] = { got = 0 } end
  C_Timer.After((try and 45 or 2) + math.random() * 12, function()
    local p = book()[name] and book()[name][line]
    if not p or (p.iv or 0) >= v then pend[k] = nil return end
    if (try or 0) >= 5 then pend[k] = nil return end   -- on réessaiera à la prochaine annonce
    if GetTime() - (moving[name .. line] or -99) >= 40 then moving[name .. line] = GetTime(); send(table.concat({ "U", "1", name, line, v }, "|")) end   -- sinon déjà demandée par un autre
    want(name, line, v, (try or 0) + 1)
  end)
end
local function learn(name, t, whole)
  local b = book()[name] or {}; book()[name] = b; local seen = {}
  for x1, x2, x3, x4, x5, x6 in string.gmatch(t, "(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)") do
    local l, r, m, v, n, iv = tonumber(x1), tonumber(x2), tonumber(x3), tonumber(x4), tonumber(x5), tonumber(x6)
    if K.LINES[l] and v <= now() + 86400 and iv <= v and r <= 1000 and n <= 800 then
      seen[l] = true
      local p = b[l]; if not p then p = {}; b[l] = p end
      if v >= (p.v or 0) then p.r, p.m, p.v, p.n = r, m, v, n; if n > 0 and (p.iv or 0) < iv then want(name, l, iv) end end
    end
  end
  if whole then for l in pairs(b) do if not seen[l] then b[l] = nil end end end
  K.stamp = (K.stamp or 0) + 1; K.redraw()
end
local function sendRecipes(name, line, p)
  local k = name .. line; if GetTime() - (sentAt[k] or -99) < 30 or not p or (p.n or 0) == 0 or (p.ids or "") == "" then return end
  sentAt[k] = GetTime(); moving[k] = GetTime()
  local parts, cur = {}, ""
  for x in string.gmatch(p.ids, "[^%.]+") do if #cur + #x > 175 then parts[#parts + 1] = cur; cur = "" end; cur = cur .. (cur ~= "" and "." or "") .. x end
  parts[#parts + 1] = cur
  for i, t in ipairs(parts) do send(table.concat({ "T", "1", name, line, p.iv or 0, p.r or 0, p.m or 0, i, #parts, t }, "|")) end
end
function K.onMsg(tag, f, chan, sender)
  if chan ~= "GUILD" then return end
  sender = short(sender)
  if tag == "O" then
    if (f[3] or "") ~= "" then learn(sender, f[3], true)
    else for part in string.gmatch(f[4] or "", "[^/]+") do local n, t = string.match(part, "^([^=]+)=(.+)$"); n = n and short(n); if n and n ~= me() and not online(n) and inGuild(n) then learn(n, t) end end end
  elseif tag == "U" then
    local name, line, v = short(f[3] or ""), tonumber(f[4]), tonumber(f[5]) or 0
    if not line then return end
    moving[name .. line] = GetTime()
    if name == me() then sendRecipes(name, line, K.mine()[line])
    elseif not online(name) and relay(sender) then local p = book()[name] and book()[name][line]; if p and (p.iv or 0) >= v then sendRecipes(name, line, p) end end
  elseif tag == "T" then
    local name, line, v, r, m, i, n, t = short(f[3] or ""), tonumber(f[4]), tonumber(f[5]), tonumber(f[6]), tonumber(f[7]), tonumber(f[8]), tonumber(f[9]), f[10]
    if not (line and K.LINES[line] and v and i and n and t) or n > 20 or i > n or name == me() or v > now() + 86400 then return end
    if name ~= sender and online(name) then return end   -- un joueur connecté parle pour lui-même
    moving[name .. line] = GetTime()
    local b = book()[name] or {}; book()[name] = b; local p = b[line] or {}; b[line] = p
    if (p.iv or 0) >= v then return end
    local k = name .. line .. ":" .. v; local q = pend[k] or { got = 0 }; pend[k] = q
    if not q[i] then q[i] = t; q.got = q.got + 1 end
    if q.got >= n then
      local got = {}; for j = 1, n do got[j] = q[j] end; pend[k] = nil
      p.ids = table.concat(got, "."); p.iv = v; p.n = #K.unpack(p.ids)
      if bogus(line, p.n) then p.ids, p.n = "", 0 end   -- envoyée par une ancienne version : toutes les recettes du métier
      if not p.v then p.v, p.r, p.m = v, r, m end
      K.stamp = (K.stamp or 0) + 1; K.redraw()
    end
  elseif tag == "Y" then
    if digest() == (f[3] or "") .. "|" .. (f[4] or "") then return end
    if GetTime() - (K.saidAt or -999) > 300 then K.saidAt = GetTime(); C_Timer.After(1 + math.random() * 20, K.announce) end   -- il lui manque peut-être les miens
    if not relay(sender) then return end
    if GetTime() - (sentAt.Y or -99) < 45 then return end; sentAt.Y = GetTime()
    local cur = ""
    for name, b in pairs(everyone()) do if not online(name) then
      local t = entry(b); if t ~= "" and #t < 200 then
        t = name .. "=" .. t
        if #cur + #t > 225 then send("O|1||" .. cur); cur = "" end
        cur = cur .. (cur ~= "" and "/" or "") .. t
      end
    end end
    if cur ~= "" then send("O|1||" .. cur) end
  end
end

-------------------------------------------------------------------------------
-- Questions que pose l'interface
-------------------------------------------------------------------------------
function K.linesOf(name)
  local n, b, out = short(name), nil, {}
  if n == me() then b = (IsInGuild() or next(K.mine())) and K.mine() elseif inGuild(n) then b = book()[n] end
  if b then for _, l in ipairs(K.ORDER) do local p = b[l]; if p and (p.r or 0) > 0 then out[#out + 1] = { line = l, r = p.r, m = p.m or 0, n = p.n or 0, has = (p.ids or "") ~= "" } end end end
  return out
end
function K.crafters(line)
  local out = {}
  for name, b in pairs(everyone()) do local p = b[line]; if p and (p.r or 0) > 0 then out[#out + 1] = { name = name, r = p.r, m = p.m or 0, n = p.n or 0, has = (p.ids or "") ~= "", on = online(name) } end end
  table.sort(out, function(a, b) if a.r ~= b.r then return a.r > b.r end if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out
end
-- index recette -> joueurs, refait seulement quand quelque chose a changé
local ix = {}
local function index()
  if ix.stamp ~= (K.stamp or 0) or ix.key ~= CF.guildKey() then
    ix = { stamp = K.stamp or 0, key = CF.guildKey(), who = {}, line = {} }
    for name, b in pairs(everyone()) do for l, p in pairs(b) do if K.LINES[l] and (p.ids or "") ~= "" then
      ix.line[l] = ix.line[l] or {}
      for _, id in ipairs(K.unpack(p.ids)) do if not ix.who[id] then ix.who[id] = {}; table.insert(ix.line[l], id) end; table.insert(ix.who[id], name) end
    end end end
  end
  return ix
end
-- joueurs qui connaissent la recette, les connectés d'abord
function K.who(id)
  local l = {}; for _, n in ipairs(index().who[id] or {}) do l[#l + 1] = n end
  table.sort(l, function(a, b) local x, y = online(a), online(b); if x ~= y then return x end return a < b end)
  return l
end
function K.recipes(line, name)
  if name then local b = everyone()[name]; return K.unpack(b and b[line] and b[line].ids) end
  return index().line[line] or {}
end
local names = {}
function K.spell(id)
  if names[id] then return names[id][1], names[id][2] end
  local n, ic
  if C_Spell and C_Spell.GetSpellInfo then local s = C_Spell.GetSpellInfo(id); if s then n, ic = s.name, s.iconID end
  elseif GetSpellInfo then local a, _, c = GetSpellInfo(id); n, ic = a, c end
  if n then names[id] = { n, ic } end
  return n or (Tr"Recette " .. id), ic
end
-- enchantements conseillés à ma spé : identifiant -> emplacement
local SLOT_FR = CF.late{}; for _, s in ipairs(D.slots) do SLOT_FR[s[1]] = s[2] end
function K.spellOf(e) return e and e[3] and tonumber(string.match(e[3], "^spell=(%d+)")) end
function K.advised()
  local out, e = {}, D.specs[CF.mainSpec() or ""]; e = e and e.ench or {}
  for slot, x in pairs(e) do for _, y in ipairs(x.two and { x.two, x.one } or { x }) do local id = K.spellOf(y); if id then out[id] = SLOT_FR[slot] or (slot == "ring" and Tr"Doigt") or slot end end end
  return out
end
-- « Klea Furtado, Nëlle Moonveil » : connectés en vert, les autres en gris
function K.namesText(l, max)
  local t = {}; for i, n in ipairs(l) do if i > (max or 6) then t[#t + 1] = MUTED .. Tr"et " .. (#l - i + 1) .. Tr" autres|r"; break end; t[#t + 1] = (online(n) and GREEN or MUTED) .. n .. "|r" end
  return table.concat(t, ", ")
end
-- type d'une recette ; « Autres » si la liste du métier ne la connaît pas
local catOf = {}
function K.cat(line, id)
  local m = catOf[line]
  if not m then
    m = {}; catOf[line] = m; local t = CompagnonForeverRecettesType and CompagnonForeverRecettesType[line]
    if t then for i, x in ipairs(K.unpack(CompagnonForeverRecettes[line])) do m[x] = string.sub(t, i, i) end end
  end
  return m[id] or "z"
end
-- types repliés par le joueur, gardés d'une fois sur l'autre
local function folded(line, cat) return CF.db.craftFold and CF.db.craftFold[line .. cat] or false end
local function fold(line, cat, on) local f = CF.db.craftFold or {}; f[line .. cat] = on or nil; CF.db.craftFold = next(f) and f or nil end
-- texte court pour la liste des membres : icône et niveau des métiers principaux
function K.brief(name)
  local t = {}
  for _, x in ipairs(K.linesOf(name)) do if K.LINES[x.line][4] and #t < 2 then t[#t + 1] = "|T" .. K.LINES[x.line][2] .. ":14|t " .. x.r end end
  return #t > 0 and table.concat(t, "  ") or nil
end

-------------------------------------------------------------------------------
-- Fenêtre : métiers à gauche, joueurs au milieu, recettes à droite
-------------------------------------------------------------------------------
local win
local function link(id)
  local ok, l = pcall(function() return C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink and C_TradeSkillUI.GetRecipeLink(id) end)
  if ok and type(l) == "string" then return l end
  return "|cffffd000|Henchant:" .. id .. "|h[" .. K.spell(id) .. "]|h|r"
end
-- ouvre un chuchotement déjà écrit ; c'est le joueur qui l'envoie
local function ask(name, id)
  local tell = ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell)
  if not tell then return end
  tell(name); local l = link(id)
  C_Timer.After(0.05, function() CF.insertLink(Tr"Tu peux me faire ça ? " .. l) end)
end
local function build()
  local rows, nameCol = CF.guildUI.rows, CF.guildUI.nameCol
  win = U.window("CompagnonForeverMetiers", 800, 590, Tr"Métiers de la guilde"); win:SetFrameStrata("DIALOG"); win:SetPoint("CENTER", 0, 10); win.st = {}
  local a = card(win, Tr"Métiers"); a:SetPoint("TOPLEFT", 12, -44); a:SetSize(180, 500); win.a = a
  win.al = rows(a, 12, 37, 164, function(r)
    r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(24, 24); r.ic:SetPoint("LEFT", 9, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.n = text(r, 12, C.ink); r.n:SetPoint("LEFT", 40, 0); r.n:SetWidth(98); r.c = text(r, 11, C.muted); r.c:SetPoint("RIGHT", -7, 0); r.c:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self) win.st.line = self.x.line; win.st.name = nil; win.bl.off, win.cl.off = 0, 0; K.fill() end)
  end); win.al.f:SetPoint("TOPLEFT", 8, -28)
  local b = card(win, Tr"Joueurs"); b:SetPoint("TOPLEFT", 200, -44); b:SetSize(232, 500); win.b = b
  win.bl = rows(b, 14, 32, 216, function(r)
    r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r.n = text(r, 12, C.ink); r.n:SetPoint("TOPLEFT", 10, -4); r.n:SetWidth(148); r.s = text(r, 10, C.muted); r.s:SetPoint("TOPLEFT", 10, -19); r.s:SetWidth(148)
    r.v = text(r, 12, C.gold); r.v:SetPoint("RIGHT", -7, 0); r.v:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self) local st = win.st; if self.x.name then st.name = self.x.name else st.name = nil end; win.cl.off = 0; K.fill() end)
  end); win.bl.f:SetPoint("TOPLEFT", 8, -28)
  local c = card(win, Tr"Recettes"); c:SetPoint("TOPLEFT", 440, -44); c:SetSize(348, 500); win.c = c
  local sb = CreateFrame("Frame", nil, c); sb:SetPoint("TOPLEFT", 8, -28); sb:SetSize(226, 22); U.panel(sb, "input")
  local eb = CreateFrame("EditBox", nil, sb); eb:SetPoint("TOPLEFT", 6, 0); eb:SetPoint("BOTTOMRIGHT", -4, 0); eb:SetAutoFocus(false); U.setFont(eb, "body", 11); eb:SetTextColor(0.95, 0.9, 0.8)
  eb.ph = text(sb, 11, C.muted); eb.ph:SetPoint("LEFT", 7, 0); eb.ph:SetText(Tr"Rechercher : flacon, bottes, arme"); eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end); eb:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
  eb:SetScript("OnTextChanged", function(s) if (s:GetText() or "") == "" then s.ph:Show() else s.ph:Hide() end; win.cl.off = 0; K.fill() end); win.search = eb
  -- replier ou déplier d'un coup
  win.all = skinButton(c, 100, 22, "", function()
    local st = win.st; local open; for _, g in ipairs(win.groups or {}) do if not folded(st.line, g) then open = true end end
    for _, g in ipairs(win.groups or {}) do fold(st.line, g, open) end; win.cl.off = 0; K.fill()
  end, 11); win.all:SetPoint("TOPLEFT", 240, -28)
  win.cl = rows(c, 13, 32, 332, function(r)
    -- ligne de titre d'un type : + ou -, nom, nombre
    r.hb = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.hb:SetPoint("TOPLEFT", 0, -3); r.hb:SetPoint("BOTTOMRIGHT", 0, 2); solid(r.hb, C.tileH)
    r.pm = text(r, 16, C.gold); r.pm:SetPoint("LEFT", 10, 0); r.pm:SetWidth(14); r.pm:SetJustifyH("CENTER")
    r.h = text(r, 12, C.gold, TITLE7); r.h:SetPoint("LEFT", 33, 0); r.h:SetWidth(230); r.hn = text(r, 11, C.muted); r.hn:SetPoint("RIGHT", -10, 0); r.hn:SetJustifyH("RIGHT")
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(24, 24); r.ic:SetPoint("LEFT", 3, 0); r.ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.t = text(r, 11, C.ink); r.t:SetPoint("TOPLEFT", 33, -3); r.t:SetWidth(294); r.s = text(r, 10, C.muted); r.s:SetPoint("TOPLEFT", 33, -17); r.s:SetWidth(294)
    r.tip = function(self)
      if self.x.head then return end
      local id = self.x.id; GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if not pcall(GameTooltip.SetHyperlink, GameTooltip, "enchant:" .. id) and GameTooltip.SetSpellByID then pcall(GameTooltip.SetSpellByID, GameTooltip, id) end
      GameTooltip:AddLine(" "); GameTooltip:AddLine(Tr"Dans la guilde : " .. K.namesText(K.who(id), 10), 1, 1, 1, true)
      GameTooltip:AddLine(MUTED .. Tr"Clic : préparer un message au premier joueur connecté. Maj+clic : lien dans la discussion.|r", 1, 1, 1, true); GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self)
      if self.x.head then if not self.x.fixed then fold(win.st.line, self.x.head, not folded(win.st.line, self.x.head)); K.fill() end return end
      local id = self.x.id
      if IsShiftKeyDown() then CF.insertLink(link(id)); return end
      local to = win.st.name and win.st.name ~= me() and online(win.st.name) and win.st.name
      if not to then for _, n in ipairs(K.who(id)) do if n ~= me() and online(n) then to = n; break end end end
      if to then ask(to, id) else print(GOLD .. Tr"Compagnon Forever|r : aucun joueur qui connaît " .. K.spell(id) .. Tr" n'est connecté.") end
    end)
  end); win.cl.f:SetPoint("TOPLEFT", 8, -56)
  win.aE = text(a, 11, C.muted); win.bE = text(b, 11, C.muted); win.cE = text(c, 11, C.muted)
  for fs, w in pairs({ [win.aE] = 150, [win.bE] = 190, [win.cE] = 290 }) do fs:SetPoint("TOP", 0, -120); fs:SetWidth(w); fs:SetWordWrap(true); fs:SetJustifyH("CENTER"); fs:SetSpacing(2) end
  win.foot = text(win, 11, C.muted); win.foot:SetPoint("BOTTOMLEFT", 16, 18); win.foot:SetWidth(768)
end
function K.fill()
  if not win then return end
  local st, nameCol = win.st, CF.guildUI.nameCol
  local lines = {}; for _, l in ipairs(K.ORDER) do local n = #K.crafters(l); if n > 0 then lines[#lines + 1] = { line = l, n = n } end end
  if not st.line and lines[1] then st.line = lines[1].line end
  win.al:set(lines, function(r, x)
    r.ic:SetTexture(K.LINES[x.line][2]); r.n:SetText(K.LINES[x.line][1]); r.c:SetText(x.n)
    if x.line == st.line then r.mark:Show() else r.mark:Hide() end
  end)
  win.aE:SetText(#lines == 0 and Tr"Aucun métier connu pour l'instant. Chaque membre doit avoir la version " .. MINVER .. Tr" ou plus." or "")
  local L = K.LINES[st.line or 0]; local list = st.line and K.crafters(st.line) or {}
  if st.name then local ok; for _, x in ipairs(list) do ok = ok or x.name == st.name end; if not ok then st.name = nil end end
  local ps = {}; if L and L[3] and #list > 1 then ps[1] = { all = true } end; for _, x in ipairs(list) do ps[#ps + 1] = x end
  win.b.title:SetText(up(L and L[1] or Tr"Joueurs") .. "  " .. #list)
  win.bl:set(ps, function(r, x)
    if x.all then r.n:SetText(Tr"Toute la guilde"); r.s:SetText(#K.recipes(st.line) .. Tr" recettes différentes"); r.v:SetText("")
    else
      r.n:SetText(nameCol(x.name)); r.v:SetText((x.m > 0 and x.r >= x.m and GREEN or "") .. x.r .. (x.m > 0 and x.r >= x.m and "|r" or "") .. (x.m > 0 and (MUTED .. "/" .. x.m .. "|r") or ""))
      r.s:SetText((x.on and (GREEN .. Tr"en ligne|r") or Tr"hors ligne") .. (L[3] and (x.has and ("  ·  " .. x.n .. Tr" recettes") or Tr"  ·  recettes à venir") or ""))
    end
    if (x.all and not st.name) or (st.name and x.name == st.name) then r.mark:Show() else r.mark:Hide() end
  end)
  -- recettes par type, chaque type pouvant être replié ; en tête, celles conseillées à ma spé
  local adv, q, rs = K.advised(), CF.norm(win.search:GetText() or ""), {}
  if L and L[3] then for _, id in ipairs(K.recipes(st.line, st.name)) do
    local n, ic = K.spell(id)
    if q == "" or string.find(CF.norm(n), q, 1, true) then rs[#rs + 1] = { id = id, n = n, ic = ic, adv = adv[id] } end
  end end
  table.sort(rs, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.id < b.id end)
  local by, groups, show, search = {}, {}, {}, q ~= ""
  for _, x in ipairs(rs) do local k = K.cat(st.line, x.id); by[k] = by[k] or {}; table.insert(by[k], x); if x.adv then by["*"] = by["*"] or {}; table.insert(by["*"], x) end end
  local function add(k, title)
    local l = by[k]; if not l then return end
    groups[#groups + 1] = k; local shut = not search and folded(st.line, k)
    show[#show + 1] = { head = k, n = title, c = #l, shut = shut, fixed = search }
    if not shut then for _, x in ipairs(l) do show[#show + 1] = x end end
  end
  add("*", Tr"Conseillés à votre spé"); for _, c in ipairs(K.CATS) do add(c[1], c[2]) end
  if #groups < 2 then show = rs end   -- un seul type : pas de titre
  win.groups = groups
  local open; for _, g in ipairs(groups) do if not folded(st.line, g) then open = true end end
  win.all:SetLabel(open and Tr"Tout replier" or Tr"Tout déplier"); if #groups > 1 and not search then win.all:Show() else win.all:Hide() end
  win.c.title:SetText(up(st.name and string.format(Tr"Recettes de %s", st.name) or Tr"Recettes connues dans la guilde") .. "  " .. #rs)
  win.cl:set(show, function(r, x)
    local head = x.head ~= nil
    for _, o in ipairs({ r.hb, r.pm, r.h, r.hn }) do if head then o:Show() else o:Hide() end end
    for _, o in ipairs({ r.ic, r.t, r.s }) do if head then o:Hide() else o:Show() end end
    if head then r.pm:SetText(x.fixed and "" or x.shut and "+" or "-"); r.h:SetText(up(x.n)); r.hn:SetText(x.c); return end
    r.ic:SetTexture(x.ic or L[2]); r.t:SetText((x.adv and GOLD or "") .. x.n .. (x.adv and "|r" or ""))
    r.s:SetText((x.adv and (GREEN .. Tr"conseillé à votre spé (" .. string.lower(x.adv) .. ")|r  ·  ") or "") .. K.namesText(K.who(x.id), x.adv and 2 or 3))
  end)
  local solo = st.name and list[1] and (function() for _, x in ipairs(list) do if x.name == st.name then return x end end end)()
  win.cE:SetText(not L and "" or not L[3] and Tr"Métier de récolte : seulement le niveau." or #rs > 0 and "" or q ~= "" and Tr"Aucune recette ne correspond."
    or solo and not solo.has and (st.name == me() and Tr"Ouvrez une fois votre fenêtre " .. L[1] .. Tr" : vos recettes seront partagées." or st.name .. Tr" doit ouvrir une fois sa fenêtre " .. L[1] .. Tr", avec l'addon à jour.")
    or Tr"Personne n'a encore partagé ses recettes. Chacun doit ouvrir une fois la fenêtre de son métier.")
  local todo = K.toOpen()
  win.foot:SetText(#todo > 0 and (WARN .. Tr"À faire une fois : ouvrez votre fenêtre " .. table.concat(todo, Tr" et ") .. Tr" pour partager vos recettes.|r") or Tr"Clic sur une recette : préparer un message à celui qui sait la faire. Maj+clic : lien dans la discussion.")
end
local drawWait
function K.redraw()
  if drawWait then return end; drawWait = true
  C_Timer.After(0.4, function() drawWait = nil; if win and win:IsShown() then K.fill() end; if CF.onRoster then CF.onRoster() end end)
end
function K.open(o)
  if not win then build() end
  o = o or {}; local name = o.player and short(o.player)
  win.st = { name = name, line = o.line }
  if name and not o.line then local l = K.linesOf(name); win.st.line = l[1] and l[1].line; if not l[1] then win.st.name = nil; print(GOLD .. Tr"Compagnon Forever|r : " .. Tr"les métiers de " .. name .. Tr" ne sont pas encore connus : il lui faut l'addon, et s'être connecté une fois avec vous.") end end
  win.al.off, win.bl.off, win.cl.off = 0, 0, 0; win.search:SetText("")
  K.fill(); win:Show(); win:Raise(); K.sync()
end
-- /cf metiers : ce que l'addon lit, à copier si quelque chose manque
function K.diag()
  local L = {}
  for l, p in pairs(K.mine()) do L[#L + 1] = (K.LINES[l] and K.LINES[l][1] or l) .. Tr" : " .. tostring(p.r) .. "/" .. tostring(p.m) .. ", " .. (p.n or 0) .. Tr" recettes" end
  L[#L + 1] = Tr"Fonctions : C_TradeSkillUI " .. tostring(C_TradeSkillUI ~= nil) .. ", GetAllRecipeIDs " .. tostring(C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs ~= nil) .. ", GetProfessions " .. tostring(GetProfessions ~= nil) .. ", GetNumTradeSkills " .. tostring(GetNumTradeSkills ~= nil) .. ", GetNumCrafts " .. tostring(GetNumCrafts ~= nil)
  for line, v in pairs(K.sure or {}) do L[#L + 1] = K.LINES[line][1] .. " : " .. (v and "recettes confirmées une par une par le jeu" or "pas de réponse du jeu, lecture par la fenêtre") .. ", " .. #all(line) .. " au total dans le métier" end
  if K.last then L[#L + 1] = Tr"Dernière fenêtre lue : métier " .. tostring(K.last.line) .. ", " .. K.last.n .. Tr" recettes" .. (K.err and (Tr", erreur : " .. K.err) or "") end
  local n = 0; for _, b in pairs(everyone()) do if next(b) then n = n + 1 end end; L[#L + 1] = Tr"Joueurs connus : " .. n
  return table.concat(L, "\n")
end

local f, wait = CreateFrame("Frame"), nil
for _, e in ipairs({ "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_UPDATE", "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE", "CRAFT_SHOW", "CRAFT_UPDATE" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_LOGIN" then C_Timer.After(10, function() pcall(K.scanLevels); K.quiet = true; local ok, err = pcall(function() K.repair(); K.scanKnown() end); K.quiet = nil; K.err = not ok and tostring(err) or nil; K.announce() end); C_Timer.After(60 + math.random() * 30, K.sync); return end
  if ev == "SKILL_LINES_CHANGED" then C_Timer.After(1, function() pcall(K.scanLevels); pcall(K.scanKnown) end); return end
  if ev == "NEW_RECIPE_LEARNED" or ev == "LEARNED_SPELL_IN_SKILL_LINE" then C_Timer.After(1.5, function() pcall(K.scanKnown) end) end
  -- la fenêtre envoie plusieurs signaux d'affilée : une seule lecture, un peu après le dernier
  wait = (wait or 0) + 1; local w = wait
  C_Timer.After(0.7, function() if w == wait then local ok, err = pcall(K.scanRecipes); K.err = not ok and tostring(err) or nil end end)
end)
