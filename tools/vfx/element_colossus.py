"""Tourbillon de la Bipenne du Colosse (doc 07 §3 bis) : UN SEUL dessin animé en boucle, calculé en volume.

    python tools/vfx/element_colossus.py <dossier de sortie>

La tête de la hache tient la terre autour d'elle : deux bras de sable s'enroulent en hélice autour du manche, montent
et s'ouvrent ; des blocs de roche tournent dedans, et des braises d'or s'en échappent. Tout est placé en 3D (angle
autour du manche, distance, hauteur) puis dessiné tranche par tranche, du fond vers l'avant : une roche passe
vraiment derrière un nuage. Le ciel éclaire le dessus, la hache dore le côté tourné vers elle.

Comme tout est rond autour du manche, la même scène est vue deux fois, au même instant (`End` dans
Config/BladeAuras) : de côté (la hache à plat) et en bout de lame (caméra derrière le joueur).
Repère du dessin : en largeur, le travers du manche ; en hauteur, le long du manche, UP au-dessus de la prise.
Sortie : colossus_sheath_1.png à _4.png : 3 colonnes x 4 lignes, 48 images de 336 x 256 px, et
colossus_end_sheath_1.png à _4.png : 3 colonnes x 4 lignes, 48 images de 300 x 256 px.
"""
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth
from element_titan import Rock

FRAMES, RATE = 48, 16
LOOP = FRAMES / RATE
CELL_H, OVER = 256, 2
PX = 4.6 / (336 * OVER)  # studs par pixel de calcul, les mêmes dans les deux vues
UP = 2.15  # hauteur du milieu de l'image au-dessus de la prise (Mount.Up)
DEPTH, SLICES = 2.15, 44  # demi-profondeur du volume, et nombre de tranches
TURN = np.pi / LOOP  # les bras font un demi-tour par boucle : il y en a deux, la boucle est exacte
CLIMB = 2.3  # enroulement des bras (rad/stud)

SAND = [(0.0, "#33200F"), (0.2, "#5E3D1F"), (0.42, "#96683A"), (0.64, "#C79A5C"), (0.84, "#EBCB8F"), (1.0, "#FFF0CC")]
SKY = np.array([-0.25, 0.85, 0.45])
SKY = SKY / np.linalg.norm(SKY)

# Blocs : (hauteur, distance au manche, rayon, angle, germe, copies). `copies` blocs jumeaux se relaient en une boucle
ROCKS = [
    (0.95, 1.5, 0.25, 0.4, 3, 2), (-0.15, 1.72, 0.2, 1.9, 8, 3), (-0.98, 1.3, 0.22, 2.7, 14, 3), (0.45, 1.7, 0.13, 2.9, 21, 2),
    (-0.6, 1.75, 0.1, 0.6, 31, 3), (1.35, 1.2, 0.1, 1.6, 32, 3), (0.15, 1.85, 0.07, 1.1, 33, 3), (-1.3, 1.0, 0.09, 0.2, 35, 3),
    (0.75, 1.85, 0.06, 0.3, 36, 4), (-0.35, 1.5, 0.055, 0.9, 37, 4), (1.2, 1.65, 0.06, 0.8, 38, 3),
]  # fmt: skip


def head(s):
    """Contour de la tête de hache, vue à plat (tools/blades/designs.py, colossus_axe) : bas et haut selon la largeur."""
    at = [0.0, 0.22, 0.5, 0.89, 1.24, 1.3]
    s = np.abs(s)
    return np.interp(s, at, [1.5, 1.72, 1.62, 1.34, 1.06, 1.1]) - UP, np.interp(s, at, [2.6, 2.38, 2.48, 2.76, 3.04, 3.0]) - UP


