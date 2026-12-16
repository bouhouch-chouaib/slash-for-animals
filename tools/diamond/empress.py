"""L'Impératrice de Diamant (doc 07 §C1, mutation Diamant) et ses diamants, pour le Blender de Ropilot.

    import sys; sys.path.insert(0, ".../tools/diamond"); import empress; print(empress.build())

Personnage original : porcelaine et cristal, longues mèches de glace, collerette et diadème d'éclats, robe faite de
pétales de diamant ; elle n'a pas d'arme. 9 studs de haut, pieds à l'origine, regard vers +Y (−Z dans Roblox), sa main
droite vers +X. Une pièce = un objet rigide = une MeshPart ; `JOINTS` donne l'articulation de chacune (parent, point),
recopiée dans Config/Diamond.Rig. Les images viennent de paint.py (dossier out/).
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
NAME = "DiamondEmpress"
GEMS = "DiamondGems"

PETALS = 11
JOINTS = {}


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def material(key, image=None, color="#FFFFFF"):
    name = f"Diamond_{key}"
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.4
    for node in [n for n in nodes if n.type == "TEX_IMAGE"]:
        nodes.remove(node)
    if image:
        path = os.path.join(OUT, f"diamond_{image}.png")
        img = bpy.data.images.get(f"diamond_{image}")
        if img:
            img.filepath = path
            img.reload()
        else:
            img = bpy.data.images.load(path)
            img.name = f"diamond_{image}"
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = img
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        h = color.lstrip("#")
        rgba = (*(lin(int(h[i : i + 2], 16) / 255) for i in (0, 2, 4)), 1)
        bsdf.inputs["Base Color"].default_value = rgba
        mat.diffuse_color = rgba
    return mat


class Piece:
    """Un objet en construction."""

    def __init__(self, key, mat, smooth=30):
        self.key, self.mat, self.smooth = key, mat, smooth
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def v(self, co):
        return self.bm.verts.new(co)

    def f(self, verts, uvs=None):
        try:
            face = self.bm.faces.new(verts)
        except ValueError:
            return
        for i, loop in enumerate(face.loops):
            loop[self.uv].uv = uvs[i] if uvs else (0.5, 0.5)

    def rings(self, grid, close=True, caps=(True, True), vs=None):
        """Anneaux de points ; u fait le tour, v descend de 1 (premier anneau) à 0."""
        n = len(grid[0])
        rows = [[self.v(p) for p in ring] for ring in grid]
        last = len(rows) - 1
        for i in range(last):
            va = vs[i] if vs else 1 - i / last
            vb = vs[i + 1] if vs else 1 - (i + 1) / last
            for k in range(n if close else n - 1):
                k2 = (k + 1) % n
                self.f((rows[i][k], rows[i][k2], rows[i + 1][k2], rows[i + 1][k]), [(k / n, va), ((k + 1) / n, va), ((k + 1) / n, vb), (k / n, vb)])
        if close and caps[0]:
            self.f(rows[0])
        if close and caps[1]:
            self.f(list(reversed(rows[-1])))
        return rows

    def tube(self, path, radii, sides=10, squash=1.0):
        """Tube le long d'un chemin ; radii en chaque point, aplati de `squash` selon Y."""
        grid = []
        for i, p in enumerate(path):
            p = Vector(p)
            a, b = Vector(path[max(i - 1, 0)]), Vector(path[min(i + 1, len(path) - 1)])
            way = (b - a).normalized()
            side = way.cross(Vector((0, 1, 0)))
            side = side.normalized() if side.length > 0.05 else Vector((1, 0, 0))
            over = side.cross(way).normalized()
            r = radii[i]
            grid.append([p + side * (math.cos(t) * r) + over * (math.sin(t) * r * squash) for t in (k / sides * math.tau for k in range(sides))])
        return self.rings(grid)

    def lock(self, path, widths, thick, face):
        """Mèche, pétale : bande effilée le long d'un chemin, en losange aplati ; `face` : vers où elle est tournée."""
        rows, last = [], len(path) - 1
        for i, p in enumerate(path):
            p = Vector(p)
            a, b = Vector(path[max(i - 1, 0)]), Vector(path[min(i + 1, last)])
            way = (b - a).normalized()
            out = Vector(face(i / last) if callable(face) else face)
            out = (out - way * out.dot(way)).normalized()
            side = way.cross(out)
            w = widths[i] / 2
            t = thick * (0.35 + 0.65 * min(1, 2 * widths[i] / max(widths)))
            if i == last or w < 0.004:
                rows.append([self.v(p)])
                break
            rows.append([self.v(p - side * w), self.v(p + out * t), self.v(p + side * w), self.v(p - out * t * 0.5)])
        us = (0.0, 0.5, 1.0, 0.5, 0.0)
        for i in range(len(rows) - 1):
            va, vb = 1 - i / last, 1 - (i + 1) / last
            for k in range(4):
                k2 = (k + 1) % 4
                ua, ub = us[k], us[k + 1]
                if len(rows[i + 1]) == 1:
                    self.f((rows[i][k], rows[i][k2], rows[i + 1][0]), [(ua, va), (ub, va), (0.5, vb)])
                else:
                    self.f((rows[i][k], rows[i][k2], rows[i + 1][k2], rows[i + 1][k]), [(ua, va), (ub, va), (ub, vb), (ua, vb)])
        self.f(list(reversed(rows[0])), [(0.5, 1)] * 4)

    def crystal(self, base, way, long, radius, sides=6, belly=0.28, turn=0.0):
        """Aiguille de cristal : pointue au bout, plus large au ventre, coupée en bas. Chaque face a sa couleur."""
        way = Vector(way).normalized()
        a = way.cross(Vector((0, 0, 1)))
        a = a.normalized() if a.length > 0.05 else Vector((1, 0, 0))
        b = way.cross(a)
        base = Vector(base)

        def ring(s, r):
            return [base + way * (long * s) + (a * math.cos(t) + b * math.sin(t)) * r for t in (k / sides * math.tau + turn for k in range(sides))]

        low, mid = [self.v(p) for p in ring(0, radius * 0.55)], [self.v(p) for p in ring(belly, radius)]
        tip = self.v(base + way * long)
        for k in range(sides):
            k2 = (k + 1) % sides
            # un coin différent de l'image par face : elles ne se confondent jamais
            u, w = (k * 0.37 + radius * 3) % 0.8, (k * 0.61 + long) % 0.5
            self.f((low[k], low[k2], mid[k2], mid[k]), [(u, w), (u + 0.1, w), (u + 0.1, w + 0.1), (u, w + 0.1)])
            self.f((mid[k], mid[k2], tip), [(u, w + 0.2), (u + 0.12, w + 0.2), (u + 0.06, w + 0.45)])
        self.f(list(reversed(low)))

    def finish(self, col, origin=(0, 0, 0)):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        origin = Vector(origin)
        bmesh.ops.translate(self.bm, verts=self.bm.verts, vec=-origin)
        mesh = bpy.data.meshes.new(self.key)
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(self.mat)
        for poly in mesh.polygons:
            poly.use_smooth = True
        obj = bpy.data.objects.new(self.key, mesh)
        obj.location = origin
        split = obj.modifiers.new("Split", "EDGE_SPLIT")
        split.split_angle = math.radians(self.smooth)
        col.objects.link(obj)
        return obj


