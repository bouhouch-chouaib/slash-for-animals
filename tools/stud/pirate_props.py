# Props du Repaire de pirates au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/pirate_props.py", encoding="utf-8").read()); m = BUILDERS["PirateCannon"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (bois sombre, voiles noires, or,
# lanternes orange). Repaire de nuit, à distinguer du Récif (fond marin clair, épave). Crâne stylisé générique,
# aucun pavillon ni navire existant. Les props vont dans ServerStorage/Assets/Props/PirateCove, pivot au sol.

import math

WOOD, WOOD_DARK, WOOD_LIGHT = "#8A5A34", "#5A3722", "#B98A56"
SAIL, SAIL_DARK, BONE = "#2B2C3A", "#1C1D28", "#FFF3DC"
RED, GOLD, GOLD_DARK = "#C8323A", "#FFD23F", "#E0A92A"
IRON, IRON_LIGHT, ROPE = "#2A2D3A", "#4A5064", "#E0C48A"
ROCK, ROCK_DARK = "#4A5A6C", "#36434F"
LEAF, LEAF_DARK, THATCH = "#3FA86A", "#2C8452", "#C9A45A"
LANTERN, WATER, FOAM = "#FFA23C", "#1F8A96", "#BFEFF0"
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
        wood=r(WOOD, streaks=(WOOD_DARK, 0.25, "h")), wood_dark=r(WOOD_DARK), wood_light=r(WOOD_LIGHT, top=0.08),
        sail=f(SAIL), sail_dark=f(SAIL_DARK), bone=f(BONE), red=f(RED), gold=f(GOLD), gold_dark=f(GOLD_DARK),
        iron=f(IRON), iron_light=f(IRON_LIGHT), rope=f(ROPE), rock=r(ROCK, top=0.1), rock_dark=r(ROCK_DARK),
        leaf=r(LEAF, top=0.14), leaf_dark=r(LEAF_DARK, top=0.1), thatch=r(THATCH, top=0.1),
        lantern=dict(color=LANTERN, noise=0.0, shade=0.0, studs=False), water=f(WATER), foam=f(FOAM),
    )
    return m


def skull(m, tag, x, y, z, s=1.0, face=-1):
    # Crâne stylisé posé à plat sur une face (face = -1 : vers -Y, 1 : vers +Y) : os croisés, crâne rond, mâchoire, yeux
    for i, a in enumerate((-32, 32)):
        m.box(f"bones{tag}{i}", size=(5.0 * s, 0.2, 0.6 * s), at=(x, y + face * (0.06 + i * 0.03), z - 0.5 * s), role="bone", rot=(0, a, 0))
    m.box(f"skull{tag}", size=(2.8 * s, 0.4, 2.2 * s), at=(x, y + face * 0.18, z + 0.3 * s), role="bone", chamfer=0.16)
    m.box(f"jaw{tag}", size=(1.7 * s, 0.4, 1.0 * s), at=(x, y + face * 0.18, z - 1.1 * s), role="bone")
    for e in (-1, 1):
        m.box(f"eye{tag}{e}", size=(0.75 * s, 0.4, 0.8 * s), at=(x + e * 0.65 * s, y + face * 0.26, z + 0.2 * s), role="sail_dark")
    m.box(f"tooth{tag}", size=(0.2 * s, 0.4, 0.6 * s), at=(x, y + face * 0.26, z - 1.25 * s), role="sail_dark")


def lamp(m, tag, x, y, z, s=1.0):
    # Lanterne : z = milieu de la flamme
    m.box(f"lamp{tag}", size=(0.9 * s, 0.9 * s, 1.1 * s), at=(x, y, z), role="lantern")
    m.box(f"lamp_t{tag}", size=(1.2 * s, 1.2 * s, 0.35 * s), at=(x, y, z + 0.65 * s), role="iron")
    m.box(f"lamp_b{tag}", size=(1.2 * s, 1.2 * s, 0.3 * s), at=(x, y, z - 0.6 * s), role="iron")


