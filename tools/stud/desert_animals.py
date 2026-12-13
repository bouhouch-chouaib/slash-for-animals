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


LIZARD = dict(
    sand=fur("#E3B877"), brown=fur("#A8743F"), band=fur("#6B4A2E"), cream=fur("#F6E2B8"), orange=fur("#FF8A2A"),
    red=fur("#E0402E"), yellow=flat("#FFD24A"), mouth=flat("#FF7A8A"),
)
# Collerette : une moitié par côté, en rayons (angle depuis l'arrière vers le haut, longueur). Au repos elle est
# repliée à plat contre le cou et les épaules ; l'animation la fait pivoter sur sa charnière (lacet) pour
# l'ouvrir en grand éventail tourné vers l'avant
FRILL_HINGE = (1.9, -2.5, 3.3)
FRILL_RAYS = ((-15, 2.4), (18, 2.9), (50, 3.0), (80, 2.6))


def frilled_lizard():
    # Lézard à collerette (Rare) : couché bas sur ses quatre pattes écartées, longue queue rayée au sol, tête
    # levée. Sable, dos brun à bandes sombres, ventre crème ; collerette orange à bord rouge et rayures jaunes,
    # repliée contre le cou
    m = new("FrilledLizard", **LIZARD)
    # Corps long et plat, bandes sombres sur le dos
    m.box("Body__main", size=(3.4, 5.2, 2.2), at=(0, 0.5, 2.0), role="sand", chamfer=0.8)
    m.box("Body__back", size=(2.4, 4.6, 0.3), at=(0, 0.5, 3.12), role="brown", chamfer=0.3)
    for i, y in enumerate((-1.1, 0.6, 2.3)):
        m.box(f"Body__band{i}", size=(2.6, 0.6, 0.3), at=(0, y, 3.22), role="band", chamfer=0.1)
    m.box("Body__belly", size=(2.6, 4.4, 0.3), at=(0, 0.5, 0.92), role="cream", chamfer=0.2)
    # Tête : cou épais, crâne plat, museau long ; la mâchoire du bas s'ouvre (joint Jaw)
    m.box("Head__neck", size=(2.6, 1.6, 2.0), at=(0, -2.4, 2.6), role="sand", chamfer=0.6)
    m.box("Head__main", size=(2.8, 2.6, 1.9), at=(0, -3.9, 3.1), role="sand", chamfer=0.7)
    m.box("Head__top", size=(2.0, 2.0, 0.3), at=(0, -3.8, 4.08), role="brown", chamfer=0.2)
    m.box("Head__snout", size=(2.0, 1.6, 0.9), at=(0, -5.7, 2.85), role="sand", chamfer=0.35, taper=0.8)
    for s in (1, -1):
        m.box(f"Head__nostril{s}", size=(0.25, 0.2, 0.2), at=(s * 0.45, -6.45, 3.0), role="band")
    m.box("Head__mouthIn", size=(1.7, 1.6, 0.35), at=(0, -5.5, 2.3), role="mouth", chamfer=0.1)
    m.box("Jaw__main", size=(1.9, 2.0, 0.5), at=(0, -5.5, 1.95), role="cream", chamfer=0.2, taper=0.85)
    eyes(m, 0.95, -5.2, 3.6, w=0.85, h=0.95)
    for side, s in (("L", 1), ("R", -1)):
        hx, hy, hz = FRILL_HINGE
        # Collerette repliée : chaque rayon part de la charnière vers l'arrière ; plaque rouge (bord) en
        # dedans, orange au milieu, rayure jaune dehors
        for i, (deg, length) in enumerate(FRILL_RAYS):
            a = math.radians(deg)
            mid = 0.35 + length / 2
            at = (s * hx, hy + math.cos(a) * mid, hz + math.sin(a) * mid)
            m.box(f"Frill{side}__rim{i}", size=(0.2, length + 0.5, 1.55), at=(at[0] - s * 0.12, at[1], at[2]), role="red", chamfer=0.08, rot=(deg, 0, 0))
            m.box(f"Frill{side}__fan{i}", size=(0.2, length, 1.15), at=(at[0] + s * 0.05, at[1], at[2]), role="orange", chamfer=0.08, rot=(deg, 0, 0))
            m.box(f"Frill{side}__stripe{i}", size=(0.12, length * 0.75, 0.3), at=(at[0] + s * 0.2, at[1], at[2]), role="yellow", rot=(deg, 0, 0))
        m.box(f"Frill{side}__hinge", size=(0.5, 0.9, 1.4), at=(s * (hx - 0.15), hy + 0.2, hz), role="orange", chamfer=0.15)
        # Pattes écartées sur les côtés, coudées vers le bas, doigts clairs
        for leg, y in (("F", -1.0), ("B", 2.4)):
            m.box(f"Leg{leg}{side}__upper", size=(1.8, 1.0, 0.9), at=(s * 2.35, y, 1.55), role="sand", chamfer=0.25)
            m.box(f"Leg{leg}{side}__lower", size=(0.9, 0.9, 1.4), at=(s * 3.0, y, 0.85), role="sand", chamfer=0.2)
            m.box(f"Leg{leg}{side}__foot", size=(1.3, 1.5, 0.35), at=(s * 3.1, y - 0.3, 0.18), role="cream", chamfer=0.1)
    # Queue longue et fine, posée au sol, bandes sombres
    m.beam("Tail__base", start=(0, 2.6, 1.9), end=(0, 5.6, 0.9), role="sand", width=1.6, depth=1.2, taper=0.75)
    m.beam("Tail__mid", start=(0, 5.4, 0.95), end=(0, 8.4, 0.5), role="sand", width=1.15, depth=0.9, taper=0.7)
    m.beam("Tail__tip", start=(0, 8.3, 0.52), end=(0, 10.6, 0.35), role="band", width=0.75, depth=0.6, taper=0.5)
    for i, (y, z, w) in enumerate(((4.6, 1.45, 1.35), (6.6, 0.98, 1.05))):
        m.box(f"Tail__band{i}", size=(w, 0.5, 0.3), at=(0, y, z), role="band")
    return m


