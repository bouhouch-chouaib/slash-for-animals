# Props de la Vallée des dinosaures au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/dino_props.py", encoding="utf-8").read()); m = BUILDERS["DinoNest"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (terre cuite, roche rouge sombre,
# os crème, fougères). Dinosaures génériques : aucun parc, film ni logo existant.
# Les props vont dans ServerStorage/Assets/Props/DinoValley, pivot au sol.

import math

ROCK, ROCK_DARK, ROCK_LIGHT = "#A85A44", "#7E4034", "#CC7C5A"
BONE, BONE_DARK = "#FFF0D2", "#DCC59A"
FERN, FERN_DARK, FERN_LIGHT = "#5FB04A", "#3F8A3C", "#9BD05A"
TRUNK, TRUNK_DARK = "#8A6040", "#5E4030"
AMBER, AMBER_LIGHT = "#FF9E2C", "#FFD070"
WATER, STEAM, EGG, EGG_SPOT, DINO = "#5CC8D8", "#F2FAFF", "#F6EBC8", "#5FA8A0", "#58B868"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.03)
        k.setdefault("shade", 0.14)
        return dict(color=c, **k)

    def f(c):
        return dict(color=c, noise=0.02, shade=0.08, studs=False)

    m.palette(
        rock=r(ROCK, top=0.1), rock_dark=r(ROCK_DARK), rock_light=r(ROCK_LIGHT, top=0.1), bone=r(BONE, top=0.06), bone_dark=r(BONE_DARK),
        bone_f=f(BONE), bone_fd=f(BONE_DARK), fern=f(FERN), fern_dark=f(FERN_DARK), fern_light=f(FERN_LIGHT),
        canopy=r(FERN, top=0.12), canopy_dark=r(FERN_DARK, top=0.1), trunk=r(TRUNK), trunk_dark=r(TRUNK_DARK),
        amber=f(AMBER), amber_light=f(AMBER_LIGHT), water=f(WATER), steam=f(STEAM), egg=f(EGG), egg_spot=f(EGG_SPOT),
        dino=f(DINO), dino_belly=f("#C8E8A0"), dark=f("#2A1A18"), white=f("#FFFFFF"),
    )
    return m


def fronds(m, tag, x, y, z, n, reach, rise, drop, w=1.0, roles=("fern", "fern_light"), turn=0.0):
    # Couronne de frondes : chaque feuille monte puis retombe
    for i in range(n):
        a = math.radians(turn + i * 360 / n)
        ux, uy = math.cos(a), math.sin(a)
        role = roles[i % len(roles)]
        k = 1.0 if i % 2 == 0 else 0.82
        mid = (x + ux * reach * 0.55 * k, y + uy * reach * 0.55 * k, z + rise * k)
        m.beam(f"fr{tag}{i}", start=(x + ux * 0.2, y + uy * 0.2, z), end=mid, role=role, width=w, depth=0.4)
        m.beam(f"frt{tag}{i}", start=(mid[0] - ux * 0.25, mid[1] - uy * 0.25, mid[2]), end=(x + ux * reach * k, y + uy * reach * k, z + rise * k - drop), role=role, width=w, depth=0.4, taper=0.3)


def giant_fern():
    # Fougère géante : souche basse, deux couronnes de frondes, crosses enroulées
    m = new("GiantFern")
    m.box("mound", size=(3.2, 3.0, 0.8), at=(0, 0, 0.4), role="rock_dark", chamfer=0.25)
    m.box("stump", size=(1.6, 1.6, 2.2), at=(0, 0, 1.6), role="trunk_dark", chamfer=0.2)
    fronds(m, "A", 0, 0, 2.4, 9, 5.4, 2.0, 2.6, w=1.4, roles=("fern", "fern_dark"))
    fronds(m, "B", 0, 0, 2.7, 6, 3.6, 3.6, 1.2, w=1.2, roles=("fern_light", "fern"), turn=25)
    for i, (x, y, h) in enumerate([(0.5, -0.5, 6.4), (-0.6, 0.3, 5.4)]):
        m.beam(f"crozier{i}", start=(x * 0.5, y * 0.5, 2.4), end=(x, y, h), role="fern_light", width=0.45)
        m.box(f"curl{i}", size=(1.2, 0.5, 1.2), at=(x + 0.35, y, h + 0.2), role="fern_light", chamfer=0.15)
        m.box(f"curl_in{i}", size=(0.5, 0.6, 0.5), at=(x + 0.4, y, h + 0.15), role="fern_dark")
    return m


