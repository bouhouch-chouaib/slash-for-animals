"""Fer de forge du Fendoir de Fer (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_iron.py <dossier de sortie>

Le fer sort du foyer. Une onde de chaleur parcourt le tranchant, de la garde à la pointe : là où elle passe, le
métal blanchit et crache des étincelles, qui retombent et éclatent en étoile comme celles d'une meule. L'air
chaud longe la lame, monte au dos et s'enroule : jeune il est orange, vieux c'est une fumée brune. Même calcul
que l'encre du Kunaï (element_shadow) : pour chaque pixel, on remonte le courant et on compte la chaleur ramassée.

La lame est horizontale, garde à gauche, pointe à droite, dos en haut. Elle est supposée penchée de TILT, pointe en
haut : le haut du dessin doit rester vers le ciel (`Rise` dans Config/BladeAuras).
Sortie : iron_sheath_1.png à _6.png : 2 colonnes x 3 lignes, 36 images de 512 x 340 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 36, 18
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 340, 2
LEFT, WIDTH = 0.5, 5.9
GUARD, TIP = 0.9, 5.1  # la lame (studs depuis la prise)
TILT = np.radians(35)
UP = np.array([np.sin(TILT), np.cos(TILT)])  # le ciel, dans le repère (le long, en travers)
MEMORY, STEP = 1.7, 0.03
WAVES = 2  # ondes de chaleur par boucle
FALL = 4.2  # chute des étincelles (studs/s²)

IRON = [(0.0, "#2B1D1E"), (0.16, "#57261C"), (0.34, "#C2300A"), (0.55, "#FF6414"), (0.74, "#FFAA28"), (0.88, "#FFE070"), (1.0, "#FFFBE6")]


def back(s):
    """Dos de la lame (tools/blades/designs.py, iron_cleaver)."""
    return 0.53 - 0.24 * smooth(4.45, TIP, s)


def edge(s):
    """Tranchant, en dessous de l'axe : ventre rond qui remonte vers la pointe."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return -(0.52 + 0.12 * np.sin(np.pi * np.clip(t / 0.95, 0, 1)) - 0.75 * np.clip((t - 0.82) / 0.18, 0, 1) ** 2.4)


