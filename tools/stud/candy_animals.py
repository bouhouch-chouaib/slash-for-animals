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


# Tutu lilas en sucre filé, chignon blanc piqué de dragées, ailes de sucre glace au bord bleu très pâle lumineux,
# baguette-sucette d'une lumière jaune citron
FAIRY = dict(
    skin=fur("#FFE3D2"), skinShade=fur("#F5C9B4"), tutu=fur("#C9A2F0"), tutuLight=fur("#DEC4FA"), tutuDark=fur("#A983D9"), bodice=fur("#9467CC"),
    hair=fur("#FFF7FB"), hairShade=fur("#EEDDF2"), mint=flat("#7FE8C8"), lemon=flat("#FFE066"), sky=flat("#6AC8FF"), rose=flat("#FF7BC0"),
    wing=fur("#E4F6FF"), stick=flat("#FFFFFF"), shoe=fur("#B58BE6"), blush=flat("#FF9EB8"), lip=flat("#E2628F"),
    glow=flat("#FFE23A"), glowWing=flat("#C8F6FF"),
)
FAIRY_DROPS = ((0.0, 0.0, 6.1, "mint"), (0.35, 0.1, 5.6, "lemon"), (-0.35, -0.05, 6.5, "sky"))


def fairy_wing(m, side, s):
    # Deux vitres de sucre glace par aile, le bord lumineux dépasse derrière
    for k, (size, at, rot) in enumerate((
        ((3.4, 0.2, 2.8), (s * 2.45, 1.3, 8.6), (0, -s * 26, s * 12)),
        ((2.4, 0.2, 1.9), (s * 2.0, 1.25, 6.3), (0, s * 30, s * 12)),
    )):
        m.box(f"Wing{side}__pane{k}", size=size, at=at, role="wing", chamfer=0.6, rot=rot)
        m.box(f"Wing{side}GlowB__edge{k}", size=(size[0] + 0.35, 0.14, size[2] + 0.35), at=(at[0], at[1] + 0.12, at[2]), role="glowWing", chamfer=0.7, rot=rot)
        m.box(f"Wing{side}__vein{k}", size=(size[0] * 0.6, 0.12, 0.16), at=(at[0], at[1] - 0.12, at[2]), role="hairShade", chamfer=0.04, rot=rot)


def sugar_plum_fairy():
    # Fée Dragée (Secret) : petite fée à grosse tête, tutu lilas en trois volants festonnés, corsage violet semé de
    # points de sucre, chignon blanc piqué de dragées de couleur. Ailes de sucre glace (WingL, WingR) au bord bleu pâle
    # lumineux ; dans sa main droite, une baguette-sucette dont le tourbillon brille en jaune citron. Trois dragées
    # (Drop1…3) sont cachées dans son corsage : elle les fait pleuvoir
    m = new("SugarPlumFairy", **FAIRY)  # noqa: F821
    # Tutu : trois volants, festons tout autour
    for k, (r, h, z, role, turn) in enumerate(((3.0, 0.55, 3.95, "tutu", 0), (2.55, 0.5, 4.45, "tutuLight", 15), (2.05, 0.45, 4.85, "tutuDark", 0))):
        m.prism(f"Body__tutu{k}", radius=r, height=h, at=(0, 0, z), role=role, sides=12, turn=turn)
    for k in range(12):
        a = math.radians(k * 30 + 15)
        m.box(f"Body__frill{k}", size=(1.25, 0.5, 0.45), at=(math.cos(a) * 3.05, math.sin(a) * 3.05, 3.7), role="tutuLight", chamfer=0.18, rot=(0, 0, k * 30 + 105))
    # Corsage, ceinture, points de sucre
    m.box("Body__bodice", size=(1.9, 1.5, 2.3), at=(0, 0, 6.0), role="bodice", chamfer=0.45)
    m.box("Body__sash", size=(2.05, 1.65, 0.4), at=(0, 0, 5.05), role="hair", chamfer=0.12)
    m.box("Body__bow", size=(0.8, 0.3, 0.5), at=(0, -0.9, 5.1), role="hair", chamfer=0.1)
    for k, (x, z) in enumerate(((-0.45, 6.6), (0.4, 6.2), (-0.2, 5.75), (0.5, 6.9))):
        m.box(f"Body__dot{k}", size=(0.28, 0.2, 0.28), at=(x, -0.78, z), role="hair", chamfer=0.06)
    m.box("Body__neck", size=(0.7, 0.7, 0.8), at=(0, 0, 7.4), role="skin", chamfer=0.15)
    for k, (x, y, z, role) in enumerate(FAIRY_DROPS):
        m.box(f"Drop{k + 1}__candy", size=(0.5, 0.36, 0.36), at=(x, y, z), role=role, chamfer=0.12)

    # Grosse tête, frange, mèches, chignon et dragées
    m.box("Head__skull", size=(3.4, 3.0, 3.2), at=(0, -0.1, 9.1), role="skin", chamfer=0.9)
    eyes(m, 0.75, -1.6, 8.95, 0.62, 0.95)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.6, 0.2, 0.32), at=(s * 1.15, -1.62, 8.2), role="blush", chamfer=0.06)
        m.box(f"Head__lock{side}", size=(0.6, 2.6, 2.4), at=(s * 1.75, 0.05, 9.2), role="hair", chamfer=0.25)
        m.box(f"Head__curl{side}", size=(0.75, 0.9, 1.1), at=(s * 1.85, -0.6, 7.95), role="hair", chamfer=0.3)
    m.box("Head__smile", size=(0.6, 0.2, 0.18), at=(0, -1.52, 8.05), role="lip", chamfer=0.05)
    m.box("Head__cap", size=(3.7, 3.3, 1.3), at=(0, 0.1, 10.55), role="hair", chamfer=0.55)
    m.box("Head__back", size=(3.6, 0.9, 2.9), at=(0, 1.35, 9.5), role="hair", chamfer=0.4)
    for k, (x, w) in enumerate(((-1.0, 1.2), (0.15, 1.3), (1.15, 1.0))):
        m.box(f"Head__bang{k}", size=(w, 0.5, 0.95), at=(x, -1.55, 10.15 - 0.1 * k), role="hairShade" if k == 1 else "hair", chamfer=0.2)
    m.prism("Head__bun0", radius=1.15, height=1.0, at=(0, 0.35, 11.6), role="hair", sides=8, turn=22.5)
    m.prism("Head__bun1", radius=0.8, height=0.6, at=(0, 0.35, 12.35), role="hairShade", sides=8)
    for k, (a, z, role) in enumerate(((20, 11.7, "mint"), (95, 11.55, "lemon"), (165, 11.75, "rose"), (240, 11.6, "sky"), (310, 11.7, "rose"), (60, 12.45, "sky"))):
        r = 1.15 if z < 12 else 0.75
        x, y = math.cos(math.radians(a)) * r, 0.35 + math.sin(math.radians(a)) * r
        m.box(f"Head__dragee{k}", size=(0.5, 0.36, 0.36), at=(x, y, z), role=role, chamfer=0.12, rot=(0, 0, a))

    # Bras : la gauche gracieuse, la droite tient la baguette-sucette dressée
    m.beam("ArmL__arm", start=(1.05, 0, 6.8), end=(1.75, -0.35, 4.95), role="skin", width=0.55, depth=0.55, chamfer=0.15)
    m.box("ArmL__hand", size=(0.6, 0.6, 0.6), at=(1.8, -0.4, 4.75), role="skin", chamfer=0.18)
    m.box("ArmL__puff", size=(0.9, 0.9, 0.7), at=(1.15, 0, 6.75), role="tutuLight", chamfer=0.25)
    m.beam("ArmR__arm", start=(-1.05, 0, 6.8), end=(-2.55, -0.85, 5.95), role="skin", width=0.55, depth=0.55, chamfer=0.15)
    m.box("ArmR__puff", size=(0.9, 0.9, 0.7), at=(-1.15, 0, 6.75), role="tutuLight", chamfer=0.25)
    m.box("ArmR__hand", size=(0.65, 0.65, 0.65), at=(-2.65, -0.9, 5.85), role="skin", chamfer=0.18)
    m.beam("ArmR__stick", start=(-2.85, -0.95, 5.2), end=(-3.2, -1.0, 8.3), role="stick", width=0.26, depth=0.26, chamfer=0.05)
    m.prism("ArmRGlowA__pop", radius=1.0, height=0.4, at=(-3.3, -1.0, 9.15), role="glow", sides=12, rot=(90, 0, 0))
    # Tourbillon blanc en spirale sur la sucette
    for k in range(8):
        a, r = math.radians(k * 62), 0.12 + 0.1 * k
        m.box(f"ArmR__swirl{k}", size=(0.3, 0.2, 0.3), at=(-3.3 + math.cos(a) * r, -1.25, 9.15 + math.sin(a) * r), role="stick", chamfer=0.06, rot=(0, k * 62, 0))

    # Ailes
    for side, s in (("L", 1), ("R", -1)):
        fairy_wing(m, side, s)
    # Jambes fines, chaussons à rubans
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"LegF{side}__leg", start=(s * 0.55, 0, 4.0), end=(s * 0.6, 0, 0.75), role="skin", width=0.6, depth=0.6, chamfer=0.15)
        m.box(f"LegF{side}__shoe", size=(0.75, 1.2, 0.85), at=(s * 0.6, -0.2, 0.43), role="shoe", chamfer=0.25)
        m.box(f"LegF{side}__ribbon", size=(0.7, 0.7, 0.22), at=(s * 0.6, 0, 1.35), role="hair", chamfer=0.06)
    return m


