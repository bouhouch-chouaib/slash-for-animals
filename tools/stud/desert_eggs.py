# Œufs du Désert (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def jerboa():
    # Gerboise : sable, ventre crème, très grandes oreilles rondes, longue queue fine à pompon noir et blanc
    def paint(angle, h, i, j, k):
        if oval(angle, h, 40, 0.36, 0.27):
            return "cream"
        return "back" if abs(angle) > 125 or h < 0.07 else "sand"

    ear = [".sss.", "sssss", "sssss", "sssss", "sssss", "sssss", ".ssss", ".sss."]
    ears = both({**sprite(ear, 3, 25, (-1, 0), {"s": "sand"}), **sprite([".pp", "ppp", "ppp", "ppp", ".pp"], 4, 24, (-2, -2), {"p": "pink"})})
    tail = blocks(("sand", (0, 1), (8, 11), (2, 3)), ("sand", (0, 1), (11, 12), (3, 10)), ("dark", (-1, 2), (10, 13), (11, 13)), ("white", (0, 1), (11, 12), (14, 15)))
    feet = both(blocks(("back", (2, 4), (-10, -6), (0, 1))))
    return egg("Jerboa", {"sand": "#E8C48A", "back": "#C99A5E", "cream": "#FFF0D2", "pink": "#FF9DB5", "dark": "#3A2A22", "white": "#FFFFFF"}, paint, {**ears, **tail, **feet})


def fennec():
    # Fennec : crème pâle, poitrail blanc, deux oreilles immenses et pointues, queue enroulée à bout noir
    def paint(angle, h, i, j, k):
        if oval(angle, h, 42, 0.52, 0.25):
            return "pale"
        return "back" if abs(angle) > 135 and h > 0.4 else "cream"

    def role(a, h):
        return "dark" if wrap(a, h, 205, -40, 0.2, 0.14, 0.11) > 0.84 else "back" if int(h * 20) % 3 == 0 else "fluff"

    tail = thick(bump(lambda a, h: wrap(a, h, 205, -40, 0.2, 0.14, 0.11) is not None, role))
    ear = ["....c", "...cc", "..ccc", "..ccc", ".cccc", ".cccc", "ccccc", "ccccc", "ccccc", "ccccc", "cccc."]
    inner = ["..p", ".pp", ".pp", "ppp", "ppp", "ppp", ".pp"]
    ears = both({**sprite(ear, 3, 27, (-1, 0), {"c": "cream"}), **sprite(inner, 4, 25, (-2, -2), {"p": "pink"})})
    nose = {**stamp(["pppp", "pppp"], -2, 11, {"p": "pale"}), **stamp(["dd"], -1, 11, {"d": "dark"}, 2)}
    return egg("Fennec", {"cream": "#F3DDB0", "pale": "#FFF8E8", "fluff": "#EBCD98", "back": "#D9B47A", "pink": "#FF9DB5", "dark": "#2E2420"}, paint, {**tail, **ears, **nose})


def frilled_lizard():
    # Lézard à collerette : sable à bandes sombres, grande collerette orange à bord rouge ouverte tout autour du cou
    eyes = decal(mirror(["..kw", "..kk"]), -4, 16, {"k": "ink", "w": "white"})
    mouth = decal(mirror(["....b", "bbbb."]), -5, 13, {"b": "band"})

    def paint(angle, h, i, j, k):
        hit = seen(eyes, i, j, k) or seen(mouth, i, j, k)
        if hit:
            return hit
        if oval(angle, h, 36, 0.26, 0.22):
            return "cream"
        return "band" if abs(angle) > 50 and h < 0.5 and (k + int(abs(angle) / 40)) % 5 == 0 else "brown" if abs(angle) > 135 else "sand"

    # Entonnoir qui s'évase vers le haut et vers l'extérieur ; échancré devant pour laisser voir la tête
    frill = {}
    for i in range(-15, 15):
        for j in range(-15, 15):
            angle, _h, r = where(i, j, 0)
            dip = 3.5 * max(0, 1 - abs(angle) / 55)
            edge = 14 - dip + 0.6 * math.cos(math.radians(angle * 10))
            if 6.5 < r < edge:
                k = round(7.5 + 5 * (abs(angle) / 180) ** 1.5 + (r - 8) * (0.75 + 0.75 * abs(angle) / 180))  # relevée derrière
                role = "red" if r > edge - 1.4 else "yellow" if int((angle + 180) / 12) % 3 == 0 else "orange"
                frill.update({(i, j, k): role, (i, j, k - 1): role})
    tail = bump(lambda a, h: wrap(a, h, 200, -30, 0.14, 0.08, 0.06) is not None, lambda a, h: "band" if int(wrap(a, h, 200, -30, 0.14, 0.08, 0.06) * 16) % 3 == 0 else "sand")
    return egg("FrilledLizard", {"sand": "#E3B877", "brown": "#A8743F", "band": "#6B4A2E", "cream": "#F6E2B8", "orange": "#FF8A2A", "red": "#E0402E", "yellow": "#FFD24A", "ink": "#2E2420", "white": "#FFFFFF"}, paint, {**frill, **tail, **blocks(("brown", (-1, 0), (-4, 2), (19, 20)), ("brown", (-1, 0), (-2, 0), (21, 21)))})


