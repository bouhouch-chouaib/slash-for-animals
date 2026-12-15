import math

# Créatures du Royaume des bonbons (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le
# lancer (remplacer meadow_animals.py par candy_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ; son
# œuf en briques est dans candy_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Créatures de contes et de légendes en confiserie (liste du 15 déc. avec Alexandre). Décor en glaçage rose et chocolat :
# ni rose glaçage ni marron chocolat en couleur principale ; chacune a sa propre couleur de lumière.

# Biscuit caramel au bord plus cuit, glaçage menthe, boutons en sucre d'orge d'une lumière rouge cerise
GINGER = dict(
    cookie=fur("#D08A45"), cookieLight=fur("#E3A55E"), edge=fur("#A8632C"), icing=flat("#8CF5D2"), blush=flat("#FF8FA8"),
    glow=flat("#FF2E4A"),
)
GINGER_Y = 1.0  # demi-épaisseur du biscuit : sa face avant est en y = -1


def zigzag(m, name, a, b, y, amp, n=4, role="icing", width=0.32):
    # Trait de glaçage en zigzag de a à b (x, z), décalé de ±amp de chaque côté du trait
    dx, dz = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dz)
    px, pz = -dz / length, dx / length
    pts = []
    for k in range(n + 1):
        t, side = k / n, (1 if k % 2 else -1) * amp
        pts.append((a[0] + dx * t + px * side, y, a[1] + dz * t + pz * side))
    for k in range(n):
        m.beam(f"{name}{k}", start=pts[k], end=pts[k + 1], role=role, width=width, depth=0.3, chamfer=0.06)


