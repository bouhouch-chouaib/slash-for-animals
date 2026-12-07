"""Dessins des lames (doc 05 §5, couleurs du doc 07 §3 bis), construits avec kit.py.

À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
    import sys; sys.path.insert(0, REPO + r"\\tools\\blades")
    import designs; designs.reload(); print(designs.build(["EmberFang"]))
Chaque lame devient une collection nommée par son Id (pièces <Id>_<clé>), à importer avec
ropilot_blender_import ; `build` rend aussi où tombe la prise par rapport au bas-centre de l'import.

Règles (art bible §4 bis) : archétype oui, arme précise d'une œuvre non. Pas de couteau suisse rouge
à croix, pas de garde en flamme ni de kanji, pas de plaque de fer brute pour les épées géantes.
"""

import importlib
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import kit  # noqa: E402
from kit import Matrix, color, mix, ramp, smooth, where  # noqa: E402

OUT = os.path.join(HERE, "out")
INK = "#0B0E1A"


def reload():
    importlib.reload(kit)


# --- Textures communes ---------------------------------------------------------------------


def steel(u, v, body="#C9CED6", bevel="#F2F5F9", spine="#8E96A3", bevel_from=0.7, sheen=True):
    """Acier : dos plus sombre, biseau clair vers le tranchant, fil blanc, reflet en biais."""
    out = mix(body, bevel, smooth(bevel_from, bevel_from + 0.12, u))
    out = where(u < 0.05, spine, out)
    out = where(u > 0.965, "#FFFFFF", out)
    if sheen:
        band = np.abs((v * 6 - u * 1.2) % 1.6 - 0.8)
        out = out + 0.07 * (band < 0.12)[..., None]
    return out


def wood(u, v, base="#8A5A3C", dark="#6B4128", light="#A4714D", lines=7.0):
    """Bois : fibres le long de la pièce (v), qui ondulent un peu, et deux nœuds."""
    grain = 0.5 + 0.5 * np.sin(u * 2 * math.pi * lines + 1.6 * np.sin(v * 9 + u * 4) + 0.6 * np.sin(v * 31))
    out = mix(dark, light, grain**2.2)
    for ku, kv in ((0.3, 0.35), (0.7, 0.72)):
        d = ((u - ku) / 0.05) ** 2 + ((v - kv) / 0.025) ** 2
        out = mix(out, dark, np.clip(1.3 - d, 0, 1))
    return mix(out, base, 0.4)


def wrap(u, v, base, light, dark_edge, cord="#1A1520", around=4, along=7):
    """Tressage de poignée : losanges de couleur entre des cordons croisés."""
    a, c = u * around, v * along
    d1 = np.abs(((a + c) % 1) - 0.5)
    d2 = np.abs(((a - c) % 1) - 0.5)
    on_cord = (d1 > 0.36) | (d2 > 0.36)
    inside = np.clip((0.36 - np.maximum(d1, d2)) / 0.36, 0, 1)
    diamond = mix(dark_edge, light, inside**0.7)
    diamond = mix(diamond, base, 0.25)
    shine = np.clip(1 - np.abs(np.maximum(d1, d2) - 0.43) / 0.05, 0, 1) * 0.35
    cord_color = color(cord) + shine[..., None] * color("#5A5066")
    return where(on_cord, cord_color, diamond)


def rivet(b, key, z, half=0.11, radius=0.03, y=0.0):
    verts = b.lathe(key, [(-half, radius, radius), (half, radius, radius)], sides=8)
    b.transform(key, verts, Matrix.Translation((0, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))


# --- 1. Couteau de poche (Commun, acier) ---------------------------------------------------


def pocket_knife(b):
    def blade_paint(u, v):
        out = steel(u, v)
        nick = ((u - 0.18) / 0.06) ** 2 + ((v - 0.2) / 0.05) ** 2 < 1  # encoche pour l'ongle
        return where(nick, "#7D8592", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=10)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wood(u, v), 128, 256), smooth_angle=40)
    b.part("Steel", "#B8BEC8", bevel=0.008)

    def profile(t):
        s = max(0.0, (t - 0.55) / 0.45)
        spine = -0.14 + 0.13 * s**1.8
        e = max(0.0, (t - 0.35) / 0.65)
        edge = 0.15 - 0.16 * e**2.2
        return spine, max(edge - spine, 0.0), 0.065 - 0.03 * t

    b.blade("Blade", 0.42, 1.62, profile)
    b.lathe("Handle", [(-0.58, 0.1, 0.15), (0.3, 0.1, 0.15), (0.34, 0.097, 0.145)], sides=14, uv=True)
    b.lathe("Steel", [(0.3, 0.106, 0.156), (0.44, 0.098, 0.15)], sides=14)  # mitre
    b.lathe("Steel", [(-0.68, 0.085, 0.125), (-0.56, 0.106, 0.156)], sides=14)  # talon
    for z in (0.15, -0.35):
        rivet(b, "Steel", z, half=0.112, radius=0.032)


# --- 2. Couteau du chasseur (Commun, acier + cuir) -----------------------------------------


def hunter_knife(b):
    def blade_paint(u, v):
        out = steel(u, v)
        fuller = (u > 0.16) & (u < 0.27) & (v > 0.06) & (v < 0.58)
        out = where(fuller, mix("#7D8592", "#A9B1BD", smooth(0.16, 0.27, u)), out)
        return out

    def leather(u, v):
        band = (v * 16) % 1
        shade = 0.85 + 0.15 * np.sin(np.floor(v * 16) * 2.3)
        out = color("#8A5A3C") * shade[..., None]
        out = where(band < 0.12, "#3A2418", out)
        accent = (np.floor(v * 16) % 5 == 2) & (band >= 0.12)
        return where(accent, "#B5452A", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=10)
    b.part("Handle", image=b.texture("Handle", leather, 64, 256), smooth_angle=40)
    b.part("Steel", "#A9B1BD", bevel=0.01)

    def profile(t):
        spine = -0.19 if t < 0.62 else -0.19 + 0.21 * ((t - 0.62) / 0.38) ** 0.9
        edge = 0.23 - 0.22 * max(0.0, (t - 0.4) / 0.6) ** 2.0
        return spine, max(edge - spine, 0.0), 0.08 - 0.04 * t

    b.blade("Blade", 0.46, 1.98, profile)
    b.plate("Steel", kit.octagon(0.085, 0.34, 0.5), 0.38, 0.47)
    b.lathe(
        "Handle",
        [(-0.7, 0.11, 0.13), (-0.4, 0.125, 0.15), (0.0, 0.12, 0.145), (0.3, 0.115, 0.14), (0.38, 0.11, 0.135)],
        sides=14,
        uv=True,
    )
    b.lathe("Steel", [(-0.84, 0.1, 0.12), (-0.8, 0.13, 0.155), (-0.7, 0.12, 0.145)], sides=14)  # pommeau
    # Dents de scie sur le dos
    for i in range(4):
        z = 0.62 + i * 0.1
        b.slab("Steel", [(-0.175, z), (-0.175, z + 0.1), (-0.25, z + 0.1)], 0.028)


