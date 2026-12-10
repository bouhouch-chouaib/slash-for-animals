"""Glace autour d'une lame (doc 07 §3 bis) : UN SEUL dessin animé en boucle, comme l'eau (element_sheath.py).

    python tools/vfx/element_ice.py <dossier de sortie>

Une vague de gel parcourt la lame de la garde à la pointe, et tout vient d'elle : à son passage le cristal
se fend, éclate (les éclats sont ses vrais morceaux), puis un cristal neuf jaillit à la même place. La croûte
de givre et la brume avancent à la même vitesse. Les deux bords de la lame sont décalés d'une demi-boucle :
il reste toujours des cristaux debout.

Sortie : ice_sheath_1.png à _6.png : 2 colonnes x 4 lignes, 48 images de 512 x 256 px.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 18
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 256, 4
GUARD, TIP = 0.78, 3.05  # lame des Jumelles, studs depuis la prise
LEFT, WIDTH = 0.35, 3.4
W, H = CELL_W * OVER, CELL_H * OVER
PPS = W / WIDTH  # pixels par stud
SPEED = (TIP - GUARD) / LOOP  # vitesse de la vague de gel (studs/s)

LIGHT, PALE, MID, DEEP, DARK = "#F4FDFF", "#BDEBFF", "#6FC6FF", "#2F8EEB", "#1B5FCB"


def blade_half(s):
    t = np.clip((s - 0.62) / (3.05 - 0.62), 0, 1)
    return (0.15 - 0.02 * t) * np.clip(1 - np.clip((t - 0.86) / 0.14, 0, 1) ** 1.7, 0, 1) ** 0.65


def px(points):
    return [((s - LEFT) * PPS, H / 2 - n * PPS) for s, n in points]


def ink(color, alpha=1.0):
    return tuple(int(c * 255 + 0.5) for c in rgb(color)) + (int(alpha * 255 + 0.5),)


def blend(a, b, k):
    c = rgb(a) + (rgb(b) - rgb(a)) * k
    return "#" + "".join(f"{int(v * 255 + 0.5):02X}" for v in c)


def pop(x):
    """Jaillit, dépasse un peu, se pose."""
    x = np.clip(x, 0, 1)
    return 1 + 2.4 * (x - 1) ** 3 + 1.4 * (x - 1) ** 2


class Crystal:
    """Un prisme de glace planté dans le bord de la lame : pied étroit, corps, pointe, une arête."""

    def __init__(self, rng, side, at, lean, length, width, delay):
        self.side, self.at, self.length, self.width, self.delay = side, at, length, width, delay
        self.axis = np.array([np.sin(lean), side * np.cos(lean)])
        self.across = np.array([self.axis[1], -self.axis[0]]) * side  # vers la pointe
        self.foot = np.array([at, side * blade_half(at) * 0.55])
        self.ridge = rng.uniform(-0.3, 0.12)
        self.shoulders = (rng.uniform(0.6, 0.68), rng.uniform(0.7, 0.78))
        u = (at - GUARD) / (TIP - GUARD)
        self.crack = (u + (0 if side > 0 else 0.5)) % 1 * LOOP  # passage de la vague de gel
        # Cassures : coupes de biais le long du cristal, chaque morceau garde son élan
        cuts = np.sort(rng.uniform(0.18, 0.86, 3))
        cuts = np.clip(cuts, [0.16, 0.4, 0.64], [0.34, 0.58, 0.82])
        self.cuts = [0, *cuts, 1]
        self.tilts = [0, *rng.uniform(-0.14, 0.14, 3), 0]
        self.shards = [
            dict(
                out=rng.uniform(0.2, 0.52) * (0.5 + 0.9 * (k + 0.5) / 4),
                drift=rng.uniform(-0.25, 0.75) + SPEED * 0.5,
                spin=rng.uniform(-3.2, 3.2),
                life=rng.uniform(0.6, 0.95),
            )
            for k in range(4)
        ]
        self.shine = rng.uniform(0.35, 0.6)

    def place(self, h, w, size):
        """Point du cristal : h le long (0 pied, 1 pointe), w en travers (-1 à 1)."""
        return self.foot + self.axis * h * self.length * size + self.across * w * self.width / 2 * min(size, 1) ** 0.6

    def half(self, h, left):
        """Demi-largeur à la hauteur h, d'un côté ou de l'autre."""
        top = self.shoulders[0 if left else 1]
        return np.interp(h, [0, top, 1], [0.62, 1, 0])

    def outline(self, low, high, tilt_low, tilt_high):
        """Contour et arête du morceau compris entre deux coupes."""
        def edge(left):
            sign = -1 if left else 1
            a, b = np.clip(low + sign * tilt_low, 0, 1), np.clip(high + sign * tilt_high, 0, 1)
            top = self.shoulders[0 if left else 1]
            hs = [a] + ([top] if a < top < b else []) + [b]
            return [(h, sign * self.half(h, left)) for h in hs]

        left, right = edge(True), edge(False)
        spine = [(low, self.ridge * self.half(low, True)), (high, self.ridge * self.half(high, True) if high < 1 else 0)]
        return left, right, spine

    def draw(self, pen, t):
        age = (t - self.crack) % LOOP
        # Le cristal neuf jaillit après l'éclatement et tient jusqu'à la vague suivante
        size = pop((age - 0.3 - self.delay) / 0.26) * (1 + 0.05 * age / LOOP) if age > 0.3 + self.delay else 0
        left = LOOP - age
        if size > 0.02:
            self.body(pen, size, age, left)
        for k, shard in enumerate(self.shards):
            if age < shard["life"]:
                self.shard(pen, k, shard, age)

    def faces(self, pen, left, right, spine, to, warm, rim):
        """Deux faces de part et d'autre de l'arête, l'une éclairée, l'autre dans l'ombre."""
        lit = [to(p) for p in left] + [to(p) for p in spine[::-1]]
        dark = [to(p) for p in right] + [to(p) for p in spine[::-1]]
        pen.polygon(px(lit), fill=ink(blend(PALE, "#FFFFFF", warm), 0.94))
        pen.polygon(px(dark), fill=ink(blend(MID, "#FFFFFF", warm), 0.94))
        # Facette de la pointe, plus claire d'un côté, plus profonde de l'autre
        if len(left) == 3:
            pen.polygon(px([to(left[1]), to(left[2]), to((self.shoulders[0] - 0.08, self.ridge))]), fill=ink(blend(LIGHT, "#FFFFFF", warm), 0.97))
        if len(right) == 3:
            pen.polygon(px([to(right[1]), to(right[2]), to((self.shoulders[1] - 0.1, self.ridge))]), fill=ink(blend(DEEP, "#FFFFFF", warm), 0.95))
            foot = right[0]
            pen.polygon(px([to(foot), to(right[1]), to((self.shoulders[1] - 0.1, 0.45))]), fill=ink(blend(DARK, "#FFFFFF", warm), 0.9))
        pen.line(px([to(p) for p in spine]), fill=ink(LIGHT), width=int(0.008 * PPS))
        ring = [to(p) for p in left] + [to(p) for p in right[::-1]]
        pen.line(px(ring + ring[:2]), fill=ink("#FFFFFF"), width=max(1, int(rim * PPS)), joint="curve")

    def body(self, pen, size, age, left):
        to = lambda p: self.place(p[0], p[1], size)
        warm = 0.75 * smooth(0.22, 0.0, age - 0.3 - self.delay) + 0.7 * smooth(0.1, 0.0, left)
        edge_l, edge_r, spine = self.outline(0, 1, 0, 0)
        self.faces(pen, edge_l, edge_r, spine, to, float(warm), 0.01)
        # Un reflet remonte le cristal une fois par tour
        glide = (age - self.shine * LOOP) / 0.42
        if 0 < glide < 1:
            a, b = glide * 1.1 - 0.14, glide * 1.1
            a, b = max(a, 0), min(b, 0.98)
            if b > a:
                band = [to((a, -self.half(a, True))), to((b, -self.half(b, True))), to((min(b + 0.1, 1), self.half(min(b + 0.1, 1), False))), to((min(a + 0.1, 1), self.half(min(a + 0.1, 1), False)))]
                pen.polygon(px(band), fill=ink("#FFFFFF", 0.97))
        # Les fêlures s'ouvrent juste avant l'éclatement
        if left < 0.3:
            reach = float(smooth(0.3, 0.06, left))
            for cut, tilt in zip(self.cuts[1:-1], self.tilts[1:-1]):
                a, b = np.array(to((cut - tilt, -self.half(cut, True)))), np.array(to((cut + tilt, self.half(cut, False))))
                pen.line(px([a, a + (b - a) * reach]), fill=ink("#FFFFFF"), width=int(0.014 * PPS))

    def shard(self, pen, k, shard, age):
        x = age / shard["life"]
        slow = (1 - np.exp(-2.6 * age)) / 2.6  # freine dans l'air
        size = 1 - x**2.2
        left, right, spine = self.outline(self.cuts[k], self.cuts[k + 1], self.tilts[k], self.tilts[k + 1])
        center = self.place((self.cuts[k] + self.cuts[k + 1]) / 2, 0, 1)
        move = self.axis * shard["out"] * slow * 2.1 + np.array([shard["drift"] * slow * 1.4, 0])
        c, s = np.cos(shard["spin"] * slow * 1.6), np.sin(shard["spin"] * slow * 1.6)

        def to(p):
            d = (self.place(p[0], p[1], 1) - center) * size
            return center + move + np.array([c * d[0] - s * d[1], s * d[0] + c * d[1]])

        self.faces(pen, left, right, spine, to, float(0.9 * smooth(0.16, 0, age)), 0.009 * max(size, 0.4))


