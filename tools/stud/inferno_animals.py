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


# Lutin gris ardoise, gros nez rose, barbe blanche tressée, tablier de cuir, casque de cuivre à lampe jaune
KOB = dict(
    skin=fur("#6F7C8C"), skinLight=fur("#97A3B2"), skinDark=fur("#4E5867"), nose=flat("#C98E9A"), blush=flat("#E89AAA"),
    beard=fur("#F1EEE8"), beardShade=fur("#CFC9C0"), leather=fur("#7A4A2A"), leatherDark=fur("#55321C"), boot=fur("#3E2C22"),
    copper=flat("#D9824A"), copperDark=flat("#9C5530"), iron=flat("#5E636E"), ironLight=flat("#9098A6"), wood=fur("#8A5A34"),
    rock=flat("#6B5A48"), nugget=flat("#C9A040"), glow=flat("#FFD43A"),
)
KOB_HIDE = (0.0, 0.0, 3.2)  # le cœur du ventre, où dorment l'enclume, la pépite, l'or et les étincelles
KOB_GRIP = (-2.7, -1.05, 3.2)  # la main droite, qui tient la pioche
KOB_HAND = (2.65, -0.85, 3.05)  # la main gauche
KOB_TOP = (-2.6, 1.6, 7.3)  # le haut du manche, où est le fer
_kd = [b - a for a, b in zip((-2.75, -1.25, 2.6), KOB_TOP)]
_kn = math.sqrt(sum(x * x for x in _kd))
KOB_PERP = (0.0, -_kd[2] / math.hypot(_kd[1], _kd[2]), _kd[1] / math.hypot(_kd[1], _kd[2]))  # le fer, en travers du manche
KOB_TIP = tuple(c + 2.0 * p for c, p in zip(KOB_TOP, KOB_PERP))  # la pointe qui frappe


def forge_kobold():
    # Kobold des forges (Divin) : petit lutin des mines trapu et rond, peau gris ardoise, gros nez rose, sourcils et
    # barbe blanche en deux tresses baguées de cuivre, oreilles pointues. Tablier de cuir brun à poche, grosses bottes.
    # Casque de mineur en cuivre dont la lampe brille jaune. Main droite : une pioche posée sur l'épaule (Pick, tenue par
    # ArmR). Cachées dans le ventre : sa petite enclume (Anvil), une pépite de minerai (Nugget), la même changée en or
    # brillant (Gold) et six étincelles (Spark1…6)
    m = new("ForgeKobold", **KOB)  # noqa: F821
    # Ventre en tonneau, ceinture, tablier
    for k, (z, h, a, b) in enumerate(((1.8, 0.9, 1.7, 2.15), (2.7, 1.5, 2.2, 2.25), (4.2, 0.9, 2.25, 1.7))):
        m.prism(f"Body__ball{k}", radius=a, height=h, at=(0, 0, z + h / 2), role="skin", sides=8, turn=22.5, taper=b / a)
    m.prism("Body__belt", radius=2.32, height=0.45, at=(0, 0, 3.1), role="leatherDark", sides=8, turn=22.5)
    m.box("Body__buckle", size=(0.7, 0.3, 0.6), at=(0, -2.25, 3.1), role="copper", chamfer=0.1)
    m.box("Body__apron", size=(2.7, 0.35, 1.9), at=(0, -2.02, 2.05), role="leather", chamfer=0.3)
    m.box("Body__bib", size=(1.9, 0.3, 1.2), at=(0, -2.08, 3.95), role="leather", chamfer=0.25)
    m.box("Body__pocket", size=(0.95, 0.2, 0.7), at=(0.6, -2.24, 2.1), role="leatherDark", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__strap{side}", start=(s * 0.75, -2.05, 4.45), end=(s * 1.15, -0.9, 5.05), role="leatherDark", width=0.35, depth=0.25)
    # Grosse tête, gros nez, barbe tressée
    m.box("Head__skull", size=(4.2, 3.6, 3.4), at=(0, -0.1, 6.55), role="skin", chamfer=1.1)
    eyes(m, 0.9, -1.9, 7.05, w=0.8, h=0.95)  # noqa: F821
    m.box("Head__nose", size=(1.35, 1.0, 1.15), at=(0, -2.2, 6.3), role="nose", chamfer=0.42)
    m.box("Head__beard", size=(2.9, 0.9, 1.5), at=(0, -1.75, 5.05), role="beard", chamfer=0.42)
    m.box("Head__beardLow", size=(2.1, 0.8, 0.8), at=(0, -1.85, 4.15), role="beardShade", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.2, 0.45, 0.45), at=(s * 0.95, -1.9, 7.85), role="beard", chamfer=0.15, rot=(0, -s * 10, 0))
        m.box(f"Head__cheek{side}", size=(0.7, 0.2, 0.45), at=(s * 1.5, -1.88, 6.35), role="blush", chamfer=0.08)
        m.beam(f"Head__stache{side}", start=(s * 0.25, -2.45, 5.85), end=(s * 1.35, -2.1, 5.5), role="beard", width=0.62, depth=0.5, taper=0.55, chamfer=0.12)
        m.beam(f"Head__braid{side}", start=(s * 0.5, -2.05, 4.3), end=(s * 0.56, -2.2, 3.3), role="beard", width=0.45, depth=0.45, taper=0.6, chamfer=0.1)
        m.box(f"Head__band{side}", size=(0.56, 0.56, 0.22), at=(s * 0.55, -2.17, 3.6), role="copper", chamfer=0.05)
        m.beam(f"Head__ear{side}", start=(s * 2.0, -0.1, 6.7), end=(s * 3.15, 0.3, 7.3), role="skin", width=0.9, depth=0.42, taper=0.2, chamfer=0.1)
    # Casque de mineur et sa lampe
    m.prism("Head__brim", radius=2.35, height=0.3, at=(0, -0.1, 8.1), role="copperDark", sides=8, turn=22.5)
    m.prism("Head__dome", radius=2.15, height=1.0, at=(0, -0.05, 8.75), role="copper", sides=8, turn=22.5, taper=0.85)
    m.prism("Head__crown", radius=1.83, height=0.55, at=(0, -0.05, 9.5), role="copper", sides=8, turn=22.5, taper=0.55)
    m.box("Head__knob", size=(0.6, 0.6, 0.3), at=(0, -0.05, 9.85), role="copperDark", chamfer=0.1)
    m.box("Head__lampBox", size=(1.2, 0.7, 1.05), at=(0, -2.05, 8.75), role="copperDark", chamfer=0.2)
    m.box("HeadGlowA__lamp", size=(0.85, 0.3, 0.75), at=(0, -2.45, 8.75), role="glow", chamfer=0.15)
    # Bras : le gauche libre, le droit tient la pioche
    m.beam("ArmL__arm", start=(1.95, -0.2, 4.7), end=(2.6, -0.7, 3.4), role="skin", width=0.8, depth=0.8, chamfer=0.2)
    m.box("ArmL__hand", size=(1.0, 1.0, 0.95), at=KOB_HAND, role="skinLight", chamfer=0.3)
    m.beam("ArmR__arm", start=(-1.95, -0.2, 4.7), end=(-2.6, -0.85, 3.5), role="skin", width=0.8, depth=0.8, chamfer=0.2)
    m.box("ArmR__hand", size=(1.0, 1.0, 1.0), at=KOB_GRIP, role="skinLight", chamfer=0.3)
    # La pioche : manche de bois, fer en travers, une pointe devant, un tranchant derrière
    m.beam("Pick__handle", start=(-2.75, -1.25, 2.6), end=KOB_TOP, role="wood", width=0.34, depth=0.34)
    m.box("Pick__ferrule", size=(0.5, 0.5, 0.5), at=tuple(t - 0.45 * d / _kn for t, d in zip(KOB_TOP, _kd)), role="copperDark", chamfer=0.08)
    m.box("Pick__socket", size=(0.6, 0.72, 0.72), at=KOB_TOP, role="iron", chamfer=0.12)
    m.beam("Pick__spike", start=KOB_TOP, end=KOB_TIP, role="ironLight", width=0.5, depth=0.5, taper=0.18, chamfer=0.08)
    m.beam("Pick__blade", start=KOB_TOP, end=tuple(c - 1.45 * p for c, p in zip(KOB_TOP, KOB_PERP)), role="iron", width=0.32, depth=0.6, taper=0.55, chamfer=0.06)
    # Jambes courtes, grosses bottes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(1.0, 1.0, 1.0), at=(s * 0.9, 0.1, 1.5), role="skinDark", chamfer=0.25)
        m.box(f"LegF{side}__cuff", size=(1.2, 1.2, 0.35), at=(s * 0.9, 0.1, 0.95), role="leatherDark", chamfer=0.1)
        m.box(f"LegF{side}__boot", size=(1.3, 1.9, 0.8), at=(s * 0.95, -0.3, 0.4), role="boot", chamfer=0.25)
    # Cachées dans le ventre : l'enclume, la pépite, l'or, les étincelles
    hx, hy, hz = KOB_HIDE
    m.box("Anvil__base", size=(1.5, 1.0, 0.35), at=(hx, hy, hz - 0.52), role="iron", chamfer=0.08)
    m.box("Anvil__waist", size=(0.8, 0.6, 0.55), at=(hx, hy, hz - 0.07), role="iron", chamfer=0.05)
    m.box("Anvil__top", size=(2.0, 1.0, 0.45), at=(hx, hy, hz + 0.43), role="ironLight", chamfer=0.08)
    m.beam("Anvil__horn", start=(hx - 0.95, hy, hz + 0.48), end=(hx - 1.7, hy, hz + 0.52), role="ironLight", width=0.42, depth=0.42, taper=0.2)
    m.box("Nugget__rock", size=(0.72, 0.66, 0.6), at=KOB_HIDE, role="rock", chamfer=0.2)
    for k, (dx, dz) in enumerate(((0.22, 0.12), (-0.18, -0.1))):
        m.box(f"Nugget__fleck{k}", size=(0.28, 0.12, 0.22), at=(hx + dx, hy - 0.32, hz + dz), role="nugget")
    m.box("Gold__core", size=(0.2, 0.2, 0.2), at=KOB_HIDE, role="nugget")
    m.box("GoldGlowA__nugget", size=(0.8, 0.72, 0.66), at=KOB_HIDE, role="glow", chamfer=0.22)
    for k in range(6):
        m.box(f"Spark{k + 1}__core", size=(0.16, 0.16, 0.16), at=KOB_HIDE, role="nugget")
        m.box(f"Spark{k + 1}GlowA__spark", size=(0.38, 0.38, 0.38), at=KOB_HIDE, role="glow", chamfer=0.05, rot=(45, 0, 45))
    return m


def cloth(color):
    # Tissu lisse, sans tenons : la cape et la capuche
    return dict(color=color, noise=0.02, shade=0.1, top=0.05, studs=False)


# Cape violet profond en lambeaux, capuche noire et yeux violets, barque de bois sombre, lanterne à flamme violette
FERRY = dict(
    cape=cloth("#5A2D91"), capeDark=cloth("#3B1A63"), capeLight=cloth("#7E4DBF"), hood=cloth("#221B2E"), glove=flat("#2B2236"),
    wood=fur("#4B3A4F"), woodLight=fur("#6C5670"), woodDark=fur("#2F2434"), iron=flat("#3A3542"), mist=flat("#C9B8E0"),
    mistLight=flat("#E6DCF2"), glow=flat("#C06BFF"), soul=flat("#F0DCFF"),
)
FERRY_HIDE = (0.0, 0.8, 4.0)  # le dedans de la robe, où dorment les âmes et les bouffées de brume
FERRY_OAR = (-2.5, -0.4, 4.3)  # la main droite, qui tient la rame
FERRY_HAND = (2.45, -0.85, 4.4)  # la main gauche, qui tient le bâton
FERRY_HOOK = (0.65, -5.45, 7.25)  # le crochet du bâton, où pend la lanterne
FERRY_FLAME = (0.65, -5.45, 6.05)


