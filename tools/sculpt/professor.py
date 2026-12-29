# Le Professeur Minuit (doc 14 §5), en low-poly lisse. Après kit.py, dans le MÊME espace de noms : professor()
# 26 unités de haut sans les cheveux, il regarde -Y, sa gauche est +X. Aucun rouge.
import math
import random

import numpy as np
from mathutils import Matrix, Vector


def palette():
    mat("coat", "#F6E8CC", 0.8, shade="#9A86A8")
    mat("lining", "#2C3378", 0.7)
    mat("burnt", "#2A2142", 0.9)
    mat("leather", "#33306B", 0.6)
    mat("suit", "#23264A", 0.75)
    mat("brown", "#7A4A2C", 0.6)
    mat("brass", "#F0AE34", 0.32, 0.55, shade="#7A3E14")
    mat("brassD", "#B4711E", 0.4, 0.5, shade="#4A2414")
    mat("steel", "#9AA3C4", 0.36, 0.4, shade="#2A2F62")
    mat("boot", "#6B4433", 0.6, shade="#2E1A38")
    mat("steelD", "#444C78", 0.4, 0.4, shade="#171C44")
    mat("copper", "#D07A3E", 0.35, 0.5)
    mat("skin", "#F3C39A", 0.6, shade="#B0607A")
    mat("skinD", "#C98C78", 0.6, shade="#80486C")
    mat("hair", "#222C66", 0.45)
    mat("hairL", "#4560C8", 0.45)
    mat("tooth", "#FBF4E0", 0.35, shade="#A89AB0")
    mat("white", "#F8FBFF", 0.3, shade="#9AA6D0")
    mat("dark", "#0E1026", 0.5)
    mat("glow", "#1E90FF", emit=2.2)
    mat("glowL", "#6FD6FF", emit=2.6)


def lock(name, a, b, c, w, m, flat=0.45, **k):
    # Mèche : naît épaisse, s'affine en pointe
    strand(name, [a, b, c], [w * 0.75, w, w * 0.8, w * 0.42, 0.0], [w * flat, w * flat * 1.1, w * flat * 0.8, w * flat * 0.4, 0.0], m, n=6, k=8, angle=22, **k)


def pointer(L, W):
    # Aiguille d'horloge ancienne : fût, bague, feuille, pointe
    half = [(0.10, 0), (0.10, 0.20), (0.20, 0.23), (0.20, 0.27), (0.12, 0.30), (0.34, 0.40), (0.50, 0.50), (0.40, 0.60), (0.20, 0.70), (0.11, 0.80), (0.0, 1.0)]
    return [(x * W, y * L) for x, y in half] + [(-x * W, y * L) for x, y in reversed(half[:-1])]


def bolt(name, a, b, n, amp, r, seed):
    rnd = random.Random(seed)
    P = [np.array(a) + (np.array(b) - np.array(a)) * k / n + (np.array([rnd.uniform(-1, 1) for _ in range(3)]) * amp if 0 < k < n else 0) for k in range(n + 1)]
    R, F = [], []
    for i in range(n):
        d = P[i + 1] - P[i]
        x = np.cross(d, (0.2, 1, 0.1))
        x /= np.linalg.norm(x)
        y = np.cross(d, x)
        y /= np.linalg.norm(y)
        r0, r1 = r * (1 - 0.8 * i / n), r * (1 - 0.8 * (i + 1) / n)
        s = len(R)
        for p, q in ((P[i], r0), (P[i + 1], r1)):
            R += [p + x * q, p + y * q, p - x * q, p - y * q]
        F += [(s + j, s + (j + 1) % 4, s + 4 + (j + 1) % 4, s + 4 + j) for j in range(4)] + [(s, s + 1, s + 2, s + 3), (s + 4, s + 5, s + 6, s + 7)]
    put(name, R, F, "glowL" if seed % 2 else "glow")


