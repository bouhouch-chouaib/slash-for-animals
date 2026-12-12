# Animaux de la Prairie et leurs œufs (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son
# en-tête pour le lancer. Chaque animal va dans ReplicatedStorage/Assets/Animals/<Id>, son œuf dans
# ReplicatedStorage/Assets/Eggs/<Id>. Ses animations sont dans Config/AnimalAnims.

import math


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


# Oreilles du Lapin : base sur le dessus de la tête, penchées vers l'extérieur
EAR_BASE, EAR_TILT = (1.45, -1.7, 9.6), 9


def ear_at(s, along, forward=0.0):
    # Point à `along` studs de la base de l'oreille, le long de l'oreille penchée (s = 1 : gauche)
    t = math.radians(EAR_TILT)
    x, y, z = EAR_BASE
    return (s * (x + along * math.sin(t)), y + forward, z + along * math.cos(t))


def bunny():
    # Lapin (Commun) : grandes oreilles, queue pompon. Fourrure sable, museau et ventre crème
    m = new(
        "Bunny",
        fur=fur("#E9C9A1"), dark=fur("#C99E74"), cream=fur("#FFF3E0"),
        pink=flat("#FF9DB5"), blush=flat("#FFB3B8"),
    )
    # Corps : ramassé, posé bas, ventre clair
    m.box("Body__main", size=(5.4, 6.4, 4.2), at=(0, 0.6, 3.3), role="fur", chamfer=1.0)
    m.box("Body__belly", size=(3.4, 0.5, 2.6), at=(0, -2.65, 3.0), role="cream", chamfer=0.24)
    # Tête : grosse et ronde, museau crème, nez rose, deux dents
    m.box("Head__main", size=(6.6, 5.6, 5.0), at=(0, -2.3, 7.5), role="fur", chamfer=1.2)
    m.box("Head__muzzle", size=(3.0, 0.6, 1.8), at=(0, -5.15, 6.5), role="cream", chamfer=0.3)
    m.box("Head__nose", size=(0.9, 0.4, 0.6), at=(0, -5.5, 7.25), role="pink", chamfer=0.12)
    m.box("Head__teeth", size=(0.8, 0.3, 0.55), at=(0, -5.5, 5.75), role="white", chamfer=0.05)
    eyes(m, 1.95, -5.05, 8.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.0, 0.3, 0.6), at=(s * 2.3, -5.05, 6.7), role="blush", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        # Oreilles : très longues (la silhouette), intérieur rose, pointe plus foncée
        rot = (0, s * EAR_TILT, 0)
        m.box(f"Ear{side}__main", size=(1.6, 1.0, 5.2), at=ear_at(s, 2.6), role="fur", chamfer=0.4, rot=rot)
        m.box(f"Ear{side}__inner", size=(0.85, 0.3, 3.8), at=ear_at(s, 2.6, -0.42), role="pink", chamfer=0.12, rot=rot)
        m.box(f"Ear{side}__tip", size=(1.65, 1.05, 1.0), at=ear_at(s, 5.0), role="dark", chamfer=0.4, rot=rot)
        # Pattes avant : courtes, bout crème
        m.box(f"LegF{side}__shin", size=(1.2, 1.2, 1.4), at=(s * 1.4, -1.7, 1.0), role="fur", chamfer=0.25)
        m.box(f"LegF{side}__paw", size=(1.4, 1.6, 0.7), at=(s * 1.4, -2.0, 0.35), role="cream", chamfer=0.2)
        # Pattes arrière : grosse cuisse sur le côté, long pied à plat
        m.box(f"LegB{side}__thigh", size=(1.4, 3.0, 2.8), at=(s * 2.55, 1.7, 2.42), role="fur", chamfer=0.6)
        m.box(f"LegB{side}__foot", size=(1.5, 3.2, 1.05), at=(s * 2.35, 0.9, 0.525), role="dark", chamfer=0.25)
    # Queue : pompon crème
    m.box("Tail__pom", size=(2.2, 2.0, 2.2), at=(0, 4.15, 3.6), role="cream", chamfer=0.8)
    return m


def bunny_egg():
    # Œuf du Lapin : sable, zigzag crème, taches roses, et deux petites oreilles sur le dessus
    m = new("BunnyEgg", fur=fur("#E9C9A1"), dark=fur("#C99E74"), cream=flat("#FFF3E0"), pink=flat("#FF9DB5"))
    egg(m, low="dark", high="fur", zigzag="cream", spot="pink")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(0.6, 0.45, 1.6), at=(s * 0.55, 0, 8.3), role="fur", chamfer=0.18, rot=(0, s * 14, 0))
        m.box(f"Shell__earIn{side}", size=(0.3, 0.2, 1.1), at=(s * 0.55, -0.22, 8.3), role="pink", chamfer=0.06, rot=(0, s * 14, 0))
    return m


