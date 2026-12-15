import math

# Créatures de la Vallée des dinosaures (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour
# le lancer (remplacer meadow_animals.py par dino_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ;
# son œuf en briques est dans dino_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# De vrais types de dinosaures, chacun transformé par une matière ou un pouvoir (liste du 15 déc. avec Alexandre).
# Décor en terre cuite, roche rouge sombre, os, fougères et ambre : ni terre cuite ni ambre en couleur principale ;
# chacun a sa propre couleur de lumière.


def frond(m, piece, base, tip, width, n=3, tag="", bud=None):
    # Feuille de fougère : une tige de base à tip, des folioles de chaque côté, et au bout une crosse enroulée
    # (bud = nom de la pièce lumineuse de la crosse, sinon la crosse reste verte)
    m.beam(f"{piece}__frond{tag}", start=base, end=tip, role="fern", width=width, depth=width * 0.5, taper=0.5, chamfer=width * 0.15)
    dx, dy, dz = (tip[i] - base[i] for i in range(3))
    length = math.sqrt(dx * dx + dy * dy + dz * dz)
    # Côté des folioles : perpendiculaire à la tige, dans le plan le plus ouvert
    sx, sy, sz = (-dz / length, 0.0, dx / length) if abs(dy) < max(abs(dx), abs(dz)) else (1.0, 0.0, 0.0)
    for k in range(n):
        t = 0.22 + 0.6 * k / max(1, n - 1)
        c = tuple(base[i] + (tip[i] - base[i]) * t for i in range(3))
        size = width * (2.7 - 1.6 * t)
        for s in (1, -1):
            end = (c[0] + s * sx * size, c[1] + s * sy * size + 0.1, c[2] + s * sz * size + size * 0.25)
            m.beam(f"{piece}__leaf{tag}{k}{'ab'[s < 0]}", start=c, end=end, role="fern" if k % 2 else "fernLight", width=width * 1.05, depth=width * 0.3, taper=0.35, chamfer=width * 0.1)
    m.box(bud or f"{piece}__bud{tag}", size=(width * 1.2, width * 1.2, width * 1.2), at=tip, role="glow" if bud else "fernLight", chamfer=width * 0.4)


# Turquoise, ventre crème, collerette et bout de queue en feuilles de fougère aux crosses citron lumineuses
COMPSO = dict(
    skin=fur("#36CFC9"), skinLight=fur("#7FE6DE"), skinDark=fur("#1E9C98"), belly=fur("#FFF3D6"), fern=fur("#3FB847"),
    fernLight=flat("#8BE05A"), blush=flat("#FF9FB0"), claw=flat("#FFF6E8"), glow=flat("#D8FF3A"),
)


