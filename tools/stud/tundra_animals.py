import math
# Animaux de la Toundra et leurs œufs (doc 05 §3, zone hors V0), avec le kit commun tools/stud/animal_kit.py :
# voir son en-tête pour le lancer (remplacer meadow_animals.py par tundra_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

LEMMING = dict(
    rust=fur("#C4703A"), cream=fur("#F6E3C0"), pale=fur("#FFF3DE"), stripe=fur("#4A3226"), pink=flat("#FF9DB5"),
    dark=flat("#2E2420"), berry=flat("#E8344E"), leaf=flat("#4CB050"),
)


def lemming():
    # Lemming (Rare) : petite boule de fourrure assise sur son arrière-train, qui tient une baie rouge dans
    # ses pattes avant, contre la poitrine. Grosse tête ronde (chibi) posée sur le corps, joues rondes et
    # claires, raie brun foncé du front à la nuque, toutes petites oreilles rondes presque cachées dans la
    # fourrure, pas de cou, queue minuscule. Dos roux, ventre et museau crème (et non blanc, pour trancher sur
    # la neige et avec le Harfang)
    m = new("Lemming", **LEMMING)
    # Corps : boule posée au sol, ventre crème arrondi
    m.box("Body__main", size=(5.4, 4.8, 5.0), at=(0, 0.4, 2.9), role="rust", chamfer=1.7)
    m.box("Body__belly", size=(3.8, 1.2, 3.6), at=(0, -1.45, 2.7), role="cream", chamfer=0.55)
    # Tête : grosse, ronde, enfoncée dans le corps (pas de cou) ; raie sombre du front à la nuque
    m.box("Head__main", size=(4.8, 4.0, 3.8), at=(0, -0.6, 6.5), role="rust", chamfer=1.3)
    m.box("Head__stripe", size=(0.8, 2.6, 0.22), at=(0, -0.3, 8.33), role="stripe", chamfer=0.08)
    m.box("Head__stripeBack", size=(0.8, 0.22, 1.4), at=(0, 1.3, 7.9), role="stripe", chamfer=0.08)
    # Museau crème, truffe rose, bouche ; joues rondes et claires de chaque côté
    m.box("Head__muzzle", size=(1.9, 1.0, 1.2), at=(0, -2.85, 6.0), role="cream", chamfer=0.4)
    m.box("Head__nose", size=(0.55, 0.3, 0.4), at=(0, -3.4, 6.45), role="pink", chamfer=0.1)
    m.box("Head__mouth", size=(0.55, 0.2, 0.15), at=(0, -3.37, 5.68), role="dark")
    eyes(m, 1.1, -2.6, 7.05, w=0.75, h=0.95)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.3, 1.1, 1.2), at=(s * 1.55, -2.25, 5.75), role="pale", chamfer=0.5)
        # Toutes petites oreilles rondes sur le haut de la tête
        m.box(f"Ear{side}__main", size=(1.2, 0.6, 1.1), at=(s * 1.65, -0.1, 8.45), role="rust", chamfer=0.42, rot=(0, s * 20, 0))
        m.box(f"Ear{side}__in", size=(0.7, 0.2, 0.65), at=(s * 1.66, -0.42, 8.45), role="pink", chamfer=0.22, rot=(0, s * 20, 0))
        # Pattes avant repliées vers la poitrine, qui tiennent la baie
        m.beam(f"Arm{side}__main", start=(s * 1.4, -1.5, 4.5), end=(s * 0.75, -2.65, 3.9), role="rust", width=0.85, depth=0.85, chamfer=0.25)
        m.box(f"Arm{side}__paw", size=(0.7, 0.7, 0.6), at=(s * 0.65, -2.85, 3.9), role="pale", chamfer=0.2)
        # Cuisses arrière rondes sur les côtés, petits pieds à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.6, 2.6, 2.0), at=(s * 2.45, 0.6, 1.2), role="rust", chamfer=0.7)
        m.box(f"LegB{side}__foot", size=(1.3, 2.0, 0.5), at=(s * 1.95, -1.4, 0.25), role="pale", chamfer=0.2)
    # La baie, tenue par la patte gauche (elle bouge avec elle) : ronde, rouge, une feuille dessus
    m.box("ArmL__berry", size=(1.2, 1.1, 1.2), at=(0, -3.25, 4.2), role="berry", chamfer=0.4)
    m.box("ArmL__leaf", size=(0.6, 0.3, 0.35), at=(0.15, -3.25, 4.9), role="leaf", chamfer=0.1, rot=(0, 25, 0))
    # Queue minuscule
    m.box("Tail__stub", size=(0.9, 1.0, 0.8), at=(0, 2.9, 1.15), role="rust", chamfer=0.3)
    return m


def lemming_egg():
    # Œuf du Lemming : bas crème, haut roux, zigzag brun foncé ; deux toutes petites oreilles rondes sur le
    # dessus, plus petites et plus inclinées que celles de la Gerboise
    m = new("LemmingEgg", **LEMMING)
    egg(m, low="cream", high="rust", zigzag="stripe", spot="cream")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.0, 0.45, 0.95), at=(s * 0.75, 0, 8.55), role="rust", chamfer=0.35, rot=(0, s * 32, 0))
        m.box(f"Shell__earIn{side}", size=(0.6, 0.2, 0.55), at=(s * 0.77, -0.25, 8.58), role="pink", chamfer=0.2, rot=(0, s * 32, 0))
    return m


SNOWY_OWL = dict(
    snow=fur("#F4F6FA"), pure=fur("#FFFFFF"), dark=flat("#2F3036"), yellow=flat("#FFC93C"), beak=flat("#3A3A40"),
)


def owl_dashes(m, name, at, normal, rows, role="dark"):
    # Mouchetures en petits chevrons sur une face plate : normal = "x" (flanc, aile) ou "y" (dos, poitrail)
    for i, (u, z, w) in enumerate(rows):
        for j, lean in enumerate((25, -25)):
            du = (w / 2 - 0.05) * (1 if j == 0 else -1) / 2
            if normal == "x":
                m.box(f"{name}{i}{j}", size=(0.14, w / 2, 0.16), at=(at, u + du, z), role=role, rot=(lean, 0, 0))
            else:
                m.box(f"{name}{i}{j}", size=(w / 2, 0.14, 0.16), at=(u + du, at, z), role=role, rot=(0, -lean, 0))


def snowy_owl():
    # Harfang des neiges (Épique) : chouette ronde et dodue, debout, toute blanche, mouchetée de petits chevrons
    # noirs sur le dos, les ailes et un peu sur le poitrail. Grosse tête ronde posée sur le corps (pas de cou),
    # visage plat très blanc, deux grands yeux jaunes à pupille noire cerclés de noir, petit bec noir à moitié
    # caché dans les plumes, pattes emplumées à griffes noires. Sans lettre ni accessoire, pour ne rappeler
    # aucun hibou célèbre
    m = new("SnowyOwl", **SNOWY_OWL)
    # Corps en œuf, ventre bombé
    m.box("Body__main", size=(5.0, 4.6, 5.6), at=(0, 0.2, 3.5), role="snow", chamfer=1.8)
    m.box("Body__chest", size=(3.0, 0.5, 3.2), at=(0, -1.85, 3.5), role="pure", chamfer=0.9)
    owl_dashes(m, "Body__dotChest", -2.17, "y", ((-0.7, 4.4, 0.8), (0.7, 4.4, 0.8), (0, 3.6, 0.8), (-0.7, 2.8, 0.7), (0.7, 2.8, 0.7)))
    owl_dashes(m, "Body__dotBack", 2.52, "y", ((-1.0, 5.0, 0.9), (1.0, 5.0, 0.9), (0, 4.2, 0.9), (-1.0, 3.4, 0.9), (1.0, 3.4, 0.9), (0, 2.6, 0.9)))
    # Tête : grosse, ronde, enfoncée dans le corps ; visage plat plus blanc
    m.box("Head__main", size=(4.8, 4.2, 3.9), at=(0, -0.2, 7.6), role="snow", chamfer=1.4)
    m.box("Head__face", size=(3.8, 0.4, 2.9), at=(0, -2.25, 7.5), role="pure", chamfer=0.8)
    for i, (x, y) in enumerate(((-0.9, 0.2), (0.9, 0.2), (0, 1.0), (-0.7, -0.8), (0.7, -0.8))):
        m.box(f"Head__dot{i}", size=(0.4, 0.4, 0.12), at=(x, y, 9.52), role="dark", rot=(0, 0, 45))
    # Grands yeux jaunes cerclés de noir, pupille noire, reflet blanc
    for side, s in (("L", 1), ("R", -1)):
        # Yeux ronds (octogones tournés vers l'avant), pour ne pas faire des lunettes carrées
        face = dict(sides=8, turn=22.5, rot=(90, 0, 0))
        m.prism(f"Head__rim{side}", radius=0.78, height=0.2, at=(s * 1.1, -2.48, 7.85), role="dark", **face)
        m.prism(f"Head__eye{side}", radius=0.66, height=0.2, at=(s * 1.1, -2.58, 7.85), role="yellow", **face)
        m.prism(f"Head__pupil{side}", radius=0.32, height=0.15, at=(s * 1.06, -2.7, 7.8), role="ink", **face)
        m.box(f"Head__shine{side}", size=(0.2, 0.1, 0.2), at=(s * 1.06 + 0.14, -2.78, 7.98), role="white")
    # Petit bec noir, pointe vers le bas, à moitié dans les plumes
    m.box("Head__beak", size=(0.6, 0.6, 0.85), at=(0, -2.6, 6.95), role="beak", chamfer=0.12, taper=0.3)
    # Ailes repliées sur les flancs, mouchetées ; queue courte derrière
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Wing{side}__main", size=(1.1, 3.6, 4.2), at=(s * 2.3, 0.5, 3.8), role="snow", chamfer=0.5)
        m.box(f"Wing{side}__tip", size=(0.8, 1.4, 1.4), at=(s * 2.2, 2.0, 1.75), role="snow", chamfer=0.35, rot=(-25, 0, 0))
        owl_dashes(m, f"Wing{side}__dot", s * 2.86, "x", ((-0.6, 4.8, 0.8), (0.8, 4.8, 0.8), (0.1, 3.9, 0.8), (-0.6, 3.0, 0.8), (0.8, 3.0, 0.8), (0.1, 2.1, 0.8)))
        # Pattes emplumées, trois griffes noires devant
        m.box(f"LegB{side}__foot", size=(1.4, 1.7, 1.0), at=(s * 1.0, -1.1, 0.5), role="pure", chamfer=0.4)
        for k, dx in enumerate((-0.4, 0, 0.4)):
            m.box(f"LegB{side}__claw{k}", size=(0.22, 0.45, 0.26), at=(s * 1.0 + dx, -2.05, 0.13), role="dark", chamfer=0.05)
    m.box("Tail__main", size=(2.6, 1.6, 0.6), at=(0, 2.75, 1.4), role="snow", chamfer=0.25, rot=(-30, 0, 0))
    for k, x in enumerate((-0.7, 0, 0.7)):
        m.box(f"Tail__bar{k}", size=(0.45, 0.4, 0.14), at=(x, 3.12, 1.6), role="dark", rot=(-30, 0, 0))
    return m


