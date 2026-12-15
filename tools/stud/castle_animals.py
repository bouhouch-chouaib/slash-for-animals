import math

from mathutils import Vector

# Pets du Château (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par castle_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans castle_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Zone des légendes médiévales et françaises (liste du 15 déc. avec Alexandre) : bestiaires, blasons, contes ; pas de
# dragon. Le décor est un conte de chevaliers en fin de matinée : des couleurs franches.

CHEST = dict(
    wood=fur("#D2343E"), woodShade=fur("#B02834"), woodDark=fur("#7E1E28"), gold=fur("#FFC83A"),
    goldShade=fur("#E3A21E"), hole=flat("#2A1420"), tongue=fur("#FF8FB2"), tongueDark=fur("#E8648E"),
    tooth=fur("#FFF8EC"), pearl=fur("#F7F2FF"), ruby=flat("#FF2E5A"),
)

# Bleu nuit, ventre et museau bleu clair, cornes et sabots d'argent, défenses ivoire
YALE = dict(
    coat=fur("#34489E"), coatShade=fur("#283A84"), coatDark=fur("#1F2C66"), belly=fur("#BFD0F2"), muzzle=fur("#A9BDEB"),
    silver=fur("#E4EAF5"), silverShade=flat("#A8B6CF"), silverDark=flat("#6F7FA3"), hoof=flat("#7D8BAA"), tusk=flat("#FFF6E4"), nose=flat("#1A2352"),
    blush=flat("#FF8FB2"), inner=flat("#8EA4E6"),
)

# Vert émeraude, ventre crème, losanges et crête d'or, langues roses
AMPHIS = dict(
    scale=fur("#1FA35C"), scaleShade=fur("#178A4C"), scaleDark=flat("#0F6B3A"), belly=fur("#FFF1C9"), gold=fur("#FFC83A"),
    tongue=flat("#FF7FA8"), blush=flat("#FF8FB2"), mouth=flat("#0B3D22"),
)

# Pierre gris-bleu de nuit, reflets clairs, corniche plus sombre ; yeux et fissures d'une lueur de lune (Neon)
GARGOYLE = dict(
    stone=fur("#7F8FB3"), stoneShade=fur("#6676A0"), stoneDark=fur("#4E5B82"), stoneLight=fur("#A9B6D6"), ledge=fur("#5D6A8F"),
    ledgeDark=flat("#434E70"), glow=flat("#8FEFFF"), mouth=flat("#1E2540"),
)

# Robe blanc nacré, crinière et queue en dégradé pastel (rose, lilas, bleu ciel), sabots et corne dorés ; la corne luit
UNICORN = dict(
    pearl=fur("#FBF7FF"), pearlShade=fur("#EDE5F8"), pearlDark=fur("#DCD0EE"), pink=fur("#FFB3D9"), lilac=fur("#CDB3FF"),
    sky=fur("#A8D8FF"), hoof=fur("#F2CF7E"), nose=flat("#F59CC4"), blush=flat("#FF9CC8"), inner=flat("#FFC6E2"),
    glow=flat("#FFE58A"), glowBand=flat("#FFF6D6"),
)

# Pelage roux fauve, large raie noire le long du dos, poitrail fauve clair ; yeux de braise rouge (Neon), gorge rougeoyante
GEVAUDAN = dict(
    rust=fur("#C8622A"), rustShade=fur("#A94E20"), rustDark=fur("#7E3516"), stripe=fur("#2E1C15"), chest=fur("#E8B07A"),
    maw=flat("#3A1010"), tongue=flat("#B8454A"), tooth=flat("#FFF4E0"), claw=flat("#F4EEE2"), nose=flat("#1A0F0C"),
    brow=flat("#3A2016"), glow=flat("#FF3B2A"), glowMaw=flat("#FF7A3A"),
)


def coin(m, piece, at, turn=0):
    # Pièce d'or debout, face vers l'avant : un disque et son centre plus foncé
    m.prism(f"{piece}__face", radius=0.55, height=0.2, at=at, role="gold", sides=8, turn=22.5, rot=(90, turn, 0))
    m.prism(f"{piece}__mark", radius=0.3, height=0.24, at=at, role="goldShade", sides=8, turn=22.5, rot=(90, turn, 0))


def mimic():
    # Mimique (Exotique) : un petit coffre au trésor vivant, bois rouge cerise et ferrures dorées. Le couvercle bombé
    # est sa tête (Head) : deux gros yeux ronds, le moraillon doré entre eux, une rangée de petites dents carrées. La
    # gueule reste entrouverte : dedans, un tas de pièces et un gros rubis qui brille (BodyGlowA) ; en bas, des dents
    # et la serrure dorée. Sa langue rose pend sur le côté (Tongue), un collier de perles pend sur son flanc gauche.
    # Quatre petites pattes trapues finies par des pieds-boules dorés. Trois pièces d'or rangées dans le coffre
    # (Coin1-3) sautent hors de sa gueule quand il est content
    m = new("Mimic", **CHEST)
    # Coffre : caisse de bois, plinthe sombre, ferrures dorées (deux bandes, quatre coins), serrure devant
    m.box("Body__crate", size=(7.0, 5.4, 3.4), at=(0, 0, 2.9), role="wood", chamfer=0.35)
    m.box("Body__plinth", size=(7.3, 5.7, 0.45), at=(0, 0, 1.35), role="woodDark", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__strap{side}", size=(0.75, 5.6, 3.3), at=(s * 2.75, 0, 2.95), role="gold", chamfer=0.12)
        for end, t in (("F", -1), ("B", 1)):
            m.box(f"Body__corner{side}{end}", size=(0.55, 0.55, 3.5), at=(s * 3.37, t * 2.57, 2.9), role="goldShade", chamfer=0.12)
    m.box("Body__lock", size=(1.3, 0.3, 1.4), at=(0, -2.75, 3.3), role="gold", chamfer=0.15)
    m.box("Body__keyhole", size=(0.32, 0.2, 0.6), at=(0, -2.9, 3.25), role="hole", chamfer=0.06)
    # Gueule : fond sombre, gonds et fond de bouche derrière, tas de pièces, rubis qui brille
    m.box("Body__mouth", size=(6.4, 4.8, 0.3), at=(0, 0, 4.55), role="hole", chamfer=0.05)
    m.box("Body__back", size=(6.6, 0.5, 1.7), at=(0, 2.45, 5.4), role="woodDark", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__hinge{side}", size=(0.9, 0.6, 1.8), at=(s * 2.0, 2.75, 5.4), role="gold", chamfer=0.12)
    for k, (x, y, z, turn) in enumerate(((-1.9, 1.2, 5.15, 20), (-0.7, 1.5, 5.3, -15), (0.6, 1.3, 5.15, 10), (1.8, 1.0, 5.2, -25),
                                         (-2.3, 0.2, 5.1, 30), (2.4, 0.4, 5.1, -5), (0.1, 0.6, 5.1, 40))):
        coin(m, f"Body__pile{k}", (x, y, z), turn)
    m.box("BodyGlowA__ruby", size=(1.2, 1.2, 1.2), at=(-1.0, -0.5, 5.25), role="ruby", chamfer=0.22, rot=(0, 45, 45))
    # Dents du bas, sauf là où pend la langue
    for k, x in enumerate((-2.6, -1.7, -0.8, 2.4)):
        m.box(f"Body__tooth{k}", size=(0.55, 0.35, 0.45), at=(x, -2.5, 4.85), role="tooth", chamfer=0.1)
    # Collier de perles qui pend sur le flanc gauche, d'un coin de la gueule à l'autre
    for k in range(9):
        t = k / 8
        y, z = -1.9 + 3.8 * t, 4.65 - 1.4 * math.sin(math.pi * t)
        m.box(f"Body__pearl{k}", size=(0.45, 0.45, 0.45), at=(3.62, y, z), role="pearl", chamfer=0.16)
    m.box("Body__pendant", size=(0.25, 0.5, 0.5), at=(3.72, 0, 3.0), role="ruby", chamfer=0.1, rot=(0, 0, 45))
    # Couvercle bombé (la tête) : grand bord doré, marches arrondies, ferrures, dessous sombre
    m.box("Head__lid", size=(7.2, 5.6, 1.8), at=(0, 0, 7.1), role="wood", chamfer=0.3)
    m.box("Head__rim", size=(7.5, 5.9, 0.32), at=(0, 0, 6.35), role="goldShade", chamfer=0.1)
    m.box("Head__inside", size=(6.4, 4.8, 0.12), at=(0, 0, 6.16), role="hole", chamfer=0.03)
    for k, (dy, h, z) in enumerate(((4.6, 0.6, 8.3), (3.2, 0.45, 8.8), (1.8, 0.3, 9.15))):
        m.box(f"Head__arch{k}", size=(7.2, dy, h), at=(0, 0, z), role="wood" if k % 2 else "woodShade", chamfer=min(0.2, h * 0.4))
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Head__archStrap{k}{side}", size=(0.75, dy + 0.2, h + 0.05), at=(s * 2.75, 0, z), role="gold", chamfer=min(0.12, h * 0.3))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__strap{side}", size=(0.75, 5.8, 1.85), at=(s * 2.75, 0, 7.1), role="gold", chamfer=0.12)
    # Visage sur le devant du couvercle : deux gros yeux ronds, le moraillon doré entre eux
    eyes(m, 1.45, -2.8, 7.25, w=1.35, h=1.5)  # noqa: F821
    m.box("Head__hasp", size=(0.8, 0.3, 1.1), at=(0, -2.92, 6.45), role="gold", chamfer=0.12)
    m.box("Head__haspRing", size=(0.4, 0.2, 0.4), at=(0, -3.08, 6.15), role="goldShade", chamfer=0.08)
    # Dents du haut, petites et carrées, qui pendent du bord du couvercle
    for k, x in enumerate((-2.2, -1.25, 1.25, 2.2)):
        m.box(f"Head__tooth{k}", size=(0.55, 0.35, 0.45), at=(x, -2.5, 6.02), role="tooth", chamfer=0.1)
    # Langue rose qui pend sur le côté gauche de la gueule
    m.box("Tongue__base", size=(1.4, 1.6, 0.32), at=(1.15, -1.9, 4.78), role="tongue", chamfer=0.12)
    m.beam("Tongue__tip", start=(1.15, -2.65, 4.78), end=(1.15, -3.05, 3.55), role="tongue", width=1.3, depth=0.32, chamfer=0.14)
    m.box("Tongue__line", size=(0.16, 0.2, 1.1), at=(1.15, -3.04, 4.1), role="tongueDark", chamfer=0.04, rot=(-18, 0, 0))
    # Pièces d'or rangées dans le coffre, qu'il crache de joie
    for k, x in enumerate((-0.4, 0.5, -1.4)):
        coin(m, f"Coin{k + 1}", (x, -0.8, 3.95), (k - 1) * 20)
    # Pattes trapues, pieds-boules dorés
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -1.7), ("B", 1.7)):
            name = f"Leg{leg}{side}"
            m.beam(f"{name}__post", start=(s * 2.45, y, 1.45), end=(s * 2.45, y, 0.45), role="woodDark", width=1.05, depth=1.05, chamfer=0.2)
            m.box(f"{name}__foot", size=(1.35, 1.45, 0.6), at=(s * 2.45, y - 0.1, 0.3), role="gold", chamfer=0.25)
    return m


