import math

# Créatures de la Ville néon (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le
# lancer (remplacer meadow_animals.py par neon_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ;
# son œuf en briques est dans neon_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Créatures de légende, de légendes urbaines et de l'écran, version néon, et un mécha (liste du 16 déc. avec Alexandre).
# Décor bleu nuit, asphalte bleuté et tubes cyan, magenta, jaune, violet, vert, orange : ni bleu nuit ni asphalte en
# couleur principale ; chacune a sa propre couleur de lumière.


# Noir-violet en gros pixels, yeux et moustaches cyan lumineux, fantômes magenta et cyan sur les bords (écran qui bugue)
GLITCH = dict(
    fur=fur("#2A2340"), furLight=fur("#433A63"), furDark=fur("#17121F"), magenta=flat("#FF3FD0"), glow=flat("#3FF4FF"),
    magentaGlow=flat("#FF3FD0"), cyan=flat("#3FF4FF"),
)
GLITCH_PIXELS = tuple((0.0, 0.4, 3.7) for _ in range(8))  # pixels cachés dans le corps


def glitch_cat():
    # Chat glitch (Secret) : petit chat de ruelle à quatre pattes, noir-violet, fait de gros pixels carrés. Grosse tête
    # cube aux oreilles en escalier (dedans magenta), grands yeux carrés cyan lumineux à pupille fendue, moustaches en
    # barres de pixels cyan, nez magenta. Comme un écran qui bugue, des lignes de balayage décalées dépassent de ses
    # flancs : magenta à sa droite, cyan à sa gauche. Une tranche du corps (Slice) se décale de côté quand il bugue.
    # Queue en zigzag de pixels, bout cyan. Huit pixels (Pix1…8, cyan et magenta) cachés dans le corps : il se
    # téléporte en s'éparpillant en pixels
    m = new("GlitchCat", **GLITCH)  # noqa: F821
    m.box("Body__torso", size=(3.0, 5.2, 2.6), at=(0, 0.4, 3.7), role="fur", chamfer=0.15)
    m.box("Body__belly", size=(2.2, 3.6, 0.4), at=(0, 0.3, 2.42), role="furLight", chamfer=0.1)
    m.box("Body__chest", size=(2.2, 0.4, 1.6), at=(0, -2.25, 3.5), role="furLight", chamfer=0.1)
    # Lignes de balayage sur les flancs : cyan à sa gauche (+X), magenta à sa droite
    for k, (y, z, ln) in enumerate(((-1.0, 4.6, 2.2), (1.2, 3.4, 2.8), (2.0, 4.3, 1.4))):
        m.box(f"BodyGlowA__scan{k}", size=(0.18, ln, 0.35), at=(1.55, y, z), role="glow")
        m.box(f"BodyGlowB__scan{k}", size=(0.18, ln, 0.35), at=(-1.55, y + 0.5, z - 0.3), role="magentaGlow")
    # La tranche qui se décale
    m.box("Slice__band", size=(3.1, 1.3, 2.7), at=(0, 0.6, 3.7), role="furLight", chamfer=0.08)
    m.box("SliceGlowA__edge", size=(0.15, 1.3, 2.7), at=(1.62, 0.6, 3.7), role="glow")
    m.box("SliceGlowB__edge", size=(0.15, 1.3, 2.7), at=(-1.62, 0.6, 3.7), role="magentaGlow")
    # Tête cube
    m.box("Head__skull", size=(4.0, 3.2, 3.4), at=(0, -2.4, 6.2), role="fur", chamfer=0.2)
    m.box("Head__muzzle", size=(1.8, 0.4, 1.1), at=(0, -4.1, 5.55), role="furLight", chamfer=0.08)
    m.box("Head__nose", size=(0.55, 0.2, 0.38), at=(0, -4.36, 5.95), role="magenta")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouth{side}", size=(0.45, 0.15, 0.18), at=(s * 0.25, -4.36, 5.45), role="ink", rot=(0, s * -20, 0))
        # Oreilles en escalier, dedans magenta
        for k, (w, x, z) in enumerate(((1.4, 1.3, 8.2), (1.0, 1.45, 8.9), (0.6, 1.6, 9.5))):
            m.box(f"Head__ear{side}{k}", size=(w, 0.9, 0.75), at=(s * x, -2.2, z), role="fur", chamfer=0.05)
        m.box(f"Head__earIn{side}", size=(0.7, 0.2, 1.0), at=(s * 1.38, -2.7, 8.6), role="magenta")
        # Grands yeux carrés cyan, mats pour que la pupille fendue se lise, reflet blanc du même côté sur les deux
        m.box(f"Head__eye{side}", size=(1.1, 0.3, 1.2), at=(s * 0.95, -4.05, 6.6), role="cyan")
        m.box(f"Head__pupil{side}", size=(0.38, 0.2, 0.85), at=(s * 0.95, -4.24, 6.55), role="ink")
        m.box(f"Head__shine{side}", size=(0.26, 0.15, 0.26), at=(s * 0.95 + 0.33, -4.26, 6.95), role="white")
        # Moustaches en barres de pixels
        for k, z in enumerate((5.95, 5.5)):
            m.box(f"HeadGlowA__whisker{side}{k}", size=(1.3, 0.15, 0.16), at=(s * 2.45, -3.7, z), role="glow")
    # Lignes de balayage de la tête
    for k, (z, y) in enumerate(((7.3, -2.6), (5.4, -2.1))):
        m.box(f"HeadGlowB__scan{k}", size=(0.18, 2.2, 0.35), at=(-2.08, y, z), role="magentaGlow")
    m.box("HeadGlowA__scan", size=(0.18, 2.4, 0.35), at=(2.08, -2.3, 6.8), role="glow")
    # Pattes carrées
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -1.4), ("B", 2.2)):
            m.box(f"Leg{leg}{side}__leg", size=(1.0, 1.0, 2.2), at=(s * 1.0, y, 1.6), role="fur", chamfer=0.1)
            m.box(f"Leg{leg}{side}__paw", size=(1.15, 1.35, 0.6), at=(s * 1.0, y - 0.15, 0.3), role="furLight", chamfer=0.1)
    # Queue en zigzag de pixels, bout cyan
    m.box("Tail__base", size=(0.8, 1.4, 0.8), at=(0, 3.5, 4.6), role="fur", chamfer=0.06)
    m.box("Tail__up", size=(0.8, 0.8, 1.6), at=(0, 4.0, 5.6), role="fur", chamfer=0.06)
    m.box("TailTip__step", size=(0.8, 1.2, 0.8), at=(0, 4.6, 6.4), role="fur", chamfer=0.06)
    m.box("TailTip__up", size=(0.8, 0.8, 1.3), at=(0, 5.0, 7.2), role="furLight", chamfer=0.06)
    m.box("TailTipGlowA__tip", size=(0.85, 0.85, 0.85), at=(0, 5.0, 8.25), role="glow")
    for k, c in enumerate(GLITCH_PIXELS):
        m.box(f"Pix{k + 1}__core", size=(0.3, 0.3, 0.3), at=c, role="furDark")
        m.box(f"Pix{k + 1}GlowA__pixel", size=(0.75, 0.75, 0.75), at=c, role="glow" if k % 2 else "magentaGlow")
    return m


# Vert-gris, ventre clair, débardeur gris, ceinture d'outils brune, lunettes de soudeur, antennes à voyants verts
GREMLIN = dict(
    skin=fur("#6FA06A"), skinLight=fur("#9CC48E"), skinDark=fur("#4C7449"), inner=flat("#E58A9A"), tank=fur("#454B5E"),
    belt=fur("#6B4A34"), metal=flat("#B8BCC8"), metalDark=flat("#6E7383"), lens=flat("#22303A"), rim=flat("#E07A2E"),
    plug=flat("#FFD23A"), copper=flat("#E0904A"), cable=fur("#2B2B33"), glow=flat("#5BFF8A"),
)
GREMLIN_SPARKS = tuple((0.0, -1.0, 6.6) for _ in range(5))  # étincelles cachées derrière la bouche
GREMLIN_ZAPS = ((0.0, 0.0, 7.6), (0.0, 0.0, 7.6))  # éclairs verts cachés dans la tête


def zap(m, piece, c):
    # Petit éclair vert en zigzag (le cœur est caché dedans)
    x, y, z = c
    m.box(f"{piece}__core", size=(0.25, 0.25, 0.25), at=(x, y, z), role="skinDark")
    pts = [(x - 0.3, y, z + 0.9), (x + 0.25, y, z + 0.2), (x - 0.2, y, z - 0.15), (x + 0.3, y, z - 0.9)]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        m.beam(f"{piece}GlowA__bolt{k}", start=a, end=b, role="glow", width=0.3, depth=0.3)