def barrel(m, tag, x, y, z, r=1.2, h=2.8):
    m.prism(f"brl{tag}", radius=r, height=h, at=(x, y, z + h / 2), role="wood", sides=8, turn=22.5)
    m.prism(f"brl_mid{tag}", radius=r + 0.15, height=h * 0.4, at=(x, y, z + h / 2), role="wood_light", sides=8, turn=22.5)
    for i, k in enumerate((0.2, 0.8)):
        m.prism(f"brl_hoop{tag}{i}", radius=r + 0.12, height=0.3, at=(x, y, z + h * k), role="iron_light", sides=8, turn=22.5)


def cannon():
    # Canon sur affût à roues, pile de boulets à côté ; la gueule regarde le couloir (-Y)
    m = new("PirateCannon")
    for s in (-1, 1):
        m.box(f"cheek{s}", size=(0.7, 4.4, 1.4), at=(s * 1.15, 0.4, 1.5), role="wood")
        m.box(f"cheek_b{s}", size=(0.7, 2.2, 0.9), at=(s * 1.15, 1.3, 2.5), role="wood_light")
        for j, y in enumerate((-1.1, 1.9)):
            m.prism(f"wheel{s}{j}", radius=0.9, height=0.5, at=(s * 1.7, y, 0.83), role="wood_dark", sides=8, rot=(0, 90, 0))
            m.box(f"hub{s}{j}", size=(0.7, 0.5, 0.5), at=(s * 1.75, y, 0.9), role="gold_dark")
    m.box("bed", size=(2.0, 4.0, 0.6), at=(0, 0.4, 1.2), role="wood_dark")
    m.prism("barrel", radius=1.05, height=4.6, at=(0, -0.6, 2.9), role="iron", sides=8, rot=(90, 0, 0))
    m.prism("breech", radius=1.25, height=1.0, at=(0, 1.8, 2.9), role="iron_light", sides=8, rot=(90, 0, 0))
    m.box("knob", size=(0.7, 0.9, 0.7), at=(0, 2.6, 2.9), role="iron", chamfer=0.15)
    m.prism("band", radius=1.2, height=0.4, at=(0, 0.0, 2.9), role="gold", sides=8, rot=(90, 0, 0))
    m.prism("muzzle", radius=1.3, height=0.8, at=(0, -3.0, 2.9), role="iron_light", sides=8, rot=(90, 0, 0))
    m.prism("bore", radius=0.75, height=0.3, at=(0, -3.35, 2.9), role="sail_dark", sides=8, rot=(90, 0, 0))
    for i, (x, y, z) in enumerate([(2.65, -0.8, 0.6), (3.75, -0.8, 0.6), (3.2, 0.2, 0.6), (3.2, -0.45, 1.5)]):
        m.box(f"ball{i}", size=(1.2, 1.2, 1.2), at=(x, y, z), role="iron", chamfer=0.35)
    return m


def barrels():
    # Tonneaux, caisse clouée et lanterne allumée
    m = new("PirateBarrels")
    barrel(m, "A", -1.5, 0.4, 0)
    barrel(m, "B", 1.1, 0.9, 0)
    barrel(m, "C", -0.2, 0.7, 2.75, r=1.05, h=2.4)
    m.box("crate", size=(2.6, 2.4, 2.4), at=(2.6, -1.4, 1.2), role="wood_light", chamfer=0.1)
    for s in (-1, 1):
        m.box(f"crate_v{s}", size=(0.5, 2.6, 2.5), at=(2.6 + s * 1.1, -1.4, 1.25), role="wood_dark")
    m.box("crate_h", size=(2.0, 2.6, 0.5), at=(2.6, -1.4, 1.2), role="wood_dark")
    lamp(m, "A", 2.6, -1.4, 3.13)
    m.prism("coil", radius=1.1, height=0.7, at=(-1.4, -1.8, 0.35), role="rope", sides=8, turn=22.5)
    m.prism("coil_in", radius=0.55, height=0.2, at=(-1.4, -1.8, 0.75), role="wood_dark", sides=8, turn=22.5)
    return m


