# Œufs de mutation de la boutique (demande de Chouaib du 23 déc. 2026 ; Config/Products.Eggs) : l'œuf Arc-en-ciel et
# l'œuf Diamant. Kit tools/stud/egg_kit.py, à lancer après eggs.py ; import par tools/stud/import-eggs.lua.
# Ils ne ressemblent à aucune espèce : on ne sait pas quel animal du biome va en sortir, seulement sa mutation.


def rainbow_egg():
    # Un arc-en-ciel qui s'enroule en spirale autour de la coquille, posé sur des nuages ; une étoile d'or au sommet et
    # une autre en relief sur le devant
    bands = ["red", "orange", "yellow", "green", "blue", "violet"]
    wide = 2  # hauteur d'une bande, en briques

    def paint(angle, h, i, j, k):
        # Un tour complet monte d'un arc-en-ciel entier : la spirale se referme sans cassure
        v = k + (angle + 180) / 360 * wide * len(bands)
        return bands[int(v // wide) % len(bands)]

    clouds = {}
    for n in range(9):
        deg = n * 40 + 12
        t = math.radians(deg)
        reach, size = 7.4 + (n % 2) * 0.5, 2.6 + (n % 3) * 0.45
        clouds.update(ball((math.sin(t) * reach, -math.cos(t) * reach, 1.0), size, "cloud", squash=0.85))  # noqa: F821
    for (i, j, k) in list(clouds):
        if k == 0:
            clouds[(i, j, k)] = "cloudShade"
    star = [
        "....gg....",
        "....gg....",
        "...gllg...",
        "gggllllggg",
        ".gllllllg.",
        "..gllllg..",
        "..gllllg..",
        ".gllggllg.",
        ".ggg..ggg.",
    ]
    key = {"g": "gold", "l": "light"}
    badge = stamp(star, -5, 14, key)  # noqa: F821
    top = sprite(star, -5, 28, (-1, 0), key)  # noqa: F821
    foot = blocks(("gold", (-1, 0), (-1, 0), (19, 20)))  # noqa: F821
    colors = {
        "red": "#FF3B4E", "orange": "#FF8A1F", "yellow": "#FFDC3A", "green": "#3FE060", "blue": "#2E9BFF", "violet": "#A24BFF",
        "cloud": "#FFFFFF", "cloudShade": "#CFE3FF", "gold": "#FFB300", "light": "#FFF08A",
    }
    return egg("RainbowEgg", colors, paint, {**foot, **top, **badge, **clouds})  # noqa: F821


def diamond_egg():
    # Coquille taillée : de grandes facettes en triangle, chacune d'un seul bleu. Un diamant brillant au sommet, un autre
    # en relief sur le devant ; des cristaux clairs poussent au pied
    sides = 8  # facettes par tour
    floors = [(0, 7), (7, 14), (14, 20)]  # étages, en briques

    def paint(angle, h, i, j, k):
        n = next(q for q, (low, high) in enumerate(floors) if low <= k < high)
        low, high = floors[n]
        up = (k + 0.5 - low) / (high - low)  # 0 en bas de l'étage, 1 en haut
        turn = ((angle + 180) / 360 * sides + (0.5 if n == 1 else 0)) % sides
        if abs(turn % 1 - 0.5) * 2 > 1 - up:  # le triangle voisin, tête en bas
            return ("sky", "blue")[int(turn + 0.5) % 2]
        return ("navy", "deep")[int(turn) % 2]

    gem = [
        "..llwwwwpp..",
        ".lwwllllppp.",
        "lwwllllllppb",
        "wwwwwwwwwwww",
        "llllppppssbb",
        ".lllppppsbb.",
        "..llpppsbb..",
        "...lppsbb...",
        "....lpsb....",
        ".....pb.....",
    ]
    small = [
        "..nnnnnnnn..",
        ".nlwwwwwppn.",
        "nlwwlllllppn",
        "nwwwwwwwwwwn",
        "nllllppppssn",
        ".nlllpppssn.",
        "..nllppssn..",
        "...nlppsn...",
        "....nlsn....",
        ".....nn.....",
    ]
    key = {"w": "edge", "l": "ice", "p": "pale", "s": "sky", "b": "blue", "n": "line"}
    badge = stamp(small, -6, 14, key)  # noqa: F821
    top = sprite(gem, -6, 29, (-2, 1), key)  # noqa: F821
    # Le diamant du sommet est rond vu de dessus : ses coins avant et arrière sont coupés
    top = {(i, j, k): r for (i, j, k), r in top.items() if not (j in (-2, 1) and (i, j + (1 if j == -2 else -1), k) in top and ((i - 1, j, k) not in top or (i + 1, j, k) not in top))}
    foot = {}
    for deg, tall in ((42, 6), (80, 4), (128, 7), (180, 5), (232, 6), (280, 4), (318, 7)):
        t = math.radians(deg)
        foot.update(crystal(math.sin(t) * 7.6, -math.cos(t) * 7.6, 0, tall, "edge", "pale", lean=math.sin(t) * 0.5, side=-math.cos(t) * 0.5))  # noqa: F821
    colors = {
        "edge": "#FFFFFF", "ice": "#D2F6FF", "pale": "#98E9FF", "sky": "#4CC4FF", "blue": "#2C98FA", "deep": "#1F74E6", "navy": "#1A57C4", "line": "#0E3487",
    }
    return egg("DiamondEgg", colors, paint, {**foot, **top, **badge})  # noqa: F821


EGGS.update({"RainbowEgg": rainbow_egg, "DiamondEgg": diamond_egg})  # noqa: F821
