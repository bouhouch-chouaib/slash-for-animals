"""Les modèles de Noël (christmas_props.py, christmas_village.py) en blocs simples, sans Blender ni envoi sur Roblox.

Sert à essayer une mise en scène dans une copie locale de la place : mêmes formes, mêmes pièces, mêmes noms, sans tenons
ni biseaux. Usage : python tools/stud/christmas_parts.py sortie.json
Sortie : { modèle : { "height": h, "parts": [ [pièce, x, y, z, 9 nombres de rotation, sx, sy, sz, couleur] ] } }, dans le
repère de Roblox (pied à l'origine, regard vers -Z), comme les modèles montés par rig-animal.lua.
"""

import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def mat(rot):
    # Euler XYZ de Blender : Rz · Ry · Rx
    x, y, z = (math.radians(a) for a in rot)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return [[cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx], [sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx], [-sy, cy * sx, cy * cx]]


class Recorder:
    def __init__(self):
        self.parts, self.colors = [], {}

    def palette(self, **roles):
        self.colors.update({k: v["color"] for k, v in roles.items()})

    def add(self, name, at, m, size, role):
        # Blender (x, y, z) -> Roblox (-x, z, y) : l'avant (-Y) devient -Z. Même changement de base pour la rotation
        flip = [[-1, 0, 0], [0, 0, 1], [0, 1, 0]]
        r = [[sum(flip[i][a] * m[a][b] * flip[j][b] for a in range(3) for b in range(3)) for j in range(3)] for i in range(3)]
        flat = [round(v, 5) for row in r for v in row]
        self.parts.append([name.split("__")[0], *(round(v, 4) for v in (-at[0], at[2], at[1])), *flat, *(round(max(v, 0.05), 4) for v in (size[0], size[2], size[1])), self.colors[role]])

    def box(self, name, size, at, role, chamfer=0, rot=(0, 0, 0), taper=1, axis="z", **_):
        t = taper if isinstance(taper, (int, float)) else sum(taper) / 2
        k = (1 + t) / 2
        self.add(name, at, mat(rot), (size[0] * k, size[1] * k, size[2]), role)

    def beam(self, name, start, end, role, width, depth, chamfer=0, taper=1, **_):
        d = [b - a for a, b in zip(start, end)]
        n = math.sqrt(sum(v * v for v in d)) or 1e-6
        z = [v / n for v in d]
        side = [z[1], -z[0], 0] if abs(z[2]) < 0.99 else [1, 0, 0]
        s = math.sqrt(sum(v * v for v in side))
        x = [v / s for v in side]
        y = [z[1] * x[2] - z[2] * x[1], z[2] * x[0] - z[0] * x[2], z[0] * x[1] - z[1] * x[0]]
        k = (1 + taper) / 2
        self.add(name, [(a + b) / 2 for a, b in zip(start, end)], [[x[i], y[i], z[i]] for i in range(3)], (width * k, depth * k, n), role)

    def prism(self, name, radius, height, at, role, sides=8, turn=0, taper=1, **_):
        # Octogone : quatre boîtes croisées, sur trois tranches quand il s'effile
        slices = 1 if 0.85 < taper < 1.2 else 3
        for j in range(slices):
            r = radius * (1 + (taper - 1) * (j + 0.5) / slices)
            z = at[2] - height / 2 + height * (j + 0.5) / slices
            for k in range(4):
                self.add(name, (at[0], at[1], z), mat((0, 0, k * 45)), (2 * r * math.cos(math.pi / 8), 2 * r * math.sin(math.pi / 8), height / slices), role)

    def pyramid(self, name, size, at, role, **_):
        self.add(name, (at[0], at[1], at[2] + size[2] / 2), mat((0, 0, 0)), (size[0] * 0.6, size[1] * 0.6, size[2]), role)


def main():
    made = {}

    def fur(color, **_):
        return {"color": color}

    def new(name, **roles):
        m = made[name] = Recorder()
        m.palette(ink=fur("#0B0E1A"), white=fur("#FFFFFF"), **roles)
        return m

    ns = {"fur": fur, "flat": fur, "new": new}
    for file in ("christmas_props.py", "christmas_village.py"):
        exec((HERE / file).read_text(encoding="utf-8"), ns)
    for build in ns["CHRISTMAS"].values():
        build()
    # Le Père Noël (santa.py) : même traitement, avec ses articulations
    exec((HERE / "santa.py").read_text(encoding="utf-8"), ns)
    ns["santa"]()
    out = {n: {"height": max(p[2] + p[14] / 2 for p in m.parts), "glows": ns["GLOWS"].get(n, {}), "parts": m.parts} for n, m in made.items()}
    out["Santa"]["joints"] = {n: [-x, z, y, ns["SANTA_PARENTS"].get(n, "Body")] for n, (x, y, z) in ns["SANTA_PIVOTS"].items()}
    Path(sys.argv[1]).write_text(json.dumps(out), encoding="utf-8")
    print({n: len(v["parts"]) for n, v in out.items()})


main()
