"""Textures de la visée Sniper (« l'œil du chasseur », Config/SniperFocus, doc 07 §B2).

    python tools/vfx/focus_textures.py <dossier de sortie>

Numpy et Pillow seulement. Blanc et encre : le blanc se teinte dans le jeu, l'encre reste sombre.
  - focus_ring.png : viseur, quatre arcs et quatre lames fines tournées vers le centre.
  - focus_claw.png : griffe de lame effilée et son écho ; deux, face à face, serrent la proie.
  - focus_mark.png : cercle au sol sous une proie, double trait et trois chevrons.
  - focus_lines.png : lignes d'encre qui convergent vers le centre, planche 2x2 (quatre dessins qui alternent).
  - focus_slash.png : trait de lame couché, effilé aux deux bouts, poils de pinceau détachés.
  - focus_veil.png : voile sombre, transparent au centre et opaque dans les coins.
  - focus_brush.png : coup de pinceau d'encre plein, fond des textes.
  - focus_pillar.png : lueur verticale à rayons fins, bords fondus (debout, pour un Beam).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

INK = np.array([11, 14, 26], float)
WHITE = np.array([255, 255, 255], float)
SS = 3  # suréchantillonnage


def grid(w, h):
    y, x = np.mgrid[0 : h * SS, 0 : w * SS]
    return (x + 0.5) / (w * SS) * 2 - 1, (y + 0.5) / (h * SS) * 2 - 1


def soft(d, width):
    """1 à l'intérieur (d > 0), bord doux de `width`."""
    return np.clip(d / width + 0.5, 0, 1)


def down(alpha, w, h):
    image = Image.fromarray((np.clip(alpha, 0, 1) * 255).astype(np.uint8))
    return np.asarray(image.resize((w, h), Image.LANCZOS), float) / 255


def save(folder, name, white, ink, w, h):
    """`white` par-dessus `ink` (opacités 0 à 1)."""
    white, ink = down(white, w, h), down(ink, w, h)
    alpha = white + ink * (1 - white)
    share = np.where(alpha > 1e-4, white / np.maximum(alpha, 1e-4), 1)[..., None]
    rgb = WHITE * share + INK * (1 - share)
    out = np.dstack([rgb, alpha * 255]).round().astype(np.uint8)
    Image.fromarray(out, "RGBA").save(Path(folder) / f"{name}.png", optimize=True)


