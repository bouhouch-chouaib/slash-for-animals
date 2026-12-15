import math

# Créatures du Repaire des pirates (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par pirate_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans pirate_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Légendes de marins (liste du 15 déc. avec Chouaib). Décor de nuit bleue, planches claires, lanternes orange et or : ni
# marron bois, ni bleu nuit, ni lumière orange ou dorée ; chacune a sa propre couleur de lumière.

# Rose corail et crème, cache-œil noir, piquants d'ivoire au bout de lumière rose vif
PUFFER = dict(
    coral=fur("#FF6F72"), coralLight=fur("#FF9A8F"), coralDark=fur("#D9455C"), cream=fur("#FFF0D6"), creamShade=fur("#F2D3AE"), fin=fur("#FFB3A0"), finEdge=flat("#C93558"),
    ivory=flat("#FFF6E2"), lip=flat("#E8476B"), blush=flat("#FF4F7B"), iris=flat("#2BB7A8"), patch=flat("#1A1B26"), glow=flat("#FF3FA4"),
)
PUFFER_AT = (0, 0, 5.0)  # centre de la boule
PUFFER_SIDES = {"L": (1, 0, 0), "R": (-1, 0, 0), "T": (0, 0, 1), "B": (0, 0, -1), "K": (0, 1, 0)}
PUFFER_CORNERS = {"A": (1, -1), "C": (-1, -1), "D": (1, 1), "E": (-1, 1)}  # devant à gauche, devant à droite, derrière…


