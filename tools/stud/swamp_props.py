# Props du Marais au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/swamp_props.py", encoding="utf-8").read()); m = BUILDERS["Willow"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (vase, saules, eau trouble).
# Les props vont dans ServerStorage/Assets/Props/Swamp, pivot au sol.

import math

MOSS, MOSS_DARK = "#5E7F4A", "#527242"
MUD, MUD_DARK = "#5A4A3A", "#463A2E"
WILLOW, WILLOW_DARK, WILLOW_LIGHT = "#7FA05A", "#5F8246", "#9DBF6E"
WATER, WATER_DEEP = "#3E7F6B", "#2F6657"
LILY, LILY_FLOWER = "#4CE05A", "#FF7BD5"
REED, CATTAIL = "#8FA65A", "#76461C"
WOOD, WOOD_DARK, DEAD_WOOD, DEAD_WOOD_DARK = "#B39A62", "#76461C", "#8A7A6A", "#6A5C4E"
GLOW, WARM_WHITE, RED = "#FFD23F", "#FFF8EC", "#FF3B4E"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def roles(m):
    m.palette(
        moss=dict(color=MOSS, noise=0.025, shade=0.12, top=0.12),
        mud=dict(color=MUD, noise=0.03, shade=0.14, top=0.1),
        mud_dark=dict(color=MUD_DARK, noise=0.03, shade=0.14),
        trunk=dict(color=MUD, noise=0.03, shade=0.15, top=0.1, streaks=(MUD_DARK, 0.3, "v")),
        leaf=dict(color=WILLOW, noise=0.025, shade=0.14, top=0.12),
        leaf_dark=dict(color=WILLOW_DARK, noise=0.025, shade=0.14, top=0.1),
        leaf_light=dict(color=WILLOW_LIGHT, noise=0.025, shade=0.12, studs=False),
        strand=dict(color=WILLOW_DARK, noise=0.025, studs=False),
        water=dict(color=WATER, noise=0.02, shade=0.0, studs=False),
        water_deep=dict(color=WATER_DEEP, noise=0.02, studs=False),
        lily=dict(color=LILY, noise=0.02, shade=0.08, studs=False),
        lily_flower=dict(color=LILY_FLOWER, noise=0.02, studs=False),
        reed=dict(color=REED, noise=0.02, studs=False),
        cattail=dict(color=CATTAIL, noise=0.02, studs=False),
        plank=dict(color=WOOD, noise=0.03, shade=0.14, top=0.1, streaks=(WOOD_DARK, 0.25, "h")),
        post=dict(color=WOOD_DARK, noise=0.03, shade=0.14),
        dead=dict(color=DEAD_WOOD, noise=0.03, shade=0.16, top=0.1, streaks=(DEAD_WOOD_DARK, 0.3, "v")),
        dead_dark=dict(color=DEAD_WOOD_DARK, noise=0.03, shade=0.14),
        glow=dict(color=GLOW, noise=0.0, shade=0.0, studs=False),
        cap=dict(color=RED, noise=0.02, shade=0.12, studs=False),
        stem=dict(color=WARM_WHITE, noise=0.02, studs=False),
    )


def willow():
    # Saule pleureur : tronc trapu et tordu, houppier large, longs rideaux de feuilles qui tombent
    m = new("Willow")
    roles(m)
    m.box("foot", size=(3.4, 3.2, 1.4), at=(0, 0, 0.7), role="trunk", taper=0.7, chamfer=0.25)
    m.beam("trunk_a", start=(0, 0, 1.0), end=(0.8, 0.2, 5.4), role="trunk", width=2.2, taper=0.85)
    m.beam("trunk_b", start=(0.8, 0.2, 5.2), end=(0.2, -0.2, 9.0), role="trunk", width=1.9, taper=0.8)
    m.beam("branch_a", start=(0.6, 0, 7.0), end=(4.6, 0.8, 10.2), role="trunk", width=1.0, taper=0.7)
    m.beam("branch_b", start=(0.5, 0, 6.6), end=(-4.2, -0.8, 9.8), role="trunk", width=1.0, taper=0.7)
    m.box("crown", size=(12.0, 11.0, 3.6), at=(0.2, 0, 11.4), role="leaf", chamfer=1.4)
    m.box("crown_top", size=(8.0, 7.4, 2.2), at=(0.4, -0.2, 14.0), role="leaf_dark", chamfer=0.9, taper=0.85)
    m.box("crown_tip", size=(4.4, 4.0, 1.2), at=(0.2, 0.2, 15.6), role="leaf", chamfer=0.5, taper=0.8)
    # Rideaux : rubans qui tombent tout autour du houppier, de longueurs inégales
    n = 16
    for i in range(n):
        a = math.radians(i * 360 / n + 7)
        rx, ry = 5.75, 5.25
        x, y = math.cos(a) * rx, math.sin(a) * ry
        length = 6.0 + 2.6 * ((i * 5) % 4) / 3
        role = ("strand", "leaf_light", "leaf_dark")[i % 3]
        wide = abs(math.cos(a)) < 0.7
        size = (1.3, 0.5, length) if wide else (0.5, 1.3, length)
        m.box(f"strand{i}", size=size, at=(x + 0.2, y, 10.4 - length / 2), role=role)
    return m


