"""Vent autour des Crocs du Vent (doc 07 §3 bis) : UN SEUL dessin animé en boucle (element_sheath.py).

    python tools/vfx/element_wind.py <dossier de sortie>

Un seul tourbillon : l'air file de la garde à la pointe en tournant autour de la lame. Des bouffées y
entrent l'une après l'autre ; chacune est un voile d'air, large au milieu et effilé aux deux bouts, qui
s'enroule, dépasse la pointe, s'ouvre et se dissipe. Feuilles et poussières suivent les mêmes lignes à la
même vitesse. Le voile est une vraie surface en 3D vue un peu de biais : là où il se plie ou se présente de
profil, il paraît plus épais, sans rien dessiner de plus.

Sortie : wind_sheath_1.png à _6.png : 2 colonnes x 4 lignes, 48 images de 512 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 24
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 256, 2
LEFT, WIDTH = 0.1, 4.4
PX = WIDTH / (CELL_W * OVER)
HEIGHT = CELL_H * OVER * PX
START, PITCH = 0.75, 1.3  # entrée du tourbillon, avance par tour (studs)
SPEED = 1.35  # tours par seconde
TURNS = 2.2  # tours jusqu'à la dissipation
TILT = 0.8  # vue de biais : l'hélice se lit en boucles et non en vagues
S, N = np.meshgrid(LEFT + (np.arange(CELL_W * OVER) + 0.5) * PX, HEIGHT / 2 - (np.arange(CELL_H * OVER) + 0.5) * PX)


def whirl(q, phase, radius, slide=0.0, flare=0.0):
    """Point du tourbillon après q tours : (s, n, profondeur vers l'œil)."""
    r = radius * (0.5 + 0.5 * smooth(-0.1, 0.9, q)) * (1 + 0.22 * smooth(1.5, 2.3, q))
    r = r + flare
    a = 2 * np.pi * q + phase
    z = r * np.sin(a)
    return START + PITCH * q + slide + TILT * z, r * np.cos(a), z


class Veil:
    def __init__(self, rng, born, phase, radius, length, wide):
        self.born, self.phase, self.radius, self.length, self.wide = born, phase, radius, length, wide
        # Filets d'air : quelques lignes nettes dans un voile léger
        self.lines = [(rng.uniform(-0.85, 0.85), rng.uniform(0.03, 0.1), rng.uniform(0.6, 1.6), rng.uniform(-0.25, 0.25)) for _ in range(6)]

    def sheet(self, t):
        age = (t - self.born) % LOOP
        head = age * SPEED
        if head > TURNS + self.length:
            return None
        u, v = np.meshgrid(np.linspace(0, 1, 900), np.linspace(-1, 1, 70))  # u : 0 à la queue, 1 en tête
        q = head - self.length * (1 - u)
        shape = np.sin(np.pi * np.clip(u, 0, 1) ** 0.8) ** 0.75
        half = self.wide * shape * (0.6 + 0.6 * smooth(0, 1.6, q))
        # Le voile est évasé comme une corolle : il garde de la largeur dans toute la boucle
        s, n, z = whirl(q, self.phase, self.radius, v * half * 0.75, v * half * 0.66)
        body = 0.3 + 0.35 * smooth(0.2, 1.0, v)  # un bord un peu plus dense : le voile a un sens
        for at, w, force, drift in self.lines:
            body = body + force * np.exp(-(((v - at - drift * (u - 0.5)) / w) ** 2))
        fade = smooth(-0.05, 0.25, q) * (1 - smooth(TURNS - 0.75, TURNS, q)) * smooth(0, 0.12, u) * smooth(1, 0.9, u)
        body = body * fade * smooth(1, 0.8, np.abs(v)) * (0.62 + 0.38 * smooth(-0.5, 0.4, z / self.radius))
        # Épaisseur vue : matière du petit carreau, quelle que soit sa taille à l'écran
        area = half * 2 / 70 * np.hypot(2 * np.pi * self.radius, PITCH) * self.length / 900
        return s, n, body * area


def splat(s, n, w):
    x, y = (s.ravel() - LEFT) / PX - 0.5, (HEIGHT / 2 - n.ravel()) / PX - 0.5
    w = w.ravel()
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - ix, y - iy
    high, wide = S.shape
    image = np.zeros(S.size)
    for dx, dy, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        a, b = ix + dx, iy + dy
        ok = (a >= 0) & (a < wide) & (b >= 0) & (b < high)
        image += np.bincount(b[ok] * wide + a[ok], (w * k)[ok], image.size)
    return image.reshape(S.shape) / PX**2


def scene():
    rng = np.random.default_rng(4)
    veils, leaves, motes = [], [], []
    count = 6
    # Deux bouffées qui se suivent sont à 137° l'une de l'autre : il y a toujours du vent des deux côtés
    apart = 2 * np.pi * SPEED * LOOP / count + 2.4
    for k in range(count):
        big = k % 2 == 0
        veils.append(Veil(rng, k * LOOP / count, k * apart, 0.7 if big else 0.46, rng.uniform(0.8, 0.95) if big else rng.uniform(0.55, 0.7), 0.19 if big else 0.12))
    for k in range(6):
        leaves.append(dict(born=(k + 0.4) * LOOP / 6, phase=k * apart + 1.1, radius=rng.uniform(0.55, 0.76), size=rng.uniform(0.11, 0.145), turn=rng.uniform(0, 6.28), spin=rng.choice([-1, 1]) * rng.uniform(1.5, 3), flip=rng.uniform(0, 6.28), roll=rng.uniform(3, 6), lag=rng.uniform(0.8, 0.95), hue=rng.uniform()))
    for k in range(16):
        motes.append(dict(born=k * 0.618 % 1 * LOOP, phase=rng.uniform(0, 6.28), radius=rng.uniform(0.35, 0.95), size=rng.choice([0.008, 0.011, 0.014]), lag=rng.uniform(0.85, 1.05)))
    return veils, leaves, motes


SCENE = None


def draw(t):
    global SCENE
    SCENE = SCENE or scene()
    veils, leaves, motes = SCENE
    thick = np.zeros_like(S)
    for veil in veils:
        sheet = veil.sheet(t)
        if sheet:
            thick += splat(*sheet)
    near, far = gaussian_filter(thick, 0.005 / PX), gaussian_filter(thick, 0.05 / PX)
    cover = 1 - np.exp(-(near * 0.9 + far * 0.25))
    col = rgb("#169A90") + (rgb("#7DF0D8") - rgb("#169A90")) * smooth(0.2, 0.6, cover)[..., None]
    col = col + (rgb("#FFFFFF") - col) * smooth(0.5, 0.88, cover)[..., None]
    alpha = np.clip(cover * 1.05, 0, 0.95)
    pre, total = col * alpha[..., None], alpha.copy()

    def over(box, color, a):
        pre[box] = np.asarray(color) * a[..., None] + pre[box] * (1 - a[..., None])
        total[box] = a + total[box] * (1 - a)

    def window(s, n, r):
        x, y, m = (s - LEFT) / PX, (HEIGHT / 2 - n) / PX, int(r / PX) + 3
        return slice(max(int(y) - m, 0), max(int(y) + m, 0)), slice(max(int(x) - m, 0), max(int(x) + m, 0))

    for mote in motes:
        q = ((t - mote["born"]) % LOOP) * SPEED * mote["lag"]
        show = float(smooth(0, 0.25, q) * (1 - smooth(1.7, TURNS, q)))
        if show > 0.02:
            s, n, _ = whirl(q, mote["phase"], mote["radius"])
            box, r = window(s, n, 0.05), mote["size"] * show
            over(box, rgb("#FFFFFF"), smooth(r + 0.006, r - 0.004, np.hypot(S[box] - s, N[box] - n)))
    for leaf in leaves:
        q = ((t - leaf["born"]) % LOOP) * SPEED * leaf["lag"]
        show = float(smooth(0.05, 0.3, q) * (1 - smooth(TURNS - 0.35, TURNS + 0.1, q)))
        if show <= 0.03:
            continue
        s, n, _ = whirl(q, leaf["phase"], leaf["radius"])
        s1, n1, _ = whirl(q + 0.02, leaf["phase"], leaf["radius"])
        size = leaf["size"] * show
        box = window(s, n, 0.2)
        # La feuille suit la ligne de vent et tourne sur elle-même
        a = np.arctan2(n1 - n, s1 - s) + 0.5 * np.sin(leaf["turn"] + leaf["spin"] * q * 2)
        flat = np.cos(leaf["flip"] + leaf["roll"] * q)
        ds, dn = S[box] - s, N[box] - n
        x, y = (ds * np.cos(a) + dn * np.sin(a)) / size, (-ds * np.sin(a) + dn * np.cos(a)) / size
        y = y - 0.16 * np.sin(x * 1.6)
        width = 0.4 * np.abs(flat) + 0.1
        half = np.where(np.abs(x) < 1, (1 - x**2) * (1 - 0.35 * x), 0) * width
        d = np.abs(y) - half
        d = np.where(np.abs(x) < 1, d, np.hypot(np.abs(x) - 1, y))
        stem = np.maximum(np.abs(y) - 0.05, np.maximum(-1.35 - x, x + 0.9))
        d = np.minimum(d, stem)
        green = rgb("#B6F03A") * (1 - leaf["hue"]) + rgb("#7FD832") * leaf["hue"]
        side = np.where((y > 0) == (flat > 0), 1.0, 0.0)[..., None]
        fill = green * (0.8 + 0.2 * side) * (1 if flat > 0 else 0.9)
        vein = smooth(0.07, 0.02, np.abs(y))[..., None]
        fill = fill * (1 - 0.55 * vein) + rgb("#EFFFC0") * 0.55 * vein
        over(box, rgb("#1C5A22"), smooth(0.2, 0.12, d))
        over(box, fill, smooth(0.03, -0.04, d))
    side = np.minimum(np.minimum(S - LEFT, LEFT + WIDTH - S), HEIGHT / 2 - np.abs(N))
    keep = smooth(0.0, 0.12, side)
    pre, total = pre * keep[..., None], total * keep
    pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
    total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
    color = np.where(total[..., None] > 2e-3, pre / np.maximum(total[..., None], 2e-3), rgb("#7DF0D8"))
    return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    with Pool() as pool:
        pack(pool.map(draw, [i / RATE for i in range(FRAMES)]), "wind", sys.argv[1], "#7DF0D8")
