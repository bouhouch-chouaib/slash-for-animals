# Props de l'Enfer au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/inferno_props.py", encoding="utf-8").read()); m = BUILDERS["FireBrazier"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (brique cramoisie, fer noir, flammes).
# Enfer de dessin animé : diablotins rigolos, rien de macabre, aucun symbole religieux ni œuvre existante.
# À distinguer du Volcan : une citadelle de pierre cramoisie, des chaînes, des cornes et des rochers flottants ;
# la lave ne coule que de la gueule de pierre et dans les bassins, pas de basalte ni d'obsidienne.
# Les props vont dans ServerStorage/Assets/Props/Inferno, pivot au sol.

import math

BRICK, BRICK_DARK, BRICK_LIGHT = "#8C2434", "#561424", "#B84452"
PALE, PALE_DARK = "#D8A090", "#B07468"  # pierre claire de la gueule géante
IRON, IRON_DARK, IRON_LIGHT = "#3E3644", "#262030", "#665C70"
FLAME, FLAME_HOT, FLAME_DARK = "#FF7A1E", "#FFD23F", "#F0401E"
BONE, SLIME, SLIME_DARK, IMP, IMP_DARK = "#FFF0D2", "#9CFF4A", "#5CC82E", "#E8384A", "#A81E38"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.03)
        k.setdefault("shade", 0.14)
        return dict(color=c, **k)

    def f(c, shade=0.08):
        return dict(color=c, noise=0.01, shade=shade, studs=False)

    m.palette(
        brick=r(BRICK, top=0.1), brick_dark=r(BRICK_DARK, top=0.06), brick_light=r(BRICK_LIGHT, top=0.1),
        iron=r(IRON, top=0.1), iron_dark=r(IRON_DARK), iron_light=r(IRON_LIGHT, top=0.1), iron_f=f(IRON), iron_df=f(IRON_DARK), iron_lf=f(IRON_LIGHT),
        flame=f(FLAME, 0.0), hot=f(FLAME_HOT, 0.0), ember=f(FLAME_DARK, 0.0), bone=f(BONE), slime=f(SLIME, 0.0), slime_dark=f(SLIME_DARK),
        pale=r(PALE, top=0.08), pale_dark=r(PALE_DARK, top=0.06), pale_f=f(PALE_DARK),
        imp=r(IMP, top=0.06), imp_f=f(IMP), imp_dark=f(IMP_DARK), white=f("#FFFFFF"), ink=f("#1A1018"),
    )
    return m


def flame(m, tag, x, y, z, s):
    # Flamme en trois couches : rouge large, orange, cœur jaune qui dépasse devant
    m.box(f"fl_a{tag}", size=(2.0 * s, 1.8 * s, 2.4 * s), at=(x, y, z + 1.1 * s), role="ember", taper=0.45, chamfer=0.2 * s)
    m.box(f"fl_b{tag}", size=(1.4 * s, 1.9 * s, 2.9 * s), at=(x + 0.1 * s, y, z + 1.4 * s), role="flame", taper=0.3)
    m.box(f"fl_c{tag}", size=(0.8 * s, 2.0 * s, 1.7 * s), at=(x - 0.05 * s, y, z + 0.8 * s), role="hot", taper=0.5)
    m.box(f"fl_d{tag}", size=(0.8 * s, 0.8 * s, 1.5 * s), at=(x - 0.75 * s, y, z + 1.5 * s), role="flame", taper=0.2, rot=(0, -14, 0))


def horn(m, tag, pts, w, role="bone"):
    # Corne courbe en segments de plus en plus fins
    n = len(pts) - 1
    for i in range(n):
        k = 1.0 - 0.72 * i / n
        m.beam(f"horn{tag}{i}", start=pts[i], end=pts[i + 1], role=role, width=w * k, taper=0.35 if i == n - 1 else 0.82)


def spikes(m, tag, pts, w, h, role="iron_lf"):
    for i, (x, y, z) in enumerate(pts):
        m.box(f"spike{tag}{i}", size=(w, w, h), at=(x, y, z + h / 2), role=role, taper=0.12)


def brazier():
    # Vasque de fer sur trois pieds, grosse flamme
    m = new("FireBrazier")
    m.prism("slab", radius=2.4, height=0.7, at=(0, 0, 0.35), role="brick_dark", sides=8, turn=22.5)
    for i in range(3):
        a = math.radians(90 + i * 120)
        m.beam(f"leg{i}", start=(math.cos(a) * 1.7, math.sin(a) * 1.7, 0.6), end=(math.cos(a) * 0.8, math.sin(a) * 0.8, 4.0), role="iron_f", width=0.6)
    m.box("knot", size=(1.5, 1.5, 0.7), at=(0, 0, 3.0), role="iron_lf", chamfer=0.15)
    m.prism("bowl", radius=1.6, height=1.5, at=(0, 0, 4.5), role="iron", sides=8, turn=22.5, taper=1.45)
    m.prism("rim", radius=2.5, height=0.45, at=(0, 0, 5.3), role="iron_lf", sides=8, turn=22.5)
    m.prism("coal", radius=2.0, height=0.4, at=(0, 0, 5.5), role="ember", sides=8, turn=22.5)
    for i in range(4):
        a = math.radians(45 + i * 90)
        m.box(f"tip{i}", size=(0.5, 0.5, 1.2), at=(math.cos(a) * 2.2, math.sin(a) * 2.2, 6.0), role="iron_lf", taper=0.15)
    flame(m, "A", 0, 0, 5.6, 1.35)
    return m


