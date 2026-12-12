"""Souffle du Wyrm (doc 07 §3 bis) : UN SEUL dessin animé en boucle, en deux calques.

    python tools/vfx/element_wyrm.py <dossier de sortie> [images]

Un dragon d'or s'enroule en spirale autour de la lame et tourne autour d'elle, un tour par boucle : sa tête
fait le tour de la pointe, son corps passe devant la lame puis derrière. Une fois par boucle il ouvre la
gueule et souffle une flamme dorée. Autour : flammes d'or, lueur d'émeraude, étincelles vertes.

Le dragon est calculé en 3D (sphères le long de la spirale, tampon de profondeur) puis vu de côté. Deux
calques : `wyrm` derrière la lame, avec tout ; `wyrm_over` devant la lame, avec seulement ce qui est du côté
de la caméra (`Over` dans Config/BladeAuras). Garde à gauche, pointe à droite, tête en haut (`Rise`).
Sortie : wyrm_sheath_N.png et wyrm_over_sheath_N.png : 2 colonnes x 4 lignes, 48 images de 512 x 236 px.
"""
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter

from element_dojo import LAMP
from element_fire import Noise, ramp
from element_sheath import pack, rgb, smooth

FRAMES, RATE = 48, 16
LOOP = FRAMES / RATE
CELL_W, CELL_H, OVER = 512, 236, 2
LEFT, WIDTH = 0.1, 8.2
GUARD, TIP = 0.98, 6.2  # la lame (studs depuis la prise)
BREATH = (1.35, 2.35)  # la flamme : début et fin (s)
RADIUS, PITCH, TURNS = 0.95, 2.35, 2.25  # la spirale : rayon, pas, nombre de tours
NOSE = 6.25  # la nuque, en studs depuis la prise
HEAD = 1.12  # taille de la tête

GOLD = [(0.0, "#4A2304"), (0.22, "#8E4F08"), (0.45, "#D18A14"), (0.66, "#F7BE2C"), (0.84, "#FFE27A"), (0.95, "#FFF6CF"), (1.0, "#FFFFFF")]
BELLY = [(0.0, "#7A4A10"), (0.4, "#D9A548"), (0.75, "#FFE7A8"), (1.0, "#FFFBEA")]
FLAME = [(0.0, "#7A2A04"), (0.25, "#D9620C"), (0.5, "#FFA21C"), (0.72, "#FFD54A"), (0.9, "#FFF4C2"), (1.0, "#FFFFFF")]
INK = "#4A2304"  # contour, pour rester lisible sur l'herbe comme sur le sable


def half(s):
    """Demi-largeur de la lame à la distance s (profil d'elder_wyrm_fang dans tools/blades/designs.py)."""
    t = np.clip((s - GUARD) / (TIP - GUARD), 0, 1)
    top = 0.86 + 0.2 * np.sin(np.pi * 0.8 / 1.1)
    w = np.where(t < 0.8, 0.86 + 0.2 * np.sin(np.pi * t / 1.1), top * np.maximum(1 - (t - 0.8) / 0.2, 0) ** 0.8)
    return w / 2


def bezier(a, b, c, n=24):
    u = np.linspace(0, 1, n)[:, None]
    return (1 - u) ** 2 * np.array(a) + 2 * u * (1 - u) * np.array(b) + u**2 * np.array(c)


def cone(px, py, a, b, ra, rb):
    """Distance signée à un segment arrondi dont le rayon passe de ra à rb."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    h = np.clip(((px - a[0]) * dx + (py - a[1]) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(px - a[0] - dx * h, py - a[1] - dy * h) - (ra + (rb - ra) * h)


def stroke(px, py, points, ra, rb):
    """Trait le long d'une courbe, rayon de ra à rb."""
    out = np.full(px.shape, 9.0)
    n = len(points) - 1
    for k in range(n):
        out = np.minimum(out, cone(px, py, points[k], points[k + 1], ra + (rb - ra) * k / n, ra + (rb - ra) * (k + 1) / n))
    return out


def spike(px, py, base, tip, wide):
    """Pointe triangulaire, distance signée approchée."""
    return cone(px, py, base, tip, wide, 0.0)


