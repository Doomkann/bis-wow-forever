"""Builds de talents conseillés par spé, d'après les guides de classe de wowtbc.gg (WoW Forever), dans builds.json.
Usage : python3 tools/talent_builds.py   (télécharge les 28 guides dans /tmp/wtbc_guides, puis écrit builds.json)
Les builds « Leveling 1-60 » sont ignorés. Chaque talent est retrouvé par sa place (arbre, rangée, colonne) dans
talents.json (chaman) ou talents2.json, et chaque build est vérifié avec les règles de l'onglet Talents."""
import json, os, datetime, urllib.request
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = '/tmp/wtbc_guides'
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130 Safari/537.36'
TREES = {'shaman': ['Elemental', 'Enhancement', 'Restoration'], 'warrior': ['Arms', 'Fury', 'Protection'], 'rogue': ['Assassination', 'Combat', 'Subtlety'],
         'druid': ['Balance', 'Feral Combat', 'Restoration'], 'hunter': ['Beast Mastery', 'Marksmanship', 'Survival'], 'priest': ['Discipline', 'Holy', 'Shadow'],
         'paladin': ['Holy', 'Protection', 'Retribution'], 'warlock': ['Affliction', 'Demonology', 'Destruction'], 'mage': ['Arcane', 'Fire', 'Frost']}
# spé du site -> page de guide wowtbc.gg (le Choc sacré est un build du guide Vindicte)
SPEC = {'enh': 'enhancement-shaman', 'resto': 'restoration-shaman', 'elem': 'elemental-shaman', 'arms': 'arms-warrior', 'fury': 'fury-warrior', 'prot': 'protection-warrior',
        'assa': 'assassination-rogue', 'combat': 'combat-rogue', 'sub': 'subtlety-rogue', 'bal': 'balance-druid', 'cat': 'feral-dps-druid', 'bear': 'feral-tank-druid',
        'rdru': 'restoration-druid', 'bm': 'beast-mastery-hunter', 'mm': 'marksmanship-hunter', 'sv': 'survival-hunter', 'hpal': 'holy-paladin', 'ppal': 'protection-paladin',
        'ret': 'retribution-paladin', 'shock': 'retribution-paladin', 'disc': 'discipline-priest', 'hpri': 'holy-priest', 'spri': 'shadow-priest',
        'aff': 'affliction-warlock', 'demo': 'demonology-warlock', 'destro': 'destruction-warlock', 'arc': 'arcane-mage', 'fire': 'fire-mage', 'frost': 'frost-mage'}
ONLY = {'ret': lambda n: n != 'Shockadin', 'shock': lambda n: n == 'Shockadin'}
NAME_FR = {'Standard Build': 'Build de raid', 'Sinister Strike': 'Attaque pernicieuse', 'Backstab': 'Attaque sournoise', 'Smite DPS': 'Châtiment (DPS)',
           'DW Melee': 'Mêlée à deux armes', '2H Weave': 'Arme à deux mains (mêlée et tir)', 'AoE': 'Zone (AoE)', 'Unsealed Wrath': 'Courroux sans sceau',
           'Shockadin': 'Choc sacré', 'Fire Imp': 'Diablotin de feu', 'Shadow Succubus': 'Succube (Ombre)', 'Arcane Fire': 'Arcanes et Feu', 'Arcane': 'Arcanes pur',
           'Fireball': 'Boule de feu', 'Frostfire Bolt': 'Éclair de givrefeu'}
# Conseils des guides, traduits (clé : texte anglais exact de wowtbc.gg ; un texte nouveau fait échouer le script)
DESC_FR = {
    "If you don't need Improved Ghost Wolf, take an extra 2% hit from Tidal Focus.": "Si Loup fantôme amélioré ne vous sert pas, mettez ses 2 points dans Focalisation des flots (2 % de toucher en plus).",
    'The Adrenaline Rush variant is better if fights are shorter than 90 sec.': "La variante avec Poussée d'adrénaline est meilleure si les combats durent moins de 90 s.",
    "If you prefer the 30% movement speed in Cat Form from the feral tree, move the points from Nature's Focus and Improved Tranquility.": "Pour avoir les 30 % de vitesse en forme de félin (arbre Combat farouche), prenez les points de Focalisation de la nature et de Tranquillité améliorée.",
    'You can opt to play without a pet for a very small DPS loss.': 'Vous pouvez jouer sans familier pour une très légère perte de DPS.',
}
KEYS = ['bisTalentOne', 'bisTalentTwo', 'bisTalentThree', 'bisTalentFour', 'bisTalentFive']


def valid(T, tal):
    by = {x['id']: x for x in T['talents']}; tot = 0
    for x in T['talents']:
        p = tal.get(x['id'], 0)
        if not p: continue
        tot += p
        assert p <= x['m'], ('rang', x['n'])
        below = sum(tal.get(y['id'], 0) for y in T['talents'] if y['t'] == x['t'] and y['r'] < x['r'])
        assert below >= 5 * x['r'], ('rangée', x['n'])
        assert not x.get('req') or tal.get(x['req'], 0) >= by[x['req']]['m'], ('prérequis', x['n'])
    assert tot <= 51, ('total', tot)


def main():
    os.makedirs(DIR, exist_ok=True)
    TAL = dict(json.load(open(f'{REPO}/talents2.json')), shaman=json.load(open(f'{REPO}/talents.json')))
    out = {}
    for spec, slug in SPEC.items():
        fn = f'{DIR}/{slug}.json'
        if not os.path.exists(fn):
            url = f'https://wowtbc.gg/page-data/warcraftforever/class-guides/{slug}/page-data.json'
            open(fn, 'wb').write(urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': UA}), timeout=30).read())
        pc = json.load(open(fn))['result']['pageContext']
        cls = slug.split('-')[-1]; T = TAL[cls]
        pos = {(x['t'], x['r'], x['c']): x['id'] for x in T['talents']}
        desc = {b['name']: b.get('description', '') for b in pc['specData'].get('builds', [])}
        for i, name in enumerate(pc['talentBuildNames']):
            if name.startswith('Leveling') or not ONLY.get(spec, lambda n: True)(name): continue
            tal = {}
            for x in pc[KEYS[i]]:
                if x['active_ranks']:
                    tal[pos[(TREES[cls].index(x['tree']), int(x['row'][1:]) - 1, int(x['column'][1:]) - 1)]] = x['active_ranks']
            valid(T, tal)
            pts = [sum(v for k, v in tal.items() if next(y for y in T['talents'] if y['id'] == k)['t'] == t) for t in range(3)]
            d = desc.get(name, '')
            out.setdefault(spec, []).append({'n': NAME_FR[name], 'en': name, 'd': DESC_FR[d] if d else '', 'pts': pts, 'tal': tal,
                                             'url': f'https://wowtbc.gg/warcraftforever/class-guides/{slug}/'})
            print(spec, NAME_FR[name], '/'.join(map(str, pts)))
    res = {'read': datetime.date.today().isoformat(), 'src': 'wowtbc.gg', 'builds': out}
    json.dump(res, open(f'{REPO}/builds.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(sum(len(v) for v in out.values()), 'builds pour', len(out), 'spés')


if __name__ == '__main__':
    main()
