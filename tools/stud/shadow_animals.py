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

GHOST = dict(
    sheet=fur("#EBE9F6"), sheetShade=fur("#DCD8EE"), hole=flat("#120E1E"), shine=flat("#6FFFF0"), patch=fur("#7A4FC0"),
    stitch=flat("#3A2A60"), wood=fur("#C9925A"), woodDark=fur("#8E5F34"), metal=fur("#4A4560"),
    metalDark=fur("#2E2A40"), glow=flat("#4FF2E0"),
)

# Drap du fantôme : (bas, hauteur, rayon bas, rayon haut), du bas qui s'évase au dôme
GHOST_SHEET = [(1.1, 0.5, 3.5, 3.4), (1.6, 0.6, 3.4, 3.15), (2.2, 1.8, 3.15, 3.3), (4.0, 1.8, 3.3, 3.2),
               (5.8, 1.0, 3.2, 2.95), (6.8, 0.9, 2.95, 2.45), (7.7, 0.7, 2.45, 1.7), (8.4, 0.4, 1.7, 0.8)]

# Sous les mutations, le reflet cyan des yeux du fantôme reste cyan (le drap, lui, est un peu moins blanc que le blanc
# gardé par `variants`, pour changer de couleur)
KEEP["SheetGhost"] = lambda c: (c[..., 0] < 0.6) & (c[..., 1] > 0.85) & (c[..., 2] > 0.8)  # noqa: F821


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


def sheet_ghost():
    # Fantôme en drap (Exotique) : farceur qui fait « Bouh ! ». Un drap blanc tout rond et dodu, arrondi en haut,
    # le bas qui s'évase en huit pointes qui flottent ; deux trous noirs pour les yeux, chacun avec un reflet cyan,
    # petite bouche ronde. Un drap volé sur un fil à linge : une pièce violette cousue sur le flanc et une pince à
    # linge en bois coincée sur le haut. Deux petits bras-plis ; le droit tient une lanterne. Éléments fantastiques :
    # le bout des pointes s'efface en lueur cyan (BodyGlowA) et la flamme cyan de la lanterne (ArmRGlowA)
    m = new("SheetGhost", **GHOST)
    # Le drap : couches octogonales (une face devant), le bas qui s'évase, le haut qui se ferme en dôme
    for i, (z0, h, r0, r1) in enumerate(GHOST_SHEET):
        m.prism(f"Body__layer{i}", radius=r0, height=h, at=(0, 0, z0 + h / 2), role="sheetShade" if i < 2 else "sheet", sides=8, turn=0, taper=r1 / r0)
    # Huit pointes qui flottent sous le drap, une par face, le bout qui s'efface en lueur cyan
    for k in range(8):
        a = math.radians(k * 45)
        cx, cy = math.cos(a), math.sin(a)
        m.beam(f"Body__point{k}", start=(cx * 2.75, cy * 2.75, 1.6), end=(cx * 3.0, cy * 3.0, 0.62), role="sheetShade", width=2.4, depth=0.9, taper=0.35, chamfer=0.3)
        m.box(f"BodyGlowA__tip{k}", size=(0.7, 0.45, 0.6), at=(cx * 3.03, cy * 3.03, 0.31), role="glow", chamfer=0.2, rot=(0, 0, k * 45 + 90))
    # Yeux : deux trous noirs, un reflet cyan dans chacun ; petite bouche ronde
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__eye{side}", size=(0.6, 0.25, 1.2), at=(s * 0.65, -2.97, 5.6), role="hole", chamfer=0.1)
        m.box(f"Body__eyeW{side}", size=(0.9, 0.25, 0.85), at=(s * 0.65, -2.97, 5.6), role="hole", chamfer=0.1)
        m.box(f"Body__shine{side}", size=(0.28, 0.12, 0.28), at=(s * 0.65 + 0.15, -3.08, 5.9), role="shine")
    m.box("Body__mouth", size=(0.5, 0.25, 0.55), at=(0, -3.05, 4.5), role="hole", chamfer=0.18)
    # Plis du drap sur le devant
    for k, x in enumerate((-0.95, 1.0)):
        m.box(f"Body__fold{k}", size=(0.28, 0.2, 1.5), at=(x, -2.94, 2.95), role="sheetShade", chamfer=0.08)
    # Pièce violette cousue sur le flanc gauche, points de couture aux coins
    m.box("Body__patch", size=(0.24, 1.3, 1.3), at=(3.03, 0.45, 3.6), role="patch", chamfer=0.06)
    for k, (y, z) in enumerate(((-0.1, 4.15), (1.0, 4.15), (-0.1, 3.05), (1.0, 3.05))):
        m.box(f"Body__stitch{k}", size=(0.12, 0.38, 0.12), at=(3.1, y, z), role="stitch", rot=(45, 0, 0))
    # Pince à linge en bois coincée sur le haut du dôme
    m.box("Body__pinA", size=(0.44, 0.55, 1.4), at=(-0.2, 0, 9.48), role="wood", chamfer=0.1)
    m.box("Body__pinB", size=(0.44, 0.55, 1.4), at=(0.2, 0, 9.48), role="wood", chamfer=0.1)
    m.box("Body__pinSpring", size=(1.0, 0.65, 0.3), at=(0, 0, 9.4), role="metal", chamfer=0.05)
    m.box("Body__pinTip", size=(0.9, 0.5, 0.6), at=(0, 0, 8.7), role="woodDark", chamfer=0.08)
    # Deux petits bras-plis qui dépassent des flancs ; le droit tient la lanterne
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__fold", start=(s * 2.95, -0.3, 5.0), end=(s * 4.05, -0.5, 3.6), role="sheet", width=1.25, depth=1.05, taper=0.55, chamfer=0.35)
    lx, ly = -4.05, -0.5
    m.beam("ArmR__bail", start=(lx, ly, 3.8), end=(lx, ly, 3.25), role="metalDark", width=0.14, depth=0.14)
    m.box("ArmR__cap", size=(0.95, 0.95, 0.3), at=(lx, ly, 3.13), role="metal", chamfer=0.1)
    m.box("ArmR__roof", size=(0.55, 0.55, 0.25), at=(lx, ly, 3.41), role="metalDark", chamfer=0.08)
    for k, (dx, dy) in enumerate(((0.38, 0.38), (-0.38, 0.38), (0.38, -0.38), (-0.38, -0.38))):
        m.box(f"ArmR__post{k}", size=(0.14, 0.14, 0.95), at=(lx + dx, ly + dy, 2.53), role="metalDark")
    m.box("ArmRGlowA__flame", size=(0.62, 0.62, 0.9), at=(lx, ly, 2.53), role="glow", chamfer=0.18)
    m.box("ArmR__base", size=(1.0, 1.0, 0.28), at=(lx, ly, 1.95), role="metal", chamfer=0.1)
    return m


BUILDERS = {
    "LittleSkeleton": little_skeleton,
    "SheetGhost": sheet_ghost,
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
    "SheetGhost": {
        "Body": (0, 0, 2.0),
        "ArmL": (2.95, -0.3, 5.0),
        "ArmR": (-2.95, -0.3, 5.0),
    },
}

# Pièce tenue par une autre (sinon par le corps)
PARENTS = {
    "LittleSkeleton": {"Jaw": "Head", "ArmL": "Body", "ArmR": "Body"},
    "SheetGhost": {"ArmL": "Body", "ArmR": "Body"},
}
