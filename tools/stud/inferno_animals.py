import math

# Créatures de l'Enfer (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par inferno_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans inferno_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Gardiens des Enfers de la mythologie grecque (le Styx, le Tartare, les forges sous l'Etna), après deux ou trois petits
# rigolos (liste du 16 déc. avec Alexandre). Décor de pierre cramoisie, lave orange et jaune, chaînes, diablotins
# rouges : ni cramoisi ni orange en couleur principale, jamais de vrai crâne ; chacune a sa propre couleur de lumière.


# Diablotin violet au ventre lilas, cornes crème, fourche vert acide, flamme verte
IMP = dict(
    skin=fur("#7B3FC4"), skinLight=fur("#B58AE8"), skinDark=fur("#55278F"), wing=fur("#9A5BD6"), horn=flat("#F2E2C0"),
    blush=flat("#FF8FB8"), fork=flat("#7CE83A"), forkDark=flat("#3F8A1E"), mallow=flat("#FFF4EC"), char=flat("#2E2228"),
    toast=flat("#8A5530"), smoke=flat("#C4BCC8"), glow=flat("#8CFF3A"),
)
IMP_HIDE = (0.0, 0.0, 3.2)  # le cœur du ventre, où dort la guimauve brûlée
IMP_HEAD = (0.0, -0.3, 6.6)  # le cœur de la tête, où dorment les bouffées
IMP_S0, IMP_S1 = (-3.0, -1.0, 2.4), (-3.0, -3.2, 6.9)  # la fourche, du manche aux dents
_d = [b - a for a, b in zip(IMP_S0, IMP_S1)]
IMP_U = tuple(c / math.sqrt(sum(x * x for x in _d)) for c in _d)  # direction de la fourche
IMP_MALLOW = tuple(a + 0.85 * u for a, u in zip(IMP_S1, IMP_U))  # la guimauve piquée sur la dent du milieu


def imp_wing(m, side, s):
    # Petite aile de chauve-souris : un os qui monte, deux doigts, la peau tendue entre eux
    w = f"Wing{side}"
    m.beam(f"{w}__arm", start=(s * 1.0, 1.95, 4.4), end=(s * 2.7, 2.3, 5.7), role="skinDark", width=0.32, depth=0.32)
    m.beam(f"{w}__finger0", start=(s * 2.7, 2.3, 5.7), end=(s * 3.15, 2.4, 4.2), role="skinDark", width=0.22, depth=0.22)
    m.beam(f"{w}__finger1", start=(s * 2.7, 2.3, 5.7), end=(s * 2.05, 2.35, 3.75), role="skinDark", width=0.22, depth=0.22)
    m.beam(f"{w}__skin0", start=(s * 1.3, 2.15, 4.25), end=(s * 2.6, 2.3, 5.25), role="wing", width=1.45, depth=0.14)
    m.beam(f"{w}__skin1", start=(s * 2.25, 2.3, 4.0), end=(s * 2.95, 2.38, 4.85), role="wing", width=0.9, depth=0.14)