def desert_tortoise():
    # Tortue du désert : carapace de grès en plaques sur les deux tiers du haut, rainures d'ambre, peau sable tachée
    def paint(angle, h, i, j, k):
        if h > 0.44:
            return "scute"
        if oval(angle, h, 46, 0.2, 0.2):
            return "cream"
        return "spot" if spot(angle, h, [(65, 0.24), (100, 0.12), (130, 0.28), (165, 0.16)], 1.5) else "skin"

    # Trois rangs de grandes plaques, séparées par une rainure d'ambre ; le cœur de chacune est bombé et plus clair
    rows, steps = (0.47, 0.7, 0.88, 1.2), (45, 60, 360)

    def plate(angle, h):
        # Distance (briques) au bord de la plaque
        n = 0 if h < rows[1] else 1 if h < rows[2] else 2
        a = (angle + (steps[n] / 2 if n == 1 else 0)) % steps[n]
        side = min(a, steps[n] - a) * radius(min(h, 0.97)) * 0.01745 if n < 2 else 9
        return min(side, (h - rows[n]) * LAYERS, (rows[n + 1] - h) * LAYERS)

    scutes = bump(lambda a, h: h > 0.47 and plate(a, h) > 0.55, lambda a, h: "light" if plate(a, h) > 1.7 else "shell")
    scutes.update({c: "light" for c in thick(scutes) if c not in scutes and where(*c)[1] < 0.93 and plate(*where(*c)[:2]) > 1.7})

    def groove(angle, h, i, j, k):
        # Ambre dans les rainures du premier rang, pierre sombre ailleurs
        return paint(angle, h, i, j, k) if h < 0.46 else "glow" if h < rows[1] else "scute"

    rim = thick(bump(lambda a, h: 0.4 < h < 0.48, lambda a, h: "rim"))
    head = {**ball((0, -9.4, 5), 2.7, "skin"), **blocks(("rim", (-1, 0), (-12, -12), (4, 4)))}
    feet = both(blocks(("skin", (4, 7), (-8, -4), (0, 2)), ("cream", (4, 4), (-9, -9), (0, 0)), ("cream", (6, 6), (-9, -9), (0, 0))))
    return egg("DesertTortoise", {"skin": "#9E8466", "spot": "#7A6046", "shell": "#C98F4E", "light": "#E9BE7E", "scute": "#8F5B30", "rim": "#8F5B30", "cream": "#F6E2B8", "glow": "#FFB238"}, groove, {**scutes, **rim, **head, **feet})


