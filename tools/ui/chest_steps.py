# Icônes des deux étapes du coffre gratuit (doc 04 §4.11) : pouce levé et ami à inviter, plus l'œuf promis, et le
# calendrier des récompenses du jour (§4.12). Dessin à plat en 2D
# (demande de Chouaib du 16 déc. : pas de volume) : aplats, une ombre franche, contour encre épais.
# Usage : python tools/ui/chest_steps.py <dossier de sortie>. Images publiées : Config/Icons (Like, Invite, Egg, Daily).
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

SIZE, OVER = 512, 4  # image finale, puis agrandissement pour des bords lisses
INK, OUTLINE = "#0B0E1A", 13


def grown(points, radius):
    """Masque d'un polygone épaissi de `radius` : ses coins sont ronds."""
    mask = Image.new("L", (SIZE * OVER, SIZE * OVER), 0)
    draw = ImageDraw.Draw(mask)
    at = [(x * OVER, y * OVER) for x, y in points]
    r = radius * OVER
    if len(at) > 2:
        draw.polygon(at, fill=255)
    for a, b in zip(at, at[1:] + at[:1]):
        draw.line([a, b], fill=255, width=int(2 * r))
    for x, y in at:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return mask


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


class Icon:
    def __init__(self):
        self.image = Image.new("RGBA", (SIZE * OVER, SIZE * OVER), (0, 0, 0, 0))

    def fill(self, mask, color):
        self.image.paste(Image.new("RGBA", self.image.size, color), (0, 0), mask)

    def shape(self, parts, color, shade=None, drop=(0, 0), light=None):
        """Réunion de formes, cernée d'encre ; `shade` : ombre franche laissée par la forme décalée de `drop`."""
        body, edge = None, None
        for points, radius in parts:
            inner, outer = grown(points, radius), grown(points, radius + OUTLINE)
            body = inner if body is None else ImageChops.lighter(body, inner)
            edge = outer if edge is None else ImageChops.lighter(edge, outer)
        self.fill(edge, INK)
        self.fill(body, shade or color)
        if shade:
            moved = ImageChops.offset(body, int(drop[0] * OVER), int(drop[1] * OVER))
            self.fill(ImageChops.darker(body, moved), color)
        for points, radius in light or []:
            self.fill(ImageChops.darker(body, grown(points, radius)), "#FFFFFF")

    def line(self, a, b, width):
        self.fill(grown([a, b], width / 2), INK)

    def save(self, path):
        self.image.resize((SIZE, SIZE), Image.LANCZOS).save(path)


def like():
    icon = Icon()
    # Pouce et paume d'un seul tenant, puis les quatre doigts repliés, puis la manche
    icon.shape(
        [
            (box(190, 250, 330, 430), 26),
            ([(204, 262), (236, 208), (256, 168), (266, 130), (270, 98), (292, 92), (306, 112), (312, 146), (308, 190), (296, 250)], 30),
        ],
        "#3BE04A",
        "#1FB83A",
        (-14, -16),
        [([(262, 118), (258, 152)], 8)],
    )
    for k, (right, y) in enumerate([(432, 250), (440, 310), (428, 370), (404, 426)]):
        icon.shape([([(312, y), (right, y)], 29)], "#3BE04A", "#1FB83A", (-4, -14), [([(right - 34, y - 12), (right - 8, y - 12)], 5)])
    icon.shape([(box(70, 250, 132, 440), 22)], "#2F9BFF", "#1B6FD6", (-12, -12), [([(72, 252), (72, 290)], 8)])
    icon.shape([(box(160, 258, 168, 432), 18)], "#FFFFFF", "#C9D6E8", (-8, -12))
    return icon


def invite():
    icon = Icon()

    def friend(x, y, s, shirt, dark, hair):
        def p(*points):
            return [(x + px * s, y + py * s) for px, py in points]

        icon.shape([(p((-92, 190), (-62, 122), (62, 122), (92, 190), (92, 232), (-92, 232)), 26 * s)], shirt, dark, (-14 * s, -14 * s))
        icon.shape([(p((-44, -34), (44, -34), (44, 44), (-44, 44)), 40 * s)], "#FFD9A8", "#F0B87C", (-10 * s, -12 * s))
        # Cheveux : une calotte à mèches, puis le visage, tout simple
        icon.shape([(p((-64, -18), (-62, -44), (-48, -64), (-24, -74), (0, -77), (24, -74), (48, -64), (62, -44), (64, -18), (34, -38), (10, -24), (-26, -42)), 18 * s)], hair)
        for side in (-1, 1):
            icon.line(p((side * 24, 8))[0], p((side * 24, 22))[0], 15 * s)
        icon.line(p((-14, 46))[0], p((0, 52))[0], 8 * s)
        icon.line(p((0, 52))[0], p((14, 46))[0], 8 * s)

    friend(342, 150, 0.82, "#8A3FFC", "#6A24D0", "#FFC21A")
    friend(190, 190, 1.0, "#2F9BFF", "#1B6FD6", "#7A3F1E")
    # Pastille « + »
    icon.shape([([(394, 394), (394, 394)], 82)], "#2BD94A", "#17A834", (-8, -14))
    for points in ([(352, 394), (436, 394)], [(394, 352), (394, 436)]):
        icon.fill(grown(points, 15), "#FFFFFF")
    return icon


def egg():
    icon = Icon()
    # Profil d'œuf : plus large en bas
    ring = []
    for k in range(40):
        a = 2 * math.pi * k / 40
        wide = 128 + 22 * math.sin(a)
        ring.append((256 + wide * math.cos(a), 262 + 178 * math.sin(a)))
    icon.shape([(ring, 26)], "#FFF1D0", "#F0C98A", (-16, -16))
    body = grown(ring, 26)
    for x, y, r in ((170, 190, 34), (330, 150, 26), (352, 300, 40), (200, 372, 44), (262, 70, 20), (116, 300, 22)):
        icon.fill(ImageChops.darker(body, grown([(x, y), (x, y)], r)), "#A24BFF")
        icon.fill(ImageChops.darker(body, grown([(x - 4, y - 5), (x - 4, y - 5)], r * 0.72)), "#C78BFF")
    icon.fill(grown([(176, 120), (158, 150)], 11), "#FFFFFF")
    return icon


def daily():
    """Récompenses du jour : une page de calendrier, avec une étoile d'or."""
    icon = Icon()
    icon.shape([(box(92, 130, 420, 428), 34)], "#FFFFFF", "#C9D6E8", (-14, -16))
    icon.shape([(box(92, 130, 420, 186), 34)], "#FF4D6D", "#D9264A", (-10, -14), [([(104, 124), (150, 124)], 7)])
    for x in (170, 342):
        icon.shape([([(x, 78), (x, 138)], 17)], "#EEF1F6", "#B4BBC8", (-6, -8))
    star = []
    for k in range(10):
        a, r = math.pi * (k / 5 - 0.5), 78 if k % 2 == 0 else 37
        star.append((256 + r * math.cos(a), 340 + r * math.sin(a)))
    icon.shape([(star, 13)], "#FFD23F", "#FFA000", (-10, -12), [([(238, 296), (230, 318)], 7)])
    return icon


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
like().save(out / "IconLike2D.png")
invite().save(out / "IconInvite2D.png")
egg().save(out / "IconEgg2D.png")
daily().save(out / "IconDaily2D.png")