def collection(name):
    col = bpy.data.collections.get(name)
    if col:
        for obj in list(col.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
    else:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


def bez(points, n):
    """Courbe lisse par les points (Catmull-Rom), n + 1 échantillons réguliers en paramètre."""
    p = [Vector(x) for x in points]
    p = [p[0] * 2 - p[1], *p, p[-1] * 2 - p[-2]]
    out, spans = [], len(p) - 3
    for k in range(n + 1):
        s = k / n * spans
        i = min(int(s), spans - 1)
        t = s - i
        a, b, c, d = p[i : i + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t**3))
    return out


# --- Tête ---------------------------------------------------------------------------------------

CHIN, TALL = 7.28, 1.62  # bas du menton, hauteur de la tête
HALF = 0.64


def head_shape(s, a, grow=0.0):
    """Point de la tête : s de 0 (menton) à 1 (sommet), a autour (0 : +X, 90° : devant)."""
    wide = [(0, 0.0), (0.035, 0.15), (0.1, 0.27), (0.22, 0.43), (0.36, 0.55), (0.52, 0.62), (0.66, 0.64), (0.8, 0.57), (0.92, 0.36), (1, 0.0)]
    front = [(0, 0.28), (0.035, 0.42), (0.1, 0.49), (0.22, 0.53), (0.36, 0.555), (0.52, 0.57), (0.66, 0.58), (0.8, 0.52), (0.92, 0.33), (1, 0.0)]
    back = [(0, -0.28), (0.035, -0.18), (0.1, 0.0), (0.22, 0.28), (0.36, 0.5), (0.52, 0.64), (0.66, 0.68), (0.8, 0.6), (0.92, 0.38), (1, 0.0)]

    def at(table):
        for (x0, y0), (x1, y1) in zip(table, table[1:]):
            if s <= x1:
                t = (s - x0) / (x1 - x0)
                t = t * t * (3 - 2 * t) * 0.35 + t * 0.65
                return y0 + (y1 - y0) * t
        return table[-1][1]

    c, d = math.cos(a), math.sin(a)
    w, f, b = at(wide), at(front), at(back)
    # visage un peu plat
    x = w * math.copysign(abs(c) ** 0.92, c)
    y = f * abs(d) ** 0.82 if d > 0 else -b * abs(d)
    nose = 0.05 * math.exp(-((x / 0.05) ** 2)) * math.exp(-(((s - 0.3) / 0.05) ** 2)) if d > 0 else 0
    return Vector((x * (1 + grow), (y + nose) * (1 + grow), CHIN + s * TALL + grow * 0.35 * (s - 0.3)))