# Barbe à papa bleu ciel en grosses touffes, épaules roses, visage et paumes lilas, cornes en sucre d'orge, yeux d'une
# lumière bleu glacier
YETI = dict(
    fur=fur("#8FD3FF"), furLight=fur("#BDE7FF"), furShade=fur("#6CB6EA"), tuft=fur("#FFB5DB"), tuftShade=fur("#EE90C4"),
    face=fur("#CDB2F2"), faceShade=fur("#AE90DE"), horn=flat("#FFFFFF"), stripe=flat("#F0405A"), maw=flat("#3A1E4A"), tooth=flat("#FFFDF5"),
    glow=flat("#3FC8FF"),
)
YETI_TUFTS = ((0.0, 0.5, 5.2, "tuft"), (0.5, 0.6, 5.9, "furLight"), (-0.5, 0.4, 5.6, "tuft"))


def tufts(m, piece, spots, role_a="fur", role_b="furLight", size=1.4):
    # Touffes de barbe à papa : de petits cubes arrondis posés sur la fourrure
    for k, (x, y, z) in enumerate(spots):
        w = size * (0.8 + 0.25 * ((k * 7) % 3))
        m.box(f"{piece}__tuft{k}", size=(w, w, w * 0.9), at=(x, y, z), role=role_b if k % 3 == 1 else role_a, chamfer=w * 0.38, rot=(0, (k * 23) % 40 - 20, (k * 31) % 50 - 25))


def cotton_yeti():
    # Yéti barbe-à-papa (Secret) : le yéti de la légende, grand et voûté, aux longs bras ; fourrure de barbe à papa bleu
    # ciel en grosses touffes, épaules roses, visage et paumes lilas, deux petites cornes en sucre d'orge, des yeux d'une
    # lumière bleu glacier sous ses sourcils de fourrure. Trois touffes (Tuft1…3) cachées dans son corps : il les perd
    # en se secouant
    m = new("CottonYeti", **YETI)  # noqa: F821
    m.box("Body__barrel", size=(5.4, 4.4, 5.0), at=(0, 0.5, 5.5), role="fur", chamfer=1.3)
    m.box("Body__hump", size=(4.8, 2.6, 2.8), at=(0, 1.6, 7.7), role="fur", chamfer=1.0)
    m.box("Body__belly", size=(3.4, 0.6, 3.4), at=(0, -1.75, 5.1), role="furLight", chamfer=0.6)
    tufts(m, "Body", [(2.4, -0.9, 4.0), (-2.4, -0.8, 4.2), (2.6, 1.5, 5.2), (-2.6, 1.6, 5.4), (0.9, 2.7, 6.0), (-1.0, 2.8, 5.6), (1.6, 2.7, 8.2), (-1.5, 2.6, 8.4),
                       (0.2, 3.0, 7.2), (1.8, -1.4, 6.6), (-1.8, -1.4, 6.8), (0.0, -1.9, 3.4), (2.2, 0.4, 3.2), (-2.2, 0.5, 3.0)])
    # Épaules roses
    for side, s in (("L", 1), ("R", -1)):
        for k, (x, y, z, w, role) in enumerate(((2.6, 0.3, 8.0, 2.2, "tuft"), (2.9, -0.7, 7.3, 1.6, "tuftShade"), (2.2, 1.3, 8.6, 1.5, "tuft"))):
            m.box(f"Body__shoulder{side}{k}", size=(w, w, w * 0.9), at=(s * x, y, z), role=role, chamfer=w * 0.38, rot=(0, s * 15, s * 20))
    for k, (x, y, z, role) in enumerate(YETI_TUFTS):
        m.box(f"Tuft{k + 1}__puff", size=(1.1, 1.1, 1.0), at=(x, y, z), role=role, chamfer=0.4)

    # Tête avancée, visage lilas, sourcils de fourrure, yeux lumineux, cornes en sucre d'orge
    m.box("Head__skull", size=(3.8, 3.4, 3.4), at=(0, -1.5, 9.4), role="fur", chamfer=1.0)
    m.box("Head__face", size=(2.9, 0.6, 2.2), at=(0, -3.15, 9.0), role="face", chamfer=0.45)
    m.box("Head__brow", size=(3.3, 0.9, 0.8), at=(0, -3.3, 10.15), role="furShade", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.62, 0.3, 0.48), at=(s * 0.72, -3.5, 9.55), role="glow", chamfer=0.1)
        m.box(f"Head__cheek{side}", size=(1.4, 1.2, 1.4), at=(s * 1.75, -2.6, 8.55), role="furLight", chamfer=0.5)
        # Corne en sucre d'orge, recourbée vers l'extérieur
        pts = [(s * 1.25, -1.6, 10.8), (s * 1.6, -1.6, 11.9), (s * 2.25, -1.6, 12.3)]
        for k in range(2):
            m.beam(f"Head__horn{side}{k}", start=pts[k], end=pts[k + 1], role="horn", width=0.5, depth=0.5, chamfer=0.12)
        for k, t in enumerate((0.3, 0.75)):
            a, b = pts[0], pts[1]
            m.box(f"Head__stripe{side}{k}", size=(0.58, 0.58, 0.18), at=(a[0] + (b[0] - a[0]) * t, -1.6, a[2] + (b[2] - a[2]) * t), role="stripe", chamfer=0.05, rot=(0, -s * 20, 0))
        m.box(f"Head__stripe{side}2", size=(0.18, 0.58, 0.58), at=(s * 1.95, -1.6, 12.12), role="stripe", chamfer=0.05)
    tufts(m, "Head", [(0.0, -1.2, 11.1), (1.2, -0.8, 11.0), (-1.2, -0.9, 10.9), (0.2, 0.2, 10.7)], size=1.3)
    m.box("Head__nose", size=(0.8, 0.4, 0.5), at=(0, -3.55, 8.95), role="faceShade", chamfer=0.15)
    m.box("Head__maw", size=(1.9, 0.3, 0.45), at=(0, -3.5, 8.2), role="maw", chamfer=0.1)
    # Mâchoire : menton lilas et deux dents plates
    m.box("Jaw__chin", size=(2.3, 0.9, 0.8), at=(0, -3.05, 7.65), role="face", chamfer=0.3)
    for k, x in enumerate((-0.45, 0.45)):
        m.box(f"Jaw__tooth{k}", size=(0.5, 0.25, 0.45), at=(x, -3.55, 8.15), role="tooth", chamfer=0.06)

    # Longs bras, mains lilas presque au sol
    for side, s in (("L", 1), ("R", -1)):
        a, b, c = (s * 2.8, -0.1, 7.7), (s * 3.6, -0.9, 5.0), (s * 3.4, -1.6, 2.4)
        m.beam(f"Arm{side}__upper", start=a, end=b, role="fur", width=1.9, depth=1.9, chamfer=0.5)
        m.beam(f"Arm{side}__fore", start=b, end=c, role="fur", width=1.8, depth=1.8, chamfer=0.5)
        tufts(m, f"Arm{side}", [(s * 3.9, -0.7, 5.1), (s * 3.6, -1.3, 3.2)], role_a="furLight", role_b="fur", size=1.2)
        m.box(f"Arm{side}__hand", size=(1.8, 1.9, 1.4), at=(s * 3.4, -1.8, 1.75), role="face", chamfer=0.45)
        for k, x in enumerate((-0.55, 0, 0.55)):
            m.box(f"Arm{side}__finger{k}", size=(0.5, 0.6, 0.7), at=(s * 3.4 + x, -2.65, 1.3), role="faceShade", chamfer=0.15)
    # Jambes courtes, gros pieds lilas
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(2.2, 2.4, 2.8), at=(s * 1.5, 0.3, 2.1), role="fur", chamfer=0.7)
        m.box(f"LegF{side}__foot", size=(2.5, 3.3, 1.0), at=(s * 1.5, -0.4, 0.5), role="face", chamfer=0.35)
        for k, x in enumerate((-0.7, 0, 0.7)):
            m.box(f"LegF{side}__toe{k}", size=(0.6, 0.5, 0.55), at=(s * 1.5 + x, -2.1, 0.4), role="faceShade", chamfer=0.12)
    return m


