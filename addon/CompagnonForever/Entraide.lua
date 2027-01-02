-- Compagnon Forever : « Aidez-moi ! ». Un membre demande un coup de main (accès, quête hebdo, donjon…), les autres répondent d'un clic.
-- L'addon sait aussi qui, dans la guilde, possède les clés et les accès : une seule clé suffit souvent pour tout le groupe.
--
-- Messages (canal de guilde, champs séparés par |) :
--   F|1|R|n°|catégorie|choix|quand|fin|date|précision                     ma demande
--   F|1|X|n°|date                                                         demande réglée ou retirée (son auteur, ou un officier)
--   F|1|J|n°|h, m ou rien|date                                            ma réponse : h j'y vais, m moi aussi
--   F|1|K|clés|date                                                       les clés que j'ai
--   F|1|Y|nombre|somme                                                    ce que je connais, en résumé : le relais répond si cela diffère
--   F|1|L|auteur|n°|…                                                     demande d'un joueur déconnecté, relayée par un seul membre
--   F|1|M|n°|nom:réponse:date;…                                           réponses de joueurs déconnectés
--   F|1|N|nom=clés=date;…                                                 clés de joueurs déconnectés
local CF = CompagnonForever
local Tr = CF.Tr
local G, U = CF.guild, CF._ui
local C, text, skinButton, card, up, solid = U.C, U.text, U.skinButton, U.card, U.up, U.solid
local GOLD, GREEN, MUTED, WARN, TITLE7 = U.GOLD, U.GREEN, U.MUTED, "|cffff8a57", U.TITLE7
local A = {}
CF.aid = A
local MINVER, MAXREQ, NOTE = "0.35.0", 3, 90

