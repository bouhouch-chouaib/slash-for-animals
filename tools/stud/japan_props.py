# Props du Japon féodal au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/japan_props.py", encoding="utf-8").read()); m = BUILDERS["Sakura"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (vermillon, bois sombre,
# toits ardoise, cerisiers roses). Architecture générique : aucun édifice ni emblème existant.
# Les props vont dans ServerStorage/Assets/Props/FeudalJapan, pivot au sol.

RED, RED_DARK = "#E0452B", "#B83420"
WOOD, WOOD_DARK = "#6A4630", "#4A2E1F"
ROOF, ROOF_DARK, ROOF_EDGE = "#3A5566", "#2A4050", "#56788C"
PINK, PINK_DARK, PINK_LIGHT = "#FFB7D0", "#FF8FB8", "#FFD9E6"
STONE, STONE_DARK, STONE_LIGHT = "#A8ADB4", "#80868F", "#C8CCD2"
BAMBOO, BAMBOO_DARK, LEAF = "#7CC850", "#5FA83C", "#3FA34D"
PINE, PINE_DARK = "#2F7D4F", "#24633E"
PAPER, GOLD, SAND, WATER = "#FFF3D6", "#FFD23F", "#EDE3C8", "#2E9BFF"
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
        red=r(RED, top=0.08), red_dark=f(RED_DARK), wood=r(WOOD, streaks=(WOOD_DARK, 0.3, "v")), wood_dark=r(WOOD_DARK),
        roof=r(ROOF, top=0.1), roof_dark=r(ROOF_DARK), roof_edge=f(ROOF_EDGE),
        pink=r(PINK, top=0.1), pink_dark=r(PINK_DARK), pink_light=f(PINK_LIGHT),
        stone=r(STONE, top=0.1), stone_dark=r(STONE_DARK), stone_light=r(STONE_LIGHT, top=0.1),
        bamboo=f(BAMBOO), bamboo_dark=f(BAMBOO_DARK), leaf=f(LEAF), pine=r(PINE, top=0.12), pine_dark=r(PINE_DARK),
        paper=dict(color=PAPER, noise=0.0, shade=0.0, studs=False), gold=f(GOLD),
        sand=r(SAND, top=0.06, shade=0.08), sand_line=f("#D8CCAA"), water=f(WATER),
    )
    return m


def sakura():
    # Cerisier en fleurs : tronc sombre penché, nuages de fleurs roses, pétales tombés
    m = new("Sakura")
    m.box("root", size=(2.8, 2.6, 0.8), at=(0, 0, 0.4), role="wood_dark", chamfer=0.25, taper=0.8)
    m.beam("trunk_a", start=(0, 0, 0.6), end=(0.9, 0, 4.4), role="wood_dark", width=1.6, taper=0.85)
    m.beam("trunk_b", start=(0.9, 0, 4.0), end=(-0.2, 0.2, 7.8), role="wood_dark", width=1.3, taper=0.8)
    m.beam("branch_a", start=(0.6, 0, 5.0), end=(4.0, 0.6, 7.6), role="wood_dark", width=0.8, taper=0.6)
    m.beam("branch_b", start=(0.1, 0.1, 6.0), end=(-3.8, -0.6, 8.2), role="wood_dark", width=0.8, taper=0.6)
    m.box("crown", size=(8.6, 7.4, 3.2), at=(0, 0, 9.2), role="pink", chamfer=1.1)
    m.box("crown_top", size=(5.4, 4.8, 2.2), at=(-0.3, 0, 11.5), role="pink_dark", chamfer=0.8, taper=0.8)
    for i, (x, y, z, s) in enumerate([(4.4, 0.4, 8.0, 3.2), (-4.2, -0.6, 8.6, 3.0), (0.6, 3.4, 8.6, 2.6), (0.4, -3.4, 8.2, 2.6)]):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role=("pink_dark", "pink", "pink_light", "pink")[i], chamfer=0.6)
    for i, (x, y) in enumerate([(2.2, -1.8), (-1.8, 1.6), (-2.6, -1.2), (1.2, 2.4)]):
        m.box(f"petal{i}", size=(0.7, 0.6, 0.15), at=(x, y, 0.08), role="pink_light")
    return m


