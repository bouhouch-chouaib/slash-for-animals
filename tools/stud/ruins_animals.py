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

GOLEM = dict(
    stone=fur("#C9B48C"), stoneDark=fur("#A8946E"), stoneLight=fur("#E0CFA8"), crack=flat("#7C6A4C"), socket=flat("#4A3E2A"),
    moss=fur("#5FAE3E"), mossLight=fur("#7FCB52"), ivy=fur("#3FA34D"), flower=flat("#FFFFFF"), heart=flat("#FFD23F"),
    jade=flat("#3FF0C0"),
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


def moss_golem():
    # Golem de mousse (Mythique) : petite statue vivante de pierre dorée, trapue, torse en gros bloc, bras énormes aux
    # poings qui traînent presque par terre, petites jambes courtes, petite tête cubique posée entre les épaules.
    # Pas de bouche : deux yeux ronds de jade lumineux sous un front en surplomb, l'air doux et un peu perdu. Coussins
    # de mousse sur la tête et les épaules, petites fleurs blanches, brin de lierre qui pend d'un bras ; fissures
    # dans la pierre. Élément fantastique : grosse rune de jade lumineuse sur le ventre (BodyGlowA), fines lignes de
    # jade dans les jointures des bras (Arm..GlowA) et yeux de jade (HeadGlowA)
    m = new("MossGolem", **GOLEM)
    # Torse, épaules larges, bassin
    m.box("Body__torso", size=(7.0, 5.0, 5.4), at=(0, 0.2, 5.0), role="stone", chamfer=1.0)
    m.box("Body__shoulders", size=(8.8, 5.0, 1.9), at=(0, 0.2, 7.5), role="stoneLight", chamfer=0.7)
    m.box("Body__pelvis", size=(5.0, 4.2, 1.3), at=(0, 0.2, 2.4), role="stoneDark", chamfer=0.4)
    # Fissures et pierres taillées sur les flancs et le dos
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__crack{side}", start=(s * 3.52, -0.8, 6.2), end=(s * 3.52, 0.6, 4.4), role="crack", width=0.14, depth=0.2)
        m.beam(f"Body__crack{side}2", start=(s * 3.52, 0.6, 4.4), end=(s * 3.52, 0.2, 3.4), role="crack", width=0.14, depth=0.2)
    m.box("Body__seamBack", size=(5.0, 0.16, 0.18), at=(0, 2.72, 5.0), role="stoneDark")
    m.box("Body__seamBack2", size=(0.18, 0.16, 2.4), at=(0.6, 2.72, 6.2), role="stoneDark")
    m.box("Body__seamBack3", size=(0.18, 0.16, 2.2), at=(-1.4, 2.72, 3.9), role="stoneDark")
    # Grosse rune de jade lumineuse sur le ventre : losange, cœur, rayons
    fy = -2.32
    for k, (a, b) in enumerate((((0, 6.6), (1.6, 5.0)), ((1.6, 5.0), (0, 3.4)), ((0, 3.4), (-1.6, 5.0)), ((-1.6, 5.0), (0, 6.6)))):
        m.beam(f"BodyGlowA__diamond{k}", start=(a[0], fy, a[1]), end=(b[0], fy, b[1]), role="jade", width=0.3, depth=0.2)
    m.box("BodyGlowA__heart", size=(0.8, 0.2, 0.8), at=(0, fy, 5.0), role="jade", rot=(0, 45, 0))
    for k, (x0, x1) in enumerate(((1.95, 2.6), (-1.95, -2.6))):
        m.box(f"BodyGlowA__ray{k}", size=(abs(x1 - x0), 0.2, 0.26), at=((x0 + x1) / 2, fy, 5.0), role="jade")
    m.box("BodyGlowA__rayUp", size=(0.26, 0.2, 0.55), at=(0, fy, 7.0), role="jade")
    m.box("BodyGlowA__rayLow", size=(0.26, 0.2, 0.5), at=(0, fy, 3.0), role="jade")
    # Mousse sur les épaules et dans le dos
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__mossShoulder{side}", size=(2.8, 3.6, 0.5), at=(s * 3.0, 0.4, 8.6), role="moss", chamfer=0.2)
        m.box(f"Body__mossTuft{side}", size=(1.4, 1.6, 0.4), at=(s * 3.4, 0.9, 9.0), role="mossLight", chamfer=0.15)
    m.box("Body__mossBack", size=(3.0, 0.4, 2.0), at=(-0.8, 2.8, 6.8), role="moss", chamfer=0.15)
    for k, (x, y) in enumerate(((3.6, -0.6), (-2.6, 1.4))):
        m.box(f"Body__flower{k}", size=(0.7, 0.7, 0.22), at=(x, y, 8.95), role="flower", chamfer=0.08, rot=(0, 0, 45))
        m.box(f"Body__flowerHeart{k}", size=(0.3, 0.3, 0.12), at=(x, y, 9.1), role="heart")
    # Petite tête cubique entre les épaules, front en surplomb, deux yeux de jade dans leurs orbites
    m.box("Head__main", size=(3.2, 3.0, 2.6), at=(0, -0.6, 9.4), role="stone", chamfer=0.6)
    m.box("Head__brow", size=(3.4, 1.0, 0.7), at=(0, -1.75, 10.15), role="stoneLight", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(1.05, 0.14, 1.0), at=(s * 0.75, -2.12, 9.25), role="socket", chamfer=0.15)
        m.box(f"HeadGlowA__eye{side}", size=(0.8, 0.16, 0.8), at=(s * 0.75, -2.2, 9.25), role="jade", chamfer=0.26)
    m.box("Head__crack", size=(0.14, 0.16, 0.9), at=(1.2, -2.12, 8.55), role="crack")
    # Coussin de mousse sur la tête, une fleur blanche et un brin
    m.box("Head__moss", size=(3.0, 2.8, 0.5), at=(0, -0.5, 10.85), role="moss", chamfer=0.2)
    m.box("Head__mossTop", size=(1.8, 1.6, 0.4), at=(-0.3, -0.3, 11.25), role="mossLight", chamfer=0.15)
    m.box("Head__flower", size=(0.9, 0.9, 0.25), at=(0.8, -1.0, 11.2), role="flower", chamfer=0.1, rot=(0, 0, 45))
    m.box("Head__flowerHeart", size=(0.38, 0.38, 0.14), at=(0.8, -1.0, 11.38), role="heart")
    m.beam("Head__sprout", start=(-0.6, -0.2, 11.4), end=(-0.9, -0.4, 12.4), role="ivy", width=0.22, depth=0.22)
    m.box("Head__sproutLeaf", size=(0.7, 0.2, 0.45), at=(-1.15, -0.45, 12.4), role="mossLight", chamfer=0.08, rot=(0, -25, 0))
    # Bras énormes : épaule, gros bras qui descend, jointure de jade, poing massif près du sol
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__shoulder", size=(2.4, 2.8, 2.2), at=(s * 4.6, 0.2, 7.3), role="stoneLight", chamfer=0.6)
        m.beam(f"{arm}__upper", start=(s * 4.7, 0.1, 7.0), end=(s * 5.0, -0.3, 4.45), role="stone", width=2.1, depth=2.1, taper=0.9, chamfer=0.4)
        m.box(f"{arm}GlowA__joint", size=(1.9, 1.9, 0.4), at=(s * 5.0, -0.35, 4.45), role="jade")
        m.box(f"{arm}__fist", size=(2.9, 2.9, 3.0), at=(s * 5.05, -0.45, 2.8), role="stone", chamfer=0.75)
        for k, z in enumerate((2.0, 2.8, 3.6)):
            m.box(f"{arm}__knuckle{k}", size=(1.4, 0.14, 0.16), at=(s * 5.05, -1.92, z), role="stoneDark")
    # Brin de lierre qui pend de l'épaule gauche le long du bras, quatre feuilles
    m.beam("ArmL__ivy", start=(5.0, -1.27, 7.6), end=(5.3, -1.27, 4.9), role="ivy", width=0.2, depth=0.2)
    for k, z in enumerate((7.0, 6.3, 5.6, 5.0)):
        x = 5.0 + 0.3 * (7.6 - z) / 2.7
        m.box(f"ArmL__ivyLeaf{k}", size=(0.7, 0.2, 0.55), at=(x + (0.3 if k % 2 else -0.3), -1.3, z), role="ivy" if k % 2 else "mossLight", chamfer=0.08, rot=(0, 30 if k % 2 else -30, 0))
    # Petites jambes courtes et larges, pieds en dalle
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__main", size=(2.0, 2.2, 1.9), at=(s * 1.5, 0.2, 1.4), role="stoneDark", chamfer=0.45)
        m.box(f"{leg}__foot", size=(2.4, 2.9, 0.7), at=(s * 1.55, -0.1, 0.35), role="stone", chamfer=0.25)
    return m


BUILDERS = {
    "Mandrake": mandrake,
    "MossGolem": moss_golem,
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
    "MossGolem": {
        "Body": (0, 0.2, 2.4),
        "Head": (0, -0.6, 8.4),
        "ArmL": (4.6, 0.2, 7.3),
        "ArmR": (-4.6, 0.2, 7.3),
        "LegBL": (1.5, 0.2, 2.2),
        "LegBR": (-1.5, 0.2, 2.2),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Mandrake": {"ArmL": "Body", "ArmR": "Body"},
    "MossGolem": {"ArmL": "Body", "ArmR": "Body"},
}
