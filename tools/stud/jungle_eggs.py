# Œufs de la Jungle (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def dart_frog():
    # Grenouille dard : bleu vif couvert de pois noirs, ventre bleu clair, deux gros yeux noirs, pelotes de doigts
    dots = [(58, 0.75), (84, 0.6), (112, 0.76), (64, 0.42), (97, 0.36), (128, 0.55), (150, 0.78), (160, 0.4), (130, 0.22), (80, 0.2), (180, 0.6), (30, 0.82)]

    def paint(angle, h, i, j, k):
        if oval(angle, h, 38, 0.34, 0.26):
            return "belly"
        return "dot" if spot(angle, h, dots, 1.35) else "deep" if h < 0.08 else "blue"

    eyes = both({**ball((6, -2, 17), 2.3, "dot"), (6, -5, 18): "pad", (6, -4, 18): "pad"})
    toes = both(blocks(("pad", (2, 3), (-9, -7), (0, 1)), ("pad", (5, 6), (-8, -6), (0, 1))))
    return egg("DartFrog", {"blue": "#2E8BFF", "deep": "#1E5FD0", "belly": "#9CCBFF", "dot": "#1B1A24", "pad": "#7FD0FF"}, paint, {**eyes, **toes})


def toucan():
    # Toucan : noir, plastron crème, peau bleue, bec orange géant à arête jaune et bout noir, queue rouge dessous
    ring = decal(mirror(["...rr", "..rrr", "...rr"]), -5, 14, {"r": "ring"})

    def paint(angle, h, i, j, k):
        hit = seen(ring, i, j, k)
        if hit:
            return hit
        return "bib" if oval(angle, h, 42, 0.45, 0.27) else "red" if abs(angle) > 140 and h < 0.22 else "plume"

    rows = ["yyyyyyyy....", "ooooooooyy..", "oooooooooook", "ooooooooookk", "lllllll...kk", "..........k."]
    bill = profile([r[::-1] for r in rows], -19, 15, (-2, 1), {"o": "bill", "y": "ridge", "l": "low", "k": "tip"})
    wings = bump(lambda a, h: ((abs(a) - 100) / 30) ** 2 + ((h - 0.42) / 0.2) ** 2 < 1, "wing")
    tail = blocks(("wing", (-2, 1), (8, 10), (4, 5)), ("wing", (-2, 1), (9, 11), (2, 3)), ("red", (-2, 1), (8, 9), (2, 3)))
    return egg("Toucan", {"plume": "#2B2933", "wing": "#464358", "bib": "#FFF1C2", "bill": "#FF8A1E", "ridge": "#FFD23F", "low": "#F06A14", "tip": "#1B1A24", "ring": "#3FA8FF", "red": "#E8343A"}, paint, {**bill, **wings, **tail})


def sloth():
    # Paresseux : suspendu à une branche feuillue posée en travers du dessus, griffes crème, visage clair et bandeaux
    bands = decal(mirror([".....", "..mm..", ".mmmm.", "..mmmm", "...mmm"]), -6, 15, {"m": "mask"})

    def paint(angle, h, i, j, k):
        if oval(angle, h, 46, 0.62, 0.17):
            return seen(bands, i, j, k) or "face"
        return "deep" if h < 0.1 or (k * 3 + int(angle / 14)) % 7 == 0 else "fur"

    branch = {**blocks(("bark", (-13, 12), (-1, 0), (21, 22)), ("bark", (8, 9), (-1, 0), (23, 24)))}
    leaves = {**ball((-13, 0, 22.5), 2.3, "leaf"), **ball((9, 0, 25.5), 2.0, "leafDark"), **ball((13, 0, 22), 2.2, "leaf")}
    arms = both({**sprite([".ff", "fff", "fff", "fff", "fff"], 4, 20, (-2, 1), {"f": "fur"}), **blocks(("claw", (4, 4), (-2, -2), (21, 23)), ("claw", (6, 6), (-2, -2), (21, 23)), ("claw", (4, 6), (-1, 0), (23, 23)))})
    nose = stamp(["nn"], -1, 12, {"n": "nose"})
    return egg("Sloth", {"fur": "#B08F6E", "deep": "#8A6A4E", "face": "#F1E2C6", "mask": "#5A4030", "nose": "#3A2A20", "claw": "#EDE3D0", "bark": "#7A5232", "leaf": "#3FBF5A", "leafDark": "#2E9A48"}, paint, {**branch, **leaves, **arms, **nose})