def head():
    XF.append(moved((0, -0.7, 23.1), (7, 4, -9), 1.02))
    skull = [
        (ball((0, 0.4, 0.95), (1.8, 2.15, 1.85)), 0),
        (ball((0, -0.35, -0.35), (1.5, 1.6, 1.95)), 0.5),
        (slab((0, -0.55, -1.75), (1.12, 1.15, 0.6), 0.4), 0.4),
        (ball((0, -1.72, -2.25), (0.58, 0.45, 0.42)), 0.3),
        (rod((0, 0.4, -1.8), (0, 1.0, -4.2), 1.0, 1.15), 0.3),
        *mirror([
            (ball((1.2, -1.2, -0.3), (0.52, 0.5, 0.33)), 0.28),
            (rod((0.12, -1.86, 0.55), (1.4, -1.32, 1.0), 0.27, 0.22), 0.2),
            (rod((1.32, -0.55, -1.1), (1.05, -0.95, -2.0), 0.3, 0.3), 0.3),
            (ball((1.72, 0.35, -0.1), (0.22, 0.5, 0.68)), 0.1),
        ]),
        *[(q[0], q[1], -1) for q in mirror([
            (ball((0.76, -2.0, 0.12), (0.56, 0.52, 0.4)), 0.16),
            (ball((1.62, -1.35, -1.25), (0.36, 0.62, 0.5)), 0.35),
            (ball((1.95, 0.25, -0.1), (0.16, 0.28, 0.42)), 0.08),
            (rod((0.45, -2.12, -0.62), (1.18, -1.72, -1.1), 0.05, 0.07), 0.12),
        ])],
        (rod((0, -1.85, 0.42), (0, -2.55, -0.32), 0.19, 0.27), 0.18),
        (rod((0, -2.55, -0.32), (0, -2.62, -0.72), 0.27, 0.16), 0.12),
        *mirror([(ball((0.27, -2.22, -0.6), (0.17, 0.24, 0.15)), 0.1)]),
        # Bouche : un sourire creusé d'une joue à l'autre, puis deux lèvres fines
        *[(q[0], q[1], -1) for q in mirror([(rod((0, -2.05, -1.36), (0.62, -1.9, -1.24), 0.3, 0.27), 0.05), (rod((0.62, -1.9, -1.24), (1.12, -1.4, -0.92), 0.27, 0.08), 0.05)])],
    ]
    f = blend(skull)
    sculpt("Head_skin", f, (-2.2, -3.1, -4.2), (2.2, 2.8, 3.0), 0.085, "skin", 2300, sym=True, angle=20)
    # Denture : une arche, chaque dent un peu différente
    smile = lambda t: np.array([1.0 * math.sin(t * 1.25), -1.02 - 0.82 * math.cos(t * 1.05), -1.36 + 0.42 * abs(t) ** 1.8])  # noqa: E731
    for row, (z, h) in enumerate(((0.13, 0.27), (-0.16, 0.22))):
        for k in range(10):
            t = (k - 4.5) / 4.9
            p, q = smile(t - 0.095), smile(t + 0.095)
            mid = (p + q) / 2
            u = (q - p) / np.linalg.norm(q - p)
            s = 1 - 0.45 * abs(t) ** 2
            w = np.linalg.norm(q - p) * 0.47
            hh = h * s * (1.0 if k % 3 else 1.1) / 2
            sg = 1 if row == 0 else -1
            cut(f"Head_tooth{row}{k}", [(-w, sg * hh), (-w * 0.82, -sg * hh), (w * 0.82, -sg * hh), (w, sg * hh)], 0.22, mid + np.array([0, 0, z * s]), u, (0, 0, 1), "tooth", bevel=0.035, tint=0.02)
    strand("Head_mouth", [smile(t) + np.array([0, 0.32, 0]) for t in (-1, -0.5, 0, 0.5, 1)], [0.1, 0.36, 0.4, 0.36, 0.1], [0.1] * 5, "dark", n=6, k=11)
    # Œil fou : globe, iris allumé, pupille minuscule, paupières tendues
    e = Vector((0.76, -1.5, 0.12))
    sculpt("Head_eye", ball(e, 0.47), e - Vector((0.6,) * 3), e + Vector((0.6,) * 3), 0.07, "white", 260, angle=60, tint=0.0)
    look = Vector((-0.12, -1, -0.02)).normalized()
    lathe("Head_iris", [(0.0, 0.0), (0.2, 0.0), (0.2, 0.03), (0.0, 0.05)], e + look * 0.45, look, "glow", n=14)
    lathe("Head_pupil", [(0.0, 0.0), (0.085, 0.0), (0.085, 0.03), (0.0, 0.04)], e + look * 0.5, look, "dark", n=10)
    for s, (za, zb) in ((1, (0.3, 0.5)), (-1, (-0.3, -0.24))):
        strand(f"Head_lid{s}", [(0.26, -1.86, 0.12 + za * 0.55), (0.74, -2.03, 0.12 + (za + zb) / 2 * 1.1), (1.26, -1.68, 0.12 + zb * 0.75)], [0.05, 0.1, 0.05], [0.08, 0.12, 0.08], "skinD", n=6, k=8)
    # Sourcils en lames
    for s in (1, -1):
        up = 0.18 if s > 0 else 0.0
        lock(f"Head_brow{s}", (s * 0.16, -2.24, 0.5), (s * 0.9, -1.98, 0.92 + up), (s * 1.95, -1.15, 1.5 + up), 0.2, "hair", 0.8)
    # Lunette de laiton : bague tournée, molette crantée, iris d'acier, verre bombé
    c, d = Vector((-0.78, -1.62, 0.14)), Vector((-0.16, -1, -0.03)).normalized()
    lathe("Head_scope0", [(0.6, -0.1), (0.78, 0.0), (0.78, 0.18), (0.68, 0.24), (0.68, 0.42), (0.8, 0.48), (0.84, 0.62), (0.76, 0.72), (0.6, 0.72), (0.56, 0.56), (0.0, 0.5)], c, d, "brass", n=20)
    lathe("Head_scopeCone", [(0.0, 0.4), (0.6, 0.45), (0.6, 0.71), (0.56, 0.66), (0.32, 0.58), (0.0, 0.57)], c, d, "dark", n=18)
    lathe("Head_scopeLens", [(0.36, 0.56), (0.34, 0.64), (0.2, 0.74), (0.0, 0.78)], c, d, "glowL", n=12)
    torus("Head_scopeRing", c + d * 0.7, d, 0.5, 0.04, "glow", n=20, k=5)
    x = d.orthogonal().normalized()
    y = d.cross(x)
    for k in range(6):
        a = k * math.pi / 3 + 0.3
        q = x * math.cos(a) + y * math.sin(a)
        strand(f"Head_iris{k}", [c + d * 0.6 + q * 0.3, c + d * 0.72 + q * 0.58], [0.035, 0.05], [0.03, 0.04], "brassD", n=4, k=2, up=d)
    for k in range(10):
        a = k * math.pi / 5
        r = x * math.cos(a) + y * math.sin(a)
        lathe(f"Head_knurl{k}", [(0.07, 0), (0.07, 0.17), (0.03, 0.2)], c + d * 0.23 + r * 0.7, d, "brassD", n=6)
    strand("Head_strap", [(-1.35, -1.3, 0.3), (-1.95, 0.2, 0.36), (-1.5, 1.9, 0.6), (0, 2.6, 0.75), (1.5, 1.9, 0.8), (1.85, 0.4, 1.0)], [0.17] * 3, [0.08] * 3, "brown", n=6, k=24, power=4)
    strand("Head_strapTop", [land(f, (x_, -4, z_), (0, 1, 0)) for x_, z_ in ((-0.72, 0.8), (-0.62, 1.2), (-0.5, 1.6), (-0.4, 2.0))], [0.15] * 3, [0.08] * 3, "brown", n=6, k=8, power=4, up=(1, 0, 0))
    # Cicatrice de foudre : de la lunette à la mâchoire, avec deux branches
    for k, q in enumerate((((-1.2, -0.5), (-1.42, -0.85), (-1.2, -1.2), (-1.36, -1.6), (-1.02, -2.05)), ((-1.42, -0.85), (-1.56, -1.05)), ((-1.3, -1.45), (-1.0, -1.72)))):
        P = []
        for j in range(len(q) - 1):
            for t in (0, 0.34, 0.67):
                P.append(land(f, (q[j][0] + (q[j + 1][0] - q[j][0]) * t, -4, q[j][1] + (q[j + 1][1] - q[j][1]) * t), (0.12, 1, 0)))
        P.append(land(f, (q[-1][0], -4, q[-1][1]), (0.12, 1, 0)))
        strand(f"Head_scar{k}", P, [0.06, 0.075, 0.06, 0.02], [0.05, 0.05, 0.04, 0.02], "glow", n=4, k=len(P), up=(0, 1, 0))
    # Cheveux : calotte puis mèches, couchées en arrière et vers sa gauche par le vent
    cap = blend([(ball((0, 0.55, 1.15), (1.92, 2.2, 1.85)), 0), (ball((0, -1.9, 0.4), (2.6, 1.5, 1.25)), 0.15, -1), (slab((0, -0.6, -1.6), (3, 1.9, 2.0), 0.2), 0.2, -1)])
    sculpt("Head_cap", cap, (-2.3, -2.2, -1.2), (2.3, 3.1, 3.3), 0.11, "hair", 420, angle=20)
    # Grandes pointes en éventail, poussées vers sa gauche : (racine), (pointe), largeur à la base
    spikes = (
        ((-1.45, -0.75, 1.55), (-3.3, 0.6, 3.5), 0.62), ((-1.05, -1.1, 1.95), (-2.35, -0.3, 5.0), 0.7), ((-0.45, -1.4, 2.1), (-0.75, -1.1, 5.7), 0.74),
        ((0.25, -1.45, 2.1), (1.25, -1.5, 6.6), 0.8), ((0.9, -1.15, 1.95), (3.1, -0.9, 5.3), 0.74), ((1.45, -0.7, 1.55), (4.1, 0.3, 3.7), 0.64),
        ((-1.4, 0.3, 1.9), (-3.0, 2.0, 4.4), 0.8), ((-0.7, -0.1, 2.6), (-1.5, 1.4, 6.2), 0.86), ((0.2, -0.2, 2.75), (0.7, 1.2, 7.2), 0.9), ((1.0, 0.0, 2.45), (2.9, 1.3, 6.4), 0.86), ((1.5, 0.4, 1.8), (4.4, 2.1, 4.9), 0.78),
        ((-0.9, 1.4, 2.2), (-1.7, 4.2, 4.2), 0.9), ((0.2, 1.5, 2.4), (0.9, 4.6, 5.2), 0.95), ((1.2, 1.4, 2.0), (3.3, 4.0, 4.0), 0.88),
        ((-1.5, 1.2, 0.8), (-2.9, 3.2, 1.9), 0.7), ((-0.6, 2.2, 0.8), (-1.0, 4.9, 1.9), 0.8), ((0.6, 2.2, 0.8), (1.6, 5.0, 2.0), 0.8), ((1.5, 1.2, 0.8), (3.6, 3.2, 2.1), 0.7),
    )
    for k, (q, e, w) in enumerate(spikes):
        q, e = np.array(q), np.array(e)
        d_ = e - q
        out_ = np.array([d_[0] * 0.25 - 0.16, 0.0, 0.0]) * 0.55 + np.array([0, -0.1, 0.07]) * np.linalg.norm(d_)
        hook = np.array([0.1, 0.04, -0.03]) * np.linalg.norm(d_)
        P = [q - d_ * 0.12, q + d_ * 0.3 + out_ * 0.9, q + d_ * 0.68 + out_ * 0.5, e + hook]
        e = e + hook
        strand(f"Head_spike{k}", P, [w * 1.02, w * 0.92, w * 0.68, w * 0.38, 0.0], [w * 0.8, w * 0.72, w * 0.52, w * 0.28, 0.0], "hairL" if k in (3, 6, 9, 13) else "hair", n=5, k=6, angle=10, up=(1, 0, 0))
        if k in (1, 3, 8, 10):
            strand(f"Head_spark{k}", [P[2] + (e - P[2]) * 0.35, P[2] + (e - P[2]) * 0.7, e + (e - P[2]) * 0.16], [0.12, 0.2, 0.0], [0.12, 0.17, 0.0], "glow", n=5, k=4, angle=14, up=(1, 0, 0))
    for k, (q, e, w) in enumerate((
        ((-0.75, -1.35, 2.0), (-1.7, -1.7, 4.3), 0.36), ((-0.1, -1.5, 2.1), (0.15, -2.1, 4.9), 0.36), ((0.6, -1.4, 2.0), (2.1, -2.0, 4.6), 0.38), ((1.2, -1.0, 1.8), (3.5, -1.3, 3.6), 0.34),
        ((-1.25, -0.95, 1.75), (-2.7, -0.9, 3.6), 0.34), ((-1.6, -0.3, 1.3), (-3.2, 0.4, 2.4), 0.4), ((1.65, -0.3, 1.3), (3.9, 0.5, 2.5), 0.42),
    )):
        q, e = np.array(q), np.array(e)
        d_ = e - q
        L = np.linalg.norm(d_)
        strand(f"Head_thin{k}", [q - d_ * 0.15, q + d_ * 0.45 + np.array([-0.05, -0.05, 0.05]) * L, e], [w, w * 0.8, w * 0.5, 0.0], [w * 0.8, w * 0.65, w * 0.4, 0.0], "hairL" if k in (1, 4) else "hair", n=5, k=5, angle=10, up=(1, 0, 0))
    for s in (1, -1):
        for j in range(2):
            lock(f"Head_side{s}{j}", (s * 1.72, -0.35 + 0.5 * j, 1.0), (s * 1.86, -0.65 + 0.45 * j, -0.1), (s * 1.5, -1.05 + 0.4 * j, -1.35 + 0.3 * j), 0.36, "hair", 0.4, up=(0, 1, 0))
    # Bouc effilé et moustache courte
    for k, (x0, x1, z1, w) in enumerate(((0, 0.05, -4.5, 0.42), (-0.28, -0.3, -3.6, 0.27), (0.28, 0.36, -3.7, 0.27))):
        lock(f"Head_goatee{k}", (x0, -1.95, -2.2), (x0 * 1.2, -2.35, -2.95), (x1, -2.15, z1), w, "hair" if k else "hairL", 0.75, up=(1, 0, 0))
    XF.pop()


