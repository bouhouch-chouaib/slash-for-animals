# Props du Volcan au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/volcano_props.py", encoding="utf-8").read()); m = BUILDERS["LavaRock"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (basalte, lave, braises).
# Les props vont dans ServerStorage/Assets/Props/Volcano, pivot au sol.

import math

BASALT, BASALT_DARK, BASALT_LIGHT = "#4A4450", "#2A2D3A", "#6A6470"
ASH, ASH_DARK = "#5A5058", "#4A4048"
LAVA, LAVA_HOT, LAVA_DARK = "#FF6A2B", "#FFD23F", "#E0531A"
EMBER = "#FF3B4E"
OBSIDIAN, OBSIDIAN_SHINE = "#3A2A5A", "#A24BFF"
CHAR, CHAR_DARK = "#3A3030", "#241C1C"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def roles(m):
    m.palette(
        rock=dict(color=BASALT, noise=0.03, shade=0.18, top=0.12),
        rock_dark=dict(color=BASALT_DARK, noise=0.03, shade=0.16, top=0.1),
        rock_light=dict(color=BASALT_LIGHT, noise=0.03, shade=0.16, top=0.12),
        ash=dict(color=ASH_DARK, noise=0.025, shade=0.12, top=0.1),
        lava=dict(color=LAVA, noise=0.02, shade=0.0, studs=False),
        lava_hot=dict(color=LAVA_HOT, noise=0.02, shade=0.0, studs=False),
        lava_dark=dict(color=LAVA_DARK, noise=0.02, shade=0.05, studs=False),
        ember=dict(color=EMBER, noise=0.02, studs=False),
        obsidian=dict(color=OBSIDIAN, noise=0.02, shade=0.18, top=0.14, studs=False),
        shine=dict(color=OBSIDIAN_SHINE, noise=0.02, studs=False),
        char=dict(color=CHAR, noise=0.03, shade=0.15, streaks=(CHAR_DARK, 0.3, "v")),
        char_dark=dict(color=CHAR_DARK, noise=0.03, shade=0.14),
    )


def lava_rock():
    # Rocher de basalte fissuré : blocs sombres, veines de lave qui brillent dans les fentes
    m = new("LavaRock")
    roles(m)
    m.box("big", size=(4.8, 4.0, 3.4), at=(0, 0, 1.7), role="rock", chamfer=0.45, taper=(0.85, 0.85))
    m.box("mid", size=(2.8, 2.6, 2.0), at=(3.0, 0.8, 1.0), role="rock_dark", chamfer=0.3, taper=0.8)
    m.box("small", size=(1.8, 1.6, 1.2), at=(-2.8, -1.2, 0.6), role="rock_dark", chamfer=0.25, taper=0.85)
    m.box("cap", size=(3.0, 2.4, 1.0), at=(-0.2, 0.2, 3.8), role="rock_light", chamfer=0.3, taper=0.8)
    # Veines de lave sur la face avant et le dessus
    m.box("vein_a", size=(0.4, 0.3, 2.6), at=(-0.6, -1.85, 1.9), role="lava", rot=(0, 12, 0))
    m.box("vein_b", size=(1.6, 0.3, 0.4), at=(0.2, -1.83, 2.4), role="lava_hot")
    m.box("vein_c", size=(0.4, 0.3, 1.4), at=(1.0, -1.8, 1.3), role="lava", rot=(0, -15, 0))
    m.box("vein_top", size=(2.2, 0.4, 0.25), at=(-0.2, 0.2, 4.32), role="lava")
    m.box("vein_mid", size=(0.35, 1.6, 0.25), at=(3.0, 0.8, 2.02), role="lava_hot")
    return m


def lava_pool():
    # Flaque de lave : bassin de roche sombre, lave en deux tons, bulles et croûtes
    m = new("LavaPool")
    roles(m)
    m.box("rim", size=(7.0, 5.4, 0.7), at=(0, 0, 0.35), role="rock_dark", chamfer=0.25)
    m.box("lava", size=(5.6, 4.0, 0.3), at=(0, 0, 0.7), role="lava")
    m.box("hot", size=(3.0, 1.8, 0.2), at=(0.4, -0.2, 0.82), role="lava_hot")
    for i, (x, y, s) in enumerate([(-1.6, 0.9, 0.9), (1.8, 1.0, 0.7), (-0.8, -1.2, 0.6)]):
        m.box(f"crust{i}", size=(s * 1.6, s, 0.3), at=(x, y, 0.85), role="rock")
    for i, (x, y, s) in enumerate([(1.2, -0.9, 0.7), (-0.2, 0.5, 0.5), (2.0, 0.1, 0.4)]):
        m.box(f"bubble{i}", size=(s, s, s), at=(x, y, 0.85 + s * 0.4), role="lava_hot", chamfer=s * 0.3)
    for i, (x, y, s) in enumerate([(-3.4, 2.4, 1.6), (3.3, -2.4, 1.3), (3.2, 2.5, 1.1)]):
        m.box(f"stone{i}", size=(s, s, s * 0.8), at=(x, y, s * 0.4), role="rock", chamfer=0.25, taper=0.8)
    return m