def outline(shape, pixels):
    image = Image.fromarray((np.clip(shape, 0, 1) * 255).astype(np.uint8))
    size = int(pixels * SS) * 2 + 1
    for _ in range(3):  # trois petits passages : coins ronds
        image = image.filter(ImageFilter.MaxFilter(max(3, size // 3 | 1)))
    image = image.filter(ImageFilter.GaussianBlur(SS * 0.8))
    return np.asarray(image, float) / 255


def ring(folder):
    n = 512
    x, y = grid(n, n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    px = 2 / n
    # Arcs entre les lames, plus épais en leur milieu
    quarter = np.abs(((a + np.pi / 4) % (np.pi / 2)) - np.pi / 4)  # 0 sur les axes, pi/4 au milieu
    half = 0.01 + 0.024 * np.sin(np.clip((quarter - 0.22) / (np.pi / 4 - 0.22), 0, 1) * np.pi / 2) ** 2
    arcs = soft(half - np.abs(r - 0.7), px) * (quarter > 0.22)
    # Lames : larges à l'extérieur, en pointe vers le centre, dos droit et tranchant courbe
    blades = np.zeros_like(x)
    for u, v in ((x, y), (y, -x), (-x, -y), (-y, x)):
        t = np.clip((u - 0.4) / (0.9 - 0.4), 0, 1)
        inside = (u > 0.4) & (u < 0.9)
        up, low = 0.014 * t**0.5, 0.05 * t**0.75 * (1 - 0.35 * t**4)
        blades = np.maximum(blades, np.minimum(soft(v + up, px), soft(low - v, px)) * inside)
    white = np.maximum(arcs, blades)
    save(folder, "focus_ring", white, outline(white, 6), n, n)


def claw(folder):
    n = 512
    x, y = grid(n, n)
    px = 2 / n
    r, a = np.hypot(x, y), np.arctan2(y, -x)  # a = 0 au milieu de la griffe, à gauche

    # Griffe : pleine au milieu, effilée aux deux pointes ; la pointe du haut file plus loin
    def blade(radius, thick, low, high):
        part = np.where(a < 0, -a / low, a / high)
        width = thick * np.clip(1 - np.clip(part, 0, 1) ** 2, 0, 1)
        shape = np.minimum(soft(radius - r, px), soft(r - (radius - width), px))
        return shape * (part < 1)

    main = blade(0.86, 0.115, np.radians(66), np.radians(50))
    # Un second trait plus court, au large : le geste d'une lame, pas un cadre
    echo = blade(0.955, 0.026, np.radians(38), np.radians(22))
    shape = np.maximum(main, echo)
    save(folder, "focus_claw", shape, np.maximum(outline(shape, 5), shape), n, n)


def mark(folder):
    n = 512
    x, y = grid(n, n)
    px = 2 / n
    r, a = np.hypot(x, y), np.arctan2(y, x)
    turn = (a / (2 * np.pi)) % 1
    thick = soft(0.022 - np.abs(r - 0.82), px)
    dashed = soft(0.009 - np.abs(r - 0.7), px) * (((turn * 24) % 1) < 0.55)
    white = np.maximum(thick, dashed)
    for k in range(3):
        angle = k * 2 * np.pi / 3 + np.pi / 2
        u, v = x * np.cos(angle) + y * np.sin(angle), -x * np.sin(angle) + y * np.cos(angle)
        # Chevron plein, pointe vers le centre
        chevron = np.minimum(soft(0.95 - u, px), soft((u - 0.64) * 0.3 - np.abs(v), px))
        gap = soft((u - 0.6) * 0.3 + 0.035 - np.abs(v), px)
        white = np.maximum(white * (1 - gap), chevron)
    glow = 0.5 * np.exp(-(((r - 0.8) / 0.11) ** 2)) + 0.22 * np.clip(1 - r / 0.8, 0, 1) ** 0.5 * (r < 0.8)
    edge = np.clip((0.99 - r) / 0.06, 0, 1)
    save(folder, "focus_mark", np.maximum(white, glow * edge), np.zeros_like(x), n, n)


def lines(folder):
    n = 512
    sheet = Image.new("RGBA", (n * 2, n * 2))
    x, y = grid(n, n)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    for cell in range(4):
        rng = np.random.default_rng(40 + cell)
        alpha = np.zeros_like(x)
        angle = 0.0
        while angle < 2 * np.pi:
            strong = rng.random() < 0.3
            width = rng.uniform(0.012, 0.03) if strong else rng.uniform(0.003, 0.011)
            start = rng.uniform(0.7, 0.86) if strong else rng.uniform(0.78, 1.05)
            d = np.abs((a - angle + np.pi) % (2 * np.pi) - np.pi)
            # Coin : nul à sa pointe (côté centre), large au bord
            grow = np.clip((r - start) / (1.42 - start), 0, 1)
            alpha = np.maximum(alpha, soft(width * grow**0.8 * 1.6 - d, 0.004) * (grow > 0))
            angle += rng.uniform(0.02, 0.075)
        small = down(alpha, n, n)
        out = np.dstack([np.full((n, n, 3), INK), small * 255]).round().astype(np.uint8)
        sheet.paste(Image.fromarray(out, "RGBA"), ((cell % 2) * n, (cell // 2) * n))
    sheet.save(Path(folder) / "focus_lines.png", optimize=True)


def bristles(h, rng, count):
    """Longueur perdue par chaque poil, lissée, sur la hauteur du trait."""
    knots = rng.random(count)
    return np.interp(np.linspace(0, count - 1, h), np.arange(count), knots)


def slash(folder):
    w, h = 1024, 256
    x, y = grid(w, h)
    rng = np.random.default_rng(7)
    bend = 0.1 * (x**2 - 0.4)
    v = y - bend
    body = 0.3 * np.clip(1 - x**2, 0, 1) ** 1.4
    white = soft(body - np.abs(v), 0.012) * (body > 0.002)
    for _ in range(9):  # poils détachés
        c, off = rng.uniform(-0.75, 0.6), rng.uniform(-0.5, 0.5)
        length, thick = rng.uniform(0.12, 0.34), rng.uniform(0.012, 0.035)
        t = np.clip(1 - ((x - c) / length) ** 2, 0, 1) ** 1.3
        white = np.maximum(white, soft(thick * t - np.abs(v - off * (0.5 + 0.5 * t)), 0.012) * (t > 0))
    glow = 0.35 * np.exp(-((v / 0.34) ** 2)) * np.clip(1 - np.abs(x) / 0.95, 0, 1)
    save(folder, "focus_slash", np.maximum(white, glow), np.zeros_like(x), w, h)


def brush(folder):
    w, h = 1024, 256
    x, y = grid(w, h)
    rng = np.random.default_rng(21)
    rows = h * SS
    left = -0.93 + 0.12 * bristles(rows, rng, 34) + 0.05 * bristles(rows, rng, 90)
    right = 0.93 - 0.3 * bristles(rows, rng, 30) ** 1.5 - 0.06 * bristles(rows, rng, 90)
    cols = w * SS
    top = -0.74 + 0.07 * bristles(cols, rng, 26)
    bottom = 0.74 - 0.07 * bristles(cols, rng, 26)
    shape = soft(x - left[:, None], 0.006) * soft(right[:, None] - x, 0.006)
    shape *= soft(y - top[None, :], 0.02) * soft(bottom[None, :] - y, 0.02)
    # Encre qui manque vers la fin du trait
    dry = bristles(rows, rng, 60)[:, None]
    shape *= 1 - np.clip((x - 0.3) / 0.6, 0, 1) * (dry > 0.72) * 0.9
    ink = down(shape, w, h)
    out = np.dstack([np.full((h, w, 3), 255.0), ink * 255]).round().astype(np.uint8)  # blanc : teinté encre ou rareté
    Image.fromarray(out, "RGBA").save(Path(folder) / "focus_brush.png", optimize=True)


def veil(folder):
    n = 256
    x, y = grid(n, n)
    # Carré très arrondi : le voile suit l'écran sans dessiner de bandes droites
    r = (np.abs(x) ** 2.6 + np.abs(y) ** 2.6) ** (1 / 2.6)
    t = np.clip((r - 0.5) / 0.75, 0, 1)
    save(folder, "focus_veil", np.zeros_like(x), t * t * (3 - 2 * t), n, n)


def pillar(folder):
    n = 256
    x, _ = grid(n, n)
    # Debout : un Beam étire l'image dans sa hauteur. Lueur aux bords fondus et quelques rayons fins ; le haut
    # s'efface par la transparence du Beam
    glow = 0.5 * np.exp(-((x / 0.36) ** 2))
    for at, wide, power in ((-0.46, 0.035, 0.35), (-0.2, 0.07, 0.4), (0.06, 0.03, 0.5), (0.27, 0.09, 0.35), (0.53, 0.03, 0.3)):
        glow += power * np.exp(-(((x - at) / wide) ** 2))
    glow *= np.clip((1 - np.abs(x)) / 0.4, 0, 1) ** 1.5
    save(folder, "focus_pillar", glow, np.zeros_like(x), n, n)


if __name__ == "__main__":
    target = Path(sys.argv[1])
    target.mkdir(parents=True, exist_ok=True)
    for draw in (ring, claw, mark, lines, slash, brush, veil, pillar):
        draw(target)
        print(draw.__name__)
