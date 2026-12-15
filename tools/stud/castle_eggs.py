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

def yale():
    # Éale : une coquille bleu nuit, ventre bleu clair. Devant, la tête : gros yeux, museau clair en relief, truffe
    # sombre, joues roses et deux petites défenses ivoire. Au sommet, les deux longues cornes d'argent à bandes
    # sombres qui s'écartent en V, les oreilles qui pendent sur les côtés ; derrière, le pompon de la queue ; en bas,
    # quatre sabots d'argent
    face = decal(mirror([  # noqa: F821
        ".lllll",
        ".lkkkl",
        ".lkkkl",
        ".lkkkl",
        ".lkkkl",
        ".lllll",
        ".....b",
    ]), -6, 16, {"k": "ink", "l": "belly", "b": "blush"})  # noqa: F821
    face.update({(-5, 15): "white", (-4, 15): "white", (2, 15): "white", (3, 15): "white"})  # reflets, du même côté sur les deux yeux

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if (angle / 48) ** 2 + ((h - 0.28) / 0.2) ** 2 < 1:
            return "belly"
        return "coatShade" if k >= 17 else "coat"

    y = front(0, 9)  # noqa: F821
    head = both(blocks(  # noqa: F821
        # Museau en relief, truffe, défenses relevées
        ("belly", (0, 2), (y - 2, y), (8, 10)), ("nose", (0, 0), (y - 3, y - 3), (9, 10)), ("nose", (1, 1), (y - 3, y - 3), (10, 10)),
        ("tusk", (2, 2), (y - 3, y - 2), (7, 8)), ("tusk", (3, 3), (y - 3, y - 3), (8, 9)),
        # Cornes : elles montent en s'écartant et partent un peu vers l'arrière, bandes sombres une couche sur trois
        ("silver", (1, 2), (0, 1), (19, 20)), ("silverDark", (2, 3), (0, 1), (21, 21)), ("silver", (3, 4), (1, 2), (22, 23)),
        ("silverDark", (4, 5), (1, 2), (24, 24)), ("silver", (5, 6), (2, 3), (25, 26)), ("silverDark", (6, 7), (2, 3), (27, 27)),
        ("silver", (7, 7), (3, 3), (28, 29)),
        # Oreilles qui tombent sur les côtés
        ("coat", (7, 9), (-2, -1), (13, 14)), ("coat", (9, 10), (-2, -1), (12, 13)), ("blush", (8, 9), (-3, -3), (13, 13)),
        # Sabots d'argent
        ("silverDark", (3, 4), (-4, -3), (0, 0)), ("silverDark", (3, 4), (3, 4), (0, 0)),
    ))
    tail = blocks(("silver", (-2, 1), (8, 9), (6, 8)), ("silver", (-1, 0), (10, 10), (6, 7)), ("silver", (-1, 0), (8, 9), (9, 9)))  # noqa: F821
    mouth = blocks(("nose", (-1, 0), (y - 1, y - 1), (7, 7)))  # noqa: F821
    colors = {
        "coat": "#34489E", "coatShade": "#283A84", "belly": "#BFD0F2", "silver": "#E4EAF5", "silverDark": "#6F7FA3",
        "ink": "#0B0E1A", "white": "#FFFFFF", "nose": "#1A2352", "tusk": "#FFF6E4", "blush": "#FF8FB2",
    }
    return egg("Yale", colors, paint, {**head, **tail, **mouth})  # noqa: F821