# --- 4. Machette de brousse (Commun, acier noirci + vert) ----------------------------------


def bush_machete(b):
    def blade_paint(u, v):
        out = mix("#4A5062", "#5C6478", smooth(0.0, 0.7, u))
        out = mix(out, "#DDE2EA", smooth(0.78, 0.86, u))
        out = where(u > 0.97, "#FFFFFF", out)
        out = where(u < 0.04, "#2B2F3A", out)
        # Feuille gravée près de la base (rappel de la technique « pluie de feuilles »)
        # Feuille en amande, pointe vers la pointe de la lame, nervure et deux veines
        lu, lv = (u - 0.42) / 0.3, (v - 0.13) / 0.075
        leaf = (np.abs(lu) < (1 - lv**2) * (0.75 - 0.35 * lv)) & (np.abs(lv) < 1)
        vein = leaf & ((np.abs(lu) < 0.09) | (np.abs(np.abs(lu) - 0.6 * (lv + 0.6)) < 0.08))
        out = where(leaf, "#4CE05A", out)
        out = where(vein, "#2F6B4F", out)
        scratch = (np.abs((v * 40 + u * 7) % 3 - 1.5) < 0.04) & (u > 0.1) & (u < 0.75)
        return where(scratch, "#5A6070", out)

    def grip(u, v):
        ridge = (v * 22) % 1
        out = mix("#2F6B4F", "#5CC46A", smooth(0.2, 0.8, np.sin(ridge * math.pi)))
        return mix(out, "#3FA34D", 0.35)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=10)
    b.part("Handle", image=b.texture("Handle", grip, 64, 256), smooth_angle=40)
    b.part("Dark", "#2E3240", bevel=0.01)

    def profile(t):
        if t <= 0.86:
            w = 0.34 + 0.3 * min(t / 0.82, 1.0) ** 1.3
        else:
            w = 0.64 * (1 - (t - 0.86) / 0.14)
        return -0.17, max(w, 0.0), 0.085 - 0.035 * t

    b.blade("Blade", 0.38, 3.15, profile, ts=[i / 24 * 0.86 for i in range(25)] + [0.86 + 0.14 * i / 4 for i in range(1, 4)])
    b.lathe(
        "Handle",
        [
            (-0.85, 0.12, 0.15), (-0.78, 0.145, 0.175), (-0.6, 0.12, 0.145), (-0.45, 0.13, 0.155),
            (-0.3, 0.115, 0.14), (-0.15, 0.13, 0.155), (0.0, 0.115, 0.14), (0.15, 0.125, 0.15), (0.32, 0.11, 0.135),
        ],
        sides=14,
        uv=True,
    )  # fmt: skip
    b.lathe("Dark", [(0.3, 0.12, 0.15), (0.42, 0.105, 0.14)], sides=14)  # virole


# --- 5. Bokken du dojo (Peu commun, bois) --------------------------------------------------


def dojo_bokken(b):
    def grain(u, v):
        return wood(u, v, base="#C98A4B", dark="#A86E36", light="#E3AC6C", lines=4.0)

    def handle_paint(u, v):
        # Bois plus foncé, ruban de grip noir enroulé en spirale
        out = wood(u, v, base="#B0743C", dark="#8C5A2C", light="#C98A4B", lines=6.0)
        tape = ((u + v * 5) % 1) < 0.55
        return where(tape, mix("#2A2230", "#3E3448", smooth(0.0, 0.55, (u + v * 5) % 1)), out)

    b.part("Blade", image=b.texture("Blade", grain), smooth_angle=50)
    b.part("Handle", image=b.texture("Handle", handle_paint, 64, 256), smooth_angle=50)
    b.part("Black", "#1E1B22", bevel=0.012)

    b.blade("Blade", 0.66, 4.4, kit.katana_profile(0.36, 0.32, 0.24, 0.18, 0.25, kissaki=0.12), section="oval", ts=kit.katana_ts(0.12))
    b.lathe(
        "Handle",
        [(-1.3, 0.09, 0.12), (-1.26, 0.125, 0.165), (-0.6, 0.135, 0.175), (0.5, 0.13, 0.17), (0.7, 0.115, 0.17)],
        sides=14,
        uv=True,
    )
    b.plate("Black", kit.ellipse(0.36, 0.42, 20), 0.55, 0.66)  # tsuba en caoutchouc du dojo
    b.lathe("Black", [(0.65, 0.16, 0.2), (0.71, 0.14, 0.185)], sides=14)
    b.lathe("Black", [(-1.32, 0.1, 0.13), (-1.24, 0.14, 0.18), (-1.18, 0.14, 0.18)], sides=14)  # embout


# --- 8. Wakizashi d'argent (Peu commun, argent + bleu) -------------------------------------


def silver_wakizashi(b):
    def blade_paint(u, v):
        edge = 0.6 + 0.07 * np.sin(v * 2 * math.pi * 7) + 0.03 * np.sin(v * 2 * math.pi * 19)
        out = mix("#C3CCD8", "#E8EEF5", smooth(0.0, 0.5, u))
        out = where(u >= edge, mix("#F4F8FC", "#FFFFFF", smooth(edge, 1.0, u)), out)
        line = np.abs(u - edge) < 0.035
        glow = (u > edge) & (u < edge + 0.1)
        out = where(glow, mix("#9FD0FF", "#F4F8FC", (u - edge) / 0.1), out)
        out = where(line, "#2E9BFF", out)
        out = where(u < 0.05, "#8E9AAB", out)
        band = np.abs((v * 4 - u * 1.0) % 1.4 - 0.7)
        return out + 0.08 * (band < 0.07)[..., None]

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#2E9BFF", "#7CC4FF", "#1B5FB0", INK)), smooth_angle=40)
    b.part("Silver", "#D8DEE9", bevel=0.01)
    b.part("Blue", "#2E9BFF", bevel=0.006)

    b.blade("Blade", 0.7, 3.5, kit.katana_profile(0.36, 0.3, 0.1, 0.065, 0.18), ts=kit.katana_ts())
    b.plate("Silver", kit.rounded_rect(0.1, 0.22, 0.04), 0.68, 0.86, taper=0.95)  # habaki
    b.plate("Silver", kit.rounded_rect(0.26, 0.31, 0.09), 0.58, 0.68)  # garde
    b.plate("Blue", kit.rounded_rect(0.19, 0.24, 0.06), 0.675, 0.695)
    b.plate("Blue", kit.rounded_rect(0.19, 0.24, 0.06), 0.565, 0.585)
    b.lathe("Handle", [(-0.86, 0.12, 0.145), (0.0, 0.128, 0.155), (0.5, 0.122, 0.148)], sides=14, uv=True)
    b.lathe("Silver", [(0.47, 0.135, 0.16), (0.59, 0.132, 0.158)], sides=14)  # collier
    b.lathe("Silver", [(-0.98, 0.1, 0.125), (-0.94, 0.13, 0.155), (-0.84, 0.13, 0.155)], sides=14)  # pommeau
    for sign in (1, -1):
        b.gem("Silver", (sign * 0.125, 0.0, -0.22), 0.2, (sign, 0, 0))


