"""Images de l'attaque des Ailes du Paradis (doc 07 §C1, Config/Heaven, ThrowScene/Heaven).

    python tools/vfx/heaven_scene.py <dossier de sortie> [nom…]

  - glory : gloire, rayons de soleil inégaux autour d'un cœur blanc   - rosette : rosace de lumière, tracés d'or
  - shaft : rai de lumière, debout (source en haut)                   - clouds : 4 cumulus peints, 2 x 2 cases
  - nova : étoile à longues branches                                  - wings : paire d'ailes, blanche (image d'impact)
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, gaussian_filter1d

N = 1024
GOLD = [(0.0, "#D9780A"), (0.3, "#F5A51E"), (0.55, "#FFCF4A"), (0.78, "#FFEDA6"), (1.0, "#FFFFFF")]


def rgb(hexa):
    return np.array([int(hexa[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def ramp(stops, t):
    t = np.clip(t, 0, 1)
    xs = [p for p, _ in stops]
    cols = np.array([rgb(c) for _, c in stops])
    return np.stack([np.interp(t, xs, cols[:, k]) for k in range(3)], -1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(folder, name, color, alpha):
    out = np.concatenate([np.clip(color, 0, 1), np.clip(alpha, 0, 1)[..., None]], -1)
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(Path(folder) / f"heaven_{name}.png", optimize=True)


def grid(n=N):
    c = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(c, -c)
    return x, y, np.hypot(x, y), np.arctan2(y, x)


def glory(folder):
    rng = np.random.default_rng(7)
    _, _, r, a = grid()
    light = np.zeros_like(r)
    count = 46
    for k in range(count):
        at = (k + rng.uniform(-0.35, 0.35)) / count * math.tau
        big = k % 4 == 0
        wide = rng.uniform(0.045, 0.075) if big else rng.uniform(0.012, 0.04)
        long = rng.uniform(0.8, 0.98) if big else rng.uniform(0.45, 0.8)
        off = np.abs((a - at + math.pi) % math.tau - math.pi)
        # Un rai : bords nets près du cœur, il s'ouvre et s'efface vers le bout
        edge = smooth(wide, wide * 0.35, off)
        light += edge * smooth(long, long * 0.15, r) * (0.62 if big else 0.4)
    light = 1 - np.exp(-light * 1.25)
    light += 0.9 * np.exp(-((r / 0.2) ** 2)) + 0.4 * np.exp(-((r / 0.45) ** 2))
    light *= smooth(1.0, 0.86, r)
    light = gaussian_filter(light, 1.2)
    save(folder, "glory", ramp(GOLD, light * 0.95), np.clip(light, 0, 1) ** 0.9)


def rosette(folder):
    ss = 3
    size = N * ss
    mid = size / 2
    fine = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(fine)

    def at(angle, radius, cx=mid, cy=mid):
        return cx + math.cos(angle) * radius * mid, cy + math.sin(angle) * radius * mid

    def ring(radius, width, center=(mid, mid), fill=255):
        r = radius * mid
        d.ellipse([center[0] - r, center[1] - r, center[0] + r, center[1] + r], outline=fill, width=int(width * mid))

    def curve(points, width, fill=255):
        d.line(points, fill=fill, width=int(width * mid), joint="curve")

    # Couronne de rayons : lances longues et courtes
    for k in range(32):
        a = k / 32 * math.tau
        out = 0.95 if k % 4 == 0 else (0.87 if k % 2 == 0 else 0.82)
        half = 0.028 if k % 4 == 0 else 0.018
        d.polygon([at(a, out), at(a + half, 0.765), at(a, 0.745), at(a - half, 0.765)], fill=255)
    ring(0.735, 0.012)
    ring(0.70, 0.005)
    # Plumes couchées entre les deux cercles
    for k in range(48):
        a = k / 48 * math.tau
        curve([at(a + 0.1 * t, 0.695 - 0.085 * t) for t in np.linspace(0, 1, 8)], 0.006, 220)
    ring(0.605, 0.01)
    # Douze pétales gothiques, deux arcs qui se croisent
    for k in range(12):
        a = k / 12 * math.tau
        for side in (-1, 1):
            pts = []
            for t in np.linspace(0, 1, 40):
                pts.append(at(a + side * 0.262 * math.sin(math.pi * t) ** 0.8, 0.24 + 0.36 * t))
            curve(pts, 0.009)
        c = at(a, 0.45)
        ring(0.05, 0.006, c)
        d.polygon([at(0, 0.032, *c), at(math.pi / 2, 0.032, *c), at(math.pi, 0.032, *c), at(-math.pi / 2, 0.032, *c)], fill=255)
        c = at(a + math.tau / 24, 0.548)
        ring(0.028, 0.005, c)
    ring(0.24, 0.011)
    ring(0.215, 0.004)
    star = []
    for k in range(16):
        star.append(at(k / 16 * math.tau, (0.2 if k % 4 == 0 else 0.14) if k % 2 == 0 else 0.06))
    d.polygon(star, fill=255)
    line = np.asarray(fine.resize((N, N), Image.LANCZOS)) / 255.0
    _, _, r, _ = grid()
    near = gaussian_filter(line, 5)
    wide = gaussian_filter(line, 22)
    light = line * 0.95 + near * 1.1 + wide * 1.0 + 0.22 * np.exp(-((r / 0.3) ** 2))
    light *= smooth(1.0, 0.93, r)
    tone = np.clip(0.18 + line * 0.8 + near * 0.55, 0, 1)
    save(folder, "rosette", ramp(GOLD, tone), np.clip(light, 0, 1))


def shaft(folder):
    w, h = 512, 1024
    rng = np.random.default_rng(3)
    x = np.linspace(-1, 1, w)[None, :] * np.ones((h, 1))
    v = np.linspace(0, 1, h)[:, None] * np.ones((1, w))  # 0 en haut, à la source
    streaks = np.zeros((h, w))
    for scale, force in ((34, 0.5), (14, 0.35), (5, 0.25)):
        a, b = (gaussian_filter1d(rng.standard_normal(w), scale / 2) for _ in range(2))
        a, b = a / a.std(), b / b.std()
        streaks += force * (a[None, :] * (1 - v) + b[None, :] * v)
    body = smooth(0.98, 0.25, np.abs(x)) ** 1.3
    light = body * np.clip(0.55 + 0.34 * streaks, 0.06, 1.2)
    light += 0.4 * np.exp(-((x / 0.2) ** 2))
    light *= smooth(0.0, 0.05, v) * (1 - 0.55 * v) * smooth(1.0, 0.8, v)
    light *= smooth(1.0, 0.9, np.abs(x))
    save(folder, "shaft", ramp(GOLD, 0.5 + 0.7 * light), np.clip(light * 1.1, 0, 1))


def cloud(seed, n=512, over=2):
    """Cumulus : des boules rangées en tas sur une base presque plate, éclairées d'en haut, liseré d'or."""
    rng = np.random.default_rng(seed)
    s = n * over
    c = (np.arange(s) + 0.5) / s * 2 - 1
    x, y = np.meshgrid(c, -c)
    depth = np.full((s, s), -9.0)
    nx, ny, nz = (np.zeros((s, s)) for _ in range(3))
    balls = []
    peak = rng.uniform(-0.25, 0.25)
    for _ in range(70):
        u = rng.uniform(-0.74, 0.74)
        top = 0.56 * math.exp(-(((u - peak) / 0.42) ** 2)) - 0.1
        yy = rng.uniform(-0.34, max(top, -0.28))
        r = rng.uniform(0.1, 0.24) * (1 - 0.55 * abs(u) ** 1.5)
        balls.append((u, yy, rng.uniform(-0.12, 0.12), r))
    for _ in range(320):  # petites boules accrochées aux grosses
        bx, by, bz, br = balls[rng.integers(0, 70)]
        a = rng.uniform(-0.25, math.pi + 0.25)
        balls.append((bx + math.cos(a) * br * 0.9, by + math.sin(a) * br * 0.9, bz + rng.uniform(0, br * 0.5), br * rng.uniform(0.2, 0.46)))
    for bx, by, bz, r in balls:
        dx, dy = x - bx, y - by
        d2 = dx * dx + dy * dy
        inside = d2 < r * r
        z = np.where(inside, bz + np.sqrt(np.maximum(r * r - d2, 0)), -9)
        mask = z > depth
        depth = np.where(mask, z, depth)
        nx, ny, nz = np.where(mask, dx / r, nx), np.where(mask, dy / r, ny), np.where(mask, (z - bz) / r, nz)
    alpha = (depth > -5).astype(float)
    # Les boules se fondent un peu : un nuage, pas des billes
    nx, ny, nz = (0.45 * gaussian_filter(k, 4) + 0.55 * gaussian_filter(k, 14) for k in (nx, ny, nz))
    lit = np.clip(0.16 + 0.95 * ny + 0.2 * nz - 0.12 * nx, 0, 1)
    tall = smooth(-0.5, 0.4, y)
    tone = np.clip(0.16 + 0.62 * lit + 0.34 * tall, 0, 1)
    color = ramp([(0.0, "#9A86C8"), (0.25, "#C3A9D6"), (0.45, "#F2C6B4"), (0.62, "#FFE0A8"), (0.8, "#FFF6E0"), (1.0, "#FFFFFF")], tone)
    edge = gaussian_filter(alpha, 9)
    rim = np.clip((0.86 - edge) * 1.8, 0, 1) * alpha
    color = color * (1 - 0.6 * rim[..., None]) + rgb("#FFE07A") * 0.6 * rim[..., None]
    # Le bas se perd dans la lumière
    alpha = gaussian_filter(alpha, 2.2) * smooth(-0.5, -0.2, y)
    glow = gaussian_filter(alpha, 22) * 0.45 * smooth(1, 0.8, np.abs(x)) * smooth(1, 0.8, np.abs(y))
    full = np.maximum(alpha, glow)
    k = (alpha / np.maximum(full, 1e-4))[..., None]
    color = np.where(gaussian_filter((depth > -5).astype(float), 3)[..., None] > 0.02, color, rgb("#FFE9B0"))
    color = color * k + rgb("#FFE09A") * (1 - k)
    out = np.concatenate([color * full[..., None], full[..., None]], -1)
    out = out.reshape(n, over, n, over, 4).mean((1, 3))
    return out


def clouds(folder):
    sheet = np.zeros((N, N, 4))
    for k, seed in enumerate((11, 24, 35, 48)):
        i, j = divmod(k, 2)
        sheet[i * 512 : (i + 1) * 512, j * 512 : (j + 1) * 512] = cloud(seed)
    alpha = sheet[..., 3]
    save(folder, "clouds", sheet[..., :3] / np.maximum(alpha, 1e-4)[..., None], alpha)


def nova(folder):
    x, y, r, _ = grid()
    light = np.zeros_like(r)

    def branch(angle, long, wide, force):
        c, s = math.cos(angle), math.sin(angle)
        u, w = np.abs(x * c + y * s), np.abs(-x * s + y * c)
        fine = wide * np.maximum(1 - u / long, 0) ** 1.6 + 1e-4
        return force * np.exp(-((w / fine) ** 1.3)) * smooth(long, long * 0.2, u)

    for k in range(2):
        light += branch(k * math.pi / 2, 0.98 if k else 0.8, 0.05, 1.5)
        light += branch(math.pi / 4 + k * math.pi / 2, 0.46, 0.03, 0.9)
    light += 1.4 * np.exp(-((r / 0.1) ** 2)) + 0.5 * np.exp(-((r / 0.28) ** 2))
    halo = np.exp(-(((r - 0.5) / 0.012) ** 2)) * 0.3 + np.exp(-(((r - 0.5) / 0.05) ** 2)) * 0.13
    light = (light + halo) * smooth(1.0, 0.85, r)
    light = np.clip(light, 0, 1.2)
    save(folder, "nova", ramp(GOLD, 0.25 + 0.8 * light), np.clip(light, 0, 1) ** 0.85)


def wings(folder):
    """Ailes grandes ouvertes, plumes détachées : blanches, le jeu les teinte."""
    ss = 3
    size = N * ss
    image = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(image)

    def feather(root, angle, long, wide):
        pts = []
        c, s = math.cos(angle), math.sin(angle)
        for side in (1, -1):
            row = []
            for t in np.linspace(0, 1, 18):
                half = wide * (math.sin(math.pi * min(t * 0.86 + 0.08, 1)) ** 0.7) * (1 - max(t - 0.8, 0) * 2.4)
                sag = -0.1 * long * t * t
                row.append((t * long, side * max(half, 0) + sag))
            pts += row if side == 1 else row[::-1]
        out = []
        for a, b in pts:
            out.append((root[0] + a * c - b * s, root[1] + a * s + b * c))
        return out

    def put(points, mirror, fill):
        sign = -1 if mirror else 1
        d.polygon([((0.5 + sign * px * 0.42) * size, (0.52 - py * 0.42) * size) for px, py in points], fill=fill)

    arm = [(0.04, 0.02), (0.2, 0.26), (0.42, 0.36), (0.6, 0.4)]

    def along(t):
        f = t * (len(arm) - 1)
        k = min(int(f), len(arm) - 2)
        f -= k
        return tuple(arm[k][i] + (arm[k + 1][i] - arm[k][i]) * f for i in (0, 1))

    for mirror in (False, True):
        for count, low, long, wide in ((15, 0.0, 0.62, 0.034), (12, 0.06, 0.36, 0.03), (9, 0.1, 0.19, 0.026)):
            for k in range(count):
                t = k / (count - 1)
                angle = math.radians(-96 + 146 * t**1.25)
                size_k = long * (0.62 + 0.5 * math.sin(math.pi * (0.2 + 0.62 * t)))
                root = along(0.12 + 0.88 * t)
                points = feather(root, angle, size_k, wide)
                put(feather(root, angle, size_k * 1.015, wide * 1.45), mirror, 0)  # le vide entre deux plumes
                put(points, mirror, 255)
    alpha = np.asarray(image.resize((N, N), Image.LANCZOS)) / 255.0
    save(folder, "wings", np.ones((N, N, 3)), alpha)


if __name__ == "__main__":
    target = sys.argv[1]
    names = sys.argv[2:] or ["glory", "rosette", "shaft", "clouds", "nova", "wings"]
    for name in names:
        globals()[name](target)
        print(name)
