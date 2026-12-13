"""Atlas de la machine à chance et bandes de chiffres (doc 07 §C1), à partir des rendus de reel_machine.py.

python tools/vfx/reel_atlas.py <dossier des rendus>
    -> reel_atlas.png (pièces, 1024 px) et reel_digits.png (chiffres nets et flous, éclats, 1024 px)
Affiche les rectangles à recopier dans Config/Cinematic.Reels.Pieces.
"""
import glob
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FOLDER = sys.argv[1]
INK = (11, 14, 26)
PPU = 200
CAP, MODULE = 0.95, 1.5
OUTLINE = 9  # px rendus : trait d'encre autour de la machine


def load(name):
    return Image.open(os.path.join(FOLDER, f"reel_{name}.png")).convert("RGBA")


def inked(image, width):
    """Trait d'encre autour de la silhouette extérieure (les fenêtres restent vides)."""
    alpha = image.getchannel("A")
    solid = alpha.point(lambda v: 255 if v > 40 else 0)
    grown = solid.filter(ImageFilter.GaussianBlur(width / 2)).point(lambda v: min(255, max(0, (v - 12) * 9)))
    hole = Image.new("L", (image.width + 2, image.height + 2), 0)
    hole.paste(solid, (1, 1))
    ImageDraw.floodfill(hole, (0, 0), 128)
    outside = hole.crop((1, 1, image.width + 1, image.height + 1)).point(lambda v: 255 if v == 128 else 0)
    outside = outside.filter(ImageFilter.MaxFilter(5))
    ring = ImageChops.multiply(grown, outside)
    back = Image.new("RGBA", image.size, (*INK, 0))
    back.putalpha(ring)
    back.alpha_composite(image)
    return back


def bleed(image):
    """Étale les couleurs sous les pixels transparents : pas de liseré sombre quand Roblox réduit l'image."""
    out = image.copy()
    blur = image.filter(ImageFilter.GaussianBlur(3))
    data, soft = np.asarray(out).copy(), np.asarray(blur)
    empty = data[..., 3] == 0
    data[empty, :3] = soft[empty, :3]
    return Image.fromarray(data)


def glass(w, h, r):
    """Le rouleau bombé : sombre en haut et en bas, un reflet net au tiers haut."""
    y = np.linspace(-1, 1, h)[:, None]
    x = np.linspace(-1, 1, w)[None, :]
    dark = np.clip(np.abs(y) ** 2.6 * 0.92 + np.abs(x) ** 10 * 0.35, 0, 1) * np.ones((h, w))
    shine = np.exp(-((y + 0.52) / 0.07) ** 2) * 0.5 * np.clip(1.15 - np.abs(x) ** 6, 0, 1)
    alpha = np.maximum(dark, shine)
    light = (shine > dark)[..., None]
    rgb = np.where(light, np.array([255, 255, 255]), np.array(INK))
    image = Image.fromarray(np.dstack([rgb, alpha * 255]).astype("uint8"), "RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], r, fill=255)
    image.putalpha(ImageChops.multiply(image.getchannel("A"), mask))
    return image


def atlas():
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    rects = {}

    def put(name, image, x, y):
        sheet.paste(image, (x, y))
        rects[name] = (x, y, image.width, image.height)

    body = inked(load("body"), OUTLINE)
    body = body.crop((0, 8, body.width, 626))
    cap = round((CAP + 0.1) * PPU)  # 0,1 : la marge du rendu
    module = round(MODULE * PPU)
    crown = inked(load("crown"), OUTLINE)
    put("Crown", crown.crop((0, 20, crown.width, crown.height)), 0, 0)
    put("Token", inked(load("token"), OUTLINE), 782, 0)
    put("Gem", load("gem"), 782, 244)
    put("Left", body.crop((0, 0, cap, body.height)), 0, 404)
    put("Module", body.crop((cap + module, 0, cap + module * 2, body.height)), cap + 2, 404)
    put("Right", body.crop((body.width - cap, 0, body.width, body.height)), cap + module + 4, 404)
    put("Glass", glass(250, 352, 44), cap * 2 + module + 6, 450)
    bleed(sheet).save(os.path.join(FOLDER, "reel_atlas.png"))
    print(rects)


def digits():
    """Chiffres blancs cernés d'encre, à teinter. Rangée 1 nette, rangées 2 et 3 filées vers le bas."""
    path = sorted(glob.glob(os.path.expanduser("~/AppData/Local/Roblox/Versions/*/content/fonts/FredokaOne-Regular.ttf")))[-1]
    font = ImageFont.truetype(path, 190)
    cw, ch = 160, 216
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for value in range(1, 7):
        cell = Image.new("RGBA", (cw, ch), (*INK, 0))
        draw = ImageDraw.Draw(cell)
        draw.text((cw / 2, ch / 2), str(value), font=font, anchor="mm", fill=(255, 255, 255, 255), stroke_width=9,
                  stroke_fill=(*INK, 255))
        box = cell.getbbox()
        centered = Image.new("RGBA", (cw, ch), (*INK, 0))
        crop = cell.crop(box)
        centered.paste(crop, ((cw - crop.width) // 2, (ch - crop.height) // 2))
        for row, reach in enumerate((0, 26, 62)):
            image = centered
            if reach:
                data = np.asarray(centered).astype(float)
                pre = data.copy()
                pre[..., :3] *= data[..., 3:] / 255
                total = np.zeros_like(pre)
                weight = 0
                for d in range(-reach, reach + 1, 2):
                    k = 1 - abs(d) / (reach + 8)
                    total += np.roll(pre, d, axis=0) * k
                    weight += k
                total /= weight
                a = np.maximum(total[..., 3:], 1e-3)
                total[..., :3] = total[..., :3] / a * 255
                image = Image.fromarray(np.clip(total, 0, 255).astype("uint8"), "RGBA")
            sheet.paste(image, ((value - 1) * (cw + 4), row * (ch + 4)))
    # Éclats : étoile à quatre branches, goutte de lumière, halo, anneau
    y0 = 3 * (ch + 4) + 4
    yy, xx = np.mgrid[0:256, 0:256]
    u, v = (xx - 127.5) / 127.5, (yy - 127.5) / 127.5
    radius = np.hypot(u, v)
    star = np.clip((1 - (np.abs(u) ** 0.55 + np.abs(v) ** 0.55)) * 9, 0, 1)
    halo = np.clip(1 - radius, 0, 1) ** 2
    ring = np.clip(1 - np.abs(radius - 0.86) / 0.09, 0, 1) ** 0.6
    streak = np.clip(1 - np.abs(v) / (0.16 * np.clip(1 - np.abs(u) ** 1.5, 0.001, 1)), 0, 1) ** 0.7
    for index, shape in enumerate((star, halo, ring, streak)):
        image = Image.fromarray(np.dstack([np.full((256, 256, 3), 255), shape * 255]).astype("uint8"), "RGBA")
        sheet.paste(image, (index * 256, y0))
    sheet.save(os.path.join(FOLDER, "reel_digits.png"))
    print("chiffres", cw, ch, "éclats à", y0)


atlas()
digits()
