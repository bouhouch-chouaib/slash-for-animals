"""Énergie du néant de la Déchireuse (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_void.py <dossier de sortie>

Un trou noir s'ouvre à côté de la lame et tout le mouvement vient de lui : l'énergie qui fuit des tranchants
court vers la pointe, se recourbe, s'enroule et y tombe ; des éclats de roche noire arrachés à la lame suivent
le même courant, plus lourds. De l'autre côté, le courant se défait en volutes. Même calcul que l'encre du
Kunaï (element_shadow) : pour chaque pixel, on remonte le courant et on compte l'énergie ramassée.
L'énergie jeune est blanche et violette, la vieille devient une fumée noire.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : void_sheath_1.png à _7.png : 2 colonnes x 3 lignes, 42 images de 512 x 340 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 42, 16
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 340, 2
LEFT, WIDTH = 0.35, 7.0
GUARD, TIP = 0.95, 5.9  # la lame (studs depuis la prise)
FLOW = 2.3  # courant au ras de la lame (studs/s)
MEMORY = 2.3  # âge maximum de l'énergie (s)
STEP = 0.03
HOLE = (3.7, 1.22)  # le trou noir
CORE = 0.27

VOID = [(0.0, "#07040F"), (0.22, "#1B0B4A"), (0.45, "#5122E6"), (0.68, "#8F4DFF"), (0.86, "#DDB0FF"), (1.0, "#FFF4FF")]


def half(s):
    """Demi-largeur de la lame, dents moyennées (tools/blades/designs.py, void_render)."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return np.where(t < 0.78, 0.53, 0.53 * (1 - np.clip((t - 0.78) / 0.22, 0, 1)) ** 0.9)


