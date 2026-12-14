# Animaux du Volcan (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par volcano_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans volcano_eggs.py (egg_kit.py). Ses
# animations sont dans Config/AnimalAnims.
# Le décor est noir et orange : chaque animal a sa propre couleur de lumière, et une robe jamais plus sombre que le sol.

# En Neon, ce jaune vire au citron : dans la place, ses pièces lumineuses sont en #FF8200 (Colors de rig-animal.lua)
SALAMANDER = dict(
    skin=fur("#4A3F66"), dark=flat("#382F52"), belly=fur("#FF9A3D"), toe=flat("#FFB65C"), blush=flat("#FF6A4D"),
    flame=flat("#FF4F1F"), flameLight=flat("#FF9A1F"), spot=flat("#FFC814"),
)
# Ligne de la queue, de la croupe au bout : (x, y, z, largeur). Elle serpente sur le côté puis se relève
SALAMANDER_TAIL = (
    (0, 4.5, 2.6, 2.6), (0.4, 6.0, 2.4, 2.35), (1.4, 7.4, 2.3, 2.1), (2.5, 8.7, 2.7, 1.8), (2.7, 10.0, 3.7, 1.5), (1.9, 10.9, 4.9, 1.15), (0.9, 11.1, 6.0, 0.55),
)


def lick(m, name, at, high, wide, lean=0.45, side=0.0):
    # Langue de flamme : un pied large qui se courbe vers l'arrière, une pointe claire
    x, y, z = at
    mid = (x + side * high * 0.3, y + high * lean * 0.5, z + high * 0.55)
    top = (x + side * high * 0.35, y + high * lean * 1.5, z + high)
    m.beam(f"{name}Low", start=at, end=mid, role="flame", width=wide * 0.62, depth=wide, taper=0.82, chamfer=wide * 0.16)
    m.beam(f"{name}Top", start=(mid[0], mid[1] - 0.05, mid[2] - 0.12), end=top, role="flameLight", width=wide * 0.5, depth=wide * 0.8, taper=0.14, chamfer=wide * 0.08)


def blot(m, name, at, w, long, face, turn=0):
    # Tache de lave irrégulière : deux pavés décalés, posés à plat (« top ») ou sur le flanc (« side »)
    x, y, z = at
    for k, (u, v, a, b) in enumerate(((0, 0, 1.0, 1.0), (0.42, 0.45, 0.66, 0.62))):
        t = math.radians(turn)
        du, dv = (u * w * math.cos(t) - v * long * math.sin(t)), (u * w * math.sin(t) + v * long * math.cos(t))
        if face == "top":
            m.box(f"{name}{k}", size=(w * a, long * b, 0.34 - k * 0.06), at=(x + du, y + dv, z), role="spot", chamfer=0.1)
        else:
            m.box(f"{name}{k}", size=(0.34 - k * 0.06, w * a, long * b), at=(x, y + du, z + dv), role="spot", chamfer=0.1)


