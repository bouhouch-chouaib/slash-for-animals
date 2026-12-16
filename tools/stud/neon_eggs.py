# Œufs de la Ville néon (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def glitch_cat():
    # Chat glitch : lui roulé en boule, noir-violet. Devant, ses grands yeux carrés cyan à pupille fendue, son nez
    # magenta, ses moustaches cyan ; sur les côtés, des lignes de balayage cyan à sa gauche et magenta à sa droite ; des
    # pixels cyan et magenta semés ; en haut, ses oreilles en escalier ; derrière, sa queue en zigzag au bout cyan
    face = decal([  # noqa: F821
        ".wgg..wgg.",
        ".gkg..gkg.",
        ".gkg..gkg.",
        "....mm....",
        "...k..k...",
        "....kk....",
    ], -5, 14, {"w": "white", "g": "glow", "k": "ink", "m": "magenta"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k in (10, 11) and 52 < abs(angle) < 72:
            return "glow"
        if 70 < angle < 125 and k in (8, 15):
            return "glow"
        if -125 < angle < -70 and k in (6, 13):
            return "magenta"
        if abs(angle) < 35 and k <= 6:
            return "furLight"
        if (i * 7 + j * 13 + k * 5) % 37 == 0:
            return "glow" if k % 2 else "magenta"
        return "fur"

    ears = both(blocks(  # noqa: F821
        ("fur", (2, 5), (-1, 0), (18, 19)), ("fur", (3, 5), (-1, 0), (20, 20)), ("fur", (4, 5), (-1, 0), (21, 21)),
        ("magenta", (3, 4), (-2, -2), (19, 20)),
    ))
    tail = blocks(  # noqa: F821
        ("fur", (-1, 0), (9, 9), (5, 9)), ("fur", (-1, 0), (10, 10), (9, 11)), ("glow", (-1, 0), (10, 10), (12, 12)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#2A2340", "furLight": "#433A63", "magenta": "#FF3FD0", "glow": "#3FF4FF", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("GlitchCat", colors, paint, {**ears, **tail})  # noqa: F821


def cable_gremlin():
    # Gremlin des câbles : lui roulé en boule, vert-gris. Devant, ses grands yeux et son sourire plein de dents, son gros
    # nez ; sur le front, ses lunettes de soudeur cerclées d'orange sur leur sangle ; en bas, son débardeur gris et sa
    # ceinture brune ; sur les côtés, ses immenses oreilles pointues terminées par une antenne au voyant vert
    face = decal(mirror([  # noqa: F821
        "..kk.",
        "..kk.",
        ".....",
        "wkwk.",
        "kkkk.",
    ]), -5, 13, {"k": "ink", "w": "white"})
    face[(-4, 13)] = face[(2, 13)] = "white"

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k == 16:
            return "metal"
        if k == 3:
            return "belt"
        if k <= 7:
            return "tank"
        return "skin"

    nose = stamp(["ss", "ss"], -1, 11, {"s": "skin"}, depth=2)  # noqa: F821
    goggles = stamp(mirror([".rrr.", ".rlr.", ".rrr."]), -5, 17, {"r": "rim", "l": "lens"})  # noqa: F821
    ears = both(blocks(  # noqa: F821
        ("skin", (8, 10), (-1, 0), (11, 14)), ("skin", (11, 12), (-1, 0), (12, 13)), ("skin", (13, 14), (-1, -1), (13, 13)),
        ("inner", (9, 12), (-2, -2), (12, 13)),
        ("metal", (14, 14), (-1, -1), (14, 16)), ("glow", (14, 14), (-1, -1), (17, 17)),
    ))
    hair = blocks(("skin", (-1, 0), (0, 1), (20, 21)), ("skin", (0, 0), (2, 2), (20, 20)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#6FA06A", "inner": "#E58A9A", "tank": "#454B5E", "belt": "#6B4A34", "rim": "#E07A2E", "lens": "#22303A",
        "metal": "#B8BCC8", "glow": "#5BFF8A", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("CableGremlin", colors, paint, {**ears, **hair, **nose, **goggles})  # noqa: F821


def neon_mothman():
    # Homme-papillon des enseignes : lui roulé en boule, gris-violet. Devant, ses deux gros yeux rouges cerclés de noir ;
    # au milieu, sa collerette duveteuse lilas ; en bas, son ventre clair ; dans le dos, ses ailes-enseignes noires
    # bordées de magenta, un œil magenta au milieu ; en haut, ses antennes plumeuses
    face = decal([  # noqa: F821
        ".kkk....kkk.",
        "kgggk..kgggk",
        "kgwgk..kgwgk",
        "kgggk..kgggk",
        ".kkk....kkk.",
        "............",
        ".....kk.....",
    ], -6, 17, {"k": "ink", "g": "glow", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k in (9, 10):
            return "fluff"
        if abs(angle) < 35 and k <= 7:
            return "furLight"
        return "fur"

    wings = both(blocks(  # noqa: F821
        ("frame", (6, 11), (2, 3), (9, 17)),
        ("magenta", (6, 11), (1, 1), (17, 17)), ("magenta", (6, 11), (1, 1), (9, 9)), ("magenta", (11, 11), (1, 1), (10, 16)),
        ("magenta", (8, 9), (1, 1), (13, 13)), ("magenta", (8, 8), (1, 1), (12, 14)), ("magenta", (9, 9), (1, 1), (12, 14)),
    ))
    antennas = both(blocks(  # noqa: F821
        ("furLight", (2, 2), (-1, -1), (19, 23)), ("fluff", (1, 3), (-1, -1), (21, 21)), ("fluff", (1, 3), (-1, -1), (23, 23)),
    ))
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#6B5E86", "furLight": "#8E80AA", "fluff": "#D9CCEF", "frame": "#1B1726", "magenta": "#FF3FD0",
        "glow": "#FF2E4A", "ink": "#0B0E1A", "white": "#FFE3E8",
    }
    return egg("NeonMothman", colors, paint, {**wings, **antennas})  # noqa: F821


def sign_genie():
    # Génie d'enseigne : lui roulé en boule, magenta, en hologramme. Devant, sa tête-écran : un écran sombre où son visage
    # s'affiche en pixels clairs (sourcils froncés, yeux, sourire en coin) ; en bas, ses lignes de balayage, un anneau
    # chromé et, tout en bas, sa queue de données violette ; sur les côtés, ses oreilles-ailerons chromées au bout néon ;
    # en haut, son chignon de données néon noué de chrome
    face = decal([  # noqa: F821
        "ssssssssss",
        "sffssssffs",
        "ssfssssfss",
        "sffssssffs",
        "sffssssffs",
        "ssssssssss",
        "ssssssffss",
        "ssffffssss",
        "ssssssssss",
    ], -5, 16, {"s": "screen", "f": "face"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k <= 3:
            return "glow"
        if k == 4:
            return "chrome"
        if k in (6, 8):
            return "scan"
        return "skin"

    ears = both(blocks(  # noqa: F821
        ("chrome", (8, 9), (-1, 0), (12, 13)), ("chrome", (10, 11), (-1, 0), (13, 14)), ("glow", (12, 12), (-1, -1), (15, 15)),
    ))
    topknot = blocks(("chrome", (-1, 0), (-1, 0), (20, 20)), ("glow", (-1, 0), (-1, 0), (21, 23)), ("glow", (-1, 0), (1, 2), (23, 23)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "skin": "#E254B0", "scan": "#FF9BE0", "chrome": "#B8BCC8", "screen": "#1A1030", "face": "#FFE3F7", "glow": "#B66CFF",
    }
    return egg("SignGenie", colors, paint, {**ears, **topknot})  # noqa: F821


def raiju():
    # Raijū : lui roulé en boule, bleu électrique. Devant, ses yeux jaunes perçants sous des arcades froncées, ses crocs
    # blancs ; en bas, son ventre clair ; sur les flancs, un éclair cyan en zigzag ; sur le dos, ses plaques d'acier ; en
    # haut, ses oreilles pointues au dedans cyan et sa crête d'éclairs ; derrière, sa queue en éclair
    face = decal([  # noqa: F821
        "kk......kk",
        ".kyy..yyk.",
        "..yk..ky..",
        "..........",
        "...wkkw...",
        "....kk....",
    ], -5, 15, {"k": "ink", "y": "eye", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if 68 < abs(angle) < 140:
            b = int((abs(angle) - 68) / 12)
            if k in (8 + 2 * (b % 2), 9 + 2 * (b % 2)):
                return "glow"
        if abs(angle) > 150 and k >= 9:
            return "metal" if k % 3 else "metalDark"
        if abs(angle) < 35 and k <= 6:
            return "belly"
        if k <= 3:
            return "furDark"
        return "fur"

    ears = both(blocks(  # noqa: F821
        ("fur", (2, 4), (-1, 0), (18, 19)), ("fur", (3, 4), (-1, 0), (20, 21)), ("fur", (4, 4), (-1, 0), (22, 22)),
        ("glow", (3, 3), (-2, -2), (19, 21)),
    ))
    crest = blocks(  # noqa: F821
        ("glow", (-1, 0), (-2, -1), (20, 21)), ("glow", (-1, 0), (0, 1), (21, 23)), ("glow", (-1, 0), (2, 3), (20, 22)),
    )
    tail = blocks(  # noqa: F821
        ("glow", (-1, 0), (10, 10), (5, 8)), ("glow", (1, 2), (10, 10), (8, 9)), ("glow", (1, 2), (11, 11), (10, 13)),
        ("glow", (-1, 0), (11, 11), (13, 14)), ("glow", (-1, 0), (12, 12), (15, 17)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#2F5BD8", "furDark": "#1F3A9A", "belly": "#BFD9FF", "metal": "#B8BCC8", "metalDark": "#6E7383",
        "glow": "#3FD8FF", "eye": "#FFE14A", "ink": "#0B0E1A", "white": "#F2F6FF",
    }
    return egg("Raiju", colors, paint, {**ears, **crest, **tail})  # noqa: F821


def arcade_minotaur():
    # Minotaure de l'arcade : lui roulé en boule, brun. Devant, ses yeux rouges sous des sourcils froncés, son gros
    # museau clair aux naseaux noirs et son anneau chromé ; en dessous, sa façade de borne violette et son écran où
    # brille un labyrinthe orange ; sur la nuque, sa bosse sombre ; sur les côtés, ses cornes en néon orange sur des
    # bases chromées ; derrière, sa queue à touffe
    face = decal([  # noqa: F821
        "kk........kk",
        ".rr......rr.",
        "............",
        "...mmmmmm...",
        "..mkmmmmkm..",
        "...mmccmm...",
        "....c..c....",
        "..pppppppp..",
        "..psoooosp..",
        "..psossosp..",
        "..pooosoop..",
        "..pppppppp..",
    ], -6, 18, {"k": "ink", "r": "eye", "m": "muzzle", "c": "chrome", "p": "cab", "s": "screen", "o": "glow"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) > 110 and k >= 13:
            return "hump"
        if k == 5:
            return "chrome"
        if k <= 4:
            return "furDark"
        return "fur"

    horns = both(blocks(  # noqa: F821
        ("chrome", (5, 6), (-1, 0), (17, 18)), ("glow", (7, 8), (-1, 0), (18, 18)), ("glow", (9, 9), (-1, 0), (18, 21)),
        ("glow", (8, 8), (-1, 0), (22, 22)),
    ))
    tail = blocks(("furDark", (0, 0), (10, 10), (6, 8)), ("hump", (-1, 1), (11, 11), (4, 6)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#6B3B2A", "furDark": "#47261C", "hump": "#3A1F17", "muzzle": "#B98E72", "chrome": "#B8BCC8",
        "cab": "#3A2466", "screen": "#120A22", "glow": "#FF8A1F", "eye": "#E8203C", "ink": "#0B0E1A",
    }
    return egg("ArcadeMinotaur", colors, paint, {**horns, **tail})  # noqa: F821


def screen_sphinx():
    # Sphinx-écran : lui roulé en boule, chromé. Devant, son visage-écran encadré d'or : deux yeux et une bouche en pixels
    # jaunes ; au-dessus, son némès à rayures noir et or, dont les pans tombent sur les côtés ; en bas, son pectoral d'or ;
    # sur les côtés, ses ailes de circuits noires bordées d'or ; en haut, son uræus au néon ; derrière, sa queue à touffe
    face = decal([  # noqa: F821
        "gggggggggggg",
        "gssssssssssg",
        "gsyyssssyysg",
        "gsyyssssyysg",
        "gssssssssssg",
        "gsssyyyysssg",
        "gssssssssssg",
        "gggggggggggg",
    ], -6, 16, {"g": "gold", "s": "screen", "y": "eye"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17:
            return "black" if k % 2 == 0 else "gold"
        if 38 < abs(angle) < 75 and 8 <= k <= 16:
            return "black" if k % 3 == 0 else "gold"
        if abs(angle) < 50 and k in (6, 7):
            return "gold" if k == 7 else "black"
        if k <= 4:
            return "chromeDark"
        return "chrome"

    wings = both(blocks(  # noqa: F821
        ("black", (7, 8), (2, 6), (9, 15)), ("gold", (7, 8), (2, 6), (16, 16)),
    ))
    extra = blocks(  # noqa: F821
        ("gold", (-1, 0), (-3, -3), (21, 22)), ("glow", (-1, 0), (-4, -4), (22, 22)),
        ("chrome", (-1, 0), (10, 10), (5, 8)), ("gold", (-1, 0), (11, 11), (8, 10)),
    )
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "chrome": "#C9CDD6", "chromeDark": "#80869A", "gold": "#E2B33C", "black": "#1C1B24", "screen": "#0D0C14",
        "eye": "#FFE14A", "glow": "#FFD21F",
    }
    return egg("ScreenSphinx", colors, paint, {**wings, **extra})  # noqa: F821


def giant_mecha():
    # Mécha géant : lui roulé en boule, en plaques noires. Devant, sa visière en V néon rouge sur un masque noir, son
    # menton chromé, et plus bas son cœur-réacteur rouge cerclé de chrome ; une ceinture chromée ; sur les côtés, ses
    # enseignes aux chevrons rouges ; en haut, sa crête et ses antennes chromées ; derrière, ses deux tuyères
    face = decal([  # noqa: F821
        "kkkkkkkkkk",
        "rrkkkkkkrr",
        "krrkkkkrrk",
        "kkrrkkrrkk",
        "kkkrrrrkkk",
        "cccccccccc",
        "cc.cccc.cc",
        "..........",
        "....cc....",
        "...crrc...",
        "...crrc...",
        "....cc....",
    ], -5, 17, {"k": "joint", "r": "glow", "c": "chrome"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if 78 < abs(angle) < 102 and 11 <= k <= 16:
            return "sign" if (k + int(abs(angle) / 6)) % 3 == 0 else "joint"
        if k == 4:
            return "chrome"
        if k <= 3:
            return "chromeDark"
        if (i * 5 + j * 3 + k * 7) % 23 == 0:
            return "armorLight"
        return "armor"

    antennas = both(blocks(("chrome", (3, 3), (0, 2), (20, 21)), ("chrome", (4, 4), (2, 3), (21, 22))))  # noqa: F821
    nozzles = both(blocks(("chrome", (2, 3), (9, 10), (6, 9)), ("glow", (2, 3), (9, 10), (5, 5))))  # noqa: F821
    crest = blocks(("chrome", (0, 0), (-3, 3), (21, 22)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "armor": "#24232B", "armorLight": "#3A3945", "joint": "#15151A", "chrome": "#BFC3CD", "chromeDark": "#747A88",
        "glow": "#FF2238", "sign": "#E8203C",
    }
    return egg("GiantMecha", colors, paint, {**antennas, **nozzles, **crest})  # noqa: F821


EGGS.update({"GlitchCat": glitch_cat, "CableGremlin": cable_gremlin, "NeonMothman": neon_mothman, "SignGenie": sign_genie, "Raiju": raiju, "ArcadeMinotaur": arcade_minotaur, "ScreenSphinx": screen_sphinx, "GiantMecha": giant_mecha})  # noqa: F821
