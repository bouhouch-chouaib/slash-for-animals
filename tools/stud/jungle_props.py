# Props de la Jungle au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/jungle_props.py", encoding="utf-8").read()); m = BUILDERS["JungleTree"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (verts de jungle, roche
# moussue, lianes, fleurs rouges). Les props vont dans ServerStorage/Assets/Props/Jungle, pivot au sol.
# La cascade (`Waterfall`) épouse le profil du canyon (Config/World.Lane) : pivot au pied de la falaise,
# le modèle regarde le couloir (-Y) et remonte les quatre terrasses jusqu'au plateau.

LEAF, LEAF_LIGHT, VINE = "#33AA3E", "#3FBF4A", "#2E8B57"
ROCK, ROCK_DARK, MOSS = "#4E6B4A", "#3E5A44", "#6BEA4F"
RED, YELLOW, WARM_WHITE = "#FF3B4E", "#FFD23F", "#FFF8EC"
WOOD_DARK = "#76461C"
BLUE, BLUE_DARK = "#2E9BFF", "#1F6FD1"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code

# Profil du canyon (Config/World.Lane) : falaise de 25, puis 4 terrasses de 8 de profondeur jusqu'à 45
CLIFF, WALL, TERRACES, DEPTH = 25.0, 45.0, 4, 8.0


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def plant_roles(m):
    m.palette(
        leaf=dict(color=LEAF, noise=0.025, shade=0.14, top=0.14),
        leaf_light=dict(color=LEAF_LIGHT, noise=0.025, shade=0.14, top=0.14),
        vine=dict(color=VINE, noise=0.025, shade=0.12, studs=False),
        trunk=dict(color=WOOD_DARK, noise=0.03, shade=0.15, top=0.12, streaks=("#5A3414", 0.3, "v")),
        red=dict(color=RED, noise=0.02, shade=0.12, top=0.12, studs=False),
        yellow=dict(color=YELLOW, noise=0.02, shade=0.1, studs=False),
    )


def jungle_tree():
    # Arbre géant : tronc haut à contreforts, deux étages de feuillage, lianes pendantes, fleurs rouges
    m = new("JungleTree")
    plant_roles(m)
    m.box("trunk", size=(3.0, 3.0, 13.0), at=(0, 0, 6.5), role="trunk", taper=0.75, chamfer=0.3)
    for i, (dx, dy, w, d) in enumerate([(1.9, 0, 2.6, 1.0), (-1.9, 0.2, 2.6, 1.0), (0.1, 1.9, 1.0, 2.6), (-0.1, -1.9, 1.0, 2.6)]):
        m.box(f"buttress{i}", size=(w, d, 3.6), at=(dx, dy, 1.8), role="trunk", taper=0.35, chamfer=0.12)
    m.beam("branch_a", start=(0.8, 0, 9.0), end=(4.8, 0.8, 11.6), role="trunk", width=1.0, taper=0.7)
    m.beam("branch_b", start=(-0.8, 0.2, 8.4), end=(-4.6, -1.0, 10.8), role="trunk", width=1.0, taper=0.7)
    m.box("low_a", size=(6.4, 5.6, 2.6), at=(5.6, 1.0, 12.4), role="leaf", chamfer=0.8)
    m.box("low_b", size=(6.0, 5.6, 2.4), at=(-5.4, -1.2, 11.6), role="leaf", chamfer=0.8)
    m.box("skirt", size=(10.0, 10.0, 1.6), at=(0, 0, 13.6), role="vine", chamfer=0.5, taper=1.08)
    m.box("crown", size=(12.4, 12.0, 4.4), at=(0, 0, 16.5), role="leaf", chamfer=1.6)
    m.box("top", size=(8.4, 8.0, 2.6), at=(0.4, -0.3, 19.7), role="leaf_light", chamfer=1.0, taper=0.85)
    m.box("tip", size=(4.4, 4.0, 1.4), at=(0.8, 0.2, 21.5), role="leaf", chamfer=0.5, taper=0.8)
    lumps = [(6.0, -1.6, 15.6, 3.6), (-6.0, 1.4, 16.6, 3.4), (1.2, 5.9, 16.8, 3.4), (-1.4, -5.9, 15.4, 3.8),
             (4.4, 4.2, 18.2, 3.0), (-4.2, -4.2, 18.4, 3.0)]
    for i, (x, y, z, s) in enumerate(lumps):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="leaf_light" if i % 2 else "vine", chamfer=0.6)
    # Lianes : rubans qui tombent du feuillage, de longueurs inégales, avec une feuille au bout
    vines = [(4.5, -3.6, 12.9, 6.0), (-4.6, 3.6, 12.9, 4.4), (2.2, 4.6, 12.9, 7.2), (-2.6, -4.6, 12.9, 5.2),
             (7.6, 1.6, 11.2, 4.6), (-7.2, -2.0, 10.5, 3.6), (4.6, -1.2, 11.2, 5.4), (-3.9, 1.0, 10.5, 6.0)]
    for i, (x, y, top, length) in enumerate(vines):
        m.box(f"vine{i}", size=(0.4, 0.4, length), at=(x, y, top - length / 2), role="vine")
        m.box(f"vine_leaf{i}", size=(1.0, 0.5, 0.7), at=(x, y, top - length + 0.2), role="leaf_light")
    flowers = [(6.25, 0.4, 16.4), (-1.0, -6.05, 17.4), (-6.25, -1.4, 15.2), (2.4, 6.05, 15.2), (4.0, -2.8, 20.5)]
    for i, (x, y, z) in enumerate(flowers):
        m.box(f"flower{i}", size=(1.1, 1.1, 1.1), at=(x, y, z), role="red", chamfer=0.2)
    return m


