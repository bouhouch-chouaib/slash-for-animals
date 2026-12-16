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


def along(a, b, t):
    # Point à la fraction t du segment a → b
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


# Vert mousse, ventre crème ; crête en cor de bois doré cerclé d'anneaux sombres, trous de jeu et notes roses lumineux
PARA = dict(
    skin=fur("#6DAF4E"), skinLight=fur("#A3D47C"), skinDark=fur("#4C8A3A"), belly=fur("#FFF0CC"), wood=fur("#C98F2E"),
    woodLight=fur("#E7B95A"), woodDark=fur("#8A5A20"), claw=flat("#3E4A2E"), blush=flat("#FF9FB0"), glow=flat("#FF7AD9"),
)
CREST = ((0, -3.4, 9.7), (0, 0.4, 12.0))  # le cor : de l'arrière du crâne au pavillon, en haut derrière la tête
PARA_NOTES = ((0, -0.6, 5.7), (0, 0.4, 5.7), (0, 1.4, 5.7))  # notes cachées dans le corps
PARA_RINGS = ((0, -0.2, 5.9), (0, 1.0, 5.9))  # anneaux de son cachés dans le corps


def note(m, piece, c):
    # Une croche lumineuse, à plat face à l'avant : tête ronde, hampe, crochet
    x, y, z = c
    m.box(f"{piece}__core", size=(0.12, 0.12, 0.12), at=(x + 0.1, y, z), role="glow")  # la pièce qui tient la note
    m.box(f"{piece}GlowA__head", size=(0.9, 0.35, 0.68), at=(x - 0.28, y, z - 0.55), role="glow", chamfer=0.2)
    m.beam(f"{piece}GlowA__stem", start=(x + 0.1, y, z - 0.6), end=(x + 0.1, y, z + 0.75), role="glow", width=0.24, depth=0.24)
    m.beam(f"{piece}GlowA__flag", start=(x + 0.1, y, z + 0.75), end=(x + 0.62, y, z + 0.18), role="glow", width=0.24, depth=0.24)


def ring(m, piece, c, size=1.3, bar=0.2):
    # Anneau de son : un cadre carré face à l'avant
    x, y, z = c
    h = size / 2
    m.box(f"{piece}__core", size=(0.12, 0.12, 0.12), at=(x - h, y, z - h), role="glow")  # la pièce qui tient l'anneau
    for k, (a, b) in enumerate((((-h, -h), (h, -h)), ((h, -h), (h, h)), ((h, h), (-h, h)), ((-h, h), (-h, -h)))):
        m.beam(f"{piece}GlowA__bar{k}", start=(x + a[0], y, z + a[1]), end=(x + b[0], y, z + b[1]), role="glow", width=bar, depth=bar)


def flute_para():
    # Parasaurolophus flûtiste (Secret) : herbivore à bec de canard, debout sur deux pattes, corps penché, longue
    # queue. Vert mousse, ventre crème. Sa crête est un cor en bois doré qui part de l'arrière du crâne vers le haut et
    # l'arrière, cerclé de trois anneaux sombres, percé de trous lumineux roses, et finit en pavillon. Trois notes
    # (Note1…3) et deux anneaux de son (Ring1, Ring2) cachés dans le corps : il joue un air et ils s'envolent du pavillon
    m = new("FlutePara", **PARA)  # noqa: F821
    m.box("Body__torso", size=(3.0, 5.0, 3.2), at=(0, 0.4, 5.8), role="skin", chamfer=1.0)
    m.box("Body__belly", size=(2.2, 3.6, 0.5), at=(0, 0.1, 4.22), role="belly", chamfer=0.2)
    m.box("Body__chest", size=(2.2, 1.2, 2.2), at=(0, -1.9, 5.8), role="belly", chamfer=0.6)
    for k, y in enumerate((-0.8, 0.5, 1.8)):
        m.box(f"Body__ridge{k}", size=(0.6, 0.8, 0.4), at=(0, y, 7.45), role="skinDark", chamfer=0.15)
    m.beam("Body__neck", start=(0, -1.8, 6.6), end=(0, -3.0, 8.4), role="skin", width=1.6, depth=1.6, chamfer=0.5)
    m.beam("Body__throat", start=(0, -2.3, 6.2), end=(0, -3.4, 8.0), role="belly", width=1.1, depth=0.6, chamfer=0.2)
    # Tête : crâne rond, large bec de canard clair, grands yeux, joues roses
    m.box("Head__skull", size=(2.1, 2.4, 1.9), at=(0, -3.5, 8.9), role="skin", chamfer=0.75)
    m.box("Head__bill", size=(1.8, 1.9, 0.9), at=(0, -5.1, 8.45), role="skinLight", chamfer=0.4)
    m.box("Head__billTip", size=(1.9, 0.45, 0.7), at=(0, -6.0, 8.38), role="belly", chamfer=0.25)
    m.box("Head__mouth", size=(1.3, 0.2, 0.12), at=(0, -6.22, 8.15), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.2, 0.25, 0.12), at=(s * 0.4, -5.6, 8.93), role="skinDark")
        m.box(f"Head__blush{side}", size=(0.4, 0.2, 0.25), at=(s * 0.8, -4.62, 8.55), role="blush")
    eyes(m, 0.6, -4.7, 9.15, w=0.5, h=0.64)  # noqa: F821
    # Le cor : tube de bois, trois anneaux sombres, trous lumineux sur le dessus, pavillon au bout
    a, b = CREST
    m.beam("Head__crest", start=a, end=b, role="wood", width=1.25, depth=1.15, taper=0.9, chamfer=0.35)
    for k, t in enumerate((0.3, 0.56, 0.82)):
        m.beam(f"Head__band{k}", start=along(a, b, t - 0.03), end=along(a, b, t + 0.03), role="woodDark", width=1.42, depth=1.32, chamfer=0.12)
    for k, t in enumerate((0.4, 0.66)):
        x, y, z = along(a, b, t)
        m.box(f"HeadGlowA__hole{k}", size=(0.32, 0.32, 0.22), at=(x, y - 0.25, z + 0.5), role="glow", chamfer=0.06)
    m.beam("Head__bell", start=along(a, b, 0.9), end=along(a, b, 1.0), role="woodLight", width=1.6, depth=1.5, chamfer=0.3)
    m.beam("Head__flare", start=along(a, b, 0.99), end=along(a, b, 1.07), role="woodLight", width=2.05, depth=1.95, chamfer=0.3)
    m.box("Head__bellIn", size=(1.3, 0.3, 1.2), at=along(a, b, 1.075), role="woodDark", chamfer=0.12)
    # Bras moyens
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 1.3, -1.6, 6.0), end=(s * 1.45, -2.4, 4.4), role="skin", width=0.6, depth=0.6, chamfer=0.15)
        m.box(f"Arm{side}__hand", size=(0.45, 0.45, 0.35), at=(s * 1.47, -2.5, 4.2), role="skinDark", chamfer=0.1)
    # Pattes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.4, 2.4, 2.6), at=(s * 1.4, 0.8, 4.6), role="skin", chamfer=0.55)
        m.beam(f"LegF{side}__shin", start=(s * 1.45, 1.1, 3.6), end=(s * 1.45, 0.55, 0.42), role="skin", width=0.95, depth=1.0, chamfer=0.25)
        m.box(f"LegF{side}__foot", size=(1.3, 1.8, 0.55), at=(s * 1.45, 0.0, 0.28), role="skinDark", chamfer=0.2)
        for k, dx in enumerate((-0.38, 0, 0.38)):
            m.box(f"LegF{side}__toe{k}", size=(0.28, 0.42, 0.28), at=(s * 1.45 + dx, -1.0, 0.15), role="claw", chamfer=0.06)
    # Longue queue
    m.beam("Tail__tail", start=(0, 2.6, 6.0), end=(0, 5.6, 5.6), role="skin", width=2.0, depth=2.0, taper=0.7, chamfer=0.55)
    m.box("Tail__ridge", size=(0.5, 0.8, 0.35), at=(0, 3.8, 6.8), role="skinDark", chamfer=0.12)
    m.beam("TailTip__tail", start=(0, 5.4, 5.65), end=(0, 8.2, 5.1), role="skin", width=1.35, depth=1.35, taper=0.4, chamfer=0.35)
    for k, c in enumerate(PARA_NOTES):
        note(m, f"Note{k + 1}", c)
    for k, c in enumerate(PARA_RINGS):
        ring(m, f"Ring{k + 1}", c)
    return m


