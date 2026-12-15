# Œufs de la Vallée des dinosaures (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def fern_compso():
    # Compsognathus : lui roulé en boule, turquoise. Devant, sa frimousse aux grands yeux et aux joues roses, son ventre
    # crème ; dans le dos, ses rayures ; en haut, sa collerette de fougère aux crosses citron lumineuses
    face = decal([  # noqa: F821
        "..ssssss..",
        ".skwsskws.",
        ".skksskks.",
        ".bllllllb.",
        "..llmmll..",
        "...llll...",
    ], -5, 14, {"s": "skin", "k": "ink", "w": "white", "b": "blush", "l": "skinLight", "m": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 45 and k <= 8:
            return "belly"
        if abs(angle) > 130 and k in (7, 10, 13):
            return "skinDark"
        return "skin"

    frill = both(blocks(("fern", (3, 3), (0, 0), (16, 18)), ("fernLight", (4, 4), (0, 0), (19, 19)), ("glow", (4, 4), (0, 0), (20, 20))))  # noqa: F821
    frill.update(blocks(("fern", (0, 0), (1, 1), (19, 21)), ("fernLight", (0, 0), (1, 1), (22, 22)), ("glow", (0, 0), (1, 1), (23, 23))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#36CFC9", "skinLight": "#7FE6DE", "skinDark": "#1E9C98", "belly": "#FFF3D6", "fern": "#3FB847", "fernLight": "#8BE05A",
        "glow": "#D8FF3A", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF9FB0",
    }
    return egg("FernCompso", colors, paint, frill)  # noqa: F821


def geode_pachy():
    # Pachycéphalosaure : lui roulé en boule dans sa pierre gris-bleu tachetée. Devant, son museau et ses sourcils de
    # pierre ; en haut, son dôme plus sombre fendu en géode, bordé de quartz, d'où sortent ses améthystes lumineuses
    face = decal([  # noqa: F821
        "..dddddd..",
        ".sddssdds.",
        ".skwsskws.",
        ".skksskks.",
        "..llllll..",
        "..ldlldl..",
        "...llll...",
    ], -5, 14, {"s": "skin", "d": "skinDark", "k": "ink", "w": "white", "l": "skinLight"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 19 and abs(i) <= 1 and abs(j) <= 1:
            return "amethyst"
        if k >= 18 and abs(i) <= 2 and abs(j) <= 2:
            return "quartz"
        if k >= 15:
            return "skinDark"
        if abs(angle) < 40 and k <= 7:
            return "belly"
        if (i * 5 + j * 7 + k * 3) % 11 == 0:
            return "spot"
        return "skin"

    crystals = blocks(  # noqa: F821
        ("glow", (0, 0), (0, 0), (21, 23)), ("glow", (1, 1), (-1, -1), (21, 22)), ("amethyst", (-1, -1), (1, 1), (21, 22)), ("glow", (-1, -1), (-1, -1), (21, 21)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#7D8798", "skinLight": "#A4AEBD", "skinDark": "#5B6475", "spot": "#C9D0DA", "belly": "#B6BDC9", "quartz": "#EDE6FF",
        "amethyst": "#7A3CE0", "glow": "#B46CFF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("GeodePachy", colors, paint, crystals)  # noqa: F821


EGGS.update({"FernCompso": fern_compso, "GeodePachy": geode_pachy})  # noqa: F821


def flute_para():
    # Parasaurolophus : lui roulé en boule, vert mousse. Devant, ses grands yeux, ses joues roses et son large bec
    # crème ; dans le dos, sa crête en cor de bois doré qui part en arrière, avec un trou rose lumineux
    face = decal([  # noqa: F821
        "..ssssss..",
        ".skwsskws.",
        ".skksskks.",
        ".bssssssb.",
        "..llllll..",
        "..lmmmml..",
        "...llll...",
    ], -5, 14, {"s": "skin", "k": "ink", "w": "white", "b": "blush", "l": "belly", "m": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 45 and k <= 8:
            return "belly"
        if abs(angle) > 140 and k in (9, 12, 15):
            return "skinDark"
        return "skin"

    crest = blocks(  # noqa: F821
        ("wood", (0, 0), (0, 0), (19, 20)), ("woodDark", (0, 0), (1, 1), (20, 21)), ("wood", (0, 0), (2, 2), (21, 22)),
        ("glow", (0, 0), (2, 2), (23, 23)), ("woodDark", (0, 0), (3, 3), (22, 23)), ("woodLight", (-1, 1), (4, 4), (22, 24)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#6DAF4E", "skinDark": "#4C8A3A", "belly": "#FFF0CC", "wood": "#C98F2E", "woodLight": "#E7B95A", "woodDark": "#8A5A20",
        "glow": "#FF7AD9", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF9FB0",
    }
    return egg("FlutePara", colors, paint, crest)  # noqa: F821


def amber_stego():
    # Stégosaure : lui roulé en boule dans sa peau bleu ardoise tachetée. Devant, ses yeux et son bec clair ; sur le
    # dessus, sa rangée de plaques d'ambre lumineuses, de la plus petite à la plus grande puis à la plus petite
    face = decal([  # noqa: F821
        "..ssssss..",
        ".skwsskws.",
        ".skksskks.",
        "..ssllss..",
        "..llbbll..",
        "...llll...",
    ], -5, 14, {"s": "skin", "k": "ink", "w": "white", "l": "skinLight", "b": "beak"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 40 and k <= 7:
            return "belly"
        if (i * 3 + j * 5 + k * 7) % 13 == 0 and k > 8:
            return "skinDark"
        return "skin"

    plates = blocks(  # noqa: F821
        ("amber", (0, 0), (-4, -2), (19, 20)), ("amber", (0, 0), (-3, -3), (21, 21)),
        ("amber", (0, 0), (-1, 1), (20, 22)), ("amberLight", (0, 0), (0, 0), (23, 24)),
        ("amber", (0, 0), (2, 4), (19, 20)), ("amber", (0, 0), (3, 3), (21, 21)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#5A6EA6", "skinLight": "#8C9DCC", "skinDark": "#3F4F82", "belly": "#E9E3D2", "amber": "#FFB320", "amberLight": "#FFD65C",
        "beak": "#C9B98A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("AmberStego", colors, paint, plates)  # noqa: F821


EGGS.update({"FlutePara": flute_para, "AmberStego": amber_stego})  # noqa: F821