def reeds():
    # Roseaux : touffe de tiges droites, massettes brunes au sommet, pied dans une flaque
    m = new("Reeds")
    roles(m)
    m.box("puddle", size=(4.6, 3.8, 0.3), at=(0, 0, 0.15), role="water", chamfer=0.1)
    m.box("mud", size=(3.0, 2.4, 0.5), at=(0, 0, 0.3), role="mud", chamfer=0.15)
    stems = [(-1.0, -0.6, 5.2, True), (-0.4, 0.5, 6.4, True), (0.3, -0.3, 4.6, False), (0.9, 0.6, 5.8, True),
             (1.2, -0.7, 4.0, False), (-1.2, 0.4, 3.6, False), (0.0, 0.9, 4.4, True), (-0.6, -0.9, 3.2, False)]
    for i, (x, y, h, head) in enumerate(stems):
        lean = 0.25 * (1 if i % 2 else -1)
        m.beam(f"stem{i}", start=(x, y, 0.4), end=(x + lean, y + lean * 0.5, h), role="reed", width=0.38, taper=0.6)
        if head:
            m.box(f"head{i}", size=(0.6, 0.6, 1.4), at=(x + lean, y + lean * 0.5, h + 0.3), role="cattail", chamfer=0.12)
    return m


def lily_pond():
    # Mare à nénuphars : flaque d'eau trouble bordée de vase, feuilles rondes posées dessus, une fleur
    m = new("LilyPond")
    roles(m)
    m.box("rim", size=(7.0, 5.4, 0.5), at=(0, 0, 0.25), role="mud", chamfer=0.2)
    m.box("water", size=(5.8, 4.2, 0.25), at=(0, 0, 0.5), role="water")
    m.box("deep", size=(3.0, 2.0, 0.15), at=(0.4, -0.2, 0.6), role="water_deep")
    pads = [(-1.6, 0.8, 0.9), (0.2, 1.0, 0.7), (1.7, 0.4, 0.8), (-0.6, -1.0, 0.75), (1.4, -1.1, 0.6)]
    for i, (x, y, r) in enumerate(pads):
        m.prism(f"pad{i}", radius=r, height=0.2, at=(x, y, 0.75), role="lily", sides=8, turn=22.5)
    m.box("flower", size=(0.9, 0.9, 0.5), at=(-1.6, 0.8, 1.05), role="lily_flower", chamfer=0.15)
    m.box("flower_heart", size=(0.4, 0.4, 0.4), at=(-1.6, 0.8, 1.35), role="glow")
    m.box("flower_b", size=(0.7, 0.7, 0.4), at=(1.4, -1.1, 1.0), role="lily_flower", chamfer=0.12)
    for i, (x, y, h) in enumerate([(-3.0, -2.0, 1.6), (-2.7, -2.3, 1.1), (3.1, 2.0, 1.4)]):
        m.box(f"tuft{i}", size=(0.35, 0.35, h), at=(x, y, 0.4 + h / 2), role="reed", taper=0.5)
    return m


def dock():
    # Ponton : planches inégales sur quatre pieux, un pieu plus haut avec une lanterne
    m = new("Dock")
    roles(m)
    for i, (x, y) in enumerate([(-3.0, -1.3), (3.0, -1.3), (-3.0, 1.3), (3.0, 1.3)]):
        m.box(f"post{i}", size=(0.8, 0.8, 2.0 if i != 1 else 5.0), at=(x, y, 1.0 if i != 1 else 2.5), role="post", chamfer=0.1)
    m.box("beam_a", size=(6.8, 0.5, 0.5), at=(0, -1.3, 1.5), role="post")
    m.box("beam_b", size=(6.8, 0.5, 0.5), at=(0, 1.3, 1.5), role="post")
    for i in range(7):
        x = -3.0 + i * 1.0
        m.box(f"plank{i}", size=(0.9, 3.4 + 0.3 * (i % 3), 0.4), at=(x, 0.1 * (1 if i % 2 else -1), 1.92), role="plank")
    m.beam("arm", start=(3.0, -1.3, 4.8), end=(3.0, -2.4, 4.8), role="post", width=0.35)
    m.box("lantern_top", size=(0.9, 0.9, 0.4), at=(3.0, -2.4, 4.45), role="post")
    m.box("lantern", size=(0.7, 0.7, 0.9), at=(3.0, -2.4, 3.85), role="glow")
    m.box("lantern_base", size=(0.9, 0.9, 0.25), at=(3.0, -2.4, 3.3), role="post")
    return m