# Bleu ardoise (l'ambre ressort sur le bleu), ventre clair ; plaques et piques de queue en ambre lumineux, avec des
# feuilles de fougère fossiles dedans
STEGO = dict(
    skin=fur("#5A6EA6"), skinLight=fur("#8C9DCC"), skinDark=fur("#3F4F82"), belly=fur("#E9E3D2"), amber=flat("#FFB320"),
    leaf=flat("#6B5A12"), claw=flat("#2E3350"), flash=flat("#FFE45C"), beak=fur("#C9B98A"),
)
# Plaques du dos : (y, côté, taille) ; centre en z posé sur le dos
STEGO_PLATES = ((-2.7, 0.3, 1.5), (-1.3, -0.3, 2.1), (0.2, 0.3, 2.7), (1.7, -0.3, 2.7), (3.1, 0.3, 2.1), (4.3, -0.3, 1.5))
STEGO_HIDE = (-1.6, -0.6, 0.4, 1.4, 2.0, 2.6)  # où chaque éclat de lumière se cache dans le corps (y)
STEGO_AMBER = ((0.5, -0.5, 5.0), (-0.5, 0.5, 5.0), (0.0, 1.5, 5.0))  # éclats d'ambre cachés dans le corps


def plate_z(size):
    return 7.7 + size * 0.22


def amber_stego():
    # Stégosaure d'ambre (Divin) : quadrupède massif au dos voûté, petite tête basse, pattes arrière plus longues,
    # queue à quatre piques. Bleu ardoise, ventre clair. Une double rangée de plaques en ambre lumineux, en losange,
    # avec des feuilles de fougère fossiles dessinées dedans. Six éclats de lumière (Spark1…6) cachés dans le corps :
    # les plaques s'allument une à une du cou à la queue ; trois éclats d'ambre (Amber1…3) volent quand il fouette l'air
    m = new("AmberStego", **STEGO)  # noqa: F821
    m.box("Body__torso", size=(4.4, 8.0, 4.4), at=(0, 0.6, 5.6), role="skin", chamfer=1.4)
    m.box("Body__hump", size=(3.6, 4.6, 1.4), at=(0, 1.2, 7.6), role="skin", chamfer=0.6)
    m.box("Body__belly", size=(1.6, 5.6, 0.4), at=(0, 0.6, 3.56), role="belly", chamfer=0.15)
    for k, (x, y) in enumerate(((2.22, -1.0), (-2.22, 0.4), (2.22, 1.9), (-2.22, -2.2))):
        m.box(f"Body__spot{k}", size=(0.2, 0.9, 0.7), at=(x, y, 5.9), role="skinDark", chamfer=0.08)
    m.beam("Body__neck", start=(0, -2.8, 5.8), end=(0, -4.8, 5.0), role="skin", width=2.0, depth=2.0, chamfer=0.6)
    # Petite tête basse : crâne, museau, bec clair, grands yeux
    m.box("Head__skull", size=(2.4, 2.8, 2.1), at=(0, -5.8, 4.95), role="skin", chamfer=0.8)
    m.box("Head__snout", size=(1.8, 1.4, 1.3), at=(0, -7.4, 4.55), role="skinLight", chamfer=0.45)
    m.box("Head__beak", size=(1.2, 0.5, 0.65), at=(0, -8.2, 4.3), role="beak", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.18, 0.15, 0.15), at=(s * 0.4, -8.1, 4.95), role="skinDark")
    eyes(m, 0.72, -7.2, 5.45, w=0.5, h=0.6)  # noqa: F821
    # Plaques d'ambre en losange, et leurs feuilles fossiles
    for k, (y, x, size) in enumerate(STEGO_PLATES):
        z = plate_z(size)
        m.box(f"BodyGlowA__plate{k}", size=(0.45, size, size), at=(x, y, z), role="amber", chamfer=0.12, rot=(45, 0, 0))
        if size > 2:
            for s in (1, -1):
                fx = x + s * 0.25
                m.beam(f"Body__leaf{k}{'ab'[s < 0]}", start=(fx, y + 0.1, z - 0.6), end=(fx, y - 0.1, z + 0.6), role="leaf", width=0.12, depth=0.08)
                for j, dz in enumerate((-0.2, 0.2)):
                    m.beam(f"Body__leaflet{k}{'ab'[s < 0]}{j}", start=(fx, y, z + dz), end=(fx, y + 0.42, z + dz + 0.3), role="leaf", width=0.1, depth=0.08)
                    m.beam(f"Body__leafletB{k}{'ab'[s < 0]}{j}", start=(fx, y, z + dz), end=(fx, y - 0.42, z + dz + 0.3), role="leaf", width=0.1, depth=0.08)
    # Pattes : devant plus courtes, derrière plus hautes avec une cuisse
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__shin", size=(1.6, 1.6, 3.7), at=(s * 1.7, -2.0, 1.85), role="skin", chamfer=0.4)
        m.box(f"LegB{side}__thigh", size=(1.9, 2.6, 2.8), at=(s * 1.9, 2.8, 4.3), role="skin", chamfer=0.6)
        m.box(f"LegB{side}__shin", size=(1.7, 1.7, 3.2), at=(s * 1.9, 2.9, 1.6), role="skin", chamfer=0.4)
        for leg, y, x in (("F", -2.0, 1.7), ("B", 2.9, 1.9)):
            for k, dx in enumerate((-0.5, 0, 0.5)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.4, 0.3, 0.4), at=(s * x + dx, y - 0.9, 0.22), role="claw", chamfer=0.07)
    # Queue : deux petites plaques, puis quatre piques d'ambre au bout
    m.beam("Tail__tail", start=(0, 4.2, 6.6), end=(0, 7.6, 6.0), role="skin", width=2.4, depth=2.4, taper=0.65, chamfer=0.6)
    for k, (y, size) in enumerate(((5.0, 1.1), (6.4, 0.9))):
        m.box(f"TailGlowA__plate{k}", size=(0.4, size, size), at=(0, y, 7.35 - 0.12 * k), role="amber", chamfer=0.1, rot=(45, 0, 0))
    m.beam("TailTip__tail", start=(0, 7.4, 6.05), end=(0, 10.6, 5.6), role="skin", width=1.5, depth=1.5, taper=0.5, chamfer=0.4)
    for k, (y, s) in enumerate(((9.2, 1), (9.2, -1), (10.1, 1), (10.1, -1))):
        m.beam(f"TailTipGlowA__spike{k}", start=(s * 0.4, y, 5.9), end=(s * 1.7, y + 0.5, 6.9), role="amber", width=0.4, depth=0.4, taper=0.2)
    # Éclats de lumière (un par plaque, un peu plus grand qu'elle) et éclats d'ambre, cachés dans le corps
    for k, ((y, x, size), yh) in enumerate(zip(STEGO_PLATES, STEGO_HIDE)):
        m.box(f"Spark{k + 1}__core", size=(0.12, 0.12, 0.12), at=(x, yh, 5.6), role="flash")  # la pièce qui tient l'éclat
        m.box(f"Spark{k + 1}GlowA__light", size=(0.6, size + 0.14, size + 0.14), at=(x, yh, 5.6), role="flash", chamfer=0.12, rot=(45, 0, 0))
    for k, c in enumerate(STEGO_AMBER):
        m.box(f"Amber{k + 1}__chunk", size=(0.6, 0.6, 0.8), at=c, role="amber", chamfer=0.12, rot=(25, 15, 35))
    return m


