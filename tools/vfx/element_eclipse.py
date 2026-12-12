"""Éclipse de la Hache d'Éclipse (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_eclipse.py <dossier de sortie> [images]

La lune noire de la hache cache un soleil : sa couronne de feu s'échappe tout autour en flammes spirales, plus longues
du côté du tranchant. En bas, vers le manche, l'ombre coule en volutes violettes trouées de noir. Tout part de la
lune : la matière suit des spirales vers l'extérieur, et des braises sont emportées par le même courant.

Le dessin est rond autour de la lune. La même image sert donc de côté et en bout de lame (`End` dans
Config/BladeAuras) : quand la hache se présente par la tranche, on voit l'éclipse complète.
Repère : en largeur, du dos vers le tranchant ; en hauteur, le long du manche, la lune au milieu.
Sortie : eclipse_sheath_1.png à _5.png : 3 colonnes x 3 lignes, 45 images de 340 x 340 px.
"""
import sys

import numpy as np

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 45, 15
LOOP = FRAMES / RATE
CELL, OVER, WIDTH = 340, 2, 5.0
MOON = 0.56  # rayon du disque (tools/blades/designs.py, eclipse_axe)
TRAVEL = 3.6  # chemin du feu en une boucle (studs)
DRIFT = 1.8  # chemin de l'ombre

FIRE = [(0.0, "#3A0B08"), (0.18, "#8E2208"), (0.38, "#E8590C"), (0.58, "#FF9A1C"), (0.76, "#FFCB4A"), (0.9, "#FFEFAE"), (1.0, "#FFFFFF")]
SHADE = [(0.0, "#08040F"), (0.22, "#1D0B45"), (0.45, "#4A17B8"), (0.66, "#8A35FF"), (0.85, "#CF8CFF"), (1.0, "#FBE6FF")]