def spiral_horn(m, piece, points, width, end):
    # Longue corne d'argent qui s'affine, une arête plus sombre s'y enroule en hélice
    n = len(points) - 1
    for k in range(n):
        a, b = (width + (end - width) * j / n for j in (k, k + 1))
        m.beam(f"{piece}__seg{k}", start=points[k], end=points[k + 1], role="silver", width=a, depth=a, taper=b / a, chamfer=a * 0.22)
    # Bandes penchées toutes du même côté : la corne a l'air vissée
    bands = 9
    for i in range(bands):
        f = (i + 0.5) / bands * n
        k = min(int(f), n - 1)
        a, c = Vector(points[k]), Vector(points[k + 1])
        at = a + (c - a) * (f - k)
        way = (c - a).normalized()
        u = way.cross(Vector((0, 0, 1)))
        u = (u if u.length > 1e-3 else way.cross(Vector((1, 0, 0)))).normalized()
        w = width + (end - width) * f / n
        m.beam(f"{piece}__band{i}", start=tuple(at - way * 0.16 - u * w * 0.38), end=tuple(at + way * 0.16 + u * w * 0.38), role="silverDark", width=w * 1.1, depth=w * 1.1, chamfer=w * 0.2)

def yale():
    # Éale (Éthéré) : la bête des blasons dont les deux grandes cornes pivotent chacune de son côté. Petite
    # chèvre-antilope trapue, bleu nuit, ventre et museau bleu clair. Deux longues cornes d'argent spiralées (HornL,
    # HornR : chacune sa pièce, pour qu'elles tournent seules), deux petites défenses ivoire de sanglier au coin du
    # museau, oreilles pendantes, pattes fines à sabots d'argent, une queue fine finie par un gros pompon (Tail)
    m = new("Yale", **YALE)
    # Corps trapu, dos plus foncé, ventre clair, poitrail bombé
    m.box("Body__main", size=(4.6, 7.0, 4.0), at=(0, 0.6, 5.4), role="coat", chamfer=1.2)
    m.box("Body__belly", size=(3.6, 5.4, 0.7), at=(0, 0.6, 3.35), role="belly", chamfer=0.3)
    m.box("Body__chest", size=(3.6, 1.6, 2.8), at=(0, -2.6, 5.5), role="belly", chamfer=0.7)
    m.box("Body__neck", size=(2.8, 2.6, 3.2), at=(0, -2.7, 7.6), role="coat", chamfer=0.8)
    m.box("Body__ruff", size=(2.2, 0.8, 2.4), at=(0, -3.9, 7.4), role="belly", chamfer=0.5)
    # Tête : museau clair, gros yeux, joues roses, petites défenses ivoire relevées
    cz = 9.8
    m.box("Head__main", size=(4.2, 3.8, 3.7), at=(0, -4.4, cz), role="coat", chamfer=1.0)
    m.box("Head__brow", size=(3.0, 1.2, 0.8), at=(0, -5.1, cz + 1.75), role="coatShade", chamfer=0.3)
    m.box("Head__muzzle", size=(2.8, 1.9, 2.0), at=(0, -6.6, cz - 0.95), role="muzzle", chamfer=0.6)
    m.box("Head__nose", size=(1.2, 0.3, 0.55), at=(0, -7.6, cz - 0.4), role="nose", chamfer=0.14)
    m.box("Head__mouth", size=(1.1, 0.2, 0.2), at=(0, -7.56, cz - 1.35), role="nose", chamfer=0.06)
    eyes(m, 1.15, -6.3, cz + 0.6, 1.15, 1.5)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.6, 0.3, 0.42), at=(s * 1.15, -7.55, cz - 0.75), role="blush", chamfer=0.1)
        m.beam(f"Head__tusk{side}", start=(s * 1.2, -7.2, cz - 1.55), end=(s * 1.55, -7.75, cz - 0.6), role="tusk", width=0.5, depth=0.5, taper=0.45, chamfer=0.12)
        # Oreilles pendantes, un peu vers l'arrière
        E = f"Ear{side}"
        m.beam(f"{E}__main", start=(s * 1.7, -3.9, cz + 0.9), end=(s * 3.6, -3.6, cz + 0.1), role="coat", width=1.2, depth=0.6, taper=0.55, chamfer=0.2)
        m.beam(f"{E}__inner", start=(s * 2.0, -4.15, cz + 0.8), end=(s * 3.3, -3.92, cz + 0.22), role="inner", width=0.66, depth=0.2, taper=0.55)
        # Grandes cornes spiralées, qui montent et partent vers l'arrière
        pts = [(0.85, -4.5, 1.6), (1.3, -4.0, 3.1), (2.0, -3.2, 4.4), (2.7, -2.2, 5.4), (3.2, -1.0, 6.0)]
        H = f"Horn{side}"
        m.box(f"{H}__base", size=(1.3, 1.3, 0.6), at=(s * 0.85, -4.5, cz + 1.75), role="silverShade", chamfer=0.25)
        spiral_horn(m, H, [(s * x, y, cz + z) for x, y, z in pts], 1.0, 0.3)
    # Queue fine, finie par un gros pompon d'argent
    m.beam("Tail__root", start=(0, 3.9, 6.6), end=(0, 5.0, 5.7), role="coat", width=0.7, depth=0.7, chamfer=0.15)
    m.box("Tail__pom", size=(2.0, 2.0, 2.0), at=(0, 5.55, 5.0), role="silver", chamfer=0.62)
    m.box("Tail__pomTip", size=(1.2, 1.2, 1.2), at=(0, 6.1, 4.35), role="silver", chamfer=0.36)
    # Pattes fines, cuisses arrière dodues, sabots d'argent fendus
    for side, s in (("L", 1), ("R", -1)):
        for end, y in (("F", -1.7), ("B", 2.9)):
            L = f"Leg{end}{side}"
            m.beam(f"{L}__upper", start=(s * 1.5, y, 4.4), end=(s * 1.5, y, 1.1), role="coat", width=1.15, depth=1.2, taper=0.85, chamfer=0.3)
            if end == "B":
                m.box(f"{L}__thigh", size=(1.9, 2.4, 2.4), at=(s * 1.55, y - 0.1, 4.6), role="coatShade", chamfer=0.7)
            m.box(f"{L}__sock", size=(1.2, 1.25, 0.6), at=(s * 1.5, y, 1.2), role="belly", chamfer=0.2)
            for j in (-1, 1):
                m.box(f"{L}__hoof{j + 1}", size=(0.6, 1.3, 0.9), at=(s * 1.5 + j * 0.32, y - 0.1, 0.45), role="hoof", chamfer=0.16)
    return m


def snake_head(m, P, T, c, f, grumpy):
    # Tête de l'Amphisbène, centre c, tournée vers y = f (-1 : l'avant) ; la langue fourchue est la pièce T
    cx, cy, cz = c

    def Y(d):
        return cy + f * d

    # Une seule tête ronde, le visage sur sa face avant (y = Y(1.6))
    m.box(f"{P}__skull", size=(3.2, 3.2, 2.7), at=(cx, cy, cz), role="scale", chamfer=0.7)
    m.box(f"{P}__chin", size=(2.4, 2.2, 0.4), at=(cx, Y(0.6), cz - 1.35), role="belly", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"{P}__eye{side}", size=(1.05, 0.4, 1.35), at=(cx + s * 0.8, Y(1.55), cz + 0.35), role="ink", chamfer=0.12)
        m.box(f"{P}__shine{side}", size=(0.44, 0.2, 0.48), at=(cx + s * 0.8 - 0.22, Y(1.76), cz + 0.65), role="white")
        # Petits crocs blancs sous la bouche
        m.box(f"{P}__fang{side}", size=(0.3, 0.3, 0.42), at=(cx + s * 0.42, Y(1.62), cz - 1.0), role="white", chamfer=0.08)
        if grumpy:
            # Sourcils froncés, paupières lourdes, coins de la bouche vers le bas
            m.box(f"{P}__brow{side}", size=(1.2, 0.35, 0.3), at=(cx + s * 0.8, Y(1.68), cz + 1.15), role="scaleDark", rot=(0, s * 22, 0))
            m.box(f"{P}__lid{side}", size=(1.1, 0.45, 0.42), at=(cx + s * 0.8, Y(1.62), cz + 0.85), role="scaleShade", chamfer=0.1)
            m.box(f"{P}__mouthEnd{side}", size=(0.45, 0.18, 0.16), at=(cx + s * 0.68, Y(1.66), cz - 0.88), role="mouth", rot=(0, -s * 30, 0))
        else:
            m.box(f"{P}__blush{side}", size=(0.55, 0.25, 0.34), at=(cx + s * 1.15, Y(1.5), cz - 0.4), role="blush", chamfer=0.08)
            m.box(f"{P}__mouthEnd{side}", size=(0.45, 0.18, 0.16), at=(cx + s * 0.68, Y(1.66), cz - 0.62), role="mouth", rot=(0, s * 30, 0))
    m.box(f"{P}__mouth", size=(1.0, 0.18, 0.16), at=(cx, Y(1.66), cz - 0.75), role="mouth")
    # Crête d'or sur le crâne
    for k, (d, tall) in enumerate(((0.6, 0.9), (-0.3, 1.1), (-1.2, 0.8))):
        m.beam(f"{P}__crest{k}", start=(cx, Y(d), cz + 1.2), end=(cx, Y(d - 0.35), cz + 1.25 + tall), role="gold", width=0.28, depth=0.7, taper=0.4, chamfer=0.08)
    # Langue fourchue
    m.beam(f"{T}__base", start=(cx, Y(1.5), cz - 0.8), end=(cx, Y(2.6), cz - 0.95), role="tongue", width=0.34, depth=0.22, chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"{T}__fork{side}", start=(cx, Y(2.5), cz - 0.95), end=(cx + s * 0.32, Y(3.05), cz - 0.9), role="tongue", width=0.24, depth=0.2, chamfer=0.05)


