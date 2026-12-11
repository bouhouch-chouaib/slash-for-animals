"""Foudre autour du Rail du Tonnerre (doc 07 §3 bis) : UN SEUL dessin animé en boucle (element_sheath.py).

    python tools/vfx/element_thunder.py <dossier de sortie>

Une seule cause : une charge court sur la lame, de la garde à la pointe (deux fois par boucle). Quand elle
passe à son pied, un éclair jaillit : il pousse en deux images, se ramifie, se rallume deux ou trois fois
dans le même canal (seuls les petits zigzags changent), puis s'amincit. Des arcs rampent sur le bord avec
elle, et elle se décharge à la pointe. La couleur est la chaleur : jaune pâle au contact de la lame, cyan
plus loin, avec un contour indigo qui garde les éclairs lisibles sur l'herbe et sur le ciel.

Sortie : thunder_sheath_1.png à _6.png : 2 colonnes x 4 lignes, 48 images de 512 x 256 px.
"""
import sys

import numpy as np

from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 24
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 256, 2
LEFT, WIDTH = 0.35, 5.6
PX = WIDTH / (CELL_W * OVER)
HEIGHT = CELL_H * OVER * PX
GUARD, TIP = 0.8, 4.88
PULSES = 2
RUN = 0.86  # secondes pour aller de la garde à la pointe
STRIKE = 0.085  # durée d'un rallumage
LEVELS = 5
S, N = np.meshgrid(LEFT + (np.arange(CELL_W * OVER) + 0.5) * PX, HEIGHT / 2 - (np.arange(CELL_H * OVER) + 0.5) * PX)


def blade_half(s):
    return 0.19 * smooth(TIP + 0.02, TIP - 0.6, s)


class Jag:
    """Ligne brisée entre deux points : zigzags de plus en plus fins. Les grands restent, les petits
    changent à chaque rallumage."""

    def __init__(self, rng, rough):
        self.base = [rng.uniform(-1, 1, 2**k + 1) for k in range(1, LEVELS + 1)]
        self.flick = [rng.uniform(-1, 1, (12, 2**k + 1)) for k in range(1, LEVELS + 1)]
        self.rough = rough

    def points(self, a, b, strike, bulge=(0.0, 0.0)):
        a, b = np.asarray(a, float), np.asarray(b, float)
        u = np.linspace(0, 1, 2**LEVELS + 1)
        side = np.array([-(b - a)[1], (b - a)[0]])
        shift = np.zeros_like(u)
        for k, (base, flick) in enumerate(zip(self.base, self.flick)):
            change = [0.12, 0.25, 0.5, 0.8, 1.0][k]
            nodes = base * (1 - change) + flick[strike % 12] * change
            nodes[0] = nodes[-1] = 0
            shift += np.interp(u, np.linspace(0, 1, len(nodes)), nodes) * self.rough * 0.52**k
        arch = 4 * u * (1 - u)
        return a + np.outer(u, b - a) + np.outer(shift, side) + np.outer(arch, np.asarray(bulge))


class Bolt:
    """Un éclair ramifié : pied, angle, longueur, heure et durée."""

    def __init__(self, rng, foot, angle, length, born, life, width):
        self.foot, self.angle, self.length = np.asarray(foot, float), angle, length
        self.born, self.life, self.width = born, life, width
        self.trunk = Jag(rng, 0.23)
        self.power = np.concatenate([[1.0], rng.uniform(0.5, 1.0, 11)])
        self.forks = []
        turn = rng.choice([-1, 1])
        for at in np.sort(rng.uniform(0.18, 0.75, rng.integers(2, 5))):
            turn = -turn
            fork = dict(at=at, angle=angle + turn * np.radians(rng.uniform(28, 60)), long=length * (1.15 - at) * rng.uniform(0.4, 0.7), jag=Jag(rng, 0.24), twig=None)
            if rng.uniform() < 0.6:
                fork["twig"] = (rng.uniform(0.35, 0.7), fork["angle"] - turn * np.radians(rng.uniform(30, 60)), fork["long"] * rng.uniform(0.35, 0.55), Jag(rng, 0.25))
            self.forks.append(fork)

    def lines(self, t):
        age = (t - self.born) % LOOP
        if age >= self.life:
            return
        x = age / self.life
        strike = int(age / STRIKE)
        grown = 0.45 + age / 0.055 * 0.55  # pousse en deux images
        fade = 1 - smooth(0.55, 1.0, x)
        wide = self.width * (0.3 + 0.7 * fade) * (0.65 + 0.35 * self.power[strike % 12])
        power = fade**0.7 * (0.7 + 0.3 * self.power[strike % 12])
        # Le bout fuit un peu vers l'extérieur pendant toute la vie : le canal s'étire, il ne glisse pas
        reach = self.length * (0.94 + 0.16 * x)
        heading = lambda angle: np.array([np.cos(angle), np.sin(angle)])
        trunk = self.trunk.points(self.foot, self.foot + heading(self.angle) * reach, strike)
        yield cut(trunk, grown), wide, wide * 0.35, power
        for fork in self.forks:
            left = (grown - fork["at"]) / 0.5
            if left <= 0:
                continue
            start = trunk[int(round(fork["at"] * (len(trunk) - 1)))]
            line = fork["jag"].points(start, start + heading(fork["angle"]) * fork["long"] * (0.9 + 0.25 * x), strike + 3)
            yield cut(line, left), wide * 0.6, wide * 0.2, power * 0.9
            if fork["twig"] and left > fork["twig"][0]:
                at, angle, long, jag = fork["twig"]
                start = line[int(round(at * (len(line) - 1)))]
                yield jag.points(start, start + heading(angle) * long, strike + 5), wide * 0.36, wide * 0.15, power * 0.8


