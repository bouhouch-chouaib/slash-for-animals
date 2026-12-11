"""Rafale de neige autour d'une hache (doc 07 §3 bis) : UN SEUL dessin animé en boucle (element_sheath.py).

    python tools/vfx/element_snow.py <dossier de sortie>

Un seul vent : il file de la main vers la pointe en roulant sur lui-même (des tourbillons qui voyagent avec
lui) et arrache la neige du fer en filets, à l'air libre au-delà de la pointe plutôt que sur le bras. Poudre,
grains et flocons suivent tous ce vent ; les paquets, trop lourds, retombent vers la main. La neige posée sur le fer, elle, est en volume :
pièce « Snow » de tools/blades/designs.py.

Le dessin est le même vu des deux côtés : le fer est large et souvent vu de profil, rien n'y est accroché.

Sortie : snow_sheath_1.png à _5.png : 3 colonnes x 4 lignes, 60 images de 336 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_sheath import pack, rgb, smooth

FRAMES, RATE = 60, 20
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 336, 256, 2
LEFT, WIDTH = 0.5, 4.1
PX = WIDTH / (CELL_W * OVER)
HEIGHT = CELL_H * OVER * PX
WIND = 0.8  # studs/s, de la main vers la pointe
STEP = 1 / 60
S, N = np.meshgrid(LEFT + (np.arange(CELL_W * OVER) + 0.5) * PX, HEIGHT / 2 - (np.arange(CELL_H * OVER) + 0.5) * PX)

# Tourbillons : (tours par boucle, force, phase, demi-largeur)
ROLLS = [(1, 0.24, 0.6, 1.05), (2, 0.11, 2.1, 0.85), (3, 0.03, 4.4, 0.8)]


def wind(s, n, t):
    """Vitesse du vent : dérivées d'une fonction de courant, donc sans trou ni amas artificiels."""
    vs, vn = np.full_like(s, WIND), np.zeros_like(s)
    for turns, force, phase, wide in ROLLS:
        k = 2 * np.pi * turns / (WIND * LOOP)
        x = k * (s - WIND * t) + phase
        bell = np.exp(-((n / wide) ** 2))
        vs = vs + force * np.sin(x) * bell * (-2 * n / wide**2)
        vn = vn - force * k * np.cos(x) * bell
    return vs, vn


class Cloud:
    """Des grains lâchés en continu : `born` dans la boucle, portés par le vent (part `light`, 0 à 1)."""

    def __init__(self, s, n, born, life, light=1.0, drift=None, fall=0.0):
        self.born, self.life = born, life
        steps = int(np.max(life) / STEP) + 2
        drift = (np.zeros_like(s), np.zeros_like(s)) if drift is None else drift
        s, n = s.astype(float).copy(), n.astype(float).copy()
        self.path = np.empty((steps, 2, len(s)), dtype=np.float32)
        for k in range(steps):
            self.path[k] = s, n
            vs, vn = wind(s, n, born + k * STEP)
            s = s + (light * vs + (1 - light) * WIND - fall + drift[0]) * STEP
            n = n + (light * vn + drift[1]) * STEP

    def at(self, t):
        """Grains vivants à l'instant t : (indices, s, n, âge de 0 à 1)."""
        out = []
        for turn in range(int(np.max(self.life) / LOOP) + 2):
            age = t + turn * LOOP - self.born
            i = np.nonzero((age >= 0) & (age < self.life))[0]
            k = np.minimum((age[i] / STEP).astype(int), len(self.path) - 1)
            out.append((i, self.path[k, 0, i], self.path[k, 1, i], age[i] / self.life[i]))
        return [np.concatenate(x) for x in zip(*out)]


def splat(s, n, w):
    image = np.zeros(S.size)
    x, y = (s - LEFT) / PX - 0.5, (HEIGHT / 2 - n) / PX - 0.5
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - ix, y - iy
    high, wide = S.shape
    for dx, dy, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        a, b = ix + dx, iy + dy
        ok = (a >= 0) & (a < wide) & (b >= 0) & (b < high)
        image += np.bincount(b[ok] * wide + a[ok], (w * k)[ok], image.size)
    return image.reshape(S.shape)


