"""Textures des variantes du décollage Sniper (Config/DashTiers, doc 07 §B2).

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\vfx\\dash_tier_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx, en blanc (teinté dans le jeu par la couleur de la lame) :
  - dash_arc.png : éclair brisé couché (le long de x), fin, doublé d'un second et de trois branches ; pour des Beam.
  - dash_flare.png : éclat d'anime, quatre branches fines dont l'horizontale très longue.
  - dash_pillar.png : colonne de lumière debout, cœur plein et filaments ; pour des Beam.
  - dash_pit.png : fond du cratère, noir, déchiqueté au bord (se teinte en sombre).
"""
import numpy as np
import ropilot


def seg(x, y, a, b):
    ax, ay = a
    dx, dy = b[0] - ax, b[1] - ay
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
    return np.hypot(x - ax - t * dx, y - ay - t * dy), t


def arc(size):
    x, y = ropilot.tex_coords(size)
    rng = np.random.default_rng(12)
    a = np.zeros(x.shape)

    def bolt(points, w0, w1, strength):
        nonlocal a
        n = len(points) - 1
        for i in range(n):
            d, t = seg(x, y, points[i], points[i + 1])
            w = w0 + (w1 - w0) * (i + t) / n
            core = ropilot.tex_edge(w - d, at=0.0, soft=0.012)
            halo = 0.42 * np.exp(-((d / (w * 2.6)) ** 2))
            a = np.maximum(a, strength * np.maximum(core, halo))

    def broken(p0, p1, sway, levels):
        # Milieu déplacé, encore et encore : grandes cassures puis petites
        pts = [np.array(p0, float), np.array(p1, float)]
        for _ in range(levels):
            out = [pts[0]]
            for q0, q1 in zip(pts[:-1], pts[1:]):
                side = np.array([-(q1 - q0)[1], (q1 - q0)[0]])
                side /= np.linalg.norm(side) + 1e-9
                out += [q0 + (q1 - q0) * (0.35 + 0.3 * rng.random()) + side * sway * (rng.random() * 2 - 1), q1]
            pts, sway = out, sway * 0.55
        return pts

    main = broken((-1.02, 0), (1.02, 0), 0.5, 5)
    bolt(main, 0.02, 0.02, 1.0)
    second = broken((-1.02, 0), (1.02, 0), 0.62, 5)
    bolt(second, 0.009, 0.009, 0.7)
    for k, way in ((9, 1), (20, -1), (25, 1)):
        p = main[k]
        bolt(broken(p, (p[0] + 0.34, np.clip(p[1] + way * 0.4, -0.8, 0.8)), 0.12, 3), 0.014, 0.003, 0.85)
    return np.clip(a, 0, 1) * np.clip((0.95 - np.abs(y)) / 0.15, 0, 1)


def flare(size):
    x, y = ropilot.tex_coords(size)
    def ray(u, v, length, width):
        taper = np.clip(1 - np.abs(u) / length, 0, 1)
        return ropilot.tex_edge(width * taper ** 1.6 - np.abs(v), at=0.0, soft=0.008) * (taper > 0)
    a = np.maximum(ray(x, y, 0.97, 0.05), ray(y, x, 0.6, 0.045))
    s = np.sqrt(0.5)
    u, v = (x + y) * s, (x - y) * s
    a = np.maximum(a, 0.8 * np.maximum(ray(u, v, 0.28, 0.035), ray(v, u, 0.28, 0.035)))
    r = np.hypot(x, y)
    a = np.maximum(a, ropilot.tex_edge(0.085 - r, at=0.0, soft=0.02))
    glow = 0.45 * np.exp(-((r / 0.2) ** 2)) + 0.3 * np.exp(-((y / 0.06) ** 2) - ((x / 0.5) ** 2))
    return np.clip(np.maximum(a, glow), 0, 1) * np.clip((0.99 - np.maximum(np.abs(x), np.abs(y))) / 0.05, 0, 1)


def pillar(size):
    # Debout : un Beam étire l'image dans sa hauteur (les bandes se suivent sans couture, along va de 0 à 1)
    x, y = ropilot.tex_coords(size)
    noise = ropilot.tex_noise(512, scale=5, octaves=4, seed=23)
    along = (y + 1) / 2
    fine = ropilot.tex_sample(noise, along, x * 2.4)
    edge = 0.62 + 0.3 * (ropilot.tex_sample(noise, along, np.sign(x) * 0.21 + 0.4) - 0.5)
    d = np.abs(x) / edge
    core = np.exp(-((d / 0.26) ** 4))
    streaks = np.clip(fine * 2.2 - 0.65, 0, 1) * np.clip(1 - d, 0, 1) ** 0.9
    halo = 0.35 * np.exp(-((d / 0.55) ** 2))
    a = np.maximum(np.maximum(core, 0.8 * streaks), halo)
    return np.clip(a, 0, 1) * np.clip((0.96 - np.abs(x)) / 0.4, 0, 1)


def pit(size):
    x, y = ropilot.tex_coords(size)
    r, ang = ropilot.tex_polar(x, y)
    rng = np.random.default_rng(4)
    n = 18
    knots = 0.62 + 0.26 * rng.random(n)
    u = (ang + np.pi) / (2 * np.pi) * n
    i = np.floor(u).astype(int) % n
    f = u - np.floor(u)
    edge = knots[i] * (1 - f) + knots[(i + 1) % n] * f  # bord en facettes
    deep = np.clip((edge - r) / 0.34, 0, 1) ** 0.6
    return np.clip(ropilot.tex_edge(edge - r, at=0.0, soft=0.01) * (0.45 + 0.55 * deep), 0, 1)


PATHS = {
    "dash_arc": ropilot.draw_texture("dash_arc", arc, size=512),
    "dash_flare": ropilot.draw_texture("dash_flare", flare, size=512),
    "dash_pillar": ropilot.draw_texture("dash_pillar", pillar, size=512),
    "dash_pit": ropilot.draw_texture("dash_pit", pit, size=512),
}
print(PATHS)
