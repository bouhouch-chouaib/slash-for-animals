import math
# Animaux du Désert et leurs œufs (doc 05 §3, zone hors V0), avec le kit commun tools/stud/animal_kit.py :
# voir son en-tête pour le lancer (remplacer meadow_animals.py par desert_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id>, son œuf dans ReplicatedStorage/Assets/Eggs/<Id>. Ses animations
# sont dans Config/AnimalAnims.

JERBOA = dict(
    sand=fur("#E8C48A"), back=fur("#C99A5E"), cream=fur("#FFF0D2"), pink=flat("#FF9DB5"), dark=flat("#3A2A22"),
)


def jerboa():
    # Gerboise (Peu commun) : petit rongeur du désert, assis haut sur ses longues pattes arrière, petites
    # mains repliées sur la poitrine. Tête ronde énorme (chibi), très grandes oreilles rondes roses dedans,
    # gros yeux, museau court, et une longue queue fine qui traîne derrière avec un pompon noir et blanc.
    # Sable, dos plus foncé, ventre crème
    m = new("Jerboa", **JERBOA)
    # Corps en poire, un peu penché en avant ; ventre crème, dos plus foncé
    m.box("Body__main", size=(3.8, 3.4, 4.0), at=(0, 0.3, 4.4), role="sand", chamfer=1.2)
    m.box("Body__back", size=(2.6, 0.3, 2.8), at=(0, 2.05, 4.6), role="back", chamfer=0.3)
    m.box("Body__belly", size=(2.4, 0.3, 3.0), at=(0, -1.45, 4.2), role="cream", chamfer=0.3)
    # Tête : grosse et ronde, museau court crème, truffe rose
    m.box("Head__main", size=(4.4, 3.8, 3.8), at=(0, -0.6, 8.2), role="sand", chamfer=1.1)
    m.box("Head__snout", size=(2.0, 1.2, 1.4), at=(0, -2.9, 7.6), role="cream", chamfer=0.45, taper=0.8)
    m.box("Head__nose", size=(0.6, 0.3, 0.4), at=(0, -3.55, 7.95), role="pink", chamfer=0.1)
    m.box("Head__mouth", size=(0.7, 0.2, 0.18), at=(0, -3.52, 7.3), role="dark")
    eyes(m, 1.15, -2.5, 8.55, w=1.05, h=1.3)
    for side, s in (("L", 1), ("R", -1)):
        # Très grandes oreilles rondes, tournées vers l'avant, un peu écartées, roses dedans
        m.box(f"Ear{side}__main", size=(2.5, 0.7, 2.5), at=(s * 1.75, 0.0, 10.7), role="sand", chamfer=1.0, rot=(0, s * 28, 0))
        m.box(f"Ear{side}__in", size=(1.6, 0.2, 1.6), at=(s * 1.76, -0.4, 10.75), role="pink", chamfer=0.7, rot=(0, s * 28, 0))
        # Petites mains repliées sur la poitrine
        m.box(f"Arm{side}__main", size=(0.7, 0.7, 1.6), at=(s * 0.9, -1.7, 5.4), role="sand", chamfer=0.2, rot=(-30, 0, 0))
        m.box(f"Arm{side}__paw", size=(0.8, 0.8, 0.5), at=(s * 0.9, -2.2, 4.75), role="cream", chamfer=0.15)
        # Longues pattes arrière : grosse cuisse, tibia, long pied à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.6, 2.6, 2.6), at=(s * 1.9, 0.6, 2.3), role="sand", chamfer=0.7)
        m.box(f"LegB{side}__shin", size=(1.0, 1.0, 1.0), at=(s * 1.75, 1.0, 0.9), role="sand", chamfer=0.25)
        m.box(f"LegB{side}__foot", size=(1.2, 3.8, 0.6), at=(s * 1.6, -0.8, 0.3), role="cream", chamfer=0.2)
    # Longue queue fine qui traîne au sol derrière, pompon noir au bout blanc
    m.beam("Tail__base", start=(0, 1.5, 3.1), end=(0, 3.8, 1.3), role="sand", width=0.6, depth=0.6, taper=0.85)
    m.beam("Tail__mid", start=(0, 3.7, 1.35), end=(0, 5.6, 0.5), role="sand", width=0.5, depth=0.5, taper=0.9)
    m.box("Tail__tuft", size=(0.9, 1.3, 0.9), at=(0, 6.2, 0.5), role="dark", chamfer=0.3)
    m.box("Tail__tip", size=(1.0, 0.9, 1.0), at=(0, 7.0, 0.5), role="white", chamfer=0.35)
    return m


def jerboa_egg():
    # Œuf de la Gerboise : bas crème, haut sable, zigzag brun ; deux petites oreilles rondes roses dessus
    m = new("JerboaEgg", **JERBOA)
    egg(m, low="cream", high="sand", zigzag="back", spot="back")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.4, 0.45, 1.4), at=(s * 0.8, 0, 8.8), role="sand", chamfer=0.45, rot=(0, s * 14, 0))
        m.box(f"Shell__earIn{side}", size=(0.9, 0.2, 0.9), at=(s * 0.8, -0.25, 8.85), role="pink", chamfer=0.25, rot=(0, s * 14, 0))
    return m


FENNEC = dict(
    cream=fur("#F3DDB0"), pale=fur("#FFF4DE"), back=fur("#D9B47A"), brown=fur("#B8864E"), pink=flat("#FF9DB5"),
    dark=flat("#2E2420"),
)


def fennec():
    # Fennec (Rare) : petit renard du désert, assis sur son arrière-train, pattes avant droites, tête haute
    # avec deux oreilles immenses, plus hautes que sa tête, roses dedans. Crème pâle (et non roux comme le
    # Renard de la Prairie), poitrail et museau blancs, queue touffue enroulée au sol autour de ses pattes,
    # bout noir
    m = new("Fennec", **FENNEC)
    # Corps : croupe posée au sol, buste droit, poitrail blanc
    m.box("Body__haunch", size=(4.4, 3.6, 2.8), at=(0, 1.2, 1.6), role="cream", chamfer=1.0)
    m.box("Body__main", size=(3.6, 3.0, 4.2), at=(0, 0.0, 4.2), role="cream", chamfer=1.0, rot=(10, 0, 0))
    m.box("Body__back", size=(2.4, 0.3, 2.8), at=(0, 1.55, 4.6), role="back", chamfer=0.3, rot=(10, 0, 0))
    m.box("Body__chest", size=(2.4, 0.3, 3.0), at=(0, -1.55, 4.1), role="pale", chamfer=0.3, rot=(10, 0, 0))
    # Tête : ronde, museau fin blanc, truffe noire, joues blanches
    m.box("Head__main", size=(4.0, 3.4, 3.4), at=(0, -0.9, 7.8), role="cream", chamfer=1.0)
    m.box("Head__muzzle", size=(1.8, 1.4, 1.2), at=(0, -3.2, 7.2), role="pale", chamfer=0.35, taper=0.7)
    m.box("Head__nose", size=(0.6, 0.3, 0.4), at=(0, -3.88, 7.42), role="dark", chamfer=0.08)
    m.box("Head__mouth", size=(0.7, 0.2, 0.18), at=(0, -3.86, 6.95), role="dark")
    eyes(m, 1.1, -2.6, 8.25, w=0.95, h=1.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(1.1, 0.3, 1.0), at=(s * 1.3, -2.62, 7.05), role="pale", chamfer=0.12)
        # Oreilles immenses : larges à la base, pointues, tournées vers l'avant, un peu écartées
        lean = (0, s * 22, 0)
        m.box(f"Ear{side}__main", size=(2.8, 0.7, 4.6), at=(s * 2.1, -0.5, 11.3), role="cream", chamfer=0.25, taper=0.3, rot=lean)
        m.box(f"Ear{side}__in", size=(1.8, 0.2, 3.4), at=(s * 2.06, -0.9, 11.1), role="pink", chamfer=0.15, taper=0.3, rot=lean)
        # Pattes avant droites, pattes blanches
        m.box(f"LegF{side}__leg", size=(0.9, 0.9, 3.6), at=(s * 1.0, -1.3, 2.0), role="cream", chamfer=0.2)
        m.box(f"LegF{side}__paw", size=(1.0, 1.2, 0.5), at=(s * 1.0, -1.5, 0.25), role="pale", chamfer=0.15)
        # Cuisses arrière pliées sur les côtés de la croupe, pieds à plat vers l'avant
        m.box(f"LegB{side}__thigh", size=(1.2, 2.6, 2.2), at=(s * 2.2, 1.0, 1.4), role="cream", chamfer=0.5)
        m.box(f"LegB{side}__foot", size=(1.1, 2.0, 0.5), at=(s * 1.9, -0.6, 0.25), role="pale", chamfer=0.15)
    # Queue touffue posée au sol : part de la croupe vers l'arrière, tourne et revient le long du flanc
    # gauche jusqu'aux pattes avant ; bout noir
    m.box("Tail__base", size=(2.0, 3.2, 1.8), at=(1.9, 2.7, 0.95), role="cream", chamfer=0.8, rot=(0, 0, 40))
    m.box("Tail__mid", size=(2.1, 2.8, 1.9), at=(3.4, 0.7, 0.95), role="cream", chamfer=0.8)
    m.box("Tail__tip", size=(2.0, 1.6, 1.8), at=(3.4, -1.3, 0.9), role="dark", chamfer=0.7)
    return m


