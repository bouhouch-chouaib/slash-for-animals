"""Images de l'UI dessinées par code (doc 04 §2, Config/Theme.Images).

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\ui\\ui_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx :
  - card_burst.png : fond des cartes (boutique, index). Rayons qui partent du centre et
        s'effacent vers les bords, halo doux au centre. Blanc sur transparent : la carte garde
        sa couleur de rareté, l'image n'ajoute que la lumière. Carré, posé en ScaleType.Crop.
"""
import numpy as np
import ropilot


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def card_burst(size):
    x, y = ropilot.tex_coords(size)  # x, y dans [-1, 1]
    r = np.sqrt(x * x + y * y)
    angle = np.arctan2(y, x)
    rays = 16
    # Rayons à bords nets mais doux (pas de crénelage), plus larges vers l'extérieur
    wave = 0.5 + 0.5 * np.cos(angle * rays)
    ray = smoothstep(0.42, 0.62, wave)
    # Les rayons naissent un peu après le centre et s'éteignent avant le bord (marge vide)
    reach = smoothstep(0.08, 0.3, r) * (1 - smoothstep(0.5, 0.97, r))
    glow = np.exp(-((r / 0.42) ** 2))
    alpha = 0.5 * ray * reach + 0.75 * glow
    return np.clip(alpha, 0, 1)


PATHS = {
    "card_burst": ropilot.draw_texture("card_burst", card_burst, size=512),
}
print(PATHS)
