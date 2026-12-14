# Œufs de la Savane (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def meerkat():
    # Suricate : sable, ventre crème, masque sombre, petites oreilles, dos rayé, queue fine à bout sombre
    mask = decal(mirror([".dd.", "dddd", "dddd", ".dd."]), -6, 14, {"d": "dark"})
    mask = {at: r for at, r in mask.items() if at[0] not in (-2, -1, 0, 1)}

    def paint(angle, h, i, j, k):
        hit = seen(mask, i, j, k)
        if hit:
            return hit
        if oval(angle, h, 38, 0.32, 0.24):
            return "cream"
        return "stripe" if abs(angle) > 110 and h > 0.3 and k % 4 == 0 else "tan"

    tail = bump(lambda a, h: wrap(a, h, 200, -40, 0.16, 0.1, 0.075) is not None, lambda a, h: "dark" if wrap(a, h, 200, -40, 0.16, 0.1, 0.075) > 0.8 else "stripe")
    ears = both(sprite([".dd", "ddd", "ddd"], 5, 18, (-1, 0), {"d": "dark"}))
    nose = {**blocks(("cream", (-2, 1), (-10, -8), (10, 11))), **blocks(("dark", (-1, 0), (-11, -11), (11, 11)))}
    return egg("Meerkat", {"tan": "#D9B07A", "cream": "#F2DDB4", "stripe": "#B98A57", "dark": "#5A3E2E"}, paint, {**tail, **ears, **nose})


def warthog():
    # Phacochère : gris-brun, crinière sombre en brosse, groin large et deux grandes défenses qui remontent
    def paint(angle, h, i, j, k):
        if h < 0.08 or spot(angle, h, [(62, 0.6), (75, 0.45)], 1.2):
            return "wart"
        return "deep" if abs(angle) > 125 and (k + int(abs(angle) / 12)) % 5 == 0 else "hide"

    snout = blocks(("snout", (-4, 3), (-11, -8), (7, 10)), ("hole", (1, 2), (-11, -11), (8, 9)), ("hole", (-3, -2), (-11, -11), (8, 9)))
    tusks = both(blocks(("tusk", (4, 6), (-10, -8), (8, 9)), ("tusk", (6, 7), (-10, -9), (9, 12)), ("tusk", (6, 6), (-10, -9), (13, 14))))
    ears = both(sprite(["..d", ".dd", "ddd", "ddd"], 5, 18, (-1, 0), {"d": "deep"}))
    return egg("Warthog", {"hide": "#8A6744", "deep": "#664A30", "mane": "#3E2A1C", "snout": "#B08A66", "wart": "#6E5236", "hole": "#3E2A1C", "tusk": "#FFF8EC"}, paint, {**crest(3, 1, lambda n: "mane", -3, 8, 12), **snout, **tusks, **ears})