class Crawl:
    """Un arc qui rampe sur le bord de la lame, porté par la charge."""

    def __init__(self, rng, s, span, side, high, born, life, width):
        self.s, self.span, self.side, self.high = s, span, side, high
        self.born, self.life, self.width = born, life, width
        self.jag = Jag(rng, 0.27)
        self.speed = rng.uniform(0.7, 1.2)

    def lines(self, t):
        age = (t - self.born) % LOOP
        if age >= self.life:
            return
        x = age / self.life
        s0 = self.s + self.speed * age
        s1 = min(s0 + self.span * (0.7 + 0.3 * smooth(0, 0.25, x)), TIP)
        fade = smooth(0, 0.12, x) * (1 - smooth(0.6, 1, x))
        a, b = (s0, self.side * blade_half(s0) * 0.5), (s1, self.side * blade_half(s1) * 0.5)
        line = self.jag.points(a, b, int(age / STRIKE), (0, self.side * self.high * (0.6 + 0.6 * x)))
        yield line, self.width * (0.35 + 0.65 * fade), self.width * (0.35 + 0.65 * fade), fade**0.7


def cut(line, part):
    """Garde le début de la ligne (part de 0 à 1)."""
    if part >= 1:
        return line
    end = max(part, 0.03) * (len(line) - 1)
    k = int(end)
    tail = line[k] + (line[min(k + 1, len(line) - 1)] - line[k]) * (end - k)
    return np.vstack([line[: k + 1], tail])


def scene():
    rng = np.random.default_rng(11)
    things, sparks = [], []
    for pulse in range(PULSES):
        start = pulse * LOOP / PULSES
        when = lambda s: start + (s - GUARD) / (TIP - GUARD) * RUN
        side = 1 if pulse == 0 else -1
        for k in range(5):
            s = 1.0 + 0.84 * k + rng.uniform(-0.15, 0.15)
            side = -side
            lean = np.radians(rng.uniform(28, 60))
            long = min(rng.uniform(1.25, 1.75) * (1.1 if k % 2 == 0 else 0.8), 0.92 / np.sin(lean), (5.45 - s) / np.cos(lean))  # reste dans l'image
            foot = (s, side * blade_half(s) * 0.4)
            born = when(s)
            things.append(Bolt(rng, foot, side * lean, long, born, rng.uniform(0.5, 0.72), 0.04))
            for _ in range(3):
                a = side * lean + rng.normal(0, 0.5)
                sparks.append((s + np.cos(lean) * long * 0.5, side * np.sin(lean) * long * 0.55, np.cos(a), np.sin(a), rng.uniform(1.2, 2.8), born + rng.uniform(0.05, 0.2), rng.uniform(0.25, 0.45)))
        for k in range(6):
            s = 0.85 + 0.62 * k + rng.uniform(-0.1, 0.1)
            side = -side
            things.append(Crawl(rng, s, rng.uniform(0.7, 1.15), side, rng.uniform(0.1, 0.26), when(s) - 0.06, rng.uniform(0.42, 0.6), 0.028))
        for angle, long in ((rng.uniform(8, 20), 0.95), (-rng.uniform(18, 40), 0.7), (rng.uniform(45, 70), 0.7)):  # décharge
            flip = 1 if pulse == 0 else -1
            things.append(Bolt(rng, (TIP - 0.12, 0), flip * np.radians(angle), long, when(TIP), rng.uniform(0.4, 0.54), 0.036))
    return things, sparks


SCENE = None