# --- 9. Croc de Braise (Rare, feu) ---------------------------------------------------------


def ember_fang(b):
    def blade_paint(u, v):
        wave = 0.5 + 0.5 * np.sin(v * 2 * math.pi * 8 + 0.8 * np.sin(v * 2 * math.pi * 3))
        edge = 0.56 - 0.22 * wave**4 - 0.16 * np.clip((v - 0.8) / 0.2, 0, 1)
        edge = edge + 0.06 * np.clip((0.12 - v) / 0.12, 0, 1)
        hot = u >= edge
        heat = np.clip((u - edge) / np.maximum(1 - edge, 1e-3), 0, 1)
        body = mix("#3A3345", "#6A6080", np.clip(1 - u / 0.08, 0, 1))  # obsidienne, dos clair
        glow = np.clip(1 - (edge - u) / 0.16, 0, 1) * (~hot)
        body = mix(body, "#C2301A", 0.9 * glow)
        fire = ramp([(0, "#FF3B1F"), (0.3, "#FF6A2B"), (0.68, "#FFD23F"), (0.9, "#FFD23F"), (1, "#FFF3C4")], heat)
        rim = (u - edge >= 0) & (u - edge < 0.025)
        fire = where(rim, "#D42A14", fire)
        out = where(hot, fire, body)
        rng = np.random.default_rng(7)
        h, w = u.shape
        yy, xx = np.ogrid[:h, :w]
        for _ in range(26):
            row = int(rng.uniform(0.04, 0.92) * (h - 1))
            cx = (edge[row, 0] - rng.uniform(0.05, 0.3)) * (w - 1)
            r = rng.uniform(1.2, 2.4)
            dot = ((xx - cx) ** 2 + ((yy - row) / 1.6) ** 2) <= r * r
            out = where(dot, "#FF6A2B" if rng.random() < 0.6 else "#FFD23F", out)
        return out

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#FF4A24", "#FF6A3A", "#B3200F")), smooth_angle=40)
    b.part("Iron", "#3A3542", smooth_angle=30, bevel=0.012)
    b.part("Ember", "#FF6A2B")
    b.part("Gold", "#F2A93B", bevel=0.01)
    b.part("Ivory", "#F2E4C8", smooth_angle=35)

    profile = kit.katana_profile(0.46, 0.38, 0.13, 0.08, 0.3)
    b.blade("Blade", 0.74, 4.5, profile, ts=kit.katana_ts())
    b.lathe("Handle", [(-1.25, 0.125, 0.15), (0.54, 0.135, 0.162)], sides=14, uv=True)
    oct_outline = kit.octagon(0.3, 0.4, 0.35)
    b.plate("Iron", oct_outline, 0.62, 0.74, taper=0.94)  # garde en mâchoire
    b.lathe("Iron", [(0.5, 0.15, 0.175), (0.62, 0.15, 0.175)], sides=14)  # collier
    b.lathe("Iron", [(-1.39, 0.14, 0.168), (-1.23, 0.145, 0.172)], sides=14)  # pommeau
    blade_z = (0.74, 4.5)

    def spine_at(t):
        return profile(t)[0]

    for t0, t1, height, half in ((0.1, 0.17, 0.17, 0.045), (0.22, 0.29, 0.13, 0.04)):
        z0 = blade_z[0] + t0 * (blade_z[1] - blade_z[0])
        z1 = blade_z[0] + t1 * (blade_z[1] - blade_z[0])
        b.slab("Iron", [(spine_at(t0) + 0.03, z0), (spine_at(t1) + 0.03, z1), (spine_at(t1) - height, z1 + 0.06)], half)
    b.plate("Ember", kit.octagon(0.33, 0.43, 0.35), 0.58, 0.63)
    b.lathe("Ember", [(0.49, 0.157, 0.182), (0.53, 0.157, 0.182)], sides=14)
    b.lathe("Ember", [(-1.26, 0.152, 0.178), (-1.22, 0.152, 0.178)], sides=14)
    for sign in (1, -1):
        b.gem("Ember", (sign * 0.13, 0.0, -0.35), 0.2, (sign, 0, 0))
    b.plate("Gold", kit.rounded_rect(0.085, 0.25, 0.03), 0.73, 0.92, taper=0.95)  # habaki
    for sign in (1, -1):
        b.spike("Ivory", (sign * 0.13, 0.14, 0.7), (sign * 0.1, 0.12, 1), (-sign, 0, 0), 0.62, 0.085, 0.07)
        b.spike("Ivory", (sign * 0.13, -0.16, 0.7), (sign * 0.08, -0.12, 1), (-sign, 0, 0), 0.42, 0.07, 0.06)
    b.spike("Ivory", (0, 0, -1.37), (0, 0.25, -1), (0, 1, 0), 0.22, 0.075, 0.04)