def fennec_egg():
    # Œuf du Fennec : bas blanc, haut crème, zigzag brun ; deux grandes oreilles pointues roses dedans
    m = new("FennecEgg", **FENNEC)
    egg(m, low="pale", high="cream", zigzag="brown", spot="back")
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Shell__ear{side}", size=(1.4, 0.45, 2.2), at=(s * 0.85, 0, 9.2), role="cream", chamfer=0.15, taper=0.3, rot=(0, s * 16, 0))
        m.box(f"Shell__earIn{side}", size=(0.85, 0.2, 1.5), at=(s * 0.83, -0.25, 9.1), role="pink", chamfer=0.1, taper=0.3, rot=(0, s * 16, 0))
    return m


LIZARD = dict(
    sand=fur("#E3B877"), brown=fur("#A8743F"), band=fur("#6B4A2E"), cream=fur("#F6E2B8"), orange=fur("#FF8A2A"),
    red=fur("#E0402E"), yellow=flat("#FFD24A"), mouth=flat("#FF7A8A"),
)
# Collerette : une moitié par côté, en rayons (angle depuis l'arrière vers le haut, longueur). Au repos elle est
# repliée à plat contre le cou et les épaules ; l'animation la fait pivoter sur sa charnière (lacet) pour
# l'ouvrir en grand éventail tourné vers l'avant
FRILL_HINGE = (1.9, -2.5, 3.3)
FRILL_RAYS = ((-15, 2.4), (18, 2.9), (50, 3.0), (80, 2.6))


def frilled_lizard():
    # Lézard à collerette (Rare) : couché bas sur ses quatre pattes écartées, longue queue rayée au sol, tête
    # levée. Sable, dos brun à bandes sombres, ventre crème ; collerette orange à bord rouge et rayures jaunes,
    # repliée contre le cou
    m = new("FrilledLizard", **LIZARD)
    # Corps long et plat, bandes sombres sur le dos
    m.box("Body__main", size=(3.4, 5.2, 2.2), at=(0, 0.5, 2.0), role="sand", chamfer=0.8)
    m.box("Body__back", size=(2.4, 4.6, 0.3), at=(0, 0.5, 3.12), role="brown", chamfer=0.3)
    for i, y in enumerate((-1.1, 0.6, 2.3)):
        m.box(f"Body__band{i}", size=(2.6, 0.6, 0.3), at=(0, y, 3.22), role="band", chamfer=0.1)
    m.box("Body__belly", size=(2.6, 4.4, 0.3), at=(0, 0.5, 0.92), role="cream", chamfer=0.2)
    # Tête : cou épais, crâne plat, museau long ; la mâchoire du bas s'ouvre (joint Jaw)
    m.box("Head__neck", size=(2.6, 1.6, 2.0), at=(0, -2.4, 2.6), role="sand", chamfer=0.6)
    m.box("Head__main", size=(2.8, 2.6, 1.9), at=(0, -3.9, 3.1), role="sand", chamfer=0.7)
    m.box("Head__top", size=(2.0, 2.0, 0.3), at=(0, -3.8, 4.08), role="brown", chamfer=0.2)
    m.box("Head__snout", size=(2.0, 1.6, 0.9), at=(0, -5.7, 2.85), role="sand", chamfer=0.35, taper=0.8)
    for s in (1, -1):
        m.box(f"Head__nostril{s}", size=(0.25, 0.2, 0.2), at=(s * 0.45, -6.45, 3.0), role="band")
    m.box("Head__mouthIn", size=(1.7, 1.6, 0.35), at=(0, -5.5, 2.3), role="mouth", chamfer=0.1)
    m.box("Jaw__main", size=(1.9, 2.0, 0.5), at=(0, -5.5, 1.95), role="cream", chamfer=0.2, taper=0.85)
    eyes(m, 0.95, -5.2, 3.6, w=0.85, h=0.95)
    for side, s in (("L", 1), ("R", -1)):
        hx, hy, hz = FRILL_HINGE
        # Collerette repliée : chaque rayon part de la charnière vers l'arrière ; plaque rouge (bord) en
        # dedans, orange au milieu, rayure jaune dehors
        for i, (deg, length) in enumerate(FRILL_RAYS):
            a = math.radians(deg)
            mid = 0.35 + length / 2
            at = (s * hx, hy + math.cos(a) * mid, hz + math.sin(a) * mid)
            m.box(f"Frill{side}__rim{i}", size=(0.2, length + 0.5, 1.55), at=(at[0] - s * 0.12, at[1], at[2]), role="red", chamfer=0.08, rot=(deg, 0, 0))
            m.box(f"Frill{side}__fan{i}", size=(0.2, length, 1.15), at=(at[0] + s * 0.05, at[1], at[2]), role="orange", chamfer=0.08, rot=(deg, 0, 0))
            m.box(f"Frill{side}__stripe{i}", size=(0.12, length * 0.75, 0.3), at=(at[0] + s * 0.2, at[1], at[2]), role="yellow", rot=(deg, 0, 0))
        m.box(f"Frill{side}__hinge", size=(0.5, 0.9, 1.4), at=(s * (hx - 0.15), hy + 0.2, hz), role="orange", chamfer=0.15)
        # Pattes écartées sur les côtés, coudées vers le bas, doigts clairs
        for leg, y in (("F", -1.0), ("B", 2.4)):
            m.box(f"Leg{leg}{side}__upper", size=(1.8, 1.0, 0.9), at=(s * 2.35, y, 1.55), role="sand", chamfer=0.25)
            m.box(f"Leg{leg}{side}__lower", size=(0.9, 0.9, 1.4), at=(s * 3.0, y, 0.85), role="sand", chamfer=0.2)
            m.box(f"Leg{leg}{side}__foot", size=(1.3, 1.5, 0.35), at=(s * 3.1, y - 0.3, 0.18), role="cream", chamfer=0.1)
    # Queue longue et fine, posée au sol, bandes sombres
    m.beam("Tail__base", start=(0, 2.6, 1.9), end=(0, 5.6, 0.9), role="sand", width=1.6, depth=1.2, taper=0.75)
    m.beam("Tail__mid", start=(0, 5.4, 0.95), end=(0, 8.4, 0.5), role="sand", width=1.15, depth=0.9, taper=0.7)
    m.beam("Tail__tip", start=(0, 8.3, 0.52), end=(0, 10.6, 0.35), role="band", width=0.75, depth=0.6, taper=0.5)
    for i, (y, z, w) in enumerate(((4.6, 1.45, 1.35), (6.6, 0.98, 1.05))):
        m.box(f"Tail__band{i}", size=(w, 0.5, 0.3), at=(0, y, z), role="band")
    return m


