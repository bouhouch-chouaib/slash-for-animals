# Props de la Prairie au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/meadow_props.py", encoding="utf-8").read()); m = BUILDERS["RoundTree"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (Config/Biomes.Props et
# accents de la Prairie). Les props vont dans ServerStorage/Assets/Props/Meadow, pivot au sol.
# Le moulin est en deux modèles : `Windmill` (le corps) et `WindmillBlades` (les ailes, qui tournent
# en jeu autour de leur axe Y, pivot au centre du moyeu).

import math

LEAF, LEAF_DARK = "#36D016", "#249E12"
WOOD, WOOD_DARK = "#B39A62", "#76461C"
STONE, WARM_WHITE = "#C9CED6", "#FFF8EC"
PINK, YELLOW, RED = "#FF7BD5", "#FFD23F", "#FF3B4E"
BLOSSOM = "#A8359F"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def leaf_roles(m, main, dark):
    m.palette(
        leaf=dict(color=main, noise=0.025, shade=0.14, top=0.14),
        leaf_dark=dict(color=dark, noise=0.025, shade=0.14, top=0.1),
        trunk=dict(color=WOOD_DARK, noise=0.03, shade=0.15, top=0.12, streaks=("#5A3414", 0.3, "v")),
    )


def tree(name, main, dark, fruit=None):
    # Arbre rond : tronc trapu à racines, feuillage en gros blocs chanfreinés empilés
    m = new(name)
    leaf_roles(m, main, dark)
    if fruit:
        m.palette(fruit=dict(color=fruit, noise=0.02, shade=0.1, top=0.15, studs=False))
    m.box("trunk", size=(2.2, 2.2, 5.6), at=(0, 0, 2.8), role="trunk", taper=0.8, chamfer=0.2)
    for i, (dx, dy) in enumerate([(1.1, 0.3), (-1.0, 0.6), (0.2, -1.1), (-0.4, 1.1)]):
        m.box(f"root{i}", size=(1.1, 1.1, 1.3), at=(dx, dy, 0.65), role="trunk", taper=0.6, chamfer=0.12)
    m.beam("branch_a", start=(0.6, 0, 4.2), end=(2.6, 0.4, 6.0), role="trunk", width=0.8, taper=0.7)
    m.beam("branch_b", start=(-0.6, 0.2, 4.4), end=(-2.4, -0.5, 6.2), role="trunk", width=0.8, taper=0.7)
    m.box("skirt", size=(7.0, 7.0, 1.4), at=(0, 0, 6.1), role="leaf_dark", chamfer=0.5, taper=1.1)
    m.box("crown", size=(8.8, 8.8, 4.4), at=(0, 0, 8.9), role="leaf", chamfer=1.6)
    m.box("top", size=(6.0, 6.0, 2.4), at=(0.3, -0.2, 12.1), role="leaf", chamfer=0.9, taper=0.85)
    m.box("tip", size=(3.0, 3.0, 1.2), at=(0.6, 0.2, 13.7), role="leaf_dark", chamfer=0.4, taper=0.8)
    lumps = [(4.2, 0.8, 7.9, 3.4), (-4.1, -1.0, 9.4, 3.2), (0.8, 4.2, 9.6, 3.0), (-0.9, -4.2, 7.9, 3.6),
             (3.0, -3.0, 10.4, 2.8), (-2.9, 3.1, 10.9, 2.6), (-3.2, -3.0, 7.6, 2.4), (3.1, 3.2, 7.7, 2.6)]
    for i, (x, y, z, s) in enumerate(lumps):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="leaf_dark" if i % 2 else "leaf", chamfer=0.6)
    if fruit:
        spots = [(4.7, -1.6, 9.6), (-4.7, 1.5, 8.2), (1.6, -4.7, 10.2), (-1.0, -6.2, 8.2), (2.0, 4.7, 8.2),
                 (-1.2, 4.7, 10.2), (0.4, -3.2, 12.9), (-2.5, 1.0, 13.2), (3.2, 1.8, 12.3), (4.7, 2.4, 7.9),
                 (-5.9, -1.0, 9.6), (0.9, 0.6, 14.5)]
        for i, (x, y, z) in enumerate(spots):
            m.box(f"fruit{i}", size=(0.9, 0.9, 0.9), at=(x, y, z), role="fruit", chamfer=0.15)
    return m


def round_tree():
    return tree("RoundTree", LEAF, LEAF_DARK)


def blossom_tree():
    # Arbre en fleurs : feuillage rose de la Prairie, bouquets blancs
    return tree("BlossomTree", PINK, "#E85FBE", fruit=WARM_WHITE)


