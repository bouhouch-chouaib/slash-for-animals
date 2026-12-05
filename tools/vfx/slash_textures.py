"""Textures du slash des armes et de la traînée de ruée (entraînement) : doc 07 §1 E.

À lancer dans Blender (Ropilot : ropilot_blender_run_python) :
    exec(open(REPO + r"\\tools\\vfx\\slash_textures.py", encoding="utf-8").read())
Écrit dans ropilot.FILES_DIR/vfx :
  - slash_gray.png / slash_violet.png : traînée de la lame (Trail, TextureMode Stretch).
        x : tête (contre la lame) à gauche -> queue à droite ; y : bas = garde, haut = pointe.
        Faisceau de filaments : cœur blanc côté pointe, nuances vers la garde, ombres sombres
        au bord intérieur, queue qui s'effiloche. Déjà en couleur (Trail.Color reste blanc) :
        gris (blanc / gris / noir) en normal, violet (blanc / rose / violet / prune) pendant le x2.
  - crescent_gray / crescent_violet .flipbook.png : croissant de coupe à l'impact (4x4, se trace en
        ~1/3 de la vie, puis s'efface depuis sa base en s'effilochant). Il tourne dans le sens
        anti-horaire, de la queue (-150°) à la tête (40°) ; sa partie la plus épaisse est vers -55°, à
        mi-rayon (Config/Choreo.Slash.Crescent : MidDegrees, MidRadius).
  - dash_strands.png : faisceau de filaments clairs de la traînée de ruée (blanc, teinté par Trail.Color).
  - dash_glow.png : halo doux sous les filaments (teinté : gris clair en normal, bleu au x2).
  - sparkle.png : étincelle à quatre branches semée derrière la ruée.
"""
import numpy as np
import ropilot

SIZE = 512

# Palettes : valeur 0 (ombre) -> 1 (cœur blanc)
GRAY = [(0.0, "#16181F"), (0.3, "#4E535E"), (0.6, "#A9AFBA"), (0.85, "#E9ECF1"), (1.0, "#FFFFFF")]
VIOLET = [(0.0, "#22063F"), (0.28, "#5A1AAE"), (0.5, "#9B3BF5"), (0.7, "#E07BFF"), (0.86, "#FFD3FF"), (1.0, "#FFFFFF")]


def hex_rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def colorize(value, palette):
    stops = np.array([p for p, _ in palette])
    cols = np.array([hex_rgb(c) for _, c in palette])
    v = np.clip(value, 0.0, 1.0)
    return np.stack([np.interp(v, stops, cols[:, i]) for i in range(3)], axis=-1)


class Paint:
    """Couches empilées : alpha et valeur (gris de la palette) mélangés par-dessus."""

    def __init__(self, shape):
        self.a = np.zeros(shape)
        self.v = np.zeros(shape)

    def over(self, alpha, value):
        alpha = np.clip(alpha, 0.0, 1.0)
        total = alpha + self.a * (1.0 - alpha)
        safe = np.where(total > 1e-5, total, 1.0)
        self.v = np.where(total > 1e-5, (value * alpha + self.v * self.a * (1.0 - alpha)) / safe, self.v)
        self.a = total

    def rgba(self, palette):
        rgb = colorize(self.v, palette)
        return np.dstack([rgb, self.a])


# ---------------- Traînée de lame ----------------

