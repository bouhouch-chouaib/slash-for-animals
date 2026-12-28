"""Formes 3D des effets de combat (« jouet 3D », docs/03-art-bible.md §4).

Chaque forme est un petit maillage a facettes, eclairage peint dans les couleurs de sommets (clair / ombre) : le jeu ne
fait que la teinter. Les traits sont des coups de pinceau : des brins cote a cote, de longueurs differentes, sans aucun
contour noir. La fumee est faite de blocs biseautes, sans tenon. Une forme animee est une suite d'etapes (Arc1, Arc2...), affichees l'une
apres l'autre comme un dessin anime. Regles : que des formes geometriques nettes ; ni goutte, ni eclaboussure, ni flaque.

usage : python tools/vfx/toon_meshes.py <dossier de sortie>
  -> ToonMeshes.luau (donnees lues par tools/vfx/build_toon_meshes.luau dans Studio) et une planche toon_meshes.png
"""
import math, random, sys
from pathlib import Path

LIGHT, MID, SHADE = 1.0, 0.8, 0.62


class Mesh:
    def __init__(self):
        self.v, self.f = [], []  # sommets ; faces (i, j, k, clarte)

    def add(self, *p):
        self.v.append(tuple(p))
        return len(self.v) - 1

    def tri(self, a, b, c, tone):
        self.f.append((a, b, c, tone))

    def quad(self, a, b, c, d, tone):
        self.tri(a, b, c, tone)
        self.tri(a, c, d, tone)

    def merge(self, other):
        base = len(self.v)
        self.v += other.v
        self.f += [(a + base, b + base, c + base, t) for a, b, c, t in other.f]
        return self


# --- Coup de pinceau : des brins le long d'un arc, dans le plan XY, autour de l'origine --------------------------------
def lane(m, u0, u1, angle, edges, height, tone, steps, tips=(0.22, 0.14)):
    """Un brin : section en losange, pointu aux deux bouts. edges(u) -> (rayon dehors, rayon dedans)."""
    rows = []
    for i in range(steps + 1):
        v = i / steps
        u = u0 + (u1 - u0) * v
        full = min(1, v / tips[0]) ** 0.8 * min(1, (1 - v) / tips[1]) ** 0.6
        far, near = edges(u)
        mid, half = (far + near) / 2, max((far - near) / 2 * full, 0.0008)
        h = max(height(u) * full, 0.0008)
        c, s = math.cos(angle(u)), math.sin(angle(u))
        rows.append((m.add((mid + half) * c, (mid + half) * s, 0), m.add(mid * c, mid * s, -h),
                     m.add((mid - half) * c, (mid - half) * s, 0), m.add(mid * c, mid * s, h)))
    for r0, r1 in zip(rows, rows[1:]):
        for k, lit in ((0, 1), (1, 0.93), (2, 0.93), (3, 1)):
            m.quad(r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k], tone * lit)


def arc(start, end, wide, lanes=8, ragged=0.42, thick=0.32, radius=1.0, steps=14, head=0.72, seed=4, stray=2):
    """Croissant brosse : plein dehors, effiloche dedans et vers la queue."""
    rng = random.Random(seed)
    m = Mesh()

    def angle(u):
        return math.radians(start + (end - start) * u)

    def width(u):  # queue longue et fine, ventre pres de la tete, pointe seche
        body = (u / head) ** 1.3 if u < head else max(1 - ((u - head) / (1 - head)) ** 2.1, 0)
        return wide * max(body, 0.02)

    sizes = [rng.uniform(0.7, 1.4) for _ in range(lanes)]
    total, at = sum(sizes), 0
    for j, size in enumerate(sizes):
        d = j / max(lanes - 1, 1)
        a, b = at / total, (at + size) / total
        at += size
        b = a + (b - a) * (1.04 if d < 0.45 else rng.uniform(0.62, 0.95))
        u0 = 0 if j == 0 else ragged * d ** 0.7 * rng.uniform(0.45, 1.15)
        u1 = 1 if j == 0 else 1 - 0.2 * d * rng.uniform(0.2, 1)
        rise = 1 - 0.55 * abs((a + b) / 2 - 0.3)
        tone = 1 if d < 0.3 else rng.choice((1, 0.92, 0.84))
        lane(m, u0, u1, angle, lambda u, a=a, b=b: (radius - width(u) * a, radius - width(u) * b),
             lambda u, rise=rise: width(u) * thick / 2 * rise, tone, steps)
    for _ in range(stray):  # brins echappes, juste dehors
        u0 = rng.uniform(0.2, 0.5)
        r, w = radius + wide * rng.uniform(0.1, 0.24), max(wide * 0.05, 0.008)
        lane(m, u0, u0 + rng.uniform(0.2, 0.38), angle, lambda u, r=r, w=w: (r + w / 2, r - w / 2),
             lambda u, w=w: w * 0.4, 1, 8, (0.5, 0.4))
    return m


