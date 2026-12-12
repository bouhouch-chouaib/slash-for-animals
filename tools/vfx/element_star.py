"""Voie lactée de la Forgée-des-Étoiles (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_star.py <dossier de sortie> [images]

Une rivière de nébuleuse, bleue et violette, serpente autour de la lame de la garde à la pointe ; une plus fine lui
répond de l'autre côté. Chaque pixel est rangé sur la rivière (distance parcourue, écart au milieu) : la matière
avance donc le long des courbes, avec ses filaments et ses étoiles, au lieu de glisser tout droit. Au-dessus et
au-dessous, deux constellations s'allument étoile par étoile, trait par trait, puis s'éteignent chacune à son tour.
La pointe porte une étoile d'or.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : star_sheath_1.png à _7.png : 2 colonnes x 3 lignes, 42 images de 512 x 340 px.
"""
import sys

import numpy as np
from scipy.ndimage import map_coordinates

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 42, 14
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 340, 2
LEFT, WIDTH = 0.35, 7.0
GUARD, TIP = 0.8, 5.0  # la lame (studs depuis la prise)

BLUE = [(0.0, "#0A0F3A"), (0.25, "#16269A"), (0.48, "#2767FF"), (0.7, "#3FC3FF"), (0.88, "#C2F2FF"), (1.0, "#FFFFFF")]
VIOLET = [(0.0, "#140A3C"), (0.25, "#3C1796"), (0.48, "#7B35F2"), (0.7, "#C06BFF"), (0.88, "#FBD2FF"), (1.0, "#FFFFFF")]
# Constellations inventées : étoiles (s, n, taille), traits, début dans la boucle (part de tour)
SKIES = [
    ([(3.55, 1.0, 0.1), (4.1, 1.5, 0.13), (4.75, 1.22, 0.1), (5.3, 1.72, 0.19), (5.95, 1.3, 0.11), (6.45, 1.55, 0.09)],
     [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5)], 0.02),
    ([(1.75, -1.1, 0.1), (2.3, -1.62, 0.17), (2.95, -1.3, 0.1), (3.5, -1.7, 0.12), (2.75, -1.98, 0.09)],
     [(0, 1), (1, 2), (2, 3), (1, 4)], 0.52),
]  # fmt: skip


class River:
    """Courbe qui ondule autour de la lame. Un tour de boucle = une onde, et la matière avance à la même allure."""

    def __init__(self, seed, reach, wave, phase, wide, hue, power):
        self.reach, self.wave, self.phase, self.wide, self.hue, self.power = reach, wave, phase, wide, hue, power
        # Nuages : (bruit, finesse en travers, cases par tour, force), du plus gros au plus fin
        self.clouds = [(Noise(seed + k, 64, along), across, along, power) for k, (across, along, power) in enumerate([(0.9, 8, 1.0), (1.9, 17, 0.62), (3.9, 35, 0.4), (8.0, 70, 0.26)])]
        self.warp = [Noise(seed + 7, 32, 11), Noise(seed + 8, 32, 11)]
        self.thread = [Noise(seed + 9, 64, 9), Noise(seed + 10, 64, 15)]
        self.edge = Noise(seed + 3, 8, 8)
        s, _ = self.line(0.0)
        self.turn = np.hypot(np.gradient(s), np.gradient(self.line(0.0)[1])).sum() / (s[-1] - s[0]) * wave  # longueur d'une onde

    def line(self, t):
        s = np.linspace(GUARD - 0.1, LEFT + WIDTH + 0.4, 2600)
        grow = smooth(GUARD - 0.2, GUARD + 1.3, s) * (1 - 0.35 * smooth(TIP, LEFT + WIDTH, s))
        beat = 2 * np.pi * t / LOOP
        n = self.reach * grow * np.sin(2 * np.pi * s / self.wave - beat + self.phase + 0.16 * np.sin(2 * np.pi * s / 3.1 + self.phase * 2 + beat))
        return s, n


