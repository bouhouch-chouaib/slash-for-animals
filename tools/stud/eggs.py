# Un œuf par animal, avec le kit tools/stud/egg_kit.py (voir son en-tête pour le lancer).
# Les couleurs reprennent celles de l'animal (tools/stud/<zone>_animals.py). On doit lire un ŒUF d'abord, l'espèce
# ensuite : le dôme reste visible, les reliefs (oreilles, crête, bois, queue) sont fins et en nombre limité.

import math


def oval(angle, h, width, middle, height):
    # Vrai dans un ovale de la face avant : demi-largeur en degrés, centre et demi-hauteur (0 à 1)
    return (angle / width) ** 2 + ((h - middle) / height) ** 2 < 1


def around(angle):
    # Angle compté de 0 à 360 dans le sens de sa gauche
    return angle % 360


def chick():
    # Poussin : duvet jaune, ventre crème, deux petites ailes, crête orange en trois mèches
    def paint(angle, h, i, j, k):
        if oval(angle, h, 42, 0.36, 0.27):
            return "belly"
        return "dark" if h < 0.11 + 0.03 * (int(around(angle) / 15) % 2) else "yellow"

    wings = bump(lambda a, h: ((abs(a) - 100) / 24) ** 2 + ((h - 0.46) / 0.13) ** 2 < 1 and h > 0.3 + (118 - abs(a)) * 0.003, "dark")
    crest = blocks(
        ("orange", (-1, 0), (-1, 0), (20, 24)), ("orange", (-2, -2), (-1, 0), (20, 20)), ("orange", (1, 1), (-1, 0), (20, 20)),
        ("orange", (-3, -3), (-1, 0), (20, 22)), ("orange", (2, 2), (-1, 0), (20, 22)), ("orange", (-4, -4), (-1, 0), (22, 22)), ("orange", (3, 3), (-1, 0), (22, 22)),
    )
    tail = blocks(("dark", (-1, 0), (8, 9), (8, 9)), ("dark", (-1, 0), (9, 10), (10, 10)))
    return egg("Chick", {"yellow": "#FFE03E", "dark": "#FFB524", "belly": "#FFF3B4", "orange": "#FF7A1A"}, paint, {**wings, **tail, **crest})


# Queue du Renard : elle part de l'arrière (200°), passe par sa gauche et finit devant, en pointe blanche
TAIL_FROM, TAIL_TO, TAIL_MID = 205, -34, 0.18


def fox_tail(angle, h, inner=0.0):
    t = around(angle)
    t = t - 360 if t > 300 else t
    if not TAIL_TO < t < TAIL_FROM:
        return None
    along = (TAIL_FROM - t) / (TAIL_FROM - TAIL_TO)
    half = 0.05 + 0.1 * math.sin(min(along / 0.62, 1) * math.pi / 2) if along < 0.75 else 0.15 * math.sqrt(max(0, (1 - along) / 0.25))
    middle = TAIL_MID + 0.05 * math.cos(along * math.pi)
    if abs(h - middle) >= half - inner:
        return None
    return "snow" if along > 0.74 + 0.03 * (int(h * 20) % 2) else "deep" if h < middle - half * 0.45 else "tail"


def fox():
    # Renard : roux, poitrail blanc, oreilles à bout sombre, et sa grosse queue enroulée autour de l'œuf
    def paint(angle, h, i, j, k):
        if oval(angle, h, 44, 0.6, 0.24):
            return "snow"
        return "deep" if fox_tail(angle, h, -0.06) else "orange"  # ombre autour de la queue : elle se détache

    tail = bump(lambda a, h: fox_tail(a, h) is not None, fox_tail)
    # Deuxième épaisseur : la queue est touffue
    full = solid()
    for (i, j, k) in list(tail):
        for (p, q, r), _c in FACES[:4]:
            cell = (i + p, j + q, k)
            a, h, d = where(*cell)
            role = fox_tail(a, h, 0.045)
            if role and cell not in full and cell not in tail and d > where(i, j, k)[2]:
                tail[cell] = role
    ears = both(blocks(
        ("orange", (5, 7), (-1, 0), (15, 16)), ("orange", (4, 7), (-1, 0), (17, 20)), ("orange", (5, 7), (-1, 0), (21, 21)),
        ("dark", (5, 7), (-1, 0), (22, 22)), ("dark", (6, 7), (-1, 0), (23, 23)), ("dark", (7, 7), (-1, 0), (24, 24)), ("snow", (5, 6), (-1, -1), (18, 20)), ("snow", (6, 6), (-1, -1), (21, 21)),
    ))
    return egg("Fox", {"orange": "#FF8A3D", "tail": "#F57A32", "deep": "#D95A20", "snow": "#FFF6EC", "dark": "#4A3340"}, paint, {**tail, **ears})