def gingerbread_man():
    # Bonhomme de pain d'épices (Céleste) : le biscuit du conte qui s'enfuit. Une galette épaisse découpée en bonhomme,
    # bord plus cuit tout autour ; tête ronde, bras écartés, jambes courtes. Glaçage menthe en zigzag aux poignets, aux
    # chevilles et sur le haut de la tête, sourire et sourcils narquois en glaçage, trois boutons en sucre d'orge qui
    # brillent en rouge cerise. Son bras droit (ArmR) se détache et se recolle
    m = new("GingerbreadMan", **GINGER)  # noqa: F821
    y0 = -GINGER_Y
    # Corps, puis le bord cuit un peu plus grand derrière
    m.box("Body__main", size=(4.4, 2.0, 3.8), at=(0, 0, 4.9), role="cookie", chamfer=0.8)
    m.box("Body__edge", size=(4.9, 1.8, 4.3), at=(0, 0.15, 4.9), role="edge", chamfer=0.9)
    for k, z in enumerate((6.2, 4.95, 3.7)):
        m.prism(f"BodyGlowA__button{k}", radius=0.5, height=0.35, at=(0, y0 - 0.1, z), role="glow", sides=8, turn=22.5, rot=(90, 0, 0))
        m.box(f"Body__stripe{k}", size=(0.8, 0.2, 0.2), at=(0, y0 - 0.3, z), role="white", chamfer=0.05, rot=(0, 40, 0))

    # Tête ronde
    m.prism("Head__main", radius=2.5, height=2.0, at=(0, 0, 8.3), role="cookie", sides=8, turn=22.5, rot=(90, 22.5, 0))
    m.prism("Head__edge", radius=2.8, height=1.8, at=(0, 0.15, 8.3), role="edge", sides=8, turn=22.5, rot=(90, 22.5, 0))
    m.box("Head__glint", size=(1.0, 0.2, 0.5), at=(1.2, y0 - 0.02, 9.9), role="cookieLight", chamfer=0.1, rot=(0, -25, 0))
    eyes(m, 0.85, y0, 8.85, 0.75, 1.0)  # noqa: F821
    # Sourcils narquois : le gauche relevé
    m.beam("Head__browL", start=(0.45, y0 - 0.15, 9.85), end=(1.35, y0 - 0.15, 10.15), role="icing", width=0.32, depth=0.3, chamfer=0.06)
    m.beam("Head__browR", start=(-0.45, y0 - 0.15, 9.7), end=(-1.35, y0 - 0.15, 9.6), role="icing", width=0.32, depth=0.3, chamfer=0.06)
    # Sourire en coin, en glaçage
    smile = [(-1.15, 7.75), (-0.6, 7.3), (0.0, 7.15), (0.6, 7.25), (1.2, 7.7), (1.35, 7.95)]
    for k in range(len(smile) - 1):
        (xa, za), (xb, zb) = smile[k], smile[k + 1]
        m.beam(f"Head__smile{k}", start=(xa, y0 - 0.15, za), end=(xb, y0 - 0.15, zb), role="icing", width=0.34, depth=0.3, chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.65, 0.2, 0.38), at=(s * 1.65, y0 - 0.05, 7.85), role="blush", chamfer=0.06)
    # Glaçage en zigzag sur le haut de la tête
    arc = [(2.15 * math.cos(math.radians(a)), 8.3 + 2.15 * math.sin(math.radians(a))) for a in (28, 52, 76, 104, 128, 152)]
    for k in range(len(arc) - 1):
        zigzag(m, f"Head__icing{k}_", arc[k], arc[k + 1], y0 - 0.1, 0.18, n=2)

    # Bras écartés vers le bas, glaçage au poignet
    for side, s in (("L", 1), ("R", -1)):
        a, b = (s * 1.9, 0, 6.0), (s * 4.7, 0, 4.85)
        m.beam(f"Arm{side}__main", start=a, end=b, role="cookie", width=2.0, depth=1.65, chamfer=0.7)  # en biais : width est l'épaisseur (y)
        m.beam(f"Arm{side}__edge", start=(a[0], 0.15, a[2]), end=(b[0] + s * 0.2, 0.15, b[2] - 0.08), role="edge", width=1.8, depth=2.0, chamfer=0.8)
        w = (s * 3.85, 5.2)
        d = (b[0] - a[0], b[2] - a[2])
        n = math.hypot(*d)
        px, pz = -d[1] / n, d[0] / n
        zigzag(m, f"Arm{side}__icing", (w[0] - px * 0.75, w[1] - pz * 0.75), (w[0] + px * 0.75, w[1] + pz * 0.75), y0 - 0.1, 0.2, n=4)
    # Jambes courtes, glaçage aux chevilles
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__main", size=(1.8, 2.0, 3.4), at=(s * 1.35, 0, 1.75), role="cookie", chamfer=0.7)
        m.box(f"LegF{side}__edge", size=(2.15, 1.8, 3.7), at=(s * 1.35, 0.15, 1.75), role="edge", chamfer=0.8)
        zigzag(m, f"LegF{side}__icing", (s * 1.35 - 0.75, 1.05), (s * 1.35 + 0.75, 1.05), y0 - 0.1, 0.2, n=4)
    return m


# Gelée menthe démoulée, reflets clairs, chantilly sur le dessus, cerise confite d'une lumière rouge vif dans le ventre
JELLY = dict(
    jelly=fur("#3FD9A0"), jellyLight=fur("#78EBC0"), jellyShade=fur("#27B886"), core=fur("#A6F5D6"), shine=flat("#E4FFF4"),
    cream=fur("#FFF8F0"), creamShade=fur("#EEDCCB"), stem=flat("#4E8A2A"), blush=flat("#FF8FA8"), glow=flat("#FF2468"),
)
JELLY_TIERS = ((0.0, 2.5, 7.2), (2.5, 2.3, 6.0), (4.8, 1.9, 4.8), (6.7, 0.7, 3.2))  # (bas, hauteur, largeur) de chaque étage