def zigzag(m, piece, pts, width, role="glow"):
    # Éclair : des segments lumineux d'un point au suivant
    for k in range(len(pts) - 1):
        m.beam(f"{piece}__bolt{k}", start=pts[k], end=pts[k + 1], role=role, width=width, depth=width)


# Basalte noir en orgues hexagonales, fentes et massue de lave bleue
ANKY = dict(
    skin=fur("#3B3F4A"), skinLight=fur("#5C6170"), rock=fur("#23252C"), rockLight=fur("#30333C"), belly=fur("#6E7382"),
    lava=flat("#2FB8FF"), lavaHot=flat("#9BE8FF"), claw=flat("#15161B"), horn=fur("#4A4F5C"),
)
ANKY_SPLASH = ((0.8, -0.8, 4.0), (-0.8, -0.8, 4.0), (0.8, 1.2, 4.0), (-0.8, 1.2, 4.0))  # gouttes de lave cachées dans le corps
CLUB = (0, 9.5, 3.3)  # centre de la massue, au repos


def basalt_anky():
    # Ankylosaure de basalte (Divin) : quadrupède large et bas, pattes courtes, petite tête cuirassée, queue à massue.
    # Sa carapace est faite d'orgues de basalte noir, des colonnes hexagonales serrées ; entre elles, des fentes de lave
    # bleue lumineuse. Des pointes de pierre sur les flancs. Au bout de la queue, une massue de magma bleu prise dans
    # une coque de basalte. Quatre gouttes de lave (Splash1…4) cachées dans le corps : il frappe le sol de sa massue
    m = new("BasaltAnky", **ANKY)  # noqa: F821
    m.box("Body__torso", size=(5.0, 7.4, 3.0), at=(0, 0.3, 4.0), role="skin", chamfer=1.1)
    m.box("Body__belly", size=(2.6, 5.4, 0.4), at=(0, 0.3, 2.62), role="belly", chamfer=0.15)
    m.box("Body__shell", size=(5.8, 7.4, 2.6), at=(0, 0.3, 4.85), role="rock", chamfer=1.15)
    # Orgues de basalte : colonnes hexagonales serrées, fentes de lave entre elles
    cols = []
    for r, y in enumerate((-2.35, -1.2, -0.05, 1.1, 2.25, 3.4)):
        xs = (-1.95, -0.65, 0.65, 1.95) if r % 2 == 0 else (-1.3, 0.0, 1.3)
        if r in (0, 5):
            xs = tuple(x for x in xs if abs(x) < 1.7)
        for x in xs:
            cols.append((x, y))
    for k, (x, y) in enumerate(cols):
        h = 0.75 + 0.25 * ((k * 7) % 3) / 2
        m.prism(f"Body__col{k}", radius=0.66, height=h, at=(x, y, 6.0), role="rock" if k % 2 else "rockLight", sides=6, turn=30)
    for k, y in enumerate((-1.78, -0.63, 0.53, 1.68, 2.83)):
        m.beam(f"BodyGlowA__crackX{k}", start=(-2.4, y, 6.12), end=(2.4, y, 6.12), role="lava", width=0.22, depth=0.22)
    for k, x in enumerate((-1.3, 0.0, 1.3)):
        m.beam(f"BodyGlowA__crackY{k}", start=(x, -2.6, 6.12), end=(x, 3.6, 6.12), role="lava", width=0.2, depth=0.2)
    # Pointes de pierre sur les flancs
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-2.2, -0.6, 1.0, 2.6)):
            m.beam(f"Body__spike{side}{k}", start=(s * 2.7, y, 4.6), end=(s * 3.7, y + 0.3, 4.9), role="horn", width=0.7, depth=0.7, taper=0.15)
        m.box(f"BodyGlowA__lavaSide{side}", size=(0.15, 5.4, 0.24), at=(s * 2.86, 0.3, 4.0), role="lava")
    # Petite tête cuirassée, les yeux sur une plaque claire
    m.beam("Body__neck", start=(0, -2.8, 4.2), end=(0, -3.9, 3.9), role="skin", width=2.0, depth=1.8, chamfer=0.5)
    m.box("Head__skull", size=(2.7, 2.4, 1.9), at=(0, -4.6, 3.9), role="skin", chamfer=0.65)
    m.box("Head__plate", size=(2.3, 1.8, 0.45), at=(0, -4.4, 4.95), role="rock", chamfer=0.2)
    m.box("HeadGlowA__plateCrack", size=(0.2, 1.4, 0.12), at=(0, -4.4, 5.2), role="lava")
    m.box("Head__snout", size=(1.9, 1.2, 1.2), at=(0, -6.2, 3.5), role="skinLight", chamfer=0.4)
    m.box("Head__beak", size=(1.3, 0.4, 0.6), at=(0, -6.85, 3.3), role="horn", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__horn{side}", start=(s * 1.2, -3.7, 4.6), end=(s * 1.9, -3.1, 4.9), role="horn", width=0.6, depth=0.6, taper=0.2)
        m.box(f"Head__eyePatch{side}", size=(0.85, 0.2, 0.9), at=(s * 0.78, -5.8, 4.2), role="skinLight", chamfer=0.1)
        m.box(f"Head__nostril{side}", size=(0.2, 0.15, 0.15), at=(s * 0.45, -6.8, 3.85), role="claw")
    eyes(m, 0.78, -5.9, 4.2, w=0.5, h=0.6)  # noqa: F821
    # Pattes courtes et épaisses
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -2.0), ("B", 2.6)):
            m.box(f"Leg{leg}{side}__shin", size=(1.7, 1.7, 2.9), at=(s * 2.1, y, 1.45), role="skin", chamfer=0.4)
            for k, dx in enumerate((-0.5, 0, 0.5)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.4, 0.3, 0.4), at=(s * 2.1 + dx, y - 0.92, 0.22), role="claw", chamfer=0.07)
    # Queue cuirassée et massue de magma dans sa coque de basalte
    m.beam("Tail__tail", start=(0, 3.8, 4.3), end=(0, 6.8, 3.8), role="skin", width=2.0, depth=1.8, taper=0.65, chamfer=0.5)
    for k, y in enumerate((4.6, 5.8)):
        m.prism(f"Tail__col{k}", radius=0.5, height=0.5, at=(0, y, 4.75 - 0.18 * k), role="rock", sides=6, turn=30)
    m.beam("TailTip__tail", start=(0, 6.6, 3.85), end=(0, 8.6, 3.45), role="skin", width=1.2, depth=1.1, taper=0.75, chamfer=0.3)
    m.box("TailTipGlowA__club", size=(2.8, 2.1, 1.8), at=CLUB, role="lava", chamfer=0.65)
    m.box("TailTipGlowA__clubCore", size=(3.0, 1.3, 1.3), at=CLUB, role="lavaHot", chamfer=0.4)
    for k, (dx, dz) in enumerate(((0.75, 0.62), (-0.75, 0.62), (0.0, -0.66))):
        m.box(f"TailTip__shell{k}", size=(0.95, 1.7, 0.7), at=(CLUB[0] + dx, CLUB[1], CLUB[2] + dz), role="rock", chamfer=0.25)
    # Gouttes de lave cachées
    for k, c in enumerate(ANKY_SPLASH):
        m.box(f"Splash{k + 1}__core", size=(0.12, 0.12, 0.12), at=c, role="lava")
        m.box(f"Splash{k + 1}GlowA__blob", size=(0.7, 0.7, 0.6), at=c, role="lava", chamfer=0.22)
    return m


