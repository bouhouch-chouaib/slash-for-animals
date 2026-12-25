"""Aura manga de la lame lancée (Config/LancerTiers.Aura, doc 07 §B1) : flammes d'énergie à plat, cernées d'encre.

    python tools/vfx/throw_aura.py <dossier de sortie>

  - aura_side(_hot).png : la lame file vers la droite, vue de côté. 8 images de 512 x 256 (2 x 4), en boucle.
  - aura_back(_hot).png : la même, vue de derrière. 8 images de 256 x 256 (4 x 2), en boucle.
Le premier dessin est gris : le jeu le teinte à la couleur de la lame (l'encre reste noire). « hot » est le blanc chaud,
tiré du même dessin et posé dessus : liseré et filets d'énergie. Le milieu est creux : on voit la lame.
Une seule matière : toutes les langues naissent sur la lame et filent vers l'arrière à la même vitesse.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes, distance_transform_edt

FRAMES = 8
OVER = 2  # dessiné deux fois plus grand, puis réduit
WORKERS = 4


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tongue(mask, X, Y, root, tip, width, bend, blunt=0.75):
    """Une langue de flamme : large à la racine, pointue au bout, un peu courbée."""
    d = np.asarray(tip) - np.asarray(root)
    long = np.hypot(*d)
    if long < 1e-3:
        return
    a = d / long
    u = ((X - root[0]) * a[0] + (Y - root[1]) * a[1]) / long
    side = -(X - root[0]) * a[1] + (Y - root[1]) * a[0]
    side = side - bend * long * np.sin(np.clip(u, 0, 1) * np.pi) * 0.5
    half = width * np.where(u < 0, np.sqrt(np.clip(1 - (u * long / width) ** 2, 0, 1)), np.clip(1 - u, 0, 1) ** blunt)
    mask |= (np.abs(side) < half) & (u < 1)


def shrink(x):
    h, w = x.shape
    return x.reshape(h // OVER, OVER, w // OVER, OVER).mean((1, 3))


def pack(tone, alpha):
    a = shrink(alpha)
    c = np.where(a > 1e-3, shrink(tone * alpha) / np.maximum(a, 1e-4), 0.8)
    h, w = a.shape
    ys, xs = np.mgrid[0:h, 0:w]
    a = a * np.clip(np.minimum.reduce([xs, ys, w - 1 - xs, h - 1 - ys]) / 4, 0, 1)
    g = np.clip(c, 0, 1) * 255
    return np.dstack([g, g, g, np.clip(a, 0, 1) * 255]).round().astype(np.uint8)


def paint(mask, veins, hollow, ink):
    """Aplats de manga : encre au bord, bande vive, corps ; et le blanc chaud à part."""
    mask = binary_fill_holes(mask)
    inside = distance_transform_edt(mask)
    outside = distance_transform_edt(~mask)
    aa = OVER * 0.8
    shape = np.clip(0.5 + (inside - outside) / aa, 0, 1)
    line = 1 - smooth(ink - aa, ink + aa, inside)
    band = smooth(ink * 3.6 - aa, ink * 3.6 + aa, inside)
    tone = (0.74 + 0.26 * band) * (1 - line) + 0.04 * line
    alpha = shape * (1 - hollow * (1 - line))
    glow = np.exp(-outside / (ink * 3.2)) * 0.34 * (1 - shape)
    total = alpha + glow
    body = pack((tone * alpha + 1.0 * glow) / np.maximum(total, 1e-4), total)
    rim = band * (1 - smooth(ink * 5.0 - aa, ink * 5.0 + aa, inside))
    hot = np.maximum(rim * 0.95, veins * band * 0.9) * shape * (1 - hollow * 0.75)
    return body, pack(np.ones_like(hot), hot)


def side(f):
    W, H = 512, 256
    Y, X = (np.mgrid[0:H * OVER, 0:W * OVER] / (H * OVER)).astype(np.float32)
    Y = Y - 0.5
    rng = np.random.default_rng(23)
    t, nose, count = f / FRAMES, 1.9, 16
    s = nose - X

    def body(back):
        return 0.195 * (1 - np.exp(-np.clip(back, 0, None) / 0.26)) ** 0.8 * (1 - 0.6 * smooth(0.45, 1.3, back))

    mask = (s > 0) & (s < 1.0) & (np.abs(Y) < body(s))
    for k in range(count):
        phase, lane = (k * 0.618) % 1, (-1) ** k * rng.uniform(0.7, 1)
        size, bend = rng.uniform(0.75, 1.3), rng.uniform(0.05, 0.3)
        life = (phase + t) % 1  # une vie par boucle : naît près de la pointe, file vers l'arrière
        back = 0.16 + 0.95 * life
        grow = np.sin(np.pi * (0.08 + 0.92 * life)) ** 0.6
        root = (nose - back, lane * float(body(np.array(back))) * 0.6)
        out = np.sign(lane) * (0.2 - 0.12 * life) * size * grow
        tongue(mask, X, Y, root, (root[0] - (0.42 + 0.3 * life) * size * grow, root[1] + out), 0.062 * size * grow + 1e-3, bend * np.sign(lane), 0.9)
    for k, (dy, reach) in enumerate(((-0.06, 0.62), (0.0, 0.86), (0.065, 0.54))):  # la queue, dans l'axe
        sway = np.sin(2 * np.pi * (t + k / 3)) * 0.04
        long = reach * (1 + 0.14 * np.sin(2 * np.pi * (t * 2 + k * 0.4)))
        tongue(mask, X, Y, (nose - 0.85, dy), (nose - 0.85 - long, dy * 0.5 + sway), 0.085, sway * 3, 0.9)
    # Filets d'énergie : de longs fuseaux blancs qui filent dans le corps
    veins = np.zeros(X.shape, bool)
    for k in range(9):
        life = (k * 0.618 + t) % 1
        lane = rng.uniform(-0.8, 0.8)
        back = 0.25 + 1.05 * life
        y = lane * float(body(np.array(back))) * 0.85
        long = rng.uniform(0.18, 0.34) * np.sin(np.pi * life) ** 0.5
        tongue(veins, X, Y, (nose - back, y), (nose - back - long, y), 0.011, 0, 1)
    hollow = 0.8 * (1 - smooth(0.5, 1.15, np.hypot((s - 0.5) / 0.46, Y / 0.12)))
    return paint(mask, veins.astype(float), hollow, 5.2 * OVER / 2)


def back(f):
    W = 256
    Y, X = ((np.mgrid[0:W * OVER, 0:W * OVER] / (W * OVER) - 0.5) * 2).astype(np.float32)
    rng = np.random.default_rng(5)
    t, count = f / FRAMES, 12
    R = np.hypot(X, Y)
    mask = R < 0.44
    veins = np.zeros(X.shape, bool)
    for k in range(count):
        phase, size, off = rng.uniform(0, 1), rng.uniform(0.7, 1.2), rng.uniform(-0.2, 0.2)
        angle = (k + off) / count * 2 * np.pi
        beat = 0.68 + 0.32 * np.sin(2 * np.pi * (t + phase))
        reach = 0.5 + 0.42 * beat * size
        root = (np.cos(angle) * 0.34, np.sin(angle) * 0.34)
        tip = (np.cos(angle + 0.45) * reach, np.sin(angle + 0.45) * reach)
        tongue(mask, X, Y, root, tip, 0.15 * size, 0.26, 0.9)
        r = 0.36 + 0.1 * beat
        tongue(veins, X, Y, (np.cos(angle + 0.12) * r, np.sin(angle + 0.12) * r), (np.cos(angle + 0.38) * reach * 0.86, np.sin(angle + 0.38) * reach * 0.86), 0.022, 0.2, 1)
    return paint(mask, veins.astype(float), 0.97 * (1 - smooth(0.2, 0.46, R)), 3.6 * OVER / 2)


def sheet(cells, cols):
    h, w = cells[0].shape[:2]
    out = np.zeros((h * (len(cells) // cols), w * cols, 4), np.uint8)
    for k, c in enumerate(cells):
        r, q = divmod(k, cols)
        out[r * h:(r + 1) * h, q * w:(q + 1) * w] = c
    return Image.fromarray(out, "RGBA")


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(WORKERS) as pool:
        for name, draw, cols in (("aura_side", side, 2), ("aura_back", back, 4)):
            frames = list(pool.map(draw, range(FRAMES)))
            for layer, suffix in enumerate(("", "_hot")):
                sheet([pair[layer] for pair in frames], cols).save(folder / f"{name}{suffix}.png", optimize=True)


if __name__ == "__main__":
    main()
