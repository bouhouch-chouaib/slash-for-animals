"""Images de l'Impératrice de Diamant et de la mutation Diamant (doc 03 §2, doc 07 §C1).

    python tools/diamond/paint.py <dossier de sortie> [nom…]

Modèle (tools/diamond/empress.py) : petal, cloth, hair, gem, face_open, face_closed, skin
Jeu (Config/Diamond, Config/MutationGlow) :
  - facets  : facettes de diamant, carrelables, qui coulent sur les animaux mutés
  - sigil   : un brillant vu de dessus, tracés de lumière (porte du ciel, cercle du choix)
  - frost   : givre qui s'étend au sol, en aiguilles
  - glint   : éclat en croix, irisé
  - shaft   : rai de lumière froide, debout (source en haut)
  - halo    : lueur ronde, bords irisés
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
from scipy.spatial import Delaunay

WHITE, ICE, SKY, PERI, DEEP = "#FFFFFF", "#DDF4FF", "#A4DBFF", "#8C9FF2", "#4450B8"
PINK, MINT, LILAC = "#FFCDF1", "#C4FFF0", "#D6C8FF"


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def ramp(stops, t):
    t = np.clip(t, 0, 1)
    xs = [p for p, _ in stops]
    cols = np.array([rgb(c) for _, c in stops])
    return np.stack([np.interp(t, xs, cols[:, k]) for k in range(3)], -1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(folder, name, color, alpha=None):
    color = np.clip(color, 0, 1)
    if alpha is None:
        image = Image.fromarray((color * 255 + 0.5).astype(np.uint8), "RGB")
    else:
        out = np.concatenate([color, np.clip(alpha, 0, 1)[..., None]], -1)
        image = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
    image.save(Path(folder) / f"diamond_{name}.png", optimize=True)


def grid(n):
    c = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(c, -c)
    return x, y, np.hypot(x, y), np.arctan2(y, x)


def facets(points, w, h, shade, line=1.5, ss=2, seed=1):
    """Triangles de Delaunay ; shade(cx, cy, rng) -> couleur ; arêtes claires. Rend (couleur, arêtes)."""
    rng = np.random.default_rng(seed)
    W, H = w * ss, h * ss
    image = Image.new("RGB", (W, H))
    edges = Image.new("L", (W, H), 0)
    d, e = ImageDraw.Draw(image), ImageDraw.Draw(edges)
    tri = Delaunay(points)
    for ids in tri.simplices:
        p = points[ids]
        c = shade(p[:, 0].mean(), p[:, 1].mean(), rng)
        poly = [(x * W, y * H) for x, y in p]
        d.polygon(poly, fill=tuple(int(np.clip(v, 0, 1) * 255) for v in c))
        e.line(poly + [poly[0]], fill=255, width=max(1, int(line * ss)))
    image = np.asarray(image.resize((w, h), Image.LANCZOS)) / 255
    edges = np.asarray(edges.resize((w, h), Image.LANCZOS)) / 255
    return image, edges


TONES = [WHITE, WHITE, ICE, ICE, SKY, SKY, PERI, LILAC, PINK, MINT]


def tone(rng, base=None, force=0.6):
    pick = rgb(TONES[rng.integers(len(TONES))])
    if base is None:
        return pick
    return base * (1 - force) + pick * force


def jitter(nx, ny, rng, amount=0.36, pad=1):
    pts = []
    for j in range(-pad, ny + pad + 1):
        for i in range(-pad, nx + pad + 1):
            off = 0.5 if j % 2 else 0
            pts.append(((i + off + rng.uniform(-amount, amount)) / nx, (j + rng.uniform(-amount, amount)) / ny))
    return np.array(pts)


# --- Modèle -------------------------------------------------------------------------------------


def petal(folder):
    """Pétale de la robe : v = 0 (haut de l'image) à la taille. Longues facettes, nervure, liseré blanc."""
    w, h = 256, 512
    rng = np.random.default_rng(5)
    rows = 9
    pts = []
    for j in range(rows + 1):
        y = j / rows
        for x in (0.0, 0.26, 0.5, 0.74, 1.0):
            inner = x in (0.26, 0.74)
            pts.append((x + (rng.uniform(-0.05, 0.05) if inner else 0), np.clip(y + (0.5 / rows if inner else 0), 0, 1)))
    stops = [(0, "#FFFFFF"), (0.3, "#EAF7FF"), (0.62, "#B5DDFF"), (0.86, "#93A6F5"), (1, "#C9B2FF")]

    def shade(cx, cy, r):
        base = ramp(stops, np.array(cy))
        side = 1.05 if cx < 0.5 else 0.9
        return tone(r, base * side, 0.24)

    color, edge = facets(np.array(pts), w, h, shade, 1.2, seed=8)
    color = color + edge[..., None] * 0.22
    u = np.abs(np.linspace(0, 1, w) * 2 - 1)[None, :, None]
    color = color * (1 - smooth(0.86, 0.96, u)) + smooth(0.86, 0.96, u)
    save(folder, "petal", color)


def cloth(folder):
    """Corsage et manches : soie glacée, losanges fins, un galon d'argent en bas."""
    w = h = 256
    v, u = np.mgrid[0:h, 0:w] / h
    k = 8
    a = np.abs(((u + v * 0.5) * k) % 1 - 0.5) * 2
    b = np.abs(((u - v * 0.5) * k) % 1 - 0.5) * 2
    quilt = np.minimum(a, b)
    color = ramp([(0, "#B9D8F6"), (0.12, "#E3F3FF"), (1, "#FFFFFF")], quilt)
    color *= ramp([(0, "#FFFFFF"), (0.6, "#EAF2FF"), (1, "#B7C6F7")], v)
    save(folder, "cloth", color)


def hair(folder):
    """Mèches : du blanc bleuté à la racine (haut) au lilas des pointes, fils clairs et foncés."""
    w, h = 256, 512
    rng = np.random.default_rng(3)
    v, u = np.mgrid[0:h, 0:w].astype(float)
    v, u = v / h, u / w
    color = ramp([(0, "#EDF8FF"), (0.35, "#C2E4FF"), (0.7, "#97B4F7"), (1, "#D9B8FF")], v)
    thread = gaussian_filter(rng.standard_normal((1, w)), (0, 2.2))
    thread = np.repeat(thread / np.abs(thread).max(), h, 0)
    color = color * (1 + 0.16 * thread[..., None])
    shine = np.exp(-(((v - 0.16 - 0.03 * np.sin(u * 19)) / 0.045) ** 2))
    color = color + shine[..., None] * 0.35
    side = np.abs(u * 2 - 1)
    color *= (1 - 0.22 * smooth(0.75, 1, side))[..., None]
    save(folder, "hair", color)


def gem(folder):
    """Facettes franches : une pierre taillée garde son éclat même sans reflets (qualité graphique basse)."""
    rng = np.random.default_rng(11)
    pts = jitter(5, 5, rng, 0.3)
    dark = ["#7C8FEE", "#8FC4FF", "#B9A4FF"]

    def shade(cx, cy, r):
        if r.random() < 0.2:
            return rgb(dark[r.integers(3)])
        return tone(r, rgb(ICE), 0.75)

    color, edge = facets(pts, 256, 256, shade, 1.6, seed=4)
    save(folder, "gem", color + edge[..., None] * 0.4)


def skin(folder):
    save(folder, "skin", np.ones((16, 16, 3)) * rgb("#F8EBF3"))


def face(folder, name, is_open):
    """Visage vu de face ; image carrée : largeur et hauteur de la tête. Regard de glace, maquillage irisé."""
    n, ss = 1024, 2
    N = n * ss
    base = Image.new("RGB", (N, N), "#F8EBF3")
    # Ombre sous la frange et au bord du visage, joues à peine rosées
    soft = Image.new("RGB", (N, N), "#F8EBF3")
    s = ImageDraw.Draw(soft)
    s.rectangle((0, 0, N, int(N * 0.36)), fill="#D3CDEA")
    for cx in (0.29, 0.71):
        s.ellipse([(cx - 0.065) * N, 0.665 * N, (cx + 0.065) * N, 0.715 * N], fill="#F9CFE0")
    base = soft.filter(ImageFilter.GaussianBlur(N * 0.022))
    d = ImageDraw.Draw(base, "RGBA")

    def pt(x, y, side, cx):
        return ((cx + side * x) * N, y * N)

    def curve(points, count=40):
        """Courbe lisse (Catmull-Rom) passant par les points."""
        p = np.array([points[0], *points, points[-1]], float)
        out = []
        for i in range(1, len(p) - 2):
            for t in np.linspace(0, 1, count, endpoint=False):
                a, b, c, e = p[i - 1], p[i], p[i + 1], p[i + 2]
                out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t**2 + (3 * b - a - 3 * c + e) * t**3)))
        out.append(tuple(p[-2]))
        return out

    INK = "#2C2F6B"
    for side in (-1, 1):
        cx = 0.5 + side * 0.165  # milieu de l'œil ; x vers l'extérieur
        if is_open:
            top = curve([(-0.088, 0.575), (-0.05, 0.508), (0.012, 0.487), (0.066, 0.512), (0.1, 0.548)])
            low = curve([(0.1, 0.548), (0.07, 0.612), (0.015, 0.634), (-0.045, 0.62), (-0.088, 0.575)])
            # fard irisé
            d.polygon([pt(x, y - 0.022, side, cx) for x, y in top] + [pt(0.135, 0.5, side, cx), pt(0.1, 0.55, side, cx)], fill="#C3B4F5")
            shape = [pt(x, y, side, cx) for x, y in top + low]
            mask = Image.new("L", (N, N), 0)
            ImageDraw.Draw(mask).polygon(shape, fill=255)
            eye = Image.new("RGB", (N, N), "#FFFFFF")
            e = ImageDraw.Draw(eye)
            ix, iy, rx, ry = cx + side * 0.004, 0.565, 0.056, 0.076
            for k in range(60):  # iris : indigo en haut, cyan lumineux en bas
                f = 1 - k / 60
                col = ramp([(0, "#E9FFFF"), (0.45, "#63D8FF"), (0.8, "#4C7BF2"), (1, "#2A2F92")], np.array(f))
                oy = 0.020 * (1 - f)
                e.ellipse([(ix - rx * f) * N, (iy + oy - ry * f) * N, (ix + rx * f) * N, (iy + oy + ry * f) * N], fill=tuple(int(c * 255) for c in col))
            # pupille en losange : la marque de l'Impératrice
            e.polygon([(ix * N, (iy - 0.034) * N), ((ix + 0.017) * N, (iy + 0.004) * N), (ix * N, (iy + 0.042) * N), ((ix - 0.017) * N, (iy + 0.004) * N)], fill="#1D1F66")
            e.ellipse([(ix - 0.036) * N, (iy - 0.052) * N, (ix - 0.008) * N, (iy - 0.018) * N], fill="#FFFFFF")
            e.ellipse([(ix + 0.016) * N, (iy + 0.022) * N, (ix + 0.032) * N, (iy + 0.042) * N], fill="#FFFFFF")
            # ombre de la paupière
            shade = Image.new("L", (N, N), 0)
            ImageDraw.Draw(shade).line([pt(x, y + 0.006, side, cx) for x, y in top], fill=150, width=int(0.03 * N))
            shade = shade.filter(ImageFilter.GaussianBlur(0.008 * N))
            eye = Image.composite(Image.new("RGB", (N, N), "#8C92D8"), eye, shade)
            base.paste(eye, (0, 0), mask)
            d = ImageDraw.Draw(base, "RGBA")
            lash = top
        else:
            lash = curve([(-0.088, 0.585), (-0.045, 0.612), (0.015, 0.622), (0.066, 0.606), (0.1, 0.572)])
            d.polygon([pt(x, y, side, cx) for x, y in curve([(-0.085, 0.575), (-0.03, 0.535), (0.04, 0.53), (0.12, 0.55)])] + [pt(x, y, side, cx) for x, y in reversed(lash)], fill="#D5C9F7")
        # cil : épais au milieu, effilé
        count = len(lash)
        for i, (x, y) in enumerate(lash):
            f = i / count
            r = (0.004 + 0.0085 * math.sin(math.pi * min(f * 0.75 + 0.12, 1))) * N
            px, py = pt(x, y, side, cx)
            d.ellipse([px - r, py - r, px + r, py + r], fill=INK)
        ends = [(0.1, 0.548, 0.137, 0.512), (0.085, 0.53, 0.118, 0.49)] if is_open else [(0.1, 0.572, 0.137, 0.565), (0.085, 0.588, 0.122, 0.595), (0.06, 0.606, 0.09, 0.625)]
        for x0, y0, x1, y1 in ends:
            d.polygon([pt(x0 - 0.012, y0 - 0.004, side, cx), pt(x1, y1, side, cx), pt(x0 - 0.004, y0 + 0.01, side, cx)], fill=INK)
        # sourcil fin, clair
        brow = curve([(-0.075, 0.447), (-0.01, 0.418), (0.06, 0.412), (0.115, 0.434)])
        for i, (x, y) in enumerate(brow):
            r = 0.0062 * math.sin(math.pi * (0.2 + 0.75 * i / len(brow))) * N
            px, py = pt(x, y, side, cx)
            d.ellipse([px - r, py - r, px + r, py + r], fill="#7F8FD6")
        # trois éclats sous l'œil
        for k, (x, y, r) in enumerate([(0.085, 0.668, 0.011), (0.052, 0.684, 0.008), (0.112, 0.64, 0.008)]):
            px, py = pt(x, y, side, cx)
            R = r * N
            d.polygon([(px, py - R * 1.5), (px + R, py), (px, py + R * 1.5), (px - R, py)], fill="#FFFFFF", outline="#8FC9FF")
    # nez, bouche
    d.polygon([(0.497 * N, 0.70 * N), (0.512 * N, 0.712 * N), (0.497 * N, 0.716 * N)], fill="#DDB9CF")
    lip = curve([(0.452, 0.792), (0.482, 0.786), (0.5, 0.790), (0.518, 0.786), (0.548, 0.792)])
    under = curve([(0.548, 0.792), (0.5, 0.812), (0.452, 0.792)])
    d.polygon([(x * N, y * N) for x, y in lip + under], fill="#C98BB6")
    d.line([(x * N, y * N) for x, y in curve([(0.446, 0.791), (0.5, 0.798), (0.554, 0.791)])], fill="#7C4E86", width=int(0.0045 * N))
    base.resize((n, n), Image.LANCZOS).save(Path(folder) / f"diamond_{name}.png", optimize=True)


