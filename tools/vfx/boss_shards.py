"""Débris du Titan de Minuit (doc 14 §5) : un rouage doré et un éclat de blindage, à facettes comme lui.

    python tools/vfx/boss_shards.py <dossier de sortie>

Lancés par Config/BossFx (émetteurs Cog et Shard) quand on le frappe et quand il explose.
"""

import math
import sys

import numpy as np
from PIL import Image, ImageDraw

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
N, SS = 128, 6
SUN = np.array([-0.5, -0.8])  # la lumière vient d'en haut à gauche


def tone(dark, light, way):
    # Une facette : claire si elle regarde la lumière
    share = 0.5 + 0.5 * float(np.dot(way, SUN) / (np.hypot(*way) * np.hypot(*SUN) + 1e-6))
    return tuple(int(a + (b - a) * share) for a, b in zip(dark, light)) + (255,)


def save(name, draw):
    im = Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im))
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).copy()
    a[a[..., 3] < 3] = (*a[a[..., 3] > 250][:, :3].mean(0).astype(int), 0)  # pas de liseré sombre
    Image.fromarray(a, "RGBA").save(f"{OUT}/{name}.png")
    print(name)


def at(t, r):
    return np.array([0.5 + math.cos(t) * r, 0.5 + math.sin(t) * r]) * N * SS


def cog(pen):
    dark, light, teeth = (150, 84, 14), (255, 214, 84), 8
    step = 2 * math.pi / teeth
    for k in range(teeth):
        t = k * step
        ring = [(t - step * 0.5, 0.33), (t - step * 0.27, 0.34), (t - step * 0.17, 0.46), (t + step * 0.17, 0.46), (t + step * 0.27, 0.34), (t + step * 0.5, 0.33)]
        way = np.array([math.cos(t), math.sin(t)])
        pen.polygon([tuple(at(*p)) for p in ring] + [tuple(at(t + step * 0.5, 0.15)), tuple(at(t - step * 0.5, 0.15))], fill=tone(dark, light, way))
        # Biseau intérieur : la lumière y est inversée
        pen.polygon([tuple(at(t - step * 0.5, 0.25)), tuple(at(t + step * 0.5, 0.25)), tuple(at(t + step * 0.5, 0.15)), tuple(at(t - step * 0.5, 0.15))], fill=tone(dark, light, -way))


def shard(pen):
    dark, light = (44, 50, 116), (176, 190, 250)
    rim = [np.array(p) * N * SS for p in ((0.2, 0.3), (0.52, 0.06), (0.8, 0.26), (0.74, 0.62), (0.44, 0.95), (0.28, 0.66))]
    top = np.array((0.5, 0.42)) * N * SS
    for a, b in zip(rim, rim[1:] + rim[:1]):
        pen.polygon([tuple(a), tuple(b), tuple(top)], fill=tone(dark, light, (a + b) / 2 - top))
    pen.line([tuple(rim[0]), tuple(rim[1]), tuple(rim[2])], fill=(255, 206, 60, 255), width=5 * SS, joint="curve")  # liseré de laiton


save("cog", cog)
save("shard", shard)
