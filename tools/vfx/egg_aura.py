"""Aura manga de l'œuf du lendemain (Config/BaseEgg.Aura, doc 02 §14 bis), d'après l'image de Chouaib du 26 déc. 2026.

    python tools/vfx/egg_aura.py <dossier de sortie>

  - egg_burst.png : au sol, vu de dessus : éclats rouges, magenta et blancs qui partent de l'œuf, sur une ombre
    sombre (sans elle, rien ne se lirait sur la neige). 1024 x 1024, déjà en couleur.
  - egg_claw.png : une griffe d'énergie, racine en bas, pointe en haut. 128 x 512, déjà en couleur.
  - egg_streaks.png : quatre traits de pinceau debout (2 x 2, 512 x 512). Blancs, teintés par le jeu.
  - egg_swirl.png : petit tourbillon à trois bras. 128 x 128, blanc.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

RED, CRIMSON, MAGENTA, PINK, WHITE = (np.array(c) / 255 for c in ((255, 26, 58), (176, 6, 40), (226, 56, 255), (255, 130, 176), (255, 236, 250)))
SHADE = np.array((58, 0, 26)) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def over(rgb, a, color, alpha):
    """Pose une couche (couleur unie, alpha) sur le dessin."""
    out = alpha + a * (1 - alpha)
    rgb[:] = (color * alpha[..., None] + rgb * (a * (1 - alpha))[..., None]) / np.maximum(out, 1e-5)[..., None]
    a[:] = out


def hump(u):
    """Nul en 0 et en 1, plein au milieu."""
    return np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1)


def save(rgb, a, path, zoom=1):
    h, w = a.shape[0] // zoom, a.shape[1] // zoom
    box = lambda x: x.reshape(h, zoom, w, zoom, -1).mean((1, 3))
    small = box(a)
    color = np.where(small > 1e-3, box(rgb * a[..., None]) / np.maximum(small, 1e-4), rgb.reshape(-1, 3).mean(0))
    data = (np.clip(np.dstack([color, small]), 0, 1) * 255).round().astype(np.uint8)
    Image.fromarray(data, "RGBA").save(path, optimize=True)


def fibres(rng, x, count, sharp):
    """Poils d'un pinceau : bruit lissé à une dimension."""
    knots = rng.uniform(0, 1, count)
    return np.clip(np.interp(np.clip(x, 0, 1) * (count - 1), np.arange(count), knots) * sharp - (sharp - 1) * 0.45, 0, 1)


