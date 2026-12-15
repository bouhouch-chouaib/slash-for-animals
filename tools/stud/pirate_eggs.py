# Œufs du Repaire des pirates (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def pufferfish():
    # Poisson-globe : déjà une boule ! Rose corail à ventre crème, taches foncées ; devant, le gros œil, le cache-œil et sa
    # lanière qui fait le tour en biais, la bouche en cul-de-poule ; piquants d'ivoire au bout rose ; nageoires et queue
    def paint(angle, h, i, j, k):
        # Lanière : un cercle penché
        if abs((h - 0.64) * LAYERS - (i + 0.5) * 0.28) < 0.6:  # noqa: F821
            return "ink"
        if spot(angle, h, [(62, 0.72), (110, 0.55), (150, 0.78), (160, 0.4)], 1.7):  # noqa: F821
            return "dark"
        return "cream" if h < 0.3 + (0.08 if abs(angle) < 60 else 0) else "coral"

    face = stamp([  # noqa: F821
        ".kkkk..wwww.",
        "kkkkkkwwppww",
        "kkkkkkwskkpw",
        "kkkkkkwpkkpw",
        ".kkkk..wwww.",
        "..kk........",
        "....llll....",
        "bb.lkwwkl.bb",
        "....llll....",
    ], -6, 14, {"k": "ink", "w": "white", "s": "white", "p": "iris", "l": "lip", "b": "lip"})
    lips = stamp(["llll", "....", "llll"], -2, 8, {"l": "lip"}, depth=2)  # noqa: F821
    thorns = {}
    for angle, h in ((0, 0.93), (70, 0.86), (-70, 0.86), (180, 0.86), (95, 0.66), (-95, 0.66), (130, 0.3), (-130, 0.3), (145, 0.62), (-145, 0.62), (62, 0.22), (-62, 0.22)):
        t, up = math.radians(angle), math.radians((h - 0.45) * 150)  # noqa: F821
        r = radius(h)  # noqa: F821
        for n in range(4):
            d = r * 0.96 + n * math.cos(up)  # noqa: F821
            cell = (math.floor(math.sin(t) * d), math.floor(-math.cos(t) * d), math.floor(h * LAYERS + n * math.sin(up)))  # noqa: F821
            thorns[cell] = "glow" if n == 3 else "cream"
    fins = blocks(("fin", (8, 10), (0, 1), (7, 9)), ("fin", (11, 11), (1, 1), (7, 10)), ("lip", (12, 12), (1, 1), (7, 10)))  # noqa: F821
    tail = profile(["..ffl", ".fffl", "ffff.", "ffff.", ".fffl", "..ffl"], 7, 12, (-1, 0), {"f": "fin", "l": "lip"})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coral": "#FF6F72", "dark": "#D9455C", "cream": "#FFF0D6", "ink": "#14151F", "white": "#FFFFFF", "iris": "#2BB7A8", "lip": "#E8476B",
        "fin": "#FFB3A0", "glow": "#FF3FA4",
    }
    return egg("Pufferfish", colors, paint, {**both(fins), **tail, **thorns, **face, **lips})  # noqa: F821


