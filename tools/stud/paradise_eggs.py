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


def golden_qilin():
    # Qilin d'or : lui roulé en boule. Robe vert jade en rangs d'écailles claires bordées d'or, ventre en plaques crème
    # devant et en bas ; museau jade clair, yeux d'une lumière menthe, naseaux sombres ; derrière, sa crinière de nuage
    # blanche ombrée de lavande ; sur le dessus, ses bois blancs ramifiés ; une crête d'écailles d'or sur le dos
    face = decal([  # noqa: F821
        "..gk..kg..",
        "..gg..gg..",
        "..........",
        "...n..n...",
    ], -5, 14, {"k": "ink", "g": "glow", "n": "nose"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if a > 120 and k >= 9:
            return "cloudShade" if (k + i) % 4 == 0 else "cloud"  # crinière de nuage
        if a < 40 and k <= 7:
            return "gold" if k % 3 == 0 else "belly"  # plaques du ventre
        if a < 30 and 8 <= k <= 12:
            return "jadeLight"  # museau
        if a < 12 and k >= 17:
            return "gold"  # crête du front
        if a > 35 and k % 3 == 0 and (int((angle + 360) / 18) + k // 3) % 2 == 0:
            return "gold"  # bord des écailles, en quinconce
        return "jadeLight" if (int((angle + 360) / 20) + k // 3) % 2 == 0 else "jade"

    antlers = both(blocks(("cloud", (2, 3), (-1, 0), (19, 23)), ("cloud", (3, 5), (-1, 0), (22, 22)), ("cloud", (4, 5), (-1, 0), (23, 25)), ("cloud", (1, 2), (-3, -2), (22, 23))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jade": "#2FA67A", "jadeLight": "#5CCB9A", "gold": "#F2B533", "belly": "#F3E7C6", "cloud": "#FFFFFF",
        "cloudShade": "#D6CCF0", "nose": "#1A4A38", "ink": "#0B0E1A", "glow": "#6CFFC4",
    }
    return egg("GoldenQilin", colors, paint, {**antlers})  # noqa: F821


def lamassu():
    # Lamassu : lui roulé en boule, en gardien. Corps bleu lapis aux rangs de boucles plus sombres ; devant, son visage
    # ivoire (yeux turquoise, sourcils et moustache bleu nuit), sous lui sa longue barbe carrée tressée barrée d'or ; sur le
    # dessus, sa haute couronne d'or à joyau turquoise ; sur les côtés, ses ailes repliées, plumes blanches au bout d'or
    face = decal([  # noqa: F821
        "..nn..nn..",
        "..gk..kg..",
        "..........",
        "...nnnn...",
    ], -5, 15, {"k": "ink", "g": "glow", "n": "night"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if a < 30 and 11 <= k <= 16:
            return "face"
        if a < 34 and 4 <= k <= 10:
            return "gold" if k in (6, 9) else ("night" if (i + k) % 2 else "lapisDark")  # barbe tressée
        if a < 30 and k >= 17:
            return "lapisDark"  # cheveux sous la couronne
        if a > 60 and (k + int(a / 30)) % 3 == 0 and k <= 14:
            return "lapisDark"  # rangs de boucles
        return "lapis"

    crown = {}
    for i in range(-5, 5):
        for j in range(-5, 5):
            d = math.hypot(i + 0.5, j + 0.5)
            if 2.6 <= d < 4.2:
                for k in range(19, 23):
                    crown[(i, j, k)] = "gold"
                if (i + j) % 2 == 0:
                    crown[(i, j, 23)] = "gold"
    crown.update(blocks(("glow", (-1, 0), (-5, -5), (20, 21))))  # noqa: F821
    wings = both(blocks(("wing", (7, 8), (0, 6), (8, 13)), ("gold", (7, 8), (-1, 0), (12, 14)), ("gold", (8, 9), (5, 7), (14, 15)), ("wing", (8, 9), (2, 5), (14, 16))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "lapis": "#2F55B8", "lapisDark": "#203C8C", "night": "#1A2452", "face": "#EBCFA8", "gold": "#F2B533",
        "wing": "#FFFFFF", "ink": "#0B0E1A", "glow": "#2FE6E0",
    }
    return egg("Lamassu", colors, paint, {**crown, **wings})  # noqa: F821


EGGS.update({"LittleAngel": little_angel, "CherubKitten": cherub_kitten, "GoldenQilin": golden_qilin, "Lamassu": lamassu})  # noqa: F821
