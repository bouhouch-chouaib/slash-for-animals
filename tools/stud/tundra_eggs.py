# Œufs de la Toundra (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def lemming():
    # Lemming : boule rousse, joues et ventre crème, raie sombre sur le crâne, petites oreilles, une baie devant
    def paint(angle, h, i, j, k):
        if oval(abs(angle) - 34, h, 22, 0.62, 0.11) or oval(angle, h, 44, 0.32, 0.24):
            return "cream"
        return "stripe" if abs(i + 0.5) < 1.1 and h > 0.55 and (j > -8) else "pale" if h < 0.08 else "rust"

    ears = both({**ball((6, 0, 17), 1.9, "rust"), **blocks(("pink", (6, 6), (-3, -2), (16, 17)))})
    paws = both(blocks(("rust", (2, 3), (-11, -9), (5, 7))))
    berry = {**ball((0, -10, 6.5), 2.2, "berry"), **blocks(("leaf", (-2, 1), (-11, -10), (9, 9)), ("leaf", (-1, 0), (-11, -10), (10, 10)))}
    nose = stamp(["dd"], -1, 12, {"d": "dark"})
    return egg("Lemming", {"rust": "#C4703A", "cream": "#F6E3C0", "pale": "#FFF3DE", "stripe": "#4A3226", "pink": "#FF9DB5", "dark": "#2E2420", "berry": "#E8344E", "leaf": "#4CB050"}, paint, {**berry, **ears, **paws, **nose})


