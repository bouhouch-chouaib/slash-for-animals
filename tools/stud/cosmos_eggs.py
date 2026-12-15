# Œufs du Cosmos (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def little_alien():
    # Petit extraterrestre : l'œuf est sa grosse tête vert citron, museau clair et grand sourire à deux quenottes, joues
    # roses, taches bleu-vert ; ses trois yeux sur tiges dépassent du haut, ses antennes à boule rose des côtés
    smile = decal([  # noqa: F821
        "kkwwkkwwkk",
        "kkwwkkwwkk",
        ".kkkkkkkk.",
        ".kkttttkk.",
        "..ktttkk..",
    ], -5, 9, {"k": "maw", "w": "white", "t": "tongue"})
    spots = [(112, 0.6), (150, 0.36), (168, 0.72), (84, 0.3)]

    def paint(angle, h, i, j, k):
        got = seen(smile, i, j, k)  # noqa: F821
        if got:
            return got
        a = abs(angle)
        if math.hypot((a - 46) / 9, (h - 0.5) / 0.065) < 1:  # joues
            return "tongue"
        if math.hypot(a / 50, (h - 0.36) / 0.2) < 1:  # museau
            return "belly"
        if spot(angle, h, spots, 1.9):  # noqa: F821
            return "spot"
        return "shade" if k < 2 else "skin"

    def eye(x, z, r, lid):
        # Boule blanche coiffée de vert, pupille ronde devant avec son reflet
        out = ball((x, -1, z), r, "white")  # noqa: F821
        out = {c: "skin" if c[2] + 0.5 > z + r * lid else v for c, v in out.items()}
        y = min(c[1] for c in out)
        for i in (-1, 0):
            for k in (-1, 0):
                out[(int(x) + i, y - 1, int(z) + k)] = "ink"
        for i, k in ((-2, -1), (-2, 0), (1, -1), (1, 0), (-1, -2), (0, -2), (-1, 1), (0, 1)):
            cell = (int(x) + i, y, int(z) + k)
            if cell in out:
                out[cell] = "ink"
        out[(int(x) - 1, y - 1, int(z))] = "white"
        return out

    stalks = blocks(("shade", (-1, 0), (-2, -1), (19, 22)), ("shade", (-6, -5), (-2, -1), (16, 19)), ("shade", (4, 5), (-2, -1), (16, 19)))  # noqa: F821
    rods = both(blocks(("shade", (8, 9), (0, 1), (13, 13)), ("shade", (10, 10), (0, 1), (13, 14)), ("shade", (11, 11), (0, 1), (14, 16))))  # noqa: F821
    bulbs = both(ball((12, 1, 18), 1.8, "glow"))  # noqa: F821
    feet = both(blocks(("shade", (1, 4), (-7, -2), (0, 0)), ("belly", (1, 1), (-8, -8), (0, 0)), ("belly", (3, 3), (-8, -8), (0, 0))))  # noqa: F821
    colors = {
        "skin": "#9FE02B", "shade": "#74B81F", "belly": "#E6F79A", "spot": "#2BA39B", "white": "#FFFFFF", "ink": "#171425",
        "glow": "#FF4FC3", "maw": "#5A1440", "tongue": "#FF7FA8",
    }
    return egg("LittleAlien", colors, paint, {**stalks, **rods, **bulbs, **feet, **eye(5, 21, 2.7, 0.05), **eye(-5, 21, 2.7, 0.2), **eye(0, 25, 3.2, 0.2)})  # noqa: F821


