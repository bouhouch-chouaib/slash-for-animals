"""Encre d'ombre du Kunaï de l'Ombre (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_shadow.py <dossier de sortie>

L'encre suinte des tranchants. Un courant la porte de la garde à la pointe, et des tourbillons qui descendent
le long des deux bords l'arrachent et l'enroulent. Rien n'est dessiné à la main : pour chaque pixel, on remonte
le courant dans le temps et on compte l'encre ramassée au passage. Les gouttes sont portées par le même courant.
Il se répète au bout de LOOP secondes : boucle exacte.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : shadow_sheath_1.png à _3.png : 3 colonnes x 6 lignes, 54 images de 336 x 168 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 54, 20
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 336, 168, 2
LEFT, WIDTH = 0.1, 3.3
GUARD, TIP = 0.5, 2.12  # la lame (studs depuis la prise)
FLOW = 1.25  # courant au ras de la lame (studs/s)
MEMORY = 1.7  # âge maximum de l'encre (s)
STEP = 0.025

INK = [(0.0, "#1B0B45"), (0.3, "#3C1792"), (0.55, "#7A2FF0"), (0.8, "#B06CFF"), (1.0, "#F1E4FF")]


def half(s):
    """Demi-largeur de la lame (tools/blades/designs.py, shadow_kunai)."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    open_ = 0.1 + 0.2 * (t / 0.2) ** 0.8
    return np.where(t < 0.2, open_, 0.3 * (1 - np.clip((t - 0.2) / 0.8, 0, 1)) ** 0.85)


