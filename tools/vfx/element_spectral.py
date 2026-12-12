"""Feu spectral de la Faux Spectrale (doc 07 §3 bis) : UN SEUL dessin animé en boucle.

    python tools/vfx/element_spectral.py <dossier de sortie>

Un seul courant froid sort de l'orbe, passe sur le dos de la lame et monte en penchant vers la pointe. Il porte
tout : les langues de feu, les poussières et les âmes, qui naissent dans le feu, s'en détachent, montent avec
lui (leur queue est leur chemin passé) et se dissolvent. Couleur = chaleur : blanc menthe au pied, vert, puis
violet sombre au bout, qui détache aussi le feu de l'herbe.

La faux a sa lame en travers du manche : le dessin est couché sur la lame (`Mount` dans Config/BladeAuras),
s = distance au manche, n = vers le dos de la lame. La cambrure est dessinée ici, pas pliée par le jeu.

Sortie : spectral_sheath_1.png à _5.png : 3 colonnes x 4 lignes, 60 images de 336 x 256 px ; et la même
chose vue en bout de lame (caméra derrière le joueur, la lame pointe alors droit devant), au même instant,
spectral_end_sheath_1.png à _3.png : 5 colonnes x 4 lignes, 60 images de 200 x 256 px. Le jeu passe de l'une
à l'autre en fondu selon l'angle de la caméra (`End`).
"""
import sys

import numpy as np
from scipy.ndimage import gaussian_filter

from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 60, 20
LOOP = FRAMES / RATE
CELL_H, OVER = 256, 3
PX = 4.6 / (336 * OVER)  # studs par pixel de calcul, les mêmes dans les deux vues
TILT = np.radians(24)
UP = np.array([np.sin(TILT), np.cos(TILT)])  # le courant : vers le dos, en penchant vers la pointe
SIDE = np.array([UP[1], -UP[0]])
RISE = 1.5  # vitesse du courant (studs/s)
GUARD, TIP = 0.1, 3.1  # la lame
ORB, ORB_R = (0.0, 0.64), 0.165

FIRE = [(0.0, "#3B1584"), (0.13, "#5A2AB8"), (0.24, "#12955A"), (0.42, "#1FD873"), (0.64, "#6BFFAE"), (0.84, "#C9FFE2"), (1.0, "#FAFFFC")]


def spine(s):
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return 0.31 - 0.72 * t**1.6


def edge(s):
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    return spine(s) - 0.62 * np.sqrt(1 - t)