def zebra():
    # Zèbre : rayures noires qui partent du dos et s'affinent vers l'avant, brosse rayée, museau sombre
    def paint(angle, h, i, j, k):
        if h < 0.09 or oval(angle, h, 26, 0.37, 0.11):
            return "muzzle"
        wide = 0.9 + 1.5 * min(1, abs(angle) / 110)
        return "stripe" if (k + 1.4 * math.sin(math.radians(abs(angle) * 2.2))) % 4 < wide and abs(angle) > 14 else "coat"

    ears = both({**sprite([".ss", "ccc", "ccc", "ccc"], 4, 20, (-2, -1), {"c": "coat", "s": "stripe"})})
    return egg("Zebra", {"coat": "#F7F5F0", "stripe": "#2B2A33", "muzzle": "#4A4752"}, paint, {**crest(3, 1, lambda n: "stripe" if n // 2 % 2 else "coat", -4, 8, 12), **ears})


def ostrich():
    # Autruche : boule de plumes noires, bouts d'ailes et éventail de queue blancs, haut rosé, bec plat et houppe
    def edge(angle):
        return 0.6 + 0.045 * abs((angle / 22) % 2 - 1)

    def paint(angle, h, i, j, k):
        return "skin" if h > edge(angle) else "plume"

    feathers = bump(lambda a, h: h < edge(a) and (int(a / 16) + int(h * 9)) % 2 == 0 and h > 0.1, "plume")
    collar = bump(lambda a, h: edge(a) - 0.1 < h < edge(a), "plume")
    wings = thick(bump(lambda a, h: ((abs(a) - 98) / 34) ** 2 + ((h - 0.4) / 0.17) ** 2 < 1, lambda a, h: "cream" if h < 0.36 else "plume"))
    tail = sprite(["..cc..cc..cc..", "..cc..cc..cc..", "...cc.cc.cc...", "....cccccc....", ".....cccc....."], -7, 16, (8, 9), {"c": "cream"})
    beak = {**blocks(("beak", (-3, 2), (-10, -6), (13, 13)), ("beak", (-2, 1), (-9, -6), (14, 14)))}
    tuft = blocks(("plume", (-1, 0), (0, 0), (20, 22)), ("plume", (1, 1), (0, 0), (21, 23)), ("plume", (-2, -2), (0, 0), (21, 23)))
    return egg("Ostrich", {"plume": "#2E2A30", "cream": "#F4F1EA", "skin": "#E3B9AC", "beak": "#F0A27C"}, paint, {**feathers, **collar, **wings, **tail, **beak, **tuft})


def giraffe():
    # Girafe : dorée, grandes taches brunes en réseau, deux ossicônes à bout sombre, crinière sur la nuque
    def paint(angle, h, i, j, k):
        if oval(angle, h, 26, 0.3, 0.2):
            return "muzzle"
        row = k // 5
        step = 45
        a = (angle + (step / 2 if row % 2 else 0)) % step
        return "patch" if k % 5 and 8 < a < step - 2 else "coat"

    horns = both(blocks(("coat", (2, 3), (-1, 0), (18, 23)), ("patch", (1, 4), (-2, 1), (24, 26))))
    ears = both(sprite(["cccc", "cccc", ".cc."], 6, 17, (-1, 0), {"c": "coat"}))
    return egg("Giraffe", {"coat": "#F2C46A", "patch": "#8A4A1E", "mane": "#7A4A26", "muzzle": "#F7E2B8"}, paint, {**crest(2, 1, lambda n: "mane", 2, 8, 11), **horns, **ears})


def rhino():
    # Rhinocéros : gris mauve à gros plis, une corne massive devant, une petite derrière
    def paint(angle, h, i, j, k):
        if oval(angle, h, 44, 0.3, 0.2):
            return "muzzle"
        return "fold" if h < 0.06 or (abs(angle) > 52 and k in (7, 13)) else "hide"

    plates = bump(lambda a, h: abs(a) > 62 and 0.4 < h < 0.63 and abs(abs(a) - 120) > 6, "hide")
    horn = {}
    for n in range(11):
        half = max(1, 3 - n // 3)
        j = -9 - (2 if n > 7 else 1 if n > 2 else 0)
        horn.update(blocks(("horn", (-half, half - 1), (j - half + 1, j + half), (11 + n, 11 + n))))
    small = blocks(("horn", (-1, 0), (-3, -2), (18, 22)), ("horn", (-2, 1), (-4, -1), (18, 20)))
    ears = both(sprite([".h.", "hhh", "hhh", "hhh"], 4, 20, (1, 2), {"h": "fold"}))
    return egg("Rhino", {"hide": "#A8A0A6", "fold": "#7E767E", "muzzle": "#B9AEB4", "horn": "#FFF3DA"}, paint, {**plates, **horn, **small, **ears})


def elephant():
    # Éléphant : gris bleuté, deux très larges oreilles roses dedans, trompe recourbée, défenses dorées
    def paint(angle, h, i, j, k):
        return "nail" if h < 0.06 and int(angle / 18) % 2 else "deep" if h < 0.13 or (abs(angle) > 130 and k % 6 == 0) else "hide"

    ear = [".hhhhh.", "hhhhhhh", "hhhhhhh", "hhhhhhh", "hhhhhhh", "hhhhhhh", ".hhhhhh", ".hhhhh.", "..hhh.."]
    inner = [".....", ".pppp", ".pppp", ".pppp", ".pppp", "..ppp", "..pp."]
    ears = both({**sprite(ear, 7, 17, (-2, -1), {"h": "hide"}), **sprite(inner, 7, 17, (-3, -3), {"p": "inner"})})
    trunk = blocks(
        ("light", (-2, 1), (-10, -7), (11, 13)), ("deep", (-2, 1), (-10, -7), (10, 10)), ("light", (-2, 1), (-11, -8), (8, 9)), ("deep", (-2, 1), (-11, -8), (7, 7)),
        ("light", (-2, 1), (-12, -9), (5, 6)), ("deep", (-2, 1), (-12, -10), (4, 4)), ("light", (-2, 1), (-14, -10), (2, 3)), ("deep", (-2, 1), (-15, -14), (3, 4)), ("inner", (-1, 0), (-15, -15), (5, 5)),
    )
    tusks = both(blocks(("tusk", (3, 4), (-10, -8), (7, 8)), ("tusk", (3, 4), (-11, -10), (6, 7)), ("tusk", (3, 4), (-12, -12), (7, 8))))
    return egg("Elephant", {"hide": "#94A0B4", "light": "#A6B2C6", "deep": "#76829A", "inner": "#E8A6B4", "tusk": "#FFC93C", "nail": "#F2EBDD", "tuft": "#5C667A"}, paint, {**ears, **trunk, **tusks, **blocks(("tuft", (-1, 0), (-1, 1), (20, 21)))})


def solar_lion():
    # Lion solaire : doré, crinière orange en couronne autour du devant, et un soleil de rayons derrière elle
    def ring(angle, h, size):
        return math.hypot(angle / 52, (h - 0.53) / 0.33) < size

    def paint(angle, h, i, j, k):
        if oval(angle, h, 24, 0.42, 0.13):
            return "cream"
        return "coat" if ring(angle, h, 0.86) or h < 0.16 else "maneDeep" if abs(angle) > 95 and h < 0.3 else "mane"

    def lock(angle, h):
        turn = math.degrees(math.atan2((h - 0.53) / 0.33, angle / 52))
        return "maneDeep" if int(turn / 18 + 20) % 2 else "mane"

    mane = thick(bump(lambda a, h: ring(a, h, 1.45) and not ring(a, h, 0.9), lock))
    rays = {}
    for n in range(13):
        t = math.radians(-10 + n * 200 / 12)
        for r in range(8, 16 if n % 2 == 0 else 13):
            wide = 1 if r < 12 else 0
            x, z = math.cos(t) * r, 10.5 + math.sin(t) * r * 1.05
            for a in range(-wide, wide + 1):
                rays[(round(x - math.sin(t) * a - 0.5), 1, round(z + math.cos(t) * a - 0.5))] = "flame" if r > 12 else "ray"
                rays[(round(x - math.sin(t) * a - 0.5), 2, round(z + math.cos(t) * a - 0.5))] = "flame" if r > 12 else "ray"
    nose = stamp(mirror(["nn", "n."]), -2, 10, {"n": "nose"})
    ears = both(ball((5, -3, 18), 2.0, "coat"))
    return egg("SolarLion", {"coat": "#F4C25A", "cream": "#FFF0CF", "mane": "#FF8A2A", "maneDeep": "#E8631C", "nose": "#6E3B2A", "ray": "#FFE27A", "flame": "#FFB02E"}, paint, {**rays, **mane, **ears, **nose})


EGGS.update({"Meerkat": meerkat, "Warthog": warthog, "Zebra": zebra, "Ostrich": ostrich, "Giraffe": giraffe, "Rhino": rhino, "Elephant": elephant, "SolarLion": solar_lion})  # noqa: F821