def slash_layers(size):
    """Alpha et valeur du ruban de lame (sans couleur), mêmes formes pour les deux palettes."""
    x, y = ropilot.tex_coords(size)
    rng = np.random.default_rng(21)
    p = Paint(x.shape)
    tip = (y + 1.0) / 2.0  # 0 garde -> 1 pointe

    # Fond : voile qui bouche les trous entre filaments, plus dense côté pointe
    noise = ropilot.tex_noise(size, scale=6, octaves=3, seed=4)
    stretch = ropilot.tex_sample(noise, (x + 1) * 0.12, (y + 1) * 1.5)
    veil = np.clip(tip * 1.8 - 0.55, 0, 1) * np.clip((0.75 - x) / 1.2, 0, 1) * (0.45 + 0.5 * stretch)
    veil *= np.clip((0.97 - y) / 0.08, 0, 1)
    p.over(veil * 0.95, 0.28 + 0.4 * tip)

    # Filaments : du plus sombre au plus clair (les clairs passent dessus)
    strands = []
    for _ in range(70):
        cy = -0.45 + 1.33 * rng.random() ** 0.8  # plus nombreux vers la pointe
        t = (cy + 1) / 2
        head = -1.05 + 0.15 * rng.random()
        tail = -0.45 + (0.6 + 0.9 * t) * (0.45 + 0.55 * rng.random())
        thick = 0.018 + 0.06 * rng.random() * (0.4 + t)
        value = 0.18 + 0.75 * t ** 1.3 + 0.25 * (rng.random() - 0.5)
        if rng.random() < 0.22:
            value = 0.03 + 0.12 * rng.random()  # ombre (noir / prune)
        bend = (rng.random() - 0.5) * 0.08
        strands.append((value, cy, head, tail, thick, bend))
    strands.sort(key=lambda s: s[0])
    for value, cy, head, tail, thick, bend in strands:
        path = ropilot.tex_curve([(head, cy), ((head + tail) / 2, cy + bend), (tail, cy - bend * 0.5)])
        line = ropilot.tex_stroke(x, y, path, width=lambda u, w=thick: w * (1.0 - u) ** 0.6 + 0.004)
        p.over(ropilot.tex_edge(line, at=0.0, soft=0.008), np.clip(value, 0, 1))

    # Ombre au bord intérieur (vers la garde) : quelques traits sombres épais
    for cy, tail in ((-0.3, 0.05), (-0.18, -0.25), (-0.4, -0.35)):
        path = ropilot.tex_curve([(-1.05, cy), (tail, cy + 0.03)])
        line = ropilot.tex_stroke(x, y, path, width=lambda u: 0.07 * (1.0 - u) ** 0.8 + 0.004)
        p.over(ropilot.tex_edge(line, at=0.0, soft=0.01) * 0.9, 0.04)

    # Cœur blanc côté pointe, long, effilé
    core = ropilot.tex_curve([(-1.05, 0.7), (0.0, 0.72), (0.85, 0.66)])
    line = ropilot.tex_stroke(x, y, core, width=lambda u: 0.16 * (1.0 - u) ** 1.2 + 0.006)
    p.over(ropilot.tex_edge(line, at=0.0, soft=0.02), 1.0)
    edge = ropilot.tex_curve([(-1.05, 0.86), (0.5, 0.84)])
    line = ropilot.tex_stroke(x, y, edge, width=lambda u: 0.035 * (1.0 - u) + 0.004)
    p.over(ropilot.tex_edge(line, at=0.0, soft=0.01), 0.97)

    # Queue qui s'effiloche, tête sans bord dur
    frayed = ropilot.tex_sample(noise, (x + 1) * 0.5, (y + 1) * 3.0)
    fade = np.clip((0.95 - x) / 0.7, 0, 1) * np.clip((x + 1.0) / 0.06, 0, 1)
    fade *= np.clip(1.6 - (x + 1) * 0.55 + (frayed - 0.5) * 1.2, 0, 1)
    p.a *= fade
    return p


def slash(palette):
    return lambda size: slash_layers(size).rgba(palette)


# ---------------- Croissant d'impact ----------------

A0, A1 = np.radians(-150), np.radians(40)  # de la queue à la tête du croissant