# Fourrure de réglisse noire, ventre et visage rouge cerise, cornes en sucre d'orge, chaîne de bonbons en bandoulière,
# hotte en osier pleine de sucreries ; ses yeux brillent d'une lumière violette
KRAMPUS = dict(
    fur=fur("#2A1D27"), furLight=fur("#43303D"), furShade=fur("#170F15"), belly=fur("#C8243C"), bellyShade=fur("#A01830"),
    horn=flat("#FFFFFF"), stripe=flat("#E8203A"), hoof=fur("#3A3340"), claw=flat("#FFF6E8"), tongue=flat("#FF6F93"), maw=flat("#3A0A18"),
    mint=flat("#6FE3B8"), lemon=flat("#FFD84A"), sky=flat("#6AC8FF"), wicker=fur("#C98A3E"), wickerDark=fur("#9A6226"), whip=flat("#D8283C"),
    glow=flat("#B44BFF"),
)


def cane(m, piece, pts, width, stripes=3, tag=""):
    # Une corne en sucre d'orge : des segments blancs qui s'affinent, rayés de rouge
    n = len(pts) - 1
    for k in range(n):
        w0, w1 = width * (1 - 0.55 * k / n), width * (1 - 0.55 * (k + 1) / n)
        m.beam(f"{piece}__horn{tag}{k}", start=pts[k], end=pts[k + 1], role="horn", width=w0, depth=w0, taper=w1 / w0, chamfer=w0 * 0.25)
        for j in range(stripes):
            t = (j + 0.5) / stripes
            a, b = pts[k], pts[k + 1]
            w = (w0 + (w1 - w0) * t) * 1.08
            m.beam(f"{piece}__stripe{tag}{k}{j}", start=tuple(p + (q - p) * (t - 0.07) for p, q in zip(a, b)), end=tuple(p + (q - p) * (t + 0.07) for p, q in zip(a, b)), role="stripe", width=w, depth=w)


