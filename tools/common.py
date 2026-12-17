"""Fonctions communes : lecture des infobulles Wowhead, sources des objets, icônes."""
import json, re, html, os, subprocess, collections

import pathlib
REPO = str(pathlib.Path(__file__).resolve().parent.parent)
SITE = REPO
SP = {'arms': 'arms-warrior', 'fury': 'fury-warrior', 'prot': 'protection-warrior',
      'assa': 'assassination-rogue', 'combat': 'combat-rogue', 'sub': 'subtlety-rogue',
      'bal': 'balance-druid', 'cat': 'feral-dps-druid', 'bear': 'feral-tank-druid', 'rdru': 'restoration-druid'}
CLS = {'arms': 'warrior', 'fury': 'warrior', 'prot': 'warrior', 'assa': 'rogue', 'combat': 'rogue', 'sub': 'rogue',
       'bal': 'druid', 'cat': 'druid', 'bear': 'druid', 'rdru': 'druid'}
T0 = {
    'warrior': {'name': 'Battlegear of Valor', 'nf': 'Tenue de bataille de la Valeur', 'ids': {'head': 16731, 'shoulder': 16733, 'chest': 16730, 'wrist': 16735, 'hands': 16737, 'waist': 16736, 'legs': 16732, 'feet': 16734}},
    'rogue': {'name': 'Shadowcraft Armor', 'nf': "Armure d'Ombrefaçon", 'ids': {'head': 16707, 'shoulder': 16708, 'chest': 16721, 'wrist': 16710, 'hands': 16712, 'waist': 16713, 'legs': 16709, 'feet': 16711}},
    'druid': {'name': 'Wildheart Raiment', 'nf': 'Grande tenue de Cœur-sauvage', 'ids': {'head': 16720, 'shoulder': 16718, 'chest': 16706, 'wrist': 16714, 'hands': 16717, 'waist': 16716, 'legs': 16719, 'feet': 16715}},
}
TRASH = {16735: ('Blackrock Spire', 'Blackhand Iron Guard, Bloodaxe Warmonger, Firebrand Grunt et Legionnaire, Scarshield Legionnaire, Smolderthorn Axe Thrower'),
         16736: ('Blackrock Spire, Stratholme', 'Bile Spewer, Patchwork Horror, Venom Belcher (Stratholme), Smolderthorn Berserker (Pic Rochenoire)'),
         16710: ('Scholomance, Stratholme, Blackrock Spire', 'Instructor Malicia, Scholomance Occultist, Risen Construct (Scholomance), Dark Shade, Plague Ghoul (Stratholme), Smolderthorn Shadow Hunter'),
         16713: ('Blackrock Spire', 'Blackhand Assassin, Bloodaxe Warmonger, Firebrand Grunt et Legionnaire, Scarshield Legionnaire et Quartermaster, Smolderthorn Shadow Hunter'),
         16714: ('Scholomance, Stratholme', 'Crimson Inquisitor, Shrieking et Wailing Banshee (Stratholme), Diseased Ghoul (Scholomance)'),
         16716: ('Scholomance, Stratholme, Blackrock Spire', 'The Ravenian, Scholomance Handler, Spectral Researcher et Teacher (Scholomance), Bile Spewer, Venom Belcher (Stratholme), Bloodaxe et Scarshield Raider')}
