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

ZOMBIE = dict(
    skin=fur("#A8D98A"), skinShade=fur("#8CC071"), stitch=flat("#3B2A4A"), hair=fur("#2A2338"), bandage=fur("#F2EAD8"),
    bandageShade=fur("#D9CDB4"), overall=fur("#5B86C9"), overallDark=fur("#40669F"), patch=fur("#E8B04A"),
    shirtA=fur("#F3E9D2"), shirtB=fur("#C2504A"), brass=flat("#F2C94C"), button=fur("#FF8FB8"), buttonHole=flat("#B24D7A"),
    glow=flat("#7CFF5A"),
)

SCARECROW = dict(
    pumpkin=fur("#F28A2E"), pumpkinShade=fur("#D06A1C"), carve=flat("#6E2E10"), stem=fur("#6B8F3A"), leaf=fur("#7CC04A"),
    hat=fur("#4C3175"), hatShade=fur("#40295F"), band=fur("#C9A23A"), shirt=fur("#8A5FC8"), plaid=fur("#5B3A94"),
    plaidB=fur("#6FBF4A"), straw=fur("#F0CE68"), strawShade=fur("#D4AE48"), rope=fur("#C99A5A"), pants=fur("#6B4E3A"),
    pantsDark=fur("#4E382A"), boot=fur("#3A2E3E"), wood=fur("#B8844E"), woodDark=fur("#8A5E34"), crow=fur("#3A3352"),
    crowShade=fur("#5A5078"), beak=fur("#F2B23A"), metal=fur("#4A4560"), metalDark=fur("#2E2A40"), glow=flat("#FFB23E"),
    glow2=flat("#FFE07A"),
)

VAMPIRE = dict(
    skin=fur("#EEE6F4"), skinShade=fur("#D9CCE8"), hair=fur("#2A2238"), hairShine=fur("#463A5E"), cape=fur("#2B2440"),
    capeShade=fur("#3A3156"), lining=fur("#C2263A"), liningDark=fur("#9A1C30"), vest=fur("#7A1E34"),
    vestDark=fur("#5E1628"), shirt=fur("#F4EEF8"), shirtShade=fur("#DCD3E8"), gold=flat("#F2C94C"), gem=flat("#FF3B55"),
    pants=fur("#2E2A3E"), shoe=fur("#1E1A2A"), glass=fur("#CFE6F0"), juice=flat("#D8283A"), bat=fur("#4A3A66"),
    batWing=fur("#5E4A80"), blush=flat("#F2A6C2"), glow=flat("#FF2E4A"),
)

LADY = dict(
    dress=fur("#F2F0FA"), dressShade=fur("#DAD6EE"), dressDeep=fur("#C4C0E0"), sash=fur("#A9C8F0"),
    skin=fur("#E6EEF8"), skinShade=fur("#D2DCEC"), hair=fur("#B4BCE8"), hairShade=fur("#959FD6"),
    petal=fur("#FFFFFF"), bud=flat("#9FD4F2"), leaf=fur("#9CC8A8"), metal=fur("#7A7F9A"), metalDark=fur("#555A72"),
    blush=flat("#E8C8E8"), mouth=flat("#3A2A50"), glow=flat("#5FE8F5"), mist=flat("#9FF4FF"), wisp=flat("#6FF2F0"),
)

# Jupe en cloche de la Dame blanche : (bas, hauteur, rayon bas, rayon haut)
LADY_SKIRT = [(0.9, 0.6, 3.0, 3.15), (1.5, 1.2, 3.15, 2.9), (2.7, 1.2, 2.9, 2.45), (3.9, 1.0, 2.45, 1.9),
              (4.9, 0.4, 1.9, 1.55)]

RIDER = dict(
    coat=fur("#241E2C"), coatShade=fur("#3A3247"), muzzle=fur("#16121C"), hoof=fur("#100C14"),
    armor=fur("#3E3A56"), armorLight=fur("#6A6688"), trim=fur("#8E5BE0"), steel=fur("#C4C2D8"),
    leather=fur("#4A2E3A"), cloth=fur("#4B2A6E"), clothDark=fur("#36204F"), plume=fur("#7A2BD0"),
    flame=flat("#B45CFF"), eye=flat("#FF3048"), slit=flat("#F0D8FF"), hole=flat("#120E18"), mistV=flat("#6E3AC4"),
    spark=flat("#E6C4FF"),
)

# Aura du Cavalier : feux follets violets qui tournent autour de lui (place au repos = départ de leur ronde) et braises
# qui montent de son armure (cachées dans le torse au repos)
RIDER_WISPS = {f"Wisp{k + 1}": (4.9 * math.cos(math.radians(30 + 90 * k)), 0.6 + 4.9 * math.sin(math.radians(30 + 90 * k)),
                                8.2 + 1.6 * math.sin(math.radians(60 + 180 * k))) for k in range(4)}
RIDER_EMBERS = {f"Ember{k + 1}": (0, 0.5, 8.1) for k in range(5)}

BONE = dict(
    bone=fur("#EDE4CC"), boneShade=fur("#CFC3A3"), boneDark=fur("#A89A7A"), hole=flat("#1A1420"), claw=fur("#3A3546"),
    flame=flat("#4CFF6A"), flameLight=flat("#C4FF8C"), flameDeep=flat("#1FCB4A"), iron=fur("#7E7C92"),
    ironDark=fur("#55536A"), membrane=fur("#4A3A66"), membraneDark=fur("#36294D"),
)

# Tête du vampire : (bas, hauteur, rayon bas, rayon haut), une face plate devant
VAMPIRE_HEAD = [(7.1, 0.5, 1.8, 2.35), (7.6, 0.9, 2.35, 2.75), (8.5, 1.8, 2.75, 2.8), (10.3, 0.6, 2.8, 2.6),
                (10.9, 0.5, 2.6, 2.0)]

# Citrouille de l'épouvantail : (bas, hauteur, rayon bas, rayon haut), écrasée comme une vraie citrouille
SCARECROW_HEAD = [(7.3, 0.6, 1.6, 2.3), (7.9, 0.7, 2.3, 2.85), (8.6, 1.9, 2.85, 2.95), (10.5, 0.7, 2.95, 2.6),
                  (11.2, 0.45, 2.6, 1.9)]

# Tête du zombie : (bas, hauteur, rayon bas, rayon haut)
ZOMBIE_HEAD = [(7.1, 0.5, 1.8, 2.35), (7.6, 0.9, 2.35, 2.7), (8.5, 1.8, 2.7, 2.75), (10.3, 0.7, 2.75, 2.5),
               (11.0, 0.5, 2.5, 2.0), (11.5, 0.35, 2.0, 1.2)]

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