def scale_tree():
    # Arbre préhistorique : fût à écailles qui se rétrécit, plateaux de frondes étagés
    m = new("ScaleTree")
    m.box("root", size=(3.6, 3.4, 1.0), at=(0, 0, 0.5), role="trunk_dark", chamfer=0.3, taper=0.8)
    n = 9
    for i in range(n):
        w = 2.5 - i * 0.14
        m.box(f"seg{i}", size=(w, w, 1.25), at=(0, 0, 1.4 + i * 1.2), role="trunk" if i % 2 == 0 else "trunk_dark", chamfer=0.12, taper=1.18)
    top = 1.4 + n * 1.2
    for i, (x, z, s) in enumerate([(1, 5.4, 1.0), (-1, 7.2, 0.9)]):
        m.beam(f"arm{i}", start=(0, 0, z), end=(x * 3.2, 0.3 * x, z + 2.2), role="trunk_dark", width=0.9, taper=0.8)
        m.box(f"armpad{i}", size=(3.4 * s, 3.2 * s, 1.2), at=(x * 3.4, 0.3 * x, z + 2.7), role="canopy", chamfer=0.4)
        m.box(f"armpad_t{i}", size=(2.2 * s, 2.0 * s, 0.9), at=(x * 3.4, 0.3 * x, z + 3.6), role="canopy_dark", chamfer=0.3)
    m.box("crown", size=(3.2, 3.2, 1.4), at=(0, 0, top), role="canopy_dark", chamfer=0.4)
    fronds(m, "C", 0, 0, top + 0.4, 10, 5.8, 1.4, 2.8, w=1.5, roles=("fern", "fern_light"))
    m.box("bud", size=(1.4, 1.4, 1.6), at=(0, 0, top + 1.4), role="amber", taper=0.5, chamfer=0.15)
    return m


def nest():
    # Nid : couronne de branches, œufs tachetés, un bébé dinosaure qui sort de sa coquille
    m = new("DinoNest")
    n = 10
    for k, (rad, z, role) in enumerate([(3.1, 0.5, "trunk_dark"), (2.9, 1.1, "trunk")]):
        for i in range(n):
            a0, a1 = 2 * math.pi * (i + k * 0.5) / n, 2 * math.pi * (i + 1.25 + k * 0.5) / n
            m.beam(f"twig{k}{i}", start=(rad * math.cos(a0), rad * math.sin(a0), z), end=(rad * math.cos(a1), rad * math.sin(a1), z + 0.15), role=role, width=0.8)
    m.prism("straw", radius=2.7, height=0.9, at=(0, 0, 0.45), role="bone_fd", sides=10)
    for i, (x, y, s) in enumerate([(-1.3, -0.9, 1.7), (-1.0, 1.1, 1.8), (0.9, 1.5, 1.6)]):
        m.box(f"egg{i}", size=(s, s, s * 1.35), at=(x, y, 0.7 + s * 0.67), role="egg", chamfer=s * 0.3, taper=0.86)
        for j, (dx, dz, w) in enumerate([(-0.18, 0.5, 0.45), (0.2, 0.85, 0.35), (0.12, 0.35, 0.3)]):
            m.box(f"spot{i}{j}", size=(w, 0.25, w), at=(x + dx * s, y - s * 0.44, 0.7 + dz * s), role="egg_spot")
    # Bébé dinosaure
    x, y = 1.3, -0.5
    m.box("shell", size=(1.8, 1.8, 1.2), at=(x, y, 1.3), role="egg", chamfer=0.35)
    for i, (dx, dy) in enumerate([(-0.6, -0.6), (0.6, -0.6), (0.6, 0.6), (-0.6, 0.6)]):
        m.box(f"shell_tip{i}", size=(0.6, 0.6, 0.7), at=(x + dx, y + dy, 2.0), role="egg", taper=0.2)
    m.box("neck", size=(0.9, 0.9, 1.4), at=(x, y, 2.4), role="dino")
    m.box("head", size=(1.5, 1.5, 1.3), at=(x, y - 0.1, 3.4), role="dino", chamfer=0.25)
    m.box("muzzle", size=(1.1, 0.8, 0.7), at=(x, y - 1.0, 3.15), role="dino_belly", chamfer=0.15)
    for s in (-1, 1):
        m.box(f"eye{s}", size=(0.3, 0.45, 0.5), at=(x + s * 0.65, y - 0.55, 3.65), role="dark")
        m.box(f"shine{s}", size=(0.15, 0.2, 0.18), at=(x + s * 0.68, y - 0.75, 3.78), role="white")
    m.box("hat", size=(1.2, 1.2, 0.6), at=(x, y + 0.1, 4.25), role="egg", chamfer=0.2, taper=0.6)
    return m


