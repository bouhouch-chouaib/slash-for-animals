# Sculpture low-poly lisse (personnages d'event) : pas de cubes ni de tenons. Dans le Blender de Ropilot.
# Trois familles de formes : `sculpt` (volumes fondus par champ de distance, puis réduits en facettes : visage, corps,
# mains), `strand` (section qui suit une courbe : mèches, manches, griffes, câbles), `lathe` / `cut` / `sheet` (laiton
# tourné, découpes biseautées, tissu). `XF` déplace tout ce qui est créé ensuite (la tête se modélise à l'origine).
import math
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

XF = [Matrix.Identity(4)]
COL = [None]
MATS = {}
PAL = {}  # nom → (couleur, ombre, lumineux), pour la texture commune de l'export
LOW = [False]  # version du jeu : moins de facettes, sans les détails de quelques pixels
TINY = ("Body_min", "Floor_stud", "Sword_tick", "Head_cabBolt", "Floor_inlay", "Core_screw", "Head_knurl", "Staff_tick")
_few = lambda n, f, lo: n if not LOW[0] else max(min(n, lo), round(n * f))
_rnd = random.Random(7)


def begin(name):
    old = bpy.data.collections.get(name)
    if old:
        for o in list(old.all_objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(old)
    COL[0] = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(COL[0])
    MATS.clear()


def mat(name, color, rough=0.6, metal=0.0, emit=0.0, shade=None):
    PAL[name] = (color, shade, emit)
    # Couleur + teinte par facette (attribut « tint ») + creux assombris vers une couleur, pas vers le noir
    m = bpy.data.materials.new("S_" + name)
    m.use_nodes = True
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    lin = lambda h: tuple((int(h[k : k + 2], 16) / 255) ** 2.2 for k in (1, 3, 5)) + (1,)  # noqa: E731
    p.inputs["Roughness"].default_value, p.inputs["Metallic"].default_value = rough, metal
    if emit:
        p.inputs["Base Color"].default_value = (0, 0, 0, 1)
        p.inputs["Emission Color"].default_value = lin(color)
        p.inputs["Emission Strength"].default_value = emit
    else:
        at, ao, mx, mul = (nt.nodes.new(t) for t in ("ShaderNodeAttribute", "ShaderNodeAmbientOcclusion", "ShaderNodeMix", "ShaderNodeMix"))
        at.attribute_name = "tint"
        ao.inputs["Distance"].default_value = 1.2
        mx.data_type = mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        a = [i for i in mx.inputs if i.type == "RGBA"]
        b = [i for i in mul.inputs if i.type == "RGBA"]
        c = lin(color)
        a[0].default_value = lin(shade) if shade else (c[0] * 0.32, c[1] * 0.3, c[2] * 0.5, 1)
        a[1].default_value = c
        nt.links.new(ao.outputs["AO"], mx.inputs[0])
        mul.inputs[0].default_value = 1
        nt.links.new(next(o for o in mx.outputs if o.type == "RGBA"), b[0])
        nt.links.new(at.outputs["Color"], b[1])
        nt.links.new(next(o for o in mul.outputs if o.type == "RGBA"), p.inputs["Base Color"])
    MATS[name] = m
    return m


def put(name, verts, faces, mats, angle=30, bevel=0, solid=0, tris=None, sym=False, index=None, tint=0.05, seg=1):
    if LOW[0]:
        if name.startswith(TINY):
            return None
        bevel = bevel if bevel >= 0.1 else 0
        tris = tris and int(tris * (0.72 if name == "Head_skin" else 0.55))
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(map(int, f)) for f in faces])
    mats = [mats] if isinstance(mats, str) else mats
    for k in mats:
        me.materials.append(MATS[k])
    if index is not None:
        me.polygons.foreach_set("material_index", np.asarray(index, dtype=np.int32))
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(me)
    b.free()
    o = bpy.data.objects.new(name, me)
    COL[0].objects.link(o)
    if tris and len(me.polygons):
        me.calc_loop_triangles()
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = min(1, tris / len(me.loop_triangles))
        if sym:
            d.use_symmetry, d.symmetry_axis = True, "X"
    if solid:
        s = o.modifiers.new("s", "SOLIDIFY")
        s.thickness, s.offset, s.use_even_offset, s.thickness_clamp = solid, -1, name != "Coat", 1.0
        if len(mats) > 1:
            s.material_offset, s.material_offset_rim = 1, 0
    if bevel:
        v = o.modifiers.new("b", "BEVEL")
        v.width, v.segments, v.limit_method, v.angle_limit = bevel, seg, "ANGLE", math.radians(35)
        v.harden_normals = False
    if o.modifiers:
        bpy.context.view_layer.update()
        new = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        o.modifiers.clear()
        o.data = new
        me = new
    me.transform(XF[-1])
    if XF[-1].determinant() < 0:
        me.flip_normals()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(angle))
    # Teinte : dessus plus clair, dessous plus sombre, un soupçon de hasard par facette
    a = me.color_attributes.new("tint", "FLOAT_COLOR", "CORNER")
    for f in me.polygons:
        g = 1 + 0.13 * f.normal.z + _rnd.uniform(-tint, tint)
        for i in f.loop_indices:
            a.data[i].color = (g, g, g * (1.03 - 0.03 * f.normal.z), 1)
    return o