def frilled_lizard_egg():
    # Œuf du Lézard : bas crème, haut sable, zigzag brun ; petite collerette orange à bord rouge en éventail
    # derrière le haut de l'œuf
    m = new("FrilledLizardEgg", **LIZARD)
    egg(m, low="cream", high="sand", zigzag="brown", spot="band")
    for i in range(7):
        t = i * 30
        a = math.radians(t)
        r = 3.0
        at = (math.cos(a) * r, 1.3, 5.4 + math.sin(a) * r)
        m.box(f"Shell__rim{i}", size=(2.3, 0.2, 1.3), at=(at[0], 1.42, at[2]), role="red", chamfer=0.08, rot=(0, -t, 0))
        m.box(f"Shell__fan{i}", size=(1.9, 0.2, 0.95), at=at, role="orange", chamfer=0.08, rot=(0, -t, 0))
    return m


TORTOISE = dict(
    skin=fur("#9E8466"), spot=fur("#7A6046"), shell=fur("#EFC98A"), rim=fur("#8F5B30"), scute=fur("#F8DEAA"),
    cream=fur("#F6E2B8"), glow=flat("#FFB238"),
)
# Carapace en dôme : trois étages de grès qui rétrécissent (taille, hauteur du centre, arrondi), séparés par des
# rainures d'ambre lumineuses
TORTOISE_DOME = (((7.0, 8.0, 1.9), 3.35, 0.8), ((5.7, 6.7, 1.5), 4.95, 0.75), ((4.0, 4.8, 1.0), 6.05, 0.5))


def desert_tortoise():
    # Tortue du désert (Épique) : vieille tortue trapue, grosse carapace en dôme de grès sculpté (doc 05 §3).
    # Élément fantastique : des rainures et des runes d'ambre lumineuses (Neon, pièce BodyGlowA) entre les
    # plaques, comme une relique du désert. Peau sable, pattes d'éléphant aux ongles crème, bec court
    m = new("DesertTortoise", **TORTOISE)
    # Dessous et bord de la carapace
    m.box("Body__belly", size=(6.2, 7.2, 0.8), at=(0, 0, 2.0), role="cream", chamfer=0.3)
    m.box("Body__rim", size=(7.6, 8.6, 0.9), at=(0, 0, 2.45), role="rim", chamfer=0.35)
    for i, (size, z, chamfer) in enumerate(TORTOISE_DOME):
        m.box(f"Body__dome{i}", size=size, at=(0, 0, z), role="shell", chamfer=chamfer)
    # Plaques en relief sur chaque étage (prismes à six côtés, à plat)
    m.prism("Body__scuteTop", radius=1.3, height=0.3, at=(0, 0, 6.62), role="scute", sides=6, turn=30)
    for i, (x, y) in enumerate(((1.75, 1.9), (-1.75, 1.9), (1.75, -1.9), (-1.75, -1.9), (2.3, 0), (-2.3, 0), (0, 2.75), (0, -2.75))):
        m.prism(f"Body__scute{i}", radius=0.75, height=0.3, at=(x, y, 5.77), role="scute", sides=6, turn=30)
    # Rainures d'ambre : un anneau à chaque marche du dôme, qui dépasse juste de l'étage du dessus
    m.box("BodyGlowA__ring0", size=(5.85, 6.85, 0.22), at=(0, 0, 4.32), role="glow", chamfer=0.1)
    m.box("BodyGlowA__ring1", size=(4.2, 5.0, 0.2), at=(0, 0, 5.72), role="glow", chamfer=0.1)
    # Runes sur les flancs du premier étage : un trait debout et un trait couché, de chaque côté et devant
    for side, s in (("L", 1), ("R", -1)):
        for i, y in enumerate((-2.2, 0, 2.2)):
            m.box(f"BodyGlowA__rune{side}{i}a", size=(0.14, 0.22, 0.85), at=(s * 3.47, y, 3.2), role="glow")
            m.box(f"BodyGlowA__rune{side}{i}b", size=(0.14, 0.7, 0.2), at=(s * 3.47, y + 0.25 * (1 - i), 3.45 - 0.25 * i), role="glow")
    for i, x in enumerate((-1.3, 1.3)):
        m.box(f"BodyGlowA__runeF{i}", size=(0.22, 0.14, 0.85), at=(x, -3.97, 3.2), role="glow")
    # Tête : sort de sous la carapace au bout d'un cou épais ; bec court plus foncé, taches sur le crâne
    m.box("Head__neck", size=(1.9, 2.0, 1.7), at=(0, -4.6, 2.35), role="skin", chamfer=0.5)
    m.box("Head__main", size=(2.6, 2.6, 2.2), at=(0, -6.0, 2.75), role="skin", chamfer=0.75)
    m.box("Head__beak", size=(1.7, 0.6, 0.9), at=(0, -7.3, 2.25), role="spot", chamfer=0.25)
    m.box("Head__mouth", size=(1.3, 0.2, 0.16), at=(0, -7.62, 2.25), role="ink")
    m.box("Head__spotA", size=(0.9, 0.9, 0.2), at=(0.4, -5.8, 3.88), role="spot", chamfer=0.15)
    m.box("Head__spotB", size=(0.6, 0.6, 0.2), at=(-0.55, -6.4, 3.86), role="spot", chamfer=0.12)
    eyes(m, 0.72, -7.3, 3.15, w=0.75, h=0.85)
    # Pattes d'éléphant, trois ongles crème devant
    for side, s in (("L", 1), ("R", -1)):
        for leg, y in (("F", -2.7), ("B", 2.7)):
            m.box(f"Leg{leg}{side}__main", size=(1.7, 1.7, 2.1), at=(s * 2.75, y, 1.05), role="skin", chamfer=0.45)
            for k in (-1, 0, 1):
                m.box(f"Leg{leg}{side}__nail{k + 1}", size=(0.38, 0.25, 0.35), at=(s * 2.75 + k * 0.5, y - 0.85, 0.175), role="cream", chamfer=0.08)
    # Petite queue pointue
    m.box("Tail__main", size=(0.8, 1.3, 0.7), at=(0, 4.5, 1.95), role="skin", chamfer=0.25, taper=0.5)
    return m


def desert_tortoise_egg():
    # Œuf de la Tortue : bas crème, haut sable, zigzag brun. Épique : une petite carapace de grès posée sur le
    # dessus comme un chapeau, avec sa rainure ambre
    m = new("DesertTortoiseEgg", **TORTOISE)
    egg(m, low="cream", high="shell", zigzag="rim", spot="spot")
    m.box("Shell__capRim", size=(3.3, 3.3, 0.45), at=(0, 0, 7.15), role="rim", chamfer=0.2)
    m.box("Shell__capRing", size=(2.75, 2.75, 0.2), at=(0, 0, 7.45), role="glow", chamfer=0.08)
    m.box("Shell__capDome", size=(2.5, 2.5, 0.8), at=(0, 0, 7.75), role="shell", chamfer=0.35)
    m.prism("Shell__capScute", radius=0.75, height=0.25, at=(0, 0, 8.25), role="scute", sides=6, turn=30)
    return m


DROMEDARY = dict(
    sand=fur("#D9A86A"), light=fur("#F0D3A0"), dark=fur("#A8743F"), pad=flat("#7E5634"), night=fur("#26315F"),
    nightLight=fur("#3A4A86"), glow=flat("#FFF2A8"), star=flat("#FFE27A"),
)
# Bosse : un dôme à huit faces en deux troncs qui se resserrent (rayon du bas, hauteur, centre, resserrement)
DROMEDARY_HUMP = ((2.45, 1.3, 11.65, 0.7), (1.715, 0.8, 12.7, 0.45))


def hump_stars(m, name, dome, rows, role):
    # Étoiles posées à plat sur les faces penchées d'un dôme à huit faces : (tronc, numéro de face, hauteur
    # dans le tronc de -0.5 à 0.5, taille) ; le dôme est centré en (0, cy). Avec turn=22.5 les coins sont aux
    # multiples de 45°, le milieu des faces entre deux
    cy, troncs = dome
    for i, (k, n, t, size) in enumerate(rows):
        deg = n * 45 + 22.5
        r, h, z, taper = troncs[k]
        top = r * taper
        tilt = math.degrees(math.atan((r - top) * FACE / h))
        face = (r + (top - r) * (t + 0.5)) * FACE + 0.03
        a = math.radians(deg)
        at = (math.cos(a) * face, cy + math.sin(a) * face, z + t * h)
        m.box(f"{name}{i}", size=(0.1, size, size), at=at, role=role, rot=(0, -tilt, deg))


