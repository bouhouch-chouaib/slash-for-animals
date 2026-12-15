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


BUILDERS = {"GingerbreadMan": gingerbread_man, "WobblyJelly": wobbly_jelly, "SugarPlumFairy": sugar_plum_fairy, "CottonYeti": cotton_yeti}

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
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "GingerbreadMan": {},
    "WobblyJelly": {},
    "SugarPlumFairy": {},
    "CottonYeti": {"Jaw": "Head"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
