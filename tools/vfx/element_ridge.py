"""Vent des crêtes du Kukri (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_ridge.py <dossier de sortie> [images]

Un vent d'automne chargé de braises remonte la lame et suit sa courbe : deux nuées de fumée brune où courent des
filaments de feu, l'une au-dessus du dos, l'autre sous le ventre. Elles emportent des feuilles mortes, calculées en
3D, qui tournent et se couchent dans le courant. Le tranchant est chauffé à blanc ; une fois par boucle, une onde de
chaleur le parcourt de la garde à la pointe.

Le dessin connaît la silhouette de la lame (ridge_kukri dans tools/blades/designs.py) : son haut est le côté du dos,
il se règle donc avec `Spine` dans Config/BladeAuras. Garde à gauche, pointe à droite et vers le bas.
Sortie : ridge_sheath_1.png à _4.png : 3 colonnes x 4 lignes, 48 images de 340 x 240 px.
"""
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt, map_coordinates

from element_dojo import LAMP, spin
from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 16
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 340, 240, 3
LEFT, WIDTH = -0.45, 4.8
GUARD, TIP = 0.44, 3.0  # la lame (studs depuis la prise)
HEAT = 1.5  # l'onde de chaleur atteint la pointe (s)

SMOKE = [(0.0, "#5E1E0E"), (0.22, "#8E3110"), (0.42, "#C94E12"), (0.6, "#F8791C"), (0.78, "#FFA63A"), (0.92, "#FFE08A"), (1.0, "#FFF8DC")]
LEAF = [
    [(0.0, "#B8430F"), (0.5, "#F07A1C"), (1.0, "#FFB340")],
    [(0.0, "#C9600F"), (0.5, "#FFA024"), (1.0, "#FFD45E")],
    [(0.0, "#8E2A12"), (0.5, "#D94E1A"), (1.0, "#FF8B35")],
]


def outline(s):
    """Dos et tranchant de la lame à la distance s : le même profil que ridge_kukri, dos vers le haut."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    spine = -0.16 - 0.16 * np.sin(np.pi * np.minimum(t / 0.6, 1)) + 0.78 * np.maximum((t - 0.3) / 0.7, 0) ** 1.5
    wide = np.where(t < 0.66, 0.32 + 0.34 * smooth(0.12, 0.66, t), 0.66 * np.maximum(1 - (np.maximum(t - 0.66, 0) / 0.34) ** 1.5, 0) ** 0.8)
    return -spine, -(spine + wide)


class Wind:
    """Une nuée : `points` de son milieu, largeur, force. La matière avance d'une longueur `turn` par boucle."""

    def __init__(self, seed, points, wide, power):
        self.wide, self.power, self.turn = wide, power, 3.0
        self.points = np.array(points, float)
        self.clouds = [(Noise(seed + k, 64, along), across, along, force) for k, (across, along, force) in enumerate([(1.1, 5, 1.0), (2.4, 10, 0.62), (5.0, 20, 0.42), (10.0, 40, 0.26)])]
        self.warp = [Noise(seed + 7, 32, 9), Noise(seed + 8, 32, 9)]
        self.thread = [Noise(seed + 9, 64, 4), Noise(seed + 10, 64, 6), Noise(seed + 11, 64, 9)]  # longs dans le sens du vent
        self.edge = Noise(seed + 3, 8, 6)

    def line(self, t):
        """Courbe douce par les points (Catmull-Rom), qui respire un peu."""
        p = np.vstack([2 * self.points[0] - self.points[1], self.points, 2 * self.points[-1] - self.points[-2]])
        out = []
        for k in range(1, len(p) - 2):
            u = np.linspace(0, 1, 90, endpoint=False)[:, None]
            a, b, c, d = p[k - 1], p[k], p[k + 1], p[k + 2]
            out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u**2 + (3 * b - a - 3 * c + d) * u**3))
        line = np.vstack(out)
        x = np.linspace(0, 1, len(line))
        beat = 2 * np.pi * t / LOOP
        s, n = line.T
        ds, dn = np.gradient(s), np.gradient(n)
        size = np.hypot(ds, dn)
        away = 0.1 * np.sin(2 * np.pi * 1.6 * x - beat) * smooth(0, 0.3, x)
        s, n = s - dn / size * away, n + ds / size * away
        arc = np.concatenate([[0], np.cumsum(np.hypot(np.diff(s), np.diff(n)))])
        return s, n, arc