DROMEDARY_STARS = (
    (0, 0, 0.1, 0.32), (0, 1, -0.2, 0.24), (0, 2, 0.15, 0.3), (0, 3, -0.15, 0.22), (0, 4, 0.05, 0.3),
    (0, 5, -0.2, 0.26), (0, 6, 0.1, 0.24), (0, 7, -0.1, 0.28), (1, 0, 0, 0.2), (1, 3, 0.1, 0.22),
    (1, 5, -0.1, 0.18), (1, 7, 0.05, 0.2),
)


def dromedary():
    # Dromadaire (Épique) : grand, debout sur quatre longues pattes, cou en S et tête haute, paupières
    # mi-closes (un air un peu snob). Sable, museau clair et lèvre qui pend, genoux et coussinets plus
    # foncés. Élément fantastique : sa bosse est un morceau de ciel de nuit, bleu nuit parsemé d'étoiles
    # lumineuses (Neon, pièce BodyGlowA)
    m = new("Dromedary", **DROMEDARY)
    m.box("Body__main", size=(5.0, 9.0, 4.4), at=(0, 0.8, 9.0), role="sand", chamfer=1.1)
    m.box("Body__belly", size=(3.6, 6.4, 0.4), at=(0, 0.8, 6.85), role="light", chamfer=0.2)
    # Bosse de nuit : une seule bosse ronde, comme un vrai dromadaire, semée d'étoiles
    for i, (r, h, z, taper) in enumerate(DROMEDARY_HUMP):
        m.prism(f"Body__hump{i}", radius=r, height=h, at=(0, 0.8, z), role="night", sides=8, turn=22.5, taper=taper)
    m.prism("Body__humpTop", radius=0.78, height=0.2, at=(0, 0.8, 13.18), role="nightLight", sides=8, turn=22.5, taper=0.6)
    hump_stars(m, "BodyGlowA__star", (0.8, DROMEDARY_HUMP), DROMEDARY_STARS, "glow")
    m.box("BodyGlowA__starTop", size=(0.3, 0.3, 0.1), at=(0, 0.8, 13.31), role="glow", rot=(0, 0, 45))
    # Cou en S : avance en descendant un peu, puis remonte jusqu'à la tête
    m.beam("Head__neckLow", start=(0, -3.0, 11.6), end=(0, -5.7, 10.5), role="sand", width=2.1, depth=2.1, taper=0.85)
    m.box("Head__neckBend", size=(1.85, 1.9, 1.9), at=(0, -5.9, 10.7), role="sand", chamfer=0.7)
    m.beam("Head__neckHigh", start=(0, -6.1, 10.4), end=(0, -7.0, 14.4), role="sand", width=1.75, depth=1.75, taper=0.9)
    # Tête allongée, museau clair, lèvre qui pend, paupières mi-closes
    m.box("Head__main", size=(2.6, 3.6, 2.4), at=(0, -8.1, 15.0), role="sand", chamfer=0.7)
    m.box("Head__muzzle", size=(2.2, 1.9, 1.8), at=(0, -10.5, 14.5), role="light", chamfer=0.5)
    m.box("Head__lip", size=(1.8, 1.0, 0.55), at=(0, -10.6, 13.45), role="light", chamfer=0.2)
    m.box("Head__mouth", size=(1.4, 0.2, 0.15), at=(0, -11.12, 13.8), role="ink")
    eyes(m, 0.75, -9.9, 15.55, w=0.75, h=0.85)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__lid{side}", size=(0.9, 0.3, 0.42), at=(s * 0.75, -10.17, 15.85), role="sand", chamfer=0.08)
        m.box(f"Head__nostril{side}", size=(0.35, 0.2, 0.3), at=(s * 0.55, -11.45, 14.9), role="pad")
        m.box(f"Head__ear{side}", size=(0.9, 0.4, 0.55), at=(s * 1.35, -7.3, 16.05), role="sand", chamfer=0.12, rot=(0, -s * 30, 0))
        # Longues pattes : cuisse, jambe fine, genou foncé, large coussinet
        for leg, y in (("F", -2.4), ("B", 3.6)):
            m.box(f"Leg{leg}{side}__thigh", size=(1.6, 1.9, 2.8), at=(s * 1.7, y, 7.6), role="sand", chamfer=0.45)
            m.box(f"Leg{leg}{side}__shin", size=(1.0, 1.0, 6.0), at=(s * 1.7, y, 3.4), role="sand", chamfer=0.2)
            m.box(f"Leg{leg}{side}__knee", size=(1.2, 1.2, 0.7), at=(s * 1.7, y, 4.4), role="dark", chamfer=0.15)
            m.box(f"Leg{leg}{side}__foot", size=(1.6, 1.9, 0.6), at=(s * 1.7, y - 0.2, 0.3), role="pad", chamfer=0.15)
    # Queue fine qui pend, houppe foncée
    m.beam("Tail__stem", start=(0, 5.15, 10.2), end=(0, 5.6, 7.4), role="sand", width=0.45, depth=0.45)
    m.box("Tail__tuft", size=(0.8, 0.8, 1.2), at=(0, 5.65, 6.9), role="dark", chamfer=0.2)
    return m


def dromedary_egg():
    # Œuf du Dromadaire : bas crème, haut sable, zigzag brun. Épique : une petite bosse ronde de nuit étoilée
    # sur le dessus (étoiles jaunes, l'œuf est une seule pièce)
    m = new("DromedaryEgg", **DROMEDARY)
    egg(m, low="light", high="sand", zigzag="dark", spot="dark")
    egg_hump = ((1.55, 0.6, 7.75, 0.6), (0.93, 0.35, 8.22, 0.45))
    for i, (r, h, z, taper) in enumerate(egg_hump):
        m.prism(f"Shell__hump{i}", radius=r, height=h, at=(0, 0, z), role="night", sides=8, turn=22.5, taper=taper)
    hump_stars(m, "Shell__star", (0, egg_hump), ((0, 0, 0, 0.24), (0, 2, 0.1, 0.2), (0, 4, -0.1, 0.24), (0, 6, 0, 0.2), (1, 1, 0, 0.16), (1, 5, 0, 0.16)), "star")
    return m


RATTLESNAKE = dict(
    sand=fur("#D9B47A"), cream=fur("#F2DDB0"), dark=flat("#8A5A32"), rattle=flat("#E8D6A8"), tongue=flat("#E0485A"),
    glow=flat("#3FF0E0"), eggLow=fur("#F4E2BC"), eggHigh=fur("#D99A62"), eggZig=fur("#8A5A32"), snake=fur("#EDC983"),
    crystal=flat("#3FD8CC"),
)
# Spirale du corps : centre, tours, rayon et hauteur au début puis à la fin, et quand il monte (en tours)
SNAKE_CENTER = (0.0, 0.6)
SNAKE_TURNS, SNAKE_STEPS = 1.5, 18
SNAKE_R, SNAKE_Z, SNAKE_W = (2.8, 1.65), (0.85, 2.35), (1.7, 1.35)
SNAKE_RISE = (0.7, 1.05)


def coil_point(t):
    # Point de la spirale au tour t : démarre à l'arrière (+Y) et tourne vers la gauche, finit à l'avant (-Y)
    u = min(1.0, max(0.0, (t - SNAKE_RISE[0]) / (SNAKE_RISE[1] - SNAKE_RISE[0])))
    u = u * u * (3 - 2 * u)
    r = SNAKE_R[0] + (SNAKE_R[1] - SNAKE_R[0]) * u
    z = SNAKE_Z[0] + (SNAKE_Z[1] - SNAKE_Z[0]) * u
    a = math.radians(90 + 360 * t)
    return (SNAKE_CENTER[0] + math.cos(a) * r, SNAKE_CENTER[1] + math.sin(a) * r, z), u


def chain(m, name, points, role, widths, overlap=0.3):
    # Corps en segments droits qui se recouvrent un peu aux coudes
    for i in range(len(points) - 1):
        a, b = Vector(points[i]), Vector(points[i + 1])
        d = (b - a).normalized()
        w = widths[i]
        m.beam(f"{name}{i}", start=tuple(a - d * overlap), end=tuple(b + d * overlap), role=role, width=w, depth=w, chamfer=0.25)


