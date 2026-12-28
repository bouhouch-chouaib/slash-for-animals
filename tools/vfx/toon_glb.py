"""Écrit les formes de toon_meshes.py en .glb, pour les mettre en ligne (Open Cloud).

    python tools/vfx/toon_glb.py <dossier> [Forme ...]      -> <dossier>/toon_vfx.glb

Une forme = un maillage à son nom, couleurs de sommets comprises (une par face : les facettes restent nettes).
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np

import toon_meshes

TOYS = {"Puff"}  # comme dans build_toon_meshes.luau
# Mesuré le 28 déc. 2026 : Roblox tourne le modèle d'un demi-tour et garde les couleurs telles quelles (pas de
# conversion en linéaire, contrairement à la norme glTF)
TURN = np.array([-1, 1, -1], np.float32)


def shade(name, tone):
    own = toon_meshes.ramp(name, tone)
    if own:
        return own
    dark = 1 - tone
    rgb = (1 - dark * 2.1, 1 - dark * 1.6, 1 - dark * 0.4) if name in TOYS else (tone,) * 3
    return [min(max(c, 0), 1) for c in rgb]


def write(path, shapes):
    blob, views, accessors, meshes, nodes = bytearray(), [], [], [], []

    def push(data, kind, component, target, bounds=False):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes, "target": target})
        blob.extend(data.tobytes())
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind}
        if bounds:
            entry |= {"min": data.min(0).tolist(), "max": data.max(0).tolist()}
        accessors.append(entry)
        return len(accessors) - 1

    for name, m in shapes.items():
        corners = np.array([f[:3] for f in m.f], int)
        points = (np.asarray(m.v, np.float32) * TURN)[corners].reshape(-1, 3)
        a, b, c = points[0::3], points[1::3], points[2::3]
        normals = np.cross(b - a, c - a)
        normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
        colors = np.array([shade(name, f[3]) + [1.0] for f in m.f], np.float32)
        colors = np.repeat(colors, 3, 0)
        normals = np.repeat(normals, 3, 0).astype(np.float32)
        attributes = {
            "POSITION": push(points, "VEC3", 5126, 34962, True),
            "NORMAL": push(normals, "VEC3", 5126, 34962),
            "COLOR_0": push(colors, "VEC4", 5126, 34962),
        }
        index = push(np.arange(len(points), dtype=np.uint32), "SCALAR", 5125, 34963)
        meshes.append({"name": name, "primitives": [{"attributes": attributes, "indices": index, "material": 0}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1})
    head = {
        "asset": {"version": "2.0"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": [{"name": "Toon", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1]}}],
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": len(blob)}],
    }
    text = json.dumps(head).encode()
    text += b" " * (-len(text) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    body = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    Path(path).write_bytes(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)


if __name__ == "__main__":
    wanted = sys.argv[2:]
    shapes = {n: make() for n, make in toon_meshes.SHAPES.items() if not wanted or n in wanted}
    out = Path(sys.argv[1]) / "toon_vfx.glb"
    write(out, shapes)
    print(out, len(shapes), "formes", sum(len(s.f) for s in shapes.values()), "triangles")