def head(col, key, image):
    p = Piece(key, material(key, image), 80)
    rows, cols = 22, 32
    grid = []
    for i in range(1, rows):
        s = i / rows
        grid.append([p.v(head_shape(s, k / cols * math.tau)) for k in range(cols)])

    def uv(v):
        # vue de face : sa droite (+X) est à gauche de l'image
        return (0.5 - v.co.x / TALL, (v.co.z - CHIN) / TALL) if v.co.y > -0.12 else (0.5, 0.02)

    low, top = p.v((0, 0.2, CHIN)), p.v((0, 0, CHIN + TALL))
    for a, b in zip(grid, grid[1:]):
        for k in range(cols):
            q = (a[k], a[(k + 1) % cols], b[(k + 1) % cols], b[k])
            p.f(q, [uv(v) for v in q])
    for k in range(cols):
        q = (low, grid[0][(k + 1) % cols], grid[0][k])
        p.f(q, [uv(v) for v in q])
        q = (top, grid[-1][k], grid[-1][(k + 1) % cols])
        p.f(q, [uv(v) for v in q])
    return p.finish(col)


def on_head(s, deg, grow):
    return head_shape(s, math.radians(deg), grow)


def hair(col):
    mat = material("Hair", "hair")
    p = Piece("Hair", mat, 50)
    # Calotte : elle s'arrête au front, descend sur la nuque
    cols, rows = 30, 9
    grid = []
    for i in range(rows + 1):
        ring = []
        for k in range(cols):
            a = k / cols * math.tau
            edge = 0.7 if math.sin(a) > 0.25 else (0.3 + (0.7 - 0.3) * max(0, (math.sin(a) + 0.35) / 0.6) if math.sin(a) > -0.35 else 0.14)
            s = 0.995 + (edge - 0.995) * (i / rows)
            ring.append(head_shape(s, a, 0.13 - 0.04 * (i / rows)))
        grid.append(ring)
    p.rings(grid, vs=[1 - 0.35 * i / rows for i in range(rows + 1)])
    # Frange : la raie au milieu, deux rideaux qui s'écartent en encadrant le visage
    for side in (1, -1):
        sweep = [
            (0.02, 0.10, 0.34, [(0.96, 90), (0.86, 78), (0.73, 64), (0.6, 47), (0.47, 30)]),
            (0.05, 0.13, 0.36, [(0.95, 84), (0.84, 66), (0.68, 45), (0.5, 24), (0.3, 8)]),
            (0.08, 0.15, 0.36, [(0.93, 70), (0.8, 46), (0.6, 20), (0.38, 2), (0.14, -8)]),
            (0.0, 0.09, 0.22, [(0.97, 92), (0.9, 86), (0.8, 79), (0.7, 70), (0.6, 60)]),
        ]
        for _, grow, wide, places in sweep:
            path = []
            for s, deg in places:
                path.append(on_head(s, deg if side > 0 else 180 - deg, grow + 0.05))
            path = bez(path, 9)
            widths = [wide * (0.55 + 0.45 * math.sin(math.pi * min(1, k / 9 * 1.15 + 0.15))) * (1 - (k / 9) ** 3) for k in range(10)]
            p.lock(path, widths, 0.06, lambda s, pa=path: (pa[min(int(s * 9), 9)] - Vector((0, -0.1, CHIN + 0.8))))
    obj = p.finish(col)
    JOINTS["Hair"] = ("Head", (0, 0, CHIN + 0.2))

    # Deux longues mèches devant les épaules
    for side, key in ((1, "SideR"), (-1, "SideL")):
        q = Piece(key, mat, 50)
        for off, wide, long in ((0, 0.3, 3.3), (0.1, 0.2, 2.5)):
            path = bez([(side * 0.36, 0.16 + off * 0.5, 8.83), (side * (0.67 + off), 0.17 + off, 8.3), (side * (0.77 + off), 0.2, 7.5), (side * (0.74 + off), 0.42, 6.7), (side * (0.66 + off * 2), 0.6, 8.2 - long * 0.75), (side * (0.78 + off), 0.62, 8.2 - long)], 12)
            widths = [wide * min(1, 0.25 + k / 2.6) * (0.65 + 0.45 * math.sin(math.pi * k / 12 + 0.3)) * (1 - (k / 12) ** 4) for k in range(13)]
            q.lock(path, widths, 0.07, (side * 0.5, 1, 0))
        q.finish(col)
        JOINTS[key] = ("Head", (side * 0.64, 0.12, 8.15))

    # Le grand rideau de dos, en sept mèches jusqu'aux mollets
    for k in range(7):
        t = k / 6 * 2 - 1
        key = f"Back{k + 1}"
        q = Piece(key, mat, 50)
        for off, wide in ((0, 0.52), (0.5, 0.3)):
            u = t * 1.0 + off * 0.2
            x = u * 0.58
            y = -0.62 - 0.12 * (1 - u * u) + off * 0.12
            long = 5.9 - 0.9 * abs(t) - off * 1.4
            flare = 1 + 0.75
            wave = 0.16 * math.sin(k * 2.1)
            path = bez([(x * 0.5, y + 0.42, 8.93), (x * 1.0, y - 0.06, 8.42), (x * 1.12, y - 0.1, 7.7), (x * 1.14, y - 0.14, 6.6), (x * 1.3 + wave, y - 0.28, 5.1), (x * 1.5 - wave, y - 0.6, 8.35 - long * 0.8), (x * flare, y - 1.05, 8.35 - long)], 14)
            widths = [wide * min(1, 0.3 + j / 3) * (0.75 + 0.45 * math.sin(math.pi * j / 14)) * (1 - (j / 14) ** 5) for j in range(15)]
            q.lock(path, widths, 0.09, (t * 0.7, -1, 0))
        q.finish(col)
        JOINTS[key] = ("Head", (t * 0.52, -0.5, 8.3))
    return obj