def candy_krampus():
    # Krampus en sucre d'orge (Divin) : le croque-mitaine des contes d'hiver, en confiserie. Debout, voûté, hirsute, en
    # fourrure de réglisse noire, ventre et visage rouge cerise ; grandes cornes en sucre d'orge recourbées vers
    # l'arrière, oreilles pointues, gueule ouverte sur des crocs et une longue langue rose qui pend. Chaîne de bonbons
    # menthe, citron et bleu en bandoulière, hotte en osier pleine de sucreries sur le dos ; jambes de bouc sur des
    # sabots, mains griffues, la droite tient une poignée de fouets en réglisse rouge. Ses yeux brillent de violet
    m = new("CandyKrampus", **KRAMPUS)  # noqa: F821
    # Corps voûté : bassin, tonneau, bosse des épaules, ventre rouge
    m.box("Body__hips", size=(3.4, 2.6, 1.8), at=(0, 0.3, 5.2), role="fur", chamfer=0.7)
    m.box("Body__barrel", size=(4.2, 3.4, 4.0), at=(0, 0.5, 7.3), role="fur", chamfer=1.2)
    m.box("Body__hump", size=(4.8, 3.0, 2.2), at=(0, 0.9, 9.3), role="furLight", chamfer=0.9)
    m.box("Body__belly", size=(2.6, 0.5, 3.2), at=(0, -1.25, 7.0), role="belly", chamfer=0.4)
    for k, z in enumerate((6.1, 7.0, 7.9)):
        m.box(f"Body__fold{k}", size=(2.0, 0.2, 0.16), at=(0, -1.5, z), role="bellyShade", chamfer=0.04)
    # Touffes hirsutes : épaules, flancs, hanches
    for k, (x, y, z, w) in enumerate(((2.3, 0.0, 9.4, 1.5), (-2.3, 0.1, 9.5, 1.5), (2.2, 0.8, 7.0, 1.3), (-2.2, 0.9, 7.2, 1.3), (1.7, 0.4, 5.2, 1.2), (-1.7, 0.5, 5.0, 1.2),
                                     (0.9, 2.2, 8.0, 1.2), (-0.9, 2.2, 7.4, 1.2), (0, 2.1, 9.8, 1.3))):
        m.box(f"Body__shag{k}", size=(w, w, w * 1.2), at=(x, y, z), role="furShade" if k % 2 else "furLight", chamfer=w * 0.3, rot=(0, (k * 17) % 30 - 15, (k * 29) % 40 - 20))
    # Chaîne de bonbons en bandoulière, de l'épaule gauche à la hanche droite
    for k in range(8):
        t = k / 7
        x, z = 1.55 - 3.1 * t, 9.0 - 3.6 * t
        m.box(f"Body__bead{k}", size=(0.72, 0.6, 0.6), at=(x, -1.35 + 0.2 * abs(t - 0.5), z), role=("mint", "lemon", "sky")[k % 3], chamfer=0.2, rot=(0, -45, 0))
    # Hotte en osier sur le dos, pleine de sucreries
    m.box("Body__basket", size=(3.4, 1.8, 3.6), at=(0, 2.95, 8.4), role="wicker", chamfer=0.35)
    for k, z in enumerate((7.1, 8.1, 9.1)):
        m.box(f"Body__weave{k}", size=(3.55, 1.95, 0.28), at=(0, 2.95, z), role="wickerDark", chamfer=0.08)
    m.box("Body__rim", size=(3.7, 2.1, 0.45), at=(0, 2.95, 10.25), role="wickerDark", chamfer=0.15)
    for k, x in enumerate((-1.3, 1.3)):
        m.beam(f"Body__strap{k}", start=(x, 1.9, 10.0), end=(x * 0.9, 1.5, 6.6), role="wickerDark", width=0.35, depth=0.3)
    m.beam("Body__lolliStick", start=(0.8, 3.1, 10.2), end=(0.9, 3.3, 12.0), role="claw", width=0.22, depth=0.22)
    m.prism("Body__lolli", radius=0.75, height=0.3, at=(0.9, 3.3, 12.4), role="mint", sides=10, rot=(90, 0, 0))
    m.beam("Body__cane", start=(-0.9, 3.0, 10.1), end=(-1.0, 2.8, 12.2), role="horn", width=0.35, depth=0.35)
    m.beam("Body__caneHook", start=(-1.0, 2.8, 12.2), end=(-0.4, 2.8, 12.5), role="stripe", width=0.35, depth=0.35)
    m.box("Body__gum0", size=(0.9, 0.9, 0.8), at=(-0.1, 2.6, 10.6), role="lemon", chamfer=0.3)
    m.box("Body__gum1", size=(0.8, 0.8, 0.7), at=(0.3, 3.4, 10.55), role="sky", chamfer=0.28)

    # Tête avancée : crinière hirsute noire, visage rouge, sourcils froncés, yeux violets
    m.box("Head__ruff", size=(3.4, 2.6, 3.0), at=(0, -0.7, 11.0), role="fur", chamfer=1.0)
    m.box("Head__face", size=(2.6, 1.6, 2.2), at=(0, -2.1, 11.1), role="belly", chamfer=0.6)
    m.box("Head__brow", size=(2.8, 0.7, 0.55), at=(0, -2.85, 11.85), role="furShade", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.62, 0.22, 0.36), at=(s * 0.62, -2.92, 11.4), role="glow", chamfer=0.08, rot=(0, s * 14, 0))
        m.beam(f"Head__ear{side}", start=(s * 1.4, -1.3, 11.5), end=(s * 2.75, -1.0, 12.1), role="fur", width=0.9, depth=0.5, taper=0.2, chamfer=0.12)
        m.box(f"Head__beard{side}", size=(0.9, 1.0, 1.4), at=(s * 0.95, -2.3, 9.75), role="furLight", chamfer=0.3, rot=(0, s * 12, 0))
        cane(m, "Head", [(s * 0.85, -1.3, 12.0), (s * 1.3, -1.1, 13.4), (s * 1.85, -0.2, 14.4), (s * 2.05, 1.0, 14.5)], 0.75, stripes=2, tag=side)
    m.box("Head__nose", size=(0.95, 0.5, 0.55), at=(0, -2.95, 10.9), role="bellyShade", chamfer=0.15)
    m.box("Head__maw", size=(1.9, 0.3, 0.45), at=(0, -2.85, 10.25), role="maw", chamfer=0.08)
    for k, x in enumerate((-0.7, 0.7)):
        m.beam(f"Head__fang{k}", start=(x, -2.95, 10.4), end=(x, -3.0, 9.95), role="claw", width=0.3, depth=0.25, taper=0.3)
    # Mâchoire : menton barbu, crocs du bas, longue langue qui pend
    m.box("Jaw__chin", size=(2.0, 1.3, 0.7), at=(0, -2.3, 9.75), role="belly", chamfer=0.25)
    m.box("Jaw__goatee", size=(1.0, 0.9, 1.1), at=(0, -2.25, 9.0), role="furShade", chamfer=0.3)
    for k, x in enumerate((-0.45, 0.45)):
        m.beam(f"Jaw__fang{k}", start=(x, -2.85, 10.05), end=(x, -2.9, 10.4), role="claw", width=0.26, depth=0.22, taper=0.3)
    m.beam("Jaw__tongue", start=(0.1, -2.8, 10.15), end=(0.45, -3.45, 8.6), role="tongue", width=0.65, depth=0.3, taper=0.7, chamfer=0.12)

    # Longs bras griffus ; la main droite tient des fouets en réglisse rouge
    for side, s in (("L", 1), ("R", -1)):
        a, b, c = (s * 2.4, 0.2, 9.3), (s * 3.1, -0.4, 7.2), (s * 3.25, -1.7, 5.6)
        m.beam(f"Arm{side}__upper", start=a, end=b, role="fur", width=1.4, depth=1.4, chamfer=0.4)
        m.beam(f"Arm{side}__fore", start=b, end=c, role="fur", width=1.25, depth=1.25, chamfer=0.35)
        m.box(f"Arm{side}__shag", size=(1.2, 1.2, 1.3), at=(s * 3.35, -0.2, 7.3), role="furLight", chamfer=0.35, rot=(0, s * 20, 0))
        m.box(f"Arm{side}__hand", size=(1.2, 1.3, 1.0), at=(s * 3.3, -2.05, 5.1), role="furShade", chamfer=0.3)
        for k, x in enumerate((-0.4, 0, 0.4)):
            m.beam(f"Arm{side}__claw{k}", start=(s * 3.3 + x, -2.55, 4.85), end=(s * 3.3 + x * 1.2, -2.95, 4.25), role="claw", width=0.24, depth=0.24, taper=0.25)
    for k, (dx, dz) in enumerate(((-0.5, 0.2), (0, 0.0), (0.5, 0.15))):
        m.beam(f"ArmR__whip{k}", start=(-3.3, -2.2, 5.3), end=(-3.3 + dx, -3.2, 3.4 + dz), role="whip", width=0.2, depth=0.2)
    # Jambes de bouc : cuisse vers l'avant, jarret vers l'arrière, sabots fendus
    for side, s in (("L", 1), ("R", -1)):
        hip, knee, ankle = (s * 1.3, 0.3, 5.0), (s * 1.4, -0.9, 3.3), (s * 1.5, 0.5, 1.3)
        m.beam(f"LegF{side}__thigh", start=hip, end=knee, role="fur", width=1.8, depth=1.8, chamfer=0.5)
        m.beam(f"LegF{side}__shin", start=knee, end=ankle, role="fur", width=1.2, depth=1.2, chamfer=0.35)
        m.box(f"LegF{side}__tuft", size=(1.5, 1.4, 1.2), at=(s * 1.45, 0.4, 1.35), role="furLight", chamfer=0.4)
        m.box(f"LegF{side}__hoof", size=(1.4, 1.9, 0.9), at=(s * 1.5, 0.1, 0.45), role="hoof", chamfer=0.3)
        m.box(f"LegF{side}__cleft", size=(0.14, 0.9, 0.7), at=(s * 1.5, -0.55, 0.42), role="furShade")
    return m


# Lion mandarine givré de sucre, crinière en lacets de réglisse noire, petites ailes de chauve-souris en gélatine
# violette, queue de scorpion en bonbons hérissée de bonbons acides d'une lumière vert acide
MANTICORE = dict(
    coat=fur("#FF7A1A"), coatLight=fur("#FFAE5C"), coatShade=fur("#D9590E"), sugar=flat("#FFF4E2"), mane=fur("#241820"), maneLight=fur("#3E2C38"),
    wing=fur("#A066EC"), wingDark=fur("#7438C4"), nose=flat("#3A1E2A"), maw=flat("#4A0F1E"), claw=flat("#FFFBF2"),
    pink=fur("#FF6FB0"), lemon=fur("#FFE066"), mint=fur("#6FE3B8"), acid=flat("#8CFF3A"),
    glow=flat("#7CFF2E"),
)
MANTICORE_SOURS = ((0.0, 2.6, 10.9), (0.35, 3.5, 10.4), (-0.3, 4.4, 10.5))  # bonbons cachés au bout de la queue
TAIL_PTS = ((0, 3.9, 5.9), (0, 5.0, 7.1), (0, 5.4, 8.7), (0, 5.0, 10.1), (0, 4.0, 11.0), (0, 2.8, 11.3))


