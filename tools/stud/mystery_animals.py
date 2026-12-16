# Animaux mystère (doc 05 §3 quater), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par mystery_animals.py). Ils ne viennent d'aucun biome : ce sont des erreurs du jeu.
# Air de famille : un corps gris-noir d'écran éteint, coupé en tranches qui ne tombent pas en face, et des pixels
# blancs. Chacun a SON bug : la mauvaise texture, les mauvaises pièces, un intrus dedans, trois têtes décalées.
# Leur œuf est le même pour les quatre (mystery_eggs.py) : on ne sait pas qui va en sortir.

# Pas plus sombre que #3B3A50 : sous 0,25 de clarté, les mutations prennent le pelage pour l'encre des yeux et le laissent noir
VOID = dict(
    void=fur("#3B3A50"), voidLight=fur("#555470"), voidDark=fur("#1B1A25"), static=flat("#F2F4FF"), grey=flat("#8B8DA3"),
)


def pixels(m, piece, spots, role="static", size=0.5):
    # Pixels morts posés sur une face : [(x, y, z)], ils dépassent à peine
    for k, (x, y, z) in enumerate(spots):
        m.box(f"{piece}__dead{role}{k}", size=(size, size, size), at=(x, y, z), role=role)


# Caméléon en erreur ---------------------------------------------------------------------------------------------
CHAMELEON = dict(
    **VOID, grass=fur("#5CC24A"), grassDark=fur("#3B8F38"), sand=fur("#F0C766"), sandDark=fur("#CF9C42"), ice=fur("#BFE8FA"),
    cactus=fur("#3E9A5A"), pink=flat("#FF3FD0"), tongue=flat("#FF6E8E"), glow=flat("#FF3FD0"),
)