def grid_noise(seed):
    """Bruit en volume (angle, distance, hauteur), qui se referme en angle et en hauteur : de gros bouillons, puis du détail."""
    rng = np.random.default_rng(seed)
    total = np.zeros((288, 72, 60), np.float32)
    for size, force in ((6.0, 1.0), (3.0, 0.75), (1.5, 0.5), (0.8, 0.28)):
        part = gaussian_filter(rng.normal(size=total.shape), (size * 1.7, size, size), mode=("wrap", "reflect", "wrap"))  # étiré par la course
        total += (force * part / part.std()).astype(np.float32)
    return total / total.std()


RADIUS_STEP, HIGH_LOOP = 0.036, 2.1


class Colossus:
    """`yaw` : angle de la caméra autour du manche ; `cell_w` : largeur de l'image."""

    def __init__(self, yaw, cell_w, flat):
        self.yaw, self.cell_w, self.flat = yaw, cell_w, flat
        self.X, self.Y = np.meshgrid(
            ((np.arange(cell_w * OVER) + 0.5) * PX - cell_w * OVER * PX / 2).astype(np.float32),
            (CELL_H * OVER * PX / 2 - (np.arange(CELL_H * OVER) + 0.5) * PX).astype(np.float32),
        )
        self.half_w, self.half_h = cell_w * OVER * PX / 2, CELL_H * OVER * PX / 2
        self.clouds = grid_noise(5), grid_noise(6)
        self.leak = Noise(41, 64, 16)
        self.rocks = []
        for high, far, r, angle, seed, copies in ROCKS:
            for k in range(copies):
                self.rocks.append((Rock(0, 1, r, angle / 6.28, seed), high, far, angle + 2 * np.pi * k / copies, copies))
        rng = np.random.default_rng(77)
        self.embers = [
            dict(
                birth=rng.uniform(0, LOOP), life=rng.uniform(0.8, 1.9), angle=rng.uniform(0, 6.28), turn=rng.uniform(1.3, 2.6),
                low=rng.uniform(-1.3, 0.6), climb=rng.uniform(0.35, 0.95), far=rng.uniform(0.7, 1.6), open=rng.uniform(0.05, 0.3),
                r=rng.choice([0.011, 0.015, 0.02, 0.028]), phase=rng.uniform(0, 6.28),
            )
            for _ in range(110)
        ]  # fmt: skip
        low, high = head(self.X)
        inside = (self.Y > low) & (self.Y < high) & (np.abs(self.X) < 1.36 - 0.14 * ((self.Y + UP - 2.05) / 1.05) ** 2)
        self.gap = (distance_transform_edt(~inside) - distance_transform_edt(inside)) * PX
        self.keen = smooth(0.75, 1.15, np.abs(self.X))  # le fil, plutôt que l'attache

    def dust(self, x, y, z, t):
        """Densité du sable : deux bras en hélice, creusés en bouillons."""
        far = np.hypot(x, z)
        angle = np.arctan2(z, x) + self.yaw
        rise = np.clip((y + 1.6) / 3.0, 0, 1)
        mid = 0.72 + 0.95 * rise**0.8  # le tourbillon s'ouvre en montant
        away = np.cos(2 * (angle - TURN * t + CLIMB * y))
        arm = np.exp(-(((far - mid) / 0.42) ** 2)) * np.exp(-((1 - away) / 0.85))
        arm = arm * smooth(-1.68, -0.95, y) * smooth(1.62, 0.6, y)
        total = 0.0
        for cloud, spin, up, force in ((self.clouds[0], 1, 1, 0.7), (self.clouds[1], 2, 1, 0.6)):
            a = (angle - 2 * np.pi * spin * t / LOOP + 0.9 * y) / (2 * np.pi) * cloud.shape[0]
            h = (y / HIGH_LOOP - up * t / LOOP) * cloud.shape[2]
            spots = np.stack([a % cloud.shape[0], np.clip(far / RADIUS_STEP, 0, cloud.shape[1] - 1), h % cloud.shape[2]])
            total = total + force * map_coordinates(cloud, spots, order=1, mode="grid-wrap")
        return np.clip(1.35 * arm + 0.62 * total * np.clip(arm * 2.5, 0, 1) - 0.62, 0, 1), far, mid

    def draw(self, t):
        shape = self.X.shape
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        if self.flat:
            self.rim(t)
        placed = []
        for rock, high, far, angle, copies in self.rocks:
            a = angle + 2 * np.pi * t / LOOP / copies - self.yaw
            sway = 0.07 * np.sin(2 * np.pi * t / LOOP + high * 3 + angle * copies)
            placed.append((far * np.sin(a), far * np.cos(a), high + sway, rock))
        sparks = [e for e in (self.ember(e, t) for e in self.embers) if e]
        step = 2 * DEPTH / SLICES
        for k in range(SLICES):
            z = -DEPTH + (k + 0.5) * step
            dens, far, mid = self.dust(self.X, self.Y, np.float32(z), t)
            if dens.max() > 0.01:
                # Ombre propre : la matière entre ce point et le ciel
                shade = self.dust(self.X + SKY[0] * 0.17, self.Y + SKY[1] * 0.17, np.float32(z + SKY[2] * 0.17), t)[0]
                shade = np.exp(-3.2 * shade)
                gold = np.clip(1.25 - far / np.maximum(mid, 0.3), 0, 1) * np.exp(-np.abs(self.Y + 0.1) / 1.3)
                tone = np.clip(0.1 + 0.68 * shade + 0.12 * z / DEPTH + 0.08 * (1 - dens), 0, 1)
                color = ramp(SAND, tone)
                color = color + (rgb("#FFB436") - color) * np.clip(1.5 * gold, 0, 0.75)[..., None]
                self.over(color, 1 - np.exp(-dens * step * 22))
            for depth, x, y, rock in placed:
                if z - step / 2 <= depth < z + step / 2:
                    self.rock(rock, x, y, depth, t)
            for spark in sparks:
                if z - step / 2 <= spark[0] < z + step / 2:
                    self.spark(*spark[1:])
        side = np.minimum(self.half_w - np.abs(self.X), self.half_h - np.abs(self.Y))
        keep = smooth(0.01, 0.14, side)
        pre, total = self.pre * keep[..., None], self.total * keep
        pre = pre.reshape(CELL_H, OVER, self.cell_w, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, self.cell_w, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#A87C45"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])

    def over(self, color, a, view=None):
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        a = np.asarray(a)
        self.pre[view] = color * a[..., None] + self.pre[view] * (1 - a[..., None])
        self.total[view] = a + self.total[view] * (1 - a)

    def rim(self, t):
        """Vue à plat : l'or des fissures déborde autour du fer, et le fil brille."""
        breath = 0.75 + 0.25 * np.sin(2 * np.pi * t / LOOP)
        flick = np.clip(0.9 + 0.8 * self.leak(self.Y * 3 + np.sign(self.X) * 9, t / LOOP * 16), 0.3, 1.6)
        self.over("#FF9A1E", np.exp(-((np.clip(self.gap, 0, 9) / (0.1 + 0.09 * self.keen * flick)) ** 2)) * (0.28 + 0.6 * self.keen) * breath)
        line = np.clip(1 - np.abs(self.gap - 0.012) / (0.012 + 0.034 * self.keen * flick), 0, 1)
        self.over("#FFE9A6", smooth(0, 0.5, line) * (0.35 + 0.65 * self.keen))
        self.over("#E07E14", smooth(0.01, -0.02, self.gap))

    def box(self, x, y, r):
        cols = np.where(np.abs(self.X[0] - x) < r)[0]
        rows = np.where(np.abs(self.Y[:, 0] - y) < r)[0]
        return np.s_[rows[0] : rows[-1] + 1, cols[0] : cols[-1] + 1] if len(rows) and len(cols) else None

    def ember(self, e, t):
        old = (t - e["birth"]) % LOOP
        if old > e["life"]:
            return None

        def place(a):
            angle = e["angle"] + e["turn"] * a - self.yaw
            far = e["far"] + e["open"] * a
            return np.array([far * np.cos(angle), e["low"] + e["climb"] * a + 0.04 * np.sin(5 * a + e["phase"]), far * np.sin(angle)])

        at, past = place(old), place(max(old - 0.07, 0))
        x = old / e["life"]
        return at[2], at, past, e["r"], float(smooth(0, 0.12, x) * smooth(1, 0.65, x)), x

    def spark(self, at, past, r, shown, x):
        view = self.box(at[0], at[1], 0.32)
        if not view:
            return
        d = past - at
        px, py = self.X[view] - at[0], self.Y[view] - at[1]
        u = np.clip((px * d[0] + py * d[1]) / max(d[0] ** 2 + d[1] ** 2, 1e-6), 0, 1)
        gap = np.hypot(px - u * d[0], py - u * d[1])
        wide = r * (1 - 0.75 * u)
        self.over("#F08A12", np.exp(-((gap / (wide * 2.4 + 0.004)) ** 2)) * 0.6 * shown, view)
        self.over("#FFF2B8" if x < 0.5 else "#FFCB4A", smooth(wide + 0.006, wide - 0.006, gap) * shown, view)

    def rock(self, rock, cx, cy, cz, t):
        """Un bloc : facettes de pierre claire, or du côté de la hache, fissure ardente."""
        r = rock.r
        view = self.box(cx, cy, r * 2.2)
        if not view:
            return
        x, y = (self.X[view] - cx) / r, (self.Y[view] - cy) / r
        normals = rock.normals @ rock.axes(t).T
        front, rear = normals[:, 2] > 0.02, normals[:, 2] < -0.02
        z = np.stack([(d - v[0] * x - v[1] * y) / v[2] for v, d in zip(normals[front], rock.far[front])])
        floor = np.max([(d - v[0] * x - v[1] * y) / v[2] for v, d in zip(normals[rear], rock.far[rear])], axis=0)
        order, face = np.sort(z, axis=0), np.argmin(z, axis=0)
        thick = order[0] - floor
        inward = -np.array([cx, cy + 0.1, cz])
        inward = inward / max(np.linalg.norm(inward), 1e-3)
        lit = np.clip(normals[front] @ SKY + rock.tone[front], 0, 1)
        hot = np.clip(normals[front] @ inward, 0, 1) ** 1.5
        color = rgb("#3B302E") + (rgb("#C9BBA8") - rgb("#3B302E")) * np.clip(0.1 + 0.95 * lit**1.2, 0, 1)[face][..., None]
        glow = np.clip(0.95 * hot, 0, 1)[face][..., None]
        color = color * (1 - 0.8 * glow) + rgb("#FFA51E") * 0.9 * glow
        ridge = smooth(0.09, 0.0, order[1] - order[0])[..., None] * (0.55 if r > 0.12 else 0.25)
        color = color + (np.where(glow > 0.35, rgb("#FFE08A"), rgb("#EFE4D2")) - color) * ridge
        if r > 0.12:
            vein = self.leak(x * 1.3 + rock.late * 50, y * 1.3 + 4)
            color = color + (rgb("#FFC03A") - color) * (np.exp(-((vein / 0.045) ** 2)) * smooth(0.25, 0.7, thick) * 0.85)[..., None]
        self.over("#2A1A10", smooth(-0.3, -0.12, thick) * 0.9, view)  # cerne sombre, lisible sur l'herbe
        self.over(color, smooth(-0.04, 0.1, thick), view)


VIEWS = {"colossus": (0.0, 336, True), "colossus_end": (np.pi / 2, 300, False)}

if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    for name, view in VIEWS.items():
        with Pool() as pool:
            frames = pool.map(Colossus(*view).draw, [i / FRAMES * LOOP for i in picked], chunksize=1)
        pack(frames, name, sys.argv[1], "#A87C45")