def sour_manticore():
    # Manticore acidulée (Divin) : la bête des légendes, lion à queue de scorpion, en confiserie. Corps de lion
    # mandarine givré de sucre, crinière en lacets de réglisse noire, regard féroce et crocs ; deux petites ailes de
    # chauve-souris en gélatine violette sur les épaules. Sa queue de scorpion, dressée au-dessus du dos, enfile des
    # bonbons rose, citron et menthe, hérissés de bonbons acides qui brillent en vert ; un gros dard acide lumineux au
    # bout (TailTip). Trois bonbons acides (Sour1…3) cachés dans le dard : elle les lance
    m = new("SourManticore", **MANTICORE)  # noqa: F821
    m.box("Body__torso", size=(3.8, 7.0, 3.6), at=(0, 0.3, 5.2), role="coat", chamfer=1.2)
    m.box("Body__chest", size=(3.6, 2.2, 3.9), at=(0, -2.8, 5.5), role="coatLight", chamfer=1.1)
    m.box("Body__belly", size=(2.8, 5.0, 0.6), at=(0, 0.2, 3.45), role="coatLight", chamfer=0.25)
    m.box("Body__rump", size=(3.9, 2.4, 3.4), at=(0, 3.0, 5.4), role="coat", chamfer=1.1)
    for k, (x, y, z) in enumerate(((0.8, -1.0, 7.05), (-0.6, 0.4, 7.05), (0.3, 1.9, 7.05), (-0.9, -2.0, 7.0), (1.0, 3.2, 7.0), (-1.0, 2.6, 7.05), (1.95, 0.6, 6.2), (-1.95, -0.6, 6.0))):
        m.box(f"Body__sugar{k}", size=(0.35, 0.35, 0.3) if abs(x) < 1.5 else (0.3, 0.35, 0.35), at=(x, y, z), role="sugar", chamfer=0.08, rot=(0, 0, k * 25))
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-0.8, 0.6, 2.0)):
            m.box(f"Body__stripe{side}{k}", size=(0.25, 0.45, 1.7), at=(s * 1.92, y, 5.8), role="coatShade", chamfer=0.08, rot=(-15, 0, 0))
    # Pattes de lion, griffes de sucre
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"LegF{side}__leg", start=(s * 1.45, -2.6, 4.8), end=(s * 1.5, -2.95, 0.7), role="coat", width=1.5, depth=1.6, taper=0.9, chamfer=0.45)
        m.box(f"LegF{side}__paw", size=(1.7, 2.0, 0.9), at=(s * 1.5, -3.25, 0.45), role="coatLight", chamfer=0.38)
        m.box(f"LegB{side}__thigh", size=(1.6, 2.6, 2.8), at=(s * 1.6, 2.7, 4.2), role="coat", chamfer=0.75)
        m.beam(f"LegB{side}__shin", start=(s * 1.6, 3.1, 3.0), end=(s * 1.6, 2.5, 0.7), role="coat", width=1.3, depth=1.4, chamfer=0.4)
        m.box(f"LegB{side}__paw", size=(1.6, 1.9, 0.85), at=(s * 1.6, 2.2, 0.43), role="coatLight", chamfer=0.35)
        for leg, y in ((f"LegF{side}", -4.3), (f"LegB{side}", 1.2)):
            for k, ox in enumerate((-0.45, 0, 0.45)):
                m.box(f"{leg}__claw{k}", size=(0.3, 0.35, 0.3), at=(s * (1.5 if leg[3] == "F" else 1.6) + ox, y, 0.2), role="claw", chamfer=0.05)

    # Tête : grosse crinière en lacets de réglisse, face mandarine, sourcils froncés, crocs
    m.prism("Head__mane", radius=2.75, height=3.0, at=(0, -3.6, 8.2), role="mane", sides=12, turn=15, rot=(90, 0, 0))
    # Lacets de réglisse : chacun sort de la crinière puis retombe en boucle
    for k in range(14):
        a = math.radians(k * 360 / 14 + 8)
        sx, sz = math.sin(a), math.cos(a)
        p0 = (sx * 2.2, -4.85, 8.2 + sz * 2.2)
        p1 = (sx * 3.15, -4.55, 8.2 + sz * 3.05)
        p2 = (sx * 3.5, -4.2, 8.2 + sz * 3.0 - 1.0)
        role = "maneLight" if k % 2 else "mane"
        m.beam(f"Head__lace{k}", start=p0, end=p1, role=role, width=0.55, depth=0.55, chamfer=0.15)
        m.beam(f"Head__laceEnd{k}", start=p1, end=p2, role=role, width=0.5, depth=0.5, taper=0.7, chamfer=0.14)
    for k, (x, z) in enumerate(((1.4, 6.0), (-1.4, 6.0), (0, 5.6))):
        m.beam(f"Head__bib{k}", start=(x, -4.3, 6.8), end=(x * 1.1, -4.6, z - 0.6), role="mane", width=0.7, depth=0.6, taper=0.5, chamfer=0.15)
    m.box("Head__face", size=(2.8, 2.0, 2.6), at=(0, -5.0, 8.3), role="coat", chamfer=0.8)
    m.box("Head__muzzle", size=(2.0, 1.3, 1.3), at=(0, -6.1, 7.75), role="coatLight", chamfer=0.45)
    m.box("Head__nose", size=(0.9, 0.45, 0.5), at=(0, -6.8, 8.2), role="nose", chamfer=0.15)
    eyes(m, 0.62, -6.02, 8.85, 0.5, 0.62)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(0.9, 0.3, 0.28), at=(s * 0.62, -6.08, 9.3), role="mane", chamfer=0.06, rot=(0, -s * 22, 0))
        m.box(f"Head__ear{side}", size=(0.9, 0.6, 0.9), at=(s * 1.4, -4.4, 10.3), role="coat", chamfer=0.3)
    m.box("Head__maw", size=(1.4, 0.25, 0.35), at=(0, -6.75, 7.3), role="maw", chamfer=0.06)
    for k, x in enumerate((-0.5, 0.5)):
        m.beam(f"Head__fang{k}", start=(x, -6.78, 7.45), end=(x, -6.85, 6.9), role="claw", width=0.28, depth=0.22, taper=0.3)
    m.box("Jaw__chin", size=(1.5, 1.1, 0.55), at=(0, -6.05, 6.95), role="coatLight", chamfer=0.2)

    # Petites ailes de chauve-souris en gélatine violette
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-1.6, 2.6), (-0.4, 2.2), (0.8, 1.7))):
            m.box(f"Wing{side}__pane{k}", size=(0.22, 1.25, h), at=(s * 2.75, y, 8.9 - (2.6 - h) / 2), role="wing", chamfer=0.1, rot=(0, s * 40, 0))
        m.beam(f"Wing{side}__bone", start=(s * 1.7, -1.9, 6.9), end=(s * 3.55, -1.9, 9.9), role="wingDark", width=0.4, depth=0.4, chamfer=0.1)
        m.beam(f"Wing{side}__edge", start=(s * 3.55, -1.9, 9.9), end=(s * 3.2, 1.5, 9.0), role="wingDark", width=0.3, depth=0.3, chamfer=0.08)

    # Queue de scorpion en bonbons, dressée au-dessus du dos, bonbons acides lumineux ; dard au bout (TailTip)
    sizes = (1.45, 1.35, 1.25, 1.15, 1.0)
    for k in range(5):
        a, b = TAIL_PTS[k], TAIL_PTS[k + 1]
        c = tuple((p + q) / 2 for p, q in zip(a, b))
        piece = "Tail" if k < 4 else "TailTip"
        m.beam(f"{piece}__seg{k}", start=a, end=b, role=("pink", "lemon", "mint")[k % 3], width=sizes[k], depth=sizes[k], chamfer=sizes[k] * 0.35)
        m.box(f"{piece}__ring{k}", size=(sizes[k] * 1.08, sizes[k] * 0.35, sizes[k] * 1.08), at=c, role="sugar", chamfer=0.1)
        # bonbon acide sur le dessus du segment (vers l'extérieur de la courbe)
        dy, dz = b[1] - a[1], b[2] - a[2]
        n = math.hypot(dy, dz)
        oy, oz = dz / n, -dy / n
        m.box(f"{piece}GlowA__sour{k}", size=(0.5, 0.5, 0.5), at=(0, c[1] + oy * sizes[k] * 0.62, c[2] + oz * sizes[k] * 0.62), role="glow", chamfer=0.12, rot=(45, 0, 0))
    tip = TAIL_PTS[-1]
    m.box("TailTipGlowA__bulb", size=(1.3, 1.3, 1.5), at=(0, tip[1] - 0.6, tip[2] - 0.2), role="glow", chamfer=0.5)
    m.beam("TailTip__sting", start=(0, tip[1] - 1.1, tip[2] - 0.6), end=(0, tip[1] - 1.6, tip[2] - 1.7), role="acid", width=0.45, depth=0.45, taper=0.2)
    for k, (x, y, z) in enumerate(MANTICORE_SOURS):
        m.box(f"Sour{k + 1}__candy", size=(0.5, 0.5, 0.5), at=(x, y, z), role="acid", chamfer=0.12, rot=(45, 0, 0))
    return m


def candy_stick(m, piece, a, b, width, n=4, tag="", roles=("horn", "stripe")):
    # Bâton de sucre d'orge droit : des tronçons blancs et rouges qui alternent
    for k in range(n):
        p = tuple(x + (y - x) * k / n for x, y in zip(a, b))
        q = tuple(x + (y - x) * (k + 1) / n for x, y in zip(a, b))
        m.beam(f"{piece}__stick{tag}{k}", start=p, end=q, role=roles[k % 2], width=width, depth=width, chamfer=width * 0.2)