def astro_pup():
    # Chien astronaute : l'œuf est son casque blanc à bande orange ; par l'ouverture cerclée, sa bouille crème à l'œil
    # chocolat, truffe et langue. Combinaison orange et tableau de bord en bas, visière de verre relevée, oreilles
    # tombantes sur les côtés, deux réacteurs à flamme cyan dans le dos
    face = decal([  # noqa: F821
        "....ffffff....",
        "..ffffffbbbb..",
        ".fffffffbbbbb.",
        ".ffkwffbbkwbb.",
        ".ffkkffbbkkbb.",
        ".ffkkffbbkkbb.",
        ".fffffffbbbff.",
        ".fpffffffffpf.",
        "..ffffffffff..",
        "....ffffff....",
    ], -7, 15, {"f": "fur", "b": "brown", "k": "ink", "w": "white", "p": "pink"})
    board = decal(["mmmmmm", "mrmgmm", "mmmmmm"], -3, 3, {"m": "white", "r": "pink", "g": "glow"})  # noqa: F821

    def paint(angle, h, i, j, k):
        got = seen(board, i, j, k) or seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        a = abs(angle)
        if k < 5:
            return "metal" if k == 4 else "suit"
        if a < 70 and math.hypot((i + 0.5) / 8.4, (k + 0.5 - 10.5) / 6.6) < 1:  # cerclage de l'ouverture
            return "metal"
        return "suit" if i in (-1, 0) else "white"

    y = front(0, 9)  # noqa: F821
    muzzle = blocks(("fur", (-2, 1), (y - 1, y), (7, 9)), ("ink", (-1, 0), (y - 2, y - 1), (9, 9)), ("pink", (-1, 0), (y - 2, y - 2), (6, 7)))  # noqa: F821
    y = front(0, 16)  # noqa: F821
    visor = blocks(  # noqa: F821
        ("glass", (-5, 4), (y - 2, y - 2), (16, 18)), ("metal", (-5, 4), (y - 2, y - 2), (19, 19)), ("metal", (-5, 4), (y - 2, y - 1), (15, 15)),
        ("white", (-3, -3), (y - 3, y - 3), (16, 16)), ("white", (-2, -2), (y - 3, y - 3), (17, 17)), ("white", (-1, -1), (y - 3, y - 3), (18, 18)),
    )
    sides = both(blocks(("glass", (5, 6), (y - 1, y), (16, 18)), ("metal", (5, 6), (y - 1, y), (19, 19)), ("metal", (5, 6), (y - 1, y), (15, 15)), ("metal", (7, 7), (y + 1, y + 3), (14, 15))))  # noqa: F821
    ears = both(blocks(("brown", (5, 7), (0, 1), (17, 18)), ("brown", (8, 9), (0, 2), (14, 17)), ("brown", (9, 10), (0, 2), (10, 14)), ("brown", (9, 9), (0, 2), (9, 9))))  # noqa: F821
    jets = both(blocks(("metal", (2, 5), (7, 9), (7, 11)), ("suit", (2, 5), (7, 9), (12, 12)), ("suit", (3, 4), (8, 8), (13, 13)), ("glow", (3, 4), (8, 9), (5, 6)), ("glow", (3, 4), (8, 8), (4, 4))))  # noqa: F821
    feet = both(blocks(("white", (2, 4), (-8, -3), (0, 1))))  # noqa: F821
    colors = {
        "fur": "#FFEFD6", "brown": "#8A5230", "suit": "#FF7A1F", "white": "#F2F4FA", "metal": "#6C7696", "ink": "#171425",
        "glass": "#4FB4EE", "glow": "#3FE4FF", "pink": "#FF8FA8",
    }
    return egg("AstroPup", colors, paint, {**feet, **jets, **ears, **sides, **visor, **muzzle})  # noqa: F821


