"""Un build JcJ par spé, d'après les guides de foreverbattlegrounds.com (WoW Forever), dans builds_pvp.json.
Usage : python3 tools/pvp_builds.py [dossier]   (pages lues dans le dossier, téléchargées si absentes ; /tmp/fbg par défaut)
Choix du build : le plus joué parmi les joueurs qui ont le plus de victoires honorables (classement Wythic cité par le guide)
quand le guide donne ce chiffre pour la spé, sinon le build de champ de bataille du guide.
Chaque talent est retrouvé par sa place dans l'arbre, le build est vérifié avec les règles du jeu, et les talents cités entre
crochets dans les résumés doivent en faire partie. Résumés et chiffres (POP) à relire quand le guide change."""
import json, os, re, sys, time, urllib.request
from bs4 import BeautifulSoup
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from talent_builds import valid, REPO
DIR = sys.argv[1] if len(sys.argv) > 1 else '/tmp/fbg'
SITE = 'https://foreverbattlegrounds.com/classes/'
MONTH = {'November': 11, 'December': 12, 'January': 1, 'February': 2, 'March': 3}
# spé du site -> (page, build, résumé). Choc sacré : le guide n'a pas de build pour cette spé.
PICK = {
 'bal': ('druid/balance', 'build-crits', "Gros critiques de Feu stellaire avec [Vengeance] et [Éclipse], [Prompte guérison] pour se soigner. À jouer quand l'équipe a déjà de quoi contrôler."),
 'bear': ('druid/feral-tank', 'build-bg', "Très dur à tuer : [Réaction naturelle] et [Peau épaisse]. [Impact brutal] allonge la Sonnerie, [Charge farouche] interrompt. Bon défenseur de base."),
 'cat': ('druid/feral', 'build-bg', "Passe du félin à l'ours sans perdre de ressources. [Charge farouche] et [Impact brutal] pour contrôler, [Puissance fluctuante] pour les pics de dégâts. Peut porter le drapeau."),
 'rdru': ('druid/restoration', 'build-group', "Soins sur la durée plus longs et plus forts : [Splendeur de la nature], [Don de la Nature], [Croissance sauvage]. À jouer avec un groupe qui vous protège."),
 'bm': ('hunter/beast-mastery', 'build-bg', "[Intimidation] et [Courroux bestial] pour tuer vite, [Dissuasion] et le talent [Piège] pour tenir la mêlée à distance."),
 'mm': ('hunter/marksmanship', 'build-bg', "Tire de très loin : [Tir de précision] et [Coups mortels]. [Flèche de dispersion] et [Dissuasion] quand la mêlée arrive."),
 'sv': ('hunter/survival', 'build-bg', "Immobilise tout le monde : le talent [Piège], [Contre-attaque] et pièges plus fréquents avec [Discipline de survivaliste]. Fort en défense de base."),
 'arc': ('mage/arcane', 'build-bg', "Pic de dégâts avec [Pouvoir des arcanes] et [Présence spirituelle], [Contresort amélioré] pour réduire au silence, [Bloc de glace] pour survivre."),
 'fire': ('mage/fire', 'build-scorch', "Beaucoup de dégâts avec [Brûlure améliorée] et [Puissance du feu], mais pas de Bloc de glace : restez derrière votre équipe."),
 'frost': ('mage/frost', 'build-reach', "Lance ses sorts de plus loin avec [Allonge arctique]. [Doigts de givre] et [Fracasser] pour les critiques, [Bloc de glace] et [Barrière de glace] pour survivre."),
 'hpal': ('paladin/holy', 'build-bg', "[Horion sacré] et [Vigile de Lumière] pour soigner vite, [Rempart de templier] pour encaisser, [Faveur du Gardien] pour protéger un allié plus souvent."),
 'ppal': ('paladin/protection', 'build-bg', "Tient une base seul : [Serment du bouclier], [Rempart de templier], [Credo de fer]. Gardez Fureur vertueuse active en permanence."),
 'ret': ('paladin/retribution', 'build-seals', "Sceaux et jugements plus forts avec [Sceaux améliorés] et [Courroux descellé], [Repentir] pour contrôler. Idéal avec un soigneur."),
 'disc': ('priest/discipline', 'build-healer', "Boucliers moins chers et sans attente avec [Protection de l'âme], [Pénitence] pour soigner ou frapper, [Infusion de puissance] pour les moments clés."),
 'hpri': ('priest/holy', 'build-pom', "[Prière de guérison] saute sur 5 alliés, [Lien sacré] vous soigne en soignant les autres, [Esprit de rédemption] quand vous mourez."),
 'spri': ('priest/shadow', 'build-steady', "Continue d'incanter sous les coups grâce à [Martyre] et au bouclier renforcé. [Silence] et [Cri psychique amélioré] pour contrôler."),
 'assa': ('rogue/assassination', 'build-finisher', "[Estropier] et [Scelle le destin] montent les points de combo, puis Éviscération plus forte avec [Agressivité]. Bon quand la cible survit à l'étourdissement."),
 'combat': ('rogue/combat', 'build-bg', "[Poussée d'adrénaline] et [Déluge de lames] pour les pics de dégâts. [Endurance] et [Sprint amélioré] : Sprint et Évasion reviennent plus vite."),
 'sub': ('rogue/subtlety', 'build-evis', "[Préméditation] et [Initiative] pour ouvrir fort, [Agressivité] pour l'Éviscération, [Sprint amélioré] et [Préparation] pour s'échapper."),
 'elem': ('shaman/elemental', 'build-bg', "[Maîtrise de la foudre] et [Surcharge de foudre] pour les pics de dégâts, [Lien terrestre] immobilise ceux qui approchent."),
 'enh': ('shaman/enhancement', 'build-shocks', "[Frappe-tempête] et Horions plus fréquents avec [Réverbération], [Lien terrestre] pour immobiliser. Idéal avec un soigneur."),
 'resto': ('shaman/restoration', 'build-bg', "[Remous] et [Rapidité de la nature] pour soigner dans l'instant, [Focalisation des soins] contre les interruptions, [Totem de Vague de mana] pour durer."),
 'aff': ('warlock/affliction', 'build-wrack-sacrifice', "[Calvaire] et [Siphon de vie] usent la cible, [Malédiction de fatigue] la ralentit. Sacrifiez le diablotin : +15 % de dégâts d'Ombre."),
 'demo': ('warlock/demonology', 'build-soul-link-pact', "Très résistant avec [Lien spirituel] et [Maître démonologue]. Sacrifiez le diablotin avant le combat ([Pacte démoniaque]), puis invoquez le chasseur corrompu."),
 'destro': ('warlock/destruction', 'build-conflagrate-burst', "Tue vite avec [Conflagration], [Brûlure de l'ombre] et [Incinérer]. [Peau de la fournaise] pour mieux encaisser."),
 'arms': ('warrior/arms', 'build-spear', "[Frappe transperçante] donne de la rage et fait tomber les cavaliers, [Frappe mortelle] réduit les soins, [Hurlement perçant] et [Brise-genou amélioré] ralentissent."),
 'fury': ('warrior/fury', 'build-impale', "Critiques à deux armes : [Empaler], [Blessures profondes] et [Sanguinaire]. Un seul ralentissement (Brise-genou) : comptez sur l'équipe pour contrôler."),
 'prot': ('warrior/protection', 'build-defender', "Défenseur de base : [Heurt de bouclier] et [Bourrasque] pour contrôler, [Coup de bouclier amélioré] réduit au silence, [Mur protecteur amélioré] plus souvent."),
}
# joueurs du classement qui jouent ce build (ou un proche), sur le total de la classe ; phrase du guide vérifiée à la lecture
POP = {'bal': (55, 260), 'rdru': (53, 260), 'fire': (19, 253), 'frost': (141, 253), 'ret': ('half', 267), 'spri': (162, 254), 'assa': (22, 257), 'sub': (70, 257), 'enh': (107, 272), 'arms': (190, 264), 'fury': (44, 264)}
CLS = {'druid': 'druides', 'mage': 'mages', 'paladin': 'paladins', 'priest': 'prêtres', 'rogue': 'voleurs', 'shaman': 'chamans', 'warrior': 'guerriers'}