def stone_lantern():
    # Lanterne de pierre : pied, colonne, chambre de lumière, chapeau débordant
    m = new("StoneLantern")
    m.box("base", size=(2.4, 2.4, 0.7), at=(0, 0, 0.35), role="stone_dark", chamfer=0.15)
    m.box("step", size=(1.6, 1.6, 0.5), at=(0, 0, 0.95), role="stone", chamfer=0.1)
    m.box("post", size=(0.9, 0.9, 2.7), at=(0, 0, 2.5), role="stone_light")
    m.box("table", size=(2.2, 2.2, 0.5), at=(0, 0, 4.05), role="stone", chamfer=0.1)
    m.box("box", size=(1.6, 1.6, 1.6), at=(0, 0, 5.05), role="stone_light")
    m.box("light", size=(1.0, 1.7, 0.9), at=(0, 0, 5.05), role="paper")
    m.box("light_b", size=(1.7, 1.0, 0.9), at=(0, 0, 5.05), role="paper")
    m.box("cap", size=(3.0, 3.0, 0.6), at=(0, 0, 6.1), role="stone_dark", chamfer=0.15)
    m.box("cap_top", size=(1.8, 1.8, 0.7), at=(0, 0, 6.7), role="stone", taper=0.5)
    m.box("knob", size=(0.6, 0.6, 0.7), at=(0, 0, 7.3), role="stone_light", chamfer=0.15)
    return m