def frog():
    # Grenouille (Commun) : yeux en haut de la tête, ventre clair. Vert prairie, taches vert foncé
    # (la Grenouille dard de la Jungle est bleue à pois noirs : rien en commun)
    m = new(
        "Frog",
        green=fur("#6DD34F"), dark=fur("#3FA548"), belly=fur("#F1F7B5"), blush=flat("#FF9DB5"),
    )
    # Corps : large, posé bas, assis vers l'arrière
    m.box("Body__main", size=(6.0, 5.6, 3.6), at=(0, 1.0, 2.6), role="green", chamfer=1.0)
    m.box("Body__belly", size=(3.8, 0.5, 2.2), at=(0, -1.85, 2.3), role="belly", chamfer=0.22)
    for i, (x, y, w) in enumerate([(1.2, 2.2, 1.1), (-1.5, 3.0, 0.9), (0.2, 3.4, 0.7)]):
        m.box(f"Body__spot{i}", size=(w, w, 0.3), at=(x, y, 4.33), role="dark", chamfer=0.1)
    # Tête : plus large que le corps et plate, menton clair, grande bouche souriante
    m.box("Head__main", size=(7.2, 5.4, 3.4), at=(0, -1.8, 5.5), role="green", chamfer=1.0)
    m.box("Head__chin", size=(4.8, 0.5, 1.4), at=(0, -4.38, 4.55), role="belly", chamfer=0.2)
    m.box("Head__mouth", size=(3.4, 0.3, 0.3), at=(0, -4.6, 5.25), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.6, 0.3, 0.3), at=(s * 1.75, -4.6, 5.36), role="ink", rot=(0, -s * 35, 0))
        m.box(f"Head__nostril{side}", size=(0.35, 0.25, 0.25), at=(s * 0.6, -4.55, 6.05), role="dark")
        m.box(f"Head__cheek{side}", size=(1.0, 0.3, 0.6), at=(s * 2.3, -4.55, 5.75), role="blush", chamfer=0.1)
        # Yeux en haut de la tête : deux bosses rondes, l'œil sur leur face avant
        m.box(f"Head__dome{side}", size=(2.4, 2.4, 2.2), at=(s * 2.0, -2.62, 7.52), role="green", chamfer=0.75)
    eyes(m, 2.0, -3.9, 7.8, w=1.3, h=1.4)
    m.box("Head__spot", size=(1.0, 1.0, 0.3), at=(0, -0.6, 7.12), role="dark", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes avant : bras fins, main palmée à trois doigts
        m.box(f"LegF{side}__arm", size=(1.0, 1.0, 2.0), at=(s * 2.1, -2.2, 1.5), role="green", chamfer=0.25)
        m.box(f"LegF{side}__hand", size=(1.6, 1.4, 0.5), at=(s * 2.2, -2.7, 0.25), role="dark", chamfer=0.12)
        for i, dx in enumerate((-0.55, 0.0, 0.55)):
            m.box(f"LegF{side}__toe{i}", size=(0.57, 0.8, 0.4), at=(s * 2.2 + dx, -3.6, 0.2), role="dark", chamfer=0.08)
        # Pattes arrière : grosse cuisse repliée sur le côté, long pied palmé à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.7, 3.8, 2.6), at=(s * 3.35, 1.8, 1.9), role="green", chamfer=0.7)
        m.box(f"LegB{side}__spot", size=(0.3, 1.0, 0.9), at=(s * 4.12, 2.2, 2.3), role="dark", chamfer=0.1)
        m.box(f"LegB{side}__foot", size=(2.0, 3.0, 0.6), at=(s * 3.6, -0.4, 0.3), role="dark", chamfer=0.15)
        for i, dx in enumerate((-0.65, 0.0, 0.65)):
            m.box(f"LegB{side}__toe{i}", size=(0.67, 0.9, 0.45), at=(s * 3.6 + dx, -2.2, 0.225), role="dark", chamfer=0.08)
    return m


def frog_egg():
    # Œuf de la Grenouille : vert, zigzag crème, taches vert foncé, et ses deux yeux qui dépassent en haut
    m = new("FrogEgg", green=fur("#6DD34F"), dark=fur("#3FA548"), belly=flat("#F1F7B5"))
    egg(m, low="dark", high="green", zigzag="belly", spot="dark")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__dome{side}", size=(1.0, 1.0, 0.9), at=(s * 0.6, -0.1, 8.15), role="green", chamfer=0.3)
        m.box(f"Shell__eye{side}", size=(0.5, 0.2, 0.55), at=(s * 0.6, -0.62, 8.2), role="ink", chamfer=0.05)
    return m


def sheep():
    # Mouton (Peu commun) : laine en grosses touffes blanches bombées, tête gris anthracite. Sur ce visage
    # sombre, les yeux sont blancs avec une pupille encre, pour rester lisibles
    m = new(
        "Sheep",
        wool=fur("#F7F4EE"), shade=fur("#E2DACB"), face=fur("#3B3D4A"), muzzle=flat("#5B5E6E"), pink=flat("#FF9DB5"),
    )
    # Corps : un bloc de laine posé bas, couvert de touffes rondes qui dépassent
    m.box("Body__main", size=(7.0, 8.0, 4.6), at=(0, 0.8, 4.6), role="wool", chamfer=1.4)
    tufts = []
    # Dessus en dôme : la touffe du milieu monte le plus, les coins le moins ; un léger tour à chacune
    for i, x in enumerate((-2.2, 0.0, 2.2)):
        for j, y in enumerate((-1.8, 0.8, 3.4)):
            rise = 0.25 * ((i == 1) + (j == 1)) + 0.25 * ((i == 1) and (j == 1))
            tufts.append(((2.6, 2.6, 1.6), (x, y, 6.85 + rise), (i * 3 + j) % 3 * 8 - 8))
    # Flancs bombés au milieu
    for s in (1, -1):
        for j, y in enumerate((-1.8, 0.8, 3.4)):
            for k, z in enumerate((3.6, 5.6)):
                tufts.append(((1.6, 2.6, 2.4), (s * (3.45 + 0.3 * (j == 1)), y + (0.2 if (j + k) % 2 else -0.2), z), (j + k) % 2 * 10 - 5))
    for i, x in enumerate((-1.6, 1.6)):
        for k, z in enumerate((3.6, 5.6)):
            tufts.append(((2.8, 1.6, 2.4), (x, 4.75, z), (i + k) % 2 * 10 - 5))
    tufts.append(((3.4, 1.4, 2.2), (0, -3.15, 3.6), 0))
    for n, (size, at, turn) in enumerate(tufts):
        m.box(f"Body__tuft{n}", size=size, at=at, role="shade" if n % 3 == 1 else "wool", chamfer=0.8, rot=(0, 0, turn))
    # Tête : grosse et sombre, petit museau, nez rose, oreilles tombantes, touffe de laine sur le front
    m.box("Head__main", size=(5.0, 4.4, 4.4), at=(0, -4.7, 7.6), role="face", chamfer=0.8)
    m.box("Head__muzzle", size=(2.2, 0.5, 1.1), at=(0, -7.05, 6.4), role="muzzle", chamfer=0.2)
    m.box("Head__nose", size=(0.8, 0.3, 0.35), at=(0, -7.35, 6.7), role="pink", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        # Œil blanc, pupille encre en bas vers le nez, reflet en haut à gauche (même côté sur les deux)
        m.box(f"Head__eyeWhite{side}", size=(1.3, 0.3, 1.6), at=(s * 1.15, -6.95, 8.2), role="white", chamfer=0.15)
        m.box(f"Head__eye{side}", size=(0.85, 0.3, 1.05), at=(s * 1.05, -7.05, 8.0), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.32, 0.2, 0.32), at=(s * 1.05 - 0.2, -7.2, 8.3), role="white")
        m.box(f"Head__cheek{side}", size=(0.5, 0.3, 0.4), at=(s * 1.45, -6.95, 6.95), role="pink", chamfer=0.06)
        m.box(f"Head__ear{side}", size=(2.0, 1.0, 0.85), at=(s * 3.05, -4.6, 8.0), role="face", chamfer=0.3, rot=(0, -s * 25, 0))
        m.box(f"Head__earIn{side}", size=(1.1, 0.25, 0.42), at=(s * 3.1, -5.08, 7.98), role="pink", chamfer=0.06, rot=(0, -s * 25, 0))
    m.box("Head__tuft", size=(3.2, 2.6, 1.4), at=(0, -4.4, 10.05), role="wool", chamfer=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__tuft{side}", size=(1.5, 1.7, 1.1), at=(s * 1.45, -5.15, 9.8), role="shade", chamfer=0.45)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : courtes et sombres, sabot encre
        for leg, y in (("F", -1.8), ("B", 3.2)):
            m.box(f"Leg{leg}{side}__shin", size=(1.3, 1.3, 2.0), at=(s * 2.0, y, 1.6), role="face", chamfer=0.25)
            m.box(f"Leg{leg}{side}__hoof", size=(1.45, 1.5, 0.65), at=(s * 2.0, y - 0.05, 0.325), role="ink", chamfer=0.12)
    # Queue : petite touffe de laine
    m.box("Tail__wool", size=(1.8, 1.4, 1.8), at=(0, 5.45, 5.6), role="wool", chamfer=0.6)
    return m


def sheep_egg():
    # Œuf du Mouton : laine blanche, zigzag anthracite, taches crème, une touffe et deux oreilles sur le dessus
    m = new("SheepEgg", wool=fur("#F7F4EE"), shade=fur("#E2DACB"), face=flat("#3B3D4A"), pink=flat("#FF9DB5"))
    egg(m, low="shade", high="wool", zigzag="face", spot="shade")
    m.box("Shell__tuft", size=(1.3, 1.3, 0.8), at=(0, 0, 8.2), role="wool", chamfer=0.3)
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.0, 0.45, 0.4), at=(s * 1.0, 0, 7.75), role="face", chamfer=0.12, rot=(0, -s * 25, 0))
    return m