def _line(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def styx_ferryman():
    # Passeur du Styx (Oméga) : silhouette encapuchonnée debout dans sa barque. Pas de crâne : sous la capuche noire, il
    # n'y a que le noir et deux yeux violets qui brillent. Grande cape violet profond en lambeaux, petite pèlerine aux
    # bords déchirés, gants sombres. Barque de bois sombre à l'étrave recourbée en volute, posée sur un nuage de brume
    # (Ledge, qui reste au sol). Main droite : une longue rame sur le côté (Oar, tenue par ArmR). Main gauche : un bâton
    # à crosse qui avance au-dessus de la proue, où pend une lanterne à flamme violette (Lantern, tenue par ArmL).
    # Cachées dans la robe : cinq âmes-lucioles (Soul1…5) et quatre bouffées de brume (Puff1…4)
    m = new("StyxFerryman", **FERRY)  # noqa: F821
    # Le nuage de brume sous la barque
    clouds = (
        (0, -3.3, 3.0, 2.6, 0.8, "mist"), (0, -0.9, 3.4, 2.8, 0.9, "mistLight"), (0, 1.5, 3.4, 2.8, 0.85, "mist"),
        (0, 3.7, 3.0, 2.2, 0.75, "mistLight"), (1.85, -2.1, 1.6, 2.2, 0.6, "mistLight"), (-1.85, 0.6, 1.6, 2.4, 0.6, "mist"),
        (1.85, 2.6, 1.6, 2.0, 0.55, "mist"), (-1.95, -2.7, 1.4, 1.8, 0.5, "mistLight"), (0, -5.0, 1.8, 1.4, 0.55, "mistLight"),
    )
    for k, (x, y, w, l, h, role) in enumerate(clouds):
        m.box(f"Ledge__cloud{k}", size=(w, l, h), at=(x, y, h / 2), role=role, chamfer=0.3)
    # La coque
    m.box("Body__keel", size=(2.2, 6.8, 0.8), at=(0, 0.3, 0.85), role="woodDark", chamfer=0.3)
    m.beam("Body__forefoot", start=(0, -3.0, 0.9), end=(0, -4.7, 1.3), role="woodDark", width=1.5, depth=0.8, taper=0.45, chamfer=0.15)
    m.box("Body__floor", size=(2.8, 7.4, 0.3), at=(0, 0.3, 1.4), role="woodDark")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__plankLow{side}", size=(0.45, 7.2, 0.8), at=(s * 1.35, 0.4, 1.3), role="wood", chamfer=0.12, rot=(0, s * 22, 0))
        m.box(f"Body__plankHigh{side}", size=(0.45, 7.6, 0.8), at=(s * 1.65, 0.3, 2.0), role="woodLight", chamfer=0.12, rot=(0, s * 22, 0))
        m.beam(f"Body__rim{side}", start=(s * 1.85, -3.4, 2.45), end=(s * 1.85, 4.1, 2.45), role="woodDark", width=0.45, depth=0.45, chamfer=0.1)
        m.beam(f"Body__bow{side}", start=(s * 1.55, -3.2, 1.75), end=(s * 0.15, -4.9, 2.05), role="woodLight", width=0.5, depth=1.3, chamfer=0.12)
        m.beam(f"Body__bowRim{side}", start=(s * 1.85, -3.4, 2.45), end=(s * 0.15, -5.0, 2.7), role="woodDark", width=0.45, depth=0.45, chamfer=0.1)
        for k, y in enumerate((-1.8, 1.6)):
            m.box(f"Body__rib{side}{k}", size=(0.5, 0.35, 1.1), at=(s * 1.62, y, 2.0), role="woodDark", rot=(0, s * 22, 0))
    m.box("Body__stern", size=(3.6, 0.5, 1.8), at=(0, 4.2, 1.7), role="wood", chamfer=0.15)
    m.box("Body__sternRim", size=(3.9, 0.6, 0.4), at=(0, 4.2, 2.6), role="woodDark", chamfer=0.1)
    # L'étrave qui monte et s'enroule en volute
    m.beam("Body__post0", start=(0, -4.6, 1.0), end=(0, -5.25, 2.9), role="woodDark", width=0.62, depth=0.62, chamfer=0.12)
    m.beam("Body__post1", start=(0, -5.25, 2.8), end=(0, -5.2, 4.1), role="woodDark", width=0.55, depth=0.55, chamfer=0.12)
    m.beam("Body__post2", start=(0, -5.2, 4.0), end=(0, -4.6, 4.65), role="woodDark", width=0.48, depth=0.48, chamfer=0.1)
    m.beam("Body__post3", start=(0, -4.65, 4.65), end=(0, -4.3, 4.15), role="woodDark", width=0.4, depth=0.4, taper=0.6, chamfer=0.08)
    # La robe, debout dans la barque
    for k, (z, h, a, b, role) in enumerate(((1.5, 1.1, 1.3, 1.3, "capeDark"), (2.6, 2.0, 1.75, 1.6, "cape"), (4.6, 1.6, 1.6, 1.4, "cape"))):
        m.prism(f"Body__robe{k}", radius=a, height=h, at=(0, 0.8, z + h / 2), role=role, sides=8, turn=22.5, taper=b / a)
    m.box("Body__slit", size=(0.3, 0.2, 3.4), at=(0, -0.68, 4.0), role="capeDark")
    m.prism("Body__cord", radius=1.68, height=0.3, at=(0, 0.8, 4.45), role="capeLight", sides=8, turn=22.5)
    m.beam("Body__drape", start=(0, 2.25, 6.3), end=(0, 2.55, 2.6), role="capeDark", width=2.9, depth=0.45, taper=0.85, chamfer=0.15)
    for k, x in enumerate((-1.2, -0.4, 0.4, 1.2)):
        m.beam(f"Body__tatter{k}", start=(x, 2.4, 2.7), end=(x + 0.1, 2.5, 1.9 + 0.25 * (k % 2)), role="capeDark", width=0.75, depth=0.4, taper=0.1)
    # La pèlerine aux bords déchirés
    m.prism("Body__capelet", radius=2.0, height=0.9, at=(0, 0.8, 6.15), role="cape", sides=8, turn=22.5, taper=0.8)
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        if abs(math.sin(a)) > 0.9 and math.sin(a) < 0:
            continue  # pas devant le visage
        x, y = 1.95 * math.cos(a), 0.8 + 1.95 * math.sin(a)
        m.beam(f"Body__rag{k}", start=(x, y, 5.85), end=(x * 1.05, y + 0.05 * math.sin(a), 5.05 + 0.2 * (k % 2)), role="capeDark", width=0.7, depth=0.35, taper=0.1)
    # La capuche, le noir dedans, les yeux violets
    m.prism("Head__cowl", radius=1.95, height=1.5, at=(0, 0.6, 7.15), role="hood", sides=8, turn=22.5, taper=0.92)
    m.prism("Head__hood", radius=1.8, height=1.5, at=(0, 0.7, 8.6), role="hood", sides=8, turn=22.5, taper=0.55)
    m.box("Head__lip", size=(2.5, 0.7, 0.55), at=(0, -0.95, 8.85), role="hood", chamfer=0.25)
    m.beam("Head__tip0", start=(0, 0.9, 9.2), end=(0, 1.9, 10.0), role="hood", width=1.0, depth=1.0, taper=0.55, chamfer=0.15)
    m.beam("Head__tip1", start=(0, 1.85, 9.95), end=(0, 2.7, 9.5), role="hood", width=0.55, depth=0.55, taper=0.3, chamfer=0.08)
    m.box("Head__void", size=(1.9, 0.4, 1.7), at=(0, -1.05, 7.55), role="ink", chamfer=0.35)
    m.box("Head__arch", size=(1.1, 0.4, 0.55), at=(0, -1.05, 8.5), role="ink", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.45, 0.25, 0.55), at=(s * 0.45, -1.27, 7.75), role="glow", chamfer=0.12)
    # Bras droit et la rame, sur le côté
    m.beam("ArmR__sleeve", start=(-1.55, 0.8, 6.1), end=(-2.4, -0.2, 4.75), role="cape", width=1.15, depth=1.15, chamfer=0.3)
    m.box("ArmR__cuff", size=(1.35, 1.35, 0.55), at=(-2.45, -0.3, 4.6), role="capeDark", chamfer=0.15, rot=(-25, 0, 0))
    m.box("ArmR__hand", size=(0.8, 0.8, 0.8), at=FERRY_OAR, role="glove", chamfer=0.25)
    top, d = (-2.2, -1.4, 6.6), (-0.3, 1.0, -2.3)
    m.beam("Oar__shaft", start=top, end=tuple(h + 1.48 * v for h, v in zip(FERRY_OAR, d)), role="woodDark", width=0.3, depth=0.3)
    m.box("Oar__knob", size=(0.45, 0.45, 0.4), at=top, role="iron", chamfer=0.1)
    m.beam("Oar__blade", start=tuple(h + 1.2 * v for h, v in zip(FERRY_OAR, d)), end=tuple(h + 1.75 * v for h, v in zip(FERRY_OAR, d)), role="woodLight", width=0.24, depth=0.95, taper=0.85, chamfer=0.08)
    # Bras gauche, le bâton à crosse et la lanterne
    m.beam("ArmL__sleeve", start=(1.55, 0.8, 6.1), end=(2.35, -0.6, 4.9), role="cape", width=1.15, depth=1.15, chamfer=0.3)
    m.box("ArmL__cuff", size=(1.35, 1.35, 0.55), at=(2.4, -0.7, 4.75), role="capeDark", chamfer=0.15, rot=(-25, 0, 0))
    m.box("ArmL__hand", size=(0.8, 0.8, 0.8), at=FERRY_HAND, role="glove", chamfer=0.25)
    staff_top = (0.9, -4.3, 7.6)
    m.beam("ArmL__staff", start=_line(FERRY_HAND, staff_top, -0.3), end=staff_top, role="woodDark", width=0.32, depth=0.32)
    m.beam("ArmL__crook0", start=staff_top, end=(0.75, -5.0, 7.85), role="woodDark", width=0.3, depth=0.3)
    m.beam("ArmL__crook1", start=(0.75, -5.0, 7.85), end=(0.65, -5.45, 7.4), role="woodDark", width=0.28, depth=0.28)
    m.box("ArmL__hook", size=(0.22, 0.22, 0.35), at=(0.65, -5.45, 7.3), role="iron")
    lx, ly, lz = FERRY_FLAME
    m.box("Lantern__bail", size=(0.2, 0.55, 0.2), at=(lx, ly, 7.12), role="iron")
    m.prism("Lantern__cap", radius=0.62, height=0.35, at=(lx, ly, 6.85), role="iron", sides=8, turn=22.5, taper=0.45)
    m.prism("Lantern__base", radius=0.62, height=0.3, at=(lx, ly, 5.35), role="iron", sides=8, turn=22.5)
    for k, (dx, dy) in enumerate(((0.42, 0.42), (-0.42, 0.42), (0.42, -0.42), (-0.42, -0.42))):
        m.beam(f"Lantern__bar{k}", start=(lx + dx, ly + dy, 5.45), end=(lx + dx, ly + dy, 6.72), role="iron", width=0.14, depth=0.14)
    m.box("LanternGlowA__flame", size=(0.62, 0.62, 1.15), at=FERRY_FLAME, role="glow", chamfer=0.2)
    # Cachées dans la robe
    for k in range(5):
        m.box(f"Soul{k + 1}__core", size=(0.16, 0.16, 0.16), at=FERRY_HIDE, role="capeDark")
        m.box(f"Soul{k + 1}GlowA__orb", size=(0.48, 0.48, 0.48), at=FERRY_HIDE, role="soul", chamfer=0.14, rot=(45, 0, 45))
    for k in range(4):
        m.box(f"Puff{k + 1}__mist", size=(1.0, 1.0, 0.8), at=FERRY_HIDE, role="mistLight", chamfer=0.32)
    return m