def pufferfish():
    # Poisson-globe (Éthéré) : une petite boule rose corail à ventre crème, sans pattes : il flotte. Un cache-œil noir noué
    # de travers, un gros œil rond, une bouche en cul-de-poule avec deux dents. Pour se gonfler, la boule est faite d'un cœur
    # et de neuf gros coussins (PuffL, PuffR, PuffT, PuffB, PuffK, et PuffA, C, D, E aux angles) qui s'écartent, et le visage (Head) avance ; leurs
    # piquants (SpineL…) sortent encore plus loin. Chaque piquant finit par une lumière rose
    m = new("Pufferfish", **PUFFER)  # noqa: F821
    cz = PUFFER_AT[2]
    m.box("Body__core", size=(5.9, 5.9, 5.7), at=PUFFER_AT, role="coral", chamfer=1.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Puff{side}__main", size=(2.8, 5.0, 4.9), at=(s * 2.5, 0.1, cz + 0.1), role="coral", chamfer=1.0)
        m.box(f"Puff{side}__dome", size=(1.0, 3.5, 3.3), at=(s * 3.75, 0.1, cz + 0.3), role="coral", chamfer=0.35)
        m.box(f"Puff{side}__belly", size=(2.5, 4.3, 1.3), at=(s * 2.35, 0.1, cz - 2.1), role="cream", chamfer=0.4)
        for k, (y, z, w) in enumerate(((-0.9, 1.35, 0.9), (1.1, 0.5, 1.1))):
            m.box(f"Puff{side}__spot{k}", size=(0.3, w, w), at=(s * 4.2, y, cz + z), role="coralDark", chamfer=0.08)
    # Quatre coussins d'angle : ils bouchent les coins quand la boule gonfle
    for piece, (x, y) in PUFFER_CORNERS.items():
        m.box(f"Puff{piece}__main", size=(3.4, 3.4, 4.9), at=(x * 1.95, 0.1 + y * 1.95, cz + 0.72), role="coral", chamfer=0.85)
        m.box(f"Puff{piece}__belly", size=(3.2, 3.2, 2.4), at=(x * 1.9, 0.1 + y * 1.9, cz - 2.0), role="cream", chamfer=0.8)
    m.box("PuffT__main", size=(4.9, 5.0, 2.8), at=(0, 0.1, cz + 2.4), role="coral", chamfer=1.0)
    m.box("PuffT__dome", size=(3.4, 3.5, 1.0), at=(0, 0.2, cz + 3.65), role="coral", chamfer=0.35)
    for k, (x, y, w) in enumerate(((-0.95, -0.7, 1.0), (0.95, 0.9, 1.2))):
        m.box(f"PuffT__spot{k}", size=(w, w, 0.3), at=(x, y, cz + 4.1), role="coralDark", chamfer=0.08)
    m.box("PuffB__main", size=(4.8, 4.9, 2.6), at=(0, 0.1, cz - 2.4), role="cream", chamfer=0.95)
    m.box("PuffB__dome", size=(3.3, 3.4, 0.9), at=(0, 0.1, cz - 3.55), role="creamShade", chamfer=0.3)
    m.box("PuffK__main", size=(4.9, 2.8, 4.9), at=(0, 2.5, cz + 0.1), role="coral", chamfer=1.0)
    m.box("PuffK__dome", size=(3.4, 1.0, 3.3), at=(0, 3.75, cz + 0.2), role="coral", chamfer=0.35)

    # Piquants : ils partent du cœur, seul le bout dépasse au repos
    def spine(piece, k, a, b, w=0.8):
        d = [b[q] - a[q] for q in range(3)]
        n = math.sqrt(sum(v * v for v in d))
        u = [v / n for v in d]
        m.beam(f"Spine{piece}__thorn{k}", start=a, end=b, role="ivory", width=w, depth=w, chamfer=0.12, taper=0.55)
        tip = [tuple(b[q] + u[q] * t for q in range(3)) for t in (-0.18, 0.5)]
        m.beam(f"Spine{piece}GlowA__tip{k}", start=tip[0], end=tip[1], role="glow", width=w * 0.66, depth=w * 0.66, chamfer=0.1, taper=0.5)

    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((-1.6, 1.9), (1.7, 1.9), (2.0, -0.9), (-0.2, 2.6))):
            spine(side, k, (s * 2.2, y * 0.75, cz + z * 0.75), (s * 4.5, y * 1.15, cz + z * 1.15))
    for k, (x, y) in enumerate(((-1.5, -1.6), (1.5, -1.6), (-1.5, 1.8), (1.5, 1.8), (0, 0.15))):
        spine("T", k, (x * 0.7, y * 0.7, cz + 2.2), (x * 1.2, y * 1.2, cz + 4.7))
    for k, (x, y) in enumerate(((-1.6, -1.0), (1.6, -1.0), (-1.6, 1.7), (1.6, 1.7))):
        spine("B", k, (x * 0.7, y * 0.7, cz - 2.2), (x * 1.25, y * 1.25, cz - 4.2), 0.65)
    for k, (x, z) in enumerate(((-1.6, 1.7), (1.6, 1.7), (-1.7, -1.5), (1.7, -1.5))):
        spine("K", k, (x * 0.7, 2.2, cz + z * 0.7), (x * 1.2, 4.6, cz + z * 1.2))

    # Visage : un coussin de plus, devant
    m.box("Head__main", size=(5.0, 2.8, 4.7), at=(0, -2.5, cz + 0.2), role="coral", chamfer=1.0)
    m.box("Head__chin", size=(4.4, 2.7, 1.9), at=(0, -2.52, cz - 1.75), role="cream", chamfer=0.7)
    m.box("Head__muzzle", size=(3.0, 0.9, 1.9), at=(0, -3.75, cz - 0.85), role="cream", chamfer=0.35)
    # Gros œil rond à gauche
    m.box("Head__eyeWhiteL", size=(2.0, 0.7, 2.2), at=(1.35, -3.85, cz + 1.0), role="white", chamfer=0.35)
    m.box("Head__irisL", size=(1.5, 0.3, 1.7), at=(1.25, -4.2, cz + 0.95), role="iris", chamfer=0.25)
    m.box("Head__pupilL", size=(1.0, 0.25, 1.2), at=(1.2, -4.36, cz + 0.95), role="ink", chamfer=0.15)
    m.box("Head__shineL", size=(0.45, 0.16, 0.45), at=(0.95, -4.5, cz + 1.3), role="white")
    m.box("Head__browL", size=(2.1, 0.8, 0.6), at=(1.4, -3.95, cz + 2.2), role="coralDark", chamfer=0.16, rot=(0, -10, 0))
    # Cache-œil à droite et sa lanière, qui fait le tour du visage en biais
    m.box("Head__patch", size=(2.1, 0.5, 2.0), at=(-1.35, -3.95, cz + 1.0), role="patch", chamfer=0.35)
    m.box("Head__patchTip", size=(1.2, 0.45, 0.7), at=(-1.35, -3.95, cz - 0.1), role="patch", chamfer=0.2)
    m.beam("Head__strap0", start=(-1.8, -3.85, cz + 1.5), end=(-2.6, -2.1, cz + 1.2), role="patch", width=0.45, depth=0.35, chamfer=0.06)
    m.beam("Head__strap1", start=(-0.6, -3.95, cz + 1.6), end=(0.75, -3.7, cz + 2.75), role="patch", width=0.45, depth=0.35, chamfer=0.06)
    # Bouche en cul-de-poule, deux dents de lapin
    m.box("Head__lipTop", size=(1.7, 0.7, 0.55), at=(0, -4.35, cz - 0.6), role="lip", chamfer=0.2)
    m.box("Head__lipLow", size=(1.4, 0.65, 0.5), at=(0, -4.3, cz - 1.45), role="lip", chamfer=0.2)
    m.box("Head__mouth", size=(1.3, 0.4, 0.6), at=(0, -4.25, cz - 1.0), role="ink")
    for k, x in enumerate((-0.27, 0.27)):
        m.box(f"Head__tooth{k}", size=(0.46, 0.25, 0.5), at=(x, -4.5, cz - 0.95), role="white", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.9, 0.3, 0.6), at=(s * 1.95, -3.85, cz - 0.6), role="blush", chamfer=0.1)
        # Petites nageoires des côtés, en éventail
        for k, a in enumerate((35, 5, -25)):
            t = math.radians(a)
            p0, p1 = (s * 3.9, 0.2, cz - 0.4), (s * (3.9 + 2.3 * math.cos(t)), 1.1, cz - 0.4 + 2.3 * math.sin(t))
            m.beam(f"Wing{side}__ray{k}", start=p0, end=p1, role="fin", width=0.45, depth=1.2, chamfer=0.14)
            m.beam(f"Wing{side}__edge{k}", start=tuple(p0[q] + (p1[q] - p0[q]) * 0.88 for q in range(3)), end=tuple(p0[q] + (p1[q] - p0[q]) * 1.14 for q in range(3)), role="finEdge", width=0.5, depth=1.15, chamfer=0.14)
    # Queue : un petit pied et un éventail debout
    m.box("Tail__foot", size=(1.5, 1.7, 1.7), at=(0, 4.7, cz + 0.2), role="coral", chamfer=0.35)
    for k, a in enumerate((50, 17, -17, -50)):
        t = math.radians(a)
        p0, p1 = (0, 5.1, cz + 0.2), (0, 5.1 + 2.3 * math.cos(t), cz + 0.2 + 2.5 * math.sin(t))
        m.beam(f"Tail__ray{k}", start=p0, end=p1, role="fin", width=0.5, depth=1.7, chamfer=0.14)
        m.beam(f"Tail__edge{k}", start=tuple(p0[q] + (p1[q] - p0[q]) * 0.88 for q in range(3)), end=tuple(p0[q] + (p1[q] - p0[q]) * 1.15 for q in range(3)), role="finEdge", width=0.55, depth=1.65, chamfer=0.14)
    return m


