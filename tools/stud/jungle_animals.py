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


BUILDERS = {
    "DartFrog": dart_frog,
    "DartFrogEgg": dart_frog_egg,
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
}

# Pièces tenues par une autre que le corps (les autres : par le corps, ou par le sol pour les pattes)
PARENTS = {}
