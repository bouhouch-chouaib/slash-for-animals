# Œufs du Volcan (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.

import math


def salamander():
    # Salamandre de feu : l'œuf est la salamandre roulée en boule, violet très sombre : gros yeux et sourire devant,
    # ventre de braise, taches de lave jaunes qui coulent, crête de flammes du sommet au dos, queue annelée qui
    # revient sur le flanc
    face = decal(mirror([  # noqa: F821
        "..cccc",
        "..ckkc",
        "..ckkc",
        "..ckkc",
        "......",
        "..c...",
        "cc....",
    ]), -6, 14, {"k": "ink", "c": "toe"})  # noqa: F821
    face.update({(-5, 13): "white", (3, 13): "white"})  # reflets, du même côté sur les deux yeux
    # Sourcils de lave
    face.update(decal(mirror(["..yyyy", "..yyyy"]), -6, 16, {"y": "spot"}))  # noqa: F821
    drips = ((44, 0.66, 3), (66, 0.5, 2), (96, 0.7, 4), (128, 0.5, 3), (158, 0.66, 2))

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if oval(abs(angle) - 36, h, 7, 0.45, 0.045):  # noqa: F821
            return "blush"
        side = angle + (9 if angle < 0 else 0)
        for a, top, long in drips:
            if oval(abs(side) - a, h, 9.5, top, 0.07) or (abs(abs(side) - a) < 3.6 and top - long * 0.052 < h < top):  # noqa: F821
                return "spot"
        return "belly" if oval(angle, h, 46, 0.08, 0.19) else "skin"  # noqa: F821

    # Crête de flammes, dans l'axe : pieds rouges, pointes claires
    crest = profile([  # noqa: F821
        "..l..........",
        "..ll....l....",
        ".fll....ll...",
        ".fff...fll...",
        "ffff..ffff.l.",
        "fffffffffffll",
        ".ffffffffffff",
        "...fffffffff.",
        ".....fffffff.",
        ".......ffffl.",
        "........ffll.",
        "........fff..",
    ], -2, 23, (-1, 0), {"f": "flame", "l": "flameLight"})
    # Queue annelée : sort de derrière et passe sur son flanc gauche
    tail = bump(  # noqa: F821
        lambda a, h: wrap(a, h, 185, 60, 0.18, 0.27, 0.12) is not None,  # noqa: F821
        lambda a, h: "spot" if int((a % 360) / 11) % 3 == 0 else "skin",
    )
    colors = {
        "skin": "#4A3F66", "belly": "#FF9A3D", "toe": "#FFB65C", "blush": "#FF6A4D", "flame": "#FF4F1F", "flameLight": "#FF9A1F",
        "spot": "#FFC814", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("FireSalamander", colors, paint, {**thick(tail), **crest})  # noqa: F821


EGGS = {
    "FireSalamander": salamander,
}