def obsidian_shards():
    # Éclats d'obsidienne : lames violet sombre penchées, arêtes qui accrochent la lumière
    m = new("ObsidianShards")
    roles(m)
    m.box("base", size=(4.6, 3.8, 0.6), at=(0, 0, 0.3), role="ash", chamfer=0.2)
    shards = [(0.0, 0.2, 6.0, 1.7, (0.5, 0.2)), (-1.5, -0.5, 4.0, 1.4, (-0.8, -0.2)), (1.4, -0.6, 3.2, 1.3, (0.9, -0.3)),
              (0.7, 1.1, 2.4, 1.1, (0.4, 0.6)), (-0.9, 1.1, 1.8, 0.9, (-0.4, 0.5))]
    for i, (x, y, h, w, (lx, ly)) in enumerate(shards):
        m.beam(f"shard{i}", start=(x, y, 0.4), end=(x + lx, y + ly, h), role="obsidian", width=w, taper=0.12)
        m.beam(f"edge{i}", start=(x - w * 0.42, y - w * 0.42, 0.6), end=(x + lx - 0.05, y + ly - 0.05, h * 0.96), role="shine",
               width=0.22, taper=0.3)
    return m


def charred_tree():
    # Arbre calciné : tronc noir tordu, branches nues, braises rouges au bout et dans une fente du tronc
    m = new("CharredTree")
    roles(m)
    m.box("foot", size=(2.6, 2.4, 1.2), at=(0, 0, 0.6), role="char_dark", taper=0.7, chamfer=0.2)
    m.beam("trunk_a", start=(0, 0, 0.9), end=(0.6, 0.2, 5.0), role="char", width=1.7, taper=0.85)
    m.beam("trunk_b", start=(0.6, 0.2, 4.8), end=(-0.2, 0, 8.4), role="char", width=1.4, taper=0.8)
    m.box("crack", size=(0.4, 0.3, 2.4), at=(0.35, -0.72, 3.2), role="lava")
    limbs = [((-0.1, 0, 7.4), (3.8, 0.6, 11.0), 0.9), ((0.0, 0, 7.0), (-3.6, -0.8, 10.2), 0.9), ((-0.2, 0, 8.2), (0.4, 2.8, 12.2), 0.8),
             ((0.5, 0.1, 5.2), (3.2, -1.4, 7.0), 0.7)]
    for i, (a, b, w) in enumerate(limbs):
        m.beam(f"limb{i}", start=a, end=b, role="char", width=w, taper=0.5)
        tip = (b[0] + (b[0] - a[0]) * 0.3, b[1] + (b[1] - a[1]) * 0.3, b[2] + 1.6)
        m.beam(f"twig{i}", start=b, end=tip, role="char_dark", width=w * 0.5, taper=0.4)
        m.box(f"ember{i}", size=(0.6, 0.6, 0.6), at=tip, role="ember" if i % 2 else "lava_hot", chamfer=0.15)
    return m


def steam_vent():
    # Cheminée de soufre : cône de roche en gradins, bouche de lave, coulure sur le flanc
    m = new("LavaVent")
    roles(m)
    m.prism("base", radius=3.0, height=1.4, at=(0, 0, 0.7), role="rock_dark", sides=8, turn=22.5, taper=0.85)
    m.prism("mid", radius=2.3, height=1.6, at=(0, 0, 2.2), role="rock", sides=8, turn=22.5, taper=0.8)
    m.prism("top", radius=1.6, height=1.4, at=(0, 0, 3.7), role="rock_dark", sides=8, turn=22.5, taper=0.8)
    m.prism("mouth", radius=1.0, height=0.3, at=(0, 0, 4.45), role="lava_hot", sides=8, turn=22.5)
    m.box("drip_a", size=(0.6, 0.4, 1.6), at=(0.2, -1.5, 3.4), role="lava")
    m.box("drip_b", size=(0.6, 0.4, 1.6), at=(0.5, -2.1, 2.0), role="lava")
    m.box("drip_c", size=(0.6, 0.4, 1.2), at=(0.8, -2.75, 0.8), role="lava_dark")
    m.box("puddle", size=(2.0, 1.4, 0.25), at=(0.9, -3.4, 0.12), role="lava")
    for i, (x, y, s) in enumerate([(-3.0, -1.2, 1.2), (2.8, 1.6, 1.0)]):
        m.box(f"stone{i}", size=(s, s, s * 0.8), at=(x, y, s * 0.4), role="rock", chamfer=0.2, taper=0.85)
    return m


