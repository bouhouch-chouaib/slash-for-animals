"""Icônes de l'event de Noël (doc 13) : sucre d'orge (compteur, lots des cadeaux) et traîneau (événement météo), contour
encre comme les autres icônes du HUD. Usage : python tools/ui/christmas_icons.py <dossier>  ->  candy.png, sleigh.png"""

import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE, SCALE = 512, 4
INK = (11, 14, 26, 255)
WHITE, SHADE = (255, 250, 244, 255), (214, 206, 222, 255)
RED, DEEP, HOT = (240, 38, 62, 255), (178, 14, 44, 255), (255, 92, 104, 255)
GOLD, ORANGE, LIGHT = (255, 196, 32, 255), (240, 130, 20, 255), (255, 232, 130, 255)
GREEN, DARK = (52, 196, 84, 255), (24, 134, 62, 255)
OUTLINE = 17


def mask(draw_shape):
    image = Image.new("L", (SIZE * SCALE,) * 2, 0)
    draw_shape(ImageDraw.Draw(image))
    return image


def s(points):
    return [(x * SCALE, y * SCALE) for x, y in points]


def stroke(points, width):
    """Trait épais à bouts ronds le long d'un chemin"""

    def draw_shape(draw):
        r = width / 2
        for x, y in points:
            draw.ellipse([v * SCALE for v in (x - r, y - r, x + r, y + r)], fill=255)

    return mask(draw_shape)


def poly(points):
    return mask(lambda draw: draw.polygon(s(points), fill=255))


def box(x0, y0, x1, y1, r):
    return mask(lambda d: d.rounded_rectangle([v * SCALE for v in (x0, y0, x1, y1)], r * SCALE, fill=255))


def both(a, b):
    return ImageChops.multiply(a, b)


def less(a, b):
    return ImageChops.subtract(a, b)


def union(*shapes):
    result = shapes[0]
    for other in shapes[1:]:
        result = ImageChops.lighter(result, other)
    return result


def moved(shape, dx, dy):
    image = Image.new("L", shape.size, 0)
    image.paste(shape, (int(dx * SCALE), int(dy * SCALE)))
    return image


def paint(image, shape, color):
    image.paste(Image.new("RGBA", image.size, color), (0, 0), shape)


def finish(image, shape, path):
    # Contour : la silhouette élargie, en petit puis agrandie (le filtre est lent en grand)
    small = shape.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.MaxFilter(OUTLINE * 2 + 1))
    small = small.filter(ImageFilter.GaussianBlur(2)).point(lambda v: max(0, min(255, (v - 96) * 4)))
    back = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    paint(back, small, INK)
    back.alpha_composite(image.resize((SIZE, SIZE), Image.LANCZOS))
    back.save(path)


def path_of(points, step=1.5):
    out = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        out += [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
    return out + [points[-1]]


def candy(path):
    # Penché : la canne monte à droite et sa crosse retombe à gauche
    tilt = math.radians(-14)

    def at(x, y):
        x, y = x - 256, y - 262
        return 256 + x * math.cos(tilt) - y * math.sin(tilt), 262 + x * math.sin(tilt) + y * math.cos(tilt)

    radius = 82
    line = [(330, 452), (330, 172)]
    line += [(330 - radius + radius * math.cos(a), 172 - radius * math.sin(a)) for a in [math.pi * i / 40 for i in range(41)]]
    line += [(330 - 2 * radius, 216)]
    points = [at(*p) for p in path_of(line)]
    width = 84
    shape = stroke(points, width)
    image = Image.new("RGBA", (SIZE * SCALE,) * 2, (0, 0, 0, 0))
    paint(image, shape, WHITE)
    # Bandes rouges en biais, régulières le long de la canne
    red = Image.new("L", image.size, 0)
    draw = ImageDraw.Draw(red)
    length, gap, wide = 0, 74, 38
    marks = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        length += math.hypot(x1 - x0, y1 - y0)
        if length >= gap * len(marks) + 26:
            marks.append((x1, y1, math.atan2(y1 - y0, x1 - x0)))
    for x, y, angle in marks:
        cos, sin = math.cos(angle), math.sin(angle)
        half, lean = width * 0.75, 30
        corners = [(-wide / 2 - lean, -half), (wide / 2 - lean, -half), (wide / 2 + lean, half), (-wide / 2 + lean, half)]
        draw.polygon(s([(x + a * cos - b * sin, y + a * sin + b * cos) for a, b in corners]), fill=255)
    red = both(red, shape)
    paint(image, red, RED)
    # Ombre d'un côté, reflet de l'autre
    dark = less(shape, moved(shape, -15, -8))
    paint(image, both(dark, less(shape, red)), SHADE)
    paint(image, both(dark, red), DEEP)
    shine = stroke([(x - 17, y - 11) for x, y in points[14:-30]], 13)
    paint(image, both(shine, red), HOT)
    finish(image, shape, path)


def sleigh(path):
    image = Image.new("RGBA", (SIZE * SCALE,) * 2, (0, 0, 0, 0))
    parts = []

    def add(shape, color, shade=None, dx=0, dy=-14):
        parts.append(shape)
        paint(image, shape, color)
        if shade:
            paint(image, less(shape, moved(shape, dx, dy)), shade)

    # Patin d'or, relevé devant (à gauche)
    curl = [(96 - 44 * math.sin(a), 372 - 44 + 44 * math.cos(a)) for a in [math.pi * 1.35 * i / 40 for i in range(41)]][::-1]
    runner = path_of(curl + [(96, 372), (440, 372), (470, 352)])
    for x in (178, 372):
        add(stroke(path_of([(x, 300), (x, 372)]), 24), ORANGE)
    add(stroke(runner, 30), GOLD, ORANGE, 0, -10)
    # Cadeaux qui dépassent
    add(box(196, 106, 300, 250, 12), GREEN, DARK, -14, 0)
    paint(image, box(236, 106, 260, 250, 1), LIGHT)
    add(box(286, 140, 388, 260, 12), GOLD, ORANGE, -14, 0)
    paint(image, box(326, 140, 348, 260, 1), RED)
    for x in (226, 270):
        add(mask(lambda d, x=x: d.ellipse([v * SCALE for v in (x - 24, 72, x + 24, 114)], fill=255)), LIGHT, ORANGE, 0, -8)
    # Caisse rouge : proue ronde à gauche, dossier haut à droite
    body = [(92, 212), (128, 204), (150, 232), (196, 246), (330, 246), (372, 216), (396, 150), (440, 138), (456, 172)]
    body += [(438, 290), (404, 332), (146, 332), (104, 292), (84, 244)]
    hull = union(poly(body), stroke(path_of(body + [body[0]]), 22))
    add(hull, RED, DEEP, 0, -20)
    rim = stroke(path_of(body[:9]), 22)
    add(rim, WHITE, SHADE, 0, -8)
    paint(image, box(168, 282, 392, 296, 7), GOLD)
    finish(image, union(*parts), path)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    candy(out / "candy.png")
    sleigh(out / "sleigh.png")