def monkey():
    # Singe : brun, visage crème en cœur, grandes oreilles rondes, queue en spirale derrière et une banane
    def paint(angle, h, i, j, k):
        if oval(abs(angle) - 17, h, 22, 0.64, 0.12) or oval(angle, h, 34, 0.53, 0.12):
            return "face"
        return "belly" if oval(angle, h, 30, 0.22, 0.14) else "deep" if h < 0.07 else "fur"

    ears = both({**sprite([".fff.", "fffff", "fffff", "fffff", ".fff."], 7, 15, (-1, 0), {"f": "fur"}), **sprite(["eee", "eee", "eee"], 8, 14, (-2, -2), {"e": "ear"})})
    tail = {**profile(["ttt", "ttt", ".tt", ".tt"], 8, 6, (2, 3), {"t": "deep"}), **blocks(("deep", (2, 3), (9, 10), (6, 16)), ("deep", (-4, 3), (9, 10), (15, 16)), ("deep", (-4, -3), (9, 10), (10, 16)), ("deep", (-4, 0), (9, 10), (10, 11)), ("deep", (-1, 0), (9, 10), (11, 13)))}
    muzzle = {**stamp([".mmmm.", "mmmmmm", ".mmmm."], -3, 11, {"m": "face"}), **stamp(["nn"], -1, 11, {"n": "nose"}, 2)}
    banana = {**stamp(["..........b", ".........yy", "........yyy", ".......yyy.", "yy..yyyyy..", "byyyyyyy...", ".yyyyy....."], -2, 8, {"y": "banana", "b": "stem"}, 2)}
    tuft = blocks(("deep", (-2, 1), (-3, -1), (19, 20)), ("deep", (0, 1), (-4, -3), (20, 21)))
    return egg("Monkey", {"fur": "#9A6238", "deep": "#74482A", "face": "#F3DDB8", "belly": "#E8C29A", "ear": "#E9A98F", "nose": "#4A2E1C", "banana": "#FFD84A", "stem": "#6B4A2A"}, paint, {**ears, **tail, **muzzle, **banana, **tuft})


def leaf_crown(level, turns=9):
    # Couronne de feuilles de la jungle autour du dessus
    out = {}
    for n in range(turns):
        a = math.radians(n * 360 / turns + 8)
        for r, up in ((radius(level / LAYERS) + 0.5, 0), (radius(level / LAYERS) + 1.5, 0), (radius(level / LAYERS) + 1.5, 1), (radius(level / LAYERS) + 2.5, 1)):
            x, y = math.sin(a) * r, -math.cos(a) * r
            for b in (-1, 0, 1) if up == 0 else (0,):
                out[(round(x + math.cos(a) * b - 0.5), round(y + math.sin(a) * b - 0.5), level + up)] = "leaf" if n % 2 else "leafDark"
    return out


def tapir():
    # Tapir : noir devant, selle blanche derrière, courte trompe, oreilles bordées de blanc, couronne de feuilles
    def paint(angle, h, i, j, k):
        if abs(angle) > 72 + 10 * math.sin(h * 9) and h > 0.12:
            return "snow"
        return "grey" if oval(abs(angle) - 34, h, 14, 0.66, 0.07) else "black"

    trunk = blocks(("grey", (-3, 2), (-10, -7), (9, 12)), ("grey", (-2, 1), (-12, -9), (8, 11)), ("grey", (-2, 1), (-13, -12), (6, 9)), ("nose", (-2, 1), (-14, -13), (6, 6)))
    ears = both(sprite([".ww.", "wbbw", "bbbb", "bbbb"], 4, 20, (-1, 0), {"w": "snow", "b": "black"}))
    flower = {**blocks(("flower", (-3, 2), (-6, -6), (17, 18)), ("flower", (-2, 1), (-6, -6), (16, 19)), ("heart", (-1, 0), (-7, -6), (17, 18)))}
    return egg("Tapir", {"black": "#3A3B47", "snow": "#F4F1EA", "grey": "#5C5C6B", "nose": "#85838F", "leaf": "#3FBF5A", "leafDark": "#2E9A48", "flower": "#FF7AB8", "heart": "#FFD23F"}, paint, {**leaf_crown(16), **trunk, **ears, **flower})


