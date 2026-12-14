import math
# Animaux de la Savane et leurs œufs (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son
# en-tête pour le lancer (remplacer meadow_animals.py par savanna_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

MEERKAT = dict(
    tan=fur("#D9B07A"), cream=fur("#F2DDB4"), stripe=fur("#B98A57"), dark=flat("#5A3E2E"),
)


def meerkat():
    # Suricate (Peu commun) : debout, très fin, en sentinelle. Sable, ventre crème, masque sombre autour des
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
    hide=fur("#8A6744"), deep=fur("#664A30"), mane=fur("#3E2A1C"), snout=fur("#B08A66"), wart=fur("#6E5236"),
    hole=flat("#3E2A1C"), tusk=flat("#FFF8EC"), hoof=flat("#3E3036"),
)


def warthog():
    # Phacochère (Peu commun) : deux grandes défenses blanches qui remontent de chaque côté du groin. Gris-brun,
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


ZEBRA = dict(
    coat=fur("#F7F5F0"), stripe=fur("#2B2A33"), muzzle=fur("#4A4752"), hole=flat("#1E1C24"), hoof=flat("#2B2A33"),
)


def zebra():
    # Zèbre (Rare) : rayures franches noires sur robe blanche, du museau aux sabots. Crinière en
    # brosse dressée, rayée elle aussi ; museau sombre ; queue fine à houppe noire. Rien d'un zèbre de
    # dessin animé connu : pas de sourire, pas de crinière en mèche, pas de couleur fantaisie (doc 03 §4 bis)
    m = new("Zebra", **ZEBRA)
    # Corps : haut sur pattes ; cou qui monte en penchant vers l'avant
    m.box("Body__main", size=(5.4, 8.4, 4.6), at=(0, 1.0, 6.2), role="coat", chamfer=0.8)
    m.box("Body__neck", size=(3.4, 3.2, 4.6), at=(0, -3.4, 9.6), role="coat", chamfer=0.7, rot=(30, 0, 0))
    # Rayures du corps : bandes sur les flancs, qui se rejoignent sur le dos
    for i, y in enumerate([-2.3, -0.8, 0.7, 2.2, 3.7]):
        tilt = 14 if y > 1.5 else 0
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__stripe{i}{side}", size=(0.12, 0.65, 3.2), at=(s * 2.72, y, 6.2), role="stripe", rot=(tilt, 0, 0))
        m.box(f"Body__stripeTop{i}", size=(4.0, 0.65, 0.12), at=(0, y, 8.52), role="stripe")
    # Rayures du cou : bandes en travers, dans le repère penché du cou
    for i, lz in enumerate([-1.3, 0.0, 1.3]):
        y, z = -3.4 - 0.5 * lz, 9.6 + 0.866 * lz
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__neckStripe{i}{side}", size=(0.12, 2.0, 0.55), at=(s * 1.72, y, z), role="stripe", rot=(30, 0, 0))
    # Crinière : brosse courte et dressée, blocs blancs et noirs en alternance, du toupet au garrot
    for i, (y, z) in enumerate([(-2.16, 11.93), (-1.46, 10.72), (-0.76, 9.51)]):
        m.box(f"Body__mane{i}", size=(0.9, 1.3, 2.0), at=(0, y, z), role="stripe" if i % 2 == 0 else "coat", chamfer=0.2, rot=(30, 0, 0))
    m.box("Head__maneA", size=(0.8, 1.3, 1.0), at=(0, -5.6, 14.55), role="stripe", chamfer=0.2)
    m.box("Head__maneB", size=(0.8, 1.5, 1.4), at=(0, -4.2, 14.15), role="stripe", chamfer=0.2, rot=(25, 0, 0))
    # Tête : courte et ronde (chibi), museau sombre qui avance, deux naseaux, rayures sur les joues
    m.box("Head__main", size=(4.2, 4.6, 4.0), at=(0, -5.8, 12.2), role="coat", chamfer=1.1)
    m.box("Head__muzzle", size=(2.8, 2.0, 2.2), at=(0, -8.6, 11.0), role="muzzle", chamfer=0.55)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.45, 0.25, 0.45), at=(s * 0.6, -9.62, 11.35), role="hole", chamfer=0.06)
        m.prism(f"Head__ear{side}", radius=0.8, height=1.7, at=(s * 1.35, -4.7, 14.52), role="coat", sides=4, turn=45, taper=0.22, rot=(0, s * 15, 0))
        m.box(f"Head__earTip{side}", size=(0.5, 0.5, 0.35), at=(s * 1.52, -4.72, 15.24), role="stripe", chamfer=0.08, rot=(0, s * 15, 0))
        for j, y in enumerate([-4.9, -6.2]):
            m.box(f"Head__stripe{j}{side}", size=(0.12, 0.5, 1.5), at=(s * 2.12, y, 12.3), role="stripe")
    eyes(m, 1.2, -8.1, 12.9, w=0.95, h=1.1)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : longues, deux anneaux noirs, sabot noir
        for leg, y in (("F", -2.0), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__shin", size=(1.4, 1.4, 3.8), at=(s * 1.75, y, 2.5), role="coat", chamfer=0.25)
            for j, z in enumerate([1.7, 3.1]):
                m.box(f"Leg{leg}{side}__ring{j}", size=(1.48, 1.48, 0.45), at=(s * 1.75, y, z), role="stripe", chamfer=0.1)
            m.box(f"Leg{leg}{side}__hoof", size=(1.6, 1.6, 0.8), at=(s * 1.75, y - 0.05, 0.4), role="hoof", chamfer=0.15)
    # Queue : tige fine qui tombe en arrière, houppe noire au bout
    m.beam("Tail__stem", start=(0, 5.1, 8.0), end=(0, 6.3, 5.6), role="coat", width=0.5, depth=0.5)
    m.box("Tail__tuft", size=(1.0, 1.0, 1.6), at=(0, 6.45, 4.9), role="stripe", chamfer=0.3)
    return m


def zebra_egg():
    # Œuf du Zèbre : blanc à rayures noires, petite brosse dressée rayée sur le dessus
    m = new("ZebraEgg", **ZEBRA)
    egg(m, low="coat", high="coat", zigzag="stripe", spot="stripe")
    for i, (y, role) in enumerate([(-0.9, "stripe"), (0.0, "coat"), (0.9, "stripe")]):
        m.box(f"Shell__mane{i}", size=(0.6, 0.9, 0.9), at=(0, y, 8.25), role=role, chamfer=0.12)
    return m


OSTRICH = dict(
    plume=fur("#2E2A30"), cream=fur("#F4F1EA"), skin=fur("#D9B2A6"), leg=fur("#E39A8C"), beak=flat("#F0A27C"),
    claw=flat("#5A4048"),
)


def ostrich():
    # Autruche (Rare) : long cou nu, plumage noir en boule, plumes blanches au bout des ailes et à la
    # queue. Longues pattes roses à deux doigts, petite tête aux grands yeux, bec plat. Pas de lunettes, de
    # chaussures ni de cou en spirale : rien d'une autruche de dessin animé connue (doc 03 §4 bis)
    m = new("Ostrich", **OSTRICH)
    # Corps : boule de plumes noires, haut perchée, une touffe ébouriffée sur le dos
    m.box("Body__main", size=(5.0, 6.4, 4.2), at=(0, 0.6, 8.6), role="plume", chamfer=1.4)
    m.box("Body__fluff", size=(3.6, 4.6, 0.8), at=(0, 0.9, 10.95), role="plume", chamfer=0.3)
    m.box("Body__belly", size=(3.8, 4.8, 0.8), at=(0, 0.6, 6.25), role="plume", chamfer=0.3)
    m.box("Body__collar", size=(2.6, 2.4, 1.0), at=(0, -2.0, 10.2), role="cream", chamfer=0.35)
    # Queue : trois grandes plumes blanches dressées en éventail
    m.beam("Tail__mid", start=(0, 3.4, 9.4), end=(0, 5.4, 12.6), role="cream", width=1.6, depth=1.0, taper=0.6)
    for s, side in ((1, "L"), (-1, "R")):
        m.beam(f"Tail__side{side}", start=(s * 0.7, 3.4, 9.2), end=(s * 2.0, 5.0, 11.8), role="cream", width=1.4, depth=0.9, taper=0.6)
    # Ailes : plaquées sur les flancs, bout en plumes blanches qui retombe vers l'arrière
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Wing{side}__main", size=(0.9, 4.4, 2.6), at=(s * 2.75, 0.6, 8.9), role="plume", chamfer=0.35)
        m.box(f"Wing{side}__plume", size=(0.8, 2.0, 1.6), at=(s * 2.8, 3.2, 8.3), role="cream", chamfer=0.3, rot=(-20, 0, 0))
    # Cou : long, nu, rose-gris, légèrement penché vers l'avant
    m.beam("Head__neck", start=(0, -2.1, 10.2), end=(0, -3.0, 15.4), role="skin", width=1.3, depth=1.3, taper=0.85)
    # Tête : petite boule, grands yeux, bec plat orangé, petite houppe sur le crâne
    m.box("Head__main", size=(3.4, 3.6, 3.0), at=(0, -3.3, 16.3), role="skin", chamfer=0.9)
    m.box("Head__beak", size=(1.9, 1.7, 0.75), at=(0, -5.7, 15.65), role="beak", taper=0.8, chamfer=0.2)
    m.box("Head__tuft", size=(1.1, 1.2, 0.6), at=(0, -3.2, 18.05), role="plume", chamfer=0.2)
    eyes(m, 0.85, -5.1, 16.55, w=0.85, h=1.05)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : cuisse rose, tibia long et fin, pied à deux doigts dont un gros
        m.box(f"LegF{side}__thigh", size=(1.5, 1.6, 1.8), at=(s * 1.3, 0.3, 6.1), role="leg", chamfer=0.4)
        m.box(f"LegF{side}__shin", size=(0.9, 0.9, 4.6), at=(s * 1.3, 0.3, 2.9), role="leg", chamfer=0.15)
        m.box(f"LegF{side}__foot", size=(1.3, 1.6, 0.6), at=(s * 1.3, 0.0, 0.3), role="leg", chamfer=0.12)
        m.box(f"LegF{side}__toeBig", size=(0.75, 1.3, 0.5), at=(s * 1.12, -1.3, 0.25), role="leg", chamfer=0.1)
        m.box(f"LegF{side}__toeSmall", size=(0.5, 0.9, 0.4), at=(s * 1.72, -1.1, 0.2), role="leg", chamfer=0.08)
        m.box(f"LegF{side}__claw", size=(0.5, 0.35, 0.3), at=(s * 1.12, -2.05, 0.15), role="claw", chamfer=0.06)
    return m


def ostrich_egg():
    # Œuf de l'Autruche : bas noir, haut crème, zigzag noir, taches roses ; une plume blanche sur le dessus
    m = new("OstrichEgg", **OSTRICH)
    egg(m, low="plume", high="cream", zigzag="plume", spot="skin")
    m.beam("Shell__plume", start=(0, 0, 7.9), end=(0, 0.7, 9.2), role="cream", width=0.7, depth=0.5, taper=0.6)
    return m


GIRAFFE = dict(
    coat=fur("#F2C46A"), patch=fur("#8A4A1E"), mane=fur("#7A4A26"), muzzle=fur("#F7E2B8"), hole=flat("#5A3A24"),
    hoof=flat("#4A3428"),
)


def giraffe():
    # Girafe (Épique) : très grande, robe dorée couverte de grandes taches brunes, du cou aux genoux. Cou
    # immense, petite crinière brune, deux ossicônes à bout sombre, longues pattes. Pas de foulard, de
    # cils ni de cou tordu : rien d'une girafe de dessin animé connue (doc 03 §4 bis)
    m = new("Giraffe", **GIRAFFE)
    # Corps : court et haut perché sur ses longues pattes
    m.box("Body__main", size=(5.4, 8.0, 4.6), at=(0, 1.0, 10.6), role="coat", chamfer=1.0)
    # Taches du corps : grandes plaques en réseau sur les flancs et le dos, rangées décalées
    for side, s in (("L", 1), ("R", -1)):
        for i, (y, z, w, h) in enumerate([(-1.3, 10.0, 1.5, 1.1), (0.5, 10.0, 1.5, 1.1), (2.3, 10.0, 1.5, 1.1), (3.7, 10.05, 0.9, 1.0),
                                          (-0.6, 11.3, 1.5, 1.1), (1.2, 11.3, 1.5, 1.1), (3.0, 11.3, 1.4, 1.1), (-1.85, 11.3, 0.6, 1.0)]):
            m.box(f"Body__patch{i}{side}", size=(0.12, w, h), at=(s * 2.72, y, z), role="patch")
    for i, (x, y, w, d) in enumerate([(0.95, -1.2, 1.3, 1.5), (-0.95, -0.4, 1.3, 1.5), (0.95, 0.6, 1.3, 1.5), (-0.95, 1.4, 1.3, 1.5),
                                      (0.95, 2.4, 1.3, 1.5), (-0.95, 3.2, 1.3, 1.3)]):
        m.box(f"Body__patchTop{i}", size=(w, d, 0.12), at=(x, y, 12.92), role="patch")
    # Cou : immense, qui monte presque droit, taches sur les côtés et crinière brune sur la nuque
    m.beam("Head__neck", start=(0, -2.4, 11.6), end=(0, -3.6, 20.6), role="coat", width=1.9, depth=1.9, taper=0.8)
    for i, t in enumerate([0.12, 0.33, 0.54, 0.75]):
        y, z, half = -2.4 - 1.2 * t, 11.6 + 9.0 * t, 0.95 * (1 - 0.2 * t)
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Head__patch{i}{side}", size=(0.12, 1.2, 1.5), at=(s * (half + 0.01), y, z), role="patch", rot=(-8, 0, 0))
    # Crinière : une brosse continue sur la nuque, de la base du cou jusqu'à la tête
    m.beam("Head__mane", start=(0, -1.55, 12.0), end=(0, -2.85, 20.4), role="mane", width=0.5, depth=0.7)
    # Tête : ronde (chibi), museau clair, deux ossicônes à bout sombre, oreilles à l'horizontale
    m.box("Head__main", size=(3.6, 4.4, 3.4), at=(0, -4.8, 21.6), role="coat", chamfer=0.9)
    m.box("Head__muzzle", size=(2.6, 1.8, 1.8), at=(0, -7.75, 20.8), role="muzzle", chamfer=0.45)
    eyes(m, 1.0, -7.0, 22.4, w=0.9, h=1.0)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.4, 0.25, 0.4), at=(s * 0.6, -8.66, 21.0), role="hole", chamfer=0.06)
        m.box(f"Head__ossicone{side}", size=(0.5, 0.5, 1.4), at=(s * 0.8, -4.2, 23.9), role="coat", chamfer=0.1)
        m.box(f"Head__ossiconeTip{side}", size=(0.75, 0.75, 0.6), at=(s * 0.8, -4.2, 24.85), role="mane", chamfer=0.15)
        m.box(f"Head__ear{side}", size=(1.4, 0.5, 0.6), at=(s * 2.2, -3.9, 22.7), role="coat", chamfer=0.15, rot=(0, -s * 20, 0))
        m.box(f"Head__cheekPatch{side}", size=(0.12, 0.9, 0.8), at=(s * 1.81, -3.8, 21.0), role="patch")
        # Pattes : très longues, une tache en haut, sabot sombre
        for leg, y in (("F", -2.0), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__shin", size=(1.3, 1.3, 8.2), at=(s * 1.75, y, 4.6), role="coat", chamfer=0.2)
            m.box(f"Leg{leg}{side}__patch", size=(0.12, 1.0, 1.3), at=(s * 2.41, y, 7.3), role="patch")
            m.box(f"Leg{leg}{side}__patchLow", size=(0.12, 0.7, 0.8), at=(s * 2.41, y, 5.5), role="patch")
            m.box(f"Leg{leg}{side}__hoof", size=(1.5, 1.5, 0.8), at=(s * 1.75, y - 0.05, 0.4), role="hoof", chamfer=0.15)
    # Queue : fine, qui pend, houppe brune
    m.beam("Tail__stem", start=(0, 5.0, 12.0), end=(0, 5.6, 7.6), role="coat", width=0.5, depth=0.5)
    m.box("Tail__tuft", size=(0.9, 0.9, 1.4), at=(0, 5.65, 7.0), role="mane", chamfer=0.25)
    return m


def giraffe_egg():
    # Œuf de la Girafe : doré à grandes taches brunes, deux petits ossicônes sur le dessus
    m = new("GiraffeEgg", **GIRAFFE)
    egg(m, low="coat", high="coat", zigzag="patch", spot="patch")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ossicone{side}", size=(0.4, 0.4, 0.9), at=(s * 0.6, 0, 8.3), role="coat", chamfer=0.08)
        m.box(f"Shell__ossiconeTip{side}", size=(0.6, 0.6, 0.45), at=(s * 0.6, 0, 8.9), role="mane", chamfer=0.1)
    return m


RHINO = dict(
    hide=fur("#A8A0A6"), fold=fur("#7E767E"), muzzle=fur("#B9B2B6"), horn=flat("#EDE3CF"), hole=flat("#4A4248"),
    nail=flat("#5A5258"), tuft=fur("#4A4248"),
)


def rhino():
    # Rhinocéros (Épique) : une corne massive couleur ivoire sur le museau, une petite derrière. Gris mauve,
    # corps lourd au ventre clair, pli de peau au cou, pattes épaisses à trois ongles, queue fine à
    # houppe. Pas d'armure ni de vêtements : il ne doit rappeler aucun rhinocéros de dessin animé ou de
    # bande dessinée connu (doc 03 §4 bis)
    m = new("Rhino", **RHINO)
    # Corps : massif et ramassé, ventre plus clair
    m.box("Body__main", size=(6.6, 8.8, 5.8), at=(0, 1.4, 6.1), role="hide", chamfer=1.6)
    m.box("Body__belly", size=(4.4, 6.0, 0.3), at=(0, 1.4, 3.12), role="muzzle", chamfer=0.1)
    # Tête : grosse (chibi), museau large aux lèvres carrées, pli de peau derrière, deux cornes,
    # petites oreilles dressées
    m.box("Head__main", size=(4.8, 5.0, 4.6), at=(0, -5.0, 6.9), role="hide", chamfer=1.1)
    m.box("Head__muzzle", size=(3.8, 2.4, 3.0), at=(0, -8.4, 5.9), role="muzzle", chamfer=0.6)
    m.box("Head__fold", size=(4.9, 0.4, 4.7), at=(0, -3.6, 6.9), role="fold", chamfer=1.1)
    eyes(m, 1.75, -7.5, 8.2, w=0.95, h=1.1)
    # Corne massive : large à la base, pointue, ivoire ; la petite corne juste derrière
    m.prism("Head__horn", radius=1.15, height=3.6, at=(0, -8.7, 9.1), role="horn", sides=4, turn=45, taper=0.12)
    m.prism("Head__hornSmall", radius=0.7, height=1.6, at=(0, -6.6, 9.85), role="horn", sides=4, turn=45, taper=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.4, 0.25, 0.4), at=(s * 0.95, -9.62, 6.5), role="hole", chamfer=0.06)
        m.prism(f"Head__ear{side}", radius=0.7, height=1.6, at=(s * 1.85, -3.2, 9.6), role="hide", sides=4, turn=45, taper=0.3, rot=(0, s * 20, 0))
        # Pattes : épaisses, trois ongles sombres devant chaque pied
        for leg, y in (("F", -1.4), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__shin", size=(2.0, 2.0, 3.8), at=(s * 2.1, y, 1.9), role="hide", chamfer=0.35)
            for k, dx in enumerate((-0.6, 0, 0.6)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.45, 0.3, 0.5), at=(s * 2.1 + dx, y - 1.08, 0.3), role="nail", chamfer=0.08)
    # Queue : fine, qui pend, houppe sombre
    m.beam("Tail__stem", start=(0, 5.7, 7.6), end=(0, 6.2, 5.2), role="hide", width=0.45, depth=0.45)
    m.box("Tail__tuft", size=(0.8, 0.8, 1.0), at=(0, 6.25, 4.7), role="tuft", chamfer=0.2)
    return m