class Shadow:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            (LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px).astype(np.float32),
            (self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px).astype(np.float32),
        )
        rng = np.random.default_rng(6)
        self.leak = Noise(3, 40, 18)
        # Tourbillons : trois par bord et par boucle, décalés d'un bord à l'autre
        self.whirls = []
        for side in (1, -1):
            for k in range(3):
                birth = (k + (0 if side > 0 else 0.5) + rng.uniform(-0.12, 0.12)) * LOOP / 3
                self.whirls.append((side, birth, rng.uniform(0.85, 1.15), rng.uniform(0.95, 1.15)))
        self.drops = [
            (0.75 + 1.3 * ((k * 0.39 + 0.2 * side) % 1), side, (k + 0.25 * side + rng.uniform(-0.15, 0.15)) * LOOP / 6 % LOOP, rng.uniform(0.9, 1.5), rng.choice([0.026, 0.034, 0.044]))
            for side in (1, -1)
            for k in range(6)
        ]

    def flow(self, s, n, t):
        """Vitesse du courant en (s, n) à l'instant t."""
        near = np.exp(-((n / 0.34) ** 2))
        vs = FLOW * (0.25 + 0.75 * near) * (1 - 0.75 * smooth(TIP - 0.1, TIP + 0.8, s))
        # Après la pointe, le sillage ondule
        vn = 0.3 * np.sin(2 * np.pi * (s * 0.8 - 2 * t / LOOP)) * smooth(TIP - 0.2, TIP + 0.5, s)
        for side, birth, force, pace in self.whirls:
            for turn in (-1, 0, 1):
                age = t - birth - turn * LOOP
                if not 0 < age < 2.5:
                    continue
                at = GUARD - 0.05 + 0.8 * pace * age
                out = side * (float(half(np.array(at))) + 0.1 + 0.1 * age)
                power = 1.0 * force * float(smooth(0.0, 0.5, age) * smooth(2.5, 1.7, age))
                core = 0.11 + 0.05 * age
                ds, dn = s - at, n - out
                r2 = ds * ds + dn * dn + 1e-5
                spin = side * power / (2 * np.pi) * (1 - np.exp(-r2 / core**2)) / r2
                vs = vs - dn * spin
                vn = vn + ds * spin
        return vs, vn

    def carry(self, s, n, t, dt):
        vs, vn = self.flow(s, n, t)
        vs, vn = self.flow(s + vs * dt / 2, n + vn * dt / 2, t + dt / 2)
        return s + vs * dt, n + vn * dt

    def ink(self, t):
        """Encre ramassée en remontant le courant, et son âge moyen."""
        s, n = self.S.copy(), self.N.copy()
        dens, ages = np.zeros_like(s), np.zeros_like(s)
        for k in range(int(MEMORY / STEP)):
            age = (k + 0.5) * STEP
            off = (np.abs(n) - half(s)) / 0.035
            seep = np.exp(-off * off) * smooth(GUARD - 0.06, GUARD + 0.1, s) * smooth(TIP + 0.05, TIP - 0.05, s)
            # Elle suinte par poussées
            when = (t - age) / LOOP
            seep = seep * np.clip(0.55 + 1.9 * self.leak(s * 4.5 + 5 * np.tanh(n / 0.04), when * 18), 0.04, 2)
            seep = seep * np.exp(-((age / 0.95) ** 2)) * smooth(MEMORY, MEMORY - 0.4, age)
            dens += seep
            ages += seep * age
            s, n = self.carry(s, n, t - k * STEP, -STEP)
        return dens * STEP / 0.06, ages / np.maximum(dens, 1e-4)

    def draw(self, t):
        pre = np.zeros(self.S.shape + (3,))
        total = np.zeros(self.S.shape)

        def over(color, a):
            nonlocal pre, total
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        dens, age = self.ink(t)
        dens = gaussian_filter(dens, 0.8)
        # Lueur du tranchant
        off = np.abs(self.N) - half(self.S)
        along = smooth(GUARD - 0.02, GUARD + 0.15, self.S) * smooth(TIP + 0.04, TIP - 0.05, self.S)
        veil = 1 - np.exp(-dens * 1.5)
        shade = gaussian_filter(veil, 0.04 / self.px)
        over(np.broadcast_to(rgb("#22104F"), pre.shape), np.clip(shade * 1.25, 0, 1) * 0.5)
        over(np.broadcast_to(rgb("#7A2FF0"), pre.shape), np.exp(-((off / 0.09) ** 2)) * along * 0.55)
        # Liquide : sombre au cœur des nappes minces, clair sur leurs plis et leurs bords
        fold = np.hypot(*np.gradient(gaussian_filter(veil, 1.1))) / self.px
        fold = smooth(1.5, 9.0, fold)
        young = np.exp(-((age / 0.7) ** 2))
        heat = np.clip(0.12 + 0.5 * veil * (0.45 + 0.55 * young) + 0.5 * fold * (0.35 + 0.65 * young), 0, 1)
        over(ramp(INK, heat), smooth(0.05, 0.45, veil) * np.clip(0.42 + 0.3 * veil * young + 0.45 * fold, 0, 0.95))
        over(np.broadcast_to(rgb("#E9DDFF"), pre.shape), np.exp(-((off / 0.022) ** 2)) * along * 0.9)

        for at, side, birth, life, r in self.drops:
            for turn in (0, LOOP):
                old = t + turn - birth
                if not 0 < old < life:
                    continue
                s, n = np.array(at), np.array(side * float(half(np.array(at))) + side * 0.03)
                steps = max(int(old / STEP), 1)
                for k in range(steps):
                    s, n = self.carry(s, n, birth + k * old / steps, old / steps)
                n = n + side * 0.16 * old  # plus lourde, elle sort du tourbillon
                x = old / life
                size = r * float(smooth(0.1, 0.35, x)) * (1 - x**4)
                if size < 0.005:
                    continue
                # Goutte étirée dans le sens où elle file, plus longue derrière
                vs, vn = self.flow(s, n, t)
                pace = float(np.hypot(vs, vn)) + 1e-6
                ahead = ((self.S - s) * vs + (self.N - n) * vn) / pace
                across = ((self.N - n) * vs - (self.S - s) * vn) / pace
                long = 1 + 0.7 * min(pace / 1.2, 1) * (ahead < 0)
                d = np.hypot(ahead / long, across)
                over(np.broadcast_to(rgb("#1B0B45"), pre.shape), smooth(size + 0.022, size + 0.004, d) * 0.85)
                over(np.broadcast_to(rgb("#8A3DFF"), pre.shape), smooth(size + 0.004, size - 0.004, d))
                shine = np.hypot(self.S - s + size * 0.3, self.N - n - size * 0.35)
                over(np.broadcast_to(rgb("#F1E4FF"), pre.shape), smooth(size * 0.5, size * 0.25, shine))

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.12, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#3C1792"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    with Pool() as pool:
        frames = pool.map(Shadow().draw, [i / FRAMES * LOOP for i in range(FRAMES)])
    pack(frames, "shadow", sys.argv[1], "#3C1792")
