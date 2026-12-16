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


def celestial_paladin():
    # Paladin céleste : lui recroquevillé derrière son armure. Plates d'acier bleuté en bandes bordées d'or ; devant, la
    # visière sombre du heaume aux deux yeux bleu ciel ; derrière, sa cape lavande ; sur les côtés, ses ailes blanches au
    # bout lavande ; sur le dessus, la crête et les petites ailes d'or du heaume
    face = decal([  # noqa: F821
        ".vvvvvvvv.",
        ".vggvvggv.",
        ".vvvvvvvv.",
        "..vvvvvv..",
    ], -5, 15, {"v": "visor", "g": "glow"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if a > 125 and k <= 14:
            return "capeDark" if (int((angle + 360) / 15)) % 3 == 0 else "cape"  # cape et ses plis
        if k in (5, 10, 16):
            return "gold"  # bords des plates
        if a < 22 and 6 <= k <= 9:
            return "gold" if (i + k) % 2 == 0 else "steelLight"  # le petit soleil du plastron
        return "steelLight" if k > 16 or (a < 60 and k % 5 == 2) else "steel"

    wings = both(blocks(("wing", (7, 8), (1, 6), (7, 13)), ("wingTip", (7, 8), (2, 6), (4, 6)), ("wing", (8, 9), (3, 6), (12, 15))))  # noqa: F821
    crest = blocks(("gold", (-1, 0), (-4, 3), (20, 21)))  # noqa: F821
    crest.update(both(blocks(("gold", (3, 4), (-1, 1), (17, 19)), ("gold", (4, 5), (0, 2), (19, 21)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "steel": "#7C8AA8", "steelLight": "#A7B3CC", "gold": "#F2B533", "cape": "#9C84D8", "capeDark": "#7A63B8",
        "wing": "#FFFFFF", "wingTip": "#D6CCF0", "visor": "#232842", "glow": "#5CC8FF",
    }
    return egg("CelestialPaladin", colors, paint, {**wings, **crest})  # noqa: F821


def celestial_wheel():
    # Roue céleste : un œuf bleu nuit pris dans deux anneaux d'or qui se croisent (un debout de face, un debout de profil)
    # et un troisième à plat ; sur les anneaux, des yeux blancs aux iris violets ; une petite flamme blanche sur le dessus
    def band(angle, h, i, j, k):
        # Sur quel anneau tombe ce bloc : deux anneaux en biais qui se croisent de travers, un de profil (jamais une
        # croix vue de face)
        if abs(i + 0.5 - 0.55 * (k - 11)) <= 1.2:
            return "A", j, k
        if abs(j + 0.5) <= 1.2:
            return "B", i, k
        if abs(k - 8 + 0.3 * (i + 0.5)) <= 1.1:
            return "C", i, j
        return None

    def paint(angle, h, i, j, k):
        hit = band(angle, h, i, j, k)
        if not hit:
            return "navyLight" if (i * 7 + j * 13 + k * 5) % 23 == 0 else "navy"  # quelques étoiles
        name, u, v = hit
        spot = (u + v * 3) % 7
        if name != "C" and spot == 0:
            return "glow"
        if name != "C" and spot in (1, 6):
            return "sclera"
        return "gold" if (u + v) % 2 else "goldDark"

    flame = blocks(("flame", (-1, 0), (-1, 0), (19, 21)), ("flame", (0, 0), (-1, -1), (22, 22)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "navy": "#1C2457", "navyLight": "#8C97D8", "gold": "#F2B533", "goldDark": "#B98322", "sclera": "#FFFFFF",
        "glow": "#A45CFF", "flame": "#FFFFFF", "ink": "#0B0E1A",
    }
    return egg("CelestialWheel", colors, paint, flame)  # noqa: F821


def seraph():
    # Séraphin : lui replié dans ses six ailes. Œuf prune à jupe de plumes (rangées d'écailles plus claires) ; devant, le
    # masque d'or aux fentes corail et les chevrons d'or en V ; sur les côtés, trois paires d'ailes blanches au bout
    # ambre ; sur le dessus, trois flammèches d'or
    face = decal(mirror([  # noqa: F821
        "ggggg",
        "ggrrg",
        "ggggg",
        "gggg.",
        "ggg..",
    ]), -5, 17, {"g": "gold", "r": "glow"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if k in (6, 7):
            return "gold"  # ceinture
        if k < 6:
            return "plumLight" if (int((angle + 360) / 20) + k) % 2 else "plum"  # jupe de plumes
        if a < 40 and 8 <= k <= 11 and abs(abs(i + 0.5) - (k - 7.5)) < 1:
            return "gold"  # chevrons en V
        if a < 18 and k == 9:
            return "glow"  # le joyau
        return "plumDark" if a > 140 else "plum"

    wings = both(blocks(  # noqa: F821
        ("wing", (8, 9), (0, 4), (13, 17)), ("wingTip", (9, 10), (2, 4), (16, 18)),
        ("wing", (8, 9), (0, 5), (7, 12)), ("wingTip", (9, 10), (3, 5), (6, 8)),
        ("wing", (7, 8), (0, 4), (2, 6)), ("wingTip", (8, 9), (2, 4), (1, 3)),
    ))
    top = blocks(("gold", (-1, 0), (-1, 0), (20, 22)))  # noqa: F821
    top.update(both(blocks(("gold", (1, 2), (-1, 0), (19, 21)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "plum": "#5E2350", "plumLight": "#7E3A6E", "plumDark": "#3F1636", "gold": "#F2B533", "wing": "#FFFFFF",
        "wingTip": "#FFB45A", "glow": "#FF5A3C",
    }
    return egg("Seraph", colors, paint, {**wings, **top})  # noqa: F821


def celestial_sovereign():
    # Souverain céleste : œuf pourpre royal posé sur un nuage, col de nuage blanc, deux filets d'or devant et un soleil
    # d'or au cœur ambre ; quatre ailes blanches au bout ambre sur les côtés ; couronne d'or à rayons sur le dessus
    sun = decal(mirror([  # noqa: F821
        "y.y",
        "gyy",
        "ggy",
        "gyy",
        "y.y",
    ]), -3, 10, {"g": "glow", "y": "gold"})

    def paint(angle, h, i, j, k):
        hit = seen(sun, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if k <= 3:
            return "cloudShade" if (i * 3 + j * 5 + k) % 4 == 0 else "cloud"  # le nuage
        if k in (13, 14):
            return "cloud" if (i + j) % 3 else "cloudShade"  # le col de nuage
        if a < 30 and abs(i + 0.5) in (3.5, 4.5) and 4 <= k <= 12:
            return "gold"  # filets d'or
        if k == 4:
            return "gold"  # ourlet
        return "purpleLight" if a < 25 else "purple"

    wings = both(blocks(  # noqa: F821
        ("wing", (8, 9), (0, 4), (10, 15)), ("wing", (9, 11), (1, 4), (13, 17)), ("wingTip", (11, 12), (2, 4), (15, 18)),
        ("wing", (8, 9), (0, 3), (5, 9)), ("wingTip", (9, 10), (1, 3), (4, 6)),
    ))
    crown = blocks(("gold", (-3, 2), (-3, 2), (20, 20)), ("gold", (-1, 0), (-3, -3), (21, 23)))  # noqa: F821
    crown.update(both(blocks(("gold", (2, 2), (-3, -3), (21, 22)), ("gold", (2, 2), (2, 2), (21, 21)), ("glow", (-1, -1), (-4, -4), (20, 20)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "purple": "#4B2A8C", "purpleLight": "#6A45B0", "gold": "#F2B533", "cloud": "#FFFFFF", "cloudShade": "#D6CCF0",
        "wing": "#FFFFFF", "wingTip": "#FFC46B", "glow": "#FF9A1F",
    }
    return egg("CelestialSovereign", colors, paint, {**wings, **crown})  # noqa: F821


EGGS.update({"LittleAngel": little_angel, "CherubKitten": cherub_kitten, "GoldenQilin": golden_qilin, "Lamassu": lamassu,
             "CelestialPaladin": celestial_paladin, "CelestialWheel": celestial_wheel,
             "Seraph": seraph, "CelestialSovereign": celestial_sovereign})  # noqa: F821
