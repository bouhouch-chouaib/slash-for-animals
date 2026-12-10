# Props de la Savane au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/savanna_props.py", encoding="utf-8").read()); m = BUILDERS["Acacia"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (sol doré, murs ocre, acacias).
# Les props vont dans ServerStorage/Assets/Props/Savanna, pivot au sol.

import math

GOLD, GOLD_DARK, STRAW = "#F2C14E", "#E6B03E", "#F7D98B"
OCHRE, OCHRE_DARK, SANDSTONE = "#C9783A", "#A85F2A", "#D98C4A"
ACACIA, ACACIA_DARK = "#5E9E3A", "#4A8530"
WOOD, WOOD_DARK, WARM_WHITE = "#B39A62", "#76461C", "#FFF8EC"
BLUE, BLUE_DARK = "#2E9BFF", "#1F6FD1"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def wood_roles(m):
    m.palette(
        trunk=dict(color=WOOD_DARK, noise=0.03, shade=0.15, top=0.12, streaks=("#5A3414", 0.3, "v")),
        leaf=dict(color=ACACIA, noise=0.025, shade=0.14, top=0.14),
        leaf_dark=dict(color=ACACIA_DARK, noise=0.025, shade=0.14, top=0.1),
    )


def acacia():
    # Acacia : tronc fin penché qui se divise en trois branches, feuillage en plateaux larges et plats
    m = new("Acacia")
    wood_roles(m)
    m.box("foot", size=(2.0, 2.0, 1.0), at=(0, 0, 0.5), role="trunk", taper=0.7, chamfer=0.15)
    m.beam("trunk", start=(0, 0, 0.6), end=(1.0, 0.3, 6.6), role="trunk", width=1.3, taper=0.8)
    m.beam("branch_a", start=(1.0, 0.3, 6.2), end=(4.6, 0.8, 10.4), role="trunk", width=0.9, taper=0.7)
    m.beam("branch_b", start=(1.0, 0.3, 6.2), end=(-3.2, -0.6, 10.0), role="trunk", width=0.9, taper=0.7)
    m.beam("branch_c", start=(1.0, 0.3, 6.4), end=(1.4, 3.4, 11.4), role="trunk", width=0.8, taper=0.7)
    m.box("pad_main", size=(13.0, 10.0, 1.5), at=(0.8, 0.6, 11.4), role="leaf", chamfer=0.5)
    m.box("pad_under", size=(9.0, 7.0, 0.8), at=(0.8, 0.6, 10.4), role="leaf_dark", chamfer=0.3)
    m.box("pad_top", size=(8.0, 6.0, 1.2), at=(1.6, 1.0, 12.7), role="leaf", chamfer=0.45)
    m.box("pad_side", size=(5.0, 4.4, 1.2), at=(-5.4, -2.2, 10.6), role="leaf_dark", chamfer=0.4)
    m.box("pad_side_b", size=(4.4, 4.0, 1.1), at=(6.6, 3.4, 12.3), role="leaf_dark", chamfer=0.4)
    m.box("pad_tip", size=(3.6, 3.0, 0.9), at=(2.0, 1.2, 13.7), role="leaf_dark", chamfer=0.3)
    return m


def termite_mound():
    # Termitière : cheminées d'argile ocre accolées, de hauteurs inégales, trous sombres
    m = new("TermiteMound")
    m.palette(
        clay=dict(color=OCHRE, noise=0.03, shade=0.18, top=0.16),
        clay_dark=dict(color=OCHRE_DARK, noise=0.03, shade=0.16, top=0.12),
        hole=dict(color="#5A3414", noise=0.02, studs=False),
        grass=dict(color=GOLD_DARK, noise=0.02, studs=False),
    )
    m.box("base", size=(5.0, 4.4, 1.6), at=(0, 0, 0.8), role="clay_dark", chamfer=0.4, taper=0.85)
    m.box("main", size=(3.0, 2.8, 5.6), at=(0.2, 0.1, 3.9), role="clay", chamfer=0.35, taper=0.6)
    m.box("main_tip", size=(1.5, 1.4, 1.5), at=(0.2, 0.1, 7.2), role="clay", chamfer=0.2, taper=0.6)
    m.box("spire_a", size=(2.0, 2.0, 3.6), at=(-1.7, 0.7, 2.9), role="clay_dark", chamfer=0.25, taper=0.55)
    m.box("spire_b", size=(1.7, 1.7, 2.6), at=(1.8, -0.8, 2.5), role="clay", chamfer=0.2, taper=0.55)
    m.box("spire_c", size=(1.3, 1.3, 1.8), at=(0.6, 1.6, 2.2), role="clay_dark", chamfer=0.15, taper=0.6)
    for i, (x, y, z, w, h) in enumerate([(0.2, -1.2, 3.2, 0.7, 0.9), (-0.3, -1.05, 5.0, 0.5, 0.6), (1.8, -1.55, 2.2, 0.5, 0.6)]):
        m.box(f"hole{i}", size=(w, 0.3, h), at=(x, y, z), role="hole")
    for i, (x, y, h) in enumerate([(-2.6, -1.9, 1.3), (-2.2, -2.2, 0.9), (2.7, 1.6, 1.1), (2.3, -2.2, 0.8)]):
        m.box(f"tuft{i}", size=(0.35, 0.35, h), at=(x, y, h / 2), role="grass", taper=0.5)
    return m