def crescent(palette):
    noise = ropilot.tex_noise(256, scale=5, octaves=3, seed=12)

    def frame(t, size):
        x, y = ropilot.tex_coords(size)
        r, ang = ropilot.tex_polar(x, y)
        ang = np.where(ang < A0 - 0.6, ang + 2 * np.pi, ang)
        u = (ang - A0) / (A1 - A0)  # 0 queue -> 1 tête
        head = 0.2 + 0.85 * ropilot.tex_ease(min(1.0, t / 0.28), 2.5)
        tail = ropilot.tex_ease(max(0.0, (t - 0.4) / 0.6), 1.4) * 1.05
        radius = 0.7 + 0.06 * t
        width = (0.42 - 0.18 * t) * np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** 0.7
        inner = radius - width
        q = np.clip((r - inner) / np.maximum(width, 1e-3), -1, 2)  # 0 bord intérieur -> 1 bord extérieur
        inside = (q >= 0) & (q <= 1) & (u >= tail) & (u <= head)
        fibers = ropilot.tex_sample(noise, u * 0.9, r * 4.0)
        value = np.where(q > 0.8, 1.0, 0.03 + 0.95 * np.clip(q / 0.8, 0, 1) ** 2.2 + 0.45 * (fibers - 0.5))
        # Filaments qui dépassent du bord intérieur, s'effilochent avec le temps
        alpha = inside.astype(float)
        soft_edges = np.clip((head - u) / 0.05, 0, 1) * np.clip((u - tail) / 0.12, 0, 1)
        alpha *= soft_edges * np.clip(q / 0.12, 0, 1) * np.clip((1 - q) / 0.04, 0, 1)
        alpha *= np.clip((fibers - (0.15 + 0.6 * t * t)) * 4 + 0.5 + q * 0.6, 0, 1)
        p = Paint(x.shape)
        p.over(alpha, value)
        return p.rgba(palette)

    return frame


# ---------------- Traînée de ruée ----------------

def dash_strands(size):
    """Quatre ou cinq filaments ondulés, très clairs, qui s'amincissent et se défont vers la queue."""
    x, y = ropilot.tex_coords(size)
    rng = np.random.default_rng(5)
    p = Paint(x.shape)
    for i, cy in enumerate(np.linspace(-0.55, 0.55, 5)):
        amp = 0.05 + 0.06 * rng.random()
        ph = rng.random() * 6.28
        pts = [(xx, cy * (1.0 - 0.35 * (xx + 1) / 2) + amp * np.sin(ph + xx * 3.2)) for xx in np.linspace(-1.05, 0.95, 9)]
        thick = 0.07 + 0.05 * rng.random() if i % 2 == 0 else 0.04
        line = ropilot.tex_stroke(x, y, ropilot.tex_curve(pts), width=lambda u, w=thick: w * (1.0 - u) ** 0.9 + 0.005)
        p.over(ropilot.tex_edge(line, at=0.0, soft=0.03), 1.0)
    noise = ropilot.tex_noise(size, scale=5, octaves=3, seed=6)
    frayed = ropilot.tex_sample(noise, (x + 1) * 0.6, (y + 1) * 2.0)
    p.a *= np.clip((0.95 - x) / 0.8, 0, 1) * np.clip(1.5 - (x + 1) * 0.6 + (frayed - 0.5), 0, 1)
    p.a *= np.clip((x + 1.0) / 0.05, 0, 1)
    return p.a


def dash_glow(size):
    x, y = ropilot.tex_coords(size)
    across = np.exp(-(y / 0.42) ** 2)
    along = np.clip((0.95 - x) / 1.2, 0, 1) ** 1.3 * np.clip((x + 1.0) / 0.08, 0, 1)
    return across * along


def sparkle(size):
    x, y = ropilot.tex_coords(size)
    ax, ay = np.abs(x), np.abs(y)
    arms = np.maximum(np.clip(1 - (ay / 0.07 + ax), 0, 1), np.clip(1 - (ax / 0.07 + ay), 0, 1))
    r = np.sqrt(x * x + y * y)
    return np.clip(arms ** 1.5 + np.exp(-(r / 0.16) ** 2), 0, 1)


PATHS = {
    "slash_gray": ropilot.draw_texture("slash_gray", slash(GRAY), size=SIZE),
    "slash_violet": ropilot.draw_texture("slash_violet", slash(VIOLET), size=SIZE),
    "crescent_gray": ropilot.draw_flipbook("crescent_gray", crescent(GRAY), grid=4, fps=40),
    "crescent_violet": ropilot.draw_flipbook("crescent_violet", crescent(VIOLET), grid=4, fps=40),
    "dash_strands": ropilot.draw_texture("dash_strands", dash_strands, size=SIZE),
    "dash_glow": ropilot.draw_texture("dash_glow", dash_glow, size=256),
    "sparkle": ropilot.draw_texture("sparkle", sparkle, size=128),
}
print(PATHS)