def snowy_owl():
    # Harfang des neiges : blanc tacheté de barres sombres, disques du visage, yeux jaunes, petit bec, ailes repliées
    eyes = decal(mirror([".yyyy", ".ykky", ".ykky", ".yyyy"]), -5, 15, {"y": "yellow", "k": "dark"})

    def paint(angle, h, i, j, k):
        hit = seen(eyes, i, j, k)
        if hit:
            return hit
        if oval(angle, h, 46, 0.66, 0.17):
            return "pure"
        return "dark" if h < 0.86 and k % 3 == 1 and (int(angle / 9) + k // 3 * 2) % 4 == 0 and not oval(angle, h, 26, 0.3, 0.2) else "snow"

    wings = bump(lambda a, h: ((abs(a) - 98) / 34) ** 2 + ((h - 0.4) / 0.25) ** 2 < 1, lambda a, h: "dark" if int(h * 20) % 3 == 0 and int(a / 10) % 3 == 0 else "shade")
    beak = blocks(("beak", (-1, 0), (-10, -8), (11, 12)), ("beak", (-1, 0), (-10, -10), (10, 10)))
    feet = both(blocks(("pure", (1, 4), (-9, -6), (0, 1)), ("beak", (2, 2), (-10, -10), (0, 0)), ("beak", (4, 4), (-10, -10), (0, 0))))
    tail = blocks(("shade", (-3, 2), (7, 10), (2, 3)))
    return egg("SnowyOwl", {"snow": "#F4F6FA", "pure": "#FFFFFF", "shade": "#DDE4EE", "dark": "#2F3036", "yellow": "#FFC93C", "beak": "#3A3A40"}, paint, {**wings, **beak, **feet, **tail})


def penguin():
    # Manchot : noir, grand ventre blanc, joues orangées, bec et pieds orange, nageoires sur les côtés
    def paint(angle, h, i, j, k):
        if oval(angle, h, 50, 0.32, 0.31):
            return "cream" if h > 0.53 else "belly"
        return "cheek" if oval(abs(angle) - 60, h, 15, 0.6, 0.12) else "black"

    fins = thick(bump(lambda a, h: ((abs(a) - 96) / 22) ** 2 + ((h - 0.42) / 0.24) ** 2 < 1, "fin"))
    tips = both(sprite(["f.", "ff", "ff", "ff", ".f"], 10, 9, (-1, 1), {"f": "fin"}))
    beak = blocks(("orange", (-2, 1), (-10, -7), (13, 14)), ("orange", (-1, 0), (-12, -7), (13, 14)), ("cheek", (-2, 1), (-10, -8), (12, 12)))
    feet = both(blocks(("orange", (1, 5), (-9, -5), (0, 0)), ("orange", (1, 1), (-10, -10), (0, 0)), ("orange", (3, 3), (-10, -10), (0, 0)), ("orange", (5, 5), (-10, -10), (0, 0))))
    return egg("Penguin", {"black": "#23262E", "fin": "#343945", "belly": "#F7F8FA", "cream": "#FFE9B0", "cheek": "#FFB347", "orange": "#FF8A1F"}, paint, {**fins, **tips, **beak, **feet})


def seal_pup():
    # Bébé phoque : blanc duveteux, grands yeux sombres et truffe, sur un bloc de glace, nageoires devant et derrière
    eyes = decal(mirror([".kkw", ".kkk", ".kkk"]), -4, 14, {"k": "nose", "w": "soft"})

    def paint(angle, h, i, j, k):
        hit = seen(eyes, i, j, k)
        if hit:
            return hit
        return "soft" if oval(angle, h, 36, 0.5, 0.14) else "grey" if abs(angle) > 110 and spot(angle, h, [(130, 0.6), (155, 0.4), (170, 0.72)], 1.5) else "fluff"

    nose = {**stamp(["ssssss", "ssssss", ".ssss."], -3, 11, {"s": "soft"}), **stamp(["nn"], -1, 11, {"n": "nose"}, 2), **stamp(["w....w"], -3, 10, {"w": "grey"}, 2)}
    ice = {}
    for i in range(-11, 11):
        for j in range(-11, 11):
            r = math.hypot(i + 0.5, j + 0.5) + 0.7 * math.sin(math.atan2(j, i) * 7)
            for k in range(0, 3):
                if r < 10.6 - k * 0.9:
                    ice[(i, j, k)] = "iceLight" if k == 2 else "ice" if (i // 3 + j // 4) % 3 else "iceDark"
    for x, y, tall in ((9, -4, 6), (-9, 1, 8), (6, 7, 7), (-6, 8, 5)):
        ice.update(crystal(x, y, 1, tall, "iceLight", "iceDark"))  # noqa: F821
    fins = both(blocks(("fluff", (6, 9), (-9, -6), (3, 4)), ("grey", (8, 10), (-10, -9), (3, 3))))
    tail = both(blocks(("fluff", (0, 1), (8, 10), (5, 6)), ("grey", (1, 4), (10, 11), (6, 7))))
    return egg("SealPup", {"fluff": "#F7F8FC", "soft": "#FFFFFF", "grey": "#D6DCE6", "nose": "#26262C", "ice": "#9FD3F5", "iceLight": "#CDEBFF", "iceDark": "#6FB4E6"}, paint, {**ice, **fins, **tail, **nose})


def reindeer():
    # Renne : brun, collerette crème ébouriffée, sabots de glace, grands bois sombres aux pointes de glace
    def paint(angle, h, i, j, k):
        if h < 0.08:
            return "hoof"
        return "cream" if oval(angle, h, 30, 0.6, 0.1) or (abs(angle) > 150 and h < 0.35) else "dark" if h < 0.17 else "brown"

    def ruff(angle, h, size=1.0):
        # Poitrail ébouriffé : large sous le museau, en pointe vers le bas, bord en mèches
        low = 0.14 + abs(angle) / 62 * 0.3 + 0.05 * (int((angle + 180) / 10) % 2)
        return abs(angle) < 62 * size and low / size < h < 0.47

    fur = bump(ruff, "cream")
    fur.update({c: "light" for c in thick(fur) if ruff(*where(*c)[:2], 0.72)})
    antlers = both(blocks(
        ("dark", (2, 3), (-1, 0), (18, 22)), ("dark", (4, 5), (-1, 0), (21, 23)), ("dark", (6, 7), (-1, 0), (22, 27)), ("dark", (8, 9), (-1, 0), (25, 26)), ("dark", (3, 4), (-1, 0), (24, 26)),
        ("glow", (6, 7), (-1, 0), (28, 29)), ("tip", (6, 6), (-1, 0), (30, 30)), ("glow", (9, 10), (-1, 0), (27, 28)), ("tip", (10, 10), (-1, 0), (29, 29)), ("glow", (3, 4), (-1, 0), (27, 28)),
        ("dark", (2, 3), (-5, -2), (19, 20)), ("glow", (2, 3), (-6, -5), (21, 22)),
    ))
    ears = both(sprite(["bbbb", "bbbb", ".bb."], 6, 17, (-1, 0), {"b": "brown"}))
    nose = {**stamp([".cccc.", "cccccc", "cccccc"], -3, 13, {"c": "cream"}), **stamp(["nn", "nn"], -1, 13, {"n": "nose"}, 2)}
    return egg("Reindeer", {"brown": "#8A5434", "cream": "#E6D3B0", "light": "#FAF0DC", "dark": "#4E3021", "nose": "#3B2B26", "hoof": "#7CC4EE", "glow": "#7FD8FF", "tip": "#E6FBFF"}, paint, {**fur, **antlers, **ears, **nose})


def polar_bear():
    # Ours polaire : blanc, oreilles rondes, armure de glace sur les épaules et couronne de pics, empreinte devant
    paw = decal(["..p..p..", "..p..p..", "p......p", "p.pppp.p", ".pppppp.", ".pppppp.", "..pppp.."], -4, 10, {"p": "print"})

    def paint(angle, h, i, j, k):
        hit = seen(paw, i, j, k)
        if hit:
            return hit
        return "cream" if h < 0.1 or oval(angle, h, 34, 0.3, 0.22) else "snow"

    def armour(angle, h):
        return abs(angle) > 48 and 0.44 < h < 0.66 + 0.04 * (int(abs(angle) / 22) % 2)

    plates = thick(bump(armour, lambda a, h: "glow" if h < 0.5 else "ice" if int(abs(a) / 22) % 2 else "spike"))
    spikes = {}
    for a, level, tall in ((75, 13, 7), (110, 13, 8), (150, 13, 7), (180, 13, 9)):
        for s in (1, -1) if a < 180 else (1,):
            t = math.radians(a * s)
            r = radius(level / LAYERS) + 1  # noqa: F821
            spikes.update(crystal(math.sin(t) * r - 0.5, -math.cos(t) * r - 0.5, level, tall, "spike", "glow", math.sin(t) * 0.35, -math.cos(t) * 0.35))  # noqa: F821
    ears = both({**ball((5, -2, 18), 2.4, "snow"), **blocks(("cream", (5, 5), (-5, -4), (17, 18)))})
    nose = {**stamp(["cccccc", "cccccc", "cccccc"], -3, 13, {"c": "snow"}, 2), **stamp(["nnnn", ".nn."], -2, 13, {"n": "nose"}, 3)}
    crown = {**crystal(-1, 0, 18, 8, "spike", "glow"), **crystal(2, 2, 18, 6, "spike", "glow", 0.2), **crystal(-4, 2, 18, 6, "spike", "glow", -0.2)}  # noqa: F821
    return egg("PolarBear", {"snow": "#FAF9F5", "cream": "#E6DDC8", "nose": "#26272E", "glow": "#3FB6F2", "spike": "#DDF8FF", "ice": "#B4E2F8", "print": "#4FB3E8"}, paint, {**plates, **spikes, **crown, **ears, **nose})


def frost_mammoth():
    # Mammouth de givre : fourrure bleu nuit en mèches aux bouts d'aurore, rideau d'aurore vert et violet, défenses
    # géantes en cristal de glace qui remontent devant, trompe, couronne de cristaux
    def curtain(angle):
        return 0.66 + 0.05 * math.sin(math.radians(angle * 4)) + 0.02 * (int((angle + 180) / 12) % 2)

    def paint(angle, h, i, j, k):
        if h < 0.06:
            return "foot"
        top = curtain(angle)
        if abs(angle) > 40 and top - 0.17 < h < top:
            return "auroraG" if h > top - 0.085 else "auroraV"
        return "light" if h > 0.86 else "night"

    # Jupe de mèches : longueurs inégales, bout lumineux
    def lock(angle):
        n = int((angle + 180) / 15)
        return 0.1 + 0.05 * (n % 3), "auroraG" if n % 2 else "auroraV"

    def hair(angle, h):
        low, tip = lock(angle)
        return tip if h < low + 0.06 else "dark" if int((angle + 180) / 15) % 2 else "night"

    def skirt(angle, h):
        return lock(angle)[0] < h < 0.44 and abs(angle) > 34 and (angle + 180) % 15 > 2.5

    fur = thick(bump(skirt, hair))
    dome = {**ball((0, 1, 19), 4.2, "night", 0.8), **blocks(("dark", (-1, 0), (3, 5), (20, 23)), ("auroraG", (-1, 0), (4, 5), (24, 25)), ("dark", (-1, 0), (6, 7), (17, 20)), ("auroraV", (-1, 0), (7, 8), (21, 22)))}
    crown = {**crystal(-1, -2, 21, 7, "crystal", "ice"), **crystal(-4, -2, 20, 5, "crystal", "ice", -0.2), **crystal(2, -2, 20, 5, "crystal", "ice", 0.2)}  # noqa: F821
    trunk = blocks(
        ("night", (-2, 1), (-10, -7), (10, 13)), ("light", (-2, 1), (-10, -7), (9, 9)), ("night", (-2, 1), (-11, -8), (6, 8)), ("light", (-2, 1), (-11, -8), (5, 5)),
        ("night", (-1, 0), (-11, -9), (2, 4)), ("night", (-1, 0), (-13, -9), (1, 1)), ("light", (-1, 0), (-13, -13), (2, 2)),
    )
    tusks = both(blocks(
        ("dark", (3, 6), (-9, -6), (8, 11)), ("crystal", (4, 6), (-11, -9), (7, 9)), ("ice", (5, 7), (-12, -11), (6, 8)), ("crystal", (5, 7), (-14, -12), (6, 8)),
        ("crystal", (5, 6), (-15, -14), (8, 11)), ("ice", (4, 5), (-15, -14), (12, 12)), ("crystal", (4, 5), (-15, -14), (13, 14)), ("crystal", (4, 4), (-14, -14), (15, 16)),
    ))
    ears = both(sprite(["ddd.", "dddd", "dddd", ".dd."], 7, 15, (-1, 0), {"d": "dark"}))
    nails = both(blocks(("nail", (2, 2), (-8, -7), (0, 1)), ("nail", (4, 4), (-8, -6), (0, 1))))
    colors = {"night": "#2C3870", "dark": "#1E2650", "light": "#46569A", "foot": "#161A2E", "auroraG": "#4DFFB0", "auroraV": "#B46BFF", "crystal": "#C8F4FF", "ice": "#8FD8FF", "nail": "#D9E4F0"}
    return egg("FrostMammoth", colors, paint, {**fur, **dome, **crown, **trunk, **ears, **tusks, **nails})


def frost_dragon():
    # Dragon de givre : écailles bleu glace, ventre blanc en plaques, dos foncé, ailes de cristal turquoise repliées
    # sur les flancs (bras foncé devant, deux doigts), crête de cristaux sur le dos, deux cornes de cristal pâle,
    # museau aux narines foncées, queue enroulée autour du bas qui finit en cristal
    def paint(angle, h, i, j, k):
        if oval(angle, h, 40, 0.36, 0.27):
            return "plate" if k % 3 == 0 else "belly"
        return "deep" if abs(angle) > 150 and h > 0.3 else "ice"

    def wing(angle, h):
        a = abs(angle)
        if not 66 < a < 142:
            return False
        top = 0.74 - (a - 66) / 76 * 0.24
        low = 0.3 + 0.05 * math.cos((a - 66) / 25 * math.pi * 2)
        return low < h < top

    def wing_color(angle, h):
        # Bras foncé le long du bord du haut, un doigt foncé au milieu, le reste en cristal
        a = abs(angle)
        return "deep" if h > 0.74 - (a - 66) / 76 * 0.24 - 0.06 or abs(a - 104) < 3 else "crystal"

    wings = bump(wing, wing_color)

    def tail(angle, h):
        return wrap(angle, h, 185, 55, 0.07, 0.16, 0.06) is not None

    def tail_color(angle, h):
        along = wrap(angle, h, 185, 55, 0.07, 0.16, 0.06)
        return "crystal" if along is not None and along > 0.84 else "ice"

    coil = bump(tail, tail_color)
    # Crête : trois petits cristaux fins couchés vers l'arrière, au milieu du dos
    ridge = {}
    for h, tall in ((0.8, 4), (0.62, 4), (0.44, 3)):
        level = round(h * LAYERS)  # noqa: F821
        j = math.floor(radius(h))  # noqa: F821
        for n in range(tall):
            for i in (-1, 0):
                ridge[(i, j + 1 + n // 2, level + n)] = "crystal" if i < 0 else "crystalD"
    horns = both({**crystal(3, 1, 17, 7, "pale", "crystal", 0.25, 0.3)})  # noqa: F821
    snout = {**stamp([".iiii.", "iiiiii", ".iiii."], -3, 10, {"i": "ice"}), **stamp(["n..n"], -2, 10, {"n": "nostril"}, 2)}
    colors = {
        "ice": "#9AD9F7", "deep": "#3E78C9", "belly": "#EEF9FF", "plate": "#CFE6F2", "crystal": "#2EF0D2", "crystalD": "#17B9A6",
        "pale": "#C9FFF6", "nostril": "#24386E",
    }
    return egg("FrostDragon", colors, paint, {**wings, **coil, **ridge, **horns, **snout})


EGGS.update({"Lemming": lemming, "SnowyOwl": snowy_owl, "Penguin": penguin, "SealPup": seal_pup, "Reindeer": reindeer, "PolarBear": polar_bear, "FrostMammoth": frost_mammoth, "FrostDragon": frost_dragon})  # noqa: F821