def chameleon():
    # Caméléon en erreur : son camouflage a planté. Chaque tranche de son corps charge la texture d'un autre biome
    # (herbe de la Prairie, sable du Désert avec son cactus, neige de la Toundra), et une tranche affiche le damier rose
    # des textures manquantes. Grand casque, yeux en tourelle qui regardent chacun de leur côté (EyeL, EyeR), pattes en
    # pince, queue en spirale carrée. Sa langue (Tongue) reste cachée dans la tête
    m = new("ErrorChameleon", **CHAMELEON)  # noqa: F821
    slabs = (("void", 3.4, 0.0), ("grass", 4.2, 0.35), ("void", 4.7, -0.15), ("sand", 4.7, 0.3), ("void", 4.2, -0.35), ("ice", 3.5, 0.3))
    for k, (role, tall, dx) in enumerate(slabs):
        y = -2.4 + k * 1.2
        low = 5.0 - tall * 0.42
        m.box(f"Body__slab{k}", size=(3.0, 1.28, tall), at=(dx, y, low + tall / 2), role=role, chamfer=0.35)
        m.box(f"Body__belly{k}", size=(2.0, 1.2, 0.5), at=(dx, y, low - 0.05), role="voidLight", chamfer=0.1)
        top = low + tall
        if role == "void" and k:
            m.box(f"Body__crest{k}", size=(0.6, 0.8, 0.9), at=(dx, y, top + 0.25), role="voidLight", chamfer=0.15)
            m.box(f"Body__crestTop{k}", size=(0.5, 0.45, 0.5), at=(dx, y + 0.1, top + 0.85), role="static")
        elif role == "grass":
            m.box(f"Body__soil{k}", size=(3.1, 1.3, 1.2), at=(dx, y, top - 1.9), role="grassDark", chamfer=0.1)
            for j, (gx, h, lean) in enumerate(((-0.9, 0.9, -14), (-0.1, 1.2, 4), (0.8, 0.8, 16))):
                m.box(f"Body__blade{j}", size=(0.4, 0.5, h), at=(dx + gx, y, top + h * 0.35), role="grassDark", rot=(0, lean, 0))
        elif role == "sand":
            m.box(f"Body__dune{k}", size=(3.1, 1.3, 0.7), at=(dx, y, top - 1.8), role="sandDark", chamfer=0.1)
            m.box("Body__cactus", size=(0.7, 0.7, 2.0), at=(dx, y, top + 0.8), role="cactus", chamfer=0.15)
            m.box("Body__cactusArm", size=(0.9, 0.5, 0.5), at=(dx + 0.65, y, top + 0.8), role="cactus", chamfer=0.1)
            m.box("Body__cactusHand", size=(0.5, 0.5, 0.9), at=(dx + 0.95, y, top + 1.2), role="cactus", chamfer=0.1)
        elif role == "ice":
            m.box(f"Body__snow{k}", size=(3.3, 1.4, 0.8), at=(dx, y, top - 0.2), role="static", chamfer=0.2)
    # Damier rose des textures manquantes, sur les deux flancs de la tranche du milieu
    for s in (1, -1):
        for a in range(2):
            for b in range(5):
                m.box(f"Body__check{s}{a}{b}", size=(0.14, 0.62, 0.62), at=(-0.15 + s * 1.5, -0.31 + a * 0.62, 4.0 + b * 0.62), role="pink" if (a + b) % 2 else "ink")
    # Tête : museau court, casque en escalier qui monte vers l'arrière
    m.box("Head__skull", size=(3.2, 3.0, 2.8), at=(0, -4.2, 5.5), role="void", chamfer=0.5)
    m.box("Head__snout", size=(2.4, 1.8, 1.5), at=(0, -6.1, 5.0), role="voidLight", chamfer=0.35)
    m.box("Head__lip", size=(2.5, 2.4, 0.24), at=(0, -5.9, 4.55), role="ink")
    m.box("Head__chin", size=(2.2, 2.6, 0.7), at=(0, -5.5, 4.2), role="voidDark", chamfer=0.25)
    for s in (1, -1):
        m.box(f"Head__nostril{s}", size=(0.3, 0.15, 0.3), at=(s * 0.5, -7.02, 5.3), role="ink")
    m.beam("Head__casque0", start=(0, -4.6, 6.4), end=(0, -1.9, 8.3), role="void", width=2.6, depth=2.2, taper=0.8, chamfer=0.35)
    m.beam("Head__casque1", start=(0.15, -2.9, 7.6), end=(0.15, -0.7, 9.6), role="voidLight", width=1.8, depth=1.7, taper=0.5, chamfer=0.25)
    m.beam("HeadGlowA__edge", start=(0.1, -5.0, 7.45), end=(0.1, -1.6, 9.75), role="glow", width=0.4, depth=0.45, taper=0.8)
    for side, s in (("L", 1), ("R", -1)):
        # Yeux en tourelle : celui de gauche est plus gros et regarde un peu plus haut
        e, z = f"Eye{side}", 6.3 if s > 0 else 6.1
        big = 1.75 if s > 0 else 1.5
        m.box(f"{e}__ball", size=(1.2, big, big), at=(s * 1.75, -4.9, z), role="voidLight", chamfer=0.4)
        m.box(f"{e}__ring", size=(1.1, 0.5, big * 0.8), at=(s * 1.85, -5.7, z), role="pink" if s > 0 else "grass", chamfer=0.15)
        m.box(f"{e}__pupil", size=(0.85, 0.3, big * 0.62), at=(s * 1.85, -5.95, z), role="ink")
        m.box(f"{e}__shine", size=(0.3, 0.15, 0.36), at=(s * 1.85 - 0.18, -6.13, z + 0.2), role="white")
        # Pattes fines, coudées, en pince
        for leg, y, role in (("F", -2.0, "void"), ("B", 3.0, "voidLight")):
            p = f"Leg{leg}{side}"
            m.beam(f"{p}__upper", start=(s * 1.2, y, 4.2), end=(s * 2.5, y - 0.1, 2.9), role=role, width=1.1, depth=1.1, taper=0.9, chamfer=0.2)
            m.beam(f"{p}__lower", start=(s * 2.5, y - 0.1, 3.0), end=(s * 2.2, y - 0.3, 0.55), role=role, width=1.0, depth=1.0, taper=0.9, chamfer=0.2)
            m.box(f"{p}__toeA", size=(0.6, 1.9, 0.6), at=(s * 1.85, y - 0.5, 0.35), role="grey", chamfer=0.12, rot=(0, 0, s * 12))
            m.box(f"{p}__toeB", size=(0.6, 1.6, 0.6), at=(s * 2.65, y - 0.3, 0.35), role="grey", chamfer=0.12, rot=(0, 0, -s * 16))
    m.box("Tongue__root", size=(0.5, 1.6, 0.4), at=(0, -5.5, 4.95), role="tongue")
    m.box("Tongue__tip", size=(0.9, 0.7, 0.6), at=(0, -6.1, 4.95), role="tongue", chamfer=0.15)
    # Queue en spirale : elle part droite, plonge et s'enroule ; chaque maillon prend une autre texture
    pts = [(0, 3.9, 5.2), (0, 5.6, 5.5)]
    for k in range(8):
        t = math.radians(80 - k * 52)  # noqa: F821
        r = 2.25 - k * 0.22
        pts.append((0, 6.2 + math.cos(t) * r, 3.3 + math.sin(t) * r))  # noqa: F821
    roles = ("void", "voidLight", "grass", "void", "sand", "void", "ice", "voidLight", "pink")
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        w = 1.7 - k * 0.13
        piece = "Tail" if k < 3 else "TailTip"
        m.beam(f"{piece}__link{k}", start=a, end=b, role=roles[k], width=w, depth=w, taper=0.94, chamfer=0.18)
    return m


# Ornithorynque mal assemblé ---------------------------------------------------------------------------------------
PLATYPUS = dict(
    **VOID, bill=fur("#FF9A2E"), billDark=fur("#D9701A"), ear=fur("#F6EFE6"), earIn=flat("#FF9DB5"), antler=fur("#8A5A36"),
    antlerTip=flat("#E9CFA4"), frog=fur("#6FCF4B"), frogLight=fur("#B9EE8E"), beaver=fur("#7A4B32"), beaverDark=fur("#56321F"),
    glow=flat("#FFD21F"),
)


