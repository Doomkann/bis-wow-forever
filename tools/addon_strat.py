"""Stratégies du site (strats.json) pour l'addon : addon/CompagnonForever/Strats.lua.
Aux conseils par rôle du site s'ajoute ce que chaque classe peut apporter, d'après les besoins notés pour chaque boss (NEED).
À relancer quand strats.json change ; un nouveau boss doit être ajouté à NEED (sinon il n'a que les conseils par rôle)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Ce que le combat demande : (besoin, à quoi ça sert ici). Tiré du texte de strats.json, rien d'autre.
NEED = {
 'chillhowl': [('frost', 'dégâts de Givre constants')],
 'khalith': [('slow', 'Khalith, en continu'), ('poison', 'Ruinous Blight, une fois le raid remonté'), ('nature', 'Ruinous Blight'), ('aoe', 'les deux araignées, quand Khalith passe sur Arrax')],
 'tangleclaw': [('burst', 'les totems (Feu, Vent, Eau, Terre) et les bulles d\'eau')],
 'well-of-sorrow': [('frost', 'Hydraulic Press sur le tank'), ('burst', 'les Corrupted Tears')],
 'amethrax': [], 'dellynar': [('defcd', 'Runic Tempest, isolé à 5 m')],
 'ravus-darlissa': [('slow', 'le joueur charmé'), ('stun', 'le joueur charmé')],
 'sonya': [('shadow', 'les intermissions'), ('burst', 'l\'Avatar of Vengeance à 25 %')],
 'umbrinoth': [('fire', 'Infernal Slash et Rain of Chaos'), ('stun', 'le Felguard et les Felhunters'), ('aoe', 'les vagues de démons')],
 'bandalar': [('magic', 'Entangling Roots, tout de suite'), ('aoe', 'les Tréants, près du boss')],
 'ancient-of-decay': [('disease', 'Mycosis, seulement dans la zone prévue')],
 'time-lost-battalion': [('magic', 'Fel Kindling ; Arcane Bloom seulement hors du raid'), ('curse', 'Curse of the Mountain'), ('poison', 'Poison Spear'), ('aoe', 'les adds, près du boss')],
 'sylvestris-dusksong': [('curse', 'Ruination, tout de suite'), ('aoe', 'les deux boss en phase 3')],
 'old-gloomlurker': [('burst', 'la Mist-Forgotten Horror')],
 'gharalis-the-abyssal': [('burst', 'Kathris, à descendre vite à 40 %')],
 'kathris': [('kick', 'Shriek, à chaque fois'), ('curse', 'Tortured Mind, en moins de 12 s'), ('fear', 'Aura of Fear'), ('stun', 'les fantômes'), ('shadow', 'Haunt et les intermissions'), ('aoe', 'les fantômes')],
 'minderel': [('poison', 'Prismatic Affliction, selon le type'), ('curse', 'Prismatic Affliction, selon le type'), ('aoe', 'les adds sur les plateformes de glace')],
 'anara': [('shadow', 'la phase 2')],
 'stillwind': [('frost', 'Chilling Blade et les pièges')],
 'council': [('kick', 'Tranquility (Mave)'), ('purge', 'Rejuvenation (Mave)'), ('tranq', 'Tiger\'s Fury (Baelin)'), ('magic', 'Moonfire, en sortant de la flaque'), ('poison', 'Mass Insect Swarm'), ('aoe', 'les tréants')],
 'wildking': [('magic', 'Dreadful Screech (peur)'), ('fear', 'Dreadful Screech'), ('poison', 'Malignancy, au plus vite'), ('burst', 'les Wild Spirits et les Silken Tomb')],
 'nythus': [('nature', 'Rootbound Agony et Breath of Decay'), ('burst', 'les Crushing Brambles, puis Nythus pendant Dreamless Waking')],
 'onyxia': [('fear', 'Bellowing Roar en phase 3'), ('aoe', 'les dragonnets en phase 2')],
}
# Outils habituels de chaque classe (noms français du jeu)
HAVE = {
 'magic': ('dissipez', {'PRIEST': 'Dissipation de la magie', 'PALADIN': 'Épuration', 'WARLOCK': 'Dévorer la magie (chasseur corrompu)'}),
 'poison': ('retirez le poison de', {'DRUID': 'Abolir le poison', 'PALADIN': 'Purification ou Épuration', 'SHAMAN': 'Guérison du poison ou Totem de purification du poison'}),
 'disease': ('retirez la maladie', {'PRIEST': 'Abolir maladie', 'PALADIN': 'Purification ou Épuration', 'SHAMAN': 'Guérison des maladies'}),
 'curse': ('retirez la malédiction', {'MAGE': 'Délivrance de la malédiction mineure', 'DRUID': 'Délivrance de la malédiction'}),
 'kick': ('interrompez', {'ROGUE': 'Coup de pied', 'WARRIOR': 'Volée de coups ou Coup de bouclier', 'MAGE': 'Contresort', 'SHAMAN': 'Horion de terre', 'WARLOCK': 'Verrou magique (chasseur corrompu)', 'PRIEST': '@spri:Silence'}),
 'purge': ('purgez', {'PRIEST': 'Dissipation de la magie sur le boss', 'SHAMAN': 'Expiation', 'WARLOCK': 'Dévorer la magie (chasseur corrompu)'}),
 'tranq': ('retirez', {'HUNTER': 'Tir tranquillisant'}),
 'slow': ('ralentissez', {'WARRIOR': 'Brise-genou', 'ROGUE': 'Poison affaiblissant', 'HUNTER': 'Trait de choc', 'MAGE': 'Éclair de givre', 'SHAMAN': 'Horion de givre ou Totem de lien terrestre'}),
 'stun': ('étourdissez', {'ROGUE': 'Aiguillon perfide', 'PALADIN': 'Marteau de la justice', 'DRUID': '@bear,cat:Sonner', 'WARRIOR': '@prot:Bourrasque', 'HUNTER': '@bm:Intimidation'}),
 'fear': ('contre la peur de', {'SHAMAN': 'Totem de séisme', 'PRIEST': 'Gardien de peur sur le tank, si vous l\'avez', 'WARRIOR': 'Rage de berserker'}),
 'nature': ('contre', {'SHAMAN': 'Totem de résistance à la Nature', 'HUNTER': 'Aspect de la nature'}),
 'frost': ('contre', {'SHAMAN': 'Totem de résistance au Givre', 'PALADIN': 'Aura de résistance au Givre'}),
 'shadow': ('contre', {'PRIEST': 'Protection contre l\'Ombre', 'PALADIN': 'Aura de résistance à l\'Ombre'}),
 'fire': ('contre', {'SHAMAN': 'Totem de résistance au Feu', 'PALADIN': 'Aura de résistance au Feu'}),
 'aoe': ('dégâts de zone sur', {'MAGE': '*Blizzard', 'WARLOCK': '*Pluie de feu', 'HUNTER': '*Salve et Flèches multiples', 'SHAMAN': '@enh,elem:Chaîne d\'éclairs et totems de feu', 'WARRIOR': '*Tourbillon, Enchaînement et Coup de tonnerre', 'ROGUE': '*Déluge de lames', 'PALADIN': '*Consécration', 'DRUID': '@bal:Ouragan', 'PRIEST': None}),
}
ROLE = {'enh': 'dps', 'elem': 'dps', 'resto': 'heal', 'arms': 'dps', 'fury': 'dps', 'prot': 'tank', 'assa': 'dps', 'combat': 'dps', 'sub': 'dps', 'bal': 'dps', 'cat': 'dps', 'bear': 'tank', 'rdru': 'heal', 'bm': 'dps', 'mm': 'dps', 'sv': 'dps',
        'hpal': 'heal', 'ppal': 'tank', 'ret': 'dps', 'shock': 'heal', 'disc': 'heal', 'hpri': 'heal', 'spri': 'dps', 'aff': 'dps', 'demo': 'dps', 'destro': 'dps', 'arc': 'dps', 'fire': 'dps', 'frost': 'dps'}
SPEC = {'SHAMAN': ['enh', 'resto', 'elem'], 'WARRIOR': ['arms', 'fury', 'prot'], 'ROGUE': ['assa', 'combat', 'sub'], 'DRUID': ['bal', 'cat', 'bear', 'rdru'], 'HUNTER': ['bm', 'mm', 'sv'], 'PALADIN': ['hpal', 'ppal', 'ret', 'shock'],
        'PRIEST': ['disc', 'hpri', 'spri'], 'WARLOCK': ['aff', 'demo', 'destro'], 'MAGE': ['arc', 'fire', 'frost']}
MELEE = ['enh', 'arms', 'fury', 'assa', 'combat', 'sub', 'cat', 'ret']; RANGED = ['elem', 'bal', 'bm', 'mm', 'sv', 'spri', 'aff', 'demo', 'destro', 'arc', 'fire', 'frost']
MANA_DPS = [s for s in RANGED] + ['ret', 'enh']
# Conseils propres à une spé, quand strats.json en donne
OWN = {
 'tangleclaw': [(['spri', 'aff'], 'Les totems sont immunisés à vos dégâts sur la durée : gardez des sorts directs pour eux.')],
 'ravus-darlissa': [(MELEE, 'Un mêlée reste derrière chaque boss pour attirer Primal Attraction : demandez si c\'est vous.')],
 'bandalar': [(MELEE, 'Thorns Aura vous renvoie des dégâts à chaque coup : surveillez votre vie.')],
 'sylvestris-dusksong': [(['bal', 'arc', 'fire', 'frost'], 'Vous êtes assigné à Ruination : répartissez-vous avec les autres mages et druides Équilibre.'), (MELEE, 'Mêlée en deux groupes, de chaque côté du boss.')],
 'time-lost-battalion': [(['spri', 'aff'], 'Posez vos dégâts sur la durée sur plusieurs cibles, c\'est votre combat.')],
 'old-gloomlurker': [(RANGED, 'C\'est vous qui cherchez la Horror dans la brume.')],
 'anara': [(MANA_DPS, 'Arrêtez de taper pendant Bulwark : le bouclier draine votre mana.')],
 'council': [(['demo', 'aff', 'destro'], 'Un Démoniste très endurant peut tanker Lady Starsong, loin du raid.'), (['ppal'], 'Votre place : Sendariel, en ramassant aussi les tréants.')],
 'wildking': [(RANGED, 'Priorité aux Wild Spirits dès 65 %.'), (MELEE, 'Frappez la boss et les esprits qui passent à côté.'), (['enh', 'resto', 'elem'], 'Un Totem de glèbe (Grounding Totem) peut absorber Chain Lightning.')],
 'nythus': [(RANGED, 'Deux distances dédiées restent au centre pour Emerald Lightning : demandez si c\'est vous. Sinon, à plus de 12 m d\'elles.')],
 'onyxia': [(['bm', 'mm', 'sv'], 'Marque du chasseur aide à suivre Onyxia en vol.'), (RANGED, 'Phase 2 : vous tapez Onyxia, pas les dragonnets.'), (MELEE, 'Phase 2 : dragonnets et gardes.'), (['fire', 'destro'], 'Selon Warcraft Tavern, Onyxia n\'est plus immunisée au Feu dans Forever (à vérifier en jeu).')],
 'well-of-sorrow': [(['resto', 'rdru', 'hpal', 'shock', 'disc', 'hpri'], 'Sous Power Overwhelming, lancez vos gros soins sans compter.')],
}
# la police du jeu n'a pas ces caractères
FIX = str.maketrans({'–': '-', '—': '-', '−': '-', '…': '...', '→': '>', '’': "'", '≥': 'au moins ', '\u00a0': ' ', '\u202f': ' '})
def q(s): return '"' + s.translate(FIX).replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'
def tips(boss, spec, cls):
    out = []
    for who, t in OWN.get(boss, []):
        if spec in who: out.append(t)
    for need, what in NEED.get(boss, []):
        if need in ('burst', 'defcd'):
            if ROLE[spec] == 'dps' and need == 'burst': out.append('Cibles prioritaires : ' + what + '.')
            continue
        verb, have = HAVE[need]; h = have.get(cls)
        if not h: continue
        if h[0] == '@':
            sp, h = h[1:].split(':', 1)
            if spec not in sp.split(','): continue
        if need == 'aoe' and boss == 'onyxia' and spec in RANGED: continue   # eux restent sur Onyxia
        if h[0] == '*':
            h = h[1:]
            if ROLE[spec] == 'heal': continue
        out.append(f'{h} : {verb} {what}.')
    return out
if __name__ == '__main__':
    d = json.load(open(ROOT + '/strats.json', encoding='utf-8')); L = []; miss = []
    pool, ix = [], {}
    def ref(t):
        if t not in ix: ix[t] = len(pool) + 1; pool.append(t)
        return ix[t]
    for R in d['raids']:
        for b in R['b']:
            if b['id'] not in NEED: miss.append(b['id'])
            sp = []
            for cls, specs in SPEC.items():
                for s in specs:
                    t = tips(b['id'], s, cls)
                    if t: sp.append(f'{s}={{{",".join(str(ref(x)) for x in t)}}}')
            ph = ','.join('{' + q(p['n']) + ',{' + ','.join(q(x) for x in p['b']) + '}}' for p in b['phases'])
            ab = ','.join('{' + q(n) + ',' + q(t) + '}' for n, t in b['abil'])
            L.append(f'[{q(b["id"])}]={{s={q(b["sum"])},sure={q(b["sure"])},tank={q(b["roles"]["tank"])},heal={q(b["roles"]["heal"])},dps={q(b["roles"]["dps"])},ph={{{ph}}},ab={{{ab}}},sp={{{",".join(sp)}}}}}')
    out = f'-- Généré par tools/addon_strat.py à partir de strats.json (relevé le {d["read"]}). Ne pas modifier à la main.\nCompagnonForeverStrats = {{ read = {q(d["read"])}, tips = {{{",".join(q(x) for x in pool)}}},\nb = {{\n' + ',\n'.join(L) + '\n} }\n'
    open(ROOT + '/addon/CompagnonForever/Strats.lua', 'w', encoding='utf-8').write(out)
    print(len(L), 'boss,', len(pool), 'conseils de classe,', len(out) // 1024, 'Ko', '· SANS BESOINS NOTÉS : ' + ', '.join(miss) if miss else '')
    if os.environ.get('VOIR'):
        for boss in ('kathris', 'council', 'khalith'):
            for cls, s in (('DRUID', 'rdru'), ('MAGE', 'fire'), ('WARRIOR', 'prot'), ('SHAMAN', 'enh')): print(boss, s, tips(boss, s, cls))
        vide = [(b, s) for b in NEED for c, ss in SPEC.items() for s in ss if not tips(b, s, c)]; print('couples boss/spé sans conseil de classe :', len(vide), 'sur', len(NEED) * 29)