def mossy_stump():
    # Souche moussue : souche creuse, racines, champignons rouges, tapis de mousse
    m = new("MossyStump")
    roles(m)
    m.prism("stump", radius=2.0, height=2.4, at=(0, 0, 1.2), role="trunk", sides=8, taper=0.85, turn=22.5)
    m.prism("ring", radius=1.3, height=0.2, at=(0, 0, 2.45), role="mud_dark", sides=8, turn=22.5)
    m.box("moss_top", size=(1.8, 1.2, 0.35), at=(-0.5, 0.5, 2.55), role="moss", chamfer=0.1)
    for i, (dx, dy) in enumerate([(2.0, 0.4), (-1.9, 0.9), (0.4, -2.0), (-0.8, -1.8)]):
        m.box(f"root{i}", size=(1.4, 1.2, 1.2), at=(dx, dy, 0.6), role="trunk", taper=0.45, chamfer=0.15)
    m.box("moss_side", size=(1.4, 0.5, 1.2), at=(0.6, -1.8, 1.7), role="moss")
    for i, (x, y, h, r) in enumerate([(2.6, -1.2, 1.2, 0.8), (3.2, -0.4, 0.8, 0.6), (-2.6, -0.6, 1.0, 0.7)]):
        m.box(f"mstem{i}", size=(r * 0.5, r * 0.5, h), at=(x, y, h / 2), role="stem")
        m.box(f"mcap{i}", size=(r * 1.6, r * 1.6, r * 0.7), at=(x, y, h + r * 0.3), role="cap", chamfer=r * 0.25, taper=0.8)
    return m


def bare_tree():
    # Arbre mort : tronc gris tordu, branches nues en fourche, lambeaux de mousse qui pendent
    m = new("BareTree")
    roles(m)
    m.box("foot", size=(2.6, 2.4, 1.2), at=(0, 0, 0.6), role="dead_dark", taper=0.7, chamfer=0.2)
    m.beam("trunk_a", start=(0, 0, 0.9), end=(-0.6, 0.2, 5.0), role="dead", width=1.7, taper=0.85)
    m.beam("trunk_b", start=(-0.6, 0.2, 4.8), end=(0.4, 0, 8.6), role="dead", width=1.4, taper=0.8)
    limbs = [((0.2, 0, 7.6), (4.2, 0.6, 11.4), 0.9), ((0.0, 0, 7.0), (-3.8, -0.8, 10.6), 0.9), ((0.4, 0, 8.4), (0.8, 3.0, 12.6), 0.8),
             ((-0.4, 0.1, 5.4), (-3.4, 1.6, 7.4), 0.7), ((0.3, 0, 8.4), (1.2, -2.6, 11.8), 0.7)]
    for i, (a, b, w) in enumerate(limbs):
        m.beam(f"limb{i}", start=a, end=b, role="dead", width=w, taper=0.5)
        tip = (b[0] + (b[0] - a[0]) * 0.3, b[1] + (b[1] - a[1]) * 0.3, b[2] + 1.6)
        m.beam(f"twig{i}", start=b, end=tip, role="dead_dark", width=w * 0.5, taper=0.4)
        m.box(f"moss{i}", size=(0.5, 0.5, 2.0 + 0.5 * (i % 2)), at=(b[0], b[1], b[2] - 1.2 - 0.25 * (i % 2)), role="strand")
    return m