def cable_gremlin():
    # Gremlin des câbles (Secret) : le lutin qui sabote les machines. Petit, trapu, vert-gris, énorme tête, très grandes
    # oreilles pointues (EarL, EarR) prolongées d'antennes à voyant vert (Ear…GlowA), lunettes de soudeur relevées sur
    # le front, gros nez, sourire plein de dents, touffe de poils sur le crâne (Hair, couchée en arrière : elle se
    # hérisse sous la décharge). Débardeur gris, ceinture d'outils (clé, tournevis, sacoche), batterie dans le dos. La main droite (ArmR)
    # tient près de sa bouche la prise jaune d'un câble qu'il mâchouille. Étincelles (Spark1…5) cachées derrière sa
    # bouche, deux éclairs (Zap1, Zap2) cachés dans sa tête
    m = new("CableGremlin", **GREMLIN)  # noqa: F821
    for k, (z, h, a, b, role) in enumerate(((1.6, 0.9, 1.7, 2.15, "skin"), (2.5, 1.3, 2.15, 2.3, "tank"), (3.8, 1.2, 2.3, 2.0, "tank"), (5.0, 0.6, 2.0, 1.5, "skin"))):
        m.prism(f"Body__ball{k}", radius=a, height=h, at=(0, 0, z + h / 2), role=role, sides=8, turn=22.5, taper=b / a)
    m.box("Body__belly", size=(1.9, 0.4, 1.0), at=(0, -1.9, 2.05), role="skinLight", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__strap{side}", size=(0.5, 0.3, 1.2), at=(s * 0.95, -1.95, 4.65), role="tank", chamfer=0.1)
    # Ceinture d'outils : clé, tournevis, sacoche
    m.prism("Body__belt", radius=2.3, height=0.5, at=(0, 0, 2.65), role="belt", sides=8, turn=22.5, taper=1.0)
    m.box("Body__buckle", size=(0.6, 0.2, 0.5), at=(0, -2.18, 2.65), role="metal", chamfer=0.08)
    m.box("Body__pouch", size=(0.9, 0.8, 0.9), at=(-1.75, -1.2, 2.3), role="belt", chamfer=0.2)
    m.beam("Body__wrench", start=(1.75, -1.35, 2.85), end=(2.1, -1.45, 1.4), role="metal", width=0.28, depth=0.18)
    m.box("Body__wrenchHead", size=(0.6, 0.22, 0.45), at=(2.1, -1.45, 1.3), role="metal", chamfer=0.06)
    m.beam("Body__driver", start=(1.2, -1.95, 2.9), end=(1.3, -2.05, 1.9), role="plug", width=0.3, depth=0.3)
    m.beam("Body__driverTip", start=(1.3, -2.05, 1.9), end=(1.33, -2.08, 1.45), role="metal", width=0.12, depth=0.12)
    # Petite batterie volée sanglée dans le dos, son voyant vert
    m.box("Body__battery", size=(1.9, 1.1, 1.9), at=(0, 2.45, 3.7), role="metalDark", chamfer=0.2)
    m.box("Body__batteryCap", size=(0.8, 0.4, 0.4), at=(0, 2.5, 4.8), role="metal", chamfer=0.08)
    m.box("BodyGlowA__batteryLed", size=(0.5, 0.25, 0.5), at=(0, 3.05, 4.1), role="glow", chamfer=0.1)
    # Énorme tête : gros nez, sourire plein de dents, sourcils froncés
    m.box("Head__skull", size=(4.5, 3.8, 3.6), at=(0, 0, 7.4), role="skin", chamfer=1.1)
    m.box("Head__cheeks", size=(3.6, 0.5, 1.3), at=(0, -1.85, 6.75), role="skinLight", chamfer=0.4)
    m.box("Head__nose", size=(1.15, 1.0, 1.0), at=(0, -2.15, 7.45), role="skinDark", chamfer=0.4)
    m.box("Head__mouth", size=(2.5, 0.3, 0.62), at=(0, -2.03, 6.35), role="ink", chamfer=0.14)
    for k, x in enumerate((-0.85, -0.3, 0.3, 0.85)):
        m.box(f"Head__tooth{k}", size=(0.34, 0.2, 0.3), at=(x, -2.17, 6.5), role="white", chamfer=0.05)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.15, 0.4, 0.32), at=(s * 1.05, -1.98, 8.75), role="skinDark", chamfer=0.08, rot=(0, s * 16, 0))
    eyes(m, 1.05, -1.95, 8.05, w=0.85, h=1.0)  # noqa: F821
    # Lunettes de soudeur relevées sur le front : sangle, deux verres cerclés d'orange
    m.box("Head__strap", size=(4.58, 3.88, 0.5), at=(0, 0, 9.0), role="metalDark", chamfer=1.05)
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__rim{side}", radius=0.72, height=0.5, at=(s * 0.85, -2.1, 9.15), role="rim", sides=8, turn=22.5, taper=1.0, rot=(90, 0, 0))
        m.prism(f"Head__lens{side}", radius=0.48, height=0.2, at=(s * 0.85, -2.38, 9.15), role="lens", sides=8, turn=22.5, taper=1.0, rot=(90, 0, 0))
    m.box("Head__bridge", size=(0.5, 0.3, 0.25), at=(0, -2.25, 9.15), role="metalDark")
    # Touffe de poils couchée en arrière
    for k, (x, ln) in enumerate(((-0.5, 1.4), (0.0, 1.7), (0.5, 1.3))):
        m.beam(f"Hair__tuft{k}", start=(x, 0.2, 9.1), end=(x * 1.3, 0.2 + ln, 9.55), role="skinDark", width=0.4, depth=0.4, taper=0.3)
    # Oreilles immenses en pointe, prolongées d'antennes à voyant vert
    for side, s in (("L", 1), ("R", -1)):
        ear = f"Ear{side}"
        m.beam(f"{ear}__ear", start=(s * 2.0, 0.1, 8.0), end=(s * 4.75, 0.35, 9.45), role="skin", width=1.4, depth=0.6, taper=0.25, chamfer=0.2)
        m.beam(f"{ear}__inner", start=(s * 2.2, -0.2, 7.95), end=(s * 4.2, 0.05, 9.1), role="inner", width=0.8, depth=0.2, taper=0.3)
        m.beam(f"{ear}__antenna", start=(s * 4.6, 0.35, 9.35), end=(s * 4.95, 0.35, 10.9), role="metal", width=0.16, depth=0.16)
        m.box(f"{ear}GlowA__led", size=(0.55, 0.55, 0.55), at=(s * 4.97, 0.35, 11.05), role="glow", chamfer=0.2)
    # Bras maigres, grandes mains à trois doigts
    m.beam("ArmL__upper", start=(1.55, -0.2, 5.1), end=(2.55, -0.7, 3.6), role="skin", width=0.75, depth=0.75, chamfer=0.2)
    m.beam("ArmL__fore", start=(2.55, -0.7, 3.6), end=(2.6, -1.4, 2.6), role="skin", width=0.7, depth=0.7, chamfer=0.2)
    m.box("ArmL__hand", size=(0.95, 0.95, 0.85), at=(2.6, -1.5, 2.35), role="skinLight", chamfer=0.3)
    # Main droite près de la bouche, la prise jaune du câble entre les dents, le câble qui pend
    m.beam("ArmR__upper", start=(-1.55, -0.2, 5.1), end=(-2.65, -1.1, 4.3), role="skin", width=0.75, depth=0.75, chamfer=0.2)
    m.beam("ArmR__fore", start=(-2.65, -1.1, 4.3), end=(-1.75, -2.25, 5.75), role="skin", width=0.7, depth=0.7, chamfer=0.2)
    m.box("ArmR__hand", size=(0.9, 0.9, 0.85), at=(-1.6, -2.4, 5.95), role="skinLight", chamfer=0.3)
    m.box("ArmR__plug", size=(1.0, 0.55, 0.55), at=(-0.85, -2.55, 6.3), role="plug", chamfer=0.12)
    for k, dz in enumerate((-0.12, 0.12)):
        m.box(f"ArmR__prong{k}", size=(0.4, 0.12, 0.1), at=(-0.2, -2.55, 6.3 + dz), role="copper")
    m.beam("ArmR__cable", start=(-1.6, -2.45, 5.6), end=(-2.2, -2.2, 3.4), role="cable", width=0.3, depth=0.3)
    m.beam("ArmR__cable2", start=(-2.2, -2.2, 3.4), end=(-2.5, -1.6, 2.2), role="cable", width=0.3, depth=0.3)
    m.box("ArmR__cableEnd", size=(0.5, 0.5, 0.45), at=(-2.5, -1.6, 2.05), role="copper", chamfer=0.12)
    # Courtes pattes, grands pieds plats à trois orteils
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(0.95, 0.95, 1.4), at=(s * 1.0, 0.0, 1.35), role="skin", chamfer=0.28)
        m.box(f"LegF{side}__foot", size=(1.35, 2.1, 0.72), at=(s * 1.05, -0.55, 0.36), role="skinDark", chamfer=0.22)
        for k, dx in enumerate((-0.4, 0, 0.4)):
            m.box(f"LegF{side}__toe{k}", size=(0.32, 0.4, 0.32), at=(s * 1.05 + dx, -1.7, 0.18), role="skinLight", chamfer=0.08)
    for k, c in enumerate(GREMLIN_SPARKS):
        m.box(f"Spark{k + 1}__core", size=(0.2, 0.2, 0.2), at=c, role="skinDark")
        m.box(f"Spark{k + 1}GlowA__spark", size=(0.42, 0.42, 0.42), at=c, role="glow", chamfer=0.08, rot=(45, 0, 45))
    for k, c in enumerate(GREMLIN_ZAPS):
        zap(m, f"Zap{k + 1}", c)
    return m


# Fourrure gris-violet, collerette duveteuse lilas, gros yeux rouges lumineux, ailes-enseignes noires aux tubes magenta
MOTH = dict(
    fur=fur("#6B5E86"), furLight=fur("#8E80AA"), furDark=fur("#4A3F63"), fluff=fur("#D9CCEF"), frame=fur("#1B1726"),
    claw=flat("#2A2433"), glow=flat("#FF2E4A"), red=flat("#E8203C"), magenta=flat("#FF3FD0"), sign=flat("#E040B8"), bulb=flat("#FFE98A"), metal=flat("#9EA3B0"),
)
MOTH_BULB = (0.0, 0.3, 3.6)  # l'ampoule, cachée dans le corps


def moth_wing(m, side, s):
    # Aile-enseigne : deux lobes en cadre noir (des panneaux plats, inclinés), un tube néon magenta qui en suit le bord ;
    # dedans, un œil rond et des points magenta mats (tout en néon, l'aile devenait une tache rose la nuit)
    w, g = f"Wing{side}", f"Wing{side}GlowA"
    for lobe, (rx, rz, ang, length, h) in (("upper", (0.9, 6.4, 25, 5.8, 3.8)), ("lower", (0.9, 4.6, -35, 4.0, 2.8))):
        c, sn = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        cx, cz = rx + c * length / 2, rz + sn * length / 2
        rot = (0, -s * ang, 0)

        def at(u, v, cx=cx, cz=cz, c=c, sn=sn):
            return (s * (cx + u * c - v * sn), 2.0, cz + u * sn + v * c)

        m.box(f"{w}__{lobe}", size=(length, 0.35, h), at=at(0, 0), role="frame", chamfer=0.6, rot=rot)
        iu, iv = length / 2 - 0.35, h / 2 - 0.35
        m.box(f"{g}__{lobe}Top", size=(length - 0.7, 0.5, 0.24), at=at(0, iv), role="magenta", rot=rot)
        m.box(f"{g}__{lobe}Bottom", size=(length - 0.7, 0.5, 0.24), at=at(0, -iv), role="magenta", rot=rot)
        m.box(f"{g}__{lobe}Tip", size=(0.24, 0.5, h - 0.7), at=at(iu, 0), role="magenta", rot=rot)
        if lobe == "upper":
            for k in range(8):
                t = math.radians(k * 45)
                m.box(f"{w}__eye{k}", size=(0.4, 0.5, 0.4), at=at(0.9 + 0.7 * math.cos(t), 0.1 + 0.7 * math.sin(t)), role="sign", rot=rot)
            for k, (u, v) in enumerate(((-1.3, 0.8), (-1.6, -0.8), (2.1, -0.9))):
                m.box(f"{w}__dot{k}", size=(0.4, 0.5, 0.4), at=at(u, v), role="sign", rot=rot)
        else:
            m.box(f"{w}__dot3", size=(0.45, 0.5, 0.45), at=at(0.6, 0), role="sign", rot=rot)


