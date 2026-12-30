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


def dojo_oak(u, v):
    """Chêne huilé du bokken : longues fibres serrées, veines en flamme, dos clair et tranchant ambré, quelques
    marques d'entraînement sur le fil. u va du dos (0) au tranchant (1)."""
    rng = np.random.default_rng(44)
    long, wide = v * 3.74, u * 0.36  # studs
    bend = 0.02 * np.sin(long * 2.1 + 0.6) + 0.011 * np.sin(long * 5.3 + wide * 9)
    flame = 0.0  # les veines contournent deux cœurs, comme sur une planche sciée
    for at, side, reach in ((1.15, 0.2, 0.85), (2.75, 0.13, 0.7)):
        flame = flame + 0.1 * np.exp(-(((long - at) / reach) ** 2)) * np.sign(wide - side) * np.exp(-np.abs(wide - side) / 0.12)
    x = wide + bend - flame
    broad = 0.5 + 0.5 * np.sin(x * 92 + 1.1 * np.sin(long * 1.7))
    fine = 0.5 + 0.5 * np.sin(x * 260 + 2.2 * np.sin(long * 2.9 + x * 30))
    out = mix("#DDA05C", "#A9692F", 0.62 * broad**3)
    out = mix(out, "#8A5122", 0.26 * fine**4)
    out = mix(out, "#F3C684", 0.34 * smooth(0.7, 0.1, broad) * (0.5 + 0.5 * np.sin(long * 3.3 + x * 22)))
    for _ in range(170):  # pores du chêne : petits traits sombres
        a, b, l = rng.uniform(0.01, 0.35), rng.uniform(0, 3.74), rng.uniform(0.03, 0.12)
        out = mix(out, "#7A4620", 0.45 * smooth(0.0028, 0.0008, np.abs(x - a)) * smooth(l, l * 0.5, np.abs(long - b)))
    # L'arête (shinogi) sépare un pan clair d'un pan plus chaud
    out = mix(out, "#FFE0A8", 0.34 * smooth(0.47, 0.36, u))
    out = mix(out, "#B86F2E", 0.24 * smooth(0.45, 0.6, u))
    out = mix(out, "#FFF0CC", 0.85 * smooth(0.02, 0.006, np.abs(u - 0.43)))
    out = mix(out, "#7A4620", 0.4 * smooth(0.03, 0.01, np.abs(u - 0.47)))
    out = mix(out, "#FFE3AE", 0.6 * smooth(0.9, 0.985, u) + 0.4 * smooth(0.06, 0.01, u))
    for _ in range(9):  # marques d'entraînement
        b, l = rng.uniform(0.5, 3.3), rng.uniform(0.02, 0.045)
        out = mix(out, "#8A5122", 0.55 * smooth(l, l * 0.4, np.abs(long - b + (wide - 0.34) * 0.5)) * smooth(0.87, 0.95, u))
    return np.clip(out, 0, 1)


def dojo_grip(u, v):
    """Poignée : tressage noir, un losange d'or dans chaque jour du tressage."""
    out = wrap(u, v, "#2E2836", "#4A4156", "#191520", "#0E0B12")
    a, c = u * 4, v * 7
    far = np.maximum(np.abs(((a + c) % 1) - 0.5), np.abs(((a - c) % 1) - 0.5))
    out = mix(out, "#A8701E", smooth(0.2, 0.17, far))
    return mix(out, mix("#F0B843", "#FFE9A8", smooth(0.13, 0.02, far)), smooth(0.165, 0.14, far))


def dojo_bokken(b):
    b.part("Blade", image=b.texture("Blade", dojo_oak, 256, 1024), smooth_angle=50)
    b.part("Handle", image=b.texture("Handle", dojo_grip), smooth_angle=50)
    b.part("Black", "#1E1B22", bevel=0.012)
    b.part("Gold", "#E9A93A", bevel=0.01)

    b.blade("Blade", 0.66, 4.4, kit.katana_profile(0.36, 0.32, 0.24, 0.18, 0.25, kissaki=0.12), section="oval", ts=kit.katana_ts(0.12))
    b.lathe(
        "Handle",
        [(-1.3, 0.09, 0.12), (-1.26, 0.125, 0.165), (-0.6, 0.135, 0.175), (0.5, 0.13, 0.17), (0.7, 0.115, 0.17)],
        sides=14,
        uv=True,
    )
    b.plate("Black", kit.ellipse(0.36, 0.42, 20), 0.55, 0.66)  # tsuba en caoutchouc du dojo
    b.lathe("Black", [(0.65, 0.16, 0.2), (0.71, 0.14, 0.185)], sides=14)
    b.lathe("Black", [(-1.32, 0.1, 0.13), (-1.24, 0.14, 0.18), (-1.18, 0.14, 0.18)], sides=14)
    b.lathe("Gold", [(0.43, 0.145, 0.185), (0.45, 0.16, 0.2), (0.53, 0.16, 0.2), (0.55, 0.15, 0.19)], sides=14)  # virole
    b.lathe("Gold", [(-1.35, 0.09, 0.12), (-1.31, 0.145, 0.185), (-1.14, 0.15, 0.19), (-1.11, 0.14, 0.18)], sides=14)  # embout


# --- 8. Wakizashi d'argent (Peu commun, argent + bleu) -------------------------------------


def silver_blade(u, v):
    """Acier sombre et bleuté côté dos, argent poli côté tranchant ; entre les deux, une trempe en vagues.
    u : du dos au tranchant, v : de la garde à la pointe."""
    long, wide = v * 2.8, u * 0.36  # studs
    rng = np.random.default_rng(4)
    grain = np.sin(long * 5 + 3 * np.sin(wide * 21 + long * 2)) + 0.6 * np.sin(wide * 150 + 5 * np.sin(long * 3.3)) + 0.4 * np.sin(wide * 310 + long * 9)
    out = ramp([(0, "#1C2A44"), (0.5, "#2F456B"), (1, "#4C6C9C")], np.clip(0.42 + 0.14 * grain + 0.25 * smooth(0.5, 0.0, u), 0, 1))
    # Gorge près du dos, et ses reflets bleus
    groove = np.abs(wide - 0.075 - 0.004 * np.sin(long * 3))
    reach = smooth(2.25, 2.1, long)
    out = mix(out, "#101A30", 0.9 * smooth(0.02, 0.014, groove) * reach)
    out = mix(out, "#4DB2FF", 0.85 * smooth(0.006, 0.002, np.abs(groove - 0.02)) * reach)
    for _ in range(26):  # éclairs de lumière pris dans l'acier
        y, x, r = rng.uniform(0.1, 2.5), rng.uniform(0.11, 0.17), rng.uniform(0.05, 0.16)
        d = np.abs(wide - x - 0.12 * (long - y)) / 0.004 + (np.abs(long - y) / r) ** 2
        out = mix(out, "#8FD4FF", 0.6 * np.exp(-d))
    # Trempe : vagues arrondies, ourlées de bleu puis de blanc
    hamon = 0.2 + 0.016 * np.sin(long * 8.2) + 0.011 * np.sin(long * 17.3 + 1) + 0.005 * np.sin(long * 41 + 2)
    veins = np.sin(long * 15 + wide * 46 + 1.6 * np.sin(long * 6)) + 0.6 * np.sin(long * 37 - wide * 70)
    steel = ramp([(0, "#9FB4D2"), (0.35, "#C6D6EA"), (0.7, "#EAF2FB"), (1, "#FFFFFF")], np.clip(0.3 + 0.6 * smooth(hamon, 0.345, wide) + 0.12 * veins, 0, 1))
    out = mix(out, "#3D8FF0", 0.6 * np.exp(-((np.clip(hamon - wide, 0, 1) / 0.022) ** 2)))
    out = mix(out, steel, smooth(hamon - 0.005, hamon + 0.005, wide))
    out = mix(out, "#FFFFFF", 0.95 * smooth(0.008, 0.003, np.abs(wide - hamon)))
    out = mix(out, "#FFFFFF", smooth(0.325, 0.338, wide))  # le fil
    return mix(out, "#BFE4FF", smooth(0.016, 0.007, wide))  # dos : un fil de lumière


def silver_grip(u, v):
    """Poignée : tressage bleu roi, un losange d'argent dans chaque jour du tressage."""
    out = wrap(u, v, "#2450C8", "#3F7BF0", "#122A78", "#0D1C4A")
    a, c = u * 4, v * 7
    far = np.maximum(np.abs(((a + c) % 1) - 0.5), np.abs(((a - c) % 1) - 0.5))
    out = mix(out, "#6F7F99", smooth(0.21, 0.18, far))
    return mix(out, mix("#CBD8EA", "#FFFFFF", smooth(0.14, 0.02, far)), smooth(0.175, 0.15, far))


