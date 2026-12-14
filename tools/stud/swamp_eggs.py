# Œufs du Marais (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def lily_snail():
    # Escargot nénuphar : l'œuf est sa coquille, une feuille de nénuphar verte roulée ; sur chaque flanc une
    # spirale peinte et l'encoche en V ; devant, son visage sable qui dépasse en bas
    # (joues roses, sourire), deux yeux sur tiges en haut, une fleur de lotus rose au sommet, la tige de la
    # feuille qui boucle derrière
    side_y, side_z = 1.0, 9.0  # centre de la spirale sur les flancs (rang j, couche k)

    def flank(angle, h):
        # Place sur le flanc : (avant-arrière, hauteur) en briques depuis le centre de la spirale ; None hors des flancs
        if not 48 < abs(angle) < 132 or not 0 < h < 0.97:
            return None
        t = math.radians(angle)
        return -math.cos(t) * radius(h) - side_y, h * LAYERS - side_z  # noqa: F821

    smile = decal(mirror(["..k", "kk."]), -3, 5, {"k": "ink"})  # noqa: F821

    def paint(angle, h, i, j, k):
        if h < 0.1:
            return "skin"
        hit = seen(smile, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(angle, h, 30, 0.3, 0.17):  # noqa: F821
            return "blush" if oval(abs(angle) - 19, h, 6, 0.3, 0.04) else "skin"  # noqa: F821
        if curl(angle, h):
            return "leafDark"
        at = flank(angle, h)
        if at:
            u, v = at
            d = math.hypot(u, v)
            phi = math.degrees(math.atan2(v, u)) % 360
            if d > 4.2 and abs(phi - 250) < 9:
                return "leafDark"  # encoche
        return "leaf"

    def curl(angle, h):
        # Spirale : un tour et demi du centre du flanc vers l'extérieur
        at = flank(angle, h)
        if not at:
            return False
        u, v = at
        d = math.hypot(u, v)
        phi = math.atan2(v, u)
        for turn in range(2):
            target = 0.8 + (((phi - math.radians(80)) % (2 * math.pi)) + turn * 2 * math.pi) / (3 * math.pi) * 3.4
            if target <= 4.6 and abs(d - target) < 0.6:
                return True
        return d < 0.9

    # Yeux sur tiges, en haut devant, qui regardent devant
    eyes = both({  # noqa: F821
        **blocks(("skin", (3, 3), (-5, -4), (16, 19))),  # noqa: F821
        **ball((3.5, -5.0, 21.0), 1.9, "skinLight"),  # noqa: F821
        **blocks(("ink", (3, 4), (-7, -7), (20, 21)), ("skinLight", (3, 3), (-8, -8), (21, 21))),  # noqa: F821
    })
    # Fleur de lotus au sommet : six grands pétales qui s'ouvrent vers l'extérieur en montant (pointe claire),
    # trois plus petits et plus droits au milieu, cœur jaune
    flower = {}
    for ring, (count, off, path) in enumerate(((6, 30, ((1.6, 19), (2.4, 20), (3.1, 21), (3.6, 22))), (3, 0, ((0.9, 20), (1.3, 21), (1.6, 22))))):
        for n in range(count):
            t = math.radians(n * 360 / count + off)
            dx, dy = math.sin(t), -math.cos(t)
            for m, (r, k) in enumerate(path):
                role = "petalTip" if m == len(path) - 1 or ring else "petal"
                for w in (-0.6, 0.6):
                    x, y = dx * r - dy * w, 1.0 + dy * r + dx * w
                    flower[(math.floor(x), math.floor(y), k)] = role
    flower.update(ball((0, 1.0, 20.0), 1.3, "heart"))  # noqa: F821
    # Tige de la feuille qui boucle derrière
    stem = blocks(("leafDark", (-1, 0), (9, 10), (8, 12)), ("leafDark", (-1, 0), (11, 11), (11, 14)), ("leafDark", (-1, 0), (9, 10), (14, 15)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans) : bord, encoche et tige en vert foncé
        "leaf": "#5DAE4C", "leafDark": "#2F7232",
        "skin": "#E9C9A1", "skinLight": "#F7E2C4", "blush": "#FF9DB0", "ink": "#0B0E1A",
        "petal": "#FF8CBF", "petalTip": "#FFC6DF", "heart": "#FFE15A",
    }
    return egg("LilySnail", colors, paint, {**eyes, **flower, **stem})  # noqa: F821


EGGS.update({"LilySnail": lily_snail})  # noqa: F821