def marshmallow_imp():
    # Diablotin à la guimauve (Secret) : petit diable dodu et rigolo, violet au ventre lilas, grosse tête ronde, petites
    # cornes crème, oreilles pointues, sourire en coin avec un croc, joues roses, sourcils de farceur. Petites ailes de
    # chauve-souris, queue fine terminée en pointe de flèche vert acide, pieds fendus. Sa main droite (ArmR) tient une
    # fourche vert acide, une guimauve blanche piquée au bout. Cachées : trois flammes vertes (Flame1…3) dans la
    # guimauve, la guimauve brûlée (Burnt) dans le ventre, trois bouffées de fumée (Puff1…3) dans la tête
    m = new("MarshmallowImp", **IMP)  # noqa: F821
    # Ventre tout rond
    for k, (z, h, a, b) in enumerate(((1.7, 0.9, 1.6, 2.1), (2.6, 1.4, 2.1, 2.15), (4.0, 0.9, 2.15, 1.6))):
        m.prism(f"Body__ball{k}", radius=a, height=h, at=(0, 0, z + h / 2), role="skin", sides=8, turn=22.5, taper=b / a)
    m.box("Body__belly", size=(2.4, 0.5, 2.0), at=(0, -1.95, 3.1), role="skinLight", chamfer=0.5)
    m.box("Body__navel", size=(0.25, 0.2, 0.25), at=(0, -2.22, 2.9), role="skinDark")
    # Grosse tête ronde
    m.box("Head__skull", size=(4.4, 3.8, 3.7), at=(0, -0.1, 6.75), role="skin", chamfer=1.2)
    m.box("Head__muzzle", size=(2.6, 0.5, 1.2), at=(0, -2.05, 6.0), role="skinLight", chamfer=0.4)
    m.box("Head__nose", size=(0.7, 0.4, 0.45), at=(0, -2.35, 6.5), role="skinDark", chamfer=0.15)
    m.box("Head__grin", size=(1.7, 0.25, 0.3), at=(0, -2.33, 5.75), role="ink", chamfer=0.1)
    m.box("Head__fang", size=(0.3, 0.2, 0.38), at=(0.45, -2.4, 5.55), role="white", chamfer=0.05)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__grinEnd{side}", size=(0.45, 0.25, 0.25), at=(s * 0.95, -2.31, 5.88), role="ink", rot=(0, -s * 35, 0))
        m.box(f"Head__cheek{side}", size=(0.8, 0.2, 0.5), at=(s * 1.55, -2.05, 6.15), role="blush", chamfer=0.1)
        m.box(f"Head__brow{side}", size=(1.0, 0.35, 0.3), at=(s * 0.95, -1.97, 8.0), role="skinDark", chamfer=0.08, rot=(0, s * 14, 0))
        # Petites cornes crème et oreilles pointues
        m.beam(f"Head__horn{side}", start=(s * 1.15, -0.5, 8.3), end=(s * 1.75, -0.1, 9.9), role="horn", width=0.75, depth=0.75, taper=0.25, chamfer=0.15)
        m.beam(f"Head__ear{side}", start=(s * 2.1, -0.1, 7.2), end=(s * 3.3, 0.2, 7.9), role="skin", width=1.0, depth=0.45, taper=0.2, chamfer=0.1)
    eyes(m, 0.95, -2.0, 7.2, w=0.9, h=1.15)  # noqa: F821
    m.beam("Head__tuft", start=(0, -0.6, 8.5), end=(0.25, -1.05, 9.2), role="skinDark", width=0.36, depth=0.36, taper=0.4)
    # Ailes et queue
    for side, s in (("L", 1), ("R", -1)):
        imp_wing(m, side, s)
    m.beam("Tail__base", start=(0, 1.9, 2.3), end=(0, 3.4, 2.6), role="skin", width=0.38, depth=0.38)
    m.beam("Tail__up", start=(0, 3.4, 2.6), end=(0, 3.9, 3.9), role="skin", width=0.34, depth=0.34)
    m.box("Tail__spade", size=(0.22, 0.95, 0.95), at=(0, 4.0, 4.45), role="fork", rot=(45, 0, 0))
    # Bras : le gauche sur la hanche, le droit tient la fourche
    m.beam("ArmL__arm", start=(1.9, -0.2, 4.5), end=(2.6, -0.8, 3.3), role="skin", width=0.75, depth=0.75, chamfer=0.2)
    m.box("ArmL__hand", size=(0.95, 0.95, 0.85), at=(2.65, -0.95, 3.0), role="skinLight", chamfer=0.3)
    m.beam("ArmR__arm", start=(-1.9, -0.2, 4.5), end=(-2.85, -1.5, 3.95), role="skin", width=0.75, depth=0.75, chamfer=0.2)
    m.box("ArmR__hand", size=(0.95, 0.95, 0.95), at=(-3.0, -1.76, 3.95), role="skinLight", chamfer=0.3)
    m.beam("ArmR__shaft", start=IMP_S0, end=IMP_S1, role="fork", width=0.24, depth=0.24)
    m.box("ArmR__butt", size=(0.36, 0.36, 0.3), at=IMP_S0, role="forkDark", chamfer=0.08)
    m.box("ArmR__bar", size=(1.3, 0.26, 0.26), at=IMP_S1, role="fork", chamfer=0.05)
    for k, dx in enumerate((-0.52, 0, 0.52)):
        a = (IMP_S1[0] + dx, IMP_S1[1], IMP_S1[2])
        m.beam(f"ArmR__prong{k}", start=a, end=tuple(p + 1.35 * u for p, u in zip(a, IMP_U)), role="fork", width=0.17, depth=0.17, taper=0.4)
    m.box("ArmR__mallow", size=(1.0, 1.0, 1.1), at=IMP_MALLOW, role="mallow", chamfer=0.2)
    # Pieds fendus
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(0.95, 0.95, 1.3), at=(s * 0.9, 0.0, 1.25), role="skin", chamfer=0.25)
        m.box(f"LegF{side}__foot", size=(1.25, 1.7, 0.7), at=(s * 0.95, -0.35, 0.35), role="skinDark", chamfer=0.22)
        m.box(f"LegF{side}__slit", size=(0.12, 0.45, 0.4), at=(s * 0.95, -1.12, 0.35), role="ink")
    # Cachées : flammes dans la guimauve, guimauve brûlée dans le ventre, bouffées dans la tête
    for k in range(3):
        m.box(f"Flame{k + 1}__core", size=(0.2, 0.2, 0.2), at=IMP_MALLOW, role="mallow")
        m.box(f"Flame{k + 1}GlowA__flame", size=(0.72, 0.72, 0.88), at=IMP_MALLOW, role="glow", chamfer=0.2)
    m.box("Burnt__crust", size=(1.12, 1.12, 1.22), at=IMP_HIDE, role="char", chamfer=0.22)
    for k, (dx, dz) in enumerate(((0.25, 0.3), (-0.3, -0.25))):
        m.box(f"Burnt__toast{k}", size=(0.4, 0.15, 0.35), at=(dx, IMP_HIDE[1] - 0.6, IMP_HIDE[2] + dz), role="toast", chamfer=0.05)
    for k in range(3):
        m.box(f"Puff{k + 1}__smoke", size=(0.75, 0.75, 0.62), at=IMP_HEAD, role="smoke", chamfer=0.25)
    return m


