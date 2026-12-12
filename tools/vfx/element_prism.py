"""Réfraction de la Lame Prisme (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_prism.py <dossier de sortie> [images]

Une fois par boucle, une lumière blanche court dans la lame depuis la garde. Elle frappe le foyer, au cœur de la lame,
et s'y décompose : un éventail de faisceaux s'ouvre, une couleur par angle, dans l'ordre de l'arc-en-ciel. Autour
flottent des cristaux taillés (prismes à six pans et deux pointes, calculés en 3D) : ils tournent sur eux-mêmes, on
voit leurs facettes arrière à travers, et ils étincellent quand l'onde de lumière les atteint.

La lame est horizontale au milieu de la case, garde à gauche, pointe à droite.
Sortie : prism_sheath_1.png à _7.png : 2 colonnes x 3 lignes, 42 images de 512 x 340 px.
"""
import sys

import numpy as np

from element_fire import Noise
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 42, 14
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 340, 2
LEFT, WIDTH = 0.35, 7.0
GUARD, TIP = 0.78, 4.95  # la lame (studs depuis la prise)
HEART = 3.35  # le foyer
HIT, SPEED = 0.7, 3.4  # l'éclat atteint le foyer (s), puis l'onde s'en éloigne (studs/s)

SPECTRUM = np.array([rgb(c) for c in ("#FF3355", "#FF7A1E", "#FFD93B", "#4DEB6A", "#25DDF5", "#3A74FF", "#8A45FF", "#FF45C8", "#FF3355")])
# Teinte le long de la lame (la même que sa texture, prism_blade dans tools/blades/designs.py)
ALONG = ([0.78, 1.3, 1.75, 2.15, 2.55, 2.95, 3.35, 3.8, 4.15, 4.5, 4.95], [0.82, 0.93, 1.1, 1.2, 1.33, 1.46, 1.58, 1.74, 1.88, 2.08, 2.2])

# Cristaux : (s, n, longueur, grosseur, inclinaison, teinte, sixièmes de tour par boucle, retard)
CRYSTALS = [
    (3.95, 1.05, 1.3, 0.26, 1.95, 0.62, 1, 0.0), (4.75, 1.5, 0.66, 0.14, 2.25, 0.9, -1, 0.6), (2.55, 1.2, 0.8, 0.17, 1.45, 0.5, 1, 0.35),
    (1.55, 0.82, 0.52, 0.12, 1.1, 0.38, 2, 0.8), (3.1, 1.72, 0.42, 0.1, 1.7, 0.78, -2, 0.15), (5.45, 0.85, 0.5, 0.11, 2.5, 0.05, 2, 0.2),
    (5.0, -0.95, 0.92, 0.2, 1.2, 0.28, 1, 0.45), (3.75, -1.3, 0.62, 0.14, 1.7, 0.7, -2, 0.1), (2.3, -0.95, 1.0, 0.21, 0.95, 0.44, 1, 0.7),
    (1.35, -1.45, 0.44, 0.1, 1.35, 0.85, 2, 0.9), (5.95, -0.45, 0.44, 0.1, 0.7, 0.14, -1, 0.5), (4.3, -1.8, 0.34, 0.08, 1.5, 0.95, 3, 0.25),
    (6.25, 0.5, 0.3, 0.07, 1.9, 0.3, -3, 0.75), (3.0, -1.85, 0.28, 0.07, 1.9, 0.55, 3, 0.55),
]  # fmt: skip
LAMP = np.array([-0.35, 0.8, 0.5])
LAMP = LAMP / np.linalg.norm(LAMP)


def hue(h):
    """Couleur de l'arc-en-ciel : 0 rouge, puis orange, jaune, vert, cyan, bleu, violet, rose ; se referme."""
    h = np.mod(h, 1) * 8
    k = np.minimum(h.astype(int) if isinstance(h, np.ndarray) else int(h), 7)
    f = np.asarray(h - k)[..., None]
    return SPECTRUM[k] * (1 - f) + SPECTRUM[k + 1] * f