def tall_grass():
    # Herbes hautes : touffe de brins secs, épais et inégaux, en ocre pour ressortir sur le sol doré
    m = new("TallGrass")
    m.palette(
        blade=dict(color=OCHRE, noise=0.025, shade=0.14, studs=False),
        blade_light=dict(color=GOLD_DARK, noise=0.025, shade=0.12, studs=False),
        blade_dark=dict(color=OCHRE_DARK, noise=0.025, shade=0.12, studs=False),
        base=dict(color=OCHRE, noise=0.025, shade=0.12, top=0.12),
    )
    m.box("base", size=(4.4, 3.6, 0.5), at=(0, 0, 0.25), role="base", chamfer=0.2)
    blades = [(-1.6, -0.9, 3.6, -0.5, -0.2), (-0.9, 0.7, 4.6, -0.3, 0.3), (-0.2, -0.5, 5.2, 0.1, -0.3),
              (0.5, 0.9, 4.0, 0.3, 0.4), (1.2, -0.7, 4.8, 0.5, -0.2), (1.7, 0.4, 3.4, 0.7, 0.2),
              (-1.2, 0.0, 3.0, -0.6, 0.1), (0.2, 0.2, 3.8, 0.0, 0.5), (0.9, 0.1, 2.8, 0.4, 0.0),
              (-0.5, 1.2, 3.2, -0.2, 0.6), (0.0, -1.3, 3.3, 0.1, -0.6)]
    roles = ("blade", "blade_light", "blade_dark")
    for i, (x, y, h, lx, ly) in enumerate(blades):
        m.beam(f"blade{i}", start=(x, y, 0.3), end=(x + lx, y + ly, h), role=roles[i % 3], width=0.6, taper=0.35)
    return m


def savanna_rock():
    # Rocher de grès : blocs ocre à strates, dessus plat, une touffe sèche au pied
    m = new("SavannaRock")
    m.palette(
        rock=dict(color=SANDSTONE, noise=0.03, shade=0.18, top=0.16),
        rock_dark=dict(color=OCHRE, noise=0.03, shade=0.16, top=0.12),
        band=dict(color=OCHRE_DARK, noise=0.03, shade=0.1),
        grass=dict(color=GOLD_DARK, noise=0.02, studs=False),
    )
    m.box("big", size=(5.0, 4.0, 2.6), at=(0, 0, 1.3), role="rock", chamfer=0.4, taper=(0.9, 0.9))
    m.box("band", size=(4.9, 3.9, 0.4), at=(0, 0, 1.5), role="band", chamfer=0.3)
    m.box("cap", size=(3.6, 2.8, 1.2), at=(-0.4, 0.2, 3.1), role="rock", chamfer=0.3, taper=0.85)
    m.box("mid", size=(2.8, 2.6, 1.6), at=(3.1, -0.7, 0.8), role="rock_dark", chamfer=0.3, taper=0.85)
    m.box("small", size=(1.7, 1.5, 1.0), at=(-2.9, 1.3, 0.5), role="rock_dark", chamfer=0.2, taper=0.85)
    for i, (x, y, h) in enumerate([(-1.6, -2.4, 1.4), (-1.1, -2.6, 1.0), (-2.0, -2.2, 0.8), (3.6, 1.0, 1.1)]):
        m.box(f"tuft{i}", size=(0.35, 0.35, h), at=(x, y, h / 2), role="grass", taper=0.5)
    return m


