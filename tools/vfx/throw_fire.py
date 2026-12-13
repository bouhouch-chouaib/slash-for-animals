"""Feu des lancers d'arme (Config/Throws, doc 07 §C1) : même feu que la lame (element_fire.py).

    python tools/vfx/throw_fire.py <dossier de sortie> [wall comet burst scorch]

  - fire_wall_1..4.png : mur de flammes qui se répète en largeur, enroulé en cercle dans le jeu. 16 images de
    1024 x 256, quatre par planche, en boucle.
  - fire_burst_1..4.png : l'explosion, de l'étincelle à la fumée. 16 images de 512 x 512, quatre par planche.
  - fire_comet.png : flammes couchées derrière la lame qui file vers la droite. 8 images de 512 x 256, en boucle.
  - fire_scorch.png : anneau brûlé au sol, encore rouge.
Chaque matière vient d'un seul courant : langues, déchirures et braises montent à la même vitesse.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

from element_fire import HEAT, Noise, ramp
from element_sheath import rgb, smooth

OVER = 2


def finish(pre, alpha, w, h):
    """Couleur prémultipliée et opacité -> case RGBA à sa taille."""
    stack = np.dstack([pre, alpha]).reshape(h, OVER, w, OVER, 4).mean((1, 3))
    a = np.clip(stack[..., 3:], 0, 1)
    color = np.where(a > 1e-3, stack[..., :3] / np.maximum(a, 1e-3), rgb("#FF8A2A"))
    return (np.dstack([np.clip(color, 0, 1), a]) * 255).round().astype(np.uint8)


def save(folder, name, cells, cols, rows):
    h, w = cells[0].shape[:2]
    sheet = np.zeros((h * rows, w * cols, 4), np.uint8)
    for k, cell in enumerate(cells):
        r, c = divmod(k, cols)
        sheet[r * h : (r + 1) * h, c * w : (c + 1) * w] = cell
    Image.fromarray(sheet, "RGBA").save(Path(folder) / f"{name}.png", optimize=True)


def paint(heat, glow_px, wrap, halo=0.4):
    """Chaleur (positive dans la flamme) -> couleur et opacité, avec l'air chaud autour."""
    alpha = smooth(0.0, 0.06, heat)
    col = ramp(HEAT, np.clip(heat * 1.08, 0, 1))
    body = alpha * (0.88 + 0.12 * smooth(0.1, 0.4, heat))
    glow = gaussian_filter(alpha, glow_px, mode=("nearest", "wrap") if wrap else "constant") * halo
    pre = col * body[..., None] + rgb("#FF6A1E") * (glow * (1 - body))[..., None]
    return pre, body + glow * (1 - body)


def dots(pre, alpha, X, Y, list_, period=None):
    for x, y, r, heat in list_:
        dx = np.abs(X - x)
        if period:
            dx = np.minimum(dx, period - dx)
        a = smooth(r * 1.25, r * 0.75, np.hypot(dx, Y - y))
        color = ramp(HEAT, np.array([[heat]]))[0, 0]
        pre = color * a[..., None] + pre * (1 - a[..., None])
        alpha = a + alpha * (1 - a)
    return pre, alpha


def wall(folder):
    w, h, frames = 1024, 256, 16
    period = 4.0  # largeur du dessin, en hauteurs
    X, Y = np.meshgrid((np.arange(w * OVER) + 0.5) / (w * OVER) * period, 1 - (np.arange(h * OVER) + 0.5) / (h * OVER))
    rng = np.random.default_rng(21)
    sway, fine = Noise(3, 10, 4), Noise(5, 22, 8)
    tear, tear2 = Noise(7, 26, 5), Noise(8, 56, 10)
    tongues, x, big = [], 0.0, True
    while x < period - 0.1:
        tongues.append((x, rng.uniform(0.72, 0.9) if big else rng.uniform(0.36, 0.56), rng.uniform(0.15, 0.21) if big else rng.uniform(0.1, 0.14), rng.integers(1, 3), rng.uniform(), rng.uniform()))
        x += rng.uniform(0.13, 0.19)
        big = not big
    embers = [(rng.uniform(0, period), rng.uniform(), rng.uniform(0.004, 0.01), rng.uniform(-0.1, 0.1)) for _ in range(30)]
    cells = []
    for f in range(frames):
        t = f / frames
        u = X / period
        bend = sway(u * 10, Y * 4 * 0.62 - t * 4)
        bend2 = fine(u * 22, Y * 8 * 0.62 - t * 8)
        foot = X + (0.15 * bend + 0.055 * bend2) * np.clip(Y / 0.35, 0, 1.7)
        reach = np.full(X.shape, 0.13)
        for at, tall, wide, beat, p1, p2 in tongues:
            now = tall * (0.84 + 0.16 * np.sin(2 * np.pi * (beat * t + p1)) + 0.08 * np.sin(2 * np.pi * (3 * t + p2)))
            away = np.abs((foot - at + period / 2) % period - period / 2) / wide
            reach = np.maximum(reach, now * np.clip(1 - away, 0, 1) ** 0.6)
        heat = 1 - Y / reach
        rip = np.clip(Y / 0.75, 0, 1)
        a = tear(foot / period * 26, Y * 5 * 0.62 - t * 5)
        b = tear2(foot / period * 56, Y * 10 * 0.62 - t * 10)
        heat += (0.8 * a + 0.34 * b) * (0.12 + 0.9 * rip) - 0.05 * rip
        heat = np.where(Y < 0.97, heat, -1)
        pre, alpha = paint(heat, 9 * OVER, True)
        sparks = []
        for at, birth, r, side in embers:
            age = (t - birth) % 1
            y = 0.25 + 0.72 * age
            sparks.append(((at + side * np.sin(age * 5)) % period, y, r * smooth(1, 0.6, age) * smooth(0, 0.1, age) + 1e-4, 0.75 - 0.5 * age))
        pre, alpha = dots(pre, alpha, X, Y, sparks, period)
        keep = smooth(1.0, 0.9, Y)
        cells.append(finish(pre * keep[..., None], alpha * keep, w, h))
    for k in range(4):
        save(folder, f"fire_wall_{k + 1}", cells[k * 4 : k * 4 + 4], 1, 4)


