"""Dessine les fenêtres de l'addon hors du jeu, à partir de son vrai code (client simulé, puis Chromium).
Sert à relire l'ergonomie : textes coupés, chevauchements, boutons peu visibles. Le rendu n'est pas celui du jeu au pixel près
(police de remplacement, icônes grises), mais les positions, tailles et textes viennent de l'addon.
  python3 tools/addon_render.py <dossier de sortie> [vue ...]
"""
import sys, os, html, re, math, hashlib
from lupa import LuaRuntime
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, 'addon', 'CompagnonForever') + '/'

LUA = r'''
FR = {}; LOG = {}; TIMERS = {}; SENT = {}
print = function(...) local a = { ... }; for i = 1, #a do a[i] = tostring(a[i]) end; LOG[#LOG + 1] = table.concat(a, " ") end
local M = {}
local meta = { __index = function(t, k) local m = M[k]; if m then return m end; if type(k) == "string" and k:match("^%u") then return function() end end end }
local function new(kind, name, parent, layer)
  local f = setmetatable({ _k = kind, _p = parent, _sh = true, _pts = {}, _s = {}, _ev = {}, _a = 1, _layer = layer }, meta)
  FR[#FR + 1] = f; f._i = #FR; if name then _G[name] = f end
  return f
end
function M:SetPoint(p, a, b, c, d)
  local rel, rp, x, y = nil, p, 0, 0
  if type(a) == "number" then x, y = a, b or 0
  elseif a ~= nil then rel = a; if type(b) == "string" then rp = b; x, y = c or 0, d or 0 elseif type(b) == "number" then x, y = b, c or 0 end end
  self._pts[p] = { rel or self._p, rp, x, y }
end
function M:ClearAllPoints() self._pts = {} end
function M:SetAllPoints(r) r = r or self._p; self._pts = { TOPLEFT = { r, "TOPLEFT", 0, 0 }, BOTTOMRIGHT = { r, "BOTTOMRIGHT", 0, 0 } } end
function M:SetSize(w, h) self._w, self._h = w, h end
function M:SetWidth(w) self._w = w end
function M:SetHeight(h) self._h = h end
function M:GetWidth() return self._w or 100 end
function M:GetHeight() return self._h or 20 end
function M:GetStringWidth() return #(self._t or "") * 6 end
function M:SetFrameStrata(s) self._st = s end
function M:SetAlpha(a) self._a = a end
function M:SetText(t) self._t = t and tostring(t) or ""; if self._k == "EditBox" and self._s.OnTextChanged then self._s.OnTextChanged(self) end end
function M:GetText() return self._t end
function M:SetFont(f, s) self._f, self._fs = f, s end
function M:SetTextColor(r, g, b) self._c = { r, g, b } end
function M:GetStringHeight() local n, w = 0, (self._w or 300) / 5.9; for l0 in ((self._t or "") .. "\n"):gmatch("(.-)\n") do local l = l0:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); n = n + math.max(1, math.ceil(#l / w)) end; return n * ((self._fs or 12) * 1.17 + (self._sp or 0)) end
function M:SetJustifyH(j) self._j = j end
function M:SetJustifyV(j) self._jv = j end
function M:SetWordWrap(w) self._wrap = w end
function M:SetSpacing(s) self._sp = s end
function M:SetColorTexture(r, g, b, a) self._col = { r, g, b, a or 1 }; self._gr = nil; self._tex = nil end
function M:SetGradient(o, lo, hi) self._gr = o == "HORIZONTAL" and { lo, hi } or { hi, lo }; self._grh = o == "HORIZONTAL" end
function M:SetTexture(t, w) self._tex = t and tostring(t); self._wrapT = w; self._col = nil; self._gr = nil; return true end
function M:GetTexture() return self._tex end
function M:GetFont() return self._f end
function M:SetVertexColor(r, g, b, a) self._vc = { r, g, b, a or 1 } end
function M:SetTexCoord(...) self._tc = { ... } end
function M:SetBlendMode(b) self._bm = b end
function M:SetDesaturated(d) self._ds = d end
function M:SetScale(s) self._scale = s end
function SetPortraitTexture(t) t:SetTexture("portrait") end
function M:SetNormalTexture(t) local x = new("Texture", nil, self, "ARTWORK"); x:SetAllPoints(); x:SetTexture(t) end
function M:CreateTexture(n, layer, _, sl) local t = new("Texture", nil, self, layer or "ARTWORK"); t._sl = sl or 0; return t end
function M:CreateFontString(n, layer) local f = new("FontString", nil, self, layer or "OVERLAY"); f._wrap = true; return f end
function M:SetScript(e, fn) self._s[e] = fn end
function M:GetScript(e) return self._s[e] end
function M:HookScript(e, fn) local o = self._s[e]; self._s[e] = o and function(...) o(...); fn(...) end or fn end
function M:RegisterEvent(e) self._ev[e] = true end
function M:RegisterUnitEvent(e) self:RegisterEvent(e) end
function M:Show() local was = self._sh; self._sh = true; if not was and self._s.OnShow then self._s.OnShow(self) end end
function M:Hide() local was = self._sh; self._sh = false; if was and self._s.OnHide then self._s.OnHide(self) end end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self._sh end
function M:IsVisible() local f = self; while f do if not f._sh then return false end; f = f._p end return true end
function M:GetParent() return self._p end
function M:SetScrollChild(c) c._p = self; c._pts = { TOPLEFT = { self, "TOPLEFT", 0, 0 } }; self._child = c end
function M:Raise() self._i = 1e6 + #FR end
function M:GetCenter() return 100, 100 end
function M:GetEffectiveScale() return 1 end
function M:HasFocus() return false end
function M:Click(b) if self._s.OnClick then self._s.OnClick(self, b or "LeftButton") end end
CreateFrame = function(kind, name, parent) return new(kind, name, parent or UIParent) end
UIParent = new("Frame", "UIParent"); UIParent._w, UIParent._h = 1366, 860; UIParent._root = true
GameTooltip = new("Frame"); GameTooltip._sh = false; ItemRefTooltip = new("Frame"); ItemRefTooltip._sh = false
Minimap = new("Frame", "Minimap", UIParent); Minimap._sh = false
CreateColor = function(r, g, b, a) return { r, g, b, a } end
GameTooltip_Hide = function() end; UISpecialFrames = {}
local CC = { WARRIOR = "c69b6d", PALADIN = "f48cba", HUNTER = "aad372", ROGUE = "fff468", PRIEST = "ffffff", SHAMAN = "0070dd", MAGE = "3fc7eb", WARLOCK = "8788ee", DRUID = "ff7c0a" }
RAID_CLASS_COLORS = {}; for k, v in pairs(CC) do RAID_CLASS_COLORS[k] = { colorStr = "ff" .. v } end
function GetLocale() return LOCALE or "frFR" end; function ReloadUI() RELOADED = true end
local function two(n) if not n then return nil end; local a, b = n:match("^(%S+) (.+)$"); return a or n, b end
function UnitName(u) if u == "player" then return two(ME) end; local i = tonumber((u or ""):match("^raid(%d+)$")); return two(i and RAID[i] or nil) end
function UnitClass(u) return CLASS, CLASS end
function UnitFactionGroup() return "Horde" end
function UnitRace() return "Troll", "Troll" end
function UnitLevel() return 60 end
function GetRealmName() return "" end
function GetGuildInfo() return "Clients Fidèles", ({ "Maître de guilde", "Raid leader", "Officier", "Membre" })[RANK + 1], RANK end
function GuildControlGetRankName(i) return ({ "Maître de guilde", "Raid leader", "Officier", "Membre" })[i] end
function IsInGuild() return true end
RAID = {}
function IsInRaid() return #RAID > 0 end
function IsInGroup() return #RAID > 0 end
function GetNumGroupMembers() return #RAID end
function GetNumSubgroupMembers() return 0 end
function GetRaidRosterInfo(i) local n = RAID[i]; if not n then return nil end; return (two(n)), i == 1 and 2 or 0, math.ceil(i / 5), 60, "x", ROST[n] or "MAGE", "zone", true end
GUILD = {}
function GetNumGuildMembers() return #GUILD end
ONLINE = nil   -- { [nom] = true } ; nil : tout le monde
function GetGuildRosterInfo(i) local n = GUILD[i][1]; return n, "x", GUILD[i][2], 60, "x", "zone", "", "", ONLINE == nil or ONLINE[n] == true, 0, ROST[n] end
function GetInstanceInfo() if #RAID > 0 then return "Sommet d'Hyjal", "raid" end return "Azeroth", "none" end
function GetItemInfoInstant(id) return id, "Armor", "Cloth", "INVTYPE_HEAD", 133000 end
WORN = {}
function GetInventoryItemID(u, i) return WORN[i] end
function GetInventoryItemLink(u, i) return WORN[i] and ("|Hitem:" .. WORN[i] .. ":0:::|h[x]|h") end
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() end }
C_Item = { GetItemInfo = function() return nil end, GetItemIconByID = function(id) return id end }
function GetTime() return 1000 end
local T0 = os.time({ year = 2027, month = 1, day = 6, hour = 18, min = 30 })
function time(t) if t then return os.time(t) end return T0 end
date = function(f, t) return os.date(f, t or T0) end
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function() end }
C_Timer = { After = function(d, fn) TIMERS[#TIMERS + 1] = fn end }
function runTimers() for _ = 1, 30 do local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end end
function SendChatMessage() end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
tinsert = table.insert
function strsplit(sep, s) local o = {}; for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do o[#o + 1] = p end; return table.unpack(o) end
strlower = string.lower
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function IsModifiedClick() return false end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
LOOT = {}; function GetNumLootItems() return #LOOT end; function GetLootSlotLink(i) return LOOT[i] end
LOOT_ITEM = "%s reçoit le butin : %s."; LOOT_ITEM_SELF = "Vous recevez le butin : %s."
function GetAddOnMetadata() return VERSION end
SlashCmdList = {}; hooksecurefunc = function() end
function fire(ev, ...) for _, f in ipairs(FR) do if f._ev[ev] and f._s.OnEvent then f._s.OnEvent(f, ev, ...) end end end
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
'''
NAMES = [('Sajang Nim', 'DRUID', 'rdru', 2), ('Brakk Fendroc', 'WARRIOR', 'prot', 0), ('Morgane Valbois', 'PRIEST', 'hpri', 1), ('Oriel Clairsang', 'PALADIN', 'hpal', 2), ('Tibalt Noircoeur', 'WARLOCK', 'destro', 3),
  ('Fenris Lamegrise', 'ROGUE', 'combat', 3), ('Ysolde Hautcastel', 'MAGE', 'frost', 3), ('Garrok Poingdefer', 'WARRIOR', 'fury', 3), ('Lyra Sombrelune', 'HUNTER', 'mm', 3), ('Zulmar Totem', 'SHAMAN', 'resto', 3),
  ('Kaela Ventvif', 'HUNTER', 'bm', 3), ('Durotan Briseroc', 'SHAMAN', 'enh', 3), ('Mirelle Dargent', 'PRIEST', 'spri', 3), ('Aldric Tempête', 'MAGE', 'fire', 3), ('Sven Barbegivre', 'PALADIN', 'ret', 3),
  ('Nérine Feuillage', 'DRUID', 'cat', 3), ('Ragnar Crocnoir', 'WARRIOR', 'arms', 3), ('Elowen Brume', 'ROGUE', 'sub', 3), ('Cyprien Lacendre', 'WARLOCK', 'aff', 3)]

