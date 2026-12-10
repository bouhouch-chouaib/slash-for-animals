"""Kit de modélisation des lames en low-poly lisse (art bible §4 bis).

Utilisé par designs.py, dans le Blender de Ropilot. Repère commun à toutes les lames : studs, +Z le
long de la lame (vers la pointe), z = 0 sur la prise de la main droite, x = épaisseur, tranchant vers
+Y (−Z une fois dans Roblox), dos vers −Y. Chaque « pièce » (clé) devient un objet Blender, donc une
MeshPart : une couleur unie ou une texture peinte (numpy) par pièce.

Les couleurs sont écrites en sRGB (comme dans les docs) ; le kit les passe en linéaire pour Blender,
sinon l'import Ropilot les délave.
"""

import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out") if "__file__" in globals() else None


def rgb(hex_color):
    h = hex_color.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4))


def linear(channel):
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def color(hex_color):
    """Couleur pour numpy (0-1, sRGB)."""
    return np.array(rgb(hex_color))


def mix(a, b, t):
    """Mélange de deux couleurs hex (ou tableaux) selon t (tableau)."""
    a = color(a) if isinstance(a, str) else a
    b = color(b) if isinstance(b, str) else b
    t = np.asarray(t, dtype=float)[..., None]
    return a * (1 - t) + b * t


def ramp(stops, t):
    """Dégradé par paliers : stops = [(position, hex), ...] triés."""
    t = np.clip(np.asarray(t, dtype=float), 0, 1)
    out = np.zeros(t.shape + (3,))
    for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
        mask = (t >= p0) & (t <= p1)
        k = np.where(mask, (t - p0) / max(p1 - p0, 1e-6), 0)
        out = np.where(mask[..., None], mix(c0, c1, k), out)
    return out


