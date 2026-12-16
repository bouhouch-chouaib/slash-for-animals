# Œufs du Paradis (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.
import math


def little_angel():
    # Angelot : lui roulé en boule. En bas, sa toge de nuage blanche à bourrelets lavande ; au milieu, son visage pêche
    # (grands yeux, joues roses, bouche ronde) ; en haut et derrière, ses boucles caramel ; sur les côtés, ses ailes
    # minuscules au bout lavande ; à droite, le pavillon de sa trompette ; posée de travers sur le dessus, sa grande
    # auréole jaune or
    face = decal([  # noqa: F821
        "..kw..kw..",
        "..kk..kk..",
        ".b..s...b.",
        "....mm....",
    ], -5, 14, {"k": "ink", "w": "white", "b": "blush", "s": "blush", "m": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        wave = 0.6 * math.sin(math.radians(angle * 5))
        if k + wave >= 15.5 or (abs(angle) > 70 and k + wave >= 10.5):
            return "curlLight" if (i * 5 + j * 3 + k * 7) % 9 == 0 else "curl"
        if k >= 10:
            return "skin"
        if k + wave >= 8.5:
            return "togaShade"
        return "togaShade" if (int((angle + 360) / 24) + k // 3) % 4 == 0 else "toga"

    wings = both(blocks(("toga", (7, 8), (3, 5), (10, 12)), ("togaShade", (8, 9), (4, 6), (13, 14)), ("togaShade", (6, 7), (5, 6), (9, 9))))  # noqa: F821
    # La mèche en crochet sur le front
    curls = ball((0.5, -5.5, 17.5), 1.3, "curlLight")  # noqa: F821
    halo = {}
    for i in range(-7, 7):
        for j in range(-7, 7):
            d = math.hypot(i + 0.5, j + 0.5)
            if 4.6 <= d < 6.0:
                for dk in (0, 1):
                    halo[(i, j, 19 + dk + round((i + 0.5) * 0.14))] = "glow"
    horn = blocks(("brass", (-10, -9), (-3, 1), (8, 8)), ("brass", (-10, -9), (-5, -4), (7, 9)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#FFC9A8", "curl": "#C8743A", "curlLight": "#E0924E", "toga": "#FBF8FF", "togaShade": "#C9BCEC", "ink": "#0B0E1A",
        "white": "#FFFFFF", "blush": "#FF8FA8", "brass": "#E8A030", "glow": "#FFD23A",
    }
    return egg("LittleAngel", colors, paint, {**wings, **curls, **halo, **horn})  # noqa: F821


def cherub_kitten():
    # Chaton chérubin : lui roulé en boule, crème tigré caramel (rayures sur le dos), ventre et museau blancs, grands
    # yeux, nez rose ; ses oreilles au bout caramel sur le dessus, ses ailes de plumes blanches au bout lavande sur les
    # côtés ; sa petite auréole d'or mate penchée sur l'oreille gauche
    face = decal([  # noqa: F821
        "..kw..kw..",
        "..kk..kk..",
        "....pp....",
        "...k..k...",
    ], -5, 13, {"k": "ink", "w": "white", "p": "nose"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 32 and 8 <= k <= 11:
            return "furLight"  # museau
        if abs(angle) < 45 and k <= 6:
            return "furLight"  # ventre
        if abs(angle) > 60 and (k + abs(angle) / 25) % 5 < 1.4:
            return "stripe"
        if abs(angle) < 14 and k >= 15 and k % 2:
            return "stripe"  # le « M » du front
        return "fur"

    ear = ["k...", "kk..", "fef.", "fef.", "ffff"]
    ears = both(sprite(ear, 3, 22, (-2, -1), {"k": "stripe", "f": "fur", "e": "nose"}))  # noqa: F821
    wings = both(blocks(("wing", (7, 8), (2, 5), (9, 13)), ("wingTip", (8, 9), (3, 6), (14, 15)), ("wing", (8, 9), (4, 6), (11, 12))))  # noqa: F821
    halo = {}
    for i in range(0, 10):
        for j in range(-6, 3):
            d = math.hypot(i - 4.5, j + 1.5)
            if 1.8 <= d < 3.0:
                halo[(i, j, 22 + round((i - 4.5) * -0.45))] = "halo"
    tail = blocks(("stripe", (-1, 0), (8, 9), (3, 6)), ("fur", (-1, 0), (9, 10), (6, 8)), ("stripe", (-1, 0), (8, 9), (8, 9)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#FFE4C2", "furLight": "#FFF8EE", "stripe": "#D98A45", "nose": "#FF7F9E", "wing": "#FFFDF8", "wingTip": "#B7A8E6",
        "halo": "#F0BE3A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("CherubKitten", colors, paint, {**ears, **wings, **halo, **tail})  # noqa: F821


EGGS.update({"LittleAngel": little_angel, "CherubKitten": cherub_kitten})  # noqa: F821
