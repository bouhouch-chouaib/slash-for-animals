# Œufs des Ruines antiques (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def mandrake():
    # Mandragore : l'œuf est la racine beige rosé qui crie, yeux plissés en « > < », grande bouche ouverte, joues
    # roses ; runes dorées lumineuses sur les flancs et dans le dos, rides de racine ; deux bras-radicelles levés,
    # deux petits pieds-racines ; grosse touffe de feuilles sur le dessus avec la fleur de jade lumineuse au milieu
    face = decal([  # noqa: F821
        "kk......kk",
        "..k....k..",
        "kk......kk",
        "..........",
        "pp.mmmm.pp",
        "...mmmm...",
        "...mttm...",
        "....mm....",
    ], -5, 13, {"k": "ink", "m": "mouth", "t": "tongue", "p": "blush"})
    # Rune d'un flanc, vue de côté (colonnes = angle de 72° à 108°, lignes = hauteur de haut en bas)
    side_rune = ["..r..r..", ".r..r...", "r..rr...", ".r..r...", "..r..r.."]
    back_rune = ["rrrrr", "r...r", "r.r.r", "r.rrr", "r...."]

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if 72 <= a < 108 and 0.36 <= h < 0.61:
            row, col = int((0.61 - h) / 0.05), int((a - 72) / 4.5)
            if side_rune[min(row, 4)][min(col, 7)] == "r":
                return "rune"
        if a >= 160 and 0.38 <= h < 0.63:
            row, col = int((0.63 - h) / 0.05), int((angle % 360 - 160) / 8)
            if 0 <= col < 5 and back_rune[min(row, 4)][col] == "r":
                return "rune"
        if k in (4, 15) and a > 40:
            return "skinDark"
        return "skin"

    # Touffe de feuilles : une couronne autour du sommet, des feuilles qui partent en étoile et retombent au bout
    tuft = blocks(("leafDark", (-2, 1), (-2, 1), (19, 20)), ("leaf", (-1, 0), (-1, 0), (21, 22)))  # noqa: F821
    for n in range(7):
        a = math.radians(n * 360 / 7 + 13)
        c, s = math.cos(a), math.sin(a)
        role = "leaf"
        for step, (r, k) in enumerate(((2, 20), (3, 21), (4, 21), (5, 21), (6, 20), (7, 19))):
            for w in (-1.2, -0.4, 0.4, 1.2):
                if abs(w) > 1 and step in (0, 5):
                    continue  # la feuille s'affine à la base et au bout
                i, j = int(math.floor(c * r - s * w)), int(math.floor(s * r + c * w))
                tuft[(i, j, k)] = "leafDark" if abs(w) < 0.5 and step < 4 else role
    # Fleur de jade lumineuse au milieu, sur sa tige : coupe ouverte vers le haut
    tuft.update(blocks(("leafDark", (-1, 0), (-1, 0), (23, 24)), ("jade", (-1, 0), (-1, 0), (25, 25)), ("jade", (-2, 1), (-2, 1), (26, 26))))  # noqa: F821
    for i, j in ((-2, -2), (1, -2), (-2, 1), (1, 1)):
        tuft[(i, j, 27)] = "jade"  # pointes des pétales
    # Bras-radicelles levés sur les flancs, doigts écartés
    arms = both(blocks(("skin", (9, 9), (-1, 0), (9, 10)), ("skin", (10, 10), (-1, 0), (11, 12)), ("skinDark", (10, 11), (-1, 0), (13, 13)), ("skinDark", (11, 11), (-1, 0), (14, 14))))  # noqa: F821
    feet = both(blocks(("skinDark", (1, 3), (-4, -1), (0, 0)), ("skinDark", (2, 3), (-5, -5), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#EBC2A8", "skinDark": "#D49E86", "blush": "#FF8FA3", "ink": "#0B0E1A", "mouth": "#6B2335",
        "tongue": "#FF7A8A", "leaf": "#5FCB4A", "leafDark": "#3E9A3A", "rune": "#FFC93A", "jade": "#5CF2C8",
    }
    return egg("Mandrake", colors, paint, {**tuft, **arms, **feet})  # noqa: F821


EGGS.update({  # noqa: F821
    "Mandrake": mandrake,
})
