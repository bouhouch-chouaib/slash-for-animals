"""Les animaux de la V0, décrits en voxels (doc 05 §3 pour le signe distinctif de chacun).

Chaque fonction rend un `voxel.Animal`. Repère : x = droite, y = avant, z = haut, pieds à z = 0.
Règles (doc 03 §4) : tête = 35 à 45 % de la hauteur, 4 couleurs principales au plus, yeux 2×2 avec
reflet, jamais au bord du visage, silhouette reconnaissable en ombre noire.
"""

from voxel import Animal


def chick():
    """Poussin (Commun) : boule jaune, crête orange."""
    a = Animal("Chick", {"Y": "#FFD93B", "D": "#F2A81B", "O": "#FF7A1A"}, "petit")
    a.egg = ["Y", "O"]

    foot = a.piece("LegFL", pivot=(-2, 1, 1))
    foot.box((-3, 0, 0), (-1, 3, 1), "O")  # pattes plates qui dépassent devant
    a.mirror("LegFL", "LegFR")

    body = a.piece("Body", pivot=(0, 0, 2))
    body.box((-3, -2, 1), (3, 2, 2), "Y")  # dessous arrondi
    body.box((-4, -3, 2), (4, 3, 4), "Y")
    body.box((-5, -2, 2), (-4, 1, 4), "D", mirror=True)  # ailes

    tail = a.piece("Tail", pivot=(0, -3, 3))
    tail.box((-1, -4, 2), (1, -3, 4), "D")
    tail.box((-1, -5, 3), (1, -4, 4), "D")

    head = a.piece("Head", pivot=(0, 0, 4))
    head.box((-4, -3, 4), (4, 4, 7), "Y")
    head.box((-3, -2, 7), (3, 3, 8), "Y")  # dessus arrondi
    head.eyes(1, 3, 5)
    head.box((-1, 4, 4), (1, 5, 5), "O")  # bec, sous les yeux
    head.box((-1, -1, 8), (1, 2, 9), "O")  # crête
    head.box((-1, 0, 9), (1, 1, 10), "O")
    return a


def fox():
    """Renard (Rare) : queue énorme à bout blanc ; accessoire de rareté : un foulard."""
    a = Animal("Fox", {"O": "#FF7A1A", "W": "#FFF1DC", "K": "#3B2A2A", "T": "#19C2B0"}, "moyen")
    a.egg = ["O", "W", "K"]

    front = a.piece("LegFL", pivot=(-2, 3, 2))
    front.box((-3, 2, 0), (-1, 4, 2), "K")  # chaussettes sombres
    a.mirror("LegFL", "LegFR")
    back = a.piece("LegBL", pivot=(-2, -3, 2))
    back.box((-3, -4, 0), (-1, -2, 2), "K")
    a.mirror("LegBL", "LegBR")

    body = a.piece("Body", pivot=(0, 0, 4))
    body.box((-3, -4, 2), (3, 5, 6), "O")
    body.paint((-2, -3, 2), (2, 4, 3), "W")  # ventre
    body.paint((-2, 4, 2), (2, 5, 5), "W")  # poitrail
    body.box((-4, 3, 5), (4, 5, 6), "T")  # foulard autour du cou
    body.box((-3, 5, 5), (3, 6, 6), "T")
    body.box((-2, 5, 4), (2, 6, 5), "T")  # pointe du foulard sur le poitrail
    body.box((-1, 5, 3), (1, 6, 4), "T")

    tail = a.piece("Tail", pivot=(0, -4, 4))
    tail.box((-2, -6, 3), (2, -4, 7), "O")
    tail.box((-3, -10, 4), (3, -6, 10), "O")  # panache
    tail.box((-3, -13, 6), (3, -10, 12), "W")  # bout blanc
    tail.box((-2, -14, 7), (2, -13, 11), "W")
    tail.box((-1, -15, 8), (1, -14, 10), "W")

    head = a.piece("Head", pivot=(0, 4, 6))
    head.box((-4, 2, 6), (4, 8, 13), "O")
    head.paint((-4, 7, 6), (4, 8, 8), "W")  # bas du visage
    head.box((-5, 5, 6), (-4, 7, 8), "W", mirror=True)  # joues touffues
    head.box((-2, 8, 6), (2, 10, 9), "W")  # museau
    head.paint((-1, 9, 8), (1, 10, 9), "K")  # truffe
    head.eyes(1, 7, 9)
    head.box((-4, 4, 13), (-2, 6, 15), "O", mirror=True)  # oreilles pointues
    head.box((-4, 4, 15), (-3, 6, 16), "K", mirror=True)
    return a