def giant_flower():
    # Fleur géante : tige épaisse, deux grandes feuilles, corolle rouge à quatre pétales relevés, cœur jaune
    m = new("GiantFlower")
    plant_roles(m)
    m.box("stem", size=(0.9, 0.9, 4.6), at=(0, 0, 2.3), role="vine", taper=0.8)
    m.box("leaf_a", size=(3.2, 1.6, 0.4), at=(1.8, 0.2, 1.5), role="leaf", chamfer=0.12, slope=(1.0, 0))
    m.box("leaf_b", size=(3.0, 1.6, 0.4), at=(-1.7, -0.2, 2.3), role="leaf_light", chamfer=0.12, slope=(-1.0, 0))
    m.box("leaf_c", size=(1.5, 2.6, 0.4), at=(0.1, 1.5, 0.9), role="leaf", chamfer=0.12, slope=(0, 0.8))
    m.box("cup", size=(2.2, 2.2, 0.8), at=(0, 0, 4.8), role="red", chamfer=0.2, taper=1.3)
    m.box("petal_r", size=(2.4, 2.6, 0.6), at=(2.2, 0, 5.5), role="red", chamfer=0.15, slope=(1.4, 0))
    m.box("petal_l", size=(2.4, 2.6, 0.6), at=(-2.2, 0, 5.5), role="red", chamfer=0.15, slope=(-1.4, 0))
    m.box("petal_b", size=(2.6, 2.4, 0.6), at=(0, 2.2, 5.5), role="red", chamfer=0.15, slope=(0, 1.4))
    m.box("petal_f", size=(2.6, 2.4, 0.6), at=(0, -2.2, 5.5), role="red", chamfer=0.15, slope=(0, -1.4))
    m.box("heart", size=(1.6, 1.6, 0.9), at=(0, 0, 5.6), role="yellow", chamfer=0.25)
    for i, (x, y) in enumerate([(0.5, 0.4), (-0.4, 0.5), (0.4, -0.5), (-0.5, -0.4)]):
        m.box(f"pistil{i}", size=(0.3, 0.3, 0.8), at=(x, y, 6.4), role="yellow")
    return m


