# Œufs du Marais (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def lily_snail():
    # Escargot nénuphar : l'œuf est sa coquille, une feuille de nénuphar verte roulée ; sur chaque flanc une
    # spirale peinte et l'encoche en V ; devant, son visage sable qui dépasse en bas
    # (joues roses, sourire), deux yeux sur tiges en haut, une fleur de lotus rose au sommet, la tige de la
    # feuille qui boucle derrière
    side_y, side_z = 1.0, 9.0  # centre de la spirale sur les flancs (rang j, couche k)

    def flank(angle, h):
        # Place sur le flanc : (avant-arrière, hauteur) en briques depuis le centre de la spirale ; None hors des flancs
        if not 48 < abs(angle) < 132 or not 0 < h < 0.97:
            return None
        t = math.radians(angle)
        return -math.cos(t) * radius(h) - side_y, h * LAYERS - side_z  # noqa: F821

    smile = decal(mirror(["..k", "kk."]), -3, 5, {"k": "ink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        if h < 0.1:
            return "skin"
        hit = seen(smile, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(angle, h, 30, 0.3, 0.17):  # noqa: F821
            return "blush" if oval(abs(angle) - 19, h, 6, 0.3, 0.04) else "skin"  # noqa: F821
        if curl(angle, h):
            return "leafDark"
        at = flank(angle, h)
        if at:
            u, v = at
            d = math.hypot(u, v)
            phi = math.degrees(math.atan2(v, u)) % 360
            if d > 4.2 and abs(phi - 250) < 9:
                return "leafDark"  # encoche
        return "leaf"

    def curl(angle, h):
        # Spirale : un tour et demi du centre du flanc vers l'extérieur
        at = flank(angle, h)
        if not at:
            return False
        u, v = at
        d = math.hypot(u, v)
        phi = math.atan2(v, u)
        for turn in range(2):
            target = 0.8 + (((phi - math.radians(80)) % (2 * math.pi)) + turn * 2 * math.pi) / (3 * math.pi) * 3.4
            if target <= 4.6 and abs(d - target) < 0.6:
                return True
        return d < 0.9

    # Yeux sur tiges, en haut devant, qui regardent devant
    eyes = both({  # noqa: F821
        **blocks(("skin", (3, 3), (-5, -4), (16, 19))),  # noqa: F821
        **ball((3.5, -5.0, 21.0), 1.9, "skinLight"),  # noqa: F821
        **blocks(("ink", (3, 4), (-7, -7), (20, 21)), ("skinLight", (3, 3), (-8, -8), (21, 21))),  # noqa: F821
    })
    # Fleur de lotus au sommet : six grands pétales qui s'ouvrent vers l'extérieur en montant (pointe claire),
    # trois plus petits et plus droits au milieu, cœur jaune
    flower = {}
    for ring, (count, off, path) in enumerate(((6, 30, ((1.6, 19), (2.4, 20), (3.1, 21), (3.6, 22))), (3, 0, ((0.9, 20), (1.3, 21), (1.6, 22))))):
        for n in range(count):
            t = math.radians(n * 360 / count + off)
            dx, dy = math.sin(t), -math.cos(t)
            for m, (r, k) in enumerate(path):
                role = "petalTip" if m == len(path) - 1 or ring else "petal"
                for w in (-0.6, 0.6):
                    x, y = dx * r - dy * w, 1.0 + dy * r + dx * w
                    flower[(math.floor(x), math.floor(y), k)] = role
    flower.update(ball((0, 1.0, 20.0), 1.3, "heart"))  # noqa: F821
    # Tige de la feuille qui boucle derrière
    stem = blocks(("leafDark", (-1, 0), (9, 10), (8, 12)), ("leafDark", (-1, 0), (11, 11), (11, 14)), ("leafDark", (-1, 0), (9, 10), (14, 15)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans) : bord, encoche et tige en vert foncé
        "leaf": "#5DAE4C", "leafDark": "#2F7232",
        "skin": "#E9C9A1", "skinLight": "#F7E2C4", "blush": "#FF9DB0", "ink": "#0B0E1A",
        "petal": "#FF8CBF", "petalTip": "#FFC6DF", "heart": "#FFE15A",
    }
    return egg("LilySnail", colors, paint, {**eyes, **flower, **stem})  # noqa: F821


def beaver():
    # Castor : boule brune, poitrail clair, museau crème, truffe sombre et deux grandes dents orange ; petites
    # oreilles rondes ; la branche de saule en travers de la gueule, feuilles qui pendent aux deux bouts ; la
    # queue plate en pagaie, à écailles, qui dépasse derrière en bas
    eyes = decal(mirror(["..kk", "..kk"]), -4, 14, {"k": "ink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(eyes, i, j, k)  # noqa: F821
        if hit:
            return hit
        if h < 0.08:
            return "furDark"
        return "belly" if oval(angle, h, 38, 0.3, 0.2) else "fur"  # noqa: F821

    muzzle = {
        **stamp([".mmmm.", "mmmmmm", "mmmmmm", ".mmmm."], -3, 12, {"m": "muzzle"}),  # noqa: F821
        **stamp(["nn"], -1, 12, {"n": "ink"}, 2),  # noqa: F821
        **stamp(["tt", "tt"], -1, 8, {"t": "tooth"}, 2),  # noqa: F821
    }
    ears = both({**ball((6, -1, 17), 1.6, "fur"), **blocks(("furDark", (6, 6), (-3, -3), (16, 17)))})  # noqa: F821
    # Branche en travers, devant la bouche, qui dépasse des deux côtés ; feuilles fines qui pendent
    branch = blocks(("bark", (-9, 8), (-11, -10), (10, 10)), ("bark", (7, 7), (-11, -11), (11, 12)))  # noqa: F821
    for i, top, size in ((-9, 9, 3), (-7, 9, 2), (8, 9, 2), (7, 12, 2)):
        branch.update(blocks(("leaf", (i, i), (-11, -11), (top - size, top))))  # noqa: F821
    # Queue en pagaie derrière, en bas, écailles en damier sur le dessus
    tail = {}
    for i in range(-3, 3):
        for j in range(8, 14):
            tail[(i, j, 1)] = "tail"
            tail[(i, j, 2)] = "scale" if (i + j) % 2 == 0 else "tail"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#8A5A3A", "furDark": "#5E3B26", "belly": "#C9A27A", "muzzle": "#E2C7A2", "ink": "#2B1E1A",
        "tooth": "#FF9A2E", "tail": "#4A3C40", "scale": "#2F262A", "bark": "#7A5A3A", "leaf": "#7FA05A",
    }
    return egg("Beaver", colors, paint, {**muzzle, **ears, **branch, **tail})  # noqa: F821


def giant_dragonfly():
    # Libellule géante : œuf vert jade, bas bleu cerclé d'anneaux comme son abdomen, visage clair (sourire, joues
    # roses) ; deux gros yeux à facettes bleu lagon en haut devant, pupille encre ; deux antennes ; sur chaque flanc
    # deux ailes de verre qui montent en escalier, bord d'attaque lumineux ; le bout de l'abdomen dépasse derrière
    smile = decal(mirror(["..k", "kk."]), -3, 8, {"k": "ink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(smile, i, j, k)  # noqa: F821
        if hit:
            return hit
        if h < 0.3:
            return "ink" if k in (2, 5) else "blue"
        if oval(angle, h, 34, 0.43, 0.15):  # noqa: F821
            return "blush" if oval(abs(angle) - 22, h, 6, 0.4, 0.04) else "jadeLight"  # noqa: F821
        return "jade"

    eyes = both({  # noqa: F821
        **ball((3.5, -7.2, 13.0), 2.6, "lens"),  # noqa: F821
        **blocks(("ink", (3, 4), (-10, -10), (12, 14))),  # noqa: F821
        **blocks(("ink", (1, 1), (-4, -4), (18, 20)), ("ink", (2, 2), (-5, -5), (20, 21))),  # noqa: F821
    })
    eyes.update(blocks(("white", (3, 3), (-10, -10), (14, 14)), ("white", (-5, -5), (-10, -10), (14, 14))))  # noqa: F821
    # Ailes en escalier sur les flancs : la paire avant (bord lumineux devant), la paire arrière (bord derrière)
    wings = {}
    for j0, lead in ((-4, -4), (1, 2)):
        for n in range(6):
            for k in range(11 + n // 2, 12 + (n + 1) // 2):
                for j in (j0, j0 + 1):
                    wings[(8 + n, j, k)] = "glow" if j == lead else "wing"
    wings = both(wings)  # noqa: F821
    # Bout de l'abdomen qui dépasse derrière, en bas
    tail = blocks(("blue", (-1, 0), (8, 11), (3, 4)), ("ink", (-1, 0), (9, 9), (3, 4)), ("ink", (-1, 0), (11, 11), (3, 4)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jade": "#2FBF71", "jadeLight": "#8BE3A8", "lens": "#27B3D6", "ink": "#0B0E1A", "white": "#FFFFFF",
        "blue": "#2E7FE8", "blush": "#FF8FA8", "wing": "#B8EEF2", "glow": "#4FF2E6",
    }
    return egg("GiantDragonfly", colors, paint, {**eyes, **wings, **tail})  # noqa: F821


def grey_heron():
    # Héron cendré : œuf blanc au bas gris cendré ; deux yeux encre au reflet du même côté, un bandeau noir
    # derrière chaque œil ; le long bec jaune qui pointe devant ; ailes repliées gris foncé peintes sur les
    # flancs ; aigrette lavande lumineuse qui part du sommet vers l'arrière ; pieds jaunes devant en bas
    face = decal([".wk..wk.", ".kk..kk."], -4, 14, {"k": "ink", "w": "white"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 85, h, 30, 0.72, 0.045):  # noqa: F821
            return "ink"
        if 70 < abs(angle) < 150 and 0.22 < h < 0.5 and h < 0.5 - (abs(angle) - 70) / 400:
            return "greyDark"  # aile repliée sur le flanc, pointe vers l'arrière
        if h < 0.34 and abs(angle) > 40 or h < 0.12:
            return "grey"
        return "pale"

    beak = blocks(("beak", (-1, 0), (-11, -8), (11, 12)), ("beak", (-1, 0), (-14, -12), (11, 11)))  # noqa: F821
    crest = {}
    for n in range(7):
        for i in (-1, 0):
            crest[(i, 1 + n, 20 - n // 2)] = "glow"
    feet = both(blocks(("leg", (1, 2), (-9, -6), (0, 0)), ("leg", (3, 3), (-8, -7), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "pale": "#EEF1F5", "grey": "#8C99A8", "greyDark": "#5F6B7A", "ink": "#0B0E1A", "white": "#FFFFFF",
        "beak": "#F2B33D", "glow": "#A98BFF", "leg": "#E0B640",
    }
    return egg("GreyHeron", colors, paint, {**beak, **crest, **feet})  # noqa: F821


def alligator():
    # Alligator : œuf vert, ventre crème devant en bas, bandes d'écailles vert sombre sur le dos ; deux bosses
    # d'yeux en haut devant, yeux jaunes lumineux à pupille fendue ; le museau qui dépasse devant avec ses
    # dents blanches et ses narines ; une crête de cristaux vert marais lumineux du sommet jusqu'au bas du dos ;
    # pattes vertes à griffes sombres
    def paint(angle, h, i, j, k):
        if abs(angle) > 115 and h > 0.2 and k % 3 != 0:
            return "greenDark"  # dos en bandes d'écailles
        if abs(angle) < 45 and h < 0.5:
            return "belly"
        return "green"

    eyes = both({  # noqa: F821
        **ball((3.2, -5.2, 16.2), 2.1, "greenDark"),  # noqa: F821
        **blocks(("eye", (2, 4), (-8, -8), (16, 17))),  # noqa: F821
        **blocks(("ink", (3, 3), (-8, -8), (16, 17))),  # noqa: F821
    })
    snout = blocks(("green", (-3, 2), (-12, -8), (9, 11)), ("greenDark", (-2, -2), (-11, -11), (12, 12)))  # noqa: F821
    snout.update(blocks(("greenDark", (1, 1), (-11, -11), (12, 12))))  # noqa: F821
    for j in (-12, -10, -8):
        snout.update(blocks(("tooth", (-3, -3), (j, j), (8, 8)), ("tooth", (2, 2), (j, j), (8, 8))))  # noqa: F821
    # Crête de cristaux : le plus haut au sommet, puis de plus en plus bas vers l'arrière
    crest = {}
    for j0, k0 in ((0, 20), (3, 19), (5, 17), (7, 14)):
        crest.update(blocks(("glow", (-1, 0), (j0, j0 + 1), (k0 - 1, k0 + 1)), ("glow", (-1, 0), (j0, j0), (k0 + 2, k0 + 2))))  # noqa: F821
    feet = both(blocks(("green", (2, 4), (-9, -6), (0, 0)), ("ink", (2, 4), (-10, -10), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "green": "#4E8A3A", "greenDark": "#2F5E2A", "belly": "#E3D9A0", "ink": "#0B0E1A", "tooth": "#FFF8E8",
        "eye": "#FFD23A", "glow": "#7CFF6B",
    }
    return egg("Alligator", colors, paint, {**eyes, **snout, **crest, **feet})  # noqa: F821


def swamp_hippo():
    # Hippopotame des marais : œuf gris-violet au ventre rose ; le gros museau qui dépasse devant, gueule
    # grande ouverte (langue rose, deux canines blanches, narines dessus) ; deux bosses d'yeux en haut, petites
    # oreilles roses ; sur le dos un tapis de mousse semé de populages jaunes qui coule sur les flancs, une
    # touffe de roseaux à quenouilles avec des lucioles, un iris violet, et sur le dessus une fleur de nénuphar
    # lumineuse sur sa feuille ; lentilles d'eau sur les flancs, algues qui pendent du menton
    def paint(angle, h, i, j, k):
        if abs(angle) > 60 and (h > 0.84 or (h > 0.68 and int((angle + 180) // 16) % 3 == 0)):
            return "pollen" if (i * 7 + j * 3 + k * 5) % 19 == 0 else "moss"
        if 55 < abs(angle) < 140 and 0.3 < h < 0.62 and (i + j * 2 + k * 3) % 13 == 0:
            return "moss"  # lentille d'eau
        if abs(angle) < 32 and 0.33 < h < 0.5:
            return "mouth"  # le fond de la gueule
        if abs(angle) < 50 and h < 0.33:
            return "belly"
        return "hide"

    head = both({  # noqa: F821
        **ball((3.0, -5.4, 16.0), 2.1, "hide"),  # noqa: F821
        **blocks(("ink", (2, 3), (-8, -8), (15, 16))),  # noqa: F821
        **blocks(("hide", (4, 5), (-2, -1), (18, 19)), ("belly", (4, 5), (-3, -3), (18, 19))),  # noqa: F821
    })
    head.update(blocks(("white", (2, 2), (-8, -8), (16, 16)), ("white", (-4, -4), (-8, -8), (16, 16))))  # noqa: F821
    mouth = blocks(  # noqa: F821
        ("hide", (-4, 3), (-12, -8), (11, 12)), ("mouth", (-3, 2), (-11, -8), (10, 10)),
        ("hide", (-4, 3), (-11, -8), (5, 6)), ("mouth", (-3, 2), (-10, -8), (7, 7)),
        ("ink", (-3, -3), (-11, -11), (13, 13)), ("ink", (2, 2), (-11, -11), (13, 13)),
    )
    mouth.update(both(blocks(("white", (3, 3), (-11, -11), (7, 8)))))  # noqa: F821
    mouth.update(blocks(("moss", (-2, -2), (-10, -10), (3, 4)), ("moss", (1, 1), (-10, -10), (2, 4))))  # noqa: F821
    # Roseaux à quenouilles derrière, une luciole sur chacun
    garden = {}
    for i, j, k0, k1 in ((-2, 4, 18, 23), (0, 5, 17, 22), (-3, 2, 19, 22)):
        garden.update(blocks(("moss", (i, i), (j, j), (k0, k1 - 2)), ("cattail", (i, i), (j, j), (k1 - 1, k1))))  # noqa: F821
        garden[(i + 1, j, k1 - 1)] = "pollen"
    # Fleur de nénuphar lumineuse sur sa feuille, sur le dessus
    garden.update(blocks(("moss", (0, 4), (-1, 3), (20, 20))))  # noqa: F821
    for di, dj, dk in ((-1, 0, 21), (1, 0, 21), (0, -1, 21), (0, 1, 21), (-1, -1, 22), (1, -1, 22), (-1, 1, 22), (1, 1, 22)):
        garden[(2 + di, 1 + dj, dk)] = "glow"
    garden[(2, 1, 21)] = "pollen"
    # Iris violet au cœur jaune, et un bouton de nénuphar lumineux
    garden.update(blocks(("moss", (3, 3), (4, 4), (18, 20))))  # noqa: F821
    for di, dj in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        garden[(3 + di, 4 + dj, 21)] = "iris"
    garden[(3, 4, 21)] = "pollen"
    garden[(3, 4, 22)] = "iris"
    garden.update(blocks(("moss", (-3, -2), (-1, 0), (19, 19)), ("glow", (-3, -3), (-1, -1), (20, 21))))  # noqa: F821
    feet = both(blocks(("hide", (1, 3), (-9, -6), (0, 0)), ("white", (1, 3), (-10, -10), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "hide": "#8A7A9E", "belly": "#E8A6B8", "ink": "#0B0E1A", "white": "#FFFFFF", "mouth": "#D9607A",
        "moss": "#5E9A3E", "cattail": "#7A4A2A", "glow": "#FF9FD8", "pollen": "#FFD84A",
        "iris": "#8E5BD9",
    }
    return egg("SwampHippo", colors, paint, {**head, **mouth, **garden, **feet})  # noqa: F821


def elder_willow():
    # Saule ancien : œuf d'écorce brune rainurée ; le haut est sa couronne vert saule, d'où retombent tout autour
    # des chapelets de feuilles (sauf devant) avec des lucioles ; visage de vieux sage endormi : paupières
    # tombantes, yeux en demi-lune et petite bouche éclairés en turquoise, barbe de mousse ; deux bras-branches
    # sur les flancs ; racines en guise de pieds, un champignon turquoise lumineux sur chacune devant, et une
    # grappe de champignons lumineux sur le haut du crâne
    face = decal([".hh..hh.", ".gg..gg.", "........", "........", "..hggh..", "..mmmm..", "..mmmm..", "..m..m.."], -4, 13, {"h": "hole", "g": "glow", "m": "moss"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if h > 0.7:
            return "leafLight" if k % 3 == 0 else "leaf"
        c = int((angle + 180) // 9)
        if abs(angle) > 38 and c % 3 != 0 and h > 0.7 - (0.22 + 0.12 * (c % 4 % 3)):
            if (i * 5 + k * 3 + j) % 29 == 0:
                return "fly"
            return "leafLight" if (k + c) % 3 == 0 else ("leaf" if c % 2 else "leafDark")
        return "barkDark" if int((angle + 180) // 9) % 4 == 0 else "bark"

    arms = both(blocks(("bark", (9, 10), (-2, -1), (8, 9)), ("barkDark", (10, 11), (-2, -1), (6, 7)), ("barkDark", (11, 11), (-2, -1), (9, 9))))  # noqa: F821
    # Champignons turquoise lumineux sur le haut du crâne : un gros au sommet, deux petits à côté
    shrooms = blocks(  # noqa: F821
        ("stem", (-1, 0), (0, 1), (20, 21)), ("glow", (-2, 1), (-1, 2), (22, 22)), ("glow", (-1, 0), (0, 1), (23, 23)),
        ("stem", (3, 3), (2, 2), (18, 19)), ("glow", (2, 4), (1, 3), (20, 20)),
        ("stem", (-4, -4), (-1, -1), (18, 19)), ("glow", (-5, -3), (-2, 0), (20, 20)),
    )
    roots = both(blocks(("barkDark", (2, 4), (-9, -6), (0, 0)), ("barkDark", (2, 4), (5, 8), (0, 0))))  # noqa: F821
    roots.update(both(blocks(("stem", (3, 3), (-8, -8), (1, 1)), ("glow", (2, 4), (-9, -8), (2, 2)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "bark": "#7A5638", "barkDark": "#5A3D26", "leaf": "#8FC45A", "leafLight": "#B2DB7A", "leafDark": "#6FA544",
        "moss": "#5E9A3E", "glow": "#4FF2E6", "fly": "#EAFF7A", "stem": "#EDE3C8",
        "hole": "#2A1A10",
    }
    return egg("ElderWillow", colors, paint, {**arms, **roots, **shrooms})  # noqa: F821


def swamp_hydra():
    # Hydre des marais : œuf vert mousse moucheté, ventre clair rayé devant ; trois têtes qui sortent du haut sur
    # des cous à gorge jaune feu-follet lumineuse, chacune son humeur : celle du milieu fière (sourire), celle de
    # gauche joyeuse (grands yeux, gueule ouverte, langue qui pend), celle de droite endormie et bougonne
    # (paupières lourdes, moue) ; yeux jaunes lumineux ; crête en nageoire sur chaque tête et dans le dos, algues
    # qui pendent sur les flancs, nénuphar fleuri sur le dos ; pattes à griffes sombres
    def paint(angle, h, i, j, k):
        if abs(angle) < 42 and h < 0.55:
            return "bellyLine" if k % 3 == 0 else "belly"
        if 70 < abs(angle) < 115 and 0.35 < h < 0.75 and int((angle + 180) // 9) % 3 == 0 and k % 4 != 0:
            return "moss"  # algues accrochées
        return "scaleDark" if (i * 7 + j * 3 + k * 5) % 11 == 0 else "scale"

    def head(i0, j0, k0, mood):
        # Tête de 6 briques de large, 4 de haut : crâne, museau de 2 devant, nageoire dessus. Yeux et bouche
        # sur la face avant (j le plus petit)
        i1 = i0 + 5
        c = blocks(  # noqa: F821
            ("scale", (i0, i1), (j0, j0 + 3), (k0, k0 + 3)),
            ("scale", (i0 + 1, i1 - 1), (j0 - 2, j0 - 1), (k0, k0 + 1)),
            ("fin", (i0 + 2, i1 - 2), (j0 + 1, j0 + 3), (k0 + 4, k0 + 4)),
            ("fin", (i0 + 2, i1 - 2), (j0 + 2, j0 + 3), (k0 + 5, k0 + 5)),
        )
        for i in (i0 + 1, i1 - 1):
            if mood == "sleepy":
                c[(i, j0, k0 + 2)] = "glow"
                c[(i, j0 - 1, k0 + 3)] = "scaleDark"  # paupière lourde
            else:
                c[(i, j0, k0 + 2)] = "glow"
                c[(i, j0, k0 + 3)] = "glow" if mood == "happy" else "scaleDark"
        if mood == "happy":
            for i in range(i0 + 1, i1):
                c[(i, j0 - 2, k0)] = "ink"
            c.update(blocks(("tongue", (i0 + 2, i0 + 2), (j0 - 2, j0 - 2), (k0 - 2, k0 - 1))))  # noqa: F821
        elif mood == "proud":
            c[(i0 + 2, j0 - 2, k0)] = c[(i0 + 3, j0 - 2, k0)] = "ink"
            c[(i0 + 1, j0 - 2, k0 + 1)] = c[(i1 - 1, j0 - 2, k0 + 1)] = "ink"
        else:
            c[(i0 + 2, j0 - 2, k0 + 1)] = c[(i0 + 3, j0 - 2, k0 + 1)] = "ink"
            c[(i0 + 1, j0 - 2, k0)] = c[(i1 - 1, j0 - 2, k0)] = "ink"
        return c

    def neck(i0, i1, j0, k0, k1):
        # Cou : gorge lumineuse sur la face avant
        c = blocks(("scale", (i0, i1), (j0, j0 + 2), (k0, k1)))  # noqa: F821
        for i in range(i0 + (1 if i1 - i0 > 1 else 0), i1 + (0 if i1 - i0 > 1 else 1)):
            for k in range(k0, k1 + 1):
                c[(i, j0, k)] = "glow"
        return c

    cells = {}
    # Cou et tête du milieu (fière), plus haut
    cells.update(neck(-2, 1, -4, 16, 22))
    cells.update(head(-3, -5, 23, "proud"))
    # Têtes de côté : gauche joyeuse (i positif = sa gauche), droite bougonne, sur des cous qui penchent
    cells.update(neck(3, 5, -4, 13, 17))
    cells.update(neck(4, 6, -4, 17, 19))
    cells.update(head(3, -5, 19, "happy"))
    cells.update(neck(-6, -4, -4, 13, 17))
    cells.update(neck(-7, -5, -4, 17, 19))
    cells.update(head(-9, -5, 19, "sleepy"))
    # Crête en nageoire le long du dos
    for k in range(4, 17, 3):
        r = radius((k + 0.5) / LAYERS)  # noqa: F821
        cells.update(blocks(("fin", (-1, 0), (int(r) + 1, int(r) + 1), (k, k + 1))))  # noqa: F821
    # Nénuphar fleuri sur le dos
    cells.update(blocks(("moss", (2, 4), (3, 5), (17, 17)), ("flower", (3, 3), (3, 5), (18, 18)), ("flower", (2, 4), (4, 4), (18, 18))))  # noqa: F821
    cells.update(both(blocks(("scale", (2, 4), (-9, -6), (0, 0)), ("ink", (2, 4), (-10, -10), (0, 0)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "scale": "#5E8C3A", "scaleDark": "#3F6B2E", "belly": "#D3DE96", "bellyLine": "#B5C276", "fin": "#2F6B55",
        "glow": "#FFC23A", "ink": "#0B0E1A", "tongue": "#FF7A9A", "moss": "#4E8A3A", "flower": "#FFB0D8",
    }
    return egg("SwampHydra", colors, paint, cells)  # noqa: F821


EGGS.update({"LilySnail": lily_snail, "Beaver": beaver, "GiantDragonfly": giant_dragonfly, "GreyHeron": grey_heron,
    "Alligator": alligator, "SwampHippo": swamp_hippo,
    "ElderWillow": elder_willow,
    "SwampHydra": swamp_hydra})  # noqa: F821
