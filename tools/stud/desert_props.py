# Props du Désert au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/desert_props.py", encoding="utf-8").read()); m = BUILDERS["Cactus"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (sable, grès, cactus).
# Les props vont dans ServerStorage/Assets/Props/Desert, pivot au sol.

import math

SAND, SAND_DARK = "#F7D98B", "#EBC976"
SANDSTONE, SANDSTONE_DARK, SANDSTONE_BAND = "#D98C4A", "#C9783A", "#A85F2A"
CACTUS, CACTUS_DARK = "#3FA34D", "#2F8A3D"
PALM, PALM_DARK = "#5E9E3A", "#4A8530"
WOOD, WOOD_DARK, WARM_WHITE = "#B39A62", "#76461C", "#FFF8EC"
PINK, YELLOW = "#FF7BD5", "#FFD23F"
BLUE, BLUE_DARK = "#2E9BFF", "#1F6FD1"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def cactus_roles(m):
    m.palette(
        body=dict(color=CACTUS, noise=0.025, shade=0.16, top=0.14, streaks=(CACTUS_DARK, 0.3, "v")),
        body_dark=dict(color=CACTUS_DARK, noise=0.025, shade=0.14, top=0.1),
        flower=dict(color=PINK, noise=0.02, shade=0.1, studs=False),
        heart=dict(color=YELLOW, noise=0.02, studs=False),
        spine=dict(color=WARM_WHITE, noise=0.02, studs=False),
        sand=dict(color=SAND_DARK, noise=0.025, shade=0.12, top=0.12),
    )


def stone_roles(m):
    m.palette(
        rock=dict(color=SANDSTONE, noise=0.03, shade=0.18, top=0.16),
        rock_dark=dict(color=SANDSTONE_DARK, noise=0.03, shade=0.16, top=0.12),
        band=dict(color=SANDSTONE_BAND, noise=0.03, shade=0.1),
        sand=dict(color=SAND_DARK, noise=0.025, shade=0.12, top=0.12),
    )


def palm_roles(m):
    m.palette(
        trunk=dict(color=WOOD, noise=0.03, shade=0.15, top=0.12, streaks=(WOOD_DARK, 0.3, "h")),
        trunk_dark=dict(color=WOOD_DARK, noise=0.03, shade=0.14),
        leaf=dict(color=PALM, noise=0.025, shade=0.14, top=0.14),
        leaf_dark=dict(color=PALM_DARK, noise=0.025, shade=0.14, top=0.1),
        date=dict(color=SANDSTONE_BAND, noise=0.02, studs=False),
    )


def cactus():
    # Grand cactus à bras : colonne à côtes, deux bras coudés de hauteurs inégales, fleurs roses
    m = new("Cactus")
    cactus_roles(m)
    m.box("sand", size=(3.6, 3.6, 0.4), at=(0, 0, 0.2), role="sand", chamfer=0.15)
    m.box("body", size=(2.2, 2.2, 9.6), at=(0, 0, 5.0), role="body", chamfer=0.45)
    m.box("cap", size=(1.6, 1.6, 0.8), at=(0, 0, 10.0), role="body_dark", chamfer=0.3)
    # Bras droit : sort à l'horizontale puis remonte
    m.box("arm_r_out", size=(2.4, 1.5, 1.5), at=(1.9, 0, 4.4), role="body_dark", chamfer=0.3)
    m.box("arm_r_up", size=(1.5, 1.5, 4.2), at=(2.8, 0, 6.0), role="body", chamfer=0.35)
    m.box("arm_l_out", size=(2.2, 1.4, 1.4), at=(-1.8, 0.1, 6.0), role="body_dark", chamfer=0.3)
    m.box("arm_l_up", size=(1.4, 1.4, 3.0), at=(-2.6, 0.1, 7.2), role="body", chamfer=0.35)
    for i, (x, y, z) in enumerate([(0, 0, 10.6), (2.8, 0, 8.3), (-2.6, 0.1, 8.9)]):
        m.box(f"flower{i}", size=(1.1, 1.1, 0.5), at=(x, y, z), role="flower", chamfer=0.12)
        m.box(f"heart{i}", size=(0.5, 0.5, 0.4), at=(x, y, z + 0.3), role="heart")
    for i, z in enumerate([2.0, 3.6, 5.6, 7.4, 8.8]):
        m.box(f"spine_f{i}", size=(0.3, 0.3, 0.3), at=(0.5 if i % 2 else -0.5, -1.15, z), role="spine")
        m.box(f"spine_b{i}", size=(0.3, 0.3, 0.3), at=(-0.5 if i % 2 else 0.5, 1.15, z + 0.4), role="spine")
    return m


