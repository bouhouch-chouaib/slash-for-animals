"""Textures des auras de lames (doc 07 §3 bis, Config/BladeAuras).

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\vfx\\blade_aura_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx des textures blanches (teintées par l'émetteur), fond transparent :
  - aura_glow.png  : point lumineux, cœur net et halo doux (braises, poussières, lucioles, étoiles).
  - aura_drop.png  : goutte pointe en haut, bord plus opaque et reflet (Lame des Marées).
  - aura_bolt.png  : petit éclair en zigzag avec deux branches et un halo (Rail du Tonnerre).
  - aura_flake.png : flocon à six branches ramifiées (givre).
  - aura_shard.png : éclat de cristal allongé à facettes (Lame Prisme, Bipenne).
  - aura_crack.png : fissure déchiquetée qui se ramifie, halo autour (Déchireuse du Néant).
  - aura_halo.png  : halo doux sans cœur, derrière la lame dans les cartes du shop.
  - aura_streak.png : bande de lumière douce, traînée des deux lumières (Légendaire et plus).
Style : formes franches, bords nets, pas de dégradé réaliste (doc 03 §2) ; seul le halo est doux.
"""
import numpy as np
import ropilot


def seg_dist(x, y, a, b):
    """Distance de chaque pixel au segment a-b."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(x - (ax + t * dx), y - (ay + t * dy))


def poly_dist(x, y, pts):
    d = np.full(x.shape, 9.0)
    for a, b in zip(pts[:-1], pts[1:]):
        d = np.minimum(d, seg_dist(x, y, a, b))
    return d


def stroke(d, width, halo=0.0, halo_width=0.2):
    """Trait net d'épaisseur `width` (bord lissé sur 1,5 px) + halo doux facultatif."""
    px = 3.0 / 256
    core = np.clip((width - d) / px + 0.5, 0, 1)
    glow = halo * np.exp(-((d / halo_width) ** 2))
    return np.clip(np.maximum(core, glow), 0, 1)


def margin(x, y, zoom):
    """Coordonnées agrandies (le dessin rétrécit) et fondu vers 0 avant le bord de l'image."""
    edge = np.maximum(np.abs(x), np.abs(y))
    return x * zoom, y * zoom, np.clip((0.97 - edge) / 0.09, 0, 1)


def aura_glow(size):
    x, y = ropilot.tex_coords(size)
    r = np.hypot(x, y)
    core = np.clip((0.2 - r) / 0.03, 0, 1)
    halo = 0.55 * np.exp(-((r / 0.42) ** 2))
    fade = np.clip((1.0 - r) / 0.15, 0, 1)
    return np.clip(np.maximum(core, halo) * fade, 0, 1)


def aura_drop(size):
    x, y = ropilot.tex_coords(size)
    # Rond en bas (centre y = -0.32, rayon 0.42), qui s'effile jusqu'à une pointe en y = 0.78
    cy, rad = -0.32, 0.42
    u = np.clip((y - cy) / (0.78 - cy), 0, 1)
    half = np.where(y < cy, np.sqrt(np.clip(rad**2 - (y - cy) ** 2, 0, None)), rad * (1 - u) ** 1.35)
    inside = np.abs(x) - half
    px = 3.0 / 256
    shape = np.clip(-inside / px + 0.5, 0, 1) * (y > cy - rad - 0.02) * (y < 0.77)
    rim = np.clip((inside + 0.09) / 0.02, 0, 1)
    alpha = shape * (0.62 + 0.38 * rim)
    shine = np.clip((0.1 - np.hypot(x + 0.15, y + 0.42)) / 0.025, 0, 1)
    return np.clip(np.maximum(alpha, shine * shape), 0, 1)


def aura_bolt(size):
    x, y = ropilot.tex_coords(size)
    x, y, window = margin(x, y, 1.16)
    main = [(0.05, 0.92), (-0.2, 0.42), (0.14, 0.18), (-0.16, -0.22), (0.18, -0.48), (-0.06, -0.92)]
    branch1 = [(-0.2, 0.42), (-0.55, 0.3), (-0.62, 0.05)]
    branch2 = [(0.18, -0.48), (0.52, -0.42), (0.6, -0.66)]
    d_main = poly_dist(x, y, main)
    d_branch = np.minimum(poly_dist(x, y, branch1), poly_dist(x, y, branch2))
    return np.clip(np.maximum(stroke(d_main, 0.055, 0.5, 0.16), stroke(d_branch, 0.032, 0.35, 0.1)) * window, 0, 1)


