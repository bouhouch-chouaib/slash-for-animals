import math
# Animaux du Désert et leurs œufs (doc 05 §3, zone hors V0), avec le kit commun tools/stud/animal_kit.py :
# voir son en-tête pour le lancer (remplacer meadow_animals.py par desert_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

JERBOA = dict(
    sand=fur("#E8C48A"), back=fur("#C99A5E"), cream=fur("#FFF0D2"), pink=flat("#FF9DB5"), dark=flat("#3A2A22"),
)


def jerboa():
    # Gerboise (Peu commun) : petit rongeur du désert, assis haut sur ses longues pattes arrière, petites
    # mains repliées sur la poitrine. Tête ronde énorme (chibi), très grandes oreilles rondes roses dedans,
    # gros yeux, museau court, et une longue queue fine qui traîne derrière avec un pompon noir et blanc.
    # Sable, dos plus foncé, ventre crème
    m = new("Jerboa", **JERBOA)
    # Corps en poire, un peu penché en avant ; ventre crème, dos plus foncé
    m.box("Body__main", size=(3.8, 3.4, 4.0), at=(0, 0.3, 4.4), role="sand", chamfer=1.2)
    m.box("Body__back", size=(2.6, 0.3, 2.8), at=(0, 2.05, 4.6), role="back", chamfer=0.3)
    m.box("Body__belly", size=(2.4, 0.3, 3.0), at=(0, -1.45, 4.2), role="cream", chamfer=0.3)
    # Tête : grosse et ronde, museau court crème, truffe rose
    m.box("Head__main", size=(4.4, 3.8, 3.8), at=(0, -0.6, 8.2), role="sand", chamfer=1.1)
    m.box("Head__snout", size=(2.0, 1.2, 1.4), at=(0, -2.9, 7.6), role="cream", chamfer=0.45, taper=0.8)
    m.box("Head__nose", size=(0.6, 0.3, 0.4), at=(0, -3.55, 7.95), role="pink", chamfer=0.1)
    m.box("Head__mouth", size=(0.7, 0.2, 0.18), at=(0, -3.52, 7.3), role="dark")
    eyes(m, 1.15, -2.5, 8.55, w=1.05, h=1.3)
    for side, s in (("L", 1), ("R", -1)):
        # Très grandes oreilles rondes, tournées vers l'avant, un peu écartées, roses dedans
        m.box(f"Ear{side}__main", size=(2.5, 0.7, 2.5), at=(s * 1.75, 0.0, 10.7), role="sand", chamfer=1.0, rot=(0, s * 28, 0))
        m.box(f"Ear{side}__in", size=(1.6, 0.2, 1.6), at=(s * 1.76, -0.4, 10.75), role="pink", chamfer=0.7, rot=(0, s * 28, 0))
        # Petites mains repliées sur la poitrine
        m.box(f"Arm{side}__main", size=(0.7, 0.7, 1.6), at=(s * 0.9, -1.7, 5.4), role="sand", chamfer=0.2, rot=(-30, 0, 0))
        m.box(f"Arm{side}__paw", size=(0.8, 0.8, 0.5), at=(s * 0.9, -2.2, 4.75), role="cream", chamfer=0.15)
        # Longues pattes arrière : grosse cuisse, tibia, long pied à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.6, 2.6, 2.6), at=(s * 1.9, 0.6, 2.3), role="sand", chamfer=0.7)
        m.box(f"LegB{side}__shin", size=(1.0, 1.0, 1.0), at=(s * 1.75, 1.0, 0.9), role="sand", chamfer=0.25)
        m.box(f"LegB{side}__foot", size=(1.2, 3.8, 0.6), at=(s * 1.6, -0.8, 0.3), role="cream", chamfer=0.2)
    # Longue queue fine qui traîne au sol derrière, pompon noir au bout blanc
    m.beam("Tail__base", start=(0, 1.5, 3.1), end=(0, 3.8, 1.3), role="sand", width=0.6, depth=0.6, taper=0.85)
    m.beam("Tail__mid", start=(0, 3.7, 1.35), end=(0, 5.6, 0.5), role="sand", width=0.5, depth=0.5, taper=0.9)
    m.box("Tail__tuft", size=(0.9, 1.3, 0.9), at=(0, 6.2, 0.5), role="dark", chamfer=0.3)
    m.box("Tail__tip", size=(1.0, 0.9, 1.0), at=(0, 7.0, 0.5), role="white", chamfer=0.35)
    return m


def jerboa_egg():
    # Œuf de la Gerboise : bas crème, haut sable, zigzag brun ; deux petites oreilles rondes roses dessus
    m = new("JerboaEgg", **JERBOA)
    egg(m, low="cream", high="sand", zigzag="back", spot="back")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.4, 0.45, 1.4), at=(s * 0.8, 0, 8.8), role="sand", chamfer=0.45, rot=(0, s * 14, 0))
        m.box(f"Shell__earIn{side}", size=(0.9, 0.2, 0.9), at=(s * 0.8, -0.25, 8.85), role="pink", chamfer=0.25, rot=(0, s * 14, 0))
    return m


BUILDERS = {
    "Jerboa": jerboa,
    "JerboaEgg": jerboa_egg,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "Jerboa": {
        "Body": (0, 0.6, 2.4),
        "Head": (0, -0.4, 6.6),
        "EarL": (1.2, 0.0, 9.7),
        "EarR": (-1.2, 0.0, 9.7),
        "ArmL": (0.9, -1.4, 6.1),
        "ArmR": (-0.9, -1.4, 6.1),
        "LegBL": (1.9, 0.6, 3.0),
        "LegBR": (-1.9, 0.6, 3.0),
        "Tail": (0, 1.9, 2.8),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Jerboa": {"EarL": "Head", "EarR": "Head"},
}
