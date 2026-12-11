# Props des Pics célestes au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/sky_props.py", encoding="utf-8").read()); m = BUILDERS["Cloud"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (nuage, pierre du ciel, or).
# Les props vont dans ServerStorage/Assets/Props/SkyPeaks, pivot au sol.

CLOUD, CLOUD_SHADE = "#FFFFFF", "#DCE8FA"
STONE, STONE_DARK, STONE_LIGHT = "#A9B6DC", "#8090C0", "#CDD6F0"
GRASS, GRASS_DARK = "#8FE6A0", "#6FCB86"
GOLD, WHITE, WOOD_DARK = "#FFD23F", "#FFF8EC", "#76461C"
CRYSTAL, CRYSTAL_DARK = "#9FD3F5", "#6FB4E6"
PINK, PINK_DARK = "#FFB8D9", "#FF8FC0"
RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE = "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.025)
        k.setdefault("shade", 0.12)
        return dict(color=c, **k)

    def f(c):
        return dict(color=c, noise=0.02, shade=0.08, studs=False)

    m.palette(
        cloud=r(CLOUD, shade=0.06, top=0.04), cloud_shade=r(CLOUD_SHADE, shade=0.06),
        stone=r(STONE, top=0.1), stone_dark=r(STONE_DARK), stone_light=r(STONE_LIGHT, top=0.1),
        grass=r(GRASS, top=0.12), grass_dark=r(GRASS_DARK), gold=f(GOLD), white=f(WHITE), wood=r(WOOD_DARK),
        crystal=f(CRYSTAL), crystal_dark=f(CRYSTAL_DARK), pink=r(PINK, top=0.1), pink_dark=r(PINK_DARK),
        water=f(BLUE), water_light=f("#9FD3F5"),
        red=f(RED), orange=f(ORANGE), yellow=f(YELLOW), green=f(GREEN), blue=f(BLUE), purple=f(PURPLE),
    )
    return m


def puff(m, tag, x, y, z, s, shade=False):
    m.box(f"puff{tag}", size=(s, s * 0.85, s * 0.62), at=(x, y, z), role="cloud_shade" if shade else "cloud", chamfer=s * 0.2)


def cloud():
    # Nuage posé au sol : boules blanches collées
    m = new("Cloud")
    for i, (x, y, z, s) in enumerate([(0, 0, 1.6, 5.2), (-2.8, 0.3, 1.2, 3.8), (2.9, -0.2, 1.3, 4.0), (0.6, 0.4, 3.6, 3.4), (-1.4, -1.6, 0.9, 2.8)]):
        puff(m, i, x, y, z, s, shade=(i == 4))
    return m


def sky_rock():
    # Aiguille de pierre du ciel : herbe au sommet, collier de nuage à mi-hauteur
    m = new("SkyRock")
    m.box("base", size=(4.6, 4.2, 3.0), at=(0, 0, 1.5), role="stone_dark", chamfer=0.4, taper=0.85)
    m.box("mid", size=(3.6, 3.2, 4.0), at=(0.2, 0, 4.8), role="stone", chamfer=0.4, taper=0.85)
    m.box("top", size=(2.6, 2.4, 3.0), at=(0.4, 0.1, 8.0), role="stone_light", chamfer=0.3, taper=0.8)
    m.box("grass", size=(2.4, 2.2, 0.5), at=(0.4, 0.1, 9.6), role="grass", chamfer=0.15)
    m.box("side", size=(2.4, 2.2, 3.4), at=(-2.6, 0.6, 1.7), role="stone", chamfer=0.4, taper=0.7)
    m.box("side_grass", size=(1.6, 1.4, 0.4), at=(-2.6, 0.6, 3.5), role="grass", chamfer=0.1)
    for i, (x, y, s) in enumerate([(-1.8, -1.6, 2.6), (2.2, -1.2, 2.4), (1.6, 1.8, 2.2)]):
        puff(m, i, x, y, 4.6, s)
    return m


