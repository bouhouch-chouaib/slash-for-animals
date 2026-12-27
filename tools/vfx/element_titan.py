"""Énergie du Couperet du Titan (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_titan.py <dossier de sortie>

La lame bat comme un cœur. À chaque boucle, une pulsation part de la garde et file vers la pointe : l'énergie violette
jaillit des deux bords sur son passage, les blocs de roche qui flottent autour sont repoussés, puis reviennent.
L'énergie est calculée comme l'encre du Kunaï (element_shadow) : pour chaque pixel, on remonte le courant et on
compte la matière ramassée. Les blocs sont de vrais solides à facettes : gris du côté du ciel, violets du côté de la lame.

La lame est horizontale, garde à gauche, pointe à droite, dos en haut. Elle est supposée penchée de TILT, pointe en
haut : le haut du dessin doit rester vers le ciel (`Rise` dans Config/BladeAuras).
Sortie : titan_sheath_1.png à _6.png : 2 colonnes x 3 lignes, 36 images de 512 x 340 px.
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import ConvexHull

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 36, 16
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 340, 2
LEFT, WIDTH = 0.35, 7.0
GUARD, TIP = 0.95, 5.7  # la lame (studs depuis la prise)
TILT = np.radians(35)
UP = np.array([np.sin(TILT), np.cos(TILT)])  # le ciel, dans le repère (le long, en travers)
MEMORY, STEP = 1.4, 0.025
CROSS = 0.6  # secondes pour que la pulsation aille de la garde à la pointe

# Violette depuis le 27 déc. 2026 : rouge, elle passait pour du sang au contact (classification Roblox)
ENERGY = [(0.0, "#0E0620"), (0.18, "#2A0E5C"), (0.36, "#5A1FB0"), (0.55, "#9B3DFF"), (0.72, "#C07BFF"), (0.87, "#E3CCFF"), (1.0, "#FBF6FF")]

# Blocs : (le long, en travers, rayon, retard du flottement, germe)
ROCKS = [
    (3.0, 1.5, 0.27, 0.1, 3), (4.35, 1.32, 0.2, 0.55, 8), (5.75, 1.05, 0.24, 0.8, 21), (6.5, -0.05, 0.13, 0.3, 5),
    (1.75, -1.25, 0.16, 0.7, 11), (2.95, -1.42, 0.25, 0.35, 14), (4.3, -1.25, 0.15, 0.95, 17), (5.45, -1.4, 0.21, 0.15, 30),
    (2.3, 1.2, 0.085, 0.4, 31), (3.75, 1.72, 0.08, 0.9, 32), (5.05, 1.62, 0.07, 0.2, 33), (2.3, -1.62, 0.07, 0.5, 34),
    (3.65, -1.72, 0.085, 0.05, 35), (4.95, -1.75, 0.07, 0.65, 36), (6.2, -0.95, 0.09, 0.45, 37), (6.35, 0.75, 0.075, 0.0, 38),
]  # fmt: skip


def back(s):
    """Dos de la lame (tools/blades/designs.py, titan_cleaver) : bout coupé en biais."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return 0.6 - 1.2 * np.clip((t - 0.86) / 0.14, 0, 1)


def edge(s):
    return -(0.6 + 0.06 * np.clip((s - GUARD) / (TIP - GUARD), 0, 1))


class Rock:
    """Un bloc : polyèdre convexe tiré au hasard, qui se balance sur place."""

    def __init__(self, s, n, r, late, seed):
        rng = np.random.default_rng(seed)
        points = rng.normal(size=(13, 3))
        points *= rng.uniform(0.82, 1.1, (13, 1)) / np.linalg.norm(points, axis=1, keepdims=True)
        points *= np.array([0.78, 1.18, 0.85])
        planes = ConvexHull(points).equations
        keep = [0]
        for k in range(1, len(planes)):  # les faces presque confondues n'en font qu'une
            if all(planes[k][:3] @ planes[j][:3] < 0.985 for j in keep):
                keep.append(k)
        self.normals, self.far = planes[keep, :3], -planes[keep, 3]
        self.s, self.n, self.r, self.late = s, n, r, late
        self.turn = rng.uniform(0, 6.28, 3)
        self.tone = rng.uniform(-0.06, 0.06, len(keep))
        self.side = 1 if n > 0 else -1

    def axes(self, t):
        w = 2 * np.pi * (t / LOOP + self.late)
        a, b, c = self.turn[0] + 0.5 * np.sin(w), self.turn[1] + 0.4 * np.cos(w), self.turn[2] * 0.15 + 0.22 * np.sin(w + 1)
        ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
        return np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]]) @ np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]])