def thief_pelican():
    # Pélican chapardeur : une boule turquoise à ventre crème, le bandana vermillon à pois tiré sur les yeux et noué
    # derrière ; le bec couché sur le ventre, sa poche saumon et la gemme bleue qui dépasse ; ailes repliées sur les flancs
    def paint(angle, h, i, j, k):
        if k >= 15:
            return "scarfDark" if k == 15 else "cream" if k in (17, 18) and (round(angle / 24) % 2 == 0) and abs(angle - 24 * round(angle / 24)) < 7 else "scarf"
        if abs(angle) < 58 and k <= 11:
            return "cream"
        return "teal"

    face = stamp(mirror([  # noqa: F821
        "..dddd",
        "..wkkd",
        "..wkkw",
        "..wwww",
    ]), -6, 14, {"d": "tealDark", "w": "cream", "k": "ink"})
    for cell in list(face):
        if cell[0] in (3, -5) and cell[2] == 13:
            face[cell] = "cream"
    beak = blocks(  # noqa: F821
        ("cream", (-3, 2), (-11, -8), (10, 11)), ("cream", (-2, 1), (-15, -12), (10, 11)), ("light", (-4, -4), (-9, -8), (8, 11)), ("light", (3, 3), (-9, -8), (8, 11)), ("cream", (-1, 0), (-14, -8), (12, 12)), ("pouch", (-1, 0), (-16, -16), (8, 11)),
        ("pouch", (-3, 2), (-13, -8), (7, 7)), ("pouch", (-3, 2), (-13, -8), (4, 6)), ("pouch", (-2, 1), (-12, -8), (2, 3)),
    )
    gem = blocks(("gem", (-3, 2), (-14, -10), (8, 9)))  # noqa: F821
    wing = profile([  # noqa: F821
        ".llll....",
        "llllll...",
        "tllllltd.",
        "ttttttttd",
        ".tttttttd",
        "..DDDDDDd",
        "...DDDDd.",
        "....ddd..",
    ], -3, 13, (8, 9), {"l": "light", "t": "teal", "D": "tealDark", "d": "deep"})
    knot = blocks(("scarfDark", (-1, 0), (6, 8), (15, 17)), ("scarf", (1, 2), (7, 8), (12, 15)), ("scarf", (-3, -2), (7, 8), (11, 15)))  # noqa: F821
    tail = profile(["....dd", ".tttdd", "ttttd."], 6, 6, (-2, 1), {"t": "teal", "d": "deep"})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "teal": "#27C9BE", "light": "#6BE6D6", "tealDark": "#12899A", "deep": "#1B5C86", "cream": "#FFF2DA", "scarf": "#E8402F", "scarfDark": "#B52A22",
        "ink": "#0B0E1A", "pouch": "#FF8A78", "gem": "#2E7BFF",
    }
    return egg("ThiefPelican", colors, paint, {**both(wing), **knot, **tail, **face, **gem, **beak})  # noqa: F821


