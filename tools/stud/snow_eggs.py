# Œufs de l'événement « Tempête de neige » (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def icicle_hedgehog():
    # Hérisson-glaçon : lui roulé en boule. Devant, son masque blanc, son regard froncé et son museau ; tout autour et
    # derrière, des piquants de glace en relief ; en haut, sa plaque de neige
    face = decal(mirror([  # noqa: F821
        "fbb..",
        "fkwk.",
        "ffkk.",
        "fff..",
    ]), -5, 13, {"f": "face", "b": "brow", "k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 42 and 5 <= k <= 13:
            return "face"
        if k <= 3:
            return "belly"
        if k >= 18:
            return "white"
        return "fur"

    spikes = {}
    for n, (angle, k) in enumerate([(a, z) for z in (6, 10, 14) for a in range(70, 291, 24)]):
        t = math.radians(angle + (12 if k == 10 else 0))
        r = radius((k + 0.5) / LAYERS)  # noqa: F821
        for d in range(4):
            spot_ = (math.floor(math.sin(t) * (r + d)), math.floor(-math.cos(t) * (r + d)), k + d // 2)
            spikes[spot_] = ("iceDark", "ice", "iceLight", "glow" if n % 3 == 0 else "iceLight")[d]
    crest = blocks(  # noqa: F821
        ("ice", (-1, 0), (1, 2), (19, 21)), ("iceLight", (-1, 0), (2, 2), (22, 23)), ("ice", (-4, -3), (2, 3), (18, 20)),
        ("iceLight", (-4, -4), (3, 3), (21, 21)), ("ice", (2, 3), (2, 3), (18, 20)), ("iceLight", (3, 3), (3, 3), (21, 21)),
    )
    nose = stamp(["kk", "kk"], -1, 10, {"k": "ink"}, depth=2)  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "fur": "#3B4F7A", "face": "#EAF4FF", "belly": "#C9DCF2", "ice": "#62B8EC", "iceLight": "#BFEBFF", "iceDark": "#2E78BE",
        "glow": "#3FE4FF", "brow": "#22304E", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("IcicleHedgehog", colors, paint, {**spikes, **crest, **nose})  # noqa: F821


def blizzard_yak():
    # Yack du blizzard : lui roulé en boule, laine brune. En haut, son manteau de neige qui coule ; devant, ses yeux
    # d'aurore sous la frange, son mufle clair ; sur les côtés, ses cornes de glace qui remontent ; en bas, mèches givrées
    face = decal(mirror([  # noqa: F821
        "dbbbd",
        "dggbd",
        "dddd.",
        "mmm..",
        "mnm..",
        "mmm..",
    ]), -5, 13, {"d": "woolDark", "b": "ink", "g": "glow", "m": "muzzle", "n": "ink"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17 - (i * 5 + j * 3) % 4:
            return "white"
        if k <= 1 + (i * 3 + j * 7) % 3:
            return "frost"
        return "woolDark" if (i + j * 2) % 4 == 0 else "wool"

    horns = both(blocks(  # noqa: F821
        ("hornDark", (7, 9), (-3, -2), (14, 15)), ("horn", (10, 11), (-3, -2), (14, 16)), ("glow", (11, 12), (-3, -2), (17, 17)),
        ("horn", (11, 12), (-3, -2), (18, 19)), ("ice", (11, 11), (-3, -3), (20, 22)),
    ))
    snow = blocks(("white", (-3, 2), (-3, 2), (20, 20)), ("white", (-2, 1), (-1, 1), (21, 21)))  # noqa: F821
    colors = {
        "wool": "#5A3B34", "woolDark": "#3E2825", "frost": "#CFE3F5", "muzzle": "#B99A8A", "horn": "#5FAEE6", "hornDark": "#2F6FB0",
        "ice": "#C6EEFF", "glow": "#57FFB0", "ink": "#0B0E1A", "white": "#FFFFFF",
    }
    return egg("BlizzardYak", colors, paint, {**horns, **snow})  # noqa: F821


EGGS.update({"IcicleHedgehog": icicle_hedgehog, "BlizzardYak": blizzard_yak})  # noqa: F821