def frilled_lizard_egg():
    # Œuf du Lézard : bas crème, haut sable, zigzag brun ; petite collerette orange à bord rouge en éventail
    # derrière le haut de l'œuf
    m = new("FrilledLizardEgg", **LIZARD)
    egg(m, low="cream", high="sand", zigzag="brown", spot="band")
    for i in range(7):
        t = i * 30
        a = math.radians(t)
        r = 3.0
        at = (math.cos(a) * r, 1.3, 5.4 + math.sin(a) * r)
        m.box(f"Shell__rim{i}", size=(2.3, 0.2, 1.3), at=(at[0], 1.42, at[2]), role="red", chamfer=0.08, rot=(0, -t, 0))
        m.box(f"Shell__fan{i}", size=(1.9, 0.2, 0.95), at=at, role="orange", chamfer=0.08, rot=(0, -t, 0))
    return m


BUILDERS = {
    "Jerboa": jerboa,
    "JerboaEgg": jerboa_egg,
    "Fennec": fennec,
    "FennecEgg": fennec_egg,
    "FrilledLizard": frilled_lizard,
    "FrilledLizardEgg": frilled_lizard_egg,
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
    "FrilledLizard": {
        "Body": (0, 2.6, 1.9),
        "Head": (0, -2.0, 2.6),
        "Jaw": (0, -4.5, 2.2),
        "FrillL": (1.9, -2.5, 3.3),
        "FrillR": (-1.9, -2.5, 3.3),
        "LegFL": (1.6, -1.0, 1.6),
        "LegFR": (-1.6, -1.0, 1.6),
        "LegBL": (1.6, 2.4, 1.6),
        "LegBR": (-1.6, 2.4, 1.6),
        "Tail": (0, 2.8, 1.8),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Jerboa": {"EarL": "Head", "EarR": "Head"},
    "Fennec": {"EarL": "Head", "EarR": "Head"},
    "FrilledLizard": {"Jaw": "Head", "FrillL": "Head", "FrillR": "Head", "LegFL": "Body", "LegFR": "Body"},
}