def cauldron():
    # Chaudron qui bouillonne : potion verte, bulles, feu dessous
    m = new("BubblingCauldron")
    for i in range(6):
        a = math.radians(i * 60 + 10)
        m.box(f"stone{i}", size=(1.4, 1.2, 0.9), at=(math.cos(a) * 2.05, math.sin(a) * 2.05, 0.45), role="brick_dark", chamfer=0.25, rot=(0, 0, i * 60 + 10))
    m.beam("log_a", start=(-2.0, -0.6, 0.4), end=(2.0, 0.6, 0.6), role="iron_df", width=0.7)
    m.beam("log_b", start=(-0.6, 2.0, 0.4), end=(0.6, -2.0, 0.6), role="iron_df", width=0.7)
    for i, (x, y) in enumerate([(0, -1.4), (1.4, 0.3), (-1.4, 0.3)]):
        m.box(f"fire{i}", size=(1.4, 1.2, 1.6), at=(x, y, 1.2), role="flame", taper=0.35)
        m.box(f"fire_h{i}", size=(0.7, 1.3, 1.0), at=(x, y, 0.9), role="hot", taper=0.4)
    m.prism("pot_low", radius=2.1, height=1.4, at=(0, 0, 2.3), role="iron", sides=10, taper=1.35)
    m.prism("pot", radius=2.9, height=2.0, at=(0, 0, 3.9), role="iron", sides=10)
    m.prism("rim", radius=3.2, height=0.6, at=(0, 0, 5.1), role="iron_light", sides=10)
    m.prism("brew", radius=2.7, height=0.4, at=(0, 0, 5.35), role="slime", sides=10)
    for s in (-1, 1):
        m.box(f"ear{s}", size=(0.7, 1.6, 0.6), at=(s * 3.1, 0, 4.3), role="iron_lf", chamfer=0.15)
    for i, (x, y, z, w) in enumerate([(-0.9, -0.6, 5.9, 1.3), (0.9, 0.2, 5.8, 1.0), (0.1, 1.1, 5.9, 1.2), (0.6, -1.3, 5.7, 0.7)]):
        m.box(f"bubble{i}", size=(w, w, w), at=(x, y, z), role="slime" if i % 2 == 0 else "slime_dark", chamfer=w * 0.25)
    for i, (x, h) in enumerate([(0.1, 0.9)]):
        m.box(f"drip{i}", size=(0.7, 0.4, h), at=(x, -2.95, 5.2 - h / 2), role="slime")
    m.beam("ladle", start=(1.0, 0.6, 5.4), end=(3.2, 1.2, 8.4), role="bone", width=0.45)
    # Deux yeux rigolos sur la panse
    for s in (-1, 1):
        m.box(f"eye{s}", size=(0.9, 0.4, 0.9), at=(s * 0.8, -2.8, 3.9), role="hot", rot=(0, -s * 14, 0))
        m.box(f"pupil{s}", size=(0.35, 0.3, 0.5), at=(s * 0.7, -3.0, 3.8), role="ink")
    return m


def spiked_fence():
    # Grille en fer forgé, deux piliers de brique à flammes
    m = new("SpikedFence")
    for s in (-1, 1):
        m.box(f"post{s}", size=(1.9, 1.9, 4.6), at=(s * 4.6, 0, 2.3), role="brick", chamfer=0.1)
        m.box(f"post_cap{s}", size=(2.4, 2.4, 0.6), at=(s * 4.6, 0, 4.8), role="iron_light", chamfer=0.12)
        flame(m, f"P{s}", s * 4.6, 0, 5.0, 0.75)
    for z in (1.0, 3.4):
        m.box(f"rail{z}", size=(7.6, 0.5, 0.5), at=(0, 0, z), role="iron_f")
    for i in range(6):
        x = -3.1 + i * 1.24
        m.box(f"bar{i}", size=(0.45, 0.45, 4.4), at=(x, 0, 2.2), role="iron_f")
        m.box(f"tip{i}", size=(0.9, 0.6, 1.2), at=(x, 0, 4.9), role="iron_lf", taper=0.1)
    m.box("plate", size=(2.2, 0.5, 2.0), at=(0, -0.3, 2.3), role="iron_lf", chamfer=0.3)
    for s in (-1, 1):
        m.box(f"plate_eye{s}", size=(0.5, 0.3, 0.45), at=(s * 0.5, -0.6, 2.6), role="hot", rot=(0, -s * 20, 0))
    m.box("plate_grin", size=(1.3, 0.3, 0.35), at=(0, -0.6, 1.9), role="hot")
    return m


