# Props du Paradis au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/paradise_props.py", encoding="utf-8").read()); m = BUILDERS["GoldenHarp"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (marbre crème, or, roses, eau claire).
# Jardin merveilleux : animaux ailés à auréole, aucun symbole ni personnage religieux, aucune œuvre existante.
# À distinguer des Cimes célestes : marbre, or et jardins, pas de nuages, d'îles ni d'arc-en-ciel.
# Les props vont dans ServerStorage/Assets/Props/Paradise, pivot au sol.

import math

MARBLE, MARBLE_DARK, MARBLE_WHITE = "#FFF1DC", "#E8D2B0", "#FFFCF4"
GOLD, GOLD_DARK, GOLD_LIGHT = "#FFCB3A", "#E09A22", "#FFE58A"
ROSE, ROSE_DARK, HEDGE, HEDGE_DARK = "#FF9EC0", "#F06C9C", "#7ED08A", "#58B070"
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
        rose=f(ROSE), rose_dark=f(ROSE_DARK), hedge=r(HEDGE, top=0.1), hedge_dark=r(HEDGE_DARK), leaf=f(HEDGE), water=f(WATER, 0.02), water_light=f(WATER_LIGHT, 0.0),
        ink=f("#4A3A3A"),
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
    rose(m, "P", 0, -1.8, 1.9, 1.2)
    m.box("body", size=(2.6, 2.6, 2.8), at=(0, 0.1, 5.0), role="white_f", chamfer=0.45)
    m.box("head", size=(2.8, 2.4, 2.2), at=(0, -0.3, 7.2), role="white_f", chamfer=0.4)
    for k in (-1, 1):
        m.box(f"ear{k}", size=(0.8, 0.6, 2.4), at=(k * 0.75, 0, 9.2), role="white_f", chamfer=0.15, rot=(0, k * 8, 0))
        m.box(f"ear_in{k}", size=(0.4, 0.3, 1.6), at=(k * 0.75, -0.3, 9.1), role="rose", rot=(0, k * 8, 0))
        m.box(f"eye{k}", size=(0.4, 0.3, 0.6), at=(k * 0.7, -1.5, 7.4), role="ink")
        m.box(f"cheek{k}", size=(0.5, 0.25, 0.35), at=(k * 1.0, -1.45, 6.75), role="rose")
        m.box(f"paw{k}", size=(0.9, 1.4, 0.7), at=(k * 0.75, -1.1, 4.0), role="white_f", chamfer=0.15)
        wing(m, f"B{k}", k * 1.1, 0.9, 5.4, k, 0.72)
    m.box("nose", size=(0.4, 0.3, 0.3), at=(0, -1.55, 6.95), role="rose_dark")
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


def golden_tree():
    # Arbre d'or : tronc de marbre, feuillage doré en étages, roses suspendues
    m = new("GoldenTree")
    m.prism("bed", radius=3.8, height=0.9, at=(0, 0, 0.45), role="marble_dark", sides=10)
    m.prism("grass", radius=3.3, height=0.4, at=(0, 0, 0.95), role="hedge", sides=10)
    m.box("root", size=(2.6, 2.4, 1.2), at=(0, 0, 1.5), role="white", chamfer=0.3, taper=0.8)
    m.box("trunk", size=(1.6, 1.6, 6.4), at=(0, 0, 4.8), role="white", chamfer=0.1)
    for k in (-1, 1):
        m.beam(f"arm{k}", start=(0, 0, 6.2), end=(k * 3.4, 0.2 * k, 9.0), role="white_f", width=0.9, taper=0.8)
        m.box(f"side{k}", size=(4.4, 4.0, 3.0), at=(k * 3.9, 0.2 * k, 9.6), role="gold", chamfer=0.9)
    m.box("crown", size=(7.4, 6.4, 3.8), at=(0, 0, 11.0), role="gold", chamfer=1.2)
    m.box("crown_b", size=(5.2, 4.6, 2.8), at=(0.2, 0, 13.8), role="gold", chamfer=0.9)
    m.box("crown_c", size=(2.8, 2.6, 1.8), at=(0, 0, 15.8), role="gold_light", chamfer=0.5)
    for i, (x, y, z) in enumerate([(-2.2, -3.2, 10.6), (1.4, -3.3, 11.6), (4.0, -1.8, 9.4), (-4.6, -1.8, 9.2), (0.6, -2.3, 14.0), (-1.4, -2.2, 13.4), (2.4, 3.2, 11.2)]):
        rose(m, f"F{i}", x, y, z, 1.1, role="rose" if i % 2 else "rose_dark")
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
    m.box("carpet", size=(6.0, 13.6, 0.4), at=(0, 0.0, 3.6), role="rose_dark")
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
    m.prism("pad", radius=1.6, height=0.8, at=(0, -0.5, cz - 0.9), role="rose_dark", sides=8, rot=(90, 0, 0))
    for i, (dx, dz) in enumerate([(-2.0, 0.6), (-0.8, 1.8), (0.8, 1.8), (2.0, 0.6)]):
        m.prism(f"toe{i}", radius=0.7, height=0.8, at=(dx, -0.5, cz + dz), role="rose_dark", sides=8, rot=(90, 0, 0))
    return m


BUILDERS = {
    "GoldenHarp": harp,
    "MarbleFountain": fountain,
    "GarlandColumn": garland_column,
    "WingedBunny": winged_bunny,
    "RoseTopiary": topiary,
    "GoldenBell": bell,
    "GoldenTree": golden_tree,
    "MarbleRotunda": rotunda,
    "MarbleBellTower": bell_tower,
    "GoldenGates": gates,
}
