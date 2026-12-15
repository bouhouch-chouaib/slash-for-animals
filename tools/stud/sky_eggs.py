# Œufs des Cimes célestes (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def wolpertinger():
    # Wolpertinger : l'œuf est le lièvre roulé en boule : gros yeux, museau crème et deux crocs, jabot crème en pointes,
    # ses petites ailes sarcelle plaquées sur les flancs, oreilles ouvertes, bois à la pointe de cristal
    face = decal(mirror([  # noqa: F821
        "..ccc.",
        "......",
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "..kkk.",
        "cc...b",
        "ccc.bb",
        "kkc...",
        ".w....",
        ".w....",
    ]), -6, 16, {"k": "ink", "c": "cream", "b": "inner", "w": "white"})  # noqa: F821
    face.update({(-5, 13): "white", (2, 13): "white"})  # reflets, du même côté sur les deux yeux

    def wing(angle, h):
        # Trois rangs de plumes sur le flanc, plus longues vers l'arrière ; None en dehors de l'aile
        a = abs(angle)
        if not 52 < a < 138:
            return None
        low = 0.17 + 0.10 * abs(math.sin(math.radians((a - 52) * 5.3))) + 0.10 * (138 - a) / 86
        top = 0.56 - 0.12 * ((a - 95) / 43) ** 2
        if not low < h < top:
            return None
        return "cream" if h < low + 0.07 else "deep" if h > top - 0.09 else "teal"

    def paint(angle, h, i, j, k):
        a = abs(angle)
        if a < 46 and h < 0.31 - 0.08 * abs(math.sin(math.radians(angle * 4.2))):
            return "cream"
        if a > 128 and 0.5 < h < 0.9 and (int(angle // 15) + k) % 4 == 0:
            return "light"
        if h < 0.06 or (a > 140 and h < 0.95):
            return "dark"
        return seen(face, i, j, k) or ("dark" if h > 0.93 else "coat")  # noqa: F821

    wings = bump(lambda a, h: wing(a, h) is not None, wing)  # noqa: F821
    # Jabot : mèches en relief sous le menton
    ruff = bump(lambda a, h: abs(a) < 34 and 0.14 + 0.06 * abs(math.sin(math.radians(a * 5))) < h < 0.26, lambda a, h: "cream")  # noqa: F821
    crown = blocks(  # noqa: F821
        # Bois : le merrain s'ouvre, un andouiller vers le dedans ; pointes de cristal
        ("horn", (2, 3), (-2, -1), (18, 20)), ("horn", (3, 4), (-2, -1), (21, 22)), ("horn", (5, 6), (-2, -1), (22, 24)),
        ("glow", (6, 6), (-2, -1), (25, 27)), ("horn", (2, 2), (-2, -1), (21, 23)), ("glow", (2, 2), (-2, -1), (24, 25)),
        # Oreilles ouvertes sur les côtés
        ("coat", (6, 8), (0, 1), (15, 17)), ("coat", (8, 10), (0, 1), (16, 19)), ("dark", (11, 12), (0, 1), (18, 20)), ("dark", (13, 13), (0, 1), (20, 21)),
        ("inner", (8, 10), (-1, -1), (17, 18)),
    )
    y = front(0, 9)  # noqa: F821
    nose = blocks(("cream", (0, 1), (y - 1, y - 1), (9, 9)), ("ink", (0, 1), (y - 1, y - 1), (8, 8)), ("inner", (0, 0), (y - 2, y - 1), (10, 10)), ("white", (1, 1), (y - 1, y - 1), (6, 7)))  # noqa: F821
    tail = ball((0, 8.6, 5), 2.6, "cream")  # noqa: F821
    colors = {
        "coat": "#D98545", "light": "#F2AE6C", "dark": "#A85C33", "cream": "#FFF0D6", "inner": "#FF9E8C", "horn": "#7A4A3A", "deep": "#1F6F86", "teal": "#2FA6A8",
        "glow": "#4FD2FF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Wolpertinger", colors, paint, {**wings, **ruff, **tail, **both({**crown, **nose})})  # noqa: F821


def alicanto():
    # Alicanto : l'œuf bleu nuit qui a avalé de l'or : grands yeux cerclés d'or comme des lunettes, petit bec, ventre en losanges
    # d'or où luisent quelques pépites, ailes pliées à bout de cuivre, huppe à pointes de lumière, éventail de plumes peint dans le dos
    face = decal(mirror([  # noqa: F821
        "..ddd.",
        ".ggggg",
        ".gkkkg",
        ".gkkkg",
        ".gkkkg",
        ".gkkkg",
        ".ggggg",
        "....pp",
    ]), -6, 16, {"k": "ink", "g": "gold", "d": "dark", "p": "blush"})  # noqa: F821
    face.update({(-5, 14): "white", (2, 14): "white"})  # reflets, du même côté sur les deux yeux

    def belly(angle, h):
        # Ventre d'or en ovale, bord festonné ; losanges plus clairs et quelques pépites qui luisent
        a = abs(angle)
        top = 0.46 - 0.16 * (a / 58) ** 2 + 0.025 * math.cos(math.radians(angle * 9))
        return a < 58 and 0.08 < h < top

    def wing(angle, h):
        # Aile pliée sur le flanc : couverture claire, rémiges bleu nuit à bout de cuivre vers l'arrière
        a = abs(angle)
        if not 62 < a < 140:
            return None
        top = 0.6 - 0.1 * ((a - 80) / 60) ** 2
        low = 0.24 + 0.16 * (a - 62) / 78 + 0.05 * abs(math.sin(math.radians(a * 6)))
        if not low < h < top:
            return None
        if a > 124:
            return "metal"
        return "light" if h > top - 0.1 else "navy"

    def fan(angle, h):
        # Éventail peint dans le dos : plumes en rayons depuis le bas, bout de cuivre festonné, un œil d'or par plume
        side = (180 - abs(angle)) * (1 if angle >= 0 else -1)
        x, y = side / 62, (h - 0.08) / 0.86
        rr, ray = math.hypot(x, y), math.degrees(math.atan2(x, y))
        if y <= 0 or rr > 1.0 or abs(ray) > 72:
            return None
        n = round(ray / 18)
        edge = abs(ray - n * 18) > 7.5
        if rr > 0.8 + 0.06 * math.cos(math.radians((ray - n * 18) * 10)):
            return "metal"
        if 0.56 < rr < 0.7 and not edge:
            return "gold"
        return "dark" if edge else "light" if n % 2 else "navy"

    def paint(angle, h, i, j, k):
        if belly(angle, h):
            if (i * 7 + k * 5) % 29 == 0:
                return "glow"
            return "pale" if (i + k) % 4 == 0 or (i - k) % 4 == 0 else "gold"
        if h < 0.06:
            return "dark"
        tail = fan(angle, h)
        if tail:
            return tail
        return seen(face, i, j, k) or ("dark" if h > 0.9 else "navy")  # noqa: F821

    wings = bump(lambda a, h: wing(a, h) is not None, wing)  # noqa: F821
    crown = blocks(  # noqa: F821
        # Huppe : une plume droite au milieu, une de chaque côté qui s'écarte ; pointes qui luisent
        ("light", (0, 0), (-1, 0), (20, 23)), ("glow", (0, 0), (-1, 0), (24, 25)),
        ("light", (2, 2), (-1, 0), (19, 21)), ("light", (3, 3), (-1, 0), (22, 22)), ("glow", (3, 4), (-1, 0), (23, 23)),
    )
    y = front(0, 10)  # noqa: F821
    beak = blocks(("beak", (0, 0), (y - 2, y - 1), (9, 10)), ("beak", (0, 0), (y - 3, y - 3), (9, 9)))  # noqa: F821
    colors = {
        "navy": "#2C3F92", "light": "#4A63C4", "dark": "#1F2C6A", "gold": "#F5B73A", "pale": "#FFE08A", "metal": "#E39A3B",
        "beak": "#C97A2E", "blush": "#FF8FA6", "glow": "#FFC23A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("Alicanto", colors, paint, {**wings, **both({**crown, **beak})})  # noqa: F821


EGGS = {
    "Alicanto": alicanto,
    "Wolpertinger": wolpertinger,
}
