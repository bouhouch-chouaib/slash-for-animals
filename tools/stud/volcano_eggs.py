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


def armadillo():
    # Tatou de basalte : l'œuf est le tatou roulé en boule : casque et dos en plaques de basalte, lave dans les joints ;
    # devant, sa frimousse qui dépasse, long museau pâle ; deux oreilles dressées ; queue annelée sur le flanc
    face = decal(mirror([  # noqa: F821
        "...kk.",
        "...kk.",
        "...kk.",
        "......",
        "...bb.",
    ]), -6, 12, {"k": "ink", "b": "blush"})  # noqa: F821
    face.update({(-5, 12): "white", (3, 12): "white"})  # reflets, du même côté sur les deux yeux

    def mask(angle, h):
        # Le visage : un ovale devant, sous le casque
        return oval(angle, h, 54, 0.42, 0.33)  # noqa: F821

    def plate(angle, h):
        # Plaques en quinconce : None dans un joint
        row = int(h * 7.2)
        wide = 36 if row < 5 else 60
        at = (angle + 360 + (wide / 2 if row % 2 else 0)) % wide
        joint = 90 / max(3.0, radius(min(h, 0.97)))  # noqa: F821
        if at < joint * 0.62 or (h * 7.2) % 1 < 0.16:
            return None
        return ("basalt", "light", "dark")[(row * 2 + int((angle + 360) / wide)) % 3]

    def paint(angle, h, i, j, k):
        if mask(angle, h):
            return seen(face, i, j, k) or ("pale" if oval(angle, h, 26, 0.16, 0.12) else "skin")  # noqa: F821
        return "lava"

    # Carapace : une épaisseur de plaques partout sauf devant, la lave reste au fond des joints
    shell_ = bump(lambda a, h: not mask(a, h) and h > 0.1 and plate(a, h) is not None, plate)  # noqa: F821
    # Museau : il sort du milieu du visage
    y = front(0, 8)  # noqa: F821
    snout = blocks(("skin", (0, 1), (y - 2, y), (7, 10)), ("skin", (2, 2), (y - 1, y), (7, 9)), ("pale", (0, 1), (y - 4, y - 3), (7, 8)), ("nose", (0, 0), (y - 5, y - 5), (8, 8)))  # noqa: F821
    # Oreilles, derrière le casque
    ears = blocks(("skin", (2, 4), (-2, -1), (19, 20)), ("skin", (3, 5), (-2, -1), (21, 22)), ("skin", (4, 5), (-2, -1), (23, 23)), ("nose", (4, 4), (-3, -3), (20, 22)))  # noqa: F821
    # Queue annelée, sur son flanc gauche
    tail = bump(  # noqa: F821
        lambda a, h: wrap(a, h, 185, 66, 0.14, 0.2, 0.1) is not None,  # noqa: F821
        lambda a, h: "lava" if int((a % 360) / 8) % 3 == 0 else "light",
    )
    colors = {
        "basalt": "#6C6580", "light": "#8A839E", "dark": "#4B455C", "skin": "#EE9C8E", "pale": "#FFD3C2",
        "nose": "#C8506A", "blush": "#FF6F6F", "lava": "#FF7A1E", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("BasaltArmadillo", colors, paint, {**shell_, **thick(tail, 2), **both({**snout, **ears})})  # noqa: F821


EGGS = {
    "BasaltArmadillo": armadillo,
    "FireSalamander": salamander,
}