def comet(folder):
    w, h, frames = 512, 256, 8
    # s : distance derrière la pointe (0 à droite, 2 à gauche) ; n : en travers
    S, N = np.meshgrid(2 - (np.arange(w * OVER) + 0.5) / (w * OVER) * 2, 0.5 - (np.arange(h * OVER) + 0.5) / (h * OVER))
    S = S - 0.1
    rng = np.random.default_rng(6)
    sway, tear, tear2 = Noise(13, 12, 4), Noise(14, 18, 5), Noise(15, 40, 12)
    cells = []
    for f in range(frames):
        t = f / frames
        bend = sway(N * 6 + 20, S * 2 - t * 4)
        n = N + 0.14 * bend * np.clip(S / 1.2, 0, 1)
        # Nez rond, puis trois langues qui s'étirent
        half = 0.2 * np.sqrt(np.clip(S / 0.22, 0, 1)) * (1 - 0.35 * np.clip(S / 1.8, 0, 1))
        across = np.abs(n) / np.maximum(half, 1e-3)
        reach = np.zeros(S.shape)
        for at, long, wide, p in ((0.0, 1.75, 0.15, 0.0), (0.11, 1.3, 0.1, 0.35), (-0.12, 1.15, 0.1, 0.7), (0.18, 0.75, 0.06, 0.2), (-0.19, 0.7, 0.06, 0.55)):
            now = long * (0.9 + 0.1 * np.sin(2 * np.pi * (t + p)))
            reach = np.maximum(reach, now * np.clip(1 - np.abs(n - at) / wide, 0, 1) ** 0.5)
        heat = np.minimum(1 - S / np.maximum(reach, 1e-3), 1.25 * (1 - across * 0.75) + 0.3)
        rip = np.clip(S / 1.5, 0, 1)
        heat += (0.75 * tear(n * 14 + 5, S * 2.5 - t * 5) + 0.35 * tear2(n * 30 + 9, S * 6 - t * 12)) * (0.1 + 0.85 * rip)
        heat = np.where((S > 0) & (reach > 0.02), heat * smooth(0, 0.05, S) - 0.02, -1)
        pre, alpha = paint(heat, 8 * OVER, False)
        sparks = [((k * 0.618 % 1 * 0.5 - 0.25), 0.4 + 1.3 * ((t + k * 0.37) % 1), 0.003 + 0.003 * (k % 3), 0.6) for k in range(11)]
        pre, alpha = dots(pre, alpha, N, S, sparks)
        keep = smooth(0.5, 0.4, np.abs(N)) * smooth(1.9, 1.7, S)
        cells.append(finish(pre * keep[..., None], alpha * keep, w, h))
    save(folder, "fire_comet", cells, 2, 4)


