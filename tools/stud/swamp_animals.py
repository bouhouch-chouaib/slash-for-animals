import math
# Animaux du Marais (doc 05 §3, zone hors V0), avec le kit commun tools/stud/animal_kit.py : voir son en-tête
# pour le lancer (remplacer meadow_animals.py par swamp_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans swamp_eggs.py (egg_kit.py). Ses
# animations sont dans Config/AnimalAnims.

LILY_SNAIL = dict(
    skin=fur("#E9C9A1"), skinLight=fur("#F7E2C4"), freckle=flat("#C99B72"), blush=flat("#FF9DB0"),
    leaf=fur("#5DAE4C"), leafDark=fur("#3D8A3A"), rim=fur("#2E6E34"), vein=flat("#A9DE7C"), stem=flat("#4E9440"),
    petal=flat("#FF8CBF"), petalTip=flat("#FFC6DF"), heart=flat("#FFE15A"),
)


def lily_snail():
    # Escargot nénuphar (Épique) : petit escargot dodu, corps sable clair, qui porte en coquille une feuille de
    # nénuphar enroulée en spirale : vert vif, nervures claires qui partent du centre, bord ondulé plus foncé,
    # et la tige de la feuille qui sort derrière en boucle. Une fleur de lotus rose ouverte au sommet, au cœur
    # jaune lumineux. Gros yeux au bout de deux tiges, joues roses, petit sourire
    m = new("LilySnail", **LILY_SNAIL)
    # Corps : un long pied posé au sol, qui s'affine vers l'arrière et se relève en cou à l'avant
    m.box("Body__foot", size=(4.0, 8.6, 1.6), at=(0, 0.2, 0.8), role="skin", chamfer=0.7)
    m.box("Body__sole", size=(4.3, 8.0, 0.5), at=(0, 0.2, 0.25), role="skinLight", chamfer=0.2)
    m.box("Body__neck", size=(3.4, 2.8, 3.6), at=(0, -3.3, 2.6), role="skin", chamfer=1.2)
    m.box("Tail__tip", size=(2.8, 3.0, 1.0), at=(0, 5.45, 0.55), role="skin", chamfer=0.45, taper=0.45)
    for i, (x, y) in enumerate(((1.6, -1.4), (-1.6, 0.6), (1.6, 2.6), (-1.6, -2.6))):
        m.box(f"Body__freckle{i}", size=(0.5, 0.5, 0.12), at=(x * 1.0, y, 1.62), role="freckle", rot=(0, 0, 45))
    # Tête ronde au bout du cou ; joues roses, petit sourire, deux petites cornes molles sous les yeux
    m.box("Head__main", size=(3.8, 3.2, 3.0), at=(0, -3.9, 5.3), role="skin", chamfer=1.15)
    m.box("Head__muzzle", size=(2.6, 0.6, 1.4), at=(0, -5.45, 4.9), role="skinLight", chamfer=0.4)
    m.box("Head__mouth", size=(0.9, 0.2, 0.16), at=(0, -5.8, 4.7), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.2, 0.2, 0.3), at=(s * 0.52, -5.8, 4.83), role="ink")
        m.box(f"Head__cheek{side}", size=(0.8, 0.2, 0.5), at=(s * 1.35, -5.42, 5.0), role="blush", chamfer=0.1)
        m.beam(f"Head__feeler{side}", start=(s * 0.7, -5.0, 5.9), end=(s * 1.1, -6.2, 6.2), role="skin", width=0.45, depth=0.45, chamfer=0.15)
        # Yeux au bout de deux tiges, qui regardent devant
        m.beam(f"Stalk{side}__stem", start=(s * 0.8, -4.0, 6.5), end=(s * 1.35, -4.6, 8.7), role="skin", width=0.6, depth=0.6, chamfer=0.2)
        m.box(f"Stalk{side}__ball", size=(1.5, 1.4, 1.5), at=(s * 1.4, -4.7, 9.15), role="skinLight", chamfer=0.55)
        m.box(f"Stalk{side}__eye", size=(0.95, 0.3, 1.1), at=(s * 1.4, -5.42, 9.15), role="ink", chamfer=0.12)
        m.box(f"Stalk{side}__shine", size=(0.36, 0.2, 0.36), at=(s * 1.4 - 0.2, -5.6, 9.38), role="white")
    # Coquille : la feuille enroulée, un disque épais plus large que le corps (axe X), posé sur le dos. Sur chaque
    # flanc : bord plus foncé, spirale en relief (le bord de la feuille roulée), nervures claires, encoche en V
    cy, cz, R, W = 1.7, 5.6, 4.2, 4.6
    m.prism("Shell__disc", radius=R, height=W, at=(0, cy, cz), role="leaf", sides=12, turn=15, rot=(0, 90, 0))
    for side, s in (("L", 1), ("R", -1)):
        face = s * W / 2
        m.prism(f"Shell__rim{side}", radius=R, height=0.3, at=(face + s * 0.1, cy, cz), role="rim", sides=12, turn=15, rot=(0, 90, 0))
        m.prism(f"Shell__face{side}", radius=R - 0.55, height=0.3, at=(face + s * 0.2, cy, cz), role="leaf", sides=12, turn=15, rot=(0, 90, 0))
        top = face + s * 0.38
        # Nervures de la spirale vers le bord
        for k in range(8):
            t = math.radians(k * 45 + 22.5)
            if k == 5:
                continue  # place de l'encoche
            m.beam(f"Shell__vein{side}{k}", start=(top, cy + math.cos(t) * 2.5, cz + math.sin(t) * 2.5), end=(top, cy + math.cos(t) * (R - 0.75), cz + math.sin(t) * (R - 0.75)),
                   role="vein", width=0.22, depth=0.12)
        # Encoche en V, de la spirale vers le bas-avant
        for e in (-14, 14):
            u = math.radians(247.5 + e)
            m.beam(f"Shell__notch{side}{e}", start=(top, cy + math.cos(math.radians(247.5)) * 2.4, cz + math.sin(math.radians(247.5)) * 2.4), end=(top, cy + math.cos(u) * (R - 0.3), cz + math.sin(u) * (R - 0.3)), role="rim", width=0.5, depth=0.18)
        # Spirale au centre : un tour et demi (le cœur de la feuille roulée)
        steps, turns = 12, 1.5
        pts = []
        for i in range(steps + 1):
            f = i / steps
            t = math.radians(80) + f * turns * 2 * math.pi
            r = 0.45 + f * 1.75
            pts.append((top + s * 0.08, cy + math.cos(t) * r, cz + math.sin(t) * r))
        for i in range(steps):
            m.beam(f"Shell__curl{side}{i}", start=pts[i], end=pts[i + 1], role="leafDark", width=0.42, depth=0.22, chamfer=0.06)
        m.box(f"Shell__eye{side}", size=(0.3, 1.0, 1.0), at=(top + s * 0.05, cy, cz), role="leafDark", chamfer=0.25)
    # Tige de la feuille : sort derrière en boucle
    m.beam("Shell__stem0", start=(0, cy + 3.7, cz - 1.0), end=(0, cy + 5.1, cz - 0.4), role="stem", width=0.6, depth=0.6, chamfer=0.15)
    m.beam("Shell__stem1", start=(0, cy + 5.1, cz - 0.4), end=(0, cy + 5.5, cz + 0.9), role="stem", width=0.6, depth=0.6, chamfer=0.15)
    m.beam("Shell__stem2", start=(0, cy + 5.5, cz + 0.9), end=(0, cy + 4.8, cz + 1.6), role="stem", width=0.55, depth=0.55, chamfer=0.15)
    # Fleur de lotus au sommet : six pétales ouverts, cinq plus droits au milieu, cœur jaune lumineux
    fy, fz = cy - 0.3, cz + 3.75
    lotus(m, (0, fy, fz))
    return m


def lotus(m, at):
    # Fleur de lotus en coupe : pétales larges et ronds, la base près du centre, penchés vers l'extérieur ;
    # ceux du milieu plus droits et plus clairs ; cœur jaune lumineux
    x0, y0, z0 = at
    for ring, (count, off, size, lean, r0, role) in enumerate(((6, 30, (1.9, 0.45, 2.3), 52, 0.45, "petal"), (5, 0, (1.4, 0.4, 2.0), 22, 0.3, "petalTip"))):
        for k in range(count):
            t = math.radians(k * 360 / count + off)
            d = (math.cos(t), math.sin(t))
            h = size[2] / 2
            up, out = math.cos(math.radians(lean)), math.sin(math.radians(lean))
            c = (x0 + d[0] * (r0 + out * h), y0 + d[1] * (r0 + out * h), z0 + up * h)
            m.box(f"Shell__petal{ring}{k}", size=size, at=c, role=role, chamfer=0.4, taper=0.7, rot=(-lean, 0, math.degrees(t) - 90))
    m.box("Shell__cup", size=(1.8, 1.8, 0.7), at=(x0, y0, z0 + 0.1), role="petal", chamfer=0.3)
    m.box("ShellGlowA__heart", size=(1.0, 1.0, 0.8), at=(x0, y0, z0 + 0.55), role="heart", chamfer=0.3)