def scallop(rx, ry, lobes, depth, n=30):
    """Contour festonné (garde en vagues) : ellipse dont le rayon ondule `lobes` fois."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        r = 1 + depth * math.cos(lobes * a)
        pts.append((rx * r * math.cos(a), ry * r * math.sin(a)))
    return pts


# --- 11. Lame des Marées (Rare, eau : vagues d'estampe) ------------------------------------


def tide_edge(b):
    waves = 8

    def blade_paint(u, v):
        phase = (v * waves + 0.35 * u) % 1
        crest = 0.5 + 0.28 * phase**2.2  # le front de chaque vague monte puis retombe d'un coup
        crest = crest + 0.2 * np.clip((v - 0.84) / 0.16, 0, 1)
        d = u - crest
        out = ramp([(0, "#0E2F5C"), (0.2, "#12407A"), (0.5, "#1B5FB0"), (1, "#1B5FB0")], u)  # foncé : se détache du fond bleu des cartes
        water = mix("#7CC4FF", "#CFE9FF", smooth(0, 0.35, d))
        water = where((((d * 28) % 1) < 0.18) & (d > 0.06), "#3D9CF0", water)  # traits de gravure
        out = where(d >= 0, water, out)
        out = where((d >= 0) & (d < 0.07), "#FFF8EC", out)  # écume
        out = where((d < 0) & (d > -0.022), "#12407A", out)  # trait d'encre de l'estampe
        for k in range(waves):
            vk = (k + 0.95 - 0.35 * 0.74) / waves
            for du, dv, r in ((-0.06, -0.012, 0.035), (-0.13, -0.03, 0.025)):
                dot = ((u - (0.74 + du)) * 0.44) ** 2 + ((v - (vk + dv)) * 3.9) ** 2 < r * r
                out = where(dot, "#FFF8EC", out)
        out = where(u > 0.965, "#FFFFFF", out)
        return where(u < 0.04, "#0E2F5C", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#FFF8EC", "#FFFFFF", "#A9CBEA", "#1B5FB0")), smooth_angle=40)
    b.part("Deep", "#1B5FB0", bevel=0.01)
    b.part("Foam", "#FFF8EC", smooth_angle=40)
    b.part("Pearl", "#E8EEF5", bevel=0.008)
    b.part("Aqua", "#7CC4FF", smooth_angle=50)

    b.blade("Blade", 0.76, 4.75, kit.katana_profile(0.44, 0.36, 0.12, 0.075, 0.28), ts=kit.katana_ts())
    b.lathe("Handle", [(-1.28, 0.125, 0.15), (0.0, 0.132, 0.158), (0.52, 0.128, 0.154)], sides=14, uv=True)
    b.plate("Deep", scallop(0.3, 0.36, 6, 0.1), 0.62, 0.74, taper=0.96)  # garde en vagues
    b.plate("Foam", scallop(0.325, 0.385, 6, 0.1), 0.665, 0.695)
    b.plate("Pearl", kit.rounded_rect(0.085, 0.24, 0.03), 0.73, 0.92, taper=0.95)  # habaki
    b.lathe("Deep", [(0.5, 0.145, 0.17), (0.62, 0.145, 0.17)], sides=14)  # collier
    b.lathe("Foam", [(0.53, 0.151, 0.176), (0.57, 0.151, 0.176)], sides=14)
    b.lathe("Deep", [(-1.4, 0.13, 0.155), (-1.26, 0.14, 0.165)], sides=14)  # pommeau
    b.lathe("Aqua", [(-1.68, 0.012, 0.012), (-1.61, 0.06, 0.06), (-1.53, 0.095, 0.095), (-1.46, 0.09, 0.09), (-1.4, 0.05, 0.05)], sides=12)  # goutte
    for sign in (1, -1):
        b.gem("Foam", (sign * 0.135, 0.0, -0.3), 0.18, (sign, 0, 0))


# --- 14. Couperet du Titan (Épique, acier sombre + rouge) ----------------------------------
# Épée géante : profil de couperet (bout coupé en biais), dos cranté, garde massive aux quillons
# rabattus. Jamais la plaque de fer brute ni la lame percée de deux trous (doc 05 §5).


def titan_cleaver(b):
    def blade_paint(u, v):
        out = mix("#4A4E60", "#5C6175", smooth(0.0, 0.5, u))
        out = mix(out, "#C4C9D6", smooth(0.8, 0.9, u))  # fil clair, le reste reste sombre
        out = where(u > 0.96, "#F2F5F9", out)
        out = where((u > 0.145) & (u < 0.255), "#2A2D3A", out)
        out = where((u > 0.16) & (u < 0.24), "#C8142A", out)  # liseré rouge le long du dos
        band = np.abs((v * 3 - u * 0.8) % 1.2 - 0.6)
        return out + 0.05 * (band < 0.05)[..., None]

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#C8142A", "#E8434F", "#7A0C1A", around=4, along=11)), smooth_angle=40)
    b.part("Iron", "#2E3140", smooth_angle=30, bevel=0.015)
    b.part("Red", "#C8142A", bevel=0.008)
    b.part("Glow", "#FF3048", smooth_angle=40)

    cut = 0.86  # début du bout coupé en biais

    def profile(t):
        edge = 0.6 + 0.06 * t  # le tranchant s'élargit un peu vers le bout (couperet)
        spine, th = -0.56, 0.24 - 0.06 * t
        if t > cut:
            s = (t - cut) / (1 - cut)
            spine = -0.56 + (edge + 0.52) * s
            th *= 1 - 0.5 * s
        return spine, edge - spine, th

    ts = [i / 16 * cut for i in range(17)] + [cut + (1 - cut) * i / 6 for i in range(1, 6)]
    b.blade("Blade", 0.95, 5.7, profile, ts=ts)
    for z0, z1 in ((1.0, 1.85), (2.07, 2.92), (3.14, 3.99), (4.21, 4.9)):  # dos cranté
        b.box("Iron", (0, -0.59, (z0 + z1) / 2), (0.3, 0.18, z1 - z0))
    b.plate("Iron", kit.octagon(0.22, 0.95, 0.25), 0.66, 0.95, taper=0.95)  # garde
    for sign in (1, -1):
        b.slab("Iron", [(sign * 0.8, 0.9), (sign * 0.98, 0.9), (sign * 1.04, 0.48), (sign * 0.9, 0.4)], 0.16)
        b.gem("Glow", (sign * 0.235, 0.0, 0.79), 0.34, (sign, 0, 0), height=0.3)
    b.plate("Red", kit.octagon(0.235, 0.965, 0.25), 0.76, 0.82)
    b.lathe("Handle", [(-1.45, 0.15, 0.17), (0.62, 0.16, 0.18)], sides=14, uv=True)
    b.lathe("Iron", [(0.55, 0.18, 0.2), (0.68, 0.18, 0.2)], sides=8)  # collier
    b.lathe("Iron", [(-0.52, 0.172, 0.192), (-0.42, 0.172, 0.192)], sides=8)  # bague entre les mains
    b.lathe("Iron", [(-1.75, 0.12, 0.13), (-1.62, 0.2, 0.22), (-1.45, 0.2, 0.22)], sides=8)  # pommeau
    b.lathe("Glow", [(-1.6, 0.208, 0.228), (-1.54, 0.208, 0.228)], sides=8)


# --- 15. Rail du Tonnerre (Épique, foudre : jaune + cyan) ----------------------------------
# Lame presque droite, dos jaune en zigzag, rail d'énergie cyan en tirets, garde en éclairs.


def thunder_rail(b):
    def blade_paint(u, v):
        out = mix("#DDE6F2", "#F4F8FC", smooth(0.3, 0.8, u))
        zig = 2 * np.abs((v * 16) % 1 - 0.5)
        bound = 0.1 + 0.05 * zig
        out = where(u < bound, mix("#FFC21A", "#FFE14D", smooth(0, 0.1, u)), out)
        out = where((u >= bound) & (u < bound + 0.025), "#1F2A44", out)
        out = where((u > 0.88) & (u <= 0.92), "#5BE8FF", out)
        out = where(u > 0.92, mix("#C9F8FF", "#FFFFFF", smooth(0.92, 1, u)), out)
        band = np.abs((v * 5 - u * 1.2) % 1.5 - 0.75)
        return out + 0.07 * (band < 0.08)[..., None]

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#FFE14D", "#FFF3A0", "#C99A00", "#1F2A44")), smooth_angle=40)
    b.part("Navy", "#1F2A44", bevel=0.01)
    b.part("Bolt", "#FFE14D", smooth_angle=20, bevel=0.008)
    b.part("Silver", "#D8DEE9", bevel=0.008)
    b.part("Glow", "#5BE8FF", smooth_angle=20)

    z0, z1 = 0.76, 4.9
    profile = kit.katana_profile(0.4, 0.34, 0.11, 0.07, 0.05, kissaki=0.16)
    b.blade("Blade", z0, z1, profile, ts=kit.katana_ts(0.16))
    for i in range(7):  # rail d'énergie : tirets en biais qui traversent la lame
        ta, tb = 0.05 + i * 0.11, 0.125 + i * 0.11
        ya, wa, tha = profile(ta)
        yb, wb, _ = profile(tb)
        za, zb = z0 + ta * (z1 - z0), z0 + tb * (z1 - z0)
        outline = [(ya + 0.21 * wa, za), (ya + 0.29 * wa, za + 0.06), (yb + 0.29 * wb, zb + 0.06), (yb + 0.21 * wb, zb)]
        b.slab("Glow", outline, tha * (0.4 + 0.1 * 0.29 / 0.32) + 0.006)
    b.box("Navy", (0, 0, 0.69), (0.3, 0.52, 0.14))  # cœur de la garde
    for sign in (1, -1):
        b.slab("Bolt", [(sign * 0.2, 0.62), (sign * 0.5, 0.8), (sign * 0.5, 0.95), (sign * 0.2, 0.76)], 0.07)
        b.slab("Bolt", [(sign * 0.42, 0.8), (sign * 0.54, 0.95), (sign * 0.8, 0.44)], 0.06)
        b.gem("Glow", (sign * 0.15, 0.0, 0.69), 0.2, (sign, 0, 0))
    b.plate("Silver", kit.rounded_rect(0.08, 0.22, 0.03), 0.74, 0.9, taper=0.95)  # habaki
    b.lathe("Handle", [(-1.28, 0.12, 0.148), (0.0, 0.128, 0.156), (0.52, 0.124, 0.15)], sides=14, uv=True)
    b.lathe("Navy", [(0.48, 0.14, 0.168), (0.62, 0.14, 0.168)], sides=10)  # collier
    b.lathe("Navy", [(-1.4, 0.12, 0.15), (-1.26, 0.135, 0.162)], sides=10)  # pommeau
    b.lathe("Glow", [(-1.37, 0.141, 0.168), (-1.32, 0.141, 0.168)], sides=10)
    b.spike("Bolt", (0, 0, -1.4), (0, 0.3, -1), (0, 1, 0), 0.32, 0.08, 0.06)


# --- 18. Faux Spectrale (Légendaire, violet + vert spectral) -------------------------------
# Lame de faux au bout d'un long manche (prise à deux mains, gabarit Config/TrainingWeapons.Scythe) :
# la lame part vers le tranchant (+Y, −Z dans Roblox) et retombe ; orbe spectral au sommet.


def spectral_scythe(b):
    def blade_paint(u, v):
        out = ramp([(0, "#3B1C6E"), (0.15, "#5B2BA0"), (0.55, "#A24BFF"), (1, "#A24BFF")], u)
        wisp = np.abs(((v * 4 + 0.15 * np.sin(u * 7)) % 1) - 0.5) < 0.022
        out = where(wisp & (u > 0.12) & (u < 0.55), mix(out, "#C88BFF", 0.7), out)  # traînées de fantôme
        flame = 0.66 + 0.05 * np.sin(v * 2 * math.pi * 5 + 1.3 * u) + 0.03 * np.sin(v * 2 * math.pi * 13)
        out = mix(out, "#7CFFB2", smooth(flame - 0.08, flame, u))
        out = where(u > flame + 0.18, mix("#7CFFB2", "#E6FFF1", smooth(flame + 0.18, 1.0, u)), out)
        return where(u < 0.04, "#2A1450", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Shaft", image=b.texture("Shaft", lambda u, v: wood(u, v, "#3A2E4A", "#2B2238", "#5A4872", 5.0), 64, 512), smooth_angle=50)
    b.part("Grip", image=b.texture("Grip", lambda u, v: wrap(u, v, "#A24BFF", "#C88BFF", "#5B2BA0", INK), 128, 256), smooth_angle=50)
    b.part("Iron", "#3A3542", bevel=0.012)
    b.part("Bone", "#E8E0F0", smooth_angle=40)
    b.part("Glow", "#7CFFB2", smooth_angle=50)

    b.lathe("Shaft", [(-2.3, 0.1, 0.1), (3.2, 0.1, 0.1)], sides=10, uv=True)
    for za, zb in ((-0.42, 0.42), (-1.72, -0.88)):  # les deux prises
        b.lathe("Grip", [(za, 0.122, 0.122), (zb, 0.122, 0.122)], sides=10, uv=True)
        for z in (za - 0.06, zb):
            b.lathe("Bone", [(z, 0.135, 0.135), (z + 0.06, 0.135, 0.135)], sides=10)
    b.lathe("Iron", [(-2.42, 0.12, 0.12), (-2.28, 0.12, 0.12)], sides=10)  # talon
    b.spike("Iron", (0, 0, -2.42), (0, 0, -1), (0, 1, 0), 0.4, 0.1, 0.0)

    def profile(t):
        return -0.31 + 0.72 * t**1.6, 0.62 * (1 - t) ** 0.5, 0.12 - 0.07 * t

    verts = b.blade("Blade", 0.0, 3.0, profile, ts=[i / 22 for i in range(22)])
    b.transform("Blade", verts, Matrix.Translation((0, 0.1, 2.84)) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
    b.box("Iron", (0, 0, 3.0), (0.3, 0.36, 0.42))  # douille de la lame
    b.spike("Iron", (0, -0.15, 3.05), (0, -1, 0.15), (0, 0, -1), 0.5, 0.1, 0.15)  # ergot arrière
    b.lathe("Iron", [(3.2, 0.13, 0.13), (3.3, 0.08, 0.08)], sides=10)
    b.lathe(
        "Glow",
        [(3.31, 0.03, 0.03), (3.36, 0.11, 0.11), (3.44, 0.165, 0.165), (3.52, 0.165, 0.165), (3.6, 0.11, 0.11), (3.65, 0.03, 0.03)],
        sides=10,
    )  # orbe spectral
    for k in range(3):  # griffes d'os qui tiennent l'orbe
        a = 2 * math.pi * k / 3 + math.pi / 2
        out = (math.cos(a), math.sin(a), 0)
        up = (out[0] * 0.35, out[1] * 0.35, 1)
        b.spike("Bone", (out[0] * 0.11, out[1] * 0.11, 3.25), up, (-out[0], -out[1], 0), 0.5, 0.045, 0.2)


def hsv(h, s, v):
    """Teinte (0-1) en couleur, pour les reflets arc-en-ciel."""
    h = np.asarray(h, dtype=float) % 1
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    v, p = np.full_like(h, v), np.full_like(h, p)
    r = np.choose(i, [v, q, p, p, t, v])
    g = np.choose(i, [t, v, v, q, p, p])
    b = np.choose(i, [p, p, t, v, v, q])
    return np.stack([r, g, b], axis=-1)


def star(r_out, r_in, points=4, turn=math.pi / 4):
    pts = []
    for k in range(points * 2):
        r = r_out if k % 2 == 0 else r_in
        a = math.pi * k / points + turn
        pts.append((r * math.cos(a), r * math.sin(a)))
    return pts


def line_slab(b, key, pts, width, half_x):
    """Trait épais dans le plan de la lame (fissure, nervure) : une plaque par segment."""
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        dy, dz = y1 - y0, z1 - z0
        n = math.hypot(dy, dz) or 1
        oy, oz = -dz / n * width / 2, dy / n * width / 2
        b.slab(key, [(y0 + oy, z0 + oz), (y1 + oy, z1 + oz), (y1 - oy, z1 - oz), (y0 - oy, z0 - oz)], half_x)


def segment_distance(u, v, a, b_, scale):
    """Distance (en studs, d'après `scale` = largeur, longueur de la lame) de chaque pixel au segment."""
    su, sv = scale
    pu, pv = u * su, v * sv
    au, av, bu, bv = a[0] * su, a[1] * sv, b_[0] * su, b_[1] * sv
    du, dv = bu - au, bv - av
    t = np.clip(((pu - au) * du + (pv - av) * dv) / max(du * du + dv * dv, 1e-9), 0, 1)
    return np.hypot(pu - (au + t * du), pv - (av + t * dv))


# --- 19. Jumelles Givre-Braise (Légendaire, doubles lames : feu à droite, glace à gauche) ---
# Deux modèles : « FrostEmberTwins » (main droite) et « FrostEmberTwins_Left » (main gauche), même
# silhouette, élément différent. Garde en croissant (jamais en flamme).


def twin(b, element):
    fire = element == "fire"

    def blade_paint(u, v):
        if fire:
            out = ramp([(0, "#B3200F"), (0.35, "#FF4A24"), (0.75, "#FF6A2B"), (0.92, "#FFD23F"), (1, "#FFF3C4")], u)
            wave = 0.5 + 0.5 * np.sin(v * 2 * math.pi * 6 - u * 4)
            out = mix(out, "#FFD23F", 0.35 * (wave > 0.85) * (u > 0.3))  # chaleur qui ondule
        else:
            out = ramp([(0, "#4F8FC0"), (0.3, "#9FD3F5"), (0.85, "#CFEFFF"), (1, "#FFFFFF")], u)
            cell = np.abs(((u * 5 + v * 14) % 1) - 0.5) < 0.04
            cell |= np.abs(((u * 5 - v * 14) % 1) - 0.5) < 0.04
            out = where(cell & (u > 0.15) & (u < 0.8), mix(out, "#FFFFFF", 0.6), out)  # givre
        out = where(u > 0.965, "#FFFFFF", out)
        return where(u < 0.04, "#7A140A" if fire else "#2F6A9A", out)

    palette = ("#FF6A2B", "#FFA060", "#B3200F") if fire else ("#9FD3F5", "#E6F6FF", "#4F8FC0")
    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, *palette, INK), 128, 256), smooth_angle=40)
    b.part("Metal", "#3A3542" if fire else "#D8DEE9", bevel=0.01)
    b.part("Glow", "#FF8A3D" if fire else "#9FE8FF", smooth_angle=40)
    b.part("Accent", "#FFD23F" if fire else "#CFEFFF", smooth_angle=30)

    b.blade("Blade", 0.62, 3.05, kit.katana_profile(0.3, 0.26, 0.09, 0.06, 0.2), ts=kit.katana_ts())
    b.lathe("Handle", [(-0.62, 0.11, 0.13), (0.0, 0.118, 0.138), (0.48, 0.112, 0.132)], sides=12, uv=True)
    # garde en croissant ouvert vers la lame
    outer = [(0.4 * math.cos(a), 0.74 + 0.4 * math.sin(a)) for a in np.linspace(math.radians(195), math.radians(345), 9)]
    inner = [(0.25 * math.cos(a), 0.74 + 0.25 * math.sin(a)) for a in np.linspace(math.radians(345), math.radians(195), 9)]
    b.slab("Metal", outer + inner, 0.085)
    b.box("Metal", (0, 0, 0.54), (0.24, 0.4, 0.1))
    for sign in (1, -1):
        b.gem("Glow", (sign * 0.12, 0.0, 0.54), 0.16, (sign, 0, 0))
        b.spike("Accent", (0, sign * 0.36, 0.66), (0, sign * 0.25, 1), (0, -sign, 0), 0.32 if fire else 0.42, 0.05, 0.06)
    b.lathe("Metal", [(-0.74, 0.1, 0.12), (-0.6, 0.125, 0.145)], sides=12)  # pommeau
    b.lathe("Glow", [(-0.7, 0.128, 0.148), (-0.66, 0.128, 0.148)], sides=12)


