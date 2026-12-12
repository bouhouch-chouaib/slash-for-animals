"""Brise du Bokken du dojo (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_dojo.py <dossier de sortie> [images]

Une brise de printemps naît à la garde et s'enroule autour du sabre de bois : de larges coups de pinceau d'air, crème
et rose, qui s'effilochent à l'arrière. Elle emporte des pétales et des fleurs de cerisier, calculés en 3D : ils
tournent sur eux-mêmes et se couchent dans le vent. Une fois par boucle, une rafale en lance une poignée.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : dojo_sheath_1.png à _3.png : 3 colonnes x 5 lignes, 45 images de 340 x 204 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 45, 15
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 340, 204, 3
LEFT, WIDTH = 0.0, 5.2
GUARD, TIP = 0.66, 4.4  # la lame (studs depuis la prise)
GUST = 1.0  # départ de la rafale (s)

AIR = [(0.0, "#E58AA8"), (0.3, "#F7B3C6"), (0.55, "#FFD9DF"), (0.78, "#FFF3EC"), (1.0, "#FFFFFF")]

# Souffles : départ (s), durée du trajet (s), angle, tours, rayon, largeur, penché, longueur de traîne, torsion, force
BREEZE = [
    (0.0, 2.2, 0.2, 1.15, 1.0, 0.42, 0.95, 0.6, 0.5, 1.0),
    (0.35, 2.0, 3.0, 0.6, 0.95, 0.3, 0.12, 0.85, 0.7, 0.9),
    (0.7, 2.1, 6.1, 1.1, 0.9, 0.34, -0.9, 0.6, 0.6, 0.95),
    (GUST, 1.9, 3.3, 1.1, 1.1, 0.5, -1.0, 0.65, 0.4, 1.2),
    (1.4, 2.0, 0.2, 0.6, 0.95, 0.3, -0.12, 0.85, 0.7, 0.9),
    (1.8, 2.2, 3.1, 1.1, 1.05, 0.42, 0.95, 0.6, 0.5, 1.0),
    (2.2, 2.0, 3.4, 0.65, 1.0, 0.34, -0.15, 0.85, 0.6, 0.95),
    (2.6, 2.1, 0.1, 1.15, 0.85, 0.34, 0.95, 0.6, 0.6, 1.0),
]  # fmt: skip
HAIRS, STEPS = 64, 1300
LAMP = np.array([-0.3, 0.75, 0.6])
LAMP = LAMP / np.linalg.norm(LAMP)


def spin(a, b, c):
    """Rotation : trois angles."""
    ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
    return np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]]) @ np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]])


class Dojo:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        self.brush = Noise(31, 24, 40)  # poils du pinceau
        self.gaps = Noise(32, 24, 40)
        self.sway = Noise(33, 16, 6)
        self.haze = Noise(34, 24, 9)
        rng = np.random.default_rng(12)
        self.petals = []
        for k in range(44):
            gust = k >= 30
            flower = k in (3, 11, 19, 26, 31, 36)
            side = rng.choice([-1, 1])
            self.petals.append(
                dict(
                    birth=GUST + 0.1 + rng.uniform(0, 0.35) if gust else (k * LOOP / 30 + rng.uniform(0, 0.1)) % LOOP,
                    life=rng.uniform(1.6, 2.3), flower=flower,
                    s=rng.uniform(0.5, 1.2) if gust else rng.uniform(0.5, 3.6), go=rng.uniform(1.5, 2.5) if gust else rng.uniform(0.45, 1.0),
                    n=side * rng.uniform(0.15, 0.6), out=side * rng.uniform(0.15, 0.5), wave=rng.uniform(0.08, 0.24), beat=rng.uniform(2.2, 3.6),
                    size=rng.uniform(0.2, 0.25) if flower else rng.uniform(0.17, 0.27), turn=rng.uniform(0, 6.28, 3),
                    spin=np.array([rng.normal(0, 1.1), rng.normal(0, 1.0), rng.normal(0, 1.2)]) * (0.45 if flower else 1.5),
                    tone=rng.uniform(0, 1), cup=rng.uniform(0.15, 0.4),
                )
            )  # fmt: skip
        self.dust = [
            dict(
                birth=rng.uniform(0, LOOP), life=rng.uniform(0.7, 1.5), s=rng.uniform(0.4, 4.2), n=rng.normal(0, 0.5), go=rng.uniform(0.3, 0.9), rise=rng.normal(0, 0.2),
                r=rng.choice([0.012, 0.017, 0.022]), warm=rng.uniform() < 0.45, beat=rng.uniform(5, 11), phase=rng.uniform(0, 6.28),
            )
            for _ in range(54)
        ]  # fmt: skip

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

    def breath(self, stroke, t):
        """Points d'un souffle (s, n, force) : un large pinceau qui suit une spirale ouverte autour de la lame."""
        birth, span, angle, turns, reach, wide, tilt, tail, twist, power = stroke
        old = (t - birth) % LOOP
        head = old / span * (1 + tail)
        if head >= 1 + tail:
            return None
        p = np.linspace(max(head - tail, 0), min(head, 1), STEPS)
        back = (head - p) / tail  # 0 à l'avant, 1 au bout de la traîne
        turn = angle + 2 * np.pi * turns * p
        far = reach * smooth(-0.6, 0.3, p) * (1 - 0.5 * p) * (1 + 0.12 * self.sway(birth * 5, p * 3 - t / LOOP * 6))
        s = GUARD - 0.1 + (TIP - GUARD + 0.1) * p + tilt * far * np.cos(turn)
        n = far * np.sin(turn)
        deep = np.cos(turn) * np.sign(tilt)
        ds, dn = np.gradient(s), np.gradient(n)
        size = np.maximum(np.hypot(ds, dn), 1e-6)
        band = wide * (0.35 + 0.65 * np.abs(np.cos(np.pi * twist * p + birth * 3))) * smooth(-0.01, 0.3, back) ** 0.8 * smooth(1.35, 0.5, p)
        o = np.linspace(-1, 1, HAIRS)[:, None]
        curl = 0.07 * self.gaps(o * 1.5 + birth * 7, p * 5) * back
        away = o * band / 2 * (1 + 0.5 * back) + curl
        s, n = s - dn / size * away, n + ds / size * away
        # Le pinceau : poils fins en travers, longs dans le sens du vent ; un bord net, l'autre qui se défait
        hair = 0.42 + 1.25 * self.brush(o * 6 + birth * 11, p * 4) + 0.7 * self.brush(o * 14 + birth * 5, p * 8)
        edge = 1.6 * np.exp(-(((o - 0.9) / 0.13) ** 2)) + 0.75 * smooth(-1.1, 0.5, o)
        torn = smooth(-0.25, 0.25, self.gaps(o * 5 + birth * 9, p * 8) - 0.75 * back + 0.42)
        fade = smooth(1.0, 0.35, back) * smooth(0, 0.05, back) * smooth(0, 0.12, p) * smooth(1.02, 0.75, p)
        lit = power * np.clip(hair, 0.02, 2.4) * edge * torn * fade * (0.5 + 0.5 * smooth(-0.8, 0.4, deep)) * size / self.px * np.sqrt(band / wide) * 3.2
        return [np.broadcast_to(a, (HAIRS, STEPS)).ravel() for a in (s, n, lit)]

    def petal(self, x, y, at, frame, size, shown, tone, cup, rooted):
        """Un pétale de cerisier : `frame` = ses axes (travers, longueur, dessus). `rooted` : tenu par sa base (fleur)."""
        u, v, w = frame[:, 0], frame[:, 1], frame[:, 2]
        det = u[0] * v[1] - u[1] * v[0]
        if abs(det) < 0.2:
            det = 0.2 if det >= 0 else -0.2
        px, py = (x - at[0]) / size, (y - at[1]) / size
        b = np.zeros_like(px)
        a = np.zeros_like(px)
        for _ in range(3):  # la coupe du pétale déplace le bord : on l'inverse en trois pas
            z = cup * (a * a + 0.35 * b * b)
            qx, qy = px - w[0] * z, py - w[1] * z
            a, b = (qx * v[1] - qy * v[0]) / det, (qy * u[0] - qx * u[1]) / det
            a, b = np.clip(a, -2, 2), np.clip(b, -2, 2)
        along = b if rooted else b + 0.5  # 0 à la base, 1 au bout
        half = 0.4 * np.clip(np.sin(np.pi * np.clip(along, 0, 1) ** 0.72 * 0.985), 0, 1) ** 0.75
        tip = 1 - 0.17 * np.exp(-((a / 0.1) ** 2))  # l'encoche du bout
        inside = np.minimum(np.minimum(half - np.abs(a), (tip - along) * 0.8), along)
        soft = self.px / size * 1.3
        cover = smooth(-soft, soft, inside)
        normal = w[:, None, None] - 2 * cup * a * u[:, None, None] - 0.7 * cup * b * v[:, None, None]
        normal = normal / np.linalg.norm(normal, axis=0)
        normal = normal * np.where(normal[2] < 0, -1, 1)
        lit = np.clip(np.tensordot(LAMP, normal, 1), 0, 1)
        color = ramp([(0.0, "#F0588C"), (0.3, "#FF93B5"), (0.65, "#FFBDD0"), (1.0, "#FFE3EA")], np.clip(along * 0.85 + 0.18 * (tone - 0.5), 0, 1))
        vein = np.exp(-((np.abs(np.sin((a / (half + 0.05)) * 4.7)) / 0.16) ** 2)) * smooth(0.1, 0.4, along) * smooth(0.95, 0.6, along)
        color = color * (1 - 0.1 * vein[..., None])
        color = color * (0.9 + 0.16 * lit[..., None])
        color = color + (1 - color) * (0.55 * smooth(0.82, 1.0, lit))[..., None]
        rim = smooth(soft * 2.6, soft * 0.8, inside)[..., None] * 0.6
        color = color * (1 - rim) + rgb("#D9477A") * rim  # contour rose foncé : lisible sur l'herbe comme sur le ciel
        return np.clip(color, 0, 1), cover * shown

    def draw(self, t):
        shape = self.S.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        beat = t / LOOP

        light = np.zeros(shape)
        for stroke in BREEZE:
            points = self.breath(stroke, t)
            if points is None:
                continue
            s, n, lit = points
            x, y = (s - LEFT) / self.px - 0.5, (self.high / 2 - n) / self.px - 0.5
            x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
            for dx in (0, 1):
                for dy in (0, 1):
                    w = lit * (1 - np.abs(x - x0 - dx)) * (1 - np.abs(y - y0 - dy))
                    ok = (x0 + dx >= 0) & (x0 + dx < shape[1]) & (y0 + dy >= 0) & (y0 + dy < shape[0])
                    np.add.at(light, (y0[ok] + dy, x0[ok] + dx), w[ok])
        fine, soft, wide = gaussian_filter(light, 1.6), gaussian_filter(light, 6), gaussian_filter(light, 20)

        # Lueur du bois, puis l'air
        inside = np.clip(np.maximum(GUARD + 0.15 - self.S, self.S - TIP + 0.12), 0, 9)
        half = 0.16 * smooth(TIP + 0.08, TIP - 0.5, self.S)
        out = np.hypot(inside, np.clip(np.abs(self.N) - half, 0, 9))
        mist = 0.6 + 0.6 * self.haze(self.N * 3 + 4, self.S * 1.5 - 9 * beat)
        self.over("#F27FA5", np.exp(-((out / 0.3) ** 2)) * np.clip(0.3 + 0.5 * mist, 0, 0.8))
        self.over("#F08BAB", np.clip(1 - np.exp(-wide * 0.8), 0, 0.4))
        self.over("#F5A3BC", np.clip(1 - np.exp(-soft * 0.75), 0, 0.6))
        tone = np.clip(0.25 + 0.8 * (1 - np.exp(-fine * 0.45)), 0, 1)
        self.over(ramp(AIR, tone), np.clip(1 - np.exp(-fine * 0.95), 0, 1) * 0.95)
        flick = np.clip(1 + 0.9 * self.haze(np.sign(self.N) * 2 + 3, self.S * 3 - 9 * beat), 0.3, 2)
        # Lueur douce, sans fond blanc : de biais, elle dépasse un peu derrière le bois et doit rester un halo
        core = 0.45 + 0.55 * smooth(0.14, 0.0, np.where(out > 0, 0, half - np.abs(self.N)))
        self.over("#FFA868", np.exp(-((out / (0.08 + 0.04 * flick)) ** 2)) * 0.8 * core)
        self.over("#FFE2BC", np.exp(-((out / (0.03 + 0.025 * flick)) ** 2)) * 0.85 * core)

        for m in self.dust:
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            at = (m["s"] + m["go"] * old, m["n"] * (1 + 0.5 * old) + m["rise"] * old)
            shown = float(smooth(0, 0.15, x) * smooth(1, 0.55, x)) * (0.6 + 0.4 * np.sin(m["beat"] * old + m["phase"]))
            view = self.box(*at, m["r"] * 5)
            if view:
                d = np.hypot(self.S[view] - at[0], self.N[view] - at[1])
                self.over("#FF9A3C" if m["warm"] else "#FF7FA8", np.exp(-((d / (m["r"] * 2.2)) ** 2)) * 0.6 * shown, view)
                self.over("#FFF1C9" if m["warm"] else "#FFFFFF", smooth(m["r"] + 0.005, m["r"] - 0.005, d) * shown, view)

        for m in sorted(self.petals, key=lambda m: (m["flower"], m["size"])):
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            grown = float(smooth(0, 0.14, x) * smooth(1.0, 0.8, x))
            at = (m["s"] + m["go"] * old * (1 - 0.18 * old), m["n"] + m["out"] * old + m["wave"] * np.sin(m["beat"] * old + m["turn"][0]))
            size = m["size"] * (0.4 + 0.6 * grown)
            view = self.box(*at, size * 1.35)
            if not view:
                continue
            X, Y = self.S[view], self.N[view]
            turn = m["turn"] + m["spin"] * old
            tip_over = (1.02 * np.sin(turn[0]), 0.85 * np.sin(turn[1]))  # se couche, sans passer par la tranche
            halo = np.hypot(X - at[0], Y - at[1]) / size
            self.over("#FF9DBB", np.exp(-((halo / 0.75) ** 2)) * 0.4 * grown, view)
            if not m["flower"]:
                self.over(*self.petal(X, Y, at, spin(*tip_over, turn[2]), size, grown, m["tone"], m["cup"], False), view)
                continue
            # La fleur : cinq pétales en coupe autour du cœur, les plus loin d'abord ; jamais tout à fait par la tranche
            body = spin(0.6 * np.sin(turn[0]), 0.6 * np.sin(turn[1]), turn[2])
            leaves = [body @ spin(0, 0, k * 2 * np.pi / 5) @ spin(0, 0.34, 0) for k in range(5)]
            for leaf in sorted(leaves, key=lambda f: f[2, 1]):
                self.over(*self.petal(X, Y, at, leaf, size, grown, m["tone"], 0.45, True), view)
            for k in range(6):
                way = body @ np.array([np.cos(k * 1.047 + 0.3), np.sin(k * 1.047 + 0.3), 0.5]) * 0.23 * size
                d = np.hypot(X - at[0] - way[0], Y - at[1] - way[1]) / size
                self.over("#FFD65A", smooth(0.1, 0.05, d) * grown, view)
            core = np.hypot(X - at[0], Y - at[1]) / size
            self.over("#D8306A", smooth(0.15, 0.08, core) * grown, view)

        edge = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.2, edge)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#F5A3BC"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


def one(t):
    return Dojo().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "dojo", sys.argv[1], "#F5A3BC")