def platypus():
    # Ornithorynque mal assemblé : le jeu s'est trompé de pièces. Corps coupé en deux moitiés décalées (Body et Rear), la
    # lumière jaune sort par la coupure. Bec de canard, une oreille de lapin et un bois de cerf, une patte de grenouille,
    # une patte de poussin, une queue de castor : des morceaux des animaux des autres biomes. Un œil plus gros que l'autre
    m = new("JumbledPlatypus", **PLATYPUS)  # noqa: F821
    m.box("Body__chest", size=(4.4, 3.6, 3.6), at=(0.75, -1.3, 3.45), role="void", chamfer=0.32)
    m.box("Body__bib", size=(2.6, 2.4, 0.4), at=(0.75, -1.4, 1.62), role="voidLight", chamfer=0.15)
    m.box("Body__hump", size=(3.2, 2.6, 0.6), at=(0.75, -1.0, 5.35), role="voidLight", chamfer=0.25)
    m.box("BodyGlowA__cut", size=(4.0, 0.2, 3.2), at=(0.75, 0.5, 3.45), role="glow")
    m.box("Rear__hips", size=(4.4, 3.6, 3.6), at=(-0.75, 2.3, 2.75), role="void", chamfer=0.32)
    m.box("Rear__belly", size=(2.6, 2.4, 0.4), at=(-0.75, 2.4, 0.95), role="voidLight", chamfer=0.15)
    m.box("Rear__hump", size=(3.0, 2.2, 0.5), at=(-0.75, 2.2, 4.65), role="voidLight", chamfer=0.25)
    m.box("RearGlowA__cut", size=(4.0, 0.2, 3.2), at=(-0.75, 0.5, 2.75), role="glow")
    pixels(m, "Body", ((2.8, -1.9, 4.4), (2.8, -1.4, 3.9), (2.8, -0.6, 2.9)))
    pixels(m, "Rear", ((-2.8, 2.0, 3.6), (-2.8, 2.5, 3.1), (-2.8, 3.1, 3.7)))
    # Tête et grand bec plat
    m.box("Head__skull", size=(3.8, 3.2, 3.2), at=(0.4, -4.0, 4.6), role="void", chamfer=0.6)
    m.box("Head__cheeks", size=(3.2, 0.5, 1.4), at=(0.4, -5.5, 3.9), role="voidLight", chamfer=0.15)
    m.box("Head__bill", size=(3.7, 2.8, 0.7), at=(0.4, -6.7, 4.0), role="bill", chamfer=0.25)
    m.box("Head__billRidge", size=(1.5, 2.0, 0.5), at=(0.4, -6.1, 4.45), role="bill", chamfer=0.15)
    m.box("Jaw__bill", size=(3.2, 2.5, 0.5), at=(0.4, -6.45, 3.35), role="billDark", chamfer=0.2)
    for s in (1, -1):
        m.box(f"Head__nostril{s}", size=(0.35, 0.4, 0.15), at=(0.4 + s * 0.55, -7.5, 4.38), role="ink")
    # Yeux dépareillés : le gauche énorme, le droit tout petit
    for s, x, w, h in ((1, 1.5, 1.35, 1.6), (-1, -0.65, 0.8, 0.8)):
        m.box(f"Head__eye{s}", size=(w, 0.4, h), at=(x, -5.6, 5.45), role="ink", chamfer=0.1)
        m.box(f"Head__shine{s}", size=(w * 0.4, 0.2, h * 0.34), at=(x - w * 0.2, -5.82, 5.45 + h * 0.22), role="white")
    # Oreille de lapin à gauche, bois de cerf à droite
    m.box("Ear__shaft", size=(1.1, 0.7, 3.0), at=(1.5, -3.8, 7.5), role="ear", chamfer=0.25, rot=(0, 8, 0))
    m.box("Ear__in", size=(0.55, 0.2, 2.1), at=(1.5, -4.2, 7.4), role="earIn", rot=(0, 8, 0))
    m.beam("Head__antler0", start=(-0.7, -3.8, 5.9), end=(-1.5, -3.7, 7.6), role="antler", width=0.7, depth=0.7, taper=0.9, chamfer=0.1)
    m.beam("Head__antler1", start=(-1.5, -3.7, 7.5), end=(-1.2, -3.5, 9.3), role="antler", width=0.62, depth=0.62, taper=0.7, chamfer=0.1)
    m.beam("Head__antler2", start=(-1.45, -3.7, 7.5), end=(-2.8, -3.8, 8.3), role="antler", width=0.56, depth=0.56, taper=0.8, chamfer=0.1)
    m.box("Head__tipA", size=(0.5, 0.5, 0.5), at=(-1.2, -3.5, 9.4), role="antlerTip")
    m.box("Head__tipB", size=(0.5, 0.5, 0.7), at=(-2.85, -3.8, 8.5), role="antlerTip")
    # Patte avant gauche de grenouille, avant droite à griffes, arrière gauche de poussin, arrière droite palmée
    m.box("LegFL__thigh", size=(1.5, 1.7, 1.9), at=(2.5, -1.9, 1.6), role="frog", chamfer=0.4)
    m.box("LegFL__foot", size=(2.0, 2.1, 0.5), at=(2.7, -2.5, 0.28), role="frogLight", chamfer=0.15)
    for j in range(3):
        m.box(f"LegFL__toe{j}", size=(0.6, 0.6, 0.6), at=(2.0 + j * 0.7, -3.6, 0.32), role="frog", chamfer=0.15)
    m.box("LegFR__leg", size=(1.4, 1.6, 2.0), at=(-1.2, -1.9, 1.4), role="voidLight", chamfer=0.35)
    m.box("LegFR__paw", size=(1.7, 1.9, 0.6), at=(-1.3, -2.3, 0.32), role="voidDark", chamfer=0.2)
    for j in range(3):
        m.beam(f"LegFR__claw{j}", start=(-1.8 + j * 0.5, -3.1, 0.4), end=(-1.8 + j * 0.5, -3.8, 0.12), role="static", width=0.32, depth=0.34, taper=0.3)
    m.box("LegBL__fluff", size=(1.5, 1.5, 0.9), at=(0.9, 2.5, 1.5), role="ear", chamfer=0.3)
    m.box("LegBL__shin", size=(0.5, 0.5, 1.2), at=(0.9, 2.5, 0.8), role="bill")
    for j, (dx, dy) in enumerate(((-0.6, -0.8), (0, -1.0), (0.6, -0.8), (0, 0.6))):
        m.beam(f"LegBL__toe{j}", start=(0.9, 2.5, 0.22), end=(0.9 + dx, 2.5 + dy, 0.2), role="bill", width=0.4, depth=0.36)
    m.box("LegBR__leg", size=(1.5, 1.8, 1.8), at=(-2.1, 2.5, 1.4), role="voidLight", chamfer=0.35)
    m.box("LegBR__web", size=(2.2, 2.3, 0.5), at=(-2.2, 1.9, 0.28), role="billDark", chamfer=0.15)
    # Queue de castor, large et plate, quadrillée
    m.box("Tail__root", size=(2.0, 1.4, 1.2), at=(-0.6, 4.4, 2.7), role="beaverDark", chamfer=0.3)
    m.box("Tail__paddle", size=(3.4, 3.8, 0.7), at=(-0.6, 6.5, 2.9), role="beaver", chamfer=0.3, rot=(8, 0, 0))
    for k in range(3):
        m.box(f"Tail__rowA{k}", size=(3.0, 0.22, 0.16), at=(-0.6, 5.4 + k * 1.0, 3.13 + k * 0.14), role="beaverDark", rot=(8, 0, 0))
        m.box(f"Tail__rowB{k}", size=(0.22, 3.2, 0.16), at=(-1.5 + k * 0.9, 6.5, 3.28), role="beaverDark", rot=(8, 0, 0))
    return m