# Gris d'orage, membranes bleu nuit zébrées d'éclairs jaunes, crête en paratonnerre d'argent
PTERA = dict(
    skin=fur("#4A4F5A"), skinLight=fur("#7B818E"), skinDark=fur("#30343C"), belly=fur("#A9AEB8"), membrane=fur("#22305E"),
    membraneLight=fur("#2E417A"), metal=fur("#C8D0DC"), beak=fur("#D8C98A"), claw=flat("#1A1C22"), glow=flat("#FFE53A"),
)
ROD_TIP = (0, 2.7, 13.2)  # boule au bout du paratonnerre
PTERA_BOLTS = ((0, -0.8, 5.6), (0, 0.2, 5.6), (0, 1.2, 5.6))  # morceaux de l'éclair cachés dans le corps
PTERA_ARCS = ((0.6, -0.3, 5.6), (-0.6, 0.7, 5.6))  # petits arcs électriques cachés dans le corps
WING_X = 2.3  # la membrane repliée, à plat contre le flanc
WRIST, FINGER, INNER = (0.0, 8.9), (3.0, 3.6), (0.4, 5.2)  # coins de l'aile repliée (y, z)


def bolt_piece(m, piece, c, tall=2.4):
    # Un morceau d'éclair caché : une pièce de base minuscule et trois segments lumineux en zigzag
    x, y, z = c
    m.box(f"{piece}__core", size=(0.12, 0.12, 0.12), at=c, role="glow")
    h = tall / 2
    zigzag(m, f"{piece}GlowA", [(x - 0.35, y, z - h), (x + 0.4, y, z - 0.2), (x - 0.3, y, z + 0.25), (x + 0.3, y, z + h)], 0.3)