def client(me='Sajang Nim', rank=2, raid=False):
    L = LuaRuntime(unpack_returned_tuples=True); g = L.globals()
    L.execute('table.unpack = table.unpack or unpack'); L.execute(LUA)
    g.LOCALE = os.environ.get('LOCALE')
    g.ME, g.RANK, g.CLASS = me, rank, next(c for n, c, _, _ in NAMES if n == me)
    g.VERSION = re.search(r'## Version: *(\S+)', open(ADDON + 'CompagnonForever.toc', encoding='utf-8').read())[1]
    g.GUILD = L.table_from([L.table_from([n, r]) for n, _, _, r in NAMES])
    g.ROST = L.table_from({n: c for n, c, _, _ in NAMES})
    if raid: g.RAID = L.table_from([n for n, _, _, _ in NAMES])
    load = L.eval('function(code, name) local f, err = load(code, name); if not f then error(err) end; return f end')
    toc = [l.strip() for l in open(ADDON + 'CompagnonForever.toc', encoding='utf-8') if l.strip().endswith('.lua')]
    for f in toc: load(open(ADDON + f, encoding='utf-8').read(), f)('CompagnonForever')
    L.execute('CF = CompagnonForever; fire("ADDON_LOADED", "CompagnonForever"); fire("PLAYER_LOGIN"); fire("GUILD_ROSTER_UPDATE"); fire("GROUP_ROSTER_UPDATE"); runTimers()')
    return L