# Cheval de Troie --------------------------------------------------------------------------------------------------
TROJAN = dict(
    **VOID, wood=fur("#624650"), woodLight=fur("#82606A"), woodDark=fur("#4A323E"), iron=flat("#9AA0B4"), ironDark=flat("#5E6377"),
    glow=flat("#FF2B3D"),
)


def trojan_horse():
    # Cheval de Troie : le virus. Grand cheval de guerre en planches brûlées et en fer, clouées de travers ; la lumière
    # rouge passe entre elles. Dans son flanc gauche, une trappe (Hatch) : derrière, dans le noir, des yeux rouges
    # attendent. Crinière en lames de pixels blancs, front blindé, sabots de fer ; une jambe avant se défait en cubes
    m = new("TrojanHorse", **TROJAN)  # noqa: F821
    m.box("Body__core", size=(4.4, 7.6, 4.4), at=(0, 0.6, 7.3), role="woodDark", chamfer=0.5)
    m.box("BodyGlowA__inside", size=(4.5, 7.0, 3.5), at=(0, 0.6, 7.3), role="glow")
    woods = ("wood", "woodLight", "wood", "woodDark")
    for s in (1, -1):
        for k in range(4):
            z, dy = 5.7 + k * 1.1, (0.3, -0.25, 0.35, -0.15)[(k + (s < 0)) % 4]
            if s > 0 and k in (1, 2):  # place de la trappe
                m.box(f"Body__plank{s}{k}a", size=(0.6, 2.6, 0.8), at=(s * 2.35, -2.1 + dy, z), role=woods[k], chamfer=0.08)
                m.box(f"Body__plank{s}{k}b", size=(0.6, 2.5, 0.8), at=(s * 2.35, 3.35 + dy, z), role=woods[k], chamfer=0.08)
            else:
                m.box(f"Body__plank{s}{k}", size=(0.6, 8.0, 0.8), at=(s * 2.35, 0.6 + dy, z), role=woods[(k + (s < 0)) % 4], chamfer=0.08)
            for n, y in enumerate((-2.8, 4.0)):
                m.box(f"Body__nail{s}{k}{n}", size=(0.16, 0.34, 0.34), at=(s * 2.7, y + dy, z), role="iron")
    for k in range(6):
        m.box(f"Body__back{k}", size=(4.3 - (k % 2) * 0.4, 1.2, 0.6), at=((0.2, -0.2)[k % 2], -2.5 + k * 1.25, 9.6), role=woods[k % 4], chamfer=0.1)
    for n, y in enumerate((-2.4, 3.9)):
        m.box(f"Body__hoop{n}", size=(5.6, 0.55, 5.2), at=(0, y, 7.35), role="ironDark", chamfer=0.35)
    m.box("Body__belly", size=(3.8, 7.0, 0.6), at=(0, 0.6, 5.0), role="woodDark", chamfer=0.15)
    # Dans la trappe : le noir et trois paires d'yeux rouges
    m.box("Body__hole", size=(0.5, 2.7, 2.0), at=(2.2, 0.62, 7.3), role="ink")
    for k, (y, z, w) in enumerate(((-0.1, 7.7, 0.34), (1.2, 7.75, 0.28), (0.6, 6.95, 0.4))):
        for j in (-1, 1):
            m.box(f"BodyGlowA__lurk{k}{j}", size=(0.2, w, w * 0.8), at=(2.42, y + j * 0.27, z), role="glow")
    m.box("Hatch__door", size=(0.4, 2.8, 2.1), at=(2.75, 0.62, 7.3), role="woodLight", chamfer=0.08)
    for n, z in enumerate((6.6, 8.0)):
        m.box(f"Hatch__bar{n}", size=(0.2, 2.6, 0.36), at=(3.0, 0.62, z), role="iron")
    m.box("Hatch__ring", size=(0.25, 0.7, 0.7), at=(3.05, 0.62, 7.3), role="ironDark", chamfer=0.1)
    # Encolure puissante en trois blocs décalés, la lumière entre eux ; crinière en lames d'écran dressées
    for k, (y, z, dx) in enumerate(((-3.3, 9.3, 0.2), (-4.1, 10.9, -0.25), (-4.8, 12.4, 0.15))):
        m.box(f"Neck__block{k}", size=(3.5 - k * 0.25, 4.5 - k * 0.5, 1.75), at=(dx, y, z), role=woods[k], chamfer=0.25, rot=(20, 0, 0))
        m.box(f"NeckGlowA__gap{k}", size=(2.9 - k * 0.2, 3.8 - k * 0.45, 0.7), at=(0, y + 0.3, z - 0.9), role="glow", rot=(20, 0, 0))
    for k, (y, z, h) in enumerate(((-4.3, 15.0, 2.2), (-3.5, 14.2, 2.8), (-2.6, 13.0, 3.0), (-1.9, 11.7, 2.8), (-1.2, 10.6, 2.4))):
        m.box(f"Neck__mane{k}", size=(0.8, 1.5, h), at=((0.2, -0.2)[k % 2], y, z - 0.5), role=("static", "grey", "static")[k % 3], rot=(-38 - k * 5, 0, 0), chamfer=0.06, taper=0.45)
    m.box("Body__breast", size=(3.9, 0.7, 2.7), at=(0, -3.35, 7.1), role="ironDark", chamfer=0.25)
    m.box("Body__boss", size=(1.3, 0.5, 1.3), at=(0, -3.75, 7.2), role="iron", chamfer=0.2, rot=(0, 45, 0))
    # Tête longue et anguleuse, chanfrein de fer, yeux rouges froncés
    m.box("Head__skull", size=(2.7, 3.2, 2.8), at=(0, -5.7, 13.4), role="wood", chamfer=0.35)
    m.beam("Head__nose", start=(0, -6.6, 13.3), end=(0, -9.8, 11.5), role="woodLight", width=2.3, depth=2.2, taper=0.82, chamfer=0.3)
    m.beam("Head__plate", start=(0, -6.2, 14.75), end=(0, -9.6, 12.75), role="iron", width=1.3, depth=0.4, taper=0.7, chamfer=0.08)
    m.box("Head__spike", size=(0.6, 0.6, 1.5), at=(0, -6.4, 15.3), role="static", taper=0.2)
    m.beam("Jaw__jaw", start=(0, -6.4, 12.0), end=(0, -9.1, 10.5), role="woodDark", width=1.8, depth=0.8, taper=0.85, chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(0.4, 1.5, 1.1), at=(s * 1.3, -6.6, 13.7), role="ink", chamfer=0.1, rot=(-24, 0, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.3, 1.0, 0.55), at=(s * 1.46, -6.65, 13.65), role="glow", rot=(-24, 0, 0))
        m.box(f"Head__brow{side}", size=(0.6, 1.9, 0.45), at=(s * 1.35, -6.6, 14.35), role="ironDark", rot=(-30, 0, 0))
        m.box(f"Head__ear{side}", size=(0.7, 0.6, 1.7), at=(s * 0.95, -4.9, 15.2), role="woodDark", chamfer=0.1, taper=0.4, rot=(-10, s * 12, 0))
        m.box(f"Head__nostril{side}", size=(0.35, 0.5, 0.4), at=(s * 0.92, -9.5, 11.9), role="ink", rot=(-30, 0, 0))
        for j in range(3):
            m.box(f"Head__tooth{side}{j}", size=(0.3, 0.4, 0.5), at=(s * 0.62, -7.9 - j * 0.65, 11.35 - j * 0.36), role="static")
        # Jambes : poteaux de bois cerclés de fer, articulations en disque, sabots de fer
        for leg, y in (("F", -2.2), ("B", 3.6)):
            p, x = f"Leg{leg}{side}", s * 1.75
            m.box(f"{p}__hip", size=(1.9, 2.4, 2.6), at=(x * 1.12, y, 5.6), role="wood", chamfer=0.35)
            m.box(f"{p}__bolt", size=(0.3, 1.1, 1.1), at=(x * 1.12 + s * 1.0, y, 5.6), role="iron", chamfer=0.12)
            m.beam(f"{p}__spike", start=(x * 1.12 + s * 0.9, y, 6.3), end=(x * 1.12 + s * 2.1, y + 0.5, 7.5), role="static", width=0.7, depth=0.7, taper=0.2)
            if p == "LegFR":
                # Jambe qui se défait : des cubes empilés de travers
                for j, (dx, dy, w, role) in enumerate(((0.25, 0.1, 1.75, "static"), (-0.3, -0.2, 1.6, "woodLight"), (0.3, 0.2, 1.45, "grey"), (-0.15, 0, 1.55, "static"))):
                    m.box(f"{p}__cube{j}", size=(w, w, 0.9), at=(x + dx, y + dy, 4.05 - j * 0.86), role=role, chamfer=0.06)
            else:
                m.box(f"{p}__post", size=(1.65, 1.8, 3.6), at=(x, y, 3.0), role="woodLight", chamfer=0.15)
                m.box(f"{p}__band", size=(1.9, 2.05, 0.55), at=(x, y, 3.1), role="ironDark", chamfer=0.08)
            m.box(f"{p}__hoof", size=(2.2, 2.5, 1.15), at=(x, y - 0.2, 0.58), role="ironDark", chamfer=0.2, taper=0.82)
    # Queue : chaîne de planches qui s'effiloche en pixels
    for k, (y, z, ln) in enumerate(((5.0, 8.6, 1.5), (6.0, 7.6, 1.5), (6.6, 6.3, 1.5))):
        m.box(f"Tail__plank{k}", size=(1.4 - k * 0.1, 0.8, ln + 0.5), at=((0.12, -0.15, 0.1)[k], y, z), role=woods[k], chamfer=0.1, rot=(50 - k * 18, 0, 0))
    for k, (x, y, z, w) in enumerate(((0.2, 6.9, 5.2, 1.0), (-0.25, 7.1, 4.5, 0.85), (0.15, 7.0, 3.85, 0.65))):
        m.box(f"Tail__pixel{k}", size=(w, w, w), at=(x, y, z), role=("static", "grey", "static")[k])
    return m


