# Props du Récif au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/reef_props.py", encoding="utf-8").read()); m = BUILDERS["BranchCoral"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (sable clair, roche bleutée,
# coraux vifs). Les props vont dans ServerStorage/Assets/Props/Reef, pivot au sol.

import math

SAND, SAND_DARK = "#FFE9B8", "#F2D79A"
ROCK, ROCK_DARK = "#4A7FA8", "#3A678C"
CORAL_PINK, CORAL_PINK_DARK = "#FF7BD5", "#E05CB8"
CORAL_ORANGE, CORAL_ORANGE_DARK = "#FF6A2B", "#E0531A"
CORAL_PURPLE, CORAL_PURPLE_DARK = "#A24BFF", "#8338D6"
KELP, KELP_DARK = "#2E8B57", "#237046"
SHELL, SHELL_DARK, PEARL = "#FFF8EC", "#F2C9D6", "#FFFFFF"
STAR, YELLOW = "#FF3B4E", "#FFD23F"
WOOD, WOOD_DARK = "#B39A62", "#76461C"
BLUE, BLUE_DARK, CYAN = "#2E9BFF", "#1F6FD1", "#7FE3FF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def roles(m):
    m.palette(
        sand=dict(color=SAND_DARK, noise=0.025, shade=0.12, top=0.12),
        rock=dict(color=ROCK, noise=0.03, shade=0.18, top=0.14),
        rock_dark=dict(color=ROCK_DARK, noise=0.03, shade=0.16, top=0.1),
        pink=dict(color=CORAL_PINK, noise=0.025, shade=0.14, top=0.1, studs=False),
        pink_dark=dict(color=CORAL_PINK_DARK, noise=0.025, shade=0.14, studs=False),
        orange=dict(color=CORAL_ORANGE, noise=0.025, shade=0.14, top=0.1),
        orange_dark=dict(color=CORAL_ORANGE_DARK, noise=0.025, shade=0.14),
        purple=dict(color=CORAL_PURPLE, noise=0.025, shade=0.14, top=0.1),
        purple_dark=dict(color=CORAL_PURPLE_DARK, noise=0.025, shade=0.14),
        kelp=dict(color=KELP, noise=0.025, shade=0.12, studs=False),
        kelp_dark=dict(color=KELP_DARK, noise=0.025, shade=0.12, studs=False),
        shell=dict(color=SHELL, noise=0.02, shade=0.12, top=0.06),
        shell_dark=dict(color=SHELL_DARK, noise=0.02, shade=0.12),
        pearl=dict(color=PEARL, noise=0.0, shade=0.05, studs=False),
        star=dict(color=STAR, noise=0.02, shade=0.1, studs=False),
        yellow=dict(color=YELLOW, noise=0.02, studs=False),
        plank=dict(color=WOOD, noise=0.03, shade=0.14, top=0.1, streaks=(WOOD_DARK, 0.25, "h")),
        post=dict(color=WOOD_DARK, noise=0.03, shade=0.14),
        cloth=dict(color=SHELL, noise=0.02, shade=0.14, studs=False),
        water=dict(color=BLUE, noise=0.02, shade=0.0, studs=False),
        water_deep=dict(color=BLUE_DARK, noise=0.02, studs=False),
        cyan=dict(color=CYAN, noise=0.02, studs=False),
    )


def branch_coral():
    # Corail branchu rose : un pied et des branches en fourche qui montent, pointes claires
    m = new("BranchCoral")
    roles(m)
    m.box("base", size=(3.0, 2.6, 0.8), at=(0, 0, 0.4), role="rock", chamfer=0.25)
    m.box("foot", size=(1.6, 1.6, 1.6), at=(0, 0, 1.4), role="pink_dark", chamfer=0.3, taper=0.8)
    arms = [((0, 0, 1.8), (2.4, 0.4, 4.6)), ((0, 0, 1.8), (-2.2, -0.4, 4.2)), ((0, 0, 2.0), (0.4, 1.8, 5.4)),
            ((0, 0, 2.0), (-0.4, -1.6, 5.0)), ((0, 0, 2.2), (0.2, 0.0, 6.4))]
    for i, (a, b) in enumerate(arms):
        m.beam(f"arm{i}", start=a, end=b, role="pink", width=1.0, taper=0.7)
        dx, dy = (b[0] - a[0]) * 0.35, (b[1] - a[1]) * 0.35
        m.beam(f"fork{i}_a", start=b, end=(b[0] + dx + 0.7, b[1] + dy, b[2] + 1.6), role="pink", width=0.65, taper=0.6)
        m.beam(f"fork{i}_b", start=b, end=(b[0] + dx - 0.6, b[1] + dy + 0.4, b[2] + 1.9), role="pink_dark", width=0.6, taper=0.6)
        m.box(f"tip{i}", size=(0.5, 0.5, 0.5), at=(b[0] + dx + 0.7, b[1] + dy, b[2] + 1.8), role="shell")
    return m