def crown(col):
    """Diadème : neuf éclats en éventail ; un diamant au front."""
    p = Piece("Crown", material("Gem", "gem"), 5)
    for k in range(9):
        t = (k - 4) / 4
        a = math.radians(90 - t * 74)
        base = head_shape(0.82 + 0.03 * abs(t), a, 0.2)
        long = 0.3 + 0.62 * (1 - abs(t)) ** 1.1 + (0.16 if k % 2 == 0 else 0)
        way = Vector((math.cos(a) * 0.62, math.sin(a) * 0.28, 1))
        p.crystal(base, way, long, 0.075 + 0.045 * (1 - abs(t)))
    p.crystal(head_shape(0.82, math.pi / 2, 0.2) + Vector((0, 0.05, 0.1)), (0, 0.12, -1), 0.36, 0.085, sides=4, belly=0.4)
    p.finish(col)
    JOINTS["Crown"] = ("Head", (0, 0, CHIN + 0.2))


def torso(col):
    p = Piece("Torso", material("Cloth", "cloth"), 60)
    shape = [
        (7.06, 0.21, 0.2, 0.0), (6.96, 0.3, 0.25, -0.02), (6.84, 0.56, 0.32, -0.03), (6.68, 0.72, 0.38, -0.01), (6.42, 0.68, 0.46, 0.05),
        (6.12, 0.6, 0.46, 0.06), (5.8, 0.49, 0.36, 0.02), (5.45, 0.41, 0.31, 0.0), (5.15, 0.44, 0.34, 0.0), (4.85, 0.58, 0.44, -0.02), (4.5, 0.7, 0.54, -0.04),
    ]
    sides = 20
    p.rings([[(x * math.cos(a), y0 + y * math.sin(a), z) for a in (k / sides * math.tau for k in range(sides))] for z, x, y, y0 in shape])
    p.finish(col)
    JOINTS["Torso"] = ("Root", (0, 0, 4.8))

    n = Piece("Neck", material("Skin", None, "#F8EBF3"), 80)
    n.tube([(0, 0.0, 6.9), (0, 0.0, 7.2), (0, 0.02, 7.55)], [0.21, 0.185, 0.2], 14)
    n.finish(col)
    JOINTS["Neck"] = ("Torso", (0, 0, 6.95))

    # Collerette : un éventail d'éclats derrière la nuque ; ceinture et broche
    g = Piece("Collar", material("Gem", "gem"), 5)
    for k in range(13):
        t = (k - 6) / 6
        a = math.radians(-90 + t * 112)
        base = Vector((math.cos(a) * 0.44, math.sin(a) * 0.3, 6.86))
        long = 0.75 + 0.85 * (1 - abs(t) ** 1.4) + (0.2 if k % 2 == 0 else 0)
        g.crystal(base, (math.cos(a) * 1.05, math.sin(a) * 0.8 - 0.1, 0.95), long, 0.12)
    g.crystal((0, 0.36, 6.7), (0, 0.25, -1), 0.5, 0.13, sides=4, belly=0.35)
    for k in range(7):
        t = (k - 3) / 3
        g.crystal((t * 0.4, 0.34 - 0.16 * t * t, 5.28), (t * 0.5, 0.28, -1), 0.95 - 0.5 * abs(t), 0.11, sides=4, belly=0.22)
    g.finish(col)
    JOINTS["Collar"] = ("Torso", (0, 0, 6.6))