def fern_compso():
    # Compsognathus des fougères (Céleste) : tout petit dinosaure coureur, corps à l'horizontale, long cou, grosse tête
    # ronde aux grands yeux, petits bras. Turquoise, ventre crème, rayures plus foncées sur le dos. Autour de la tête,
    # une collerette de feuilles de fougère ; au bout de la queue, une dernière feuille. Les crosses enroulées au bout
    # des feuilles brillent d'un jaune-vert citron, comme des lucioles
    m = new("FernCompso", **COMPSO)  # noqa: F821
    m.box("Body__torso", size=(2.4, 4.0, 2.4), at=(0, 0.2, 4.6), role="skin", chamfer=0.85)
    m.box("Body__belly", size=(1.8, 3.0, 0.5), at=(0, 0.0, 3.5), role="belly", chamfer=0.2)
    m.box("Body__chest", size=(1.5, 1.1, 1.3), at=(0, -1.75, 4.45), role="belly", chamfer=0.5)
    for k, y in enumerate((-0.9, 0.3, 1.5)):
        m.box(f"Body__stripe{k}", size=(1.9, 0.5, 0.3), at=(0, y, 5.78), role="skinDark", chamfer=0.1)
    m.beam("Body__neck", start=(0, -1.6, 5.0), end=(0, -2.9, 7.0), role="skin", width=1.3, depth=1.3, chamfer=0.4)
    m.beam("Body__throat", start=(0, -2.0, 4.7), end=(0, -3.2, 6.6), role="belly", width=0.9, depth=0.5, chamfer=0.2)
    # Tête ronde, museau court, grands yeux, joues roses
    m.box("Head__skull", size=(2.0, 2.4, 1.9), at=(0, -3.5, 7.7), role="skin", chamfer=0.75)
    m.box("Head__snout", size=(1.4, 1.3, 1.0), at=(0, -4.9, 7.3), role="skinLight", chamfer=0.4)
    m.box("Head__mouth", size=(0.8, 0.2, 0.12), at=(0, -5.56, 7.08), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.4, 0.2, 0.25), at=(s * 0.78, -4.75, 7.5), role="blush")
        m.box(f"Head__nostril{side}", size=(0.15, 0.15, 0.12), at=(s * 0.28, -5.56, 7.55), role="skinDark")
    eyes(m, 0.6, -4.7, 7.95, w=0.5, h=0.68)  # noqa: F821
    # Collerette de fougère : cinq feuilles en éventail derrière la tête
    for k, (x, z) in enumerate(((1.7, 8.9), (-1.7, 8.9), (2.0, 7.5), (-2.0, 7.5), (0.0, 9.7))):
        frond(m, "Head", (x * 0.25, -3.0, 7.9 + (z - 7.9) * 0.2), (x, -2.5, z), 0.5, n=3, tag=str(k), bud=f"HeadGlowA__bud{k}")
    # Petits bras
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 0.9, -1.6, 4.7), end=(s * 1.05, -2.3, 3.9), role="skin", width=0.42, depth=0.42, chamfer=0.1)
        m.box(f"Arm{side}__claw", size=(0.3, 0.3, 0.25), at=(s * 1.06, -2.36, 3.78), role="claw", chamfer=0.06)
    # Pattes de coureur : cuisse ronde, jambe fine, pied à trois doigts
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.1, 1.9, 2.3), at=(s * 1.05, 0.5, 3.6), role="skin", chamfer=0.5)
        m.beam(f"LegF{side}__shin", start=(s * 1.1, 0.8, 3.0), end=(s * 1.1, 0.35, 0.4), role="skin", width=0.75, depth=0.8, chamfer=0.2)
        m.box(f"LegF{side}__foot", size=(0.95, 1.3, 0.5), at=(s * 1.1, -0.05, 0.25), role="skinDark", chamfer=0.18)
        for k, dx in enumerate((-0.28, 0, 0.28)):
            m.box(f"LegF{side}__toe{k}", size=(0.22, 0.4, 0.22), at=(s * 1.1 + dx, -0.78, 0.13), role="claw", chamfer=0.05)
    # Longue queue, et une feuille de fougère au bout
    m.beam("Tail__tail", start=(0, 1.9, 4.8), end=(0, 4.6, 4.5), role="skin", width=1.5, depth=1.5, taper=0.7, chamfer=0.45)
    m.box("Tail__stripe", size=(1.2, 0.5, 0.3), at=(0, 3.2, 5.38), role="skinDark", chamfer=0.1)
    m.beam("TailTip__tail", start=(0, 4.5, 4.5), end=(0, 7.0, 4.4), role="skin", width=1.05, depth=1.05, taper=0.45, chamfer=0.3)
    frond(m, "TailTip", (0, 6.8, 4.5), (0, 8.6, 5.9), 0.5, n=3, tag="T", bud="TailTipGlowA__bud")
    return m


# Pierre gris-bleu aux taches claires, dôme de géode fendu sur le dessus, plein d'améthystes violettes lumineuses
PACHY = dict(
    skin=fur("#7D8798"), skinLight=fur("#A4AEBD"), skinDark=fur("#5B6475"), spot=flat("#C9D0DA"), belly=fur("#B6BDC9"),
    quartz=flat("#EDE6FF"), amethyst=flat("#7A3CE0"), claw=flat("#3A3F4C"), rock=fur("#9A6A55"), rockDark=fur("#7A4E3E"),
    glow=flat("#B46CFF"),
)
PACHY_SHARDS = ((0.35, -3.2, 9.7), (-0.35, -3.0, 9.8), (0.0, -3.5, 9.9))  # éclats de cristal cachés dans le dôme
PACHY_ROCKS = ((0.0, 0.3, 5.6), (0.0, 0.3, 5.6))  # les deux blocs de la pierre dressée, cachés dans le corps