def rhino_egg():
    # Œuf du Rhinocéros : bas clair, haut gris mauve, zigzag et taches sombres ; une corne ivoire sur le dessus
    m = new("RhinoEgg", **RHINO)
    egg(m, low="muzzle", high="hide", zigzag="fold", spot="fold")
    m.prism("Shell__horn", radius=0.75, height=1.8, at=(0, 0, 8.7), role="horn", sides=4, turn=45, taper=0.15)
    return m


ELEPHANT = dict(
    hide=fur("#94A0B4"), deep=fur("#76829A"), inner=fur("#E8A6B4"), tusk=flat("#FFC93C"), hole=flat("#4A5266"),
    nail=flat("#F2EBDD"), tuft=fur("#5C667A"),
)


def elephant():
    # Éléphant (Légendaire) : très larges oreilles roses dedans, défenses dorées, trompe qui descend et se
    # recourbe au bout. Gris bleuté, corps rond et haut, pattes en colonnes aux ongles crème. Pas de
    # chapeau, de grandes oreilles qui volent ni de couleur rose ou jaune : il ne doit rappeler aucun
    # éléphant de dessin animé connu (doc 03 §4 bis)
    m = new("Elephant", **ELEPHANT)
    m.box("Body__main", size=(7.6, 9.6, 7.0), at=(0, 1.6, 7.4), role="hide", chamfer=2.0)
    # Tête : grosse (chibi), front bombé ; trompe qui descend en s'affinant, bout recourbé vers l'avant
    m.box("Head__main", size=(5.6, 5.0, 5.6), at=(0, -5.0, 9.6), role="hide", chamfer=1.4)
    m.beam("Head__trunk", start=(0, -7.4, 9.0), end=(0, -8.9, 4.9), role="hide", width=1.7, depth=1.7, taper=0.75)
    for i, (y, z) in enumerate([(-8.05, 7.7), (-8.4, 6.7), (-8.75, 5.7)]):
        m.box(f"Head__ring{i}", size=(1.4 - 0.12 * i, 0.12, 0.25), at=(0, y - 0.42 + 0.06 * i, z), role="deep", rot=(-20, 0, 0))
    m.box("Head__trunkTip", size=(1.4, 1.7, 0.9), at=(0, -9.3, 4.5), role="hide", chamfer=0.3)
    m.box("Head__trunkHole", size=(0.7, 0.25, 0.45), at=(0, -10.17, 4.5), role="hole", chamfer=0.06)
    eyes(m, 1.65, -7.5, 10.7, w=0.95, h=1.15)
    for side, s in (("L", 1), ("R", -1)):
        # Défenses dorées : sortent de chaque côté de la trompe, partent vers l'avant puis remontent
        m.beam(f"Head__tusk{side}", start=(s * 1.35, -7.3, 8.0), end=(s * 1.55, -9.3, 7.2), role="tusk", width=0.7, depth=0.7, taper=0.75)
        m.beam(f"Head__tuskTip{side}", start=(s * 1.55, -9.2, 7.15), end=(s * 1.6, -9.8, 8.1), role="tusk", width=0.5, depth=0.5, taper=0.4)
        # Oreilles : très larges et arrondies, un lobe qui pend en bas, roses dedans
        m.box(f"Ear{side}__flap", size=(4.0, 0.5, 4.6), at=(s * 4.6, -4.0, 10.2), role="hide", chamfer=1.1)
        m.box(f"Ear{side}__lobe", size=(2.6, 0.5, 2.2), at=(s * 4.2, -4.0, 7.7), role="hide", chamfer=0.8)
        m.box(f"Ear{side}__inner", size=(2.9, 0.15, 3.5), at=(s * 4.65, -4.3, 10.15), role="inner", chamfer=0.7)
        m.box(f"Ear{side}__innerLobe", size=(1.7, 0.15, 1.3), at=(s * 4.25, -4.3, 8.0), role="inner", chamfer=0.45)
        # Pattes : colonnes épaisses, trois ongles crème devant
        for leg, y in (("F", -1.0), ("B", 4.2)):
            m.box(f"Leg{leg}{side}__shin", size=(2.4, 2.4, 4.4), at=(s * 2.3, y, 2.2), role="hide", chamfer=0.4)
            for k, dx in enumerate((-0.7, 0, 0.7)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.55, 0.3, 0.5), at=(s * 2.3 + dx, y - 1.28, 0.3), role="nail", chamfer=0.08)
    # Queue : fine, qui pend, houppe sombre
    m.beam("Tail__stem", start=(0, 6.3, 9.2), end=(0, 6.8, 6.4), role="hide", width=0.45, depth=0.45)
    m.box("Tail__tuft", size=(0.8, 0.8, 1.0), at=(0, 6.85, 5.9), role="tuft", chamfer=0.2)
    return m


