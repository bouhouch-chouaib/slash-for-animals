"""Textures du décollage Sniper (Config/DashConfig.Textures, doc 07 §B2).

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\vfx\\dash_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx, en blanc (teinté dans le jeu) :
  - dash_cracks.png : sol brisé en plaques, posées à plat sous le perso.
  - dash_dust.flipbook.png : bouffée de poussière en boules, 4x4, qui gonfle puis se défait.
  - dash_ring.png : onde de choc, coups de pinceau en arc superposés, effilés, ouverts par endroits.
"""
import numpy as np
import ropilot


def cracks(size):
    """Sol brisé en plaques : frontières de cellules, petites au centre et grandes au bord, qui s'amincissent
    et s'arrêtent avant le bord de l'image."""
    x, y = ropilot.tex_coords(size)
    rng = np.random.default_rng(31)
    seeds = [(0.0, 0.0)]
    for radius, count in ((0.17, 6), (0.36, 9), (0.6, 12), (0.88, 14), (1.2, 16)):
        turn = rng.random() * 6.28
        for k in range(count):
            a = turn + 2 * np.pi * (k + 0.55 * (rng.random() - 0.5)) / count
            r = radius * (1 + 0.28 * (rng.random() - 0.5))
            seeds.append((r * np.cos(a), r * np.sin(a)))
    pts = np.array(seeds)
    # Bords un peu cassés, pas des droites parfaites
    n1 = ropilot.tex_noise(size, scale=14, octaves=2, seed=3) - 0.5
    n2 = ropilot.tex_noise(size, scale=14, octaves=2, seed=9) - 0.5
    px, py = x + 0.05 * n1, y + 0.05 * n2
    d = np.sqrt((px[..., None] - pts[:, 0]) ** 2 + (py[..., None] - pts[:, 1]) ** 2)
    order = np.argsort(d, axis=-1)
    a, b = order[..., 0], order[..., 1]
    da, db = np.take_along_axis(d, order[..., :1], -1)[..., 0], np.take_along_axis(d, order[..., 1:2], -1)[..., 0]
    gap = np.linalg.norm(pts[a] - pts[b], axis=-1)
    border = (db * db - da * da) / (2 * np.maximum(gap, 1e-3))  # vraie distance à la frontière
    r = np.sqrt(x * x + y * y)
    # Chaque frontière a sa force : les plus faibles s'arrêtent plus tôt
    force = np.random.default_rng(5).random((len(pts), len(pts)))
    reach = 0.5 + 0.48 * force[np.minimum(a, b), np.maximum(a, b)]
    width = 0.03 * np.clip((reach - r) / 0.6, 0, 1) ** 0.9 + 0.005 * np.clip((reach - r) / 0.12, 0, 1)
    out = ropilot.tex_edge(width - border, at=0.0, soft=0.006) * (width > 0.002)
    # Seulement ce qui part du centre : pas d'éclats isolés
    solid = out > 0.25
    keep = solid & (r < 0.2)
    while True:
        grown = keep.copy()
        grown[1:] |= keep[:-1]
        grown[:-1] |= keep[1:]
        grown[:, 1:] |= keep[:, :-1]
        grown[:, :-1] |= keep[:, 1:]
        grown &= solid
        if (grown == keep).all():
            break
        keep = grown
    soft = keep.copy()
    for shift in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        soft |= np.roll(keep, shift, (0, 1))
    return out * soft


BALLS = np.random.default_rng(8)
PUFFS = [(BALLS.random() * 2 * np.pi, 0.12 + 0.36 * BALLS.random(), 0.2 + 0.17 * BALLS.random(), BALLS.random()) for _ in range(11)]


def dust(t, size):
    """Boules empilées, ombre dessous : même dessin du début à la fin, mangé par des trous ronds."""
    x, y = ropilot.tex_coords(size)
    grow = ropilot.tex_ease(min(1.0, t / 0.55), 2.2)
    alpha, value = np.zeros(x.shape), np.ones(x.shape)
    for ang, dist, rad, late in sorted(PUFFS, key=lambda p: np.sin(p[0]) * p[1], reverse=True):
        d = dist * (0.35 + 0.95 * grow)
        rr = rad * (0.45 + 0.75 * grow) * (1 - 0.15 * t)
        cx, cy = d * np.cos(ang), d * np.sin(ang) + 0.06 * t
        q = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        body = ropilot.tex_edge(rr - q, at=0.0, soft=0.015)
        # Le trou part du bas de la boule et la mange
        eat = np.clip((t - 0.35 - 0.2 * late) / 0.5, 0, 1)
        hq = np.sqrt((x - cx + rr * 0.35) ** 2 + (y - cy + rr * 0.55) ** 2)
        body = body * (1 - ropilot.tex_edge(eat * rr * 1.75 - hq, at=0.0, soft=0.02) * (eat > 0))
        lit = np.sqrt((x - cx + rr * 0.18) ** 2 + (y - cy - rr * 0.24) ** 2)
        shade = 0.74 + 0.26 * ropilot.tex_edge(rr * 0.8 - lit, at=0.0, soft=0.03)
        value = np.where(body > 0.02, value * (1 - body) + shade * body, value)
        alpha = np.maximum(alpha, body)
    return alpha, value


def ring(size):
    """Coups de pinceau en arc, superposés : épais au milieu, effilés aux bouts, l'anneau reste ouvert par endroits."""
    x, y = ropilot.tex_coords(size)
    r, ang = ropilot.tex_polar(x, y)
    rng = np.random.default_rng(44)
    a = np.zeros(x.shape)
    strokes = []
    for k in range(6):  # grands coups au bord
        strokes.append((2 * np.pi * (k + 0.5 * rng.random()) / 6, 0.42 + 0.42 * rng.random(), 0.87 + 0.06 * rng.random(), 0.014 + 0.024 * rng.random(), 1.0))
    for _ in range(46):  # filaments, de plus en plus pâles vers le centre
        depth = rng.random() ** 1.5
        strokes.append((rng.random() * 6.283, 0.25 + 0.6 * rng.random(), 0.9 - 0.36 * depth, 0.006 + 0.018 * rng.random(), 0.95 - 0.6 * depth))
    for mid, half, radius, thick, strength in strokes:
        u = (np.mod(ang - mid + np.pi, 2 * np.pi) - np.pi) / half
        taper = np.clip(1 - np.abs(u) ** 1.7, 0, 1) ** 0.8
        centre = radius + 0.03 * u  # en spirale légère : les coups se croisent
        a = np.maximum(a, strength * ropilot.tex_edge(thick * taper - np.abs(r - centre), at=0.0, soft=0.008) * (taper > 0))
    return a * np.clip((0.985 - r) / 0.02, 0, 1)


PATHS = {
    "dash_cracks": ropilot.draw_texture("dash_cracks", cracks, size=512),
    "dash_dust": ropilot.draw_flipbook("dash_dust", dust, grid=4, fps=24),
    "dash_ring": ropilot.draw_texture("dash_ring", ring, size=512),
}
print(PATHS)