def arms(col):
    cloth_, skin_, gem_ = material("Cloth", "cloth"), material("Skin", None, "#F8EBF3"), material("Gem", "gem")
    for side, s in ((1, "R"), (-1, "L")):
        sh, el, wr = Vector((side * 0.76, -0.01, 6.66)), Vector((side * 1.08, -0.05, 5.5)), Vector((side * 1.24, 0.1, 4.42))
        u = Piece(f"Upper{s}", cloth_, 60)
        u.tube([sh + Vector((-side * 0.1, 0, 0.06)), sh, sh.lerp(el, 0.35), sh.lerp(el, 0.75), el], [0.1, 0.2, 0.185, 0.15, 0.14], 12)
        u.finish(col)
        JOINTS[f"Upper{s}"] = ("Torso", tuple(sh))
        g = Piece(f"Shoulder{s}", gem_, 5)
        for k, (a, long) in enumerate(((20, 0.95), (48, 0.75), (-8, 0.7), (78, 0.5))):
            r = math.radians(a)
            g.crystal(sh + Vector((side * 0.05, (k % 2 - 0.5) * 0.2, 0.02)), (side * math.cos(r), (k % 2 - 0.5) * 0.5 - 0.1, math.sin(r)), long, 0.15)
        g.finish(col)
        JOINTS[f"Shoulder{s}"] = (f"Upper{s}", tuple(sh))
        f = Piece(f"Fore{s}", cloth_, 60)
        f.tube([el + (el - wr).normalized() * 0.06, el.lerp(wr, 0.3), el.lerp(wr, 0.8), wr], [0.13, 0.145, 0.115, 0.1], 12)
        f.finish(col)
        JOINTS[f"Fore{s}"] = (f"Upper{s}", tuple(el))
        # Manche : deux longs pans qui tombent du coude
        v = Piece(f"Sleeve{s}", material("Petal", "petal"), 40)
        for j, (dx, wide, long) in enumerate(((0.0, 0.85, 3.1), (0.14, 0.6, 2.3))):
            top = el.lerp(wr, 0.1 + 0.4 * j)
            path = bez([top, top + Vector((side * 0.12, -0.3, -long * 0.25)), top + Vector((side * (0.26 + dx), -0.48, -long * 0.6)), top + Vector((side * (0.5 + dx), -0.8, -long))], 10)
            v.lock(path, [wide * (0.35 + 0.65 * math.sin(math.pi * min(1, i / 10 * 0.95 + 0.12))) * (1 - (i / 10) ** 5) for i in range(11)], 0.06, (side, 0.35, 0.1))
        v.finish(col)
        JOINTS[f"Sleeve{s}"] = (f"Fore{s}", tuple(el.lerp(wr, 0.2)))
        way = (wr - el).normalized()
        for pose in ("Open", "Point", "Fist") if s == "R" else ("Open",):
            hand(col, f"Hand{s}{pose}", skin_, wr, way, side, pose)
            JOINTS[f"Hand{s}{pose}"] = (f"Fore{s}", tuple(wr))