def silver_wakizashi(b):
    b.part("Blade", image=b.texture("Blade", silver_blade, 256, 1024), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", silver_grip), smooth_angle=40)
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


# --- 14. Couperet du Titan (Épique, acier sombre + violet) ---------------------------------
# Épée géante : profil de couperet (bout coupé en biais), dos cranté, garde massive aux quillons
# rabattus. Jamais la plaque de fer brute ni la lame percée de deux trous (doc 05 §5).


def titan_paint(u, v):
    """Roche noire fendue par l'énergie : plaques à facettes au dos, fissures qui s'élargissent en descendant vers un
    tranchant de métal en fusion, violet puis presque blanc. Jamais de rouge : plantée dans l'animal, la lame passerait
    pour ensanglantée (doc 03 §4)."""
    rng = np.random.default_rng(12)
    wide, long = u * 1.19, v * 4.75  # même échelle en long et en large (studs)
    # Plaques : chaque point appartient à la graine la plus proche, la fissure passe entre deux plaques
    wx = wide + 0.035 * np.sin(long * 7 + 1) + 0.02 * np.sin(long * 17)
    wy = long + 0.05 * np.sin(wide * 9 + 2) + 0.025 * np.sin(wide * 23 + 1)
    seeds = [(rng.uniform(0.1, 1.05), (k + rng.uniform(0.1, 0.9)) / 26 * 4.75) for k in range(26)]
    away = np.stack([np.hypot((wx - x) * 1.35, wy - y) for x, y in seeds])
    order = np.sort(away, axis=0)
    plate, gap = np.argmin(away, axis=0), order[1] - order[0]
    tone, lean = rng.uniform(-0.1, 0.1, 26), rng.uniform(-0.35, 0.35, (26, 2))
    at = np.array(seeds)
    facet = tone[plate] + lean[plate, 0] * (wx - at[plate, 0]) + lean[plate, 1] * (wy - at[plate, 1])
    out = mix("#4E4551", "#8F8594", np.clip(0.42 + 1.7 * facet, 0, 1))
    out = mix(out, "#B4AABA", 0.7 * smooth(0.05, 0.09, gap) * smooth(0.14, 0.09, gap) * smooth(0.6, 0.2, u))  # arêtes éclairées
    # Les fissures : fines au dos, larges et brillantes près du tranchant
    deep = smooth(0.12, 0.8, u + 0.06 * np.sin(v * 13))
    width = 0.016 + 0.075 * deep**1.4
    heat = np.clip(1 - gap / width, 0, 1)
    out = mix(out, "#2C1258", smooth(2.6, 1.0, gap / width) * 0.75)
    out = mix(out, ramp([(0, "#4A1696"), (0.4, "#9B3DFF"), (0.75, "#C98CFF"), (1, "#F0E3FF")], np.clip(0.2 + heat * (0.35 + 0.6 * deep), 0, 1)), smooth(0.0, 0.25, heat))
    # Le tranchant en fusion, ébréché
    chip = 0.765 + 0.045 * np.abs((v * 17 + 0.6 * np.sin(v * 9)) % 1 - 0.35) + 0.03 * np.abs((v * 41) % 1 - 0.5)
    molten = ramp([(0, "#5A1FB0"), (0.35, "#9B3DFF"), (0.7, "#C98CFF"), (1, "#E8D2FF")], np.clip((u - 0.775) / 0.18 + 0.18 * np.sin(v * 38) * np.sin(v * 17 + 1) + 0.35 * heat, 0, 1))
    out = where(u > chip, molten, out)
    out = where((u > chip - 0.014) & (u <= chip), "#1E0C3A", out)
    return where(u > 0.968, "#F8F0FF", out)


def titan_cleaver(b):
    b.part("Blade", image=b.texture("Blade", titan_paint, 256, 1024), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#40353F", "#5E505C", "#6A22C4", around=4, along=11)), smooth_angle=40)
    b.part("Iron", "#6F6774", smooth_angle=30, bevel=0.015)
    b.part("Red", "#7A2BE0", bevel=0.008)
    b.part("Glow", "#9B3DFF", smooth_angle=40)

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


PRISM = ("#FF3355", "#FF7A1E", "#FFD93B", "#4DEB6A", "#25DDF5", "#3A74FF", "#8A45FF", "#FF45C8", "#FF3355")


def prism_crystal(u, v):
    """Cristal taillé : chaque facette prend sa couleur de l'arc-en-ciel, arêtes blanches, bords en pleine lumière.
    Les teintes le long de la lame sont celles de son aura (ALONG dans tools/vfx/element_prism.py)."""
    rng = np.random.default_rng(31)
    long, wide = v * 4.17, u * 0.44  # studs
    at = [0.0, 0.52, 0.97, 1.37, 1.77, 2.17, 2.57, 3.02, 3.37, 3.72, 4.17]
    tone = [0.82, 0.93, 1.1, 1.2, 1.33, 1.46, 1.58, 1.74, 1.88, 2.08, 2.2]
    # Facettes : cellules étirées dans le sens de la lame, différentes de chaque côté de l'arête centrale
    seeds = np.stack([rng.uniform(0.0, 0.44, 78), rng.uniform(-0.1, 4.3, 78)], axis=1)
    away = np.stack([np.hypot((wide - x) * 1.7, (long - y + 1.1 * (wide - x) * np.where(x < 0.22, 1, -1)) * 0.62) + 9.0 * ((wide < 0.22) != (x < 0.22)) for x, y in seeds])
    order = np.sort(away, axis=0)
    cell, gap = np.argmin(away, axis=0), order[1] - order[0]
    shift, light, lean = rng.uniform(-0.13, 0.13, 78), rng.uniform(0.0, 1.0, 78), rng.uniform(-1, 1, 78)
    inner = np.clip(0.5 + (long - seeds[cell, 1]) * lean[cell] * 1.6 + (wide - seeds[cell, 0]) * 2.2, 0, 1)  # reflet dans la facette
    hue = np.interp(long, at, tone) + shift[cell] + 0.05 * (inner - 0.5) + 0.05 * np.where(wide < 0.22, 1, -1)
    out = ramp([(k / 8, c) for k, c in enumerate(PRISM)], np.mod(hue, 1))
    out = mix(out, "#3A18A8", 0.62 * smooth(0.5, 0.0, light[cell]) * (1 - 0.75 * inner))
    out = mix(out, "#FFFFFF", np.clip(0.04 + 0.62 * light[cell] ** 3 * inner + 0.22 * inner**4, 0, 0.75))
    out = mix(out, "#FFFFFF", 0.7 * smooth(0.013, 0.002, gap) + 0.12 * smooth(0.06, 0.0, gap))
    # Arête centrale et les deux tranchants
    out = mix(out, "#FFFFFF", 0.92 * smooth(0.013, 0.005, np.abs(wide - 0.22)))
    edge = np.minimum(wide, 0.44 - wide)
    out = mix(out, "#FFFFFF", 0.4 * smooth(0.085, 0.03, edge))
    return mix(out, "#FFFFFF", 0.9 * smooth(0.03, 0.02, edge))


def prism_grip(u, v):
    """Poignée : tressage violet nuit, un losange nacré dans chaque jour du tressage."""
    out = wrap(u, v, "#4A2CB8", "#7350F0", "#251470", "#170D46")
    a, c = u * 4, v * 7
    far = np.maximum(np.abs(((a + c) % 1) - 0.5), np.abs(((a - c) % 1) - 0.5))
    pearl = ramp([(k / 8, c2) for k, c2 in enumerate(PRISM)], np.mod(v * 1.5 + u, 1))
    out = mix(out, pearl, smooth(0.21, 0.18, far))
    return mix(out, "#FFFFFF", 0.85 * smooth(0.15, 0.03, far))


def prism_blade(b):
    b.part("Blade", image=b.texture("Blade", prism_crystal, 256, 1024), smooth_angle=5)
    b.part("Handle", image=b.texture("Handle", prism_grip), smooth_angle=40)
    b.part("Silver", "#EDBB4D", bevel=0.01)  # monture dorée
    b.part("Crystal", "#7FDCFF", smooth_angle=5)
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


def star_blade(u, v):
    """Nuit étoilée : voie lactée, une constellation d'or court de la garde à la pointe, tranchant d'or en fusion.
    u : du dos au tranchant, v : de la garde à la pointe."""
    rng = np.random.default_rng(19)
    long, wide = v * 4.22, u * 0.46  # studs
    cloud = np.sin(long * 3.1 + 2 * np.sin(wide * 9 + long)) + 0.6 * np.sin(long * 7.3 - wide * 14 + 2 * np.sin(long * 2.7)) + 0.35 * np.sin(long * 19 + wide * 37)
    river = np.exp(-(((wide - 0.17 - 0.07 * np.sin(long * 2.1)) / 0.09) ** 2))
    out = ramp([(0, "#141C52"), (0.5, "#24349A"), (1, "#3D55D6")], np.clip(0.35 + 0.2 * cloud + 0.3 * river, 0, 1))
    out = mix(out, "#8A4BFF", np.clip(river * (0.25 + 0.35 * cloud), 0, 0.75))
    out = mix(out, "#4FC3FF", np.clip(river * (0.05 - 0.4 * cloud), 0, 0.6))
    for _ in range(150):  # poussière d'étoiles
        su, sv, r = rng.uniform(0.02, 0.36), rng.uniform(0, 4.2), rng.choice([0.004, 0.006, 0.009])
        d = np.hypot(wide - su, long - sv)
        out = mix(out, "#EAF2FF", smooth(r + 0.004, r - 0.002, d))
    # Tranchant : or fondu, lisse, à peine veiné
    hamon = 0.352 + 0.012 * np.sin(long * 4.3) + 0.006 * np.sin(long * 11 + 1)
    veins = np.sin(long * 17 - wide * 60 + 1.5 * np.sin(long * 5)) + 0.6 * np.sin(long * 41 - wide * 90 + 2)
    heat = np.clip(smooth(hamon - 0.01, 0.44, wide) * 0.75 + 0.22 + 0.07 * veins, 0, 1)
    gold = ramp([(0, "#D07A1C"), (0.3, "#F5A52C"), (0.6, "#FFCB4E"), (0.85, "#FFEBAA"), (1, "#FFFBE6")], heat)
    out = mix(out, "#7A4BE0", 0.5 * np.exp(-((np.clip(hamon - wide, 0, 1) / 0.03) ** 2)))
    out = mix(out, gold, smooth(hamon - 0.005, hamon + 0.005, wide))
    out = mix(out, "#FFF3C8", 0.9 * smooth(0.007, 0.002, np.abs(wide - hamon)))  # liseré clair entre la nuit et l'or
    # Constellation : étoiles reliées d'un trait fin, de plus en plus petites vers la pointe
    nodes = [(0.34, 0.12, 0.062), (0.72, 0.22, 0.13), (1.12, 0.1, 0.06), (1.45, 0.19, 0.075), (1.86, 0.09, 0.06), (2.2, 0.2, 0.09),
             (2.62, 0.11, 0.055), (2.95, 0.2, 0.07), (3.32, 0.12, 0.05), (3.66, 0.19, 0.06)]  # fmt: skip
    links = [(k, k + 1) for k in range(len(nodes) - 1)] + [(1, 3), (5, 7)]
    for a, b in links:
        (ya, xa, _), (yb, xb, _) = nodes[a], nodes[b]
        w = np.clip(((long - ya) * (yb - ya) + (wide - xa) * (xb - xa)) / ((yb - ya) ** 2 + (xb - xa) ** 2), 0, 1)
        d = np.hypot(long - ya - w * (yb - ya), wide - xa - w * (xb - xa))
        out = mix(out, "#FF9A2E", 0.45 * np.exp(-((d / 0.014) ** 2)))
        out = mix(out, "#FFDF8A", smooth(0.0085, 0.004, d))
    for y, x, r in nodes:
        dy, dx = np.abs(long - y) / (r * 1.35), np.abs(wide - x) / r
        out = mix(out, "#FF9A2E", 0.75 * np.exp(-((np.hypot(dy, dx) / 0.5) ** 2)))
        star = np.sqrt(dy) + np.sqrt(dx)
        out = mix(out, "#FFD65A", smooth(1.06, 0.94, star))
        out = mix(out, "#FFFDF0", smooth(0.82, 0.66, star))
    return mix(out, "#DDE8FF", smooth(0.02, 0.008, wide))  # dos : un fil de lumière


def star_grip(u, v):
    """Poignée : tressage violet nuit, un petit losange d'or dans chaque jour du tressage."""
    out = wrap(u, v, "#3A2CB4", "#5E4BE8", "#1E1670", "#141046")
    a, c = u * 4, v * 7
    d1, d2 = np.abs(((a + c) % 1) - 0.5), np.abs(((a - c) % 1) - 0.5)
    far = np.maximum(d1, d2)
    out = mix(out, "#C77A14", smooth(0.2, 0.17, far))
    return mix(out, mix("#FFC940", "#FFF0B4", smooth(0.14, 0.02, far)), smooth(0.165, 0.14, far))


def starforged(b):
    b.part("Blade", image=b.texture("Blade", star_blade, 256, 1024), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", star_grip), smooth_angle=40)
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


# --- 25. Ailes du Paradis (Divin, épée géante blanc et or : anges) ---------------------------
# Refaite le 16 déc. 2026 (avant : Croc du Wyrm Ancien). L'Id reste ElderWyrmFang : il est dans les sauvegardes.

# Teintes plus sombres que le rendu voulu : le soleil du jeu et les lumières de l'aura éclaircissent tout
GILT = [(0.0, "#6E3804"), (0.3, "#B86E08"), (0.62, "#E59A10"), (0.86, "#F7C84A"), (1.0, "#FFF0B4")]


def heaven_gilt(u, v):
    """Or des ornements : u en travers d'une volute (arête claire au milieu), v le long. Le quart haut (v > 0.75)
    sert aux facettes : de l'ombre (u = 0) à l'éclat (u = 1)."""
    d = 1 - np.abs(u - 0.5) * 2
    tone = 0.12 + 0.72 * smooth(0.0, 0.85, d) + 0.16 * smooth(0.9, 1.0, d)
    tone = tone + 0.07 * np.sin(v * 46 + 3 * np.sin(u * 5))
    tone = tone - 0.4 * smooth(0.07, 0.0, np.abs(d - 0.34))  # gorge ciselée de chaque côté de l'arête
    return np.clip(ramp(GILT, np.where(v > 0.75, u, np.clip(tone, 0, 1))), 0, 1)


def heaven_blade(u, v):
    """Lame : tranchants de nacre, cœur de lumière dorée où coulent des flammes pâles, fins rinceaux d'or.
    u va d'un tranchant (0) à l'autre (1), v de la garde à la pointe."""
    d = np.abs(u - 0.5) * 2
    long = v * 5  # studs
    # Nacre : blanc, à peine lavande dans le creux du biseau, fil blanc pur
    out = mix("#B4ABDD", "#F1EEF9", smooth(0.5, 0.84, d))
    out = mix(out, "#F3EEFF", 0.5 * smooth(0.1, 0.0, np.abs((long * 0.9 + d * 1.1) % 1.3 - 0.4)) * smooth(0.55, 0.7, d))
    # Cœur de lumière, bordé de langues qui montent vers la pointe
    tongue = 0.47 + 0.07 * np.abs(((long * 0.85 + 0.2) % 1.0) * 2 - 1) ** 1.6 - 0.12 * smooth(0.7, 1.0, v)
    heart = smooth(tongue + 0.012, tongue - 0.012, d)
    flow = 0.5 + 0.5 * np.sin(long * 3.1 + 5 * np.sin(d * 3.2 + long * 0.9))
    glow = ramp([(0.0, "#EFAE2A"), (0.35, "#F6CB5C"), (0.7, "#F8E29A"), (1.0, "#FBF3D2")], 0.2 + 0.5 * flow + 0.35 * smooth(0.1, 0.45, d))
    out = mix(out, glow, heart)
    # Liseré d'or entre les deux, puis les rinceaux
    out = mix(out, "#E39A12", smooth(0.03, 0.012, np.abs(d - tongue)))
    out = mix(out, "#FFF6C9", 0.8 * smooth(0.018, 0.0, np.abs(d - tongue - 0.035)))
    vine = 0.2 + 0.13 * np.sin(long * 5.2)
    out = mix(out, "#EBA51E", 0.75 * smooth(0.035, 0.012, np.abs(d - vine)) * heart * smooth(0.95, 0.8, v))
    # Arête d'or : des fuseaux qui s'ouvrent à la garde et autour des deux étoiles serties (studs)
    side = d * np.vectorize(heaven_half)(v[:, :1])
    z = 1.45 + v * 5.05
    spine = np.interp(z, [1.45, 1.8, 2.2, 2.6, 2.95, 3.3, 3.6, 3.8, 4.0, 4.3, 4.6, 4.9, 5.1, 5.3, 5.55, 5.8, 6.2, 6.5], [0.36, 0.3, 0.15, 0.07, 0.035, 0.05, 0.12, 0.21, 0.12, 0.05, 0.035, 0.06, 0.14, 0.26, 0.2, 0.12, 0.05, 0.01])
    k = side / spine
    gold = np.clip(0.25 + 0.62 * smooth(1.0, 0.1, k) + 0.2 * smooth(0.12, 0.0, k) - 0.3 * smooth(0.12, 0.0, np.abs(k - 0.62)), 0, 1)
    out = mix(out, "#FFFDF0", 0.9 * smooth(0.045, 0.0, side - spine) * heart)
    out = mix(out, "#7A4206", smooth(0.018, 0.004, side - spine))
    out = mix(out, ramp(GILT, gold), smooth(0.0, -0.012, side - spine))
    return np.clip(out, 0, 1)


def heaven_grip(u, v):
    """Poignée : cuir blanc, deux fils d'or croisés."""
    turn = v * 5.5
    a, c = (turn + u) % 1, (turn - u) % 1
    near = np.minimum(np.minimum(a, 1 - a), np.minimum(c, 1 - c))
    out = mix("#A79FD6", "#F0EDF8", smooth(0.06, 0.24, near))
    out = mix(out, "#8F5208", smooth(0.1, 0.07, near))
    return np.clip(mix(out, mix("#FFC21A", "#FFF0A8", smooth(0.05, 0.0, near)), smooth(0.075, 0.055, near)), 0, 1)


def heaven_feather(u, v):
    """Une plume : ombre lavande du côté recouvert par sa voisine et à la racine, barbes fines, hampe claire."""
    out = mix("#E9E6F4", "#7F76BD", 0.95 * smooth(0.5, 0.04, u) * smooth(1.15, 0.5, v))
    out = mix(out, "#9389CB", 0.85 * smooth(0.5, 0.0, v))
    barb = np.abs(((v * 15 - np.abs(u - 0.5) * 7) % 1) - 0.5) * 2
    out = mix(out, "#A9A1D8", 0.45 * smooth(0.25, 0.0, barb) * smooth(0.03, 0.12, np.abs(u - 0.5)))
    out = mix(out, "#F2BE4A", 1.0 * smooth(0.1, 0.02, 1 - u))  # bord doré par la lumière
    out = mix(out, "#FFF4CC", 0.8 * smooth(0.035, 0.01, np.abs(u - 0.5)))
    return np.clip(out, 0, 1)


def spline(pts, n):
    """Courbe de Catmull-Rom par les points (y, z, largeur) : n pas par tronçon."""
    pts = [np.array(p, dtype=float) for p in pts]
    ext = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = ext[i : i + 4]
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t**3))
    return out + [pts[-1]]


def vine(b, key, pts, thick, n=4, x=0.0, reach=1.0):
    """Volute ciselée dans le plan de la lame : pts = [(y, z, demi-largeur), ...], section en losange, arête à
    ±thick (au plus large). Les bouts se ferment en pointe."""
    run = spline(pts, n)
    wide = max(p[2] for p in run)
    rows = []
    for i, p in enumerate(run):
        q, r = run[max(i - 1, 0)], run[min(i + 1, len(run) - 1)]
        dy, dz = r[0] - q[0], r[1] - q[1]
        size = math.hypot(dy, dz) or 1
        ny, nz, w = -dz / size, dy / size, max(p[2], 0.004)
        h = thick * min(1, (w / wide) ** 0.7)
        rows.append(
            ([b._vert(key, c) for c in ((x, p[0] - ny * w, p[1] - nz * w), (x + h, p[0], p[1]), (x, p[0] + ny * w, p[1] + nz * w), (x - h, p[0], p[1]))], 0.7 * i / (len(run) - 1))
        )
    us = (0.0, 0.5, 1.0, 0.5)
    for (ra, va), (rb, vb) in zip(rows, rows[1:]):
        for k in range(4):
            k2 = (k + 1) % 4
            b._face(key, (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], va), (us[k2], va), (us[k2], vb), (us[k], vb)])
    b._face(key, list(reversed(rows[0][0])), [(0.3, 0.1)] * 4)
    b._face(key, rows[-1][0], [(0.3, 0.1)] * 4)


