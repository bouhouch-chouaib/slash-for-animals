# Animaux de la Prairie et leurs œufs (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son
# en-tête pour le lancer. Chaque animal va dans ReplicatedStorage/Assets/Animals/<Id>, son œuf dans
# ReplicatedStorage/Assets/Eggs/<Id>. Ses animations sont dans Config/AnimalAnims.


def chick():
    # Poussin (Commun) : boule jaune, crête orange
    m = new(
        "Chick",
        yellow=fur("#FFE03E"), dark=fur("#FFB524"), belly=flat("#FFF3B4"),
        orange=flat("#FF7A1A"), orange_dark=flat("#E05A10"), blush=flat("#FF9C86"),
    )
    # Corps : petit, rond, ventre clair
    m.box("Body__low", size=(4.6, 4.2, 1.2), at=(0, 0.2, 1.5), role="dark", chamfer=0.45)
    m.box("Body__main", size=(5.8, 5.2, 2.8), at=(0, 0.2, 3.0), role="yellow", chamfer=0.8)
    m.box("Body__belly", size=(3.4, 0.5, 2.3), at=(0, -2.3, 2.75), role="belly", chamfer=0.24)
    # Tête : plus large que le corps, presque un cube arrondi
    m.box("Head__main", size=(6.8, 6.0, 4.4), at=(0, -0.2, 6.2), role="yellow", chamfer=1.0)
    m.box("Head__top", size=(4.8, 4.0, 0.9), at=(0, -0.2, 8.75), role="yellow", taper=0.62)
    eyes(m, 1.95, -3.2, 6.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.0, 0.3, 0.6), at=(s * 2.2, -3.2, 5.2), role="blush", chamfer=0.1)
    # Bec en deux parties, entrouvert
    m.box("Head__beak", size=(1.7, 1.3, 0.8), at=(0, -3.7, 5.7), role="orange", taper=0.8, chamfer=0.15)
    m.box("Head__beak_low", size=(1.2, 0.9, 0.45), at=(0, -3.45, 5.15), role="orange_dark", chamfer=0.1)
    # Crête : trois mèches qui partent en éventail
    m.box("Head__crest", size=(1.0, 1.2, 2.2), at=(0, -0.4, 10.0), role="orange", taper=0.55, chamfer=0.15)
    m.box("Head__crestL", size=(0.9, 1.1, 1.7), at=(0.85, -0.2, 9.5), role="orange", taper=0.5, chamfer=0.12, rot=(0, 32, 0))
    m.box("Head__crestR", size=(0.9, 1.1, 1.7), at=(-0.85, -0.2, 9.5), role="orange", taper=0.5, chamfer=0.12, rot=(0, -32, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Ailes courtes, un peu décollées, la pointe vers l'arrière
        m.box(f"Wing{side}__main", size=(0.9, 3.2, 1.9), at=(s * 3.1, 0.3, 3.2), role="dark", chamfer=0.3, rot=(0, -s * 12, 0))
        m.box(f"Wing{side}__tip", size=(0.7, 1.4, 1.1), at=(s * 3.2, 2.1, 2.9), role="dark", chamfer=0.2, rot=(0, -s * 12, 0))
        # Pattes : cheville fine, pied plat à trois doigts
        m.box(f"LegF{side}__shin", size=(0.7, 0.7, 1.0), at=(s * 1.3, 0.1, 0.75), role="orange_dark")
        m.box(f"LegF{side}__foot", size=(1.5, 1.2, 0.45), at=(s * 1.3, -0.2, 0.225), role="orange", chamfer=0.08)
        for i, dx in enumerate((-0.55, 0.0, 0.55)):
            m.box(f"LegF{side}__toe{i}", size=(0.42, 0.9, 0.4), at=(s * 1.3 + dx, -1.1, 0.2), role="orange")
    # Queue : trois petites plumes relevées en éventail
    m.beam("Tail__mid", start=(0, 2.4, 3.2), end=(0, 4.3, 4.9), role="dark", width=1.1, depth=0.9, taper=0.5)
    for s, side in ((1, "L"), (-1, "R")):
        m.beam(f"Tail__side{side}", start=(s * 0.5, 2.4, 3.1), end=(s * 1.4, 3.9, 4.3), role="dark", width=0.9, depth=0.8, taper=0.5)
    return m


def chick_egg():
    # Œuf du Poussin : jaune, zigzag crème de coquille fêlée, taches orange, et déjà sa petite crête
    m = new("ChickEgg", yellow=fur("#FFE03E"), dark=fur("#FFB524"), cream=flat("#FFF8DC"), orange=flat("#FF7A1A"))
    egg(m, low="dark", high="yellow", zigzag="cream", spot="orange")
    m.box("Shell__crest", size=(0.6, 0.7, 1.1), at=(0, 0, 8.3), role="orange", taper=0.55, chamfer=0.1)
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__crest{side}", size=(0.5, 0.6, 0.9), at=(s * 0.45, 0, 8.1), role="orange", taper=0.5, chamfer=0.08, rot=(0, s * 34, 0))
    return m


BUILDERS = {
    "Chick": chick,
    "ChickEgg": chick_egg,
}

# Articulations, dans le repère du modèle : la pièce tourne autour de ce point
PIVOTS = {
    "Chick": {
        "Body": (0, 0.2, 1.6),
        "Head": (0, 0, 4.2),
        "WingL": (2.8, 0.2, 4.0),
        "WingR": (-2.8, 0.2, 4.0),
        "LegFL": (1.3, 0.1, 1.2),
        "LegFR": (-1.3, 0.1, 1.2),
        "Tail": (0, 2.6, 3.4),
    },
}