def aura_flake(size):
    x, y = ropilot.tex_coords(size)
    x, y, window = margin(x, y, 1.16)
    d = np.full(x.shape, 9.0)
    for k in range(6):
        a = np.pi / 2 + k * np.pi / 3
        c, s = np.cos(a), np.sin(a)
        d = np.minimum(d, seg_dist(x, y, (0, 0), (0.86 * c, 0.86 * s)))
        # Deux paires de rameaux en V sur chaque branche
        for at, length in ((0.42, 0.24), (0.64, 0.16)):
            px_, py_ = at * c, at * s
            for side in (-1, 1):
                b = a + side * np.pi / 4
                d = np.minimum(d, seg_dist(x, y, (px_, py_), (px_ + length * np.cos(b), py_ + length * np.sin(b))))
    hub = np.hypot(x, y)
    return np.clip(np.maximum(stroke(d, 0.05, 0.3, 0.12), stroke(hub, 0.12)) * window, 0, 1)


def aura_shard(size):
    x, y = ropilot.tex_coords(size)
    # Losange allongé (pointes en haut et en bas), face gauche plus claire que la droite
    w, h = 0.34, 0.92
    inside = np.abs(x) / w + np.abs(y) / h
    px = 3.0 / 256
    shape = np.clip((1 - inside) / (px / w) + 0.5, 0, 1)
    edge = np.clip((inside - 0.86) / 0.04, 0, 1)
    face = np.where(x < 0, 0.75, 0.5)
    ridge = stroke(np.abs(x), 0.018)
    alpha = shape * np.maximum(np.maximum(face, edge), ridge)
    return np.clip(alpha, 0, 1)


def aura_crack(size):
    x, y = ropilot.tex_coords(size)
    x, y, window = margin(x, y, 1.16)
    main = [(-0.08, 0.95), (0.06, 0.55), (-0.1, 0.2), (0.08, -0.15), (-0.04, -0.5), (0.1, -0.95)]
    branches = [
        [(0.06, 0.55), (0.42, 0.62), (0.6, 0.85)],
        [(-0.1, 0.2), (-0.45, 0.05), (-0.62, 0.18)],
        [(0.08, -0.15), (0.38, -0.3)],
        [(-0.04, -0.5), (-0.36, -0.68)],
    ]
    d_main = poly_dist(x, y, main)
    d_b = np.full(x.shape, 9.0)
    for pts in branches:
        d_b = np.minimum(d_b, poly_dist(x, y, pts))
    return np.clip(np.maximum(stroke(d_main, 0.045, 0.45, 0.18), stroke(d_b, 0.025, 0.3, 0.1)) * window, 0, 1)


def aura_halo(size):
    x, y = ropilot.tex_coords(size)
    r = np.hypot(x, y)
    return np.clip(0.95 * np.exp(-((r / 0.4) ** 2)) * np.clip((1.0 - r) / 0.2, 0, 1), 0, 1)


def aura_streak(size):
    """Bande de lumière verticale : un Trail met la largeur de l'image en travers et sa hauteur dans la
    longueur. Uniforme dans la longueur (le Trail gère l'effacement), douce sur les bords."""
    x, _ = ropilot.tex_coords(size)
    soft = 0.6 * np.exp(-((x / 0.4) ** 2)) + 0.4 * np.exp(-((x / 0.13) ** 2))
    return np.clip(soft * np.clip((1.0 - np.abs(x)) / 0.15, 0, 1), 0, 1)


PATHS = {
    name: ropilot.draw_texture(name, fn, size=256)
    for name, fn in (
        ("aura_glow", aura_glow),
        ("aura_drop", aura_drop),
        ("aura_bolt", aura_bolt),
        ("aura_flake", aura_flake),
        ("aura_shard", aura_shard),
        ("aura_crack", aura_crack),
        ("aura_halo", aura_halo),
        ("aura_streak", aura_streak),
    )
}
print(PATHS)
