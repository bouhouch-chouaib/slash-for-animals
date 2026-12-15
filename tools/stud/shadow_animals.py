import math

# Pets du Royaume d'ombre (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par shadow_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans shadow_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Zone de morts-vivants et de créatures (demande d'Alexandre du 15 déc.) : surtout des humanoïdes chibi, mignons et
# rigolos, jamais gores. Le décor est violet sombre, avec des lumières cyan.

SKELETON = dict(
    bone=fur("#FFF7E4"), boneShade=fur("#EADFC4"), socket=flat("#1E1630"), cape=fur("#6A3FA0"),
    capeDark=fur("#4A2A78"), metal=fur("#4A4560"), metalDark=fur("#2E2A40"), glow=flat("#4FF2E0"),
)


def little_skeleton():
    # Petit squelette (Mythique) : chibi farceur et maladroit, énorme crâne tout rond, petit corps en os bien ronds
    # (cage thoracique, colonne, bassin), mains à trois doigts. Grand sourire de dents carrées ; sa mâchoire (Jaw) se
    # décroche quand il rit. Petite cape violette aux bords en lambeaux sur les épaules ; il tient une lanterne dans
    # la main droite. Élément fantastique : yeux cyan qui brillent au fond des orbites (HeadGlowA) et flamme cyan de
    # la lanterne (ArmRGlowA)
    m = new("LittleSkeleton", **SKELETON)
    # Bassin, colonne, cage thoracique (côtes en U autour de la colonne, sternum devant)
    m.box("Body__pelvis", size=(2.5, 1.5, 0.95), at=(0, 0, 3.6), role="bone", chamfer=0.42)
    m.beam("Body__spine", start=(0, 0.45, 3.8), end=(0, 0.45, 7.3), role="boneShade", width=0.55, depth=0.55, chamfer=0.2)
    for k, z in enumerate((4.4, 4.95, 5.5, 6.05, 6.6)):
        m.box(f"Body__vertebra{k}", size=(0.75, 0.7, 0.3), at=(0, 0.5, z), role="bone", chamfer=0.12)
    m.box("Body__sternum", size=(0.5, 0.35, 1.9), at=(0, -0.78, 5.45), role="bone", chamfer=0.16)
    for k, (z, hw) in enumerate(((6.05, 1.3), (5.45, 1.25), (4.85, 1.1))):
        for side, s in (("L", 1), ("R", -1)):
            m.beam(f"Body__rib{k}{side}a", start=(0, 0.4, z + 0.05), end=(s * hw, 0, z - 0.05), role="bone", width=0.34, depth=0.34, chamfer=0.13)
            m.beam(f"Body__rib{k}{side}b", start=(s * hw, 0, z - 0.05), end=(s * 0.28, -0.78, z - 0.2), role="bone", width=0.34, depth=0.34, chamfer=0.13)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__clavicle{side}", start=(s * 0.2, -0.25, 6.6), end=(s * 1.45, 0, 6.6), role="bone", width=0.34, depth=0.34, chamfer=0.13)
        m.box(f"Body__hip{side}", size=(0.75, 0.75, 0.75), at=(s * 0.78, 0, 3.4), role="boneShade", chamfer=0.3)
    # Petite cape violette : col sur les épaules, fermoir devant, pan dans le dos aux bords en lambeaux
    m.box("Body__collar", size=(3.5, 1.9, 0.5), at=(0, 0.35, 6.95), role="capeDark", chamfer=0.2)
    m.box("Body__clasp", size=(0.55, 0.3, 0.55), at=(0, -0.62, 6.85), role="metal", chamfer=0.12, rot=(0, 45, 0))
    m.box("Body__capeBack", size=(3.7, 0.3, 3.1), at=(0, 1.15, 5.35), role="cape", chamfer=0.1, rot=(-6, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__capeSide{side}", size=(0.3, 1.3, 2.7), at=(s * 1.75, 0.6, 5.55), role="cape", chamfer=0.1)
    for k, (x, drop) in enumerate(((-1.45, 0.55), (-0.75, 1.0), (0, 0.65), (0.75, 1.05), (1.45, 0.5))):
        m.box(f"Body__tatter{k}", size=(0.65, 0.3, drop), at=(x, 1.3, 3.85 - drop / 2 + 0.05), role="capeDark" if k % 2 else "cape", chamfer=0.08)
    # Énorme crâne rond (Head) : pommettes, grandes orbites sombres où brillent deux yeux cyan, nez en cœur renversé,
    # rangée de dents carrées
    m.box("Head__skull", size=(5.4, 4.6, 4.5), at=(0, 0.1, 9.95), role="bone", chamfer=2.05)
    m.box("Head__dome", size=(4.6, 4.0, 4.9), at=(0, 0.1, 10.05), role="bone", chamfer=1.9)
    m.box("Head__cheeks", size=(4.0, 1.2, 1.5), at=(0, -1.6, 8.75), role="bone", chamfer=0.6)
    m.box("Head__neck", size=(0.8, 0.8, 0.6), at=(0, 0.45, 7.55), role="boneShade", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        # Orbites rondes : un carré et un losange superposés font un octogone
        m.box(f"Head__socket{side}", size=(1.5, 0.3, 1.5), at=(s * 1.1, -2.12, 10.0), role="socket", chamfer=0.12)
        m.box(f"Head__socket{side}2", size=(1.55, 0.3, 1.55), at=(s * 1.1, -2.12, 10.0), role="socket", chamfer=0.12, rot=(0, 45, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.62, 0.3, 0.62), at=(s * 1.1, -2.22, 9.92), role="glow", chamfer=0.1)
        m.box(f"HeadGlowA__eye{side}2", size=(0.62, 0.3, 0.62), at=(s * 1.1, -2.22, 9.92), role="glow", chamfer=0.1, rot=(0, 45, 0))
        m.box(f"Head__shine{side}", size=(0.22, 0.12, 0.22), at=(s * 1.1 + 0.2, -2.34, 10.12), role="white")
    m.box("Head__nose", size=(0.5, 0.25, 0.5), at=(0, -2.32, 9.05), role="socket", chamfer=0.1, rot=(0, 45, 0))
    m.box("Head__crack", size=(0.14, 0.15, 0.85), at=(-1.6, -1.9, 11.35), role="boneShade", rot=(0, 20, 0))
    for k in range(4):
        m.box(f"Head__tooth{k}", size=(0.5, 0.25, 0.48), at=(-0.81 + k * 0.54, -2.28, 8.28), role="white", chamfer=0.08)
    # Mâchoire (Jaw), tenue par le crâne : elle se décroche quand il rit ; dents du bas
    m.box("Jaw__main", size=(3.3, 1.6, 0.8), at=(0, -1.35, 7.68), role="bone", chamfer=0.32)
    for k in range(4):
        m.box(f"Jaw__tooth{k}", size=(0.5, 0.25, 0.42), at=(-0.81 + k * 0.54, -2.2, 7.95), role="white", chamfer=0.08)
    # Bras en os : épaule, humérus, coude, radius, main à trois doigts. Le gauche pend, le droit tient la lanterne
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__shoulder", size=(0.8, 0.8, 0.8), at=(s * 1.55, 0, 6.55), role="boneShade", chamfer=0.32)
        if side == "L":
            elbow, wrist = (1.95, -0.15, 5.1), (2.05, -0.55, 3.95)
            m.beam(f"{arm}__upper", start=(1.55, 0, 6.5), end=elbow, role="bone", width=0.42, depth=0.42, chamfer=0.16)
            m.box(f"{arm}__elbow", size=(0.6, 0.6, 0.6), at=elbow, role="boneShade", chamfer=0.24)
            m.beam(f"{arm}__lower", start=elbow, end=wrist, role="bone", width=0.38, depth=0.38, chamfer=0.14)
            m.box(f"{arm}__palm", size=(0.75, 0.4, 0.65), at=(2.05, -0.6, 3.65), role="bone", chamfer=0.14)
            for f, dx in enumerate((-0.24, 0, 0.24)):
                m.beam(f"{arm}__finger{f}", start=(2.05 + dx, -0.6, 3.4), end=(2.05 + dx * 1.3, -0.72, 2.85), role="bone", width=0.18, depth=0.18, chamfer=0.06)
        else:
            elbow, wrist = (-1.95, -0.55, 5.35), (-2.0, -1.65, 5.05)
            m.beam(f"{arm}__upper", start=(-1.55, 0, 6.5), end=elbow, role="bone", width=0.42, depth=0.42, chamfer=0.16)
            m.box(f"{arm}__elbow", size=(0.6, 0.6, 0.6), at=elbow, role="boneShade", chamfer=0.24)
            m.beam(f"{arm}__lower", start=elbow, end=wrist, role="bone", width=0.38, depth=0.38, chamfer=0.14)
            m.box(f"{arm}__fist", size=(0.7, 0.7, 0.6), at=(-2.0, -1.95, 5.0), role="bone", chamfer=0.2)
    # Lanterne pendue au poing droit : anse, chapeau, montants, flamme cyan, socle
    lx, ly = -2.0, -1.95
    m.beam("ArmR__bail", start=(lx, ly, 4.75), end=(lx, ly, 4.45), role="metalDark", width=0.14, depth=0.14)
    m.box("ArmR__cap", size=(0.95, 0.95, 0.3), at=(lx, ly, 4.3), role="metal", chamfer=0.1)
    m.box("ArmR__roof", size=(0.55, 0.55, 0.25), at=(lx, ly, 4.55), role="metalDark", chamfer=0.08)
    for k, (dx, dy) in enumerate(((0.38, 0.38), (-0.38, 0.38), (0.38, -0.38), (-0.38, -0.38))):
        m.box(f"ArmR__post{k}", size=(0.14, 0.14, 0.95), at=(lx + dx, ly + dy, 3.7), role="metalDark")
    m.box("ArmRGlowA__flame", size=(0.62, 0.62, 0.9), at=(lx, ly, 3.7), role="glow", chamfer=0.18)
    m.box("ArmR__base", size=(1.0, 1.0, 0.28), at=(lx, ly, 3.12), role="metal", chamfer=0.1)
    # Jambes en os : fémur, genou, tibia, pied en dalle arrondie
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.beam(f"{leg}__femur", start=(s * 0.8, 0, 3.3), end=(s * 0.85, 0, 2.0), role="bone", width=0.48, depth=0.48, chamfer=0.18)
        m.box(f"{leg}__knee", size=(0.7, 0.7, 0.65), at=(s * 0.85, -0.05, 2.0), role="boneShade", chamfer=0.27)
        m.beam(f"{leg}__tibia", start=(s * 0.85, 0, 2.0), end=(s * 0.88, 0, 0.5), role="bone", width=0.44, depth=0.44, chamfer=0.16)
        m.box(f"{leg}__foot", size=(0.95, 1.6, 0.5), at=(s * 0.9, -0.35, 0.25), role="bone", chamfer=0.2)
    return m


BUILDERS = {
    "LittleSkeleton": little_skeleton,
}

PIVOTS = {
    "LittleSkeleton": {
        "Body": (0, 0, 3.6),
        "Head": (0, 0.2, 7.3),
        "Jaw": (0, -0.3, 8.0),
        "ArmL": (1.55, 0, 6.55),
        "ArmR": (-1.55, 0, 6.55),
        "LegBL": (0.8, 0, 3.4),
        "LegBR": (-0.8, 0, 3.4),
    },
}

# Pièce tenue par une autre (sinon par le corps)
PARENTS = {
    "LittleSkeleton": {"Jaw": "Head", "ArmL": "Body", "ArmR": "Body"},
}