# Murs en pain d'épices caramel, toit de glaçage blanc dégoulinant semé de gommes, porte-gueule à dents de réglisse,
# fenêtres-yeux et fond de gueule d'un feu de four orange, pattes d'oiseau en sucre d'orge
HOUSE = dict(
    wall=fur("#C97A34"), wallDark=fur("#A65E22"), icing=fur("#FFF8F0"), icingShade=fur("#EBDDD0"), maw=flat("#7A2418"), tooth=flat("#1E1418"),
    horn=flat("#FFFFFF"), stripe=flat("#E8203A"), mint=flat("#6FE3B8"), lemon=flat("#FFD84A"), sky=flat("#6AC8FF"), pink=flat("#FF7BC0"),
    puff=fur("#FFC2E4"), puffLight=fur("#FFF0F8"), glow=flat("#FF7A1E"),
)
HOUSE_SMOKE = ((-1.9, 2.6, 12.2, "puff"), (-1.75, 2.45, 12.6, "puffLight"), (-2.05, 2.75, 12.9, "puff"))


def gingerbread_house():
    # Maison de pain d'épices (Oméga) : la maison du conte qui marche. Murs en pain d'épices caramel aux coins de
    # glaçage, toit de glaçage blanc qui dégouline, semé de gommes de couleur ; sa porte est une gueule à dents de
    # réglisse (Jaw : le seuil et les dents du bas), ses deux fenêtres sont des yeux aux sourcils de glaçage froncés.
    # Fenêtres et fond de gueule brillent d'un feu de four orange. Elle avance sur deux pattes d'oiseau en sucre d'orge.
    # Trois bouffées de barbe à papa (Smoke1…3) cachées dans la cheminée : elle les souffle
    m = new("GingerbreadHouse", **HOUSE)  # noqa: F821
    # Murs, socle et coins de glaçage
    m.box("Body__walls", size=(5.6, 6.4, 5.0), at=(0, 1.1, 7.6), role="wall", chamfer=0.4)
    m.box("Body__base", size=(6.0, 6.8, 0.6), at=(0, 1.1, 5.3), role="wallDark", chamfer=0.2)
    for k, (x, y) in enumerate(((2.8, -2.1), (-2.8, -2.1), (2.8, 4.3), (-2.8, 4.3))):
        m.box(f"Body__corner{k}", size=(0.45, 0.45, 5.0), at=(x, y, 7.6), role="icing", chamfer=0.15)
    # Porte-gueule : bouche sombre, feu de four au fond, cadre de glaçage, dents de réglisse
    m.box("Body__maw", size=(2.2, 0.3, 2.4), at=(0, -2.05, 6.7), role="maw", chamfer=0.1)
    m.box("BodyGlowA__hearth", size=(1.5, 0.3, 0.9), at=(0, -2.13, 6.35), role="glow", chamfer=0.2)
    for k, x in enumerate((-1.25, 1.25)):
        m.box(f"Body__jamb{k}", size=(0.35, 0.4, 2.5), at=(x, -2.2, 6.75), role="icing", chamfer=0.1)
    m.box("Body__lintel", size=(2.9, 0.4, 0.4), at=(0, -2.2, 8.05), role="icing", chamfer=0.12)
    for k, x in enumerate((-0.7, 0, 0.7)):
        m.beam(f"Body__fang{k}", start=(x, -2.25, 7.85), end=(x, -2.3, 7.2), role="tooth", width=0.45, depth=0.25, taper=0.2)
    # Fenêtres-yeux : cadre de glaçage, vitre de sucre fondu lumineuse, croisillon, sourcil froncé
    for side, s in (("L", 1), ("R", -1)):
        x = s * 1.55
        m.box(f"Body__frame{side}", size=(1.5, 0.25, 1.4), at=(x, -2.2, 8.85), role="icing", chamfer=0.12)
        m.box(f"BodyGlowA__win{side}", size=(1.1, 0.3, 1.0), at=(x, -2.25, 8.85), role="glow", chamfer=0.08)
        m.box(f"Body__muntinV{side}", size=(0.12, 0.38, 1.0), at=(x, -2.3, 8.85), role="icing")
        m.box(f"Body__muntinH{side}", size=(1.1, 0.38, 0.12), at=(x, -2.3, 8.85), role="icing")
        m.beam(f"Body__brow{side}", start=(s * 0.75, -2.35, 9.55), end=(s * 2.35, -2.35, 10.05), role="icing", width=0.32, depth=0.35, chamfer=0.1)
        # Bonbon à la menthe sur le mur de côté : des cercles rouges et blancs
        for k, (r, role) in enumerate(((0.95, "stripe"), (0.7, "horn"), (0.45, "stripe"), (0.2, "horn"))):
            m.prism(f"Body__mint{side}{k}", radius=r, height=0.2, at=(s * (2.88 + 0.06 * k), 1.1, 7.4), role=role, sides=12, rot=(0, 90, 0))
    # Pignon en gradins, toit de glaçage, coulures, gommes
    for k, (w, z) in enumerate(((5.0, 10.45), (3.4, 11.25), (1.8, 12.05))):
        m.box(f"Body__gable{k}", size=(w, 6.2, 0.8), at=(0, 1.1, z), role="wall", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__roof{side}", size=(4.4, 7.2, 0.7), at=(s * 1.82, 1.1, 11.87), role="icing", chamfer=0.25, rot=(0, s * 39, 0))
        for k, y in enumerate((-2.0, -0.8, 0.5, 1.8, 3.0, 4.1)):
            h = (0.9, 0.5, 1.1, 0.6, 0.8, 0.7)[k]
            m.box(f"Body__drip{side}{k}", size=(0.4, 0.55, h), at=(s * 3.3, y, 10.6 - h / 2), role="icing", chamfer=0.15)
        for k, (f, y, role) in enumerate(((0.3, -1.4, "mint"), (0.55, 1.6, "lemon"), (0.8, 0.0, "pink"), (0.45, 3.4, "sky"))):
            x, z = s * 3.2 * f, 12.9 - 2.6 * f + 0.62
            m.box(f"Body__gum{side}{k}", size=(0.95, 0.95, 0.6), at=(x, y, z), role=role, chamfer=0.25, rot=(0, s * 39, 0))
    m.box("Body__ridge", size=(0.7, 7.4, 0.5), at=(0, 1.1, 13.15), role="icingShade", chamfer=0.2)
    # Cheminée (les bouffées de fumée cachées dedans)
    m.box("Body__chimney", size=(1.1, 1.1, 2.4), at=(-1.9, 2.6, 12.5), role="wallDark", chamfer=0.15)
    m.box("Body__chimneyCap", size=(1.4, 1.4, 0.4), at=(-1.9, 2.6, 13.8), role="icing", chamfer=0.12)
    for k, (x, y, z, role) in enumerate(HOUSE_SMOKE):
        m.box(f"Smoke{k + 1}__puff", size=(1.0, 1.0, 0.8), at=(x, y, z), role=role, chamfer=0.25)
    # Seuil et dents du bas (Jaw)
    m.box("Jaw__sill", size=(2.6, 0.7, 0.5), at=(0, -2.3, 5.6), role="wallDark", chamfer=0.15)
    for k, x in enumerate((-0.55, 0.55)):
        m.beam(f"Jaw__fang{k}", start=(x, -2.25, 5.8), end=(x, -2.3, 6.35), role="tooth", width=0.4, depth=0.22, taper=0.2)
    # Pattes d'oiseau en sucre d'orge : cuisse sous la maison, jarret vers l'arrière, trois doigts devant, un derrière
    for side, s in (("L", 1), ("R", -1)):
        hip, knee, ankle = (s * 1.3, 1.1, 5.3), (s * 1.4, 2.0, 3.0), (s * 1.4, 1.0, 0.4)
        candy_stick(m, f"LegF{side}", hip, knee, 1.0, n=3, tag="a")
        candy_stick(m, f"LegF{side}", knee, ankle, 0.8, n=3, tag="b")
        m.box(f"LegF{side}__cuff", size=(1.25, 1.25, 0.55), at=(s * 1.4, 2.0, 3.0), role="icing", chamfer=0.2)
        for k, (dx, dy) in enumerate(((-0.7, -1.7), (0, -2.0), (0.7, -1.7), (0, 1.4))):
            tip = (s * 1.4 + dx, 1.0 + dy, 0.22)
            m.beam(f"LegF{side}__toe{k}", start=(s * 1.4, 1.0, 0.5), end=tip, role="horn", width=0.42, depth=0.38, chamfer=0.1)
            m.box(f"LegF{side}__claw{k}", size=(0.32, 0.32, 0.3), at=(tip[0] + dx * 0.15, tip[1] + (0.18 if dy > 0 else -0.18), 0.2), role="stripe", chamfer=0.06)
    return m


# Sucre cristallisé blanc nacré aux reflets rose et bleu, crête de cristaux, ailes en sucre filé rose transparent,
# cornes en sucre d'orge ; ses yeux, son cœur et les éclats de caramel qu'il crache sont d'un ambre doré
SUGAR_DRAGON = dict(
    sugar=fur("#F3F0FF"), sugarLight=fur("#FFFFFF"), sugarShade=fur("#D9D2F0"), pinkSheen=flat("#FFBEE0"), blueSheen=flat("#BCE2FF"),
    wing=fur("#FF9ED2"), wingLight=fur("#FFC6E5"), horn=flat("#FFFFFF"), stripe=flat("#E8203A"), maw=flat("#5A1F18"), tooth=flat("#FFFDF5"),
    caramel=flat("#FFB21E"), glow=flat("#FFB21E"),
)
DRAGON_SHARDS = ((0.0, -5.5, 11.2), (0.4, -5.9, 11.4), (-0.4, -5.2, 11.0))


def sugar_dragon():
    # Dragon de sucre filé (Oméga, le roi de la zone) : grand dragon à quatre pattes en sucre cristallisé blanc nacré,
    # facettes aux reflets rose et bleu, crête de cristaux le long du dos et de la queue. Long cou (Neck), tête à
    # crocs, cornes en sucre d'orge rouge et blanc ; grandes ailes en sucre filé rose. Ses yeux et son cœur, visible
    # dans le poitrail, brillent d'ambre doré. Trois éclats de caramel (Shard1…3) cachés dans sa tête : il les crache
    m = new("SugarDragon", **SUGAR_DRAGON)  # noqa: F821
    m.box("Body__torso", size=(4.4, 7.0, 4.2), at=(0, 0.6, 6.1), role="sugar", chamfer=1.3)
    m.box("Body__chest", size=(4.0, 2.4, 4.4), at=(0, -2.7, 6.6), role="sugarLight", chamfer=1.2)
    m.box("Body__belly", size=(3.0, 5.6, 0.6), at=(0, 0.6, 3.95), role="sugarShade", chamfer=0.25)
    for k, y in enumerate((-1.6, -0.2, 1.2, 2.6)):
        m.box(f"Body__plate{k}", size=(2.6, 1.1, 0.4), at=(0, y, 3.75), role="pinkSheen", chamfer=0.12)
    # Cœur d'ambre dans le poitrail, serti de cristaux
    m.box("BodyGlowA__heart", size=(1.2, 0.4, 1.4), at=(0, -3.95, 6.9), role="glow", chamfer=0.3, rot=(0, 45, 0))
    for k, (x, z) in enumerate(((0.95, 6.9), (-0.95, 6.9), (0, 7.95), (0, 5.85))):
        m.box(f"Body__setting{k}", size=(0.5, 0.35, 0.5), at=(x, -3.9, z), role="blueSheen" if k % 2 else "pinkSheen", chamfer=0.08, rot=(0, 45, 0))
    # Facettes de sucre cristallisé
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, role) in enumerate(((-1.4, 6.8, "pinkSheen"), (0.4, 5.6, "blueSheen"), (1.9, 7.0, "pinkSheen"), (3.2, 5.8, "blueSheen"), (-0.4, 7.6, "blueSheen"))):
            m.box(f"Body__facet{side}{k}", size=(0.3, 0.8, 0.8), at=(s * 2.2, y, z), role=role, chamfer=0.06, rot=(45, 0, 0))
    # Crête de cristaux du dos
    for k, y in enumerate((-1.8, -0.4, 1.0, 2.4, 3.6)):
        h = (1.4, 1.8, 1.6, 1.3, 1.0)[k]
        m.beam(f"Body__crystal{k}", start=(0, y, (7.9, 7.9, 7.9, 7.8, 7.3)[k]), end=(0, y + 0.5, 8.2 + h), role="pinkSheen" if k % 2 else "blueSheen", width=0.7, depth=0.9, taper=0.2, chamfer=0.08)
    # Pattes, griffes en sucre d'orge
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"LegF{side}__leg", start=(s * 1.8, -2.4, 5.0), end=(s * 2.0, -2.6, 0.7), role="sugar", width=1.5, depth=1.6, taper=0.9, chamfer=0.45)
        m.box(f"LegF{side}__paw", size=(1.8, 2.0, 0.9), at=(s * 2.0, -2.9, 0.45), role="sugarShade", chamfer=0.38)
        m.box(f"LegB{side}__thigh", size=(1.8, 3.0, 3.2), at=(s * 2.1, 2.8, 4.2), role="sugar", chamfer=0.85)
        m.beam(f"LegB{side}__shin", start=(s * 2.1, 3.2, 3.0), end=(s * 2.1, 2.6, 0.7), role="sugar", width=1.4, depth=1.5, chamfer=0.4)
        m.box(f"LegB{side}__paw", size=(1.8, 2.0, 0.9), at=(s * 2.1, 2.3, 0.45), role="sugarShade", chamfer=0.38)
        for leg, x, y in ((f"LegF{side}", s * 2.0, -4.05), (f"LegB{side}", s * 2.1, 1.15)):
            for k, ox in enumerate((-0.5, 0, 0.5)):
                m.beam(f"{leg}__claw{k}", start=(x + ox, y + 0.3, 0.3), end=(x + ox, y - 0.25, 0.15), role="stripe" if k % 2 else "horn", width=0.32, depth=0.32, taper=0.4)

    # Long cou et sa crête
    m.beam("Neck__neck", start=(0, -2.6, 7.4), end=(0, -4.5, 10.6), role="sugar", width=2.2, depth=2.2, chamfer=0.7)
    m.beam("Neck__throat", start=(0, -3.4, 7.0), end=(0, -5.1, 10.0), role="sugarLight", width=1.5, depth=0.8, chamfer=0.3)
    for k, t in enumerate((0.25, 0.55, 0.85)):
        y, z = -2.6 - 1.9 * t + 0.9, 7.4 + 3.2 * t + 0.7
        m.beam(f"Neck__crystal{k}", start=(0, y, z - 0.3), end=(0, y + 0.6, z + 0.9), role="blueSheen" if k % 2 else "pinkSheen", width=0.55, depth=0.7, taper=0.2)
    # Tête : crâne, museau, yeux d'ambre, cornes en sucre d'orge, crocs
    m.box("Head__skull", size=(2.7, 3.2, 2.3), at=(0, -5.5, 11.3), role="sugar", chamfer=0.8)
    m.box("Head__snout", size=(2.0, 2.4, 1.3), at=(0, -7.4, 11.0), role="sugarLight", chamfer=0.5)
    m.box("Head__maw", size=(1.7, 2.2, 0.25), at=(0, -7.2, 10.45), role="maw")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.3, 0.75, 0.42), at=(s * 1.32, -6.4, 11.75), role="glow", chamfer=0.08)
        m.box(f"Head__brow{side}", size=(0.6, 1.2, 0.4), at=(s * 1.2, -6.2, 12.25), role="blueSheen", chamfer=0.1, rot=(-15, 0, 0))
        m.box(f"Head__nostril{side}", size=(0.3, 0.2, 0.25), at=(s * 0.5, -8.62, 11.35), role="sugarShade")
        cane(m, "Head", [(s * 0.8, -4.9, 12.3), (s * 1.15, -4.1, 13.7), (s * 1.45, -2.8, 14.4), (s * 1.3, -2.0, 13.9)], 0.7, stripes=2, tag=side)
        m.beam(f"Head__frill{side}", start=(s * 1.3, -4.6, 11.2), end=(s * 2.3, -3.8, 11.7), role="pinkSheen", width=0.6, depth=0.4, taper=0.2)
    for k, x in enumerate((-0.65, 0.65)):
        m.beam(f"Head__fang{k}", start=(x, -8.0, 10.5), end=(x, -8.05, 9.95), role="tooth", width=0.3, depth=0.25, taper=0.3)
    m.box("Jaw__jaw", size=(1.8, 3.0, 0.6), at=(0, -6.9, 10.1), role="sugarShade", chamfer=0.25)
    for k, x in enumerate((-0.5, 0.5)):
        m.beam(f"Jaw__fang{k}", start=(x, -8.1, 10.3), end=(x, -8.15, 10.75), role="tooth", width=0.26, depth=0.22, taper=0.3)
    for k, (x, y, z) in enumerate(DRAGON_SHARDS):
        m.box(f"Shard{k + 1}__caramel", size=(0.8, 0.8, 0.9), at=(x, y, z), role="caramel", chamfer=0.06, rot=(30, 20, 45))

    # Grandes ailes en sucre filé : os de cristal, trois voiles roses
    for side, s in (("L", 1), ("R", -1)):
        sh, wr, tip = (s * 1.9, -0.8, 8.0), (s * 5.4, 0.0, 11.6), (s * 8.4, 1.4, 10.2)
        m.beam(f"Wing{side}__arm", start=sh, end=wr, role="sugarShade", width=0.6, depth=0.6, chamfer=0.15)
        m.beam(f"Wing{side}__hand", start=wr, end=tip, role="sugarShade", width=0.5, depth=0.5, taper=0.5, chamfer=0.12)
        for k, f in enumerate(((s * 7.4, 1.3, 8.0), (s * 5.6, 0.9, 7.6))):
            m.beam(f"Wing{side}__finger{k}", start=wr, end=f, role="sugarShade", width=0.35, depth=0.35, taper=0.5)
        # Voile en bandes verticales, du bord d'attaque (les os) au bord de fuite festonné entre les doigts
        for k, (x, y) in enumerate(((2.8, -0.5), (4.0, -0.2), (5.2, 0.3), (6.4, 0.8), (7.6, 1.2))):
            top = 8.0 + (x - 1.9) * 1.03 if x < 5.4 else 11.6 - (x - 5.4) * 0.467
            bot = 7.0 + (x - 2.2) * 0.176 if x < 5.6 else (7.6 + (x - 5.6) * 0.22 if x < 7.4 else 8.0 + (x - 7.4) * 2.2)
            top -= 0.25
            m.box(f"Wing{side}__veil{k}", size=(1.3, 0.2, top - bot), at=(s * x, y, (top + bot) / 2), role="wing" if k % 2 else "wingLight", chamfer=0.08)
    # Queue et pointe (TailTip) en fer de lance de cristal
    pts = ((0, 3.8, 5.9), (0, 6.0, 4.6), (0.8, 8.2, 3.4), (1.6, 10.0, 2.6), (2.2, 11.4, 2.2))
    widths = (1.8, 1.4, 1.1, 0.8)
    for k in range(4):
        piece = "Tail" if k < 2 else "TailTip"
        m.beam(f"{piece}__seg{k}", start=pts[k], end=pts[k + 1], role="sugar", width=widths[k], depth=widths[k], taper=0.85, chamfer=widths[k] * 0.3)
        c = tuple((p + q) / 2 for p, q in zip(pts[k], pts[k + 1]))
        m.beam(f"{piece}__crystal{k}", start=(c[0], c[1], c[2] + widths[k] * 0.3), end=(c[0], c[1] + 0.4, c[2] + widths[k] * 0.3 + 0.9), role="pinkSheen" if k % 2 else "blueSheen", width=0.45, depth=0.6, taper=0.2)
    m.box("TailTip__spade", size=(1.4, 1.6, 0.4), at=(2.4, 11.9, 2.15), role="pinkSheen", chamfer=0.1, rot=(0, 0, 45))
    return m