def chest():
    # Grand coffre ouvert qui déborde d'or, gemmes, tas de pièces au pied
    m = new("TreasureChest")
    m.box("heap", size=(7.0, 5.0, 0.6), at=(0, -0.4, 0.3), role="gold_dark", chamfer=0.2)
    m.box("heap_b", size=(2.6, 1.8, 0.8), at=(-2.2, -1.9, 0.7), role="gold", chamfer=0.25)
    m.box("body", size=(4.8, 2.8, 2.2), at=(0, 0.4, 1.5), role="wood", chamfer=0.1)
    for i, x in enumerate((-1.9, 0, 1.9)):
        m.box(f"band{i}", size=(0.5, 3.0, 2.3), at=(x, 0.4, 1.5), role="gold_dark")
    m.box("lock", size=(1.0, 0.3, 1.0), at=(0, -1.15, 2.0), role="iron")
    m.box("gold", size=(4.2, 2.2, 0.9), at=(0, 0.4, 2.8), role="gold", chamfer=0.3)
    m.box("gold_b", size=(2.2, 1.4, 0.7), at=(0.4, 0.5, 3.4), role="gold", chamfer=0.25)
    m.box("lid", size=(4.8, 0.8, 2.6), at=(0, 2.0, 3.7), role="wood", chamfer=0.15, rot=(-14, 0, 0))
    for i, x in enumerate((-1.9, 1.9)):
        m.box(f"lid_band{i}", size=(0.5, 1.0, 2.7), at=(x, 2.0, 3.7), role="gold_dark", rot=(-14, 0, 0))
    for i, (x, y, z, c) in enumerate([(-1.3, -0.2, 3.35, "red"), (1.5, 0.0, 3.3, "foam"), (-2.6, -1.9, 1.2, "red"), (2.2, -1.8, 0.8, "foam")]):
        m.box(f"gem{i}", size=(0.7, 0.7, 0.7), at=(x, y, z), role=c, rot=(0, 45, 0))
    m.box("goblet", size=(0.9, 0.9, 1.1), at=(2.6, -0.9, 1.1), role="gold", taper=1.3)
    return m


def palm():
    # Palmier des îles, tronc très penché, grandes palmes retombantes, noix de coco
    m = new("LeaningPalm")
    m.box("mound", size=(3.6, 3.2, 0.8), at=(0, 0, 0.4), role="rock_dark", chamfer=0.25)
    pts = [(0, 0, 0.6), (0.9, 0, 3.6), (2.3, 0, 6.6), (4.1, 0, 9.2), (6.0, 0, 11.2)]
    for i in range(len(pts) - 1):
        m.beam(f"trunk{i}", start=pts[i], end=pts[i + 1], role="wood" if i % 2 else "wood_light", width=1.6 - i * 0.15, taper=0.92)
        x, y, z = pts[i + 1]
        m.box(f"ring{i}", size=(1.75 - i * 0.15, 1.75 - i * 0.15, 0.4), at=(x, y, z - 0.1), role="wood_dark")
    cx, cz = 6.0, 11.4
    m.box("crown", size=(2.4, 2.4, 1.4), at=(cx, 0, cz + 0.2), role="leaf_dark", chamfer=0.35)
    for i in range(8):
        a = math.radians(i * 45 + 10)
        ux, uy = math.cos(a), math.sin(a)
        role = "leaf" if i % 2 else "leaf_dark"
        m.beam(f"palm{i}", start=(cx + ux * 0.6, uy * 0.6, cz + 0.6), end=(cx + ux * 3.8, uy * 3.8, cz + 1.2), role=role, width=1.5, depth=0.5, taper=1.0)
        m.beam(f"palm_t{i}", start=(cx + ux * 3.5, uy * 3.5, cz + 1.25), end=(cx + ux * 6.0, uy * 6.0, cz - 1.4), role=role, width=1.5, depth=0.5, taper=0.35)
    for i, (dx, dy) in enumerate([(0.9, -0.8), (-0.9, -0.6), (0.2, 1.0)]):
        m.box(f"coco{i}", size=(1.1, 1.1, 1.1), at=(cx + dx, dy, cz - 0.7), role="wood_dark", chamfer=0.3)
    return m


