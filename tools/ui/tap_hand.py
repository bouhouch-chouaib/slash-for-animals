"""Main qui appuie (bulle x2 de l'entraînement, doc 04 §3) : or à facettes, contour encre, comme les
autres icônes du HUD. Usage : python tools/ui/tap_hand.py <dossier de sortie>  ->  tap_hand.png"""

import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 512
SCALE = 4  # dessin en grand puis réduit : bords lisses
INK = (11, 14, 26, 255)
LIGHT, GOLD, ORANGE, DEEP = (255, 222, 92, 255), (255, 196, 32, 255), (255, 146, 26, 255), (240, 104, 16, 255)
WHITE = (255, 255, 255, 255)
CUFF, CUFF_SHADE = (255, 248, 236, 255), (201, 206, 214, 255)
OUTLINE = 17
TILT = 14  # degrés : l'index penche vers la gauche

# Doigts repliés : x gauche, y haut, x droite (leur bas se perd dans la paume)
FOLDED = [(258, 186, 326), (322, 200, 388), (384, 222, 444)]


def canvas():
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))
    return image, ImageDraw.Draw(image)


def s(*values):
    return tuple(v * SCALE for v in values)


def mask(draw_shape):
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    draw_shape(ImageDraw.Draw(image))
    return image


def union(*masks):
    result = masks[0]
    for other in masks[1:]:
        result = ImageChops.lighter(result, other)
    return result


def limb(draw, a, b, width):
    """Trait épais à bouts ronds"""
    draw.line([s(*a), s(*b)], fill=255, width=int(width * SCALE))
    for x, y in (a, b):
        r = width / 2
        draw.ellipse(s(x - r, y - r, x + r, y + r), fill=255)


def paint(image, shape, color):
    image.paste(Image.new("RGBA", image.size, color), (0, 0), shape)


def shifted(shape, dx, dy):
    moved = Image.new("L", shape.size, 0)
    moved.paste(shape, (int(dx * SCALE), int(dy * SCALE)))
    return moved


def faceted(image, shape, light=LIGHT, base=GOLD, shade=ORANGE):
    """Corps or, bord gauche éclairé, bord droit et bas à l'ombre, sans flou"""
    paint(image, shape, base)
    paint(image, ImageChops.subtract(shape, shifted(shape, 13, 5)), light)
    paint(image, ImageChops.subtract(shape, shifted(shape, -15, -9)), shade)


def main(out):
    index = mask(lambda d: d.rounded_rectangle(s(186, 34, 262, 330), radius=38 * SCALE, fill=255))
    folded = [
        mask(lambda d, f=f: d.rounded_rectangle(s(f[0], f[1], f[2], 336), radius=32 * SCALE, fill=255)) for f in FOLDED
    ]
    palm = mask(lambda d: d.rounded_rectangle(s(186, 262, 444, 432), radius=62 * SCALE, fill=255))
    thumb = mask(lambda d: limb(d, (136, 286), (232, 386), 70))
    cuff = mask(lambda d: d.rounded_rectangle(s(212, 416, 420, 478), radius=20 * SCALE, fill=255))

    image, _ = canvas()
    silhouette = union(index, palm, thumb, cuff, *folded)
    grow = SCALE * OUTLINE
    outline = silhouette.filter(ImageFilter.GaussianBlur(grow / 2)).point(lambda v: 255 if v > 6 else 0)
    paint(image, outline, INK)

    faceted(image, cuff, WHITE, CUFF, CUFF_SHADE)
    # Séparations : chaque partie laisse un trait encre sur celle d'en dessous
    thin = lambda shape: ImageChops.multiply(
        shape.filter(ImageFilter.GaussianBlur(SCALE * 5)).point(lambda v: 255 if v > 20 else 0), silhouette
    )
    paint(image, thin(union(palm, thumb)), INK)
    # Paume, pouce et index d'un seul tenant : pas de couture entre eux
    faceted(image, union(palm, thumb, index))
    # Doigts repliés : arrondis des deux côtés, cernés d'encre, posés sur la paume
    for shape in reversed(folded):
        paint(image, thin(shape), INK)
        faceted(image, shape)
    # Reflets francs
    paint(image, mask(lambda d: limb(d, (207, 78), (207, 128), 13)), WHITE)
    paint(image, mask(lambda d: limb(d, (207, 150), (207, 154), 13)), WHITE)

    image = image.rotate(TILT, resample=Image.BICUBIC, center=s(SIZE / 2, SIZE / 2))
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    box = image.getbbox()
    side = max(box[2] - box[0], box[3] - box[1]) + 8
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(image.crop(box), ((side - box[2] + box[0]) // 2, (side - box[3] + box[1]) // 2))
    square = square.resize((SIZE, SIZE), Image.LANCZOS)
    out.mkdir(parents=True, exist_ok=True)
    square.save(out / "tap_hand.png")
    print("tap_hand.png", square.getbbox())


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "."))
