# Œufs du Japon féodal (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def haunted_umbrella():
    # Parapluie hanté : le parapluie refermé en boule. Papier violet, capuchon foncé et bande crème qui fait le tour,
    # huit baleines de bambou finies par une perle rose ; devant, l'œil énorme en relief sous sa paupière de travers, la
    # bouche et la langue trop longue ; au sommet, la pointe du manche et son nœud rouge
    mouth = decal([  # noqa: F821
        ".kkkkkkkk.",
        ".kwkkkkkk.",
    ], -5, 6, {"k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(mouth, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 18:
            return "dark"
        # Baleines, sauf celle que cache le visage
        off = abs((angle + 22.5) % 45 - 22.5)
        if abs(angle) > 30 and k > 2 and off * radius(h) * 0.01745 < 0.75:  # noqa: F821
            return "wood"
        return "cream" if 4 <= k <= 7 else "dark" if k <= 3 else "paper"

    eye = stamp([  # noqa: F821
        "..wwwwww..",
        ".wwppppww.",
        ".wpsskkpw.",
        "wwpsskkpww",
        "wwpkkkkpww",
        ".wpkkkkpw.",
        ".wwppppww.",
        "..wwwwww..",
    ], -5, 15, {"w": "white", "p": "iris", "k": "ink", "s": "white"})
    lid = stamp([  # noqa: F821
        ".ddddd....",
        "dddddddddd",
        "......dddd",
    ], -5, 17, {"d": "dark"}, depth=2)
    tongue = stamp(["ttt", "tTt", "tTt", "tTt", "ttt"], 0, 5, {"t": "tongue", "T": "tongueDark"}, depth=2)  # noqa: F821
    drops = {}
    for n in range(1, 8):
        a = math.radians(n * 45)  # noqa: F821
        r = radius(0.1) + 0.6  # noqa: F821
        drops.update(ball((math.sin(a) * r, -math.cos(a) * r, 2.0), 1.15, "tongue"))  # noqa: F821
    tip = blocks(("red", (-2, 1), (-2, 1), (20, 20)), ("wood", (-1, 0), (-1, 0), (21, 23)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "paper": "#8A4BD2", "dark": "#572A96", "cream": "#FFEFD2", "wood": "#B9793F", "ink": "#0B0E1A", "white": "#FFFFFF",
        "iris": "#A66BEA", "tongue": "#FF7FA6", "tongueDark": "#DB5580", "red": "#E0452B",
    }
    return egg("HauntedUmbrella", colors, paint, {**drops, **eye, **lid, **tongue, **tip})  # noqa: F821


def tanuki_drum():
    # Tanuki tambour : lui tout entier en boule. En bas, le ventre crème cerclé de brun et ses clous ; au milieu, le
    # masque, les yeux et le museau en relief, les joues crème ; en haut, le chapeau de paille, son bord qui dépasse et
    # la feuille verte penchée ; la queue annelée est enroulée derrière
    def paint(angle, h, i, j, k):
        if k >= 15:
            return "strawDark" if k == 17 else "straw"
        if j < 0:
            d = math.hypot((i + 0.5) / 1.25, k - 2.5)  # noqa: F821
            if d < 3.5:
                return "cream"
            if d < 4.5:
                return "dark"
        if 8 <= k <= 11 and 46 < abs(angle) < 78:
            return "cream"
        return "coat"

    face = stamp(mirror([  # noqa: F821
        "..ddd.",
        ".dkkdd",
        ".dkkdd",
        ".dkkdd",
        "..dddd",
    ]), -6, 14, {"d": "dark", "k": "ink"})
    # Les yeux : le reflet du même côté sur les deux
    for cell in list(face):
        if cell[0] in (2, -4) and cell[2] == 13:
            face[cell] = "white"
    muzzle = stamp([  # noqa: F821
        "..kk..",
        "cckkcc",
        "cccccc",
        ".kttk.",
    ], -3, 10, {"c": "cream", "k": "ink", "t": "tongue"}, depth=2)
    brim = {}
    for i in range(-11, 11):
        for j in range(-11, 11):
            r = math.hypot(i + 0.5, j + 0.5)  # noqa: F821
            if r < 8.6:
                brim[(i, j, 15)] = "strawDark"
    ears = both({**ball((8.2, -0.5, 13.6), 1.9, "dark"), **blocks(("tongue", (7, 8), (-3, -3), (13, 14)))})  # noqa: F821
    tail = bump(lambda a, h: wrap(a, h, 215, 80, 0.2, 0.46, 0.16) is not None, lambda a, h: "dark" if int(wrap(a, h, 215, 80, 0.2, 0.46, 0.16) * 6) % 2 else "coat")  # noqa: F821
    knot = blocks(("red", (-2, 1), (-2, 1), (20, 20)))  # noqa: F821
    leaf = sprite([  # noqa: F821
        "....ll.",
        "..lllll",
        ".llllll",
        ".llllll",
        ".lllll.",
        "..ll...",
        ".l.....",
    ], -2, 27, (-1, 0), {"l": "leaf"})
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#C97B3A", "dark": "#5B3524", "cream": "#FFEBC6", "straw": "#EDCB74", "strawDark": "#C39A48", "ink": "#0B0E1A",
        "white": "#FFFFFF", "tongue": "#FF7FA6", "red": "#E0452B", "leaf": "#63D63F",
    }
    return egg("TanukiDrum", colors, paint, {**tail, **ears, **brim, **face, **muzzle, **knot, **leaf})  # noqa: F821


def wind_weasel():
    # Belette des vents : pelage bleu-vert à raie foncée, masque et ventre crème, l'écharpe vermillon qui fait le tour et
    # dont les deux pans volent derrière, une lame en croissant sur chaque flanc, la queue à bout crème enroulée au dos
    belly = decal(mirror(["ccc.", "cccc", "cccc", "cccc", "ccc."]), -4, 4, {"c": "cream"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(belly, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(i + 0.5) < 2 and (k >= 16 or j > 0):
            return "dark"
        if j > -6 and k in (12, 14) and 60 < abs(angle) < 115:
            return "light"
        return "fur"

    face = stamp(mirror([  # noqa: F821
        "...dd",
        ".ddd.",
        ".cwk.",
        ".ckkc",
        "cckkc",
        "ccccc",
        "cccc.",
    ]), -5, 15, {"d": "dark", "c": "cream", "k": "ink", "w": "ink"})
    for cell in list(face):
        if cell[0] in (2, -4) and cell[2] == 13:
            face[cell] = "white"
    muzzle = stamp([".kk.", "cccc", "ckkc", "w..w"], -2, 11, {"c": "cream", "k": "ink", "w": "white"}, depth=2)  # noqa: F821
    scarf = bump(lambda a, h: 5 <= h * LAYERS - 0.5 <= 6.2, "scarf")  # noqa: F821
    ends = {}
    for s in (1, -1):
        for n in range(6):
            x = s * (1.5 + 0.7 * n)
            for d in (0, 1):
                for q in (0, 1):
                    ends[(math.floor(x) + q, 8 + n // 2 + (1 if n > 1 else 0), 6 + (n + (s < 0)) // 2 + d)] = "scarf"  # noqa: F821
    ears = both({**ball((6.2, -0.5, 17.2), 2.2, "dark"), **blocks(("inner", (5, 7), (-4, -3), (17, 18)))})  # noqa: F821
    blade = profile([  # noqa: F821
        "...........e",
        "e.........se",
        "es.......sse",
        "ess.....ssse",
        ".essssssssse",
        ".esssssssse.",
        "..esssssse..",
        "....eeee....",
    ], -7, 11, (9, 9), {"e": "edge", "s": "steel"})
    blade.update(blocks(("dark", (8, 8), (-2, 0), (4, 5))))  # noqa: F821
    tail = bump(lambda a, h: wrap(a, h, 300, 110, 0.62, 0.86, 0.085) is not None, lambda a, h: "cream" if wrap(a, h, 300, 110, 0.62, 0.86, 0.085) > 0.62 else "light")  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#2F9C97", "light": "#57C2B4", "dark": "#1C6570", "cream": "#FFF1DA", "ink": "#0B0E1A", "white": "#FFFFFF",
        "scarf": "#E0452B", "inner": "#FFA3A0", "steel": "#C9DCEB", "edge": "#7FD4F5",
    }
    return egg("WindWeasel", colors, paint, {**tail, **scarf, **ends, **both(blade), **ears, **face, **muzzle})  # noqa: F821


def samurai_beetle():
    # Scarabée samouraï : l'armure en boule. Lames laquées lacées de turquoise sur les flancs et le dos, fendu au milieu comme
    # une carapace ; devant, la visière d'or et son emblème de braise, le masque de fer à moustache blanche ; la corne en croissant
    def paint(angle, h, i, j, k):
        if j > 0 and abs(i + 0.5) < 1:
            return "gold"
        if abs(angle) > 52:
            if k in (3, 6, 9, 12):
                return "cord"
            if k == 1:
                return "gold"
        elif k <= 3:
            return "cord" if k == 2 else "dark"
        return "light" if k in (4, 5, 10, 11, 16, 17) else "lacquer"

    face = stamp(mirror([  # noqa: F821
        "mkkmm",
        "mkkkk",
        "mkkww",
        "mkkww",
        "mmmmm",
        "mmmmm",
        "kkkm.",
        "wkwm.",
    ]), -5, 13, {"m": "mask", "k": "ink", "w": "white"})
    beard = {**stamp(mirror([".....w", "wwwww."]), -6, 8, {"w": "white"}, depth=2), **stamp(["mm"], -1, 9, {"m": "mask"}, depth=2)}  # noqa: F821
    brim = bump(lambda a, h: abs(a) < 64 and 14 <= h * LAYERS - 0.5 <= 15.2, "gold")  # noqa: F821
    emblem = stamp([".gg.", "geeg", "geeg", ".gg."], -2, 16, {"g": "gold", "e": "ember"}, depth=2)  # noqa: F821
    horn = sprite(mirror([  # noqa: F821
        "......w.",
        ".....ww.",
        ".....lww",
        "....lll.",
        "..lllll.",
        "llllll..",
        "gggg....",
        "lll.....",
        "lll.....",
    ]), -8, 26, (-4, -2), {"l": "lacquer", "w": "steel", "g": "gold"})
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "lacquer": "#252C4C", "light": "#3C4672", "dark": "#1A2040", "cord": "#2CC9BC", "gold": "#EDB53C", "mask": "#98A5C0", "ink": "#0B0E1A",
        "white": "#FFFFFF", "steel": "#D5DEEA", "ember": "#FF8A3C",
    }
    return egg("SamuraiBeetle", colors, paint, {**brim, **face, **beard, **horn, **emblem})  # noqa: F821


def quake_catfish():
    # Poisson-chat des séismes : une boule mauve à ventre lilas, la gueule d'un bord à l'autre, les yeux jaunes sous des
    # sourcils de roche, les moustaches jaunes plaquées sur les joues ; la corde sacrée et ses papiers en font le tour, la
    # nageoire et des plaques de roche fendues de lumière au dos
    def paint(angle, h, i, j, k):
        if k <= 3 and abs(angle) < 75:
            return "belly"
        if j > 1 and abs(i + 0.5) < 3 and 7 <= k <= 15:
            return "rock" if (k % 3) else "glow"
        if k >= 17 or (j > 0 and k >= 14):
            return "dark"
        return "skin"

    face = stamp(mirror([  # noqa: F821
        ".dddd..",
        ".ykyy..",
        ".ykyy..",
        "..kyy..",
        "ddddddd",
        "ggggggg",
        "wgwwgww",
        "wgwwgww",
        "gwggwgw",
        "gwggwgw",
        "ddddddd",
    ]), -7, 16, {"d": "skin", "k": "ink", "y": "glow", "g": "gum", "w": "tooth"})
    brow = stamp(mirror(["....rr", "..rrrr", ".rrr..", ".r...."]), -6, 18, {"r": "rock"}, depth=2)  # noqa: F821
    rope = bump(lambda a, h: 3.4 <= h * LAYERS - 0.5 <= 5.2 and abs(a) > 58, lambda a, h: "rope")  # noqa: F821
    paper = blocks(("tooth", (8, 8), (-1, 0), (2, 3)), ("tooth", (8, 8), (0, 1), (1, 1)), ("tooth", (8, 8), (1, 2), (0, 0)))  # noqa: F821
    barb = bump(lambda a, h: 52 < abs(a) < 118 and abs(h * LAYERS - 0.5 - (9.4 + 5.5 * math.sin((abs(a) - 52) / 66 * 2.2))) < 0.95, "glow")  # noqa: F821
    fin = profile([  # noqa: F821
        "....dd",
        "..dddd",
        ".ddddd",
        "dddddd",
        "dddddd",
        "ddddd.",
        "dddd..",
    ], 5, 19, (-1, 0), {"d": "dark"})
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#7F739E", "dark": "#4C3F78", "belly": "#DCD0E6", "glow": "#FFD23A", "ink": "#0B0E1A", "tooth": "#FFF8E6", "gum": "#A83A62",
        "rope": "#E0BC78", "rock": "#6C7386",
    }
    return egg("QuakeCatfish", colors, paint, {**rope, **both(paper), **barb, **fin, **face, **brow})  # noqa: F821


def tengu():
    # Tengu : une boule de plumes noires ; devant, le masque vermillon, son long nez, les sourcils et la barbe de neige, le petit
    # chapeau à cordon d'or ; ailes repliées sur les flancs, au bord de jade ; ceinture rouge et pantalon vert dessous
    def paint(angle, h, i, j, k):
        if k <= 2:
            return "pants"
        if k in (3, 4) and abs(angle) > 30:
            return "gold" if k == 4 else "mask"
        return "light" if (k + (abs(i) // 2)) % 4 == 0 else "feather"

    face = stamp(mirror([  # noqa: F821
        "rrrr..",
        "rrrrr.",
        "rkyyrr",
        "rkyyrr",
        "rrrrrr",
        "rrrllr",
        "rrrllr",
        "rrrrrr",
        "rrrrr.",
    ]), -6, 16, {"r": "mask", "l": "blush", "k": "ink", "y": "eye"})
    brow = stamp(mirror([".....ww", "...wwww", ".wwww..", ".ww...."]), -7, 18, {"w": "snow"}, depth=2)  # noqa: F821
    beard = stamp(mirror([".www..", "wwwwww", "ww..ww", "ww....", "ww....", "w.....", "w....."]), -6, 9, {"w": "snow"}, depth=2)  # noqa: F821
    nose = blocks(("mask", (-1, 0), (-12, -9), (11, 12)), ("mask", (-1, 0), (-14, -12), (12, 13)), ("blush", (-1, 0), (-16, -14), (13, 14)))  # noqa: F821
    hat = blocks(("feather", (-2, 1), (-5, -2), (18, 21)), ("gold", (-3, 2), (-6, -1), (18, 18)), ("light", (-1, 0), (-4, -3), (22, 22)))  # noqa: F821
    wing = profile([  # noqa: F821
        "..ffff...",
        ".fflfff..",
        ".flfflff.",
        ".flfflfff",
        ".flfflffl",
        ".glfflffl",
        "..gfflffl",
        "...gflffl",
        "....gfffg",
        ".....gfg.",
        "......g..",
    ], -3, 16, (8, 9), {"f": "feather", "l": "light", "g": "jade"})
    crest = profile(["...ff", ".ffff", "ffff.", "fff.."], 1, 21, (-1, 0), {"f": "feather"})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "feather": "#34354E", "light": "#4A4C6C", "mask": "#D9342B", "blush": "#F0574A", "snow": "#F6F1EA", "gold": "#F2B632", "ink": "#0B0E1A",
        "eye": "#FFD23A", "pants": "#24644F", "jade": "#4CF0B4",
    }
    return egg("Tengu", colors, paint, {**both(wing), **crest, **face, **brow, **beard, **nose, **hat})  # noqa: F821


def demon_spider():
    # Araignée-démon : boule de charbon serrée dans ses pattes (bandes claires à anneaux d'os sur les flancs) ; devant, le masque
    # d'os aux yeux vert acide et ses cornes ; derrière, le second visage qui luit ; corde vermillon en bas
    back = {}
    for n, row in enumerate(("gg....gg", ".gg..gg.", "........", "g..gg..g", "gg.gg.gg", ".gggggg.")):
        for x, c in enumerate(row):
            if c == "g":
                back[(x - 4, 14 - n)] = "glow"

    def paint(angle, h, i, j, k):
        if j > 0 and (i, k) in back and abs(angle) > 110:
            return back[(i, k)]
        if k in (1, 2):
            return "cord"
        return "light" if (k + abs(i) // 3) % 6 == 0 else "shell"

    def legs(angle, h):
        # Quatre pattes repliées de chaque côté, qui montent vers l'arrière
        a = abs(angle)
        return 42 < a < 150 and 0.2 < h < 0.9 and (h * 20 - a / 14) % 4 < 1.7

    limbs = bump(legs, lambda angle, h: "mask" if 84 < abs(angle) < 98 else ("plate" if abs(angle) < 54 else "light"))  # noqa: F821
    face = stamp(mirror([  # noqa: F821
        "mmmm..",
        "mgmgm.",
        "mmmmmm",
        "mkkkkm",
        "mkgggk",
        "mmkggm",
        "mmmmmc",
        "mmmmmc",
        "ttktkc",
        "kkkkt.",
        "mtkkt.",
        "mmmm..",
        "mmm...",
    ]), -6, 17, {"m": "mask", "g": "glow", "k": "ink", "t": "bone", "c": "cord"}, depth=2)
    brow = stamp(mirror(["....bb", "..bb..", ".b...."]), -6, 16, {"b": "bone"}, depth=3)  # noqa: F821
    horn = blocks(  # noqa: F821
        ("cord", (3, 5), (-6, -4), (17, 18)), ("bone", (4, 6), (-6, -4), (19, 20)), ("bone", (6, 7), (-6, -5), (21, 23)), ("plate", (5, 6), (-6, -5), (24, 25)), ("plate", (5, 5), (-6, -6), (26, 26)),
    )
    colors = {
        "shell": "#38354F", "light": "#504C6A", "plate": "#6A6584", "mask": "#F4EEE4", "bone": "#CFC3B8", "cord": "#D8402F", "ink": "#0B0E1A", "glow": "#C8FF1E",
    }
    return egg("DemonSpider", colors, paint, {**limbs, **face, **brow, **both(horn)})  # noqa: F821


def nine_tailed_vixen():
    # Renarde à neuf queues : roulée en boule, poitrail crème ; devant, le museau fin, les yeux turquoise et la flamme au front ;
    # grandes oreilles, fleur de cerisier ; derrière, les neuf queues en éventail à bout crème dépassent de l'œuf
    def paint(angle, h, i, j, k):
        if k <= 1:
            return "sock"
        if abs(angle) < 34 and 2 <= k <= 7 + (i % 2):
            return "cream" if (i + k) % 5 else "shade"
        return "light" if (k + abs(i) // 2) % 5 == 0 else "plum"

    face = stamp(mirror([  # noqa: F821
        "g.....",
        "gg....",
        "g....c",
        "...cc.",
        ".ccsss",
        "..sggs",
        "..ssss",
        "cc....",
        "ccc..c",
        "cccccc",
        ".cccc.",
    ]), -6, 17, {"c": "cream", "s": "sock", "g": "glow"})
    nose = blocks(("cream", (-2, 1), (-11, -8), (8, 9)), ("ink", (-1, 0), (-12, -12), (9, 9)), ("shade", (-1, 0), (-10, -8), (7, 7)))  # noqa: F821
    ear = {}
    for n, (a, b) in enumerate(((2, 6), (2, 6), (3, 6), (3, 6), (4, 6), (4, 6), (5, 6), (5, 6))):
        for i in range(a, b + 1):
            for j in (-3, -2):
                ear[(i, j, 17 + n)] = "sock" if n > 5 else ("petal" if j == -3 and a < i < b else "plum")
    flower = blocks(("petal", (4, 8), (-6, -5), (17, 17)), ("petal", (5, 7), (-6, -5), (16, 18)), ("petal", (6, 6), (-6, -5), (15, 19)), ("gold", (6, 6), (-7, -7), (17, 17)))  # noqa: F821
    fan = {}
    for n in range(9):
        t = math.radians((n - 4) * 21)
        for q in range(0, 36):
            d = 3 + q * 0.4
            wide = 0.8 if q < 12 else (1.6 if q < 31 else 0.8)
            role = ("cream" if n % 2 else "shade") if q > 25 else ("light" if n % 2 else "plum")
            x, z = math.sin(t) * d, 9 + math.cos(t) * d
            for i in range(round(x - 3), round(x + 4)):
                for k in range(max(0, round(z - 3)), round(z + 4)):
                    if math.hypot(i + 0.5 - x, k + 0.5 - z) <= wide:
                        for j in (6, 7) if n % 2 else (7, 8):
                            fan[(i, j, k)] = role
    colors = {
        "plum": "#7A2F62", "light": "#96417A", "cream": "#FFF0E6", "shade": "#E8B9C6", "sock": "#47234F", "ink": "#0B0E1A", "petal": "#FF9DC6",
        "gold": "#E9B04A", "glow": "#2FF0DC",
    }
    return egg("NineTailedVixen", colors, paint, {**fan, **both(ear), **flower, **face, **nose})  # noqa: F821


EGGS = {"HauntedUmbrella": haunted_umbrella, "TanukiDrum": tanuki_drum, "WindWeasel": wind_weasel, "SamuraiBeetle": samurai_beetle, "QuakeCatfish": quake_catfish, "Tengu": tengu, "DemonSpider": demon_spider, "NineTailedVixen": nine_tailed_vixen}
