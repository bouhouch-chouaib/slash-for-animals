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


BUILDERS = {"HauntedUmbrella": haunted_umbrella, "TanukiDrum": tanuki_drum, "WindWeasel": wind_weasel}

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
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "HauntedUmbrella": {"Tongue": "Head"},
    "TanukiDrum": {"ArmL": "Body", "ArmR": "Body"},
    "WindWeasel": {"Head": "Neck", "EarL": "Head", "EarR": "Head", "ScarfL": "Neck", "ScarfR": "Neck", "TailTip": "Tail"},
}