def neon_mothman():
    # Homme-papillon des enseignes (Divin) : la créature de légende qui hante la nuit, attirée par la lumière, en
    # mignon-mystérieux. Petit, trapu, fourrure gris-violet, grosse collerette duveteuse lilas, très gros yeux ronds rouges
    # lumineux cerclés de noir, antennes plumeuses, petits bras griffus, courtes pattes. Ses grandes ailes (WingL, WingR)
    # sont des enseignes : deux lobes en cadre noir remplis de tubes magenta (veines, un œil, des points). Une ampoule
    # néon (Bulb) cachée dans le corps descend du ciel au bout de son fil : il s'envole et tourne autour
    m = new("NeonMothman", **MOTH)  # noqa: F821
    for k, (z, h, a, b) in enumerate(((1.5, 1.1, 1.6, 2.2), (2.6, 1.8, 2.2, 2.3), (4.4, 1.2, 2.3, 1.8))):
        m.prism(f"Body__ball{k}", radius=a, height=h, at=(0, 0, z + h / 2), role="fur", sides=8, turn=22.5, taper=b / a)
    m.box("Body__belly", size=(2.0, 0.4, 2.2), at=(0, -2.05, 3.2), role="furLight", chamfer=0.3)
    m.box("Body__tuft", size=(1.4, 1.3, 1.2), at=(0, 2.55, 2.3), role="fluff", chamfer=0.45)  # bout de l'abdomen, duveteux
    for k, z in enumerate((2.3, 3.3, 4.3)):
        m.box(f"Body__stripe{k}", size=(3.0, 0.4, 0.35), at=(0, 2.1, z), role="furDark", chamfer=0.1)
    # Collerette duveteuse
    m.prism("Body__ruff", radius=2.55, height=1.1, at=(0, -0.1, 5.6), role="fluff", sides=8, turn=22.5, taper=0.8)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Body__tuft{k}", size=(0.9, 0.9, 0.8), at=(math.cos(a) * 2.35, math.sin(a) * 2.35 - 0.1, 5.35), role="fluff", chamfer=0.3)
    # Tête : grosse boule, yeux rouges cerclés de noir, petite bouche
    m.box("Head__skull", size=(3.6, 3.0, 3.0), at=(0, -0.2, 7.5), role="fur", chamfer=1.0)
    m.box("Head__brow", size=(3.0, 0.5, 0.6), at=(0, -1.55, 8.7), role="furDark", chamfer=0.2)
    m.box("Head__mouth", size=(0.5, 0.2, 0.16), at=(0, -1.62, 6.75), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__rim{side}", radius=1.05, height=0.3, at=(s * 0.95, -1.6, 7.6), role="ink", sides=8, turn=22.5, rot=(90, 0, 0))
        m.prism(f"Head__eye{side}", radius=0.85, height=0.35, at=(s * 0.95, -1.75, 7.6), role="red", sides=8, turn=22.5, rot=(90, 0, 0))
        m.box(f"HeadGlowA__core{side}", size=(0.45, 0.2, 0.45), at=(s * 0.95, -1.95, 7.6), role="glow")
        # Antennes plumeuses
        base, tip = (s * 0.6, -0.6, 8.85), (s * 1.7, -1.0, 11.2)
        m.beam(f"Head__antenna{side}", start=base, end=tip, role="furLight", width=0.25, depth=0.25)
        for k in range(4):
            t = 0.3 + 0.18 * k
            c = tuple(base[i] + (tip[i] - base[i]) * t for i in range(3))
            m.beam(f"Head__barb{side}{k}", start=(c[0] - 0.45, c[1], c[2] - 0.15), end=(c[0] + 0.45, c[1], c[2] - 0.15), role="fluff", width=0.18, depth=0.18)
    # Petits bras griffus
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 1.8, -0.5, 4.9), end=(s * 2.4, -1.3, 3.7), role="fur", width=0.75, depth=0.75, chamfer=0.25)
        m.box(f"Arm{side}__hand", size=(0.8, 0.8, 0.7), at=(s * 2.45, -1.45, 3.45), role="furLight", chamfer=0.25)
        for k, dx in enumerate((-0.22, 0.22)):
            m.box(f"Arm{side}__claw{k}", size=(0.16, 0.35, 0.16), at=(s * 2.45 + dx, -1.9, 3.2), role="claw")
        moth_wing(m, side, s)
    # Courtes pattes, pieds sombres
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(0.8, 0.8, 1.6), at=(s * 0.9, 0, 1.2), role="furDark", chamfer=0.2)
        m.box(f"LegF{side}__foot", size=(1.0, 1.5, 0.55), at=(s * 0.9, -0.35, 0.28), role="frame", chamfer=0.18)
    # L'ampoule au bout de son fil, cachée dans le corps
    x, y, z = MOTH_BULB
    m.box("Bulb__base", size=(0.9, 0.9, 0.7), at=(x, y, z + 0.95), role="metal", chamfer=0.15)
    m.beam("Bulb__wire", start=(x, y, z + 1.25), end=(x, y, z + 5.0), role="frame", width=0.15, depth=0.15)
    m.box("BulbGlowA__glass", size=(1.4, 1.4, 1.6), at=(x, y, z), role="bulb", chamfer=0.6)
    return m


# Hologramme magenta à lignes de balayage, visage-écran, bras robotiques chromés aux coudes néon, borne-projecteur chromée
GENIE = dict(
    skin=fur("#E254B0"), scan=flat("#FF9BE0"), chrome=fur("#B8BCC8"), chromeDark=fur("#6E7383"), panel=fur("#23202E"),
    screen=flat("#1A1030"), face=flat("#FFE3F7"), glow=flat("#B66CFF"), cable=fur("#2B2B33"), gold=flat("#FFC83A"),
    coin=flat("#FFD94A"), cloud=fur("#9A6CD8"), cloudDark=fur("#6A44A8"),
)
GENIE_COINS = tuple((0.0, -1.4, 8.0) for _ in range(7))  # jetons cachés dans le torse
GENIE_CLOUD = (0.0, -1.2, 8.4)  # le nuage, caché dans le torse
GENIE_TAIL = [(0, 0, 2.4), (0.75, -0.5, 3.2), (0.55, -1.1, 4.1), (-0.45, -1.35, 4.9), (-0.35, -1.3, 5.6), (0, -1.3, 6.3)]