def imp(m, x, y, z, s=1.0, stone=False):
    # Diablotin assis : grosse tête, petites cornes, sourire, ailes
    body, dark = ("iron_lf", "iron_f") if stone else ("imp", "imp_dark")
    m.box("imp_body", size=(2.4 * s, 2.0 * s, 2.2 * s), at=(x, y, z + 1.1 * s), role=body, chamfer=0.35 * s)
    m.box("imp_belly", size=(1.5 * s, 0.4 * s, 1.4 * s), at=(x, y - 0.95 * s, z + 1.0 * s), role="bone", chamfer=0.1 * s)
    m.box("imp_head", size=(3.4 * s, 2.8 * s, 2.6 * s), at=(x, y - 0.1 * s, z + 3.4 * s), role=body, chamfer=0.45 * s)
    for k in (-1, 1):
        m.box(f"imp_eye{k}", size=(0.85 * s, 0.4 * s, 0.95 * s), at=(x + k * 0.8 * s, y - 1.5 * s, z + 3.6 * s), role="hot")
        m.box(f"imp_pupil{k}", size=(0.35 * s, 0.3 * s, 0.6 * s), at=(x + k * 0.7 * s, y - 1.7 * s, z + 3.55 * s), role="ink")
        m.box(f"imp_brow{k}", size=(1.1 * s, 0.4 * s, 0.35 * s), at=(x + k * 0.85 * s, y - 1.6 * s, z + 4.2 * s), role=dark, rot=(0, -k * 18, 0))
        m.box(f"imp_fang{k}", size=(0.35 * s, 0.3 * s, 0.5 * s), at=(x + k * 0.6 * s, y - 1.6 * s, z + 2.5 * s), role="white", taper=0.3, rot=(180, 0, 0))
        m.box(f"imp_ear{k}", size=(1.4 * s, 0.5 * s, 0.9 * s), at=(x + k * 2.1 * s, y, z + 3.5 * s), role=dark, taper=0.6, rot=(0, k * 70, 0))
        m.beam(f"imp_horn{k}", start=(x + k * 0.9 * s, y, z + 4.5 * s), end=(x + k * 1.5 * s, y, z + 6.0 * s), role="bone", width=0.75 * s, taper=0.25)
        m.box(f"imp_foot{k}", size=(1.0 * s, 1.5 * s, 0.6 * s), at=(x + k * 0.8 * s, y - 1.0 * s, z + 0.3 * s), role=dark, chamfer=0.12 * s)
        # Ailes de chauve-souris
        m.beam(f"imp_wing{k}", start=(x + k * 1.0 * s, y + 0.9 * s, z + 1.6 * s), end=(x + k * 3.4 * s, y + 1.1 * s, z + 3.2 * s), role=dark, width=0.4 * s, depth=1.6 * s, taper=0.5)
    m.box("imp_grin", size=(1.7 * s, 0.3 * s, 0.35 * s), at=(x, y - 1.5 * s, z + 2.75 * s), role="ink")


def imp_statue():
    # Diablotin perché sur un socle de brique
    m = new("ImpStatue")
    m.box("step", size=(4.8, 4.4, 0.8), at=(0, 0, 0.4), role="iron", chamfer=0.2)
    m.box("plinth", size=(3.6, 3.2, 2.8), at=(0, 0, 2.1), role="brick")
    m.box("cap", size=(4.2, 3.8, 0.7), at=(0, 0, 3.7), role="iron_light", chamfer=0.15)
    m.box("mark", size=(1.4, 0.3, 1.4), at=(0, -1.65, 2.1), role="hot", rot=(0, 45, 0))
    m.box("mark_in", size=(0.7, 0.3, 0.7), at=(0, -1.8, 2.1), role="ember", rot=(0, 45, 0))
    imp(m, 0, 0, 4.0, 1.0)
    return m


def trident():
    # Trident géant planté dans un rocher fendu, braises dans la fente
    m = new("GiantTrident")
    m.box("rock", size=(5.2, 4.2, 1.8), at=(0, 0, 0.9), role="brick_dark", chamfer=0.5, taper=0.85)
    m.box("rock_b", size=(2.2, 2.0, 1.3), at=(2.4, -1.2, 0.65), role="brick", chamfer=0.35, taper=0.8)
    m.box("crack", size=(2.6, 2.4, 0.4), at=(0, 0, 1.85), role="flame")
    m.box("crack_hot", size=(1.6, 1.4, 0.4), at=(0, 0, 1.95), role="hot")
    m.box("shaft", size=(0.7, 0.7, 7.6), at=(0, 0, 5.4), role="iron_lf")
    for z in (3.6, 5.6):
        m.box(f"wrap{z}", size=(1.0, 1.0, 0.6), at=(0, 0, z), role="imp_f")
    m.box("cross", size=(4.6, 0.9, 0.8), at=(0, 0, 9.2), role="iron_f", chamfer=0.15)
    for i, (x, h) in enumerate([(-2.0, 2.6), (0, 3.8), (2.0, 2.6)]):
        m.box(f"tine{i}", size=(0.7, 0.7, h), at=(x, 0, 9.4 + h / 2), role="iron_lf")
        m.box(f"point{i}", size=(1.4, 0.8, 1.6), at=(x, 0, 10.0 + h), role="ember", taper=0.1)
    return m


def cage_lantern():
    # Potence de fer et cage suspendue à une chaîne, une flamme dedans
    m = new("CageLantern")
    m.box("foot", size=(3.2, 3.0, 1.0), at=(-1.8, 0, 0.5), role="brick_dark", chamfer=0.25)
    m.box("post", size=(0.9, 0.9, 10.4), at=(-1.8, 0, 6.0), role="iron_f")
    m.box("arm", size=(5.2, 0.8, 0.8), at=(0.4, 0, 10.8), role="iron_f")
    m.beam("brace", start=(-1.7, 0, 8.0), end=(0.8, 0, 10.6), role="iron_f", width=0.6)
    m.box("post_tip", size=(1.0, 1.0, 1.6), at=(-1.8, 0, 11.9), role="iron_lf", taper=0.1)
    m.box("link_a", size=(0.8, 0.3, 1.0), at=(2.0, 0, 10.1), role="iron_lf")
    m.box("link_b", size=(0.3, 0.8, 1.0), at=(2.0, 0, 9.4), role="iron_lf")
    m.box("cage_tip", size=(1.2, 1.2, 0.8), at=(2.0, 0, 8.7), role="iron_lf", taper=0.5)
    m.box("cage_top", size=(3.0, 3.0, 0.5), at=(2.0, 0, 8.1), role="iron_f", chamfer=0.12)
    m.box("cage_low", size=(3.0, 3.0, 0.5), at=(2.0, 0, 4.4), role="iron_f", chamfer=0.12)
    for i, (dx, dy) in enumerate([(-1.2, -1.2), (0, -1.2), (1.2, -1.2), (-1.2, 1.2), (0, 1.2), (1.2, 1.2), (-1.2, 0), (1.2, 0)]):
        m.box(f"bar{i}", size=(0.32, 0.32, 3.6), at=(2.0 + dx, dy, 6.25), role="iron_lf")
    flame(m, "C", 2.0, 0, 4.6, 0.85)
    return m


