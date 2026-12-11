# Props du Paradis au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/paradise_props.py", encoding="utf-8").read()); m = BUILDERS["GoldenHarp"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (marbre blanc, or, ombres lavande, eau claire).
# Le dernier biome, la récompense : palais dans le ciel, cascades, îles flottantes, arbres blancs.
# Les statues sont des animaux ailés à auréole (pas de personnages), aucun symbole religieux, aucune œuvre existante.
# À distinguer des Cimes célestes : tout est blanc et or, bâti en marbre, avec des cascades ; pas d'arc-en-ciel ni de pierre bleue.
# Les props vont dans ServerStorage/Assets/Props/Paradise, pivot au sol.

import math

MARBLE, MARBLE_DARK, MARBLE_WHITE = "#FBF7F2", "#DCD6EC", "#FFFFFF"
GOLD, GOLD_DARK, GOLD_LIGHT = "#FFCB3A", "#E09A22", "#FFE58A"
ROSE, ROSE_DARK, HEDGE, HEDGE_DARK = "#FFFFFF", "#FFE58A", "#FBF6FF", "#DCD0F0"  # fleurs blanches à cœur d'or, feuillage blanc
ROCK, ROCK_DARK, GLOW, BLUSH = "#B4AEDC", "#8E88C4", "#FFF4B8", "#FFB6CC"
WATER, WATER_LIGHT = "#6CD4F4", "#C4F2FF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.02)
        k.setdefault("shade", 0.1)
        return dict(color=c, **k)

    def f(c, shade=0.08):
        return dict(color=c, noise=0.01, shade=shade, studs=False)

    m.palette(
        marble=r(MARBLE, top=0.05), marble_dark=r(MARBLE_DARK, top=0.05), white=r(MARBLE_WHITE, shade=0.12), white_f=f(MARBLE_WHITE, 0.14), marble_f=f(MARBLE, 0.1),
        marble_df=f(MARBLE_DARK), gold=r(GOLD, top=0.1), gold_f=f(GOLD, 0.12), gold_dark=f(GOLD_DARK), gold_light=f(GOLD_LIGHT, 0.04),
        rose=f(ROSE), rose_dark=f(ROSE_DARK), hedge=r(HEDGE, top=0.1), hedge_dark=r(HEDGE_DARK), leaf=f(GOLD_LIGHT), water=f(WATER, 0.02), water_light=f(WATER_LIGHT, 0.0),
        ink=f("#4A3A3A"), blush=f(BLUSH), gem=f(WATER, 0.0), glow=f(GLOW, 0.0), cloud=f("#FFFFFF", 0.1), cloud_dark=f("#E2DCF6", 0.04),
        rock=r(ROCK, top=0.08, shade=0.16), rock_dark=r(ROCK_DARK, shade=0.16), blossom=r("#FFFFFF", shade=0.12), blossom_dark=r("#E6DDF6"),
        trunk=f(GOLD_DARK),
    )
    return m


def ring(m, tag, x, y, z, rad, width, role, n=12, upright=False):
    pts = []
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        pts.append((x + rad * math.cos(a), y, z + rad * math.sin(a)) if upright else (x + rad * math.cos(a), y + rad * math.sin(a), z))
    for i in range(n):
        m.beam(f"ring{tag}{i}", start=pts[i], end=pts[(i + 1) % n], role=role, width=width)


def wing(m, tag, x, y, z, side, s, role="white_f", tip="gold_light"):
    # Aile en éventail : cinq plumes longues, une épaule, des pointes dorées
    m.box(f"shoulder{tag}", size=(1.6 * s, 0.8 * s, 1.8 * s), at=(x + side * 0.5 * s, y, z + 0.3 * s), role=role, chamfer=0.25 * s)
    for i, (a, length) in enumerate([(72, 4.4), (50, 5.0), (29, 4.8), (9, 4.0), (-12, 3.0)]):
        t = math.radians(a)
        dx, dz = side * math.cos(t), math.sin(t)
        yy = y + (i - 2) * 0.1 * s
        end = (x + dx * length * s, yy, z + dz * length * s)
        m.beam(f"feather{tag}{i}", start=(x + dx * 0.3 * s, yy, z + dz * 0.3 * s), end=end, role=role, width=0.45 * s, depth=1.5 * s, taper=0.95)
        m.beam(f"feather_t{tag}{i}", start=(x + dx * (length - 0.35) * s, yy, z + dz * (length - 0.35) * s), end=(x + dx * (length + 0.6) * s, yy, z + dz * (length + 0.6) * s), role=tip, width=0.5 * s, depth=1.42 * s, taper=0.5)


def rose(m, tag, x, y, z, s=1.0, role="rose"):
    m.box(f"rose{tag}", size=(1.0 * s, 1.0 * s, 0.9 * s), at=(x, y, z), role=role, chamfer=0.22 * s)
    m.box(f"rose_c{tag}", size=(0.5 * s, 1.15 * s, 0.45 * s), at=(x, y, z), role="rose_dark" if role == "rose" else "rose")


def column(m, tag, x, y, z, rad, h, sides=10):
    # Colonne de marbre à base et chapiteau dorés
    m.box(f"col_base{tag}", size=(rad * 2.9, rad * 2.9, 0.7), at=(x, y, z + 0.35), role="marble_df", chamfer=0.12)
    m.prism(f"col_torus{tag}", radius=rad * 1.22, height=0.6, at=(x, y, z + 1.0), role="gold_f", sides=sides)
    m.prism(f"col{tag}", radius=rad, height=h - 2.4, at=(x, y, z + 1.2 + (h - 2.4) / 2), role="marble", sides=sides)
    m.prism(f"col_neck{tag}", radius=rad * 1.18, height=0.5, at=(x, y, z + h - 1.1), role="gold_f", sides=sides)
    m.box(f"col_cap{tag}", size=(rad * 2.9, rad * 2.9, 0.9), at=(x, y, z + h - 0.45), role="gold_f", chamfer=0.15)


def star(m, tag, x, y, z, rad, role="gold_light", depth=0.5):
    # Étoile à quatre branches, face à -Y
    for i, (dx, dz, k) in enumerate([(0, 1, 1.0), (1, 0, 0.72), (0, -1, 1.0), (-1, 0, 0.72)]):
        m.beam(f"star{tag}{i}", start=(x, y, z), end=(x + dx * rad * k, y, z + dz * rad * k), role=role, width=depth, depth=rad * 0.42, taper=0.1)
    m.box(f"star_c{tag}", size=(rad * 0.5, depth * 1.2, rad * 0.5), at=(x, y, z), role=role, rot=(0, 45, 0))