def nebula_jelly():
    # Méduse nébuleuse : l'œuf est sa cloche, du rose au bleu nuit, à taches claires, avec sa bouille ravie et une boule
    # dorée lumineuse au sommet ; jupon à festons rose clair autour du ventre, et dessous ses filaments en relief, dont
    # deux finissent devant par une boule dorée
    face = decal([  # noqa: F821
        "kkk....kkk",
        "wkk....wkk",
        "kkk....kkk",
        "kkw....kkw",
        "pp.mmmm.pp",
        "....tt....",
    ], -5, 16, {"k": "ink", "w": "white", "p": "frill", "m": "maw", "t": "maw"})
    spots = [(64, 0.84), (92, 0.75), (120, 0.84), (166, 0.78), (80, 0.56), (150, 0.58)]  # des deux côtés

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        if k < 7:
            return "under"
        if spot(angle, h, spots, 1.5):  # noqa: F821
            return "cloud" if k >= 14 else "frill"
        return "rose" if k < 14 else "violet" if k < 18 else "night"

    skirt = {}
    for c in solid(-1.0):  # noqa: F821
        a = math.degrees(math.atan2(c[0] + 0.5, -(c[1] + 0.5)))
        if c[2] == 8 or (c[2] == 7 and math.cos(math.radians(a * 12)) > -0.5):
            skirt[c] = "orchid" if c[2] == 8 else "frill"
    ropes = bump(lambda a, h: h < 0.36 and abs((a % 45) - 22.5) < 5.5, "rose")  # noqa: F821
    bulbs = {c: "glow" for a in (-22.5, 22.5) for c in ball((math.sin(math.radians(a)) * 8.4, -math.cos(math.radians(a)) * 8.4, 2), 1.7, "glow")}  # noqa: F821
    top = ball((0, 0, 21.4), 2.2, "glow")  # noqa: F821
    colors = {
        "rose": "#FF6FB5", "orchid": "#C94FD6", "violet": "#7B3FD0", "night": "#43249A", "frill": "#FFB3DC", "under": "#5A2C9E",
        "cloud": "#E58BEA", "white": "#FFFFFF", "ink": "#171425", "maw": "#5A1048", "glow": "#FFD84A",
    }
    return egg("NebulaJelly", colors, paint, {**skirt, **ropes, **bulbs, **top})  # noqa: F821


def planet_cat():
    # Chat-planète : le chat roulé en boule, rayé caramel et crème, ses oreilles au sommet, son anneau penché autour du
    # ventre avec un bloc de glace, et sa petite lune posée dessus
    face = decal([  # noqa: F821
        "...r..r...",
        "...r..r...",
        "..........",
        "kkk....kkk",
        "wkk....wkk",
        "kkk.pp.kkk",
        "kkkCCCCkkk",
        "bb.CkkC.bb",
        "...CCCC...",
    ], -5, 17, {"k": "ink", "w": "white", "r": "rust", "p": "nose", "C": "cream", "b": "nose"})

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        if k < 3:
            return "cream"
        if k >= 18:
            return "rust"
        if abs(angle) > 52:
            return {15: "cream", 13: "rust", 12: "rust", 10: "cream"}.get(k, "caramel")
        return "caramel"

    ring = {}
    for i in range(-12, 12):
        for j in range(-12, 12):
            x, y = i + 0.5, j + 0.5
            far, k = math.hypot(x, y), int(6.2 - x * 0.2 + y * 0.1)
            if far < 10.9 and far > radius((k + 0.5) / LAYERS) - 1:  # noqa: F821
                ring[(i, j, k)] = "ringLight" if far < 9.4 else "ring"
    ice = blocks(("ice", (3, 4), (-10, -9), (5, 6)), ("ice", (-9, -8), (4, 5), (9, 10)))  # noqa: F821
    ears = both(sprite(["..c...", ".cce..", "cceec.", "cceecc", "cccccc"], 2, 22, (-2, -1), {"c": "caramel", "e": "caramel"}))  # noqa: F821
    ears.update(both(sprite(["ee", "ee"], 4, 20, (-3, -3), {"e": "nose"})))  # noqa: F821
    moon = ball((9.2, -4.0, 8.2), 2.4, "moon")  # noqa: F821
    for c in ((9, -7, 8), (10, -6, 9), (11, -4, 8), (8, -5, 10)):
        if c in moon:
            moon[c] = "crater"
    colors = {
        "caramel": "#F0A04B", "rust": "#C96A2B", "cream": "#FFEBC8", "nose": "#FF7F95",
        "ring": "#8E6BE8", "ringLight": "#CDB8FF", "ice": "#7FE3F2", "moon": "#F4EFD9", "crater": "#CFC6A6", "ink": "#171425", "white": "#FFFFFF",
    }
    return egg("PlanetCat", colors, paint, {**ring, **ice, **ears, **moon})  # noqa: F821