def torso():
    f = blend([
        (ball((0, 0.2, 17.0), (3.7, 2.15, 2.9)), 0),
        (ball((0, 0.2, 13.6), (2.5, 1.7, 2.2)), 1.2),
        (ball((0, 0.2, 11.6), (2.8, 1.9, 1.5)), 0.7),
        (rod((-3.3, 0.3, 18.6), (3.3, 0.3, 18.6), 1.0), 0.8),
        *mirror([(ball((1.5, -1.1, 17.6), (1.55, 0.95, 1.2)), 0.5)]),
        (rod((0, 0.4, 18.8), (0, 0.4, 20.4), 1.35, 1.2), 0.5),
    ])
    sculpt("Body_vest", f, (-4.8, -2.8, 9.8), (4.8, 3.0, 20.8), 0.2, "leather", 900, sym=True)
    on = lambda x, z, off=0.06: land(f, (x, -6, z), (0, 1, 0)) + np.array([0, -off, 0])  # noqa: E731
    # Plastron croisé : bord en pointe, deux rangs de boutons tournés
    strand("Body_flap", [on(x, z) for x, z in ((-1.9, 18.9), (-1.75, 17.0), (-1.45, 15.2), (-1.2, 13.4), (-0.7, 11.6))], [0.16] * 3, [0.12] * 3, "steelD", n=6, k=16, up=(1, 0, 0))
    for k, z in enumerate((14.9, 13.9, 12.9)):
        for s in (1, -1):
            p = on(s * (1.0 - k * 0.1), z, 0.0)
            lathe(f"Body_button{k}{s}", [(0.24, -0.05), (0.26, 0.08), (0.2, 0.15), (0.1, 0.13), (0.0, 0.17)], p, (0, -1, 0), "brass", n=12)
    # Harnais : deux sangles qui épousent le buste, boucles découpées
    for s in (1, -1):
        P = [on(s * x, z, 0.08) for x, z in ((2.9, 19.2), (2.5, 17.9), (2.0, 16.4), (1.9, 14.8), (2.0, 13.0))]
        strand(f"Body_strap{s}", P, [0.34] * 3, [0.1] * 3, "brown", n=6, k=18, power=4, up=(1, 0, 0))
        p = on(s * 1.92, 14.9, 0.18)
        for k, (w, h, m, o) in enumerate(((0.5, 0.42, "brass", 0), (0.3, 0.22, "brown", -0.06))):
            cut(f"Body_buckle{s}{k}", [(-w, -h), (w, -h), (w, h), (-w, h)], 0.16, p + np.array([0, o, 0]), (1, 0, 0), (0, 0, 1), m, bevel=0.07)
    # Cœur-horloge : lunette tournée, cadran, chiffres, aiguilles
    c = on(0, 17.1, 0.0) + np.array([0, 0.35, 0])
    ax = (0, -1, -0.03)
    lathe("Core_bezel", [(1.3, 0), (1.62, 0.05), (1.7, 0.3), (1.6, 0.5), (1.66, 0.62), (1.55, 0.76), (1.36, 0.78), (1.28, 0.6), (0, 0.55)], c, ax, "brass", n=28)
    lathe("Core_face", [(1.27, 0.57), (1.24, 0.62), (0, 0.63)], c, ax, "dark", n=28)
    torus("Core_ring", c + np.array([0, -0.66, 0]), ax, 0.72, 0.07, "glow", n=24)
    lathe("Core_heart", [(0.42, 0.62), (0.36, 0.72), (0.0, 0.78)], c, ax, "glowL", n=14)
    for k in range(12):
        a = math.radians(k * 30)
        r, t = np.array([math.sin(a), 0, math.cos(a)]), np.array([math.cos(a), 0, -math.sin(a)])
        L, w = (0.15, 0.055) if k % 3 else (0.2, 0.09)
        cut(f"Core_mark{k}", [(-w, -L), (w, -L), (w * 0.7, L), (-w * 0.7, L)], 0.06, c + r * 1.03 + np.array([0, -0.67, 0]), t, r, "glowL", bevel=0)
        lathe(f"Core_screw{k}", [(0.08, 0), (0.08, 0.06), (0.0, 0.09)], c + np.array([math.sin(a + 0.26), 0, math.cos(a + 0.26)]) * 1.46 + np.array([0, -0.76, 0]), ax, "brassD", n=6)
    for k, (deg, L, W, y) in enumerate(((1, 0.85, 0.5, -0.84), (-9, 1.18, 0.36, -0.9))):
        a = math.radians(deg)
        cut(f"Core_hand{k}", pointer(L, W), 0.05, c + np.array([0, y, 0]), (math.cos(a), 0, -math.sin(a)), (math.sin(a), 0, math.cos(a)), "brass" if k == 0 else "white", bevel=0)
    # Ceinture, plaque et sacoches à rabat
    g = lambda r: [(math.sin(t) * 2.72 * r, 0.2 - math.cos(t) * 1.92 * r, 12.0 + 0.12 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 13)]  # noqa: E731
    strand("Belt", g(1.04), [0.46] * 3, [0.16] * 3, "brown", n=6, k=30, power=4)
    cut("Belt_plate", [(-0.8, -0.35), (-0.5, -0.62), (0.5, -0.62), (0.8, -0.35), (0.8, 0.35), (0.5, 0.62), (-0.5, 0.62), (-0.8, 0.35)], 0.24, (0, -1.98, 12.1), (1, 0, 0), (0, 0, 1), "brass", bevel=0.1)
    lathe("Belt_gem", [(0.34, 0), (0.3, 0.12), (0.0, 0.2)], (0, -2.08, 12.1), (0, -1, 0), "glow", n=8)
    for k, (x, a) in enumerate(((1.75, 30), (-1.75, -30), (2.6, 66))):
        R = moved((x, -1.72 if k < 2 else -0.9, 11.45), (0, 0, a))
        XF.append(R)
        sculpt(f"Belt_pouch{k}", slab((0, 0, 0), (0.55, 0.36, 0.66), 0.2), (-0.8, -0.6, -0.9), (0.8, 0.6, 0.9), 0.1, "brown", 90)
        cut(f"Belt_flap{k}", [(-0.62, 0.62), (0.62, 0.62), (0.6, 0.1), (0.0, -0.22), (-0.6, 0.1)], 0.12, (0, -0.4, 0.08), (1, 0, 0), (0, 0, 1), "leather", bevel=0.05)
        lathe(f"Belt_stud{k}", [(0.12, 0), (0.1, 0.08), (0, 0.1)], (0, -0.46, 0.05), (0, -1, 0), "brass", n=8)
        XF.pop()