STEP = {'wrist': 1, 'hands': 2, 'waist': 2, 'shoulder': 3, 'legs': 3, 'feet': 3, 'head': 4, 'chest': 4}
BOSS_ZONE = {'General Drakkisath': 'ubrs', 'Gyth': 'ubrs', 'Pyroguard Emberseer': 'ubrs', 'Warchief Rend Blackhand': 'ubrs', 'The Beast': 'ubrs', 'Goraluk Anvilcrack': 'ubrs', "Jed Runewatcher": 'ubrs', 'Solakar Flamewreath': 'ubrs',
             'Darkmaster Gandling': 'scholo', 'Kirtonos the Herald': 'scholo', 'Ras Frostwhisper': 'scholo', 'Jandice Barov': 'scholo', 'Rattlegore': 'scholo', 'Doctor Theolen Krastinov': 'scholo', 'Lorekeeper Polkelt': 'scholo', 'Instructor Malicia': 'scholo', 'Lord Alexei Barov': 'scholo', 'Lady Illucia Barov': 'scholo', 'The Ravenian': 'scholo', 'Vectus': 'scholo',
             'Baron Rivendare': 'strat', 'Ramstein the Gorger': 'strat', 'Magistrate Barthilas': 'strat', 'Balnazzar': 'strat', 'Grand Crusader Dathrohan': 'strat', "Nerub'enkan": 'strat', 'Maleki the Pallid': 'strat', 'Baroness Anastari': 'strat', 'Archivist Galford': 'strat', 'Cannon Master Willey': 'strat', 'Timmy the Cruel': 'strat', 'Hearthsinger Forresten': 'strat', 'Postmaster Malown': 'strat', 'The Unforgiven': 'strat', 'Skul': 'strat', 'Stonespine': 'strat',
             'Highlord Omokk': 'lbrs', 'Quartermaster Zigris': 'lbrs', 'Overlord Wyrmthalak': 'lbrs', 'War Master Voone': 'lbrs', "Shadow Hunter Vosh'gajin": 'lbrs', 'Halycon': 'lbrs', 'Gizrul the Slavener': 'lbrs', 'Mother Smolderweb': 'lbrs', 'Urok Doomhowl': 'lbrs', 'Spirestone Butcher': 'lbrs', 'Bannok Grimaxe': 'lbrs', 'Burning Felguard': 'lbrs', 'Crystal Fang': 'lbrs', 'Ghok Bashguud': 'lbrs', 'Spirestone Battle Lord': 'lbrs',
             'Emperor Dagran Thaurissan': 'brd', 'General Angerforge': 'brd', 'Golem Lord Argelmach': 'brd', 'Lord Incendius': 'brd', 'Fineous Darkvire': 'brd', 'Magmus': 'brd', 'Bael\'Gar': 'brd', 'Lord Roccor': 'brd', 'Hurley Blackbreath': 'brd', 'Plugger Spazzring': 'brd', 'Phalanx': 'brd', 'Ribbly Screwspigot': 'brd', 'Pyromancer Loregrain': 'brd', 'Warder Stilgiss': 'brd', 'Verek': 'brd', 'High Interrogator Gerstahn': 'brd', 'Houndmaster Grebmar': 'brd', 'Princess Moira Bronzebeard': 'brd', 'Ambassador Flamelash': 'brd', 'Anub\'shiah': 'brd', 'Eviscerator': 'brd', 'Gorosh the Dervish': 'brd', 'Grizzle': 'brd', 'Hedrum the Creeper': 'brd', 'Ok\'thor the Breaker': 'brd', 'Doom\'rel': 'brd', 'Panzor the Invincible': 'brd',
             'King Gordok': 'dmn', 'Guard Fengus': 'dmn', 'Guard Slip\'kik': 'dmn', 'Captain Kromcrush': 'dmn', 'Cho\'Rush the Observer': 'dmn', 'Stomper Kreeg': 'dmn', 'Guard Mol\'dar': 'dmn',
             'Immol\'thar': 'dmw', 'Prince Tortheldrin': 'dmw', 'Magister Kalendris': 'dmw', 'Tendris Warpwood': 'dmw', 'Illyanna Ravenoak': 'dmw', 'Tsu\'zee': 'dmw',
             'Alzzin the Wildshaper': 'dme', 'Hydrospawn': 'dme', 'Lethtendris': 'dme', 'Zevrim Thornhoof': 'dme', 'Pusillin': 'dme', 'Isalien': 'dme'}
SRC_TYPE = {'Stratholme': 'strat', 'Blackrock Spire: Upper': 'ubrs', 'Blackrock Spire: Lower': 'lbrs', 'Blackrock Depths': 'brd', 'Scholomance': 'scholo',
            'Dire Maul: East': 'dme', 'Dire Maul: West': 'dmw', 'Dire Maul: North': 'dmn', 'Dire Maul': 'dm', 'Blackmaw Hold': 'bmh', "Shaper's Terrace": 'shaper',
            'Alcaz Prison': 'alcaz', "Zul'Farrak": 'zf', 'Maraudon': 'mara', "The Temple of Atal'Hakkar": 'st', 'Honor Vendor': 'pvp', 'Vendor': 'vendor'}
# Raids de Forever : ces groupes marquent les pièces de raid (palier « Raid » du site).
RAID_TYPE = {'Hyjal Summit': 'hyjal', 'Barrow Deeps': 'barrow', "Onyxia's Lair": 'ony'}
NEW_GROUPS = {'dm': 'Hache-Tripes', 'eng': 'Ingénierie', 'rep': 'Réputation', 'rare': 'Monstre rare', 'vendor': 'Marchand', 'game': 'Importée du jeu'}
PROF = {'Blacksmithing': 'bs', 'Leatherworking': 'lw', 'Tailoring': 'tailor', 'Engineering': 'eng', 'Enchanting': 'ench'}
PROF_FR = {'Blacksmithing': 'Forge', 'Leatherworking': 'Travail du cuir', 'Tailoring': 'Couture', 'Engineering': 'Ingénierie', 'Enchanting': 'Enchantement'}
REP_FR = {'Honored': 'honoré', 'Revered': 'révéré', 'Exalted': 'exalté', 'Friendly': 'amical'}

def lines_of(tt):
    t = tt
    cut = t.find('<a href="/forever/item-set=')
    if cut > 0:
        k = t.rfind('<span', 0, cut); t = t[:k]
    t = re.sub(r'<table', '\n<table', t)
    t = re.sub(r'<br\s*/?>|</tr>|</div>|<div[^>]*>', '\n', t)
    t = re.sub(r'</td>\s*<th', '\t<th', t)
    t = re.sub(r'<[^>]+>', '', t)
    t = html.unescape(t).replace('’', "'")
    out = []
    for l in t.split('\n'):
        l = re.sub(r'[ ]+', ' ', l).strip()
        if l: out.append(l)
    return out