# --- Jeu ----------------------------------------------------------------------------------------


def facets_tile(folder):
    """Carrelable : les points sont répétés tout autour de la case."""
    n, cells = 512, 7
    rng = np.random.default_rng(21)
    own = []
    for j in range(cells):
        for i in range(cells):
            own.append(((i + 0.5 * (j % 2) + rng.uniform(-0.34, 0.34)) / cells, (j + rng.uniform(-0.34, 0.34)) / cells))
    own = np.array(own) % 1
    pts = np.concatenate([own + (dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)])
    keep = (pts > -0.4).all(1) & (pts < 1.4).all(1)
    pts = pts[keep]
    names = [WHITE] * 5 + [ICE] * 6 + ["#C6E9FF"] * 3 + [SKY, "#8FC8FF", PERI, LILAC, PINK, MINT]

    def shade(cx, cy, r):
        # la même couleur pour une facette et ses copies
        key = int(round((cx % 1) * 997)) * 1009 + int(round((cy % 1) * 997))
        return rgb(names[np.random.default_rng(key).integers(len(names))])

    color, edge = facets(pts, n, n, shade, 1.5, ss=3)
    glow = gaussian_filter(np.tile(edge, (3, 3)), 3)[n : 2 * n, n : 2 * n]
    save(folder, "facets", color + (edge * 0.5 + glow * 0.25)[..., None])


