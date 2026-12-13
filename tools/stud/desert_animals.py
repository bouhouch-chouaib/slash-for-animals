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


FENNEC = dict(
    cream=fur("#F3DDB0"), pale=fur("#FFF4DE"), back=fur("#D9B47A"), brown=fur("#B8864E"), pink=flat("#FF9DB5"),
    dark=flat("#2E2420"),
)


def fennec():
    # Fennec (Rare) : petit renard du désert, assis sur son arrière-train, pattes avant droites, tête haute
    # avec deux oreilles immenses, plus hautes que sa tête, roses dedans. Crème pâle (et non roux comme le
    # Renard de la Prairie), poitrail et museau blancs, queue touffue enroulée au sol autour de ses pattes,
    # bout noir
    m = new("Fennec", **FENNEC)
    # Corps : croupe posée au sol, buste droit, poitrail blanc
    m.box("Body__haunch", size=(4.4, 3.6, 2.8), at=(0, 1.2, 1.6), role="cream", chamfer=1.0)
    m.box("Body__main", size=(3.6, 3.0, 4.2), at=(0, 0.0, 4.2), role="cream", chamfer=1.0, rot=(10, 0, 0))
    m.box("Body__back", size=(2.4, 0.3, 2.8), at=(0, 1.55, 4.6), role="back", chamfer=0.3, rot=(10, 0, 0))
    m.box("Body__chest", size=(2.4, 0.3, 3.0), at=(0, -1.55, 4.1), role="pale", chamfer=0.3, rot=(10, 0, 0))
    # Tête : ronde, museau fin blanc, truffe noire, joues blanches
    m.box("Head__main", size=(4.0, 3.4, 3.4), at=(0, -0.9, 7.8), role="cream", chamfer=1.0)
    m.box("Head__muzzle", size=(1.8, 1.4, 1.2), at=(0, -3.2, 7.2), role="pale", chamfer=0.35, taper=0.7)
    m.box("Head__nose", size=(0.6, 0.3, 0.4), at=(0, -3.88, 7.42), role="dark", chamfer=0.08)
    m.box("Head__mouth", size=(0.7, 0.2, 0.18), at=(0, -3.86, 6.95), role="dark")
    eyes(m, 1.1, -2.6, 8.25, w=0.95, h=1.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.1, 0.3, 1.0), at=(s * 1.3, -2.62, 7.05), role="pale", chamfer=0.12)
        # Oreilles immenses : larges à la base, pointues, tournées vers l'avant, un peu écartées
        lean = (0, s * 22, 0)
        m.box(f"Ear{side}__main", size=(2.8, 0.7, 4.6), at=(s * 2.1, -0.5, 11.3), role="cream", chamfer=0.25, taper=0.3, rot=lean)
        m.box(f"Ear{side}__in", size=(1.8, 0.2, 3.4), at=(s * 2.06, -0.9, 11.1), role="pink", chamfer=0.15, taper=0.3, rot=lean)
        # Pattes avant droites, pattes blanches
        m.box(f"LegF{side}__leg", size=(0.9, 0.9, 3.6), at=(s * 1.0, -1.3, 2.0), role="cream", chamfer=0.2)
        m.box(f"LegF{side}__paw", size=(1.0, 1.2, 0.5), at=(s * 1.0, -1.5, 0.25), role="pale", chamfer=0.15)
        # Cuisses arrière pliées sur les côtés de la croupe, pieds à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.2, 2.6, 2.2), at=(s * 2.2, 1.0, 1.4), role="cream", chamfer=0.5)
        m.box(f"LegB{side}__foot", size=(1.1, 2.0, 0.5), at=(s * 1.9, -0.6, 0.25), role="pale", chamfer=0.15)
    # Queue touffue posée au sol : part de la croupe vers l'arrière, tourne et revient le long du flanc
    # gauche jusqu'aux pattes avant ; bout noir
    m.box("Tail__base", size=(2.0, 3.2, 1.8), at=(1.9, 2.7, 0.95), role="cream", chamfer=0.8, rot=(0, 0, 40))
    m.box("Tail__mid", size=(2.1, 2.8, 1.9), at=(3.4, 0.7, 0.95), role="cream", chamfer=0.8)
    m.box("Tail__tip", size=(2.0, 1.6, 1.8), at=(3.4, -1.3, 0.9), role="dark", chamfer=0.7)
    return m


def fennec_egg():
    # Œuf du Fennec : bas blanc, haut crème, zigzag brun ; deux grandes oreilles pointues roses dedans
    m = new("FennecEgg", **FENNEC)
    egg(m, low="pale", high="cream", zigzag="brown", spot="back")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.4, 0.45, 2.2), at=(s * 0.85, 0, 9.2), role="cream", chamfer=0.15, taper=0.3, rot=(0, s * 16, 0))
        m.box(f"Shell__earIn{side}", size=(0.85, 0.2, 1.5), at=(s * 0.83, -0.25, 9.1), role="pink", chamfer=0.1, taper=0.3, rot=(0, s * 16, 0))
    return m


BUILDERS = {
    "Jerboa": jerboa,
    "JerboaEgg": jerboa_egg,
    "Fennec": fennec,
    "FennecEgg": fennec_egg,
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
    "Fennec": {
        "Body": (0, 1.4, 1.0),
        "Head": (0, -0.6, 6.4),
        "EarL": (1.5, -0.5, 9.3),
        "EarR": (-1.5, -0.5, 9.3),
        "LegFL": (1.0, -1.3, 3.6),
        "LegFR": (-1.0, -1.3, 3.6),
        "LegBL": (2.2, 1.0, 2.2),
        "LegBR": (-2.2, 1.0, 2.2),
        "Tail": (0.8, 2.6, 1.0),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Jerboa": {"EarL": "Head", "EarR": "Head"},
    "Fennec": {"EarL": "Head", "EarR": "Head"},
}