def fall(m, tag, x, y, top, bottom, w, foam=True):
    # Nappe d'eau qui tombe, face à -Y : filets clairs, écume en bas
    h = top - bottom
    m.box(f"fall{tag}", size=(w, 0.6, h), at=(x, y, bottom + h / 2), role="water")
    m.box(f"fall_a{tag}", size=(w * 0.22, 0.3, h * 0.8), at=(x - w * 0.24, y - 0.4, bottom + h * 0.55), role="water_light")
    m.box(f"fall_b{tag}", size=(w * 0.16, 0.3, h * 0.6), at=(x + w * 0.2, y - 0.4, bottom + h * 0.45), role="water_light")
    if foam:
        m.box(f"foam{tag}", size=(w * 1.2, 1.8, 1.2), at=(x, y - 0.6, bottom + 0.4), role="cloud", chamfer=0.35)


def mist(m, tag, x, y, z, s=1.0):
    # Petit nuage : au pied d'une cascade ou sous une île
    for i, (dx, dy, dz, w) in enumerate([(0, 0, 0, 3.4), (-1.9, 0.5, -0.3, 2.4), (1.8, -0.4, -0.2, 2.6), (0.4, 0.3, 1.0, 2.0)]):
        m.box(f"mist{tag}{i}", size=(w * s, w * 0.8 * s, w * 0.6 * s), at=(x + dx * s, y + dy * s, z + dz * s), role="cloud" if i % 2 == 0 else "cloud_dark", chamfer=w * 0.18 * s)


def blossom(m, tag, x, y, z, w):
    # Houppier blanc en trois blocs, quelques fleurs dorées
    m.box(f"bl_a{tag}", size=(w, w * 0.86, w * 0.5), at=(x, y, z), role="blossom", chamfer=w * 0.16)
    m.box(f"bl_b{tag}", size=(w * 0.68, w * 0.62, w * 0.4), at=(x + w * 0.06, y, z + w * 0.4), role="blossom", chamfer=w * 0.13)
    m.box(f"bl_c{tag}", size=(w * 0.5, w * 0.5, w * 0.34), at=(x - w * 0.34, y + w * 0.1, z - w * 0.18), role="blossom_dark", chamfer=w * 0.1)
    for i, (dx, dz) in enumerate([(-0.3, 0.1), (0.25, -0.08), (0.05, 0.42)]):
        m.box(f"bl_f{tag}{i}", size=(w * 0.1, w * 0.1, w * 0.1), at=(x + dx * w, y - w * (0.43 if i < 2 else 0.31), z + dz * w), role="gold_light")


def tree(m, tag, x, y, z, s=1.0):
    # Arbre blanc à tronc d'or
    m.box(f"tr_root{tag}", size=(1.8 * s, 1.6 * s, 0.8 * s), at=(x, y, z + 0.4 * s), role="trunk", taper=0.7)
    m.box(f"tr{tag}", size=(1.0 * s, 1.0 * s, 5.4 * s), at=(x, y, z + 2.9 * s), role="trunk")
    for k in (-1, 1):
        m.beam(f"tr_arm{tag}{k}", start=(x, y, z + 3.4 * s), end=(x + k * 3.0 * s, y - 0.3 * s, z + 5.4 * s), role="trunk", width=0.6 * s, taper=0.7)
        blossom(m, f"{tag}{k}", x + k * 3.5 * s, y - 0.5 * s, z + 5.9 * s, 3.4 * s)
    blossom(m, f"{tag}T", x, y, z + 6.6 * s, 5.2 * s)


def winged_cat(m, tag, x, y, z, s=1.0):
    # Chat ailé assis, auréole : le gardien du Paradis (une statue d'animal, pas de personnage)
    def at(dx, dy, dz):
        return (x + dx * s, y + dy * s, z + dz * s)

    def sz(a, b, c):
        return (a * s, b * s, c * s)

    m.box(f"cat_body{tag}", size=sz(3.6, 3.4, 4.4), at=at(0, 0.3, 2.1), role="white_f", chamfer=0.6 * s, taper=0.8)
    m.box(f"cat_chest{tag}", size=sz(2.2, 0.7, 2.4), at=at(0, -1.25, 1.9), role="marble_f", chamfer=0.2 * s)
    m.box(f"cat_head{tag}", size=sz(3.8, 3.2, 3.0), at=at(0, -0.3, 5.6), role="white_f", chamfer=0.55 * s)
    m.box(f"cat_collar{tag}", size=sz(3.0, 2.8, 0.5), at=at(0, -0.1, 4.2), role="gold_f")
    for k in (-1, 1):
        m.box(f"cat_ear{tag}{k}", size=sz(1.3, 0.9, 1.5), at=at(k * 1.2, -0.2, 7.6), role="white_f", taper=0.15)
        m.box(f"cat_ear_in{tag}{k}", size=sz(0.6, 0.3, 0.8), at=at(k * 1.2, -0.6, 7.4), role="blush", taper=0.2)
        m.box(f"cat_eye{tag}{k}", size=sz(0.5, 0.3, 0.8), at=at(k * 0.95, -1.9, 5.9), role="ink")
        m.box(f"cat_cheek{tag}{k}", size=sz(0.6, 0.25, 0.4), at=at(k * 1.4, -1.85, 5.1), role="blush")
        m.box(f"cat_paw{tag}{k}", size=sz(1.2, 1.8, 0.9), at=at(k * 1.0, -1.5, 0.45), role="white_f", chamfer=0.2 * s)
        wing(m, f"{tag}{k}", x + k * 1.5 * s, y + 1.6 * s, z + 2.7 * s, k, 1.5 * s)
    m.box(f"cat_nose{tag}", size=sz(0.5, 0.3, 0.35), at=at(0, -1.95, 5.3), role="blush")
    m.beam(f"cat_tail{tag}", start=at(1.4, 1.2, 0.3), end=at(3.0, 1.4, 2.7), role="white_f", width=0.8 * s, taper=0.8)
    m.box(f"cat_pin{tag}", size=sz(0.3, 0.3, 4.6), at=at(0, 1.2, 7.9), role="gold_dark")
    ring(m, tag, x, y - 0.5 * s, z + 9.9 * s, 1.7 * s, 0.5 * s, "gold_light", n=10)


def island(m, rad, height):
    # Rocher flottant : cône de roche à l'envers, dalle de marbre à liseré d'or. Renvoie la hauteur du dessus
    radii = [0.12, 0.34, 0.62, 0.86, 0.98]
    z = 0.0
    for i, frac in enumerate([0.32, 0.28, 0.24, 0.16]):
        h = height * frac
        m.prism(f"rock{i}", radius=rad * radii[i], height=h, at=(0, 0, z + h / 2), role="rock" if i % 2 else "rock_dark", sides=9, taper=radii[i + 1] / radii[i], turn=i * 17)
        z += h
    m.prism("deck", radius=rad * 1.04, height=0.8, at=(0, 0, height + 0.1), role="marble", sides=12)
    m.prism("deck_rim", radius=rad * 1.08, height=0.4, at=(0, 0, height + 0.1), role="gold_f", sides=12)
    mist(m, "B", 0, 0, 1.9, 1.6)
    return height + 0.5