def fossil():
    # Squelette à moitié enfoui : colonne en arc, côtes, queue, crâne couché
    m = new("DinoFossil")
    m.box("sand", size=(14.0, 6.0, 0.6), at=(0, 0, 0.3), role="rock_light", chamfer=0.25)
    spine = [(-6.4, 0.7), (-4.8, 1.5), (-3.0, 2.7), (-1.0, 3.5), (1.0, 3.4), (2.8, 2.6)]
    for i in range(len(spine) - 1):
        (x0, z0), (x1, z1) = spine[i], spine[i + 1]
        m.beam(f"spine{i}", start=(x0, 0, z0), end=(x1, 0, z1), role="bone_f", width=0.6 + i * 0.08)
        m.box(f"vert{i}", size=(0.6, 0.7, 1.0 + i * 0.1), at=((x0 + x1) / 2, 0, (z0 + z1) / 2 + 0.5), role="bone_fd", taper=0.6)
    for i, (x, z) in enumerate([(-2.6, 2.9), (-1.3, 3.35), (0.0, 3.45), (1.3, 3.2)]):
        for s in (-1, 1):
            m.beam(f"rib{i}{s}", start=(x, 0, z), end=(x + 0.1, s * 1.9, z - 0.7), role="bone_f", width=0.5)
            m.beam(f"ribt{i}{s}", start=(x + 0.1, s * 1.8, z - 0.5), end=(x + 0.3, s * 1.9, 0.5), role="bone_f", width=0.5, taper=0.7)
    m.box("skull", size=(2.4, 2.2, 1.8), at=(4.0, 0, 2.2), role="bone_f", chamfer=0.35)
    m.box("snout", size=(2.0, 1.7, 1.1), at=(5.8, 0, 1.9), role="bone_f", chamfer=0.2)
    m.box("jaw", size=(2.8, 1.5, 0.5), at=(5.2, 0, 0.85), role="bone_fd", chamfer=0.1)
    m.box("jaw_back", size=(0.7, 1.6, 1.4), at=(3.8, 0, 1.2), role="bone_fd")
    for s in (-1, 1):
        m.box(f"eye{s}", size=(0.8, 0.3, 0.8), at=(4.2, s * 1.05, 2.4), role="dark")
        for j in range(3):
            m.box(f"tooth{s}{j}", size=(0.35, 0.3, 0.6), at=(5.2 + j * 0.55, s * 0.65, 1.2), role="white")
    for i, (x, y, s) in enumerate([(-5.2, -1.9, 1.4), (6.0, 2.0, 1.2), (2.4, -2.2, 1.0)]):
        m.box(f"stone{i}", size=(s * 1.2, s, s * 0.8), at=(x, y, 0.5 + s * 0.35), role="rock", chamfer=0.25)
    return m