def storm_ptera():
    # Ptéranodon d'orage (Oméga) : féroce. Debout sur deux pattes fines, les ailes repliées le long des flancs comme
    # une cape. Gris anthracite, poitrail clair, long bec pointu couleur os, sourcils froncés. Sa crête est un
    # paratonnerre d'argent qui part vers l'arrière, avec une boule jaune lumineuse au bout. Les membranes bleu nuit
    # sont zébrées d'éclairs jaunes. Trois morceaux d'éclair (Bolt1…3) et deux arcs (Arc1, Arc2) cachés dans le corps :
    # il déploie ses ailes, la foudre frappe sa crête, des arcs courent sur ses ailes, puis il crie
    m = new("StormPtera", **PTERA)  # noqa: F821
    m.box("Body__torso", size=(2.6, 3.4, 3.0), at=(0, 0.2, 5.6), role="skin", chamfer=0.9)
    m.box("Body__chest", size=(2.0, 1.0, 2.2), at=(0, -1.45, 5.7), role="belly", chamfer=0.55)
    m.beam("Body__tail", start=(0, 1.8, 5.4), end=(0, 3.0, 5.0), role="skin", width=0.8, depth=0.8, taper=0.3)
    m.beam("Body__neck", start=(0, -1.2, 6.6), end=(0, -1.8, 8.6), role="skin", width=1.3, depth=1.3, chamfer=0.4)
    m.beam("Body__throat", start=(0, -1.6, 6.5), end=(0, -2.2, 8.3), role="belly", width=0.9, depth=0.5, chamfer=0.15)
    # Tête : crâne, long bec en deux (la mâchoire bouge), sourcils froncés
    m.box("Head__skull", size=(1.9, 2.2, 1.8), at=(0, -2.2, 9.3), role="skin", chamfer=0.6)
    m.beam("Head__beak", start=(0, -3.2, 9.25), end=(0, -7.8, 8.75), role="beak", width=1.1, depth=0.75, taper=0.2, chamfer=0.2)
    m.beam("Jaw__beak", start=(0, -3.2, 8.65), end=(0, -7.2, 8.45), role="beak", width=0.95, depth=0.45, taper=0.25, chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(0.75, 0.3, 0.28), at=(s * 0.55, -3.3, 10.05), role="skinDark", rot=(0, s * -18, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eyePatch{side}", size=(0.75, 0.2, 0.75), at=(s * 0.55, -3.22, 9.55), role="skinLight", chamfer=0.1)
    eyes(m, 0.55, -3.3, 9.55, w=0.5, h=0.55)  # noqa: F821
    # Crête en paratonnerre : lame d'argent vers l'arrière, tige dressée, deux bagues, boule lumineuse
    m.beam("Head__crest", start=(0, -1.8, 9.95), end=(0, 2.5, 11.4), role="metal", width=0.75, depth=0.55, taper=0.35, chamfer=0.12)
    m.beam("Head__rod", start=(0, 2.3, 11.2), end=ROD_TIP, role="metal", width=0.3, depth=0.3)
    for k, z in enumerate((11.9, 12.4)):
        m.box(f"Head__ring{k}", size=(0.55, 0.55, 0.16), at=(0, 2.3 + 0.4 * (z - 11.2) / 2.0, z), role="skinDark", chamfer=0.05)
    m.box("HeadGlowA__ball", size=(0.6, 0.6, 0.6), at=ROD_TIP, role="glow", chamfer=0.22)
    # Ailes repliées : le bras monte au poignet, le doigt redescend vers l'arrière ; membrane en lanières verticales
    for side, s in (("L", 1), ("R", -1)):
        W, T = f"Wing{side}", f"WingTip{side}"
        x = s * WING_X
        m.beam(f"{W}__arm", start=(s * 0.95, -0.4, 6.55), end=(x, WRIST[0], WRIST[1]), role="skinDark", width=0.65, depth=0.65, chamfer=0.15)
        m.box(f"{T}__wrist", size=(0.8, 0.8, 0.8), at=(x, WRIST[0], WRIST[1]), role="skinDark", chamfer=0.22)
        m.beam(f"{T}__claw", start=(x, WRIST[0], WRIST[1]), end=(x, WRIST[0] - 0.7, WRIST[1] + 0.3), role="claw", width=0.22, depth=0.22, taper=0.2)
        m.beam(f"{T}__finger", start=(x, WRIST[0], WRIST[1]), end=(x, FINGER[0], FINGER[1]), role="skinDark", width=0.42, depth=0.42, taper=0.6)
        for k in range(6):
            y = 0.25 + 0.5 * k
            top = WRIST[1] + (FINGER[1] - WRIST[1]) * (y - WRIST[0]) / (FINGER[0] - WRIST[0])
            bot = WRIST[1] + (INNER[1] - WRIST[1]) * y / INNER[0] if y <= INNER[0] else INNER[1] + (FINGER[1] - INNER[1]) * (y - INNER[0]) / (FINGER[0] - INNER[0])
            m.box(f"{T}__veil{k}", size=(0.18, 0.56, top - bot), at=(x, y, (top + bot) / 2), role="membrane" if k % 2 else "membraneLight", chamfer=0.06)
        zigzag(m, f"{T}GlowA", [(x + s * 0.13, 0.5, 7.4), (x + s * 0.13, 1.0, 6.3), (x + s * 0.13, 1.5, 5.9), (x + s * 0.13, 2.2, 4.5)], 0.2)
    # Pattes fines d'oiseau
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.0, 1.4, 1.8), at=(s * 0.95, 0.6, 4.3), role="skin", chamfer=0.35)
        m.beam(f"LegF{side}__shin", start=(s * 0.95, 0.7, 3.6), end=(s * 0.95, 0.4, 0.38), role="skinDark", width=0.5, depth=0.5, chamfer=0.12)
        m.box(f"LegF{side}__foot", size=(0.9, 1.3, 0.4), at=(s * 0.95, 0.0, 0.2), role="skinDark", chamfer=0.12)
        for k, dx in enumerate((-0.3, 0, 0.3)):
            m.box(f"LegF{side}__claw{k}", size=(0.2, 0.4, 0.2), at=(s * 0.95 + dx, -0.8, 0.1), role="claw", chamfer=0.04)
    for k, c in enumerate(PTERA_BOLTS):
        bolt_piece(m, f"Bolt{k + 1}", c)
    for k, c in enumerate(PTERA_ARCS):
        bolt_piece(m, f"Arc{k + 1}", c, tall=1.3)
    return m


# Bleu-vert profond, voile en vague turquoise à crête d'écume, coraux rose-orangé, lumière vert d'eau
SPINO = dict(
    skin=fur("#1E6F78"), skinLight=fur("#3FA3A0"), skinDark=fur("#124C55"), belly=fur("#BFE8DA"), wave=fur("#2FC9D6"),
    waveDeep=fur("#1597B8"), foam=fur("#F2FFFF"), coral=fur("#FF7A6B"), coralLight=fur("#FFB08A"), claw=flat("#F4F0E2"),
    maw=flat("#5A1F2A"), water=flat("#8FEFFF"), glow=flat("#4DFFD2"),
)
SPINO_DROPS = tuple((0, -1.2 + 0.55 * k, 5.6) for k in range(5))  # gouttes du jet d'eau, cachées dans le corps
SAIL = (-1.6, 2.6, 7.0)  # la voile : de y, à y, et sa base


def sail_top(y):
    # Hauteur de la voile : une vague qui monte vers l'arrière
    t = (y - SAIL[0]) / (SAIL[1] - SAIL[0])
    return 9.0 + 3.2 * t**1.4