STAG_EGG = {"coat": "#C98A55", "cream": "#F6E6CC", "bone": "#EBD9B4", "hoof": "#4A3340", "rose": "#FF9AD5", "blue": "#8FD8FF", "heart": "#FFF27A"}
STAG_SPOTS = [(64, 0.7), (92, 0.56), (124, 0.72), (152, 0.55), (78, 0.38), (112, 0.4), (180, 0.78), (176, 0.4)]


def glade_stag():
    # Cerf des clairières : robe fauve mouchetée de crème, poitrail clair, deux petites oreilles, bois fleuris
    def paint(angle, h, i, j, k):
        if oval(angle, h, 42, 0.37, 0.29):
            return "cream"
        for a, m in STAG_SPOTS:
            if math.hypot((abs(angle) - a) * radius(m) * 0.01745, (h - m) * LAYERS) < 1.15:
                return "cream"
        return "hoof" if h < 0.06 else "coat"

    tail = blocks(("coat", (-1, 0), (8, 9), (9, 10)), ("cream", (-1, 0), (8, 9), (7, 8)))
    ears = both(blocks(("coat", (6, 7), (-1, 0), (16, 16)), ("coat", (7, 8), (-1, 0), (17, 17)), ("coat", (9, 9), (-1, -1), (17, 17))))
    antlers = both(blocks(
        ("bone", (2, 2), (0, 0), (19, 21)), ("bone", (3, 3), (0, 0), (21, 27)), ("bone", (4, 7), (0, 0), (23, 23)), ("bone", (7, 7), (0, 0), (24, 25)),
    ))
    flowers = {}
    for (i, j, k), petal in {(3, 0, 28): "rose", (7, 0, 26): "blue", (-4, 0, 28): "blue", (-8, 0, 26): "rose"}.items():
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            flowers[(i + a, j + b, k)] = petal
        flowers[(i, j, k)] = "heart"
    return egg("GladeStag", STAG_EGG, paint, {**tail, **ears, **antlers, **flowers})


def bunny():
    # Lapin : sable, ventre crème, deux grandes oreilles roses dedans, pompon derrière et bouts de pattes
    def paint(angle, h, i, j, k):
        if oval(angle, h, 40, 0.38, 0.28):
            return "cream"
        return "dark" if h < 0.07 else "fur"

    ears = both({**sprite(["ffff", "ffff", "ffff", "ffff", "ffff", "ffff", "ffff", "ffff", ".fff", ".ff."][::-1], 1, 28, (-1, 1), {"f": "fur"}),
                 **sprite(["pp", "pp", "pp", "pp", "pp", "pp"], 2, 26, (-2, -2), {"p": "pink"})})
    feet = both(blocks(("cream", (2, 5), (-9, -7), (0, 1)), ("cream", (3, 4), (-10, -10), (0, 1))))
    return egg("Bunny", {"fur": "#E9C9A1", "dark": "#C99E74", "cream": "#FFF3E0", "pink": "#FF9DB5"}, paint, {**ears, **feet, **ball((0, 9.6, 5), 2.7, "cream")})


def frog():
    # Grenouille : verte tachée de vert foncé, ventre clair, gros yeux posés sur le dessus, grande bouche
    mouth = decal(mirror(["......d", "....dd.", "dddd..."]), -7, 13, {"d": "dark"})

    def paint(angle, h, i, j, k):
        line = seen(mouth, i, j, k)
        if line:
            return line
        if oval(angle, h, 46, 0.3, 0.24):
            return "belly"
        return "dark" if spot(angle, h, [(82, 0.66), (118, 0.5), (150, 0.72), (172, 0.45), (95, 0.32), (140, 0.28)], 1.7) else "green"

    eyes = both({**ball((5, -1, 18.5), 2.9, "green"), **sprite(["www", "wkk", "wkk"], 4, 20, (-5, -4), {"w": "white", "k": "ink"})})
    return egg("Frog", {"green": "#6DD34F", "dark": "#3FA548", "belly": "#F1F7B5", "white": "#FFFFFF", "ink": "#26262E"}, paint, eyes)


def puffs(angle, h, size=1.9):
    # Touffes rondes en quinconce
    row = int(h / 0.145)
    step = 30 if 0 < row < 5 else 45
    a = (angle + (step / 2 if row % 2 else 0)) % step - step / 2
    return math.hypot(a * radius(min(0.97, (row + 0.5) * 0.145)) * 0.01745, (h - (row + 0.5) * 0.145) * LAYERS) < size