def galaxy_peacock():
    # Paon galactique : le paon roulé en boule, bleu canard, son collier d'or, l'ocelle du plastron, son bec en relief,
    # son aigrette, et sa roue ouverte derrière lui, un ocelle doré par plume
    face = decal([  # noqa: F821
        "dd......dd",
        "dddd..dddd",
        "wkkd..dwkk",
        "kkk....kkk",
        "kkk....kkk",
        "cc......cc",
    ], -5, 17, {"k": "ink", "w": "white", "d": "deep", "c": "cream"})
    chest = decal(["ggggg", "gnnng", "gnpng", "gnnng", "ggggg"], -3, 7, {"g": "gold", "n": "night", "p": "pink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k) or seen(chest, i, j, k)  # noqa: F821
        if got:
            return got
        if k in (9, 10):
            return "gold"
        if k < 9:
            return "deep" if abs(angle) < 62 or k < 3 else "teal"
        return "deep" if k >= 18 else "teal"

    beak = {}
    for j in range(-10, -5):
        for i in range(-1, 1):
            beak[(i, j, 12)] = "gold"
            if j > -10:
                beak[(i, j, 13)] = "gold"
    wheel = {}
    for i in range(-14, 14):
        for k in range(6, 24):
            x, z = i + 0.5, k + 0.5 - 9
            if 7 < math.hypot(x, z) < 11.8 and abs(math.degrees(math.atan2(x, z))) < 96:
                wheel[(i, 3, k)] = wheel[(i, 4, k)] = "night"
    for a in (0, 34, -34, 67, -67, 100, -100):
        # Un ocelle carré au bout de chaque plume
        i0, k0 = math.floor(math.sin(math.radians(a)) * 11.6), math.floor(9 + math.cos(math.radians(a)) * 11.6)
        for u in range(-2, 3):
            for v in range(-2, 3):
                q = max(abs(u), abs(v))
                wheel[(i0 + u, 4, k0 + v)] = "gold"
                wheel[(i0 + u, 3, k0 + v)] = wheel[(i0 + u, 2, k0 + v)] = ("pink", "night", "gold")[q]
    crest = {}
    for i, k, role in ((-4, 22, "gold"), (-2, 23, "pink"), (0, 24, "gold"), (2, 23, "pink"), (4, 22, "gold")):
        for z in range(19, k):
            crest[(round(i * (z - 17) / (k - 17)), -2, z)] = "deep"
        for a in (0, 1):
            for b in (0, 1):
                crest[(i + a - (1 if i < 0 else 0), -2, k + b)] = role
                crest[(i + a - (1 if i < 0 else 0), -3, k + b)] = role
    colors = {
        "teal": "#16A6A8", "deep": "#0D6F8C", "night": "#2E2C86", "gold": "#FFC23D", "cream": "#FFF0D0", "pink": "#FF86D0",
        "ink": "#171425", "white": "#FFFFFF",
    }
    return egg("GalaxyPeacock", colors, paint, {**wheel, **crest, **beak})  # noqa: F821


def comet_mantis():
    # Mante des comètes : elle guette, repliée dans son œuf. Carapace rouge à anneaux sombres, ventre clair en bas, gros
    # yeux verts sous des arcades dures, crocs, antennes ; ses deux faux vertes dépassent sur les côtés
    face = decal([  # noqa: F821
        "dd........dd",
        "dddd....dddd",
        "gwkdd..ddwkg",
        "ggkg.dd.gkgg",
        ".gg..dd..gg.",
    ], -6, 17, {"d": "deep", "g": "lime", "k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        if k in (11, 12):
            return "deep" if abs(angle) > 24 else "dark"
        if k < 10 and abs(angle) < 30:
            return "belly" if k % 3 else "amber"
        if k < 11:
            return "dark" if k % 4 == 1 else "red"
        return "dark" if k >= 18 else "red"

    more = {}
    # Crocs
    for i in (-2, 1):
        for k, j in ((11, -10), (10, -10)):
            more[(i, j, k)] = "horn"
    # Faux : un grand croissant de chaque côté, dos sombre et tranchant clair, au bout d'un bras rouge
    for s in (1, -1):
        for i in range(6, 21):
            for k in range(2, 22):
                x, z = i + 0.5 - 12.2, k + 0.5 - 12.6
                far, near = math.hypot(x, z), math.hypot(x + 0.5, z + 3.1)
                if far > 6.6 or near < 5.4 or z < -5.4 or (x < 0 and z < 0.4):
                    continue
                role = "deep" if far > 5.6 else "pale" if near < 6.3 else "lime"
                for j in (-3, -2):
                    more[(i if s > 0 else -i - 1, j, k)] = role
        for i in range(6, 9):
            for k in range(9, 13):
                for j in (-4, -3, -2, -1):
                    more[(i if s > 0 else -i - 1, j, k)] = "deep" if k > 10 else "red"
        # Antennes à boule verte
        for n, (x, y, z) in enumerate(((3, -2, 19), (3, -2, 20), (4, -1, 21), (5, 0, 22))):
            more[(x if s > 0 else -x - 1, y, z)] = "deep"
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    more[((5 + a) if s > 0 else -6 - a, b, 23 + c)] = "lime"
    colors = {
        "red": "#E5352C", "dark": "#A01C33", "deep": "#561029", "belly": "#FFC07A", "amber": "#E89A50", "lime": "#A6E81C", "pale": "#EEFF9A",
        "horn": "#FFF0D0", "ink": "#171425", "white": "#FFFFFF",
    }
    return egg("CometMantis", colors, paint, more)  # noqa: F821


def star_centaur():
    # Centaure des constellations : l'œuf porte son casque bleu roi, sourcils et nasal d'or, regard dur, barbe blanche ;
    # son cimier court du front à la nuque, ses oreilles dépassent, et sa constellation est peinte sur les côtés
    face = decal([  # noqa: F821
        "gg........gg",
        "gggg....gggg",
        "gwggggggggwg",
        "gwwkggggkwwg",
        "gwwkcggckwwg",
        "gcccwggwcccg",
        "gcwwwwwwwwcg",
        "gwwwmmmmwwwg",
        "gwwwwwwwwwwg",
        ".gwwwwwwwwg.",
        "...wwwwww...",
        "....ssss....",
        ".....ss.....",
    ], -6, 16, {"g": "gold", "c": "coat", "w": "white", "k": "ink", "m": "maw", "s": "sky"})
    # Constellation : étoiles en (colonne, étage), reliées par des traits
    stars = ((-4.8, 13), (-2, 9.5), (2, 12.5), (5, 9.5), (3, 5.5), (-1.5, 5.5))
    links = ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 1))

    def light(u, v):
        if any(abs(u - x) < 1 and abs(v - y) < 1 for x, y in stars):
            return "white"
        for a, b in links:
            (x0, y0), (x1, y1) = stars[a], stars[b]
            t = max(0, min(1, ((u - x0) * (x1 - x0) + (v - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2)))
            if math.hypot(u - x0 - t * (x1 - x0), v - y0 - t * (y1 - y0)) < 0.5:
                return "link"
        return "night"

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        u = (abs(angle) - 103) * 8.4 * 0.01745
        if abs(u) < 7.6 and 3 <= k <= 15:
            if abs(u) > 6.7 or k in (3, 15):
                return "gold"
            return light(u, k)
        return "blueDark" if k < 3 else "blue"

    # Cimier : deux briques de large, du front à la nuque, blanc puis bleu ciel
    full, more = solid(), {}  # noqa: F821
    ridge = [(j, k) for i, j, k in full if i == 0]
    for j in range(-8, 14):
        for k in range(9, 26):
            if (0, j, k) in full or (j < 0 and k < 18 + (j + 5) * 0.3):
                continue
            d = min(math.hypot(j - a, k - b) for a, b in ridge)
            tooth = round(math.degrees(math.atan2(j + 0.5, k - 8)) / 7) % 2
            if d < 4.4 - tooth:
                for i in (-1, 0):
                    more[(i, j, k)] = "gold" if d < 1.5 else "white" if d < 3.1 else "sky"
    # Oreilles
    for s in (1, -1):
        for n, (x, z) in enumerate(((5, 17), (6, 18), (7, 19))):
            for a in range(2 if n < 2 else 1):
                for j in (-2, -1):
                    more[((x + a - 1) if s > 0 else -x - a, j, z)] = "coat"
                    more[((x + a - 1) if s > 0 else -x - a, j, z + 1)] = "coat"
    colors = {
        "blue": "#2A62EE", "blueDark": "#183C9C", "night": "#131A4A", "gold": "#FFC23D", "coat": "#B45F30", "white": "#F4F7FF", "sky": "#A8C6FF",
        "ink": "#171425", "maw": "#3A1020", "link": "#5673D8",
    }
    return egg("StarCentaur", colors, paint, more)  # noqa: F821


def star_devourer():
    # Dévoreur d'étoiles : l'œuf a sa tête violette, arcades lavande en colère, quatre yeux de braise, gueule à crocs ; son
    # trou noir s'ouvre dans le ventre, cerclé de feu en relief ; cornes en croissant, pointes d'épaules, épines du dos
    face = decal(mirror([  # noqa: F821
        "...pppp",
        ".pppppk",
        "pppkkok",
        "pkkoook",
        "vkooook",
        "vkkkkkv",
        "kvvvkok",
        "mhhmwhw",
        "mhmmhhw",
        "mmmmhhw",
        "ddddhhd",
    ]), -7, 19, {"p": "plate", "k": "ink", "o": "glow", "d": "dark", "v": "violet", "h": "horn", "m": "maw", "w": "dark"})
    cx, cz, rim = -0.5, 4.5, 4.4  # trou noir

    def paint(angle, h, i, j, k):
        got = seen(face, i, j, k)  # noqa: F821
        if got:
            return got
        if j < 0 and math.hypot(i - cx, k - cz) < 2.9:
            return "ink"
        a = abs(angle)
        if a > 120 and 10 <= k <= 15 and a < 160:  # omoplates
            return "plate"
        return "dark" if k < 3 or a > 165 else "violet"

    more = {}
    for i in range(-6, 6):
        for k in range(0, 10):
            d = math.hypot(i - cx, k - cz)
            j = front(i, k)  # noqa: F821
            if j is None or not 2.7 <= d < rim:
                continue
            more[(i, j - 1, k)] = "glow" if d < 3.7 else "night"
    # Disque qui passe devant le trou
    for i in range(-7, 7):
        k = round(cz - 0.5 - (i + 0.5) * 0.16)
        j = front(i, k)  # noqa: F821
        if j is not None:
            for deep in (1, 2):
                more[(i, j - deep, k)] = "flare" if deep == 2 and abs(i + 0.5) < 5 else "glow"
    horn = blocks(  # noqa: F821
        ("plate", (7, 8), (-3, 0), (16, 18)), ("horn", (9, 10), (-3, -1), (17, 19)), ("horn", (10, 11), (-3, -1), (19, 21)),
        ("horn", (9, 10), (-3, -2), (22, 23)), ("horn", (8, 9), (-3, -2), (24, 24)), ("horn", (8, 8), (-3, -3), (25, 25)),
        ("plate", (8, 10), (-2, 2), (9, 11)), ("horn", (9, 10), (-1, 0), (12, 13)), ("horn", (10, 10), (-1, 0), (14, 14)),
    )
    more.update(both(horn))  # noqa: F821
    full = solid()  # noqa: F821
    for k0, long in ((17, 2), (13, 3), (8, 2)):  # épines du dos
        back = max(j for i, j, k in full if i == 0 and k == k0)
        for n in range(1, long + 1):
            for i in (-1, 0):
                for k in range(k0 - (n < long), k0 + 1):
                    more[(i, back + n, k + (n > 1))] = "plate"
    colors = {
        "violet": "#5526C2", "dark": "#30157C", "night": "#1C0D45", "plate": "#9A74FF", "horn": "#FFE3B8", "maw": "#2A0A30", "glow": "#FF8A1F",
        "flare": "#FFD98A", "ink": "#0B0E1A",
    }
    return egg("StarDevourer", colors, paint, more)  # noqa: F821


EGGS = {"LittleAlien": little_alien, "AstroPup": astro_pup, "NebulaJelly": nebula_jelly, "PlanetCat": planet_cat, "GalaxyPeacock": galaxy_peacock, "CometMantis": comet_mantis, "StarCentaur": star_centaur, "StarDevourer": star_devourer}
