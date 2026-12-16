"""Souffle des Ailes du Paradis (doc 07 §3 bis) : UN SEUL dessin animé en boucle, en deux calques.

    python tools/vfx/element_heaven.py <dossier de sortie> [images]

Un seul courant monte en spirale du pommeau à la pointe et emporte tout : des rubans de lumière dorée en
croissants, des étoiles à quatre branches qui scintillent, des plumes blanches qui tournoient, une poussière d'or.
Une fois par boucle les étoiles serties s'allument l'une après l'autre, puis la pointe.

Tout est placé en 3D autour de l'épée, puis rangé dans deux calques : `heaven` derrière la lame, `heaven_over` devant
elle (`Over` dans Config/BladeAuras). Garde à gauche, pointe à droite, haut vers le ciel (`Rise`).
Sortie : heaven_sheath_N.png et heaven_over_sheath_N.png : 2 colonnes x 4 lignes, 48 images de 512 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 16
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 256, 2
LEFT, WIDTH = -1.4, 9.4
GUARD, TIP = 1.45, 6.5  # la lame (studs depuis la prise)
GEMS = [(1.28, 0.2), (3.8, 0.75), (5.3, 1.05), (TIP, 1.35)]  # étoiles serties : place, instant où elles s'allument

LIGHT = [(0.0, "#C8700A"), (0.25, "#F0A018"), (0.5, "#FFC93A"), (0.72, "#FFE88C"), (0.9, "#FFFBE2"), (1.0, "#FFFFFF")]

# Rubans : départ (s), durée du trajet (s), angle, tours, rayon, largeur, longueur de traîne (part du trajet), force
RIBBONS = [
    (0.0, 2.7, 0.2, 2.3, 1.0, 0.2, 0.34, 1.0),
    (1.0, 2.7, 2.3, 2.3, 1.08, 0.2, 0.34, 1.0),
    (2.0, 2.7, 4.4, 2.3, 0.94, 0.2, 0.34, 1.0),
    (0.55, 2.3, 3.6, 2.6, 1.32, 0.07, 0.4, 0.6),
    (1.55, 2.3, 5.7, 2.6, 1.22, 0.07, 0.4, 0.6),
    (2.55, 2.3, 1.5, 2.6, 1.4, 0.07, 0.4, 0.6),
]  # fmt: skip
THREADS, STEPS = 60, 1500
TILT = 0.34  # la spirale est vue d'un peu au-dessus : ses tours s'ouvrent en ellipses


def blade_half(s):
    """Demi-largeur de la lame (heaven_half dans tools/blades/designs.py)."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    body = 0.42 + 0.085 * np.sin(np.pi * np.minimum(t, 0.74) / 0.74 * 0.82)
    return body * np.maximum(0, 1 - (np.maximum(t - 0.74, 0) / 0.26) ** 1.45) ** 0.9


def swell(s):
    """Rayon du courant le long de l'épée : serré au pommeau, ouvert à la garde, refermé sur la pointe."""
    return np.interp(s, [-1.3, -0.4, 0.8, 2.2, 4.0, 5.6, 6.7, 7.6], [0.45, 0.8, 1.15, 1.3, 1.05, 0.9, 0.6, 0.3])


def place(s, angle, far):
    """Point du courant : (s à l'écran, n à l'écran, profondeur de -1 derrière à 1 devant)."""
    r = swell(s) * far
    return s + TILT * r * np.cos(angle), r * np.sin(angle), np.cos(angle)