class Iron:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            (LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px).astype(np.float32),
            (self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px).astype(np.float32),
        )
        rng = np.random.default_rng(13)
        self.leak, self.grain = Noise(13, 64, 16), Noise(17, 64, 16)
        # Tourbillons : (naissance, place, sens, force) ; au dos ils montent, sous le tranchant ils filent vers la pointe
        self.whirls = [(0.1, 1.7, 1, 1.0), (0.75, 3.0, -1, 1.1), (1.35, 2.3, 1, 1.1), (1.8, 4.0, -1, 0.9)]
        self.under = [(0.4, 1.9, 1, 0.9), (1.4, 3.1, 1, 0.9)]
        self.sparks = []
        for k in range(120):
            at = rng.uniform(0.03, 1.0)
            from_back = k % 8 == 7
            self.sparks.append(
                dict(
                    s=GUARD + at * (TIP - GUARD) * 0.97,
                    birth=(at / WAVES + (k % WAVES) / WAVES) * LOOP + rng.normal(0, 0.03),
                    back=from_back,
                    out=rng.uniform(0.5, 4.4) if not from_back else rng.uniform(1.6, 3.2),
                    along=rng.normal(1.3, 1.9),
                    life=rng.uniform(0.22, 0.72),
                    r=rng.choice([0.009, 0.013, 0.018, 0.024]),
                    star=rng.uniform() < 0.45,
                    turn=rng.uniform(0, 6.28),
                )
            )

    def flow(self, s, n, t):
        """Vitesse de l'air chaud en (s, n) à l'instant t."""
        near = np.exp(-((n / 0.75) ** 2)) * smooth(TIP + 0.5, TIP - 0.3, s)
        free = np.clip(smooth(0.35, 0.95, n) + smooth(TIP - 0.4, TIP + 0.5, s), 0, 1)
        vs = 1.5 * near * (1 - 0.75 * free) + 1.05 * UP[0] * free
        vn = 1.05 * UP[1] * free + 0.35 * np.where(n > 0, near, 0) - 0.12 * np.where(n < 0, near, 0)
        for group, high in ((self.whirls, True), (self.under, False)):
            for birth, place, way, force in group:
                for turn in (-1, 0, 1):
                    age = t - birth - turn * LOOP
                    if not 0 < age < 1.9:
                        continue
                    if high:
                        at, out = place + 0.55 * age, float(back(np.array(place))) + 0.12 + 0.45 * age
                    else:
                        at, out = place + 1.0 * age, float(edge(np.array(min(place + age, 4.4)))) - 0.16 - 0.05 * age
                    power = (2.3 if high else 1.5) * force * float(smooth(0.0, 0.4, age) * smooth(1.9, 1.1, age))
                    core = 0.13 + 0.08 * age
                    ds, dn = s - at, n - out
                    r2 = ds * ds + dn * dn + 1e-5
                    turning = way * power / (2 * np.pi) * (1 - np.exp(-r2 / core**2)) / r2
                    vs = vs - dn * turning
                    vn = vn + ds * turning
        return vs, vn

    def wave(self, s, t):
        """Chaleur du tranchant : l'onde blanche, puis le fer refroidit derrière elle."""
        at = (s - GUARD) / (TIP - GUARD)
        behind = (t / LOOP * WAVES - at) % 1
        return np.maximum(np.exp(-behind / 0.3), np.exp(-(((behind - 1) / 0.09) ** 2)))

    def air(self, t):
        s, n = self.S.copy(), self.N.copy()
        dens, ages, veins = np.zeros_like(s), np.zeros_like(s), np.zeros_like(s)
        for k in range(int(MEMORY / STEP)):
            age = (k + 0.5) * STEP
            then = t - age
            along = smooth(GUARD + 0.1, GUARD + 0.7, s) * smooth(TIP + 0.12, TIP - 0.06, s)
            top = np.exp(-(((n - back(s)) / 0.085) ** 2)) * np.clip(0.4 + 2.2 * self.leak(s * 3.6, then / LOOP * 16) + 1.2 * self.grain(s * 8 + 5, then / LOOP * 32), 0, 2)
            low = np.exp(-(((n - edge(s)) / 0.07) ** 2)) * (0.25 + 0.9 * self.wave(s, then)) * np.clip(0.7 + 1.6 * self.leak(s * 3 + 31, then / LOOP * 16), 0.05, 2)
            seep = (top + low) * along * np.exp(-((age / 0.85) ** 2)) * smooth(MEMORY, MEMORY - 0.4, age)
            dens += seep
            ages += seep * age
            veins += seep * self.grain(s * 7 + 13 * np.tanh(n / 0.1), then / LOOP * 48)
            vs, vn = self.flow(s, n, then + STEP / 2)
            vs, vn = self.flow(s - vs * STEP / 2, n - vn * STEP / 2, then)
            s, n = s - vs * STEP, n - vn * STEP
        return dens * STEP / 0.055, ages / np.maximum(dens, 1e-4), veins / np.maximum(dens, 1e-2)

    def draw(self, t):
        pre = np.zeros(self.S.shape + (3,))
        total = np.zeros(self.S.shape)

        def over(color, a):
            nonlocal pre, total
            color = np.broadcast_to(rgb(color), pre.shape) if isinstance(color, str) else color
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        dens, age, veins = self.air(t)
        dens, veins = gaussian_filter(dens, 1.4), gaussian_filter(veins, 1.0)
        dens = dens * smooth(self.high / 2 - 0.08, self.high / 2 - 0.85, self.N)  # la fumée se défait avant le haut de l'image
        low = edge(self.S)
        below = low - self.N  # distance sous le tranchant
        along = smooth(GUARD - 0.02, GUARD + 0.35, self.S) * smooth(TIP + 0.08, TIP - 0.05, self.S)
        heat = self.wave(self.S, t)

        # L'air chaud : orange près du fer, fumée brune plus loin
        veil = 1 - np.exp(-dens * 1.3)
        young = np.exp(-((age / 0.42) ** 1.5))
        fold = smooth(0.7, 4.0, np.hypot(*np.gradient(gaussian_filter(veil, 1.1))) / self.px)
        thread = np.exp(-((veins / 0.09) ** 2)) * smooth(0.25, 0.7, veil)
        warm = np.clip(0.04 + veil * (0.08 + 0.62 * young) + (0.3 * fold + 0.28 * thread) * (0.3 + 0.7 * young) + 0.2 * veins, 0, 1)
        over("#3A140C", np.clip(gaussian_filter(veil, 0.07 / self.px), 0, 1) * 0.35)
        over(ramp(IRON, warm), smooth(0.1, 0.36, veil) * np.clip(0.66 + 0.3 * young + 0.2 * fold, 0, 0.96))

        # Dans la lame : fer rouge. Elle le cache quand on la voit à plat ; de dos, il relie le dos au tranchant
        depth = np.minimum(back(self.S) - self.N, self.N - low)
        share = np.clip((self.N - low) / np.maximum(back(self.S) - low, 0.05), 0, 1)
        start = smooth(GUARD + 1.4 * np.abs(share - 0.5) ** 2 - 0.1, GUARD + 1.4 * np.abs(share - 0.5) ** 2 + 0.4, self.S)
        scale = self.leak(self.N * 5 + 40, self.S * 1.5 - t / LOOP * 16) + 0.5 * self.grain(self.N * 10 + 3, self.S * 3 - t / LOOP * 16)
        core = np.clip(0.3 + (0.22 + 0.3 * heat) * (1 - share) ** 1.5 + 0.35 * scale, 0.08, 0.95)
        over(ramp(IRON, core), smooth(-0.03, 0.05, depth) * start * smooth(TIP + 0.05, TIP - 0.1, self.S) * 0.95)

        # Le tranchant incandescent : il blanchit sous l'onde, son halo avec
        flick = 1 + 0.6 * self.leak(self.S * 4 + 7, t / LOOP * 32)
        over("#FF5A12", np.exp(-((below / (0.12 + 0.18 * heat)) ** 2)) * along * np.clip(0.45 + 0.45 * heat, 0, 1))
        wide = (0.035 + 0.055 * heat) * flick
        rim = np.clip(1 - np.abs(below - 0.01) / np.maximum(wide, 0.01), 0, 1)
        over(ramp(IRON, np.clip(0.5 + 0.3 * heat + 0.35 * rim * heat, 0, 1)), smooth(0.0, 0.45, rim) * along)
        ridge = self.N - back(self.S)
        over("#FF7A1E", np.exp(-((ridge / 0.045) ** 2)) * along * np.clip(0.35 + 1.2 * self.leak(self.S * 3 + 3, t / LOOP * 16), 0.05, 0.8))

        for e in self.sparks:
            for turn in (-LOOP, 0, LOOP):
                old = t + turn - e["birth"]
                if 0 < old < e["life"] + 0.14:
                    self.spark(e, old, over)

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.16, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#B92C0A"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def spark(self, e, old, over):
        """Une étincelle : un trait de métal fondu qui retombe, puis une petite étoile."""
        way = 1 if e["back"] else -1
        foot = np.array([e["s"], float((back if e["back"] else edge)(np.array(e["s"])))])
        speed = np.array([e["along"], way * e["out"]])

        def place(a):
            drag = (1 - np.exp(-2.2 * a)) / 2.2
            return foot + speed * drag - UP * FALL * a * a / 2

        def line(a, b, ra, rb, color, alpha):
            box = (np.abs(self.S - (a[0] + b[0]) / 2) < abs(a[0] - b[0]) / 2 + 0.1) & (np.abs(self.N - (a[1] + b[1]) / 2) < abs(a[1] - b[1]) / 2 + 0.1)
            if not box.any():
                return
            d = b - a
            u = np.clip(((self.S - a[0]) * d[0] + (self.N - a[1]) * d[1]) / max(float(d @ d), 1e-6), 0, 1)
            r = ra + (rb - ra) * u
            gap = np.hypot(self.S - a[0] - u * d[0], self.N - a[1] - u * d[1])
            over("#E8400C", np.where(box, smooth(r * 2.6 + 0.012, r, gap), 0) * 0.5 * alpha)
            over(color, np.where(box, smooth(r + 0.006, r - 0.006, gap), 0) * alpha)

        life, x = e["life"], old / e["life"]
        if x < 1:
            head, tail = place(old), place(max(old - 0.1, 0))
            r = e["r"] * (1 - 0.45 * x)
            line(tail, head, r * 0.25, r, "#FFF3B0" if x < 0.45 else "#FFC23A" if x < 0.8 else "#FF8A1E", 1.0)
        elif e["star"]:
            # Elle éclate : quatre brins courts
            y = (old - life) / 0.14
            at = place(life)
            for k in range(4):
                a = e["turn"] + k * 1.57 + 0.4 * np.sin(k * 2.3 + e["turn"])
                d = np.array([np.cos(a), np.sin(a)])
                line(at + d * 0.16 * y * 0.5, at + d * (0.05 + 0.15 * y), 0.011, 0.005, "#FFE070", float(1 - y**2))


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool() as pool:
        frames = pool.map(Iron().draw, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "iron", sys.argv[1], "#B92C0A")