def sigil(folder):
    """Un brillant rond vu de dessus : table, étoile, couronne ; deux cercles et des aiguilles."""
    n, ss = 1024, 3
    N = n * ss
    mid = N / 2
    fine, wide, fill = (Image.new("L", (N, N), 0) for _ in range(3))
    f, w, g = (ImageDraw.Draw(i) for i in (fine, wide, fill))

    def at(deg, r):
        a = math.radians(deg)
        return mid + math.cos(a) * r * mid, mid + math.sin(a) * r * mid

    def line(a, b, width=7, layer=None):
        (layer or f).line([a, b], fill=255, width=width)

    def ring(r, width, layer=None):
        (layer or f).ellipse([mid - r * mid, mid - r * mid, mid + r * mid, mid + r * mid], outline=255, width=width)

    T, S, C, G = 0.27, 0.37, 0.49, 0.6
    table = [at(22.5 + 45 * k, T) for k in range(8)]
    star = [at(45 * k, S) for k in range(8)]
    kite = [at(22.5 + 45 * k, C) for k in range(8)]
    girdle = [at(11.25 * k, G) for k in range(32)]
    for k in range(8):
        line(table[k], table[(k + 1) % 8], 9)
        line(table[k - 1], star[k])
        line(star[k], table[k])
        line(star[k], kite[k])
        line(star[k], kite[k - 1])
        line(table[k], kite[k], 5)
        g.polygon([table[k - 1], star[k], table[k]], fill=90)
        g.polygon([star[k], kite[k], girdle[(4 * k) % 32], kite[k - 1]], fill=45)
        base = 4 * k + 2
        for off in (-1, 0, 1):
            line(kite[k], girdle[(base + off) % 32], 6)
        line(star[k], girdle[(4 * k) % 32], 6)
        line(kite[k], girdle[(4 * k) % 32], 6)
        line(kite[k], girdle[(4 * k + 4) % 32], 6)
        g.polygon([kite[k], girdle[(base - 1) % 32], girdle[base % 32]], fill=110)
        g.polygon(table, fill=18)
    ring(G, 11)
    ring(0.655, 4)
    ring(0.86, 7)
    ring(0.885, 3)
    for k in range(64):
        big = k % 8 == 0
        a = k * 360 / 64
        if big:
            tip, b0, b1 = at(a, 0.985), at(a - 2.2, 0.80), at(a + 2.2, 0.80)
            w.polygon([tip, b0, at(a, 0.69), b1], fill=255)
        elif k % 2 == 0:
            line(at(a, 0.80), at(a, 0.86), 5)
        else:
            line(at(a, 0.83), at(a, 0.86), 4)
    for k in range(16):
        a = 11.25 + k * 22.5
        p = at(a, 0.757)
        r = 0.017 * mid * (1.5 if k % 2 else 1)
        w.polygon([(p[0], p[1] - r * 1.4), (p[0] + r, p[1]), (p[0], p[1] + r * 1.4), (p[0] - r, p[1])], fill=255)
    fine, wide, fill = (np.asarray(i.resize((n, n), Image.LANCZOS)) / 255 for i in (fine, wide, fill))
    lines = np.maximum(fine, wide)
    glow = gaussian_filter(lines, 5) * 1.1 + gaussian_filter(lines, 18) * 0.9
    _, _, r, a = grid(n)
    alpha = np.clip(lines + glow * 0.55 + fill * 0.75, 0, 1) * smooth(1, 0.97, r)
    hue = 0.5 + 0.5 * np.sin(a * 3 + r * 7)
    tint = ramp([(0, "#8FE4FF"), (0.5, "#A9B4FF"), (1, "#FFC1F2")], hue)
    white = np.clip(lines * 0.95 + fill * 0.3, 0, 1)[..., None]
    save(folder, "sigil", tint * (1 - white) + white, alpha)


