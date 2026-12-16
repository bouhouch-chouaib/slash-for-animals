"""Ciels des événements météo (doc 03 §3, Config/Weather) : six faces de 1024 px par ciel, dessinées ici.

  python tools/vfx/weather_skies.py <dossier>      écrit Snow_Ft.png … Meteors_Dn.png et deux aperçus

Chaque pixel est une direction : la couleur ne dépend que d'elle, donc aucune couture entre les faces.
Faces vues dans Studio : Ft = -Z (le canyon), Lf = +X, Bk = +Z, Rt = -X. Le haut n'a ni nuage ni dessin orienté :
le sens de la face Up ne se voit pas.
"""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 1024
TAU = math.pi * 2


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (1, 3, 5)], float) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def directions(face):
    u, v = np.meshgrid((np.arange(SIZE) + 0.5) / SIZE * 2 - 1, 1 - (np.arange(SIZE) + 0.5) / SIZE * 2)
    one = np.ones_like(u)
    x, y, z = {
        "Ft": (u, v, -one), "Lf": (one, v, u), "Bk": (-u, v, one), "Rt": (-one, v, -u), "Up": (u, one, v), "Dn": (u, -one, -v),
    }[face]  # fmt: skip
    n = np.sqrt(x * x + y * y + z * z)
    # azimut 0 = vers le canyon, positif vers +X ; hauteur en degrés
    return np.degrees(np.arctan2(x, -z)), np.degrees(np.arcsin(y / n))


def gradient(el, stops):
    out = np.zeros(el.shape + (3,))
    at = [s[0] for s in stops]
    for c in range(3):
        out[..., c] = np.interp(el, at, [rgb(s[1])[c] for s in stops])
    return out


def mix(base, color, alpha):
    return base + (np.asarray(color) - base) * alpha[..., None]


def cloud(base, az, el, spec, rng):
    """Un nuage dessiné : des boules peintes l'une devant l'autre, croissant d'ombre en bas, pied fondu dans l'air."""
    at, foot, wide, tall, top, shade, air = spec
    roll = rng.random((4, 17))  # même tirage sur toutes les faces
    near = np.abs((az - at + 180) % 360 - 180) < wide * 1.35
    near &= (el > foot - 1) & (el < foot + tall * 2.2)
    if not near.any():
        return base
    dx, y = ((az[near] - at + 180) % 360 - 180), el[near]
    out = np.zeros((len(y), 4))
    balls = []
    for i in range(17):
        u = (i + 0.5) / 17 * 2 - 1
        r = tall * (0.36 + 0.26 * roll[0, i]) * (1 - 0.5 * abs(u))
        cy = foot + tall * 0.85 * (1 - u * u) * (0.35 + 0.65 * roll[1, i])
        balls.append((cy, u * wide * 0.85 + (roll[2, i] - 0.5) * wide * 0.2, r))
    for cy, cx, r in sorted(balls, reverse=True):  # les plus basses devant
        inside = 1 - smooth(0.97, 1.0, np.hypot(dx - cx, (y - cy) * 1.1) / r)
        lit = 1 - smooth(0.9, 0.96, np.hypot(dx - cx + 0.2 * r, (y - cy) * 1.1 - 0.3 * r) / r)
        color = rgb(shade) + (rgb(top) - rgb(shade)) * lit[:, None]
        out[:, :3] += (color - out[:, :3]) * inside[:, None]
        out[:, 3] = np.maximum(out[:, 3], inside)
    fade = smooth(foot, foot + tall * 0.8, y)[:, None]
    color = rgb(air) + (out[:, :3] - rgb(air)) * fade
    alpha = out[:, 3] * smooth(foot - 0.2, foot + tall * 0.25, y)
    base[near] += (color - base[near]) * alpha[:, None]
    return base


def stars(base, az, el, count, rng, low=6):
    # Étoiles : petits losanges nets, plus rares vers l'horizon
    y = rng.random(count) * (1 - math.sin(math.radians(low))) + math.sin(math.radians(low))
    sa, se = rng.random(count) * 360 - 180, np.degrees(np.arcsin(y))
    size, hue = rng.random(count), rng.random(count)
    ra, re = np.radians(az), np.radians(el)
    dirs = np.stack([np.cos(re) * np.sin(ra), np.sin(re), -np.cos(re) * np.cos(ra)], -1)
    for a, e, s, h in zip(np.radians(sa), np.radians(se), size, hue):
        c = np.array([math.cos(e) * math.sin(a), math.sin(e), -math.cos(e) * math.cos(a)])
        dot = dirs @ c
        r = 0.0016 + 0.0034 * s**5
        mask = dot > math.cos(r * 7)
        if not mask.any():
            continue
        right = np.array([math.cos(a), 0, math.sin(a)])
        up = np.cross(c, right)
        p, q = np.abs(dirs[mask] @ right), np.abs(dirs[mask] @ up)
        glow = np.clip(1.25 - (np.sqrt(p) + np.sqrt(q)) / math.sqrt(r * 5), 0, 1) * 1.6 + (1 - smooth(r * 0.6, r, np.hypot(p, q)))
        tint = rgb("#FFE9C9") if h < 0.3 else rgb("#CFE4FF") if h < 0.7 else rgb("#FFFFFF")
        strength = np.clip(glow, 0, 1) * (0.45 + 0.55 * s)
        base[mask] = base[mask] + (tint - base[mask]) * strength[:, None]
    return base