# Flamme bleu-turquoise au cœur blanc, grands yeux noirs, pointes de lumière cyan
WISP = dict(
    flame=flat("#2FB8E8"), flameLight=flat("#7FE0FF"), flameDeep=flat("#1A7FC4"), core=flat("#E4FAFF"), blush=flat("#FF9DD0"),
    glow=flat("#5FE8FF"),
)
WISP_HIDE = (0.0, 0.0, 4.2)  # le cœur de la flamme, où dorment les petites flammes et les étincelles
WISP_LAYERS = ((1.6, 0.7, 1.0, 1.9, "flameDeep"), (2.3, 1.4, 1.9, 2.4, "flame"), (3.7, 1.3, 2.4, 2.2, "flame"), (5.0, 1.0, 2.2, 1.6, "flame"), (6.0, 0.8, 1.6, 0.9, "flameLight"))


def wisp_mini(m, piece, c):
    # Petite flamme, copie du grand en plus petit (cœur blanc, yeux ronds), cachée dans le grand
    x, y, z = c
    m.prism(f"{piece}__body", radius=0.9, height=1.5, at=(x, y, z - 0.55), role="flame", sides=8, turn=22.5, taper=0.75)
    m.beam(f"{piece}__tip", start=(x, y, z + 0.15), end=(x + 0.2, y + 0.3, z + 1.1), role="flameLight", width=0.8, depth=0.8, taper=0.15)
    m.beam(f"{piece}GlowA__tip", start=(x + 0.15, y + 0.25, z + 0.9), end=(x + 0.25, y + 0.35, z + 1.35), role="glow", width=0.32, depth=0.32, taper=0.2)
    m.box(f"{piece}__core", size=(1.05, 0.2, 0.85), at=(x, y - 0.86, z - 0.5), role="core", chamfer=0.25)
    for s in (1, -1):
        m.box(f"{piece}__eye{'L' if s > 0 else 'R'}", size=(0.26, 0.15, 0.4), at=(x + s * 0.24, y - 0.97, z - 0.42), role="ink")