# --- 21. Lame Prisme (Mythique, cristal : blanc + arc-en-ciel) ------------------------------


def prism_blade(b):
    def blade_paint(u, v):
        out = hsv(v * 2.2 + u * 0.6, 0.42, 1.0)
        out = mix(out, "#FFFFFF", smooth(0.1, 0.0, np.abs(u - 0.5)))  # arête blanche
        facet = ((v * 18 + np.abs(u - 0.5) * 4) % 1) < 0.06
        out = where(facet, mix(out, "#FFFFFF", 0.5), out)  # facettes
        return where((u < 0.035) | (u > 0.965), "#FFFFFF", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=5)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#FFFFFF", "#FFFFFF", "#C9B8FF", "#3A3560")), smooth_angle=40)
    b.part("Silver", "#E3E8F2", bevel=0.01)
    b.part("Crystal", "#DCEBFF", smooth_angle=5)
    b.part("Glow", "#F4F0FF", smooth_angle=5)

    def profile(t):
        w = 0.44 - 0.08 * t if t < 0.78 else 0.3776 * (1 - (t - 0.78) / 0.22) ** 0.9
        return -w / 2, w, (0.15 - 0.04 * t) * (w / 0.44) ** 0.3

    ts = [i / 16 * 0.78 for i in range(17)] + [0.78 + 0.22 * i / 7 for i in range(1, 7)]
    b.blade("Blade", 0.78, 4.95, profile, section="double", ts=ts)
    b.plate("Silver", kit.ellipse(0.2, 0.3, 6, math.pi / 6), 0.62, 0.78, taper=0.92)  # garde hexagonale
    for k in range(6):  # couronne de cristaux autour de la garde
        a = 2 * math.pi * k / 6 + math.pi / 6
        out = (0.16 * math.cos(a), 0.26 * math.sin(a), 0.7)
        verts = b.lathe("Crystal", [(0, 0.05, 0.05), (0.22, 0.05, 0.05), (0.32, 0.005, 0.005)], sides=6)
        tilt = Matrix.Rotation(math.radians(55), 4, (-math.sin(a), math.cos(a), 0))
        b.transform("Crystal", verts, Matrix.Translation(out) @ tilt)
    for sign in (1, -1):
        b.gem("Glow", (sign * 0.2, 0.0, 0.7), 0.2, (sign, 0, 0))
    b.lathe("Handle", [(-1.25, 0.12, 0.145), (0.0, 0.128, 0.153), (0.52, 0.124, 0.148)], sides=12, uv=True)
    b.lathe("Silver", [(0.5, 0.14, 0.165), (0.62, 0.14, 0.165)], sides=6)  # collier
    b.lathe("Silver", [(-1.34, 0.13, 0.155), (-1.22, 0.14, 0.165)], sides=6)
    b.lathe("Crystal", [(-1.72, 0.005, 0.005), (-1.56, 0.1, 0.1), (-1.36, 0.1, 0.1)], sides=6)  # pommeau-cristal


