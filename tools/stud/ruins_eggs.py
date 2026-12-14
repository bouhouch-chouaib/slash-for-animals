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


def moss_golem():
    # Golem de mousse : l'œuf est un bloc de pierre dorée taillée (joints de pierres, une fissure), deux yeux de jade
    # lumineux sous un front clair, la grosse rune de jade en losange sur le ventre ; un chapeau de mousse qui coule
    # sur le haut avec des touffes et une fleur blanche ; un brin de lierre sur un flanc ; deux gros poings de pierre
    # posés de chaque côté, jointure de jade au poignet, et deux pieds en dalle
    face = decal([  # noqa: F821
        "llllllllll",
        "ssss..ssss",
        "sjjs..sjjs",
        "sjjs..sjjs",
        "ssss..ssss",
    ], -5, 15, {"l": "stoneLight", "s": "socket", "j": "jade"})
    rune = decal([  # noqa: F821
        "...jj...",
        "..j..j..",
        ".j.jj.j.",
        "j.jjjj.j",
        ".j.jj.j.",
        "..j..j..",
        "...jj...",
    ], -4, 10, {"j": "jade"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k) or seen(rune, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Chapeau de mousse au sommet, au bord ondulé qui coule
        if k >= 17 - (1 if math.sin(math.radians(angle) * 5) > 0.3 else 0) - (1 if math.sin(math.radians(angle) * 3 + 1) > 0.7 else 0):
            return "mossLight" if k >= 19 and (i + j) % 3 == 0 else "moss"
        # Brin de lierre sur le flanc droit, feuilles alternées
        if 58 <= angle < 66 and 6 <= k <= 16:
            return "ivy"
        if k % 3 == 0 and 6 <= k <= 15 and (50 <= angle < 58 if k % 2 else 66 <= angle < 74):
            return "mossLight"
        # Fissure sur le flanc gauche
        if -60 <= angle < -50 and 9 <= k <= 13 and int(angle + k * 2) % 6 < 2:
            return "socket"
        # Joints des pierres taillées : rangs horizontaux, joints verticaux décalés d'un rang à l'autre
        if k in (5, 11) and a > 30:
            return "stoneDark"
        band = 0 if k < 5 else 1 if k < 11 else 2
        if a > 40 and int((angle + 360 + band * 22) % 45) < 3:
            return "stoneDark"
        return "stone"

    # Mousse en relief sur le chapeau, une fleur blanche au cœur jaune et une pousse
    top = blocks(("moss", (-2, 1), (-2, 1), (20, 20)), ("mossLight", (-1, 1), (-1, 0), (21, 21)))  # noqa: F821
    top.update(blocks(("flower", (1, 1), (-3, -3), (21, 21)), ("flower", (0, 2), (-3, -3), (20, 20)), ("heart", (1, 1), (-4, -4), (20, 20))))  # noqa: F821
    top.update(blocks(("ivy", (-2, -2), (0, 0), (21, 22)), ("mossLight", (-3, -3), (0, 0), (23, 23))))  # noqa: F821
    # Gros poings de pierre de chaque côté, jointure de jade au poignet ; pieds en dalle
    fists = both(blocks(("stone", (7, 10), (-3, 1), (1, 5)), ("stoneDark", (8, 10), (-4, -4), (2, 2)), ("stoneDark", (8, 10), (-4, -4), (4, 4)), ("jade", (7, 9), (-2, 1), (6, 6)), ("stone", (7, 9), (-2, 0), (7, 9))))  # noqa: F821
    feet = both(blocks(("stoneDark", (1, 3), (-5, -1), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "stone": "#C9B48C", "stoneDark": "#A8946E", "stoneLight": "#E0CFA8", "socket": "#4A3E2A", "jade": "#3FF0C0",
        "moss": "#5FAE3E", "mossLight": "#7FCB52", "ivy": "#3FA34D", "flower": "#FFFFFF", "heart": "#FFD23F",
    }
    return egg("MossGolem", colors, paint, {**top, **fists, **feet})  # noqa: F821


def basilisk():
    # Basilic : l'œuf est vert émeraude, écailles en losanges dorés sur le dos, bande de ventre jaune pâle en plaques
    # sur le devant ; deux grands yeux ronds de jade lumineux à pupille fendue, narines, langue fourchue qui sort ;
    # crête d'écailles dorées dressées en couronne au sommet. Un anneau de serpent enroule la base, et le bout de sa
    # queue, qui dépasse derrière, est en pierre fissurée ; un petit oiseau de pierre est perché sur l'anneau, devant
    face = decal([  # noqa: F821
        ".jjj..jjj.",
        "jjkjj.jkjj",
        "jjkjj.jkjj",
        "jjkjj.jkjj",
        ".jjj..jjj.",
        "..........",
        "...d..d...",
    ], -5, 15, {"j": "jade", "k": "ink", "d": "scaleDark"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Bande de ventre sur le devant, sous le visage, en plaques
        if a < 24 and 3 <= k <= 8:
            return "scale" if k % 2 == 0 and a > 14 else "belly"
        # Écailles en losanges : un treillis de diagonales plus sombres, un losange doré au cœur d'une maille sur deux
        if a > 34 and 1 <= k <= 17:
            u, v = int(math.floor(angle / 11 + k)), int(math.floor(angle / 11 - k))
            if u % 4 == 0 or v % 4 == 0:
                return "scaleDark"
            if u % 4 == 2 and v % 4 == 2 and (u // 4 + v // 4) % 2 == 0:
                return "gold"
        return "scale"

    out = {}
    full = solid()  # noqa: F821
    # Anneau de serpent autour de la base ; le bout de la queue en pierre fissurée dépasse derrière, à sa gauche
    for k in range(0, 3):
        r0 = radius((k + 0.5) / LAYERS)  # noqa: F821
        for i in range(-13, 13):
            for j in range(-13, 13):
                d = math.hypot(i + 0.5, j + 0.5)
                if (i, j, k) in full or not (r0 - 0.2 <= d <= r0 + 2.3 - abs(k - 1) * 0.6):
                    continue
                ang = math.degrees(math.atan2(i + 0.5, -(j + 0.5)))
                out[(i, j, k)] = "gold" if k == 2 and int(ang + 360) % 40 < 8 else "scaleDark" if k == 0 else "scale"
    # Le bout de queue part de l'anneau en diagonale vers l'arrière : 2 briques de large, puis il s'affine
    start = radius(0.5 / LAYERS) + 1.0  # noqa: F821
    c = math.cos(math.radians(45))
    for step in range(7):
        t = start + step
        i0, j0 = int(math.floor(t * c)), int(math.floor(t * c))
        role = "scale" if step < 2 else "stoneDark" if step == 4 else "stone"
        cells = [(i0, j0, 0), (i0 + 1, j0, 0), (i0, j0 + 1, 0), (i0, j0, 1)] if step < 5 else [(i0, j0, 0)]
        for cell in cells:
            if cell not in full:
                out[cell] = role
    # Petit oiseau de pierre perché sur l'anneau, devant, à droite du Basilic (pour qui le regarde : à gauche)
    bird = blocks(("stone", (-6, -5), (-9, -8), (3, 4)), ("stone", (-6, -5), (-10, -10), (5, 6)), ("stoneDark", (-6, -5), (-11, -11), (5, 5)), ("stoneDark", (-6, -5), (-7, -7), (4, 5)), ("stoneDark", (-7, -7), (-9, -8), (3, 4)), ("stoneDark", (-4, -4), (-9, -8), (3, 4)))  # noqa: F821
    # Langue fourchue qui sort sous les narines
    tongue = {}
    for i in (-1, 0):
        f = front(i, 7)  # noqa: F821
        tongue[(i, f - 1, 7)] = "tongue"
        tongue[(i, f - 2, 7)] = "tongue"
    for i in (-2, 1):
        tongue[(i, front(0, 7) - 3, 7)] = "tongue"  # noqa: F821
    # Crête d'écailles dorées en couronne au sommet : bandeau et cinq pointes, la plus haute devant au milieu
    crown = {}
    for i in range(-3, 3):
        for j in range(-3, 3):
            if 1.6 <= math.hypot(i + 0.5, j + 0.5) <= 3.2 and (i, j, 19) not in full:
                crown[(i, j, 19)] = "gold"
    for i, j, top in ((-1, -3, 23), (0, -3, 23), (-3, -2, 22), (2, -2, 22), (-3, 1, 21), (2, 1, 21)):
        for k in range(19, top + 1):
            if (i, j, k) not in full:
                crown[(i, j, k)] = "gold"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "scale": "#2FB36A", "scaleDark": "#1F8A50", "belly": "#F2E6A0", "gold": "#FFC93A", "jade": "#3FF0C0",
        "ink": "#0B0E1A", "tongue": "#FF4F6A", "stone": "#9A9A94", "stoneDark": "#74746E",
    }
    return egg("Basilisk", colors, paint, {**out, **bird, **tongue, **crown})  # noqa: F821


def griffin():
    # Griffon : l'œuf est un aigle en haut (plumes blanc crème, poitrail en écailles qui descend sur le devant) et un lion
    # en bas (fauve). Yeux ambre sous un sourcil, bec jaune crochu en relief, diadème d'or au joyau de jade sur le
    # front, touffes d'oreilles de chat au sommet ; grandes ailes dorées repliées sur les flancs, dont les pointes
    # brillent à l'arrière ; serres jaunes aux griffes noires devant, queue de lion à pompon derrière
    face = decal([  # noqa: F821
        "sss....sss",
        "aaa....aaa",
        "akk....kka",
        "akk....kka",
        "aaa....aaa",
    ], -5, 16, {"s": "featherShade", "a": "amber", "k": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Poitrail d'aigle : il descend en pointe sur le devant, couvert de plumes en écailles
        chest = k >= 11 or (a < 55 - (11 - k) * 4 and k >= 4)
        if chest:
            if k < 11 and (i + k) % 3 == 0 and k % 2 == 0:
                return "featherShade"
            return "feather"
        return "tawny"

    def wing(angle, h):
        a = abs(angle)
        return 62 <= a < 150 and 0.3 <= h < 0.68 - (a - 62) * 0.0018

    def wing_color(angle, h):
        a = abs(angle)
        if a >= 128:
            return "sun"
        k = int(h * LAYERS)  # noqa: F821
        return "gold" if (k + int(a / 22)) % 3 else "beak"

    wings = bump(wing, wing_color)  # noqa: F821
    out = {}
    # Bec jaune crochu : large à la base, puis le crochet descend devant
    for i in (-2, -1, 0, 1):
        for k in (11, 12):
            out[(i, front(i, k) - 1, k)] = "beak"  # noqa: F821
    for i in (-1, 0):
        for k in (10, 11, 12):
            out[(i, front(i, k) - 2, k)] = "beak"  # noqa: F821
        out[(i, front(i, 10) - 3, 10)] = "beak"  # noqa: F821
        out[(i, front(i, 9) - 3, 9)] = "beak"  # noqa: F821
        out[(i, front(i, 9) - 2, 9)] = "beak"  # noqa: F821
    # Diadème d'or tout autour du front et joyau de jade au milieu
    diadem = bump(lambda angle, h: abs(angle) < 75 and 16.0 / LAYERS <= h < 17.0 / LAYERS, "gold")  # noqa: F821
    for i in (-1, 0):
        f = front(i, 16)  # noqa: F821
        diadem[(i, f - 1, 16)] = "jade"
        diadem[(i, f - 2, 16)] = "jade"
        diadem[(i, front(i, 17) - 1, 17)] = "gold"  # noqa: F821
    # Touffes d'oreilles de chat au sommet
    tufts = both(blocks(("feather", (1, 2), (-1, 0), (19, 20)), ("feather", (2, 2), (0, 0), (21, 22)), ("featherShade", (2, 2), (-1, -1), (21, 21))))  # noqa: F821
    # Serres jaunes à griffes noires devant, pattes de lion derrière
    feet = {}
    for i0 in (-4, 2):
        for i in (i0, i0 + 1):
            for d in (1, 2):
                feet[(i, front(i, 0) - d, 0)] = "beak"  # noqa: F821
            # Griffes noires bien longues : deux briques devant chaque orteil
            feet[(i, front(i, 0) - 3, 0)] = "ink"  # noqa: F821
            feet[(i, front(i, 0) - 4, 0)] = "ink"  # noqa: F821
    feet.update(both(blocks(("tawny", (2, 4), (4, 6), (0, 0)))))  # noqa: F821
    # Queue de lion qui remonte dans le dos, pompon brun
    tail = {}
    for k in range(1, 8):
        js = [c[1] for c in solid() if c[0] == 0 and c[2] == k]  # noqa: F821
        tail[(0, max(js) + 1, k)] = "tawny"
        tail[(-1, max(js) + 1, k)] = "tawny"
    js = [c[1] for c in solid() if c[0] == 0 and c[2] == 8]  # noqa: F821
    tail.update(blocks(("tawnyDark", (-2, 1), (max(js) + 1, max(js) + 2), (8, 10))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "feather": "#F6F1E4", "featherShade": "#D9D2C2", "tawny": "#D9A55B", "tawnyDark": "#8A5A2B",
        "beak": "#FFC23A", "amber": "#FF9F1C", "ink": "#0B0E1A", "gold": "#F2B632", "jade": "#3FF0C0",
        "sun": "#FFE680",
    }
    return egg("Griffin", colors, paint, {**wings, **out, **diadem, **tufts, **feet, **tail})  # noqa: F821


def chimera():
    # Chimère : l'œuf est le lion roux, visage féroce (sourcils froncés, yeux ambre, nez noir, gueule ouverte aux crocs)
    # entouré d'une grosse crinière rouge-orangé en relief, petite flamme lumineuse au coin de la gueule ; la petite
    # chèvre grise grincheuse aux cornes noires est perchée au sommet ; la queue-serpent verte remonte dans le dos et
    # sa tête dépasse en haut, langue tirée ; pattes de lion aux griffes claires
    face = decal([  # noqa: F821
        ".k......k.",
        "..kk..kk..",
        ".akk..kka.",
        "..........",
        "..........",
        "....kk....",
        "..llllll..",
        "..gdddd...",
        "..g....dd.",
        "..llllll..",
    ], -5, 15, {"d": "maneDark", "a": "amber", "k": "ink", "l": "furLight", "g": "goat"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Queue-serpent qui remonte le long du dos, en léger S
        if a > 150 and 1 <= k <= 13 and abs((angle % 360) - 180 - 8 * math.sin(k / 2.2)) < 9:
            return "snake"
        return "fur"

    def mane(angle, h):
        a = abs(angle)
        k = h * LAYERS  # noqa: F821
        ring = 40 <= a < 100 and 5 <= k < 18
        top_bottom = a < 40 and (15.5 <= k < 18 or 5 <= k < 6.5)
        return ring or top_bottom

    def mane_color(angle, h):
        return "maneDark" if int((angle + 360) / 14 + h * LAYERS / 3) % 2 else "mane"

    out = bump(mane, mane_color)  # noqa: F821
    # Petite flamme lumineuse au coin de la gueule
    for k in (8, 9):
        out[(3, front(3, k) - 1, k)] = "flame"  # noqa: F821
    out[(4, front(4, 10) - 1, 10)] = "flame"  # noqa: F821
    # Chèvre grincheuse perchée au sommet : tête, museau, barbiche, oreilles, cornes noires recourbées en arrière
    goat = blocks(("goat", (-2, 1), (-1, 2), (19, 22)), ("goat", (-1, 0), (-3, -2), (19, 20)), ("horn", (-1, 0), (-3, -3), (21, 21)), ("horn", (-1, 0), (-2, -2), (18, 18)))  # noqa: F821
    goat.update({(-2, -2, 21): "amber", (1, -2, 21): "amber", (-2, -2, 22): "horn", (1, -2, 22): "horn"})
    goat.update(both(blocks(("goat", (2, 3), (0, 0), (21, 21)), ("horn", (1, 1), (0, 1), (23, 23)), ("horn", (1, 1), (2, 3), (24, 24)), ("horn", (1, 1), (4, 4), (22, 24)))))  # noqa: F821
    # Tête du serpent qui dépasse en haut du dos, yeux ambre, langue rouge tirée vers la chèvre
    js = max(c[1] for c in solid() if c[0] == 0 and c[2] == 14)  # noqa: F821
    snake = blocks(("snake", (-1, 0), (js + 1, js + 1), (12, 15)), ("snake", (-1, 0), (js, js + 1), (16, 16)))  # noqa: F821
    snake.update({(-2, js + 1, 15): "amber", (1, js + 1, 15): "amber", (-1, js - 1, 16): "mane", (0, js - 1, 16): "mane"})
    # Pattes de lion aux griffes claires devant, pattes arrière
    feet = {}
    for i0 in (-4, 2):
        for i in (i0, i0 + 1):
            feet[(i, front(i, 0) - 1, 0)] = "furLight"  # noqa: F821
            feet[(i, front(i, 0) - 2, 0)] = "goat"  # noqa: F821
    feet.update(both(blocks(("furLight", (2, 4), (4, 6), (0, 0)))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#D9783A", "furLight": "#F0B27A", "mane": "#C9361E", "maneDark": "#8E2414", "amber": "#FFB21C",
        "ink": "#0B0E1A", "goat": "#B9B9B4", "horn": "#2A2420", "snake": "#3FA34D", "flame": "#FFA22E",
    }
    return egg("Chimera", colors, paint, {**out, **goat, **snake, **feet})  # noqa: F821


def jade_lion():
    # Lionne-dragon de jade : l'œuf est la gardienne de temple, visage de jade serein (yeux mi-clos qui luisent, nez
    # doré, léger sourire) dans une crinière ronde en volutes de pierre dorée ; cornes dorées au sommet ; sa patte
    # avant gauche posée sur la boule sculptée, une perle de jade lumineuse cerclée d'or ; dans le dos, une crête de
    # piques dorées et la queue de dragon enroulée au sol jusqu'à sa volute
    face = decal([  # noqa: F821
        ".ddd..ddd.",
        ".kgk..kgk.",
        ".kkk..kkk.",
        "..........",
        "...lool...",
        "..kllllk..",
        "...kkkk...",
    ], -5, 15, {"d": "jadeDark", "g": "glow", "o": "goldDark", "l": "jadeLight", "k": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Queue enroulée au sol sur le côté droit, finie par une volute dorée
        if -95 <= angle <= -80 and 1 <= k <= 3:
            return "gold"
        if (angle < -95 or angle > 170) and 1 <= k <= 2:
            return "jadeDark"
        # Poitrail plus clair sous la crinière
        if a < 35 and 3 <= k < 6:
            return "jadeLight"
        # Écailles plus sombres en quinconce sur les flancs
        if a > 60 and (k + int((angle + 360) / 20)) % 4 == 0:
            return "jadeDark"
        return "jade"

    def mane(angle, h):
        a = abs(angle)
        k = h * LAYERS  # noqa: F821
        ring = (40 <= a < 115 and 6 <= k < 18) or (a >= 115 and 12 <= k < 18)
        top_bottom = a < 40 and (16 <= k < 18 or 6 <= k < 8)
        return ring or top_bottom

    def mane_color(angle, h):
        return "goldDark" if (int((angle + 360) / 12) + int(h * LAYERS / 2)) % 3 == 0 else "gold"

    out = bump(mane, mane_color)  # noqa: F821
    # Cornes dorées au sommet, recourbées vers l'arrière
    horns = both(blocks(("goldDark", (1, 1), (-1, -1), (19, 20)), ("goldDark", (1, 1), (0, 0), (21, 21)), ("goldDark", (1, 1), (1, 1), (22, 22))))  # noqa: F821
    # Boule sculptée devant à gauche : perle lumineuse cerclée d'or, la patte posée dessus
    orb = {}
    for i in range(0, 5):
        for k in range(0, 5):
            if i in (0, 4) and k in (0, 4):
                continue
            j0 = front(i, k) - 1  # noqa: F821
            role = "gold" if i == 2 or k == 2 else "glow"
            depth = 3 if 1 <= i <= 3 and 1 <= k <= 3 else 2
            for d in range(depth):
                orb[(i, j0 - d, k)] = role
    for i in (1, 2, 3):
        j0 = front(i, 5) - 1  # noqa: F821
        orb[(i, j0, 5)] = "jadeLight"
        orb[(i, j0 - 1, 5)] = "jadeLight"
        orb[(i, j0 - 2, 5)] = "jadeLight"
    # Patte avant droite au sol
    for i in (-4, -3):
        orb[(i, front(i, 0) - 1, 0)] = "jadeLight"  # noqa: F821
    # Crête de piques dorées dans le dos
    crest = {}
    for k in (4, 6, 8, 10):
        jb = max(c[1] for c in solid() if c[0] == 0 and c[2] == k)  # noqa: F821
        crest[(0, jb + 1, k)] = "gold"
        crest[(-1, jb + 1, k)] = "gold"
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jade": "#3FB58A", "jadeLight": "#8FE3BC", "jadeDark": "#23805E", "gold": "#F2C14E", "goldDark": "#C9952A",
        "ink": "#0B0E1A", "glow": "#6CFFD0",
    }
    return egg("JadeLion", colors, paint, {**out, **horns, **orb, **crest})  # noqa: F821


def devourer():
    # Dévoreuse : l'œuf est la bête féroce, gueule de crocodile verte qui sort en relief, entrouverte sur ses dents
    # blanches, yeux rouge-orangé lumineux au-dessus ; grosse crinière de lion dorée autour ; collier d'or aux
    # pierres de jade lumineuses ; avant de lion fauve, arrière d'hippopotame gris-violet et sa petite queue ; pattes
    # de lion aux bracelets d'or devant, pieds d'hippopotame derrière
    face = decal([  # noqa: F821
        "..cc..cc..",
        "..ee..ee..",
    ], -5, 14, {"c": "croc", "e": "eye"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Collier d'or, trois pierres de jade lumineuses devant
        if a < 60 and k == 5:
            return "stone" if i in (-3, -1, 0, 2) else "gold"
        if a < 30 and 6 <= k < 15:
            return "croc"
        return "lion" if a < 100 else "hippo"

    def mane(angle, h):
        a = abs(angle)
        k = h * LAYERS  # noqa: F821
        ring = 30 <= a < 100 and 6 <= k < 17
        top = a < 30 and 15 <= k < 17
        return ring or top

    def mane_color(angle, h):
        return "maneDark" if int((angle + 360) / 14 + h * LAYERS / 3) % 2 else "mane"

    out = bump(mane, mane_color)  # noqa: F821
    # Gueule de crocodile en relief : dessus du museau, rangée de dents et intérieur rouge sombre, mâchoire du bas
    snout = {}
    for i in (-3, -2, -1, 0, 1, 2):
        edge = i in (-3, 2)
        for d in (1, 2, 3):
            if edge and d == 3:
                continue
            for k in (10, 11):
                snout[(i, front(i, k) - d, k)] = "croc"  # noqa: F821
            snout[(i, front(i, 8) - d, 8)] = "croc"  # noqa: F821
            snout[(i, front(i, 9) - d, 9)] = "white" if edge or d == 3 or (d == 2 and i in (-2, 1)) else "mouth"  # noqa: F821
    # Pattes de lion devant, bracelet d'or et pierre lumineuse ; pieds d'hippopotame derrière ; petite queue
    feet = {}
    for i0 in (-4, 2):
        for i in (i0, i0 + 1):
            feet[(i, front(i, 0) - 1, 0)] = "lion"  # noqa: F821
            feet[(i, front(i, 1) - 1, 1)] = "gold"  # noqa: F821
    feet[(-4, front(-4, 1) - 1, 1)] = "stone"  # noqa: F821
    feet[(3, front(3, 1) - 1, 1)] = "stone"  # noqa: F821
    feet.update(both(blocks(("hippo", (2, 4), (4, 6), (0, 0)))))  # noqa: F821
    jb = max(c[1] for c in solid() if c[0] == 0 and c[2] == 6)  # noqa: F821
    feet.update(blocks(("hippo", (-1, 0), (jb + 1, jb + 1), (5, 7)), ("maneDark", (-1, 0), (jb + 1, jb + 1), (4, 4))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "croc": "#6F8F3A", "white": "#F4F1E6", "mouth": "#5A1A1A", "mane": "#D9A23A", "maneDark": "#A8741E",
        "lion": "#C99A52", "hippo": "#8A7F96", "gold": "#FFC93A", "eye": "#FF6A2A", "stone": "#3FF0C0",
    }
    return egg("Devourer", colors, paint, {**out, **snout, **feet})  # noqa: F821


def feathered_serpent():
    # Serpent à plumes : l'œuf est le roi des Ruines, visage de serpent jade bienveillant (yeux d'or, petit sourire)
    # au centre d'une collerette de plumes en soleil aux pointes lumineuses ; ses grandes ailes de plumes jade et
    # turquoise s'ouvrent sur les flancs, pointes lumineuses en bas ; crête de plumes dorées au sommet ; anneaux
    # enroulés au pied de l'œuf ; touffe de plumes de la queue derrière
    face = decal([  # noqa: F821
        "..ddd..ddd..",
        "..sss..sss..",
        "..ssk..kss..",
        "..ssk..kss..",
        "............",
        "...k....k...",
        "....kkkk....",
    ], -6, 16, {"d": "jadeDark", "s": "sun", "k": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Anneaux enroulés au pied
        if k < 5:
            return "jadeDark" if k % 2 == 0 else "jade"
        return "jade"

    def relief(angle, h):
        a = abs(angle)
        k = h * LAYERS  # noqa: F821
        sun = (40 <= a < 70 and 8 <= k < 19) or (a < 40 and 16.5 <= k < 19)
        wing = 70 <= a < 140 and 5 <= k < 15
        return sun or wing

    def relief_color(angle, h):
        a = abs(angle)
        k = h * LAYERS  # noqa: F821
        if a >= 70:
            # Ailes : plumes en bandes jade et turquoise, pointes lumineuses en bas
            if k < 6:
                return "sun"
            return "turquoise" if int((angle + 360) / 9) % 2 else "jade"
        # Collerette : rayons jade et turquoise, pointes dorées lumineuses au bord
        if k >= 18 or a >= 58:
            return "sun"
        return "turquoise" if int((angle + 360) / 12) % 2 else "jade"

    out = bump(relief, relief_color)  # noqa: F821
    # Crête de plumes dorées au sommet
    crest = blocks(("gold", (-1, 0), (0, 0), (19, 21)), ("gold", (-1, 0), (1, 1), (22, 22)))  # noqa: F821
    crest.update(both(blocks(("turquoise", (1, 1), (0, 0), (19, 20)), ("turquoise", (2, 2), (1, 1), (20, 20)))))  # noqa: F821
    # Touffe de plumes de la queue, derrière, au ras du sol
    jb = max(c[1] for c in solid() if c[0] == 0 and c[2] == 2)  # noqa: F821
    tail = blocks(("turquoise", (-1, 0), (jb + 1, jb + 2), (1, 2)), ("gold", (-1, 0), (jb + 3, jb + 3), (2, 3)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "jade": "#2FB37A", "jadeDark": "#1E8058", "turquoise": "#3FD6D0", "gold": "#FFC93A", "ink": "#0B0E1A",
        "sun": "#FFE680",
    }
    return egg("FeatheredSerpent", colors, paint, {**out, **crest, **tail})  # noqa: F821


EGGS.update({  # noqa: F821
    "Mandrake": mandrake,
    "MossGolem": moss_golem,
    "Basilisk": basilisk,
    "Griffin": griffin,
    "Chimera": chimera,
    "JadeLion": jade_lion,
    "Devourer": devourer,
    "FeatheredSerpent": feathered_serpent,
})