def roof(m, tag, x, y, z, rad, h, role="iron_light"):
    m.prism(f"roof_rim{tag}", radius=rad * 1.14, height=0.8, at=(x, y, z + 0.4), role="iron_dark", sides=8, turn=22.5)
    m.prism(f"roof{tag}", radius=rad, height=h, at=(x, y, z + 0.8 + h / 2), role=role, sides=8, turn=22.5, taper=0.1)


def horn_tower():
    # Tour carrée cramoisie à deux grandes cornes, fenêtres en feu
    m = new("HornTower")
    m.box("base", size=(8.4, 8.0, 1.6), at=(0, 0, 0.8), role="iron", chamfer=0.3)
    m.box("body", size=(6.4, 6.0, 13.0), at=(0, 0, 8.0), role="brick")
    for z in (4.6, 10.6):
        m.box(f"belt{z}", size=(6.9, 6.5, 0.7), at=(0, 0, z), role="iron_light")
    m.box("top", size=(8.0, 7.6, 2.4), at=(0, 0, 15.6), role="brick_dark", chamfer=0.2)
    for i, (x, y) in enumerate([(-3.2, -3.0), (0, -3.0), (3.2, -3.0), (-3.2, 3.0), (0, 3.0), (3.2, 3.0)]):
        m.box(f"merlon{i}", size=(1.8, 1.6, 1.6), at=(x, y, 17.6), role="iron")
    for k in (-1, 1):
        horn(m, f"T{k}", [(k * 3.0, 0, 16.4), (k * 5.6, 0, 18.0), (k * 6.6, 0, 20.8), (k * 5.8, 0, 23.6)], 2.0)
        m.box(f"win{k}", size=(1.3, 0.4, 2.2), at=(k * 1.6, -3.1, 13.0), role="hot", rot=(0, -k * 12, 0))
        m.box(f"win_side{k}", size=(0.4, 1.4, 2.2), at=(k * 3.25, 0, 7.6), role="flame")
    m.box("grin", size=(3.6, 0.4, 1.0), at=(0, -3.1, 7.8), role="flame")
    for i in range(3):
        m.box(f"tooth{i}", size=(0.7, 0.5, 0.9), at=(-1.1 + i * 1.1, -3.15, 8.0), role="bone", taper=0.2, rot=(180, 0, 0))
    m.box("door", size=(2.4, 0.5, 2.8), at=(0, -3.05, 3.0), role="iron_df", chamfer=0.2)
    flame(m, "T", 0, 0, 16.6, 1.5)
    return m


def spire():
    # Flèche élancée : tour ronde de fer, toit pointu cramoisi, chaînes et fenêtres
    m = new("InfernoSpire")
    m.prism("base", radius=4.2, height=1.6, at=(0, 0, 0.8), role="brick_dark", sides=8, turn=22.5)
    m.prism("body", radius=2.9, height=13.0, at=(0, 0, 8.0), role="iron_light", sides=8, turn=22.5)
    for i, z in enumerate((4.0, 8.6, 13.2)):
        m.prism(f"belt{i}", radius=3.15, height=0.7, at=(0, 0, z), role="brick", sides=8, turn=22.5)
    m.prism("gallery", radius=3.7, height=2.0, at=(0, 0, 15.4), role="brick_dark", sides=8, turn=22.5)
    for i in range(8):
        a = math.radians(i * 45)
        m.box(f"spike{i}", size=(0.7, 0.7, 1.8), at=(math.cos(a) * 3.5, math.sin(a) * 3.5, 17.2), role="iron_lf", taper=0.12)
    roof(m, "S", 0, 0, 16.2, 2.8, 8.4, role="brick")
    m.box("tip", size=(0.5, 0.5, 2.4), at=(0, 0, 26.2), role="iron_lf", taper=0.2)
    for i, z in enumerate((6.2, 10.8)):
        for a in (-90, 0, 90, 180):
            t = math.radians(a)
            m.box(f"win{i}{a}", size=(1.1, 0.5, 1.9), at=(math.cos(t) * 2.65, math.sin(t) * 2.65, z), role="hot" if i else "flame", rot=(0, 0, a + 90))
    m.box("door", size=(1.8, 0.6, 2.2), at=(0, -2.7, 2.6), role="iron_df")
    return m


def chain(m, tag, p0, p1, n, w, sag=0.0):
    # Chaîne dans le plan XZ : maillons qui alternent à plat / de chant, avec une flèche au milieu
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((p0[0] + (p1[0] - p0[0]) * t, p0[1], p0[2] + (p1[2] - p0[2]) * t - sag * math.sin(math.pi * t)))
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        dx, dz = (b[0] - a[0]) * 0.14, (b[2] - a[2]) * 0.14
        flat = i % 2 == 0
        m.beam(f"link{tag}{i}", start=(a[0] - dx, a[1], a[2] - dz), end=(b[0] + dx, b[1], b[2] + dz), role="iron_f" if flat else "iron_lf",
               width=w if flat else w * 0.42, depth=w * 0.42 if flat else w)


def cracks(m, tag, x, y, z, h, s=1.0):
    # Fissure de braise en zigzag sur une face avant (y = face)
    m.box(f"crk_a{tag}", size=(0.4 * s, 0.3, h * 0.5), at=(x, y, z + h * 0.72), role="flame")
    m.box(f"crk_b{tag}", size=(1.2 * s, 0.3, 0.4 * s), at=(x + 0.4 * s, y, z + h * 0.48), role="flame")
    m.box(f"crk_c{tag}", size=(0.4 * s, 0.3, h * 0.48), at=(x + 0.8 * s, y, z + h * 0.24), role="hot")


