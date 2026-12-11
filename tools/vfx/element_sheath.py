"""Nappe d'un élément autour d'une lame (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_sheath.py water <dossier de sortie>

L'eau n'est pas dessinée, sa trajectoire est calculée : de fines nappes sont éjectées des bords de la lame,
emportées par le courant (de la garde vers la pointe), puis retombent dessus. Chaque grain suit la même
loi ; plis, doigts et gouttes sont donc d'un seul mouvement. C'est ce qui manquait aux couches séparées
(rubans + gerbes + gouttes), refusées le 10 déc. Tout se répète au bout de LOOP secondes : boucle exacte.

Sortie : <élément>_sheath_1.png à _5.png, planches de 1024 px, 2 colonnes x 4 lignes = 40 images de
512 x 256 px. La lame est horizontale au milieu de la case, garde à gauche, pointe à droite, et
toute droite : c'est le jeu qui courbe la nappe (Bend). Échelle et cadence à recopier dans
Config/BladeAuras (Sheath). La glace est dans element_ice.py (elle reprend `pack`).
"""
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

COLS, ROWS, SHEETS = 2, 4, 5
FRAMES = COLS * ROWS * SHEETS
CELL_W, CELL_H, OVER = 512, 256, 2
LOOP = 40 / 24  # secondes
GUARD, TIP = 0.85, 4.75  # Lame des Marées, studs depuis la prise
LEFT, WIDTH = 0.5, 4.8  # bord gauche de la case, et sa largeur (studs)
PX = WIDTH / (CELL_W * OVER)  # studs par pixel de calcul
HEIGHT = CELL_H * OVER * PX

FLOW = 2.6  # vitesse du courant (studs/s)
PULL = 7.4  # rappel vers la lame (studs/s²)


def blade_half(s):
    """Demi-largeur de la lame vue à plat : l'eau part de ses bords, pas de son axe."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return (0.22 - 0.045 * t) * np.clip(1 - np.clip((t - 0.86) / 0.14, 0, 1) ** 1.7, 0, 1) ** 0.65


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k[..., None]


def wavy(rng, x, period, waves):
    """Somme de sinus, périodique en x, d'amplitude totale 1 environ."""
    total = np.zeros_like(x, dtype=float)
    for k in waves:
        total += rng.uniform(0.6, 1) * np.sin(2 * np.pi * (k * x / period + rng.uniform()))
    return total / len(waves) ** 0.5


class Sheet:
    """Une nappe éjectée : naît le long d'un bord pendant `span` secondes, monte, verse, retombe."""

    def __init__(self, rng, side, start, at, tall, span):
        nb, nh = 620, 170
        self.side, self.start = side, start
        q = (np.arange(nb) + rng.uniform(0, 1, nb)) / nb
        h = (np.arange(nh) + 0.5) / nh
        self.q, self.h = np.meshgrid(q, h, indexing="ij")
        self.birth = self.q * span
        speed = np.sqrt(2 * PULL * tall)
        # Doigts : quelques pics de vitesse le long de la nappe, inégaux
        self.peaks = []
        crown = np.zeros(nb)
        count = int(round(3 + 3 * tall / 0.7))
        for k in range(count):
            c = (k + rng.uniform(0.2, 0.8)) / count
            w, a = rng.uniform(0.018, 0.034), rng.uniform(0.08, 0.32)
            crown += a * np.exp(-(((q - c) / w) ** 2))
            self.peaks.append((c, a))
        body = np.sin(np.pi * np.clip(q, 0, 1)) ** 0.75
        ripple = 0.06 * np.sin(2 * np.pi * (3.3 * q + rng.uniform()))
        self.envelope = lambda c: np.sin(np.pi * c) ** 0.75
        self.up = (speed * body * (0.82 + ripple + crown))[:, None] * self.h**0.8
        # Le haut de la nappe va plus vite que son pied : la crête verse vers la pointe
        self.lean = rng.uniform(0.5, 1.1)
        self.along = FLOW * (1 - 0.35 * np.exp(-self.h * 5)) + self.lean * self.h**1.6
        self.root = at + FLOW * 0.42 * self.birth
        # Fils : la matière est plus épaisse par endroits, et ces plis voyagent avec elle
        thread = 1 + 0.75 * np.sin(2 * np.pi * (9 * self.q + 0.6 * self.h + rng.uniform())) * np.sin(2 * np.pi * (4 * self.q + rng.uniform()))
        self.weight = thread * (0.55 + 1.5 * smooth(0.9, 1, self.h) + 0.7 * np.exp(-self.h * 5)) * smooth(0, 0.06, self.q) * smooth(1, 0.94, self.q)
        self.weight *= span * np.sqrt(tall) / (nb * nh)
        # Gouttes : arrachées au bout des doigts, un peu plus rapides que lui
        self.drops = []
        for c, a in self.peaks:
            for k in range(rng.integers(1, 3)):
                f = 1.02 + 0.07 * k + rng.uniform(0, 0.04)
                self.drops.append(
                    dict(
                        birth=c * span + rng.uniform(-0.02, 0.02),
                        up=speed * self.envelope(c) * (0.82 + a) * f,
                        along=FLOW + self.lean * rng.uniform(0.7, 1.1) + rng.uniform(-0.2, 0.2),
                        root=at + FLOW * 0.42 * c * span,
                        r=rng.choice([0.018, 0.026, 0.034, 0.052]) * (1 - 0.25 * k),
                    )
                )
        self.life = 1.25

    def points(self, t):
        for turn in (0, LOOP, 2 * LOOP):  # les vagues du tour précédent vivent encore
            age = t + turn - self.start - self.birth
            s = self.root + self.along * age
            n = self.up * age - 0.5 * PULL * age * age
            # Une fois retombée, l'eau se refond dans le film de la lame
            keep = (age > 0) & (n > -0.02)
            yield s[keep], self.side * (blade_half(s[keep]) * 0.85 + n[keep]), (self.weight * smooth(0, 0.05, age))[keep]

    def balls(self, t):
        for turn in (0, LOOP, 2 * LOOP):
            for d in self.drops:
                age = t + turn - self.start - d["birth"]
                if 0.1 < age < 0.8:
                    n = d["up"] * age - 0.5 * PULL * age * age
                    if n > 0.1:
                        s = d["root"] + d["along"] * age
                        yield s, self.side * (blade_half(np.array(s)) * 0.85 + n), d["r"] * smooth(0.1, 0.2, age) * smooth(0.8, 0.45, age)


