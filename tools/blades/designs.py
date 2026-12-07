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


DESIGNS = {
    "PocketKnife": pocket_knife,
    "HunterKnife": hunter_knife,
    "BushMachete": bush_machete,
    "DojoBokken": dojo_bokken,
    "SilverWakizashi": silver_wakizashi,
    "EmberFang": ember_fang,
}


def build(ids=None):
    results = []
    for blade_id in ids or list(DESIGNS):
        b = kit.Blade(blade_id, OUT)
        DESIGNS[blade_id](b)
        results.append(b.finish())
    return results