def facets(b, key, center, outline, thick, flat=None, shades=(0.25, 0.75)):
    """Cristal ou étoile taillée : contour (y, z) autour de `center`, une arête vers ±x par sommet. `flat` : le
    sommet devient une table (part du contour). Facettes alternées claires et sombres (or : quart haut de la texture)."""
    cy, cz = center
    ring = [b._vert(key, (0, cy + y, cz + z)) for y, z in outline]
    n = len(outline)
    for side in (1, -1):
        if flat:
            top = [b._vert(key, (side * thick, cy + y * flat, cz + z * flat)) for y, z in outline]
            b._face(key, top, [(0.8, 0.88)] * n)
        else:
            apex = b._vert(key, (side * thick, cy, cz))
        for k in range(n):
            k2 = (k + 1) % n
            my, mz = outline[k][0] + outline[k2][0], outline[k][1] + outline[k2][1]
            lit = shades[0] + (shades[1] - shades[0]) * (0.5 + 0.5 * math.cos(math.atan2(mz, my) * 2 - 0.9) * (1 if k % 2 else -1))
            uv = (lit, 0.88)
            if flat:
                b._face(key, (ring[k], ring[k2], top[k2], top[k]), [uv] * 4)
            else:
                b._face(key, (ring[k], ring[k2], apex), [uv] * 3)


def spark(up, down, side, pinch):
    """Contour d'étoile à quatre branches, haute de up + down, aux flancs creusés."""
    return [(side, 0), (pinch, pinch), (0, up), (-pinch, pinch), (-side, 0), (-pinch, -pinch), (0, -down), (pinch, -pinch)]


def feather(b, root, angle, length, width, thick, bend, sign, x=0.0, rows=6, splay=0.0):
    """Plume de l'aile `sign` : part de `root` (y, z), direction `angle` (degrés, 0 = vers l'extérieur, négatif =
    vers le pommeau), se courbe de `bend` degrés vers le pommeau. Lentille : visible des deux faces. `splay` : écart
    vers ±x par stud parcouru (l'aile garde du volume vue par la tranche)."""
    rings = []
    y, z = root
    step = length / rows
    for i in range(rows + 1):
        s = i / rows
        a = math.radians(angle - bend * s)
        # Étroite à la racine, pleine aux deux tiers, pointe nette et taillée vers le pommeau
        w = width * (0.45 + 0.55 * math.sin(math.pi * min(s / 1.1, 1) ** 0.9)) * (1 - max(0, (s - 0.6) / 0.4) ** 2)
        ny, nz = -math.sin(a), math.cos(a)
        lean = -0.35 * width * max(0, (s - 0.6) / 0.4) ** 2  # la pointe rejoint le bord d'attaque
        cy, cz = y + ny * lean, z + nz * lean
        h = thick * (1 - 0.75 * s)
        if i < rows:
            pts = [(x, cy + ny * w, cz + nz * w), (x + h, cy, cz), (x, cy - ny * w, cz - nz * w), (x - h, cy, cz)]
            rings.append(([b._vert("Feather", (px + splay * s * length, sign * py, pz)) for px, py, pz in pts], s))
        else:
            tip = b._vert("Feather", (x + splay * length, sign * cy, cz))
        y, z = y + math.cos(a) * step, z + math.sin(a) * step
    us = (0.0, 0.5, 1.0, 0.5)
    for (ra, va), (rb, vb) in zip(rings, rings[1:]):
        for k in range(4):
            k2 = (k + 1) % 4
            b._face("Feather", (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], va), (us[k2], va), (us[k2], vb), (us[k], vb)])
    last, va = rings[-1]
    for k in range(4):
        k2 = (k + 1) % 4
        b._face("Feather", (last[k], last[k2], tip), [(us[k], va), (us[k2], va), (0.5, 1)])
    b._face("Feather", list(reversed(rings[0][0])), [(0.5, 0.02)] * 4)


def heaven_half(t):
    """Demi-largeur de la lame (t de la garde à la pointe) : un long fuseau, une pointe en ogive."""
    if t < 0.74:
        return 0.42 + 0.085 * math.sin(math.pi * t / 0.74 * 0.82)
    return (0.42 + 0.085 * math.sin(math.pi * 0.82)) * max(0.0, 1 - ((t - 0.74) / 0.26) ** 1.45) ** 0.9


def elder_wyrm_fang(b):
    b.part("Blade", image=b.texture("Blade", heaven_blade, 256, 1024), smooth_angle=12)
    b.part("Handle", image=b.texture("Handle", heaven_grip, 256, 512), smooth_angle=40)
    b.part("Gold", image=b.texture("Gold", heaven_gilt, 256, 512), smooth_angle=12)
    b.part("Feather", image=b.texture("Feather", heaven_feather, 128, 256), smooth_angle=25)
    b.part("Glow", "#FFDC7A", smooth_angle=5)

    z0, z1 = 1.45, 6.5
    # Lame : biseaux de nacre, dos plat au milieu
    rows = []
    ts = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.74, 0.78, 0.82, 0.86, 0.9, 0.94, 0.97, 0.99]
    for t in ts:
        w, th = heaven_half(t), 0.13 - 0.05 * t
        th *= min(1, w / 0.25)
        pts, us = [], []
        for x, k in ((0, -1), (0.8, -0.52), (1, 0), (0.8, 0.52), (0, 1), (-0.8, 0.52), (-1, 0), (-0.8, -0.52)):
            pts.append(b._vert("Blade", (x * th, k * w, z0 + t * (z1 - z0))))
            us.append(0.5 + k / 2)
        rows.append((pts, us, t))
    tip = b._vert("Blade", (0, 0, z1))
    for (ra, us, ta), (rb, _, tb) in zip(rows, rows[1:]):
        for k in range(8):
            k2 = (k + 1) % 8
            b._face("Blade", (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], ta), (us[k2], ta), (us[k2], tb), (us[k], tb)])
    last, us, t = rows[-1]
    for k in range(8):
        k2 = (k + 1) % 8
        b._face("Blade", (last[k], last[k2], tip), [(us[k], t), (us[k2], t), (0.5, 1.0)])
    b._face("Blade", list(reversed(rows[0][0])), [(0.5, 0.0)] * 8)

    # Barbes de nacre le long des tranchants, près de la garde
    for sign in (1, -1):
        for z, out, long in ((1.8, 0.43, 0.95), (2.45, 0.46, 0.75)):
            facets(b, "Feather", (sign * out, z + long * 0.42), [(sign * y, z_) for y, z_ in ((-0.12, -0.5 * long), (0.06, -0.35 * long), (0.19, 0.5 * long), (-0.02, 0.2 * long))][::sign], 0.12)

    # Deux étoiles serties sur l'arête d'or (peinte, heaven_blade)
    for z, s in ((3.8, 0.95), (5.3, 1.12)):
        facets(b, "Gold", (0, z), spark(0.52 * s, 0.52 * s, 0.36 * s, 0.14 * s), 0.18, flat=0.74, shades=(0.15, 0.75))
        facets(b, "Glow", (0, z), spark(0.4 * s, 0.4 * s, 0.26 * s, 0.085 * s), 0.23, flat=0.85)
    for sign in (1, -1):  # filets qui courent des étoiles vers les tranchants
        vine(b, "Gold", [(sign * 0.2, 5.25, 0.05), (sign * 0.33, 5.45, 0.04), (sign * 0.2, 5.85, 0.03), (0, 6.2, 0.005)], 0.12, n=3)


    # Garde : grand losange serti, double cadre
    rhomb = [(0.6, 0), (0, 0.72), (-0.6, 0), (0, -0.72)]
    facets(b, "Gold", (0, 1.28), rhomb, 0.27, flat=0.72, shades=(0.1, 0.65))
    facets(b, "Feather", (0, 1.28), [(y * 0.74, z * 0.74) for y, z in rhomb], 0.3, flat=0.86)  # filet blanc
    facets(b, "Gold", (0, 1.28), [(y * 0.62, z * 0.62) for y, z in rhomb], 0.34, flat=0.55, shades=(0.35, 0.85))
    facets(b, "Glow", (0, 1.28), spark(0.44, 0.44, 0.36, 0.1), 0.4, flat=0.85)

    for sign in (1, -1):
        def go(pts, thick, n=4, x=0.0, sign=sign):
            vine(b, "Gold", [(sign * y, z, w) for y, z, w in pts], thick, n, x)

        # Branches de la garde : larges, elles s'ouvrent puis piquent vers la pointe, finies en fer de lance
        go([(0.2, 1.36, 0.2), (0.62, 1.5, 0.24), (1.05, 1.5, 0.2), (1.45, 1.62, 0.13), (1.75, 1.86, 0.1)], 0.22, n=5)
        go([(1.58, 1.7, 0.02), (1.82, 1.94, 0.17), (2.02, 2.24, 0.09), (2.12, 2.6, 0.004)], 0.15, n=4)
        go([(1.8, 1.86, 0.13), (2.08, 1.82, 0.1), (2.42, 1.64, 0.004)], 0.12, n=4)
        # Volute sous la branche et griffes qui tiennent la lame
        go([(0.8, 1.6, 0.1), (1.12, 1.82, 0.09), (1.2, 2.06, 0.07), (1.03, 2.16, 0.055), (0.94, 2.02, 0.04), (1.02, 1.95, 0.02)], 0.13, n=3)
        go([(0.28, 1.55, 0.18), (0.6, 1.78, 0.17), (0.72, 2.1, 0.11), (0.94, 2.5, 0.004)], 0.21, n=4)
        # Bord d'attaque de l'aile : une flamme d'or qui monte vers le pommeau
        go([(0.35, 1.2, 0.16), (0.74, 1.1, 0.2), (1.08, 0.88, 0.19), (1.28, 0.54, 0.12), (1.56, 0.4, 0.1), (1.84, 0.12, 0.004)], 0.22, n=5)
        go([(0.84, 1.02, 0.08), (1.0, 0.76, 0.1), (0.94, 0.5, 0.004)], 0.16, n=3)
        go([(0.42, 1.12, 0.12), (0.6, 0.86, 0.11), (0.52, 0.5, 0.004)], 0.17, n=3)
        # Plumes : rémiges, secondaires, couvertures ; chaque rang est plus épais et recouvre le précédent
        for k in range(8):
            s = k / 7
            feather(b, (1.16 - 0.5 * s, 0.6 + 0.66 * s), -29 + 62 * s, 2.35 - 1.25 * s**1.1, 0.2 - 0.03 * s, 0.05, 16 - 4 * s, sign, 0.014 * (-1) ** k, splay=0.13 * (-1) ** k)
        for k in range(6):
            s = k / 5
            feather(b, (1.08 - 0.4 * s, 0.7 + 0.52 * s), -25 + 57 * s, 1.4 - 0.62 * s, 0.165, 0.095, 13, sign, 0.014 * (-1) ** k, rows=5, splay=0.1 * (-1) ** k)
        for k in range(5):
            s = k / 4
            feather(b, (1.0 - 0.35 * s, 0.8 + 0.4 * s), -22 + 52 * s, 0.84 - 0.32 * s, 0.14, 0.15, 11, sign, 0.014 * (-1) ** k, rows=4, splay=0.06 * (-1) ** k)
        # Petite plume dressée contre la poignée
        feather(b, (0.42, 1.0), -72, 0.78, 0.12, 0.07, 10, sign, rows=5)

    # Poignée, bagues, pommeau couronné
    b.lathe("Handle", [(-1.45, 0.15, 0.17), (-0.4, 0.165, 0.185), (0.6, 0.155, 0.175)], sides=14, uv=True)
    for z, r in ((0.6, 0.2), (0.74, 0.25)):
        b.lathe("Gold", [(z - 0.06, r * 0.9, r), (z, r * 1.08, r * 1.18), (z + 0.08, r * 0.9, r)], sides=12)
    b.lathe("Gold", [(-1.62, 0.16, 0.17), (-1.5, 0.24, 0.26), (-1.4, 0.19, 0.21)], sides=12)
    for sign in (1, -1):
        vine(b, "Gold", [(sign * 0.12, -1.5, 0.09), (sign * 0.36, -1.48, 0.07), (sign * 0.46, -1.2, 0.005)], 0.12, n=3)
    b.lathe("Gold", [(-1.86, 0.05, 0.05), (-1.8, 0.13, 0.13), (-1.7, 0.17, 0.17), (-1.6, 0.14, 0.14)], sides=12)
    # Étoile du pommeau (taillée dans les deux sens : elle reste une étoile de côté) et auréole
    facets(b, "Gold", (0, -2.15), spark(0.36, 0.62, 0.34, 0.09), 0.15, shades=(0.3, 1.0))
    cross = len(b.parts["Gold"]["bm"].verts)
    facets(b, "Gold", (0, -2.15), spark(0.34, 0.56, 0.3, 0.085), 0.13, shades=(0.3, 1.0))
    b.parts["Gold"]["bm"].verts.ensure_lookup_table()
    b.transform("Gold", b.parts["Gold"]["bm"].verts[cross:], Matrix.Rotation(math.pi / 2, 4, "Z"))
    # Bagues et pommeau : facettes claires vers la pointe, sombres vers le bas
    gold = b.parts["Gold"]
    for f in gold["bm"].faces:
        if all((loop[gold["uv"]].uv - kit.Vector((0.5, 0.5))).length < 1e-4 for loop in f.loops):
            f.normal_update()
            shade = 0.5 + 0.3 * f.normal.z + 0.2 * math.sin(3 * math.atan2(f.normal.y, f.normal.x) + 0.6)
            for loop in f.loops:
                loop[gold["uv"]].uv = (min(0.97, max(0.05, shade)), 0.88)
    halo = len(b.parts["Glow"]["bm"].verts)
    torus(b, "Glow", (0, 0, 0), 0.5, 0.032, sides=28, seg=5)
    b.parts["Glow"]["bm"].verts.ensure_lookup_table()
    b.transform("Glow", b.parts["Glow"]["bm"].verts[halo:], Matrix.Translation((0, 0, -2.0)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Rotation(math.pi / 2, 4, "Y"))


# ============================================================================================
# Les 10 lames ★ (doc 05 §5, ajoutées le 4 déc.) : haches, kunaï, kukri, serpe, fendoir, machette de
# lave et crocs jumeaux. Mêmes règles : archétype oui, arme précise d'une œuvre non.
# ============================================================================================


def axe_bit(b, key, rows, sign=1, points=12):
    """Fer de hache : rows = [(y, z bas, z haut, demi-épaisseur, bombé), ...] de l'œil au tranchant.
    La dernière rangée se ferme en un fil. UV : u de l'œil (0) au tranchant (1), v de bas en haut."""
    y0, y1 = rows[0][0], rows[-1][0] + rows[-1][4]
    grid = []
    for index, (y, za, zb, half, bulge) in enumerate(rows):
        right, left = [], []
        for k in range(points + 1):
            s = k / points
            yy = y + bulge * (1 - (2 * s - 1) ** 2)
            z = za + (zb - za) * s
            uv = (min(1.0, (yy - y0) / max(y1 - y0, 1e-6)) if index < len(rows) - 1 else 1.0, s)
            p = b._vert(key, (half, sign * yy, z))
            q = p if index == len(rows) - 1 else b._vert(key, (-half, sign * yy, z))
            right.append((p, uv))
            left.append((q, uv))
        grid.append((right, left))

    def quad(*items):
        seen, verts, uvs = set(), [], []
        for vert, uv in items:
            if vert not in seen:
                seen.add(vert)
                verts.append(vert)
                uvs.append(uv)
        if len(verts) >= 3:
            b._face(key, verts, uvs)

    for (ra, la), (rb, lb) in zip(grid, grid[1:]):
        for k in range(points):
            quad(ra[k], rb[k], rb[k + 1], ra[k + 1])
            quad(la[k + 1], lb[k + 1], lb[k], la[k])
        quad(ra[0], la[0], lb[0], rb[0])
        quad(la[-1], ra[-1], rb[-1], lb[-1])
    right, left = grid[0]
    for k in range(points):
        quad(left[k], right[k], right[k + 1], left[k + 1])


def crescent(b, key, center, radius, hole, shift, half, a0, a1, n=26):
    """Croissant dans le plan de la lame : bord extérieur tranchant (cercle `radius`), bord intérieur
    (cercle `hole` décalé de `shift` = (y, z)). Angles en degrés, 0 = +Y. UV : u intérieur → tranchant."""
    cy, cz = center
    rows = []
    for k in range(n + 1):
        s = k / n
        a = math.radians(a0 + (a1 - a0) * s)
        dy, dz = math.cos(a), math.sin(a)
        outer = (cy + radius * dy, cz + radius * dz)
        # Intersection du rayon avec le cercle intérieur
        bb = dy * shift[0] + dz * shift[1]
        cc = shift[0] ** 2 + shift[1] ** 2 - hole**2
        r_in = bb + math.sqrt(max(bb * bb - cc, 0.0))
        r_in = min(r_in, radius - 0.004)
        inner = (cy + r_in * dy, cz + r_in * dz)
        mid = (inner[0] * 0.55 + outer[0] * 0.45, inner[1] * 0.55 + outer[1] * 0.45)
        th = half * min(1.0, (radius - r_in) / 0.25)
        ring = [
            b._vert(key, (0.6 * th, *inner)),
            b._vert(key, (th, *mid)),
            b._vert(key, (0, *outer)),
            b._vert(key, (-th, *mid)),
            b._vert(key, (-0.6 * th, *inner)),
        ]
        rows.append((ring, s))
    us = [0.0, 0.45, 1.0, 0.45, 0.0]
    for (ra, sa), (rb, sb) in zip(rows, rows[1:]):
        for k in range(5):
            k2 = (k + 1) % 5
            b._face(key, (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], sa), (us[k2], sa), (us[k2], sb), (us[k], sb)])
    b._face(key, list(reversed(rows[0][0])), [(0.2, 0.0)] * 5)
    b._face(key, rows[-1][0], [(0.2, 1.0)] * 5)