def harp():
    # Harpe dorée sur un socle de marbre
    m = new("GoldenHarp")
    m.box("slab", size=(6.4, 3.6, 0.8), at=(0, 0, 0.4), role="marble_dark", chamfer=0.2)
    m.box("plinth", size=(5.2, 2.6, 0.9), at=(0, 0, 1.2), role="marble", chamfer=0.15)
    m.box("sole", size=(4.4, 1.5, 0.8), at=(0, 0, 2.0), role="gold_f", chamfer=0.15)
    m.beam("pillar", start=(-1.9, 0, 2.2), end=(-2.3, 0, 9.8), role="gold_f", width=0.85)
    m.beam("sound_a", start=(1.6, 0, 2.2), end=(2.6, 0, 6.0), role="gold_f", width=1.2)
    m.beam("sound_b", start=(2.55, 0, 5.8), end=(2.2, 0, 8.2), role="gold_f", width=1.0)
    neck = [(-2.3, 0, 9.6), (-0.9, 0, 10.0), (0.6, 0, 8.8), (2.3, 0, 8.2)]
    for i in range(3):
        m.beam(f"neck{i}", start=neck[i], end=neck[i + 1], role="gold_f", width=0.95)
    m.box("crown", size=(1.4, 1.2, 1.4), at=(-2.35, 0, 10.4), role="gold_light", chamfer=0.35)
    for i in range(6):
        k = i / 5
        x = -1.5 + k * 3.1
        top = 9.9 - max(0.0, k - 0.2) * 1.9
        m.box(f"string{i}", size=(0.16, 0.16, top - 2.4), at=(x, 0, (top + 2.4) / 2), role="white_f")
    rose(m, "A", -1.9, -0.8, 2.6)
    rose(m, "B", -1.0, -0.9, 2.4, 0.8, role="rose_dark")
    return m


def fountain():
    # Fontaine à deux vasques, jets d'eau, fleur dorée au sommet
    m = new("MarbleFountain")
    m.prism("step", radius=5.4, height=0.7, at=(0, 0, 0.35), role="marble_dark", sides=12)
    m.prism("pool", radius=4.7, height=1.7, at=(0, 0, 1.4), role="marble", sides=12)
    m.prism("pool_rim", radius=4.95, height=0.5, at=(0, 0, 2.3), role="gold_f", sides=12)
    m.prism("pool_water", radius=4.2, height=0.4, at=(0, 0, 2.45), role="water", sides=12)
    m.prism("stem", radius=1.1, height=3.6, at=(0, 0, 4.0), role="marble", sides=8)
    m.prism("bowl", radius=1.6, height=1.2, at=(0, 0, 6.0), role="marble", sides=10, taper=1.7)
    m.prism("bowl_rim", radius=2.9, height=0.4, at=(0, 0, 6.7), role="gold_f", sides=10)
    m.prism("bowl_water", radius=2.5, height=0.35, at=(0, 0, 6.85), role="water", sides=10)
    m.prism("jet", radius=0.55, height=2.4, at=(0, 0, 8.0), role="water_light", sides=8)
    m.box("bloom", size=(1.6, 1.6, 1.2), at=(0, 0, 9.4), role="gold_light", chamfer=0.35)
    for i in range(6):
        a = math.radians(i * 60 + 30)
        c, s = math.cos(a), math.sin(a)
        m.box(f"fall{i}", size=(0.8, 0.45, 4.4), at=(c * 2.95, s * 2.95, 4.6), role="water_light" if i % 2 else "water", rot=(0, 0, i * 60 + 120))
        m.box(f"foam{i}", size=(1.3, 1.3, 0.5), at=(c * 3.0, s * 3.0, 2.75), role="white_f", chamfer=0.15, rot=(0, 0, i * 60))
    return m


def garland_column():
    # Colonne entourée d'une guirlande de roses, une vasque fleurie dessus
    m = new("GarlandColumn")
    m.box("slab", size=(4.6, 4.6, 0.6), at=(0, 0, 0.3), role="marble_dark", chamfer=0.15)
    column(m, "A", 0, 0, 0.5, 1.35, 9.4)
    n = 14
    for i in range(n):
        a = math.radians(-90 + i * 52)
        z = 2.4 + i * 0.44
        x, y = math.cos(a) * 1.45, math.sin(a) * 1.45
        m.box(f"leaf{i}", size=(1.1, 0.7, 0.7), at=(x, y, z), role="leaf", chamfer=0.15, rot=(0, 0, i * 52))
        if i % 2 == 0:
            rose(m, f"G{i}", x * 1.18, y * 1.18, z + 0.1, 0.75, role="rose" if i % 4 else "rose_dark")
    m.box("urn", size=(2.2, 2.2, 1.6), at=(0, 0, 10.6), role="white", taper=1.3, chamfer=0.15)
    m.box("bush", size=(3.4, 3.2, 1.8), at=(0, 0, 12.0), role="hedge", chamfer=0.5)
    for i, (x, y, z) in enumerate([(-1.0, -1.5, 12.1), (0.8, -1.5, 12.5), (1.6, 0.2, 12.2), (0, 0, 13.0), (-1.5, 0.4, 12.5)]):
        rose(m, f"T{i}", x, y, z, 0.9, role="rose" if i % 2 else "rose_dark")
    return m


def winged_bunny():
    # Lapin de marbre ailé, auréole dorée : un clin d'œil aux animaux du jeu
    m = new("WingedBunny")
    m.box("slab", size=(5.0, 4.6, 0.7), at=(0, 0, 0.35), role="marble_dark", chamfer=0.15)
    m.box("plinth", size=(3.8, 3.4, 2.4), at=(0, 0, 1.9), role="marble")
    m.box("cap", size=(4.4, 4.0, 0.6), at=(0, 0, 3.4), role="gold_f", chamfer=0.12)
    star(m, "P", 0, -1.75, 1.9, 1.1)
    m.box("body", size=(2.6, 2.6, 2.8), at=(0, 0.1, 5.0), role="white_f", chamfer=0.45)
    m.box("head", size=(2.8, 2.4, 2.2), at=(0, -0.3, 7.2), role="white_f", chamfer=0.4)
    for k in (-1, 1):
        m.box(f"ear{k}", size=(0.8, 0.6, 2.4), at=(k * 0.75, 0, 9.2), role="white_f", chamfer=0.15, rot=(0, k * 8, 0))
        m.box(f"ear_in{k}", size=(0.4, 0.3, 1.6), at=(k * 0.75, -0.3, 9.1), role="blush", rot=(0, k * 8, 0))
        m.box(f"eye{k}", size=(0.4, 0.3, 0.6), at=(k * 0.7, -1.5, 7.4), role="ink")
        m.box(f"cheek{k}", size=(0.5, 0.25, 0.35), at=(k * 1.0, -1.45, 6.75), role="blush")
        m.box(f"paw{k}", size=(0.9, 1.4, 0.7), at=(k * 0.75, -1.1, 4.0), role="white_f", chamfer=0.15)
        wing(m, f"B{k}", k * 1.1, 0.9, 5.4, k, 0.72)
    m.box("nose", size=(0.4, 0.3, 0.3), at=(0, -1.55, 6.95), role="blush")
    m.box("halo_pin", size=(0.25, 0.25, 4.2), at=(0, 0.75, 9.2), role="gold_dark")
    ring(m, "H", 0, -0.45, 11.2, 1.3, 0.45, "gold_light", n=10)
    return m