# Cerbère désynchronisé ----------------------------------------------------------------------------------------------
CERBERUS = dict(
    **VOID, cyanFur=fur("#1E5266"), cyanDark=fur("#133541"), redFur=fur("#6B1F38"), redDark=fur("#431325"), gum=flat("#B23A55"),
    iron=flat("#9AA0B4"), glow=flat("#35E6FF"), glowRed=flat("#FF2E57"), glowWhite=flat("#F2F4FF"),
)


def hound_head(m, piece, at, yaw, k, coat, dark, light, glow_piece, glow_role):
    # Une tête de molosse autour du point `at`, tournée de `yaw` degrés, à l'échelle k : crâne carré, gueule ouverte
    # pleine de crocs, yeux froncés ; la mâchoire est une pièce à part
    t = math.radians(yaw)  # noqa: F821
    ox, oy, oz = at

    def put(part, name, size, pos, role, rot=(0, 0, 0), **more):
        x, y, z = (v * k for v in pos)
        place = (ox + x * math.cos(t) - y * math.sin(t), oy + x * math.sin(t) + y * math.cos(t), oz + z)  # noqa: F821
        m.box(f"{part}__{name}", size=tuple(v * k for v in size), at=place, role=role, rot=(rot[0], rot[1], rot[2] + yaw), **more)

    jaw = piece.replace("Head", "Jaw")
    put(piece, "skull", (3.6, 3.2, 3.0), (0, -0.6, 0.5), coat, chamfer=0.5)
    put(piece, "muzzle", (2.5, 2.6, 1.5), (0, -3.2, 0.4), coat, chamfer=0.35)
    put(piece, "bridge", (1.3, 2.8, 0.5), (0, -2.9, 1.25), light, chamfer=0.12)
    put(piece, "nose", (1.2, 0.5, 0.8), (0, -4.5, 0.85), "ink", chamfer=0.15)
    put(piece, "gums", (2.2, 2.3, 0.3), (0, -3.1, -0.4), "gum")
    put(jaw, "jaw", (2.2, 2.9, 0.7), (0, -2.6, -1.35), dark, rot=(14, 0, 0), chamfer=0.2)
    put(jaw, "gums", (1.8, 2.3, 0.2), (0, -2.75, -0.95), "gum", rot=(14, 0, 0))
    put(jaw, "hinge", (2.4, 1.2, 1.3), (0, -1.0, -0.9), dark, chamfer=0.25)
    for n, s in enumerate((1, -1)):
        put(piece, f"fang{n}", (0.5, 0.5, 1.1), (s * 0.95, -4.1, -0.65), "static", taper=0.75)
        put(jaw, f"fang{n}", (0.45, 0.45, 0.9), (s * 0.8, -3.65, -0.85), "static", taper=0.75)
        for j in range(2):
            put(piece, f"tooth{n}{j}", (0.36, 0.4, 0.55), (s * 1.0, -3.2 + j * 0.75, -0.6), "static")
        put(piece, f"socket{n}", (1.2, 0.4, 0.9), (s * 1.05, -2.15, 1.35), "ink", rot=(0, s * -14, 0))
        put(glow_piece, f"eye{n}", (0.85, 0.3, 0.5), (s * 1.05, -2.32, 1.3), glow_role, rot=(0, s * -14, 0))
        put(piece, f"brow{n}", (1.6, 0.9, 0.5), (s * 1.05, -2.0, 1.95), dark, rot=(0, s * -20, 0), chamfer=0.1)
        put(piece, f"ear{n}", (0.95, 0.7, 1.5), (s * 1.35, 0.2, 2.5), dark, rot=(-14, s * 14, 0), chamfer=0.15, taper=0.5)
        put(piece, f"jowl{n}", (0.5, 1.7, 1.1), (s * 1.45, -1.9, -0.1), coat, chamfer=0.15)


