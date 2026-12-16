"""Particules des événements météo (Config/WeatherDecor) : flocon et braise, 128 px, fond transparent.

  python tools/vfx/weather_particles.py <dossier>
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

S = 128
y, x = np.mgrid[0:S, 0:S]
x, y = (x + 0.5) / S * 2 - 1, (y + 0.5) / S * 2 - 1
out = Path(sys.argv[1])


def save(name, alpha, color=(1, 1, 1)):
    a = np.clip(alpha, 0, 1)
    rgba = np.dstack([np.broadcast_to(np.asarray(color)[..., :], (S, S, 3)), a])
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8)).save(out / f"{name}.png")


# Flocon dessiné : étoile à six branches épaisses, lisible même petite
star = np.zeros((S, S))
for k in range(3):
    t = np.pi / 3 * k + np.pi / 6
    along, side = x * np.cos(t) + y * np.sin(t), np.abs(-x * np.sin(t) + y * np.cos(t))
    star = np.maximum(star, np.clip((0.15 - side) * 18, 0, 1) * np.clip((0.86 - np.abs(along)) * 18, 0, 1))
    for sign in (1, -1):
        d = np.hypot(along - sign * 0.62, side)
        star = np.maximum(star, np.clip((0.24 - d) * 18, 0, 1))
save("Flake", np.maximum(star, np.clip((0.34 - np.hypot(x, y)) * 18, 0, 1)))
# Flocon lointain : simple boule
save("Puff", np.clip((0.8 - np.hypot(x, y)) * 5, 0, 1))
# Braise : losange net dans un halo
r = np.hypot(x, y)
save("Ember", np.clip((0.42 - np.abs(x) - np.abs(y)) * 10, 0, 1) + 0.4 * np.clip(1 - r, 0, 1) ** 2)