# --- Etoile d'impact : face a la camera (-Z), eclats en pyramide ------------------------------------------------------
def spikes(count, long, short, seed, jitter=0.35, twist=0.0):
    rng = random.Random(seed)
    tips, valleys = [], []
    for i in range(count):
        a = (i + rng.uniform(-0.22, 0.22)) / count * math.tau + twist
        big = 1 - (jitter if i % 2 else 0) - rng.uniform(0, jitter * 0.4)
        tips.append((a, long * big))
    for i in range(count):
        a0, a1 = tips[i][0], tips[(i + 1) % count][0] + (math.tau if i == count - 1 else 0)
        valleys.append(((a0 + a1) / 2, short * rng.uniform(0.9, 1.1)))
    return tips, valleys


def star(count, long, short, seed, hole=0.0, high=0.16, jitter=0.35, mid=MID, brush=2):
    """Eclat a facettes ; brush : brins fins a cote de chaque pointe, comme un coup de pinceau sec."""
    tips, valleys = spikes(count, long, short, seed, jitter)
    rng = random.Random(seed + 7)
    m = Mesh()

    def at(a, r, z):
        return m.add(math.cos(a) * r, math.sin(a) * r, z)

    for i in range(count):
        (a, r), (v0, s0), (v1, s1) = tips[i], valleys[i - 1], valleys[i]
        tip, left, right = at(a, r, 0), at(v0, s0, 0), at(v1, s1, 0)
        if hole > 0:
            edge = hole * rng.uniform(0.86, 1.14)  # le trou s'ouvre de travers, pas au compas
            heart = at(a, (edge + s0) / 2, -high)
            h0, h1, hm = at(v0, hole, 0), at(v1, hole, 0), at(a, edge, 0)
            m.tri(heart, left, tip, LIGHT)
            m.tri(heart, tip, right, mid)
            m.tri(heart, h0, left, mid)
            m.tri(heart, right, h1, LIGHT)
            m.tri(heart, hm, h0, mid)
            m.tri(heart, h1, hm, mid)
        else:
            heart = at(0, 0, -high)
            m.tri(heart, left, tip, LIGHT)
            m.tri(heart, tip, right, mid)
        for k in range(brush):
            side = (1, -1)[k % 2]
            turn = a + side * rng.uniform(0.09, 0.17)
            r0, r1 = r * rng.uniform(0.6, 0.72), r * rng.uniform(0.84, 1.06)
            needle(m, turn, r0, r1, long * rng.uniform(0.009, 0.018), rng.choice((1, 0.9)))
    # Vue du cote -Z : les faces tournent dans l'autre sens
    m.f = [(a, c, b, t) for a, b, c, t in m.f]
    return m


def needle(m, a, r0, r1, wide, tone, mid=None):
    """Un losange fin, pointe vers l'exterieur."""
    c, s = math.cos(a), math.sin(a)
    belly = r0 + (r1 - r0) * 0.3
    base, tip = m.add(c * r0, s * r0, 0), m.add(c * r1, s * r1, 0)
    left = m.add(c * belly - s * wide, s * belly + c * wide, 0)
    right = m.add(c * belly + s * wide, s * belly - c * wide, 0)
    heart = m.add(c * belly, s * belly, -wide * 0.8)
    dark = tone * (mid or 0.9)
    m.tri(heart, tip, left, tone)
    m.tri(heart, left, base, tone)
    m.tri(heart, right, tip, dark)
    m.tri(heart, base, right, dark)