def frost(folder):
    """Givre : de grandes aiguilles qui se ramifient à 60°, du centre vers le bord."""
    n, ss = 1024, 2
    N = n * ss
    rng = np.random.default_rng(14)
    image = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(image)
    mid = N / 2

    def needle(x, y, ang, long, depth):
        x2, y2 = x + math.cos(ang) * long, y + math.sin(ang) * long
        wide = long * (0.035 if depth else 0.022)
        nx, ny = -math.sin(ang) * wide, math.cos(ang) * wide
        mx, my = x + math.cos(ang) * long * 0.3, y + math.sin(ang) * long * 0.3
        d.polygon([(x, y), (mx + nx, my + ny), (x2, y2), (mx - nx, my - ny)], fill=min(255, 170 + 40 * (2 - depth)))
        if depth < 3:
            count = 8 if depth == 0 else 5
            for k in range(1, count):
                s = k / count
                for side in (-1, 1):
                    needle(x + (x2 - x) * s, y + (y2 - y) * s, ang + side * math.pi / 3, long * (1 - s) * rng.uniform(0.3, 0.52), depth + 1)

    for k in range(13):
        needle(mid, mid, k / 13 * math.tau + rng.uniform(-0.12, 0.12), mid * rng.uniform(0.74, 0.97), 0)
    needles = np.asarray(image.resize((n, n), Image.LANCZOS)) / 255
    _, _, r, _ = grid(n)
    noise = gaussian_filter(rng.standard_normal((n, n)), 22)
    noise /= np.abs(noise).max()
    veil = smooth(0.92, 0.1, r + noise * 0.3)
    alpha = np.clip(needles * 0.95 + veil * 0.75 + gaussian_filter(needles, 6) * 0.3, 0, 1) * smooth(0.99, 0.93, r)
    color = ramp([(0, "#9FD4FF"), (0.5, "#DDF4FF"), (1, "#FFFFFF")], needles * 0.8 + veil * 0.45)
    save(folder, "frost", color, alpha)