def legs():
    for s, hip, knee, ank in ((1, (1.45, 0.1, 11.2), (2.75, -1.7, 6.5), (3.3, -0.6, 1.6)), (-1, (-1.45, 0.2, 11.2), (-2.35, -0.7, 6.4), (-3.1, 1.0, 1.6))):
        side = "L" if s > 0 else "R"
        hip, knee, ank = (np.array(q, float) for q in (hip, knee, ank))
        f = blend([(rod(hip, knee, 1.45, 1.02), 0), (ball(hip + (knee - hip) * 0.35 + np.array([s * 0.25, -0.15, 0]), (1.45, 1.4, 1.9)), 0.5), (rod(knee, knee + (ank - knee) * 0.35, 1.02, 1.0), 0.3),
                   *[(rod(knee + (hip - knee) * t + np.array([-1.0, -0.9, 0.18]), knee + (hip - knee) * t + np.array([1.0, -0.9, -0.12]), 0.07), 0.25, -1) for t in (0.14, 0.3)]])
        sculpt(f"Leg{side}_trousers", f, np.minimum(np.minimum(hip, knee), ank) - 2, np.maximum(np.maximum(hip, knee), ank) + 2, 0.2, "suit", 360)
        toe = ank + np.array([s * 0.35, -2.6, -1.0])
        boot = blend([(rod(knee + (ank - knee) * 0.22, ank, 1.32, 0.92), 0), (rod(ank + np.array([0, 0.25, -0.75]), toe, 0.85, 0.72), 0.45), (ball(toe + np.array([0, 0.1, -0.02]), (0.88, 0.95, 0.62)), 0.3), (slab((ank[0], ank[1], -1.0), (6, 6, 1.02), 0.02), 0.03, -1)])
        lo, hi = np.minimum(knee, toe) - 1.6, np.maximum(knee, ank) + 1.6
        lo[2] = -0.3
        sculpt(f"Leg{side}_boot", boot, lo, hi, 0.13, "boot", 520, angle=30)
        cp = toe + np.array([0, -0.12, 0.02])
        sculpt(f"Leg{side}_toecap", blend([(ball(cp, (0.98, 0.98, 0.72)), 0), (slab(cp + np.array([0, 1.35, 0]), (3, 1.1, 3), 0.05), 0.05, -1), (slab((cp[0], cp[1], -1.0), (6, 6, 1.02), 0.02), 0.03, -1)]), cp - 1.3, cp + 1.3, 0.1, "steelD", 80, angle=10)
        for h in (0.25, 1.05):
            torus(f"Leg{side}_bootStrap{int(h * 100)}", ank + np.array([0, 0.05, h - 0.35]), (0, 0.25, 1), 1.02 + 0.06 * h, 0.15, "brown", n=14, k=5)
            cut(f"Leg{side}_bootBuckle{int(h * 100)}", [(-0.26, -0.22), (0.26, -0.22), (0.26, 0.22), (-0.26, 0.22)], 0.14, ank + np.array([s * 1.05, -0.35, h - 0.35]), (0, 1, 0), (0, 0, 1), "brass", bevel=0.05)
        # Semelle : l'empreinte du pied, avec un talon
        d = toe - ank
        d[2] = 0
        d /= np.linalg.norm(d)
        r = np.array([-d[1], d[0], 0])
        out = [(-0.75, -0.95), (0.75, -0.95), (0.86, 0.2), (1.0, 2.0), (0.8, 3.1), (0.0, 3.55), (-0.8, 3.1), (-1.0, 2.0), (-0.86, 0.2)]
        cut(f"Leg{side}_sole", out, 0.36, (ank[0], ank[1], 0.18), -r, d, "dark", bevel=0.08)
        # Jambière galbée et genouillère, en coques
        ax = knee - ank
        ax /= np.linalg.norm(ax)
        fr = np.array([0, -1.0, 0]) + ax * ax[1]
        fr /= np.linalg.norm(fr)
        sd = np.cross(ax, fr)

        def guard(u, v, base=ank, ax=ax, fr=fr, sd=sd, knee=knee):
            a = (u - 0.5) * 2.2 * (1 - 0.35 * v) * (0.72 + 0.28 * math.sin(v * math.pi))
            R = 1.12 + 0.38 * math.sin(min(1, v * 1.15) * math.pi * 0.8) + 0.14 * math.cos(a * 1.4)
            return base + ax * (0.35 + v * 3.9 + 0.35 * math.cos(a * 1.5) * v) + (fr * math.cos(a) + sd * math.sin(a)) * R

        sheet(f"Leg{side}_guard", guard, 7, 5, "steel", 0.18, bevel=0.07, angle=12)
        strand(f"Leg{side}_guardLine", [guard(0.5, v) + fr * 0.06 for v in (0.1, 0.35, 0.6, 0.85)], [0.1, 0.13, 0.1], [0.07] * 3, "glow", n=4, k=8, up=sd)
        strand(f"Leg{side}_guardRim", [guard(u, 1.0) for u in (0, 0.25, 0.5, 0.75, 1)], [0.13] * 3, [0.13] * 3, "brass", n=6, k=11)

        def cap(u, v, k=knee, ax=ax, fr=fr, sd=sd):
            a, b = (u - 0.5) * 2.1 * math.cos((v - 0.5) * 1.9), (v - 0.5) * 1.8
            return k + (fr * math.cos(a) * math.cos(b) + sd * math.sin(a) + ax * math.sin(b) * 1.05) * 1.24 + ax * 0.1

        sheet(f"Leg{side}_knee", cap, 6, 5, "brass", 0.2, bevel=0.06, angle=12)
        torus(f"Leg{side}_kneeRim", knee + fr * 0.55, fr, 1.02, 0.12, "brassD", n=14, k=5)
        for t in (0.42, 0.78):
            c = ank + (knee - ank) * t
            torus(f"Leg{side}_strap{int(t * 100)}", c, ax, 1.12 + 0.24 * t, 0.13, "brown", n=16, k=6)