def salamander():
    # Salamandre de feu (Légendaire) : petite, basse et longue, tête large et plate, gros yeux en saillie cernés de
    # clair, dos couvert de taches jaunes, queue qui serpente et se relève. Élément fantastique : ses taches sont de
    # la lave, elles brillent et coulent sur ses flancs ; une crête de flammes court de la nuque à la croupe
    m = new("FireSalamander", **SALAMANDER)
    # Corps en deux bosses, ventre de braise
    m.box("Body__chest", size=(4.5, 3.9, 3.0), at=(0, -0.5, 2.75), role="skin", chamfer=0.95)
    m.box("Body__waist", size=(3.7, 2.4, 2.6), at=(0, 1.7, 2.6), role="skin", chamfer=0.8)
    m.box("Body__hips", size=(4.2, 3.1, 2.8), at=(0, 3.4, 2.65), role="skin", chamfer=0.9)
    m.box("Body__belly", size=(2.9, 6.4, 0.5), at=(0, 1.3, 1.32), role="belly", chamfer=0.2)
    # Taches de lave : sur le dos de chaque côté de la crête, puis sur les flancs, avec une goutte qui coule
    for side, s in (("L", 1), ("R", -1)):
        for k, (x, y, z, w, long) in enumerate(((1.35, -1.1, 4.25, 1.0, 1.2), (1.1, 1.5, 3.9, 0.75, 0.9), (1.3, 3.4, 4.05, 1.0, 1.1))):
            blot(m, f"BodyGlowA__spot{side}{k}", (s * x, y + 0.5 * (s < 0), z), w, long, "top", 180 * (k % 2))
        for k, (x, y, z, w, drop) in enumerate(((2.25, -1.0, 3.05, 1.25, 0.8), (1.86, 1.5, 2.95, 0.9, 0.0), (2.1, 3.3, 2.95, 1.2, 0.9))):
            y += 0.4 * (s < 0)
            blot(m, f"BodyGlowA__side{side}{k}", (s * x, y, z), w, 0.8, "side", 0 if k % 2 else 180)
            if drop:
                m.box(f"BodyGlowA__drip{side}{k}", size=(0.26, 0.4, drop), at=(s * (x - 0.01), y + w * 0.16, z - 0.3 - drop / 2), role="spot", chamfer=0.08)
                m.box(f"BodyGlowA__drop{side}{k}", size=(0.36, 0.58, 0.46), at=(s * (x - 0.01), y + w * 0.16, z - 0.3 - drop), role="spot", chamfer=0.12)
    # Crête de flammes, la plus haute au milieu du dos
    for k, (y, high, wide) in enumerate(((-1.5, 1.9, 1.3), (-0.2, 2.8, 1.6), (1.2, 2.3, 1.4), (2.6, 2.7, 1.5), (3.9, 1.7, 1.2))):
        lick(m, f"Body__flame{k}", (0, y, (4.05 if y < 1 else 3.7)), high, wide, side=0.3 * (-1) ** k)
    # Tête large et plate, museau rond plus bas que le front, gorge claire
    cz = 4.1
    m.box("Head__main", size=(6.4, 4.2, 3.0), at=(0, -3.9, cz), role="skin", chamfer=1.15)
    m.box("Head__snout", size=(5.4, 2.6, 2.1), at=(0, -5.8, cz - 0.35), role="skin", chamfer=0.9)
    m.box("Head__chin", size=(4.3, 4.6, 0.7), at=(0, -4.5, cz - 1.3), role="belly", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        # Gros yeux : une bosse de peau, un cerne clair, la tache de lave en chapeau
        m.box(f"Head__lid{side}", size=(2.3, 2.1, 2.5), at=(s * 2.05, -5.0, cz + 1.15), role="skin", chamfer=0.7)
        m.box(f"Head__ring{side}", size=(1.75, 0.3, 2.0), at=(s * 2.05, -6.0, cz + 1.2), role="toe", chamfer=0.14)
        m.box(f"HeadGlowA__brow{side}", size=(1.5, 1.3, 0.4), at=(s * 2.05, -4.95, cz + 2.38), role="spot", chamfer=0.14)
        blot(m, f"HeadGlowA__neck{side}", (s * 1.75, -2.9, cz + 1.5), 1.1, 1.2, "top", 180 * (s < 0))
        blot(m, f"HeadGlowA__temple{side}", (s * 3.2, -3.5, cz + 0.2), 1.3, 0.95, "side", 180)
        m.box(f"Head__nostril{side}", size=(0.36, 0.24, 0.26), at=(s * 0.6, -7.08, cz + 0.1), role="toe")
        m.box(f"Head__cheek{side}", size=(0.9, 0.3, 0.55), at=(s * 1.75, -7.02, cz - 0.3), role="blush", chamfer=0.12)
        m.box(f"Head__mouthEnd{side}", size=(0.8, 0.3, 0.26), at=(s * 1.2, -7.04, cz - 0.6), role="toe", rot=(0, -s * 36, 0))
    eyes(m, 2.05, -6.1, cz + 1.2, 1.35, 1.6)
    # Sourire clair : en encre, il se perdrait sur la peau sombre
    m.box("Head__mouth", size=(1.95, 0.3, 0.26), at=(0, -7.04, cz - 0.8), role="toe")
    lick(m, "Head__flame", (0, -3.3, cz + 1.3), 2.3, 1.5, side=-0.2)
    # Pattes écartées, une tache sur chacune, trois doigts de braise
    for leg, y, turn in (("F", -0.9, 20), ("B", 3.6, -10)):
        for side, s in (("L", 1), ("R", -1)):
            m.beam(f"Leg{leg}{side}__arm", start=(s * 1.5, y, 2.3), end=(s * 3.0, y, 1.1), role="skin", width=1.5, depth=1.5, chamfer=0.4)
            m.box(f"Leg{leg}{side}__foot", size=(1.5, 1.5, 1.2), at=(s * 2.95, y, 0.72), role="skin", chamfer=0.38)
            m.box(f"Leg{leg}{side}GlowA__spot", size=(0.95, 0.8, 0.3), at=(s * 2.62, y, 2.12), role="spot", chamfer=0.1, rot=(0, s * 39, 0))
            for k, a in enumerate((-34, 0, 34)):
                t = math.radians(a + s * turn)
                m.box(f"Leg{leg}{side}__toe{k}", size=(0.62, 1.2, 0.5), at=(s * 3.0 + math.sin(t) * 1.0, y - 0.1 - math.cos(t) * 1.0, 0.25), role="toe", chamfer=0.18, rot=(0, 0, math.degrees(t)))
    # Queue : des tronçons qui se recouvrent, trois anneaux de lave, un bout clair relevé
    for k, (a, b) in enumerate(zip(SALAMANDER_TAIL, SALAMANDER_TAIL[1:])):
        piece = "Tail" if k < 3 else "TailTip"
        way = tuple((q - p) / math.dist(a[:3], b[:3]) for p, q in zip(a[:3], b[:3]))
        start = tuple(p - w * 0.45 for p, w in zip(a[:3], way))
        m.beam(f"{piece}__seg{k}", start=start, end=b[:3], role="toe" if k == 5 else "skin", width=a[3], depth=a[3] * 0.95, taper=b[3] / a[3], chamfer=a[3] * 0.3)
        if k in (0, 2, 4):
            mid = tuple(p + (q - p) * 0.5 for p, q in zip(a[:3], b[:3]))
            w = (a[3] + b[3]) / 2 + 0.08
            m.beam(f"{piece}GlowA__ring{k}", start=tuple(p - q * 0.3 for p, q in zip(mid, way)), end=tuple(p + q * 0.3 for p, q in zip(mid, way)), role="spot", width=w, depth=w * 0.95, chamfer=w * 0.3)
    return m


BUILDERS = {
    "FireSalamander": salamander,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "FireSalamander": {
        "Body": (0, 1.2, 2.5),
        "Head": (0, -1.9, 3.6),
        "LegFL": (1.6, -0.9, 2.2),
        "LegFR": (-1.6, -0.9, 2.2),
        "LegBL": (1.6, 3.6, 2.2),
        "LegBR": (-1.6, 3.6, 2.2),
        "Tail": (0, 4.5, 2.6),
        "TailTip": (2.5, 8.7, 2.7),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "FireSalamander": {"TailTip": "Tail"},
}
