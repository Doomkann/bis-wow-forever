-- Les sorts utiles sur un allié : ce que le personnage connaît, rang par rang. Les noms viennent du jeu, donc dans sa langue.
local _, V = ...
local T = V.T
-- familles de sorts, du premier au dernier rang (numéros relevés dans les données de Forever)
local SOINS = {
  { 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 }, { 8004, 8008, 8010, 10466, 10467, 10468 }, { 1064, 10622, 10623 }, { 408521, 1239242, 1239243 },                           -- chaman
  { 2050, 2052, 2053 }, { 2054, 2055, 6063, 6064 }, { 2060, 10963, 10964, 10965, 25314 }, { 2061, 9472, 9473, 9474, 10915, 10916, 10917 }, { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 },
  { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, { 596, 996, 10960, 10961, 25316 }, { 401859, 1240826, 1240827 },                                                            -- prêtre
  { 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 }, { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }, { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 }, { 18562 }, { 408120 },   -- druide
  { 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 }, { 19750, 19939, 19940, 19941, 19942, 19943 }, { 20473, 20929, 20930 }, { 1310911, 1311590, 1311595 }, { 633, 2800, 10310 },       -- paladin
}
local DISSIPE = { { 526 }, { 2870 }, { 527, 988 }, { 528 }, { 552 }, { 2782 }, { 2893 }, { 8946 }, { 4987 }, { 1152 }, { 475 } }
local BUFFS = { { 1243, 1244, 1245, 2791, 10937, 10938 }, { 21562, 21564 }, { 14752, 14818, 14819, 27841 }, { 27681 }, { 976, 10957, 10958 }, { 27683 }, { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, { 21849, 21850 },
  { 467, 782, 1075, 8914, 9756, 9910 }, { 1459, 1460, 1461, 10156, 10157 }, { 23028 }, { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, { 25782, 25916 }, { 19742, 19850, 19852, 19853, 19854, 25290 }, { 25894, 25918 },
  { 20217 }, { 25898 }, { 19977 }, { 25890 }, { 20911 }, { 25899 }, { 1038 }, { 1044 }, { 1022, 5599, 10278 }, { 6940, 20729 } }
local RELEVE = { { 2008, 20609, 20610, 20776, 20777 }, { 2006, 2010, 10880, 10881, 20770 }, { 7328, 10322, 10324, 20772, 20773 }, { 20484, 20739, 20742, 20747, 20748 } }
-- sur soi seulement : servent au bouton de buffs, inutiles sur un clic
local SOI = { { 408510 }, { 324, 325, 905, 945, 8134, 10431, 10432 }, { 8017, 8018, 8019, 10399, 16314, 16315, 16316 }, { 8024, 8027, 8030, 16339, 16341, 16342 }, { 8033, 8038, 10456, 16355, 16356 }, { 8232, 8235, 10486, 16362 },
  { 588, 7128, 602, 1006, 10951, 10952 }, { 6117, 22782, 22783 }, { 7302, 7320, 10219, 10220 }, { 168, 7300, 7301 }, { 706, 1086, 11733, 11734, 11735 }, { 687, 696 } }
V.GENRES = { { T("Soins"), SOINS }, { T("Dissipations"), DISSIPE }, { T("Améliorations"), BUFFS }, { T("Résurrection"), RELEVE }, { T("Autres sorts"), {} } }

function V.nomSort(id) local n = id and C_Spell.GetSpellName(id); n = V.clair(n); if n and n ~= "" then return n end end
function V.iconeSort(id) return id and V.clair(C_Spell.GetSpellTexture(id)) or 134400 end

-- liste : { nom, id (rang le plus haut), icone, genre, rangs = { { id, sous } } } ; parNom : la même, par nom
local liste, parNom = {}, {}
function V.lireGrimoire()
  liste, parNom = {}, {}
  local function ajoute(id, nom, sous, genre)
    local s = parNom[nom]
    if not s then s = { nom = nom, id = id, icone = V.iconeSort(id), genre = genre, rangs = {} }; parNom[nom] = s; liste[#liste + 1] = s end
    for _, r in ipairs(s.rangs) do if r.id == id then return end end
    s.rangs[#s.rangs + 1] = { id = id, sous = sous }
    return s
  end
  local function connu(id) return C_SpellBook.IsSpellKnown(id) end
  local function familles(g, F) for _, f in ipairs(F) do for r, id in ipairs(f) do
    if connu(id) then local n = V.nomSort(id); if n then local s = ajoute(id, n, #f > 1 and T("Rang ") .. r or nil, g); if s then s.id = id; s.icone = V.iconeSort(id) end end end
  end end end
  familles(0, SOI); for g, x in ipairs(V.GENRES) do familles(g, x[2]) end
  -- le reste du grimoire : ce que le jeu dit lançable sur un allié (talents, sorts nouveaux)
  local banque = Enum.SpellBookSpellBank.Player
  for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local l = C_SpellBook.GetSpellBookSkillLineInfo(i)
    if l and not l.isGuild and not l.offSpecID then for k = l.itemIndexOffset + 1, l.itemIndexOffset + l.numSpellBookItems do
      local o = C_SpellBook.GetSpellBookItemInfo(k, banque)
      if o and o.itemType == Enum.SpellBookItemType.Spell and not o.isPassive and not o.isOffSpec and o.spellID and not parNom[o.name] and V.clair(C_Spell.IsSpellHelpful(o.spellID)) then
        ajoute(o.spellID, o.name, nil, #V.GENRES)
      end
    end end
  end
end
function V.sorts() return liste end
-- le sort connu qui porte le même nom que ce numéro ; rien s'il n'est pas appris
function V.connu(id) local n = V.nomSort(id); return n and parNom[n] or nil end
-- la base du choix reste un numéro : le nom change avec la langue du jeu, pas lui