# Turquoise et crème, bandana vermillon à pois, bec crème à poche saumon, gemme bleu électrique
PELICAN = dict(
    teal=fur("#27C9BE"), tealLight=fur("#6BE6D6"), tealDark=fur("#12899A"), deep=fur("#1B5C86"), cream=fur("#FFF2DA"), creamShade=fur("#F0D6B0"), beak=fur("#FFE2B8"), beakDark=flat("#F2A67E"),
    pouch=fur("#FF8A78"), pouchDark=fur("#E5625C"), foot=fur("#FF8A5E"), footDark=flat("#D9603F"), scarf=fur("#E8402F"), scarfDark=flat("#B52A22"), ring=flat("#F2C44A"), maw=flat("#7A2038"), glow=flat("#2E7BFF"),
)


def thief_pelican():
    # Pélican chapardeur (Céleste) : un gros oiseau dodu, turquoise à ventre crème, debout sur deux pieds palmés. Bandana
    # vermillon à pois noué derrière la tête, air malin. Son bec est immense ; la poche saumon (Jaw) pend dessous et il y
    # garde une gemme volée (Gem) qui luit en bleu entre les deux moitiés du bec ; un anneau d'or à la patte
    m = new("ThiefPelican", **PELICAN)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.box(leg + "thigh", size=(1.9, 2.1, 1.4), at=(s * 1.55, 0.4, 2.6), role="teal", chamfer=0.4)
        m.box(leg + "shin", size=(0.85, 0.85, 1.9), at=(s * 1.55, 0.4, 1.3), role="foot", chamfer=0.16)
        for k, a in enumerate((-26, 0, 26)):
            t = math.radians(a)
            x, y = s * 1.55 + math.sin(t) * 2.4, 0.5 - math.cos(t) * 2.5
            m.beam(leg + f"toe{k}", start=(s * 1.55, 0.6, 0.42), end=(x, y, 0.32), role="foot", width=0.8, depth=0.6, chamfer=0.14)
            m.box(leg + f"claw{k}", size=(0.5, 0.5, 0.4), at=(x, y - 0.1, 0.25), role="footDark", chamfer=0.1, rot=(0, 0, a))
        m.box(leg + "web", size=(1.9, 1.5, 0.35), at=(s * 1.55, -0.85, 0.22), role="footDark", chamfer=0.08)
    m.box("LegFR__ring", size=(1.25, 1.25, 0.4), at=(-1.55, 0.4, 1.35), role="ring", chamfer=0.12)

    # Corps dodu, ventre crème, croupion et queue courte
    m.box("Body__main", size=(6.0, 6.0, 4.6), at=(0, 0.7, 5.0), role="teal", chamfer=1.3)
    m.box("Body__low", size=(4.8, 4.8, 1.4), at=(0, 0.6, 2.9), role="cream", chamfer=0.5)
    m.box("Body__chest", size=(4.5, 1.2, 4.0), at=(0, -2.2, 5.0), role="cream", chamfer=0.5)
    for k, (x, z) in enumerate(((-1.2, 5.9), (0.1, 5.3), (1.3, 5.9), (-0.6, 4.4), (0.8, 4.3))):
        m.box(f"Body__fluff{k}", size=(0.8, 0.3, 0.55), at=(x, -2.85, z), role="creamShade", chamfer=0.1)
    m.box("Body__back", size=(4.4, 4.4, 1.0), at=(0, 1.0, 7.3), role="tealDark", chamfer=0.4)
    for k, (x, turn) in enumerate(((-1.2, -16), (0, 0), (1.2, 16))):
        m.box(f"Tail__vane{k}", size=(1.4, 3.0, 0.6), at=(x * 1.15, 4.7, 5.5 - 0.12 * abs(x)), role="tealDark", chamfer=0.16, rot=(18, 0, -turn))
        m.box(f"Tail__tip{k}", size=(1.25, 1.2, 0.62), at=(x * 1.55, 6.2, 5.98 - 0.12 * abs(x)), role="deep", chamfer=0.18, rot=(18, 0, -turn))
    # Cou en S, court
    m.box("Neck__low", size=(3.0, 2.8, 2.0), at=(0, -0.9, 7.6), role="teal", chamfer=0.5)
    m.box("Neck__high", size=(2.6, 2.4, 2.0), at=(0, -0.7, 9.0), role="tealLight", chamfer=0.45)

    # Tête et bandana
    hz = 11.4
    m.box("Head__skull", size=(4.8, 4.4, 4.0), at=(0, -0.9, hz), role="teal", chamfer=0.95)
    m.box("Head__face", size=(3.9, 0.9, 2.6), at=(0, -2.95, hz - 0.5), role="cream", chamfer=0.35)
    m.box("Head__scarf", size=(5.1, 4.7, 1.5), at=(0, -0.85, hz + 1.35), role="scarf", chamfer=0.55)
    m.box("Head__scarfTop", size=(4.1, 3.7, 0.8), at=(0, -0.8, hz + 2.3), role="scarf", chamfer=0.38)
    m.box("Head__hem", size=(5.25, 4.85, 0.42), at=(0, -0.85, hz + 0.75), role="scarfDark", chamfer=0.1)
    for k, (x, y, z) in enumerate(((-1.6, -3.2, 1.5), (0, -3.2, 1.6), (1.6, -3.2, 1.5))):
        m.box(f"Head__dot{k}", size=(0.6, 0.2, 0.6), at=(x, y - 0.02, hz + z), role="cream", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((-1.9, 1.6), (0.3, 1.5))):
            m.box(f"Head__dot{side}{k}", size=(0.2, 0.6, 0.6), at=(s * 2.55, y, hz + z), role="cream", chamfer=0.1)
        # Pans du nœud, derrière
        m.beam(f"Scarf__tail{side}", start=(s * 0.2, 1.5, hz + 0.9), end=(s * 1.5, 3.2, hz - 0.9 - 0.4 * (s > 0)), role="scarf", width=1.1, depth=0.4, chamfer=0.12)
        m.box(f"Head__socket{side}", size=(1.5, 0.35, 1.7), at=(s * 1.35, -3.35, hz - 0.1), role="white", chamfer=0.25)
        m.box(f"Head__eye{side}", size=(0.85, 0.3, 1.15), at=(s * 1.2, -3.55, hz - 0.15), role="ink", chamfer=0.12)
        m.box(f"Head__shine{side}", size=(0.36, 0.16, 0.4), at=(s * 1.2 - 0.16, -3.72, hz + 0.15), role="white")
        # Paupières lourdes : il prépare un mauvais coup
        m.box(f"Head__lid{side}", size=(1.75, 0.65, 0.6), at=(s * 1.35, -3.45, hz + 0.6), role="tealDark", chamfer=0.14, rot=(0, s * -14, 0))
    m.box("Scarf__knot", size=(1.3, 0.9, 1.1), at=(0, 1.75, hz + 0.8), role="scarfDark", chamfer=0.25)

    # Demi-bec du haut, relevé, avec son crochet
    a, b, c = (0, -2.9, hz - 1.0), (0, -8.4, hz - 0.2), (0, -9.8, hz - 0.3)
    m.beam("Head__beak", start=a, end=b, role="beak", width=2.9, depth=0.95, chamfer=0.25, taper=0.85)
    m.beam("Head__ridge", start=(0, -3.1, hz - 0.5), end=(0, -8.2, hz + 0.25), role="beakDark", width=0.9, depth=0.4, chamfer=0.1)
    m.beam("Head__beakTip", start=(0, -8.1, hz - 0.25), end=c, role="beak", width=2.3, depth=0.9, chamfer=0.25)
    m.box("Head__hook", size=(1.4, 0.8, 1.2), at=(0, -9.8, hz - 0.8), role="beakDark", chamfer=0.25)
    # Demi-bec du bas et poche, bien pleine
    jz = hz - 2.1
    m.beam("Jaw__rim", start=(0, -2.9, jz), end=(0, -9.1, jz - 0.5), role="beakDark", width=2.95, depth=0.5, chamfer=0.14, taper=0.8)
    m.beam("Jaw__floor", start=(0, -3.3, jz + 0.22), end=(0, -8.6, jz - 0.2), role="maw", width=2.1, depth=0.2)
    for k, (y, long, w, z, h, role) in enumerate(((-5.9, 5.3, 2.75, -0.95, 1.1, "pouch"), (-5.8, 4.5, 2.95, -1.9, 1.2, "pouch"), (-5.6, 3.5, 2.6, -2.9, 1.1, "pouch"), (-5.4, 2.3, 1.8, -3.65, 0.7, "pouchDark"))):
        m.box(f"Jaw__pouch{k}", size=(w, long, h), at=(0, y, jz + z), role=role, chamfer=0.35 if k else 0.2)
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-4.5, -5.8, -7.1)):
            m.box(f"Jaw__fold{side}{k}", size=(0.2, 0.35, 1.7 - 0.25 * abs(k - 1)), at=(s * 1.47, y, jz - 1.75), role="pouchDark", chamfer=0.06)
    # La gemme volée : taillée en losange, sertie d'or, posée dans la poche
    gx, gy, gz = 0, -6.9, jz + 0.72
    m.box("Gem__setting", size=(1.3, 1.3, 0.4), at=(gx, gy, gz - 0.75), role="ring", chamfer=0.12)
    for k, (r, z, h, t) in enumerate(((0.7, -0.3, 1.0, 2.1), (1.47, 0.35, 0.3, 1.0), (1.47, 0.85, 0.7, 0.6))):
        m.prism(f"GemGlowA__cut{k}", radius=r, height=h, at=(gx, gy, gz + z), role="glow", sides=8, turn=22.5, taper=t)

    # Ailes repliées sur les flancs : trois rangs de plumes, bout foncé
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Wing{side}__shoulder", size=(1.1, 2.7, 2.5), at=(s * 3.25, -0.7, 6.0), role="tealLight", chamfer=0.4)
        for k, (y, z, long, tall, role) in enumerate(((1.0, 6.3, 4.0, 1.4, "tealLight"), (1.5, 5.2, 4.8, 1.4, "teal"), (2.0, 4.1, 4.6, 1.3, "tealDark"))):
            m.box(f"Wing{side}__row{k}", size=(0.9 - 0.08 * k, long, tall), at=(s * (3.38 - 0.05 * k), y, z), role=role, chamfer=0.25, rot=(-12, 0, 0))
            m.box(f"Wing{side}__tip{k}", size=(0.75, 1.5, tall * 0.85), at=(s * (3.36 - 0.05 * k), y + long / 2 + 0.3, z - 0.12 * long), role="deep", chamfer=0.25, rot=(-12, 0, 0))
    return m


