"""Ordre de priorité des sorts par spé : addon/CompagnonForever/RotaData.lua.
  python3 tools/addon_rota.py            (tables du jeu lues dans tools/rota/sorts.json)
  python3 tools/addon_rota.py tables DIR (refait sorts.json depuis les tables DB2 de wago.tools : SpellName enUS et frFR, SkillLineAbility,
                                          SpellCooldowns, SpellDuration, SpellMisc ; https://wago.tools/db2/SpellName/csv?build=…&locale=frFR, produit « wowf »)
Priorités : guides de classe de wowtbc.gg (WoW Forever), relevés à la date READ. À relire quand un guide change."""
import csv, json, os, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); READ = '2027-01-01'
MASK = dict(warrior=1, paladin=2, hunter=4, rogue=8, priest=16, shaman=64, mage=128, warlock=256, druid=1024)
# codes : '' dès qu'il est prêt ; up à garder sur la cible ; buff à garder sur soi ; fin:N / upN à N points de combo ; proc effet déclenché ;
# stack:N N charges ; react quand le jeu l'allume ; exec cible sous 20 % ; rage rage en trop ; fill le reste du temps
# affichés sans surbrillance : burst, def, mana, totem, pet, hot, aoe, one, urg
P = {
 'aff': ('warlock', [('Curse of the Elements', 'up'), ('Shadow Bolt', 'proc'), ('Bane of Agony', 'up'), ('Corruption', 'up'), ('Siphon Life', 'up'), ('Wrack', 'fill'), ('Life Tap', 'mana')]),
 'demo': ('warlock', [('Curse of the Elements', 'up'), ('Bane of Agony', 'up'), ('Immolate', 'up'), ('Corruption', 'up'), ('Soul Fire', 'proc'), ('Searing Pain', 'fill'), ('Life Tap', 'mana')]),
 'destro': ('warlock', [('Curse of the Elements', 'up'), ('Bane of Agony', 'up'), ('Immolate', 'up'), ('Corruption', 'up'), ('Conflagrate', ''), ('Shadowburn', ''), ('Incinerate', 'fill'), ('Life Tap', 'mana')]),
 'arc': ('mage', [('Mage Armor', 'buff'), ('Arcane Power', 'burst'), ('Pyroblast', 'proc'), ('Fire Blast', ''), ('Arcane Missiles', 'proc'), ('Arcane Wrath', ''), ('Arcane Blast', 'stack:4'), ('Scorch', 'fill')]),
 'fire': ('mage', [('Mage Armor', 'buff'), ('Scorch', 'stack:5'), ('Combustion', 'burst'), ('Pyroblast', 'proc'), ('Fire Blast', ''), ('Arcane Missiles', 'proc'), ('Fireball', 'fill')]),
 'frost': ('mage', [('Mage Armor', 'buff'), ('Ice Barrier', 'buff'), ('Cone of Cold', 'proc'), ('Ice Lance', 'proc'), ('Frostbolt', 'fill')]),
 'arms': ('warrior', [('Battle Shout', 'buff'), ('Recklessness', 'burst'), ('Bloodrage', ''), ('Reckless Swings', ''), ('Sunder Armor', 'stack:5'), ('Overpower', 'react'), ('Mortal Strike', ''), ('Execute', 'exec'), ('Rend', 'up'), ('Spearing Strike', ''), ('Heroic Strike', 'rage'), ('Slam', 'fill')]),
 'fury': ('warrior', [('Battle Shout', 'buff'), ('Recklessness', 'burst'), ('Death Wish', 'burst'), ('Bloodrage', ''), ('Reckless Swings', ''), ('Sunder Armor', 'stack:5'), ('Whirlwind', ''), ('Overpower', 'react'), ('Execute', 'exec'), ('Bloodthirst', ''), ('Spearing Strike', ''), ('Heroic Strike', 'rage')]),
 'prot': ('warrior', [('Battle Shout', 'buff'), ('Shield Wall', 'def'), ('Last Stand', 'def'), ('Bloodrage', ''), ('Reckless Swings', ''), ('Sunder Armor', 'stack:5'), ('Thunder Clap', 'up'), ('Demoralizing Shout', 'up'), ('Shield Block', ''), ('Shield Slam', ''), ('Revenge', 'react'), ('Heroic Strike', 'rage'), ('Sunder Armor', 'fill')]),
 'assa': ('rogue', [('Slice and Dice', 'snd'), ('Shank', ''), ('Cold Blood', 'burst'), ('Eviscerate', 'fin:5'), ('Garrote', 'react'), ('Mutilate', 'fill')]),
 'combat': ('rogue', [('Slice and Dice', 'snd'), ('Blade Flurry', 'burst'), ('Adrenaline Rush', 'burst'), ('Shank', ''), ('Eviscerate', 'fin:5'), ('Garrote', 'react'), ('Sinister Strike', 'fill')]),
 'sub': ('rogue', [('Slice and Dice', 'snd'), ('Garrote', 'up'), ('Rupture', 'up:5'), ('Death Mark', 'fin:5'), ('Premeditation', 'react'), ('Shank', ''), ('Ghostly Strike', ''), ('Hemorrhage', 'fill')]),
 'bal': ('druid', [('Moonkin Form', 'buff'), ('Moonfire', 'up'), ('Insect Swarm', 'up'), ('Starfire', 'proc'), ('Wrath', 'fill')]),
 'cat': ('druid', [('Faerie Fire', 'up'), ('Shred', 'proc'), ('Shifting Power', ''), ('Rip', 'up:5'), ('Rake', 'up'), ('Ferocious Bite', 'fin:5'), ('Shred', 'fill')]),
 'bear': ('druid', [('Dire Bear Form', 'buff'), ('Frenzied Regeneration', 'def'), ('Lacerate', 'stack:5'), ('Faerie Fire', 'up'), ('Demoralizing Roar', 'up'), ('Maul', 'rage'), ('Primal Bite', ''), ('Swipe', 'fill')]),
 'bm': ('hunter', [('Aspect of the Hawk', 'buff'), ('Trueshot Aura', 'buff'), ("Hunter's Mark", 'up'), ('Rapid Fire', 'burst'), ('Bestial Wrath', 'burst'), ('Serpent Sting', 'up'), ('Summon Hawk', 'stack:2'), ('Arcane Shot', ''), ('Aimed Shot', 'fill')]),
 'mm': ('hunter', [('Aspect of the Hawk', 'buff'), ('Trueshot Aura', 'buff'), ("Hunter's Mark", 'up'), ('Rapid Fire', 'burst'), ('Serpent Sting', 'up'), ('Arcane Shot', ''), ('Aimed Shot', ''), ('Sniper Shot', 'fill')]),
 'sv': ('hunter', [('Aspect of the Beast', 'buff'), ("Hunter's Mark", 'up'), ('Rapid Fire', 'burst'), ('Serpent Sting', 'up'), ('Raptor Strike', ''), ('Mongoose Bite', 'react'), ('Strider Kick', ''), ('Immolation Trap', ''), ('Summon Hawk', 'stack:2'), ('Wing Clip', 'fill')]),
 'ppal': ('paladin', [('Righteous Fury', 'buff'), ('Seal of Fury', 'buff'), ('Holy Shield', 'buff'), ("Templar's Bulwark", 'def'), ('Holy Strike', ''), ('Judgement', ''), ('Consecration', ''), ('Exorcism', 'undead')]),
 'ret': ('paladin', [('Seal of Command', 'buff'), ('Holy Strike', ''), ('Judgement', ''), ('Hammer of Wrath', 'exec'), ('Consecration', ''), ('Exorcism', 'undead')]),
 'spri': ('priest', [('Shadowform', 'buff'), ('Inner Focus', 'burst'), ('Shadow Word: Pain', 'up'), ('Devouring Plague', 'up'), ('Mind Blast', ''), ('Shadow Word: Death', ''), ('Mind Flay', 'fill')]),
 'elem': ('shaman', [('Call of the Elements', 'totem'), ('Lightning Mastery', 'burst'), ('Flame Shock', 'up'), ('Chain Lightning', ''), ('Lightning Bolt', 'fill')]),
 'enh': ('shaman', [('Call of the Elements', 'totem'), ('Rage of the Farseer', 'burst'), ('Lightning Bolt', 'proc'), ('Stormstrike', ''), ('Flame Shock', 'up'), ('Earth Shock', ''), ('Fire Nova', '')]),
 'resto': ('shaman', [('Call of the Elements', 'totem'), ('Water Shield', 'buff'), ('Mana Tide Totem', 'mana'), ("Nature's Swiftness", 'urg'), ('Riptide', 'hot'), ('Chain Heal', 'aoe'), ('Healing Wave', 'one'), ('Lesser Healing Wave', 'one')]),
 'rdru': ('druid', [("Nature's Swiftness", 'urg'), ('Tranquility', 'aoe'), ('Wild Growth', 'aoe'), ('Swiftmend', 'urg'), ('Rejuvenation', 'hot'), ('Regrowth', 'hot'), ('Healing Touch', 'one')]),
 'hpri': ('priest', [('Inner Focus', 'burst'), ('Renew', 'hot'), ('Prayer of Mending', 'hot'), ('Prayer of Healing', 'aoe'), ('Flash Heal', 'urg'), ('Binding Heal', 'urg'), ('Greater Heal', 'one'), ('Heal', 'one')]),
 'disc': ('priest', [('Power Infusion', 'burst'), ('Inner Focus', 'burst'), ('Power Word: Shield', 'hot'), ('Penance', 'one'), ('Flash Heal', 'urg'), ('Binding Heal', 'urg'), ('Prayer of Healing', 'aoe')]),
 'hpal': ('paladin', [('Oath of Light', 'hot'), ('Divine Favor', 'burst'), ("Light's Vigil", 'aoe'), ('Holy Light', 'one'), ('Holy Shock', 'urg'), ('Flash of Light', 'one')]),
}
# durées que les tables ne donnent pas sur le sort lui-même (effet posé par un autre sort) : descriptions du guide
DUR = {'mage|Arcane Blast': 8, 'mage|Scorch': 30, 'hunter|Summon Hawk': 18}
J = R + '/tools/rota/sorts.json'
if sys.argv[1:2] == ['tables']:
    d = sys.argv[2]; rd = lambda n: csv.DictReader(open(f'{d}/{n}.csv', encoding='utf-8'))
    en = {int(r['ID']): r['Name_lang'] for r in rd('SpellNameenUS')}; fr = {int(r['ID']): r['Name_lang'] for r in rd('SpellNamefrFR')}
    cd = {}; [cd.__setitem__(int(r['SpellID']), max(int(r['RecoveryTime']), int(r['CategoryRecoveryTime']))) for r in rd('SpellCooldowns')]
    du = {int(r['ID']): int(r['Duration']) for r in rd('SpellDuration')}; dur = {int(r['SpellID']): du.get(int(r['DurationIndex']), 0) for r in rd('SpellMisc')}
    need = {(c, n) for c, l in P.values() for n, _ in l}; out = {}
    for r in rd('SkillLineAbility'):
        i, m = int(r['Spell']), int(r['ClassMask'])
        for c, n in need:
            if en.get(i) == n and m & MASK[c]: out.setdefault(c + '|' + n, set()).add(i)
    res = {}
    for c, n in sorted(need):
        ids = sorted(out.get(c + '|' + n, []))
        if not ids: ids = sorted(i for i, x in en.items() if x == n)   # sorts de talents : sans classe dans la table, tous les sorts de ce nom
        if not ids: print('introuvable :', c, n); continue
        nf = [fr[i].replace('\xa0', ' ').replace('’', "'") for i in ids]
        res[c + '|' + n] = {'ids': ids, 'fr': max(set(nf), key=nf.count), 'cd': max(cd.get(i, 0) for i in ids) / 1000, 'dur': max(dur.get(i, 0) for i in ids) / 1000}
    os.makedirs(os.path.dirname(J), exist_ok=True); json.dump(res, open(J, 'w'), ensure_ascii=False, indent=0, sort_keys=True); print(len(res), 'sorts')
    for k, v in res.items(): pass