def burst(path):
    n = 1024
    Y, X = ((np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1).astype(np.float32)
    R, T = np.hypot(X, Y), np.arctan2(Y, X)
    rng = np.random.default_rng(8)
    rgb, a = np.zeros((n, n, 3), np.float32) + SHADE.astype(np.float32), np.zeros((n, n), np.float32)
    over(rgb, a, SHADE, 0.62 * (1 - smooth(0.18, 0.86, R)))
    over(rgb, a, RED, 0.42 * np.exp(-((R - 0.42) / 0.24) ** 2))

    def streak(color, angle, r0, r1, wide, curl, alpha, core=0.0):
        d = np.angle(np.exp(1j * (T - angle - curl * (R - r0)))).astype(np.float32) * R
        near = (np.abs(d) < wide) & (R > r0) & (R < r1)  # on ne peint que là où le trait passe
        d, u = d[near], (R[near] - r0) / (r1 - r0)
        half = wide * u ** 0.7 * (1 - u) ** 0.9 * 1.6 + 1e-5
        v = d / half
        mask = np.clip((1 - np.abs(v)) * half * n / 5, 0, 1)
        hair = 0.5 + 0.5 * fibres(rng, v * 0.5 + 0.5, 9, 1.8)
        part, b = rgb[near], a[near]
        over(part, b, color, alpha * mask * hair * (1 - smooth(0.62, 1, u) * 0.7))
        if core:
            over(part, b, WHITE, core * np.clip((0.34 - np.abs(v)) * 4, 0, 1) * mask * (1 - smooth(0.25, 0.8, u)))
        rgb[near], a[near] = part, b

    count = 46
    for k in range(count):  # voiles larges et transparents, dessous
        color = (CRIMSON, RED, RED, MAGENTA)[k % 4]
        streak(color, k * 2.399, 0.02, rng.uniform(0.5, 0.92), rng.uniform(0.05, 0.12), rng.uniform(0.1, 0.35), 0.42)
    for k in range(count * 3):  # éclats : partent du centre, très pointus
        color = (RED, RED, PINK, CRIMSON, MAGENTA, RED, WHITE)[k % 7]
        r0 = rng.uniform(0.03, 0.42)
        streak(color, rng.uniform(0, 2 * np.pi), r0, min(r0 + rng.uniform(0.28, 0.62), 0.97), rng.uniform(0.008, 0.03), rng.uniform(0.05, 0.4), 0.92)
    for angle, reach in ((0.5, 0.74), (2.3, 0.6), (3.9, 0.82), (5.3, 0.66)):  # quatre coups plus forts
        for lane in (-0.07, 0, 0.06):
            streak(MAGENTA if lane else PINK, angle + lane, 0.06, reach - abs(lane) * 2, 0.042, 0.2, 0.85, 0.9)
    for k in range(9):  # filets qui tournent autour en s'écartant
        r, start, length = rng.uniform(0.42, 0.74), k * 2.399, rng.uniform(0.5, 1.1)
        u = np.mod(T - start, 2 * np.pi) / length
        half = rng.uniform(0.004, 0.009) * np.where(u < 1, hump(u) ** 0.7, 0) + 1e-5
        mask = np.clip((half - np.abs(R - r - 0.14 * u)) * n / 2.5, 0, 1) * (half > 1e-4)
        over(rgb, a, (RED, PINK, MAGENTA)[k % 3], 0.75 * mask)
    a *= 1 - smooth(0.88, 0.99, R)
    save(rgb, a, path)


def claw(path):
    w, h, zoom = 128, 512, 2
    Y, X = np.mgrid[0:h * zoom, 0:w * zoom].astype(np.float32)
    x, y = X / (w * zoom) * 2 - 1, 1 - Y / (h * zoom)
    rng = np.random.default_rng(3)
    rgb, a = np.zeros(x.shape + (3,), np.float32) + RED.astype(np.float32), np.zeros(x.shape, np.float32)
    half = 0.66 * smooth(0, 0.16, y) ** 0.7 * (1 - y) ** 0.75 + 1e-4
    v = x / half
    over(rgb, a, RED, 0.3 * np.exp(-(x / (half + 0.16)) ** 2 * 2.2) * smooth(0, 0.12, y) * (1 - smooth(0.86, 1, y)))
    mask = np.clip((1 - np.abs(v)) * half * w * zoom / 3, 0, 1)
    hair = 0.62 + 0.38 * fibres(rng, v * 0.5 + 0.5, 11, 1.7)
    over(rgb, a, RED, 0.95 * mask * hair)
    over(rgb, a, CRIMSON, 0.7 * mask * smooth(0.35, 0.95, v))
    for lane, wide, low, high in ((-0.35, 0.13, 0.05, 0.92), (0.02, 0.08, 0.2, 0.8), (-0.68, 0.07, 0.1, 0.7), (0.4, 0.06, 0.3, 0.75)):
        u = (y - low) / (high - low)
        line = np.where((u > 0) & (u < 1), hump(u) ** 0.6, 0) * wide + 1e-5
        over(rgb, a, PINK if wide < 0.1 else WHITE, 0.85 * np.clip((1 - np.abs(v - lane) / line) * 1.6, 0, 1) * mask)
    save(rgb, a, path, zoom)


def streaks(path):
    n, zoom = 256, 2
    Y, X = np.mgrid[0:n * zoom, 0:n * zoom].astype(np.float32) / (n * zoom)
    rng = np.random.default_rng(21)
    out = np.zeros((n * zoom * 2,) * 2, np.float32)
    for cell in range(4):
        a = np.zeros_like(X)
        for k in range(3 + cell % 2):
            x0, low, high = 0.5 + rng.uniform(-0.1, 0.1), rng.uniform(0.04, 0.3), rng.uniform(0.66, 0.96)
            wide, bend = rng.uniform(0.012, 0.034), rng.uniform(-0.05, 0.05)
            u = (Y - low) / (high - low)
            ragged = 0.55 + 0.45 * np.interp(np.clip(u, 0, 1) * 13, np.arange(14), rng.uniform(0, 1, 14))
            half = np.where((u > 0) & (u < 1), hump(u) ** 0.8, 0) * wide * ragged + 1e-5
            d = np.abs(X - x0 - bend * np.sin(np.pi * u))
            a = np.maximum(a, np.clip((half - d) * n * zoom / 2.5, 0, 1))
        r, c = divmod(cell, 2)
        out[r * n * zoom:(r + 1) * n * zoom, c * n * zoom:(c + 1) * n * zoom] = a
    save(np.ones(out.shape + (3,), np.float32), out, path, zoom)


def swirl(path):
    n, zoom = 128, 3
    Y, X = ((np.mgrid[0:n * zoom, 0:n * zoom] + 0.5) / (n * zoom) * 2 - 1).astype(np.float32)
    R, T = np.hypot(X, Y), np.arctan2(Y, X)
    d = np.angle(np.exp(3j * (T - 2.6 * R))) / 3 * R
    u = np.clip((R - 0.16) / 0.7, 0, 1)
    half = 0.17 * hump(u) ** 0.8 * (1 - 0.45 * u)
    a = np.clip((half - np.abs(d)) * n / 2, 0, 1) + 0.22 * np.exp(-(R / 0.4) ** 2)
    save(np.ones(a.shape + (3,), np.float32), np.clip(a, 0, 1) * (1 - smooth(0.9, 1, R)), path, zoom)


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        jobs = [pool.submit(f, folder / f"egg_{f.__name__}.png") for f in (burst, claw, streaks, swirl)]
        for job in jobs:
            job.result()


if __name__ == "__main__":
    main()
