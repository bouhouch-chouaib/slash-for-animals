# Le lobby du Nouvel An 2027 : le portail-horloge du boss, le panneau des résolutions, le chapeau de fête de Kitsu.
# Après kit/professor/titan/export, même espace de noms, dans le Blender de Ropilot :
#   print(lobby(DOSSIER_DES_TEXTURES))   puis importer « NewYearLobby » à l'échelle 1,8 et lancer install_lobby.lua
# Tout regarde vers -Y (l'avant), pivot au sol. Les pièces mobiles ont leur axe au centre du cadran (0, 0, DIAL).
import math

import numpy as np

DIAL = 4.35  # hauteur du centre du cadran
HOLE = 3.35  # rayon de l'ouverture


def lobby_palette():
    titan_palette()  # noqa: F821
    mat("hot", "#FFC24A", emit=1.5)  # noqa: F821
    mat("paper", "#FFF1CF", 0.8, shade="#C99A5E")  # noqa: F821
    mat("violet", "#8F6BFF", 0.5, shade="#3B2496")  # noqa: F821
    mat("cyan", "#35C4F2", 0.5, shade="#12568F")  # noqa: F821
    mat("gold", "#FFC93A", 0.38, 0.25, shade="#C06A12")  # noqa: F821
    mat("white", "#FFF6E4", 0.6, shade="#A9A5C8")  # noqa: F821


def flat(v):
    # À partir d'ici, ce qui se dessine à plat (x, y, z en épaisseur) se dresse face à -Y, centré sur v
    XF.append(Matrix.Translation(v) @ Matrix.Rotation(math.pi / 2, 4, "X"))  # noqa: F821


def digits(name, text, at, h, m, w=0.17, deep=0.3):
    # Chiffres ronds en ruban épais
    P = {
        "2": [(-0.27, 0.72), (-0.2, 0.93), (0.02, 1.0), (0.24, 0.9), (0.27, 0.68), (0.12, 0.42), (-0.12, 0.2), (-0.28, 0.02), (-0.02, 0.0), (0.3, 0.0)],
        "0": [(0.0, 1.0), (0.24, 0.86), (0.3, 0.5), (0.24, 0.14), (0.0, 0.0), (-0.24, 0.14), (-0.3, 0.5), (-0.24, 0.86), (0.0, 1.0), (0.1, 0.97)],
        "7": [(-0.29, 1.0), (0.0, 1.0), (0.28, 0.99), (0.2, 0.76), (0.04, 0.42), (-0.07, 0.0)],
    }
    x = -(len(text) - 1) * 0.43
    for k, c in enumerate(text):
        pts = [(at[0] + (x + k * 0.86 + px) * h, at[1], at[2] + (py - 0.5) * h) for px, py in P[c]]
        strand(f"{name}{k}", pts, [w * h] * 2, [deep * h] * 2, m, n=6, k=17, power=3.5, up=(0.3, 0, 1), angle=40)  # noqa: F821


def star(name, at, r, m, deep=0.3, points=4, pinch=0.3, turn=0.0):
    out = []
    for k in range(points * 2):
        a = turn + math.pi * k / points
        q = r if k % 2 == 0 else r * pinch
        out.append((math.sin(a) * q, math.cos(a) * q))
    cut(name, out[::-1], deep, at, (1, 0, 0), (0, 0, 1), m, bevel=r * 0.05)  # noqa: F821


def rocket(name, foot, lean, h, r, body, stripe):
    # Fusée de feu d'artifice sur sa baguette ; lean : penchée (x, y)
    d = Vector((lean[0], lean[1], 1)).normalized()  # noqa: F821
    p = lambda t: tuple(Vector(foot) + d * t)  # noqa: E731, F821
    strand(name + "stick", [p(0), p(h * 0.3), p(h * 0.55)], [r * 0.2] * 2, [r * 0.2] * 2, "brassD", n=5, k=4)  # noqa: F821
    lathe(name + "tube", [(r * 0.8, 0), (r, h * 0.03), (r, h * 0.5), (r * 0.8, h * 0.51)], p(h * 0.32), d, body, n=12)  # noqa: F821
    for k in range(3):
        z = h * (0.38 + 0.16 * k)
        lathe(f"{name}ring{k}", [(r, 0), (r * 1.07, h * 0.012), (r * 1.07, h * 0.062), (r, h * 0.075)], p(z), d, stripe, n=12)  # noqa: F821
    lathe(name + "nose", [(r * 1.28, 0), (r * 1.3, h * 0.015), (r * 0.7, h * 0.11), (r * 0.02, h * 0.21)], p(h * 0.82), d, stripe, n=12)  # noqa: F821
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.5
        x = Vector((math.cos(a), math.sin(a), 0))  # noqa: F821
        cut(f"{name}fin{k}", [(r * 0.9, 0.16 * h), (r * 2.1, -0.02 * h), (r * 1.9, -0.05 * h), (r * 0.9, 0.02 * h)], r * 0.2, p(h * 0.34), x, d, stripe, bevel=0)  # noqa: F821


