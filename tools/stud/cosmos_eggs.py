# Œufs du Cosmos (kit tools/stud/egg_kit.py, à lancer après eggs.py). Mêmes règles que eggs.py.


def little_alien():
    # Petit extraterrestre : l'œuf est sa grosse tête vert citron, museau clair et grand sourire à deux quenottes, joues
    # roses, taches bleu-vert ; ses trois yeux sur tiges dépassent du haut, ses antennes à boule rose des côtés
    smile = decal([  # noqa: F821
        "kkwwkkwwkk",
        "kkwwkkwwkk",
        ".kkkkkkkk.",
        ".kkttttkk.",
        "..ktttkk..",
    ], -5, 9, {"k": "maw", "w": "white", "t": "tongue"})
    spots = [(112, 0.6), (150, 0.36), (168, 0.72), (84, 0.3)]

    def paint(angle, h, i, j, k):
        got = seen(smile, i, j, k)  # noqa: F821
        if got:
            return got
        a = abs(angle)
        if math.hypot((a - 46) / 9, (h - 0.5) / 0.065) < 1:  # joues
            return "tongue"
        if math.hypot(a / 50, (h - 0.36) / 0.2) < 1:  # museau
            return "belly"
        if spot(angle, h, spots, 1.9):  # noqa: F821
            return "spot"
        return "shade" if k < 2 else "skin"

    def eye(x, z, r, lid):
        # Boule blanche coiffée de vert, pupille ronde devant avec son reflet
        out = ball((x, -1, z), r, "white")  # noqa: F821
        out = {c: "skin" if c[2] + 0.5 > z + r * lid else v for c, v in out.items()}
        y = min(c[1] for c in out)
        for i in (-1, 0):
            for k in (-1, 0):
                out[(int(x) + i, y - 1, int(z) + k)] = "ink"
        for i, k in ((-2, -1), (-2, 0), (1, -1), (1, 0), (-1, -2), (0, -2), (-1, 1), (0, 1)):
            cell = (int(x) + i, y, int(z) + k)
            if cell in out:
                out[cell] = "ink"
        out[(int(x) - 1, y - 1, int(z))] = "white"
        return out

    stalks = blocks(("shade", (-1, 0), (-2, -1), (19, 22)), ("shade", (-6, -5), (-2, -1), (16, 19)), ("shade", (4, 5), (-2, -1), (16, 19)))  # noqa: F821
    rods = both(blocks(("shade", (8, 9), (0, 1), (13, 13)), ("shade", (10, 10), (0, 1), (13, 14)), ("shade", (11, 11), (0, 1), (14, 16))))  # noqa: F821
    bulbs = both(ball((12, 1, 18), 1.8, "glow"))  # noqa: F821
    feet = both(blocks(("shade", (1, 4), (-7, -2), (0, 0)), ("belly", (1, 1), (-8, -8), (0, 0)), ("belly", (3, 3), (-8, -8), (0, 0))))  # noqa: F821
    colors = {
        "skin": "#9FE02B", "shade": "#74B81F", "belly": "#E6F79A", "spot": "#2BA39B", "white": "#FFFFFF", "ink": "#171425",
        "glow": "#FF4FC3", "maw": "#5A1440", "tongue": "#FF7FA8",
    }
    return egg("LittleAlien", colors, paint, {**stalks, **rods, **bulbs, **feet, **eye(5, 21, 2.7, 0.05), **eye(-5, 21, 2.7, 0.2), **eye(0, 25, 3.2, 0.2)})  # noqa: F821


EGGS = {"LittleAlien": little_alien}
