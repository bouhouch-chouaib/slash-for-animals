"""Icônes des passes (512 x 512, Roblox les découpe en cercle) : fond à rayons, objet, « x2 » en Fredoka One.
Objets : tools/ui/pass/*.png (Ropilot, 16 déc. 2026). Lancer depuis la racine : python tools/ui/pass_icons.py"""
import glob, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT, K = 512, 2
S = OUT * K
INK = (16, 14, 34)
FONT = sorted(glob.glob(os.path.expanduser("~/AppData/Local/Roblox/Versions/*/content/fonts/FredokaOne-Regular.ttf")))[-1]
HERE = os.path.dirname(os.path.abspath(__file__))

ICONS = {
    # fichier : (objet, clair au centre, foncé au bord, taille, centre x, centre y)
    "PassCash": ("cash", (126, 255, 132), (8, 128, 62), 0.69, 0.50, 0.41),
    "PassRange": ("target", (128, 214, 255), (20, 72, 208), 0.70, 0.515, 0.41),
}


def ground(light, dark):
    y, x = np.mgrid[0:S, 0:S] / S - 0.5
    y = y + 0.07
    r = np.hypot(x, y)
    t = np.clip(r / 0.56, 0, 1) ** 1.15
    rgb = np.array(light) * (1 - t[..., None]) + np.array(dark) * t[..., None]
    wave = np.sin(np.arctan2(y, x) * 14 + 0.3) * r * 60  # bord des rayons net, à tout rayon
    ray = np.clip(wave + 0.5, 0, 1) * np.clip(r * 4, 0, 1)
    rgb = rgb + (255 - rgb) * (ray * 0.17)[..., None]
    return Image.fromarray(rgb.clip(0, 255).astype("uint8")).convert("RGBA")


def paste_shadowed(canvas, art, at):
    shade = Image.new("RGBA", canvas.size)
    solid = Image.new("RGBA", art.size, INK + (0,))
    solid.putalpha(art.getchannel("A").point(lambda a: a * 120 // 255))
    shade.paste(solid, (at[0], at[1] + 14 * K), solid)
    canvas.alpha_composite(shade.filter(ImageFilter.GaussianBlur(9 * K)))
    canvas.alpha_composite(art, at)


def times_two(size):
    font = ImageFont.truetype(FONT, size)
    pad = size // 2
    box = font.getbbox("x2")
    w, h = box[2] + pad * 2, box[3] + pad * 2
    at = (pad, pad // 2)
    layer = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(layer)
    edge = size // 11
    for drop in range(size // 12, -1, -2):  # épaisseur vers le bas, comme les textes du jeu
        draw.text((at[0], at[1] + drop), "x2", font=font, fill=INK, stroke_width=edge, stroke_fill=INK)
    mask = Image.new("L", (w, h))
    ImageDraw.Draw(mask).text(at, "x2", font=font, fill=255)
    top, bottom = np.array((255, 250, 196)), np.array((255, 190, 22))
    ys = np.clip((np.arange(h) - at[1] - box[1]) / (box[3] - box[1]), 0, 1)[:, None, None]
    fill = np.repeat(top * (1 - ys) + bottom * ys, w, axis=1).astype("uint8")
    layer.paste(Image.fromarray(fill), (0, 0), mask)
    layer = layer.rotate(5, Image.BICUBIC, expand=True)
    return layer.crop(layer.getbbox())


def build(name):
    file, light, dark, size, cx, cy = ICONS[name]
    canvas = ground(light, dark)
    art = Image.open(f"{HERE}/pass/{file}.png").convert("RGBA")
    art = art.crop(art.getbbox())
    scale = size * S / max(art.size)
    art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    paste_shadowed(canvas, art, (round(cx * S - art.width / 2), round(cy * S - art.height / 2)))
    text = times_two(round(0.36 * S))
    paste_shadowed(canvas, text, (round(S / 2 - text.width / 2), round(0.765 * S - text.height / 2)))
    ImageDraw.Draw(canvas).ellipse((0, 0, S - 1, S - 1), outline=INK, width=9 * K)
    canvas.convert("RGB").resize((OUT, OUT), Image.LANCZOS).save(f"{HERE}/pass/{name}.png")


for each in ICONS:
    build(each)