class Heaven:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        self.sway = Noise(8, 16, 6)
        rng = np.random.default_rng(31)
        self.stars = [
            dict(birth=rng.uniform(0, LOOP), life=rng.uniform(0.7, 1.3), s=rng.uniform(-0.9, 6.9), a=rng.uniform(0, 6.28), far=rng.uniform(0.7, 1.5),
                 r=rng.choice([0.15, 0.21, 0.31, 0.48], p=[0.38, 0.3, 0.2, 0.12]), beat=rng.uniform(5, 9))
            for _ in range(84)
        ]  # fmt: skip
        self.dust = [
            dict(birth=rng.uniform(0, LOOP), life=rng.uniform(0.7, 1.7), s=rng.uniform(-1.1, 6.6), a=rng.uniform(0, 6.28), far=rng.uniform(0.35, 1.5),
                 r=rng.choice([0.014, 0.02, 0.03]), beat=rng.uniform(6, 14))
            for _ in range(170)
        ]  # fmt: skip
        self.feathers = [
            dict(birth=LOOP * k / 11 + rng.uniform(-0.1, 0.1), s=[0.2, 3.6, 1.6, 5.0, -0.5, 2.8, 4.4, 1.0, 5.4, 2.2, 3.2][k], a=k * 2.4 + 0.6, far=rng.uniform(1.05, 1.45),
                 long=rng.uniform(0.55, 0.85), turn=rng.uniform(0, 6.28), spin=rng.choice([-1, 1]) * rng.uniform(0.5, 1.1), flip=rng.uniform(0, 6.28))
            for k in range(11)
        ]  # fmt: skip

    # --- Deux calques, peints du fond vers l'avant ----------------------------------------------

    def over(self, color, a, depth, view=None):
        """Peint dans le calque de devant ou de derrière ; `depth` passe de l'un à l'autre en fondu autour de 0."""
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        front = smooth(-0.12, 0.12, depth)
        for layer, part in ((self.back, 1 - front), (self.front, front)):
            if np.max(part) <= 0:
                continue
            k = np.clip(a * part, 0, 1)
            layer[0][view] = color * k[..., None] + layer[0][view] * (1 - k[..., None])
            layer[1][view] = k + layer[1][view] * (1 - k)

    def box(self, x, y, r):
        c0, c1 = int((x - r - LEFT) / self.px), int((x + r - LEFT) / self.px) + 1
        r0, r1 = int((self.high / 2 - y - r) / self.px), int((self.high / 2 - y + r) / self.px) + 1
        c0, r0 = max(c0, 0), max(r0, 0)
        return np.s_[r0:r1, c0:c1] if c1 > c0 and r1 > r0 and c0 < self.S.shape[1] and r0 < self.S.shape[0] else None

    def star(self, x, y, r, shown, depth):
        """Étoile à quatre branches très fines, cœur blanc, lueur ambrée."""
        view = self.box(x, y, r * 1.7)
        if not view or shown <= 0.01:
            return
        dx, dy = np.abs(self.S[view] - x) / r, np.abs(self.N[view] - y) / r
        far = np.hypot(dx, dy)
        self.over("#F09A12", np.exp(-((far / 0.5) ** 2)) * 0.5 * shown, depth, view)
        arms = np.sqrt(dx) + np.sqrt(dy)
        self.over("#FFC12E", smooth(1.16, 0.9, arms) * shown, depth, view)
        self.over("#FFFCE8", smooth(1.0, 0.78, arms) * shown, depth, view)

    def ribbon(self, spec, t):
        birth, span, angle, turns, far, wide, tail, power = spec
        old = (t - birth) % LOOP
        head = old / span * (1 + tail)
        if head >= 1 + tail:
            return None
        p = np.linspace(max(head - tail, 0), min(head, 1), STEPS)
        back = (head - p) / tail  # 0 à l'avant, 1 au bout de la traîne
        s = -1.0 + 8.0 * p
        x, y, deep = place(s, angle + 2 * np.pi * turns * p, far * (1 + 0.1 * self.sway(birth * 5, p * 3)))
        step = np.hypot(np.gradient(x), np.gradient(y))
        # Un croissant : plein au premier tiers, effilé aux deux bouts ; plus large devant que derrière
        body = smooth(0, 0.22, back) * (1 - smooth(0.22, 1, back)) ** 0.8 * smooth(0, 0.08, p) * smooth(1, 0.86, p)
        open_ = wide * body * (0.75 + 0.35 * deep)
        o = np.linspace(-1, 1, THREADS)[:, None]
        lit = power * (0.3 + 2.0 * smooth(0.05, 0.95, o) ** 3 + 0.5 * smooth(-0.8, -1, o)) * body**0.4 * (0.7 + 0.3 * smooth(-0.6, 0.5, deep)) * step / self.px
        # Le ruban s'étale le long de l'épée : mince de côté, plein de face
        xs, ys = x + o * open_, np.broadcast_to(y, (THREADS, STEPS)) + o * open_ * 0.12
        return [np.broadcast_to(a, (THREADS, STEPS)).ravel() for a in (xs, ys, lit * np.maximum(open_, 0.012) / self.px / THREADS * 2.4, deep)]

    def feather(self, f, t):
        old = (t - f["birth"]) % LOOP
        life = 2.5
        if old > life:
            return
        x = old / life
        shown = float(smooth(0, 0.16, x) * smooth(1, 0.8, x))
        sx, sy, deep = place(f["s"] + 0.75 * old, f["a"] + 1.5 * old, f["far"])
        turn = f["turn"] + f["spin"] * old
        long = f["long"] * (1 + 0.12 * deep)
        view = self.box(sx, sy, long * 0.85)
        if not view:
            return
        dx, dy = self.S[view] - sx, self.N[view] - sy
        u = (dx * np.cos(turn) + dy * np.sin(turn)) / long + 0.5  # 0 à la hampe, 1 à la pointe
        lean = np.cos(f["flip"] + 2.2 * old)
        lean = (0.45 + 0.55 * abs(lean)) * (1 if lean >= 0 else -1)  # elle pivote : plus étroite, jamais un trait
        v = (-dx * np.sin(turn) + dy * np.cos(turn)) / long / lean - 0.34 * (u - 0.5) ** 2 + 0.05
        edge = 0.175 * smooth(0.1, 0.34, u) * np.sqrt(np.clip(1 - np.clip((u - 0.34) / 0.66, 0, 1) ** 1.8, 0, 1))
        edge = edge * (1 - 0.16 * (np.abs(((u * 7 + np.abs(v) * 5) % 1) - 0.5) * 2) ** 3)  # barbes
        soft = 1.3 * self.px / long
        vane = smooth(soft, -soft, np.abs(v) - edge) * (u > 0.08) * (u < 1)
        quill = smooth(0.014 + soft, 0.014 - soft, np.abs(v)) * smooth(-0.02, 0.02, u) * smooth(0.9, 0.8, u)
        glow = np.exp(-(np.clip(np.abs(v) - edge, 0, 9) / 0.1) ** 2) * np.exp(-((np.clip(np.abs(u - 0.5) - 0.42, 0, 9) / 0.12) ** 2))
        self.over("#F2A41E", 0.5 * glow * shown, deep, view)
        shade = smooth(-0.12, 0.1, v)[..., None]
        color = rgb("#CFC8EE") * (1 - shade) + rgb("#FFFFFF") * shade
        self.over(color, vane * shown, deep, view)
        self.over("#FFD564", quill * shown, deep, view)

    def draw(self, t):
        shape = self.S.shape
        self.back, self.front = ([np.zeros(shape + (3,)), np.zeros(shape)] for _ in range(2))

        # Lueur de l'épée : or, puis blanc chaud au ras de la lame
        half = blade_half(self.S)
        inside = np.clip(np.maximum(GUARD - 0.5 - self.S, self.S - TIP), 0, 9)
        out = np.hypot(inside, np.clip(np.abs(self.N) - half, 0, 9))
        breath = 1 + 0.1 * np.sin(2 * np.pi * t / LOOP)
        # Presque rien sur la lame elle-même : son plan passe parfois devant elle et la voilerait
        bare = 0.12 + 0.88 * smooth(0.0, 0.05, out)
        self.over("#FFB31F", 0.5 * bare * np.exp(-((out / (0.42 * breath)) ** 2)), -1.0)
        self.over("#FFE694", 0.75 * bare * np.exp(-((out / (0.15 * breath)) ** 2)), -1.0)

        # Rubans, calque par calque
        light = [np.zeros(shape), np.zeros(shape)]
        for spec in RIBBONS:
            points = self.ribbon(spec, t)
            if points is None:
                continue
            s, n, lit, deep = points
            x, y = (s - LEFT) / self.px - 0.5, (self.high / 2 - n) / self.px - 0.5
            x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
            front = smooth(-0.12, 0.12, deep)
            for dx in (0, 1):
                for dy in (0, 1):
                    w = lit * (1 - np.abs(x - x0 - dx)) * (1 - np.abs(y - y0 - dy))
                    ok = (x0 + dx >= 0) & (x0 + dx < shape[1]) & (y0 + dy >= 0) & (y0 + dy < shape[0])
                    cells = (y0[ok] + dy) * shape[1] + x0[ok] + dx
                    for k, part in ((0, 1 - front), (1, front)):
                        light[k] += np.bincount(cells, (w * part)[ok], light[k].size).reshape(shape)
        for k, depth in ((0, -1.0), (1, 1.0)):
            fine, soft, wide = (gaussian_filter(light[k], r) for r in (1.3, 6, 16))
            self.over("#EE9410", np.clip(1 - np.exp(-wide * 1.6), 0, 0.5), depth)
            self.over("#FFB01E", np.clip(1 - np.exp(-soft * 1.5), 0, 0.75), depth)
            tone = np.clip(0.26 + 0.8 * (1 - np.exp(-fine * 0.95)), 0, 1)
            self.over(ramp(LIGHT, tone), np.clip(1 - np.exp(-fine * 2.4), 0, 1), depth)

        for mote in self.dust:
            old = (t - mote["birth"]) % LOOP
            if old > mote["life"]:
                continue
            x = old / mote["life"]
            sx, sy, deep = place(mote["s"] + 0.8 * old, mote["a"] + 1.6 * old, mote["far"])
            shown = float(smooth(0, 0.2, x) * smooth(1, 0.5, x)) * (0.6 + 0.4 * np.sin(mote["beat"] * old))
            view = self.box(sx, sy, mote["r"] * 4)
            if view:
                gap = np.hypot(self.S[view] - sx, self.N[view] - sy) / mote["r"]
                self.over("#F5A31A", np.exp(-((gap / 1.9) ** 2)) * 0.6 * shown, deep, view)
                self.over("#FFF8D8", smooth(1.15, 0.6, gap) * shown, deep, view)
        for f in self.feathers:
            self.feather(f, t)
        for one_ in self.stars:
            old = (t - one_["birth"]) % LOOP
            if old > one_["life"]:
                continue
            x = old / one_["life"]
            sx, sy, deep = place(one_["s"] + 0.55 * old, one_["a"] + 1.1 * old, one_["far"])
            beat = 0.72 + 0.28 * np.sin(one_["beat"] * old)
            self.star(sx, sy, one_["r"] * beat * float(np.sin(np.pi * x)) ** 0.6, float(smooth(0, 0.12, x) * smooth(1, 0.8, x)), deep)
        for k, (s, at) in enumerate(GEMS):
            since = (t - at) % LOOP
            blaze = float(np.exp(-since / 0.28) + np.exp(-(((since - LOOP) / 0.07) ** 2)))
            self.star(s, 0.0, (0.34 if k < 3 else 0.45) + 0.6 * min(blaze, 1), min(0.35 * (k == 3) + blaze, 1), 1.0)

        edge = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.2, edge)
        done = []
        for pre, total in (self.back, self.front):
            pre, total = pre * keep[..., None], total * keep
            pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
            total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
            color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#FFC93A"))
            done.append(np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)]))
        return done


SCENE = None


def one(t):
    global SCENE
    SCENE = SCENE or Heaven()
    return SCENE.draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=2)
    pack([f[0] for f in frames], "heaven", sys.argv[1], "#FFC93A")
    pack([f[1] for f in frames], "heaven_over", sys.argv[1], "#FFC93A")
