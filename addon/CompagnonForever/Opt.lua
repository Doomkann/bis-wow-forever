-- Compagnon Forever : calcul selon les poids des stats, repris du site (mapStats, itemVec, scoreSel).
-- Le toucher ne compte au plein poids que jusqu'au cap (talents compris), puis au poids « hitover ».
-- La liste « m » part des pièces que porte le joueur et applique, une à une, les améliorations qui rapportent le plus.
local CF = CompagnonForever
local D = CompagnonForeverData
local O = {}
CF.opt = O

local max, min = math.max, math.min
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
local GetItemStats = GetItemStats or (C_Item and C_Item.GetItemStats)

-------------------------------------------------------------------------------
-- Stats d'un objet ramenées aux clés de poids de la spé (copie de mapStats et itemVec du site)
-------------------------------------------------------------------------------
local BASE = { "str", "agi", "int", "sta", "spi", "mp5", "spen", "exp", "haste", "hp5", "def", "dodge", "parry", "blkp", "blk" }
local RES = { "rfi", "rna", "rfr", "rsh", "rar" }
local function mapStats(spec, raw)
  local role, v = D.specs[spec].role, {}
  local function n(k) return tonumber(raw[k]) or 0 end
  local function add(k, x) if x and x ~= 0 then v[k] = (v[k] or 0) + x end end
  for _, k in ipairs(BASE) do add(k, n(k)) end
  if role == "tank" then add("arm", n("arm")) end
  if role == "melee" or role == "tank" or role == "ranged" then
    add("ap", n("ap") + ((spec == "cat" or spec == "bear") and n("fap") or 0) + (role == "ranged" and n("rap") or 0))
    add("crit", n("crit") + n("mcrit")); add("hit", n("hit"))
    if spec == "enh" or spec == "ret" then add("sd", n("sp") + n("sd") + n("dmag")) end
  else
    add("crit", n("crit") + n("scrit")); add("hit", n("hit") + n("shit"))
    if role == "healer" then add("heal", n("sp") + n("heal"))
    else add("sd", n("sp") + n("sd") + n("dmag")); add("dnat", n("dnat")); add("dfir", n("dfir")); add("darc", n("darc")) end
  end
  if raw.res and n("res") ~= 0 then for _, k in ipairs(RES) do add(k, n("res")) end end
  return v
end
O.mapStats = mapStats

-- Stats lues dans le jeu pour une pièce absente des données du site
local STAT_KEY = {
  STRENGTH = "str", AGILITY = "agi", STAMINA = "sta", INTELLECT = "int", SPIRIT = "spi",
  ATTACK_POWER = "ap", RANGED_ATTACK_POWER = "rap", SPELL_POWER = "sp", SPELL_DAMAGE_DONE = "sd", SPELL_HEALING_DONE = "heal",
  HIT_RATING = "hit", HIT_MELEE_RATING = "hit", HIT_RANGED_RATING = "hit", HIT_SPELL_RATING = "shit",
  CRIT_RATING = "crit", CRIT_MELEE_RATING = "crit", CRIT_RANGED_RATING = "crit", CRIT_SPELL_RATING = "scrit",
  MANA_REGENERATION = "mp5", POWER_REGEN0 = "mp5", HEALTH_REGEN = "hp5", DEFENSE_SKILL_RATING = "def", DODGE_RATING = "dodge",
  PARRY_RATING = "parry", BLOCK_RATING = "blkp", BLOCK_VALUE = "blk", HASTE_RATING = "haste", EXPERTISE_RATING = "exp",
  SPELL_PENETRATION = "spen", DAMAGE_PER_SECOND = "dps",
}
-- le jeu donne ces stats en points de score, nos poids et nos données sont en pourcentage : points pour 1 % au niveau 60
-- (la défense, elle, est déjà en points de compétence)
local PER_PCT = { hit = 10, shit = 10, crit = 14, scrit = 14, haste = 10, exp = 10, dodge = 12, parry = 15, blkp = 5 }
local liveRaw = {}
local function rawOf(id)
  local it = D.items[id]
  if it then return it[6] or {}, it[7] or 0, it[8] or 0 end
  if liveRaw[id] then return liveRaw[id][1], liveRaw[id][2], liveRaw[id][3] end
  local raw, dps, z = {}, 0, 0
  local link = "item:" .. id
  local ok, st = pcall(function() return GetItemStats and GetItemStats(link) end)
  if ok and type(st) == "table" then
    for k, x in pairs(st) do
      if k == "RESISTANCE0_NAME" then raw.arm = (raw.arm or 0) + x
      else
        local key = STAT_KEY[(k:gsub("^ITEM_MOD_", ""):gsub("_SHORT$", ""))]
        if key == "dps" then dps = x elseif key then raw[key] = (raw[key] or 0) + x / (PER_PCT[key] or 1) end
      end
    end
  end
  if GetItemInfoInstant then
    local loc = select(4, GetItemInfoInstant(id))
    if loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" then z = 1 elseif loc == "INVTYPE_THROWN" or loc == "INVTYPE_RELIC" then z = 2 end
  end
  if ok and type(st) == "table" then liveRaw[id] = { raw, dps, z } end
  return raw, dps, z
