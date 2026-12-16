"""Pièces 3D de l'attaque des Ailes du Paradis (Config/Heaven, ThrowScene/Heaven) : une plume et une auréole.

    import heaven_props; heaven_props.build()      (dans le Blender de Ropilot, comme designs.py)

Le jeu monte ses ailes avec des copies de la plume. Plume : longue de 1 le long de +Z (racine à l'origine), large
de 0,26, dans le plan YZ ; son bord d'attaque (côté doré) vers +Y. Auréole : rayon 0,9, debout dans le plan YZ.
"""
import math
import os

import designs
import kit
from kit import Matrix


def feather(b):
    rows = 9
    rings = []
    for i in range(rows + 1):
        s = i / rows
        # Étroite à la racine, pleine à mi-longueur, taillée en pointe ; légèrement cambrée
        w = 0.13 * (0.3 + 0.7 * math.sin(math.pi * min(s / 1.06, 1) ** 0.8)) * (1 - max(0, (s - 0.62) / 0.38) ** 2.2)
        y = -0.1 * s * s
        x = 0.05 * math.sin(math.pi * s)
        h = 0.016 * (1 - 0.7 * s)
        if i == rows:
            tip = b._vert("Plume", (x, y, s))
            break
        pts = [(x - 0.012, y - w, s), (x + h, y, s), (x - 0.012, y + w, s), (x - h, y, s)]
        rings.append(([b._vert("Plume", p) for p in pts], s))
    us = (0.0, 0.5, 1.0, 0.5)
    for (ra, va), (rb, vb) in zip(rings, rings[1:]):
        for k in range(4):
            k2 = (k + 1) % 4
            b._face("Plume", (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], va), (us[k2], va), (us[k2], vb), (us[k], vb)])
    last, va = rings[-1]
    for k in range(4):
        k2 = (k + 1) % 4
        b._face("Plume", (last[k], last[k2], tip), [(us[k], va), (us[k2], va), (0.5, 1)])
    b._face("Plume", list(reversed(rings[0][0])), [(0.5, 0.02)] * 4)


def halo(b):
    """Deux cercles fins et une couronne de lances : longues aux quatre coins, courtes entre elles."""
    designs.torus(b, "Halo", (0, 0, 0), 0.86, 0.035, sides=40, seg=6)
    designs.torus(b, "Halo", (0, 0, 0), 0.72, 0.016, sides=36, seg=5)
    count = 16
    for k in range(count):
        a = k / count * math.tau
        out = 1.34 if k % 4 == 0 else (1.14 if k % 2 == 0 else 1.04)
        half = 0.06 if k % 4 == 0 else 0.04
        start = len(b.parts["Halo"]["bm"].verts)
        ring = [b._vert("Halo", p) for p in ((0.92, half, 0), (out, 0, 0), (0.92, -half, 0), (0.88, 0, 0))]
        for side in (1, -1):
            top = b._vert("Halo", (0.94, 0, side * 0.035))
            for i in range(4):
                b._face("Halo", (ring[i], ring[(i + 1) % 4], top))
        b.parts["Halo"]["bm"].verts.ensure_lookup_table()
        b.transform("Halo", b.parts["Halo"]["bm"].verts[start:], Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(a, 4, "Z"))


def build():
    b = kit.Blade("HeavenProps", os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"))
    b.part("Plume", image=b.texture("Plume", designs.heaven_feather, 128, 256), smooth_angle=40)
    b.part("Halo", "#FFD257", smooth_angle=30)
    feather(b)
    halo(b)
    return b.finish()