def tide_spino():
    # Spinosaure des marées (Oméga) : grand bipède, corps penché, long museau de crocodile plein de dents, gros bras
    # griffus. Bleu-vert profond, ventre clair. Sur son dos, une voile qui est une vague figée : des colonnes d'eau
    # turquoise qui montent vers l'arrière, crête d'écume blanche qui s'enroule vers l'avant, une ligne de lumière vert
    # d'eau dans la vague, et des coraux rose-orangé qui poussent à sa base. Une nageoire en pagaie au bout de la queue.
    # Cinq gouttes d'eau (Drop1…5) cachées dans le corps : il crache un jet d'eau
    m = new("TideSpino", **SPINO)  # noqa: F821
    m.box("Body__torso", size=(3.0, 5.4, 3.2), at=(0, 0.4, 5.6), role="skin", chamfer=1.1)
    m.box("Body__belly", size=(2.2, 4.0, 0.5), at=(0, 0.2, 4.1), role="belly", chamfer=0.2)
    m.box("Body__chest", size=(2.0, 1.2, 2.0), at=(0, -2.25, 5.5), role="belly", chamfer=0.6)
    m.beam("Body__neck", start=(0, -1.9, 6.0), end=(0, -3.3, 7.3), role="skin", width=1.8, depth=1.7, chamfer=0.5)
    # Tête : crâne, long museau en deux (la mâchoire s'ouvre), dents, rosette au bout
    m.box("Head__skull", size=(2.0, 2.2, 1.8), at=(0, -4.0, 7.7), role="skin", chamfer=0.6)
    m.beam("Head__snout", start=(0, -4.6, 7.55), end=(0, -8.2, 7.3), role="skin", width=1.1, depth=0.8, taper=0.85, chamfer=0.2)
    m.box("Head__rosette", size=(1.4, 0.9, 0.85), at=(0, -8.3, 7.3), role="skinLight", chamfer=0.3)
    m.box("Head__crest", size=(0.5, 2.0, 0.5), at=(0, -3.9, 8.7), role="skinDark", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(0.7, 0.35, 0.3), at=(s * 0.72, -5.0, 8.62), role="skinDark", rot=(0, s * -15, 0))
        m.box(f"Head__nostril{side}", size=(0.15, 0.2, 0.15), at=(s * 0.3, -8.6, 7.75), role="skinDark")
        for k, y in enumerate((-5.6, -6.5, -7.4, -8.4)):
            m.beam(f"Head__tooth{side}{k}", start=(s * 0.5, y, 7.0), end=(s * 0.52, y, 6.65), role="claw", width=0.2, depth=0.2, taper=0.2)
    eyes(m, 0.78, -5.08, 8.15, w=0.5, h=0.55)  # noqa: F821
    m.beam("Jaw__jaw", start=(0, -4.5, 6.85), end=(0, -7.9, 6.85), role="skinLight", width=0.95, depth=0.45, taper=0.85, chamfer=0.12)
    m.box("Jaw__tongue", size=(0.5, 2.4, 0.1), at=(0, -5.9, 7.1), role="maw")
    # La voile-vague : colonnes d'eau, écume au sommet, rouleau d'écume qui s'enroule vers l'avant, ligne de lumière
    n = 12
    for k in range(n):
        y = SAIL[0] + (SAIL[1] - SAIL[0]) * k / (n - 1)
        top = sail_top(y)
        mid = SAIL[2] + (top - SAIL[2]) * (0.5 + 0.08 * math.sin(k * 1.3))
        m.box(f"Body__sailLow{k}", size=(0.52, 0.5, mid - SAIL[2] + 0.1), at=(0, y, (mid + SAIL[2]) / 2), role="waveDeep", chamfer=0.06)
        m.box(f"Body__sail{k}", size=(0.46, 0.5, top - mid), at=(0, y, (top + mid) / 2), role="wave", chamfer=0.06)
        m.box(f"Body__foam{k}", size=(0.6, 0.56, 0.38), at=(0, y, top - 0.1), role="foam", chamfer=0.12)
        m.box(f"BodyGlowA__glint{k}", size=(0.56, 0.44, 0.16), at=(0, y, mid), role="glow")
    for k, (y, z) in enumerate(((2.1, 12.4), (1.5, 12.5), (0.9, 12.25), (0.45, 11.75), (0.3, 11.2))):
        m.box(f"Body__curl{k}", size=(0.46, 0.75, 0.7), at=(0, y, z), role="foam" if k % 2 == 0 else "wave", chamfer=0.18)
    # Coraux à la base de la voile, des deux côtés
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-1.0, 1.0), (0.4, 1.3), (1.8, 0.9))):
            y = y + 0.3 * (s < 0)
            m.beam(f"Body__coral{side}{k}", start=(s * 0.5, y, 6.9), end=(s * 1.0, y - 0.2, 6.9 + h), role="coral", width=0.32, depth=0.32, taper=0.6)
            m.beam(f"Body__coralB{side}{k}", start=(s * 0.75, y - 0.1, 6.9 + h * 0.5), end=(s * 1.3, y + 0.2, 7.2 + h * 0.6), role="coralLight", width=0.24, depth=0.24, taper=0.5)
    # Gros bras à griffe en crochet
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__arm", start=(s * 1.2, -1.8, 5.6), end=(s * 1.45, -2.7, 4.4), role="skin", width=0.6, depth=0.6, chamfer=0.15)
        m.beam(f"Arm{side}__claw", start=(s * 1.45, -2.65, 4.4), end=(s * 1.45, -3.2, 3.9), role="claw", width=0.25, depth=0.25, taper=0.2)
    # Pattes puissantes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.3, 2.2, 2.6), at=(s * 1.4, 0.9, 4.3), role="skin", chamfer=0.55)
        m.beam(f"LegF{side}__shin", start=(s * 1.45, 1.1, 3.4), end=(s * 1.45, 0.55, 0.45), role="skinDark", width=0.85, depth=0.9, chamfer=0.2)
        m.box(f"LegF{side}__foot", size=(1.1, 1.5, 0.5), at=(s * 1.45, 0.1, 0.25), role="skinDark", chamfer=0.18)
        for k, dx in enumerate((-0.32, 0, 0.32)):
            m.box(f"LegF{side}__toe{k}", size=(0.24, 0.45, 0.24), at=(s * 1.45 + dx, -0.78, 0.13), role="claw", chamfer=0.05)
    # Queue et nageoire en pagaie (deux lames d'eau, écume au bord)
    m.beam("Tail__tail", start=(0, 2.8, 5.8), end=(0, 6.0, 5.2), role="skin", width=1.7, depth=1.6, taper=0.7, chamfer=0.45)
    m.beam("TailTip__tail", start=(0, 5.8, 5.25), end=(0, 9.2, 4.8), role="skin", width=1.15, depth=1.1, taper=0.5, chamfer=0.3)
    for k, (y, h) in enumerate(((6.6, 1.0), (7.5, 1.3), (8.4, 1.1))):
        m.box(f"TailTip__fin{k}", size=(0.3, 0.9, h), at=(0, y, 5.4 + h / 2), role="wave" if k % 2 else "waveDeep", chamfer=0.08)
        m.box(f"TailTip__finLow{k}", size=(0.3, 0.9, h * 0.8), at=(0, y, 4.6 - h * 0.4), role="wave" if k % 2 == 0 else "waveDeep", chamfer=0.08)
        m.box(f"TailTip__finFoam{k}", size=(0.4, 0.95, 0.3), at=(0, y, 5.4 + h), role="foam", chamfer=0.1)
    # Gouttes d'eau cachées
    for k, c in enumerate(SPINO_DROPS):
        m.box(f"Drop{k + 1}__blob", size=(0.8, 0.8, 0.8), at=c, role="water", chamfer=0.3)
    return m


# Vert mousse et écorce, jungle préhistorique sur le dos, cascade qui coule de son cou
BRACHIO = dict(
    skin=fur("#5E8C3A"), skinLight=fur("#86B45A"), skinDark=fur("#3F6428"), belly=fur("#C9D9A0"), bark=fur("#7A5232"),
    moss=fur("#4C7A2A"), fern=fur("#3FB847"), fernLight=fur("#8BE05A"), palm=fur("#2E9A44"), palmLight=fur("#58C25A"),
    liana=fur("#3A6B26"), rock=fur("#8C8A80"), water=flat("#4FC8FF"), waterLight=flat("#8FE0FF"), foam=flat("#E8FBFF"), claw=flat("#3A3328"),
    bird=fur("#FF6A3D"), birdWing=fur("#FFC23D"), glow=flat("#BFF6FF"),
)
BRACHIO_BIRDS = ((0.8, -0.5, 7.6), (-0.8, 1.2, 7.6), (0.4, 2.8, 7.6))  # oiseaux cachés dans le corps
BRACHIO_GUSH = ((0.9, -2.6, 7.4), (0.9, -2.2, 7.4), (0.9, -1.8, 7.4))  # grosses gouttes de la cascade, cachées
FALL_X = 1.3  # la cascade coule devant l'épaule gauche