BUILDERS = {"GingerbreadMan": gingerbread_man, "WobblyJelly": wobbly_jelly, "SugarPlumFairy": sugar_plum_fairy, "CottonYeti": cotton_yeti, "CandyKrampus": candy_krampus, "SourManticore": sour_manticore, "GingerbreadHouse": gingerbread_house, "SugarDragon": sugar_dragon}

PIVOTS = {
    "GingerbreadMan": {
        "Body": (0, 0, 3.4), "Head": (0, 0, 6.3), "ArmL": (1.9, 0, 6.0), "ArmR": (-1.9, 0, 6.0), "LegFL": (1.35, 0, 3.3), "LegFR": (-1.35, 0, 3.3),
    },
    "WobblyJelly": {"Body": (0, 0, 0.5), "HalfL": (0, 0, 0.2), "HalfR": (0, 0, 0.2), "Cream": (0, 0, 7.4)},
    "SugarPlumFairy": {
        "Body": (0, 0, 4.0), "Head": (0, 0, 7.6), "ArmL": (1.05, 0, 6.8), "ArmR": (-1.05, 0, 6.8), "WingL": (0.4, 0.9, 7.2), "WingR": (-0.4, 0.9, 7.2),
        "LegFL": (0.55, 0, 4.0), "LegFR": (-0.55, 0, 4.0), **{f"Drop{k + 1}": (x, y, z) for k, (x, y, z, _r) in enumerate(FAIRY_DROPS)},
    },
    "CottonYeti": {
        "Body": (0, 0.4, 3.2), "Head": (0, -1.2, 8.0), "Jaw": (0, -2.6, 8.0), "ArmL": (2.8, -0.1, 7.7), "ArmR": (-2.8, -0.1, 7.7),
        "LegFL": (1.5, 0.3, 3.2), "LegFR": (-1.5, 0.3, 3.2), **{f"Tuft{k + 1}": (x, y, z) for k, (x, y, z, _r) in enumerate(YETI_TUFTS)},
    },
    "CandyKrampus": {
        "Body": (0, 0.3, 5.0), "Head": (0, -0.9, 10.2), "Jaw": (0, -2.2, 10.1), "ArmL": (2.4, 0.2, 9.3), "ArmR": (-2.4, 0.2, 9.3),
        "LegFL": (1.3, 0.3, 5.0), "LegFR": (-1.3, 0.3, 5.0),
    },
    "SourManticore": {
        "Body": (0, 0.3, 4.6), "Head": (0, -3.4, 7.0), "Jaw": (0, -5.6, 7.2), "WingL": (1.7, -1.9, 6.9), "WingR": (-1.7, -1.9, 6.9),
        "LegFL": (1.45, -2.6, 4.8), "LegFR": (-1.45, -2.6, 4.8), "LegBL": (1.6, 2.7, 4.8), "LegBR": (-1.6, 2.7, 4.8),
        "Tail": TAIL_PTS[0], "TailTip": TAIL_PTS[4], **{f"Sour{k + 1}": p for k, p in enumerate(MANTICORE_SOURS)},
    },
    "GingerbreadHouse": {
        "Body": (0, 1.1, 5.2), "Jaw": (0, -2.2, 5.6), "LegFL": (1.3, 1.1, 5.3), "LegFR": (-1.3, 1.1, 5.3),
        **{f"Smoke{k + 1}": (x, y, z) for k, (x, y, z, _r) in enumerate(HOUSE_SMOKE)},
    },
    "SugarDragon": {
        "Body": (0, 0.5, 4.8), "Neck": (0, -2.6, 7.6), "Head": (0, -4.6, 10.6), "Jaw": (0, -5.0, 10.4), "WingL": (1.9, -0.8, 8.0), "WingR": (-1.9, -0.8, 8.0),
        "LegFL": (1.8, -2.4, 5.0), "LegFR": (-1.8, -2.4, 5.0), "LegBL": (2.1, 2.8, 4.8), "LegBR": (-2.1, 2.8, 4.8), "Tail": (0, 3.8, 5.9), "TailTip": (0.8, 8.2, 3.4),
        **{f"Shard{k + 1}": p for k, p in enumerate(DRAGON_SHARDS)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "GingerbreadMan": {},
    "WobblyJelly": {},
    "SugarPlumFairy": {},
    "CottonYeti": {"Jaw": "Head"},
    "CandyKrampus": {"Jaw": "Head"},
    "SourManticore": {"Jaw": "Head", "TailTip": "Tail"},
    "GingerbreadHouse": {},
    "SugarDragon": {"Head": "Neck", "Jaw": "Head", "TailTip": "Tail"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