# ── Courbes et sections ─────────────────────────────────────────────────────────────────────────────────────


def curve(pts, n):
    # Catmull-Rom à travers tous les points
    p = [np.array(q, float) for q in pts]
    p = [2 * p[0] - p[1], *p, 2 * p[-1] - p[-2]]
    out = []
    for i in range(n):
        t = i / (n - 1) * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        t -= k
        a, b, c, d = p[k : k + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t**3))
    return np.array(out)


def along(vals, n):
    v = np.array(vals, float)
    return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v)


def frames(P, up):
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1)[:, None]
    u = np.array(up, float)
    X = []
    for t in T:
        x = u - t * u.dot(t)
        if np.linalg.norm(x) < 1e-3:
            x = np.cross(t, (0.3, 1, 0.2))
        x /= np.linalg.norm(x)
        X.append(x)
        u = x
    X = np.array(X)
    return T, X, np.cross(T, X)


def section(n, power=2.0, turn=0.0):
    a = np.linspace(0, 2 * math.pi, n, endpoint=False) + turn
    c, s = np.cos(a), np.sin(a)
    return np.sign(c) * abs(c) ** (2 / power), np.sign(s) * abs(s) ** (2 / power)


def rings(R, close=True):
    # Peau entre des anneaux de même nombre de points
    k, n = len(R), len(R[0])
    V = np.concatenate(R)
    F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(k - 1) for j in range(n)]
    if close:
        F += [tuple(range(n)), tuple((k - 1) * n + j for j in range(n))]
    return V, F


def strand(name, pts, wide, thick, m, n=6, k=10, power=2.0, up=(0, 0, 1), turn=0.0, twist=0.0, **kw):
    # Section elliptique le long d'une courbe ; `wide` suit l'axe « up », `thick` l'autre
    if k > 5:
        k = _few(k, 0.6, 5)
    n = _few(n, 0.72, 4)
    P = curve(pts, k)
    T, X, Y = frames(P, up)
    w, t = along(wide, k), along(thick, k)
    c, s = section(n, power, turn)
    R = []
    for i in range(k):
        a = twist * i / (k - 1)
        x, y = X[i] * math.cos(a) + Y[i] * math.sin(a), Y[i] * math.cos(a) - X[i] * math.sin(a)
        R.append(P[i] + np.outer(c * max(w[i], 0.012), x) + np.outer(s * max(t[i], 0.012), y))
    return put(name, *rings(R), m, **kw)


def lathe(name, profile, at, axis, m, n=20, turn=0.0, **kw):
    # Pièce tournée : profil (rayon, hauteur) autour d'un axe
    n = _few(n, 0.62, 5)
    z = Vector(axis).normalized()
    x = z.orthogonal().normalized()
    y = z.cross(x)
    x, y, z, at = (np.array(q) for q in (x, y, z, at))
    c, s = section(n, 2, turn)
    R = [at + z * h + np.outer(c * max(r, 0.01), x) + np.outer(s * max(r, 0.01), y) for r, h in profile]
    return put(name, *rings(R), m, **{"angle": 34, **kw})


def torus(name, at, axis, R, r, m, n=20, k=6, start=0.0, stop=1.0, up=None, **kw):
    z = Vector(axis).normalized()
    x = (Vector(up) - z * Vector(up).dot(z)).normalized() if up else z.orthogonal().normalized()
    y = z.cross(x)
    full = stop - start >= 0.999
    n, k = _few(n, 0.66, 4), _few(k, 0.7, 4)
    A = np.linspace(start, stop, n, endpoint=not full) * 2 * math.pi
    c, s = section(k)
    x, y, z, at = (np.array(q) for q in (x, y, z, at))
    G = [at + np.outer(R + c * r, x * math.cos(a) + y * math.sin(a)) + np.outer(s * r, z) for a in A]
    if full:
        G.append(G[0])
    return put(name, *rings(G, not full), m, **kw)


def cut(name, outline, depth, at, right, top, m, bevel=0.06, **kw):
    # Silhouette découpée dans une plaque (u à droite, v en haut), arêtes biseautées
    u, v = Vector(right).normalized(), Vector(top).normalized()
    w = u.cross(v).normalized()
    at = Vector(at)
    n = len(outline)
    V = [at + u * a + v * b + w * (depth / 2 * s) for s in (1, -1) for a, b in outline]
    F = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return put(name, V, F, m, bevel=bevel, **kw)


def sheet(name, fn, nu, nv, mats, thick=0.15, index=None, **kw):
    # Tissu ou tôle : fn(u, v) → point, u et v de 0 à 1
    V = [fn(i / (nu - 1), j / (nv - 1)) for j in range(nv) for i in range(nu)]
    F, K = [], []
    for j in range(nv - 1):
        for i in range(nu - 1):
            F.append((j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i))
            K.append(index((i + 0.5) / (nu - 1), (j + 0.5) / (nv - 1)) if index else 0)
    return put(name, V, F, mats, solid=thick, index=K, **kw)