def glint(folder):
    n = 512
    x, y, r, _ = grid(n)
    out = np.zeros((n, n, 3))
    # les trois couleurs n'ont pas la même longueur : les pointes s'irisent
    for c, reach in enumerate((0.78, 0.88, 0.98)):
        light = np.zeros((n, n))
        for ang, long, wide in ((0, 1, 0.02), (90, 1, 0.02), (45, 0.42, 0.016), (-45, 0.42, 0.016)):
            a = math.radians(ang)
            u, v = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
            t = np.clip(1 - np.abs(u) / (long * reach), 0, 1)
            light += np.exp(-((v / (wide * t + 1e-4)) ** 2)) * t**0.8
        out[..., c] = light + np.exp(-((r / 0.11) ** 2)) * 1.3 + 0.35 * np.exp(-((r / 0.3) ** 2))
    alpha = np.clip(out.max(-1), 0, 1) * smooth(1, 0.9, r)
    save(folder, "glint", np.clip(out / np.maximum(out.max(-1, keepdims=True), 1e-4), 0, 1) * 0.6 + 0.4, alpha)


def shaft(folder):
    w, h = 256, 1024
    v, u = np.mgrid[0:h, 0:w].astype(float)
    v, u = v / h, u / w * 2 - 1
    rng = np.random.default_rng(6)
    threads = gaussian_filter(rng.standard_normal((1, w)), (0, 4))
    threads = 0.5 + 0.5 * np.repeat(threads / np.abs(threads).max(), h, 0)
    body = np.exp(-((u / 0.42) ** 2)) * (0.45 + 0.55 * threads) * smooth(1, 0.75, np.abs(u))
    alpha = body * smooth(1.0, 0.45, v) * smooth(0, 0.03, v)
    save(folder, "shaft", ramp([(0, "#8FCBFF"), (0.5, "#DDF4FF"), (1, "#FFFFFF")], body * 1.2), alpha)