def hand(col, key, mat, wrist, way, side, pose):
    """Main fine : paume, quatre doigts, un pouce. La paume regarde la cuisse."""
    p = Piece(key, mat, 60)
    out = Vector((side, 0, 0))
    out = (out - way * out.dot(way)).normalized()  # dos de la main
    front = way.cross(out) * -side
    if front.y < 0:
        front = -front
    at = lambda l, f, o: wrist + way * l + front * f + out * o
    grid = []
    for l, f, o in ((0, 0.095, 0.075), (0.12, 0.12, 0.07), (0.3, 0.155, 0.065), (0.4, 0.15, 0.055)):
        grid.append([at(l, math.cos(a) * f, math.sin(a) * o) for a in (k / 10 * math.tau for k in range(10))])
    p.rings(grid)
    for i in range(4):
        f = 0.115 - i * 0.076
        long = (0.4, 0.45, 0.41, 0.31)[i]
        curl = {"Open": 0.25 + 0.14 * i, "Point": 0.06 if i == 0 else 2.3, "Fist": 2.5}[pose]
        if pose == "Point" and i == 0:
            long = 0.5
        pos, ang, path = at(0.38, f, 0), 0.0, []
        path.append(pos)
        for _ in range(3):
            ang += curl / 3 * (1.3 if curl > 1 else 1)
            pos = pos + (way * math.cos(ang) - out * math.sin(ang)) * (long / 3)
            path.append(pos)
        p.tube(path, [0.042, 0.041, 0.036, 0.018], 6)
    closed = pose != "Open"
    thumb = [at(0.08, 0.1, -0.02), at(0.2, 0.2, -0.05), at(0.32, 0.15 if closed else 0.25, -0.13 if closed else -0.08), at(0.4, 0.04 if closed else 0.27, -0.16 if closed else -0.1)]
    p.tube(thumb, [0.05, 0.048, 0.04, 0.02], 6)
    p.finish(col)


