import math

from mathutils import Vector

# Animaux du Japon féodal (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par japan_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans japan_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Créatures des légendes japonaises (liste du 15 déc. avec Chouaib). Décor rosé de fin d'après-midi, vermillon et
# cerisiers : chacune a sa propre couleur de lumière.

# Papier violet à bande crème, bambou, perles de lumière rose (dans le jeu, le Neon est en #EE6A98)
UMBRELLA = dict(
    paper=fur("#7A3FC4"), paperLight=fur("#9557DC"), paperDark=fur("#572A96"), cream=fur("#FFEFD2"), inside=flat("#2E1650"),
    wood=fur("#B9793F"), woodDark=fur("#7C4A26"), skin=fur("#F7D3AE"), skinShade=fur("#E5B78C"), tongue=fur("#FF7FA6"),
    tongueDark=flat("#DB5580"), iris=flat("#8A4BDB"), blush=flat("#FF8FB2"), strap=flat("#E0452B"), glow=flat("#FF7AC8"),
)
UMBRELLA_TOP = (0, 0, 11.2)  # haut du manche : les huit pans pivotent autour
UMBRELLA_REST = 24  # inclinaison des pans au repos (degrés) ; ouverts, ils montent vers 45
UMBRELLA_EDGE = 0.55  # du manche au haut d'un pan


def umbrella_pan(az, tilt=UMBRELLA_REST):
    # Repère d'un pan : (u en travers, s vers le bas le long du pan, v vers le dehors) → place et rotation d'un bloc
    t, a = math.radians(tilt), math.radians(az)

    def at(u, s, v=0.0):
        x, y, z = u, -(UMBRELLA_EDGE + s * math.sin(t) + v * math.cos(t)), -s * math.cos(t) + v * math.sin(t)
        return (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), UMBRELLA_TOP[2] + z)

    return at, (-tilt, 0, az)