def dry_bush():
    # Arbuste épineux : branches sèches en éventail, quelques bouquets de petites feuilles
    m = new("DryBush")
    wood_roles(m)
    m.palette(twig=dict(color=WOOD, noise=0.03, shade=0.12, studs=False))
    m.box("stump", size=(1.3, 1.3, 1.0), at=(0, 0, 0.5), role="trunk", taper=0.75, chamfer=0.12)
    tips = [(2.6, 0.6, 3.4), (-2.4, 0.9, 3.0), (0.4, 2.4, 3.8), (-0.6, -2.2, 3.2), (1.6, -1.6, 4.2), (-1.6, 1.8, 4.4)]
    for i, (x, y, z) in enumerate(tips):
        m.beam(f"branch{i}", start=(0, 0, 0.8), end=(x, y, z), role="twig", width=0.45, taper=0.5)
        m.box(f"leaf{i}", size=(1.5, 1.4, 0.8), at=(x, y, z + 0.2), role="leaf" if i % 2 else "leaf_dark", chamfer=0.25)
    m.beam("thorn_a", start=(1.3, 0.3, 2.1), end=(2.2, -0.6, 2.7), role="twig", width=0.25, taper=0.3)
    m.beam("thorn_b", start=(-1.2, 0.45, 1.9), end=(-2.2, -0.3, 2.3), role="twig", width=0.25, taper=0.3)
    return m


def bones():
    # Ossements : crâne à cornes et cage thoracique à demi enfouis, blanchis par le soleil
    m = new("Bones")
    m.palette(
        bone=dict(color=WARM_WHITE, noise=0.025, shade=0.14, top=0.08, studs=False),
        bone_dark=dict(color="#E3D6BC", noise=0.025, shade=0.12, studs=False),
        hole=dict(color="#5A3414", noise=0.02, studs=False),
        sand=dict(color=GOLD, noise=0.025, shade=0.12, top=0.12),
    )
    m.box("sand", size=(6.4, 3.6, 0.4), at=(0.4, 0, 0.2), role="sand", chamfer=0.15)
    m.box("spine", size=(4.0, 0.5, 0.5), at=(1.2, 0.4, 0.6), role="bone_dark")
    for i in range(4):
        x = -0.3 + i * 1.0
        h = 2.0 - 0.2 * i
        m.beam(f"rib{i}_a", start=(x, 0.4, 0.7), end=(x, 1.5, h), role="bone", width=0.32, taper=0.7)
        m.beam(f"rib{i}_b", start=(x, 0.4, 0.7), end=(x, -0.7, h), role="bone", width=0.32, taper=0.7)
        m.beam(f"rib{i}_c", start=(x, 1.5, h), end=(x, 0.9, h + 0.6), role="bone", width=0.28, taper=0.6)
        m.beam(f"rib{i}_d", start=(x, -0.7, h), end=(x, -0.1, h + 0.6), role="bone", width=0.28, taper=0.6)
    m.box("skull", size=(1.6, 1.4, 1.2), at=(-2.2, -0.2, 0.9), role="bone", chamfer=0.2, rot=(0, 0, 25))
    m.box("snout", size=(1.1, 0.9, 0.7), at=(-3.1, -0.65, 0.65), role="bone_dark", chamfer=0.12, rot=(0, 0, 25))
    m.beam("horn_a", start=(-1.9, 0.5, 1.3), end=(-1.2, 1.5, 2.3), role="bone_dark", width=0.35, taper=0.3)
    m.beam("horn_b", start=(-1.6, -0.6, 1.3), end=(-0.6, -1.3, 2.3), role="bone_dark", width=0.35, taper=0.3)
    m.box("eye", size=(0.4, 0.3, 0.4), at=(-2.75, -0.85, 1.05), role="hole", rot=(0, 0, 25))
    return m