def snowy_owl_egg():
    # Œuf du Harfang : bas blanc bleuté, haut blanc, zigzag et mouchetures noirs ; deux grands yeux jaunes
    # peints sur le devant, comme si la chouette regardait depuis l'œuf, et deux petites ailes entrouvertes sur les côtés
    m = new("SnowyOwlEgg", **SNOWY_OWL)
    egg(m, low="snow", high="pure", zigzag="dark", spot="dark")
    # Chaque œil, rond, sur une face plate de part et d'autre de l'avant (l'avant pile tombe sur une arête)
    for side, deg in (("L", 292.5), ("R", 247.5)):
        face, z = math.radians(deg), 5.75
        for k, (rad, out, du, dz, role) in enumerate(((0.82, 0.03, 0, 0, "dark"), (0.7, 0.09, 0, 0, "yellow"), (0.34, 0.15, 0, -0.05, "ink"))):
            r = shell_radius(z) * FACE + out
            x, y = math.cos(face) * r - math.sin(face) * du, math.sin(face) * r + math.cos(face) * du
            m.prism(f"Shell__eye{side}{k}", radius=rad, height=0.12, at=(x, y, z + dz), role=role, sides=8, turn=22.5, rot=(90, 0, deg - 270))
        r = shell_radius(z) * FACE + 0.2
        m.box(f"Shell__shine{side}", size=(0.22, 0.1, 0.22), at=(math.cos(face) * r - math.sin(face) * 0.16, math.sin(face) * r + math.cos(face) * 0.16, z + 0.2), role="white", rot=(0, 0, deg - 90))
    for side, s in (("L", 1), ("R", -1)):
        r = shell_radius(4.2)
        m.box(f"Shell__wing{side}", size=(0.6, 2.6, 2.8), at=(s * (r + 0.4), 0.6, 4.3), role="pure", chamfer=0.3, taper=0.55, rot=(-10, s * 28, s * -18))
    return m


PENGUIN = dict(
    black=fur("#23262E"), belly=fur("#F7F8FA"), cream=fur("#FFE9B0"), cheek=fur("#FFB347"), orange=flat("#FF8A1F"),
    ice=flat("#9FD3F5"), iceLight=flat("#CDEBFF"),
)


def penguin():
    # Manchot (Épique) : debout bien droit (et non assis tout rond comme les mascottes connues), dos et tête
    # noirs, grand ventre blanc, une tache orangée de chaque côté du
    # cou, bec orange pointu, petits ailerons noirs le long du corps, pieds orange à plat. Yeux noirs sur un
    # petit rond blanc, pour qu'ils se voient sur la tête noire
    m = new("Penguin", **PENGUIN)
    # Corps en long œuf, ventre blanc, haut de poitrine crème
    m.box("Body__main", size=(4.6, 4.0, 6.2), at=(0, 0.3, 3.6), role="black", chamfer=1.6)
    m.box("Body__belly", size=(3.8, 1.8, 5.6), at=(0, -1.0, 3.55), role="belly", chamfer=0.9)
    m.box("Body__tail", size=(1.6, 1.1, 0.5), at=(0, 2.35, 0.95), role="black", chamfer=0.2, rot=(-25, 0, 0))
    # Tête noire posée sur le corps ; taches orangées sur les côtés du cou
    m.box("Head__main", size=(4.0, 3.6, 3.4), at=(0, -0.1, 8.2), role="black", chamfer=1.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.35, 1.2, 1.1), at=(s * 1.9, -0.1, 7.15), role="cheek", chamfer=0.3, rot=(0, 0, s * -10))
        # Œil : rond blanc, pupille noire, reflet (octogones tournés vers l'avant)
        face = dict(sides=8, turn=22.5, rot=(90, 0, 0))
        m.prism(f"Head__eyeWhite{side}", radius=0.55, height=0.2, at=(s * 0.95, -1.88, 8.55), role="belly", **face)
        m.prism(f"Head__pupil{side}", radius=0.33, height=0.15, at=(s * 0.92, -1.98, 8.5), role="ink", **face)
        m.box(f"Head__shine{side}", size=(0.2, 0.1, 0.2), at=(s * 0.92 + 0.12, -2.05, 8.7), role="white")
        # Ailerons noirs le long du corps, un peu écartés en bas
        m.box(f"Wing{side}__main", size=(0.6, 1.8, 4.0), at=(s * 2.38, 0.3, 4.4), role="black", chamfer=0.28, rot=(0, s * -12, 0))
        # Pieds orange à plat, trois doigts
        m.box(f"LegB{side}__foot", size=(1.4, 1.9, 0.5), at=(s * 0.9, -1.1, 0.25), role="orange", chamfer=0.15)
        for k, dx in enumerate((-0.45, 0, 0.45)):
            m.box(f"LegB{side}__toe{k}", size=(0.34, 0.5, 0.36), at=(s * 0.9 + dx, -2.15, 0.18), role="orange", chamfer=0.08)
    # Bec orange pointu vers l'avant
    m.box("Head__beak", size=(0.9, 1.5, 0.7), at=(0, -2.3, 7.85), role="orange", chamfer=0.12, axis="y", taper=0.35)
    return m


def penguin_egg():
    # Œuf du Manchot : bas blanc, haut noir, zigzag orange, petites taches blanches ; accessoire d'Épique :
    # une couronne de cristaux de glace bleu clair sur le dessus
    m = new("PenguinEgg", **PENGUIN)
    egg(m, low="belly", high="black", zigzag="orange", spot="belly")
    m.box("Shell__crystal", size=(1.05, 1.05, 2.5), at=(0, 0, 8.6), role="iceLight", taper=0.2, rot=(0, 0, 45))
    for k in range(5):
        a = math.radians(k * 72 + 90)
        x, y = math.cos(a) * 0.95, math.sin(a) * 0.95
        tilt = 28
        m.box(f"Shell__crystal{k}", size=(0.75, 0.75, 1.7), at=(x, y, 8.15), role="ice", taper=0.15,
              rot=(-math.sin(a) * tilt, math.cos(a) * tilt, k * 72))
    return m


SEAL_PUP = dict(
    fluff=fur("#F7F8FC"), soft=fur("#FFFFFF"), grey=fur("#D6DCE6"), nose=flat("#26262C"), whisker=flat("#B9C0CC"),
    ice=fur("#9FD3F5"), iceLight=fur("#CDEBFF"), iceDark=flat("#6FB4E6"),
)