# --- 22. Déchireuse du Néant (Mythique, épée géante noire + violet) -------------------------
# Lame noire au tranchant déchiré en dents de scie, fissures violettes lumineuses qui la
# traversent, liseré violet (jamais de grande surface noire sans reflet). Pas d'œil sur la garde.


def void_render(b):
    def blade_paint(u, v):
        out = mix("#0B0E1A", "#221A40", smooth(0.0, 0.7, u))
        streak = np.abs(((v * 7 - u * 1.5) % 1) - 0.5) < 0.03
        out = where(streak & (u > 0.1) & (u < 0.8), mix(out, "#3B2A80", 0.6), out)
        out = mix(out, "#5B2BFF", smooth(0.8, 0.93, u))  # liseré violet au tranchant
        out = where(u > 0.95, "#A88BFF", out)
        return where(u < 0.04, "#5B2BFF", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#5B2BFF", "#8A66FF", "#2A1470", INK, along=10)), smooth_angle=40)
    b.part("Void", "#151829", smooth_angle=30, bevel=0.015)
    b.part("Glow", "#7A4BFF", smooth_angle=30)

    z0, z1 = 0.95, 5.9
    teeth, t_a, t_b = 6, 0.08, 0.78

    def profile(t):
        th = 0.22 - 0.06 * t
        if t <= t_b:
            edge = 0.6
            if t >= t_a:
                saw = ((t - t_a) / (t_b - t_a) * teeth) % 1
                edge = 0.5 + 0.14 * (1 - saw / 0.75) if saw < 0.75 else 0.5 + 0.14 * (saw - 0.75) / 0.25
            return -0.5, edge + 0.5, th
        s = (t - t_b) / (1 - t_b)
        spine = -0.5 + 0.5 * s**1.2
        edge = 0.6 - 0.58 * s
        return spine, max(edge - spine, 0.0), th * (1 - 0.5 * s)

    step = (t_b - t_a) / teeth
    ts = [0.0, 0.04, t_a]
    for k in range(teeth):
        ts += [t_a + k * step + 0.75 * step, t_a + (k + 1) * step]
    ts += [t_b + (1 - t_b) * i / 7 for i in range(1, 7)]
    b.blade("Blade", z0, z1, profile, ts=sorted(set(round(t, 5) for t in ts)))

    def at(t, u):
        ys, w, _ = profile(t)
        return ys + u * w, z0 + t * (z1 - z0)

    for t, wiggle in ((0.14, 0.03), (0.33, -0.03), (0.52, 0.04), (0.7, -0.02)):  # fissures
        pts = [at(t, 0.06), at(t + wiggle + 0.03, 0.25), at(t - 0.02, 0.42), at(t + 0.035, 0.6)]
        line_slab(b, "Glow", pts, 0.045, 0.118)
    for t in (0.2, 0.42, 0.64):  # épines du dos
        ya, za = at(t, 0.0)
        yb, zb = at(t + 0.07, 0.0)
        b.slab("Void", [(ya + 0.02, za), (yb + 0.02, zb), (ya - 0.22, zb + 0.12)], 0.06)
    b.plate("Void", kit.octagon(0.22, 0.82, 0.45), 0.66, 0.95, taper=0.92)  # garde
    for sign in (1, -1):
        b.slab("Void", [(sign * 0.7, 0.92), (sign * 0.84, 0.76), (sign * 1.12, 0.36), (sign * 0.86, 0.62)], 0.12)  # griffes
        b.gem("Glow", (sign * 0.22, 0.0, 0.8), 0.36, (sign, 0, 0), height=0.4)
    b.lathe("Handle", [(-1.45, 0.15, 0.17), (0.62, 0.16, 0.18)], sides=12, uv=True)
    b.lathe("Void", [(0.55, 0.18, 0.2), (0.68, 0.18, 0.2)], sides=8)
    b.lathe("Void", [(-1.62, 0.19, 0.21), (-1.45, 0.19, 0.21)], sides=8)  # pommeau
    b.lathe("Glow", [(-1.58, 0.198, 0.218), (-1.52, 0.198, 0.218)], sides=8)
    b.spike("Void", (0, 0, -1.62), (0, 0, -1), (0, 1, 0), 0.38, 0.13, 0.08)


# --- 23. Forgée-des-Étoiles (Cosmique, katana bleu nuit + or : constellations) --------------


def starforged(b):
    rng = np.random.default_rng(11)
    stars = [(rng.uniform(0.14, 0.8), rng.uniform(0.04, 0.88), rng.uniform(0.012, 0.026)) for _ in range(34)]
    groups = [sorted(stars[g : g + 4], key=lambda s: s[1]) for g in range(0, 20, 4)]
    scale = (0.46, 4.24)

    def blade_paint(u, v):
        out = ramp([(0, "#121A45"), (0.3, "#1F2A6B"), (0.8, "#2E3E9A"), (1, "#2E3E9A")], u)
        neb = 0.5 + 0.5 * np.sin(v * 2 * math.pi * 2.3 + u * 5) * np.sin(v * 2 * math.pi * 5.1 - u * 3)
        out = mix(out, "#5B3FB0", 0.4 * neb**3)  # nébuleuse
        for group in groups:  # constellations : traits d'or entre les étoiles
            for a, c in zip(group, group[1:]):
                d = segment_distance(u, v, a, c, scale)
                out = where(d < 0.007, mix(out, "#FFD23F", 0.75), out)
        for su, sv, r in stars:
            d = np.hypot((u - su) * scale[0], (v - sv) * scale[1])
            out = where(d < r, "#FFF3C4" if r > 0.02 else "#FFFFFF", out)
        out = where(u > 0.9, mix("#FFD23F", "#FFF3C4", smooth(0.9, 1.0, u)), out)
        return where(u < 0.035, "#FFD23F", out)

    b.part("Blade", image=b.texture("Blade", blade_paint, 128, 512), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#1F2A6B", "#3A4FB0", "#121A45", "#FFD23F")), smooth_angle=40)
    b.part("Gold", "#FFD23F", bevel=0.01)
    b.part("Navy", "#1F2A6B", bevel=0.01)
    b.part("Glow", "#FFE9A0", smooth_angle=20)

    b.blade("Blade", 0.78, 5.0, kit.katana_profile(0.46, 0.38, 0.12, 0.075, 0.3), ts=kit.katana_ts())
    b.plate("Gold", star(0.46, 0.2), 0.62, 0.74, taper=0.94)  # garde en étoile à 4 branches
    b.plate("Navy", kit.ellipse(0.24, 0.28, 16), 0.6, 0.76)
    for sign in (1, -1):
        b.gem("Glow", (sign * 0.12, 0.0, 0.68), 0.18, (sign, 0, 0))
    b.plate("Gold", kit.rounded_rect(0.085, 0.25, 0.03), 0.75, 0.94, taper=0.95)  # habaki
    b.lathe("Handle", [(-1.28, 0.125, 0.15), (0.0, 0.132, 0.158), (0.52, 0.128, 0.154)], sides=14, uv=True)
    b.lathe("Gold", [(0.5, 0.145, 0.17), (0.62, 0.145, 0.17)], sides=14)  # collier
    b.lathe("Gold", [(-1.4, 0.13, 0.155), (-1.26, 0.14, 0.165)], sides=14)  # pommeau
    verts = b.slab("Glow", star(0.2, 0.07, 4, 0.0), 0.035)  # étoile au bout du pommeau
    b.transform("Glow", verts, Matrix.Translation((0, 0, -1.6)))


# --- 25. Croc du Wyrm Ancien (Divin, épée géante or + émeraude : dragon) --------------------


def elder_wyrm_fang(b):
    def blade_paint(u, v):
        d = np.abs(u - 0.5) * 2  # 0 au centre, 1 aux tranchants
        out = mix("#FFE58A", "#FFC21A", smooth(0.6, 0.95, d))
        out = where(d > 0.94, "#FFF6D0", out)
        row = np.floor(v * 30)
        fu = ((u * 7 + (row % 2) * 0.5) % 1) - 0.5
        fv = (v * 30) % 1
        r2 = fu**2 + fv**2
        scales = where(r2 < 0.2, mix("#2BAF6A", "#3DDC84", fv), "#1C7A4A")  # écailles
        band = d < 0.55
        out = where(band, scales, out)
        out = where((d >= 0.55) & (d < 0.6), "#B8860B", out)
        return out

    b.part("Blade", image=b.texture("Blade", blade_paint, 128, 512), smooth_angle=5)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#3DDC84", "#7CF0B0", "#1C7A4A", "#8A6A10", along=10)), smooth_angle=40)
    b.part("Gold", "#FFC21A", bevel=0.012)
    b.part("Wing", "#2BAF6A", smooth_angle=20)
    b.part("Glow", "#3DDC84", smooth_angle=40)

    def profile(t):
        if t < 0.8:
            w = 0.86 + 0.2 * math.sin(math.pi * t / 1.1)
        else:
            w = (0.86 + 0.2 * math.sin(math.pi * 0.8 / 1.1)) * (1 - (t - 0.8) / 0.2) ** 0.8
        return -w / 2, w, 0.2 - 0.06 * t

    ts = [i / 16 * 0.8 for i in range(17)] + [0.8 + 0.2 * i / 8 for i in range(1, 8)]
    b.blade("Blade", 0.98, 6.2, profile, section="double", ts=ts)
    b.plate("Gold", kit.octagon(0.24, 0.55, 0.3), 0.62, 0.98, taper=0.94)  # garde
    for sign in (1, -1):  # ailes de dragon : membrane émeraude, os dorés
        c = (sign * 0.45, 0.84)
        edge = [(0.55, 0.62), (0.8, 0.86), (0.95, 0.95), (1.05, 1.18), (1.2, 1.35), (1.08, 1.5), (1.1, 1.75), (0.9, 1.52), (0.72, 1.45)]
        pts = [(sign * (0.45 + (y - 0.45) * 1.5), 0.84 + (z - 0.84) * 1.45) for y, z in edge]
        for p, q in zip(pts, pts[1:]):
            b.slab("Wing", [c, p, q], 0.04)
        for k in (0, 2, 4, 6, 8):
            tip = pts[k]
            d = (tip[0] - c[0], 0, tip[1] - c[1])
            n = math.hypot(d[0], d[2])
            b.spike("Gold", (0, c[0], c[1]), (0, d[0] / n, d[2] / n), (1, 0, 0), n + 0.04, 0.065, 0.0, sides=5, segs=2)
        b.gem("Glow", (sign * 0.24, 0.0, 0.8), 0.32, (sign, 0, 0), height=0.4)
    b.lathe("Handle", [(-1.45, 0.15, 0.17), (0.62, 0.16, 0.18)], sides=12, uv=True)
    b.lathe("Gold", [(0.55, 0.18, 0.2), (0.68, 0.18, 0.2)], sides=10)
    b.lathe("Gold", [(-1.6, 0.17, 0.19), (-1.45, 0.19, 0.21)], sides=10)  # pommeau
    b.lathe("Glow", [(-1.86, 0.04, 0.04), (-1.8, 0.12, 0.12), (-1.7, 0.14, 0.14), (-1.6, 0.1, 0.1)], sides=10)  # orbe
    for k in range(3):  # griffes dorées qui tiennent l'orbe
        a = 2 * math.pi * k / 3
        out = (math.cos(a), math.sin(a), 0)
        b.spike("Gold", (out[0] * 0.13, out[1] * 0.13, -1.58), (out[0] * 0.3, out[1] * 0.3, -1), (-out[0], -out[1], 0), 0.36, 0.04, 0.12)


DESIGNS = {
    "PocketKnife": pocket_knife,
    "HunterKnife": hunter_knife,
    "BushMachete": bush_machete,
    "DojoBokken": dojo_bokken,
    "SilverWakizashi": silver_wakizashi,
    "EmberFang": ember_fang,
    "TideEdge": tide_edge,
    "TitanCleaver": titan_cleaver,
    "ThunderRail": thunder_rail,
    "SpectralScythe": spectral_scythe,
    "FrostEmberTwins": lambda b: twin(b, "fire"),
    "FrostEmberTwins_Left": lambda b: twin(b, "ice"),
    "PrismBlade": prism_blade,
    "VoidRender": void_render,
    "Starforged": starforged,
    "ElderWyrmFang": elder_wyrm_fang,
}


def build(ids=None):
    results = []
    for blade_id in ids or list(DESIGNS):
        b = kit.Blade(blade_id, OUT)
        DESIGNS[blade_id](b)
        results.append(b.finish())
    return results