class Chip:
    """Paillette arrachée par la vague : petit losange qui file devant elle."""

    def __init__(self, rng, side, at):
        u = (at - GUARD) / (TIP - GUARD)
        self.start = (u + (0 if side > 0 else 0.5)) % 1 * LOOP + rng.uniform(0, 0.12)
        self.at = np.array([at, side * (blade_half(at) + rng.uniform(0.05, 0.3))])
        self.push = np.array([rng.uniform(0.2, 0.9), side * rng.uniform(0.3, 0.85)])
        self.size, self.turn, self.spin = rng.uniform(0.018, 0.045), rng.uniform(0, 3), rng.uniform(-4, 4)
        self.life = rng.uniform(0.7, 1.3)

    def draw(self, pen, t):
        age = (t - self.start) % LOOP
        x = age / self.life
        if x >= 1:
            return
        slow = (1 - np.exp(-2.6 * age)) / 2.6
        at = self.at + self.push * slow * 1.7
        size = self.size * smooth(0, 0.1, x) * (1 - x**2)
        a = self.turn + self.spin * slow
        axis, across = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]) * 0.5
        ring = [at + axis * size * 1.5, at + across * size, at - axis * size * 1.5, at - across * size]
        pen.polygon(px(ring), fill=ink(MID, 0.95))
        pen.polygon(px(ring[:3]), fill=ink(LIGHT, 0.98))
        pen.line(px(ring + ring[:2]), fill=ink("#FFFFFF"), width=max(1, int(0.006 * PPS)), joint="curve")