def amphisbaena():
    # Amphisbène : un serpent émeraude roulé en œuf, une tête de chaque côté. Devant la joyeuse : grands yeux, joues
    # roses, sourire, deux petits crocs, langue fourchue ; derrière la grincheuse : sourcils froncés, paupières lourdes,
    # moue, crocs, langue. Anneaux plus sombres en travers, ventre crème devant, crête d'or sur le dessus, d'une tête à
    # l'autre
    joy = decal(mirror([  # noqa: F821
        "..kkk.",
        "..kkk.",
        "..kkk.",
        ".....b",
        "..m...",
        "mm....",
        ".w....",
    ]), -6, 13, {"k": "ink", "b": "blush", "m": "ink", "w": "white"})  # noqa: F821
    joy.update({(-5, 13): "white", (2, 13): "white"})  # reflets, du même côté sur les deux yeux
    grump = decal(mirror([  # noqa: F821
        "....dd",
        "..dd..",
        "..sss.",
        "..kkk.",
        "..kkk.",
        "......",
        "mm....",
        "..m...",
        ".w....",
    ]), -6, 15, {"k": "ink", "s": "scaleShade", "d": "ink", "m": "ink", "w": "white"})  # noqa: F821
    grump.update({(-5, 12): "white", (2, 12): "white"})

    def paint(angle, h, i, j, k):
        hit = seen(joy, i, j, k)  # noqa: F821
        if hit:
            return hit
        if j > 0 and math.hypot(i + 0.5, j + 0.5) > abs(i + 0.5) * 1.15:  # noqa: F821
            hit = grump.get((i, k))
            if hit:
                return hit
        if abs(angle) < 45 and (angle / 45) ** 2 + ((h - 0.19) / 0.14) ** 2 < 1:
            return "belly"
        return "scaleShade" if (k // 3) % 2 else "scale"

    crest = bump(lambda a, h: h > 0.72 and (abs(a) < 7 or abs(a) > 173) and int(h * 20) % 2 == 0, "gold")  # noqa: F821
    yf = front(0, 7)  # noqa: F821
    yb = max(c[1] for c in solid() if c[0] == 0 and c[2] == 7)  # noqa: F821
    tongues = blocks(  # noqa: F821
        ("tongue", (-1, 0), (yf - 2, yf - 1), (6, 6)), ("tongue", (-2, -2), (yf - 3, yf - 3), (6, 6)), ("tongue", (1, 1), (yf - 3, yf - 3), (6, 6)),
        ("tongue", (-1, 0), (yb + 1, yb + 2), (5, 5)), ("tongue", (-2, -2), (yb + 3, yb + 3), (5, 5)), ("tongue", (1, 1), (yb + 3, yb + 3), (5, 5)),
    )
    colors = {
        "scale": "#1FA35C", "scaleShade": "#178A4C", "belly": "#FFF1C9", "gold": "#FFC83A", "ink": "#0B0E1A", "white": "#FFFFFF",
        "tongue": "#FF7FA8", "blush": "#FF8FB2",
    }
    return egg("Amphisbaena", colors, paint, {**crest, **tongues})  # noqa: F821


def gargoyle():
    # Gargouille : un œuf de pierre gris-bleu posé sur un bout de corniche, parcouru de fissures qui luisent. Devant,
    # sa tête : arcade sombre, yeux de lumière, museau clair, sourire en coin à petits crocs ; en haut deux petites
    # cornes, sur les côtés les oreilles pointues, dans le dos les ailes repliées
    face = decal(mirror([  # noqa: F821
        "ddddd.",
        "..ggg.",
        "..ggg.",
        "......",
        ".n....",
        "...m..",
        "mmm...",
        ".w....",
    ]), -6, 14, {"d": "stoneDark", "g": "glow", "n": "mouth", "m": "mouth", "w": "white"})  # noqa: F821
    # Fissures : des zigzags verticaux, (angle, première et dernière couche)
    cracks = ((68, 4, 12), (-118, 6, 15), (150, 2, 9), (-80, 13, 17))

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        for a0, k0, k1 in cracks:
            if k0 <= k <= k1 and abs(angle - (a0 + (7 if (k - k0) % 2 else 0))) < 4:
                return "glow"
        if abs(angle) < 32 and (angle / 30) ** 2 + ((h - 0.45) / 0.11) ** 2 < 1:
            return "stoneLight"
        return "stoneShade" if k >= 17 else "stone"

    def wing(angle, h):
        # Os du haut et deux doigts plus sombres, membrane festonnée en bas
        a = abs(angle)
        return "stoneDark" if h > 0.66 or abs(a - 140) < 3 or abs(a - 156) < 3 else "stoneShade"

    wings = bump(lambda a, h: 128 < abs(a) < 170 and 0.3 + 0.05 * ((abs(a) // 7) % 2) < h < 0.7 + (abs(a) - 128) / 400, wing)  # noqa: F821
    head = both(blocks(  # noqa: F821
        # Petites cornes recourbées
        ("stoneLight", (2, 3), (-1, 0), (19, 20)), ("stoneLight", (2, 3), (0, 1), (21, 21)), ("stoneLight", (2, 2), (1, 2), (22, 22)),
        # Oreilles pointues
        ("stone", (7, 8), (-2, -1), (13, 14)), ("stone", (8, 9), (-2, -1), (15, 15)), ("stoneDark", (9, 9), (-1, -1), (16, 16)),
    ))
    ledge = blocks(("ledge", (-7, 6), (-7, 6), (0, 0)), ("stoneShade", (-7, 6), (-8, -8), (0, 1)))  # noqa: F821
    colors = {
        "stone": "#7F8FB3", "stoneShade": "#6676A0", "stoneDark": "#4E5B82", "stoneLight": "#A9B6D6", "ledge": "#5D6A8F",
        "glow": "#8FEFFF", "mouth": "#1E2540", "white": "#FFFFFF",
    }
    return egg("Gargoyle", colors, paint, {**ledge, **wings, **head})  # noqa: F821


def unicorn():
    # Licorne : un œuf blanc nacré, sa crinière en dégradé rose, lilas, bleu ciel en relief le long du dos, une mèche
    # rose qui tombe sur le front. Devant, ses grands yeux, ses joues roses et son sourire ; en haut sa corne dorée
    # spiralée et ses petites oreilles ; des étoiles lilas et ciel sur les côtés ; en bas, ses quatre sabots dorés
    # sous des fanons roses
    face = decal([  # noqa: F821
        ".kwk....kwk.",
        ".kkk....kkk.",
        ".kkk....kkk.",
        ".kkk....kkk.",
        "............",
        "pp........pp",
        "....s..s....",
        ".....ss.....",
    ], -6, 14, {"k": "ink", "w": "white", "p": "blush", "s": "blush"})
    stars = ((100, 0.5, "lilac"), (128, 0.3, "sky"))

    def hooves(angle, h):
        return min(abs(abs(angle) - 45), abs(abs(angle) - 135)) * radius(h) * 0.01745 < 1.6  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        for a0, m, role in stars:
            dx, dz = (abs(angle) - a0) * radius(m) * 0.01745, (h - m) * LAYERS  # noqa: F821
            if (abs(dx) < 0.6 and abs(dz) < 1.6) or (abs(dz) < 0.6 and abs(dx) < 1.6):
                return role
        if k <= 1 and hooves(angle, h):
            return "hoof"
        if k <= 3 and hooves(angle, h):
            return "pink"
        if h > 0.88:
            return "pink"
        if h > 0.78 and 5 < angle < 75:
            return "pink"
        if h > 0.72 and 30 < angle < 70:
            return "lilac"
        return "pearl"

    def mane(angle, h):
        return "pink" if h > 0.72 else "lilac" if h > 0.5 else "sky"

    back = bump(lambda a, h: abs(a) > 152 and h > 0.3, mane)  # noqa: F821
    top = blocks(  # noqa: F821
        # Corne dorée spiralée : deux bandes plus claires
        ("glow", (-1, 0), (-2, -1), (20, 20)), ("glowBand", (-1, 0), (-2, -1), (21, 21)),
        ("glow", (-1, 0), (-2, -2), (22, 22)), ("glowBand", (-1, 0), (-2, -2), (23, 23)), ("glow", (-1, -1), (-2, -2), (24, 24)),
    )
    ears = both(blocks(("pearl", (3, 3), (0, 1), (18, 20)), ("pink", (3, 3), (-1, -1), (19, 20)), ("pearl", (3, 3), (0, 0), (21, 21))))  # noqa: F821
    colors = {
        "pearl": "#FBF7FF", "pink": "#FFB3D9", "lilac": "#CDB3FF", "sky": "#A8D8FF", "hoof": "#F2CF7E", "glow": "#FFE58A",
        "glowBand": "#FFF6D6", "ink": "#2A2340", "white": "#FFFFFF", "blush": "#FF9CC8",
    }
    return egg("Unicorn", colors, paint, {**back, **top, **ears})  # noqa: F821


def gevaudan():
    # Bête du Gévaudan : un œuf roux, sa large raie noire en relief qui descend du sommet le long du dos, le poitrail
    # fauve devant. Sa tête : arcades froncées, yeux rouge braise, truffe noire, gueule ouverte à crocs ; en haut ses
    # oreilles pointues au bout noir ; sa queue en panache s'enroule autour du bas ; en bas devant, ses griffes
    face = decal([  # noqa: F821
        ".bb......bb.",
        "..bbb..bbb..",
        "..ggg..ggg..",
        "...gg..gg...",
        "............",
        ".....nn.....",
        "...mmmmmm...",
        "...tmmmmt...",
        "...t....t...",
    ], -6, 15, {"b": "stripe", "g": "glow", "n": "stripe", "m": "maw", "t": "tooth"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if k <= 2 and any(abs(a - c) < 3 for c in (14, 22, 30)):
            return "tooth"
        if k <= 3 and 8 < a < 36:
            return "rustShade"
        if a < 34 and 0.14 < h < 0.42:
            return "chest"
        if h > 0.86 and a > 110:
            return "stripe"
        return "rustShade" if h < 0.12 else "rust"

    def tail(angle, h):
        along = wrap(angle, h, 205, 60, 0.4, 0.14, 0.13)  # noqa: F821
        return "stripe" if along is not None and along > 0.82 else "rustShade"

    stripe = bump(lambda a, h: abs(a) > 163 and h > 0.38, "stripe")  # noqa: F821
    panache = thick(bump(lambda a, h: wrap(a, h, 205, 60, 0.4, 0.14, 0.13) is not None, tail))  # noqa: F821
    ears = both(blocks(("rust", (3, 4), (0, 1), (18, 19)), ("rust", (3, 3), (0, 0), (20, 20)), ("stripe", (3, 3), (0, 0), (21, 21))))  # noqa: F821
    colors = {
        "rust": "#C8622A", "rustShade": "#A94E20", "stripe": "#2E1C15", "chest": "#E8B07A", "glow": "#FF3B2A",
        "tooth": "#FFF4E0", "maw": "#3A1010",
    }
    return egg("Gevaudan", colors, paint, {**panache, **stripe, **ears})  # noqa: F821


def melusine():
    # Mélusine : le bas de l'œuf en écailles émeraude, ventre crème devant, le bout de sa queue enroulé en relief
    # autour du bas. En haut ses cheveux violets qui tombent dans le dos ; devant son visage pâle, diadème d'or,
    # sourcils froncés et yeux magenta ; sur les côtés ses ailes pourpres repliées et ses nageoires aux tempes
    face = decal([  # noqa: F821
        "...yyyyyy...",
        "..hhhhhhhh..",
        ".bbb....bbb.",
        "..ggg..ggg..",
        "............",
        ".....ss.....",
        "....bbbb....",
    ], -6, 16, {"y": "gold", "h": "hair", "b": "brow", "g": "glow", "s": "skin"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        if h > 0.85 or (a > 52 and h > 0.5 - (a - 52) / 500):
            return "hair"
        if h > 0.5:
            return "skin"
        if a < 22 and h < 0.44 and k % 2 == 0:
            return "belly"
        return "scaleShade" if (k + int(a / 25)) % 3 == 0 else "scale"

    def wing(angle, h):
        a = abs(angle)
        return "brow" if abs(a - 112) < 3 or abs(a - 128) < 3 or h > 0.7 else "wing"

    wings = bump(lambda a, h: 100 < abs(a) < 140 and 0.24 + 0.05 * ((abs(a) // 7) % 2) < h < 0.74, wing)  # noqa: F821
    tail = thick(bump(lambda a, h: wrap(a, h, 215, 50, 0.08, 0.3, 0.09) is not None, lambda a, h: "scale" if (int(a) // 12) % 2 else "scaleShade"))  # noqa: F821
    fins = both(blocks(("fin", (6, 7), (-2, -1), (12, 13)), ("fin", (7, 8), (-1, 0), (14, 14)), ("fin", (8, 8), (0, 0), (15, 15))))  # noqa: F821
    crown = blocks(("gold", (-1, 0), (-5, -5), (17, 18)), ("gold", (-3, -3), (-5, -5), (17, 17)), ("gold", (2, 2), (-5, -5), (17, 17)))  # noqa: F821
    colors = {
        "scale": "#179B72", "scaleShade": "#117E5C", "belly": "#E6EFC4", "fin": "#35C994", "skin": "#C9D6F0", "hair": "#6B3FA8",
        "wing": "#86306F", "brow": "#2E1640", "gold": "#FFC83A", "glow": "#FF2EC8",
    }
    return egg("Melusine", colors, paint, {**tail, **wings, **fins, **crown})  # noqa: F821


def tarasque():
    # Tarasque : un œuf en carapace vert bronze à gradins, hérissé de pointes ivoire. Devant, sa tête de lion : une
    # couronne de crinière brune autour d'une face fauve, sourcils froncés, yeux ambre, truffe et gueule à crocs ;
    # derrière, sa queue écailleuse relevée et son dard vert acide ; en bas, ses griffes
    face = decal([  # noqa: F821
        ".bbb....bbb.",
        "..eee..eee..",
        "..ePe..ePe..",
        "............",
        "....nnnn....",
        ".....nn.....",
        "..tbbbbbbt..",
        "..t......t..",
    ], -6, 13, {"b": "brow", "e": "eye", "P": "brow", "n": "brow", "t": "spike"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        ring = (a / 42) ** 2 + ((h - 0.48) / 0.3) ** 2
        if ring < 1:
            return "face"
        if ring < 1.7:
            return "mane"
        if k <= 1 and any(abs(a - c) < 4 for c in (40, 90, 140)):
            return "spike"
        if h < 0.2:
            return "skin"
        if 0.2 <= h < 0.26:
            return "rim"
        return "shellShade" if (k // 3 + int(a / 30)) % 2 else "shell"

    def tail_role(angle, h):
        along = wrap(angle, h, 230, 120, 0.25, 0.6, 0.08)  # noqa: F821
        return "glow" if along is not None and along > 0.8 else "skin"

    tail = thick(bump(lambda a, h: wrap(a, h, 230, 120, 0.25, 0.6, 0.08) is not None, tail_role))  # noqa: F821
    spikes = {}
    for x, y, base, tall in ((0, 1, 19, 3), (4, 4, 15, 3), (-5, 4, 15, 3), (6, -1, 13, 2), (-7, -1, 13, 2), (0, 6, 14, 3), (5, 1, 17, 2), (-6, 1, 17, 2)):
        spikes.update(crystal(x, y, base, tall, "spike", "spike"))  # noqa: F821
    ears = both(blocks(("mane", (4, 5), (-4, -3), (16, 17)), ("face", (4, 4), (-5, -5), (16, 16))))  # noqa: F821
    colors = {
        "shell": "#5E7A3A", "shellShade": "#4A6230", "rim": "#8A9A4E", "spike": "#F2E6C8", "skin": "#7A6A3E", "mane": "#8E4E1E",
        "face": "#DDA55A", "eye": "#FFB52E", "brow": "#3A2A14", "glow": "#9BFF2E",
    }
    return egg("Tarasque", colors, paint, {**tail, **spikes, **ears})  # noqa: F821


EGGS.update({  # noqa: F821
    "Mimic": mimic,
    "Yale": yale,
    "Amphisbaena": amphisbaena,
    "Gargoyle": gargoyle,
    "Unicorn": unicorn,
    "Gevaudan": gevaudan,
    "Melusine": melusine,
    "Tarasque": tarasque,
})