class Prism:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        self.far, self.angle = np.hypot(self.S - HEART, self.N), np.arctan2(self.N, self.S - HEART) / (2 * np.pi)
        self.rays = [Noise(21, 22, 4), Noise(22, 58, 6), Noise(23, 130, 5)]
        self.veil = [Noise(24, 32, 8), Noise(25, 48, 14)]
        self.crackle = Noise(26, 8, 24)
        rng = np.random.default_rng(6)
        self.dust = []
        for k in range(130):
            big = k % 13 == 0
            self.dust.append(
                dict(
                    birth=rng.uniform(0, LOOP), life=rng.uniform(0.8, 1.7), s=rng.uniform(0.9, 5.0), side=rng.choice([-1, 1]), n=rng.uniform(0.1, 0.5),
                    go=rng.uniform(0.3, 1.1), lean=rng.normal(0, 0.35), hue=rng.uniform(), beat=rng.uniform(5, 12), phase=rng.uniform(0, 6.28),
                    r=rng.uniform(0.09, 0.15) if big else rng.choice([0.012, 0.017, 0.024]), big=big,
                )
            )  # fmt: skip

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

    def star(self, x, y, r, shown, color, halo, flat=1.2):
        view = self.box(x, y, r * 1.6)
        if view and shown > 0.01:
            dx, dy = np.abs(self.S[view] - x) / r, np.abs(self.N[view] - y) / (r * flat)
            self.over(halo, np.exp(-((np.hypot(dx, dy) / 0.45) ** 2)) * 0.65 * shown, view)
            self.over(color, smooth(1.02, 0.8, np.sqrt(dx) + np.sqrt(dy)) * shown, view)

    def wave(self, t, far):
        """L'onde partie du foyer : 1 à son passage, puis elle s'éteint."""
        late = (t - HIT - far / SPEED) % LOOP
        return smooth(0, 0.08, late) * np.exp(-late / 0.55)

    def beams(self, t):
        beat = t / LOOP
        a, far = self.angle, self.far
        wide = self.rays[0](a * 22, beat * 4)
        thin = self.rays[1](a * 58, beat * 6)
        hair = self.rays[2](a * 130, beat * 5)
        fan = smooth(-0.22, 0.3, wide + 0.45 * thin) * (0.55 + 0.45 * np.clip(0.5 + thin, 0, 1.4)) * (0.8 + 0.35 * hair)
        fan = fan * smooth(0.02, 0.1, np.abs(np.abs(np.mod(a + 0.25, 0.5) - 0.25)))  # rien dans l'axe de la lame
        wave = self.wave(t, far)
        power = 0.62 + 0.7 * wave
        shape = smooth(0.1, 0.45, far) * np.exp(-((far / 2.5) ** 2.6))
        light = np.clip(fan * power * shape * 1.35, 0, 1) ** 0.75
        strand = smooth(0.05, 0.5, thin + 0.8 * hair) * light  # fils plus vifs dans chaque faisceau
        color = hue(a * 2 + 0.58 + 0.04 * thin)  # deux arcs-en-ciel : un au-dessus, un au-dessous
        white = np.clip(0.85 * light**2 * np.exp(-far / 0.8) + 0.45 * smooth(0.55, 1, light) * np.clip(0.5 + hair, 0, 1), 0, 0.9)[..., None]
        color = color * 0.86 + 0.14
        self.over(color * (1 - white) + white, light * 0.9)
        self.over(color * 0.45 + 0.55, strand * 0.7)

    def glow(self, t):
        """Nacre de la lame : halo aux couleurs de la lame, puis le fil blanc."""
        beat = t / LOOP
        inside = np.clip(np.maximum(GUARD + 0.2 - self.S, self.S - TIP + 0.12), 0, 9)
        half = 0.2 * smooth(TIP + 0.06, TIP - 0.9, self.S)
        out = np.hypot(inside, np.clip(np.abs(self.N) - half, 0, 9))
        tint = hue(np.interp(self.S, *ALONG) + 0.03 * np.sign(self.N))
        # Éclats : la lumière sort des tranchants en pans obliques, chacun de la couleur de son pied
        up = np.sign(self.N)
        foot = self.S - 0.55 * np.clip(np.abs(self.N) - half, 0, 9)  # penchés vers la pointe
        shade = self.veil[0](up * 4 + 8, foot * 8 / 2.4 - 8 * beat) + 0.75 * self.veil[1](up * 4 + 8, foot * 14 / 1.9 - 14 * beat) + 0.4 * self.veil[1](up * 4 + 20, foot * 11 + 14 * beat)
        ends = smooth(GUARD - 0.1, GUARD + 0.5, foot) * smooth(TIP + 0.25, TIP - 0.5, foot)
        tall = (0.1 + 0.85 * np.clip(0.42 + 0.75 * shade, 0, 1.3) ** 1.6) * ends + 0.06
        pane = np.clip(1 - out / tall, 0, 1)
        own = hue(np.interp(foot, *ALONG) + 0.03 * up + 0.05 * shade)
        self.over("#3A1A96", smooth(0, 0.6, pane) * 0.55)
        lightness = np.clip(0.85 * pane**2.2 + 0.18 * np.clip(shade, 0, 1), 0, 0.85)[..., None]
        self.over(own * (1 - lightness) + lightness, smooth(0.0, 0.5, pane) * 0.9)
        run = GUARD + (HEART - GUARD) * (t - HIT + 0.55) / 0.55
        passing = np.exp(-(((self.S - run) / 0.22) ** 2)) * float(smooth(HIT - 0.58, HIT - 0.45, t) * smooth(HIT + 0.12, HIT, t))
        passing = passing + 0.7 * self.wave(t, np.abs(self.S - HEART)) ** 2
        flick = np.clip(1 + 0.8 * self.crackle(np.sign(self.N) * 2 + 3, self.S * 4 - 8 * beat), 0.3, 2)
        self.over(tint * 0.35 + 0.65, smooth(0.07 + 0.05 * flick + 0.12 * passing, 0.0, out) * 0.8)
        self.over("#FFFFFF", smooth(0.03 + 0.02 * flick + 0.06 * passing, 0.0, out) * 0.97)

    def crystal(self, c, t):
        s, n, long, w, tilt, tone, spin, late = c
        beat = 2 * np.pi * (t / LOOP + late)
        s, n = s + 0.05 * np.sin(beat + 1), n + 0.09 * np.sin(beat)
        tilt, lean = tilt + 0.1 * np.sin(beat + 2), 0.32 + 0.12 * np.cos(beat)
        r = long / 2 + 0.05
        view = self.box(s, n, r * 1.5 + 0.1)
        if not view:
            return
        x, y = self.S[view] - s, self.N[view] - n
        axis = np.array([np.cos(tilt) * np.cos(lean), np.sin(tilt) * np.cos(lean), np.sin(lean)])
        u = np.cross(axis, [0, 0, 1.0])
        u = u / np.linalg.norm(u)
        v = np.cross(axis, u)
        turn = np.pi / 3 * spin * t / LOOP + late * 5
        top, low = 0.2 * long, 0.1 * long  # hauteurs où commencent les deux pointes
        normals, dist = [], []
        for k in range(6):
            side = np.cos(turn + k * np.pi / 3) * u + np.sin(turn + k * np.pi / 3) * v
            normals.append(side)
            dist.append(w)
            for sign, start in ((1, top), (-1, low)):
                slope = long / 2 - start
                m = slope * side + sign * w * axis
                normals.append(m / np.linalg.norm(m))
                dist.append(w * long / 2 / np.linalg.norm(m))
        normals, dist = np.array(normals), np.array(dist)
        front, rear = normals[:, 2] > 0.015, normals[:, 2] < -0.015
        zf = np.stack([(d - m[0] * x - m[1] * y) / m[2] for m, d in zip(normals[front], dist[front])])
        zb = np.stack([(d - m[0] * x - m[1] * y) / m[2] for m, d in zip(normals[rear], dist[rear])])
        sort_f, sort_b = np.sort(zf, axis=0), -np.sort(-zb, axis=0)
        face_f, face_b = np.argmin(zf, axis=0), np.argmax(zb, axis=0)
        thick = sort_f[0] - sort_b[0]
        nf, nb = normals[front], normals[rear]
        hit = float(self.wave(t, np.hypot(s - HEART, n)))
        lit = np.clip(nf @ LAMP, 0, 1)[face_f]
        along = (x * axis[0] + y * axis[1]) / long  # dégradé dans chaque facette : la couleur glisse d'une pointe à l'autre
        near = hue(tone + (0.2 * nf[:, 0] + 0.14 * nf[:, 1])[face_f] + 0.22 * along)
        deep = hue(tone + 0.1 + (0.2 * nb[:, 0] - 0.16 * nb[:, 1])[face_b] - 0.2 * along)
        color = np.clip(near * (0.62 + 0.4 * lit)[..., None] + deep * 0.2, 0, 1)
        flash = np.clip(0.06 + 0.8 * lit**4 + 0.2 * smooth(0.1, 0.5, along) + 0.4 * hit, 0, 0.85)[..., None]
        color = color + (1 - color) * flash
        fine = 0.35 + 0.65 * long  # arêtes plus fines sur les petits
        color = color + (1 - color) * smooth(0.035 * fine, 0.0, sort_b[0] - sort_b[1])[..., None] * 0.28  # arêtes vues à travers
        color = color + (1 - color) * smooth(0.032 * fine, 0.006 * fine, sort_f[1] - sort_f[0])[..., None] * 0.85
        color = color + (1 - color) * smooth(0.06 * fine, 0.015 * fine, thick)[..., None] * 0.7
        out = np.hypot(x, y) / r
        self.over(hue(tone), np.exp(-((out / 0.85) ** 2)) * (0.3 + 0.45 * hit), view)
        self.over("#2A1270", smooth(-0.1 * fine, -0.03 * fine, thick) * 0.85, view)
        self.over(np.clip(color, 0, 1), smooth(-0.015, 0.025, thick) * 0.97, view)
        if long > 0.35:
            tip = np.array([s, n]) + axis[:2] * long * 0.36
            self.star(*tip, (0.1 + 0.2 * hit) * (0.6 + long), 0.35 + 0.65 * hit, "#FFFFFF", hue(tone))

    def draw(self, t):
        shape = self.S.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        self.beams(t)
        self.glow(t)
        for c in sorted(CRYSTALS, key=lambda c: c[2]):
            self.crystal(c, t)
        for m in self.dust:
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            at = np.array([m["s"] + (m["lean"] + 0.18 * (m["s"] - HEART)) * old, m["side"] * (m["n"] + m["go"] * old)])
            shown = float(smooth(0, 0.12, x) * smooth(1, 0.55, x)) * (0.55 + 0.45 * np.sin(m["beat"] * old + m["phase"]))
            tint = hue(m["hue"])
            if m["big"]:
                self.star(*at, m["r"], shown, "#FFFFFF", tint)
            else:
                view = self.box(*at, m["r"] * 6)
                if view and shown > 0.01:
                    d = np.hypot(self.S[view] - at[0], self.N[view] - at[1])
                    self.over(tint, np.exp(-((d / (m["r"] * 2.6)) ** 2)) * 0.7 * shown, view)
                    self.over(tint * 0.35 + 0.65, smooth(m["r"] + 0.005, m["r"] - 0.005, d) * shown, view)

        late = (t - HIT) % LOOP
        blaze = float(np.exp(-late / 0.3) + np.exp(-(((late - LOOP) / 0.05) ** 2)))
        self.star(HEART, 0.2, 0.42 + 0.5 * blaze, 1.0, "#FFE9FF", "#C77BFF", 1.5)
        self.star(HEART, 0.2, 0.26 + 0.34 * blaze, 1.0, "#FFFFFF", "#FFFFFF", 1.5)
        self.star(TIP, 0, 0.3 + 0.05 * np.sin(4 * np.pi * t / LOOP), 1.0, "#FFFFFF", "#FF9A3C", 1.1)

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.015, 0.4, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#8A45FF"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


def one(t):
    return Prism().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "prism", sys.argv[1], "#8A45FF")
