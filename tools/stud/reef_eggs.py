# Œufs du Récif (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def clownfish():
    # Poisson-clown : l'œuf est le poisson roulé en boule, orange vif : visage devant, ventre clair, deux bandes
    # blanches bordées de bleu nuit qui passent par-dessus, de chaque côté du visage ; nageoires en éventail sur
    # les flancs, nageoire du dos et queue derrière, houppe d'anémone violette aux bouts turquoise au sommet
    face = decal(mirror([  # noqa: F821
        ".kk.",
        ".kk.",
        ".kk.",
        "....",
        "ook.",
        "kk..",
        "oo..",
    ]), -4, 12, {"k": "edge", "o": "light"})  # noqa: F821
    face.update({(-3, 12): "band", (1, 12): "band"})  # reflets, du même côté sur les deux yeux

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 38, h, 7, 0.4, 0.05):  # noqa: F821
            return "blush"
        # Bandes : distance à un plan debout, en briques, vers l'arrière
        back = -math.cos(math.radians(angle)) * radius(h)  # noqa: F821
        for at, half in ((-1.2, 1.4), (5.9, 1.0)):
            d = abs(back - at)
            if d < half:
                return "band"
            if d < half + 1:
                return "edge"
        return "light" if h < 0.12 else "orange"

    # Nageoires des flancs, en éventail vers l'arrière, liseré foncé au bout
    wings = {}
    for a, (low, high) in enumerate(((7, 8), (6, 9), (5, 10), (5, 10), (5, 10))):
        for k in range(low, high + 1):
            tip = a == 4 or (a == 3 and k in (5, 10))
            if not (a == 4 and k in (5, 10)):
                for j in (0, 1):
                    wings[(7 + a, 1 + j + a // 2, k)] = "edge" if tip else "orange"
    # Nageoire du dos, derrière l'anémone, puis la queue, dans l'axe
    fins = profile([  # noqa: F821
        "..eee...",
        ".eoooe..",
        ".oooooe.",
        "oooooooe",
        "ooooooo.",
    ], 1, 22, (-1, 0), {"o": "orange", "e": "edge"})
    fins.update(profile([  # noqa: F821
        "...ee",
        "..ooe",
        ".oooe",
        "oooe.",
        "ooooe",
        "oooe.",
        ".oooe",
        "..ooe",
        "...ee",
    ], 7, 13, (-1, 0), {"o": "orange", "e": "edge"}))
    # Anémone : un pied rose, des tentacules qui s'écartent, une boule turquoise au bout
    crown = ball((0, -1.5, 19.6), 2.6, "foot", 0.6)  # noqa: F821
    for x, y, height, lean in ((0.0, -2.5, 3, 0.0), (2.2, -2.2, 3, 0.7), (-2.2, -2.2, 3, -0.7), (1.0, -0.4, 5, 0.25), (-1.2, -0.6, 4, -0.5)):
        for n in range(height):
            cx, cy = round(x + lean * n - 0.5), round(y - 0.5)
            for a in (0, 1):
                crown[(cx + a, cy, 20 + n)] = "stem"
                crown[(cx + a, cy + 1, 20 + n)] = "stem"
        crown.update(ball((x + lean * height + 0.5, y + 0.5, 20 + height + 0.9), 1.25, "tip"))  # noqa: F821
    colors = {
        "orange": "#FF7A1C", "light": "#FFB24D", "band": "#FFFFFF", "edge": "#22203A", "blush": "#FF5A5A",
        "foot": "#B9479F", "stem": "#8A55E0", "tip": "#4FF0DC",
    }
    return egg("Clownfish", colors, paint, {**both(wings), **fins, **crown})  # noqa: F821


def axolotl():
    # Axolotl : l'œuf est l'axolotl roulé en boule, rose pâle : visage large et grand sourire devant, ventre clair,
    # taches de rousseur, trois branches de corail à perle dorée de chaque côté, nageoire violette du sommet au dos,
    # queue ramenée sur le flanc
    face = decal(mirror([  # noqa: F821
        "...kk",
        "...kk",
        "...kk",
        ".....",
        "..k..",
        "kk...",
    ]), -5, 13, {"k": "ink"})  # noqa: F821
    face.update({(-5, 13): "white", (3, 13): "white"})  # reflets, du même côté sur les deux yeux

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 33, h, 7, 0.47, 0.045):  # noqa: F821
            return "blush"
        if spot(angle, h, ((22, 0.83), (52, 0.78), (95, 0.42), (118, 0.56), (138, 0.36)), 0.9):  # noqa: F821
            return "freckle"
        return "light" if oval(angle, h, 44, 0.16, 0.2) else "pink"  # noqa: F821

    # Branchies : de côté, un tronc et des rameaux, une perle au bout
    gill = {}
    for k0, rise, long in ((15, 0.95, 5), (12, 0.45, 6), (9, -0.05, 5)):
        for n in range(long):
            i, k = 6 + n, k0 + round(rise * n)
            for j in (-1, 0):
                gill[(i, j, k)] = gill[(i, j, k + 1)] = "coral"
            if n in (2, 4) and n < long - 1:
                gill[(i, 0, k + 2)] = gill[(i, 0, k - 1)] = "coralLight"
        gill.update(ball((6 + long + 0.5, 0, k0 + rise * long + 1), 1.25, "pearl"))  # noqa: F821
    # Nageoire du dos, dans l'axe
    fins = profile([  # noqa: F821
        ".ff.....",
        ".fffff..",
        "ffffffff",
        "ffffffff",
        ".fffffff",
        "...fffff",
        "....ffff",
        ".....fff",
        "......ff",
        "......ff",
    ], 1, 20, (-1, 0), {"f": "fin"})
    # Queue : sort de derrière et passe sur son flanc gauche, bordée de violet
    tail = bump(lambda a, h: wrap(a, h, 185, 62, 0.2, 0.26, 0.13) is not None, lambda a, h: "pink" if wrap(a, h, 185, 62, 0.2, 0.26, 0.13, 0.055) is not None else "fin")  # noqa: F821
    colors = {
        "pink": "#FF9CC2", "light": "#FFE1EA", "coral": "#E23A86", "coralLight": "#FF6FAE", "fin": "#A874F2",
        "freckle": "#EE6AA0", "blush": "#FF5F8E", "pearl": "#FFD94A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Axolotl", colors, paint, {**thick(tail), **both(gill), **fins})  # noqa: F821


def seahorse():
    # Hippocampe : l'œuf est l'hippocampe roulé en boule, vert menthe cerclé d'anneaux foncés : visage et museau en
    # trompette devant, plastron crème à plaques, queue enroulée en spirale sur le ventre, nageoires corail sur les
    # flancs, crête dans le dos, couronne de corail et cristaux roses au sommet
    face = decal(mirror(["..kk", "..kk", "..kk"]), -4, 15, {"k": "ink"})  # noqa: F821
    face.update({(-4, 15): "white", (2, 15): "white"})  # reflets, du même côté sur les deux yeux

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 36, h, 6, 0.6, 0.045):  # noqa: F821
            return "blush"
        if abs(angle) < 44 and h < 0.5:
            return "plate" if k % 3 == 0 else "cream"
        return "ring" if k in (2, 6, 10) else "mint"

    # Museau : un tube et son bout évasé, percé d'une bouche
    y0 = front(0, 11)  # noqa: F821
    snout = blocks(("mint", (-2, 1), (y0 - 2, y0 + 1), (10, 12)), ("cream", (-2, 1), (y0 - 3, y0 - 3), (10, 12)))  # noqa: F821
    snout.update(blocks(("ink", (-1, 0), (y0 - 3, y0 - 3), (11, 11))))  # noqa: F821
    # Queue en spirale posée sur le plastron
    tail = stamp([  # noqa: F821
        ".rrrrr..",
        "rrrrrrr.",
        "rr...rrr",
        "rr.m..rr",
        "rrrm..rr",
        ".rr..rrr",
        "....rrr.",
    ], -4, 7, {"m": "mint", "r": "ring"}, 2)
    # Nageoires des flancs, en éventail
    wings = {}
    for a, (low, high) in enumerate(((10, 11), (9, 12), (8, 13), (8, 13))):
        for k in range(low, high + 1):
            for j in (0, 1):
                wings[(7 + a, 1 + j + a // 2, k)] = "coralLight" if a == 3 else "coral"
    # Crête du dos, en dents
    crest = profile([  # noqa: F821
        ".ccc....",
        "ccccc...",
        "cccccc..",
        ".ccccccl",
        ".cccccl.",
        "..ccccccl",
        "...ccccl.",
        "...cccccl",
        "....cccl",
        ".....ccl",
    ], 2, 18, (-1, 0), {"c": "coral", "l": "coralLight"})
    # Couronne et cristaux
    crown = {(i, j, k): "coral" for i in range(-4, 4) for j in range(-4, 4) for k in (19, 20) if math.hypot(i + 0.5, j + 0.5) < 4}
    for x, y, tall in ((0, 0, 6), (2, -2, 4), (-3, -2, 4), (2, 2, 4), (-3, 2, 4)):
        for n in range(tall):
            for a in (0, 1) if n < tall - 1 else (0,):
                for b in (0, 1) if n < tall - 1 else (0,):
                    crown[(x + a - (x == 0), y + b - (y == 0), 21 + n)] = "gem" if a else "gemDark"
    colors = {
        "mint": "#34D6A0", "ring": "#159C7C", "cream": "#FFF1B8", "plate": "#EBD58C", "coral": "#FF6F4F", "coralLight": "#FFA27A",
        "blush": "#FF7F7F", "gem": "#FF7BE5", "gemDark": "#E65CCB", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Seahorse", colors, paint, {**crest, **both(wings), **tail, **snout, **crown})  # noqa: F821


def turtle():
    # Tortue marine : l'œuf est la tortue rentrée dans sa carapace : dos de plaques prune à joints dorés, bord foncé,
    # visage turquoise et bec devant, ventre crème, nageoires plaquées sur les flancs, corail, coquille et perle au sommet
    face = decal(mirror([".kk", ".kk", ".kk"]), -3, 12, {"k": "ink"})  # noqa: F821
    face.update({(-3, 12): "white", (1, 12): "white"})  # reflets, du même côté sur les deux yeux

    def window(angle, h):
        # Ouverture de la carapace devant : 1 dedans, 0 sur son bord, None dehors
        d = math.hypot(angle / 52, (h - 0.42) / 0.3)
        return 1 if d < 1 else 0 if d < 1.22 else None

    def paint(angle, h, i, j, k):
        hole = window(angle, h)
        if hole == 1:
            if oval(abs(angle) - 33, h, 6, 0.45, 0.045):  # noqa: F821
                return "blush"
            return seen(face, i, j, k) or ("cream" if h < 0.24 else "skin")  # noqa: F821
        if hole == 0:
            return "rim"
        if h < 0.14:
            return "cream"
        # Plaques : des rangs décalés, un joint doré entre elles
        row = int((h - 0.14) / 0.215)
        edge = (h - 0.14) / 0.215 % 1
        turn = ((angle + 180) / 45 + (row % 2) * 0.5) % 1
        return "gold" if edge < 0.22 or turn < 0.1 else "shell"

    y0 = front(0, 8)  # noqa: F821
    beak = blocks(("cream", (-2, 1), (y0 - 1, y0 + 1), (7, 9)), ("ink", (-2, 1), (y0 - 1, y0 - 1), (7, 7)))  # noqa: F821
    # Bord de la carapace, en relief autour du visage
    rim = bump(lambda a, h: window(a, h) == 0, "rim")  # noqa: F821
    # Nageoires : larges en haut, la pointe vers le bas et l'arrière
    wings = {}
    for n, (low, high) in enumerate(((7, 10), (6, 10), (5, 9), (3, 8), (2, 7), (2, 5))):
        for k in range(low, high + 1):
            for i in (0, 1):
                wings[(8 + i + (n < 4), -3 + n, k)] = "patch" if (n, k) in ((1, 8), (2, 8), (3, 5), (4, 5), (3, 6)) else "skin"
    # Coquille ouverte, perle, deux coraux
    top = sprite([  # noqa: F821
        "..oOoOo..",
        ".oOoOoOo.",
        "ooOoOoOoo",
        ".oOoOoOo.",
        "..oOoOo..",
    ], -5, 24, (1, 2), {"o": "coral", "O": "coralLight"})
    top.update({(i, j, 19): "coral" for i in range(-3, 3) for j in range(-3, 2)})
    top.update(ball((0, -1, 21.6), 2.1, "gold"))  # noqa: F821
    for s, high in ((1, 5), (-1, 4)):
        for n in range(high):
            top[(s * 5 - (s < 0), 2, 16 + n)] = top[(s * 5 - (s < 0), 3, 16 + n)] = "coral"
        for x, z in ((6, 18), (7, 19), (4, 19)):
            top[(s * x - (s < 0), 2, z)] = top[(s * x - (s < 0), 3, z)] = "coralLight"
    colors = {
        "skin": "#5CCBEA", "patch": "#2C86B8", "cream": "#FFF0CF", "shell": "#8E3F7A", "rim": "#642A5C", "coral": "#FF7A4D",
        "coralLight": "#FFB08A", "blush": "#FF8FA6", "gold": "#FFDD55", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("SeaTurtle", colors, paint, {**rim, **both(wings), **beak, **top})  # noqa: F821


def octopus():
    # Poulpe : l'œuf est la tête du poulpe, violette, yeux et petit sourire ; ses huit bras remontent autour du bas, en
    # relief, ventouses roses ; un bout de bras, sur son flanc gauche, tient la lanterne de bronze allumée ; anneaux
    # turquoise sur la peau
    face = decal(mirror([".kk.", ".kk.", ".kk.", "....", "..k.", "kk.."]), -4, 13, {"k": "ink"})  # noqa: F821
    face.update({(-3, 13): "white", (1, 13): "white"})  # reflets, du même côté sur les deux yeux
    rings = ((-72, 0.56, 2.6), (122, 0.53, 2.6), (-130, 0.6, 2.6), (178, 0.55, 2.6), (-20, 0.84, 2.2), (70, 0.76, 2.4), (150, 0.82, 2.2))

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 30, h, 6, 0.5, 0.045):  # noqa: F821
            return "blush"
        for a, m, size in rings:
            d = math.hypot((angle - a + 180) % 360 - 180, 0) * radius(m) * 0.01745  # noqa: F821
            d = math.hypot(d, (h - m) * LAYERS) / size  # noqa: F821
            if d < 0.45:
                return "night"
            if d < 1:
                return "ring"
        return "dark" if h < 0.38 else "skin"

    # Bras : huit colonnes en relief, un peu plus hautes derrière, séparées par un sillon sombre
    def wide(angle, h):
        return ((angle + 180) % 45 - 22.5) * max(radius(h), 5) * 0.01745  # noqa: F821  écart au milieu du bras, en briques

    def arm(angle, h):
        end = 0.3 if abs(angle) < 45 else 0.36
        return h < end and abs(wide(angle, h)) < (2.0 if h < end - 0.06 else 1.1)

    def arm_role(angle, h):
        return "cream" if abs(wide(angle, h)) < 0.75 and int(h * LAYERS) % 2 == 1 else "skin"  # noqa: F821

    # Bras qui tient la lanterne, et la lanterne qui pend à son bout
    lamp = blocks(  # noqa: F821
        ("skin", (8, 10), (-1, 0), (6, 8)),
        ("skin", (10, 11), (-1, 0), (7, 16)),
        ("skin", (11, 14), (-1, 0), (16, 17)),
        ("cream", (10, 10), (-2, -2), (10, 10)),
        ("cream", (10, 10), (-2, -2), (12, 12)),
        ("cream", (10, 10), (-2, -2), (14, 14)),
        ("bronzeDark", (14, 14), (-1, 0), (15, 15)),
        ("bronze", (13, 15), (-2, 1), (14, 14)),
        ("bronze", (12, 16), (-3, 2), (13, 13)),
        ("lamp", (13, 15), (-2, 1), (10, 12)),
        ("bronze", (12, 16), (-3, 2), (9, 9)),
    )
    for i in (12, 16):
        for j in (-3, 2):
            for k in (10, 11, 12):
                lamp[(i, j, k)] = "bronzeDark"
    colors = {
        "skin": "#7A52E8", "dark": "#4B2BB0", "night": "#2A1670", "cream": "#FFD3EC", "blush": "#FF86C8", "ring": "#45F2DC",
        "bronze": "#B8742C", "bronzeDark": "#7E4A1C", "lamp": "#FFC23D", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Octopus", colors, paint, {**bump(arm, arm_role), **lamp})  # noqa: F821


def manta():
    # Raie manta : l'œuf est la raie enroulée dans ses ailes comme dans une cape de nuit étoilée, au bord rose ; visage
    # devant, menton et ventre blancs, deux cornes souples de chaque côté, le croissant de lune posé au sommet
    face = decal(mirror([".kk.", ".kk.", ".kk.", "....", "..k.", "kk.."]), -4, 14, {"k": "ink"})  # noqa: F821
    face.update({(-3, 14): "white", (1, 14): "white"})  # reflets, du même côté sur les deux yeux
    stars = ((4, 0.92, 1), (62, 0.74, 2), (96, 0.58, 2), (68, 0.4, 2), (-58, 0.8, 1), (-84, 0.62, 2), (-118, 0.44, 2), (-72, 0.34, 1), (150, 0.7, 2), (178, 0.46, 2), (-150, 0.78, 1), (126, 0.3, 1), (-158, 0.26, 2), (100, 0.82, 1))
    NECK = 0.42

    def open_at(h):
        # Moitié de l'ouverture de la cape devant, en degrés
        return 10 + (NECK - h) * 120

    def cape(angle, h):
        return 0.04 < h < NECK and abs(angle) > open_at(h)

    def sky(angle, h):
        for a, m, size in stars:
            x = abs((angle - a + 180) % 360 - 180) * radius(m) * 0.01745  # noqa: F821
            z = abs(h - m) * LAYERS  # noqa: F821
            if (x < 0.55 and z < size) or (z < 0.55 and x < size):
                return "star"
        return "dusk" if h < 0.16 else "night"

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 32, h, 6, 0.53, 0.045):  # noqa: F821
            return "blush"
        if h < NECK and abs(angle) < open_at(h) + 8 or oval(angle, h, 26, 0.44, 0.07):  # noqa: F821
            return "cream"
        return sky(angle, h)

    def cape_role(angle, h):
        return "rose" if abs(angle) < open_at(h) + 11 or h < 0.1 else sky(angle, h)

    # Cornes souples : elles partent des côtés du visage et s'enroulent vers l'avant
    horns = {}
    for j, low, high in ((-6, 11, 13), (-7, 11, 13), (-8, 11, 13), (-9, 10, 12), (-10, 9, 11), (-11, 9, 10)):
        for k in range(low, high + 1):
            for i in (6, 7) if j > -10 else (5, 6):
                horns[(i, j, k)] = "dusk" if j > -10 else "rose"
    moon = sprite([  # noqa: F821
        "..mmm...",
        ".mmm....",
        "mmm.....",
        "mmm....m",
        "mmmm..mm",
        ".mmmmmm.",
        "..mmmm..",
    ], -4, 26, (-1, 0), {"m": "star"})
    colors = {
        "night": "#233A9E", "dusk": "#5A5CE0", "rose": "#E58AE8", "cream": "#F4F1FF", "blush": "#FF8FC0", "star": "#FFD45E",
        "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("MantaRay", colors, paint, {**bump(cape, cape_role), **both(horns), **moon})  # noqa: F821


def hammerhead():
    # Requin-marteau : l'œuf est sa tête : le marteau blindé dépasse des deux côtés, yeux rouges étroits sous des
    # arcades en colère, gueule pleine de dents ; aileron noir au sommet, chaîne de navire autour du bas
    maw = decal(mirror(["wwwww", "wkwkw", "kkkkk", "kwkwk", "wwwww"]), -5, 10, {"k": "maw", "w": "tooth"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(maw, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) > 50 and abs(angle) < 92 and 0.38 < h < 0.56 and int(abs(angle) / 8) % 2 == 0:
            return "rage"  # ouïes
        if h < 0.34 and abs(angle) < 60:
            return "belly"
        return "dark" if h > 0.74 or abs(angle) > 140 else "skin"

    # Chaîne : deux rangs de briques en relief, un maillon clair, un maillon sombre
    chain = bump(lambda a, h: 0.1 < h < 0.2, lambda a, h: "iron" if int((a + 180) / 12) % 2 else "ironDark")  # noqa: F821
    # Marteau
    y0 = front(0, 13)  # noqa: F821
    hammer = {}
    for i in range(0, 14):
        back = i // 5  # il pointe un peu vers l'arrière
        for j in range(y0 - 3 + back, y0 + 2 + back):
            for k in range(11, 16):
                if i == 13 and k in (11, 15):
                    continue
                hammer[(i, j, k)] = "iron" if i > 10 else "ironDark" if i == 3 else "skin"
        y = y0 - 3 + back
        if i in (11, 13):
            for k in (12, 14):
                hammer[(i, y, k)] = "ironDark"
    hammer[(12, y0 - 1, 12)] = "rust"
    for i, k, role in ((4, 14, "dark"), (5, 14, "dark"), (6, 14, "dark"), (6, 15, "dark"), (7, 15, "dark"), (8, 15, "dark"), (9, 15, "dark"), (10, 15, "dark"), (5, 12, "ink"), (6, 12, "ink"), (4, 13, "ink"), (7, 12, "ink"), (8, 12, "ink"), (9, 12, "ink"), (9, 13, "ink"), (5, 13, "rage"), (6, 13, "rage"), (7, 13, "rage"), (7, 14, "rage"), (8, 14, "rage"), (8, 13, "rage"), (9, 14, "ink")):
        hammer[(i, y0 - 3 + i // 5, k)] = role
    # Aileron
    fin = {}
    for n, (a, b) in enumerate(((-4, 4), (-3, 4), (-2, 4), (-1, 4), (0, 4), (1, 5), (2, 5), (4, 6))):
        for j in range(a, b + 1):
            for i in (-1, 0):
                fin[(i, j, 19 + n)] = "skin" if j == a and n else "dark"
    colors = {
        "skin": "#43546E", "dark": "#27324A", "belly": "#C3CCD8", "maw": "#4A0F1C", "tooth": "#FBF6E6",
        "iron": "#767F8C", "ironDark": "#3C434F", "rust": "#A5532A", "rage": "#FF2438", "ink": "#0B0E1A",
    }
    return egg("Hammerhead", colors, paint, {**chain, **both(hammer), **fin})  # noqa: F821


def leviathan():
    # Léviathan de corail : un œuf des abysses, presque noir, fendu de lumière verte ; quatre yeux en fente, une gueule
    # aux crocs en sabre, plaques d'os sur le ventre, bois de corail au sommet, collerette pourpre, et sa queue cuirassée
    # qui l'entoure
    maw = decal(mirror(["kkkkkk", "kwkwkk", "ggkkkk", "ggkkkk", "wkwkwk", "kkkkk."]), -6, 11, {"k": "maw", "w": "tooth", "g": "abyss"})  # noqa: F821
    eyes = decal(mirror(["......aa", "...aaagg", ".aaggggk", ".gggkk.."]), -8, 16, {"g": "abyss", "a": "coral", "k": "maw"})  # noqa: F821
    small = {(i, k): "abyss" for i, k in ((-10, 11), (-9, 11), (-9, 10), (8, 10), (8, 11), (9, 11))}

    def crack(angle, h):
        # Deux fissures de lumière en zigzag, sur les côtés et derrière
        return any(abs((angle - c - 14 * abs((h * 9) % 2 - 1) + 180) % 360 - 180) < 5 and low < h < high for c, low, high in ((88, 0.4, 0.8), (-102, 0.36, 0.76), (176, 0.45, 0.85)))

    def paint(angle, h, i, j, k):
        hit = seen(maw, i, j, k) or seen(eyes, i, j, k) or seen(small, i, j, k)  # noqa: F821
        if hit:
            return hit
        if crack(angle, h):
            return "abyss"
        return "dark" if h > 0.8 or (i + k) % 5 == 0 else "skin"

    # La queue fait un tour en montant, de l'avant gauche à l'arrière, plaques d'os dessous, écailles de corail dessus
    def rise(angle):
        return 0.11 + 0.15 * ((angle + 180) % 360) / 360

    def coil(angle, h):
        return abs(h - rise(angle)) < 0.11

    def coil_role(angle, h):
        d = h - rise(angle)
        if d > 0.05:
            return "coral" if int((angle + 180) / 12) % 3 else "tip"
        return "bone" if d < -0.045 else ("abyss" if int((angle + 180) / 12) % 3 == 0 else "dark")

    # Bois de corail : un tronc et ses fourches, de chaque côté
    horn = blocks(  # noqa: F821
        ("coral", (3, 5), (0, 2), (17, 20)),
        ("coral", (5, 7), (0, 2), (20, 22)),
        ("coral", (7, 8), (0, 1), (22, 25)),
        ("tip", (7, 8), (0, 1), (26, 27)),
        ("coral", (8, 11), (0, 1), (21, 22)),
        ("coral", (10, 11), (0, 1), (23, 23)),
        ("tip", (10, 11), (0, 1), (24, 25)),
        ("coral", (4, 5), (0, 1), (21, 24)),
        ("tip", (4, 5), (0, 1), (25, 25)),
        ("coral", (5, 6), (-2, -1), (20, 21)),
        ("tip", (5, 6), (-2, -1), (22, 23)),
    )
    # Collerette voilée de pourpre, de chaque côté
    frill = ["....g.", "...cw.", "..cww.", ".cwwcg", "cwccw.", "ccwww.", "cwccw.", ".cwwcg", "..cww.", "...cw.", "....g."]
    horn.update(sprite(frill, 8, 16, (0, 0), {"c": "coral", "w": "web", "g": "abyss"}))  # noqa: F821
    # Crocs en sabre, devant la gueule
    y = front(4, 10)  # noqa: F821
    horn.update(blocks(("tooth", (4, 4), (y - 1, y), (6, 11)), ("tooth", (5, 5), (y - 1, y + 1), (9, 11))))  # noqa: F821
    crest = blocks(("coral", (-1, 0), (-3, 3), (19, 20)), ("coral", (-1, 0), (-1, 3), (21, 21)), ("tip", (-1, 0), (2, 3), (22, 23)))  # noqa: F821
    colors = {
        "skin": "#1E5560", "dark": "#123741", "bone": "#E6D3AC", "coral": "#F0432F", "tip": "#FF9A6B", "web": "#7A1F5C", "maw": "#3A0B1E", "tooth": "#FFF8E2",
        "abyss": "#14F060",
    }
    return egg("CoralLeviathan", colors, paint, {**bump(coil, coil_role), **both(horn), **crest})  # noqa: F821


EGGS.update({"Clownfish": clownfish, "Axolotl": axolotl, "Seahorse": seahorse, "SeaTurtle": turtle, "Octopus": octopus, "MantaRay": manta, "Hammerhead": hammerhead, "CoralLeviathan": leviathan})  # noqa: F821
