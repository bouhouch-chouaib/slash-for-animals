import math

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


BUILDERS = {
    "Mimic": mimic,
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
}

PARENTS = {
    "Mimic": {"Head": "Body", "Tongue": "Body", "Coin1": "Body", "Coin2": "Body", "Coin3": "Body"},
}