def portal():
    begin("Portal")  # noqa: F821
    lobby_palette()
    c = (0, 0, DIAL)
    # Parvis : deux marches ovales, bord de laiton
    XF.append(Matrix.Diagonal((1, 0.62, 1, 1)))  # noqa: F821
    for k, (r, z, h) in enumerate(((6.0, 0, 0.42), (4.75, 0.42, 0.42))):
        lathe(f"Frame_step{k}", [(r, z), (r, z + h - 0.12), (r - 0.1, z + h)], (0, 0, 0), (0, 0, 1), "stone" if k else "stoneD", n=36)  # noqa: F821
        band(f"Frame_edge{k}", (0, 0, 0), r - 0.32, r + 0.07, z + h - 0.16, 0.2, "brass", n=48, bevel=0.03)  # noqa: F821
    for k in range(12):
        band(f"Frame_tile{k}", (0, 0, 0), 2.6, 4.35, 0.8, 0.09, "stoneL" if k % 2 else "stone", k * 30 - 15, k * 30 + 15, n=5, gap=0.05)  # noqa: F821
    XF.pop()  # noqa: F821

    # Le cadran : couronne d'acier entre deux cercles de laiton, heures lumineuses, dents tout autour
    flat(c)
    band("Frame_ring", (0, 0, 0), HOLE, HOLE + 1.35, -0.5, 1.0, "steel", n=60, bevel=0.05)  # noqa: F821
    band("Frame_inner", (0, 0, 0), HOLE - 0.12, HOLE + 0.16, -0.62, 1.24, "gold", n=60, bevel=0.05)  # noqa: F821
    band("Frame_outer", (0, 0, 0), HOLE + 1.2, HOLE + 1.46, -0.6, 1.2, "brass", n=60, bevel=0.05)  # noqa: F821
    band("Frame_track", (0, 0, 0), HOLE + 0.2, HOLE + 0.34, 0.5, 0.06, "steelL", n=60)  # noqa: F821
    for k in range(24):  # dents de l'horloge
        a = k * 15
        if 150 < a < 210:
            continue
        band(f"Frame_tooth{k}", (0, 0, 0), HOLE + 1.4, HOLE + 1.72, -0.3, 0.6, "brassD", a - 3.6, a + 3.6, n=3, bevel=0.04)  # noqa: F821
    for k in range(60):
        if k % 5:
            band(f"Frame_minute{k}", (0, 0, 0), HOLE + 0.2, HOLE + 0.36, 0.53, 0.06, "gold", k * 6 - 0.6, k * 6 + 0.6, n=2)  # noqa: F821
    XF.pop()  # noqa: F821
    numerals = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
    for k, text in enumerate(numerals):
        a = math.radians(k * 30)
        at = (math.sin(a) * (HOLE + 0.78), -0.55, DIAL + math.cos(a) * (HOLE + 0.78))
        roman(f"Frame_hour{k}_", text, at, 0.72 if k % 3 else 0.9, k * 30, "hot" if k == 0 else "glowL" if k % 3 == 0 else "gold", 0.16)  # noqa: F821

    # Fronton : 2027 sur son écusson, une étoile au sommet
    top = DIAL + HOLE + 1.78
    cut("Frame_crest", [(-2.15, -0.35), (-1.5, -0.75), (1.5, -0.75), (2.15, -0.35), (2.35, 0.55), (1.55, 1.0), (0.65, 1.12), (0, 1.55), (-0.65, 1.12), (-1.55, 1.0), (-2.35, 0.55)], 0.62, (0, 0, top + 0.55), (1, 0, 0), (0, 0, 1), "gold", bevel=0.09)  # noqa: F821
    cut("Frame_crestIn", [(-1.95, -0.25), (-1.4, -0.58), (1.4, -0.58), (1.95, -0.25), (2.12, 0.46), (1.45, 0.83), (-1.45, 0.83), (-2.12, 0.46)], 0.62, (0, -0.1, top + 0.55), (1, 0, 0), (0, 0, 1), "steelD", bevel=0.05)  # noqa: F821
    digits("Frame_year", "2027", (0, -0.48, top + 0.64), 0.98, "hot", 0.1, 0.16)
    star("Frame_star", (0, -0.05, top + 2.35), 0.8, "gold", 0.36, 8, 0.52)
    star("Frame_starIn", (0, -0.24, top + 2.35), 0.5, "hot", 0.12, 4, 0.3)
    # Paratonnerres du professeur, en éventail
    for s in (-1, 1):
        for d, long in ((38, 1.9), (62, 1.45)):
            a = math.radians(d) * s
            n = np.array([math.sin(a), 0, math.cos(a)])
            o = np.array(c) + n * (HOLE + 1.55)
            strand(f"Frame_rod{s}{d}", [o, o + n * long * 0.6, o + n * long], [0.24, 0.16, 0.08], [0.24, 0.16, 0.08], "brass", n=6, k=5)  # noqa: F821
            for q in (0.35, 0.6):
                lathe(f"Frame_coil{s}{d}{q}", [(0.1, -0.05), (0.3, -0.03), (0.3, 0.03), (0.1, 0.05)], o + n * long * q, n, "copper", n=10)  # noqa: F821
            lathe(f"Frame_orb{s}{d}", [(0.02, -0.2), (0.2, -0.17), (0.28, 0), (0.2, 0.17), (0.02, 0.26)], o + n * (long + 0.15), n, "glowL", n=8)  # noqa: F821
    # Consoles qui tiennent la couronne, et les fusées prêtes à partir
    for s in (-1, 1):
        cut(f"Frame_brace{s}", [(0, 0), (1.5, 0), (1.32, 0.5), (0.95, 0.9), (0.72, 1.7), (0.3, 2.15), (0, 1.7)][:: 1 if s > 0 else 1], 1.5, (s * 3.05, 0, 0.8), (s, 0, 0), (0, 0, 1), "steelD", bevel=0.08)  # noqa: F821
        cut(f"Frame_braceTrim{s}", [(0.14, 0.12), (1.3, 0.12), (1.16, 0.44), (0.82, 0.8), (0.6, 1.52), (0.3, 1.86), (0.14, 1.6)], 1.66, (s * 3.05, 0, 0.8), (s, 0, 0), (0, 0, 1), "brass", bevel=0.05)  # noqa: F821
        cut(f"Frame_braceIn{s}", [(0.26, 0.24), (1.12, 0.24), (1.02, 0.4), (0.7, 0.72), (0.48, 1.42), (0.3, 1.62), (0.26, 1.5)], 1.76, (s * 3.05, 0, 0.8), (s, 0, 0), (0, 0, 1), "steel", bevel=0.03)  # noqa: F821
        x = s * 5.0
        lathe(f"Frame_pot{s}", [(0.72, 0), (0.86, 0.1), (0.8, 0.75), (0.92, 0.85), (0.92, 1.0), (0.7, 1.0), (0.66, 0.7)], (x, -1.35, 0.42), (0, 0, 1), "brassD", n=16)  # noqa: F821
        lathe(f"Frame_sand{s}", [(0.72, 0.8), (0.02, 0.86)], (x, -1.35, 0.42), (0, 0, 1), "dark", n=16)  # noqa: F821
        rocket(f"Frame_ra{s}", (x - s * 0.1, -1.2, 0.9), (s * 0.06, 0.02), 3.1, 0.3, "steel", "gold")
        rocket(f"Frame_rb{s}", (x + s * 0.3, -1.45, 0.9), (s * 0.26, -0.06), 2.6, 0.25, "violet", "white")
        rocket(f"Frame_rc{s}", (x - s * 0.38, -1.62, 0.9), (-s * 0.12, -0.12), 2.1, 0.22, "cyan", "gold")

    # Fermé : le fond du cadran, ses rouages. Il s'efface quand le portail s'ouvre
    flat((0, 0.15, DIAL))
    band("Face_disc", (0, 0, 0), 0.0, HOLE - 0.05, -0.2, 0.2, "steelD", n=60)  # noqa: F821
    for r in (1.15, 2.35):
        band(f"Face_line{r}", (0, 0, 0), r, r + 0.09, 0, 0.05, "brass", n=48)  # noqa: F821
    for k in range(12):
        band(f"Face_ray{k}", (0, 0, 0), 2.52, 3.18, 0, 0.06, "gold" if k % 3 == 0 else "steelL", k * 30 - 1.6, k * 30 + 1.6, n=2)  # noqa: F821
    XF.pop()  # noqa: F821
    gearwheel("Face_gearA", (-1.15, -0.02, DIAL - 0.85), (0, -1, 0), 1.25, 14, 0.18, "brass")  # noqa: F821
    gearwheel("Face_gearB", (1.0, -0.02, DIAL - 1.45), (0, -1, 0), 0.92, 11, 0.18, "copper", turn=0.2)  # noqa: F821
    gearwheel("Face_gearC", (0.95, -0.02, DIAL + 1.2), (0, -1, 0), 1.05, 12, 0.18, "brassD", turn=0.1)  # noqa: F821

    # Les aiguilles, à midi ; leur axe est au centre du cadran
    for name, long, wide, y in (("HandHour", 1.95, 0.34, -0.42), ("HandMinute", 2.95, 0.26, -0.56)):
        cut(name + "_a", [(-0.09, -0.5), (0.09, -0.5), (0.1, long * 0.55), (wide, long * 0.68), (0, long), (-wide, long * 0.68), (-0.1, long * 0.55)], 0.13, (0, y, DIAL), (1, 0, 0), (0, 0, 1), "gold", bevel=0.02)  # noqa: F821
        cut(name + "_b", [(0, long * 0.6), (wide * 0.55, long * 0.7), (0, long * 0.88), (-wide * 0.55, long * 0.7)], 0.18, (0, y, DIAL), (1, 0, 0), (0, 0, 1), "hot", bevel=0)  # noqa: F821
    lathe("HandMinute_cap", [(0.02, -0.1), (0.3, -0.08), (0.3, 0.05), (0.14, 0.14), (0.02, 0.16)], (0, -0.66, DIAL), (0, -1, 0), "gold", n=14)  # noqa: F821

    # Ouvert : un tourbillon de minuit. Trois couches qui tournent chacune à leur allure
    def arms(name, count, r0, r1, sweep, wide, y, m):
        for k in range(count):
            A = np.linspace(0, 1, 12)
            line = [(r0 + (r1 - r0) * t, k * 2 * math.pi / count + sweep * t**0.8) for t in A]
            w = [wide * math.sin(math.pi * min(1, 0.08 + t * 0.92)) ** 0.8 * (0.35 + t) for t in A]
            out = [((r + q) * math.sin(a), (r + q) * math.cos(a)) for (r, a), q in zip(line, w)]
            back = [((r - q) * math.sin(a), (r - q) * math.cos(a)) for (r, a), q in zip(line, w)][::-1]
            for i in range(11):
                cut(f"{name}_{k}_{i}", [out[i], out[i + 1], back[10 - i], back[11 - i]], 0.05, (0, y, DIAL), (1, 0, 0), (0, 0, 1), m, bevel=0)  # noqa: F821

    flat((0, 0.1, DIAL))
    band("VeilA_disc", (0, 0, 0), 0.0, HOLE - 0.02, -0.04, 0.04, "glow", n=60)  # noqa: F821
    XF.pop()  # noqa: F821
    arms("VeilB", 5, 0.35, HOLE - 0.25, 3.0, 0.26, -0.06, "glowL")
    arms("VeilC", 3, 0.5, HOLE - 0.5, 3.6, 0.1, -0.2, "hot")