def wind_flags():
    # Deux mâts dorés reliés par une guirlande de fanions de couleur
    m = new("WindFlags")
    for s in (-1, 1):
        m.box(f"foot{s}", size=(1.6, 1.6, 0.8), at=(s * 3.4, 0, 0.4), role="stone", chamfer=0.15)
        m.box(f"pole{s}", size=(0.6, 0.6, 7.0 + s * 0.8), at=(s * 3.4, 0, 0.8 + (7.0 + s * 0.8) / 2), role="wood")
        m.box(f"cap{s}", size=(1.0, 1.0, 0.8), at=(s * 3.4, 0, 8.2 + s * 0.8), role="gold", chamfer=0.2, taper=0.5)
    m.beam("rope", start=(-3.4, 0, 6.6), end=(3.4, 0, 7.8), role="white", width=0.25)
    for i, c in enumerate(("red", "yellow", "green", "blue", "purple")):
        x = -2.4 + i * 1.2
        m.box(f"flag{i}", size=(0.9, 0.2, 1.4), at=(x, 0, 6.05 + i * 0.21), role=c, taper=0.5, rot=(180, 0, 0))
    return m


def sky_crystal():
    # Cristaux du ciel bleu pâle sur un coussin de nuage
    m = new("SkyCrystal")
    puff(m, "a", 0, 0, 0.9, 4.2)
    puff(m, "b", -1.8, 0.4, 0.7, 2.6, shade=True)
    for i, (x, y, h, w, tilt) in enumerate([(0, 0, 6.0, 1.6, 0), (1.2, 0.3, 4.0, 1.2, 14), (-1.0, -0.3, 3.4, 1.1, -16)]):
        m.box(f"shard{i}", size=(w, w, h), at=(x, y, 1.2 + h / 2), role="crystal" if i != 1 else "crystal_dark", taper=0.15, rot=(0, tilt, 0))
    m.box("spark", size=(0.6, 0.3, 0.6), at=(0, -0.55, 5.0), role="white", rot=(0, 45, 0))
    return m


def blossom_tree():
    # Arbre des cimes : tronc clair, houppier rose en nuage
    m = new("SkyBlossom")
    m.box("root", size=(2.6, 2.4, 0.8), at=(0, 0, 0.4), role="stone", chamfer=0.2)
    m.box("trunk", size=(1.5, 1.5, 6.0), at=(0, 0, 3.6), role="stone_light", taper=0.75, chamfer=0.2)
    m.beam("branch_a", start=(0, 0, 5.4), end=(2.6, 0.4, 7.6), role="stone_light", width=0.7, taper=0.7)
    m.beam("branch_b", start=(0, 0, 5.0), end=(-2.6, -0.4, 7.2), role="stone_light", width=0.7, taper=0.7)
    m.box("crown", size=(7.6, 6.8, 3.4), at=(0, 0, 8.6), role="pink", chamfer=1.2)
    m.box("crown_top", size=(4.8, 4.4, 2.4), at=(0.3, 0, 11.0), role="pink_dark", chamfer=0.9, taper=0.8)
    for i, (x, y, z, s) in enumerate([(3.6, -1.0, 7.6, 2.6), (-3.6, 1.0, 8.0, 2.4), (0.6, 3.2, 8.2, 2.4)]):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="pink_dark" if i % 2 else "pink", chamfer=0.5)
    return m


def sky_shrine():
    # Petit autel du ciel : socle de pierre, deux piliers, toit doré, cloche
    m = new("SkyShrine")
    m.box("step_a", size=(5.6, 4.6, 0.7), at=(0, 0, 0.35), role="stone_dark", chamfer=0.15)
    m.box("step_b", size=(4.6, 3.6, 0.7), at=(0, 0, 1.05), role="stone", chamfer=0.15)
    for s in (-1, 1):
        m.prism(f"pillar{s}", radius=0.55, height=4.2, at=(s * 1.7, 0, 3.5), role="stone_light", sides=8, turn=22.5)
    m.box("roof", size=(5.4, 3.6, 0.8), at=(0, 0, 6.0), role="gold", chamfer=0.2)
    m.box("roof_top", size=(3.4, 2.4, 0.9), at=(0, 0, 6.8), role="stone_light", chamfer=0.2, taper=0.7)
    m.box("tip", size=(0.6, 0.6, 1.2), at=(0, 0, 7.8), role="gold", taper=0.4)
    m.box("cord", size=(0.2, 0.2, 1.0), at=(0, 0, 5.1), role="white")
    m.box("bell", size=(1.3, 1.3, 1.4), at=(0, 0, 3.95), role="gold", chamfer=0.25, taper=0.7)
    puff(m, "a", -2.9, -1.2, 0.7, 2.4)
    return m


