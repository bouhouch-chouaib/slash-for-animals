# Props des Ruines antiques au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/ruins_props.py", encoding="utf-8").read()); m = BUILDERS["BrokenColumn"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (pierre dorée, lierre, jade).
# Les props vont dans ServerStorage/Assets/Props/AncientRuins, pivot au sol.

import math

STONE, STONE_DARK, STONE_LIGHT = "#C9B48C", "#A8946E", "#E0CFA8"
SLAB, SLAB_DARK = "#B8A27A", "#94805C"
IVY, IVY_DARK, MOSS = "#3FA34D", "#2F8A3D", "#6BEA4F"
JADE, JADE_LIGHT = "#2EC4A0", "#7FF0D0"
GOLD, WOOD_DARK = "#FFD23F", "#76461C"
CLAY, CLAY_DARK = "#C9783A", "#A85F2A"
LEAF, LEAF_DARK = "#5E9E3A", "#4A8530"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def roles(m):
    m.palette(
        stone=dict(color=STONE, noise=0.03, shade=0.18, top=0.12),
        stone_dark=dict(color=STONE_DARK, noise=0.03, shade=0.16, top=0.1),
        stone_light=dict(color=STONE_LIGHT, noise=0.03, shade=0.14, top=0.1),
        slab=dict(color=SLAB, noise=0.03, shade=0.14, top=0.1),
        slab_dark=dict(color=SLAB_DARK, noise=0.03, shade=0.14),
        groove=dict(color=SLAB_DARK, noise=0.02, studs=False),
        ivy=dict(color=IVY, noise=0.025, shade=0.12, studs=False),
        ivy_dark=dict(color=IVY_DARK, noise=0.025, shade=0.12, studs=False),
        moss=dict(color=MOSS, noise=0.025, shade=0.1, top=0.12),
        jade=dict(color=JADE, noise=0.02, shade=0.1, studs=False),
        jade_light=dict(color=JADE_LIGHT, noise=0.0, shade=0.0, studs=False),
        gold=dict(color=GOLD, noise=0.02, shade=0.08, studs=False),
        clay=dict(color=CLAY, noise=0.03, shade=0.16, studs=False),
        clay_dark=dict(color=CLAY_DARK, noise=0.03, shade=0.14, studs=False),
        trunk=dict(color=WOOD_DARK, noise=0.03, shade=0.15, streaks=("#5A3414", 0.3, "v")),
        leaf=dict(color=LEAF, noise=0.025, shade=0.14, top=0.14),
        leaf_dark=dict(color=LEAF_DARK, noise=0.025, shade=0.14, top=0.1),
    )