def seal_pup():
    # Bébé phoque (Légendaire) : boule de duvet blanc couchée sur le ventre, tête relevée, très grands yeux noirs
    # brillants (deux reflets), petite truffe noire, museau rond à points de moustaches, quelques moustaches
    # grises, petites nageoires avant posées au sol et deux nageoires arrière en éventail
    m = new("SealPup", **SEAL_PUP)
    # Corps allongé posé au sol, arrière qui s'affine
    m.box("Body__main", size=(4.6, 6.0, 3.6), at=(0, 0.8, 1.8), role="fluff", chamfer=1.5)
    m.box("Body__rear", size=(3.4, 3.0, 2.6), at=(0, 3.6, 1.3), role="fluff", chamfer=1.1)
    # Tête relevée, ronde
    m.box("Head__main", size=(4.2, 3.6, 3.6), at=(0, -2.1, 4), role="fluff", chamfer=1.4)
    m.box("Head__muzzle", size=(2.2, 1.0, 1.3), at=(0, -4.1, 3.3), role="soft", chamfer=0.45)
    m.box("Head__nose", size=(0.75, 0.3, 0.45), at=(0, -4.65, 3.75), role="nose", chamfer=0.12)
    m.box("Head__mouth", size=(0.5, 0.15, 0.12), at=(0, -4.62, 2.9), role="nose")
    face = dict(sides=8, turn=22.5, rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Très grands yeux noirs brillants, deux reflets
        m.prism(f"Head__eye{side}", radius=0.72, height=0.2, at=(s * 1.05, -3.92, 4.5), role="ink", **face)
        m.box(f"Head__shine{side}", size=(0.3, 0.1, 0.3), at=(s * 1.05 + 0.22, -4.05, 4.75), role="white")
        m.box(f"Head__shineB{side}", size=(0.14, 0.1, 0.14), at=(s * 1.05 - 0.25, -4.05, 4.25), role="white")
        # Points de moustaches et moustaches
        for k, (dx, dz) in enumerate(((0.45, 0.25), (0.75, 0.0), (0.45, -0.25))):
            m.box(f"Head__dot{side}{k}", size=(0.14, 0.1, 0.14), at=(s * dx, -4.62, 3.3 + dz), role="whisker")
        for k, (dz, lean) in enumerate(((0.15, 10), (-0.15, -10))):
            m.box(f"Head__whisker{side}{k}", size=(1.1, 0.08, 0.08), at=(s * 1.4, -4.45, 3.3 + dz), role="whisker", rot=(0, s * lean, s * 18))
        # Petites nageoires avant posées au sol, un peu écartées
        m.box(f"LegF{side}__flipper", size=(1.0, 1.9, 0.5), at=(s * 2.45, -1.3, 0.35), role="fluff", chamfer=0.22, rot=(0, 0, s * -25))
        m.box(f"LegF{side}__tip", size=(0.8, 0.5, 0.4), at=(s * 2.85, -2.15, 0.3), role="grey", chamfer=0.15, rot=(0, 0, s * -25))
        # Nageoires arrière en éventail
        m.box(f"Tail__flipper{side}", size=(1.4, 1.8, 0.45), at=(s * 0.75, 5.05, 0.55), role="fluff", chamfer=0.2, rot=(0, 0, s * 22))
        m.box(f"Tail__tip{side}", size=(1.2, 0.4, 0.4), at=(s * 1.05, 5.85, 0.55), role="grey", chamfer=0.12, rot=(0, 0, s * 22))
    return m


def seal_pup_egg():
    # Œuf du Bébé phoque : bas gris clair, haut blanc, zigzag bleu glacé, petites taches grises ; accessoire
    # d'Épique : il est posé sur un petit bloc de banquise, avec un flocon de neige sur le dessus
    m = new("SealPupEgg", **SEAL_PUP)
    egg(m, low="grey", high="soft", zigzag="iceDark", spot="grey")
    # Banquise sous l'œuf (l'œuf s'y enfonce un peu)
    m.box("Shell__floe", size=(6.8, 6.2, 1.0), at=(0, 0, -0.35), role="ice", chamfer=0.35, rot=(0, 0, 12))
    m.box("Shell__floeTop", size=(6.0, 5.4, 0.3), at=(0, 0, 0.2), role="iceLight", chamfer=0.12, rot=(0, 0, 12))
    # Flocon debout sur le dessus, tourné vers l'avant
    for k, a in enumerate((0, 60, 120)):
        m.box(f"Shell__flake{k}", size=(0.28, 0.28, 2.0), at=(0, 0, 9.1), role="soft", rot=(0, a, 0))
        for e in (1, -1):
            r = math.radians(a)
            x, z = math.sin(r) * 0.75 * e, 9.1 + math.cos(r) * 0.75 * e
            m.box(f"Shell__flakeTip{k}{e}", size=(0.22, 0.22, 0.6), at=(x, 0, z), role="iceDark", rot=(0, a + 45, 0))
    return m


REINDEER = dict(
    brown=fur("#8A5434"), cream=fur("#F3E4C9"), dark=fur("#4E3021"), nose=flat("#3B2B26"), hoof=flat("#7CC4EE"),
    glow=flat("#7FD8FF"), tip=flat("#E6FBFF"),
)


def antler(m, name, s, role, scale=1.0, at=(0, 0, 0), w=0.42, tips=None):
    # Un bois : une perche qui monte en s'écartant, des andouillers vers l'avant, l'extérieur et l'arrière,
    # une fourche en haut ; `tips` (nom de pièce) ajoute un cristal brillant au bout de chaque pointe
    ox, oy, oz = at
    def p(x, y, z):
        return (ox + s * x * scale, oy + y * scale, oz + z * scale)
    m.beam(f"{name}a", start=p(0, 0, 0), end=p(1.1, 0.4, 1.9), role=role, width=w, depth=w)
    m.beam(f"{name}b", start=p(1.0, 0.36, 1.75), end=p(1.55, -0.1, 3.7), role=role, width=w * 0.9, depth=w * 0.9)
    for k, (a0, a1, f) in enumerate((
        ((0.25, 0.05, 0.45), (0.15, -1.3, 1.0), 0.8),
        ((1.05, 0.38, 1.8), (2.1, 0.9, 2.8), 0.8),
        ((1.25, 0.25, 2.6), (1.0, -1.0, 3.4), 0.75),
        ((1.5, -0.05, 3.55), (2.25, -0.4, 4.45), 0.7),
        ((1.5, -0.05, 3.55), (1.2, 0.5, 4.6), 0.65),
        ((1.35, 0.15, 3.0), (2.25, 0.2, 3.3), 0.6),
    )):
        m.beam(f"{name}t{k}", start=p(*a0), end=p(*a1), role=role, width=w * f, depth=w * f)
        if tips:
            # Cristal pointu au bout, dans le prolongement de la pointe
            d = (Vector(p(*a1)) - Vector(p(*a0))).normalized()
            e = Vector(p(*a1))
            m.beam(f"{tips}{k}", start=tuple(e - d * 0.2 * scale), end=tuple(e + d * 0.75 * scale), role="tip", width=w * f * 1.5, depth=w * f * 1.5, taper=0.15)


def snowflake(m, name, at, size, role):
    # Flocon plat sur un flanc (plan Y-Z) : trois barres croisées et des petites branches
    x, y, z = at
    for k, a in enumerate((0, 60, 120)):
        m.box(f"{name}bar{k}", size=(0.14, 0.2 * size, size), at=at, role=role, rot=(a, 0, 0))
        for e in (1, -1):
            r = math.radians(a)
            cy, cz = y - math.sin(r) * size * 0.3 * e, z + math.cos(r) * size * 0.3 * e
            m.box(f"{name}tick{k}{e}", size=(0.14, 0.14 * size, 0.38 * size), at=(x, cy, cz), role=role, rot=(a + 50, 0, 0))
            m.box(f"{name}tock{k}{e}", size=(0.14, 0.14 * size, 0.38 * size), at=(x, cy, cz), role=role, rot=(a - 50, 0, 0))


def reindeer():
    # Renne (Légendaire) : grand et fier, sur quatre longues pattes fines. Pelage brun chaud, front plus foncé,
    # crinière crème en mèches sur le poitrail, museau et chaussettes crème, sabots de glace, truffe sombre
    # (jamais rouge). Élément fantastique : de grands bois en cristal de glace qui brillent (Neon,
    # HeadGlowA), un cristal plus clair au bout de chaque pointe (HeadGlowB), et des flocons de givre
    # lumineux sur les flancs (BodyGlowA)
    m = new("Reindeer", **REINDEER)
    m.box("Body__main", size=(4.6, 9.0, 4.2), at=(0, 0.6, 9.0), role="brown", chamfer=1.1)
    m.box("Body__belly", size=(2.6, 6.6, 0.6), at=(0, 0.6, 7.1), role="cream", chamfer=0.25)
    m.box("Body__ruff", size=(3.4, 2.2, 3.4), at=(0, -3.4, 9.2), role="cream", chamfer=0.9)
    # Crinière : des mèches crème qui pendent sur le poitrail
    for k, (x, y, z, h, tilt, roll) in enumerate((
        (0, -4.15, 8.2, 1.7, -10, 0), (0.75, -4.05, 8.35, 1.5, -8, 10), (-0.75, -4.05, 8.35, 1.5, -8, -10),
        (1.4, -3.75, 8.55, 1.3, -6, 18), (-1.4, -3.75, 8.55, 1.3, -6, -18),
    )):
        m.box(f"Body__mane{k}", size=(1.3, 1.0, h), at=(x, y, z), role="cream", chamfer=0.3, taper=0.45, rot=(180 + tilt, 0, roll))
    for side, s in (("L", 1), ("R", -1)):
        snowflake(m, f"BodyGlowA__flake{side}", (s * 2.33, 1.9, 9.2), 1.7, "glow")
        snowflake(m, f"BodyGlowA__flakeS{side}", (s * 2.33, -0.6, 8.5), 0.9, "glow")
    # Cou qui monte vers l'avant, crinière crème dessous
    m.beam("Head__neck", start=(0, -3.0, 10.4), end=(0, -4.9, 13.9), role="brown", width=2.2, depth=2.2, taper=0.85)
    m.box("Head__ruff", size=(1.9, 1.4, 2.4), at=(0, -4.6, 11.6), role="cream", chamfer=0.6, rot=(-28, 0, 0))
    m.box("Head__mane", size=(1.5, 1.1, 1.6), at=(0, -5.05, 10.9), role="cream", chamfer=0.3, taper=0.3, rot=(160, 0, 0))
    # Tête, front plus foncé, museau crème, truffe sombre
    m.box("Head__main", size=(3.0, 3.6, 3.0), at=(0, -5.6, 14.8), role="brown", chamfer=0.85)
    m.box("Head__brow", size=(1.6, 0.4, 1.3), at=(0, -7.32, 15.75), role="dark", chamfer=0.3)
    m.box("Head__muzzle", size=(2.4, 2.2, 2.0), at=(0, -7.8, 14.15), role="cream", chamfer=0.6)
    m.box("Head__nose", size=(1.1, 0.4, 0.7), at=(0, -8.95, 14.6), role="nose", chamfer=0.15)
    m.box("Head__mouth", size=(0.9, 0.15, 0.12), at=(0, -8.92, 13.55), role="nose")
    eyes(m, 0.95, -7.4, 15.4, w=0.85, h=1.0)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ear{side}", size=(1.2, 0.45, 0.65), at=(s * 1.8, -5.0, 15.8), role="brown", chamfer=0.15, rot=(0, -s * 25, 0))
        m.box(f"Head__earIn{side}", size=(0.75, 0.12, 0.35), at=(s * 1.85, -5.25, 15.8), role="cream", rot=(0, -s * 25, 0))
        # Bois de glace lumineux, cristaux clairs au bout
        antler(m, f"HeadGlowA__antler{side}", s, "glow", at=(s * 0.8, -5.0, 16.0), tips=f"HeadGlowB__tip{side}")
        # Longues pattes : cuisse, jambe fine, chaussette crème, sabot de glace
        for leg, y in (("F", -2.6), ("B", 3.6)):
            m.box(f"Leg{leg}{side}__thigh", size=(1.5, 1.9, 2.8), at=(s * 1.6, y, 7.7), role="brown", chamfer=0.45)
            m.box(f"Leg{leg}{side}__shin", size=(0.95, 0.95, 6.2), at=(s * 1.6, y, 3.5), role="brown", chamfer=0.2)
            m.box(f"Leg{leg}{side}__sock", size=(1.15, 1.15, 1.1), at=(s * 1.6, y, 1.25), role="cream", chamfer=0.25)
            m.box(f"Leg{leg}{side}__hoof", size=(1.3, 1.5, 0.75), at=(s * 1.6, y - 0.1, 0.375), role="hoof", chamfer=0.15)
    # Queue blanche relevée, en mèches
    m.box("Tail__tuft", size=(1.2, 0.9, 1.5), at=(0, 5.25, 10.1), role="cream", chamfer=0.35, rot=(25, 0, 0))
    m.box("Tail__tip", size=(0.8, 0.7, 0.9), at=(0, 5.75, 10.85), role="cream", chamfer=0.25, rot=(40, 0, 0))
    return m


def reindeer_egg():
    # Œuf du Renne : bas crème, haut brun, zigzag brun foncé, taches crème ; accessoire de Légendaire : deux
    # petits bois de glace qui sortent du haut de l'œuf
    m = new("ReindeerEgg", **REINDEER)
    egg(m, low="cream", high="brown", zigzag="dark", spot="cream")
    for side, s in (("L", 1), ("R", -1)):
        antler(m, f"Shell__antler{side}", s, "glow", scale=0.78, at=(s * 0.45, 0, 7.5), w=0.5, tips=f"Shell__tip{side}")
    return m


POLAR_BEAR = dict(
    snow=fur("#F4F2EC"), cream=fur("#E6DDC8"), pad=flat("#33343C"), nose=flat("#26272E"), gum=flat("#5A1E2A"),
    fang=flat("#FFFFFF"), glow=flat("#3FB6F2"), spike=flat("#DDF8FF"), ice=fur("#CDEBFA"), print=flat("#4FB3E8"),
)


def ice_spike(m, name, at, w, h, rot):
    # Cristal pointu (carré tourné de 45°, qui s'affine vers le bout)
    m.box(name, size=(w, w, h), at=at, role="spike", taper=0.18, rot=rot)


def polar_bear():
    # Ours polaire (Mythique) : énorme et menaçant, corps massif, grosse bosse d'épaules, tête basse sous
    # la bosse, gueule ouverte qui gronde (crocs blancs), sourcils froncés, pattes épaisses à larges griffes.
    # Élément fantastique : une armure de cristal de glace lumineuse (Neon), deux tons : plaques bleues
    # (…GlowA : casque et sourcils, épaulières, cuissardes, gantelets) et pointes de cristal claires
    # (…GlowB : cornes, crête du dos, pointes des épaulières et des gantelets, griffes)
    m = new("PolarBear", **POLAR_BEAR)
    m.box("Body__main", size=(7.0, 10.5, 6.2), at=(0, 0.8, 7.0), role="snow", chamfer=2.2)
    m.box("Body__hump", size=(6.4, 5.0, 3.2), at=(0, -1.8, 9.6), role="snow", chamfer=1.5)
    m.box("Body__rump", size=(6.6, 4.4, 5.6), at=(0, 4.3, 7.2), role="snow", chamfer=2.0)
    for side, s in (("L", 1), ("R", -1)):
        # Épaulières : deux plaques en étages, trois pointes dessus
        m.box(f"BodyGlowA__pauldron{side}", size=(0.75, 4.2, 3.2), at=(s * 3.55, -1.8, 8.9), role="glow", chamfer=0.25, rot=(0, s * -32, 0))
        m.box(f"BodyGlowA__pauldronB{side}", size=(0.65, 3.6, 2.2), at=(s * 3.85, -1.8, 7.35), role="glow", chamfer=0.2, rot=(0, s * -16, 0))
        for k, y in enumerate((-3.1, -1.8, -0.5)):
            ice_spike(m, f"BodyGlowB__pauldronSpike{side}{k}", (s * 3.35, y, 10.55), 0.85, 2.3 if k == 1 else 1.8, (0, s * 38, 45))
        # Cuissardes sur les hanches
        m.box(f"BodyGlowA__haunch{side}", size=(0.65, 3.6, 2.6), at=(s * 3.35, 4.3, 8.5), role="glow", chamfer=0.22, rot=(0, s * -22, 0))
        ice_spike(m, f"BodyGlowB__haunchSpike{side}", (s * 3.45, 4.3, 9.9), 0.7, 1.6, (0, s * 40, 45))
    # Crête de grands cristaux le long du dos
    for k, (y, z, w, h) in enumerate(((-2.8, 11.5, 1.4, 3.0), (-0.8, 11.3, 1.7, 3.4), (1.5, 10.5, 1.4, 2.8), (3.7, 10.3, 1.1, 2.2))):
        ice_spike(m, f"BodyGlowB__crest{k}", (0, y, z), w, h, (-12, 0, 45))
    # Cou court et épais, tête basse et large sous la bosse
    m.box("Head__neck", size=(5.0, 3.6, 4.4), at=(0, -4.8, 7.6), role="snow", chamfer=1.7)
    m.box("Head__main", size=(4.8, 4.2, 4.0), at=(0, -7.2, 7.4), role="snow", chamfer=1.5)
    # Gueule ouverte qui gronde : museau, gencives sombres, crocs, mâchoire du bas
    m.box("Head__muzzle", size=(3.0, 2.5, 2.0), at=(0, -9.9, 7.0), role="cream", chamfer=0.8)
    m.box("Head__nose", size=(1.15, 0.45, 0.7), at=(0, -11.2, 7.55), role="nose", chamfer=0.2)
    m.box("Head__gum", size=(2.4, 1.8, 0.8), at=(0, -10.0, 5.85), role="gum", chamfer=0.2)
    m.box("Head__jaw", size=(2.6, 2.3, 0.85), at=(0, -9.8, 5.15), role="cream", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__fangUp{side}", size=(0.34, 0.34, 0.75), at=(s * 0.72, -10.95, 5.95), role="fang", taper=0.25, rot=(180, 0, 0))
        m.box(f"Head__fangLow{side}", size=(0.3, 0.3, 0.55), at=(s * 0.42, -10.85, 5.75), role="fang", taper=0.25)
    face = dict(sides=8, turn=22.5, rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Petits yeux ronds sous des sourcils de glace froncés (plus bas vers le milieu)
        m.prism(f"Head__eye{side}", radius=0.42, height=0.3, at=(s * 1.15, -9.32, 8.2), role="ink", **face)
        m.box(f"Head__shine{side}", size=(0.22, 0.1, 0.22), at=(s * 1.15 - 0.14, -9.5, 8.32), role="white")
        m.box(f"HeadGlowA__brow{side}", size=(1.8, 0.55, 0.55), at=(s * 1.1, -9.38, 8.85), role="glow", chamfer=0.12, rot=(0, -s * 24, 0))
        m.box(f"Head__ear{side}", size=(1.3, 0.8, 1.2), at=(s * 2.15, -6.3, 9.2), role="snow", chamfer=0.45)
        m.box(f"Head__earIn{side}", size=(0.7, 0.15, 0.65), at=(s * 2.15, -6.72, 9.2), role="cream", chamfer=0.15)
        # Cornes de glace en arrière, de chaque côté du casque
        m.beam(f"HeadGlowB__horn{side}", start=(s * 1.4, -7.0, 9.3), end=(s * 2.5, -4.9, 11.3), role="spike", width=0.75, depth=0.75, taper=0.15)
    # Casque de cristal sur le dessus de la tête, une pointe au milieu
    m.box("HeadGlowA__helm", size=(3.6, 3.4, 0.55), at=(0, -7.3, 9.45), role="glow", chamfer=0.22)
    ice_spike(m, "HeadGlowB__helmSpike", (0, -7.9, 10.1), 0.8, 1.5, (-25, 0, 45))
    # Pattes épaisses, larges pattes, grandes griffes de glace ; gantelets de glace devant
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -2.4), ("B", 4.2)):
            m.box(f"Leg{leg}{side}__upper", size=(2.8, 3.0, 4.6), at=(s * 2.5, y, 5.0), role="snow", chamfer=1.2)
            m.box(f"Leg{leg}{side}__lower", size=(2.5, 2.7, 3.4), at=(s * 2.5, y, 2.0), role="snow", chamfer=0.95)
            m.box(f"Leg{leg}{side}__paw", size=(2.8, 3.4, 1.1), at=(s * 2.5, y - 0.4, 0.55), role="snow", chamfer=0.5)
            for k, dx in enumerate((-0.85, 0, 0.85)):
                m.box(f"Leg{leg}{side}GlowB__claw{k}", size=(0.44, 0.95, 0.5), at=(s * 2.5 + dx, y - 2.45, 0.35), role="spike", taper=0.3, axis="y", chamfer=0.08)
            if leg == "F":
                m.box(f"LegF{side}GlowA__gauntlet", size=(2.7, 0.5, 2.6), at=(s * 2.5, y - 1.33, 2.4), role="glow", chamfer=0.2)
                m.box(f"LegF{side}GlowA__gauntletSide", size=(0.5, 2.5, 2.6), at=(s * 3.73, y, 2.4), role="glow", chamfer=0.2)
                ice_spike(m, f"LegF{side}GlowB__gauntletSpike", (s * 3.95, y, 3.1), 0.6, 1.4, (0, s * 62, 45))
    m.box("Tail__stub", size=(1.5, 1.2, 1.3), at=(0, 6.7, 7.9), role="snow", chamfer=0.55)
    return m


def polar_bear_egg():
    # Œuf de l'Ours polaire : bas bleu glace, haut blanc, zigzag bleu, petites taches crème ; accessoire de
    # Légendaire : une grande empreinte de patte bleu glacé sur le devant et deux petites oreilles rondes
    m = new("PolarBearEgg", **POLAR_BEAR)
    egg(m, low="ice", high="snow", zigzag="print", spot=None)
    # Empreinte sur le devant (le coin avant de la coquille, face à -Y), un peu enfoncée
    def front(x, z, w, h):
        r = shell_radius(z) * 0.985
        return (x, -r, z)
    m.box("Shell__printPad", size=(1.75, 0.5, 1.35), at=front(0, 4.4, 1.75, 1.35), role="print", chamfer=0.4)
    for k, (x, z) in enumerate(((-0.95, 5.45), (-0.35, 5.95), (0.35, 5.95), (0.95, 5.45))):
        m.box(f"Shell__printToe{k}", size=(0.55, 0.5, 0.65), at=front(x, z, 0.55, 0.65), role="print", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Shell__ear{side}", size=(1.05, 0.55, 1.0), at=(s * 0.8, 0, 8.45), role="snow", chamfer=0.38, rot=(0, s * 30, 0))
        m.box(f"Shell__earIn{side}", size=(0.6, 0.2, 0.55), at=(s * 0.82, -0.28, 8.48), role="cream", chamfer=0.18, rot=(0, s * 30, 0))
    return m


FROST_MAMMOTH = dict(
    night=fur("#2C3870"), dark=fur("#1E2650"), light=fur("#46569A"), foot=flat("#161A2E"), auroraG=flat("#4DFFB0"),
    auroraV=flat("#B46BFF"), crystal=flat("#C8F4FF"), ice=flat("#8FD8FF"), nail=flat("#D9E4F0"),
)


def strand(m, name, at, w, h, role, tip=None, tip_role=None, down=True, rot=(0, 0, 0)):
    # Mèche de fourrure qui s'affine (vers le bas si `down`), un bout lumineux d'aurore au bout
    x, y, z = at
    rx, ry, rz = rot
    m.box(name, size=(w, w * 1.1, h), at=at, role=role, chamfer=min(0.3, w * 0.25), taper=0.45, rot=((180 if down else 0) + rx, ry, rz))
    if tip:
        tz = z - h / 2 + 0.55 if down else z + h / 2 - 0.55
        m.box(tip, size=(w * 0.62, w * 0.68, 1.4), at=(x, y, tz), role=tip_role, chamfer=0.12, taper=0.6, rot=(180 if down else 0, 0, 0))


def frost_mammoth():
    # Mammouth de givre (Mythique) : colosse à la fourrure bleu nuit, épaisse et en mèches, grosse bosse
    # d'épaules, dos qui descend vers la croupe, petites oreilles, longue trompe. Élément fantastique : le
    # bout des mèches brille comme une aurore boréale, vert (BodyGlowA) et violet (BodyGlowB) ; des
    # défenses géantes en cristal de glace (HeadGlowA), une couronne de cristaux sur le front (HeadGlowB),
    # du givre aux pattes (Leg…GlowA) et le bout de la queue lumineux (TailGlowA)
    m = new("FrostMammoth", **FROST_MAMMOTH)
    m.box("Body__main", size=(8.0, 12.0, 7.6), at=(0, 1.0, 11.0), role="night", chamfer=2.6)
    m.box("Body__hump", size=(7.0, 5.2, 3.8), at=(0, -2.4, 15.1), role="night", chamfer=1.8)
    m.box("Body__rump", size=(7.4, 4.4, 6.6), at=(0, 5.4, 10.8), role="night", chamfer=2.3)
    # Jupe de mèches le long des flancs, bouts d'aurore vert et violet en alternance
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-4.2, -2.3, -0.4, 1.5, 3.4, 5.3)):
            role = "dark" if k % 2 else "night"
            glow = ("BodyGlowA", "auroraG") if (k + (side == "R")) % 2 == 0 else ("BodyGlowB", "auroraV")
            strand(m, f"Body__skirt{side}{k}", (s * 3.75, y, 7.3), 1.6, 3.4, role, tip=f"{glow[0]}__skirtTip{side}{k}", tip_role=glow[1], rot=(0, s * -8, 0))
    # Reflets d'aurore dans la fourrure : un rideau d'aurore sur chaque flanc, des bandes verticales dont le
    # haut ondule, vert en haut (BodyGlowA) et violet en bas (BodyGlowB)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, top) in enumerate(((-3.2, 13.0), (-2.2, 13.7), (-1.2, 13.2), (-0.2, 12.4), (0.8, 12.9), (1.8, 13.5), (2.8, 12.8), (3.8, 12.1))):
            x = s * 4.03
            m.box(f"BodyGlowA__curtain{side}{k}", size=(0.22, 0.5, 1.6), at=(x, y, top - 0.8), role="auroraG")
            m.box(f"BodyGlowB__curtain{side}{k}", size=(0.22, 0.5, 1.2), at=(x, y, top - 2.2), role="auroraV")
    # Crête de grandes mèches dressées sur la bosse et le dos, couchées vers l'arrière, bouts d'aurore ; deux
    # rangées plus petites sur les côtés de la bosse
    for k, (y, z, h) in enumerate(((-3.7, 17.2, 3.6), (-2.2, 17.3, 4.2), (-0.5, 16.4, 3.8), (1.4, 15.0, 3.4), (3.3, 14.8, 3.0), (5.2, 14.6, 2.5))):
        glow = ("BodyGlowA", "auroraG") if k % 2 == 0 else ("BodyGlowB", "auroraV")
        strand(m, f"Body__tuft{k}", (0, y + h * 0.2, z + h * 0.42 - 0.4), 2.1, h, "dark", tip=f"{glow[0]}__tuftTip{k}", tip_role=glow[1], down=False, rot=(-28, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-3.2, 2.8), (-1.4, 3.0))):
            glow = ("BodyGlowB", "auroraV") if k == 0 else ("BodyGlowA", "auroraG")
            strand(m, f"Body__sideTuft{side}{k}", (s * 2.3, y + h * 0.15, 16.4 + h * 0.4 - 0.4), 1.7, h, "night", tip=f"{glow[0]}__sideTip{side}{k}",
                   tip_role=glow[1], down=False, rot=(-22, s * 22, 0))
    # Grande crinière qui pend du poitrail devant les pattes avant, bouts d'aurore
    for k, (x, h) in enumerate(((-2.1, 3.0), (-0.7, 3.8), (0.7, 3.8), (2.1, 3.0))):
        glow = ("BodyGlowA", "auroraG") if k in (1, 2) else ("BodyGlowB", "auroraV")
        strand(m, f"Body__mane{k}", (x, -5.25, 10.4 - h / 2 + 1.0), 1.5, h, "dark" if k in (1, 2) else "night",
               tip=f"{glow[0]}__maneTip{k}", tip_role=glow[1], rot=(-8, x * -3, 0))
    # Tête haute avec dôme, petites oreilles, yeux ronds
    m.box("Head__main", size=(5.6, 4.8, 5.6), at=(0, -6.2, 15.2), role="night", chamfer=2.0)
    m.box("Head__dome", size=(4.6, 3.6, 2.4), at=(0, -5.9, 18.3), role="night", chamfer=1.1)
    m.box("Head__beard", size=(4.4, 2.0, 2.6), at=(0, -7.2, 12.6), role="dark", chamfer=0.8, taper=0.6, rot=(180, 0, 0))
    # Mèche plus claire qui retombe sur le front, entre les yeux, sous la couronne
    m.box("Head__bang", size=(1.8, 0.7, 2.2), at=(0, -9.15, 16.7), role="dark", chamfer=0.25, taper=0.5, rot=(180, 0, 0))
    face = dict(sides=8, turn=22.5, rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__eye{side}", radius=0.5, height=0.3, at=(s * 1.85, -8.62, 16.1), role="ink", **face)
        m.box(f"Head__shine{side}", size=(0.26, 0.1, 0.26), at=(s * 1.85 - 0.17, -8.8, 16.3), role="white")
        m.box(f"Head__ear{side}", size=(0.6, 1.8, 2.0), at=(s * 2.95, -5.2, 15.8), role="dark", chamfer=0.25, rot=(0, s * 10, 0))
        strand(m, f"Head__cheek{side}", (s * 2.75, -6.6, 12.9), 1.3, 2.4, "dark", rot=(0, s * -10, 0))
        m.box(f"Head__socket{side}", size=(1.6, 1.6, 1.6), at=(s * 1.6, -8.3, 13.2), role="dark", chamfer=0.5)
        # Défenses géantes en cristal de glace : vers le bas et l'avant, puis remontent vers l'intérieur
        pts = [(s * 1.6, -8.4, 13.0), (s * 2.3, -11.0, 10.3), (s * 2.45, -13.2, 10.4), (s * 1.95, -14.7, 12.2), (s * 1.2, -15.1, 14.1)]
        for k in range(4):
            w = (1.15, 1.0, 0.82, 0.62)[k]
            m.beam(f"HeadGlowA__tusk{side}{k}", start=pts[k], end=pts[k + 1], role="crystal", width=w, depth=w, taper=0.85 if k < 3 else 0.3)
        # Anneaux de givre autour des défenses, aux coudes
        for k, w in ((1, 1.25), (2, 1.05)):
            (ax, ay, az), (bx, by, bz) = pts[k - 1], pts[k + 1]
            d = math.sqrt((bx - ax) ** 2 + (by - ay) ** 2 + (bz - az) ** 2)
            ux, uy, uz = (bx - ax) / d * 0.22, (by - ay) / d * 0.22, (bz - az) / d * 0.22
            px, py, pz = pts[k]
            m.beam(f"HeadGlowB__ring{side}{k}", start=(px - ux, py - uy, pz - uz), end=(px + ux, py + uy, pz + uz), role="ice", width=w, depth=w)
    # Couronne de cristaux sur le dôme
    for k, (x, h) in enumerate(((-1.7, 1.4), (-0.85, 2.0), (0, 2.6), (0.85, 2.0), (1.7, 1.4))):
        m.box(f"HeadGlowB__crown{k}", size=(0.75, 0.75, h), at=(x, -6.6, 19.3 + h / 2 - 0.3), role="ice", taper=0.18, rot=(-10, x * 10, 45))
    # Longue trompe qui descend et s'enroule un peu au bout
    for k, (a, b, w) in enumerate((((0, -8.3, 14.4), (0, -9.4, 11.0), 2.5), ((0, -9.4, 11.2), (0, -9.8, 8.0), 2.0),
                                   ((0, -9.8, 8.2), (0, -10.2, 5.6), 1.6), ((0, -10.2, 5.8), (0, -11.2, 5.0), 1.3))):
        m.beam(f"Trunk__seg{k}", start=a, end=b, role="light" if k == 3 else "night", width=w, depth=w)
    # Plis plus clairs sur la trompe
    for k, (y, z, w) in enumerate(((-9.1, 11.6, 2.62), (-9.5, 9.6, 2.16), (-9.85, 7.4, 1.76))):
        m.box(f"Trunk__fold{k}", size=(w, w, 0.32), at=(0, y, z), role="light", chamfer=0.12)
    # Pattes en colonnes, mèches sur le haut, pieds sombres, givre aux chevilles
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -3.0), ("B", 4.6)):
            m.box(f"Leg{leg}{side}__upper", size=(2.9, 3.1, 5.2), at=(s * 2.6, y, 8.0), role="night", chamfer=1.1)
            m.box(f"Leg{leg}{side}__lower", size=(2.7, 2.9, 4.8), at=(s * 2.6, y, 3.6), role="night", chamfer=0.9)
            m.box(f"Leg{leg}{side}__foot", size=(3.1, 3.3, 1.2), at=(s * 2.6, y - 0.1, 0.6), role="foot", chamfer=0.45)
            strand(m, f"Leg{leg}{side}__fur", (s * 3.75, y, 7.2), 1.2, 2.6, "dark", rot=(0, s * -6, 0))
            strand(m, f"Leg{leg}{side}__furF", (s * 2.6, y - 1.85, 7.0), 1.3, 2.4, "dark", rot=(8, 0, 0))
            # Trois ongles clairs sur le devant du pied
            for k, dx in enumerate((-0.9, 0, 0.9)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.75, 0.4, 0.6), at=(s * 2.6 + dx, y - 1.85, 0.5), role="nail", chamfer=0.12)
            for k, (dx, dy) in enumerate(((1, 1), (-1, 1), (1, -1), (-1, -1))):
                m.box(f"Leg{leg}{side}GlowA__frost{k}", size=(0.5, 0.5, 1.1), at=(s * 2.6 + dx * 1.3, y + dy * 1.4, 1.65), role="ice",
                      taper=0.2, rot=(-dy * 22, dx * 22, 45))
    # Queue fine, touffe sombre, bout d'aurore
    m.beam("Tail__stem", start=(0, 7.4, 12.8), end=(0, 8.4, 10.2), role="night", width=0.8, depth=0.8)
    m.box("Tail__tuft", size=(1.3, 1.3, 1.6), at=(0, 8.5, 9.6), role="dark", chamfer=0.3)
    m.box("TailGlowA__tip", size=(0.7, 0.7, 0.8), at=(0, 8.55, 8.65), role="auroraG", chamfer=0.15)
    return m