def haunted_umbrella():
    # Parapluie hanté (Éthéré) : un vieux parapluie de papier à moitié fermé, posé sur une seule jambe chaussée d'une
    # sandale de bois. Huit pans en gradins autour du manche : celui de devant porte le visage (Head : un seul gros œil,
    # une bouche de travers, la langue qui pend), les sept autres (Flap1 à Flap7) s'écartent quand il s'ouvre ; un pan
    # sur deux passe dessous, comme des plis. Une bande crème fait le tour, deux pièces recousues, une perle de lumière
    # rose au bout de chaque baleine (elles font une ronde quand il s'ouvre)
    m = new("HauntedUmbrella", **UMBRELLA)  # noqa: F821
    top = UMBRELLA_TOP[2]
    # Manche, doublure sombre (on ne voit pas le vide entre les pans), capuchon et pointe nouée
    m.prism("Body__shaft", radius=0.42, height=6.8, at=(0, 0, 7.8), role="wood", sides=8)
    for k, (r, z) in enumerate(((2.0, 5.5), (1.6, 6.9), (1.1, 8.3), (0.75, 9.7))):
        m.prism(f"Body__lining{k}", radius=r, height=1.5, at=(0, 0, z), role="inside", sides=8, turn=22.5)
    m.prism("Body__cap", radius=1.35, height=0.7, at=(0, 0, top + 0.15), role="paperDark", sides=8, turn=22.5)
    m.prism("Body__cap2", radius=0.95, height=0.5, at=(0, 0, top + 0.7), role="cream", sides=8, turn=22.5)
    m.box("Body__tip", size=(0.7, 0.7, 1.1), at=(0, 0, top + 1.4), role="wood", chamfer=0.15)
    m.box("Body__knot", size=(1.0, 1.0, 0.35), at=(0, 0, top + 1.15), role="strap", chamfer=0.1)

    rows = [(0.0, 1.5), (1.25, 2.15), (2.5, 2.8), (3.75, 3.45), (5.0, 4.05), (6.25, 4.6)]
    for n in range(8):
        piece = "Head" if n == 0 else f"Flap{n}"
        at, rot = umbrella_pan(n * 45)
        under = -0.5 if n % 2 else 0.0
        for k, (s, w) in enumerate(rows):
            role = "cream" if k == 4 else "paperDark" if k == 5 else ("paper" if n % 2 else "paperLight")
            m.box(f"{piece}__row{k}", size=(w * 0.96 if n % 2 else w, 0.5, 1.3), at=at(0, s + 0.65, under), role=role, chamfer=0.12, rot=rot)
        if n == 0:
            continue
        # Baleine de bambou et sa perle
        m.box(f"{piece}__rib", size=(0.3, 0.3, 7.4), at=at(0, 3.9, under + 0.32), role="wood", chamfer=0.08, rot=rot)
        m.box(f"{piece}GlowA__drop", size=(0.75, 0.75, 0.95), at=at(0, 7.95, under + 0.3), role="glow", chamfer=0.18, rot=rot)
    # Pièces recousues, à gros points
    for n, u, down, role in ((2, 0.85, 3.3, "cream"), (4, -0.95, 3.2, "blush"), (6, 0.9, 2.9, "cream")):
        at, rot = umbrella_pan(n * 45)
        v = 0.3
        m.box(f"Flap{n}__patch", size=(1.2, 0.2, 1.2), at=at(u, down, v), role=role, chamfer=0.06, rot=rot)
        for k, (du, ds) in enumerate(((-0.6, 0), (0.6, 0), (0, -0.6), (0, 0.6))):
            m.box(f"Flap{n}__stitch{k}", size=(0.4, 0.14, 0.14) if ds == 0 else (0.14, 0.14, 0.4), at=at(u + du, down + ds, v + 0.1), role="ink", rot=rot)

    # Visage sur le pan de devant : un œil énorme, sa paupière, une bouche de travers avec une dent
    at, rot = umbrella_pan(0)
    # L'œil est rond en gradins : deux blocs croisés par couche
    for k, (w, h) in enumerate(((3.2, 2.1), (2.4, 2.9))):
        m.box(f"Head__white{k}", size=(w, 0.75, h), at=at(0, 2.85, 0.3 + 0.01 * k), role="white", chamfer=0.2, rot=rot)
    for k, (w, h) in enumerate(((2.1, 1.4), (1.5, 2.0))):
        m.box(f"Head__iris{k}", size=(w, 0.3, h), at=at(0, 2.95, 0.66 + 0.01 * k), role="iris", chamfer=0.1, rot=rot)
    m.box("Head__pupil", size=(1.0, 0.25, 1.35), at=at(0, 2.95, 0.82), role="ink", chamfer=0.15, rot=rot)
    m.box("Head__shine", size=(0.6, 0.2, 0.6), at=at(-0.45, 2.45, 0.92), role="white", chamfer=0.1, rot=rot)
    # Grosse paupière qui pend d'un côté : il a l'air de préparer une farce
    m.box("Head__lid", size=(3.1, 1.0, 0.75), at=at(0, 1.45, 0.4), role="paperDark", chamfer=0.2, rot=(rot[0], 7, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.75, 0.2, 0.45), at=at(s * 1.45, 4.6, 0.3), role="blush", chamfer=0.06, rot=rot)
    m.box("Head__mouth", size=(2.4, 0.4, 0.8), at=at(0, 5.6, 0.25), role="ink", chamfer=0.1, rot=rot)
    m.box("Head__tooth", size=(0.5, 0.2, 0.4), at=at(-0.75, 5.4, 0.45), role="white", chamfer=0.06, rot=rot)
    # Langue, trop longue
    a, b, c = Vector(at(0.4, 5.75, 0.3)), Vector(at(0.4, 6.3, 0.95)), Vector(at(0.4, 8.0, 1.05))
    m.beam("Tongue__root", start=tuple(a), end=tuple(b), role="tongue", width=1.2, depth=0.35, chamfer=0.1)
    m.beam("Tongue__tip", start=tuple(b), end=tuple(c), role="tongue", width=1.25, depth=0.38, chamfer=0.14)
    m.beam("Tongue__line", start=tuple(b + Vector((0, -0.2, 0))), end=tuple(b.lerp(c, 0.7) + Vector((0, -0.2, 0))), role="tongueDark", width=0.16, depth=0.12)

    # Sa seule jambe : cuisse, genou, mollet, pied dans une sandale à deux dents
    m.box("Leg__thigh", size=(1.45, 1.45, 2.4), at=(0, 0, 4.3), role="skin", chamfer=0.25)
    m.box("Leg__calf", size=(1.25, 1.25, 1.8), at=(0, 0, 2.3), role="skin", chamfer=0.2)
    m.box("Leg__foot", size=(1.5, 2.3, 0.8), at=(0, -0.35, 1.25), role="skin", chamfer=0.25)
    for k, x in enumerate((-0.48, 0, 0.48)):
        m.box(f"Leg__toe{k}", size=(0.42, 0.4, 0.45), at=(x, -1.6, 1.1), role="skinShade", chamfer=0.1)
    m.box("Leg__sole", size=(2.1, 3.2, 0.4), at=(0, -0.4, 0.75), role="wood", chamfer=0.1)
    for k, y in enumerate((-1.2, 0.4)):
        m.box(f"Leg__tooth{k}", size=(1.9, 0.5, 0.6), at=(0, y, 0.3), role="woodDark", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Leg__strap{side}", start=(0, -1.35, 1.65), end=(s * 0.8, 0.2, 1.55), role="strap", width=0.3, depth=0.25, chamfer=0.06)
    return m


# Caramel et crème, masque et pattes brun foncé, paille, cordon rouge, feuille de lumière verte (Neon en #62D248 dans le jeu)
TANUKI = dict(
    coat=fur("#C97B3A"), coatLight=fur("#E29A55"), dark=fur("#5B3524"), darker=flat("#3E2318"), cream=fur("#FFEBC6"), creamShade=fur("#EBCB98"), skin=flat("#FFF3DC"),
    rim=fur("#A85E2A"), tack=flat("#4A2A1C"), straw=fur("#EDCB74"), strawDark=fur("#C39A48"), cord=flat("#E0452B"), tongue=flat("#FF7FA6"),
    blush=flat("#FF9E8A"), vein=flat("#2E9E3C"), glow=flat("#7DE84F"),
)
TANUKI_HAT = (0, 0.1, 10.35)  # dessous du chapeau, qui penche en arrière


def tanuki_drum():
    # Tanuki tambour (Éthéré) : une boule caramel debout sur deux petites pattes. Son gros ventre crème est tendu comme une
    # peau de tambour, cerclé de clous ; masque brun autour des yeux, museau crème, chapeau de paille penché en arrière et
    # noué sous le menton, une feuille de lumière verte plantée dessus, grosse queue annelée. Ses bras (ArmL, ArmR) tapent
    m = new("TanukiDrum", **TANUKI)  # noqa: F821
    # Corps : une boule en gradins
    for k, (z, h, a, b) in enumerate(((0.9, 0.9, 2.2, 3.1), (1.8, 1.1, 3.1, 3.75), (2.9, 1.9, 3.75, 3.75), (4.8, 1.2, 3.75, 3.2), (6.0, 1.1, 3.2, 2.3))):
        m.prism(f"Body__ball{k}", radius=a, height=h, at=(0, 0, z + h / 2), role="coat", sides=8, turn=22.5, taper=b / a)
    for k, (z, w) in enumerate(((5.6, 2.6), (4.2, 3.0), (2.8, 2.6))):
        m.box(f"Body__back{k}", size=(w, 0.5, 1.0), at=(0, 3.45 - 0.35 * abs(k - 1), z), role="dark", chamfer=0.12)
    # Ventre-tambour : cercle brun, peau crème bombée, clous tout autour
    for k, (r, y, d, t, role) in enumerate(((3.1, -2.95, 1.2, 0.94, "rim"), (2.6, -3.7, 0.6, 0.94, "cream"), (2.1, -4.05, 0.4, 0.9, "skin"), (1.45, -4.28, 0.3, 0.88, "skin"))):
        m.prism(f"Body__drum{k}", radius=r, height=d, at=(0, y, 4.0), role=role, sides=8, turn=22.5, rot=(90, 22.5, 0), taper=t)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Body__tack{k}", size=(0.5, 0.35, 0.5), at=(math.cos(a) * 2.72, -3.6, 4.0 + math.sin(a) * 2.72), role="tack", chamfer=0.12)
    m.box("Body__navel", size=(0.5, 0.2, 0.5), at=(0, -4.5, 3.75), role="creamShade", chamfer=0.1)

    # Tête : large, joues en pointe, masque qui tombe sous les yeux
    m.box("Head__skull", size=(6.0, 4.5, 2.4), at=(0, -0.2, 8.0), role="coat", chamfer=0.6)
    m.box("Head__crown", size=(5.2, 4.1, 1.9), at=(0, -0.2, 9.6), role="coat", chamfer=0.5)
    m.box("Head__blaze", size=(1.1, 0.4, 1.8), at=(0, -2.2, 9.4), role="coatLight", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        # Joues touffues, en trois pointes
        m.box(f"Head__cheek{side}", size=(1.5, 2.6, 2.0), at=(s * 3.0, -0.7, 7.9), role="cream", chamfer=0.3)
        for k, (x, z, w) in enumerate(((3.85, 8.4, 0.9), (4.0, 7.7, 1.1), (3.6, 7.05, 0.9))):
            m.box(f"Head__tuft{side}{k}", size=(w, 1.9 - 0.2 * k, 0.75), at=(s * x, -0.6, z), role="cream", chamfer=0.18, rot=(0, s * (25 * k - 5), 0))
        m.box(f"Head__mask{side}", size=(2.0, 0.6, 2.0), at=(s * 1.5, -2.3, 8.55), role="dark", chamfer=0.25)
        m.box(f"Head__drop{side}", size=(1.5, 0.6, 1.2), at=(s * 2.2, -2.25, 7.75), role="dark", chamfer=0.22)
        m.box(f"Head__brow{side}", size=(1.35, 0.5, 0.5), at=(s * 1.6, -2.45, 10.0 if s > 0 else 9.75), role="cream", chamfer=0.12, rot=(0, 14 if s > 0 else 4, 0))
        m.box(f"Head__blush{side}", size=(0.8, 0.25, 0.45), at=(s * 1.95, -2.6, 7.4), role="blush", chamfer=0.08)
        # Oreilles rondes qui dépassent sous le chapeau
        m.box(f"Head__ear{side}", size=(1.5, 1.0, 1.8), at=(s * 3.1, -0.3, 10.0), role="dark", chamfer=0.4, rot=(0, s * 62, 0))
        m.box(f"Head__inner{side}", size=(0.8, 0.3, 1.0), at=(s * 3.2, -0.8, 10.05), role="blush", chamfer=0.15, rot=(0, s * 62, 0))
    eyes(m, 1.45, -2.6, 8.6, 1.0, 1.2)  # noqa: F821
    m.box("Head__muzzle", size=(2.2, 1.1, 1.35), at=(0, -2.75, 7.5), role="cream", chamfer=0.25)
    m.box("Head__nose", size=(0.95, 0.5, 0.6), at=(0, -3.35, 7.95), role="ink", chamfer=0.15)
    # Grand sourire ouvert, avec une petite dent
    m.box("Head__mouth", size=(1.7, 0.35, 0.75), at=(0, -3.2, 7.1), role="ink", chamfer=0.12)
    m.box("Head__tongue", size=(1.0, 0.3, 0.35), at=(0.1, -3.32, 6.92), role="tongue", chamfer=0.08)
    m.box("Head__fang", size=(0.35, 0.2, 0.35), at=(-0.5, -3.36, 7.3), role="white", chamfer=0.06)

    # Chapeau de paille penché en arrière, son cordon, la feuille
    tilt = math.radians(-9)
    def hat(x, y, z):
        return (x, TANUKI_HAT[1] + y * math.cos(tilt) - z * math.sin(tilt), TANUKI_HAT[2] + y * math.sin(tilt) + z * math.cos(tilt))
    for k, (z, h, a, b, role) in enumerate(((0.2, 0.4, 3.7, 3.7, "strawDark"), (0.75, 0.75, 3.4, 2.7, "straw"), (1.2, 0.25, 2.8, 2.7, "strawDark"), (1.6, 0.65, 2.6, 1.8, "straw"), (2.0, 0.25, 1.95, 1.85, "strawDark"), (2.35, 0.55, 1.75, 0.9, "straw"), (2.7, 0.35, 0.95, 0.8, "cord"))):
        m.prism(f"Head__hat{k}", radius=a, height=h, at=hat(0, 0, z), role=role, sides=8, turn=22.5, taper=b / a, rot=(-9, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__cord{side}", start=(s * 2.75, -1.6, 10.3), end=(s * 2.35, -2.3, 6.85), role="cord", width=0.3, depth=0.3, chamfer=0.06)
        m.beam(f"Head__chin{side}", start=(s * 2.35, -2.3, 6.85), end=(0, -2.75, 6.55), role="cord", width=0.3, depth=0.3, chamfer=0.06)
        m.box(f"Head__bow{side}", size=(0.85, 0.35, 0.55), at=(s * 0.6, -2.95, 6.45), role="cord", chamfer=0.12, rot=(0, s * 18, 0))
    m.box("Head__knot", size=(0.5, 0.5, 0.5), at=(0, -2.95, 6.5), role="cord", chamfer=0.12)
    # La feuille, penchée de côté : large au milieu, pointue au bout
    lean = math.radians(24)

    def leaf(u, v, y=0.0):
        return hat(u * math.cos(lean) + v * math.sin(lean), y, 2.75 - u * math.sin(lean) + v * math.cos(lean))

    m.beam("HeadGlowA__stem", start=leaf(0, 0), end=leaf(0, 0.9), role="glow", width=0.4, depth=0.4)
    for k, (v, w) in enumerate(((0.95, 1.5), (1.4, 2.5), (1.85, 2.9), (2.3, 2.6), (2.75, 1.9), (3.2, 1.0))):
        m.box(f"HeadGlowA__leaf{k}", size=(w, 0.55, 0.52), at=leaf(0, v), role="glow", chamfer=0.12, rot=(-9, 24, 0))
    m.beam("Head__vein", start=leaf(0, 0.8, -0.28), end=leaf(0, 2.9, -0.28), role="vein", width=0.2, depth=0.2)
    for k, (v, u) in enumerate(((1.25, 0.8), (1.25, -0.8), (1.9, 0.7), (1.9, -0.7))):
        m.beam(f"Head__vein{k}", start=leaf(0, v, -0.28), end=leaf(u, v + 0.5, -0.28), role="vein", width=0.16, depth=0.18)

    # Bras et mains posées de chaque côté du ventre
    for side, s in (("L", 1), ("R", -1)):
        a, b, c = (s * 3.1, -0.4, 5.9), (s * 4.5, -1.7, 4.8), (s * 3.75, -3.5, 4.5)
        m.beam(f"Arm{side}__upper", start=a, end=b, role="dark", width=1.35, depth=1.35, chamfer=0.25)
        m.beam(f"Arm{side}__fore", start=b, end=c, role="dark", width=1.25, depth=1.25, chamfer=0.22)
        m.box(f"Arm{side}__hand", size=(1.45, 1.2, 1.45), at=(s * 3.55, -3.9, 4.5), role="dark", chamfer=0.28)
        for k, z in enumerate((-0.42, 0, 0.42)):
            m.box(f"Arm{side}__finger{k}", size=(0.5, 0.5, 0.34), at=(s * 2.95, -4.35, 4.5 + z), role="darker", chamfer=0.08)
    # Pattes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(1.8, 1.9, 1.5), at=(s * 1.6, -0.2, 1.1), role="dark", chamfer=0.25)
        m.box(f"LegF{side}__foot", size=(2.0, 2.9, 0.9), at=(s * 1.7, -0.8, 0.45), role="dark", chamfer=0.25)
        for k, x in enumerate((-0.55, 0, 0.55)):
            m.box(f"LegF{side}__toe{k}", size=(0.42, 0.4, 0.45), at=(s * 1.7 + x, -2.3, 0.35), role="creamShade", chamfer=0.1)
    # Grosse queue annelée, relevée
    for k, (y, z, w, h, role) in enumerate(((3.6, 2.3, 2.0, 1.6, "coat"), (4.5, 2.6, 2.8, 1.5, "dark"), (5.3, 3.3, 3.4, 1.5, "coat"), (5.8, 4.3, 3.7, 1.5, "dark"), (6.0, 5.4, 3.5, 1.5, "coat"), (5.95, 6.45, 2.9, 1.4, "dark"), (5.75, 7.3, 1.9, 1.2, "dark"))):
        m.box(f"Tail__ring{k}", size=(w, w * 0.85, h), at=(0, y, z), role=role, chamfer=0.4, rot=((-75, -58, -38, -18, 0, 8, 14)[k], 0, 0))
    return m


# Bleu-vert et crème, écharpe vermillon, lames d'acier pâle au tranchant de lumière bleu ciel (Neon en #4FB4F0 dans le jeu)
WEASEL = dict(
    fur=fur("#2F9C97"), furLight=fur("#57C2B4"), furDark=fur("#1C6570"), cream=fur("#FFF1DA"), creamShade=fur("#E8CFA6"), steel=flat("#C9DCEB"),
    steelDark=flat("#7E97B5"), wrap=flat("#E8CFA6"), scarf=fur("#E0452B"), scarfDark=fur("#A92A20"), inner=flat("#FFA3A0"), claw=flat("#F7F0E2"),
    glow=flat("#8FE3FF"),
)


def wind_weasel():
    # Belette des vents (Céleste) : longue et souple, le dos bleu-vert, le ventre et le masque crème. Le cou dressé en S, la
    # queue en panache qui s'enroule, une écharpe vermillon dont les deux pans flottent derrière elle. À chaque patte avant,
    # une grande lame en croissant au tranchant de lumière, tenue par des bandes ; des traits de vent clairs sur les flancs
    m = new("WindWeasel", **WEASEL)  # noqa: F821

    def tube(name, a, b, w, h, role, over=0.5, x=0.0, lift=0.0, chamfer=0.35):
        # Un bloc allongé de a à b, en (y, z), qui déborde un peu sur ses voisins
        (y0, z0), (y1, z1) = sorted((a, b))
        tilt = math.atan2(z1 - z0, y1 - y0)
        length = math.hypot(y1 - y0, z1 - z0) + over
        y, z = (y0 + y1) / 2 - lift * math.sin(tilt), (z0 + z1) / 2 + lift * math.cos(tilt)
        m.box(name, size=(w, length, h), at=(x, y, z), role=role, chamfer=chamfer, rot=(math.degrees(tilt), 0, 0))

    # Corps : un long dos cambré, le ventre crème dessous, une raie foncée dessus
    spine = [(7.4, 3.0), (5.6, 4.0), (3.2, 5.3), (0.6, 5.5), (-1.8, 4.6), (-3.8, 4.3)]
    for k, w in enumerate((2.7, 3.5, 3.3, 3.2, 3.5)):
        tube(f"Body__spine{k}", spine[k], spine[k + 1], w, w * 0.86, "fur", over=0.9, chamfer=0.5)
        tube(f"Body__belly{k}", spine[k], spine[k + 1], w * 0.72, 0.6, "cream", over=0.5, lift=-w * 0.43, chamfer=0.15)
        tube(f"Body__stripe{k}", spine[k], spine[k + 1], 1.2, 0.5, "furDark", over=0.35, lift=w * 0.43, chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__thigh{side}", size=(1.1, 3.0, 2.8), at=(s * 1.65, 5.2, 3.4), role="fur", chamfer=0.45)
        m.box(f"Body__shoulder{side}", size=(1.0, 2.6, 2.6), at=(s * 1.65, -2.6, 3.8), role="fur", chamfer=0.4)
        # Traits de vent, couchés le long des flancs
        for k, (y, z, long, tilt) in enumerate(((1.6, 5.9, 2.6, 8), (0.6, 5.2, 2.2, 4), (2.6, 4.8, 1.6, 14))):
            m.box(f"Body__wind{side}{k}", size=(0.3, long, 0.36), at=(s * 1.7, y, z), role="furLight", chamfer=0.08, rot=(-tilt, 0, 0))

    # Cou en S, poitrail crème, et l'écharpe nouée à sa base
    neck = [(-3.0, 4.5), (-4.1, 5.9), (-4.5, 7.5), (-4.7, 8.9)]
    for k, w in enumerate((3.2, 2.8, 2.6)):
        tube(f"Neck__col{k}", neck[k], neck[k + 1], w, w * 0.9, "fur", over=0.9, chamfer=0.4)
        m.box(f"Neck__bib{k}", size=(w * 0.72, 0.7, 1.9), at=(0, (neck[k][0] + neck[k + 1][0]) / 2 - w * 0.5 + 0.1 * k, (neck[k][1] + neck[k + 1][1]) / 2), role="cream", chamfer=0.2)
    m.box("Neck__scarf0", size=(3.8, 3.5, 1.0), at=(0, -4.0, 6.0), role="scarf", chamfer=0.3, rot=(-28, 0, 0))
    m.box("Neck__scarf1", size=(3.5, 3.2, 0.8), at=(0, -4.25, 6.75), role="scarf", chamfer=0.25, rot=(-16, 0, 0))
    m.box("Neck__knot", size=(1.1, 1.2, 1.1), at=(0, -2.35, 6.75), role="scarfDark", chamfer=0.25)
    for side, s, up in (("L", 1, 0.0), ("R", -1, 0.7)):
        pts = [(0.3, -2.1, 6.8), (0.9, -0.5, 7.9 + up), (1.3, 1.4, 7.9 + up), (1.6, 3.3, 8.8 + up)]
        for k in range(3):
            a, b = pts[k], pts[k + 1]
            m.beam(f"Scarf{side}__cloth{k}", start=(s * a[0], a[1], a[2]), end=(s * b[0], b[1], b[2]), role="scarf" if k < 2 else "scarfDark", width=1.15 + 0.15 * k, depth=0.35, chamfer=0.1)

    # Tête : longue et basse, museau pointu, masque crème, petites oreilles rondes sur les côtés, regard vif
    m.box("Head__skull", size=(3.6, 3.9, 2.4), at=(0, -5.5, 9.7), role="fur", chamfer=0.6)
    m.box("Head__crest", size=(1.3, 3.2, 0.45), at=(0, -5.2, 10.9), role="furDark", chamfer=0.12)
    m.box("Head__jaw", size=(3.0, 3.6, 1.0), at=(0, -6.0, 8.6), role="cream", chamfer=0.3)
    m.box("Head__muzzle", size=(1.9, 2.6, 1.25), at=(0, -8.1, 9.1), role="cream", chamfer=0.35)
    m.box("Head__bridge", size=(1.0, 2.4, 0.45), at=(0, -7.8, 9.8), role="fur", chamfer=0.15)
    m.box("Head__nose", size=(0.85, 0.5, 0.65), at=(0, -9.4, 9.45), role="ink", chamfer=0.15)
    m.box("Head__mouth", size=(1.25, 0.25, 0.22), at=(0, -9.38, 8.8), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__fang{side}", size=(0.3, 0.25, 0.42), at=(s * 0.42, -9.42, 8.6), role="white", chamfer=0.05)
        m.box(f"Head__patch{side}", size=(1.5, 0.6, 1.75), at=(s * 1.1, -7.3, 9.6), role="cream", chamfer=0.25)
        m.box(f"Head__eye{side}", size=(0.85, 0.35, 1.05), at=(s * 1.2, -7.6, 9.75), role="ink", chamfer=0.12)
        m.box(f"Head__shine{side}", size=(0.36, 0.2, 0.4), at=(s * 1.2 - 0.16, -7.78, 10.0), role="white")
        m.box(f"Head__brow{side}", size=(1.4, 0.5, 0.4), at=(s * 1.2, -7.5, 10.5), role="furDark", chamfer=0.1, rot=(0, -s * 14, 0))
        m.box(f"Head__cheek{side}", size=(0.7, 1.8, 1.3), at=(s * 1.85, -6.0, 8.95), role="cream", chamfer=0.25)
        m.box(f"Ear{side}__ear", size=(1.35, 0.8, 1.15), at=(s * 1.85, -4.7, 10.75), role="furDark", chamfer=0.38, rot=(0, s * 38, 0))
        m.box(f"Ear{side}__inner", size=(0.75, 0.3, 0.6), at=(s * 1.85, -5.12, 10.75), role="inner", chamfer=0.18, rot=(0, s * 38, 0))

    # Queue en panache, puis son bout crème qui s'enroule
    tail = [(7.0, 3.2), (8.8, 3.3), (10.4, 4.5), (11.1, 6.3), (10.8, 8.2), (9.8, 9.8), (8.4, 10.8), (7.1, 11.0)]
    for k, w in enumerate((1.7, 2.3, 2.8, 3.0, 2.8, 2.1, 1.2)):
        piece = "Tail" if k < 4 else "TailTip"
        tube(f"{piece}__plume{k}", tail[k], tail[k + 1], w, w, "fur" if k < 3 else "furLight" if k == 3 else "cream", over=0.9, chamfer=0.4)

    # Pattes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegB{side}__upper", size=(1.5, 2.0, 2.0), at=(s * 1.75, 5.5, 2.1), role="fur", chamfer=0.35)
        m.box(f"LegB{side}__shin", size=(1.3, 1.4, 1.2), at=(s * 1.75, 5.9, 1.2), role="furDark", chamfer=0.25)
        m.box(f"LegB{side}__paw", size=(1.6, 2.5, 0.9), at=(s * 1.75, 5.2, 0.45), role="cream", chamfer=0.25)
        m.box(f"LegF{side}__upper", size=(1.4, 1.8, 2.0), at=(s * 1.75, -2.8, 2.9), role="fur", chamfer=0.35)
        m.box(f"LegF{side}__fore", size=(1.4, 1.5, 1.7), at=(s * 1.8, -3.0, 1.5), role="furDark", chamfer=0.25)
        m.box(f"LegF{side}__paw", size=(1.6, 2.4, 0.9), at=(s * 1.8, -3.5, 0.45), role="cream", chamfer=0.25)
        for k, x in enumerate((-0.48, 0, 0.48)):
            m.box(f"LegF{side}__claw{k}", size=(0.32, 0.5, 0.35), at=(s * 1.8 + x, -4.8, 0.28), role="claw", chamfer=0.06)
            m.box(f"LegB{side}__claw{k}", size=(0.32, 0.5, 0.35), at=(s * 1.75 + x, 3.85, 0.28), role="claw", chamfer=0.06)
        for k, z in enumerate((1.25, 1.95)):
            m.box(f"LegF{side}__wrap{k}", size=(1.65, 1.75, 0.36), at=(s * 1.85, -3.0, z), role="wrap", chamfer=0.1)
        # La lame : un croissant couché contre l'avant-bras, effilé aux deux bouts, la pointe vers l'arrière et le haut
        cy, cz, r, n, start, sweep = -1.1, 4.7, 3.75, 14, 205, 168
        for k in range(n):
            u = (k + 0.5) / n
            w = 1.45 * math.sin(math.pi * (0.06 + 0.92 * u)) ** 0.9
            mid = math.radians(start + sweep * u)
            long = 2 * r * math.sin(math.radians(sweep / n / 2)) + 0.22
            rot = (math.degrees(mid) + 90, 0, 0)
            # Le tranchant est dehors : la lame s'épaissit vers le centre
            for part, role, d, t, e in ((f"LegF{side}__blade{k}", "steel", w / 2 + 0.1, w, 0.34), (f"LegF{side}GlowA__edge{k}", "glow", 0.0, 0.32, 0.26)):
                m.box(part, size=(e, long, t), at=(s * 2.95, cy + (r - d) * math.cos(mid), cz + (r - d) * math.sin(mid)), role=role, chamfer=0.05, rot=rot)
        m.box(f"LegF{side}__mount", size=(0.9, 1.1, 1.1), at=(s * 2.6, -2.9, 1.9), role="steelDark", chamfer=0.2)
    return m


# Laque noire bleutée (pas plus sombre : sous un quart de bleu, les mutations la prennent pour l'encre des yeux), cordons
# turquoise, filets d'or, ailes ambrées à nervures de braise (Neon en #FF5A14 dans le jeu)
BEETLE = dict(
    lacquer=fur("#272E56"), lacquerLight=fur("#38426C"), lacquerDark=fur("#232953"), under=fur("#5A3F52"), cord=flat("#2CC9BC"), cordDark=flat("#1B8F8B"),
    gold=flat("#EDB53C"), goldDark=flat("#B67C1E"), steel=flat("#D5DEEA"), mask=flat("#98A5C0"), maskDark=flat("#66728F"), wing=flat("#F7C27A"),
    wingDark=flat("#E39A48"), glow=flat("#FF8A3C"),
)


def samurai_beetle():
    # Scarabée samouraï (Céleste) : un scarabée-rhinocéros en armure. Les élytres sont des lames laquées qui se
    # chevauchent, lacées de turquoise et bordées d'or (ElytraL, ElytraR) ; dessous, quatre ailes ambrées pliées. Un casque à
    # visière d'or, un masque de fer à moustache blanche, et une corne immense, fourchue, aux pointes d'acier
    m = new("SamuraiBeetle", **BEETLE)  # noqa: F821
    # Ventre et abdomen, qu'on ne voit que quand la carapace s'ouvre
    for k, (y, w, h) in enumerate(((0.8, 4.8, 3.2), (2.7, 4.9, 3.3), (4.5, 4.3, 3.1), (6.1, 3.2, 2.6))):
        m.box(f"Body__belly{k}", size=(w, 2.1, h), at=(0, y, 4.0 - 0.05 * k), role="under", chamfer=0.4)
    # Corselet : deux étages laqués, un rang de laçage et un filet d'or tout autour
    m.box("Body__chest", size=(6.6, 3.6, 3.6), at=(0, -1.9, 4.5), role="lacquer", chamfer=0.9)
    m.box("Body__chest2", size=(5.4, 3.1, 1.8), at=(0, -1.75, 6.9), role="lacquerLight", chamfer=0.7)
    m.box("Body__lace", size=(6.0, 3.35, 0.5), at=(0, -1.85, 6.2), role="cord", chamfer=0.15)
    m.box("Body__rim", size=(6.75, 0.4, 2.6), at=(0, -0.3, 4.6), role="gold", chamfer=0.12)
    m.box("Body__hump", size=(2.2, 2.2, 1.0), at=(0, -1.9, 8.0), role="lacquer", chamfer=0.35)
    # Petite corne du corselet, pointée vers l'avant
    m.beam("Body__spur0", start=(0, -2.2, 8.1), end=(0, -4.0, 9.3), role="lacquer", width=1.1, depth=1.1, chamfer=0.25)
    for s in (1, -1):
        m.beam(f"Body__spurTip{s}", start=(s * 0.15, -3.8, 9.15), end=(s * 0.85, -4.9, 10.0), role="steel", width=0.6, depth=0.6, chamfer=0.15)

    # Élytres : cinq rangs de trois lames par côté, en tuiles
    z0 = 3.5
    rows = ((0.75, 3.75, 4.75), (2.3, 4.05, 5.0), (3.85, 3.9, 4.75), (5.35, 3.4, 4.0), (6.7, 2.5, 2.9))
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, w, h) in enumerate(rows):
            for j, (a, b) in enumerate(((90, 61), (61, 32), (32, -2))):
                pa, pb = ((w * math.cos(math.radians(d)), z0 + h * math.sin(math.radians(d))) for d in (a, b))
                dx, dz = pb[0] - pa[0], pb[1] - pa[1]
                long, tilt = math.hypot(dx, dz), math.degrees(math.atan2(-dz, dx))
                x, z = (pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2
                if j == 0:
                    x, long = x + 0.02, long - 0.06
                m.box(f"Elytra{side}__plate{k}{j}", size=(long + 0.12, 1.75, 0.6), at=(s * x, y, z), role="lacquerLight" if k % 2 else "lacquer", chamfer=0.14, rot=(0, s * tilt, 0))
                # Le bord arrière de chaque rang : un cordon turquoise, doré sur le dernier
                m.box(f"Elytra{side}__cord{k}{j}", size=(long + 0.05, 0.42, 0.8), at=(s * x, y + 0.75, z), role="gold" if k == 4 else "cord", chamfer=0.1, rot=(0, s * tilt, 0))
        m.box(f"Elytra{side}__tail", size=(2.1, 1.0, 2.6), at=(s * 1.06, 7.35, 4.45), role="lacquerDark", chamfer=0.45)
        m.box(f"Elytra{side}__step", size=(1.9, 0.5, 1.5), at=(s * 1.0, 5.95, 6.5), role="lacquerDark", chamfer=0.15, rot=(0, s * 12, 0))
        # Rosace d'or sur l'épaule
        m.box(f"Elytra{side}__crest", size=(0.35, 1.2, 1.2), at=(s * 3.55, 0.7, 6.1), role="gold", chamfer=0.15, rot=(45, -s * 28, 0))
        # Ailes pliées sous la carapace : Wing va vers l'arrière, WingTip est rabattu dessous et se déplie au bout (demi-tour)
        for k, (y, long, x, w) in enumerate(((1.0, 1.6, 1.15, 1.5), (2.7, 2.2, 1.4, 2.3), (4.4, 1.6, 1.3, 2.0), (5.4, 0.8, 1.0, 1.3))):
            m.box(f"Wing{side}__pane{k}", size=(w, long, 0.26), at=(s * x, y, 6.2), role="wing", chamfer=0.08)
        for k, (y, long, x, w) in enumerate(((5.1, 1.3, 1.05, 1.5), (3.6, 2.0, 1.35, 2.2), (2.0, 1.6, 1.3, 2.0), (0.95, 0.8, 1.2, 1.3))):
            m.box(f"WingTip{side}__pane{k}", size=(w, long, 0.26), at=(s * x, y, 5.86), role="wingDark" if k == 3 else "wing", chamfer=0.08)
        for piece, z, veins in ((f"Wing{side}", 6.2, ((0.7, 0.4, 0.6, 5.7), (0.8, 1.2, 2.0, 5.0))), (f"WingTip{side}", 5.86, ((0.6, 5.7, 0.65, 1.2), (0.9, 5.4, 2.1, 2.2)))):
            for k, (x0, y0, x1, y1) in enumerate(veins):
                m.beam(f"{piece}GlowA__vein{k}", start=(s * x0, y0, z), end=(s * x1, y1, z), role="glow", width=0.2, depth=0.38)

    # Tête : casque à couvre-nuque, visière d'or, masque de fer
    m.box("Head__helmet", size=(4.6, 3.3, 2.3), at=(0, -5.1, 6.0), role="lacquer", chamfer=0.6)
    m.box("Head__dome", size=(3.4, 2.5, 0.9), at=(0, -5.0, 7.3), role="lacquerLight", chamfer=0.35)
    m.box("Head__brim", size=(5.0, 0.9, 0.5), at=(0, -6.75, 5.5), role="gold", chamfer=0.15, rot=(14, 0, 0))
    m.box("Head__face", size=(4.0, 3.0, 2.9), at=(0, -5.1, 3.9), role="mask", chamfer=0.45)
    m.box("Head__chin", size=(2.6, 2.6, 0.8), at=(0, -5.25, 2.35), role="maskDark", chamfer=0.25)
    m.box("Head__nose", size=(0.8, 0.6, 0.9), at=(0, -6.75, 3.95), role="maskDark", chamfer=0.2)
    m.box("Head__mouth", size=(1.7, 0.3, 0.55), at=(0, -6.6, 2.85), role="ink", chamfer=0.08)
    for k, x in enumerate((-0.55, 0.0, 0.55)):
        m.box(f"Head__tooth{k}", size=(0.3, 0.2, 0.3), at=(x, -6.75, 2.95), role="white")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(1.15, 0.35, 1.0), at=(s * 1.1, -6.6, 4.55), role="white", chamfer=0.15)
        m.box(f"Head__pupil{side}", size=(0.6, 0.25, 0.72), at=(s * 0.9, -6.78, 4.52), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.24, 0.15, 0.26), at=(s * 0.9 - 0.12, -6.9, 4.72), role="white")
        m.box(f"Head__brow{side}", size=(1.6, 0.5, 0.4), at=(s * 1.15, -6.75, 5.12), role="ink", chamfer=0.1, rot=(0, -s * 16, 0))
        # Moustache blanche, en deux pointes
        m.beam(f"Head__beard{side}", start=(s * 0.2, -6.85, 3.35), end=(s * 1.9, -6.75, 3.0), role="white", width=0.5, depth=0.5, chamfer=0.12)
        m.beam(f"Head__beardTip{side}", start=(s * 1.75, -6.75, 3.05), end=(s * 2.55, -6.6, 3.55), role="white", width=0.36, depth=0.36, chamfer=0.1)
        # Couvre-nuque : trois lames lacées qui descendent sur les joues
        for k in range(3):
            m.box(f"Head__guard{side}{k}", size=(0.5, 2.9 + 0.2 * k, 1.0), at=(s * (2.4 + 0.3 * k), -4.6, 5.4 - 0.95 * k), role="lacquer" if k != 1 else "lacquerLight", chamfer=0.14, rot=(0, -s * 16, 0))
            m.box(f"Head__guardCord{side}{k}", size=(0.62, 2.7 + 0.2 * k, 0.28), at=(s * (2.52 + 0.3 * k), -4.6, 4.98 - 0.95 * k), role="cord" if k < 2 else "gold", chamfer=0.08, rot=(0, -s * 16, 0))
        m.box(f"Head__flap{side}", size=(1.0, 0.45, 1.3), at=(s * 2.75, -6.3, 5.9), role="gold", chamfer=0.2, rot=(0, s * 14, -s * 24))

    # La corne : elle part du casque, avance et remonte, puis se fend en deux branches fourchues. Une pièce à
    # part : sinon elle décale le centre de la tête, et le calque de l'arc-en-ciel (un peu plus grand) rentre dans les yeux
    horn = [(-5.7, 6.9), (-8.1, 7.6), (-10.0, 9.2), (-10.9, 11.4)]
    for k, w in enumerate((2.4, 2.1, 1.85)):
        (y0, z0_), (y1, z1) = horn[k], horn[k + 1]
        dy, dz = y1 - y0, z1 - z0_
        long = math.hypot(dy, dz)
        e = 0.4 / long
        m.beam(f"Horn__horn{k}", start=(0, y0 - dy * e, z0_ - dz * e), end=(0, y1 + dy * e, z1 + dz * e), role="lacquerLight" if k == 1 else "lacquer", width=w, depth=w, chamfer=0.45)
        m.beam(f"Horn__hornBand{k}", start=(0, y0 + dy * 0.02, z0_ + dz * 0.02), end=(0, y0 + dy * 0.22, z0_ + dz * 0.22), role="cord" if k == 1 else "gold", width=w + 0.4, depth=w + 0.4, chamfer=0.35)
    for s in (1, -1):
        # Chaque branche s'écarte puis remonte en croissant, de plus en plus fine, la pointe d'acier ; une courte épine en dehors
        arc = [(0.0, -10.75, 11.2), (1.9, -11.2, 11.75), (3.5, -11.55, 12.8), (4.2, -11.8, 14.3), (3.9, -11.9, 15.7)]
        for k, w in enumerate((1.75, 1.5, 1.15, 0.75)):
            a, b = arc[k], arc[k + 1]
            e = 0.22 if k else 0.0
            a = tuple(a[q] - (b[q] - a[q]) * e for q in range(3))
            m.beam(f"Horn__fork{s}{k}", start=(s * a[0], a[1], a[2]), end=(s * b[0], b[1], b[2]), role="steel" if k == 3 else "lacquer", width=w, depth=w, chamfer=w * 0.25)
        m.beam(f"Horn__thorn{s}", start=(s * 3.2, -11.5, 12.5), end=(s * 5.0, -11.85, 12.75), role="steel", width=0.75, depth=0.75, chamfer=0.18)
    # Emblème au front : un disque d'or au cœur de braise
    m.box("Head__emblem", size=(1.7, 0.5, 1.7), at=(0, -7.15, 5.75), role="gold", chamfer=0.4, rot=(0, 45, 0))
    m.box("HeadGlowA__ember", size=(0.8, 0.3, 0.8), at=(0, -7.45, 5.75), role="glow", chamfer=0.15, rot=(0, 45, 0))

    # Six pattes coudées, une plaque lacée sur chaque cuisse
    for pair, hip, knee, foot in (("F", (2.5, -2.4, 3.6), (4.5, -3.3, 4.3), (5.1, -4.1, 0.9)), ("M", (2.4, 1.0, 3.2), (4.9, 1.2, 4.2), (5.6, 1.4, 0.9)), ("B", (2.2, 4.0, 3.2), (4.5, 5.3, 4.1), (5.2, 6.6, 0.9))):
        for side, s in (("L", 1), ("R", -1)):
            leg = f"Leg{pair}{side}"
            a, b, c = ((s * p[0], p[1], p[2]) for p in (hip, knee, foot))
            m.beam(f"{leg}__thigh", start=a, end=b, role="lacquerDark", width=1.2, depth=1.2, chamfer=0.3)
            m.box(f"{leg}__knee", size=(1.35, 1.35, 1.2), at=b, role="gold", chamfer=0.35)
            m.beam(f"{leg}__shin", start=b, end=c, role="lacquer", width=0.95, depth=0.95, chamfer=0.22)
            mid = tuple(b[q] * 0.45 + c[q] * 0.55 for q in range(3))
            low = tuple(b[q] * 0.22 + c[q] * 0.78 for q in range(3))
            m.beam(f"{leg}__wrap", start=mid, end=low, role="cord", width=1.2, depth=1.2, chamfer=0.2)
            m.box(f"{leg}__foot", size=(1.3, 1.6, 0.8), at=(c[0], c[1] - 0.25, 0.4), role="lacquerDark", chamfer=0.22)
            for k in (1, -1):
                m.box(f"{leg}__claw{k}", size=(0.38, 0.7, 0.4), at=(c[0] + k * 0.35, c[1] - 1.25, 0.24), role="steel", chamfer=0.08)
    return m


# Gris-mauve, ventre lilas pâle, plaques de roche, corde de paille et papiers blancs, lumière jaune (en jeu : Neon #FFA21E, le
# jaune d'ici y tourne au citron)
CATFISH = dict(
    skin=fur("#7F739E"), skinLight=fur("#9C90BC"), skinDark=fur("#574C78"), belly=fur("#DCD0E6"), bellyShade=fur("#BFB0D0"), fin=fur("#4C3F78"),
    finEdge=fur("#A98BE0"), rock=fur("#5E6474"), rockLight=fur("#7E8698"), rope=flat("#EBCF96"), ropeDark=flat("#C79F5C"), paper=flat("#FFFDF4"),
    gum=flat("#A83A62"), throat=flat("#3A1430"), tooth=flat("#FFF3D6"), iris=flat("#FFD23A"), glow=flat("#FFD23A"),
)

# Ses yeux jaunes et ses dents restent les mêmes sous les mutations
KEEP["QuakeCatfish"] = lambda c: ((c[..., 0] > 0.85) & (c[..., 1] > 0.7) & (c[..., 2] < 0.4)) | ((c[..., 0] > 0.92) & (c[..., 2] > 0.74) & (c[..., 2] < 0.9))  # noqa: F821


def quake_catfish():
    # Poisson-chat des séismes (Secret) : la bête énorme qui dort sous la terre et fait trembler le pays quand elle bouge.
    # Une tête plate et très large, une gueule d'un bord à l'autre aux crocs qui dépassent, des yeux jaunes fendus sous de gros
    # sourcils, quatre longues moustaches de lumière. Le dos porte des plaques de roche d'où sort la même lumière ; autour du cou,
    # la corde sacrée qui devait le retenir et ses papiers pliés. Pas de pattes : il rampe sur ses deux grosses nageoires
    m = new("QuakeCatfish", **CATFISH)  # noqa: F821
    # Tête : crâne plat, museau, lèvre
    m.box("Head__skull", size=(9.2, 6.4, 3.6), at=(0, -7.6, 6.0), role="skin", chamfer=1.1)
    m.box("Head__top", size=(6.6, 5.2, 1.2), at=(0, -7.2, 7.9), role="skinDark", chamfer=0.45)
    m.box("Head__snout", size=(8.2, 2.6, 2.6), at=(0, -11.0, 5.5), role="skin", chamfer=0.8)
    m.box("Head__lip", size=(9.0, 1.5, 1.1), at=(0, -11.9, 4.4), role="skinLight", chamfer=0.4)
    m.box("Head__palate", size=(7.8, 6.2, 0.9), at=(0, -8.6, 4.0), role="gum", chamfer=0.2)
    m.box("Head__rock", size=(2.6, 2.6, 1.1), at=(0, -9.0, 8.5), role="rockLight", chamfer=0.35, rot=(10, 0, 18))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.6, 4.6, 3.0), at=(s * 4.5, -7.2, 5.2), role="skinLight", chamfer=0.6)
        m.box(f"Head__corner{side}", size=(1.2, 4.2, 3.0), at=(s * 3.95, -6.6, 3.1), role="skin", chamfer=0.4)
        for k in range(3):
            m.box(f"Head__gill{side}{k}", size=(0.4, 0.5, 2.3 - 0.3 * k), at=(s * 5.25, -7.0 + 1.0 * k, 5.2), role="skinDark", chamfer=0.1, rot=(12, 0, 0))
        m.box(f"Head__nostril{side}", size=(0.6, 0.3, 0.45), at=(s * 0.9, -12.3, 5.7), role="skinDark", chamfer=0.1)
        # Yeux jaunes fendus, sous un gros sourcil
        m.box(f"Head__socket{side}", size=(2.5, 1.6, 2.1), at=(s * 2.9, -11.0, 7.1), role="skinDark", chamfer=0.45)
        m.box(f"Head__eye{side}", size=(1.7, 0.4, 1.35), at=(s * 2.85, -11.85, 7.0), role="iris", chamfer=0.25)
        m.box(f"Head__pupil{side}", size=(0.5, 0.25, 1.2), at=(s * 2.65, -12.08, 7.0), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.28, 0.15, 0.3), at=(s * 2.65 - 0.4, -12.1, 7.35), role="white")
        m.box(f"Head__brow{side}", size=(2.8, 1.4, 0.8), at=(s * 2.8, -11.5, 8.0), role="rock", chamfer=0.25, rot=(0, -s * 20, 0))
        for k, (x, h) in enumerate(((0.7, 0.6), (1.75, 0.75), (2.8, 0.65), (3.7, 0.9))):
            m.box(f"Head__tooth{side}{k}", size=(0.55, 0.45, h), at=(s * x, -12.15, 3.95 - h / 2 + 0.1), role="tooth", chamfer=0.14)
    # Mâchoire : elle avance, deux crocs montent devant la lèvre
    m.box("Jaw__jaw", size=(8.4, 6.6, 1.7), at=(0, -8.9, 1.6), role="belly", chamfer=0.55)
    m.box("Jaw__lip", size=(9.0, 1.5, 1.2), at=(0, -12.2, 2.0), role="skinLight", chamfer=0.4)
    m.box("Jaw__mouth", size=(7.4, 6.0, 0.5), at=(0, -8.9, 2.5), role="throat", chamfer=0.12)
    m.box("Jaw__tongue", size=(3.6, 4.4, 0.6), at=(0, -9.4, 2.8), role="gum", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        for k, (w, h, z) in enumerate(((0.95, 0.9, 2.9), (0.72, 0.8, 3.6), (0.46, 0.8, 4.2))):
            m.box(f"Jaw__fang{side}{k}", size=(w, w * 0.8, h), at=(s * (3.3 + 0.06 * k), -12.75, z), role="tooth", chamfer=0.1)
        for k, x in enumerate((0.75, 1.9)):
            m.box(f"Jaw__tooth{side}{k}", size=(0.6, 0.45, 0.75), at=(s * x, -12.4, 2.85), role="tooth", chamfer=0.15)
        # Barbillons du menton
        dots = ((1.9, -12.4, 1.3), (2.8, -13.5, 0.9), (4.2, -14.1, 0.65))
        m.beam(f"Jaw__barb{side}", start=(s * dots[0][0], *dots[0][1:]), end=(s * dots[1][0], *dots[1][1:]), role="skinDark", width=0.65, depth=0.65, chamfer=0.16)
        m.beam(f"JawGlowA__barb{side}", start=(s * dots[1][0], *dots[1][1:]), end=(s * dots[2][0], *dots[2][1:]), role="glow", width=0.42, depth=0.42, chamfer=0.1)

    # Les grandes moustaches : elles partent des coins de la lèvre, s'ouvrent et s'envolent vers l'arrière
    for side, s in (("L", 1), ("R", -1)):
        dots = [(3.9, -11.9, 4.7), (6.1, -13.0, 5.9), (7.9, -12.4, 8.0), (8.8, -10.2, 9.8), (9.2, -7.2, 10.6), (9.0, -4.2, 10.0), (8.3, -2.0, 8.7)]
        for k, w in enumerate((1.1, 0.9, 0.75, 0.62, 0.5, 0.36)):
            piece, (a, b) = ("Barb" if k < 3 else "BarbTip") + side, (dots[k], dots[k + 1])
            e = 0.1 if k else 0.0
            a = tuple(a[q] - (b[q] - a[q]) * e for q in range(3))
            part = f"{piece}__root{k}" if k < 2 else f"{piece}GlowA__light{k}"
            m.beam(part, start=(s * a[0], a[1], a[2]), end=(s * b[0], b[1], b[2]), role="skinDark" if k == 0 else "skin" if k == 1 else "glow", width=w, depth=w, chamfer=w * 0.25)
            if k in (2, 3):
                m.box(f"{piece}__knot{k}", size=(w + 0.4,) * 3, at=(s * dots[k][0], *dots[k][1:]), role="skinDark", chamfer=0.3)

    # Corps, croupe et queue : quatre tronçons qui ondulent, ventre clair dessous
    for piece, parts in (("Body", ((-3.6, 4.0, 8.6, 6.2, 3.9), (-0.4, 3.8, 8.0, 5.9, 3.75), (2.2, 2.6, 7.2, 5.3, 3.5))), ("Rear", ((4.3, 3.4, 6.2, 4.7, 3.2), (6.5, 2.2, 5.0, 4.1, 3.05))), ("Tail", ((8.0, 2.6, 3.8, 3.5, 3.2), (9.8, 2.0, 2.6, 2.9, 3.6)))):
        for k, (y, long, w, h, z) in enumerate(parts):
            m.box(f"{piece}__flesh{k}", size=(w, long, h), at=(0, y, z), role="skin", chamfer=min(1.2, w * 0.28))
            m.box(f"{piece}__back{k}", size=(w * 0.62, long * 0.98, h * 0.2), at=(0, y, z + h * 0.45), role="skinDark", chamfer=0.35)
            m.box(f"{piece}__belly{k}", size=(w * 0.82, long * 0.96, h * 0.34), at=(0, y, z - h * 0.39), role="belly" if k % 2 == 0 else "bellyShade", chamfer=0.35)
            for side, s in (("L", 1), ("R", -1)):
                m.box(f"{piece}__spot{side}{k}", size=(0.35, long * 0.42, h * 0.2), at=(s * (w / 2 + 0.02), y + 0.15, z + h * 0.16), role="skinLight", chamfer=0.1)
    # Plaques de roche sur l'échine, la lumière passe entre elles
    plates = (("Body", -2.2, 4.8, 1.7, 7.55, 8), ("Body", 2.6, 4.2, 1.7, 6.75, -7), ("Rear", 4.7, 3.6, 1.8, 6.05, 6), ("Rear", 6.7, 2.7, 1.4, 5.6, -9), ("Tail", 8.5, 2.0, 1.3, 5.4, 7))
    for k, (piece, y, w, long, z, turn) in enumerate(plates):
        m.box(f"{piece}__plate{k}", size=(w, long, 1.2), at=(0, y, z), role="rock" if k % 2 else "rockLight", chamfer=0.35, rot=(-8, 0, turn))
        m.box(f"{piece}GlowA__crack{k}", size=(w * 0.8, long + 0.75, 0.55), at=(0, y, z - 0.28), role="glow", chamfer=0.12, rot=(-8, 0, turn))

    # Nageoire du dos : quatre rayons couchés vers l'arrière
    for k, (y, top, w) in enumerate(((-1.5, 12.4, 1.5), (-0.4, 11.6, 1.4), (0.7, 10.4, 1.3), (1.6, 9.0, 1.1))):
        m.beam(f"Dorsal__ray{k}", start=(0, y, 6.2), end=(0, y + 1.2, top - 0.9), role="fin", width=0.75, depth=w, chamfer=0.2)
        m.beam(f"Dorsal__tip{k}", start=(0, y + 1.1, top - 1.2), end=(0, y + 1.5, top), role="finEdge", width=0.6, depth=w * 0.75, chamfer=0.18)

    m.box("Dorsal__web", size=(0.4, 3.2, 3.0), at=(0, 0.6, 8.0), role="finEdge", chamfer=0.12, rot=(-20, 0, 0))

    # Nageoires avant : épaisses, posées au sol, il se redresse dessus
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Arm{side}__shoulder", size=(2.0, 2.6, 2.2), at=(s * 4.3, -1.5, 2.5), role="skinDark", chamfer=0.6)
        for k, (x, y, w) in enumerate(((8.4, -3.3, 1.7), (8.8, -1.2, 1.8), (7.9, 0.7, 1.6))):
            m.beam(f"Arm{side}__ray{k}", start=(s * 4.5, -1.5 + 0.5 * (k - 1), 2.3), end=(s * x, y, 0.75), role="fin", width=w, depth=0.8, chamfer=0.22)
            m.beam(f"Arm{side}__tip{k}", start=(s * (x - 0.4), y - (y + 1.5) * 0.1, 0.83), end=(s * (x + 0.9), y + (y + 1.2) * 0.25, 0.27), role="finEdge", width=w * 0.8, depth=0.6, chamfer=0.16)

    # Nageoire de la queue : un grand éventail debout
    for k, (y, z, w) in enumerate(((11.9, 9.2, 1.4), (12.7, 7.0, 1.5), (12.9, 4.7, 1.5), (12.3, 2.4, 1.4), (11.4, 0.9, 1.1))):
        m.beam(f"TailTip__ray{k}", start=(0, 10.0, 3.8), end=(0, y - 0.35, z - 0.12 * (z - 3.8)), role="fin", width=0.75, depth=w, chamfer=0.2)
        m.beam(f"TailTip__tip{k}", start=(0, y - 0.5, z - 0.16 * (z - 3.8)), end=(0, y + 0.15, z + 0.08 * (z - 3.8)), role="finEdge", width=0.6, depth=w * 0.8, chamfer=0.16)

    # La corde sacrée : des torons tournés autour du cou, un nœud dessus, et des papiers pliés en éclair
    n = 14
    for k in range(n):
        a, b = (math.radians(-24 + (k + d) * 228 / n) for d in (-0.12, 1.12))
        pa, pb = ((4.95 * math.cos(t), -4.0 + (0.4 if d else -0.4), 4.1 + 3.75 * math.sin(t)) for d, t in enumerate((a, b)))
        m.beam(f"Body__rope{k}", start=pa, end=pb, role="rope" if k % 2 else "ropeDark", width=1.5, depth=1.5, chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__knot{side}", start=(s * 0.2, -4.2, 8.4), end=(s * 2.1, -4.6, 9.5), role="rope", width=1.1, depth=1.1, chamfer=0.3)
        for k, (deg, size, y) in enumerate(((52, 1.0, -4.75), (8, 1.25, -4.5))):
            t = math.radians(deg)
            x, z = 5.75 * math.cos(t) - 0.02, 4.1 + 4.3 * math.sin(t)
            for j in range(3):
                m.box(f"Body__paper{side}{k}{j}", size=(0.22, 1.1 * size, 0.85 * size), at=(s * (x + 0.1 * j), y + (0.6 * size if j % 2 else 0), z - 0.35 - 0.7 * size * j), role="paper", chamfer=0.04, rot=(16, 0, 0))

    # Le sol qui éclate quand il retombe : des lames de roche en éventail, la lumière à leur pied (cachées dans le corps au repos)
    bursts = (
        ("Rift1", 0.0, ((-90, 0.6, 4.9, 1.9), (-25, 0.8, 3.6, 1.5), (45, 0.7, 2.9, 1.4), (130, 0.7, 3.2, 1.5), (205, 0.8, 3.8, 1.5))),
        ("Rift2", 0.5, ((-55, 0.7, 4.4, 1.7), (25, 0.8, 3.0, 1.4), (115, 0.7, 2.6, 1.3), (205, 0.7, 3.3, 1.5))),
        ("Rift3", -0.5, ((-125, 0.7, 4.2, 1.7), (155, 0.8, 3.2, 1.4), (65, 0.7, 2.7, 1.3), (-25, 0.7, 3.4, 1.5))),
    )
    for piece, x, spikes in bursts:
        m.prism(f"{piece}GlowA__pool", radius=2.1, height=0.5, at=(x, -1.2, 1.75), role="glow", sides=7)
        for k, (deg, out, high, wide) in enumerate(spikes):
            t = math.radians(deg)
            a, b = ((x + math.cos(t) * d, -1.2 + math.sin(t) * d, z) for d, z in ((out, 1.4), (out + high * 0.34, 1.4 + high)))
            m.beam(f"{piece}__spike{k}", start=a, end=b, role=("rock", "rockLight")[k % 2], width=wide, depth=wide * 0.8, taper=0.16, chamfer=wide * 0.16)
            m.box(f"{piece}__clod{k}", size=(1.1, 0.9, 0.7), at=(x + math.cos(t + 0.5) * 2.2, -1.2 + math.sin(t + 0.5) * 2.2, 1.7), role=("rockLight", "rock")[k % 2], chamfer=0.2, rot=(k * 13 % 25, k * 17 % 25, k * 50))
    return m


# Plumes noires à reflets de jade, masque vermillon, sourcils et barbe de neige, robe ivoire, pantalon vert profond, or, vent de jade
# (en jeu : Neon #1FC873, le jade d'ici y tourne au cyan)
TENGU = dict(
    feather=fur("#34354E"), featherLight=fur("#4A4C6C"), sheen=fur("#2F7A78"), mask=flat("#D9342B"), maskDark=flat("#A3212A"), maskLight=flat("#F0574A"),
    snow=fur("#F6F1EA"), robe=fur("#EFE3CC"), robeShade=fur("#D3C0A2"), hakama=fur("#24644F"), hakamaDark=fur("#1C4A48"), gold=flat("#F2B632"),
    wood=flat("#8A5636"), woodDark=flat("#64382C"), claw=flat("#F4E7C6"), skin=flat("#E9A23B"), pompom=fur("#E8473A"), tooth=flat("#FFEFC6"),
    throat=flat("#4A1226"), iris=flat("#FFD23A"), glow=flat("#4CF0B4"),
)

# Ses yeux d'or et ses crocs restent les mêmes sous les mutations
KEEP["Tengu"] = lambda c: ((c[..., 0] > 0.9) & (c[..., 1] > 0.78) & (c[..., 2] < 0.4)) | ((c[..., 0] > 0.97) & (c[..., 1] > 0.9) & (c[..., 2] < 0.84))  # noqa: F821


def tengu():
    # Tengu (Secret) : le guerrier-corbeau des montagnes. Masque vermillon au très long nez, gros sourcils et barbe de neige,
    # petit chapeau noir à cordon d'or, robe ivoire croisée à pompons rouges, pantalon vert, hautes sandales à une dent.
    # De grandes ailes noires à moitié ouvertes ; dans la main droite, l'éventail de plumes dont le bord luit comme du vent
    m = new("Tengu", **TENGU)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        # Sandale : une planche, une seule haute dent ; serres dorées de corbeau
        m.box(leg + "tooth", size=(2.0, 1.0, 1.3), at=(s * 2.2, -0.5, 0.65), role="woodDark", chamfer=0.15)
        m.box(leg + "board", size=(2.4, 4.2, 0.55), at=(s * 2.2, -0.7, 1.5), role="wood", chamfer=0.18)
        m.box(leg + "foot", size=(1.7, 2.0, 1.0), at=(s * 2.2, -0.2, 2.2), role="skin", chamfer=0.3)
        for k, x in enumerate((-0.72, 0.0, 0.72)):
            m.beam(leg + f"toe{k}", start=(s * 2.2 + x * 0.7, -0.9, 2.15), end=(s * 2.2 + x * 1.2, -2.5, 2.0), role="skin", width=0.62, depth=0.6, chamfer=0.15)
            m.beam(leg + f"claw{k}", start=(s * 2.2 + x * 1.18, -2.35, 2.05), end=(s * 2.2 + x * 1.3, -3.2, 1.8), role="claw", width=0.44, depth=0.42, chamfer=0.1, taper=0.35)
        m.box(leg + "strap", size=(2.0, 0.5, 0.4), at=(s * 2.2, -1.2, 2.6), role="mask", chamfer=0.1)
        m.box(leg + "shin", size=(1.5, 1.6, 1.8), at=(s * 2.2, 0.1, 3.3), role="snow", chamfer=0.3)
        m.box(leg + "band", size=(1.65, 1.75, 0.35), at=(s * 2.2, 0.1, 3.2), role="gold", chamfer=0.08)
        # Pantalon large, plissé, resserré sous le genou
        m.box(leg + "cuff", size=(2.7, 2.9, 0.8), at=(s * 2.15, 0.1, 4.3), role="hakamaDark", chamfer=0.25)
        m.box(leg + "hakama", size=(3.5, 3.8, 2.8), at=(s * 2.05, 0.1, 5.8), role="hakama", chamfer=0.55)
        for k, x in enumerate((-0.95, 0.15, 1.2)):
            m.box(leg + f"pleat{k}", size=(0.4, 0.3, 2.2), at=(s * (2.05 + x), -1.88, 5.75), role="hakamaDark", chamfer=0.08)

    # Tronc : bassin, ceinture, robe croisée, collier de plumes
    m.box("Body__hips", size=(6.6, 4.2, 1.6), at=(0, 0.1, 7.2), role="hakama", chamfer=0.4)
    m.box("Body__sash", size=(6.5, 4.5, 1.1), at=(0, 0.1, 8.2), role="mask", chamfer=0.25)
    m.box("Body__sashLine", size=(6.65, 4.65, 0.35), at=(0, 0.1, 8.2), role="gold", chamfer=0.08)
    m.box("Body__buckle", size=(1.7, 0.6, 1.5), at=(0, -2.3, 8.2), role="gold", chamfer=0.3)
    m.box("Body__tie0", size=(0.8, 0.4, 2.4), at=(-0.6, -2.35, 6.5), role="mask", chamfer=0.12, rot=(0, 8, 0))
    m.box("Body__tie1", size=(0.8, 0.4, 1.9), at=(0.6, -2.35, 6.7), role="maskDark", chamfer=0.12, rot=(0, -10, 0))
    m.box("Body__chest", size=(7.0, 4.6, 3.6), at=(0, 0.1, 10.3), role="robe", chamfer=0.7)
    m.beam("Body__lapel0", start=(-2.7, -2.3, 11.9), end=(1.1, -2.35, 8.9), role="robeShade", width=0.4, depth=1.1, chamfer=0.12)
    m.beam("Body__lapel1", start=(2.7, -2.4, 11.9), end=(-1.1, -2.5, 8.9), role="hakama", width=0.45, depth=1.1, chamfer=0.12)
    m.box("Body__ruff", size=(6.4, 4.6, 1.3), at=(0, 0.2, 12.2), role="feather", chamfer=0.4)
    for k, (x, y, turn) in enumerate(((-2.7, -2.0, 25), (-1.1, -2.5, 10), (1.1, -2.5, -10), (2.7, -2.0, -25), (-3.4, 0.2, 60), (3.4, 0.2, -60), (-1.8, 2.5, 10), (1.8, 2.5, -10))):
        m.box(f"Body__ruffTip{k}", size=(1.5, 0.8, 1.5), at=(x, y, 11.8), role="featherLight" if k % 2 else "feather", chamfer=0.3, rot=(0, turn, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Écharpe des moines de montagne : un cordon et deux pompons de chaque côté
        m.beam(f"Body__cord{side}", start=(s * 2.35, -2.5, 11.6), end=(s * 1.9, -2.65, 8.9), role="gold", width=0.5, depth=0.5, chamfer=0.12)
        for k, z in enumerate((11.0, 9.5)):
            m.box(f"Body__pompom{side}{k}", size=(1.35, 1.1, 1.35), at=(s * (2.28 - 0.22 * k), -2.95, z), role="pompom", chamfer=0.45)

    # Tête : plumes noires, masque, sourcils en aile, moustache ; petit chapeau au front
    m.box("Head__skull", size=(6.4, 5.2, 5.0), at=(0, 0.3, 15.4), role="feather", chamfer=1.0)
    m.box("Head__mask", size=(5.9, 1.6, 4.4), at=(0, -2.5, 15.2), role="mask", chamfer=0.6)
    m.box("Head__forehead", size=(4.4, 1.0, 1.0), at=(0, -3.0, 17.0), role="maskLight", chamfer=0.35)
    m.box("Head__mouth", size=(3.4, 0.5, 1.0), at=(0, -3.2, 13.2), role="throat", chamfer=0.12)
    m.box("Head__hat", size=(2.2, 1.9, 1.7), at=(0, -2.2, 18.5), role="feather", chamfer=0.35)
    m.box("Head__hatBand", size=(2.35, 2.05, 0.45), at=(0, -2.2, 18.0), role="gold", chamfer=0.1)
    m.box("Head__hatTop", size=(1.2, 1.0, 0.5), at=(0, -2.2, 19.5), role="featherLight", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(2.1, 0.5, 1.5), at=(s * 1.65, -3.25, 15.75), role="maskDark", chamfer=0.3)
        m.box(f"Head__eye{side}", size=(1.6, 0.35, 1.0), at=(s * 1.65, -3.5, 15.7), role="iris", chamfer=0.2)
        m.box(f"Head__pupil{side}", size=(0.5, 0.25, 0.85), at=(s * 1.4, -3.7, 15.7), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.25, 0.14, 0.25), at=(s * 1.4 - 0.32, -3.74, 15.95), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.55, -3.55, 16.25), end=(s * 2.9, -3.5, 17.35), role="snow", width=0.95, depth=1.05, chamfer=0.28)
        m.beam(f"Head__browTip{side}", start=(s * 2.7, -3.4, 17.25), end=(s * 4.5, -2.7, 18.9), role="snow", width=0.75, depth=0.85, chamfer=0.2, taper=0.35)
        m.box(f"Head__cheek{side}", size=(1.5, 0.9, 1.3), at=(s * 2.1, -3.2, 14.1), role="maskLight", chamfer=0.4)
        m.beam(f"Head__stache{side}", start=(s * 0.4, -3.6, 13.75), end=(s * 2.7, -3.4, 13.3), role="snow", width=0.7, depth=0.85, chamfer=0.22)
        m.beam(f"Head__stacheTip{side}", start=(s * 2.5, -3.4, 13.4), end=(s * 4.0, -2.9, 12.3), role="snow", width=0.55, depth=0.65, chamfer=0.16, taper=0.4)
        m.box(f"Head__fang{side}", size=(0.5, 0.4, 0.85), at=(s * 1.15, -3.5, 13.0), role="tooth", chamfer=0.13)
        # Plumes des tempes et de la nuque, couchées vers l'arrière
        for k, (a, b, w) in enumerate((((2.7, -0.8, 16.6), (4.6, 1.8, 18.8), 1.3), ((3.0, -0.4, 15.2), (5.0, 2.4, 16.2), 1.3), ((2.8, 0.2, 13.8), (4.4, 2.8, 13.6), 1.2))):
            a, b = (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2])
            m.beam(f"Head__tuft{side}{k}", start=a, end=b, role=("feather", "featherLight", "sheen")[k], width=0.7, depth=w, chamfer=0.2, taper=0.4)
    for k, (y, z, ty, tz) in enumerate(((-0.6, 17.6, 1.4, 20.0), (0.8, 17.4, 3.4, 19.2), (2.0, 16.4, 4.6, 17.4), (2.2, 15.0, 4.8, 15.2))):
        m.beam(f"Head__crest{k}", start=(0, y, z), end=(0, ty, tz), role=("feather", "sheen", "featherLight", "feather")[k], width=1.5, depth=1.2, chamfer=0.25, taper=0.4)
    # Le nez, pièce à part : il dépasse trop du visage pour l'arc-en-ciel des mutations
    m.beam("Nose__base", start=(0, -3.1, 14.7), end=(0, -5.4, 14.9), role="mask", width=1.5, depth=1.4, chamfer=0.35)
    m.beam("Nose__middle", start=(0, -5.1, 14.87), end=(0, -7.8, 15.45), role="mask", width=1.2, depth=1.15, chamfer=0.3)
    m.beam("Nose__tip", start=(0, -7.5, 15.38), end=(0, -9.2, 16.1), role="maskLight", width=1.3, depth=1.25, chamfer=0.4)
    # Menton et barbe pointue
    m.box("Jaw__chin", size=(3.9, 1.4, 1.2), at=(0, -2.7, 12.35), role="mask", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__tooth{side}", size=(0.5, 0.35, 0.6), at=(s * 0.6, -3.35, 12.95), role="tooth", chamfer=0.12)
        m.beam(f"Jaw__beard{side}", start=(s * 1.2, -3.2, 12.3), end=(s * 0.8, -3.9, 9.9), role="snow", width=1.1, depth=0.8, chamfer=0.25, taper=0.4)
    m.beam("Jaw__beard", start=(0, -3.4, 12.4), end=(0, -4.3, 8.9), role="snow", width=1.4, depth=0.9, chamfer=0.3, taper=0.35)

    # Bras : manches larges ; à gauche les griffes ouvertes, à droite l'éventail levé
    for side, s in (("L", 1), ("R", -1)):
        elbow = (s * 5.6, -0.7, 9.2)
        hand = (6.6, -3.6, 8.6) if s > 0 else (-7.5, -3.2, 9.9)
        m.box(f"Arm{side}__shoulder", size=(2.4, 2.8, 2.6), at=(s * 4.0, 0.1, 11.2), role="robe", chamfer=0.6)
        m.beam(f"Arm{side}__sleeve", start=(s * 4.1, 0.0, 11.1), end=elbow, role="robe", width=2.2, depth=2.2, chamfer=0.5)
        mid = tuple(elbow[q] + (hand[q] - elbow[q]) * 0.75 for q in range(3))
        m.beam(f"Forearm{side}__sleeve", start=tuple(elbow[q] - (hand[q] - elbow[q]) * 0.1 for q in range(3)), end=mid, role="robe", width=2.5, depth=2.7, chamfer=0.45)
        m.box(f"Forearm{side}__drape", size=(1.1, 2.0, 2.4), at=((elbow[0] + mid[0]) / 2, (elbow[1] + mid[1]) / 2 + 0.3, (elbow[2] + mid[2]) / 2 - 1.6), role="robeShade", chamfer=0.3)
        cuff = tuple(elbow[q] + (hand[q] - elbow[q]) * 0.68 for q in range(3))
        m.beam(f"Forearm{side}__cuff", start=cuff, end=tuple(elbow[q] + (hand[q] - elbow[q]) * 0.84 for q in range(3)), role="hakama", width=2.75, depth=2.95, chamfer=0.4)
        m.box(f"Forearm{side}__hand", size=(1.7, 1.7, 1.6), at=hand, role="feather", chamfer=0.45)
    for k, (x, z) in enumerate(((-0.6, 0.45), (0.15, 0.6), (0.75, 0.2))):
        a, b, c = (6.6 + x, -4.1, 8.7 + z), (6.7 + x * 1.5, -5.3, 8.9 + z * 1.6), (6.7 + x * 1.5, -6.1, 8.3 + z * 1.6)
        m.beam(f"ForearmL__finger{k}", start=a, end=b, role="feather", width=0.6, depth=0.6, chamfer=0.15)
        m.beam(f"ForearmL__claw{k}", start=tuple(b[q] - (c[q] - b[q]) * 0.2 for q in range(3)), end=c, role="claw", width=0.48, depth=0.48, chamfer=0.12, taper=0.3)
    m.box("ForearmR__thumb", size=(1.9, 0.6, 0.7), at=(-7.6, -4.1, 10.0), role="featherLight", chamfer=0.18)

    # L'éventail : un manche de bois, sept plumes en rayons, leur bord luit
    hx, hy, hz = -7.7, -3.8, 9.9
    m.beam("Fan__handle", start=(hx + 0.45, hy, hz - 1.9), end=(hx - 0.45, hy, hz + 1.9), role="wood", width=0.6, depth=0.6, chamfer=0.14)
    m.box("Fan__knob", size=(0.95, 0.95, 0.6), at=(hx + 0.45, hy, hz - 1.9), role="gold", chamfer=0.2)
    for k in range(7):
        t = math.radians(104 + (k - 3) * 25)
        ray = lambda d, y=0.0: (hx - 0.45 + math.cos(t) * d, hy + y + (0.14 if k % 2 else 0.0), hz + 1.9 + math.sin(t) * d)  # noqa: E731, B023
        long = (4.4, 4.9, 5.2, 5.4, 5.2, 4.9, 4.4)[k]
        m.beam(f"Fan__vane{k}", start=ray(0.5), end=ray(long - 0.9), role="snow" if k % 2 else "robeShade", width=0.42, depth=1.7, chamfer=0.14)
        m.beam(f"Fan__rib{k}", start=ray(0.4, -0.28), end=ray(long - 1.3, -0.28), role="gold", width=0.2, depth=0.26, chamfer=0.04)
        m.beam(f"Fan__band{k}", start=ray(long - 1.15), end=ray(long - 0.45), role="mask", width=0.5, depth=1.5, chamfer=0.12)
        m.beam(f"FanGlowA__tip{k}", start=ray(long - 0.55), end=ray(long + 0.55), role="glow", width=0.4, depth=1.3, chamfer=0.14, taper=0.45)
    m.box("Fan__hub", size=(1.5, 0.75, 1.5), at=(hx - 0.45, hy, hz + 2.0), role="gold", chamfer=0.35)

    # Ailes : un bras qui monte, un bout qui s'ouvre ; deux rangs de plumes qui tombent comme des lames
    for side, s in (("L", 1), ("R", -1)):
        root, wrist, end = (1.6, 2.5, 11.4), (6.4, 4.0, 16.8), (10.6, 4.4, 16.2)
        pt = lambda a, b, u: tuple(a[q] + (b[q] - a[q]) * u for q in range(3))  # noqa: E731
        fl = lambda p: (s * p[0], p[1], p[2])  # noqa: E731, B023
        m.beam(f"Wing{side}__bone", start=fl(root), end=fl(wrist), role="feather", width=1.3, depth=1.7, chamfer=0.4)
        m.box(f"Wing{side}__wrist", size=(1.7, 1.5, 1.9), at=fl(wrist), role="featherLight", chamfer=0.45)
        m.beam(f"WingTip{side}__bone", start=fl(wrist), end=fl(end), role="feather", width=1.1, depth=1.4, chamfer=0.35)
        for k, (u, ex, ez) in enumerate(((0.12, 2.6, 6.6), (0.4, 4.6, 6.8), (0.68, 6.6, 7.6), (0.95, 8.3, 8.9))):
            a, b = pt(root, wrist, u), (ex, 4.6 + 0.12 * k, ez)
            m.beam(f"Wing{side}__long{k}", start=fl((a[0], a[1] + 0.35, a[2])), end=fl(pt(a, b, 0.8)), role="feather" if k % 2 else "featherLight", width=0.5, depth=2.0, chamfer=0.18)
            m.beam(f"Wing{side}__longTip{k}", start=fl(pt(a, b, 0.76)), end=fl(b), role="sheen", width=0.42, depth=1.7, chamfer=0.16, taper=0.35)
            c = pt(a, b, 0.42)
            m.beam(f"Wing{side}__cover{k}", start=fl((a[0], a[1] - 0.1, a[2])), end=fl((c[0], c[1] - 0.35, c[2])), role="featherLight" if k % 2 else "feather", width=0.5, depth=1.9, chamfer=0.18)
        for k, (u, ex, ez) in enumerate(((0.2, 10.0, 8.6), (0.5, 11.8, 9.6), (0.78, 13.2, 11.4), (0.98, 14.0, 13.8))):
            a, b = pt(wrist, end, u), (ex, 4.9 + 0.1 * k, ez)
            m.beam(f"WingTip{side}__long{k}", start=fl((a[0], a[1] + 0.3, a[2])), end=fl(pt(a, b, 0.8)), role="feather" if k % 2 else "featherLight", width=0.5, depth=1.9, chamfer=0.18)
            m.beam(f"WingTip{side}__longTip{k}", start=fl(pt(a, b, 0.76)), end=fl(b), role="sheen", width=0.42, depth=1.55, chamfer=0.16, taper=0.35)
            c = pt(a, b, 0.4)
            m.beam(f"WingTip{side}__cover{k}", start=fl((a[0], a[1] - 0.1, a[2])), end=fl((c[0], c[1] - 0.3, c[2])), role="featherLight" if k % 2 else "feather", width=0.45, depth=1.7, chamfer=0.16)

    # Queue de corbeau : cinq plumes en éventail vers le bas
    for k in range(5):
        x = (k - 2) * 1.25
        m.beam(f"Tail__vane{k}", start=(x * 0.35, 1.9, 7.6), end=(x, 5.0 - abs(k - 2) * 0.3, 4.7), role="feather" if k % 2 else "featherLight", width=1.5, depth=0.5, chamfer=0.16)
        m.beam(f"Tail__tip{k}", start=(x * 0.94, 4.8 - abs(k - 2) * 0.3, 4.95), end=(x * 1.2, 6.2 - abs(k - 2) * 0.4, 3.5), role="sheen", width=1.3, depth=0.42, chamfer=0.14, taper=0.4)

    # Sa rafale : trois petits tourbillons, cachés dans le buste au repos ; des anneaux ouverts, de plus en plus larges
    for n in (1, 2, 3):
        for q, (z, r, w) in enumerate(((7.0, 0.55, 0.6), (8.1, 0.9, 0.7), (9.3, 1.25, 0.8), (10.5, 1.55, 0.85), (11.6, 1.8, 0.8))):
            turn, name = q * 100 + n * 40, f"Gust{n}__snow{q}" if q % 2 else f"Gust{n}GlowA__ring{q}"
            dots = [(r * math.cos(math.radians(turn + a * 48)), 0.1 + r * math.sin(math.radians(turn + a * 48)), z + 0.09 * a) for a in range(7)]
            for k, (a, b) in enumerate(zip(dots, dots[1:])):
                size = w * (0.6, 0.9, 1.0, 1.0, 0.85, 0.5)[k]
                m.beam(f"{name}_{k}", start=tuple(a[c] - (b[c] - a[c]) * 0.12 for c in range(3)), end=tuple(b[c] + (b[c] - a[c]) * 0.12 for c in range(3)), role="snow" if q % 2 else "glow", width=size * 0.7, depth=size, chamfer=0.1)
        m.box(f"Gust{n}__core", size=(0.5, 0.5, 4.8), at=(0, 0.1, 9.3), role="snow", chamfer=0.12)
    return m


# Carapace de charbon, masque d'os, papiers sacrés à encre vermillon (lumière : vert acide, presque jaune)
SPIDER = dict(
    shell=fur("#38354F"), shellLight=fur("#504C6A"), plate=fur("#6A6584"), hair=flat("#34304A"), mask=fur("#F4EEE4"), maskShade=flat("#CFC3B8"),
    bone=flat("#E9DFCF"), socket=flat("#231826"), throat=flat("#3A1030"), cord=flat("#D8402F"), paper=flat("#FFF6E0"), glow=flat("#C8FF1E"),
)
# Pattes : (pièce, angle depuis l'avant, genou (distance, hauteur), pied, avancée de la hanche)
SPIDER_LEGS = (("F", 48, 7.2, 12.8, 12.4, -2.8), ("M", 78, 7.2, 11.6, 12.2, -1.4), ("N", 110, 7.2, 11.2, 12.2, 0.4), ("B", 146, 7.4, 12.0, 12.6, 1.8))


def spider_leg(side, leg):
    # Hanche, genou, cheville et pied d'une patte
    s = 1 if side == "L" else -1
    _, turn, kr, kz, fr, y = next(v for v in SPIDER_LEGS if v[0] == leg)
    t = math.radians(turn)
    at = lambda r, z: (s * (1.2 + math.sin(t) * r), y - math.cos(t) * r, z)  # noqa: E731
    return at(1.5, 6.6), at(kr, kz), at(kr + (fr - kr) * 0.62, kz * 0.42), at(fr, 0.15)


def demon_spider():
    # Araignée-démon (Divin) : elle se cache derrière un masque de démon en os, à cornes. Deux grands yeux vert acide sous des
    # sourcils en colère, quatre petits sur le front, une mâchoire qui s'ouvre et deux crochets. Huit pattes en faux, à
    # genoux d'os ; sur le gros abdomen, un second visage qui luit et des papiers sacrés arrachés d'un temple
    m = new("DemonSpider", **SPIDER)  # noqa: F821
    mix = lambda a, b, u: tuple(a[q] + (b[q] - a[q]) * u for q in range(3))  # noqa: E731
    # Corps : deux blocs et une plaque, ceinture de corde vermillon à la taille
    m.box("Body__main", size=(6.2, 6.6, 4.2), at=(0, -0.9, 6.9), role="shell", chamfer=0.9)
    m.box("Body__plate", size=(4.6, 4.8, 1.2), at=(0, -0.8, 9.1), role="shellLight", chamfer=0.4)
    m.box("Body__ridge", size=(1.5, 4.0, 0.9), at=(0, -0.6, 9.9), role="plate", chamfer=0.3)
    m.box("Body__belly", size=(4.4, 5.2, 0.9), at=(0, -0.9, 4.7), role="shellLight", chamfer=0.3)
    m.box("Body__waist", size=(3.2, 2.4, 3.0), at=(0, 2.9, 7.4), role="shell", chamfer=0.5)
    m.box("Body__cord", size=(3.7, 0.9, 3.5), at=(0, 2.75, 7.4), role="cord", chamfer=0.3)
    # Huit pattes : cuisse montante, genou d'os à épine, tibia, pied en faux. Les avant se plient au genou (pièce Shin)
    for side, s in (("L", 1), ("R", -1)):
        for leg, *_ in SPIDER_LEGS:
            hip, knee, ankle, toe = spider_leg(side, leg)
            name = f"Leg{leg}{side}"
            shin = f"Shin{leg}{side}" if leg == "F" else name
            big = 1.15 if leg == "F" else 1.0
            m.box(f"{name}__hip", size=(2.0, 2.0, 2.0), at=hip, role="shellLight", chamfer=0.5)
            m.beam(f"{name}__thigh", start=hip, end=knee, role="shell", width=1.7 * big, depth=1.9 * big, chamfer=0.4)
            m.beam(f"{name}__band", start=mix(hip, knee, 0.42), end=mix(hip, knee, 0.6), role="mask", width=1.95 * big, depth=2.15 * big, chamfer=0.35)
            m.beam(f"{shin}__spike", start=mix(knee, hip, 0.04), end=(knee[0] + s * 0.5, knee[1], knee[2] + 2.5 * big), role="bone", width=1.0, depth=1.0, chamfer=0.2, taper=0.2)
            m.box(f"{shin}__knee", size=(2.1 * big, 2.1 * big, 2.0 * big), at=knee, role="plate", chamfer=0.5)
            m.beam(f"{shin}__shin", start=knee, end=ankle, role="shellLight", width=1.45 * big, depth=1.6 * big, chamfer=0.35)
            m.beam(f"{shin}__ring", start=mix(knee, ankle, 0.52), end=mix(knee, ankle, 0.72), role="mask", width=1.65 * big, depth=1.8 * big, chamfer=0.3)
            m.beam(f"{shin}__thorn", start=mix(knee, ankle, 0.86), end=(ankle[0] + s * 1.2, ankle[1], ankle[2] + 0.9), role="bone", width=0.6, depth=0.6, chamfer=0.12, taper=0.25)
            m.box(f"{shin}__ankle", size=(1.5 * big, 1.5 * big, 1.3), at=ankle, role="shell", chamfer=0.35)
            m.beam(f"{shin}__scythe", start=ankle, end=toe, role="bone", width=1.15 * big, depth=1.25 * big, chamfer=0.22, taper=0.22)

    # Abdomen : énorme, relevé ; plaques en escalier, bandes d'os sur les flancs, second visage en lumière sur le dos
    tilt = (18, 0, 0)
    m.box("Abdomen__main", size=(9.4, 9.6, 8.0), at=(0, 8.6, 10.0), role="shell", chamfer=1.7, rot=tilt)
    m.box("Abdomen__top", size=(7.0, 7.4, 1.6), at=(0, 7.5, 13.7), role="shellLight", chamfer=0.6, rot=tilt)
    m.box("Abdomen__rear", size=(6.6, 2.2, 5.8), at=(0, 13.4, 11.4), role="shellLight", chamfer=0.7, rot=tilt)
    m.beam("Abdomen__spinner", start=(0, 13.6, 9.2), end=(0, 15.6, 8.4), role="plate", width=2.0, depth=1.8, chamfer=0.4, taper=0.45)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, h) in enumerate(((5.6, 9.4, 4.6), (8.6, 10.4, 5.4), (11.4, 11.4, 4.2))):
            m.box(f"Abdomen__rib{side}{k}", size=(0.6, 1.15, h), at=(s * 4.75, y, z), role="mask", chamfer=0.25, rot=(18 + (k - 1) * 12, 0, 0))
        m.beam(f"Abdomen__thorn{side}0", start=(s * 2.6, 5.6, 13.8), end=(s * 4.0, 4.6, 16.4), role="bone", width=1.1, depth=1.1, chamfer=0.2, taper=0.2)
        m.beam(f"Abdomen__thorn{side}1", start=(s * 2.7, 10.2, 14.6), end=(s * 4.3, 11.4, 17.2), role="bone", width=1.1, depth=1.1, chamfer=0.2, taper=0.2)
        # Papiers sacrés collés sur les flancs, un trait d'encre vermillon
        for k, (y, z, lean) in enumerate(((7.1, 7.4, -6), (10.1, 8.4, 9))):
            m.box(f"Abdomen__paper{side}{k}", size=(0.28, 1.5, 3.6), at=(s * 5.0, y, z), role="paper", chamfer=0.06, rot=(lean, 0, 0))
            m.box(f"Abdomen__ink{side}{k}", size=(0.34, 0.42, 2.2), at=(s * 5.02, y, z), role="cord", chamfer=0.06, rot=(lean, 0, 0))
            m.box(f"Abdomen__seal{side}{k}", size=(0.34, 1.0, 0.45), at=(s * 5.02, y - 0.02, z + 0.8), role="cord", chamfer=0.06, rot=(lean, 0, 0))
        # Second visage, derrière : un œil en amande de chaque côté, une gueule en dents de scie
        m.beam(f"AbdomenGlowA__eye{side}", start=(s * 0.7, 14.1, 12.5), end=(s * 2.8, 13.65, 13.9), role="glow", width=1.2, depth=0.9, chamfer=0.15)
        for k, (a, b) in enumerate((((0.0, 10.2), (0.95, 11.2)), ((0.95, 11.2), (1.9, 10.0)), ((1.9, 10.0), (2.9, 11.4)))):
            back = lambda q: (s * q[0], 14.55 - (q[1] - 11.4) * 0.32, q[1])  # noqa: E731, B023
            m.beam(f"AbdomenGlowA__maw{side}{k}", start=back(a), end=back(b), role="glow", width=0.7, depth=0.8, chamfer=0.1)
    for k, (y, z) in enumerate(((5.4, 14.1), (7.6, 14.9), (9.8, 15.4))):
        m.box(f"Abdomen__ridge{k}", size=(2.6 - 0.4 * k, 1.7, 1.2), at=(0, y, z - 0.3), role="plate", chamfer=0.35, rot=tilt)

    # Tout ce qui tient à la tête est agrandi : c'est le masque qu'on doit voir en premier
    box, beam, k0, (cy, cz) = m.box, m.beam, 1.24, (-5.0, 9.4)
    big = lambda p: (p[0] * k0, cy + (p[1] - cy) * k0, cz + (p[2] - cz) * k0)  # noqa: E731

    def grown_box(name, size, at, **k):
        return box(name, size=tuple(v * k0 for v in size), at=big(at), **k)

    def grown_beam(name, start, end, width, depth, **k):
        m.box = box  # une poutre se construit avec m.box : ne pas l'agrandir deux fois
        beam(name, start=big(start), end=big(end), width=width * k0, depth=depth * k0, **k)
        m.box = grown_box

    m.box, m.beam = grown_box, grown_beam
    # Tête : crâne noir derrière, masque d'os devant, plus large en haut, pommettes hautes
    m.box("Head__skull", size=(6.6, 3.6, 6.2), at=(0, -5.1, 9.6), role="shell", chamfer=1.0)
    m.box("Head__mask", size=(7.2, 1.9, 4.8), at=(0, -7.1, 10.6), role="mask", chamfer=0.7)
    m.box("Head__cheeks", size=(5.6, 1.7, 2.6), at=(0, -7.2, 7.8), role="mask", chamfer=0.6)
    m.box("Head__forehead", size=(5.0, 1.2, 1.5), at=(0, -7.6, 12.5), role="mask", chamfer=0.45)
    m.box("Head__crease", size=(0.5, 0.4, 1.7), at=(0, -8.2, 12.3), role="maskShade", chamfer=0.1)
    m.beam("Head__nose", start=(0, -7.9, 10.9), end=(0, -8.9, 9.1), role="mask", width=1.3, depth=1.1, chamfer=0.3)
    m.box("Head__mouth", size=(4.6, 0.5, 1.4), at=(0, -8.0, 7.5), role="throat", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(2.5, 0.5, 1.9), at=(s * 1.95, -8.0, 10.5), role="socket", chamfer=0.35, rot=(0, -s * 16, 0))
        m.box(f"HeadGlowA__eye{side}", size=(1.9, 0.4, 1.0), at=(s * 1.95, -8.25, 10.45), role="glow", chamfer=0.25, rot=(0, -s * 16, 0))
        m.box(f"Head__pupil{side}", size=(0.4, 0.3, 0.95), at=(s * 1.6, -8.45, 10.4), role="ink", chamfer=0.08)
        m.beam(f"Head__brow{side}", start=(s * 0.5, -8.3, 11.1), end=(s * 3.7, -7.9, 12.7), role="maskShade", width=0.9, depth=1.0, chamfer=0.25)
        for k, (x, z, w) in enumerate(((1.15, 13.0, 0.75), (2.25, 13.35, 0.6))):
            m.box(f"HeadGlowA__small{side}{k}", size=(w, 0.4, w), at=(s * x, -8.15 + 0.35 * k, z), role="glow", chamfer=0.15)
        m.beam(f"Head__cheek{side}", start=(s * 1.5, -8.0, 9.1), end=(s * 3.6, -7.5, 8.5), role="maskShade", width=0.7, depth=0.8, chamfer=0.2)
        # Le rire : les coins de la bouche remontent jusqu'aux pommettes
        m.beam(f"Head__grin{side}", start=(s * 1.9, -8.02, 7.5), end=(s * 3.15, -7.85, 9.0), role="throat", width=0.9, depth=0.6, chamfer=0.12, taper=0.4)
        m.beam(f"Head__mark{side}", start=(s * 3.1, -7.95, 11.2), end=(s * 3.5, -7.6, 8.6), role="cord", width=0.5, depth=0.5, chamfer=0.08, taper=0.4)
        for k, x in enumerate((0.45, 1.3)):
            m.box(f"Head__tooth{side}{k}", size=(0.65, 0.45, 0.6), at=(s * x, -8.2, 7.95), role="bone", chamfer=0.1)
        m.beam(f"Head__tusk{side}", start=(s * 2.1, -8.2, 8.2), end=(s * 2.35, -8.6, 6.5), role="bone", width=0.7, depth=0.65, chamfer=0.12, taper=0.25)
        # Cornes : elles s'écartent, puis se redressent ; un anneau vermillon au pied
        a, b, c, d = (s * 2.2, -6.9, 12.6), (s * 4.3, -7.0, 14.6), (s * 4.9, -7.3, 17.0), (s * 3.9, -7.9, 19.2)
        m.beam(f"Head__hornA{side}", start=a, end=b, role="bone", width=1.7, depth=1.7, chamfer=0.35)
        m.beam(f"Head__hornRing{side}", start=mix(a, b, 0.32), end=mix(a, b, 0.55), role="cord", width=1.95, depth=1.95, chamfer=0.3)
        m.beam(f"Head__hornB{side}", start=mix(b, a, 0.12), end=c, role="bone", width=1.4, depth=1.4, chamfer=0.3)
        m.beam(f"Head__hornC{side}", start=mix(c, b, 0.1), end=d, role="plate", width=1.15, depth=1.15, chamfer=0.22, taper=0.2)
        # Longues mèches noires de chaque côté du masque
        for k, (x, y, z, tx, ty, tz) in enumerate(((3.1, -6.0, 12.2, 4.6, -5.6, 6.4), (3.3, -5.0, 12.0, 4.9, -4.0, 7.8), (2.6, -4.2, 12.6, 3.9, -2.6, 9.6))):
            m.beam(f"Head__lock{side}{k}", start=(s * x, y, z), end=(s * tx, ty, tz), role="hair" if k != 1 else "shellLight", width=1.0, depth=1.3, chamfer=0.25, taper=0.35)
    # Mâchoire du masque et crochets venimeux
    m.box("Jaw__chin", size=(3.8, 1.9, 1.4), at=(0, -7.1, 6.2), role="mask", chamfer=0.45)
    m.box("Jaw__point", size=(1.9, 1.5, 1.3), at=(0, -7.4, 5.2), role="maskShade", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__tooth{side}", size=(0.65, 0.45, 0.65), at=(s * 0.8, -8.05, 6.95), role="bone", chamfer=0.1)
        m.box(f"Fang{side}__base", size=(1.7, 1.9, 1.9), at=(s * 2.9, -6.4, 6.0), role="shellLight", chamfer=0.45)
        m.beam(f"Fang{side}__arm", start=(s * 2.9, -6.6, 5.8), end=(s * 3.1, -8.4, 4.8), role="shell", width=1.4, depth=1.4, chamfer=0.3)
        m.beam(f"Fang{side}__hook", start=(s * 3.1, -8.2, 5.0), end=(s * 2.1, -8.9, 3.0), role="bone", width=1.0, depth=1.0, chamfer=0.2, taper=0.3)
        m.beam(f"Fang{side}GlowA__venom", start=(s * 2.35, -8.75, 3.5), end=(s * 1.9, -9.05, 2.3), role="glow", width=0.6, depth=0.6, chamfer=0.1, taper=0.3)
    m.box, m.beam = box, beam
    return m


# Robe prune, bouts de queue et poitrail crème rosé, encre de nuit (lumière : flammes turquoise)
VIXEN = dict(
    plum=fur("#7A2F62"), plumLight=fur("#96417A"), plumDark=fur("#561F4B"), cream=fur("#FFF0E6"), creamShade=fur("#E8B9C6"), sock=fur("#47234F"),
    claw=flat("#FFF3DC"), inner=flat("#E58CA8"), throat=flat("#3E0E2C"), gold=flat("#E9B04A"), petal=flat("#FF9DC6"), glow=flat("#2FF0DC"),
)
VIXEN_ROOT = (0, 6.0, 8.8)  # naissance des neuf queues


def vixen_tail(n):
    # Une queue de l'éventail (n de 1 à 9, de sa droite à sa gauche) : ses points, de la naissance au bout
    a, long = (n - 5) * 20, (14.2, 15.2, 16.0, 16.6, 17.0, 16.6, 16.0, 15.2, 14.2)[n - 1]
    x, z, out, steps = 0.0, 0.0, [], 12
    layer = 0.0 if n % 2 else 1.1  # une sur deux passe derrière sa voisine
    for q in range(steps + 1):
        u = q / steps
        out.append((VIXEN_ROOT[0] + x, VIXEN_ROOT[1] + layer * min(1, u * 3) + (3.6 + 0.5 * abs(n - 5)) * math.sin(u * 2.5), VIXEN_ROOT[2] + z))
        t = math.radians(a * (0.62 + 0.62 * u))  # elle part serrée contre ses sœurs, puis s'ouvre
        x, z = x + math.sin(t) * long / steps, z + math.cos(t) * long / steps
    return out


def nine_tailed_vixen():
    # Renarde à neuf queues (Divin) : la reine. Haute et fine, robe prune, poitrail crème, bas noirs et griffes. Oreilles immenses,
    # yeux turquoise en fente sous des sourcils de glace, crocs, flamme au front ; une fleur de cerisier et deux épingles d'or à
    # l'oreille, un collier de perles en virgule. Derrière, neuf queues en éventail, une flamme cachée dans chaque bout
    m = new("NineTailedVixen", **VIXEN)  # noqa: F821
    mix = lambda a, b, u: tuple(a[q] + (b[q] - a[q]) * u for q in range(3))  # noqa: E731
    # Corps fin, garrot haut, poitrail en mèches
    m.box("Body__main", size=(5.2, 7.4, 4.6), at=(0, 1.6, 8.0), role="plum", chamfer=1.1)
    m.box("Body__rump", size=(5.6, 3.8, 4.8), at=(0, 4.6, 8.2), role="plum", chamfer=1.1)
    m.box("Body__back", size=(3.2, 7.0, 0.9), at=(0, 2.4, 10.5), role="plumDark", chamfer=0.35)
    m.box("Body__belly", size=(3.6, 6.0, 0.8), at=(0, 1.4, 5.6), role="creamShade", chamfer=0.3)
    m.box("Body__shoulders", size=(5.8, 3.8, 5.2), at=(0, -2.0, 8.6), role="plum", chamfer=1.1)
    m.box("Body__neck", size=(4.2, 3.6, 4.6), at=(0, -3.4, 11.6), role="plum", chamfer=0.9, rot=(22, 0, 0))
    m.box("Body__chest", size=(4.6, 2.2, 4.4), at=(0, -4.2, 9.0), role="cream", chamfer=0.8)
    for k, (x, y, z, tx, ty, tz) in enumerate(((0, -5.0, 10.4, 0, -6.0, 6.0), (1.5, -4.8, 10.6, 2.1, -5.4, 6.9), (-1.5, -4.8, 10.6, -2.1, -5.4, 6.9), (2.5, -4.0, 11.0, 3.7, -4.0, 8.0), (-2.5, -4.0, 11.0, -3.7, -4.0, 8.0))):
        m.beam(f"Body__ruff{k}", start=(x, y, z), end=(tx, ty, tz), role="cream" if k in (0, 3, 4) else "creamShade", width=1.9, depth=1.3, chamfer=0.35, taper=0.35)
    # Collier : cordon d'or, trois perles en virgule turquoise
    m.box("Body__cord", size=(4.9, 4.3, 0.6), at=(0, -3.7, 11.4), role="gold", chamfer=0.2, rot=(14, 0, 0))
    for k, x in enumerate((-1.6, 0.0, 1.6)):
        y, z = -6.05 + abs(x) * 0.12, 10.5 - (0.5 if k == 1 else 0)
        m.box(f"Body__clasp{k}", size=(0.5, 0.6, 0.9), at=(x, y + 0.15, z + 0.7), role="gold", chamfer=0.12)
        m.box(f"BodyGlowA__bead{k}", size=(1.05, 0.8, 1.0), at=(x, y, z), role="glow", chamfer=0.25)
        m.beam(f"BodyGlowA__comma{k}", start=(x + 0.2, y, z - 0.2), end=(x - 0.35, y, z - 1.15), role="glow", width=0.65, depth=0.6, chamfer=0.12, taper=0.35)

    # Pattes : longues, bas de nuit coupés en pointe, trois griffes
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -2.6), ("B", 4.8)):
            name, x = f"Leg{leg}{side}", s * 1.95
            if leg == "B":
                m.box(f"{name}__thigh", size=(2.4, 4.0, 4.4), at=(s * 2.3, y, 7.0), role="plumLight", chamfer=0.8)
                m.beam(f"{name}__hock", start=(x, y - 0.2, 5.8), end=(x, y + 1.1, 3.4), role="plum", width=1.6, depth=1.9, chamfer=0.4)
                m.beam(f"{name}__sock", start=(x, y + 1.2, 3.9), end=(x, y + 0.5, 0.9), role="sock", width=1.5, depth=1.6, chamfer=0.35)
                fy = y + 0.2
            else:
                m.box(f"{name}__shoulder", size=(2.3, 3.0, 4.0), at=(s * 2.3, y, 7.4), role="plumLight", chamfer=0.7)
                m.box(f"{name}__arm", size=(1.7, 1.9, 3.0), at=(x, y, 5.0), role="plum", chamfer=0.4)
                m.box(f"{name}__sock", size=(1.55, 1.7, 3.2), at=(x, y, 2.4), role="sock", chamfer=0.35)
                fy = y
            m.box(f"{name}__point", size=(1.0, 2.0, 1.0), at=(x + s * 0.4, fy + (0.9 if leg == "B" else 0), 4.1), role="sock", chamfer=0.25, rot=(45, 0, 0))
            m.box(f"{name}__paw", size=(2.1, 2.8, 1.2), at=(x, fy - 0.5, 0.65), role="sock", chamfer=0.35)
            for k, dx in enumerate((-0.65, 0.0, 0.65)):
                m.beam(f"{name}__claw{k}", start=(x + dx, fy - 1.7, 0.6), end=(x + dx, fy - 2.6, 0.2), role="claw", width=0.45, depth=0.5, chamfer=0.1, taper=0.35)

    # Tête : large en haut, museau fin ; joues en mèches crème
    m.box("Head__main", size=(6.4, 4.8, 4.8), at=(0, -5.6, 15.2), role="plum", chamfer=1.1)
    m.box("Head__brow", size=(5.0, 1.0, 1.4), at=(0, -7.8, 16.6), role="plumLight", chamfer=0.4)
    m.box("Head__bridge", size=(2.0, 2.6, 1.3), at=(0, -8.7, 15.0), role="plum", chamfer=0.4, rot=(12, 0, 0))
    m.box("Head__muzzle", size=(2.7, 3.0, 1.4), at=(0, -8.9, 14.0), role="cream", chamfer=0.45)
    m.box("Head__nose", size=(1.1, 0.6, 0.7), at=(0, -10.4, 14.55), role="ink", chamfer=0.18)
    m.box("Head__palate", size=(2.0, 2.4, 0.5), at=(0, -8.7, 13.25), role="throat", chamfer=0.12)
    # Flamme au front
    m.beam("HeadGlowA__mark", start=(0, -8.35, 16.1), end=(0, -7.9, 18.3), role="glow", width=0.9, depth=0.5, chamfer=0.12, taper=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"HeadGlowA__mark{side}", start=(s * 0.45, -8.35, 16.5), end=(s * 1.25, -8.05, 17.5), role="glow", width=0.5, depth=0.45, chamfer=0.1, taper=0.3)
        m.box(f"Head__liner{side}", size=(2.1, 0.4, 1.35), at=(s * 1.95, -7.95, 15.35), role="sock", chamfer=0.3, rot=(0, -s * 20, 0))
        m.beam(f"Head__wing{side}", start=(s * 2.6, -7.9, 15.6), end=(s * 3.9, -6.9, 16.7), role="sock", width=0.55, depth=0.6, chamfer=0.12, taper=0.3)
        m.box(f"HeadGlowA__eye{side}", size=(1.55, 0.35, 0.75), at=(s * 1.95, -8.15, 15.35), role="glow", chamfer=0.2, rot=(0, -s * 20, 0))
        m.box(f"Head__pupil{side}", size=(0.34, 0.25, 0.75), at=(s * 1.75, -8.35, 15.3), role="ink", chamfer=0.08)
        m.beam(f"Head__eyebrow{side}", start=(s * 0.7, -8.3, 15.95), end=(s * 3.2, -7.8, 17.1), role="cream", width=0.6, depth=0.7, chamfer=0.18, taper=0.5)
        for k, (z, tx, ty, tz) in enumerate(((14.9, 5.2, -4.6, 15.0), (13.8, 4.9, -4.8, 12.9), (13.2, 3.4, -5.2, 11.6))):
            m.beam(f"Head__cheek{side}{k}", start=(s * 2.3, -6.5, z), end=(s * tx, ty, tz), role="cream" if k != 1 else "creamShade", width=1.3, depth=1.5, chamfer=0.35, taper=0.3)
        m.beam(f"Head__fang{side}", start=(s * 0.95, -9.9, 13.6), end=(s * 0.98, -10.0, 12.3), role="claw", width=0.45, depth=0.45, chamfer=0.1, taper=0.3)
        # Oreilles : immenses, dedans rose, pointe de nuit
        ear = f"Ear{side}"
        a, b, c = (s * 2.0, -5.0, 16.6), (s * 3.5, -4.7, 20.2), (s * 4.1, -4.4, 22.4)
        m.beam(f"{ear}__main", start=a, end=b, role="plum", width=2.9, depth=1.5, chamfer=0.45, taper=0.68)
        m.beam(f"{ear}__tip", start=mix(b, a, 0.08), end=c, role="sock", width=1.85, depth=1.1, chamfer=0.25, taper=0.2)
        m.beam(f"{ear}__inner", start=(a[0] + s * 0.1, a[1] - 0.7, a[2] + 0.5), end=(b[0] - s * 0.05, b[1] - 0.55, b[2] - 0.2), role="inner", width=1.6, depth=0.5, chamfer=0.15, taper=0.5)
        m.beam(f"{ear}__tuft", start=(s * 1.7, -5.9, 17.0), end=(s * 2.6, -5.8, 19.0), role="cream", width=0.9, depth=0.5, chamfer=0.15, taper=0.3)
    m.box("Jaw__main", size=(2.1, 2.9, 0.9), at=(0, -8.3, 12.6), role="cream", chamfer=0.3)
    m.box("Jaw__tongue", size=(1.2, 2.1, 0.3), at=(0, -8.5, 13.05), role="inner", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__tooth{side}", size=(0.4, 0.4, 0.7), at=(s * 0.7, -9.5, 13.2), role="claw", chamfer=0.1)
    # À l'oreille gauche : une fleur de cerisier, deux épingles d'or et leur pendant
    fx, fy, fz = 3.5, -7.2, 17.9
    for k in range(5):
        t = math.radians(90 + k * 72)
        m.beam(f"Head__petal{k}", start=(fx, fy, fz), end=(fx + math.cos(t) * 1.35, fy - 0.1, fz + math.sin(t) * 1.35), role="petal", width=0.4, depth=1.1, chamfer=0.18)
    m.box("Head__pistil", size=(0.75, 0.5, 0.75), at=(fx, fy - 0.25, fz), role="gold", chamfer=0.2)
    m.beam("Head__pin0", start=(2.4, -6.4, 17.1), end=(6.0, -5.6, 19.0), role="gold", width=0.4, depth=0.4, chamfer=0.08)
    m.beam("Head__pin1", start=(2.4, -6.4, 17.0), end=(6.4, -5.6, 17.6), role="gold", width=0.4, depth=0.4, chamfer=0.08)
    m.box("Head__pinKnob0", size=(0.9, 0.9, 0.9), at=(6.0, -5.6, 19.0), role="petal", chamfer=0.25)
    m.box("Head__pinKnob1", size=(0.9, 0.9, 0.9), at=(6.4, -5.6, 17.6), role="petal", chamfer=0.25)

    # Les neuf queues : fines à la naissance, pleines au milieu, bout crème en mèches ; une flamme dort dans chacune
    wide = (1.4, 1.5, 1.8, 2.1, 2.5, 2.8, 3.1, 3.3, 3.5, 3.5, 3.2, 2.9)
    for n in range(1, 10):
        dots, tail, coat = vixen_tail(n), f"Tail{n}", "plum" if n % 2 else "plumLight"
        for q in range(0, 12, 2):
            a, b, w = dots[q], dots[q + 2], wide[q + 1]
            role = coat if q < 8 else ("creamShade" if n % 2 == 0 else "cream")
            m.beam(f"{tail}__part{q}", start=mix(a, b, -0.12), end=mix(a, b, 1.12 if q < 10 else 1.25), role=role, width=w, depth=w * 0.82, chamfer=w * 0.2, **({"taper": {8: 0.86, 10: 0.22}[q]} if q > 6 else {}))
        # Le crème descend en pointes sur la robe
        a, b = dots[8], dots[5]
        side = ((dots[8][2] - dots[7][2]), -(dots[8][0] - dots[7][0]))
        norm = math.hypot(*side)
        for k, (d, u) in enumerate(((-1.0, 0.5), (0.0, 0.8), (1.0, 0.5))):
            shift = (side[0] / norm * d, -1.2, side[1] / norm * d)
            p0, p1 = tuple(a[i] + shift[i] for i in range(3)), tuple(a[i] + (b[i] - a[i]) * u + shift[i] for i in range(3))
            m.beam(f"{tail}__lick{k}", start=p0, end=p1, role="creamShade" if n % 2 == 0 else "cream", width=1.25, depth=0.8, chamfer=0.18, taper=0.25)
        a, b = dots[7], dots[10]
        m.beam(f"Flame{n}__core", start=mix(a, b, 0.25), end=mix(a, b, 0.6), role="cream", width=0.7, depth=0.7, chamfer=0.12)
        m.beam(f"Flame{n}GlowA__heart", start=mix(a, b, 0.1), end=mix(a, b, 0.55), role="glow", width=1.8, depth=1.6, chamfer=0.4)
        m.beam(f"Flame{n}GlowA__tip", start=mix(a, b, 0.45), end=mix(a, b, 1.1), role="glow", width=1.4, depth=1.2, chamfer=0.25, taper=0.2)
        # Deux petites langues de feu de chaque côté
        for k, d in enumerate((-0.75, 0.75)):
            p0 = mix(a, b, 0.2)
            p1 = mix(a, b, 0.78)
            m.beam(f"Flame{n}GlowA__lick{k}", start=(p0[0] + side[0] / norm * d * 0.7, p0[1], p0[2] + side[1] / norm * d * 0.7), end=(p1[0] + side[0] / norm * d * 1.35, p1[1], p1[2] + side[1] / norm * d * 1.35), role="glow", width=0.8, depth=0.8, chamfer=0.14, taper=0.25)
    return m


BUILDERS = {"HauntedUmbrella": haunted_umbrella, "TanukiDrum": tanuki_drum, "WindWeasel": wind_weasel, "SamuraiBeetle": samurai_beetle, "QuakeCatfish": quake_catfish, "Tengu": tengu, "DemonSpider": demon_spider, "NineTailedVixen": nine_tailed_vixen}

PIVOTS = {
    "HauntedUmbrella": {
        "Body": (0, 0, 4.6), "Head": UMBRELLA_TOP, "Tongue": umbrella_pan(0)[0](0.4, 5.75, 0.3), "Leg": (0, 0, 4.6),
        **{f"Flap{n}": UMBRELLA_TOP for n in range(1, 8)},
    },
    "TanukiDrum": {
        "Body": (0, 0, 1.6), "Head": (0, 0, 6.8), "ArmL": (3.1, -0.4, 5.9), "ArmR": (-3.1, -0.4, 5.9), "Tail": (0, 3.2, 2.2),
        "LegFL": (1.6, -0.2, 1.7), "LegFR": (-1.6, -0.2, 1.7),
    },
    "WindWeasel": {
        "Body": (0, 0.8, 3.2), "Neck": (0, -2.8, 4.5), "Head": (0, -4.6, 8.8), "EarL": (1.6, -4.7, 10.3), "EarR": (-1.6, -4.7, 10.3),
        "ScarfL": (0.3, -2.1, 6.8), "ScarfR": (-0.3, -2.1, 6.8), "Tail": (0, 6.8, 3.2), "TailTip": (0, 10.9, 8.0),
        "LegFL": (1.75, -2.8, 3.7), "LegFR": (-1.75, -2.8, 3.7), "LegBL": (1.75, 5.4, 2.9), "LegBR": (-1.75, 5.4, 2.9),
    },
    "SamuraiBeetle": {
        "Body": (0, 1.0, 3.6), "Head": (0, -3.6, 5.0), "Horn": (0, -5.7, 6.9), "ElytraL": (0.9, -0.2, 7.6), "ElytraR": (-0.9, -0.2, 7.6),
        "WingL": (0.8, 0.3, 6.2), "WingR": (-0.8, 0.3, 6.2), "WingTipL": (1.0, 5.6, 6.03), "WingTipR": (-1.0, 5.6, 6.03),
        "LegFL": (2.5, -2.4, 3.6), "LegFR": (-2.5, -2.4, 3.6), "LegML": (2.4, 1.0, 3.2), "LegMR": (-2.4, 1.0, 3.2),
        "LegBL": (2.2, 4.0, 3.2), "LegBR": (-2.2, 4.0, 3.2),
    },
    "QuakeCatfish": {
        "Body": (0, 0.0, 3.0), "Head": (0, -5.0, 4.6), "Jaw": (0, -6.0, 2.6), "BarbL": (3.9, -11.9, 4.7), "BarbR": (-3.9, -11.9, 4.7),
        "BarbTipL": (8.8, -10.2, 9.8), "BarbTipR": (-8.8, -10.2, 9.8), "Rear": (0, 3.2, 3.2), "Tail": (0, 7.2, 3.1), "TailTip": (0, 10.4, 3.7),
        "Dorsal": (0, 0.2, 6.4), "ArmL": (4.0, -1.5, 2.5), "ArmR": (-4.0, -1.5, 2.5),
        "Rift1": (0, -1.2, 1.4), "Rift2": (0.5, -1.2, 1.4), "Rift3": (-0.5, -1.2, 1.4),
    },
    "Tengu": {
        "Body": (0, 0.1, 7.2), "Head": (0, 0.2, 12.8), "Jaw": (0, -1.8, 12.9), "Nose": (0, -3.0, 14.7), "ArmL": (3.8, 0.1, 11.4), "ArmR": (-3.8, 0.1, 11.4),
        "ForearmL": (5.6, -0.7, 9.2), "ForearmR": (-5.6, -0.7, 9.2), "Fan": (-7.6, -3.8, 9.9), "WingL": (1.6, 2.4, 11.4), "WingR": (-1.6, 2.4, 11.4),
        "WingTipL": (6.4, 4.0, 16.8), "WingTipR": (-6.4, 4.0, 16.8), "Tail": (0, 2.0, 7.6), "LegFL": (2.1, 0.1, 6.8), "LegFR": (-2.1, 0.1, 6.8),
        "Gust1": (0, 0.1, 6.7), "Gust2": (0, 0.1, 6.7), "Gust3": (0, 0.1, 6.7),
    },
    "DemonSpider": {
        "Body": (0, 0.0, 6.6), "Abdomen": (0, 3.6, 7.8), "Head": (0, -3.8, 9.0), "Jaw": (0, -6.5, 6.4), "FangL": (3.6, -6.3, 5.7), "FangR": (-3.6, -6.3, 5.7),
        **{f"Leg{leg}{side}": spider_leg(side, leg)[0] for leg in "FMNB" for side in "LR"},
        **{f"ShinF{side}": spider_leg(side, "F")[1] for side in "LR"},
    },
    "NineTailedVixen": {
        "Body": (0, 1.4, 7.4), "Head": (0, -4.2, 13.4), "Jaw": (0, -7.0, 13.0), "EarL": (2.0, -5.0, 17.0), "EarR": (-2.0, -5.0, 17.0),
        "LegFL": (2.0, -2.6, 7.8), "LegFR": (-2.0, -2.6, 7.8), "LegBL": (2.0, 4.8, 7.6), "LegBR": (-2.0, 4.8, 7.6),
        **{f"Tail{n}": VIXEN_ROOT for n in range(1, 10)}, **{f"Flame{n}": vixen_tail(n)[8] for n in range(1, 10)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "HauntedUmbrella": {"Tongue": "Head"},
    "TanukiDrum": {"ArmL": "Body", "ArmR": "Body"},
    "WindWeasel": {"Head": "Neck", "EarL": "Head", "EarR": "Head", "ScarfL": "Neck", "ScarfR": "Neck", "TailTip": "Tail"},
    "SamuraiBeetle": {"Horn": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "QuakeCatfish": {"Jaw": "Head", "BarbL": "Head", "BarbR": "Head", "BarbTipL": "BarbL", "BarbTipR": "BarbR", "Tail": "Rear", "TailTip": "Tail"},
    "Tengu": {"Jaw": "Head", "Nose": "Head", "ForearmL": "ArmL", "ForearmR": "ArmR", "Fan": "ForearmR", "WingTipL": "WingL", "WingTipR": "WingR"},
    "DemonSpider": {"Jaw": "Head", "FangL": "Head", "FangR": "Head", "ShinFL": "LegFL", "ShinFR": "LegFR"},
    "NineTailedVixen": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", **{f"Flame{n}": f"Tail{n}" for n in range(1, 10)}},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {
    "HauntedUmbrella": "#EE6A98", "TanukiDrum": "#62D248", "WindWeasel": "#4FB4F0", "SamuraiBeetle": "#FF5A14",
    "QuakeCatfish": "#FFA21E", "Tengu": "#1FC873", "DemonSpider": "#74E000", "NineTailedVixen": "#14D8B4",
}