def legs(col):
    mat = material("Skin", None, "#F8EBF3")
    for side, s in ((1, "R"), (-1, "L")):
        p = Piece(f"Leg{s}", mat, 60)
        p.tube([(side * 0.27, 0, 4.7), (side * 0.27, 0.05, 3.6), (side * 0.22, 0.04, 2.5), (side * 0.2, -0.06, 1.7), (side * 0.17, -0.06, 0.72)], [0.3, 0.27, 0.19, 0.19, 0.1], 12)
        p.finish(col)
        JOINTS[f"Leg{s}"] = ("Torso", (side * 0.27, 0, 4.6))
        # Chaussons de verre, sur la pointe
        b = Piece(f"Boot{s}", material("Gem", "gem"), 5)
        b.tube([(side * 0.17, -0.07, 1.5), (side * 0.17, -0.07, 0.75), (side * 0.17, 0.02, 0.42), (side * 0.17, 0.2, 0.06), (side * 0.17, 0.26, 0)], [0.17, 0.135, 0.15, 0.1, 0.03], 6)
        b.crystal((side * 0.17, -0.12, 0.6), (0, -0.16, -1), 0.6, 0.05, sides=4)
        b.finish(col)
        JOINTS[f"Boot{s}"] = (f"Leg{s}", (side * 0.17, -0.06, 0.75))


def skirt(col):
    under = Piece("Under", material("Cloth", "cloth"), 60)
    sides = 22
    shape = [(5.0, 0.47, 0.37), (4.5, 0.74, 0.6), (3.4, 0.95, 0.82), (2.3, 1.15, 1.02), (1.35, 1.3, 1.2)]
    under.rings([[(x * math.cos(a), y * math.sin(a) - 0.06, z) for a in (k / sides * math.tau for k in range(sides))] for z, x, y in shape], caps=(True, True))
    under.finish(col)
    JOINTS["Under"] = ("Torso", (0, 0, 4.9))

    # Pétales : le même objet, tourné autour de la taille. Le premier rang s'ouvre devant ; derrière, il fait traîne
    mat = material("Petal", "petal")
    mesh = None
    for row, (count, long, wide, lean, top) in enumerate(((PETALS, 4.75, 1.25, 0, 5.12), (PETALS - 2, 2.7, 1.0, 14, 5.2))):
        for k in range(count):
            turn = (k + 0.5) / count * 360 if row == 0 else (k + 1) / count * 360
            back = 0.5 + 0.5 * math.cos(math.radians(turn - 180))
            key = f"Petal{k + 1}" if row == 0 else f"Veil{k + 1}"
            if mesh is None:
                q = Piece(key, mat, 40)
                path = bez([(0, 0, 0), (0, 0.4, -0.55), (0, 0.72, -1.7), (0, 0.95, -3.1), (0, 1.5, -4.4), (0, 2.1, -4.95)], 12)
                widths = [1.0 * (0.36 + 0.78 * math.sin(math.pi * (i / 12) ** 0.9 * 0.86)) * (1 - max(0, (i / 12 - 0.72) / 0.28) ** 1.8) for i in range(13)]
                q.lock(path, widths, 0.1, (0, 1, 0.25))
                obj = q.finish(col)
                mesh = obj.data
            else:
                obj = bpy.data.objects.new(key, mesh)
                split = obj.modifiers.new("Split", "EDGE_SPLIT")
                split.split_angle = math.radians(40)
                col.objects.link(obj)
            a = math.radians(turn)
            size = long / 4.95 * (1 + 0.2 * back if row == 0 else 1)
            base = Vector((math.sin(a) * 0.38, math.cos(a) * 0.29, top))
            obj.matrix_world = Matrix.Translation(base) @ Matrix.Rotation(-a, 4, "Z") @ Matrix.Rotation(math.radians(lean + (6 * back if row == 0 else 0)), 4, "X") @ Matrix.Diagonal((wide, size, size, 1))
            JOINTS[key] = ("Torso", tuple(round(c, 3) for c in base))