def rattlesnake():
    # Serpent à sonnette (Légendaire) : enroulé sur lui-même, cou dressé en S, tête en flèche, langue
    # fourchue. Sable aux losanges bruns. Élément fantastique : sa sonnette est faite de cristaux turquoise
    # lumineux (Neon, TailGlowA), et de petits losanges turquoise brillent le long du dos (BodyGlowA)
    m = new("Rattlesnake", **RATTLESNAKE)
    pts, widths, flats = [], [], []
    for i in range(SNAKE_STEPS + 1):
        p, u = coil_point(SNAKE_TURNS * i / SNAKE_STEPS)
        pts.append(p)
        flats.append(u in (0.0, 1.0))
    for i in range(SNAKE_STEPS):
        t = i / (SNAKE_STEPS - 1)
        widths.append(SNAKE_W[0] + (SNAKE_W[1] - SNAKE_W[0]) * t)
    chain(m, "Body__coil", pts, "sand", widths)
    # Le creux de la spirale, rempli
    m.prism("Body__core", radius=1.6, height=2.2, at=(SNAKE_CENTER[0], SNAKE_CENTER[1], 1.1), role="sand", sides=8, turn=22.5)
    # Losanges bruns sur le dos, un sur deux avec un cœur turquoise lumineux
    for i in range(SNAKE_STEPS):
        if not (flats[i] and flats[i + 1]):
            continue
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        mid, d = (a + b) / 2, b - a
        yaw = math.degrees(math.atan2(d.y, d.x))
        top = mid.z + widths[i] / 2
        size = widths[i] * 0.5
        m.box(f"Body__diamond{i}", size=(size, size, 0.16), at=(mid.x, mid.y, top + 0.02), role="dark", rot=(0, 0, yaw + 45))
        if i % 2 == 0:
            m.box(f"BodyGlowA__gem{i}", size=(size * 0.45, size * 0.45, 0.1), at=(mid.x, mid.y, top + 0.13), role="glow", rot=(0, 0, yaw + 45))
    # Cou en S : part du bout de la spirale (à l'avant), monte, recule, puis porte la tête en avant
    neck = [pts[-1], (0.25, -1.55, 3.6), (0.1, -1.35, 5.0), (0, -0.85, 6.1), (0, -1.15, 7.0)]
    m.box("Head__join", size=(1.45, 1.45, 1.45), at=pts[-1], role="sand", chamfer=0.35)
    chain(m, "Head__neck", neck, "sand", (1.3, 1.2, 1.1, 1.05), overlap=0.25)
    # Tête en flèche, plus large derrière, museau qui s'affine
    m.box("Head__skull", size=(2.4, 1.9, 1.0), at=(0, -1.95, 7.45), role="sand", chamfer=0.28, axis="y", taper=(0.62, 0.85))
    m.box("Head__snout", size=(1.35, 0.95, 0.72), at=(0, -3.25, 7.36), role="sand", chamfer=0.2, axis="y", taper=(0.7, 0.85))
    m.box("Head__chin", size=(1.5, 2.2, 0.3), at=(0, -2.55, 7.0), role="cream", chamfer=0.1, axis="y", taper=(0.7, 1.0))
    m.box("Head__crown", size=(0.75, 0.75, 0.1), at=(0, -1.75, 7.98), role="dark", rot=(0, 0, 45))
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(0.42, 0.42, 0.42), at=(sx * 0.6, -2.72, 7.72), role="ink", chamfer=0.08)
        m.box(f"Head__shine{side}", size=(0.14, 0.1, 0.14), at=(sx * 0.6 + 0.1, -2.95, 7.83), role="white")
        m.box(f"Head__brow{side}", size=(0.55, 0.5, 0.14), at=(sx * 0.6, -2.62, 8.0), role="dark", chamfer=0.04, rot=(0, -sx * 12, 0))
        m.box(f"Head__nostril{side}", size=(0.14, 0.1, 0.12), at=(sx * 0.28, -3.7, 7.52), role="ink")
        m.box(f"Head__tongue{side}", size=(0.13, 0.5, 0.08), at=(sx * 0.12, -4.25, 7.08), role="tongue", rot=(0, 0, sx * 18))
    m.box("Head__tongue", size=(0.16, 0.6, 0.09), at=(0, -3.85, 7.08), role="tongue")
    # Queue : sort de l'arrière de la spirale, se relève, la sonnette de cristaux en l'air
    tail = [pts[0], (-1.2, 3.55, 0.95), (-2.0, 3.6, 1.7), (-2.35, 3.4, 2.8)]
    chain(m, "Tail__stem", tail, "sand", (1.4, 1.1, 0.85), overlap=0.25)
    m.box("Tail__base", size=(0.9, 0.9, 0.35), at=(-2.4, 3.38, 3.25), role="rattle", chamfer=0.12)
    for i, (z, w, h) in enumerate(((3.75, 0.95, 0.6), (4.33, 0.82, 0.55), (4.85, 0.68, 0.5), (5.3, 0.52, 0.42))):
        m.box(f"TailGlowA__bead{i}", size=(w, w * 0.8, h), at=(-2.45 - i * 0.05, 3.36 - i * 0.03, z), role="glow", chamfer=0.14)
    m.box("TailGlowA__tip", size=(0.32, 0.26, 0.4), at=(-2.65, 3.25, 5.68), role="glow", chamfer=0.1)
    return m


def rattlesnake_egg():
    # Œuf du Serpent à sonnette : un petit serpent sable en relief s'enroule autour, de la sonnette de cristal
    # (en bas, couleur simple : l'œuf est une seule pièce) jusqu'à sa tête posée sur le dessus
    m = new("RattlesnakeEgg", **RATTLESNAKE)
    egg(m, low="eggLow", high="eggHigh", zigzag="eggZig", spot=None)
    pts = []
    for i in range(13):
        t = i / 12
        z = 1.5 + t * 5.2
        a = math.radians(200 + t * 520)
        r = shell_radius(z) * FACE + 0.22
        pts.append((math.cos(a) * r, math.sin(a) * r, z))
    # Le cou rejoint le sommet, la tête regarde vers l'avant
    pts += [(pts[-1][0] * 0.45, pts[-1][1] * 0.45, 7.75), (0, 0.35, 8.05)]
    widths = [0.72 - 0.16 * i / (len(pts) - 2) for i in range(len(pts) - 1)]
    chain(m, "Shell__snake", pts, "snake", widths, overlap=0.15)
    for i in range(1, 12, 2):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        mid = (a + b) / 2
        out = Vector((mid.x, mid.y, 0)).normalized()
        m.box(f"Shell__diamond{i}", size=(0.32, 0.32, 0.32), at=tuple(mid + out * widths[i] * 0.42), role="dark", rot=(0, 0, math.degrees(math.atan2(out.y, out.x)) + 45))
    # Sonnette de cristal en bas
    bx, by, bz = pts[0]
    for i in range(3):
        w = 0.58 - i * 0.1
        m.box(f"Shell__rattle{i}", size=(w, w, 0.36), at=(bx, by, bz - 0.5 - i * 0.34), role="crystal", chamfer=0.1)
    # Tête sur le dessus
    m.box("Shell__head", size=(1.35, 1.5, 0.7), at=(0, -0.35, 8.25), role="snake", chamfer=0.18, axis="y", taper=(0.65, 0.85))
    for sx in (1, -1):
        m.box(f"Shell__eye{sx}", size=(0.26, 0.2, 0.26), at=(sx * 0.36, -0.98, 8.45), role="ink", chamfer=0.04)
        m.box(f"Shell__brow{sx}", size=(0.34, 0.3, 0.1), at=(sx * 0.36, -0.9, 8.63), role="dark")
    m.box("Shell__tongue", size=(0.12, 0.5, 0.06), at=(0, -1.25, 8.08), role="tongue")
    return m


MUMMY_CAT = dict(
    wrap=fur("#F2E0B8"), wrapDark=fur("#CFB385"), fur=flat("#2B2530"), gold=fur("#F2C14E"), goldDark=flat("#C9962E"),
    lapis=fur("#2E5FB8"), glow=flat("#3FF0E0"), night=fur("#22346E"), paint=flat("#3FD8CC"),
)