def effects(lines, fr):
    pre = ('Équiper :', 'Équipé :', 'Utiliser :', 'Chances quand vous touchez :', 'Chance de toucher :') if fr else ('Equip:', 'Use:', 'Chance on hit:')
    return [l for l in lines if l.startswith(pre)]

def cooldown(s):
    m = re.search(r'\((?:(\d+) Min)?(?:,?\s*(\d+) Sec)? Cooldown\)', s)
    if not m: return None
    return int(m.group(1) or 0) * 60 + int(m.group(2) or 0)

def use_avg(lines):
    out = collections.Counter()
    for l in lines:
        if not l.startswith('Use:'): continue
        cd = cooldown(l)
        if not cd: continue
        pats = [(r'attack power by (\d+) for (\d+) sec', 'ap'), (r'Increases your Agility by (\d+) for (\d+) sec', 'agi'), (r'Increases your Strength by (\d+) for (\d+) sec', 'str'),
                (r'Increases (?:your )?armor by (\d+) for (\d+) sec', 'arm'), (r'damage and healing done by magical spells and effects by up to (\d+) for (\d+) sec', 'sp'),
                (r'healing done by spells and effects by up to (\d+) for (\d+) sec', 'heal'), (r'critical strike by (\d+)% for (\d+) sec', 'crit'),
                (r'chance to get a critical strike.* by (\d+)% for (\d+) sec', 'crit'), (r'attack speed by (\d+)% for (\d+) sec', 'haste'),
                (r'maximum health by (\d+) for (\d+) sec', 'hp'), (r'chance to Dodge by (\d+)% for (\d+) sec', 'dodge'), (r'Block chance by (\d+)% for (\d+) sec', 'blkp'), (r'Critical Strike chance against them by (\d+)% for (\d+) sec', 'crit'), (r'Increases (?:your )?Stamina by (\d+) for (\d+) sec', 'sta')]
        for pat, k in pats:
            m = re.search(pat, l, re.I)
            if m:
                out[k] += round(int(m.group(1)) * int(m.group(2)) / cd, 2)
                break
    return ' '.join(f'{k}{round(v, 2)}' for k, v in out.items() if v)



T05Q = {"An Earnest Proposition": 1, "Just Compensation": 2, "Anthion's Parting Words": 3, "Saving the Best for Last": 4}
groups = {}
def slug(s): return 'o_' + re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')[:24]
def source_rec(i):
    g = gear.get(i, {}); it = item(i) or {}
    src, st = g.get('source') or '', g.get('source_type') or ''
    rec = {}
    if src in T05Q: rec.update(g='t05', step=T05Q[src]); return rec
    if st in RAID_TYPE:
        rec['g'] = RAID_TYPE[st]
        if src and src.lower() != 'unknown': rec['src'] = f"Butin : {src}."
        return rec
    if st in SRC_TYPE: rec['g'] = SRC_TYPE[st]
    elif st == 'Crafted':
        rec['g'] = PROF.get(src, 'craft'); rec['src'] = f"{PROF_FR.get(src, src)}."
    elif st.startswith('Quest'):
        rec['g'] = 'quest'; rec['src'] = f"Quête « {src} »" + (f" ({g['other_stats'].get('quest_zone')})" if g.get('other_stats', {}).get('quest_zone') else '') + '.'
        if '(Horde)' in st: rec['fac'] = 'H'
        if '(Alliance)' in st: rec['fac'] = 'A'
    elif st == 'Reputation':
        m = re.match(r'(.+?) - (\w+)$', src)
        rec['g'] = 'rep'; rec['src'] = f"Réputation {m.group(1)}, rang {REP_FR.get(m.group(2), m.group(2))}." if m else f"Réputation {src}."
        if m and re.search(r'Stormpike|Silverwing|Arathor|Theramore', m.group(1)): rec['fac'] = 'A'
        if m and re.search(r'Frostwolf|Warsong|Defilers|Darkspear', m.group(1)): rec['fac'] = 'H'
    elif re.match(r'^(\d+) Tarnished Undermine Real', st):
        rec['g'] = 'pix'; rec['tur'] = int(re.match(r'^(\d+)', st).group(1))
    elif 'Rare Spawn' in st:
        rec['g'] = 'rare'; rec['src'] = f"Monstre rare {src} ({st.replace(' (Rare Spawn', '').replace(')', '').replace(', Horde', ', Horde')})."
    elif src == 'World drop' or (not st and not src):
        rec['g'] = 'world'
    elif st:
        k = slug(st); groups[k] = st; rec['g'] = k
        if src: rec['src'] = f"{src}."
    else:
        rec['g'] = 'unk'
    if 'd' in it and rec['g'] not in ('world',) and not rec.get('src'):
        pass
    if it.get('d') and it['d'][0] in BOSS_ZONE and rec['g'] in ('unk', 'world'):
        rec['g'] = BOSS_ZONE[it['d'][0]]
    if rec['g'] == 'pvp' and src: rec['src'] = f"Vendeur JcJ : {src}."
    return rec