def amphisbaena():
    # Amphisbène (Éthéré) : le serpent à une tête à chaque bout. Corps vert émeraude dodu, couché en S au sol
    # (Body), les deux bouts se dressent : devant le cou Neck et la tête joyeuse Head (grands yeux, joues roses,
    # sourire), derrière le cou NeckB et la tête grincheuse HeadB (sourcils froncés, paupières lourdes, moue). Chacune a
    # deux petits crocs, une crête d'or et une langue fourchue (Tongue, TongueB). Losanges et crête d'or tout le long
    # du dos ; ventre crème sur les cous dressés
    m = new("Amphisbaena", **AMPHIS)
    # Le S au sol : x = 1,9 sin(pi t), y = 3,4 t ; Neck au bout avant, NeckB au bout arrière
    pts = [(1.9 * math.sin(math.pi * t), 3.4 * t, 1.36) for t in (k / 4 - 1 for k in range(9))]
    widths = [2.4, 2.55, 2.7, 2.8, 2.85, 2.8, 2.7, 2.55, 2.4]
    for k in range(8):
        piece = "Neck" if k < 2 else "NeckB" if k >= 6 else "Body"
        w0, w1 = widths[k], widths[k + 1]
        m.beam(f"{piece}__seg{k}", start=pts[k], end=pts[k + 1], role="scale", width=w0, depth=w0 * 0.95, taper=w1 / w0, chamfer=w0 * 0.33)
        m.beam(f"{piece}__fin{k}", start=(pts[k][0], pts[k][1], pts[k][2] + w0 * 0.4), end=(pts[k][0], pts[k][1] + 0.3, pts[k][2] + w0 * 0.4 + 0.75), role="gold", width=0.26, depth=0.75, taper=0.4, chamfer=0.07)
    for k in range(1, 8):
        piece = "Neck" if k < 2 else "NeckB" if k > 6 else "Body"
        w = widths[k]
        m.box(f"{piece}__joint{k}", size=(w * 0.97, w * 0.97, w * 0.92), at=pts[k], role="scaleShade" if k % 2 else "scale", chamfer=w * 0.38)
    # Les deux cous qui se dressent, ventre crème du côté de leur tête
    for piece, f, top in (("Neck", -1, 3.7), ("NeckB", 1, 3.5)):
        rise = [(0, 3.4 * f, 1.36), (0, 4.3 * f, 2.5), (0, 4.6 * f, top)]
        for k in range(2):
            w = 2.4 - 0.15 * k
            m.beam(f"{piece}__rise{k}", start=rise[k], end=rise[k + 1], role="scale", width=w, depth=w, taper=(w - 0.15) / w, chamfer=w * 0.33)
            a, b = rise[k], rise[k + 1]
            m.beam(f"{piece}__belly{k}", start=(0, a[1] + f * (w / 2 - 0.08), a[2]), end=(0, b[1] + f * (w / 2 - 0.08), b[2]), role="belly", width=w * 0.6, depth=0.3, chamfer=0.1)
        m.box(f"{piece}__bend", size=(2.4, 2.4, 2.3), at=rise[1], role="scale", chamfer=0.9)
    snake_head(m, "Head", "Tongue", (0, -4.95, 4.9), -1, False)
    snake_head(m, "HeadB", "TongueB", (0, 4.95, 4.7), 1, True)
    return m


def crack(m, piece, points, width=0.2):
    # Fissure lumineuse en zigzag, posée à la surface
    for k in range(len(points) - 1):
        m.beam(f"{piece}__crack{k}", start=points[k], end=points[k + 1], role="glow", width=width, depth=width)


def gargoyle():
    # Gargouille (Céleste) : la statue de pierre des toits du château, qui s'éveille. Petit diable de pierre gris-bleu
    # accroupi sur un bout de corniche (Ledge, posé au sol avec elle) : grosses cuisses repliées, pattes avant
    # griffues posées devant, grosse tête au sourire à petits crocs, oreilles pointues de chauve-souris, deux petites
    # cornes recourbées, ailes repliées dans le dos (WingL, WingR), queue fine finie en pointe de flèche (Tail).
    # Élément fantastique : ses yeux et ses fissures luisent d'une lueur de lune (HeadGlowA, BodyGlowA…)
    m = new("Gargoyle", **GARGOYLE)
    # Corniche : dalle, moulure devant, joints des pierres
    m.box("Ledge__slab", size=(6.4, 6.0, 1.2), at=(0, 0.5, 0.6), role="ledge", chamfer=0.2)
    m.box("Ledge__lip", size=(6.8, 0.7, 0.55), at=(0, -2.65, 1.0), role="stoneShade", chamfer=0.15)
    for k, x in enumerate((-1.6, 1.6)):
        m.box(f"Ledge__joint{k}", size=(0.16, 0.2, 0.7), at=(x, -2.56, 0.4), role="ledgeDark")
    m.box("Ledge__seam", size=(6.3, 0.2, 0.14), at=(0, -2.56, 0.78), role="ledgeDark")
    # Corps accroupi, ventre en plaques plus claires, fissures qui luisent
    m.box("Body__torso", size=(3.8, 3.2, 3.8), at=(0, 0.5, 3.9), role="stone", chamfer=1.0)
    m.box("Body__chest", size=(2.8, 0.6, 2.6), at=(0, -1.05, 3.9), role="stoneLight", chamfer=0.35)
    for k, z in enumerate((3.3, 4.2)):
        m.box(f"Body__groove{k}", size=(2.4, 0.2, 0.14), at=(0, -1.38, z), role="stoneShade")
    crack(m, "BodyGlowA", [(1.75, -0.3, 5.0), (1.92, 0.1, 4.4), (1.92, 0.5, 4.7), (1.92, 1.0, 3.9)])
    crack(m, "BodyGlowB", [(-0.55, -1.38, 3.0), (-0.85, -1.38, 2.55), (-0.6, -1.38, 2.2)], 0.18)
    # Cuisses repliées et grands pieds griffus (pattes arrière)
    for side, s in (("L", 1), ("R", -1)):
        L = f"LegB{side}"
        m.box(f"{L}__thigh", size=(1.9, 3.2, 2.5), at=(s * 1.95, 0.6, 2.55), role="stoneShade", chamfer=0.75)
        m.box(f"{L}__foot", size=(1.7, 2.2, 0.85), at=(s * 1.95, -0.7, 1.62), role="stone", chamfer=0.3)
        for j in (-1, 0, 1):
            m.beam(f"{L}__claw{j + 1}", start=(s * 1.95 + j * 0.5, -1.7, 1.55), end=(s * 1.95 + j * 0.55, -2.25, 1.25), role="stoneLight", width=0.32, depth=0.3, taper=0.4)
        # Pattes avant, posées devant entre les cuisses
        F = f"LegF{side}"
        m.beam(f"{F}__arm", start=(s * 1.55, -0.4, 5.1), end=(s * 1.1, -1.7, 2.1), role="stone", width=1.15, depth=1.15, taper=0.85, chamfer=0.3)
        m.box(f"{F}__paw", size=(1.3, 1.5, 0.8), at=(s * 1.05, -1.95, 1.62), role="stoneShade", chamfer=0.3)
        for j in (-1, 0, 1):
            m.beam(f"{F}__claw{j + 1}", start=(s * 1.05 + j * 0.38, -2.6, 1.55), end=(s * 1.05 + j * 0.42, -3.0, 1.28), role="stoneLight", width=0.26, depth=0.26, taper=0.4)
    # Grosse tête : arcade sombre, yeux de lumière, museau, sourire à petits crocs
    cz = 7.4
    m.box("Head__main", size=(4.0, 3.6, 3.4), at=(0, -0.7, cz), role="stone", chamfer=0.9)
    m.box("Head__snout", size=(2.8, 1.2, 1.6), at=(0, -2.9, cz - 0.65), role="stoneLight", chamfer=0.45)
    m.box("Head__brow", size=(3.4, 0.6, 0.5), at=(0, -2.62, cz + 1.08), role="stoneDark", chamfer=0.18)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(1.1, 0.3, 0.9), at=(s * 0.85, -2.6, cz + 0.3), role="glow", chamfer=0.1)
        m.box(f"Head__nostril{side}", size=(0.3, 0.2, 0.22), at=(s * 0.45, -3.55, cz - 0.3), role="mouth")
        m.box(f"Head__fang{side}", size=(0.3, 0.25, 0.42), at=(s * 0.6, -3.6, cz - 1.22), role="white", chamfer=0.06)
        m.box(f"Head__grin{side}", size=(0.5, 0.2, 0.18), at=(s * 1.15, -3.56, cz - 0.83), role="mouth", rot=(0, -s * 28, 0))
        # Petites cornes recourbées vers l'arrière
        pts = [(s * 0.95, -1.1, cz + 1.55), (s * 1.2, -0.7, cz + 2.4), (s * 1.15, 0.0, cz + 2.95), (s * 0.95, 0.6, cz + 3.05)]
        for k in range(3):
            w = 0.75 - 0.18 * k
            m.beam(f"Head__horn{side}{k}", start=pts[k], end=pts[k + 1], role="stoneLight", width=w, depth=w, taper=(w - 0.18) / w, chamfer=w * 0.25)
        # Oreilles pointues de chauve-souris
        E = f"Ear{side}"
        m.beam(f"{E}__main", start=(s * 1.85, -0.7, cz + 0.6), end=(s * 3.4, -0.3, cz + 1.8), role="stone", width=1.3, depth=0.5, taper=0.25, chamfer=0.15)
        m.beam(f"{E}__inner", start=(s * 2.05, -0.95, cz + 0.65), end=(s * 3.05, -0.7, cz + 1.5), role="stoneDark", width=0.6, depth=0.2, taper=0.3)
    m.box("Head__mouth", size=(1.8, 0.2, 0.22), at=(0, -3.58, cz - 0.95), role="mouth")
    crack(m, "HeadGlowB", [(0.35, -2.58, cz + 1.65), (0.1, -2.58, cz + 1.35), (0.4, -2.58, cz + 1.25)], 0.16)
    # Ailes de chauve-souris repliées dans le dos : un os, la membrane plissée, deux doigts, une griffe en haut
    for side, s in (("L", 1), ("R", -1)):
        W = f"Wing{side}"
        m.beam(f"{W}__bone", start=(s * 1.4, 1.6, 5.4), end=(s * 2.5, 2.2, 8.2), role="stoneDark", width=0.6, depth=0.6, chamfer=0.15)
        m.beam(f"{W}__claw", start=(s * 2.5, 2.2, 8.2), end=(s * 2.75, 1.9, 8.9), role="stoneLight", width=0.4, depth=0.4, taper=0.3)
        m.box(f"{W}__skin", size=(0.4, 2.2, 3.8), at=(s * 2.2, 2.45, 5.9), role="stoneShade", chamfer=0.15, rot=(0, s * 14, 0))
        m.box(f"{W}__fold", size=(0.4, 1.5, 2.8), at=(s * 2.35, 3.35, 5.3), role="stoneDark", chamfer=0.15, rot=(0, s * 10, 0))
        for k, (y, z) in enumerate(((2.1, 3.9), (3.3, 3.8))):
            m.beam(f"{W}__finger{k}", start=(s * 2.45, y - 0.3, 7.6), end=(s * 2.0, y, z), role="stoneDark", width=0.3, depth=0.3, taper=0.6)
        crack(m, f"{W}GlowA", [(s * 2.45, 2.0, 7.0), (s * 2.5, 2.5, 6.3), (s * 2.45, 2.2, 5.6)], 0.16)
    # Queue fine posée sur la corniche, pointe de flèche
    m.beam("Tail__root", start=(0, 1.9, 2.2), end=(1.0, 3.0, 1.5), role="stone", width=0.8, depth=0.8, taper=0.8, chamfer=0.2)
    m.beam("Tail__mid", start=(1.0, 3.0, 1.5), end=(2.3, 3.1, 1.45), role="stone", width=0.65, depth=0.65, taper=0.85, chamfer=0.15)
    m.box("Tail__tip", size=(1.0, 1.0, 0.35), at=(2.75, 3.1, 1.42), role="stoneDark", chamfer=0.08, rot=(0, 0, 45))
    return m