def coat():
    rnd = random.Random(5)
    N = 37 if LOW[0] else 53
    jag = [rnd.uniform(-0.55, 0.45) + (0.75 if k % 5 == 0 else -0.2) for k in range(N)]
    wide = lambda v, y: float(np.interp(v, (0, 0.05, 0.12, 0.26, 0.42, 0.62, 0.82, 1), y))  # noqa: E731

    def body(u, v):
        op = math.radians(float(np.interp(v, (0, 0.12, 0.42, 0.7, 1), (34, 36, 40, 50, 68))))
        a = op + (2 * math.pi - 2 * op) * u
        w = max(0.0, (v - 0.4) / 0.6)
        rx, ry = wide(v, (2.0, 3.1, 4.15, 3.95, 3.05, 3.9, 5.0, 6.0)), wide(v, (1.5, 1.9, 2.35, 2.55, 2.2, 2.9, 3.7, 4.5))
        fold = 1 + w * 0.16 * math.sin(a * 9 + 1.5 * v) + w * 0.06 * math.sin(a * 17 + 2)
        hem = 3.6 + jag[min(N - 1, round(u * (N - 1)))] * 0.9 - 0.9 * math.cos(a) * 0.6
        z = 20.1 + (hem - 20.1) * v
        z -= 0.75 * abs(math.sin(a)) * float(np.interp(v, (0, 0.12, 0.3), (0.2, 1, 0)))
        gust = w * w
        return (math.sin(a) * rx * fold + gust * (1.9 + 1.2 * math.sin(a)), 0.25 - math.cos(a) * ry * fold + gust * 1.5, z + gust * 1.5 * max(0, math.sin(a)))

    sheet("Coat", body, N, 12 if LOW[0] else 21, ["coat", "lining", "burnt", "burnt"], 0.2, index=lambda u, v: 2 if v > 0.9 + 0.05 * math.sin(u * 40) else 0, angle=26, tint=0.03)
    for u in (0.0, 1.0):
        strand(f"Coat_trim{int(u)}", [np.array(body(u, v)) for v in np.linspace(0.24, 0.93, 12)], [0.17] * 3, [0.17] * 3, "brass", n=6, k=26)
    # Revers taillés en pointe
    for s in (1, -1):
        out = [(0, 0), (1.35, 1.0), (1.25, 1.75), (1.95, 1.75), (1.3, 4.6), (0.2, 5.4)]
        cut(f"Coat_lapel{s}", [(s * x, y) for x, y in out], 0.2, (s * 1.75, -2.12, 14.1), (1, 0.28 * s, 0), (0.05 * s, 0.09, 1), "lining", bevel=0.06)
        strand(f"Coat_lapelTrim{s}", [(s * (1.75 + x), -2.36 + 0.28 * x + 0.09 * y, 14.1 + y) for x, y in ((0, 0), (1.35, 1.0), (1.25, 1.75), (1.95, 1.75), (1.3, 4.6))], [0.09] * 3, [0.09] * 3, "brass", n=5, k=17)

    # Col immense : il monte derrière la tête et finit en deux cornes de tissu
    def collar(u, v):
        a = math.radians(42) + (2 * math.pi - math.radians(84)) * u
        t = abs(u - 0.5) * 2
        tall = 3.5 + 2.7 * math.exp(-(((t - 0.62) / 0.2) ** 2)) - 1.9 * max(0, t - 0.8) * 5
        r = 1 + v * (0.62 + 0.25 * math.exp(-(((t - 0.62) / 0.25) ** 2))) - 0.12 * math.sin(v * math.pi)
        return (math.sin(a) * 2.05 * r, 0.3 - math.cos(a) * 1.6 * r, 19.5 + tall * v)

    sheet("Collar", collar, 23 if LOW[0] else 31, 5 if LOW[0] else 8, ["coat", "lining"], 0.18, angle=26, tint=0.03)
    strand("Collar_trim", [collar(u, 1.0) for u in np.linspace(0, 1, 23)], [0.13] * 3, [0.13] * 3, "brass", n=6, k=58)
    # Bobines dorsales, tournées, fil de cuivre
    for s in (1, -1):
        ax = Vector((s * 0.42, 0.35, 1)).normalized()
        o = Vector((s * 1.9, 2.9, 18.6))
        lathe(f"Coil{s}", [(0.9, 0), (1.0, 0.25), (0.8, 0.5), (0.55, 0.6), (0.5, 4.2), (0.72, 4.35), (0.8, 4.6), (0.5, 4.85), (0.25, 4.95), (0.2, 5.4)], o, ax, "brassD", n=16)
        for k in range(8):
            torus(f"Coil{s}_w{k}", o + ax * (0.95 + k * 0.4), ax, 0.72, 0.17, "copper", n=12, k=5)
        c = o + ax * 5.9
        sculpt(f"Coil{s}_orb", ball(c, 0.68), c - Vector((0.9,) * 3), c + Vector((0.9,) * 3), 0.14, "glowL", 150, angle=60)
        torus(f"Coil{s}_halo", c, ax, 0.98, 0.09, "brass", n=20)
        bolt(f"Coil{s}_arc", c, c + Vector((s * 1.5, -0.3, 2.3)), 6, 0.35, 0.12, 20 + s)
    sculpt("Pack", blend([(slab((0, 3.2, 16.6), (2.3, 1.0, 2.6), 0.6), 0), (slab((0, 4.1, 16.6), (1.2, 0.5, 1.7), 0.35), 0.2)]), (-2.8, 1.8, 13.6), (2.8, 5.0, 19.6), 0.2, "steelD", 260)