# Ciré violet, boutons et bottes jaunes, barbe de neige, maillet de fer bleuté à lumière vert citron, eau claire
KOBOLD = dict(
    coat=fur("#7B45D6"), coatLight=fur("#9A68EE"), coatDark=fur("#54299C"), skin=fur("#F6B68C"), skinDark=flat("#E08A68"), nose=flat("#F2776B"), snow=fur("#F7F3EC"), snowShade=fur("#D6D4E2"),
    boot=fur("#FFD24A"), bootDark=flat("#D69A22"), button=flat("#FFD24A"), steel=fur("#8FA6BE"), steelDark=fur("#5C7088"), grip=fur("#E9D2A4"), rope=flat("#E9D2A4"), mouth=flat("#6A1F2E"),
    water=fur("#7FDDF5"), foam=fur("#EFFCFF"), cork=flat("#D99A6C"), glow=flat("#B6FF2E"),
)


def ship_kobold():
    # Lutin de cale (Céleste) : le kobold qui veille sur les navires. Tout petit dans un ciré violet trop grand, chapeau de
    # pluie à long bord derrière, barbe blanche en cascade, gros nez, oreilles pointues, bottes jaunes ; un gros maillet dont
    # les deux faces luisent vert citron. Son jet d'eau (Jet1 à Jet3) est caché dans le ciré au repos
    m = new("ShipKobold", **KOBOLD)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.box(leg + "boot", size=(2.0, 2.0, 1.7), at=(s * 1.35, 0.1, 1.45), role="boot", chamfer=0.35)
        m.box(leg + "cuff", size=(2.25, 2.25, 0.5), at=(s * 1.35, 0.1, 2.2), role="bootDark", chamfer=0.14)
        m.box(leg + "toe", size=(2.1, 3.1, 1.1), at=(s * 1.4, -0.6, 0.75), role="boot", chamfer=0.38)
        m.box(leg + "sole", size=(2.2, 3.25, 0.4), at=(s * 1.4, -0.6, 0.2), role="bootDark", chamfer=0.12)
    # Ciré : évasé en bas, boutonné, ceinture de corde avec un bouchon de liège (pour les fuites)
    m.box("Body__hem", size=(6.4, 5.4, 0.7), at=(0, 0.1, 2.75), role="coatDark", chamfer=0.22)
    m.box("Body__skirt", size=(6.1, 5.1, 1.8), at=(0, 0.1, 3.8), role="coat", chamfer=0.5)
    m.box("Body__belly", size=(5.5, 4.7, 1.8), at=(0, 0.1, 5.2), role="coat", chamfer=0.5)
    m.box("Body__chest", size=(4.9, 4.2, 1.7), at=(0, 0.1, 6.5), role="coat", chamfer=0.5)
    m.box("Body__flap", size=(1.2, 0.4, 3.3), at=(0, -2.45, 4.2), role="coatLight", chamfer=0.1)
    for k, z in enumerate((3.4, 4.5)):
        m.box(f"Body__button{k}", size=(0.65, 0.35, 0.65), at=(0, -2.75, z), role="button", chamfer=0.14)
    m.box("Body__rope", size=(5.75, 4.95, 0.5), at=(0, 0.1, 5.0), role="rope", chamfer=0.14)
    m.beam("Body__string", start=(1.9, -2.45, 5.0), end=(2.0, -2.75, 4.2), role="rope", width=0.25, depth=0.25)
    m.box("Body__cork", size=(1.0, 0.9, 1.1), at=(2.0, -2.75, 3.7), role="cork", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__pocket{side}", size=(0.35, 1.8, 1.4), at=(s * 3.05, -0.2, 3.9), role="coatDark", chamfer=0.1)
    # Tête : visage, gros nez, pommettes, oreilles pointues
    hz = 9.2
    m.box("Head__face", size=(5.0, 4.1, 3.6), at=(0, -0.1, hz), role="skin", chamfer=0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__ear{side}", start=(s * 2.3, 0.0, hz + 0.1), end=(s * 4.5, 0.7, hz + 1.3), role="skin", width=0.7, depth=1.5, chamfer=0.2, taper=0.35)
        m.beam(f"Head__earIn{side}", start=(s * 2.6, -0.4, hz + 0.22), end=(s * 3.8, 0.1, hz + 0.9), role="skinDark", width=0.25, depth=0.7, chamfer=0.06)
        m.box(f"Head__cheek{side}", size=(1.1, 0.5, 0.8), at=(s * 1.75, -2.2, hz - 0.45), role="nose", chamfer=0.22)
        m.beam(f"Head__brow{side}", start=(s * 0.5, -2.35, hz + 1.5), end=(s * 2.35, -2.2, hz + 1.45), role="snow", width=0.8, depth=0.75, chamfer=0.2)
        m.beam(f"Head__stache{side}", start=(s * 0.2, -2.7, hz - 1.0), end=(s * 2.3, -2.35, hz - 1.35), role="snow", width=0.9, depth=0.95, chamfer=0.25)
        m.beam(f"Head__stacheTip{side}", start=(s * 2.1, -2.35, hz - 1.35), end=(s * 3.3, -2.0, hz - 0.6), role="snow", width=0.65, depth=0.75, chamfer=0.18, taper=0.45)
        m.box(f"Head__side{side}", size=(0.9, 2.2, 2.4), at=(s * 2.45, -0.8, hz - 1.0), role="snowShade", chamfer=0.25)
    eyes(m, 1.2, -2.15, hz + 0.45, 1.0, 1.25)  # noqa: F821
    m.box("Head__nose", size=(1.5, 1.3, 1.3), at=(0, -2.75, hz - 0.2), role="nose", chamfer=0.42)
    m.box("Head__noseLight", size=(0.4, 0.2, 0.4), at=(-0.3, -3.42, hz + 0.1), role="skin", chamfer=0.08)
    # Barbe, pièce à part : une cascade en gradins, et une petite bouche rieuse
    m.box("Beard__mouth", size=(1.3, 0.3, 0.55), at=(0, -2.75, hz - 1.6), role="mouth", chamfer=0.1)
    for k, (w, y, z, h, role) in enumerate(((4.9, -1.75, -1.75, 1.5, "snow"), (4.2, -2.1, -2.9, 1.4, "snow"), (3.0, -2.4, -3.95, 1.2, "snow"), (1.7, -2.55, -4.9, 1.1, "snowShade"))):
        m.box(f"Beard__step{k}", size=(w, 1.7 - 0.15 * k, h), at=(0, y, hz + z), role=role, chamfer=0.35)
    for k, (x, z) in enumerate(((-1.3, -2.5), (1.2, -2.7), (-0.5, -3.6), (0.7, -3.8))):
        m.box(f"Beard__lock{k}", size=(0.35, 0.3, 1.1), at=(x, -3.0 - 0.12 * (k > 1), hz + z), role="snowShade", chamfer=0.08)
    # Chapeau de pluie : calotte, bord relevé devant, long derrière
    m.box("Head__brim", size=(6.4, 5.2, 0.55), at=(0, 0.0, hz + 2.1), role="coatDark", chamfer=0.16)
    m.box("Head__brimBack", size=(5.4, 3.2, 0.55), at=(0, 3.3, hz + 1.35), role="coatDark", chamfer=0.16, rot=(-32, 0, 0))
    m.box("Head__brimFront", size=(4.4, 1.5, 0.5), at=(0, -2.75, hz + 2.4), role="coatLight", chamfer=0.16, rot=(-24, 0, 0))
    m.box("Head__crown0", size=(5.1, 4.4, 1.5), at=(0, 0.1, hz + 3.0), role="coat", chamfer=0.5)
    m.box("Head__crown1", size=(4.0, 3.4, 1.2), at=(0, 0.2, hz + 4.0), role="coat", chamfer=0.45)
    m.box("Head__seam", size=(0.5, 3.6, 0.35), at=(0, 0.2, hz + 4.6), role="coatLight", chamfer=0.1)
    m.box("Head__cord", size=(5.25, 4.55, 0.4), at=(0, 0.1, hz + 3.55), role="rope", chamfer=0.12)

    # Bras : manches trop longues ; à gauche le poing sur la hanche, à droite le maillet
    for side, s in (("L", 1), ("R", -1)):
        elbow = (s * 4.1, -0.1, 5.4)
        hand = (3.7, -2.3, 4.5) if s > 0 else (-4.5, -2.4, 5.2)
        m.beam(f"Arm{side}__sleeve", start=(s * 2.3, 0.1, 6.8), end=elbow, role="coat", width=1.9, depth=1.9, chamfer=0.45)
        m.beam(f"Arm{side}__fore", start=(elbow[0], elbow[1] + 0.3, elbow[2]), end=hand, role="coat", width=1.9, depth=1.9, chamfer=0.4)
        cuff = tuple(elbow[q] + (hand[q] - elbow[q]) * 0.72 for q in range(3))
        m.beam(f"Arm{side}__cuff", start=cuff, end=hand, role="coatLight", width=2.25, depth=2.25, chamfer=0.35)
        d = [hand[q] - elbow[q] for q in range(3)]
        n = math.sqrt(sum(v * v for v in d))
        m.box(f"Arm{side}__hand", size=(1.35, 1.2, 1.35), at=tuple(hand[q] + d[q] / n * 0.45 for q in range(3)), role="skin", chamfer=0.35)
    hx, hy = -4.6, -2.95
    m.beam("Hammer__handle", start=(hx, hy, 2.4), end=(hx, hy, 9.6), role="grip", width=0.7, depth=0.7, chamfer=0.16)
    m.box("Hammer__knob", size=(1.0, 1.0, 0.6), at=(hx, hy, 2.4), role="steelDark", chamfer=0.2)
    m.box("Hammer__head", size=(2.5, 3.4, 2.5), at=(hx, hy, 9.9), role="steel", chamfer=0.35)
    for k, y in enumerate((-1.35, 1.35)):
        m.box(f"Hammer__band{k}", size=(2.85, 0.7, 2.85), at=(hx, hy + y, 9.9), role="steelDark", chamfer=0.3)
        m.box(f"HammerGlowA__face{k}", size=(2.3, 0.7, 2.3), at=(hx, hy + y * 1.5, 9.9), role="glow", chamfer=0.3)
    m.box("Hammer__cap", size=(1.2, 1.2, 0.5), at=(hx, hy, 11.3), role="steelDark", chamfer=0.18)

    # Jet d'eau, caché dans le ciré : deux tronçons et une gerbe d'écume
    for n, z in ((1, 4.5), (2, 4.6)):
        m.prism(f"Jet{n}__column", radius=1.6, height=2.6, at=(0, 0.1, z), role="water", sides=8, turn=22.5)
        for k in range(4):
            a = math.radians(k * 90 + n * 45)
            m.box(f"Jet{n}__streak{k}", size=(0.5, 0.5, 1.9), at=(math.cos(a) * 1.45, 0.1 + math.sin(a) * 1.45, z + 0.2 * (k % 2)), role="foam", chamfer=0.12)
    m.prism("Jet3__column", radius=1.6, height=1.5, at=(0, 0.1, 4.2), role="water", sides=8, turn=22.5, taper=1.3)
    for k in range(6):
        a = math.radians(k * 60)
        m.box(f"Jet3__foam{k}", size=(1.0, 1.0, 0.9), at=(math.cos(a) * 1.75, 0.1 + math.sin(a) * 1.75, 4.9 + 0.2 * (k % 2)), role="foam", chamfer=0.3)
    return m


BUILDERS = {"Pufferfish": pufferfish, "ThiefPelican": thief_pelican, "ShipKobold": ship_kobold}

PIVOTS = {
    "Pufferfish": {
        "Body": PUFFER_AT, "Head": (0, -1.2, 5.0), **{f"Puff{k}": PUFFER_AT for k in (*PUFFER_SIDES, *PUFFER_CORNERS)}, **{f"Spine{k}": PUFFER_AT for k in PUFFER_SIDES},
        "WingL": (3.9, 0.2, 4.6), "WingR": (-3.9, 0.2, 4.6), "Tail": (0, 4.2, 5.2),
    },
    "ThiefPelican": {
        "Body": (0, 0.5, 3.4), "Neck": (0, -0.7, 7.0), "Head": (0, -0.7, 9.7), "Jaw": (0, -2.9, 9.4), "Gem": (0, -6.9, 10.0), "Scarf": (0, 1.5, 12.2),
        "WingL": (3.2, -1.2, 6.9), "WingR": (-3.2, -1.2, 6.9), "Tail": (0, 3.6, 5.2), "LegFL": (1.55, 0.4, 3.0), "LegFR": (-1.55, 0.4, 3.0),
    },
    "ShipKobold": {
        "Body": (0, 0.1, 3.0), "Head": (0, 0.0, 7.5), "Beard": (0, -1.8, 8.0), "ArmL": (2.4, 0.1, 6.7), "ArmR": (-2.4, 0.1, 6.7), "Hammer": (-4.6, -2.95, 5.0),
        "LegFL": (1.35, 0.1, 2.6), "LegFR": (-1.35, 0.1, 2.6), "Jet1": (0, 0.1, 3.2), "Jet2": (0, 0.1, 3.3), "Jet3": (0, 0.1, 3.4),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "Pufferfish": {**{f"Spine{k}": f"Puff{k}" for k in PUFFER_SIDES}, "WingL": "PuffL", "WingR": "PuffR", "Tail": "PuffK"},
    "ThiefPelican": {"Head": "Neck", "Jaw": "Head", "Gem": "Head", "Scarf": "Head"},
    "ShipKobold": {"Beard": "Head", "Hammer": "ArmR"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {"Pufferfish": "#EE2A72", "ThiefPelican": "#1E5CF0", "ShipKobold": "#50D21E"}
