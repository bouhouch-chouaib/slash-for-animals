# Props du Royaume des bonbons au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/candy_props.py", encoding="utf-8").read()); m = BUILDERS["Lollipop"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (glaçage rose, menthe, citron,
# chocolat, caramel). Confiseries génériques : aucune marque ni friandise déposée.
# Les props vont dans ServerStorage/Assets/Props/CandyKingdom, pivot au sol.

import math

PINK, PINK_DARK, PINK_LIGHT = "#FF7BC0", "#E85AA4", "#FFC2E0"
MINT, MINT_DARK, LEMON = "#7FE8C8", "#54CBA8", "#FFE066"
CREAM, WHITE, RED = "#FFF4E0", "#FFFFFF", "#F0405A"
CHOCO, CHOCO_DARK, CARAMEL, CARAMEL_DARK = "#7A4632", "#5A3022", "#E0A050", "#C08038"
BLUE, VIOLET = "#6AC8FF", "#B98AFF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.02)
        k.setdefault("shade", 0.1)
        return dict(color=c, **k)

    def f(c):
        return dict(color=c, noise=0.01, shade=0.06, studs=False)

    m.palette(
        pink=r(PINK, top=0.1), pink_dark=r(PINK_DARK), pink_light=r(PINK_LIGHT, top=0.06),
        mint=r(MINT, top=0.08), mint_dark=r(MINT_DARK), blue=r(BLUE, top=0.08), violet=r(VIOLET, top=0.08),
        choco=r(CHOCO, top=0.08), choco_dark=r(CHOCO_DARK), caramel=r(CARAMEL, top=0.1), caramel_dark=r(CARAMEL_DARK),
        cream=r(CREAM, top=0.04), white=f(WHITE), red=f(RED), lemon=f(LEMON), pink_f=f(PINK), mint_f=f(MINT), blue_f=f(BLUE),
        violet_f=f(VIOLET), cream_f=f(CREAM), choco_f=f(CHOCO), caramel_f=f(CARAMEL), dark=f("#3A1E16"),
    )
    return m


DOTS = ("red", "lemon", "mint_f", "blue_f", "violet_f", "white")


def disc(m, tag, x, y, z, rad, roles, base=0.8):
    # Sucette : disques concentriques de plus en plus épais, face vers -Y et +Y
    for i, role in enumerate(roles):
        k = 1.0 - i / len(roles)
        m.prism(f"disc{tag}{i}", radius=rad * k, height=base + i * 0.16, at=(x, y, z), role=role, sides=12, rot=(90, 0, 0))


def lollipop():
    # Deux sucettes géantes à anneaux plantées dans un tas de sucre
    m = new("Lollipop")
    m.box("sugar", size=(4.4, 3.0, 0.8), at=(0.6, 0, 0.4), role="white", chamfer=0.3)
    m.box("stick_a", size=(0.6, 0.6, 7.4), at=(0, 0, 4.0), role="cream_f")
    disc(m, "A", 0, 0, 9.4, 2.9, ("pink_f", "white", "pink_f", "white", "pink_f"))
    m.box("stick_b", size=(0.5, 0.5, 4.0), at=(2.1, 0.5, 2.3), role="cream_f")
    disc(m, "B", 2.1, 0.5, 5.3, 1.9, ("mint_f", "white", "mint_f", "white"), base=0.7)
    m.box("bow", size=(1.8, 0.8, 0.8), at=(0, -0.2, 6.2), role="red", chamfer=0.2)
    m.box("bow_knot", size=(0.7, 1.0, 1.0), at=(0, -0.2, 6.2), role="lemon", chamfer=0.15)
    return m