def topiary():
    # Buisson taillé en trois boules dans un pot doré, roses
    m = new("RoseTopiary")
    m.box("pot", size=(2.8, 2.8, 2.0), at=(0, 0, 1.0), role="gold_f", taper=1.25, chamfer=0.15)
    m.box("pot_rim", size=(3.8, 3.8, 0.5), at=(0, 0, 2.1), role="white_f", chamfer=0.1)
    m.box("trunk", size=(0.8, 0.8, 8.0), at=(0, 0, 5.0), role="gold_dark")
    for i, (z, w) in enumerate([(4.2, 4.2), (7.2, 3.4), (9.6, 2.5)]):
        m.box(f"ball{i}", size=(w, w, w * 0.78), at=(0, 0, z), role="hedge" if i % 2 == 0 else "hedge_dark", chamfer=w * 0.2)
        for j in range(4):
            a = math.radians(-90 + j * 90 + i * 35)
            q = w * 0.49
            rose(m, f"{i}{j}", math.cos(a) * q, math.sin(a) * q, z + (0.4 if j % 2 else -0.3), 0.8, role="rose" if (i + j) % 2 else "rose_dark")
    rose(m, "top", 0, 0, 10.9, 1.1)
    return m


def bell():
    # Cloche dorée sous un portique de marbre
    m = new("GoldenBell")
    m.box("slab", size=(8.0, 4.0, 0.8), at=(0, 0, 0.4), role="marble_dark", chamfer=0.2)
    for k in (-1, 1):
        column(m, f"B{k}", k * 2.9, 0, 0.7, 0.75, 7.6, sides=8)
    m.box("lintel", size=(8.4, 2.6, 1.0), at=(0, 0, 8.8), role="marble", chamfer=0.15)
    m.box("gable", size=(6.4, 2.2, 1.0), at=(0, 0, 9.8), role="marble_dark", chamfer=0.15)
    m.box("gable_t", size=(3.6, 1.8, 0.9), at=(0, 0, 10.7), role="gold_f", chamfer=0.15)
    m.box("hook", size=(0.6, 0.6, 1.0), at=(0, 0, 8.0), role="gold_dark")
    m.prism("bell_top", radius=1.0, height=0.8, at=(0, 0, 7.3), role="gold_f", sides=10, taper=0.7)
    m.prism("bell", radius=1.7, height=2.4, at=(0, 0, 5.8), role="gold_f", sides=10, taper=0.6)
    m.prism("bell_lip", radius=2.0, height=0.6, at=(0, 0, 4.5), role="gold_light", sides=10)
    m.box("clapper", size=(0.8, 0.8, 1.0), at=(0, 0, 4.0), role="gold_dark", chamfer=0.2)
    for i, k in enumerate((-1, 1)):
        rose(m, f"L{k}", k * 3.2, -1.5, 8.8, 1.0, role="rose" if i else "rose_dark")
    return m


def rotunda():
    # Kiosque rond : huit colonnes, coupole dorée, petite vasque au centre
    m = new("MarbleRotunda")
    m.prism("step_a", radius=6.4, height=0.8, at=(0, 0, 0.4), role="marble_dark", sides=12)
    m.prism("step_b", radius=5.6, height=0.8, at=(0, 0, 1.2), role="marble", sides=12)
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        column(m, f"R{i}", math.cos(a) * 4.4, math.sin(a) * 4.4, 1.4, 0.6, 7.6, sides=8)
    m.prism("ring_low", radius=5.4, height=1.2, at=(0, 0, 9.5), role="marble", sides=12)
    m.prism("ring_gold", radius=5.7, height=0.5, at=(0, 0, 10.2), role="gold_f", sides=12)
    for i, (rad, z, h, t) in enumerate([(5.0, 11.2, 1.8, 0.86), (4.2, 12.8, 1.6, 0.74), (3.0, 14.1, 1.2, 0.5)]):
        m.prism(f"dome{i}", radius=rad, height=h, at=(0, 0, z), role="gold", sides=12, taper=t)
    m.box("finial", size=(1.0, 1.0, 1.6), at=(0, 0, 15.2), role="white_f", chamfer=0.2)
    m.prism("basin", radius=1.6, height=1.6, at=(0, 0, 2.4), role="white", sides=8, taper=1.2)
    m.prism("basin_water", radius=1.7, height=0.3, at=(0, 0, 3.3), role="water", sides=8)
    return m


def bell_tower():
    # Campanile : tour de marbre, cloche visible, toit doré
    m = new("MarbleBellTower")
    m.box("base", size=(8.0, 8.0, 1.4), at=(0, 0, 0.7), role="marble_dark", chamfer=0.25)
    m.box("body", size=(5.8, 5.8, 11.0), at=(0, 0, 6.8), role="marble")
    for z in (5.2, 12.2):
        m.box(f"belt{z}", size=(6.4, 6.4, 0.7), at=(0, 0, z), role="gold_f")
    for k in (-1, 1):
        for j in (-1, 1):
            m.box(f"post{k}{j}", size=(1.3, 1.3, 5.0), at=(k * 2.2, j * 2.2, 14.9), role="white_f")
    m.prism("bell", radius=1.3, height=2.2, at=(0, 0, 15.0), role="gold_f", sides=8, taper=0.6)
    m.prism("bell_lip", radius=1.6, height=0.5, at=(0, 0, 13.9), role="gold_light", sides=8)
    m.box("bell_pin", size=(0.5, 0.5, 1.8), at=(0, 0, 16.8), role="gold_dark")
    m.box("eave", size=(7.0, 7.0, 0.9), at=(0, 0, 17.7), role="marble_dark", chamfer=0.15)
    m.box("roof", size=(6.2, 6.2, 4.6), at=(0, 0, 20.4), role="gold", taper=0.12)
    m.box("ball", size=(1.2, 1.2, 1.2), at=(0, 0, 23.0), role="gold_light", chamfer=0.3)
    m.box("door", size=(2.2, 0.4, 3.0), at=(0, -2.95, 2.8), role="gold_dark", chamfer=0.15)
    for i, a in enumerate((-90, 0, 90, 180)):
        t = math.radians(a)
        m.box(f"window{i}", size=(1.5, 0.4, 2.6), at=(math.cos(t) * 2.95, math.sin(t) * 2.95, 8.8), role="water", rot=(0, 0, a + 90))
        m.box(f"window_s{i}", size=(2.1, 0.6, 0.5), at=(math.cos(t) * 3.0, math.sin(t) * 3.0, 7.3), role="gold_f", rot=(0, 0, a + 90))
    return m