def cerberus():
    # Cerbère désynchronisé : le gardien à trois têtes, mais l'image a mal chargé. La tête du milieu est à sa place ;
    # celle de gauche a glissé vers le cyan, celle de droite vers le rouge, comme les couleurs d'un écran décalé, et ses
    # contours laissent la même frange sur les flancs. Dos en éclats d'écran, collier de fer brisé, queue qui se dédouble
    m = new("DesyncCerberus", **CERBERUS)  # noqa: F821
    m.box("Body__chest", size=(6.6, 5.0, 5.6), at=(0, -1.6, 7.2), role="void", chamfer=1.0)
    m.box("Body__waist", size=(5.0, 3.6, 4.2), at=(0.35, 2.2, 7.1), role="voidLight", chamfer=0.7)
    m.box("Body__hips", size=(5.6, 3.4, 4.8), at=(-0.2, 4.8, 6.9), role="void", chamfer=0.9)
    m.box("Body__sternum", size=(4.0, 0.8, 3.6), at=(0, -4.1, 6.6), role="voidLight", chamfer=0.3)
    # Franges de couleur : le même corps, un peu à côté
    for k, (y, z, ln, h) in enumerate(((-1.8, 8.4, 3.6, 0.5), (-1.2, 6.6, 3.0, 0.35), (4.9, 7.6, 2.4, 0.45))):
        left, right = (3.36, -3.36) if y < 2 else (2.62, -3.02)
        m.box(f"BodyGlowA__fringe{k}", size=(0.22, ln, h), at=(left, y, z), role="glow")
        m.box(f"BodyGlowB__fringe{k}", size=(0.22, ln, h), at=(right, y, z - 0.2), role="glowRed")
    # Éclats d'écran sur le dos, du garrot aux reins
    for k, (x, y, h, lean) in enumerate(((-1.3, -2.6, 2.4, -14), (1.3, -2.2, 2.2, 14), (0, -1.0, 3.2, 0), (-1.0, 0.6, 2.0, -10), (1.1, 1.4, 2.2, 12), (0, 2.9, 2.2, 0), (-0.6, 4.7, 1.7, -8), (0.7, 5.4, 1.4, 10))):
        base = 9.7 if y < 0.2 else 9.0
        m.box(f"Body__shard{k}", size=(0.9, 1.3, h), at=(x, y + 0.3, base + h * 0.3), role=("voidDark", "voidLight", "static")[k % 3], rot=(-24, lean, 0), chamfer=0.08, taper=0.45)
    # Cous, collier brisé
    m.beam("Head__neck", start=(0, -2.8, 8.4), end=(0, -5.0, 10.9), role="void", width=3.2, depth=3.2, taper=0.9, chamfer=0.6)
    m.beam("HeadL__neck", start=(1.9, -2.4, 8.2), end=(4.2, -4.4, 9.3), role="cyanFur", width=2.6, depth=2.6, taper=0.9, chamfer=0.5)
    m.beam("HeadR__neck", start=(-1.9, -2.4, 8.2), end=(-4.2, -4.4, 8.9), role="redFur", width=2.6, depth=2.6, taper=0.9, chamfer=0.5)
    for k in range(5):
        a = math.radians(-160 + k * 35)  # noqa: F821
        place = (math.cos(a) * 2.5, -3.9 + math.sin(a) * 0.9, 8.5 - 0.9 * abs(math.sin(a)))  # noqa: F821
        m.box(f"Body__collar{k}", size=(1.1, 0.7, 1.1), at=place, role="iron", chamfer=0.2, rot=(0, k * 22 - 44, 0))
    m.box("Body__link0", size=(0.7, 0.5, 1.1), at=(0.2, -4.75, 6.9), role="iron", chamfer=0.15)
    m.box("Body__link1", size=(0.5, 0.7, 1.0), at=(0.2, -4.8, 6.0), role="grey", chamfer=0.15)
    hound_head(m, "Head", (0, -5.6, 11.7), 0, 1.0, "void", "voidDark", "voidLight", "HeadGlowA", "glowWhite")
    hound_head(m, "HeadL", (4.6, -4.9, 9.7), 24, 0.86, "cyanFur", "cyanDark", "voidLight", "HeadLGlowA", "glow")
    hound_head(m, "HeadR", (-4.6, -4.9, 9.2), -24, 0.86, "redFur", "redDark", "voidLight", "HeadRGlowA", "glowRed")
    for side, s in (("L", 1), ("R", -1)):
        F, B = f"LegF{side}", f"LegB{side}"
        tint = "cyanFur" if s > 0 else "redFur"
        m.box(f"{F}__shoulder", size=(2.6, 3.2, 3.6), at=(s * 3.0, -1.9, 6.0), role="void", chamfer=0.6)
        m.box(f"{F}__arm", size=(2.2, 2.4, 3.6), at=(s * 3.1, -2.1, 3.0), role="voidLight", chamfer=0.4)
        m.box(f"{F}__slice", size=(2.4, 2.6, 0.8), at=(s * 3.45, -2.1, 3.3), role=tint, chamfer=0.08)
        m.box(f"{F}__paw", size=(2.8, 3.2, 1.3), at=(s * 3.1, -2.6, 0.68), role="void", chamfer=0.35)
        m.box(f"{B}__thigh", size=(2.4, 3.4, 4.0), at=(s * 2.8, 4.8, 5.4), role="void", chamfer=0.6)
        m.beam(f"{B}__shin", start=(s * 2.9, 5.4, 4.2), end=(s * 2.9, 5.0, 1.0), role="voidLight", width=1.9, depth=2.1, taper=0.95, chamfer=0.3)
        m.box(f"{B}__slice", size=(2.1, 2.3, 0.7), at=(s * 3.2, 5.2, 2.6), role=tint, chamfer=0.08)
        m.box(f"{B}__paw", size=(2.5, 3.0, 1.1), at=(s * 2.9, 4.4, 0.58), role="void", chamfer=0.3)
        for p, y in ((F, -4.2), (B, 2.9)):
            for j in range(3):
                x = s * (3.1 if p == F else 2.9) + (j - 1) * 0.85
                m.beam(f"{p}__claw{j}", start=(x, y + 0.3, 0.6), end=(x, y - 0.8, 0.12), role="static", width=0.56, depth=0.6, taper=0.25)
    # Queue en marches, dont l'image se dédouble
    for k, (y, z, w) in enumerate(((6.8, 8.4, 1.7), (7.8, 9.4, 1.5), (8.5, 10.6, 1.3))):
        m.box(f"Tail__step{k}", size=(w, 1.7, 1.6), at=((0, 0.15, -0.1)[k], y, z), role=("void", "voidLight", "void")[k], chamfer=0.15)
    for k, (y, z, w) in enumerate(((8.9, 11.7, 1.0), (8.9, 12.6, 0.8), (8.5, 13.3, 0.6))):
        m.box(f"TailTipGlowA__echo{k}", size=(w, w, w), at=(0.55 + k * 0.14, y, z), role="glow")
        m.box(f"TailTipGlowB__echo{k}", size=(w, w, w), at=(-0.55 - k * 0.14, y, z - 0.15), role="glowRed")
        m.box(f"TailTip__core{k}", size=(w * 0.9, w * 1.1, w), at=(0, y, z), role="static")
    return m