def will_o_wisp():
    # Feu follet (Divin) : petite flamme vivante qui flotte au ras du sol. Corps en goutte bleu-turquoise, plus clair en
    # haut, qui s'achève en trois pointes de flamme (le bout des pointes en lumière cyan) ; devant, un cœur blanc où
    # sont ses grands yeux noirs, une petite bouche ronde et des joues roses. Deux petits bras-flammèches. En bas, sa
    # flamme s'étire en une queue qui ondule. Cachées dans son cœur : deux petites flammes (Mini1, Mini2) qui sortent
    # pour la ronde, et six étincelles (Spark1…6)
    m = new("WillOWisp", **WISP)  # noqa: F821
    for k, (z, h, a, b, role) in enumerate(WISP_LAYERS):
        m.prism(f"Body__layer{k}", radius=a, height=h, at=(0, 0, z + h / 2), role=role, sides=8, turn=22.5, taper=b / a)
    # Les pointes de flamme, larges à la base et recourbées au bout, le bout en lumière
    m.beam("Body__tipC0", start=(0, 0.3, 6.3), end=(0, 0.5, 7.6), role="flameLight", width=1.7, depth=1.7, taper=0.7)
    m.beam("Body__tipC1", start=(0, 0.5, 7.5), end=(0.35, 0.9, 8.6), role="flameLight", width=1.2, depth=1.2, taper=0.6)
    m.beam("Body__tipC2", start=(0.35, 0.9, 8.5), end=(0.95, 1.4, 9.3), role="flameLight", width=0.75, depth=0.75, taper=0.25)
    m.beam("BodyGlowA__tipC", start=(0.85, 1.35, 9.1), end=(1.2, 1.6, 9.6), role="glow", width=0.4, depth=0.4, taper=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__tip{side}0", start=(s * 1.0, 0.2, 5.9), end=(s * 1.45, 0.4, 6.9), role="flame", width=1.3, depth=1.3, taper=0.7)
        m.beam(f"Body__tip{side}1", start=(s * 1.4, 0.4, 6.8), end=(s * 1.95, 0.75, 7.7), role="flame", width=0.9, depth=0.9, taper=0.5)
        m.beam(f"Body__tip{side}2", start=(s * 1.9, 0.75, 7.6), end=(s * 2.5, 1.15, 8.2), role="flame", width=0.55, depth=0.55, taper=0.3)
        m.beam(f"BodyGlowA__tip{side}", start=(s * 2.4, 1.1, 8.1), end=(s * 2.75, 1.3, 8.45), role="glow", width=0.32, depth=0.32, taper=0.3)
        # Une langue de flamme qui lèche chaque flanc, recourbée vers l'extérieur
        m.beam(f"Body__lick{side}0", start=(s * 2.1, 0.3, 4.6), end=(s * 2.4, 0.6, 5.5), role="flameLight", width=1.0, depth=0.9, taper=0.6)
        m.beam(f"Body__lick{side}1", start=(s * 2.35, 0.6, 5.4), end=(s * 2.85, 1.0, 6.0), role="flameLight", width=0.55, depth=0.5, taper=0.3)
    m.beam("Body__tipB0", start=(0, 1.2, 5.8), end=(0, 2.0, 6.8), role="flame", width=1.1, depth=1.1, taper=0.6)
    m.beam("Body__tipB1", start=(0, 2.0, 6.7), end=(0, 2.9, 7.2), role="flame", width=0.6, depth=0.6, taper=0.3)
    # Le cœur blanc et le visage
    m.box("Body__core", size=(2.6, 0.4, 2.3), at=(0, -2.25, 4.2), role="core", chamfer=0.95)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__eye{side}", size=(0.75, 0.3, 1.15), at=(s * 0.65, -2.5, 4.5), role="ink", chamfer=0.15)
        m.box(f"Body__shine{side}", size=(0.28, 0.15, 0.3), at=(s * 0.65 + 0.18, -2.62, 4.8), role="white")
        m.box(f"Body__cheek{side}", size=(0.55, 0.2, 0.35), at=(s * 1.2, -2.45, 3.85), role="blush", chamfer=0.08)
    m.box("Body__mouth", size=(0.45, 0.25, 0.4), at=(0, -2.5, 3.6), role="ink", chamfer=0.15)
    # Petits bras-flammèches
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 2.1, -0.2, 3.9), end=(s * 3.2, -0.5, 4.6), role="flame", width=0.8, depth=0.8, taper=0.35)
    # La queue qui ondule
    m.beam("Tail__base", start=(0, 0.3, 2.0), end=(0.2, 1.1, 1.1), role="flameDeep", width=1.1, depth=1.1, taper=0.6)
    m.beam("Tail__tip", start=(0.2, 1.1, 1.1), end=(-0.3, 1.6, 0.35), role="flameDeep", width=0.65, depth=0.65, taper=0.4)
    # Cachées dans le cœur
    for k in range(2):
        wisp_mini(m, f"Mini{k + 1}", WISP_HIDE)
    for k in range(6):
        m.box(f"Spark{k + 1}__core", size=(0.2, 0.2, 0.2), at=WISP_HIDE, role="flameDeep")
        m.box(f"Spark{k + 1}GlowA__spark", size=(0.6, 0.6, 0.6), at=WISP_HIDE, role="glow", chamfer=0.08, rot=(45, 0, 45))
    return m


BUILDERS = {"MarshmallowImp": marshmallow_imp, "WillOWisp": will_o_wisp}

PIVOTS = {
    "MarshmallowImp": {
        "Body": (0, 0, 1.8), "Head": (0, -0.1, 5.0), "ArmL": (1.95, -0.2, 4.4), "ArmR": (-1.95, -0.2, 4.4),
        "WingL": (1.0, 1.95, 4.4), "WingR": (-1.0, 1.95, 4.4), "Tail": (0, 1.9, 2.3), "LegFL": (0.9, 0, 2.0), "LegFR": (-0.9, 0, 2.0),
        **{f"Flame{k + 1}": IMP_MALLOW for k in range(3)}, "Burnt": IMP_HIDE, **{f"Puff{k + 1}": IMP_HEAD for k in range(3)},
    },
    "WillOWisp": {
        "Body": (0, 0, 1.6), "ArmL": (2.1, -0.2, 3.9), "ArmR": (-2.1, -0.2, 3.9), "Tail": (0, 0.3, 2.0),
        **{f"Mini{k + 1}": WISP_HIDE for k in range(2)}, **{f"Spark{k + 1}": WISP_HIDE for k in range(6)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "MarshmallowImp": {**{f"Flame{k + 1}": "ArmR" for k in range(3)}, **{f"Puff{k + 1}": "Head" for k in range(3)}},
    "WillOWisp": {},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
