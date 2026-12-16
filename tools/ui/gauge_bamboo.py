"""Jauge de la plateforme (doc 04 §5) : le bambou que le joueur tranche, et ce qui vole autour.
Usage : python tools/ui/gauge_bamboo.py <dossier de sortie>
-> gauge_bamboo (bambou allumé, sur sa brique), gauge_blade (curseur), gauge_leaf (feuille blanche, teintée par
le code), gauge_cut (la coupe : anneau clair et creux), gauge_slash (trait de coupe blanc), gauge_rays (rayons).
Les nœuds suivent Config/Launch.Gauge (20 à 88 % de la hauteur) : si ExceptionalWidth change, redessiner.
Mesures en pixels d'interface : les mêmes que Config/Theme.Gauge."""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

INK = (11, 14, 26)
EXCEPTIONAL = 0.12
TUBE_W, TUBE_H = 100, 512
PAD_X, PAD_TOP, BASE = 22, 8, 57  # autour du tube : contour et brique du bas
OUTLINE = 6
OUT = 1.5  # pixels d'image par pixel d'interface
AA = 3

# Tons de Theme.Gloss : haut, milieu, bas, lèvre
RED = ("#FF6FA0", "#FF3B4E", "#E0142C", "#8A0616")
ORANGE = ("#FFC24D", "#FF8A2B", "#F5560F", "#8F2E00")
LIME = ("#F3FF8A", "#C9F53F", "#8FDE22", "#3F7A0B")
GREEN = ("#9BF56A", "#3FDD3A", "#14B53A", "#0B6A1E")
GOLD = ("#FFF8C4", "#FFDC4A", "#FFB000", "#8F5200")


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (1, 3, 5)], float)