class Spectral:
    """La lame vue de côté."""

    cell_w, left = 336, -0.6
    up, side = UP, SIDE
    spine = staticmethod(spine)

    def __init__(self):
        self.px = PX
        self.width = self.cell_w * OVER * PX
        self.floor = 1.0  # où les âmes sont visibles : de côté, la lame cache elle-même leur queue
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            self.left + (np.arange(self.cell_w * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        rng = np.random.default_rng(12)
        self.cells = (13, 24)
        self.sway = Noise(5, 40, 8)
        self.tear = [Noise(6, 64, self.cells[0]), Noise(7, 96, self.cells[1])]
        self.tongues = []
        s, big = GUARD + 0.1, True
        while s < TIP - 0.02:
            u = (s - GUARD) / (TIP - GUARD)
            height = (rng.uniform(0.72, 1.0) if big else rng.uniform(0.3, 0.48)) * (0.8 + 0.35 * u)
            self.tongues.append((s, height, rng.uniform(0.25, 0.34) * (1 if big else 0.8), rng.integers(1, 4), rng.uniform(), rng.uniform()))
            s += rng.uniform(0.22, 0.33)
            big = not big
        # Âmes : naissances régulières, jamais deux voisines de suite
        self.souls = [
            dict(s=at, birth=k * LOOP / 4, size=size, life=2.35, sway=way)
            for k, (at, size, way) in enumerate([(1.0, 1.1, 1), (2.15, 0.86, -1), (0.55, 0.8, -1), (1.65, 1.0, 1)])
        ]
        self.motes = [
            dict(
                s=rng.uniform(0.0, TIP),
                birth=rng.uniform(0, LOOP),
                life=rng.uniform(0.9, 1.8),
                speed=RISE * rng.uniform(0.45, 0.8),
                r=rng.choice([0.014, 0.019, 0.026]),
                side=rng.uniform(-0.25, 0.25),
            )
            for _ in range(22)
        ]

    def drift(self, root, lift, t):
        """Écart en travers du courant : la même onde pour le feu, les âmes et les poussières."""
        flow = lift / (RISE * LOOP)
        turn = t / LOOP
        big = self.sway(root * 1.7, flow * 8 - turn * 8)
        fine = self.sway(root * 3.9 + 17, flow * 16 - turn * 16)
        return (0.38 * big + 0.1 * fine) * np.clip(lift / 0.5, 0, 1.4)

    def fire(self, t, source, low, high, tongues):
        """Chaleur du feu né sur la ligne `source(s)`, entre low et high."""
        turn = t / LOOP
        root = self.S
        for _ in range(5):
            h = (self.N - source(root) + 0.06) / self.up[1]
            root = 0.5 * root + 0.5 * (self.S - h * self.up[0])
        lift = np.clip(h, 0, None)
        flow = lift / (RISE * LOOP)
        foot = root + self.drift(root, lift, t)
        reach = np.zeros_like(foot) + 0.07
        for s, height, wide, beat, phase, phase2 in tongues:
            now = height * (0.84 + 0.22 * np.sin(2 * np.pi * (beat * turn + phase)) + 0.1 * np.sin(2 * np.pi * (4 * turn + phase2)))
            reach = np.maximum(reach, now * np.clip(1 - np.abs(foot - s) / wide, 0, 1) ** 0.75)
        reach = reach * smooth(low - 0.08, low + 0.06, foot) * smooth(high + 0.05, high - 0.05, foot)
        heat = 1 - lift / np.maximum(reach, 1e-3)
        a = self.tear[0](foot * 5, flow * self.cells[0] - turn * self.cells[0])
        b = self.tear[1](foot * 10, flow * self.cells[1] - turn * self.cells[1])
        rip = np.clip(lift / 0.6, 0, 1)
        heat = heat + (0.8 * a + 0.32 * b) * (0.12 + 0.9 * rip) - 0.04 * rip
        thin = 0.31 * np.sqrt(np.clip((high + 0.02 - self.S) / (high - low), 0, 1))  # la lame cache le pied, sauf à la pointe
        return np.where((reach > 0.02) & (h > -np.minimum(0.12, thin)), heat, -1)

    def rim(self, t):
        """Sous le tranchant : le même courant file vers la pointe et s'effiloche."""
        down = edge(self.S) - self.N
        x = self.S - RISE * t
        period = RISE * LOOP
        a = self.tear[0](down * 3 + 3, x / period * self.cells[0])
        b = self.tear[1](down * 5 + 9, x / period * self.cells[1])
        u = (self.S - GUARD) / (TIP - GUARD)
        thick = (0.17 + 0.2 * a + 0.08 * b) * smooth(0, 0.15, u) * smooth(1.0, 0.86, u)
        heat = 1 - np.clip(down + 0.05, 0, None) / np.maximum(thick + 0.05, 0.01)
        return np.where((u > 0) & (u < 1) & (down > -0.31 * np.sqrt(np.clip(1 - u, 0, 1))), heat * 0.8, -1)

    def tail(self, t):
        """Après la pointe, le courant de la lame continue en une mèche qui ondule et remonte."""
        x = np.clip(self.S - TIP + 0.25, 0, None)
        turn = t / LOOP
        wave = 0.12 * np.sin(2 * np.pi * (x * 0.9 - 3 * turn)) * np.clip(x / 0.5, 0, 1)
        center = spine(np.array(TIP)) + 0.02 + 0.42 * x**2 + wave
        long = 0.8 + 0.12 * np.sin(2 * np.pi * 2 * turn)
        wide = 0.12 * np.clip(1 - x / long, 0, 1) ** 0.7 * smooth(0, 0.3, x)
        a = self.tear[0](self.N * 4, (x - RISE * t) / (RISE * LOOP) * self.cells[0])
        heat = 1 - np.abs(self.N - center) / np.maximum(wide, 1e-3) - 0.75 * x / long + 0.5 * a * np.clip(x / 0.5, 0, 1)
        return np.where((x > 0) & (wide > 0.004), heat, -1)

    def soul(self, soul, age, t):
        """Une âme : bosse du feu qui s'étire, se détache et monte. Renvoie (densité, contour, visage)."""
        size = soul["size"]
        life = age / soul["life"]
        count = 34
        u = np.linspace(0, 1, count)  # 0 : sommet de la tête, 1 : bout de la queue
        grow = float(smooth(0.0, 0.3, life))
        long = 0.95 * size * (0.45 + 0.55 * grow)
        head = -0.16 + 0.75 * age  # hauteur du sommet : une âme pèse plus que le feu, le courant la porte moins vite
        lift = head + 0.2 * size - u * long
        root = np.full(count, soul["s"])
        # La queue passe où la tête est passée : même onde, lue plus bas dans le courant
        sway = 0.16 * soul["sway"] * np.sin(2 * np.pi * (u * 0.75 - 2 * t / LOOP)) * (0.15 + u)
        off = 0.55 * self.drift(root, np.clip(lift, 0, None), t) + sway * size
        ps = soul["s"] + lift * self.up[0] + off * self.side[0]
        pn = float(self.spine(np.array(soul["s"]))) + lift * self.up[1] + off * self.side[1]
        r = 0.185 * size * (0.55 + 0.45 * grow)
        body = np.where(u < 0.22, np.sqrt(np.clip(1 - ((0.22 - u) / 0.22) ** 2, 0, 1)), (1 - (u - 0.22) / 0.78) ** 0.85)
        body = np.maximum(body * (1 + 0.1 * np.sin(2 * np.pi * (u * 3.2 - 4 * t / LOOP)) * smooth(0.3, 0.6, u)), 0)
        field = np.full(self.S.shape, -9.0)
        where_u = np.zeros(self.S.shape)
        pad = int((r + 0.2) / self.px)
        col = ((ps - self.left) / self.px).astype(int)
        row = ((self.high / 2 - pn) / self.px).astype(int)
        y0, y1 = max(row.min() - pad, 0), min(row.max() + pad, self.S.shape[0])
        x0, x1 = max(col.min() - pad, 0), min(col.max() + pad, self.S.shape[1])
        if y0 >= y1 or x0 >= x1:
            return None
        box = np.s_[y0:y1, x0:x1]
        S, N = self.S[box], self.N[box]
        best, at = np.full(S.shape, -9.0), np.zeros(S.shape)
        for k in range(count):
            d = r * body[k] - np.hypot(S - ps[k], N - pn[k])
            at = np.where(d > best, u[k], at)
            best = np.maximum(best, d)
        # Repère de la tête : axe = direction du corps
        c = int(0.24 * count)
        axis = np.array([ps[0] - ps[c + 4], pn[0] - pn[c + 4]])
        axis /= max(np.hypot(*axis), 1e-6)
        # Le visage reste droit : il ne suit l'inclinaison du corps qu'à moitié
        axis = 0.5 * axis + 0.5 * np.array([0.0, 1.0])
        axis /= np.hypot(*axis)
        dx = ((S - ps[c]) * axis[1] - (N - pn[c]) * axis[0]) / r
        dy = ((S - ps[c]) * axis[0] + (N - pn[c]) * axis[1]) / r
        # Petits bras : deux virgules sur les côtés
        for sign in (1, -1):
            for v in np.linspace(0, 1, 7):
                ax, ay = sign * (0.85 + 0.62 * v), -0.75 + 0.5 * v**2 + 0.12 * np.sin(2 * np.pi * (2 * t / LOOP + 0.3 * sign))
                d = r * (0.27 * (1 - 0.5 * v) - np.hypot(dx - ax, dy - ay))
                at = np.where(d > best, 0.35, at)
                best = np.maximum(best, d)
        eyes = np.minimum(np.hypot((dx - 0.38) / 0.75, (dy - 0.22) / 1.15), np.hypot((dx + 0.38) / 0.75, (dy - 0.22) / 1.15))
        mouth = np.hypot(dx / 0.75, (dy + 0.42) / 1.15)
        face = np.maximum(smooth(0.33, 0.22, eyes), smooth(0.28, 0.17, mouth)) * smooth(0.16, 0.34, life)
        # Queue en lambeaux, déchirée par le courant
        torn = self.tear[0](S * 6, N / (RISE * LOOP) * self.cells[0] - t / LOOP * self.cells[0])
        best = best + r * 0.75 * torn * smooth(0.45, 0.95, at) * (best > -0.5)
        field[box], where_u[box] = best, at
        whole = np.zeros(self.S.shape)
        whole[box] = face
        return field, where_u, whole, r

    def hot(self, t):
        blade = self.fire(t, spine, GUARD, TIP, self.tongues)
        orb = self.fire(t, lambda s: np.full_like(s, ORB[1] + 0.04), -0.13, 0.15, [(0.0, 0.62, 0.17, 2, 0.2, 0.6), (0.08, 0.36, 0.1, 3, 0.7, 0.1)])
        return np.maximum(np.maximum(blade, orb), np.maximum(self.rim(t), self.tail(t)))

    def draw(self, t):
        pre = np.zeros(self.S.shape + (3,))
        total = np.zeros(self.S.shape)

        def over(color, a):
            nonlocal pre, total
            pre = color * a[..., None] + pre * (1 - a[..., None])
            total = a + total * (1 - a)

        hot = self.hot(t)

        # Âmes, de la plus vieille à la plus jeune
        alive = []
        for soul in self.souls:
            for turn in (0, LOOP):
                age = t + turn - soul["birth"]
                if 0 < age < soul["life"]:
                    alive.append((age, soul))
        shapes = []
        for age, soul in sorted(alive, key=lambda x: -x[0]):
            made = self.soul(soul, age, t)
            if made:
                shapes.append((age / soul["life"],) + made)

        # Fumée violette : le feu refroidi, donc le même champ, plus large et plus doux
        cold = gaussian_filter(smooth(-0.42, 0.12, hot), 0.035 / self.px)
        over(np.broadcast_to(rgb("#3A1676"), pre.shape), cold * 0.5)
        glow = gaussian_filter(smooth(0.1, 0.5, hot), 0.085 / self.px) * 0.4
        over(np.broadcast_to(rgb("#1FD873"), pre.shape), glow)
        halo = np.exp(-(((self.S - ORB[0]) ** 2 + (self.N - ORB[1]) ** 2) / (0.3 + 0.02 * np.sin(2 * np.pi * 2 * t / LOOP)) ** 2))
        over(np.broadcast_to(rgb("#6BFFAE"), pre.shape), halo * 0.7)

        a = smooth(0.0, 0.08, hot) * (0.6 + 0.36 * smooth(0.12, 0.5, hot))
        over(ramp(FIRE, np.clip(hot, 0, 1) ** 1.25 * 0.97), a)

        for m in self.motes:
            for turn in (0, LOOP):
                age = t + turn - m["birth"]
                if not 0 < age < m["life"]:
                    continue
                x = age / m["life"]
                lift = m["speed"] * age
                off = float(self.drift(np.array([m["s"]]), np.array([lift]), t)[0]) + m["side"] * x
                s = m["s"] + lift * self.up[0] + off * self.side[0]
                n = float(self.spine(np.array(m["s"]))) + lift * self.up[1] + off * self.side[1]
                r = m["r"] * float(smooth(0, 0.15, x)) * (1 - x**2)
                if r < 0.003:
                    continue
                d = np.hypot(self.S - s, self.N - n)
                over(np.broadcast_to(rgb("#6BFFAE"), pre.shape), np.exp(-((d / (r * 2.2)) ** 2)) * 0.5)
                over(np.broadcast_to(rgb("#EFFFF6"), pre.shape), smooth(r + 0.004, r - 0.004, d))

        for life, field, u, face, r in shapes:
            # Se dissout par la queue, rongée par la même déchirure que le feu
            gone = float(smooth(0.6, 0.97, life))
            bite = self.tear[0](self.S * 5, self.N / (RISE * LOOP) * self.cells[0] - t / LOOP * self.cells[0])
            inner = field / r
            shown = smooth(-0.012, 0.012, field - r * np.clip(1.9 * gone - 0.5 + 0.7 * bite * (gone > 0) + 0.6 * gone * u, 0, 2))
            fade = (1 - 0.75 * smooth(0.35, 1.0, u)) * (1 - 0.5 * gone) * self.floor
            # Lueur autour, contour clair, dedans plus transparent
            around = gaussian_filter(shown * fade, 0.05 / self.px)
            over(np.broadcast_to(rgb("#12804E"), pre.shape), np.clip(around * 1.3, 0, 1) * 0.5)
            rim = smooth(0.42, 0.04, inner) * smooth(0.8, 0.2, u)
            body = ramp([(0, "#1FC870"), (0.45, "#5BF5A0"), (1, "#C4FFDF")], np.clip(0.42 + 0.5 * rim - 0.45 * smooth(0.25, 0.9, u), 0, 1))
            body = body * (1 - 0.6 * gone) + rgb("#7A4BD8") * 0.6 * gone
            over(body, shown * fade * (0.72 + 0.24 * rim))
            over(np.broadcast_to(rgb("#0B3A2C"), pre.shape), face * shown * np.clip(1 - 2.2 * gone, 0, 1) * 0.95)

        side = np.minimum(np.minimum(self.S - self.left, self.left + self.width - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.12, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, self.cell_w, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, self.cell_w, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#1FD873"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


class End(Spectral):
    """La lame vue en bout : toute sa longueur se superpose, les flammes montent en torche derrière l'orbe."""

    cell_w, left = 200, -200 * OVER * PX / 2
    up, side = np.array([0.0, 1.0]), np.array([1.0, 0.0])

    @staticmethod
    def spine(x):
        return -0.3 + 0.9 * np.asarray(x) ** 2

    def __init__(self):
        super().__init__()
        # Centre, hauteur, demi-largeur, battement : des gouttes de feu qui se fondent en une seule torche
        self.drops = [(-0.23, 1.15, 0.34, 2, 0.1), (0.0, 1.75, 0.42, 1, 0.45), (0.22, 1.3, 0.35, 3, 0.8), (0.04, 0.8, 0.56, 2, 0.6)]
        self.floor = smooth(0.0, 0.3, self.N - self.spine(self.S))
        # Les mêmes âmes au même âge : elles ne sautent pas quand la caméra tourne
        for soul, x in zip(self.souls, (0.36, -0.38, -0.3, 0.4)):
            soul["s"], soul["size"] = x, 0.84 * soul["size"]
        for m in self.motes:
            m["s"] = (m["s"] / TIP - 0.5) * 0.8

    def hot(self, t):
        turn = t / LOOP
        rise = np.clip(self.N + 0.48 - 1.1 * self.S**2, 0, None)  # hauteur depuis le bas de la lame, arrondi
        flow = rise / (RISE * LOOP)
        x = self.S - self.drift(np.zeros_like(rise), rise, t) * 0.62 * np.clip(rise / 0.9, 0, 1)
        heat = np.full(x.shape, -1.0)
        for center, height, wide, beat, phase in self.drops:
            v = rise / (height * (0.92 + 0.16 * np.sin(2 * np.pi * (beat * turn + phase))))
            half = wide * np.sqrt(np.clip(rise / 0.34, 0, 1)) * np.clip(1 - v, 0, 1) ** 0.8
            side = np.abs(x - center * (1 - 0.35 * v)) / np.maximum(half, 1e-3)
            heat = np.maximum(heat, np.where(half > 0.004, (1 - side**1.6) * (1 - 0.45 * v) * smooth(-0.1, 0.3, rise), -1))
        a = self.tear[0](x * 5, flow * self.cells[0] - turn * self.cells[0])
        b = self.tear[1](x * 9, flow * self.cells[1] - turn * self.cells[1])
        return heat + (0.75 * a + 0.3 * b) * (0.1 + 0.75 * np.clip(rise / 1.1, 0, 1)) * (heat > -0.9)


if __name__ == "__main__":
    from multiprocessing import Pool

    for view, name in ((Spectral, "spectral"), (End, "spectral_end")):
        with Pool() as pool:
            frames = pool.map(view().draw, [i / FRAMES * LOOP for i in range(FRAMES)])
        pack(frames, name, sys.argv[1], "#1FD873")