def water_scene():
    rng = np.random.default_rng(12)
    # Côté, départ (part de la boucle), endroit, hauteur, durée d'éjection
    plan = [
        (1, 0.00, 0.95, 0.66, 0.50),
        (-1, 0.24, 1.00, 0.52, 0.44),
        (1, 0.34, 1.85, 0.46, 0.42),
        (-1, 0.55, 1.75, 0.60, 0.48),
        (1, 0.66, 1.20, 0.42, 0.40),
        (-1, 0.84, 1.10, 0.38, 0.38),
        (1, 0.82, 2.50, 0.36, 0.34),
        (-1, 0.12, 2.45, 0.32, 0.32),
    ]
    return [Sheet(rng, side, start * LOOP, at, 1.32 * tall, 1.1 * span) for side, start, at, tall, span in plan]


SCENE = None
GRID_S, GRID_N = np.meshgrid(LEFT + (np.arange(CELL_W * OVER) + 0.5) * PX, HEIGHT / 2 - (np.arange(CELL_H * OVER) + 0.5) * PX)


def splat(image, s, n, w):
    x, y = (s - LEFT) / PX - 0.5, (HEIGHT / 2 - n) / PX - 0.5
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - ix, y - iy
    for dx, dy, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        a, b = ix + dx, iy + dy
        ok = (a >= 0) & (a < image.shape[1]) & (b >= 0) & (b < image.shape[0])
        image += np.bincount(b[ok] * image.shape[1] + a[ok], (w * k)[ok], image.size).reshape(image.shape)


def film(t):
    """Film d'eau qui court sur la lame : ses bords ondulent à la vitesse du courant."""
    rng = np.random.default_rng(3)
    u = (GRID_S - GUARD) / (TIP - GUARD)
    x, period = GRID_S - FLOW * t, FLOW * LOOP
    half = blade_half(GRID_S) + np.maximum(0.015, 0.11 + 0.08 * wavy(rng, x, period, (3, 5, 8))) * smooth(-0.05, 0.08, u) * (1 - 0.6 * smooth(0.45, 1, u))
    half2 = blade_half(GRID_S) + np.maximum(0.015, 0.11 + 0.08 * wavy(rng, x, period, (2, 5, 7))) * smooth(-0.05, 0.08, u) * (1 - 0.6 * smooth(0.45, 1, u))
    edge = np.where(GRID_N > 0, half, half2)
    body = smooth(0, 0.07, edge - np.abs(GRID_N)) * smooth(-0.04, 0.02, u) * smooth(1.03, 0.98, u)
    bend = GRID_N / 0.3 + 0.35 * wavy(rng, x, period, (2, 3))
    thread = 0.5 + 0.5 * np.sin(2 * np.pi * (1.3 * bend + 0.5 * wavy(rng, x, period, (1, 3, 4))))
    return body * (0.55 + 0.75 * thread**3)


