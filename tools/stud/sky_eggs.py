# Œufs des Cimes célestes (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def wolpertinger():
    # Wolpertinger : l'œuf est le lièvre roulé en boule : gros yeux, museau crème et deux crocs, jabot crème en pointes,
    # ses petites ailes sarcelle plaquées sur les flancs, oreilles ouvertes, bois à la pointe de cristal
    face = decal(mirror([  # noqa: F821
        "..ccc.",
        "......",
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "cc...b",
        "ccc.bb",
        "kkc...",
        ".w....",
        ".w....",
    ]), -6, 16, {"k": "ink", "c": "cream", "b": "inner", "w": "white"})  # noqa: F821
    face.update({(-5, 13): "white", (2, 13): "white"})  # reflets, du même côté sur les deux yeux

    def wing(angle, h):
        # Trois rangs de plumes sur le flanc, plus longues vers l'arrière ; None en dehors de l'aile
        a = abs(angle)
        if not 52 < a < 138:
            return None
        low = 0.17 + 0.10 * abs(math.sin(math.radians((a - 52) * 5.3))) + 0.10 * (138 - a) / 86
        top = 0.56 - 0.12 * ((a - 95) / 43) ** 2
        if not low < h < top:
            return None
        return "cream" if h < low + 0.07 else "deep" if h > top - 0.09 else "teal"

    def paint(angle, h, i, j, k):
        a = abs(angle)
        if a < 46 and h < 0.31 - 0.08 * abs(math.sin(math.radians(angle * 4.2))):
            return "cream"
        if a > 128 and 0.5 < h < 0.9 and (int(angle // 15) + k) % 4 == 0:
            return "light"
        if h < 0.06 or (a > 140 and h < 0.95):
            return "dark"
        return seen(face, i, j, k) or ("dark" if h > 0.93 else "coat")  # noqa: F821

    wings = bump(lambda a, h: wing(a, h) is not None, wing)  # noqa: F821
    # Jabot : mèches en relief sous le menton
    ruff = bump(lambda a, h: abs(a) < 34 and 0.14 + 0.06 * abs(math.sin(math.radians(a * 5))) < h < 0.26, lambda a, h: "cream")  # noqa: F821
    crown = blocks(  # noqa: F821
        # Bois : le merrain s'ouvre, un andouiller vers le dedans ; pointes de cristal
        ("horn", (2, 3), (-2, -1), (18, 20)), ("horn", (3, 4), (-2, -1), (21, 22)), ("horn", (5, 6), (-2, -1), (22, 24)),
        ("glow", (6, 6), (-2, -1), (25, 27)), ("horn", (2, 2), (-2, -1), (21, 23)), ("glow", (2, 2), (-2, -1), (24, 25)),
        # Oreilles ouvertes sur les côtés
        ("coat", (6, 8), (0, 1), (15, 17)), ("coat", (8, 10), (0, 1), (16, 19)), ("dark", (11, 12), (0, 1), (18, 20)), ("dark", (13, 13), (0, 1), (20, 21)),
        ("inner", (8, 10), (-1, -1), (17, 18)),
    )
    y = front(0, 9)  # noqa: F821
    nose = blocks(("cream", (0, 1), (y - 1, y - 1), (9, 9)), ("ink", (0, 1), (y - 1, y - 1), (8, 8)), ("inner", (0, 0), (y - 2, y - 1), (10, 10)), ("white", (1, 1), (y - 1, y - 1), (6, 7)))  # noqa: F821
    tail = ball((0, 8.6, 5), 2.6, "cream")  # noqa: F821
    colors = {
        "coat": "#D98545", "light": "#F2AE6C", "dark": "#A85C33", "cream": "#FFF0D6", "inner": "#FF9E8C", "horn": "#7A4A3A", "deep": "#1F6F86", "teal": "#2FA6A8",
        "glow": "#4FD2FF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Wolpertinger", colors, paint, {**wings, **ruff, **tail, **both({**crown, **nose})})  # noqa: F821


def alicanto():
    # Alicanto : l'œuf bleu nuit qui a avalé de l'or : grands yeux cerclés d'or comme des lunettes, petit bec, ventre en losanges
    # d'or où luisent quelques pépites, ailes pliées à bout de cuivre, huppe à pointes de lumière, éventail de plumes peint dans le dos
    face = decal(mirror([  # noqa: F821
        "..ddd.",
        ".ggggg",
        ".gkkkg",
        ".gkkkg",
        ".gkkkg",
        ".gkkkg",
        ".ggggg",
        "....pp",
    ]), -6, 16, {"k": "ink", "g": "gold", "d": "dark", "p": "blush"})  # noqa: F821
    face.update({(-5, 14): "white", (2, 14): "white"})  # reflets, du même côté sur les deux yeux

    def belly(angle, h):
        # Ventre d'or en ovale, bord festonné ; losanges plus clairs et quelques pépites qui luisent
        a = abs(angle)
        top = 0.46 - 0.16 * (a / 58) ** 2 + 0.025 * math.cos(math.radians(angle * 9))
        return a < 58 and 0.08 < h < top

    def wing(angle, h):
        # Aile pliée sur le flanc : couverture claire, rémiges bleu nuit à bout de cuivre vers l'arrière
        a = abs(angle)
        if not 62 < a < 140:
            return None
        top = 0.6 - 0.1 * ((a - 80) / 60) ** 2
        low = 0.24 + 0.16 * (a - 62) / 78 + 0.05 * abs(math.sin(math.radians(a * 6)))
        if not low < h < top:
            return None
        if a > 124:
            return "metal"
        return "light" if h > top - 0.1 else "navy"

    def fan(angle, h):
        # Éventail peint dans le dos : plumes en rayons depuis le bas, bout de cuivre festonné, un œil d'or par plume
        side = (180 - abs(angle)) * (1 if angle >= 0 else -1)
        x, y = side / 62, (h - 0.08) / 0.86
        rr, ray = math.hypot(x, y), math.degrees(math.atan2(x, y))
        if y <= 0 or rr > 1.0 or abs(ray) > 72:
            return None
        n = round(ray / 18)
        edge = abs(ray - n * 18) > 7.5
        if rr > 0.8 + 0.06 * math.cos(math.radians((ray - n * 18) * 10)):
            return "metal"
        if 0.56 < rr < 0.7 and not edge:
            return "gold"
        return "dark" if edge else "light" if n % 2 else "navy"

    def paint(angle, h, i, j, k):
        if belly(angle, h):
            if (i * 7 + k * 5) % 29 == 0:
                return "glow"
            return "pale" if (i + k) % 4 == 0 or (i - k) % 4 == 0 else "gold"
        if h < 0.06:
            return "dark"
        tail = fan(angle, h)
        if tail:
            return tail
        return seen(face, i, j, k) or ("dark" if h > 0.9 else "navy")  # noqa: F821

    wings = bump(lambda a, h: wing(a, h) is not None, wing)  # noqa: F821
    crown = blocks(  # noqa: F821
        # Huppe : une plume droite au milieu, une de chaque côté qui s'écarte ; pointes qui luisent
        ("light", (0, 0), (-1, 0), (20, 23)), ("glow", (0, 0), (-1, 0), (24, 25)),
        ("light", (2, 2), (-1, 0), (19, 21)), ("light", (3, 3), (-1, 0), (22, 22)), ("glow", (3, 4), (-1, 0), (23, 23)),
    )
    y = front(0, 10)  # noqa: F821
    beak = blocks(("beak", (0, 0), (y - 2, y - 1), (9, 10)), ("beak", (0, 0), (y - 3, y - 3), (9, 9)))  # noqa: F821
    colors = {
        "navy": "#2C3F92", "light": "#4A63C4", "dark": "#1F2C6A", "gold": "#F5B73A", "pale": "#FFE08A", "metal": "#E39A3B",
        "beak": "#C97A2E", "blush": "#FF8FA6", "glow": "#FFC23A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Alicanto", colors, paint, {**wings, **both({**crown, **beak})})  # noqa: F821


def dahu():
    # Dahu : un nuage de laine rose en forme d'œuf, la tête crème qui en dépasse : sourcil levé, barbichette, fleur au coin des lèvres,
    # cornes enroulées à pointe de lumière, oreilles tombantes, cloche au cou, gentianes dans la laine
    face = decal(mirror([  # noqa: F821
        ".kkk..",
        ".kkk..",
        ".kkk..",
        ".kkk..",
        "....bb",
    ]), -6, 13, {"k": "ink", "b": "blush"})  # noqa: F821
    face.update({(-4, 13): "white", (1, 13): "white"})  # reflets, du même côté sur les deux yeux

    def bare(angle, h):
        # La tête : un ovale crème dans la laine
        return (angle / 54) ** 2 + ((h - 0.585) / 0.235) ** 2 < 1

    def puff(angle, h):
        # Boules de laine en quinconce : vrai au milieu de chacune, faux dans les creux
        row = int(h / 0.165)
        turn = angle + (22 if row % 2 else 0)
        u = (turn % 44) / 44 - 0.5
        v = (h / 0.165) % 1 - 0.5
        return (u / 0.46) ** 2 + (v / 0.46) ** 2 < 1

    def wool(angle, h):
        return "light" if h > 0.66 else "dark" if h < 0.2 else "wool"

    def paint(angle, h, i, j, k):
        if bare(angle, h):
            return seen(face, i, j, k) or "cream"  # noqa: F821
        return "wool" if h > 0.66 else "dark"

    fleece = bump(lambda a, h: h < 0.93 and not bare(a, h) and puff(a, h), wool)  # noqa: F821

    def bloom(angle, h):
        # Gentianes sur la laine : quatre pétales et un cœur qui luit, en brique
        for a0, h0 in ((78, 0.36), (-84, 0.5), (128, 0.6), (-140, 0.32), (176, 0.48)):
            da = (angle - a0 + 180) % 360 - 180
            u, v = da * 0.125, (h - h0) * 20
            if abs(u) < 0.7 and abs(v) < 0.7:
                return "glow"
            if (abs(u) < 0.7 and abs(v) < 1.8) or (abs(v) < 0.7 and abs(u) < 1.8):
                return "petal"
        return None

    blooms = bump(lambda a, h: bloom(a, h) is not None, bloom)  # noqa: F821
    crown = blocks(  # noqa: F821
        # Cornes : elles montent, s'écartent et retombent ; la pointe luit
        ("horn", (1, 4), (-3, 0), (18, 19)), ("horn", (2, 4), (-2, 0), (20, 21)), ("horn", (2, 5), (-2, 1), (22, 22)), ("horn", (3, 6), (-1, 1), (23, 23)),
        ("horn", (4, 8), (-1, 1), (24, 25)), ("horn", (7, 9), (0, 2), (22, 24)), ("glow", (8, 9), (0, 2), (20, 21)), ("glow", (9, 9), (1, 2), (18, 19)),
        # Oreilles qui tombent
        ("cream", (7, 9), (-3, -2), (12, 13)), ("cream", (9, 10), (-3, -2), (11, 12)), ("blush", (8, 9), (-4, -4), (12, 12)),
    )
    y = front(0, 9)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("cream", (0, 2), (y - 2, y), (8, 10)), ("blush", (0, 0), (y - 3, y - 2), (10, 10)), ("cream", (0, 0), (y - 2, y - 1), (6, 7)),
        # Toupet de laine sur le front
        ("light", (0, 2), (y + 0, y + 1), (16, 18)), ("light", (3, 4), (y + 1, y + 2), (16, 17)),
    )
    extra = blocks(  # noqa: F821
        # Bouche, fleur au coin des lèvres, cloche
        ("ink", (-1, 1), (y - 3, y - 3), (8, 8)), ("petal", (3, 3), (y - 3, y - 3), (7, 9)), ("petal", (2, 4), (y - 3, y - 3), (8, 8)), ("glow", (3, 3), (y - 4, y - 4), (8, 8)),
        ("bell", (-2, 1), (y - 2, y - 1), (3, 3)), ("bell", (-1, 0), (y - 2, y - 1), (4, 5)), ("horn", (-1, 0), (y - 2, y - 1), (2, 2)),
    )
    colors = {
        "wool": "#FF86B8", "light": "#FFB3D4", "dark": "#E05C98", "cream": "#FFE8CC", "horn": "#A86F48", "blush": "#FF7F9E", "petal": "#5B4BE0", "bell": "#F2B134",
        "glow": "#B56BFF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Dahu", colors, paint, {**fleece, **blooms, **both({**crown, **snout}), **extra})  # noqa: F821


def pegasus():
    # Pégase : une coquille bleu roi où l'aurore boréale ondule en rideaux, la tête devant (museau glacé, éclat vert au front), deux ailes
    # repliées sur les côtés, le toupet et la crinière au sommet, un harnais d'or en bas
    face = decal(mirror([  # noqa: F821
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "..kkk.",
    ]), -6, 13, {"k": "ink"})  # noqa: F821
    face.update({(-5, 13): "white", (2, 13): "white"})  # reflets, du même côté sur les deux yeux

    def veil(angle, h):
        # Rideaux d'aurore sur le dos : hauteur du bas du voile selon l'angle, puis vert, turquoise et violet en montant
        low = 0.36 + 0.08 * math.sin(math.radians(angle * 4)) + 0.04 * math.sin(math.radians(angle * 7))
        u = (h - low) / 0.4
        if abs(angle) < 62 or not 0 <= u < 1:
            return None
        return "green" if u < 0.42 else "teal" if u < 0.72 else "violet"

    def paint(angle, h, i, j, k):
        if k == 3:
            return "gold"
        return seen(face, i, j, k) or veil(angle, h) or ("dark" if h < 0.15 else "coat")  # noqa: F821

    # Ailes repliées : trois rangs de plumes en relief, le bout vers l'arrière et clair
    def wing(angle, h):
        a = abs(angle)
        return 66 < a < 140 and abs(h - (0.46 + (a - 66) * 0.0016)) < 0.2 - (a - 66) * 0.0016

    def plume(angle, h):
        a = abs(angle)
        return "glow" if a > 126 else "sky" if a > 92 + 10 * (int(h * 20) % 2) else "coat"

    wings = thick(bump(wing, plume), 1)  # noqa: F821
    y = front(0, 9)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("ice", (0, 2), (y - 2, y), (7, 9)), ("ice", (0, 1), (y - 2, y), (10, 10)), ("ink", (1, 1), (y - 3, y - 3), (9, 9)), ("ink", (0, 0), (y - 3, y - 3), (7, 7)),
        ("ice", (0, 0), (y, y + 1), (11, 13)),
    )
    crown = blocks(  # noqa: F821
        ("coat", (3, 5), (-2, -1), (17, 19)), ("coat", (4, 5), (-2, -1), (20, 20)), ("coat", (5, 5), (-2, -1), (21, 21)), ("sky", (4, 4), (-3, -3), (18, 19)),
    )
    mane = blocks(  # noqa: F821
        ("green", (-1, 0), (-5, 3), (19, 20)), ("green", (-1, 0), (-3, 2), (21, 21)), ("teal", (-1, 0), (3, 6), (19, 19)), ("teal", (-1, 0), (4, 7), (17, 18)), ("violet", (-1, 0), (7, 8), (15, 17)),
        ("green", (-2, 1), (-6, -5), (18, 19)), ("teal", (-3, 2), (-7, -6), (16, 17)),
        ("glow", (-1, 0), (y, y + 1), (14, 14)),
        ("gold", (-1, 0), (y - 1, y + 1), (3, 4)), ("glow", (-1, 0), (y - 2, y - 2), (3, 4)),
    )
    colors = {
        "coat": "#2F63E6", "dark": "#2347B0", "sky": "#8CC6FF", "ice": "#BFE3FF", "green": "#34DE8A", "teal": "#22BFC0", "violet": "#8A5CF0",
        "gold": "#F5B83A", "glow": "#4DFFA0", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Pegasus", colors, paint, {**wings, **both({**crown, **snout}), **mane})  # noqa: F821


def cloud_whale():
    # Baleine des nuages : l'œuf est la baleine toute ronde, ventre crème plissé sous un grand sourire ; l'île la coiffe (herbe qui déborde,
    # arbre rose), une cascade tombe de chaque côté, nageoires sur les flancs et losanges roses dans le dos
    face = decal(mirror([  # noqa: F821
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "......",
        ".....l",
        "lllll.",
    ]), -6, 13, {"k": "ink", "l": "lip"})  # noqa: F821
    face.update({(-5, 13): "white", (2, 13): "white", (-3, 10): "white", (4, 10): "white"})  # grands reflets puis petits

    def paint(angle, h, i, j, k):
        a = abs(angle)
        drip = 0.83 - 0.05 * (int((angle + 180) / 16) % 3)
        if h > drip:
            return "grass"
        if 80 < a < 101 and h > 0.3:
            return "light" if int(a) % 3 == 0 and (k + int(a)) % 5 < 3 else "water"
        drawn = seen(face, i, j, k)  # noqa: F821
        if drawn:
            return drawn
        if spot(angle, h, ((126, 0.6),), 1.5) or spot(angle, h, ((150, 0.46), (157, 0.7)), 1.05):  # noqa: F821
            return "glow"
        return "cream" if h < 0.31 else "teal"

    # Plis du ventre, en relief, et écume au pied des cascades
    folds = bump(lambda angle, h: abs(angle) < 50 and 0.1 < h < 0.27 and int((angle + 50) / 10) % 2 == 0, "cream")  # noqa: F821
    foam = thick(bump(lambda angle, h: 78 < abs(angle) < 106 and 0.25 < h < 0.33, "white"), 1)  # noqa: F821
    fin = blocks(("teal", (8, 10), (-4, -2), (6, 7)), ("light", (10, 12), (-3, -1), (5, 6)))  # noqa: F821
    tail = blocks(("teal", (-1, 0), (8, 9), (7, 9)), ("teal", (-3, 2), (9, 10), (9, 10)), ("light", (-5, -3), (9, 10), (10, 11)), ("light", (2, 4), (9, 10), (10, 11)))  # noqa: F821
    tree = {
        **blocks(("trunk", (-1, 0), (0, 1), (18, 22))),  # noqa: F821
        **ball((2.4, 0.9, 23.4), 2.3, "bloom", 0.8), **ball((-2.6, 0.5, 23.8), 2.4, "bloom", 0.8), **ball((0, 0.6, 25.0), 2.9, "bloom", 0.8),  # noqa: F821
        **blocks(("glow", (-3, -3), (-2, -2), (23, 23)), ("glow", (0, 0), (-3, -3), (25, 25)), ("glow", (3, 3), (-2, -2), (23, 23)), ("glow", (-1, -1), (3, 3), (25, 25))),  # noqa: F821
    }
    colors = {
        "teal": "#1FB5B8", "light": "#8BE6E0", "cream": "#FFF0D2", "lip": "#0F6170", "grass": "#6CCB4A", "water": "#3FA9F5", "trunk": "#7A4A3A",
        "bloom": "#FF7FB2", "glow": "#FF5FA8", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("CloudWhale", colors, paint, {**folds, **foam, **both(fin), **tail, **tree})  # noqa: F821


def thunder_tiger():
    # Tigre-foudre : l'œuf gronde. Violet d'orage, yeux jaunes en fente sous de lourds sourcils, museau lilas aux deux crocs, éclair au
    # front ; des éclairs en dents de scie descendent sur les flancs et le dos, un bandeau de nuages noirs le ceint sur les côtés
    face = decal(mirror([  # noqa: F821
        "....kk",
        "..kkkk",
        ".kkkgg",
        "..kgkg",
        "..ggkg",
        "...gg.",
    ]), -6, 15, {"g": "glow", "k": "ink"})  # noqa: F821

    shape = ("..###", "..##.", ".###.", ".##..", "#####", "..###", "..##.", ".##..", ".##..", ".#...")

    def bolt(angle, h, k):
        # Grands éclairs dessinés brique à brique sur les flancs et le dos : (angle, première ligne)
        for c, top in ((82, 11), (136, 15), (180, 16)):
            turn = angle % 360 if c == 180 else abs(angle)
            col = math.floor((turn - c) * radius(h) * 0.01745 + 2.5)  # noqa: F821
            if 0 <= top - k < len(shape) and 0 <= col < 5 and shape[top - k][col] == "#":
                return True
        return False

    def paint(angle, h, i, j, k):
        return seen(face, i, j, k) or ("bolt" if bolt(angle, h, k) else "dark" if h < 0.1 else "coat")  # noqa: F821

    # Nuages d'orage en relief sur les côtés, là où naissent les ailes, et plumes-éclairs qui en sortent vers l'arrière
    cloud = {}
    for x, y, z, r, role in ((8.2, 0.6, 10.2, 2.3, "storm"), (8.6, 2.6, 11.6, 2.0, "stormDark"), (7.4, 2.8, 9.0, 1.9, "stormDark"), (9.2, 1.6, 12.8, 1.5, "storm")):
        cloud.update(ball((x, y, z), r, role))  # noqa: F821
    sparks = blocks(  # noqa: F821
        ("glow", (9, 9), (4, 5), (12, 13)), ("glow", (9, 9), (6, 7), (13, 14)), ("glow", (9, 9), (7, 8), (15, 15)),
        ("glow", (8, 8), (4, 6), (10, 10)), ("glow", (8, 8), (6, 8), (11, 11)),
    )
    y = front(0, 8)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("lilac", (0, 3), (y - 2, y), (8, 9)), ("lilac", (0, 2), (y - 1, y), (10, 10)), ("ink", (0, 1), (y - 3, y - 2), (9, 10)),
        ("maw", (0, 2), (y, y), (5, 7)), ("maw", (0, 2), (y - 1, y - 1), (6, 7)), ("tongue", (0, 1), (y - 1, y - 1), (5, 5)), ("lilac", (0, 2), (y - 2, y), (3, 4)),
        ("white", (2, 2), (y - 2, y - 2), (6, 7)), ("white", (1, 1), (y - 2, y - 2), (5, 5)), ("lilac", (5, 6), (y + 1, y + 2), (6, 7)), ("lilac", (6, 7), (y + 2, y + 3), (8, 9)),
    )
    ears = blocks(("coat", (3, 6), (-2, 0), (16, 19)), ("coat", (4, 5), (-2, 0), (20, 20)), ("lilac", (4, 5), (-3, -3), (17, 19)))  # noqa: F821
    top = front(0, 15)  # noqa: F821
    mark = blocks(  # noqa: F821
        ("glow", (0, 1), (top - 1, top), (16, 16)), ("glow", (-1, 0), (top - 1, top), (15, 15)), ("glow", (0, 0), (top - 1, top), (14, 14)), ("glow", (-1, -1), (top - 1, top), (13, 13)),
        ("dark", (-1, 0), (-3, 4), (20, 20)), ("dark", (-1, 0), (-1, 2), (21, 21)),
    )
    colors = {
        "coat": "#5B34B5", "dark": "#3E2288", "lilac": "#D3BEFF", "bolt": "#FFC41F", "storm": "#7480A6", "stormDark": "#4A5376",
        "glow": "#FFE22E", "ink": "#1E1038", "maw": "#5A1030", "tongue": "#FF6F91", "white": "#FFF6E0",
    }
    return egg("ThunderTiger", colors, paint, {**both({**cloud, **sparks, **ears, **snout}), **mark})  # noqa: F821


def storm_roc():
    # Roc des tempêtes : la tête du rapace en œuf. Plumage ardoise en écailles, poitrail clair, regard rouge sous de lourdes arcades, gros
    # bec crochu, cornes de plumes à pointe rouge, ailes repliées à pointes rouges
    face = decal(mirror([  # noqa: F821
        "....kk",
        "..kkkk",
        ".kkkgg",
        "..kgkg",
        "..kggk",
        "...kk.",
    ]), -6, 15, {"g": "glow", "k": "ink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        a = abs(angle)
        if a < 48 - 30 * max(0, h - 0.45) and h < 0.62:
            return "steel" if (k + (i // 2)) % 4 == 0 else "pale"
        # Écailles : une brique claire sur le bord de chaque plume, en quinconce
        return "steel" if k % 3 == 0 and (round(angle / 11) + (k // 3) % 2) % 2 == 0 else "dark" if h > 0.86 else "slate"

    y = front(0, 9)  # noqa: F821
    beak = blocks(  # noqa: F821
        ("beak", (0, 1), (y - 3, y), (9, 10)), ("beak", (0, 0), (y - 3, y), (11, 11)), ("beak", (0, 1), (y - 4, y - 4), (9, 10)), ("ink", (0, 0), (y - 5, y - 5), (8, 10)), ("ink", (0, 0), (y - 5, y - 5), (7, 7)),
        ("maw", (0, 1), (y - 1, y), (8, 8)), ("maw", (0, 0), (y - 2, y - 2), (8, 8)), ("beak", (0, 1), (y - 2, y), (7, 7)),
    )
    horns = blocks(  # noqa: F821
        ("dark", (3, 5), (-2, 0), (17, 18)), ("dark", (4, 6), (-1, 1), (19, 19)), ("dark", (5, 6), (0, 1), (20, 20)), ("red", (6, 7), (0, 2), (21, 21)), ("red", (7, 7), (1, 2), (22, 22)),
        ("steel", (6, 7), (0, 2), (15, 16)), ("steel", (8, 8), (1, 3), (16, 17)),
    )
    crest = blocks(("dark", (-1, 0), (-3, 2), (20, 20)), ("dark", (-1, 0), (-1, 3), (21, 21)), ("red", (-1, 0), (1, 4), (22, 22)))  # noqa: F821
    wings = blocks(  # noqa: F821
        ("dark", (9, 9), (-2, 5), (11, 13)), ("steel", (9, 9), (-2, 5), (9, 10)), ("slate", (9, 9), (0, 6), (6, 8)), ("slate", (10, 10), (0, 5), (8, 12)),
        ("red", (9, 9), (0, 1), (4, 5)), ("red", (9, 9), (3, 4), (3, 5)), ("red", (9, 9), (6, 7), (4, 6)), ("red", (9, 9), (7, 8), (8, 9)),
    )
    colors = {
        "slate": "#4A5878", "dark": "#2B3450", "steel": "#7286AD", "pale": "#C3CFE6", "red": "#C8243C", "beak": "#F0A232", "ink": "#171425",
        "glow": "#FF3A24", "maw": "#5A1030",
    }
    return egg("StormRoc", colors, paint, {**both({**wings, **horns, **beak}), **crest})  # noqa: F821


def zenith_dragon():
    # Dragon du zénith : sa tête en œuf. Écailles bleu nuit bordées d'or, plastron doré, arcades d'or sur un regard orange, museau à crocs,
    # grandes cornes claires, et le soleil brisé derrière la nuque
    face = decal(mirror([  # noqa: F821
        "....lll",
        "..lllll",
        "lllkkgk",
        ".llkggk",
        ".kkgkgk",
        "..kggk.",
        "...kk..",
    ]), -7, 17, {"g": "glow", "k": "ink", "l": "gold"})  # noqa: F821

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        a = abs(angle)
        if a < 40 and h < 0.4:  # plastron en plaques
            return "goldLight" if k % 3 else "gold"
        row = (round(angle / 11) + (k // 3) % 2) % 2
        if a < 78 and 0.4 < h < 0.82:  # joues unies : le regard ressort
            return "night"
        return "gold" if k % 6 == 0 and row == 0 else "royal" if k % 3 == 0 and row == 0 else "night"

    y = front(0, 9)  # noqa: F821
    snout = blocks(  # noqa: F821
        ("royal", (0, 2), (y - 4, y), (9, 10)), ("royal", (0, 1), (y - 3, y), (11, 11)), ("gold", (0, 0), (y - 4, y), (11, 11)), ("gold", (0, 0), (y - 4, y - 4), (12, 12)), ("ink", (1, 1), (y - 5, y - 5), (10, 10)),
        ("royal", (0, 1), (y - 5, y - 5), (9, 9)), ("maw", (0, 1), (y - 3, y), (8, 8)), ("tooth", (2, 2), (y - 4, y - 4), (7, 8)), ("tooth", (2, 2), (y - 2, y - 2), (8, 8)), ("royal", (0, 1), (y - 3, y), (7, 7)), ("gold", (0, 0), (y - 3, y - 2), (5, 6)),
    )
    horns = blocks(  # noqa: F821
        ("goldLight", (4, 5), (-1, 1), (17, 18)), ("goldLight", (6, 7), (0, 2), (18, 19)), ("goldLight", (7, 8), (1, 2), (20, 21)), ("goldLight", (7, 7), (1, 1), (22, 23)),
        ("gold", (9, 9), (-2, 0), (11, 12)), ("gold", (10, 10), (-1, 1), (12, 12)), ("gold", (11, 11), (0, 1), (13, 13)), ("gold", (9, 9), (-2, 0), (8, 8)), ("gold", (10, 10), (-1, 1), (8, 8)),
    )
    # Soleil brisé : un arc d'éclats derrière la tête, séparés par des vides
    sun = blocks(  # noqa: F821
        ("glow", (0, 1), (5, 6), (18, 20)), ("glow", (3, 4), (5, 6), (17, 18)), ("gold", (0, 2), (5, 6), (22, 22)), ("gold", (0, 1), (5, 6), (23, 23)), ("gold", (0, 0), (5, 6), (24, 25)),
        ("gold", (4, 5), (5, 6), (20, 21)), ("gold", (6, 6), (5, 6), (22, 22)), ("gold", (5, 5), (5, 6), (22, 22)), ("gold", (7, 7), (5, 6), (23, 23)),
        ("gold", (7, 8), (5, 6), (16, 17)), ("gold", (9, 9), (5, 6), (16, 18)), ("gold", (10, 10), (5, 6), (17, 17)), ("ember", (0, 2), (5, 6), (16, 17)), ("ember", (3, 6), (5, 6), (15, 16)),
    )
    colors = {
        "night": "#222F74", "royal": "#4866D2", "gold": "#F0AE2C", "goldLight": "#FFD468", "ink": "#171425", "glow": "#FF8A1C", "ember": "#D9701F", "maw": "#5A1030", "tooth": "#FFF6E0",
    }
    return egg("ZenithDragon", colors, paint, both({**sun, **horns, **snout}))  # noqa: F821


EGGS = {
    "Alicanto": alicanto,
    "CloudWhale": cloud_whale,
    "Dahu": dahu,
    "Pegasus": pegasus,
    "ThunderTiger": thunder_tiger,
    "ZenithDragon": zenith_dragon,
    "StormRoc": storm_roc,
    "Wolpertinger": wolpertinger,
}