def populate(L, signed=True):
    """guilde de 19 joueurs, trois soirées, listes Smart SR, un PU"""
    L.globals().NAMES = L.table_from([L.table_from([n, c, s]) for n, c, s, _ in NAMES])
    L.execute(r'''
    local G, S, D = CF.guild, CF.smart, CompagnonForeverData
    local rank = RANK; RANK = 0
    G.create("barrow", time() + 3 * 86400, 1, 0); G.create("ony", time() + 6 * 86400, 1, 0)
    EV = G.create("hyjal", time() + 2.5 * 3600, 1, 0); RANK = rank; EV.owner = "Morgane Valbois"
    local seed = 7; local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % n + 1 end
    local g, R = G.data(), G.RAIDS.hyjal.ids
    g.smart = { hyjal = {} }
    for i, x in ipairs(NAMES) do
      local n, sp = x[1], x[3]
      local ids, own, k = {}, {}, 0
      local sel = CF.selection(sp, D.sel[sp].c and "c" or "k", "H", "pre")
      for slot, id in pairs(sel) do ids[slot] = id; own[slot] = rnd(3) > 1 end
      if n ~= ME then
        CF.roster()[n] = { spec = sp, list = "k", tier = "pre", ids = ids, own = own, t = time() - rnd(300) * 60, s2 = i % 3 == 0 and D.classes[x[2]].specs[1] ~= sp and D.classes[x[2]].specs[1] or nil, prep = { ench = rnd(4) - 1, hit = rnd(9), cap = 9, ver = i % 4 == 0 and "0.19.0" or VERSION } }
        if i < 17 then EV.sign[n] = { s = ({ "yes", "yes", "yes", "late", "maybe", "no" })[rnd(6)], spec = sp, t = i } end
        if i % 5 ~= 0 then local l, seen = {}, {}; for _ = 1, 6 + rnd(8) do local id = R[rnd(30)]; if not seen[id] then seen[id] = true; l[#l + 1] = id end end; g.smart.hyjal[n] = { ids = l, ver = 1 } end
      end
    end
    EV.sign["Pug Mane"] = { s = "yes", spec = "fire", t = 40, pug = true }; EV.pug = { ["Pug Mane"] = true }; g.smart.hyjal["Pug Mane"] = { ids = { R[1], R[4] }, ver = 1, pug = true }
    G.select(EV.id)
    ''')
    if signed: L.execute('CF.guild.sign(EV, "yes")')
    L.execute('runTimers()')