class Ridge:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        back, edge = outline(self.S)
        blade = (self.S > GUARD) & (self.S < TIP) & (self.N < back) & (self.N > edge)
        self.out = distance_transform_edt(~blade) * self.px  # distance à la lame, dehors
        self.deep = distance_transform_edt(blade) * self.px
        self.keen = smooth(0.06, -0.12, self.N - (back + edge) / 2)  # 1 du côté du tranchant
        self.winds = [
            # Au-dessus du dos : part de la poignée, longe la bosse, plonge devant la pointe
            Wind(41, [(-0.3, 0.42), (0.5, 0.78), (1.4, 0.9), (2.3, 0.42), (3.1, -0.22), (3.75, -0.95), (4.0, -1.6)], 0.34, 1.0),
            # Sous le ventre : naît sous la garde, s'ouvre, repart vers l'arrière de la pointe
            Wind(67, [(-0.25, -0.5), (0.5, -0.62), (1.2, -0.72), (1.9, -1.12), (2.7, -1.3), (3.5, -1.2), (4.2, -0.75)], 0.3, 0.95),
        ]
        self.cloud = [Noise(5, 32, 6), Noise(6, 64, 12)]
        rng = np.random.default_rng(17)
        self.leaves = []
        for k in range(17):
            wind = k % 2
            self.leaves.append(
                dict(
                    wind=wind, birth=(k * LOOP / 17 + rng.uniform(0, 0.1)) % LOOP, life=rng.uniform(1.9, 2.6), at=rng.uniform(0.1, 1.9), off=rng.uniform(-0.2, 0.55) * (1 if wind == 0 else -1),
                    go=rng.uniform(0.85, 1.3), out=rng.uniform(0.0, 0.2) * (1 if wind == 0 else -1), size=rng.choice([0.26, 0.31, 0.37, 0.46], p=[0.3, 0.3, 0.25, 0.15]), turn=rng.uniform(0, 6.28, 3),
                    spin=np.array([rng.choice([-1, 1]) * rng.uniform(1.2, 2.4), rng.choice([-1, 1]) * rng.uniform(0.9, 2.0), rng.normal(0, 1.1)]),
                    tone=rng.integers(0, 3), cup=rng.uniform(0.2, 0.5), curl=rng.uniform(-0.5, 0.5), wave=rng.uniform(0.04, 0.12),
                )
            )  # fmt: skip
        self.embers = [
            dict(
                wind=int(rng.uniform() < 0.5), birth=rng.uniform(0, LOOP), life=rng.uniform(0.6, 1.6), at=rng.uniform(0, 4.2), off=rng.normal(0, 0.8),
                go=rng.uniform(0.9, 1.9), out=rng.normal(0, 0.25), r=rng.choice([0.011, 0.016, 0.022, 0.03], p=[0.35, 0.35, 0.2, 0.1]), beat=rng.uniform(6, 13), phase=rng.uniform(0, 6.28),
            )
            for _ in range(120)
        ]  # fmt: skip
        self.burst = [(rng.uniform(-1.9, 0.5), rng.uniform(0.6, 1.8), rng.uniform(0.3, 0.7), rng.choice([0.012, 0.017, 0.022])) for _ in range(22)]

    def over(self, color, a, view=None):
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        self.pre[view] = color * a[..., None] + self.pre[view] * (1 - a[..., None])
        self.total[view] = a + self.total[view] * (1 - a)

    def box(self, x, y, r):
        c0, c1 = int((x - r - LEFT) / self.px), int((x + r - LEFT) / self.px) + 1
        r0, r1 = int((self.high / 2 - y - r) / self.px), int((self.high / 2 - y + r) / self.px) + 1
        c0, r0 = max(c0, 0), max(r0, 0)
        return np.s_[r0:r1, c0:c1] if c1 > c0 and r1 > r0 and c0 < self.S.shape[1] and r0 < self.S.shape[0] else None

    def dash(self, at, past, r, shown):
        """Braise : point qui s'étire dans le courant."""
        view = self.box(*at, r * 6 + np.hypot(*(past - at)))
        if not view or shown <= 0.01:
            return
        d = past - at
        px, py = self.S[view] - at[0], self.N[view] - at[1]
        u = np.clip((px * d[0] + py * d[1]) / max(d @ d, 1e-6), 0, 1)
        gap, wide = np.hypot(px - u * d[0], py - u * d[1]), r * (1 - 0.8 * u)
        self.over("#FF5A14", np.exp(-((gap / (wide * 2.6 + 0.004)) ** 2)) * 0.6 * shown, view)
        self.over(ramp([(0, "#FFF6CC"), (0.5, "#FFB63C"), (1, "#FF6A1E")], u), smooth(wide + 0.005, wide - 0.005, gap) * shown, view)

    def locate(self, s, n, arc, at_s, at_n):
        """Distance signée au milieu de la nuée, et chemin parcouru le long d'elle."""
        step = 0.045
        gs, gn = np.arange(LEFT - 0.3, LEFT + WIDTH + 0.3, step), np.arange(-self.high / 2 - 0.3, self.high / 2 + 0.3, step)
        cs, cn, ca = s[::5], n[::5], arc[::5]
        ds, dn = np.gradient(cs), np.gradient(cn)
        size = np.hypot(ds, dn)
        dx, dy = gs[None, :, None] - cs, gn[:, None, None] - cn
        gap = dx**2 + dy**2
        least = gap.min(axis=2)
        weight = np.exp(-(gap - least[..., None]) / 0.06)
        weight /= weight.sum(axis=2, keepdims=True)
        path = (weight * ca).sum(axis=2)
        side = (weight * (dy * ds - dx * dn) / size).sum(axis=2)
        spot = [(at_n - gn[0]) / step, (at_s - gs[0]) / step]
        read = lambda field: map_coordinates(field, spot, order=1, mode="nearest")
        return read(np.sqrt(least)), read(side), read(path)

    def wind(self, wind, t):
        s, n, arc = wind.line(t)
        beat = t / LOOP
        bend = 0.1 * self.cloud[0](self.N * 2.4 + 3, self.S * 1.25 - 6 * beat)
        bend2 = 0.1 * self.cloud[0](self.N * 2.4 + 19, self.S * 1.25 - 6 * beat)
        far, side, path = self.locate(s, n, arc, self.S + bend, self.N + bend2)
        shape = smooth(0.0, 1.1, path) * smooth(arc[-1], arc[-1] - 1.5, path)
        along = path / wind.turn - beat
        wide = wind.wide * (0.45 + 0.55 * shape) * (1 + 0.55 * wind.edge(np.sign(side) * 1.5 + 2, along * 6))
        d = np.sign(side) * far / wide
        u = along + 0.03 * wind.warp[0](d * 1.2 + 5, along * 9)
        v = d + 0.5 * wind.warp[1](d * 1.2 + 15, along * 9)
        puff = sum(force * noise(v * across + 9 * k + 6, u * cells) for k, (noise, across, cells, force) in enumerate(wind.clouds))
        # Filaments : des traits fins, longs dans le sens du vent, qui se resserrent en mèches de feu
        w = d + 0.22 * wind.warp[1](d * 0.8 + 3, along * 9) + 0.1 * wind.clouds[1][0](d * 1.1 + 2, u * 10)
        streak = [np.clip(noise(w * across + 12, u * cells) * gain, 0, 1) for noise, across, cells, gain in ((wind.thread[0], 3.2, 4, 2.2), (wind.thread[1], 6.0, 6, 2.0), (wind.thread[2], 11.0, 9, 1.8))]
        core = np.exp(-(d**2) * 1.2)
        dense = np.clip(0.95 * core + 1.0 * puff * (0.35 * np.exp(-((d / 1.8) ** 2)) + core) - 0.4, 0, 1.3) * shape
        lit = np.clip(dense, 0, 1)
        lock = smooth(-0.1, 0.45, wind.clouds[0][0](d * 0.9 + 21, u * 5))  # le feu ne prend que par endroits
        fire = np.clip(0.35 * streak[0] ** 2 + 0.85 * streak[1] ** 2 + 0.75 * streak[2] ** 2, 0, 1.1) * smooth(0.0, 0.4, lit) * (0.35 + 0.65 * lock)
        tone = np.clip(0.2 + 0.18 * lit + 0.2 * np.clip(puff, -0.5, 1) * lit + 0.62 * fire, 0, 1)
        self.over("#D8540F", np.exp(-((far / (wide * 1.5)) ** 2)) * shape * 0.26 * wind.power)
        self.over(ramp(SMOKE, tone), np.clip(smooth(0.0, 0.45, dense) * 0.72 + 0.56 * fire, 0, 0.96) * wind.power)
        return s, n, arc

    def spot(self, m, old, tracks):
        s, n, arc = tracks[m["wind"]]
        at = m["at"] + m["go"] * old
        k = int(np.clip(np.searchsorted(arc, at), 0, len(s) - 2))
        ds, dn = s[k + 1] - s[k], n[k + 1] - n[k]
        size = np.hypot(ds, dn)
        away = m["off"] * (self.winds[m["wind"]].wide if "cup" not in m else 1) + m["out"] * old
        past = max(at - arc[-1], 0)  # au bout de la nuée, tout droit
        way = np.array([ds, dn]) / size
        return np.array([s[k], n[k]]) + np.array([-way[1], way[0]]) * away + way * past, way

    def leaf(self, x, y, at, frame, size, shown, m):
        u, v, w = frame[:, 0], frame[:, 1], frame[:, 2]
        det = u[0] * v[1] - u[1] * v[0]
        if abs(det) < 0.2:
            det = 0.2 if det >= 0 else -0.2
        px, py = (x - at[0]) / size, (y - at[1]) / size
        a, b = np.zeros_like(px), np.zeros_like(px)
        for _ in range(3):
            z = m["cup"] * a * a + m["curl"] * b * b
            qx, qy = px - w[0] * z, py - w[1] * z
            a, b = np.clip((qx * v[1] - qy * v[0]) / det, -2, 2), np.clip((qy * u[0] - qx * u[1]) / det, -2, 2)
        along = b + 0.5
        saw = (along * 11 + np.abs(a) * 4) % 1
        half = 0.36 * np.clip(np.sin(np.pi * np.clip(along, 0, 1) ** 0.75), 0, 1) ** 0.85 * (1 - 0.14 * saw)
        half = half * (1 - 0.35 * smooth(0.78, 1.0, along))
        a = a + 0.05 * np.sin(along * 4)  # nervure un peu courbe
        body = np.minimum(half - np.abs(a), np.minimum(along, 1 - along) * 0.9)
        stalk = np.minimum(0.026 - np.abs(a + 0.12 * np.minimum(along, 0) ** 1), np.minimum(along + 0.26, 0.1 - along))
        soft = self.px / size * 1.3
        inside = np.maximum(body, stalk)
        normal = w[:, None, None] - 2 * m["cup"] * a * u[:, None, None] - 2 * m["curl"] * b * v[:, None, None]
        normal = normal / np.linalg.norm(normal, axis=0)
        normal = normal * np.where(normal[2] < 0, -1, 1)
        lit = np.clip(np.tensordot(LAMP, normal, 1), 0, 1)
        rib = np.exp(-((a / 0.026) ** 2))
        ribs = np.exp(-(((((along - 0.75 * np.abs(a)) * 6.5) % 1 - 0.5) / 0.13) ** 2)) * smooth(0.02, 0.08, np.abs(a))
        color = ramp(LEAF[m["tone"]], np.clip(0.2 + 0.75 * lit + 0.25 * (0.5 - np.abs(along - 0.5)), 0, 1))
        color = color * (1 - 0.28 * ribs[..., None])
        color = color + (rgb("#FFE39A") - color) * (0.7 * rib)[..., None]
        color = color + (1 - color) * (0.16 * smooth(0.85, 1.0, lit))[..., None]
        rim = smooth(soft * 2.4, soft * 0.6, inside)[..., None] * 0.65
        color = color * (1 - rim) + rgb("#6E1F0C") * rim
        return np.clip(color, 0, 1), smooth(-soft, soft, inside) * shown

    def draw(self, t):
        shape = self.S.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        beat = t / LOOP
        since = (t - HEAT) % LOOP
        tracks = [self.wind(w, t) for w in self.winds]

        # Contour de la lame : ambré au dos, chauffé à blanc au tranchant, avec l'onde qui le parcourt
        run = GUARD + (TIP - GUARD) * np.clip((t - HEAT + 0.75) / 0.75, -0.3, 1)
        wave = np.exp(-(((self.S - run) / 0.2) ** 2)) + 0.65 * np.exp(-np.clip(run - self.S, 0, 9) / 0.8) * smooth(run + 0.1, run - 0.1, self.S)
        wave = wave * float(smooth(0.6, 0.0, t - HEAT) * smooth(-0.85, -0.7, t - HEAT))
        side = np.where(self.keen > 0.5, 1, -1)
        flick = np.clip(1 + 0.9 * self.cloud[1](side * 3 + 5, self.S * 5 - 12 * beat) + 0.5 * self.cloud[1](side * 3 + 25, self.S * 10 - 24 * beat), 0.2, 2.2)
        lick = np.clip(1 + 1.3 * self.cloud[0](self.out * 3 + 5, self.S * 4 - 6 * beat) + 0.8 * self.cloud[1](self.out * 5 + 9, self.S * 8 - 12 * beat), 0.1, 2.4)
        out = self.out
        self.over("#B23A0C", np.exp(-((out / 0.26) ** 2)) * (0.45 + 0.3 * self.keen))
        reach = 0.03 + (0.06 + 0.14 * self.keen) * lick + 0.14 * wave * self.keen
        self.over("#FF6A18", np.clip(np.exp(-((out / reach) ** 2)) * 0.9, 0, 1))
        self.over("#FFB53C", np.clip(np.exp(-((out / (reach * 0.55)) ** 2)) * 0.92, 0, 1))
        self.over("#FFF3C8", smooth((0.008 + 0.016 * self.keen) * flick + 0.07 * wave * self.keen + 0.01, 0.0, out) * (0.6 + 0.38 * self.keen))

        # Découpé au ras de la lame : le plan du dessin, tourné vers la caméra, passe parfois devant elle
        cut = smooth(0.035, 0.005, self.deep)
        self.pre, self.total = self.pre * cut[..., None], self.total * cut

        for m in self.embers:
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            at, way = self.spot(m, old, tracks)
            shown = float(smooth(0, 0.12, x) * smooth(1, 0.5, x)) * (0.65 + 0.35 * np.sin(m["beat"] * old + m["phase"]))
            self.dash(at, at - way * 0.05 * m["go"] - np.array([-way[1], way[0]]) * 0.05 * m["out"], m["r"], shown)
        tip = np.array([TIP, float(outline(np.array(TIP))[0])])
        for angle, speed, life, r in self.burst:
            if since < life:
                way = np.array([np.cos(angle), np.sin(angle)])
                at, past = (tip + way * speed * (a - 0.6 * a * a) for a in (since, max(since - 0.06, 0)))
                self.dash(at, past, r, float(smooth(life, life * 0.4, since) * smooth(0.0, 0.08, since)))

        for m in sorted(self.leaves, key=lambda m: m["size"]):
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            grown = float(smooth(0, 0.14, x) * smooth(1.0, 0.8, x))
            at, way = self.spot(m, old, tracks)
            at = at + np.array([0, m["wave"] * np.sin(3 * old + m["turn"][0])])
            size = m["size"] * (0.45 + 0.55 * grown)
            view = self.box(*at, size * 1.1)
            if not view:
                continue
            turn = m["turn"] + m["spin"] * old
            halo = np.hypot(self.S[view] - at[0], self.N[view] - at[1]) / size
            self.over("#FF7A1E", np.exp(-((halo / 0.62) ** 2)) * 0.45 * grown, view)
            self.over(*self.leaf(self.S[view], self.N[view], at, spin(0.85 * np.sin(turn[0]), 0.75 * np.sin(turn[1]), turn[2]), size, grown, m), view)

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.22, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#B23A0C"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


def one(t):
    return Ridge().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "ridge", sys.argv[1], "#B23A0C")