def candy_cane():
    # Sucre d'orge rayé rouge et blanc, crosse tournée, petit frère couché
    m = new("CandyCane")
    m.box("sugar", size=(3.2, 2.8, 0.8), at=(0, 0, 0.4), role="white", chamfer=0.3)
    for i in range(8):
        m.box(f"stripe{i}", size=(1.3, 1.3, 1.05), at=(0, 0, 1.1 + i * 1.0), role="red" if i % 2 == 0 else "white")
    n = 7
    pts = []
    for i in range(n + 1):
        a = math.pi - math.pi * i / n
        pts.append((1.9 + 1.9 * math.cos(a), 0, 8.6 + 2.0 * math.sin(a)))
    for i in range(n):
        m.beam(f"hook{i}", start=pts[i], end=pts[i + 1], role="red" if i % 2 == 0 else "white", width=1.3)
    m.box("hook_end", size=(1.3, 1.3, 1.1), at=(3.8, 0, 8.2), role="white")
    return m


def gumdrops():
    # Trois boules de gomme géantes saupoudrées de sucre
    m = new("Gumdrops")
    for i, (x, y, w, h, c) in enumerate([(-1.5, 0.4, 3.6, 3.4, "pink"), (1.7, 0.8, 3.0, 2.6, "mint"), (0.6, -1.5, 2.4, 2.0, "violet")]):
        m.box(f"drop{i}", size=(w, w, h * 0.72), at=(x, y, h * 0.36), role=c, chamfer=0.35, taper=0.82)
        m.box(f"drop_top{i}", size=(w * 0.76, w * 0.76, h * 0.36), at=(x, y, h * 0.84), role=c, chamfer=0.4, taper=0.6)
        for j, (dx, dy, dz) in enumerate([(-0.3, -0.5, 0.4), (0.25, -0.48, 0.6), (0.05, -0.5, 0.2)]):
            m.box(f"sugar{i}{j}", size=(0.35, 0.35, 0.35), at=(x + dx * w, y + dy * w * 0.97, h * dz), role="white")
        m.box(f"sugar_top{i}", size=(0.4, 0.4, 0.3), at=(x + 0.2, y - 0.1, h * 1.02), role="white")
    return m


def cotton_tree():
    # Arbre en barbe à papa : tronc de caramel rayé, nuages roses et bleus
    m = new("CottonCandyTree")
    m.box("root", size=(2.8, 2.6, 0.8), at=(0, 0, 0.4), role="caramel_dark", chamfer=0.25, taper=0.8)
    for i in range(6):
        m.box(f"trunk{i}", size=(1.5, 1.5, 1.05), at=(0, 0, 1.2 + i), role="caramel" if i % 2 == 0 else "cream", chamfer=0.1)
    m.beam("branch_a", start=(0, 0, 5.2), end=(3.2, 0.2, 7.4), role="caramel", width=0.8, taper=0.7)
    m.beam("branch_b", start=(0, 0, 5.0), end=(-3.0, -0.2, 7.0), role="caramel", width=0.8, taper=0.7)
    m.box("puff", size=(7.4, 6.6, 3.8), at=(0, 0, 9.0), role="pink_light", chamfer=1.3)
    m.box("puff_top", size=(5.0, 4.6, 2.6), at=(0.3, 0, 11.8), role="pink", chamfer=1.0, taper=0.85)
    for i, (x, y, z, s, c) in enumerate([(4.0, 0.3, 8.0, 3.4, "blue"), (-3.8, -0.4, 7.8, 3.2, "pink"), (0.2, -3.1, 8.2, 2.8, "violet"), (0.4, 3.0, 8.6, 2.8, "blue"), (-1.6, 0.2, 13.0, 2.2, "pink_light")]):
        m.box(f"lump{i}", size=(s, s, s * 0.85), at=(x, y, z), role=c, chamfer=0.75)
    return m