def flag_pole():
    # Pavillon noir à crâne sur un mât planté dans la roche, lanterne accrochée
    m = new("PirateFlag")
    m.box("rock", size=(3.0, 2.8, 1.4), at=(0, 0, 0.7), role="rock", chamfer=0.4, taper=0.8)
    m.box("pole", size=(0.6, 0.6, 12.0), at=(0, 0, 6.9), role="wood_dark")
    m.box("tip", size=(1.0, 1.0, 0.9), at=(0, 0, 13.1), role="gold", chamfer=0.2)
    m.box("cloth", size=(6.0, 0.3, 4.2), at=(3.2, 0, 10.4), role="sail")
    m.box("tear_a", size=(1.0, 0.3, 1.4), at=(6.6, 0, 11.6), role="sail")
    m.box("tear_b", size=(0.7, 0.3, 1.2), at=(6.5, 0, 9.4), role="sail_dark")
    skull(m, "F", 3.2, -0.15, 10.5, s=0.95)
    skull(m, "G", 3.2, 0.15, 10.5, s=0.95, face=1)  # le dos se voit aussi : les drapeaux sont tournés au hasard
    m.box("hook", size=(0.3, 1.6, 0.3), at=(0, -0.8, 6.4), role="iron")
    m.box("hook_d", size=(0.2, 0.2, 0.7), at=(0, -1.4, 6.0), role="iron")
    lamp(m, "F", 0, -1.4, 4.9)
    return m