def tusks():
    # Trois défenses d'ivoire courbes qui sortent d'un rocher fendu
    m = new("GiantTusks")
    m.box("rock", size=(15.0, 5.6, 1.4), at=(0.6, 0, 0.7), role="brick_dark", chamfer=0.4, taper=0.9)
    m.box("rock_b", size=(4.0, 3.6, 1.2), at=(-5.6, -1.6, 0.6), role="brick", chamfer=0.4, taper=0.8)
    m.box("seam", size=(11.0, 1.2, 0.3), at=(0.6, -0.9, 1.45), role="flame")
    m.box("seam_hot", size=(6.0, 0.6, 0.3), at=(0.6, -0.9, 1.55), role="hot")
    for i, (x, h) in enumerate([(-4.4, 13.0), (0.2, 10.0), (4.4, 7.4)]):
        k = h / 13.0
        pts = [(x, 0.4, 1.0), (x - 1.6 * k, 0.4, h * 0.42), (x - 0.6 * k, 0.4, h * 0.78), (x + 2.6 * k, 0.4, h)]
        horn(m, f"U{i}", pts, 2.6 * (0.7 + 0.3 * k))
        m.box(f"socket{i}", size=(3.4 * k + 0.6, 3.2, 1.3), at=(x, 0.4, 1.5), role="brick", chamfer=0.35)
    return m


def lava_pool():
    # Bassin de lave bas : margelle de pierre, bulles, petite flamme
    m = new("LavaPool")
    m.prism("rim", radius=3.6, height=1.0, at=(0, 0, 0.5), role="brick_dark", sides=8, turn=22.5)
    m.prism("lava", radius=2.9, height=0.4, at=(0, 0, 1.0), role="flame", sides=8, turn=22.5)
    m.prism("lava_hot", radius=1.7, height=0.4, at=(0.3, -0.2, 1.1), role="hot", sides=8, turn=22.5)
    for i, (a, w, h) in enumerate([(20, 1.9, 1.9), (140, 1.6, 1.5), (255, 2.1, 1.3)]):
        t = math.radians(a)
        m.box(f"rock{i}", size=(w, w, h), at=(math.cos(t) * 3.2, math.sin(t) * 3.2, h / 2), role="brick" if i % 2 else "brick_light", chamfer=0.35, rot=(0, 0, a))
    for i, (x, y, w) in enumerate([(-1.2, -0.9, 1.0), (1.0, 1.1, 0.8), (1.3, -1.3, 0.6)]):
        m.box(f"bubble{i}", size=(w, w, w), at=(x, y, 1.25 + w * 0.3), role="hot" if i % 2 else "ember", chamfer=w * 0.25)
    flame(m, "L", -0.4, 0.6, 1.1, 0.7)
    return m


def floating(m, rad, y=0.0):
    # Rocher flottant : pointe vers le bas, veine de braise, dessus plat. Renvoie la hauteur du dessus
    low, mid = rad * 1.5, rad * 0.55
    m.prism("rock_tip", radius=rad * 0.62, height=low, at=(0, y, low / 2), role="brick_dark", sides=6, taper=0.12, rot=(180, 0, 0))
    m.prism("rock_seam", radius=rad * 0.56, height=0.5, at=(0, y, low + 0.05), role="flame", sides=6)
    m.prism("rock_body", radius=rad, height=mid, at=(0, y, low + 0.3 + mid / 2), role="brick", sides=6, taper=0.66, rot=(180, 0, 0))
    m.prism("rock_cap", radius=rad * 1.04, height=0.9, at=(0, y, low + 0.3 + mid + 0.45), role="brick_light", sides=6)
    top = low + 0.3 + mid + 0.9
    for i, a in enumerate((30, 150, 270)):
        t = math.radians(a)
        m.box(f"chunk{i}", size=(rad * 0.5, rad * 0.5, rad * 0.5), at=(math.cos(t) * rad * 0.62, y + math.sin(t) * rad * 0.62, low + mid * 0.5), role="brick_dark", chamfer=rad * 0.12, rot=(0, 0, a))
    return top


def floating_rock():
    # Rocher flottant à chaîne brisée (ciel de l'Enfer)
    m = new("FloatingRock")
    top = floating(m, 6.0)
    m.box("boulder", size=(4.4, 4.0, 3.0), at=(-1.4, 0.6, top + 1.4), role="brick_dark", chamfer=0.8, taper=0.8)
    m.box("boulder_b", size=(2.6, 2.4, 1.8), at=(2.6, -1.4, top + 0.8), role="brick", chamfer=0.5, taper=0.8)
    horn(m, "F", [(2.2, 1.6, top - 0.2), (3.4, 1.6, top + 3.0), (2.6, 1.6, top + 5.8), (0.6, 1.6, top + 7.4)], 1.8)
    m.box("ring", size=(1.8, 1.8, 1.0), at=(4.6, 0, top - 1.2), role="iron_lf", chamfer=0.2)
    chain(m, "A", (5.0, 0, top - 1.4), (5.0, 0, top - 9.4), 6, 1.5)
    return m