BUILDERS = {"ErrorChameleon": chameleon, "JumbledPlatypus": platypus, "TrojanHorse": trojan_horse, "DesyncCerberus": cerberus}

PIVOTS = {
    "ErrorChameleon": {
        "Body": (0, 0.6, 4.2), "Head": (0, -2.9, 5.4), "EyeL": (1.5, -4.9, 6.3), "EyeR": (-1.5, -4.9, 6.1), "Tongue": (0, -5.0, 4.95),
        "Tail": (0, 3.9, 5.2), "TailTip": (0, 7.6, 4.8), "LegFL": (1.3, -2.0, 4.2), "LegFR": (-1.3, -2.0, 4.2),
        "LegBL": (1.3, 3.0, 4.2), "LegBR": (-1.3, 3.0, 4.2),
    },
    "JumbledPlatypus": {
        "Body": (0.2, -0.4, 2.6), "Rear": (0, 0.5, 3.0), "Head": (0.4, -2.8, 4.2), "Jaw": (0.4, -5.3, 3.5), "Ear": (1.4, -3.8, 6.1),
        "Tail": (-0.6, 4.0, 2.7), "LegFL": (2.4, -1.9, 2.4), "LegFR": (-1.2, -1.9, 2.2), "LegBL": (0.9, 2.5, 1.9), "LegBR": (-2.1, 2.5, 2.2),
    },
    "TrojanHorse": {
        "Body": (0, 0.6, 6.0), "Neck": (0, -2.9, 8.6), "Head": (0, -5.2, 12.9), "Jaw": (0, -6.4, 12.0), "Hatch": (2.75, 0.62, 6.25),
        "Tail": (0, 4.6, 8.9), "LegFL": (1.9, -2.2, 6.4), "LegFR": (-1.9, -2.2, 6.4), "LegBL": (1.9, 3.6, 6.4), "LegBR": (-1.9, 3.6, 6.4),
    },
    "DesyncCerberus": {
        "Body": (0, 1.0, 5.6), "Head": (0, -2.9, 8.6), "HeadL": (2.0, -2.5, 8.3), "HeadR": (-2.0, -2.5, 8.3), "Jaw": (0, -6.6, 10.8),
        "JawL": (4.9, -5.7, 8.9), "JawR": (-4.9, -5.7, 8.4), "Tail": (0, 6.3, 8.2), "TailTip": (0, 8.8, 11.2),
        "LegFL": (3.0, -1.9, 7.0), "LegFR": (-3.0, -1.9, 7.0), "LegBL": (2.8, 4.8, 6.8), "LegBR": (-2.8, 4.8, 6.8),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "ErrorChameleon": {"EyeL": "Head", "EyeR": "Head", "Tongue": "Head", "TailTip": "Tail"},
    "JumbledPlatypus": {"Jaw": "Head", "Ear": "Head", "Tail": "Rear"},
    "TrojanHorse": {"Head": "Neck", "Jaw": "Head"},
    "DesyncCerberus": {"Jaw": "Head", "JawL": "HeadL", "JawR": "HeadR", "TailTip": "Tail"},
}

# Le même œuf pour les quatre (mystery_eggs.py, lu par tools/animals/atelier.py)
EGG_OF = {name: "Mystery" for name in BUILDERS}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
