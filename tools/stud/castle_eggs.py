# Œufs du Château (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def mimic():
    # Mimique : l'œuf est le petit coffre lui-même. En haut le couvercle rouge cerise, deux gros yeux ronds et le
    # moraillon doré, puis le bord doré ; la gueule sombre entrouverte à petites dents carrées, le rubis qui brille et
    # la langue rose qui pend ; en bas la caisse et sa serrure dorée. Deux bandes dorées de chaque côté, quelques pièces
    # d'or sur le dessus, le collier de perles sur le flanc gauche, quatre pieds-boules dorés
    face = decal([  # noqa: F821
        ".kkk..kkk.",
        ".wkk..wkk.",
        ".kkk..kkk.",
        "....yy....",
        "....yy....",
        "..........",
        "kwkwkkwkwk",
        "kkrkkkppkk",
        "......pp..",
        "...yyyy...",
        "...ykky...",
        "...yyyy...",
    ], -5, 16, {"k": "ink", "w": "white", "y": "gold", "p": "tongue", "r": "ruby"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Bandes dorées verticales, de chaque côté
        if k <= 16 and (56 <= a <= 68 or 112 <= a <= 124):
            return "gold"
        # Bord doré du couvercle, gueule sombre dessous
        if k == 11:
            return "gold"
        if k == 10:
            return "ink"
        if k >= 18:
            return "woodShade"
        if k <= 1:
            return "woodDark"
        return "wood"

    coins = blocks(  # noqa: F821
        ("gold", (-1, 1), (-1, 1), (20, 20)),
        ("gold", (0, 0), (0, 0), (21, 21)),
        ("gold", (2, 3), (1, 2), (20, 20)),
        ("gold", (-3, -2), (2, 2), (19, 19)),
    )
    pearls = blocks(*(("pearl", (7, 7), (y, y), (z, z)) for y, z in ((-3, 10), (-2, 9), (-1, 8), (0, 8), (1, 8), (2, 9), (3, 10))))  # noqa: F821
    feet = both(blocks(("gold", (3, 5), (-5, -3), (0, 0)), ("gold", (3, 5), (3, 5), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "wood": "#D2343E", "woodShade": "#B02834", "woodDark": "#7E1E28", "gold": "#FFC83A", "ink": "#2A1420",
        "white": "#FFFFFF", "tongue": "#FF8FB2", "ruby": "#FF2E5A", "pearl": "#F7F2FF",
    }
    return egg("Mimic", colors, paint, {**coins, **pearls, **feet})  # noqa: F821


EGGS.update({  # noqa: F821
    "Mimic": mimic,
})