def dromedary():
    # Dromadaire : sable, toupet foncé, petites oreilles, et sa bosse : un dôme de ciel de nuit semé d'étoiles
    def paint(angle, h, i, j, k):
        if h < 0.07:
            return "pad"
        return "light" if oval(angle, h, 40, 0.34, 0.25) else "dark" if abs(angle) > 120 and k % 5 == 0 and h < 0.6 else "sand"

    hump = {}
    for i in range(-8, 8):
        for j in range(-6, 10):
            for k in range(13, 27):
                if ((i + 0.5) / 6.6) ** 2 + ((j - 1) / 6.2) ** 2 + ((k - 15.5) / 9.6) ** 2 < 1:
                    hump[(i, j, k)] = "night" if k < 21 else "nightLight"
    stars = 0
    for cell in sorted(hump):
        i, j, k = cell
        open_side = any((i + a, j + b, k + d) not in hump for (a, b, d), _c in FACES[:5])  # noqa: F821
        if open_side and (i * 31 + j * 17 + k * 43) % 11 == 0:
            hump[cell] = "star" if stars % 3 else "glow"
            stars += 1
    ears = both(sprite(["ss.", "sss", "sss"], 6, 17, (-4, -3), {"s": "sand"}))
    fringe = bump(lambda a, h: abs(a) < 46 and 0.74 + 0.04 * (int((a + 60) / 9) % 2) < h < 0.86, "dark")
    nose = {**stamp([".llll.", "llllll", "llllll", ".llll."], -3, 11, {"l": "light"}, 2), **stamp(["d..d"], -2, 10, {"d": "dark"}, 3)}
    return egg("Dromedary", {"sand": "#D9A86A", "light": "#F0D3A0", "dark": "#A8743F", "pad": "#7E5634", "night": "#26315F", "nightLight": "#3A4A86", "glow": "#FFF2A8", "star": "#FFE27A"}, paint, {**hump, **ears, **fringe, **nose})


def rattlesnake():
    # Serpent à sonnette : un serpent à losanges enroulé en deux tours et demi, tête en flèche dessus, sonnette de
    # cristal turquoise en bas ; la coquille dessous est couleur sable foncé
    turns, low, high, half = 2.2, 0.14, 0.84, 0.112

    def body(angle, h):
        # Avancée le long du serpent (en tours) si (angle, hauteur) est dessus
        for n in range(4):
            t = (angle % 360) / 360 + n
            if t <= turns and abs(h - (low + (high - low) * t / turns)) < half:
                return t, (h - (low + (high - low) * t / turns)) / half
        return None

    def paint(angle, h, i, j, k):
        return "eggHigh" if h > 0.5 else "eggZig" if h < 0.07 else "eggHigh"

    def role(angle, h):
        t, v = body(angle, h)
        d = abs((t * 7) % 1 - 0.5) * 2.6 + abs(v) * 0.95
        return "glow" if d < 0.42 else "dark" if d < 1 else "snake"

    coil = bump(lambda a, h: body(a, h) is not None, role)
    coil.update({c: role(*where(*c)[:2]) for c in thick(coil) if c not in coil and body(*where(*c)[:2]) and abs(body(*where(*c)[:2])[1]) < 0.75})
    head = {**blocks(("snake", (-2, 1), (-1, 3), (18, 22)), ("snake", (-4, 3), (-4, 0), (20, 22)), ("snake", (-3, 2), (-7, -5), (20, 22)), ("snake", (-2, 1), (-9, -8), (20, 21)), ("cream", (-3, 2), (-7, -3), (20, 20)), ("cream", (-2, 1), (-9, -8), (20, 20)), ("dark", (-2, 1), (-3, 0), (23, 23)), ("dark", (-1, 0), (-5, -4), (23, 23))),
            **both({(2, -7, 22): "glow", (2, -6, 22): "glow", (3, -5, 22): "dark"}), **blocks(("tongue", (-1, -1), (-11, -9), (20, 20)), ("tongue", (0, 0), (-11, -11), (20, 20)), ("tongue", (-2, -2), (-12, -12), (20, 20)), ("tongue", (0, 0), (-12, -12), (20, 20)))}
    rattle = blocks(("snake", (4, 7), (-10, -5), (1, 3)), ("crystal", (4, 8), (-11, -8), (4, 5)), ("dark", (5, 7), (-10, -9), (6, 6)), ("glow", (4, 8), (-11, -8), (7, 8)), ("dark", (5, 7), (-10, -9), (9, 9)), ("crystal", (5, 7), (-11, -9), (10, 11)), ("glow", (6, 6), (-10, -10), (12, 13)))
    return egg("Rattlesnake", {"snake": "#EDC983", "cream": "#F8E8C4", "dark": "#8A5A32", "eggHigh": "#B97C48", "eggZig": "#8A5A32", "glow": "#3FF0E0", "crystal": "#3FD8CC", "tongue": "#E0485A"}, paint, {**coil, **head, **rattle})


