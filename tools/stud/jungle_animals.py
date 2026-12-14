import math
# Animaux de la Jungle et leurs œufs (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son
# en-tête pour le lancer (remplacer meadow_animals.py par jungle_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

DART_FROG = dict(
    blue=fur("#2E8BFF"), deep=fur("#1E5FD0"), belly=fur("#9CCBFF"), dot=flat("#1B1A24"), pad=fur("#7FD0FF"),
    leaf=fur("#3FBF5A"),
)


def dart_frog():
    # Grenouille dard (Peu commun) : bleu vif couvert de pois noirs. Silhouette à l'opposé de la Grenouille
    # de la Prairie (tête énorme, large et plate, yeux en bosses sur le dessus, posée bas) : petite et fine,
    # dos en pente qui monte vers l'avant, petite tête plate, gros yeux noirs bombés aux coins avant de la
    # tête, longues pattes avant tendues, doigts à pelotes rondes
    m = new("DartFrog", **DART_FROG)
    # Corps : un coin incliné, bas à l'arrière, haut à l'avant ; ventre bleu clair sous la poitrine
    back, front = (3.2, 1.6), (-0.6, 4.6)
    m.box("Body__belly", size=(2.4, 0.4, 1.8), at=(0, -1.85, 3.5), role="belly", chamfer=0.2)
    # Pois : sur le dos (tournés comme la pente) et sur les flancs
    dy, dz = front[0] - back[0], front[1] - back[1]
    n = math.hypot(dy, dz)
    up = (dz / n, -dy / n)
    slope = math.degrees(math.atan2(dz, -dy))
    mid = ((back[0] + front[0]) / 2, (back[1] + front[1]) / 2)
    m.box("Body__main", size=(4.2, n + 1.2, 3.6), at=(0, *mid), role="blue", chamfer=1.1, rot=(-slope, 0, 0))
    for i, (x, t, w) in enumerate([(0.6, 0.25, 0.9), (-0.7, 0.5, 0.8), (0.4, 0.78, 0.6)]):
        y, z = back[0] + dy * t + up[0] * 1.72, back[1] + dz * t + up[1] * 1.72
        m.box(f"Body__dotBack{i}", size=(w, w, 0.3), at=(x, y, z), role="dot", chamfer=0.1, rot=(-slope, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        for i, (t, h, w) in enumerate([(0.3, 0.3, 0.8), (0.65, -0.5, 0.7)]):
            y, z = back[0] + dy * t, back[1] + dz * t + h
            m.box(f"Body__dotSide{i}{side}", size=(0.25, w, w), at=(s * 2.08, y, z), role="dot", chamfer=0.1)
    # Tête : petite et plate, posée en avant du dos ; bouche en trait ; yeux noirs bombés aux coins avant
    m.box("Head__main", size=(3.8, 3.2, 2.4), at=(0, -1.4, 5.6), role="blue", chamfer=0.8)
    m.box("Head__mouth", size=(2.4, 0.25, 0.25), at=(0, -3.02, 5.0), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.25, 0.2, 0.25), at=(s * 0.45, -3.02, 5.85), role="dot")
        m.box(f"Head__eye{side}", size=(1.4, 1.6, 1.6), at=(s * 2.0, -1.9, 5.95), role="ink", chamfer=0.45)
        m.box(f"Head__shine{side}", size=(0.45, 0.2, 0.45), at=(s * 2.25, -2.72, 6.35), role="white", chamfer=0.05)
    for i, (x, y, w) in enumerate([(0.0, -1.1, 0.8), (0.7, -1.9, 0.5), (-0.75, -0.7, 0.5)]):
        m.box(f"Head__dot{i}", size=(w, w, 0.25), at=(x, y, 6.8), role="dot", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes avant : longues, fines et tendues sous la poitrine, trois pelotes rondes bleu clair
        m.beam(f"LegF{side}__arm", start=(s * 1.3, -1.2, 4.0), end=(s * 1.5, -1.7, 0.3), role="deep", width=0.75, depth=0.75)
        m.box(f"LegF{side}__hand", size=(1.2, 1.0, 0.35), at=(s * 1.5, -1.9, 0.175), role="deep", chamfer=0.08)
        for i, dx in enumerate((-0.45, 0.0, 0.45)):
            m.box(f"LegF{side}__pad{i}", size=(0.45, 0.45, 0.4), at=(s * 1.5 + dx, -2.55, 0.2), role="pad", chamfer=0.13)
        # Pattes arrière : cuisse repliée le long des hanches, long pied fin vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.0, 3.0, 2.0), at=(s * 2.3, 2.4, 1.38), role="blue", chamfer=0.35)
        m.box(f"LegB{side}__dot", size=(0.25, 0.8, 0.8), at=(s * 2.82, 2.6, 1.5), role="dot", chamfer=0.08)
        m.box(f"LegB{side}__foot", size=(1.1, 2.8, 0.4), at=(s * 2.5, 0.8, 0.2), role="deep", chamfer=0.1)
        for i, dx in enumerate((-0.4, 0.0, 0.4)):
            m.box(f"LegB{side}__pad{i}", size=(0.45, 0.45, 0.4), at=(s * 2.5 + dx, -0.75, 0.2), role="pad", chamfer=0.13)
    return m


def dart_frog_egg():
    # Œuf de la Grenouille dard : bleu, couvert de pois noirs, zigzag bleu clair, une feuille de la jungle
    # posée sur le dessus
    m = new("DartFrogEgg", **DART_FROG)
    egg(m, low="deep", high="blue", zigzag="belly", spot="dot")
    m.box("Shell__leaf", size=(1.6, 0.9, 0.3), at=(0.3, 0, 8.15), role="leaf", chamfer=0.12, rot=(0, 0, 30))
    m.box("Shell__stem", size=(0.25, 0.25, 0.6), at=(-0.35, -0.35, 8.2), role="leaf")
    return m


TOUCAN = dict(
    plume=fur("#2B2933"), wing=fur("#3B3847"), bib=fur("#FFF1C2"), bill=flat("#FF8A1E"), ridge=flat("#FFD23F"),
    bill_low=flat("#F06A14"), tip=flat("#1B1A24"), ring=flat("#3FA8FF"), red=fur("#E8343A"), leg=fur("#5B7CC8"),
)


def toucan():
    # Toucan (Rare) : bec orange géant, aussi long que le corps, arête jaune et bout noir. Corps noir
    # dressé, plastron crème, peau bleue autour des yeux, dessous de queue rouge, pattes bleu-gris à quatre
    # doigts (deux devant, deux derrière). Bec orange naturel, sans rayures arc-en-ciel ni corps bleu : rien
    # d'une mascotte de céréales (doc 03 §4 bis)
    m = new("Toucan", **TOUCAN)
    # Corps : dressé, un peu penché vers l'avant, plastron crème sur la poitrine jusque sous le bec
    m.box("Body__main", size=(4.6, 4.4, 5.8), at=(0, 0.6, 5.2), role="plume", chamfer=1.3)
    m.box("Body__bib", size=(3.4, 0.8, 3.4), at=(0, -1.6, 6.5), role="bib", chamfer=0.5)
    m.box("Body__under", size=(2.4, 1.4, 0.9), at=(0, 1.9, 2.45), role="red", chamfer=0.3)
    # Tête : grosse et ronde ; yeux devant, au-dessus du bec, chacun dans une tache de peau bleue
    m.box("Head__main", size=(4.6, 4.4, 4.2), at=(0, -0.5, 10.2), role="plume", chamfer=1.0)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ring{side}", size=(1.4, 0.3, 1.6), at=(s * 1.45, -2.62, 10.75), role="ring", chamfer=0.4)
    eyes(m, 1.45, -2.7, 10.8, w=1.0, h=1.25)
    # Bec : énorme, aussi long que le corps, plus haut que large ; il s'affine et se courbe vers le bas en
    # trois morceaux, le dernier noir et pointu ; mandibule plus foncée dessous
    m.beam("Head__bill", start=(0, -2.6, 9.3), end=(0, -5.3, 9.0), role="bill", width=2.0, depth=2.4, taper=0.85)
    m.beam("Head__billMid", start=(0, -5.2, 9.0), end=(0, -7.2, 8.45), role="bill", width=1.7, depth=2.04, taper=0.72)
    m.beam("Head__tip", start=(0, -7.1, 8.45), end=(0, -8.4, 7.8), role="tip", width=1.22, depth=1.47, taper=0.3)
    m.beam("Head__billLow", start=(0, -2.6, 8.3), end=(0, -6.8, 7.85), role="bill_low", width=1.7, depth=0.6, taper=0.6)
    for side, s in (("L", 1), ("R", -1)):
        # Ailes noires plaquées sur les flancs, pointe vers l'arrière et le bas
        m.box(f"Wing{side}__main", size=(0.8, 4.0, 3.4), at=(s * 2.35, 0.9, 5.7), role="wing", chamfer=0.35, rot=(-18, 0, 0))
        m.box(f"Wing{side}__tip", size=(0.6, 1.8, 1.4), at=(s * 2.25, 2.95, 4.2), role="wing", chamfer=0.25, rot=(-30, 0, 0))
        # Pattes courtes bleu-gris : deux doigts devant, deux derrière
        m.box(f"LegF{side}__shin", size=(0.8, 0.8, 2.2), at=(s * 1.2, 0.4, 1.4), role="leg", chamfer=0.12)
        m.box(f"LegF{side}__foot", size=(1.2, 1.2, 0.5), at=(s * 1.2, 0.3, 0.25), role="leg", chamfer=0.1)
        for i, dx in enumerate((-0.32, 0.32)):
            m.box(f"LegF{side}__toe{i}", size=(0.45, 1.0, 0.4), at=(s * 1.2 + dx, -0.7, 0.2), role="leg", chamfer=0.08)
            m.box(f"LegF{side}__toeB{i}", size=(0.4, 0.8, 0.35), at=(s * 1.2 + dx, 1.25, 0.18), role="leg", chamfer=0.08)
    # Queue : longue, noire, carrée au bout, qui tombe vers l'arrière
    m.beam("Tail__main", start=(0, 2.4, 4.2), end=(0, 5.0, 1.0), role="plume", width=2.2, depth=0.9, taper=0.85)
    return m


def toucan_egg():
    # Œuf du Toucan : bas noir, haut orange, zigzag crème, taches jaunes ; un petit bec orange à bout noir
    # sur le dessus
    m = new("ToucanEgg", **TOUCAN)
    egg(m, low="plume", high="bill", zigzag="bib", spot="ridge")
    m.beam("Shell__bill", start=(0, 0.2, 8.0), end=(0, -1.4, 8.6), role="bill", width=0.9, depth=0.8, taper=0.6)
    m.beam("Shell__tip", start=(0, -1.25, 8.55), end=(0, -1.75, 8.75), role="tip", width=0.5, depth=0.45, taper=0.6)
    return m


SLOTH = dict(
    fur=fur("#B08F6E"), deep=fur("#8A6A4E"), face=fur("#F1E2C6"), mask=flat("#5A4030"), nose=flat("#3A2A20"),
    claw=flat("#EDE3D0"), bark=fur("#7A5232"), leaf=fur("#3FBF5A"), leaf_dark=fur("#2E9A48"),
)
# Branche tenue au-dessus de la tête : le corps tourne autour d'elle (pivot de Body), comme un pendule
SLOTH_BRANCH = (0, -0.2, 13.25)
SLOTH_ELBOW = (3.0, -0.3, 10.2)  # coude gauche ; le droit est en miroir


def sloth():
    # Paresseux (Rare) : accroché à une branche (doc 05 §3), qu'il tient à l'horizontale au-dessus de la tête
    # avec ses deux longs bras ; il s'y suspend dans la base. Corps rond et hirsute, dos plus foncé, visage
    # crème avec les bandes sombres qui partent des yeux, petit sourire, longues griffes crème
    m = new("Sloth", **SLOTH)
    bx, by, bz = SLOTH_BRANCH
    # Corps : rond, ventre clair, mèches plus foncées sur le dos
    m.box("Body__main", size=(5.0, 4.0, 5.2), at=(0, 0.3, 5.4), role="fur", chamfer=1.4)
    m.box("Body__belly", size=(3.0, 0.4, 3.2), at=(0, -1.75, 5.0), role="face", chamfer=0.3)
    m.box("Body__shag", size=(4.0, 0.4, 3.8), at=(0, 2.3, 5.8), role="deep", chamfer=0.3)
    # Tête : ronde, visage crème, bandes sombres autour des yeux qui descendent vers l'extérieur
    m.box("Head__main", size=(4.4, 3.8, 3.6), at=(0, -0.2, 9.6), role="fur", chamfer=1.1)
    m.box("Head__face", size=(3.4, 0.4, 2.6), at=(0, -2.15, 9.5), role="face", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mask{side}", size=(1.6, 0.3, 0.95), at=(s * 1.1, -2.4, 9.8), role="mask", chamfer=0.25, rot=(0, s * 16, 0))
    eyes(m, 0.95, -2.45, 9.95, w=0.65, h=0.75)
    m.box("Head__nose", size=(0.9, 0.4, 0.6), at=(0, -2.45, 9.1), role="nose", chamfer=0.15)
    # Petit sourire : un trait et deux coins relevés
    m.box("Head__mouth", size=(0.9, 0.2, 0.2), at=(0, -2.38, 8.5), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__smile{side}", size=(0.25, 0.2, 0.35), at=(s * 0.5, -2.38, 8.6), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        # Bras levés jusqu'à la branche, en deux pièces : le coude part un peu vers l'extérieur, comme un
        # arc, et peut plier en animation. La main et ses deux longues griffes passent par-dessus la
        # branche et retombent derrière
        hx = s * 2.35
        sh, el = (s * 2.2, -0.1, 7.2), (s * SLOTH_ELBOW[0], SLOTH_ELBOW[1], SLOTH_ELBOW[2])
        m.beam(f"Arm{side}__upper", start=sh, end=el, role="deep", width=1.15, depth=1.15, taper=0.92)
        m.box(f"Arm{side}__elbow", size=(1.3, 1.3, 1.3), at=el, role="deep", chamfer=0.45)
        m.beam(f"Forearm{side}__arm", start=el, end=(hx, by, bz - 0.7), role="deep", width=1.05, depth=1.05, taper=0.9)
        m.box(f"Forearm{side}__hand", size=(1.2, 1.1, 0.8), at=(hx, by, bz - 0.55), role="deep", chamfer=0.25)
        for i, dx in enumerate((-0.3, 0.3)):
            m.box(f"Forearm{side}__claw{i}", size=(0.3, 1.3, 0.3), at=(hx + dx, by + 0.1, bz + 0.55), role="claw", chamfer=0.06)
            m.box(f"Forearm{side}__hook{i}", size=(0.3, 0.4, 0.6), at=(hx + dx, by + 0.38, bz + 0.3), role="claw", chamfer=0.06)
        # Jambes courtes, pieds à deux griffes
        m.box(f"LegF{side}__thigh", size=(1.4, 1.6, 2.6), at=(s * 1.5, 0.1, 1.9), role="deep", chamfer=0.4)
        m.box(f"LegF{side}__foot", size=(1.4, 1.8, 0.6), at=(s * 1.5, -0.3, 0.3), role="deep", chamfer=0.15)
        for i, dx in enumerate((-0.35, 0.35)):
            m.box(f"LegF{side}__claw{i}", size=(0.3, 0.9, 0.3), at=(s * 1.5 + dx, -1.5, 0.15), role="claw", chamfer=0.06)
    # Branche : bout de bois brun, une brindille, des touffes de feuilles aux deux bouts
    m.beam("Branch__wood", start=(bx - 5.0, by, bz - 0.05), end=(bx + 5.0, by, bz + 0.05), role="bark", width=0.9, depth=0.9, taper=0.8)
    m.beam("Branch__twig", start=(3.4, by, bz + 0.3), end=(4.2, by, bz + 1.5), role="bark", width=0.4, depth=0.4, taper=0.7)
    m.box("Branch__leafTwig", size=(1.2, 0.9, 0.35), at=(4.4, by, bz + 1.75), role="leaf", chamfer=0.12, rot=(0, -25, 0))
    for s in (1, -1):
        side = "L" if s > 0 else "R"
        m.box(f"Branch__leafA{side}", size=(1.6, 1.2, 0.4), at=(s * 5.1, by, bz + 0.35), role="leaf", chamfer=0.15, rot=(0, -s * 25, 0))
        m.box(f"Branch__leafB{side}", size=(1.4, 1.0, 0.4), at=(s * 4.6, by - 0.6, bz - 0.4), role="leaf_dark", chamfer=0.15, rot=(20, s * 20, 0))
    return m


def sloth_egg():
    # Œuf du Paresseux : bas brun foncé, haut brun clair, zigzag crème, taches sombres ; une petite branche
    # feuillue posée en travers du dessus
    m = new("SlothEgg", **SLOTH)
    egg(m, low="deep", high="fur", zigzag="face", spot="mask")
    m.beam("Shell__branch", start=(-1.3, 0, 8.2), end=(1.3, 0, 8.45), role="bark", width=0.45, depth=0.45, taper=0.8)
    m.box("Shell__leaf", size=(1.0, 0.7, 0.3), at=(1.45, 0, 8.75), role="leaf", chamfer=0.1, rot=(0, -25, 0))
    return m


MONKEY = dict(
    fur=fur("#9A6238"), deep=fur("#74482A"), face=fur("#F3DDB8"), skin=fur("#E8C29A"), ear=flat("#E9A98F"),
    nose=flat("#4A2E1C"), tail=fur("#74482A", studs=False), banana=fur("#FFD84A"), banana_dark=fur("#F0B83A"), stem=flat("#6B4A2A"),
)
# Spirale de la queue : debout derrière lui, décalée vers sa droite pour qu'on la voie de face
MONKEY_SPIRAL = dict(center=(-3.5, 3.2, 6.0), r0=2.1, r1=0.45, turns=1.45, steps=36)


def chain(m, name, pts, role, w0, w1):
    # Suite de poutres qui s'affinent de w0 à w1, chacune un peu prolongée pour couvrir les joints
    n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        wa, wb = w0 + (w1 - w0) * i / n, w0 + (w1 - w0) * (i + 1) / n
        over = min(0.2 * wa, 0.45 * math.dist(a, b)) / math.dist(a, b)
        start = tuple(x - (y - x) * over for x, y in zip(a, b))
        end = tuple(y + (y - x) * over for x, y in zip(a, b))
        m.beam(f"{name}{i}", start=start, end=end, role=role, width=wa, depth=wa, taper=max(0.3, wb / wa), chamfer=wa * 0.3)


def monkey_tail_points():
    # Départ du bas du dos, vers l'arrière et sa droite, puis une spirale qui s'enroule vers l'intérieur
    cx, cy, cz = MONKEY_SPIRAL["center"]
    r0, r1, turns, steps = MONKEY_SPIRAL["r0"], MONKEY_SPIRAL["r1"], MONKEY_SPIRAL["turns"], MONKEY_SPIRAL["steps"]
    pts = [(-0.3, 1.9, 4.0), (-1.5, 2.8, 3.6)]
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(-90 + 360 * turns * t)
        r = r0 + (r1 - r0) * t
        pts.append((cx - r * math.cos(a), cy, cz + r * math.sin(a)))
    return pts


def monkey():
    # Singe (Épique) : queue en spirale (doc 05 §3), dressée derrière lui. Debout sur ses pattes arrière, une
    # banane dans la main gauche, l'autre bras ballant. Brun chaud, visage crème en cœur avec un museau
    # rond, grandes oreilles rondes sur les côtés, petite houppe sur le crâne. Singe générique de dessin
    # animé, sans gilet, chapeau ni couleurs d'un personnage connu (doc 03 §4 bis)
    m = new("Monkey", **MONKEY)
    # Corps : un peu en poire, ventre crème
    m.box("Body__main", size=(4.2, 3.6, 4.9), at=(0, 0.3, 5.45), role="fur", chamfer=1.2)
    m.box("Body__belly", size=(2.8, 0.4, 3.2), at=(0, -1.55, 5.0), role="face", chamfer=0.4)
    # Tête : ronde ; visage crème en cœur (deux lobes au-dessus des yeux), museau rond en avant
    m.box("Head__main", size=(4.6, 4.0, 4.0), at=(0, -0.2, 9.8), role="fur", chamfer=1.2)
    m.box("Head__face", size=(1.6, 0.4, 1.4), at=(0, -2.25, 9.7), role="face", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__lobe{side}", size=(1.8, 0.4, 1.7), at=(s * 0.9, -2.25, 10.3), role="face", chamfer=0.6)
    eyes(m, 0.9, -2.45, 10.3, w=0.75, h=0.95)
    # Museau rond qui avance bien devant le visage
    m.box("Head__muzzle", size=(2.8, 1.5, 1.7), at=(0, -2.85, 8.8), role="face", chamfer=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.3, 0.2, 0.25), at=(s * 0.32, -3.65, 9.3), role="nose")
        m.box(f"Head__smile{side}", size=(0.25, 0.2, 0.3), at=(s * 0.6, -3.65, 8.55), role="ink")
    m.box("Head__mouth", size=(1.0, 0.2, 0.2), at=(0, -3.65, 8.45), role="ink")
    # Grandes oreilles rondes sur les côtés, intérieur rose ; houppe plus foncée sur le crâne
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ear{side}", size=(0.7, 2.1, 2.1), at=(s * 2.6, 0.0, 9.9), role="fur", chamfer=0.65)
        m.box(f"Head__earIn{side}", size=(0.3, 1.3, 1.3), at=(s * 2.9, -0.1, 9.9), role="ear", chamfer=0.4)
    m.box("Head__tuft", size=(1.4, 1.2, 0.9), at=(0, 0.1, 12.0), role="deep", chamfer=0.35)
    m.box("Head__tuftTip", size=(0.7, 0.7, 0.6), at=(0.2, 0.3, 12.6), role="deep", chamfer=0.2)
    # Bras gauche : coude replié, la main tient une banane debout à côté de la tête
    m.beam("ArmL__upper", start=(2.3, -0.1, 7.0), end=(2.9, -0.7, 5.0), role="fur", width=1.0, depth=1.0, taper=0.95)
    m.box("ArmL__elbow", size=(1.05, 1.05, 1.05), at=(2.9, -0.7, 5.0), role="fur", chamfer=0.35)
    m.beam("ArmL__fore", start=(2.9, -0.7, 5.0), end=(3.1, -2.0, 6.3), role="fur", width=0.95, depth=0.95, taper=0.95)
    m.box("ArmL__hand", size=(1.1, 1.1, 1.1), at=(3.1, -2.25, 6.55), role="skin", chamfer=0.35)
    # Banane jaune, un peu courbée vers la tête ; queue et bout bruns
    m.beam("ArmL__stem", start=(3.1, -2.25, 6.1), end=(3.15, -2.2, 5.45), role="stem", width=0.35, depth=0.35)
    m.beam("ArmL__banana0", start=(3.1, -2.3, 6.1), end=(3.3, -2.45, 7.7), role="banana", width=0.95, depth=0.95, taper=0.95)
    m.beam("ArmL__banana1", start=(3.3, -2.45, 7.55), end=(2.95, -2.75, 9.1), role="banana", width=0.9, depth=0.9, taper=0.7)
    m.beam("ArmL__bananaTip", start=(2.98, -2.72, 8.9), end=(2.75, -2.85, 9.5), role="stem", width=0.42, depth=0.42, taper=0.7)
    m.box("ArmL__bananaSide", size=(0.25, 0.55, 1.3), at=(3.66, -2.45, 7.6), role="banana_dark")
    # Bras droit : ballant le long du corps
    m.beam("ArmR__upper", start=(-2.2, -0.1, 7.0), end=(-2.7, -0.3, 5.0), role="fur", width=1.0, depth=1.0, taper=0.95)
    m.box("ArmR__elbow", size=(1.05, 1.05, 1.05), at=(-2.7, -0.3, 5.0), role="fur", chamfer=0.35)
    m.beam("ArmR__fore", start=(-2.7, -0.3, 5.0), end=(-2.85, -0.7, 3.7), role="fur", width=0.95, depth=0.95, taper=0.95)
    m.box("ArmR__hand", size=(1.1, 1.1, 1.1), at=(-2.85, -0.8, 3.3), role="skin", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        # Jambes pliées, grands pieds clairs
        m.box(f"LegF{side}__thigh", size=(1.6, 2.2, 2.8), at=(s * 1.5, 0.4, 2.1), role="fur", chamfer=0.55)
        m.box(f"LegF{side}__foot", size=(1.5, 2.6, 0.7), at=(s * 1.5, -0.5, 0.35), role="skin", chamfer=0.2)
    # Queue : longue, fine, qui finit en grosse spirale plus foncée
    pts = monkey_tail_points()
    chain(m, "Tail__base", pts[:3], "tail", 0.95, 0.9)
    chain(m, "Tail__curl", pts[2:], "tail", 0.9, 0.5)
    return m


def monkey_egg():
    # Œuf du Singe : bas brun foncé, haut brun, zigzag crème, taches jaunes ; une petite banane posée
    # en travers du dessus
    m = new("MonkeyEgg", **MONKEY)
    egg(m, low="deep", high="fur", zigzag="face", spot="banana")
    m.beam("Shell__banana", start=(-1.2, 0, 8.25), end=(0.6, 0, 8.55), role="banana", width=0.6, depth=0.6, taper=0.9)
    m.beam("Shell__bananaTip", start=(0.55, 0, 8.55), end=(1.3, 0, 8.95), role="banana", width=0.55, depth=0.55, taper=0.6)
    m.beam("Shell__stem", start=(-1.15, 0, 8.25), end=(-1.6, 0, 8.4), role="stem", width=0.3, depth=0.3)
    return m


TAPIR = dict(
    black=fur("#3A3B47"), snow=fur("#F4F1EA"), grey=fur("#5C5C6B"), nose=flat("#4C4A58"), nail=flat("#C9C4CC"),
    leaf=fur("#3FBF5A"), leaf_dark=fur("#2E9A48"), flower=flat("#FF7AB8"), heart=flat("#FFD23F"),
)


def tapir():
    # Tapir (Épique) : trompe courte, dos blanc (doc 05 §3). Corps rond et lourd : tête, épaules, croupe et
    # pattes noires, grande « selle » blanche autour du milieu du corps. Courte trompe qui pend du museau
    # (pièce à part, elle remue en animation), petites oreilles rondes bordées de blanc, gros yeux doux
    # sur une tache grise pour qu'ils se voient sur le noir
    m = new("Tapir", **TAPIR)
    # Corps : un tonneau noir ; la selle blanche l'entoure, un peu plus large, de l'épaule à la croupe
    m.box("Body__main", size=(6.0, 9.0, 5.4), at=(0, 1.2, 6.0), role="black", chamfer=1.7)
    m.box("Body__saddle", size=(6.2, 4.4, 5.6), at=(0, 2.8, 6.0), role="snow", chamfer=1.75)
    # Tête : ronde, museau qui avance ; yeux sur une tache grise ; oreilles rondes au bord blanc
    m.box("Head__main", size=(4.8, 4.8, 4.6), at=(0, -4.9, 7.0), role="black", chamfer=1.2)
    m.box("Head__snout", size=(3.0, 2.0, 2.4), at=(0, -8.1, 5.9), role="black", chamfer=0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__patch{side}", size=(1.3, 0.2, 1.5), at=(s * 1.15, -7.3, 8.15), role="grey", chamfer=0.4)
    eyes(m, 1.15, -7.4, 8.15, w=0.95, h=1.15)
    m.box("Head__mouth", size=(1.6, 0.2, 0.2), at=(0, -9.12, 5.0), role="grey")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ear{side}", size=(1.4, 0.5, 1.6), at=(s * 1.65, -3.5, 9.35), role="black", chamfer=0.6)
        m.box(f"Head__earRim{side}", size=(1.2, 0.55, 0.4), at=(s * 1.65, -3.5, 10.0), role="snow", chamfer=0.18)
    # Trompe : courte, elle prolonge le museau et pend vers l'avant ; bout plus clair aux deux narines
    m.beam("Trunk__main", start=(0, -8.8, 6.4), end=(0, -9.9, 5.2), role="black", width=1.3, depth=1.2, taper=0.8)
    m.box("Trunk__tip", size=(1.1, 0.8, 0.6), at=(0, -10.0, 4.95), role="nose", chamfer=0.22)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Trunk__nostril{side}", size=(0.25, 0.2, 0.22), at=(s * 0.25, -10.42, 4.95), role="ink")
        # Pattes : noires et trapues, trois ongles clairs devant
        for leg, y in (("F", -1.6), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__shin", size=(1.9, 1.9, 3.6), at=(s * 2.0, y, 1.8), role="black", chamfer=0.35)
            for k, dx in enumerate((-0.55, 0, 0.55)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.42, 0.3, 0.5), at=(s * 2.0 + dx, y - 1.03, 0.3), role="nail", chamfer=0.08)
    # Queue : un petit moignon noir
    m.box("Tail__stub", size=(0.8, 0.9, 1.0), at=(0, 5.95, 7.3), role="black", chamfer=0.25)
    return m


def tapir_egg():
    # Œuf du Tapir : bas blanc, haut noir, zigzag gris, taches blanches. Épique : couronne de feuilles de la
    # jungle autour du dessus, avec une fleur rose
    m = new("TapirEgg", **TAPIR)
    egg(m, low="snow", high="black", zigzag="grey", spot="snow")
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        m.box(f"Shell__leaf{i}", size=(1.1, 0.3, 1.5), at=(1.55 * math.cos(a), 1.55 * math.sin(a), 7.35),
              role="leaf" if i % 2 else "leaf_dark", chamfer=0.1, taper=0.45, rot=(0, 0, math.degrees(a) + 90))
    m.box("Shell__flower", size=(1.0, 0.3, 1.0), at=(0.0, -1.78, 7.2), role="flower", chamfer=0.18)
    m.box("Shell__heart", size=(0.45, 0.2, 0.45), at=(0.0, -1.98, 7.2), role="heart", chamfer=0.06)
    return m


PANTHER = dict(
    coat=fur("#2A2D3E"), rosette=fur("#1B1D2A"), muzzle=fur("#3C4058"), nose=flat("#5A5E78"),
    inner=fur("#4A4E66"), glow=flat("#FFD23F"), eye=flat("#FFD23F"),
)


def panther():
    # Panthère noire (Légendaire) : yeux jaunes lumineux (doc 05 §3), en Neon (pièce HeadGlowA) qui reste
    # allumée sous les mutations. À l'affût : épaules hautes, tête basse portée en avant, longue queue en
    # S. Pelage noir bleuté, rosettes à peine plus sombres, museau un peu plus clair. Félin générique, sans
    # collier, tatouage ni marque d'un personnage connu (doc 03 §4 bis)
    m = new("NightPanther", **PANTHER)
    # Corps : long et souple, épaules plus hautes que les hanches ; poitrail un peu plus clair
    m.box("Body__main", size=(4.4, 8.6, 3.8), at=(0, 0.8, 5.0), role="coat", chamfer=1.2)
    m.box("Body__shoulder", size=(4.7, 2.8, 4.4), at=(0, -2.5, 5.4), role="coat", chamfer=1.3)
    m.box("Body__chest", size=(2.8, 0.4, 2.2), at=(0, -3.95, 4.7), role="muzzle", chamfer=0.4)
    # Rosettes à peine visibles, sur le dos et les flancs
    for i, (y, z, w) in enumerate([(-1.0, 6.95, 1.0), (1.4, 6.95, 0.8), (3.6, 6.95, 0.9)]):
        m.box(f"Body__rosTop{i}", size=(w, w, 0.25), at=(0.5 if i % 2 else -0.5, y, z), role="rosette", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        for i, (y, z, w) in enumerate([(-0.4, 5.6, 0.9), (1.9, 5.0, 0.8), (3.9, 5.8, 0.7)]):
            m.box(f"Body__ros{side}{i}", size=(0.25, w, w), at=(s * 2.25, y, z), role="rosette", chamfer=0.1)
    # Tête : basse et en avant ; museau clair, truffe. Yeux de chat sympas : iris jaune lumineux en amande
    # (coin extérieur relevé), grosse pupille ovale (pas une fente, qui fait méchant) et reflet blanc
    m.box("Head__main", size=(5.0, 4.6, 4.2), at=(0, -5.6, 5.9), role="coat", chamfer=1.0)
    m.box("Head__muzzle", size=(2.6, 1.5, 1.6), at=(0, -8.35, 5.15), role="muzzle", chamfer=0.5)
    m.box("Head__nose", size=(1.0, 0.3, 0.55), at=(0, -9.12, 5.65), role="nose", chamfer=0.1)
    m.box("Head__mouth", size=(0.25, 0.2, 0.5), at=(0, -9.12, 4.85), role="rosette")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(1.5, 0.3, 1.05), at=(s * 1.08, -7.95, 6.6), role="glow", chamfer=0.34, rot=(0, -s * 12, 0))
        m.box(f"Head__pupil{side}", size=(0.6, 0.2, 0.86), at=(s * 1.02, -8.15, 6.58), role="ink", chamfer=0.24)
        m.box(f"Head__shine{side}", size=(0.24, 0.2, 0.28), at=(s * 1.02 - 0.13, -8.3, 6.8), role="white", chamfer=0.05)
        # Oreilles courtes et arrondies, intérieur plus clair
        m.prism(f"Head__ear{side}", radius=0.95, height=1.4, at=(s * 1.8, -4.8, 8.15), role="coat", sides=4, turn=45, taper=0.35)
        m.prism(f"Head__earIn{side}", radius=0.5, height=0.9, at=(s * 1.8, -5.4, 8.1), role="inner", sides=4, turn=45, taper=0.3)
        # Pattes avant longues (épaules hautes), pattes arrière pliées ; grosses pattes rondes
        m.box(f"LegF{side}__shin", size=(1.3, 1.3, 4.6), at=(s * 1.7, -2.6, 2.3), role="coat", chamfer=0.3)
        m.box(f"LegF{side}__paw", size=(1.6, 1.9, 0.7), at=(s * 1.7, -2.85, 0.35), role="coat", chamfer=0.25)
        m.box(f"LegB{side}__thigh", size=(1.6, 2.2, 2.6), at=(s * 1.8, 4.0, 4.2), role="coat", chamfer=0.6)
        m.box(f"LegB{side}__shin", size=(1.2, 1.2, 3.2), at=(s * 1.8, 4.4, 1.6), role="coat", chamfer=0.3)
        m.box(f"LegB{side}__paw", size=(1.5, 1.8, 0.7), at=(s * 1.8, 4.1, 0.35), role="coat", chamfer=0.25)
    # Queue : longue, en S, qui descend derrière puis remonte ; bout plus sombre
    pts = [(0, 4.9, 6.1), (0, 6.4, 5.7), (0, 7.8, 4.7), (0, 9.2, 4.5), (0, 10.2, 5.5), (0, 10.6, 6.9)]
    chain(m, "Tail__s", pts[:5], "coat", 0.95, 0.75)
    chain(m, "Tail__tip", pts[4:], "rosette", 0.75, 0.6)
    return m


def panther_egg():
    # Œuf de la Panthère : noir bleuté, zigzag plus clair, rosettes sombres. Épique : deux yeux jaunes qui
    # regardent depuis la coquille et deux oreilles de félin sur le dessus (l'œuf est une seule pièce : les
    # yeux sont jaune vif, pas en Neon)
    m = new("NightPantherEgg", **PANTHER)
    egg(m, low="rosette", high="coat", zigzag="muzzle", spot="rosette")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__eye{side}", size=(0.95, 0.3, 0.66), at=(s * 0.6, -2.05, 6.1), role="eye", chamfer=0.2, rot=(0, -s * 12, 0))
        m.box(f"Shell__pupil{side}", size=(0.38, 0.2, 0.54), at=(s * 0.58, -2.2, 6.08), role="ink", chamfer=0.15)
        m.box(f"Shell__shine{side}", size=(0.15, 0.2, 0.17), at=(s * 0.58 - 0.08, -2.3, 6.2), role="white")
        m.prism(f"Shell__ear{side}", radius=0.75, height=1.3, at=(s * 0.8, 0, 8.25), role="coat", sides=4, turn=45, taper=0.3)
    return m


TIGER = dict(
    orange=fur("#FF8A2A"), stripe=fur("#2B2333"), snow=fur("#FFF6EC"), nose=flat("#FF8FA3"), gold=flat("#FFC21A"),
)


def tiger_tail_points(n=9):
    # Longue queue : part du bas du dos vers l'arrière, descend un peu puis remonte en crosse
    p0, p1, p2 = (0, 6.3, 8.0), (0, 10.6, 5.6), (0, 11.0, 10.6)
    return [tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c for a, b, c in zip(p0, p1, p2)) for t in (i / n for i in range(n + 1))]


def tiger():
    # Tigre (Légendaire) : rayures très marquées (doc 05 §3), noires et bordées d'un liseré doré lumineux
    # (Neon : BodyGlowA sur le corps, HeadGlowA pour la marque du front), qui brille sous les mutations.
    # Debout, fier et massif : corps large, épaules puissantes, grosses pattes. Grosse tête chibi, joues
    # blanches en touffes, longue queue annelée en crosse. Tigre générique : ni gilet, ni sourire de
    # mascotte, ni rien qui rappelle un tigre de dessin animé connu (doc 03 §4 bis)
    m = new("Tiger", **TIGER)
    m.box("Body__main", size=(6.6, 9.6, 5.6), at=(0, 1.8, 6.6), role="orange", chamfer=1.5)
    m.box("Body__shoulder", size=(7.0, 3.0, 5.2), at=(0, -1.3, 6.8), role="orange", chamfer=1.5)
    m.box("Body__belly", size=(4.4, 6.6, 0.3), at=(0, 1.8, 3.77), role="snow", chamfer=0.1)
    # Rayures : une bande noire qui passe sur le dos et s'arrondit en pointe sur les flancs, et derrière
    # elle une bande dorée un peu plus large qui dépasse devant et derrière (le liseré)
    for i, (y, w) in enumerate(((-1.6, 7.0), (0.6, 6.6), (2.6, 6.6), (4.6, 6.6))):
        m.box(f"BodyGlowA__edge{i}", size=(w + 0.16, 1.25, 3.3), at=(0, y, 7.85), role="gold", chamfer=1.6)
        m.box(f"Body__stripe{i}", size=(w + 0.24, 0.95, 3.3), at=(0, y, 7.9), role="stripe", chamfer=1.56)
    # Tête : grosse (chibi), museau blanc, truffe rose, joues blanches en touffes sur les côtés
    m.box("Head__main", size=(5.6, 5.0, 5.0), at=(0, -4.8, 10.0), role="orange", chamfer=1.0)
    m.box("Head__muzzle", size=(3.2, 1.7, 2.1), at=(0, -7.95, 8.8), role="snow", chamfer=0.5)
    m.box("Head__nose", size=(1.3, 0.4, 0.75), at=(0, -8.85, 9.6), role="nose", chamfer=0.15)
    m.box("Head__mouth", size=(0.22, 0.2, 0.5), at=(0, -8.85, 9.0), role="stripe")
    eyes(m, 1.4, -7.3, 10.4, w=0.95, h=1.15)
    # Marque du front : une rayure noire entre les yeux, bordée d'or lumineux
    m.box("HeadGlowA__mark", size=(0.55, 0.2, 1.05), at=(0, -7.35, 10.8), role="gold", chamfer=0.1)
    m.box("Head__markStripe", size=(0.3, 0.2, 0.8), at=(0, -7.45, 10.8), role="stripe", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.0, 0.2, 0.28), at=(s * 1.4, -7.35, 11.15), role="snow", chamfer=0.06)
        m.box(f"Head__cheek{side}", size=(0.9, 1.5, 1.2), at=(s * 2.9, -6.3, 8.6), role="snow", chamfer=0.35)
        m.box(f"Head__cheekTuft{side}", size=(0.6, 1.0, 0.7), at=(s * 3.3, -6.3, 8.15), role="snow", chamfer=0.2)
        # Rayures des côtés de la tête
        for j, y in enumerate((-5.0, -3.9)):
            m.box(f"Head__stripe{side}{j}", size=(0.2, 0.45, 1.6), at=(s * 2.82, y, 10.4), role="stripe", chamfer=0.05)
        # Oreilles rondes, intérieur blanc, dos noir
        m.box(f"Head__ear{side}", size=(1.5, 0.75, 1.4), at=(s * 2.1, -5.2, 12.75), role="orange", chamfer=0.42)
        m.box(f"Head__earIn{side}", size=(0.9, 0.2, 0.8), at=(s * 2.1, -5.62, 12.75), role="snow", chamfer=0.15)
        m.box(f"Head__earBack{side}", size=(1.05, 0.2, 0.85), at=(s * 2.1, -4.78, 12.85), role="stripe", chamfer=0.15)
        # Pattes : épaisses, grosses pattes blanches, deux anneaux noirs
        for leg, y in (("F", -1.4), ("B", 5.0)):
            m.box(f"Leg{leg}{side}__shin", size=(2.1, 2.1, 4.2), at=(s * 2.2, y, 2.3), role="orange", chamfer=0.35)
            m.box(f"Leg{leg}{side}__paw", size=(2.5, 2.7, 1.0), at=(s * 2.2, y - 0.25, 0.5), role="snow", chamfer=0.35)
            for j, z in enumerate((2.1, 3.3)):
                m.box(f"Leg{leg}{side}__ring{j}", size=(2.2, 2.2, 0.38), at=(s * 2.2, y, z), role="stripe", chamfer=0.38)
    # Queue : longue, en crosse, anneaux noirs en alternance, bout noir
    pts = tiger_tail_points()
    n = len(pts) - 1
    for i in range(n):
        w0, w1 = 1.0 - 0.35 * i / n, 1.0 - 0.35 * (i + 1) / n
        chain(m, f"Tail__s{i}_", pts[i : i + 2], "stripe" if i % 2 or i == n - 1 else "orange", w0, w1)
    return m


def tiger_egg():
    # Œuf du Tigre : bas blanc, haut orange, zigzag et taches noirs ; grosses rayures noires qui descendent
    # du sommet, deux oreilles rondes sur le dessus et la marque dorée du front sur le devant (l'œuf est une
    # seule pièce : jaune d'or, pas en Neon)
    m = new("TigerEgg", **TIGER)
    egg(m, low="snow", high="orange", zigzag="stripe", spot="stripe")
    for k in range(8):
        deg = k * 45
        if deg == 270:
            continue  # le devant porte la marque
        t = math.radians(deg)
        for j, (z, h, w) in enumerate(((6.82, 1.3, 0.72), (5.62, 1.3, 0.58))):
            r = shell_radius(z) * FACE
            lean = math.degrees(math.atan2(shell_radius(z - 0.3) - shell_radius(z + 0.3), 0.6))
            m.box(f"Shell__stripe{k}{j}", size=(w, 0.4, h), at=(math.cos(t) * r, math.sin(t) * r, z), role="stripe", chamfer=0.12, rot=(-lean, 0, deg + 90))
    t = math.radians(270)
    for name, z, size, role, out in (("markEdge", 6.5, (0.75, 0.4, 1.4), "gold", 0.0), ("mark", 6.5, (0.4, 0.4, 1.1), "stripe", 0.06)):
        r = shell_radius(z) * FACE + out
        lean = math.degrees(math.atan2(shell_radius(z - 0.3) - shell_radius(z + 0.3), 0.6))
        m.box(f"Shell__{name}", size=size, at=(math.cos(t) * r, math.sin(t) * r, z), role=role, chamfer=0.1, rot=(-lean, 0, 270 + 90))
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(0.95, 0.55, 0.85), at=(s * 0.75, 0, 8.2), role="orange", chamfer=0.3)
        m.box(f"Shell__earIn{side}", size=(0.55, 0.2, 0.45), at=(s * 0.75, -0.3, 8.2), role="snow", chamfer=0.1)
    return m


GORILLA = dict(
    fur=fur("#4A5068"), deep=fur("#363A4E"), skin=fur("#9AA0B4"), jade=flat("#3CF59A"), jadeDeep=fur("#1E9E63"),
    # Cristaux lumineux : en Neon, un vert plus franc, sinon le jeu les rend turquoise
    glow=flat("#1FD43A"),
)

# Cristaux du dos, en trois grappes qui sortent du pelage (épaules, milieu du dos, croupe) :
# (x, y, bas, hauteur, rayon, penche en arrière, penche sur le côté)
GORILLA_CRYSTALS = [
    (0.0, -1.0, 11.5, 3.0, 1.0, -4, 0), (0.95, -0.7, 11.3, 2.0, 0.7, -6, 24), (-0.85, -0.8, 11.3, 1.7, 0.6, -4, -22),
    (1.6, 1.2, 10.3, 2.2, 0.8, -12, 20), (-1.6, 1.4, 10.3, 1.9, 0.7, -12, -20), (2.3, 1.7, 9.9, 1.2, 0.5, -10, 38),
    (0.0, 3.0, 9.6, 1.8, 0.7, -24, 0), (0.85, 3.4, 9.5, 1.2, 0.5, -24, 22),
]
# Couronne : sept cristaux en anneau autour du haut de la tête, penchés vers l'extérieur ; (angle, hauteur),
# 270° = devant, le plus grand
GORILLA_CROWN = [(270, 2.2), (219, 1.6), (321, 1.6), (168, 1.3), (12, 1.3), (115, 1.1), (65, 1.1)]


def jade_gorilla():
    # Gorille de jade (Mythique) : cristaux verts sur le dos (doc 05 §3), en grappes de jade lumineux qui
    # sortent du pelage (Neon, pièce BodyGlowA), et une couronne de cristaux sur la tête (HeadGlowA). Massif,
    # sur les poings : poitrail énorme, épaules très larges, dos qui descend vers la croupe, gros bras (ArmL/
    # ArmR, tenus par le corps : ils le suivent quand il se dresse) et gros poings gris clair. Pelage ardoise,
    # visage, mains et pieds gris clair. Gorille générique : ni cravate ni rien d'un gorille de film ou de
    # jeu connu (doc 03 §4 bis)
    m = new("JadeGorilla", **GORILLA)
    m.box("Body__main", size=(7.4, 5.0, 6.4), at=(0, -0.8, 7.8), role="fur", chamfer=1.8)
    m.box("Body__shoulder", size=(8.8, 4.0, 5.6), at=(0, -1.6, 9.4), role="fur", chamfer=1.8)
    m.box("Body__rump", size=(6.4, 4.0, 4.8), at=(0, 2.8, 7.0), role="fur", chamfer=1.4)
    m.box("Body__chest", size=(4.4, 0.3, 3.0), at=(0, -3.75, 7.8), role="skin", chamfer=0.5)
    for i, (x, y, z, h, r, back, side) in enumerate(GORILLA_CRYSTALS):
        m.crystal(f"BodyGlowA__crystal{i}", radius=r, height=h, at=(x, y, z - 0.5), role="glow", sides=6, tip=0.3, taper=0.9, rot=(back, side, 0))
    # Tête : basse et en avant, grosse arcade, visage et museau gris clair
    m.box("Head__main", size=(4.6, 4.0, 4.2), at=(0, -5.2, 9.8), role="fur", chamfer=1.0)
    m.box("Head__face", size=(3.2, 0.3, 2.6), at=(0, -7.25, 9.6), role="skin", chamfer=0.3)
    m.box("Head__brow", size=(4.2, 0.9, 0.8), at=(0, -7.05, 10.95), role="deep", chamfer=0.3)
    m.box("Head__muzzle", size=(3.0, 1.2, 1.6), at=(0, -7.7, 8.7), role="skin", chamfer=0.45)
    m.box("Head__mouth", size=(1.3, 0.2, 0.18), at=(0, -8.32, 8.3), role="deep")
    eyes(m, 0.85, -7.4, 9.9, w=0.85, h=1.0)
    # Couronne de cristaux lumineux en anneau sur le haut de la tête, le plus grand devant
    for i, (deg, h) in enumerate(GORILLA_CROWN):
        t = math.radians(deg)
        c, sn = math.cos(t), math.sin(t)
        m.crystal(f"HeadGlowA__crown{i}", radius=0.45, height=h, at=(1.55 * c, -5.2 + 1.3 * sn, 11.45), role="glow", sides=6, tip=0.35, taper=0.9, rot=(-sn * 18, c * 18, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.42, 0.2, 0.3), at=(s * 0.45, -8.32, 9.1), role="deep", chamfer=0.05)
        m.box(f"Head__ear{side}", size=(0.4, 0.9, 1.0), at=(s * 2.35, -5.2, 10.0), role="skin", chamfer=0.15)
        # Gros bras jusqu'au sol, gros poings
        m.box(f"Arm{side}__upper", size=(2.9, 2.9, 5.2), at=(s * 4.3, -2.3, 6.2), role="fur", chamfer=0.7)
        m.box(f"Arm{side}__fore", size=(2.6, 2.6, 3.2), at=(s * 4.35, -2.4, 2.6), role="fur", chamfer=0.6)
        m.box(f"Arm{side}__fist", size=(3.0, 3.2, 1.4), at=(s * 4.35, -2.6, 0.7), role="skin", chamfer=0.45)
        # Pattes arrière courtes et pliées
        m.box(f"LegB{side}__thigh", size=(2.6, 3.0, 3.0), at=(s * 2.8, 3.0, 4.5), role="fur", chamfer=0.8)
        m.box(f"LegB{side}__shin", size=(2.2, 2.2, 2.9), at=(s * 2.8, 3.2, 1.75), role="fur", chamfer=0.5)
        m.box(f"LegB{side}__foot", size=(2.6, 3.2, 0.8), at=(s * 2.8, 2.8, 0.4), role="skin", chamfer=0.25)
    return m


def jade_gorilla_egg():
    # Œuf du Gorille : bas gris clair, haut ardoise, zigzag de jade ; une grappe de cristaux de jade au sommet
    # et deux éclats sur les côtés (l'œuf est une seule pièce : vert jade, pas en Neon)
    m = new("JadeGorillaEgg", **GORILLA)
    egg(m, low="skin", high="fur", zigzag="jade", spot="deep")
    for i, (x, y, h, r, rx, ry) in enumerate([(0, 0, 2.0, 0.55, 0, 0), (0.55, 0.2, 1.4, 0.42, -8, 24), (-0.55, 0.2, 1.4, 0.42, -8, -24),
                                              (0.15, -0.5, 1.2, 0.38, 22, 6), (-0.1, 0.6, 1.1, 0.36, -26, -4)]):
        m.crystal(f"Shell__crystal{i}", radius=r, height=h, at=(x, y, 7.6), role="jade", sides=6, tip=0.35, taper=0.85, rot=(rx, ry, 0))
    for s, side in ((1, "L"), (-1, "R")):
        z = 5.6
        r = shell_radius(z) * FACE
        m.crystal(f"Shell__shard{side}", radius=0.35, height=1.0, at=(s * (r - 0.15), 0.3, z), role="jade", sides=6, tip=0.35, taper=0.85, rot=(0, s * 55, 0))
    return m


BUILDERS = {
    "DartFrog": dart_frog,
    "DartFrogEgg": dart_frog_egg,
    "Toucan": toucan,
    "ToucanEgg": toucan_egg,
    "Sloth": sloth,
    "SlothEgg": sloth_egg,
    "Monkey": monkey,
    "MonkeyEgg": monkey_egg,
    "Tapir": tapir,
    "TapirEgg": tapir_egg,
    "NightPanther": panther,
    "NightPantherEgg": panther_egg,
    "Tiger": tiger,
    "TigerEgg": tiger_egg,
    "JadeGorilla": jade_gorilla,
    "JadeGorillaEgg": jade_gorilla_egg,
}

# Pivots des pièces rigides (pieds au sol, l'animal regarde -Y), dans le repère de modélisation
PIVOTS = {
    "DartFrog": {
        "Body": (0, 1.6, 1.0),
        "Head": (0, -0.8, 4.8),
        "LegFL": (1.3, -1.2, 4.0),
        "LegFR": (-1.3, -1.2, 4.0),
        "LegBL": (2.3, 2.4, 2.2),
        "LegBR": (-2.3, 2.4, 2.2),
    },
    "Toucan": {
        "Body": (0, 0.4, 2.6),
        "Head": (0, -0.4, 8.0),
        "WingL": (2.5, 0.0, 7.2),
        "WingR": (-2.5, 0.0, 7.2),
        "LegFL": (1.2, 0.4, 2.4),
        "LegFR": (-1.2, 0.4, 2.4),
        "Tail": (0, 2.2, 3.8),
    },
    "Sloth": {
        "Body": SLOTH_BRANCH,
        "Head": (0, -0.2, 8.0),
        "ArmL": (2.2, -0.1, 7.4),
        "ArmR": (-2.2, -0.1, 7.4),
        "ForearmL": SLOTH_ELBOW,
        "ForearmR": (-SLOTH_ELBOW[0], SLOTH_ELBOW[1], SLOTH_ELBOW[2]),
        "LegFL": (1.5, 0.1, 3.0),
        "LegFR": (-1.5, 0.1, 3.0),
        "Branch": SLOTH_BRANCH,
    },
    "Monkey": {
        "Body": (0, 0.3, 3.4),
        "Head": (0, -0.2, 8.0),
        "ArmL": (2.3, -0.1, 7.0),
        "ArmR": (-2.3, -0.1, 7.0),
        "LegFL": (1.5, 0.4, 3.3),
        "LegFR": (-1.5, 0.4, 3.3),
        "Tail": (-0.3, 1.9, 4.0),
    },
    "Tapir": {
        "Body": (0, 1.2, 4.0),
        "Head": (0, -3.0, 7.0),
        "Trunk": (0, -8.8, 6.4),
        "LegFL": (2.0, -1.6, 3.6),
        "LegFR": (-2.0, -1.6, 3.6),
        "LegBL": (2.0, 4.0, 3.6),
        "LegBR": (-2.0, 4.0, 3.6),
        "Tail": (0, 5.7, 7.4),
    },
    "NightPanther": {
        "Body": (0, 0.8, 3.6),
        "Head": (0, -3.8, 6.0),
        "LegFL": (1.7, -2.6, 4.6),
        "LegFR": (-1.7, -2.6, 4.6),
        "LegBL": (1.8, 4.0, 4.6),
        "LegBR": (-1.8, 4.0, 4.6),
        "Tail": (0, 4.9, 6.1),
    },
    "Tiger": {
        "Body": (0, 1.8, 4.2),
        "Head": (0, -2.8, 9.4),
        "LegFL": (2.2, -1.4, 4.2),
        "LegFR": (-2.2, -1.4, 4.2),
        "LegBL": (2.2, 5.0, 4.2),
        "LegBR": (-2.2, 5.0, 4.2),
        "Tail": (0, 6.3, 8.0),
    },
    "JadeGorilla": {
        "Body": (0, 1.5, 5.4),
        "Head": (0, -3.6, 9.8),
        "ArmL": (4.3, -2.3, 8.6),
        "ArmR": (-4.3, -2.3, 8.6),
        "LegBL": (2.8, 3.0, 5.4),
        "LegBR": (-2.8, 3.0, 5.4),
    },
}

# Pièces tenues par une autre que le corps (les autres : par le corps, ou par le sol pour les pattes)
PARENTS = {
    "Sloth": {"LegFL": "Body", "LegFR": "Body", "ForearmL": "ArmL", "ForearmR": "ArmR"},
    "Tapir": {"Trunk": "Head"},
}