BEAVER = dict(
    fur=fur("#8A5A3A"), furDark=fur("#5E3B26"), belly=fur("#C9A27A"), muzzle=fur("#E2C7A2"), nose=flat("#2B1E1A"),
    tooth=flat("#FF9A2E"), tail=fur("#4A3C40"), scale=flat("#2F262A"), bark=flat("#7A5A3A"), leaf=flat("#7FA05A"),
    leafLight=flat("#9DBF6E"),
)


def beaver():
    # Castor (Épique) : dodu, sur ses quatre pattes courtes, fourrure brune, poitrail clair. Grosse tête ronde, museau crème, truffe sombre, deux grandes dents orange bien visibles.
    # Il porte en travers de la gueule une branche de saule aux feuilles fines qui pendent. Petites oreilles
    # rondes, pattes arrière palmées, grande queue plate en pagaie, relevée (pour rester compact), écailles
    # en quinconce sur le dessus
    m = new("Beaver", **BEAVER)
    # Corps rond et bas, poitrail clair
    m.box("Body__main", size=(5.4, 6.2, 4.9), at=(0, -0.1, 3.65), role="fur", chamfer=2.2)
    m.box("Body__chest", size=(3.2, 0.5, 2.0), at=(0, -3.3, 2.6), role="belly", chamfer=0.4)
    # Tête : grosse et ronde, posée en avant du corps
    m.box("Head__main", size=(4.8, 4.0, 4.0), at=(0, -3.9, 4.9), role="fur", chamfer=1.5)
    m.box("Head__muzzle", size=(3.0, 1.4, 2.0), at=(0, -6.2, 4.2), role="muzzle", chamfer=0.65)
    m.box("Head__nose", size=(1.05, 0.4, 0.55), at=(0, -6.95, 4.95), role="nose", chamfer=0.16)
    eyes(m, 1.3, -6.0, 5.95, w=0.85, h=1.0)
    for side, s in (("L", 1), ("R", -1)):
        # Deux grandes dents orange sous le museau
        m.box(f"Head__tooth{side}", size=(0.55, 0.32, 1.0), at=(s * 0.3, -6.86, 2.95), role="tooth", chamfer=0.06)
        m.box(f"Head__ear{side}", size=(1.0, 0.6, 0.9), at=(s * 2.2, -3.3, 6.65), role="fur", chamfer=0.35)
        m.box(f"Head__earIn{side}", size=(0.55, 0.2, 0.5), at=(s * 2.2, -3.62, 6.62), role="furDark", chamfer=0.15)
        for k, dz in enumerate((0.15, -0.3)):
            m.beam(f"Head__whisker{side}{k}", start=(s * 1.35, -6.5, 4.2 + dz), end=(s * 2.5, -6.7, 4.4 + dz * 1.8), role="nose", width=0.1, depth=0.1)
    # La branche de saule tenue en travers de la gueule, derrière les dents ; feuilles fines qui pendent
    m.beam("Head__branch", start=(-3.9, -6.2, 3.35), end=(4.1, -6.2, 3.65), role="bark", width=0.48, depth=0.48, chamfer=0.1)
    m.beam("Head__twig", start=(3.1, -6.2, 3.6), end=(3.9, -5.6, 4.6), role="bark", width=0.3, depth=0.3)
    def stick(x):
        # Hauteur du bois à l'abscisse x : la branche, ou la brindille au bout
        if x > 3.1:
            return 3.6 + (x - 3.1) / 0.8 * 1.0, -6.2 + (x - 3.1) / 0.8 * 0.6
        return 3.35 + (x + 3.9) / 8.0 * 0.3, -6.2

    for k, (x, lean, role, twig) in enumerate(((-3.6, 20, "leaf", 0), (-3.0, -15, "leafLight", 0), (-2.3, 10, "leaf", 0), (2.5, -18, "leafLight", 0),
                                                (3.0, 14, "leaf", 0), (3.5, 30, "leafLight", 1), (3.8, -25, "leaf", 1))):
        z, y = stick(x if twig else min(x, 3.05))
        m.box(f"Head__leaf{k}", size=(0.32, 0.18, 1.3), at=(x, y, z - 0.58), role=role, chamfer=0.06, taper=0.4, rot=(0, lean, 0))
    # Pattes courtes ; celles de derrière plus grosses, pieds palmés foncés
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__main", size=(1.4, 1.6, 2.3), at=(s * 1.9, -2.6, 1.15), role="fur", chamfer=0.5)
        m.box(f"LegF{side}__paw", size=(1.5, 1.8, 0.5), at=(s * 1.9, -2.9, 0.25), role="furDark", chamfer=0.18)
        m.box(f"LegB{side}__main", size=(1.8, 2.4, 2.4), at=(s * 2.3, 2.0, 1.4), role="fur", chamfer=0.7)
        m.box(f"LegB{side}__foot", size=(2.0, 2.8, 0.45), at=(s * 2.35, 1.3, 0.23), role="furDark", chamfer=0.15)
        for k, dx in enumerate((-0.6, 0, 0.6)):
            m.box(f"LegB{side}__toe{k}", size=(0.42, 0.5, 0.42), at=(s * 2.35 + dx, -0.2, 0.22), role="furDark", chamfer=0.1)
    # Grande queue plate en pagaie, bien relevée derrière, écailles en quinconce sur le dessus
    m.box("Tail__root", size=(1.9, 1.8, 1.2), at=(0, 3.2, 2.0), role="tail", chamfer=0.4)
    tilt = math.radians(50)
    along, up = (math.cos(tilt), math.sin(tilt)), (-math.sin(tilt), math.cos(tilt))  # (y, z) le long, au-dessus
    cy, cz = 3.9 + 2.0 * along[0], 1.9 + 2.0 * along[1]
    m.box("Tail__paddle", size=(3.3, 4.0, 0.7), at=(0, cy, cz), role="tail", chamfer=0.32, rot=(50, 0, 0))
    for j in range(5):
        for i in range(3 if j % 2 == 0 else 2):
            t, x = -1.7 + j * 0.85, (-0.95 + i * 0.95) if j % 2 == 0 else (-0.48 + i * 0.95)
            y, z = cy + along[0] * t + up[0] * 0.39, cz + along[1] * t + up[1] * 0.39
            m.box(f"Tail__scale{i}{j}", size=(0.7, 0.62, 0.12), at=(x, y, z), role="scale", rot=(50, 0, 0))
    return m


DRAGONFLY = dict(
    jade=fur("#2FBF71"), jadeLight=fur("#8BE3A8"), lens=flat("#27B3D6"), blue=fur("#2E7FE8"), ring=flat("#163A6B"),
    leg=flat("#1F2A3A"), blush=flat("#FF8FA8"), wing=flat("#B8EEF2"), glow=flat("#4FF2E6"),
)


def dragonfly_wing(m, side, s, name, root, length, chord, lift, sweep):
    # Une aile longue et fine qui part du thorax : relevée de `lift` degrés, balayée de `sweep` degrés vers
    # l'avant (-) ou l'arrière (+). Nervure lumineuse le long du bord d'attaque, tache claire près du bout
    from mathutils import Euler, Vector

    rot = (0, -s * lift, s * sweep)
    turn = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()

    def at(along, across, up):
        return tuple(Vector(root) + turn @ Vector((s * along, across, up)))

    lead = -chord / 2 if sweep <= 0 else chord / 2  # le bord vers l'extérieur du corps
    # Silhouette en escalier : étroite à la racine, large au milieu, bout arrondi en deux marches
    m.box(f"Wing{side}__{name}Root", size=(1.0, chord * 0.55, 0.2), at=at(0.5, 0, 0), role="wing", chamfer=0.06, rot=rot)
    m.box(f"Wing{side}__{name}", size=(length - 0.95, chord, 0.2), at=at(0.95 + (length - 0.95) / 2 - 0.02, 0, 0), role="wing", chamfer=0.06, rot=rot)
    m.box(f"Wing{side}__{name}Tip", size=(0.7, chord * 0.72, 0.2), at=at(length + 0.33, 0, 0), role="wing", chamfer=0.06, rot=rot)
    m.box(f"Wing{side}__{name}End", size=(0.45, chord * 0.4, 0.2), at=at(length + 0.88, 0, 0), role="wing", chamfer=0.06, rot=rot)
    m.box(f"Wing{side}GlowA__{name}Vein", size=(length + 0.3, 0.2, 0.14), at=at(length / 2 + 0.35, lead * 0.75, 0.14), role="glow", rot=rot)
    m.box(f"Wing{side}GlowA__{name}Mid", size=(length * 0.7, 0.14, 0.12), at=at(length * 0.45, 0, 0.13), role="glow", rot=rot)
    m.box(f"Wing{side}GlowA__{name}Spot", size=(0.8, 0.42, 0.16), at=at(length - 0.5, lead * 0.55, 0.15), role="glow", rot=rot)