def brain_coral():
    # Corail cerveau orange : dôme trapu à sillons, deux petits dômes au pied
    m = new("BrainCoral")
    roles(m)
    m.box("sand", size=(5.6, 4.6, 0.4), at=(0, 0, 0.2), role="sand", chamfer=0.15)

    def dome(tag, x, y, r):
        m.prism(f"low{tag}", radius=r, height=r * 0.7, at=(x, y, 0.3 + r * 0.35), role="orange", sides=8, turn=22.5)
        m.prism(f"mid{tag}", radius=r * 0.82, height=r * 0.5, at=(x, y, 0.3 + r * 0.95), role="orange", sides=8, turn=22.5, taper=0.85)
        m.prism(f"top{tag}", radius=r * 0.5, height=r * 0.3, at=(x, y, 0.3 + r * 1.35), role="orange_dark", sides=8, turn=22.5, taper=0.7)
        m.prism(f"groove{tag}", radius=r * 1.03, height=r * 0.14, at=(x, y, 0.3 + r * 0.5), role="orange_dark", sides=8, turn=22.5)

    dome("A", -0.3, 0.1, 2.0)
    dome("B", 2.0, -0.9, 1.0)
    dome("C", 1.5, 1.3, 0.75)
    return m


def tube_coral():
    # Coraux tubes violets : orgue de tubes de hauteurs inégales, bouches claires
    m = new("TubeCoral")
    roles(m)
    m.box("base", size=(3.8, 3.2, 0.8), at=(0, 0, 0.4), role="rock_dark", chamfer=0.25)
    tubes = [(0.0, 0.0, 5.2, 0.75), (-1.0, 0.5, 3.8, 0.65), (1.0, 0.4, 4.4, 0.7), (0.4, -0.9, 3.0, 0.6),
             (-0.7, -0.7, 2.2, 0.55), (1.3, -0.6, 1.8, 0.5)]
    for i, (x, y, h, r) in enumerate(tubes):
        m.prism(f"tube{i}", radius=r, height=h, at=(x, y, 0.6 + h / 2), role="purple" if i % 2 else "purple_dark", sides=8, turn=22.5)
        m.prism(f"lip{i}", radius=r * 1.2, height=0.4, at=(x, y, 0.6 + h), role="purple", sides=8, turn=22.5)
        m.prism(f"mouth{i}", radius=r * 0.7, height=0.2, at=(x, y, 0.85 + h), role="yellow", sides=8, turn=22.5)
    return m