-------------------------------------------------------------------------------
-- Ce qu'on peut demander
-------------------------------------------------------------------------------
A.CATS = CF.late{ { "acces", "Accès et clés" }, { "hebdo", "Quête hebdo de donjon" }, { "donjon", "Donjon" }, { "quete", "Quête de groupe" }, { "niveau", "Monter de niveau" }, { "autre", "Autre chose" } }
-- { code, nom, objet qui prouve l'accès, ce qu'il faut savoir }
A.LIST = CF.late{
  acces = {
    { "ony", "Onyxia : suite de quêtes", 16309, "L'Amulette drakefeu est personnelle : chaque joueur doit faire sa suite de quêtes. Précisez votre étape." },
    { "drak", "Onyxia : tuer Drakkisath", 16309, "Dernière étape, pour les deux factions : le général Drakkisath, au Pic Rochenoire supérieur. Il faut un joueur avec le Sceau d'ascension." },
    { "ubrs", "Pic Rochenoire supérieur : sceau", 12344, "Sceau d'ascension. Les trois gemmes tombent au Pic Rochenoire inférieur : Omokk, Voone et Wyrmthalak. Un seul porteur ouvre pour tout le groupe." },
    { "barrow", "Profondeurs des Saisons : broche", 277136, "Broche des Gardiennes, pour la dernière partie du raid. Une seule broche ouvre pour tout le groupe." },
    { "scholo", "Scholomance : clé", 13704, "Clé squelette. Une seule clé suffit pour le groupe. Un voleur qui crochète bien peut aussi ouvrir." },
    { "dm", "Hache-Tripes : clé", 18249, "Clé en croissant, pour les ailes ouest et nord. Elle se prend sur Pusillin, dans l'aile est." },
    { "brd", "Profondeurs de Rochenoire : clé", 11000, "Clé ombreforge. Facultative : elle ouvre les raccourcis du donjon." },
    { "strat", "Stratholme : clé", 12382, "Clé de la ville. Facultative. Elle se prend sur le magistrat Barthilas." },
    { "dal", "Dalaran : clé", 277507, "Clé des égouts de Dalaran. Une seule clé ouvre pour tout le groupe." },
    { "sm", "Monastère écarlate : clé", 7146, "La Clé écarlate, pour l'armurerie et la cathédrale. Elle est dans le coffre de Doan, au bout de la bibliothèque." },
    { "mara", "Maraudon : sceptre", 17191, "Sceptre de Celebras. Facultatif : il ouvre un raccourci vers le fond du donjon." },
    { "gno", "Gnomeregan : clé", 6893, "Clé d'atelier. Facultative : elle ouvre la porte de derrière. Elle se prend sur Electrocuteur 6000." },
  },
  hebdo = {
    { "w75", "Recherche : actes juridiques de Rochenoire", nil, "Pic Rochenoire inférieur (Wyrmthalak), Pic Rochenoire supérieur (Drakkisath) et Profondeurs de Rochenoire (Thaurissan).", 96075 },
    { "w76", "Recherche : anciennes curiosités elfiques", nil, "Hache-Tripes : est (Alzzin), ouest (Tortheldrin) et nord (Roi Gordok).", 96076 },
    { "w87", "Recherche : archives de la peste", nil, "Scholomance (Gandling) et les deux côtés de Stratholme (Dathrohan et Rivendare).", 96087 },
    { "w88", "Recherche : reliques des Titans", nil, "Temple englouti (Ombre d'Eranikus), Blackmaw Hold (Mornesabot) et The Shaper's Terrace (Nanaya).", 96088 },
  },
  donjon = {
    { "lbrs", "Pic Rochenoire inférieur" }, { "ubrs", "Pic Rochenoire supérieur", 12344 }, { "brd", "Profondeurs de Rochenoire", 11000 }, { "scholo", "Scholomance", 13704 },
    { "stl", "Stratholme, côté écarlate" }, { "stu", "Stratholme, côté mort-vivant", 12382 }, { "dme", "Hache-Tripes Est" }, { "dmw", "Hache-Tripes Ouest", 18249 }, { "dmn", "Hache-Tripes Nord", 18249 },
    { "st", "Temple englouti" }, { "bmh", "Blackmaw Hold" }, { "shaper", "The Shaper's Terrace" }, { "mara", "Maraudon", 17191 }, { "zf", "Zul'Farrak" }, { "uld", "Uldaman" }, { "sm", "Monastère écarlate", 7146 },
    { "gno", "Gnomeregan", 6893 }, { "dal", "Dalaran", 277507 }, { "x", "Un autre donjon" },
  },
}
local KEYS = { ony = 16309, ubrs = 12344, barrow = 277136, scholo = 13704, dm = 18249, brd = 11000, strat = 12382, dal = 277507, sm = 7146, mara = 17191, gno = 6893 }
local KEYOF = {}; for k, id in pairs(KEYS) do KEYOF[id] = k end
local PERSONAL = { ony = true }   -- la clé des autres n'aide pas
A.WHEN = CF.late{ { "n", "Maintenant" }, { "s", "Ce soir" }, { "w", "Cette semaine" } }
local function pair(list, id) for _, x in ipairs(list or {}) do if x[1] == id then return x end end end
local function choice(r) return pair(A.LIST[r.c], r.k) end
function A.what(r) local x = choice(r); if x and x[1] ~= "x" then return x[2] end; return r.n ~= "" and r.n or (pair(A.CATS, r.c) or {})[2] or "?" end

