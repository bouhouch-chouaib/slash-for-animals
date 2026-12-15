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


def stitched_zombie():
    # Zombie recousu : l'œuf est le zombie roulé en boule. En haut sa tête vert pâle, un bandage autour du front, une
    # touffe de cheveux noirs ; devant, le bouton rose cousu et l'œil qui brille vert, le petit sourire à une dent ;
    # au milieu le t-shirt rayé, en bas la salopette bleue avec sa bavette, ses boutons et une pièce cousue ; les deux
    # bras tendus devant lui, les pieds nus verts
    face = decal([  # noqa: F821
        ".pppp..kkkk.",
        ".pkpp..kggk.",
        ".ppkp..kggk.",
        ".pppp..kkkk.",
        "............",
        "...mmmmm....",
        "......w.....",
    ], -6, 15, {"p": "button", "k": "ink", "g": "glow", "m": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Bandage autour du front
        if k in (16, 17):
            return "bandage"
        if k >= 8:
            return "skin"
        # T-shirt rayé
        if k >= 5:
            if a < 32 and k <= 6:
                return "white" if a > 22 and k == 6 else "overall"  # bavette et ses deux boutons
            return "shirtB" if k == 6 else "shirtA"
        # Salopette, une pièce cousue sur la gauche
        if 38 <= angle <= 62 and 1 <= k <= 3:
            return "ink" if (angle < 43 or angle > 57) and k in (1, 3) else "shirtB"
        return "overall"

    # Bras tendus devant lui : manche rayée, avant-bras et main verts
    arms = both(blocks(  # noqa: F821
        ("shirtB", (6, 7), (-2, -1), (8, 9)),
        ("skin", (6, 7), (-8, -3), (8, 9)),
        ("skin", (6, 7), (-9, -9), (7, 9)),
    ))
    feet = both(blocks(("skin", (1, 3), (-6, -1), (0, 0))))  # noqa: F821
    hair = blocks(  # noqa: F821
        ("hair", (0, 0), (0, 0), (20, 22)),
        ("hair", (-1, -1), (0, 0), (20, 21)),
        ("hair", (1, 1), (1, 1), (20, 21)),
    )
    tail = blocks(("bandage", (7, 7), (1, 2), (14, 15)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#A8D98A", "overall": "#5B86C9", "shirtA": "#F3E9D2", "shirtB": "#C2504A", "bandage": "#F2EAD8",
        "ink": "#0B0E1A", "glow": "#7CFF5A", "button": "#FF8FB8", "hair": "#2A2338", "white": "#FFFFFF",
    }
    return egg("StitchedZombie", colors, paint, {**arms, **feet, **hair, **tail})  # noqa: F821


def pumpkin_scarecrow():
    # Épouvantail-citrouille : l'œuf est l'épouvantail roulé en boule. En haut le chapeau pointu violet et son ruban
    # doré, la tige verte qui dépasse ; dessous la citrouille orange au visage sculpté qui brille (yeux ronds, grand
    # sourire à deux dents) ; un col de paille, la chemise à carreaux violette, la corde à la taille, le pantalon
    # marron. Touffes de paille en guise de mains, la lanterne d'un côté, le petit corbeau sur l'autre épaule
    face = decal([  # noqa: F821
        ".kk....kk.",
        "kggk..kggk",
        ".kk....kk.",
        "..........",
        "kgk....kgk",
        ".kgpggpgk.",
        "..kkkkkk..",
    ], -5, 14, {"g": "glow", "p": "pumpkin", "k": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Chapeau et son ruban
        if k >= 17:
            return "hat"
        if k == 16:
            return "straw"
        # Citrouille, côtes plus sombres (en carreaux violets foncés, faute de couleur en plus)
        if k >= 8:
            return "pumpkin"
        if k == 7:
            return "straw"
        # Chemise à carreaux
        if k >= 4:
            return "plaid" if k == 5 or round(a) % 45 < 9 else "shirt"
        if k == 3:
            return "straw"
        return "pants"

    hat = blocks(  # noqa: F821
        ("hat", (-1, 1), (-1, 1), (20, 21)),
        ("hat", (0, 0), (0, 1), (22, 22)),
        ("hat", (-1, -1), (1, 1), (23, 23)),
        ("green", (2, 2), (-1, -1), (19, 21)),
        ("green", (3, 3), (-1, -1), (20, 21)),
    )
    # Touffes de paille en guise de mains
    hands = both(blocks(("straw", (9, 10), (-2, -1), (4, 5)), ("straw", (11, 11), (-2, -2), (3, 4))))  # noqa: F821
    lantern = blocks(  # noqa: F821
        ("ink", (-9, -9), (-1, 0), (1, 3)), ("glow", (-10, -10), (-1, 0), (2, 2)),
    )
    crow = blocks(("ink", (8, 9), (0, 1), (8, 9)), ("ink", (8, 9), (-1, -1), (9, 10)), ("straw", (8, 9), (-2, -2), (9, 9)), ("hat", (9, 9), (2, 2), (8, 8)))  # noqa: F821
    feet = both(blocks(("ink", (1, 3), (-5, -1), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "pumpkin": "#F28A2E", "glow": "#FFD24A", "hat": "#4C3175", "straw": "#F0CE68", "shirt": "#8A5FC8",
        "plaid": "#5B3A94", "pants": "#6B4E3A", "green": "#6FBF4A", "ink": "#2E2840",
    }
    return egg("PumpkinScarecrow", colors, paint, {**hat, **hands, **lantern, **crow, **feet})  # noqa: F821


def little_vampire():
    # Vampire : l'œuf est le petit comte enveloppé dans sa cape. En haut ses cheveux noirs plaqués ; sa tête pâle aux
    # yeux rouges en amande qui brillent, sourcil levé, sourire en coin et deux crocs ; derrière, le col haut noir
    # bordé de rouge. Devant, la cape s'ouvre sur le jabot blanc, la broche dorée, le gilet bordeaux à boutons dorés.
    # Oreilles pointues sur les côtés, le verre de jus de tomate dans une main, sa chauve-souris posée en haut
    face = decal([  # noqa: F821
        "......kkk.",
        "..........",
        ".kk....kk.",
        "kggk..kggk",
        ".kk....kk.",
        "........k.",
        "..kkkkkk..",
        "..kwkkwk..",
    ], -5, 16, {"g": "glow", "k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Cheveux plaqués, puis la tête pâle devant le col haut noir bordé de rouge
        if k >= 18:
            return "hair"
        if k >= 9:
            if a >= 118:
                return "cape"
            return "lining" if a >= 108 else "skin"
        # Col de la cape et broche dorée
        if k == 8:
            return "gold" if a < 8 else "lining" if a < 26 else "cape"
        # La cape s'ouvre devant : jabot blanc, gilet bordeaux et boutons dorés, doublure rouge au bord
        if a < 12 and k >= 4:
            return "shirt"
        if a < 30 and k >= 4:
            return "gold" if k in (5, 7) and 19 <= a < 25 else "vest"
        if a < 22:
            return "hair"
        if a < 36:
            return "lining"
        return "cape"

    # Oreilles pointues qui dépassent de chaque côté de la tête, la pointe vers le haut
    ears = both(blocks(("skin", (9, 9), (0, 0), (12, 13)), ("skin", (10, 10), (0, 0), (13, 14)), ("skin", (11, 11), (0, 0), (15, 15))))  # noqa: F821
    # Main gauche et verre à pied de jus de tomate
    glass = blocks(  # noqa: F821
        ("skin", (9, 9), (-4, -4), (4, 5)),
        ("white", (10, 10), (-4, -4), (3, 3)),
        ("white", (10, 10), (-4, -4), (4, 5)),
        ("lining", (10, 10), (-4, -4), (6, 6)),
        ("white", (10, 10), (-4, -4), (7, 7)),
    )
    # La chauve-souris posée en haut : corps, oreilles, yeux blancs, ailes ouvertes qui retombent en pointe
    bat = blocks(  # noqa: F821
        ("cape", (-1, 1), (0, 0), (21, 22)),
        ("cape", (-1, -1), (0, 0), (23, 23)),
        ("cape", (1, 1), (0, 0), (23, 23)),
        ("white", (-1, -1), (-1, -1), (22, 22)),
        ("white", (1, 1), (-1, -1), (22, 22)),
        ("cape", (-3, -2), (0, 0), (22, 22)),
        ("cape", (2, 3), (0, 0), (22, 22)),
        ("cape", (-4, -4), (0, 0), (21, 21)),
        ("cape", (4, 4), (0, 0), (21, 21)),
    )
    feet = both(blocks(("hair", (1, 3), (-5, -1), (0, 0)), ("gold", (2, 2), (-6, -6), (0, 0))))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#EEE6F4", "hair": "#2A2238", "cape": "#3A3156", "lining": "#C2263A", "vest": "#7A1E34",
        "shirt": "#F4EEF8", "gold": "#F2C94C", "glow": "#FF2E4A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("LittleVampire", colors, paint, {**ears, **glass, **bat, **feet})  # noqa: F821


def white_lady():
    # Dame blanche : l'œuf est la dame roulée en boule dans sa robe. En haut ses cheveux argentés et sa couronne de
    # petites fleurs blanches ; sa tête pâle aux yeux cyan qui brillent sous des paupières lourdes, une larme de
    # lumière, petite bouche triste ; les longs cheveux qui coulent dans le dos. Col de dentelle, ceinture bleu pâle,
    # robe blanche à plis dont le bas part en lambeaux de brume cyan. Ses mains, le bracelet à la chaîne cassée, et
    # deux feux follets qui flottent à côté
    face = decal([  # noqa: F821
        "kkkk..kkkk",
        "kggk..kggk",
        ".gg....gg.",
        ".g........",
        "....kk....",
        "...k..k...",
    ], -5, 14, {"g": "glow", "k": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Cheveux et couronne de fleurs
        if k >= 18 or k == 16:
            return "hair"
        if k == 17:
            return ("white" if round(a) % 24 < 8 else "hairShade") if a < 90 else "hair"
        # Tête pâle, mèches sur les côtés, cheveux dans le dos
        if k >= 9:
            return "hair" if a >= 62 else "skin"
        if k == 8:
            return "hair" if a >= 125 else "white" if a < 45 else "dress"
        if k == 7:
            return "hair" if a >= 140 else "sash"
        # Robe à plis, longs cheveux dans le dos
        if k >= 2:
            if a >= 145 and k >= 4:
                return "hair"
            return "dressShade" if a < 60 and round(a) % 20 < 4 else "dress"
        # Bas en lambeaux qui s'effacent en brume
        return "glow" if (round(a / 22.5) % 2 == 0) == (k == 0) else "dressShade"

    hands = both(blocks(("white", (9, 9), (-2, -2), (5, 5)), ("skin", (9, 9), (-2, -2), (4, 4))))  # noqa: F821
    chain = blocks(("metal", (10, 10), (-2, -2), (3, 4)), ("metal", (10, 10), (-3, -3), (2, 2)))  # noqa: F821
    wisps = blocks(  # noqa: F821
        ("glow", (10, 11), (-3, -2), (11, 12)),
        ("glow", (10, 10), (-3, -3), (13, 13)),
        ("glow", (-11, -10), (-2, -1), (6, 7)),
        ("glow", (-10, -10), (-2, -2), (8, 8)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#E6EEF8", "hair": "#B4BCE8", "hairShade": "#959FD6", "dress": "#F2F0FA", "dressShade": "#DAD6EE",
        "sash": "#A9C8F0", "glow": "#5FE8F5", "ink": "#2A2238", "white": "#FFFFFF", "metal": "#7A7F9A",
    }
    return egg("WhiteLady", colors, paint, {**hands, **chain, **wisps})  # noqa: F821


def headless_rider():
    # Cavalier sans tête : l'œuf est son torse d'armure noire, roulé en boule. En haut le col d'acier, d'où sort sa
    # flamme violette ; sur la poitrine une arête et un joyau violets, la ceinture et sa boucle ; en bas la jupe de
    # plaques, le caparaçon violet du cheval et les sabots en flammes. Sur les épaules ses épaulières ; sous le bras
    # gauche son heaume fermé, la fente de la visière qui brille, le panache ; dans la main droite son épée, pointe en
    # l'air, une rune violette sur la lame
    gem = decal([  # noqa: F821
        "....tt....",
        "...tggt...",
        "....tt....",
    ], -5, 14, {"g": "gem", "t": "trim"})

    def paint(angle, h, i, j, k):
        hit = seen(gem, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Col d'acier, liseré
        if k >= 19:
            return "armorLight"
        if k == 18:
            return "trim"
        # Plastron : arête violette devant
        if k >= 9:
            return "trim" if a < 6 and k <= 16 and k != 14 and k != 13 and k != 12 else "armor"
        # Ceinture et sa boucle
        if k == 8:
            return "trim" if a < 12 else "leather"
        # Jupe de plaques, puis caparaçon violet à liseré
        if k >= 6:
            return "armor"
        if k >= 3:
            return "cloth"
        if k == 2:
            return "trim"
        # Sabots en flammes
        return "glow" if (round(a / 22.5) % 2 == 0) == (k == 0) else "ink"

    flame = blocks(  # noqa: F821
        ("glow", (-1, 1), (-1, 1), (21, 21)),
        ("glow", (-1, 0), (-1, 0), (22, 22)),
        ("glow", (0, 1), (0, 1), (23, 23)),
        ("glow", (0, 0), (0, 0), (24, 24)),
        ("glow", (2, 2), (0, 0), (22, 22)),
        ("glow", (-2, -2), (-1, -1), (22, 22)),
    )
    pauldrons = both(blocks(("armor", (10, 11), (-1, 1), (14, 16)), ("trim", (10, 11), (-1, 1), (13, 13))))  # noqa: F821
    # Le heaume sous le bras gauche : la visière devant, sa fente qui brille, le panache, le bras par-dessus
    helm = blocks(  # noqa: F821
        ("armor", (11, 13), (-3, 0), (6, 10)),
        ("armorLight", (11, 13), (-4, -4), (6, 9)),
        ("slit", (11, 13), (-5, -5), (8, 8)),
        ("trim", (12, 12), (-3, 0), (11, 11)),
        ("trim", (12, 12), (1, 2), (11, 12)),
        ("armor", (10, 11), (-1, 1), (11, 12)),
    )
    # L'épée dans la main droite, pointe en l'air
    sword = blocks(  # noqa: F821
        ("trim", (-11, -11), (-3, -3), (5, 5)),
        ("armorLight", (-11, -11), (-4, -2), (6, 7)),
        ("armorLight", (-12, -10), (-3, -3), (8, 8)),
        ("steel", (-11, -11), (-3, -3), (9, 18)),
        ("glow", (-12, -12), (-3, -3), (10, 14)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "armor": "#3E3A56", "armorLight": "#6A6688", "trim": "#8E5BE0", "leather": "#4A2E3A", "cloth": "#4B2A6E",
        "glow": "#B45CFF", "steel": "#C4C2D8", "slit": "#F0D8FF", "gem": "#FF7AD9", "ink": "#16121C",
    }
    return egg("HeadlessRider", colors, paint, {**flame, **pauldrons, **helm, **sword})  # noqa: F821


def bone_dragon():
    # Dragon d'os : l'œuf est le dragon roulé en boule. En haut sa couronne de fer au joyau vert et ses deux cornes ;
    # devant son crâne d'os ivoire aux sourcils froncés, des flammes vertes dans les orbites, deux naseaux, la gueule
    # grande ouverte pleine de crocs, le regard méchant sous des sourcils froncés ; en bas sa cage thoracique, le cœur de flamme verte qui brille entre les côtes ; ses ailes
    # repliées sur les flancs, ses pattes de devant à griffes noires, le bout de la queue qui brûle derrière
    face = decal([  # noqa: F821
        "kk......kk",
        ".kkk..kkk.",
        ".kgg..ggk.",
        "..kk..kk..",
        "...k..k...",
        ".kkkkkkkk.",
        ".kwkwwkwk.",
        "..kkkkkk..",
    ], -5, 17, {"g": "glow", "k": "ink", "w": "white", "b": "boneShade"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        a = abs(angle)
        # Crâne, plus sombre sur l'arrière
        if k >= 9:
            return "boneShade" if a >= 120 else "bone"
        if k == 8:
            return "boneShade"
        # Cage thoracique : côtes et colonne, le cœur vert qui brille entre les côtes devant
        if k >= 2:
            if a >= 160:
                return "boneShade"
            if k % 2 == 0:
                return "bone"
            return "glow" if a < 24 and 3 <= k <= 5 else "ink"
        return "boneDark"

    crown = blocks(  # noqa: F821
        ("iron", (-2, 2), (-2, -2), (21, 21)),
        ("iron", (-2, 2), (2, 2), (21, 21)),
        ("iron", (-2, -2), (-1, 1), (21, 21)),
        ("iron", (2, 2), (-1, 1), (21, 21)),
        ("iron", (-2, -2), (-2, -2), (22, 22)),
        ("iron", (2, 2), (-2, -2), (22, 22)),
        ("iron", (-2, -2), (2, 2), (22, 22)),
        ("iron", (2, 2), (2, 2), (22, 22)),
        ("iron", (0, 0), (-2, -2), (22, 22)),
        ("glow", (0, 0), (-3, -3), (21, 21)),
    )
    horns = both(blocks(("boneShade", (5, 5), (0, 0), (18, 19)), ("boneShade", (6, 6), (1, 1), (20, 21)), ("boneDark", (7, 7), (2, 2), (22, 22))))  # noqa: F821
    wings = both(blocks(("membrane", (10, 10), (1, 4), (7, 12)), ("bone", (10, 10), (0, 0), (7, 13)), ("bone", (11, 11), (0, 0), (14, 14))))  # noqa: F821
    feet = both(blocks(("bone", (2, 4), (-6, -4), (0, 0)), ("ink", (2, 4), (-7, -7), (0, 0))))  # noqa: F821
    tail = blocks(("bone", (0, 0), (9, 10), (2, 3)), ("glow", (0, 0), (11, 11), (3, 4)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "bone": "#EDE4CC", "boneShade": "#CFC3A3", "boneDark": "#A89A7A", "ink": "#1A1420", "glow": "#4CFF6A",
        "white": "#FFFFFF", "iron": "#7E7C92", "membrane": "#4A3A66",
    }
    return egg("BoneDragon", colors, paint, {**crown, **horns, **wings, **feet, **tail})  # noqa: F821


EGGS.update({  # noqa: F821
    "LittleSkeleton": little_skeleton,
    "SheetGhost": sheet_ghost,
    "StitchedZombie": stitched_zombie,
    "PumpkinScarecrow": pumpkin_scarecrow,
    "LittleVampire": little_vampire,
    "WhiteLady": white_lady,
    "HeadlessRider": headless_rider,
    "BoneDragon": bone_dragon,
})