class Titan:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            (LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px).astype(np.float32),
            (self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px).astype(np.float32),
        )
        rng = np.random.default_rng(29)
        self.leak, self.grain = Noise(29, 64, 16), Noise(31, 64, 16)
        self.rocks = [Rock(*r) for r in ROCKS]
        # Turbulence : une somme d'ondes qui voyagent avec l'énergie ; en dériver le courant le garde sans trou ni bosse
        self.waves = []
        for k in range(11):
            size = 2.4 * 1.2**k  # de la grande volute au petit accroc (rad/stud)
            a = rng.uniform(0, np.pi)
            ks, km = size * np.cos(a), size * np.sin(a)
            beats = -round((ks * 0.95 + km * 0.8) * LOOP / (2 * np.pi) + rng.normal(0, 0.8))  # tours entiers : boucle exacte
            self.waves.append((np.float32(ks), np.float32(km), 2 * np.pi * beats / LOOP, rng.uniform(0, 6.28, 2), np.float32(1.15 * 0.93**k)))
        self.bits = []
        for k in range(46):  # éclats arrachés par la pulsation
            at = rng.uniform(0.02, 1.0)
            self.bits.append(
                dict(
                    s=GUARD + at * (TIP - GUARD), birth=at * CROSS + rng.exponential(0.16), way=1 if k % 2 else -1,
                    out=rng.uniform(0.9, 2.3), along=rng.normal(0.8, 0.8), life=rng.uniform(0.5, 1.15),
                    r=rng.choice([0.012, 0.017, 0.024, 0.032]), hot=rng.uniform() < 0.6, turn=rng.uniform(0, 6.28), spin=rng.normal(0, 5),
                )
            )  # fmt: skip

    def beat(self, s, t):
        """Force de la pulsation en s à l'instant t : montée sèche, retombée lente, jamais éteinte."""
        x = (t - CROSS * (s - GUARD) / (TIP - GUARD)) % LOOP
        return np.maximum(np.exp(-x / 0.5), np.exp(-(((x - LOOP) / 0.09) ** 2)))

    def flow(self, s, n, t):
        near = np.exp(-((n / 0.85) ** 2)) * smooth(TIP + 0.5, TIP - 0.3, s)
        past = smooth(TIP - 0.3, TIP + 0.5, s)
        high, low = smooth(0.4, 1.0, n), smooth(-0.4, -1.0, n)
        free = np.clip(high + past, 0, 1)
        slant = np.exp(-(((n - back(s)) / 0.3) ** 2)) * smooth(GUARD + 0.84 * (TIP - GUARD), TIP - 0.5, s) * smooth(TIP + 0.3, TIP, s)
        # En dessous, l'énergie file vers la pointe en léchant le tranchant : si elle pendait, elle aurait l'air de couler
        vs = 0.8 * near + 1.0 * UP[0] * free + 1.0 * low + 0.5 * np.where(n < 0, near, 0) + 0.7 * slant
        vn = 1.15 * UP[1] * free + 0.6 * np.tanh(n / 0.3) * near * np.where(n > 0, 1, 0.6) + 0.1 * low * (1 - past)
        m, side = np.abs(n), np.where(n > 0, 1, -1).astype(np.float32)
        us, um = np.zeros_like(s), np.zeros_like(s)
        for ks, km, speed, phase, force in self.waves:
            c = np.cos(ks * s + km * m + np.float32(speed * t) + np.where(n > 0, np.float32(phase[0]), np.float32(phase[1]))) * (force / np.float32(np.hypot(ks, km)))
            us += km * c
            um -= ks * c
        stir = 0.35 * smooth(0.05, 0.5, m) + np.where(n > 0, 0.65, 0.45) * smooth(0.55, 1.1, m)
        return vs + us * stir, vn + side * um * stir

    def energy(self, t):
        s, n = self.S.copy(), self.N.copy()
        dens, ages, veins = np.zeros_like(s), np.zeros_like(s), np.zeros_like(s)
        for k in range(int(MEMORY / STEP)):
            age = (k + 0.5) * STEP
            then = t - age
            along = smooth(GUARD + 0.05, GUARD + 0.6, s) * smooth(TIP + 0.1, TIP - 0.06, s)
            calm = 0.45 + 0.55 * smooth(1.9, 3.0, s)  # près de la tête du joueur, le dos crache moins
            beat = 0.45 + 1.0 * self.beat(s, then)
            lean = np.where(s > GUARD + 0.86 * (TIP - GUARD), 0.17, 0.08)  # bout en biais : même épaisseur, mesurée de travers
            top = np.exp(-(((n - back(s)) / lean) ** 2)) * calm * np.clip(0.5 + 2.2 * self.leak(s * 4.2, then / LOOP * 16) + 1.5 * self.grain(s * 10 + 5, then / LOOP * 48), 0, 2)
            low = np.exp(-(((n - edge(s)) / 0.08) ** 2)) * np.clip(0.45 + 2.2 * self.leak(s * 4 + 31, then / LOOP * 16) + 1.5 * self.grain(s * 9 + 40, then / LOOP * 48), 0, 2)
            fresh = beat * along * np.exp(-((age / 0.8) ** 2)) * smooth(MEMORY, MEMORY - 0.4, age)
            seep = (top + low) * fresh
            dens += seep
            ages += seep * age
            veins += fresh * (top * self.grain(s * 9 + 13, then / LOOP * 48) + low * self.grain(s * 9 - 13, then / LOOP * 48))
            vs, vn = self.flow(s, n, then + STEP / 2)
            vs, vn = self.flow(s - vs * STEP / 2, n - vn * STEP / 2, then)
            s, n = s - vs * STEP, n - vn * STEP
        return dens * STEP / 0.055, ages / np.maximum(dens, 1e-4), veins / np.maximum(dens, 1e-2)

    def draw(self, t):
        pre = np.zeros(self.S.shape + (3,))
        total = np.zeros(self.S.shape)

        def over(color, a):
            nonlocal pre, total
            color = np.broadcast_to(rgb(color), pre.shape) if isinstance(color, str) else color
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        dens, age, veins = self.energy(t)
        dens, veins = gaussian_filter(dens, 1.3), gaussian_filter(veins, 0.9)
        dens = dens * smooth(self.high / 2 - 0.1, self.high / 2 - 0.9, np.abs(self.N)) * smooth(LEFT + WIDTH - 0.1, LEFT + WIDTH - 0.8, self.S)
        top, low = back(self.S), edge(self.S)
        beat = self.beat(self.S, t)
        along = smooth(GUARD - 0.02, GUARD + 0.3, self.S) * smooth(TIP + 0.05, TIP - 0.04, self.S)

        # L'énergie : un voile sombre, et surtout des filaments vifs
        veil = 1 - np.exp(-dens * 1.25)
        young = np.exp(-((age / 0.5) ** 1.5))
        fold = smooth(0.7, 4.0, np.hypot(*np.gradient(gaussian_filter(veil, 1.0))) / self.px)
        thread = np.exp(-((veins / 0.075) ** 2)) * smooth(0.2, 0.6, veil)
        warm = np.clip(0.14 + veil * (0.14 + 0.3 * young) + (0.4 * fold + 0.5 * thread) * (0.5 + 0.5 * young) + 0.2 * veins, 0, 1)
        over("#5E22B8", np.clip(gaussian_filter(veil, 0.11 / self.px), 0, 1) * 0.5)
        over(ramp(ENERGY, warm), smooth(0.14, 0.4, veil) * np.clip(0.62 + 0.28 * young + 0.28 * fold + 0.25 * thread, 0, 0.97))

        # Dans la lame : roche et énergie. Elle le cache à plat ; de dos, il relie le dos au tranchant
        depth = np.minimum(top - self.N, self.N - low)
        share = np.clip((self.N - low) / np.maximum(top - low, 0.05), 0, 1)
        foot = GUARD + 1.4 * np.abs(share - 0.5) ** 2
        start = smooth(foot - 0.1, foot + 0.4, self.S)
        crack = np.exp(-((self.leak(self.S * 2.6 + 3, self.N * 3.4 + 20) / 0.07) ** 2)) + 0.7 * np.exp(-((self.grain(self.S * 5, self.N * 5 + 9) / 0.08) ** 2))
        core = np.clip(0.2 + 0.2 * beat + (0.2 + 0.35 * beat) * np.clip(crack, 0, 1) + 0.12 * (1 - share), 0.08, 0.95)
        over(ramp(ENERGY, core), smooth(-0.03, 0.05, depth) * start * smooth(TIP + 0.03, TIP - 0.06, self.S) * 0.95)

        # Les deux bords, qui s'allument au passage de la pulsation
        flick = 1 + 0.6 * self.leak(self.S * 4 + 7, t / LOOP * 32)
        for gap, force in ((low - self.N, 1.0), (self.N - top, 0.65)):
            over("#8E34F5", np.exp(-((gap / (0.1 + 0.15 * beat)) ** 2)) * along * np.clip(0.4 + 0.45 * beat, 0, 1) * force)
            wide = (0.026 + 0.045 * beat) * flick * force
            rim = np.clip(1 - np.abs(gap - 0.01) / np.maximum(wide, 0.008), 0, 1)
            over(ramp(ENERGY, np.clip(0.55 + 0.25 * beat + 0.35 * rim * beat, 0, 1)), smooth(0.0, 0.45, rim) * along)

        for e in self.bits:
            for turn in (-LOOP, 0, LOOP):
                old = t + turn - e["birth"]
                if 0 < old < e["life"]:
                    self.bit(e, old, over)
        for rock in self.rocks:
            self.rock(rock, t, over)

        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.12, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#5A1FB0"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def bit(self, e, old, over):
        """Un éclat : losange sombre bordé de violet, ou braise vive, qui ralentit et s'éteint."""
        x = old / e["life"]
        drag = (1 - np.exp(-2.6 * old)) / 2.6
        foot = float((back if e["way"] > 0 else edge)(np.array(e["s"])))
        at = np.array([e["s"] + e["along"] * drag, foot + e["way"] * e["out"] * drag]) + UP * 0.28 * old * old
        r = e["r"] * (1 - 0.6 * x) * (1 if e["hot"] else 1.35)
        ds, dn = self.S - at[0], self.N - at[1]
        box = (np.abs(ds) < 0.2) & (np.abs(dn) < 0.2)
        if not box.any():
            return
        a = e["turn"] + e["spin"] * old
        u, v = ds * np.cos(a) + dn * np.sin(a), -ds * np.sin(a) + dn * np.cos(a)
        gap = np.abs(u) / 1.5 + np.abs(v)
        fade = float(smooth(1.0, 0.7, x))
        over("#8E34F5", np.where(box, np.exp(-((gap / (r * 2.2)) ** 2)), 0) * 0.6 * fade)
        over(("#F0E0FF" if x < 0.35 else "#B98AFF") if e["hot"] else "#1E1830", np.where(box, smooth(r + 0.006, r - 0.006, gap), 0) * fade)

    def rock(self, rock, t, over):
        """Un bloc qui flotte : la pulsation le pousse au large, il revient en se balançant."""
        late = 0.12 + 0.1 * abs(rock.n)  # l'onde met un moment à l'atteindre
        x = (t - CROSS * (np.clip(rock.s, GUARD, TIP) - GUARD) / (TIP - GUARD) - late) % LOOP
        push = float(smooth(0, 0.22, x) * np.exp(-max(x - 0.22, 0) / 0.45) * smooth(LOOP, LOOP - 0.4, x))
        sway = np.sin(2 * np.pi * (t / LOOP + rock.late))
        at = np.array([rock.s, rock.n]) + np.array([0.05, 0.2 * rock.side]) * push + UP * 0.07 * sway
        r = rock.r
        x, y = (self.S - at[0]) / r, (self.N - at[1]) / r
        box = (np.abs(x) < 2.4) & (np.abs(y) < 2.4)
        if not box.any():
            return
        rows, cols = np.where(box.any(1))[0], np.where(box.any(0))[0]
        view = np.s_[rows[0] : rows[-1] + 1, cols[0] : cols[-1] + 1]
        x, y = x[view], y[view]
        full = np.zeros(self.S.shape)
        normals = rock.normals @ rock.axes(t).T
        front, rear = normals[:, 2] > 0.02, normals[:, 2] < -0.02
        z = np.stack([(d - v[0] * x - v[1] * y) / v[2] for v, d in zip(normals[front], rock.far[front])])
        floor = np.max([(d - v[0] * x - v[1] * y) / v[2] for v, d in zip(normals[rear], rock.far[rear])], axis=0)
        order = np.sort(z, axis=0)
        face = np.argmin(z, axis=0)
        thick = order[0] - floor
        solid = smooth(-0.04, 0.1, thick)
        # Lumière : le ciel au-dessus, la lame (violette) de l'autre côté
        sky = np.array([UP[0] * 0.8 - 0.25, UP[1] * 0.8, 0.5])
        blade = np.array([0.0, -rock.side * 0.95, 0.3])
        lit = np.clip(normals[front] @ (sky / np.linalg.norm(sky)) + rock.tone[front], 0, 1)
        hot = np.clip(normals[front] @ blade, 0, 1) ** 2
        beat = float(self.beat(np.clip(rock.s, GUARD, TIP), t - 0.1))
        grey = np.clip(0.06 + 0.95 * lit**1.5, 0, 1)[face][..., None]
        color = rgb("#1B151D") + (rgb("#7C7482") - rgb("#1B151D")) * grey
        glow = np.clip(hot * (0.5 + 0.5 * beat), 0, 1)[face][..., None]
        color = color * (1 - 0.9 * glow) + rgb("#8E34F5") * 0.95 * glow
        ridge = smooth(0.1, 0.0, order[1] - order[0])[..., None] * (0.5 if r > 0.1 else 0.25)
        color = color + (np.where(glow > 0.3, rgb("#C79BFF"), rgb("#B9B0C2")) - color) * ridge * np.clip(0.3 + grey + glow, 0, 1)
        if r > 0.12:  # fissure ardente
            vein = self.leak(x * 1.3 + rock.late * 50, y * 1.3 + 4 + rock.s * 7)
            split = np.exp(-((vein / 0.045) ** 2)) * smooth(0.25, 0.7, thick)
            color = color + (rgb("#A95CFF") - color) * (split * (0.35 + 0.6 * beat))[..., None]
        painted = np.zeros(self.S.shape + (3,))
        painted[view] = color
        halo = full.copy()
        halo[view] = np.exp(-np.clip(np.hypot(x, y) - 0.8, 0, 9) ** 2 / 0.16) * (0.18 + 0.4 * beat)
        over("#7A2BE0", halo)
        line = full.copy()
        line[view] = smooth(-0.3, -0.12, thick)
        over("#0E0918", line * 0.9)  # cerne sombre, lisible sur l'herbe
        full[view] = solid
        over(painted, full)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool() as pool:
        frames = pool.map(Titan().draw, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack(frames, "titan", sys.argv[1], "#5A1FB0")
