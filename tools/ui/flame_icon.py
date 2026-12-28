"""Flamme du jour (doc 04 §4.12) : trois langues de feu l'une dans l'autre, couleurs franches, contour encre, comme les
autres icônes du HUD. Usage : python tools/ui/flame_icon.py <dossier de sortie>  ->  flame.png"""

import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 512
SCALE = 4  # dessin en grand puis réduit : bords lisses
INK = (11, 14, 26, 255)
OUTLINE = 17

# Contours : points de passage d'une courbe fermée ; « ! » marque une pointe (tangente cassée)
OUTER = [
    (256, 486), (150, 462), (92, 384), (88, 296), (118, 214), ("!", 134, 150), (176, 196), (196, 190), (206, 118),
    ("!", 252, 26), (322, 98), (344, 178), (362, 196), ("!", 392, 148), (424, 236), (428, 326), (396, 416), (344, 466),
]
MIDDLE = [
    (258, 470), (178, 444), (142, 376), (158, 300), ("!", 176, 256), (204, 288), (222, 256), ("!", 256, 142), (306, 214),
    (322, 276), ("!", 350, 250), (372, 318), (366, 396), (326, 450),
]
INNER = [(258, 462), (208, 436), (194, 386), (218, 330), ("!", 262, 256), (300, 326), (322, 388), (304, 440)]


def parse(points):
    return [(p[1:], True) if p[0] == "!" else (p, False) for p in points]


def curve(points, dx=0, dy=0, steps=28):
    """Catmull-Rom fermée ; une pointe annule sa tangente"""
    pts = parse(points)
    n, out = len(pts), []
    for i in range(n):
        (p0, _), (p1, c1), (p2, c2), (p3, _) = (pts[(i + k) % n] for k in (-1, 0, 1, 2))
        m1 = (0, 0) if c1 else ((p2[0] - p0[0]) * 0.45, (p2[1] - p0[1]) * 0.45)
        m2 = (0, 0) if c2 else ((p3[0] - p1[0]) * 0.45, (p3[1] - p1[1]) * 0.45)
        for k in range(steps):
            t = k / steps
            h = (2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2)
            out.append(tuple(
                (h[0] * p1[a] + h[1] * m1[a] + h[2] * p2[a] + h[3] * m2[a] + (dx, dy)[a]) * SCALE for a in (0, 1)
            ))
    return out


def mask(points, dx=0, dy=0):
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    ImageDraw.Draw(image).polygon(curve(points, dx, dy), fill=255)
    return image


def paint(image, shape, color):
    image.paste(Image.new("RGBA", image.size, color), (0, 0), shape)


def tongue(image, points, base, light, shade):
    shape = mask(points)
    paint(image, shape, base)
    paint(image, ImageChops.subtract(shape, mask(points, 13, 5)), light)
    paint(image, ImageChops.subtract(shape, mask(points, -15, -7)), shade)


def main(out):
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))
    grow = SCALE * OUTLINE
    outline = mask(OUTER).filter(ImageFilter.GaussianBlur(grow / 2)).point(lambda v: 255 if v > 6 else 0)
    paint(image, outline, INK)
    tongue(image, OUTER, (255, 72, 30, 255), (255, 128, 62, 255), (214, 34, 34, 255))
    tongue(image, MIDDLE, (255, 158, 26, 255), (255, 196, 70, 255), (255, 122, 20, 255))
    tongue(image, INNER, (255, 232, 104, 255), (255, 250, 204, 255), (255, 206, 52, 255))
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    box = image.getbbox()
    side = max(box[2] - box[0], box[3] - box[1]) + 8
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(image.crop(box), ((side - box[2] + box[0]) // 2, (side - box[3] + box[1]) // 2))
    out.mkdir(parents=True, exist_ok=True)
    square.resize((SIZE, SIZE), Image.LANCZOS).save(out / "flame.png")
    print("flame.png")


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "."))