def flower(m, name, x, y, height, petal, heart="heart"):
    m.beam(f"{name}_stem", start=(x, y, 0), end=(x, y, height), role="stem", width=0.22)
    m.box(f"{name}_leaf", size=(0.7, 0.3, 0.25), at=(x + 0.3, y, height * 0.45), role="stem")
    m.box(f"{name}_petal", size=(1.1, 1.1, 0.45), at=(x, y, height + 0.2), role=petal, chamfer=0.12)
    m.box(f"{name}_heart", size=(0.5, 0.5, 0.3), at=(x, y, height + 0.55), role=heart)


def flower_roles(m):
    m.palette(
        stem=dict(color=LEAF_DARK, noise=0.02, shade=0.1, studs=False),
        pink=dict(color=PINK, noise=0.02, shade=0.1, top=0.12, studs=False),
        yellow=dict(color=YELLOW, noise=0.02, shade=0.1, top=0.12, studs=False),
        white=dict(color=WARM_WHITE, noise=0.02, shade=0.08, studs=False),
        heart=dict(color="#E8A51E", noise=0.02, studs=False),
        heart_pink=dict(color=BLOSSOM, noise=0.02, studs=False),
    )


def flower_patch():
    # Massif : touffe d'herbe basse et sept fleurs de trois couleurs, hauteurs variées
    m = new("FlowerPatch")
    flower_roles(m)
    m.palette(grass=dict(color=LEAF, noise=0.025, shade=0.12, top=0.14))
    m.box("mound", size=(5.0, 4.0, 0.5), at=(0, 0, 0.25), role="grass", chamfer=0.2)
    m.box("mound_b", size=(2.6, 2.2, 0.4), at=(1.8, 1.4, 0.2), role="grass", chamfer=0.15)
    blades = [(-2.0, -1.2, 1.1), (-1.5, 1.4, 0.9), (0.2, -1.6, 1.3), (1.9, -0.9, 1.0), (2.4, 1.9, 0.8), (0.4, 1.7, 1.2)]
    for i, (x, y, h) in enumerate(blades):
        m.box(f"blade{i}", size=(0.35, 0.35, h), at=(x, y, 0.4 + h / 2), role="stem", taper=0.6)
    flowers = [(-1.3, -0.3, 1.9, "pink", "heart"), (0.1, 0.4, 2.5, "yellow", "heart_pink"),
               (1.4, -0.4, 1.7, "white", "heart"), (-0.4, -1.3, 1.4, "yellow", "heart_pink"),
               (1.1, 1.2, 2.1, "pink", "heart"), (-1.6, 1.0, 1.5, "white", "heart"), (2.6, 1.0, 1.3, "pink", "heart")]
    for i, (x, y, h, petal, heart) in enumerate(flowers):
        flower(m, f"f{i}", x, y, h + 0.4, petal, heart)
    return m


def bush():
    # Buisson fleuri : trois masses de feuillage, fleurs roses et jaunes posées dessus
    m = new("Bush")
    leaf_roles(m, LEAF, LEAF_DARK)
    flower_roles(m)
    m.box("main", size=(4.6, 3.8, 2.6), at=(0, 0, 1.3), role="leaf_dark", chamfer=0.6)
    m.box("upper", size=(3.0, 2.6, 1.4), at=(0.4, -0.1, 3.1), role="leaf", chamfer=0.45)
    m.box("side", size=(2.4, 2.4, 1.8), at=(-2.7, 0.8, 0.9), role="leaf", chamfer=0.45)
    m.box("side_b", size=(1.8, 1.8, 1.3), at=(2.8, -0.9, 0.65), role="leaf_dark", chamfer=0.35)
    dots = [(1.2, -1.9, 1.8, "pink"), (-1.0, -1.9, 1.2, "yellow"), (0.9, -0.3, 3.8, "pink"), (-0.4, 0.7, 3.8, "yellow"),
            (-2.9, -0.4, 1.4, "pink"), (2.3, 0.6, 1.9, "yellow"), (-1.9, 1.9, 1.5, "pink"), (0.6, 1.9, 1.9, "pink")]
    for i, (x, y, z, role) in enumerate(dots):
        m.box(f"dot{i}", size=(0.6, 0.6, 0.4), at=(x, y, z), role=role, chamfer=0.1)
    return m