def geode_pachy():
    # Pachycéphalosaure géode (Secret) : trapu, debout sur deux grosses pattes, corps penché, queue raide. Pierre
    # gris-bleu aux taches claires. Son dôme crânien est une géode : fendu sur le dessus, bordé de quartz blanc, plein
    # d'améthystes violettes qui dépassent et brillent ; petites pointes de pierre autour du dôme. Trois éclats de
    # cristal (Shard1…3) cachés dans le dôme et les deux blocs d'une pierre dressée (Rock1, Rock2) cachés dans le corps :
    # il charge la pierre, en fait sauter le bloc du haut d'un coup de tête et fait jaillir les éclats
    m = new("GeodePachy", **PACHY)  # noqa: F821
    m.box("Body__torso", size=(3.2, 4.6, 3.4), at=(0, 0.3, 5.6), role="skin", chamfer=1.1)
    m.box("Body__belly", size=(2.4, 3.4, 0.6), at=(0, -0.1, 3.95), role="belly", chamfer=0.25)
    m.box("Body__chest", size=(2.3, 1.2, 2.2), at=(0, -2.0, 5.5), role="belly", chamfer=0.6)
    for k, (x, y, z) in enumerate(((0.9, -0.8, 7.25), (-0.7, 0.4, 7.25), (0.3, 1.6, 7.25), (1.62, 0.9, 6.0), (-1.62, -0.5, 5.8), (1.62, -1.0, 5.4), (-1.62, 1.5, 6.2))):
        size = (0.7, 0.7, 0.2) if z > 7 else (0.2, 0.7, 0.6)
        m.box(f"Body__spot{k}", size=size, at=(x, y, z), role="spot", chamfer=0.08)
    m.beam("Body__neck", start=(0, -1.9, 6.3), end=(0, -2.9, 7.6), role="skin", width=1.9, depth=1.9, chamfer=0.6)
    # Tête : crâne, museau en bec, sourcils de pierre, petits yeux
    m.box("Head__skull", size=(2.5, 2.6, 1.9), at=(0, -3.5, 7.95), role="skin", chamfer=0.75)
    m.box("Head__snout", size=(1.6, 1.4, 1.2), at=(0, -5.0, 7.55), role="skinLight", chamfer=0.45)
    m.box("Head__beak", size=(1.0, 0.5, 0.7), at=(0, -5.8, 7.4), role="skinDark", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.18, 0.15, 0.15), at=(s * 0.35, -5.75, 7.82), role="skinDark")
        m.box(f"Head__brow{side}", size=(0.7, 0.5, 0.35), at=(s * 0.62, -4.75, 8.72), role="skinDark", chamfer=0.1, rot=(s * -12, 0, 0))
    eyes(m, 0.62, -4.75, 8.35, w=0.55, h=0.62)  # noqa: F821
    # Dôme de géode : coque de pierre, fente bordée de quartz, améthystes lumineuses
    m.box("Head__dome", size=(2.8, 2.9, 1.8), at=(0, -3.3, 9.05), role="skinDark", chamfer=1.0)
    m.box("Head__rim", size=(1.7, 1.8, 0.35), at=(0, -3.3, 9.92), role="quartz", chamfer=0.2)
    m.box("Head__hollow", size=(1.3, 1.4, 0.3), at=(0, -3.3, 10.02), role="amethyst", chamfer=0.1)
    for k, (x, y, dx, dy, h) in enumerate(((0.35, -3.0, 0.15, 0.1, 0.9), (-0.35, -3.1, -0.2, 0.05, 1.1), (0.1, -3.7, 0.05, -0.2, 0.8), (-0.2, -2.7, -0.05, 0.2, 0.7), (0.45, -3.6, 0.2, -0.1, 0.6))):
        role = "glow" if k < 3 else "amethyst"
        piece = "HeadGlowA" if k < 3 else "Head"
        m.beam(f"{piece}__crystal{k}", start=(x, y, 9.95), end=(x + dx, y + dy, 10.35 + h * 1.25), role=role, width=0.48, depth=0.48, taper=0.25)
    for k, (x, y) in enumerate(((1.4, -2.3), (-1.4, -2.3), (1.45, -3.6), (-1.45, -3.6), (0.8, -1.9), (-0.8, -1.9), (0.0, -1.85))):
        m.beam(f"Head__knob{k}", start=(x * 0.85, y + 0.1, 8.95), end=(x * 1.05, y + (0.35 if y > -2.2 else 0.0), 9.3), role="skinDark", width=0.42, depth=0.42, taper=0.4)
    m.box("Jaw__jaw", size=(1.3, 1.4, 0.4), at=(0, -4.9, 6.85), role="skinLight", chamfer=0.15)
    for k, (x, y, z) in enumerate(PACHY_SHARDS):
        m.box(f"Shard{k + 1}__crystal", size=(0.45, 0.45, 0.7), at=(x, y, z), role="glow", chamfer=0.08, rot=(20, 15, 30))
    # Petits bras
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 1.35, -1.6, 5.9), end=(s * 1.5, -2.4, 4.9), role="skin", width=0.6, depth=0.6, chamfer=0.15)
        m.box(f"Arm{side}__claw", size=(0.4, 0.4, 0.3), at=(s * 1.51, -2.5, 4.72), role="claw", chamfer=0.08)
    # Grosses pattes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.5, 2.2, 2.4), at=(s * 1.5, 0.6, 4.6), role="skin", chamfer=0.6)
        m.beam(f"LegF{side}__shin", start=(s * 1.55, 0.9, 3.7), end=(s * 1.55, 0.4, 0.6), role="skin", width=1.0, depth=1.05, chamfer=0.28)
        m.box(f"LegF{side}__foot", size=(1.4, 1.9, 0.6), at=(s * 1.55, -0.1, 0.3), role="skinDark", chamfer=0.22)
        for k, dx in enumerate((-0.42, 0, 0.42)):
            m.box(f"LegF{side}__claw{k}", size=(0.3, 0.45, 0.3), at=(s * 1.55 + dx, -1.15, 0.16), role="claw", chamfer=0.06)
    # Queue raide
    m.beam("Tail__tail", start=(0, 2.4, 5.7), end=(0, 5.2, 5.2), role="skin", width=2.0, depth=2.0, taper=0.7, chamfer=0.55)
    m.box("Tail__spot", size=(0.7, 0.7, 0.2), at=(0, 3.6, 6.35), role="spot", chamfer=0.08)
    m.beam("TailTip__tail", start=(0, 5.0, 5.25), end=(0, 7.4, 4.6), role="skin", width=1.35, depth=1.35, taper=0.4, chamfer=0.35)
    # La pierre dressée qu'il charge, deux blocs l'un sur l'autre, cachés dans le corps
    for k, (x, y, z) in enumerate(PACHY_ROCKS):
        m.box(f"Rock{k + 1}__rock", size=(2.8, 3.0, 3.2), at=(x, y, z), role="rockDark" if k == 0 else "rock", chamfer=0.5)
    return m