# ---------------------------------------------------------------------------------------------------------------- dessin
from PIL import ImageFont, Image
BODY = next((p for p in (os.path.join(ROOT, 'tools/polices/Philosopher-700.ttf'),   # la police du jeu (Friz Quadrata) n'est pas libre : la plus proche, pour l'aperçu
  '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf') if os.path.exists(p)), None)
_f = {}
def strip(t): return re.sub(r'\|T.*?\|t', '   ', re.sub(r'\|c[0-9a-fA-F]{8}|\|r', '', t))
def width(t, font, size):
    k = (font, size); _f[k] = _f.get(k) or ImageFont.truetype(font, size * 4); return _f[k].getlength(strip(t)) / 4
def fontfile(f): return ADDON + 'media/' + f.split('\\')[-1] if f and 'media' in f else BODY
TMP = '/tmp/addon_render_tex'; os.makedirs(TMP, exist_ok=True); _src = {}
def stand_in(t):
    """les textures du jeu ne sont pas dans le dépôt : versions approchées, pour l'aperçu seulement"""
    import numpy as np
    rng = np.random.default_rng(3)
    if t.endswith('UI-Background-Rock'):
        n = sum(np.asarray(Image.fromarray(rng.uniform(0, 1, (k, k)).astype('f')).resize((256, 256), Image.BICUBIC)) / (i + 1) for i, k in enumerate((6, 14, 34, 90))); n = (n - n.min()) / (n.max() - n.min())
        return Image.fromarray((np.stack([52 + 40 * n, 46 + 35 * n, 40 + 30 * n], -1)).astype('u1')).convert('RGBA')
    if 'Border' in t:
        big = 'Dialog' in t; e = 32; im = Image.new('RGBA', (8 * e, e)); px = im.load(); off, wd = (6, 7) if big else (4, 5)
        def c(d): k = 1 - abs((d - wd / 2) / (wd / 2)); return tuple(int(v * (.35 + .75 * k)) for v in ((196, 182, 158) if big else (225, 225, 225))) + (255,)
        for k in range(8):
            for y in range(e):
                for x in range(e):
                    q = {0: x, 1: e - 1 - x, 2: x, 3: e - 1 - x}.get(k)
                    if k >= 4:
                        X = x if k % 2 == 0 else e - 1 - x; Y = y if k < 6 else e - 1 - y; r = 9
                        q = (off + r - math.hypot(off + r - X, off + r - Y) + 0) if X < off + r and Y < off + r else min(X, Y)
                    if off <= q <= off + wd: px[k * e + x, y] = c(q - off)
        return im
    if 'MinimizeButton' in t:
        from PIL import ImageDraw
        im = Image.new('RGBA', (32, 32)); d = ImageDraw.Draw(im); d.rectangle((7, 7, 24, 24), fill=(120, 18, 12, 255), outline=(150, 132, 104, 255)); d.line((11, 11, 20, 20), fill=(255, 209, 0, 255), width=2); d.line((20, 11, 11, 20), fill=(255, 209, 0, 255), width=2); return im
    if 'Button-Up' in t:
        im = Image.new('RGBA', (128, 32)); p = im.load()
        for y in range(22):
            for x in range(80):
                d = min(x, 79 - x, y, 21 - y)
                p[x, y] = (30, 24, 20, 255) if d == 0 else (128, 112, 92, 255) if d == 1 else (60, 10, 8, 255) if d == 2 else (int(150 - 4.2 * y), int(26 - y * .6), int(18 - y * .4), 255)
        return im
    if 'Button-Highlight' in t:
        im = Image.new('RGBA', (128, 32)); p = im.load()
        for y in range(22):
            for x in range(80):
                if 2 < x < 77 and 2 < y < 19: p[x, y] = (150, 96, 40, int(150 * (1 - abs(y - 10.5) / 14)))
        return im
