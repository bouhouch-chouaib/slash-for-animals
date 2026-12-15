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


def basalt_anky():
    # Ankylosaure : lui roulé en boule dans sa carapace de basalte noir, quadrillée de fentes de lave bleue. Devant, ses
    # yeux sur deux plaques claires et son petit bec ; en haut, quelques colonnes de basalte qui dépassent
    face = decal([  # noqa: F821
        ".www..www.",
        ".wkk..wkk.",
        ".wkk..wkk.",
        "..........",
        "...ssss...",
        "...sbbs...",
    ], -5, 14, {"d": "rock", "l": "patch", "k": "ink", "w": "white", "s": "skin", "b": "horn"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 40 and k <= 6:
            return "belly"
        front = abs(angle) < 55 and 4 <= k <= 17  # pas de fente sur la frimousse
        if k > 6 and not front and (k % 4 == 1 or int(angle + 180) % 45 < 5):
            return "lava"
        return "rock" if (int((angle + 180) / 45) + k // 4) % 2 else "rockLight"

    columns = blocks(  # noqa: F821
        ("rock", (-1, -1), (-1, -1), (19, 20)), ("rockLight", (1, 1), (-1, -1), (19, 19)), ("rockLight", (0, 0), (1, 1), (19, 20)),
        ("lava", (0, 0), (-1, -1), (19, 19)), ("lava", (1, 1), (0, 0), (19, 19)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#3B3F4A", "skinLight": "#5C6170", "rock": "#23252C", "rockLight": "#30333C", "belly": "#6E7382", "lava": "#2FB8FF",
        "horn": "#4A4F5C", "ink": "#0B0E1A", "white": "#FFFFFF",
        "patch": "#9AA0AE",
    }
    return egg("BasaltAnky", colors, paint, columns)  # noqa: F821


def storm_ptera():
    # Ptéranodon : lui roulé en boule, gris d'orage, ses ailes bleu nuit zébrées d'éclairs jaunes repliées sur les
    # flancs. Devant, ses yeux froncés sur des plaques claires et la pointe de son bec ; en haut, son paratonnerre
    # d'argent qui part en arrière, boule jaune au bout
    face = decal([  # noqa: F821
        "..ssssss..",
        ".dds..sdd.",
        ".lkws.lkw.",
        ".lkks.lkk.",
        "..ssbbss..",
        "...sbbs...",
        "....bb....",
    ], -5, 14, {"s": "skin", "d": "skinDark", "l": "skinLight", "k": "ink", "w": "white", "b": "beak"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 35 and k <= 7:
            return "belly"
        if 60 < abs(angle) < 140 and 4 <= k <= 15:
            if (k + int(abs(angle) / 12)) % 7 == 0:
                return "glow"
            return "membrane"
        return "skin"

    rod = blocks(  # noqa: F821
        ("metal", (0, 0), (1, 1), (19, 20)), ("metal", (0, 0), (2, 2), (20, 21)), ("metal", (0, 0), (3, 3), (21, 23)),
        ("glow", (0, 0), (3, 3), (24, 24)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#4A4F5A", "skinLight": "#7B818E", "skinDark": "#30343C", "belly": "#A9AEB8", "membrane": "#22305E", "metal": "#C8D0DC",
        "beak": "#D8C98A", "glow": "#FFE53A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("StormPtera", colors, paint, rod)  # noqa: F821


EGGS.update({"BasaltAnky": basalt_anky, "StormPtera": storm_ptera})  # noqa: F821


def tide_spino():
    # Spinosaure : lui roulé en boule, bleu-vert profond, une vague turquoise à crête d'écume qui fait le tour de
    # l'œuf. Devant, ses yeux et le bout de son long museau ; en haut, des coraux rose-orangé
    face = decal([  # noqa: F821
        ".www..www.",
        ".wkk..wkk.",
        ".wkk..wkk.",
        "..........",
        "...llll...",
    ], -5, 14, {"d": "skinDark", "w": "foam", "k": "ink", "l": "belly"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        crest = 6 + round(1.6 * math.sin(math.radians(angle) * 3))  # noqa: F821
        if k == crest:
            return "foam"
        if crest - 3 <= k < crest:
            return "wave" if (k + int(angle / 20)) % 3 else "waveDeep"
        if abs(angle) < 35 and k <= 5:
            return "belly"
        return "skin" if k < crest else "skinDark"

    corals = blocks(  # noqa: F821
        ("coral", (-1, -1), (0, 0), (19, 21)), ("coralLight", (-2, -2), (0, 0), (21, 21)), ("coral", (1, 1), (1, 1), (19, 20)),
        ("coralLight", (2, 2), (1, 1), (20, 20)), ("coral", (0, 0), (-1, -1), (19, 19)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#1E6F78", "skinLight": "#3FA3A0", "skinDark": "#124C55", "belly": "#BFE8DA", "wave": "#2FC9D6", "waveDeep": "#1597B8",
        "foam": "#F2FFFF", "coral": "#FF7A6B", "coralLight": "#FFB08A", "ink": "#0B0E1A",
    }
    return egg("TideSpino", colors, paint, corals)  # noqa: F821


def forest_brachio():
    # Brachiosaure : lui roulé en boule, vert mousse au ventre clair, une cascade bleue qui coule sur le côté. Devant,
    # ses yeux et sa bouche souriante ; en haut, un petit palmier et des touffes de fougère
    face = decal([  # noqa: F821
        ".wk....wk.",
        ".kk....kk.",
        "..........",
        "..d....d..",
        "...dddd...",
    ], -5, 14, {"w": "waterLight", "k": "ink", "d": "skinDark"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if 70 < angle < 100 and 3 <= k <= 16:
            return "waterLight" if (k + (angle > 85)) % 2 else "water"
        if abs(angle) < 40 and k <= 6:
            return "belly"
        if k >= 16:
            return "moss"
        return "skinDark" if (int((angle + 180) / 30) * 3 + k // 3) % 7 == 0 else "skin"

    forest = blocks(  # noqa: F821
        ("bark", (0, 0), (1, 1), (19, 22)), ("palm", (-2, 2), (1, 1), (23, 23)), ("palm", (0, 0), (-1, 3), (23, 23)),
        ("palm", (-3, -3), (1, 1), (22, 22)), ("palm", (3, 3), (1, 1), (22, 22)), ("fern", (-2, -2), (-2, -2), (19, 20)),
        ("fern", (2, 2), (-1, -1), (19, 20)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#5E8C3A", "skinDark": "#3F6428", "belly": "#C9D9A0", "moss": "#4C7A2A", "bark": "#7A5232", "palm": "#2E9A44",
        "fern": "#8BE05A", "water": "#4FC8FF", "waterLight": "#BFF6FF", "ink": "#0B0E1A",
    }
    return egg("ForestBrachio", colors, paint, forest)  # noqa: F821


EGGS.update({"TideSpino": tide_spino, "ForestBrachio": forest_brachio})  # noqa: F821