def giant_dragonfly():
    # Libellule géante (Légendaire) : chibi, grosse tête ronde aux deux énormes yeux à facettes bleu lagon
    # (pupille encre et reflet), joues roses, petit sourire, deux courtes antennes. Thorax vert jade, long
    # abdomen bleu cerclé de bleu nuit qui remonte un peu au bout, six pattes fines repliées dessous.
    # Élément fantastique : quatre longues ailes de verre levées en V, parcourues de nervures lumineuses
    # turquoise (Neon, WingLGlowA / WingRGlowA)
    m = new("GiantDragonfly", **DRAGONFLY)
    # Thorax, ventre plus clair
    m.box("Body__thorax", size=(2.8, 3.4, 3.0), at=(0, 0, 3.1), role="jade", chamfer=1.0)
    m.box("Body__belly", size=(1.8, 2.4, 0.5), at=(0, 0, 1.65), role="jadeLight", chamfer=0.2)
    # Six pattes fines, repliées sous le thorax
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-1.0, 0.0, 1.0)):
            knee = (s * 1.9, y - 0.2 + k * 0.2, 1.3)
            m.beam(f"Body__thigh{side}{k}", start=(s * 0.8, y, 2.0), end=knee, role="leg", width=0.3, depth=0.3)
            m.beam(f"Body__shin{side}{k}", start=knee, end=(s * 2.1, y - 0.5 + k * 0.5, 0.036), role="leg", width=0.26, depth=0.26)
    # Tête ronde, plus large que le thorax
    m.box("Head__main", size=(3.8, 3.2, 3.2), at=(0, -3.2, 3.5), role="jade", chamfer=1.2)
    m.box("Head__face", size=(2.6, 0.4, 1.6), at=(0, -4.75, 2.9), role="jadeLight", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        # Gros yeux à facettes, pupille encre et reflet du même côté sur les deux
        m.box(f"Head__lens{side}", size=(2.0, 2.0, 2.0), at=(s * 1.25, -3.9, 4.45), role="lens", chamfer=0.8)
        m.box(f"Head__eye{side}", size=(0.95, 0.3, 1.2), at=(s * 1.3, -4.88, 4.4), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.4, 0.16, 0.42), at=(s * 1.3 - 0.2, -5.04, 4.68), role="white")
        m.box(f"Head__blush{side}", size=(0.6, 0.14, 0.34), at=(s * 1.05, -4.98, 2.9), role="blush")
        m.beam(f"Head__antenna{side}", start=(s * 0.4, -4.0, 5.2), end=(s * 0.9, -4.9, 6.1), role="leg", width=0.18, depth=0.18)
    m.box("Head__smile", size=(0.7, 0.14, 0.16), at=(0, -4.98, 2.5), role="ink")
    # Long abdomen en anneaux, de plus en plus fin, qui remonte un peu ; deux petits crochets au bout
    for k in range(6):
        y, w = 2.0 + k * 0.95, 1.7 - k * 0.15
        m.box(f"Tail__seg{k}", size=(w, 1.0, w), at=(0, y, 3.0 + k * 0.12), role="blue", chamfer=0.35)
        m.box(f"Tail__ring{k}", size=(w + 0.1, 0.18, w + 0.1), at=(0, y + 0.45, 3.0 + k * 0.12), role="ring", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Tail__clasp{side}", start=(s * 0.15, 7.1, 3.65), end=(s * 0.45, 7.8, 3.9), role="ring", width=0.2, depth=0.2)
    # Quatre ailes levées en V : la paire avant balayée vers l'avant, l'arrière vers l'arrière
    for side, s in (("L", 1), ("R", -1)):
        dragonfly_wing(m, side, s, "front", (s * 1.0, -0.55, 4.35), 4.8, 1.25, 28, -12)
        dragonfly_wing(m, side, s, "back", (s * 1.0, 0.55, 4.3), 4.5, 1.15, 24, 16)
    return m


HERON = dict(
    grey=fur("#8C99A8"), greyDark=fur("#5F6B7A"), pale=fur("#EEF1F5"), black=flat("#1C2230"), beak=flat("#F2B33D"),
    leg=flat("#E0B640"), glow=flat("#A98BFF"),
)


def grey_heron():
    # Héron cendré (Légendaire) : grand échassier gris cendré, cou blanc en S rayé de noir devant, tête
    # blanche à bandeau noir qui part de l'œil vers la nuque, long bec en poignard jaune orangé, grands yeux.
    # Ailes repliées gris foncé à épaule noire, longues pattes jaunes fines à quatre doigts. Élément
    # fantastique : comme un feu follet du marais, son aigrette et les longues plumes de son dos brillent
    # d'une lueur lavande (Neon : HeadGlowA, BodyGlowA)
    m = new("GreyHeron", **HERON)
    # Corps : ovale, un peu penché vers l'avant, ventre clair
    m.box("Body__main", size=(4.0, 6.2, 3.8), at=(0, 0.8, 9.0), role="grey", chamfer=1.75, rot=(-10, 0, 0))
    m.box("Body__belly", size=(2.2, 3.0, 0.5), at=(0, 0.0, 7.35), role="pale", chamfer=0.2, rot=(-10, 0, 0))
    m.box("Body__chest", size=(2.6, 0.6, 2.4), at=(0, -2.25, 9.3), role="pale", chamfer=0.4)
    # Longues plumes du dos qui retombent sur la queue, lumineuses
    for k, x in enumerate((-0.85, 0, 0.85)):
        m.beam(f"BodyGlowA__lace{k}", start=(x, 0.2, 11.15), end=(x * 1.5, 5.4 + abs(x) * 0.3, 8.7), role="glow", width=0.75, depth=0.3, taper=0.3)
    # Queue courte, gris foncé
    m.box("Tail__main", size=(2.4, 1.8, 0.7), at=(0, 4.1, 8.3), role="greyDark", chamfer=0.25, rot=(-25, 0, 0))
    # Ailes repliées sur les flancs, épaule noire, pointes foncées vers l'arrière
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Wing{side}__main", size=(0.8, 5.0, 2.8), at=(s * 2.1, 1.0, 9.3), role="greyDark", chamfer=0.3, rot=(-10, 0, 0))
        m.box(f"Wing{side}__shoulder", size=(0.5, 1.4, 1.0), at=(s * 2.42, -1.0, 10.1), role="black", chamfer=0.15)
        m.box(f"Wing{side}__tip", size=(0.6, 2.0, 1.4), at=(s * 2.0, 4.0, 8.6), role="greyDark", chamfer=0.25, rot=(-25, 0, 0), taper=0.5, axis="y")
    # Cou blanc en S : monte vers l'avant, puis repart un peu en arrière sous la tête ; tirets noirs devant
    m.beam("Head__neckLow", start=(0, -1.5, 10.0), end=(0, -2.9, 13.4), role="pale", width=1.5, depth=1.5, taper=0.9)
    m.beam("Head__neckHigh", start=(0, -2.9, 13.2), end=(0, -2.2, 16.2), role="pale", width=1.35, depth=1.35, taper=0.95)
    for k, t in enumerate((0.25, 0.5, 0.75)):
        y, z = -1.5 - 1.4 * t, 10.0 + 3.4 * t
        m.box(f"Head__stripe{k}", size=(0.5, 0.3, 0.6), at=(0, y - 0.78 + 0.05 * k, z), role="black", rot=(-22, 0, 0))
    # Tête blanche, ronde ; bandeau noir qui part derrière l'œil et monte vers la nuque, de chaque côté
    m.box("Head__main", size=(3.4, 3.6, 3.0), at=(0, -2.6, 17.1), role="pale", chamfer=1.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__band{side}", size=(0.2, 1.9, 0.45), at=(s * 1.68, -1.75, 17.75), role="black", chamfer=0.05, rot=(-14, 0, 0))
    m.box("Head__nape", size=(2.0, 0.5, 0.9), at=(0, -0.86, 17.7), role="black", chamfer=0.15)
    eyes(m, 0.85, -4.4, 17.35, w=0.85, h=1.05)
    # Long bec en poignard, légèrement baissé
    m.beam("Head__beak", start=(0, -4.1, 16.6), end=(0, -8.0, 16.15), role="beak", width=0.95, depth=0.8, taper=0.15)
    # Aigrette : deux longues plumes lumineuses qui partent de la nuque vers l'arrière
    m.beam("HeadGlowA__crestA", start=(0.25, -0.75, 18.0), end=(0.5, 3.0, 17.2), role="glow", width=0.55, depth=0.3, taper=0.3)
    m.beam("HeadGlowA__crestB", start=(-0.25, -0.75, 17.8), end=(-0.45, 2.5, 16.5), role="glow", width=0.5, depth=0.28, taper=0.3)
    # Longues pattes jaunes : cuisse grise sous le corps, tibia fin, quatre doigts
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__thigh", size=(1.2, 1.4, 1.8), at=(s * 0.95, 0.9, 7.3), role="grey", chamfer=0.4)
        m.box(f"LegF{side}__shin", size=(0.55, 0.55, 6.7), at=(s * 0.95, 0.9, 3.6), role="leg", chamfer=0.1)
        m.box(f"LegF{side}__knee", size=(0.72, 0.72, 0.6), at=(s * 0.95, 0.9, 3.3), role="leg", chamfer=0.12)
        for k, (dx, dy, ln) in enumerate(((-0.45, -0.75, 1.6), (0, -0.95, 1.9), (0.45, -0.75, 1.6), (0, 0.7, 1.1))):
            m.box(f"LegF{side}__toe{k}", size=(0.3, ln, 0.3), at=(s * 0.95 + dx, 0.9 + dy, 0.15), role="leg", chamfer=0.06,
                  rot=(0, 0, s * (18 if dx < 0 else -18 if dx > 0 else 0)))
    return m


ALLIGATOR = dict(
    green=fur("#4E8A3A"), greenDark=fur("#2F5E2A"), belly=fur("#E3D9A0"), mouth=flat("#B8434E"), tooth=flat("#FFF8E8"),
    claw=flat("#2A2A22"), eye=flat("#FFD23A"), crystal=flat("#7CFF6B"),
)


def gator_crystal(m, name, at, w, h, lean=0):
    # Cristal du dos : un prisme carré posé sur la pointe, effilé en haut, un peu penché vers l'arrière
    m.box(name, size=(w, w, h), at=(at[0], at[1], at[2] + h / 2 - 0.3), role="crystal", taper=0.15, rot=(-lean, 0, 45))


def alligator():
    # Alligator (Mythique) : chibi, long et bas sur quatre pattes courtes écartées, grosse tête plate au large
    # museau, sourire plein de dents (gueule entrouverte, mâchoire `Jaw` tenue par la tête), deux bosses d'yeux
    # sur le dessus. Dos vert sombre à écailles en rangées, ventre crème, queue épaisse qui se recourbe sur le
    # côté (`TailTip` tenue par `Tail`). Élément fantastique : ses yeux jaunes brillent (Neon, HeadGlowA) et les
    # crêtes de son dos et de sa queue sont des cristaux vert marais lumineux (BodyGlowB, TailGlowB)
    m = new("Alligator", **ALLIGATOR)
    # Corps bas et large, ventre crème, écailles foncées en deux rangées sur le dos
    m.box("Body__main", size=(5.2, 6.4, 3.0), at=(0, 0.2, 2.6), role="green", chamfer=1.1)
    m.box("Body__belly", size=(4.0, 5.4, 0.4), at=(0, 0.2, 1.1), role="belly", chamfer=0.15)
    for k, y in enumerate((-2.0, -0.6, 0.8, 2.2)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__scute{side}{k}", size=(1.1, 1.0, 0.35), at=(s * 1.1, y, 4.15), role="greenDark", chamfer=0.12)
    # Crête de cristaux lumineux le long du dos
    for k, (y, h) in enumerate(((-2.0, 2.2), (-0.6, 3.0), (0.8, 2.7), (2.2, 2.0))):
        gator_crystal(m, f"BodyGlowB__crest{k}", (0, y, 4.1), 1.1, h, lean=12)
    # Tête : crâne plat et large, bosses des yeux sur le dessus, large museau devant
    m.box("Head__skull", size=(4.6, 3.6, 2.4), at=(0, -4.2, 3.0), role="green", chamfer=0.9)
    m.box("Head__snout", size=(3.8, 3.0, 1.3), at=(0, -7.1, 3.1), role="green", chamfer=0.55)
    m.box("Head__palate", size=(3.2, 2.8, 0.3), at=(0, -7.0, 2.35), role="mouth")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.5, 0.5, 0.3), at=(s * 0.6, -8.1, 3.85), role="greenDark", chamfer=0.1)
        # Bosse de l'œil, œil jaune lumineux (Neon) et pupille fendue
        m.box(f"Head__brow{side}", size=(1.7, 1.7, 1.5), at=(s * 1.3, -4.6, 4.6), role="greenDark", chamfer=0.5)
        m.box(f"HeadGlowA__eye{side}", size=(1.3, 0.3, 1.15), at=(s * 1.3, -5.5, 4.65), role="eye", chamfer=0.12)
        m.box(f"Head__pupil{side}", size=(0.3, 0.16, 0.95), at=(s * 1.3, -5.68, 4.65), role="ink")
        # Dents du haut le long du museau, qui pointent vers le bas
        for k, y in enumerate((-8.1, -7.2, -6.3, -5.5)):
            m.box(f"Head__tooth{side}{k}", size=(0.36, 0.36, 0.5), at=(s * 1.5, y, 2.2), role="tooth", taper=0.2, rot=(180, 0, 0))
    # Mâchoire du bas, un peu ouverte : langue rose, dents qui pointent vers le haut
    m.box("Jaw__main", size=(3.6, 3.8, 0.9), at=(0, -6.4, 1.15), role="green", chamfer=0.35)
    m.box("Jaw__hinge", size=(3.4, 1.4, 0.9), at=(0, -4.4, 1.75), role="green", chamfer=0.3)
    m.box("Jaw__chin", size=(3.0, 3.2, 0.3), at=(0, -6.3, 0.65), role="belly")
    m.box("Jaw__tongue", size=(2.4, 2.8, 0.25), at=(0, -6.3, 1.65), role="mouth", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-7.8, -6.8, -5.8)):
            m.box(f"Jaw__tooth{side}{k}", size=(0.34, 0.34, 0.45), at=(s * 1.38, y, 1.8), role="tooth", taper=0.2)
    # Pattes courtes écartées, trois griffes sombres
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -1.9), ("B", 2.3)):
            m.box(f"Leg{leg}{side}__upper", size=(1.5, 1.6, 2.0), at=(s * 2.55, y, 1.6), role="green", chamfer=0.5)
            m.box(f"Leg{leg}{side}__foot", size=(1.9, 2.1, 0.8), at=(s * 2.95, y - 0.3, 0.4), role="green", chamfer=0.3)
            for k, dx in enumerate((-0.55, 0, 0.55)):
                m.box(f"Leg{leg}{side}__claw{k}", size=(0.3, 0.55, 0.3), at=(s * 2.95 + dx, y - 1.55, 0.15), role="claw", chamfer=0.06)
    # Queue épaisse vers l'arrière, puis le bout qui se recourbe sur le côté ; cristaux sur le dessus
    m.beam("Tail__main", start=(0, 3.0, 2.5), end=(1.0, 5.6, 1.6), role="green", width=2.8, depth=2.2, taper=0.7, chamfer=0.4)
    gator_crystal(m, "TailGlowB__crest0", (0.25, 3.9, 3.2), 0.9, 1.8, lean=15)
    gator_crystal(m, "TailGlowB__crest1", (0.7, 5.0, 2.8), 0.8, 1.4, lean=15)
    m.beam("TailTip__main", start=(0.9, 5.5, 1.55), end=(4.0, 4.4, 1.0), role="green", width=1.6, depth=1.4, taper=0.35, chamfer=0.25)
    gator_crystal(m, "TailTipGlowB__crest", (2.4, 5.0, 2.1), 0.6, 1.0, lean=10)
    return m