def column(m, tag, x, y, height, top=True, r=1.3):
    # Colonne cannelée : socle carré, fût en tambours, chapiteau facultatif
    m.box(f"plinth{tag}", size=(r * 2.8, r * 2.8, 0.8), at=(x, y, 0.4), role="stone_dark", chamfer=0.15)
    m.box(f"plinth_b{tag}", size=(r * 2.3, r * 2.3, 0.5), at=(x, y, 1.05), role="stone", chamfer=0.1)
    drums = max(1, int(height // 2.2))
    dh = height / drums
    for i in range(drums):
        z = 1.3 + i * dh + dh / 2
        m.prism(f"drum{tag}{i}", radius=r, height=dh + 0.02, at=(x, y, z), role="stone" if i % 2 else "stone_light", sides=8, turn=22.5)
        m.prism(f"joint{tag}{i}", radius=r * 1.03, height=0.18, at=(x, y, z + dh / 2 - 0.05), role="groove", sides=8, turn=22.5)
    if top:
        zt = 1.3 + height
        m.box(f"cap{tag}", size=(r * 2.4, r * 2.4, 0.6), at=(x, y, zt + 0.25), role="stone", chamfer=0.12)
        m.box(f"cap_b{tag}", size=(r * 3.0, r * 3.0, 0.7), at=(x, y, zt + 0.9), role="stone_dark", chamfer=0.15)
    return 1.3 + height


def broken_column():
    # Colonne brisée : fût cassé en biais, un tambour tombé au pied, lierre qui grimpe
    m = new("BrokenColumn")
    roles(m)
    top = column(m, "A", 0, 0, 6.6, top=False)
    m.box("break", size=(1.8, 1.6, 1.2), at=(-0.3, 0.2, top + 0.3), role="stone_dark", chamfer=0.2, slope=(0.8, 0))
    m.prism("fallen", radius=1.3, height=2.0, at=(3.4, -1.0, 1.2), role="stone_light", sides=8, rot=(90, 0, 25))
    m.box("ivy_a", size=(0.5, 0.35, 4.4), at=(0.5, -1.3, 3.4), role="ivy")
    m.box("ivy_b", size=(0.5, 0.35, 2.6), at=(-0.5, -1.3, 2.6), role="ivy_dark")
    m.box("ivy_leaf", size=(1.2, 0.4, 0.8), at=(0.6, -1.35, 5.4), role="ivy_dark")
    m.box("moss", size=(1.8, 1.4, 0.3), at=(3.4, -1.0, 2.45), role="moss", chamfer=0.1)
    return m


def column_pair():
    # Deux colonnes entières reliées par un linteau fendu, lierre qui pend
    m = new("ColumnGate")
    roles(m)
    t = column(m, "L", -3.4, 0, 8.0)
    column(m, "R", 3.4, 0, 8.0)
    m.box("lintel_l", size=(5.6, 3.0, 1.6), at=(-2.4, 0, t + 2.05), role="stone", chamfer=0.25)
    m.box("lintel_r", size=(4.4, 3.0, 1.6), at=(2.8, 0, t + 1.9), role="stone_light", chamfer=0.25, rot=(0, 4, 0))
    m.box("frieze", size=(6.0, 2.6, 0.8), at=(-1.6, 0, t + 3.2), role="stone_dark", chamfer=0.2)
    for i, (x, h) in enumerate([(-4.4, 3.0), (-3.0, 2.0), (1.6, 3.6), (3.2, 2.4)]):
        m.box(f"ivy{i}", size=(0.5, 0.35, h), at=(x, -1.6, t + 1.3 - h / 2 + 0.6), role="ivy" if i % 2 else "ivy_dark")
    m.box("jade", size=(1.0, 0.4, 1.0), at=(-1.6, -1.35, t + 3.2), role="jade", rot=(0, 45, 0))
    return m


def stone_head():
    # Tête de pierre géante à demi enfouie : visage simple et stylisé, mousse sur le crâne
    m = new("StoneHead")
    roles(m)
    m.box("head", size=(4.6, 4.2, 5.4), at=(0, 0.3, 2.7), role="stone", chamfer=0.6, shear=(0.15, 0))
    m.box("brow", size=(4.2, 0.8, 0.9), at=(0, -1.9, 3.9), role="stone_dark", chamfer=0.2)
    m.box("nose", size=(1.0, 0.9, 1.8), at=(0, -2.1, 2.8), role="stone_light", chamfer=0.2, taper=0.8)
    for s in (-1, 1):
        m.box(f"eye{s}", size=(1.1, 0.3, 0.6), at=(s * 1.2, -1.95, 3.3), role="groove")
        m.box(f"ear{s}", size=(0.6, 1.4, 2.4), at=(s * 2.5, 0.2, 2.8), role="stone_dark", chamfer=0.15)
    m.box("mouth", size=(2.0, 0.3, 0.4), at=(0, -1.95, 1.4), role="groove")
    m.box("crown", size=(4.0, 3.6, 0.9), at=(0, 0.3, 5.5), role="stone_dark", chamfer=0.25)
    m.box("gem", size=(0.9, 0.4, 0.9), at=(0, -1.6, 5.5), role="jade", rot=(0, 45, 0))
    m.box("moss", size=(2.4, 2.0, 0.35), at=(0.6, 0.6, 6.05), role="moss", chamfer=0.1)
    m.box("ivy", size=(0.5, 0.35, 2.8), at=(1.9, -1.85, 3.9), role="ivy")
    m.box("rubble", size=(1.8, 1.4, 1.0), at=(-3.2, -1.2, 0.5), role="stone_light", chamfer=0.2, taper=0.85)
    return m


def urns():
    # Jarres d'argile : une grande debout, une petite, une renversée et fendue
    m = new("Urns")
    roles(m)
    m.box("slab", size=(5.6, 4.0, 0.4), at=(0, 0, 0.2), role="slab", chamfer=0.1)

    def urn(tag, x, y, r, h):
        m.prism(f"foot{tag}", radius=r * 0.6, height=0.4, at=(x, y, 0.6), role="clay_dark", sides=8, turn=22.5)
        m.prism(f"belly{tag}", radius=r, height=h * 0.55, at=(x, y, 0.8 + h * 0.275), role="clay", sides=8, turn=22.5)
        m.prism(f"band{tag}", radius=r * 1.04, height=0.3, at=(x, y, 0.8 + h * 0.35), role="gold", sides=8, turn=22.5)
        m.prism(f"shoulder{tag}", radius=r * 0.8, height=h * 0.25, at=(x, y, 0.8 + h * 0.675), role="clay", sides=8, turn=22.5, taper=0.7)
        m.prism(f"neck{tag}", radius=r * 0.5, height=h * 0.2, at=(x, y, 0.8 + h * 0.9), role="clay_dark", sides=8, turn=22.5)
        m.prism(f"lip{tag}", radius=r * 0.7, height=0.3, at=(x, y, 0.8 + h + 0.05), role="clay", sides=8, turn=22.5)

    urn("A", -1.2, 0.4, 1.3, 3.6)
    urn("B", 1.0, 0.9, 0.9, 2.4)
    m.prism("fallen", radius=1.0, height=2.4, at=(1.4, -1.0, 1.35), role="clay", sides=8, rot=(90, 0, 70))
    m.prism("fallen_band", radius=1.04, height=0.3, at=(1.4, -1.0, 1.36), role="gold", sides=8, rot=(90, 0, 70))
    m.box("shard_a", size=(0.9, 0.6, 0.3), at=(-0.4, -1.4, 0.55), role="clay_dark", rot=(0, 0, 30))
    m.box("shard_b", size=(0.6, 0.5, 0.3), at=(-1.2, -1.2, 0.55), role="clay", rot=(0, 0, -20))
    return m


def ruin_wall():
    # Pan de mur écroulé : assises de blocs en escalier, dalle gravée d'un motif, lierre et mousse
    m = new("RuinWall")
    roles(m)
    rows = [(8.0, 0.0), (7.0, -0.5), (5.4, -1.3), (3.6, -2.2), (2.0, -3.0)]
    for i, (w, x) in enumerate(rows):
        m.box(f"row{i}", size=(w, 2.0, 1.4), at=(x, 0, 0.7 + i * 1.35), role=("stone", "stone_light", "stone_dark")[i % 3], chamfer=0.2)
    # Motif gravé : un soleil simple
    m.box("carve_plate", size=(2.6, 0.3, 2.2), at=(-1.4, -1.1, 2.6), role="slab_dark", chamfer=0.08)
    m.box("carve_sun", size=(1.0, 0.3, 1.0), at=(-1.4, -1.25, 2.6), role="gold", rot=(0, 45, 0))
    for i, (dx, dz) in enumerate([(0.95, 0), (-0.95, 0), (0, 0.8), (0, -0.8)]):
        m.box(f"ray{i}", size=(0.35, 0.3, 0.35), at=(-1.4 + dx, -1.25, 2.6 + dz), role="gold")
    m.box("fallen_a", size=(1.8, 1.6, 1.2), at=(3.6, -1.6, 0.6), role="stone_light", chamfer=0.2, rot=(0, 0, 20))
    m.box("fallen_b", size=(1.3, 1.2, 0.9), at=(2.2, -2.0, 0.45), role="stone_dark", chamfer=0.2, rot=(0, 0, -15))
    for i, (x, z, h) in enumerate([(-3.4, 4.0, 2.4), (-2.6, 5.4, 1.8), (0.4, 3.4, 2.0)]):
        m.box(f"ivy{i}", size=(0.5, 0.35, h), at=(x, -1.1, z - h / 2), role="ivy" if i % 2 else "ivy_dark")
    m.box("moss_a", size=(1.6, 1.4, 0.3), at=(-3.0, 0, 6.95), role="moss", chamfer=0.1)
    m.box("moss_b", size=(1.4, 1.2, 0.3), at=(1.6, 0, 2.9), role="moss", chamfer=0.1)
    return m


def ruin_tree():
    # Arbre des ruines : il a poussé sur un bloc de pierre, ses racines l'enserrent, houppier large
    m = new("RuinTree")
    roles(m)
    m.box("block", size=(5.0, 4.6, 2.6), at=(0, 0, 1.3), role="stone", chamfer=0.3)
    m.box("block_carve", size=(2.0, 0.3, 1.2), at=(0.8, -2.3, 1.4), role="slab_dark")
    m.box("block_gem", size=(0.7, 0.3, 0.7), at=(0.8, -2.42, 1.4), role="jade", rot=(0, 45, 0))
    m.box("trunk", size=(2.2, 2.2, 7.0), at=(-0.2, 0.2, 6.0), role="trunk", taper=0.75, chamfer=0.25)
    for i, (dx, dy) in enumerate([(2.2, -1.6), (-2.3, -1.4), (-2.0, 2.0), (2.1, 1.9)]):
        m.beam(f"root{i}", start=(dx * 0.3, dy * 0.3, 3.4), end=(dx * 1.12, dy * 1.12, 0.4), role="trunk", width=0.9, taper=0.7)
    m.beam("branch_a", start=(0.2, 0.2, 7.6), end=(4.2, 0.8, 10.4), role="trunk", width=0.9, taper=0.7)
    m.beam("branch_b", start=(-0.6, 0.2, 7.2), end=(-4.4, -0.6, 10.0), role="trunk", width=0.9, taper=0.7)
    m.box("crown", size=(12.0, 10.6, 3.8), at=(0, 0.2, 11.6), role="leaf", chamfer=1.4)
    m.box("crown_top", size=(8.0, 7.0, 2.4), at=(0.4, 0, 14.4), role="leaf_dark", chamfer=0.9, taper=0.85)
    m.box("crown_tip", size=(4.2, 3.8, 1.2), at=(0, 0.3, 16.1), role="leaf", chamfer=0.5, taper=0.8)
    for i, (x, y, z, s) in enumerate([(5.8, -1.4, 10.6, 3.4), (-5.8, 1.6, 11.6, 3.2), (1.0, 5.3, 11.8, 3.2), (-1.2, -5.2, 10.6, 3.4)]):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="leaf_dark" if i % 2 else "leaf", chamfer=0.6)
    for i, (x, y, h) in enumerate([(4.6, -3.4, 4.0), (-4.4, 3.4, 3.0), (2.0, 4.4, 4.6), (-2.6, -4.4, 3.4)]):
        m.box(f"vine{i}", size=(0.4, 0.4, h), at=(x, y, 9.9 - h / 2), role="ivy_dark")
    return m


def temple():
    # Repère des Ruines : temple à gradins, grand escalier central, sanctuaire à colonnes au sommet où
    # brille un joyau de jade, braseros dorés, lierre qui coule sur les marches. Regarde le couloir (-Y).
    m = new("Temple")
    roles(m)
    tiers = [(26.0, 22.0, 4.0), (21.0, 17.5, 4.0), (16.0, 13.0, 4.0), (11.5, 9.0, 3.4)]
    z = 0.0
    for i, (w, d, h) in enumerate(tiers):
        m.box(f"tier{i}", size=(w, d, h), at=(0, 2.0, z + h / 2), role="stone" if i % 2 else "stone_dark", chamfer=0.4, taper=0.94)
        m.box(f"tier_band{i}", size=(w * 0.955, d * 0.955, 0.7), at=(0, 2.0, z + h - 0.9), role="stone_light", chamfer=0.2)
        z += h
    top = z
    # Escalier central : marches qui montent de l'avant jusqu'au sommet, entre deux rampes
    steps = 15
    y_front, y_back = -12.6, 2.0 - tiers[-1][1] / 2 + 0.6
    for i in range(steps):
        zi = (i + 1) * top / steps
        yi = y_front + (y_back - y_front) * i / (steps - 1)
        m.box(f"step{i}", size=(5.0, 1.5, zi), at=(0, yi, zi / 2), role="slab" if i % 2 else "stone_light")
    for s in (-1, 1):
        m.box(f"rail{s}_low", size=(1.2, 8.0, 5.4), at=(s * 3.1, -9.0, 2.7), role="stone_dark", chamfer=0.2, slope=(0, 5.0))
        m.box(f"rail{s}_high", size=(1.2, 7.6, 5.4), at=(s * 3.1, -2.4, 9.8), role="stone_dark", chamfer=0.2, slope=(0, 5.0))
        m.box(f"post{s}", size=(1.8, 1.8, 3.2), at=(s * 3.1, -13.2, 1.6), role="stone", chamfer=0.2)
        m.box(f"brazier{s}", size=(2.2, 2.2, 0.7), at=(s * 3.1, -13.2, 3.5), role="gold", chamfer=0.15, taper=1.25)
        m.box(f"flame{s}", size=(1.2, 1.2, 1.8), at=(s * 3.1, -13.2, 4.7), role="jade_light", chamfer=0.3, taper=0.4)
    # Sanctuaire au sommet : quatre colonnes, toit plat, joyau de jade au centre
    for i, (x, y) in enumerate([(-3.8, -0.6), (3.8, -0.6), (-3.8, 4.6), (3.8, 4.6)]):
        m.prism(f"pillar{i}", radius=0.9, height=5.0, at=(x, y, top + 2.5), role="stone_light", sides=8, turn=22.5)
        m.box(f"pillar_cap{i}", size=(2.4, 2.4, 0.6), at=(x, y, top + 5.2), role="stone_dark", chamfer=0.1)
    m.box("roof", size=(10.4, 8.0, 1.4), at=(0, 2.0, top + 6.2), role="stone", chamfer=0.3)
    m.box("roof_top", size=(7.0, 5.0, 1.2), at=(0, 2.0, top + 7.5), role="stone_dark", chamfer=0.3, taper=0.8)
    m.box("roof_crest", size=(3.0, 2.2, 1.0), at=(0, 2.0, top + 8.6), role="gold", chamfer=0.25, taper=0.7)
    m.box("altar", size=(2.6, 2.6, 1.4), at=(0, 2.0, top + 0.7), role="slab_dark", chamfer=0.2)
    m.box("jewel", size=(1.8, 1.8, 1.8), at=(0, 2.0, top + 2.5), role="jade_light", rot=(45, 0, 45))
    # Gravures dorées sur la façade, de part et d'autre de l'escalier
    for s in (-1, 1):
        m.box(f"glyph{s}", size=(2.4, 0.4, 2.0), at=(s * 8.2, -8.95, 2.0), role="slab_dark", chamfer=0.08)
        m.box(f"glyph_sun{s}", size=(1.0, 0.4, 1.0), at=(s * 8.2, -9.1, 2.0), role="gold", rot=(0, 45, 0))
        m.box(f"glyph_b{s}", size=(1.6, 0.4, 1.4), at=(s * 6.6, -6.72, 6.0), role="jade")
    # Lierre et mousse
    for i, (x, y, zt, h) in enumerate([(-10.5, -8.8, 4.0, 3.2), (-9.4, -8.8, 4.0, 2.2), (9.8, -8.8, 4.0, 2.8), (-7.6, -6.55, 8.0, 3.0),
                                       (7.0, -6.55, 8.0, 2.4), (5.4, -4.35, 12.0, 2.6), (-5.6, -4.35, 12.0, 2.0)]):
        m.box(f"ivy{i}", size=(0.6, 0.4, h), at=(x, y, zt - h / 2), role="ivy" if i % 2 else "ivy_dark")
    for i, (x, y, zt, w) in enumerate([(-9.6, -5.0, 4.0, 3.0), (9.0, 4.0, 4.0, 2.6), (-6.4, 6.0, 8.0, 2.4), (5.6, -1.0, 12.0, 2.0)]):
        m.box(f"moss{i}", size=(w, w * 0.8, 0.35), at=(x, y, zt + 0.12), role="moss", chamfer=0.1)
    m.box("rubble_a", size=(2.6, 2.2, 1.6), at=(-12.4, -11.6, 0.8), role="stone_light", chamfer=0.3, rot=(0, 0, 25))
    m.box("rubble_b", size=(1.8, 1.6, 1.1), at=(11.6, -12.2, 0.55), role="stone_dark", chamfer=0.25, rot=(0, 0, -20))
    return m


BUILDERS = {
    "BrokenColumn": broken_column,
    "ColumnGate": column_pair,
    "StoneHead": stone_head,
    "Urns": urns,
    "RuinWall": ruin_wall,
    "RuinTree": ruin_tree,
    "Temple": temple,
}