def where(mask, a, b):
    a = color(a) if isinstance(a, str) else a
    b = color(b) if isinstance(b, str) else b
    return np.where(np.asarray(mask)[..., None], a, b)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Blade:
    """Une lame en construction. `blade_id` : Id de Config/Blades (nom de la collection)."""

    def __init__(self, blade_id, out_dir):
        self.id = blade_id
        self.out = out_dir
        self.parts = {}

    # --- Matériaux et textures --------------------------------------------------------------

    def texture(self, name, paint, width=128, height=512):
        """Peint une texture : paint(u, v) rend des couleurs (H, W, 3) ; u en largeur, v en longueur
        (v = 0 en bas). Enregistrée en PNG dans out/."""
        u = np.linspace(0, 1, width)[None, :] * np.ones((height, 1))
        v = np.linspace(0, 1, height)[:, None] * np.ones((1, width))
        pixels = np.clip(paint(u, v), 0, 1)
        os.makedirs(self.out, exist_ok=True)
        path = os.path.join(self.out, f"{self.id}_{name}.png")
        Image.fromarray((np.flipud(pixels) * 255 + 0.5).astype(np.uint8), "RGB").save(path)
        key = f"{self.id}_{name}"
        image = bpy.data.images.get(key)
        if image:
            image.filepath = path
            image.reload()
        else:
            image = bpy.data.images.load(path)
            image.name = key
        return image

    def part(self, key, hex_color=None, image=None, smooth_angle=30, bevel=None):
        """Une pièce = un objet Blender = une MeshPart. La clé « Glow » est passée en Neon après
        l'import (parties lumineuses des lames Épique et plus, art bible §4 bis)."""
        name = f"{self.id}_{key}"
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Roughness"].default_value = 0.55
        for node in [n for n in nodes if n.type == "TEX_IMAGE"]:
            nodes.remove(node)
        if image is not None:
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = image
            tex.interpolation = "Linear"
            mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            r, g, b = (linear(c) for c in rgb(hex_color))
            bsdf.inputs["Base Color"].default_value = (r, g, b, 1)
            mat.diffuse_color = (r, g, b, 1)
        bm = bmesh.new()
        self.parts[key] = {
            "bm": bm,
            "uv": bm.loops.layers.uv.new("UVMap"),
            "mat": mat,
            "smooth": smooth_angle,
            "bevel": bevel,
        }

    def _face(self, key, verts, uvs=None):
        part = self.parts[key]
        face = part["bm"].faces.new(verts)
        for i, loop in enumerate(face.loops):
            loop[part["uv"]].uv = uvs[i] if uvs else (0.5, 0.5)
        return face

    def _vert(self, key, co):
        return self.parts[key]["bm"].verts.new(co)

    def transform(self, key, verts, matrix):
        bmesh.ops.transform(self.parts[key]["bm"], matrix=matrix, verts=verts)

    # --- Formes ------------------------------------------------------------------------------

    def lathe(self, key, rings, sides=12, turn=0.0, center=(0, 0), uv=False, caps=True):
        """Tube elliptique le long de z : rings = [(z, rx, ry), ...] de bas en haut. Avec uv, u fait
        le tour et v monte (pour une texture de poignée). Rend les sommets créés."""
        cx, cy = center
        cols = sides + 1 if uv else sides
        z0, z1 = rings[0][0], rings[-1][0]
        grid = []
        for z, rx, ry in rings:
            row = []
            for k in range(cols):
                a = 2 * math.pi * k / sides + turn
                row.append(self._vert(key, (cx + rx * math.cos(a), cy + ry * math.sin(a), z)))
            grid.append((row, (z - z0) / max(z1 - z0, 1e-6)))
        for (row_a, va), (row_b, vb) in zip(grid, grid[1:]):
            for k in range(sides):
                k2 = k + 1 if uv else (k + 1) % sides
                uvs = [(k / sides, va), (k2 / sides, va), (k2 / sides, vb), (k / sides, vb)] if uv else None
                self._face(key, (row_a[k], row_a[k2], row_b[k2], row_b[k]), uvs)
        if caps:
            self._face(key, list(reversed(grid[0][0][:sides])))
            self._face(key, grid[-1][0][:sides])
        return [v for row, _ in grid for v in row]

    def plate(self, key, outline, z0, z1, taper=1.0):
        """Plaque : contour 2D (x, y) dans le sens trigonométrique, extrudé de z0 à z1 ; le dessus est
        réduit de `taper` autour du centre du contour."""
        cx = sum(p[0] for p in outline) / len(outline)
        cy = sum(p[1] for p in outline) / len(outline)
        bottom = [self._vert(key, (x, y, z0)) for x, y in outline]
        top = [self._vert(key, (cx + (x - cx) * taper, cy + (y - cy) * taper, z1)) for x, y in outline]
        n = len(outline)
        for k in range(n):
            self._face(key, (bottom[k], bottom[(k + 1) % n], top[(k + 1) % n], top[k]))
        self._face(key, list(reversed(bottom)))
        self._face(key, top)
        return bottom + top

    def box(self, key, center, size, taper=1.0):
        cx, cy, cz = center
        sx, sy, sz = (s / 2 for s in size)
        outline = [(cx - sx, cy - sy), (cx + sx, cy - sy), (cx + sx, cy + sy), (cx - sx, cy + sy)]
        return self.plate(key, outline, cz - sz, cz + sz, taper)

    def slab(self, key, outline_yz, half_x, center_x=0.0):
        """Pièce plate dans le plan de la lame : contour (y, z) extrudé de ±half_x (dents, crochets)."""
        n = len(outline_yz)
        left = [self._vert(key, (center_x - half_x, y, z)) for y, z in outline_yz]
        right = [self._vert(key, (center_x + half_x, y, z)) for y, z in outline_yz]
        self._face(key, left)
        self._face(key, list(reversed(right)))
        for k in range(n):
            k2 = (k + 1) % n
            self._face(key, (left[k], right[k], right[k2], left[k2]))
        return left + right

    def spike(self, key, base, up, inward, length, radius, bend=0.0, sides=6, segs=4):
        """Croc / pointe : cône courbé vers `inward`."""
        up, inward = Vector(up).normalized(), Vector(inward).normalized()
        side = up.cross(inward).normalized()
        rings = []
        for i in range(segs):
            s = i / segs
            center = Vector(base) + up * (length * s) + inward * (bend * s * s)
            r = radius * (1 - s) ** 0.8
            rings.append(
                [
                    self._vert(
                        key,
                        center
                        + inward * (r * math.cos(2 * math.pi * k / sides))
                        + side * (r * math.sin(2 * math.pi * k / sides)),
                    )
                    for k in range(sides)
                ]
            )
        tip = self._vert(key, Vector(base) + up * length + inward * bend)
        for ring_a, ring_b in zip(rings, rings[1:]):
            for k in range(sides):
                self._face(key, (ring_a[k], ring_a[(k + 1) % sides], ring_b[(k + 1) % sides], ring_b[k]))
        for k in range(sides):
            self._face(key, (rings[-1][k], rings[-1][(k + 1) % sides], tip))
        self._face(key, list(reversed(rings[0])))

    def gem(self, key, center, size, normal, height=0.35):
        """Petit losange posé sur une face (ornement), pointe vers `normal`."""
        c, n = Vector(center), Vector(normal).normalized()
        a = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((0, 1, 0))
        b = n.cross(a).normalized()
        s = size / 2
        ring = [self._vert(key, p) for p in (c + a * s, c + b * s * 0.7, c - a * s, c - b * s * 0.7)]
        apex = self._vert(key, c + n * (size * height))
        for k in range(4):
            self._face(key, (ring[k], ring[(k + 1) % 4], apex))
        self._face(key, list(reversed(ring)))

    def blade(self, key, z0, z1, profile, section="single", ts=None, ridge=0.32, tip_uv=(0.5, 1.0)):
        """Lame : profile(t) -> (dos y, largeur, épaisseur) pour t de 0 (base) à 1 (pointe), le
        tranchant étant à dos + largeur. Le dernier anneau se referme en une pointe au milieu de sa
        largeur. section : "single" (dos plat, arête, tranchant), "double" (losange, deux
        tranchants, dos = premier tranchant), "oval" (bois). UV : u du dos (0) au tranchant (1), v le
        long de la lame."""
        if ts is None:
            ts = [i / 20 * 0.85 for i in range(21)] + [0.85 + 0.15 * i / 8 for i in range(1, 8)]
        rows = []
        for t in ts:
            ys, w, th = profile(t)
            z = z0 + t * (z1 - z0)
            if section == "single":
                pts = [(-0.4 * th, ys), (-0.5 * th, ys + ridge * w), (0, ys + w), (0.5 * th, ys + ridge * w), (0.4 * th, ys)]
                us = [0.0, ridge, 1.0, ridge, 0.0]
            elif section == "double":
                pts = [(0, ys), (-0.5 * th, ys + 0.5 * w), (0, ys + w), (0.5 * th, ys + 0.5 * w)]
                us = [0.0, 0.5, 1.0, 0.5]
            else:  # oval
                pts, us = [], []
                for k in range(10):
                    a = 2 * math.pi * k / 10 - math.pi / 2
                    y = ys + w / 2 + w / 2 * math.sin(a)
                    pts.append((0.5 * th * math.cos(a), y))
                    us.append((y - ys) / max(w, 1e-6))
            rows.append(([self._vert(key, (x, y, z)) for x, y in pts], us, t))
        ys1, w1, _ = profile(1.0)
        tip = self._vert(key, (0, ys1 + w1 / 2, z1))  # ts s'arrête avant 1 : la pointe ferme la lame
        n = len(rows[0][0])
        for (ring_a, us, ta), (ring_b, _, tb) in zip(rows, rows[1:]):
            for k in range(n):
                k2 = (k + 1) % n
                self._face(key, (ring_a[k], ring_a[k2], ring_b[k2], ring_b[k]), [(us[k], ta), (us[k2], ta), (us[k2], tb), (us[k], tb)])
        last, us, tl = rows[-1]
        for k in range(n):
            k2 = (k + 1) % n
            self._face(key, (last[k], last[k2], tip), [(us[k], tl), (us[k2], tl), tip_uv])
        self._face(key, list(reversed(rows[0][0])), [(0.05, 0.0)] * n)
        return [v for ring, _, _ in rows for v in ring] + [tip]  # pour la tourner (lame de faux)

    # --- Fin -----------------------------------------------------------------------------------

    def heap(self, key, lumps, voxel=0.035, faces=900):
        """Matière molle posée (neige) : paquets [((x, y, z), (rx, ry, rz)), ...] fondus en une seule peau."""
        bm = bmesh.new()
        for center, radii in lumps:
            made = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)["verts"]
            bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ Matrix.Diagonal((*radii, 1)), verts=made)
        mesh = bpy.data.meshes.new("_heap")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("_heap", mesh)
        bpy.context.scene.collection.objects.link(obj)
        remesh = obj.modifiers.new("Remesh", "REMESH")
        remesh.mode, remesh.voxel_size = "VOXEL", voxel
        melt = obj.modifiers.new("Melt", "SMOOTH")
        melt.factor, melt.iterations = 0.5, 4
        graph = bpy.context.evaluated_depsgraph_get()
        count = len(obj.evaluated_get(graph).to_mesh().polygons) * 2
        slim = obj.modifiers.new("Slim", "DECIMATE")
        slim.ratio = min(1, faces / count)
        graph = bpy.context.evaluated_depsgraph_get()
        skin = obj.evaluated_get(graph).to_mesh()
        verts = [self._vert(key, v.co.copy()) for v in skin.vertices]
        for poly in skin.polygons:
            self._face(key, [verts[i] for i in poly.vertices])
        bpy.data.objects.remove(obj, do_unlink=True)

    def finish(self):
        col = bpy.data.collections.get(self.id)
        if col:
            for obj in list(col.objects):
                bpy.data.objects.remove(obj, do_unlink=True)
        else:
            col = bpy.data.collections.new(self.id)
            bpy.context.scene.collection.children.link(col)
        tris = 0
        low = Vector((math.inf,) * 3)
        high = Vector((-math.inf,) * 3)
        for key, part in self.parts.items():
            bm = part["bm"]
            if not bm.verts:
                bm.free()
                continue
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            tris += sum(len(f.verts) - 2 for f in bm.faces)
            for v in bm.verts:
                low = Vector(map(min, low, v.co))
                high = Vector(map(max, high, v.co))
            name = f"{self.id}_{key}"
            mesh = bpy.data.meshes.new(name)
            bm.to_mesh(mesh)
            bm.free()
            obj = bpy.data.objects.new(name, mesh)
            col.objects.link(obj)
            mesh.materials.append(part["mat"])
            for poly in mesh.polygons:
                poly.use_smooth = True
            split = obj.modifiers.new("Split", "EDGE_SPLIT")
            split.split_angle = math.radians(part["smooth"])
            if part["bevel"]:
                bevel = obj.modifiers.new("Bevel", "BEVEL")
                bevel.width = part["bevel"]
                bevel.segments = 1
                bevel.limit_method = "ANGLE"
                tris += 0  # compté approximativement par check_model
        center = (low + high) / 2
        # Où est la prise par rapport au bas-centre que donne l'import (repère Roblox : x, y haut, z)
        grip = (-center.x, -low.z, center.y)
        return {
            "id": self.id,
            "tris": tris,
            "size": tuple(round(c, 3) for c in (high - low)),
            "grip_from_bottom_center": tuple(round(c, 4) for c in grip),
        }