def stilt_hut():
    # Cabane sur pilotis : plateforme de planches, murs de bois, toit de chaume, échelle, lanterne
    m = new("StiltHut")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(f"stilt{sx}{sy}", size=(0.9, 0.9, 4.6), at=(sx * 3.4, sy * 2.8, 2.3), role="wood_dark")
    m.beam("cross_a", start=(-3.4, -2.8, 0.8), end=(3.4, -2.8, 3.8), role="wood", width=0.5)
    m.beam("cross_b", start=(-3.4, 2.8, 3.8), end=(3.4, 2.8, 0.8), role="wood", width=0.5)
    m.box("floor", size=(9.0, 8.0, 0.8), at=(0, 0, 4.8), role="wood_light", chamfer=0.1)
    m.box("walls", size=(6.4, 5.0, 4.6), at=(0, 0.9, 7.4), role="wood", chamfer=0.1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(f"corner{sx}{sy}", size=(0.8, 0.8, 4.7), at=(sx * 3.1, 0.9 + sy * 2.4, 7.45), role="wood_dark")
    m.box("door", size=(1.9, 0.4, 3.4), at=(-1.2, -1.65, 6.9), role="sail_dark")
    m.box("door_top", size=(2.5, 0.5, 0.4), at=(-1.2, -1.65, 8.7), role="wood_dark")
    m.box("window", size=(1.5, 0.4, 1.4), at=(1.5, -1.65, 7.8), role="lantern")
    m.box("window_bar", size=(0.25, 0.5, 1.4), at=(1.5, -1.7, 7.8), role="wood_dark")
    m.box("roof_a", size=(9.4, 8.2, 1.4), at=(0, 0.6, 10.2), role="thatch", chamfer=0.3, taper=0.9)
    m.box("roof_b", size=(7.0, 5.8, 1.4), at=(0, 0.6, 11.5), role="thatch", chamfer=0.3, taper=0.85)
    m.box("roof_c", size=(4.4, 3.2, 1.2), at=(0, 0.6, 12.7), role="thatch", chamfer=0.3, taper=0.7)
    for s in (-1, 1):
        m.beam(f"ladder{s}", start=(-1.2 + s * 0.8, -5.2, 0.1), end=(-1.2 + s * 0.8, -3.8, 5.0), role="wood_dark", width=0.35)
    for i in range(4):
        m.box(f"rung{i}", size=(1.8, 0.35, 0.3), at=(-1.2, -4.98 + i * 0.3, 0.9 + i * 1.05), role="wood_light")
    m.box("lamp_cord", size=(0.2, 0.2, 1.2), at=(3.4, -2.8, 9.2), role="iron")
    lamp(m, "H", 3.4, -2.8, 8.0)
    return m


def anchor():
    # Grande ancre rouillée plantée de travers, chaîne au sol
    m = new("PirateAnchor")
    m.box("rock", size=(5.0, 3.4, 1.2), at=(0, 0, 0.6), role="rock", chamfer=0.35, taper=0.85)
    m.box("shank", size=(1.0, 0.9, 7.6), at=(0, 0, 4.9), role="iron_light")
    m.box("stock", size=(4.6, 0.8, 0.8), at=(0, 0, 7.4), role="wood_dark", chamfer=0.1)
    for i, (x, z, w, h) in enumerate([(0, 10.0, 1.8, 0.5), (0, 8.7, 1.8, 0.5), (-0.75, 9.35, 0.5, 1.6), (0.75, 9.35, 0.5, 1.6)]):
        m.box(f"eye{i}", size=(w, 0.6, h), at=(x, 0, z), role="iron_light")
    for s in (-1, 1):
        m.beam(f"arm{s}", start=(0, 0, 1.6), end=(s * 2.6, 0, 2.6), role="iron_light", width=1.0)
        m.beam(f"arm_b{s}", start=(s * 2.4, 0, 2.3), end=(s * 3.4, 0, 4.4), role="iron_light", width=0.9)
        m.box(f"fluke{s}", size=(1.6, 1.2, 1.2), at=(s * 3.3, 0, 4.6), role="iron", chamfer=0.2, taper=0.4)
    # Chaîne au sol : maillons à plat ajourés, reliés par des maillons debout
    ang = math.radians(-24)
    ux, uy = math.cos(ang), math.sin(ang)
    for i in range(7):
        d = i * 1.05
        cx, cy = 2.3 + ux * d, -1.0 + uy * d
        if i % 2 == 0:
            for s in (-1, 1):
                m.box(f"link{i}l{s}", size=(1.7, 0.35, 0.4), at=(cx - uy * s * 0.5, cy + ux * s * 0.5, 0.2), role="iron_light", rot=(0, 0, -24))
                m.box(f"link{i}e{s}", size=(0.35, 1.3, 0.4), at=(cx + ux * s * 0.7, cy + uy * s * 0.7, 0.2), role="iron_light", rot=(0, 0, -24))
        else:
            m.box(f"link{i}", size=(1.5, 0.35, 0.9), at=(cx, cy, 0.45), role="iron", rot=(0, 0, -24), chamfer=0.1)
    return m


def lookout():
    # Poste de guet : longue-vue dorée sur trépied, carte au trésor sur une caisse
    m = new("SpyglassLookout")
    m.box("deck", size=(7.0, 5.0, 0.6), at=(0, 0, 0.3), role="wood_light", chamfer=0.1)
    for i, (x, y) in enumerate([(-2.8, -1.5), (-0.2, -1.5), (-1.5, 1.6)]):
        m.beam(f"leg{i}", start=(x, y, 0.5), end=(-1.5, 0, 4.4), role="wood_dark", width=0.45)
    m.box("mount", size=(1.0, 1.0, 0.8), at=(-1.5, 0, 4.5), role="iron")
    m.prism("tube_a", radius=0.6, height=2.0, at=(-1.5, 1.3, 5.2), role="wood", sides=8, rot=(90, 0, 0))
    m.prism("tube_b", radius=0.75, height=2.0, at=(-1.5, -0.5, 5.2), role="gold_dark", sides=8, rot=(90, 0, 0))
    m.prism("tube_c", radius=0.95, height=1.8, at=(-1.5, -2.2, 5.2), role="gold", sides=8, rot=(90, 0, 0))
    m.prism("lens", radius=0.7, height=0.3, at=(-1.5, -3.1, 5.2), role="foam", sides=8, rot=(90, 0, 0))
    m.box("crate", size=(2.4, 2.4, 2.0), at=(1.9, 0.2, 1.55), role="wood", chamfer=0.1)
    m.box("crate_band", size=(2.5, 2.5, 0.4), at=(1.9, 0.2, 1.55), role="wood_dark")
    m.box("map", size=(2.2, 1.6, 0.15), at=(1.9, 0.0, 2.6), role="bone")
    m.box("map_x", size=(0.8, 0.2, 0.12), at=(2.3, 0.1, 2.7), role="red", rot=(0, 0, 45))
    m.box("map_y", size=(0.8, 0.2, 0.12), at=(2.3, 0.1, 2.7), role="red", rot=(0, 0, -45))
    return m


def sail_set(m, tag, x, z0, w, h, skull_s=0.0):
    # Voile carrée gonflée (bande centrale en avant) entre deux vergues, côté -Y du mât
    m.box(f"yard_t{tag}", size=(w + 1.6, 0.7, 0.7), at=(x, -0.8, z0 + h), role="wood_dark")
    m.box(f"yard_b{tag}", size=(w + 1.0, 0.6, 0.6), at=(x, -0.8, z0), role="wood_dark")
    m.box(f"sail{tag}", size=(w, 0.4, h), at=(x, -1.1, z0 + h / 2), role="sail_dark")
    m.box(f"sail_mid{tag}", size=(w - 0.8, 0.5, h * 0.72), at=(x, -1.45, z0 + h / 2), role="sail", chamfer=0.15)
    if skull_s:
        skull(m, tag, x, -1.7, z0 + h / 2, s=skull_s)


def galleon():
    # Repère : le galion entier à voiles noires, amarré à son ponton. Flanc tribord vers le couloir (-Y), proue en +X
    m = new("PirateGalleon")
    m.box("water", size=(42.0, 20.0, 0.8), at=(0, 0, 0.4), role="water", chamfer=0.2)
    m.box("foam", size=(33.0, 10.4, 0.2), at=(0.6, 1.0, 0.85), role="foam", chamfer=0.05)
    # Coque en assises, proue en marches
    layers = [(22.0, 6.2), (24.0, 7.4), (25.4, 8.4), (26.4, 9.0)]
    for i, (lx, ly) in enumerate(layers):
        z, x = 1.6 + i * 1.7, -1.6 + i * 0.1
        role = "wood" if i % 2 else "wood_dark"
        m.box(f"hull{i}", size=(lx, ly, 1.75), at=(x, 1.0, z), role=role, chamfer=0.15)
        m.box(f"bow_a{i}", size=(3.4, ly * 0.68, 1.75), at=(x + lx / 2 + 1.5, 1.0, z), role=role, chamfer=0.15)
        m.box(f"bow_b{i}", size=(2.4, ly * 0.34, 1.75), at=(x + lx / 2 + 4.0, 1.0, z), role=role, chamfer=0.15)
    m.box("trim", size=(26.8, 9.4, 0.5), at=(-1.3, 1.0, 7.5), role="gold_dark")
    m.box("deck", size=(26.0, 8.4, 0.4), at=(-1.3, 1.0, 7.9), role="wood_light")
    for s in (-1, 1):
        m.box(f"rail{s}", size=(26.4, 0.6, 1.4), at=(-1.3, 1.0 + s * 4.3, 8.3), role="wood_dark")
    # Château arrière à deux étages, fenêtres allumées
    m.box("stern_a", size=(8.6, 9.6, 3.8), at=(-11.0, 1.0, 9.6), role="wood", chamfer=0.15)
    m.box("stern_trim", size=(9.0, 10.0, 0.5), at=(-11.0, 1.0, 11.6), role="gold_dark")
    m.box("stern_b", size=(5.6, 9.2, 3.0), at=(-12.4, 1.0, 13.2), role="wood_dark", chamfer=0.15)
    m.box("stern_top", size=(6.2, 9.8, 0.5), at=(-12.4, 1.0, 14.9), role="gold_dark")
    for i, x in enumerate((-13.6, -11.0, -8.4)):
        m.box(f"win{i}", size=(1.4, 0.4, 1.6), at=(x, -3.85, 9.8), role="lantern")
        m.box(f"win_bar{i}", size=(0.25, 0.5, 1.6), at=(x, -3.9, 9.8), role="wood_dark")
    for i, x in enumerate((-13.6, -11.2)):
        m.box(f"win_b{i}", size=(1.2, 0.4, 1.2), at=(x, -3.65, 13.2), role="lantern")
    m.box("stern_lamp_post", size=(0.4, 0.4, 1.6), at=(-14.6, 1.0, 15.8), role="iron")
    lamp(m, "S", -14.6, 1.0, 17.2, s=1.3)
    # Gaillard d'avant et beaupré
    m.box("fore", size=(5.4, 7.6, 2.0), at=(10.2, 1.0, 8.9), role="wood", chamfer=0.15)
    m.box("fore_trim", size=(5.8, 8.0, 0.4), at=(10.2, 1.0, 10.0), role="gold_dark")
    m.beam("bowsprit", start=(12.0, 1.0, 9.0), end=(21.0, 1.0, 13.4), role="wood_dark", width=0.9, taper=0.6)
    # Figure de proue : un perroquet doré, ailes rabattues contre la coque
    m.beam("bird_body", start=(16.2, 1.0, 6.6), end=(18.7, 1.0, 9.4), role="gold", width=1.8)
    m.box("bird_head", size=(1.9, 1.7, 1.7), at=(19.0, 1.0, 10.0), role="gold", chamfer=0.3)
    m.box("bird_beak", size=(1.3, 0.9, 0.9), at=(20.3, 1.0, 9.9), role="gold_dark", chamfer=0.15)
    m.box("bird_beak_tip", size=(0.6, 0.7, 0.8), at=(20.7, 1.0, 9.3), role="gold_dark")
    m.box("bird_crest", size=(1.5, 0.5, 0.8), at=(18.4, 1.0, 11.0), role="red", rot=(0, 25, 0))
    for s in (-1, 1):
        m.box(f"bird_eye{s}", size=(0.5, 0.3, 0.5), at=(19.3, 1.0 + s * 0.85, 10.2), role="sail_dark")
        m.box(f"bird_wing{s}", size=(3.4, 0.5, 1.7), at=(16.9, 1.0 + s * 1.1, 8.5), role="gold_dark", rot=(0, -28, 0))
        m.box(f"bird_wing_b{s}", size=(2.2, 0.5, 1.0), at=(16.0, 1.0 + s * 1.3, 7.3), role="red", rot=(0, -28, 0))
    # Sabords et canons, côté couloir
    for i, x in enumerate((-5.4, -1.8, 1.8, 5.4)):
        m.box(f"port{i}", size=(1.6, 0.4, 1.5), at=(x, -3.35, 5.1), role="sail_dark")
        m.box(f"port_lid{i}", size=(1.8, 1.2, 0.3), at=(x, -3.8, 6.0), role="red", rot=(20, 0, 0))
        m.prism(f"gun{i}", radius=0.5, height=1.8, at=(x, -4.0, 5.0), role="iron", sides=8, rot=(90, 0, 0))
    # Mâts et voiles
    for tag, x, z0, z1 in (("M", 1.4, 8.0, 31.0), ("F", 9.8, 10.0, 26.0), ("Z", -8.6, 11.6, 25.4)):
        m.box(f"mast{tag}", size=(1.1, 1.1, z1 - z0), at=(x, 0, (z0 + z1) / 2), role="wood_dark", chamfer=0.1)
    sail_set(m, "M1", 1.4, 11.6, 9.4, 8.0, skull_s=1.35)
    sail_set(m, "M2", 1.4, 21.4, 7.4, 4.6)
    sail_set(m, "F1", 9.8, 12.4, 6.0, 6.0)
    sail_set(m, "F2", 9.8, 19.8, 4.8, 3.8)
    sail_set(m, "Z1", -8.6, 15.6, 6.4, 5.8)
    m.box("nest", size=(2.8, 2.8, 1.2), at=(1.4, 0, 27.8), role="wood", chamfer=0.15)
    m.box("nest_rim", size=(3.2, 3.2, 0.4), at=(1.4, 0, 28.5), role="gold_dark")
    for tag, x, z in (("M", 1.4, 30.2), ("F", 9.8, 25.2), ("Z", -8.6, 24.6)):
        m.box(f"pennant{tag}", size=(3.0, 0.25, 1.3), at=(x - 1.8, 0, z), role="red")
    # Cordages
    for i, (a, b) in enumerate([((20.4, 1.0, 13.0), (9.8, 0.3, 24.6)), ((9.8, 0.4, 25.0), (1.4, 0.4, 29.4)), ((1.4, 0.4, 29.4), (-8.6, 0.4, 24.0)),
                                ((-8.6, 0.4, 24.6), (-14.4, 1.0, 15.0))]):
        m.beam(f"rig{i}", start=a, end=b, role="rope", width=0.25)
    # Ponton devant le navire, tonneau et bittes d'amarrage
    m.box("pier", size=(22.0, 2.8, 0.6), at=(-2.0, -7.6, 2.2), role="wood_light", chamfer=0.1)
    for i in range(5):
        for s in (-1, 1):
            m.box(f"pile{i}{s}", size=(0.8, 0.8, 2.8), at=(-12.0 + i * 5.0, -7.6 + s * 1.2, 1.6), role="wood_dark")
    barrel(m, "P", -9.6, -7.4, 2.45, r=0.9, h=2.0)
    m.box("pier_crate", size=(1.8, 1.8, 1.8), at=(6.4, -7.4, 3.35), role="wood", chamfer=0.1)
    lamp(m, "P", 6.4, -7.4, 4.95)
    m.beam("moor", start=(-12.0, -6.4, 2.9), end=(-13.0, -3.4, 8.0), role="rope", width=0.3)
    # Rochers
    for i, (x, y, w, h) in enumerate([(-19.0, -6.8, 4.4, 4.0), (18.4, -6.6, 5.0, 3.4), (19.0, 7.4, 4.0, 5.0), (-18.6, 7.2, 4.6, 3.0)]):
        m.box(f"reef{i}", size=(w, w * 0.9, h), at=(x, y, h / 2), role="rock" if i % 2 else "rock_dark", chamfer=0.5, taper=0.65)
    return m


BUILDERS = {
    "PirateCannon": cannon,
    "PirateBarrels": barrels,
    "TreasureChest": chest,
    "LeaningPalm": palm,
    "PirateFlag": flag_pole,
    "StiltHut": stilt_hut,
    "PirateAnchor": anchor,
    "SpyglassLookout": lookout,
    "PirateGalleon": galleon,
}