def palm(m, piece, foot, height, lean, tag):
    # Palmier : un tronc penché et cinq palmes qui retombent
    top = (foot[0] + lean[0], foot[1] + lean[1], foot[2] + height)
    m.beam(f"{piece}__trunk{tag}", start=foot, end=top, role="bark", width=0.55, depth=0.55, taper=0.75, chamfer=0.12)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.4
        end = (top[0] + 2.1 * math.cos(a), top[1] + 2.1 * math.sin(a), top[2] - 0.7)
        m.beam(f"{piece}__palm{tag}{k}", start=top, end=end, role="palm" if k % 2 else "palmLight", width=0.75, depth=0.22, taper=0.3, chamfer=0.08)
    m.box(f"{piece}__crown{tag}", size=(0.7, 0.7, 0.5), at=top, role="palm", chamfer=0.2)


def bird(m, piece, c):
    # Petit oiseau caché : corps, ailes, bec
    x, y, z = c
    m.box(f"{piece}__body", size=(0.5, 0.75, 0.45), at=c, role="bird", chamfer=0.15)
    for s in (1, -1):
        m.box(f"{piece}__wing{'ab'[s < 0]}", size=(0.7, 0.45, 0.12), at=(x + s * 0.5, y + 0.05, z + 0.1), role="birdWing", chamfer=0.05)
    m.box(f"{piece}__beak", size=(0.18, 0.25, 0.15), at=(x, y - 0.48, z), role="birdWing")


def forest_brachio():
    # Brachiosaure-forêt (Cosmique, le roi de la zone) : colossal quadrupède, pattes en colonnes (celles de devant plus
    # longues), long cou dressé, petite tête à bosse nasale. Peau vert mousse, ventre clair. Sur son dos pousse une
    # jungle préhistorique : un tapis de mousse, trois palmiers, des fougères et des lianes qui pendent sur les flancs.
    # Une source jaillit à la base du cou : la cascade coule devant l'épaule, une lumière d'eau claire au milieu. Trois
    # oiseaux (Bird1…3) et trois grosses gouttes (Gush1…3) cachés dans le corps : il barrit vers le ciel
    m = new("ForestBrachio", **BRACHIO)  # noqa: F821
    m.box("Body__torso", size=(5.4, 9.0, 4.4), at=(0, 0.5, 7.2), role="skin", chamfer=1.6)
    m.box("Body__belly", size=(4.0, 6.6, 0.5), at=(0, 0.5, 5.1), role="belly", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-1.8, 0.6, 3.0)):
            m.box(f"Body__spot{side}{k}", size=(0.2, 1.1, 0.8), at=(s * 2.66, y, 7.8 - 0.3 * k), role="skinDark", chamfer=0.1)
    # Jungle sur le dos
    m.box("Body__moss", size=(4.4, 7.6, 0.5), at=(0, 0.6, 9.4), role="moss", chamfer=0.2)
    palm(m, "Body", (1.2, -1.6, 9.5), 4.0, (0.3, -0.2), "A")
    palm(m, "Body", (-1.1, 0.9, 9.5), 5.0, (-0.3, 0.2), "B")
    palm(m, "Body", (1.0, 3.2, 9.5), 3.3, (0.2, 0.3), "C")
    for k, (base, tip) in enumerate((((-1.4, -1.8, 9.6), (-2.4, -2.4, 11.0)), ((0.2, 1.8, 9.6), (1.3, 1.2, 10.9)),
                                     ((-1.0, 3.4, 9.6), (-1.9, 4.4, 10.8)), ((0.3, -0.4, 9.6), (-0.4, -0.9, 11.2)))):
        frond(m, "Body", base, tip, 0.35, n=3, tag=str(k))
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((-2.4, 6.6), (0.0, 6.2), (2.6, 6.9))):
            m.beam(f"Body__liana{side}{k}", start=(s * 2.55, y, 9.5), end=(s * 2.8, y + 0.2, z), role="liana", width=0.2, depth=0.2)
            m.box(f"Body__lianaLeaf{side}{k}", size=(0.25, 0.5, 0.35), at=(s * 2.8, y + 0.2, z), role="fernLight", chamfer=0.08)
    # Source et cascade devant l'épaule gauche
    m.box("Body__spring", size=(1.4, 1.2, 0.8), at=(FALL_X, -3.4, 9.9), role="rock", chamfer=0.3)
    m.box("Body__fallLip", size=(1.5, 0.6, 0.35), at=(FALL_X, -4.0, 10.0), role="foam", chamfer=0.12)
    for k in range(5):
        z = 9.4 - 0.95 * k
        m.box(f"Body__fall{k}", size=(1.4 - 0.06 * (k % 2), 0.32, 1.05), at=(FALL_X + 0.05 * (k % 2), -4.05, z), role="water" if k % 2 else "waterLight", chamfer=0.05)
    for k, dx in enumerate((-0.35, 0.3)):
        m.box(f"BodyGlowA__fallLight{k}", size=(0.18, 0.12, 4.2 - 0.8 * k), at=(FALL_X + dx, -4.24, 7.5 + 0.3 * k), role="glow")
    m.box("Body__fallFoam", size=(1.9, 0.9, 0.55), at=(FALL_X, -4.1, 5.0), role="foam", chamfer=0.22)
    # Long cou dressé
    m.beam("Neck__neck", start=(0, -3.0, 8.0), end=(0, -6.4, 16.8), role="skin", width=2.3, depth=2.2, taper=0.62, chamfer=0.55)
    m.beam("Neck__throat", start=(0, -3.9, 7.4), end=(0, -7.1, 16.4), role="belly", width=1.2, depth=0.5, taper=0.7, chamfer=0.15)
    for k in range(4):
        t = 0.2 + 0.2 * k
        m.box(f"Neck__moss{k}", size=(0.9, 0.6, 0.35), at=(0, -3.0 - 3.4 * t + 0.6, 8.0 + 8.8 * t + 0.25), role="moss", chamfer=0.1, rot=(-20, 0, 0))
    # Petite tête à bosse nasale
    m.box("Head__skull", size=(1.8, 2.6, 1.7), at=(0, -7.2, 17.6), role="skin", chamfer=0.6)
    m.box("Head__bump", size=(1.2, 1.2, 1.0), at=(0, -6.8, 18.6), role="skinLight", chamfer=0.4)
    m.box("Head__snout", size=(1.5, 1.3, 1.1), at=(0, -8.6, 17.3), role="skinLight", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.15, 0.15, 0.15), at=(s * 0.3, -6.9, 19.1), role="skinDark")
        m.box(f"Head__leaf{side}", size=(0.3, 0.5, 0.35), at=(s * 0.65, -6.5, 18.5), role="fernLight", chamfer=0.08, rot=(0, s * 25, 0))
    eyes(m, 0.6, -8.5, 18.15, w=0.45, h=0.5)  # noqa: F821
    m.box("Jaw__jaw", size=(1.3, 1.4, 0.4), at=(0, -8.4, 16.65), role="belly", chamfer=0.15)
    # Pattes en colonnes
    for side, s in (("L", 1), ("R", -1)):
        for leg, y, h in (("F", -2.6, 5.4), ("B", 3.4, 5.0)):
            m.box(f"Leg{leg}{side}__leg", size=(1.9, 1.9, h), at=(s * 2.2, y, h / 2), role="skin", chamfer=0.45)
            for k, dx in enumerate((-0.55, 0, 0.55)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.45, 0.3, 0.4), at=(s * 2.2 + dx, y - 0.98, 0.22), role="claw", chamfer=0.07)
    # Queue
    m.beam("Tail__tail", start=(0, 4.6, 7.8), end=(0, 8.0, 6.0), role="skin", width=2.4, depth=2.2, taper=0.6, chamfer=0.55)
    m.beam("TailTip__tail", start=(0, 7.8, 6.1), end=(0, 10.8, 4.4), role="skin", width=1.4, depth=1.3, taper=0.4, chamfer=0.3)
    m.beam("TailTip__liana", start=(0, 9.0, 5.6), end=(0.2, 9.2, 4.2), role="liana", width=0.18, depth=0.18)
    # Oiseaux et grosses gouttes cachés
    for k, c in enumerate(BRACHIO_BIRDS):
        bird(m, f"Bird{k + 1}", c)
    for k, c in enumerate(BRACHIO_GUSH):
        m.box(f"Gush{k + 1}__blob", size=(0.9, 0.9, 0.9), at=c, role="water", chamfer=0.32)
    return m