class Eclipse:
    def __init__(self):
        self.px = WIDTH / (CELL * OVER)
        self.X, self.Y = np.meshgrid((np.arange(CELL * OVER) + 0.5) * self.px - WIDTH / 2, WIDTH / 2 - (np.arange(CELL * OVER) + 0.5) * self.px)
        self.R, self.A = np.maximum(np.hypot(self.X, self.Y), 0.05), np.arctan2(self.Y, self.X)
        # Couches de bruit : (cases sur un tour, cases par chemin, force)
        self.flames = [(Noise(61 + k, n, p), n, p, w) for k, (n, p, w) in enumerate([(13, 4, 1.0), (27, 8, 0.65), (56, 17, 0.4), (112, 36, 0.22)])]
        self.smoke = [(Noise(81 + k, n, p), n, p, w) for k, (n, p, w) in enumerate([(15, 4, 1.0), (31, 8, 0.8), (64, 17, 0.55), (130, 36, 0.34)])]
        self.warp = Noise(91, 12, 3), Noise(92, 12, 3)
        self.curl = Noise(93, 26, 7), Noise(94, 26, 7)
        self.holes = [Noise(95, 30, 8), Noise(97, 62, 17)]
        self.vein = Noise(96, 38, 9)
        rng = np.random.default_rng(24)
        self.embers = []
        for k in range(150):
            big = k % 15 == 0
            self.embers.append(
                dict(
                    birth=rng.uniform(0, LOOP), life=rng.uniform(0.8, 1.8), angle=rng.uniform(-np.pi, np.pi), r0=rng.uniform(0.75, 1.5),
                    speed=rng.uniform(0.35, 0.95), sway=rng.uniform(0.02, 0.07), phase=rng.uniform(0, 6.28),
                    r=rng.uniform(0.11, 0.17) if big else rng.choice([0.011, 0.015, 0.02, 0.026]), big=big,
                )
            )  # fmt: skip

    def swirl(self, r, twist):
        return twist * np.log(np.maximum(r, 0.2) / MOON)

    def cloud(self, layers, angle, way, travel):
        """Nuages portés par le courant : `angle` en tours (se referme), `way` chemin en studs, déjà décalé du temps."""
        return sum(w * noise(angle * n, way / travel * p) for noise, n, p, w in layers)

    def over(self, color, a, view=None):
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        self.pre[view] = color * a[..., None] + self.pre[view] * (1 - a[..., None])
        self.total[view] = a + self.total[view] * (1 - a)

    def shadow(self, t):
        """L'ombre : volutes violettes trouées de noir, en bas et vers le dos, qui s'enroulent à contresens du feu."""
        turn = (self.A - self.swirl(self.R, 1.15)) / (2 * np.pi)
        way = self.R - DRIFT * t / LOOP
        # Deux brassages, un grand et un petit : les volutes se plissent et s'enroulent sur elles-mêmes
        dx = self.warp[0](turn * 12, way / DRIFT * 3) + 0.55 * self.curl[0](turn * 26, way / DRIFT * 7)
        dy = self.warp[1](turn * 12, way / DRIFT * 3) + 0.55 * self.curl[1](turn * 26, way / DRIFT * 7)
        u, v = turn + 0.042 * dx, way + 0.26 * dy
        puff = self.cloud(self.smoke, u, v, DRIFT)
        facing = np.cos(self.A - np.radians(-105))  # 1 vers le manche
        wide = smooth(-0.45, 0.6, facing)
        end = 1.3 + 0.9 * wide + 0.12 * self.warp[0](self.A / (2 * np.pi) * 12 + 3, t / LOOP * 3)
        x = np.clip((self.R - MOON) / (end - MOON), 0, 3)
        field = 1.02 - 0.98 * x**2.0 + 0.66 * puff * (0.3 + 0.7 * np.clip(x * 1.4, 0, 1)) - 0.14 * (1 - wide)
        vein = np.clip(1 - np.abs(self.vein(u * 38, v / DRIFT * 9)) / 0.15, 0, 1) ** 1.8
        hole = self.holes[0](u * 30 + 4, v / DRIFT * 8) + 0.6 * self.holes[1](u * 62 + 9, v / DRIFT * 17)
        hole = smooth(0.3, 0.5, hole) * smooth(0.22, 0.5, field)
        body = np.clip(field, 0, 1)
        edge = np.exp(-(((field - 0.2) / 0.1) ** 2))  # le bord des volutes s'allume
        tone = np.clip(0.3 + 0.24 * body + 0.3 * puff + 0.4 * vein * smooth(0.05, 0.4, field) + 0.14 * edge, 0, 1)
        tone = tone * (1 - 0.9 * hole)
        self.over("#3A14A0", np.exp(-np.clip(x - 0.7, 0, 9) * 3.6) * 0.42 * wide)
        return ramp(SHADE, tone), smooth(0.06, 0.3, field) * 0.95

    def fire(self, t):
        turn = (self.A + self.swirl(self.R, 0.85)) / (2 * np.pi)
        way = self.R - TRAVEL * t / LOOP
        dx = self.warp[0](turn * 12 + 5, way / TRAVEL * 6)
        puff = self.cloud(self.flames, turn + 0.016 * dx, way, TRAVEL)
        end = 1.74 + 0.26 * np.cos(self.A) + 0.24 * np.sin(self.A) + 0.12 * self.warp[1](self.A / (2 * np.pi) * 12, t / LOOP * 3)
        x = np.clip((self.R - MOON) / (end - MOON), 0, 3)
        field = 1.0 - 1.14 * x**1.35 + 0.86 * puff * (0.2 + 0.8 * np.clip(x, 0, 1))
        ring = np.exp(-np.clip(self.R - MOON - 0.05, 0, 9) / 0.2)
        tone = np.clip(0.12 + 0.62 * field + 0.5 * ring + 0.1 * puff, 0, 1)
        heat = np.exp(-np.clip(x - 0.7, 0, 9) * 3.0)
        self.over("#FF7A14", heat * 0.42)
        return ramp(FIRE, tone), smooth(0.14, 0.42, field) * 0.97

    def draw(self, t):
        shape = self.X.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        shade, dark = self.shadow(t)
        self.over(shade, dark)
        flame, hot = self.fire(t)
        # Vers le manche, l'ombre repasse devant le feu
        low = smooth(0.25, 0.8, np.cos(self.A - np.radians(-105))) * smooth(0.75, 1.15, self.R)
        self.over(flame, hot)
        self.over(shade, dark * low * 0.92)

        # La lune cache le soleil : disque noir, liseré blanc, et l'éclat du « diamant »
        beat = 0.5 + 0.5 * np.sin(2 * np.pi * t / LOOP)
        rim = self.R - MOON
        self.over("#FFF6D6", np.exp(-((rim / 0.05) ** 2)) * 0.95)
        crater = 0.5 + 0.5 * self.smoke[1][0](self.X * 5 + 40, self.Y * 1.4 + 2)
        self.over(rgb("#0D0818") + (rgb("#33264F") - rgb("#0D0818")) * (crater * smooth(0.0, 0.5, self.R))[..., None], smooth(0.0, -0.03, rim))

        for ember in self.embers:
            self.ember(ember, t)
        self.star(MOON * np.cos(0.9) * 1.04, MOON * np.sin(0.9) * 1.04, 0.34 + 0.14 * beat, 1.0, "#FFFFFF", "#FFB43C")

        side = WIDTH / 2 - np.maximum(np.abs(self.X), np.abs(self.Y))
        keep = smooth(0.015, 0.34, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL, OVER, CELL, OVER, 3).mean((1, 3))
        total = total.reshape(CELL, OVER, CELL, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#7A2A90"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def box(self, x, y, r):
        c0, c1 = int((x - r + WIDTH / 2) / self.px), int((x + r + WIDTH / 2) / self.px) + 1
        r0, r1 = int((WIDTH / 2 - y - r) / self.px), int((WIDTH / 2 - y + r) / self.px) + 1
        c0, r0, size = max(c0, 0), max(r0, 0), self.X.shape[0]
        return np.s_[r0:r1, c0:c1] if c1 > c0 and r1 > r0 and c0 < size and r0 < size else None

    def star(self, x, y, r, shown, color, halo):
        view = self.box(x, y, r * 1.6)
        if view and shown > 0.01:
            dx, dy = np.abs(self.X[view] - x) / r, np.abs(self.Y[view] - y) / (r * 1.2)
            self.over(halo, np.exp(-((np.hypot(dx, dy) / 0.45) ** 2)) * 0.65 * shown, view)
            self.over(color, smooth(1.02, 0.8, np.sqrt(dx) + np.sqrt(dy)) * shown, view)

    def ember(self, e, t):
        old = (t - e["birth"]) % LOOP
        if old > e["life"]:
            return

        def place(a):
            r = e["r0"] + e["speed"] * a
            angle = e["angle"] - self.swirl(r, 0.85) + e["sway"] * np.sin(6 * a + e["phase"])
            return np.array([r * np.cos(angle), r * np.sin(angle)])

        x = old / e["life"]
        at, past = place(old), place(max(old - 0.09, 0))
        shown = float(smooth(0, 0.12, x) * smooth(1, 0.6, x))
        cold = np.cos(np.arctan2(at[1], at[0]) - np.radians(-105)) > 0.45
        color, halo = ("#F3D2FF", "#8A35FF") if cold else ("#FFF0B0" if x < 0.55 else "#FFC44A", "#FF7A14")
        if e["big"]:
            self.star(*at, e["r"] * (0.7 + 0.5 * np.sin(9 * old + e["phase"]) ** 2), shown, color, halo)
            return
        view = self.box(*at, 0.24)
        if not view:
            return
        d = past - at
        px, py = self.X[view] - at[0], self.Y[view] - at[1]
        u = np.clip((px * d[0] + py * d[1]) / max(d @ d, 1e-6), 0, 1)
        gap, wide = np.hypot(px - u * d[0], py - u * d[1]), e["r"] * (1 - 0.7 * u)
        self.over(halo, np.exp(-((gap / (wide * 2.5 + 0.004)) ** 2)) * 0.6 * shown, view)
        self.over(color, smooth(wide + 0.006, wide - 0.006, gap) * shown, view)


def one(t):
    return Eclipse().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "eclipse", sys.argv[1], "#7A2A90")
