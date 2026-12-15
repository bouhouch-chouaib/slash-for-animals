# Œufs du Royaume des bonbons (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def gingerbread_man():
    # Bonhomme de pain d'épices : le biscuit roulé en boule. Pâte caramel, une bande plus cuite qui fait le tour sur les
    # côtés comme le bord du biscuit ; en haut, le visage en glaçage menthe (sourcils narquois, sourire en coin) et un
    # zigzag de glaçage ; devant, trois boutons en sucre d'orge rouge cerise ; deux bras ronds sur les côtés
    face = decal([  # noqa: F821
        "........mmm.",
        ".mmm........",
        "..kw....kw..",
        "..kk....kk..",
        ".p........p.",
        ".m.......mm.",
        "..mm...mm...",
        "....mmm.....",
    ], -6, 17, {"m": "icing", "k": "ink", "w": "white", "p": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Zigzag de glaçage autour du haut
        step = int((angle + 360) / 9) % 2
        if (k == 18 and step) or (k == 19 and not step):
            return "icing"
        if 72 < abs(angle) < 108:
            return "edge"
        return "cookie"

    buttons = {}
    for top in (8, 5, 2):
        buttons.update(stamp(["wg", "gw"], -1, top, {"g": "glow", "w": "white"}))  # noqa: F821
    arms = both({**ball((8.9, -0.5, 8.0), 1.8, "cookie"), **ball((9.6, -0.9, 7.6), 1.1, "edge")})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "cookie": "#D08A45", "edge": "#A8632C", "icing": "#8CF5D2", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF8FA8",
        "glow": "#FF2E4A",
    }
    return egg("GingerbreadMan", colors, paint, {**arms, **buttons})  # noqa: F821


def wobbly_jelly():
    # Gelée tremblotante : la gelée démoulée en boule. Côtes du moule tout autour (menthe et menthe foncé), deux rebords
    # clairs entre les étages, reflets à sa gauche ; devant, les deux yeux et la cerise lumineuse dans son ventre clair ;
    # en haut, la chantilly en spirale
    face = decal([  # noqa: F821
        "..kw....kw..",
        "..kk....kk..",
        ".p...kk...p.",
    ], -6, 11, {"k": "ink", "w": "white", "p": "blush"})
    window = decal([  # noqa: F821
        ".cccc.",
        "cccccc",
        "cccccc",
        "cccccc",
        ".cccc.",
    ], -3, 7, {"c": "core"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k) or seen(window, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17:
            return "cream"
        if k in (6, 12):
            return "core"
        if 25 < angle < 60 and 8 <= k <= 15 and k != 12:
            return "shine"
        return "jellyShade" if int((angle + 360) / 22.5) % 2 else "jelly"

    cherry = stamp([".gg.", "gggg", "gggg", ".gg."], -2, 6, {"g": "glow"})  # noqa: F821
    stem = stamp(["..s", ".s."], 0, 8, {"s": "stem"})  # noqa: F821
    swirl = {cell: ("jellyShade" if (cell[0] + cell[1] + cell[2]) % 4 == 0 else "cream") for cell in ball((-0.5, -0.5, 19.6), 2.6, "cream", squash=0.8)}  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jelly": "#3FD9A0", "jellyShade": "#27B886", "core": "#A6F5D6", "shine": "#E4FFF4", "cream": "#FFF8F0", "glow": "#FF2468",
        "stem": "#4E8A2A", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF8FA8",
    }
    return egg("WobblyJelly", colors, paint, {**swirl, **cherry, **stem})  # noqa: F821


def sugar_plum_fairy():
    # Fée Dragée : elle roulée en boule. En bas, le tutu lilas à volants festonnés ; au milieu, le corsage violet ; en
    # haut, le visage encadré de cheveux blancs, le chignon piqué de dragées ; les ailes de sucre glace dans le dos et la
    # baguette-sucette citron sur le côté
    face = decal([  # noqa: F821
        "..kw..kw..",
        "..kk..kk..",
        ".p......p.",
        "....ll....",
    ], -5, 13, {"k": "ink", "w": "white", "p": "blush", "l": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 15:
            return "hair"
        if k >= 9:
            return "skin" if abs(angle) < 48 and k <= 14 else "hair"
        if k >= 7:
            return "bodice"
        scallop = int((angle + 360) / 15) % 2
        if k == 6 or (k == 5 and scallop):
            return "tutuLight"
        return "tutu" if k >= 2 or scallop else "tutuLight"

    bun = ball((-0.5, 0.5, 20.4), 2.2, "hair", squash=0.7)  # noqa: F821
    for n, cell in enumerate(sorted(c for c in bun if c[2] >= 20)):
        if n % 5 == 0:
            bun[cell] = ("glow", "wing", "tutu")[n % 3]
    wings = bump(lambda a, h: 115 < abs(a) < 165 and 0.4 < h < 0.82, "wing")  # noqa: F821
    wand = blocks(("white", (8, 8), (-2, -2), (4, 11)), ("glow", (7, 9), (-3, -1), (12, 14)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#FFE3D2", "tutu": "#C9A2F0", "tutuLight": "#DEC4FA", "bodice": "#9467CC", "hair": "#FFF7FB", "ink": "#0B0E1A",
        "white": "#FFFFFF", "blush": "#FF9EB8", "glow": "#FFE23A", "wing": "#C8F6FF",
    }
    return egg("SugarPlumFairy", colors, paint, {**wings, **bun, **wand})  # noqa: F821


def cotton_yeti():
    # Yéti barbe-à-papa : lui roulé en boule dans sa fourrure bleu ciel en touffes. Devant, le visage lilas, les yeux
    # bleu glacier sous les sourcils, la bouche et ses deux dents ; sur les côtés, les épaules roses et les mains lilas ;
    # en haut, les deux cornes en sucre d'orge
    face = decal([  # noqa: F821
        ".ssssssss.",
        "ffggffggff",
        "ffffffffff",
        "fffffnffff",
        ".fmmmmmmf.",
        "..ftfftf..",
        "...ffff...",
    ], -5, 13, {"s": "furShade", "f": "face", "g": "glow", "n": "furShade", "m": "maw", "t": "tooth"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Touffes : des taches plus claires à la surface
        if (i * 3 + j * 5 + k * 7) % 11 == 0:
            return "furLight"
        if (i * 5 + j * 3 + k * 2) % 13 == 0:
            return "furShade"
        return "fur"

    shoulders = bump(lambda a, h: 70 < abs(a) < 115 and 0.55 < h < 0.8, "tuft")  # noqa: F821
    hands = both(ball((7.6, -3.6, 3.4), 1.9, "face"))  # noqa: F821
    horns = both({**blocks(("horn", (3, 3), (-2, -2), (19, 21)), ("horn", (4, 5), (-2, -2), (22, 22)))})  # noqa: F821
    for cell in list(horns):
        if cell[2] in (20, 22) and abs(cell[0] + 0.5) < 5.5:
            horns[cell] = "stripe"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#8FD3FF", "furLight": "#BDE7FF", "furShade": "#6CB6EA", "tuft": "#FFB5DB", "face": "#CDB2F2",
        "glow": "#3FC8FF", "maw": "#3A1E4A", "tooth": "#FFFDF5", "horn": "#FFFFFF", "stripe": "#F0405A",
    }
    return egg("CottonYeti", colors, paint, {**shoulders, **hands, **horns})  # noqa: F821


def candy_krampus():
    # Krampus : lui roulé en boule dans sa réglisse noire. Devant, son visage rouge aux yeux violets lumineux, ses crocs
    # et sa langue qui pend ; en travers, sa chaîne de bonbons ; dans le dos, sa hotte en osier ; en haut, ses cornes
    # en sucre d'orge
    face = decal([  # noqa: F821
        "..ffffff..",
        ".bggbbggb.",
        ".bbbbbbbb.",
        ".bhffffhb.",
        "..bfttfb..",
        "...btt....",
        "....t.....",
    ], -5, 14, {"f": "fur", "g": "glow", "b": "belly", "h": "horn", "t": "tongue"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Chaîne de bonbons en bandoulière, de son épaule gauche à sa hanche droite
        if abs(angle) < 75 and abs((k - 6.5) - angle / 18) < 0.9:
            return "mint" if int((angle + 360) / 12) % 2 else "lemon"
        if (i * 3 + j * 5 + k * 7) % 9 == 0:
            return "furLight"
        return "fur"

    basket = bump(lambda a, h: abs(a) > 140 and 0.35 < h < 0.75, "wicker")  # noqa: F821
    horns = both(blocks(("horn", (3, 3), (-2, -1), (18, 21)), ("horn", (4, 4), (-1, 0), (22, 23)), ("horn", (5, 5), (0, 1), (24, 24))))  # noqa: F821
    for cell in list(horns):
        if cell[2] in (19, 21, 23):
            horns[cell] = "stripe"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#2A1D27", "furLight": "#43303D", "belly": "#C8243C", "glow": "#B44BFF", "horn": "#FFFFFF", "tongue": "#FF6F93",
        "stripe": "#E8203A", "mint": "#6FE3B8", "lemon": "#FFD84A", "wicker": "#C98A3E",
    }
    return egg("CandyKrampus", colors, paint, {**basket, **horns})  # noqa: F821


def sour_manticore():
    # Manticore : elle roulée en boule, mandarine. Devant, sa face de lion encadrée de la crinière de réglisse ; sur les
    # côtés, ses petites ailes violettes ; dans le dos, sa queue de bonbons dressée, au dard acide lumineux
    face = decal([  # noqa: F821
        "..oooooo..",
        ".ommoommo.",
        ".okwookwo.",
        ".okkookko.",
        ".oocmmcoo.",
        ".ocwccwco.",
        "..occcco..",
    ], -5, 14, {"o": "coat", "m": "mane", "k": "ink", "w": "white", "c": "coatLight"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if 7 <= k <= 16 and abs(angle) < 75:
            return "mane"
        if k <= 3:
            return "coatLight"
        return "coat"

    wings = bump(lambda a, h: 95 < abs(a) < 135 and 0.5 < h < 0.8, "wing")  # noqa: F821
    tail = both(blocks(("pink", (0, 0), (7, 8), (8, 11)), ("lemon", (0, 0), (6, 7), (12, 14)), ("mint", (0, 0), (5, 6), (15, 16))))  # noqa: F821
    tail.update(blocks(("glow", (-1, 0), (3, 5), (17, 18)), ("glow", (-1, 0), (9, 9), (10, 10)), ("glow", (-1, 0), (8, 8), (13, 13))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#FF7A1A", "coatLight": "#FFAE5C", "mane": "#241820", "ink": "#0B0E1A", "white": "#FFFFFF", "glow": "#7CFF2E",
        "wing": "#A066EC", "pink": "#FF6FB0", "lemon": "#FFE066", "mint": "#6FE3B8",
    }
    return egg("SourManticore", colors, paint, {**wings, **tail})  # noqa: F821


def gingerbread_house():
    # Maison : un œuf-maisonnette. En haut, le toit de glaçage blanc semé de gommes et sa cheminée ; en bas, les murs en
    # pain d'épices ; devant, ses deux fenêtres de feu orange et sa porte-gueule à dents de réglisse ; sur les côtés,
    # un rond de menthe
    face = decal([  # noqa: F821
        "..iiiiii..",
        ".iggwwggi.",
        ".iggwwggi.",
        ".wwittiww.",
        ".wwimmiww.",
        ".wwimmiww.",
        "..wiiiiw..",
    ], -5, 14, {"w": "wall", "i": "icing", "g": "glow", "m": "maw", "t": "tooth"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Toit de glaçage qui dégouline un peu sur les murs, semé de gommes
        if k >= 15 or (k == 14 and int((angle + 360) / 20) % 2 == 0):
            if (i * 5 + j * 3 + k * 7) % 13 == 0:
                return ("mint", "lemon", "pink")[(i + j + k) % 3]
            return "icing"
        # Rond de menthe sur chaque côté
        if 80 < abs(angle) < 100 and 7 <= k <= 10:
            return "stripe" if (k + int(abs(angle) / 7)) % 2 else "icing"
        if k <= 2:
            return "wallDark"
        return "wall"

    chimney = blocks(("wallDark", (-3, -2), (1, 2), (16, 20)), ("icing", (-3, -2), (1, 2), (21, 21)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "wall": "#C97A34", "wallDark": "#A65E22", "icing": "#FFF8F0", "glow": "#FF7A1E", "maw": "#7A2418", "tooth": "#1E1418",
        "stripe": "#E8203A", "mint": "#6FE3B8", "lemon": "#FFD84A", "pink": "#FF7BC0",
    }
    return egg("GingerbreadHouse", colors, paint, chimney)  # noqa: F821


def sugar_dragon():
    # Dragon : lui roulé en boule dans son sucre cristallisé nacré, aux éclats rose et bleu. Devant, sa face aux yeux
    # d'ambre et ses crocs ; sur les côtés, ses ailes de sucre filé rose ; dans le dos, sa crête de cristaux ; en haut,
    # ses cornes en sucre d'orge
    face = decal([  # noqa: F821
        "..ssssss..",
        ".sbbssbbs.",
        ".sgkssgks.",
        ".ssssssss.",
        "..smmmms..",
        "..swmmws..",
        "...ssss...",
    ], -5, 14, {"s": "sugar", "b": "blueSheen", "g": "glow", "k": "ink", "m": "maw", "w": "horn"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        n = (i * 7 + j * 3 + k * 5) % 11
        if n == 0:
            return "pinkSheen"
        if n == 5:
            return "blueSheen"
        if k <= 3:
            return "sugarShade"
        return "sugar"

    wings = bump(lambda a, h: 95 < abs(a) < 135 and 0.45 < h < 0.8, "wing")  # noqa: F821
    crest = blocks(  # noqa: F821
        ("blueSheen", (0, 0), (8, 8), (7, 8)), ("pinkSheen", (0, 0), (8, 8), (11, 12)), ("blueSheen", (0, 0), (7, 7), (14, 15)), ("pinkSheen", (0, 0), (5, 6), (17, 18)),
    )
    horns = both(blocks(("horn", (3, 3), (-2, -1), (18, 21)), ("horn", (4, 4), (-1, 0), (22, 23)), ("horn", (5, 5), (0, 1), (24, 24))))  # noqa: F821
    for cell in list(horns):
        if cell[2] in (19, 21, 23):
            horns[cell] = "stripe"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "sugar": "#F3F0FF", "sugarShade": "#D9D2F0", "pinkSheen": "#FFBEE0", "blueSheen": "#BCE2FF", "glow": "#FFB21E", "ink": "#0B0E1A",
        "maw": "#5A1F18", "horn": "#FFFFFF", "stripe": "#E8203A", "wing": "#FF9ED2",
    }
    return egg("SugarDragon", colors, paint, {**wings, **crest, **horns})  # noqa: F821


EGGS.update({"GingerbreadMan": gingerbread_man, "WobblyJelly": wobbly_jelly, "SugarPlumFairy": sugar_plum_fairy, "CottonYeti": cotton_yeti, "CandyKrampus": candy_krampus, "SourManticore": sour_manticore, "GingerbreadHouse": gingerbread_house, "SugarDragon": sugar_dragon})  # noqa: F821
