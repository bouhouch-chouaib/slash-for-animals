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


BUILDERS = {"GlitchCat": glitch_cat, "CableGremlin": cable_gremlin}

PIVOTS = {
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
    "GlitchCat": {"TailTip": "Tail"},
    "CableGremlin": {"Hair": "Head", "EarL": "Head", "EarR": "Head"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {"CableGremlin": "#22D03A"}