def wobbly_jelly():
    # Gelée tremblotante (Céleste) : un dessert démoulé en trois étages à crans, le dessus bombé, une pointe de chantilly.
    # Elle est faite de deux moitiés (HalfL, HalfR) qui s'écartent quand elle se coupe en deux ; au milieu, le cœur plus
    # clair (Body) tient la cerise confite, lumineuse, qui dépasse du ventre. Chaque moitié porte un œil
    m = new("WobblyJelly", **JELLY)  # noqa: F821
    m.box("Body__core", size=(4.4, 4.4, 5.8), at=(0, 0, 3.0), role="core", chamfer=0.6)
    m.box("BodyGlowA__cherry", size=(1.7, 1.7, 1.6), at=(0, -3.55, 1.35), role="glow", chamfer=0.6)
    m.box("Body__shine", size=(0.45, 0.2, 0.45), at=(0.4, -4.42, 1.75), role="shine", chamfer=0.08)
    m.beam("Body__stem", start=(0, -3.9, 2.0), end=(0.5, -4.2, 3.05), role="stem", width=0.28, depth=0.28, chamfer=0.05)
    for side, s in (("L", 1), ("R", -1)):
        piece = f"Half{side}"
        for t, (z0, h, w) in enumerate(JELLY_TIERS):
            role = "jellyLight" if t == 3 else "jelly"
            m.box(f"{piece}__tier{t}", size=(w / 2, w, h), at=(s * w / 4, 0, z0 + h / 2), role=role, chamfer=0.15)
            if t == 3:
                continue
            # Crans du moule, devant, derrière et sur le côté
            for k, u in enumerate((0.28, 0.72)):
                for f, y in (("f", -1), ("b", 1)):
                    m.box(f"{piece}__rib{t}{f}{k}", size=(0.85, 0.4, h - 0.25), at=(s * w / 2 * u, y * (w / 2 + 0.12), z0 + h / 2), role="jellyShade", chamfer=0.12)
                m.box(f"{piece}__rib{t}s{k}", size=(0.4, 0.85, h - 0.25), at=(s * (w / 2 + 0.12), (u - 0.5) * w * 0.9, z0 + h / 2), role="jellyShade", chamfer=0.12)
            # Reflets, du même côté sur tous les étages
            if s > 0:
                m.box(f"{piece}__shine{t}", size=(0.35, 0.2, h * 0.55), at=(w / 2 - 0.55, -w / 2 - 0.13, z0 + h * 0.58), role="shine", chamfer=0.06)
        # Le ventre plus clair autour de la cerise
        m.box(f"{piece}__window", size=(1.55, 0.2, 2.1), at=(s * 0.8, -3.65, 1.3), role="core", chamfer=0.15)
        # Un œil par moitié, le reflet du même côté sur les deux
        m.box(f"{piece}__eye", size=(0.95, 0.35, 1.25), at=(s * 1.35, -3.12, 3.85), role="ink", chamfer=0.12)
        m.box(f"{piece}__glint", size=(0.35, 0.2, 0.42), at=(s * 1.35 + 0.22, -3.3, 4.15), role="white", chamfer=0.05)
        m.box(f"{piece}__blush", size=(0.7, 0.2, 0.38), at=(s * 2.25, -3.08, 3.15), role="blush", chamfer=0.06)
        m.box(f"{piece}__mouth", size=(0.42, 0.3, 0.5), at=(s * 0.21, -3.1, 3.05), role="ink", chamfer=0.06)
    # Chantilly en spirale
    for k, (r, h, z, role) in enumerate(((1.75, 0.7, 7.4, "cream"), (1.35, 0.6, 8.05, "creamShade"), (0.95, 0.55, 8.6, "cream"), (0.45, 0.5, 9.1, "cream"))):
        m.prism(f"Cream__swirl{k}", radius=r, height=h, at=(0, 0, z + h / 2), role=role, sides=8, turn=22.5 + 18 * k)
    return m


BUILDERS = {"GingerbreadMan": gingerbread_man, "WobblyJelly": wobbly_jelly}

PIVOTS = {
    "GingerbreadMan": {
        "Body": (0, 0, 3.4), "Head": (0, 0, 6.3), "ArmL": (1.9, 0, 6.0), "ArmR": (-1.9, 0, 6.0), "LegFL": (1.35, 0, 3.3), "LegFR": (-1.35, 0, 3.3),
    },
    "WobblyJelly": {"Body": (0, 0, 0.5), "HalfL": (0, 0, 0.2), "HalfR": (0, 0, 0.2), "Cream": (0, 0, 7.4)},
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "GingerbreadMan": {},
    "WobblyJelly": {},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