def main():
    os.makedirs(DIR, exist_ok=True)
    TAL = dict(json.load(open(f'{REPO}/talents2.json')), shaman=json.load(open(f'{REPO}/talents.json')))
    out = {}
    for spec, (page, bid, why) in PICK.items():
        fn = f"{DIR}/{page.replace('/', '_')}.html"
        if not os.path.exists(fn):
            open(fn, 'wb').write(urllib.request.urlopen(urllib.request.Request(f'{SITE}{page}/', headers={'User-Agent': 'Mozilla/5.0 CompagnonForever'}), timeout=30).read()); time.sleep(1.5)
        soup = BeautifulSoup(open(fn, encoding='utf-8'), 'html.parser'); cls = page.split('/')[0]; T = TAL[cls]
        pos = {(x['t'], x['r'], x['c']): x for x in T['talents']}; sec = soup.find(id=bid)
        assert sec, (spec, bid, 'build introuvable')
        up = re.search(r'Updated\s+(\d+)\s+(\w+)\s+(\d{4})', soup.get_text(' ')); read = f'{up[3]}-{MONTH[up[2]]:02d}-{int(up[1]):02d}'   # date affichée par le guide
        tal = {}
        for t, tree in enumerate(sec.select('.tt__tree')):
            for x in tree.select('.tt__node'):
                r, c = map(int, re.search(r'grid-area:\s*(\d+)/(\d+)', x['style']).groups()); p = pos[(t, r - 1, c - 1)]
                assert p['m'] == int(x['title'].rsplit('/', 1)[1]), (spec, p['n'], x['title'])
                if int(x['data-r']): tal[p['id']] = int(x['data-r'])
        valid(T, tal)
        by = {x['id']: x for x in T['talents']}; pts = [sum(v for i, v in tal.items() if by[i]['t'] == t) for t in range(3)]
        assert sum(pts) == 51, (spec, pts)
        for n in re.findall(r'\[(.+?)\]', why): assert any(by[i]['n'] == n for i in tal), (spec, n, 'pas dans ce build')
        d = re.sub(r'[\[\]]', '', why); b = {'n': 'JcJ', 'en': sec.h3.get_text(), 'd': d, 'pts': pts, 'tal': tal, 'url': f'{SITE}{page}/', 'read': read, 'src': 'foreverbattlegrounds.com', 'pvp': 1}
        if spec in POP:
            a, tot = POP[spec]; txt = re.sub(r'\s+', ' ', sec.get_text(' '))
            assert re.search(rf'\b{a}\b[^.]*\b{tot}\b|\b{tot}\b[^.]*\b{a}\b', txt), (spec, 'chiffre absent du guide')
            b['pop'] = f"{'La moitié' if a == 'half' else a} des {tot} {CLS[cls]} du top des victoires honorables {'jouent' if a != 'half' else 'joue'} ce build ou un proche."
        out[spec] = [b]; print(spec, b['en'], '/'.join(map(str, pts)), read, b.get('pop', ''))
    json.dump({'src': 'foreverbattlegrounds.com', 'builds': out}, open(f'{REPO}/builds_pvp.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(len(out), 'spés')


if __name__ == '__main__':
    main()