class Star:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        self.rivers = [
            River(31, 0.95, 4.3, 0.4, 0.33, 0.0, 0.9),
            River(57, 1.12, 5.2, 3.3, 0.48, 2.4, 1.0),
        ]
        self.cloud = [Noise(3, 32, 6), Noise(4, 64, 12)]
        rng = np.random.default_rng(12)
        self.sparks = []  # étoiles portées par les rivières
        for k in range(260):
            big = k % 20 == 0
            self.sparks.append(
                dict(
                    river=int(rng.uniform() < 0.62), birth=rng.uniform(0, LOOP), life=rng.uniform(1.4, 2.7), at=rng.uniform(0.1, 7.5),
                    off=rng.normal(0, 0.75), out=rng.normal(0, 0.12), r=rng.uniform(0.1, 0.17) if big else rng.choice([0.012, 0.016, 0.023]),
                    big=big, beat=rng.integers(2, 6), phase=rng.uniform(0, 6.28), gold=rng.uniform() < 0.28,
                )
            )  # fmt: skip
        self.dust = [(rng.uniform(0.9, 7.0), rng.normal(0, 0.95), rng.integers(1, 5), rng.uniform(0, 6.28), rng.choice([0.009, 0.013])) for _ in range(75)]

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

    def star(self, x, y, r, shown, color, halo="#4F6BFF"):
        """Étoile à quatre branches fines."""
        view = self.box(x, y, r * 1.6)
        if not view or shown <= 0.01:
            return
        dx, dy = np.abs(self.S[view] - x) / r, np.abs(self.N[view] - y) / (r * 1.25)
        self.over(halo, np.exp(-((np.hypot(dx, dy) / 0.45) ** 2)) * 0.65 * shown, view)
        self.over(color, smooth(1.02, 0.8, np.sqrt(dx) + np.sqrt(dy)) * shown, view)

    def dot(self, x, y, r, shown, color, halo="#3F6BFF"):
        view = self.box(x, y, r * 6)
        if view and shown > 0.01:
            d = np.hypot(self.S[view] - x, self.N[view] - y)
            self.over(halo, np.exp(-((d / (r * 2.7)) ** 2)) * 0.6 * shown, view)
            self.over(color, smooth(r + 0.005, r - 0.005, d) * shown, view)

    def locate(self, s, n, arc, at_s, at_n):
        """Distance à la rivière, et chemin parcouru le long d'elle. Au creux d'un virage, deux morceaux sont à égale
        distance : on fait la moyenne de leurs chemins, sinon le dessin se casserait net sur la ligne du milieu."""
        step = 0.045
        gs, gn = np.arange(LEFT - 0.4, LEFT + WIDTH + 0.4, step), np.arange(-self.high / 2 - 0.4, self.high / 2 + 0.4, step)
        cs, cn, ca = s[::8], n[::8], arc[::8]
        gap = (gs[None, :, None] - cs) ** 2 + (gn[:, None, None] - cn) ** 2
        least = gap.min(axis=2)
        weight = np.exp(-(gap - least[..., None]) / 0.09)
        path = (weight * ca).sum(axis=2) / weight.sum(axis=2)
        spot = [(at_n - gn[0]) / step, (at_s - gs[0]) / step]
        return map_coordinates(np.sqrt(least), spot, order=1, mode="nearest"), map_coordinates(path, spot, order=1, mode="nearest")

    def river(self, river, t):
        s, n = river.line(t)
        ds, dn = np.gradient(s), np.gradient(n)
        arc = np.cumsum(np.hypot(ds, dn))
        # Remous : on tord un peu l'espace avant de ranger les pixels sur la rivière
        beat = t / LOOP
        bend = 0.12 * self.cloud[0](self.N * 2.2 + 3, self.S * 1.0 - 6 * beat)
        bend2 = 0.12 * self.cloud[0](self.N * 2.2 + 19, self.S * 1.0 - 6 * beat)
        warp_s, warp_n = self.S + bend, self.N + bend2
        far, along = self.locate(s, n, arc, warp_s, warp_n)
        side = np.sign(warp_n - np.interp(warp_s, s, n))
        along = along / river.turn - beat  # en tours : la matière avance d'une onde par boucle
        place = warp_s
        shape = smooth(GUARD - 0.1, GUARD + 1.0, place) * smooth(LEFT + WIDTH - 0.25, TIP + 0.5, place)
        wide = river.wide * (0.35 + 0.65 * shape) * (1 + 0.6 * river.edge(side * 1.5 + 2, along * 8))
        d = side * far / wide
        # On brasse les coordonnées avant de lire les nuages : les volutes se plissent au lieu de s'étirer en fils
        u = along + 0.035 * river.warp[0](d * 1.2 + 5, along * 11)
        v = d + 0.55 * river.warp[1](d * 1.2 + 15, along * 11)
        puff = sum(power * noise(v * across + 9 * k + 6, u * cells) for k, (noise, across, cells, power) in enumerate(river.clouds))
        vein = [1 - np.abs(noise(v * across + 12, u * cells)) / 0.16 for noise, across, cells in ((river.thread[0], 1.5, 9), (river.thread[1], 2.6, 15))]
        vein = np.clip(vein[0], 0, 1) ** 1.6 + 0.7 * np.clip(vein[1], 0, 1) ** 1.6
        core = np.exp(-(d**2) * 1.1)
        dense = np.clip(1.12 * core + 0.85 * puff * (0.35 * np.exp(-((d / 1.9) ** 2)) + core) - 0.3, 0, 1.4) * (0.2 + 0.8 * shape)  # le bord s'effiloche en nuages
        hue = smooth(-0.5, 0.5, np.sin(2 * np.pi * along + river.hue) + 0.9 * puff + 0.45 * d)
        lit = np.clip(dense, 0, 1)
        tone = np.clip(0.06 + 0.5 * lit**1.3 + 0.3 * puff * lit + 0.36 * vein * lit * core, 0, 1)
        color = ramp(BLUE, tone) * (1 - hue[..., None]) + ramp(VIOLET, tone) * hue[..., None]
        glow = np.exp(-((far / (wide * 1.45)) ** 2)) * shape
        self.over(rgb("#1C2BB0") * (1 - hue[..., None]) + rgb("#5320B8") * hue[..., None], 0.4 * glow * river.power)
        self.over(color, smooth(0.0, 0.42, dense) * 0.96 * river.power)
        return s, n, arc

    def draw(self, t):
        shape = self.S.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        beat = t / LOOP
        wave = 2 * np.pi * beat

        # Nuit autour de la lame, puis le halo du fil : bleu à la garde, doré vers la pointe
        inside = np.clip(np.maximum(GUARD + 0.1 - self.S, self.S - TIP + 0.25), 0, 9)
        out = np.hypot(inside, np.clip(np.abs(self.N) - 0.2 * smooth(TIP + 0.1, TIP - 0.7, self.S), 0, 9))
        haze = 0.5 + 0.5 * self.cloud[0](self.N * 1.6 + 8, self.S * 1.0 - 6 * beat) + 0.35 * self.cloud[1](self.N * 3.4, self.S * 2.0 - 12 * beat)
        self.over("#141C78", np.exp(-((out / 0.4) ** 2)) * np.clip(0.1 + 0.8 * haze, 0, 0.8))

        tracks = [self.river(r, t) for r in self.rivers]

        gold = smooth(TIP - 2.2, TIP - 0.2, self.S)
        flick = np.clip(1 + 0.8 * self.cloud[1](self.N * 2 + 30, self.S * 4 - 12 * beat), 0.3, 1.9)
        hot = rgb("#4A6CFF") * (1 - gold[..., None]) + rgb("#FF9A2E") * gold[..., None]
        self.over(hot, np.exp(-((out / (0.13 + 0.05 * flick)) ** 2)) * 0.75)
        pale = rgb("#CFE4FF") * (1 - gold[..., None]) + rgb("#FFE9A6") * gold[..., None]
        self.over(pale, smooth(0.035 + 0.04 * flick, 0.0, out) * 0.95)

        for x, y, k, phase, r in self.dust:  # étoiles fixes qui scintillent
            self.dot(x, y, r, 0.15 + 0.75 * max(0, np.sin(wave * k + phase)) ** 2, "#E6EEFF")
        for spark in self.sparks:
            self.spark(spark, t, tracks)
        for sky in SKIES:
            self.constellation(sky, beat)

        pulse = 0.5 + 0.5 * np.sin(wave * 2)
        self.star(TIP, 0, 0.46 + 0.1 * pulse, 1.0, "#FFE28A", "#FF9A2E")
        self.star(TIP, 0, 0.27 + 0.04 * pulse, 1.0, "#FFFFFF", "#FFD46A")

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.015, 0.3, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#1C2BB0"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def spark(self, m, t, tracks):
        old = (t - m["birth"]) % LOOP
        if old > m["life"]:
            return
        x = old / m["life"]
        river = self.rivers[m["river"]]
        s, n, arc = tracks[m["river"]]
        k = np.searchsorted(arc, m["at"] + old * river.turn / LOOP)
        if k >= len(s) - 1:
            return
        ds, dn = s[k + 1] - s[k], n[k + 1] - n[k]
        away = (m["off"] * river.wide + m["out"] * old) / np.hypot(ds, dn)
        px, py = s[k] - dn * away, n[k] + ds * away
        twinkle = 0.55 + 0.45 * np.sin(2 * np.pi * m["beat"] * t / LOOP * 2 + m["phase"])
        shown = float(smooth(0, 0.12, x) * smooth(1, 0.75, x))
        color, halo = ("#FFE39A", "#FF9A3C") if m["gold"] else ("#F6FAFF", "#4F7BFF")
        if m["big"]:
            self.star(px, py, m["r"] * (0.6 + 0.7 * twinkle), shown * (0.55 + 0.45 * twinkle), color, halo)
        else:
            self.dot(px, py, m["r"], shown * (0.4 + 0.6 * twinkle), color, halo)

    def constellation(self, sky, beat):
        stars, lines, start = sky
        x = (beat - start) % 1
        fade = float(smooth(0.72, 0.6, x))
        if fade <= 0:
            return
        step = 0.055
        for k, (a, b) in enumerate(lines):
            part = float(np.clip((x - 0.03 - k * step) / step, 0, 1))
            if part <= 0:
                continue
            (xa, ya, _), (xb, yb, _) = stars[a], stars[b]
            xe, ye = xa + (xb - xa) * part, ya + (yb - ya) * part
            w = np.clip(((self.S - xa) * (xe - xa) + (self.N - ya) * (ye - ya)) / max((xe - xa) ** 2 + (ye - ya) ** 2, 1e-6), 0, 1)
            d = np.hypot(self.S - xa - w * (xe - xa), self.N - ya - w * (ye - ya))
            self.over("#FF9A3C", np.exp(-((d / 0.045) ** 2)) * 0.45 * fade)
            self.over("#FFE7A8", smooth(0.019, 0.009, d) * 0.95 * fade)
        for k, (sx, sy, r) in enumerate(stars):
            lit = float(smooth(0, 0.04, x - k * step))
            flash = 1 + 0.9 * np.exp(-(((x - k * step - 0.035) / 0.03) ** 2))
            self.star(sx, sy, r * 1.5 * flash, lit * fade, "#FFF6D8", "#FFA43C")


def one(t):
    return Star().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "star", sys.argv[1], "#1C2BB0")
