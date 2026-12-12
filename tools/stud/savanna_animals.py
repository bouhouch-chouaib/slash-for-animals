# Animaux de la Savane et leurs œufs (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son
# en-tête pour le lancer (remplacer meadow_animals.py par savanna_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

MEERKAT = dict(
    tan=fur("#D9B07A"), cream=fur("#F2DDB4"), stripe=fur("#B98A57"), dark=flat("#5A3E2E"),
)


def meerkat():
    # Suricate (Commun) : debout, très fin, en sentinelle. Sable, ventre crème, masque sombre autour des
    # yeux, petites oreilles sombres, pattes avant repliées devant la poitrine, longue queue fine au bout
    # sombre qui lui sert d'appui
    m = new("Meerkat", **MEERKAT)
    # Corps : debout, étroit, hanches un peu plus larges ; ventre crème, rayures sur le dos
    m.box("Body__hip", size=(3.6, 3.2, 2.2), at=(0, 0.4, 3.0), role="tan", chamfer=0.8)
    m.box("Body__main", size=(3.2, 2.6, 4.4), at=(0, 0.2, 6.0), role="tan", chamfer=0.8)
    m.box("Body__belly", size=(2.0, 0.4, 4.6), at=(0, -1.15, 5.4), role="cream", chamfer=0.15)
    for i, z in enumerate((4.9, 5.9, 6.9)):
        m.box(f"Body__stripe{i}", size=(1.9, 0.2, 0.4), at=(0, 1.47, z), role="stripe", chamfer=0.08)
    # Tête : grosse et ronde (chibi), museau pointu, truffe sombre, masque sombre sous chaque œil
    m.box("Head__main", size=(4.2, 3.8, 3.8), at=(0, -0.3, 9.9), role="tan", chamfer=1.0)
    m.box("Head__snout", size=(2.0, 1.8, 1.4), at=(0, -2.9, 9.0), role="cream", chamfer=0.4, taper=0.75)
    m.box("Head__nose", size=(0.7, 0.3, 0.45), at=(0, -3.8, 9.3), role="dark", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mask{side}", size=(1.2, 0.3, 0.9), at=(s * 1.15, -2.12, 9.85), role="dark", chamfer=0.12)
        m.box(f"Head__ear{side}", size=(0.45, 1.0, 1.0), at=(s * 2.15, -0.1, 10.7), role="dark", chamfer=0.15)
    eyes(m, 1.1, -2.2, 10.25, w=0.95, h=1.1)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes avant repliées devant la poitrine
        m.box(f"Arm{side}__main", size=(0.8, 0.8, 2.4), at=(s * 1.05, -1.3, 6.6), role="tan", chamfer=0.2, rot=(-25, 0, 0))
        m.box(f"Arm{side}__paw", size=(0.85, 0.9, 0.6), at=(s * 1.05, -1.8, 5.5), role="stripe", chamfer=0.15)
        # Pattes arrière : cuisse courte, grand pied à plat
        m.box(f"LegF{side}__shin", size=(1.1, 1.1, 1.7), at=(s * 1.1, 0.2, 1.4), role="tan", chamfer=0.2)
        m.box(f"LegF{side}__foot", size=(1.4, 2.0, 0.6), at=(s * 1.1, -0.4, 0.3), role="stripe", chamfer=0.15)
    # Queue : longue et fine, posée au sol derrière lui, bout sombre
    m.beam("Tail__base", start=(0, 1.6, 3.0), end=(0, 3.6, 1.0), role="tan", width=0.9, depth=0.9, taper=0.8)
    m.beam("Tail__tip", start=(0, 3.5, 1.05), end=(0, 4.9, 0.55), role="dark", width=0.7, depth=0.7, taper=0.7)
    return m


def meerkat_egg():
    # Œuf du Suricate : bas crème, haut sable, zigzag brun sombre, taches rayées ; deux petites oreilles
    m = new("MeerkatEgg", **MEERKAT)
    egg(m, low="cream", high="tan", zigzag="dark", spot="stripe")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(0.7, 0.4, 0.7), at=(s * 0.8, 0, 8.15), role="dark", chamfer=0.12)
    return m


WARTHOG = dict(
    hide=fur("#9A8270"), deep=fur("#6E5C4E"), mane=fur("#4A362C"), snout=fur("#B79C86"), wart=fur("#7A6656"),
    hole=flat("#4A362C"), tusk=flat("#FFF8EC"), hoof=flat("#3E3036"),
)