HIPPO = dict(
    hide=fur("#8A7A9E"), belly=fur("#E8A6B8"), mouth=flat("#D9607A"), throat=flat("#7A2E45"), tooth=flat("#FFF8E8"),
    nail=flat("#5A4E66"), hole=flat("#3A3046"), moss=fur("#5E9A3E"), reed=flat("#6FA83C"), cattail=flat("#7A4A2A"),
    lily=fur("#3F8F4A"), pollen=flat("#FFD84A"), petal=flat("#FF9FD8"), fly=flat("#EAFF7A"), iris=flat("#8E5BD9"),
    irisLight=flat("#B98CF2"), duckweed=flat("#8CCB4A"),
)


def swamp_hippo():
    # Hippopotame des marais (Mythique) : massif et chibi, sur quatre pattes courtes, grosse tête à la gueule
    # énorme grande ouverte (mâchoire `Jaw` tenue par la tête) : langue rose, deux grosses canines en bas.
    # Peau gris-violet, ventre, oreilles et dedans de la bouche roses. Sur son dos pousse un mini-jardin du
    # marais : mousse qui pend sur les flancs, touffe de roseaux à quenouilles, iris violets, populages jaunes,
    # deux feuilles de nénuphar ; lentilles d'eau sur la peau, algues qui pendent du menton.
    # Élément fantastique : la fleur de nénuphar brille (Neon, BodyGlowA) et des lucioles lumineuses sont
    # posées sur les quenouilles (BodyGlowB). Ni vêtements ni rien d'un hippopotame de dessin animé connu
    m = new("SwampHippo", **HIPPO)
    # Corps : gros tonneau arrondi, ventre rose
    m.box("Body__main", size=(7.0, 8.6, 5.6), at=(0, 1.6, 5.4), role="hide", chamfer=2.3)
    m.box("Body__belly", size=(5.4, 6.4, 0.3), at=(0, 1.6, 2.62), role="belly", chamfer=0.1)
    # Pattes courtes et épaisses, trois ongles devant chaque pied
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -0.6), ("B", 4.0)):
            m.box(f"Leg{leg}{side}__main", size=(2.3, 2.3, 3.2), at=(s * 2.3, y, 1.6), role="hide", chamfer=0.6)
            for k, dx in enumerate((-0.65, 0, 0.65)):
                m.box(f"Leg{leg}{side}__nail{k}", size=(0.5, 0.3, 0.55), at=(s * 2.3 + dx, y - 1.2, 0.3), role="nail", chamfer=0.08)
    # Tête : grosse, crâne arrondi, large mâchoire du haut levée, palais rose, petites dents
    m.box("Head__main", size=(6.0, 4.6, 4.2), at=(0, -4.0, 7.6), role="hide", chamfer=1.4)
    m.box("Head__snout", size=(6.2, 3.4, 2.2), at=(0, -7.6, 8.0), role="hide", chamfer=0.9)
    m.box("Head__palate", size=(5.4, 3.0, 0.3), at=(0, -7.6, 6.8), role="mouth")
    m.box("Head__throat", size=(5.0, 0.4, 2.6), at=(0, -5.9, 5.8), role="throat")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__tooth{side}", size=(0.55, 0.55, 0.6), at=(s * 2.2, -8.7, 6.4), role="tooth", chamfer=0.08)
        # Narines sur deux bosses du museau
        m.box(f"Head__noseBump{side}", size=(1.4, 1.2, 0.6), at=(s * 1.4, -8.4, 9.2), role="hide", chamfer=0.25)
        m.box(f"Head__nostril{side}", size=(0.6, 0.45, 0.12), at=(s * 1.4, -8.4, 9.53), role="hole")
        # Yeux sur deux bosses en haut de la tête, petites oreilles roses dedans
        m.box(f"Head__brow{side}", size=(1.8, 1.7, 1.9), at=(s * 1.7, -4.7, 10.5), role="hide", chamfer=0.55)
        m.prism(f"Head__ear{side}", radius=0.6, height=1.1, at=(s * 2.5, -2.7, 10.0), role="hide", sides=4, turn=45, taper=0.5, rot=(0, s * 20, 0))
        m.box(f"Head__earIn{side}", size=(0.45, 0.15, 0.6), at=(s * 2.55, -3.08, 10.0), role="belly")
    eyes(m, 1.7, -5.55, 10.75, w=1.0, h=1.15)
    # Mâchoire du bas, grande ouverte : langue rose, deux grosses canines, deux petites incisives
    m.box("Jaw__main", size=(5.8, 4.2, 1.8), at=(0, -7.2, 3.6), role="hide", chamfer=0.8)
    m.box("Jaw__hinge", size=(5.4, 1.6, 2.2), at=(0, -5.0, 4.9), role="hide", chamfer=0.6)
    m.box("Jaw__tongue", size=(4.2, 3.2, 0.4), at=(0, -7.0, 4.6), role="mouth", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Jaw__tusk{side}", radius=0.48, height=1.7, at=(s * 2.2, -8.6, 5.25), role="tooth", sides=4, turn=45, taper=0.3)
        m.box(f"Jaw__incisor{side}", size=(0.5, 0.4, 0.6), at=(s * 0.8, -9.0, 4.75), role="tooth", chamfer=0.06)
    # Petite queue à houppe
    m.box("Tail__main", size=(0.9, 1.0, 1.6), at=(0, 6.3, 5.6), role="hide", chamfer=0.3)
    m.box("Tail__tuft", size=(0.7, 0.6, 0.6), at=(0, 6.5, 4.6), role="hole", chamfer=0.15)
    # Jardin du dos : tapis de mousse qui pend sur les flancs
    m.box("Body__moss", size=(4.8, 6.0, 0.5), at=(0, 1.8, 8.3), role="moss", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-0.6, 1.6), (0.9, 2.4), (2.4, 1.8), (3.9, 2.6))):
            m.beam(f"Body__drip{side}{k}", start=(s * 2.2, y, 8.45), end=(s * 3.45, y, 8.2 - h), role="moss", width=0.8, depth=0.35, taper=0.6)
    # Touffe de roseaux à quenouilles derrière, une luciole sur trois d'entre elles
    reeds = ((-1.3, 3.6, 4.4, -0.4, 0.3), (-0.4, 4.1, 3.6, 0.1, 0.5), (-1.7, 2.6, 3.0, -0.6, -0.1), (0.4, 3.3, 2.6, 0.4, 0.3))
    for k, (x, y, h, dx, dy) in enumerate(reeds):
        top = (x + dx, y + dy, 8.5 + h)
        m.beam(f"Body__reed{k}", start=(x, y, 8.4), end=top, role="reed", width=0.3, depth=0.3)
        m.box(f"Body__cattail{k}", size=(0.6, 0.6, 1.3), at=(top[0], top[1], top[2] - 0.5), role="cattail", chamfer=0.2)
        if k < 3:
            m.box(f"BodyGlowB__fly{k}", size=(0.4, 0.4, 0.4), at=(top[0] + 0.45, top[1] - 0.1, top[2] - 0.7), role="fly", chamfer=0.1)
    for k, (x, y, dx, dy, h) in enumerate(((-2.0, 3.4, -1.0, 0.2, 2.2), (-0.9, 4.6, 0.2, 1.0, 2.0))):
        m.beam(f"Body__blade{k}", start=(x, y, 8.4), end=(x + dx, y + dy, 8.4 + h), role="reed", width=0.55, depth=0.15, taper=0.1)
    # Feuille de nénuphar devant les roseaux, fleur lumineuse au cœur jaune
    cx, cy = 1.1, 1.1
    m.prism("Body__lilyPad", radius=1.75, height=0.25, at=(cx, cy, 8.66), role="lily", sides=8, turn=22.5)
    for k in range(6):
        a = math.radians(k * 60)
        m.beam(f"BodyGlowA__petal{k}", start=(cx, cy, 8.8), end=(cx + 1.5 * math.cos(a), cy + 1.5 * math.sin(a), 10.2), role="petal", width=0.85, depth=0.25, taper=0.4)
    for k in range(5):
        a = math.radians(k * 72 + 30)
        m.beam(f"BodyGlowA__inner{k}", start=(cx, cy, 8.8), end=(cx + 0.8 * math.cos(a), cy + 0.8 * math.sin(a), 10.9), role="petal", width=0.65, depth=0.22, taper=0.4)
    m.box("Body__pollen", size=(0.8, 0.8, 0.6), at=(cx, cy, 9.05), role="pollen", chamfer=0.12)
    # Petit nénuphar devant à gauche, avec un bouton lumineux
    m.prism("Body__lilyPad2", radius=1.0, height=0.25, at=(-1.4, -0.5, 8.66), role="lily", sides=8, turn=22.5)
    m.beam("BodyGlowA__bud", start=(-1.4, -0.5, 8.7), end=(-1.4, -0.5, 9.8), role="petal", width=0.6, depth=0.6, taper=0.3)
    # Iris des marais : tige, trois pétales qui retombent, trois qui montent, cœur jaune
    for n, (x, y, h) in enumerate(((-2.1, 1.3, 2.6), (2.0, 3.6, 2.2))):
        top = 8.4 + h
        m.beam(f"Body__irisStem{n}", start=(x, y, 8.4), end=(x, y, top), role="reed", width=0.25, depth=0.25)
        m.box(f"Body__irisHeart{n}", size=(0.45, 0.45, 0.45), at=(x, y, top + 0.1), role="pollen", chamfer=0.08)
        for k in range(3):
            a = math.radians(k * 120 + 30 * n)
            m.beam(f"Body__irisFall{n}{k}", start=(x, y, top), end=(x + 0.9 * math.cos(a), y + 0.9 * math.sin(a), top - 0.35), role="iris", width=0.5, depth=0.15, taper=0.5)
            b = a + math.radians(60)
            m.beam(f"Body__irisUp{n}{k}", start=(x, y, top + 0.1), end=(x + 0.35 * math.cos(b), y + 0.35 * math.sin(b), top + 0.9), role="irisLight", width=0.4, depth=0.15, taper=0.5)
    # Populages : bouquets de petites fleurs jaunes piqués dans la mousse
    for n, (x, y) in enumerate(((1.9, -0.9), (0.1, -0.8), (1.7, 4.4), (-2.0, 4.6), (-0.4, 1.7))):
        for k, (dx, dy) in enumerate(((0.3, 0), (-0.3, 0.15), (0.05, 0.35))):
            m.box(f"Body__marigold{n}{k}", size=(0.4, 0.4, 0.3), at=(x + dx, y + dy, 8.68), role="pollen", chamfer=0.08)
    # Touffe de mousse fleurie sur la tête, entre les yeux
    m.box("Head__moss", size=(1.6, 1.8, 0.35), at=(0, -3.5, 9.75), role="moss", chamfer=0.12)
    for k, (dx, dy) in enumerate(((0.3, -0.2), (-0.3, 0.1))):
        m.box(f"Head__marigold{k}", size=(0.4, 0.4, 0.3), at=(dx, -3.5 + dy, 10.05), role="pollen", chamfer=0.08)
    # Lentilles d'eau collées sur les flancs et les joues
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((-1.2, 5.3), (0.6, 5.7), (1.5, 4.95), (2.6, 5.4), (3.8, 5.1))):
            m.box(f"Body__duckweed{side}{k}", size=(0.14, 0.5, 0.5), at=(s * 3.53, y + 0.3 * s, z), role="duckweed")
        for k, (y, z) in enumerate(((-3.3, 7.3), (-4.5, 8.0))):
            m.box(f"Head__duckweed{side}{k}", size=(0.14, 0.5, 0.5), at=(s * 3.03, y, z), role="duckweed")
        # Algues qui pendent du menton
        m.beam(f"Jaw__algae{side}", start=(s * 1.4, -8.4, 2.9), end=(s * 1.6, -8.8, 1.5), role="moss", width=0.4, depth=0.3, taper=0.5)
    return m