def gates():
    # Repère : la grande porte d'or en haut d'un escalier, soleil rayonnant et ailes au-dessus, jardins de chaque côté
    m = new("GoldenGates")
    for i, (w, d, z) in enumerate([(38.0, 20.0, 0.6), (30.0, 16.4, 1.8), (25.0, 13.0, 3.0)]):
        m.box(f"step{i}", size=(w, d, 1.3), at=(0, 1.0, z), role="marble_dark" if i % 2 == 0 else "marble", chamfer=0.2)
    m.box("carpet", size=(6.0, 13.6, 0.4), at=(0, 0.0, 3.6), role="white_f")
    for s in (-1, 1):
        m.box(f"carpet_e{s}", size=(0.6, 13.7, 0.45), at=(s * 3.1, 0.0, 3.62), role="gold_f")
        # Deux paires de colonnes
        column(m, f"G{s}a", s * 8.0, 1.0, 3.6, 1.7, 17.0, sides=12)
        column(m, f"G{s}b", s * 12.4, 1.0, 3.6, 1.35, 14.0, sides=12)
        m.box(f"wall{s}", size=(3.4, 2.0, 11.6), at=(s * 10.4, 1.8, 9.2), role="marble")
        m.box(f"wall_top{s}", size=(8.6, 4.4, 1.2), at=(s * 11.4, 1.0, 18.0), role="gold_f", chamfer=0.2)
        m.box(f"urn{s}", size=(2.4, 2.4, 1.8), at=(s * 12.8, 1.0, 19.4), role="white_f", taper=1.3)
        m.box(f"urn_b{s}", size=(3.4, 3.2, 2.0), at=(s * 12.8, 1.0, 21.0), role="hedge", chamfer=0.5)
        rose(m, f"U{s}", s * 12.8, -0.6, 21.2, 1.3)
        # Battants dorés à barreaux
        m.box(f"door_f{s}", size=(5.6, 0.8, 0.8), at=(s * 3.3, 1.0, 4.4), role="gold_f")
        m.box(f"door_m{s}", size=(5.6, 0.8, 0.8), at=(s * 3.3, 1.0, 10.2), role="gold_f")
        m.box(f"door_t{s}", size=(5.6, 0.8, 0.8), at=(s * 3.3, 1.0, 16.2), role="gold_f")
        for i in range(5):
            m.box(f"bar{s}{i}", size=(0.5, 0.5, 12.6), at=(s * (0.8 + i * 1.25), 1.0, 10.2), role="gold_light" if i % 2 else "gold_f")
        m.prism(f"door_rose{s}", radius=1.5, height=1.0, at=(s * 3.3, 0.8, 13.2), role="rose", sides=8, rot=(90, 0, 0))
        m.prism(f"door_rose_c{s}", radius=0.8, height=1.3, at=(s * 3.3, 0.8, 13.2), role="rose_dark", sides=8, rot=(90, 0, 0))
        # Jardins
        m.box(f"hedge{s}", size=(5.0, 9.0, 2.8), at=(s * 16.0, 0.4, 2.6), role="hedge", chamfer=0.5)
        for i, (dx, dy, dz) in enumerate([(-1.2, -4.2, 2.8), (1.2, -4.2, 3.2), (0, -2.0, 4.0), (0.8, 1.6, 4.0)]):
            rose(m, f"H{s}{i}", s * 16.0 + dx, dy, dz, 1.2, role="rose" if i % 2 else "rose_dark")
        wing(m, f"W{s}", s * 4.6, 1.0, 24.4, s, 2.1)
    # Fronton : poutre, soleil et rayons
    m.box("lintel", size=(21.0, 4.6, 2.4), at=(0, 1.0, 21.6), role="marble", chamfer=0.3)
    m.box("lintel_g", size=(21.6, 5.0, 0.7), at=(0, 1.0, 22.9), role="gold_f", chamfer=0.1)
    cz = 28.4
    for i in range(12):
        a = math.radians(i * 30 + 15)
        c, s = math.cos(a), math.sin(a)
        length = 8.8 if i % 2 else 7.6
        if cz + s * length > 23.0:
            m.beam(f"ray{i}", start=(c * 4.4, 1.4, cz + s * 4.4), end=(c * length, 1.4, cz + s * length), role="gold_light" if i % 2 else "gold_f", width=0.9, depth=2.0, taper=0.3)
    m.prism("sun_back", radius=5.3, height=1.8, at=(0, 1.0, cz), role="gold_f", sides=12, rot=(90, 0, 0))
    m.prism("sun", radius=4.3, height=2.6, at=(0, 1.0, cz), role="gold_light", sides=12, rot=(90, 0, 0))
    # Patte d'animal au centre du soleil, l'emblème du jeu
    m.prism("pad", radius=1.6, height=0.8, at=(0, -0.5, cz - 0.9), role="gem", sides=8, rot=(90, 0, 0))
    for i, (dx, dz) in enumerate([(-2.0, 0.6), (-0.8, 1.8), (0.8, 1.8), (2.0, 0.6)]):
        m.prism(f"toe{i}", radius=0.7, height=0.8, at=(dx, -0.5, cz + dz), role="gem", sides=8, rot=(90, 0, 0))
    return m


def cloud_bank():
    # Banc de nuages posé au sol : le couloir est au-dessus des nuages
    m = new("CloudBank")
    for i, (x, y, z, w, d, h, role) in enumerate([(0, 0, 1.3, 6.0, 4.4, 2.6, "cloud"), (-3.2, 0.3, 0.9, 3.6, 3.4, 1.8, "cloud"), (3.3, -0.2, 1.0, 4.0, 3.6, 2.0, "cloud"),
                                                    (0.8, 0.4, 2.9, 3.4, 3.0, 1.8, "cloud"), (-1.6, -1.6, 0.7, 3.0, 2.0, 1.4, "cloud_dark"), (2.0, 1.7, 0.6, 3.2, 2.0, 1.2, "cloud_dark")]):
        m.box(f"puff{i}", size=(w, d, h), at=(x, y, z), role=role, chamfer=min(w, d, h) * 0.3)
    star(m, "C", 0.8, -1.2, 3.1, 1.0)
    return m


def star_banner():
    # Colonne, potence dorée et bannière blanche à l'étoile
    m = new("StarBanner")
    m.box("slab", size=(3.6, 3.6, 0.7), at=(-2.4, 0, 0.35), role="marble_dark", chamfer=0.15)
    column(m, "P", -2.4, 0, 0.6, 0.8, 12.6, sides=8)
    m.box("ball", size=(1.3, 1.3, 1.3), at=(-2.4, 0, 13.8), role="gold_light", chamfer=0.35)
    m.box("arm", size=(6.2, 0.6, 0.6), at=(0.4, 0, 12.0), role="gold_f")
    m.box("arm_tip", size=(0.9, 0.9, 0.9), at=(3.6, 0, 12.0), role="gold_light", chamfer=0.25)
    m.box("flag_edge", size=(4.4, 0.3, 6.6), at=(1.0, 0, 8.5), role="gold_f")
    m.box("flag", size=(3.6, 0.5, 6.0), at=(1.0, 0, 8.7), role="white_f")
    m.box("flag_point_e", size=(3.1, 0.3, 3.1), at=(1.0, 0, 5.2), role="gold_f", rot=(0, 45, 0))
    m.box("flag_point", size=(2.5, 0.5, 2.5), at=(1.0, 0, 5.5), role="white_f", rot=(0, 45, 0))
    star(m, "F", 1.0, -0.3, 8.6, 1.9, depth=0.4)
    return m