def wrap_bands(m, name, size, at, zs, role, tilt=0.0, rot=(0, 0, 0)):
    # Bandelettes en relief autour d'un bloc : une bande un peu plus large que lui à chaque hauteur, qui
    # penchent un coup d'un côté, un coup de l'autre
    for i, z in enumerate(zs):
        lean = tilt if i % 2 == 0 else -tilt
        m.box(f"{name}{i}", size=(size[0] + 0.12, size[1] + 0.12, 0.32), at=(at[0], at[1], z), role=role, chamfer=0.1, rot=(rot[0], lean, rot[2]))


def mummy_cat():
    # Chat momie (Légendaire) : assis bien droit comme une statue de temple, pattes avant serrées, queue
    # enroulée autour des pattes, menton haut. Emmailloté de bandelettes crème un peu usées, qui laissent
    # voir un pelage noir aux yeux, au bout des oreilles et de la queue. Collier d'or rayé de lapis.
    # Élément fantastique : ses yeux turquoise brillent (HeadGlowA), et un scarabée turquoise lumineux est
    # posé au centre du collier (BodyGlowA)
    m = new("MummyCat", **MUMMY_CAT)
    # Corps : croupe au sol, buste droit et fin
    m.box("Body__haunch", size=(3.6, 3.4, 2.6), at=(0, 1.2, 1.4), role="wrap", chamfer=0.9)
    m.box("Body__main", size=(2.9, 2.5, 4.6), at=(0, 0.2, 4.3), role="wrap", chamfer=0.8, rot=(6, 0, 0))
    wrap_bands(m, "Body__band", (2.9, 2.5), (0, 0.2), (3.0, 4.1, 5.2), "wrapDark", tilt=6, rot=(6, 0, 0))
    wrap_bands(m, "Body__hband", (3.6, 3.4), (0, 1.2), (1.9,), "wrapDark", tilt=4)
    # Collier d'or rayé de lapis, scarabée lumineux devant, sur un médaillon d'or
    m.prism("Body__collar", radius=1.7, height=0.6, at=(0, 0.0, 6.55), role="gold", sides=8, turn=22.5, taper=0.82)
    m.prism("Body__collarStripe", radius=1.66, height=0.16, at=(0, 0.0, 6.58), role="lapis", sides=8, turn=22.5)
    m.box("Body__medal", size=(1.2, 0.3, 1.1), at=(0, -1.62, 6.0), role="gold", chamfer=0.2)
    m.box("BodyGlowA__scarab", size=(0.62, 0.2, 0.72), at=(0, -1.82, 5.95), role="glow", chamfer=0.14)
    m.box("BodyGlowA__scarabHead", size=(0.36, 0.18, 0.24), at=(0, -1.82, 6.4), role="glow", chamfer=0.06)
    for sx in (1, -1):
        m.box(f"BodyGlowA__wing{sx}", size=(0.36, 0.14, 0.5), at=(sx * 0.48, -1.8, 6.05), role="glow", chamfer=0.06, rot=(0, -sx * 25, 0))
    # Tête : ronde, deux yeux turquoise lumineux à pupille fendue, soulignés d'un trait noir
    m.box("Head__main", size=(3.2, 2.8, 2.9), at=(0, -0.45, 8.28), role="wrap", chamfer=0.9)
    m.box("Head__band", size=(3.28, 2.88, 0.28), at=(0, -0.45, 7.55), role="wrapDark", chamfer=0.1, rot=(0, 5, 0))
    m.box("Head__muzzle", size=(1.3, 0.7, 0.85), at=(0, -2.0, 7.6), role="wrap", chamfer=0.3)
    m.box("Head__nose", size=(0.42, 0.2, 0.28), at=(0, -2.42, 7.88), role="fur", chamfer=0.06)
    m.box("Head__mouth", size=(0.55, 0.14, 0.12), at=(0, -2.38, 7.42), role="fur")
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.85, 0.2, 0.55), at=(sx * 0.72, -1.92, 8.6), role="glow", chamfer=0.1)
        m.box(f"Head__pupil{side}", size=(0.15, 0.12, 0.46), at=(sx * 0.72, -2.04, 8.6), role="fur")
        m.box(f"Head__liner{side}", size=(0.55, 0.14, 0.13), at=(sx * 1.25, -1.86, 8.38), role="fur", rot=(0, sx * 25, 0))
        # Oreilles pointues, bout et dedans noirs
        lean = (0, sx * 12, 0)
        m.box(f"Ear{side}__main", size=(1.5, 0.6, 2.2), at=(sx * 1.0, -0.3, 10.45), role="wrap", chamfer=0.15, taper=0.25, rot=lean)
        m.box(f"Ear{side}__in", size=(0.9, 0.2, 1.4), at=(sx * 0.98, -0.65, 10.3), role="fur", chamfer=0.08, taper=0.25, rot=lean)
        # Pattes avant droites et serrées, une bandelette à mi-hauteur
        m.box(f"LegF{side}__leg", size=(0.85, 0.85, 3.6), at=(sx * 0.65, -1.1, 2.0), role="wrap", chamfer=0.2)
        m.box(f"LegF{side}__band", size=(0.97, 0.97, 0.28), at=(sx * 0.65, -1.1, 2.6), role="wrapDark", chamfer=0.08, rot=(0, sx * 8, 0))
        m.box(f"LegF{side}__paw", size=(0.95, 1.15, 0.5), at=(sx * 0.65, -1.3, 0.25), role="wrap", chamfer=0.15)
        # Cuisses arrière pliées, pieds à plat
        m.box(f"LegB{side}__thigh", size=(1.1, 2.4, 2.0), at=(sx * 1.85, 1.0, 1.3), role="wrap", chamfer=0.45)
        m.box(f"LegB{side}__foot", size=(1.0, 1.8, 0.45), at=(sx * 1.6, -0.5, 0.23), role="wrap", chamfer=0.12)
    # Anneau d'or à l'oreille gauche
    m.prism("EarL__ring", radius=0.28, height=0.14, at=(1.62, -0.3, 9.75), role="gold", sides=8, rot=(90, 0, 0))
    # Queue enroulée au sol autour des pattes, par la droite, bout noir
    m.box("Tail__base", size=(1.0, 2.4, 0.9), at=(-1.35, 2.65, 0.5), role="wrap", chamfer=0.3, rot=(0, 0, -40))
    m.box("Tail__mid", size=(0.9, 2.6, 0.85), at=(-2.45, 0.6, 0.45), role="wrap", chamfer=0.3)
    m.box("Tail__band", size=(1.02, 0.3, 0.97), at=(-2.45, 0.9, 0.45), role="wrapDark", chamfer=0.08)
    m.box("Tail__tip", size=(0.85, 1.6, 0.8), at=(-1.85, -1.25, 0.42), role="fur", chamfer=0.3, rot=(0, 0, 30))
    return m


def mummy_cat_egg():
    # Œuf du Chat momie : un sarcophage bleu nuit à bandes d'or, deux oreilles de chat sur le dessus et deux
    # yeux turquoise peints (couleur simple : l'œuf est une seule pièce)
    m = new("MummyCatEgg", **MUMMY_CAT)
    egg(m, low="night", high="night", zigzag="gold", spot=None)
    for i, z in enumerate((1.3, 5.0, 6.7)):
        r = shell_radius(z)
        m.prism(f"Shell__ring{i}", radius=r + 0.1, height=0.34, at=(0, 0, z), role="gold", sides=8, turn=22.5)
    y = -shell_radius(5.85) * FACE
    for sx in (1, -1):
        m.box(f"Shell__eye{sx}", size=(0.85, 0.2, 0.6), at=(sx * 0.75, y + 0.02, 5.85), role="paint", chamfer=0.06)
        m.box(f"Shell__pupil{sx}", size=(0.16, 0.12, 0.48), at=(sx * 0.75, y - 0.08, 5.85), role="fur")
        m.box(f"Shell__ear{sx}", size=(1.3, 0.45, 1.6), at=(sx * 0.8, 0, 8.4), role="night", chamfer=0.12, taper=0.3, rot=(0, sx * 14, 0))
        m.box(f"Shell__earIn{sx}", size=(0.75, 0.2, 1.05), at=(sx * 0.79, -0.25, 8.3), role="gold", chamfer=0.08, taper=0.3, rot=(0, sx * 14, 0))
    return m