def torus(b, key, center, radius, tube, sides=16, seg=6, squash=1.0):
    """Anneau dans le plan de la lame (œil d'un kunaï, couronne d'éclipse)."""
    _, cy, cz = center
    grid = []
    for k in range(sides):
        a = 2 * math.pi * k / sides
        ring = []
        for j in range(seg):
            c = 2 * math.pi * j / seg
            r = radius + tube * math.cos(c)
            ring.append(b._vert(key, (center[0] + squash * tube * math.sin(c), cy + r * math.cos(a), cz + r * math.sin(a))))
        grid.append(ring)
    for k in range(sides):
        ra, rb = grid[k], grid[(k + 1) % sides]
        for j in range(seg):
            b._face(key, (ra[j], ra[(j + 1) % seg], rb[(j + 1) % seg], rb[j]))


def disc(b, key, center, radius, half, sides=18):
    """Disque dans le plan de la lame."""
    verts = b.lathe(key, [(-half, radius * 0.92, radius * 0.92), (-half * 0.5, radius, radius), (half * 0.5, radius, radius), (half, radius * 0.92, radius * 0.92)], sides=sides)
    b.transform(key, verts, Matrix.Translation(center) @ Matrix.Rotation(math.pi / 2, 4, "Y"))


def haft(b, key, z0, z1, rx, ry, sway=0.0, sides=10, belly=0.0):
    """Manche de hache : ovale, qui ondule de `sway` vers le tranchant et gonfle au talon."""
    rings = []
    steps = 8 if sway else 5
    for k in range(steps + 1):
        s = k / steps
        fat = 1 + belly * math.exp(-((s / 0.12) ** 2))
        rings.append((z0 + (z1 - z0) * s, rx * fat, ry * fat))
    verts = b.lathe(key, rings, sides=sides, uv=True)
    if sway:
        for v in verts:
            s = (v.co.z - z0) / (z1 - z0)
            v.co.y += sway * math.sin(s * math.pi * 2) * (1 - 0.3 * s)


# --- 3. Hachette du bûcheron (Commun, acier + manche rouge) --------------------------------


def lumber_hatchet(b):
    def head_paint(u, v):
        out = mix("#8E96A3", "#A9B1BD", smooth(0.0, 0.6, v))
        out = where(u > 0.62 + 0.05 * np.cos((v - 0.5) * 3), "#DDE2EA", out)  # biseau affûté
        out = where(u > 0.95, "#FFFFFF", out)
        return where((u > 0.1) & (u < 0.16), "#6E7683", out)

    def handle_paint(u, v):
        out = wood(u, v, "#C08A54", "#97653A", "#DBA873", 3.0)
        out = where(v < 0.3, mix("#C8342A", "#E2544A", 0.5 + 0.5 * np.sin(u * 2 * math.pi)), out)  # talon peint
        return where((v > 0.3) & (v < 0.325), "#FFF1D6", out)

    b.part("Head", image=b.texture("Head", head_paint, 128, 128), smooth_angle=25)
    b.part("Handle", image=b.texture("Handle", handle_paint, 64, 256), smooth_angle=45)
    b.part("Steel", "#8E96A3", bevel=0.015)
    b.part("Wedge", "#F0D9B0")

    haft(b, "Handle", -0.75, 1.98, 0.085, 0.13, sway=0.05, belly=0.35)
    b.box("Steel", (0, -0.03, 1.62), (0.27, 0.42, 0.46))  # œil du fer
    b.box("Steel", (0, -0.3, 1.62), (0.22, 0.2, 0.38), taper=0.96)  # marteau
    axe_bit(b, "Head", [(0.14, 1.42, 1.84, 0.13, 0), (0.42, 1.36, 1.88, 0.09, 0.02), (0.66, 1.2, 1.98, 0.05, 0.06), (0.8, 1.1, 2.04, 0, 0.12)])
    b.box("Wedge", (0, -0.02, 1.985), (0.05, 0.2, 0.03))


# --- 6. Kunaï de l'Ombre (Peu commun, acier sombre + violet) --------------------------------


def shadow_kunai(b):
    def blade_paint(u, v):
        d = np.abs(u - 0.5) * 2
        side = u < 0.5
        out = where(side, "#4A4668", "#6A6690")  # deux facettes franches
        out = where(d < 0.06, "#8E8AB8", out)
        out = mix(out, "#A97BFF", smooth(0.72, 0.8, d))
        return where(d > 0.93, "#E9DDFF", out)

    def tape(u, v):
        band = (v * 9 + u * 0.6) % 1
        out = mix("#2E2746", "#4B3F70", smooth(0.1, 0.7, band))
        return where(band < 0.12, "#17122B", out)

    b.part("Blade", image=b.texture("Blade", blade_paint, 128, 256), smooth_angle=5)
    b.part("Handle", image=b.texture("Handle", tape, 64, 256), smooth_angle=45)
    b.part("Iron", "#5A5680", smooth_angle=40, bevel=0.008)
    b.part("Violet", "#8A4BFF", smooth_angle=40)

    def profile(t):
        # Feuille : s'ouvre vite, flancs creusés, longue pointe
        w = 0.2 + 0.4 * (t / 0.2) ** 0.8 if t < 0.2 else 0.6 * (1 - (t - 0.2) / 0.8) ** 0.85
        return -w / 2, w, 0.15 * (0.35 + 0.65 * min(1.0, w / 0.45))

    ts = [0.0, 0.05, 0.1, 0.15, 0.2] + [0.2 + 0.8 * i / 12 for i in range(1, 12)]
    b.blade("Blade", 0.5, 2.12, profile, section="double", ts=ts)
    b.lathe("Iron", [(0.4, 0.1, 0.12), (0.46, 0.12, 0.15), (0.54, 0.1, 0.13)], sides=10)  # col
    for sign in (1, -1):  # deux ergots rabattus à la base
        b.spike("Iron", (0, sign * 0.1, 0.5), (0, sign * 1, -0.35), (0, 0, -1), 0.3, 0.055, 0.07, sides=5, segs=3)
    b.lathe("Handle", [(-0.5, 0.085, 0.085), (0.42, 0.09, 0.09)], sides=10, uv=True)
    b.lathe("Violet", [(-0.56, 0.1, 0.1), (-0.48, 0.1, 0.1)], sides=10)
    torus(b, "Iron", (0, 0, -0.76), 0.18, 0.045, sides=16)
    ribbon = [(-0.02, -0.9), (-0.1, -1.1), (0.02, -1.3), (-0.08, -1.5)]  # bout de ruban noué à l'anneau
    line_slab(b, "Violet", ribbon, 0.1, 0.012)


# --- 7. Kukri des Crêtes (Peu commun, acier + crêtes au couchant) ---------------------------


def ridge_steel(u, v):
    """Acier forgé du kukri : fond sombre martelé, chaîne de montagnes gravée et dorée, tranchant encore rouge de la
    forge. u va du dos (0) au tranchant (1), l'arête de la lame est à u = 0,32."""
    rng = np.random.default_rng(52)
    t = np.clip(v, 0, 1)
    bend = np.maximum((t - 0.3) / 0.7, 0)
    wide = np.where(t < 0.66, 0.32 + 0.34 * smooth(0.12, 0.66, t), 0.66 * np.maximum(1 - (np.maximum(t - 0.66, 0) / 0.34) ** 1.5, 0.02) ** 0.8)
    long, across = t * 2.56, u * wide  # studs : le dessin ne s'étire pas quand la lame s'élargit

    def waves(x, y, k, seed):
        r = np.random.default_rng(seed)
        return sum(np.sin(x * a + y * c + p) for a, c, p in zip(r.normal(0, k, 7), r.normal(0, k, 7), r.uniform(0, 6.28, 7))) / 7

    forged = waves(long, across, 16, 1) + 0.6 * waves(long, across, 38, 2)
    out = mix("#565B68", "#7C8290", smooth(-0.6, 0.6, forged))
    out = mix(out, "#3C404C", 0.5 * smooth(0.1, 0.6, waves(long, across, 60, 3)))
    out = mix(out, "#B7BECB", 0.65 * smooth(0.085, 0.02, u))  # fil du dos poli

    # Crêtes : deux plans. Le pied est vers le tranchant, les sommets vers le dos
    foot = 0.60
    def crest(step, seed, low, high):
        r = np.random.default_rng(seed)
        marks = np.arange(-0.2, 2.9, step) + r.uniform(-0.22, 0.22, len(np.arange(-0.2, 2.9, step))) * step
        tops = np.where(np.arange(len(marks)) % 2 == 0, r.uniform(0.72, 1.0, len(marks)), r.uniform(0.12, 0.45, len(marks)))
        jag = 0.05 * (2 * np.abs((long * 9.0 + seed) % 1 - 0.5) - 0.5) + 0.03 * (2 * np.abs((long * 21.0) % 1 - 0.5) - 0.5)
        return marks, tops, foot - (low + (high - low) * np.interp(long, marks, tops)) - jag

    grow = smooth(0.05, 0.3, t) * smooth(0.97, 0.8, t)
    for step, seed, low, high, dark, gold, pale in (
        (0.2, 7, 0.1, 0.42, "#5A3A22", "#A8712A", "#D69A45"),
        (0.27, 12, 0.02, 0.31, "#6B431C", "#E0A23A", "#FFE39A"),
    ):
        marks, tops, line = crest(step, seed, low, high)
        line = foot - (foot - line) * (0.35 + 0.65 * grow)
        inside = smooth(-0.012, 0.012, u - line) * smooth(foot + 0.012, foot - 0.012, u) * smooth(0.03, 0.07, t)
        # Chaque versant est une facette : clair d'un côté du sommet, sombre de l'autre, avec des ravines
        slope = np.sign(np.interp(long + 0.012, marks, tops) - np.interp(long - 0.012, marks, tops))
        fall = (u - line) / np.maximum(foot - line, 0.03)
        gully = np.abs((long * 13 + slope * fall * 1.1 + 0.25 * waves(long, across, 20, seed)) % 1 - 0.5) * 2
        face = mix(gold, pale, smooth(0.25, 0.8, gully) * (1 - 0.55 * fall))
        shade = mix(dark, gold, 0.55 * smooth(0.45, 0.95, gully) * (1 - 0.6 * fall))
        relief = where(slope > 0, face, shade)
        relief = mix(relief, "#3A2A26", 0.6 * smooth(0.55, 1.0, fall))  # le pied se perd dans la brume
        out = mix(out, relief, inside)
        out = mix(out, "#FFF0B8", 0.95 * smooth(0.028, 0.008, np.abs(u - line - 0.012)) * smooth(0.05, 0.1, t) * smooth(0.97, 0.9, t))
        out = mix(out, "#23252D", 0.7 * smooth(0.03, 0.01, np.abs(u - line + 0.03)) * smooth(0.05, 0.1, t) * smooth(0.97, 0.9, t))

    # Gorge, puis le biseau rougi : flammes dans le métal, fil chauffé à blanc
    out = mix(out, "#20222A", 0.9 * smooth(0.02, 0.008, np.abs(u - foot - 0.02)))
    out = mix(out, "#D9DEE8", 0.8 * smooth(0.014, 0.004, np.abs(u - foot - 0.045)))
    heat = np.clip((u - foot - 0.05) / (0.95 - foot), 0, 1)
    tongue = waves(long, across * 0.4, 26, 5) + 0.6 * waves(long, across * 0.5, 55, 6)
    level = np.clip(heat * 1.05 + 0.32 * tongue * smooth(0, 0.3, heat), 0, 1)
    bevel = ramp([(0.0, "#5E3A34"), (0.22, "#A13B16"), (0.48, "#F2711A"), (0.72, "#FFB13A"), (0.9, "#FFE594"), (1.0, "#FFFBE6")], level)
    out = mix(out, bevel, smooth(foot + 0.045, foot + 0.065, u))
    out = mix(out, "#FFFDF0", smooth(0.935, 0.97, u))
    return np.clip(out, 0, 1)