def floating_keep():
    # Rocher flottant plus gros, avec une tourelle en feu et sa chaîne
    m = new("FloatingKeep")
    top = floating(m, 7.4)
    m.box("base", size=(6.4, 6.0, 1.2), at=(0, 0, top + 0.5), role="iron", chamfer=0.25)
    m.box("body", size=(4.6, 4.4, 7.6), at=(0, 0, top + 4.8), role="brick")
    m.box("belt", size=(5.1, 4.9, 0.7), at=(0, 0, top + 5.2), role="iron_light")
    m.box("head", size=(6.0, 5.6, 1.8), at=(0, 0, top + 9.4), role="brick_dark", chamfer=0.2)
    for i, (x, y) in enumerate([(-2.3, -2.1), (2.3, -2.1), (-2.3, 2.1), (2.3, 2.1)]):
        m.box(f"merlon{i}", size=(1.4, 1.4, 1.4), at=(x, y, top + 10.9), role="iron")
    for a in (-90, 0, 90, 180):
        t = math.radians(a)
        m.box(f"win{a}", size=(1.2, 0.5, 2.4), at=(math.cos(t) * 2.2, math.sin(t) * 2.1, top + 7.0), role="hot", rot=(0, 0, a + 90))
    flame(m, "K", 0, 0, top + 10.2, 1.3)
    for k in (-1, 1):
        horn(m, f"K{k}", [(k * 2.6, 0, top + 9.6), (k * 4.4, 0, top + 10.6), (k * 5.0, 0, top + 12.6), (k * 4.4, 0, top + 14.4)], 1.5)
    m.box("ring", size=(1.8, 1.8, 1.0), at=(-5.6, 0, top - 1.2), role="iron_lf", chamfer=0.2)
    chain(m, "A", (-6.0, 0, top - 1.4), (-6.0, 0, top - 12.0), 8, 1.5)
    return m


def chain_pillar():
    # Pilier de pierre fissuré, brasier au sommet, grosse chaîne tendue jusqu'à un ancrage au sol
    m = new("ChainPillar")
    m.box("base", size=(7.4, 7.0, 1.6), at=(-5.0, 0, 0.8), role="iron", chamfer=0.3)
    m.box("body", size=(4.8, 4.6, 15.0), at=(-5.0, 0, 9.0), role="brick", taper=0.9)
    for i, z in enumerate((5.4, 11.6)):
        m.box(f"belt{i}", size=(5.4 - i * 0.3, 5.2 - i * 0.3, 0.8), at=(-5.0, 0, z), role="iron_light")
    m.box("head", size=(6.4, 6.0, 1.8), at=(-5.0, 0, 17.2), role="brick_dark", chamfer=0.2)
    for i, (x, y) in enumerate([(-2.4, -2.2), (2.4, -2.2), (-2.4, 2.2), (2.4, 2.2)]):
        m.box(f"merlon{i}", size=(1.5, 1.5, 1.5), at=(-5.0 + x, y, 18.8), role="iron")
    cracks(m, "A", -5.6, -2.4, 2.0, 3.0)
    cracks(m, "B", -4.9, -2.3, 7.0, 3.8)
    flame(m, "P", -5.0, 0, 18.0, 1.6)
    m.box("ring", size=(1.6, 1.8, 1.8), at=(-2.2, 0, 14.6), role="iron_lf", chamfer=0.3)
    m.box("anchor", size=(4.0, 3.6, 2.0), at=(8.4, 0, 1.0), role="brick_dark", chamfer=0.4, taper=0.85)
    m.box("anchor_ring", size=(1.6, 1.8, 1.4), at=(8.0, 0, 2.4), role="iron_lf", chamfer=0.3)
    chain(m, "A", (-1.8, 0, 14.4), (7.8, 0, 2.8), 9, 1.7, sag=1.6)
    return m


