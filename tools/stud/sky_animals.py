import math

# Animaux des Cimes célestes (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par sky_animals.py). Chaque animal va dans ReplicatedStorage/Assets/Animals/<Id> ; son
# œuf en briques est dans sky_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Le décor est blanc, bleu pâle et or : des robes franches et colorées, et pour chacun sa propre couleur de lumière.

WOLPERTINGER = dict(
    coat=fur("#D98545"), light=fur("#F2AE6C"), dark=fur("#A85C33"), cream=fur("#FFF0D6"), inner=flat("#FF9E8C"), blush=flat("#FF8A7A"),
    horn=flat("#7A4A3A"), hornLight=flat("#A06A4C"), deep=fur("#1F6F86"), teal=fur("#2FA6A8"), tip=flat("#FFE9B8"), petal=flat("#FFFDF2"), heart=flat("#FFC93C"),
    glow=flat("#4FD2FF"),
)


def tuft(m, name, at, way, long, wide, role, flat=0.6):
    # Mèche de pelage : large à la racine, en pointe
    m.beam(name, start=at, end=tuple(p + d * long for p, d in zip(at, way)), role=role, width=wide, depth=wide * flat, taper=0.28, chamfer=wide * 0.14)


def quill(m, piece, name, at, deg, long, wide, roles, s, depth=0.4, bow=9):
    # Plume plate dans le plan de l'aile, ouverte à `deg` degrés au-dessus de l'horizontale : trois segments qui
    # s'arquent un peu vers le bas, le dernier en pointe claire. `at` = (côté, hauteur, avancée)
    u, v, y = at
    for k, (part, w, end) in enumerate(((0.34, 0.85, 1.0), (0.34, 1.0, 0.92), (0.32, 0.92, 0.4))):
        t = math.radians(deg - bow * k)
        nu, nv = u + math.cos(t) * long * part, v + math.sin(t) * long * part
        back = 0.1 if k else 0  # les segments se chevauchent
        m.beam(f"{piece}__{name}{k}", start=(s * (u - (nu - u) * back), y, v - (nv - v) * back), end=(s * nu, y, nv), role=roles[k], width=depth, depth=wide * w, taper=end / w)
        u, v = nu, nv


def path(m, piece, name, points, role, width, end):
    # Suite de segments qui s'affinent de `width` à `end`
    n = len(points) - 1
    for k in range(n):
        a, b = (width + (end - width) * j / n for j in (k, k + 1))
        m.beam(f"{piece}__{name}{k}", start=points[k], end=points[k + 1], role=role, width=a, depth=a, taper=b / a, chamfer=a * 0.2)


def antler(m, side, s, cz):
    # Petit bois de cerf : un merrain qui s'ouvre puis se referme, deux andouillers ; chaque pointe est un cristal de ciel
    at = lambda x, y, z: (s * x, y, cz + z)  # noqa: E731
    path(m, "Head", f"horn{side}", [at(0.95, -1.2, 1.9), at(1.25, -1.35, 3.0), at(2.1, -1.4, 4.1), at(2.75, -1.35, 5.3)], "horn", 0.85, 0.58)
    path(m, "Head", f"tineA{side}", [at(1.2, -1.4, 2.75), at(1.05, -2.3, 3.25), at(1.1, -2.65, 3.9)], "hornLight", 0.6, 0.46)
    path(m, "Head", f"tineB{side}", [at(2.0, -1.4, 4.0), at(1.35, -1.45, 4.75), at(1.2, -1.45, 5.3)], "hornLight", 0.6, 0.46)
    m.prism(f"Head__burr{side}", radius=0.62, height=0.4, at=at(0.97, -1.2, 2.1), role="hornLight", sides=8)
    for k, (p, way, long, w) in enumerate((((2.75, -1.35, 5.2), (0.12, 0.02, 1), 1.25, 0.72), ((1.1, -2.65, 3.8), (0.02, -0.12, 1), 0.9, 0.58), ((1.2, -1.45, 5.2), (-0.1, 0, 1), 0.95, 0.58))):
        a = at(*p)
        mid = tuple(c + d * long * 0.35 for c, d in zip(a, (s * way[0], way[1], way[2])))
        top = tuple(c + d * long for c, d in zip(a, (s * way[0], way[1], way[2])))
        m.beam(f"HeadGlowA__tip{side}{k}a", start=a, end=mid, role="glow", width=w * 0.8, depth=w * 0.8, taper=1.25)
        m.beam(f"HeadGlowA__tip{side}{k}b", start=mid, end=top, role="glow", width=w, depth=w, taper=0.12)