def floating_isle():
    # Repère : l'île du ciel portée par une colonne de nuages, cascade, tour dorée et arc-en-ciel
    m = new("FloatingIsle")
    for i, (x, y, z, s) in enumerate([(0, 0, 2.0, 9.0), (-4.5, 1.0, 1.6, 6.0), (4.6, -0.8, 1.7, 6.4), (0.6, 0.6, 5.6, 7.0), (-1.0, -0.4, 9.0, 5.6), (0.4, 0, 12.0, 4.6)]):
        puff(m, f"c{i}", x, y, z, s, shade=(i in (1, 4)))
    for i, (w, d, h, z) in enumerate([(5.0, 4.6, 3.0, 14.4), (9.0, 8.0, 3.0, 17.2), (14.0, 12.0, 3.2, 20.2), (18.0, 15.0, 2.4, 22.9)]):
        m.box(f"rock{i}", size=(w, d, h), at=(0, 0, z), role=("stone_dark", "stone", "stone_dark", "stone")[i], chamfer=0.5, taper=1.18)
    top = 24.1
    m.box("lawn", size=(19.0, 16.0, 1.0), at=(0, 0, top + 0.4), role="grass", chamfer=0.35)
    m.box("lawn_b", size=(8.0, 6.0, 0.6), at=(-4.0, 2.0, top + 1.1), role="grass_dark", chamfer=0.2)
    # Tour dorée
    m.box("tower_base", size=(5.0, 5.0, 1.4), at=(3.4, 1.6, top + 1.5), role="stone_light", chamfer=0.25)
    m.box("tower", size=(3.6, 3.6, 8.0), at=(3.4, 1.6, top + 6.2), role="stone_light", chamfer=0.25, taper=0.9)
    m.box("tower_band", size=(3.9, 3.9, 0.7), at=(3.4, 1.6, top + 6.4), role="gold")
    m.box("tower_door", size=(1.4, 0.4, 2.4), at=(3.4, -0.25, top + 3.4), role="stone_dark", chamfer=0.4)
    m.box("tower_deck", size=(4.6, 4.6, 0.8), at=(3.4, 1.6, top + 10.5), role="gold", chamfer=0.2)
    m.box("tower_roof", size=(3.8, 3.8, 3.4), at=(3.4, 1.6, top + 12.6), role="pink_dark", taper=0.2)
    m.box("tower_tip", size=(0.6, 0.6, 1.6), at=(3.4, 1.6, top + 14.8), role="gold", taper=0.4)
    # Arbre rose et cascade qui tombe du bord
    m.box("tree_trunk", size=(1.2, 1.2, 3.6), at=(-5.0, 2.4, top + 3.0), role="stone_light", taper=0.8)
    m.box("tree_crown", size=(5.0, 4.6, 3.0), at=(-5.0, 2.4, top + 6.0), role="pink", chamfer=1.0)
    m.box("tree_top", size=(3.0, 2.8, 1.8), at=(-4.8, 2.4, top + 8.0), role="pink_dark", chamfer=0.6, taper=0.8)
    m.box("pond", size=(5.0, 3.6, 0.5), at=(-3.6, -4.6, top + 0.85), role="water", chamfer=0.15)
    m.box("fall", size=(2.6, 0.7, 13.0), at=(-3.6, -7.85, top - 5.5), role="water")
    m.box("fall_light", size=(1.0, 0.75, 11.0), at=(-3.2, -7.9, top - 5.0), role="water_light")
    m.box("fall_lip", size=(2.6, 1.6, 0.6), at=(-3.6, -7.0, top + 0.7), role="water")
    puff(m, "splash", -3.6, -7.2, 11.2, 4.4)
    # Arc-en-ciel en gradins, de l'île vers le sol
    for k, c in enumerate(("red", "orange", "yellow", "green", "blue", "purple")):
        pts = []
        for j in range(9):
            t = j / 8
            pts.append((8.4 + 10.6 * t, -2.0, (top + 0.8) * (1 - t * t) + 6.0 * t * (1 - t) - k * 0.55 * (1 - t * 0.6)))
        for j in range(8):
            m.beam(f"bow{k}_{j}", start=pts[j], end=pts[j + 1], role=c, width=0.75, depth=1.4)
    puff(m, "bow_end", 19.0, -2.0, 1.5, 5.2)
    return m


BUILDERS = {
    "Cloud": cloud,
    "SkyRock": sky_rock,
    "WindFlags": wind_flags,
    "SkyCrystal": sky_crystal,
    "SkyBlossom": blossom_tree,
    "SkyShrine": sky_shrine,
    "FloatingIsle": floating_isle,
}