def kelp():
    # Algues : longs rubans ondulés qui montent en zigzag, deux tons de vert
    m = new("Kelp")
    roles(m)
    m.box("base", size=(3.2, 2.6, 0.6), at=(0, 0, 0.3), role="sand", chamfer=0.2)
    blades = [(-0.9, -0.3, 8.0, 0.0), (0.0, 0.4, 10.0, 1.0), (0.9, -0.2, 6.6, 2.0), (0.3, -0.8, 5.0, 3.0), (-0.4, 0.8, 7.2, 4.0)]
    for i, (x, y, h, ph) in enumerate(blades):
        n = int(h // 1.6)
        px, pz = x, 0.4
        for j in range(n):
            nx = x + math.sin(j * 1.3 + ph) * 0.7
            nz = 0.4 + (j + 1) * h / n
            m.beam(f"blade{i}_{j}", start=(px, y, pz), end=(nx, y, nz + 0.1), role="kelp" if (i + j) % 2 else "kelp_dark",
                   width=1.0, depth=0.3, taper=0.92 if j < n - 1 else 0.3)
            px, pz = nx, nz
    return m


def giant_shell():
    # Grand coquillage : bénitier entrouvert, valves côtelées, perle au milieu, étoile de mer à côté
    m = new("GiantShell")
    roles(m)
    m.box("sand", size=(6.4, 5.0, 0.4), at=(0, 0, 0.2), role="sand", chamfer=0.15)
    m.box("lower", size=(4.6, 3.8, 1.0), at=(0, 0, 0.9), role="shell", chamfer=0.35)
    m.box("flesh", size=(3.6, 2.8, 0.4), at=(0, -0.1, 1.5), role="shell_dark", chamfer=0.15)
    m.box("pearl", size=(1.3, 1.3, 1.3), at=(0, -0.2, 2.2), role="pearl", chamfer=0.4)
    # Valve du haut, relevée vers l'arrière
    m.box("upper", size=(4.6, 3.8, 1.0), at=(0, 1.5, 3.2), role="shell", chamfer=0.35, slope=(0, 2.4))
    for i in range(5):
        x = -1.8 + i * 0.9
        m.box(f"rib_low{i}", size=(0.5, 0.5, 1.1), at=(x, -1.85, 0.95), role="shell_dark", chamfer=0.1)
        m.box(f"rib_up{i}", size=(0.5, 0.5, 0.6), at=(x, 0.0, 2.75), role="shell_dark", chamfer=0.1)
    # Étoile de mer
    sx, sy = 2.6, -1.8
    m.box("star_mid", size=(0.9, 0.9, 0.5), at=(sx, sy, 0.6), role="star", chamfer=0.12)
    for i in range(5):
        a = math.radians(i * 72 + 18)
        m.beam(f"star_arm{i}", start=(sx, sy, 0.6), end=(sx + math.cos(a) * 1.3, sy + math.sin(a) * 1.3, 0.5), role="star",
               width=0.5, depth=0.35, taper=0.4)
    return m


def reef_rock():
    # Rocher de récif : blocs bleutés percés d'une arche, petits coraux et anémone dessus
    m = new("ReefRock")
    roles(m)
    m.box("left", size=(2.6, 3.4, 4.0), at=(-2.2, 0, 2.0), role="rock", chamfer=0.4, taper=0.9)
    m.box("right", size=(2.2, 3.0, 3.5), at=(2.2, 0.1, 1.75), role="rock_dark", chamfer=0.35, taper=0.9)
    m.box("bridge", size=(6.4, 3.0, 1.6), at=(0, 0, 4.2), role="rock", chamfer=0.4)
    m.box("cap", size=(3.0, 2.4, 1.0), at=(-1.0, 0.1, 5.4), role="rock_dark", chamfer=0.3, taper=0.8)
    m.box("coral_a", size=(1.0, 1.0, 1.6), at=(1.6, 0.3, 5.6), role="pink", chamfer=0.2, taper=0.6)
    m.box("coral_b", size=(0.8, 0.8, 1.1), at=(2.4, -0.4, 5.4), role="orange", chamfer=0.2, taper=0.6)
    m.box("anemone", size=(1.2, 1.2, 0.6), at=(-1.2, 0.0, 6.1), role="purple", chamfer=0.2)
    for i, (dx, dy) in enumerate([(0.35, 0.35), (-0.35, 0.3), (0.3, -0.35), (-0.3, -0.3)]):
        m.box(f"tentacle{i}", size=(0.3, 0.3, 0.8), at=(-1.2 + dx, dy, 6.7), role="yellow")
    m.box("pebble", size=(1.4, 1.2, 0.8), at=(0.2, -1.9, 0.4), role="rock_dark", chamfer=0.2, taper=0.85)
    return m


def shipwreck():
    # Repère du Récif : épave d'un vieux voilier échouée de travers, coque éventrée, mât cassé qui garde
    # un lambeau de voile, coraux qui poussent dessus et coffre ouvert sur le sable. Regarde le couloir (-Y).
    m = new("Shipwreck")
    roles(m)
    m.box("sand", size=(26.0, 14.0, 0.8), at=(0, 0, 0.4), role="sand", chamfer=0.3)
    # Coque : planches empilées qui s'élargissent vers le haut, penchée par un cisaillement
    hull = [(18.0, 5.0, 1.6), (20.0, 6.4, 1.6), (21.5, 7.4, 1.6), (22.5, 8.0, 1.6)]
    for i, (lx, ly, h) in enumerate(hull):
        z = 1.4 + i * 1.5
        m.box(f"hull{i}", size=(lx, ly, h), at=(i * 0.35, 1.0 + i * 0.5, z), role="plank" if i % 2 else "post", chamfer=0.3)
    m.box("deck", size=(21.0, 6.6, 0.6), at=(1.2, 2.6, 7.4), role="plank", chamfer=0.1)
    # Proue relevée et poupe carrée
    m.beam("bow", start=(11.0, 2.4, 5.6), end=(15.6, 2.8, 9.6), role="post", width=1.6, taper=0.5)
    m.box("stern", size=(4.6, 7.6, 3.4), at=(-9.0, 2.6, 8.6), role="post", chamfer=0.3)
    m.box("stern_top", size=(5.0, 8.0, 0.6), at=(-9.0, 2.6, 10.5), role="plank", chamfer=0.1)
    for i, y in enumerate((0.2, 2.6, 5.0)):
        m.box(f"window{i}", size=(0.3, 1.2, 1.2), at=(-11.35, y, 8.8), role="yellow")
    # Trou dans la coque, côté couloir
    m.box("breach", size=(4.6, 0.5, 2.6), at=(3.0, -1.8, 3.6), role="post", chamfer=0.2)
    m.box("breach_in", size=(3.6, 0.4, 1.8), at=(3.0, -2.1, 3.5), role="water_deep")
    # Mâts : un entier avec un lambeau de voile, un cassé
    m.box("mast", size=(1.1, 1.1, 14.0), at=(3.0, 2.6, 14.4), role="post", chamfer=0.15)
    m.box("yard", size=(9.0, 0.7, 0.7), at=(3.0, 2.6, 18.6), role="post")
    m.box("sail", size=(7.0, 0.3, 5.4), at=(2.4, 2.45, 15.6), role="cloth")
    m.box("sail_tear", size=(2.4, 0.3, 2.6), at=(5.4, 2.45, 13.2), role="cloth")
    m.box("nest", size=(2.4, 2.4, 1.0), at=(3.0, 2.6, 20.4), role="plank", chamfer=0.15)
    m.box("flag", size=(2.4, 0.25, 1.4), at=(4.4, 2.6, 22.4), role="star")
    m.box("flag_pole", size=(0.4, 0.4, 2.8), at=(3.0, 2.6, 22.0), role="post")
    m.beam("mast_broken", start=(-4.0, 2.6, 7.6), end=(-5.4, 1.6, 12.0), role="post", width=1.0, taper=0.8)
    m.beam("mast_fallen", start=(-6.0, -1.0, 7.9), end=(-12.5, -5.0, 1.2), role="post", width=0.9, taper=0.8)
    # Coraux et algues sur l'épave
    for i, (x, y, z, h, role) in enumerate([(8.0, -2.6, 0.7, 3.4, "pink"), (9.6, -2.4, 0.7, 2.4, "orange"), (-6.4, -2.6, 0.7, 3.0, "purple"),
                                            (0.0, 5.6, 7.7, 2.0, "pink"), (6.4, 5.0, 7.7, 1.6, "purple"), (-9.6, 0.4, 10.8, 1.8, "orange")]):
        m.box(f"coral{i}", size=(1.4, 1.4, h), at=(x, y, z + h / 2), role=role, chamfer=0.25, taper=0.55)
        m.box(f"coral_b{i}", size=(0.9, 0.9, h * 0.6), at=(x + 1.0, y + 0.3, z + h * 0.3), role=role + "_dark" if role != "pink" else "pink_dark",
              chamfer=0.2, taper=0.6)
    for i, (x, y, h) in enumerate([(-12.0, 4.0, 6.0), (-11.2, 4.6, 4.4), (12.0, -4.6, 5.0), (11.4, -5.2, 3.6)]):
        m.box(f"kelp{i}", size=(0.9, 0.3, h), at=(x, y, 0.7 + h / 2), role="kelp" if i % 2 else "kelp_dark", shear=(0.5, 0))
    # Coffre ouvert et pièces devant l'épave
    cx, cy = -3.0, -5.2
    m.box("chest", size=(3.0, 2.0, 1.6), at=(cx, cy, 1.6), role="post", chamfer=0.15)
    m.box("chest_band", size=(3.1, 0.5, 1.7), at=(cx, cy, 1.6), role="yellow")
    m.box("chest_gold", size=(2.4, 1.4, 0.5), at=(cx, cy, 2.5), role="yellow", chamfer=0.15)
    m.box("chest_lid", size=(3.0, 0.5, 1.8), at=(cx, cy + 1.2, 3.0), role="post", chamfer=0.12)
    for i, (dx, dy) in enumerate([(2.2, -0.6), (2.8, 0.4), (-2.2, -0.8), (1.6, -1.4)]):
        m.box(f"coin{i}", size=(0.7, 0.7, 0.3), at=(cx + dx, cy + dy, 0.95), role="yellow", chamfer=0.1)
    m.box("pearl", size=(0.9, 0.9, 0.9), at=(cx - 0.6, cy - 0.1, 3.0), role="pearl", chamfer=0.25)
    return m


BUILDERS = {
    "BranchCoral": branch_coral,
    "BrainCoral": brain_coral,
    "TubeCoral": tube_coral,
    "Kelp": kelp,
    "GiantShell": giant_shell,
    "ReefRock": reef_rock,
    "Shipwreck": shipwreck,
}