def mushroom():
    # Champignons : un grand et un petit, pieds clairs, chapeaux rouges à pois blancs
    m = new("Mushroom")
    m.palette(
        cap=dict(color=RED, noise=0.025, shade=0.16, top=0.12),
        cap_dark=dict(color="#D42A3C", noise=0.025, shade=0.14),
        stem=dict(color=WARM_WHITE, noise=0.025, shade=0.16, studs=False),
        dot=dict(color=WARM_WHITE, noise=0.02, studs=False),
        moss=dict(color=LEAF_LIGHT, noise=0.025, shade=0.12, top=0.14),
    )
    m.box("moss", size=(5.4, 4.0, 0.4), at=(0.4, 0, 0.2), role="moss", chamfer=0.15)

    def one(tag, x, y, h, r):
        m.box(f"stem{tag}", size=(r * 0.7, r * 0.7, h), at=(x, y, h / 2), role="stem", taper=0.8, chamfer=0.1)
        m.box(f"gills{tag}", size=(r * 1.6, r * 1.6, 0.4), at=(x, y, h), role="cap_dark", chamfer=0.1)
        m.box(f"cap{tag}", size=(r * 2.0, r * 2.0, r * 0.7), at=(x, y, h + 0.2 + r * 0.35), role="cap", chamfer=r * 0.3, taper=0.8)
        m.box(f"cap_top{tag}", size=(r * 1.1, r * 1.1, r * 0.3), at=(x, y, h + 0.2 + r * 0.82), role="cap", chamfer=r * 0.1)
        top = h + 0.2 + r * 0.7
        for i, (dx, dy) in enumerate([(0.55, 0.3), (-0.5, 0.45), (0.1, -0.6), (-0.45, -0.35)]):
            m.box(f"dot{tag}{i}", size=(r * 0.3, r * 0.3, 0.25), at=(x + dx * r, y + dy * r, top + 0.02), role="dot")

    one("A", -0.6, 0.2, 3.0, 2.0)
    one("B", 2.2, -0.6, 1.5, 1.1)
    return m


def fern():
    # Fougère : touffe dense. Une couronne de larges frondes qui retombent, une seconde plus dressée au
    # centre, et un cœur plein pour qu'on ne voie pas le sol à travers.
    import math

    m = new("Fern")
    plant_roles(m)
    m.box("heart", size=(2.4, 2.4, 1.6), at=(0, 0, 0.8), role="vine", chamfer=0.3, taper=0.8)
    m.box("heart_top", size=(1.6, 1.6, 1.4), at=(0, 0, 2.0), role="leaf", chamfer=0.3, taper=0.7)
    for i in range(9):
        a = math.radians(i * 40 + 8)
        ux, uy = math.cos(a), math.sin(a)
        role = "leaf_light" if i % 2 else "leaf"
        z = 2.6 + 0.4 * (i % 3)
        m.beam(f"out{i}_a", start=(ux * 0.6, uy * 0.6, 0.8), end=(ux * 2.2, uy * 2.2, z), role=role, width=1.7,
               depth=0.4, taper=0.9)
        m.beam(f"out{i}_b", start=(ux * 2.0, uy * 2.0, z - 0.05), end=(ux * 3.5, uy * 3.5, z - 0.5), role=role,
               width=1.5, depth=0.36, taper=0.7)
        m.beam(f"out{i}_c", start=(ux * 3.35, uy * 3.35, z - 0.45), end=(ux * 4.3, uy * 4.3, z - 1.6), role="vine",
               width=1.0, depth=0.32, taper=0.45)
    for i in range(6):
        a = math.radians(i * 60 + 35)
        ux, uy = math.cos(a), math.sin(a)
        role = "leaf" if i % 2 else "leaf_light"
        z = 4.2 + 0.5 * (i % 2)
        m.beam(f"in{i}_a", start=(ux * 0.4, uy * 0.4, 1.4), end=(ux * 1.3, uy * 1.3, z), role=role, width=1.3,
               depth=0.4, taper=0.8)
        m.beam(f"in{i}_b", start=(ux * 1.2, uy * 1.2, z - 0.05), end=(ux * 2.2, uy * 2.2, z + 0.3), role="vine",
               width=0.9, depth=0.32, taper=0.45)
    return m