def lava_maw():
    # Tête de bête cornue taillée dans la pierre claire, posée sur une falaise : la lave coule de sa gueule dans un bassin
    m = new("LavaMaw")
    m.box("cliff", size=(19.0, 12.0, 9.0), at=(0, 0, 4.5), role="brick_dark", chamfer=0.6)
    for s in (-1, 1):
        m.box(f"step{s}", size=(7.0, 9.0, 5.0), at=(s * 12.0, 0.6, 2.5), role="brick", chamfer=0.6, taper=0.9)
        m.box(f"step_low{s}", size=(5.0, 6.0, 2.4), at=(s * 16.0, -0.6, 1.2), role="brick_dark", chamfer=0.5, taper=0.85)
        m.box(f"bowl{s}", size=(3.0, 3.0, 1.0), at=(s * 12.0, -1.0, 5.4), role="iron_light", taper=1.25)
        flame(m, f"S{s}", s * 12.0, -1.0, 5.8, 1.2)
        cracks(m, f"C{s}", s * 6.6, -6.1, 1.4, 5.6, 1.3)
    # Bassin
    m.box("pool_rim", size=(17.0, 9.0, 1.0), at=(0, -10.0, 0.5), role="brick", chamfer=0.3)
    m.box("pool", size=(14.6, 7.2, 0.4), at=(0, -10.0, 1.05), role="ember")
    m.box("pool_mid", size=(11.0, 5.0, 0.3), at=(0, -9.8, 1.2), role="flame")
    m.box("pool_hot", size=(6.4, 3.0, 0.3), at=(0, -8.8, 1.3), role="hot")
    for i, (x, y, w) in enumerate([(-8.0, -13.6, 2.6), (8.2, -13.2, 2.2), (-8.4, -7.4, 2.0), (8.0, -7.0, 2.4)]):
        m.box(f"pool_rock{i}", size=(w, w, w * 0.8), at=(x, y, w * 0.4), role="brick_dark" if i % 2 else "brick_light", chamfer=0.5, rot=(0, 0, 20 * i))
    # Coulée
    m.box("fall", size=(6.4, 1.4, 9.6), at=(0, -6.7, 5.6), role="flame")
    for i, (x, h, z) in enumerate([(-1.8, 5.0, 6.8), (0.4, 7.0, 4.6), (2.2, 4.0, 7.4)]):
        m.box(f"fall_hot{i}", size=(0.9, 0.4, h), at=(x, -7.5, z), role="hot")
    m.box("splash", size=(8.0, 2.4, 1.0), at=(0, -7.6, 1.7), role="hot", chamfer=0.3)
    # Tête
    m.box("jaw", size=(13.0, 11.0, 3.6), at=(0, -1.4, 10.8), role="pale_dark", chamfer=0.6)
    m.box("mouth", size=(8.4, 0.5, 2.0), at=(0, -6.95, 10.2), role="ember")
    for i, x in enumerate((-5.4, -4.0, 4.0, 5.4)):
        m.box(f"tooth{i}", size=(1.1, 1.0, 2.0), at=(x, -6.45, 8.0), role="bone", taper=0.15, rot=(180, 0, 0))
    m.box("skull", size=(16.0, 12.0, 9.4), at=(0, 0.4, 17.0), role="pale", chamfer=1.8)
    m.box("crown", size=(11.0, 9.0, 1.6), at=(0, 1.0, 22.2), role="pale", chamfer=0.7)
    for s in (-1, 1):
        m.box(f"socket{s}", size=(4.4, 0.6, 3.6), at=(s * 3.9, -5.5, 16.4), role="ember", rot=(0, -s * 14, 0))
        m.box(f"glow{s}", size=(2.4, 0.5, 2.0), at=(s * 3.7, -5.75, 16.1), role="hot", rot=(0, -s * 14, 0))
        m.box(f"brow{s}", size=(6.0, 1.6, 1.4), at=(s * 4.1, -5.6, 19.0), role="pale_dark", chamfer=0.3, rot=(0, -s * 14, 0))
        m.box(f"cheek{s}", size=(2.4, 2.0, 4.0), at=(s * 7.2, -4.4, 12.6), role="pale_dark", chamfer=0.5)
        horn(m, f"M{s}", [(s * 7.4, 1.0, 18.0), (s * 12.0, 1.0, 19.6), (s * 14.6, 1.0, 24.0), (s * 13.4, 1.0, 29.4)], 4.0)
    m.box("nose", size=(1.8, 0.5, 2.2), at=(0, -5.75, 13.4), role="ink", taper=0.4)
    for i, (x, z, w, h) in enumerate([(-1.6, 20.6, 0.4, 2.4), (-0.9, 19.8, 1.6, 0.4), (5.6, 13.6, 0.4, 2.0)]):
        m.box(f"scar{i}", size=(w, 0.3, h), at=(x, -5.72, z), role="pale_f")
    return m