SCORPION = dict(
    shell=fur("#3A2418"), edge=fur("#5E3B22"), belly=fur("#7A5236"), joint=flat("#24160F"), amber=flat("#FF6A00"),
    fossil=flat("#5A2A08"), eggLow=fur("#E88A2A"), eggHigh=fur("#FFB54A"), eggZig=fur("#4A2C18"), sting=flat("#FFD27A"),
)
# Queue : du bout de l'abdomen, elle monte en arc au-dessus du dos et pointe le dard vers l'avant
SCORPION_TAIL = ((0, 3.3, 2.5), (0, 4.5, 3.4), (0, 5.0, 4.9), (0, 4.7, 6.4), (0, 3.7, 7.5), (0, 2.4, 7.9))
# Pattes : (y à la hanche, écart vers l'avant ou l'arrière au pied)
SCORPION_LEGS = (("F", -1.6, -1.2), ("F", -0.5, -0.4), ("B", 0.6, 0.4), ("B", 1.7, 1.2))


def amber_scorpion():
    # Scorpion d'ambre (Mythique) : bas sur huit pattes épaisses, la queue recourbée haut au-dessus du dos et
    # le dard pointé vers l'avant, deux énormes pinces tendues devant, entrouvertes. Carapace brun très foncé
    # en plaques cuirassées, crête de pointes sur le dos et la queue, yeux sous des sourcils froncés.
    # Élément fantastique : pinces et dard en ambre orange lumineux (Neon), une petite silhouette d'insecte
    # fossile dans la boule du dard ; des veines d'ambre lumineuses soulignent les plaques et trois gemmes
    # d'ambre brillent sur le dos
    m = new("AmberScorpion", **SCORPION)
    # Tête-thorax et abdomen en plaques
    m.box("Body__head", size=(3.2, 2.5, 1.6), at=(0, -2.35, 2.35), role="shell", chamfer=0.45, axis="y", taper=(0.85, 0.9))
    m.box("Body__belly", size=(2.6, 6.2, 0.6), at=(0, 0.3, 1.45), role="belly", chamfer=0.2)
    plates = ((-0.75, 3.6), (0.45, 3.7), (1.65, 3.5), (2.8, 3.0))
    for i, (y, w) in enumerate(plates):
        m.box(f"Body__plate{i}", size=(w, 1.3, 1.6), at=(0, y, 2.4), role="shell", chamfer=0.4)
        # Veine d'ambre au bord arrière de chaque plaque, et une pointe de crête au milieu
        m.box(f"BodyGlowA__vein{i}", size=(w - 0.7, 0.18, 0.14), at=(0, y + 0.6, 3.22), role="amber")
        m.box(f"Body__spike{i}", size=(0.5, 0.6, 0.7), at=(0, y + 0.1, 3.45), role="edge", chamfer=0.05, taper=0.15)
    for i, y in enumerate((-0.75, 0.45, 1.65)):
        for sx in (1, -1):
            m.box(f"BodyGlowA__gem{i}{sx}", size=(0.5, 0.5, 0.2), at=(sx * 1.0, y - 0.05, 3.22), role="amber", chamfer=0.08, rot=(0, 0, 45))
    m.box("BodyGlowA__brow", size=(2.0, 0.16, 0.14), at=(0, -2.5, 3.18), role="amber")
    # Yeux sur le devant de la tête-thorax (pièce Body : le scorpion n'a pas de tête à part), sourcils froncés
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Body__eye{side}", size=(0.66, 0.4, 0.7), at=(sx * 0.75, -3.6, 2.5), role="ink", chamfer=0.12)
        m.box(f"Body__shine{side}", size=(0.26, 0.2, 0.26), at=(sx * 0.75 - 0.14, -3.82, 2.66), role="white")
        m.box(f"Body__browPlate{side}", size=(0.95, 0.5, 0.26), at=(sx * 0.78, -3.55, 3.0), role="edge", chamfer=0.06, rot=(0, -sx * 18, 0))
    m.box("Body__mouth", size=(0.8, 0.15, 0.12), at=(0, -3.6, 1.95), role="joint")
    # Énormes pinces : bras épais, coude à pointe, puis la pince d'ambre lumineux, ouverte et dentelée
    for side, sx in (("L", 1), ("R", -1)):
        m.beam(f"Arm{side}__upper", start=(sx * 1.2, -2.7, 2.2), end=(sx * 2.6, -4.5, 2.6), role="shell", width=1.0, depth=1.0, chamfer=0.2)
        m.box(f"Arm{side}__elbow", size=(1.1, 1.1, 1.1), at=(sx * 2.6, -4.5, 2.6), role="joint", chamfer=0.25)
        m.box(f"Arm{side}__spike", size=(0.4, 0.4, 0.7), at=(sx * 2.85, -4.35, 3.35), role="edge", taper=0.15, rot=(0, -sx * 25, 0))
        m.beam(f"Forearm{side}__wrist", start=(sx * 2.6, -4.5, 2.6), end=(sx * 2.4, -5.5, 2.7), role="shell", width=0.9, depth=0.9, chamfer=0.15)
        m.box(f"Forearm{side}GlowA__palm", size=(2.0, 2.3, 1.5), at=(sx * 2.35, -6.4, 2.75), role="amber", chamfer=0.4)
        m.beam(f"Forearm{side}GlowA__outer", start=(sx * 2.85, -7.3, 2.75), end=(sx * 2.7, -9.4, 2.75), role="amber", width=0.85, depth=0.95, taper=0.35)
        m.beam(f"Forearm{side}GlowA__inner", start=(sx * 1.85, -7.3, 2.75), end=(sx * 1.15, -8.8, 2.75), role="amber", width=0.7, depth=0.85, taper=0.35)
        for j, t in enumerate((0.3, 0.6)):
            m.box(f"Forearm{side}GlowA__toothO{j}", size=(0.3, 0.3, 0.4), at=(sx * (2.85 - 0.15 * t) - sx * 0.42, -7.3 - 2.1 * t, 2.75), role="amber", rot=(0, 0, 45))
            m.box(f"Forearm{side}GlowA__toothI{j}", size=(0.26, 0.26, 0.36), at=(sx * (1.85 - 0.7 * t) + sx * 0.36, -7.3 - 1.5 * t, 2.75), role="amber", rot=(0, 0, 45))
        # Huit pattes épaisses : deux par pièce et par côté, genou haut à pointe, pied loin du corps
        for i, (leg, y, splay) in enumerate(SCORPION_LEGS):
            hip, knee, foot = (sx * 1.5, y, 2.0), (sx * 3.2, y + splay * 0.5, 3.2), (sx * 4.2, y + splay, 0.08)
            m.beam(f"Leg{leg}{side}__thigh{i}", start=hip, end=knee, role="shell", width=0.62, depth=0.62)
            m.box(f"Leg{leg}{side}__knee{i}", size=(0.72, 0.72, 0.72), at=knee, role="joint", chamfer=0.14)
            m.box(f"Leg{leg}{side}__kneeSpike{i}", size=(0.3, 0.3, 0.5), at=(knee[0], knee[1], knee[2] + 0.55), role="edge", taper=0.15)
            m.beam(f"Leg{leg}{side}__shin{i}", start=knee, end=foot, role="edge", width=0.55, depth=0.55, taper=0.6)
    # Queue en anneaux épais, une pointe de crête sur chacun, et gros dard d'ambre
    widths = (1.6, 1.5, 1.35, 1.2, 1.05)
    chain(m, "Tail__ring", SCORPION_TAIL, "shell", widths, overlap=0.2)
    for i, p in enumerate(SCORPION_TAIL[1:-1]):
        m.box(f"Tail__joint{i}", size=(widths[i + 1] + 0.12,) * 3, at=p, role="edge", chamfer=0.35)
        a, b = Vector(SCORPION_TAIL[i]), Vector(SCORPION_TAIL[i + 1])
        out = Vector((0, -(a - b).z, (a - b).y)).normalized()  # vers l'extérieur de l'arc (le dos de la queue)
        mid = (a + b) / 2 + out * (widths[i] / 2 + 0.2)
        m.box(f"Tail__spike{i}", size=(0.4, 0.4, 0.6), at=tuple(mid), role="edge", taper=0.15, rot=(math.degrees(math.atan2(-out.y, out.z)), 0, 0))
    m.box("TailGlowA__bulb", size=(1.5, 1.9, 1.5), at=(0, 1.7, 7.65), role="amber", chamfer=0.45)
    m.box("TailGlowA__barb", size=(0.6, 0.6, 1.8), at=(0, 0.75, 6.75), role="amber", taper=0.12, rot=(-40, 0, 0))
    # Petit insecte fossile pris dans l'ambre, sur les deux faces de la boule
    for sx in (1, -1):
        m.box(f"Tail__fossil{sx}", size=(0.06, 0.6, 0.36), at=(sx * 0.77, 1.75, 7.7), role="fossil")
        for j, dz in enumerate((-0.25, 0.25)):
            m.box(f"Tail__fossilLeg{sx}{j}", size=(0.06, 0.14, 0.36), at=(sx * 0.77, 1.75, 7.7 + dz * 1.5), role="fossil", rot=(25 if dz > 0 else -25, 0, 0))
    return m