def stitched_zombie():
    # Zombie recousu (Exotique) : gentil maladroit, chibi à grosse tête vert pâle, une touffe de cheveux noirs en
    # pointe et un bandage enroulé autour du front ; un gros bouton rose cousu à la place de l'œil droit, l'autre œil
    # brille vert (HeadGlowA) ; petit sourire à une dent, couture en X sur la joue, coutures au cou et au bras.
    # Petite salopette bleu délavé rapiécée (une bretelle qui pend) sur un t-shirt rayé ; il tend les bras devant lui
    # et marche en traînant les pieds nus. Son bras gauche se décroche quand il trébuche
    m = new("StitchedZombie", **ZOMBIE)
    # Corps : t-shirt rayé, salopette (bas, bavette, poche, pièce cousue, boutons), une bretelle, l'autre qui pend
    m.box("Body__shirt", size=(3.0, 2.0, 2.6), at=(0, 0, 5.1), role="shirtA", chamfer=0.6)
    for k, z in enumerate((5.75, 6.3)):
        m.box(f"Body__stripe{k}", size=(3.06, 2.06, 0.28), at=(0, 0, z), role="shirtB", chamfer=0.55)
    m.box("Body__pants", size=(3.1, 2.1, 1.7), at=(0, 0, 3.95), role="overall", chamfer=0.55)
    m.box("Body__bib", size=(1.9, 0.3, 1.5), at=(0, -0.95, 5.2), role="overall", chamfer=0.12)
    m.box("Body__pocket", size=(0.9, 0.14, 0.6), at=(0, -1.12, 5.0), role="overallDark", chamfer=0.05)
    m.box("Body__patch", size=(0.8, 0.14, 0.8), at=(0.8, -1.0, 3.85), role="patch", chamfer=0.05)
    for k, (x, z) in enumerate(((0.5, 4.2), (1.1, 4.2), (0.5, 3.5), (1.1, 3.5))):
        m.box(f"Body__patchStitch{k}", size=(0.12, 0.1, 0.3), at=(x, -1.1, z), role="stitch", rot=(0, 45, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__brass{side}", size=(0.3, 0.14, 0.3), at=(s * 0.72, -1.15, 5.75), role="brass", chamfer=0.06)
    m.beam("Body__strapL", start=(0.72, -1.0, 5.85), end=(1.18, -0.55, 6.48), role="overallDark", width=0.4, depth=0.18)
    m.beam("Body__strapLb", start=(1.18, -0.55, 6.48), end=(1.18, 0.95, 6.22), role="overallDark", width=0.4, depth=0.18)
    m.beam("Body__strapR", start=(-0.72, -1.08, 5.85), end=(-0.95, -0.97, 4.6), role="overallDark", width=0.4, depth=0.18)
    # Cou recousu
    m.box("Body__neck", size=(0.95, 0.95, 0.85), at=(0, 0.05, 6.78), role="skinShade", chamfer=0.3)
    for k, x in enumerate((-0.25, 0.0, 0.25)):
        m.box(f"Body__neckStitch{k}", size=(0.1, 0.1, 0.35), at=(x, -0.42, 6.75), role="stitch")
    # Grosse tête ronde vert pâle : couches octogonales, une arête au milieu du visage et un œil sur chaque face de
    # devant ; un petit museau couvre l'arête
    for i, (z0, h, r0, r1) in enumerate(ZOMBIE_HEAD):
        # Chaque couche déborde un peu sur la suivante : les hauteurs sont arrondies au tenon près
        h += 0.08 if i < len(ZOMBIE_HEAD) - 1 else 0
        m.prism(f"Head__layer{i}", radius=r0, height=h, at=(0, 0.1, z0 + h / 2), role="skin", sides=8, turn=22.5, taper=r1 / r0)
    m.box("Head__muzzle", size=(2.0, 0.6, 1.2), at=(0, -2.75, 8.15), role="skin", chamfer=0.25)
    # Œil gauche qui brille vert dans un cerne sombre
    m.box("Head__ringL", size=(1.0, 0.4, 1.25), at=(0.8, -2.62, 9.9), role="stitch", chamfer=0.1)
    m.box("Head__ringL2", size=(1.25, 0.4, 1.0), at=(0.8, -2.62, 9.9), role="stitch", chamfer=0.1)
    m.box("HeadGlowA__eye", size=(0.55, 0.3, 0.8), at=(0.8, -2.75, 9.9), role="glow", chamfer=0.08)
    m.box("HeadGlowA__eye2", size=(0.8, 0.3, 0.55), at=(0.8, -2.75, 9.9), role="glow", chamfer=0.08)
    m.box("Head__shine", size=(0.22, 0.12, 0.22), at=(0.95, -2.88, 10.1), role="white")
    # Gros bouton rose cousu à la place de l'œil droit : quatre trous, fil en X
    m.box("Head__button", size=(1.05, 0.4, 1.35), at=(-0.8, -2.62, 9.9), role="button", chamfer=0.12)
    m.box("Head__button2", size=(1.35, 0.4, 1.05), at=(-0.8, -2.62, 9.9), role="button", chamfer=0.12)
    for k, (dx, dz) in enumerate(((0.22, 0.24), (-0.22, 0.24), (0.22, -0.24), (-0.22, -0.24))):
        m.box(f"Head__hole{k}", size=(0.2, 0.12, 0.2), at=(-0.8 + dx, -2.85, 9.9 + dz), role="buttonHole")
    for k, a in enumerate((45, -45)):
        m.box(f"Head__thread{k}", size=(0.75, 0.1, 0.11), at=(-0.8, -2.86, 9.9), role="stitch", rot=(0, a, 0))
    # Petit sourire en biais sur le museau, une dent qui dépasse ; couture en X au coin du museau
    m.box("Head__mouth", size=(1.1, 0.2, 0.24), at=(-0.05, -3.06, 8.05), role="ink", chamfer=0.06, rot=(0, -6, 0))
    m.box("Head__tooth", size=(0.3, 0.12, 0.28), at=(0.22, -3.1, 7.93), role="white", chamfer=0.04)
    for k, a in enumerate((45, -45)):
        m.box(f"Head__cheekStitch{k}", size=(0.45, 0.1, 0.1), at=(0.68, -3.07, 8.5), role="stitch", rot=(0, a, 0))
    # Bandage enroulé autour du front, un bout qui pend sur le côté
    m.prism("Head__bandage", radius=2.82, height=0.7, at=(0, 0.1, 10.7), role="bandage", sides=8, turn=22.5, taper=0.95)
    m.box("Head__bandageTail", size=(0.3, 0.7, 1.0), at=(2.62, 0.5, 10.05), role="bandageShade", chamfer=0.08, rot=(0, 10, 0))
    # Touffe de cheveux noirs en pointe sur le haut du crâne
    for k, (x, y, tx, ty, tz) in enumerate(((0, 0.1, 0.25, -0.15, 13.0), (-0.5, 0.25, -0.85, 0.3, 12.6), (0.55, 0.35, 0.95, 0.5, 12.55))):
        m.beam(f"Head__hair{k}", start=(x, y, 11.6), end=(tx, ty, tz), role="hair", width=0.8, depth=0.8, taper=0.25, chamfer=0.15)
    # Bras tendus devant lui : manche rayée, avant-bras vert, main à trois doigts ; coutures au bras gauche
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__sleeve", size=(1.0, 1.0, 1.0), at=(s * 1.75, 0, 6.2), role="shirtB", chamfer=0.35)
        m.beam(f"{arm}__upper", start=(s * 1.75, -0.2, 6.2), end=(s * 1.85, -1.1, 6.12), role="shirtA", width=0.92, depth=0.92, chamfer=0.3)
        m.beam(f"{arm}__fore", start=(s * 1.85, -1.0, 6.12), end=(s * 1.9, -2.6, 6.0), role="skin", width=0.75, depth=0.75, chamfer=0.25)
        m.box(f"{arm}__hand", size=(0.9, 0.75, 0.75), at=(s * 1.9, -2.85, 5.98), role="skin", chamfer=0.25)
        for f, dx in enumerate((-0.21, 0, 0.21)):
            m.beam(f"{arm}__finger{f}", start=(s * 1.9 + dx, -3.1, 5.92), end=(s * 1.9 + dx, -3.5, 5.82), role="skinShade", width=0.22, depth=0.22, chamfer=0.07)
    for k, y in enumerate((-1.25, -1.5, -1.75)):
        m.box(f"ArmL__stitch{k}", size=(0.12, 0.12, 0.4), at=(1.86, y, 6.5), role="stitch")
    # Jambes de salopette, revers foncé, pieds nus verts
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__pant", size=(1.05, 1.15, 2.2), at=(s * 0.75, 0, 2.1), role="overall", chamfer=0.3)
        m.box(f"{leg}__cuff", size=(1.15, 1.25, 0.35), at=(s * 0.75, 0, 1.1), role="overallDark", chamfer=0.12)
        m.box(f"{leg}__shin", size=(0.75, 0.8, 0.5), at=(s * 0.76, 0, 0.75), role="skin", chamfer=0.2)
        m.box(f"{leg}__foot", size=(1.05, 1.65, 0.6), at=(s * 0.8, -0.3, 0.3), role="skin", chamfer=0.25)
    return m


def pumpkin_scarecrow():
    # Épouvantail-citrouille (Éthéré) : pantin de paille dégingandé et gentil. Tête de citrouille orange écrasée,
    # côtes plus foncées, visage sculpté au sourire gentil (yeux ronds, sourire à deux dents) qui brille orange de
    # l'intérieur (HeadGlowA) ; la tige et sa feuille passent par un trou du chapeau pointu violet tout mou. Chemise
    # à carreaux violet et vert, corde nouée à la taille, paille qui dépasse du col, des manches et des chevilles,
    # pantalon marron, petites bottes. Le piquet en croix d'où il s'est décroché, attaché dans son dos. Un petit
    # corbeau (Crow) perché sur son épaule gauche ; sa main droite tient une lanterne à bougie (ArmRGlowA)
    m = new("PumpkinScarecrow", **SCARECROW)
    # Chemise à carreaux : bandes foncées dans les deux sens, une fine bande verte, deux boutons
    m.box("Body__shirt", size=(3.0, 2.0, 2.5), at=(0, 0, 5.15), role="shirt", chamfer=0.55)
    for k, z in enumerate((4.85, 5.85)):
        m.box(f"Body__plaidH{k}", size=(3.06, 2.06, 0.32), at=(0, 0, z), role="plaid", chamfer=0.55)
    m.box("Body__plaidG", size=(3.04, 2.04, 0.12), at=(0, 0, 5.35), role="plaidB", chamfer=0.52)
    for k, x in enumerate((-0.62, 0.62)):
        m.box(f"Body__plaidV{k}", size=(0.32, 2.06, 2.2), at=(x, 0, 5.2), role="plaid", chamfer=0.1)
    m.box("Body__plaidS", size=(3.06, 0.32, 2.2), at=(0, 0, 5.2), role="plaid", chamfer=0.1)
    for k, z in enumerate((5.1, 5.6)):
        m.box(f"Body__button{k}", size=(0.26, 0.2, 0.26), at=(0, -1.05, z), role="woodDark", chamfer=0.05)
    # Corde nouée à la taille, deux bouts qui pendent
    m.box("Body__rope", size=(3.08, 2.08, 0.34), at=(0, 0, 4.05), role="rope", chamfer=0.5)
    m.box("Body__knot", size=(0.5, 0.3, 0.45), at=(0.45, -1.12, 4.05), role="rope", chamfer=0.12)
    for k, (x, tx) in enumerate(((0.35, 0.2), (0.6, 0.78))):
        m.beam(f"Body__ropeEnd{k}", start=(x, -1.05, 4.0), end=(tx, -1.15, 3.3), role="rope", width=0.2, depth=0.2, chamfer=0.06)
    # Pantalon marron
    m.box("Body__pants", size=(2.9, 1.95, 1.1), at=(0, 0, 3.4), role="pants", chamfer=0.45)
    # Col de paille qui dépasse autour du cou
    m.box("Body__neck", size=(1.3, 1.3, 0.8), at=(0, 0, 6.55), role="straw", chamfer=0.3)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        cx, cy = math.cos(a), math.sin(a)
        m.beam(f"Body__collar{k}", start=(cx * 0.45, cy * 0.45, 6.33), end=(cx * 1.35, cy * 1.35, 7.05), role="straw" if k % 2 else "strawShade", width=0.42, depth=0.42, taper=0.4, chamfer=0.08)
    # Piquet en croix dans le dos, attaché par une corde en X
    m.beam("Body__stake", start=(0, 1.2, 2.4), end=(0, 1.2, 7.4), role="wood", width=0.5, depth=0.5, chamfer=0.12)
    m.beam("Body__bar", start=(-2.3, 1.2, 6.3), end=(2.3, 1.2, 6.3), role="wood", width=0.45, depth=0.45, chamfer=0.12)
    for k, a in enumerate((45, -45)):
        m.box(f"Body__tie{k}", size=(0.85, 0.2, 0.16), at=(0, 1.47, 6.3), role="rope", rot=(0, a, 0))
    m.box("Body__strap", size=(0.6, 0.35, 0.3), at=(0, 1.1, 4.05), role="rope", chamfer=0.08)
    # Citrouille : couches octogonales (une face devant), côtes plus foncées aux arêtes
    for i, (z0, h, r0, r1) in enumerate(SCARECROW_HEAD):
        h += 0.08
        m.prism(f"Head__layer{i}", radius=r0, height=h, at=(0, 0, z0 + h / 2), role="pumpkin", sides=8, turn=0, taper=r1 / r0)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        cx, cy = math.cos(a), math.sin(a)
        m.box(f"Head__rib{k}", size=(0.3, 0.3, 1.9), at=(cx * 2.82, cy * 2.82, 9.55), role="pumpkinShade", chamfer=0.12, rot=(0, 0, k * 45 + 22.5))
    # Visage sculpté : deux yeux ronds et un grand sourire courbé à deux dents, qui brillent de l'intérieur
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(1.05, 0.25, 0.75), at=(s * 0.95, -2.74, 10.0), role="glow", chamfer=0.1)
        m.box(f"HeadGlowA__eye2{side}", size=(0.75, 0.25, 1.05), at=(s * 0.95, -2.74, 10.0), role="glow", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.24, 0.12, 0.24), at=(s * 0.95 + 0.2, -2.84, 10.2), role="white")
    m.box("HeadGlowA__mouth", size=(1.5, 0.25, 0.55), at=(0, -2.74, 8.85), role="glow", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__corner{side}", size=(0.75, 0.25, 0.42), at=(s * 0.95, -2.74, 9.02), role="glow", chamfer=0.1, rot=(0, -s * 28, 0))
        m.box(f"Head__tooth{side}", size=(0.32, 0.14, 0.26), at=(s * 0.45, -2.86, 8.98), role="pumpkin", chamfer=0.04)
    # Chapeau pointu tout mou : large bord, ruban doré, cône qui se plie en arrière
    m.prism("Head__brim", radius=3.4, height=0.3, at=(0, 0, 11.6), role="hatShade", sides=8, turn=22.5, taper=0.97)
    m.prism("Head__band", radius=2.15, height=0.45, at=(0, 0, 11.9), role="band", sides=8, turn=22.5, taper=0.95)
    for k, (z0, h, r0, r1) in enumerate(((11.7, 1.0, 2.05, 1.6), (12.7, 0.9, 1.6, 1.05), (13.6, 0.7, 1.05, 0.5))):
        m.prism(f"Head__cone{k}", radius=r0, height=h + 0.06, at=(0.1 * k, 0.15 * k, z0 + h / 2), role="hat", sides=8, turn=22.5, taper=r1 / r0)
    m.beam("Head__tip", start=(0.2, 0.3, 14.1), end=(-0.7, 1.0, 14.7), role="hat", width=0.75, depth=0.75, taper=0.4, chamfer=0.15)
    # Tige verte qui passe par un trou du chapeau, une feuille et une vrille
    m.beam("Head__stem", start=(0.9, -0.55, 12.4), end=(1.4, -0.95, 13.3), role="stem", width=0.45, depth=0.45, taper=0.7, chamfer=0.1)
    m.box("Head__leaf", size=(0.75, 0.16, 0.75), at=(1.75, -1.1, 13.0), role="leaf", chamfer=0.1, rot=(0, 45, 0))
    m.box("Head__leafVein", size=(0.7, 0.1, 0.1), at=(1.75, -1.2, 13.0), role="stem", rot=(0, 45, 0))
    m.beam("Head__vine0", start=(1.35, -0.92, 13.25), end=(1.0, -1.2, 13.75), role="stem", width=0.14, depth=0.14)
    m.beam("Head__vine1", start=(1.0, -1.2, 13.75), end=(0.75, -1.05, 13.55), role="stem", width=0.14, depth=0.14)
    # Bras de paille un peu tombants : manche à carreaux, poignet, touffe de paille en guise de main
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__sleeve", size=(1.0, 1.0, 1.0), at=(s * 1.6, 0, 6.15), role="shirt", chamfer=0.35)
        m.beam(f"{arm}__upper", start=(s * 1.6, 0, 6.1), end=(s * 2.65, -0.15, 5.2), role="shirt", width=0.9, depth=0.9, chamfer=0.3)
        m.beam(f"{arm}__stripe", start=(s * 2.1, -0.05, 5.8), end=(s * 2.3, -0.1, 5.58), role="plaid", width=0.96, depth=0.96, chamfer=0.3)
        m.box(f"{arm}__cuff", size=(0.95, 0.95, 0.35), at=(s * 2.72, -0.15, 5.05), role="plaid", chamfer=0.15, rot=(0, -s * 40, 0))
        for f, (dx, dy, dz) in enumerate(((0.35, 0, -0.75), (-0.05, -0.3, -0.7), (0.25, 0.3, -0.65), (0.5, -0.2, -0.45))):
            m.beam(f"{arm}__straw{f}", start=(s * 2.8, -0.15, 4.95), end=(s * (2.8 + dx), -0.15 + dy, 4.95 + dz), role="straw" if f % 2 else "strawShade", width=0.3, depth=0.3, taper=0.45, chamfer=0.07)
    # Lanterne à bougie dans la main droite
    lx, ly = -3.0, -0.25
    m.beam("ArmR__bail", start=(lx, ly, 4.75), end=(lx, ly, 4.0), role="metalDark", width=0.14, depth=0.14)
    m.box("ArmR__cap", size=(0.95, 0.95, 0.3), at=(lx, ly, 3.88), role="metal", chamfer=0.1)
    m.box("ArmR__roof", size=(0.55, 0.55, 0.25), at=(lx, ly, 4.16), role="metalDark", chamfer=0.08)
    for k, (dx, dy) in enumerate(((0.38, 0.38), (-0.38, 0.38), (0.38, -0.38), (-0.38, -0.38))):
        m.box(f"ArmR__post{k}", size=(0.14, 0.14, 0.95), at=(lx + dx, ly + dy, 3.28), role="metalDark")
    m.box("ArmRGlowA__flame", size=(0.62, 0.62, 0.9), at=(lx, ly, 3.28), role="glow2", chamfer=0.18)
    m.box("ArmR__base", size=(1.0, 1.0, 0.28), at=(lx, ly, 2.7), role="metal", chamfer=0.1)
    # Petit corbeau perché sur l'épaule gauche : corps rond, tête, bec jaune, œil blanc, queue, pattes
    cx, cy, cz = 2.3, 0.05, 5.95
    m.box("Crow__body", size=(0.95, 1.3, 1.0), at=(cx, cy + 0.1, cz + 0.55), role="crow", chamfer=0.38)
    m.box("Crow__wing", size=(1.05, 0.9, 0.6), at=(cx, cy + 0.3, cz + 0.6), role="crowShade", chamfer=0.25)
    m.box("Crow__head", size=(0.8, 0.8, 0.75), at=(cx, cy - 0.36, cz + 1.22), role="crow", chamfer=0.3)
    m.beam("Crow__beak", start=(cx, cy - 0.75, cz + 1.18), end=(cx, cy - 1.3, cz + 1.08), role="beak", width=0.38, depth=0.32, taper=0.3, chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Crow__eye{side}", size=(0.2, 0.22, 0.22), at=(cx + s * 0.32, cy - 0.62, cz + 1.36), role="white", chamfer=0.04)
    m.beam("Crow__tail", start=(cx, cy + 0.7, cz + 0.45), end=(cx, cy + 1.4, cz + 0.2), role="crowShade", width=0.7, depth=0.25, taper=0.6, chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Crow__foot{side}", size=(0.16, 0.4, 0.14), at=(cx + s * 0.22, cy - 0.1, cz + 0.07), role="beak")
    # Jambes de pantalon, paille qui dépasse aux chevilles, petites bottes
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__pant", size=(1.0, 1.05, 2.0), at=(s * 0.72, 0, 2.3), role="pants", chamfer=0.3)
        m.box(f"{leg}__patch", size=(0.5, 0.12, 0.5), at=(s * 0.72, -0.56, 2.4), role="pantsDark", chamfer=0.05)
        m.box(f"{leg}__ankle", size=(0.8, 0.85, 0.62), at=(s * 0.72, 0, 1.0), role="straw", chamfer=0.2)
        for f, (dx, dy) in enumerate(((0.45, -0.1), (-0.4, 0.05), (0.05, -0.5), (0.15, 0.5))):
            m.beam(f"{leg}__tuft{f}", start=(s * 0.72, 0, 1.32), end=(s * 0.72 + dx, dy, 0.95), role="strawShade", width=0.24, depth=0.24, taper=0.4, chamfer=0.06)
        m.box(f"{leg}__boot", size=(1.05, 1.55, 0.75), at=(s * 0.74, -0.25, 0.375), role="boot", chamfer=0.28)
    return m


def small_bat(m, piece, c):
    # Petite chauve-souris ronde, ailes ouvertes : corps, oreilles, grands yeux blancs, deux crocs, ailes à pointes
    x, y, z = c
    m.box(f"{piece}__body", size=(0.8, 0.7, 0.8), at=(x, y, z), role="bat", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"{piece}__ear{side}", start=(x + s * 0.2, y, z + 0.3), end=(x + s * 0.34, y + 0.05, z + 0.68), role="bat", width=0.24, depth=0.2, taper=0.3, chamfer=0.05)
        m.box(f"{piece}__eye{side}", size=(0.22, 0.14, 0.24), at=(x + s * 0.17, y - 0.36, z + 0.1), role="white", chamfer=0.04)
        m.box(f"{piece}__fang{side}", size=(0.08, 0.1, 0.12), at=(x + s * 0.09, y - 0.37, z - 0.18), role="white")
        m.beam(f"{piece}__wing{side}", start=(x + s * 0.3, y + 0.05, z + 0.05), end=(x + s * 1.2, y + 0.12, z + 0.32), role="batWing", width=0.6, depth=0.12, taper=0.6, chamfer=0.04)
        m.beam(f"{piece}__tip{side}", start=(x + s * 1.15, y + 0.12, z + 0.32), end=(x + s * 1.35, y + 0.14, z - 0.05), role="bat", width=0.16, depth=0.13, chamfer=0.03)
    return m


def little_vampire():
    # Vampire (Éthéré) : petit comte théâtral et malicieux. Grosse tête pâle un peu lilas, cheveux noirs plaqués en
    # arrière, petites oreilles pointues ; yeux rouges en amande qui brillent (HeadGlowA), un sourcil levé, sourire en
    # coin qui montre deux crocs. Grande cape noire doublée de rouge au col haut dressé derrière la tête ; ses pans
    # sont tenus par les bras, qui l'ouvrent en grand. Petit costume de comte : gilet bordeaux, jabot blanc, broche
    # rouge cerclée d'or, pantalon noir, souliers à boucle. Sa main gauche tient un verre à pied de jus de tomate ;
    # une chauve-souris compagne (Bat1) volette près de sa tête, deux autres (Bat2, Bat3) sont cachées dans son torse
    # et s'envolent quand il se change en chauves-souris, enveloppé dans le pan de devant de sa cape (Cloak)
    m = new("LittleVampire", **VAMPIRE)
    # Gilet bordeaux, plastron blanc et jabot à trois volants, broche au col, boutons dorés
    m.box("Body__vest", size=(3.0, 2.0, 2.5), at=(0, 0, 5.15), role="vest", chamfer=0.55)
    m.box("Body__front", size=(1.0, 0.3, 2.2), at=(0, -0.92, 5.25), role="shirt", chamfer=0.1)
    for k, (z, w) in enumerate(((6.05, 1.15), (5.62, 1.0), (5.2, 0.85))):
        m.box(f"Body__ruffle{k}", size=(w, 0.32, 0.45), at=(0, -1.12, z), role="shirt" if k % 2 == 0 else "shirtShade", chamfer=0.12)
    m.box("Body__broochRim", size=(0.62, 0.2, 0.62), at=(0, -1.3, 6.42), role="gold", chamfer=0.12)
    m.box("Body__brooch", size=(0.4, 0.14, 0.4), at=(0, -1.38, 6.42), role="gem", chamfer=0.08)
    for k, (x, z) in enumerate(((0.72, 5.0), (-0.72, 5.0), (0.72, 4.45), (-0.72, 4.45))):
        m.box(f"Body__button{k}", size=(0.24, 0.16, 0.24), at=(x, -1.06, z), role="gold", chamfer=0.05)
    m.box("Body__pants", size=(2.9, 1.95, 1.1), at=(0, 0, 3.6), role="pants", chamfer=0.45)
    m.box("Body__neck", size=(0.95, 0.95, 0.7), at=(0, 0.05, 6.75), role="skinShade", chamfer=0.3)
    # Cape : dos noir qui s'évase jusqu'aux chevilles, doublure rouge sur les côtés, attache au cou
    m.box("Body__capeTop", size=(3.2, 0.3, 2.4), at=(0, 1.15, 5.5), role="cape", chamfer=0.12)
    m.box("Body__capeLow", size=(3.9, 0.3, 3.4), at=(0, 1.35, 2.75), role="cape", chamfer=0.12)
    m.box("Body__capeLine", size=(3.0, 0.2, 5.4), at=(0, 1.0, 4.0), role="lining", chamfer=0.08)
    for k, x in enumerate((-1.3, 0, 1.3)):
        m.beam(f"Body__capeHem{k}", start=(x - 0.62, 1.38, 1.15), end=(x, 1.38, 0.55), role="cape", width=0.65, depth=0.3)
        m.beam(f"Body__capeHemB{k}", start=(x + 0.62, 1.38, 1.15), end=(x, 1.38, 0.55), role="cape", width=0.65, depth=0.3)
    # Col haut dressé derrière la tête, en éventail : un pan derrière, un de chaque côté tourné vers l'avant ; noir
    # dehors, rouge dedans. Il repose sur une épaulette de cape derrière le cou
    m.box("Body__mantle", size=(3.4, 2.0, 0.45), at=(0, 1.95, 6.55), role="cape", chamfer=0.15)
    m.box("Body__collarBack", size=(3.2, 0.3, 3.6), at=(0, 2.95, 8.4), role="cape", chamfer=0.1)
    m.box("Body__collarBackIn", size=(3.0, 0.2, 3.3), at=(0, 2.75, 8.5), role="lining", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__collar{side}", size=(1.85, 0.3, 3.6), at=(s * 2.24, 2.43, 8.4), role="cape", chamfer=0.1, rot=(0, 0, -s * 35))
        m.box(f"Body__collarIn{side}", size=(1.7, 0.2, 3.3), at=(s * 2.13, 2.27, 8.5), role="lining", chamfer=0.06, rot=(0, 0, -s * 35))
        m.box(f"Body__collarTrim{side}", size=(1.9, 0.42, 0.22), at=(s * 2.2, 2.38, 10.22), role="lining", chamfer=0.06, rot=(0, 0, -s * 35))
    m.box("Body__collarTrimBack", size=(3.3, 0.42, 0.22), at=(0, 2.9, 10.22), role="lining", chamfer=0.06)
    # Plis de la cape dans le dos
    for k, x in enumerate((-0.85, 0.85)):
        m.beam(f"Body__fold{k}", start=(x * 0.8, 1.33, 6.5), end=(x * 1.2, 1.53, 1.2), role="capeShade", width=0.4, depth=0.2)
    # Grosse tête pâle : couches octogonales, une face plate devant
    for i, (z0, h, r0, r1) in enumerate(VAMPIRE_HEAD):
        h += 0.08 if i < len(VAMPIRE_HEAD) - 1 else 0
        m.prism(f"Head__layer{i}", radius=r0, height=h, at=(0, 0, z0 + h / 2), role="skin", sides=8, turn=0, taper=r1 / r0)
    # Yeux rouges en amande qui brillent, pupille fendue, reflet ; sourcil gauche levé, sourcil droit froncé
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__lid{side}", size=(1.2, 0.25, 0.68), at=(s * 0.95, -2.6, 9.3), role="ink", chamfer=0.15, rot=(0, -s * 12, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.95, 0.25, 0.46), at=(s * 0.95, -2.67, 9.3), role="glow", chamfer=0.12, rot=(0, -s * 12, 0))
        m.box(f"Head__pupil{side}", size=(0.16, 0.12, 0.42), at=(s * 0.95, -2.8, 9.3), role="ink")
        m.box(f"Head__shine{side}", size=(0.18, 0.1, 0.18), at=(s * 0.95 + 0.22, -2.85, 9.42), role="white")
        m.box(f"Head__blush{side}", size=(0.6, 0.14, 0.3), at=(s * 1.45, -2.48, 8.62), role="blush", chamfer=0.08)
    m.box("Head__browL", size=(0.95, 0.22, 0.2), at=(0.95, -2.64, 10.0), role="hair", chamfer=0.05, rot=(0, 16, 0))
    m.box("Head__browR", size=(0.95, 0.22, 0.2), at=(-0.95, -2.64, 9.8), role="hair", chamfer=0.05, rot=(0, 10, 0))
    # Sourire en coin, deux crocs pointus
    m.box("Head__mouth", size=(1.2, 0.2, 0.2), at=(0.05, -2.62, 8.25), role="ink", chamfer=0.05, rot=(0, -8, 0))
    m.box("Head__corner", size=(0.4, 0.2, 0.2), at=(0.72, -2.62, 8.38), role="ink", chamfer=0.05, rot=(0, -35, 0))
    for k, x in enumerate((0.38, -0.28)):
        m.beam(f"Head__fang{k}", start=(x, -2.66, 8.2), end=(x + 0.02, -2.66, 7.85), role="white", width=0.22, depth=0.14, taper=0.2)
    # Petites oreilles pointues tournées vers l'arrière
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__ear{side}", start=(s * 2.45, 0.3, 9.1), end=(s * 3.55, 0.85, 10.1), role="skin", width=0.8, depth=0.35, taper=0.15, chamfer=0.08)
        m.box(f"Head__earIn{side}", size=(0.4, 0.14, 0.5), at=(s * 2.64, 0.31, 9.35), role="blush", chamfer=0.06, rot=(0, 0, s * 25))
    # Cheveux noirs plaqués en arrière : calotte en trois couches, nuque, une mèche lisse et un reflet sur le côté
    m.prism("Head__hairCap", radius=3.0, height=0.75, at=(0, 0.12, 10.65), role="hair", sides=8, turn=0, taper=0.9)
    m.prism("Head__hairTop", radius=2.75, height=0.55, at=(0, 0.15, 11.25), role="hair", sides=8, turn=0, taper=0.72)
    m.prism("Head__hairCrown", radius=2.0, height=0.3, at=(0, 0.2, 11.62), role="hair", sides=8, turn=0, taper=0.6)
    m.box("Head__hairBack", size=(4.4, 1.5, 2.6), at=(0, 1.75, 9.5), role="hair", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__sideburn{side}", size=(0.5, 0.9, 1.0), at=(s * 2.42, -0.9, 9.95), role="hair", chamfer=0.15, rot=(0, 0, s * 22))
    m.box("Head__swoop", size=(1.9, 0.4, 0.45), at=(0.75, -2.62, 10.42), role="hair", chamfer=0.12, rot=(0, -12, 0))
    m.beam("Head__shineStreak", start=(-1.3, -2.2, 11.15), end=(-1.0, 1.0, 11.7), role="hairShine", width=0.4, depth=0.16, chamfer=0.05)
    # Bras : manche noire, manchette à volant blanc, main pâle ; pan de cape tenu sous chaque bras
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__sleeve", size=(1.0, 1.0, 1.0), at=(s * 1.6, 0, 6.15), role="pants", chamfer=0.35)
        m.beam(f"{arm}__upper", start=(s * 1.65, 0, 6.1), end=(s * 2.2, -0.1, 4.95), role="pants", width=0.85, depth=0.85, chamfer=0.3)
        m.beam(f"{arm}__fore", start=(s * 2.2, -0.1, 4.95), end=(s * 2.3, -1.0, 4.9), role="pants", width=0.8, depth=0.8, chamfer=0.28)
        m.box(f"{arm}__cuff", size=(0.85, 0.3, 0.85), at=(s * 2.3, -1.12, 4.9), role="shirt", chamfer=0.15)
        m.box(f"{arm}__hand", size=(0.62, 0.6, 0.62), at=(s * 2.3, -1.5, 4.9), role="skin", chamfer=0.22)
        m.beam(f"{arm}__flap", start=(s * 2.0, 0.85, 6.3), end=(s * 2.55, 1.05, 1.2), role="cape", width=1.3, depth=0.25, taper=1.4)
        m.beam(f"{arm}__flapIn", start=(s * 1.9, 0.68, 6.2), end=(s * 2.45, 0.86, 1.35), role="lining", width=1.1, depth=0.15, taper=1.4)
    # Verre à pied de jus de tomate dans la main gauche
    gx, gy = 2.3, -1.6
    m.box("ArmL__glassFoot", size=(0.7, 0.7, 0.14), at=(gx, gy, 4.45), role="glass", chamfer=0.05)
    m.beam("ArmL__glassStem", start=(gx, gy, 4.5), end=(gx, gy, 5.55), role="glass", width=0.16, depth=0.16)
    m.box("ArmL__glassBowl", size=(0.72, 0.72, 0.4), at=(gx, gy, 5.72), role="glass", chamfer=0.18)
    m.box("ArmL__glassJuice", size=(0.82, 0.82, 0.42), at=(gx, gy, 6.08), role="juice", chamfer=0.14)
    m.box("ArmL__glassRim", size=(0.9, 0.9, 0.1), at=(gx, gy, 6.31), role="glass", chamfer=0.05)
    # Pan de devant de la cape (Cloak), rangé à plat dans le dos de la cape : quand il s'enveloppe, il vient d'un coup
    # se refermer devant lui, du cou aux chevilles ; deux moitiés qui se rejoignent, une agrafe dorée au col
    m.box("Cloak__low", size=(3.6, 0.18, 3.28), at=(0, 1.35, 2.79), role="cape")
    m.box("Cloak__lowSeam", size=(0.2, 0.22, 3.28), at=(0, 1.35, 2.79), role="capeShade")
    m.box("Cloak__up", size=(2.9, 0.22, 2.2), at=(0, 1.17, 5.5), role="cape")
    m.box("Cloak__upSeam", size=(0.2, 0.26, 2.2), at=(0, 1.17, 5.5), role="capeShade")
    m.box("Cloak__clasp", size=(0.5, 0.2, 0.3), at=(0, 1.15, 6.3), role="gold")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Cloak__edge{side}", size=(0.24, 0.22, 3.28), at=(s * 1.66, 1.35, 2.79), role="lining")
    # Chauve-souris compagne près de sa tête, deux autres cachées dans le torse
    small_bat(m, "Bat1", (-3.4, -0.6, 11.4))
    small_bat(m, "Bat2", (0.0, 0.0, 4.9))
    small_bat(m, "Bat3", (0.0, 0.1, 5.75))
    # Jambes de pantalon noir, souliers à boucle dorée
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__pant", size=(1.0, 1.05, 2.6), at=(s * 0.72, 0, 2.0), role="pants", chamfer=0.3)
        m.box(f"{leg}__shoe", size=(1.05, 1.6, 0.7), at=(s * 0.74, -0.25, 0.35), role="shoe", chamfer=0.28)
        m.box(f"{leg}__buckle", size=(0.45, 0.14, 0.3), at=(s * 0.74, -1.06, 0.45), role="gold", chamfer=0.05)
    return m


def wisp(m, piece, c):
    # Feu follet : une petite flamme cyan qui brille (le cœur blanc est caché dedans)
    x, y, z = c
    m.box(f"{piece}__core", size=(0.3, 0.3, 0.3), at=(x, y, z), role="white")
    m.box(f"{piece}GlowA__flame", size=(0.62, 0.62, 0.7), at=(x, y, z), role="wisp", chamfer=0.22)
    m.beam(f"{piece}GlowA__tip", start=(x, y, z + 0.25), end=(x + 0.08, y + 0.05, z + 0.85), role="wisp", width=0.36, depth=0.36, taper=0.2, chamfer=0.08)


def white_lady():
    # Dame blanche (Céleste) : spectre triste et errant qui flotte. Grande robe de bal ancienne blanche : corsage,
    # col de dentelle montant, manches bouffantes, ceinture bleu pâle à nœud, jupe en cloche dont le bas part en
    # lambeaux qui s'effacent en brume cyan (BodyGlowA). Grosse tête pâle, grands yeux cyan qui brillent, une larme de
    # lumière (HeadGlowA), sourcils tristes, petite bouche triste ; pour son cri, une bouche grande ouverte (Jaw)
    # cachée dans la tête sort devant. Longs cheveux argentés qui coulent dans son dos et finissent en volutes de
    # brume qui brillent (HeadGlowB), une couronne de petites fleurs blanches. Un bracelet au poignet gauche, d'où
    # pend un bout de chaîne cassée. Deux feux follets cyan (Wisp1, Wisp2) tournent autour d'elle
    m = new("WhiteLady", **LADY)
    # Jupe en cloche, plis devant, galon de dentelle
    for i, (z0, h, r0, r1) in enumerate(LADY_SKIRT):
        h += 0.08
        m.prism(f"Body__skirt{i}", radius=r0, height=h, at=(0, 0, z0 + h / 2), role="dressShade" if i == 0 else "dress", sides=8, turn=0, taper=r1 / r0)
    for k, x in enumerate((-1.0, 0.0, 1.0)):
        m.beam(f"Body__pleat{k}", start=(x * 0.75, -1.9, 4.8), end=(x * 1.15, -2.95, 1.2), role="dressShade", width=0.3, depth=0.2)
    # Bas en lambeaux : huit pointes, le bout qui s'efface en brume cyan
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        cx, cy = math.cos(a), math.sin(a)
        m.beam(f"Body__tatter{k}", start=(cx * 2.85, cy * 2.85, 1.25), end=(cx * 3.05, cy * 3.05, 0.5), role="dressDeep", width=1.5, depth=0.4, taper=0.3, chamfer=0.1)
        m.box(f"BodyGlowA__mist{k}", size=(0.75, 0.45, 0.55), at=(cx * 3.08, cy * 3.08, 0.27), role="mist", chamfer=0.18, rot=(0, 0, k * 45 + 112.5))
    for k in range(8):
        a = math.radians(k * 45)
        m.box(f"BodyGlowA__puff{k}", size=(0.6, 0.6, 1.0), at=(math.cos(a) * 2.3, math.sin(a) * 2.3, 0.5), role="mist", chamfer=0.18)
    # Corsage, ceinture et son nœud, col de dentelle montant
    m.box("Body__bodice", size=(2.6, 1.8, 1.9), at=(0, 0, 5.8), role="dress", chamfer=0.5)
    m.prism("Body__sash", radius=1.75, height=0.35, at=(0, 0, 5.15), role="sash", sides=8, turn=0, taper=1.0)
    m.box("Body__bow", size=(0.9, 0.3, 0.5), at=(0, -1.72, 5.2), role="sash", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__ribbon{side}", start=(s * 0.15, -1.7, 5.05), end=(s * 0.4, -1.78, 4.3), role="sash", width=0.3, depth=0.14)
    m.box("Body__lace", size=(1.2, 0.25, 1.2), at=(0, -0.92, 6.05), role="white", chamfer=0.2)
    m.box("Body__neck", size=(0.85, 0.85, 0.6), at=(0, 0.05, 6.85), role="skinShade", chamfer=0.25)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Body__ruff{k}", size=(0.6, 0.3, 0.55), at=(math.cos(a) * 0.62, math.sin(a) * 0.62 + 0.05, 6.88), role="white", chamfer=0.1, rot=(0, 0, k * 45 + 112.5))
    # Grosse tête pâle : couches octogonales, une face plate devant
    for i, (z0, h, r0, r1) in enumerate(VAMPIRE_HEAD):
        h += 0.08 if i < len(VAMPIRE_HEAD) - 1 else 0
        m.prism(f"Head__layer{i}", radius=r0, height=h, at=(0, 0, z0 + h / 2), role="skin", sides=8, turn=0, taper=r1 / r0)
    # Grands yeux cyan qui brillent, paupière tombante, reflet ; une larme de lumière sous l'œil droit
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ring{side}", size=(1.1, 0.25, 1.25), at=(s * 0.95, -2.6, 9.2), role="mouth", chamfer=0.2)
        m.box(f"HeadGlowA__eye{side}", size=(0.82, 0.25, 0.95), at=(s * 0.95, -2.67, 9.15), role="glow", chamfer=0.16)
        m.box(f"Head__lid{side}", size=(1.2, 0.3, 0.42), at=(s * 0.95, -2.7, 9.7), role="skin", chamfer=0.08, rot=(0, s * 12, 0))
        m.box(f"Head__shine{side}", size=(0.24, 0.12, 0.24), at=(s * 0.95 + 0.2, -2.82, 9.25), role="white")
        m.box(f"Head__brow{side}", size=(0.75, 0.2, 0.16), at=(s * 0.95, -2.62, 10.12), role="hairShade", chamfer=0.04, rot=(0, -s * 14, 0))
        m.box(f"Head__blush{side}", size=(0.55, 0.14, 0.28), at=(s * 1.45, -2.48, 8.5), role="blush", chamfer=0.08)
    m.box("HeadGlowA__tear", size=(0.22, 0.2, 0.42), at=(-1.18, -2.6, 8.35), role="glow", chamfer=0.07)
    # Petite bouche triste en accent circonflexe
    m.box("Head__mouth", size=(0.5, 0.14, 0.12), at=(0, -2.6, 8.26), role="mouth", chamfer=0.03)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouth{side}", size=(0.12, 0.14, 0.2), at=(s * 0.27, -2.6, 8.16), role="mouth", chamfer=0.03)
    # Bouche ouverte du cri, cachée dans la tête au repos
    m.box("Jaw__open", size=(0.7, 0.4, 0.85), at=(0, -2.2, 8.3), role="mouth", chamfer=0.22)
    # Cheveux argentés : calotte, frange sur le côté, longues mèches dans le dos et sur les côtés, bouts en volutes
    m.prism("Head__hairCap", radius=3.0, height=0.75, at=(0, 0.12, 10.55), role="hair", sides=8, turn=0, taper=0.9)
    m.prism("Head__hairTop", radius=2.75, height=0.55, at=(0, 0.15, 11.15), role="hair", sides=8, turn=0, taper=0.72)
    m.prism("Head__hairCrown", radius=2.0, height=0.3, at=(0, 0.2, 11.52), role="hair", sides=8, turn=0, taper=0.6)
    m.box("Head__fringe", size=(1.7, 0.4, 0.55), at=(-0.65, -2.62, 10.4), role="hair", chamfer=0.15, rot=(0, 10, 0))
    m.box("Head__hairBack", size=(4.6, 1.6, 3.6), at=(0, 1.9, 9.2), role="hair", chamfer=0.6)
    # Longue chevelure qui coule dans le dos en s'évasant, deux mèches plus sombres, les bouts en volutes de brume qui brillent
    m.beam("Head__flow", start=(0, 2.25, 8.4), end=(0, 2.85, 4.4), role="hair", width=3.8, depth=0.9, taper=1.15, chamfer=0.3)
    for k, x in enumerate((-0.8, 0.8)):
        m.beam(f"Head__strand{k}", start=(x, 2.73, 8.2), end=(x * 1.2, 3.33, 4.6), role="hairShade", width=0.35, depth=0.2)
    for k, x in enumerate((-1.6, 0.0, 1.6)):
        m.box(f"Head__curl{k}", size=(1.0, 0.8, 0.9), at=(x, 2.9, 4.1), role="hairShade", chamfer=0.28, rot=(0, 45, 0))
        m.box(f"HeadGlowB__wisp{k}", size=(0.6, 0.5, 0.6), at=(x + 0.35, 2.95, 3.6), role="mist", chamfer=0.18, rot=(0, 30, 0))
    # Mèches qui encadrent le visage, collées aux joues, le bout en volute
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__lock{side}", start=(s * 2.35, -1.0, 10.3), end=(s * 2.5, -1.35, 7.2), role="hair", width=1.0, depth=0.8, taper=0.8, chamfer=0.22)
        m.box(f"Head__lockCurl{side}", size=(0.75, 0.65, 0.75), at=(s * 2.6, -1.45, 6.95), role="hairShade", chamfer=0.2, rot=(0, s * 45, 0))
    # Couronne de petites fleurs blanches à cœur bleu pâle, feuilles entre elles
    for k in range(7):
        a = math.radians(-160 + k * (140 / 6))
        cx, cy = math.cos(a) * 2.95, math.sin(a) * 2.95 + 0.12
        m.box(f"Head__petal{k}", size=(0.72, 0.72, 0.34), at=(cx, cy, 11.0), role="petal", chamfer=0.12, rot=(0, 0, 45))
        m.box(f"Head__bud{k}", size=(0.26, 0.26, 0.2), at=(cx, cy, 11.18), role="bud")
        if k < 6:
            b = math.radians(-160 + (k + 0.5) * (140 / 6))
            m.box(f"Head__leaf{k}", size=(0.4, 0.2, 0.25), at=(math.cos(b) * 3.0, math.sin(b) * 3.0 + 0.12, 10.9), role="leaf", chamfer=0.05, rot=(0, 0, math.degrees(b) + 90))
    # Bras : manche bouffante, manche longue, poignet de dentelle, main pâle
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__puff", size=(1.25, 1.25, 1.2), at=(s * 1.7, 0, 6.2), role="dress", chamfer=0.45)
        m.beam(f"{arm}__sleeve", start=(s * 1.9, -0.05, 5.8), end=(s * 2.55, -0.55, 4.45), role="dressShade", width=0.7, depth=0.7, chamfer=0.22)
        m.box(f"{arm}__cuff", size=(0.85, 0.85, 0.3), at=(s * 2.6, -0.6, 4.35), role="white", chamfer=0.12)
        m.box(f"{arm}__hand", size=(0.55, 0.55, 0.6), at=(s * 2.65, -0.65, 3.95), role="skin", chamfer=0.18)
    # Bracelet au poignet gauche, un bout de chaîne cassée qui pend
    m.box("ArmL__bracelet", size=(0.8, 0.8, 0.22), at=(2.6, -0.6, 4.6), role="metal", chamfer=0.08)
    for k, z in enumerate((4.25, 3.85, 3.45)):
        rot = (0, 0, 90) if k % 2 else (0, 0, 0)
        m.box(f"ArmL__link{k}", size=(0.16, 0.36, 0.5), at=(2.95, -0.62, z), role="metalDark" if k % 2 else "metal", chamfer=0.04, rot=rot)
    # Deux feux follets
    wisp(m, "Wisp1", (3.7, -1.3, 7.6))
    wisp(m, "Wisp2", (-3.5, -0.9, 5.4))
    return m


def headless_rider():
    # Cavalier sans tête (Céleste) : féroce. Un chevalier en armure noire à liserés violets, sans tête : une flamme
    # violette sort de son col (RiderGlowA). Il tient sa tête sous le bras gauche, dans un heaume fermé à panache ;
    # sa visière (Visor) se relève pour rugir et montre deux yeux qui brillent (ArmLGlowA), la fente de la visière
    # brille aussi (VisorGlowA). Une épée dans la main droite, une rune violette sur la lame (ArmRGlowA). Cape en
    # lambeaux. Il monte un cheval cauchemar chibi, noir et trapu : yeux et naseaux rouges qui brillent, sourcils
    # froncés (HeadGlowA), chanfrein d'armure, toupet (HeadGlowB), crinière (BodyGlowA), queue (TailGlowA) et sabots
    # (Leg…GlowA) en flammes violettes ; selle, caparaçon violet et plastron d'armure. Massif : cheval large et lourd,
    # armure carrée. Aura : brume violette aux sabots (Leg…GlowB), feux follets qui tournent autour de lui (Wisp1–4),
    # braises qui montent de l'armure (Ember1–5)
    m = new("HeadlessRider", **RIDER)
    # Cheval : corps large et lourd, cou épais qui monte en penchant vers l'avant
    m.box("Body__barrel", size=(4.4, 5.8, 3.4), at=(0, 0.7, 4.4), role="coat", chamfer=0.85)
    m.box("Body__neck", size=(2.6, 2.5, 3.3), at=(0, -2.45, 6.7), role="coat", chamfer=0.8, rot=(24, 0, 0))
    m.box("Body__chest", size=(3.8, 1.8, 2.8), at=(0, -2.0, 4.85), role="coat", chamfer=0.8)
    m.box("Body__peytral", size=(3.8, 0.4, 1.7), at=(0, -2.95, 4.8), role="armor", chamfer=0.2)
    m.box("Body__peytralTrim", size=(3.9, 0.45, 0.25), at=(0, -2.95, 4.0), role="trim", chamfer=0.06)
    m.box("Body__peytralGem", size=(0.6, 0.2, 0.6), at=(0, -3.18, 4.9), role="trim", chamfer=0.08, rot=(0, 45, 0))
    # Selle et caparaçon violet qui tombe sur les flancs, liseré en bas
    m.box("Body__saddle", size=(3.0, 2.6, 0.5), at=(0, 0.5, 6.15), role="leather", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__cloth{side}", size=(0.2, 3.4, 2.0), at=(s * 2.24, 0.8, 4.95), role="cloth", chamfer=0.05)
        m.box(f"Body__clothTrim{side}", size=(0.26, 3.5, 0.25), at=(s * 2.26, 0.8, 4.0), role="trim", chamfer=0.05)
    # Crinière en flammes sur le haut du cou
    for k, (y, z) in enumerate(((-2.8, 8.3), (-2.3, 7.55), (-1.8, 6.8), (-1.3, 6.05))):
        m.beam(f"BodyGlowA__mane{k}", start=(0, y + 0.4, z - 0.3), end=(0, y + 1.6, z + 1.25), role="flame", width=1.05, depth=1.05, taper=0.2, chamfer=0.14)
    # Tête : courte et ronde (chibi), museau sombre, chanfrein d'armure, oreilles pointues
    m.box("Head__main", size=(2.8, 3.2, 2.6), at=(0, -4.0, 8.6), role="coat", chamfer=0.85)
    m.box("Head__muzzle", size=(2.0, 1.6, 1.6), at=(0, -5.9, 7.8), role="muzzle", chamfer=0.45)
    m.box("Head__chanfron", size=(0.7, 0.26, 1.8), at=(0, -5.62, 8.95), role="armor", chamfer=0.08)
    m.box("Head__chanfronTrim", size=(0.34, 0.3, 0.34), at=(0, -5.65, 9.3), role="trim", chamfer=0.05, rot=(0, 45, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.7, 0.22, 0.45), at=(s * 0.82, -5.62, 9.05), role="eye", chamfer=0.06, rot=(0, s * 12, 0))
        m.box(f"Head__brow{side}", size=(0.95, 0.26, 0.24), at=(s * 0.82, -5.68, 9.5), role="muzzle", chamfer=0.05, rot=(0, s * 22, 0))
        m.box(f"HeadGlowA__nostril{side}", size=(0.38, 0.22, 0.32), at=(s * 0.48, -6.72, 8.05), role="eye", chamfer=0.05)
        m.prism(f"Head__ear{side}", radius=0.55, height=1.2, at=(s * 0.9, -3.4, 10.15), role="coat", sides=4, turn=45, taper=0.25, rot=(0, s * 15, 0))
    m.beam("HeadGlowB__forelock", start=(0, -3.85, 9.6), end=(0, -3.3, 10.9), role="flame", width=0.75, depth=0.75, taper=0.2, chamfer=0.12)
    # Pattes : courtes, épaisses et lourdes, gros sabot sombre, flammes autour du paturon, brume violette au sol
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -1.4), ("B", 2.8)):
            name = f"Leg{leg}{side}"
            m.box(f"{name}__shin", size=(1.45, 1.2, 2.9), at=(s * 1.5, y, 2.0), role="coat", chamfer=0.28)
            m.box(f"{name}__hoof", size=(1.7, 1.3, 0.62), at=(s * 1.5, y - 0.04, 0.31), role="hoof", chamfer=0.15)
            m.box(f"{name}GlowA__ring", size=(1.66, 1.28, 0.4), at=(s * 1.5, y, 0.8), role="flame", chamfer=0.12)
            m.beam(f"{name}GlowA__lick", start=(s * 2.0, y + 0.3, 0.75), end=(s * 2.3, y + 0.7, 1.75), role="flame", width=0.5, depth=0.5, taper=0.2, chamfer=0.07)
            # Brume sur les côtés du sabot : devant ou derrière, elle passerait sous le sol quand la patte bascule
            for k, (dx, dy) in enumerate(((1.0, -0.2), (0.95, 0.4), (-0.95, 0.1))):
                m.box(f"{name}GlowB__mist{k}", size=(0.7, 0.55, 0.42), at=(s * (1.5 + dx), y + dy, 0.32), role="mistV", chamfer=0.18, rot=(0, 0, 20 * k))
    # Queue en flammes qui flotte en arrière
    m.beam("Tail__root", start=(0, 3.3, 5.3), end=(0, 3.9, 4.85), role="coat", width=0.75, depth=0.75, chamfer=0.18)
    m.beam("TailGlowA__flameA", start=(0, 3.75, 5.0), end=(0, 5.9, 6.6), role="flame", width=1.0, depth=1.0, taper=0.2, chamfer=0.14)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"TailGlowA__flame{side}", start=(0, 3.8, 4.85), end=(s * 0.65, 6.0, 4.75), role="flame", width=0.75, depth=0.75, taper=0.2, chamfer=0.12)
    # Cavalier : jambes de part et d'autre du cheval, bottes d'armure
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Rider__thigh{side}", size=(1.1, 1.9, 1.1), at=(s * 2.3, -0.2, 5.95), role="armor", chamfer=0.25)
        m.box(f"Rider__knee{side}", size=(1.1, 0.55, 0.65), at=(s * 2.38, -1.1, 5.75), role="trim", chamfer=0.1)
        m.box(f"Rider__shin{side}", size=(1.05, 1.05, 2.0), at=(s * 2.45, -0.85, 4.55), role="armor", chamfer=0.22)
        m.box(f"Rider__boot{side}", size=(1.15, 1.55, 0.75), at=(s * 2.5, -1.12, 3.45), role="armorLight", chamfer=0.2)
    # Torse d'armure carré : jupe de plaques, ceinture, arête violette, col d'où sort une grosse flamme
    m.box("Rider__faulds", size=(3.9, 2.8, 0.95), at=(0, 0.5, 6.5), role="armor", chamfer=0.25)
    m.box("Rider__torso", size=(3.9, 2.7, 3.0), at=(0, 0.5, 8.15), role="armor", chamfer=0.55)
    m.box("Rider__belt", size=(4.0, 2.8, 0.42), at=(0, 0.5, 7.0), role="leather", chamfer=0.08)
    m.box("Rider__buckle", size=(0.65, 0.2, 0.55), at=(0, -0.92, 7.0), role="trim", chamfer=0.06)
    m.box("Rider__ridge", size=(0.4, 0.2, 1.9), at=(0, -0.88, 8.35), role="trim", chamfer=0.06)
    m.box("Rider__gorget", size=(2.3, 2.3, 0.55), at=(0, 0.5, 9.85), role="armorLight", chamfer=0.24)
    m.prism("RiderGlowA__flame", radius=1.2, height=1.7, at=(0, 0.5, 10.7), role="flame", sides=6, turn=0, taper=0.6)
    m.beam("RiderGlowA__tongue", start=(0, 0.5, 11.2), end=(0.12, 0.75, 13.0), role="flame", width=1.2, depth=1.2, taper=0.15, chamfer=0.14)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"RiderGlowA__lick{side}", start=(s * 0.45, 0.5, 10.9), end=(s * 1.15, 0.65, 12.35), role="flame", width=0.8, depth=0.8, taper=0.15, chamfer=0.1)
        m.beam(f"RiderGlowA__back{side}", start=(s * 0.3, 0.9, 10.9), end=(s * 0.5, 1.6, 12.0), role="flame", width=0.6, depth=0.6, taper=0.15, chamfer=0.08)
    # Cape en lambeaux dans le dos
    m.box("Rider__cape", size=(3.6, 0.32, 3.2), at=(0, 1.95, 8.0), role="clothDark", chamfer=0.08)
    for k, x in enumerate((-1.2, 0.0, 1.2)):
        m.box(f"Rider__tatter{k}", size=(1.0, 0.3, 1.1 + 0.3 * (k % 2)), at=(x, 1.97, 6.0 - 0.15 * (k % 2)), role="clothDark", chamfer=0.06)
    # Bras : grosses épaulières, bras d'armure, gantelets
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__pauldron", size=(2.2, 2.3, 1.5), at=(s * 2.35, 0.5, 9.4), role="armor", chamfer=0.45)
        m.box(f"{arm}__pauldronTrim", size=(2.25, 2.35, 0.3), at=(s * 2.4, 0.5, 8.75), role="trim", chamfer=0.06)
        m.box(f"{arm}__spike", size=(0.5, 0.5, 0.7), at=(s * 2.6, 0.5, 10.35), role="trim", chamfer=0.1, rot=(0, 0, 45))
    m.beam("ArmL__upper", start=(2.15, 0.5, 8.9), end=(3.05, 0.9, 7.4), role="armor", width=0.95, depth=0.95, chamfer=0.22)
    m.beam("ArmL__fore", start=(3.1, 0.9, 7.4), end=(3.45, -1.45, 9.1), role="armor", width=0.9, depth=0.9, chamfer=0.22)
    m.box("ArmL__gauntlet", size=(1.0, 1.05, 0.95), at=(3.45, -1.6, 9.1), role="armorLight", chamfer=0.22)
    # Sa tête sous le bras : heaume fermé à panache, visage dans le noir derrière la visière
    hx, hy, hz = 3.4, -0.75, 7.0
    m.prism("ArmL__helm", radius=1.5, height=2.4, at=(hx, hy, hz), role="armor", sides=8, turn=0, taper=1.0)
    m.prism("ArmL__dome", radius=1.45, height=0.8, at=(hx, hy, hz + 1.6), role="armor", sides=8, turn=0, taper=0.6)
    m.box("ArmL__crest", size=(0.34, 2.4, 0.5), at=(hx, hy, hz + 2.1), role="trim", chamfer=0.08)
    m.beam("ArmL__plume", start=(hx, hy + 0.25, hz + 2.15), end=(hx, hy + 2.35, hz + 2.9), role="plume", width=0.7, depth=0.7, taper=0.5, chamfer=0.15)
    m.box("ArmL__face", size=(2.0, 0.14, 1.4), at=(hx, -2.07, hz - 0.1), role="hole")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"ArmLGlowA__eye{side}", size=(0.48, 0.14, 0.36), at=(hx + s * 0.5, -2.08, hz + 0.2), role="slit", rot=(0, s * 12, 0))
    m.box("Visor__plate", size=(2.5, 0.34, 1.55), at=(hx, -2.22, hz - 0.1), role="armorLight", chamfer=0.1)
    m.box("VisorGlowA__slit", size=(1.8, 0.4, 0.24), at=(hx, -2.24, hz + 0.2), role="slit")
    for k in range(3):
        m.box(f"Visor__vent{k}", size=(0.18, 0.4, 0.5), at=(hx - 0.45 + 0.45 * k, -2.24, hz - 0.45), role="hole")
    # Épée dans la main droite, pointe en l'air, rune violette sur la lame
    m.beam("ArmR__upper", start=(-2.15, 0.5, 8.9), end=(-3.0, 0.2, 7.6), role="armor", width=0.95, depth=0.95, chamfer=0.22)
    m.beam("ArmR__fore", start=(-3.0, 0.2, 7.6), end=(-3.15, -1.4, 8.1), role="armor", width=0.9, depth=0.9, chamfer=0.22)
    m.box("ArmR__gauntlet", size=(1.0, 1.05, 0.95), at=(-3.15, -1.55, 8.2), role="armorLight", chamfer=0.22)
    m.beam("ArmR__grip", start=(-3.15, -1.6, 7.4), end=(-3.15, -1.75, 8.9), role="leather", width=0.36, depth=0.36)
    m.box("ArmR__pommel", size=(0.55, 0.55, 0.5), at=(-3.15, -1.57, 7.25), role="trim", chamfer=0.12)
    m.box("ArmR__guard", size=(2.1, 0.45, 0.42), at=(-3.15, -1.77, 9.0), role="armorLight", chamfer=0.1)
    m.beam("ArmR__blade", start=(-3.15, -1.8, 9.1), end=(-3.15, -2.9, 13.4), role="steel", width=0.9, depth=0.26, taper=0.35, chamfer=0.06)
    m.beam("ArmRGlowA__rune", start=(-3.15, -1.86, 9.5), end=(-3.15, -2.6, 12.2), role="flame", width=0.24, depth=0.34)
    # Aura : feux follets violets à cœur blanc, et braises cachées dans le torse
    for piece, (x, y, z) in RIDER_WISPS.items():
        m.box(f"{piece}__core", size=(0.5, 0.5, 0.5), at=(x, y, z), role="white")
        m.box(f"{piece}GlowA__flame", size=(1.25, 1.25, 1.35), at=(x, y, z), role="flame", chamfer=0.4)
        m.beam(f"{piece}GlowA__tip", start=(x, y, z + 0.5), end=(x + 0.12, y + 0.1, z + 1.75), role="flame", width=0.8, depth=0.8, taper=0.2, chamfer=0.14)
    for piece, (x, y, z) in RIDER_EMBERS.items():
        m.box(f"{piece}__core", size=(0.25, 0.25, 0.25), at=(x, y, z), role="white")
        m.box(f"{piece}GlowA__spark", size=(0.6, 0.6, 0.6), at=(x, y, z), role="spark", chamfer=0.1, rot=(45, 0, 45))
    return m


def green_jet(m, piece, start, end, wide):
    # Jet de flammes vertes, rangé dans le crâne : il gonfle, puis s'effile en pointe ; tout le cœur du jet brille en
    # néon (GlowA), deux langues sur les côtés
    def at(t, x=0.0, z=0.0):
        return tuple(a + (b - a) * t + e for a, b, e in zip(start, end, (x, 0, z)))

    for k, (t, u, w, v, role) in enumerate(((0, 0.35, 0.6, 1.0, "flameDeep"), (0.3, 0.7, 1.0, 0.7, "flame"), (0.65, 1, 0.7, 0.08, "flameLight"))):
        m.beam(f"{piece}GlowA__core{k}", start=at(t), end=at(u), role=role, width=wide * w, depth=wide * w, taper=v / w, chamfer=wide * min(w, v) * 0.24)
    for k, (x, z) in enumerate(((0.4, 0.15), (-0.4, -0.1))):
        m.beam(f"{piece}__lick{k}", start=at(0.25, x * wide * 0.3, z * wide * 0.3), end=at(0.7, x * wide * 0.8, z * wide * 0.8), role="flame", width=wide * 0.45, depth=wide * 0.45, taper=0.1, chamfer=0.06)


def vertebra(m, name, at, size, spike):
    # Une vertèbre : un bloc d'os et une petite épine dorsale
    x, y, z = at
    m.box(f"{name}", size=size, at=at, role="bone", chamfer=min(size) * 0.25)
    m.prism(f"{name}Spike", radius=size[0] * 0.32, height=spike, at=(x, y, z + size[2] / 2 + spike / 2 - 0.05), role="boneShade", sides=4, turn=45, taper=0.15)


def bone_dragon():
    # Dragon d'os (Secret) : le roi du Royaume d'ombre, féroce. Un squelette de dragon chibi en os ivoire : gros crâne
    # cornu, couronne de fer cabossée au joyau vert, flammes vertes dans les orbites (HeadGlowA), mâchoire à crocs (Jaw)
    # ; cou, dos et queue en vertèbres à épines, la queue finit en pointe de flèche qui brûle (TailTip, TailTipGlowA) ;
    # cage thoracique où bat un gros cœur de flamme verte (BodyGlowA) ; quatre pattes d'os à griffes noires ; ailes d'os
    # à la membrane violette en lambeaux (WingL, WingR). Trois jets de flammes vertes (Breath1-3) rangés dans le crâne
    # sortent quand il crache le feu
    m = new("BoneDragon", **BONE)
    # Dos : vertèbres à épines, omoplates, bassin
    for k, y in enumerate((-2.5, -1.4, -0.3, 0.8, 1.9, 3.0)):
        vertebra(m, f"Body__spine{k}", (0, y, 6.6), (1.0, 1.25, 1.0), 0.9 if k < 4 else 0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__blade{side}", size=(0.4, 1.7, 1.5), at=(s * 1.55, -1.8, 6.1), role="boneShade", chamfer=0.15, rot=(0, s * -20, 0))
    m.box("Body__pelvis", size=(2.6, 1.5, 1.2), at=(0, 3.0, 5.9), role="bone", chamfer=0.35)
    # Cage thoracique : côtes qui descendent des vertèbres jusqu'au sternum, le cœur de flamme dedans
    for k, y in enumerate((-2.0, -1.0, 0.0, 1.0)):
        for side, s in (("L", 1), ("R", -1)):
            m.beam(f"Body__rib{k}{side}a", start=(s * 0.4, y, 6.5), end=(s * 2.2, y - 0.1, 5.4), role="bone", width=0.5, depth=0.5, chamfer=0.12)
            m.beam(f"Body__rib{k}{side}b", start=(s * 2.2, y - 0.1, 5.5), end=(s * 0.45, y - 0.3, 3.45), role="bone", width=0.5, depth=0.5, chamfer=0.12)
    m.box("Body__sternum", size=(1.1, 3.9, 0.75), at=(0, -0.75, 3.4), role="boneShade", chamfer=0.25)
    m.box("BodyGlowA__heart", size=(1.9, 1.9, 1.7), at=(0, -0.6, 4.8), role="flame", chamfer=0.45)
    for k, (x, y) in enumerate(((0.35, -0.9), (-0.4, -0.3), (0.0, 0.1))):
        m.beam(f"BodyGlowA__lick{k}", start=(x * 0.6, y, 5.3), end=(x, y + 0.2, 6.5), role="flame", width=0.8, depth=0.8, taper=0.15, chamfer=0.1)
    # Cou en vertèbres qui monte vers l'avant
    for k, (y, z) in enumerate(((-3.0, 7.2), (-3.5, 7.95), (-3.95, 8.7))):
        vertebra(m, f"Neck__v{k}", (0, y, z), (1.05, 1.15, 1.1), 0.7)
    # Crâne : gros, cornu, front bas ; orbites en fentes inclinées où brûlent des flammes vertes, sous d'épais sourcils
    # d'os froncés en V
    m.box("Head__cranium", size=(3.4, 3.4, 2.6), at=(0, -5.2, 10.3), role="bone", chamfer=0.85)
    m.box("Head__cheek", size=(3.3, 1.8, 1.3), at=(0, -5.5, 9.0), role="boneShade", chamfer=0.35)
    # Long museau du haut au-dessus d'une gueule grande ouverte : fond sombre, gorge verte qui luit au fond
    m.box("Head__snout", size=(2.8, 3.4, 1.3), at=(0, -7.6, 9.95), role="bone", chamfer=0.4)
    m.box("Head__noseRidge", size=(1.2, 2.6, 0.4), at=(0, -7.5, 10.65), role="boneShade", chamfer=0.15)
    m.box("Head__mouthBack", size=(2.5, 0.4, 1.3), at=(0, -6.4, 8.8), role="hole", chamfer=0.1)
    m.box("HeadGlowA__throat", size=(1.3, 0.14, 0.7), at=(0, -6.65, 8.75), role="flameDeep", chamfer=0.05)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthWall{side}", size=(0.3, 2.6, 1.3), at=(s * 1.12, -7.6, 8.8), role="hole", chamfer=0.05)
        m.box(f"Head__socket{side}", size=(1.25, 0.2, 0.75), at=(s * 0.9, -6.88, 10.8), role="hole", chamfer=0.1, rot=(0, s * -22, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.8, 0.24, 0.3), at=(s * 0.92, -6.92, 10.76), role="flame", chamfer=0.06, rot=(0, s * -22, 0))
        m.beam(f"HeadGlowA__wisp{side}", start=(s * 1.3, -6.85, 10.95), end=(s * 1.6, -6.5, 11.7), role="flame", width=0.38, depth=0.3, taper=0.2, chamfer=0.05)
        m.box(f"Head__brow{side}", size=(1.55, 0.55, 0.45), at=(s * 0.85, -6.92, 11.2), role="boneShade", chamfer=0.1, rot=(0, s * -28, 0))
        m.box(f"Head__nostril{side}", size=(0.45, 0.2, 0.25), at=(s * 0.45, -9.3, 10.2), role="hole", chamfer=0.05, rot=(0, s * -20, 0))
        # Cornes qui partent en arrière
        m.beam(f"Head__horn{side}", start=(s * 1.15, -4.6, 11.3), end=(s * 1.75, -2.6, 12.8), role="boneShade", width=0.75, depth=0.75, taper=0.25, chamfer=0.15)
        m.beam(f"Head__hornTip{side}", start=(s * 1.72, -2.75, 12.7), end=(s * 1.8, -2.1, 13.4), role="boneDark", width=0.32, depth=0.32, taper=0.2, chamfer=0.05)
        # Crocs du haut : une rangée devant, deux gros crocs sur les côtés
        for k, (x, y) in enumerate(((0.4, -9.0), (0.85, -8.95), (1.25, -8.1), (1.25, -7.3))):
            m.prism(f"Head__fang{side}{k}", radius=0.17, height=0.6, at=(s * x, y, 9.02), role="bone", sides=4, turn=45, taper=0.15, rot=(180, 0, 0))
        m.prism(f"Head__canine{side}", radius=0.27, height=1.0, at=(s * 1.1, -8.7, 8.85), role="bone", sides=4, turn=45, taper=0.12, rot=(180, 0, 0))
    # Couronne de fer cabossée, quatre pointes, joyau vert devant
    m.prism("Head__crown", radius=1.3, height=0.7, at=(0, -4.9, 11.75), role="iron", sides=8, turn=0, taper=1.0)
    for k in range(4):
        a = math.radians(k * 90 + 45)
        m.prism(f"Head__crownPoint{k}", radius=0.3, height=0.7, at=(math.cos(a) * 0.95, -4.9 + math.sin(a) * 0.95, 12.45), role="iron", sides=4, turn=45, taper=0.15, rot=(0, 8 if k == 1 else 0, 0))
    m.box("Head__crownBand", size=(2.6, 2.6, 0.2), at=(0, -4.9, 11.5), role="ironDark", chamfer=0.05)
    m.box("HeadGlowA__crownGem", size=(0.5, 0.2, 0.5), at=(0, -6.12, 11.8), role="flame", chamfer=0.08, rot=(0, 45, 0))
    # Mâchoire du bas, grande ouverte, crocs vers le haut
    m.box("Jaw__bone", size=(2.6, 3.3, 0.75), at=(0, -7.55, 7.85), role="bone", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__hinge{side}", size=(0.5, 1.0, 1.1), at=(s * 1.3, -5.9, 8.35), role="boneShade", chamfer=0.15)
        for k, (x, y) in enumerate(((0.5, -8.95), (1.1, -7.6))):
            m.prism(f"Jaw__fang{side}{k}", radius=0.16, height=0.55, at=(s * x, y, 8.45), role="bone", sides=4, turn=45, taper=0.15)
        m.prism(f"Jaw__canine{side}", radius=0.23, height=0.85, at=(s * 1.05, -8.2, 8.58), role="bone", sides=4, turn=45, taper=0.12)
    # Trois jets de feu rangés dans le crâne
    green_jet(m, "Breath1", (0, -4.0, 10.1), (0, -6.7, 10.1), 2.0)
    green_jet(m, "Breath2", (0, -4.0, 10.15), (0, -6.6, 10.15), 2.3)
    green_jet(m, "Breath3", (0, -4.1, 10.2), (0, -6.5, 10.2), 1.9)
    # Pattes d'os : deux os, un nœud au genou, pied à trois griffes noires
    for side, s in (("L", 1), ("R", -1)):
        for leg, y, knee in (("F", -1.8, -0.35), ("B", 2.9, 0.55)):
            name = f"Leg{leg}{side}"
            m.beam(f"{name}__upper", start=(s * 1.9, y, 5.7), end=(s * 2.05, y + knee, 3.0), role="bone", width=0.85, depth=0.85, chamfer=0.2)
            m.box(f"{name}__knee", size=(1.1, 1.1, 0.9), at=(s * 2.05, y + knee, 3.0), role="boneShade", chamfer=0.3)
            m.beam(f"{name}__lower", start=(s * 2.05, y + knee, 3.0), end=(s * 2.05, y - 0.1, 0.45), role="bone", width=0.75, depth=0.75, chamfer=0.18)
            fx, fy = s * 2.05, y - 0.35
            m.box(f"{name}__foot", size=(1.3, 1.3, 0.6), at=(fx, fy, 0.35), role="bone", chamfer=0.2)
            # Trois grosses serres recourbées en éventail : un doigt d'os, puis la griffe qui monte et retombe en pointe
            for k, ang in enumerate((-32, 0, 32)):
                dx, dy = math.sin(math.radians(ang)), -math.cos(math.radians(ang))

                def at(d, z, dx=dx, dy=dy):
                    return (fx + dx * d, fy + dy * d, z)

                m.beam(f"{name}__toe{k}", start=at(0.3, 0.4), end=at(1.05, 0.4), role="bone", width=0.42, depth=0.42, chamfer=0.1)
                m.beam(f"{name}__claw{k}", start=at(0.9, 0.4), end=at(1.75, 0.62), role="claw", width=0.42, depth=0.42, taper=0.7, chamfer=0.08)
                m.beam(f"{name}__clawTip{k}", start=at(1.65, 0.62), end=at(2.35, 0.0), role="claw", width=0.3, depth=0.3, taper=0.15, chamfer=0.05)
    # Ailes d'os à demi ouvertes, grande membrane violette déchirée entre les doigts
    for side, s in (("L", 1), ("R", -1)):
        w = f"Wing{side}"
        sh, wr = (s * 1.4, -1.5, 6.5), (s * 4.2, 0.2, 10.4)
        m.beam(f"{w}__arm", start=sh, end=wr, role="bone", width=0.65, depth=0.65, chamfer=0.16)
        m.box(f"{w}__wrist", size=(0.85, 0.85, 0.85), at=wr, role="boneShade", chamfer=0.24)
        m.prism(f"{w}__thumb", radius=0.22, height=0.7, at=(wr[0], wr[1] - 0.45, wr[2] + 0.35), role="claw", sides=4, turn=45, taper=0.15)
        tips = ((s * 7.4, 1.1, 9.4), (s * 6.8, 2.5, 7.0), (s * 5.0, 3.0, 5.4))
        for k, t in enumerate(tips):
            m.beam(f"{w}__finger{k}", start=wr, end=t, role="bone", width=0.38, depth=0.38, taper=0.55, chamfer=0.08)
        # Lambeaux de membrane : des bandes du poignet vers le bord, plus ou moins longues, en éventail
        edge = ((s * 7.0, 1.3, 9.0), (s * 7.2, 1.9, 8.1), (s * 6.6, 2.5, 7.2), (s * 6.2, 2.8, 6.2), (s * 5.0, 3.0, 5.6),
                (s * 3.6, 2.2, 5.4))
        for k, e in enumerate(edge):
            cut = (0.92, 0.7, 0.88, 0.62, 0.85, 0.75)[k]
            end = tuple(wr[i] + (e[i] - wr[i]) * cut for i in range(3))
            m.beam(f"{w}__skin{k}", start=wr, end=end, role="membrane" if k % 2 == 0 else "membraneDark", width=1.5, depth=0.12, taper=0.55, chamfer=0.04)
    # Queue en vertèbres, pointe de flèche en os qui brûle au bout
    for k, (y, z, sz) in enumerate(((3.9, 5.6, 0.95), (4.6, 5.05, 0.85), (5.3, 4.5, 0.75))):
        vertebra(m, f"Tail__v{k}", (0, y, z), (sz, sz * 1.35, sz * 1.2), 0.55)
    for k, (y, z, sz) in enumerate(((5.95, 3.95, 0.65), (6.55, 3.45, 0.55))):
        vertebra(m, f"TailTip__v{k}", (0, y, z), (sz, sz * 1.4, sz * 1.3), 0.4)
    m.prism("TailTip__spade", radius=0.75, height=1.3, at=(0, 7.25, 2.95), role="boneShade", sides=4, turn=45, taper=0.1, rot=(-125, 0, 0))
    m.beam("TailTipGlowA__flame", start=(0, 7.3, 2.95), end=(0, 7.9, 4.3), role="flame", width=0.7, depth=0.7, taper=0.15, chamfer=0.1)
    return m


BUILDERS = {
    "LittleSkeleton": little_skeleton,
    "SheetGhost": sheet_ghost,
    "StitchedZombie": stitched_zombie,
    "PumpkinScarecrow": pumpkin_scarecrow,
    "LittleVampire": little_vampire,
    "WhiteLady": white_lady,
    "HeadlessRider": headless_rider,
    "BoneDragon": bone_dragon,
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
    "StitchedZombie": {
        "Body": (0, 0, 3.4),
        "Head": (0, 0.1, 7.0),
        "ArmL": (1.75, 0, 6.2),
        "ArmR": (-1.75, 0, 6.2),
        "LegBL": (0.75, 0, 3.1),
        "LegBR": (-0.75, 0, 3.1),
    },
    "PumpkinScarecrow": {
        "Body": (0, 0, 3.4),
        "Head": (0, 0, 7.3),
        "Crow": (2.3, 0.05, 5.95),
        "ArmL": (1.6, 0, 6.15),
        "ArmR": (-1.6, 0, 6.15),
        "LegBL": (0.72, 0, 3.3),
        "LegBR": (-0.72, 0, 3.3),
    },
    "LittleVampire": {
        "Body": (0, 0, 3.4),
        "Head": (0, 0, 7.1),
        "Bat1": (-3.4, -0.6, 11.4),
        "Bat2": (0.0, 0.0, 4.9),
        "Bat3": (0.0, 0.1, 5.75),
        "Cloak": (0, 1.3, 4.0),
        "ArmL": (1.6, 0, 6.15),
        "ArmR": (-1.6, 0, 6.15),
        "LegBL": (0.72, 0, 3.3),
        "LegBR": (-0.72, 0, 3.3),
    },
    "WhiteLady": {
        "Body": (0, 0, 3.0),
        "Head": (0, 0, 7.0),
        "Jaw": (0, -2.2, 8.3),
        "ArmL": (1.5, 0, 6.3),
        "ArmR": (-1.5, 0, 6.3),
        "Wisp1": (3.7, -1.3, 7.6),
        "Wisp2": (-3.5, -0.9, 5.4),
    },
    "HeadlessRider": {
        "Body": (0, 0.7, 4.3),
        "Head": (0, -3.2, 7.9),
        "LegFL": (1.5, -1.4, 3.1),
        "LegFR": (-1.5, -1.4, 3.1),
        "LegBL": (1.5, 2.8, 3.1),
        "LegBR": (-1.5, 2.8, 3.1),
        "Tail": (0, 3.3, 5.3),
        "Rider": (0, 0.4, 6.2),
        "ArmL": (2.05, 0.5, 9.1),
        "ArmR": (-2.05, 0.5, 9.1),
        "Visor": (3.4, -0.75, 7.6),
        **RIDER_WISPS,
        **RIDER_EMBERS,
    },
    "BoneDragon": {
        "Body": (0, 0.2, 5.4),
        "Neck": (0, -2.6, 6.8),
        "Head": (0, -4.2, 9.2),
        "Jaw": (0, -5.9, 8.4),
        "Breath1": (0, -4.0, 10.1),
        "Breath2": (0, -4.0, 10.15),
        "Breath3": (0, -4.1, 10.2),
        "LegFL": (1.9, -1.8, 5.5),
        "LegFR": (-1.9, -1.8, 5.5),
        "LegBL": (1.9, 2.9, 5.5),
        "LegBR": (-1.9, 2.9, 5.5),
        "WingL": (1.4, -1.5, 6.5),
        "WingR": (-1.4, -1.5, 6.5),
        "Tail": (0, 3.5, 5.9),
        "TailTip": (0, 5.65, 4.2),
    },
}

# Pièce tenue par une autre (sinon par le corps)
PARENTS = {
    "LittleSkeleton": {"Jaw": "Head", "ArmL": "Body", "ArmR": "Body"},
    "SheetGhost": {"ArmL": "Body", "ArmR": "Body"},
    "StitchedZombie": {"ArmL": "Body", "ArmR": "Body"},
    "PumpkinScarecrow": {"ArmL": "Body", "ArmR": "Body", "Crow": "Body"},
    "LittleVampire": {"ArmL": "Body", "ArmR": "Body", "Bat1": "Body", "Bat2": "Body", "Bat3": "Body", "Cloak": "Body"},
    "WhiteLady": {"Jaw": "Head", "ArmL": "Body", "ArmR": "Body", "Wisp1": "Body", "Wisp2": "Body"},
    "HeadlessRider": {"Head": "Body", "Tail": "Body", "Rider": "Body", "ArmL": "Rider", "ArmR": "Rider", "Visor": "ArmL"},
    "BoneDragon": {"Neck": "Body", "Head": "Neck", "Jaw": "Head", "Breath1": "Head", "Breath2": "Head", "Breath3": "Head",
                   "WingL": "Body", "WingR": "Body", "Tail": "Body", "TailTip": "Tail"},
}