def sun_lion():
    """Lion solaire (Légendaire) : crinière orange en disque, halo de rayons lumineux."""
    a = Animal(
        "SunLion",
        {"T": "#F2B544", "C": "#FFE9B8", "M": "#FF7A1A", "R": "#D9441B", "G": "#FFE45C"},
        "geant",
    )
    a.egg = ["T", "M", "G"]

    front = a.piece("LegFL", pivot=(-4, 7, 5))
    front.box((-6, 5, 0), (-2, 9, 5), "T")
    front.paint((-6, 5, 0), (-2, 9, 2), "C")
    front.box((-6, 9, 0), (-2, 10, 1), "C")  # doigts
    a.mirror("LegFL", "LegFR")
    back = a.piece("LegBL", pivot=(-4, -6, 5))
    back.box((-6, -8, 0), (-2, -4, 5), "T")
    back.paint((-6, -8, 0), (-2, -4, 2), "C")
    back.box((-6, -4, 0), (-2, -3, 1), "C")
    a.mirror("LegBL", "LegBR")

    body = a.piece("Body", pivot=(0, 0, 10))
    body.box((-6, -9, 5), (6, 9, 15), "T")
    body.paint((-4, -8, 5), (4, 8, 6), "C")  # ventre
    body.box((-3, 9, 8), (3, 10, 10), "R")  # touffe du poitrail, en pointe
    body.box((-2, 9, 7), (2, 10, 8), "R")
    body.box((-1, 9, 6), (1, 10, 7), "R")

    tail = a.piece("Tail", pivot=(0, -9, 13))
    tail.box((-1, -12, 12), (1, -9, 14), "T")
    tail.box((-1, -14, 12), (1, -12, 19), "T")
    tail.box((-2, -15, 19), (2, -11, 23), "M")  # toupet
    tail.box((-1, -14, 23), (1, -12, 24), "R")

    head = a.piece("Head", pivot=(0, 9, 15))
    head.ball((-9, 6, 10), (9, 11, 28), "M", flat="y")  # crinière : disque derrière le visage
    head.ball((-8, 11, 11), (8, 13, 27), "R", flat="y")  # collerette sombre
    head.box((-6, 9, 14), (6, 17, 25), "T")  # visage
    head.box((-3, 17, 14), (3, 19, 19), "C")  # museau
    head.paint((-1, 18, 18), (1, 19, 19), "R")  # truffe
    head.eyes(3, 16, 20)
    head.box((-6, 13, 25), (-3, 15, 27), "T", mirror=True)  # oreilles rondes
    head.paint((-5, 14, 25), (-4, 15, 26), "R", mirror=True)

    halo = a.piece("Glow", pivot=(0, 9, 19), parent="Head", neon="G")  # rayons du soleil
    halo.box((-1, 8, 28), (1, 10, 33), "G")  # haut
    halo.box((3, 8, 27), (5, 10, 29), "G", mirror=True)
    halo.box((6, 8, 25), (8, 10, 27), "G", mirror=True)  # diagonale haute
    halo.box((7, 8, 26), (9, 10, 28), "G", mirror=True)
    halo.box((8, 8, 27), (10, 10, 29), "G", mirror=True)
    halo.box((9, 8, 28), (11, 10, 30), "G", mirror=True)
    halo.box((8, 8, 22), (10, 10, 24), "G", mirror=True)
    halo.box((9, 8, 18), (14, 10, 20), "G", mirror=True)  # côtés
    halo.box((8, 8, 14), (10, 10, 16), "G", mirror=True)
    halo.box((6, 8, 11), (8, 10, 13), "G", mirror=True)  # diagonale basse
    halo.box((7, 8, 10), (9, 10, 12), "G", mirror=True)
    halo.box((8, 8, 9), (10, 10, 11), "G", mirror=True)
    return a


# Espèce → fonction ; l'ordre est celui de Config/Animals
ALL = {"Chick": chick, "Fox": fox, "SunLion": sun_lion}
