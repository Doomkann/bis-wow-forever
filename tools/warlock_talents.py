"""Talents du démoniste (WoW Forever) en français, d'après le calculateur de wowtbc.gg, et planche d'icônes talents-warlock.webp.
Usage : python3 tools/warlock_talents.py [page-data.json]
(page : https://wowtbc.gg/page-data/warcraftforever/talent-calculator/warlock/page-data.json)
Chaque modèle reprend les nombres du texte anglais dans l'ordre : {0}, {1}, ... ; un talent à un rang garde son texte tel quel."""
import json, re, os, sys, urllib.request
from PIL import Image
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else '/tmp/wtbc_tal_warlock.json'
data = json.load(open(SRC))['result']['pageContext']['talentData']

FR = {
  1: ('Connexion améliorée', "Augmente de {0} % le mana rendu par votre sort Connexion."),
  2: ('Suppression', "Augmente de {0} % vos chances de toucher et réduit de {1} % toute la menace que vous générez."),
  3: ('Corruption améliorée', "Réduit de {0} s le temps d'incantation de votre sort Corruption et augmente ses dégâts de {1} %."),
  4: ('Allonge sinistre', "Augmente de {0} % la portée de vos sorts d'Affliction."),
  5: ('Moisson d\'âmes', "Tuer une cible non négligeable affectée par votre Drain d'âme augmente de {0} % votre régénération de mana pendant {1} s, et {2} % de la régénération normale continue pendant l'incantation."),
  6: ('Drains améliorés', "Augmente de {0} % la vie drainée, les dégâts infligés ou le mana drainé par vos sorts Drain de vie, Drain d'âme et Drain de mana."),
  7: ('Fléau d\'agonie amélioré', "Augmente de {0} % les dégâts de votre Fléau d'agonie."),
  8: ('Gangreconcentration', "Donne à vos sorts Drain de vie, Drain de mana, Drain d'âme et Supplice {0} % de chances de ne pas perdre de temps d'incantation quand vous subissez des dégâts."),
  9: ('Malédiction amplifiée', "Augmente de 50 % l'effet de votre prochaine Malédiction de faiblesse ou de votre prochain Fléau d'agonie, ou de 20 % celui de votre prochaine Malédiction d'épuisement. Dure 30 s. Instantané, 3 min de recharge."),
  10: ('Pandémie', "Augmente de {0} % le bonus de dégâts des coups critiques de vos sorts Corruption, Fléau d'agonie, Fléau funeste, Drain d'âme, Drain de vie, Siphon de vie et Supplice."),
  11: ('Malveillance', "Augmente de {0} % les chances de coup critique de vos sorts d'Ombre."),
  12: ('Crépuscule', "Donne à vos sorts Corruption, Drain d'âme, Drain de vie et Supplice {0} % de chances de vous faire entrer en Transe de l'ombre quand ils infligent des dégâts. La Transe de l'ombre réduit de {1} % le temps d'incantation de votre prochain Trait de l'ombre."),
  13: ('Malédiction d\'épuisement', "Réduit de 30 % la vitesse de déplacement de la cible pendant 12 s. Un seul sort de malédiction par démoniste peut être actif sur une même cible. Instantané, 30 m, 8 % du mana de base."),
  14: ('Siphon de vie', "Transfère 11 points de vie de la cible au lanceur de sorts toutes les 3 s. Dure 30 s. Instantané, 30 m, 150 points de mana."),
  15: ('Siphon d\'âme', "Augmente de {0} % les dégâts ou la vie drainée par vos sorts Drain de vie, Drain d'âme et Supplice pour chacun de vos effets Corruption, Siphon de vie et Fléau d'agonie actifs sur la cible, jusqu'à {1} % au maximum."),
  16: ('Maîtrise de l\'ombre', "Augmente de {0} % les dégâts infligés ou la vie drainée par vos sorts d'Ombre."),
  17: ('Supplice', "Déchire la cible de l'intérieur pendant 6 s et lui inflige 25,2 points de dégâts d'Ombre toutes les secondes. Pendant la canalisation, vos effets Siphon de vie, Corruption et Fléau d'agonie sur la cible infligent leurs dégâts périodiques 100 % plus vite. Canalisé, 30 m, 200 points de mana."),
  18: ('Captation de vie améliorée', "Augmente de {0} % la vie transférée par votre sort Captation de vie, réduit de {1} % son coût en vie et de {2} % la menace qu'il génère. Captation de vie peut être utilisée quelle que soit la vie de votre démon."),
  19: ('Diablotin amélioré', "Augmente de {0} % les dégâts de l'Éclair de feu de votre diablotin et de {1} % l'effet de son Bouclier de feu."),
  20: ('Étreinte démoniaque', "Augmente de {0} % votre Endurance totale."),
  21: ('Puissance impie', "Augmente de {0} % tous les dégâts infligés par votre diablotin, votre marcheur du Vide, votre succube, votre incube et votre chasseur corrompu."),
  22: ('Égide démoniaque', "Augmente de {0} % l'efficacité de vos sorts Peau de démon et Armure démoniaque."),
  23: ('Marcheur du Vide amélioré', "Augmente de {0} % l'efficacité des sorts Tourment, Consumer les ombres, Sacrifice et Souffrance de votre marcheur du Vide."),
  24: ('Gangrevitalité', "Augmente de {0} % la vie et le mana maximum de votre diablotin, marcheur du Vide, succube, incube et chasseur corrompu, et de {1} % votre mana maximum."),
  25: ('Énergies démoniaques', "Vous soignez votre familier à hauteur de {0} % de tous les dégâts de sorts que vous infligez. Quand Connexion vous rend du mana, votre démon en reçoit {1} %."),
  26: ('Sayaad amélioré', "Augmente de {0} % l'effet des sorts Fouet de la douleur et Baiser apaisant de votre succube et de votre incube, et de {1} % la durée de leurs sorts Séduction et Invisibilité inférieure."),
  27: ('Sacrifice démoniaque', "Sacrifie le démon invoqué pour renforcer l'aspect opposé de votre puissance ; l'effet dure 2 h et cesse si un démon est invoqué. Diablotin : dégâts d'Ombre augmentés de 15 %. Marcheur du Vide : rend 2 % de votre mana total toutes les 4 s. Succube ou incube : dégâts de Feu augmentés de 15 %. Chasseur corrompu : rend 3 % de votre vie totale toutes les 4 s. Instantané."),
  28: ('Maître invocateur', "Réduit de {0} s le temps d'incantation des sorts d'invocation du diablotin, du marcheur du Vide, de la succube, de l'incube et du chasseur corrompu, et de {1} % leur coût en mana."),
  29: ('Décimation', "Réduit de {0} % le temps de recharge de votre sort Feu de l'âme. Quand vous lancez Trait de l'ombre ou Douleur brûlante sur un ennemi à moins de {1} % de vie, il subit {2} % de dégâts en plus, et pendant {3} s votre Feu de l'âme a un temps d'incantation réduit de {4} % et ne coûte pas de fragment d'âme."),
  30: ('Domination gangrenée', "Réduit de 5,5 s le temps d'incantation et de 50 % le coût en mana de votre prochaine invocation de diablotin, marcheur du Vide, succube, incube ou chasseur corrompu. Instantané, 5 min de recharge."),
  31: ('Marque démoniaque', "Votre Douleur brûlante génère {0} % de menace en moins et marque la cible pendant {1} s. Les {2} prochaines attaques de votre familier contre elle infligent des dégâts de Feu ou d'Ombre en plus, selon le familier ; les dégâts d'Ombre génèrent beaucoup de menace."),
  32: ('Chasseur corrompu amélioré', "Augmente de {0} % la réduction de puissance d'attaque du Sang corrompu de votre chasseur corrompu, les soins de son Dévorer la magie et le niveau de détection de sa Paranoïa, et réduit de {1} s le temps de recharge de son Verrou magique."),
  33: ('Lien spirituel', "Tant qu'il est actif, 30 % des dégâts subis par le lanceur de sorts sont subis à sa place par son diablotin, marcheur du Vide, succube, incube ou chasseur corrompu. Le démon et son maître infligent aussi 3 % de dégâts en plus. Dure tant que le démon est présent. Instantané, 20 % du mana de base."),
  34: ('Connaissance démoniaque', "Augmente vos dégâts des sorts et ceux de votre démon d'un montant égal à {0} % de votre niveau tant qu'un démon est invoqué."),
  35: ('Maître démonologue', "Donne au démoniste et au démon invoqué un effet tant que le démon est présent. Diablotin : dégâts de Feu augmentés de {0} %. Marcheur du Vide : dégâts physiques subis réduits de {1} %. Succube ou incube : dégâts d'Ombre augmentés de {2} %. Chasseur corrompu : dégâts magiques subis réduits de {3} %."),
  36: ('Pacte démoniaque', "Votre Sacrifice démoniaque n'est plus annulé quand vous invoquez un autre démon. Invoquer à nouveau le démon sacrifié annule toujours l'effet."),
  37: ('Allonge destructrice', "Augmente de {0} % la portée de vos sorts de Destruction."),
  38: ('Trait de l\'ombre amélioré', "Les coups critiques de votre Trait de l'ombre augmentent de {0} % les dégâts d'Ombre que la cible subit de vos attaques pendant {1} s."),
  39: ('Fléau', "Réduit de {0} s le temps d'incantation de vos sorts Trait de l'ombre, Immolation et Incinérer, et de {1} s celui de votre Feu de l'âme."),
  40: ('Peau en fusion', "Réduit de {0} % tous les dégâts subis."),
  41: ('Cataclysme', "Réduit de {0} % le coût en mana de vos sorts de Destruction."),
  42: ('Conséquences', "Augmente de {0} % les dégâts initiaux de votre Immolation, et votre Conflagration a {1} % de chances d'hébéter la cible, ce qui réduit sa vitesse de déplacement de {2} % pendant {3} s."),
  43: ('Ruine', "Augmente de {0} % le bonus de dégâts des coups critiques de vos sorts de Destruction."),
  44: ('Brûlure de l\'ombre', "Frappe instantanément la cible et lui inflige 66 points de dégâts d'Ombre. Si une cible non négligeable meurt dans les 8 s, vous gagnez un fragment d'âme. Instantané, 30 m, 105 points de mana, 15 s de recharge ; nécessite un fragment d'âme."),
  45: ('Intensité', "Donne à vos sorts de Destruction {0} % de chances de ne pas perdre de temps d'incantation quand vous subissez des dégâts."),
  46: ('Flammes atroces', "Augmente de {0} % les chances de coup critique de votre sort Douleur brûlante et de {1} % les dégâts de tous vos sorts de Destruction."),
  47: ('Conflagration', "Embrase une cible déjà affectée par votre Immolation : inflige 95 points de dégâts de Feu et consume l'Immolation. Instantané, 30 m, 100 points de mana, 10 s de recharge."),
  48: ('Pyroclasme', "Donne à votre Feu de l'âme {0} % de chances d'étourdir la cible pendant {1} s, et à vos sorts Pluie de feu et Flammes infernales {2} % de chances sur leur durée d'étourdir les cibles touchées pendant {3} s."),
  49: ('Fléau de chaos', "Maudit la cible pendant 5 min : 15 % de tous les dégâts que le démoniste inflige à d'autres cibles lui sont aussi infligés. Une seule cible à la fois, et un seul fléau par démoniste sur une même cible. Instantané, 30 m, 5 % du mana de base."),
  50: ('Feu et soufre', "Augmente de {0} % les chances de coup critique de votre sort Conflagration."),
  51: ('Ombre et flammes', "Toucher un ennemi avec Conflagration augmente de {0} % tous vos dégâts d'Ombre pendant {1} s, et le toucher avec Brûlure de l'ombre augmente de {2} % tous vos dégâts de Feu pendant {3} s. De plus, Conflagration a {4} % de chances de ne pas consumer l'Immolation, et Brûlure de l'ombre {5} % de chances de vous rendre aussitôt un fragment d'âme."),
  52: ('Incinérer', "Inflige 97 points de dégâts de Feu à la cible, et 25 % de plus si elle est affectée par votre Immolation. Incantation 2,5 s, 30 m, 205 points de mana."),
}
TREES = {'Affliction': 0, 'Demonology': 1, 'Destruction': 2}
NUM = re.compile(r'\d+(?:\.\d+)?')
fr_num = lambda s: s.replace('.', ',')
out, icons = [], []
for x in data:
    i = int(x['id']); name, tpl = FR[i]
    ranks = int(x['total_ranks'])
    if 'value' in x and ranks > 1:
        ds = []
        for v in x['value']:
            nums = [fr_num(n) for n in NUM.findall(v)]
            need = len(set(re.findall(r'\{(\d+)\}', tpl)))
            assert need == len(nums), (i, need, nums)
            ds.append(tpl.format(*nums))
    elif 'value' in x:
        nums = [fr_num(n) for n in NUM.findall(x['value'][0])]
        ds = [tpl.format(*nums) if '{' in tpl else tpl]
    else:
        ds = [tpl]
    r = {'t': TREES[x['tree']], 'r': int(x['row'][1:]) - 1, 'c': int(x['column'][1:]) - 1, 'm': ranks, 'id': i, 'n': name, 'd1': ds[0], 'dm': ds[-1], 'ds': ds, 'ic': len(icons)}
    if x.get('pre_req'): r['req'] = int(x['pre_req'])
    if i == 2: r['hit'] = [float(k) for k in range(1, ranks + 1)]  # Suppression : +1 % de toucher par rang
    icons.append(x['icon']); out.append(r)