def sign_genie():
    # Génie d'enseigne (Divin) : un génie-hologramme qui sort d'une petite borne-projecteur chromée posée au sol (écran,
    # aérations, anneau d'émission néon violet sur le dessus, câble et prise derrière). Pas de jambes : son bas est une
    # queue de données en tube néon violet, gainée de deux câbles, qui monte en serpentant de l'anneau jusqu'à sa taille,
    # où le corps apparaît en lignes de balayage. Corps magenta, épaulettes et col chromés. Tête
    # en écran : cadre chromé, visage en pixels clairs (sourcils froncés, sourire en coin), oreilles-ailerons chromées au
    # bout néon, chignon de données néon noué de chrome. Gros bras robotiques croisés (ArmL, ArmR) : chrome, coudes et
    # poignets néon. Cachés dans le torse : un nuage de pixels (Cloud) et sept jetons d'arcade (Coin1…7) qu'il fait
    # pleuvoir en claquant des doigts
    m = new("SignGenie", **GENIE)  # noqa: F821
    # La borne (Body) : socle, caisson, écran, aérations, anneau d'émission ; câble et prise derrière
    m.prism("Body__plinth", radius=1.55, height=0.45, at=(0, 0, 0.23), role="chromeDark", sides=6, taper=0.95)
    m.box("Body__case", size=(2.5, 2.5, 1.7), at=(0, 0, 1.3), role="chrome", chamfer=0.3)
    m.box("Body__screen", size=(1.6, 0.12, 0.9), at=(0, -1.27, 1.35), role="screen")
    for k, x in enumerate((-0.45, 0.0, 0.45)):
        m.box(f"BodyGlowA__px{k}", size=(0.25, 0.14, 0.25 + 0.15 * (k % 2)), at=(x, -1.32, 1.3), role="glow")
    for side, sx in (("L", 1), ("R", -1)):
        for k, z in enumerate((1.0, 1.35, 1.7)):
            m.box(f"Body__vent{side}{k}", size=(0.12, 1.5, 0.16), at=(sx * 1.27, 0, z), role="panel")
    m.prism("Body__top", radius=1.2, height=0.35, at=(0, 0, 2.32), role="panel", sides=8, turn=22.5)
    for k in range(8):
        ang = math.radians(k * 45 + 22.5)
        m.box(f"BodyGlowA__ring{k}", size=(0.42, 0.42, 0.22), at=(math.cos(ang) * 0.95, math.sin(ang) * 0.95, 2.55), role="glow", rot=(0, 0, k * 45 + 22.5))
    m.beam("Body__cable", start=(0, 1.2, 0.7), end=(0, 3.2, 0.3), role="cable", width=0.3, depth=0.3)
    m.box("Body__plug", size=(0.6, 0.55, 0.5), at=(0, 3.35, 0.3), role="chrome", chamfer=0.12)
    # La queue de données : un tube néon qui s'épaissit en serpentant, un nœud à chaque coude, gainé de deux câbles
    for k, (a, b) in enumerate(zip(GENIE_TAIL, GENIE_TAIL[1:])):
        w = 0.45 + 0.2 * k
        m.beam(f"BodyGlowA__tail{k}", start=a, end=b, role="glow", width=w, depth=w, chamfer=w * 0.3)
        for n, dx in enumerate((-1, 1)):
            off = dx * (w * 0.5 + 0.05)
            m.beam(f"Body__wire{k}{n}", start=(a[0] + off, a[1], a[2]), end=(b[0] + off, b[1], b[2]), role="cable", width=0.18, depth=0.18)
    for k, pt in enumerate(GENIE_TAIL[1:-1]):
        w = 0.6 + 0.2 * k
        m.box(f"BodyGlowA__knot{k}", size=(w, w, w), at=pt, role="glow", chamfer=w * 0.4)
    # Torse : la taille apparaît en lignes de balayage, la poitrine est large ; épaulettes et col chromés
    for k in range(4):
        m.prism(f"Torso__waist{k}", radius=1.3 + 0.07 * k, height=0.34, at=(0, -1.3, 6.25 + 0.3 * k), role="scan" if k % 2 == 0 else "skin", sides=8, turn=22.5)
    m.prism("Torso__chest", radius=1.75, height=2.4, at=(0, -1.3, 8.3), role="skin", sides=8, turn=22.5, taper=1.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Torso__shoulder{side}", size=(1.7, 2.3, 1.35), at=(s * 2.0, -1.3, 9.2), role="chrome", chamfer=0.45)
        m.box(f"Torso__shoulderRim{side}", size=(1.75, 2.35, 0.2), at=(s * 2.0, -1.3, 8.6), role="chromeDark", chamfer=0.08)
    m.prism("Torso__collar", radius=1.0, height=0.45, at=(0, -1.35, 9.55), role="chromeDark", sides=8, turn=22.5)
    # Tête en écran : cadre chromé, écran sombre, visage en pixels clairs ; oreilles-ailerons, chignon de données
    m.box("Head__neck", size=(1.3, 1.3, 0.7), at=(0, -1.35, 9.8), role="chrome", chamfer=0.2)
    m.box("Head__case", size=(3.0, 2.6, 2.7), at=(0, -1.4, 11.15), role="chrome", chamfer=0.55)
    m.box("Head__screen", size=(2.5, 0.12, 2.1), at=(0, -2.73, 11.15), role="screen")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(0.5, 0.1, 0.6), at=(s * 0.62, -2.8, 11.35), role="face")
        m.box(f"Head__brow{side}", size=(0.75, 0.1, 0.2), at=(s * 0.6, -2.8, 11.95), role="face", rot=(0, s * -16, 0))
        m.beam(f"Head__fin{side}", start=(s * 1.45, -1.2, 11.2), end=(s * 2.4, -0.9, 12.0), role="chrome", width=0.85, depth=0.35, taper=0.25)
        m.box(f"HeadGlowA__finTip{side}", size=(0.28, 0.3, 0.28), at=(s * 2.42, -0.9, 12.05), role="glow")
    m.box("Head__smile", size=(1.0, 0.1, 0.2), at=(0.1, -2.8, 10.55), role="face")
    m.box("Head__smileEnd", size=(0.22, 0.1, 0.42), at=(0.6, -2.8, 10.75), role="face")
    m.prism("Head__band", radius=0.55, height=0.4, at=(0, -1.2, 12.6), role="chromeDark", sides=8, turn=22.5)
    m.beam("HeadGlowA__topknot", start=(0, -1.2, 12.75), end=(0, -0.6, 13.6), role="glow", width=0.7, depth=0.7, taper=0.6, chamfer=0.2)
    m.beam("HeadGlowA__topknotTip", start=(0, -0.6, 13.6), end=(0, 0.3, 13.85), role="glow", width=0.45, depth=0.45, taper=0.5)
    # Gros bras robotiques croisés : chrome, coudes et poignets néon, mains sombres
    for side, s, z in (("L", 1, 7.75), ("R", -1, 8.25)):
        elbow = (s * 2.3, -2.5, z)
        m.beam(f"Arm{side}__upper", start=(s * 2.2, -1.3, 9.0), end=elbow, role="chrome", width=1.05, depth=1.05, chamfer=0.3)
        m.box(f"Arm{side}GlowA__elbow", size=(0.8, 0.8, 0.8), at=elbow, role="glow", chamfer=0.3)
        m.beam(f"Arm{side}__fore", start=elbow, end=(-s * 1.0, -3.05, z + 0.2), role="chrome", width=0.95, depth=0.95, chamfer=0.28)
        m.box(f"Arm{side}GlowA__cuff", size=(0.3, 1.05, 1.05), at=(s * 1.4, -2.75, z + 0.05), role="glow", chamfer=0.1)
        m.box(f"Arm{side}__hand", size=(0.9, 0.9, 0.9), at=(-s * 1.2, -3.0, z + 0.2), role="chromeDark", chamfer=0.25)
    # Nuage de pixels et jetons d'arcade cachés
    x, y, z = GENIE_CLOUD
    cells = [(-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (0, 2), (-3, 0), (3, 0), (-2, 1), (2, 1)]
    for k, (cx, cz) in enumerate(cells):
        role = "cloudDark" if (cx + cz) % 2 else "cloud"
        m.box(f"Cloud__px{k}", size=(0.75, 0.9, 0.75), at=(x + cx * 0.7, y, z + cz * 0.7 - 0.35), role=role, chamfer=0.08)
    for k, (cx, cz) in enumerate(((-1, 1), (1, 0), (2, 1))):
        m.box(f"CloudGlowA__px{k}", size=(0.5, 1.0, 0.5), at=(x + cx * 0.7, y, z + cz * 0.7 - 0.35), role="glow")
    for k, c in enumerate(GENIE_COINS):
        m.box(f"Coin{k + 1}__core", size=(0.45, 0.16, 0.45), at=c, role="gold")
        m.box(f"Coin{k + 1}__coin", size=(1.2, 0.3, 1.2), at=c, role="coin", chamfer=0.42)  # pas en Neon : NEON teint le violet
    return m


# Fourrure bleu électrique (pas bleu nuit), éclairs néon cyan, plaques d'acier sur l'échine, griffes et crocs blancs
RAIJU = dict(
    fur=fur("#2F5BD8"), furDark=fur("#1F3A9A"), furLight=fur("#6FA3FF"), belly=fur("#BFD9FF"), metal=fur("#B8BCC8"),
    metalDark=fur("#6E7383"), claw=flat("#F2F6FF"), eye=flat("#FFE14A"), maw=flat("#3A1022"), glow=flat("#3FD8FF"),
    post=fur("#3A3F52"), cap=flat("#22252E"),
)
RAIJU_HIDE = (0.0, -1.6, 6.2)  # le cœur du poitrail, où dorment la foudre, les lampadaires et les arcs
RAIJU_LAMPS = (0.9, 0.0, -0.9)  # écart des trois lampadaires cachés
RAIJU_BOLT = (0.0, 0.7, 6.2)  # centre de la foudre couchée dans le corps
RAIJU_LAMP_FOOT = -2.8  # pied des lampadaires couchés dans le corps


def zigzag(m, name, pts, width, role="glow", depth=None, shrink=1.0):
    # Un éclair : des tronçons qui se suivent, un nœud à chaque coude
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        w = width * shrink ** k
        m.beam(f"{name}{k}", start=a, end=b, role=role, width=w, depth=depth or w, chamfer=w * 0.2)
        if k:
            m.box(f"{name}Knot{k}", size=(w, w, w), at=a, role=role, chamfer=w * 0.3)


def raiju_paw(m, leg, x, y):
    m.box(f"{leg}__paw", size=(1.5, 1.7, 0.8), at=(x, y, 0.42), role="furDark", chamfer=0.25)
    for k in (-1, 0, 1):
        m.beam(f"{leg}__claw{k + 1}", start=(x + k * 0.45, y - 0.7, 0.45), end=(x + k * 0.5, y - 1.35, 0.08), role="claw", width=0.26, depth=0.26, taper=0.2)


def raiju_leg(m, side, s):
    f, b = f"LegF{side}", f"LegB{side}"
    m.beam(f"{f}__upper", start=(s * 1.75, -2.3, 6.4), end=(s * 1.85, -2.6, 3.0), role="fur", width=1.5, depth=1.9, taper=0.8, chamfer=0.4)
    m.beam(f"{f}__shin", start=(s * 1.85, -2.6, 3.4), end=(s * 1.85, -2.85, 0.75), role="furDark", width=1.15, depth=1.25, taper=0.9, chamfer=0.3)
    raiju_paw(m, f, s * 1.85, -3.0)
    m.beam(f"{b}__thigh", start=(s * 1.6, 3.3, 6.6), end=(s * 1.75, 2.6, 3.9), role="fur", width=1.8, depth=2.6, taper=0.65, chamfer=0.5)
    m.beam(f"{b}__shank", start=(s * 1.75, 2.5, 4.3), end=(s * 1.75, 4.0, 2.4), role="fur", width=1.3, depth=1.5, taper=0.75, chamfer=0.35)
    m.beam(f"{b}__hock", start=(s * 1.75, 4.0, 2.7), end=(s * 1.75, 3.5, 0.75), role="furDark", width=1.1, depth=1.2, taper=0.95, chamfer=0.3)
    raiju_paw(m, b, s * 1.75, 3.2)


def raiju():
    # Raijū (Oméga) : le premier féroce de la Ville néon, un loup d'éclairs cybernétique. Grand, sec, nerveux ; fourrure
    # bleu électrique, ventre clair ; éclairs néon cyan en zigzag sur les flancs, en crête du front au garrot et en
    # queue ; plaques d'acier qui crépitent le long de l'échine ; yeux jaunes perçants sous des arcades froncées, crocs et
    # griffes blancs. Cachés dans le poitrail : la foudre qui tombe sur lui (Bolt), trois petits lampadaires (Lamp1…3),
    # leurs ampoules (Bulb1…3) et les arcs qu'il y projette (Arc1…3)
    m = new("Raiju", **RAIJU)  # noqa: F821
    m.box("Body__chest", size=(4.2, 4.6, 4.4), at=(0, -1.8, 6.4), role="fur", chamfer=1.0)
    m.box("Body__waist", size=(3.2, 3.6, 3.2), at=(0, 1.0, 6.7), role="furDark", chamfer=0.8)
    m.box("Body__hips", size=(3.6, 3.2, 3.6), at=(0, 3.3, 6.5), role="fur", chamfer=0.9)
    m.box("Body__belly", size=(2.6, 3.4, 0.6), at=(0, -1.4, 4.3), role="belly", chamfer=0.25)
    m.box("Body__ruff", size=(3.0, 0.6, 2.4), at=(0, -4.05, 6.0), role="furLight", chamfer=0.3)
    for k, y in enumerate((-3.0, -1.6, -0.2, 1.2, 2.6, 3.8)):
        m.box(f"Body__plate{k}", size=(1.6, 1.1, 0.6), at=(0, y, 8.6), role="metal" if k % 2 == 0 else "metalDark", chamfer=0.15)
        if k < 5:
            m.box(f"BodyGlowA__spine{k}", size=(0.5, 0.4, 0.4), at=(0, y + 0.7, 8.7), role="glow")
    for side, s in (("L", 1), ("R", -1)):
        zigzag(m, f"BodyGlowA__flank{side}", [(s * 2.02, -3.4, 7.6), (s * 2.02, -2.4, 6.6), (s * 2.02, -1.6, 7.2), (s * 2.02, -0.6, 5.8)], 0.32)
        zigzag(m, f"BodyGlowA__haunch{side}", [(s * 1.72, 2.2, 7.6), (s * 1.72, 3.1, 6.6), (s * 1.72, 4.0, 7.1)], 0.3)
        raiju_leg(m, side, s)
    # Encolure et tête : crâne long, museau fin, arcades froncées, crocs
    m.beam("Head__neck", start=(0, -3.4, 7.4), end=(0, -5.4, 8.8), role="fur", width=2.6, depth=2.8, taper=0.9, chamfer=0.7)
    hy, hz = -6.2, 9.2
    m.box("Head__skull", size=(2.9, 2.6, 2.5), at=(0, hy, hz), role="fur", chamfer=0.6)
    m.beam("Head__muzzle", start=(0, hy - 1.0, hz - 0.3), end=(0, hy - 3.4, hz - 0.6), role="fur", width=1.8, depth=1.4, taper=0.8, chamfer=0.3)
    m.beam("Head__bridge", start=(0, hy - 1.0, hz + 0.45), end=(0, hy - 3.2, hz - 0.1), role="furLight", width=0.9, depth=0.5, taper=0.8, chamfer=0.15)
    m.box("Head__nose", size=(0.8, 0.5, 0.55), at=(0, hy - 3.45, hz - 0.42), role="cap", chamfer=0.15)
    m.box("Head__maw", size=(1.2, 2.0, 0.3), at=(0, hy - 2.2, hz - 1.0), role="maw")
    m.box("Jaw__main", size=(1.4, 2.6, 0.55), at=(0, hy - 2.2, hz - 1.4), role="furDark", chamfer=0.2, rot=(12, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__fang{side}", radius=0.24, height=0.8, at=(s * 0.5, hy - 3.05, hz - 1.15), role="claw", sides=4, taper=0.1, rot=(180, 0, 0))
        m.prism(f"Jaw__fang{side}", radius=0.2, height=0.55, at=(s * 0.42, hy - 3.0, hz - 1.4), role="claw", sides=4, taper=0.1)
        m.box(f"Head__eye{side}", size=(0.75, 0.3, 0.42), at=(s * 0.85, hy - 1.28, hz + 0.32), role="eye", rot=(0, -s * 22, s * 12))
        m.box(f"Head__pupil{side}", size=(0.2, 0.1, 0.36), at=(s * 0.78, hy - 1.46, hz + 0.32), role="cap", rot=(0, -s * 22, s * 12))
        m.box(f"Head__brow{side}", size=(1.1, 0.6, 0.35), at=(s * 0.85, hy - 1.2, hz + 0.72), role="furDark", chamfer=0.1, rot=(0, -s * 24, s * 16))
        m.beam(f"Ear{side}__main", start=(s * 0.95, hy + 0.3, hz + 1.0), end=(s * 1.6, hy + 1.0, hz + 3.2), role="fur", width=1.0, depth=0.7, taper=0.15, chamfer=0.15)
        m.beam(f"Ear{side}GlowA__inner", start=(s * 0.97, hy - 0.05, hz + 1.25), end=(s * 1.5, hy + 0.65, hz + 2.75), role="glow", width=0.42, depth=0.3, taper=0.2)
    # Crête d'éclairs, du front au garrot
    zigzag(m, "HeadGlowA__crest", [(0, hy - 0.5, hz + 1.2), (0, hy + 0.3, hz + 2.4), (0, hy + 0.9, hz + 1.6), (0, hy + 1.8, hz + 2.8), (0, -3.9, 9.3)], 0.5, shrink=0.92)
    zigzag(m, "BodyGlowA__crest", [(0, -3.7, 8.7), (0, -3.0, 9.9), (0, -2.4, 9.0)], 0.42)
    # Queue : un moignon de fourrure, puis un grand éclair qui se dresse
    m.beam("Tail__root", start=(0, 4.8, 7.2), end=(0, 6.2, 8.0), role="fur", width=1.3, depth=1.3, taper=0.9, chamfer=0.35)
    zigzag(m, "TailGlowA__bolt", [(0, 6.0, 7.9), (0, 7.6, 9.6), (0, 6.9, 10.1), (0, 8.6, 12.2), (0, 7.8, 12.5), (0, 9.4, 14.4)], 0.95, depth=0.5, shrink=0.82)
    # Cachés dans le poitrail : la foudre, trois lampadaires, leurs ampoules, trois arcs
    x, y, z = RAIJU_HIDE
    # La foudre est couchée le long du corps ; elle se redresse au-dessus de lui
    bx, by, bz = RAIJU_BOLT
    m.box("Bolt__core", size=(0.3, 0.3, 0.3), at=RAIJU_BOLT, role="glow")
    zigzag(m, "BoltGlowA__bolt", [(bx + (0.3, -0.5, 0.45, -0.4, 0.35, -0.2)[k], by - 3.8 + 1.52 * k, bz) for k in range(6)], 0.5, shrink=0.88)
    for n, dx in enumerate(RAIJU_LAMPS):
        lamp = f"Lamp{n + 1}"
        # Le lampadaire est couché dans le corps, le pied vers l'avant : il se redresse en sortant du sol
        m.box(f"{lamp}__base", size=(0.8, 0.3, 0.8), at=(dx, RAIJU_LAMP_FOOT, 6.0), role="post", chamfer=0.1)
        m.beam(f"{lamp}__post", start=(dx, RAIJU_LAMP_FOOT, 6.0), end=(dx, RAIJU_LAMP_FOOT + 5.5, 6.0), role="post", width=0.32, depth=0.32)
        m.beam(f"{lamp}__arm", start=(dx, RAIJU_LAMP_FOOT + 5.4, 6.0), end=(dx, RAIJU_LAMP_FOOT + 5.75, 6.75), role="post", width=0.26, depth=0.26)
        m.box(f"{lamp}__cap", size=(0.9, 0.3, 0.9), at=(dx, RAIJU_LAMP_FOOT + 5.85, 6.85), role="cap", chamfer=0.1)
        m.box(f"Bulb{n + 1}__core", size=(0.2, 0.2, 0.2), at=(dx, y, 6.0), role="glow")
        m.box(f"Bulb{n + 1}GlowA__glass", size=(0.7, 0.7, 0.55), at=(dx, y, 6.0), role="glow", chamfer=0.18)
        m.box(f"Arc{n + 1}__core", size=(0.2, 0.2, 0.2), at=(x, y, z), role="glow")
        zigzag(m, f"Arc{n + 1}GlowA__arc", [(x + (0, 0.4, -0.35, 0.3, -0.4, 0.3, 0)[k], y - 3.0 + k, z + (0, 0.2, -0.1, 0.15, -0.2, 0.1, 0)[k]) for k in range(7)], 0.34)
    return m


# Taureau brun en armure de borne d'arcade violette : écran-labyrinthe, joystick et boutons, cornes en tubes néon orange
MINO = dict(
    fur=fur("#6B3B2A"), furDark=fur("#47261C"), muzzle=fur("#B98E72"), hump=fur("#3A1F17"), cab=fur("#3A2466"),
    cabLight=fur("#5B3A9A"), chrome=fur("#B8BCC8"), chromeDark=fur("#6E7383"), screen=flat("#120A22"), glow=flat("#FF8A1F"),
    eye=flat("#E8203C"), stick=flat("#FF3A3A"), btnC=flat("#3FF4FF"), btnY=flat("#FFE14A"), btnM=flat("#FF3FD0"),
    steam=fur("#E8EEF5"),
)
MINO_HIDE = (0.0, 0.2, 10.4)  # le cœur du torse, où dorment le labyrinthe et la vapeur
# Murs du labyrinthe (x0, y0, x1, y1), sur une dalle de 4 × 4
MINO_MAZE = [(-1.9, -1.9, 1.9, -1.9), (-1.9, 1.9, 1.9, 1.9), (-1.9, -1.9, -1.9, 0.9), (1.9, -0.9, 1.9, 1.9), (-1.0, -1.0, 1.0, -1.0),
             (-1.0, -1.0, -1.0, 1.0), (0.0, 0.0, 1.0, 0.0), (1.0, -1.0, 1.0, 0.0), (0.0, 0.0, 0.0, 1.9), (-1.0, 1.0, -0.4, 1.0)]
# Le même labyrinthe en petit sur l'écran du poitrail (x, z) : murs en néon, un point jaune
MINO_SCREEN = [(-1.4, 10.0, 1.4, 10.0), (-1.4, 12.0, 1.4, 12.0), (-1.4, 10.0, -1.4, 11.4), (1.4, 10.6, 1.4, 12.0), (-0.7, 10.6, 0.7, 10.6),
               (-0.7, 10.6, -0.7, 11.4), (0.0, 11.0, 0.7, 11.0), (0.7, 10.6, 0.7, 11.0), (0.0, 11.0, 0.0, 12.0)]


class Shifted:
    # Le même modèle, décalé : pour monter un groupe de pièces d'un bloc
    def __init__(self, m, by):
        self.m, self.by = m, by

    def _moved(self, o):
        for k in ("at", "start", "end"):
            if k in o:
                o[k] = tuple(p + d for p, d in zip(o[k], self.by))
        return o

    def box(self, name, **o):
        self.m.box(name, **self._moved(o))

    def beam(self, name, **o):
        self.m.beam(name, **self._moved(o))

    def prism(self, name, **o):
        self.m.prism(name, **self._moved(o))


def mino_bar(m, name, a, b, plane, at, role="glow", thick=0.16):
    # Un mur de labyrinthe, droit, entre deux points du plan (l'écran : x, z ; le sol : x, y)
    (x0, v0), (x1, v1) = a, b
    sx, sv = abs(x1 - x0) + thick, abs(v1 - v0) + thick
    cx, cv = (x0 + x1) / 2, (v0 + v1) / 2
    if plane == "screen":
        m.box(name, size=(sx, 0.12, sv), at=(cx, at, cv), role=role)
    else:
        m.box(name, size=(sx, sv, 0.12), at=(MINO_HIDE[0] + cx, MINO_HIDE[1] + cv, at), role=role)


def minotaur():
    # Minotaure de l'arcade (Oméga) : un taureau massif debout, en armure de borne d'arcade. Fourrure brune, bosse sombre
    # sur la nuque, gros museau clair et anneau chromé, yeux rouges sous des sourcils froncés. Le poitrail est la façade
    # d'une borne violette : fronton au néon orange, écran où brille un labyrinthe, tableau de commande avec joystick
    # rouge et trois boutons ; épaulettes en flancs de borne bordés de néon, brassards de borne. Cornes en tubes néon
    # orange sur des bases chromées, sabots chromés fendus, queue à touffe. Cachés dans le torse : la dalle du labyrinthe
    # qui s'allume sous ses sabots (Maze) et deux bouffées de vapeur (Steam1, Steam2)
    m = new("ArcadeMinotaur", **MINO)  # noqa: F821
    m.box("Body__waist", size=(4.4, 3.2, 2.2), at=(0, 0.3, 7.4), role="furDark", chamfer=0.5)
    m.box("Body__belt", size=(4.6, 3.4, 0.6), at=(0, 0.3, 7.9), role="chromeDark", chamfer=0.15)
    m.box("Body__buckle", size=(1.0, 0.3, 0.8), at=(0, -1.45, 7.9), role="chrome", chamfer=0.1)
    m.box("Body__chest", size=(6.0, 4.0, 4.4), at=(0, 0.2, 10.4), role="fur", chamfer=1.2)
    m.box("Body__hump", size=(4.0, 3.0, 2.4), at=(0, 1.2, 12.6), role="hump", chamfer=0.9)
    # Façade de borne : caisson, écran au labyrinthe, fronton, tableau de commande
    m.box("Body__cab", size=(4.4, 0.8, 4.0), at=(0, -1.95, 10.6), role="cab", chamfer=0.3)
    m.box("Body__screen", size=(3.3, 0.2, 2.4), at=(0, -2.38, 11.0), role="screen")
    for k, (x0, z0, x1, z1) in enumerate(MINO_SCREEN):
        mino_bar(m, f"Body__wall{k}", (x0, z0), (x1, z1), "screen", -2.5)  # mat : en Neon, l'écran devient une tache la nuit
    m.box("Body__dot", size=(0.28, 0.12, 0.28), at=(-0.35, -2.5, 11.5), role="btnY")
    m.box("Body__marquee", size=(4.6, 1.0, 0.8), at=(0, -1.75, 12.75), role="cabLight", chamfer=0.15)
    m.box("BodyGlowA__marquee", size=(3.6, 0.2, 0.4), at=(0, -2.3, 12.75), role="glow")
    m.box("Body__panel", size=(4.4, 1.4, 0.5), at=(0, -2.5, 8.95), role="cabLight", chamfer=0.1)
    m.beam("Body__stick", start=(-1.0, -2.7, 9.15), end=(-1.0, -2.7, 9.85), role="screen", width=0.16, depth=0.16)
    m.box("Body__ball", size=(0.45, 0.45, 0.45), at=(-1.0, -2.7, 9.95), role="stick", chamfer=0.18)
    for k, role in enumerate(("btnC", "btnY", "btnM")):
        m.box(f"Body__button{k}", size=(0.38, 0.38, 0.16), at=(0.3 + 0.5 * k, -2.7, 9.25), role=role, chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        for k, z in enumerate((9.4, 11.8)):
            m.box(f"BodyGlowA__side{side}{k}", size=(0.15, 3.0, 0.25), at=(s * 3.0, 0.2, z), role="glow")
    # Bras énormes : épaulette en flanc de borne, brassard, gros poing
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__pad", size=(2.4, 3.0, 1.6), at=(s * 3.6, 0.2, 12.0), role="cab", chamfer=0.4)
        m.box(f"{arm}GlowA__edge", size=(2.3, 0.16, 0.2), at=(s * 3.6, -1.32, 12.1), role="glow")
        m.beam(f"{arm}__upper", start=(s * 3.5, 0.2, 11.4), end=(s * 3.9, -0.2, 8.9), role="fur", width=1.8, depth=1.8, chamfer=0.5)
        m.beam(f"{arm}__fore", start=(s * 3.9, -0.2, 9.2), end=(s * 4.0, -0.9, 6.9), role="fur", width=1.6, depth=1.6, chamfer=0.45)
        m.box(f"{arm}__bracer", size=(1.85, 1.85, 1.1), at=(s * 3.95, -0.6, 7.9), role="cab", chamfer=0.3)
        m.box(f"{arm}GlowA__band", size=(1.9, 1.9, 0.18), at=(s * 3.95, -0.6, 8.3), role="glow")
        m.box(f"{arm}__fist", size=(1.7, 1.7, 1.5), at=(s * 4.0, -1.0, 6.4), role="furDark", chamfer=0.45)
    # Tête de taureau : museau clair, anneau, yeux rouges, oreilles, cornes en néon orange
    m.box("Head__neck", size=(2.6, 2.6, 2.4), at=(0, -0.5, 13.4), role="fur", chamfer=0.5)
    body, m = m, Shifted(m, (0, 0.4, 1.3))  # la tête monte au-dessus de la borne
    m.box("Head__skull", size=(3.2, 3.0, 2.8), at=(0, -1.4, 14.2), role="fur", chamfer=0.8)
    m.box("Head__tuft", size=(2.2, 1.0, 0.9), at=(0, -2.5, 15.2), role="hump", chamfer=0.3)
    m.box("Head__muzzle", size=(2.6, 1.8, 1.7), at=(0, -3.2, 13.5), role="muzzle", chamfer=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.38, 0.15, 0.3), at=(s * 0.55, -4.1, 13.75), role="screen")
        m.box(f"Head__ring{side}", size=(0.16, 0.16, 0.7), at=(s * 0.4, -4.15, 12.95), role="chrome")
        m.box(f"Head__eye{side}", size=(0.6, 0.2, 0.42), at=(s * 0.95, -2.88, 14.4), role="eye", rot=(0, -s * 18, s * 12))
        m.box(f"Head__brow{side}", size=(1.0, 0.5, 0.35), at=(s * 0.95, -2.8, 14.85), role="hump", chamfer=0.1, rot=(0, -s * 18, s * 20))
        m.beam(f"Head__ear{side}", start=(s * 1.5, -1.2, 14.3), end=(s * 2.5, -1.0, 14.0), role="fur", width=0.9, depth=0.5, taper=0.4)
        m.box(f"Head__hornBase{side}", size=(0.9, 0.9, 0.9), at=(s * 1.55, -1.4, 15.2), role="chrome", chamfer=0.2)
        zigzag(m, f"HeadGlowA__horn{side}", [(s * 1.8, -1.4, 15.3), (s * 3.2, -1.3, 15.6), (s * 3.7, -1.6, 16.8), (s * 3.4, -2.0, 17.7)], 0.62, shrink=0.72)
    m.box("Head__ringBottom", size=(0.96, 0.16, 0.16), at=(0, -4.15, 12.6), role="chrome")
    m = body
    # Jambes de taureau, sabots chromés fendus
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}"
        m.beam(f"{leg}__thigh", start=(s * 1.4, 0.3, 7.4), end=(s * 1.6, -0.6, 4.0), role="fur", width=2.1, depth=2.4, chamfer=0.6)
        m.beam(f"{leg}__shin", start=(s * 1.6, -0.6, 4.4), end=(s * 1.6, 0.4, 1.0), role="furDark", width=1.6, depth=1.6, chamfer=0.4)
        m.box(f"{leg}__hoof", size=(1.7, 2.0, 1.0), at=(s * 1.6, 0.0, 0.5), role="chrome", chamfer=0.25)
        m.box(f"{leg}__split", size=(0.14, 0.9, 0.8), at=(s * 1.6, -0.62, 0.5), role="screen")
    # Queue à touffe
    m.beam("Tail__rope", start=(0, 1.9, 7.6), end=(0, 5.5, 5.4), role="furDark", width=0.45, depth=0.45)
    m.box("Tail__tuft", size=(1.0, 1.1, 1.3), at=(0, 5.85, 5.1), role="hump", chamfer=0.35)
    # Cachés dans le torse : la dalle du labyrinthe et deux bouffées de vapeur
    x, y, z = MINO_HIDE
    m.box("Maze__floor", size=(4.0, 4.0, 0.1), at=(x, y, z - 0.08), role="screen")
    for k, (x0, y0, x1, y1) in enumerate(MINO_MAZE):
        mino_bar(m, f"MazeGlowA__wall{k}", (x0, y0), (x1, y1), "floor", z, thick=0.2)
    for n in (1, 2):
        for k, (dx, dz, r) in enumerate(((0, 0, 0.55), (0.45, 0.3, 0.4), (-0.4, 0.25, 0.35))):
            m.box(f"Steam{n}__puff{k}", size=(r * 2, r * 2, r * 2), at=(x + dx, y - 0.4, z + dz + (n - 1) * 0.3), role="steam", chamfer=r * 0.45)
    return m


# Lion de chrome et d'or, coiffe à rayures noir et or, visage-écran ; un seul néon : le jaune
SPHINX = dict(
    chrome=fur("#C9CDD6"), chromeDark=fur("#80869A"), gold=fur("#E2B33C"), black=fur("#1C1B24"), screen=flat("#0D0C14"),
    eye=flat("#FFE14A"), glow=flat("#FFD21F"), check=flat("#3DFF6A"), claw=flat("#FFF3C4"),
)
SPHINX_HIDE = (0.0, 0.9, 5.9)  # le cœur du corps, où dorment les carrés de lumière
SPHINX_SCREEN = (0.0, -5.9, 8.6)  # l'énigme et la coche, rangées dans la tête derrière l'écran
# L'énigme et la bonne réponse, en pixels
SPHINX_QUIZ = [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."]
SPHINX_CHECK = ["......#", ".....#.", "#...#..", ".#.#...", "..#...."]


def pixels(m, name, rows, at, role, size=0.24):
    # Un dessin en pixels sur un plan vertical face à l'avant, centré en at
    x0, y, z0 = at
    w, h = len(rows[0]), len(rows)
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            if ch == "#":
                m.box(f"{name}{r}{c}", size=(size, 0.1, size), at=(x0 + (c - (w - 1) / 2) * size * 1.08, y, z0 + ((h - 1) / 2 - r) * size * 1.08), role=role)


def sphinx_leg(m, side, s):
    f, b = f"LegF{side}", f"LegB{side}"

    def paw(leg, x, y):
        m.box(f"{leg}__paw", size=(1.6, 1.9, 0.8), at=(x, y, 0.42), role="chrome", chamfer=0.28)
        for k in (-1, 0, 1):
            m.beam(f"{leg}__claw{k + 1}", start=(x + k * 0.5, y - 0.8, 0.45), end=(x + k * 0.55, y - 1.4, 0.08), role="gold", width=0.28, depth=0.28, taper=0.25)

    m.beam(f"{f}__upper", start=(s * 1.55, -2.6, 5.6), end=(s * 1.65, -2.9, 2.6), role="chrome", width=1.6, depth=2.0, taper=0.85, chamfer=0.4)
    m.beam(f"{f}__shin", start=(s * 1.65, -2.9, 3.0), end=(s * 1.65, -3.1, 0.75), role="chromeDark", width=1.25, depth=1.35, taper=0.92, chamfer=0.3)
    m.box(f"{f}__band", size=(1.45, 1.55, 0.4), at=(s * 1.65, -2.95, 2.6), role="gold", chamfer=0.1)
    paw(f, s * 1.65, -3.2)
    m.beam(f"{b}__thigh", start=(s * 1.5, 3.4, 5.8), end=(s * 1.6, 2.8, 3.4), role="chrome", width=1.9, depth=2.7, taper=0.65, chamfer=0.5)
    m.beam(f"{b}__shank", start=(s * 1.6, 2.7, 3.8), end=(s * 1.6, 4.0, 2.2), role="chrome", width=1.35, depth=1.6, taper=0.75, chamfer=0.35)
    m.beam(f"{b}__hock", start=(s * 1.6, 4.0, 2.5), end=(s * 1.6, 3.6, 0.75), role="chromeDark", width=1.15, depth=1.25, taper=0.95, chamfer=0.3)
    m.box(f"{b}__band", size=(1.3, 1.4, 0.36), at=(s * 1.6, 3.85, 2.0), role="gold", chamfer=0.1)
    paw(b, s * 1.6, 3.4)


def screen_sphinx():
    # Sphinx-écran (Cosmique) : un grand lion de chrome, coiffé d'un némès à rayures noir et or, au visage remplacé par
    # un écran encadré d'or où s'affichent deux yeux et une bouche en pixels jaunes. Large pectoral d'or, uræus au néon
    # sur le front, bracelets d'or, ailes repliées sur le dos en panneaux noirs à circuits d'or. Rangés derrière
    # l'écran : l'énigme « ? » (Quiz) et la coche verte (Check) ; dans le corps, six carrés de lumière (Sq1…Sq6)
    m = new("ScreenSphinx", **SPHINX)  # noqa: F821
    m.box("Body__chest", size=(3.8, 4.2, 3.6), at=(0, -2.2, 5.6), role="chrome", chamfer=1.0)
    m.box("Body__waist", size=(3.0, 3.4, 3.0), at=(0, 0.9, 5.9), role="chromeDark", chamfer=0.8)
    m.box("Body__hips", size=(3.4, 3.2, 3.4), at=(0, 3.3, 5.7), role="chrome", chamfer=0.9)
    m.box("Body__belly", size=(2.4, 3.4, 0.4), at=(0, -1.0, 3.95), role="black", chamfer=0.12)
    m.box("Body__ridge", size=(0.6, 7.2, 0.4), at=(0, 0.6, 7.55), role="gold", chamfer=0.12)
    # Pectoral d'or à rayures noires, un filet de néon en haut
    m.box("Body__collar", size=(3.6, 0.6, 2.8), at=(0, -4.35, 6.1), role="gold", chamfer=0.2)
    for k in range(3):
        m.box(f"Body__collarStripe{k}", size=(3.5, 0.15, 0.22), at=(0, -4.7, 5.2 + 0.75 * k), role="black")
    m.box("BodyGlowA__collar", size=(3.3, 0.12, 0.14), at=(0, -4.72, 7.35), role="glow")
    for side, s in (("L", 1), ("R", -1)):
        # Circuits d'or sur les flancs, terminés par un point de néon
        for k, (y, z, long) in enumerate(((-2.4, 6.4, 2.2), (-1.0, 5.4, 2.6), (2.6, 6.2, 2.0))):
            m.box(f"Body__trace{side}{k}", size=(0.1, long, 0.16), at=(s * (1.93 if y < 0 else 1.73), y, z), role="gold")
            m.box(f"BodyGlowA__node{side}{k}", size=(0.14, 0.26, 0.26), at=(s * (1.95 if y < 0 else 1.75), y + long / 2, z), role="glow")
        sphinx_leg(m, side, s)
    # Ailes repliées : deux panneaux noirs debout sur le dos, circuits d'or, plumes en escalier
    for side, s in (("L", 1), ("R", -1)):
        w = f"Wing{side}"
        m.box(f"{w}__panel", size=(0.3, 4.6, 2.6), at=(s * 1.42, 0.3, 8.35), role="black", chamfer=0.08)
        for k, z in enumerate((8.0, 8.7, 9.4)):
            m.box(f"{w}__trace{k}", size=(0.08, 3.4 - 0.6 * k, 0.14), at=(s * 1.59, 0.3 + 0.3 * k, z - 0.35), role="gold")
        for k in range(5):
            m.box(f"{w}__feather{k}", size=(0.32, 0.92, 0.45 + 0.12 * k), at=(s * 1.42, -1.6 + 0.92 * k, 9.75 + 0.06 * k + 0.06 * k * k), role="gold", chamfer=0.06)
        m.box(f"{w}GlowA__node", size=(0.12, 0.3, 0.3), at=(s * 1.61, -1.4, 7.65), role="glow")
    # Encolure et tête-écran
    m.beam("Head__neck", start=(0, -3.4, 7.0), end=(0, -4.6, 8.2), role="chrome", width=2.4, depth=2.4, chamfer=0.6)
    m.box("Head__skull", size=(3.0, 2.6, 2.6), at=(0, -5.2, 8.6), role="chrome", chamfer=0.4)
    m.box("Head__frame", size=(2.7, 0.3, 2.4), at=(0, -6.5, 8.6), role="gold", chamfer=0.08)
    m.box("Head__screen", size=(2.3, 0.15, 2.0), at=(0, -6.68, 8.6), role="screen")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(0.5, 0.1, 0.5), at=(s * 0.55, -6.78, 8.95), role="eye")
    m.box("Head__mouth", size=(1.0, 0.1, 0.2), at=(0, -6.78, 8.05), role="eye")
    # Némès : calotte à rayures, bandeau, uræus, deux pans qui tombent sur le pectoral
    m.box("Head__nemes", size=(3.6, 3.0, 0.7), at=(0, -5.0, 10.15), role="gold", chamfer=0.2)
    for k in range(5):
        m.box(f"Head__stripe{k}", size=(3.62, 0.26, 0.72), at=(0, -6.15 + 0.58 * k, 10.15), role="black")
    m.box("Head__brow", size=(3.2, 0.4, 0.4), at=(0, -6.45, 9.95), role="gold", chamfer=0.1)
    m.beam("Head__cobra", start=(0, -6.7, 9.95), end=(0, -6.85, 10.75), role="gold", width=0.36, depth=0.36, taper=0.7)
    m.box("HeadGlowA__cobra", size=(0.3, 0.12, 0.3), at=(0, -6.98, 10.55), role="glow")
    for side, s in (("L", 1), ("R", -1)):
        top, bottom = (s * 1.75, -5.6, 10.0), (s * 1.9, -5.9, 6.7)
        m.beam(f"Head__lappet{side}", start=top, end=bottom, role="gold", width=1.0, depth=0.5, chamfer=0.1)
        for k, u in enumerate((0.22, 0.47, 0.72)):
            m.box(f"Head__lapStripe{side}{k}", size=(1.02, 0.52, 0.26), at=tuple(a + (b - a) * u for a, b in zip(top, bottom)), role="black")
        m.beam(f"HeadGlowA__lapEdge{side}", start=(s * 2.25, -5.86, 9.9), end=(s * 2.4, -6.16, 6.8), role="glow", width=0.12, depth=0.12)
    # Queue : une tige de chrome qui remonte, une touffe d'or
    m.beam("Tail__a", start=(0, 4.9, 6.6), end=(0, 6.4, 5.6), role="chrome", width=0.5, depth=0.5)
    m.beam("TailTip__b", start=(0, 6.4, 5.6), end=(0, 7.3, 6.6), role="chrome", width=0.45, depth=0.45)
    m.box("TailTip__tuft", size=(0.9, 1.0, 1.1), at=(0, 7.45, 6.95), role="gold", chamfer=0.3)
    # Rangés derrière l'écran : l'énigme et la bonne réponse
    x, y, z = SPHINX_SCREEN
    for piece, rows, role in (("Quiz", SPHINX_QUIZ, "glow"), ("Check", SPHINX_CHECK, "check")):
        m.box(f"{piece}__panel", size=(2.2, 0.12, 1.9), at=(x, y, z), role="screen")
        pixels(m, f"{piece}GlowA__px" if role == "glow" else f"{piece}__px", rows, (x, y - 0.1, z), role)
    # Dans le corps : six carrés de lumière
    for n in range(1, 7):
        m.box(f"Sq{n}__core", size=(0.2, 0.2, 0.2), at=SPHINX_HIDE, role="glow")
        m.box(f"Sq{n}GlowA__box", size=(0.6, 0.6, 0.6), at=SPHINX_HIDE, role="glow", chamfer=0.08)
    return m


# Robot de combat massif, plaques noires et chrome ; un seul néon : le rouge du roi
MECHA = dict(
    armor=fur("#24232B"), armorLight=fur("#3A3945"), chrome=fur("#BFC3CD"), chromeDark=fur("#747A88"), joint=fur("#15151A"),
    glow=flat("#FF2238"), sign=flat("#E8203C"), warn=flat("#FFC21F"),
)
MECHA_BARREL = (-4.9, 0.0, 4.3)  # le canon du bras droit, où dorment la boule d'énergie et le rayon
MECHA_RAY = 6  # tronçons du rayon
MECHA_RAY_LONG = 2.4


def mecha_leg(m, side, s):
    leg = f"LegF{side}"
    m.beam(f"{leg}__thigh", start=(s * 1.9, 0.2, 6.9), end=(s * 2.1, -0.2, 4.0), role="armor", width=2.3, depth=2.7, chamfer=0.45)
    m.box(f"{leg}__plate", size=(0.4, 2.0, 2.2), at=(s * 3.2, 0.0, 5.4), role="chrome", chamfer=0.12)
    m.box(f"{leg}__knee", size=(1.9, 1.2, 1.4), at=(s * 2.1, -1.5, 3.9), role="chrome", chamfer=0.3)
    m.beam(f"{leg}__shin", start=(s * 2.1, -0.2, 4.3), end=(s * 2.2, 0.3, 1.2), role="armor", width=2.7, depth=3.0, chamfer=0.5)
    m.box(f"{leg}GlowA__strip", size=(0.5, 0.12, 1.3), at=(s * 2.15, -1.38, 2.8), role="glow")
    m.box(f"{leg}__ankle", size=(1.6, 1.6, 0.8), at=(s * 2.2, 0.2, 1.3), role="joint", chamfer=0.2)
    m.box(f"{leg}__foot", size=(3.0, 4.4, 1.0), at=(s * 2.2, -0.6, 0.5), role="armor", chamfer=0.3)
    m.box(f"{leg}__toe", size=(2.6, 1.2, 0.8), at=(s * 2.2, -3.2, 0.42), role="chrome", chamfer=0.22)
    m.box(f"{leg}__warn", size=(2.62, 0.3, 0.2), at=(s * 2.2, -3.7, 0.62), role="warn")
    m.box(f"{leg}__heel", size=(2.4, 0.9, 1.2), at=(s * 2.2, 1.95, 0.6), role="chrome", chamfer=0.22)


def giant_mecha():
    # Mécha géant (Cosmique), le roi de la Ville néon : un robot de combat massif, plaques noires et chrome. Grosses
    # jambes aux pieds larges, bassin bas, torse en coffre avec un cœur-réacteur rouge, tête étroite au V de visière
    # néon rouge et aux antennes couchées vers l'arrière, épaulières géantes portant chacune une enseigne lumineuse
    # (chevrons rouges dans un cadre de néon). Bras gauche au gros poing, bras droit terminé par un canon. Sac dorsal à
    # deux tuyères. Rangés dans le canon : la boule d'énergie en trois tailles (Orb1…3) et le rayon en six tronçons
    # (Ray1…6) ; dans les tuyères, deux flammes (JetL, JetR)
    m = new("GiantMecha", **MECHA)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        mecha_leg(m, side, s)
    m.box("Body__pelvis", size=(4.4, 3.0, 1.8), at=(0, 0.2, 6.6), role="joint", chamfer=0.3)
    m.box("Body__skirt", size=(2.4, 0.4, 1.8), at=(0, -1.45, 6.1), role="chrome", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__skirt{side}", size=(0.4, 2.6, 1.8), at=(s * 2.4, 0.2, 6.3), role="armor", chamfer=0.12)
    m.box("Body__abs", size=(3.6, 2.8, 1.8), at=(0, 0.1, 8.2), role="joint", chamfer=0.3)
    for k in range(3):
        m.box(f"Body__absPlate{k}", size=(2.4, 0.3, 0.42), at=(0, -1.38, 7.65 + 0.5 * k), role="chrome", chamfer=0.08)
    m.box("Body__chest", size=(6.6, 4.2, 3.4), at=(0, 0.2, 10.5), role="armor", chamfer=0.8)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__pec{side}", size=(2.6, 0.5, 1.8), at=(s * 1.5, -1.95, 11.0), role="chrome", chamfer=0.3)
    m.box("Body__coreRing", size=(1.4, 0.3, 1.4), at=(0, -2.0, 9.8), role="chromeDark", chamfer=0.2)
    m.box("BodyGlowA__core", size=(0.8, 0.2, 0.8), at=(0, -2.18, 9.8), role="glow")
    m.box("Body__collar", size=(3.6, 3.0, 0.8), at=(0, 0.4, 12.4), role="chromeDark", chamfer=0.2)
    # Sac dorsal, deux tuyères, deux ailerons
    m.box("Body__pack", size=(4.2, 2.2, 3.6), at=(0, 3.3, 10.4), role="armorLight", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Body__nozzle{side}", radius=0.78, height=1.6, at=(s * 1.3, 4.1, 8.2), role="chrome", sides=8)
        m.prism(f"BodyGlowA__nozzle{side}", radius=0.46, height=0.12, at=(s * 1.3, 4.1, 7.38), role="glow", sides=8)
        m.box(f"Body__fin{side}", size=(0.3, 1.6, 2.4), at=(s * 1.6, 4.6, 11.8), role="chrome", chamfer=0.08)
    # Tête : casque étroit, visière en V, antennes couchées, crête
    m.box("Head__neck", size=(1.6, 1.6, 0.8), at=(0, 0.0, 12.9), role="joint", chamfer=0.2)
    m.box("Head__helm", size=(2.6, 2.8, 2.2), at=(0, -0.2, 14.0), role="armor", chamfer=0.4)
    m.box("Head__face", size=(2.0, 0.4, 1.0), at=(0, -1.55, 13.45), role="chrome", chamfer=0.15)
    m.box("Head__visorBack", size=(2.2, 0.3, 0.7), at=(0, -1.52, 14.25), role="joint", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"HeadGlowA__visor{side}", start=(s * 0.12, -1.7, 14.05), end=(s * 1.0, -1.7, 14.45), role="glow", width=0.3, depth=0.18)
        # Antennes couchées vers l'arrière, sur les côtés du casque
        m.beam(f"Head__antenna{side}", start=(s * 1.3, -0.6, 14.5), end=(s * 1.75, 1.7, 15.5), role="chrome", width=0.3, depth=0.5, taper=0.35)
        m.box(f"Head__vent{side}", size=(0.3, 1.2, 0.8), at=(s * 1.32, -0.4, 13.7), role="chromeDark", chamfer=0.06)
    m.beam("Head__crest", start=(0, -1.2, 15.05), end=(0, 1.1, 15.35), role="chrome", width=0.4, depth=0.9, chamfer=0.1)
    # Bras : épaulière géante à enseigne, bras de chrome, avant-bras blindé ; gros poing à gauche, canon à droite
    for side, s in (("L", 1), ("R", -1)):
        a = f"Arm{side}"
        m.box(f"{a}__pauldron", size=(3.0, 3.6, 2.4), at=(s * 4.6, 0.2, 11.9), role="armor", chamfer=0.5)
        m.box(f"{a}__sign", size=(0.2, 2.6, 1.4), at=(s * 6.15, 0.2, 11.9), role="joint")
        for k in range(3):
            y0, zc, x = -0.75 + 0.6 * k, 11.9, s * 6.28
            m.beam(f"{a}__chev{k}a", start=(x, y0 + 0.35, zc + 0.4), end=(x, y0, zc), role="sign", width=0.12, depth=0.16)
            m.beam(f"{a}__chev{k}b", start=(x, y0, zc), end=(x, y0 + 0.35, zc - 0.4), role="sign", width=0.12, depth=0.16)
        for k, (y, z, size) in enumerate(((0.2, 12.65, (0.14, 2.7, 0.14)), (0.2, 11.15, (0.14, 2.7, 0.14)), (-1.15, 11.9, (0.14, 0.14, 1.6)), (1.55, 11.9, (0.14, 0.14, 1.6)))):
            m.box(f"{a}GlowA__frame{k}", size=size, at=(s * 6.3, y, z), role="glow")
        m.beam(f"{a}__upper", start=(s * 4.6, 0.2, 10.9), end=(s * 4.8, 0.2, 8.4), role="chrome", width=1.6, depth=1.6, chamfer=0.3)
        m.box(f"{a}__elbow", size=(1.8, 1.8, 1.2), at=(s * 4.8, 0.2, 8.3), role="joint", chamfer=0.3)
        m.beam(f"{a}__fore", start=(s * 4.8, 0.2, 8.2), end=(s * 4.9, 0.0, 5.6), role="armor", width=2.4, depth=2.6, chamfer=0.4)
        m.box(f"{a}GlowA__strip", size=(0.12, 0.5, 1.5), at=(s * 6.12, 0.1, 6.9), role="glow")
    m.box("ArmL__fist", size=(2.2, 2.2, 2.0), at=(4.9, -0.1, 4.6), role="chromeDark", chamfer=0.4)
    m.box("ArmL__knuckles", size=(2.2, 0.5, 0.6), at=(4.9, -1.25, 4.9), role="chrome", chamfer=0.15)
    bx, by, bz = MECHA_BARREL
    m.prism("ArmR__barrel", radius=0.8, height=2.8, at=MECHA_BARREL, role="chromeDark", sides=8)
    m.prism("ArmR__muzzle", radius=0.95, height=0.4, at=(bx, by, bz - 1.3), role="chrome", sides=8)
    m.prism("ArmRGlowA__muzzle", radius=0.55, height=0.1, at=(bx, by, bz - 1.52), role="glow", sides=8)
    m.box("ArmR__housing", size=(0.6, 1.6, 2.0), at=(bx - 0.95, by, bz + 0.7), role="armorLight", chamfer=0.12)
    # Rangés dans le canon : la boule d'énergie en trois tailles, le rayon en tronçons ; dans les tuyères, les flammes
    for n, r in enumerate((0.3, 0.5, 0.7)):
        m.box(f"Orb{n + 1}__core", size=(0.15, 0.15, 0.15), at=MECHA_BARREL, role="glow")
        m.prism(f"Orb{n + 1}GlowA__ball", radius=r, height=r * 2, at=MECHA_BARREL, role="glow", sides=8)
    for n in range(MECHA_RAY):
        m.box(f"Ray{n + 1}__core", size=(0.15, 0.15, 0.15), at=MECHA_BARREL, role="glow")
        m.prism(f"Ray{n + 1}GlowA__beam", radius=0.68, height=MECHA_RAY_LONG, at=MECHA_BARREL, role="glow", sides=8)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jet{side}__core", size=(0.15, 0.15, 0.15), at=(s * 1.3, 4.1, 8.2), role="glow")
        m.beam(f"Jet{side}GlowA__flame", start=(s * 1.3, 4.1, 8.85), end=(s * 1.3, 4.1, 7.5), role="glow", width=0.9, depth=0.9, taper=0.3)
    return m


BUILDERS = {"GlitchCat": glitch_cat, "CableGremlin": cable_gremlin, "NeonMothman": neon_mothman, "SignGenie": sign_genie, "Raiju": raiju, "ArcadeMinotaur": minotaur, "ScreenSphinx": screen_sphinx, "GiantMecha": giant_mecha}

PIVOTS = {
    "ScreenSphinx": {
        "Body": (0, 0.9, 5.9), "Head": (0, -3.6, 7.2), "LegFL": (1.55, -2.6, 5.4), "LegFR": (-1.55, -2.6, 5.4),
        "LegBL": (1.5, 3.4, 5.6), "LegBR": (-1.5, 3.4, 5.6), "Tail": (0, 4.9, 6.6), "TailTip": (0, 6.4, 5.6),
        "WingL": (1.42, 0.3, 7.1), "WingR": (-1.42, 0.3, 7.1), "Quiz": SPHINX_SCREEN, "Check": SPHINX_SCREEN,
        **{f"Sq{n}": SPHINX_HIDE for n in range(1, 7)},
    },
    "GiantMecha": {
        "Body": (0, 0.2, 6.6), "Head": (0, 0.0, 12.6), "ArmL": (4.2, 0.2, 11.2), "ArmR": (-4.2, 0.2, 11.2),
        "LegFL": (1.9, 0.2, 6.6), "LegFR": (-1.9, 0.2, 6.6), "JetL": (1.3, 4.1, 8.2), "JetR": (-1.3, 4.1, 8.2),
        **{f"Orb{n}": MECHA_BARREL for n in (1, 2, 3)}, **{f"Ray{n + 1}": MECHA_BARREL for n in range(MECHA_RAY)},
    },
    "Raiju": {
        "Body": (0, 1.0, 6.4), "Head": (0, -3.6, 7.6), "Jaw": (0, -7.2, 8.0), "EarL": (0.95, -5.9, 10.2), "EarR": (-0.95, -5.9, 10.2),
        "LegFL": (1.75, -2.3, 6.2), "LegFR": (-1.75, -2.3, 6.2), "LegBL": (1.6, 3.3, 6.4), "LegBR": (-1.6, 3.3, 6.4), "Tail": (0, 4.8, 7.2),
        "Bolt": RAIJU_BOLT, **{f"Arc{n + 1}": RAIJU_HIDE for n in range(3)},
        **{f"Lamp{n + 1}": (dx, RAIJU_LAMP_FOOT, 6.0) for n, dx in enumerate(RAIJU_LAMPS)},
        **{f"Bulb{n + 1}": (dx, RAIJU_HIDE[1], 6.0) for n, dx in enumerate(RAIJU_LAMPS)},
    },
    "ArcadeMinotaur": {
        "Body": (0, 0.2, 7.6), "Head": (0, -0.5, 12.6), "ArmL": (3.4, 0.2, 11.6), "ArmR": (-3.4, 0.2, 11.6),
        "LegFL": (1.4, 0.3, 7.2), "LegFR": (-1.4, 0.3, 7.2), "Tail": (0, 1.9, 7.6),
        "Maze": MINO_HIDE, "Steam1": (0, -0.2, 10.4), "Steam2": (0, -0.2, 10.7),
    },
    "NeonMothman": {
        "Body": (0, 0, 2.0), "Head": (0, -0.2, 6.2), "ArmL": (1.8, -0.5, 4.9), "ArmR": (-1.8, -0.5, 4.9),
        "WingL": (0.9, 2.0, 5.5), "WingR": (-0.9, 2.0, 5.5), "LegFL": (0.9, 0, 2.0), "LegFR": (-0.9, 0, 2.0), "Bulb": MOTH_BULB,
    },
    "SignGenie": {
        "Body": (0, 0.2, 0.5), "Torso": (0, -1.3, 6.3), "Head": (0, -1.4, 9.7), "ArmL": (2.2, -1.3, 9.0), "ArmR": (-2.2, -1.3, 9.0),
        "Cloud": GENIE_CLOUD, **{f"Coin{k + 1}": p for k, p in enumerate(GENIE_COINS)},
    },
    "GlitchCat": {
        "Body": (0, 0.4, 3.0), "Slice": (0, 0.6, 3.7), "Head": (0, -1.9, 5.2), "Tail": (0, 2.9, 4.6), "TailTip": (0, 4.3, 6.2),
        "LegFL": (1.0, -1.4, 2.6), "LegFR": (-1.0, -1.4, 2.6), "LegBL": (1.0, 2.2, 2.6), "LegBR": (-1.0, 2.2, 2.6),
        **{f"Pix{k + 1}": p for k, p in enumerate(GLITCH_PIXELS)},
    },
    "CableGremlin": {
        "Body": (0, 0, 1.8), "Head": (0, 0, 5.7), "Hair": (0, 0.2, 9.1), "EarL": (2.0, 0.1, 8.0), "EarR": (-2.0, 0.1, 8.0),
        "ArmL": (2.0, -0.2, 5.0), "ArmR": (-2.0, -0.2, 5.0), "LegFL": (1.0, 0.0, 2.0), "LegFR": (-1.0, 0.0, 2.0),
        **{f"Spark{k + 1}": p for k, p in enumerate(GREMLIN_SPARKS)},
        **{f"Zap{k + 1}": p for k, p in enumerate(GREMLIN_ZAPS)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "ScreenSphinx": {"Quiz": "Head", "Check": "Head", "TailTip": "Tail"},
    "GiantMecha": {**{f"Orb{n}": "ArmR" for n in (1, 2, 3)}, **{f"Ray{n + 1}": "ArmR" for n in range(MECHA_RAY)}},
    "Raiju": {"Jaw": "Head", "EarL": "Head", "EarR": "Head"},
    "ArcadeMinotaur": {},
    "NeonMothman": {},
    "SignGenie": {"Head": "Torso", "ArmL": "Torso", "ArmR": "Torso"},
    "GlitchCat": {"TailTip": "Tail"},
    "CableGremlin": {"Hair": "Head", "EarL": "Head", "EarR": "Head"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {"CableGremlin": "#22D03A", "SignGenie": "#6A1FE0", "ArcadeMinotaur": "#F26B00"}