def panel():
    # Panneau des résolutions : deux fusées pour poteaux, un tableau de nuit, quatre feuilles épinglées, un demi-cadran
    begin("Panel")  # noqa: F821
    lobby_palette()
    for s in (-1, 1):
        x = s * 3.62
        lathe(f"Board_foot{s}", [(0.72, 0), (0.72, 0.16), (0.52, 0.24), (0.42, 0.5)], (x, 0, 0), (0, 0, 1), "stoneD", n=12)  # noqa: F821
        lathe(f"Board_post{s}", [(0.33, 0.2), (0.33, 4.5)], (x, 0, 0), (0, 0, 1), "steel", n=12)  # noqa: F821
        for k in range(5):
            lathe(f"Board_hoop{s}{k}", [(0.33, 0), (0.4, 0.05), (0.4, 0.2), (0.33, 0.25)], (x, 0, 0.55 + k * 0.92), (0, 0, 1), "gold", n=12)  # noqa: F821
        lathe(f"Board_nose{s}", [(0.5, 0), (0.52, 0.06), (0.3, 0.6), (0.02, 1.15)], (x, 0, 4.5), (0, 0, 1), "gold", n=12)  # noqa: F821
        lathe(f"Board_tip{s}", [(0.02, -0.18), (0.16, -0.1), (0.2, 0.02), (0.02, 0.24)], (x, 0, 5.75), (0, 0, 1), "hot", n=8)  # noqa: F821
        for q in range(3):
            a = math.pi / 2 * (q - 1) + (0 if s > 0 else math.pi)
            cut(f"Board_fin{s}{q}", [(0.3, 1.15), (0.95, 0.35), (0.85, 0.2), (0.3, 0.4)], 0.12, (x, 0, 0.1), (math.cos(a), -abs(math.sin(a)) if q != 1 else 0, 0), (0, 0, 1), "violet", bevel=0.02)  # noqa: F821
    P = [(-3.35, -1.75), (3.35, -1.75), (3.35, 1.45), (2.6, 1.75), (-2.6, 1.75), (-3.35, 1.45)]
    cut("Board_frame", P, 0.5, (0, 0.05, 2.6), (1, 0, 0), (0, 0, 1), "brass", bevel=0.09)  # noqa: F821
    cut("Board_plate", [(x * 0.94, z * 0.9) for x, z in P], 0.5, (0, -0.07, 2.6), (1, 0, 0), (0, 0, 1), "steelD", bevel=0.04)  # noqa: F821
    # Quatre feuilles, chacune son sceau : le cadran, l'éclair, le cœur du titan, la fusée
    for k, (x, z, d) in enumerate(((-2.2, 2.45, 4), (-0.72, 2.32, -3), (0.78, 2.45, 2), (2.25, 2.3, -5))):
        t = math.radians(d)
        r, v = (math.cos(t), 0, math.sin(t)), (-math.sin(t), 0, math.cos(t))
        cut(f"Board_sheet{k}", [(-0.6, -0.92), (0.38, -0.92), (0.6, -0.7), (0.6, 0.92), (-0.6, 0.92)], 0.08, (x, -0.36, z), r, v, "paper", bevel=0.02)  # noqa: F821
        cut(f"Board_curl{k}", [(0.38, -0.92), (0.6, -0.7), (0.36, -0.66)], 0.12, (x, -0.39, z), r, v, "gold", bevel=0)  # noqa: F821
        for j in range(3):
            cut(f"Board_ink{k}{j}", [(-0.42, -0.05), (0.42 - 0.22 * (j == 2), -0.05), (0.42 - 0.22 * (j == 2), 0.05), (-0.42, 0.05)], 0.06, (x + 0.34 * math.sin(t) + 0.24 * j * math.sin(t), -0.39, z - 0.18 - 0.24 * j), r, v, "stone", bevel=0)  # noqa: F821
        lathe(f"Board_pin{k}", [(0.02, -0.02), (0.13, 0), (0.13, 0.08), (0.02, 0.15)], (x - math.sin(t) * 0.8, -0.4, z + 0.8), (0, -1, 0), "hot", n=8)  # noqa: F821
        e = (x - math.sin(t) * 0.36, -0.42, z + 0.36)
        if k == 0:
            torus("Board_seal0", e, (0, -1, 0), 0.24, 0.05, "steel", n=16, k=5)  # noqa: F821
            cut("Board_seal0a", [(-0.03, 0), (0.03, 0), (0.03, 0.2), (-0.03, 0.2)], 0.05, e, (1, 0, 0), (0, 0, 1), "steel", bevel=0)  # noqa: F821
            cut("Board_seal0b", [(0, -0.03), (0.15, -0.03), (0.15, 0.03), (0, 0.03)], 0.05, e, (1, 0, 0), (0, 0, 1), "steel", bevel=0)  # noqa: F821
        elif k == 1:
            cut("Board_seal1", [(0.05, 0.32), (-0.2, -0.04), (-0.03, -0.04), (-0.08, -0.32), (0.2, 0.08), (0.03, 0.08), (0.14, 0.32)], 0.08, e, (1, 0, 0), (0, 0, 1), "cyan", bevel=0)  # noqa: F821
        elif k == 2:
            star("Board_seal2", e, 0.33, "violet", 0.08, 8, 0.6)
        else:
            star("Board_seal3", e, 0.34, "brassD", 0.08, 5, 0.42)
    # Fronton : un demi-cadran arrêté une minute avant minuit
    top = (0, -0.02, 4.25)
    half = lambda r: [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, math.pi, 17)]  # noqa: E731
    cut("Board_dialRim", half(1.45), 0.56, top, (1, 0, 0), (0, 0, 1), "gold", bevel=0.06)  # noqa: F821
    cut("Board_dial", [(x, z + 0.1) for x, z in half(1.2)], 0.56, (0, -0.1, 4.25), (1, 0, 0), (0, 0, 1), "steel", bevel=0.04)  # noqa: F821
    digits("Board_year", "2027", (0, -0.46, 4.72), 0.5, "hot", 0.1, 0.16)
    for k in range(7):
        a = math.pi * (k + 0.5) / 7
        cut(f"Board_tick{k}", [(-0.035, -0.09), (0.035, -0.09), (0.035, 0.09), (-0.035, 0.09)], 0.08, (math.cos(a) * 1.05, -0.4, 4.35 + math.sin(a) * 1.05), (math.sin(a), 0, -math.cos(a)), (math.cos(a), 0, math.sin(a)), "gold", bevel=0)  # noqa: F821
    star("Board_star", (0, -0.05, 6.1), 0.5, "gold", 0.26, 8, 0.52)
    star("Board_starIn", (0, -0.2, 6.1), 0.3, "hot", 0.1, 4, 0.32)
    # Guirlande d'ampoules
    for s in (-1, 1):
        W = [(s * 3.62, -0.42, 4.55), (s * 2.9, -0.46, 3.98), (s * 2.1, -0.46, 3.9), (s * 1.35, -0.42, 4.3)]
        strand(f"Board_wire{s}", W, [0.035] * 2, [0.035] * 2, "dark", n=4, k=10)  # noqa: F821
        for j, q in enumerate(curve(W, 6)[1:-1]):  # noqa: F821
            lathe(f"Board_bulb{s}{j}", [(0.02, -0.24), (0.11, -0.14), (0.1, -0.02), (0.04, 0.03)], tuple(q), (0, 0, 1), "hot" if j % 2 else "glowL", n=7)  # noqa: F821