end

local vecCache = {}
local function vecOf(spec, id)
  local c = vecCache[spec]; if not c then c = {}; vecCache[spec] = c end
  if c[id] then return c[id] end
  local raw, dps, z = rawOf(id)
  local v = mapStats(spec, raw)
  local role = D.specs[spec].role
  if (role == "melee" or role == "tank") and dps > 0 and z == 0 then v.dps = dps end
  if role == "ranged" and dps > 0 then if z == 1 then v.dps = dps elseif z == 0 then v.mdps = dps end end
  if D.items[id] or liveRaw[id] then c[id] = v end
  return v
end
O.vecOf = vecOf

function O.isTwo(id)
  if not id then return false end
  local it = D.items[id]; if it then return it[5] == 1 end
  if GetItemInfoInstant then return select(4, GetItemInfoInstant(id)) == "INVTYPE_2HWEAPON" end
  return false
end

-------------------------------------------------------------------------------
-- Pièces proposées à la spé, bonus de set
-------------------------------------------------------------------------------
local poolCache = {}
local function poolList(ix)
  if poolCache[ix] then return poolCache[ix] end
  local l = {}
  for x in string.gmatch(D.pools[ix] or "", "%S+") do l[#l + 1] = tonumber(x) end
  poolCache[ix] = l
  return l
end
-- options d'un emplacement : { id, ... } (les armes à deux mains sont repérées par O.isTwo)
function O.options(spec, slot, tier, fac)
  local o = D.opt[spec]; if not o then return {} end
  local P = o.pool.B or o.pool[fac] or o.pool.H
  local l, out = poolList(P[slot] or 0), {}
  for _, x in ipairs(l) do
    local id = math.abs(x)
    if tier == "raid" or not o.raid[id] then out[#out + 1] = id end
  end
  return out
end

-- pièces de raid de la spé : 1 = BiS wowtbc.gg, 2 = BiS ConquestCapped, 3 = BiS des deux, 4 = intéressante (remplacement chez wowtbc.gg) ;
-- deuxième valeur : écart des intéressantes à la pièce n° 1 (0 = équivalente, -2 = nettement en dessous)
local suitCache, suitGap = {}, {}
function O.suits(spec)
  if not suitCache[spec] then
    local m, o = {}, D.opt[spec] or {}
    for _, id in ipairs(poolList(o.srw or 0)) do m[id] = 1 end
    for _, id in ipairs(poolList(o.src or 0)) do m[id] = (m[id] or 0) + 2 end
    local g, l = {}, o.sra or {}
    for i = 1, #l, 2 do if not m[l[i]] then m[l[i]] = 4; g[l[i]] = l[i + 1] / 10 end end
    suitCache[spec], suitGap[spec] = m, g
  end
  return suitCache[spec], suitGap[spec]
end
O.SUIT_SRC = CF.late{ "BiS de votre spé : wowtbc.gg", "BiS de votre spé : ConquestCapped", "BiS de votre spé : wowtbc.gg et ConquestCapped", "Intéressante pour votre spé : dans le classement de wowtbc.gg" }

local setIndex = {}
local function setsOf(spec)
  if setIndex[spec] then return setIndex[spec] end
  local m = {}
  for si, st in ipairs(D.opt[spec].sets or {}) do for _, id in ipairs(st.ids) do m[id] = m[id] or {}; table.insert(m[id], si) end end
  setIndex[spec] = m
  return m
end

-------------------------------------------------------------------------------
-- Toucher des talents : lu dans le jeu, sinon celui du build conseillé
-------------------------------------------------------------------------------
function O.talentHit(spec)
  local o = D.opt[spec]; local def = o and o.th or 0
  -- chaman nain : +1 % de toucher (comme sur le site)
  local dwarf = (CF.classToken() == "SHAMAN" and UnitRace and select(2, UnitRace("player")) == "Dwarf") and 1 or 0
  def = def + dwarf
  if not CF.myTalents then return def, false end
  local ok, out, pts = pcall(CF.talentsNow)
  if not ok or not out then return def, false end
  local total = 0
  for t = 1, 3 do total = total + ((pts and pts[t]) or 0) end
  if total == 0 then return def, false end
  local hit = 0
  for _, h in ipairs(D.hitTal[CF.classToken()] or {}) do
    local r = out[h[1]] and out[h[1]][h[2]] and out[h[1]][h[2]][h[3]] or 0
    if r > 0 then hit = hit + (h[4][r] or 0) end
  end
  return hit + dwarf, true
end

-------------------------------------------------------------------------------
-- Score d'une sélection { emplacement = id } (scoreSel du site)
-------------------------------------------------------------------------------
-- multiplicateur du poids du toucher sous le cap (mode « cap prioritaire » de la liste m)
local hitMul = 1
function O.score(spec, sel, th)
  local o = D.opt[spec]; local w = o.w
  local tot, fx, counts = {}, 0, {}
  local two = O.isTwo(sel.weapon)
  local sets = setsOf(spec)
  for _, s in ipairs(o.slots) do
    local slot = s[1]; local id = sel[slot]
    if id and not (slot == "offhand" and two) then
      local v = vecOf(spec, id)
      for k, x in pairs(v) do tot[k] = (tot[k] or 0) + x end
      fx = fx + (o.fx[id] or 0)
      if slot == "offhand" then fx = fx - (1 - (w.ohf or 1)) * (w.dps or 0) * (v.dps or 0) end
      local ss = sets[id]; if ss then for _, si in ipairs(ss) do counts[si] = (counts[si] or 0) + 1 end end
    end
  end
  for si, n in pairs(counts) do
    for _, b in ipairs(o.sets[si].b) do if n >= b[1] then for k, x in pairs(b[2]) do tot[k] = (tot[k] or 0) + x end end end
  end
  local score = fx
  for k, x in pairs(tot) do if k ~= "hit" then score = score + (w[k] or 0) * x end end
  local g = tot.hit or 0
  if w.cap then
    local under = max(0, min(g + th, w.cap) - min(th, w.cap))
    score = score + (w.hit or 0) * hitMul * under + (w.hitover or 0) * (g - under)
  else score = score + (w.hit or 0) * g end
  return score, tot, g + th
end

-------------------------------------------------------------------------------
-- Pièces portées, par emplacement du site
-------------------------------------------------------------------------------
function O.worn(spec)
  local out = {}
  for _, s in ipairs(D.opt[spec] and D.opt[spec].slots or {}) do
    local inv = CF.INV[s[1]]
    local id = inv and GetInventoryItemID("player", inv)
    if id then out[s[1]] = id end
  end
  return out
end

-------------------------------------------------------------------------------
-- Liste « pour mon personnage » : améliorations successives à partir des pièces portées
-------------------------------------------------------------------------------
-- Calcul rapide : même note que O.score, mais chaque pièce est résumée une fois pour toutes en deux nombres (points, toucher),
-- et changer une pièce ne recalcule que la différence. Sans cela, changer de spé bloquait le jeu un instant.
-- F.reset(sel) prend une sélection ; F.try(emplacement, id) donne la note si on y met cette pièce ; F.set(…) la met.
local function fastScore(spec, th)
  local o = D.opt[spec]; local w, sets = o.w, setsOf(spec)
  local lin, hit, ohf = {}, {}, {}
  local function item(id)
    local v, l = vecOf(spec, id), 0
    for k, x in pairs(v) do if k ~= "hit" then l = l + (w[k] or 0) * x end end
    lin[id] = l + (o.fx[id] or 0); hit[id] = v.hit or 0
    ohf[id] = (1 - (w.ohf or 1)) * (w.dps or 0) * (v.dps or 0)
  end
  -- bonus de set résumés de la même façon
  local bon = {}
  for si, st in ipairs(o.sets or {}) do
    bon[si] = {}
    for _, b in ipairs(st.b) do
      local l, h = 0, 0
      for k, x in pairs(b[2]) do if k == "hit" then h = h + x else l = l + (w[k] or 0) * x end end
      bon[si][#bon[si] + 1] = { b[1], l, h }
    end
  end
  local two = {}
  local function isTwo(id) if not id then return false end; local t = two[id]; if t == nil then t = O.isTwo(id); two[id] = t end return t end
  local capT, F = w.cap and math.min(th, w.cap), {}
  local function hitPts(g)
    if w.cap then local under = max(0, min(g + th, w.cap) - capT); return (w.hit or 0) * hitMul * under + (w.hitover or 0) * (g - under) end
    return (w.hit or 0) * g
  end
  local sel, L, H, cnt = nil, 0, 0, {}
  local function put(slot, id, sign)
    if lin[id] == nil then item(id) end
    L = L + sign * (lin[id] - (slot == "offhand" and ohf[id] or 0)); H = H + sign * hit[id]
    local ss = sets[id]; if ss then for _, si in ipairs(ss) do cnt[si] = (cnt[si] or 0) + sign end end
  end
  local function total()
    local l, h = L, H
    for si, n in pairs(cnt) do if n > 0 then for _, b in ipairs(bon[si]) do if n >= b[1] then l = l + b[2]; h = h + b[3] end end end end
    return l + hitPts(h)
  end
  function F.reset(s)
    sel, L, H, cnt = s, 0, 0, {}
    local tw = isTwo(sel.weapon)
    for _, x in ipairs(o.slots) do local slot = x[1]; if sel[slot] and not (slot == "offhand" and tw) then put(slot, sel[slot], 1) end end
    return total()
  end
  -- note si l'emplacement reçoit cette pièce ; la sélection n'est pas changée. Arme : la main gauche compte ou non selon l'arme
  function F.try(slot, id)
    local old, off = sel[slot], sel.offhand
    if slot == "offhand" and isTwo(sel.weapon) then return total() end
    local dropOff = slot == "weapon" and off and isTwo(id) ~= isTwo(old) and (isTwo(id) and -1 or 1) or 0
    if old then put(slot, old, -1) end; if id then put(slot, id, 1) end
    if dropOff ~= 0 then put("offhand", off, dropOff) end
    local v = total()
    if dropOff ~= 0 then put("offhand", off, -dropOff) end
    if id then put(slot, id, -1) end; if old then put(slot, old, 1) end
    return v
  end
  -- même note que F.try pour toute une série de pièces au même emplacement (hors changement entre arme à une et à deux mains) :
  -- F.open retire la pièce en place et compte une fois les bonus de set, F.with(id) ajoute une pièce, F.shut remet tout.
  -- Seules les pièces d'un set demandent de recompter les bonus.
  local at, had, l0, h0
  function F.open(slot)
    at, had = slot, sel[slot]
    if had then put(slot, had, -1) end
    l0, h0 = L, H
    for si, n in pairs(cnt) do if n > 0 then for _, b in ipairs(bon[si]) do if n >= b[1] then l0 = l0 + b[2]; h0 = h0 + b[3] end end end end
  end
  function F.with(id)
    if sets[id] then put(at, id, 1); local v = total(); put(at, id, -1); return v end
    if lin[id] == nil then item(id) end
    return l0 + lin[id] - (at == "offhand" and ohf[id] or 0) + hitPts(h0 + hit[id])
  end
  -- points et toucher d'une pièce sans set (rien pour une pièce de set)
  function F.sum(id) if sets[id] then return end; if lin[id] == nil then item(id) end; return lin[id], hit[id] end
  function F.shut() if had then put(at, had, 1) end end
  return F
end

local meCache, meOrder = {}, {}
function O.forMe(spec, tier, fac)
  local o = D.opt[spec]; if not o then return {}, {} end
  local worn = O.worn(spec)
  local th, real = O.talentHit(spec)
  local role = D.specs[spec].role
  local capFirst = CF.capFirst() and o.w.cap and (role == "melee" or role == "ranged" or role == "caster")
  local sig = { spec, tier, fac, th, capFirst and 1 or 0 }
  for _, s in ipairs(o.slots) do sig[#sig + 1] = worn[s[1]] or 0 end
  local key = table.concat(sig, ":")
  if meCache[key] then return meCache[key].sel, meCache[key].info end

  local opts, pair = {}, {}
  for _, s in ipairs(o.slots) do
    local l = O.options(spec, s[1], tier, fac)
    local w0 = worn[s[1]]
    if w0 and not tContains(l, w0) then l[#l + 1] = w0 end
    opts[s[1]] = l; pair[s[1]] = s[2]
  end
  local hasOff = opts.offhand ~= nil
  local sel = {}; for k, v in pairs(worn) do sel[k] = v end
  local base = O.score(spec, sel, th)
  local cur

  local F = fastScore(spec, th)
  -- meilleure main gauche avec l'arme id : { pièce, note }
  -- Deux armes sans set et de même toucher ont la même meilleure main gauche : le choix n'est fait qu'une fois (offs, vidé à chaque tour)
  local offs = {}
  local function bestOff(id)
    local pts, h = F.sum(id); local m = h and offs[h]
    if m then return m[1], m[2] + pts end
    local oldW = sel.weapon; sel.weapon = id; F.reset(sel)
    local bestId, bv = sel.offhand, -math.huge
    F.open("offhand")
    for _, x in ipairs(opts.offhand) do
      local v = F.with(x)
      if v > bv + 1e-9 then bv = v; bestId = x end
    end
    sel.weapon = oldW; F.reset(sel)
    if h then offs[h] = { bestId, bv - pts } end
    return bestId, bv
  end
  local function climb()
    for _ = 1, 40 do
      local gain, bs, bid, boh = 1e-6, nil, nil, nil
      local two = O.isTwo(sel.weapon)
      F.reset(sel); offs = {}
      for _, s in ipairs(o.slots) do
        local slot = s[1]
        if not (slot == "offhand" and two) then
          local old, twin = sel[slot], sel[pair[slot] or ""]
          local quick = slot ~= "weapon"; if quick then F.open(slot) end
          for _, id in ipairs(opts[slot]) do
            if id ~= old and id ~= twin then
              local v, oh
              if slot == "weapon" and hasOff and not O.isTwo(id) then oh, v = bestOff(id) elseif quick then v = F.with(id); oh = sel.offhand else v = F.try(slot, id); oh = sel.offhand end
              if v - cur > gain + 1e-9 then gain = v - cur; bs = slot; bid = id; boh = oh end
            end
          end
          if quick then F.shut() end
        end
      end
      if not bs then break end
      sel[bs] = bid
      if bs == "weapon" then sel.offhand = boh end
      cur = cur + gain
    end
  end
  -- deux départs : les pièces portées, et la liste calculée par le site complétée par les pièces portées
  -- (un seul changement à la fois ne suffit pas toujours pour réunir les pièces d'un bonus de set)
  local best, bestScore
  local lp = D.sel[spec] and D.sel[spec][tier == "raid" and "C" or "c"]
  local listSel = lp and (lp.B or lp[fac] or lp.H) or {}
  for start = 1, 2 do
    sel = {}
    for k, v in pairs(worn) do sel[k] = v end
    if start == 2 then
      for k, v in pairs(listSel) do sel[k] = v end
      if O.isTwo(sel.weapon) then sel.offhand = nil elseif not listSel.weapon and O.isTwo(worn.weapon) then sel.offhand = nil end
    end
    cur = O.score(spec, sel, th)
    climb()
    if not bestScore or cur > bestScore + 1e-9 then best, bestScore = sel, cur end
  end
  sel, cur = best, bestScore
  -- Cap prioritaire : si le calcul s'arrête sous le cap, on donne plus de poids au toucher manquant, par paliers,
  -- jusqu'à ce que le cap soit atteint ; on garde la première sélection qui l'atteint (celle qui coûte le moins).
  local capCost
  local _, _, hit = O.score(spec, sel, th)
  if capFirst and hit < o.w.cap - 0.05 then
    local keep, keepScore = {}, cur
    for k, v in pairs(sel) do keep[k] = v end
    local reached
    for _, m in ipairs({ 2, 3, 5, 8, 13, 21 }) do
      hitMul = m
      cur = O.score(spec, sel, th)
      climb()
      hitMul = 1
      local _, _, h = O.score(spec, sel, th)
      if h >= o.w.cap - 0.05 then reached = true; break end
    end
    hitMul = 1
    if reached then
      cur = O.score(spec, sel, th)
      capCost = keepScore > 0 and (keepScore - cur) / keepScore * 100 or 0
    else sel, cur = keep, keepScore; capCost = false end
  end
  if O.isTwo(sel.weapon) then sel.offhand = nil end

  -- part de chaque pièce dans le gain : ce que l'on perd en la remplaçant par la pièce portée
  local info, ranked = { real = real, th = th, base = base, final = cur, capCost = capCost }, {}
  local ref = cur > 0 and cur or 1
  for _, s in ipairs(o.slots) do
    local slot = s[1]
    if sel[slot] and sel[slot] ~= worn[slot] then
      local keep, keepOff = sel[slot], sel.offhand
      sel[slot] = worn[slot]
      if slot == "weapon" then sel.offhand = worn.offhand end
      local loss = cur - O.score(spec, sel, th)
      sel[slot] = keep; sel.offhand = keepOff
      local g = loss / ref * 100
      if g >= 0.05 then ranked[#ranked + 1] = { slot = slot, gain = g } end
    end
  end
  table.sort(ranked, function(a, b) return a.gain > b.gain end)
  for i, r in ipairs(ranked) do info[r.slot] = { rank = i, gain = r.gain } end
  info.order = ranked
  -- plusieurs résultats gardés : revenir à une spé ou à une phase déjà vue est immédiat
  -- une pièce portée que l'addon ne connaît pas et que le jeu n'a pas encore décrite : résultat provisoire, recalculé à la prochaine lecture
  for _, id in pairs(worn) do if not D.items[id] and not liveRaw[id] then return sel, info end end
  meCache[key] = { sel = sel, info = info }; meOrder[#meOrder + 1] = key
  if #meOrder > 24 then meCache[table.remove(meOrder, 1)] = nil end
  return sel, info
end
function O.reset() meCache, meOrder = {}, {} end