def finger(name, base, way, bend, L, w, palm):
    # Trois phalanges d'acier, jointures de laiton, griffe courbe. `palm` : vers où le doigt se replie
    p, d, b = Vector(base), Vector(way).normalized(), Vector(palm).normalized()
    ax = d.cross(b).normalized()
    for k, (l, t) in enumerate(((0.42, 1.0), (0.32, 0.9), (0.42, 0.8))):
        q = p + d * (L * l)
        if k < 2:
            strand(f"{name}{k}", [p, p + (q - p) * 0.5 - b * w * 0.18, q], [w * t * 0.95, w * t, w * t * 0.86], [w * t * 0.8, w * t * 0.92, w * t * 0.7], "steel", n=8, k=5, power=3, up=ax)
            lathe(f"{name}j{k}", [(w * 0.62, -w * 0.95), (w * 0.78, -w * 0.7), (w * 0.78, w * 0.7), (w * 0.62, w * 0.95)], q, ax, "brass", n=10)
        else:
            e = p + d * (L * l * 1.5) + b * (L * 0.34)
            strand(f"{name}claw", [p - d * 0.05, p + d * (L * l * 0.8) + b * (L * 0.02), e], [w * 0.8, w * 0.72, w * 0.4, 0.0], [w * 0.95, w * 0.8, w * 0.42, 0.0], "brass", n=6, k=8, up=ax)
        p = q
        d = (Matrix.Rotation(math.radians(bend), 3, ax) @ d).normalized()