def scene():
    rng = np.random.default_rng(21)
    crystals, chips = [], []
    # Grappes : bord, endroit, hauteur du plus grand cristal, nombre de cristaux
    plan = [
        (1, 1.32, 0.62, 5),
        (1, 1.98, 0.28, 3),
        (1, 2.5, 0.5, 4),
        (-1, 1.02, 0.28, 3),
        (-1, 1.74, 0.5, 4),
        (-1, 2.36, 0.26, 2),
        (-1, 2.74, 0.32, 3),
    ]
    for side, at, tall, count in plan:
        group = []
        for k in range(count):
            x = 0 if count == 1 else 2 * k / (count - 1) - 1  # -1 côté garde, 1 côté pointe
            x += rng.uniform(-0.12, 0.12)
            length = tall * (1 - 0.58 * abs(x) ** 1.1) * rng.uniform(0.85, 1.08)
            group.append(
                Crystal(rng, side, at + 0.15 * x * (tall / 0.5) ** 0.5, 0.2 + 0.62 * x, length, (0.07 + 0.16 * length) * rng.uniform(0.9, 1.15), 0.05 + 0.1 * abs(x))
            )
        group.sort(key=lambda c: c.length)  # les grands devant
        crystals += group
        chips += [Chip(rng, side, at + rng.uniform(-0.2, 0.2)) for _ in range(count + 1)]
    return crystals, chips


