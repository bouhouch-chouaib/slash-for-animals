"""Images des effets électriques du boss du Nouvel An (doc 14 §5), utilisées par Shared/BossArc et Shared/BossFx.

    python tools/vfx/boss_electric.py <dossier de sortie> [nom…]

Un éclair n'est pas un dessin : c'est une ligne brisée en 3D recalculée par Shared/BossArc. Ces images ne sont que la
matière des rubans posés dessus, debout, et qui se raccordent en hauteur : `bolt` (cœur pâle, bord doré franc, lueur
ambre), `column` (colonne de lumière striée). Référence de Chouaib, 29 déc. 2026 : effets d'animation dorés, une seule
teinte chaude, formes nettes qui s'affinent. Essais refusés : photo d'éclair (« trop réaliste »), aplats en zigzag
(« pas assez bien fait »), filaments cyan. Pour changer de teinte : GOLD, puis redessiner.
La vapeur est dans boss_steam.py.
"""

import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
SS = 4  # dessiné plus grand puis réduit : bords nets sans escalier
PALE, GOLD, AMBER = (255, 250, 214), (255, 206, 38), (255, 146, 8)


def zigzag(rng, a, b, count, swing):
    # Peu de points, un coup à gauche, un coup à droite : la silhouette d'éclair qu'on lit de loin
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    side = np.array([-d[1], d[0]])
    pts, sign = [a], rng.choice((-1, 1))
    for i in range(1, count):
        u = (i + rng.uniform(-0.22, 0.22)) / count
        pts.append(a + d * u + side * sign * rng.uniform(0.45, 1.0) * swing)
        sign = -sign if rng.random() < 0.85 else sign
    return pts + [b]


def strand(pts, w0, w1):
    # Une bande qui s'affine, en morceaux à angles vifs
    lens = np.concatenate([[0], np.cumsum([np.hypot(*(q - p)) for p, q in zip(pts, pts[1:])])])
    return [(p, q, w0 + (w1 - w0) * lens[i] / lens[-1], w0 + (w1 - w0) * lens[i + 1] / lens[-1]) for i, (p, q) in enumerate(zip(pts, pts[1:]))]


def fill(pen, pieces, k, color):
    # Coins vifs : chaque morceau est prolongé jusqu'à croiser le suivant
    for p, q, wp, wq in pieces:
        d = q - p
        n = np.hypot(*d) or 1
        f, s = d / n, np.array([-d[1], d[0]]) / n
        a, b = wp * k / 2, wq * k / 2
        e, g = min(a, n) * 0.55, min(b, n) * 0.55
        poly = [p - f * e, p + s * a, q + s * b, q + f * g, q - s * b, p - s * a]
        pen.polygon([tuple(v * SS) for v in poly], fill=color)


def paint(size, strands):
    W, H = size
    im = Image.new("RGBA", (W * SS, H * SS), (255, 255, 255, 0))
    pen = ImageDraw.Draw(im)
    for pieces in strands:
        fill(pen, pieces, 1, (255, 255, 255, 255))
    return im.resize((W, H), Image.LANCZOS)


def white(im):
    # Blanc teinté par le jeu : on ne garde que la forme
    return Image.merge("RGBA", [Image.new("L", im.size, 255)] * 3 + [im.getchannel("A")])


def save(name, im):
    # Couleur prolongée dans le vide : pas de liseré sombre
    a = np.asarray(im).copy()
    a[a[..., 3] < 3] = (*AMBER, 0) if a[..., 0].min() < 250 else (255, 255, 255, 0)
    Image.fromarray(a, "RGBA").save(f"{OUT}/{name}.png")
    print(name, im.size)


def shade(heat, alpha):
    # Une seule teinte, de l'ambre (0) au doré (0,5) puis au presque blanc (1)
    keys = np.array([AMBER, GOLD, PALE], float)
    rgb = np.dstack([np.interp(heat, (0, 0.5, 1), keys[:, k]) for k in range(3)])
    return Image.fromarray(np.dstack([rgb, np.clip(alpha, 0, 1) * 255]).round().astype(np.uint8), "RGBA")


def edge(d, soft):
    # 1 à l'intérieur (d < 0), 0 dehors, sur une transition étroite
    return np.clip(0.5 - d / soft, 0, 1)


def walk(rng, H, levels):
    # Chemin brisé, du grand détour au petit tremblement ; il se referme en hauteur
    y = np.arange(H)
    x = np.zeros(H)
    for count, size in levels:
        v = np.array([rng.uniform(-1, 1) for _ in range(count)])
        at = (np.arange(count) + np.array([rng.uniform(-0.35, 0.35) for _ in range(count)])) * H / count
        x += np.interp(y, np.concatenate([at - H, at, at + H]), np.tile(v, 3)) * size
    return x