WILLOW = dict(
    bark=fur("#7A5638"), barkDark=fur("#5A3D26"), hole=flat("#2A1A10"), leaf=fur("#8FC45A"), leafLight=fur("#B2DB7A"),
    leafDark=fur("#6FA544"), moss=fur("#5E9A3E"), stem=flat("#EDE3C8"), glow=flat("#4FF2E6"), fly=flat("#EAFF7A"),
)


def elder_willow():
    # Saule ancien (Exotique) : saule pleureur vivant, massif et ventru, sous une large couronne vert saule clair
    # (`Head`) dont les branches retombent tout autour comme une chevelure. Visage de vieux sage doux et endormi
    # creusé dans l'écorce : yeux en demi-lune sous des paupières tombantes, petite bouche ronde, nez en nœud,
    # barbe de mousse. Il marche sur quatre grosses racines noueuses et a deux gros bras-branches (ArmL / ArmR,
    # tenus par le tronc). Élément fantastique : ses yeux et sa bouche sont éclairés de l'intérieur en
    # turquoise (BodyGlowA), des champignons turquoise lumineux poussent sur le haut de sa couronne (HeadGlowA)
    # et sur ses racines (Leg..GlowA), des lucioles brillent dans ses branches (HeadGlowB). Rien d'un
    # arbre-boss connu (doc 05, doc 03 §4 bis)
    m = new("ElderWillow", **WILLOW)
    # Tronc massif, évasé en bas, rainures d'écorce sur les côtés et derrière
    m.box("Body__trunk", size=(7.4, 6.6, 7.0), at=(0, 0, 5.3), role="bark", chamfer=1.5)
    m.box("Body__flare", size=(8.2, 7.4, 1.6), at=(0, 0, 2.5), role="bark", chamfer=0.7)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-1.4, 3.6), (0.4, 4.4), (2.0, 3.2))):
            m.box(f"Body__groove{side}{k}", size=(0.3, 0.5, h), at=(s * 3.72, y, 5.0), role="barkDark")
    for k, (x, h) in enumerate(((-2.0, 3.6), (-0.6, 4.6), (0.8, 4.0), (2.1, 3.2))):
        m.box(f"Body__grooveB{k}", size=(0.5, 0.3, h), at=(x, 3.32, 5.0), role="barkDark")
    # Visage : yeux creusés en demi-lune, lumière turquoise dedans, paupières et sourcils tombants
    fy = -3.32
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__socket{side}", size=(1.7, 0.3, 0.9), at=(s * 1.5, fy, 6.4), role="hole", chamfer=0.1)
        m.box(f"BodyGlowA__eye{side}", size=(1.35, 0.2, 0.42), at=(s * 1.5, fy - 0.12, 6.26), role="glow")
        m.box(f"Body__lid{side}", size=(1.8, 0.4, 0.46), at=(s * 1.5, fy - 0.08, 6.7), role="barkDark", chamfer=0.1)
        m.beam(f"Body__brow{side}", start=(s * 0.7, fy - 0.08, 7.5), end=(s * 2.5, fy - 0.08, 7.1), role="barkDark", width=0.45, depth=0.35)
    m.box("Body__nose", size=(1.0, 0.7, 1.0), at=(0, fy - 0.25, 5.7), role="bark", chamfer=0.3)
    m.box("Body__mouth", size=(1.15, 0.3, 1.15), at=(0, fy, 4.65), role="hole", chamfer=0.15)
    m.box("BodyGlowA__mouth", size=(0.75, 0.2, 0.75), at=(0, fy - 0.12, 4.65), role="glow", chamfer=0.1)
    # Barbe de mousse qui pend sous la bouche
    for k, (x, z1) in enumerate(((-1.3, 2.9), (-0.65, 2.3), (0.0, 2.1), (0.65, 2.4), (1.3, 3.0))):
        m.beam(f"Body__beard{k}", start=(x, fy - 0.1, 4.1), end=(x * 1.1, fy - 0.3, z1), role="moss", width=0.65, depth=0.4, taper=0.5)
    # Quatre grosses racines noueuses en guise de pattes, un champignon lumineux sur chacune
    for side, s in (("L", 1), ("R", -1)):
        for leg, f in (("F", -1), ("B", 1)):
            m.beam(f"Leg{leg}{side}__root", start=(s * 2.6, f * 2.2, 2.6), end=(s * 3.8, f * 3.4, 0.8), role="bark", width=2.5, depth=2.5, taper=0.75, chamfer=0.5)
            m.box(f"Leg{leg}{side}__knot", size=(1.6, 1.6, 1.2), at=(s * 3.3, f * 2.9, 1.7), role="barkDark", chamfer=0.4)
            m.box(f"Leg{leg}{side}__foot", size=(2.9, 2.9, 1.0), at=(s * 3.9, f * 3.55, 0.5), role="barkDark", chamfer=0.4)
            for k, (dx, dy) in enumerate(((1.2, -1.1), (-0.3, -1.5))):
                m.beam(f"Leg{leg}{side}__toe{k}", start=(s * 3.9, f * 3.55, 0.5), end=(s * (3.9 + dx), f * 3.55 + dy * (1 if f < 0 else -1), 0.2), role="bark", width=0.75, depth=0.6, taper=0.5)
            mx, my = s * 3.75, f * 3.0
            m.box(f"Leg{leg}{side}__stem", size=(0.4, 0.4, 0.9), at=(mx, my, 2.55), role="stem")
            m.box(f"Leg{leg}{side}GlowA__cap", size=(1.05, 1.05, 0.45), at=(mx, my, 3.15), role="glow", chamfer=0.15)
    # Gros bras-branches : de l'épaule vers le bas, trois brindilles au bout et une feuille
    for side, s in (("L", 1), ("R", -1)):
        n = f"Arm{side}"
        m.beam(f"{n}__branch", start=(s * 3.2, -0.8, 7.0), end=(s * 5.4, -1.6, 4.4), role="bark", width=1.4, depth=1.4, taper=0.65)
        m.box(f"{n}__knot", size=(1.0, 1.0, 1.0), at=(s * 4.3, -1.2, 5.8), role="barkDark", chamfer=0.3)
        for k, (dx, dy, dz) in enumerate(((0.6, -0.3, -1.0), (0.8, 0.2, -0.4), (0.3, -0.7, -1.1))):
            m.beam(f"{n}__twig{k}", start=(s * 5.35, -1.6, 4.5), end=(s * (5.35 + dx), -1.6 + dy, 4.5 + dz), role="barkDark", width=0.4, depth=0.4, taper=0.6)
        m.box(f"{n}__leaf", size=(0.6, 0.3, 1.0), at=(s * 4.4, -1.55, 5.3), role="leafLight", rot=(0, s * 30, 0))
    # Large couronne : dôme octogonal en couches, touffes de feuilles qui cassent le bord
    for name, r, h, z, role, taper in (("crownLow", 5.7, 1.8, 9.0, "leafDark", 1.0), ("crown", 5.8, 2.2, 10.9, "leaf", 0.92),
                                         ("crownHigh", 4.9, 1.3, 12.6, "leaf", 0.82), ("cap", 3.4, 0.9, 13.6, "leafLight", 0.75)):
        m.prism(f"Head__{name}", radius=r, height=h, at=(0, 0.3, z), role=role, sides=8, turn=22.5, taper=taper)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Head__tuft{k}", size=(1.8, 1.8, 1.1), at=(4.6 * math.cos(a), 0.3 + 4.6 * math.sin(a), 12.0 + 0.3 * (k % 2)), role="leafLight" if k % 2 else "leaf", chamfer=0.45)
    # Champignons turquoise lumineux sur le haut du crâne : une grappe trapue au sommet, trois plus petits autour ;
    # pied crème épais, chapeau bombé en deux étages
    def shroom(k, x, y, z, sh, cw):
        m.box(f"Head__shroomStem{k}", size=(cw * 0.42, cw * 0.42, sh + 0.2), at=(x, y, z + sh / 2), role="stem", chamfer=0.1)
        m.box(f"HeadGlowA__shroom{k}", size=(cw, cw, 0.6), at=(x, y, z + sh + 0.25), role="glow", chamfer=0.22)
        m.box(f"HeadGlowA__shroomTop{k}", size=(cw * 0.62, cw * 0.62, 0.4), at=(x, y, z + sh + 0.7), role="glow", chamfer=0.15)

    for k, (x, y, sh, cw) in enumerate(((0.0, 0.3, 0.8, 2.0), (1.3, 1.4, 0.5, 1.4), (-1.1, 1.5, 0.4, 1.2), (-1.1, -0.8, 0.6, 1.5))):
        shroom(k, x, y, 14.0, sh, cw)
    for k, (deg, sh) in enumerate(((60, 0.45), (200, 0.6), (320, 0.4))):
        a = math.radians(deg)
        shroom(f"S{k}", 3.9 * math.cos(a), 0.3 + 3.6 * math.sin(a), 13.25, sh, 1.2)
    # Branches qui retombent tout autour comme une chevelure : des chapelets de feuilles en zigzag, de
    # longueurs variées ; devant, une frange courte qui laisse le visage dégagé
    for k in range(26):
        deg = k * 360 / 26
        a = math.radians(deg)
        front = abs(((deg - 270) + 180) % 360 - 180) < 34
        x, y = 5.4 * math.cos(a), 0.3 + 5.0 * math.sin(a)
        z0 = 7.6 if front else 2.8 + 1.1 * ((k * 7) % 3)
        z, n = 8.4, 0
        while z > z0:
            off = 0.16 if n % 2 else -0.16
            m.box(f"Head__strand{k}x{n}", size=(0.7, 0.7, 0.85), at=(x + off * math.sin(a), y - off * math.cos(a), z - 0.3), role="leafLight" if (n + k) % 3 == 0 else ("leaf" if k % 2 else "leafDark"), chamfer=0.17)
            if n == 2 and k in (2, 8, 14, 19, 23):
                # Luciole posée sur la branche
                m.box(f"HeadGlowB__fly{k}", size=(0.45, 0.45, 0.45), at=(x + 0.55 * math.cos(a), y + 0.55 * math.sin(a), z - 0.3), role="fly", chamfer=0.1)
            z, n = z - 0.7, n + 1
    return m