# ── Volumes fondus ──────────────────────────────────────────────────────────────────────────────────────────


def ball(c, r, rot=None):
    c, r = np.array(c, float), np.array(r if hasattr(r, "__len__") else (r, r, r), float)
    M = np.array(rot.to_3x3()) if rot else None

    def f(P):
        q = P - c
        q = q @ M if M is not None else q
        a = np.linalg.norm(q / r, axis=1)
        return a * (a - 1) / np.maximum(np.linalg.norm(q / r**2, axis=1), 1e-6)

    return f


def rod(a, b, ra, rb=None):
    a, b, rb = np.array(a, float), np.array(b, float), ra if rb is None else rb

    def f(P):
        t = np.clip((P - a) @ (b - a) / max((b - a) @ (b - a), 1e-9), 0, 1)
        return np.linalg.norm(P - a - np.outer(t, b - a), axis=1) - (ra + (rb - ra) * t)

    return f


def slab(c, half, r, rot=None):
    c, half = np.array(c, float), np.array(half, float) - r
    M = np.array(rot.to_3x3()) if rot else None

    def f(P):
        q = P - c
        q = abs(q @ M if M is not None else q) - half
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r

    return f


def blend(parts):
    # parts : (forme, fondu) ajoutée ; (forme, fondu, -1) creusée
    def f(P):
        d = parts[0][0](P)
        for q in parts[1:]:
            e, k = q[0](P), max(q[1], 1e-3)
            if len(q) > 2:
                h = np.clip(0.5 - 0.5 * (d + e) / k, 0, 1)
                d = d * (1 - h) - e * h + k * h * (1 - h)
            else:
                h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
                d = e * (1 - h) + d * h - k * h * (1 - h)
        return d

    return f


def mirror(parts):
    out = []
    for q in parts:
        g = q[0]
        out += [q, (lambda P, g=g: g(P * np.array([-1, 1, 1])), *q[1:])]
    return out


def sculpt(name, f, lo, hi, step, m, tris, **kw):
    # Surface nets : un point par cellule traversée, puis réduction en facettes
    ax = [np.arange(lo[k], hi[k] + step, step) for k in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    shape = G.shape[:3]
    D = f(G.reshape(-1, 3)).reshape(shape)
    acc, cnt = np.zeros([s - 1 for s in shape] + [3]), np.zeros([s - 1 for s in shape])
    cell = tuple(slice(0, s - 1) for s in shape)
    crossing = []
    for k in range(3):
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[k], b[k] = slice(0, -1), slice(1, None)
        d0, d1 = D[tuple(a)], D[tuple(b)]
        hit = (d0 < 0) != (d1 < 0)
        t = np.where(hit, d0 / np.where(d0 == d1, 1, d0 - d1), 0)
        p = G[tuple(a)].copy()
        p[..., k] += t * step
        crossing.append((hit, d0 < 0))
        o = [q for q in range(3) if q != k]
        for i in (0, 1):
            for j in (0, 1):
                s = [slice(None)] * 3
                s[k] = slice(0, shape[k] - 1)
                s[o[0]], s[o[1]] = slice(i, i + shape[o[0]] - 1), slice(j, j + shape[o[1]] - 1)
                h = hit[tuple(s)]
                acc += np.where(h[..., None], p[tuple(s)], 0)
                cnt += h
    on = cnt > 0
    ids = -np.ones(cnt.shape, int)
    ids[on] = np.arange(on.sum())
    V = acc[on] / cnt[on][:, None]
    F = []
    for k, (hit, _) in enumerate(crossing):
        o = [q for q in range(3) if q != k]
        I = np.argwhere(hit)
        I = I[(I[:, o[0]] > 0) & (I[:, o[1]] > 0) & (I[:, o[0]] < shape[o[0]] - 1) & (I[:, o[1]] < shape[o[1]] - 1)]
        q = []
        for i, j in ((0, 0), (1, 0), (1, 1), (0, 1)):
            J = I.copy()
            J[:, o[0]] -= i
            J[:, o[1]] -= j
            q.append(ids[tuple(J.T)])
        F.append(np.stack(q, 1))
    F = np.concatenate(F)
    return put(name, V, F[(F >= 0).all(1)], m, tris=tris, **{"angle": 24, **kw})


def land(f, start, way, far=12.0):
    # Pose un point sur un volume : avance depuis `start` jusqu'à toucher
    p, d = np.array(start, float), np.array(way, float)
    d /= np.linalg.norm(d)
    s = 0.0
    for _ in range(60):
        e = float(f((p + d * s)[None])[0])
        if e < 0.004 or s > far:
            break
        s += e * 0.8
    return p + d * s


def moved(at, turn=(0, 0, 0), scale=1.0):
    return Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn[2]), 4, "Z") @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") @ Matrix.Rotation(math.radians(turn[0]), 4, "X") @ Matrix.Scale(scale, 4)
