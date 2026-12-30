# Œufs du boss du Nouvel An (doc 14 §4 ; kit tools/stud/egg_kit.py, à lancer après eggs.py) : ceux du Hibou-horloge et du
# Mini-Titan, et l'Œuf 2027 que donne le boss. Mêmes règles que eggs.py.


def wheel(at_j, center, r, teeth, role, light):
    # Roue dentée debout, vue de face : une couronne de deux briques, une dent sur `teeth` directions
    out = {}
    n = r + 3
    for i in range(-n, n):
        for k in range(max(0, center - n), center + n):
            d = math.hypot(i + 0.5, k + 0.5 - center)
            a = math.degrees(math.atan2(i + 0.5, k + 0.5 - center)) % (360 / teeth)
            tooth = min(a, 360 / teeth - a) * d * 0.01745 < 1.1
            if r - 1.6 < d <= r or (tooth and r < d <= r + 1.5):
                for j in at_j:
                    out[(i, j, k)] = light if d > r else role
    return out


def clock_owl():
    # Hibou-horloge : lui roulé en boule. Regard électrique sous des sourcils froncés, bec ; son cadran en relief sur le
    # ventre, bloqué à minuit moins une ; ses ailes finissent en laiton ; deux aigrettes en haut, sa roue dentée derrière
    face = decal(mirror([  # noqa: F821
        "....bb",
        "..bbcg",
        "bbkccg",
        "ppkccg",
        "ppkccg",
        "ppgggg",
        "pppp..",
        "ppp...",
    ]), -6, 17, {"p": "down", "b": "dark", "k": "ink", "c": "glow", "g": "brass"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k <= 1:
            return "dark"
        return "light" if (i * 2 + j + k * 3) % 7 == 0 else "dark" if (i + j * 2 + k) % 5 == 0 else "plume"

    brows = stamp(mirror(["....bb", "..bb..", "bb...."]), -6, 17, {"b": "dark"})  # noqa: F821
    beak = {**stamp(["oo", "oo", "oo"], -1, 13, {"o": "brass"}, depth=2), **stamp(["oo"], -1, 12, {"o": "brass"}, depth=3)}  # noqa: F821
    rows = mirror([  # noqa: F821
        "ggg...",
        "cddgg.",
        "ddddg.",
        "ddddkg",
        "ddddkg",
        "ddddg.",
        "dddgg.",
        "ggg...",
    ])
    key = {"g": "brass", "d": "dial", "k": "ink", "c": "glow"}
    clock = stamp(rows, -6, 11, key)  # noqa: F821
    clock.update(stamp(["k...", ".k.k", ".k.k", "..kk", "..kk"], -4, 8, {"k": "ink"}))  # noqa: F821
    clock.update(stamp([row.replace("d", ".").replace("k", ".").replace("c", ".") for row in rows], -6, 11, {"g": "brass"}, depth=2))  # noqa: F821
    wings = bump(lambda a, h: 62 < abs(a) < 128 and 0.2 + 0.05 * (int(abs(a) / 11) % 2) < h < 0.66, lambda a, h: "brass" if h < 0.36 else "light" if h > 0.58 else "dark")  # noqa: F821
    horns = both(blocks(  # noqa: F821
        ("plume", (3, 5), (-3, -1), (17, 19)), ("plume", (4, 6), (-3, -1), (20, 21)), ("dark", (5, 7), (-2, -1), (22, 22)), ("brass", (6, 7), (-2, -1), (23, 24)), ("brass", (7, 7), (-2, -1), (25, 25)),
    ))
    halo = wheel((5, 6), 14, 10, 8, "brass", "gold")
    halo = {c: r for c, r in halo.items() if c[2] > 5}
    halo.update(blocks(("glow", (-1, 0), (4, 4), (23, 23)), ("brass", (-1, 0), (5, 6), (14, 22))))  # noqa: F821
    colors = {
        "plume": "#4B43B8", "dark": "#322A86", "light": "#7670E2", "down": "#B9B4F6", "dial": "#FFF0CF", "brass": "#DE9234", "gold": "#FFC062",
        "glow": "#22D3FF", "ink": "#0B0E1A",
    }
    return egg("ClockOwl", colors, paint, {**halo, **wings, **horns, **brows, **beak, **clock})  # noqa: F821


def mini_titan():
    # Mini-Titan : son armure roulée en boule. Yeux en V et dents de lumière dans le heaume, étrave dorée ; le cadran noir
    # en relief sur le ventre ; deux cornes, la couronne d'aiguilles, et le cadran brisé derrière
    face = decal(mirror([  # noqa: F821
        "....cc",
        "..cccc",
        "kcccck",
        "kccck.",
        "kkkk..",
        "kckck.",
        "kckck.",
    ]), -6, 18, {"k": "ink", "c": "glow"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k <= 1:
            return "gold"
        return "light" if (i * 2 + j + k * 3) % 9 == 0 else "dark" if (i + j * 2 + k) % 5 == 0 else "steel"

    ridge = stamp(["ll", "gg", "gg", "gg", "gg", "gg"], -1, 19, {"g": "gold", "l": "pale"}, depth=2)  # noqa: F821
    brows = stamp(mirror(["....gg", "..gg..", "gg...."]), -6, 19, {"g": "gold"})  # noqa: F821
    rows = mirror([  # noqa: F821
        "ggg...",
        "ckkgg.",
        "kkkcg.",
        "kkkkkg",
        "kkkkcg",
        "kkkkcg",
        "kkkkkg",
        "kkkcg.",
        "ckkgg.",
        "ggg...",
    ])
    clock = stamp(rows, -6, 11, {"g": "gold", "k": "ink", "c": "glow"})  # noqa: F821
    clock.update(stamp([r.replace("k", ".").replace("c", ".") for r in rows], -6, 11, {"g": "gold"}, depth=2))  # noqa: F821
    clock.update(stamp([".p..", ".p..", ".p..", ".ppp"], -2, 9, {"p": "pale"}))  # noqa: F821
    pads = bump(lambda a, h: 60 < abs(a) < 120 and 0.34 < h < 0.62, lambda a, h: "gold" if h < 0.4 else "light" if h > 0.55 else "dark")  # noqa: F821
    horns = both(blocks(  # noqa: F821
        ("copper", (5, 7), (-1, 1), (15, 16)), ("gold", (7, 8), (-1, 0), (17, 19)), ("gold", (7, 8), (-1, 0), (20, 21)), ("pale", (7, 7), (-1, 0), (22, 23)), ("pale", (6, 6), (-1, -1), (24, 25)),
    ))
    crown = {
        **blocks(("gold", (-1, 0), (-2, -1), (19, 23)), ("pale", (-1, 0), (-2, -1), (24, 26))),  # noqa: F821
        **both(blocks(("gold", (2, 3), (-2, -1), (18, 21)), ("pale", (3, 3), (-2, -1), (22, 23)))),  # noqa: F821
    }
    halo = {c: r for c, r in wheel((5, 6), 14, 11, 12, "gold", "pale").items() if c[2] > 5 and not (3 < c[0] < 9 and 17 < c[2] < 24)}
    halo.update(blocks(("copper", (-1, 0), (5, 6), (14, 23))))  # noqa: F821
    colors = {
        "steel": "#3F56C0", "dark": "#25317C", "light": "#93A8F0", "gold": "#FFB52E", "pale": "#FFDC7A", "copper": "#B4691C", "glow": "#1FC4FF", "ink": "#10143A",
    }
    return egg("MiniTitan", colors, paint, {**halo, **pads, **horns, **crown, **brows, **clock, **ridge})  # noqa: F821


def new_year():
    # Œuf 2027 : la nuit du réveillon. Coquille bleu nuit semée de confettis, deux cercles d'or, « 20 / 27 » en grands
    # chiffres d'or sur le devant, un feu d'artifice qui éclate au sommet. Il ne ressemble à aucune espèce
    party = ("cyan", "pink", "violet", "gold", "white")

    def paint(angle, h, i, j, k):
        if k in (2, 17):
            return "gold"
        if k < 2:
            return "deep"
        n = (i * 7 + j * 5 + k * 11) % 23
        if n in (0, 9) and not (j < 0 and abs(i + 0.5) < 7):
            return party[(i + j * 3 + k) % len(party)]
        return "deep" if (i + j + k) % 6 == 0 else "night"

    digits = {
        "2": ["ggggg", "...gg", "ggggg", "gg...", "ggggg"],
        "0": ["ggggg", "gg.gg", "gg.gg", "gg.gg", "ggggg"],
        "7": ["ggggg", "...gg", "..gg.", ".gg..", ".gg.."],
    }
    text = [a + ".." + b for a, b in zip(digits["2"], digits["0"])] + ["." * 12] + [a + ".." + b for a, b in zip(digits["2"], digits["7"])]
    # Dessus des chiffres clair, dessous plus sombre
    text = [row.replace("g", "l") if n in (0, 6) else row for n, row in enumerate(text)]
    key = {"g": "gold", "l": "light"}
    number = stamp(text, -6, 15, key)  # noqa: F821
    rings = bump(lambda a, h: int(h * 20) in (2, 17), lambda a, h: "light" if int((a + 180) / 15) % 3 == 0 else "gold")  # noqa: F821
    # Le feu d'artifice : un cœur clair, des rayons d'or aux bouts de couleur, dessinés de face et de profil
    rays = mirror(["w.....", "c..p..", "g.pp..", "lgp...", "llggcw", "llggcw", "lgp...", "g.pp..", "g..p..", "g....."])  # noqa: F821
    burst = {
        **profile(rays, -6, 29, (-1, 0), {"w": "white", "c": "cyan", "g": "gold", "l": "light", "p": "violet"}),  # noqa: F821
        **sprite(rays, -6, 29, (-1, 0), {"w": "white", "c": "cyan", "g": "gold", "l": "light", "p": "pink"}),  # noqa: F821
    }
    colors = {
        "night": "#26307E", "deep": "#1A215E", "gold": "#FFB62E", "light": "#FFE58A", "white": "#FFFFFF", "cyan": "#35D6FF", "pink": "#FF6FC4", "violet": "#A66BFF",
    }
    return egg("NewYearEgg", colors, paint, {**rings, **burst, **number})  # noqa: F821


EGGS.update({"ClockOwl": clock_owl, "MiniTitan": mini_titan, "NewYearEgg": new_year})  # noqa: F821