def barrel_cactus():
    # Cactus boule : deux boules trapues à côtes, couronne de fleurs
    m = new("BarrelCactus")
    cactus_roles(m)
    m.box("sand", size=(4.6, 3.6, 0.4), at=(0.4, 0, 0.2), role="sand", chamfer=0.15)

    def ball(tag, x, y, r, h):
        m.prism(f"ball{tag}", radius=r, height=h, at=(x, y, h / 2 + 0.3), role="body", sides=8, taper=0.8, turn=22.5)
        m.prism(f"belt{tag}", radius=r * 1.06, height=h * 0.35, at=(x, y, h * 0.45 + 0.3), role="body_dark", sides=8, turn=22.5)
        m.box(f"flower{tag}", size=(r * 0.9, r * 0.9, 0.5), at=(x, y, h + 0.45), role="flower", chamfer=0.12)
        m.box(f"heart{tag}", size=(r * 0.4, r * 0.4, 0.4), at=(x, y, h + 0.75), role="heart")

    ball("A", -0.4, 0.1, 1.5, 2.6)
    ball("B", 1.9, -0.5, 0.95, 1.6)
    return m


def desert_palm():
    # Palmier dattier : tronc droit à écailles, couronne de palmes qui retombent, régimes de dattes
    m = new("DesertPalm")
    palm_roles(m)
    m.box("foot", size=(2.6, 2.6, 1.2), at=(0, 0, 0.6), role="trunk_dark", taper=0.75, chamfer=0.2)
    pts = [(0, 0, 0.8), (0.3, 0.1, 4.2), (0.9, 0.2, 7.6), (1.2, 0.2, 11.0), (1.2, 0.2, 14.0)]
    for i in range(len(pts) - 1):
        m.beam(f"trunk{i}", start=pts[i], end=pts[i + 1], role="trunk", width=1.8 - 0.15 * i, taper=0.92)
        x, y, z = pts[i + 1]
        m.box(f"ring{i}", size=(2.1 - 0.15 * i, 2.1 - 0.15 * i, 0.5), at=(x, y, z - 0.1), role="trunk_dark", chamfer=0.1)
    cx, cy, cz = pts[-1]
    m.box("crown", size=(2.8, 2.8, 1.6), at=(cx, cy, cz + 0.5), role="leaf_dark", chamfer=0.4)
    for i in range(9):
        a = math.radians(i * 40 + 6)
        ux, uy = math.cos(a), math.sin(a)
        role = "leaf" if i % 2 else "leaf_dark"
        up = 2.0 if i % 2 else 3.0
        m.beam(f"palm{i}_a", start=(cx + ux * 0.8, cy + uy * 0.8, cz + 0.8), end=(cx + ux * 3.4, cy + uy * 3.4, cz + up),
               role=role, width=1.8, depth=0.4, taper=0.9)
        m.beam(f"palm{i}_b", start=(cx + ux * 3.2, cy + uy * 3.2, cz + up - 0.05), end=(cx + ux * 5.8, cy + uy * 5.8, cz + up - 1.0),
               role=role, width=1.6, depth=0.36, taper=0.7)
        m.beam(f"palm{i}_c", start=(cx + ux * 5.6, cy + uy * 5.6, cz + up - 0.95), end=(cx + ux * 7.2, cy + uy * 7.2, cz + up - 3.4),
               role="leaf", width=1.0, depth=0.32, taper=0.4)
    for i, (dx, dy) in enumerate([(1.1, 0.4), (-1.0, 0.6), (0.1, -1.2)]):
        m.box(f"dates{i}", size=(0.8, 0.8, 1.4), at=(cx + dx, cy + dy, cz - 0.8), role="date", chamfer=0.15, taper=0.7)
    return m


def dune():
    # Petite dune : bosse de sable en gradins, crête décalée, rides
    m = new("Dune")
    m.palette(
        sand=dict(color=SAND, noise=0.025, shade=0.14, top=0.14),
        sand_dark=dict(color=SAND_DARK, noise=0.025, shade=0.14, top=0.12),
        grass=dict(color=PALM, noise=0.02, studs=False),
    )
    m.box("base", size=(8.0, 5.0, 0.8), at=(0, 0, 0.4), role="sand_dark", chamfer=0.3)
    m.box("mid", size=(6.0, 3.8, 0.8), at=(0.4, 0.1, 1.2), role="sand", chamfer=0.3)
    m.box("top", size=(3.8, 2.6, 0.8), at=(1.0, 0.2, 2.0), role="sand_dark", chamfer=0.3)
    m.box("crest", size=(2.0, 1.6, 0.6), at=(1.5, 0.3, 2.7), role="sand", chamfer=0.25)
    for i, (x, y, h) in enumerate([(-3.0, -1.6, 1.6), (-2.6, -1.9, 1.1), (-3.3, -1.3, 0.9)]):
        m.box(f"tuft{i}", size=(0.35, 0.35, h), at=(x, y, 0.7 + h / 2), role="grass", taper=0.5)
    return m


