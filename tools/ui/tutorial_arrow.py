"""Grosse flèche du tutoriel (Config/Tutorial.Pointer) : triangle jaune à bouts ronds qui pointe vers le bas, facettes et
contour encre, comme la main dorée (tap_hand.py). Usage : python tools/ui/tutorial_arrow.py <dossier de sortie>"""

import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

SIZE, SCALE = 512, 4
INK = (11, 14, 26, 255)
TOP, LEFT, RIGHT, SHINE = (255, 238, 130, 255), (255, 214, 40, 255), (255, 170, 22, 255), (255, 250, 214, 255)
OUTLINE, ROUND = 20, 34
# Sommets avant arrondi : gauche, droite, pointe
A, B, C = (84, 96), (428, 96), (256, 416)


def s(*points):
    return [(x * SCALE, y * SCALE) for x, y in points]


def rounded(points, radius):
    """Triangle grossi de `radius`, à coins ronds"""
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    draw = ImageDraw.Draw(image)
    draw.polygon(s(*points), fill=255)
    r = radius * SCALE
    for x, y in s(*points):
        draw.ellipse((x - r, y - r, x + r, y + r), fill=255)
    for a, b in ((0, 1), (1, 2), (2, 0)):
        draw.line(s(points[a], points[b]), fill=255, width=int(2 * r))
    return image


def facet(points):
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    ImageDraw.Draw(image).polygon(s(*points), fill=255)
    return image


def paint(image, shape, color):
    image.paste(Image.new("RGBA", image.size, color), (0, 0), shape)


def main(out):
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))
    body = rounded((A, B, C), ROUND)
    paint(image, rounded((A, B, C), ROUND + OUTLINE), INK)
    paint(image, body, LEFT)
    middle = (256, 200)
    # Trois facettes : des lignes du milieu vers chaque sommet, prolongées au-delà du bord
    def beyond(p):
        return middle[0] + (p[0] - middle[0]) * 3, middle[1] + (p[1] - middle[1]) * 3

    a, b, c = beyond((50, 72)), beyond((462, 72)), beyond(C)
    paint(image, ImageChops.multiply(body, facet((middle, b, c))), RIGHT)
    paint(image, ImageChops.multiply(body, facet((middle, a, b))), TOP)
    shine = rounded(((104, 92), (196, 92), (196, 92)), 9)
    paint(image, ImageChops.multiply(body, shine), SHINE)
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    # Les pixels vides prennent l'encre : pas de frange claire quand Roblox réduit l'image
    flat = Image.new("RGBA", image.size, INK[:3] + (0,))
    image = Image.composite(image, flat, image.getchannel("A").point(lambda a: 255 if a else 0))
    Path(out).mkdir(parents=True, exist_ok=True)
    image.save(Path(out) / "tutorial_arrow.png")


if __name__ == "__main__":
    main(sys.argv[1])