def basalt_columns():
    # Orgues de basalte : colonnes à six pans de hauteurs inégales, serrées les unes contre les autres
    m = new("BasaltColumns")
    roles(m)
    cols = [(0.0, 0.0, 6.4), (1.7, 0.6, 4.8), (-1.6, 0.7, 5.4), (0.4, 1.9, 3.8), (-0.9, -1.6, 3.2), (1.5, -1.3, 2.4), (-2.9, -0.6, 2.0),
            (3.2, -0.4, 1.4)]
    for i, (x, y, h) in enumerate(cols):
        role = ("rock", "rock_dark", "rock_light")[i % 3]
        m.prism(f"col{i}", radius=1.1, height=h, at=(x, y, h / 2), role=role, sides=6)
    m.prism("glow", radius=0.7, height=0.2, at=(1.5, -1.3, 2.45), role="lava", sides=6)
    return m


def volcano():
    # Repère du Volcan : un petit volcan en gradins, cratère plein de lave, trois coulées qui descendent
    # les flancs jusqu'à un lac de lave au pied, blocs de basalte autour. Regarde le couloir (-Y).
    m = new("VolcanoCone")
    roles(m)
    tiers = [(13.0, 4.0), (11.0, 4.0), (9.0, 4.0), (7.0, 4.0), (5.2, 3.4), (3.8, 2.6)]
    z = 0.0
    for i, (r, h) in enumerate(tiers):
        m.prism(f"tier{i}", radius=r, height=h, at=(0, 2.0, z + h / 2), role="rock" if i % 2 else "rock_dark", sides=8, turn=22.5, taper=0.86)
        z += h
    m.prism("crater_rim", radius=3.4, height=1.0, at=(0, 2.0, z + 0.4), role="rock_light", sides=8, turn=22.5)
    m.prism("crater_lava", radius=2.6, height=0.5, at=(0, 2.0, z + 0.85), role="lava_hot", sides=8, turn=22.5)
    for i, (x, y, s) in enumerate([(0.6, 2.4, 1.6), (-0.8, 1.4, 1.1), (0.2, 3.0, 0.8)]):
        m.box(f"spurt{i}", size=(s, s, s * 1.6), at=(x, y, z + 1.0 + s * 0.8), role="lava" if i % 2 else "lava_hot", chamfer=s * 0.25, taper=0.5)
    # Coulées : rubans en marches qui suivent les gradins, face au couloir et sur les côtés
    def flow(tag, angle, width):
        a = math.radians(angle)
        ux, uy = math.cos(a), math.sin(a)
        zz = 0.0
        for i, (r, h) in enumerate(tiers):
            rr = r * 0.93
            x, y = ux * rr, 2.0 + uy * rr
            horiz = abs(ux) < 0.5
            size = (width, 0.7, h + 0.4) if horiz else (0.7, width, h + 0.4)
            m.box(f"flow{tag}{i}", size=size, at=(x, y, zz + h / 2), role="lava" if i % 2 else "lava_dark")
            if i < len(tiers) - 1:
                nr = tiers[i + 1][0] * 0.93
                mx, my = ux * (rr + nr) / 2, 2.0 + uy * (rr + nr) / 2
                step = (width, abs(rr - nr) + 0.8, 0.5) if horiz else (abs(rr - nr) + 0.8, width, 0.5)
                m.box(f"flowstep{tag}{i}", size=step, at=(mx, my, zz + h + 0.1), role="lava_hot")
            zz += h
    flow("A", -90, 2.4)
    flow("B", -30, 1.6)
    flow("C", 205, 1.8)
    # Lac de lave au pied, devant
    px, py = 0.5, -14.0
    m.box("lake_rim", size=(14.0, 8.0, 0.7), at=(px, py, 0.35), role="rock_dark", chamfer=0.25)
    m.box("lake", size=(12.0, 6.2, 0.3), at=(px, py, 0.7), role="lava")
    m.box("lake_hot", size=(7.0, 3.0, 0.2), at=(px + 0.4, py - 0.2, 0.82), role="lava_hot")
    m.box("channel", size=(2.4, 4.0, 0.5), at=(0, -10.6, 0.45), role="lava")
    for i, (dx, dy, s) in enumerate([(-7.0, 2.8, 2.2), (6.8, 3.0, 1.8), (7.0, -3.0, 2.0), (-6.4, -3.4, 1.6)]):
        m.box(f"bank{i}", size=(s, s, s * 0.8), at=(px + dx, py + dy, s * 0.4), role="rock", chamfer=0.3, taper=0.8)
    for i, (x, y, s) in enumerate([(-2.6, -0.6, 0.9), (2.4, 0.4, 0.7)]):
        m.box(f"crust{i}", size=(s * 1.8, s, 0.3), at=(px + x, py + y, 0.88), role="rock")
    return m


BUILDERS = {
    "LavaRock": lava_rock,
    "LavaPool": lava_pool,
    "ObsidianShards": obsidian_shards,
    "CharredTree": charred_tree,
    "LavaVent": steam_vent,
    "BasaltColumns": basalt_columns,
    "VolcanoCone": volcano,
}