class Void:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            (LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px).astype(np.float32),
            (self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px).astype(np.float32),
        )
        rng = np.random.default_rng(22)
        self.leak = Noise(8, 64, 16)
        self.grain = Noise(31, 64, 16)
        self.bite = Noise(5, 8, 16)  # 8 cases : se referme sur un tour
        self.whirls = [((k + rng.uniform(-0.1, 0.1)) * LOOP / 3, rng.uniform(0.9, 1.15), rng.uniform(0.95, 1.1)) for k in range(3)]
        # Éclats : (s de départ, bord, naissance, vie, demi-longueur, tour, vitesse de rotation)
        self.shards = [
            (at, side, (k + rng.uniform(-0.15, 0.15)) * LOOP / 8 % LOOP, life, size, rng.uniform(0, 6.28), rng.choice([-1, 1]) * rng.uniform(0.8, 1.7))
            for k, (at, side, life, size) in enumerate(
                [
                    (1.7, 1, 2.2, 0.26),
                    (3.2, -1, 2.0, 0.32),
                    (5.1, 1, 1.9, 0.24),
                    (1.5, -1, 2.3, 0.24),
                    (2.6, 1, 1.9, 0.2),
                    (4.5, -1, 1.9, 0.22),
                    (5.5, 1, 1.9, 0.17),
                    (2.3, -1, 2.1, 0.38),
                ]
            )
        ]

    def flow(self, s, n, t):
        """Vitesse du courant en (s, n) à l'instant t."""
        near = np.exp(-((n / 0.8) ** 2))
        vs = FLOW * (0.12 + 0.88 * near) * (1 - 0.72 * smooth(TIP - 0.9, TIP + 0.9, s))
        vn = 0.35 * np.sin(2 * np.pi * (s * 0.45 - 2 * t / LOOP)) * smooth(TIP - 0.8, TIP + 0.5, s)
        # Le trou noir : il fait tourner et il aspire
        ds, dn = s - HOLE[0], n - HOLE[1]
        r2 = ds * ds + dn * dn + 1e-4
        reach = np.exp(-r2 / 1.5**2)
        spin = 1.9 * (1 - np.exp(-r2 / 0.3**2)) / r2 * reach
        pull = 0.36 * (1 - np.exp(-r2 / 0.22**2)) / r2 * reach
        vs = vs - dn * spin - ds * pull
        vn = vn + ds * spin - dn * pull
        for birth, force, pace in self.whirls:
            for turn in (-1, 0, 1):
                age = t - birth - turn * LOOP
                if not 0 < age < 2.3:
                    continue
                at = GUARD + 0.2 + 1.6 * pace * age
                out = -(float(half(np.array(at))) + 0.2 + 0.12 * age)
                power = 3.4 * force * float(smooth(0.0, 0.6, age) * smooth(2.3, 1.3, age))
                core = 0.17 + 0.05 * age
                ds, dn = s - at, n - out
                r2 = ds * ds + dn * dn + 1e-5
                turning = -power / (2 * np.pi) * (1 - np.exp(-r2 / core**2)) / r2
                vs = vs - dn * turning
                vn = vn + ds * turning
        return vs, vn

    def carry(self, s, n, t, dt):
        vs, vn = self.flow(s, n, t)
        vs, vn = self.flow(s + vs * dt / 2, n + vn * dt / 2, t + dt / 2)
        return s + vs * dt, n + vn * dt

    def energy(self, t):
        s, n = self.S.copy(), self.N.copy()
        dens, ages, veins = np.zeros_like(s), np.zeros_like(s), np.zeros_like(s)
        for k in range(int(MEMORY / STEP)):
            age = (k + 0.5) * STEP
            off = (np.abs(n) - half(s)) / 0.085
            seep = np.exp(-off * off) * smooth(GUARD + 0.25, GUARD + 0.95, s) * smooth(TIP + 0.1, TIP - 0.1, s)
            when = (t - age) / LOOP
            seep = seep * np.clip(0.5 + 2.0 * self.leak(s * 2.6 + 9 * np.tanh(n / 0.1), when * 16), 0.03, 2)
            # Autour du trou : des bras de matière naissent au large et s'enroulent en tombant
            ds, dn = s - HOLE[0], n - HOLE[1]
            turn = np.arctan2(dn, ds) / (2 * np.pi)
            arms = 0.5 + 0.5 * np.cos(2 * np.pi * (2 * turn - when))
            ring = np.exp(-(((np.hypot(ds, dn) - 0.85) / 0.13) ** 2)) * arms**3
            seep = seep + 0.75 * ring * smooth(0.5, 0.75, np.abs(n))
            seep = seep * np.exp(-((age / 1.25) ** 2)) * smooth(MEMORY, MEMORY - 0.5, age)
            dens += seep
            ages += seep * age
            veins += seep * self.grain(s * 5 + 9 * np.tanh(n / 0.1), when * 48)
            s, n = self.carry(s, n, t - k * STEP, -STEP)
        return dens * STEP / 0.055, ages / np.maximum(dens, 1e-4), veins / np.maximum(dens, 1e-2)

    def shard(self, item, t):
        """Place, taille, angle et roulis d'un éclat à l'instant t, ou None."""
        at, side, birth, life, size, angle, spin = item
        for turn in (0, LOOP):
            old = t + turn - birth
            if 0 < old < life:
                break
        else:
            return None
        s, n = np.array(at), np.array(side * (float(half(np.array(at))) + 0.02))
        steps = max(int(old / 0.04), 1)
        for k in range(steps):
            vs, vn = self.flow(s, n, birth + k * old / steps)
            dt = old / steps * 0.62  # lourd : il traîne derrière le courant
            s, n = s + vs * dt, n + vn * dt + side * 0.42 * np.exp(-k * old / steps / 0.6) * dt
        x = old / life
        gap = float(np.hypot(s - HOLE[0], n - HOLE[1]))
        grow = float(smooth(0, 0.18, x) * smooth(1, 0.82, x) * smooth(CORE * 0.7, CORE + 0.4, gap))
        return float(s), float(n), size * grow, angle + spin * old, angle * 2 + 2.2 * spin * old

    def draw(self, t):
        pre = np.zeros(self.S.shape + (3,))
        total = np.zeros(self.S.shape)

        def over(color, a):
            nonlocal pre, total
            color = np.broadcast_to(rgb(color), pre.shape) if isinstance(color, str) else color
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        dens, age, veins = self.energy(t)
        dens = gaussian_filter(dens, 1.3) * smooth(self.high / 2 - 0.05, self.high / 2 - 0.6, np.abs(self.N))
        gap = np.hypot(self.S - HOLE[0], self.N - HOLE[1])
        off = np.abs(self.N) - half(self.S)
        along = smooth(GUARD - 0.05, GUARD + 0.3, self.S) * smooth(TIP + 0.08, TIP - 0.1, self.S)
        veil = 1 - np.exp(-dens * 1.5)

        shade = gaussian_filter(veil, 0.09 / self.px)
        over("#12072E", np.clip(shade * 1.3, 0, 1) * 0.6)
        over("#5122E6", np.exp(-((off / 0.2) ** 2)) * along * smooth(GUARD, GUARD + 0.9, self.S) * 0.6)
        # Dans la lame : un courant plein. Elle le cache quand on la voit à plat ; de dos, par la tranche, il
        # relie les deux tranchants, qui sinon flotteraient de chaque côté
        across = np.clip(np.abs(self.N) / np.maximum(half(self.S), 0.02), 0, 1)
        start = smooth(GUARD + 0.75 * across**2 - 0.1, GUARD + 0.75 * across**2 + 0.5, self.S)  # part en pointe de la garde
        rush = self.leak(self.N * 7 + 20, self.S * 1.6 - t / LOOP * 16) + 0.5 * self.grain(self.N * 14 + 9, self.S * 2.4 - t / LOOP * 16)
        over(ramp(VOID, np.clip(0.3 + 0.2 * across**3 + 0.42 * rush, 0.05, 0.85)), smooth(0.04, -0.06, off) * along * start * 0.94)
        fold = np.hypot(*np.gradient(gaussian_filter(veil, 1.1))) / self.px
        fold = smooth(0.7, 4.5, fold)
        young = np.exp(-((age / 0.85) ** 2))
        fall = np.exp(-(((gap - CORE - 0.1) / 0.22) ** 2))  # l'énergie se ravive en tombant dans le trou
        young = np.maximum(young, 0.85 * fall)
        # Nervures : la trace de chaque bouffée, étirée par le courant
        veins = gaussian_filter(veins, 1.0)
        thread = np.exp(-((veins / 0.09) ** 2)) * smooth(0.3, 0.8, veil)
        heat = np.clip(0.02 + 0.22 * veins + 0.3 * thread * (0.25 + 0.75 * young) + 0.5 * veil * (0.15 + 0.85 * young) + 0.55 * fold * (0.2 + 0.8 * young), 0, 1)
        over(ramp(VOID, heat), smooth(0.05, 0.45, veil) * np.clip(0.5 + 0.3 * veil + 0.4 * fold, 0, 0.96))
        # Le trou : noir, bord rongé par ce qui y tombe
        bite = 0.05 * self.bite(np.arctan2(self.N - HOLE[1], self.S - HOLE[0]) / (2 * np.pi) * 8, t / LOOP * 16)
        over("#040208", smooth(CORE + 0.13, CORE - 0.03, gap + bite))
        spark = np.clip(0.35 + 1.5 * self.leak(self.S * 2.2 + 11 * np.sign(self.N), t / LOOP * 16), 0.06, 1)
        over("#F3E2FF", np.exp(-((off / 0.035) ** 2)) * along * smooth(GUARD, GUARD + 1.1, self.S) * spark * 0.8)

        for item in self.shards:
            made = self.shard(item, t)
            if not made or made[2] < 0.015:
                continue
            s, n, size, angle, roll = made
            x = (self.S - s) * np.cos(angle) + (self.N - n) * np.sin(angle)
            y = (self.N - n) * np.cos(angle) - (self.S - s) * np.sin(angle)
            wide = size * (0.46 + 0.1 * np.cos(roll))
            x = x - 0.22 * size * np.sign(y) * np.clip(1 - np.abs(y) / wide, 0, 1)  # silhouette de roche, pas de losange parfait
            inside = (1 - np.abs(x) / size - np.abs(y) / wide) * wide
            ridge = y - wide * 0.45 * np.sin(roll) * np.clip(1 - np.abs(x) / size, 0, 1)
            over("#6A35FF", np.exp(-((np.clip(-inside, 0, None) / 0.05) ** 2)) * 0.6)
            face = np.where(ridge > 0, np.where(x > 0.1 * size, 0.0, 1.0), np.where(x > -0.15 * size, 2.0, 3.0))
            tone = np.array([rgb("#4A4368"), rgb("#2A2442"), rgb("#171127"), rgb("#0B0716")])[face.astype(int)]
            over(tone, smooth(-0.006, 0.006, inside))
            edge = np.exp(-(((inside - 0.012) / 0.012) ** 2)) * np.where(ridge > 0, 1, 0.45)
            over("#B88CFF", edge * smooth(0.03, 0.08, np.array(size)))

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.02, 0.22, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#1B0B4A"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool() as pool:
        frames = pool.map(Void().draw, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "void", sys.argv[1], "#1B0B4A")