def panther():
    # Panthère noire : noir bleuté, rosettes sombres, oreilles de félin, yeux jaunes et longue queue enroulée
    eyes = decal(mirror(["....yy", "..ykky", "..ykky", "..yyy."]), -6, 14, {"y": "eye", "k": "rosette"})
    marks = [(70, 0.72), (95, 0.55), (120, 0.75), (70, 0.38), (145, 0.58), (112, 0.36), (170, 0.74), (172, 0.42)]

    def paint(angle, h, i, j, k):
        hit = seen(eyes, i, j, k)
        if hit:
            return hit
        if oval(angle, h, 22, 0.5, 0.09):
            return "muzzle"
        return "rosette" if spot(angle, h, marks, 1.9) and not spot(angle, h, marks, 0.8) else "coat"

    tail = thick(bump(lambda a, h: wrap(a, h, 200, -48, 0.2, 0.12, 0.085) is not None, lambda a, h: "rosette" if wrap(a, h, 200, -48, 0.2, 0.12, 0.085) > 0.82 else "muzzle"))
    ears = both({**sprite(["..cc", ".ccc", "cccc", "cccc", "cccc"], 3, 21, (-1, 0), {"c": "coat"}), **sprite([".i", "ii", "ii"], 4, 19, (-2, -2), {"i": "inner"})})
    nose = stamp(["nn"], -1, 11, {"n": "nose"})
    return egg("NightPanther", {"coat": "#2A2D3E", "rosette": "#14151F", "muzzle": "#3C4058", "inner": "#6A6E8C", "nose": "#8A8FB0", "eye": "#FFD23F"}, paint, {**tail, **ears, **nose})


def tiger():
    # Tigre : orange, grosses rayures noires en pointe bordées d'or, ventre blanc, marque du front, queue annelée
    mark = decal(mirror(["kk.", "gkk", ".k.", "gkk", ".k."]), -3, 17, {"k": "stripe", "g": "gold"})

    def paint(angle, h, i, j, k):
        hit = seen(mark, i, j, k)
        if hit:
            return hit
        if oval(angle, h, 40, 0.36, 0.25):
            return "snow"
        band = (k + 1 + abs(angle) / 60) % 5
        wide = 2.2 * min(1, max(0, abs(angle) - 42) / 45)
        return "stripe" if band < wide else "gold" if band < wide + 0.75 and wide > 0.6 else "orange"

    def tail_role(a, h):
        t = wrap(a, h, 200, -42, 0.17, 0.11, 0.085)
        return "stripe" if t > 0.84 or int(t * 14) % 3 == 0 else "orange"

    tail = thick(bump(lambda a, h: wrap(a, h, 200, -42, 0.17, 0.11, 0.085) is not None, tail_role))
    ears = both({**sprite([".kk.", "oooo", "oooo", "oooo", "oooo"], 4, 20, (-1, 0), {"k": "stripe", "o": "orange"}), **sprite(["ww", "ww"], 5, 18, (-2, -2), {"w": "snow"})})
    nose = stamp(["nn", "nn"], -1, 12, {"n": "nose"})
    return egg("Tiger", {"orange": "#FF8A2A", "stripe": "#2B2333", "snow": "#FFF6EC", "nose": "#FF8FA3", "gold": "#FFC21A"}, paint, {**tail, **ears, **nose})


def jade_gorilla():
    # Gorille de jade : ardoise, poitrail et visage gris clair, grosse arcade, gerbe de cristaux de jade au sommet
    # et le long du dos, gros poings posés devant
    def paint(angle, h, i, j, k):
        if oval(angle, h, 30, 0.62, 0.12) or oval(abs(angle) - 18, h, 19, 0.36, 0.11):
            return "skin"
        return "vein" if abs(angle) > 60 and (k * 5 + int(abs(angle) / 9) * 3) % 17 == 0 else "deep" if h < 0.1 else "fur"

    brow = stamp(["dddddddddd", "dddddddddd"], -5, 15, {"d": "deep"}, 2)
    nose = stamp(["n..n"], -2, 12, {"n": "deep"})
    fists = both({**ball((6, -8, 1.7), 2.3, "skin"), **blocks(("fur", (7, 9), (-6, -2), (2, 6)))})
    gems = {
        **crystal(0, -1, 18, 10, "jade", "jadeDeep"), **crystal(-4, 0, 17, 8, "jade", "jadeDeep", -0.35), **crystal(4, 0, 17, 7, "jade", "jadeDeep", 0.35), **crystal(1, 3, 17, 7, "jade", "jadeDeep", 0.1, 0.3),
        **crystal(-4, 7, 12, 7, "jade", "jadeDeep", -0.2, 0.4), **crystal(4, 7, 11, 7, "jade", "jadeDeep", 0.2, 0.4), **crystal(0, 8, 8, 6, "jade", "jadeDeep", 0, 0.4),
    }
    return egg("JadeGorilla", {"fur": "#4A5068", "deep": "#363A4E", "skin": "#9AA0B4", "jade": "#3CF59A", "jadeDeep": "#1E9E63", "vein": "#2FC77E"}, paint, {**brow, **nose, **fists, **gems})


EGGS.update({"DartFrog": dart_frog, "Toucan": toucan, "Sloth": sloth, "Monkey": monkey, "Tapir": tapir, "NightPanther": panther, "Tiger": tiger, "JadeGorilla": jade_gorilla})  # noqa: F821
