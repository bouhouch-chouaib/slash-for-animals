"""Feu autour d'une lame (doc 07 §3 bis) : UN SEUL dessin animé en boucle, comme l'eau (element_sheath.py).

    python tools/vfx/element_fire.py twin|fang|volcano <dossier de sortie>

Tout monte du même courant chaud. Les langues naissent sur le bord haut de la lame ; le courant les courbe,
les amincit, en arrache des bouts ; les braises montent dedans. Le bord bas rougeoie, et sur les lames de
lave des gouttes s'y étirent et tombent. Couleur = chaleur : blanc au pied, rouge au bout.

La lame est supposée penchée de TILT, pointe en haut : le haut du dessin doit rester vers le ciel (`Rise`
dans Config/BladeAuras, le jeu retourne l'image si besoin).

Sortie : <nom>_sheath_1.png à _5.png : 2 colonnes x 4 lignes, 40 images de 512 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

from element_sheath import pack, rgb, smooth

FRAMES, RATE = 40, 24
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 256, 2
TILT = np.radians(35)
UP = np.array([np.sin(TILT), np.cos(TILT)])  # le ciel, dans le repère (le long, en travers)
RISE = 2.4  # vitesse du courant chaud (studs/s)

# top, bottom : bords de la lame au fil de t (0 garde, 1 pointe), autour de l'axe courbé par Bend
BLADES = {
    "twin": dict(guard=0.66, tip=3.05, left=0.3, width=4.1, top=(0.15, 0.13), bottom=(0.15, 0.13), tall=0.78, gap=0.3, drips=0, sparks=20, seed=4),
    "fang": dict(guard=0.8, tip=4.5, left=0.4, width=5.6, top=(0.23, 0.19), bottom=(0.23, 0.19), tall=0.95, gap=0.4, drips=5, sparks=22, seed=9),
    "volcano": dict(guard=0.55, tip=4.1, left=0.1, width=5.6, top=(0.23, 0.41), bottom=(0.23, 0.41), tall=1.0, gap=0.46, drips=8, sparks=26, seed=36),
}

HEAT = [(0.0, "#D81E0A"), (0.16, "#F5380E"), (0.36, "#FF6A14"), (0.58, "#FFA320"), (0.78, "#FFDB4A"), (1.0, "#FFF9D8")]


def ramp(stops, v):
    xs = [x for x, _ in stops]
    cs = np.array([rgb(c) for _, c in stops])
    return np.dstack([np.interp(v, xs, cs[:, k]) for k in range(3)])


class Noise:
    """Bruit doux qui se répète : `across` cases en travers, `along` cases dans le sens du courant."""

    def __init__(self, seed, across, along):
        fine = 8
        grid = np.random.default_rng(seed).uniform(-1, 1, (along, across))
        big = gaussian_filter(np.kron(grid, np.ones((fine, fine))), fine * 0.55, mode="wrap")
        self.v, self.fine = big / np.abs(big).max(), fine

    def __call__(self, a, b):
        b, a = np.broadcast_arrays(np.atleast_1d(b) * self.fine, np.atleast_1d(a) * self.fine)
        return map_coordinates(self.v, [b, a], order=1, mode="grid-wrap")


class Fire:
    def __init__(self, name):
        for key, value in BLADES[name].items():
            setattr(self, key, value)
        self.px = self.width / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            self.left + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        rng = np.random.default_rng(self.seed)
        # Un tour de boucle = un tour de bruit : RISE * LOOP studs de courant
        self.cells = (14, 24)
        self.sway = Noise(self.seed, 40, 7)
        self.tear = [Noise(self.seed + 1, 64, self.cells[0]), Noise(self.seed + 2, 96, self.cells[1])]
        # Langues : place, hauteur, largeur, battements entiers par boucle
        self.tongues = []
        s = self.guard + 0.02
        big = True
        while s < self.tip - 0.04:
            u = (s - self.guard) / (self.tip - self.guard)
            height = self.tall * (rng.uniform(0.78, 1.05) if big else rng.uniform(0.38, 0.6)) * (0.72 + 0.4 * np.sin(np.pi * (0.1 + 0.75 * u)))
            self.tongues.append((s, height, self.gap * rng.uniform(0.42, 0.56) * (1 if big else 0.8), rng.integers(1, 3), rng.uniform(), rng.uniform()))
            s += self.gap * rng.uniform(0.5, 0.8)
            big = not big
        span = self.tip - self.guard
        self.embers = [
            dict(
                s=rng.uniform(self.guard, self.tip),
                birth=rng.uniform(0, LOOP),
                life=rng.uniform(0.6, 1.25),
                speed=RISE * rng.uniform(0.42, 0.72),
                r=rng.choice([0.012, 0.017, 0.024, 0.032]) * (self.width / 4.4),
                side=rng.uniform(-0.25, 0.25),
                turn=rng.uniform(),
            )
            for _ in range(self.sparks)
        ]
        self.drops = [
            dict(
                s=self.guard + span * (k + rng.uniform(0.25, 0.75)) / max(self.drips, 1) * 0.94,
                birth=(k * 0.618 % 1) * LOOP,
                r=rng.uniform(0.06, 0.098),
                hang=rng.uniform(0.26, 0.46),
            )
            for k in range(self.drips)
        ]

    def edge(self, s, pair):
        t = np.clip((s - self.guard) / (self.tip - self.guard), 0, 1)
        return (pair[0] + (pair[1] - pair[0]) * t) * np.clip(1 - np.clip((t - 0.86) / 0.14, 0, 1) ** 1.7, 0, 1) ** 0.65

    def flames(self, t):
        turn = t / LOOP
        # Hauteur dans le courant, et pied d'où vient cet air
        root = self.S
        for _ in range(3):
            h = (self.N - self.edge(root, self.top) * 0.6) / UP[1]
            root = self.S - h * UP[0]
        # Le courant ondule : l'onde monte avec lui, son ampleur grandit avec la hauteur
        lift = np.clip(h, 0, None)
        flow = lift / (RISE * LOOP)
        bend = self.sway(root * 2.1, flow * 7 - turn * 7)
        bend2 = self.sway(root * 4.3 + 17, flow * 14 - turn * 14)
        foot = root + (0.8 * bend + 0.26 * bend2) * self.gap * np.clip(lift / (0.45 * self.tall), 0, 1.5)
        # Langues : leur sommet bat, jamais deux ensemble
        reach = np.zeros_like(foot) + 0.04
        for s, height, wide, beat, phase, phase2 in self.tongues:
            now = height * (0.84 + 0.2 * np.sin(2 * np.pi * (beat * turn + phase)) + 0.1 * np.sin(2 * np.pi * (3 * turn + phase2)))
            away = np.abs(foot - s) / wide
            reach = np.maximum(reach, now * np.clip(1 - away, 0, 1) ** 0.62)
        ends = smooth(self.guard - 0.1, self.guard + 0.06, foot) * smooth(self.tip + 0.06, self.tip - 0.04, foot)
        reach = reach * ends
        heat = 1 - lift / np.maximum(reach, 1e-3)
        # Le courant arrache des bouts : même vitesse que l'onde
        a = self.tear[0](foot * 5.2, flow * self.cells[0] - turn * self.cells[0])
        b = self.tear[1](foot * 10, flow * self.cells[1] - turn * self.cells[1])
        rip = np.clip(lift / (0.8 * self.tall), 0, 1)
        heat = heat + (0.85 * a + 0.34 * b) * (0.14 + 0.95 * rip) - 0.04 * rip
        heat = np.where(reach > 0.02, heat, -1)
        return np.where(self.N > -0.3 * self.edge(self.S, self.top), heat, -1)

    def rim(self, t):
        """Bord bas : le feu lèche la lame et file vers la pointe."""
        turn = t / LOOP
        down = -self.N - self.edge(self.S, self.bottom)
        x = self.S - RISE * 0.5 * t  # une demi-vitesse : l'air est freiné contre la lame
        period = RISE * 0.5 * LOOP
        wave = self.tear[0](down * 4 + 3, x / period * self.cells[0])
        wave2 = self.tear[1](down * 5 + 9, x / period * self.cells[1])
        u = (self.S - self.guard) / (self.tip - self.guard)
        thick = (0.075 + 0.075 * wave + 0.04 * wave2) * (self.tall / 0.8)
        heat = 1 - np.clip(down + 0.05, 0, None) / np.maximum(thick + 0.05, 0.01)
        return np.where((u > -0.01) & (u < 1.0) & (self.N < 0), heat * 0.9, -1)

    def lava(self, t):
        """Gouttes : gonflent au bord, s'étirent en fil, tombent. Distance signée, positive dedans."""
        field = np.full(self.S.shape, -9.0)
        for d in self.drops:
            for turn in (0, LOOP):
                age = t + turn - d["birth"]
                if not 0 < age < 1.45 * LOOP * 0.72:
                    continue
                foot = np.array([d["s"], -float(self.edge(np.array(d["s"]), self.bottom)) + 0.03])
                grow = 0.75
                if age < grow:
                    k = age / grow
                    long, size, link = d["hang"] * k**2.2, d["r"] * smooth(0, 0.55, k), 1.0
                else:
                    f = age - grow
                    long, size, link = d["hang"] + 2.2 * d["hang"] / grow * f + 2.6 * f * f, d["r"], float(smooth(0.3, 0.0, f))
                fade = float(smooth(1.02, 0.8, age))
                at = foot - UP * long
                ds, dn = self.S - at[0], self.N - at[1]
                # Goutte : ronde en bas, pointue en haut
                up = ds * UP[0] + dn * UP[1]
                off = np.abs(ds * UP[1] - dn * UP[0])
                tail = np.clip(up / (size * 2.6 + 1e-6), 0, 1)
                bead = (size * fade) * (1 - tail) ** 0.8 - np.hypot(off, np.minimum(up, 0)) - np.where(up > size * 2.6, 9, 0)
                field = np.maximum(field, bead)
                if link > 0.02:
                    v = np.clip(up / max(long, 1e-3), 0, 1)
                    wide = size * ((0.34 + 0.6 * v**3) * link + 0.9 * np.exp(-((v / 0.22) ** 2)) * link**0.5)
                    thread = np.where((up > -0.0) & (up < long + 0.05), wide - off, -9)
                    field = np.maximum(field, thread)
        return field

    def draw(self, t):
        heat = self.flames(t)
        low = self.rim(t)
        hot = np.maximum(heat, low)
        alpha = smooth(0.0, 0.07, hot)
        col = ramp(HEAT, np.clip(hot * 1.08, 0, 1))
        solid = 0.86 + 0.14 * smooth(0.1, 0.4, hot)
        out_a = alpha * solid
        # Halo : l'air chaud autour des flammes
        glow = gaussian_filter(alpha, 0.07 / self.px) * 0.42
        pre = col * out_a[..., None]
        pre = pre + (rgb("#FF6A1E") * glow[..., None]) * (1 - out_a[..., None])
        total = out_a + glow * (1 - out_a)

        def over(color, a):
            nonlocal pre, total
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        if self.drops:
            field = self.lava(t)
            a = smooth(-0.004, 0.008, field)
            inside = np.clip(field / 0.04, 0, 1)
            over(ramp([(0, "#E02A0C"), (0.3, "#FF6A14"), (0.65, "#FFB428"), (1, "#FFF0A0")], inside), a)
        for e in self.embers:
            for turn in (0, LOOP):
                age = t + turn - e["birth"]
                if not 0 < age < e["life"]:
                    continue
                x = age / e["life"]
                rise = e["speed"] * age
                flow = rise / (RISE * LOOP)
                bend = float(self.sway(e["s"] * 2.1, flow * 7 - t / LOOP * 7)[0]) * self.gap * 0.9 * min(rise / 0.4, 1.3)
                s = e["s"] + rise * UP[0] + (bend + e["side"] * x) * UP[1]
                n = float(self.edge(np.array(e["s"]), self.top)) * 0.5 + rise * UP[1] - (bend + e["side"] * x) * UP[0]
                r = e["r"] * float(smooth(0, 0.1, x)) * (1 - x**2)
                if r < 0.003:
                    continue
                # Braise : losange étiré dans le sens du courant
                ds, dn = self.S - s, self.N - n
                d = np.abs(ds * UP[0] + dn * UP[1]) / 1.7 + np.abs(ds * UP[1] - dn * UP[0])
                over(ramp([(0, "#FF4A10"), (0.45, "#FFB02A"), (1, "#FFF6C0")], np.clip((1 - d / (r * 1.4)) * 1.3 - 0.5 * x, 0, 1)), smooth(r * 1.4 + 0.004, r * 1.4 - 0.006, d))
        side = np.minimum(np.minimum(self.S - self.left, self.left + self.width - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.07, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#FF6A1E"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    with Pool() as pool:
        frames = pool.map(Fire(sys.argv[1]).draw, [i / FRAMES * LOOP for i in range(FRAMES)])
    pack(frames, sys.argv[1], sys.argv[2], "#FF6A1E")