def rock():
    # Rocher : trois blocs de pierre taillés, mousse sur le dessus, deux touffes au pied
    m = new("Rock")
    m.palette(
        stone=dict(color="#AEB4BF", noise=0.03, shade=0.16, top=0.16),
        stone_dark=dict(color="#959BA8", noise=0.03, shade=0.16, top=0.12),
        moss=dict(color=LEAF, noise=0.025, shade=0.1, top=0.14),
        tuft=dict(color=LEAF_DARK, noise=0.02, studs=False),
    )
    m.box("big", size=(4.6, 3.8, 3.0), at=(0, 0, 1.5), role="stone", chamfer=0.5, taper=(0.8, 0.85), shear=(0.3, 0.1))
    m.box("mid", size=(2.8, 2.6, 1.8), at=(2.9, 0.9, 0.9), role="stone_dark", chamfer=0.35, taper=0.8)
    m.box("small", size=(1.8, 1.6, 1.1), at=(-2.6, -1.3, 0.55), role="stone_dark", chamfer=0.25, taper=0.85)
    m.box("moss", size=(3.0, 2.6, 0.4), at=(0.4, 0.15, 3.1), role="moss", chamfer=0.15)
    m.box("moss_drip", size=(0.9, 0.5, 1.0), at=(0.9, -1.4, 2.6), role="moss")
    m.box("moss_mid", size=(1.5, 1.4, 0.3), at=(2.9, 0.9, 1.9), role="moss", chamfer=0.1)
    for i, (x, y, h) in enumerate([(-1.2, -2.3, 1.0), (-0.7, -2.5, 0.7), (3.4, -0.9, 0.9), (1.6, 2.4, 0.8)]):
        m.box(f"tuft{i}", size=(0.35, 0.35, h), at=(x, y, h / 2), role="tuft", taper=0.6)
    return m


def fence():
    # Barrière : travée de 8 studs, deux poteaux à chapeau, deux lisses, comme les clôtures des plots
    m = new("Fence")
    m.palette(
        rail=dict(color=WOOD, noise=0.03, shade=0.12, top=0.12, streaks=("#9A8250", 0.3, "u")),
        post=dict(color=WOOD_DARK, noise=0.03, shade=0.15, top=0.12, streaks=("#5A3414", 0.3, "v")),
    )
    for i, x in enumerate((-4.0, 4.0)):
        m.box(f"post{i}", size=(1.0, 1.0, 3.4), at=(x, 0, 1.7), role="post", chamfer=0.12)
        m.box(f"cap{i}", size=(1.4, 1.4, 0.4), at=(x, 0, 3.6), role="post", chamfer=0.1)
    m.box("rail_top", size=(8.0, 0.5, 0.7), at=(0, 0, 2.6), role="rail", chamfer=0.08)
    m.box("rail_low", size=(8.0, 0.5, 0.7), at=(0, 0, 1.2), role="rail", chamfer=0.08)
    m.beam("brace", start=(-3.6, -0.1, 0.9), end=(3.6, -0.1, 2.9), role="rail", width=0.5, depth=0.3)
    return m


HUB_Z = 16.2  # hauteur de l'axe des ailes du moulin
HUB_Y = -5.2  # l'axe sort de la façade (le moulin regarde -Y)