def ridge_grip(u, v):
    """Poignée : cuir brun enroulé en bandes, croisé de lanières sombres, surpiqûre dorée."""
    turn = (v * 9 + u) % 1  # une bande par tour
    grain = 0.5 + 0.5 * np.sin(u * 61 + 3 * np.sin(v * 70)) * np.sin(v * 190 + 2 * np.sin(u * 25))
    out = mix("#8E4522", "#C46C34", smooth(0.02, 0.45, turn) * smooth(1.0, 0.6, turn))
    out = mix(out, "#6E3216", 0.28 * grain)
    out = mix(out, "#E39A55", 0.5 * smooth(0.12, 0.02, np.abs(turn - 0.34)))
    out = mix(out, "#2E140A", 0.9 * smooth(0.09, 0.03, np.minimum(turn, 1 - turn)))
    for way in (1, -1):  # lanières croisées
        lace = np.abs(((u * 2 + way * v * 3.5) % 1) - 0.5)
        out = mix(out, "#160D0B", 0.75 * smooth(0.085, 0.07, lace))
        out = mix(out, mix("#2B1D1A", "#594038", smooth(0.05, 0.01, lace)), smooth(0.066, 0.056, lace))
    return np.clip(out, 0, 1)


def ridge_kukri(b):
    b.part("Blade", image=b.texture("Blade", ridge_steel, 512, 1024), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", ridge_grip, 256, 512), smooth_angle=45)
    b.part("Brass", "#E8B04A", bevel=0.01, smooth_angle=40)

    def profile(t):
        # Dos qui recule un peu puis plonge vers le tranchant ; ventre large aux deux tiers
        bend = max(0.0, (t - 0.3) / 0.7)
        spine = -0.16 - 0.16 * math.sin(math.pi * min(t / 0.6, 1.0)) + 0.78 * bend**1.5
        if t < 0.66:
            w = 0.32 + 0.34 * smooth(0.12, 0.66, t)
        else:
            w = 0.66 * max(0.0, 1 - ((t - 0.66) / 0.34) ** 1.5) ** 0.8
        return spine, float(w), 0.1 - 0.04 * t

    b.blade("Blade", 0.44, 3.0, profile, ts=[i / 26 for i in range(26)])
    b.slab("Brass", [(0.05, 0.5), (0.17, 0.56), (0.06, 0.62)], 0.05)  # encoche du kukri
    b.lathe("Brass", [(0.32, 0.12, 0.17), (0.46, 0.115, 0.185)], sides=14)
    b.lathe(
        "Handle",
        [(-0.72, 0.13, 0.2), (-0.55, 0.11, 0.15), (-0.28, 0.12, 0.155), (-0.18, 0.135, 0.175), (-0.08, 0.12, 0.155), (0.2, 0.11, 0.14), (0.34, 0.11, 0.15)],
        sides=14,
        uv=True,
    )
    b.lathe("Brass", [(-0.82, 0.1, 0.17), (-0.79, 0.135, 0.215), (-0.71, 0.135, 0.21)], sides=14)  # pommeau évasé


# --- 10. Hache du Nord (Rare, hache barbue, acier bleu + fourrure) --------------------------


def north_axe(b):
    def head_paint(u, v):
        out = mix("#51688A", "#7C97BC", smooth(0.0, 0.7, u))
        # Frise de chevrons gravée, puis fil givré
        chevron = np.abs(((v * 7 + np.abs(u - 0.36) * 5) % 1) - 0.5) < 0.1
        out = where((u > 0.22) & (u < 0.5) & chevron, "#CFEFFF", out)
        out = where(((u > 0.18) & (u < 0.21)) | ((u > 0.51) & (u < 0.54)), "#2F4464", out)
        frost = 0.72 + 0.05 * np.abs(((v * 9) % 1) - 0.5) * 2
        out = mix(out, "#E4F6FF", smooth(frost - 0.02, frost + 0.04, u))
        return where(u > 0.955, "#FFFFFF", out)

    def handle_paint(u, v):
        out = wood(u, v, "#6E4A34", "#4A2F22", "#8E6446", 4.0)
        lace = (v > 0.12) & (v < 0.46)
        cord = np.abs(((u * 2 + v * 22) % 1) - 0.5) < 0.2
        return where(lace, where(cord, "#9FD3F5", "#33507A"), out)

    b.part("Head", image=b.texture("Head", head_paint, 128, 256), smooth_angle=25)
    b.part("Handle", image=b.texture("Handle", handle_paint, 64, 256), smooth_angle=45)
    b.part("Iron", "#3E5474", bevel=0.015)
    b.part("Fur", "#F2EEE6", smooth_angle=20)
    b.part("Steel", "#A9C4E0", smooth_angle=30, bevel=0.008)

    haft(b, "Handle", -0.95, 2.2, 0.095, 0.13, belly=0.2)
    b.box("Iron", (0, -0.02, 1.82), (0.3, 0.42, 0.52))
    b.slab("Iron", [(-0.2, 1.6), (-0.2, 2.04), (-0.46, 1.96), (-0.54, 1.82), (-0.46, 1.68)], 0.1)  # contrepoids
    # Fer à barbe : le bas du tranchant descend loin sous l'œil
    axe_bit(
        b,
        "Head",
        [(0.16, 1.6, 2.06, 0.14, 0), (0.45, 1.5, 2.1, 0.1, 0.0), (0.72, 1.22, 2.22, 0.07, 0.04), (0.94, 0.9, 2.36, 0.035, 0.1), (1.04, 0.82, 2.42, 0, 0.14)],
        points=14,
    )
    for k in range(11):  # col de fourrure sous le fer
        a = 2 * math.pi * k / 11
        out = (math.cos(a), math.sin(a), 0)
        b.spike("Fur", (out[0] * 0.08, out[1] * 0.1, 1.5), (out[0] * 0.55, out[1] * 0.55, -1), (-out[0], -out[1], 0), 0.34, 0.1, 0.05, sides=5, segs=2)
    b.lathe("Iron", [(1.42, 0.135, 0.165), (1.56, 0.14, 0.17)], sides=12)
    b.spike("Steel", (0, 0, 2.16), (0, 0, 1), (0, 1, 0), 0.34, 0.1, 0.0, sides=6, segs=2)  # pointe
    b.lathe("Iron", [(-1.04, 0.1, 0.13), (-0.9, 0.13, 0.17)], sides=12)

    # Neige posée sur tout ce qui regarde le ciel quand la hache est en main : haut du fer, contrepoids,
    # pied de la pointe. (La rafale autour est un dessin animé : tools/vfx/element_snow.py)
    b.part("Snow", "#F4FAFF", smooth_angle=60)
    b.heap(
        "Snow",
        [
            ((0.01, -0.46, 1.9), (0.13, 0.11, 0.1)),
            ((-0.01, -0.33, 2.0), (0.15, 0.13, 0.12)),
            ((0.02, -0.15, 2.09), (0.19, 0.16, 0.14)),
            ((-0.03, 0.02, 2.13), (0.18, 0.15, 0.16)),
            ((0.03, 0.2, 2.11), (0.18, 0.15, 0.15)),
            ((-0.01, 0.38, 2.1), (0.15, 0.15, 0.11)),
            ((0.01, 0.55, 2.17), (0.14, 0.14, 0.13)),
            ((0.0, 0.7, 2.24), (0.12, 0.12, 0.1)),
            ((0.01, 0.84, 2.33), (0.1, 0.11, 0.09)),
            ((0.0, 0.96, 2.4), (0.07, 0.09, 0.07)),
            # coulées sur les deux faces
            ((0.12, 0.32, 1.99), (0.05, 0.1, 0.13)),
            ((-0.11, 0.5, 2.04), (0.05, 0.09, 0.15)),
            ((0.15, -0.08, 1.96), (0.05, 0.1, 0.14)),
            ((-0.15, -0.14, 1.95), (0.05, 0.09, 0.12)),
        ],
    )


# --- 12. Serpe Lunaire (Rare, croissant de lune + bleu nuit) --------------------------------


def lunar_moon(u, v):
    """Pierre de lune : laiteuse, grands cratères gris-bleu taillés à facettes, veines et bords blancs.
    (u, v) est déplié en studs avec la vraie largeur du croissant, pour que les cratères ne s'étirent pas."""
    rng = np.random.default_rng(41)
    a = np.radians(-60 + 261 * v)
    toward = np.cos(a) * -0.12 + np.sin(a) * -0.34
    start = toward + np.sqrt(np.maximum(toward**2 - 0.13 + 0.92**2, 0))
    wide = np.maximum(1.12 - start, 0.01)
    r = start + u * wide
    y, z = r * np.cos(a), r * np.sin(a)
    wy = y + 0.018 * np.sin(z * 19 + 1) + 0.01 * np.sin(z * 43)
    wz = z + 0.018 * np.sin(y * 17 + 2) + 0.01 * np.sin(y * 47 + 1)
    # Cratères : gros au ventre du croissant, petits vers les pointes
    holes = []
    for k in range(600):
        big = k < 300
        if sum((p[2] > 0.05) == big for p in holes) >= (9 if big else 13):
            continue
        g, x = float(np.clip(rng.normal(0.5, 0.15 if big else 0.2), 0.06, 0.94)), rng.uniform(0.0, 1.0) ** 1.4
        b = math.radians(-60 + 261 * g)
        t = math.cos(b) * -0.12 + math.sin(b) * -0.34
        s = t + math.sqrt(max(t * t - 0.13 + 0.92**2, 0))
        room = 1.12 - s
        size = room * (rng.uniform(0.17, 0.33) if big else rng.uniform(0.05, 0.11))
        at = s + size * 0.7 + x * max(room - size * 1.8, 0)
        cy, cz = at * math.cos(b), at * math.sin(b)
        if (size > 0.05) == big and all(math.hypot(cy - p[0], cz - p[1]) > (size + p[2]) * 0.96 + 0.01 for p in holes):
            holes.append((cy, cz, size))
    milk = 0.5 + 0.22 * np.sin(wy * 9 + 2 * np.sin(wz * 7)) + 0.16 * np.sin(wz * 21 + 2 * np.sin(wy * 15)) + 0.1 * np.sin(wy * 47 + wz * 39)
    out = ramp([(0, "#97A6E4"), (0.45, "#C9D4FA"), (0.8, "#EDF2FF"), (1, "#FFFFFF")], np.clip(milk, 0, 1))
    seeds = np.stack([rng.uniform(-1.15, 1.15, 90), rng.uniform(-1.15, 1.15, 90)], axis=1)
    away = np.stack([np.hypot(wy - p, wz - q) for p, q in seeds])
    order = np.sort(away, axis=0)
    pane = rng.uniform(-1, 1, 90)[np.argmin(away, axis=0)]
    out = mix(out, where(pane > 0, "#FFFFFF", "#8F9FDC"), 0.42 * np.abs(pane))
    out = mix(out, "#FFFFFF", 0.8 * smooth(0.016, 0.002, order[1] - order[0]))
    for n, (cy, cz, size) in enumerate(holes):
        dy, dz = wy - cy, wz - cz
        turn = np.arctan2(dz, dy)
        sides = 5 + n % 3  # contour anguleux
        step = 2 * math.pi / sides
        shape = np.cos(math.pi / sides) / np.cos((turn + n) % step - math.pi / sides)
        d = np.hypot(dy, dz) / (size * (0.75 + 0.25 * shape))
        lit = 0.5 + 0.5 * np.cos(np.floor((turn + n) / step) * step - 2.2)  # une facette par côté
        dark = ramp([(0, "#57608F"), (0.45, "#7C87B8"), (1, "#C2CCF2")], np.clip(0.08 + 0.85 * lit * smooth(0.1, 0.8, d) + 0.22 * milk, 0, 1))
        out = mix(out, dark, smooth(1.0, 0.9, d) * (0.95 if size > 0.05 else 0.7))
        out = mix(out, "#FFFFFF", 0.9 * smooth(0.9, 0.99, d) * smooth(1.13, 1.02, d) * (1 - 0.75 * lit))  # lèvre claire d'un côté
    out = mix(out, "#7F8FD2", 0.3 * smooth(0.46, 0.44, u))  # le pan intérieur prend moins la lumière
    rim = np.maximum(smooth(0.055, 0.02, (1 - u) * wide), smooth(0.03, 0.01, u * wide))
    return mix(out, "#F7FBFF", rim)


def lunar_night(u, v):
    """Hampe : laque bleu nuit, voie lactée et étoiles."""
    out = mix("#1B2668", "#2F45B4", 0.5 + 0.5 * np.sin(v * 9 + u * 6.283))
    out = mix(out, "#5B7BFF", 0.5 * np.exp(-(((((u + v * 2.5) % 1) - 0.5) / 0.13) ** 2)))
    rng = np.random.default_rng(3)
    for k in range(70):
        cu, cv, big = rng.uniform(0, 1), rng.uniform(0, 1), k % 6 == 0
        du, dv = np.abs(u - cu) * 0.6, np.abs(v - cv) * 5.1
        out = where(np.sqrt(du) + np.sqrt(dv) < (0.36 if big else 0.2), "#FFFFFF" if k % 3 else "#FFE9A8", out)
    return out


def lunar_sickle(b):
    b.part("Blade", image=b.texture("Blade", lunar_moon, 256, 1024), smooth_angle=12)
    b.part("Shaft", image=b.texture("Shaft", lunar_night, 64, 512), smooth_angle=50)
    b.part("Grip", image=b.texture("Grip", lambda u, v: wrap(u, v, "#2C48D8", "#5C80FF", "#16247C", "#0E1650"), 128, 256), smooth_angle=50)
    b.part("Silver", "#D9A04A", bevel=0.01)
    b.part("Moon", "#FFD46A", smooth_angle=30)

    b.lathe("Shaft", [(-2.2, 0.095, 0.095), (2.9, 0.095, 0.095)], sides=10, uv=True)
    for za, zb in ((-0.42, 0.42), (-1.72, -0.88)):
        b.lathe("Grip", [(za, 0.117, 0.117), (zb, 0.117, 0.117)], sides=10, uv=True)
        for z in (za - 0.06, zb):
            b.lathe("Silver", [(z, 0.13, 0.13), (z + 0.06, 0.13, 0.13)], sides=10)
    # Croissant ouvert vers le bas et la hampe : le tranchant est le bord extérieur
    crescent(b, "Blade", (0.55, 2.3), 1.12, 0.92, (-0.12, -0.34), 0.07, -60, 201, n=30)
    b.box("Silver", (0, 0, 2.74), (0.26, 0.34, 0.42))  # douille
    for sign in (1, -1):
        verts = b.slab("Moon", star(0.17, 0.07, 4, math.pi / 2), 0.02)
        b.transform("Moon", verts, Matrix.Translation((sign * 0.14, 0, 2.74)))
    verts = b.slab("Moon", star(0.2, 0.08, 4, math.pi / 2), 0.035)  # étoile suspendue dans le creux
    b.transform("Moon", verts, Matrix.Translation((0, 0.72, 2.2)))
    line_slab(b, "Silver", [(0.72, 2.36), (0.72, 2.95)], 0.02, 0.01)
    b.lathe("Silver", [(-2.3, 0.07, 0.07), (-2.24, 0.12, 0.12), (-2.14, 0.12, 0.12)], sides=10)
    b.gem("Moon", (0, 0, -2.3), 0.22, (0, 0, -1), height=0.7)


# --- 13. Fendoir de Fer (Rare, première épée géante : fer rougi à la forge + bois) -------------------
# Grand fendoir de boucher : ventre arrondi vers la pointe, plaques rivetées au dos. Ni plaque de fer
# brute, ni bandages, ni trous dans la lame (doc 05 §5).


def iron_paint(u, v):
    """Fer sorti de la forge : sombre au dos, rouge au ventre, tranchant jaune presque blanc. La chaleur remonte
    en nervures depuis le biseau ; les coups de marteau se voient en plus froid (croûte) et en plus chaud."""
    rng = np.random.default_rng(9)
    long = v * 4.1  # même échelle en long et en large
    sway = 0.05 * np.sin(v * 17 + 1) + 0.035 * np.sin(v * 41 + 2) + 0.02 * np.sin(v * 83)
    heat = 0.06 + 0.6 * smooth(0.12, 0.84, u + sway) ** 1.35
    crack = []
    for k in range(40):  # coups de marteau : creux doux, une lèvre plus chaude et l'autre plus froide
        cu, cv, r = rng.uniform(0.1, 0.7), (k + rng.uniform(0.1, 0.9)) / 40 * 4.1, rng.uniform(0.07, 0.12)
        du, dv = (u - cu) * 1.05 / r, (long - cv) / r
        bowl = smooth(1.0, 0.75, np.hypot(du, dv))
        heat = heat + bowl * (0.13 * np.clip(0.75 * dv + 0.65 * du, -1, 1) - 0.01)
    for k in range(20):  # nervures de chaleur, qui montent du biseau en zigzag
        at, height, lean, phase = (k + rng.uniform(0.15, 0.85)) / 20 * 4.1, rng.uniform(0.16, 0.5), rng.uniform(-0.3, 0.3), rng.uniform(0, 6)
        up = (0.8 - u) / height
        path = at + lean * up * height + 0.03 * np.sin(np.clip(up, -1, 1) * 11 + phase)
        wide = 0.013 + 0.03 * np.clip(1 - up, 0, 1) ** 0.8
        glow = np.exp(-(((long - path) / wide) ** 2)) * smooth(1.0, 0.7, up)
        heat = heat + 0.3 * glow * np.clip(1 - 0.5 * up, 0.5, 1) * (u < 0.8)
        crack.append(glow * (u >= 0.79))
    bevel = 0.8 + 0.035 * np.sin(v * 29) + 0.03 * np.sin(v * 67 + 1) + 0.14 * smooth(0.82, 0.97, u) + 0.16 * np.clip(sum(crack), 0, 1)
    heat = np.where(u > 0.79, bevel, heat)
    heat = np.where((u > 0.772) & (u <= 0.79), heat - 0.2, heat)  # arête du biseau
    stops = [(0, "#6E6067"), (0.1, "#85696A"), (0.2, "#8C5048"), (0.32, "#B43A22"), (0.46, "#E24614"), (0.62, "#FF6A18"), (0.8, "#FFA42A"), (0.92, "#FFD95A"), (1, "#FFF6CC")]
    # Le jeu assombrit les textures : les parties froides sont peintes claires, sinon le dos vire au noir
    return where(u > 0.968, "#FFF8DC", ramp(stops, np.clip(heat, 0, 1)))


def iron_cleaver(b):
    b.part("Blade", image=b.texture("Blade", iron_paint, 256, 1024), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wood(u, v, "#8A5A3C", "#613A24", "#AE7A52", 4.0), 64, 256), smooth_angle=45)
    b.part("Iron", "#6A6167", bevel=0.02)  # fer sombre, réchauffé par la lame
    b.part("Rivet", "#E8A04A", smooth_angle=40)

    def profile(t):
        edge = 0.52 + 0.12 * math.sin(math.pi * min(t / 0.95, 1.0))
        spine = -0.46
        if t > 0.82:
            s = (t - 0.82) / 0.18
            edge -= 0.75 * s**2.4
            spine += 0.16 * s**2
        return spine, max(edge - spine, 0.02), 0.22 - 0.05 * t

    b.blade("Blade", 0.9, 5.1, profile, ts=[i / 18 * 0.82 for i in range(19)] + [0.82 + 0.18 * i / 8 for i in range(1, 8)])
    b.box("Iron", (0, -0.42, 2.75), (0.3, 0.24, 3.5))  # dos renforcé
    for z in (1.25, 2.0, 2.75, 3.5, 4.25):
        rivet(b, "Rivet", z, half=0.175, radius=0.065, y=-0.42)
    b.plate("Iron", kit.octagon(0.2, 0.68, 0.35), 0.66, 0.92, taper=0.95)  # garde
    for sign in (1, -1):
        rivet(b, "Rivet", 0.79, half=0.215, radius=0.07, y=sign * 0.42)
    b.lathe("Handle", [(-1.42, 0.15, 0.17), (-0.4, 0.165, 0.19), (0.62, 0.15, 0.175)], sides=14, uv=True)
    for z in (-0.95, -0.46, 0.5):
        b.lathe("Iron", [(z, 0.178, 0.2), (z + 0.1, 0.178, 0.2)], sides=10)
    b.lathe("Iron", [(-1.64, 0.14, 0.16), (-1.56, 0.21, 0.23), (-1.4, 0.2, 0.22)], sides=8)


