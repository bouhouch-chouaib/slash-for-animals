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


BUILDERS = {"MarshmallowImp": marshmallow_imp, "WillOWisp": will_o_wisp, "ForgeKobold": forge_kobold, "StyxFerryman": styx_ferryman}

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
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "MarshmallowImp": {**{f"Flame{k + 1}": "ArmR" for k in range(3)}, **{f"Puff{k + 1}": "Head" for k in range(3)}},
    "WillOWisp": {},
    "ForgeKobold": {"Pick": "ArmR"},
    "StyxFerryman": {"Oar": "ArmR", "Lantern": "ArmL"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