def baobab():
    # Baobab géant, repère de la Savane : tronc énorme à huit pans, branches trapues en couronne,
    # petits bouquets de feuilles, et un point d'eau bordé de pierres à son pied
    m = new("Baobab")
    wood_roles(m)
    m.palette(
        bark=dict(color="#9A7B5A", noise=0.03, shade=0.18, top=0.12, streaks=("#7A5E42", 0.3, "v")),
        bark_dark=dict(color="#7A5E42", noise=0.03, shade=0.16, top=0.1),
        water=dict(color=BLUE, noise=0.02, shade=0.0, studs=False),
        water_deep=dict(color=BLUE_DARK, noise=0.02, studs=False),
        rim=dict(color=SANDSTONE, noise=0.03, shade=0.16, top=0.16),
        reed=dict(color=ACACIA, noise=0.02, studs=False),
    )
    m.prism("root", radius=6.0, height=2.4, at=(0, 0, 1.2), role="bark_dark", sides=8, taper=0.85, turn=22.5)
    m.prism("trunk", radius=5.1, height=10.0, at=(0, 0, 7.2), role="bark", sides=8, taper=0.78, turn=22.5)
    m.prism("neck", radius=4.0, height=2.6, at=(0, 0, 13.4), role="bark", sides=8, taper=0.7, turn=22.5)
    m.prism("ring", radius=4.3, height=0.7, at=(0, 0, 9.4), role="bark_dark", sides=8, turn=22.5)
    for i, (dx, dy) in enumerate([(5.2, 1.0), (-4.9, 2.2), (1.2, -5.3), (-2.0, 5.0), (-4.4, -3.4)]):
        m.box(f"buttress{i}", size=(2.4, 2.4, 3.0), at=(dx, dy, 1.5), role="bark_dark", taper=0.5, chamfer=0.25)
    # Creux dans le tronc, côté couloir
    m.box("hollow", size=(2.2, 0.5, 3.4), at=(0.4, -4.6, 4.6), role="bark_dark", chamfer=0.2)
    m.box("hollow_in", size=(1.5, 0.4, 2.6), at=(0.4, -4.8, 4.5), role="trunk")
    branches = [(0, 6.5, 20.5), (60, 7.5, 19.0), (125, 6.0, 21.0), (185, 7.8, 19.5), (245, 6.4, 20.6), (305, 7.4, 18.8)]
    for i, (deg, reach, top) in enumerate(branches):
        a = math.radians(deg)
        ex, ey = math.cos(a) * reach, math.sin(a) * reach
        m.beam(f"branch{i}", start=(math.cos(a) * 1.6, math.sin(a) * 1.6, 13.6), end=(ex, ey, top), role="bark",
               width=1.7, taper=0.55)
        m.beam(f"twig{i}", start=(ex * 0.7, ey * 0.7, 13.6 + (top - 13.6) * 0.7), end=(ex * 0.9 - ey * 0.25, ey * 0.9 + ex * 0.25, top + 1.4),
               role="bark_dark", width=0.8, taper=0.5)
        m.box(f"leaf{i}", size=(4.4, 4.0, 1.6), at=(ex, ey, top + 0.6), role="leaf" if i % 2 else "leaf_dark", chamfer=0.5)
        m.box(f"leaf_top{i}", size=(2.6, 2.4, 1.0), at=(ex * 0.95, ey * 0.95, top + 1.8), role="leaf", chamfer=0.35)
    m.box("crown", size=(4.6, 4.4, 1.8), at=(0, 0, 16.0), role="leaf_dark", chamfer=0.5)
    # Point d'eau, devant et à droite du tronc
    px, py = 8.5, -6.5
    m.box("pond_rim", size=(9.0, 7.0, 0.6), at=(px, py, 0.3), role="rim", chamfer=0.25)
    m.box("pond", size=(7.4, 5.4, 0.3), at=(px, py, 0.6), role="water")
    m.box("pond_deep", size=(4.2, 2.8, 0.2), at=(px + 0.4, py - 0.2, 0.72), role="water_deep")
    for i, (dx, dy, s) in enumerate([(-4.4, 2.6, 1.6), (4.2, 3.0, 1.3), (4.6, -2.8, 1.5), (-3.8, -3.4, 1.2), (0.6, 3.6, 1.0)]):
        m.box(f"stone{i}", size=(s, s, s * 0.7), at=(px + dx, py + dy, s * 0.35), role="rim", chamfer=0.2, taper=0.8)
    for i, (dx, dy, h) in enumerate([(-3.4, 2.0, 2.4), (-3.0, 2.4, 1.8), (3.6, -2.2, 2.2), (3.2, -2.6, 1.6), (-3.7, 1.5, 1.4)]):
        m.box(f"reed{i}", size=(0.35, 0.35, h), at=(px + dx, py + dy, 0.5 + h / 2), role="reed", taper=0.5)
    return m


BUILDERS = {
    "Acacia": acacia,
    "TermiteMound": termite_mound,
    "TallGrass": tall_grass,
    "SavannaRock": savanna_rock,
    "DryBush": dry_bush,
    "Bones": bones,
    "Baobab": baobab,
}