def gauntlet():
    XF.append(Matrix.Translation((-3.6, 0.3, 18.4)) @ Matrix.Scale(1.14, 4) @ Matrix.Translation((3.6, -0.3, -18.4)))
    sh, el, wr = (np.array(q, float) for q in ((-3.9, 0.3, 18.5), (-7.0, 1.3, 15.2), (-7.7, -2.7, 16.9)))
    # Épaule : trois lames qui se recouvrent, bord de laiton
    for k in range(3):
        c, R = np.array([-3.7 - k * 0.42, 0.25, 18.15 - k * 0.62]), (2.15 - k * 0.12, 2.35 - k * 0.14, 1.95 - k * 0.1)

        def pad(u, v, c=c, R=R, k=k):
            a, b = math.radians(-78 + 156 * u), math.radians(82 - (74 + 8 * k) * v)
            dip = 0.3 * math.cos(a) * v * v
            return (c[0] - math.cos(a) * math.cos(b) * R[0] * 1.04, c[1] - math.sin(a) * math.cos(b) * R[1], c[2] + math.sin(b) * R[2] - dip)

        sheet(f"Pad{k}", pad, 9, 5, "steel" if k != 1 else "steelD", 0.19, bevel=0.07, angle=12)
        strand(f"Pad{k}_rim", [pad(u, 1.0) for u in np.linspace(0, 1, 11)], [0.14] * 3, [0.14] * 3, "brass", n=6, k=22)
    for k, (y, L) in enumerate(((-0.9, 2.5), (0.35, 3.3), (1.55, 2.5))):
        b = np.array([-4.3, y, 19.9 - abs(y - 0.35) * 0.2])
        strand(f"Pad_horn{k}", [b, b + np.array([-0.55, 0, L * 0.5]), b + np.array([-1.9, 0.2, L])], [0.36, 0.33, 0.2, 0.0], [0.36, 0.33, 0.2, 0.0], "brass", n=6, k=8)
        torus(f"Pad_hornRing{k}", b + np.array([-0.05, 0, 0.12]), (-0.3, 0, 1), 0.4, 0.1, "brassD", n=12)
    # Bras : gaine souple, deux vérins, coude tourné
    strand("ArmR_sleeve", [sh, (sh + el) / 2 + np.array([-0.1, 0.2, 0.15]), el], [1.15, 1.05, 0.95, 1.0, 0.9], [1.15, 1.05, 0.95, 1.0, 0.9], "suit", n=10, k=9)
    for s in (1, -1):
        o = np.array([0.35, -0.95 * s, 0.35])
        a, b = sh + o + np.array([-0.6, 0, -0.6]), el + o * 0.9
        lathe(f"ArmR_ram{s}", [(0.3, 0), (0.32, 0.1), (0.32, 1.9), (0.22, 2.0), (0.15, 2.05), (0.15, 3.3), (0.26, 3.4), (0.26, 3.6)], a, b - a, "copper", n=10)
    ax = np.cross(el - sh, wr - el)
    ax /= np.linalg.norm(ax)
    lathe("ArmR_elbow", [(0.0, -1.35), (0.7, -1.32), (0.85, -1.15), (1.15, -1.05), (1.2, -0.8), (1.0, -0.65), (1.0, 0.65), (1.2, 0.8), (1.15, 1.05), (0.85, 1.15), (0.7, 1.32), (0.0, 1.35)], el, ax, "brass", n=18)
    for s in (1, -1):
        lathe(f"ArmR_elbowEye{s}", [(0.5, 1.3), (0.46, 1.42), (0.0, 1.48)], el, ax * s, "glow", n=12)
    # Avant-bras : carénage galbé, ouïes allumées, bobine
    d = (wr - el) / np.linalg.norm(wr - el)
    strand("ArmR_fore", [el + d * 0.6, el + d * 1.8, el + d * 3.2, wr], [1.05, 1.62, 1.72, 1.5, 1.2], [1.05, 1.5, 1.6, 1.42, 1.15], "steel", n=8, k=9, power=2.6, bevel=0.07, angle=28)
    for k, t in enumerate((1.35, 3.95)):
        torus(f"ArmR_band{k}", el + d * t, d, 1.62 - 0.12 * k, 0.17, "brass", n=20)
    for k in range(4):
        torus(f"ArmR_wire{k}", el + d * (2.2 + k * 0.36), d, 1.68, 0.13, "copper", n=20)
    side = np.cross(d, (0, 0, 1))
    side /= np.linalg.norm(side)
    top = np.cross(side, d)
    # Aileron d'aiguilles le long du bras
    for k in range(3):
        b = el + d * (1.5 + k * 0.95) - side * -1.5 + top * 0.2
        o = side + top * 0.35 - d * 0.55
        strand(f"ArmR_fin{k}", [b, b + o * 0.7, b + o * (1.9 - k * 0.3) - d * 0.35], [0.42, 0.36, 0.2, 0.0], [0.17, 0.15, 0.1, 0.0], "brass", n=6, k=7, up=d)
    # Main : paume ouverte vers nous, doigts en éventail
    n = np.array([-0.05, -0.93, -0.12])
    up = np.array([-0.12, -0.25, 1.0])
    up /= np.linalg.norm(up)
    rt = np.cross(up, n)
    rt /= np.linalg.norm(rt)
    n = np.cross(rt, up)
    c = wr + np.array([-0.05, -1.15, 1.25])
    R = Matrix((rt, n, up)).transposed()
    palm = blend([(slab(c, (1.22, 0.55, 1.25), 0.45, R), 0), (rod(wr, c - up * 0.5, 1.0, 0.85), 0.5), (ball(c + rt * 0.95 - up * 0.5, (0.62, 0.55, 0.75)), 0.35)])
    sculpt("HandR_palm", palm, c - 2.6, c + 2.6, 0.15, "steelD", 420)
    lathe("HandR_core", [(0.78, 0.4), (0.84, 0.55), (0.72, 0.72), (0.58, 0.72), (0.52, 0.6), (0, 0.58)], c + up * 0.08, n, "brass", n=18)
    lathe("HandR_coreGlow", [(0.5, 0.6), (0.44, 0.72), (0.0, 0.84)], c + up * 0.08, n, "glowL", n=14)
    for k, (x, L, a) in enumerate(((-0.95, 2.5, -20), (-0.34, 3.0, -7), (0.32, 2.95, 6), (0.95, 2.6, 19))):
        a = math.radians(a)
        w = up * math.cos(a) + rt * math.sin(a) - n * 0.12
        finger(f"HandR_f{k}_", c + rt * x + up * 1.15, w, 27, L, 0.4, n)
        lathe(f"HandR_kn{k}", [(0.3, -0.4), (0.42, -0.3), (0.42, 0.3), (0.3, 0.4)], c + rt * x + up * 1.15, rt, "brass", n=10)
    finger("HandR_t_", c + rt * 1.35 - up * 0.45, rt * 0.85 + up * 0.45 + n * 0.35, 24, 2.3, 0.42, n * 0.6 - rt * 0.5 + up * 0.4)
    q = c + n * 1.0
    for k, (x, z) in enumerate(((-0.9, 3.2), (0.1, 3.9), (1.1, 3.1), (0.6, 2.2))):
        bolt(f"HandR_arc{k}", q, c + rt * x * 1.2 + up * z + n * 1.9, 6, 0.3, 0.1, 40 + k)
    for k in range(2):
        strand(f"ArmR_hose{k}", [(-1.6, 3.6, 15.4 + k * 1.2), (-4.0, 4.0, 13.6 + k), (-6.4, 2.8, 13.4 + k * 0.7), tuple(el + d * 1.0 - top * 1.3)], [0.24] * 3, [0.24] * 3, "brown" if k else "suit", n=8, k=16)
    XF.pop()


