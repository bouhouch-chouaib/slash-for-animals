"""Feu qui coule dans la barre de la flamme du jour (doc 04 §4.12) : vagues franches, sans couture de gauche à droite.
Usage : python tools/ui/flame_track.py <dossier de sortie>  ->  flame_track.png"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

WIDTH, HEIGHT = 1024, 128
SCALE = 4  # dessin en grand puis réduit : bords lisses
# Du fond vers le devant : hauteur moyenne (0 en haut), ampleur, vagues sur la largeur, décalage, couleur
WAVES = [
    (0.13, 0.10, 3, 0.0, (255, 142, 32)),
    (0.34, 0.12, 4, 1.7, (255, 106, 28)),
    (0.60, 0.11, 3, 3.9, (240, 68, 30)),
    (0.83, 0.08, 5, 0.8, (206, 36, 38)),
]
TOP = (255, 206, 62)
# Langues claires couchées dans le courant : x, y, longueur, épaisseur, couleur
LICKS = [
    (0.07, 0.22, 0.13, 0.10, (255, 240, 150)), (0.31, 0.36, 0.17, 0.09, (255, 214, 92)),
    (0.55, 0.20, 0.12, 0.11, (255, 240, 150)), (0.78, 0.33, 0.16, 0.10, (255, 214, 92)),
    (0.18, 0.58, 0.14, 0.08, (255, 158, 48)), (0.44, 0.64, 0.15, 0.08, (255, 158, 48)),
    (0.68, 0.57, 0.13, 0.08, (255, 158, 48)), (0.92, 0.61, 0.14, 0.08, (255, 158, 48)),
]


def main(out):
    w, h = WIDTH * SCALE, HEIGHT * SCALE
    x = np.arange(w) / w
    y = (np.arange(h) / h)[:, None]
    image = np.empty((h, w, 3), np.uint8)
    image[:] = TOP
    turn = 2 * np.pi * x
    for level, swing, count, shift, color in WAVES:
        # Crêtes pointues d'un côté, comme une flamme couchée
        crest = np.sin(turn * count + shift + 0.55 * np.sin(turn * count + shift)) + 0.35 * np.sin(turn * count * 2 + shift * 2)
        image[np.broadcast_to(y > level + swing * crest, (h, w))] = color
    for at, level, length, thick, color in LICKS:
        along = ((x - at) % 1) / length
        bend = 0.05 * np.sin(np.clip(along, 0, 1) * np.pi * 1.6)
        # Ronde devant, effilée derrière
        half = np.where(along < 1, thick / 2 * np.sqrt(np.clip(along / 0.16, 0, 1)) * (1 - np.clip(along, 0, 1)) ** 0.8, 0)
        image[np.abs(y - level - bend) < half] = color
    out.mkdir(parents=True, exist_ok=True)
    Image.fromarray(image).resize((WIDTH, HEIGHT), Image.LANCZOS).save(out / "flame_track.png")
    print("flame_track.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