def geyser():
    # Geyser : vasques en gradins, eau turquoise, colonne d'eau et panache de vapeur
    m = new("Geyser")
    for i, (rad, z, h, c) in enumerate([(4.0, 0.5, 1.0, "rock"), (3.1, 1.3, 0.9, "rock_light"), (2.2, 2.1, 0.9, "bone_dark")]):
        m.prism(f"step{i}", radius=rad, height=h, at=(0, 0, z), role=c, sides=10, turn=i * 18, taper=0.9)
    for i, (a, rad, z) in enumerate([(-80, 3.5, 1.0), (-20, 3.5, 1.0), (200, 3.5, 1.0), (-110, 2.6, 1.75), (30, 2.6, 1.75)]):
        t = math.radians(a)
        m.box(f"pool{i}", size=(1.7, 0.9, 0.3), at=(math.cos(t) * rad, math.sin(t) * rad, z), role="water", rot=(0, 0, a + 90))
    m.prism("mouth", radius=1.6, height=0.3, at=(0, 0, 2.6), role="water", sides=10)
    m.prism("jet", radius=0.8, height=4.6, at=(0, 0, 4.8), role="water", sides=8, taper=0.75)
    m.prism("jet_core", radius=0.95, height=1.6, at=(0, 0, 3.4), role="steam", sides=8, taper=0.8)
    for i, (x, y, z, s) in enumerate([(0, 0, 7.8, 2.8), (1.5, 0.3, 8.6, 2.0), (-1.4, -0.2, 8.8, 2.2), (0.2, 0.2, 10.0, 2.2), (0.9, -0.1, 11.3, 1.3)]):
        m.box(f"steam{i}", size=(s, s, s * 0.85), at=(x, y, z), role="steam", chamfer=s * 0.22)
    for i, (x, y, z) in enumerate([(1.1, -0.5, 6.2), (-1.0, -0.4, 5.7)]):
        m.beam(f"splash{i}", start=(x * 0.4, y * 0.4, z), end=(x * 1.5, y * 1.5, z - 1.2), role="water", width=0.45, taper=0.5)
    return m


def amber():
    # Bloc d'ambre géant dans sa roche, un insecte pris à l'intérieur
    m = new("AmberRock")
    m.box("rock", size=(5.0, 4.0, 1.8), at=(0, 0, 0.9), role="rock", chamfer=0.5, taper=0.85)
    m.box("rock_b", size=(2.2, 2.0, 1.4), at=(2.5, -1.0, 0.7), role="rock_dark", chamfer=0.35, taper=0.8)
    m.box("amber", size=(2.9, 2.4, 4.4), at=(-0.2, 0.2, 3.6), role="amber", chamfer=0.6, taper=0.75, rot=(0, 6, 0))
    m.box("amber_face", size=(1.7, 0.3, 2.9), at=(-0.2, -0.76, 3.6), role="amber_light", rot=(-4, 6, 0))
    for i, (dz, w, h) in enumerate([(-0.45, 0.55, 0.8), (0.15, 0.45, 0.5), (0.6, 0.5, 0.45)]):  # abdomen, thorax, tête
        m.box(f"bug{i}", size=(w, 0.2, h), at=(-0.2 + dz * 0.1, -0.88 + dz * 0.07, 3.6 + dz), role="dark", rot=(-4, 6, 0))
    for j, s in enumerate((-1, 1)):
        for i in range(3):
            m.box(f"bug_leg{i}{s}", size=(0.6, 0.16, 0.14), at=(-0.2 + s * 0.45, -0.87, 3.5 + i * 0.25), role="dark", rot=(-4, 6 + s * (20 - i * 20), 0))
        m.box(f"bug_wing{s}", size=(0.35, 0.16, 0.8), at=(-0.2 + s * 0.32, -0.9, 3.25), role="amber", rot=(-4, 6 - s * 18, 0))
    for i, (x, y, z, h, a) in enumerate([(1.4, 0.5, 2.4, 2.4, 24), (-1.8, 0.2, 2.2, 1.9, -26), (2.6, -1.0, 1.8, 1.4, 12)]):
        m.box(f"shard{i}", size=(0.9, 0.9, h), at=(x, y, z), role="amber" if i % 2 else "amber_light", taper=0.35, rot=(0, a, 0))
    return m