def ship_kobold():
    # Lutin de cale : en bas, le ciré violet, ses boutons et sa corde ; au milieu, le visage, le gros nez et la barbe blanche en
    # cascade ; en haut, le chapeau de pluie, son bord long derrière et sa corde ; oreilles pointues, maillet au flanc
    def paint(angle, h, i, j, k):
        if k >= 15:
            return "rope" if k == 17 else "coat"
        if 9 <= k <= 14 and abs(angle) < 62:
            return "skin"
        if 9 <= k <= 12 and abs(angle) < 85:
            return "snow"
        return "coatDark" if k <= 1 else "rope" if k == 5 else "coat"

    face = stamp(mirror([  # noqa: F821
        ".wwww.",
        "..kk..",
        "..kk..",
        "..kk..",
    ]), -6, 14, {"w": "snow", "k": "ink"})
    for cell in list(face):
        if cell[0] in (2, -4) and cell[2] == 13:
            face[cell] = "snow"
    beard = stamp(mirror([  # noqa: F821
        "....ww",
        "wwwwww",
        "wwwwww",
        "wwwww.",
        "wwwww.",
        "wwww..",
        "www...",
        "ww....",
        "w.....",
    ]), -6, 10, {"w": "snow"}, depth=2)
    nose = blocks(("nose", (-1, 0), (-12, -8), (10, 12)), ("nose", (-2, 1), (-11, -8), (10, 11)))  # noqa: F821
    brim = {}
    for i in range(-12, 12):
        for j in range(-12, 14):
            if math.hypot(i + 0.5, (j + 0.5) * (0.82 if j > 0 else 1)) < 9.0:  # noqa: F821
                brim[(i, j, 15 if j < 6 else 14)] = "coatDark"
    ears = both(blocks(("skin", (8, 9), (-2, 0), (11, 13)), ("skin", (10, 11), (-1, 0), (12, 14)), ("nose", (9, 9), (-3, -3), (12, 12))))  # noqa: F821
    feet = both(blocks(("boot", (1, 4), (-10, -5), (0, 1))))  # noqa: F821
    # Le maillet, debout contre son flanc droit
    hammer = blocks(("rope", (-11, -10), (-4, -3), (0, 7)), ("steel", (-12, -9), (-6, -1), (6, 9)), ("glow", (-12, -9), (-7, -7), (6, 9)), ("glow", (-12, -9), (0, 0), (6, 9)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#7B45D6", "coatDark": "#54299C", "skin": "#F6B68C", "nose": "#F2776B", "snow": "#F7F3EC", "boot": "#FFD24A", "rope": "#E9D2A4",
        "ink": "#0B0E1A", "steel": "#8FA6BE", "glow": "#B6FF2E",
    }
    return egg("ShipKobold", colors, paint, {**brim, **ears, **feet, **hammer, **face, **beard, **nose})  # noqa: F821


def duelist_narwhal():
    # Narval bretteur : une boule bleu glacier tachetée à ventre pâle, l'écharpe magenta en ceinture ; le bicorne prune à galon
    # d'argent posé dessus, sa plume ; devant, les yeux, la garde et la dent qui luit, la moustache ; nageoires et queue
    def paint(angle, h, i, j, k):
        if k in (5, 6):
            return "scarf"
        if abs(angle) < (66 if k < 5 else 46) and k <= 10:
            return "belly"
        if spot(angle, h, [(95, 0.55), (-100, 0.62), (130, 0.18), (-135, 0.4), (160, 0.62), (70, 0.12), (-75, 0.14)], 1.6):  # noqa: F821
            return "spot"
        return "ice"

    face = stamp(mirror([  # noqa: F821
        "ss....",
        ".ssss.",
        "..kkk.",
        "..wkk.",
        "..kkk.",
        "..kkk.",
    ]), -6, 15, {"s": "spot", "k": "ink", "w": "silver"})
    stache = stamp(mirror([  # noqa: F821
        "h.....",
        "hh....",
        ".hhhhh",
        "...hhh",
    ]), -6, 9, {"h": "hat"}, depth=2)
    guard = blocks(("silver", (-2, 1), (-10, -10), (8, 11)), ("silver", (-4, 3), (-10, -10), (9, 10)))  # noqa: F821
    tusk = blocks(("glow", (-1, 0), (-16, -11), (9, 10)), ("glow", (-1, 0), (-18, -17), (10, 10)), ("glow", (-1, -1), (-21, -19), (10, 10)))  # noqa: F821
    hat = {}
    for n, w in enumerate((10, 9, 7, 5, 3)):
        depth = (7, 7, 5, 4, 2)[n]
        for i in range(-w, w):
            edge = i in (-w, w - 1) or n == 4
            for j in range(-depth, depth):
                hat[(i, j, 17 + n)] = "silver" if edge else "hat"
    for i in (-11, 10):
        for j in range(-3, 3):
            hat[(i, j, 18)] = "silver"
    plume = blocks(("scarf", (3, 5), (-8, -8), (17, 19)), ("scarf", (4, 5), (-8, -6), (19, 21)), ("scarf", (4, 6), (-6, -3), (21, 22)), ("scarf", (5, 7), (-3, 2), (22, 23)), ("scarf", (5, 7), (3, 5), (21, 22)), ("scarf", (6, 7), (6, 6), (19, 21)))  # noqa: F821
    pans = blocks(("scarf", (-4, -2), (8, 10), (4, 6)), ("scarf", (-5, -3), (11, 12), (3, 5)), ("scarf", (0, 2), (8, 11), (5, 6)))  # noqa: F821
    fins = both(blocks(("ice", (8, 9), (-3, 0), (6, 9)), ("spot", (10, 10), (-4, -1), (5, 8)), ("spot", (11, 11), (-4, -2), (4, 6))))  # noqa: F821
    tail = {**blocks(("ice", (-2, 1), (8, 10), (1, 3)), ("ice", (-4, 3), (10, 12), (3, 4))), **both(blocks(("spot", (4, 6), (10, 12), (4, 5))))}  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "ice": "#8CCBEE", "spot": "#4583BC", "belly": "#E4EEF4", "hat": "#4A2A5E", "silver": "#C6D0DE", "scarf": "#F0329A", "ink": "#0B0E1A", "glow": "#D9F7FF",
    }
    return egg("DuelistNarwhal", colors, paint, {**hat, **plume, **pans, **fins, **tail, **face, **stache, **guard, **tusk})  # noqa: F821