def scepter():
    a, b = np.array([8.5, -3.6, 0.0]), np.array([7.7, -3.4, 21.4])
    ax = (b - a) / np.linalg.norm(b - a)
    grip = a + ax * 14.6
    # Manche : gaine, coude, revers, poing fermé
    strand("ArmL_sleeve", [(3.3, 0.3, 18.6), (5.2, 0.8, 16.9), (7.0, 0.7, 14.9), (7.75, -0.6, 14.2), (7.95, -1.9, 14.35)], [1.55, 1.42, 1.18, 1.36, 1.22, 1.5, 1.3, 1.28], [1.55, 1.4, 1.2, 1.3, 1.2, 1.45, 1.3, 1.28], "coat", n=10, k=14, angle=26, tint=0.03)
    def pad(u, v):
        a, b = math.radians(-72 + 144 * u), math.radians(80 - 66 * v)
        return (3.55 + math.cos(a) * math.cos(b) * 2.05, 0.35 - math.sin(a) * math.cos(b) * 2.2, 18.25 + math.sin(b) * 1.95 - 0.3 * math.cos(a) * v * v)

    sheet("PadL", pad, 9, 5, "steel", 0.19, bevel=0.07, angle=12)
    strand("PadL_rim", [pad(u, 1.0) for u in np.linspace(0, 1, 11)], [0.14] * 3, [0.14] * 3, "brass", n=6, k=22)
    ga = (0.55, -0.72, 0.42)
    gc = np.array([4.55, -1.0, 19.15])
    teeth = [(R * math.cos(t), R * math.sin(t)) for k in range(10) for R, t in ((0.62, k * 0.6283), (0.82, k * 0.6283 + 0.1), (0.82, k * 0.6283 + 0.3), (0.62, k * 0.6283 + 0.4))]
    gu = Vector(ga).orthogonal().normalized()
    cut("PadL_gear", teeth, 0.24, gc, gu, Vector(ga).normalized().cross(gu), "brass", bevel=0.03)
    lathe("PadL_gem", [(0.36, 0.0), (0.38, 0.16), (0.28, 0.24), (0.0, 0.32)], gc, ga, "glow", n=10)
    chain = curve([(4.3, -1.55, 18.7), (3.4, -2.55, 17.3), (2.2, -2.75, 17.1), (1.75, -2.6, 18.2)], 15)
    for k in range(14):
        torus(f"PadL_chain{k}", (chain[k] + chain[k + 1]) / 2, (0.3, 1, 0.2) if k % 2 else (0.2, 0.2, 1), 0.15, 0.05, "brass", n=8, k=4)
    lathe("ArmL_cuff", [(1.15, -0.3), (1.42, -0.2), (1.62, 0.75), (1.66, 0.95), (1.5, 1.0), (1.2, 0.6)], (7.92, -1.35, 14.3), (0.06, -1, 0.05), "lining", n=16)
    torus("ArmL_cuffRim", (7.97, -2.28, 14.35), (0.06, -1, 0.05), 1.58, 0.12, "brass", n=20)
    hand = [(rod((7.95, -2.0, 14.35), grip + np.array([-0.1, 0.9, 0]), 0.8, 0.78), 0), (slab(grip + np.array([0.05, 0.62, 0]), (0.72, 0.42, 0.95), 0.3), 0.3)]
    for k in range(4):
        o = grip + ax * (0.72 - k * 0.48)
        P = [o + np.array(q) for q in ((0.62, 0.45, 0), (0.78, -0.25, 0), (0.2, -0.72, 0), (-0.45, -0.52, 0))]
        hand += [(rod(P[j], P[j + 1], 0.29, 0.27), 0.05 if j == 0 else 0.03) for j in range(3)]
    hand += [(rod(grip + np.array([-0.62, 0.6, 0.2]), grip + np.array([-0.72, -0.2, 0.75]), 0.32, 0.3), 0.12), (rod(grip + np.array([-0.72, -0.2, 0.75]), grip + np.array([-0.2, -0.75, 1.0]), 0.3, 0.24), 0.06)]
    sculpt("ArmL_hand", blend(hand), grip - 1.9, grip + 2.4, 0.11, "leather", 620)
    # Fût tourné
    L = float(np.linalg.norm(b - a))
    lathe("Staff", [(0.05, 0), (0.42, 0.5), (0.5, 0.8), (0.34, 1.1), (0.34, 1.5), (0.26, 1.7), (0.3, 8.0), (0.24, L * 0.62), (0.28, L - 1.6), (0.24, L)], a, ax, "steelD", n=12)
    for k, (h, r) in enumerate(((1.3, 0.5), (8.2, 0.46), (11.9, 0.44), (17.3, 0.46), (19.6, 0.55))):
        lathe(f"Staff_ring{k}", [(r * 0.6, -0.32), (r, -0.2), (r * 0.78, 0), (r, 0.2), (r * 0.6, 0.32)], a + ax * h, ax, "brass", n=14)
    strand("Staff_line", [a + ax * h + np.array([0, -0.3, 0]) for h in (2.2, 5, 7.6)], [0.06] * 3, [0.05] * 3, "glow", n=4, k=4, up=(1, 0, 0))
    # Tête : deux anneaux croisés, cœur allumé, aiguille ciselée, croissants
    c = b + ax * 1.9
    y = (0.05, -1, 0)
    torus("Staff_dial", c, y, 1.75, 0.2, "brass", n=28, k=8)
    torus("Staff_dial2", c, y, 1.34, 0.09, "glow", n=24)
    torus("Staff_orbit", c, (1, 0.35, 0.25), 1.55, 0.1, "brassD", n=26)
    sculpt("Staff_orb", ball(c, 0.72), c - 0.95, c + 0.95, 0.14, "glowL", 170, angle=60)
    for k in range(12):
        t = math.radians(k * 30)
        r = ax * math.cos(t) + np.array([math.sin(t), 0, 0])
        cut(f"Staff_tick{k}", [(-0.07, -0.13), (0.07, -0.13), (0.07, 0.13), (-0.07, 0.13)], 0.5, c + r * 1.75, np.cross((0, -1, 0), r), r, "brassD", bevel=0.03)
    cut("Staff_blade", pointer(6.6, 2.3), 0.34, c + ax * 1.7, (1, 0, 0.04), ax, "brass", bevel=0.13)
    cut("Staff_bladeGlow", [(0, 0), (0.24, 0.55), (0, 1.3), (-0.24, 0.55)], 0.46, c + ax * 4.45, (1, 0, 0.04), ax, "glow", bevel=0.05)
    for s in (1, -1):
        o = [(0, -0.35), (1.0, -0.55), (1.9, -0.1), (2.45, 0.9), (2.5, 2.1), (2.0, 1.1), (1.35, 0.45), (0.6, 0.2), (0, 0.25)]
        cut(f"Staff_wing{s}", [(s * x, z) for x, z in o], 0.3, c + np.array([s * 1.55, 0, 0.35]), (1, 0, 0.04), ax, "brass", bevel=0.1)


def professor():
    begin("Professor")
    palette()
    for part in (head, torso, legs, coat, gauntlet, scepter):
        part()
    return sum(len(p.vertices) - 2 for o in COL[0].objects for p in o.data.polygons)
