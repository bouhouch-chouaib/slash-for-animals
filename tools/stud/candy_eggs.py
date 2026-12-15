# Œufs du Royaume des bonbons (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def gingerbread_man():
    # Bonhomme de pain d'épices : le biscuit roulé en boule. Pâte caramel, une bande plus cuite qui fait le tour sur les
    # côtés comme le bord du biscuit ; en haut, le visage en glaçage menthe (sourcils narquois, sourire en coin) et un
    # zigzag de glaçage ; devant, trois boutons en sucre d'orge rouge cerise ; deux bras ronds sur les côtés
    face = decal([  # noqa: F821
        "........mmm.",
        ".mmm........",
        "..kw....kw..",
        "..kk....kk..",
        ".p........p.",
        ".m.......mm.",
        "..mm...mm...",
        "....mmm.....",
    ], -6, 17, {"m": "icing", "k": "ink", "w": "white", "p": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Zigzag de glaçage autour du haut
        step = int((angle + 360) / 9) % 2
        if (k == 18 and step) or (k == 19 and not step):
            return "icing"
        if 72 < abs(angle) < 108:
            return "edge"
        return "cookie"

    buttons = {}
    for top in (8, 5, 2):
        buttons.update(stamp(["wg", "gw"], -1, top, {"g": "glow", "w": "white"}))  # noqa: F821
    arms = both({**ball((8.9, -0.5, 8.0), 1.8, "cookie"), **ball((9.6, -0.9, 7.6), 1.1, "edge")})  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "cookie": "#D08A45", "edge": "#A8632C", "icing": "#8CF5D2", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF8FA8",
        "glow": "#FF2E4A",
    }
    return egg("GingerbreadMan", colors, paint, {**arms, **buttons})  # noqa: F821


def wobbly_jelly():
    # Gelée tremblotante : la gelée démoulée en boule. Côtes du moule tout autour (menthe et menthe foncé), deux rebords
    # clairs entre les étages, reflets à sa gauche ; devant, les deux yeux et la cerise lumineuse dans son ventre clair ;
    # en haut, la chantilly en spirale
    face = decal([  # noqa: F821
        "..kw....kw..",
        "..kk....kk..",
        ".p...kk...p.",
    ], -6, 11, {"k": "ink", "w": "white", "p": "blush"})
    window = decal([  # noqa: F821
        ".cccc.",
        "cccccc",
        "cccccc",
        "cccccc",
        ".cccc.",
    ], -3, 7, {"c": "core"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k) or seen(window, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17:
            return "cream"
        if k in (6, 12):
            return "core"
        if 25 < angle < 60 and 8 <= k <= 15 and k != 12:
            return "shine"
        return "jellyShade" if int((angle + 360) / 22.5) % 2 else "jelly"

    cherry = stamp([".gg.", "gggg", "gggg", ".gg."], -2, 6, {"g": "glow"})  # noqa: F821
    stem = stamp(["..s", ".s."], 0, 8, {"s": "stem"})  # noqa: F821
    swirl = {cell: ("jellyShade" if (cell[0] + cell[1] + cell[2]) % 4 == 0 else "cream") for cell in ball((-0.5, -0.5, 19.6), 2.6, "cream", squash=0.8)}  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jelly": "#3FD9A0", "jellyShade": "#27B886", "core": "#A6F5D6", "shine": "#E4FFF4", "cream": "#FFF8F0", "glow": "#FF2468",
        "stem": "#4E8A2A", "ink": "#0B0E1A", "white": "#FFFFFF", "blush": "#FF8FA8",
    }
    return egg("WobblyJelly", colors, paint, {**swirl, **cherry, **stem})  # noqa: F821


EGGS.update({"GingerbreadMan": gingerbread_man, "WobblyJelly": wobbly_jelly})  # noqa: F821
