"""Souffle du Wakizashi d'argent (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_silver.py <dossier de sortie> [images]

Des rubans de vent bleu naissent à la garde, s'enroulent autour de la lame (en 3D : plus pâles quand ils passent
derrière) et s'éteignent dans la pointe. Chaque ruban est fait de fils de lumière : serrés à l'avant, ouverts et
déchirés à l'arrière. Une fois par boucle, un éclat file sur le tranchant, de la garde à la pointe, et l'étoile de
la pointe s'embrase : c'est le « dégainage éclair » de la lame.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : silver_sheath_1.png à _3.png : 3 colonnes x 6 lignes, 54 images de 336 x 168 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 54, 18
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 336, 168, 3
LEFT, WIDTH = 0.05, 4.5
GUARD, TIP = 0.7, 3.5  # la lame (studs depuis la prise)
FLASH = 1.55  # l'éclat arrive à la pointe (s)

LIGHT = [(0.0, "#0B2FB0"), (0.22, "#1260F0"), (0.45, "#2E9BFF"), (0.66, "#6CCBFF"), (0.85, "#CFF1FF"), (1.0, "#FFFFFF")]

# Rubans : départ (s), durée du trajet (s), angle, tours, rayon, largeur, penché, longueur de traîne, torsion, force
RIBBONS = [
    (0.0, 1.9, 0.1, 0.5, 0.84, 0.14, 0.3, 1.1, 1.0, 1.0),
    (0.42, 1.7, 3.6, 0.9, 0.7, 0.09, 0.85, 0.9, 1.6, 0.9),
    (0.8, 1.9, 3.2, 0.5, 0.82, 0.15, -0.3, 1.1, 0.9, 1.0),
    (1.2, 1.7, 0.5, 0.95, 0.66, 0.09, -0.85, 0.9, 1.7, 0.9),
    (1.55, 1.9, 0.0, 0.55, 0.82, 0.12, 0.45, 1.1, 1.2, 1.0),
    (1.95, 1.7, 3.4, 0.85, 0.74, 0.1, 0.8, 0.9, 1.5, 0.9),
    (2.3, 1.9, 3.1, 0.55, 0.8, 0.14, -0.45, 1.1, 1.1, 1.0),
    (2.65, 1.7, 0.3, 0.9, 0.7, 0.1, -0.75, 0.9, 1.6, 0.9),
]  # fmt: skip
THREADS, STEPS = 34, 1100

class Silver:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        self.gaps = Noise(7, 24, 40)  # déchirures des rubans
        self.sway = Noise(8, 16, 6)
        self.crackle = [Noise(9, 8, 24), Noise(10, 8, 60)]
        self.haze = Noise(11, 24, 9)
        rng = np.random.default_rng(8)
        self.motes = []
        for k in range(64):
            big = k % 9 == 0
            self.motes.append(
                dict(
                    birth=rng.uniform(0, LOOP), life=rng.uniform(0.7, 1.5), s=rng.uniform(0.5, 3.6), n=rng.normal(0, 0.42), go=rng.uniform(0.25, 0.8),
                    rise=rng.normal(0, 0.16), r=rng.uniform(0.07, 0.11) if big else rng.choice([0.009, 0.013, 0.018]), big=big, beat=rng.uniform(5, 11), phase=rng.uniform(0, 6.28),
                )
            )  # fmt: skip
        self.burst = [(rng.uniform(-2.5, 2.5), rng.uniform(0.5, 1.5), rng.uniform(0.3, 0.6), rng.choice([0.01, 0.014, 0.018])) for _ in range(20)]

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

    def star(self, x, y, r, shown, color, halo, flat=1.0):
        view = self.box(x, y, r * 1.6)
        if view and shown > 0.01:
            dx, dy = np.abs(self.S[view] - x) / r, np.abs(self.N[view] - y) / (r * flat)
            self.over(halo, np.exp(-((np.hypot(dx, dy) / 0.42) ** 2)) * 0.7 * shown, view)
            self.over(color, smooth(1.02, 0.8, np.sqrt(dx) + np.sqrt(dy)) * shown, view)

    def dash(self, at, past, r, shown, color="#EAF8FF", halo="#1E7BFF"):
        view = self.box(*at, r * 6 + np.hypot(*(past - at)))
        if not view or shown <= 0.01:
            return
        d = past - at
        px, py = self.S[view] - at[0], self.N[view] - at[1]
        u = np.clip((px * d[0] + py * d[1]) / max(d @ d, 1e-6), 0, 1)
        gap, wide = np.hypot(px - u * d[0], py - u * d[1]), r * (1 - 0.75 * u)
        self.over(halo, np.exp(-((gap / (wide * 2.6 + 0.004)) ** 2)) * 0.6 * shown, view)
        self.over(color, smooth(wide + 0.005, wide - 0.005, gap) * shown, view)

    def threads(self, ribbon, t):
        """Points des fils d'un ruban : (s, n, force). Il suit une spirale allongée autour de la lame."""
        birth, span, angle, turns, reach, wide, tilt, tail, twist, power = ribbon
        old = (t - birth) % LOOP
        head = old / span * (1 + tail)
        if head >= 1 + tail:
            return None
        p = np.linspace(max(head - tail, 0), min(head, 1), STEPS)
        back = (head - p) / tail  # 0 à l'avant, 1 au bout de la traîne
        turn = angle + 2 * np.pi * turns * p
        far = reach * smooth(-0.3, 0.35, p) * (1 - np.clip(p, 0, 1) ** 4)
        far = far * (1 + 0.14 * self.sway(birth * 5, p * 3 - t / LOOP * 6))
        s = GUARD - 0.45 + (TIP - GUARD + 0.45) * p + tilt * far * np.cos(turn)
        n = far * np.sin(turn)
        deep = np.cos(turn) * np.sign(tilt)
        ds, dn = np.gradient(s), np.gradient(n)
        size = np.maximum(np.hypot(ds, dn), 1e-6)
        # La largeur passe par zéro quand le ruban se tourne : ses deux bords se croisent
        open_ = wide * np.cos(2 * np.pi * twist * p + birth * 3 - 2 * np.pi * t / LOOP) * smooth(-0.004, 0.2, back) ** 0.7 * (1 - 0.75 * smooth(0.55, 1, p))
        rng = np.random.default_rng(int(birth * 100) + 5)
        o = np.linspace(-1, 1, THREADS)[:, None]
        stray = rng.normal(0, 0.5, (THREADS, 1)) * smooth(0.2, 1.0, back)
        late = rng.uniform(0, 1, (THREADS, 1))
        away = (o + stray * 0.5) * open_ + 0.05 * stray * back
        s, n = s - dn / size * away, n + ds / size * away
        rim = 0.3 + 1.1 * np.abs(o) ** 5  # les bords du ruban brillent
        torn = smooth(-0.35, 0.15, self.gaps(o * 4 + birth * 9, p * 15) - 0.55 * back + 0.3)
        fade = smooth(1.0, 0.45, back + 0.2 * late * back) * smooth(0, 0.02, back) * smooth(0.0, 0.16, p)
        spread = size / self.px  # pas d'un point au suivant : la lumière ne dépend pas de la vitesse
        lit = power * rim * torn * fade * (0.5 + 0.5 * smooth(-0.7, 0.4, deep)) * (1 + 1.3 * np.exp(-back / 0.08)) * spread
        return [np.broadcast_to(a, (THREADS, STEPS)).ravel() for a in (s, n, lit)]

    def draw(self, t):
        shape = self.S.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        beat = t / LOOP
        since = (t - FLASH) % LOOP  # temps depuis l'arrivée de l'éclat à la pointe
        blaze = float(np.exp(-since / 0.16) + 0.45 * np.exp(-since / 0.5) + np.exp(-(((since - LOOP) / 0.05) ** 2)))

        light = np.zeros(shape)
        for ribbon in RIBBONS:
            points = self.threads(ribbon, t)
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
        light *= 1.9
        fine, soft, wide = gaussian_filter(light, 1.5), gaussian_filter(light, 6), gaussian_filter(light, 18)

        # Halo de la lame : bleu profond, puis le fil qui crépite
        inside = np.clip(np.maximum(GUARD + 0.25 - self.S, self.S - TIP + 0.12), 0, 9)
        half = 0.15 * smooth(TIP + 0.08, TIP - 0.55, self.S)
        out = np.hypot(inside, np.clip(np.abs(self.N) - half, 0, 9))
        side = np.sign(self.N)
        mist = 0.6 + 0.6 * self.haze(self.N * 3 + 4, self.S * 1.6 - 9 * beat)
        self.over("#0C3BD0", np.exp(-((out / 0.26) ** 2)) * np.clip(0.2 + 0.6 * mist, 0, 0.8))
        self.over("#0C3BD0", np.clip(1 - np.exp(-wide * 3), 0, 0.6))
        self.over("#1C7DFF", np.clip(1 - np.exp(-soft * 2.4), 0, 0.85))
        tone = np.clip(0.34 + 0.4 * (1 - np.exp(-fine * 1.0)) + 0.35 * (1 - np.exp(-fine * 0.28)), 0, 1)
        self.over(ramp(LIGHT, tone), np.clip(1 - np.exp(-fine * 2.6), 0, 1) * 0.97)

        run = GUARD + (TIP - GUARD) * np.clip((t - FLASH + 0.5) / 0.5, -0.3, 1.0)  # place de l'éclat
        passing = np.exp(-(((self.S - run) / 0.16) ** 2)) + 0.6 * np.exp(-np.clip(run - self.S, 0, 9) / 0.7) * smooth(run + 0.12, run - 0.12, self.S)
        passing = passing * float(smooth(0.35, 0.0, t - FLASH)) * float(smooth(-0.62, -0.5, t - FLASH))
        jag = self.crackle[0](side * 2 + 3, self.S * 5.3 - 24 * beat) + 0.6 * self.crackle[1](side * 2 + 3, self.S * 13.3 - 60 * beat)
        flick = np.clip(1 + 0.9 * jag, 0.25, 2)
        self.over("#2E9BFF", np.exp(-((out / (0.075 + 0.035 * flick + 0.07 * passing)) ** 2)) * 0.85)
        self.over("#D9F4FF", smooth(0.022 + 0.024 * flick + 0.05 * passing, 0.0, out) * (0.8 + 0.2 * np.clip(passing, 0, 1)))

        for mote in self.motes:
            old = (t - mote["birth"]) % LOOP
            if old > mote["life"]:
                continue
            x = old / mote["life"]
            at = np.array([mote["s"] + mote["go"] * old, mote["n"] * (1 + 0.7 * old) + mote["rise"] * old])
            shown = float(smooth(0, 0.15, x) * smooth(1, 0.55, x)) * (0.55 + 0.45 * np.sin(mote["beat"] * old + mote["phase"]))
            if mote["big"]:
                self.star(*at, mote["r"], shown, "#FFFFFF", "#2E8BFF", 1.25)
            else:
                self.dash(at, at - np.array([mote["go"], mote["rise"]]) * 0.09, mote["r"], shown)
        for angle, speed, life, r in self.burst:
            if since < life:
                way = np.array([np.cos(angle), np.sin(angle)])
                at, past = (np.array([TIP, 0.0]) + way * speed * (a - 0.7 * a * a) for a in (since, max(since - 0.07, 0)))
                self.dash(at, past, r, float(smooth(life, life * 0.4, since)))

        size = 0.36 + 0.04 * np.sin(2 * np.pi * beat * 3) + 0.34 * min(blaze, 1.1)
        self.star(TIP + 0.01, 0, size, 1.0, "#8FDcFF".upper(), "#1672FF", 0.95)
        self.star(TIP + 0.01, 0, size * 0.66, 1.0, "#FFFFFF", "#BDEBFF", 0.95)

        edge = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.16, edge)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#1C7DFF"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


def one(t):
    return Silver().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "silver", sys.argv[1], "#1C7DFF")