# Cheval noir charbon, crinière, queue et sabots en flammes rouge sang, yeux rouges incandescents
NIGHT = dict(
    coat=cloth("#2B2631"), coatLight=cloth("#4A4352"), coatDark=cloth("#1D1922"), muzzle=flat("#16131A"), hoof=flat("#4B4652"),
    flame=flat("#FF2E2E"), core=flat("#FFB070"), eye=flat("#FF3030"), smoke=flat("#6A6370"), horn=flat("#141116"),
    fang=flat("#F4ECDD"),
)
# La robe noire prend la mutation (le bout du nez, les orbites et l'encre restent noirs)
FREE["Nightmare"] = lambda c: c.max(-1) > 0.14  # noqa: F821
NIGHT_HIDE = (0.0, 0.3, 5.6)  # le cœur du ventre, où dorment les empreintes de feu
NIGHT_HEAD = (0.0, -4.6, 9.9)  # le cœur de la tête, où dort la fumée des naseaux
NIGHT_LEGS = {"F": (1.15, -2.0), "B": (1.2, 2.6)}


FLAMES = [0]  # numéro de la prochaine langue de feu


def flame(m, piece, start, end, width, core=True, bend=(0, 0.9, 0)):
    # Langue de feu qui ondule : une base large qui monte, une pointe qui se couche (bend : vers où), le pied clair
    # (le cœur, plus large en bas, qui s'efface en montant)
    FLAMES[0] += 1
    n = FLAMES[0]
    mid = tuple(a + (b - a) * 0.55 for a, b in zip(start, end))
    tip = tuple(b + k * math.dist(start, end) * 0.45 for b, k in zip(end, bend))
    m.beam(f"{piece}GlowA__flame{n}", start=start, end=mid, role="flame", width=width, depth=width, taper=0.72, chamfer=width * 0.14)
    m.beam(f"{piece}GlowA__tip{n}", start=mid, end=tip, role="flame", width=width * 0.74, depth=width * 0.74, taper=0.12, chamfer=width * 0.1)
    if core:
        low = tuple(a + (b - a) * 0.6 for a, b in zip(start, mid))
        m.beam(f"{piece}GlowB__core{n}", start=start, end=low, role="core", width=width * 1.06, depth=width * 1.06, taper=0.62, chamfer=width * 0.14)


def nightmare():
    # Cauchemar (Oméga) : féroce. Un cheval noir charbon, élancé et musclé (pas le cheval trapu du Cavalier sans tête) :
    # longues pattes, poitrail large, croupe ronde, tête longue et anguleuse. Yeux rouges incandescents en amande sous
    # des sourcils froncés, naseaux qui rougeoient, oreilles couchées en arrière. Crinière, toupet, queue et sabots en
    # flammes rouge sang au cœur clair ; fêlures de braise sur l'épaule et le flanc. Cachées : six empreintes de fer à
    # cheval en feu (Print1…6) dans le ventre, quatre bouffées de fumée (Puff1…4) dans la tête
    m = new("Nightmare", **NIGHT)  # noqa: F821
    FLAMES[0] = 0
    # Corps : poitrail, tonneau, croupe ronde, dos plus clair
    m.box("Body__barrel", size=(3.0, 6.4, 2.8), at=(0, 0.3, 5.7), role="coat", chamfer=1.0)
    m.box("Body__chest", size=(3.0, 1.9, 3.1), at=(0, -2.5, 5.95), role="coat", chamfer=0.95)
    m.box("Body__rump", size=(3.2, 2.6, 2.7), at=(0, 2.8, 6.25), role="coat", chamfer=1.0)
    # Encolure arquée qui monte vers l'avant
    m.beam("Body__neck", start=(0, -2.3, 6.4), end=(0, -3.9, 9.5), role="coat", width=1.9, depth=2.2, taper=0.82, chamfer=0.6)
    # Fêlures de braise sur l'épaule et le flanc
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, a, n) in enumerate(((-2.1, 6.4, 35, 1.1), (-1.6, 5.7, -30, 0.9), (1.3, 6.1, 20, 1.0), (1.85, 5.35, -40, 0.8))):
            m.box(f"BodyGlowA__crack{side}{k}", size=(0.14, n, 0.16), at=(s * 1.52, y, z), role="flame", rot=(a, 0, 0))
    # Crinière en flammes le long de l'encolure : des langues qui montent et se couchent en arrière, en quinconce
    for k in range(6):
        u = k / 5
        y0, z0, x0 = -3.75 + 1.55 * u, 9.6 - 2.9 * u, 0.25 * (-1) ** k
        flame(m, "Body", (x0, y0 + 0.35, z0 + 0.1), (x0 * 1.6, y0 + 0.9, z0 + 1.9 - 0.5 * u), 1.25 - 0.15 * u, bend=(0.1 * (-1) ** k, 1.0, -0.15))
    # Tête longue et anguleuse : front, chanfrein qui descend, bout du nez noir
    m.box("Head__brow", size=(2.1, 2.3, 2.0), at=(0, -4.4, 10.05), role="coat", chamfer=0.6)
    m.box("Head__cheek", size=(1.95, 1.8, 1.5), at=(0, -4.55, 9.15), role="coat", chamfer=0.55)
    m.beam("Head__face", start=(0, -5.1, 10.2), end=(0, -6.85, 9.25), role="coat", width=1.6, depth=1.75, taper=0.88, chamfer=0.45)
    m.box("Head__muzzle", size=(1.6, 1.45, 1.4), at=(0, -7.0, 8.95), role="muzzle", chamfer=0.45)
    # Gueule ouverte qui gronde : mâchoire basse, crocs, le fond qui rougeoie
    m.box("Head__maw", size=(1.3, 1.4, 0.36), at=(0, -6.9, 8.2), role="ink")
    m.box("HeadGlowA__throat", size=(1.05, 0.2, 0.26), at=(0, -7.52, 8.2), role="eye")
    m.box("Head__jaw", size=(1.45, 1.6, 0.55), at=(0, -6.75, 7.85), role="muzzle", chamfer=0.2)
    m.beam("Head__jawline", start=(0, -6.1, 7.95), end=(0, -4.7, 8.65), role="coat", width=1.3, depth=0.6, chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__nostril{side}", size=(0.34, 0.2, 0.3), at=(s * 0.42, -7.72, 9.15), role="eye", chamfer=0.05)
        # Yeux en amande qui brûlent, sourcils froncés vers le chanfrein
        m.beam(f"Head__fang{side}", start=(s * 0.47, -7.58, 8.38), end=(s * 0.45, -7.62, 7.75), role="fang", width=0.26, depth=0.24, taper=0.15, chamfer=0.03)
        # Yeux en amande qui brûlent, très inclinés, sous une arcade lourde qui avance
        m.box(f"Head__socket{side}", size=(0.3, 1.25, 0.72), at=(s * 1.0, -5.25, 10.18), role="ink", chamfer=0.1, rot=(-26, 0, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.3, 1.1, 0.42), at=(s * 1.06, -5.3, 10.15), role="eye", chamfer=0.08, rot=(-26, 0, 0))
        m.box(f"Head__frown{side}", size=(0.62, 1.4, 0.45), at=(s * 0.95, -5.3, 10.72), role="coatDark", chamfer=0.1, rot=(-32, 0, s * 10))
        # Fêlure de braise sur la joue
        m.box(f"HeadGlowA__crack{side}", size=(0.14, 0.75, 0.14), at=(s * 0.83, -6.05, 9.55), role="flame", rot=(35, 0, 0))
        # Cornes noires recourbées vers l'arrière, oreilles couchées derrière elles
        m.beam(f"Head__horn{side}", start=(s * 0.6, -4.75, 10.85), end=(s * 0.95, -4.25, 12.1), role="horn", width=0.6, depth=0.6, taper=0.6, chamfer=0.1)
        m.beam(f"Head__hornTip{side}", start=(s * 0.95, -4.25, 12.05), end=(s * 1.15, -3.1, 12.6), role="horn", width=0.36, depth=0.36, taper=0.12, chamfer=0.05)
        m.beam(f"Head__ear{side}", start=(s * 0.75, -3.7, 10.75), end=(s * 1.05, -2.8, 11.35), role="coat", width=0.55, depth=0.4, taper=0.2, chamfer=0.1)
    flame(m, "Head", (0, -4.45, 10.85), (0, -4.6, 12.0), 0.95, bend=(0, -0.7, 0.2))
    flame(m, "Head", (0, -3.75, 10.8), (0, -3.4, 12.2), 0.95, bend=(0, 0.9, 0))
    # Pattes longues : avant-bras, genou, canon fin, sabot de fer ; cuisses arrière musclées, jarret en arrière
    for side, s in (("L", 1), ("R", -1)):
        for end, (x, y) in NIGHT_LEGS.items():
            L, x = f"Leg{end}{side}", s * x
            if end == "F":
                m.beam(f"{L}__arm", start=(x, y, 5.4), end=(x, y - 0.05, 2.8), role="coat", width=1.15, depth=1.3, taper=0.8, chamfer=0.3)
                m.box(f"{L}__knee", size=(1.05, 1.15, 0.8), at=(x, y - 0.05, 2.75), role="coatLight", chamfer=0.3)
                m.beam(f"{L}__cannon", start=(x, y - 0.05, 2.5), end=(x, y - 0.1, 0.9), role="coat", width=0.8, depth=0.9, chamfer=0.2)
            else:
                m.box(f"{L}__thigh", size=(1.35, 2.4, 2.6), at=(x, y + 0.1, 5.35), role="coat", chamfer=0.65)
                m.beam(f"{L}__gaskin", start=(x, y + 0.3, 4.4), end=(x, y + 0.75, 2.6), role="coat", width=1.0, depth=1.2, taper=0.75, chamfer=0.25)
                m.box(f"{L}__hock", size=(0.95, 1.0, 0.75), at=(x, y + 0.7, 2.55), role="coatLight", chamfer=0.28)
                m.beam(f"{L}__cannon", start=(x, y + 0.6, 2.4), end=(x, y + 0.05, 0.9), role="coat", width=0.8, depth=0.9, chamfer=0.2)
            hy = y - 0.1 if end == "F" else y + 0.02
            m.box(f"{L}__hoof", size=(1.15, 1.3, 0.75), at=(x, hy, 0.375), role="hoof", chamfer=0.16)
            # Sabot en feu : couronne de flammes, deux langues qui montent en arrière
            m.box(f"{L}GlowB__ringCore", size=(1.24, 1.39, 0.28), at=(x, hy, 0.86), role="core", chamfer=0.1)
            m.box(f"{L}GlowA__ring", size=(1.18, 1.33, 0.36), at=(x, hy, 1.16), role="flame", chamfer=0.12)
            for k, (dx, dy, h) in enumerate(((0.4, -0.35, 0.85), (0.45, 0.35, 1.05), (-0.42, 0.1, 0.75), (0.0, 0.5, 0.95))):
                m.beam(f"{L}GlowA__lick{k}", start=(x + s * dx, hy + dy, 1.1), end=(x + s * dx * 1.35, hy + dy + 0.45, 1.1 + h), role="flame", width=0.48, depth=0.48, taper=0.15, chamfer=0.06)
    # Queue en flammes qui flotte en arrière et monte
    m.beam("Tail__root", start=(0, 3.9, 6.9), end=(0, 4.5, 6.6), role="coatDark", width=0.8, depth=0.8, chamfer=0.2)
    flame(m, "Tail", (0, 4.3, 6.75), (0, 5.4, 8.4), 1.35, bend=(0, 1.0, 0.1))
    for side, s in (("L", 1), ("R", -1)):
        flame(m, "Tail", (s * 0.2, 4.4, 6.55), (s * 0.7, 5.8, 7.3), 1.0, bend=(s * 0.3, 1.0, -0.2))
    # Cachées : empreintes de fer à cheval en feu, fumée des naseaux
    hx, hy, hz = NIGHT_HIDE
    for k in range(6):
        P = f"Print{k + 1}"
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"{P}GlowA__arm{side}", size=(0.36, 1.35, 0.14), at=(hx + s * 0.62, hy + 0.12, hz), role="flame")
        m.box(f"{P}GlowA__toe", size=(1.6, 0.36, 0.14), at=(hx, hy - 0.6, hz), role="flame")
        m.box(f"{P}GlowB__embers", size=(0.88, 1.0, 0.1), at=(hx, hy + 0.05, hz - 0.01), role="core")
        m.box(f"{P}__base", size=(0.5, 0.6, 0.06), at=(hx, hy + 0.05, hz - 0.06), role="coatDark")  # la pièce non lumineuse
    for k in range(4):
        m.box(f"Puff{k + 1}__smoke", size=(0.75, 0.75, 0.65), at=NIGHT_HEAD, role="smoke", chamfer=0.25)
    return m