BUILDERS = {
    "FernCompso": fern_compso, "GeodePachy": geode_pachy, "FlutePara": flute_para, "AmberStego": amber_stego, "BasaltAnky": basalt_anky,
    "StormPtera": storm_ptera, "TideSpino": tide_spino, "ForestBrachio": forest_brachio,
}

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
    "FlutePara": {
        "Body": (0, 0.4, 5.0), "Head": (0, -2.9, 8.2), "ArmL": (1.3, -1.6, 6.0), "ArmR": (-1.3, -1.6, 6.0),
        "LegFL": (1.4, 0.8, 5.4), "LegFR": (-1.4, 0.8, 5.4), "Tail": (0, 2.6, 6.0), "TailTip": (0, 5.4, 5.65),
        **{f"Note{k + 1}": p for k, p in enumerate(PARA_NOTES)},
        **{f"Ring{k + 1}": p for k, p in enumerate(PARA_RINGS)},
    },
    "AmberStego": {
        "Body": (0, 0.6, 4.4), "Head": (0, -3.6, 5.6), "LegFL": (1.7, -2.0, 3.6), "LegFR": (-1.7, -2.0, 3.6),
        "LegBL": (1.9, 2.8, 4.6), "LegBR": (-1.9, 2.8, 4.6), "Tail": (0, 4.2, 6.6), "TailTip": (0, 7.4, 6.05),
        **{f"Spark{k + 1}": (x, yh, 5.6) for k, ((y, x, size), yh) in enumerate(zip(STEGO_PLATES, STEGO_HIDE))},
        **{f"Amber{k + 1}": p for k, p in enumerate(STEGO_AMBER)},
    },
    "BasaltAnky": {
        "Body": (0, 0.3, 3.0), "Head": (0, -3.4, 4.0), "LegFL": (2.1, -2.0, 2.8), "LegFR": (-2.1, -2.0, 2.8),
        "LegBL": (2.1, 2.6, 2.8), "LegBR": (-2.1, 2.6, 2.8), "Tail": (0, 3.8, 4.3), "TailTip": (0, 6.6, 3.85),
        **{f"Splash{k + 1}": p for k, p in enumerate(ANKY_SPLASH)},
    },
    "StormPtera": {
        "Body": (0, 0.2, 4.6), "Head": (0, -1.7, 8.6), "Jaw": (0, -3.0, 8.65), "WingL": (1.15, -0.4, 6.9), "WingR": (-1.15, -0.4, 6.9),
        "WingTipL": (WING_X, WRIST[0], WRIST[1]), "WingTipR": (-WING_X, WRIST[0], WRIST[1]),
        "LegFL": (0.95, 0.6, 4.6), "LegFR": (-0.95, 0.6, 4.6),
        **{f"Bolt{k + 1}": p for k, p in enumerate(PTERA_BOLTS)},
        **{f"Arc{k + 1}": p for k, p in enumerate(PTERA_ARCS)},
    },
    "TideSpino": {
        "Body": (0, 0.4, 4.8), "Head": (0, -2.6, 6.6), "Jaw": (0, -4.3, 7.0), "ArmL": (1.2, -1.8, 5.6), "ArmR": (-1.2, -1.8, 5.6),
        "LegFL": (1.4, 0.9, 5.2), "LegFR": (-1.4, 0.9, 5.2), "Tail": (0, 2.8, 5.8), "TailTip": (0, 5.8, 5.25),
        **{f"Drop{k + 1}": p for k, p in enumerate(SPINO_DROPS)},
    },
    "ForestBrachio": {
        "Body": (0, 0.5, 6.0), "Neck": (0, -3.2, 8.4), "Head": (0, -6.6, 16.8), "Jaw": (0, -7.6, 16.9),
        "LegFL": (2.2, -2.6, 5.2), "LegFR": (-2.2, -2.6, 5.2), "LegBL": (2.2, 3.4, 4.8), "LegBR": (-2.2, 3.4, 4.8),
        "Tail": (0, 4.6, 7.8), "TailTip": (0, 7.8, 6.1),
        **{f"Bird{k + 1}": p for k, p in enumerate(BRACHIO_BIRDS)},
        **{f"Gush{k + 1}": p for k, p in enumerate(BRACHIO_GUSH)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "FernCompso": {"TailTip": "Tail"},
    "GeodePachy": {"Jaw": "Head", "TailTip": "Tail"},
    "FlutePara": {"TailTip": "Tail"},
    "AmberStego": {"TailTip": "Tail"},
    "BasaltAnky": {"TailTip": "Tail"},
    "StormPtera": {"Jaw": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "TideSpino": {"Jaw": "Head", "TailTip": "Tail"},
    "ForestBrachio": {"Head": "Neck", "Jaw": "Head", "TailTip": "Tail"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