# icônes des arbres, à la suite des talents
tree_icons = ['spell_shadow_deathcoil', 'spell_shadow_metamorphosis', 'spell_shadow_rainoffire']
first_tree_icon = len(icons); icons += tree_icons
CACHE = os.environ.get('ICON_CACHE', '/tmp/icons'); os.makedirs(CACHE, exist_ok=True)
COLS, CELL = 10, 32
sheet = Image.new('RGB', (COLS * CELL, ((len(icons) + COLS - 1) // COLS) * CELL), (11, 14, 19))
for k, n in enumerate(icons):
    fn = f'{CACHE}/{n}.jpg'
    if not (os.path.exists(fn) and os.path.getsize(fn) > 200):
        open(fn, 'wb').write(urllib.request.urlopen(urllib.request.Request(f'https://wow.zamimg.com/images/wow/icons/medium/{n}.jpg', headers={'User-Agent': 'Mozilla/5.0'}), timeout=25).read())
    sheet.paste(Image.open(fn).convert('RGB').resize((CELL, CELL), Image.LANCZOS), ((k % COLS) * CELL, (k // COLS) * CELL))
sheet.save(f'{REPO}/talents-warlock.webp', 'WEBP', quality=88, method=6)
t2 = json.load(open(f'{REPO}/talents2.json'))
t2['warlock'] = {'trees': ['Affliction', 'Démonologie', 'Destruction'], 'icons': [first_tree_icon, first_tree_icon + 1, first_tree_icon + 2], 'talents': out, 'sheet': 'talents-warlock.webp'}
json.dump(t2, open(f'{REPO}/talents2.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print(len(out), 'talents ;', 'icônes', len(icons), '; planche', sheet.size)