def warthog():
    # Phacochère (Commun) : deux grandes défenses blanches qui remontent de chaque côté du groin. Gris-brun,
    # crinière sombre en brosse le long du dos, tête longue et basse, verrues sur les joues, queue fine
    # dressée avec un pompon sombre. Pas de crinière rousse ni de gros ventre rond : il ne doit rappeler
    # aucun phacochère de dessin animé (doc 03 §4 bis)
    m = new("Warthog", **WARTHOG)
    # Corps : plus fin que le Cochon, haut sur pattes ; crinière en brosse du crâne jusqu'au milieu du dos
    m.box("Body__main", size=(5.6, 7.2, 4.4), at=(0, 1.2, 5.0), role="hide", chamfer=1.3)
    for i, (y, h) in enumerate([(-2.2, 1.6), (-0.8, 1.4), (0.6, 1.2), (2.0, 1.0)]):
        m.box(f"Body__mane{i}", size=(1.0, 1.5, h), at=(0, y, 6.85 + h / 2), role="mane", chamfer=0.25)
    # Tête : longue et basse, groin plat au bout, narines sombres ; yeux hauts, petites oreilles pointues
    m.box("Head__main", size=(5.0, 4.6, 4.6), at=(0, -4.6, 6.8), role="hide", chamfer=1.1)
    m.box("Head__mane", size=(1.0, 2.4, 1.2), at=(0, -4.2, 9.4), role="mane", chamfer=0.25)
    m.box("Head__muzzle", size=(3.4, 2.4, 2.4), at=(0, -7.6, 5.6), role="deep", chamfer=0.5)
    m.box("Head__snout", size=(2.6, 0.5, 1.8), at=(0, -8.9, 5.7), role="snout", chamfer=0.2)
    eyes(m, 1.5, -6.9, 7.45, w=0.95, h=1.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.5, 0.25, 0.7), at=(s * 0.6, -9.18, 5.7), role="hole", chamfer=0.06)
        m.box(f"Head__wart{side}", size=(0.5, 0.8, 0.8), at=(s * 2.5, -5.9, 6.0), role="wart", chamfer=0.15)
        m.prism(f"Head__ear{side}", radius=0.8, height=1.6, at=(s * 2.0, -3.3, 9.3), role="deep", sides=4, turn=45, taper=0.25, rot=(0, s * 30, 0))
        # Défenses : sortent des côtés du groin, remontent en s'écartant puis reviennent vers l'arrière
        m.box(f"Head__tuskLow{side}", size=(0.65, 0.65, 1.2), at=(s * 1.95, -8.5, 5.5), role="tusk", chamfer=0.12)
        m.box(f"Head__tuskHigh{side}", size=(0.55, 0.55, 1.0), at=(s * 2.05, -8.2, 6.55), role="tusk", chamfer=0.12, taper=0.6, rot=(-20, s * 12, 0))
        # Pattes : fines, sabots sombres
        for leg, y in (("F", -1.6), ("B", 3.6)):
            m.box(f"Leg{leg}{side}__shin", size=(1.3, 1.3, 2.6), at=(s * 1.9, y, 1.9), role="hide", chamfer=0.25)
            m.box(f"Leg{leg}{side}__hoof", size=(1.4, 1.4, 0.6), at=(s * 1.9, y - 0.05, 0.3), role="hoof", chamfer=0.12)
    # Queue : fine et dressée tout droit, pompon sombre au bout
    m.beam("Tail__stem", start=(0, 4.6, 6.2), end=(0, 5.2, 9.3), role="deep", width=0.45, depth=0.45)
    m.box("Tail__tuft", size=(0.9, 0.9, 1.2), at=(0, 5.25, 9.8), role="mane", chamfer=0.25)
    return m


def warthog_egg():
    # Œuf du Phacochère : bas groin, haut gris-brun, zigzag crinière ; deux petites défenses et une mèche
    m = new("WarthogEgg", **WARTHOG)
    egg(m, low="snout", high="hide", zigzag="mane", spot="deep")
    m.box("Shell__mane", size=(0.7, 1.4, 0.8), at=(0, 0, 8.3), role="mane", chamfer=0.15)
    for s, side in ((1, "L"), (-1, "R")):
        m.beam(f"Shell__tusk{side}", start=(s * 1.4, -1.6, 6.3), end=(s * 1.7, -2.0, 7.5), role="tusk", width=0.4, depth=0.4, taper=0.6)
    return m


BUILDERS = {
    "Meerkat": meerkat,
    "MeerkatEgg": meerkat_egg,
    "Warthog": warthog,
    "WarthogEgg": warthog_egg,
}

# Pivots des pièces rigides (pieds au sol, l'animal regarde -Y), dans le repère de modélisation
PIVOTS = {
    "Meerkat": {
        "Body": (0, 0.4, 2.0),
        "Head": (0, -0.2, 8.15),
        "ArmL": (1.05, -0.9, 7.6),
        "ArmR": (-1.05, -0.9, 7.6),
        "LegFL": (1.1, 0.2, 2.2),
        "LegFR": (-1.1, 0.2, 2.2),
        "Tail": (0, 1.8, 3.2),
    },
    "Warthog": {
        "Body": (0, 1.2, 2.8),
        "Head": (0, -2.6, 7.0),
        "LegFL": (1.9, -1.6, 2.8),
        "LegFR": (-1.9, -1.6, 2.8),
        "LegBL": (1.9, 3.6, 2.8),
        "LegBR": (-1.9, 3.6, 2.8),
        "Tail": (0, 4.7, 6.6),
    },
}

# Pièces tenues par une autre que le corps (les autres : par le corps, ou par le sol pour les pattes)
PARENTS = {}
