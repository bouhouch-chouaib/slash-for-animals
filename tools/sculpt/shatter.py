# L'arène qui se brise, à la fin du combat : son sol (titan.py, `arena`) refait en dalles séparées, chacune avec sa roche
# dessous. Après kit/professor/titan/export, même espace de noms, dans le Blender de Ropilot :
#   print(shattered(DOSSIER_DES_TEXTURES))   puis importer « NewYearShatter » à l'échelle 4 et lancer install_shatter.lua
import math
import random

import numpy as np


def under(name, c, r0, r1, a0, a1, deep, seed):
    # Roche sous une dalle : le secteur, qui se resserre en descendant
    rnd = random.Random(seed)
    P = []
    for a in np.radians(np.linspace(a0 + 1, a1 - 1, 4)):
        for r in (r0, r1):
            P.append((c[0] + math.sin(a) * r, c[1] + math.cos(a) * r, -0.02))
    top = len(P)
    m = np.mean(P, axis=0)
    for q, z in ((0.92, 0.42), (0.55, 0.8), (0.2, 1.0)):
        for k in range(0, top, 1 if q > 0.6 else 2):
            p = np.array(P[k])
            s = q * rnd.uniform(0.82, 1.08)
            P.append((m[0] + (p[0] - m[0]) * s, m[1] + (p[1] - m[1]) * s, -deep * z * rnd.uniform(0.75, 1.1)))
    b = bmesh.new()  # noqa: F821
    for p in P:
        b.verts.new(p)
    bmesh.ops.convex_hull(b, input=b.verts)  # noqa: F821
    for v in [v for v in b.verts if not v.link_faces]:
        b.verts.remove(v)
    b.verts.index_update()
    b.faces.ensure_lookup_table()
    V, F = [tuple(v.co) for v in b.verts], [[v.index for v in f.verts] for f in b.faces]
    b.free()
    put(name, V, F, "stoneD", angle=8, tint=0.09)  # noqa: F821


def shatter():
    begin("Shatter")  # noqa: F821
    titan_palette()  # noqa: F821
    c = (0, -17.0, 0)
    ring = lambda r, d, z: np.array([math.sin(math.radians(d)) * r, c[1] + math.cos(math.radians(d)) * r, z])  # noqa: E731
    for k in range(12):
        n, a0, a1 = f"Slab{k}_", k * 30 - 15, k * 30 + 15
        band(n + "tile", c, 7.75, 11.3, 0.0, 0.2, "stone" if k % 2 else "stoneL", a0, a1, n=5, gap=0.07)  # noqa: F821
        band(n + "groove", c, 7.36, 7.75, 0.0, 0.18, "brassD", a0, a1, n=5)  # noqa: F821
        band(n + "track", c, 6.24, 7.36, 0.0, 0.2, "stoneD", a0, a1, n=5)  # noqa: F821
        band(n + "rim", c, 11.3, 12.0, -0.9, 1.08, "brass", a0, a1, n=5, bevel=0.14)  # noqa: F821
        roman(n + "num", ROMAN[k], ring(9.6, k * 30, 0.15), 1.75 if k % 3 == 0 else 1.35, k * 30, "glowL" if k % 3 == 0 else "brass", 0.12, flat=True)  # noqa: F821
        for j in range(-2, 3):
            t = math.radians(k * 30 + j * 6)
            w, h = (0.1, 0.42) if j == 0 else (0.05, 0.24)
            cut(f"{n}minute{j}", [(-w, -h), (w, -h), (w, h), (-w, h)], 0.08, ring(6.8, math.degrees(t), 0.17), (math.cos(t), -math.sin(t), 0), (math.sin(t), math.cos(t), 0), "brass", bevel=0)  # noqa: F821
        under(n + "rock", c, 6.3, 11.4, a0, a1, 2.6 + 1.5 * ((k * 7) % 5) / 4, k)
    for k in range(6):
        n, a0 = f"Wedge{k}_", k * 60
        for j in range(2):
            band(f"{n}tile{j}", c, 4.5, 6.2, 0.0, 0.2, "stone" if j else "stoneL", a0 + j * 30, a0 + j * 30 + 30, n=4, gap=0.06)  # noqa: F821
        band(n + "disc", c, 2.9, 4.4, 0.0, 0.2, "stone", a0, a0 + 60, n=7, gap=0.05)  # noqa: F821
        under(n + "rock", c, 2.9, 6.2, a0, a0 + 60, 3.4 + (k % 3), 40 + k)
    gearwheel("Hub_gear", (0, c[1], 0.11), (0, 0, 1), 3.0, 16, 0.3, "brass", spokes=6, hole=0.76)  # noqa: F821
    band("Hub_disc", c, 0.1, 2.85, -0.1, 0.24, "stoneD", n=20)  # noqa: F821
    lathe("Hub_heart", [(0.0, 0.1), (1.25, 0.12), (1.2, 0.205), (0.8, 0.225), (0.0, 0.23)], c, (0, 0, 1), "glow", n=24)  # noqa: F821
    under("Hub_rock", c, 0.4, 2.8, 0, 359, 6.5, 60)
    for k in range(3):
        rock(f"Rock{k}_", (16 + 6 * k, c[1], 0), (1.5, 1.1, 1.9 - 0.3 * k), ("stoneD", "stone", "stoneL")[k], 70 + k, 20)  # noqa: F821


def shattered(folder):
    LOW[0] = True  # noqa: F821
    PAL.clear()  # noqa: F821
    shatter()
    made = pack("NewYearShatter", {"Shatter": 2.2}, folder)  # noqa: F821
    return len(made), sum(made.values())