HYDRA = dict(
    scale=fur("#5E8C3A"), scaleDark=fur("#3F6B2E"), belly=fur("#D3DE96"), bellyLine=fur("#B5C276"), fin=fur("#2F6B55"),
    claw=flat("#2A2A22"), mouth=flat("#B8434E"), tongue=flat("#FF7A9A"), moss=fur("#4E8A3A"), lily=fur("#3F8F4A"),
    flower=flat("#FFB0D8"), pollen=flat("#FFD84A"), glow=flat("#FFC23A"),
)


def hydra_head(m, n, cx, cy, cz, mood, S=1.32):
    # Une tête de l'hydre : crâne rond, museau, narines, petite crête en nageoire derrière ; yeux jaune
    # feu-follet lumineux (Head<n>GlowA). L'humeur change les yeux, les sourcils et la bouche
    h = f"Head{n}"
    q = lambda *v: tuple(round(S * x, 3) for x in v)  # noqa: E731
    m.box(f"{h}__skull", size=q(2.5, 2.6, 2.1), at=(cx, cy, cz), role="scale", chamfer=S * 0.75)
    m.box(f"{h}__snout", size=q(2.0, 1.7, 1.15), at=(cx, cy - S * 1.85, cz - S * 0.4), role="scale", chamfer=S * 0.4)
    m.box(f"{h}__chin", size=q(1.7, 1.5, 0.35), at=(cx, cy - S * 1.75, cz - S * 1.0), role="belly", chamfer=0.1)
    m.box(f"{h}__fin", size=q(0.28, 1.5, 1.0), at=(cx, cy + S * 0.9, cz + S * 1.25), role="fin", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"{h}__nostril{side}", size=q(0.26, 0.3, 0.1), at=(cx + s * S * 0.42, cy - S * 2.4, cz + S * 0.19), role="ink")
        ex = cx + s * S * 0.68
        if mood == "sleepy":
            # Paupière lourde à moitié fermée, sourcils qui tombent vers le milieu : bougonne
            m.box(f"{h}GlowA__eye{side}", size=q(0.62, 0.2, 0.22), at=(ex, cy - S * 1.36, cz + S * 0.22), role="glow")
            m.box(f"{h}__lid{side}", size=q(0.75, 0.32, 0.42), at=(ex, cy - S * 1.34, cz + S * 0.55), role="scaleDark", chamfer=0.08)
            m.beam(f"{h}__brow{side}", start=(cx + s * S * 0.25, cy - S * 1.42, cz + S * 0.72), end=(cx + s * S * 1.05, cy - S * 1.42, cz + S * 0.98), role="scaleDark", width=S * 0.22, depth=S * 0.2)
        else:
            tall = 0.82 if mood == "happy" else 0.55
            m.box(f"{h}GlowA__eye{side}", size=q(0.62, 0.2, tall), at=(ex, cy - S * 1.36, cz + S * 0.4), role="glow", chamfer=0.06)
            m.box(f"{h}__pupil{side}", size=q(0.14, 0.12, tall * 0.7), at=(ex, cy - S * 1.48, cz + S * 0.4), role="ink")
            if mood == "happy":
                m.box(f"{h}__shine{side}", size=q(0.12, 0.08, 0.14), at=(ex - S * 0.1, cy - S * 1.55, cz + S * 0.55), role="white")
            else:
                # Sourcils relevés vers l'extérieur : fière
                m.beam(f"{h}__brow{side}", start=(cx + s * S * 0.3, cy - S * 1.3, cz + S * 0.78), end=(cx + s * S * 1.05, cy - S * 1.3, cz + S * 0.92), role="scaleDark", width=S * 0.2, depth=S * 0.3)
    if mood == "happy":
        # Gueule ouverte, langue qui pend sur le côté
        m.box(f"{h}__mouth", size=q(1.3, 0.2, 0.4), at=(cx, cy - S * 2.72, cz - S * 0.75), role="mouth")
        m.beam(f"{h}__tongue", start=(cx + S * 0.2, cy - S * 2.6, cz - S * 0.8), end=(cx + S * 0.45, cy - S * 3.2, cz - S * 1.45), role="tongue", width=S * 0.45, depth=S * 0.18, taper=0.7)
    elif mood == "proud":
        m.box(f"{h}__smile", size=q(1.1, 0.12, 0.12), at=(cx, cy - S * 2.72, cz - S * 0.72), role="ink")
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"{h}__smileEnd{side}", size=q(0.15, 0.12, 0.2), at=(cx + s * S * 0.58, cy - S * 2.72, cz - S * 0.62), role="ink")
    else:
        m.box(f"{h}__frown", size=q(0.9, 0.12, 0.12), at=(cx, cy - S * 2.72, cz - S * 0.72), role="ink")
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"{h}__frownEnd{side}", size=q(0.15, 0.12, 0.2), at=(cx + s * S * 0.5, cy - S * 2.72, cz - S * 0.82), role="ink")


