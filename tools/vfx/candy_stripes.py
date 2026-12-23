"""Rayures de sucre d'orge qui se répètent sans couture dans les deux sens (Config/MutationGlow.Candy) : large bande rouge,
puis un filet rouge au milieu du blanc, en biais. Usage : python tools/vfx/candy_stripes.py <dossier>  ->  stripes.png"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE, OVER = 512, 3
WHITE, SHADE = np.array([255, 252, 248.0]), np.array([232, 224, 232.0])
RED, DEEP, HOT = np.array([232, 28, 52.0]), np.array([176, 10, 36.0]), np.array([255, 92, 104.0])
# Début et fin de chaque bande, en part du motif
BANDS = ((0.0, 0.42), (0.66, 0.76))


def main(folder):
    n = SIZE * OVER
    v, u = np.mgrid[0:n, 0:n] / n
    d = (u + v) % 1.0
    image = np.empty((n, n, 3))
    image[:] = WHITE
    # Le blanc s'ombre juste après une bande rouge : les rayures ont du relief
    for start, end in BANDS:
        after = np.clip(1 - ((d - end) % 1.0) / 0.05, 0, 1)[..., None]
        image = image * (1 - after) + SHADE * after
    for start, end in BANDS:
        inside = (d >= start) & (d < end)
        t = (d - start) / (end - start)
        color = np.where((t < 0.16)[..., None], HOT, np.where((t > 0.84)[..., None], DEEP, RED))
        image[inside] = color[inside]
    out = Image.fromarray(image.clip(0, 255).astype("uint8")).resize((SIZE, SIZE), Image.LANCZOS)
    Path(folder).mkdir(parents=True, exist_ok=True)
    out.save(Path(folder) / "stripes.png")
    # Contrôle : le motif répété, sans couture visible
    sheet = Image.new("RGB", (SIZE, SIZE))
    small = out.resize((SIZE // 3 + 1,) * 2, Image.LANCZOS)
    for x in range(3):
        for y in range(3):
            sheet.paste(small, (x * SIZE // 3, y * SIZE // 3))
    sheet.save(Path(folder) / "stripes_check.png")


main(sys.argv[1])
