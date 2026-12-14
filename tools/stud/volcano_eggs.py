# Œufs du Volcan (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def salamander():
    # Salamandre de feu : l'œuf est la salamandre roulée en boule, violet très sombre : gros yeux et sourire devant,
    # ventre de braise, taches de lave jaunes qui coulent, crête de flammes du sommet au dos, queue annelée qui
    # revient sur le flanc
    face = decal(mirror([  # noqa: F821
        "..cccc",
        "..ckkc",
        "..ckkc",
        "..ckkc",
        "......",
        "..c...",
        "cc....",
    ]), -6, 14, {"k": "ink", "c": "toe"})  # noqa: F821
    face.update({(-5, 13): "white", (3, 13): "white"})  # reflets, du même côté sur les deux yeux
    # Sourcils de lave
    face.update(decal(mirror(["..yyyy", "..yyyy"]), -6, 16, {"y": "spot"}))  # noqa: F821
    drips = ((44, 0.66, 3), (66, 0.5, 2), (96, 0.7, 4), (128, 0.5, 3), (158, 0.66, 2))

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 36, h, 7, 0.45, 0.045):  # noqa: F821
            return "blush"
        side = angle + (9 if angle < 0 else 0)
        for a, top, long in drips:
            if oval(abs(side) - a, h, 9.5, top, 0.07) or (abs(abs(side) - a) < 3.6 and top - long * 0.052 < h < top):  # noqa: F821
                return "spot"
        return "belly" if oval(angle, h, 46, 0.08, 0.19) else "skin"  # noqa: F821

    # Crête de flammes, dans l'axe : pieds rouges, pointes claires
    crest = profile([  # noqa: F821
        "..l..........",
        "..ll....l....",
        ".fll....ll...",
        ".fff...fll...",
        "ffff..ffff.l.",
        "fffffffffffll",
        ".ffffffffffff",
        "...fffffffff.",
        ".....fffffff.",
        ".......ffffl.",
        "........ffll.",
        "........fff..",
    ], -2, 23, (-1, 0), {"f": "flame", "l": "flameLight"})
    # Queue annelée : sort de derrière et passe sur son flanc gauche
    tail = bump(  # noqa: F821
        lambda a, h: wrap(a, h, 185, 60, 0.18, 0.27, 0.12) is not None,  # noqa: F821
        lambda a, h: "spot" if int((a % 360) / 11) % 3 == 0 else "skin",
    )
    colors = {
        "skin": "#4A3F66", "belly": "#FF9A3D", "toe": "#FFB65C", "blush": "#FF6A4D", "flame": "#FF4F1F", "flameLight": "#FF9A1F",
        "spot": "#FFC814", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("FireSalamander", colors, paint, {**thick(tail), **crest})  # noqa: F821


def armadillo():
    # Tatou de basalte : l'œuf est le tatou roulé en boule : casque et dos en plaques de basalte, lave dans les joints ;
    # devant, sa frimousse qui dépasse, long museau pâle ; deux oreilles dressées ; queue annelée sur le flanc
    face = decal(mirror([  # noqa: F821
        "...kk.",
        "...kk.",
        "...kk.",
        "......",
        "...bb.",
    ]), -6, 12, {"k": "ink", "b": "blush"})  # noqa: F821
    face.update({(-5, 12): "white", (3, 12): "white"})  # reflets, du même côté sur les deux yeux

    def mask(angle, h):
        # Le visage : un ovale devant, sous le casque
        return oval(angle, h, 54, 0.42, 0.33)  # noqa: F821

    def plate(angle, h):
        # Plaques en quinconce : None dans un joint
        row = int(h * 7.2)
        wide = 36 if row < 5 else 60
        at = (angle + 360 + (wide / 2 if row % 2 else 0)) % wide
        joint = 90 / max(3.0, radius(min(h, 0.97)))  # noqa: F821
        if at < joint * 0.62 or (h * 7.2) % 1 < 0.16:
            return None
        return ("basalt", "light", "dark")[(row * 2 + int((angle + 360) / wide)) % 3]

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or ("pale" if oval(angle, h, 26, 0.16, 0.12) else "skin")  # noqa: F821
        return "lava"

    # Carapace : une épaisseur de plaques partout sauf devant, la lave reste au fond des joints
    shell_ = bump(lambda a, h: not mask(a, h) and h > 0.1 and plate(a, h) is not None, plate)  # noqa: F821
    # Museau : il sort du milieu du visage
    y = front(0, 8)  # noqa: F821
    snout = blocks(("skin", (0, 1), (y - 2, y), (7, 10)), ("skin", (2, 2), (y - 1, y), (7, 9)), ("pale", (0, 1), (y - 4, y - 3), (7, 8)), ("nose", (0, 0), (y - 5, y - 5), (8, 8)))  # noqa: F821
    # Oreilles, derrière le casque
    ears = blocks(("skin", (2, 4), (-2, -1), (19, 20)), ("skin", (3, 5), (-2, -1), (21, 22)), ("skin", (4, 5), (-2, -1), (23, 23)), ("nose", (4, 4), (-3, -3), (20, 22)))  # noqa: F821
    # Queue annelée, sur son flanc gauche
    tail = bump(  # noqa: F821
        lambda a, h: wrap(a, h, 185, 66, 0.14, 0.2, 0.1) is not None,  # noqa: F821
        lambda a, h: "lava" if int((a % 360) / 8) % 3 == 0 else "light",
    )
    colors = {
        "basalt": "#6C6580", "light": "#8A839E", "dark": "#4B455C", "skin": "#EE9C8E", "pale": "#FFD3C2",
        "nose": "#C8506A", "blush": "#FF6F6F", "lava": "#FF7A1E", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("BasaltArmadillo", colors, paint, {**shell_, **thick(tail, 2), **both({**snout, **ears})})  # noqa: F821


def bat():
    # Chauve-souris de cendres : l'œuf est la chauve-souris qui dort, emmitouflée dans ses ailes : sa tête dépasse en
    # haut, les deux pans se croisent devant et leur bord rougeoie comme du papier brûlé ; deux grandes oreilles
    face = decal(mirror([  # noqa: F821
        ".ddd..",
        "......",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        "....bb",
        "oo....",
        ".c....",
        ".c....",
    ]), -6, 18, {"k": "ink", "b": "inner", "d": "dark", "o": "ink", "c": "white"})  # noqa: F821
    face.update({(-3, 15): "white", (2, 15): "white"})  # reflets, du même côté sur les deux yeux

    def neck(angle):
        # Bord haut des ailes : il plonge en V devant, sous le menton
        a = abs(angle)
        return 0.38 + 0.24 * min(1.0, a / 70) ** 1.2

    def burn(angle, h):
        # Distance au bord brûlé : le pan gauche passe sur le droit et descend en biais
        seam = 34 - (0.38 - h) * 210
        far = abs(angle - seam) / 360 * 2 * math.pi * max(3.0, radius(min(h, 0.97)))  # noqa: F821
        top = (neck(angle) - h) * 24
        low = h * 24 - 1.5 - 1.2 * abs(math.sin(math.radians(angle * 2.5)))
        return min(far if h < 0.4 else 99, low, top + 1.2) + 0.5 * math.sin(angle * 0.21 + h * 31)

    def paint(angle, h, i, j, k):
        if h > neck(angle):
            return seen(face, i, j, k) or "fur"
        if h < 0.06:
            return "dark"
        far = burn(angle, h)
        if far < 0.75:
            return "glow"
        if far < 1.5:
            return "ember"
        if far < 2.5:
            return "char"
        # Doigts de l'aile, en côtes claires
        return "dark" if abs((abs(angle) + h * 30) % 44 - 22) < 2.6 else "wing"

    cloak = bump(lambda a, h: 0.08 < h < neck(a) and burn(a, h) > 0.2, lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    # Oreilles en triangle, tournées vers l'avant
    ears = blocks(  # noqa: F821
        ("fur", (2, 6), (-2, -1), (19, 21)), ("fur", (3, 7), (-2, -1), (22, 23)), ("fur", (4, 7), (-2, -1), (24, 24)),
        ("char", (5, 7), (-2, -1), (25, 25)), ("ember", (6, 7), (-2, -1), (26, 26)), ("glow", (7, 7), (-2, -1), (27, 27)),
        ("inner", (3, 5), (-3, -3), (20, 21)), ("inner", (4, 6), (-3, -3), (22, 23)),
    )
    y = front(0, 13)  # noqa: F821
    nose = blocks(("inner", (0, 0), (y - 1, y - 1), (13, 13)))  # noqa: F821
    colors = {
        "fur": "#B4ACBA", "light": "#DDD5DA", "dark": "#857B90", "wing": "#77627F", "char": "#4F3D4C", "ember": "#B3263F", "glow": "#FF4A66",
        "inner": "#E58A9B", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("AshBat", colors, paint, {**cloak, **both({**ears, **nose})})  # noqa: F821


def ram():
    # Bélier d'obsidienne : l'œuf est le bélier couché en boule : toison bouclée en boucles claires et foncées, visage clair
    # devant, deux cornes de verre noir en spirale sur les tempes, éclats d'obsidienne au sommet
    face = decal(mirror([  # noqa: F821
        ".ddd..",
        "....d.",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        "......",
        "....bb",
    ]), -6, 17, {"k": "ink", "b": "blush", "d": "dark"})  # noqa: F821
    face.update({(-3, 14): "white", (2, 14): "white"})  # reflets, du même côté sur les deux yeux

    def mask(angle, h):
        return oval(angle, h, 52, 0.5, 0.31)  # noqa: F821

    def curl(angle, h):
        # Boucles en quinconce : (distance au centre de la boucle, numéro)
        row = int(h * 5.5)
        wide = 40
        at = (angle + 360 + (wide / 2 if row % 2 else 0)) / wide
        u, v = at % 1 - 0.5, (h * 5.5) % 1 - 0.5
        return math.hypot(u, v), row * 3 + int(at)

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or "face"  # noqa: F821
        far, n = curl(angle, h)
        return "dark" if far > 0.46 else "light" if n % 3 == 0 else "wool"

    wool = bump(lambda a, h: not mask(a, h) and h > 0.05 and curl(a, h)[0] < 0.46, lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    # Museau clair et nez
    y = front(0, 9)  # noqa: F821
    snout = blocks(("white", (0, 2), (y - 2, y), (8, 10)), ("nose", (0, 1), (y - 3, y - 3), (10, 10)), ("nose", (0, 0), (y - 3, y - 3), (8, 8)))  # noqa: F821
    # Cornes : une spirale de verre à plat sur chaque tempe, en deux épaisseurs, un éclat clair tous les trois blocs
    # Sa face est plate, pour que la spirale se lise ; `side` = flanc de l'œuf à cet endroit
    edge = {}
    for i, j, k in solid():  # noqa: F821
        edge[(j, k)] = max(edge.get((j, k), 0), i)
    horn = {}
    for n in range(90):
        t = n / 89
        a = math.radians(60 + 480 * t)
        r = 6.4 - 5.2 * t
        cy, cz = 0.9 - r * math.cos(a), 13.0 + r * math.sin(a)
        fat = 1.5 - 0.75 * t
        for j in range(int(cy - fat) - 1, int(cy + fat) + 2):
            for k in range(int(cz - fat) - 1, int(cz + fat) + 2):
                if math.hypot(j + 0.5 - cy, k + 0.5 - cz) <= fat:
                    side = edge.get((j, k), 5)
                    for i in range(side, max(10 - int(abs(k - 13) / 1.9), side + 1) + 1):
                        horn.setdefault((i, j, k), "glow" if (t * 4) % 1 > 0.9 else "deep" if int(t * 12) % 2 else "glass")
    # Pied des cornes, sur le front
    root = blocks(("glass", (3, 6), (-3, 0), (18, 19)), ("deep", (2, 4), (-3, -1), (19, 20)))  # noqa: F821
    shards = blocks(  # noqa: F821
        ("glow", (-3, 2), (-2, 3), (21, 22)), ("glass", (-2, 1), (-1, 2), (22, 24)), ("deep", (-2, 0), (0, 2), (25, 26)), ("glass", (-1, 0), (1, 2), (27, 28)), ("deep", (-1, -1), (2, 2), (29, 29)),
        ("glass", (2, 3), (2, 3), (19, 23)), ("deep", (3, 3), (3, 3), (24, 25)), ("glass", (-4, -3), (3, 4), (19, 22)), ("deep", (-4, -4), (4, 4), (23, 24)),
    )
    colors = {
        "wool": "#A497B0", "light": "#C9BDD0", "dark": "#7D7090", "face": "#F0E2E4", "blush": "#F08FB4", "nose": "#7A4E86",
        "glass": "#382C54", "deep": "#43316A", "glow": "#C06BFF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("ObsidianRam", colors, paint, {**wool, **both({**snout, **horn, **root}), **shards})  # noqa: F821


def crab():
    # Bernard-l'ermite volcan : l'œuf est le crabe rentré dans sa coquille : frimousse rouge devant, roche en spirale
    # veinée de lave rose, cratère qui fume au sommet, une grosse pince et une petite de chaque côté
    face = decal(mirror([  # noqa: F821
        ".ddddd",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        "......",
        ".k..bb",
        "k.....",
    ]), -6, 14, {"k": "ink", "b": "blush", "d": "deep"})  # noqa: F821
    face.update({(-3, 12): "white", (2, 12): "white"})  # reflets, du même côté sur les deux yeux

    def mask(angle, h):
        return oval(angle, h, 62, 0.4, 0.33)  # noqa: F821

    def turn(angle, h):
        # Spirale : (place dans le tour, de 0 à 1, numéro de dalle)
        v = h * 5.2 + ((angle + 360) % 360) / 360
        return v % 1, int(v) * 7 + int(((angle + 360) % 360) / 33)

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or ("cream" if h < 0.24 else "red")  # noqa: F821
        at, n = turn(angle, h)
        if at < 0.2 and h > 0.12:
            return "lava" if n % 5 not in (1, 2) else "deep"
        return ("rock", "pale", "rock", "deep", "rock")[n * 3 % 5]

    slabs = bump(lambda a, h: not mask(a, h) and h > 0.05 and turn(a, h)[0] >= 0.2, lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    # Arche claire autour du visage : une rangée de pierres
    arch = bump(lambda a, h: not mask(a, h) and oval(a, h, 74, 0.4, 0.4) and h > 0.3, lambda a, h: "pale" if int((a + 360) / 11) % 2 else "rock")  # noqa: F821
    # Cratère : couronne crénelée, lac de lave, fumée
    crater = {}
    for k in range(16, 25):
        wide = 7.4 - 0.36 * (k - 16)
        for i in range(-8, 8):
            for j in range(-8, 8):
                r, a = math.hypot(i + 0.5, j + 0.5), math.degrees(math.atan2(j + 0.5, i + 0.5)) % 360
                tooth = int(a / 30) % 3
                if r > wide or (k > 22 and r > wide - 1.6 and k - 22 > tooth):
                    continue
                if r < wide - 1.6:
                    if k <= 22:
                        crater[(i, j, k)] = "lava"
                elif abs((a - 285 + 180) % 360 - 180) < 9 or abs((a - 75 + 180) % 360 - 180) < 9 or abs((a - 190 + 180) % 360 - 180) < 8:
                    crater[(i, j, k)] = "lava"  # coulées
                else:
                    crater[(i, j, k)] = ("pale", "rock", "deep")[(tooth + (k - 16) // 3) % 3]
    smoke = {**ball((0, 0, 24.5), 3.3, "smoke"), **ball((1.2, 1, 28), 2.5, "smoke"), **ball((-0.6, 1.5, 31), 1.7, "smoke")}  # noqa: F821

    def claw(s, size, z):
        # Pince dressée : paume ronde, deux doigts à bout clair qui se referment
        x = s * 9.5
        out = ball((x, -5, z), 2.3 * size, "red")  # noqa: F821
        for dx, tall in ((2.2, 4), (-1.9, 3)):
            for n in range(round((tall + 2) * size)):
                cx = x + s * (dx - (0.3 * max(0, n - 1) if dx > 0 else 0)) * size
                role = "cream" if n >= round(tall * size) - 1 else "red" if dx > 0 else "light"
                low = math.floor(cx - 0.5)
                for i in (low, low + 1, low + s * 1 + (s > 0)) if dx > 0 and n < tall * size else (low, low + 1):
                    for j in (-6, -5):
                        out[(i, j, round(z + 1.4 * size) + n)] = role
        return out

    colors = {
        "red": "#E5392F", "light": "#FF6A4A", "cream": "#FFE3C4", "blush": "#FF9FB0", "rock": "#75637A", "pale": "#9C879C", "deep": "#574760",
        "lava": "#FF4FA0", "smoke": "#F1E9EE", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("VolcanoCrab", colors, paint, {**slabs, **arch, **smoke, **crater, **claw(1, 1.15, 8), **claw(-1, 0.85, 8)})  # noqa: F821


def blaze(x, y, z, tall, fat, roles, lean=0.35, side=0.0):
    # Langue de feu en colonne, qui penche vers l'arrière : `roles` du pied à la pointe
    out = {}
    for n in range(tall):
        t = n / tall
        r = fat * (0.75 + 0.7 * t if t < 0.35 else 1.0 * (1 - t) / 0.65 + 0.12)
        cx, cy = x + side * n, y + lean * n * (1.25 - 0.8 * t)
        role = roles[0 if t < 0.22 else 1 if t < 0.48 else 2 if t < 0.74 else 3]
        for i in range(math.floor(cx - r), math.ceil(cx + r) + 1):
            for j in range(math.floor(cy - r), math.ceil(cy + r) + 1):
                if math.hypot(i + 0.5 - cx, j + 0.5 - cy) <= max(r, 0.72):
                    out[(i, j, z + n)] = role
    return out


def wolf():
    # Loup des flammes bleues : l'œuf est le loup roulé en boule, réveillé de mauvaise humeur : yeux en fente sous des
    # arcades lourdes, museau et crocs, oreilles dressées, crinière de feu du front à la nuque, pelage fendu de braise
    face = decal(mirror([  # noqa: F821
        "....ll",
        "..llll",
        ".lllgg",
        "lldggg",
        "ddgggd",
        ".dddd.",
    ]), -6, 15, {"l": "light", "d": "dark", "g": "glow"})  # noqa: F821

    def mask(angle, h):
        return oval(angle, h, 54, 0.46, 0.3)  # noqa: F821

    def shag(angle, h):
        # Mèches en quinconce, la pointe en bas : (dans la mèche, numéro)
        row = int(h * 6.5)
        at = (angle + 360 + (16 if row % 2 else 0)) / 32
        u, v = abs(at % 1 - 0.5), (h * 6.5) % 1
        return u < 0.14 + 0.4 * v, row * 3 + int(at)

    def crack(angle, h):
        # Fentes de braise en éclair sur les flancs
        side = abs((angle + 180) % 360 - 180)
        return any(abs(side - a - 13 * abs((h - b) * 9 % 2 - 1)) < 4.5 and b < h < b + 0.26 for a, b in ((84, 0.2), (122, 0.34)))

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or ("ash" if h < 0.36 else "coal")  # noqa: F821
        if crack(angle, h):
            return "glow"
        inside, n = shag(angle, h)
        return "dark" if not inside else "light" if n % 4 == 0 else "coal"

    fur = bump(lambda a, h: not mask(a, h) and not crack(a, h) and 0.05 < h < 0.8 and shag(a, h)[0], lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    # Museau carré, nez, babine sombre et crocs ; deux pattes griffues à la base
    y = front(0, 8)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("coal", (0, 2), (y - 3, y), (8, 9)), ("light", (0, 1), (y - 3, y), (10, 10)), ("ink", (0, 2), (y - 3, y), (7, 7)), ("ink", (0, 1), (y - 4, y - 4), (9, 10)),
        ("dark", (0, 2), (y - 2, y), (4, 4)), ("ink", (0, 1), (y - 2, y), (5, 6)), ("tooth", (2, 2), (y - 3, y - 3), (5, 6)), ("tooth", (2, 2), (y - 1, y - 1), (6, 6)), ("tooth", (0, 0), (y - 3, y - 3), (6, 6)),
    )
    low = front(4, 1)  # noqa: F821
    paws = blocks(("dark", (3, 6), (low - 2, low + 1), (0, 1)), ("coal", (3, 6), (low - 1, low + 1), (2, 2)), ("tooth", (3, 3), (low - 3, low - 3), (0, 0)), ("tooth", (5, 5), (low - 3, low - 3), (0, 0)))  # noqa: F821
    ears = blocks(  # noqa: F821
        ("coal", (3, 7), (-4, -2), (16, 18)), ("coal", (4, 7), (-4, -2), (19, 20)), ("coal", (5, 7), (-3, -2), (21, 22)), ("dark", (6, 7), (-3, -2), (23, 24)), ("dark", (7, 7), (-2, -2), (25, 25)),
        ("deep", (5, 6), (-4, -4), (17, 18)), ("blue", (6, 6), (-4, -4), (19, 20)),
    )
    # Crinière : chaque langue est une colonne qui penche vers l'arrière, foncée au pied, claire au bout
    mane = {}

    for x, y, z, tall, fat, side in (
        (0, -2.5, 17, 13, 2.2, 0), (2.6, -0.5, 17, 11, 1.9, 0.12), (-2.6, -0.5, 17, 12, 1.9, -0.12), (0, 1.6, 17, 14, 2.4, 0), (4.6, 1.8, 14, 11, 1.9, 0.2), (-4.6, 1.8, 14, 10, 1.9, -0.2),
        (2.4, 4.2, 15, 12, 2.0, 0.1), (-2.4, 4.4, 15, 11, 2.0, -0.1), (6.6, 2.6, 10, 10, 1.7, 0.22), (-6.6, 2.6, 10, 11, 1.7, -0.22), (0, 6.2, 13, 11, 1.9, 0), (4.8, 5.4, 10, 10, 1.7, 0.16), (-4.8, 5.4, 10, 10, 1.7, -0.16),
    ):
        mane.update(blaze(x, y, z, tall, fat, ("deep", "blue", "azure", "ice"), side=side))
    colors = {
        "coal": "#565C78", "light": "#7A829E", "dark": "#3C4157", "ash": "#AEB6CC", "tooth": "#F4F1E6",
        "deep": "#1E4FE0", "blue": "#2478F5", "azure": "#3FA6FF", "ice": "#8FDEFF", "glow": "#4FC3FF", "ink": "#0B0E1A",
    }
    return egg("BlueflameWolf", colors, paint, {**fur, **mane, **both({**snout, **paws, **ears})})  # noqa: F821


def phoenix():
    # Phénix : l'œuf est le phénix qui attend de renaître, les ailes croisées sur le poitrail, assis dans ses cendres :
    # plumes en écailles du rose profond à l'or, regard dur, bec crochu, crête de feu
    face = decal(mirror([  # noqa: F821
        "....dd",
        "..dddd",
        ".ddddm",
        ".dmmgg",
        ".mgggm",
        "..mmm.",
    ]), -6, 17, {"d": "deep", "m": "garnet", "g": "glow"})  # noqa: F821

    def neck(angle):
        # Bord haut des ailes : il plonge en V devant, jusqu'aux cendres
        a = abs((angle + 180) % 360 - 180)
        return 0.16 + 0.44 * min(1.0, a / 62) ** 0.75

    def scale(angle, h, high=8, wide=40):
        # Plumes en écailles, la pointe en bas : (sur la plume, près de la pointe, numéro)
        row = math.floor(h * high)
        at = (angle + 360 + (wide / 2 if row % 2 else 0)) / wide
        u, v = abs(at % 1 - 0.5), (h * high) % 1
        return u < 0.12 + 0.42 * v ** 0.7, v < 0.34, row

    def paint(angle, h, i, j, k):
        if h < 0.09:
            return "cinder" if (i * 3 + j * 5) % 4 == 0 else "ash"
        if h > neck(angle):
            if h < 0.46:
                return ("cream", "light")[(k // 2 + (i if i >= 0 else -1 - i) // 2) % 2]
            return seen(face, i, j, k) or ("rose" if abs((angle + 180) % 360 - 180) > 100 else "gold")  # noqa: F821
        inside, tip, row = scale(angle, h)
        shade = ("tip", "tip", "coral", "rose", "deep")[min(4, row)]  # une couleur par rang
        return "garnet" if not inside and row > 3 else "deep" if not inside else {"tip": "cream", "coral": "tip", "rose": "coral", "deep": "rose"}[shade] if tip else shade

    plumes = bump(lambda a, h: 0.09 < h < neck(a) and scale(a, h)[0], lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    edge = bump(lambda a, h: h > 0.12 and abs(h - neck(a)) < 0.03 and h < 0.57, lambda a, h: "light")  # noqa: F821
    # Bec crochu, en relief, et deux serres qui dépassent des cendres
    y = front(0, 13)  # noqa: F821
    beak = blocks(  # noqa: F821
        ("light", (0, 1), (y - 1, y), (14, 14)), ("garnet", (0, 1), (y - 3, y), (12, 13)), ("garnet", (0, 0), (y - 4, y), (11, 12)), ("garnet", (0, 0), (y - 5, y - 4), (10, 11)), ("garnet", (0, 0), (y - 5, y - 5), (9, 9)),
        ("deep", (0, 1), (y - 1, y + 1), (10, 10)),
    )
    low = front(3, 1)  # noqa: F821
    feet = blocks(*[("garnet", (i, i), (low - 2, low), (0, 1)) for i in (2, 4, 6)], *[("cream", (i, i), (low - 3, low - 3), (0, 0)) for i in (2, 4, 6)])  # noqa: F821
    # Nid de cendres : un bourrelet irrégulier
    nest = {}
    for n in range(26):
        a = math.radians(n * 360 / 26 + 4)
        r = 6.2 + 0.7 * math.sin(n * 2.4)
        for dx in (0, 1):
            for dz in range(1 + (n % 3 == 0) + (n % 2)):
                nest[(math.floor(math.sin(a) * r) + dx, math.floor(-math.cos(a) * r), dz)] = "coral" if n % 7 == 3 and dz == 1 else "cinder" if n % 3 == 1 else "ash"
    fire = ("deep", "rose", "coral", "tip")
    crest = {}
    for x, y, z, tall, fat, side in ((0, -1.5, 19, 9, 1.7, 0), (0, 1.2, 18, 12, 2.0, 0), (2.6, 0.4, 18, 9, 1.6, 0.14), (-2.6, 0.4, 18, 9, 1.6, -0.14), (0, 4.0, 16, 11, 1.9, 0), (3.6, 3.2, 15, 9, 1.6, 0.18), (-3.6, 3.2, 15, 9, 1.6, -0.18)):
        crest.update(blaze(x, y, z, tall, fat, fire, lean=0.5, side=side))
    colors = {
        "gold": "#FFB52E", "light": "#FFD873", "cream": "#FFF0C8", "rose": "#F23A7C", "deep": "#B31B5A", "garnet": "#6A1B45",
        "coral": "#FF7A5C", "tip": "#FFCB45", "glow": "#FFF3C4", "ash": "#8F859C", "cinder": "#6C627A",
    }
    return egg("Phoenix", colors, paint, {**nest, **plumes, **edge, **crest, **both({**beak, **feet})})  # noqa: F821


def behemoth():
    # Béhémoth de magma : l'œuf est le taureau ramassé sur lui-même : des dalles de roche noire en relief, la lave dans
    # leurs joints, yeux en fente sous une arcade lourde, mufle à l'anneau, grandes cornes et couronne d'orgues basaltiques
    face = decal(mirror([  # noqa: F821
        "..llll",
        "llllll",
        "lllppp",
        "llpppp",
        "ppxggg",
        "xxgggx",
        "xxxxx.",
    ]), -6, 17, {"l": "light", "p": "pale", "g": "glow", "x": "glass"})  # noqa: F821

    def mask(angle, h):
        return oval(angle, h, 52, 0.64, 0.26)  # noqa: F821

    def tile(angle, h):
        # Dalles en quinconce, séparées par des fentes : (sur la dalle, numéro)
        row = math.floor(h * 5.6 + 0.2)
        wide = (60, 45, 40, 45, 51.43, 72)[min(5, row)]
        at = (angle + 360 + (wide / 2 if row % 2 else 0)) / wide
        u, v = abs(at % 1 - 0.5) * wide / 45, (h * 5.6 + 0.2) % 1
        return u < 0.5 * wide / 45 - 0.085 and 0.14 < v < 0.96, row * 5 + int(at) % 7 * 3

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or "rock"  # noqa: F821
        inside, n = tile(angle, h)
        if not inside:
            # Pas de lave autour du visage : on ne verrait plus ses yeux
            return "dark" if abs((angle + 180) % 360 - 180) < 84 and 0.5 < h < 0.97 else "glow"
        if h < 0.2:
            return "scorch"
        return ("rock", "dark", "light", "rock", "dark")[n % 5]

    rock = bump(lambda a, h: not mask(a, h) and 0.03 < h < 0.9 and tile(a, h)[0], lambda a, h: paint(a, h, 99, 99, 99))  # noqa: F821
    # Mufle, naseaux de braise, anneau de bronze, défenses ; deux sabots fendus à la base
    y = front(0, 8)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("rock", (0, 3), (y - 2, y), (6, 9)), ("light", (0, 1), (y - 1, y), (10, 10)), ("dark", (0, 3), (y - 3, y - 3), (6, 8)), ("glow", (2, 2), (y - 4, y - 4), (8, 8)),
        ("ember", (0, 2), (y - 2, y), (5, 5)), ("dark", (0, 2), (y - 2, y), (3, 4)), ("tooth", (3, 3), (y - 3, y - 2), (4, 4)), ("tooth", (4, 4), (y - 3, y - 2), (4, 7)),
        ("bronze", (1, 1), (y - 4, y - 4), (6, 6)), ("bronze", (2, 2), (y - 4, y - 4), (4, 5)), ("bronze", (0, 1), (y - 4, y - 4), (3, 3)),
    )
    low = front(4, 1)  # noqa: F821
    hoof = blocks(("glass", (2, 3), (low - 2, low + 1), (0, 2)), ("glow", (4, 4), (low - 1, low + 1), (0, 1)), ("glass", (5, 6), (low - 2, low + 1), (0, 2)), ("light", (2, 6), (low - 1, low + 1), (3, 3)))  # noqa: F821
    # Cornes : des boules de briques le long d'une courbe, de plus en plus fines et brûlantes
    horn = {}
    line = ((5.5, -2.0, 15.0), (8.6, -2.6, 15.0), (11.2, -3.6, 16.4), (12.4, -4.8, 19.2), (11.6, -5.6, 22.6), (10.4, -6.0, 25.0))
    steps = 60
    for n in range(steps + 1):
        t = n / steps * (len(line) - 1)
        a = min(len(line) - 2, int(t))
        c = [p + (q - p) * (t - a) for p, q in zip(line[a], line[a + 1])]
        t = n / steps
        r = 2.1 * (1 - t ** 1.8) + 0.45
        role = "glow" if 0.2 < t < 0.25 or 0.52 < t < 0.57 or t > 0.84 else "glass" if t < 0.55 else "ember" if t < 0.72 else "molten"
        for i in range(math.floor(c[0] - r), math.ceil(c[0] + r) + 1):
            for j in range(math.floor(c[1] - r), math.ceil(c[1] + r) + 1):
                for k in range(math.floor(c[2] - r), math.ceil(c[2] + r) + 1):
                    if math.dist((i + 0.5, j + 0.5, k + 0.5), c) <= r and i >= 0:
                        horn[(i, j, k)] = role
    # Couronne : des fûts serrés, quelques-uns pleins de lave
    crown = {}
    for n, (i, j, top) in enumerate(((-1, 0, 27), (2, 0, 24), (-4, 0, 25), (-3, 3, 23), (0, 3, 25), (3, 3, 22), (-1, -3, 23), (2, -3, 21), (-4, -3, 21), (-6, 3, 20), (-2, 6, 20), (1, 6, 21), (5, 0, 20))):
        for a in range(3):
            for b in range(3):
                for k in range(13, top + 1):
                    last = k == top
                    hot = n in (1, 2, 6, 10, 12)
                    crown[(i + a, j + b, k)] = ("glow" if hot and a == 1 and b == 1 else "light") if last else "glow" if hot and a == 1 and b == 0 and top - k < 4 else ("rock", "dark")[n % 2]
    colors = {
        "rock": "#574550", "light": "#7E6168", "dark": "#43343F", "pale": "#B0938F", "scorch": "#7A3038", "glass": "#3A2B3C",
        "ember": "#A81E22", "molten": "#F0421C", "glow": "#FF3A1E", "tooth": "#F3E6D2", "bronze": "#E5A23A",
    }
    return egg("MagmaBehemoth", colors, paint, {**rock, **crown, **both({**horn, **snout, **hoof})})  # noqa: F821


EGGS = {
    "AshBat": bat,
    "BasaltArmadillo": armadillo,
    "BlueflameWolf": wolf,
    "FireSalamander": salamander,
    "MagmaBehemoth": behemoth,
    "ObsidianRam": ram,
    "Phoenix": phoenix,
    "VolcanoCrab": crab,
}