def star_lantern():
    # Lanterne dorée : un cristal de lumière sous une étoile
    m = new("StarLantern")
    m.prism("foot", radius=1.6, height=0.7, at=(0, 0, 0.35), role="marble_dark", sides=8, turn=22.5)
    m.prism("stem", radius=0.5, height=4.6, at=(0, 0, 3.0), role="gold_f", sides=8)
    m.prism("knot", radius=0.9, height=0.6, at=(0, 0, 3.2), role="gold_light", sides=8)
    m.prism("cup", radius=1.0, height=0.8, at=(0, 0, 5.6), role="gold_f", sides=8, taper=1.5, turn=22.5)
    m.box("light", size=(1.9, 1.9, 2.4), at=(0, 0, 7.2), role="glow", chamfer=0.4)
    for i, (dx, dy) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        m.box(f"bar{i}", size=(0.3, 0.3, 2.6), at=(dx * 0.95, dy * 0.95, 7.2), role="gold_f")
    m.prism("cap", radius=1.7, height=0.7, at=(0, 0, 8.7), role="gold_f", sides=8, taper=0.5, turn=22.5)
    star(m, "T", 0, 0, 10.2, 1.3)
    return m


def guardian():
    # Statue du gardien : grand chat ailé sur un haut socle
    m = new("WingedGuardian")
    m.box("slab", size=(7.6, 7.0, 0.9), at=(0, 0, 0.45), role="marble_dark", chamfer=0.2)
    m.box("plinth", size=(5.6, 5.0, 5.2), at=(0, 0, 3.4), role="marble")
    m.box("plinth_band", size=(6.0, 5.4, 0.6), at=(0, 0, 1.4), role="gold_f")
    m.box("cap", size=(6.6, 6.0, 0.8), at=(0, 0, 6.3), role="gold_f", chamfer=0.15)
    star(m, "P", 0, -2.6, 3.8, 1.5)
    winged_cat(m, "G", 0, 0, 6.7)
    return m


def pearl_tree():
    # Arbre de perles : tronc d'or, fleurs blanches
    m = new("PearlTree")
    m.prism("bed", radius=3.6, height=0.9, at=(0, 0, 0.45), role="marble_dark", sides=10)
    m.prism("bed_rim", radius=3.8, height=0.4, at=(0, 0, 0.9), role="gold_f", sides=10)
    m.prism("soil", radius=3.2, height=0.4, at=(0, 0, 1.0), role="blossom_dark", sides=10)
    tree(m, "A", 0, 0, 1.0, 1.9)
    return m


def cascade():
    # Mur d'eau : l'eau déborde d'une vasque haute et tombe dans un bassin, entre deux colonnes fleuries
    m = new("CascadeWall")
    m.box("pool", size=(13.0, 7.0, 1.6), at=(0, -1.0, 0.8), role="marble", chamfer=0.2)
    m.box("pool_rim", size=(13.4, 7.4, 0.5), at=(0, -1.0, 1.5), role="gold_f", chamfer=0.1)
    m.box("pool_water", size=(12.0, 6.0, 0.4), at=(0, -1.0, 1.7), role="water")
    m.box("wall", size=(10.0, 3.0, 10.0), at=(0, 2.0, 5.0), role="marble")
    m.box("wall_top", size=(11.0, 4.0, 0.8), at=(0, 1.8, 10.4), role="gold_f", chamfer=0.15)
    m.box("basin", size=(8.0, 3.4, 1.4), at=(0, 1.6, 11.5), role="white", taper=1.15)
    m.box("basin_water", size=(7.4, 3.0, 0.4), at=(0, 1.5, 12.1), role="water")
    fall(m, "W", 0, 0.3, 12.0, 1.7, 5.6)
    for k in (-1, 1):
        column(m, f"C{k}", k * 6.0, 2.0, 0.0, 0.9, 12.4, sides=8)
        m.box(f"urn{k}", size=(1.8, 1.8, 1.4), at=(k * 6.0, 2.0, 13.1), role="white_f", taper=1.3)
        blossom(m, f"U{k}", k * 6.0, 2.0, 14.6, 3.0)
    return m


def floating_garden():
    # Île flottante au jardin : un arbre, un bassin, une cascade qui tombe dans un nuage
    m = new("FloatingGarden")
    top = island(m, 9.0, 15.0)
    tree(m, "A", -2.6, 1.6, top, 1.5)
    m.prism("pond", radius=3.2, height=0.5, at=(3.6, -3.4, top + 0.1), role="water", sides=10)
    m.box("spill", size=(3.0, 3.6, 0.4), at=(4.2, -6.6, top + 0.1), role="water")
    fall(m, "F", 4.2, -8.2, top + 0.2, 2.0, 3.2, foam=False)
    mist(m, "F", 4.2, -8.2, 2.0)
    column(m, "C", 5.4, 3.2, top - 0.2, 0.7, 6.0, sides=8)
    star(m, "C", 5.4, 3.2, top + 7.3, 1.6)
    return m


def floating_shrine():
    # Île flottante au kiosque : coupole d'or, cristal de lumière, deux cascades
    m = new("FloatingShrine")
    top = island(m, 11.0, 17.0)
    m.prism("step", radius=6.2, height=0.7, at=(0, 0.6, top + 0.35), role="marble_dark", sides=12)
    for i in range(6):
        a = math.radians(i * 60 + 30)
        column(m, f"S{i}", math.cos(a) * 4.6, 0.6 + math.sin(a) * 4.6, top + 0.6, 0.6, 7.0, sides=8)
    m.prism("ring", radius=5.6, height=1.0, at=(0, 0.6, top + 8.0), role="marble", sides=12)
    m.prism("ring_gold", radius=5.9, height=0.4, at=(0, 0.6, top + 8.6), role="gold_f", sides=12)
    for i, (rad, z, h, t) in enumerate([(5.2, 9.5, 1.6, 0.84), (4.3, 11.0, 1.4, 0.7), (3.0, 12.2, 1.0, 0.45)]):
        m.prism(f"dome{i}", radius=rad, height=h, at=(0, 0.6, top + z), role="gold", sides=12, taper=t)
    m.box("spire", size=(0.5, 0.5, 2.4), at=(0, 0.6, top + 13.6), role="gold_light", taper=0.3)
    m.prism("crystal_foot", radius=1.4, height=0.8, at=(0, 0.6, top + 1.0), role="gold_f", sides=8)
    m.box("crystal", size=(1.8, 1.8, 3.0), at=(0, 0.6, top + 2.9), role="glow", taper=0.5, chamfer=0.3)
    tree(m, "A", -7.6, -2.6, top, 1.0)
    for i, (x, y, w) in enumerate([(-4.4, -10.2, 2.6), (6.0, -9.4, 3.4)]):
        m.box(f"spill{i}", size=(w, 3.4, 0.4), at=(x, y + 1.9, top + 0.1), role="water")
        fall(m, f"F{i}", x, y, top + 0.2, 2.2, w, foam=False)
        mist(m, f"F{i}", x, y, 2.2)
    return m


