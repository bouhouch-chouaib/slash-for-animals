# Œufs du Japon féodal (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def haunted_umbrella():
    # Parapluie hanté : le parapluie refermé en boule. Papier violet, capuchon foncé et bande crème qui fait le tour,
    # huit baleines de bambou finies par une perle rose ; devant, l'œil énorme en relief sous sa paupière de travers, la
    # bouche et la langue trop longue ; au sommet, la pointe du manche et son nœud rouge
    mouth = decal([  # noqa: F821
        ".kkkkkkkk.",
        ".kwkkkkkk.",
    ], -5, 6, {"k": "ink", "w": "white"})

    def paint(angle, h, i, j, k):
        hit = seen(mouth, i, j, k)  # noqa: F821
        if hit:
            return hit
        if k >= 18:
            return "dark"
        # Baleines, sauf celle que cache le visage
        off = abs((angle + 22.5) % 45 - 22.5)
        if abs(angle) > 30 and k > 2 and off * radius(h) * 0.01745 < 0.75:  # noqa: F821
            return "wood"
        return "cream" if 4 <= k <= 7 else "dark" if k <= 3 else "paper"

    eye = stamp([  # noqa: F821
        "..wwwwww..",
        ".wwppppww.",
        ".wpsskkpw.",
        "wwpsskkpww",
        "wwpkkkkpww",
        ".wpkkkkpw.",
        ".wwppppww.",
        "..wwwwww..",
    ], -5, 15, {"w": "white", "p": "iris", "k": "ink", "s": "white"})
    lid = stamp([  # noqa: F821
        ".ddddd....",
        "dddddddddd",
        "......dddd",
    ], -5, 17, {"d": "dark"}, depth=2)
    tongue = stamp(["ttt", "tTt", "tTt", "tTt", "ttt"], 0, 5, {"t": "tongue", "T": "tongueDark"}, depth=2)  # noqa: F821
    drops = {}
    for n in range(1, 8):
        a = math.radians(n * 45)  # noqa: F821
        r = radius(0.1) + 0.6  # noqa: F821
        drops.update(ball((math.sin(a) * r, -math.cos(a) * r, 2.0), 1.15, "tongue"))  # noqa: F821
    tip = blocks(("red", (-2, 1), (-2, 1), (20, 20)), ("wood", (-1, 0), (-1, 0), (21, 23)))  # noqa: F821
    colors = {
        # 10 couleurs au plus (la texture en a 11 avec le dedans)
        "paper": "#8A4BD2", "dark": "#572A96", "cream": "#FFEFD2", "wood": "#B9793F", "ink": "#0B0E1A", "white": "#FFFFFF",
        "iris": "#A66BEA", "tongue": "#FF7FA6", "tongueDark": "#DB5580", "red": "#E0452B",
    }
    return egg("HauntedUmbrella", colors, paint, {**drops, **eye, **lid, **tongue, **tip})  # noqa: F821


EGGS = {"HauntedUmbrella": haunted_umbrella}