def cannoneer_walrus():
    # Morse canonnier : une boule vieux rose à ventre crème, sanglée de prune ; devant, les coussinets, la truffe, la grande
    # défense et l'autre cerclée de bronze, un œil crevé ; le canon vert-de-gris couché sur la tête, sa mèche violette derrière
    def paint(angle, h, i, j, k):
        if abs(angle) < 42 and k <= 4:
            return "belly"
        if 62 < abs(angle) < 78 or 112 < abs(angle) < 128:
            return "strap" if k < 17 else "rose"
        return "dark" if k <= 1 else "rose"

    face = stamp([  # noqa: F821
        "dd........dd",
        "dddd....dddd",
        "..ddd..ddd..",
        ".bbkk..kkww.",
        ".bbkk..kkww.",
    ], -6, 16, {"d": "dark", "w": "ivory", "k": "ink", "b": "belly"})
    pads = stamp([  # noqa: F821
        "....kkkk....",
        "..ppkkkkpp..",
        ".pppppppppp.",
        ".pdppppppdp.",
        ".ppppkkpppp.",
        "..ppp..ppp..",
    ], -6, 11, {"p": "belly", "k": "ink", "d": "dark"}, depth=2)
    tusks = blocks(("ivory", (2, 3), (-12, -10), (1, 6)), ("ivory", (2, 2), (-12, -11), (0, 0)), ("ivory", (-4, -3), (-12, -10), (3, 6)), ("bronze", (-5, -2), (-13, -9), (5, 5)), ("ivory", (-4, -4), (-12, -11), (2, 2)))  # noqa: F821
    # Canon couché dessus, l'avant un peu relevé
    gun = {}
    for j in range(-9, 8):
        lift = 21 + (1 if j < -2 else 0)
        wide = 3.6 if j <= -8 else 2.6 if j < 2 else 3.2
        role = "bronze" if j in (-6, 1, 6) else "verdi"
        grow = 0.6 if role == "bronze" else 0
        for i in range(-5, 5):
            for k in range(-5, 5):
                d = math.hypot(i + 0.5, k + 0.5)  # noqa: F821
                if d < wide + grow:
                    gun[(i, j, lift + k)] = "ink" if j == -9 and d < 2 else role
    for i, k in ((-4, 22), (3, 22), (-1, 25), (0, 25), (-1, 18), (0, 18)):
        gun[(i, -10, k)] = "bronze"
    knob = blocks(("bronze", (-1, 0), (8, 9), (20, 21)), ("ivory", (-1, 0), (4, 4), (24, 25)), ("glow", (-1, 0), (4, 5), (26, 27)), ("glow", (-1, -1), (5, 5), (28, 28)))  # noqa: F821
    bed = blocks(("strap", (-4, 3), (-3, 4), (17, 19)))  # noqa: F821
    paws = both(blocks(("dark", (5, 8), (-10, -6), (0, 1)), ("ivory", (5, 5), (-11, -11), (0, 0)), ("ivory", (7, 7), (-11, -11), (0, 0)), ("dark", (8, 10), (-5, -2), (0, 2))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "rose": "#C4788A", "dark": "#94506A", "belly": "#F0CDBC", "strap": "#5A3355", "ivory": "#FFF3D8", "ink": "#1B1626", "bronze": "#C98A4B", "verdi": "#4FB59A", "glow": "#9A3DFF",
    }
    return egg("CannoneerWalrus", colors, paint, {**bed, **gun, **knob, **paws, **face, **pads, **tusks})  # noqa: F821


EGGS = {"Pufferfish": pufferfish, "ThiefPelican": thief_pelican, "ShipKobold": ship_kobold, "DuelistNarwhal": duelist_narwhal, "CannoneerWalrus": cannoneer_walrus}