def sheep():
    # Mouton : laine en touffes rondes, visage sombre qui dépasse devant, oreilles tombantes
    def face(angle, h):
        return oval(angle, h, 33, 0.55, 0.2)

    def paint(angle, h, i, j, k):
        return "face" if face(angle, h) else "shade" if h < 0.08 else "wool" if puffs(angle, h) else "shade"

    wool = bump(lambda a, h: puffs(a, h) and not oval(a, h, 38, 0.55, 0.23), "wool")
    wool.update({c: "wool" for c in thick(wool) if puffs(*where(*c)[:2], 1.1) and not face(*where(*c)[:2])})
    ears = both(sprite(["ff...", "ffff.", ".ffff", "..fff"], 6, 15, (-4, -3), {"f": "face"}))
    nose = stamp(mirror(["n"]), -1, 10, {"n": "pink"})
    return egg("Sheep", {"wool": "#FFFDF8", "shade": "#D3C9B6", "face": "#3B3D4A", "pink": "#FF9DB5"}, paint, {**wool, **ball((0, -1, 20), 3.1, "wool", 0.8), **ears, **nose})


def pig():
    # Cochon : rose, groin carré à deux narines, oreilles rabattues, queue en tire-bouchon
    def paint(angle, h, i, j, k):
        if oval(angle, h, 44, 0.27, 0.2):
            return "light"
        return "dark" if h < 0.06 or spot(angle, h, [(100, 0.62), (140, 0.42), (165, 0.7)], 1.9) else "pink"

    snout = {**sprite(["sssss", "sssss", "sssss", "ssss."], 0, 12, (-11, -8), {"s": "snout"}), **blocks(("hole", (1, 2), (-11, -11), (10, 11)))}
    ears = both({**sprite(["ddd.", "dddd", "dddd", ".ddd"], 3, 20, (-3, -1), {"d": "dark"}), **blocks(("dark", (4, 6), (-5, -4), (17, 18)))})
    tail = blocks(("dark", (-1, 0), (8, 10), (8, 8)), ("dark", (0, 1), (10, 10), (9, 10)), ("dark", (-2, 0), (10, 10), (11, 11)), ("dark", (-2, -2), (10, 11), (9, 10)))
    return egg("Pig", {"pink": "#FFB7C8", "light": "#FFCFDA", "dark": "#F28EA8", "snout": "#FF97B0", "hole": "#B84F6E"}, paint, {**both(snout), **ears, **tail})


RAINBOW_EGG = {"r1": "#FF5E5E", "r2": "#FFA63D", "r3": "#FFE45C", "r4": "#6BE06B", "r5": "#4DA8FF", "r6": "#A66BFF"}


def crest(height, width, role, start=-6, end=9, lowest=9):
    # Crinière en brosse sur la ligne du milieu, de l'avant (j = start) à l'arrière ; `role(n)` : couleur du rang n
    out = {}
    for j in range(start, end + 1):
        tops = [c[2] for c in solid() if c[0] == 0 and c[1] == j]
        top = max(tops) if tops else lowest
        for i in range(-width, width):
            for k in range(max(0, top - 2), top + 1 + height):
                out[(i, j, k)] = role(j - start)
    return out


def pony():
    # Poney : robe crème, brosse arc-en-ciel du front au dos, petite queue assortie, sabots sombres
    def paint(angle, h, i, j, k):
        return "hoof" if h < 0.1 else "muzzle" if oval(angle, h, 38, 0.36, 0.2) else "shade" if abs(angle) > 150 and h < 0.3 else "coat"

    mane = crest(3, 2, lambda n: f"r{min(6, 1 + n // 3)}", -5, 8, 12)
    tail = blocks(*((f"r{n + 1}", (-2, 1), (8, 10 - (n == 5)), (9 - n, 9 - n)) for n in range(6)))
    ears = both(sprite(["c..", "cc.", "ccc", "ccc"], 4, 20, (-2, -1), {"c": "coat"}))
    return egg("Pony", {"coat": "#FFF1DC", "shade": "#F2DCBC", "muzzle": "#E2B98A", "hoof": "#5A4038", **RAINBOW_EGG}, paint, {**mane, **tail, **ears})


EGGS = {"Chick": chick, "Bunny": bunny, "Frog": frog, "Sheep": sheep, "Pig": pig, "Fox": fox, "Pony": pony, "GladeStag": glade_stag}