def footprint():
    # Empreinte géante à trois doigts remplie d'eau
    m = new("FootprintPool")
    m.box("mud", size=(7.6, 8.0, 0.6), at=(0, 0.4, 0.3), role="rock_light", chamfer=0.25)
    # Contour sombre creusé dans la boue, puis l'eau par-dessus
    for tag, g, z, role in (("e", 0.9, 0.6, "rock_dark"), ("w", 0.0, 0.7, "water")):
        m.box(f"heel_{tag}", size=(2.8 + g, 2.6 + g, 0.3), at=(0, 2.2, z), role=role, chamfer=0.1)
        for i, (x, a) in enumerate([(-1.9, 26), (0, 0), (1.9, -26)]):
            mid = i == 1
            m.box(f"toe{i}_{tag}", size=(1.3 + g, (3.4 if mid else 3.0) + g, 0.3), at=(x * 0.95, -0.6 if mid else 0.0, z - 0.01 * i), role=role, rot=(0, 0, -a))
            tx, ty = (0, -2.5) if mid else (x * 1.36, -1.55)
            m.box(f"claw{i}_{tag}", size=(0.9 + g * 0.8, 0.9 + g * 0.8, 0.3), at=(tx, ty, z - 0.01 * i), role=role, rot=(0, 0, 45 - a))
    for i, (x, y, s) in enumerate([(-3.2, 3.0, 1.2), (3.2, 3.2, 1.0), (3.3, -2.6, 0.9)]):
        m.box(f"pebble{i}", size=(s * 1.2, s, s * 0.8), at=(x, y, 0.5 + s * 0.35), role="rock", chamfer=0.2)
    fronds(m, "F", -3.1, -2.4, 0.6, 5, 1.8, 1.3, 0.7, w=0.6)
    return m