def pig():
    # Cochon (Peu commun) : groin carré qui dépasse, queue en tire-bouchon. Rose, groin plus soutenu,
    # oreilles qui tombent vers l'avant, sabots vieux rose
    m = new(
        "Pig",
        pink=fur("#FFB7C8"), dark=fur("#F28EA8"), snout=fur("#FF97B0"), hole=flat("#B84F6E"),
        hoof=flat("#8E4A5E"), blush=flat("#FF7A9C"),
    )
    # Corps : un tonneau rond, posé sur des pattes courtes, quelques taches plus foncées sur le dos
    m.box("Body__main", size=(6.4, 6.8, 4.8), at=(0, 1.0, 4.5), role="pink", chamfer=1.4)
    for i, (x, y, w) in enumerate([(1.2, 2.2, 1.4), (-1.3, 3.2, 1.0), (-0.7, 0.6, 0.8)]):
        m.box(f"Body__spot{i}", size=(w, w * 1.2, 0.3), at=(x, y, 7.02), role="dark", chamfer=0.1)
    # Tête : grosse et ronde ; le groin carré dépasse franchement, deux narines
    m.box("Head__main", size=(6.2, 5.0, 5.2), at=(0, -4.2, 7.2), role="pink", chamfer=1.2)
    m.box("Head__snout", size=(3.0, 1.3, 2.0), at=(0, -7.2, 6.3), role="snout", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.55, 0.3, 0.85), at=(s * 0.65, -7.86, 6.3), role="hole", chamfer=0.08)
        m.box(f"Head__cheek{side}", size=(0.8, 0.3, 0.5), at=(s * 2.3, -6.68, 6.6), role="blush", chamfer=0.08)
        # Oreilles : posées sur le dessus de la tête, rabattues vers l'avant
        m.box(f"Head__ear{side}", size=(2.1, 2.2, 0.6), at=(s * 1.9, -4.9, 9.85), role="dark", chamfer=0.25, rot=(35, 0, s * 14))
    eyes(m, 1.55, -6.7, 8.2, w=1.0, h=1.3)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : courtes et épaisses, sabot vieux rose
        for leg, y in (("F", -1.3), ("B", 3.0)):
            m.box(f"Leg{leg}{side}__shin", size=(1.5, 1.5, 2.0), at=(s * 2.0, y, 1.6), role="pink", chamfer=0.3)
            m.box(f"Leg{leg}{side}__hoof", size=(1.6, 1.6, 0.6), at=(s * 2.0, y - 0.05, 0.3), role="hoof", chamfer=0.12)
    # Queue en tire-bouchon : de petits cubes qui tournent en spirale vers l'arrière
    for i in range(7):
        a = math.radians(i * 75)
        m.box(f"Tail__c{i}", size=(0.7, 0.7, 0.7), at=(0.5 * math.cos(a), 4.2 + 0.28 * i, 6.0 + 0.5 * math.sin(a)), role="dark", chamfer=0.15)
    return m