def gingerbread():
    # Maison en pain d'épices : toit de glaçage, gouttes de crème, bonbons, porte en chocolat
    m = new("GingerbreadHouse")
    m.box("ground", size=(9.0, 8.0, 0.6), at=(0, 0, 0.3), role="white", chamfer=0.25)
    m.box("walls", size=(6.6, 5.4, 4.6), at=(0, 0.2, 2.8), role="caramel")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(f"icing_v{sx}{sy}", size=(0.6, 0.6, 4.6), at=(sx * 3.2, 0.2 + sy * 2.6, 2.8), role="white")
    # Toit à deux pans en marches, glaçage dessus
    for i in range(4):
        m.box(f"roof{i}", size=(8.0 - i * 1.9, 6.8, 1.05), at=(0, 0.2, 5.6 + i), role="choco" if i % 2 == 0 else "choco_dark", chamfer=0.1)
        for s in (-1, 1):
            m.box(f"snow{i}{s}", size=(1.1, 6.9, 0.35), at=(s * (3.5 - i * 0.95), 0.2, 6.2 + i), role="white", chamfer=0.08)
    m.box("ridge", size=(1.6, 7.0, 0.6), at=(0, 0.2, 9.3), role="white", chamfer=0.15)
    for i in range(5):
        m.box(f"drip{i}", size=(0.8, 0.4, 0.8 + (i % 2) * 0.6), at=(-3.0 + i * 1.5, -3.15, 4.9 - (i % 2) * 0.3), role="white")
    m.box("door", size=(1.8, 0.4, 2.9), at=(0, -2.6, 2.0), role="choco_f")
    m.box("door_top", size=(2.4, 0.5, 0.4), at=(0, -2.6, 3.6), role="white")
    m.box("knob", size=(0.35, 0.3, 0.35), at=(0.5, -2.85, 2.0), role="lemon")
    for s in (-1, 1):
        m.box(f"win{s}", size=(1.3, 0.4, 1.3), at=(s * 2.1, -2.55, 2.9), role="lemon")
        m.box(f"win_h{s}", size=(1.5, 0.5, 0.25), at=(s * 2.1, -2.6, 2.9), role="white")
        m.box(f"win_v{s}", size=(0.25, 0.5, 1.5), at=(s * 2.1, -2.6, 2.9), role="white")
    for i, (x, z) in enumerate([(-2.2, 6.6), (0.0, 7.6), (2.2, 6.6), (0, 5.6)]):
        m.box(f"candy{i}", size=(0.8, 0.5, 0.8), at=(x, -3.3, z - 0.9 if i != 1 else z - 0.4), role=DOTS[i], chamfer=0.15)
    m.box("chimney", size=(1.2, 1.2, 2.2), at=(2.2, 1.4, 8.2), role="red")
    m.box("chimney_top", size=(1.5, 1.5, 0.5), at=(2.2, 1.4, 9.4), role="white", chamfer=0.12)
    for i in range(3):
        m.box(f"path{i}", size=(1.4, 0.8, 0.25), at=(0, -3.1 - i * 0.3, 0.62), role="pink_f" if i % 2 == 0 else "mint_f")
    return m


def cupcake():
    # Cupcake géant : caissette plissée, glaçage en trois tours, vermicelles, cerise
    m = new("Cupcake")
    m.prism("wrap", radius=1.9, height=2.6, at=(0, 0, 1.3), role="blue_f", sides=12, taper=1.3)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        m.beam(f"pleat{i}", start=(math.cos(a) * 1.8, math.sin(a) * 1.8, 0.0), end=(math.cos(a) * 2.4, math.sin(a) * 2.4, 2.6), role="white", width=0.35)
    for i, (rad, z, h, c) in enumerate([(3.0, 3.2, 1.4, "pink"), (2.3, 4.4, 1.3, "pink_light"), (1.5, 5.5, 1.2, "pink")]):
        m.prism(f"icing{i}", radius=rad, height=h, at=(0, 0, z), role=c, sides=10, turn=i * 18, taper=0.82)
    m.box("cherry", size=(1.3, 1.3, 1.3), at=(0, 0, 6.6), role="red", chamfer=0.35)
    m.beam("stem", start=(0, 0, 7.1), end=(0.6, 0, 8.2), role="mint_f", width=0.25)
    for i, (a, rad, z) in enumerate([(-100, 2.75, 3.3), (-60, 2.75, 3.0), (-20, 2.72, 3.4), (-140, 2.75, 3.2), (-80, 2.15, 4.5), (-30, 2.15, 4.3), (-130, 2.15, 4.4), (-95, 1.4, 5.6)]):
        t = math.radians(a)
        m.box(f"sprinkle{i}", size=(0.6, 0.3, 0.3), at=(math.cos(t) * rad, math.sin(t) * rad, z), role=DOTS[i % 6], rot=(0, 30 * (i % 3), a + 90))
    return m