def water(t):
    global SCENE
    SCENE = SCENE or water_scene()
    thick = np.zeros(GRID_S.shape)
    for sheet in SCENE:
        for s, n, w in sheet.points(t):
            splat(thick, s, n, w)
    thick = thick / (PX * PX) * 1.55
    tight = gaussian_filter(thick, 0.011 / PX) + film(t) * 0.55
    loose = gaussian_filter(thick, 0.02 / PX) + film(t) * 0.55
    field = loose / 0.15 - 1  # positif dans l'eau
    shine, ball = np.zeros(GRID_S.shape), np.zeros(GRID_S.shape)
    for sheet in SCENE:
        for s, n, r in sheet.balls(t):
            if r < 0.006:
                continue
            away = np.hypot(GRID_S - s, GRID_N - n)
            field = np.maximum(field, (r - away) / 0.02)
            ball = np.maximum(ball, smooth(r + 0.01, r - 0.01, away))
            shine = np.maximum(shine, np.exp(-((np.hypot(GRID_S - s + r * 0.3, GRID_N - n - r * 0.35) / (r * 0.33)) ** 2)))
    inside = field > 0
    depth = distance_transform_edt(inside) * PX
    alpha = smooth(-0.12, 0.12, field)

    # Lumière : l'épaisseur fait le relief, éclairé d'en haut
    gy, gx = np.gradient(gaussian_filter(np.minimum(tight, 1.6), 0.008 / PX))
    light = np.clip((gy * 0.85 + gx * 0.35) / PX * 0.028, -1, 1)
    body = smooth(0.1, 0.9, tight)
    col = np.broadcast_to(rgb("#35B6FF"), inside.shape + (3,)) * 1.0
    col = mix(col, rgb("#1480FF"), body)
    col = mix(col, rgb("#0B45DC"), smooth(0.7, 1.7, tight) * 0.8)
    col = mix(col, rgb("#0A3CC8"), np.clip(-light, 0, 1) * 0.7)
    col = mix(col, rgb("#A8ECFF"), smooth(0.15, 0.75, light) * 0.95)
    rim = (1 - smooth(0.009, 0.024, depth)) * (1 - 0.65 * ball)
    col = mix(col, rgb("#4CC0FF"), ball * 0.8)
    col = mix(col, rgb("#DDF8FF"), rim)
    col = mix(col, rgb("#FFFFFF"), shine)
    # Mince = translucide, épais ou bordé = presque opaque
    solid = np.maximum.reduce([0.66 + 0.26 * body, rim * 0.97, ball * 0.9, smooth(0.15, 0.75, light) * 0.92, shine])
    return np.dstack([np.clip(col, 0, 1), np.clip(alpha * solid, 0, 1)])


ELEMENTS = {"water": water}


def render(draw, t):
    img = draw(t)
    # Les bords de la case restent vides
    x = np.minimum(GRID_S - LEFT, LEFT + WIDTH - GRID_S)
    y = HEIGHT / 2 - np.abs(GRID_N)
    img[..., 3] *= smooth(0.01, 0.06, np.minimum(x, y))
    pre = img.copy()
    pre[..., :3] *= pre[..., 3:]
    pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 4).mean((1, 3))
    # Couleur claire aussi sous les pixels vides : pas de liseré sombre au filtrage
    color = np.where(pre[..., 3:] > 1e-3, pre[..., :3] / np.maximum(pre[..., 3:], 1e-3), rgb("#DDF8FF"))
    return np.dstack([color, pre[..., 3]])


def pack(frames, name, folder, empty):
    """Range les images (hauteur x largeur x 4, de 0 à 1) en planches de 1024 px. `empty` :
    couleur sous les pixels vides, pour qu'aucun liseré sombre n'apparaisse au filtrage."""
    high, wide = frames[0].shape[:2]
    cols, rows = 1024 // wide, 1024 // high
    per = cols * rows
    for sheet in range(-(-len(frames) // per)):
        out = np.zeros((1024, 1024, 4))
        out[..., :3] = rgb(empty)
        for k, frame in enumerate(frames[sheet * per : (sheet + 1) * per]):
            y, x = k // cols * high, k % cols * wide
            out[y : y + high, x : x + wide] = frame
        path = f"{folder}/{name}_sheath_{sheet + 1}.png"
        Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(path)
        print(path)


def main(name, folder):
    pack([render(ELEMENTS[name], i / FRAMES * LOOP) for i in range(FRAMES)], name, folder, "#DDF8FF")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