# --- 16. Bipenne du Colosse (Épique, pierre de temple + bronze + ambre) ---------------------


def colossus_head(u, v):
    """Pierre du Colosse : blocs taillés, joints noirs au bord et fissures d'or au cœur, fil de métal en fusion."""
    rng = np.random.default_rng(23)
    tall = 0.66 + 1.44 * smooth(0.1, 0.95, u)  # le fer s'ouvre vers le tranchant : même échelle partout (studs)
    wide, long = u * 1.14, (v - 0.5) * tall
    wx = wide + 0.025 * np.sin(long * 9 + 1) + 0.014 * np.sin(long * 23)
    wy = long + 0.03 * np.sin(wide * 11 + 2) + 0.015 * np.sin(wide * 29 + 1)
    seeds = []
    for row, (x, count) in enumerate(((0.12, 2), (0.42, 3), (0.72, 4), (1.02, 6))):
        span = np.interp(x / 1.14, [0.1, 0.95], [0.66, 2.1])
        for k in range(count):
            seeds.append((x + rng.uniform(-0.13, 0.13), ((k + 0.5 + rng.uniform(-0.38, 0.38)) / count - 0.5) * span))
    away = np.stack([np.hypot(wx - x, wy - y) for x, y in seeds])
    order = np.sort(away, axis=0)
    plate, gap = np.argmin(away, axis=0), order[1] - order[0]
    at, tone, lean = np.array(seeds), rng.uniform(-0.14, 0.14, len(seeds)), rng.uniform(-1.1, 1.1, (len(seeds), 2))
    facet = tone[plate] + lean[plate, 0] * (wx - at[plate, 0]) + lean[plate, 1] * (wy - at[plate, 1])
    # Éclats : chaque bloc a deux ou trois pans, taillés net
    cut = np.sin(plate * 2.4) * (wx - at[plate, 0]) + np.cos(plate * 2.4) * (wy - at[plate, 1])
    facet = facet + np.where(cut > 0.03, 0.16, -0.1) + 0.06 * np.sin(wx * 37 + plate) * np.sin(wy * 31)
    out = mix("#5F5658", "#C9BCB2", np.clip(0.42 + facet, 0, 1))
    out = mix(out, "#EDE3D6", 0.6 * smooth(0.022, 0.04, gap) * smooth(0.07, 0.04, gap))  # arêtes éclairées
    # Joints fins et noirs ; l'or ne brûle que dans la grande fissure, du manche au tranchant, et ses départs
    main = 0.16 * np.sin(wide * 6.5 + 0.6) - 0.04
    glow = np.clip(np.exp(-(((long - main) / 0.17) ** 2)) + 0.8 * np.exp(-(((long - 0.62) / 0.14) ** 2)) * (wide > 0.7), 0, 1)
    width = 0.011 + 0.024 * glow
    heat = np.clip(1 - gap / width, 0, 1)
    out = mix(out, mix("#3A2E2C", "#A8560F", glow), smooth(2.6, 1.0, gap / width) * 0.75)
    gold = ramp([(0, "#D96E0A"), (0.45, "#FFA01E"), (0.85, "#FFD45A"), (1, "#FFF3B8")], np.clip(0.15 + 0.9 * heat, 0, 1))
    out = mix(out, mix("#1E1718", gold, glow), smooth(0.0, 0.3, heat))
    # Le biseau : la pierre rougeoie, le fil est blanc d'or
    edge = smooth(0.84, 1.0, u + 0.012 * np.sin(v * 60) + 0.016 * np.sin(v * 23)) * smooth(0.0, 0.012, gap - 0.004)
    out = mix(out, ramp([(0, "#A0663A"), (0.4, "#E87C14"), (0.8, "#FFA92E"), (1, "#FFD060")], edge), 0.9 * edge)
    return where(u > 0.978, "#FFF1C4", out)


def colossus_handle(u, v):
    out = mix("#4A3E3A", "#6E5F56", 0.5 + 0.5 * np.sin(u * 2 * math.pi * 3))
    ring = np.abs(((v * 9) % 1) - 0.5) > 0.42
    out = where(ring, "#E8A53A", out)
    return where((v > 0.16) & (v < 0.46), wrap(u, v * 2.2, "#54423A", "#7A6254", "#2E221E", "#1C1412"), out)


def colossus_axe(b):
    b.part("Head", image=b.texture("Head", colossus_head, 512, 512), smooth_angle=25)
    b.part("Handle", image=b.texture("Handle", colossus_handle, 128, 512), smooth_angle=45)
    b.part("Bronze", "#E8A53A", bevel=0.015)
    b.part("Stone", "#8E827C", bevel=0.02)
    b.part("Glow", "#FFB02E", smooth_angle=20)

    haft(b, "Handle", -1.25, 2.6, 0.12, 0.14, belly=0.15)
    b.box("Stone", (0, 0, 2.05), (0.42, 0.5, 0.8))
    for sign in (1, -1):
        axe_bit(
            b,
            "Head",
            [(0.22, 1.72, 2.38, 0.17, 0), (0.5, 1.62, 2.48, 0.13, 0.0), (0.85, 1.34, 2.76, 0.08, 0.04), (1.12, 1.06, 3.04, 0.03, 0.12), (1.2, 1.0, 3.1, 0, 0.16)],
            sign=sign,
            points=10,
        )
        b.gem("Glow", (sign * 0.215, 0.0, 2.05), 0.46, (sign, 0, 0), height=0.35)
        for z in (1.64, 2.46):
            b.box("Bronze", (0, 0, z), (0.46, 0.54, 0.1))
    b.lathe("Bronze", [(2.5, 0.16, 0.18), (2.62, 0.16, 0.18)], sides=10)
    b.spike("Bronze", (0, 0, 2.6), (0, 0, 1), (0, 1, 0), 0.46, 0.13, 0.0, sides=6, segs=2)
    b.lathe("Bronze", [(-1.5, 0.1, 0.12), (-1.4, 0.2, 0.22), (-1.22, 0.18, 0.2)], sides=8)
    b.lathe("Glow", [(-1.36, 0.205, 0.225), (-1.3, 0.2, 0.22)], sides=8)


# --- 17. Tranche-Volcan (Épique, machette de basalte et de lave) ----------------------------