def sandstone_rock():
    # Cheminée de grès : colonne à strates coiffée d'un chapeau plus large, blocs tombés au pied
    m = new("SandstoneRock")
    stone_roles(m)
    m.box("base", size=(4.4, 4.0, 1.6), at=(0, 0, 0.8), role="rock_dark", chamfer=0.35, taper=0.85)
    m.box("neck", size=(2.6, 2.4, 3.2), at=(0.1, 0, 3.1), role="rock", chamfer=0.3, taper=0.85)
    m.box("band", size=(2.5, 2.3, 0.5), at=(0.1, 0, 3.0), role="band", chamfer=0.2)
    m.box("hat", size=(4.0, 3.6, 1.4), at=(0.2, 0.1, 5.3), role="rock", chamfer=0.4)
    m.box("hat_band", size=(3.9, 3.5, 0.4), at=(0.2, 0.1, 5.0), role="band", chamfer=0.3)
    m.box("hat_top", size=(2.4, 2.2, 0.8), at=(0.0, 0.2, 6.3), role="rock_dark", chamfer=0.25, taper=0.8)
    m.box("fallen_a", size=(1.8, 1.6, 1.1), at=(3.0, -0.8, 0.55), role="rock", chamfer=0.25, taper=0.85)
    m.box("fallen_b", size=(1.2, 1.2, 0.8), at=(-2.9, 1.0, 0.4), role="rock_dark", chamfer=0.2, taper=0.85)
    return m


def cattle_skull():
    # Crâne géant à longues cornes, à demi enfoui dans le sable
    m = new("DesertSkull")
    m.palette(
        bone=dict(color=WARM_WHITE, noise=0.025, shade=0.14, top=0.08, studs=False),
        bone_dark=dict(color="#E3D6BC", noise=0.025, shade=0.12, studs=False),
        hole=dict(color=WOOD_DARK, noise=0.02, studs=False),
        sand=dict(color=SAND_DARK, noise=0.025, shade=0.12, top=0.12),
    )
    m.box("sand", size=(6.0, 4.0, 0.4), at=(0, 0, 0.2), role="sand", chamfer=0.15)
    m.box("skull", size=(2.6, 2.2, 2.2), at=(0, 0.4, 1.4), role="bone", chamfer=0.35)
    m.box("snout", size=(1.7, 1.6, 1.5), at=(0, -1.2, 0.95), role="bone_dark", chamfer=0.25, taper=0.8)
    m.box("jaw", size=(1.3, 0.8, 0.5), at=(0, -2.1, 0.5), role="bone", chamfer=0.1)
    for s in (-1, 1):
        m.beam(f"horn{s}_a", start=(s * 1.1, 0.4, 2.1), end=(s * 3.0, 0.5, 2.6), role="bone_dark", width=0.7, taper=0.8)
        m.beam(f"horn{s}_b", start=(s * 2.9, 0.5, 2.55), end=(s * 3.7, 0.4, 4.2), role="bone", width=0.55, taper=0.4)
        m.box(f"eye{s}", size=(0.6, 0.3, 0.6), at=(s * 0.7, -0.72, 1.7), role="hole")
        m.box(f"nostril{s}", size=(0.3, 0.25, 0.4), at=(s * 0.35, -2.0, 1.1), role="hole")
    return m