def wolpertinger():
    # Wolpertinger (Mythique) : le lièvre des légendes alpines, dressé sur ses grandes pattes, trop fier pour sa taille :
    # bois de cerf, ailes de canard bien trop petites, deux petits crocs, un edelweiss derrière l'oreille.
    # Élément fantastique : la pointe de ses bois est en cristal bleu ciel lumineux
    m = new("Wolpertinger", **WOLPERTINGER)
    # Corps en poire, redressé : croupe large, poitrail étroit et gonflé
    m.box("Body__rump", size=(5.3, 5.0, 4.4), at=(0, 1.5, 3.0), role="coat", chamfer=1.35)
    m.box("Body__main", size=(4.6, 4.3, 4.6), at=(0, 0.35, 4.3), role="coat", chamfer=1.2, rot=(18, 0, 0))
    # Dos plus foncé, tacheté de clair comme un faon
    for k, (y, z, w, deg) in enumerate(((0.6, 6.45, 2.6, -8), (2.35, 5.5, 3.3, -38), (3.75, 4.25, 2.8, -58))):
        m.box(f"Body__saddle{k}", size=(w, 1.9, 0.7), at=(0, y, z), role="dark", chamfer=0.28, rot=(deg, 0, 0))
    for i, (x, y, z, w) in enumerate(((-0.85, 1.85, 6.05, 0.75), (0.8, 2.5, 5.6, 0.85), (-0.55, 3.2, 4.95, 0.85), (0.6, 3.85, 4.3, 0.75))):
        m.box(f"Body__spot{i}", size=(w, w, 0.5), at=(x, y, z), role="light", chamfer=0.16, rot=(-46, 0, 0))
    m.box("Body__belly", size=(3.3, 0.9, 2.6), at=(0, -1.35, 3.2), role="cream", chamfer=0.4)
    # Jabot crème, gonflé : de larges mèches qui se recouvrent comme des tuiles
    m.box("Body__bib", size=(3.1, 1.2, 2.4), at=(0, -1.65, 5.0), role="cream", chamfer=0.55)
    for r, (z, y, spots) in enumerate(((5.5, -2.05, (-1.3, -0.45, 0.45, 1.3)), (4.75, -2.2, (-0.9, 0, 0.9)), (4.1, -2.1, (-0.5, 0.5)))):
        for k, x in enumerate(spots):
            m.beam(f"Body__ruff{r}{k}", start=(x, y + 0.14 * abs(x), z), end=(x * 1.04, y - 0.12 + 0.14 * abs(x), z - 1.35), role="cream", width=1.1, depth=0.5, taper=0.42, chamfer=0.16)
    # Tête : grosse, joues larges
    cz = 8.5
    m.box("Head__main", size=(5.7, 4.7, 4.3), at=(0, -1.3, cz), role="coat", chamfer=1.3)
    m.box("Head__wide", size=(6.3, 3.5, 2.6), at=(0, -1.3, cz - 0.55), role="coat", chamfer=1.0)
    m.box("Head__crown", size=(2.2, 3.2, 0.6), at=(0, -0.9, cz + 2.0), role="dark", chamfer=0.25)
    m.box("Head__mask", size=(1.1, 0.5, 2.0), at=(0, -3.58, cz + 0.8), role="light", chamfer=0.2)
    for k, (x, high) in enumerate(((-0.55, 0.8), (0.05, 1.25), (0.6, 0.85))):
        tuft(m, f"Head__tuft{k}", (x, -2.2, cz + 1.85), (x * 0.4, -0.35, 1), high, 0.8, "light")
    eyes(m, 1.6, -3.6, cz + 0.15, 1.35, 1.85)
    m.box("Head__muzzle", size=(2.7, 1.2, 1.5), at=(0, -3.8, cz - 1.15), role="cream", chamfer=0.45)
    m.box("Head__nose", size=(0.95, 0.4, 0.6), at=(0, -4.45, cz - 0.65), role="inner", chamfer=0.16)
    m.box("Head__mouth", size=(1.5, 0.24, 0.2), at=(0, -4.37, cz - 1.4), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.95, 0.3, 0.55), at=(s * 2.2, -3.62, cz - 1.05), role="blush", chamfer=0.12)
        m.box(f"Head__brow{side}", size=(1.1, 0.35, 0.45), at=(s * 1.6, -3.55, cz + 1.45), role="cream", chamfer=0.14, rot=(0, -s * 16, 0))
        m.beam(f"Head__fang{side}", start=(s * 0.5, -4.36, cz - 1.45), end=(s * 0.47, -4.36, cz - 2.25), role="white", width=0.46, depth=0.34, taper=0.4)
        for k, (z, way) in enumerate(((-0.7, (0.9, 0.2, -0.25)), (-1.4, (0.75, 0.2, -0.6)))):
            tuft(m, f"Head__whisk{side}{k}", (s * 2.75, -1.6, cz + z), (s * way[0], way[1], way[2]), 1.35, 1.1, "light")
        antler(m, side, s, cz)
        # Oreilles de lièvre, ouvertes sur les côtés pour laisser la place aux bois ; bout noirci
        base, way = (s * 2.1, 0.2, cz + 1.2), (s * 0.76, 0.2, 0.62)
        at = [tuple(b + w * h for b, w in zip(base, way)) for h in (0, 1.7, 3.8, 5.3)]
        m.beam(f"Ear{side}__low", start=at[0], end=at[1], role="coat", width=1.55, depth=0.9, taper=1.3, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__mid", start=at[1], end=at[2], role="coat", width=2.0, depth=0.9, taper=0.82, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__tip", start=at[2], end=at[3], role="dark", width=1.66, depth=0.86, taper=0.3, chamfer=0.2, roll=90)
        inner = [(x, y - 0.42, z) for x, y, z in at]
        m.beam(f"Ear{side}__inA", start=inner[0], end=inner[1], role="inner", width=0.9, depth=0.32, taper=1.3, roll=90)
        m.beam(f"Ear{side}__inB", start=inner[1], end=tuple(p * 0.12 + q * 0.88 for p, q in zip(inner[1], inner[2])), role="inner", width=1.18, depth=0.32, taper=0.6, roll=90)
        # Ailes de canard, minuscules : épaule couverte de petites plumes, miroir sarcelle, bouts crème
        W = f"Wing{side}"
        m.box(f"{W}__arm", size=(2.1, 0.95, 1.5), at=(s * 3.0, 1.15, 5.75), role="deep", chamfer=0.35, rot=(0, -s * 28, 0))
        for k, (deg, long) in enumerate(((46, 3.3), (24, 3.4), (2, 3.0), (-20, 2.4))):
            quill(m, W, f"quill{k}", (2.9 - 0.12 * k, 5.95 - 0.42 * k, 1.3 + 0.12 * k), deg, long, 1.15, ("deep", "teal", "tip"), s)
        for k, (u, v) in enumerate(((2.7, 5.2), (3.35, 5.75), (3.9, 6.3))):
            m.box(f"{W}__cover{k}", size=(0.95, 0.4, 0.95), at=(s * u, 0.72, v), role="teal", chamfer=0.24, rot=(0, -s * 35, 0))
        # Pattes avant fines, bout crème
        m.box(f"LegF{side}__shin", size=(1.2, 1.25, 3.0), at=(s * 1.2, -1.35, 2.0), role="coat", chamfer=0.28)
        m.box(f"LegF{side}__paw", size=(1.4, 1.7, 0.8), at=(s * 1.2, -1.65, 0.4), role="cream", chamfer=0.24)
        # Pattes arrière de lièvre : cuisse ronde, très long pied
        m.box(f"LegB{side}__thigh", size=(1.8, 3.5, 3.3), at=(s * 2.65, 1.7, 2.6), role="coat", chamfer=0.75)
        m.box(f"LegB{side}__mark", size=(0.4, 1.7, 1.5), at=(s * 3.46, 1.9, 2.95), role="light", chamfer=0.18)
        m.box(f"LegB{side}__foot", size=(1.6, 4.1, 1.0), at=(s * 2.5, 0.2, 0.5), role="dark", chamfer=0.28)
        m.box(f"LegB{side}__toes", size=(1.66, 1.1, 0.9), at=(s * 2.5, -1.5, 0.46), role="cream", chamfer=0.26)
    # Edelweiss piqué devant l'oreille gauche
    fx, fy, fz = 2.45, -2.1, cz + 1.75
    for k in range(6):
        t = math.radians(k * 60 + 15)
        m.beam(f"Head__petal{k}", start=(fx, fy - 0.15, fz), end=(fx + math.cos(t) * 0.95, fy - 0.35, fz + math.sin(t) * 0.95), role="petal", width=0.8, depth=0.3, taper=0.6, chamfer=0.08, roll=90)
    m.box("Head__heart", size=(0.62, 0.4, 0.62), at=(fx, fy - 0.36, fz), role="heart", chamfer=0.2)
    # Queue : pompon crème, une mèche foncée dessus
    m.box("Tail__pom", size=(2.2, 2.1, 2.2), at=(0, 4.5, 3.3), role="cream", chamfer=0.8)
    tuft(m, "Tail__tuft", (0, 4.6, 4.0), (0, 0.55, 0.85), 1.3, 1.3, "dark")
    return m


BUILDERS = {
    "Wolpertinger": wolpertinger,
}

# Centres de rotation des pièces (Blender), pour rig-animal.lua
PIVOTS = {
    "Wolpertinger": {
        "Body": (0, 1.0, 3.0), "Head": (0, -0.6, 6.7), "EarL": (2.1, 0.2, 9.7), "EarR": (-2.1, 0.2, 9.7),
        "WingL": (2.2, 1.15, 5.5), "WingR": (-2.2, 1.15, 5.5),
        "LegFL": (1.2, -1.2, 3.3), "LegFR": (-1.2, -1.2, 3.3), "LegBL": (2.5, 2.0, 2.2), "LegBR": (-2.5, 2.0, 2.2),
        "Tail": (0, 3.7, 3.3),
    },
}
PARENTS = {
    "Wolpertinger": {"EarL": "Head", "EarR": "Head"},
}
