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


def wreck_angler():
    # Baudroie des épaves : une boule pourpre fendue d'une gueule énorme, dents d'os croisées ; l'œil droit dans son hublot, l'autre
    # sous son arcade ; la lanterne cyan au bout du filament, le mât et sa voile rayée derrière, les bordés cloués au flanc
    def paint(angle, h, i, j, k):
        if abs(angle) < 40 and k <= 3:
            return "light"
        if spot(angle, h, [(75, 0.3), (120, 0.62), (150, 0.35), (100, 0.82)], 1.3):  # noqa: F821
            return "light"
        return "dark" if k >= 17 or k <= 1 else "plum"

    eyes = stamp([  # noqa: F821
        "..sss......dd.",
        ".swwks...dddd.",
        ".swwks..kwwd..",
        "..sss...kww...",
    ], -7, 16, {"s": "steel", "w": "sail", "k": "ink", "d": "dark"}, depth=2)
    lips = stamp(["g" * 14, *[""] * 6, "g" * 14], -7, 12, {"g": "gum"}, depth=2)  # noqa: F821
    mouth = [
        "tUUmmUUmmUUmmt",
        "tUUmLUUmmUULmt",
        "tUmLLUULmUmLLt",
        "tmmLLUmLLmmLLt",
        "tmmLLmmLLmmLLt",
        "tmmLLmmLLmmLLt",
    ]
    dark = stamp(mouth, -7, 11, {"m": "ink"})  # noqa: F821
    teeth = stamp(mouth, -7, 11, dict.fromkeys("tUL", "bone"), depth=2)  # noqa: F821
    tusks = stamp(["t............t"] * 2, -7, 13, {"t": "bone"}, depth=3)  # noqa: F821
    rod = blocks(("light", (-1, 0), (-1, 0), (19, 26)), ("light", (-1, 0), (-7, -1), (27, 27)), ("light", (-1, 0), (-8, -8), (26, 26)))  # noqa: F821
    lamp = blocks(("steel", (-1, 0), (-9, -8), (25, 25)), ("steel", (-3, 2), (-11, -6), (24, 24)), ("glow", (-2, 1), (-10, -7), (20, 23)), ("steel", (-3, 2), (-11, -6), (19, 19)))  # noqa: F821
    for i in (-3, 2):
        for j in (-11, -6):
            lamp.update(blocks(("steel", (i, i), (j, j), (20, 23))))  # noqa: F821
    mast = blocks(("drift", (-5, -4), (3, 4), (15, 19)), ("drift", (-5, -4), (4, 5), (20, 25)), ("bone", (-5, -5), (5, 5), (26, 27)), ("drift", (-9, 0), (3, 3), (23, 23)))  # noqa: F821
    sails = {}
    for n, long in enumerate((4, 6, 5, 7, 4)):
        for i in (-9 + 2 * n, -8 + 2 * n):
            for k in range(23 - long, 23):
                sails[(i, 3 if i < -5 or i > -4 else 6, k)] = "steel" if n % 2 else "sail"
    planks = blocks(("drift", (6, 8), (-3, 3), (12, 13)), ("drift", (7, 9), (-3, 4), (8, 9)), ("ink", (9, 9), (-2, -2), (12, 12)), ("ink", (9, 9), (2, 2), (13, 13)), ("ink", (10, 10), (2, 2), (8, 8)))  # noqa: F821
    tail = profile(["....d.l", "..ddldl", ".dldld.", "ddddlll", ".dldld.", "..ddldl", "....d.l"], 7, 10, (-1, 0), {"d": "dark", "l": "light"})  # noqa: F821
    fins = both(blocks(("light", (6, 9), (-10, -6), (0, 1)), ("bone", (6, 6), (-11, -11), (0, 0)), ("bone", (8, 8), (-11, -11), (0, 0)), ("light", (8, 10), (-6, -2), (0, 1)), ("bone", (11, 11), (-4, -4), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "plum": "#8F2F86", "light": "#C05CB0", "dark": "#561B5A", "gum": "#E0527F", "ink": "#1E0A22", "bone": "#FFF1CF", "steel": "#7F98AE", "drift": "#CFC3AC", "sail": "#EFE6C4", "glow": "#00E8DC",
    }
    return egg("WreckAngler", colors, paint, {**mast, **sails, **planks, **tail, **fins, **dark, **lips, **teeth, **tusks, **eyes, **rod, **lamp})  # noqa: F821


def charybdis():
    # Charybde : une boule d'eau striée d'écume en spirale ; devant, la gueule ronde, ses crocs et le fond corail ; deux yeux en fente
    # sous la vague qui déferle sur le dessus ; des crêtes d'écume sur les flancs, la corne enroulée derrière, le remous au pied
    def paint(angle, h, i, j, k):
        v = (k + angle * 10 / 360) % 5
        return "foam" if v < 1 else "light" if v < 2.2 else "sea" if v < 3.8 else "deep"

    ck = 9.0  # hauteur du centre de la gueule
    maw = {}
    for i in range(-8, 8):
        for k in range(1, 17):
            d, j = math.hypot(i + 0.5, k + 0.5 - ck), front(i, k)  # noqa: F821
            if d > 7.2 or j is None:
                continue
            role, deep = ("glow", 1) if d < 2.4 else ("ink", 1) if d < 4.6 else ("gum", 2) if d < 5.8 else ("light", 3)
            for n in range(1, deep + 1):
                maw[(i, j - n, k)] = role
    for n in range(8):
        a = math.radians(45 * n + 22)  # noqa: F821
        for step in range(8):
            r = 5.4 - step * (0.38 if n % 2 == 0 else 0.28)
            spread = 1 if step < 3 else 0
            for side in range(-spread, spread + 1):
                i = math.floor(math.cos(a) * r - math.sin(a) * side * 0.7)  # noqa: F821
                k = math.floor(ck + math.sin(a) * r + math.cos(a) * side * 0.7)  # noqa: F821
                j = front(i, k)  # noqa: F821
                if j is not None:
                    maw[(i, j - 2, k)] = "ivory"
                    maw[(i, j - 3, k)] = "ivory"
    eyes = stamp(mirror([  # noqa: F821
        "l...ll",
        "lllkkk",
        "lkkrrk",
        "lkrrkl",
        "llkk..",
    ]), -6, 19, {"l": "light", "k": "ink", "r": "glow"}, depth=3)
    hood = blocks(("deep", (-4, 3), (-5, 3), (19, 20)), ("sea", (-3, 2), (-3, 2), (21, 21)))  # noqa: F821
    for n, (i, up) in enumerate(((-5, 0), (-3, 1), (-1, 2), (1, 1), (3, 0))):
        hood.update(blocks(("light", (i, i + 1), (-4, 0), (21 + up, 22 + up)), ("foam", (i, i + 1), (-8, -5), (21 + up, 22 + up)), ("foam", (i, i + 1), (-9, -9), (20 + up, 21 + up))))  # noqa: F821
    crests = {}
    for n, (k, reach) in enumerate(((4, 3), (8, 4), (12, 4), (16, 3))):
        r = math.floor(radius((k + 0.5) / LAYERS))  # noqa: F821
        for step in range(reach):
            for k1 in range(k + step // 2, k + 3 - (step > 1)):
                for j in (-1, 0) if step < 2 else (-1,):
                    crests[(r - 1 + step, j, k1 + step // 2)] = "light" if step == 0 else "foam"
                    crests[(-r - step, j, k1 + step // 2)] = "light" if step == 0 else "foam"
    horn = blocks(("deep", (-3, 2), (7, 9), (10, 15)), ("foam", (-3, 2), (10, 10), (10, 15)), ("sea", (-2, 1), (11, 12), (12, 16)), ("foam", (-1, 0), (12, 13), (17, 19)), ("foam", (-1, 0), (11, 11), (20, 20)))  # noqa: F821
    eddy = {}
    for n in range(5):
        for step in range(15):
            t = math.radians(72 * n + step * 4.2)  # noqa: F821
            r = 6.0 + step * 0.27
            for w in (0, 0.8, 1.6) if step < 10 else (0, 0.8):
                cell = (math.floor(math.sin(t) * (r + w)), math.floor(-math.cos(t) * (r + w)), 0)  # noqa: F821
                eddy[cell] = "foam" if w > 1 or step >= 10 else "sea"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "sea": "#1FA9BE", "light": "#63DCD8", "deep": "#12708F", "foam": "#DDF4EE", "gum": "#C23B5E", "ivory": "#FFEFC8", "ink": "#1A0E2A", "glow": "#FF3B2A",
    }
    return egg("Charybdis", colors, paint, {**eddy, **crests, **horn, **hood, **maw, **eyes})  # noqa: F821


def cursed_galleon():
    # Galion maudit : une boule de bordés ivoire cerclée de prune ; devant, les yeux en fente vert absinthe sous la couronne de
    # laiton, la gueule de planches brisées et sa langue en tapis pourpre ; le mât et sa voile en lambeaux dessus, le château aux
    # fenêtres allumées derrière, trois rames de chaque côté
    def paint(angle, h, i, j, k):
        if k <= 2:
            return "plum"
        if k in (7, 15):
            return "light"
        if 75 < abs(angle) < 105 and 10 <= k <= 13:
            return "plum" if k in (10, 13) or abs(abs(angle) - 90) > 11 else "ink"
        return "shade" if (k + (2 if abs(angle) % 60 < 30 else 0)) % 4 == 0 else "ivory"

    eyes = stamp(mirror([  # noqa: F821
        "pppp..",
        "ggpppp",
        ".gggpp",
        ".gkgpp",
        "..gg.p",
    ]), -6, 18, {"p": "plum", "g": "glow", "k": "ink"}, depth=2)
    lip = stamp(["l" * 14], -7, 13, {"l": "light"}, depth=2)  # noqa: F821
    rows = [
        "tTTmTTmmTTmTTt",
        "tTTmTTmmTTmTTt",
        "tmTmmTmmTmmTmt",
        "tmmmmmccmmmmmt",
        "mmUmUmccmUmUmm",
        "mUUUUmccmUUUUm",
    ]
    maw = stamp(rows, -7, 12, {"m": "ink"})  # noqa: F821
    fangs = stamp(rows, -7, 12, dict.fromkeys("tTU", "bone"), depth=2)  # noqa: F821
    chin = stamp(["llllllccllllll"], -7, 6, {"l": "light", "c": "red"}, depth=2)  # noqa: F821
    tongue = blocks(("red", (-1, 0), (-12, -11), (3, 8)), ("brass", (-1, 0), (-12, -12), (2, 2)))  # noqa: F821
    crown = blocks(("brass", (-5, 4), (-7, -5), (19, 20)), ("brass", (-5, -4), (-7, -6), (21, 22)), ("brass", (-1, 0), (-7, -6), (21, 23)), ("brass", (3, 4), (-7, -6), (21, 22)), ("red", (-3, -3), (-8, -8), (19, 19)), ("red", (2, 2), (-8, -8), (19, 19)))  # noqa: F821
    sprit = blocks(("bone", (-1, 0), (-10, -8), (19, 20)), ("bone", (-1, 0), (-12, -11), (21, 22)), ("bone", (-1, -1), (-13, -13), (23, 23)))  # noqa: F821
    mast = blocks(("shade", (-1, 0), (0, 1), (20, 32)), ("light", (-9, 8), (0, 0), (31, 31)), ("plum", (-2, 1), (-1, 2), (33, 33)), ("brass", (-2, -2), (-1, -1), (34, 35)), ("brass", (1, 1), (-1, -1), (34, 35)), ("brass", (-2, -2), (2, 2), (34, 35)), ("brass", (1, 1), (2, 2), (34, 35)))  # noqa: F821
    sail = {}
    for n, long in enumerate((6, 8, 5, 8, 7, 4, 7, 5)):
        for i in (-8 + 2 * n, -7 + 2 * n):
            for k in range(31 - long + (i % 2), 31):
                sail[(i, -1 if abs(i + 0.5) > 4 else -2, k)] = "dark" if k >= 29 or n == 5 else "red"
    for i, k in [(i, 25) for i in range(-3, 3)] + [(i, k) for i in (-3, 2) for k in (26, 27)] + [(i, k) for i in (-1, 0) for k in (26, 27, 28)]:
        sail[(i, -3, k)] = "bone"
    oars = {}
    for j in (-5, 0, 5):
        for n in range(7):
            x = 8 + n
            for d in (0, 1):
                oars[(x, j, 8 - n + d)] = "bone" if n < 4 else "plum"
        for y in (-1, 0, 1):
            for x, k in ((13, 2), (13, 1), (14, 1), (14, 0)):
                oars[(x, j + y, k)] = "plum"
        for y in (-1, 1):
            oars[(15, j + y, 0)] = "bone"
    oars = both(oars)  # noqa: F821
    castle = blocks(("ivory", (-5, 4), (3, 8), (17, 21)), ("plum", (-6, 5), (2, 9), (22, 22)), ("bone", (-6, -6), (8, 9), (23, 25)), ("bone", (5, 5), (8, 9), (23, 25)), ("bone", (-6, -6), (3, 3), (23, 24)), ("bone", (5, 5), (3, 3), (23, 24)), ("glow", (-4, -3), (9, 9), (18, 20)), ("glow", (2, 3), (9, 9), (18, 20)), ("glow", (-1, 0), (9, 9), (18, 20)))  # noqa: F821
    colors = {
        # 11 couleurs au plus avec le dedans
        "ivory": "#F0E2C6", "shade": "#CDB898", "bone": "#FFF3D6", "plum": "#6A2C58", "light": "#8E4474", "red": "#B81F45", "dark": "#6E0F31", "brass": "#D8B36A", "ink": "#1C0A20", "glow": "#B8E600",
    }
    return egg("CursedGalleon", colors, paint, {**castle, **mast, **sail, **oars, **lip, **maw, **chin, **fangs, **tongue, **eyes, **crown, **sprit})  # noqa: F821


EGGS = {"Pufferfish": pufferfish, "ThiefPelican": thief_pelican, "ShipKobold": ship_kobold, "DuelistNarwhal": duelist_narwhal, "CannoneerWalrus": cannoneer_walrus, "WreckAngler": wreck_angler, "Charybdis": charybdis, "CursedGalleon": cursed_galleon}
