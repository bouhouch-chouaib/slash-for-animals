"""Icônes de la plateforme (doc 04 §5) : étoile à quatre branches au sommet de la jauge, et silhouettes
blanches des deux modes (teintées par le code selon la ligne choisie).
Usage : python tools/ui/launch_icons.py <dossier de sortie>  ->  gauge_star, mode_throw, mode_sniper (.png)"""

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 256
SCALE = 4  # dessin en grand puis réduit : bords lisses
INK = (11, 14, 26, 255)
WHITE = (255, 255, 255, 255)
C = SIZE / 2


def mask(draw_shape):
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    draw_shape(ImageDraw.Draw(image))
    return image


def up(points):
    return [(x * SCALE, y * SCALE) for x, y in points]


def ring(draw, radius, width):
    r = radius * SCALE
    c = C * SCALE
    draw.ellipse((c - r, c - r, c + r, c + r), outline=255, width=int(width * SCALE))


def turned(points, degrees):
    a = math.radians(degrees)
    return [
        (C + (x - C) * math.cos(a) - (y - C) * math.sin(a), C + (x - C) * math.sin(a) + (y - C) * math.cos(a))
        for x, y in points
    ]


def star(draw):
    """Branches creusées : chaque côté est un arc d'astroïde"""
    draw.polygon(star_points(), fill=255)


def star_outline(draw):
    """Contour d'épaisseur constante, pointes comprises"""
    star(draw)
    r = 13 * SCALE
    for x, y in star_points():
        draw.ellipse((x - r, y - r, x + r, y + r), fill=255)


def star_points():
    reach, points = 112, []
    for i in range(1440):
        t = math.radians(i / 4)
        x, y = math.cos(t), math.sin(t)
        points.append((C + reach * math.copysign(abs(x) ** 3.2, x), C + reach * math.copysign(abs(y) ** 3.2, y)))
    return up(points)


def throw(draw):
    """Lame en vol : couteau en diagonale, deux traits de vitesse derrière"""
    blade = [(128, 10), (158, 52), (158, 142), (98, 142), (98, 52)]
    guard = [(80, 148), (176, 148), (176, 170), (80, 170)]
    handle = [(110, 176), (146, 176), (146, 240), (110, 240)]
    for shape in (blade, guard, handle):
        draw.polygon(up(turned(shape, 45)), fill=255)
    for a, b in (((22, 92), (92, 22)), ((22, 142), (58, 106))):
        draw.line(up([a, b]), fill=255, width=16 * SCALE)
        for x, y in up([a, b]):
            r = 8 * SCALE
            draw.ellipse((x - r, y - r, x + r, y + r), fill=255)


def sniper(draw):
    """Réticule : anneau, quatre repères, point central"""
    ring(draw, 88, 20)
    for angle in (0, 90, 180, 270):
        draw.polygon(up(turned([(C - 10, 8), (C + 10, 8), (C + 10, 78), (C - 10, 78)], angle)), fill=255)
    r = 17
    draw.ellipse([v * SCALE for v in (C - r, C - r, C + r, C + r)], fill=255)


def save(out, name, *layers):
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (255, 255, 255, 0))
    for shape, color in layers:
        layer = Image.new("RGBA", image.size, color)
        layer.putalpha(mask(shape))
        image = Image.alpha_composite(image, layer)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(out / f"{name}.png")


def main(out):
    out.mkdir(parents=True, exist_ok=True)
    save(out, "gauge_star", (star_outline, INK), (star, WHITE))
    save(out, "mode_throw", (throw, WHITE))
    save(out, "mode_sniper", (sniper, WHITE))


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "."))