def volcano_splitter(b):
    def blade_paint(u, v):
        out = mix("#4A3A44", "#5E4852", smooth(0.0, 0.5, u))  # basalte
        # Plaques de roche : cellules de Voronoï, la lave brille dans les joints
        rng = np.random.default_rng(21)
        pts = [(rng.uniform(-0.05, 0.8), rng.uniform(-0.02, 1.02)) for _ in range(46)]
        d1 = np.full(u.shape, 9.0)
        d2 = np.full(u.shape, 9.0)
        for cu, cv in pts:
            d = np.hypot((u - cu) * 0.7, (v - cv) * 3.3)
            d2 = np.where(d < d1, d1, np.minimum(d2, d))
            d1 = np.minimum(d1, d)
        joint = d2 - d1
        width = 0.02 + 0.05 * smooth(0.2, 0.75, u)
        out = mix(out, "#C8281A", 1 - smooth(width, width + 0.05, joint))
        out = where(joint < width, "#FF7A2B", out)
        out = where(joint < width * 0.4, "#FFD23F", out)
        edge = 0.76 + 0.04 * np.sin(v * 2 * math.pi * 6)
        hot = np.clip((u - edge) / 0.24, 0, 1)
        out = where(u > edge, ramp([(0, "#FF3B1F"), (0.4, "#FF7A2B"), (0.8, "#FFD23F"), (1, "#FFF3C4")], hot), out)
        return where(u > 0.965, "#FFF3C4", out)

    b.part("Blade", image=b.texture("Blade", blade_paint, 128, 512), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#E2542A", "#FF8A4D", "#8A2412", "#2A1A1E"), 128, 256), smooth_angle=45)
    b.part("Rock", "#4A3A44", smooth_angle=5)
    b.part("Glow", "#FF6A2B", smooth_angle=20)
    b.part("Brass", "#F2A93B", bevel=0.01)

    z0, z1 = 0.5, 4.1

    def profile(t):
        if t <= 0.8:
            w = 0.46 + 0.36 * (t / 0.8) ** 1.2
            return -0.24, w, 0.14 - 0.04 * t
        s = (t - 0.8) / 0.2
        return -0.24 + 0.3 * s**1.6, 0.82 * (1 - s) ** 0.75, (0.108) * (1 - 0.4 * s)

    b.blade("Blade", z0, z1, profile, ts=[i / 20 * 0.8 for i in range(21)] + [0.8 + 0.2 * i / 7 for i in range(1, 7)])
    for t, h, w in ((0.1, 0.2, 0.2), (0.24, 0.3, 0.26), (0.4, 0.22, 0.2), (0.54, 0.32, 0.26), (0.7, 0.2, 0.2)):  # crête de roche
        z = z0 + t * (z1 - z0)
        b.slab("Rock", [(-0.2, z - w * 0.6), (-0.2, z + w * 0.7), (-0.24 - h, z + w * 0.5), (-0.24 - h * 0.55, z - w * 0.2)], 0.075)
    for t in (0.17, 0.32, 0.47, 0.62):  # lave entre les rochers
        z = z0 + t * (z1 - z0)
        b.gem("Glow", (0, -0.23, z), 0.22, (0, -1, 0), height=0.3)
    b.plate("Rock", kit.octagon(0.2, 0.4, 0.4), 0.34, 0.52, taper=0.9)
    b.plate("Glow", kit.octagon(0.206, 0.406, 0.4), 0.41, 0.45)
    b.lathe("Handle", [(-0.85, 0.12, 0.15), (-0.3, 0.135, 0.165), (0.36, 0.12, 0.15)], sides=14, uv=True)
    b.lathe("Brass", [(-0.94, 0.12, 0.15), (-0.82, 0.14, 0.17)], sides=12)
    b.spike("Rock", (0, 0, -0.92), (0, -0.2, -1), (0, 1, 0), 0.34, 0.13, 0.06, sides=5, segs=2)


# --- 20. Crocs du Vent (Légendaire, doubles lames : turquoise + blanc) ----------------------


def wind_fangs(b):
    def blade_paint(u, v):
        out = ramp([(0, "#1E8F86"), (0.3, "#3FCBA8"), (0.7, "#A8FFE6"), (1, "#FFFFFF")], u)
        # Filets d'air qui remontent la lame et s'enroulent
        for k, (phase, width) in enumerate(((0.0, 0.05), (0.35, 0.035), (0.7, 0.045))):
            line = 0.28 + 0.2 * k + 0.07 * np.sin(v * 2 * math.pi * 1.6 + phase * 6)
            out = where(np.abs(u - line) < width * (1 - v * 0.5), "#F2FFFB", out)
        out = where(u > 0.94, "#FFFFFF", out)
        return where(u < 0.04, "#0F5F5A", out)

    b.part("Blade", image=b.texture("Blade", blade_paint), smooth_angle=8)
    b.part("Handle", image=b.texture("Handle", lambda u, v: wrap(u, v, "#2FB894", "#7DF0D0", "#15645A", "#F2FFFB"), 128, 256), smooth_angle=45)
    b.part("Silver", "#DDEBEA", smooth_angle=30, bevel=0.008)
    b.part("Feather", "#F2FFFB", smooth_angle=20)
    b.part("Glow", "#8FFFE0", smooth_angle=30)

    def profile(t):
        # Croc : large à la base, qui se courbe vers le tranchant jusqu'à une pointe fine
        spine = -0.2 - 0.2 * math.sin(math.pi * t) + 0.45 * t**2
        w = 0.42 * (1 - t) ** 0.6 + 0.02 * (1 - t)
        return spine, w, 0.1 * (1 - 0.5 * t)

    b.blade("Blade", 0.6, 3.1, profile, ts=[i / 24 for i in range(24)])
    b.lathe("Handle", [(-0.6, 0.11, 0.13), (0.0, 0.118, 0.138), (0.46, 0.112, 0.132)], sides=12, uv=True)
    b.lathe("Silver", [(0.44, 0.13, 0.16), (0.62, 0.12, 0.2)], sides=12)
    for k, (length, lift) in enumerate(((0.78, 0.5), (0.62, 0.12), (0.46, -0.25))):  # aile de plumes au dos
        base = (0, -0.12, 0.6 - 0.07 * k)
        n = math.hypot(1, lift)
        d = (-1 / n, lift / n)
        p = (-d[1], d[0])
        pts = [(0, -0.07), (0.55, -0.1), (1.0, 0.04), (0.6, 0.1), (0, 0.06)]
        b.slab("Feather", [(base[1] + length * a * d[0] + c * p[0], base[2] + length * a * d[1] + c * p[1]) for a, c in pts], 0.028 - 0.004 * k)
    b.spike("Silver", (0, 0.12, 0.56), (0, 1, 0.25), (0, 0, 1), 0.36, 0.07, 0.1, sides=5, segs=3)  # quillon côté tranchant
    for sign in (1, -1):
        b.gem("Glow", (sign * 0.12, 0.0, 0.54), 0.2, (sign, 0, 0))
    torus(b, "Silver", (0, 0, -0.74), 0.13, 0.04, sides=14)
    b.gem("Glow", (0, 0, -0.87), 0.14, (0, 0, -1), height=0.8)


# --- 24. Hache d'Éclipse (Cosmique : disque noir, couronne d'or, croissants) ----------------


def eclipse_head(u, v):
    """Croissants de soleil : monture de bronze sombre ourlée d'or, or en fusion craquelé, fil presque blanc.
    u : de la monture au tranchant, v : d'une corne à l'autre."""
    rng = np.random.default_rng(33)
    wide, long = u * 0.8, v * 3.8  # studs
    wx = wide + 0.02 * np.sin(long * 9 + 1) + 0.01 * np.sin(long * 23)
    wy = long + 0.025 * np.sin(wide * 13 + 2) + 0.012 * np.sin(wide * 31)
    seeds = np.stack([rng.uniform(0.1, 0.7, 64), rng.uniform(-0.05, 3.85, 64)], axis=1)
    away = np.stack([np.hypot((wx - x) * 1.25, wy - y) for x, y in seeds])
    order = np.sort(away, axis=0)
    plate, gap = np.argmin(away, axis=0), order[1] - order[0]
    tone = rng.uniform(-0.1, 0.1, 64)[plate]
    heat = np.clip(0.2 + 0.62 * smooth(0.2, 0.85, u) + tone + 0.05 * np.sin(wx * 31 + wy * 17), 0, 1)
    gold = [(0, "#A34A0C"), (0.25, "#DB7412"), (0.5, "#F8A428"), (0.75, "#FFCB50"), (1, "#FFE795")]
    out = ramp(gold, heat)
    out = mix(out, ramp([(0, "#FFB02E"), (1, "#FFF6CC")], smooth(0.3, 0.8, u)), 0.85 * smooth(0.035, 0.006, gap))  # veines de lumière
    # Le biseau : large bande claire, bordée d'un trait net
    cut = 0.76 + 0.018 * np.sin(v * 19) + 0.01 * np.sin(v * 47 + 1)
    edge = ramp([(0, "#FFC545"), (0.5, "#FFE68C"), (1, "#FFFDF0")], smooth(cut, 0.97, u + 0.02 * np.sin(long * 40 + wide * 30)))
    out = mix(out, edge, smooth(cut - 0.008, cut + 0.008, u))
    out = mix(out, "#B85A10", 0.75 * smooth(0.02, 0.008, np.abs(u - cut + 0.012)))
    # La monture : bronze violacé, dents pointées vers le tranchant, ourlet d'or
    teeth = 0.17 + 0.17 * (1 - np.abs(((v * 11) % 1) - 0.5) * 2) ** 2.2
    frame = smooth(teeth + 0.008, teeth - 0.008, u)
    bronze = ramp([(0, "#4A3352"), (0.5, "#6E4A3C"), (1, "#8F6234")], np.clip(u / 0.3 + 0.15 * np.sin(long * 21), 0, 1))
    out = mix(out, bronze, frame)
    out = mix(out, "#FFD873", smooth(0.03, 0.014, np.abs(u - teeth)))
    return where(u < 0.045, "#FFCB57", out)


def eclipse_handle(u, v):
    """Manche : cuir noir violacé tressé, bagues d'or, laque de nuit piquée d'étoiles."""
    out = mix("#1C1438", "#37276E", 0.5 + 0.5 * np.sin(v * 11 + u * 6.283))
    rng = np.random.default_rng(13)
    for _ in range(40):
        cu, cv, r = rng.uniform(0, 1), rng.uniform(0.5, 1), rng.choice([0.1, 0.16, 0.26])
        out = where(np.sqrt(np.abs(u - cu) * 0.85) + np.sqrt(np.abs(v - cv) * 3.3) < r, "#FFE7A0", out)
    grip = (v > 0.12) & (v < 0.5)
    out = where(grip, wrap(u, v * 2.4, "#4B34A0", "#6B4FD0", "#1E1444", "#100B20"), out)
    for at in (0.12, 0.5, 0.74):
        d = np.abs(v - at)
        out = where(d < 0.014, mix("#B8720F", "#FFE08A", smooth(0.014, 0.002, d)), out)
    return out


def eclipse_moon(u, v):
    """La lune : mers sombres, cratères cernés de clair, et le feu du soleil caché qui lèche le bord du bas."""
    rng = np.random.default_rng(57)
    x, y = (u - 0.5) * 2, (v - 0.5) * 2
    far = np.hypot(x, y)
    sea = np.zeros_like(u)
    for _ in range(26):  # bosses douces de tailles variées : des mers aux bords découpés
        a, r = rng.uniform(0, 6.283), rng.uniform(0, 0.95)
        size = rng.uniform(0.1, 0.34)
        sea += rng.choice([-1, 1]) * np.exp(-(((x - r * np.cos(a)) ** 2 + (y - r * np.sin(a)) ** 2) / size**2))
    sea += 0.16 * np.sin(x * 17 + 3 * np.sin(y * 9)) * np.sin(y * 15 + 2) + 0.09 * np.sin(x * 37 + y * 11) * np.sin(y * 41 - x * 7)
    light = np.clip(0.52 + 0.3 * (0.45 * y - 0.55 * x) + 0.1 * sea, 0, 1)
    out = ramp([(0, "#3A2E5C"), (0.45, "#63568C"), (0.75, "#9387BC"), (1, "#C9C1E6")], light)
    out = mix(out, "#1B1233", 0.82 * smooth(0.12, 0.3, sea))
    for cx, cy, r in ((-0.4, 0.45, 0.17), (0.3, 0.1, 0.12), (-0.12, -0.2, 0.2), (0.48, 0.5, 0.1), (-0.62, -0.05, 0.09), (0.08, 0.68, 0.08), (0.45, -0.3, 0.11)):
        d = np.hypot(x - cx, y - cy) / r
        shade = ((x - cx) - (y - cy)) / r  # la lumière vient d'en haut à gauche
        out = mix(out, mix("#2A1F48", "#4A3D70", smooth(-0.8, 0.8, shade)), 0.85 * smooth(1.0, 0.86, d))
        out = mix(out, "#DAD2F2", 0.75 * np.exp(-(((d - 1.0) / 0.1) ** 2)) * smooth(-0.6, 0.7, shade))
    low = smooth(-0.42, -1.1, y + 0.09 * np.sin(x * 11) + 0.06 * np.sin(x * 23 + 2) - 0.05 * np.abs(np.sin(x * 15)))
    fire = np.clip(low * smooth(0.4, 0.95, far) * 1.1 + 0.45 * smooth(0.91, 0.99, far) * smooth(0.3, -0.6, y), 0, 1)
    out = mix(out, ramp([(0, "#8E2208"), (0.45, "#F5820F"), (0.8, "#FFCB4A"), (1, "#FFF0B0")], fire), smooth(0.12, 0.45, fire))
    return where(far > 1.02, "#1D1438", out)  # les coins servent au pommeau


def lens(b, key, center, radius, half, dome, sides=24):
    """Disque bombé des deux côtés dans le plan de la lame, texture posée à plat (u vers le tranchant, v en haut)."""
    cut = (0.22, 0.5, 0.76, 0.93)
    face = [(half + dome * math.sqrt(1 - s * s), s * radius, s * radius) for s in cut]
    rings = [(-z, rx, ry) for z, rx, ry in face] + [(-half, radius, radius), (half, radius, radius)] + face[::-1]
    verts = b.lathe(key, rings, sides=sides)
    b.transform(key, verts, Matrix.Translation(center) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    part = b.parts[key]
    for f in part["bm"].faces:
        for loop in f.loops:
            co = loop.vert.co
            loop[part["uv"]].uv = (0.5 - (co.y - center[1]) / radius / 2, 0.5 + (co.z - center[2]) / radius / 2)


def eclipse_axe(b):
    b.part("Head", image=b.texture("Head", eclipse_head, 256, 1024), smooth_angle=15)
    b.part("Handle", image=b.texture("Handle", eclipse_handle, 128, 512), smooth_angle=45)
    b.part("Moon", image=b.texture("Moon", eclipse_moon, 256, 256), smooth_angle=40)
    b.part("Gold", "#E9A93A", bevel=0.012)
    b.part("Glow", "#FFD98A", smooth_angle=40)

    cz = 2.45
    haft(b, "Handle", -1.35, 1.95, 0.115, 0.135, belly=0.15)
    crescent(b, "Head", (0.0, cz), 1.45, 2.36, (-1.74, 0.0), 0.11, -84, 84, n=18)  # grand croissant, tranchant
    crescent(b, "Head", (0.0, cz), 1.08, 1.768, (1.148, 0.0), 0.09, 106, 254, n=12)  # petit croissant, dos
    lens(b, "Moon", (0, 0, cz), 0.56, 0.08, 0.09)
    torus(b, "Glow", (0, 0, cz), 0.6, 0.055, sides=20, seg=4, squash=2.0)  # couronne de l'éclipse
    for k in range(8):  # rayons courts : relient le disque aux croissants
        a = math.pi * 2 * k / 8
        dy, dz = math.cos(a), math.sin(a)
        if abs(dz) > 0.9 and dz < 0:
            continue
        b.spike("Gold", (0, 0.6 * dy, cz + 0.6 * dz), (0, dy, dz), (1, 0, 0), 0.5 if abs(dy) > 0.5 else 0.62, 0.075, 0.0, sides=5, segs=2)
    b.lathe("Gold", [(1.6, 0.16, 0.18), (1.76, 0.2, 0.24), (1.94, 0.15, 0.2)], sides=10)  # douille
    b.lathe("Gold", [(-1.46, 0.14, 0.16), (-1.32, 0.17, 0.19)], sides=10)
    verts = b.lathe("Moon", [(-0.16, 0.04, 0.04), (-0.1, 0.13, 0.13), (0.1, 0.13, 0.13), (0.16, 0.04, 0.04)], sides=10)
    b.transform("Moon", verts, Matrix.Translation((0, 0, -1.6)))
    ball = set(verts)
    for f in b.parts["Moon"]["bm"].faces:  # le pommeau prend la couleur unie d'un coin
        if f.verts[0] in ball:
            for loop in f.loops:
                loop[b.parts["Moon"]["uv"]].uv = (0.03, 0.03)
    b.lathe("Glow", [(-1.63, 0.138, 0.138), (-1.57, 0.138, 0.138)], sides=12)


# ============================================================================================
# Bouquet Final (event du Nouvel An 2027, récompense de quête) : une fusée de feu d'artifice devenue épée. Le ciel de
# minuit brûle dans la lame, une explosion figée part de la garde en traînées de couleur, la mèche est allumée au pommeau.
# ============================================================================================

FIRE = ("Glow", "GlowB", "GlowV", "GlowG")  # or, cyan, violet, menthe : jamais de rouge


def finale_half(t):
    """Demi-largeur : une flamme de fusée, étroite à la garde, pleine au milieu, puis une longue pointe."""
    if t < 0.4:
        return 0.27 + 0.23 * smooth(0.0, 0.4, t)
    return 0.5 * max(0.0, 1 - ((t - 0.4) / 0.6) ** 1.5) ** 0.9


def finale_blade(u, v):
    """Une seule explosion, partie de la garde : ses traînées montent jusqu'à la pointe."""
    long = 5.6
    half = np.vectorize(finale_half)(v[:, :1]) * np.ones_like(u)
    x, y = (u - 0.5) * 2 * half, v * long + 0.35
    out = ramp([(0, "#5B2FC4"), (0.25, "#2B22A0"), (0.6, "#16186C"), (1, "#2C3EC0")], v)
    out = mix(out, "#FFC45A", 0.95 * np.exp(-((np.hypot(x, y) / 1.05) ** 2)))
    rng = np.random.default_rng(2027)
    hues = ("#FFD254", "#5FE0FF", "#C39BFF", "#8DF7C0", "#FFF3CE")
    for k in range(46):
        a = (k - 22.5) / 23 * 0.46 + rng.uniform(-0.012, 0.012)
        reach, hue = rng.uniform(1.6, 5.7), hues[k % 5]
        r, across = np.hypot(x, y), np.abs(x - y * math.tan(a) * (1 - 0.055 * y))
        s = r / reach
        out = mix(out, mix("#FFFFFF", hue, smooth(0.1, 0.5, s)), smooth(0.022, 0.006, across) * smooth(1.0, 0.97, s) * (0.35 + 0.65 * s))
        hy = reach * math.cos(a)
        hx = hy * math.tan(a) * (1 - 0.055 * hy)
        d = np.hypot(x - hx, y - hy)
        out = mix(out, hue, 0.7 * np.exp(-((d / 0.11) ** 2)))
        out = mix(out, "#FFFFFF", smooth(0.05, 0.03, d))
    for cy, radius, hue, count in ((4.72, 0.42, "#FFD254", 14), (3.5, 0.34, "#5FE0FF", 12)):  # deux gerbes ouvertes en haut
        dy = y - 0.35 - cy
        r, k = np.hypot(x, dy), np.arctan2(dy, x) / (2 * math.pi) * count
        across, s = np.abs(k - np.round(k)) / count * 2 * math.pi * r, r / radius
        out = mix(out, "#1A1C78", 0.75 * smooth(1.35, 0.9, s))
        out = mix(out, hue, 0.45 * np.exp(-(s**2) * 1.5))
        out = mix(out, mix("#FFFFFF", hue, smooth(0.2, 0.7, s)), smooth(0.03, 0.012, across) * smooth(1.0, 0.95, s) * smooth(0.1, 0.2, s))
        out = mix(out, "#FFFFFF", smooth(0.045, 0.028, np.hypot(across, r - radius * 1.14)))
        out = mix(out, "#FFFFFF", np.exp(-((s / 0.16) ** 2)))
    side = np.abs(u - 0.5) * 2
    return mix(out, mix("#FFC93A", "#FFF8DC", smooth(0.86, 1.0, side)), smooth(0.83, 0.85, side))


def finale_paper(u, v):
    """Papier d'une fusée : bandes en spirale, bleu nuit et or, un filet clair entre les deux."""
    k = (v * 3.4 + u) % 1.0
    out = where(k < 0.52, "#1B2472", "#F4B12C")
    for edge in (0.0, 0.52, 1.0):
        out = mix(out, "#FFF6DC", smooth(0.05, 0.03, np.abs(k - edge)))
    return out * (0.8 + 0.25 * np.sin(u * 2 * math.pi)[..., None] ** 2)


def trail(b, key, sign, angle, reach, wide, x=0.0, drop=0.5, foot=(0.0, 1.25), star=0.2):
    """Une traînée de l'explosion : elle part de la garde, retombe un peu, et finit en étoile suivie de deux éclats."""
    a = math.radians(angle)
    at = lambda t: (sign * (foot[0] + math.sin(a) * reach * t), foot[1] + math.cos(a) * reach * t - drop * t * t)  # noqa: E731
    vine(b, key, [(*at(t), w * wide) for t, w in ((0.1, 0.25), (0.4, 0.6), (0.75, 1.0), (0.94, 0.3))], wide * 0.8, n=4, x=x)
    facets(b, key, at(1.02), spark(star, star, star, star * 0.3), star * 0.55)
    for t, size in ((1.02 + 0.3 / reach, 0.3), (1.02 + 0.48 / reach, 0.17)):
        facets(b, key, at(t), spark(star * size, star * size, star * size, star * size * 0.5), star * size)


def grand_finale(b):
    b.part("Blade", image=b.texture("Blade", finale_blade, 512, 2048), smooth_angle=12)
    b.part("Handle", image=b.texture("Handle", finale_paper, 256, 512), smooth_angle=40)
    b.part("Gold", image=b.texture("Gold", heaven_gilt, 256, 512), smooth_angle=12)
    b.part("Navy", "#232E8C", smooth_angle=20, bevel=0.012)
    b.part("Cord", "#E9D9B4", smooth_angle=40)
    for key, hue in zip(FIRE, ("#FFC83A", "#38CFFF", "#A06BFF", "#55F0A6")):
        b.part(key, hue, smooth_angle=5)

    z0, z1 = 1.35, 6.95
    rows = []
    for t in (0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.78, 0.85, 0.91, 0.95, 0.98):
        w, th = finale_half(t), 0.15 - 0.05 * t
        th *= min(1, w / 0.22)
        pts, us = [], []
        for x, k in ((0, -1), (0.8, -0.8), (1, 0), (0.8, 0.8), (0, 1), (-0.8, 0.8), (-1, 0), (-0.8, -0.8)):
            pts.append(b._vert("Blade", (x * th, k * w, z0 + t * (z1 - z0))))
            us.append(0.5 + k / 2)
        rows.append((pts, us, t))
    tip = b._vert("Blade", (0, 0, z1))
    for (ra, us, ta), (rb, _, tb) in zip(rows, rows[1:]):
        for k in range(8):
            k2 = (k + 1) % 8
            b._face("Blade", (ra[k], ra[k2], rb[k2], rb[k]), [(us[k], ta), (us[k2], ta), (us[k2], tb), (us[k], tb)])
    last, us, t = rows[-1]
    for k in range(8):
        k2 = (k + 1) % 8
        b._face("Blade", (last[k], last[k2], tip), [(us[k], t), (us[k2], t), (0.5, 1.0)])
    b._face("Blade", list(reversed(rows[0][0])), [(0.5, 0.0)] * 8)

    # L'explosion : ses traînées longent la lame, puis s'ouvrent jusqu'à former la garde
    burst = (
        (6.5, 4.3, 0.09, 0.0, "Glow"), (15, 3.6, 0.1, -0.06, "GlowB"), (24, 3.2, 0.11, 0.06, "GlowV"), (33, 2.6, 0.1, -0.08, "Glow"),
        (42, 2.45, 0.1, 0.06, "GlowG"), (54, 2.0, 0.09, -0.06, "GlowB"), (67, 2.1, 0.11, 0.0, "Glow"), (81, 1.75, 0.09, 0.05, "GlowV"),
        (97, 1.75, 0.1, -0.05, "Glow"), (116, 1.25, 0.08, 0.0, "GlowB"),
    )
    for sign in (1, -1):
        for angle, reach, wide, x, key in burst:
            foot = (0.5, 1.45) if angle < 10 else (0.34, 1.35) if angle < 20 else (0.16, 1.28) if angle < 30 else (0.0, 1.25)
            trail(b, key, sign, angle, reach, wide, x, drop=0.3 if angle < 60 else 0.42, foot=foot, star=0.15 + reach * 0.022)

    # Le mortier d'où tout part : une couronne d'or dentelée, le cœur blanc de l'explosion
    cz = 1.2
    crown = []
    for k in range(24):
        a, r = 2 * math.pi * k / 24, 0.66 if k % 2 == 0 else 0.46
        crown.append((r * math.cos(a), r * math.sin(a)))
    facets(b, "Gold", (0, cz), crown, 0.2, flat=0.62)
    facets(b, "Navy", (0, cz), [(0.36 * math.cos(a), 0.36 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)], 0.27, flat=0.8)
    facets(b, "Glow", (0, cz), spark(0.34, 0.34, 0.34, 0.1), 0.38, flat=0.55)
    b.lathe("Gold", [(0.55, 0.19, 0.2), (0.7, 0.3, 0.31), (0.86, 0.3, 0.31), (0.95, 0.24, 0.25)], sides=12)

    # Poignée de papier roulé, quatre ailerons de fusée au pommeau, et la mèche allumée
    b.lathe("Handle", [(-1.35, 0.155, 0.17), (-0.4, 0.17, 0.185), (0.6, 0.16, 0.175)], sides=14, uv=True)
    b.lathe("Gold", [(-1.8, 0.08, 0.08), (-1.7, 0.2, 0.2), (-1.4, 0.24, 0.24), (-1.28, 0.19, 0.19)], sides=12)
    for sign in (1, -1):
        b.slab("Navy", [(sign * y, z) for y, z in ((0.2, -1.22), (0.52, -1.62), (0.56, -1.95), (0.36, -1.84), (0.2, -1.72))][::sign], 0.06)
        vine(b, "Gold", [(sign * y, z, w) for y, z, w in ((0.17, -1.18, 0.02), (0.38, -1.38, 0.045), (0.55, -1.64, 0.05), (0.59, -2.02, 0.01))], 0.09, n=3)
    path = [(0.0, -1.78), (0.03, -1.98), (0.15, -2.14), (0.33, -2.18), (0.5, -2.1)]
    for (y0, za), (y1, zb) in zip(path, path[1:]):
        size = math.hypot(y1 - y0, zb - za)
        verts = b.lathe("Cord", [(-0.02, 0.045, 0.045), (size + 0.02, 0.045, 0.045)], sides=6)
        b.transform("Cord", verts, Matrix.Translation((0, y0, za)) @ Matrix.Rotation(-math.atan2(y1 - y0, zb - za), 4, "X"))
    for turn in (0, 1):
        first = len(b.parts["Glow"]["bm"].verts)
        facets(b, "Glow", (0, 0), spark(0.27, 0.27, 0.27, 0.06), 0.08)
        b.parts["Glow"]["bm"].verts.ensure_lookup_table()
        b.transform("Glow", b.parts["Glow"]["bm"].verts[first:], Matrix.Translation((0, 0.56, -2.06)) @ Matrix.Rotation(turn * math.pi / 2, 4, "Z") @ Matrix.Rotation(turn * math.pi / 4, 4, "X"))
    # Or uni : facettes claires vers la pointe
    gold = b.parts["Gold"]
    for f in gold["bm"].faces:
        if all((loop[gold["uv"]].uv - kit.Vector((0.5, 0.5))).length < 1e-4 for loop in f.loops):
            f.normal_update()
            shade = 0.5 + 0.3 * f.normal.z + 0.2 * math.sin(3 * math.atan2(f.normal.y, f.normal.x) + 0.6)
            for loop in f.loops:
                loop[gold["uv"]].uv = (min(0.97, max(0.05, shade)), 0.88)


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
    "LumberHatchet": lumber_hatchet,
    "ShadowKunai": shadow_kunai,
    "RidgeKukri": ridge_kukri,
    "NorthAxe": north_axe,
    "LunarSickle": lunar_sickle,
    "IronCleaver": iron_cleaver,
    "ColossusAxe": colossus_axe,
    "VolcanoSplitter": volcano_splitter,
    "WindFangs": wind_fangs,
    "EclipseAxe": eclipse_axe,
    "GrandFinale": grand_finale,
}


def build(ids=None):
    results = []
    for blade_id in ids or list(DESIGNS):
        b = kit.Blade(blade_id, OUT)
        DESIGNS[blade_id](b)
        results.append(b.finish())
    return results