def pig_egg():
    # Œuf du Cochon : rose, zigzag vieux rose, taches roses foncées ; un petit groin et deux oreilles
    m = new("PigEgg", pink=fur("#FFB7C8"), dark=fur("#F28EA8"), snout=fur("#FF97B0"), hole=flat("#B84F6E"))
    egg(m, low="dark", high="pink", zigzag="hole", spot="dark")
    m.box("Shell__snout", size=(1.5, 0.7, 1.0), at=(0, -2.75, 4.9), role="snout", chamfer=0.15)
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__nostril{side}", size=(0.3, 0.2, 0.45), at=(s * 0.33, -3.12, 4.9), role="hole", chamfer=0.05)
        m.box(f"Shell__ear{side}", size=(1.0, 1.0, 0.4), at=(s * 0.85, -0.2, 7.85), role="dark", chamfer=0.12, rot=(-30, 0, -s * 12))
    return m


def fox():
    # Renard (Rare) : queue énorme et touffue, bout blanc, qui remonte derrière lui. Roux orangé,
    # poitrail, joues et museau blancs, chaussettes et pointes d'oreilles brun sombre
    m = new(
        "Fox",
        orange=fur("#FF8A3D"), deep=fur("#E8692A"), snow=fur("#FFF6EC"), dark=fur("#4A3340"),
    )
    # Corps : plus fin que les autres, poitrail blanc
    m.box("Body__main", size=(5.2, 7.2, 4.2), at=(0, 0.8, 4.6), role="orange", chamfer=1.2)
    m.box("Body__chest", size=(3.0, 0.5, 2.6), at=(0, -3.0, 4.3), role="snow", chamfer=0.25)
    # Tête : museau pointu blanc en deux crans, truffe encre, collerette blanche sur les joues
    m.box("Head__main", size=(5.6, 4.6, 4.4), at=(0, -4.3, 7.4), role="orange", chamfer=1.1)
    m.box("Head__muzzle", size=(2.4, 1.4, 1.4), at=(0, -7.0, 6.4), role="snow", chamfer=0.35)
    m.box("Head__muzzleTip", size=(1.4, 0.9, 1.0), at=(0, -8.0, 6.5), role="snow", chamfer=0.2)
    m.box("Head__nose", size=(0.8, 0.3, 0.5), at=(0, -8.5, 6.85), role="ink", chamfer=0.08)
    eyes(m, 1.35, -6.6, 8.1, w=1.0, h=1.2)
    for side, s in (("L", 1), ("R", -1)):
        # Joues blanches à plat sur le bas du visage
        m.box(f"Head__cheek{side}", size=(1.2, 0.3, 1.1), at=(s * 1.6, -6.62, 6.65), role="snow", chamfer=0.12)
        # Oreilles : de vraies pointes (pyramides), un peu écartées, bout sombre
        lean = (0, s * 12, 0)
        m.prism(f"Head__ear{side}", radius=1.35, height=2.6, at=(s * 1.75, -3.6, 10.5), role="orange", sides=4, turn=45, taper=0.22, rot=lean)
        m.prism(f"Head__earTip{side}", radius=0.6, height=0.9, at=(s * 1.98, -3.6, 11.55), role="dark", sides=4, turn=45, taper=0.3, rot=lean)
        # Pattes : fines, chaussettes sombres
        for leg, y in (("F", -1.6), ("B", 3.2)):
            m.box(f"Leg{leg}{side}__shin", size=(1.1, 1.1, 2.7), at=(s * 1.7, y, 1.6), role="orange", chamfer=0.2)
            m.box(f"Leg{leg}{side}__sock", size=(1.25, 1.3, 1.0), at=(s * 1.7, y - 0.05, 0.5), role="dark", chamfer=0.15)
    # Queue : énorme et touffue, plus large que le corps ; elle part vers l'arrière et remonte en une seule
    # masse penchée, le bout est blanc
    m.box("Tail__base", size=(2.2, 2.8, 2.2), at=(0, 5.1, 5.4), role="orange", chamfer=0.7, rot=(-50, 0, 0))
    m.box("Tail__mid", size=(3.6, 4.4, 3.8), at=(0, 7.5, 6.9), role="orange", chamfer=1.2, rot=(-40, 0, 0))
    m.box("Tail__high", size=(3.6, 3.6, 3.6), at=(0, 9.0, 8.9), role="deep", chamfer=1.2, rot=(-25, 0, 0))
    m.box("Tail__tip", size=(2.9, 2.9, 2.7), at=(0, 9.5, 10.9), role="snow", chamfer=1.0, rot=(-20, 0, 0))
    return m