def donut_ring(m, tag, x, y, z, rad, thick, dough, icing, n=12):
    # Donut debout (face -Y) : anneau de pâte en segments, glaçage collé devant
    pts = [(x + rad * math.cos(2 * math.pi * i / n), z + rad * math.sin(2 * math.pi * i / n)) for i in range(n)]
    for i in range(n):
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % n]
        m.beam(f"dough{tag}{i}", start=(x0, y, z0), end=(x1, y, z1), role=dough, width=thick)
        m.beam(f"glaze{tag}{i}", start=(x0, y - thick * 0.36, z0), end=(x1, y - thick * 0.36, z1), role=icing, width=thick * 0.78, depth=thick * 0.78)
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        rr = rad * (0.96 + 0.22 * (1 if i % 2 else -1) * thick / rad)
        m.box(f"sprk{tag}{i}", size=(0.7, 0.3, 0.3), at=(x + rr * math.cos(a), y - thick * 0.76, z + rr * math.sin(a)), role=DOTS[i % 6], rot=(0, 47 * i % 180, 0))


def donut():
    # Donut géant posé debout sur un biscuit, plus petit donut chocolat à côté
    m = new("GiantDonut")
    m.box("cookie", size=(8.6, 4.6, 0.8), at=(0.4, 0, 0.4), role="caramel", chamfer=0.25)
    for i, (x, y) in enumerate([(-3.0, -1.5), (3.8, -1.2), (2.4, 1.5), (-2.6, 1.4)]):
        m.box(f"chip{i}", size=(0.8, 0.8, 0.3), at=(x, y, 0.85), role="choco_f")
    donut_ring(m, "A", -0.6, 0.3, 4.4, 2.6, 1.9, "caramel_f", "pink_f")
    donut_ring(m, "B", 3.5, -0.2, 2.1, 1.0, 1.0, "caramel_f", "choco_f", n=8)
    return m