def jungle_palm():
    # Palmier de jungle : tronc courbé à anneaux, couronne de grandes palmes qui retombent, noix rouges
    import math

    m = new("JunglePalm")
    plant_roles(m)
    m.box("foot", size=(2.4, 2.4, 1.2), at=(0, 0, 0.6), role="trunk", taper=0.75, chamfer=0.2)
    pts = [(0, 0, 0.8), (0.5, 0.1, 4.4), (1.4, 0.3, 8.0), (2.6, 0.5, 11.4), (3.6, 0.6, 14.2)]
    for i in range(len(pts) - 1):
        m.beam(f"trunk{i}", start=pts[i], end=pts[i + 1], role="trunk", width=1.7 - 0.2 * i, taper=0.9)
        x, y, z = pts[i + 1]
        m.box(f"ring{i}", size=(2.0 - 0.2 * i, 2.0 - 0.2 * i, 0.5), at=(x, y, z - 0.1), role="trunk", chamfer=0.1)
    cx, cy, cz = pts[-1]
    m.box("crown", size=(2.6, 2.6, 1.6), at=(cx, cy, cz + 0.5), role="vine", chamfer=0.4)
    for i in range(8):
        a = math.radians(i * 45 + 12)
        ux, uy = math.cos(a), math.sin(a)
        role = "leaf_light" if i % 2 else "leaf"
        up = 1.8 if i % 2 else 2.6
        m.beam(f"palm{i}_a", start=(cx + ux * 0.8, cy + uy * 0.8, cz + 0.8), end=(cx + ux * 3.6, cy + uy * 3.6, cz + up),
               role=role, width=2.0, depth=0.4, taper=0.9)
        m.beam(f"palm{i}_b", start=(cx + ux * 3.4, cy + uy * 3.4, cz + up - 0.05), end=(cx + ux * 6.0, cy + uy * 6.0, cz + up - 1.2),
               role=role, width=1.8, depth=0.36, taper=0.7)
        m.beam(f"palm{i}_c", start=(cx + ux * 5.8, cy + uy * 5.8, cz + up - 1.15), end=(cx + ux * 7.4, cy + uy * 7.4, cz + up - 3.6),
               role="vine", width=1.2, depth=0.32, taper=0.4)
    for i, (dx, dy) in enumerate([(1.0, 0.5), (-0.9, 0.7), (0.2, -1.1)]):
        m.box(f"nut{i}", size=(0.9, 0.9, 0.9), at=(cx + dx, cy + dy, cz - 0.5), role="red", chamfer=0.2)
    return m


def moss_rock():
    # Roche moussue : blocs gris-vert, coiffe de mousse qui déborde, deux lianes sur le flanc
    m = new("MossRock")
    m.palette(
        rock=dict(color=ROCK, noise=0.03, shade=0.18, top=0.14),
        rock_dark=dict(color=ROCK_DARK, noise=0.03, shade=0.16, top=0.1),
        moss=dict(color=MOSS, noise=0.025, shade=0.1, top=0.14),
        vine=dict(color=VINE, noise=0.025, studs=False),
    )
    m.box("big", size=(5.0, 4.2, 3.6), at=(0, 0, 1.8), role="rock", chamfer=0.5, taper=(0.82, 0.85), shear=(0.3, 0.1))
    m.box("mid", size=(3.0, 2.8, 2.0), at=(3.1, 1.0, 1.0), role="rock_dark", chamfer=0.35, taper=0.8)
    m.box("small", size=(2.0, 1.8, 1.2), at=(-2.8, -1.4, 0.6), role="rock_dark", chamfer=0.25, taper=0.85)
    m.box("moss", size=(3.6, 3.0, 0.5), at=(0.35, 0.15, 3.75), role="moss", chamfer=0.15)
    m.box("moss_drip_a", size=(1.0, 0.5, 1.4), at=(1.0, -1.55, 3.0), role="moss")
    m.box("moss_drip_b", size=(0.8, 0.5, 0.9), at=(-0.8, -1.55, 3.2), role="moss")
    m.box("moss_mid", size=(1.8, 1.6, 0.35), at=(3.0, 1.0, 2.1), role="moss", chamfer=0.1)
    m.box("moss_small", size=(1.2, 1.0, 0.3), at=(-2.8, -1.4, 1.3), role="moss", chamfer=0.1)
    m.box("vine_a", size=(0.4, 0.35, 2.4), at=(-1.6, -1.95, 1.3), role="vine")
    m.box("vine_b", size=(0.4, 0.35, 1.6), at=(2.0, -1.8, 0.9), role="vine")
    return m