# Géant à la peau lisse bleu-gris de pierre, un seul grand œil, barbe noire, tablier de cuir, brassards de bronze ; la tête
# du marteau rougeoie blanc chaud
CYC = dict(
    skin=cloth("#7D8B9E"), skinLight=cloth("#A5B1C0"), skinDark=cloth("#5A6677"), hair=flat("#25212A"), leather=fur("#6B4128"),
    leatherDark=flat("#4A2B1A"), bronze=flat("#C58B3C"), bronzeDark=flat("#8E5F24"), sclera=flat("#FFF8EE"), iris=flat("#E0461E"),
    tusk=flat("#F2E6C8"), scar=flat("#B98E96"),
    mouth=flat("#3A2228"), boot=flat("#3B2A22"), wood=fur("#7A5232"),
    iron=flat("#4C4F58"), ironLight=flat("#727782"), hot=flat("#FFD49A"), bolt=flat("#FFF6C8"), spark=flat("#FFF1D0"),
)
CYC_HIDE = (0.0, 0.0, 5.0)  # le cœur du ventre, où dorment le métal et les étincelles
CYC_BOLT = (0.0, 0.0, 6.0)  # le milieu du ventre et du torse, où dort l'éclair
CYC_GRIP = (-3.65, -0.75, 3.1)  # le poing droit qui tient le marteau
CYC_HAND = (3.65, -0.75, 3.1)  # le poing gauche