def bolt():
    # Le corps occupe un tiers de la largeur ; le reste est la lueur
    H, W = 512, 128
    rng = random.Random(3)
    x = np.linspace(-1, 1, W)[None]
    mid = walk(rng, H, ((6, 0.035), (17, 0.02)))[:, None]
    half = 0.27 + walk(rng, H, ((7, 0.05), (23, 0.025)))[:, None]
    d = np.abs(x - mid) - half
    body, heart = edge(d, 0.05), edge(d + half * 0.42, 0.07)
    glow = np.exp(-np.maximum(d, 0) / 0.17) * 0.55 * np.clip((1 - np.abs(x)) / 0.5, 0, 1)
    save("bolt", shade(body * 0.5 + heart * 0.5, np.maximum(body, glow)))


def column():
    # Des stries verticales, brossées, plus serrées et plus claires au milieu
    H, W = 1024, 256
    rng = random.Random(8)
    x = np.linspace(-1, 1, W)[None]
    y = np.arange(H)[:, None] / H
    light, veil = np.zeros((H, W)), np.exp(-((x / 0.42) ** 2)) * 0.5
    for _ in range(70):
        at, wide = rng.gauss(0, 0.33), rng.uniform(0.008, 0.05)
        long, start, force = rng.uniform(0.25, 0.8), rng.random(), rng.uniform(0.25, 0.9)
        u = ((y - start) % 1) / long  # la strie se referme en hauteur
        taper = np.where(u < 1, np.sin(np.clip(u, 0, 1) * math.pi) ** 0.7, 0)
        light = np.maximum(light, edge(np.abs(x - at) - wide * taper, 0.018) * force * (taper > 0.02) * math.exp(-((at / 0.6) ** 2)))
    fade = np.clip((1 - np.abs(x)) / 0.55, 0, 1) ** 1.3
    core = np.exp(-((x / 0.26) ** 2)) * np.ones((H, 1))
    save("column", shade(np.clip(0.16 + core * 0.28 + light * 0.46, 0, 1), np.clip(veil * 1.5 + light * 0.7 + core * 0.35, 0, 1) * fade))


def spikes(N, rng, count, reach, wide):
    # Pointes effilées qui partent du centre
    y, x = np.mgrid[0:N, 0:N] / (N / 2) - 1 + 1 / N
    r, t = np.hypot(x, y), np.arctan2(y, x)
    best = np.full((N, N), 9.0)
    for k in range(count):
        a = (k + rng.uniform(-0.35, 0.35)) * 2 * math.pi / count
        far, w = rng.uniform(*reach), rng.uniform(*wide)
        d = np.abs((t - a + math.pi) % (2 * math.pi) - math.pi)
        across = np.where(d < 1.5, r * np.sin(d), 9)
        best = np.minimum(best, across - w * np.clip(1 - r / far, 0, 1) + np.where(r > far, 9, 0))
    return best, r


def contact():
    # Point d'impact : une étoile à bords francs dans une boule de lumière
    d, r = spikes(256, random.Random(4), 13, (0.4, 0.92), (0.05, 0.13))
    body, heart = edge(d, 0.03), edge(d + 0.035, 0.03)
    ball = np.exp(-((r / 0.2) ** 2))
    glow = np.exp(-r * 3.6) * 0.75 * np.clip(1 - r, 0, 1)
    save("contact", shade(np.clip(body * 0.5 + heart * 0.5 + ball, 0, 1), np.maximum(np.maximum(body, ball), glow)))


def pool():
    # Au sol : la lumière étalée, et un anneau brossé qui s'ouvre
    N = 512
    y, x = np.mgrid[0:N, 0:N] / (N / 2) - 1 + 1 / N
    r, t = np.hypot(x, y), np.arctan2(y, x)
    rng = random.Random(9)
    ring = np.zeros((N, N))
    for _ in range(15):
        a, long = rng.uniform(-math.pi, math.pi), rng.uniform(0.35, 1.1)
        at, wide = rng.uniform(0.76, 0.9), rng.uniform(0.008, 0.024)
        u = np.abs((t - a + math.pi) % (2 * math.pi) - math.pi) / long
        ring = np.maximum(ring, edge(np.abs(r - at) - wide * np.sqrt(np.clip(1 - u, 0, 1)), 0.012) * (u < 1) * rng.uniform(0.5, 1))
    glow = np.exp(-((r / 0.42) ** 2)) * 0.8
    save("pool", shade(np.clip(glow * 0.9 + ring * 0.6, 0, 1), np.maximum(glow, ring) * np.clip((1 - r) / 0.06, 0, 1)))