def frost_mammoth_egg():
    # Œuf du Mammouth de givre : bas bleu nuit, haut plus clair, zigzag violet, taches vertes ; accessoire de
    # Mythique : deux petites défenses de cristal qui sortent de l'avant et remontent, et une bande d'aurore ondulée
    # vert et violet autour du haut
    m = new("FrostMammothEgg", **FROST_MAMMOTH)
    egg(m, low="night", high="light", zigzag="auroraV", spot=None)
    for i in range(8):
        t0, t1 = math.radians(i * 45 - 22.5), math.radians(i * 45 + 22.5)
        za, zb = (6.0, 6.55) if i % 2 == 0 else (6.55, 6.0)
        ra, rb = shell_radius(za), shell_radius(zb)
        m.beam(f"Shell__aurora{i}", start=(math.cos(t0) * ra, math.sin(t0) * ra, za), end=(math.cos(t1) * rb, math.sin(t1) * rb, zb),
               role="auroraG" if i % 2 == 0 else "auroraV", width=0.45, depth=0.45)
    for side, s in (("L", 1), ("R", -1)):
        pts = [(s * 1.0, -2.6, 3.0), (s * 1.4, -3.4, 2.6), (s * 1.75, -3.8, 3.4), (s * 1.65, -3.6, 4.45)]
        for k in range(3):
            w = (0.62, 0.52, 0.4)[k]
            m.beam(f"Shell__tusk{side}{k}", start=pts[k], end=pts[k + 1], role="crystal", width=w, depth=w, taper=0.85 if k < 2 else 0.3)
    return m