def fox_egg():
    # Œuf du Renard : bas blanc, haut roux, zigzag brun sombre ; deux oreilles pointues sur le dessus
    m = new("FoxEgg", orange=fur("#FF8A3D"), deep=fur("#E8692A"), snow=fur("#FFF6EC"), dark=flat("#4A3340"))
    egg(m, low="snow", high="orange", zigzag="dark", spot="deep")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(0.9, 0.5, 1.0), at=(s * 0.75, 0, 8.2), role="orange", chamfer=0.15)
        m.box(f"Shell__earTip{side}", size=(0.55, 0.4, 0.6), at=(s * 0.78, 0, 8.9), role="dark", chamfer=0.1)
    return m


RAINBOW = ("#FF5E5E", "#FFA63D", "#FFE45C", "#6BE06B", "#4DA8FF", "#A66BFF")


def pony():
    # Poney (Épique) : crinière arc-en-ciel courte, taillée en brosse droite, et queue courte assortie.
    # Robe crème, museau sable, sabots sombres. Ni ailes, ni corne, ni robe pastel, ni crinière longue :
    # il ne doit rappeler aucun poney de dessin animé (doc 03 §4 bis)
    m = new(
        "Pony",
        coat=fur("#FFF1DC"), shade=fur("#F2DCBC"), muzzle=fur("#E2B98A"), hoof=flat("#5A4038"), hole=flat("#8A5A48"),
        **{f"mane{i}": fur(c) for i, c in enumerate(RAINBOW)},
    )
    # Corps : haut sur pattes ; cou épais qui monte en penchant vers l'avant
    m.box("Body__main", size=(5.4, 8.4, 4.6), at=(0, 1.0, 6.2), role="coat", chamfer=1.3)
    m.box("Body__neck", size=(3.4, 3.2, 4.6), at=(0, -3.4, 9.6), role="coat", chamfer=0.9, rot=(30, 0, 0))
    # Tête : courte et ronde (chibi), museau sable étroit qui avance, deux naseaux, yeux au-dessus
    m.box("Head__main", size=(4.2, 4.6, 4.0), at=(0, -5.8, 12.2), role="coat", chamfer=1.1)
    m.box("Head__muzzle", size=(2.8, 2.0, 2.2), at=(0, -8.6, 11.0), role="muzzle", chamfer=0.55)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.45, 0.25, 0.45), at=(s * 0.6, -9.62, 11.35), role="hole", chamfer=0.06)
        m.prism(f"Head__ear{side}", radius=0.8, height=1.7, at=(s * 1.35, -4.7, 14.52), role="shade", sides=4, turn=45, taper=0.22, rot=(0, s * 15, 0))
    eyes(m, 1.2, -8.1, 12.9, w=0.95, h=1.1)
    # Crinière : brosse courte et droite aux six couleurs, du toupet (rouge) au garrot (violet)
    m.box("Head__mane0", size=(1.8, 1.5, 1.5), at=(0, -7.6, 14.35), role="mane0", chamfer=0.35)
    m.box("Head__mane1", size=(1.8, 2.0, 2.0), at=(0, -6.0, 14.75), role="mane1", chamfer=0.4)
    m.box("Head__mane2", size=(1.8, 2.0, 2.0), at=(0, -4.2, 14.05), role="mane2", chamfer=0.4, rot=(25, 0, 0))
    for i, (y, z) in enumerate([(-2.06, 11.99), (-1.36, 10.78), (-0.66, 9.57)]):
        m.box(f"Body__mane{i}", size=(1.8, 2.2, 1.8), at=(0, y, z), role=f"mane{i + 3}", chamfer=0.4, rot=(30, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : longues, sabot sombre
        for leg, y in (("F", -2.0), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__shin", size=(1.4, 1.4, 3.8), at=(s * 1.75, y, 2.5), role="coat", chamfer=0.25)
            m.box(f"Leg{leg}{side}__hoof", size=(1.6, 1.6, 0.8), at=(s * 1.75, y - 0.05, 0.4), role="hoof", chamfer=0.15)
    # Queue : courte, trois touffes arc-en-ciel qui partent en arrière et tombent
    for i, (y, z) in enumerate([(5.6, 7.9), (6.3, 6.8), (6.7, 5.6)]):
        m.box(f"Tail__tuft{i}", size=(2.0, 1.9, 1.9), at=(0, y, z), role=f"mane{i * 2 + 1}", chamfer=0.45)
    return m


def pony_egg():
    # Œuf du Poney : crème, zigzag violet, taches sable ; une brosse arc-en-ciel sur le dessus
    m = new(
        "PonyEgg", coat=fur("#FFF1DC"), shade=fur("#F2DCBC"), muzzle=fur("#E2B98A"), zig=flat("#A66BFF"),
        **{f"mane{i}": fur(c) for i, c in enumerate(RAINBOW)},
    )
    egg(m, low="shade", high="coat", zigzag="zig", spot="muzzle")
    for i in range(4):
        m.box(f"Shell__mane{i}", size=(0.9, 0.8, 0.8), at=(0, -1.2 + i * 0.8, 8.0 - abs(i - 1.5) * 0.25), role=f"mane{i + 1}", chamfer=0.2)
    return m


STAG = dict(
    coat=fur("#C98A55"), cream=fur("#F6E6CC"), bone=fur("#EBD9B4"), hoof=flat("#4A3340"),
    petalA=fur("#FF9AD5"), petalB=fur("#8FD8FF"), heart=fur("#FFF27A"),
)


def flower(m, name, x, y, z, petal, glow=None):
    # Petite fleur posée : corolle carrée et cœur jaune clair. `glow` : pièce lumineuse qui prend la corolle
    # (« HeadGlowA »), le cœur reste dans la pièce de `name`
    piece, detail = name.split("__")
    m.box(f"{glow or piece}__{detail}", size=(1.4, 1.4, 0.55), at=(x, y, z - 0.1), role=petal, chamfer=0.22)
    m.box(f"{piece}__{detail}Heart", size=(0.6, 0.6, 0.3), at=(x, y, z + 0.22), role="heart", chamfer=0.08)


def glade_stag():
    # Cerf des clairières (Légendaire) : grands bois couleur os, ornés de petites fleurs lumineuses
    # (corolles roses et bleues en Neon, pièces HeadGlowA et HeadGlowB). Robe fauve tachetée de crème sur le dos, museau et poitrail crème, queue courte
    # au revers blanc, longues pattes fines
    m = new("GladeStag", **STAG)
    m.box("Body__main", size=(5.2, 8.0, 4.4), at=(0, 1.0, 6.4), role="coat", chamfer=1.3)
    m.box("Body__chest", size=(3.0, 0.5, 2.6), at=(0, -3.05, 6.3), role="cream", chamfer=0.25)
    for i, (x, y) in enumerate([(0.8, -0.8), (-0.9, 0.8), (0.6, 2.4), (-0.5, 3.6)]):
        m.box(f"Body__spot{i}", size=(0.9, 0.9, 0.3), at=(x, y, 8.6), role="cream", chamfer=0.1)
    m.box("Body__neck", size=(3.0, 3.0, 4.6), at=(0, -3.3, 9.8), role="coat", chamfer=0.9, rot=(25, 0, 0))
    # Tête : museau crème, truffe encre, oreilles écartées sur les côtés
    m.box("Head__main", size=(4.0, 4.4, 3.8), at=(0, -5.4, 12.4), role="coat", chamfer=1.0)
    m.box("Head__muzzle", size=(2.6, 1.8, 2.0), at=(0, -8.2, 11.4), role="cream", chamfer=0.5)
    m.box("Head__nose", size=(1.0, 0.3, 0.6), at=(0, -9.12, 11.95), role="ink", chamfer=0.1)
    eyes(m, 1.15, -7.6, 12.92, w=0.95, h=1.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ear{side}", size=(1.7, 0.5, 1.0), at=(s * 2.65, -4.6, 13.5), role="coat", chamfer=0.2, rot=(0, s * -20, 0))
        m.box(f"Head__earIn{side}", size=(1.1, 0.2, 0.6), at=(s * 2.75, -4.88, 13.45), role="cream", chamfer=0.06, rot=(0, s * -20, 0))
        # Bois : un tronc droit, une branche vers l'extérieur qui remonte, un andouiller vers l'avant ;
        # une fleur au bout de chaque pointe
        m.box(f"Head__antler{side}", size=(0.7, 0.7, 4.4), at=(s * 1.3, -4.4, 16.4), role="bone", chamfer=0.15)
        m.box(f"Head__antlerArm{side}", size=(2.4, 0.7, 0.7), at=(s * 2.4, -4.4, 16.3), role="bone", chamfer=0.15)
        m.box(f"Head__antlerOut{side}", size=(0.7, 0.7, 2.0), at=(s * 3.25, -4.4, 17.5), role="bone", chamfer=0.15)
        m.box(f"Head__antlerFwd{side}", size=(0.6, 1.4, 0.6), at=(s * 1.3, -5.4, 17.4), role="bone", chamfer=0.12)
        flower(m, f"Head__flowerTop{side}", s * 1.3, -4.4, 18.85, "petalA", "HeadGlowA")
        flower(m, f"Head__flowerOut{side}", s * 3.25, -4.4, 18.75, "petalB", "HeadGlowB")
        flower(m, f"Head__flowerFwd{side}", s * 1.3, -5.9, 17.95, *(("petalA", "HeadGlowA") if s > 0 else ("petalB", "HeadGlowB")))
        # Pattes : longues et fines, sabots sombres
        for leg, y in (("F", -1.9), ("B", 3.9)):
            m.box(f"Leg{leg}{side}__shin", size=(1.2, 1.2, 4.0), at=(s * 1.6, y, 2.6), role="coat", chamfer=0.2)
            m.box(f"Leg{leg}{side}__hoof", size=(1.35, 1.35, 0.7), at=(s * 1.6, y - 0.05, 0.35), role="hoof", chamfer=0.12)
    # Queue : courte et relevée, revers blanc
    m.box("Tail__top", size=(1.4, 1.0, 1.8), at=(0, 5.3, 7.8), role="coat", chamfer=0.3, rot=(-30, 0, 0))
    m.box("Tail__white", size=(1.2, 0.6, 1.4), at=(0, 5.85, 7.55), role="cream", chamfer=0.2, rot=(-30, 0, 0))
    return m


def glade_stag_egg():
    # Œuf du Cerf : bas crème, haut fauve, zigzag os ; deux petits bois et une fleur sur le dessus
    m = new("GladeStagEgg", **STAG)
    egg(m, low="cream", high="coat", zigzag="bone", spot="cream")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__antler{side}", size=(0.45, 0.45, 1.4), at=(s * 0.8, 0, 8.4), role="bone", chamfer=0.1)
        m.box(f"Shell__antlerArm{side}", size=(0.8, 0.45, 0.45), at=(s * 1.15, 0, 8.7), role="bone", chamfer=0.1)
    flower(m, "Shell__flower", 0, -0.6, 8.25, "petalA")
    return m


BUILDERS = {
    "Chick": chick,
    "ChickEgg": chick_egg,
    "Bunny": bunny,
    "BunnyEgg": bunny_egg,
    "Frog": frog,
    "FrogEgg": frog_egg,
    "Sheep": sheep,
    "SheepEgg": sheep_egg,
    "Pig": pig,
    "PigEgg": pig_egg,
    "Fox": fox,
    "FoxEgg": fox_egg,
    "Pony": pony,
    "PonyEgg": pony_egg,
    "GladeStag": glade_stag,
    "GladeStagEgg": glade_stag_egg,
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
    "Bunny": {
        "Body": (0, 0.6, 1.4),
        "Head": (0, -1.6, 5.2),
        "EarL": EAR_BASE,
        "EarR": (-EAR_BASE[0], EAR_BASE[1], EAR_BASE[2]),
        "LegFL": (1.4, -1.7, 1.9),
        "LegFR": (-1.4, -1.7, 1.9),
        "LegBL": (2.5, 1.8, 3.0),
        "LegBR": (-2.5, 1.8, 3.0),
        "Tail": (0, 3.8, 3.6),
    },
    "Frog": {
        "Body": (0, 1.0, 1.0),
        "Head": (0, -1.0, 4.0),
        "LegFL": (2.1, -2.2, 2.4),
        "LegFR": (-2.1, -2.2, 2.4),
        "LegBL": (3.3, 2.8, 2.2),
        "LegBR": (-3.3, 2.8, 2.2),
    },
    "Sheep": {
        "Body": (0, 0.8, 2.4),
        "Head": (0, -3.6, 6.6),
        "LegFL": (2.0, -1.8, 2.4),
        "LegFR": (-2.0, -1.8, 2.4),
        "LegBL": (2.0, 3.2, 2.4),
        "LegBR": (-2.0, 3.2, 2.4),
        "Tail": (0, 4.9, 5.6),
    },
    "Pig": {
        "Body": (0, 1.0, 2.4),
        "Head": (0, -3.0, 6.6),
        "LegFL": (2.0, -1.3, 2.4),
        "LegFR": (-2.0, -1.3, 2.4),
        "LegBL": (2.0, 3.0, 2.4),
        "LegBR": (-2.0, 3.0, 2.4),
        "Tail": (0, 4.2, 6.0),
    },
    "Fox": {
        "Body": (0, 0.8, 2.6),
        "Head": (0, -2.9, 6.8),
        "LegFL": (1.7, -1.6, 2.6),
        "LegFR": (-1.7, -1.6, 2.6),
        "LegBL": (1.7, 3.2, 2.6),
        "LegBR": (-1.7, 3.2, 2.6),
        "Tail": (0, 4.4, 5.0),
    },
    "Pony": {
        "Body": (0, 1.0, 4.0),
        "Head": (0, -4.2, 11.0),
        "LegFL": (1.75, -2.0, 4.0),
        "LegFR": (-1.75, -2.0, 4.0),
        "LegBL": (1.75, 4.0, 4.0),
        "LegBR": (-1.75, 4.0, 4.0),
        "Tail": (0, 5.2, 8.0),
    },
    "GladeStag": {
        "Body": (0, 1.0, 4.2),
        "Head": (0, -4.0, 11.4),
        "LegFL": (1.6, -1.9, 4.2),
        "LegFR": (-1.6, -1.9, 4.2),
        "LegBL": (1.6, 3.9, 4.2),
        "LegBR": (-1.6, 3.9, 4.2),
        "Tail": (0, 5.0, 7.6),
    },
}

# Pièces tenues par une autre que le corps (les autres : par le corps, ou par le sol pour les pattes)
PARENTS = {
    "Bunny": {"EarL": "Head", "EarR": "Head"},
}