def hydra_neck(m, n, base, mid, top, w):
    # Cou : deux tronçons, gorge jaune lumineuse devant (Neck<n>GlowA), crête en nageoire derrière
    nk = f"Neck{n}"
    m.beam(f"{nk}__low", start=base, end=mid, role="scale", width=w, depth=w, taper=0.85, chamfer=0.3)
    m.beam(f"{nk}__high", start=mid, end=top, role="scale", width=w * 0.85, depth=w * 0.85, taper=0.85, chamfer=0.25)
    fwd = lambda p, d: (p[0], p[1] - d, p[2])  # noqa: E731
    m.beam(f"{nk}GlowA__throatLow", start=fwd(base, w * 0.42), end=fwd(mid, w * 0.4), role="glow", width=w * 0.55, depth=0.25)
    m.beam(f"{nk}GlowA__throatHigh", start=fwd(mid, w * 0.38), end=fwd(top, w * 0.33), role="glow", width=w * 0.45, depth=0.25)
    for k in range(4):
        t = (k + 0.5) / 4
        p = (mid[0] + (top[0] - mid[0]) * t, mid[1] + (top[1] - mid[1]) * t, mid[2] + (top[2] - mid[2]) * t) if k >= 2 else (base[0] + (mid[0] - base[0]) * (t * 2), base[1] + (mid[1] - base[1]) * (t * 2), base[2] + (mid[2] - base[2]) * (t * 2))
        m.box(f"{nk}__fin{k}", size=(0.26, 0.9, 0.8), at=(p[0], p[1] + w * 0.5, p[2]), role="fin", chamfer=0.06)