def oasis_arch():
    # Repère du Désert : grande arche de grès à strates, et à son pied une oasis (bassin, deux palmiers,
    # herbes). Le modèle regarde le couloir (-Y) ; on voit le ciel à travers l'arche.
    m = new("OasisArch")
    stone_roles(m)
    palm_roles(m)
    m.palette(
        water=dict(color=BLUE, noise=0.02, shade=0.0, studs=False),
        water_deep=dict(color=BLUE_DARK, noise=0.02, studs=False),
        reed=dict(color=CACTUS, noise=0.02, studs=False),
    )
    # Piliers : blocs empilés qui s'affinent, bandes sombres entre les strates
    for s, (w, lean) in zip((-1, 1), ((6.0, 0.6), (5.0, -0.5))):
        x = s * 8.0
        m.box(f"pier{s}_0", size=(w + 1.6, 6.4, 3.0), at=(x, 0, 1.5), role="rock_dark", chamfer=0.5, taper=0.9)
        m.box(f"pier{s}_1", size=(w, 5.4, 5.0), at=(x + lean * 0.4, 0, 5.4), role="rock", chamfer=0.5, taper=0.92)
        m.box(f"pier{s}_band1", size=(w - 0.1, 5.3, 0.6), at=(x + lean * 0.4, 0, 4.2), role="band", chamfer=0.3)
        m.box(f"pier{s}_2", size=(w - 0.8, 4.8, 5.0), at=(x + lean * 1.0, 0, 10.2), role="rock", chamfer=0.5, taper=0.95)
        m.box(f"pier{s}_band2", size=(w - 0.9, 4.7, 0.6), at=(x + lean * 1.0, 0, 9.0), role="band", chamfer=0.3)
        m.box(f"pier{s}_3", size=(w - 0.4, 4.6, 3.4), at=(x - s * 0.8, 0, 14.2), role="rock_dark", chamfer=0.5)
    # Linteau : trois blocs en voûte
    m.box("span_l", size=(6.5, 4.4, 3.4), at=(-4.6, 0, 16.6), role="rock", chamfer=0.6)
    m.box("span_r", size=(6.5, 4.4, 3.4), at=(4.6, 0, 16.6), role="rock", chamfer=0.6)
    m.box("span_mid", size=(8.0, 4.8, 3.6), at=(0, 0, 18.0), role="rock", chamfer=0.7)
    m.box("span_band", size=(18.0, 4.3, 0.6), at=(0, 0, 16.0), role="band", chamfer=0.3)
    m.box("span_top", size=(5.0, 3.6, 1.4), at=(0.6, 0, 20.2), role="rock_dark", chamfer=0.4, taper=0.8)
    m.box("span_top_b", size=(3.0, 3.0, 1.2), at=(-6.0, 0, 18.7), role="rock_dark", chamfer=0.3, taper=0.8)
    # Oasis devant l'arche
    px, py = 1.0, -8.5
    m.box("pond_rim", size=(12.0, 7.0, 0.6), at=(px, py, 0.3), role="sand", chamfer=0.25)
    m.box("pond", size=(10.0, 5.2, 0.3), at=(px, py, 0.6), role="water")
    m.box("pond_deep", size=(6.0, 2.6, 0.2), at=(px + 0.4, py - 0.2, 0.72), role="water_deep")
    for i, (dx, dy, sz) in enumerate([(-6.0, 2.4, 1.8), (5.8, 2.8, 1.5), (6.2, -2.6, 1.6), (-5.4, -3.2, 1.3)]):
        m.box(f"stone{i}", size=(sz, sz, sz * 0.7), at=(px + dx, py + dy, sz * 0.35), role="rock", chamfer=0.2, taper=0.8)
    for i, (dx, dy, h) in enumerate([(-4.6, 2.2, 2.6), (-4.2, 2.6, 1.9), (4.8, -2.2, 2.4), (4.4, -2.6, 1.7), (-4.9, 1.7, 1.5)]):
        m.box(f"reed{i}", size=(0.35, 0.35, h), at=(px + dx, py + dy, 0.5 + h / 2), role="reed", taper=0.5)
    # Deux palmiers de part et d'autre du bassin
    for tag, (bx, by, height, bend) in {"A": (-7.0, -7.0, 10.0, -1.6), "B": (8.4, -9.0, 7.6, 1.4)}.items():
        m.box(f"pfoot{tag}", size=(2.0, 2.0, 1.0), at=(bx, by, 0.5), role="trunk_dark", taper=0.75, chamfer=0.15)
        mid = (bx + bend * 0.4, by, height * 0.5)
        top = (bx + bend, by, height)
        m.beam(f"ptrunk{tag}_a", start=(bx, by, 0.7), end=mid, role="trunk", width=1.4, taper=0.9)
        m.beam(f"ptrunk{tag}_b", start=mid, end=top, role="trunk", width=1.25, taper=0.85)
        m.box(f"pcrown{tag}", size=(2.2, 2.2, 1.3), at=(top[0], top[1], top[2] + 0.4), role="leaf_dark", chamfer=0.3)
        for i in range(7):
            a = math.radians(i * 360 / 7 + 15)
            ux, uy = math.cos(a), math.sin(a)
            role = "leaf" if i % 2 else "leaf_dark"
            m.beam(f"pleaf{tag}{i}_a", start=(top[0] + ux * 0.6, top[1] + uy * 0.6, top[2] + 0.6),
                   end=(top[0] + ux * 3.0, top[1] + uy * 3.0, top[2] + 1.8), role=role, width=1.5, depth=0.36, taper=0.85)
            m.beam(f"pleaf{tag}{i}_b", start=(top[0] + ux * 2.8, top[1] + uy * 2.8, top[2] + 1.75),
                   end=(top[0] + ux * 5.2, top[1] + uy * 5.2, top[2] - 0.6), role=role, width=1.2, depth=0.32, taper=0.45)
    return m


BUILDERS = {
    "Cactus": cactus,
    "BarrelCactus": barrel_cactus,
    "DesertPalm": desert_palm,
    "Dune": dune,
    "SandstoneRock": sandstone_rock,
    "DesertSkull": cattle_skull,
    "OasisArch": oasis_arch,
}