def hat():
    # Chapeau de fête, posé sur la tête de Kitsu entre ses oreilles
    begin("Hat")  # noqa: F821
    lobby_palette()
    H, R = 1.5, 0.52
    lathe("Hat_cone", [(R, 0), (R * 0.5, H * 0.5), (0.02, H)], (0, 0, 0), (0, 0, 1), "steel", n=14)  # noqa: F821
    P = [((R * (1 - t) + 0.05) * math.cos(t * 4 * math.pi), (R * (1 - t) + 0.05) * math.sin(t * 4 * math.pi), H * t) for t in np.linspace(0.04, 0.88, 40)]
    strand("Hat_spiral", P, [0.07, 0.05], [0.05, 0.04], "gold", n=5, k=60)  # noqa: F821
    torus("Hat_brim", (0, 0, 0.03), (0, 0, 1), R, 0.08, "gold", n=16, k=6)  # noqa: F821
    for k in range(3):
        star(f"Hat_pom{k}", (0, 0, H + 0.06), 0.2, "hot", 0.12, 5, 0.42, k * 0.42)


def lobby(folder):
    LOW[0] = True  # noqa: F821
    TINY_KEEP = ()  # noqa: F841
    portal()
    panel()
    hat()
    made = pack("NewYearLobby", {"Portal": 1.4, "Panel": 1.0, "Hat": 0.6}, folder)  # noqa: F821
    return made, sum(made.values())