def unicorn():
    # Licorne (Céleste) : la bête blanche des tapisseries, ici un petit poulain dodu (pas le Poney de la Prairie :
    # corps tout rond, grosse tête, grands yeux, longues pattes fines). Robe blanc nacré, crinière et queue en dégradé
    # pastel rose, lilas, bleu ciel ; une mèche rose tombe sur le front à côté de la corne. Fanons roses au-dessus des
    # sabots dorés, petites étoiles lilas et ciel sur la croupe. Élément fantastique : la corne spiralée luit
    # (HeadGlowA, bandes HeadGlowB)
    m = new("Unicorn", **UNICORN)
    # Corps tout rond, ventre et poitrail nacrés plus foncés, étoiles sur la croupe
    m.box("Body__main", size=(4.2, 5.4, 3.8), at=(0, 0.5, 6.3), role="pearl", chamfer=1.4)
    m.box("Body__neck", size=(2.4, 2.4, 3.4), at=(0, -2.1, 8.4), role="pearl", chamfer=0.8)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, n, role) in enumerate(((1.9, 7.0, 1.0, "lilac"), (2.7, 5.8, 0.75, "sky"))):
            m.box(f"Body__star{side}{k}a", size=(0.2, n, n * 0.3), at=(s * 2.1, y, z), role=role)
            m.box(f"Body__star{side}{k}b", size=(0.2, n * 0.3, n), at=(s * 2.1, y, z), role=role)
    # Crinière en dégradé le long de la nuque, une mèche retombe sur le côté gauche du cou
    for k, (size, y, z, role) in enumerate((((1.9, 1.7, 2.0), -0.95, 10.4, "lilac"), ((1.9, 1.6, 2.0), -0.7, 8.9, "lilac"),
                                           ((1.8, 1.5, 1.6), -0.45, 7.7, "sky"))):
        m.box(f"Body__mane{k}", size=size, at=(0, y, z), role=role, chamfer=0.5)
    m.box("Body__drape0", size=(0.8, 1.4, 2.4), at=(1.25, -1.55, 9.8), role="lilac", chamfer=0.3)
    m.box("Body__drape1", size=(0.8, 1.2, 1.6), at=(1.3, -1.25, 8.2), role="sky", chamfer=0.3)
    # Grosse tête ronde, museau rose pâle, grands yeux, joues roses
    cz = 11.0
    m.box("Head__main", size=(4.2, 4.0, 3.8), at=(0, -3.6, cz), role="pearl", chamfer=1.2)
    m.box("Head__muzzle", size=(2.8, 1.9, 2.0), at=(0, -6.15, cz - 1.0), role="pearlShade", chamfer=0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.4, 0.2, 0.3), at=(s * 0.6, -7.12, cz - 0.7), role="nose", chamfer=0.06)
        m.box(f"Head__cheek{side}", size=(0.7, 0.3, 0.45), at=(s * 1.55, -5.62, cz - 0.4), role="blush", chamfer=0.1)
        m.box(f"Head__smile{side}", size=(0.5, 0.2, 0.18), at=(s * 0.35, -7.12, cz - 1.5), role="nose", rot=(0, -s * 25, 0))
        # Petites oreilles droites, intérieur rose
        E = f"Ear{side}"
        m.beam(f"{E}__main", start=(s * 1.3, -3.0, cz + 1.6), end=(s * 1.75, -2.8, cz + 3.1), role="pearl", width=1.0, depth=0.6, taper=0.3, chamfer=0.15)
        m.beam(f"{E}__inner", start=(s * 1.3, -3.25, cz + 1.75), end=(s * 1.65, -3.08, cz + 2.75), role="inner", width=0.5, depth=0.2, taper=0.35)
    eyes(m, 1.1, -5.6, cz + 0.7, 1.2, 1.5)  # noqa: F821
    # Crinière sur le haut de la tête, mèche rose qui tombe sur le front
    m.box("Head__mane0", size=(1.9, 2.0, 1.4), at=(0, -2.6, cz + 2.0), role="pink", chamfer=0.5)
    m.box("Head__mane1", size=(1.9, 1.8, 1.9), at=(0, -1.3, cz + 1.3), role="pink", chamfer=0.5)
    m.box("Head__drape", size=(0.8, 1.6, 2.0), at=(1.9, -2.3, cz + 0.7), role="pink", chamfer=0.3)
    m.box("Head__lockTop", size=(1.4, 2.4, 0.7), at=(0.85, -4.5, cz + 2.05), role="pink", chamfer=0.25)
    m.beam("Head__lock", start=(0.35, -5.55, cz + 2.25), end=(1.35, -5.75, cz + 1.55), role="pink", width=1.05, depth=0.55, taper=0.8, chamfer=0.2)
    m.box("Head__lockTip", size=(0.6, 0.5, 0.55), at=(1.55, -5.78, cz + 1.4), role="lilac", chamfer=0.15)
    # Corne spiralée qui luit, un peu penchée vers l'avant
    pts = [(0, -4.3, cz + 1.75), (0, -4.65, cz + 2.85), (0, -5.0, cz + 3.95), (0, -5.35, cz + 5.0)]
    widths = (1.0, 0.72, 0.46, 0.18)
    for k in range(3):
        m.beam(f"HeadGlowA__seg{k}", start=pts[k], end=pts[k + 1], role="glow", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=widths[k] * 0.2)
    for i in range(5):
        f = (i + 0.5) / 5 * 3
        k = min(int(f), 2)
        a, c = Vector(pts[k]), Vector(pts[k + 1])
        at = a + (c - a) * (f - k)
        w = widths[k] + (widths[k + 1] - widths[k]) * (f - k)
        m.box(f"HeadGlowB__band{i}", size=(w + 0.12, w + 0.12, 0.16), at=tuple(at), role="glowBand", rot=(20, 0, 35))
    # Queue touffue en dégradé, qui retombe
    for k, (size, y, z, role) in enumerate((((1.6, 1.8, 2.0), 3.4, 7.2, "pink"), ((1.9, 1.8, 2.2), 3.95, 5.7, "lilac"),
                                           ((1.7, 1.6, 1.9), 4.15, 4.2, "sky"), ((1.2, 1.2, 1.1), 3.8, 3.2, "pink"))):
        m.box(f"Tail__tuft{k}", size=size, at=(0, y, z), role=role, chamfer=0.45)
    # Longues pattes fines, cuisses arrière dodues, fanons roses, sabots dorés
    for side, s in (("L", 1), ("R", -1)):
        for end, y in (("F", -1.25), ("B", 2.3)):
            L = f"Leg{end}{side}"
            m.beam(f"{L}__upper", start=(s * 1.3, y, 5.7), end=(s * 1.35, y, 1.4), role="pearl", width=1.0, depth=1.05, taper=0.85, chamfer=0.25)
            if end == "B":
                m.box(f"{L}__thigh", size=(1.5, 2.2, 2.0), at=(s * 1.3, y + 0.1, 5.6), role="pearl", chamfer=0.7)
            m.box(f"{L}__fetlock", size=(1.45, 1.5, 0.95), at=(s * 1.35, y, 1.45), role="pink", chamfer=0.4)
            m.box(f"{L}__hoof", size=(1.15, 1.25, 1.05), at=(s * 1.35, y - 0.05, 0.525), role="hoof", chamfer=0.22)
    return m