def fortress():
    # Repère : la forteresse au visage de diablotin. La gueule est la porte, deux cornes géantes, quatre tours
    m = new("InfernoFortress")
    m.box("ground", size=(62.0, 24.0, 1.6), at=(0, 0, 0.8), role="brick_dark", chamfer=0.4)
    m.box("moat", size=(54.0, 4.4, 0.4), at=(0, -9.2, 1.65), role="flame")
    m.box("moat_hot", size=(48.0, 2.0, 0.3), at=(0, -9.2, 1.8), role="hot")
    m.box("bridge", size=(6.0, 7.0, 0.8), at=(0, -9.0, 2.1), role="iron_light", chamfer=0.12)
    # Corps
    m.box("keep", size=(17.0, 13.0, 16.0), at=(0, 1.0, 9.6), role="brick")
    m.box("keep_low", size=(18.0, 14.0, 2.4), at=(0, 1.0, 2.8), role="iron", chamfer=0.25)
    m.box("keep_belt", size=(17.8, 13.8, 1.0), at=(0, 1.0, 17.2), role="iron_light")
    for i in range(6):
        for s in (-1, 1):
            m.box(f"merlon{i}{s}", size=(1.9, 1.6, 2.0), at=(-7.5 + i * 3.0, 1.0 + s * 5.8, 18.6), role="iron")
    m.box("tower", size=(10.0, 8.4, 7.0), at=(0, 1.6, 21.0), role="brick")
    m.box("tower_belt", size=(10.8, 9.2, 1.0), at=(0, 1.6, 24.6), role="iron_light")
    spikes(m, "T", [(-4.6, -2.4, 25.0), (0, -2.4, 25.0), (4.6, -2.4, 25.0), (-4.6, 5.6, 25.0), (0, 5.6, 25.0), (4.6, 5.6, 25.0)], 1.1, 2.6)
    flame(m, "T", 0, 1.6, 25.0, 2.8)
    # Visage : yeux en colère, nez, gueule-porte à crocs
    for s in (-1, 1):
        m.box(f"eye{s}", size=(4.2, 0.6, 2.8), at=(s * 4.4, -5.6, 14.0), role="hot", rot=(0, -s * 16, 0))
        m.box(f"pupil{s}", size=(1.3, 0.5, 1.9), at=(s * 3.9, -5.9, 13.8), role="ink", rot=(0, -s * 16, 0))
        m.box(f"brow{s}", size=(5.8, 1.6, 1.4), at=(s * 4.5, -5.9, 16.0), role="iron_light", chamfer=0.2, rot=(0, -s * 16, 0))
        horn(m, f"K{s}", [(s * 7.6, 0, 17.4), (s * 12.0, 0, 20.4), (s * 14.4, 0, 25.4), (s * 13.4, 0, 31.0)], 4.2)
    m.box("nose", size=(1.8, 1.4, 1.6), at=(0, -5.9, 12.0), role="brick_dark", chamfer=0.3)
    m.box("mouth_frame", size=(11.0, 1.0, 8.0), at=(0, -5.7, 6.6), role="iron_light", chamfer=0.4)
    m.box("mouth", size=(9.2, 0.8, 6.4), at=(0, -6.0, 6.0), role="ember", chamfer=0.3)
    m.box("mouth_hot", size=(5.6, 0.6, 4.4), at=(0, -6.3, 5.0), role="flame", chamfer=0.2)
    m.box("mouth_core", size=(2.8, 0.5, 3.0), at=(0, -6.5, 4.2), role="hot", chamfer=0.15)
    for i in range(5):
        h = 2.6 if i in (0, 4) else 1.7
        m.box(f"fang{i}", size=(1.5, 0.9, h), at=(-3.7 + i * 1.85, -6.4, 9.6 - h / 2), role="bone", taper=0.15, rot=(180, 0, 0))
    for s in (-1, 1):
        m.box(f"fang_low{s}", size=(1.3, 0.9, 1.9), at=(s * 3.6, -6.4, 3.8), role="bone", taper=0.15)
    # Tours d'angle et chaînes vers le donjon
    for i, (x, y, h, c) in enumerate([(-14.0, -4.6, 13.0, "brick"), (14.0, -4.6, 13.0, "brick"), (-13.6, 7.6, 17.0, "iron_light"), (13.6, 7.6, 17.0, "iron_light")]):
        m.prism(f"turret{i}", radius=3.2, height=h, at=(x, y, 1.6 + h / 2), role=c, sides=8, turn=22.5)
        m.prism(f"turret_belt{i}", radius=3.5, height=0.8, at=(x, y, 1.6 + h * 0.5), role="iron" if c == "brick" else "brick", sides=8, turn=22.5)
        m.box(f"turret_win{i}", size=(1.3, 0.6, 2.2), at=(x, y - 2.95, 1.6 + h * 0.74), role="hot")
        roof(m, f"R{i}", x, y, 1.6 + h, 3.4, 6.6, role="iron_light" if c == "brick" else "brick")
        m.box(f"turret_tip{i}", size=(0.6, 0.6, 2.0), at=(x, y, 9.9 + h), role="iron_lf", taper=0.2)
    for s in (-1, 1):
        for j in range(4):
            m.box(f"link{s}{j}", size=(1.1, 0.5, 0.9) if j % 2 else (1.1, 0.9, 0.5), at=(s * (8.2 + j * 0.85), -4.6, 11.4 - (2 - abs(j - 2)) * 0.45), role="iron_lf")
        # Braseros de part et d'autre du pont
        m.box(f"bowl_foot{s}", size=(1.4, 1.4, 3.0), at=(s * 5.2, -9.8, 3.0), role="iron")
        m.box(f"bowl{s}", size=(2.6, 2.6, 1.0), at=(s * 5.2, -9.8, 4.9), role="iron_light", taper=1.2)
        flame(m, f"B{s}", s * 5.2, -9.8, 5.3, 1.1)
        # Courtines à fenêtres de braise et grandes tours d'aile
        m.box(f"wall{s}", size=(9.0, 8.0, 9.0), at=(s * 20.6, 3.0, 6.1), role="brick_dark")
        m.box(f"wall_belt{s}", size=(9.2, 8.6, 0.9), at=(s * 20.6, 3.0, 10.4), role="iron_light")
        for i in range(3):
            m.box(f"wall_merlon{s}{i}", size=(1.7, 1.5, 1.7), at=(s * (18.0 + i * 2.6), -0.4, 11.7), role="iron")
        for i in range(2):
            m.box(f"wall_win{s}{i}", size=(1.6, 0.5, 3.6), at=(s * (19.0 + i * 3.2), -1.1, 6.4), role="flame", chamfer=0.3)
            m.box(f"wall_win_hot{s}{i}", size=(0.8, 0.4, 2.4), at=(s * (19.0 + i * 3.2), -1.3, 6.0), role="hot")
        m.box(f"wing{s}", size=(7.0, 7.0, 21.0), at=(s * 27.4, 2.0, 12.1), role="brick", taper=0.92)
        m.box(f"wing_low{s}", size=(8.0, 8.0, 2.2), at=(s * 27.4, 2.0, 2.7), role="iron", chamfer=0.25)
        m.box(f"wing_head{s}", size=(8.4, 8.4, 2.4), at=(s * 27.4, 2.0, 23.6), role="brick_dark", chamfer=0.2)
        spikes(m, f"W{s}", [(s * 27.4 + dx, 2.0 + dy, 24.8) for dx in (-3.4, 3.4) for dy in (-3.4, 3.4)], 1.2, 3.0)
        m.box(f"wing_win{s}", size=(1.8, 0.5, 4.0), at=(s * 27.4, -1.4, 15.0), role="flame", chamfer=0.3)
        m.box(f"wing_win_hot{s}", size=(0.9, 0.4, 2.6), at=(s * 27.4, -1.6, 14.6), role="hot")
        cracks(m, f"W{s}", s * 27.0, -1.45, 4.2, 5.0, 1.2)
        flame(m, f"W{s}", s * 27.4, 2.0, 24.6, 1.8)
    return m


BUILDERS = {
    "FireBrazier": brazier,
    "BubblingCauldron": cauldron,
    "SpikedFence": spiked_fence,
    "ImpStatue": imp_statue,
    "GiantTrident": trident,
    "CageLantern": cage_lantern,
    "HornTower": horn_tower,
    "InfernoSpire": spire,
    "GiantTusks": tusks,
    "LavaPool": lava_pool,
    "ChainPillar": chain_pillar,
    "LavaMaw": lava_maw,
    "FloatingRock": floating_rock,
    "FloatingKeep": floating_keep,
    "InfernoFortress": fortress,
}
