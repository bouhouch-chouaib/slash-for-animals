# Œufs de l'Enfer (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def marshmallow_imp():
    # Diablotin à la guimauve : lui roulé en boule, violet. Devant, ses grands yeux, son nez, ses joues roses et son
    # sourire en coin avec un croc ; en bas, son ventre lilas ; en haut, ses petites cornes crème ; sur les côtés, ses
    # petites ailes de chauve-souris ; derrière, sa queue au bout en flèche vert acide
    face = decal([  # noqa: F821
        "..kw..kw..",
        "..kk..kk..",
        ".b..ss..b.",
        "..k....k..",
        "...kkkk...",
        ".....w....",
    ], -5, 15, {"k": "ink", "w": "white", "b": "blush", "s": "skinDark"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 40 and 2 <= k <= 8:
            return "skinLight"
        if k <= 1:
            return "skinDark"
        if (i * 7 + j * 13 + k * 5) % 31 == 0:
            return "skinDark"
        return "skin"

    horns = both(blocks(("horn", (2, 3), (-1, 0), (18, 19)), ("horn", (3, 3), (-1, -1), (20, 21))))  # noqa: F821
    wings = both(blocks(("wing", (7, 8), (2, 5), (10, 13)), ("skinDark", (7, 8), (2, 5), (14, 14))))  # noqa: F821
    tail = blocks(  # noqa: F821
        ("skin", (-1, 0), (8, 8), (4, 6)), ("skin", (-1, 0), (9, 9), (6, 8)), ("fork", (-1, 0), (9, 10), (9, 10)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#7B3FC4", "skinLight": "#B58AE8", "skinDark": "#55278F", "wing": "#9A5BD6", "horn": "#F2E2C0",
        "blush": "#FF8FB8", "fork": "#7CE83A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("MarshmallowImp", colors, paint, {**horns, **wings, **tail})  # noqa: F821


def will_o_wisp():
    # Feu follet : lui roulé en boule, flamme bleu-turquoise, plus foncée en bas et plus claire en haut, où ses langues
    # de flamme montent en dents. Devant, son cœur blanc avec ses grands yeux noirs, ses joues roses et sa petite bouche ;
    # en haut, ses trois pointes de flamme, le bout en lumière cyan
    face = decal([  # noqa: F821
        "cccccc",
        "ckccck",
        "ckccck",
        "pccccp",
        "cckkcc",
        "cccccc",
    ], -3, 12, {"c": "core", "k": "ink", "p": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        tongue = int((angle + 180) / 30) % 2
        if k >= 14:
            return "flameLight" if tongue or k >= 16 else "flame"
        if k >= 11 and tongue:
            return "flameLight"
        if k <= 3:
            return "flameDeep"
        if k <= 5 and not tongue:
            return "flameDeep"
        return "flame"

    tips = blocks(("flameLight", (-1, 0), (-1, 0), (18, 20)), ("glow", (-1, 0), (-1, 0), (21, 22)))  # noqa: F821
    sides = both(blocks(("flameLight", (6, 7), (-1, 0), (12, 15)), ("flameLight", (7, 7), (-1, -1), (16, 16)), ("glow", (7, 7), (-1, -1), (17, 17))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "flame": "#2FB8E8", "flameLight": "#7FE0FF", "flameDeep": "#1A7FC4", "core": "#E4FAFF", "blush": "#FF9DD0",
        "glow": "#5FE8FF", "ink": "#0B0E1A",
    }
    return egg("WillOWisp", colors, paint, {**tips, **sides})  # noqa: F821


def forge_kobold():
    # Kobold des forges : lui roulé en boule, gris ardoise. Devant, ses sourcils et sa barbe blancs, ses yeux, son gros
    # nez rose et ses joues ; en bas, sa ceinture et son tablier de cuir ; en haut, son casque de cuivre et sa lampe
    # jaune ; sur les côtés, ses oreilles pointues
    face = decal([  # noqa: F821
        "..ww..ww..",
        "..kw..kw..",
        "..kk..kk..",
        ".b..nn..b.",
        "..wwnnww..",
        "..wwwwww..",
        "...wwww...",
    ], -5, 14, {"k": "ink", "w": "beard", "b": "blush", "n": "nose"})

    def paint(angle, h, i, j, k):
        if k >= 15:
            if k <= 16 and abs(angle) < 14:
                return "glow"
            return "copperDark" if k == 15 else "copper"
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k == 7:
            return "leatherDark"
        if abs(angle) < 45 and 2 <= k <= 6:
            return "leather"
        if k <= 1:
            return "leatherDark"
        return "skin"

    ears = both(blocks(("skin", (7, 8), (-1, 0), (11, 12)), ("skin", (9, 9), (-1, -1), (12, 13))))  # noqa: F821
    knob = blocks(("copperDark", (-1, 0), (-1, 0), (18, 18)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#6F7C8C", "beard": "#F1EEE8", "nose": "#C98E9A", "blush": "#E89AAA", "copper": "#D9824A",
        "copperDark": "#9C5530", "leather": "#7A4A2A", "leatherDark": "#55321C", "glow": "#FFD43A", "ink": "#0B0E1A",
    }
    return egg("ForgeKobold", colors, paint, {**ears, **knob})  # noqa: F821


def styx_ferryman():
    # Passeur du Styx : lui roulé dans sa cape violette, la capuche noire en haut, le noir du visage et ses deux yeux
    # violets devant ; en bas, le bord de sa cape en lambeaux et le bois sombre de sa barque ; sur le côté, sa lanterne
    face = decal([  # noqa: F821
        "..kkkk..",
        ".kkkkkk.",
        "kkgkkgkk",
        "kkgkkgkk",
        "kkkkkkkk",
        ".kkkkkk.",
    ], -4, 14, {"k": "ink", "g": "glow"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 11:
            return "hood"
        if k <= 1:
            return "wood"
        if k == 2:
            return "woodDark"
        tooth = int((angle + 180) / 20) % 2
        if k <= 4 and tooth:
            return "capeDark"
        if int((angle + 180) / 45) % 2 and k <= 8:
            return "capeDark" if k % 3 == 0 else "cape"
        return "cape"

    tip = blocks(("hood", (-1, 0), (0, 1), (18, 19)), ("hood", (-1, 0), (2, 3), (19, 19)))  # noqa: F821
    lantern = blocks(("iron", (9, 10), (-2, -1), (10, 10)), ("glow", (9, 10), (-2, -1), (8, 9)), ("iron", (9, 10), (-2, -1), (7, 7)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "cape": "#5A2D91", "capeDark": "#3B1A63", "hood": "#221B2E", "ink": "#0B0E1A", "glow": "#C06BFF",
        "wood": "#4B3A4F", "woodDark": "#2F2434", "iron": "#3A3542",
    }
    return egg("StyxFerryman", colors, paint, {**tip, **lantern})  # noqa: F821


def nightmare():
    # Cauchemar : lui roulé en boule, noir charbon. Devant, ses yeux rouges en amande sous les sourcils froncés, son
    # bout de nez noir, ses naseaux qui rougeoient et ses deux crocs ; en haut, sa crinière en flammes qui passe d'avant en
    # arrière et ses cornes noires ; en bas, ses sabots en feu ; sur les flancs, des fêlures de braise
    face = decal(mirror([  # noqa: F821
        "..kkk",
        ".kggg",
        ".ggg.",
        ".....",
        "nnn..",
        "ngn..",
        "nnn..",
        ".f...",
    ]), -5, 12, {"k": "ink", "g": "flame", "n": "muzzle", "f": "fang"})

    def paint(angle, h, i, j, k):
        if k >= 14 and abs(i + 0.5) < 1.6:
            return "core" if k == 14 else "flame"
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k <= 1:
            return "core" if k == 0 else "flame"
        if k == 2 and int((angle + 180) / 15) % 2:
            return "flame"
        side = abs(abs(angle) - 95)
        if 4 <= k <= 9 and ((side < 6 and k % 2 == 0) or (abs(side - 7) < 4 and k % 2 == 1)):
            return "flame"
        return "coatDark" if k <= 3 else "coat"

    ears = both(blocks(("horn", (2, 2), (-1, 0), (16, 18)), ("horn", (2, 2), (1, 1), (19, 19)), ("horn", (2, 2), (2, 2), (20, 20))))  # noqa: F821
    tuft = blocks(("flame", (-1, 0), (-2, 3), (17, 17)), ("flame", (-1, 0), (0, 3), (18, 18)), ("flame", (-1, 0), (2, 3), (19, 19)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#2B2631", "coatDark": "#1D1922", "muzzle": "#16131A", "flame": "#FF2E2E", "core": "#FFB070", "ink": "#0B0E1A",
        "horn": "#141116", "fang": "#F4ECDD",
    }
    return egg("Nightmare", colors, paint, {**ears, **tuft})  # noqa: F821


def forge_cyclops():
    # Cyclope forgeron : lui roulé en boule, peau bleu-gris. Devant, son grand œil rouge feu plissé sous le sourcil noir
    # froncé, son gros nez, sa barbe noire, ses dents serrées et ses défenses ; en bas, sa ceinture à boucle de bronze et son tablier de cuir ; en haut, son
    # chignon noir et son anneau de bronze ; sur les côtés, ses oreilles
    face = decal([  # noqa: F821
        ".hh....hh.",
        "..hhhhhh..",
        "..nnnnnn..",
        ".wwikkiww.",
        ".wwikkiww.",
        "..wwiiww..",
        "....nn....",
        ".w.hhhh.w.",
        ".whwwwwhw.",
        ".hhhhhhhh.",
        "....bb....",
    ], -5, 16, {"h": "hair", "w": "sclera", "i": "iris", "k": "ink", "n": "skinDark", "b": "bronze"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k == 6:
            return "leatherDark"
        if abs(angle) < 40 and 1 <= k <= 5:
            return "leather"
        if k <= 0:
            return "leatherDark"
        return "skin"

    ears = both(blocks(("skinDark", (8, 9), (-1, 0), (11, 12))))  # noqa: F821
    bun = blocks(("bronze", (-1, 0), (-1, 0), (18, 18)), ("hair", (-2, 1), (-2, 1), (19, 20)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#7D8B9E", "skinDark": "#5A6677", "hair": "#25212A", "sclera": "#FFF8EE", "iris": "#E0461E", "ink": "#0B0E1A",
        "leather": "#6B4128", "leatherDark": "#4A2B1A", "bronze": "#C58B3C",
    }
    return egg("ForgeCyclops", colors, paint, {**ears, **bun})  # noqa: F821


def hecatoncheir():
    # Hécatonchire : lui roulé en boule, granit gris chaud moucheté. Devant, son arcade de pierre, ses yeux magenta et sa
    # grimace aux dents carrées ; sur les flancs, des fêlures magenta et ses poings serrés dans leurs menottes de fer ; en
    # bas, sa ceinture de fer et son pagne prune ; en haut, sa crête de pics
    face = decal(mirror([  # noqa: F821
        "dddd.",
        "kgk..",
        ".....",
        "n....",
        "tktk.",
        "kkkk.",
        "tktk.",
    ]), -5, 15, {"d": "skinDark", "k": "ink", "g": "glow", "n": "skinDark", "t": "tooth"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k == 4:
            return "iron"
        if abs(angle) < 35 and 1 <= k <= 3:
            return "loin"
        side = abs(abs(angle) - 95)
        if 6 <= k <= 13 and abs(side - (k % 3) * 3) < 2.5:
            return "glow"
        if (i * 7 + j * 13 + k * 5) % 11 == 0:
            return "skinLight"
        return "skinDark" if k <= 0 else "skin"

    fists = both(blocks(("skin", (8, 9), (-2, -1), (10, 11)), ("iron", (8, 9), (-2, -1), (9, 9)), ("skin", (8, 9), (0, 1), (6, 7)), ("iron", (8, 9), (0, 1), (5, 5))))  # noqa: F821
    crest = blocks(("skinDark", (-1, 0), (-2, -1), (18, 19)), ("skinDark", (-1, 0), (0, 1), (18, 18)), ("skinDark", (-3, -2), (-1, 0), (17, 18)), ("skinDark", (1, 2), (-1, 0), (17, 18)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#8C867D", "skinLight": "#ABA498", "skinDark": "#5F5A53", "ink": "#0B0E1A", "glow": "#FF3FD2", "tooth": "#EDE3CC",
        "iron": "#3C3E46", "loin": "#4B3A52",
    }
    return egg("Hecatoncheir", colors, paint, {**fists, **crest})  # noqa: F821


def cerberus():
    # Cerbère : lui roulé en boule, noir bringé de rouge bordeaux. Devant, la tête du milieu : sourcils froncés, yeux or blanc, museau
    # anthracite, truffe et crocs ; sur les côtés, les yeux bleu roi (sa gauche) et vert émeraude (sa droite) des deux autres
    # têtes ; tout autour, son collier de fer ; en haut, trois paires d'oreilles pointues ; en bas, son ventre anthracite
    face = decal(mirror([  # noqa: F821
        ".dd..",
        ".g...",
        ".....",
        "lll..",
        "nnl..",
        "lll..",
        "kf...",
    ]), -5, 14, {"d": "coatDark", "k": "ink", "g": "gold", "l": "coatLight", "n": "muzzle", "f": "tooth"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k == 9:
            return "iron"
        if 12 <= k <= 13 and abs(abs(angle) - 62) < 7:
            return "blue" if angle > 0 else "green"
        if k <= 3 and abs(angle) < 70:
            return "coatLight"
        if 4 <= k <= 15 and int((angle + 180 + k * 4) / 16) % 3 == 0:
            return "coatDark"
        return "coat"

    ears = both(blocks(("coatDark", (1, 2), (-2, -1), (17, 19)), ("coatDark", (5, 6), (-1, 0), (15, 17))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#2A2629", "coatLight": "#4E464C", "coatDark": "#8E1C2A", "muzzle": "#141214", "ink": "#0B0E1A", "gold": "#FFE7A0",
        "blue": "#3C6CFF", "green": "#2BE36F", "tooth": "#F1E8D4", "iron": "#3C3E46",
    }
    return egg("Cerberus", colors, paint, ears)  # noqa: F821


EGGS.update({"MarshmallowImp": marshmallow_imp, "WillOWisp": will_o_wisp, "ForgeKobold": forge_kobold, "StyxFerryman": styx_ferryman,
             "Nightmare": nightmare, "ForgeCyclops": forge_cyclops, "Hecatoncheir": hecatoncheir, "Cerberus": cerberus})  # noqa: F821