def windmill():
    # Moulin à vent, repère de la Prairie : tour de pierre à huit pans qui s'affine, soubassement,
    # ceinture de bois, toit rouge pointu, porte et fenêtres en relief, axe des ailes en façade
    m = new("Windmill")
    m.palette(
        wall=dict(color=WARM_WHITE, noise=0.025, shade=0.14, top=0.1),
        base=dict(color="#AEB4BF", noise=0.03, shade=0.16, top=0.14),
        wood=dict(color=WOOD_DARK, noise=0.03, shade=0.15, top=0.12, streaks=("#5A3414", 0.3, "v")),
        plank=dict(color=WOOD, noise=0.03, shade=0.12, top=0.12, streaks=("#9A8250", 0.3, "v")),
        roof=dict(color=RED, noise=0.025, shade=0.16, top=0.1),
        roof_trim=dict(color="#D42A3C", noise=0.025, shade=0.14),
        glass=dict(color="#2E9BFF", noise=0.02, studs=False),
        gold=dict(color=YELLOW, noise=0.02, shade=0.1, studs=False),
        leaf=dict(color=LEAF, noise=0.025, shade=0.12, top=0.14),
    )
    m.prism("base", radius=6.4, height=2.4, at=(0, 0, 1.2), role="base", sides=8, taper=0.94, turn=22.5)
    m.prism("tower", radius=5.6, height=15.0, at=(0, 0, 9.9), role="wall", sides=8, taper=0.72, turn=22.5)
    m.prism("belt", radius=4.9, height=0.9, at=(0, 0, 10.6), role="wood", sides=8, turn=22.5)
    m.prism("gallery", radius=4.6, height=0.8, at=(0, 0, 17.6), role="wood", sides=8, turn=22.5)
    m.prism("roof_skirt", radius=5.4, height=0.8, at=(0, 0, 18.4), role="roof_trim", sides=8, turn=22.5)
    m.prism("roof", radius=5.0, height=6.4, at=(0, 0, 22.0), role="roof", sides=8, taper=0.12, turn=22.5)
    m.box("finial", size=(0.6, 0.6, 1.4), at=(0, 0, 25.8), role="gold", chamfer=0.1)
    # Porte et auvent
    m.box("door_frame", size=(3.4, 0.6, 5.0), at=(0, -5.45, 2.5), role="wood", chamfer=0.12)
    m.box("door", size=(2.4, 0.4, 4.2), at=(0, -5.7, 2.1), role="plank")
    m.box("door_knob", size=(0.35, 0.3, 0.35), at=(0.7, -5.9, 2.2), role="gold")
    m.box("awning", size=(4.2, 1.6, 0.5), at=(0, -6.0, 5.2), role="roof", slope=(0, 0.7), chamfer=0.08)
    m.box("step", size=(4.0, 1.6, 0.5), at=(0, -6.5, 0.25), role="base", chamfer=0.1)
    # Fenêtres : une ronde sous l'axe, deux sur les côtés
    m.box("window_frame", size=(2.2, 0.5, 2.2), at=(0, -4.75, 12.6), role="wood", chamfer=0.1)
    m.box("window", size=(1.4, 0.4, 1.4), at=(0, -4.95, 12.6), role="glass")
    for name, x in (("win_R", 4.75), ("win_L", -4.75)):
        s = 1 if x > 0 else -1
        m.box(f"{name}_frame", size=(0.5, 2.0, 2.4), at=(x, 0, 7.0), role="wood", chamfer=0.1)
        m.box(f"{name}_glass", size=(0.4, 1.2, 1.6), at=(x + s * 0.2, 0, 7.0), role="glass")
        m.box(f"{name}_box", size=(0.9, 2.2, 0.5), at=(x + s * 0.45, 0, 5.6), role="plank")
        m.box(f"{name}_flowers", size=(0.7, 1.9, 0.4), at=(x + s * 0.45, 0, 6.0), role="roof")
    # Axe des ailes : console en bois qui sort de la façade
    m.beam("axle", start=(0, -3.6, HUB_Z), end=(0, HUB_Y + 0.5, HUB_Z), role="wood", width=1.2)
    m.box("axle_plate", size=(2.4, 0.5, 2.4), at=(0, -4.1, HUB_Z), role="plank", chamfer=0.12)
    # Lierre au pied
    for i, (x, y, w, h) in enumerate([(3.6, -4.6, 2.2, 1.8), (-4.4, -3.9, 2.0, 1.3), (4.9, 3.0, 2.2, 1.5)]):
        m.box(f"ivy{i}", size=(w, w, h), at=(x, y, h / 2), role="leaf", chamfer=0.35)
    return m


def windmill_blades():
    # Ailes du moulin : moyeu, quatre bras en bois, voiles blanches à lattes. Modèle centré sur le
    # moyeu (origine) : en jeu il tourne autour de son axe avant-arrière
    m = new("WindmillBlades")
    m.palette(
        wood=dict(color=WOOD_DARK, noise=0.03, shade=0.12, streaks=("#5A3414", 0.3, "v"), studs=False),
        sail=dict(color=WARM_WHITE, noise=0.02, shade=0.08),
        slat=dict(color=WOOD, noise=0.03, shade=0.1, studs=False),
        gold=dict(color=YELLOW, noise=0.02, shade=0.1, studs=False),
    )
    m.box("hub", size=(1.8, 1.2, 1.8), at=(0, 0, 0), role="wood", chamfer=0.25)
    m.box("hub_cap", size=(1.0, 0.5, 1.0), at=(0, -0.8, 0), role="gold", chamfer=0.15)
    length, sail_w = 10.4, 2.8
    for k in range(4):
        a = math.radians(90 * k + 12)
        ux, uz = math.cos(a), math.sin(a)  # le long du bras
        vx, vz = -uz, ux  # côté de la voile
        m.beam(f"arm{k}", start=(ux * 0.6, 0, uz * 0.6), end=(ux * length, 0, uz * length), role="wood", width=0.5,
               solo=True)
        cx, cz = ux * (length * 0.6) + vx * (sail_w / 2 + 0.2), uz * (length * 0.6) + vz * (sail_w / 2 + 0.2)
        m.box(f"sail{k}", size=(length * 0.72, 0.25, sail_w), at=(cx, 0.05, cz), role="sail",
              rot=(0, -math.degrees(a), 0), solo=True)
        for j in range(4):
            d = length * (0.3 + 0.2 * j)
            sx, sz = ux * d, uz * d
            m.beam(f"slat{k}_{j}", start=(sx, -0.12, sz), end=(sx + vx * (sail_w + 0.3), -0.12, sz + vz * (sail_w + 0.3)),
                   role="slat", width=0.3, depth=0.25, solo=True)
    return m


BUILDERS = {
    "RoundTree": round_tree,
    "BlossomTree": blossom_tree,
    "Bush": bush,
    "FlowerPatch": flower_patch,
    "Rock": rock,
    "Fence": fence,
    "Windmill": windmill,
    "WindmillBlades": windmill_blades,
}