def waterfall():
    # Cascade, repère de la Jungle. Elle sort d'une source rocheuse sur le plateau, descend les quatre
    # terrasses en marches, tombe de la falaise et finit dans un bassin au pied, bordé de roches
    # moussues. Repère : y = 0 sur la face de la falaise, le couloir est vers -Y, z = 0 au sol du couloir.
    m = new("Waterfall")
    m.palette(
        water=dict(color=BLUE, noise=0.02, shade=0.0, studs=False),
        water_deep=dict(color=BLUE_DARK, noise=0.02, studs=False),
        foam=dict(color=WARM_WHITE, noise=0.02, studs=False),
        rock=dict(color=ROCK, noise=0.03, shade=0.18, top=0.14),
        rock_dark=dict(color=ROCK_DARK, noise=0.03, shade=0.16, top=0.1),
        moss=dict(color=MOSS, noise=0.025, shade=0.1, top=0.14),
        vine=dict(color=VINE, noise=0.025, studs=False),
    )
    width = 7.0
    step = (WALL - CLIFF) / TERRACES
    # Chute de la falaise : nappe devant la face, deux filets plus clairs, écume en bas
    m.box("fall_main", size=(width, 0.8, CLIFF + 0.4), at=(0, -0.5, (CLIFF + 0.4) / 2), role="water")
    m.box("fall_streak_a", size=(1.2, 0.3, CLIFF - 2), at=(-1.8, -0.95, CLIFF / 2), role="foam")
    m.box("fall_streak_b", size=(0.8, 0.3, CLIFF - 6), at=(1.6, -0.95, CLIFF / 2 + 1), role="foam")
    m.box("fall_streak_c", size=(1.0, 0.3, CLIFF - 10), at=(0.1, -0.95, CLIFF / 2 - 2), role="water_deep")
    # Marches des terrasses : ruisseau à plat sur chaque marche, petite chute sur chaque contremarche
    for k in range(TERRACES):
        top = CLIFF + k * step
        y0 = k * DEPTH
        m.box(f"stream{k}", size=(width, DEPTH + 0.6, 0.5), at=(0, y0 + DEPTH / 2 - 0.3, top + 0.25), role="water")
        m.box(f"stream_deep{k}", size=(width - 3.0, DEPTH - 2.0, 0.2), at=(0, y0 + DEPTH / 2, top + 0.55), role="water_deep")
        m.box(f"riser{k}", size=(width, 0.8, step + 0.4), at=(0, y0 + DEPTH - 0.4, top + step / 2 + 0.2), role="water")
        m.box(f"riser_foam{k}", size=(width - 1.0, 0.5, 0.8), at=(0, y0 + DEPTH - 0.95, top + 0.9), role="foam")
        for side in (-1, 1):
            s = 2.2 - 0.2 * (k % 2)
            m.box(f"bank{k}_{side}", size=(s, s + 1.4, s * 0.8), at=(side * (width / 2 + s / 2 - 0.3), y0 + 2.4 + 2.2 * (k % 2), top + s * 0.4 - 0.05),
                  role="rock" if (k + side) % 2 else "rock_dark", chamfer=0.3, taper=0.85)
            m.box(f"bank_moss{k}_{side}", size=(s * 0.7, s * 0.9, 0.35), at=(side * (width / 2 + s / 2 - 0.3), y0 + 2.4 + 2.2 * (k % 2), top + s * 0.8),
                  role="moss", chamfer=0.1)
    # Source sur le plateau : vasque de roches d'où l'eau déborde
    back = TERRACES * DEPTH
    m.box("spring", size=(width, 6.0, 0.5), at=(0, back + 2.7, WALL + 0.25), role="water")
    m.box("spring_deep", size=(width - 3.0, 3.0, 0.2), at=(0, back + 3.0, WALL + 0.55), role="water_deep")
    m.box("source_back", size=(8.0, 4.0, 5.0), at=(0.4, back + 7.4, WALL + 2.5), role="rock", chamfer=0.6, taper=0.8)
    m.box("source_top", size=(4.4, 3.0, 2.2), at=(-0.6, back + 7.6, WALL + 6.0), role="rock_dark", chamfer=0.4, taper=0.8)
    m.box("source_moss", size=(3.2, 2.2, 0.4), at=(-0.6, back + 7.6, WALL + 7.25), role="moss", chamfer=0.12)
    m.box("source_spout", size=(2.6, 1.2, 2.4), at=(0, back + 5.2, WALL + 1.6), role="water")
    for side in (-1, 1):
        m.box(f"source_side{side}", size=(3.0, 5.0, 2.6), at=(side * 4.6, back + 3.4, WALL + 1.3), role="rock_dark", chamfer=0.4, taper=0.85)
        m.box(f"source_side_moss{side}", size=(2.0, 3.6, 0.35), at=(side * 4.6, back + 3.4, WALL + 2.7), role="moss", chamfer=0.1)
    # Bassin au pied de la falaise
    m.box("pool_rim", size=(13.0, 7.0, 0.7), at=(0, -3.4, 0.35), role="rock_dark", chamfer=0.3)
    m.box("pool", size=(11.0, 5.4, 0.3), at=(0, -3.5, 0.7), role="water")
    m.box("pool_deep", size=(6.0, 2.6, 0.2), at=(0.4, -4.0, 0.82), role="water_deep")
    m.box("splash", size=(width + 0.6, 1.6, 1.2), at=(0, -1.3, 1.2), role="foam", chamfer=0.3)
    m.box("splash_b", size=(width - 2.0, 1.2, 0.8), at=(0.3, -2.3, 1.0), role="foam", chamfer=0.25)
    for i, (x, y, s) in enumerate([(-6.4, -1.6, 3.0), (6.3, -2.0, 2.6), (-5.8, -5.8, 1.8), (5.6, -6.2, 2.0), (0.8, -7.0, 1.4)]):
        m.box(f"boulder{i}", size=(s, s, s * 0.8), at=(x, y, s * 0.4), role="rock" if i % 2 else "rock_dark", chamfer=0.3, taper=0.82)
        m.box(f"boulder_moss{i}", size=(s * 0.65, s * 0.65, 0.35), at=(x, y, s * 0.8 + 0.12), role="moss", chamfer=0.1)
    # Lianes de part et d'autre de la chute
    for i, (x, length) in enumerate([(-4.4, 9.0), (-5.2, 6.0), (4.5, 11.0), (5.3, 7.0)]):
        m.box(f"vine{i}", size=(0.5, 0.4, length), at=(x, -0.2, CLIFF - length / 2), role="vine")
    return m


BUILDERS = {
    "JungleTree": jungle_tree,
    "GiantFlower": giant_flower,
    "Mushroom": mushroom,
    "Fern": fern,
    "JunglePalm": jungle_palm,
    "MossRock": moss_rock,
    "Waterfall": waterfall,
}