def bamboo():
    # Bosquet de bambous : tiges segmentées, feuilles au sommet
    m = new("Bamboo")
    m.box("mound", size=(3.6, 3.0, 0.5), at=(0, 0, 0.25), role="stone_dark", chamfer=0.15)
    for i, (x, y, h) in enumerate([(0, 0, 11.0), (1.0, 0.6, 8.6), (-0.9, 0.4, 9.6), (0.4, -0.8, 7.0), (-0.8, -0.7, 6.0)]):
        m.box(f"stalk{i}", size=(0.5, 0.5, h), at=(x, y, h / 2 + 0.3), role="bamboo" if i % 2 == 0 else "bamboo_dark")
        for j in range(1, int(h // 2.2) + 1):
            m.box(f"node{i}_{j}", size=(0.65, 0.65, 0.2), at=(x, y, j * 2.2), role="bamboo_dark" if i % 2 == 0 else "bamboo")
        for k, (dx, dy) in enumerate([(0.9, 0.1), (-0.8, 0.3), (0.1, -0.9)]):
            m.beam(f"leaf{i}_{k}", start=(x, y, h - 0.4 - k * 0.7), end=(x + dx * 1.6, y + dy * 1.6, h - 1.2 - k * 0.7),
                   role="leaf", width=0.5, depth=0.2, taper=0.3)
    return m


def red_bridge():
    # Pont rouge en dos d'âne : tablier fin en arc au-dessus d'un ruisseau, garde-corps à deux lisses
    import math

    m = new("RedBridge")
    m.box("water", size=(4.6, 9.0, 0.3), at=(0, 0, 0.15), role="water", chamfer=0.1)
    for s in (-1, 1):
        m.box(f"bank{s}", size=(1.6, 9.4, 0.7), at=(s * 3.0, 0, 0.35), role="stone_dark", chamfer=0.2)
        m.box(f"bank_rock{s}", size=(1.2, 1.4, 0.9), at=(s * 3.1, -s * 3.4, 0.9), role="stone_light", chamfer=0.3)
        m.box(f"abutment{s}", size=(1.8, 4.4, 1.0), at=(s * 6.3, 0, 0.5), role="stone", chamfer=0.2)
    xs = [-6.0, -4.5, -3.0, -1.5, 0.0, 1.5, 3.0, 4.5, 6.0]
    pts = [(x, 3.2 - (x / 6.0) ** 2 * 2.3) for x in xs]
    for i in range(len(pts) - 1):
        (x0, z0), (x1, z1) = pts[i], pts[i + 1]
        length = math.hypot(x1 - x0, z1 - z0) + 0.25
        angle = -math.degrees(math.atan2(z1 - z0, x1 - x0))
        mid = ((x0 + x1) / 2, (z0 + z1) / 2)
        m.box(f"deck{i}", size=(length, 3.8, 0.45), at=(mid[0], 0, mid[1]), role="wood" if i % 2 else "wood_dark", rot=(0, angle, 0))
        for s in (-1, 1):
            m.box(f"edge{s}{i}", size=(length, 0.4, 0.7), at=(mid[0], s * 2.0, mid[1]), role="red_dark", rot=(0, angle, 0))
            m.beam(f"rail{s}{i}", start=(x0, s * 2.0, z0 + 2.0), end=(x1, s * 2.0, z1 + 2.0), role="red", width=0.45)
            m.beam(f"rail_low{s}{i}", start=(x0, s * 2.0, z0 + 1.1), end=(x1, s * 2.0, z1 + 1.1), role="red", width=0.3)
    for s in (-1, 1):
        for i, (x, z) in enumerate(pts):
            if i % 2 == 0:
                big = i in (0, len(pts) - 1)
                h = 2.9 if big else 2.4
                w = 0.7 if big else 0.5
                m.box(f"post{s}{i}", size=(w, w, h), at=(x, s * 2.0, z - 0.2 + h / 2), role="red_dark")
                if big:
                    m.box(f"cap{s}{i}", size=(0.95, 0.95, 0.5), at=(x, s * 2.0, z - 0.2 + h + 0.2), role="gold", chamfer=0.15)
        # Piles dans l'eau
        for j, x in enumerate((-1.5, 1.5)):
            z = 3.2 - (x / 6.0) ** 2 * 2.3
            m.box(f"pile{s}{j}", size=(0.6, 0.6, z), at=(x, s * 1.5, z / 2), role="red_dark")
    for j, x in enumerate((-1.5, 1.5)):
        z = 3.2 - (x / 6.0) ** 2 * 2.3
        m.box(f"pile_bar{j}", size=(0.4, 3.4, 0.4), at=(x, 0, z - 0.9), role="red_dark")
    return m


def zen_garden():
    # Jardin sec : cadre de bois, sable ratissé, trois pierres, mousse
    m = new("ZenGarden")
    m.box("frame", size=(7.0, 5.0, 0.6), at=(0, 0, 0.3), role="wood_dark", chamfer=0.1)
    m.box("sand", size=(6.2, 4.2, 0.3), at=(0, 0, 0.6), role="sand")
    for i in range(-3, 4):
        m.box(f"rake{i}", size=(5.8, 0.15, 0.1), at=(0, i * 0.55, 0.78), role="sand_line")
    for i, (x, y, w, h) in enumerate([(-1.6, 0.4, 1.6, 2.0), (1.4, -0.6, 1.2, 1.2), (2.2, 0.9, 0.9, 0.8)]):
        m.box(f"rock{i}", size=(w, w * 0.9, h), at=(x, y, 0.7 + h / 2), role=("stone_dark", "stone", "stone_light")[i], chamfer=0.3, taper=0.7)
        m.box(f"moss{i}", size=(w + 0.6, w * 0.9 + 0.6, 0.2), at=(x, y, 0.82), role="leaf")
    return m


def cloud_pine():
    # Pin taillé en nuages : tronc tordu, plateaux de verdure étagés
    m = new("CloudPine")
    m.box("root", size=(2.6, 2.4, 0.8), at=(0, 0, 0.4), role="wood_dark", chamfer=0.25, taper=0.8)
    m.beam("trunk_a", start=(0, 0, 0.6), end=(-1.0, 0, 4.0), role="wood", width=1.4, taper=0.85)
    m.beam("trunk_b", start=(-1.0, 0, 3.6), end=(0.8, 0.2, 7.4), role="wood", width=1.2, taper=0.8)
    m.beam("trunk_c", start=(0.8, 0.2, 7.0), end=(0.0, 0, 10.4), role="wood", width=1.0, taper=0.7)
    m.beam("arm_a", start=(-0.8, 0, 3.6), end=(-4.0, 0.4, 5.0), role="wood", width=0.7, taper=0.6)
    m.beam("arm_b", start=(0.6, 0.2, 6.6), end=(4.0, -0.4, 7.6), role="wood", width=0.7, taper=0.6)
    m.beam("arm_c", start=(0.2, 0.1, 7.6), end=(-2.4, 0.2, 8.4), role="wood", width=0.6, taper=0.6)
    for i, (x, y, z, w) in enumerate([(-4.2, 0.4, 5.4, 4.4), (4.2, -0.4, 8.0, 4.6), (0, 0, 10.8, 5.4), (-2.6, 0.2, 8.8, 3.2)]):
        m.box(f"pad{i}", size=(w, w * 0.85, 1.4), at=(x, y, z), role="pine" if i % 2 == 0 else "pine_dark", chamfer=0.5)
        m.box(f"pad_top{i}", size=(w * 0.6, w * 0.5, 0.9), at=(x, y, z + 1.0), role="pine_dark" if i % 2 == 0 else "pine", chamfer=0.3)
    return m


def roof_tier(m, tag, x, y, z, w, d, lift=0.9):
    # Toit à bords relevés : dalle sombre, dessus plus petit, coins qui remontent
    m.box(f"eave{tag}", size=(w, d, 0.7), at=(x, y, z + 0.35), role="roof_dark", chamfer=0.15)
    m.box(f"roof{tag}", size=(w * 0.78, d * 0.78, 1.0), at=(x, y, z + 1.1), role="roof", chamfer=0.2, taper=0.8)
    m.box(f"edge{tag}", size=(w + 0.3, d + 0.3, 0.25), at=(x, y, z + 0.15), role="roof_edge")
    for i, (sx, sy) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        m.box(f"tip{tag}{i}", size=(1.4, 1.4, lift), at=(x + sx * (w / 2 - 0.5), y + sy * (d / 2 - 0.5), z + 0.5 + lift / 2), role="roof_dark", taper=0.4)
        m.box(f"tip_gold{tag}{i}", size=(0.5, 0.5, 0.5), at=(x + sx * (w / 2 - 0.5), y + sy * (d / 2 - 0.5), z + 0.6 + lift), role="gold")


def pagoda():
    # Repère : la pagode à cinq étages, murs rouges et crème, toits ardoise à coins relevés, flèche dorée
    m = new("Pagoda")
    m.box("terrace_a", size=(22.0, 20.0, 1.4), at=(0, 0, 0.7), role="stone_dark", chamfer=0.3)
    m.box("terrace_b", size=(17.0, 15.0, 1.2), at=(0, 0, 2.0), role="stone", chamfer=0.25)
    for i in range(4):
        m.box(f"stair{i}", size=(5.0, 1.3, 2.6 - i * 0.65), at=(0, -7.9 - i * 1.2, (2.6 - i * 0.65) / 2), role="stone_light")
    for s in (-1, 1):
        m.box(f"lantern_post{s}", size=(0.8, 0.8, 2.6), at=(s * 6.0, -6.0, 3.8), role="stone_light")
        m.box(f"lantern{s}", size=(1.6, 1.6, 1.4), at=(s * 6.0, -6.0, 5.7), role="paper")
        m.box(f"lantern_cap{s}", size=(2.4, 2.4, 0.5), at=(s * 6.0, -6.0, 6.6), role="stone_dark", chamfer=0.1)
    z = 2.6
    w = 12.0
    for i in range(5):
        h = 4.6 - i * 0.3
        m.box(f"wall{i}", size=(w, w, h), at=(0, 0, z + h / 2), role="red" if i % 2 == 0 else "paper", chamfer=0.1)
        for s in (-1, 1):
            for t in (-1, 1):
                m.box(f"col{i}{s}{t}", size=(0.8, 0.8, h), at=(s * (w / 2 - 0.2), t * (w / 2 - 0.2), z + h / 2), role="wood_dark")
        m.box(f"rail{i}", size=(w + 0.3, w + 0.3, 0.5), at=(0, 0, z + 0.9), role="wood_dark")
        if i == 0:
            m.box("door", size=(3.0, 0.5, 3.4), at=(0, -w / 2 - 0.05, z + 1.7), role="wood_dark", chamfer=0.2)
            m.box("door_gold", size=(0.5, 0.55, 0.5), at=(0, -w / 2 - 0.1, z + 1.8), role="gold")
        else:
            m.box(f"window{i}", size=(w * 0.4, 0.4, h * 0.4), at=(0, -w / 2 - 0.05, z + h * 0.6), role="paper" if i % 2 == 0 else "wood_dark")
        z += h
        roof_tier(m, f"T{i}", 0, 0, z, w + 5.0, w + 5.0)
        z += 1.5
        w -= 1.9
    m.box("spire_base", size=(1.6, 1.6, 1.0), at=(0, 0, z + 0.4), role="roof_dark", chamfer=0.2)
    m.box("spire", size=(0.6, 0.6, 5.0), at=(0, 0, z + 3.2), role="gold")
    for i in range(3):
        m.box(f"spire_ring{i}", size=(1.5 - i * 0.3, 1.5 - i * 0.3, 0.35), at=(0, 0, z + 1.8 + i * 1.1), role="gold")
    m.box("spire_tip", size=(0.9, 0.9, 0.9), at=(0, 0, z + 6.0), role="gold", rot=(0, 45, 0))
    return m


BUILDERS = {
    "Sakura": sakura,
    "StoneLantern": stone_lantern,
    "Bamboo": bamboo,
    "RedBridge": red_bridge,
    "ZenGarden": zen_garden,
    "CloudPine": cloud_pine,
    "Pagoda": pagoda,
}