def forge_cyclops():
    # Cyclope forgeron (Cosmique) : féroce. Un géant trapu et massif, peau bleu-gris de pierre, tête enfoncée entre
    # d'énormes épaules ; un seul grand œil au milieu du visage sous un sourcil noir froncé, gros nez, barbe noire courte,
    # deux dents qui dépassent, chignon noir. Bras énormes qui pendent jusqu'aux genoux, brassards de bronze rivetés ;
    # tablier de cuir sur un pagne, ceinture à boucle de bronze, bottes. Dans la main droite, un gros marteau dont la
    # tête rougeoie blanc chaud (HammerGlowA). Cachés dans le ventre : le métal chauffé (Bar), l'éclair (Bolt) et six
    # étincelles (Spark1…6)
    m = new("ForgeCyclops", **CYC)  # noqa: F821
    # Ventre rond, gros torse, trapèzes qui montent vers la tête
    m.box("Body__belly", size=(4.9, 3.7, 3.4), at=(0, 0, 5.0), role="skin", chamfer=1.35)
    m.box("Body__chest", size=(5.8, 3.6, 2.5), at=(0, 0.1, 7.4), role="skin", chamfer=1.0)
    m.box("Body__traps", size=(4.0, 2.6, 1.1), at=(0, 0.5, 8.8), role="skin", chamfer=0.45)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__pec{side}", size=(2.2, 0.4, 1.0), at=(s * 1.25, -1.72, 7.75), role="skinDark", chamfer=0.3)
    # Pagne de cuir, ceinture à boucle de bronze, tablier qui descend sur les cuisses
    m.box("Body__kilt", size=(5.0, 3.7, 1.5), at=(0, 0.05, 3.4), role="leather", chamfer=0.35)
    m.box("Body__belt", size=(5.1, 3.85, 0.55), at=(0, 0.0, 4.15), role="leatherDark", chamfer=0.12)
    m.box("Body__buckle", size=(1.0, 0.25, 0.8), at=(0, -2.0, 4.15), role="bronze", chamfer=0.1)
    m.box("Body__apron", size=(3.3, 0.35, 4.3), at=(0, -2.0, 4.6), role="leather", chamfer=0.15)
    m.box("Body__apronHem", size=(3.35, 0.4, 0.3), at=(0, -2.02, 2.6), role="leatherDark", chamfer=0.06)
    m.box("Body__pocket", size=(1.3, 0.2, 0.9), at=(0.75, -2.25, 5.1), role="leatherDark", chamfer=0.08)
    # Grosse tête enfoncée : un œil, sourcil froncé, gros nez, barbe, deux dents, oreilles, chignon
    m.box("Head__skull", size=(3.7, 3.3, 3.4), at=(0, -0.55, 10.55), role="skin", chamfer=1.1)
    # Œil unique plissé de colère : paupière lourde qui le mange en haut, iris rouge feu, pupille fendue
    m.box("Head__sclera", size=(1.95, 0.4, 1.3), at=(0, -2.2, 10.85), role="sclera", chamfer=0.3)
    m.box("Head__iris", size=(1.0, 0.3, 1.0), at=(0, -2.38, 10.8), role="iris", chamfer=0.2)
    m.box("Head__pupil", size=(0.28, 0.2, 0.78), at=(0, -2.5, 10.8), role="ink")
    m.box("Head__shine", size=(0.22, 0.15, 0.22), at=(-0.28, -2.6, 11.0), role="white")
    m.box("Head__lid", size=(2.2, 0.55, 0.5), at=(0, -2.22, 11.4), role="skinDark", chamfer=0.14)
    # Bouche qui gronde : dents serrées, deux défenses qui montent de la mâchoire
    m.box("Head__snarl", size=(1.7, 0.25, 0.5), at=(0, -2.43, 9.3), role="mouth", chamfer=0.08)
    m.box("Head__teeth", size=(1.4, 0.2, 0.16), at=(0, -2.52, 9.45), role="tusk")
    m.box("Head__teethLow", size=(1.2, 0.2, 0.14), at=(0, -2.52, 9.13), role="tusk")
    # Cicatrice en travers de la joue
    m.beam("Head__scar", start=(1.1, -2.25, 10.5), end=(1.6, -2.0, 9.6), role="scar", width=0.2, depth=0.12)
    for k, u in enumerate((0.3, 0.7)):
        m.box(f"Head__stitch{k}", size=(0.4, 0.14, 0.1), at=(1.1 + 0.5 * u, -2.3 + 0.25 * u, 10.5 - 0.9 * u), role="scar", rot=(0, 30, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.55, 0.75, 0.6), at=(s * 0.7, -2.38, 11.8), role="hair", chamfer=0.14, rot=(0, -s * 26, 0))
        m.box(f"Head__burn{side}", size=(0.5, 1.5, 1.5), at=(s * 1.75, -1.25, 9.85), role="hair", chamfer=0.2)
        m.box(f"Head__ear{side}", size=(0.5, 0.9, 1.05), at=(s * 1.95, -0.3, 10.7), role="skinDark", chamfer=0.2)
        m.beam(f"Head__tusk{side}", start=(s * 0.72, -2.5, 9.0), end=(s * 0.85, -2.62, 10.0), role="tusk", width=0.36, depth=0.3, taper=0.35, chamfer=0.06)
    m.box("Head__nose", size=(1.0, 0.75, 0.8), at=(0, -2.45, 9.95), role="skinDark", chamfer=0.28)
    m.box("Head__beard", size=(2.9, 0.9, 1.15), at=(0, -1.95, 9.05), role="hair", chamfer=0.3)
    m.box("Head__chin", size=(1.8, 0.8, 0.75), at=(0, -2.0, 8.45), role="hair", chamfer=0.25)
    m.box("Head__mouth", size=(1.3, 0.2, 0.28), at=(0, -2.38, 9.32), role="mouth", chamfer=0.06)
    m.box("Head__knotBand", size=(0.95, 0.95, 0.35), at=(0, 0.2, 12.35), role="bronze", chamfer=0.1)
    m.box("Head__bun", size=(1.25, 1.25, 1.0), at=(0, 0.2, 12.95), role="hair", chamfer=0.35)
    # Bras énormes : épaule ronde, biceps, gros avant-bras, brassard de bronze riveté, poing
    for side, s in (("L", 1), ("R", -1)):
        A = f"Arm{side}"
        m.box(f"{A}__shoulder", size=(2.1, 2.3, 2.1), at=(s * 3.1, 0.2, 8.15), role="skin", chamfer=0.85)
        m.beam(f"{A}__upper", start=(s * 3.2, 0.2, 7.6), end=(s * 3.5, 0.0, 5.7), role="skin", width=1.7, depth=1.8, chamfer=0.45)
        m.beam(f"{A}__fore", start=(s * 3.5, 0.0, 5.7), end=(s * 3.62, -0.6, 3.75), role="skin", width=2.05, depth=2.05, taper=0.85, chamfer=0.5)
        m.box(f"{A}__bracer", size=(2.25, 2.25, 1.05), at=(s * 3.58, -0.38, 4.5), role="bronze", chamfer=0.22)
        m.box(f"{A}__bracerRim", size=(2.32, 2.32, 0.22), at=(s * 3.58, -0.38, 5.0), role="bronzeDark", chamfer=0.06)
        for k, dy in enumerate((-0.6, 0.0, 0.6)):
            m.box(f"{A}__rivet{k}", size=(0.2, 0.28, 0.28), at=(s * 4.72, -0.38 + dy, 4.45), role="bronzeDark", chamfer=0.05)
        # Pointes de fer sur le brassard
        for k, dy in enumerate((-0.7, 0.7)):
            m.beam(f"{A}__spike{k}", start=(s * 4.65, -0.38 + dy, 4.5), end=(s * 5.35, -0.38 + dy * 1.15, 4.65), role="ironLight", width=0.42, depth=0.42, taper=0.08, chamfer=0.05)
        m.box(f"{A}__fist", size=(1.75, 1.85, 1.6), at=(s * 3.65, -0.75, 3.1), role="skin", chamfer=0.5)
        m.box(f"{A}__knuckles", size=(1.6, 0.3, 0.5), at=(s * 3.65, -1.7, 3.45), role="skinDark", chamfer=0.1)
    # Épaulière de fer à pointes sur l'épaule gauche
    m.box("ArmL__pauldron", size=(2.45, 2.7, 0.6), at=(3.2, 0.2, 9.3), role="iron", chamfer=0.2)
    m.box("ArmL__pauldronRim", size=(2.55, 2.8, 0.22), at=(3.2, 0.2, 9.0), role="ironLight", chamfer=0.06)
    for k, (dx, dy) in enumerate(((0.3, -0.7), (0.4, 0.4), (-0.4, -0.1))):
        m.prism(f"ArmL__horn{k}", radius=0.34, height=1.0, at=(3.2 + dx, 0.2 + dy, 10.1), role="ironLight", sides=4, turn=45, taper=0.08)
    # Jambes courtes et épaisses, bottes de cuir à revers
    for side, s in (("L", 1), ("R", -1)):
        L = f"LegF{side}"
        m.beam(f"{L}__thigh", start=(s * 1.5, 0.15, 3.4), end=(s * 1.55, 0.0, 1.3), role="skin", width=1.85, depth=1.95, chamfer=0.45)
        m.box(f"{L}__cuff", size=(2.1, 2.3, 0.45), at=(s * 1.55, -0.1, 1.45), role="leatherDark", chamfer=0.12)
        m.box(f"{L}__boot", size=(2.0, 2.7, 1.25), at=(s * 1.55, -0.35, 0.625), role="boot", chamfer=0.4)
    # Le marteau dans le poing droit, la tête en haut près de l'épaule : manche de bois, tête de fer qui rougeoie
    gx, gy, gz = CYC_GRIP
    m.beam("Hammer__handle", start=(gx, gy, gz - 1.5), end=(gx, gy, gz + 3.4), role="wood", width=0.55, depth=0.55)
    m.box("Hammer__pommel", size=(0.8, 0.8, 0.4), at=(gx, gy, gz - 1.6), role="iron", chamfer=0.1)
    hz = gz + 3.95
    m.box("Hammer__head", size=(1.7, 2.9, 1.6), at=(gx, gy, hz), role="iron", chamfer=0.25)
    m.box("Hammer__collar", size=(1.85, 1.0, 1.75), at=(gx, gy, hz), role="ironLight", chamfer=0.15)
    for k, dy in ((0, -1.5), (1, 1.5)):
        m.box(f"HammerGlowA__face{k}", size=(1.5, 0.22, 1.4), at=(gx, gy + dy, hz), role="hot", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        for k, dy in ((0, -1.1), (1, 1.1)):
            m.box(f"HammerGlowA__heat{side}{k}", size=(0.12, 0.55, 1.2), at=(gx + s * 0.86, gy + dy, hz), role="hot", chamfer=0.04)
    # Cachés : le métal chauffé, l'éclair en zigzag, les étincelles
    cx, cy, cz = CYC_HIDE
    m.box("BarGlowA__metal", size=(0.85, 3.0, 0.7), at=(cx, cy, cz), role="hot", chamfer=0.14)
    m.box("Bar__core", size=(0.5, 2.6, 0.4), at=(cx, cy, cz), role="iron")  # la pièce non lumineuse, dans le métal
    bx, by, bz = CYC_BOLT
    pts = [(0.5, 2.4), (-0.45, 0.7), (0.5, 0.35), (-0.55, -2.4)]
    for k in range(3):
        a, b = pts[k], pts[k + 1]
        m.beam(f"BoltGlowA__seg{k}", start=(bx + a[0], by, bz + a[1]), end=(bx + b[0], by, bz + b[1]), role="bolt", width=0.85 - 0.12 * k, depth=0.55, chamfer=0.1)
    m.box("Bolt__core", size=(0.3, 0.3, 0.3), at=(bx, by, bz + 0.5), role="spark")  # la pièce non lumineuse, dans l'éclair
    for k in range(6):
        m.box(f"Spark{k + 1}__core", size=(0.16, 0.16, 0.16), at=(cx, cy, cz), role="bronze")
        m.box(f"Spark{k + 1}GlowA__spark", size=(0.36, 0.36, 0.36), at=(cx, cy, cz), role="spark", chamfer=0.06, rot=(45, 0, 45))
    return m


def _mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def _out(d, s):
    # Vecteur unitaire perpendiculaire à d, tourné vers l'extérieur du côté s (+1 : gauche, +X)
    o = (-d[2], 0.0, d[0])  # d × (0, 1, 0)
    n = math.sqrt(sum(v * v for v in o)) or 1
    o = tuple(v / n for v in o)
    return o if o[0] * s >= 0 else tuple(-v for v in o)


def chain(m, name, points, light="ironLight", width=0.28, depth=0.62):
    # Chaîne de maillons qui suit `points` : un maillon par segment, à plat puis de chant, chacun mordant sur le suivant
    for k in range(len(points) - 1):
        a, b = points[k], points[k + 1]
        a2, b2 = _mix(a, b, -0.12), _mix(a, b, 1.12)
        w, d = (width, depth) if k % 2 == 0 else (depth, width)
        m.beam(f"{name}{k}", start=a2, end=b2, role="iron" if k % 2 == 0 else light, width=w, depth=d, chamfer=0.07)


# Colosse de granit gris chaud, six bras, menottes et chaînes brisées de fer sombre, fêlures, cœur et yeux magenta
HEC = dict(
    skin=fur("#8C867D"), skinLight=fur("#ABA498"), skinDark=fur("#5F5A53"), stone=fur("#4C4843"), iron=flat("#3C3E46"),
    ironLight=flat("#6E727C"), tooth=flat("#EDE3CC"), loin=fur("#4B3A52"), loinDark=flat("#33263A"), glow=flat("#FF3FD2"),
)
HEC_HIDE = (0.0, -0.1, 7.9)  # le cœur du torse, où dorment les maillons et les étincelles
# Les six bras : épaule, coude, main (côté gauche ; le droit est en miroir) et sa main : poing levé, main ouverte
# griffue, poing agrippé à la ceinture
HEC_ARMS = {
    "": ((3.7, 0.3, 9.7), (5.5, 0.0, 11.3), (5.8, -0.7, 13.1), "fist"),
    "2": ((4.0, 0.0, 8.1), (6.3, -0.3, 7.5), (6.8, -1.5, 5.8), "open"),
    "3": ((3.4, -0.7, 6.6), (4.4, -1.6, 5.2), (3.05, -1.75, 4.15), "grip"),
}


def hec_arm(m, P, s, shoulder, elbow, fist, big, hand):
    sh, el, fi = ((s * x, y, z) for x, y, z in (shoulder, elbow, fist))
    d = tuple(b - a for a, b in zip(el, fi))
    o = _out(d, s)
    m.box(f"{P}__shoulder", size=(2.1 * big,) * 3, at=sh, role="skin", chamfer=0.75 * big)
    m.beam(f"{P}__upper", start=sh, end=el, role="skin", width=1.55 * big, depth=1.65 * big, chamfer=0.4)
    m.box(f"{P}__elbow", size=(1.55 * big,) * 3, at=el, role="skinDark", chamfer=0.5 * big)
    wrist = _mix(el, fi, 0.7)
    m.beam(f"{P}__fore", start=el, end=wrist, role="skin", width=1.9 * big, depth=1.9 * big, taper=0.82, chamfer=0.45)
    # Plaque de roche sombre sur le dessus de l'avant-bras, comme une carapace
    a, b = _mix(el, wrist, 0.1), _mix(el, wrist, 0.55)
    up = 0.72 * big
    m.beam(f"{P}__plate", start=tuple(p + q * up for p, q in zip(a, o)), end=tuple(p + q * up for p, q in zip(b, o)), role="stone", width=1.25 * big, depth=1.25 * big, chamfer=0.2)
    # Fêlure magenta le long de l'avant-bras, sous la plaque
    a, b = _mix(el, wrist, 0.6), _mix(el, wrist, 0.95)
    r = 0.78 * big
    side = (0.0, -1.0, 0.0)
    m.beam(f"{P}GlowA__vein", start=tuple(p + q * r for p, q in zip(a, side)), end=tuple(p + q * r for p, q in zip(b, side)), role="glow", width=0.22, depth=0.22)
    # Menotte de fer à la base de la main, chaîne brisée qui pend
    c0, c1 = _mix(el, fi, 0.6), _mix(el, fi, 0.8)
    m.beam(f"{P}__cuff", start=c0, end=c1, role="iron", width=2.15 * big, depth=2.15 * big, chamfer=0.15)
    m.beam(f"{P}__cuffRim", start=_mix(c0, c1, 0.42), end=_mix(c0, c1, 0.58), role="ironLight", width=2.3 * big, depth=2.3 * big, chamfer=0.08)
    if hand != "grip":
        cm = _mix(c0, c1, 0.5)
        top = (cm[0] + o[0] * 1.05 * big, cm[1] + o[1] * 1.05 * big, cm[2] - 0.2)
        chain(m, f"{P}__link", [(top[0], top[1], top[2] - 0.62 * k) for k in range(5)])
    if hand == "open":
        # Main ouverte : paume, quatre doigts griffus qui tombent, pouce vers l'avant
        fx, fy, fz = fi
        m.box(f"{P}__palm", size=(1.9 * big, 1.2 * big, 1.6 * big), at=fi, role="skin", chamfer=0.4)
        for j in range(4):
            x = fx + (j - 1.5) * 0.46 * big
            m.beam(f"{P}__finger{j}", start=(x, fy - 0.1, fz - 0.5), end=(x, fy - 0.45, fz - 1.55 - 0.12 * (j % 2)), role="skin", width=0.42 * big, depth=0.45 * big, chamfer=0.1)
            m.beam(f"{P}__claw{j}", start=(x, fy - 0.45, fz - 1.45 - 0.12 * (j % 2)), end=(x, fy - 0.85, fz - 1.95 - 0.12 * (j % 2)), role="stone", width=0.36 * big, depth=0.36 * big, taper=0.2)
        m.beam(f"{P}__thumb", start=(fx - s * 0.7 * big, fy - 0.3, fz), end=(fx - s * 1.0 * big, fy - 1.1, fz - 0.6), role="skin", width=0.48 * big, depth=0.5 * big, chamfer=0.1)
    else:
        m.box(f"{P}__fist", size=(1.85 * big, 1.85 * big, 1.75 * big), at=fi, role="skin", chamfer=0.55 * big)
        m.box(f"{P}__knuckles", size=(1.6 * big, 0.3, 0.55 * big), at=(fi[0], fi[1] - 0.92 * big, fi[2] + 0.35 * big), role="skinDark", chamfer=0.1)


def hecatoncheir():
    # Hécatonchire (Cosmique) : féroce. Le colosse de granit qui garde le Tartare : énorme torse voûté, petite tête
    # enfoncée entre des épaules couvertes de rochers et de plaques de roche sombre, pics le long du dos ; deux yeux
    # magenta sous une arcade de pierre, pommettes saillantes, nez fendu, grimace aux dents carrées, crête de pics.
    # Au milieu du torse, le cœur du Tartare : un noyau magenta entre des plaques fendues, d'où partent les fêlures.
    # Six bras : deux poings levés, deux mains ouvertes griffues, deux poings agrippés à la ceinture ; menottes et
    # chaînes brisées. Collier de fer, cadenas brisé sur la ceinture, pagne prune ; à chaque cheville, un fer et une
    # chaîne qui traîne jusqu'à un gros boulet posé au sol. Cachés dans le torse : six maillons arrachés (Link1…6) et
    # six étincelles magenta (Spark1…6)
    m = new("Hecatoncheir", **HEC)  # noqa: F821
    # Torse voûté, plus large que les hanches ; bosse de rochers sur le dos
    m.box("Body__chest", size=(7.4, 4.0, 3.6), at=(0, -0.1, 8.1), role="skin", chamfer=1.25)
    m.box("Body__belly", size=(5.6, 3.6, 2.9), at=(0, -0.2, 5.7), role="skin", chamfer=1.1)
    m.box("Body__hips", size=(5.2, 3.4, 1.7), at=(0, 0, 4.3), role="skinDark", chamfer=0.5)
    m.box("Body__hump", size=(5.2, 3.2, 1.7), at=(0, 0.6, 9.9), role="skin", chamfer=0.65)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__pec{side}", size=(2.6, 0.4, 1.2), at=(s * 1.45, -2.05, 9.05), role="skinDark", chamfer=0.3)
        # Strates de roche sur les flancs du ventre
        for k, z in enumerate((5.0, 5.8, 6.6)):
            m.box(f"Body__strata{side}{k}", size=(0.3, 2.2 - 0.3 * k, 0.28), at=(s * 2.78, -0.3, z), role="skinDark", chamfer=0.06)
    for k, (x, y, z, w, h, r) in enumerate(((1.6, 1.4, 10.6, 1.9, 1.4, 18), (-1.4, 1.6, 10.7, 1.7, 1.5, -14), (0.2, 2.0, 10.2, 1.5, 1.2, 6),
                                             (3.4, 0.6, 10.6, 1.7, 1.2, 24), (-3.4, 0.6, 10.6, 1.7, 1.2, -24), (0.0, 2.3, 8.2, 2.2, 1.6, 0))):
        m.box(f"Body__rock{k}", size=(w, w * 0.9, h), at=(x, y, z), role=("skinDark", "skinLight")[k % 2], chamfer=0.3, rot=(10, r, r * 0.5))
    # Pics de roche le long du dos, qui pointent en arrière
    for k, (x, z, h) in enumerate(((0.0, 9.0, 1.4), (1.3, 8.4, 1.1), (-1.3, 8.4, 1.1), (0.0, 7.4, 1.2), (1.1, 6.6, 0.9), (-1.1, 6.6, 0.9), (0.0, 5.6, 0.9))):
        m.beam(f"Body__dorsal{k}", start=(x, 1.6, z), end=(x * 1.1, 1.9 + h, z + 0.35 * h), role="stone", width=0.75, depth=0.75, taper=0.12, chamfer=0.06)
    # Le cœur du Tartare : un noyau magenta enchâssé, quatre plaques fendues autour, et les fêlures qui en partent
    m.box("Body__socket", size=(1.6, 0.3, 1.6), at=(0, -2.1, 7.9), role="ink", chamfer=0.1)
    m.box("BodyGlowA__heart", size=(1.15, 0.36, 1.15), at=(0, -2.18, 7.9), role="glow", chamfer=0.14, rot=(0, 45, 0))
    for k, (x, z, r) in enumerate(((-0.75, 8.65, -14), (0.8, 8.6, 18), (-0.8, 7.15, 16), (0.75, 7.2, -12))):
        m.box(f"Body__shard{k}", size=(1.05, 0.4, 0.55), at=(x, -2.17, z), role="stone", chamfer=0.08, rot=(0, r, 0))
    for k, pts in enumerate((((0.6, 8.2), (1.5, 8.9), (1.2, 9.5)), ((0.6, 7.6), (1.5, 6.9), (1.1, 6.1), (1.6, 5.4)), ((-0.6, 7.6), (-1.5, 6.8), (-1.2, 6.1)), ((-0.6, 8.2), (-0.8, 8.9)))):
        for j in range(len(pts) - 1):
            (x0, z0), (x1, z1) = pts[j], pts[j + 1]
            y = -2.12 if z0 > 6.6 and z1 > 6.6 else -2.02
            m.beam(f"BodyGlowA__crack{k}{j}", start=(x0, y, z0), end=(x1, y, z1), role="glow", width=0.24, depth=0.16)
    # Ceinture de fer, cadenas brisé, pagne de cuir prune devant et derrière
    m.box("Body__belt", size=(5.6, 3.8, 0.7), at=(0, -0.1, 4.05), role="iron", chamfer=0.15)
    for k, x in enumerate((-1.8, 0, 1.8)):
        m.box(f"Body__stud{k}", size=(0.5, 0.25, 0.5), at=(x, -2.05, 4.05), role="ironLight", chamfer=0.08)
    m.box("Body__lock", size=(1.0, 0.5, 1.0), at=(-0.9, -2.2, 3.35), role="iron", chamfer=0.12)
    m.box("Body__keyhole", size=(0.18, 0.1, 0.38), at=(-0.9, -2.47, 3.3), role="ink")
    m.beam("Body__hasp", start=(-1.25, -2.2, 3.8), end=(-1.25, -2.2, 4.15), role="ironLight", width=0.18, depth=0.18)
    m.beam("Body__haspOpen", start=(-0.55, -2.25, 3.8), end=(-0.35, -2.45, 4.3), role="ironLight", width=0.18, depth=0.18)
    m.box("Body__loin", size=(3.0, 0.35, 2.6), at=(0.3, -2.0, 2.95), role="loin", chamfer=0.1)
    m.box("Body__loinHem", size=(3.05, 0.4, 0.3), at=(0.3, -2.02, 1.75), role="loinDark", chamfer=0.05)
    m.box("Body__loinBack", size=(3.0, 0.35, 2.2), at=(0, 1.85, 3.15), role="loin", chamfer=0.1)
    # Collier de fer et chaîne brisée sur le côté du poitrail
    m.beam("Body__collar", start=(0, -0.7, 9.35), end=(0, -0.85, 10.05), role="iron", width=3.6, depth=3.3, chamfer=0.2)
    chain(m, "Body__link", [(-1.3, -2.2, 9.5 - 0.6 * k) for k in range(5)])
    # Petite tête enfoncée : arcade de pierre, yeux magenta, pommettes, nez fendu, grimace aux dents carrées, crête
    m.box("Head__skull", size=(3.0, 2.8, 2.6), at=(0, -1.4, 10.7), role="skin", chamfer=0.9)
    m.box("Head__brow", size=(3.2, 0.95, 0.75), at=(0, -2.75, 11.3), role="skinDark", chamfer=0.22)
    m.box("Head__browRock", size=(1.2, 0.6, 0.5), at=(0, -2.95, 11.62), role="stone", chamfer=0.12)
    m.box("Head__nose", size=(0.95, 0.6, 0.75), at=(0, -2.95, 10.45), role="skinDark", chamfer=0.22)
    m.box("Head__noseCrack", size=(0.1, 0.1, 0.55), at=(0.12, -3.27, 10.5), role="ink", rot=(0, 15, 0))
    m.box("Head__jaw", size=(2.5, 1.3, 0.9), at=(0, -2.35, 9.55), role="skin", chamfer=0.3)
    m.box("Head__mouth", size=(1.9, 0.3, 0.62), at=(0, -2.95, 9.82), role="ink")
    m.box("Head__teeth", size=(1.7, 0.2, 0.22), at=(0, -3.08, 10.0), role="tooth")
    m.box("Head__teethLow", size=(1.7, 0.2, 0.22), at=(0, -3.08, 9.62), role="tooth")
    for k in range(3):
        m.box(f"Head__gap{k}", size=(0.07, 0.1, 0.62), at=((k - 1) * 0.45, -3.16, 9.82), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(0.85, 0.3, 0.52), at=(s * 0.72, -2.82, 10.88), role="ink", chamfer=0.08)
        m.box(f"HeadGlowA__eye{side}", size=(0.6, 0.3, 0.3), at=(s * 0.72, -2.92, 10.86), role="glow", chamfer=0.05, rot=(0, -s * 12, 0))
        m.box(f"Head__cheek{side}", size=(0.75, 0.5, 0.5), at=(s * 1.15, -2.72, 10.35), role="skinLight", chamfer=0.14)
        m.box(f"Head__ear{side}", size=(0.45, 0.8, 0.9), at=(s * 1.6, -1.2, 10.6), role="skinDark", chamfer=0.15)
    for k, (x, y, h) in enumerate(((0, -1.5, 1.4), (0.85, -1.2, 1.0), (-0.85, -1.2, 1.0), (0, -0.4, 1.1))):
        m.prism(f"Head__spike{k}", radius=0.5, height=h, at=(x, y, 11.9 + h / 2 - 0.1), role="skinDark", sides=4, turn=45, taper=0.12)
    # Six bras, la paire levée plus forte ; épaulières de roche sur les épaules hautes
    for side, s in (("L", 1), ("R", -1)):
        for tag, (sh, el, fi, hand) in HEC_ARMS.items():
            hec_arm(m, f"Arm{side}{tag}", s, sh, el, fi, {"": 1.0, "2": 0.95, "3": 0.85}[tag], hand)
        m.box(f"Arm{side}__pauldron", size=(2.5, 2.5, 0.75), at=(s * 3.9, 0.3, 10.65), role="stone", chamfer=0.25, rot=(0, -s * 18, 0))
        m.box(f"Arm{side}__pauldronTop", size=(1.6, 1.7, 0.55), at=(s * 4.05, 0.3, 11.15), role="skinDark", chamfer=0.2, rot=(0, -s * 24, 0))
    # Jambes courtes et massives ; fer à la cheville, chaîne qui traîne jusqu'au boulet
    for side, s in (("L", 1), ("R", -1)):
        L = f"LegF{side}"
        m.beam(f"{L}__thigh", start=(s * 1.6, 0.1, 4.0), end=(s * 1.7, -0.1, 1.5), role="skin", width=2.1, depth=2.2, chamfer=0.5)
        m.box(f"{L}__knee", size=(1.5, 0.6, 1.1), at=(s * 1.7, -1.15, 2.7), role="stone", chamfer=0.2)
        m.box(f"{L}__foot", size=(2.4, 3.1, 1.3), at=(s * 1.7, -0.45, 0.65), role="skinDark", chamfer=0.45)
        for k in range(3):
            m.box(f"{L}__toe{k}", size=(0.65, 0.5, 0.7), at=(s * 1.7 + (k - 1) * 0.75, -2.05, 0.36), role="skin", chamfer=0.2)
        m.beam(f"{L}__shackle", start=(s * 1.7, -0.1, 1.35), end=(s * 1.7, -0.1, 1.95), role="iron", width=2.4, depth=2.4, chamfer=0.12)
        m.box(f"{L}__ring", size=(0.25, 0.8, 0.8), at=(s * 2.95, -0.1, 1.2), role="ironLight", chamfer=0.08)
        chain(m, f"{L}__link", [(s * 3.05, 0.0, 1.0), (s * 3.35, 0.35, 0.4), (s * 3.75, 0.8, 0.34), (s * 4.15, 1.2, 0.34), (s * 4.45, 1.5, 0.5)])
        m.box(f"{L}__ball", size=(2.1, 2.1, 2.1), at=(s * 4.9, 1.85, 1.1), role="iron", chamfer=0.85)
        m.box(f"{L}__ballBand", size=(2.2, 0.5, 2.2), at=(s * 4.9, 1.85, 1.1), role="ironLight", chamfer=0.85)
    # Cachés : maillons arrachés, étincelles magenta
    hx, hy, hz = HEC_HIDE
    for k in range(6):
        m.box(f"Link{k + 1}__a", size=(0.3, 0.8, 1.0), at=(hx, hy, hz), role="iron", chamfer=0.08)
        m.box(f"Link{k + 1}__b", size=(0.8, 0.3, 1.0), at=(hx, hy, hz - 0.5), role="ironLight", chamfer=0.08)
        m.box(f"Spark{k + 1}__core", size=(0.16, 0.16, 0.16), at=(hx, hy, hz), role="skinDark")
        m.box(f"Spark{k + 1}GlowA__spark", size=(0.36, 0.36, 0.36), at=(hx, hy, hz), role="glow", chamfer=0.06, rot=(45, 0, 45))
    return m


# Molosse colossal noir charbon, poitrail, museau et pattes gris anthracite ; bringeures, crête, collerette, oreilles et
# sourcils rouge bordeaux (le rouge reste un accent : la pierre du décor est cramoisie) ; armure de gardien à pointes et
# chaînes brisées ; chaque tête a sa flamme : bleu roi à gauche, or blanc au milieu, vert émeraude à droite
CER = dict(
    coat=fur("#2A2629"), coatLight=fur("#4E464C"), coatDark=fur("#8E1C2A"), muzzle=flat("#141214"), iron=flat("#3C3E46"),
    ironLight=flat("#7A7F8A"), tooth=flat("#F1E8D4"), gum=flat("#5A2230"), nail=flat("#D8CFC0"), scar=flat("#B04A52"),
    blue=flat("#3C6CFF"), gold=flat("#FFE7A0"), green=flat("#2BE36F"),
)
# Les trois têtes : pièce, centre du crâne, lacet, échelle, couleur de sa flamme
# La robe noire prend la mutation (la truffe, les orbites et l'encre restent noires)
FREE["Cerberus"] = lambda c: c.max(-1) > 0.14  # noqa: F821
CER_HEADS = (("Head", (0.0, -5.3, 12.1), 0, 1.0, "gold"), ("HeadL", (4.2, -4.7, 10.7), 30, 0.86, "blue"), ("HeadR", (-4.2, -4.7, 10.7), -30, 0.86, "green"))
CER_LEGS = {"F": (2.2, -2.7), "B": (2.2, 4.3)}


def cer_head(m, piece, at, yaw, k, glow):
    # Tête de molosse autour de `at`, tournée de `yaw`, à l'échelle k : crâne large, front plissé et bringé, oreilles
    # dressées en pointe vers l'arrière, babines lourdes, gueule ouverte où rougeoie sa flamme ; la mâchoire est une
    # pièce à part. Collier de fer à pointes autour du cou ; la tête du milieu y porte un médaillon, les autres une
    # chaîne brisée. Cicatrices sur le museau
    t = math.radians(yaw)
    ox, oy, oz = at
    jaw, G = piece.replace("Head", "Jaw"), piece + "GlowA"

    def put(part, name, size, pos, role, rot=(0, 0, 0), **more):
        x, y, z = (v * k for v in pos)
        place = (ox + x * math.cos(t) - y * math.sin(t), oy + x * math.sin(t) + y * math.cos(t), oz + z)
        m.box(f"{part}__{name}", size=tuple(v * k for v in size), at=place, role=role, rot=(rot[0], rot[1], rot[2] + yaw), **more)

    put(piece, "skull", (3.3, 3.2, 2.8), (0, -0.2, 0.4), "coat", chamfer=0.8)
    put(piece, "cheeks", (3.6, 1.8, 1.6), (0, -1.0, -0.2), "coat", chamfer=0.55)
    put(piece, "muzzle", (2.3, 2.3, 1.5), (0, -2.6, -0.05), "coatLight", chamfer=0.45)
    put(piece, "bridge", (1.5, 2.0, 0.55), (0, -2.3, 0.75), "coat", chamfer=0.18)
    put(piece, "nose", (1.2, 0.6, 0.75), (0, -3.75, 0.45), "muzzle", chamfer=0.18)
    put(piece, "stripe", (0.5, 2.6, 0.2), (0, -0.9, 1.82), "coatDark")
    put(piece, "maw", (1.9, 1.8, 0.5), (0, -2.45, -0.95), "gum")
    put(G, "throat", (1.3, 0.25, 0.35), (0, -3.25, -0.95), glow)
    put(jaw, "jaw", (2.0, 2.4, 0.65), (0, -2.2, -1.45), "coatLight", rot=(12, 0, 0), chamfer=0.2)
    put(jaw, "hinge", (2.6, 1.3, 1.1), (0, -0.6, -1.05), "coat", chamfer=0.25)
    put(jaw, "tongue", (1.2, 1.5, 0.25), (0, -2.4, -1.05), "gum", rot=(12, 0, 0))
    # Cicatrice en travers du museau, sur le côté gauche (la tête du milieu en a deux)
    put(piece, "scar0", (0.18, 1.5, 0.12), (0.62, -2.6, 0.72), "scar", rot=(0, 0, 32))
    if piece == "Head":
        put(piece, "scar1", (0.16, 1.1, 0.12), (-0.55, -1.4, 1.58), "scar", rot=(0, 0, -28))
    for n, s in enumerate((1, -1)):
        put(piece, f"fang{n}", (0.42, 0.42, 0.95), (s * 0.78, -3.45, -0.65), "tooth", taper=0.2)
        put(jaw, f"fang{n}", (0.38, 0.38, 0.8), (s * 0.68, -3.15, -0.95), "tooth", taper=0.2)
        put(piece, f"flew{n}", (0.55, 1.9, 1.1), (s * 1.12, -2.55, -0.55), "coatLight", chamfer=0.2)
        put(piece, f"socket{n}", (1.0, 0.35, 0.7), (s * 0.95, -1.75, 0.95), "ink", rot=(0, s * -16, 0))
        put(G, f"eye{n}", (0.75, 0.3, 0.38), (s * 0.95, -1.92, 0.92), glow, rot=(0, s * -16, 0))
        put(piece, f"brow{n}", (1.35, 0.8, 0.5), (s * 0.95, -1.7, 1.45), "coatDark", rot=(0, s * -22, 0), chamfer=0.1)
        put(piece, f"ear{n}", (0.9, 0.7, 1.7), (s * 1.3, 0.55, 2.2), "coatDark", rot=(-28, s * 12, 0), chamfer=0.12, taper=0.25)
        # Bringeures sur les tempes
        for j in range(2):
            put(piece, f"brindle{n}{j}", (0.14, 0.4, 1.3), (s * 1.66, -0.6 + 0.9 * j, 0.5), "coatDark", rot=(16, 0, 0))
    # Collier à pointes, juste derrière la tête
    for j in range(6):
        a = math.radians(j * 60)
        put(piece, f"collar{j}", (1.3, 0.9, 0.9), (math.cos(a) * 1.5, 1.7, math.sin(a) * 1.4 - 0.7), "iron", rot=(0, -j * 60, 0), chamfer=0.12)
        put(piece, f"spike{j}", (0.36, 0.36, 0.9), (math.cos(a) * 2.25, 1.7, math.sin(a) * 2.1 - 0.7), "ironLight", rot=(0, 90 - j * 60, 0), taper=0.1)
    if piece == "Head":
        put(piece, "medal", (1.5, 0.3, 1.5), (0, 1.15, -2.45), "ironLight", rot=(0, 45, 0), chamfer=0.1)
        put(piece, "medalCore", (0.9, 0.3, 0.9), (0, 1.0, -2.45), "iron", rot=(0, 45, 0), chamfer=0.08)
        put(piece, "medalRing", (0.4, 0.5, 0.7), (0, 1.35, -1.75), "iron", chamfer=0.06)
    else:
        for j in range(3):
            put(piece, f"link{j}", (0.26, 0.7, 0.85) if j % 2 == 0 else (0.7, 0.26, 0.85), (0, 0.9, -2.2 - 0.6 * j), "iron" if j % 2 == 0 else "ironLight", chamfer=0.08)


def cerberus():
    # Cerbère (Suprême) : le roi. Molosse colossal noir charbon bringé de rouge bordeaux (flancs, pattes, tempes),
    # poitrail, museau et pattes gris anthracite, épaules et cuisses massives, crête de poils hérissés sur l'échine et épaisse collerette de poils
    # noirs et bordeaux autour des trois cous. Armure de gardien : épaulières de fer à pointes, harnais riveté autour du poitrail,
    # fers brisés aux deux pattes avant et chaînes qui traînent au sol. Griffes sombres, cicatrices sur les museaux.
    # Trois têtes, chacune avec son collier à pointes et sa propre flamme (yeux et gorge) : bleu roi à gauche, or blanc
    # au milieu (la plus grosse, médaillon au collier), vert émeraude à droite. Cachées dans chaque tête : trois
    # bouffées de flamme de sa couleur (Blaze1…3, BlazeL1…3, BlazeR1…3)
    m = new("Cerberus", **CER)  # noqa: F821
    m.box("Body__chest", size=(5.8, 4.6, 4.8), at=(0, -2.0, 7.1), role="coat", chamfer=1.3)
    m.box("Body__barrel", size=(4.9, 4.4, 3.9), at=(0, 1.4, 7.3), role="coat", chamfer=1.1)
    m.box("Body__hips", size=(5.1, 3.0, 4.1), at=(0, 4.2, 7.2), role="coat", chamfer=1.1)
    m.box("Body__belly", size=(3.4, 5.4, 0.8), at=(0, 0.8, 5.35), role="coatLight", chamfer=0.3)
    m.box("Body__bib", size=(3.2, 0.7, 2.6), at=(0, -4.3, 6.9), role="coatLight", chamfer=0.7)
    # Bringeures : bandes sombres en travers des flancs et des cuisses
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, x, z) in enumerate(((0.4, 2.46, 7.4), (1.7, 2.46, 7.8), (3.0, 2.46, 7.3))):
            m.box(f"Body__brindle{side}{k}", size=(0.14, 0.42, 2.4), at=(s * x, y, z), role="coatDark", rot=(-16, 0, 0))
    # Crête de poils hérissés sur l'échine
    for k, y in enumerate((-1.4, -0.2, 1.0, 2.2, 3.4)):
        m.beam(f"Body__ruff{k}", start=(0, y, 9.0), end=(0, y + 0.9, 10.2 - 0.12 * k), role="coatDark", width=1.1, depth=0.9, taper=0.15, chamfer=0.08)
    # Collerette : deux rangs de mèches sombres hérissées autour des cous, vers l'arrière et l'extérieur
    for row, (r0, r1, y0, w) in enumerate(((2.4, 4.5, -3.7, 1.45), (2.1, 4.0, -2.7, 1.25))):
        for k in range(9):
            a = math.radians(-28 + k * 29.5 + row * 14)
            cx, cz = 0.0, 9.3
            start = (cx + math.cos(a) * r0, y0, cz + math.sin(a) * r0 * 0.85)
            end = (cx + math.cos(a) * r1, y0 + 1.5, cz + math.sin(a) * r1 * 0.85 + 0.4)
            m.beam(f"Body__mane{row}{k}", start=start, end=end, role="coatDark" if (k + row) % 2 == 0 else "muzzle", width=w, depth=w * 0.8, taper=0.15, chamfer=0.1)
    # Harnais riveté autour du poitrail, sangle sur le dos
    m.box("Body__harness", size=(6.0, 0.6, 4.95), at=(0, -0.7, 7.1), role="iron", chamfer=1.2)
    m.box("Body__plate", size=(2.2, 0.5, 1.4), at=(0, -4.55, 8.4), role="iron", chamfer=0.2)
    m.box("Body__plateRim", size=(1.5, 0.5, 0.8), at=(0, -4.75, 8.4), role="ironLight", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        for k, z in enumerate((6.0, 7.2, 8.4)):
            m.box(f"Body__rivet{side}{k}", size=(0.3, 0.4, 0.4), at=(s * 3.02, -0.7, z), role="ironLight", chamfer=0.06)
    # Trois cous qui partent des épaules
    m.beam("Body__neck", start=(0, -3.0, 8.4), end=(0, -4.6, 11.3), role="coat", width=2.8, depth=2.8, taper=0.9, chamfer=0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__neck{side}", start=(s * 1.7, -2.8, 8.3), end=(s * 3.7, -4.1, 10.2), role="coat", width=2.5, depth=2.5, taper=0.9, chamfer=0.6)
    for piece, at, yaw, k, glow in CER_HEADS:
        cer_head(m, piece, at, yaw, k, glow)
    # Pattes : épaules massives sous une épaulière de fer à pointes, avant-bras épais, grosses pattes aux griffes
    # sombres ; cuisses arrière musclées, jarret en arrière
    for side, s in (("L", 1), ("R", -1)):
        for end, (x, y) in CER_LEGS.items():
            L, x = f"Leg{end}{side}", s * x
            if end == "F":
                m.box(f"{L}__shoulder", size=(2.4, 3.0, 3.4), at=(x, y + 0.2, 6.5), role="coat", chamfer=0.9)
                m.box(f"{L}__muscle", size=(0.6, 2.2, 2.0), at=(x + s * 1.2, y + 0.3, 6.3), role="coat", chamfer=0.25)
                m.beam(f"{L}__arm", start=(x, y, 5.4), end=(x, y - 0.1, 1.4), role="coat", width=1.9, depth=2.0, taper=0.85, chamfer=0.45)
                m.box(f"{L}__pauldron", size=(2.9, 3.3, 0.55), at=(x + s * 0.35, y + 0.2, 8.15), role="iron", chamfer=0.2, rot=(0, -s * 24, 0))
                m.box(f"{L}__pauldronRim", size=(2.95, 3.35, 0.2), at=(x + s * 0.35, y + 0.2, 7.85), role="ironLight", chamfer=0.06, rot=(0, -s * 24, 0))
                for j, dy in enumerate((-0.9, 0.3, 1.3)):
                    m.beam(f"{L}__spike{j}", start=(x + s * 0.75, y + dy, 8.4), end=(x + s * 1.6, y + dy, 9.6), role="ironLight", width=0.45, depth=0.45, taper=0.08)
                py = y - 0.5
            else:
                m.box(f"{L}__thigh", size=(2.2, 3.0, 3.6), at=(x, y + 0.2, 6.4), role="coat", chamfer=0.9)
                m.box(f"{L}__haunch", size=(0.6, 2.4, 2.4), at=(x + s * 1.1, y + 0.1, 6.6), role="coat", chamfer=0.3)
                m.beam(f"{L}__hock", start=(x, y + 0.6, 5.0), end=(x, y + 1.0, 2.6), role="coat", width=1.6, depth=1.7, taper=0.85, chamfer=0.35)
                m.beam(f"{L}__shin", start=(x, y + 1.0, 2.7), end=(x, y + 0.5, 1.2), role="coat", width=1.5, depth=1.6, chamfer=0.3)
                py = y + 0.1
            # Bringeures sur la patte
            for j in range(2):
                m.box(f"{L}__brindle{j}", size=(0.14, 0.4, 1.4), at=(x + s * (1.22 if end == "F" else 1.42), y - 0.4 + 0.9 * j, 6.2), role="coatDark", rot=(-16, 0, 0))
            m.box(f"{L}__paw", size=(2.4, 2.9, 1.25), at=(x, py, 0.625), role="coatLight", chamfer=0.4)
            for j in range(3):
                m.beam(f"{L}__claw{j}", start=(x + (j - 1) * 0.72, py - 1.2, 0.7), end=(x + (j - 1) * 0.75, py - 1.85, 0.12), role="nail", width=0.42, depth=0.45, taper=0.25)
    # Fers brisés aux deux pattes avant, chaînes qui traînent au sol en arrière
    for side, s in (("L", 1), ("R", -1)):
        fx, fy = CER_LEGS["F"]
        fx = s * fx
        m.beam(f"LegF{side}__shackle", start=(fx, fy - 0.07, 2.0), end=(fx, fy - 0.08, 2.6), role="iron", width=2.3, depth=2.4, chamfer=0.12)
        m.box(f"LegF{side}__ring", size=(0.25, 0.8, 0.8), at=(fx + s * 1.25, fy, 2.0), role="ironLight", chamfer=0.08)
        chain(m, f"LegF{side}__link", [(fx + s * 1.3, fy, 1.7), (fx + s * 1.45, fy + 0.4, 0.9), (fx + s * 1.55, fy + 0.9, 0.34), (fx + s * 1.6, fy + 1.6, 0.34), (fx + s * 1.65, fy + 2.3, 0.34)])
    # Queue épaisse qui se dresse, bout sombre
    m.beam("Tail__root", start=(0, 5.4, 8.4), end=(0, 6.8, 9.9), role="coat", width=1.3, depth=1.3, taper=0.8, chamfer=0.3)
    m.beam("Tail__tip", start=(0, 6.7, 9.8), end=(0, 7.4, 11.4), role="coatDark", width=1.05, depth=1.05, taper=0.35, chamfer=0.2)
    # Cachées : trois bouffées de flamme par tête, au cœur du crâne
    for piece, at, yaw, k, glow in CER_HEADS:
        tag = piece[4:]
        for j in range(3):
            P = f"Blaze{tag}{j + 1}"
            m.box(f"{P}GlowA__fire", size=(1.55 * k,) * 3, at=at, role=glow, chamfer=0.35, rot=(45, 0, 45))
            m.box(f"{P}GlowA__tongue", size=(0.7 * k, 0.7 * k, 1.3 * k), at=(at[0], at[1], at[2] + 0.75 * k), role=glow, chamfer=0.15, taper=0.3)
            m.box(f"{P}__core", size=(0.4 * k,) * 3, at=at, role="muzzle")
    return m


BUILDERS = {"MarshmallowImp": marshmallow_imp, "WillOWisp": will_o_wisp, "ForgeKobold": forge_kobold, "StyxFerryman": styx_ferryman,
            "Nightmare": nightmare, "ForgeCyclops": forge_cyclops, "Hecatoncheir": hecatoncheir, "Cerberus": cerberus}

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
    "ForgeKobold": {
        "Body": (0, 0, 1.9), "Head": (0, -0.1, 5.0), "ArmL": (1.95, -0.2, 4.6), "ArmR": (-1.95, -0.2, 4.6), "Pick": KOB_GRIP,
        "LegFL": (0.9, 0.1, 2.0), "LegFR": (-0.9, 0.1, 2.0), "Anvil": KOB_HIDE, "Nugget": KOB_HIDE, "Gold": KOB_HIDE,
        **{f"Spark{k + 1}": KOB_HIDE for k in range(6)},
    },
    "StyxFerryman": {
        "Body": (0, 0.8, 1.5), "Ledge": (0, 0, 0.4), "Head": (0, 0.6, 6.5), "ArmL": (1.55, 0.8, 6.1), "ArmR": (-1.55, 0.8, 6.1),
        "Oar": FERRY_OAR, "Lantern": FERRY_HOOK, **{f"Soul{k + 1}": FERRY_HIDE for k in range(5)}, **{f"Puff{k + 1}": FERRY_HIDE for k in range(4)},
    },
    "Nightmare": {
        "Body": (0, 2.4, 5.4), "Head": (0, -3.9, 9.6), "Tail": (0, 3.9, 6.9),
        **{f"Leg{e}{s}": (c * x, y, 5.4 if e == "F" else 5.6) for e, (x, y) in NIGHT_LEGS.items() for s, c in (("L", 1), ("R", -1))},
        **{f"Print{k + 1}": NIGHT_HIDE for k in range(6)}, **{f"Puff{k + 1}": NIGHT_HEAD for k in range(4)},
    },
    "ForgeCyclops": {
        "Body": (0, 0, 3.4), "Head": (0, -0.3, 9.0), "ArmL": (2.9, 0.2, 8.0), "ArmR": (-2.9, 0.2, 8.0), "Hammer": CYC_GRIP,
        "LegFL": (1.5, 0.1, 3.4), "LegFR": (-1.5, 0.1, 3.4), "Bar": CYC_HIDE, "Bolt": CYC_BOLT, **{f"Spark{k + 1}": CYC_HIDE for k in range(6)},
    },
    "Hecatoncheir": {
        "Body": (0, 0, 4.0), "Head": (0, -1.0, 9.6), "LegFL": (1.6, 0.1, 4.0), "LegFR": (-1.6, 0.1, 4.0),
        **{f"Arm{side}{tag}": (s * sh[0], sh[1], sh[2]) for tag, (sh, *_) in HEC_ARMS.items() for side, s in (("L", 1), ("R", -1))},
        **{f"Link{k + 1}": HEC_HIDE for k in range(6)}, **{f"Spark{k + 1}": HEC_HIDE for k in range(6)},
    },
    "Cerberus": {
        "Body": (0, 1.0, 5.6), "Tail": (0, 5.4, 8.4),
        **{p: (at[0] * 0.75, at[1] + 1.4, at[2] - 1.6) for p, at, _, _, _ in CER_HEADS},
        **{p.replace("Head", "Jaw"): (at[0], at[1] - 0.6, at[2] - 1.0) for p, at, _, _, _ in CER_HEADS},
        **{f"Leg{e}{s}": (c * x, y, 6.0) for e, (x, y) in CER_LEGS.items() for s, c in (("L", 1), ("R", -1))},
        **{f"Blaze{p[4:]}{j + 1}": at for p, at, _, _, _ in CER_HEADS for j in range(3)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "MarshmallowImp": {**{f"Flame{k + 1}": "ArmR" for k in range(3)}, **{f"Puff{k + 1}": "Head" for k in range(3)}},
    "WillOWisp": {},
    "ForgeKobold": {"Pick": "ArmR"},
    "StyxFerryman": {"Oar": "ArmR", "Lantern": "ArmL"},
    "Nightmare": {f"Puff{k + 1}": "Head" for k in range(4)},
    "ForgeCyclops": {"Hammer": "ArmR"},
    "Hecatoncheir": {},
    "Cerberus": {**{p.replace("Head", "Jaw"): p for p, *_ in CER_HEADS}, **{f"Blaze{p[4:]}{j + 1}": p for p, *_ in CER_HEADS for j in range(3)}},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