-------------------------------------------------------------------------------
-- Carnet : g.aid[n°] = { o = auteur, c, k, w, e = fin, t, n = précision, x = réglée, a = { [nom] = { s, t } } }, g.aidKeys[nom] = { k, t }
-------------------------------------------------------------------------------
local function now() return CF.now() end
local function short(n) return CF.short(n) end
local function me() return CF.me() end
local function reqs() local g = G.data(); g.aid = g.aid or {}; return g.aid end
local function keys() local g = G.data(); g.aidKeys = g.aidKeys or {}; return g.aidKeys end
local function online(n) if n == me() then return true end; local m = G.members[n]; return m and m.online or false end
local function inGuild(n) return n == me() or not G.rosterLoaded or G.rankOf(n) ~= nil end
local function send(m) if IsInGuild() then CF.send("F|1|" .. m, "GUILD") end end
local function purge() for id, r in pairs(reqs()) do if (r.e or 0) < now() - 86400 or not inGuild(r.o) then reqs()[id] = nil end end end
-- demandes en cours : les miennes, puis les plus récentes
function A.active()
  local l = {}
  for id, r in pairs(reqs()) do if not r.x and (r.e or 0) > now() and inGuild(r.o) then r.id = id; l[#l + 1] = r end end
  table.sort(l, function(a, b) local x, y = a.o == me(), b.o == me(); if x ~= y then return x end if a.t ~= b.t then return a.t > b.t end return a.id < b.id end)
  return l
end
function A.answers(r, s) local l = {}; for n, x in pairs(r.a or {}) do if x.s == s and inGuild(n) then l[#l + 1] = n end end; table.sort(l, function(a, b) local x, y = online(a), online(b); if x ~= y then return x end return a < b end); return l end
-- demandes des autres auxquelles je n'ai pas répondu
function A.badge() local n = 0; if CF.char then for _, r in ipairs(A.active()) do if r.o ~= me() and not (r.a and r.a[me()] and r.a[me()].s ~= "") and (r.seen or 0) < r.t then n = n + 1 end end end return n end

-- clés : qui les a ?
local function count(id)
  local f = (C_Item and C_Item.GetItemCount) or GetItemCount
  local ok, n = pcall(function() return f and f(id, true) end); return ok and tonumber(n) or 0
end
function A.scanKeys()
  local l = {}; for k, id in pairs(KEYS) do if count(id) > 0 or CF.ownState(id) then l[#l + 1] = k end end; table.sort(l)
  local t, old = table.concat(l, "."), keys()[me()]
  if not old or old.k ~= t then
    if t ~= "" or old then keys()[me()] = { k = t, t = math.max(now(), old and old.t + 1 or 0) }; return true end
  end
end
function A.owners(item)
  local k, l = KEYOF[item or 0], {}; if not k then return l end
  for n, x in pairs(keys()) do if inGuild(n) and string.find("." .. x.k .. ".", "." .. k .. ".", 1, true) then l[#l + 1] = n end end
  table.sort(l, function(a, b) local x, y = online(a), online(b); if x ~= y then return x end return a < b end); return l, PERSONAL[k]
end
local function names(l, max)
  local t = {}; for i, n in ipairs(l) do if i > (max or 4) then t[#t + 1] = MUTED .. "+" .. (#l - i + 1) .. "|r"; break end; t[#t + 1] = (online(n) and GREEN or MUTED) .. n .. "|r" end
  return table.concat(t, ", ")
end

-------------------------------------------------------------------------------
-- Envoi et réception
-------------------------------------------------------------------------------
local function clean(t)
  t = string.gsub(strtrim(t or ""), "[|%c]", " ")
  if #t > NOTE then t = string.sub(t, 1, NOTE); while #t > 0 and string.byte(t, #t) >= 128 and string.byte(t, #t) < 192 do t = string.sub(t, 1, #t - 1) end; if #t > 0 and string.byte(t, #t) >= 192 then t = string.sub(t, 1, #t - 1) end end
  return t
end
local function body(id, r) return table.concat({ id, r.c, r.k, r.w, r.e, r.t, r.n }, "|") end
local function post(id, r) send(r.x and ("X|" .. id .. "|" .. r.t) or ("R|" .. body(id, r))) end
local function redraw() if CF.onAid then CF.onAid() end end
local function expiry(w)
  local t = now(); if w == "n" then return t + 3 * 3600 elseif w == "w" then return t + 7 * 86400 end
  local d = date("*t", t); if d.hour >= 5 then t = t + 86400; d = date("*t", t) end   -- ce soir : jusqu'à 5 h du matin
  return time({ year = d.year, month = d.month, day = d.day, hour = 5, min = 0, sec = 0 })
end
function A.ask(cat, k, w, note)
  if not IsInGuild() then return false, Tr"Vous n'êtes pas dans une guilde." end
  local n, mine = clean(note), 0
  for _, r in ipairs(A.active()) do if r.o == me() then mine = mine + 1; if r.c == cat and r.k == (k or "") and (k and k ~= "" and k ~= "x") then return false, Tr"Vous avez déjà fait cette demande." end end end
  if mine >= MAXREQ then return false, string.format(Tr"%d demandes au maximum : retirez-en une d'abord.", MAXREQ) end
  if A.LIST[cat] and not pair(A.LIST[cat], k) then return false, Tr"Choisissez dans la liste." end
  if (not A.LIST[cat] or k == "x") and n == "" then return false, Tr"Décrivez votre demande en quelques mots." end
  local id; repeat id = string.format("%x%03x", now() % 0xfffffff, math.random(0, 4095)) until not reqs()[id]
  local r = { o = me(), c = cat, k = k or "", w = w, e = expiry(w), t = now(), n = n, a = {} }
  reqs()[id] = r; post(id, r); redraw(); return true, id
end
function A.close(id)
  local r = reqs()[id]; if not r or (r.o ~= me() and not G.canLead()) then return end
  r.x = true; r.t = math.max(now(), r.t + 1); post(id, r); redraw()
end
-- s : "h" j'y vais, "m" moi aussi ; un second clic retire la réponse
function A.reply(id, s)
  local r = reqs()[id]; if not r or r.x or r.o == me() then return end
  r.a = r.a or {}; local x = r.a[me()]; if x and x.s == s then s = "" end
  r.a[me()] = { s = s, t = math.max(now(), x and x.t + 1 or 0) }
  send("J|" .. id .. "|" .. s .. "|" .. r.a[me()].t); redraw()
end
local function sayKeys() local k = keys()[me()]; if k then send("K|" .. k.k .. "|" .. k.t) end end
local saidAt = -999
-- à la connexion et sur demande : ce qui vient de moi
function A.announce()
  if not IsInGuild() then return end
  saidAt = GetTime(); purge(); A.scanKeys(); sayKeys()
  for id, r in pairs(reqs()) do
    if r.o == me() and r.e > now() then post(id, r) end
    local x = r.a and r.a[me()]; if x and not r.x and r.e > now() then send("J|" .. id .. "|" .. x.s .. "|" .. x.t) end
  end
end
local function digest()
  local n, s = 0, 0
  for _, r in pairs(reqs()) do if r.e > now() and inGuild(r.o) then n = n + 1; s = (s + r.t) % 1000003; for who, x in pairs(r.a or {}) do if inGuild(who) then s = (s + x.t) % 1000003 end end end end
  for who, k in pairs(keys()) do if inGuild(who) then n = n + 1; s = (s + k.t) % 1000003 end end
  return n .. "|" .. s
end
function A.sync() if IsInGuild() then send("Y|" .. digest()) end end

local WHO = function(n) return GOLD .. Tr"Compagnon Forever|r : " .. n end
local early, again = {}, {}   -- réponses arrivées avant la demande ; retraits déjà rappelés
local function put(id, owner, f, i, relayed)
  local c, k, w, e, t, n = f[i], f[i + 1] or "", f[i + 2], tonumber(f[i + 3]), tonumber(f[i + 4]), clean(f[i + 5])
  if not pair(A.CATS, c) or not pair(A.WHEN, w) or not e or not t or t > now() + 3600 or e > now() + 9 * 86400 or e < now() or not string.match(id or "", "^%x+$") then return end
  local r = reqs()[id]
  if r and (r.o ~= owner or r.t >= t) then
    -- son auteur, absent au moment du retrait, la croit encore ouverte : un officier le lui redit
    if r.x and r.o == owner and not relayed and r.t > t and G.canLead() and GetTime() - (again[id] or -99) > 60 then again[id] = GetTime(); C_Timer.After(1 + math.random() * 4, function() post(id, r) end) end
    return
  end
  local mine = 0; for _, x in pairs(reqs()) do if x.o == owner and not x.x and x.e > now() then mine = mine + 1 end end
  if not r and mine >= MAXREQ + 2 then return end
  reqs()[id] = { o = owner, c = c, k = k, w = w, e = e, t = t, n = n, a = r and r.a or early[id] or {} }; early[id] = nil
  if not r and not relayed and now() - t < 600 and owner ~= me() then
    local x = reqs()[id]; print(WHO(string.format(Tr"%s demande de l'aide : %s (%s). Tapez /cf, onglet Aidez-moi !", owner, A.what(x), string.lower(pair(A.WHEN, w)[2]))))
  end
  return true
end
local function answer(id, who, s, t)
  local r = reqs()[id]; t = tonumber(t); if not t or t > now() + 3600 or (s ~= "h" and s ~= "m" and s ~= "") or (r and who == r.o) then return end
  if not r then early[id] = early[id] or {}; early[id][who] = { s = s, t = t }; return end
  r.a = r.a or {}; local x = r.a[who]; if x and x.t >= t then return end
  r.a[who] = { s = s, t = t }
  if r.o == me() and not r.x and s ~= "" and not (x and x.s == s) and now() - t < 600 then print(WHO(string.format(s == "h" and Tr"%s vient vous aider : %s." or Tr"%s en a besoin aussi : %s.", who, A.what(r)))) end
  return true
end
local function shut(id, t) local r = reqs()[id]; t = tonumber(t); if r and t and t > r.t and t < now() + 3600 then r.x, r.t = true, t; return true end end
local function hold(who, k, t) t = tonumber(t); local x = keys()[who]; if t and t < now() + 3600 and #(k or "") < 80 and not (x and x.t >= t) then keys()[who] = { k = k or "", t = t }; return true end end
local relayAt = -99
local function relay(sender)
  if not (CF.craft and CF.craft.relay(sender, MINVER)) or GetTime() - relayAt < 45 then return end
  relayAt = GetTime()
  for id, r in pairs(reqs()) do if r.e > now() and inGuild(r.o) then
    if not online(r.o) then send("L|" .. r.o .. "|" .. (r.x and "1" or "0") .. "|" .. body(id, r)) end
    local cur = ""; for who, x in pairs(r.a or {}) do if not online(who) and inGuild(who) then cur = cur .. (cur ~= "" and ";" or "") .. who .. ":" .. x.s .. ":" .. x.t; if #cur > 170 then send("M|" .. id .. "|" .. cur); cur = "" end end end
    if cur ~= "" then send("M|" .. id .. "|" .. cur) end
  end end
  local cur = ""; for who, k in pairs(keys()) do if not online(who) and inGuild(who) then cur = cur .. (cur ~= "" and ";" or "") .. who .. "=" .. k.k .. "=" .. k.t; if #cur > 120 then send("N|" .. cur); cur = "" end end end
  if cur ~= "" then send("N|" .. cur) end
end
function A.onMsg(f, chan, sender)
  if chan ~= "GUILD" then return end
  sender = short(sender); if sender == me() then return end
  local op, ok = f[3]
  if op == "R" then ok = put(f[4], sender, f, 5)
  elseif op == "X" then local r = reqs()[f[4] or ""]; if r and (r.o == sender or G.canLead(sender)) then ok = shut(f[4], f[5]) end
  elseif op == "J" then ok = answer(f[4] or "", sender, f[5] or "", f[6])
  elseif op == "K" then ok = hold(sender, f[4], f[5])
  elseif op == "L" then
    local o = short(f[4] or ""); if o ~= "" and o ~= me() and not online(o) and inGuild(o) then ok = put(f[6], o, f, 7, true); if f[5] == "1" and reqs()[f[6] or ""] and reqs()[f[6]].o == o then reqs()[f[6]].x = true; ok = true end end
  elseif op == "M" then for who, s, t in string.gmatch(f[5] or "", "([^:;]+):(%a?):(%d+)") do local n = short(who); if n ~= me() and not online(n) and inGuild(n) then ok = answer(f[4] or "", n, s, t) or ok end end
  elseif op == "N" then for who, k, t in string.gmatch(f[4] or "", "([^=;]+)=([%w%.]*)=(%d+)") do local n = short(who); if n ~= me() and not online(n) and inGuild(n) then ok = hold(n, k, t) or ok end end
  elseif op == "Y" then
    if digest() ~= (f[4] or "") .. "|" .. (f[5] or "") then
      if GetTime() - saidAt > 120 then saidAt = GetTime(); C_Timer.After(1 + math.random() * 15, A.announce) end
      relay(sender)
    end
  end
  if ok then redraw() end
end

-------------------------------------------------------------------------------
-- Actions sur un joueur
-------------------------------------------------------------------------------
local function tell(name) local f = ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell); if f then f(name) end end
local function invite(name) local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit; if f then pcall(f, name) end end
function A.invite(r) local n = 0; for _, s in ipairs({ "h", "m" }) do for _, who in ipairs(A.answers(r, s)) do if online(who) and not CF.inGroup(who) then invite(who); n = n + 1 end end end return n end
function A.sayGuild(r)
  local t = "[Compagnon Forever] " .. string.format(Tr"Je cherche de l'aide : %s (%s).", A.what(r), string.lower(pair(A.WHEN, r.w)[2])) .. (r.n ~= "" and r.n ~= A.what(r) and (" " .. r.n) or "")
  CF.chat(string.sub(t, 1, 250), "GUILD")
end
-- quête hebdo que j'ai dans mon journal
local function onQuest(q) local ok, v = pcall(function() return C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q) end); return ok and v or false end

-------------------------------------------------------------------------------
-- Page « Aidez-moi ! »
-------------------------------------------------------------------------------
local P
local function left(r)
  local d = r.e - now(); if r.w == "n" then return Tr"maintenant" elseif r.w == "s" then return Tr"ce soir" end
  return d < 86400 and Tr"jusqu'à demain" or string.format(Tr"encore %d j", math.floor(d / 86400))
end
local function askNow()
  local st = P.st; local ok, err = A.ask(st.c, st.k, st.w, P.note:GetText())
  if ok then P.note:SetText(""); P.note:ClearFocus(); st.k = nil; P.err:SetText(GREEN .. Tr"Demande envoyée à la guilde.|r") else P.err:SetText(WARN .. err .. "|r") end
  A.refresh()
end
function A.build(page)
  local rows, nameCol = CF.guildUI.rows, CF.guildUI.nameCol
  P = page; P.st = { c = "acces", w = "s" }
  local a = card(page, Tr"Demander de l'aide"); a:SetPoint("TOPLEFT", 12, -8); a:SetSize(296, 600)
  P.cats = {}
  for i, x in ipairs(A.CATS) do
    local b = skinButton(a, 134, 26, x[2], function() P.st.c = x[1]; P.st.k = nil; P.list.off = 0; P.err:SetText(""); A.refresh() end, 11); b.id = x[1]
    b:SetPoint("TOPLEFT", 10 + ((i - 1) % 2) * 142, -32 - math.floor((i - 1) / 2) * 30); P.cats[i] = b
  end
  P.list = rows(a, 9, 30, 276, function(r)
    r.mark = r:CreateTexture(nil, "ARTWORK"); solid(r.mark, C.bronzeL); r.mark:SetPoint("TOPLEFT"); r.mark:SetPoint("BOTTOMLEFT"); r.mark:SetWidth(3)
    r.n = text(r, 11, C.ink); r.n:SetPoint("LEFT", 10, 0); r.n:SetWidth(196); r.s = text(r, 10, C.muted); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT")
    r.tip = function(self)
      local x = self.x; GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(x[2]); if x[4] then GameTooltip:AddLine(x[4], 1, 1, 1, true) end
      local l, personal = A.owners(x[3]); if x[3] and not personal then GameTooltip:AddLine(Tr"Dans la guilde, ont la clé : " .. (#l > 0 and names(l, 8) or (MUTED .. Tr"personne pour l'instant|r")), 1, 1, 1, true)
      elseif #l > 0 then GameTooltip:AddLine(Tr"Ont déjà l'accès : " .. names(l, 8), 1, 1, 1, true) end
      GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self) P.st.k = self.x[1]; P.err:SetText(""); A.refresh() end)
  end); P.list.f:SetPoint("TOPLEFT", 10, -130)
  P.free = text(a, 11, C.muted); P.free:SetPoint("TOP", 0, -190); P.free:SetWidth(240); P.free:SetWordWrap(true); P.free:SetJustifyH("CENTER"); P.free:SetSpacing(2)
  P.craft = skinButton(a, 200, 28, Tr"Métiers de la guilde", function() if CF.craft then CF.craft.open() end end, 11); P.craft:SetPoint("TOP", 0, -270)
  P.when = {}
  local wl = text(a, 11, C.gold); wl:SetPoint("TOPLEFT", 12, -430); wl:SetText(Tr"Quand ?")
  for i, x in ipairs(A.WHEN) do local b = skinButton(a, 89, 26, x[2], function() P.st.w = x[1]; A.refresh() end, 11); b.id = x[1]; b:SetPoint("TOPLEFT", 10 + (i - 1) * 93.5, -446); P.when[i] = b end
  local box = CreateFrame("Frame", nil, a); box:SetPoint("TOPLEFT", 10, -482); box:SetSize(276, 26); U.panel(box, "input")
  local eb = CreateFrame("EditBox", nil, box); eb:SetPoint("TOPLEFT", 7, -1); eb:SetPoint("BOTTOMRIGHT", -6, 1); eb:SetAutoFocus(false); if eb.SetMaxLetters then eb:SetMaxLetters(80) end; U.setFont(eb, "body", 11); eb:SetTextColor(0.95, 0.9, 0.8)
  eb.ph = text(box, 11, C.muted); eb.ph:SetPoint("LEFT", 8, 0); eb.ph:SetText(Tr"Précision : étape, heure, rôle qui manque")
  eb:SetScript("OnTextChanged", function(s) if (s:GetText() or "") == "" then s.ph:Show() else s.ph:Hide() end end)
  eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end); eb:SetScript("OnEnterPressed", askNow); P.note = eb
  P.go = skinButton(a, 276, 32, Tr"Demander à la guilde", askNow, 13, TITLE7); P.go:SetPoint("TOPLEFT", 10, -518); P.go:Style("plate")
  P.err = text(a, 11, C.muted); P.err:SetPoint("TOPLEFT", 12, -558); P.err:SetWidth(272); P.err:SetWordWrap(true)
  -- demandes en cours
  local b = card(page, Tr"Demandes en cours"); b:SetPoint("TOPLEFT", 316, -8); b:SetSize(528, 600); P.right = b
  P.reqs = rows(b, 5, 106, 508, function(r)
    r.who = text(r, 12, C.ink); r.who:SetPoint("TOPLEFT", 12, -8); r.who:SetWidth(370); r.what = text(r, 14, C.gold, TITLE7); r.what:SetPoint("TOPLEFT", 12, -27); r.what:SetWidth(370)
    r.note = text(r, 11, C.ink); r.note:SetPoint("TOPLEFT", 12, -47); r.note:SetWidth(370); r.key = text(r, 10, C.muted); r.key:SetPoint("TOPLEFT", 12, -65); r.key:SetWidth(370)
    r.ans = text(r, 11, C.muted); r.ans:SetPoint("TOPLEFT", 12, -83); r.ans:SetWidth(370)
    r.b = {}; for i = 1, 3 do local x = skinButton(r, 112, 26, "", function(self) if self.run then self.run() end end, 11); x:SetPoint("TOPRIGHT", -8, -10 - (i - 1) * 30); r.b[i] = x end
    r.tip = function(self)
      local x = self.x; local y = choice(x); GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(A.what(x)); if y and y[4] then GameTooltip:AddLine(y[4], 1, 1, 1, true) end
      if x.n ~= "" then GameTooltip:AddLine("« " .. x.n .. " »", 1, 1, 1, true) end
      if x.o ~= me() then GameTooltip:AddLine(MUTED .. string.format(Tr"Clic : écrire à %s.|r", x.o), 1, 1, 1, true) end; GameTooltip:Show()
    end
    r:SetScript("OnClick", function(self) if self.x.o ~= me() then tell(self.x.o) end end)
  end); P.reqs.f:SetPoint("TOPLEFT", 10, -32)
  P.none = text(b, 12, C.muted); P.none:SetPoint("TOP", 0, -220); P.none:SetWidth(360); P.none:SetWordWrap(true); P.none:SetJustifyH("CENTER"); P.none:SetSpacing(3)
  P.none:SetText(Tr"Personne n'a besoin d'aide pour l'instant.\n\nUne clé qui manque, un donjon à finir ? Demandez à gauche : toute la guilde le verra, même ceux qui se connectent plus tard.")
end
function A.refresh()
  if not P or not P.cats then return end
  local st, nameCol = P.st, CF.guildUI.nameCol
  A.scanKeys()
  for _, b in ipairs(P.cats) do b:Style(b.id == st.c and "ribbon" or "dark") end
  for _, b in ipairs(P.when) do b:Style(b.id == st.w and "ribbon" or "dark") end
  local L = {}; for _, x in ipairs(A.LIST[st.c] or {}) do if x[5] and onQuest(x[5]) then table.insert(L, 1, x) else L[#L + 1] = x end end
  P.list:set(L, function(r, x)
    r.n:SetText(x[2]); if x[1] == st.k then r.mark:Show() else r.mark:Hide() end
    local l, personal = A.owners(x[3])
    r.n:SetWidth((x[5] or not x[3]) and 262 or 196)
    r.s:SetText(x[5] and onQuest(x[5]) and (GREEN .. Tr"en cours|r") or #l > 0 and (personal and string.format(Tr"%d l'ont", #l) or (GREEN .. string.format(Tr"clé : %d", #l) .. "|r")) or "")
    if x[5] and onQuest(x[5]) then r.n:SetWidth(210) end
  end)
  if #L == 0 then P.list.f:Hide() else P.list.f:Show() end
  P.free:SetText(#L > 0 and "" or st.c == "quete" and Tr"Quête d'élite ou de groupe : écrivez son nom et la zone ci-dessous." or st.c == "niveau" and Tr"Écrivez votre niveau et où vous êtes, ci-dessous." or Tr"Écrivez votre demande ci-dessous.\n\nPour un objet à fabriquer ou un enchantement, regardez d'abord qui sait le faire :")
  if #L == 0 and st.c == "autre" and CF.craft then P.craft:Show() else P.craft:Hide() end
  local R = A.active()
  for _, r in ipairs(R) do if r.o ~= me() then r.seen = r.t end end   -- vues : la pastille s'éteint
  P.right.title:SetText(up(Tr"Demandes en cours") .. "  " .. #R)
  if #R == 0 then P.none:Show() else P.none:Hide() end
  P.reqs:set(R, function(r, x)
    local own, y = x.o == me(), choice(x)
    r.who:SetText(nameCol(x.o) .. (own and (MUTED .. Tr"  (vous)|r") or online(x.o) and (GREEN .. "  ·  " .. Tr"en ligne|r") or (MUTED .. "  ·  " .. Tr"hors ligne" .. "|r")) .. MUTED .. "  ·  " .. left(x) .. "|r")
    r.what:SetText(A.what(x)); r.note:SetText(x.n ~= A.what(x) and x.n or "")
    local l, personal = A.owners(y and y[3]); r.key:SetText(#l > 0 and not personal and (Tr"Ont la clé : " .. names(l)) or "")
    local h, m = A.answers(x, "h"), A.answers(x, "m")
    r.ans:SetText((#h > 0 and (Tr"Viennent aider : " .. names(h)) or Tr"Personne pour l'instant") .. (#m > 0 and (MUTED .. "  ·  |r" .. Tr"En ont besoin aussi : " .. names(m)) or ""))
    local mine = x.a and x.a[me()] and x.a[me()].s or ""
    local B = own and {
      { Tr"C'est réglé", "ribbon", function() A.close(x.id) end, Tr"Retire la demande chez tout le monde." },
      (#h + #m > 0) and { Tr"Inviter", "plate", function() local n = A.invite(x); print(WHO(n > 0 and string.format(Tr"%d invitations envoyées.", n) or Tr"aucun volontaire connecté hors de votre groupe.")) end, Tr"Invite dans votre groupe les volontaires connectés." } or false,
      { Tr"Dire en guilde", "dark", function() A.sayGuild(x) end, Tr"Écrit la demande dans la discussion de guilde, pour ceux qui n'ont pas l'addon." } }
      or { { Tr"J'y vais", mine == "h" and "green" or "plate", function() A.reply(x.id, "h") end, Tr"Prévient que vous venez aider. Un second clic annule." },
        { Tr"Moi aussi", mine == "m" and "green" or "dark", function() A.reply(x.id, "m") end, Tr"Vous en avez besoin aussi : autant y aller ensemble. Un second clic annule." },
        G.canLead() and { Tr"Retirer", "dark", function() A.close(x.id) end, Tr"Officiers : retire cette demande pour toute la guilde." } or false }
    for i = 1, 3 do local c, d = r.b[i], B[i]; if d then c:SetLabel(d[1]); c:Style(d[2]); c.run = d[3]; c.tip = d[4]; c:Show() else c:Hide() end end
  end)
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED" }) do pcall(f.RegisterEvent, f, e) end
local wait
f:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_LOGIN" then C_Timer.After(14, A.announce); C_Timer.After(45 + math.random() * 30, A.sync); return end
  if wait then return end; wait = true
  C_Timer.After(5, function() wait = nil; if A.scanKeys() then sayKeys() end end)
end)