def scene():
    rng = np.random.default_rng(6)
    # Filets de poudre : endroit, écart, fils, force, phase de la bouffée
    sources = [
        (2.3, 0.22, 5, 1.0, 0.0),
        (2.3, -0.22, 5, 1.0, 0.5),
        (2.2, 0.58, 4, 0.9, 0.3),
        (2.2, -0.58, 4, 0.9, 0.8),
        (1.85, 0.4, 4, 0.8, 0.15),
        (1.85, -0.4, 4, 0.8, 0.65),
        (1.35, 0.15, 3, 0.7, 0.55),
        (1.35, -0.15, 3, 0.7, 0.05),
    ]
    parts = []
    for s, n, threads, force, phase in sources:
        for _ in range(threads):
            count = 2600
            born = (np.arange(count) + rng.uniform(0, 1, count)) / count * LOOP
            puff = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * (born / LOOP * rng.integers(1, 3) + phase + rng.uniform(-0.1, 0.1)))) ** 1.5
            parts.append(
                (
                    s + rng.normal(0, 0.07) + rng.normal(0, 0.012, count),
                    n + rng.normal(0, 0.07) + rng.normal(0, 0.012, count),
                    born,
                    rng.uniform(2.0, 3.0) * rng.uniform(0.75, 1, count),
                    force * puff * rng.uniform(0.6, 1.3),
                    rng.normal(0, 0.045, count) * rng.choice([0.5, 1, 2.4], count),
                    rng.normal(0, 0.045, count) * rng.choice([0.5, 1, 2.4], count),
                )
            )
    s, n, born, life, weight, ds, dn = (np.concatenate(x) for x in zip(*parts))
    powder = Cloud(s, n, born, life, drift=(ds, dn))

    def few(count, life, light, fall=0.0, spread=0.1):
        # Écarts réguliers (nombre d'or) : deux départs voisins dans le temps ne le sont pas dans l'espace
        k = np.arange(count)
        s, n = 1.3 + 1.2 * (k * 0.7549 % 1), -0.8 + 1.6 * (k * 0.5698 % 1)
        born = (np.arange(count) * 0.618 % 1) * LOOP
        return Cloud(s, n, born, rng.uniform(*life, count), light, (rng.normal(0, spread, count), rng.normal(0, spread, count)), fall)

    grains = few(210, (1.0, 2.2), 0.95)
    flakes = few(7, (2.0, 2.8), 0.7)
    clumps = few(8, (1.1, 1.7), 0.3, 1.15)
    look = dict(
        grain=rng.choice([0.008, 0.011, 0.015, 0.021], 210, p=[0.35, 0.35, 0.2, 0.1]),
        flake=rng.uniform(0.085, 0.13, 7),
        turn=rng.uniform(0, np.pi, 7),
        spin=rng.choice([-1, 1], 7) * rng.uniform(0.5, 1.3, 7),
        clump=rng.uniform(0.045, 0.085, 8),
        shape=rng.uniform(0.75, 1.15, (8, 7)),
        ctilt=rng.uniform(0, 6.28, 8),
        cspin=rng.choice([-1, 1], 8) * rng.uniform(1, 3, 8),
    )
    return powder, weight, grains, flakes, clumps, look


SCENE = None


def window(s, n, r):
    """Zone de l'image autour d'un objet (évite de calculer toute la case)."""
    x, y = (s - LEFT) / PX, (HEIGHT / 2 - n) / PX
    m = int(r / PX) + 3
    return slice(max(int(y) - m, 0), max(int(y) + m, 0)), slice(max(int(x) - m, 0), max(int(x) + m, 0))