def crust(pen, t):
    """Croûte de givre en dents de scie, au ras de la lame : elle gonfle au passage de la vague."""
    rng = np.random.default_rng(8)
    for side in (1, -1):
        s = GUARD
        while s < TIP - 0.1:
            step = rng.uniform(0.06, 0.13)
            u = (s + step / 2 - GUARD) / (TIP - GUARD)
            age = (t / LOOP - u - (0 if side > 0 else 0.5)) % 1
            swell = 1 + 0.7 * np.exp(-(((age if age < 0.5 else age - 1) - 0.08) / 0.07) ** 2)
            tall = rng.uniform(0.025, 0.085) * swell * (1 - 0.5 * u)
            lean = rng.uniform(0.3, 0.9) * step
            a, b = np.array([s - 0.02, side * blade_half(s) * 0.6]), np.array([s + step + 0.02, side * blade_half(s + step) * 0.6])
            top = np.array([s + lean + 0.03, side * (blade_half(s + step / 2) + tall)])
            base = a + (b - a) * 0.45
            pen.polygon(px([a, top, base]), fill=ink(PALE, 0.95))
            pen.polygon(px([base, top, b]), fill=ink(DEEP if rng.uniform() < 0.5 else MID, 0.95))
            pen.line(px([a, top, b]), fill=ink("#FFFFFF"), width=int(0.009 * PPS), joint="curve")
            s += step


def tiled(seed, cells_x, cells_y, w, h):
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((h, w)))
    kx, ky = np.fft.fftfreq(w) * w, np.fft.fftfreq(h) * h
    f *= np.exp(-((kx[None] / cells_x) ** 2) - (ky[:, None] / cells_y) ** 2)
    v = np.real(np.fft.ifft2(f))
    return (v - v.min()) / (v.max() - v.min())


MIST = [tiled(5, 9, 5, CELL_W, CELL_H), tiled(6, 18, 11, CELL_W, CELL_H)]
S, N = np.meshgrid(LEFT + (np.arange(CELL_W) + 0.5) / CELL_W * WIDTH, (0.5 - (np.arange(CELL_H) + 0.5) / CELL_H) * WIDTH / 2)


def mist(t):
    """Brume froide : coule vers la pointe, plus dense derrière la vague de gel."""
    shift = int(round(t / LOOP * CELL_W))
    noise = 0.65 * np.roll(MIST[0], shift, 1) + 0.35 * np.roll(MIST[1], shift, 1)
    u = (S - GUARD) / (TIP - GUARD)
    near = np.exp(-((np.maximum(np.abs(N) - 0.08, 0) / 0.36) ** 2)) * smooth(-0.12, 0.1, u) * smooth(1.12, 0.9, u)
    age = (t / LOOP - u - np.where(N > 0, 0, 0.5)) % 1
    return smooth(0.36, 0.66, noise) * near * (0.5 + 0.32 * np.exp(-((age - 0.12) / 0.16) ** 2))


CRYSTALS, CHIPS = scene()


def ice(t):
    canvas = Image.new("RGBA", (W, H), ink(PALE, 0))
    pen = ImageDraw.Draw(canvas)
    for crystal in CRYSTALS:
        crystal.draw(pen, t)
    crust(pen, t)
    for chip in CHIPS:
        chip.draw(pen, t)
    img = np.asarray(canvas, float) / 255
    pre = img.copy()
    pre[..., :3] *= pre[..., 3:]
    pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 4).mean((1, 3))
    # La brume passe derrière les cristaux
    fog = mist(t)
    under = np.dstack([np.broadcast_to(rgb("#D6F3FF"), fog.shape + (3,)) * fog[..., None], fog])
    pre = pre + under * (1 - pre[..., 3:])
    edge = np.minimum(np.minimum(S - LEFT, LEFT + WIDTH - S), WIDTH / 4 - np.abs(N))
    pre *= smooth(0.01, 0.05, edge)[..., None]
    color = np.where(pre[..., 3:] > 1e-3, pre[..., :3] / np.maximum(pre[..., 3:], 1e-3), rgb("#D6F3FF"))
    return np.dstack([np.clip(color, 0, 1), np.clip(pre[..., 3], 0, 1)])


if __name__ == "__main__":
    pack([ice(i / FRAMES * LOOP) for i in range(FRAMES)], "ice", sys.argv[1], "#D6F3FF")