def cake_castle():
    # Repère : le château-gâteau, trois étages glacés, quatre tours-gaufrettes à toit en cornet, cerise au sommet
    m = new("CakeCastle")
    m.prism("plate", radius=16.5, height=1.0, at=(0, 0, 0.5), role="white", sides=16)
    m.prism("plate_rim", radius=15.6, height=0.4, at=(0, 0, 1.1), role="pink_light", sides=16)
    tiers = [(12.6, 1.2, 8.0, "caramel", "pink"), (9.0, 9.2, 7.0, "choco", "cream"), (5.6, 16.2, 6.0, "pink_light", "mint")]
    for i, (rad, z, h, cake, ice) in enumerate(tiers):
        m.prism(f"tier{i}", radius=rad, height=h, at=(0, 0, z + h / 2), role=cake, sides=12, turn=15)
        m.prism(f"jam{i}", radius=rad + 0.12, height=0.8, at=(0, 0, z + h * 0.42), role="red" if i != 2 else "white", sides=12, turn=15)
        m.prism(f"ice{i}", radius=rad + 0.5, height=1.4, at=(0, 0, z + h - 0.5), role=ice, sides=12, turn=15)
        n = 12
        for j in range(n):
            a = math.radians(j * 30)
            d = 1.2 + (j % 3) * 0.8
            q = rad * math.cos(math.radians(15)) + 0.15
            m.box(f"drip{i}{j}", size=(0.8, rad * 0.34, d + 0.6), at=(math.cos(a) * q, math.sin(a) * q, z + h - 1.0 - d / 2), role=ice, rot=(0, 0, j * 30))
            b = math.radians(j * 30 + 15)
            m.box(f"cream{i}{j}", size=(1.5, 1.5, 1.3), at=(math.cos(b) * (rad - 0.9), math.sin(b) * (rad - 0.9), z + h + 0.75), role="white", taper=0.35, chamfer=0.2)
    # Porte et fenêtres
    m.box("gate_frame", size=(6.0, 1.4, 6.4), at=(0, -12.3, 4.2), role="white", chamfer=0.3)
    m.box("gate", size=(4.2, 1.4, 5.2), at=(0, -12.6, 3.7), role="choco_f", chamfer=0.25)
    m.box("gate_line", size=(0.25, 0.3, 5.0), at=(0, -13.35, 3.7), role="dark")
    for s in (-1, 1):
        m.box(f"gate_knob{s}", size=(0.5, 0.4, 0.5), at=(s * 0.7, -13.4, 3.7), role="lemon")
        m.box(f"win{s}", size=(1.8, 0.8, 2.4), at=(s * 2.7, -8.75, 13.2), role="lemon", chamfer=0.2)
        m.box(f"win_bar{s}", size=(0.3, 0.9, 2.4), at=(s * 2.7, -8.85, 13.2), role="white")
    m.box("win_top", size=(1.8, 0.8, 2.2), at=(0, -5.4, 19.2), role="lemon", chamfer=0.2)
    m.box("win_top_bar", size=(0.3, 0.9, 2.2), at=(0, -5.5, 19.2), role="white")
    # Tours en gaufrette, toit en cornet, boule de glace
    for i, (x, y, h, c) in enumerate([(-11.6, -6.4, 13.0, "pink"), (11.6, -6.4, 13.0, "mint"), (-11.0, 6.6, 16.0, "blue"), (11.0, 6.6, 16.0, "violet")]):
        m.prism(f"wafer{i}", radius=2.5, height=h, at=(x, y, 1.0 + h / 2), role="cream", sides=8, turn=22.5)
        for j in range(3):
            m.prism(f"wafer_ring{i}{j}", radius=2.65, height=0.7, at=(x, y, 3.0 + j * (h - 4) / 2), role=c, sides=8, turn=22.5)
        m.prism(f"scoop{i}", radius=3.0, height=1.6, at=(x, y, 1.0 + h + 0.6), role=c, sides=8, turn=22.5)
        m.prism(f"cone{i}", radius=2.7, height=5.6, at=(x, y, h + 5.1), role="caramel", sides=8, turn=22.5, taper=0.1)
        m.box(f"cone_tip{i}", size=(1.0, 1.0, 1.0), at=(x, y, h + 8.1), role="red", chamfer=0.28)
    # Sommet : gros glaçage et cerise
    m.prism("swirl_a", radius=3.4, height=1.8, at=(0, 0, 23.0), role="white", sides=10, taper=0.8)
    m.prism("swirl_b", radius=2.3, height=1.6, at=(0, 0, 24.5), role="white", sides=10, turn=18, taper=0.75)
    m.box("cherry", size=(3.0, 3.0, 2.9), at=(0, 0, 26.4), role="red", chamfer=0.8)
    m.beam("stem", start=(0, 0, 27.6), end=(1.4, 0, 30.4), role="mint_f", width=0.5)
    # Rivière de chocolat qui sort de la porte
    m.box("river", size=(4.0, 5.6, 0.5), at=(0, -15.2, 1.1), role="choco_f", chamfer=0.1)
    m.box("river_fall", size=(4.0, 0.8, 1.5), at=(0, -17.7, 0.75), role="choco_f", chamfer=0.1)
    return m


BUILDERS = {
    "Lollipop": lollipop,
    "CandyCane": candy_cane,
    "Gumdrops": gumdrops,
    "CottonCandyTree": cotton_tree,
    "GingerbreadHouse": gingerbread,
    "Cupcake": cupcake,
    "GiantDonut": donut,
    "CakeCastle": cake_castle,
}