def palace():
    # Final du jeu : le palais céleste, au bout du couloir. y = 0 au bout du couloir (70 de large), le joueur
    # arrive par -Y. Parvis, grand escalier jusqu'au plateau (z = 45), cascades en gradins de chaque côté,
    # puis la porte de lumière entre deux tours, deux ailes géantes et une auréole.
    m = new("CelestialPalace")
    m.box("court", size=(70.0, 16.0, 1.0), at=(0, 8.0, 0.5), role="marble")
    m.prism("medal_rim", radius=6.4, height=0.3, at=(0, 7.5, 1.0), role="gold_f", sides=16)
    m.prism("medal", radius=5.6, height=0.3, at=(0, 7.5, 1.08), role="white_f", sides=16)
    m.box("medal_star", size=(5.4, 5.4, 0.3), at=(0, 7.5, 1.16), role="gold_light", rot=(0, 0, 45))
    m.box("medal_star_b", size=(3.4, 3.4, 0.3), at=(0, 7.5, 1.24), role="gold_f")
    # Grand escalier : 15 marches, tapis d'or
    n, rise, run = 15, 3.0, 3.2
    for i in range(n):
        h = (i + 1) * rise
        y = 16.0 + i * run + run / 2
        m.box(f"step{i}", size=(30.0, run + 0.1, h), at=(0, y, h / 2), role="marble" if i % 2 else "white")
        m.box(f"runner{i}", size=(9.0, run + 0.2, 0.3), at=(0, y - 0.1, h + 0.05), role="gold_light")
        m.box(f"runner_face{i}", size=(9.0, 0.3, rise), at=(0, y - run / 2 - 0.1, h - rise / 2), role="gold_f")
    for s in (-1, 1):
        # Rampes en gradins, une lanterne sur chacune
        for j in range(5):
            h = (j + 1) * 9.0 + 2.0
            y = 16.0 + j * 9.6 + 4.8
            m.box(f"rail{s}{j}", size=(3.0, 9.7, h), at=(s * 16.5, y, h / 2), role="marble_dark")
            m.box(f"rail_cap{s}{j}", size=(3.6, 10.0, 0.6), at=(s * 16.5, y, h + 0.3), role="gold_f")
            m.box(f"lamp{s}{j}", size=(1.7, 1.7, 2.4), at=(s * 16.5, y - 3.2, h + 1.8), role="glow", chamfer=0.4)
            m.box(f"lamp_cap{s}{j}", size=(2.2, 2.2, 0.8), at=(s * 16.5, y - 3.2, h + 3.3), role="gold_f", taper=0.3)
        # Trois gradins de roche de chaque côté : l'eau passe de l'un à l'autre
        for j in range(3):
            y0, top = 16.0 + j * 16.0, (j + 1) * 15.0
            m.box(f"tier{s}{j}", size=(17.0, 16.1, top), at=(s * 26.5, y0 + 8.0, top / 2), role="rock" if j % 2 == 0 else "rock_dark")
            m.box(f"tier_top{s}{j}", size=(17.4, 16.4, 0.8), at=(s * 26.5, y0 + 8.0, top + 0.1), role="marble")
            m.box(f"tier_rim{s}{j}", size=(17.6, 0.7, 1.1), at=(s * 26.5, y0 - 0.05, top + 0.15), role="gold_f")
            m.box(f"stream{s}{j}", size=(7.4, 15.8, 0.4), at=(s * 29.4, y0 + 8.0, top + 0.6), role="water")
            fall(m, f"T{s}{j}", s * 29.4, y0 - 0.3, top + 0.7, top - 14.3, 7.0)
        m.box(f"pool{s}", size=(11.0, 7.0, 0.5), at=(s * 28.6, 12.2, 1.15), role="water")
        m.box(f"pool_rim{s}", size=(11.8, 7.8, 0.5), at=(s * 28.6, 12.2, 1.0), role="gold_f")
        # Sur les gradins : un gardien, un arbre, une lanterne
        m.box(f"g_plinth{s}", size=(5.0, 4.6, 2.6), at=(s * 21.6, 22.0, 16.7), role="marble")
        m.box(f"g_cap{s}", size=(5.6, 5.2, 0.6), at=(s * 21.6, 22.0, 18.2), role="gold_f")
        winged_cat(m, f"A{s}", s * 21.6, 22.0, 18.4, 0.9)
        tree(m, f"B{s}", s * 21.8, 39.0, 30.4, 1.5)
        tree(m, f"C{s}", s * 21.8, 55.0, 45.4, 1.2)
    # Terrasse du haut, au niveau du plateau
    m.box("terrace", size=(100.0, 36.0, 3.0), at=(0, 82.0, 43.5), role="marble")
    m.box("terrace_rim", size=(100.6, 0.8, 1.0), at=(0, 64.2, 44.7), role="gold_f")
    m.box("gate_base", size=(48.0, 20.0, 2.0), at=(0, 82.0, 46.0), role="marble_dark", chamfer=0.3)
    Z = 47.0
    # Porte de lumière entre deux piliers
    m.box("door", size=(16.4, 1.2, 30.0), at=(0, 74.4, Z + 15.0), role="glow")
    m.prism("door_arch", radius=8.2, height=1.2, at=(0, 74.4, Z + 30.0), role="glow", sides=16, rot=(90, 0, 0))
    m.box("door_core", size=(8.0, 0.6, 24.0), at=(0, 73.7, Z + 12.0), role="white_f")
    m.prism("door_core_arch", radius=4.0, height=0.6, at=(0, 73.7, Z + 24.0), role="white_f", sides=12, rot=(90, 0, 0))
    m.box("lintel", size=(18.0, 11.0, 9.0), at=(0, 80.5, Z + 34.0), role="white")
    for s in (-1, 1):
        m.box(f"pier{s}", size=(9.0, 12.0, 38.5), at=(s * 12.6, 80.0, Z + 19.25), role="white")
        for j, z in enumerate((3.0, 30.0)):
            m.box(f"pier_band{s}{j}", size=(9.6, 12.6, 1.4), at=(s * 12.6, 80.0, Z + z), role="gold_f")
        column(m, f"D{s}", s * 12.6, 73.0, Z, 1.7, 30.0, sides=12)
        star(m, f"D{s}", s * 12.6, 73.8, Z + 34.4, 2.4)
        # Tours à coupole d'or, fenêtres de lumière
        m.box(f"link{s}", size=(6.0, 8.0, 26.0), at=(s * 19.4, 82.0, Z + 13.0), role="marble")
        m.prism(f"tower{s}", radius=6.2, height=40.0, at=(s * 27.4, 82.0, Z + 20.0), role="white", sides=10)
        for j, z in enumerate((2.0, 26.0, 39.4)):
            m.prism(f"tower_band{s}{j}", radius=6.6, height=1.2, at=(s * 27.4, 82.0, Z + z), role="gold_f", sides=10)
        for j, z in enumerate((12.0, 32.0)):
            m.box(f"tower_win{s}{j}", size=(2.4, 0.8, 6.0), at=(s * 27.4, 75.9, Z + z), role="glow")
        for j, (rad, z, h, t) in enumerate([(6.4, 41.5, 3.0, 0.84), (5.4, 44.2, 2.6, 0.68), (3.7, 46.4, 2.0, 0.4)]):
            m.prism(f"tower_dome{s}{j}", radius=rad, height=h, at=(s * 27.4, 82.0, Z + z), role="gold", sides=10, taper=t)
        m.box(f"tower_spire{s}", size=(1.2, 1.2, 8.0), at=(s * 27.4, 82.0, Z + 51.0), role="gold_light", taper=0.15)
        # Petites tours au bout de la terrasse
        m.prism(f"turret{s}", radius=4.2, height=24.0, at=(s * 41.0, 84.0, Z + 11.0), role="marble", sides=8, turn=22.5)
        m.prism(f"turret_band{s}", radius=4.6, height=1.0, at=(s * 41.0, 84.0, Z + 22.6), role="gold_f", sides=8, turn=22.5)
        m.prism(f"turret_roof{s}", radius=4.8, height=9.0, at=(s * 41.0, 84.0, Z + 27.5), role="gold", sides=8, turn=22.5, taper=0.08)
        m.box(f"turret_win{s}", size=(1.8, 0.8, 4.4), at=(s * 41.0, 79.9, Z + 14.0), role="glow")
        m.box(f"wall{s}", size=(8.0, 5.0, 14.0), at=(s * 35.0, 84.0, Z + 6.0), role="marble")
        m.box(f"wall_cap{s}", size=(8.4, 5.6, 0.8), at=(s * 35.0, 84.0, Z + 13.2), role="gold_f")
        # Gardiens et arbres sur la terrasse
        m.box(f"t_plinth{s}", size=(8.0, 7.0, 5.0), at=(s * 23.0, 68.6, 47.5), role="marble")
        m.box(f"t_cap{s}", size=(8.8, 7.8, 0.8), at=(s * 23.0, 68.6, 50.2), role="gold_f")
        winged_cat(m, f"T{s}", s * 23.0, 68.6, 50.5, 1.5)
        tree(m, f"T{s}", s * 37.0, 70.0, 45.0, 2.0)
        # Ailes géantes derrière le fronton : un bras courbe qui monte vers l'extérieur, de longues plumes
        # qui en partent (vers le bas près du corps, vers le ciel au bout), une rangée de plumes courtes devant
        arm = [(6.0, 38.0), (13.0, 52.0), (22.0, 63.0), (32.0, 71.0), (42.0, 76.0)]
        wy = 90.0

        def on_arm(t):
            u = t * (len(arm) - 1)
            k = min(int(u), len(arm) - 2)
            (ax, az), (bx, bz) = arm[k], arm[k + 1]
            return ax + (bx - ax) * (u - k), az + (bz - az) * (u - k)

        m.box(f"wing_root{s}", size=(12.0, 7.0, 14.0), at=(s * 9.0, 88.0, Z + 42.0), role="white_f", chamfer=1.5)
        for i in range(len(arm) - 1):
            (ax, az), (bx, bz) = arm[i], arm[i + 1]
            m.beam(f"wing_arm{s}{i}", start=(s * ax, wy - 1.0, Z + az), end=(s * bx, wy - 1.0, Z + bz), role="white_f", width=3.4, depth=6.0 - i * 0.8)
        m.box(f"wing_knob{s}", size=(4.4, 4.0, 4.4), at=(s * arm[-1][0], wy - 1.0, Z + arm[-1][1]), role="gold_light", chamfer=1.2)
        n = 10
        for i in range(n):
            t = i / (n - 1)
            ax, az = on_arm(t)
            a = math.radians(-72 + 100 * t ** 0.8)
            dx, dz = math.cos(a), math.sin(a)
            length = 16.0 + 14.0 * t
            y = wy + (i % 2) * 0.5
            m.beam(f"plume{s}{i}", start=(s * ax, y, Z + az), end=(s * (ax + dx * length), y, Z + az + dz * length), role="white_f", width=1.6, depth=6.4, taper=0.55)
            m.beam(f"plume_tip{s}{i}", start=(s * (ax + dx * (length - 4.5)), y - 0.2, Z + az + dz * (length - 4.5)), end=(s * (ax + dx * (length + 2.0)), y - 0.2, Z + az + dz * (length + 2.0)),
                   role="gold_light", width=1.5, depth=3.6, taper=0.1)
            m.beam(f"plume_low{s}{i}", start=(s * ax, wy - 1.4, Z + az), end=(s * (ax + dx * length * 0.5), wy - 1.4, Z + az + dz * length * 0.5), role="marble_df", width=1.4, depth=5.0, taper=0.4)
    # Fronton, pierre bleue, flèche et auréole
    m.box("attic", size=(36.0, 13.0, 6.0), at=(0, 80.0, Z + 41.4), role="marble")
    m.box("cornice", size=(38.0, 14.0, 1.2), at=(0, 80.0, Z + 44.8), role="gold_f")
    m.box("pediment", size=(32.0, 11.0, 11.0), at=(0, 80.0, Z + 50.8), role="white", taper=0.12)
    m.box("gem_back", size=(5.0, 0.6, 5.0), at=(0, 73.5, Z + 41.4), role="gold_f", rot=(0, 45, 0))
    m.box("gem", size=(3.6, 0.9, 3.6), at=(0, 73.3, Z + 41.4), role="gem", rot=(0, 45, 0))
    m.prism("spire", radius=2.2, height=17.0, at=(0, 80.0, Z + 64.5), role="gold_light", sides=8, taper=0.08)
    ring(m, "P", 0, 69.0, Z + 70.5, 11.0, 1.6, "gold_light", n=16)
    return m


BUILDERS = {
    "GoldenHarp": harp,
    "MarbleFountain": fountain,
    "GarlandColumn": garland_column,
    "WingedBunny": winged_bunny,
    "RoseTopiary": topiary,
    "GoldenBell": bell,
    "MarbleRotunda": rotunda,
    "MarbleBellTower": bell_tower,
    "GoldenGates": gates,
    "CloudBank": cloud_bank,
    "StarBanner": star_banner,
    "StarLantern": star_lantern,
    "WingedGuardian": guardian,
    "PearlTree": pearl_tree,
    "CascadeWall": cascade,
    "FloatingGarden": floating_garden,
    "FloatingShrine": floating_shrine,
    "CelestialPalace": palace,
}