def gevaudan():
    # Bête du Gévaudan (Secret) : la bête qui hantait les monts du Gévaudan, le premier féroce du Château. Un grand
    # loup-hyène voûté : énorme avant-train, bosse aux épaules, dos qui descend vers des hanches basses, grosse tête
    # basse au long museau. Pelage roux fauve, large raie noire de la nuque à la queue, poitrail clair. Gueule
    # entrouverte à grands crocs (mâchoire à part : Jaw), énormes griffes blanches aux pattes avant, queue en panache
    # qui traîne. Ses yeux luisent rouge braise sous des arcades froncées (HeadGlowA), sa gorge rougeoie (HeadGlowB)
    m = new("Gevaudan", **GEVAUDAN)
    # Avant-train massif, bosse aux épaules, dos en pente, hanches basses, ventre rentré
    m.box("Body__chest", size=(5.0, 4.6, 5.4), at=(0, -2.0, 8.0), role="rust", chamfer=1.3)
    m.box("Body__hump", size=(4.4, 4.0, 2.0), at=(0, -1.6, 10.4), role="rust", chamfer=0.9)
    m.beam("Body__back", start=(0, -1.0, 10.0), end=(0, 4.2, 7.2), role="rust", width=3.6, depth=2.8, taper=0.95, chamfer=0.8)
    m.box("Body__waist", size=(3.8, 3.6, 3.6), at=(0, 1.2, 7.1), role="rustShade", chamfer=1.0)
    m.box("Body__hips", size=(3.9, 3.4, 3.4), at=(0, 3.7, 6.2), role="rust", chamfer=1.0)
    m.box("Body__belly", size=(2.8, 3.6, 0.6), at=(0, 1.3, 5.3), role="rustDark", chamfer=0.25)
    m.box("Body__bib", size=(3.6, 0.8, 3.8), at=(0, -4.35, 7.6), role="chest", chamfer=0.4)
    for k, x in enumerate((-1.1, 0, 1.1)):
        m.beam(f"Body__bibTuft{k}", start=(x, -4.5, 6.2), end=(x * 1.1, -4.7, 5.0), role="chest", width=0.9, depth=0.7, taper=0.3)
    # Raie noire de la nuque à la croupe
    m.beam("Body__stripe0", start=(0, -4.0, 11.42), end=(0, -1.0, 11.52), role="stripe", width=2.2, depth=0.6, chamfer=0.15)
    m.beam("Body__stripe1", start=(0, -1.2, 11.52), end=(0, 4.4, 8.65), role="stripe", width=2.0, depth=0.6, taper=0.75, chamfer=0.15)
    # Encolure basse, tête portée en avant
    m.beam("Body__neck", start=(0, -3.2, 9.6), end=(0, -6.4, 9.4), role="rust", width=3.6, depth=3.8, taper=0.92, chamfer=0.9)
    m.beam("Body__neckStripe", start=(0, -3.6, 11.35), end=(0, -6.3, 11.1), role="stripe", width=1.8, depth=0.6, chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes avant massives, énormes griffes
        F = f"LegF{side}"
        m.beam(f"{F}__shoulder", start=(s * 2.3, -2.2, 9.2), end=(s * 2.3, -2.8, 5.0), role="rust", width=2.2, depth=2.9, taper=0.85, chamfer=0.6)
        m.beam(f"{F}__arm", start=(s * 2.3, -2.8, 5.4), end=(s * 2.3, -3.0, 0.8), role="rustShade", width=1.9, depth=2.0, taper=0.9, chamfer=0.4)
        m.box(f"{F}__paw", size=(2.3, 2.6, 1.1), at=(s * 2.3, -3.5, 0.6), role="rustDark", chamfer=0.35)
        for j in range(4):
            x = s * 2.3 + (j - 1.5) * 0.6
            m.beam(f"{F}__claw{j}", start=(x, -4.5, 0.85), end=(x * 1.02, -5.85, 0.05), role="claw", width=0.5, depth=0.5, taper=0.2)
        # Pattes arrière courtes, jarret cassé
        B = f"LegB{side}"
        m.beam(f"{B}__thigh", start=(s * 2.0, 3.6, 6.6), end=(s * 2.1, 2.8, 3.6), role="rust", width=2.0, depth=2.7, taper=0.75, chamfer=0.55)
        m.beam(f"{B}__shank", start=(s * 2.1, 2.8, 4.0), end=(s * 2.1, 4.4, 2.0), role="rustShade", width=1.5, depth=1.7, taper=0.8, chamfer=0.35)
        m.beam(f"{B}__hock", start=(s * 2.1, 4.4, 2.4), end=(s * 2.1, 3.9, 0.6), role="rustDark", width=1.3, depth=1.4, chamfer=0.3)
        m.box(f"{B}__paw", size=(1.8, 2.1, 1.0), at=(s * 2.1, 3.5, 0.55), role="rustDark", chamfer=0.3)
        for j in range(3):
            x = s * 2.1 + (j - 1) * 0.55
            m.beam(f"{B}__claw{j}", start=(x, 2.6, 0.7), end=(x, 1.95, 0.08), role="claw", width=0.38, depth=0.38, taper=0.25)
    # Tête : crâne large, arcades froncées, yeux de braise, long museau, crocs
    hy, hz = -7.4, 9.0
    m.box("Head__skull", size=(3.8, 3.4, 3.2), at=(0, hy, hz), role="rust", chamfer=0.8)
    m.beam("Head__muzzle", start=(0, hy - 1.2, hz - 0.15), end=(0, hy - 4.4, hz - 0.3), role="rust", width=2.4, depth=1.55, taper=0.85, chamfer=0.35)
    m.beam("Head__bridge", start=(0, hy + 1.5, hz + 1.72), end=(0, hy - 1.4, hz + 1.65), role="stripe", width=1.3, depth=0.4, taper=0.75)
    m.box("Head__nose", size=(1.2, 0.7, 0.75), at=(0, hy - 4.5, hz + 0.05), role="nose", chamfer=0.2)
    m.box("HeadGlowB__throat", size=(1.7, 2.8, 0.25), at=(0, hy - 2.4, hz - 1.0), role="glowMaw")
    for side, s in (("L", 1), ("R", -1)):
        # Arcades épaisses froncées vers le museau, au-dessus d'yeux bridés de braise sur un masque sombre
        m.box(f"Head__brow{side}", size=(1.8, 0.75, 0.55), at=(s * 1.05, hy - 1.85, hz + 1.3), role="brow", chamfer=0.12, rot=(0, -s * 26, 0))
        m.box(f"Head__mask{side}", size=(1.5, 0.3, 1.0), at=(s * 1.2, hy - 1.72, hz + 0.78), role="brow", chamfer=0.1, rot=(0, -s * 14, 0))
        m.box(f"HeadGlowA__eye{side}", size=(1.2, 0.3, 0.66), at=(s * 1.2, hy - 1.86, hz + 0.8), role="glow", rot=(0, -s * 14, 0))
        m.beam(f"Head__fang{side}", start=(s * 0.8, hy - 3.9, hz - 0.85), end=(s * 0.78, hy - 4.0, hz - 1.95), role="tooth", width=0.45, depth=0.45, taper=0.3)
        m.beam(f"Head__tooth{side}", start=(s * 0.85, hy - 3.0, hz - 0.85), end=(s * 0.85, hy - 3.0, hz - 1.4), role="tooth", width=0.3, depth=0.3, taper=0.4)
        # Oreilles pointues couchées vers l'arrière, bout noir
        E = f"Ear{side}"
        m.beam(f"{E}__main", start=(s * 1.3, hy + 0.6, hz + 1.4), end=(s * 1.95, hy + 1.9, hz + 2.9), role="rustShade", width=1.3, depth=0.6, taper=0.35, chamfer=0.15)
        m.beam(f"{E}__inner", start=(s * 1.3, hy + 0.4, hz + 1.5), end=(s * 1.8, hy + 1.4, hz + 2.6), role="chest", width=0.6, depth=0.2, taper=0.35)
        m.box(f"{E}__tip", size=(0.6, 0.6, 0.5), at=(s * 1.92, hy + 1.85, hz + 2.8), role="stripe", chamfer=0.12)
    # Mâchoire du bas : crocs qui remontent, langue
    m.beam("Jaw__bone", start=(0, hy - 0.8, hz - 1.55), end=(0, hy - 3.9, hz - 1.6), role="rustShade", width=2.0, depth=0.9, taper=0.85, chamfer=0.25)
    m.box("Jaw__tongue", size=(1.2, 2.4, 0.3), at=(0, hy - 2.4, hz - 1.15), role="tongue", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Jaw__fang{side}", start=(s * 0.45, hy - 3.6, hz - 1.3), end=(s * 0.45, hy - 3.65, hz - 0.55), role="tooth", width=0.4, depth=0.4, taper=0.3)
    # Queue en panache, qui traîne derrière
    pts = [(0, 5.2, 7.0), (0, 6.9, 6.0), (0, 8.3, 4.4), (0, 9.1, 2.6)]
    widths = (1.8, 2.9, 3.1, 2.4)
    for k in range(3):
        m.beam(f"Tail__seg{k}", start=pts[k], end=pts[k + 1], role="rust" if k < 2 else "rustShade", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=widths[k] * 0.3)
    # Mèches qui ébouriffent le panache, de chaque côté et dessous
    for k, (t, side) in enumerate(((0.35, 1), (0.35, -1), (0.6, 1), (0.6, -1), (0.85, 1), (0.85, -1))):
        f = t * 3
        i = min(int(f), 2)
        a0, c0 = Vector(pts[i]), Vector(pts[i + 1])
        at = a0 + (c0 - a0) * (f - i)
        w = widths[i] + (widths[i + 1] - widths[i]) * (f - i)
        tip = at + Vector((side * (w * 0.5 + 0.9), 0.6, -0.5))
        m.beam(f"Tail__tuft{k}", start=tuple(at), end=tuple(tip), role=("rust", "rustShade")[k % 2], width=1.3, depth=1.0, taper=0.25, chamfer=0.2)
    m.beam("Tail__stripe", start=(0, 5.2, 7.95), end=(0, 7.1, 7.45), role="stripe", width=1.1, depth=0.4)
    m.box("Tail__tip", size=(2.1, 2.0, 1.9), at=(0, 9.4, 1.8), role="stripe", chamfer=0.6)
    return m

# Queue émeraude, ventre crème, buste en corset d'écailles ; peau pâle bleutée, cheveux violets, ailes pourpres ;
# yeux et gorge magenta (Neon)
MELUSINE = dict(
    scale=fur("#179B72"), scaleShade=fur("#117E5C"), scaleDark=fur("#0B5E44"), belly=fur("#E6EFC4"), fin=fur("#35C994"),
    skin=fur("#BCCDF2"), skinShade=fur("#9CB0E0"), hair=fur("#6B3FA8"), hairDark=fur("#4E2A82"), hairLight=fur("#8C5CC8"),
    wing=fur("#86306F"), wingDark=fur("#5E1F50"), bone=flat("#3C1838"), gold=flat("#FFC83A"), brow=flat("#2E1640"),
    maw=flat("#2A0E2A"), tooth=flat("#FFF4F0"), claw=flat("#2A1430"), glow=flat("#FF2EC8"), glowMaw=flat("#FF5ADC"),
)

# Carapace vert bronze à pointes ivoire, peau brun olive, tête de lion fauve à crinière brune ; dard vert acide (Neon)
TARASQUE = dict(
    shell=fur("#5E7A3A"), shellShade=fur("#4A6230"), shellDark=fur("#34461F"), rim=fur("#8A9A4E"), spike=fur("#F2E6C8"),
    skin=fur("#7A6A3E"), skinShade=fur("#62552F"), belly=fur("#B8A26A"), mane=fur("#8E4E1E"), maneLight=fur("#B86A2A"),
    face=fur("#DDA55A"), muzzle=fur("#F0CC8A"), nose=flat("#2A1A10"), maw=flat("#3A1210"), tooth=flat("#FFF4E0"),
    brow=flat("#3A2A14"), eye=flat("#FFB52E"), glow=flat("#9BFF2E"),
)


def bat_wing(m, side, root, wrist, tips, lean=14):
    # Aile de chauve-souris dans un plan dressé, penché en arrière : bras jusqu'au poignet, trois doigts, membrane
    # festonnée entre les doigts. Coordonnées du plan : x vers l'extérieur, z vers le haut, depuis `root`
    s = 1 if side == "L" else -1
    W, lr = f"Wing{side}", math.radians(lean)

    def place(x, z, out=0.0):
        return (root[0] + s * x, root[1] + z * math.sin(lr) + out, root[2] + z * math.cos(lr))

    # Contour : épaule, poignet, bouts des doigts, et entre eux le bord qui se creuse vers le poignet
    shape = [(0.2, 0.4), wrist]
    for a, b in zip(tips, tips[1:]):
        shape.append(a)
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        shape.append((mid[0] + (wrist[0] - mid[0]) * 0.32, mid[1] + (wrist[1] - mid[1]) * 0.32))
    shape += [tips[-1], (0.5, -1.6)]

    def inside(x, z):
        hit = False
        for (x0, z0), (x1, z1) in zip(shape, shape[1:] + shape[:1]):
            if (z0 > z) != (z1 > z) and x < (x1 - x0) * (z - z0) / (z1 - z0) + x0:
                hit = not hit
        return hit

    c = 0.45
    for j in range(-6, 10):
        z = (j + 0.5) * c
        run = None
        for i in range(0, 18):
            x = (i + 0.5) * c
            now = inside(x, z) and i < 17
            if run is not None and not now:
                long = (i - run) * c
                m.box(f"{W}__skin{j + 6}_{run}", size=(long + 0.04, 0.3, c + 0.04), at=place((run + i) / 2 * c, z), role="wing", rot=(-lean, 0, 0))
                run = None
            if now and run is None:
                run = i
    m.beam(f"{W}__arm", start=place(0, 0, 0.1), end=place(*wrist, 0.1), role="bone", width=0.62, depth=0.62, taper=0.75, chamfer=0.15)
    m.box(f"{W}__wrist", size=(0.7, 0.7, 0.7), at=place(*wrist, 0.1), role="bone", chamfer=0.18, rot=(-lean, 0, 0))
    m.beam(f"{W}__thumb", start=place(*wrist, 0.1), end=place(wrist[0] - 0.2, wrist[1] + 0.9, -0.3), role="claw", width=0.34, depth=0.34, taper=0.3)
    for k, tip in enumerate(tips):
        m.beam(f"{W}__finger{k}", start=place(*wrist, 0.1), end=place(*tip, 0.1), role="bone", width=0.38, depth=0.4, taper=0.55, chamfer=0.08)


def melusine():
    # Mélusine (Secret) : la fée-serpent des légendes du Poitou. Féroce : buste de femme en corset d'écailles émeraude,
    # longue queue de serpent émeraude enroulée au sol en deux tours, le bout qui traîne derrière (Tail1 à Tail3),
    # ailes de chauve-souris pourpres dans le dos, bras griffus levés. Cheveux violets en furie (Mane), nageoires aux
    # tempes, petit diadème d'or. Ses yeux luisent magenta sous des sourcils froncés (HeadGlowA) ; quand elle crie,
    # sa mâchoire s'ouvre sur une gorge magenta (Jaw, HeadGlowB)
    m = new("Melusine", **MELUSINE)
    # Dressée comme un cobra : la queue serpente au sol en S derrière elle, puis se redresse jusqu'à la taille
    ground = [((0.4, -0.9), 2.8), ((2.3, 0.6), 2.6), ((1.9, 2.7), 2.4), ((-0.4, 3.2), 2.25), ((-1.4, 3.7), 2.1)]
    for k in range(len(ground) - 1):
        (a0, w0), (a1, w1) = ground[k], ground[k + 1]
        p0, p1 = Vector((*a0, w0 / 2)), Vector((*a1, w1 / 2))
        m.beam(f"Body__coil{k}", start=tuple(p0.lerp(p1, -0.12)), end=tuple(p0.lerp(p1, 1.12)), role="scale", width=w0, depth=w0, taper=w1 / w0, chamfer=0.55)
        top = p0.lerp(p1, 0.5) + Vector((0, 0, w0 * 0.5))
        m.box(f"Body__spot{k}", size=(0.9, 0.9, 0.3), at=tuple(top), role="scaleDark", rot=(0, 0, 45 + math.degrees(math.atan2(p1.y - p0.y, p1.x - p0.x))))
        m.beam(f"Body__fin{k}", start=tuple(top + Vector((0, 0, -0.2)) + (p1 - p0).normalized() * 0.7), end=tuple(top + Vector((0, 0, 0.8)) + (p1 - p0).normalized() * 1.2), role="fin", width=0.3, depth=0.9, taper=0.3)
    m.beam("Body__bend", start=(0.4, -0.9, 1.0), end=(0, -1.1, 4.2), role="scale", width=2.9, depth=2.7, taper=0.97, chamfer=0.7)
    m.beam("Body__rise", start=(0, -1.1, 3.8), end=(0, -0.7, 7.4), role="scale", width=2.8, depth=2.6, taper=0.92, chamfer=0.7)
    for k, z in enumerate((3.9, 5.0, 6.1)):
        m.box(f"Body__belly{k}", size=(1.9 - k * 0.15, 0.4, 0.9), at=(0.05, -2.3 + k * 0.12, z), role="belly", chamfer=0.15)
    for k, z in enumerate((4.0, 5.2, 6.4)):
        m.beam(f"Body__spine{k}", start=(0, -0.1, z), end=(0, 1.0, z + 0.9), role="fin", width=0.3, depth=1.0, taper=0.3)
    # Le bout de la queue traîne derrière, nageoire au bout
    tail = [(-1.4, 3.7, 1.1), (-1.7, 6.6, 1.0), (-0.6, 9.0, 0.85), (0.7, 10.7, 0.75)]
    widths = (2.1, 1.75, 1.4, 0.9)
    for k in range(3):
        T = f"Tail{k + 1}"
        m.beam(f"{T}__seg", start=tail[k], end=tail[k + 1], role="scale" if k % 2 else "scaleShade", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=widths[k] * 0.3)
        mid = tuple((a + b) / 2 for a, b in zip(tail[k], tail[k + 1]))
        m.beam(f"{T}__fin", start=(mid[0], mid[1], mid[2] + widths[k] * 0.4), end=(mid[0], mid[1] + 0.8, mid[2] + widths[k] * 0.4 + 0.8), role="fin", width=0.28, depth=0.9, taper=0.3)
    for k, dx in enumerate((-0.8, 0.8)):
        m.beam(f"Tail3__tip{k}", start=tail[3], end=(tail[3][0] + 0.6 + dx, tail[3][1] + 1.6, 0.9 + abs(dx) * 0.5), role="fin", width=0.9, depth=0.3, taper=0.3)
    # Taille : une collerette de nageoires où la femme devient serpent, puis le corset d'écailles
    m.box("Torso__waist", size=(2.6, 2.0, 1.4), at=(0, -0.8, 7.6), role="scaleDark", chamfer=0.45)
    for k in range(6):
        a = 2 * math.pi * (k + 0.5) / 6
        m.beam(f"Torso__frill{k}", start=(0.9 * math.cos(a), -0.8 + 0.9 * math.sin(a), 7.3), end=(2.0 * math.cos(a), -0.8 + 1.8 * math.sin(a), 6.4), role="fin", width=1.1, depth=0.3, taper=0.35)
    m.box("Torso__chest", size=(3.4, 2.2, 2.6), at=(0, -0.8, 9.2), role="scaleDark", chamfer=0.6)
    m.box("Torso__scales", size=(1.6, 0.3, 1.6), at=(0, -1.95, 9.0), role="scale", chamfer=0.3, rot=(0, 45, 0))
    m.box("Torso__collar", size=(3.8, 1.8, 0.8), at=(0, -0.8, 10.45), role="skin", chamfer=0.35)
    m.box("Torso__trim", size=(3.5, 2.3, 0.25), at=(0, -0.8, 10.05), role="gold")
    m.beam("Torso__neck", start=(0, -0.8, 10.6), end=(0, -0.9, 11.6), role="skin", width=1.0, depth=1.0)
    # Tête : visage pâle, yeux magenta sous des sourcils froncés, nageoires aux tempes, diadème d'or
    m.box("Head__skull", size=(3.2, 3.0, 3.2), at=(0, -1.0, 13.1), role="skin", chamfer=0.7)
    m.box("Head__nose", size=(0.32, 0.3, 0.4), at=(0, -2.58, 12.6), role="skinShade")
    m.box("Head__mouth", size=(0.8, 0.3, 0.22), at=(0, -2.45, 12.1), role="maw")
    m.box("HeadGlowB__throat", size=(1.1, 1.4, 0.25), at=(0, -1.55, 11.68), role="glowMaw")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(1.15, 0.2, 0.72), at=(s * 0.72, -2.5, 13.05), role="brow", rot=(0, -s * 14, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.92, 0.25, 0.48), at=(s * 0.72, -2.56, 13.05), role="glow", rot=(0, -s * 14, 0))
        m.box(f"Head__brow{side}", size=(1.15, 0.35, 0.3), at=(s * 0.7, -2.58, 13.6), role="brow", rot=(0, -s * 24, 0))
        m.beam(f"Head__fang{side}", start=(s * 0.28, -2.45, 12.1), end=(s * 0.28, -2.5, 11.65), role="tooth", width=0.2, depth=0.2, taper=0.3)
        m.beam(f"Head__finA{side}", start=(s * 1.5, -1.0, 13.0), end=(s * 2.5, 0.2, 14.1), role="fin", width=0.25, depth=1.1, taper=0.3)
        m.beam(f"Head__finB{side}", start=(s * 1.5, -0.8, 12.6), end=(s * 2.4, 0.4, 12.8), role="scaleShade", width=0.25, depth=0.9, taper=0.3)
    for k, x in enumerate((-0.7, 0, 0.7)):
        m.beam(f"Head__crown{k}", start=(x, -2.4, 14.6), end=(x * 1.1, -2.45, 15.1 + (0.3 if x == 0 else 0)), role="gold", width=0.32, depth=0.2, taper=0.3)
    m.box("Head__band", size=(2.4, 0.2, 0.25), at=(0, -2.4, 14.55), role="gold")
    # Mâchoire : menton, petits crocs du bas
    m.box("Jaw__chin", size=(2.0, 1.9, 0.8), at=(0, -1.45, 11.6), role="skinShade", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Jaw__fang{side}", start=(s * 0.5, -2.3, 11.85), end=(s * 0.5, -2.32, 12.1), role="tooth", width=0.2, depth=0.2, taper=0.3)
    # Cheveux violets en furie : une calotte, des mèches qui tombent dans le dos et d'autres qui se dressent
    m.box("Mane__cap", size=(3.6, 3.4, 1.0), at=(0, -0.8, 14.9), role="hair", chamfer=0.4)
    m.beam("Mane__back", start=(0, 0.2, 14.6), end=(0, 1.7, 9.6), role="hair", width=3.4, depth=1.4, taper=0.75, chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Mane__lock{side}", size=(0.6, 2.4, 2.6), at=(s * 1.75, -0.6, 13.4), role="hair", chamfer=0.25)
        m.beam(f"Mane__front{side}", start=(s * 1.7, -2.0, 13.6), end=(s * 1.9, -2.0, 9.6), role="hair", width=0.9, depth=0.8, taper=0.45, chamfer=0.2)
        m.box(f"Mane__fringe{side}", size=(1.4, 0.5, 0.7), at=(s * 0.85, -2.45, 14.55), role="hairDark", chamfer=0.15, rot=(0, s * 12, 0))
        m.beam(f"Mane__flow{side}", start=(s * 1.0, 0.6, 13.6), end=(s * 2.6, 2.6, 10.4), role="hairDark", width=1.0, depth=0.8, taper=0.35, chamfer=0.2)
        m.beam(f"Mane__fall{side}", start=(s * 0.6, 1.0, 12.2), end=(s * 1.4, 2.8, 8.6), role="hair", width=1.1, depth=0.8, taper=0.35, chamfer=0.2)
        m.beam(f"Mane__rise{side}", start=(s * 1.0, 0.0, 15.1), end=(s * 2.3, 1.5, 15.9), role="hairLight", width=0.9, depth=0.7, taper=0.3, chamfer=0.15)
    m.beam("Mane__tip", start=(0, 1.3, 12.0), end=(0, 3.0, 8.2), role="hairLight", width=1.0, depth=0.8, taper=0.35, chamfer=0.2)
    m.beam("Mane__crest", start=(0, -0.2, 15.3), end=(0, 1.2, 16.2), role="hairLight", width=1.0, depth=0.7, taper=0.3, chamfer=0.15)
    # Bras griffus levés vers l'avant, brassards d'écailles
    for side, s in (("L", 1), ("R", -1)):
        A = f"Arm{side}"
        m.box(f"{A}__pad", size=(1.1, 1.3, 0.8), at=(s * 1.75, -0.8, 10.3), role="scale", chamfer=0.3)
        m.beam(f"{A}__upper", start=(s * 1.8, -0.8, 10.0), end=(s * 2.4, -1.2, 8.2), role="skin", width=0.8, depth=0.8, taper=0.85, chamfer=0.15)
        m.beam(f"{A}__fore", start=(s * 2.4, -1.2, 8.3), end=(s * 2.3, -2.8, 8.9), role="skin", width=0.7, depth=0.7, taper=0.9, chamfer=0.12)
        m.beam(f"{A}__bracer", start=(s * 2.38, -1.6, 8.45), end=(s * 2.33, -2.45, 8.78), role="scale", width=0.86, depth=0.86, chamfer=0.15)
        m.box(f"{A}__hand", size=(0.8, 0.7, 0.8), at=(s * 2.3, -3.0, 9.0), role="skinShade", chamfer=0.15)
        for j in range(3):
            x = s * 2.3 + (j - 1) * 0.26
            m.beam(f"{A}__claw{j}", start=(x, -3.3, 9.25), end=(x, -3.95, 8.8), role="claw", width=0.18, depth=0.18, taper=0.3)
        bat_wing(m, side, (s * 0.9, 0.3, 9.6), (2.8, 3.0), [(6.0, 3.8), (6.8, 0.8), (4.8, -2.0)])
    return m


def tarasque():
    # Tarasque (Divin) : le monstre de Tarascon, roi du Château. Énorme carapace vert bronze hérissée de pointes ivoire,
    # tête de lion à crinière brune, six pattes trapues griffues (LegFL à LegBR), longue queue écailleuse relevée en
    # crochet (Tail1, Tail2) terminée par un dard qui luit vert acide (TailTipGlowA). Mâchoire à crocs (Jaw)
    m = new("Tarasque", **TARASQUE)
    # Carapace en dôme à gradins, bord clair, ventre dessous
    m.box("Body__belly", size=(6.0, 8.6, 2.4), at=(0, 1.0, 3.9), role="belly", chamfer=0.8)
    m.box("Body__rim", size=(8.0, 9.8, 1.0), at=(0, 1.0, 5.3), role="rim", chamfer=0.4)
    m.box("Body__shell0", size=(7.4, 9.2, 1.8), at=(0, 1.0, 6.6), role="shell", chamfer=0.6)
    m.box("Body__shell1", size=(6.2, 7.8, 1.6), at=(0, 1.0, 8.1), role="shellShade", chamfer=0.6)
    m.box("Body__shell2", size=(4.4, 5.8, 1.2), at=(0, 1.0, 9.3), role="shell", chamfer=0.5)
    # Plaques plus sombres sur les flancs, pointes ivoire en rangées
    for k, y in enumerate((-2.2, 1.0, 4.2)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__plate{side}{k}", size=(0.4, 2.4, 1.2), at=(s * 3.62, y, 6.6), role="shellDark", chamfer=0.2)
            m.beam(f"Body__spikeS{side}{k}", start=(s * 3.4, y, 7.2), end=(s * 4.7, y, 8.4), role="spike", width=0.9, depth=0.9, taper=0.2, chamfer=0.1)
            m.beam(f"Body__spikeU{side}{k}", start=(s * 2.4, y + 0.6, 8.6), end=(s * 3.0, y + 0.9, 10.0), role="spike", width=0.8, depth=0.8, taper=0.2, chamfer=0.1)
    for k, y in enumerate((-1.4, 1.0, 3.4)):
        m.beam(f"Body__spikeTop{k}", start=(0, y, 9.6), end=(0, y + 0.7, 11.4), role="spike", width=1.0, depth=1.0, taper=0.2, chamfer=0.1)
    # Encolure courte, poitrail
    m.beam("Body__neck", start=(0, -3.2, 5.6), end=(0, -5.0, 6.0), role="skin", width=3.6, depth=3.2, chamfer=0.9)
    # Six pattes trapues, griffes ivoire
    for row, y in (("F", -2.6), ("M", 1.0), ("B", 4.4)):
        for side, s in (("L", 1), ("R", -1)):
            L = f"Leg{row}{side}"
            m.beam(f"{L}__thigh", start=(s * 3.2, y, 5.0), end=(s * 3.6, y, 0.9), role="skin", width=2.0, depth=2.3, taper=0.95, chamfer=0.5)
            m.box(f"{L}__knee", size=(1.6, 2.0, 0.9), at=(s * 3.9, y, 3.7), role="shellDark", chamfer=0.3)
            m.box(f"{L}__foot", size=(2.4, 2.7, 1.0), at=(s * 3.6, y - 0.2, 0.5), role="skinShade", chamfer=0.3)
            for j in range(3):
                x = s * 3.6 + (j - 1) * 0.7
                m.beam(f"{L}__claw{j}", start=(x, y - 1.3, 0.7), end=(x, y - 2.1, 0.08), role="spike", width=0.45, depth=0.45, taper=0.3)
    # Tête de lion : crinière brune ébouriffée tout autour, face fauve, sourcils froncés, yeux ambre
    hy, hz = -6.4, 6.6
    m.box("Head__mane", size=(5.6, 3.4, 5.4), at=(0, hy + 0.9, hz + 0.2), role="mane", chamfer=1.4)
    for k in range(10):
        a = 2 * math.pi * k / 10 + 0.31
        x, z = math.cos(a), math.sin(a)
        m.beam(f"Head__tuft{k}", start=(x * 2.2, hy + 0.1, hz + 0.2 + z * 2.0), end=(x * 3.9, hy + 0.9, hz + 0.2 + z * 3.6), role="maneLight" if k % 2 else "mane", width=1.4, depth=1.4, taper=0.3, chamfer=0.3)
    m.box("Head__face", size=(3.4, 2.2, 3.4), at=(0, hy - 1.0, hz), role="face", chamfer=0.8)
    m.box("Head__muzzle", size=(2.6, 1.5, 1.6), at=(0, hy - 2.4, hz - 0.8), role="muzzle", chamfer=0.45)
    m.box("Head__nose", size=(1.3, 0.6, 0.7), at=(0, hy - 3.15, hz - 0.2), role="nose", chamfer=0.2)
    m.box("Head__mouth", size=(2.2, 0.3, 0.3), at=(0, hy - 3.1, hz - 1.4), role="maw")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(0.85, 0.3, 0.55), at=(s * 0.85, hy - 2.12, hz + 0.75), role="eye", rot=(0, -s * 12, 0))
        m.box(f"Head__pupil{side}", size=(0.22, 0.32, 0.5), at=(s * 0.8, hy - 2.16, hz + 0.75), role="ink")
        m.box(f"Head__brow{side}", size=(1.4, 0.5, 0.45), at=(s * 0.85, hy - 2.15, hz + 1.3), role="brow", chamfer=0.1, rot=(0, -s * 24, 0))
        m.beam(f"Head__fang{side}", start=(s * 0.8, hy - 3.0, hz - 1.4), end=(s * 0.8, hy - 3.05, hz - 2.3), role="tooth", width=0.38, depth=0.38, taper=0.3)
        m.box(f"Head__ear{side}", size=(0.9, 0.6, 0.9), at=(s * 1.6, hy - 0.2, hz + 2.1), role="face", chamfer=0.3)
    # Mâchoire : menton fauve, crocs qui remontent
    m.box("Jaw__chin", size=(2.3, 1.8, 0.9), at=(0, hy - 2.1, hz - 2.0), role="face", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Jaw__fang{side}", start=(s * 0.55, hy - 2.85, hz - 1.7), end=(s * 0.55, hy - 2.9, hz - 1.1), role="tooth", width=0.32, depth=0.32, taper=0.3)
    # Queue écailleuse relevée en crochet, plaques à pointes, dard vert acide
    pts = [(0, 5.6, 5.0), (0, 8.0, 4.2), (0, 9.5, 6.2), (0, 9.4, 8.6)]
    widths = (2.6, 2.0, 1.5, 1.0)
    for k in range(3):
        T = ("Tail1", "Tail2", "TailTip")[k]
        m.beam(f"{T}__seg", start=pts[k], end=pts[k + 1], role="skin" if k % 2 else "skinShade", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=widths[k] * 0.3)
        mid = Vector(pts[k]).lerp(Vector(pts[k + 1]), 0.5)
        d = (Vector(pts[k + 1]) - Vector(pts[k])).normalized()
        up = Vector((0, -d.z, d.y))
        m.box(f"{T}__plate", size=(widths[k] * 0.8, 1.4, 0.5), at=tuple(mid + up * widths[k] * 0.45), role="shellDark", chamfer=0.15)
        m.beam(f"{T}__spike", start=tuple(mid + up * widths[k] * 0.5), end=tuple(mid + up * (widths[k] * 0.5 + 0.9)), role="spike", width=0.5, depth=0.5, taper=0.2)
    m.beam("TailTipGlowA__sting", start=(0, 9.4, 8.4), end=(0, 8.3, 10.4), role="glow", width=0.8, depth=0.8, taper=0.15)
    return m


# Yeux ambre de la Tarasque gardés sous les mutations
KEEP["Tarasque"] = lambda c: (c[..., 0] > 0.95) & (c[..., 1] > 0.62) & (c[..., 1] < 0.8) & (c[..., 2] < 0.3)  # noqa: F821

BUILDERS = {
    "Mimic": mimic,
    "Yale": yale,
    "Amphisbaena": amphisbaena,
    "Gargoyle": gargoyle,
    "Unicorn": unicorn,
    "Gevaudan": gevaudan,
    "Melusine": melusine,
    "Tarasque": tarasque,
}

PIVOTS = {
    "Mimic": {
        "Body": (0, 0, 2.9),
        "Head": (0, 2.75, 6.2),
        "Tongue": (1.15, -1.5, 4.78),
        "Coin1": (-0.4, -0.8, 3.95),
        "Coin2": (0.5, -0.8, 3.95),
        "Coin3": (-1.4, -0.8, 3.95),
        "LegFL": (2.45, -1.7, 1.3),
        "LegFR": (-2.45, -1.7, 1.3),
        "LegBL": (2.45, 1.7, 1.3),
        "LegBR": (-2.45, 1.7, 1.3),
    },
    "Yale": {
        "Body": (0, 0.6, 4.6),
        "Head": (0, -3.2, 8.4),
        "HornL": (0.85, -4.5, 11.4),
        "HornR": (-0.85, -4.5, 11.4),
        "EarL": (1.7, -3.9, 10.7),
        "EarR": (-1.7, -3.9, 10.7),
        "Tail": (0, 3.9, 6.6),
        "LegFL": (1.5, -1.7, 4.2),
        "LegFR": (-1.5, -1.7, 4.2),
        "LegBL": (1.5, 2.9, 4.2),
        "LegBR": (-1.5, 2.9, 4.2),
    },
    "Amphisbaena": {
        "Body": (0, 0, 1.36),
        "Neck": (-1.9, -1.7, 1.36),
        "Head": (0, -4.6, 3.7),
        "Tongue": (0, -6.45, 4.1),
        "NeckB": (1.9, 1.7, 1.36),
        "HeadB": (0, 4.6, 3.5),
        "TongueB": (0, 6.45, 3.9),
    },
    "Gargoyle": {
        "Ledge": (0, 0, 0),
        "Body": (0, 0.5, 2.4),
        "Head": (0, -0.4, 6.0),
        "EarL": (1.85, -0.7, 8.2),
        "EarR": (-1.85, -0.7, 8.2),
        "WingL": (1.4, 1.6, 5.4),
        "WingR": (-1.4, 1.6, 5.4),
        "Tail": (0, 1.9, 2.2),
        "LegFL": (1.55, -0.4, 5.1),
        "LegFR": (-1.55, -0.4, 5.1),
        "LegBL": (1.95, 0.6, 2.6),
        "LegBR": (-1.95, 0.6, 2.6),
    },
    "Unicorn": {
        "Body": (0, 0.5, 4.6),
        "Head": (0, -2.2, 9.4),
        "EarL": (1.3, -3.0, 12.6),
        "EarR": (-1.3, -3.0, 12.6),
        "Tail": (0, 3.2, 7.6),
        "LegFL": (1.35, -1.25, 4.9),
        "LegFR": (-1.35, -1.25, 4.9),
        "LegBL": (1.35, 2.3, 4.9),
        "LegBR": (-1.35, 2.3, 4.9),
    },
    "Gevaudan": {
        "Body": (0, 0, 6.0),
        "Head": (0, -6.0, 9.4),
        "Jaw": (0, -8.2, 7.6),
        "EarL": (1.3, -6.8, 10.4),
        "EarR": (-1.3, -6.8, 10.4),
        "Tail": (0, 5.0, 7.0),
        "LegFL": (2.3, -2.4, 8.8),
        "LegFR": (-2.3, -2.4, 8.8),
        "LegBL": (2.0, 3.6, 6.4),
        "LegBR": (-2.0, 3.6, 6.4),
    },
    "Melusine": {
        "Body": (0, 0.5, 3.0),
        "Tail1": (-1.4, 3.7, 1.1),
        "Tail2": (-1.7, 6.6, 1.0),
        "Tail3": (-0.6, 9.0, 0.85),
        "Torso": (0, -0.7, 7.2),
        "Head": (0, -0.9, 11.5),
        "Jaw": (0, -0.5, 12.0),
        "Mane": (0, 0.2, 14.3),
        "ArmL": (1.75, -0.8, 10.1),
        "ArmR": (-1.75, -0.8, 10.1),
        "WingL": (0.9, 0.3, 9.6),
        "WingR": (-0.9, 0.3, 9.6),
    },
    "Tarasque": {
        "Body": (0, 1.0, 5.0),
        "Head": (0, -5.0, 6.0),
        "Jaw": (0, -7.0, 5.2),
        "Tail1": (0, 5.6, 5.0),
        "Tail2": (0, 8.0, 4.2),
        "TailTip": (0, 9.5, 6.2),
        "LegFL": (3.2, -2.6, 4.8),
        "LegFR": (-3.2, -2.6, 4.8),
        "LegML": (3.2, 1.0, 4.8),
        "LegMR": (-3.2, 1.0, 4.8),
        "LegBL": (3.2, 4.4, 4.8),
        "LegBR": (-3.2, 4.4, 4.8),
    },
}

PARENTS = {
    "Mimic": {"Head": "Body", "Tongue": "Body", "Coin1": "Body", "Coin2": "Body", "Coin3": "Body"},
    "Yale": {"HornL": "Head", "HornR": "Head", "EarL": "Head", "EarR": "Head"},
    "Amphisbaena": {"Head": "Neck", "Tongue": "Head", "HeadB": "NeckB", "TongueB": "HeadB"},
    "Gargoyle": {"EarL": "Head", "EarR": "Head"},
    "Unicorn": {"EarL": "Head", "EarR": "Head"},
    "Gevaudan": {"EarL": "Head", "EarR": "Head", "Jaw": "Head"},
    "Melusine": {"Tail2": "Tail1", "Tail3": "Tail2", "Head": "Torso", "Jaw": "Head", "Mane": "Head", "ArmL": "Torso", "ArmR": "Torso", "WingL": "Torso", "WingR": "Torso"},
    "Tarasque": {"Jaw": "Head", "Tail2": "Tail1", "TailTip": "Tail2"},
}