def octagon(rx, ry, cut=0.3):
    """Contour octogonal (garde) : rectangle rx × ry aux coins coupés de `cut` (part du demi-côté)."""
    cx, cy = rx * cut, ry * cut
    return [
        (rx, -ry + cy), (rx, ry - cy), (rx - cx, ry), (-rx + cx, ry),
        (-rx, ry - cy), (-rx, -ry + cy), (-rx + cx, -ry), (rx - cx, -ry),
    ]  # fmt: skip


def ellipse(rx, ry, n=16, turn=0.0):
    return [(rx * math.cos(2 * math.pi * k / n + turn), ry * math.sin(2 * math.pi * k / n + turn)) for k in range(n)]


def rounded_rect(rx, ry, r, n=3):
    pts = []
    for cx, cy, a0 in ((rx - r, ry - r, 0), (-rx + r, ry - r, 90), (-rx + r, -ry + r, 180), (rx - r, -ry + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def katana_profile(w0, w1, th0, th1, sori, kissaki=0.14, base_spine=None):
    """Profil de katana : dos courbé vers −Y, largeur w0 → w1, pointe (kissaki) qui ramène le
    tranchant vers le dos."""
    base_spine = -w0 / 2 if base_spine is None else base_spine

    def profile(t):
        ys = base_spine - sori * t * t
        if t <= 1 - kissaki:
            w = w0 + (w1 - w0) * t / (1 - kissaki)
        else:
            s = (t - (1 - kissaki)) / kissaki
            w = w1 * max(0.0, 1 - s**1.7) ** 0.65
        th = th0 + (th1 - th0) * t
        if t > 1 - kissaki:
            th *= 0.4 + 0.6 * w / w1
        return ys, w, th

    return profile


def katana_ts(kissaki=0.14, body=18, tip=9):
    return [i / body * (1 - kissaki) for i in range(body + 1)] + [
        (1 - kissaki) + kissaki * i / tip for i in range(1, tip)
    ]


__all__ = ["Blade", "Matrix", "Vector", "color", "mix", "ramp", "where", "smooth", "octagon", "ellipse"]
