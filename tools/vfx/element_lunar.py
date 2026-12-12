"""Comète de la Serpe Lunaire (doc 07 §3 bis) : UN SEUL dessin animé en boucle, placé en 3D.

    python tools/vfx/element_lunar.py <dossier de sortie>

Une comète tourne autour du croissant de lune, un tour par boucle. Sa queue est un ruban de fils de lumière : chaque
fil est la trace laissée par la tête, plus large à mesure qu'il vieillit, puis effilochée ; le ruban dessine ainsi un
second croissant, jamais un cercle fermé. Elle sème de la poussière d'étoiles qui scintille et retombe. Le
croissant luit, et sa lumière monte là où la comète passe.

L'orbite est penchée dans l'espace ; la même scène est vue deux fois au même instant (`End` dans Config/BladeAuras) :
de côté (la serpe à plat) et en bout de lame (caméra derrière le joueur).
Repère : s vers le tranchant (distance au manche), n le long du manche, w vers la caméra quand on est de côté.
Sortie : lunar_sheath_1.png à _4.png : 3 colonnes x 4 lignes, 48 images de 336 x 256 px, et
lunar_end_sheath_1.png à _4.png : 3 colonnes x 4 lignes, 48 images de 300 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 16
LOOP = FRAMES / RATE
CELL_H, OVER = 256, 3
PX = 4.5 / (336 * OVER)  # studs par pixel de calcul, les mêmes dans les deux vues
MOON = np.array([0.55, 0.0, 0.0])  # centre du croissant ; n = 0 à `Mount.Up`
OUTER, INNER, SHIFT = 1.12, 0.92, np.array([-0.12, -0.34])  # tools/blades/designs.py, lunar_sickle
ORBIT = 1.78
ROLL, LEAN = np.radians(24), 0.36  # inclinaison à l'image, et ouverture de l'ellipse vue de côté
E1 = np.array([np.cos(ROLL), np.sin(ROLL), 0.0])
E2 = np.array([-np.sin(ROLL) * LEAN, np.cos(ROLL) * LEAN, np.sqrt(1 - LEAN**2)])
TAIL = 0.74  # longueur de la queue, en tours
THREADS, GRAINS = 130, 1100

LIGHT = [(0.0, "#0E1A66"), (0.2, "#1E3BC8"), (0.42, "#3F7BFF"), (0.64, "#8CC0FF"), (0.84, "#DCEEFF"), (1.0, "#FFFFFF")]


class Lunar:
    def __init__(self, side, cell_w):
        self.side, self.cell_w = side, cell_w
        wide, high = cell_w * OVER, CELL_H * OVER
        self.half_w, self.half_h = wide * PX / 2, high * PX / 2
        self.X, self.Y = np.meshgrid((np.arange(wide) + 0.5) * PX - self.half_w, self.half_h - (np.arange(high) + 0.5) * PX)
        rng = np.random.default_rng(8)
        self.flick = Noise(12, 64, 16)
        # Fils : place en travers du ruban, éclat, ondulation, envie de s'échapper
        across = np.concatenate([np.full(9, 1.0), np.full(9, -1.0), rng.uniform(-1, 1, THREADS - 18)])
        self.across = across * rng.uniform(0.94, 1.0, THREADS)
        self.bright = np.where(np.abs(across) == 1, 1.5, rng.uniform(0.25, 1.0, THREADS) ** 2 + 0.12)
        self.waves = rng.integers(1, 6, (2, THREADS)), rng.uniform(0, 6.28, (THREADS, 4))
        self.loose = np.where(rng.uniform(size=THREADS) < 0.3, rng.normal(0, 1, THREADS), 0)
        self.ages = (np.arange(GRAINS) + 0.5) / GRAINS * TAIL
        self.motes = []
        for k in range(130):
            big = k % 7 == 0
            self.motes.append(
                dict(
                    birth=rng.uniform(0, LOOP), life=rng.uniform(1.0, 2.6), off=rng.normal(0, 0.13, 3), speed=rng.normal(0, 0.12, 3),
                    r=rng.uniform(0.08, 0.15) if big else rng.choice([0.011, 0.015, 0.021]), big=big,
                    beat=rng.integers(2, 6), phase=rng.uniform(0, 6.28), warm=rng.uniform() < 0.18,
                )
            )  # fmt: skip
        if side:
            s, n = self.X, self.Y
            far = np.hypot(s, n)
            angle = np.degrees(np.arctan2(n, s))
            angle = np.where(angle < -100, angle + 360, angle)
            inside = (far < OUTER) & (np.hypot(s - SHIFT[0], n - SHIFT[1]) > INNER) & (angle > -60) & (angle < 201)
            self.gap = (distance_transform_edt(~inside) - distance_transform_edt(inside)) * PX
        else:
            self.gap = np.hypot(np.clip(np.abs(self.X) - 0.05, 0, 9), np.clip(np.abs(self.Y + 0.02) - 1.0, 0, 9))

    def orbit(self, turn, out=0.0):
        """Point de l'orbite (tours), décalé de `out` vers l'extérieur."""
        a = -2 * np.pi * np.asarray(turn)[..., None]
        return (ORBIT + np.asarray(out)[..., None]) * (np.cos(a) * E1 + np.sin(a) * E2)

    def view(self, p):
        """Écran (x, y) et profondeur d'un point relatif au centre de la lune."""
        return (p[..., 0], p[..., 1], p[..., 2]) if self.side else (p[..., 2], p[..., 1], -p[..., 0])

    def splat(self, x, y, weight):
        high, wide = self.X.shape
        col, row = ((x + self.half_w) / PX).astype(int), ((self.half_h - y) / PX).astype(int)
        ok = (col >= 0) & (col < wide) & (row >= 0) & (row < high)
        return np.bincount(row[ok] * wide + col[ok], weight[ok], wide * high).reshape(high, wide)

    def ribbon(self, t):
        """Fils de la queue : chaque grain est là où la tête est passée, écarté selon son âge."""
        turn = t / LOOP - self.ages[None, :]  # l'instant où la tête y était : les plis restent sur place
        x = self.ages / TAIL
        width = 0.035 + 0.33 * smooth(0, 0.34, x) * (1 - x) ** 0.8
        k, p = self.waves
        sway = 0.10 * np.sin(2 * np.pi * k[0][:, None] * turn + p[:, :1]) + 0.07 * np.sin(2 * np.pi * (k[1][:, None] + 3) * turn + p[:, 1:2])
        out = self.across[:, None] * width * (1 + 0.5 * sway) + (0.35 * sway + self.loose[:, None] * 0.26 * x) * x * 0.75
        lift = 0.05 * np.sin(2 * np.pi * (k[0][:, None] + 1) * turn + p[:, 2:3]) * (0.3 + x) + 0.1 * self.loose[:, None] * x * x
        points = self.orbit(turn, out)
        points = points + lift[..., None] * np.cross(E1, E2)
        shine = self.bright[:, None] * (0.55 + 0.45 * np.sin(2 * np.pi * (k[1][:, None] * 2 + 3) * turn + p[:, 3:4]) ** 2)
        fade = smooth(0, 0.012, x) * (1 - x) ** 0.75 * (1 + 1.6 * np.exp(-x / 0.1))
        px, py, deep = self.view(points)
        near = 0.8 + 0.2 * deep / ORBIT
        weight = np.broadcast_to(shine * fade, px.shape) * near
        grain = 2 * np.pi * ORBIT * TAIL / GRAINS / PX  # pixels parcourus par grain : densité par longueur de fil
        return self.splat(px.ravel(), py.ravel(), (weight * grain).ravel())

    def draw(self, t):
        shape = self.X.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        head = self.orbit(t / LOOP)
        hx, hy, _ = self.view(head)
        close = np.exp(-(((self.X - hx * 0.62) ** 2 + (self.Y - hy * 0.62) ** 2) / 0.55))  # la comète éclaire la lune

        # Clair de lune : halo du croissant, plus fort là où la comète passe
        breath = 0.85 + 0.15 * np.sin(2 * np.pi * t / LOOP)
        out = np.clip(self.gap, 0, 9)
        flick = np.clip(1 + 0.7 * self.flick(self.X * 3 + 9, self.Y * 3 + t / LOOP * 16), 0.3, 1.8)
        self.over("#1B36B8", np.exp(-((out / 0.3) ** 2)) * (0.3 + 0.25 * close) * breath)
        self.over("#5E93FF", np.exp(-((out / (0.1 + 0.07 * close * flick)) ** 2)) * (0.55 + 0.4 * close) * breath)
        self.over("#EAF4FF", smooth(0.03 + 0.035 * close * flick, 0.0, out) * (0.75 + 0.25 * close))

        # Le ruban : voile bleu profond, puis les fils
        threads = self.ribbon(t)
        fine = gaussian_filter(threads, 0.9)
        soft = gaussian_filter(threads, 7)
        wide = gaussian_filter(threads, 20)
        self.over("#13227E", np.clip(1 - np.exp(-wide * 1.5), 0, 1) * 0.6)
        veil = 1 - np.exp(-soft * 2.6)
        glow = 1 - np.exp(-fine * 0.42)
        tone = np.clip(0.14 + 0.28 * veil + 0.75 * glow, 0, 1)
        self.over(ramp(LIGHT, tone), np.clip(0.93 * veil + 0.9 * glow, 0, 0.97))

        for mote in self.motes:
            self.mote(mote, t)

        # La tête : une étoile blanche
        d = np.hypot(self.X - hx, self.Y - hy)
        self.over("#3F7BFF", np.exp(-((d / 0.2) ** 2)) * 0.75)
        self.over("#CFE6FF", np.exp(-((d / 0.095) ** 2)))
        self.star(hx, hy, 0.3 + 0.03 * np.sin(2 * np.pi * 6 * t / LOOP), 1.0, "#FFFFFF")

        side = np.minimum(self.half_w - np.abs(self.X), self.half_h - np.abs(self.Y))
        keep = smooth(0.01, 0.14, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, self.cell_w, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, self.cell_w, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#1E3BC8"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def over(self, color, a, view=None):
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        self.pre[view] = color * a[..., None] + self.pre[view] * (1 - a[..., None])
        self.total[view] = a + self.total[view] * (1 - a)

    def box(self, x, y, r):
        cols, rows = np.where(np.abs(self.X[0] - x) < r)[0], np.where(np.abs(self.Y[:, 0] - y) < r)[0]
        return np.s_[rows[0] : rows[-1] + 1, cols[0] : cols[-1] + 1] if len(rows) and len(cols) else None

    def star(self, x, y, r, shown, color):
        """Étoile à quatre branches fines, la verticale plus longue."""
        view = self.box(x, y, r * 1.5)
        if not view:
            return
        dx, dy = np.abs(self.X[view] - x) / r, np.abs(self.Y[view] - y) / (r * 1.35)
        arms = np.sqrt(dx) + np.sqrt(dy)
        self.over("#4F86FF", np.exp(-((np.hypot(dx, dy) / 0.42) ** 2)) * 0.6 * shown, view)
        self.over(color, smooth(1.02, 0.82, arms) * shown, view)

    def mote(self, m, t):
        old = (t - m["birth"]) % LOOP
        if old > m["life"]:
            return
        x = old / m["life"]
        p = self.orbit(m["birth"] / LOOP) + m["off"] * (0.6 + 0.8 * x) + m["speed"] * old + np.array([0, -0.1, 0]) * old * old
        px, py, _ = self.view(p)
        twinkle = 0.55 + 0.45 * np.sin(2 * np.pi * m["beat"] * t / LOOP * 2 + m["phase"])
        shown = float(smooth(0, 0.08, x) * smooth(1, 0.6, x))
        color = "#FFE7A8" if m["warm"] else "#F4FAFF"
        if m["big"]:
            self.star(px, py, m["r"] * (0.55 + 0.75 * twinkle), shown * (0.5 + 0.5 * twinkle), color)
            return
        view = self.box(px, py, 0.1)
        if view:
            d = np.hypot(self.X[view] - px, self.Y[view] - py)
            self.over("#3F7BFF", np.exp(-((d / (m["r"] * 2.6)) ** 2)) * 0.7 * shown, view)
            self.over(color, smooth(m["r"] + 0.004, m["r"] - 0.004, d) * shown * (0.35 + 0.65 * twinkle), view)


VIEWS = {"lunar": (True, 336), "lunar_end": (False, 300)}

if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    for name, view in VIEWS.items():
        with Pool() as pool:
            frames = pool.map(Lunar(*view).draw, [i / FRAMES * LOOP for i in picked], chunksize=1)
        pack(frames, name, sys.argv[1], "#1E3BC8")