def amber_scorpion_egg():
    # Œuf du Scorpion d'ambre : ambre orange doré, zigzag brun foncé, silhouette d'un petit scorpion fossile
    # sur le devant et un mini dard recourbé sur le dessus (couleurs simples : l'œuf est une seule pièce)
    m = new("AmberScorpionEgg", **SCORPION)
    egg(m, low="eggLow", high="eggHigh", zigzag="eggZig", spot=None)
    # Silhouette peinte sur une face plate de la coquille, à l'avant un peu à droite (l'avant pile tombe sur
    # une arête) : (u vers la gauche de l'œuf vu de face, hauteur, largeur, haut, inclinaison)
    face = math.radians(292.5)
    for k, (u, z, w, h, tilt) in enumerate((
        (0, 5.45, 0.9, 1.3, 0), (0.6, 4.6, 0.22, 0.6, 25), (-0.6, 4.6, 0.22, 0.6, -25),
        (0.82, 4.2, 0.55, 0.42, 0), (-0.82, 4.2, 0.55, 0.42, 0),
        (0.75, 5.3, 0.7, 0.14, -20), (-0.75, 5.3, 0.7, 0.14, 20), (0.75, 5.7, 0.7, 0.14, -20), (-0.75, 5.7, 0.7, 0.14, 20),
        (0, 6.3, 0.36, 0.5, 0), (0.12, 6.75, 0.33, 0.45, -25), (0.42, 7.05, 0.3, 0.38, -60), (0.7, 6.95, 0.28, 0.28, 45),
    )):
        r = shell_radius(z) * FACE + 0.03
        x = math.cos(face) * r - math.sin(face) * u
        y = math.sin(face) * r + math.cos(face) * u
        m.box(f"Shell__fossil{k}", size=(w, 0.12, h), at=(x, y, z), role="fossil", rot=(0, tilt, math.degrees(face) - 90))
    # Mini dard sur le dessus
    pts = [(0, 0.5, 7.6), (0, 0.4, 8.4), (0, -0.05, 8.95), (0, -0.6, 9.05)]
    chain(m, "Shell__sting", pts, "eggZig", (0.6, 0.5, 0.42), overlap=0.12)
    m.box("Shell__stingBulb", size=(0.55, 0.65, 0.55), at=(0, -0.75, 9.0), role="sting", chamfer=0.15)
    m.box("Shell__stingBarb", size=(0.22, 0.22, 0.5), at=(0, -1.12, 8.72), role="sting", taper=0.2, rot=(-40, 0, 0))
    return m


BUILDERS = {
    "Jerboa": jerboa,
    "JerboaEgg": jerboa_egg,
    "Fennec": fennec,
    "FennecEgg": fennec_egg,
    "FrilledLizard": frilled_lizard,
    "FrilledLizardEgg": frilled_lizard_egg,
    "DesertTortoise": desert_tortoise,
    "DesertTortoiseEgg": desert_tortoise_egg,
    "Dromedary": dromedary,
    "DromedaryEgg": dromedary_egg,
    "Rattlesnake": rattlesnake,
    "RattlesnakeEgg": rattlesnake_egg,
    "MummyCat": mummy_cat,
    "MummyCatEgg": mummy_cat_egg,
    "AmberScorpion": amber_scorpion,
    "AmberScorpionEgg": amber_scorpion_egg,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "Jerboa": {
        "Body": (0, 0.6, 2.4),
        "Head": (0, -0.4, 6.6),
        "EarL": (1.2, 0.0, 9.7),
        "EarR": (-1.2, 0.0, 9.7),
        "ArmL": (0.9, -1.4, 6.1),
        "ArmR": (-0.9, -1.4, 6.1),
        "LegBL": (1.9, 0.6, 3.0),
        "LegBR": (-1.9, 0.6, 3.0),
        "Tail": (0, 1.9, 2.8),
    },
    "Fennec": {
        "Body": (0, 1.4, 1.0),
        "Head": (0, -0.6, 6.4),
        "EarL": (1.5, -0.5, 9.3),
        "EarR": (-1.5, -0.5, 9.3),
        "LegFL": (1.0, -1.3, 3.6),
        "LegFR": (-1.0, -1.3, 3.6),
        "LegBL": (2.2, 1.0, 2.2),
        "LegBR": (-2.2, 1.0, 2.2),
        "Tail": (0.8, 2.6, 1.0),
    },
    "FrilledLizard": {
        "Body": (0, 2.6, 1.9),
        "Head": (0, -2.0, 2.6),
        "Jaw": (0, -4.5, 2.2),
        "FrillL": (1.9, -2.5, 3.3),
        "FrillR": (-1.9, -2.5, 3.3),
        "LegFL": (1.6, -1.0, 1.6),
        "LegFR": (-1.6, -1.0, 1.6),
        "LegBL": (1.6, 2.4, 1.6),
        "LegBR": (-1.6, 2.4, 1.6),
        "Tail": (0, 2.8, 1.8),
    },
    "DesertTortoise": {
        "Body": (0, 0, 1.8),
        "Head": (0, -4.0, 2.4),
        "LegFL": (2.75, -2.7, 2.0),
        "LegFR": (-2.75, -2.7, 2.0),
        "LegBL": (2.75, 2.7, 2.0),
        "LegBR": (-2.75, 2.7, 2.0),
        "Tail": (0, 4.1, 1.75),
    },
    "Dromedary": {
        "Body": (0, 0.8, 8.6),
        "Head": (0, -3.4, 10.6),
        "LegFL": (1.7, -2.4, 8.4),
        "LegFR": (-1.7, -2.4, 8.4),
        "LegBL": (1.7, 3.6, 8.4),
        "LegBR": (-1.7, 3.6, 8.4),
        "Tail": (0, 5.15, 10.2),
    },
    "MummyCat": {
        "Body": (0, 1.2, 1.0),
        "Head": (0, -0.3, 6.6),
        "EarL": (1.0, -0.3, 9.4),
        "EarR": (-1.0, -0.3, 9.4),
        "LegFL": (0.65, -1.1, 3.6),
        "LegFR": (-0.65, -1.1, 3.6),
        "LegBL": (1.85, 1.0, 2.0),
        "LegBR": (-1.85, 1.0, 2.0),
        "Tail": (-0.8, 2.6, 0.6),
    },
    "AmberScorpion": {
        "Body": (0, 0.3, 1.8),
        "ArmL": (1.2, -2.6, 2.2),
        "ArmR": (-1.2, -2.6, 2.2),
        "ForearmL": (2.4, -4.4, 2.5),
        "ForearmR": (-2.4, -4.4, 2.5),
        "LegFL": (1.4, -1.05, 2.0),
        "LegFR": (-1.4, -1.05, 2.0),
        "LegBL": (1.4, 1.15, 2.0),
        "LegBR": (-1.4, 1.15, 2.0),
        "Tail": (0, 3.3, 2.5),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Jerboa": {"EarL": "Head", "EarR": "Head"},
    "Fennec": {"EarL": "Head", "EarR": "Head"},
    "FrilledLizard": {"Jaw": "Head", "FrillL": "Head", "FrillR": "Head", "LegFL": "Body", "LegFR": "Body"},
    "MummyCat": {"EarL": "Head", "EarR": "Head"},
    "AmberScorpion": {"ArmL": "Body", "ArmR": "Body", "ForearmL": "ArmL", "ForearmR": "ArmR"},
}