def halo(folder):
    n = 512
    _, _, r, a = grid(n)
    core = np.exp(-((r / 0.3) ** 2)) + 0.45 * np.exp(-((r / 0.6) ** 2))
    rim = np.exp(-(((r - 0.74) / 0.05) ** 2)) * 0.5
    tint = ramp([(0, "#FFC1F2"), (0.35, "#A9B4FF"), (0.65, "#8FE4FF"), (1, "#C4FFF0")], smooth(0.64, 0.84, r))
    k = np.clip(core, 0, 1)[..., None]
    save(folder, "halo", tint * (1 - k) + k, np.clip(core + rim, 0, 1) * smooth(0.99, 0.8, r))


ALL = {
    "petal": petal,
    "cloth": cloth,
    "hair": hair,
    "gem": gem,
    "skin": skin,
    "face_open": lambda f: face(f, "face_open", True),
    "face_closed": lambda f: face(f, "face_closed", False),
    "facets": facets_tile,
    "sigil": sigil,
    "frost": frost,
    "glint": glint,
    "shaft": shaft,
    "halo": halo,
}

if __name__ == "__main__":
    Path(sys.argv[1]).mkdir(parents=True, exist_ok=True)
    for key in sys.argv[2:] or ALL:
        ALL[key](sys.argv[1])
