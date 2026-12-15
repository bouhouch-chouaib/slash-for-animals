# Œufs du Royaume d'ombre (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def little_skeleton():
    # Petit squelette : l'œuf est son gros crâne ivoire, deux orbites rondes où brillent des yeux cyan, nez sombre,
    # grand sourire de dents carrées ; dessous, le sternum et les côtes. Sa cape violette aux bords en lambeaux couvre
    # le dos, col violet et fermoir devant ; un bras en os tend la lanterne à flamme cyan sur son flanc droit, la main
    # gauche dépasse de l'autre flanc, deux pieds en os devant
    face = decal([  # noqa: F821
        "..ssss..ssss..",
        ".ssggs..sggss.",
        ".ssggs..sggss.",
        "..ssss..ssss..",
        "..............",
        "......nn......",
        "..............",
        "...kkkkkkkk...",
        "...kwwkkwwk...",
        "...kwwkkwwk...",
    ], -7, 16, {"s": "socket", "g": "glow", "n": "socket", "k": "ink", "w": "white"})
    ribs = decal([  # noqa: F821
        ".sss..sss.",
        "..........",
        ".sss..sss.",
    ], -5, 4, {"s": "socket"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k) or seen(ribs, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Col violet autour du cou, fermoir devant
        if k == 6:
            return "metal" if a < 10 else "capeDark"
        # Cape dans le dos, de derrière le crâne jusqu'en bas, au bord en lambeaux
        edge = 1 + (1 if int((angle + 360) / 14) % 2 else 0)
        if a >= 100 and edge <= k <= 11:
            return "cape" if int((angle + 360) / 14) % 2 else "capeDark"
        if a >= 100 and k < edge:
            return "boneShade"
        # Fissure sur le haut du crâne, côté droit
        if -42 <= angle < -34 and 15 <= k <= 17 and (k + int(angle)) % 2 == 0:
            return "boneShade"
        return "bone"

    # Bras droit tendu sur le flanc, lanterne pendue au poing : chapeau, flamme cyan, socle
    lantern = blocks(  # noqa: F821
        ("bone", (-10, -9), (-1, 0), (8, 8)),
        ("bone", (-12, -11), (-1, 0), (8, 9)),
        ("metal", (-12, -11), (-1, 0), (7, 7)),
        ("metal", (-13, -10), (-2, 1), (6, 6)),
        ("glow", (-12, -11), (-1, 0), (4, 5)),
        ("metal", (-13, -13), (-2, -2), (4, 5)),
        ("metal", (-10, -10), (-2, -2), (4, 5)),
        ("metal", (-13, -10), (-2, 1), (3, 3)),
    )
    hand = blocks(("bone", (9, 9), (-2, 0), (3, 5)), ("bone", (10, 10), (-2, 0), (3, 3)))  # noqa: F821
    feet = both(blocks(("bone", (1, 3), (-6, -1), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "bone": "#FFF7E4", "boneShade": "#EADFC4", "white": "#FFFFFF", "ink": "#0B0E1A", "socket": "#1E1630",
        "glow": "#4FF2E0", "cape": "#6A3FA0", "capeDark": "#4A2A78", "metal": "#4A4560",
    }
    return egg("LittleSkeleton", colors, paint, {**lantern, **hand, **feet})  # noqa: F821


def sheet_ghost():
    # Fantôme en drap : l'œuf est son drap blanc tout rond, deux trous noirs pour les yeux avec un reflet cyan, petite
    # bouche ronde ; en bas l'ourlet ondulé dont les pointes brillent cyan. Une pièce violette cousue dans le dos à
    # gauche, une pince à linge en bois sur le haut ; un bras-pli tend la lanterne à flamme cyan sur son flanc droit,
    # l'autre bras-pli dépasse à gauche
    face = decal([  # noqa: F821
        "..hh....hh..",
        ".hhgh..hhgh.",
        ".hhhh..hhhh.",
        ".hhhh..hhhh.",
        "..hh....hh..",
        "............",
        ".....hh.....",
        ".....hh.....",
    ], -6, 12, {"h": "hole", "g": "shine"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        # Ourlet ondulé : une pointe sur deux brille au ras du sol
        wave = int((angle + 360) / 22.5) % 2
        if k <= 1 and wave:
            return "glow"
        if k == 0:
            return "sheetShade"
        if k <= 2 - wave:
            return "sheetShade"
        # Pièce violette cousue dans le dos à gauche, un point de couture à chaque coin
        if 118 <= angle <= 152 and 5 <= k <= 8:
            corner = (angle < 125 or angle > 145) and k in (5, 8)
            return "stitch" if corner else "patch"
        return "sheet"

    # Bras-pli droit tendu sur le flanc, lanterne pendue au bout : chapeau, flamme cyan, socle
    lantern = blocks(  # noqa: F821
        ("sheet", (-10, -9), (-1, 0), (8, 9)),
        ("sheet", (-12, -11), (-1, 0), (8, 8)),
        ("metal", (-12, -11), (-1, 0), (7, 7)),
        ("metal", (-13, -10), (-2, 1), (6, 6)),
        ("glow", (-12, -11), (-1, 0), (4, 5)),
        ("metal", (-13, -13), (-2, -2), (4, 5)),
        ("metal", (-10, -10), (-2, -2), (4, 5)),
        ("metal", (-13, -10), (-2, 1), (3, 3)),
    )
    arm = blocks(("sheet", (8, 9), (-1, 0), (8, 9)), ("sheet", (10, 10), (-1, 0), (7, 8)))  # noqa: F821
    # Pince à linge sur le haut : deux branches en bois, le ressort en métal
    peg = blocks(  # noqa: F821
        ("wood", (-1, 0), (0, 0), (20, 22)),
        ("metal", (-1, 0), (-1, 1), (21, 21)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "sheet": "#F7F5FF", "sheetShade": "#DCD8EE", "hole": "#120E1E", "shine": "#6FFFF0", "glow": "#4FF2E0",
        "patch": "#7A4FC0", "stitch": "#3A2A60", "wood": "#C9925A", "metal": "#4A4560",
    }
    return egg("SheetGhost", colors, paint, {**lantern, **arm, **peg})  # noqa: F821


EGGS.update({  # noqa: F821
    "LittleSkeleton": little_skeleton,
    "SheetGhost": sheet_ghost,
})
