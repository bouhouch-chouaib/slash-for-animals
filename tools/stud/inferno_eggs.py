# Œufs de l'Enfer (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def marshmallow_imp():
    # Diablotin à la guimauve : lui roulé en boule, violet. Devant, ses grands yeux, son nez, ses joues roses et son
    # sourire en coin avec un croc ; en bas, son ventre lilas ; en haut, ses petites cornes crème ; sur les côtés, ses
    # petites ailes de chauve-souris ; derrière, sa queue au bout en flèche vert acide
    face = decal([  # noqa: F821
        "..kw..kw..",
        "..kk..kk..",
        ".b..ss..b.",
        "..k....k..",
        "...kkkk...",
        ".....w....",
    ], -5, 15, {"k": "ink", "w": "white", "b": "blush", "s": "skinDark"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 40 and 2 <= k <= 8:
            return "skinLight"
        if k <= 1:
            return "skinDark"
        if (i * 7 + j * 13 + k * 5) % 31 == 0:
            return "skinDark"
        return "skin"

    horns = both(blocks(("horn", (2, 3), (-1, 0), (18, 19)), ("horn", (3, 3), (-1, -1), (20, 21))))  # noqa: F821
    wings = both(blocks(("wing", (7, 8), (2, 5), (10, 13)), ("skinDark", (7, 8), (2, 5), (14, 14))))  # noqa: F821
    tail = blocks(  # noqa: F821
        ("skin", (-1, 0), (8, 8), (4, 6)), ("skin", (-1, 0), (9, 9), (6, 8)), ("fork", (-1, 0), (9, 10), (9, 10)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#7B3FC4", "skinLight": "#B58AE8", "skinDark": "#55278F", "wing": "#9A5BD6", "horn": "#F2E2C0",
        "blush": "#FF8FB8", "fork": "#7CE83A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("MarshmallowImp", colors, paint, {**horns, **wings, **tail})  # noqa: F821


def will_o_wisp():
    # Feu follet : lui roulé en boule, flamme bleu-turquoise, plus foncée en bas et plus claire en haut, où ses langues
    # de flamme montent en dents. Devant, son cœur blanc avec ses grands yeux noirs, ses joues roses et sa petite bouche ;
    # en haut, ses trois pointes de flamme, le bout en lumière cyan
    face = decal([  # noqa: F821
        "cccccc",
        "ckccck",
        "ckccck",
        "pccccp",
        "cckkcc",
        "cccccc",
    ], -3, 12, {"c": "core", "k": "ink", "p": "blush"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        tongue = int((angle + 180) / 30) % 2
        if k >= 14:
            return "flameLight" if tongue or k >= 16 else "flame"
        if k >= 11 and tongue:
            return "flameLight"
        if k <= 3:
            return "flameDeep"
        if k <= 5 and not tongue:
            return "flameDeep"
        return "flame"

    tips = blocks(("flameLight", (-1, 0), (-1, 0), (18, 20)), ("glow", (-1, 0), (-1, 0), (21, 22)))  # noqa: F821
    sides = both(blocks(("flameLight", (6, 7), (-1, 0), (12, 15)), ("flameLight", (7, 7), (-1, -1), (16, 16)), ("glow", (7, 7), (-1, -1), (17, 17))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "flame": "#2FB8E8", "flameLight": "#7FE0FF", "flameDeep": "#1A7FC4", "core": "#E4FAFF", "blush": "#FF9DD0",
        "glow": "#5FE8FF", "ink": "#0B0E1A",
    }
    return egg("WillOWisp", colors, paint, {**tips, **sides})  # noqa: F821


EGGS.update({"MarshmallowImp": marshmallow_imp, "WillOWisp": will_o_wisp})  # noqa: F821