def gems():
    """Les diamants du jeu : débris, couronnes au sol, éclats qui tournent."""
    col = collection(GEMS)
    mat = material("Gem", "gem")
    s = Piece("Shard", mat, 5)  # aiguille : longue de 1 le long de +Z, base à l'origine
    s.crystal((0, 0, 0), (0, 0, 1), 1, 0.16, belly=0.3)
    s.finish(col)
    c = Piece("Splinter", mat, 5)  # éclat à deux pointes, hauteur 1, centré
    rows = [c.v((math.cos(a) * 0.24, math.sin(a) * 0.17, 0.08 * (-1) ** k)) for k, a in ((k, k / 5 * math.tau) for k in range(5))]
    up, down = c.v((0.03, 0, 0.5)), c.v((-0.05, 0.02, -0.5))
    for k in range(5):
        u = k * 0.17
        c.f((rows[k], rows[(k + 1) % 5], up), [(u, 0.1), (u + 0.12, 0.1), (u + 0.06, 0.4)])
        c.f((rows[(k + 1) % 5], rows[k], down), [(u, 0.5), (u + 0.12, 0.5), (u + 0.06, 0.9)])
    c.finish(col)
    b = Piece("Brilliant", mat, 5)  # taille brillant, diamètre 1, pointe en bas, centrée sur la ceinture
    n = 8
    ring = lambda r, z, off: [b.v((math.cos((k + off) / n * math.tau) * r, math.sin((k + off) / n * math.tau) * r, z)) for k in range(n)]
    table, crown_, girdle, low = ring(0.27, 0.17, 0.5), ring(0.4, 0.1, 0), ring(0.5, 0.0, 0.5), b.v((0, 0, -0.43))
    for k in range(n):
        k2, u = (k + 1) % n, (k * 0.29) % 0.85
        w = (k * 0.43) % 0.7
        tri = [(u, w), (u + 0.1, w), (u + 0.05, w + 0.12)]
        b.f((crown_[k], table[k], table[k - 1]), tri)
        b.f((crown_[k], crown_[k2], table[k]), [(x, (y + 0.3) % 0.85) for x, y in tri])
        b.f((crown_[k], girdle[k], crown_[k2]), [((x + 0.4) % 0.85, y) for x, y in tri])
        b.f((crown_[k2], girdle[k], girdle[k2]), [((x + 0.2) % 0.85, (y + 0.5) % 0.85) for x, y in tri])
        b.f((girdle[k], low, girdle[k2]), [((x + 0.6) % 0.85, (y + 0.15) % 0.8) for x, y in tri])
    b.f(table, [(0.5 + 0.02 * math.cos(k), 0.1 + 0.02 * math.sin(k)) for k in range(n)])
    b.finish(col)
    for i, obj in enumerate(col.objects):
        obj.location.x = 12 + i * 2
    return col


def build():
    JOINTS.clear()
    col = collection(NAME)
    head(col, "HeadOpen", "face_open")
    head(col, "HeadClosed", "face_closed")
    JOINTS["Head"] = ("Torso", (0, -0.02, 7.3))
    hair(col)
    crown(col)
    torso(col)
    arms(col)
    legs(col)
    skirt(col)
    gems()
    graph = bpy.context.evaluated_depsgraph_get()
    tris = sum(sum(len(p.vertices) - 2 for p in o.evaluated_get(graph).to_mesh().polygons) for o in col.objects)
    return {"objects": len(col.objects), "tris": tris}


def show(pose="Open", eyes="Open"):
    """Ne montre qu'un visage et qu'une main droite."""
    for obj in bpy.data.collections[NAME].objects:
        if obj.name.startswith("Head"):
            obj.hide_viewport = obj.hide_render = obj.name != f"Head{eyes}"
        if obj.name.startswith("HandR"):
            obj.hide_viewport = obj.hide_render = obj.name != f"HandR{pose}"
