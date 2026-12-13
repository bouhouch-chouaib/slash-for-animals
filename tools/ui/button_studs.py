"""Texture de tenons des boutons (doc 04 §1, Config/Theme.Images.Studs).

Python seul (Pillow, numpy) :  python tools/ui/button_studs.py <dossier de sortie>
Écrit button_studs.png : un tenon carré aux coins arrondis, éclairé par le haut à gauche, sur
fond transparent. Posée en mosaïque (ScaleType.Tile) : le bouton garde sa couleur, l'image
n'ajoute que la lumière (blanc) et l'ombre (noir).
"""
import os
import sys

import numpy as np
from PIL import Image

SIZE = 128
OVER = 4  # suréchantillonnage : bords nets sans crénelage


def box(x, y, half, radius):
    """Distance signée à un carré arrondi centré (négative dedans)."""
    qx, qy = np.abs(x) - half + radius, np.abs(y) - half + radius
    outside = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    return outside + np.minimum(np.maximum(qx, qy), 0) - radius


def studs():
    n = SIZE * OVER
    axis = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(axis, axis)
    top = box(x, y, 0.5, 0.16)
    rim = (top <= 0) & (top > -0.11)
    shadow = (box(x - 0.05, y - 0.09, 0.5, 0.16) <= 0) & (top > 0)
    light = np.zeros((n, n))
    alpha = np.zeros((n, n))
    light[top <= 0], alpha[top <= 0] = 1, 0.22  # dessus du tenon
    lit, dark = rim & (x + y < 0), rim & (x + y >= 0)
    light[lit], alpha[lit] = 1, 0.75  # arêtes éclairées (haut, gauche)
    light[dark], alpha[dark] = 0, 0.22  # arêtes à l'ombre
    light[shadow], alpha[shadow] = 0, 0.34  # ombre portée
    # Réduction en alpha prémultiplié, pour ne pas griser les bords
    def down(a):
        return a.reshape(SIZE, OVER, SIZE, OVER).mean(axis=(1, 3))

    a = down(alpha)
    c = np.divide(down(light * alpha), a, out=np.ones_like(a), where=a > 0)
    image = np.dstack([c, c, c, a])
    return Image.fromarray((image * 255).round().astype(np.uint8), "RGBA")


if __name__ == "__main__":
    path = os.path.join(sys.argv[1], "button_studs.png")
    studs().save(path)
    print(path)
