"""Textures des auras de mannequins (niveau 17 et plus) : doc 07 §3, Config/Dummies.Auras.

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\vfx\\dummy_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx :
  - aura_wisp.png : volute de fumée (blanc, teinté par l'émetteur). Bouffée plus dense en bas,
        qui s'étire et s'effiloche vers le haut en deux ou trois mèches ; bords déchiquetés par
        un bruit, pour qu'une pluie de volutes qui tournent ne se lise pas comme des ronds.
"""
import numpy as np
import ropilot


def aura_wisp(size):
    x, y = ropilot.tex_coords(size)  # x, y dans [-1, 1], y vers le haut
    up = (y + 1.0) / 2.0  # 0 bas -> 1 haut
    # Mèches : le centre ondule en montant, la largeur se resserre vers le haut
    sway = 0.18 * np.sin(up * 5.2 + 0.6) * up
    width = 0.62 - 0.4 * up
    across = np.exp(-(((x - sway) / width) ** 2) * 1.6)
    # Bouffée ronde en bas, longue queue qui s'éteint en haut
    along = np.clip((y + 0.92) / 0.35, 0, 1) * np.clip((0.95 - y) / 1.1, 0, 1) ** 1.2
    base = across * along
    # Bruit étiré vers le haut : stries de fumée et bords déchiquetés
    noise = ropilot.tex_noise(size, scale=5, octaves=4, seed=17)
    streak = ropilot.tex_sample(noise, (x + 1) * 0.9, (y + 1) * 0.35)
    fine = ropilot.tex_noise(size, scale=12, octaves=2, seed=5)
    alpha = base * (0.35 + 0.95 * streak) * (0.8 + 0.4 * fine)
    alpha = np.clip((alpha - 0.12) / 0.7, 0, 1)
    return alpha ** 1.15


PATHS = {
    "aura_wisp": ropilot.draw_texture("aura_wisp", aura_wisp, size=256),
}
print(PATHS)