def slivers(count, inner, outer, wide, seed, jitter=0.35):
    """Les pointes de l'etoile, detachees : chacune se defait en trois brins qui s'envolent."""
    tips, _ = spikes(count, 1, 0.5, seed, jitter)
    rng = random.Random(seed + 3)
    m = Mesh()
    for a, r in tips:
        needle(m, a, inner * r, outer * r, wide * r, LIGHT, 0.74)
        for side in (-1, 1):
            near = inner * r * rng.uniform(1, 1.18)
            needle(m, a + side * wide * rng.uniform(1.3, 1.9), near, near + (outer - inner) * r * rng.uniform(0.4, 0.75),
                   wide * r * 0.32, rng.choice((1, 0.9)))
    m.f = [(a, c, b, t) for a, b, c, t in m.f]
    return m


# --- Onde de choc : anneau a section en losange, dans le plan XY ------------------------------------------------------
def ring(thick, lanes=4, gaps=1, fill=0.94, seed=2, flat=0.7):
    """Anneau brosse : des brins concentriques qui ne commencent ni ne finissent au meme endroit."""
    rng = random.Random(seed)
    m = Mesh()
    for j in range(lanes):
        far = 1 - 2 * thick * j / lanes
        near = far - 2 * thick / lanes * (1.05 if j < lanes - 1 else 0.6)
        turn = rng.uniform(0, math.tau)
        share = fill * (1 if j == 0 else rng.uniform(0.72, 0.98))
        tone = (1, 0.94, 1, 0.88)[j % 4]
        for g in range(gaps):
            a0 = turn + math.tau / gaps * (g + rng.uniform(-0.08, 0.08))
            a1 = a0 + math.tau / gaps * share * rng.uniform(0.9, 1)
            lane(m, 0, 1, lambda u, a0=a0, a1=a1: a0 + (a1 - a0) * u, lambda u, f=far, n=near: (f, n),
                 lambda u: thick * flat * 0.7, tone, max(40 // gaps, 6), (0.1, 0.1) if gaps == 1 else (0.4, 0.4))
    return m


# --- Petits volumes ---------------------------------------------------------------------------------------------------
def block(x, y, z, size, turn, bevel=0.2):
    """Un cube aux aretes cassees : dessus clair, flancs a peine plus sombres. size : (x, y, z)."""
    m = Mesh()
    ct, st = math.cos(turn), math.sin(turn)
    cut = min(size) / 2 * bevel
    corner = {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                full = (sx * size[0] / 2, sy * size[1] / 2, sz * size[2] / 2)
                ids = []
                for axis in range(3):  # le coin, recule sur les deux autres axes
                    p = [full[k] - (0 if k == axis else (sx, sy, sz)[k] * cut) for k in range(3)]
                    ids.append(m.add(x + p[0] * ct + p[2] * st, y + p[1], z - p[0] * st + p[2] * ct))
                corner[sx, sy, sz] = ids

    def face(ids):
        pts = [m.v[i] for i in ids]
        u = [pts[1][k] - pts[0][k] for k in range(3)]
        w = [pts[2][k] - pts[0][k] for k in range(3)]
        n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
        mid = [sum(p[k] for p in pts) / len(pts) - (x, y, z)[k] for k in range(3)]
        if sum(n[k] * mid[k] for k in range(3)) < 0:
            ids = ids[::-1]
            n = [-k for k in n]
        up = n[1] / (math.sqrt(sum(k * k for k in n)) or 1)
        tone = 1 if up > 0.3 else 0.9 if up > -0.3 else 0.8
        for k in range(1, len(ids) - 1):
            m.tri(ids[0], ids[k], ids[k + 1], tone)

    signs = (-1, 1)
    for axis in range(3):
        o1, o2 = [k for k in range(3) if k != axis]
        for s0 in signs:
            loop = []
            for s1, s2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                key = [0, 0, 0]
                key[axis], key[o1], key[o2] = s0, s1, s2
                loop.append(corner[tuple(key)][axis])
            face(loop)
        for s1 in signs:  # les aretes le long de cet axe
            for s2 in signs:
                a, b = [0, 0, 0], [0, 0, 0]
                a[axis], a[o1], a[o2] = -1, s1, s2
                b[axis], b[o1], b[o2] = 1, s1, s2
                face([corner[tuple(a)][o1], corner[tuple(b)][o1], corner[tuple(b)][o2], corner[tuple(a)][o2]])
    for ids in corner.values():
        face(list(ids))
    return m


def puff():
    """Nuage en blocs : un gros coeur et des blocs plus petits, a peine tournes."""
    m = Mesh()
    for x, y, z, wide, high, turn in (
        (0, 0, 0, 0.56, 0.5, 0.1), (0.33, -0.07, 0.06, 0.36, 0.34, -0.15), (-0.33, -0.05, 0.05, 0.4, 0.37, 0.22),
        (0.1, 0.27, 0.04, 0.35, 0.3, 0.3), (-0.15, 0.2, -0.17, 0.33, 0.32, -0.1), (0.13, -0.05, -0.31, 0.35, 0.33, 0.12),
        (0.0, -0.06, 0.32, 0.36, 0.33, -0.25),
    ):
        m.merge(block(x, y, z, (wide, high, wide), turn))
    return m


def spindle(m, x, z, low, high, wide, tone, sides=4, belly=0.38):
    """Un brin allonge le long de Y."""
    top, bottom, mid = m.add(x, high, z), m.add(x, low, z), low + (high - low) * belly
    around = [m.add(x + math.cos(k * math.tau / sides) * wide, mid, z + math.sin(k * math.tau / sides) * wide) for k in range(sides)]
    for k in range(sides):
        a, b = around[k], around[(k + 1) % sides]
        lit = tone * (1, 0.92)[k % 2]
        m.tri(top, b, a, lit)
        m.tri(bottom, a, b, lit)


def shard():
    """Trait de vitesse le long de Y : un brin et deux plus fins."""
    m = Mesh()
    spindle(m, 0, 0, -0.38, 0.62, 0.085, 1)
    spindle(m, 0.1, 0.03, -0.3, 0.3, 0.03, 0.92)
    spindle(m, -0.08, -0.07, -0.12, 0.5, 0.028, 1)
    return m


def wake():
    """Ruban de lumiere derriere la lame, le long de Y : la queue se defait en brins."""
    m = Mesh()
    spindle(m, 0, 0, -0.2, 0.8, 0.34, 1, 6, 0.2)
    rng = random.Random(6)
    for k in range(6):
        a = k / 6 * math.tau
        spindle(m, math.cos(a) * 0.4, math.sin(a) * 0.4, rng.uniform(-0.14, 0), rng.uniform(0.3, 0.75), 0.075, rng.choice((1, 0.93)), 4, 0.25)
    return m


def drill(blades=3, turns=0.55, steps=16):
    """Coiffe d'air autour de la lame en vol : des rubans en helice, pointe vers -Z."""
    m = Mesh()
    for b in range(blades):
        rows = []
        for i in range(steps + 1):
            u = i / steps
            a = b / blades * math.tau + u * turns * math.tau
            r = 0.06 + 0.44 * u ** 0.75
            w = 0.2 * math.sin(math.pi * min(u * 0.95 + 0.05, 1)) ** 0.8
            z = -0.5 + u
            c, s = math.cos(a), math.sin(a)
            rows.append((m.add(c * r, s * r, z), m.add(c * (r + w * 0.12), s * (r + w * 0.12), z + w)))
        for r0, r1 in zip(rows, rows[1:]):
            m.quad(r0[0], r0[1], r1[1], r1[0], LIGHT)
            m.quad(r0[0], r1[0], r1[1], r0[1], MID)
    return m


def flame(phase, sides=5, steps=6):
    """Flamme de dessin anime, pied en y = 0 : une grande langue qui ondule et deux petites. La clarte (1 au pied, 0 a la
    pointe) choisit la teinte dans RAMPS."""
    m = Mesh()
    for x, z, high, wide, late in ((0, 0, 1, 0.27, 0), (0.24, 0.05, 0.56, 0.16, 1.1), (-0.23, -0.04, 0.66, 0.17, 2.3)):
        rows = []
        for i in range(steps):
            u = i / steps
            sway = 0.19 * high * u ** 1.25 * math.sin(phase + late + u * 3.4)
            body = wide * (0.72 + 1.5 * u) if u < 0.22 else wide * 1.05 * (1 - (u - 0.22) / 0.78) ** 0.8
            turn = u * 1.1 + phase * 0.2 + late
            rows.append([m.add(x + sway + math.cos(turn + k * math.tau / sides) * body, u * high,
                               z + math.sin(turn + k * math.tau / sides) * body) for k in range(sides)])
        tip = m.add(x + 0.19 * high * math.sin(phase + late + 3.4), high, z)

        def heat(u, k):
            return round(min(max(1 - u * high * 1.08 + (0.07, -0.05)[k % 2], 0), 1), 2)

        for i, (r0, r1) in enumerate(zip(rows, rows[1:])):
            for k in range(sides):
                n = (k + 1) % sides
                m.quad(r0[k], r1[k], r1[n], r0[n], heat((i + 0.5) / steps, k))
        for k in range(sides):
            m.tri(rows[-1][k], tip, rows[-1][(k + 1) % sides], heat(0.94, k))
    return m


def leaf():
    """Feuille ou petale le long de Y : une losange pliee, epaisse d'un rien."""
    m = Mesh()
    edge = [(0, -0.5), (0.2, -0.16), (0.23, 0.08), (0, 0.5), (-0.23, 0.08), (-0.2, -0.16)]
    rim = [m.add(x, y, 0.09 * abs(x) / 0.23) for x, y in edge]
    front, back = m.add(0, 0, -0.035), m.add(0, 0, 0.03)
    for k in range(6):
        n = (k + 1) % 6
        lit = 1 if k < 3 else 0.82
        m.tri(front, rim[n], rim[k], lit)
        m.tri(back, rim[k], rim[n], lit * 0.88)
    return m


# Formes qui gardent leurs propres couleurs : de la clarte 0 a la clarte 1. Jamais de rouge
RAMPS = {
    "Flame": ((0, "#FFAE30"), (0.35, "#FFCC44"), (0.68, "#FFE884"), (1, "#FFF6CF")),
}


def ramp(name, tone):
    """Couleur (0 a 1) d'une face, ou None si la forme n'a que des clartes."""
    stops = next((r for key, r in RAMPS.items() if name.startswith(key)), None)
    if not stops:
        return None
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if tone <= t1:
            u = max((tone - t0) / (t1 - t0), 0)
            return [((1 - u) * int(c0[k:k + 2], 16) + u * int(c1[k:k + 2], 16)) / 255 for k in (1, 3, 5)]
    return [int(stops[-1][1][k:k + 2], 16) / 255 for k in (1, 3, 5)]


SHAPES = {
    # Coupe : la tete part, le croissant se remplit, s'amincit par l'interieur, puis il n'en reste que des brins
    "Arc1": lambda: arc(70, 170, 0.26, lanes=5, stray=1),
    "Arc2": lambda: arc(10, 205, 0.5, lanes=9),
    "Arc3": lambda: arc(18, 222, 0.42, lanes=8, ragged=0.55),
    "Arc4": lambda: arc(50, 232, 0.26, lanes=5, ragged=0.7),
    "Arc5": lambda: arc(60, 150, 0.06, lanes=2, stray=1).merge(arc(140, 238, 0.09, lanes=3, ragged=0.8, stray=1, seed=9)),
    "ArcCore1": lambda: arc(88, 172, 0.12, lanes=2, thick=0.95, radius=0.985, stray=0),
    "ArcCore2": lambda: arc(40, 206, 0.24, lanes=4, thick=0.75, radius=0.985, stray=0),
    "ArcCore3": lambda: arc(66, 223, 0.17, lanes=3, thick=0.95, radius=0.985, stray=0),
    "ArcCore4": lambda: arc(110, 233, 0.08, lanes=2, thick=1.2, radius=0.985, stray=0),
    # Impact : etoile, puis elle s'ouvre, puis ses pointes s'envolent
    "Star1": lambda: star(9, 0.62, 0.3, 3, mid=0.72),
    "Star2": lambda: star(13, 1.0, 0.4, 5, mid=0.72),
    "Star3": lambda: star(13, 1.04, 0.5, 5, hole=0.34, high=0.08, mid=0.72),
    "Star4": lambda: slivers(13, 0.6, 1.12, 0.045, 5),
    "Star5": lambda: slivers(13, 0.9, 1.2, 0.022, 5),
    "StarCore1": lambda: star(9, 0.44, 0.24, 3, high=0.1, mid=0.98, brush=1),
    "StarCore2": lambda: star(13, 0.62, 0.27, 5, high=0.1, mid=0.98, brush=1),
    "Twinkle": lambda: star(4, 0.5, 0.11, 1, jitter=0, high=0.07, mid=0.86, brush=0),
    "Ring1": lambda: ring(0.13, lanes=5),
    "Ring2": lambda: ring(0.075, lanes=4, gaps=2, fill=0.95),
    "Ring3": lambda: ring(0.045, lanes=3, gaps=3, fill=0.85),
    "Ring4": lambda: ring(0.03, lanes=2, gaps=6, fill=0.55),
    "Puff": puff,
    "Shard": shard,
    "Wake": wake,
    "Drill": drill,
    # Feu : la flamme danse en trois images
    "Flame1": lambda: flame(0.3),
    "Flame2": lambda: flame(2.4),
    "Flame3": lambda: flame(4.5),
    "Leaf": leaf,
}


def sheet(meshes, path):
    """Planche de controle : chaque forme de face et de trois quarts, sans Roblox."""
    from PIL import Image, ImageDraw
    cell, cols = 210, 9
    names = list(meshes)
    rows = (len(names) + cols - 1) // cols
    im = Image.new("RGB", (cols * cell, rows * cell * 2), (126, 178, 120))
    d = ImageDraw.Draw(im)
    for index, name in enumerate(names):
        m = meshes[name]
        for view, (yaw, pitch) in enumerate(((0, 0), (0.7, 0.45))):
            pts = []
            for x, y, z in m.v:
                x, z = x * math.cos(yaw) + z * math.sin(yaw), -x * math.sin(yaw) + z * math.cos(yaw)
                y, z = y * math.cos(pitch) + z * math.sin(pitch), -y * math.sin(pitch) + z * math.cos(pitch)
                pts.append((x, y, z))
            big = max(max(abs(p[0]), abs(p[1])) for p in pts)
            ox, oy = (index % cols + 0.5) * cell, (index // cols * 2 + view + 0.5) * cell
            k = cell * 0.44 / big
            faces = []
            for a, b, c, tone in m.f:
                pa, pb, pc = pts[a], pts[b], pts[c]
                area = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0])
                if area >= 0:  # vue de -Z : l'avant tourne dans l'autre sens
                    continue
                faces.append(((pa[2] + pb[2] + pc[2]) / 3, (pa, pb, pc), tone))
            base = (255, 255, 255) if "Core" in name or name in ("Puff", "Drill") else (62, 139, 255) if index % 2 else (255, 176, 46)
            for _, tri, tone in sorted(faces, key=lambda f: -f[0]):
                d.polygon([(ox + p[0] * k, oy - p[1] * k) for p in tri], fill=tuple(int(c * 255) for c in ramp(name, tone) or [ch * tone / 255 for ch in base]))
            if view == 0:
                d.text(((index % cols) * cell + 6, oy - cell / 2 + 4), f"{name} {len(m.f)}", fill=(0, 0, 0))
    im.save(path)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    meshes = {name: make() for name, make in SHAPES.items()}
    lines = ["-- Genere par tools/vfx/toon_meshes.py : ne pas modifier a la main", "return {"]
    for name, m in meshes.items():
        # Sommets recentres sur leur boite, comme le fait Roblox ; C : ou etait l'origine
        mid = [(min(p[k] for p in m.v) + max(p[k] for p in m.v)) / 2 for k in range(3)]
        tones = sorted({round(t, 3) for *_, t in m.f})
        lines.append(f"\t{name} = {{")
        lines.append("\t\tV = {" + ",".join(f"{c:.4g}" for p in m.v for c in (p[0] - mid[0], p[1] - mid[1], p[2] - mid[2])) + "},")
        lines.append("\t\tC = {" + ",".join(f"{c:.4g}" for c in mid) + "},")
        lines.append("\t\tT = {" + ",".join(f"{t:g}" for t in tones) + "},")
        if ramp(name, 1):  # teintes propres, dans l'ordre de T
            lines.append("\t\tH = {" + ",".join('"%02X%02X%02X"' % tuple(round(c * 255) for c in ramp(name, t)) for t in tones) + "},")
        lines.append("\t\tF = {" + ",".join(f"{a + 1},{b + 1},{c + 1},{tones.index(round(t, 3)) + 1}" for a, b, c, t in m.f) + "},")
        lines.append("\t},")
    lines.append("}")
    text = "\n".join(lines)
    (out / "ToonMeshes.luau").write_text(text, encoding="utf-8")
    sheet(meshes, out / "toon_meshes.png")
    print(len(meshes), "formes,", sum(len(m.f) for m in meshes.values()), "triangles,", len(text), "caracteres")


if __name__ == "__main__":
    main()