def giant_skull():
    # Repère : crâne de grand carnivore échoué sur la roche, gueule ouverte, envahi de fougères. Profil vers le couloir (-Y)
    m = new("TyrantSkull")
    m.box("mound", size=(34.0, 18.0, 1.8), at=(1.0, 0, 0.9), role="rock", chamfer=0.5, taper=0.94)
    m.box("mound_b", size=(22.0, 13.0, 1.4), at=(-1.0, 0, 2.3), role="rock_light", chamfer=0.4, taper=0.94)
    # Mâchoire basse
    m.beam("jaw", start=(-9.0, 0, 4.4), end=(13.4, 0, 4.0), role="bone", width=6.4, depth=2.6)
    m.box("jaw_tip", size=(3.4, 5.4, 3.2), at=(13.4, 0, 4.4), role="bone", chamfer=0.5)
    for s in (-1, 1):
        m.box(f"ramus{s}", size=(4.6, 1.6, 9.0), at=(-8.6, s * 3.6, 7.4), role="bone_dark", chamfer=0.4, rot=(0, -10, 0))
    # Crâne : boîte arrière, museau en deux pièces, arcades
    m.box("cranium", size=(10.4, 9.4, 8.6), at=(-5.6, 0, 14.6), role="bone", chamfer=1.1)
    m.box("crest", size=(7.0, 6.4, 1.6), at=(-6.4, 0, 19.2), role="bone_dark", chamfer=0.5, taper=0.8)
    m.box("snout", size=(12.0, 7.8, 6.4), at=(5.0, 0, 13.2), role="bone", chamfer=0.8)
    m.box("nose", size=(5.2, 6.8, 5.0), at=(12.6, 0, 12.6), role="bone", chamfer=0.9)
    m.box("nose_ridge", size=(9.0, 2.4, 1.2), at=(6.4, 0, 16.7), role="bone_dark", chamfer=0.3)
    m.box("lip", size=(17.6, 7.2, 1.2), at=(6.2, 0, 10.1), role="bone_dark", chamfer=0.25)
    for s in (-1, 1):
        m.box(f"brow{s}", size=(5.4, 1.8, 1.8), at=(-3.2, s * 4.3, 17.6), role="bone_dark", chamfer=0.4, rot=(0, 10, 0))
        m.box(f"eye{s}", size=(3.8, 0.7, 3.6), at=(-3.2, s * 4.6, 14.8), role="dark", chamfer=0.3)
        m.box(f"hole{s}", size=(3.4, 0.6, 2.6), at=(3.2, s * 3.8, 13.6), role="dark", chamfer=0.25)
        m.box(f"nostril{s}", size=(1.6, 0.6, 1.3), at=(13.2, s * 3.3, 13.6), role="dark", chamfer=0.2)
        m.box(f"temple{s}", size=(1.8, 0.6, 4.0), at=(-8.8, s * 4.6, 13.8), role="dark", chamfer=0.25)
        for j in range(7):
            h = (2.2, 3.0, 3.6, 3.0, 3.4, 2.6, 2.2)[j]
            m.box(f"tooth_u{s}{j}", size=(1.4, 1.2, h), at=(0.2 + j * 2.2, s * 2.9, 9.7 - h / 2), role="white", taper=0.25, rot=(180, 0, 0))
        for j in range(6):
            h = (1.8, 2.4, 2.0, 2.6, 2.2, 2.4)[j]
            m.box(f"tooth_l{s}{j}", size=(1.2, 1.1, h), at=(1.4 + j * 2.2, s * 2.5, 5.2 + h / 2), role="white", taper=0.25)
    # Fougères, lianes et pierres
    fronds(m, "A", -13.0, -5.0, 1.8, 8, 4.4, 2.2, 2.0, w=1.2)
    fronds(m, "B", 14.6, -6.0, 1.6, 7, 3.6, 1.8, 1.6, w=1.1, roles=("fern_light", "fern"))
    fronds(m, "C", -7.6, 1.0, 19.8, 7, 3.6, 1.4, 1.8, w=1.1)
    for i, (x, h) in enumerate([(-9.8, 5.0), (-1.0, 3.2), (6.6, 2.6)]):
        y = -4.85 if x < 0 else -4.05
        m.box(f"vine{i}", size=(0.6, 0.5, h), at=(x, y, 18.2 - h / 2 if x < 0 else 16.2 - h / 2), role="fern_dark")
    for i, (x, y, s) in enumerate([(-15.0, 4.0, 3.4), (16.0, 3.6, 3.0), (6.0, -7.2, 2.2), (-5.4, -7.4, 1.8)]):
        m.box(f"stone{i}", size=(s * 1.2, s, s), at=(x, y, 1.4 + s * 0.4), role="rock_dark", chamfer=0.4, taper=0.8)
    for i, (x, y) in enumerate([(2.0, -7.2), (3.6, -6.8)]):
        m.box(f"egg{i}", size=(1.3, 1.3, 1.7), at=(x, y, 2.5), role="egg", chamfer=0.35)
        m.box(f"egg_spot{i}", size=(0.4, 0.2, 0.4), at=(x + 0.1, y - 0.62, 2.7), role="egg_spot")
    return m


BUILDERS = {
    "GiantFern": giant_fern,
    "ScaleTree": scale_tree,
    "DinoNest": nest,
    "DinoFossil": fossil,
    "Geyser": geyser,
    "AmberRock": amber,
    "FootprintPool": footprint,
    "TyrantSkull": giant_skull,
}
