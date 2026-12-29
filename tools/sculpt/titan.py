# Le Titan de Minuit et son arène (doc 14), en low-poly lisse. Après kit.py et professor.py, dans le MÊME espace de noms.
# Une unité = 4 studs en jeu : arène de 11,25 de rayon (90 studs), joueur 1,25. Le titan sort du vide derrière l'arène.
# Pièces (préfixe du nom) : Body, Head, Halo, ArmL, ArmR, Sword ; arène : Floor, Warn, Crack, Debris, Cloud, Bolt. Aucun rouge.
import math
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

ROMAN = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
FLIP = Matrix.Scale(-1, 4, (1, 0, 0))


def titan_palette():
    mat("steel", "#3E4D9C", 0.42, 0.3, shade="#151A4C")
    mat("steelL", "#7D90D6", 0.38, 0.3, shade="#2A3278")
    mat("steelD", "#272F62", 0.5, 0.3, shade="#0E1130")
    mat("brass", "#FFB52E", 0.4, 0.22, shade="#A84E12")
    mat("brassD", "#C77C1E", 0.45, 0.25, shade="#6A3012")
    mat("copper", "#CE7840", 0.38, 0.5, shade="#5A2C1C")
    mat("dark", "#0C0F28", 0.5)
    mat("glow", "#1672FF", emit=2.1)
    mat("glowL", "#36A4FF", emit=2.0)
    mat("warn", "#FF6A0A", emit=1.5)
    mat("hot", "#FFA63A", emit=1.6)
    mat("stone", "#5A659E", 0.85, shade="#23295C")
    mat("stoneL", "#7C88C2", 0.85, shade="#333C78")
    mat("stoneD", "#363F74", 0.9, shade="#171B44")
    mat("cloud", "#4A57A2", 1.0, shade="#232A66")
    mat("cloudL", "#6C7CC8", 1.0, shade="#333D86")


# ── Formes communes ─────────────────────────────────────────────────────────────────────────────────────────


def shell(name, inner, outer, surf, m, nu=6, nv=4, dip=0.0, lift=0.0, off=0.0, thick=0.35, rim="brass", rims="b", rw=0.2, bevel=0.1, **kw):
    # Plaque d'armure posée sur une surface : deux bords (bas → haut, en x/z), chevron en bas, arête au milieu
    a, b = curve([(p[0], 0, p[1]) for p in inner], 13), curve([(p[0], 0, p[1]) for p in outer], 13)
    row = lambda c, v: np.array([np.interp(v * 12, range(13), c[:, k]) for k in (0, 2)])  # noqa: E731

    def at(u, v):
        p = row(a, v) * (1 - u) + row(b, v) * u
        ridge = 1 - abs(2 * u - 1)
        p[1] -= dip * ridge * (1 - v) ** 1.5
        q = np.array(surf(p[0], p[1]), float)
        q[1] -= off + lift * min(1, ridge * 1.6) * math.sin(math.pi * min(1, 0.25 + v * 0.75)) + 0.25 * lift * (1 - v)
        return q

    sheet(name, at, nu, nv, m, thick, bevel=bevel, **{"angle": 14, **kw})
    for e in rims:
        P = {"b": [at(u, 0) for u in np.linspace(0, 1, nu)], "t": [at(u, 1) for u in np.linspace(0, 1, nu)], "i": [at(0, v) for v in np.linspace(0, 1, nv)], "o": [at(1, v) for v in np.linspace(0, 1, nv)]}[e]
        strand(f"{name}_rim{e}", P, [rw] * 3, [rw] * 3, rim, n=6, k=nu * 2 - 1, up=(0, -1, 0))
    return at


def spire(name, a, b, w, m="brass", core=True, side=(1, 0, 0)):
    # Aiguille d'horloge en volume : bague tournée, fer de lance à quatre arêtes, losange allumé
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = np.linalg.norm(d)
    lathe(name + "ring", [(0.0, -0.1 * w), (0.34 * w, 0), (0.5 * w, 0.15 * w), (0.34 * w, 0.32 * w), (0.26 * w, 0.4 * w), (0.0, 0.42 * w)], a, d, "brassD", n=8)
    ts, wd = (0.02, 0.16, 0.26, 0.42, 0.7, 1.0), (0.2, 0.2, 0.5, 0.62, 0.32, 0.0)
    P = [a + d * t for t in ts]
    T, X, Y = frames(np.array(P), side)
    R = [P[i] + np.outer((1, 0, -1, 0), X[i] * max(wd[i], 0.01) * w) + np.outer((0, 1, 0, -1), Y[i] * max(wd[i], 0.01) * w * 0.62) for i in range(6)]
    put(name, *rings(R), m, angle=10)
    if core:
        Q = [a + d * t for t in (0.27, 0.4, 0.58)]
        R = [Q[i] + np.outer((1, 0, -1, 0), X[3] * r * w) + np.outer((0, 1, 0, -1), Y[3] * r * w * 1.75) for i, r in enumerate((0.02, 0.24, 0.02))]
        put(name + "core", *rings(R), "glowL", angle=10)


def roman(name, text, c, h, deg, m, deep=0.2, flat=False):
    # Chiffre romain à empattements, le pied vers le centre du cadran
    I = [(-0.16, 0), (0.16, 0), (0.16, 0.09), (0.08, 0.15), (0.08, 0.85), (0.16, 0.91), (0.16, 1), (-0.16, 1), (-0.16, 0.91), (-0.08, 0.85), (-0.08, 0.15), (-0.16, 0.09)]
    V = [(-0.42, 1), (-0.16, 1), (0.03, 0.36), (0.2, 1), (0.42, 1), (0.1, 0), (-0.08, 0)]
    X = [(-0.42, 0), (-0.18, 0), (0.0, 0.34), (0.18, 0), (0.42, 0), (0.13, 0.5), (0.42, 1), (0.18, 1), (0.0, 0.66), (-0.18, 1), (-0.42, 1), (-0.13, 0.5)]
    wide, shape = {"I": 0.36, "V": 0.84, "X": 0.86}, {"I": I, "V": V, "X": X}
    t = math.radians(deg)
    r, v = np.array([math.cos(t), 0, -math.sin(t)]), np.array([math.sin(t), 0, math.cos(t)])
    if flat:
        r, v = np.array([math.cos(t), -math.sin(t), 0]), np.array([math.sin(t), math.cos(t), 0])
    x = -sum(wide[q] for q in text) / 2
    for k, q in enumerate(text):
        cut(f"{name}{k}", [((px + x + wide[q] / 2) * h, (py - 0.5) * h) for px, py in shape[q]], deep, c, r, v, m, bevel=0)
        x += wide[q]