def elephant_egg():
    # Œuf de l'Éléphant : bas gris foncé, haut gris bleuté, zigzag doré ; deux larges oreilles roses dedans
    m = new("ElephantEgg", **ELEPHANT)
    egg(m, low="deep", high="hide", zigzag="tusk", spot="inner")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(0.4, 2.0, 2.6), at=(s * 2.9, 0.2, 5.8), role="hide", chamfer=0.15)
        m.box(f"Shell__earInner{side}", size=(0.15, 1.4, 1.9), at=(s * 3.12, 0.2, 5.8), role="inner")
    return m


SOLAR_LION = dict(
    coat=fur("#F4C25A"), cream=fur("#FFF0CF"), mane=fur("#FF8A2A"), maneDeep=fur("#E8631C"), nose=flat("#6E3B2A"),
    ray=fur("#FFE27A"), flame=fur("#FF9A2E"),
)


def solar_lion():
    # Lion solaire (Légendaire) : grande crinière orange carrée autour de la tête, et derrière elle un halo de
    # rayons de soleil lumineux (Neon, pièce HeadGlowA) ; houppe de la queue lumineuse aussi (TailGlowA).
    # Robe dorée, museau et pattes crème. Pas de crinière sombre, de cicatrice ni de couronne : il ne doit
    # rappeler aucun lion de dessin animé connu (doc 03 §4 bis)
    m = new("SolarLion", **SOLAR_LION)
    m.box("Body__main", size=(5.6, 9.0, 4.8), at=(0, 1.8, 6.4), role="coat", chamfer=1.3)
    m.box("Body__belly", size=(3.6, 6.0, 0.3), at=(0, 1.8, 3.97), role="cream", chamfer=0.1)
    # Tête : grosse (chibi), museau crème, truffe sombre
    m.box("Head__main", size=(5.0, 4.4, 4.6), at=(0, -4.6, 9.6), role="coat", chamfer=1.1)
    m.box("Head__muzzle", size=(3.0, 1.6, 2.0), at=(0, -7.3, 8.5), role="cream", chamfer=0.5)
    m.box("Head__nose", size=(1.2, 0.4, 0.7), at=(0, -8.15, 9.25), role="nose", chamfer=0.15)
    eyes(m, 1.3, -6.8, 10.5, w=0.9, h=1.1)
    # Crinière : un cadre épais autour de la tête, qui descend sur le poitrail, mèches plus foncées au bord
    m.box("Head__maneTop", size=(7.4, 2.6, 1.9), at=(0, -3.6, 12.75), role="mane", chamfer=0.6)
    m.box("Head__maneLow", size=(6.2, 2.6, 2.4), at=(0, -3.6, 6.9), role="mane", chamfer=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__maneSide{side}", size=(1.9, 2.6, 6.4), at=(s * 3.5, -3.6, 9.7), role="mane", chamfer=0.6)
        for i, z in enumerate((7.6, 9.7, 11.8)):
            m.box(f"Head__lock{i}{side}", size=(0.9, 1.8, 1.3), at=(s * 4.75, -3.6, z), role="maneDeep", chamfer=0.25)
        m.box(f"Head__lockTop{side}", size=(1.3, 1.8, 0.9), at=(s * 1.9, -3.6, 13.95), role="maneDeep", chamfer=0.25)
        m.box(f"Head__ear{side}", size=(1.3, 0.7, 1.1), at=(s * 2.6, -5.0, 12.1), role="coat", chamfer=0.25)
        # Pattes : solides, grosses pattes crème
        for leg, y in (("F", -1.2), ("B", 4.8)):
            m.box(f"Leg{leg}{side}__shin", size=(1.7, 1.7, 4.2), at=(s * 1.9, y, 2.3), role="coat", chamfer=0.3)
            m.box(f"Leg{leg}{side}__paw", size=(2.0, 2.3, 0.9), at=(s * 1.9, y - 0.2, 0.45), role="cream", chamfer=0.3)
    m.box("Head__lockTopMid", size=(1.3, 1.8, 0.9), at=(0, -3.6, 14.05), role="maneDeep", chamfer=0.25)
    # Halo : onze rayons de soleil lumineux derrière la crinière, en éventail au-dessus et sur les côtés de
    # la tête (pas dessous : ils entreraient dans le corps), longs et courts en alternance
    for i in range(11):
        a = math.radians(-30 + i * 24)
        r1 = 8.4 if i % 2 == 0 else 7.2
        c, sn = math.cos(a), math.sin(a)
        m.beam(f"HeadGlowA__ray{i}", start=(4.2 * c, -2.15, 9.8 + 4.2 * sn), end=(r1 * c, -2.15, 9.8 + r1 * sn), role="ray", width=0.35, depth=1.3, taper=0.3)
    # Cercle du halo, juste derrière les rayons
    for i in range(14):
        a0, a1 = math.radians(-42 + i * 19), math.radians(-42 + (i + 1) * 19)
        m.beam(f"HeadGlowA__ring{i}", start=(6.0 * math.cos(a0), -1.85, 9.8 + 6.0 * math.sin(a0)), end=(6.0 * math.cos(a1), -1.85, 9.8 + 6.0 * math.sin(a1)), role="ray", width=0.3, depth=0.6)
    # Queue : fine, qui retombe puis remonte, houppe en flamme lumineuse
    m.beam("Tail__stem", start=(0, 6.2, 8.0), end=(0, 8.4, 5.8), role="coat", width=0.5, depth=0.5)
    m.beam("Tail__tip", start=(0, 8.3, 5.85), end=(0, 9.0, 7.4), role="coat", width=0.45, depth=0.45)
    m.box("TailGlowA__flame", size=(1.1, 1.1, 1.5), at=(0, 9.1, 8.1), role="flame", chamfer=0.3)
    return m


def solar_lion_egg():
    # Œuf du Lion solaire : bas crème, haut doré, zigzag de crinière orange ; couronne de petits rayons
    m = new("SolarLionEgg", **SOLAR_LION)
    egg(m, low="cream", high="coat", zigzag="mane", spot="maneDeep")
    for i in range(5):
        a = math.radians(i * 72)
        m.box(f"Shell__ray{i}", size=(0.5, 0.5, 1.1), at=(1.0 * math.cos(a), 1.0 * math.sin(a), 8.35), role="mane", chamfer=0.1, taper=0.4)
    return m


BUILDERS = {
    "Meerkat": meerkat,
    "MeerkatEgg": meerkat_egg,
    "Warthog": warthog,
    "WarthogEgg": warthog_egg,
    "Zebra": zebra,
    "ZebraEgg": zebra_egg,
    "Ostrich": ostrich,
    "OstrichEgg": ostrich_egg,
    "Giraffe": giraffe,
    "GiraffeEgg": giraffe_egg,
    "Rhino": rhino,
    "RhinoEgg": rhino_egg,
    "Elephant": elephant,
    "ElephantEgg": elephant_egg,
    "SolarLion": solar_lion,
    "SolarLionEgg": solar_lion_egg,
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
    "Zebra": {
        "Body": (0, 1.0, 4.0),
        "Head": (0, -4.2, 11.0),
        "LegFL": (1.75, -2.0, 4.0),
        "LegFR": (-1.75, -2.0, 4.0),
        "LegBL": (1.75, 4.0, 4.0),
        "LegBR": (-1.75, 4.0, 4.0),
        "Tail": (0, 5.1, 8.0),
    },
    "Ostrich": {
        "Body": (0, 0.6, 6.4),
        "Head": (0, -2.1, 10.2),
        "WingL": (2.7, -0.8, 9.8),
        "WingR": (-2.7, -0.8, 9.8),
        "LegFL": (1.3, 0.3, 6.4),
        "LegFR": (-1.3, 0.3, 6.4),
        "Tail": (0, 3.4, 9.4),
    },
    "Giraffe": {
        "Body": (0, 1.0, 8.6),
        "Head": (0, -2.4, 12.2),
        "LegFL": (1.75, -2.0, 8.6),
        "LegFR": (-1.75, -2.0, 8.6),
        "LegBL": (1.75, 4.0, 8.6),
        "LegBR": (-1.75, 4.0, 8.6),
        "Tail": (0, 5.0, 12.0),
    },
    "Rhino": {
        "Body": (0, 1.4, 4.0),
        "Head": (0, -2.8, 7.2),
        "LegFL": (2.1, -1.4, 3.8),
        "LegFR": (-2.1, -1.4, 3.8),
        "LegBL": (2.1, 4.0, 3.8),
        "LegBR": (-2.1, 4.0, 3.8),
        "Tail": (0, 5.7, 7.6),
    },
    "Elephant": {
        "Body": (0, 1.6, 5.0),
        "Head": (0, -2.6, 9.4),
        "EarL": (2.6, -4.0, 10.4),
        "EarR": (-2.6, -4.0, 10.4),
        "LegFL": (2.3, -1.0, 4.4),
        "LegFR": (-2.3, -1.0, 4.4),
        "LegBL": (2.3, 4.2, 4.4),
        "LegBR": (-2.3, 4.2, 4.4),
        "Tail": (0, 6.3, 9.2),
    },
    "SolarLion": {
        "Body": (0, 1.8, 4.2),
        "Head": (0, -2.6, 9.0),
        "LegFL": (1.9, -1.2, 4.2),
        "LegFR": (-1.9, -1.2, 4.2),
        "LegBL": (1.9, 4.8, 4.2),
        "LegBR": (-1.9, 4.8, 4.2),
        "Tail": (0, 6.2, 8.0),
    },
}

# Pièces tenues par une autre que le corps (les autres : par le corps, ou par le sol pour les pattes)
PARENTS = {
    "Elephant": {"EarL": "Head", "EarR": "Head"},
}