def art(t):
    """image de bannière fournie à la main (ART=fichier) : le client a les vraies"""
    a = Image.open(os.environ['ART']).convert('RGBA'); k = min(a.size); return a.crop((a.width // 2 - k // 2, 0, a.width // 2 - k // 2 + k, k)).resize((256, 256), Image.LANCZOS)
def image(t, f, w, h):
    """texture de l'addon ou approchée, découpée, répétée et teintée -> fichier png"""
    if t.endswith('title') or w < .5 or h < .5: return None
    if t.isdigit():      # icône d'objet : le client a la vraie, ici une case neutre
        fn = TMP + '/objet.png'
        if not os.path.exists(fn):
            from PIL import ImageDraw
            im = Image.new('RGBA', (72, 72)); d = ImageDraw.Draw(im); [d.line((0, y, 72, y), fill=(62 - y // 3, 65 - y // 3, 74 - y // 3, 255)) for y in range(72)]; d.polygon([(36, 20), (52, 36), (36, 52), (20, 36)], outline=(120, 124, 136, 255), width=3); im.save(fn)
        return fn
    if t == 'portrait':
        fn = TMP + '/portrait.png'
        if not os.path.exists(fn):
            from PIL import ImageDraw
            im = Image.new('RGBA', (144, 144)); d = ImageDraw.Draw(im); d.ellipse((0, 0, 143, 143), fill=(58, 74, 92, 255)); d.ellipse((50, 30, 94, 80), fill=(150, 168, 186, 255)); d.pieslice((26, 84, 118, 190), 180, 360, fill=(150, 168, 186, 255)); im.save(fn)
        return fn
    if 'TalentFrame' in t and not os.environ.get('ART'): return 'vide'
    if 'media' in t:
        fn = ADDON + 'media/' + t.split('\\')[-1] + '.tga'
        if not os.path.exists(fn): return None
        im = _src.get(t) or Image.open(fn).convert('RGBA'); _src[t] = im
    else:
        im = _src.get(t) or (art(t) if 'TalentFrame' in t else stand_in(t)); _src[t] = im
        if im is None: return None
    tc = list(f['_tc'].values()) if f['_tc'] else [0, 1, 0, 1]; vc = [f['_vc'][i] for i in (1, 2, 3, 4)] if f['_vc'] else [1, 1, 1, 1]
    gr = [[g[i] for i in (1, 2, 3, 4)] for g in (f['_gr'][1], f['_gr'][2])] if f['_gr'] else None
    if gr: vc = [1, 1, 1, 1]
    key = hashlib.md5(repr((t, os.path.getmtime(ADDON + 'media/' + t.split('\\')[-1] + '.tga') if 'media' in t else 0, gr, bool(f['_ds']), [round(x, 3) for x in tc], [round(x, 3) for x in vc], round(w), round(h))).encode()).hexdigest(); path = f'{TMP}/{key}.png'
    if os.path.exists(path): return path
    W_, H_ = im.size; sc = 2
    if t.endswith('Rock'):
        o = Image.new('RGBA', (int(w), int(h))); [o.paste(im, (x, y)) for x in range(0, int(w), 256) for y in range(0, int(h), 256)]; im = o
    elif len(tc) == 8:      # côté couché dans l'image : on le redresse
        im = im.crop((round(tc[0] * W_), 0, round(tc[2] * W_), H_)).transpose(Image.TRANSPOSE)
    else:
        im = im.crop((int(round(tc[0] * W_)), int(round(tc[2] * H_)) if tc[2] <= 1 else 0, max(int(round(tc[1] * W_)), int(round(tc[0] * W_)) + 1), int(round(min(tc[3], 1) * H_))))
    if not t.endswith('Rock'): im = im.resize((max(1, round(w * sc)), max(1, round(h * sc))), Image.BICUBIC)
    if gr:      # SetGradient : l'image multipliée par un dégradé du haut vers le bas
        import numpy as np
        m = np.linspace(gr[0], gr[1], im.size[1])[:, None, :]; im = Image.fromarray(np.clip(np.asarray(im) * m, 0, 255).astype('u1'))
    if vc != [1, 1, 1, 1]: im = Image.merge('RGBA', [b.point(lambda v, k=k: int(min(255, v * k))) for b, k in zip(im.split(), vc)])
    if f['_ds']: a_ = im.getchannel('A'); im = im.convert('L').convert('RGBA'); im.putalpha(a_)
    im.save(path); return path
AX = {'TOPLEFT': (0, 0), 'TOP': (.5, 0), 'TOPRIGHT': (1, 0), 'LEFT': (0, .5), 'CENTER': (.5, .5), 'RIGHT': (1, .5), 'BOTTOMLEFT': (0, 1), 'BOTTOM': (.5, 1), 'BOTTOMRIGHT': (1, 1)}
def draw(L, path, pad=16, tooltip=None):
    fr = list(L.globals().FR.values()); rect = {}; warn = []
    def R(f):
        i = id_(f)
        if i in rect: return rect[i]
        if f['_root']: rect[i] = (0, 0, 1366, 860); return rect[i]
        rect[i] = (0, 0, 0, 0)
        w, h = f['_w'], f['_h']
        if f['_k'] == 'FontString':
            fnt, sz, t = fontfile(f['_f']), f['_fs'] or 12, f['_t'] or ''
            lines = t.split('\n'); tw = max(width(x, fnt, sz) for x in lines)
            if w and f['_wrap']:
                n = 0
                for x in lines:
                    cur = 0; n += 1
                    for word in strip(x).split(' '):
                        ww = width(word + ' ', fnt, sz)
                        if cur + ww > w + 3 and cur: n += 1; cur = 0
                        cur += ww
                h = h or n * (sz * 1.17 + (f['_sp'] or 0))
            else: h = h or len(lines) * (sz * 1.17 + (f['_sp'] or 0))
            f['_tw'] = tw; w = w or tw
        xs, ys = {}, {}
        for p, v in f['_pts'].items():
            rel = v[1] or L.globals().UIParent; r = R(rel); ax, ay = AX[v[2]]
            X = r[0] + ax * r[2] + v[3]; Y = r[1] + ay * r[3] - v[4]; px, py = AX[p]; xs[px] = X; ys[py] = Y
        def solve(d, size):
            if 0 in d and 1 in d: return d[0], d[1] - d[0]
            size = size or 0
            if 0 in d: return d[0], size
            if 1 in d: return d[1] - size, size
            if .5 in d: return d[.5] - size / 2, size
            return 0, size
        x, ww = solve(xs, w); y, hh = solve(ys, h); rect[i] = (x, y, ww, hh); return rect[i]
    def id_(f): return f['_i'] if f['_i'] < 1e6 else ('r', f['_i'])
    ST = {'LOW': 0, 'MEDIUM': 1, 'HIGH': 2, 'DIALOG': 3, 'FULLSCREEN_DIALOG': 4, 'TOOLTIP': 5}; LY = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3}
    items = []
    for n, f in enumerate(fr):
        if f['_root'] or not f['IsVisible'](f): continue
        a, p, st, depth, clip, top, order = 1, f, None, 0, None, 0, 0
        while p:
            a *= p['_a'] if p['_a'] is not None else 1
            if st is None and p['_st']: st = ST.get(p['_st'], 1)
            if p['_k'] == 'ScrollFrame' and p is not f: clip = R(p)
            if p['_k'] not in ('Texture', 'FontString'): depth += 1; 
            if p['_p'] and p['_p']['_root']: top = p['_i']
            p = p['_p']
        if a <= 0 or top == 0: continue
        items.append(((st if st is not None else 1, top, depth, (LY.get(f['_layer'], 0) if f['_layer'] else 0) + (f['_sl'] or 0) / 100, n), f, a, clip))
    items.sort(key=lambda x: x[0])
    if os.environ.get('CHEVAUCHE'):      # textes qui passent sous un bouton ou sur un autre texte, dans la même fenêtre
        tx, bt = [], []
        for o, f, _, clip in items:
            x, y, w, h = R(f)
            if clip and (y + h > clip[1] + clip[3] + 1 or y < clip[1] - 1): continue
            up = []; p = f
            while p: up.append(p['_i']); p = p['_p']
            if f['_k'] == 'FontString' and f['_t'] and strip(f['_t']).strip():
                tw = w if f['_wrap'] else min(f['_tw'] or w, w); j = (f['_j'] or 'CENTER'); x += {'LEFT': 0, 'RIGHT': w - tw}.get(j, (w - tw) / 2)
                sz = f['_fs'] or 12; yy = y + max(0, (h - sz * 1.17) / 2) if not f['_wrap'] else y; tx.append((o[1], up, (x, yy + sz * .2, tw, (h if f['_wrap'] else sz * 1.17) - sz * .35), strip(f['_t']).replace('\n', ' ')[:60]))
            elif f['_k'] == 'Button' and f['label']: bt.append((o[1], up, (x, y, w, h), strip(f['label']['_t'] or '').replace('\n', ' ')[:30], f['_i']))
        def over(a, b): return min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0]) > 2 and min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1]) > 1.5
        for i, t in enumerate(tx):
            for b in bt:
                if b[0] == t[0] and b[4] not in t[1] and over(t[2], b[2]): warn.append(f'CHEVAUCHE bouton « {b[3]} » / « {t[3]} »')
            for u in tx[i + 1:]:
                if u[0] == t[0] and over(t[2], u[2]): warn.append(f'CHEVAUCHE texte « {u[3]} » / « {t[3]} »')
    out = []; box = [1e9, 1e9, -1e9, -1e9]
    for _, f, a, clip in items:
        x, y, w, h = R(f); k = f['_k']
        if clip and k != 'FontString' and (y + h > clip[1] + clip[3] + 1 or y < clip[1] - 1): continue
        s = f'left:{x:.1f}px;top:{y:.1f}px;width:{w:.1f}px;height:{h:.1f}px;opacity:{a};'
        rgb = lambda c: f'rgba({c[1]*255:.0f},{c[2]*255:.0f},{c[3]*255:.0f},{c[4] if c[4] is not None else 1})'
        if k == 'Texture':
            if f['_gr'] and not f['_tex']: s += f'background:linear-gradient({"to right," if f["_grh"] else ""}{rgb(f["_gr"][1])},{rgb(f["_gr"][2])});'
            elif f['_tex']:
                t = f['_tex']
                src = image(t, f, w, h)
                if src == 'vide': continue
                if src: out.append(f'<img src="file://{src}" style="position:absolute;{s}{"mix-blend-mode:screen;" if f["_bm"] == "ADD" else ""}">'); continue
                if t.endswith('title'):
                    png = path + '.title.png'; Image.open(ADDON + 'media/title.tga').crop((0, 51, 512, 205)).save(png); out.append(f'<img src="file://{png}" style="position:absolute;{s}">'); continue
                if 'Ready' in t: out.append(f'<div style="{s}color:#1eff00;font-size:{h:.0f}px;line-height:{h:.0f}px">✔</div>'); continue
                if 'Arrow' in t: out.append(f'<div style="{s}color:#ffd100;font-size:14px;text-align:center">{"▲" if "Up-" in t else "▼"}</div>'); continue
                if 'Hilight' in t: continue
                hue = sum(map(ord, t)) * 47 % 360; s += f'background:hsl({hue},28%,38%);'
            elif f['_col']: s += f'background:{rgb(f["_col"])};'
            else: continue
            out.append(f'<div style="{s}"></div>')
        elif k == 'PlayerModel' and os.environ.get('MODELE'):      # buste de remplacement : en jeu, c'est le personnage en 3D
            from PIL import ImageDraw, ImageFilter
            fn = TMP + '/buste.png'; m = Image.new('RGBA', (600, 380)); d = ImageDraw.Draw(m); d.ellipse((90, 250, 510, 640), fill=(74, 58, 104, 255)); d.ellipse((60, 235, 220, 380), fill=(150, 122, 60, 255)); d.ellipse((380, 235, 540, 380), fill=(150, 122, 60, 255)); d.rectangle((262, 200, 338, 290), fill=(150, 112, 90, 255)); d.ellipse((215, 40, 385, 250), fill=(176, 134, 108, 255)); d.pieslice((200, 20, 400, 230), 180, 360, fill=(52, 40, 34, 255)); d.ellipse((255, 135, 278, 150), fill=(120, 220, 255, 255)); d.ellipse((322, 135, 345, 150), fill=(120, 220, 255, 255)); m.filter(ImageFilter.GaussianBlur(2)).save(fn)
            out.append(f'<img src="file://{fn}" style="position:absolute;{s}object-fit:cover;object-position:top">')
        elif k in ('FontString', 'EditBox') and f['_t']:
            t = f['_t']; fnt = fontfile(f['_f']); sz = f['_fs'] or 12; tw = f['_tw'] or width(t, fnt, sz)
            if f['_w'] and not f['_wrap'] and tw > w + 1 and k == 'FontString': warn.append(f'coupé ({tw:.0f}>{w:.0f}) : {strip(t)}')
            c = f['_c']; s += f'color:{"rgb(%d,%d,%d)" % tuple(v*255 for v in (c[1],c[2],c[3])) if c else "#fff"};font:{sz}px/{1.17 + (f["_sp"] or 0)/sz:.2f} {"Body" if fnt == BODY else os.path.basename(fnt)[:-4]};text-align:{(f["_j"] or "CENTER").lower()};'
            s += 'white-space:pre-wrap;' if f['_wrap'] else 'white-space:pre;overflow:hidden;text-overflow:ellipsis;'
            if not f['_w']: s += 'overflow:visible;'
            if clip: s += f'clip-path:inset({max(0, clip[1]-y):.0f}px -9px {max(0, y+h-clip[1]-clip[3]):.0f}px 0);'
            h2 = html.escape(t).replace('\n', '<br>'); h2 = re.sub(r'\|c[0-9a-fA-F]{2}([0-9a-fA-F]{6})', r'<span style="color:#\1">', h2).replace('|r', '</span>'); h2 = re.sub(r'\|T(.*?)\|t', lambda m: '<span style="color:#ffd100;font-size:.75em">▼</span>' if 'Arrow' in m[1] else '<span style="color:#1eff00">✔</span>', h2)
            out.append(f'<div style="{s}">{h2}</div>')
        if w > 0 and h > 0 and k not in ('FontString',): box = [min(box[0], x), min(box[1], y), max(box[2], x + w), max(box[3], y + h)]
    css = ''.join(f'@font-face{{font-family:{n[:-4]};src:url(file://{ADDON}media/{n})}}' for n in os.listdir(ADDON + 'media') if n.endswith('.ttf')) + f'@font-face{{font-family:Body;src:url(file://{BODY})}}body{{margin:0;background:{"url(file://" + os.environ["FOND_IMG"] + ") 0 0/cover" if os.environ.get("FOND_IMG") else os.environ.get("FOND", "#26332a")}}}div{{position:absolute;box-sizing:border-box}}'
    page = path[:-4] + '.html'; open(page, 'w').write(f'<meta charset=utf8><style>{css}</style><body>' + ''.join(out))
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={'width': 1366, 'height': 860}, device_scale_factor=float(os.environ.get('SCALE', '1.25'))); pg.goto('file://' + page)
        x0, y0 = max(0, box[0] - pad), max(0, box[1] - pad)
        pg.screenshot(path=path, clip={'x': x0, 'y': y0, 'width': min(1366, box[2] + pad) - x0, 'height': min(860, box[3] + pad) - y0}); b.close()
    os.remove(page)
    err = [x for x in L.globals().LOG.values() if 'erreur' in x.lower()]
    print(os.path.basename(path), '·', len(items), 'éléments', '· ERREURS' if err else '', *err[:2]); [print('   ', w) for w in dict.fromkeys(warn)]

