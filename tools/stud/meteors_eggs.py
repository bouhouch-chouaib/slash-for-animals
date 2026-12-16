# Œufs de l'événement « Pluie de météores » (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def meteor_pangolin():
    # Pangolin météore : lui roulé en boule, presque un vrai météore. Écailles de roche violette en rangs décalés, la
    # braise entre elles ; devant, sa tête en pointe couchée sur son ventre sable ; un éclat de queue derrière
    face = decal(mirror([  # noqa: F821
        "ddd.",
        "skws",
        "skks",
        "ssss",
        "sss.",
        "ss..",
    ]), -4, 13, {"d": "scaleDark", "s": "skin", "k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 30 and k <= 8:
            return "skin"
        if k % 4 == 0:
            return "glow"
        column = int((angle + 360 + (15 if (k // 4) % 2 else 0)) // 30)
        return ("scale", "scaleLight", "scaleDark")[(column + k // 4) % 3]

    # Le bas de chaque écaille dépasse d'une brique
    def scale_(angle, h):
        k = int(h * LAYERS)  # noqa: F821
        return abs(angle) > 44 and 4 < k < 18 and k % 4 in (1, 2) and int((angle + 360 + (15 if (k // 4) % 2 else 0)) % 30) > 5

    plates = bump(scale_, lambda angle, h: ("scale", "scaleLight", "scaleDark")[(int((angle + 360 + (15 if (int(h * LAYERS) // 4) % 2 else 0)) // 30) + int(h * LAYERS) // 4) % 3])  # noqa: F821
    nose = stamp(["nn"], -1, 9, {"n": "nose"}, depth=2)  # noqa: F821
    tail = blocks(("scale", (-2, 1), (8, 9), (2, 4)), ("scaleLight", (-1, 0), (10, 11), (2, 3)), ("glow", (-1, 0), (12, 12), (2, 2)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "scale": "#5A4182", "scaleLight": "#7C5EAB", "scaleDark": "#3C2A5C", "skin": "#E2B98A", "nose": "#3A2230",
        "glow": "#FF7A2E", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("MeteorPangolin", colors, paint, {**plates, **nose, **tail})  # noqa: F821


def comet_anteater():
    # Tamanoir-comète : lui roulé en boule, prune à bande crème. Devant, son long museau qui descend, ses yeux turquoise
    # froncés ; sa queue de comète fait le tour de l'œuf et se dresse derrière en traînées turquoise, blanches et roses
    face = decal(mirror([  # noqa: F821
        ".bbb",
        ".ggb",
        "l...",
        "l...",
    ]), -4, 15, {"b": "coatDark", "g": "glow", "l": "coatLight"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        along = wrap(angle, h, 178, 24, 0.5, 0.12, 0.13)  # noqa: F821
        if along is not None:
            return "comet" if along < 0.5 else ("cometLight" if along < 0.85 else "white")
        if 1.2 < (abs(angle) - 30) / 12 + (k - 4) / 5 < 2.4 and k > 4:
            return "cream"
        return "coatDark" if k <= 3 else "coat"

    snout = {}
    for k in range(6, 13):
        j = front(0, k)  # noqa: F821
        for i in (-1, 0):
            for d in range(1, 3):
                snout[(i, j - d, k)] = "ink" if k == 6 else "coatLight"
    plume = blocks(  # noqa: F821
        ("comet", (-1, 0), (3, 5), (18, 22)), ("cometLight", (-1, 0), (4, 6), (23, 25)), ("white", (-1, 0), (6, 6), (26, 27)),
        ("comet", (-4, -3), (4, 5), (16, 21)), ("pink", (-5, -4), (5, 6), (22, 24)),
        ("comet", (2, 3), (4, 5), (16, 21)), ("pink", (3, 4), (5, 6), (22, 24)),
    )
    ears = both(blocks(("coatDark", (4, 5), (-2, -1), (18, 19))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "coat": "#4A3350", "coatDark": "#33223A", "coatLight": "#8A6A86", "cream": "#FFE9C9", "comet": "#22B8C8",
        "cometLight": "#8FF2EE", "pink": "#FF8AC2", "glow": "#2CF2E2", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("CometAnteater", colors, paint, {**snout, **plume, **ears})  # noqa: F821


EGGS.update({"MeteorPangolin": meteor_pangolin, "CometAnteater": comet_anteater})  # noqa: F821