def burst(folder):
    """Éruption : une gerbe de langues jaillit d'un coup, monte, puis se détache du sol et se déchire."""
    n, frames = 512, 16
    X, Y = np.meshgrid((np.arange(n * OVER) + 0.5) / (n * OVER) * 2 - 1, 1 - (np.arange(n * OVER) + 0.5) / (n * OVER))
    rng = np.random.default_rng(12)
    sway, sway2 = Noise(51, 14, 12), Noise(52, 30, 24)
    tear, tear2 = Noise(53, 26, 16), Noise(54, 60, 32)
    # Langues : hautes au milieu, plus basses et penchées vers l'extérieur sur les côtés
    tongues = []
    for at in np.linspace(-0.62, 0.62, 17):
        side = abs(at) / 0.62
        tall = (0.9 - 0.62 * side**0.8) * rng.uniform(0.82, 1.04)
        tongues.append((at + rng.uniform(-0.02, 0.02), tall, rng.uniform(0.09, 0.13) * (1.35 - 0.45 * side), rng.uniform(0, 0.05) + 0.05 * side))
    shards = [(rng.uniform(-1.0, 1.0), rng.uniform(0.45, 1.25), rng.uniform(0.004, 0.011), rng.uniform(0.45, 0.8)) for _ in range(60)]
    cells = []
    for f in range(frames):
        t = (f + 0.7) / frames
        flow = 2.1 * (1 - np.exp(-2.6 * t))
        wide = 0.35 + 0.65 * (1 - np.exp(-9 * t))
        fan = 1 + 0.55 * np.clip(Y, 0, 1) ** 1.3
        curl = 0.12 * sway(X * 7 + 20, (Y - flow) * 5) + 0.05 * sway2(X * 15 + 9, (Y - flow) * 12)
        foot = X / (wide * fan) + curl * np.clip(Y / 0.3, 0, 1.4)
        reach = np.zeros(X.shape)
        for at, tall, w, late in tongues:
            up = 1 - np.exp(-7.5 * max(t - late, 0))
            reach = np.maximum(reach, tall * up * np.clip(1 - np.abs(foot - at) / w, 0, 1) ** 0.5)
        heat = 1 - Y / np.maximum(reach, 1e-3)
        a = tear(foot * 13 + 3, (Y - flow) * 8)
        b = tear2(foot * 30 + 8, (Y - flow) * 20)
        rip = np.clip(Y / 0.7, 0, 1)
        heat = heat + (0.7 * a + 0.3 * b) * (0.1 + 0.6 * rip)
        # La gerbe quitte le sol, refroidit et se troue
        leave = smooth(0.4, 1.25, t)
        heat = heat - leave * (1.15 * np.clip(1 - Y / (0.15 + 0.75 * leave), 0, 1) + 0.35 + 0.8 * leave * (0.4 + 0.9 * a + 0.5 * b))
        heat = np.where(reach > 0.01, heat + 0.45 * (1 - smooth(0.0, 0.3, t)), -1)
        # Éclair du départ, au ras du sol
        pop = smooth(0.32, 0.0, t)
        flash = pop * 1.3 - np.hypot(X / 0.75, Y / 0.3) * (1.0 + 0.25 * sway2(np.arctan2(Y, X) * 6, np.zeros_like(X)))
        heat = np.maximum(heat, flash)
        heat = heat * smooth(1.0, 0.9, Y) - 0.4 * smooth(0.92, 1.0, Y)
        pre, alpha = paint(heat, 10 * OVER, False)
        sparks = []
        out = 1 - np.exp(-4 * t)
        for vx, vy, r, hot in shards:
            y = vy * out * 0.78 - 0.3 * t * t
            if y > 0.02:
                sparks.append((vx * out * 0.85, y, r * smooth(1, 0.5, t) * smooth(0.02, 0.15, t) + 1e-4, hot * (1 - 0.4 * t)))
        pre, alpha = dots(pre, alpha, X, Y, sparks)
        keep = smooth(1.0, 0.93, np.abs(X)) * smooth(1.0, 0.96, Y)
        cells.append(finish(pre * keep[..., None], alpha * keep, n, n))
    for k in range(4):
        save(folder, f"fire_burst_{k + 1}", cells[k * 4 : k * 4 + 4], 2, 2)


def scorch(folder):
    n = 1024
    c = (np.arange(n * OVER) + 0.5) / (n * OVER) * 2 - 1
    X, Y = np.meshgrid(c, c)
    r, a = np.hypot(X, Y), np.arctan2(Y, X) / (2 * np.pi) % 1
    big, small, crack = Noise(41, 18, 8), Noise(42, 64, 16), Noise(43, 150, 6)
    edge = 0.05 * big(a * 18, r * 8) + 0.03 * small(a * 64, r * 16)
    band = 1 - np.abs(r - 0.78 + edge) / (0.15 + 0.05 * crack(a * 150, r * 3))
    burnt = smooth(0.0, 0.35, band)
    # Suie tirée vers l'extérieur par le souffle
    soot = np.clip(0.6 + 0.9 * crack(a * 150, r * 2), 0, 1) * smooth(1.0, 0.8, r) * smooth(0.5, 0.78, r) * 0.5
    ember = smooth(0.5, 0.95, band + 0.4 * small(a * 64 + 5, r * 16))
    alpha = np.clip(np.maximum(burnt * 0.92, soot), 0, 1)
    col = rgb("#241014") * (1 - ember[..., None]) + ramp(HEAT, np.clip(ember * 0.72, 0, 1)) * ember[..., None]
    alpha = alpha * smooth(1.0, 0.95, r)
    save(folder, "fire_scorch", [finish(col * alpha[..., None], alpha, n, n)], 1, 1)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[2:]  # rien : tout
    for make in (wall, comet, burst, scorch):
        if not wanted or make.__name__ in wanted:
            make(out)
            print(make.__name__)
