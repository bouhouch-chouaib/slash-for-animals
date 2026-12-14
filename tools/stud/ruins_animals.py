import math

# Créatures des Ruines antiques (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le
# lancer (remplacer meadow_animals.py par ruins_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ;
# son œuf en briques est dans ruins_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# À partir de cette zone, ce sont des créatures de légende (archétypes libres, doc 03 §4 bis). Le décor est en
# pierre dorée, lierre, jade et or.

MANDRAKE = dict(
    skin=fur("#EBC2A8"), skinDark=fur("#D49E86"), blush=flat("#FF8FA3"), mouth=flat("#6B2335"), tongue=flat("#FF7A8A"),
    leaf=fur("#5FCB4A"), leafLight=fur("#8FE06A"), leafDark=fur("#3E9A3A"), rune=flat("#FFC93A"), jade=flat("#5CF2C8"),
)


def mandrake():
    # Mandragore (Légendaire) : petite racine vivante dodue comme un navet beige rosé, joues roses, debout sur deux
    # racines-jambes, deux bras-radicelles levés en panique ; elle crie, bouche grande ouverte et yeux plissés en
    # « > < ». Grosse touffe de feuilles sur la tête (Head). Élément fantastique : une fleur de jade lumineuse au
    # milieu des feuilles (HeadGlowA) et des runes dorées lumineuses gravées sur sa racine (BodyGlowA)
    m = new("Mandrake", **MANDRAKE)
    # Racine : gros bulbe arrondi, petit bout qui s'affine vers les jambes, épaules arrondies sous les feuilles
    m.box("Body__main", size=(6.6, 5.6, 6.2), at=(0, 0, 5.1), role="skin", chamfer=1.7)
    m.box("Body__bottom", size=(3.4, 3.0, 0.7), at=(0, 0, 1.85), role="skin", chamfer=0.3, taper=0.6, rot=(180, 0, 0))
    m.box("Body__top", size=(3.8, 3.4, 0.9), at=(0, 0, 8.3), role="skin", chamfer=0.35, taper=0.6)
    # Rides de racine sur les flancs et le dos (jamais sur le visage)
    for k, z in enumerate((3.85, 6.4)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__ring{side}{k}", size=(0.16, 2.0, 0.2), at=(s * 3.32, 0.1, z), role="skinDark")
    m.box("Body__ringBack", size=(3.0, 0.16, 0.2), at=(0, 2.82, 3.85), role="skinDark")
    # Petite radicelle derrière, en guise de queue
    m.beam("Body__rootlet", start=(0, 1.2, 2.2), end=(0.5, 2.5, 0.5), role="skinDark", width=0.45, depth=0.45, taper=0.4)
    # Visage qui crie : yeux plissés en « > < », grande bouche ronde ouverte, langue, joues roses
    fy = -2.82
    for side, s in (("L", 1), ("R", -1)):
        out, inner = s * 1.55, s * 0.7
        m.beam(f"Body__eyeTop{side}", start=(out, fy, 6.35), end=(inner, fy, 6.0), role="ink", width=0.24, depth=0.2)
        m.beam(f"Body__eyeLow{side}", start=(inner, fy, 6.0), end=(out, fy, 5.65), role="ink", width=0.24, depth=0.2)
        m.box(f"Body__blush{side}", size=(0.6, 0.14, 0.4), at=(s * 1.25, fy - 0.02, 5.05), role="blush", chamfer=0.1)
    m.box("Body__mouth", size=(1.5, 0.3, 1.8), at=(0, fy, 4.55), role="mouth", chamfer=0.5)
    m.box("Body__tongue", size=(0.95, 0.12, 0.55), at=(0, fy - 0.18, 3.98), role="tongue", chamfer=0.12)
    # Runes dorées lumineuses gravées : une sur chaque flanc, une spirale carrée dans le dos
    for side, s in (("L", 1), ("R", -1)):
        x = s * 3.34
        m.box(f"BodyGlowA__rune{side}Bar", size=(0.12, 0.22, 1.5), at=(x, -0.6, 5.0), role="rune")
        m.beam(f"BodyGlowA__rune{side}Up", start=(x, -0.6, 5.5), end=(x, 0.4, 6.0), role="rune", width=0.12, depth=0.2)
        m.beam(f"BodyGlowA__rune{side}Low", start=(x, -0.6, 4.6), end=(x, 0.4, 4.1), role="rune", width=0.12, depth=0.2)
        m.box(f"BodyGlowA__rune{side}Dot", size=(0.12, 0.3, 0.3), at=(x, 0.85, 5.05), role="rune")
    by = 2.84
    for k, (cx, cz, w, h) in enumerate(((0, 6.1, 2.0, 0.2), (0.9, 5.25, 0.2, 1.5), (-0.05, 4.4, 1.9, 0.2), (-0.9, 4.95, 0.2, 1.0), (-0.15, 5.4, 1.3, 0.2))):
        m.box(f"BodyGlowA__runeBack{k}", size=(w, 0.12, h), at=(cx, by, cz), role="rune")
    # Racines-jambes courtes, pieds dont le bout se recourbe
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.beam(f"{leg}__main", start=(s * 1.1, 0.1, 2.4), end=(s * 1.45, -0.15, 0.55), role="skin", width=1.2, depth=1.2, taper=0.75, chamfer=0.25)
        m.box(f"{leg}__foot", size=(1.25, 1.9, 0.6), at=(s * 1.5, -0.45, 0.3), role="skinDark", chamfer=0.25)
        m.box(f"{leg}__toe", size=(0.7, 0.6, 0.5), at=(s * 1.5, -1.45, 0.55), role="skinDark", chamfer=0.15, rot=(-30, 0, 0))
    # Bras-radicelles levés en panique, trois doigts écartés
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        sh, hand = (s * 3.05, -0.3, 5.5), (s * 4.3, -0.75, 7.2)
        m.beam(f"{arm}__main", start=sh, end=hand, role="skin", width=0.8, depth=0.8, taper=0.65, chamfer=0.15)
        for k, (dx, dz) in enumerate(((0.55, 0.15), (0.25, 0.7), (-0.25, 0.75))):
            m.beam(f"{arm}__finger{k}", start=hand, end=(hand[0] + s * dx, hand[1] - 0.15, hand[2] + dz), role="skinDark", width=0.3, depth=0.3, taper=0.5)
    # Touffe de feuilles (Head) : larges feuilles plates qui montent puis retombent tout autour, deux droites au milieu,
    # nervure plus foncée. Chaque feuille : (angle autour, inclinaison du bas et du bout depuis la verticale, longueurs)
    base = (0, 0.1, 8.7)

    def blade(name, start, azimuth, lean, length, width, role, taper):
        a, t = math.radians(azimuth), math.radians(lean)
        d = (math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t))
        at = tuple(start[i] + d[i] * length / 2 for i in range(3))
        m.box(name, size=(width, 0.4, length), at=at, role=role, chamfer=0.12, taper=taper, rot=(lean, 0, azimuth + 90))
        return tuple(start[i] + d[i] * (length - 0.3) for i in range(3))

    leaves = [(a, 38, 100, 3.3, 2.8, "leaf" if k % 2 else "leafLight") for k, a in enumerate((0, 55, 110, 160, 205, 335))]
    leaves += [(270, 30, 92, 2.8, 2.0, "leafLight"), (80, 14, 34, 3.4, 2.0, "leaf"), (200, 12, 30, 3.2, 1.9, "leafLight"), (320, 16, 36, 3.0, 1.8, "leaf")]
    for k, (az, lean, droop, l1, l2, role) in enumerate(leaves):
        bend = blade(f"Head__leaf{k}", base, az, lean, l1, 2.3, role, 0.95)
        blade(f"Head__leafTip{k}", bend, az, droop, l2, 2.2, role, 0.3)
        blade(f"Head__rib{k}", (base[0], base[1], base[2] + 0.05), az, lean - 4, l1 - 0.3, 0.25, "leafDark", 1.0)
    m.prism("Head__crown", radius=1.0, height=0.8, at=(0, 0.1, 8.8), role="leafDark", sides=8, turn=22.5)
    # Fleur de jade lumineuse sur une tige au milieu : coupe en tulipe ouverte vers le haut, cinq pétales
    m.beam("Head__stem", start=(0, 0.1, 8.9), end=(0.2, 0.35, 14.1), role="leafDark", width=0.32, depth=0.32)
    m.box("HeadGlowA__cup", size=(1.8, 1.8, 1.4), at=(0.2, 0.35, 14.6), role="jade", chamfer=0.4, taper=0.55, rot=(180, 0, 0))
    for k in range(5):
        t = math.radians(90 + 72 * k)
        m.beam(f"HeadGlowA__petal{k}", start=(0.2 + 0.55 * math.cos(t), 0.35 + 0.55 * math.sin(t), 15.0), end=(0.2 + 1.15 * math.cos(t), 0.35 + 1.15 * math.sin(t), 15.8), role="jade", width=0.6, depth=0.25, taper=0.45)
    return m


BUILDERS = {
    "Mandrake": mandrake,
}

PIVOTS = {
    "Mandrake": {
        "Body": (0, 0, 2.6),
        "Head": (0, 0.1, 8.6),
        "ArmL": (3.05, -0.3, 5.5),
        "ArmR": (-3.05, -0.3, 5.5),
        "LegBL": (1.1, 0.1, 2.4),
        "LegBR": (-1.1, 0.1, 2.4),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Mandrake": {"ArmL": "Body", "ArmR": "Body"},
}