FROST_DRAGON = dict(
    ice=fur("#9AD9F7"), deep=fur("#3E78C9"), belly=fur("#EEF9FF"), mouth=flat("#2A3F78"), fang=flat("#FFFFFF"),
    crystal=flat("#2EF0D2"), pale=flat("#C9FFF6"), nostril=flat("#24386E"),
)


def membrane(m, name, s, pivot, a, b, role, thick=0.28):
    # Pan d'aile entre l'épaule (pivot) et deux bouts de doigts a et b : un triangle approché par une boîte
    # fine posée dans le plan de l'aile (x presque constant), du pivot vers le milieu de a et b
    (px, py, pz), (ax, ay, az), (bx, by, bz) = pivot, a, b
    mx, my, mz = (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
    length = math.hypot(my - py, mz - pz)
    width = math.hypot(by - ay, bz - az) * 1.35
    angle = math.degrees(math.atan2(mz - pz, my - py))
    cx, cy, cz = (px + mx) / 2, (py + my) / 2, (pz + mz) / 2
    m.box(name, size=(thick, length, width), at=(cx, cy, cz), role=role, taper=0.15, axis="y", rot=(angle, 0, s * 8))


# Agrandissement des ailes du Dragon de givre (demande du 14 déc.), en x, y, z depuis l'épaule : surtout vers le haut,
# peu vers l'arrière, pour que le Dragon tienne dans la longueur des portes et de l'enclos
WING = (1.3, 1.1, 1.45)


def ice_star(m, name, at, size, role, barb_name, barb_role, turn=30):
    # Flocon de cristal hérissé (bout de la queue) : six branches pointues dans le plan Y-Z, chacune avec deux
    # piquants, et deux branches courtes vers les côtés pour qu'il pique sous tous les angles. `turn` : angle de la
    # première branche (degrés, de +Y vers +Z)
    x, y, z = at
    m.box(f"{name}core", size=(size * 0.32, size * 0.32, size * 0.32), at=at, role=role, rot=(45, 0, 45))
    for k in range(6):
        t = math.radians(k * 60 + turn)
        dy, dz = math.cos(t), math.sin(t)
        m.beam(f"{name}arm{k}", start=at, end=(x, y + dy * size, z + dz * size), role=role, width=size * 0.2, depth=size * 0.2, taper=0.1)
        for e in (1, -1):
            # Piquant à mi-branche, en V vers l'extérieur
            by, bz = y + dy * size * 0.55, z + dz * size * 0.55
            u = t + e * math.radians(50)
            m.beam(f"{barb_name}{k}{e}", start=(x, by, bz), end=(x, by + math.cos(u) * size * 0.32, bz + math.sin(u) * size * 0.32), role=barb_role,
                   width=size * 0.11, depth=size * 0.11, taper=0.1)
    for e in (1, -1):
        m.beam(f"{name}side{e}", start=at, end=(x + e * size * 0.55, y, z), role=role, width=size * 0.18, depth=size * 0.18, taper=0.1)


def frost_dragon():
    # Dragon de givre (Exotique) : gros dragon adulte et massif, sur quatre pattes épaisses. Large poitrail en
    # plaques blanches, épaules musclées, cou épais levé, tête plus petite que le corps, longue gueule aux crocs,
    # regard dur sous des sourcils foncés. Écailles bleu glace, dos foncé. Élément fantastique : de grandes ailes de
    # cristal turquoise repliées sur le dos (WingL/WingR, membranes …GlowA), une crête de cristaux de la nuque au
    # bout de la queue (…GlowA), de grandes cornes, des griffes et des nageoires de cristal pâle (…GlowB) ; la
    # longue queue lourde finit en flocon de cristal hérissé de pointes (TailGlowA/B). Mâchoire (Jaw) qui s'ouvre
    # pour souffler des flocons
    m = new("FrostDragon", **FROST_DRAGON)
    # Corps en tonneau, poitrail haut et bombé, épaules musclées ; selle foncée sur le dos
    m.box("Body__main", size=(9.6, 14.0, 8.4), at=(0, 1.5, 9.6), role="ice", chamfer=3.0)
    m.box("Body__chest", size=(9.0, 6.4, 8.8), at=(0, -4.6, 11.2), role="ice", chamfer=2.8)
    m.box("Body__saddle", size=(6.4, 12.4, 1.0), at=(0, 1.4, 13.85), role="deep", chamfer=0.45)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__shoulder{side}", size=(2.4, 5.2, 5.8), at=(s * 4.4, -3.6, 11.6), role="ice", chamfer=1.1)
        # Écailles foncées en losanges sur les flancs
        for k, (y, z) in enumerate(((-0.4, 10.6), (2.0, 10.6), (0.8, 8.8), (3.2, 8.8))):
            m.box(f"Body__scale{side}{k}", size=(0.3, 1.2, 1.2), at=(s * 4.86, y, z), role="deep", rot=(45, 0, 0))
    for k, (z, w) in enumerate(((14.4, 3.6), (12.9, 4.8), (11.4, 5.4), (9.9, 5.2), (8.4, 4.4))):
        m.box(f"Body__plate{k}", size=(w, 0.7, 1.25), at=(0, -7.95, z), role="belly", chamfer=0.35)
    m.box("Body__under", size=(5.8, 9.0, 0.5), at=(0, 1.6, 5.45), role="belly", chamfer=0.2)
    # Cou épais levé vers l'avant, plaques blanches dessous
    m.box("Body__neck", size=(5.8, 5.4, 6.6), at=(0, -8.0, 15.6), role="ice", chamfer=2.2, rot=(-32, 0, 0))
    m.box("Body__neckPlate", size=(3.4, 0.6, 3.6), at=(0, -10.3, 15.0), role="belly", chamfer=0.3, rot=(-32, 0, 0))
    # Crête de grands cristaux turquoise de la nuque à la croupe
    for k, (y, z, w, h) in enumerate(((-8.6, 19.0, 1.2, 2.4), (-5.6, 15.6, 1.5, 3.0), (-2.6, 14.9, 1.8, 3.8), (0.6, 14.8, 1.9, 4.0), (3.8, 14.6, 1.7, 3.6), (6.8, 13.8, 1.4, 3.0))):
        m.box(f"BodyGlowA__ridge{k}", size=(w, w, h), at=(0, y, z), role="crystal", taper=0.12, rot=(-22, 0, 45))
    # Tête allongée d'adulte, plus petite que le corps ; museau long, gueule aux crocs, mâchoire claire (Jaw)
    m.box("Head__main", size=(6.4, 7.0, 5.4), at=(0, -11.8, 19.4), role="ice", chamfer=2.0)
    m.box("Head__face", size=(5.0, 0.9, 2.4), at=(0, -15.0, 20.5), role="ice", chamfer=0.6)
    m.box("Head__snout", size=(4.6, 4.6, 3.2), at=(0, -16.9, 18.3), role="ice", chamfer=1.1)
    m.box("Head__snoutTop", size=(3.0, 3.6, 0.8), at=(0, -16.6, 20.0), role="deep", chamfer=0.3)
    m.box("Head__mouth", size=(4.0, 4.2, 0.6), at=(0, -16.6, 16.55), role="mouth", chamfer=0.2)
    m.box("Jaw__main", size=(4.2, 4.8, 1.4), at=(0, -16.2, 15.8), role="ice", chamfer=0.5)
    m.box("Jaw__under", size=(2.8, 3.6, 0.4), at=(0, -15.8, 15.05), role="belly", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        # Crocs : deux longs en haut devant, une rangée plus petite, deux qui remontent de la mâchoire
        m.box(f"Head__fang{side}", size=(0.55, 0.55, 1.3), at=(s * 1.5, -18.6, 16.4), role="fang", taper=0.15, rot=(180, 0, 0))
        m.box(f"Head__fangB{side}", size=(0.4, 0.4, 0.75), at=(s * 1.85, -17.2, 16.3), role="fang", taper=0.2, rot=(180, 0, 0))
        m.box(f"Jaw__fang{side}", size=(0.45, 0.45, 0.9), at=(s * 1.0, -18.2, 16.75), role="fang", taper=0.2)
        m.box(f"Head__nostril{side}", size=(0.6, 0.3, 0.45), at=(s * 1.0, -19.25, 19.0), role="nostril", chamfer=0.12)
        # Petits yeux durs sous des sourcils foncés qui descendent vers le milieu
        m.box(f"Head__eye{side}", size=(1.1, 0.4, 0.95), at=(s * 1.55, -15.5, 20.6), role="ink", chamfer=0.12)
        m.box(f"Head__shine{side}", size=(0.4, 0.2, 0.32), at=(s * 1.55 - 0.25, -15.7, 20.85), role="white")
        m.box(f"Head__brow{side}", size=(2.2, 0.9, 0.7), at=(s * 1.6, -15.25, 21.5), role="deep", chamfer=0.2, rot=(0, -s * 18, 0))
        # Grandes cornes de cristal pâle couchées vers l'arrière, et une paire plus petite dessous
        m.beam(f"HeadGlowB__horn{side}", start=(s * 2.0, -11.2, 21.6), end=(s * 3.6, -5.2, 25.0), role="pale", width=1.5, depth=1.5, taper=0.12)
        m.beam(f"HeadGlowB__hornLow{side}", start=(s * 3.0, -10.0, 19.4), end=(s * 5.2, -6.2, 20.4), role="pale", width=1.0, depth=1.0, taper=0.12)
        # Nageoire de cristal turquoise de chaque côté de la mâchoire
        m.box(f"HeadGlowA__fin{side}", size=(0.4, 3.2, 2.0), at=(s * 3.2, -12.6, 17.6), role="crystal", taper=0.25, axis="y", rot=(-10, 0, s * -18))
    # Grandes ailes repliées sur le dos : bras foncé dressé, doigts qui retombent vers l'arrière, membrane de cristal
    for side, s in (("L", 1), ("R", -1)):
        # Points dessinés pour une aile de base, agrandis de WING depuis l'épaule (elles restent sous les cornes)
        shoulder = (s * 4.3, -3.2, 13.8)

        def grow(p):
            return tuple(c0 + (c - c0) * k for c, c0, k in zip(p, shoulder, WING))

        elbow = grow((s * 5.0, 1.2, 20.6))
        tips = [grow(t) for t in ((s * 5.4, 4.6, 13.6), (s * 5.4, 8.6, 14.4), (s * 5.0, 11.6, 17.0))]
        m.beam(f"Wing{side}__arm", start=shoulder, end=elbow, role="deep", width=1.7, depth=1.7)
        ex, ey, ez = elbow
        m.box(f"Wing{side}GlowB__thumb", size=(1.0, 1.0, 2.1), at=(ex, ey + 0.05, ez + 1.05), role="pale", taper=0.15, rot=(-25, 0, 45))
        for k, t in enumerate(tips):
            m.beam(f"Wing{side}__finger{k}", start=elbow, end=t, role="deep", width=0.7, depth=0.7)
        pivot = (ex + s * 0.1, ey, ez)
        edge = [grow((s * 5.1, -0.4, 14.4)), *tips]
        for k in range(len(edge) - 1):
            (ax, ay, az), (bx, by, bz) = edge[k], edge[k + 1]
            mid = ((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2)
            membrane(m, f"Wing{side}GlowA__web{k}a", s, pivot, edge[k], mid, "crystal", 0.34)
            membrane(m, f"Wing{side}GlowA__web{k}b", s, pivot, mid, edge[k + 1], "crystal", 0.34)
    # Pattes épaisses, grosses griffes de cristal ; cuisses massives à l'arrière
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -4.4), ("B", 5.6)):
            if leg == "B":
                m.box(f"Leg{leg}{side}__thigh", size=(3.6, 6.2, 6.6), at=(s * 4.5, y, 8.6), role="ice", chamfer=2.2)
            m.box(f"Leg{leg}{side}__upper", size=(3.6, 3.8, 6.2), at=(s * 4.2, y, 5.6), role="ice", chamfer=1.4)
            m.box(f"Leg{leg}{side}__foot", size=(4.0, 4.8, 3.0), at=(s * 4.2, y - 0.6, 1.5), role="ice", chamfer=1.0)
            m.box(f"Leg{leg}{side}__toes", size=(3.6, 1.2, 1.4), at=(s * 4.2, y - 3.2, 0.7), role="deep", chamfer=0.4)
            for k, dx in enumerate((-1.25, 0, 1.25)):
                m.beam(f"Leg{leg}{side}GlowB__claw{k}", start=(s * 4.2 + dx, y - 3.6, 1.1), end=(s * 4.2 + dx * 1.1, y - 5.1, 0.12), role="pale",
                       width=0.75, depth=0.75, taper=0.12)
    # Longue queue lourde dressée derrière les ailes (le Dragon tient ainsi dans la longueur des portes et de l'enclos),
    # crête de cristaux sur sa face avant, flocon de cristal hérissé levé au bout comme une masse
    pts = [(0, 7.6, 10.6), (0, 10.2, 12.9), (0, 11.2, 16.1), (0, 11.0, 19.3), (0, 10.0, 21.9)]
    widths = (5.0, 3.8, 2.9, 2.2)
    for k in range(4):
        m.beam(f"Tail__seg{k}", start=pts[k], end=pts[k + 1], role="ice", width=widths[k], depth=widths[k], taper=0.86)
    for k in range(4):
        (_, ay, az), (_, by, bz) = pts[k], pts[k + 1]
        dy, dz = by - ay, bz - az
        n = math.hypot(dy, dz)
        dy, dz = dy / n, dz / n
        # Vers l'extérieur du dos (côté de la crête du corps), un peu penché vers le bout de la queue
        ty, tz = -dz + 0.45 * dy, dy + 0.45 * dz
        t = math.hypot(ty, tz)
        ty, tz = ty / t, tz / t
        cy, cz = (ay + by) / 2 - dz * widths[k] * 0.3, (az + bz) / 2 + dy * widths[k] * 0.3
        h = (3.0, 2.6, 2.2, 1.8)[k]
        m.beam(f"TailGlowA__ridge{k}", start=(0, cy, cz), end=(0, cy + ty * h, cz + tz * h), role="crystal", width=h * 0.45, depth=h * 0.45, taper=0.1)
    # Le flocon prolonge la queue : une de ses branches part du bout de la queue
    (_, ay, az), (_, by, bz) = pts[-2], pts[-1]
    n = math.hypot(by - ay, bz - az)
    dy, dz = (by - ay) / n, (bz - az) / n
    star = 3.4
    ice_star(m, "TailGlowA__star", (0, by + dy * star * 0.85, bz + dz * star * 0.85), star, "crystal", "TailGlowB__barb", "pale",
             math.degrees(math.atan2(-dz, -dy)))
    return m


BUILDERS = {
    "Lemming": lemming,
    "LemmingEgg": lemming_egg,
    "SnowyOwl": snowy_owl,
    "SnowyOwlEgg": snowy_owl_egg,
    "Penguin": penguin,
    "PenguinEgg": penguin_egg,
    "SealPup": seal_pup,
    "SealPupEgg": seal_pup_egg,
    "Reindeer": reindeer,
    "ReindeerEgg": reindeer_egg,
    "PolarBear": polar_bear,
    "PolarBearEgg": polar_bear_egg,
    "FrostMammoth": frost_mammoth,
    "FrostMammothEgg": frost_mammoth_egg,
    "FrostDragon": frost_dragon,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "Lemming": {
        "Body": (0, 0.4, 1.2),
        "Head": (0, -0.5, 4.9),
        "EarL": (1.6, -0.1, 8.0),
        "EarR": (-1.6, -0.1, 8.0),
        "ArmL": (1.4, -1.5, 4.5),
        "ArmR": (-1.4, -1.5, 4.5),
        "LegBL": (2.4, 0.6, 1.8),
        "LegBR": (-2.4, 0.6, 1.8),
        "Tail": (0, 2.6, 1.3),
    },
    "SnowyOwl": {
        "Body": (0, 0.2, 1.0),
        "Head": (0, -0.2, 5.9),
        "WingL": (2.3, 0.4, 5.6),
        "WingR": (-2.3, 0.4, 5.6),
        "LegBL": (1.0, -0.9, 1.0),
        "LegBR": (-1.0, -0.9, 1.0),
        "Tail": (0, 2.3, 1.7),
    },
    "Penguin": {
        "Body": (0, 0.3, 0.8),
        "Head": (0, -0.1, 6.6),
        "WingL": (2.3, 0.3, 6.0),
        "WingR": (-2.3, 0.3, 6.0),
        "LegBL": (0.9, -0.6, 0.5),
        "LegBR": (-0.9, -0.6, 0.5),
    },
    "SealPup": {
        "Body": (0, 0.8, 1.2),
        "Head": (0, -1.3, 3.3),
        "LegFL": (2.0, -1.3, 0.8),
        "LegFR": (-2.0, -1.3, 0.8),
        "Tail": (0, 3.7, 1.0),
    },
    "Reindeer": {
        "Body": (0, 0.6, 8.6),
        "Head": (0, -3.2, 10.8),
        "LegFL": (1.6, -2.6, 8.4),
        "LegFR": (-1.6, -2.6, 8.4),
        "LegBL": (1.6, 3.6, 8.4),
        "LegBR": (-1.6, 3.6, 8.4),
        "Tail": (0, 5.0, 10.4),
    },
    "PolarBear": {
        "Body": (0, 4.2, 5.4),
        "Head": (0, -3.8, 7.6),
        "LegFL": (2.5, -2.4, 6.6),
        "LegFR": (-2.5, -2.4, 6.6),
        "LegBL": (2.5, 4.2, 6.6),
        "LegBR": (-2.5, 4.2, 6.6),
        "Tail": (0, 6.4, 7.8),
    },
    "FrostMammoth": {
        "Body": (0, 4.6, 9.6),
        "Head": (0, -4.6, 14.6),
        "Trunk": (0, -8.4, 13.8),
        "LegFL": (2.6, -3.0, 10.2),
        "LegFR": (-2.6, -3.0, 10.2),
        "LegBL": (2.6, 4.6, 10.2),
        "LegBR": (-2.6, 4.6, 10.2),
        "Tail": (0, 7.4, 12.8),
    },
    "FrostDragon": {
        "Body": (0, 5.6, 9.0),
        "Head": (0, -6.4, 14.4),
        "Jaw": (0, -13.8, 16.4),
        "WingL": (4.3, -3.2, 13.8),
        "WingR": (-4.3, -3.2, 13.8),
        "LegFL": (4.2, -4.4, 8.6),
        "LegFR": (-4.2, -4.4, 8.6),
        "LegBL": (4.5, 5.6, 11.0),
        "LegBR": (-4.5, 5.6, 11.0),
        "Tail": (0, 7.6, 10.6),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Lemming": {"EarL": "Head", "EarR": "Head"},
    "PolarBear": {"LegFL": "Body", "LegFR": "Body"},
    "FrostMammoth": {"Trunk": "Head", "LegFL": "Body", "LegFR": "Body"},
    "FrostDragon": {"Jaw": "Head", "LegFL": "Body", "LegFR": "Body"},
}