def mummy_cat():
    # Chat momie : emmailloté de bandelettes, fente sombre d'où brillent deux yeux turquoise, oreilles de chat,
    # collier d'or et de lapis avec son scarabée, bout de bandelette qui pend
    eyes = decal(mirror(["..ttt", ".ttkt", ".ttt."]), -5, 14, {"t": "glow", "k": "fur"})

    def band(angle, h):
        return (h * 20 + 1.7 * math.sin(math.radians(angle * 2 + 40))) % 4

    def paint(angle, h, i, j, k):
        if abs(angle) < 62 and 12 <= k <= 14:
            return seen(eyes, i, j, k) or "fur"
        return "wrapDark" if band(angle, h) < 1 else "wrap"

    strips = bump(lambda a, h: band(a, h) > 2.1 and not (abs(a) < 66 and 0.58 < h < 0.77) and not 0.36 < h < 0.53 and h > 0.05, "wrap")
    collar = thick(bump(lambda a, h: 0.38 < h < 0.52, lambda a, h: "lapis" if int((a + 180) / 15) % 2 and h < 0.48 else "gold"))
    scarab = {**stamp([".tt.", "tttt", "tttt", ".tt."], -2, 10, {"t": "glow"}, 3), **stamp(["gggggg"] * 5, -3, 10, {"g": "gold"}, 2)}
    ears = both({**sprite(["..kk", ".kkk", "wwww", "wwww", "wwww", "wwww"], 3, 22, (-1, 0), {"w": "wrap", "k": "fur"}), **sprite(["l.", "ll", "ll"], 5, 20, (-2, -2), {"l": "fur"})})
    ring = blocks(("gold", (6, 6), (-2, -1), (18, 19)))
    loose = blocks(("wrap", (6, 7), (-7, -6), (2, 5)), ("wrap", (7, 8), (-8, -7), (0, 2)))
    return egg("MummyCat", {"wrap": "#F2E0B8", "wrapDark": "#CFB385", "fur": "#2B2530", "gold": "#F2C14E", "lapis": "#2E5FB8", "glow": "#3FF0E0"}, paint, {**strips, **collar, **scarab, **ears, **ring, **loose})


def amber_scorpion():
    # Scorpion d'ambre : œuf d'ambre serré dans des plaques de carapace, deux pinces devant, et la queue qui monte
    # par-derrière et passe au-dessus, dard d'ambre pointé vers l'avant
    def paint(angle, h, i, j, k):
        return "amber" if (k + int(abs(angle) / 30)) % 4 else "honey"

    def plates(angle, h):
        return (h * 20 + abs(angle) / 45) % 4 > 1.1 and abs(angle) > 34 + 6 * (int(h * 5) % 2)

    armour = bump(lambda a, h: plates(a, h), lambda a, h: "edge" if (h * 20 + abs(a) / 45) % 4 > 3.1 else "shell")
    arms = both(blocks(("shell", (7, 9), (-7, -4), (6, 9)), ("edge", (7, 9), (-9, -7), (7, 9))))
    claw = ["..aaa..", ".aaaaa.", "aaaaaaa", "aaaaaaa", "aaa.aaa", "aa...aa", "a....a."]
    claws = both(sprite(claw[::-1], 5, 14, (-11, -10), {"a": "glow"}))
    path = [(9, 8), (10.5, 12), (11, 16), (10, 20), (7.5, 23.5), (4, 25.5), (0.5, 26)]
    tail = {}
    for n, (y, z) in enumerate(path):
        tail.update(ball((0, y, z), 2.6 - n * 0.1, "shell" if n % 2 == 0 else "edge"))
    tail.update({**ball((0, -3, 25), 2.7, "glow"), **blocks(("glow", (-1, 0), (-7, -5), (23, 24)), ("sting", (-1, 0), (-8, -7), (21, 22)), ("sting", (-1, 0), (-8, -8), (20, 20)))})
    fossil = stamp([".f..f.", "f.ff.f", "ffffff", "f.ff.f", "..ff..", "..f..."], -3, 13, {"f": "fossil"})
    return egg("AmberScorpion", {"shell": "#3A2418", "edge": "#6E4628", "amber": "#FF9A2E", "honey": "#FFB54A", "glow": "#FF7A0A", "sting": "#FFD27A", "fossil": "#5A2A08"}, paint, {**armour, **arms, **claws, **tail, **fossil})


EGGS.update({"Jerboa": jerboa, "Fennec": fennec, "FrilledLizard": frilled_lizard, "DesertTortoise": desert_tortoise, "Dromedary": dromedary, "Rattlesnake": rattlesnake, "MummyCat": mummy_cat, "AmberScorpion": amber_scorpion})  # noqa: F821