S = json.load(open(J)); miss = [(sp, n) for sp, (c, l) in P.items() for n, _ in l if c + '|' + n not in S]; assert not miss, miss
q = lambda t: '"' + t.replace('"', '\\"') + '"'
o = ['-- Généré par tools/addon_rota.py : ordre de priorité des sorts (guides de wowtbc.gg) et sorts du jeu (tables de WoW Forever). Ne pas modifier à la main.',
     f'CompagnonForeverRota = {{ read = "{READ}", spells = {{']
keys = sorted({c + '|' + n for c, l in P.values() for n, _ in l})
for k in keys:
    v = S[k]; o.append(f"[{q(k)}]={{{q(v['fr'])},{q(k.split('|')[1])},{max(v['cd'], 0):g},{DUR.get(k, max(v['dur'], 0)):g},{{{','.join(map(str, v['ids']))}}}}},")
o.append('}, specs = {')
for sp, (c, l) in P.items(): o.append(sp + '={' + ','.join(f'{{{q(c + "|" + n)},{q(k)}}}' for n, k in l) + '},')
open(R + '/addon/CompagnonForever/RotaData.lua', 'w', encoding='utf-8').write('\n'.join(o) + '\n} }\n'); print('RotaData.lua :', len(keys), 'sorts,', len(P), 'spés')
