# Œufs de l'event de Noël (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def wreath_robin():
    # Rouge-gorge à la couronne : lui roulé en boule. Masque orange et bec devant, ventre crème en bas ; autour de l'œuf, sa
    # couronne de houx en relief, ses baies et son nœud ; un brin de houx en haut, la queue derrière
    face = decal(mirror([  # noqa: F821
        ".bbb.",
        "okwk.",
        "ookk.",
        "ooooo",
        "ooooo",
    ]), -5, 16, {"o": "breast", "b": "dark", "k": "ink", "w": "cream"})

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if abs(angle) < 48 and 3 < k <= 16:
            return "breast"
        if k <= 3:
            return "cream"
        return "edge" if abs(angle) < 60 and k <= 16 else "dark" if (i + j * 2 + k) % 5 == 0 else "back"

    def leaves(angle, h):
        return "leafLight" if int((angle + 180) / 15 + h * 20) % 3 == 0 else "leaf"

    ring = bump(lambda a, h: 0.33 - 0.05 * (int((a + 180) / 12) % 2) < h < 0.46 + 0.05 * (int((a + 180) / 12) % 2), leaves)  # noqa: F821
    full = solid()  # noqa: F821
    # Deuxième épaisseur au milieu de la couronne, et les baies par-dessus
    thick_ = {}
    for i, j, k in list(ring):
        for (p, q, _r), _c in FACES[:4]:  # noqa: F821
            cell = (i + p, j + q, k)
            if cell not in full and cell not in ring and k in (7, 8) and where(*cell)[2] > where(i, j, k)[2]:  # noqa: F821
                a = around(where(*cell)[0])  # noqa: F821
                thick_[cell] = "berry" if a % 45 > 33 else leaves(a, 0.5)
    bow = stamp(mirror([".bb", "bbb", "bbb", ".b.", ".bb"]), -3, 9, {"b": "berry"}, depth=4)  # noqa: F821
    beak = stamp(["kk", "kk"], -1, 13, {"k": "ink"}, depth=2)  # noqa: F821
    sprig = {
        **both(blocks(("leaf", (1, 3), (-2, 1), (20, 20)), ("leafLight", (3, 5), (-1, 0), (21, 21)), ("leaf", (5, 6), (-1, 0), (22, 22)))),  # noqa: F821
        **blocks(("berry", (-2, 1), (-2, -1), (21, 21)), ("berry", (-1, 0), (-1, 0), (22, 22))),  # noqa: F821
    }
    tail = blocks(("dark", (-2, 1), (8, 9), (11, 12)), ("back", (-2, 1), (9, 10), (13, 14)), ("dark", (-2, 1), (10, 11), (15, 15)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "back": "#7A5A3C", "dark": "#573D29", "breast": "#FF7A2A", "edge": "#8FA6C0", "cream": "#FFF0D8", "leaf": "#1F8A3C",
        "leafLight": "#4FBF55", "berry": "#E8203E", "ink": "#0B0E1A",
    }
    return egg("WreathRobin", colors, paint, {**ring, **thick_, **tail, **beak, **bow, **sprig})  # noqa: F821


def fir_moose():
    # Élan-sapin : lui roulé en boule, robe brune. Devant, ses yeux d'ambre et son gros mufle sable ; en haut, un manteau de
    # neige et ses deux bois en sapins ; la guirlande d'ampoules fait le tour, en festons
    face = decal(mirror([  # noqa: F821
        "fdddd",
        "ffkyd",
        "ffff.",
    ]), -5, 14, {"f": "fur", "d": "dark", "k": "ink", "y": "amber"})

    def swag(a):
        # Hauteur (briques) de la guirlande selon l'angle : cinq festons, plus basse devant
        return 5 + round(1.6 * abs(math.cos(math.radians(around(a) * 2.5))))  # noqa: F821

    def paint(angle, h, i, j, k):
        hit = seen(face, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 17 - (i * 5 + j * 3) % 3:
            return "snow"
        if k <= 1:
            return "dark"
        if k <= 3:
            return "sand"
        return "dark" if (i + j * 2) % 4 == 0 else "fur"

    def lamp(a, h):
        n = int(around(a) / 9)  # noqa: F821
        return ("amber", "berry", "blue")[n // 2 % 3] if n % 2 else "firDark"

    wire = bump(lambda a, h: int(h * 20) == swag(a), lamp)  # noqa: F821
    muzzle = stamp(mirror(["ss.", "sss", "sks", "sss", "sss", "dd."]), -3, 11, {"s": "sand", "k": "ink", "d": "dark"}, depth=3)  # noqa: F821
    # Un bois par côté : une branche, un grand sapin et un petit, neige à la pointe
    antlers = both(blocks(  # noqa: F821
        ("dark", (4, 6), (-1, 0), (17, 18)), ("dark", (7, 9), (-1, 0), (18, 19)),
        ("firDark", (4, 8), (-2, 1), (20, 20)), ("fir", (5, 7), (-2, 1), (21, 21)), ("firDark", (4, 8), (-1, 0), (22, 22)), ("fir", (5, 7), (-1, 0), (23, 24)),
        ("snow", (6, 6), (-1, 0), (25, 26)), ("fir", (10, 12), (-1, 0), (18, 19)), ("firDark", (10, 12), (-1, 0), (20, 20)), ("snow", (11, 11), (-1, 0), (21, 22)),
        ("amber", (4, 4), (-3, -3), (20, 20)), ("berry", (8, 8), (-3, -3), (20, 20)), ("blue", (6, 6), (-2, -2), (23, 23)),
    ))
    colors = {
        "fur": "#6A4634", "dark": "#472E26", "sand": "#D3BB9A", "fir": "#2F9650", "firDark": "#145634", "snow": "#F6FBFF",
        "amber": "#FFC02E", "berry": "#FF3048", "blue": "#38A8FF", "ink": "#0B0E1A",
    }
    return egg("FirMoose", colors, paint, {**wire, **antlers, **muzzle})  # noqa: F821


EGGS.update({"WreathRobin": wreath_robin, "FirMoose": fir_moose})  # noqa: F821
