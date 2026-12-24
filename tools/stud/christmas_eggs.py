# Œufs de l'event de Noël (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def wreath_robin():
    # Rouge-gorge à la couronne : lui roulé en boule. Masque orange et bec devant, ventre crème en bas ; autour de l'œuf, sa
    # couronne de houx en relief, ses baies et son nœud ; un brin de houx en haut, la queue derrière
    face = decal(mirror([  # noqa: F821
        ".bbb.",
        "okwk.",
        "ookk.",
        "ooooo",
        "ooooo",
    ]), -5, 16, {"o": "breast", "b": "dark", "k": "ink", "w": "cream"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 48 and 3 < k <= 16:
            return "breast"
        if k <= 3:
            return "cream"
        return "edge" if abs(angle) < 60 and k <= 16 else "dark" if (i + j * 2 + k) % 5 == 0 else "back"

    def leaves(angle, h):
        return "leafLight" if int((angle + 180) / 15 + h * 20) % 3 == 0 else "leaf"

    ring = bump(lambda a, h: 0.33 - 0.05 * (int((a + 180) / 12) % 2) < h < 0.46 + 0.05 * (int((a + 180) / 12) % 2), leaves)  # noqa: F821
    full = solid()  # noqa: F821
    # Deuxième épaisseur au milieu de la couronne, et les baies par-dessus
    thick_ = {}
    for i, j, k in list(ring):
        for (p, q, _r), _c in FACES[:4]:  # noqa: F821
            cell = (i + p, j + q, k)
            if cell not in full and cell not in ring and k in (7, 8) and where(*cell)[2] > where(i, j, k)[2]:  # noqa: F821
                a = around(where(*cell)[0])  # noqa: F821
                thick_[cell] = "berry" if a % 45 > 33 else leaves(a, 0.5)
    bow = stamp(mirror([".bb", "bbb", "bbb", ".b.", ".bb"]), -3, 9, {"b": "berry"}, depth=4)  # noqa: F821
    beak = stamp(["kk", "kk"], -1, 13, {"k": "ink"}, depth=2)  # noqa: F821
    sprig = {
        **both(blocks(("leaf", (1, 3), (-2, 1), (20, 20)), ("leafLight", (3, 5), (-1, 0), (21, 21)), ("leaf", (5, 6), (-1, 0), (22, 22)))),  # noqa: F821
        **blocks(("berry", (-2, 1), (-2, -1), (21, 21)), ("berry", (-1, 0), (-1, 0), (22, 22))),  # noqa: F821
    }
    tail = blocks(("dark", (-2, 1), (8, 9), (11, 12)), ("back", (-2, 1), (9, 10), (13, 14)), ("dark", (-2, 1), (10, 11), (15, 15)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "back": "#7A5A3C", "dark": "#573D29", "breast": "#FF7A2A", "edge": "#8FA6C0", "cream": "#FFF0D8", "leaf": "#1F8A3C",
        "leafLight": "#4FBF55", "berry": "#E8203E", "ink": "#0B0E1A",
    }
    return egg("WreathRobin", colors, paint, {**ring, **thick_, **tail, **beak, **bow, **sprig})  # noqa: F821


def fir_moose():
    # Élan-sapin : lui roulé en boule, robe brune. Devant, ses yeux d'ambre et son gros mufle sable ; en haut, un manteau de
    # neige et ses deux bois en sapins ; la guirlande d'ampoules fait le tour, en festons
    face = decal(mirror([  # noqa: F821
        "fdddd",
        "ffkyd",
        "ffff.",
    ]), -5, 14, {"f": "fur", "d": "dark", "k": "ink", "y": "amber"})

    def swag(a):
        # Hauteur (briques) de la guirlande selon l'angle : cinq festons, plus basse devant
        return 5 + round(1.6 * abs(math.cos(math.radians(around(a) * 2.5))))  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17 - (i * 5 + j * 3) % 3:
            return "snow"
        if k <= 1:
            return "dark"
        if k <= 3:
            return "sand"
        return "dark" if (i + j * 2) % 4 == 0 else "fur"

    def lamp(a, h):
        n = int(around(a) / 9)  # noqa: F821
        return ("amber", "berry", "blue")[n // 2 % 3] if n % 2 else "firDark"

    wire = bump(lambda a, h: int(h * 20) == swag(a), lamp)  # noqa: F821
    muzzle = stamp(mirror(["ss.", "sss", "sks", "sss", "sss", "dd."]), -3, 11, {"s": "sand", "k": "ink", "d": "dark"}, depth=3)  # noqa: F821
    # Un bois par côté : une branche, un grand sapin et un petit, neige à la pointe
    antlers = both(blocks(  # noqa: F821
        ("dark", (4, 6), (-1, 0), (17, 18)), ("dark", (7, 9), (-1, 0), (18, 19)),
        ("firDark", (4, 8), (-2, 1), (20, 20)), ("fir", (5, 7), (-2, 1), (21, 21)), ("firDark", (4, 8), (-1, 0), (22, 22)), ("fir", (5, 7), (-1, 0), (23, 24)),
        ("snow", (6, 6), (-1, 0), (25, 26)), ("fir", (10, 12), (-1, 0), (18, 19)), ("firDark", (10, 12), (-1, 0), (20, 20)), ("snow", (11, 11), (-1, 0), (21, 22)),
        ("amber", (4, 4), (-3, -3), (20, 20)), ("berry", (8, 8), (-3, -3), (20, 20)), ("blue", (6, 6), (-2, -2), (23, 23)),
    ))
    colors = {
        "fur": "#6A4634", "dark": "#472E26", "sand": "#D3BB9A", "fir": "#2F9650", "firDark": "#145634", "snow": "#F6FBFF",
        "amber": "#FFC02E", "berry": "#FF3048", "blue": "#38A8FF", "ink": "#0B0E1A",
    }
    return egg("FirMoose", colors, paint, {**wire, **antlers, **muzzle})  # noqa: F821


def off(angle, h, a, m):
    # Écart (briques) entre un point de la coquille et le centre (angle a, brique m) d'un motif : de côté, en hauteur
    return round(around(angle - a) * radius(h) * 0.01745), round(h * LAYERS - 0.5) - m  # noqa: F821


def parcel_goose():
    # Oie-cadeau : l'œuf est son paquet. Papier canard à flocons, ruban d'or en croix et gros nœud en haut ; sa tête brune
    # sort du papier, sourcils froncés et bec orange ; l'étiquette pend dessous, les ailes sur les flancs, la queue derrière
    # La tête : deux briques d'épaisseur, joues crème, sourcils et yeux par-dessus
    hood = stamp(mirror(["dddd.", "ddddd", "nnnnn", "nnnnn", "nnnnn", "nnnnn", "ccnnn", "cccc."]), -5, 17, {"d": "downDark", "n": "down", "c": "cream"}, depth=2)  # noqa: F821
    eyes = stamp(mirror(["...bb", "bbbb.", "..wk.", "..kk."]), -5, 16, {"k": "ink", "w": "cream", "b": "downDark"}, depth=3)  # noqa: F821
    flakes = [(a, m) for a, m in ((38, 4), (-38, 4), (-128, 13), (128, 13), (-150, 5), (150, 5), (-68, 15), (68, 15))]

    def paint(angle, h, i, j, k):
        if min(abs(i + 0.5), abs(j + 0.5)) < 1.6 or k in (8, 9) or k >= 18:
            return "gold"
        for a, m in flakes:
            x, y = off(angle, h, a, m)
            if (x == 0 and abs(y) <= 2) or (y == 0 and abs(x) <= 2) or abs(x) == abs(y) == 1:
                return "flake"
        return "paperDark" if (i + j + k) % 6 == 0 else "paper"

    # Aile repliée : trois rangs de plumes, le bord crème
    wings = bump(  # noqa: F821
        lambda a, h: 66 < abs(a) < 128 - (h - 0.3) * 60 and 0.28 < h < 0.62,
        lambda a, h: "cream" if h < 0.34 else ("downDark", "down")[int(abs(a) / 11 + h * 9) % 2],
    )
    beak = {
        **stamp(mirror(["b.", "bb", "bb"]), -2, 13, {"b": "beak"}, depth=4),  # noqa: F821
        **stamp(mirror(["b"]), -1, 12, {"b": "beak"}, depth=7),  # noqa: F821
        **stamp(mirror(["s"]), -1, 11, {"s": "seal"}, depth=5),  # noqa: F821
    }
    card = stamp(mirror(["c.", "cc", "sc", "sc", "cc"]), -2, 7, {"c": "cream", "s": "seal"}, depth=2)  # noqa: F821
    bow = sprite(mirror([  # noqa: F821
        "..rrr.",
        ".rrrrr",
        "drr.rr",
        "ddrrr.",
        "dd.rr.",
    ]), -6, 23, (-2, 1), {"r": "gold", "d": "goldDark"})
    ends = both(blocks(("goldDark", (3, 4), (-3, -1), (18, 19)), ("goldDark", (5, 6), (-3, -1), (16, 17))))  # noqa: F821
    tail = both(blocks(  # noqa: F821
        ("downDark", (0, 1), (7, 9), (9, 10)), ("down", (0, 1), (9, 11), (11, 12)), ("cream", (0, 1), (11, 12), (13, 13)),
        ("downDark", (2, 3), (7, 10), (9, 10)), ("cream", (2, 3), (10, 11), (11, 11)),
    ))
    colors = {
        "paper": "#1F8C88", "paperDark": "#146662", "flake": "#DDF3EA", "gold": "#FFC63A", "goldDark": "#D08A18", "down": "#9A8674",
        "downDark": "#6B5A4E", "cream": "#FFF1DC", "beak": "#FF8A2B", "seal": "#D81E3C", "ink": "#0B0E1A",
    }
    return egg("ParcelGoose", colors, paint, {**wings, **tail, **ends, **bow, **card, **hood, **eyes, **beak})  # noqa: F821


def nutcracker_squirrel():
    # Écureuil casse-noisette : lui au garde-à-vous dans l'œuf. Shako à plumet en haut, sourcils froncés, moustache et
    # grandes dents au milieu, habit bleu à brandebourgs d'or en bas ; la queue rousse remonte derrière
    face = decal(mirror([  # noqa: F821
        "...kk",
        ".kkk.",
        "..wgg",
        "..wgk",
        ".cccc",
        "ccccc",
        "ccccc",
    ]), -5, 16, {"k": "ink", "g": "iris", "c": "cream", "w": "tooth"})
    coat = decal(mirror(["iggg", "i...", "iggg", "i...", "iggg"]), -4, 6, {"g": "gold", "i": "cream"})  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k) or seen(coat, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17:
            return "coat"
        if k >= 8:
            return "furDark" if (i + j * 2 + k) % 6 == 0 else "fur"
        return "ink" if k <= 0 else "red" if k == 7 else "coat"

    # Shako : un cylindre qui prolonge le haut de l'œuf, un galon en bas et en haut, la visière et la plaque devant
    hat = {}
    for k in range(17, 24):
        for i in range(-7, 7):
            for j in range(-7, 7):
                if math.hypot(i + 0.5, j + 0.5) < (6.2 if k == 17 else 5.2 if k < 23 else 5.7):
                    hat[(i, j, k)] = "gold" if k in (17, 23) else "coat"
    visor = {(i, j, 17): "ink" for i in range(-5, 5) for j in range(-9, -5) if math.hypot(i + 0.5, j + 0.5) < 8.6}
    plate = sprite(mirror(["g.", "gg", "rg", "gg", "g."]), -2, 22, (-6, -6), {"g": "gold", "r": "red"})  # noqa: F821
    plume = blocks(("red", (-1, 0), (-5, -4), (24, 24)), ("red", (-2, 1), (-5, -4), (25, 27)), ("cream", (-1, 0), (-5, -4), (28, 28)))  # noqa: F821
    # Oreilles pointues, de chaque côté du shako
    ears = both(blocks(("fur", (6, 7), (-2, 0), (13, 16)), ("cream", (6, 6), (-3, -3), (14, 15)), ("furDark", (7, 7), (-1, 0), (17, 18))))  # noqa: F821
    mouth = {
        **stamp(mirror(["wkwk", "wkwk", "wk.."]), -4, 10, {"w": "tooth", "k": "ink"}, depth=1),  # noqa: F821
        **stamp(mirror(["mmm..", "..mmm", "....m"]), -5, 12, {"m": "tooth"}, depth=2),  # noqa: F821
        **stamp(mirror(["n"]), -1, 13, {"n": "ink"}, depth=2),  # noqa: F821
    }
    shoulders = both(blocks(("gold", (7, 9), (-2, 1), (7, 7)), ("goldDark", (9, 9), (-2, 1), (6, 6))))  # noqa: F821
    # Queue : un chapelet de boules le long de sa courbe, la pointe se recourbe vers l'arrière
    tail = {}
    for n in range(25):
        t = n / 24
        y, z = 8.5 + 4.5 * math.sin(t * 2.5) + 1.5 * max(0, t - 0.8) * 5, 2.5 + 19 * t
        for (i, j, k), _role in ball((0, y, z), 1.8 + 1.5 * math.sin(min(1, t * 1.25) * 2.6), "fur").items():  # noqa: F821
            tail[(i, j, k)] = "furLight" if i in (-1, 0) else "furDark" if (j + k * 2 + abs(i + 0.5) // 1) % 5 == 0 else "fur"
    colors = {
        "fur": "#C2622E", "furDark": "#8C3F20", "furLight": "#E48A48", "cream": "#FFE6C4", "coat": "#2C4C9E", "gold": "#FFC63A",
        "goldDark": "#C98412", "red": "#E0263E", "tooth": "#FFFDF2", "iris": "#5BD46A", "ink": "#221E2A",
    }
    return egg("NutcrackerSquirrel", colors, paint, {**tail, **ears, **hat, **plume, **plate, **visor, **shoulders, **mouth})  # noqa: F821


def snowglobe_tortoise():
    # Tortue boule à neige : en haut sa boule de verre et son village sous la neige, au milieu son socle de bois cerclé d'or
    # et ses glaçons, en bas ses pattes violettes ; sa grosse tête cornue de glace dépasse devant
    village = decal([  # noqa: F821
        "..........w...",
        "...w..........",
        ".......s......",
        ".....sssss..w.",
        ".f..sssssss...",
        ".f...rrrrr..f.",
        "fff..ryryr..f.",
        "fff..rrrrr.fff",
        "fff..rrrrr.fff",
    ], -7, 17, {"w": "snow", "s": "snow", "f": "fir", "r": "brick", "y": "gold"})
    firs = [(75, 9), (-82, 9), (110, 9), (-128, 9), (160, 9)]
    houses = [(135, 9), (-160, 9)]

    def paint(angle, h, i, j, k):
        if k >= 18:
            return "gold"
        if k >= 8:
            hit = seen(village, i, j, k)  # noqa: F821
            if hit:
                return hit
            if k == 8 or (k == 9 and (i + j * 3) % 4 == 0):
                return "snow"
            if abs(angle) > 58:
                for a, m in firs:
                    x, y = off(angle, h, a, m)
                    if 0 <= y <= 4 and abs(x) <= (4 - y) / 2:
                        return "fir"
                for a, m in houses:
                    x, y = off(angle, h, a, m)
                    if 0 <= y <= 4 and abs(x) <= (2 if y <= 2 else 4 - y):
                        return "snow" if y > 2 else "gold" if x == 0 and y == 1 else "brick"
            return "snow" if (i * 7 + j * 5 + k * 11) % 23 == 0 else "glass"
        if k in (3, 7):
            return "gold"
        if k >= 4:
            return "woodDark" if int((angle + 180) / 20) % 2 else "wood"
        return "skinDark" if (i + j * 2 + k) % 5 == 0 else "skin"

    # Le socle est un peu plus large que l'œuf ; des glaçons pendent dessous
    base = bump(  # noqa: F821
        lambda a, h: 0.15 < h < 0.4 or (0.05 < h < 0.15 and int((a + 180) / 9) % 4 == 0) or (0.1 < h < 0.15 and int((a + 180) / 9) % 4 == 2),
        lambda a, h: "ice" if h < 0.15 else "gold" if h > 0.35 or h < 0.2 else "woodDark" if int((a + 180) / 20) % 2 else "wood",
    )
    feet = both(blocks(("skin", (4, 7), (-8, -5), (0, 2)), ("snow", (4, 4), (-9, -9), (0, 0)), ("snow", (6, 6), (-9, -9), (0, 0)), ("skin", (4, 7), (4, 7), (0, 2))))  # noqa: F821
    head = {
        **stamp(mirror(["ss..", "sss.", "ssss", "ssss", "ssss", "dddd", "ddd."]), -4, 9, {"s": "skin", "d": "skinDark"}, depth=4),  # noqa: F821
        **stamp(mirror(["..dd", "dddd", "s.wk", "s.kk"]), -4, 9, {"d": "skinDark", "w": "ice", "k": "ink", "s": "skin"}, depth=5),  # noqa: F821
        **stamp(mirror(["ss.", "sks", "kkk", "ddd"]), -3, 6, {"s": "skin", "k": "ink", "d": "skinDark"}, depth=6),  # noqa: F821
        **stamp(mirror(["..w", "..w"]), -3, 4, {"w": "snow"}, depth=7),  # noqa: F821
    }
    horns = both(blocks(("ice", (4, 6), (-11, -10), (8, 9)), ("ice", (7, 8), (-11, -10), (9, 10)), ("snow", (8, 9), (-11, -11), (11, 12))))  # noqa: F821
    knob = blocks(("gold", (-3, 2), (-3, 2), (20, 20)), ("gold", (-2, 1), (-2, 1), (21, 21)), ("gold", (-1, 0), (-1, 0), (22, 23)))  # noqa: F821
    colors = {
        "skin": "#7D6CA6", "skinDark": "#574A7C", "wood": "#8A5433", "woodDark": "#5E3723", "gold": "#FFC63A", "ink": "#1B1428",
        "glass": "#8CCBEE", "ice": "#C4F0FF", "snow": "#FBFDFF", "brick": "#C8443A", "fir": "#1F7A46",
    }
    return egg("SnowglobeTortoise", colors, paint, {**base, **feet, **horns, **head, **knob})  # noqa: F821


def chime_ox():
    # Bœuf-carillon : son clocher est le haut de l'œuf, toit rouge enneigé et étoile d'or ; dessous, son front bleu nuit, ses
    # yeux de braise et son mufle à anneau ; les cornes portent une cloche chacune, un collier de grelots fait le tour
    face = decal(mirror([  # noqa: F821
        "wwwwww",
        "ww.kkk",
        "w.kkee",
        "...eek",
    ]), -6, 15, {"w": "wool", "k": "ink", "e": "ember"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 16:
            return "snow" if k >= 18 or (k == 17 and (i + j * 2) % 3 == 0) else "redDark" if (i + j + k * 2) % 4 == 0 else "red"
        if k <= 1:
            return "ink"
        return "wool" if (i * 2 + j + k * 3) % 7 == 0 else "hide"

    eaves = bump(lambda a, h: 0.75 < h < 0.85, lambda a, h: "gold" if h < 0.8 else "snow" if int((a + 180) / 8) % 3 else "red")  # noqa: F821
    eaves = {cell: role for cell, role in eaves.items() if cell[2] >= 15}
    collar = bump(lambda a, h: 0.2 < h < 0.3, lambda a, h: "redDark" if h < 0.25 else "red")  # noqa: F821
    bells = bump(lambda a, h: 0.15 < h < 0.3 and int((a + 180) / 8) % 4 == 2, lambda a, h: "goldDark" if h < 0.2 else "gold")  # noqa: F821
    muzzle = {
        **stamp(mirror(["mmm..", "mmmm.", "mmmmm", "mmmkm", "mmmmm", "kkkk.", "mmm.."]), -5, 11, {"m": "muzzle", "k": "ink"}, depth=3),  # noqa: F821
        **stamp(mirror([".g", ".g", "gg"]), -2, 8, {"g": "gold"}, depth=4),  # noqa: F821
    }
    ears = both(blocks(("hide", (7, 9), (-2, -1), (10, 11)), ("muzzle", (8, 9), (-3, -3), (10, 10))))  # noqa: F821
    # Corne : elle part du front, monte en s'écartant, pointe sombre ; une cloche pend au milieu
    horns = both(blocks(  # noqa: F821
        ("horn", (6, 9), (-3, -1), (12, 14)), ("gold", (8, 8), (-4, 0), (12, 15)), ("horn", (10, 11), (-3, -1), (13, 16)),
        ("horn", (11, 12), (-3, -2), (17, 18)), ("ink", (12, 12), (-3, -2), (19, 21)),
        ("goldDark", (11, 11), (-2, -2), (12, 12)), ("gold", (10, 12), (-3, -1), (10, 11)), ("goldDark", (10, 12), (-3, -1), (9, 9)),
    ))
    star = {
        **blocks(("goldDark", (-2, 1), (-1, 0), (20, 20))),  # noqa: F821
        **sprite(mirror(["g...", "gg..", "gggg", "ggg.", "gg..", ".gg."]), -4, 26, (-1, 0), {"g": "gold"}),  # noqa: F821
    }
    colors = {
        "hide": "#353C5E", "wool": "#56618E", "muzzle": "#D8B0A2", "horn": "#F1E2C4", "gold": "#FFC63A", "goldDark": "#C98412",
        "red": "#C81E34", "redDark": "#8E1228", "snow": "#F7FAFF", "ember": "#FFA21F", "ink": "#171B30",
    }
    return egg("ChimeOx", colors, paint, {**collar, **bells, **eaves, **ears, **horns, **muzzle, **star})  # noqa: F821


EGGS.update({  # noqa: F821
    "WreathRobin": wreath_robin, "FirMoose": fir_moose, "ParcelGoose": parcel_goose,
    "NutcrackerSquirrel": nutcracker_squirrel, "SnowglobeTortoise": snowglobe_tortoise, "ChimeOx": chime_ox,
})