class Wyrm:
    def __init__(self):
        self.px = WIDTH / (CELL_W * OVER)
        self.high = CELL_H * OVER * self.px
        self.S, self.N = np.meshgrid(
            LEFT + (np.arange(CELL_W * OVER) + 0.5) * self.px, self.high / 2 - (np.arange(CELL_H * OVER) + 0.5) * self.px
        )
        blade = (self.S > GUARD) & (self.S < TIP) & (np.abs(self.N) < half(self.S))
        self.out = distance_transform_edt(~blade) * self.px
        self.deep = distance_transform_edt(blade) * self.px
        self.fire = [Noise(3, 64, 8), Noise(4, 64, 16), Noise(5, 32, 6)]
        rng = np.random.default_rng(23)
        self.sparks = [
            dict(at=np.array([rng.uniform(0.4, 7.8), rng.uniform(-1.8, 1.8)]), birth=rng.uniform(0, LOOP), life=rng.uniform(0.5, 1.3), go=np.array([rng.uniform(0.2, 0.9), rng.uniform(0.0, 0.5)]),
                 r=rng.choice([0.02, 0.03, 0.045]), green=rng.uniform() < 0.6)
            for _ in range(46)
        ]  # fmt: skip

    def over(self, color, a, view=None):
        view = np.s_[:, :] if view is None else view
        color = rgb(color) if isinstance(color, str) else color
        self.pre[view] = color * a[..., None] + self.pre[view] * (1 - a[..., None])
        self.total[view] = a + self.total[view] * (1 - a)

    def box(self, x, y, r):
        c0, c1 = int((x - r - LEFT) / self.px), int((x + r - LEFT) / self.px) + 1
        r0, r1 = int((self.high / 2 - y - r) / self.px), int((self.high / 2 - y + r) / self.px) + 1
        c0, r0 = max(c0, 0), max(r0, 0)
        return np.s_[r0:r1, c0:c1] if c1 > c0 and r1 > r0 and c0 < self.S.shape[1] and r0 < self.S.shape[0] else None

    def spiral(self, t):
        """Ligne du corps en 3D (s, n, z vers la caméra), de la nuque à la queue, tournée de `t`."""
        theta = np.linspace(0, 2 * np.pi * TURNS, 1400)
        phi = theta + 2 * np.pi * t / LOOP
        x = theta / theta[-1]
        # La nuque se redresse vers la pointe, la queue se resserre sur la garde
        radius = RADIUS * (1 - 0.25 * smooth(0.85, 1.0, x)) * (0.82 + 0.18 * smooth(0.0, 0.08, x))
        line = np.stack([NOSE - PITCH * theta / (2 * np.pi), radius * np.cos(phi), radius * np.sin(phi)], 1)
        arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        return line, arc, phi

    def body(self, t):
        """Le corps : des sphères le long de la spirale, gardées dans un tampon de profondeur. Rend la couleur,
        la couverture et la profondeur de chaque pixel."""
        line, arc, phi = self.spiral(t)
        length = arc[-1]
        x = arc / length
        radius = 0.23 * (0.82 + 0.18 * smooth(0, 0.1, x)) * (1 - 0.86 * smooth(0.45, 1.0, x)) + 0.008
        way = np.gradient(line, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        out = np.stack([np.zeros_like(phi), np.cos(phi), np.sin(phi)], 1)  # vers l'extérieur de la spirale
        out -= way * np.sum(out * way, 1, keepdims=True)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        side = np.cross(way, out)
        shape = self.S.shape
        depth = np.full(shape, -9.0)
        color = np.zeros(shape + (3,))
        kind = np.zeros(shape, np.int8)
        for k in range(0, len(line), 2):
            at, r = line[k], radius[k]
            view = self.box(at[0], at[1], r)
            if not view:
                continue
            dx, dy = self.S[view] - at[0], self.N[view] - at[1]
            d2 = dx * dx + dy * dy
            inside = d2 < r * r
            dz = np.sqrt(np.clip(r * r - d2, 0, None))
            z = at[2] + dz
            win = inside & (z > depth[view])
            if not win.any():
                continue
            normal = np.stack([dx, dy, dz]) / r
            # Écailles : rangs de 0,09 stud le long du corps, 9 colonnes autour, en quinconce
            along = (arc[k] + np.tensordot(way[k], normal, 1) * r) / 0.09
            around = np.arctan2(np.tensordot(side[k], normal, 1), np.tensordot(out[k], normal, 1))
            col = around / (2 * np.pi) * 9 + 0.5 * (np.floor(along) % 2)
            fx, fy = along % 1, col % 1 - 0.5
            edge = 0.55 * (2 * fy) ** 2
            rim = np.clip(smooth(0.16, 0.0, np.abs(fx - edge)) + 0.6 * smooth(0.08, 0.0, 0.5 - np.abs(fy)), 0, 1)
            light = np.clip(np.tensordot(LAMP, normal, 1), 0, 1)
            tone = np.clip(0.12 + 0.85 * light, 0, 1) * (1 - 0.38 * rim)
            paint = ramp(GOLD, tone)
            belly = smooth(-0.35, -0.6, np.tensordot(out[k], normal, 1))  # le ventre contre la lame
            plates = 1 - 0.35 * smooth(0.06, 0.0, np.abs(along / 1.8 % 1 - 0.5) - 0.42)
            paint = paint * (1 - belly[..., None]) + ramp(BELLY, np.clip(0.2 + 0.75 * light, 0, 1) * plates) * belly[..., None]
            paint = paint + (1 - paint) * (0.6 * smooth(0.85, 0.98, light) * (1 - rim))[..., None]
            sub_d, sub_c, sub_k = depth[view], color[view], kind[view]
            sub_d[win], sub_c[win], sub_k[win] = z[win], paint[win], 1
        # Crêtes du dos : une toutes les 0,16 stud, dressées vers l'extérieur, couchées vers la queue
        for u in np.arange(0.3, length - 0.3, 0.16):
            k = int(np.searchsorted(arc, u))
            r = radius[k]
            base = line[k] + out[k] * r * 0.7
            tip = line[k] + out[k] * r * 2.0 + way[k] * r * 1.2
            view = self.box(base[0], base[1], r * 2.2)
            if not view:
                continue
            d = spike(self.S[view], self.N[view], base[:2], tip[:2], r * 0.36)
            z = (base[2] + tip[2]) / 2
            win = (d < 0) & (z > depth[view])
            lit = np.clip(0.5 + 0.5 * ((self.S[view] - base[0]) * way[k][0] + (self.N[view] - base[1]) * way[k][1]) / r, 0, 1)
            sub_d, sub_c, sub_k = depth[view], color[view], kind[view]
            sub_d[win], sub_c[win], sub_k[win] = z, ramp(GOLD, 0.42 + 0.42 * lit)[win], 2
        return line, color, depth, kind

    def head(self, t, nape, turn):
        """La tête, de profil, posée sur la nuque et tournée de `turn` (radians) vers le haut."""
        beat = t / LOOP
        mouth = smooth(BREATH[0] - 0.2, BREATH[0] + 0.1, t) * smooth(BREATH[1] + 0.25, BREATH[1] - 0.05, t)
        jaw = np.radians(6 + 26 * mouth + 2 * np.sin(2 * np.pi * beat))
        center = nape + np.array([np.cos(turn), np.sin(turn)]) * 0.36 * HEAD
        view = self.box(*center, 1.4 * HEAD)
        ca, sa = np.cos(turn), np.sin(turn)
        gx, gy = self.S[view] - center[0], self.N[view] - center[1]
        px, py = (gx * ca + gy * sa) / HEAD, (-gx * sa + gy * ca) / HEAD  # repère de la tête : x vers l'avant, y vers le haut
        soft = self.px * 1.2 / HEAD

        def paint(d, base, glow=0.0, outline=0.022):
            """Une pièce en relief : dôme calculé sur sa distance au bord, éclairé d'en haut à gauche."""
            if outline:
                self.over(INK, smooth(soft, -soft, d - outline), view)
            dome = np.sqrt(np.clip(-d / 0.12, 0, 1))
            gy_, gx_ = np.gradient(dome)
            light = np.clip(0.35 + 0.5 * dome + 18 * (-gx_ * LAMP[0] * ca + gy_ * LAMP[1]) * self.px * 40, 0, 1)
            self.over(ramp(GOLD, np.clip(base + 0.55 * light + glow, 0, 1)), smooth(soft, -soft, d), view)

        wag = 0.06 * np.sin(2 * np.pi * beat * 2)
        # Corne arrière, crinière de flammes, puis la tête elle-même
        paint(stroke(px, py, bezier((-0.42, 0.12), (-0.76, 0.26), (-1.1, 0.14 + wag)), 0.045, 0.008), 0.0, outline=0.016)
        for k, (y0, length, lift) in enumerate([(0.18, 0.62, 0.35), (0.06, 0.72, 0.18), (-0.06, 0.66, 0.02), (-0.16, 0.5, -0.14)]):
            flick = 0.07 * np.sin(2 * np.pi * beat * 3 + k * 1.7)
            d = stroke(px, py, bezier((-0.32, y0), (-0.32 - length * 0.6, y0 + lift * 0.5 + flick), (-0.32 - length, y0 + lift + flick)), 0.085, 0.0)
            self.over("#FF8A1C", np.exp(-np.clip(d, 0, 9) / 0.05) * 0.5, view)
            paint(d, 0.1, outline=0.016)
        lower = (-0.12, -0.06)
        ja, jb = np.cos(-jaw), np.sin(-jaw)
        lx, ly = (px - lower[0]) * ja + (py - lower[1]) * jb, -(px - lower[0]) * jb + (py - lower[1]) * ja
        jawd = cone(lx, ly, (0, 0), (0.56, -0.02), 0.085, 0.045)
        for x0 in (0.18, 0.34, 0.48):  # dents du bas
            jawd = np.minimum(jawd, spike(lx, ly, (x0, 0.02), (x0 + 0.015, 0.1), 0.024) + 0.0)
        for k, x0 in enumerate((0.02, 0.18, 0.32)):  # barbe
            d = spike(lx, ly, (x0, -0.06), (x0 - 0.3, -0.34 - 0.05 * k + 0.04 * np.sin(2 * np.pi * beat * 2 + k)), 0.05)
            paint(d, 0.0, outline=0.016)
        # L'intérieur de la gueule, entre les deux mâchoires
        ang = np.arctan2(py - lower[1], px - lower[0])
        gape = (ang < np.radians(-2)) & (ang > -jaw + np.radians(1)) & (np.hypot(px - lower[0], py - lower[1]) < 0.6)
        self.over(ramp(FLAME, 0.15 + 0.7 * mouth * np.clip(np.hypot(px - lower[0], py - lower[1]) / 0.6, 0, 1)), gape.astype(float) * 0.98, view)
        paint(jawd, 0.02)
        skull = np.minimum(np.hypot((px + 0.2) / 0.31, (py - 0.06) / 0.23) * 0.23 - 0.23, cone(px, py, (-0.05, 0.05), (0.56, 0.0), 0.15, 0.085))
        skull = np.minimum(skull, np.hypot(px - 0.56, py - 0.045) - 0.085)
        for x0 in (0.16, 0.3, 0.44):  # dents du haut
            skull = np.minimum(skull, spike(px, py, (x0, -0.06), (x0 + 0.015, -0.15), 0.024))
        paint(skull, 0.05)
        paint(cone(px, py, (-0.2, 0.17), (0.08, 0.155), 0.034, 0.018), 0.05, outline=0.012)  # arcade
        nostril = np.hypot((px - 0.58) / 0.03, (py - 0.08) / 0.018) - 1
        self.over(INK, smooth(0.2, -0.2, nostril) * 0.8, view)
        eye = np.hypot((px + 0.02) / 0.06, (py - 0.105) / 0.032)
        self.over("#2FE085", np.exp(-np.clip(eye - 1, 0, 99) ** 2 / 3) * 0.75, view)
        self.over(ramp([(0, "#0A7A4A"), (0.6, "#3DDC84"), (1, "#EFFFF4")], np.clip(1.1 - eye, 0, 1)), smooth(1.08, 0.92, eye), view)
        paint(stroke(px, py, bezier((-0.4, 0.2), (-0.72, 0.5), (-1.12, 0.56 + wag)), 0.05, 0.008), 0.12, outline=0.016)  # corne avant
        for k, (start, mid, end) in enumerate([((0.5, -0.02), (0.1, -0.55), (-0.7, -0.45)), ((0.46, 0.06), (0.15, 0.55), (-0.45, 0.72))]):
            sway = 0.09 * np.sin(2 * np.pi * beat * 2 + k * 2)
            d = stroke(px, py, bezier(start, (mid[0], mid[1] + sway), (end[0], end[1] - sway)), 0.018, 0.004)
            self.over("#FFE27A", smooth(soft, -soft, d), view)

        # Le souffle : un jet de flamme qui part de la gueule
        if mouth > 0.01:
            aim = turn - jaw / 2
            root = center + HEAD * np.array([np.cos(turn) * 0.62 - np.sin(turn) * -0.06, np.sin(turn) * 0.62 + np.cos(turn) * -0.06])
            ux, uy = np.cos(aim), np.sin(aim)
            jet = self.box(*(root + np.array([ux, uy]) * 0.7), 1.0)
            if jet:
                qx, qy = self.S[jet] - root[0], self.N[jet] - root[1]
                along, across = qx * ux + qy * uy, -qx * uy + qy * ux
                reach = 1.3 * smooth(BREATH[0], BREATH[0] + 0.35, t) * (1 + 0.15 * np.sin(t * 9))
                wide = 0.05 + 0.28 * np.clip(along / 1.3, 0, 1) ** 0.8
                lick = self.fire[0](across * 6 + 3, along * 5 - t * 14) * 0.5 + self.fire[1](across * 12 + 9, along * 10 - t * 28) * 0.3
                core = np.clip(1 - np.abs(across) / (wide * (1 + 0.6 * lick)), 0, 1) * smooth(-0.05, 0.08, along) * smooth(reach, reach * 0.55, along)
                core = core * (0.75 + 0.5 * lick)
                fade = smooth(BREATH[1] + 0.2, BREATH[1] - 0.15, t)
                self.over("#FF7A14", np.clip(core * 1.6, 0, 1) ** 0.7 * 0.55 * fade, jet)
                self.over(ramp(FLAME, np.clip(core * 1.25, 0, 1)), np.clip(core * 1.8, 0, 1) * fade, jet)
                self.over("#7DFFB8", np.clip(core * 2.0 - 1.4, 0, 1) * 0.0 + smooth(0.02, 0.0, np.abs(np.abs(across) - wide * 1.25)) * core.clip(0, 0.4) * fade, jet)

    def draw(self, t):
        shape = self.S.shape
        beat = t / LOOP
        line, body, depth, kind = self.body(t)
        seen = kind > 0
        # Contour : autour du dragon, et là où un tour passe devant un autre
        away = distance_transform_edt(~seen) * self.px
        jump = np.zeros(shape, bool)
        for axis in (0, 1):
            step = np.abs(np.diff(depth, axis=axis)) > 0.12
            if axis == 0:
                jump[1:] |= step
                jump[:-1] |= step
            else:
                jump[:, 1:] |= step
                jump[:, :-1] |= step
        jump |= (np.diff(kind, axis=1, prepend=kind[:, :1]) != 0) & seen
        ink = (away > 0) & (away < 0.024)
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        self.over(INK, ink.astype(float))
        self.over(body, seen.astype(float))
        self.over(INK, (jump & seen).astype(float) * 0.85)
        dragon_d = np.where(seen | ink, np.where(seen, depth, 0.0), -9.0)
        # La tête, au bout de la spirale, de profil : elle suit la nuque autour de la pointe
        neck = line[0]
        lean = np.arctan2(line[0][1] - line[12][1], line[0][0] - line[12][0])
        turn = np.radians(14) + 0.35 * lean + np.radians(3) * np.sin(2 * np.pi * beat)
        body_pre, body_total = self.pre, self.total
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        self.head(t, neck[:2], turn)
        head_pre, head_total = self.pre, self.total
        head_z = neck[2] + 0.12
        under = (dragon_d > head_z) & (head_total > 0)  # un tour du corps passe devant la tête
        keep = np.where(under, 1 - body_total, 1.0)
        head_total = head_total * keep
        head_pre = head_pre * keep[..., None]
        dragon_pre = head_pre + body_pre * (1 - head_total[..., None])
        dragon_total = head_total + body_total * (1 - head_total)
        dragon_d = np.where(head_total > 0.5, np.maximum(dragon_d, head_z), dragon_d)
        dragon_d = np.where(dragon_total > 0.01, np.where(head_total > 0.5, head_z, dragon_d), -9.0)

        # Calque de derrière : lueur de la lame, flammes, le dragon entier, puis découpé au ras de la lame
        self.pre, self.total = np.zeros(shape + (3,)), np.zeros(shape)
        lick = np.clip(1 + 1.2 * self.fire[2](self.out * 3 + 5, self.S * 3 - 8 * beat), 0.15, 2.4)
        self.over("#0F8A52", np.exp(-((self.out / 0.55) ** 2)) * 0.45)
        self.over("#FFB21C", np.exp(-((self.out / (0.12 + 0.1 * lick)) ** 2)) * 0.85)
        self.over("#FFF6C8", smooth(0.03 + 0.02 * lick, 0.0, self.out) * 0.9)
        halo = gaussian_filter(dragon_total, 0.16 / self.px)
        flare = gaussian_filter(dragon_total, 0.05 / self.px)
        gap = distance_transform_edt(dragon_total < 0.5) * self.px
        burn = self.fire[0](self.S * 6 + 3 * beat, self.N * 1.6 - 9 * beat) * 0.65 + self.fire[1](self.S * 13 - 6 * beat, self.N * 3.5 - 18 * beat) * 0.35
        reach = np.clip(0.04 + 0.45 * np.clip(burn + 0.12, 0, 1) ** 1.5, 0, 0.5)
        flames = np.clip(1 - gap / np.maximum(reach, 1e-3), 0, 1) ** 0.8 * smooth(0.0, 0.03, gap)
        self.over("#0F8A52", np.clip(gaussian_filter(dragon_total, 0.3 / self.px) * 0.6, 0, 0.5))
        self.over("#E0700C", np.clip(halo * 1.5, 0, 0.45))
        self.over(ramp(FLAME, np.clip(0.3 + 0.7 * flames, 0, 1)), np.clip(flames * 1.6, 0, 0.95))
        self.over("#FFE27A", np.clip(flare * 1.4 - 0.4, 0, 0.6))
        self.pre = dragon_pre + self.pre * (1 - dragon_total[..., None])
        self.total = dragon_total + self.total * (1 - dragon_total)
        cut = smooth(0.035, 0.005, self.deep)
        self.pre, self.total = self.pre * cut[..., None], self.total * cut
        for m in self.sparks:
            old = (t - m["birth"]) % LOOP
            if old > m["life"]:
                continue
            x = old / m["life"]
            at = m["at"] + m["go"] * old
            view = self.box(*at, m["r"] * 5)
            if not view:
                continue
            shown = float(smooth(0, 0.15, x) * smooth(1, 0.55, x))
            dx, dy = np.abs(self.S[view] - at[0]), np.abs(self.N[view] - at[1])
            star = np.exp(-np.hypot(dx, dy) / (m["r"] * 0.5)) + np.exp(-dx / (m["r"] * 0.25) - dy / (m["r"] * 2.2)) * 0.8 + np.exp(-dy / (m["r"] * 0.25) - dx / (m["r"] * 2.2)) * 0.8
            self.over("#2FE085" if m["green"] else "#FFB21C", np.clip(star * 0.5, 0, 1) * shown, view)
            self.over("#F2FFF6" if m["green"] else "#FFF6CF", np.clip(star - 0.6, 0, 1) * shown, view)
        back = self.finish(self.pre, self.total)
        # Calque de devant : seulement ce qui est du côté de la caméra, sans découpe
        front = smooth(0.02, 0.14, dragon_d)
        return back, self.finish(dragon_pre * front[..., None], dragon_total * front)

    def finish(self, pre, total):
        side = np.minimum(np.minimum(self.S - LEFT, LEFT + WIDTH - self.S), self.high / 2 - np.abs(self.N))
        keep = smooth(0.01, 0.16, side)
        pre, total = pre * keep[..., None], total * keep
        pre = pre.reshape(CELL_H, OVER, CELL_W, OVER, 3).mean((1, 3))
        total = total.reshape(CELL_H, OVER, CELL_W, OVER).mean((1, 3))
        color = np.where(total[..., None] > 1e-3, pre / np.maximum(total[..., None], 1e-3), rgb("#E9A51C"))
        return np.dstack([np.clip(color, 0, 1), np.clip(total, 0, 1)])


def one(t):
    return Wyrm().draw(t)


if __name__ == "__main__":
    from multiprocessing import Pool

    picked = range(FRAMES) if len(sys.argv) < 3 else [int(i) for i in sys.argv[2].split(",")]
    with Pool(6) as pool:
        frames = pool.map(one, [i / FRAMES * LOOP for i in picked], chunksize=1)
    pack([f[0] for f in frames], "wyrm", sys.argv[1], "#E9A51C")
    pack([f[1] for f in frames], "wyrm_over", sys.argv[1], "#E9A51C")