def draw(t):
    global SCENE
    SCENE = SCENE or scene()
    powder, weight, grains, flakes, clumps, look = SCENE
    i, s, n, x = powder.at(t)
    w = weight[i] * smooth(0, 0.11, x) * (1 - x) ** 0.8
    dust = splat(s, n, w)
    near, far = gaussian_filter(dust, 0.011 / PX), gaussian_filter(dust, 0.045 / PX)
    field = near * 1.5 + far * 2.6
    thick = 1 - np.exp(-field * 0.9)
    # Relief : la poudre épaisse prend la lumière d'en haut (la pointe), son dessous bleuit
    gy, gx = np.gradient(gaussian_filter(np.minimum(field, 5), 0.02 / PX))
    light = np.clip(-gx / PX * 0.02, -1, 1)
    col = rgb("#A9C0FF") + (rgb("#FFFFFF") - rgb("#A9C0FF")) * smooth(0.25, 0.85, thick)[..., None]
    shade = np.clip(-light, 0, 1) * 0.75
    col = col + (rgb("#86A6F2") - col) * shade[..., None]
    alpha = np.clip(thick * 1.02, 0, 0.96)
    pre, total = col * alpha[..., None], alpha.copy()

    def over(box, color, a):
        pre[box] = color * a[..., None] + pre[box] * (1 - a[..., None])
        total[box] = a + total[box] * (1 - a)

    for i, s, n, x in zip(*grains.at(t)):
        r = look["grain"][i] * float(smooth(0, 0.12, x) * smooth(1, 0.7, x))
        if r > 0.002:
            box = window(s, n, 0.06)
            d = np.hypot(S[box] - s, N[box] - n)
            over(box, rgb("#FFFFFF"), smooth(r + 0.006, r - 0.004, d))
    for i, s, n, x in zip(*clumps.at(t)):
        r = look["clump"][i] * float(smooth(0, 0.08, x) * smooth(1, 0.75, x))
        if r > 0.004:
            box = window(s, n, 0.14)
            a = look["ctilt"][i] + look["cspin"][i] * x * 2
            ds, dn = S[box] - s, N[box] - n
            angle = (np.arctan2(dn, ds) - a) / (2 * np.pi) * 7 % 7
            k = angle.astype(int) % 7
            edge = look["shape"][i][k] * (1 - angle % 1) + look["shape"][i][(k + 1) % 7] * (angle % 1)
            d = np.hypot(ds, dn)
            side = np.clip(0.5 + (ds * 0.8 + dn * 0.35) / r * 0.6, 0, 1)
            face = np.where((angle % 1) > 0.5, 0.12, 0)
            over(box, rgb("#8FB0F0") + (rgb("#FFFFFF") - rgb("#8FB0F0")) * np.clip(smooth(0.1, 0.65, side) - face, 0, 1)[..., None], smooth(r * edge + 0.007, r * edge - 0.005, d))
    for i, s, n, x in zip(*flakes.at(t)):
        size = look["flake"][i] * float(smooth(0, 0.1, x) * smooth(1, 0.85, x))
        if size > 0.01:
            box = window(s, n, 0.17)
            ds, dn = S[box] - s, N[box] - n
            radius = np.hypot(ds, dn)
            a = (np.arctan2(dn, ds) - look["turn"][i] - look["spin"][i] * x * 3) % (np.pi / 3) - np.pi / 6
            u, v = radius * np.cos(a) / size, np.abs(radius * np.sin(a)) / size
            arm = np.where(u < 1, v, np.hypot(u - 1, v))
            for at, long in ((0.42, 0.34), (0.7, 0.24)):  # barbes à 60°
                p, q = u - at, v
                m = np.clip(p * 0.5 + q * 0.866, 0, long)
                arm = np.minimum(arm, np.hypot(p - m * 0.5, q - m * 0.866))
            over(box, rgb("#7FA4EE"), smooth(0.2, 0.13, arm) * 0.75)
            over(box, rgb("#FFFFFF"), smooth(0.105, 0.06, arm))
    side = np.minimum(np.minimum(S - LEFT, LEFT + WIDTH - S), HEIGHT / 2 - np.abs(N))
    keep = smooth(0.01, 0.16, side)
    pre, total = pre * keep[..., None], total * keep
    pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
    total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
    color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#DCE8FF"))
    return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    with Pool() as pool:
        pack(pool.map(draw, [i / RATE for i in range(FRAMES)]), "snow", sys.argv[1], "#DCE8FF")
