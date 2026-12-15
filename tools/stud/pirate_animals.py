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


# Bleu glacier tacheté, ventre pâle, bicorne prune galonné d'argent, écharpe et plume magenta, lumière blanc glacé
NARWHAL = dict(
    ice=fur("#8CCBEE"), iceLight=fur("#B9E4F8"), iceDark=fur("#4F8FC4"), spot=fur("#3F78B0"), belly=fur("#E4EEF4"), bellyShade=fur("#C3D6E4"), hat=fur("#4A2A5E"), hatDark=fur("#341C45"),
    scarf=fur("#F0329A"), scarfDark=fur("#B81E74"), silver=flat("#B8C4D6"), silverDark=flat("#7C8AA4"), lace=flat("#F2ECF4"), stache=flat("#341C45"), blush=flat("#F59AC0"), shard=flat("#CFF1FC"), glow=flat("#D9F7FF"),
)
TUSK = math.radians(9)  # la rapière monte un peu


def duelist_narwhal():
    # Narval bretteur (Secret) : un mousquetaire dressé sur sa queue, la poitrine en avant. Bleu glacier tacheté, ventre pâle ;
    # bicorne prune à galon d'argent et plume magenta (Hat, il l'ôte pour saluer), moustache en crocs, un sourcil levé ; écharpe
    # magenta dont les pans volent derrière. Sa dent torsadée luit blanc glacé et sort d'une garde de rapière en argent, cerclée
    # d'anneaux. Cinq éclats de glace (Chip1 à Chip5) sont cachés dans le corps : ils jaillissent quand il se plante au sol
    m = new("DuelistNarwhal", **NARWHAL)  # noqa: F821
    # Corps dressé : la base posée, le ventre en avant
    m.box("Body__base", size=(6.6, 6.8, 3.8), at=(0, 1.9, 1.95), role="ice", chamfer=1.3)
    m.box("Body__mid", size=(6.0, 5.6, 3.4), at=(0, 0.8, 4.3), role="ice", chamfer=1.2)
    m.box("Body__chest", size=(5.3, 4.7, 2.8), at=(0, 0.1, 6.2), role="ice", chamfer=1.0)
    m.box("Body__back0", size=(4.4, 2.6, 2.2), at=(0, 2.9, 5.0), role="iceDark", chamfer=0.7, rot=(28, 0, 0))
    m.box("Body__back1", size=(4.8, 3.0, 1.6), at=(0, 4.0, 3.4), role="iceDark", chamfer=0.6, rot=(20, 0, 0))
    m.box("Body__belly0", size=(5.0, 1.4, 2.7), at=(0, -1.15, 1.75), role="belly", chamfer=0.55)
    m.box("Body__belly1", size=(4.5, 1.2, 2.3), at=(0, -1.75, 4.0), role="belly", chamfer=0.5)
    m.box("Body__belly2", size=(3.9, 1.0, 1.9), at=(0, -2.05, 5.9), role="belly", chamfer=0.4)
    for k, (y, z, w) in enumerate(((-2.0, 2.85, 4.0), (-2.4, 4.95, 3.5))):
        m.box(f"Body__fold{k}", size=(w, 0.4, 0.4), at=(0, y, z), role="bellyShade", chamfer=0.12)
    for k, (s, y, z, w) in enumerate(((1, 2.4, 2.6, 1.1), (1, 0.6, 3.0, 0.7), (1, 3.9, 2.0, 0.8), (1, 1.6, 4.6, 0.9), (-1, 1.5, 2.2, 0.9), (-1, 3.3, 2.8, 1.1), (-1, 0.5, 4.5, 0.8), (-1, 2.3, 4.5, 0.6))):
        m.box(f"Body__spot{k}", size=(0.35, w, w), at=(s * (3.2 if z < 3.2 else 2.92), y, z), role="spot", chamfer=0.1)
    # Baudrier : il croise le ventre, boucle d'argent
    m.beam("Body__belt", start=(2.75, -2.2, 6.3), end=(-2.75, -2.1, 2.9), role="hat", width=0.6, depth=1.2, chamfer=0.14)
    m.box("Body__buckle", size=(1.35, 0.4, 1.35), at=(0.1, -2.62, 4.7), role="silver", chamfer=0.16, rot=(0, 32, 0))
    m.box("Body__buckleIn", size=(0.6, 0.3, 0.6), at=(0.1, -2.82, 4.7), role="hatDark", chamfer=0.06, rot=(0, 32, 0))

    # Écharpe : deux tours au cou, deux pans qui volent derrière, en deux pièces
    m.box("Body__scarf0", size=(5.9, 5.3, 1.0), at=(0, 0.0, 6.7), role="scarf", chamfer=0.4, rot=(6, 0, 0))
    m.box("Body__scarf1", size=(5.4, 4.9, 0.8), at=(0, -0.1, 7.45), role="scarfDark", chamfer=0.35, rot=(-4, 0, 0))
    m.box("Body__knot", size=(1.5, 1.1, 1.5), at=(-1.7, 2.75, 6.8), role="scarfDark", chamfer=0.35)
    for k, (x, z) in enumerate(((-2.3, 6.9), (-1.2, 6.4))):
        a, b, c = (x, 2.9, z), (x - 0.5 + k, 5.6, z + 0.5 - 0.7 * k), (x - 0.3 + 1.3 * k, 8.3, z + 0.1 - 1.2 * k)
        m.beam(f"Scarf__pan{k}", start=a, end=b, role="scarf", width=1.5, depth=0.45, chamfer=0.14)
        m.beam(f"ScarfTip__pan{k}", start=(b[0], b[1] - 0.3, b[2]), end=c, role="scarf", width=1.65, depth=0.42, chamfer=0.14)
        m.beam(f"ScarfTip__hem{k}", start=c, end=tuple(c[q] + (c[q] - b[q]) * 0.22 for q in range(3)), role="scarfDark", width=1.7, depth=0.46, chamfer=0.14)

    # Queue couchée au sol, nageoire en cœur relevée
    m.beam("Tail__main", start=(0, 4.0, 1.75), end=(0, 8.6, 1.35), role="ice", width=4.6, depth=3.3, chamfer=0.9, taper=0.62)
    m.beam("Tail__ridge", start=(0, 4.6, 3.35), end=(0, 8.4, 2.4), role="iceDark", width=2.4, depth=0.8, chamfer=0.25, taper=0.7)
    m.beam("Tail__under", start=(0, 4.0, 0.5), end=(0, 8.0, 0.5), role="belly", width=3.4, depth=0.8, chamfer=0.25, taper=0.65)
    for k, (s, y, w) in enumerate(((1, 5.6, 0.9), (-1, 6.5, 0.8), (1, 7.4, 0.6))):
        m.box(f"Tail__spot{k}", size=(0.35, w, w), at=(s * (2.12 - 0.19 * (y - 4.0)), y, 1.9), role="spot", chamfer=0.1)
    m.beam("TailTip__stalk", start=(0, 8.0, 1.4), end=(0, 10.3, 3.4), role="ice", width=2.5, depth=1.9, chamfer=0.5, taper=0.7)
    for side, s in (("L", 1), ("R", -1)):
        for k, (a, b, w, role) in enumerate((((0.3, 10.0, 3.1), (2.9, 10.9, 4.6), 2.2, "ice"), ((2.3, 10.6, 4.2), (4.5, 10.3, 5.2), 1.9, "iceDark"))):
            m.beam(f"TailTip__lobe{side}{k}", start=(s * a[0], *a[1:]), end=(s * b[0], *b[1:]), role=role, width=w, depth=0.75, chamfer=0.22, taper=0.95 if k == 0 else 0.45)

    # Nageoires : manchette de dentelle, paume sombre
    for side, s in (("L", 1), ("R", -1)):
        a, b, c = (s * 2.1, -0.2, 5.9), (s * 4.3, -0.5, 4.5), (s * 5.7, -1.6, 2.9)
        m.beam(f"Arm{side}__upper", start=a, end=b, role="ice", width=1.6, depth=2.0, chamfer=0.45)
        m.beam(f"Arm{side}__cuff", start=tuple(b[q] - (b[q] - a[q]) * 0.2 for q in range(3)), end=tuple(b[q] + (c[q] - b[q]) * 0.22 for q in range(3)), role="lace", width=2.0, depth=2.5, chamfer=0.3)
        m.beam(f"Arm{side}__paddle", start=b, end=c, role="ice", width=1.1, depth=2.3, chamfer=0.35)
        m.beam(f"Arm{side}__tip", start=tuple(b[q] + (c[q] - b[q]) * 0.86 for q in range(3)), end=tuple(c[q] + (c[q] - b[q]) * 0.32 for q in range(3)), role="iceDark", width=1.05, depth=2.1, chamfer=0.35, taper=0.6)

    # Tête
    hz = 10.3
    m.box("Head__main", size=(7.2, 6.2, 5.4), at=(0, -1.2, hz), role="ice", chamfer=1.5)
    m.box("Head__jaw", size=(6.2, 5.7, 2.1), at=(0, -1.35, hz - 1.95), role="belly", chamfer=0.8)
    m.box("Head__muzzle", size=(4.7, 1.5, 2.3), at=(0, -4.6, hz - 1.15), role="belly", chamfer=0.55)
    m.box("Head__nape", size=(5.0, 1.6, 3.6), at=(0, 1.75, hz + 0.1), role="iceDark", chamfer=0.6)
    for k, (s, y, z, w) in enumerate(((1, -0.2, 0.9, 1.1), (1, 1.2, -0.3, 0.8), (1, -1.7, -0.2, 0.6), (-1, 0.5, 0.6, 1.2), (-1, -1.2, 1.2, 0.7), (-1, -0.9, -0.5, 0.7))):
        m.box(f"Head__spot{k}", size=(0.35, w, w), at=(s * 3.46, y, hz + z), role="spot", chamfer=0.1)
    eyes(m, 2.25, -4.3, hz + 0.85, 1.35, 1.75)  # noqa: F821
    # Un sourcil froncé, l'autre levé : il défie
    m.beam("Head__browL", start=(1.25, -4.55, hz + 2.15), end=(3.3, -4.2, hz + 2.45), role="iceDark", width=0.75, depth=0.7, chamfer=0.16)
    m.beam("Head__browR", start=(-1.2, -4.55, hz + 1.65), end=(-3.3, -4.2, hz + 2.3), role="iceDark", width=0.8, depth=0.75, chamfer=0.16)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.95, 0.3, 0.55), at=(s * 2.75, -4.28, hz - 0.45), role="blush", chamfer=0.1)
        # Moustache en crocs
        m.beam(f"Head__stache{side}", start=(s * 1.0, -5.45, hz - 1.45), end=(s * 2.75, -5.3, hz - 1.95), role="stache", width=0.62, depth=0.6, chamfer=0.16)
        m.beam(f"Head__stacheTip{side}", start=(s * 2.6, -5.3, hz - 1.98), end=(s * 3.75, -5.0, hz - 0.95), role="stache", width=0.5, depth=0.5, chamfer=0.12, taper=0.4)
    m.box("Head__smile", size=(1.7, 0.25, 0.35), at=(0.5, -5.3, hz - 2.05), role="stache", chamfer=0.08, rot=(0, -10, 0))
    m.box("Head__goatee", size=(0.8, 0.7, 1.2), at=(0, -4.5, hz - 2.85), role="stache", chamfer=0.2)

    # Rapière : garde d'argent, dent torsadée qui luit, anneaux en biais
    base, lean = (0, -5.2, hz - 0.75), 90 - math.degrees(TUSK)

    def along(t, up=0.0):
        return (0, base[1] - math.cos(TUSK) * t + math.sin(TUSK) * up, base[2] + math.sin(TUSK) * t + math.cos(TUSK) * up)

    m.prism("Head__socket", radius=1.15, height=0.8, at=along(0.25), role="silverDark", sides=8, turn=22.5, rot=(lean, 0, 0))
    m.prism("Head__cup", radius=1.0, height=0.85, at=along(0.9), role="silver", sides=8, turn=22.5, rot=(lean, 0, 0), taper=1.62)
    m.prism("Head__rim", radius=1.75, height=0.3, at=along(1.4), role="silverDark", sides=8, turn=22.5, rot=(lean, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        p, q, r = along(1.35), along(1.5), along(2.3)
        m.beam(f"Head__quillon{side}", start=(s * 1.3, *p[1:]), end=(s * 2.9, *q[1:]), role="silver", width=0.5, depth=0.5, chamfer=0.12)
        m.beam(f"Head__curl{side}", start=(s * 2.75, *q[1:]), end=(s * 3.05, *r[1:]), role="silver", width=0.5, depth=0.5, chamfer=0.12)
    for k in range(8):
        t0, r = 1.2 + k * 1.25, 0.74 - 0.07 * k
        m.prism(f"HeadGlowA__twist{k}", radius=r, height=1.28, at=along(t0 + 0.63), role="glow", sides=6, turn=k * 20, rot=(lean, 0, 0), taper=0.91)
        if k:
            m.prism(f"Head__groove{k}", radius=r + 0.14, height=0.24, at=along(t0), role="silverDark" if k == 1 else "iceDark", sides=6, turn=k * 20, rot=(lean - 24, 0, 0))
    m.prism("HeadGlowA__point", radius=0.21, height=1.5, at=along(11.9), role="glow", sides=6, rot=(lean, 0, 0), taper=0.05)

    # Bicorne : deux ailes relevées, galon d'argent, cocarde et plume
    z = hz + 2.45
    m.box("Hat__crown", size=(5.8, 4.8, 2.2), at=(0, -1.0, z + 0.9), role="hatDark", chamfer=0.6)
    m.box("Hat__flap", size=(9.2, 6.0, 1.5), at=(0, -1.0, z + 0.65), role="hat", chamfer=0.25)
    m.box("Hat__peak", size=(8.8, 4.8, 3.6), at=(0, -1.0, z + 3.0), role="hat", taper=(0.42, 0.45))
    m.box("Hat__trimTop", size=(4.2, 2.6, 0.55), at=(0, -1.0, z + 4.85), role="silver", chamfer=0.14)
    for side, s in (("L", 1), ("R", -1)):
        for k, d in enumerate((-1, 1)):
            m.beam(f"Hat__trim{side}{k}", start=(s * 4.45, -1.0 + d * 2.4, z + 1.2), end=(s * 1.85, -1.0 + d * 1.08, z + 4.8), role="silver", width=0.62, depth=0.62, chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Hat__horn{side}", size=(3.4, 4.2, 1.2), at=(s * 5.1, -1.0, z + 1.5), role="hat", chamfer=0.3, rot=(0, s * -38, 0))
        m.box(f"Hat__hornTip{side}", size=(1.2, 2.8, 1.0), at=(s * 6.4, -1.0, z + 2.55), role="silver", chamfer=0.25, rot=(0, s * -46, 0))
    m.box("Hat__cockade", size=(1.7, 0.5, 1.7), at=(1.9, -4.3, z + 1.8), role="scarf", chamfer=0.45)
    m.box("Hat__cockadeIn", size=(0.75, 0.35, 0.75), at=(1.9, -4.6, z + 1.8), role="silver", chamfer=0.18)
    # Plume : quatre tronçons larges qui retombent derrière
    dots = ((2.3, -3.9, z + 2.3), (3.0, -2.4, z + 4.6), (3.9, 0.2, z + 5.9), (4.7, 3.0, z + 5.5), (5.1, 5.1, z + 3.7))
    for k, (w, role) in enumerate(((1.3, "scarfDark"), (2.2, "scarf"), (2.5, "scarf"), (2.0, "scarfDark"))):
        m.beam(f"Hat__plume{k}", start=dots[k], end=dots[k + 1], role=role, width=w, depth=0.75, chamfer=0.22, taper=1 if k < 3 else 0.5)
    for k in (1, 2):
        m.beam(f"Hat__quill{k}", start=tuple(v + 0.35 * (q == 2) for q, v in enumerate(dots[k])), end=tuple(v + 0.35 * (q == 2) for q, v in enumerate(dots[k + 1])), role="lace", width=0.4, depth=0.35)

    # Éclats de glace, cachés dans le corps
    for k, (x, y, r) in enumerate(((0, 1.2, 0.85), (1.5, 1.4, 0.7), (-1.5, 1.4, 0.7), (0.9, 3.0, 0.6), (-0.9, 3.0, 0.6))):
        m.crystal(f"Chip{k + 1}__ice", radius=r, height=2.6 + r * 0.6, at=(x, y, 0.9), role="shard", sides=6, tip=0.45)
    return m


# Vieux rose, défense cerclée de bronze, canon vert-de-gris, fer ardoise, sangles prune, mèche et flamme violettes
WALRUS = dict(
    rose=fur("#C4788A"), roseLight=fur("#DFA3A8"), roseDark=fur("#94506A"), belly=fur("#EBC2B4"), bellyShade=fur("#CF9A94"), pad=fur("#F0CDBC"), nose=flat("#5E2E46"), ivory=flat("#FFF3D8"), ivoryShade=flat("#DCC59A"),
    bronze=flat("#C98A4B"), bronzeDark=flat("#8C5A30"), verdigris=fur("#4FB59A"), verdiLight=fur("#8FDCC0"), verdiDark=fur("#2C766C"), iron=flat("#4A5468"), ironDark=flat("#2E3546"), strap=fur("#5A3355"), strapDark=flat("#3E2140"),
    scar=flat("#F3C9C4"), smoke=fur("#DCD3EA"), smokeDark=fur("#B3A6CC"), blind=flat("#C9D6DC"), glow=flat("#9A3DFF"),
)
GUN_AT, GUN_LEAN = (0, 4.2, 11.7), math.radians(33)  # tourillons du canon, et sa pente


def gun_point(t, up=0.0, x=0.0):
    # Point le long du canon : t vers la bouche, up au-dessus de l'axe
    c, s = math.cos(GUN_LEAN), math.sin(GUN_LEAN)
    return (x, GUN_AT[1] - c * t + s * up, GUN_AT[2] + s * t + c * up)


def cannoneer_walrus():
    # Morse canonnier (Secret) : un colosse vieux rose couturé de cicatrices, appuyé sur ses nageoires griffues. Un œil crevé, de
    # gros sourcils, des moustaches raides comme des clous ; une longue défense, et l'autre cassée net, cerclée de bronze. Sanglé
    # sur son dos, un canon de navire vert-de-gris, la bouche bordée de crocs de bronze ; une mèche violette brûle à la culasse.
    # Boulets au flanc droit, écouvillon au flanc gauche, plaque de fer à pointes sur l'épaule. Cachés dans le canon : le boulet
    # (Ball) et la flamme (Flare1) ; dans le corps : quatre bouffées de fumée (Puff1 à Puff4)
    m = new("CannoneerWalrus", **WALRUS)  # noqa: F821
    m.box("Body__chest", size=(9.0, 6.6, 8.6), at=(0, -2.4, 6.2), role="rose", chamfer=1.9)
    m.box("Body__back", size=(9.6, 8.2, 7.2), at=(0, 2.4, 4.9), role="rose", chamfer=1.8)
    m.box("Body__rump", size=(7.6, 5.2, 5.0), at=(0, 7.4, 3.2), role="rose", chamfer=1.4)
    m.box("Body__tail", size=(2.4, 1.6, 1.6), at=(0, 10.2, 2.0), role="roseDark", chamfer=0.45)
    m.box("Body__under", size=(7.2, 11.6, 1.6), at=(0, 1.6, 1.1), role="bellyShade", chamfer=0.5)
    m.box("Body__bib", size=(6.4, 1.8, 6.6), at=(0, -5.2, 5.3), role="belly", chamfer=0.85)
    for k, (z, w) in enumerate(((3.4, 4.6), (7.5, 4.6))):
        m.box(f"Body__fold{k}", size=(w, 0.4, 0.45), at=(0, -6.05, z), role="bellyShade", chamfer=0.12)
    m.box("Body__neck", size=(8.2, 5.8, 2.2), at=(0, -3.3, 10.3), role="roseDark", chamfer=0.8)
    m.box("Body__roll", size=(8.7, 1.6, 4.6), at=(0, 5.6, 4.6), role="roseDark", chamfer=0.6)
    # Vieilles cicatrices
    for k in range(3):
        m.box(f"Body__claw{k}", size=(0.25, 2.6 - 0.35 * k, 0.32), at=(-4.5, -3.2 + 0.2 * k, 8.1 - 0.85 * k), role="scar", chamfer=0.06, rot=(28, 0, 0))
    m.box("Body__gash", size=(0.25, 2.4, 0.35), at=(3.82, 7.6, 3.9), role="scar", chamfer=0.06, rot=(-24, 0, 0))
    # Sangles du canon, boucle en ancre sur la poitrine
    m.box("Body__strap0", size=(9.95, 1.3, 7.55), at=(0, 1.5, 4.9), role="strap", chamfer=1.9)
    m.box("Body__strap1", size=(9.95, 1.3, 7.55), at=(0, 4.2, 4.9), role="strap", chamfer=1.9)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__cross{side}", start=(s * 4.1, -5.1, 9.3), end=(s * 0.6, -6.3, 6.4), role="strap", width=0.8, depth=1.2, chamfer=0.16)
        for k, y in enumerate((1.5, 4.2)):
            m.box(f"Body__ring{side}{k}", size=(0.4, 1.6, 1.0), at=(s * 5.02, y, 7.0), role="bronze", chamfer=0.14)
    m.box("Body__anchorShank", size=(0.6, 0.6, 2.9), at=(0, -6.85, 5.6), role="bronze", chamfer=0.14)
    m.box("Body__anchorStock", size=(2.0, 0.5, 0.5), at=(0, -6.85, 6.5), role="bronze", chamfer=0.12)
    m.box("Body__anchorRing", size=(1.1, 0.5, 0.9), at=(0, -6.8, 7.3), role="bronzeDark", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__anchorArm{side}", start=(0, -6.85, 4.2), end=(s * 1.6, -6.85, 5.1), role="bronze", width=0.6, depth=0.6, chamfer=0.14, taper=0.6)
    # Plaque d'épaule à gauche, rivetée, trois pointes
    m.box("Body__plate0", size=(3.6, 4.8, 1.1), at=(3.75, -2.6, 9.75), role="iron", chamfer=0.3, rot=(0, 45, 0))
    m.box("Body__plate1", size=(2.4, 5.2, 0.9), at=(4.8, -2.6, 7.9), role="ironDark", chamfer=0.25, rot=(0, 80, 0))
    for k, y in enumerate((-4.2, -2.6, -1.0)):
        m.beam(f"Body__spike{k}", start=(3.7, y, 9.7), end=(5.3, y, 11.5 + 0.5 * (k == 1)), role="bronze", width=0.95, depth=0.95, chamfer=0.1, taper=0.12)
    # Trois boulets dans leur râtelier, au flanc droit
    m.box("Body__rack", size=(0.8, 5.4, 0.7), at=(-5.1, 2.9, 3.3), role="bronzeDark", chamfer=0.2)
    for k, y in enumerate((1.1, 2.9, 4.7)):
        m.box(f"Body__shot{k}", size=(1.75, 1.75, 1.75), at=(-5.35, y, 4.45), role="ironDark", chamfer=0.55)
        m.box(f"Body__shotLight{k}", size=(0.2, 0.5, 0.5), at=(-6.25, y - 0.2, 4.8), role="iron", chamfer=0.08)
    # Écouvillon au flanc gauche
    m.beam("Body__ramrod", start=(5.2, -0.6, 5.6), end=(5.2, 8.6, 6.6), role="ivoryShade", width=0.55, depth=0.55, chamfer=0.14)
    m.beam("Body__brush", start=(5.2, 7.2, 6.45), end=(5.2, 9.4, 6.69), role="strapDark", width=1.4, depth=1.4, chamfer=0.35)

    # Affût de fer posé sur le dos
    m.box("Body__bed", size=(5.4, 5.6, 1.2), at=(0, 4.0, 8.7), role="ironDark", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__cheek{side}", size=(0.9, 4.2, 2.6), at=(s * 2.5, 4.1, 10.2), role="iron", chamfer=0.25, taper=(1, 0.6))
        m.box(f"Body__cheekCap{side}", size=(1.15, 1.7, 1.3), at=(s * 2.5, GUN_AT[1], GUN_AT[2]), role="bronzeDark", chamfer=0.3)

    # Canon : culasse, fût, cerclages, bouche évasée à crocs
    lean = 90 - math.degrees(GUN_LEAN)
    gun = dict(sides=8, turn=22.5, rot=(lean, 0, 0))
    m.prism("Cannon__breech", radius=2.25, height=2.2, at=gun_point(-3.3), role="verdigris", **gun)
    m.prism("Cannon__end", radius=1.5, height=0.9, at=gun_point(-4.7), role="verdiDark", **gun)
    m.prism("Cannon__knob", radius=0.75, height=1.1, at=gun_point(-5.5), role="bronze", **gun)
    m.prism("Cannon__barrel0", radius=2.1, height=3.6, at=gun_point(-0.5), role="verdigris", taper=0.93, **gun)
    m.prism("Cannon__barrel1", radius=1.9, height=3.8, at=gun_point(3.0), role="verdiLight", taper=0.9, **gun)
    m.prism("Cannon__flare", radius=1.75, height=1.5, at=gun_point(5.5), role="verdigris", taper=1.3, **gun)
    m.prism("Cannon__lip", radius=2.45, height=0.6, at=gun_point(6.45), role="verdiDark", **gun)
    m.prism("Cannon__bore", radius=1.5, height=0.2, at=gun_point(6.72), role="ink", **gun)
    for k, (t, r) in enumerate(((-2.2, 2.5), (1.15, 2.28), (4.6, 2.05))):
        m.prism(f"Cannon__band{k}", radius=r, height=0.6, at=gun_point(t), role="bronze", **gun)
    m.box("Cannon__trunnion", size=(6.6, 1.1, 1.1), at=GUN_AT, role="bronze", chamfer=0.3, rot=(lean, 0, 0))
    for k in range(6):
        a = math.radians(60 * k + 30)
        x, up = math.cos(a) * 1.95, math.sin(a) * 1.95
        p, q = gun_point(6.5, up, x), gun_point(8.0, up * 1.02, x * 1.02)
        m.beam(f"Cannon__fang{k}", start=p, end=q, role="bronze", width=0.95, depth=0.95, chamfer=0.1, taper=0.15)
    for k, (t, x, up, w) in enumerate(((-0.6, 1.2, 1.75, 0.8), (0.1, 0.5, 2.0, 0.6), (2.6, -1.4, 1.2, 0.7))):
        m.box(f"Cannon__barnacle{k}", size=(w, w, 0.6), at=gun_point(t, up, x), role="pad", chamfer=0.18, rot=(-math.degrees(GUN_LEAN), 0, 0))
    # Mèche : un bout de corde, puis la lumière violette
    m.beam("Fuse__rope", start=gun_point(-3.3, 1.6), end=gun_point(-3.5, 3.1), role="ivoryShade", width=0.6, depth=0.6, chamfer=0.12)
    m.beam("FuseGlowA__burn", start=gun_point(-3.48, 2.9), end=gun_point(-4.1, 4.0), role="glow", width=0.7, depth=0.7, chamfer=0.14)
    for k, (dt, up, x, w) in enumerate(((-4.2, 4.3, 0, 1.7), (-3.9, 5.2, 0.5, 1.0), (-4.7, 5.3, -0.4, 1.1), (-4.4, 6.1, 0.1, 0.8))):
        m.box(f"FuseGlowA__spark{k}", size=(w, w, w), at=gun_point(dt, up, x), role="glow", chamfer=w * 0.25, rot=(20 * k, 30 * k, 45))
    # Cachés dans le fût : le boulet et la flamme ; dans le corps : la fumée
    m.prism("Ball__iron", radius=1.25, height=2.3, at=gun_point(1.0), role="ironDark", **gun)
    m.prism("Flare1__core", radius=0.6, height=3.0, at=gun_point(3.6), role="scar", taper=0.5, **gun)
    for k in range(4):
        a = math.radians(90 * k + 45)
        m.beam(f"Flare1GlowA__flame{k}", start=gun_point(2.0, math.sin(a) * 0.5, math.cos(a) * 0.5), end=gun_point(5.4, math.sin(a) * 1.0, math.cos(a) * 1.0), role="glow", width=0.8, depth=0.8, chamfer=0.12, taper=0.25)
    for k, (x, y, z, w) in enumerate(((-1.6, -2.2, 5.2, 3.6), (1.7, -2.0, 5.6, 3.2), (-1.4, 2.4, 4.6, 3.4), (1.6, 2.4, 4.8, 3.0))):
        n = f"Puff{k + 1}__"
        m.box(n + "main", size=(w, w, w * 0.85), at=(x, y, z), role="smoke", chamfer=w * 0.28)
        m.box(n + "lobe0", size=(w * 0.62,) * 3, at=(x + w * 0.38, y - w * 0.1, z + w * 0.25), role="smoke", chamfer=w * 0.17)
        m.box(n + "lobe1", size=(w * 0.55,) * 3, at=(x - w * 0.4, y + w * 0.12, z - w * 0.12), role="smokeDark", chamfer=w * 0.15)

    # Tête : crâne large, coussinets à moustaches, un œil crevé
    hz = 13.0
    m.box("Head__skull", size=(7.0, 5.6, 4.8), at=(0, -5.1, hz), role="rose", chamfer=1.4)
    m.box("Head__crest", size=(4.8, 4.2, 0.9), at=(0, -5.0, hz + 2.35), role="roseDark", chamfer=0.35)
    m.box("Head__chin", size=(4.4, 3.4, 1.7), at=(0, -6.9, hz - 2.9), role="roseLight", chamfer=0.5)
    m.box("Head__mouth", size=(4.0, 2.2, 0.6), at=(0, -7.9, hz - 2.25), role="nose", chamfer=0.12)
    m.box("Head__nose", size=(2.1, 1.1, 1.2), at=(0, -8.75, hz + 0.45), role="nose", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__pad{side}", size=(3.3, 2.7, 2.8), at=(s * 1.65, -8.15, hz - 0.85), role="pad", chamfer=0.75)
        m.box(f"Head__jowl{side}", size=(1.6, 3.6, 3.0), at=(s * 3.1, -5.9, hz - 1.4), role="roseLight", chamfer=0.6)
        for k, (x, z) in enumerate(((1.0, -0.2), (1.8, -0.8), (2.5, -0.2), (2.4, -1.5))):
            # Moustaches raides comme des clous
            m.box(f"Head__pore{side}{k}", size=(0.45, 0.2, 0.45), at=(s * x, -9.5, hz + z), role="bellyShade", chamfer=0.08)
            m.beam(f"Head__whisker{side}{k}", start=(s * x, -9.3, hz + z), end=(s * (x * 1.55 + 0.35), -10.5, hz + z - 0.75), role="ivory", width=0.34, depth=0.34, taper=0.5)
        m.box(f"Head__socket{side}", size=(1.9, 0.7, 1.5), at=(s * 2.15, -7.75, hz + 1.15), role="roseDark", chamfer=0.3)
        m.beam(f"Head__brow{side}", start=(s * 0.75, -8.25, hz + 1.5), end=(s * 3.3, -7.8, hz + 2.45), role="roseDark", width=1.2, depth=1.1, chamfer=0.3)
        # Oreilles : un trou cerclé de bronze
        m.box(f"Head__ear{side}", size=(0.6, 1.3, 1.3), at=(s * 3.45, -4.3, hz + 0.5), role="bronze", chamfer=0.3)
        m.box(f"Head__earHole{side}", size=(0.4, 0.65, 0.65), at=(s * 3.65, -4.3, hz + 0.5), role="nose", chamfer=0.12)
    m.box("Head__eyeL", size=(1.25, 0.4, 1.0), at=(2.1, -8.1, hz + 1.0), role="white", chamfer=0.15)
    m.box("Head__pupilL", size=(0.6, 0.25, 0.8), at=(1.9, -8.32, hz + 1.0), role="ink", chamfer=0.1)
    m.box("Head__eyeR", size=(1.25, 0.4, 0.9), at=(-2.1, -8.1, hz + 1.0), role="blind", chamfer=0.15)
    m.beam("Head__scarR", start=(-1.5, -8.95, hz + 2.6), end=(-2.75, -8.35, hz - 0.1), role="scar", width=0.38, depth=0.3, chamfer=0.06)
    # La grande défense, à gauche
    m.beam("Head__tuskL0", start=(1.75, -8.6, hz - 1.7), end=(2.2, -9.3, hz - 5.0), role="ivory", width=1.35, depth=1.35, chamfer=0.3, taper=0.85)
    m.beam("Head__tuskL1", start=(2.17, -9.25, hz - 4.8), end=(2.15, -8.8, hz - 8.2), role="ivory", width=1.12, depth=1.12, chamfer=0.25, taper=0.2)
    m.box("Head__gumL", size=(1.7, 1.7, 0.6), at=(1.8, -8.65, hz - 2.2), role="nose", chamfer=0.2)
    # L'autre, cassée net : deux cercles de bronze, un bord en dents de scie
    m.beam("Head__tuskR", start=(-1.75, -8.6, hz - 1.7), end=(-2.1, -9.2, hz - 4.5), role="ivory", width=1.35, depth=1.35, chamfer=0.25, taper=0.94)
    m.box("Head__gumR", size=(1.7, 1.7, 0.6), at=(-1.8, -8.65, hz - 2.2), role="nose", chamfer=0.2)
    for k, t in enumerate((0.5, 0.86)):
        m.box(f"Head__hoop{k}", size=(1.72, 1.72, 0.55), at=(-1.75 - 0.35 * t, -8.6 - 0.6 * t, hz - 1.7 - 2.8 * t), role="bronze", chamfer=0.2, rot=(-12, 7, 0))
    for k, (x, y, h) in enumerate(((-0.35, -0.3, 0.9), (0.35, -0.2, 0.5), (0.0, 0.35, 0.7))):
        m.beam(f"Head__break{k}", start=(-2.1 + x, -9.2 + y, hz - 4.3), end=(-2.15 + x, -9.25 + y, hz - 4.6 - h), role="ivoryShade", width=0.62, depth=0.62, taper=0.2)

    # Nageoires de devant : des piliers, large palme au sol, griffes
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.beam(leg + "arm", start=(s * 3.7, -2.8, 6.2), end=(s * 5.5, -4.0, 1.6), role="rose", width=3.6, depth=3.8, chamfer=0.95, taper=0.85)
        m.box(leg + "wrist", size=(3.5, 3.5, 1.6), at=(s * 5.6, -4.3, 1.3), role="roseDark", chamfer=0.5)
        for k, a in enumerate((2, 26, 50)):
            t = math.radians(a)
            x, y = math.sin(t), -math.cos(t)
            m.beam(leg + f"toe{k}", start=(s * 5.6, -4.3, 0.75), end=(s * (5.6 + x * 3.2), -4.3 + y * 3.2, 0.6), role="roseDark", width=1.5, depth=1.1, chamfer=0.3)
            m.beam(leg + f"claw{k}", start=(s * (5.6 + x * 3.0), -4.3 + y * 3.0, 0.6), end=(s * (5.6 + x * 4.3), -4.3 + y * 4.3, 0.28), role="ivory", width=0.7, depth=0.6, chamfer=0.08, taper=0.25)
        leg = f"LegB{side}__"
        m.beam(leg + "thigh", start=(s * 2.6, 7.6, 2.6), end=(s * 4.6, 9.0, 1.1), role="rose", width=2.6, depth=2.4, chamfer=0.6)
        for k, a in enumerate((25, 60, 95)):
            t = math.radians(a)
            x, y = math.sin(t), -math.cos(t)
            m.beam(leg + f"toe{k}", start=(s * 4.5, 9.0, 0.7), end=(s * (4.5 + x * 2.9), 9.0 + y * 2.9, 0.55), role="roseDark", width=1.3, depth=1.0, chamfer=0.28)
            m.beam(leg + f"claw{k}", start=(s * (4.5 + x * 2.7), 9.0 + y * 2.7, 0.5), end=(s * (4.5 + x * 3.7), 9.0 + y * 3.7, 0.26), role="ivory", width=0.55, depth=0.5, chamfer=0.08, taper=0.3)
    return m


# Pourpre et lilas, dents d'os, bois flotté blanchi, voile écrue, fer pâle, leurre cyan
ANGLER = dict(
    plum=fur("#8F2F86"), plumLight=fur("#C05CB0"), plumDark=fur("#561B5A"), belly=fur("#D9B4DC"), fin=fur("#6E2674"), ray=flat("#D07CC4"), gum=flat("#E0527F"), tongue=fur("#F07C98"), maw=flat("#2A0D2B"),
    bone=flat("#FFF1CF"), boneShade=flat("#E2CB9E"), wart=flat("#DE8FD0"), scar=flat("#F3C7DD"), sclera=flat("#F2F3BF"), drift=fur("#CFC3AC"), driftDark=fur("#9C8F80"), sail=fur("#EFE2C8"), sailDark=flat("#C9B596"), stripe=fur("#6F8CA8"),
    steel=flat("#93A9BC"), steelDark=flat("#566A82"), glow=flat("#00E8DC"),
)


def wreck_angler():
    # Baudroie des épaves (Divin) : presque tout est une gueule. Mâchoire du bas en avant, dents d'os qui se croisent, petits yeux
    # mauvais sous des arcades, l'œil droit pris dans un hublot. Elle marche sur ses nageoires griffues. Ce qu'elle a avalé
    # dépasse de sa peau : un mât brisé et sa voile en lambeaux (Sail), des bordés cloués au flanc, un harpon, une chaîne autour de
    # la queue. Au bout de son filament (Rod, RodTip), une lanterne de navire volée : sa lumière est le leurre (Lure). Cachées dans
    # le ventre : la barre de navire (Wheel) et deux planches (Chip1, Chip2)
    m = new("WreckAngler", **ANGLER)  # noqa: F821
    m.box("Body__core", size=(11.2, 9.8, 9.6), at=(0, 2.7, 6.7), role="plum", chamfer=2.1)
    m.box("Body__hump", size=(8.0, 7.4, 2.0), at=(0, 2.9, 11.4), role="plumDark", chamfer=0.7)
    m.box("Body__rump", size=(7.6, 4.8, 6.6), at=(0, 8.0, 6.6), role="plum", chamfer=1.5)
    m.box("Body__belly", size=(8.6, 10.6, 1.7), at=(0, 2.8, 1.95), role="belly", chamfer=0.55)
    m.box("Body__hinge", size=(12.2, 2.8, 6.4), at=(0, -0.1, 6.6), role="plumDark", chamfer=0.9)
    # Le gosier : un gouffre sombre, deux bourrelets de chair et des crocs plantés au fond
    m.box("Body__throat", size=(10.4, 0.9, 7.6), at=(0, -2.15, 6.9), role="maw", chamfer=0.3)
    for k, w in enumerate((7.6, 5.0)):
        z0, z1 = 6.9 - w * 0.36, 6.9 + w * 0.36
        for s in (1, -1):
            m.box(f"Body__gullet{k}{'L' if s > 0 else 'R'}", size=(0.7, 0.5, w * 0.6), at=(s * w / 2, -2.6, 6.9), role="gum", chamfer=0.14)
            m.box(f"Body__gullet{k}{'T' if s > 0 else 'B'}", size=(w * 0.75, 0.5, 0.7), at=(0, -2.6, z1 if s > 0 else z0), role="gum", chamfer=0.14)
    for k in range(4):
        for s, d in ((1, "T"), (-1, "B")):
            m.beam(f"Body__hook{d}{k}", start=(-2.1 + 1.4 * k, -2.7, 6.9 + s * 2.5), end=(-2.0 + 1.35 * k, -3.2, 6.9 + s * 1.3), role="boneShade", width=0.6, depth=0.6, chamfer=0.08, taper=0.15)
    for side, s in (("L", 1), ("R", -1)):
        # Ouïes : trois fentes derrière la mâchoire
        for k in range(3):
            m.box(f"Body__gill{side}{k}", size=(0.4, 0.5, 3.0 - 0.5 * k), at=(s * 5.6, 2.3 + 1.0 * k, 5.1), role="plumDark", chamfer=0.1, rot=(14, 0, 0))
        for k, (y, z, w) in enumerate(((4.6, 9.4, 1.1), (6.2, 8.0, 0.8), (3.2, 10.6, 0.8), (9.0, 8.4, 0.8))):
            x = 3.7 if y > 8 else 4.9 if z > 9 else 5.4
            m.box(f"Body__wart{side}{k}", size=(w, w, w), at=(s * x, y, z), role="wart", chamfer=w * 0.25, rot=(0, 0, 20 * k))
    # Crête : des rayons d'os dans une voile de peau déchirée
    for k, (y, h) in enumerate(((0.4, 2.4), (2.4, 3.6), (4.4, 3.0), (6.4, 2.0))):
        m.beam(f"Body__spine{k}", start=(0, y, 11.8 - 0.35 * max(k - 1, 0)), end=(0, y + 1.5, 12.2 + h), role="bone", width=0.62, depth=0.62, chamfer=0.1, taper=0.3)
        m.box(f"Body__web{k}", size=(0.4, 1.9, h * 0.75), at=(0, y + 1.25, 12.0 + h * 0.3), role="ray", chamfer=0.08, rot=(-30, 0, 0))

    # Le mât brisé planté dans le dos, penché derrière elle
    m.beam("Body__mast0", start=(-2.6, 5.0, 10.2), end=(-4.5, 7.5, 18.0), role="drift", width=1.5, depth=1.5, chamfer=0.3, taper=0.88)
    for k, (x, y, h) in enumerate(((-0.35, -0.3, 1.6), (0.35, 0.1, 0.9), (-0.1, 0.4, 1.2))):
        m.beam(f"Body__splinter{k}", start=(-4.45 + x, 7.45 + y, 17.6), end=(-4.65 + x, 7.7 + y, 18.0 + h), role="boneShade", width=0.6, depth=0.6, taper=0.2)
    for k, t in enumerate((0.16, 0.62)):
        m.box(f"Body__mastBand{k}", size=(1.9, 1.9, 0.6), at=(-2.6 - 1.9 * t, 5.0 + 2.5 * t, 10.2 + 7.8 * t), role="steelDark", chamfer=0.25, rot=(-17, -13, 0))
    m.box("Body__wound", size=(2.9, 2.9, 0.9), at=(-2.75, 5.2, 11.6), role="gum", chamfer=0.35, rot=(-17, -13, 0))
    m.beam("Body__yard", start=(-8.2, 6.1, 15.2), end=(-0.6, 7.1, 16.7), role="driftDark", width=0.95, depth=0.95, chamfer=0.2)
    for k, (x, w, h) in enumerate(((-7.35, 1.45, 3.4), (-5.9, 1.45, 5.0), (-4.45, 1.45, 4.1), (-3.0, 1.45, 5.4), (-1.6, 1.35, 2.9))):
        top = 15.2 + (x + 8.2) * 0.2
        y = 6.1 + (x + 8.2) * 0.13
        m.box(f"Sail__strip{k}", size=(w, 0.4, h), at=(x, y + 0.75, top - h / 2), role="stripe" if k % 2 else "sail", chamfer=0.08)
        m.box(f"Sail__hem{k}", size=(w * 0.5, 0.42, 0.8), at=(x + w * 0.22 * (-1) ** k, y + 0.75, top - h - 0.35), role="steelDark" if k % 2 else "sailDark", chamfer=0.06)
        m.box(f"Sail__loop{k}", size=(0.4, 1.3, 1.3), at=(x, y + 0.1, top), role="steelDark", chamfer=0.15)

    # Bordés de coque cloués dans le flanc gauche, un harpon
    for k, (y0, z0, y1, z1, role) in enumerate(((0.9, 9.7, 7.6, 8.6, "drift"), (1.8, 8.1, 8.8, 7.2, "driftDark"), (0.6, 6.5, 6.6, 5.9, "drift"))):
        x, lean = 5.75 + 0.12 * k, 0.9 if k == 1 else 0
        m.beam(f"Body__plank{k}", start=(x, y0, z0), end=(x - lean, y1, z1), role=role, width=0.6, depth=1.45, chamfer=0.12)
        for n, t in enumerate((0.12, 0.6)):
            m.box(f"Body__nail{k}{n}", size=(0.3, 0.45, 0.45), at=(x + 0.36 - lean * t, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t), role="steelDark", chamfer=0.1)
    m.beam("Body__harpoon", start=(2.6, 5.4, 10.2), end=(6.6, 9.6, 16.2), role="steel", width=0.6, depth=0.6, chamfer=0.14)
    m.box("Body__harpoonRing", size=(1.3, 1.3, 0.5), at=(6.6, 9.6, 16.2), role="steelDark", chamfer=0.2, rot=(-35, 34, 0))
    m.box("Body__harpoonWound", size=(1.7, 1.7, 0.8), at=(3.0, 5.8, 10.9), role="gum", chamfer=0.25, rot=(-30, 28, 0))
    for k, (x, y, z, w) in enumerate(((-5.5, 4.6, 6.4, 1.3), (-5.6, 6.0, 5.2, 1.0), (-5.6, 5.9, 7.0, 0.8))):
        m.prism(f"Body__barnacle{k}", radius=w * 0.62, height=0.9, at=(x, y, z), role="boneShade", sides=6, taper=0.6, rot=(0, -90, 0))

    # Queue courte, éventail de rayons, chaîne d'ancre enroulée
    m.box("Tail__stalk", size=(3.8, 3.6, 4.2), at=(0, 11.2, 6.8), role="plum", chamfer=0.9)
    for k in range(5):
        a = math.radians(-52 + 26 * k)
        c, s = math.cos(a), math.sin(a)
        long = (4.6, 5.0, 4.4, 5.2, 4.8)[k]
        m.beam(f"Tail__ray{k}", start=(0, 12.2, 6.8 + s * 0.8), end=(0, 11.9 + c * long, 6.8 + s * (long + 0.6)), role="plumLight", width=0.75, depth=0.75, chamfer=0.12, taper=0.45)
        if k < 4:
            b = a + math.radians(13)
            m.beam(f"Tail__web{k}", start=(0, 12.4, 6.8 + math.sin(b) * 0.8), end=(0, 11.9 + math.cos(b) * 3.7, 6.8 + math.sin(b) * 4.3), role="fin", width=0.36, depth=1.9, chamfer=0.06)
    for k in range(8):
        a = math.radians(45 * k + 22)
        x, z = math.sin(a), math.cos(a)
        x, z = (v * 2.2 / max(abs(x), abs(z)) for v in (x, z))
        wide = k % 2 == 0
        m.box(f"Tail__chain{k}", size=(1.5, 0.9 if wide else 0.45, 0.45 if wide else 0.9), at=(x * 0.92, 10.9 + 0.14 * k, 6.8 + z), role="steel" if wide else "steelDark", chamfer=0.14, rot=(0, math.degrees(a), 0))

    # Haut du crâne : la lèvre, le palais, les dents du dessus
    m.box("Head__skull", size=(11.8, 8.4, 4.8), at=(0, -4.2, 10.9), role="plum", chamfer=1.6)
    m.box("Head__crown", size=(8.6, 6.6, 1.3), at=(0, -3.4, 13.4), role="plumDark", chamfer=0.45)
    m.box("Head__snout", size=(9.6, 1.6, 1.7), at=(0, -8.0, 9.6), role="plumLight", chamfer=0.5)
    m.box("Head__palate", size=(10.2, 7.0, 0.6), at=(0, -4.5, 8.45), role="maw")
    m.box("Head__lip", size=(10.8, 1.3, 1.1), at=(0, -8.2, 8.55), role="gum", chamfer=0.32)
    for k, (x, long) in enumerate(((-4.5, 2.4), (-2.9, 3.5), (-1.2, 2.3), (0.5, 3.8), (2.2, 2.6), (3.9, 3.3))):
        m.beam(f"Head__fang{k}", start=(x, -8.2, 8.5), end=(x * 1.03 + 0.15 * (-1) ** k, -8.75, 8.3 - long), role="bone", width=1.05, depth=0.95, chamfer=0.12, taper=0.14)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__lip{side}", size=(1.2, 6.6, 1.1), at=(s * 5.2, -4.9, 8.55), role="gum", chamfer=0.32)
        for k, (y, long) in enumerate(((-6.9, 2.9), (-5.2, 2.1), (-3.6, 2.6), (-2.1, 1.5))):
            m.beam(f"Head__fang{side}{k}", start=(s * 5.2, y, 8.5), end=(s * 5.45, y - 0.2, 8.3 - long), role="bone", width=0.95, depth=0.95, chamfer=0.1, taper=0.14)
        # Œil petit et mauvais sous son arcade
        m.box(f"Head__socket{side}", size=(3.2, 0.7, 2.3), at=(s * 3.2, -8.35, 11.6), role="plumDark", chamfer=0.3)
        m.box(f"Head__eye{side}", size=(2.0, 0.5, 1.3), at=(s * 3.15, -8.6, 11.45), role="sclera", chamfer=0.18)
        m.box(f"Head__pupil{side}", size=(0.6, 0.3, 1.2), at=(s * 2.75, -8.85, 11.45), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.35, 0.2, 0.4), at=(s * 2.75 - 0.35, -8.95, 11.85), role="white")
        m.beam(f"Head__brow{side}", start=(s * 1.2, -8.7, 11.75), end=(s * 5.3, -8.0, 13.3), role="plumDark", width=1.5, depth=1.3, chamfer=0.32)
        m.beam(f"Head__horn{side}", start=(s * 4.9, -5.4, 12.6), end=(s * 6.7, -4.0, 15.2), role="bone", width=1.2, depth=1.2, chamfer=0.16, taper=0.2)
        m.beam(f"Head__spike{side}", start=(s * 5.2, -2.4, 11.8), end=(s * 7.4, -1.0, 13.2), role="bone", width=0.95, depth=0.95, chamfer=0.12, taper=0.2)
    # Le hublot où son œil droit est resté pris
    for k in range(8):
        a0, a1 = math.radians(45 * k - 22.5), math.radians(45 * k + 22.5)
        m.beam(f"Head__porthole{k}", start=(-3.15 + math.cos(a0) * 1.95, -9.0, 11.5 + math.sin(a0) * 1.95), end=(-3.15 + math.cos(a1) * 1.95, -9.0, 11.5 + math.sin(a1) * 1.95), role="steel", width=0.75, depth=0.8, chamfer=0.12)
        if k % 2 == 0:
            a = math.radians(45 * k + 45)
            m.box(f"Head__bolt{k}", size=(0.5, 0.35, 0.5), at=(-3.15 + math.cos(a) * 1.85, -9.45, 11.5 + math.sin(a) * 1.85), role="steelDark", chamfer=0.12)
    for k in range(3):
        m.box(f"Head__scar{k}", size=(0.32, 0.25, 2.2 - 0.4 * k), at=(0.1 + 0.75 * k, -8.46, 11.9 - 0.2 * k), role="scar", chamfer=0.06, rot=(0, 24, 0))

    # Mâchoire du bas, bien en avant
    m.box("Jaw__base", size=(12.6, 10.2, 3.3), at=(0, -5.0, 3.0), role="plum", chamfer=1.1)
    m.box("Jaw__chin", size=(9.2, 2.4, 2.7), at=(0, -9.8, 3.2), role="plumLight", chamfer=0.8)
    m.box("Jaw__under", size=(8.4, 7.6, 0.9), at=(0, -5.4, 1.2), role="belly", chamfer=0.3)
    m.box("Jaw__floor", size=(10.4, 8.4, 0.5), at=(0, -5.2, 4.6), role="maw")
    m.box("Jaw__tongue", size=(5.4, 6.2, 0.9), at=(0, -5.4, 5.1), role="tongue", chamfer=0.3)
    m.box("Jaw__tongueTip", size=(3.6, 1.4, 0.8), at=(0, -8.4, 5.35), role="tongue", chamfer=0.28, rot=(12, 0, 0))
    m.box("Jaw__lip", size=(11.8, 1.4, 1.2), at=(0, -10.1, 4.75), role="gum", chamfer=0.35)
    for k, (x, long) in enumerate(((-3.6, 3.2), (-2.0, 4.1), (-0.35, 2.7), (1.35, 4.3), (3.1, 3.0))):
        m.beam(f"Jaw__fang{k}", start=(x, -10.2, 4.8), end=(x * 1.04 - 0.15 * (-1) ** k, -10.75, 5.0 + long), role="bone", width=1.1, depth=1.0, chamfer=0.12, taper=0.14)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__lip{side}", size=(1.3, 8.2, 1.2), at=(s * 5.6, -5.6, 4.75), role="gum", chamfer=0.35)
        # Les deux crocs de devant dépassent du museau
        m.beam(f"Jaw__tusk{side}0", start=(s * 5.3, -9.9, 4.8), end=(s * 6.0, -10.9, 8.2), role="bone", width=1.45, depth=1.45, chamfer=0.2, taper=0.72)
        m.beam(f"Jaw__tusk{side}1", start=(s * 5.97, -10.85, 8.0), end=(s * 5.7, -10.5, 10.9), role="bone", width=1.04, depth=1.04, chamfer=0.14, taper=0.14)
        for k, (y, long) in enumerate(((-7.9, 2.6), (-6.2, 3.3), (-4.4, 2.2), (-2.8, 2.4))):
            m.beam(f"Jaw__fang{side}{k}", start=(s * 5.85, y, 4.8), end=(s * 6.25, y - 0.2, 5.0 + long), role="bone", width=0.95, depth=0.95, chamfer=0.1, taper=0.14)
        m.box(f"Jaw__wart{side}", size=(1.0, 1.0, 1.0), at=(s * 6.2, -6.4, 2.6), role="wart", chamfer=0.25)
        m.box(f"Jaw__wartB{side}", size=(0.8, 0.8, 0.8), at=(s * 6.2, -3.4, 3.2), role="wart", chamfer=0.2)
    for k, x in enumerate((-2.6, 0.2, 2.8)):
        m.beam(f"Jaw__barbel{k}", start=(x, -10.6, 2.4), end=(x * 1.1, -11.7, 1.1), role="ray", width=0.55, depth=0.55, chamfer=0.1, taper=0.5)

    # Filament de pêche et lanterne
    m.box("Rod__root", size=(2.2, 2.2, 1.2), at=(0, -4.0, 14.2), role="plumLight", chamfer=0.4)
    m.beam("Rod__a", start=(0, -4.0, 14.4), end=(0, -3.6, 17.6), role="plumLight", width=1.15, depth=1.15, chamfer=0.25)
    m.beam("Rod__b", start=(0, -3.65, 17.3), end=(0, -5.6, 19.9), role="plumLight", width=1.05, depth=1.05, chamfer=0.22)
    m.beam("RodTip__a", start=(0, -5.4, 19.7), end=(0, -8.4, 20.7), role="plumLight", width=0.9, depth=0.9, chamfer=0.2)
    m.beam("RodTip__b", start=(0, -8.2, 20.7), end=(0, -10.6, 19.7), role="plumLight", width=0.75, depth=0.75, chamfer=0.16)
    for k, (y, z) in enumerate(((-3.8, 16.0), (-4.7, 18.8))):
        m.box(f"Rod__knot{k}", size=(1.5, 1.5, 0.6), at=(0, y, z), role="wart", chamfer=0.25, rot=(35 * k, 0, 0))
    m.box("RodTip__knot", size=(1.2, 0.6, 1.2), at=(0, -8.3, 20.7), role="wart", chamfer=0.25)
    m.box("Lure__hook", size=(0.5, 0.5, 1.3), at=(0, -10.5, 19.2), role="steelDark", chamfer=0.1)
    m.prism("Lure__cap", radius=2.2, height=0.9, at=(0, -10.5, 18.3), role="steel", sides=4, turn=45, taper=0.45)
    m.box("Lure__lid", size=(3.2, 3.2, 0.5), at=(0, -10.5, 17.75), role="steelDark", chamfer=0.14)
    m.box("LureGlowA__light", size=(2.5, 2.5, 2.7), at=(0, -10.5, 16.2), role="glow", chamfer=0.45)
    for k, (a, b) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        m.box(f"Lure__post{k}", size=(0.42, 0.42, 2.8), at=(a * 1.32, -10.5 + b * 1.32, 16.2), role="steel", chamfer=0.08)
    m.box("Lure__base", size=(3.2, 3.2, 0.6), at=(0, -10.5, 14.65), role="steelDark", chamfer=0.16)

    # Nageoires : des bras courts, une main palmée à griffes
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.beam(leg + "arm", start=(s * 4.9, 1.8, 4.8), end=(s * 8.0, 0.8, 1.5), role="plum", width=3.0, depth=3.2, chamfer=0.8, taper=0.85)
        m.box(leg + "palm", size=(3.2, 3.2, 1.3), at=(s * 8.2, 0.4, 0.95), role="plumDark", chamfer=0.4)
        for k, a in enumerate((-8, 22, 52, 82)):
            t = math.radians(a)
            x, y = math.sin(t), -math.cos(t)
            m.beam(leg + f"ray{k}", start=(s * 8.2, 0.4, 0.8), end=(s * (8.2 + x * 3.5), 0.4 + y * 3.5, 0.55), role="plumLight", width=1.0, depth=0.95, chamfer=0.22)
            m.beam(leg + f"claw{k}", start=(s * (8.2 + x * 3.3), 0.4 + y * 3.3, 0.55), end=(s * (8.2 + x * 4.6), 0.4 + y * 4.6, 0.24), role="bone", width=0.7, depth=0.6, chamfer=0.08, taper=0.25)
            if k < 3:
                t = math.radians(a + 15)
                m.beam(leg + f"web{k}", start=(s * 8.2, 0.4, 0.62), end=(s * (8.2 + math.sin(t) * 3.0), 0.4 - math.cos(t) * 3.0, 0.42), role="fin", width=1.3, depth=0.4, chamfer=0.06)
        leg = f"LegB{side}__"
        m.beam(leg + "thigh", start=(s * 3.0, 7.6, 4.2), end=(s * 5.2, 8.6, 1.2), role="plum", width=2.5, depth=2.5, chamfer=0.6, taper=0.85)
        for k, a in enumerate((15, 50, 85)):
            t = math.radians(a)
            x, y = math.sin(t), -math.cos(t)
            m.beam(leg + f"ray{k}", start=(s * 5.1, 8.6, 0.75), end=(s * (5.1 + x * 2.7), 8.6 + y * 2.7, 0.5), role="plumLight", width=0.95, depth=0.9, chamfer=0.2)
            m.beam(leg + f"claw{k}", start=(s * (5.1 + x * 2.5), 8.6 + y * 2.5, 0.5), end=(s * (5.1 + x * 3.6), 8.6 + y * 3.6, 0.24), role="bone", width=0.6, depth=0.5, chamfer=0.07, taper=0.3)

    # Cachées dans le ventre : la barre à huit poignées, debout face à l'avant, et deux éclats de planche
    cy, cz = 3.4, 6.7
    for k in range(8):
        a0, a1, a = math.radians(45 * k - 22.5), math.radians(45 * k + 22.5), math.radians(45 * k)
        m.beam(f"Wheel__rim{k}", start=(math.cos(a0) * 2.75, cy, cz + math.sin(a0) * 2.75), end=(math.cos(a1) * 2.75, cy, cz + math.sin(a1) * 2.75), role="drift", width=0.95, depth=1.0, chamfer=0.14)
        m.beam(f"Wheel__spoke{k}", start=(math.cos(a) * 0.6, cy, cz + math.sin(a) * 0.6), end=(math.cos(a) * 2.6, cy, cz + math.sin(a) * 2.6), role="driftDark", width=0.5, depth=0.5)
        m.beam(f"Wheel__grip{k}", start=(math.cos(a) * 2.9, cy, cz + math.sin(a) * 2.9), end=(math.cos(a) * 4.05, cy, cz + math.sin(a) * 4.05), role="driftDark", width=0.7, depth=0.7, chamfer=0.14)
    m.prism("Wheel__hub", radius=1.0, height=1.3, at=(0, cy, cz), role="steel", sides=8, turn=22.5, rot=(90, 0, 0))
    m.box("Wheel__cap", size=(0.8, 1.6, 0.8), at=(0, cy, cz), role="steelDark", chamfer=0.2)
    m.box("Chip1__wood", size=(3.2, 0.5, 1.2), at=(-2.0, 5.2, 7.2), role="drift", chamfer=0.1)
    m.box("Chip1__nail", size=(0.4, 0.7, 0.4), at=(-1.1, 5.2, 7.2), role="steelDark", chamfer=0.1)
    m.box("Chip2__wood", size=(2.4, 0.5, 1.0), at=(2.0, 5.2, 6.0), role="driftDark", chamfer=0.1)
    return m


# Eau turquoise et abysse, écume, crocs d'ivoire, lumière rouge corail
CHARYBDIS = dict(
    sea=fur("#1FA9BE"), seaLight=fur("#63DCD8"), deep=fur("#12708F"), abyss=fur("#103F63"), foam=fur("#DDF4EE"), foamShade=fur("#A9DEE0"), gum=flat("#C23B5E"), ivory=flat("#FFEFC8"), ivoryShade=flat("#E3C893"), maw=flat("#1A0E2A"), glow=flat("#FF3B2A"),
)
MAW = (0, -2.4, 13.2)  # centre de la gueule ; son axe est droit devant
COLUMN_Y = 1.8  # axe de la colonne d'eau


def charybdis():
    # Charybde (Divin) : un tourbillon vivant. Une colonne d'eau dressée sur son remous (Ledge, cinq bras d'écume en spirale), deux
    # anneaux crantés qui tournent autour (RingA, RingB) ; en haut, la gueule ronde grande ouverte vers l'avant : une couronne de
    # vagues (Collar), les grands crocs de la lèvre, puis deux meules de crocs qui tournent à l'envers l'une de l'autre (MawA, MawB)
    # et, au fond, la lumière corail. Deux yeux en fente sous une vague qui déferle ; derrière, l'entonnoir finit en corne enroulée.
    # Deux bras d'eau finissent en vagues griffues. Cachés dans la colonne : deux trombes (Spout1, Spout2), quatre jets
    # (Jet1 à Jet4) et six paquets d'eau (Drop1 à Drop6)
    # APRÈS A.mount, coucher l'articulation des trois pièces qui tournent autour de la gueule (Spin ne tourne qu'autour de l'axe
    # vertical d'une articulation), sinon elles tournent comme des toupies. En mode édition :
    #   local T = CFrame.Angles(math.rad(90), 0, 0)
    #   for _, d in game.ReplicatedStorage.Assets.Animals.Charybdis:GetDescendants() do
    #       if d:IsA("Motor6D") and table.find({ "Collar", "MawA", "MawB" }, d.Name) then d.C0 *= T; d.C1 *= T end
    #   end
    m = new("Charybdis", **CHARYBDIS)  # noqa: F821
    cy = COLUMN_Y
    mx, _, mz = MAW

    def hoop(name, r, y, w, d, role, n=8):
        # Anneau face à l'avant, autour de l'axe de la gueule : w = épaisseur, d = profondeur
        half = math.pi / n
        far = r / math.cos(half)
        for k in range(n):
            a0, a1 = 2 * half * k - half, 2 * half * k + half
            m.beam(f"{name}{k}", start=(mx + math.cos(a0) * far, y, mz + math.sin(a0) * far), end=(mx + math.cos(a1) * far, y, mz + math.sin(a1) * far), role=role(k) if callable(role) else role, width=w, depth=d, chamfer=min(w, d) * 0.16)

    def flat_hoop(name, r, z, w, d, role, n=8):
        # Anneau couché autour de la colonne
        half = math.pi / n
        far = r / math.cos(half)
        for k in range(n):
            a0, a1 = 2 * half * k - half, 2 * half * k + half
            m.beam(f"{name}{k}", start=(math.cos(a0) * far, cy + math.sin(a0) * far, z), end=(math.cos(a1) * far, cy + math.sin(a1) * far, z), role=role(k) if callable(role) else role, width=w, depth=d, chamfer=min(w, d) * 0.16)

    # Colonne d'eau, plus large en haut, striée d'écume en spirale
    for k, (z0, z1, r0, r1, role) in enumerate(((0.3, 3.4, 2.7, 2.9, "deep"), (3.4, 6.4, 3.0, 3.4, "sea"), (6.4, 10.6, 3.5, 4.1, "deep"))):
        m.prism(f"Body__column{k}", radius=r0, height=z1 - z0, at=(0, cy, (z0 + z1) / 2), role=role, sides=8, turn=22.5, taper=r1 / r0)
    for k in range(4):
        for n in range(3):
            a0, a1 = math.radians(90 * k + 38 * n), math.radians(90 * k + 38 * (n + 1))
            z0, z1 = 0.9 + 2.9 * n, 0.9 + 2.9 * (n + 1)
            r0, r1 = 2.75 + 0.4 * n, 2.75 + 0.4 * (n + 1)
            m.beam(f"Body__streak{k}{n}", start=(math.cos(a0) * r0, cy + math.sin(a0) * r0, z0), end=(math.cos(a1) * r1, cy + math.sin(a1) * r1, z1), role="foamShade" if k % 2 else "seaLight", width=0.9, depth=0.9, chamfer=0.14)

    # Le remous : un creux sombre et cinq bras de vague, au ras du sol
    m.prism("Ledge__pool", radius=3.5, height=0.4, at=(0, cy, 0.2), role="deep", sides=8, turn=22.5)
    m.prism("Ledge__hole", radius=2.3, height=0.2, at=(0, cy, 0.45), role="maw", sides=8, turn=22.5)
    for k in range(5):
        a = 2 * math.pi * k / 5
        path = [(2.7, 0.0), (4.3, 0.5), (5.6, 1.05), (6.3, 1.6)]
        pts = [(math.cos(a + t) * r, cy + math.sin(a + t) * r) for r, t in path]
        for n in range(3):
            w, h = (1.7, 1.45, 0.95)[n], (0.9, 1.15, 0.8)[n]
            m.beam(f"Ledge__arm{k}{n}", start=(*pts[n], h / 2), end=(*pts[n + 1], h / 2), role=("deep", "sea", "seaLight")[n], width=w, depth=h, chamfer=0.12, taper=0.9 if n < 2 else 0.35)
        for n in (0, 1):
            (x0, y0), (x1, y1) = pts[n], pts[n + 1]
            m.beam(f"Ledge__foam{k}{n}", start=(x0 * 1.06, cy + (y0 - cy) * 1.06, 1.0 + 0.15 * n), end=(x1 * 1.06, cy + (y1 - cy) * 1.06, 1.2 - 0.1 * n), role="foam", width=0.6, depth=0.5, chamfer=0.1)

    # Anneaux crantés autour de la colonne : des dents de vague couchées dans le sens de la rotation
    for piece, z, r, tall in (("RingA", 3.0, 3.55, 1.2), ("RingB", 5.5, 4.05, 1.2)):
        flat_hoop(piece + "__hoop", r, z, 1.15, tall, lambda k: "sea" if k % 2 else "seaLight")
        for k in range(8):
            a, b = math.radians(45 * k), math.radians(45 * k + 24)
            m.beam(f"{piece}__wave{k}", start=(math.cos(a) * (r + 0.2), cy + math.sin(a) * (r + 0.2), z), end=(math.cos(b) * (r + 1.9), cy + math.sin(b) * (r + 1.9), z + 0.35), role="foam", width=1.1, depth=1.0, chamfer=0.14, taper=0.2)

    # Entonnoir : la gueule, puis des anneaux de plus en plus étroits vers l'arrière, et la corne qui s'enroule
    back = dict(sides=8, turn=22.5, rot=(90, 0, 0))
    for k, (y, d, r, role) in enumerate(((2.3, 1.7, 4.6, "deep"), (3.9, 1.7, 3.9, "sea"), (5.5, 1.7, 3.1, "deep"), (7.0, 1.5, 2.2, "sea"))):
        m.prism(f"Head__funnel{k}", radius=r, height=d, at=(mx, y, mz + 0.12 * k * k), role=role, **back)
        m.prism(f"Head__rim{k}", radius=r + 0.3, height=0.5, at=(mx, y - d / 2 + 0.2, mz + 0.12 * k * k), role="foamShade", **back)
    m.beam("Head__tip0", start=(0, 7.4, mz + 1.1), end=(0, 9.2, mz + 2.4), role="seaLight", width=2.6, depth=2.6, chamfer=0.5, taper=0.8)
    m.beam("Head__tip1", start=(0, 9.0, mz + 2.2), end=(0, 9.6, mz + 4.5), role="foamShade", width=2.0, depth=2.0, chamfer=0.4, taper=0.7)
    m.beam("Head__tip2", start=(0, 9.6, mz + 4.3), end=(0, 8.1, mz + 5.6), role="foam", width=1.4, depth=1.4, chamfer=0.25, taper=0.3)
    m.prism("Head__core", radius=4.5, height=1.4, at=(mx, 1.0, mz), role="abyss", **back)
    hoop("Head__wall", 4.2, -0.2, 1.3, 3.8, "abyss")
    hoop("Head__lip", 4.5, -2.6, 1.5, 2.4, lambda k: "sea" if k % 2 else "seaLight")
    hoop("Head__gum", 3.75, -3.4, 0.7, 1.2, "gum")
    m.prism("HeadGlowA__throat", radius=2.5, height=0.5, at=(mx, 0.2, mz), role="glow", **back)
    for k in range(10):
        a = math.radians(36 * k + 18)
        r1, y1, w = (2.7, -4.9, 1.1) if k % 2 else (2.1, -5.6, 1.35)
        m.beam(f"Head__fang{k}", start=(mx + math.cos(a) * 3.85, -3.6, mz + math.sin(a) * 3.85), end=(mx + math.cos(a) * r1, y1, mz + math.sin(a) * r1), role="ivory", width=w, depth=w, chamfer=0.13, taper=0.12)
    # Deux meules de crocs dans la gorge
    for piece, r, y, n, r1, w in (("MawA", 3.1, -1.9, 8, 1.7, 0.95), ("MawB", 2.35, -0.6, 6, 1.0, 0.8)):
        hoop(piece + "__ring", r, y, 0.6, 0.9, "gum" if piece == "MawA" else "abyss")
        for k in range(n):
            a = 2 * math.pi * k / n
            m.beam(f"{piece}__fang{k}", start=(mx + math.cos(a) * r, y - 0.2, mz + math.sin(a) * r), end=(mx + math.cos(a) * r1, y - 1.2, mz + math.sin(a) * r1), role="ivory" if piece == "MawA" else "ivoryShade", width=w, depth=w, chamfer=0.1, taper=0.14)
    # Couronne de vagues : elle tourne autour de la gueule comme une scie
    hoop("Collar__hoop", 5.5, 0.4, 1.2, 1.7, lambda k: "deep" if k % 2 else "sea")
    for k in range(8):
        a, b, c = (math.radians(45 * k + t) for t in (0, 17, 36))
        p = [(mx + math.cos(t) * r, 0.4, mz + math.sin(t) * r) for t, r in ((a, 5.7), (b, 6.9), (c, 7.5))]
        m.beam(f"Collar__wave{k}", start=p[0], end=p[1], role="seaLight", width=1.7, depth=1.4, chamfer=0.25, taper=0.85)
        m.beam(f"Collar__crest{k}", start=p[1], end=p[2], role="foam", width=1.3, depth=1.2, chamfer=0.18, taper=0.2)

    # La vague qui déferle au-dessus de la lèvre, et les yeux dessous
    top = mz + 5.0
    m.box("Head__hood", size=(8.2, 3.6, 2.6), at=(0, -2.9, top + 0.9), role="deep", chamfer=0.7)
    m.box("Head__hoodTop", size=(6.6, 3.2, 1.0), at=(0, -2.5, top + 2.4), role="sea", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(2.9, 0.5, 1.7), at=(s * 2.1, -4.7, top + 0.6), role="maw", chamfer=0.2, rot=(0, -s * 16, 0))
        m.box(f"HeadGlowA__eye{side}", size=(2.1, 0.4, 0.75), at=(s * 2.05, -5.0, top + 0.5), role="glow", chamfer=0.1, rot=(0, -s * 16, 0))
        m.beam(f"Head__brow{side}", start=(s * 0.3, -5.1, top + 1.1), end=(s * 4.3, -4.5, top + 2.4), role="seaLight", width=1.1, depth=1.2, chamfer=0.25)
    for k, (x, h) in enumerate(((-3.6, 0.4), (-1.9, 1.1), (0, 1.5), (1.9, 1.1), (3.6, 0.4))):
        z = top + 2.5 + h
        m.beam(f"Head__curlA{k}", start=(x, -1.8, top + 2.0), end=(x * 1.08, -3.6, z + 0.3), role="foamShade", width=1.5, depth=1.2, chamfer=0.25, taper=0.9)
        m.beam(f"Head__curlB{k}", start=(x * 1.08, -3.4, z + 0.3), end=(x * 1.14, -6.0, z - 0.7), role="foam", width=1.3, depth=1.1, chamfer=0.2, taper=0.2)

    # Bras d'eau : une vague qui se dresse, des griffes d'écume
    for side, s in (("L", 1), ("R", -1)):
        arm, fore = f"Arm{side}__", f"Forearm{side}__"
        m.beam(arm + "shoulder", start=(s * 2.6, 3.6, 8.2), end=(s * 8.4, 3.4, 6.9), role="sea", width=2.6, depth=2.6, chamfer=0.55, taper=0.85)
        m.box(arm + "cuff", size=(1.0, 2.9, 2.9), at=(s * 6.2, 3.5, 7.4), role="foamShade", chamfer=0.4, rot=(0, s * 12, 0))
        m.box(fore + "elbow", size=(2.5, 2.5, 2.5), at=(s * 8.6, 3.2, 7.1), role="deep", chamfer=0.6)
        # La vague monte en s'élargissant, se casse vers l'avant et retombe en griffes d'écume
        wide = dict(roll=0, chamfer=0.35)
        m.beam(fore + "swell0", start=(s * 8.6, 3.2, 7.2), end=(s * 9.3, 1.6, 10.2), role="deep", width=2.5, depth=2.2, taper=1.2, **wide)
        m.beam(fore + "swell1", start=(s * 9.25, 1.8, 9.8), end=(s * 9.8, 0.4, 13.2), role="sea", width=3.1, depth=2.1, taper=1.25, **wide)
        m.beam(fore + "crest0", start=(s * 9.8, 0.7, 12.8), end=(s * 9.9, -1.6, 15.2), role="seaLight", width=3.9, depth=1.7, taper=1.05, **wide)
        m.beam(fore + "crest1", start=(s * 9.9, -1.3, 15.0), end=(s * 9.9, -3.8, 14.9), role="foamShade", width=4.2, depth=1.4, roll=0, chamfer=0.3)
        for k, (z, long) in enumerate(((10.0, 1.5), (11.7, 1.9), (13.4, 1.6))):
            # Embruns le long du dos de la vague
            m.beam(fore + f"spray{k}", start=(s * (9.3 + 0.25 * k), 2.2 - 0.65 * k, z), end=(s * (9.9 + 0.3 * k), 3.6 - 0.6 * k, z + long), role="foam", width=1.1, depth=0.9, chamfer=0.15, taper=0.2)
        for k, (x, long) in enumerate(((-1.6, 1.9), (-0.55, 2.9), (0.55, 2.4), (1.6, 1.5))):
            m.beam(fore + f"tip{k}", start=(s * 9.9 + x, -3.5, 14.9), end=(s * 9.9 + x * 1.1, -5.0, 14.6 - long), role="foam", width=1.0, depth=1.0, chamfer=0.14, taper=0.15)

    # Cachés dans la colonne
    for k in range(2):
        z, n = 6.6, f"Spout{k + 1}__"
        m.prism(n + "water", radius=2.0, height=6.2, at=(0, cy, z), role="seaLight" if k else "sea", sides=8, turn=22.5)
        for j in range(4):
            a0, a1 = math.radians(90 * j), math.radians(90 * j + 70)
            m.beam(n + f"swirl{j}", start=(math.cos(a0) * 2.0, cy + math.sin(a0) * 2.0, z - 2.7), end=(math.cos(a1) * 2.0, cy + math.sin(a1) * 2.0, z + 2.7), role="foam", width=0.8, depth=0.8, chamfer=0.14)
    for k in range(4):
        # Quatre jets en couronne, la pointe en écume
        x, y, n = 0.9 * (1 if k in (0, 3) else -1), cy + 0.9 * (1 if k < 2 else -1), f"Jet{k + 1}__"
        m.box(n + "water", size=(1.5, 1.5, 4.6), at=(x, y, 5.9), role="sea" if k % 2 else "seaLight", chamfer=0.24)
        m.box(n + "foam", size=(1.6, 1.6, 0.9), at=(x, y, 7.6), role="foam", chamfer=0.26)
        m.crystal(n + "tip", radius=0.95, height=1.5, at=(x, y, 8.1), role="foam", sides=4, tip=0.7)
    for k in range(6):
        a, w = math.radians(60 * k), (1.9, 1.5, 1.7, 1.4, 1.8, 1.6)[k]
        x, y, z = math.cos(a) * 1.5, cy + math.sin(a) * 1.5, 7.6 + 0.3 * (k % 2)
        m.box(f"Drop{k + 1}__water", size=(w, w, w), at=(x, y, z), role="seaLight" if k % 2 else "foamShade", chamfer=w * 0.24)
        m.box(f"Drop{k + 1}__foam", size=(w * 0.6, w * 0.6, w * 0.6), at=(x + 0.2, y, z + w * 0.5), role="foam", chamfer=w * 0.14)
    return m


# Ivoire et prune, voiles pourpres, fer d'étain, laiton pâle, lumière vert absinthe
GALLEON = dict(
    ivory=fur("#F0E2C6"), ivoryLight=fur("#FFF5DF"), ivoryShade=fur("#CDB898"), splinter=flat("#FFF3D6"), plum=fur("#6A2C58"), plumLight=fur("#8E4474"), plumDark=fur("#3F1838"), maw=flat("#1C0A20"), gum=flat("#A8345C"),
    sail=fur("#A3173F"), sailLight=fur("#C93457"), sailDark=fur("#6E0F31"), pewter=flat("#8C8AA6"), pewterDark=flat("#4C4964"), brass=flat("#D8B36A"), brassDark=flat("#9A7840"), barnacle=flat("#E9DCE4"), smoke=fur("#E2DBE6"), smokeDark=fur("#B4A6C0"),
    glow=flat("#B8E600"),
)
PORTS = (-1.4, 2.6, 6.6)  # les trois sabords, d'avant en arrière
PORT_Z = 8.9
OARS = {"F": (-2.6, -5.2), "M": (2.6, 2.8), "B": (7.6, 10.6)}  # rame : y à la coque, y de la pale au sol


def cursed_galleon():
    # Galion maudit (Oméga), le roi : un navire vivant, ivoire bordé de prune. La proue est fendue en gueule : front ceint d'une
    # couronne de laiton, yeux en fente vert absinthe, crocs de planches brisées ; un tapis pourpre lui sert de langue et la cale luit
    # au fond de la gorge. Deux mâts, des voiles pourpres en lambeaux (une couronne sur la grande), un château arrière aux fenêtres
    # allumées, une ancre pendue à la joue droite. Il se tient sur six rames aux pales griffues. Cachés dans la coque, derrière les
    # mantelets du flanc gauche : trois canons (Gun1 à 3), leurs boulets (Ball1 à 3), la flamme (Flare1) et la fumée (Puff1 à 4)
    m = new("CursedGalleon", **GALLEON)  # noqa: F821
    # ---- coque
    m.box("Body__keel", size=(1.6, 12.6, 1.5), at=(0, 3.0, 3.3), role="plumDark", chamfer=0.4)
    m.box("Body__bilge", size=(8.0, 13.6, 3.2), at=(0, 2.9, 5.2), role="plum", chamfer=1.2)
    m.box("Body__hull", size=(10.0, 14.2, 4.6), at=(0, 2.8, 8.9), role="ivory", chamfer=0.8)
    m.box("Body__strake", size=(10.5, 14.0, 0.8), at=(0, 2.8, 6.7), role="plumLight", chamfer=0.25)
    m.box("Body__rail", size=(10.7, 14.4, 0.9), at=(0, 2.8, 11.3), role="plum", chamfer=0.28)
    m.box("Body__deck", size=(9.0, 13.2, 0.5), at=(0, 2.6, 11.75), role="ivoryShade", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((-3.5, 0.6, 4.6, 8.7)):
            m.box(f"Body__rib{side}{k}", size=(0.6, 1.1, 4.4), at=(s * 5.1, y, 8.9), role="ivoryShade", chamfer=0.2)
            m.box(f"Body__nail{side}{k}", size=(0.3, 0.4, 0.4), at=(s * 5.45, y, 10.3), role="pewterDark", chamfer=0.1)
        for k, y in enumerate(PORTS):
            m.box(f"Body__port{side}{k}", size=(0.4, 2.6, 2.6), at=(s * 4.95, y, PORT_Z), role="plumDark", chamfer=0.16)
            m.box(f"Body__hole{side}{k}", size=(0.3, 1.9, 1.9), at=(s * 5.08, y, PORT_Z), role="maw")
        # Bordés brisés au bas de la coque, bernacles
        for k, (y, z, a, w) in enumerate(((-1.6, 5.5, 9, 4.2), (4.6, 5.2, -7, 5.0))):
            m.box(f"Body__patch{side}{k}", size=(0.5, w, 1.0), at=(s * 4.05, y, z), role="ivoryShade", chamfer=0.14, rot=(a, 0, 0))
        for k, (y, z, w) in enumerate(((1.6, 4.9, 1.0), (2.5, 5.6, 0.7), (7.6, 5.4, 1.0), (8.5, 4.8, 0.7))):
            m.box(f"Body__barnacle{side}{k}", size=(0.6, w, w), at=(s * 4.1, y, z), role="barnacle", chamfer=w * 0.24)
            m.box(f"Body__barnacleHole{side}{k}", size=(0.2, w * 0.4, w * 0.4), at=(s * 4.42, y, z), role="plumDark")
    # Mantelets fixes du flanc droit ; ceux du flanc gauche s'ouvrent (LidL)
    for k, y in enumerate(PORTS):
        m.box(f"Body__lidR{k}", size=(0.5, 2.2, 2.2), at=(-5.35, y, PORT_Z), role="plum", chamfer=0.2)
        m.box(f"Body__lidRing{k}", size=(0.3, 0.8, 0.8), at=(-5.65, y, PORT_Z - 0.3), role="brass", chamfer=0.2)
        m.box(f"LidL__lid{k}", size=(0.5, 2.2, 2.2), at=(5.35, y, PORT_Z), role="plum", chamfer=0.2)
        m.box(f"LidL__ring{k}", size=(0.3, 0.8, 0.8), at=(5.65, y, PORT_Z - 0.3), role="brass", chamfer=0.2)
    m.box("LidL__hinge", size=(0.4, 10.4, 0.45), at=(5.3, 2.6, PORT_Z + 1.2), role="pewterDark", chamfer=0.12)

    # ---- gorge et cale qui luit derrière ses barreaux
    m.box("Body__throat", size=(8.6, 1.4, 6.6), at=(0, -4.6, 8.0), role="maw", chamfer=0.3)
    m.box("BodyGlowA__hold", size=(5.8, 0.5, 2.8), at=(0, -5.4, 8.5), role="glow", chamfer=0.1)
    for k in range(4):
        m.box(f"Body__bar{k}", size=(0.55, 0.5, 3.6), at=(-2.4 + 1.6 * k, -5.75, 8.5), role="plumDark", chamfer=0.12)

    # ---- château arrière : deux étages, fenêtres allumées, crête de pieux
    m.box("Body__castle", size=(9.6, 5.8, 4.4), at=(0, 7.3, 13.7), role="ivory", chamfer=0.6)
    m.box("Body__castleRail", size=(10.3, 6.4, 0.8), at=(0, 7.3, 15.9), role="plum", chamfer=0.25)
    m.box("Body__cabin", size=(7.6, 3.8, 3.0), at=(0, 8.3, 17.6), role="ivoryLight", chamfer=0.5)
    m.box("Body__cabinRail", size=(8.4, 4.5, 0.7), at=(0, 8.3, 19.2), role="plumLight", chamfer=0.22)
    m.box("Body__door", size=(2.2, 0.4, 3.0), at=(0, 4.35, 13.4), role="plumDark", chamfer=0.14)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((4.7, 1.5), (7.0, 1.9), (9.3, 2.5))):
            m.beam(f"Body__stake{side}{k}", start=(s * 4.6, y, 16.0), end=(s * 5.3, y + 0.5, 16.4 + h), role="splinter", width=0.95, depth=0.95, chamfer=0.12, taper=0.15)
        m.beam(f"Body__horn{side}", start=(s * 3.6, 9.6, 19.2), end=(s * 4.9, 10.4, 22.4), role="splinter", width=1.2, depth=1.2, chamfer=0.16, taper=0.12)
        m.box(f"Body__frame{side}", size=(0.4, 2.4, 2.4), at=(s * 4.8, 7.4, 13.7), role="plum", chamfer=0.2)
        m.box(f"BodyGlowA__side{side}", size=(0.4, 1.5, 1.5), at=(s * 4.95, 7.4, 13.7), role="glow", chamfer=0.12)
        m.box(f"Body__post{side}", size=(0.9, 0.9, 5.0), at=(s * 4.6, 10.0, 13.6), role="plumLight", chamfer=0.2)
    for k, x in enumerate((-2.7, 0, 2.7)):
        m.box(f"Body__sternFrame{k}", size=(2.2, 0.4, 2.8), at=(x, 10.2, 13.7), role="plum", chamfer=0.2)
        m.box(f"BodyGlowA__stern{k}", size=(1.3, 0.4, 1.9), at=(x, 10.36, 13.7), role="glow", chamfer=0.14)
    m.box("Body__sternBand", size=(8.6, 0.6, 0.8), at=(0, 10.15, 11.6), role="brass", chamfer=0.18)

    # ---- gouvernail, comme une queue
    m.box("Tail__stock", size=(1.0, 1.0, 6.6), at=(0, 10.4, 7.2), role="plumDark", chamfer=0.25)
    m.box("Tail__blade", size=(0.9, 2.8, 5.4), at=(0, 12.0, 6.1), role="plum", chamfer=0.28)
    for k, z in enumerate((4.6, 7.4)):
        m.box(f"Tail__band{k}", size=(1.25, 3.2, 0.6), at=(0, 11.8, z), role="pewter", chamfer=0.16)
    for k, (z, r) in enumerate(((8.4, 1.5), (6.1, 2.1), (3.9, 1.6))):
        m.beam(f"Tail__spike{k}", start=(0, 13.0, z), end=(0, 13.3 + r, z + 0.5), role="splinter", width=0.8, depth=0.9, chamfer=0.1, taper=0.15)

    # ---- tête : la proue, mâchoire du haut
    m.box("Head__fore", size=(10.2, 8.2, 4.0), at=(0, -8.1, 12.5), role="ivory", chamfer=1.0)
    m.box("Head__snout", size=(8.6, 2.6, 3.8), at=(0, -12.6, 12.5), role="ivoryLight", chamfer=0.9)
    m.box("Head__palate", size=(8.4, 9.0, 0.6), at=(0, -8.8, 10.4), role="maw", chamfer=0.2)
    m.box("Head__lip", size=(10.6, 8.4, 0.8), at=(0, -8.1, 10.9), role="plumLight", chamfer=0.25)
    m.box("Head__lipFront", size=(9.0, 2.8, 0.8), at=(0, -12.7, 10.9), role="plumLight", chamfer=0.25)
    m.box("Head__gunwale", size=(10.7, 8.6, 0.8), at=(0, -8.0, 14.5), role="plum", chamfer=0.25)
    m.box("Head__foredeck", size=(9.0, 7.2, 0.4), at=(0, -8.0, 14.95), role="ivoryShade", chamfer=0.1)
    # La coque a craqué : fentes sombres, planche clouée en travers
    for k, (x, z, w, a) in enumerate(((0.4, 13.2, 2.4, 22), (0.15, 12.0, 1.8, -20))):
        m.box(f"Head__crack{k}", size=(0.3, 0.3, w), at=(x, -13.86, z), role="plumDark", chamfer=0.04, rot=(0, a, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(3.5, 0.6, 2.1), at=(s * 2.45, -13.8, 12.75), role="plumDark", chamfer=0.3, rot=(0, s * -14, 0))
        m.box(f"HeadGlowA__eye{side}", size=(2.5, 0.5, 1.0), at=(s * 2.5, -14.05, 12.7), role="glow", chamfer=0.16, rot=(0, s * -20, 0))
        m.box(f"Head__pupil{side}", size=(0.5, 0.3, 1.0), at=(s * 2.1, -14.28, 12.6), role="ink", chamfer=0.08)
        m.beam(f"Head__brow{side}", start=(s * 0.3, -14.3, 13.0), end=(s * 5.0, -13.6, 15.1), role="plum", width=1.1, depth=1.2, chamfer=0.24)
        # Écubiers en guise de naseaux
        m.prism(f"Head__nostril{side}", radius=0.62, height=0.5, at=(s * 1.15, -14.0, 11.35), role="brassDark", sides=8, turn=22.5, rot=(90, 0, 0))
        m.prism(f"Head__nostrilHole{side}", radius=0.34, height=0.2, at=(s * 1.15, -14.28, 11.35), role="maw", sides=8, turn=22.5, rot=(90, 0, 0))
        # Brèche dans la joue, bordée d'éclats, et planches arrachées
        m.box(f"Head__breach{side}", size=(0.3, 3.4, 1.7), at=(s * 5.05, -9.0, 12.7), role="maw", chamfer=0.1, rot=(8, 0, 0))
        for k, (a, b, z) in enumerate(((-10.9, -8.9, 13.2), (-7.1, -9.3, 12.4))):
            m.beam(f"Head__shard{side}{k}", start=(s * 5.2, a, z), end=(s * 5.45, b, z - 0.2), role="ivoryShade", width=0.35, depth=0.75, chamfer=0.06, taper=0.2)
        for k, (y, z, r) in enumerate(((-5.2, 13.4, 1.6), (-6.8, 12.3, 2.1), (-5.0, 11.9, 1.2))):
            m.beam(f"Head__torn{side}{k}", start=(s * 5.0, y - 1.6, z), end=(s * (5.2 + r * 0.6), y + r, z + 0.3), role="ivoryShade", width=0.5, depth=0.9, chamfer=0.1, taper=0.4)
        # Crocs : des planches brisées, sur le côté puis devant
        for k, (y, h) in enumerate(((-5.6, 1.5), (-7.5, 2.3), (-9.5, 1.7), (-11.2, 2.5))):
            x = 4.6 if k < 3 else 4.3
            m.beam(f"Head__fang{side}{k}", start=(s * x, y, 10.8), end=(s * (x + 0.1), y - 0.3, 10.5 - h), role="splinter", width=1.35, depth=0.8, chamfer=0.12, taper=0.12)
        for k, (x, h) in enumerate(((0.85, 1.4), (2.35, 2.0), (3.75, 3.3))):
            m.beam(f"Head__front{side}{k}", start=(s * x, -13.55, 10.8), end=(s * (x + 0.1), -14.0, 10.5 - h), role="splinter", width=1.4, depth=0.8, chamfer=0.12, taper=0.12)
    # Couronne de laiton sur le front, beaupré en corne
    m.box("Head__crown", size=(8.2, 1.6, 1.1), at=(0, -12.2, 15.1), role="brass", chamfer=0.25)
    for k, (x, h) in enumerate(((-3.6, 1.7), (-1.9, 1.3), (1.9, 1.3), (3.6, 1.7))):
        m.beam(f"Head__point{k}", start=(x, -12.2, 15.4), end=(x * 1.06, -12.3, 15.7 + h), role="brass", width=1.1, depth=0.9, chamfer=0.12, taper=0.15)
        m.box(f"Head__stud{k}", size=(0.6, 0.3, 0.6), at=(x, -13.05, 15.1), role="sailLight", chamfer=0.14)
    m.beam("Head__sprit0", start=(0, -10.6, 14.7), end=(0, -15.4, 17.6), role="ivoryShade", width=1.5, depth=1.5, chamfer=0.3, taper=0.85)
    m.beam("Head__sprit1", start=(0, -15.1, 17.4), end=(0, -18.2, 20.6), role="splinter", width=1.25, depth=1.25, chamfer=0.22, taper=0.12)
    for k, t in enumerate((0.45, 0.92)):
        m.box(f"Head__spritRing{k}", size=(1.9, 0.6, 1.9), at=(0, -10.6 - 4.8 * t, 14.7 + 2.9 * t), role="plumLight", chamfer=0.3, rot=(-31, 0, 0))

    # ---- mâchoire du bas, langue en tapis
    m.box("Jaw__keel", size=(8.2, 8.4, 2.2), at=(0, -8.2, 5.1), role="plum", chamfer=0.9)
    m.box("Jaw__chin", size=(6.8, 2.6, 2.2), at=(0, -12.6, 5.4), role="plum", chamfer=0.8)
    m.box("Jaw__lip", size=(9.6, 8.6, 1.3), at=(0, -8.2, 6.6), role="ivory", chamfer=0.4)
    m.box("Jaw__lipFront", size=(8.0, 2.6, 1.3), at=(0, -12.9, 6.6), role="ivoryLight", chamfer=0.4)
    m.box("Jaw__floor", size=(7.4, 9.6, 0.4), at=(0, -8.6, 7.25), role="gum", chamfer=0.1)
    m.beam("Jaw__stem", start=(0, -12.9, 5.0), end=(0, -9.4, 3.4), role="ivoryShade", width=1.5, depth=1.8, chamfer=0.35)
    for k, (y, z, r) in enumerate(((-13.0, 4.6, 1.6), (-11.6, 4.1, 1.3), (-10.2, 3.7, 1.0))):
        m.beam(f"Jaw__thorn{k}", start=(0, y, z), end=(0, y - 0.5, z - r), role="splinter", width=0.9, depth=0.8, chamfer=0.1, taper=0.15)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, h) in enumerate(((-6.6, 1.5), (-8.5, 2.1), (-10.4, 1.6))):
            m.beam(f"Jaw__fang{side}{k}", start=(s * 4.2, y, 6.9), end=(s * 4.4, y - 0.2, 7.3 + h), role="splinter", width=1.25, depth=0.75, chamfer=0.12, taper=0.12)
        for k, (x, h) in enumerate(((1.95, 1.7), (3.2, 2.5))):
            m.beam(f"Jaw__front{side}{k}", start=(s * x, -13.7, 6.9), end=(s * (x - 0.15), -13.9, 7.3 + h), role="splinter", width=1.2, depth=0.75, chamfer=0.12, taper=0.12)
        m.box(f"Jaw__bolt{side}", size=(0.4, 0.9, 0.9), at=(s * 4.85, -5.6, 6.6), role="brass", chamfer=0.24)
    m.box("Tongue__carpet", size=(2.6, 9.0, 0.5), at=(0, -9.6, 7.65), role="sailLight", chamfer=0.12)
    m.box("Tongue__fall", size=(2.6, 0.5, 2.6), at=(0, -14.3, 6.5), role="sailLight", chamfer=0.12, rot=(-8, 0, 0))
    m.box("Tongue__curl", size=(2.6, 0.9, 0.6), at=(0, -14.05, 7.6), role="sailLight", chamfer=0.16)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Tongue__edge{side}", size=(0.35, 8.8, 0.6), at=(s * 1.2, -9.6, 7.68), role="brass", chamfer=0.08)
    m.box("Tongue__fringe", size=(2.8, 0.6, 0.6), at=(0, -14.5, 5.2), role="brass", chamfer=0.14)

    # ---- ancre, pendue à la joue droite
    ax, ay = -6.3, -9.6
    m.box("Anchor__cat", size=(2.2, 0.8, 0.8), at=(-5.7, ay, 13.4), role="plum", chamfer=0.2)
    for k in range(3):
        m.box(f"Anchor__link{k}", size=(0.4 if k % 2 else 0.8, 0.8 if k % 2 else 0.4, 1.0), at=(ax - 0.1, ay, 12.6 - 0.8 * k), role="pewterDark", chamfer=0.14)
    m.box("Anchor__shank", size=(0.8, 0.8, 4.6), at=(ax - 0.1, ay, 8.5), role="pewter", chamfer=0.2)
    m.box("Anchor__stock", size=(0.7, 3.4, 0.7), at=(ax - 0.1, ay, 10.0), role="pewter", chamfer=0.18)
    for n, d in enumerate((-1, 1)):
        m.beam(f"Anchor__arm{n}", start=(ax - 0.1, ay, 6.4), end=(ax - 0.1, ay + d * 2.2, 7.8), role="pewter", width=0.9, depth=0.9, chamfer=0.18, taper=0.8)
        m.beam(f"Anchor__fluke{n}", start=(ax - 0.1, ay + d * 1.7, 7.2), end=(ax - 0.1, ay + d * 2.7, 9.0), role="pewter", width=1.3, depth=0.8, chamfer=0.12, taper=0.15)

    # ---- grand mât : vergues, nid-de-pie en couronne, flamme
    mx = 2.2
    m.beam("MastA__pole0", start=(0, mx, 11.4), end=(0, mx, 21.0), role="ivoryShade", width=1.5, depth=1.5, chamfer=0.35)
    m.beam("MastA__pole1", start=(0, mx, 20.6), end=(0, mx, 28.4), role="ivory", width=1.15, depth=1.15, chamfer=0.28, taper=0.8)
    m.box("MastA__foot", size=(2.4, 2.4, 1.0), at=(0, mx, 12.2), role="plum", chamfer=0.3)
    for k, (z, w) in enumerate(((25.2, 13.2), (17.9, 14.4))):
        m.beam(f"MastA__yard{k}", start=(-w / 2, mx - 0.6, z), end=(w / 2, mx - 0.6, z), role="plumLight", width=0.8, depth=0.8, chamfer=0.2)
        for side, s in (("L", 1), ("R", -1)):
            m.beam(f"MastA__tip{side}{k}", start=(s * (w / 2 - 0.3), mx - 0.6, z), end=(s * (w / 2 + 1.1), mx - 0.6, z + 0.5), role="splinter", width=0.7, depth=0.7, chamfer=0.1, taper=0.15)
    m.prism("MastA__nest", radius=1.7, height=1.3, at=(0, mx, 26.7), role="plum", sides=8, turn=22.5, taper=1.2)
    for k in range(6):
        a = math.radians(60 * k + 30)
        m.beam(f"MastA__nestPoint{k}", start=(math.cos(a) * 1.75, mx + math.sin(a) * 1.75, 27.0), end=(math.cos(a) * 2.2, mx + math.sin(a) * 2.2, 28.7), role="brass", width=0.7, depth=0.6, chamfer=0.08, taper=0.15)
    # Grande voile : sept laizes bombées, en lambeaux, une couronne peinte
    longs = (5.6, 7.0, 4.4, 6.6, 7.4, 3.8, 6.2)
    for k, long in enumerate(longs):
        x = (k - 3) * 1.8
        belly = 1.5 * (1 - (x / 7.4) ** 2)
        z, n = 24.9, 3
        for j in range(n):
            h = long / n
            y = mx - 1.05 - belly * (0.35, 1.0, 0.75)[j]
            role = "sailDark" if j == 0 else "sail" if (k + j) % 2 else "sailLight"
            if k == 5 and j == 2:
                role = "sailDark"
            m.box(f"SailA__cloth{k}{j}", size=(1.86, 0.7 + 0.3 * belly, h + 0.25), at=(x, y, z - h * (j + 0.5)), role=role, chamfer=0.1)
        for side, s in (("a", -0.5), ("b", 0.45)):
            r = 0.9 + 0.5 * ((k * 3 + (side == "b")) % 3)
            m.beam(f"SailA__rag{k}{side}", start=(x + s, y, z - long + 0.2), end=(x + s * 0.9, y + 0.2, z - long - r), role="sailDark" if side == "a" else "sail", width=0.8, depth=0.45, chamfer=0.06, taper=0.25)
    ey = mx - 1.15 - 1.5 - 0.5
    m.box("SailA__crown", size=(4.4, 0.4, 0.8), at=(0, ey, 21.1), role="ivoryLight", chamfer=0.1)
    for k, (x, h) in enumerate(((-1.8, 2.2), (0, 2.7), (1.8, 2.2))):
        m.beam(f"SailA__point{k}", start=(x * 0.9, ey, 21.2), end=(x * 1.1, ey + 0.15, 21.2 + h), role="ivoryLight", width=1.2, depth=0.4, chamfer=0.08, taper=0.2)
    # Flamme pourpre à deux pointes
    m.box("Flag__pole", size=(0.4, 0.4, 2.6), at=(0, mx, 29.4), role="brassDark", chamfer=0.1)
    m.box("Flag__cloth0", size=(0.35, 2.6, 1.5), at=(0, mx + 1.4, 29.8), role="sailLight", chamfer=0.08)
    m.beam("Flag__tip0", start=(0, mx + 2.5, 30.2), end=(0, mx + 5.2, 30.5), role="sail", width=0.35, depth=0.75, chamfer=0.06, taper=0.25)
    m.beam("Flag__tip1", start=(0, mx + 2.5, 29.4), end=(0, mx + 4.4, 29.1), role="sail", width=0.35, depth=0.75, chamfer=0.06, taper=0.25)

    # ---- misaine, devant, plus petite
    fy = -2.6
    m.beam("MastB__pole", start=(0, fy, 11.4), end=(0, fy, 19.4), role="ivoryShade", width=1.15, depth=1.15, chamfer=0.28, taper=0.8)
    m.beam("MastB__yard", start=(-4.3, fy - 0.5, 18.2), end=(4.3, fy - 0.5, 18.2), role="plumLight", width=0.7, depth=0.7, chamfer=0.18)
    m.beam("MastB__spike", start=(0, fy, 19.0), end=(0, fy, 20.6), role="splinter", width=0.95, depth=0.95, chamfer=0.1, taper=0.12)
    for k, long in enumerate((2.2, 3.0, 1.8, 2.8, 2.0)):
        x = (k - 2) * 1.6
        belly = 0.9 * (1 - (x / 4.6) ** 2)
        for j in range(2):
            m.box(f"MastB__cloth{k}{j}", size=(1.66, 0.5 + 0.3 * belly, long / 2 + 0.2), at=(x, fy - 0.95 - belly * (0.4, 0.9)[j], 17.95 - long * (j + 0.5) / 2), role="sailDark" if j == 0 else "sail" if k % 2 else "sailLight", chamfer=0.08)
        m.beam(f"MastB__rag{k}", start=(x + 0.3, fy - 0.95 - belly * 0.9, 18.1 - long), end=(x + 0.2, fy - 0.8 - belly * 0.9, 17.3 - long - 0.3 * (k % 3)), role="sailDark", width=0.85, depth=0.4, chamfer=0.06, taper=0.25)

    # ---- six rames bien droites, la pale large plantée au sol, trois griffes au bout
    for row, (y0, y1) in OARS.items():
        for side, s in (("L", 1), ("R", -1)):
            leg = f"Leg{row}{side}__"
            top, foot = Vector((s * 4.4, y0, 9.0)), Vector((s * 11.6, y1, 0.9))
            at = lambda u: tuple(top.lerp(foot, u))  # noqa: B023, E731
            m.box(leg + "lock", size=(1.3, 1.9, 1.9), at=at(0.12), role="pewterDark", chamfer=0.4)
            m.beam(leg + "loom", start=at(0.0), end=at(0.72), role="ivory", width=1.2, depth=1.2, chamfer=0.3)
            m.beam(leg + "grip", start=at(0.24), end=at(0.42), role="plumLight", width=1.6, depth=1.6, chamfer=0.36)
            m.beam(leg + "ring", start=at(0.6), end=at(0.66), role="pewter", width=1.9, depth=1.7, chamfer=0.3)
            m.beam(leg + "neck", start=at(0.64), end=at(0.8), role="plum", width=2.1, depth=0.95, chamfer=0.26)
            m.beam(leg + "blade", start=at(0.76), end=at(1.0), role="plum", width=3.3, depth=0.9, chamfer=0.26)
            m.beam(leg + "spine", start=at(0.74), end=at(0.97), role="plumLight", width=0.8, depth=1.25, chamfer=0.2)
            for k, y in enumerate((-1.2, 0, 1.2)):
                m.beam(leg + f"claw{k}", start=(s * 11.3, y1 + y, 1.1), end=(s * (12.9 + 0.3 * (k == 1)), y1 + y * 1.25 - 0.5, 0.2), role="splinter", width=0.95, depth=0.75, chamfer=0.1, taper=0.2)

    # ---- cachés dans la coque
    side = dict(sides=8, turn=22.5, rot=(0, 90, 0))
    for k, y in enumerate(PORTS):
        n = f"Gun{k + 1}__"
        m.prism(n + "barrel", radius=0.8, height=3.8, at=(2.6, y, PORT_Z), role="pewter", **side)
        m.prism(n + "lip", radius=0.95, height=0.6, at=(4.3, y, PORT_Z), role="brass", **side)
        m.prism(n + "band", radius=0.95, height=0.5, at=(2.4, y, PORT_Z), role="brassDark", **side)
        m.prism(n + "bore", radius=0.5, height=0.16, at=(4.64, y, PORT_Z), role="maw", **side)
        m.box(f"Ball{k + 1}__iron", size=(1.3, 1.3, 1.3), at=(1.6, y, PORT_Z), role="pewterDark", chamfer=0.4)
    m.beam("Flare1__core", start=(-4.0, 2.8, 7.8), end=(2.2, 2.8, 7.8), role="splinter", width=1.3, depth=1.3, chamfer=0.2, taper=0.3)
    m.beam("Flare1GlowA__tongue", start=(-3.6, 2.8, 7.8), end=(4.3, 2.8, 7.8), role="glow", width=2.2, depth=2.2, chamfer=0.3, taper=0.12)
    for k in range(6):
        a = math.radians(60 * k + 30)
        c, d = math.cos(a), math.sin(a)
        m.beam(f"Flare1GlowA__flame{k}", start=(-3.4, 2.8 + c * 0.5, 7.8 + d * 0.5), end=(0.6 + 1.2 * (k % 2), 2.8 + c * 3.0, 7.8 + d * 2.9), role="glow", width=1.5, depth=1.5, chamfer=0.16, taper=0.12)
    for k, (x, y, w) in enumerate(((-0.6, -0.2, 3.9), (0.6, 3.0, 4.2), (-0.6, 6.0, 3.9), (0.4, 4.6, 3.3))):
        n, z = f"Puff{k + 1}__", 7.7
        m.box(n + "main", size=(w, w, w * 0.85), at=(x, y, z), role="smoke", chamfer=w * 0.28)
        m.box(n + "lobe0", size=(w * 0.6,) * 3, at=(x + w * 0.32, y - w * 0.1, z + w * 0.2), role="smoke", chamfer=w * 0.16)
        m.box(n + "lobe1", size=(w * 0.55,) * 3, at=(x - w * 0.32, y + w * 0.12, z - w * 0.1), role="smokeDark", chamfer=w * 0.15)
        m.box(n + "lobe2", size=(w * 0.5,) * 3, at=(x + w * 0.1, y + w * 0.34, z + w * 0.16), role="smokeDark", chamfer=w * 0.13)
    return m


BUILDERS = {
    "Pufferfish": pufferfish, "ThiefPelican": thief_pelican, "ShipKobold": ship_kobold, "DuelistNarwhal": duelist_narwhal, "CannoneerWalrus": cannoneer_walrus,
    "WreckAngler": wreck_angler, "Charybdis": charybdis, "CursedGalleon": cursed_galleon,
}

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
    "DuelistNarwhal": {
        "Body": (0, 1.2, 1.6), "Head": (0, -0.4, 7.7), "Hat": (0, -1.0, 12.6), "Scarf": (-1.7, 2.7, 6.7), "ScarfTip": (-1.7, 5.4, 6.6), "ArmL": (2.2, -0.2, 5.9), "ArmR": (-2.2, -0.2, 5.9),
        "Tail": (0, 4.2, 1.7), "TailTip": (0, 8.2, 1.5), "Chip1": (0, 1.2, 0.9), "Chip2": (1.5, 1.4, 0.9), "Chip3": (-1.5, 1.4, 0.9), "Chip4": (0.9, 3.0, 0.9), "Chip5": (-0.9, 3.0, 0.9),
    },
    "CannoneerWalrus": {
        "Body": (0, 3.0, 2.4), "Head": (0, -3.4, 11.2), "Cannon": GUN_AT, "Fuse": gun_point(-3.3, 1.6), "Ball": gun_point(1.0), "Flare1": gun_point(3.6),
        "Puff1": (-1.6, -2.2, 5.2), "Puff2": (1.7, -2.0, 5.6), "Puff3": (-1.4, 2.4, 4.6), "Puff4": (1.6, 2.4, 4.8),
        "LegFL": (3.8, -2.8, 6.0), "LegFR": (-3.8, -2.8, 6.0), "LegBL": (2.8, 7.8, 2.5), "LegBR": (-2.8, 7.8, 2.5),
    },
    "WreckAngler": {
        "Body": (0, 3.0, 3.2), "Head": (0, 0.2, 9.0), "Jaw": (0, 0.0, 4.4), "Rod": (0, -4.0, 14.0), "RodTip": (0, -5.5, 19.8), "Lure": (0, -10.5, 19.8), "Sail": (-4.4, 6.9, 15.95), "Tail": (0, 9.8, 6.8),
        "LegFL": (5.2, 1.7, 4.6), "LegFR": (-5.2, 1.7, 4.6), "LegBL": (3.2, 7.7, 4.0), "LegBR": (-3.2, 7.7, 4.0), "Wheel": (0, 3.4, 6.7), "Chip1": (-2.0, 5.2, 7.2), "Chip2": (2.0, 5.2, 6.0),
    },
    "Charybdis": {
        "Body": (0, COLUMN_Y, 0.4), "Ledge": (0, COLUMN_Y, 0.0), "RingA": (0, COLUMN_Y, 3.0), "RingB": (0, COLUMN_Y, 5.5), "Head": (0, 1.8, 10.6),
        "Collar": (0, 0.4, MAW[2]), "MawA": (0, -1.9, MAW[2]), "MawB": (0, -0.6, MAW[2]),
        "ArmL": (3.2, 3.6, 8.0), "ArmR": (-3.2, 3.6, 8.0), "ForearmL": (8.5, 3.3, 7.0), "ForearmR": (-8.5, 3.3, 7.0), "Spout1": (0, COLUMN_Y, 6.6), "Spout2": (0, COLUMN_Y, 6.6),
        **{f"Jet{k + 1}": (0.9 * (1 if k in (0, 3) else -1), COLUMN_Y + 0.9 * (1 if k < 2 else -1), 3.6) for k in range(4)},
        **{f"Drop{k + 1}": (math.cos(math.radians(60 * k)) * 1.5, COLUMN_Y + math.sin(math.radians(60 * k)) * 1.5, 7.6) for k in range(6)},
    },
    "CursedGalleon": {
        "Body": (0, 2.8, 6.0), "Head": (0, -4.3, 11.6), "Jaw": (0, -4.3, 6.4), "Tongue": (0, -5.6, 7.5), "Anchor": (-5.7, -9.6, 13.4), "Tail": (0, 10.0, 7.2),
        "MastA": (0, 2.2, 11.8), "SailA": (0, 1.2, 25.2), "Flag": (0, 2.2, 29.0), "MastB": (0, -2.6, 11.8), "LidL": (5.3, 2.6, PORT_Z + 1.2),
        **{f"Leg{row}{side}": (s * 5.0, y0, 8.3) for row, (y0, _) in OARS.items() for side, s in (("L", 1), ("R", -1))},
        **{f"Gun{k + 1}": (2.6, y, PORT_Z) for k, y in enumerate(PORTS)}, **{f"Ball{k + 1}": (1.6, y, PORT_Z) for k, y in enumerate(PORTS)},
        "Flare1": (-4.0, 2.8, 7.8), "Puff1": (-0.6, -0.2, 7.7), "Puff2": (0.6, 3.0, 7.7), "Puff3": (-0.6, 6.0, 7.7), "Puff4": (0.4, 4.6, 7.7),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "Pufferfish": {**{f"Spine{k}": f"Puff{k}" for k in PUFFER_SIDES}, "WingL": "PuffL", "WingR": "PuffR", "Tail": "PuffK"},
    "ThiefPelican": {"Head": "Neck", "Jaw": "Head", "Gem": "Head", "Scarf": "Head"},
    "ShipKobold": {"Beard": "Head", "Hammer": "ArmR"},
    "DuelistNarwhal": {"Hat": "Head", "ScarfTip": "Scarf", "TailTip": "Tail"},
    "CannoneerWalrus": {"Fuse": "Cannon"},
    "WreckAngler": {"Rod": "Head", "RodTip": "Rod", "Lure": "RodTip"},
    "Charybdis": {"Collar": "Head", "MawA": "Head", "MawB": "Head", "ForearmL": "ArmL", "ForearmR": "ArmR"},
    "CursedGalleon": {"Tongue": "Jaw", "Anchor": "Head", "SailA": "MastA", "Flag": "MastA"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {"Pufferfish": "#EE2A72", "ThiefPelican": "#1E5CF0", "ShipKobold": "#50D21E", "DuelistNarwhal": "#8CE0FF", "CannoneerWalrus": "#6A1EF5", "WreckAngler": "#00B5B0", "Charybdis": "#FF2A1A", "CursedGalleon": "#72D400"}