def streak(base, az, el, head, angle, length, width, core, tail):
    """Une météore peinte : tête ronde, traîne qui s'effile. `angle` : vers où part la traîne (degrés, 0 = droite)."""
    dx, dy = ((az - head[0] + 180) % 360 - 180) * np.cos(np.radians(el)), el - head[1]
    t = math.radians(angle)
    along, side = dx * math.cos(t) + dy * math.sin(t), np.abs(-dx * math.sin(t) + dy * math.cos(t))
    u = np.clip(along / length, 0, 1)
    ok = (along > -width * 1.2) & (along < length) & (el > 0)
    for k, color, gain in ((2.6, tail, 0.35), (1.5, tail, 0.75), (0.72, core, 1.0)):
        half = width * k * np.where(along < 0, np.sqrt(np.clip(1 - (along / (width * k)) ** 2, 0, 1)), (1 - u) ** 1.25)
        edge = 1 - smooth(0.72, 1.0, side / np.maximum(half, 1e-6))
        base = mix(base, rgb(color), np.where(ok, edge * gain * (1 - u) ** 0.6, 0))
    return base


def noise(az, el, seed, scale):
    # Bruit sans couture : somme d'ondes sur la sphère
    r = np.random.default_rng(seed)
    ra, re = np.radians(az), np.radians(el)
    p = np.stack([np.cos(re) * np.sin(ra), np.sin(re), -np.cos(re) * np.cos(ra)], -1)
    out = np.zeros(az.shape)
    for octave in range(4):
        for _ in range(7):
            k = r.normal(size=3)
            k *= scale * 2**octave / np.linalg.norm(k)
            out += np.sin(p @ k + r.random() * TAU) / 2**octave
    return out / 7


def snow(face):
    az, el = directions(face)
    # Ciel de neige : blanc laiteux à l'horizon, bleu froid au-dessus ; grands bancs de nuages gris-bleu
    c = gradient(el, [(-90, "#DCEAF8"), (-2, "#E9F3FC"), (4, "#D3E4F5"), (16, "#A9C6E6"), (38, "#7FA4D0"), (90, "#5F86BA")])
    veil = smooth(0.15, 0.95, noise(az, el, 5, 2.2)) * smooth(4, 20, el)
    c = mix(c, rgb("#B9CFE8"), veil * 0.55)
    rng = np.random.default_rng(11)
    for ring, (foot, tall, wide, top, shade) in enumerate([(20, 15, 27, "#B4CAE4", "#8CABD0"), (9, 15, 25, "#DCEAF7", "#A6C1DF"), (-2, 14, 23, "#FFFFFF", "#C2D7ED")]):
        count = (9, 10, 13)[ring]
        for i in range(count):
            r = rng.random(3)
            at = (i + (r[0] - 0.5) * 0.7) * 360 / count + ring * 17
            c = cloud(c, az, el, (at, foot + r[1] * 4, wide * (0.75 + 0.5 * r[2]), tall * (0.75 + 0.5 * r[1]), top, shade, "#DCE9F6"), rng)
    return c


def meteors(face):
    az, el = directions(face)
    # Nuit de braise : horizon en feu, magenta puis violet profond, étoiles et fleuve de poussière
    c = gradient(el, [(-90, "#1B0B2E"), (-12, "#5A1B45"), (-1, "#FF8A3C"), (4, "#F2583E"), (11, "#B83560"), (22, "#64246E"), (40, "#2F1555"), (90, "#140A33")])
    dust = smooth(0.1, 1.0, noise(az, el, 21, 2.4) + 0.5 * noise(az, el, 22, 7)) * smooth(10, 30, el)
    c = mix(c, rgb("#8A3A9E"), dust * 0.45)
    c = mix(c, rgb("#E8648A"), smooth(0.7, 1.35, noise(az, el, 21, 2.4) + 0.5 * noise(az, el, 22, 7)) * smooth(14, 34, el) * 0.35)
    c = stars(c, az, el, 620, np.random.default_rng(3), 8)
    # La grande comète au-dessus du canyon, et quelques traînées plus loin
    c = streak(c, az, el, (-13, 19), 38, 46, 2.5, "#FFF3D6", "#FF9A3C")
    far = np.random.default_rng(8)
    for i in range(11):
        r = far.random(4)
        at = 28 + i * 30 + r[0] * 18
        c = streak(c, az, el, (at, 12 + r[1] * 24), 38, 7 + r[2] * 10, 0.3 + r[3] * 0.4, "#FFF0D0", "#FF8A4C")
    rng = np.random.default_rng(19)
    for ring, (foot, tall, wide, top, shade) in enumerate([(4, 10, 23, "#B8446A", "#5A1F55"), (-3, 10, 21, "#FF9350", "#96304F")]):
        count = (8, 12)[ring]
        for i in range(count):
            r = rng.random(3)
            at = (i + (r[0] - 0.5) * 0.7) * 360 / count + ring * 13
            c = cloud(c, az, el, (at, foot + r[1] * 3, wide * (0.75 + 0.5 * r[2]), tall * (0.7 + 0.5 * r[1]), top, shade, "#E0553F"), rng)
    return c


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, paint in (("Snow", snow), ("Meteors", meteors)):
        strip = []
        for face in ("Ft", "Lf", "Bk", "Rt", "Up", "Dn"):
            image = Image.fromarray((np.clip(paint(face), 0, 1) * 255 + 0.5).astype(np.uint8))
            image.save(out / f"{name}_{face}.png")
            if face not in ("Up", "Dn"):
                strip.append(image.resize((480, 480)))
        sheet = Image.new("RGB", (1920, 480))
        for i, image in enumerate(strip):
            sheet.paste(image, (i * 480, 0))
        sheet.save(out / f"preview_{name}.png")