def ramp(t, stops):
    """Dégradé par arrêts (position, couleur)"""
    xs = [s[0] for s in stops]
    cols = np.array([s[1] for s in stops])
    return np.stack([np.interp(t, xs, cols[:, c]) for c in range(3)], -1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def over(base, color, alpha):
    base[..., :3] = base[..., :3] * (1 - alpha[..., None]) + np.asarray(color, float) * alpha[..., None]


def save(image, size, path):
    image.resize(size, Image.LANCZOS).save(path)
    print(path, size)


def bamboo(out):
    s = OUT * AA
    w, h = TUBE_W + PAD_X * 2, PAD_TOP + TUBE_H + BASE
    W, H = round(w * s), round(h * s)
    yy, xx = np.mgrid[0:H, 0:W]
    x = (xx + 0.5) / s - w / 2
    y = (yy + 0.5) / s - PAD_TOP  # 0 : sommet du tube, TUBE_H : sa base

    step = (1 - EXCEPTIONAL) / 4
    nodes = [TUBE_H * (1 - step * i) for i in range(5)]  # 0, 5, 10, 15, 20
    bounds = nodes + [0.0]
    tones = [RED, ORANGE, LIME, GREEN, GOLD]

    # Silhouette : chaque segment se pince au milieu, chaque nœud déborde
    half = np.full(y.shape, 44.0)
    for i in range(5):
        low, high = bounds[i], bounds[i + 1]
        t = np.clip((low - y) / (low - high), 0, 1)
        inside = (y <= low) & (y > high)
        pinch = 43 + 5 * np.abs(2 * t - 1) ** 2.2
        half = np.where(inside, pinch, half)
    half = np.where(y > TUBE_H, 48, half)
    for n in nodes[1:]:
        half = np.maximum(half, 48 + 5 * np.exp(-(((y - n) / 6.5) ** 2)))
    # Sommet arrondi
    r = 30
    cap = np.clip((r - y) / r, 0, 1)
    half = np.where(y < r, half - r * (1 - np.sqrt(np.clip(1 - cap**2, 0, 1))), half)
    half = np.where(y < 0, -99, half)

    px = np.zeros((H, W, 4))
    u = np.clip(x / np.maximum(half, 1), -1, 1)
    body = (np.abs(x) <= half) & (y <= TUBE_H + 6)

    for i in range(5):
        low, high = bounds[i], bounds[i + 1]
        inside = body & (y <= (low if i else TUBE_H + 6)) & (y > high)
        top, mid, bottom, lip = map(rgb, tones[i])
        t = np.clip((y - high) / (low - high), 0, 1)
        color = ramp(t, [(0, top * 0.45 + mid * 0.55), (0.4, mid), (1, bottom)])
        # Le cylindre : clair à gauche, qui s'enfonce dans l'ombre à droite
        light = np.exp(-(((u + 0.42) / 0.34) ** 2))
        dark = smooth(0.25, 1, u)
        edge = smooth(-0.72, -1, u)
        color = color + (top - color) * (light * 0.75)[..., None]
        color = color + (lip - color) * (dark * 0.62 + edge * 0.45)[..., None]
        # Lumière renvoyée au bord droit
        rim = np.exp(-(((u - 0.86) / 0.05) ** 2)) * 0.45
        color = color + (mid - color) * rim[..., None]
        # Fibres
        wave = np.sin(u * 46 + np.sin(y / 31 + i) * 0.5) * np.sin(u * 17 + i * 2)
        fibre = np.clip(wave - 0.55, 0, 1) * 0.28 * smooth(0, 0.12, t) * smooth(1, 0.85, t)
        color = color + (lip - color) * fibre[..., None]
        px[inside, :3] = color[inside]
        px[inside, 3] = 255

    # Nœuds : gorge sombre, puis bourrelet clair (un peu bombé vers le bas, comme vu d'en haut)
    for i, n in enumerate(nodes[1:], start=1):
        above, under = tones[i], tones[i - 1]
        bow = 5 * (1 - u**2)
        d = y - (n + bow - 2.5)
        over(px, rgb(under[3]) * 0.75, body * np.exp(-(((d - 9.5) / 4.5) ** 2)) * 0.75)
        ridge = body * smooth(8, 6.8, np.abs(d))
        tone = ramp(np.clip((d + 8) / 16, 0, 1), [(0, rgb(above[0])), (0.35, rgb(above[1])), (1, rgb(above[2]))])
        tone = tone + (rgb(above[3]) - tone) * (smooth(0.1, 1, u) * 0.6)[..., None]
        for c in range(3):
            px[..., c] = px[..., c] * (1 - ridge) + tone[..., c] * ridge
        line = np.maximum(np.exp(-(((d - 8) / 1.5) ** 2)), np.exp(-(((d + 8) / 1.2) ** 2)) * 0.8)
        over(px, INK, body * line * 0.85)
        over(px, (255, 255, 255), body * np.exp(-((d + 3.5) / 1.8) ** 2) * np.exp(-(((u + 0.42) / 0.24) ** 2)) * 0.95)

    # Reflet de verre, coupé à chaque nœud
    for i in range(5):
        low, high = bounds[i], bounds[i + 1]
        a, b = high + (16 if i < 4 else 15), low - (15 if i else 10)
        if b - a < 8:
            continue
        for cx, width, a2, b2, alpha in ((-24, 5.5, a, b, 0.8), (-12.5, 1.8, a + (b - a) * 0.12, b - (b - a) * 0.4, 0.6)):
            dy = np.maximum(np.maximum(a2 + width - y, y - (b2 - width)), 0)
            dist = np.hypot(x - cx, dy)
            fade = 1 - 0.55 * np.clip((y - a2) / (b2 - a2), 0, 1)
            over(px, (255, 255, 255), body * smooth(width + 0.5, width - 0.5, dist) * alpha * fade)

    # Brique à tenons orange : le pied, dans la matière du jeu
    def block(x0, x1, y0, y1, r):
        dx = np.maximum(np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r, 0)
        dy = np.maximum(np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r, 0)
        return np.hypot(dx, dy) <= r

    top, mid, bottom, lip = map(rgb, ORANGE)
    shape = body.copy()
    ink = np.zeros_like(body)
    foot = []
    for cx in (-42, 0, 42):  # tenons du dessus
        foot.append((block(cx - 13, cx + 13, TUBE_H + 1, TUBE_H + 20, 4), top * 0.7 + mid * 0.3))
    foot.append((block(-63, 63, TUBE_H + 10, TUBE_H + 49, 8), None))
    for mask, tint in foot:
        m = Image.fromarray((mask * 255).astype("uint8")).filter(ImageFilter.MaxFilter(2 * round(2.2 * s) + 1))
        ink = np.array(m) > 127
        px[ink] = (*INK, 255)
        shape |= ink
        if tint is None:
            t = np.clip((y - TUBE_H - 10) / 39, 0, 1)
            tone = ramp(t, [(0, top), (0.16, mid * 0.5 + top * 0.5), (0.3, mid), (0.74, bottom), (0.75, lip), (1, lip)])
            px[mask, :3] = tone[mask]
        else:
            px[mask, :3] = tint
        px[mask, 3] = 255
    for cx in (-42, -14, 14, 42):  # tenons de la face
        m = block(cx - 9, cx + 9, TUBE_H + 18, TUBE_H + 33, 3)
        shade = block(cx - 9, cx + 9, TUBE_H + 20, TUBE_H + 35.5, 3)
        over(px, lip, shade * 0.75)
        over(px, top * 0.45 + mid * 0.55, m * 1.0)

    # Contour encre autour de tout
    mask = Image.fromarray(((px[..., 3] > 0) * 255).astype("uint8"))
    small = mask.resize((W // AA, H // AA), Image.BOX)
    grown = small.filter(ImageFilter.GaussianBlur(0.4))
    radius = OUTLINE * OUT
    disc = np.array(small) / 255
    n = math.ceil(radius)
    around = np.pad(disc, n)
    best = np.zeros_like(disc)
    for dy in range(-n, n + 1):
        for dx in range(-n, n + 1):
            k = np.clip(radius - math.hypot(dx, dy) + 0.5, 0, 1)
            if k > 0:
                best = np.maximum(best, around[n - dy : n - dy + disc.shape[0], n - dx : n - dx + disc.shape[1]] * k)
    outline = np.maximum(best, np.array(grown) / 255)
    color = np.stack(
        [np.array(Image.fromarray(np.clip(px[..., c], 0, 255).astype("uint8")).resize((W // AA, H // AA), Image.BOX)) for c in range(3)], -1
    ).astype(float)
    # Les bords sont mélangés avec l'encre, jamais avec du transparent
    alpha = disc[..., None]
    final = color + np.array(INK) * (1 - alpha)
    rgba = np.dstack([np.clip(final, 0, 255), outline * 255]).astype("uint8")
    Image.fromarray(rgba).save(out / "gauge_bamboo.png")
    print("gauge_bamboo", rgba.shape)


def scaled(points, k):
    return [(x * k, y * k) for x, y in points]


def blade(out):
    """Tantō couché, pointe à gauche. 230×60 px d'interface, la ligne de coupe passe au milieu"""
    k = 12
    W, H = 230, 60
    image = Image.new("RGBA", (W * k, H * k))
    draw = ImageDraw.Draw(image)

    def curve(x):  # légère cambrure
        return 30 - 4 * math.sin(math.pi * np.clip((x - 10) / 150, 0, 1))

    back = [(x, curve(x) - 12 + 13 * max(0, (44 - x) / 36) ** 1.7) for x in np.linspace(8, 150, 60)]
    edge = [(x, curve(x) + 12 - 10 * max(0, (30 - x) / 22) ** 2) for x in np.linspace(150, 8, 60)]
    steel = back + edge

    def outline(points, width=5):
        draw.line(scaled(points + points[:2], k), fill=(*INK, 255), width=width * 2 * k, joint="curve")
        for x, y in points:
            draw.ellipse(((x - width) * k, (y - width) * k, (x + width) * k, (y + width) * k), fill=(*INK, 255))

    handle = [(160, 19), (218, 19), (222, 23), (222, 37), (218, 41), (160, 41)]
    guard = [(148, 8), (160, 8), (160, 52), (148, 52)]
    for shape in (steel, handle, guard):
        outline(shape)
    draw.polygon(scaled(steel, k), fill="#E9EEF6")
    # Moitié dos plus sombre, tranchant blanc
    ridge = [(x, curve(x) - 2 + 5 * max(0, (44 - x) / 36) ** 1.7) for x in np.linspace(150, 14, 60)]
    draw.polygon(scaled(back + ridge, k), fill="#B4BBC8")
    draw.line(scaled([(x, y + 1.3) for x, y in back[12:]], k), fill="#EEF1F6", width=round(1.8 * k))
    shine = [(x, curve(x) + 8.4) for x in np.linspace(30, 147, 40)]
    draw.line(scaled(shine, k), fill="#FFFFFF", width=round(4.5 * k))
    for x in (70, 84):
        draw.polygon(scaled([(x, 17), (x + (8 if x == 70 else 3), 17), (x - 6 + (8 if x == 70 else 3), 39), (x - 6, 39)], k), fill="#FFFFFF")
    # Manche orange tressé
    draw.polygon(scaled(handle, k), fill="#F5560F")
    draw.rectangle((160 * k, 20 * k, 219 * k, 25 * k), fill="#FFC24D")
    for x in range(166, 218, 13):
        draw.polygon(scaled([(x, 24), (x + 5.5, 30), (x, 36), (x - 5.5, 30)], k), fill=(*INK, 255))
    # Garde dorée
    draw.rectangle((148 * k, 8 * k, 160 * k, 52 * k), fill="#FFB000")
    draw.rectangle((148 * k, 8 * k, 153 * k, 52 * k), fill="#FFF082")
    save(image, (W * 3, H * 3), out / "gauge_blade.png")


def leaf(out):
    """Feuille de bambou en deux tons, tige en bas au milieu, pointe en haut ; blanche, teintée par le code"""
    k = 10
    W, H = 48, 110
    image = Image.new("RGBA", (W * k, H * k))
    draw = ImageDraw.Draw(image)
    ts = np.linspace(0, 1, 60)
    width = lambda t: 12.5 * math.sin(math.pi * t**0.66) ** 1.15 + 0.2
    spine = lambda t: 22 + 4 * math.sin(math.pi * t)
    left = [(spine(t) - width(t), 103 - 96 * t) for t in ts]
    right = [(spine(t) + width(t), 103 - 96 * t) for t in ts]
    mid = [(spine(t), 103 - 96 * t) for t in ts]
    for x, y in left + right + mid:
        draw.ellipse(((x - 5) * k, (y - 5) * k, (x + 5) * k, (y + 5) * k), fill=(*INK, 255))
    draw.polygon(scaled(left + right[::-1], k), fill=(*INK, 255))
    draw.polygon(scaled(left + mid[::-1], k), fill=(255, 255, 255, 255))
    draw.polygon(scaled(right + mid[::-1], k), fill=(176, 182, 186, 255))
    draw.line(scaled(mid[3:50], k), fill=(120, 128, 134, 255), width=round(1.6 * k))
    save(image, (W * 3, H * 3), out / "gauge_leaf.png")


def cut(out):
    """Coupe du bambou vue d'un peu haut : 116×40 px d'interface"""
    k = 12
    W, H = 116, 40
    image = Image.new("RGBA", (W * k, H * k))
    draw = ImageDraw.Draw(image)
    for rx, ry, color in ((56, 18, "#0B0E1A"), (50, 13, "#FFF8EC"), (50, 13, None), (33, 7.2, "#0B0E1A"), (30, 5.6, "#8F5200")):
        if color:
            draw.ellipse(((58 - rx) * k, (20 - ry) * k, (58 + rx) * k, (20 + ry) * k), fill=color)
        else:
            draw.ellipse(((58 - rx + 5) * k, (20 - ry + 1.6) * k, (58 + rx - 5) * k, (20 + ry - 1.6) * k), outline="#FFE39A", width=2 * k)
    draw.ellipse((31 * k, 20 * k, 85 * k, 25.4 * k), fill="#4A2600")
    save(image, (W * 3, H * 3), out / "gauge_cut.png")


def slash(out):
    """Trait de coupe : fuseau blanc effilé, halo doux"""
    W, H = 1024, 128
    yy, xx = np.mgrid[0:H, 0:W]
    u = (xx + 0.5) / W
    v = (yy + 0.5 - H / 2) / (H / 2)
    thick = 0.34 * np.sin(np.pi * u**1.5) ** 1.4
    core = smooth(1.0, 0.75, np.abs(v) / np.maximum(thick, 1e-3)) * (thick > 0.004)
    halo = np.exp(-((v / np.maximum(thick * 2.1, 1e-3)) ** 2)) * 0.5 * np.sin(np.pi * u) ** 0.8
    a = np.clip(np.maximum(core, halo), 0, 1) * smooth(1, 0.9, np.abs(v))
    Image.fromarray((np.dstack([np.full((H, W, 3), 255.0), a * 255])).astype("uint8")).save(out / "gauge_slash.png")


def rays(out):
    """Rayons de l'EXCEPTIONNEL : blancs, larges au bord, qui s'effacent"""
    N = 768
    yy, xx = np.mgrid[0:N, 0:N]
    x, y = (xx + 0.5) / N * 2 - 1, (yy + 0.5) / N * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    beams = np.zeros_like(r)
    rng = np.random.default_rng(5)
    count = 14
    for i in range(count):
        c = 2 * np.pi * i / count
        wide = (0.11 if i % 2 else 0.065) + rng.uniform(-0.01, 0.01)
        reach = 0.98 if i % 2 else 0.72
        d = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi)
        beams = np.maximum(beams, smooth(wide, wide - 0.018, d) * smooth(reach, reach * 0.25, r))
    glow = np.exp(-((r / 0.3) ** 2)) * 0.9
    alpha = np.clip(beams * 0.85 + glow, 0, 1) * smooth(1, 0.92, r)
    Image.fromarray((np.dstack([np.full((N, N, 3), 255.0), alpha * 255])).astype("uint8")).save(out / "gauge_rays.png")


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for draw_image in (bamboo, blade, leaf, cut, slash, rays):
        draw_image(folder)