def gearwheel(name, at, axis, R, teeth, depth, m, hub="brassD", spokes=5, turn=0.0, hole=0.72):
    # Roue dentée ajourée : couronne, rayons galbés, moyeu tourné
    z = Vector(axis).normalized()
    x = z.orthogonal().normalized()
    y = z.cross(x)
    x, y, z, at = (np.array(q) for q in (x, y, z, at))
    ring, step = [], 2 * math.pi / teeth
    for k in range(teeth):
        for f, r in ((0.0, 0.84), (0.12, 1.0), (0.46, 1.0), (0.58, 0.84)):
            ring.append((R * r, turn + (k + f) * step))
    n = len(ring)
    pt = lambda r, a, h: at + (x * math.cos(a) + y * math.sin(a)) * r + z * h  # noqa: E731
    V = [pt(r, a, s * depth / 2) for s in (1, -1) for r, a in ring] + [pt(R * hole, a, s * depth / 2) for s in (1, -1) for _, a in ring]
    F = []
    for i in range(n):
        j = (i + 1) % n
        F += [(i, j, n + j, n + i), (2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (i, j, 2 * n + j, 2 * n + i), (n + i, n + j, 3 * n + j, 3 * n + i)]
    put(name, V, F, m, bevel=R * 0.02, angle=20)
    lathe(name + "hub", [(0.0, -0.62), (0.2, -0.62), (0.28, -0.5), (0.3, 0.5), (0.2, 0.62), (0.13, 0.62), (0.1, 0.5), (0.0, 0.5)], at, z, hub, n=12) if R == 1 else lathe(
        name + "hub", [(0.0, -0.62 * depth), (0.2 * R, -0.62 * depth), (0.28 * R, -0.5 * depth), (0.28 * R, 0.5 * depth), (0.2 * R, 0.64 * depth), (0.13 * R, 0.64 * depth), (0.1 * R, 0.5 * depth), (0.0, 0.5 * depth)], at, z, hub, n=12)
    for k in range(spokes):
        a = turn + k * 2 * math.pi / spokes
        strand(f"{name}sp{k}", [pt(R * 0.22, a, 0), pt(R * 0.5, a + 0.12, 0), pt(R * (hole + 0.04), a, 0)], [R * 0.1, R * 0.06, R * 0.1], [depth * 0.3] * 3, m, n=6, k=5, power=3, up=np.cross(z, x * math.cos(a) + y * math.sin(a)))


def band(name, c, r0, r1, z, h, m, a0=0.0, a1=360.0, n=24, bevel=0.0, gap=0.0, **kw):
    # Couronne ou dalle en secteur, à plat
    full = a1 - a0 >= 359.9
    A = np.radians(np.linspace(a0, a1, n, endpoint=not full))
    R = []
    for i, a in enumerate(A):
        def p(r, zz, a=a, i=i):
            g = 0 if full else gap / max(r, 0.1) * (1 if i == 0 else -1 if i == len(A) - 1 else 0)
            return (c[0] + math.sin(a + g) * r, c[1] + math.cos(a + g) * r, zz)

        R.append(np.array([p(r0, z), p(r1, z), p(r1, z + h), p(r0, z + h)]))
    if full:
        R.append(R[0])
    put(name, *rings(R, not full), m, bevel=bevel, **kw)


def rock(name, c, r, m, seed, n=16):
    # Éclat de roche : enveloppe convexe de points tirés sur un ellipsoïde
    rnd = random.Random(seed)
    b = bmesh.new()
    for _ in range(n):
        v = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized() * rnd.uniform(0.75, 1)
        b.verts.new((v.x * r[0], v.y * r[1], v.z * r[2]))
    bmesh.ops.convex_hull(b, input=b.verts)
    for v in [v for v in b.verts if not v.link_faces]:
        b.verts.remove(v)
    b.verts.index_update()
    b.faces.ensure_lookup_table()
    V, F = [np.array(v.co) + np.array(c) for v in b.verts], [[v.index for v in f.verts] for f in b.faces]
    b.free()
    put(name, V, F, m, angle=8, tint=0.09)


def puff(name, balls, m, seed):
    # Nuage : boules bosselées réunies, à grosses facettes
    b = bmesh.new()
    for k, (c, r) in enumerate(balls):
        g = bmesh.ops.create_icosphere(b, subdivisions=1 if LOW[0] else 2, radius=1)
        for v in g["verts"]:
            q = 1 + 0.16 * noise.noise(v.co * 1.7 + Vector((seed, k, 0)))
            v.co = Vector((v.co.x * r * q * 1.25, v.co.y * r * q, max(v.co.z, -0.45) * r * q * 0.82)) + Vector(c)
    b.verts.index_update()
    V, F = [tuple(v.co) for v in b.verts], [[v.index for v in f.verts] for f in b.faces]
    b.free()
    put(name, V, F, m, angle=16, tint=0.03)


# ── Le titan ────────────────────────────────────────────────────────────────────────────────────────────────


def chest(x, z):
    return x, 0.6 - 4.3 * math.sqrt(max(0.06, 1 - (x / 12.6) ** 2)) + 0.05 * abs(z - 10), z


def titan_body():
    f = blend([
        (ball((0, 1.4, 10.6), (10.2, 3.9, 4.4)), 0), (rod((-12, 1, 12.4), (12, 1, 12.4), 2.7), 1.5), (ball((0, 1.4, 5.0), (7.0, 3.3, 5.2)), 1.5), (rod((0, 1.2, 4), (0, 1.2, -9), 2.5, 2.2), 1.6),
        *mirror([(rod((1.6, 1.2, 14.8), (9.5, 1.2, 13.6), 1.9, 2.2), 1.0)]),
    ])
    sculpt("Body_core", f, (-15.5, -4, -11), (15.5, 6.5, 18), 0.45, "steelD", 1300, sym=True, angle=16)
    for s, side in ((1, "L"), (-1, "R")):
        XF.append(FLIP if s < 0 else Matrix.Identity(4))
        # Pectoral, côte et flanc : trois plaques qui se recouvrent du haut vers le bas
        shell(f"Body_flank{side}", [(3.4, 1.2), (4.4, 4.9)], [(6.9, 2.6), (8.6, 6.0)], chest, "steel", dip=0.7, lift=0.6, off=0.1, rims="bo", rw=0.17)
        shell(f"Body_side{side}", [(4.7, 4.4), (5.6, 6.6), (5.4, 9.2)], [(9.0, 5.4), (10.6, 9.0)], chest, "steelL", dip=0.8, lift=0.7, off=0.5, rims="bo", rw=0.18)
        shell(f"Body_pec{side}", [(5.6, 8.6), (4.6, 11.6), (1.5, 14.2)], [(11.2, 8.7), (11.0, 14.0)], chest, "steel", nu=7, nv=5, dip=1.0, lift=1.0, off=0.95, thick=0.5, rims="bi", rw=0.26, bevel=0.14)
        shell(f"Body_pecIn{side}", [(6.6, 10.2), (5.6, 12.6)], [(9.8, 10.2), (9.9, 12.9)], chest, "steelD", nu=5, nv=4, dip=0.5, lift=0.5, off=1.95, thick=0.25, rims="", bevel=0.08)
        for k in range(3):
            p = np.array(chest(7.0 + k * 1.05, 11.9 - k * 0.1)) + (0, -2.62, 0)
            strand(f"Body_vent{side}{k}", [p + (-0.25, 0.06, -0.75), p + (0.0, 0, 0), p + (0.25, 0.1, 0.75)], [0.05, 0.2, 0.05], [0.14] * 3, "glow", n=6, k=5, up=(1, 0, 0))
        # Trapèze blindé et câbles du cou
        strand(f"Body_trap{side}", [(1.9, 1.0, 15.6), (4.6, 0.9, 15.7), (8.6, 0.8, 14.6)], [2.4, 2.5, 2.0], [0.75, 1.0, 0.8], "steel", n=8, k=6, power=2.6, up=(0, 1, 0), bevel=0.1, angle=14)
        for k in range(4):
            strand(f"Body_cable{side}{k}", [(1.5 + k * 0.3, -1.0 + k * 0.6, 16.6), (2.3 + k * 0.5, -2.1 + k * 0.5, 15.2), (3.4 + k * 0.8, -2.8 + k * 0.4, 13.4)], [0.3] * 3, [0.3] * 3, "copper" if k % 2 else "dark", n=7, k=10)
        # Côtes de laiton, pistons d'acier
        for k in range(5):
            z = -7.8 + k * 2.0
            strand(f"Body_rib{side}{k}", [(1.4, -1.6, z), (3.9 + k * 0.2, -2.9, z + 0.1), (6.0 + k * 0.4, -1.0, z + 1.5), (6.2 + k * 0.5, 1.6, z + 2.7)], [0.55, 0.75, 0.6, 0.25], [0.4, 0.45, 0.4, 0.2], "brass" if k % 2 else "steelL", n=6, k=9, power=2.6, angle=16)
            lathe(f"Body_piston{side}{k}", [(0.0, 0), (0.42, 0.05), (0.42, 1.2), (0.26, 1.3), (0.24, 2.4), (0.0, 2.45)], (3.4 + k * 0.35, -1.6, z + 0.2), (0.2, 0.1, 1), "copper", n=8)
        # Bobines du dos, comme celles du professeur
        ax, o = Vector((0.26, 0.1, 1)).normalized(), Vector((8.0, 3.6, 14.6))
        lathe(f"Body_coil{side}", [(0.0, 0), (1.25, 0), (1.4, 0.35), (1.1, 0.7), (0.75, 0.85), (0.7, 5.0), (1.0, 5.2), (1.15, 5.6), (0.7, 6.0), (0.3, 6.1), (0.25, 6.7), (0.0, 6.7)], o, ax, "brassD", n=12)
        for k in range(6):
            torus(f"Body_coilW{side}{k}", o + ax * (1.35 + k * 0.62), ax, 0.98, 0.27, "copper", n=12, k=5)
        c = o + ax * 7.4
        sculpt(f"Body_orb{side}", ball(c, 0.95), c - Vector((1.2,) * 3), c + Vector((1.2,) * 3), 0.2, "glowL", 140, angle=60)
        torus(f"Body_orbRing{side}", c, ax, 1.4, 0.13, "brass", n=18, k=5)
        XF.pop()
    for k in range(5):
        z = -8.6 + k * 2.0
        lathe(f"Body_vert{k}", [(0.0, -0.75), (2.9, -0.7), (3.2, -0.35), (3.2, 0.3), (2.9, 0.65), (0.0, 0.75)], (0, 0.6, z), (0, 0, 1), "steelD", n=14)
        torus(f"Body_vglow{k}", (0, 0.6, z + 1.0), (0, 0, 1), 2.75, 0.22, "glow", n=14, k=5)
    # Cadran : lunette moulurée, cadran noir fendu, chiffres gravés de lumière, rouage visible au centre
    c, ax = np.array([0, -2.2, 8.2]), (0, -1, 0)
    for k in range(12):
        t = math.radians(k * 30 + 15)
        d = np.array([math.sin(t), 0, math.cos(t)])
        spire(f"Body_ray{k}", c + d * 5.0, c + d * (7.0 if k % 3 else 8.0), 1.1, core=False, side=(0, 1, 0))
        lathe(f"Body_bolt{k}", [(0.0, 0), (0.26, 0), (0.26, 0.16), (0.16, 0.26), (0.0, 0.28)], c + d * 4.96 + (0, -2.0, 0), ax, "brassD", n=6)
    lathe("Body_bezel", [(0.0, -0.6), (4.9, -0.6), (5.35, 0.0), (5.5, 0.6), (5.2, 1.0), (5.45, 1.35), (5.4, 1.75), (5.1, 2.05), (4.75, 2.05), (4.5, 1.7), (4.35, 1.75), (4.2, 1.45), (0.0, 1.4)], c, ax, "brass", n=36, angle=22)
    lathe("Body_face", [(0.0, 1.35), (4.2, 1.35), (4.15, 1.55), (0.0, 1.56)], c, ax, "dark", n=36)
    torus("Body_track", c + (0, -1.58, 0), ax, 4.0, 0.06, "glow", n=36, k=4)
    for k in range(12):
        t = math.radians(k * 30)
        roman(f"Body_num{k}_", ROMAN[k], c + np.array([math.sin(t), 0, math.cos(t)]) * 3.3 + (0, -1.62, 0), 1.02, k * 30, "glowL", 0.18)
    for k in range(60):
        if k % 5:
            t = math.radians(k * 6)
            d = np.array([math.sin(t), 0, math.cos(t)])
            cut(f"Body_min{k}", [(-0.03, -0.1), (0.03, -0.1), (0.03, 0.1), (-0.03, 0.1)], 0.08, c + d * 3.86 + (0, -1.6, 0), (math.cos(t), 0, -math.sin(t)), d, "glow", bevel=0)
    gearwheel("Body_dialGear", c + (0, -1.72, 0), ax, 2.45, 18, 0.24, "brassD", hub="brass", spokes=6, hole=0.78)
    torus("Body_heartRing", c + (0, -1.66, 0), ax, 1.6, 0.13, "glow", n=28, k=5)
    lathe("Body_heart", [(0.0, 1.7), (1.02, 1.75), (1.0, 1.98), (0.72, 2.18), (0.0, 2.28)], c, ax, "glowL", n=18)
    torus("Body_heartRim", c + (0, -1.95, 0), ax, 1.08, 0.13, "brass", n=20, k=6)
    for k, (deg, L, W, y, m) in enumerate(((2, 2.7, 1.5, -2.42, "brass"), (-9, 3.95, 1.15, -2.62, "steelL"))):
        a = math.radians(deg)
        cut(f"Body_hand{k}", pointer(L, W), 0.16, c + (0, y, 0), (math.cos(a), 0, -math.sin(a)), (math.sin(a), 0, math.cos(a)), m, bevel=0.03)
    lathe("Body_handPin", [(0.0, 2.3), (0.34, 2.35), (0.34, 2.75), (0.2, 2.9), (0.0, 2.92)], c, ax, "brassD", n=10)
    rnd = random.Random(5)
    for k, d in enumerate((42, 131, 208, 296)):
        # Fentes qui courent du cœur jusque sur la lunette
        P = []
        for j in range(7):
            t = math.radians(d + (rnd.uniform(-9, 9) if j else 0))
            r = 1.2 + j * 0.72
            P.append(c + np.array([math.sin(t) * r, -1.62 if r < 4.2 else -2.1, math.cos(t) * r]))
        for j in range(6):
            w = 0.13 - j * 0.014
            strand(f"Body_crack{k}{j}", [P[j], P[j + 1]], [w, w * 0.8], [0.06] * 2, "glowL", n=4, k=2, up=(0, 1, 0))


def face(x, z):
    # Avant du heaume : étrave, plus fine vers le menton
    w = float(np.interp(z, (13.5, 17, 20, 23), (1.7, 3.2, 4.3, 3.5)))
    d = float(np.interp(z, (13.5, 16, 19, 21, 23.5), (3.6, 3.7, 3.4, 3.2, 1.6)))
    return x, 0.6 - d * math.sqrt(max(0.04, 1 - min(1, abs(x) / w) ** 1.25)), z


def titan_head():
    f = blend([(ball((0, 0.7, 19.6), (3.5, 3.4, 3.7)), 0), (slab((0, 0.4, 17.0), (2.4, 2.4, 2.4), 0.8), 0.9), *mirror([(ball((2.5, 0.6, 20.4), (1.2, 2.2, 1.5)), 0.6)])])
    sculpt("Head_skull", f, (-4.4, -3.6, 13.8), (4.4, 4.8, 24), 0.25, "steelD", 520, sym=True, angle=14)
    for k in range(4):
        lathe(f"Head_neck{k}", [(0.0, -0.4), (2.0, -0.36), (2.25, 0), (2.0, 0.36), (0.0, 0.4)], (0, 0.8, 13.4 + k * 0.85), (0, -0.08, 1), "dark" if k % 2 else "copper", n=14)
    sculpt("Head_void", blend([(ball((0, -0.85, 17.7), (2.7, 1.5, 3.4)), 0)]), (-3.4, -3.2, 14.4), (3.4, 0.6, 21.4), 0.25, "dark", 260, sym=True)
    # Étrave dorée, du nez à la couronne
    strand("Head_ridge", [(0, -3.85, 16.35), (0, -3.95, 17.7), (0, -3.95, 19.2), (0, -3.4, 21.4), (0, -1.9, 23.2), (0, 0.6, 24.0)], [0.12, 0.36, 0.42, 0.55, 0.5, 0.3], [0.3, 0.5, 0.55, 0.5, 0.45, 0.35], "brass", n=6, k=13, power=1.6, up=(1, 0, 0), angle=14)
    for s, side in ((1, "L"), (-1, "R")):
        XF.append(FLIP if s < 0 else Matrix.Identity(4))
        # Arcade froncée, en surplomb ; œil en lame dessous ; joue effilée jusqu'au menton
        shell(f"Head_brow{side}", [(0.25, 18.15), (0.3, 20.9)], [(3.9, 20.6), (3.3, 22.6)], face, "steelL", nu=5, nv=3, dip=-0.15, lift=0.7, off=0.9, thick=0.5, rims="b", rw=0.17, bevel=0.1)
        shell(f"Head_dome{side}", [(0.3, 20.6), (0.3, 22.4)], [(3.5, 22.0), (2.2, 23.4)], face, "steel", nu=5, nv=4, lift=0.35, off=0.3, thick=0.4, rims="", bevel=0.1)
        shell(f"Head_eye{side}", [(0.5, 17.2), (0.45, 18.35)], [(4.0, 19.75), (3.9, 20.6)], face, "glowL", nu=6, nv=3, off=0.38, thick=0.3, rims="", bevel=0.0, tint=0)
        strand(f"Head_flare{side}", [np.array(face(3.4, 20.0)) + (0.1, -0.35, 0), (4.5, -1.6, 20.9), (6.0, -0.9, 22.0)], [0.3, 0.24, 0.0], [0.2, 0.14, 0.0], "glow", n=4, k=6, up=(0, 0, 1))
        shell(f"Head_cheek{side}", [(0.75, 13.0), (1.2, 15.4), (0.75, 17.2)], [(1.1, 13.4), (2.95, 16.4), (4.1, 19.6)], face, "steel", nu=4, nv=5, lift=0.8, off=0.5, thick=0.45, rims="i", rw=0.13, bevel=0.1)
        shell(f"Head_jaw{side}", [(1.5, 12.2), (2.7, 15.4), (3.6, 18.6)], [(1.8, 12.4), (3.9, 16.0), (4.9, 20.2)], lambda x, z: (x, 0.9 - 1.6 * max(0, 1 - (x - 2) / 3.6) - 0.1 * (18 - z), z), "brass", nu=4, nv=6, lift=0.2, off=0.3, thick=0.35, rims="", bevel=0.08)
        for k in range(3):
            x = 0.22 + k * 0.42
            strand(f"Head_fang{side}{k}", [(x, -3.15 + k * 0.1, 17.0 - k * 0.05), (x * 0.95, -3.3 + k * 0.1, 16.0), (x * 0.8, -3.35 + k * 0.1, 14.7 + k * 0.45)], [0.15, 0.17, 0.0], [0.15, 0.16, 0.0], "glow", n=4, k=5, up=(1, 0, 0))
        # Corne en croissant, baguée et striée
        P = [(2.9, 0.9, 20.6), (5.4, 1.0, 20.9), (7.4, 0.5, 23.0), (7.9, -0.4, 26.0), (6.3, -1.5, 29.8)]
        strand(f"Head_horn{side}", P, [1.25, 1.25, 1.05, 0.7, 0.0], [1.2, 1.15, 0.95, 0.6, 0.0], "brass", n=7, k=15, angle=16, up=(0, 1, 0))
        H = curve(P, 41)
        for k, i in enumerate((4, 9, 14, 18, 22)):
            r = float(np.interp(i / 40, (0, 0.25, 0.5, 0.75, 1), (1.25, 1.25, 1.05, 0.7, 0)))
            torus(f"Head_hornRing{side}{k}", H[i], H[i + 1] - H[i - 1], r * 0.98, 0.2 if k else 0.34, "brassD", n=12, k=5)
        for k, (x, h) in enumerate(((1.25, 4.8), (2.35, 3.5), (3.2, 2.4))):
            spire(f"Head_crown{side}{k}", (x, -0.9 + k * 0.5, 22.7 - k * 0.45), (x * 1.5 + 0.1, -0.7 + k * 0.6, 23.2 + h), 1.15 - k * 0.12, core=k < 2)
        for k in range(3):
            lathe(f"Head_rivet{side}{k}", [(0.0, 0), (0.17, 0), (0.15, 0.1), (0.0, 0.14)], np.array(face(2.0 + k * 0.62, 15.5 + k * 1.15)) + (0, -0.98 + k * 0.05, 0), (0.45, -1, 0), "brass", n=6)
        XF.pop()
    spire("Head_crownC", (0, -1.7, 23.0), (0, -0.6, 30.6), 1.7)
    # Œil de verre du front : la cabine, avec la silhouette du professeur
    c, ax = np.array([0, -3.15, 21.75]), Vector((0, -1, 0.12)).normalized()
    lathe("Head_cab", [(0.0, -0.4), (1.2, -0.4), (1.45, 0.0), (1.5, 0.3), (1.35, 0.5), (1.42, 0.7), (1.25, 0.88), (1.02, 0.86), (0.98, 0.6), (0.0, 0.58)], c, ax, "brass", n=22)
    lathe("Head_cabGlow", [(0.0, 0.55), (0.98, 0.58), (0.96, 0.66), (0.0, 0.67)], c, ax, "glowL", n=22)
    man = [(-0.8, -0.62), (0.8, -0.62), (0.62, -0.2), (0.3, -0.02), (0.42, 0.3), (0.24, 0.1), (0.2, 0.32), (0.42, 0.62), (0.2, 0.5), (0.16, 0.8), (0.03, 0.55), (-0.12, 0.78), (-0.16, 0.52), (-0.36, 0.6), (-0.2, 0.32), (-0.24, 0.1), (-0.42, 0.3), (-0.3, -0.02), (-0.62, -0.2)]
    cut("Head_pilot", man, 0.08, c + np.array(ax) * 0.74, (1, 0, 0), Vector((1, 0, 0)).cross(ax) * -1, "dark", bevel=0)
    for k in range(8):
        a = k * math.pi / 4 + 0.39
        lathe(f"Head_cabBolt{k}", [(0.0, 0), (0.11, 0), (0.1, 0.08), (0.0, 0.1)], c + np.array(ax) * 0.88 + np.array([math.cos(a), 0, math.sin(a)]) * 1.15, ax, "brassD", n=6)


def titan_halo():
    # Le cadran brisé du monde : couronne moulurée en morceaux, filet de lumière, rouage intérieur
    c, ax = np.array([0, 6.5, 19.0]), (0, 1, 0)
    arc_ = lambda name, a0, a1, R, r, m, off=0.0, k=6: torus(  # noqa: E731
        name, c + np.array([math.sin(math.radians((a0 + a1) / 2)), 0, math.cos(math.radians((a0 + a1) / 2))]) * off, ax, R, r, m, n=max(3, int((a1 - a0) / 7.5) + 1), k=k, start=a0 / 360, stop=a1 / 360, up=(0, 0, 1), angle=20)
    for k, (a0, a1, off) in enumerate(((-52, 33, 0), (39, 50, 1.2), (54, 121, 0), (127, 139, 1.4), (143, 218, 0), (224, 236, 1.5), (241, 296, 0), (300, 306, 1.0))):
        arc_(f"Halo_out{k}", a0, a1, 17.3, 0.72, "brass", off, 6)
        arc_(f"Halo_lip{k}", a0 + 0.8, a1 - 0.8, 18.05, 0.3, "brassD", off, 5)
        arc_(f"Halo_glow{k}", a0 + 1, a1 - 1, 16.35, 0.26, "glowL", off, 5)
    for k in range(20):
        a = k * 18 + 3
        if k in (6, 13):
            continue
        arc_(f"Halo_in{k}", a, a + 14, 12.2, 0.34, "brassD" if k % 2 else "copper", 0, 5)
        t = math.radians(a + 7)
        d = np.array([math.sin(t), 0, math.cos(t)])
        cut(f"Halo_tooth{k}", [(-0.62, 0), (0.62, 0), (0.4, 0.95), (-0.4, 0.95)], 0.6, c + d * 12.4, (math.cos(t), 0, -math.sin(t)), d, "brassD" if k % 2 else "copper", bevel=0.08)
    for k in range(12):
        t = math.radians(k * 30)
        d = np.array([math.sin(t), 0, math.cos(t)])
        if k not in (4, 8):
            roman(f"Halo_num{k}_", ROMAN[k], c + d * 14.3 + (0, -0.4, 0), 2.7, k * 30, "glowL", 0.4)
            spire(f"Halo_ray{k}", c + d * 17.9, c + d * (22.0 if k % 3 else 24.4), 2.1 if k % 3 else 2.6)


def pauldron(p, lift):
    # Trois lames évasées à lèvre dorée, un filet de lumière dessous, un emblème-cadran et des flèches de cathédrale
    c = np.array([13.0, 0.6, 11.4 + lift])
    for k, (b0, b1, r) in enumerate(((26, -14, 0.98), (54, 14, 1.0), (88, 40, 1.02))):
        def at(u, v, b0=b0, b1=b1, r=r):
            a = math.radians(-118 + 236 * u)
            b = math.radians(b0 + (b1 - b0) * v)
            q = r * (1 + 0.17 * v * v)
            tip = 0.55 * v * v * (abs(math.sin(a)) ** 6 + abs(math.cos(a)) ** 6 if math.cos(a) > -0.2 else 0.3)
            return c + (math.cos(a) * math.cos(b) * 5.3 * q + 0.3 * math.sin(b), math.sin(a) * math.cos(b) * 4.9 * q, math.sin(b) * 5.6 - tip)

        sheet(f"{p}_pad{k}", at, 13, 5, ("steelD", "steel", "steelL")[k], 0.42, bevel=0.12, angle=12)
        strand(f"{p}_padRim{k}", [at(u, 1.0) for u in np.linspace(0, 1, 13)], [0.3] * 3, [0.3] * 3, "brass", n=6, k=25)
        strand(f"{p}_padGlow{k}", [at(u, 0.86) * 0.96 + c * 0.04 + (0, 0, -0.5) for u in np.linspace(0.08, 0.92, 11)], [0.16] * 3, [0.16] * 3, "glow", n=4, k=21)
        for j in range(7):
            q = at(0.14 + j * 0.12, 0.72)
            lathe(f"{p}_padRivet{k}{j}", [(0.0, -0.1), (0.2, 0), (0.17, 0.12), (0.0, 0.17)], q + (q - c) / np.linalg.norm(q - c) * 0.05, q - c, "brass", n=6)
    e = c + (0.6, -5.6, 1.7)
    ax = Vector((0.12, -1, 0.1)).normalized()
    lathe(p + "_emblem", [(0.0, -0.6), (1.5, -0.6), (1.75, 0.0), (1.8, 0.3), (1.6, 0.5), (1.3, 0.5), (1.2, 0.3), (0.0, 0.28)], e, ax, "brass", n=16)
    lathe(p + "_emblemGlow", [(0.0, 0.2), (1.2, 0.26), (1.16, 0.38), (0.0, 0.4)], e, ax, "glow", n=16)
    cut(p + "_emblemHand", pointer(2.9, 1.5), 0.18, e + np.array(ax) * 0.56 + (0, 0, -0.9), (1, 0.12, 0), (0, 0.1, 1), "brass", bevel=0.04)
    for k, (x, y, h) in enumerate(((-2.4, -2.3, 4.2), (-0.1, -2.9, 6.4), (2.2, -1.9, 5.2), (1.6, 2.4, 5.6), (-1.4, 2.6, 6.8))):
        spire(f"{p}_spire{k}", c + (x, y, 4.8 - 0.1 * (x * x + y * y) * 0.5), c + (x + h * 0.42, y, 5.4 + h), 1.6)


def titan_limb(p, sh, el, wr, w):
    # Bras : gaine sombre, vérins, brassard galbé, coude-rouage, avant-bras évasé à ailerons
    sh, el, wr = (np.array(q, float) for q in (sh, el, wr))
    d = (el - sh) / np.linalg.norm(el - sh)
    L = np.linalg.norm(el - sh)
    strand(p + "_sleeve", [sh, (sh + el) / 2, el], [1.7, 1.55, 1.5], [1.7, 1.55, 1.5], "dark", n=8, k=5)
    T, X, Y = frames(np.array([sh, (sh + el) / 2, el]), (0, 1, 0.2))
    for k in range(4):
        a = k * math.pi / 2 + 0.6
        o = X[1] * math.cos(a) * 1.75 + Y[1] * math.sin(a) * 1.75
        lathe(f"{p}_ram{k}", [(0.0, 0), (0.45, 0.05), (0.45, L * 0.45), (0.3, L * 0.48), (0.25, L * 0.86), (0.0, L * 0.88)], sh + o + d * 0.4, d, "copper" if k % 2 else "steelL", n=8)
    strand(p + "_brace", [sh + d * L * 0.34, sh + d * L * 0.52, sh + d * L * 0.74], [2.2, 2.6, 2.1], [2.2, 2.6, 2.1], "steel", n=8, k=4, power=2.6, bevel=0.12, angle=14)
    for k, t in enumerate((0.33, 0.75)):
        torus(f"{p}_braceRim{k}", sh + d * L * t, d, 2.2, 0.24, "brass", n=16)
    n = np.cross(el - sh, wr - el)
    n /= np.linalg.norm(n)
    n = n if n[1] < 0 else -n
    gearwheel(p + "_elbowGear", el + n * 1.7, n, 2.9, 12, 0.7, "brass", spokes=6)
    lathe(p + "_elbow", [(0.0, -2.2), (1.6, -2.2), (1.9, -1.9), (1.9, 1.9), (1.6, 2.35), (1.0, 2.4), (0.9, 2.2), (0.0, 2.2)], el, n, "steelD", n=14)
    lathe(p + "_elbowGlow", [(0.0, 2.1), (0.9, 2.25), (0.8, 2.5), (0.0, 2.65)], el, n, "glowL", n=12)
    b = d - (wr - el) / np.linalg.norm(wr - el)
    b /= np.linalg.norm(b)
    spire(p + "_elbowSpike", el + b * 1.4, el + b * 7.2, 2.4)
    d = (wr - el) / np.linalg.norm(wr - el)
    L = np.linalg.norm(wr - el)
    at = lambda t: el + d * L * t  # noqa: E731
    strand(p + "_fore", [at(0.14), at(0.32), at(0.55), at(0.78), at(0.98)], [w * 0.62, w * 0.98, w, w * 0.9, w * 0.74], [w * 0.62, w * 0.98, w, w * 0.9, w * 0.74], "steel", n=8, k=7, power=2.5, bevel=0.14, angle=14)
    for k, (t, r) in enumerate(((0.2, 0.86), (0.5, 1.04), (0.99, 0.8))):
        torus(f"{p}_foreRim{k}", at(t), d, w * r, 0.3 if k == 2 else 0.24, "brass", n=16)
    for k in range(3):
        torus(f"{p}_foreGlow{k}", at(0.62 + k * 0.1), d, w * (1.0 - k * 0.045), 0.16, "glow", n=16, k=4)
    T, X, Y = frames(np.array([el, wr]), (0, 0, 1))
    # Coques longues par-dessus, puis ailerons vers le coude
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.35
        o = X[0] * math.cos(a) + Y[0] * math.sin(a)
        q = np.cross(d, o)
        strand(f"{p}_scale{k}", [at(0.98) + o * w * 0.86, at(0.6) + o * w * 1.08, at(0.26) + o * w * 1.12, at(-0.08) + o * w * 1.42], [w * 0.36, w * 0.42, w * 0.3, 0.0], [0.24, 0.3, 0.24, 0.0], "steelL", n=6, k=7, up=q, angle=12)
        strand(f"{p}_scaleLine{k}", [at(0.88) + o * (w * 0.92 + 0.26), at(0.6) + o * (w * 1.08 + 0.26), at(0.3) + o * (w * 1.11 + 0.22)], [0.05, 0.14, 0.05], [0.1] * 3, "brass", n=4, k=6, up=q)
    return d


def titan_arms():
    # Gauche : la main écrase le bord de l'arène
    pauldron("ArmL", 0)
    wr = np.array([13.0, -8.0, 2.9])
    titan_limb("ArmL", (14.4, 0.2, 10.6), (19.6, -3.0, 4.6), wr, 2.7)
    c, f = np.array([10.7, -9.7, 2.6]), np.array([-0.82, -0.57, 0.0])
    p = np.array([-0.57, 0.82, 0.0])
    R = Matrix((f, p, (0, 0, 1))).transposed()
    sculpt("ArmL_palm", blend([(slab(c, (1.9, 2.9, 1.15), 0.7, R), 0), (rod(wr, c, 1.9, 1.3), 0.8)]), c - 4.2, c + 4.2, 0.24, "steelD", 420, angle=14)
    top = lambda x, z: (x, 0, z)  # noqa: E731
    _ = top
    sheet("ArmL_backplate", lambda u, v: c + f * (2.0 - 4.4 * v) + p * (u - 0.5) * (5.6 - 1.4 * v) + np.array([0, 0, 1.25 + 0.55 * (1 - abs(2 * u - 1)) + 0.25 * v]), 6, 4, "steelL", 0.35, bevel=0.1, angle=12)
    lathe("ArmL_gem", [(0.0, -0.3), (0.95, -0.2), (1.0, 0.1), (0.8, 0.25), (0.0, 0.2)], c + (0.1, 0.1, 2.0), (0, 0, 1), "brass", n=12)
    lathe("ArmL_gemGlow", [(0.0, 0.15), (0.72, 0.22), (0.5, 0.4), (0.0, 0.48)], c + (0.1, 0.1, 2.0), (0, 0, 1), "glowL", n=12)
    for k, (o, a, L) in enumerate(((-2.2, -16, 4.3), (-0.75, -5, 4.9), (0.75, 5, 4.8), (2.2, 15, 4.2))):
        w = Matrix.Rotation(math.radians(-a), 3, "Z") @ Vector(f)
        b = c + f * 1.7 + p * o + (0, 0, 0.35)
        finger(f"ArmL_f{k}_", b, w + Vector((0, 0, 0.5)), 38, L, 0.78, (0, 0, -1))
        lathe(f"ArmL_kn{k}", [(0.0, -0.8), (0.55, -0.78), (0.82, -0.5), (0.82, 0.5), (0.55, 0.78), (0.0, 0.8)], b, p, "brass", n=10)
    finger("ArmL_t_", c + f * 0.4 - p * 2.7 + (0, 0, 0.1), f * 0.75 - p * 0.75 + np.array([0, 0, 0.35]), 34, 3.6, 0.78, (0, 0, -1))
    # Droit : levé, l'épée prête à tomber
    XF.append(FLIP)
    pauldron("ArmR", 1.0)
    XF.pop()
    g, tip = np.array([-21.2, -9.0, 17.6]), np.array([-8.6, -10.5, 34.4])
    ax = (tip - g) / np.linalg.norm(tip - g)
    h = g + ax * 3.2
    side = np.cross(ax, (0, -1, 0))
    side /= np.linalg.norm(side)
    front = np.cross(side, ax)
    front = front if front[1] < 0 else -front
    wr = h - front * 2.3 - ax * 0.5 + (0.1, 0.6, -1.6)
    titan_limb("ArmR", (-14.4, 0.2, 12.2), (-21.6, -2.4, 11.8), wr, 2.5)
    R = Matrix((side, front, ax)).transposed()
    sculpt("ArmR_palm", blend([(slab(h - front * 1.35, (1.5, 0.95, 2.1), 0.6, R), 0), (rod(wr, h - front * 1.4, 1.7, 1.2), 0.7)]), h - 5, h + 4, 0.24, "steelD", 360, angle=14)
    for k in range(4):
        o = h + ax * (1.55 - k * 1.03)
        P = [o + side * 1.5 - front * 1.2, o + side * 1.75 + front * 0.35, o + side * 0.7 + front * 1.4, o - side * 0.75 + front * 1.2, o - side * 1.2 + front * 0.3]
        strand(f"ArmR_f{k}", P, [0.5] * 3, [0.52, 0.56, 0.5], "steel", n=8, k=9, power=2.6, up=ax, angle=16)
        for j, q in enumerate((P[1], P[2])):
            lathe(f"ArmR_kn{k}{j}", [(0.0, -0.52), (0.5, -0.5), (0.68, -0.3), (0.68, 0.3), (0.5, 0.5), (0.0, 0.52)], q, ax, "brass", n=10)
    strand("ArmR_thumb", [h - side * 1.3 - front * 1.2 + ax * 0.6, h - side * 1.7 + front * 0.3 + ax * 1.3, h - side * 0.5 + front * 1.5 + ax * 1.9], [0.62, 0.6, 0.45], [0.62, 0.6, 0.45], "steel", n=8, k=7, power=2.6, angle=16)
    return g, tip, ax, side, front


def titan_sword(g, tip, ax, side, front):
    # La grande aiguille du monde : fusée filetée, garde en cadran, lame à gouttière allumée
    L = float(np.linalg.norm(tip - g))
    lathe("Sword_grip", [(0.0, -0.2), (0.7, 0.0), *[(0.62 + 0.12 * (k % 2), 0.4 + k * 0.42) for k in range(13)], (0.0, 6.0)], g, ax, "steelD", n=10)
    lathe("Sword_pommel", [(0.0, -1.9), (0.5, -1.7), (1.1, -1.0), (1.15, -0.5), (0.7, 0.1), (0.0, 0.15)], g, ax, "brass", n=10)
    c = g + ax * 6.6
    for s, m in ((1, "a"), (-1, "b")):
        lathe("Sword_dial" + m, [(0.0, 0.0), (2.5, 0.0), (2.75, 0.2), (2.75, 0.6), (2.45, 0.85), (2.1, 0.8), (2.0, 0.5), (0.0, 0.48)], c, front * s, "brass", n=24)
        lathe("Sword_dialFace" + m, [(0.0, 0.45), (2.0, 0.48), (1.96, 0.56), (0.0, 0.57)], c, front * s, "dark", n=24)
        torus("Sword_dialRing" + m, c + front * s * 0.6, front, 1.55, 0.13, "glow", n=24, k=5)
        lathe("Sword_dialHeart" + m, [(0.0, 0.5), (0.9, 0.6), (0.7, 0.95), (0.0, 1.1)], c, front * s, "glowL", n=14)
        for k in range(12):
            t = k * math.pi / 6
            r = ax * math.cos(t) + side * math.sin(t)
            cut(f"Sword_tick{m}{k}", [(-0.09, -0.18), (0.09, -0.18), (0.09, 0.18), (-0.09, 0.18)], 0.16, c + r * 2.28 + front * s * 0.86, np.cross(r, front), r, "brassD", bevel=0)
    for s in (1, -1):
        o = [(0, -0.7), (1.5, -1.0), (2.9, -0.5), (4.2, 0.9), (4.6, 3.0), (3.5, 1.6), (2.3, 0.9), (1.0, 0.8), (0, 0.9)]
        cut(f"Sword_wing{s}", [(s * x, z) for x, z in o], 0.85, c + side * s * 2.3, side, ax, "brass", bevel=0.24)
    B = L - 6.6 - 1.6
    half = [(1.15, 0), (1.35, 0.05), (1.05, 0.1), (1.6, 0.17), (1.25, 0.24), (1.4, 0.5), (1.75, 0.68), (1.3, 0.82), (0.0, 1.0)]
    out = lambda w, z0, z1: [(x * w, B * (z0 + (z1 - z0) * y)) for x, y in half] + [(-x * w, B * (z0 + (z1 - z0) * y)) for x, y in reversed(half[:-1])]  # noqa: E731
    b = c + ax * 1.9
    cut("Sword_edge", out(1.18, 0, 1.03), 0.3, b, side, ax, "glow", bevel=0)
    cut("Sword_blade", out(1.0, 0, 1.0), 1.1, b, side, ax, "steelL", bevel=0.42)
    cut("Sword_inlay", [(x * 0.62, y * 0.8 + B * 0.04) for x, y in out(1.0, 0, 0.9)], 1.24, b, side, ax, "steel", bevel=0.08)
    cut("Sword_fuller", [(0.0, B * 0.04), (0.3, B * 0.12), (0.2, B * 0.5), (0.0, B * 0.76), (-0.2, B * 0.5), (-0.3, B * 0.12)], 1.42, b, side, ax, "glowL", bevel=0)


def titan():
    begin("Titan")
    titan_palette()
    titan_body()
    titan_head()
    titan_halo()
    titan_sword(*titan_arms())
    return count()


def count():
    return sum(len(p.vertices) - 2 for o in COL[0].objects for p in o.data.polygons)


# ── L'arène ─────────────────────────────────────────────────────────────────────────────────────────────────


def arena():
    begin("Arena")
    titan_palette()
    c, R = (0, -17.0, 0), 11.25
    ring = lambda r, d, z: np.array([math.sin(math.radians(d)) * r, c[1] + math.cos(math.radians(d)) * r, z])  # noqa: E731
    # Reliefs du sol presque à fleur (dalles à 0,2) : la caméra d'un joueur rase le sol et ne doit rien trouver devant elle
    # Jante moulurée et crantée, dalles taillées, incrustations
    lathe("Floor_rim", [(0.0, -1.5), (10.6, -1.5), (11.3, -1.25), (11.6, -0.95), (12.05, -0.9), (12.15, -0.55), (11.75, -0.35), (12.0, -0.1), (11.9, 0.16), (11.55, 0.2), (11.4, 0.0), (0.0, 0.0)], c, (0, 0, 1), "brass", n=60, angle=24)
    for k in range(60):
        if k % 5:
            p = ring(12.0, k * 6 + 0.0, -0.72)
            t = math.radians(k * 6)
            cut(f"Floor_stud{k}", [(-0.3, -0.16), (0.3, -0.16), (0.22, 0.16), (-0.22, 0.16)], 0.4, p, (math.cos(t), -math.sin(t), 0), (0, 0, 1), "brassD", bevel=0.05)
    band("Floor_joint", c, 0.1, 11.4, -0.1, 0.16, "dark", n=48)
    for k in range(12):
        band(f"Floor_tileO{k}", c, 7.75, 11.3, 0.0, 0.2, "stone" if k % 2 else "stoneL", k * 30 - 15, k * 30 + 15, n=5, bevel=0.06, gap=0.07)
        band(f"Floor_tileM{k}", c, 4.5, 6.2, 0.0, 0.2, "stoneL" if k % 2 else "stone", k * 30, k * 30 + 30, n=4, bevel=0.05, gap=0.06)
        roman(f"Floor_num{k}_", ROMAN[k], ring(9.6, k * 30, 0.15), 1.75 if k % 3 == 0 else 1.35, k * 30, "glowL" if k % 3 == 0 else "brass", 0.12, flat=True)
        p = ring(4.0, k * 30, 0.2)
        t = math.radians(k * 30)
        cut(f"Floor_inlay{k}", [(0, -0.55), (0.24, 0), (0, 0.55), (-0.24, 0)], 0.1, ring(5.35, k * 30 + 15, 0.165), (math.cos(t + 0.262), -math.sin(t + 0.262), 0), (math.sin(t + 0.262), math.cos(t + 0.262), 0), "brass", bevel=0)
    band("Floor_grooveO", c, 7.4, 7.68, 0.0, 0.2, "brassD", n=48)
    # Piste des minutes : c'est là que s'annonce l'onde de choc, l'anneau orange la cache au repos
    band("Floor_track", c, 6.24, 7.36, 0.0, 0.2, "stoneD", n=60)
    for k in range(60):
        t = math.radians(k * 6)
        w, h = (0.1, 0.42) if k % 5 == 0 else (0.05, 0.24)
        cut(f"Floor_minute{k}", [(-w, -h), (w, -h), (w, h), (-w, h)], 0.08, ring(6.8, k * 6, 0.17), (math.cos(t), -math.sin(t), 0), (math.sin(t), math.cos(t), 0), "brass" if k % 5 == 0 else "brassD", bevel=0)
    band("Floor_disc", c, 1.9, 4.4, 0.0, 0.2, "stone", n=36, bevel=0.05)
    gearwheel("Floor_gear", (0, c[1], 0.11), (0, 0, 1), 3.0, 16, 0.2, "brass", spokes=6, hole=0.76)
    lathe("Floor_heart", [(0.0, 0.1), (1.25, 0.12), (1.2, 0.205), (0.8, 0.225), (0.0, 0.23)], c, (0, 0, 1), "glow", n=24)
    # Bornes tournées, là où elles ne cachent pas le titan
    for k in range(12):
        p = ring(R + 0.45, k * 30 + 15, 0.1)
        if p[1] < c[1] + 1 or abs(p[0]) < 5:
            continue
        lathe(f"Floor_post{k}", [(0.0, 0), (0.62, 0), (0.66, 0.16), (0.42, 0.34), (0.3, 0.5), (0.34, 1.0), (0.5, 1.15), (0.56, 1.3), (0.36, 1.4), (0.0, 1.4)], p, (0, 0, 1), "brassD", n=10)
        lathe(f"Floor_lamp{k}", [(0.0, 1.38), (0.3, 1.4), (0.42, 1.75), (0.26, 2.15), (0.0, 2.4)], p, (0, 0, 1), "glowL", n=6, angle=10)
        for j in range(3):
            t = j * 2.09 + 0.3
            o = np.array([math.cos(t), math.sin(t), 0])
            strand(f"Floor_claw{k}{j}", [p + o * 0.42 + (0, 0, 1.3), p + o * 0.6 + (0, 0, 1.75), p + o * 0.3 + (0, 0, 2.3)], [0.1, 0.09, 0.0], [0.1, 0.09, 0.0], "brass", n=5, k=5)
    # Le rocher qui la porte : une île arrachée
    rnd = random.Random(9)
    P, F = [], []
    prof = [(10.9, -1.4), (10.4, -2.4), (8.8, -3.7), (7.2, -5.6), (4.8, -7.8), (2.6, -10.0), (0.3, -12.4)]
    G = [np.array([(c[0] + math.cos(t) * r * q, c[1] + math.sin(t) * r * q, z + rnd.uniform(-0.6, 0.6) * (i > 0)) for t, q in ((j * 2 * math.pi / 16 + 0.2 * i, 1 + rnd.uniform(-0.13, 0.13) * (i > 0)) for j in range(16))]) for i, (r, z) in enumerate(prof)]
    put("Floor_rock", *rings(G), "stoneD", angle=8, tint=0.09)
    for k in range(14):
        d = k * 25.7
        rock(f"Floor_shard{k}", ring(rnd.uniform(8, 11), d, rnd.uniform(-4.5, -2.6)), (rnd.uniform(0.8, 1.8), rnd.uniform(0.8, 1.6), rnd.uniform(1.4, 3.0)), "stoneD" if k % 2 else "stone", 100 + k)
    # Onde de choc annoncée
    band("Warn_ring", c, 6.55, 7.3, 0.1, 0.115, "warn", n=60)
    band("Warn_hot", c, 6.32, 6.55, 0.1, 0.12, "hot", n=60)
    for k, d in enumerate((-60, -88, -116, -144, -172)):
        p = np.array([7.6, -12.6 + k * 0.25, 0.18])
        for j in range(4):
            t = math.radians(d + rnd.uniform(-26, 26))
            q = p + np.array([math.sin(t), math.cos(t), 0]) * 1.15
            strand(f"Crack_{k}{j}", [p, q], [0.13 - j * 0.028, 0.11 - j * 0.028], [0.05] * 2, "glowL", n=4, k=2, up=(1, 0.3, 0))
            p = q
    # Débris figés : le temps est arrêté
    for k in range(52):
        s = rnd.choice((1, -1))
        x, y, z = s * rnd.uniform(13, 34), rnd.uniform(-22, 14), rnd.uniform(-6, 34)
        if abs(x) < 25 and y > -10 and z < 30:
            x += s * 10
        q = rnd.uniform(0.35, 1.35)
        rock(f"Debris_{k}", (x, y, z), (q, q * rnd.uniform(0.6, 1), q * rnd.uniform(0.6, 1.4)), rnd.choice(("stone", "stoneD", "stoneL", "stone")), k, 13)
    for k, (x, y, z, r, a) in enumerate(((-29, 4, 3, 4.6, (0.25, -1, 0.15)), (30, 8, 25, 5.4, (-0.3, -1, 0.2)), (25, -14, 13, 2.4, (-0.5, -1, -0.3)), (-31, 10, 31, 3.6, (0.4, -1, -0.3)))):
        gearwheel(f"Debris_gear{k}_", (x, y, z), a, r, 14, r * 0.2, "copper" if k % 2 == 0 else "brass", turn=k * 0.3)
    for k in range(5):
        # Morceaux de la couronne et chiffres perdus
        x, z = (-27, 24, -33, 35, -24)[k], (22, 30, 14, 12, 34)[k]
        torus(f"Debris_arc{k}", (x, 0, z), (0.3 * (k - 2), -1, 0.2), 3.4, 0.5, "brass", n=5, k=6, start=0.1 * k, stop=0.1 * k + 0.16)
    # Mer de nuages
    for k in range(64):
        x, y = rnd.uniform(-54, 54), rnd.uniform(-20, 36)
        if abs(x) < 16 and y < 0:
            x += 22 * (1 if x > 0 else -1)
        q, far = rnd.uniform(3.0, 5.6), (y + 20) / 56
        z = -11.5 + far * 6 + rnd.uniform(-1.2, 1.2) + abs(x) * 0.06
        balls = [((x, y, z), q)] + [((x + rnd.uniform(-1.5, 1.5) * q, y + rnd.uniform(-0.6, 0.6) * q, z - rnd.uniform(0.1, 0.45) * q), q * rnd.uniform(0.5, 0.8)) for _ in range(3)]
        puff(f"Cloud_{k}", balls, "cloudL" if k % 3 == 0 else "cloud", k)
    for k, (a, b, n, amp, wd) in enumerate((((-27, 9, 46), (-24, 6, -6), 11, 2.4, 0.62), ((31, 12, 46), (27, 8, -4), 11, 2.4, 0.56), ((-9.6, -12, 42), (-21, 2, 52), 7, 1.7, 0.4), ((17, 2, 22), (24, 6, 44), 9, 1.8, 0.4), ((38, 16, 40), (41, 14, -4), 9, 2.2, 0.44))):
        a, b = np.array(a, float), np.array(b, float)
        bolt(f"Bolt_{k}", a, b, n, amp, wd, 31 + 2 * k)
        for j, t in enumerate((0.32, 0.58)):
            q = a + (b - a) * t
            bolt(f"Bolt_fork{k}{j}", q, q + np.array([7 if (k + j) % 2 else -7, 0, -8 + 2 * j]), 6, 1.2, wd * 0.5, 50 + 2 * k + j)
    return count()


def fighter():
    # Joueur en garde, blocs arrondis d'avatar Roblox (5 unités de haut, réduit dans la scène)
    begin("Fighter")
    for n, col in (("skin", "#FFC79A"), ("leg", "#3A4474"), ("top", "#FF6A2B"), ("hair", "#3A2A33"), ("brass", "#FFC21A")):
        mat(n, col, 0.6)
    mat("glowL", "#36A4FF", emit=2.0)
    lump = lambda n, c, h, r, m, rot=None, t=90: sculpt(n, slab(c, h, r, rot), np.array(c) - np.linalg.norm(h) - 0.1, np.array(c) + np.linalg.norm(h) + 0.1, 0.11, m, t, angle=30)  # noqa: E731
    for s in (1, -1):
        strand(f"leg{s}", [(s * 0.45, 0, 2.1), (s * 0.85, s * 0.45 - 0.25, 1.1), (s * 0.95, s * 0.7, 0.05)], [0.5, 0.48, 0.46], [0.5, 0.48, 0.46], "leg", n=8, k=4, power=4, bevel=0.08)
    lump("torso", (0, -0.15, 2.95), (1.0, 0.55, 1.0), 0.18, "top", Matrix.Rotation(math.radians(10), 4, "X"))
    lump("head", (0, -0.35, 4.5), (0.62, 0.6, 0.62), 0.24, "skin")
    lump("hair", (0, -0.24, 4.95), (0.72, 0.7, 0.4), 0.24, "hair")
    strand("armL", [(1.3, -0.2, 3.7), (1.9, -0.6, 3.1), (2.3, -1.2, 2.6)], [0.45] * 3, [0.45] * 3, "skin", n=8, k=4, power=4, bevel=0.08)
    strand("armR", [(-1.3, -0.2, 3.6), (-2.0, 0.0, 4.2), (-2.4, 0.1, 5.0)], [0.45] * 3, [0.45] * 3, "skin", n=8, k=4, power=4, bevel=0.08)
    strand("guard", [(-3.0, 0.1, 5.05), (-2.45, 0.1, 5.3), (-1.95, 0.1, 5.55)], [0.12, 0.24, 0.12], [0.2] * 3, "brass", n=6, k=5)
    strand("blade", [(-2.45, 0.1, 5.2), (-3.0, 0.5, 7.2), (-3.6, 0.9, 9.2)], [0.3, 0.36, 0.0], [0.1, 0.1, 0.0], "glowL", n=4, k=5, up=(1, 0, 0.3))