BUILDERS = {"FernCompso": fern_compso, "GeodePachy": geode_pachy}

PIVOTS = {
    "FernCompso": {
        "Body": (0, 0.2, 4.2), "Head": (0, -3.0, 7.0), "ArmL": (0.9, -1.6, 4.7), "ArmR": (-0.9, -1.6, 4.7),
        "LegFL": (1.05, 0.5, 4.4), "LegFR": (-1.05, 0.5, 4.4), "Tail": (0, 1.9, 4.8), "TailTip": (0, 4.5, 4.5),
    },
    "GeodePachy": {
        "Body": (0, 0.3, 4.8), "Head": (0, -2.9, 7.5), "Jaw": (0, -4.2, 7.0), "ArmL": (1.35, -1.6, 5.9), "ArmR": (-1.35, -1.6, 5.9),
        "LegFL": (1.5, 0.6, 5.2), "LegFR": (-1.5, 0.6, 5.2), "Tail": (0, 2.4, 5.7), "TailTip": (0, 5.0, 5.25),
        **{f"Shard{k + 1}": p for k, p in enumerate(PACHY_SHARDS)},
        **{f"Rock{k + 1}": p for k, p in enumerate(PACHY_ROCKS)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "FernCompso": {"TailTip": "Tail"},
    "GeodePachy": {"Jaw": "Head", "TailTip": "Tail"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