def swamp_hydra():
    # Hydre des marais (Exotique) : gros corps trapu de lézard sur quatre pattes courtes, queue épaisse,
    # écailles vert mousse, ventre clair rayé. Trois têtes sur de longs cous, chacune son caractère : celle du
    # milieu fière (sourcils relevés, sourire), celle de gauche joyeuse (grands yeux, langue qui pend), celle
    # de droite endormie et bougonne (paupières lourdes, sourcils froncés). Crête en nageoire le long des cous,
    # du dos et de la queue ; plantes du marais accrochées (algues qui pendent, nénuphar sur le dos).
    # Élément fantastique : gorges et yeux jaune feu-follet lumineux (Neck..GlowA, Head..GlowA). Ni ailes, ni
    # or, ni cornes : rien d'une hydre ou d'un dragon à trois têtes connu (doc 03 §4 bis)
    m = new("SwampHydra", **HYDRA)
    # Corps et ventre rayé
    m.box("Body__main", size=(6.4, 7.6, 4.6), at=(0, 1.0, 4.4), role="scale", chamfer=1.8)
    m.box("Body__belly", size=(5.0, 6.2, 0.3), at=(0, 1.0, 2.12), role="belly", chamfer=0.1)
    for k, y in enumerate((-1.0, 0.4, 1.8, 3.2)):
        m.box(f"Body__bellyLine{k}", size=(4.6, 0.25, 0.1), at=(0, y, 1.96), role="bellyLine")
    # Crête en nageoire sur le dos et la queue
    for k, (y, h) in enumerate(((0.0, 1.1), (1.2, 1.4), (2.4, 1.3), (3.6, 1.0))):
        m.box(f"Body__fin{k}", size=(0.3, 1.1, h), at=(0, y, 6.6 + h / 2 - 0.1), role="fin", chamfer=0.08)
    # Pattes courtes et épaisses, trois griffes
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -1.4), ("B", 3.4)):
            m.box(f"Leg{leg}{side}__main", size=(1.9, 2.0, 2.6), at=(s * 2.65, y, 1.3), role="scale", chamfer=0.5)
            for k, dx in enumerate((-0.55, 0, 0.55)):
                m.box(f"Leg{leg}{side}__claw{k}", size=(0.35, 0.4, 0.35), at=(s * 2.65 + dx, y - 1.1, 0.18), role="claw", chamfer=0.06)
    # Queue épaisse, crête dessus
    m.beam("Tail__main", start=(0, 4.2, 3.9), end=(0, 9.6, 1.4), role="scale", width=2.8, depth=2.4, taper=0.35, chamfer=0.4)
    for k, (y, z, h) in enumerate(((5.6, 4.4, 0.9), (7.0, 3.7, 0.8), (8.4, 2.9, 0.6))):
        m.box(f"Tail__fin{k}", size=(0.26, 1.0, h), at=(0, y, z), role="fin", chamfer=0.06)
    # Trois cous qui partent des épaules, trois têtes
    hydra_neck(m, "M", (0, -2.0, 5.4), (0, -3.3, 9.4), (0, -3.6, 12.1), 1.8)
    hydra_neck(m, "L", (1.9, -1.8, 5.2), (3.6, -3.0, 8.4), (4.2, -3.4, 10.5), 1.6)
    hydra_neck(m, "R", (-1.9, -1.8, 5.2), (-3.6, -3.0, 8.4), (-4.2, -3.4, 10.5), 1.6)
    hydra_head(m, "M", 0.0, -4.4, 13.2, "proud")
    hydra_head(m, "L", 4.5, -4.2, 11.5, "happy")
    hydra_head(m, "R", -4.5, -4.2, 11.5, "sleepy")
    # Plantes du marais : algues qui pendent des cous et du menton bougon, nénuphar fleuri sur le dos
    m.beam("NeckL__algae", start=(3.0, -2.9, 7.4), end=(3.4, -3.4, 5.4), role="moss", width=0.45, depth=0.3, taper=0.5)
    m.beam("NeckM__algae", start=(-0.6, -3.4, 8.6), end=(-0.7, -4.0, 6.6), role="moss", width=0.45, depth=0.3, taper=0.5)
    m.beam("HeadR__algae", start=(-4.8, -6.1, 10.0), end=(-4.9, -6.3, 8.6), role="moss", width=0.4, depth=0.25, taper=0.5)
    m.prism("Body__lilyPad", radius=1.3, height=0.2, at=(1.6, 2.6, 6.6), role="lily", sides=8, turn=22.5)
    for k in range(5):
        a = math.radians(k * 72)
        m.beam(f"Body__petal{k}", start=(1.6, 2.6, 6.72), end=(1.6 + 0.75 * math.cos(a), 2.6 + 0.75 * math.sin(a), 7.3), role="flower", width=0.5, depth=0.18, taper=0.4)
    m.box("Body__pollen", size=(0.4, 0.4, 0.35), at=(1.6, 2.6, 6.85), role="pollen", chamfer=0.08)
    for k, (x, y) in enumerate(((-2.4, 0.2), (2.6, -0.6), (-2.2, 3.0))):
        m.beam(f"Body__drape{k}", start=(x, y, 6.2), end=(x * 1.35, y, 4.0), role="moss", width=0.55, depth=0.3, taper=0.5)
    return m


BUILDERS = {
    "LilySnail": lily_snail,
    "Beaver": beaver,
    "GiantDragonfly": giant_dragonfly,
    "GreyHeron": grey_heron,
    "Alligator": alligator,
    "SwampHippo": swamp_hippo,
    "ElderWillow": elder_willow,
    "SwampHydra": swamp_hydra,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "LilySnail": {
        "Body": (0, 0.2, 0.8),
        "Head": (0, -3.3, 4.0),
        "StalkL": (0.8, -4.0, 6.5),
        "StalkR": (-0.8, -4.0, 6.5),
        "Shell": (0, 1.7, 1.8),
        "Tail": (0, 4.2, 0.6),
    },
    "Beaver": {
        "Body": (0, -0.1, 2.5),
        "Head": (0, -2.6, 4.6),
        "LegFL": (1.9, -2.6, 2.2),
        "LegFR": (-1.9, -2.6, 2.2),
        "LegBL": (2.3, 2.0, 2.5),
        "LegBR": (-2.3, 2.0, 2.5),
        "Tail": (0, 3.0, 2.4),
    },
    "GiantDragonfly": {
        "Body": (0, 0, 3.0),
        "Head": (0, -1.8, 3.4),
        "Tail": (0, 1.6, 3.0),
        "WingL": (1.0, 0, 4.3),
        "WingR": (-1.0, 0, 4.3),
    },
    "GreyHeron": {
        "Body": (0, 0.8, 7.6),
        "Head": (0, -1.6, 10.2),
        "LegFL": (0.95, 0.9, 7.6),
        "LegFR": (-0.95, 0.9, 7.6),
        "WingL": (2.1, -1.4, 10.2),
        "WingR": (-2.1, -1.4, 10.2),
        "Tail": (0, 3.4, 8.6),
    },
    "Alligator": {
        "Body": (0, 0.2, 2.6),
        "Head": (0, -2.6, 3.0),
        "Jaw": (0, -4.4, 1.8),
        "LegFL": (2.3, -1.9, 2.2),
        "LegFR": (-2.3, -1.9, 2.2),
        "LegBL": (2.3, 2.3, 2.2),
        "LegBR": (-2.3, 2.3, 2.2),
        "Tail": (0, 3.0, 2.5),
        "TailTip": (0.9, 5.5, 1.5),
    },
    "SwampHippo": {
        "Body": (0, 1.6, 5.4),
        "Head": (0, -2.4, 7.4),
        "Jaw": (0, -5.0, 5.4),
        "LegFL": (2.3, -0.6, 3.0),
        "LegFR": (-2.3, -0.6, 3.0),
        "LegBL": (2.3, 4.0, 3.0),
        "LegBR": (-2.3, 4.0, 3.0),
        "Tail": (0, 6.1, 6.3),
    },
    "ElderWillow": {
        "Body": (0, 0, 3.0),
        "Head": (0, 0.3, 8.2),
        "ArmL": (3.2, -0.8, 7.0),
        "ArmR": (-3.2, -0.8, 7.0),
        "LegFL": (2.6, -2.2, 2.6),
        "LegFR": (-2.6, -2.2, 2.6),
        "LegBL": (2.6, 2.2, 2.6),
        "LegBR": (-2.6, 2.2, 2.6),
    },
    "SwampHydra": {
        "Body": (0, 1.0, 4.4),
        "NeckM": (0, -2.0, 5.4),
        "NeckL": (1.9, -1.8, 5.2),
        "NeckR": (-1.9, -1.8, 5.2),
        "HeadM": (0, -3.6, 12.1),
        "HeadL": (4.2, -3.4, 10.5),
        "HeadR": (-4.2, -3.4, 10.5),
        "LegFL": (2.65, -1.4, 2.4),
        "LegFR": (-2.65, -1.4, 2.4),
        "LegBL": (2.65, 3.4, 2.4),
        "LegBR": (-2.65, 3.4, 2.4),
        "Tail": (0, 4.2, 3.9),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "LilySnail": {"StalkL": "Head", "StalkR": "Head"},
    "Alligator": {"Jaw": "Head", "TailTip": "Tail"},
    "SwampHippo": {"Jaw": "Head"},
    "ElderWillow": {"ArmL": "Body", "ArmR": "Body"},
    "SwampHydra": {"NeckM": "Body", "NeckL": "Body", "NeckR": "Body", "HeadM": "NeckM", "HeadL": "NeckL", "HeadR": "NeckR"},
}
