# Œuf des bêtes-lames (kit tools/stud/egg_kit.py, à lancer après eggs.py). UN SEUL œuf pour les trois : celui de la
# boutique. Une boule d'acier sombre fendue de rouge, une épée plantée au sommet.


def blade_egg():
    # Coquille en chevrons d'acier, comme des lames qui se chevauchent ; au milieu du devant une grande fissure rouge,
    # d'autres plus fines sur les côtés. Dans le haut, l'épée : sa lame s'enfonce, garde d'or, poignée rouge.
    # Une couronne d'éclats de lame autour
    crack = decal([  # noqa: F821
        ".....r......",
        ".....rr.....",
        "......r.....",
        ".....rr..r..",
        ".r..rr...r..",
        ".rr.r..rrr..",
        "..rrrrrr....",
        "....rr......",
        "....r.......",
        "...rr.......",
        "...r........",
        "..rr........",
        "..r.........",
    ], -6, 17, {"r": "glow"})

    def paint(angle, h, i, j, k):
        if seen(crack, i, j, k):  # noqa: F821
            return "glow"
        a = abs(angle)
        zig = 9 * (abs(k % 6 - 3) / 1.5 - 1)
        # Fissures des côtés et du dos : des lignes brisées
        for center, low, high in ((88, 0.3, 0.8), (150, 0.15, 0.6)):
            if low < h < high and abs(a - center - zig) < 5:
                return "glow"
        # Chevrons : huit pointes de lame par rang, un bord clair et l'ombre juste dessous
        u = abs(((angle + 180 + 22.5) % 45) / 22.5 - 1)
        phase = (k + 2 - round((1 - u) * 3)) % 7
        if phase == 0:
            return "edgeShade"
        if phase == 6:
            return "dark"
        return "steel" if phase < 3 else "shade"

    # L'épée, plantée droit, vue de face : deux briques d'épaisseur
    sword = sprite([  # noqa: F821
        "...gg...",
        "...gg...",
        "...rr...",
        "...cc...",
        "...rr...",
        "...cc...",
        "g..gg..g",
        "gggggggg",
        "...gg...",
        "..eese..",
        "..eese..",
        "..eese..",
        "..eese..",
    ], -4, 31, (-1, 0), {"g": "gold", "r": "cloth", "c": "dark", "e": "edge", "s": "shade"})
    shards = {}
    for deg, tall in ((35, 5), (-35, 4), (90, 5), (-90, 6), (145, 5), (-145, 4)):
        t = math.radians(deg)
        x, y = math.sin(t) * 5.2, -math.cos(t) * 5.2
        shards.update(crystal(x, y, 15, tall, "edge", "shade", lean=math.sin(t) * 0.45, side=-math.cos(t) * 0.45))  # noqa: F821
    colors = {
        "steel": "#66738F", "shade": "#505B75", "dark": "#2E3448", "glow": "#FF2A36", "edge": "#E6EEFC", "edgeShade": "#98A6C2",
        "gold": "#F2B533", "cloth": "#C4203A",
    }
    return egg("Blade", colors, paint, {**shards, **sword})  # noqa: F821


EGGS.update({"Blade": blade_egg})  # noqa: F821