def sliver():
    # Éclat courbe, effilé aux deux bouts
    N = 128
    y, x = np.mgrid[0:N, 0:N] / (N / 2) - 1 + 1 / N
    r, t = np.hypot(x + 0.75, y), np.arctan2(y, x + 0.75)
    d = np.abs(r - 1.05) - 0.11 * np.clip(1 - (t / 0.82) ** 2, 0, 1)
    body = edge(d, 0.05) * (np.abs(t) < 0.82)
    save("sliver", shade(body * 0.5 + edge(d + 0.05, 0.04) * 0.5, body))


def star(rng, N, arms, inner=0.0):
    c, out = N / 2, []
    for k in range(arms):
        t = (k + rng.uniform(-0.22, 0.22)) * 2 * math.pi / arms
        r = N * (0.46 if k % 2 == 0 else 0.34) * rng.uniform(0.9, 1)
        way = np.array([math.cos(t), math.sin(t)])
        pts = zigzag(rng, c + way * inner, c + way * r, 4, 0.14)
        out.append((pts, 1.0))
        p, turn = pts[2], rng.choice((-1, 1)) * 0.75
        tip = p + np.array([math.cos(t + turn), math.sin(t + turn)]) * r * 0.36
        out.append(([p, (p + tip) / 2 + way * 5, tip], 0.6))
    return out


def scar():
    N = 512
    arms = star(random.Random(6), N // 2, 8)
    im = white(paint((N, N), [strand([p * 2 for p in pts], 22 * k, 3) for pts, k in arms]))
    save("scar", im)


def seam():
    # Sillon : une fente anguleuse, blanche ; le jeu la teinte, du blanc chaud à l'orange
    W, H = 256, 1024
    rng = random.Random(12)
    n = 16
    pts = [np.array([W / 2 + (17 if i % 2 else -17) * rng.uniform(0.4, 1), i * H / n]) for i in range(n)]
    wide = [rng.uniform(24, 50) for _ in range(n)]
    loop, w = [pts[-1] - (0, H), *pts, pts[0] + (0, H)], [wide[-1], *wide, wide[0]]
    strands = [[(loop[i], loop[i + 1], w[i], w[i + 1]) for i in range(len(loop) - 1)]]
    for i in range(1, n, 2):
        i += rng.random() < 0.5  # tantôt d'un côté, tantôt de l'autre
        i %= n
        s = 1 if pts[i][0] > W / 2 else -1
        strands.append(strand([pts[i], pts[i] + (s * 30, 14), pts[i] + (s * rng.uniform(48, 72), 34)], 17, 1))
    save("seam", white(paint((W, H), strands)))


def lights():
    # Étincelle : fine, tête vive et queue qui s'efface
    h, w = 256, 32
    v, u = np.mgrid[0:h, 0:w]
    v, u = v / h, np.abs((u + 0.5) / (w / 2) - 1)
    wide = np.where(v < 0.16, np.sqrt(np.clip(v / 0.16, 0, 1)), np.clip((1 - v) / 0.84, 0, 1)) * 0.8
    a = np.clip((wide - u) / 0.25 + 0.5, 0, 1) * (wide > 0.02) * np.where(v < 0.3, 1, np.exp(-(v - 0.3) * 1.6))
    save("spark", Image.fromarray(np.dstack([np.full((h, w, 3), 255, np.uint8), (a * 255).astype(np.uint8)]), "RGBA"))
    u = np.abs(np.linspace(-1, 1, 128))[None] * np.ones((64, 1))
    a = (np.exp(-u * 3.4) * np.clip((1 - u) / 0.5, 0, 1) ** 1.5 * 255).astype(np.uint8)
    save("soft", Image.fromarray(np.dstack([np.full((64, 128, 3), 255, np.uint8), a]), "RGBA"))


def warning():
    # Annonce au sol : un disque franc cerclé, avec douze repères d'horloge
    N, c = 1024, 512
    im = Image.new("RGBA", (N * 2, N * 2), (255, 255, 255, 0))
    pen = ImageDraw.Draw(im)

    def disc(r, a):
        pen.ellipse([(c - r) * 2, (c - r) * 2, (c + r) * 2, (c + r) * 2], fill=(255, 255, 255, a))

    disc(0.9 * c, 255)
    disc(0.8 * c, 70)
    for k in range(12):
        t = k * math.pi / 6
        f, s = np.array([math.cos(t), math.sin(t)]), np.array([-math.sin(t), math.cos(t)])
        long, wide = (0.2, 0.05) if k % 3 == 0 else (0.11, 0.032)
        pen.polygon([tuple((c + (f * r + s * w) * c) * 2) for r, w in ((0.81, -wide), (0.81, wide), (0.8 - long, 0))], fill=(255, 255, 255, 255))
    save("warning", im.resize((N, N), Image.LANCZOS))


ALL = {f.__name__: f for f in (bolt, column, contact, pool, sliver, scar, seam, lights, warning)}
if __name__ == "__main__":
    for name in sys.argv[2:] or ALL:
        ALL[name]()