def draw(t):
    global SCENE
    SCENE = SCENE or scene()
    things, sparks = SCENE
    core, halo = np.zeros_like(S), np.zeros_like(S)

    def stroke(line, w0, w1, power):
        count = len(line) - 1
        for k in range(count):
            (s0, n0), (s1, n1) = line[k], line[k + 1]
            w = w0 + (w1 - w0) * (k + 0.5) / count
            pad = 0.42
            x0, x1 = int((min(s0, s1) - pad - LEFT) / PX), int((max(s0, s1) + pad - LEFT) / PX) + 1
            y0, y1 = int((HEIGHT / 2 - max(n0, n1) - pad) / PX), int((HEIGHT / 2 - min(n0, n1) + pad) / PX) + 1
            box = slice(max(y0, 0), max(y1, 0)), slice(max(x0, 0), max(x1, 0))
            ss, nn = S[box], N[box]
            if ss.size == 0:
                continue
            ds, dn = s1 - s0, n1 - n0
            m = np.clip(((ss - s0) * ds + (nn - n0) * dn) / max(ds * ds + dn * dn, 1e-9), 0, 1)
            d = np.hypot(ss - s0 - m * ds, nn - n0 - m * dn)
            core[box] = np.maximum(core[box], np.clip(1.5 - d / w, 0, 1.5) * (0.6 + 0.4 * power))
            halo[box] = np.maximum(halo[box], power * (w / 0.04) ** 0.5 * (0.7 * np.exp(-np.maximum(d - w, 0) / 0.05) + 0.42 * np.exp(-((d / 0.2) ** 2))))

    for thing in things:
        for line in thing.lines(t):
            stroke(*line)
    for s, n, ds, dn, speed, born, life in sparks:
        age = (t - born) % LOOP
        if age < life:
            x = age / life
            go = speed * age * (1 - 0.4 * x)
            tail = 0.03 * (1 - x) * speed / 1.5
            stroke(np.array([[s + ds * go, n + dn * go], [s + ds * (go + tail), n + dn * (go + tail)]]), 0.024 * (1 - 0.6 * x), 0.016 * (1 - 0.6 * x), 0.8 * (1 - x))

    # Lueur du fil : plus forte juste derrière la charge
    edge = np.hypot(np.maximum(np.abs(N) - blade_half(S), 0), np.maximum(np.maximum(GUARD - S, S - TIP), 0))
    heat = np.full_like(S, 0.34)
    for pulse in range(PULSES):
        front = GUARD + (((t - pulse * LOOP / PULSES) % LOOP) / RUN) * (TIP - GUARD)
        gap = front - S
        heat = heat + np.where(gap > 0, np.exp(-gap / 0.9), np.exp(-((gap / 0.16) ** 2))) * 0.75
    heat = np.minimum(heat, 1.1)
    glow = heat * (0.6 * np.exp(-edge / 0.07) + 0.4 * np.exp(-((edge / 0.24) ** 2)))

    # Couleurs : contour indigo, corps cyan (jaune au contact de la lame), cœur blanc
    far = smooth(0.1, 0.5, np.abs(N)) * smooth(TIP + 0.35, TIP + 0.1, S) + smooth(TIP + 0.1, TIP + 0.35, S)
    far = np.clip(far, 0, 1)[..., None]
    body = rgb("#FFE76A") * (1 - far) + rgb("#5BE8FF") * far
    light = np.maximum(halo, glow)
    col = rgb("#4A34F0") + (rgb("#3F9DFF") - rgb("#4A34F0")) * smooth(0.4, 0.85, light)[..., None]
    col = col + (rgb("#5BE8FF") - col) * smooth(0.8, 1.05, light)[..., None]
    alpha = np.clip(light, 0, 1) * 0.88
    mid = smooth(0.05, 0.45, core)
    col = col * (1 - mid[..., None]) + body * mid[..., None]
    hot = smooth(0.62, 1.15, core)
    col = col * (1 - hot[..., None]) + hot[..., None]
    alpha = np.maximum(alpha, mid)
    side = np.minimum(np.minimum(S - LEFT, LEFT + WIDTH - S), HEIGHT / 2 - np.abs(N))
    alpha = alpha * smooth(0.0, 0.12, side)
    pre = (col * alpha[..., None]).reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
    total = alpha.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
    color = np.where(total[..., None] > 2e-3, pre / np.maximum(total[..., None], 2e-3), rgb("#4A34F0"))
    return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


if __name__ == "__main__":
    from multiprocessing import Pool

    with Pool() as pool:
        pack(pool.map(draw, [i / RATE for i in range(FRAMES)]), "thunder", sys.argv[1], "#4A34F0")