def lantern_tree():
    # Repère du Marais : arbre mort géant aux racines en arceaux, branches nues où pendent des
    # lanternes-lucioles, lambeaux de mousse, mare à nénuphars au pied. Regarde le couloir (-Y).
    m = new("LanternTree")
    roles(m)
    m.prism("root", radius=5.4, height=2.6, at=(0, 0, 1.3), role="dead_dark", sides=8, taper=0.8, turn=22.5)
    m.prism("trunk", radius=4.0, height=11.0, at=(0, 0, 7.6), role="dead", sides=8, taper=0.72, turn=22.5)
    m.prism("neck", radius=2.9, height=4.0, at=(0.4, 0, 14.6), role="dead", sides=8, taper=0.8, turn=22.5)
    m.prism("knot", radius=3.5, height=0.8, at=(0, 0, 9.0), role="dead_dark", sides=8, turn=22.5)
    for i, (dx, dy) in enumerate([(5.4, 1.2), (-5.2, 2.0), (1.4, -5.6), (-2.4, 5.0), (-4.6, -3.4), (4.4, -3.6)]):
        m.beam(f"rootarm{i}", start=(dx * 0.5, dy * 0.5, 3.4), end=(dx * 1.25, dy * 1.25, 0.6), role="dead_dark", width=1.7, taper=0.6)
    # Creux éclairé dans le tronc
    m.box("hollow", size=(2.4, 0.5, 3.6), at=(0.2, -3.75, 6.0), role="dead_dark", chamfer=0.2)
    m.box("hollow_glow", size=(1.5, 0.4, 2.6), at=(0.2, -3.95, 5.9), role="glow")
    limbs = [(10, 10.0, 21.0), (70, 9.0, 23.5), (130, 10.5, 20.0), (190, 9.5, 22.5), (250, 10.0, 20.5), (310, 9.0, 23.0)]
    for i, (deg, reach, top) in enumerate(limbs):
        a = math.radians(deg)
        ex, ey = math.cos(a) * reach, math.sin(a) * reach
        mx, my, mz = ex * 0.55, ey * 0.55, 15.0 + (top - 15.0) * 0.75
        m.beam(f"limb{i}_a", start=(math.cos(a) * 1.4, math.sin(a) * 1.4, 15.0), end=(mx, my, mz), role="dead", width=1.8, taper=0.7)
        m.beam(f"limb{i}_b", start=(mx, my, mz), end=(ex, ey, top), role="dead", width=1.2, taper=0.5)
        m.beam(f"twig{i}", start=(ex, ey, top), end=(ex * 1.12 - ey * 0.1, ey * 1.12 + ex * 0.1, top + 2.4), role="dead_dark", width=0.6, taper=0.4)
        m.beam(f"fork{i}", start=(mx, my, mz), end=(mx - ey * 0.25, my + ex * 0.25, mz + 3.0), role="dead_dark", width=0.7, taper=0.4)
        # Lanterne-luciole au bout d'un fil
        lx, ly = ex * 0.86, ey * 0.86
        hang = 3.0 + 1.2 * (i % 2)
        lz = mz + (top - mz) * 0.7
        m.box(f"wire{i}", size=(0.25, 0.25, hang), at=(lx, ly, lz - hang / 2), role="post")
        m.box(f"lamp_top{i}", size=(1.3, 1.3, 0.4), at=(lx, ly, lz - hang - 0.1), role="post")
        m.box(f"lamp{i}", size=(1.0, 1.0, 1.3), at=(lx, ly, lz - hang - 0.9), role="glow")
        m.box(f"lamp_base{i}", size=(1.3, 1.3, 0.3), at=(lx, ly, lz - hang - 1.65), role="post")
        # Lambeau de mousse
        sx, sy = ex * 0.6, ey * 0.6
        m.box(f"moss{i}", size=(0.6, 0.6, 3.4 + (i % 3)), at=(sx, sy, mz - 1.6 - (i % 3) * 0.5), role="strand")
    m.box("top_stub", size=(2.0, 2.0, 3.0), at=(0.6, 0, 18.0), role="dead_dark", taper=0.4, chamfer=0.2)
    # Mare à nénuphars devant l'arbre
    px, py = 6.5, -8.5
    m.box("pond_rim", size=(11.0, 7.0, 0.6), at=(px, py, 0.3), role="mud", chamfer=0.25)
    m.box("pond", size=(9.4, 5.4, 0.3), at=(px, py, 0.6), role="water")
    m.box("pond_deep", size=(5.0, 2.6, 0.2), at=(px + 0.4, py - 0.2, 0.72), role="water_deep")
    for i, (dx, dy, r) in enumerate([(-2.6, 1.0, 1.0), (0.4, 1.4, 0.8), (2.8, 0.2, 0.9), (-1.0, -1.4, 0.8)]):
        m.prism(f"pad{i}", radius=r, height=0.2, at=(px + dx, py + dy, 0.85), role="lily", sides=8, turn=22.5)
    m.box("pad_flower", size=(0.9, 0.9, 0.5), at=(px - 2.6, py + 1.0, 1.15), role="lily_flower", chamfer=0.15)
    for i, (dx, dy, h) in enumerate([(-5.0, 2.4, 3.4), (-4.6, 2.8, 2.6), (5.0, -2.4, 3.0), (4.6, -2.8, 2.2), (-5.3, 1.9, 2.0)]):
        m.box(f"reed{i}", size=(0.4, 0.4, h), at=(px + dx, py + dy, 0.5 + h / 2), role="reed", taper=0.6)
        if i % 2 == 0:
            m.box(f"reed_head{i}", size=(0.6, 0.6, 1.2), at=(px + dx, py + dy, 0.5 + h + 0.3), role="cattail", chamfer=0.1)
    return m


BUILDERS = {
    "Willow": willow,
    "Reeds": reeds,
    "LilyPond": lily_pond,
    "Dock": dock,
    "MossyStump": mossy_stump,
    "BareTree": bare_tree,
    "LanternTree": lantern_tree,
}