VIEWS = {
  'liste': 'CF.showTab(1)', 'sr': 'CF.showTab(5)', 'talents': 'CF.showTab(2)', 'membres': 'CF.showTab(3)', 'strats': 'CF.showTab(4)',
  'soiree': 'CF.showTab(6)', 'prep': 'CF.showTab(6); CF._raids.sub = "prep"; CF.refresh()', 'butin': 'CF.showTab(6); CF._raids.sub = "loot"; CF.refresh()',
  'creer': 'CF.showTab(6); CF._raids.mode = "new"; CF.refresh()', 'gerer': 'CF.showTab(6); CF._raids.det.manage:Click()',
  'fenetre_butin': 'RAID = {}; for i, x in ipairs(NAMES) do RAID[i] = x[1] end; fire("GROUP_ROSTER_UPDATE"); LOOT = {}; for i, id in ipairs({ 5, 9, 60 }) do LOOT[i] = "|cffa335ee|Hitem:" .. CF.guild.RAIDS.hyjal.ids[id] .. "::|h[x]|h|r" end; fire("LOOT_OPENED")',
  'options': 'CF.showTab(3); CF.guildUI.openOptions()', 'fenetre_sr': 'CF.guildUI.openBoard({ event = EV })', 'pu': 'CF.showTab(3); CF.guildUI.openPug()', 'strat': 'CF.openStrat("kathris")', 'aide': 'CF.showTab(1); CF.openHelp("sr")',
}
def shot(out, view, who='Sajang Nim', rank=2, raid=False, signed=True, name=None, pre='', own=0):
    L = client(who, rank, raid); populate(L, signed); L.execute('CF.db.statsHidden = true; ' + pre)
    if own: L.execute('local ids = {}; for _, id in pairs(CF.mySelection()) do ids[#ids + 1] = id end; table.sort(ids); for i = 1, %d do CF.toggleManual(ids[i]) end' % own)      # pièces obtenues, pour l'exemple
    L.execute(VIEWS.get(view, view)); L.execute('runTimers()')
    draw(L, os.path.join(out, (name or view) + '.png')); return L
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for v in sys.argv[2:] or VIEWS: shot(out, v)
