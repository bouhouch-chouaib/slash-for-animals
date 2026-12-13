"""Dessins des images d'impact (Config/Impacts, doc 07 §C1) : encres de manga, en blanc sur transparent.

    python tools/vfx/impact_textures.py <dossier de sortie> [nom…]

Pillow et numpy seulement. Tout est blanc : le jeu donne la couleur (ImageColor3), et superpose le même
dessin en deux ou trois tailles pour obtenir un cerne. Le point d'impact est au centre de l'image.
  - burst : éclat de manga, pointes inégales        - focus : traits de concentration, du bord vers le centre
  - splash : éclaboussure d'encre et gouttes         - stroke : grand coup de pinceau sec, couché
  - crescent : croissant au pinceau                  - cracks : verre brisé, fissures fines
  - shards : éclats triangulaires qui s'envolent     - flames : couronne de flammes découpées
  - bolts : éclairs ramifiés                         - dots : trame de points, plus gros vers le bord
  - vortex : tourbillon au pinceau                   - petals : pétales qui s'envolent
  - scratch : hachures nerveuses en travers
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, SS = 1024, 3
S = N * SS
C = S / 2


def canvas():
    image = Image.new("L", (S, S), 0)
    return image, ImageDraw.Draw(image)


def save(folder, name, image, soft=0.0):
    if soft:
        image = image.filter(ImageFilter.GaussianBlur(soft * SS))
    alpha = image.resize((N, N), Image.LANCZOS)
    out = Image.new("RGBA", (N, N), (255, 255, 255, 0))
    out.putalpha(alpha)
    out.save(Path(folder) / f"impact_{name}.png", optimize=True)


def polar(angle, radius, cx=C, cy=C):
    return cx + math.cos(angle) * radius, cy + math.sin(angle) * radius


def bend(a, b, push, count=14):
    """Courbe de a à b, bombée de `push` vers le centre de l'image."""
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    mx, my = mx + (C - mx) * push, my + (C - my) * push
    points = []
    for k in range(count):
        t = k / count
        points.append(
            (
                (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * mx + t * t * b[0],
                (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * my + t * t * b[1],
            )
        )
    return points


def star(rng, spikes, inner, outer, long_every=3):
    """Contour d'un éclat : pointes inégales, creux arrondis."""
    angles, a = [], rng.random() * math.tau
    for k in range(spikes):
        a += math.tau / spikes * rng.uniform(0.6, 1.4)
        angles.append(a)
    scale = math.tau / (a - angles[0] + math.tau / spikes)
    angles = [angles[0] + (x - angles[0]) * scale for x in angles]
    tips = []
    for k, angle in enumerate(angles):
        far = rng.uniform(0.82, 1.0) if k % long_every == 0 else rng.uniform(0.5, 0.78)
        tips.append(polar(angle + rng.uniform(-0.05, 0.05), C * (inner + (outer - inner) * far)))
    points = []
    for k in range(spikes):
        low = (angles[k] + (angles[k + 1] if k + 1 < spikes else angles[0] + math.tau)) / 2
        dip = polar(low, C * inner * rng.uniform(0.8, 1.15))
        points += bend(tips[k], dip, 0.12)
        points += bend(dip, tips[(k + 1) % spikes], 0.12)
    return points


def brush(draw, rng, path, width, bristles=70, dry=0.5, fill=255, steps=150):
    """Coup de pinceau : des poils côte à côte, qui partent et s'arrêtent chacun à leur moment."""
    for _ in range(bristles):
        u = rng.uniform(-1, 1)
        edge = abs(u)
        start = rng.random() ** 2 * 0.05 + edge * 0.02
        end = 1 - rng.random() ** 1.6 * dry * (0.5 + edge * 0.8)
        gaps = [(rng.uniform(0.35, 1), rng.uniform(0.01, 0.07)) for _ in range(int(dry * 5 * rng.random()))]
        wobble, phase = rng.uniform(0.01, 0.05), rng.random() * 6
        thick = rng.uniform(1.4, 3.6) / bristles
        last = None
        for k in range(steps + 1):
            t = k / steps
            hidden = t < start or t > end or any(g <= t <= g + w for g, w in gaps)
            if hidden:
                last = None
                continue
            x, y = path(t)
            x2, y2 = path(min(t + 0.004, 1.004))
            length = math.hypot(x2 - x, y2 - y) or 1
            nx, ny = -(y2 - y) / length, (x2 - x) / length
            w = width(t)
            off = (u + math.sin(t * 9 + phase) * wobble) * w
            now = (x + nx * off, y + ny * off)
            if last:
                pen = max(2, int(w * thick * 2))
                draw.line([last, now], fill=fill, width=pen)
                draw.ellipse([now[0] - pen / 2, now[1] - pen / 2, now[0] + pen / 2, now[1] + pen / 2], fill=fill)
            last = now


def drop(draw, x, y, radius, angle, stretch):
    """Goutte étirée vers l'extérieur : ronde devant, en pointe derrière."""
    points = []
    for k in range(40):
        a = k / 40 * math.tau
        px, py = math.cos(a) * radius, math.sin(a) * radius
        if px < 0:
            px, py = px * stretch, py * (1 - (abs(px) / radius) ** 1.5 * 0.96)
        points.append((x + px * math.cos(angle) - py * math.sin(angle), y + px * math.sin(angle) + py * math.cos(angle)))
    draw.polygon(points, fill=255)


def burst(folder):
    rng = random.Random(12)
    image, draw = canvas()
    draw.polygon(star(rng, 23, 0.4, 1.0), fill=255)
    # Éclats détachés au bout des pointes
    for _ in range(26):
        a, r = rng.random() * math.tau, rng.uniform(0.72, 0.98) * C
        long, wide = rng.uniform(0.03, 0.1) * C, rng.uniform(0.006, 0.016) * C
        tip, tail = polar(a, r + long), polar(a, r - long * 0.5)
        side = (-math.sin(a) * wide, math.cos(a) * wide)
        mid = polar(a, r)
        draw.polygon([tip, (mid[0] + side[0], mid[1] + side[1]), tail, (mid[0] - side[0], mid[1] - side[1])], fill=255)
    save(folder, "burst", image)


def focus(folder):
    rng = random.Random(4)
    image, draw = canvas()
    a = 0.0
    while a < math.tau:
        cluster = rng.randint(2, 7)
        depth = rng.uniform(0.34, 0.62)
        for _ in range(cluster):
            wide = rng.choice([0.004, 0.006, 0.01, 0.018, 0.03]) * rng.uniform(0.7, 1.3)
            inner = C * (depth + rng.uniform(-0.05, 0.16))
            mid = C * rng.uniform(0.9, 1.05)
            left, right = polar(a - wide * 0.8, mid), polar(a + wide * 0.8, mid)
            draw.polygon([polar(a, inner), left, polar(a - wide, S), polar(a + wide, S), right], fill=255)
            a += wide * 2 + rng.uniform(0.004, 0.018)
        a += rng.uniform(0.01, 0.07)
    save(folder, "focus", image)


def splash(folder):
    rng = random.Random(31)
    image, draw = canvas()
    count = 58
    angles = sorted(rng.random() * math.tau for _ in range(count))
    # Corps : un anneau de filaments fondus à la base
    body = Image.new("L", (S, S), 0)
    ink = ImageDraw.Draw(body)
    ink.ellipse([C * 0.66, C * 0.66, C * 1.34, C * 1.34], fill=255)
    for a in angles:
        reach = C * (0.36 + 0.5 * rng.random() ** 1.5)
        base = rng.uniform(0.05, 0.12) * C
        swing = rng.uniform(-0.12, 0.12)
        for k in range(70):
            t = k / 69
            x, y = polar(a + swing * t, C * 0.24 + (reach - C * 0.24) * t)
            r = base * (1 - t) ** 1.5 + C * 0.006
            ink.ellipse([x - r, y - r, x + r, y + r], fill=255)
        x, y = polar(a + swing, reach)
        drop(ink, x, y, rng.uniform(0.01, 0.026) * C, a + swing, 2.6)
    # Flou puis seuil : les filaments se rejoignent comme un liquide
    blob = np.asarray(body.filter(ImageFilter.GaussianBlur(C * 0.012)), float)
    image = Image.fromarray((np.clip((blob - 118) / 18, 0, 1) * 255).astype(np.uint8))
    draw = ImageDraw.Draw(image)
    for _ in range(120):
        a = rng.choice(angles) + rng.gauss(0, 0.06)
        r = C * (0.55 + 0.43 * rng.random() ** 0.8)
        x, y = polar(a, r)
        drop(draw, x, y, C * 0.004 + C * 0.022 * rng.random() ** 3, a, rng.uniform(1.2, 4))
    save(folder, "splash", image)


def stroke(folder):
    rng = random.Random(8)
    image, draw = canvas()

    def path(t):
        return S * (0.02 + 0.96 * t), C + math.sin(t * 2.6 + 0.3) * S * 0.035 - S * 0.02

    brush(draw, rng, path, lambda t: S * (0.085 + 0.05 * math.sin(min(t * 1.5, 1) * math.pi / 2)) * (1 - 0.25 * t), 230, 0.62, steps=260)
    for _ in range(46):
        x, y = S * rng.uniform(0.15, 0.99), C + S * rng.gauss(0, 0.13)
        drop(draw, x, y, S * (0.0015 + 0.007 * rng.random() ** 3), rng.uniform(-0.3, 0.3), rng.uniform(1.5, 5))
    save(folder, "stroke", image)


def crescent(folder):
    rng = random.Random(21)
    image, draw = canvas()

    def arc(radius, turn, lift):
        def path(t):
            a = math.radians(200 + turn * t)
            return C + math.cos(a) * S * radius, C + lift * S + math.sin(a) * S * radius

        return path

    brush(draw, rng, arc(0.42, 150, 0.1), lambda t: S * 0.085 * math.sin(math.pi * min(t * 0.97 + 0.015, 1)) ** 0.75 + 4, 210, 0.3, steps=260)
    brush(draw, rng, arc(0.31, 118, 0.11), lambda t: S * 0.018 * math.sin(math.pi * t) + 2, 34, 0.5, steps=200)
    brush(draw, rng, arc(0.475, 96, 0.08), lambda t: S * 0.01 * math.sin(math.pi * t) + 2, 20, 0.6, steps=200)
    save(folder, "crescent", image)


def cracks(folder):
    rng = random.Random(17)
    image, draw = canvas()
    rays, count = [], 15
    for k in range(count):
        a = (k + rng.uniform(-0.3, 0.3)) / count * math.tau
        points, r = [(C, C)], 0.0
        while r < C * 1.5:
            r += C * rng.uniform(0.06, 0.16)
            a += rng.gauss(0, 0.045)
            points.append(polar(a, r))
        rays.append(points)
        for i in range(len(points) - 1):
            fade = max(0.16, 1 - i / len(points))
            thick = S * 0.011 * fade * rng.uniform(0.6, 1.2)
            draw.line([points[i], points[i + 1]], fill=255, width=max(3, int(thick)), joint="curve")
            if rng.random() < 0.4 and i > 1:
                b = math.atan2(points[i][1] - C, points[i][0] - C) + rng.choice([-1, 1]) * rng.uniform(0.4, 0.8)
                far = C * rng.uniform(0.08, 0.3)
                tip = (points[i][0] + math.cos(b) * far, points[i][1] + math.sin(b) * far)
                w = S * 0.003 * rng.uniform(0.6, 1.4)
                side = (-math.sin(b) * w, math.cos(b) * w)
                draw.polygon([(points[i][0] + side[0], points[i][1] + side[1]), tip, (points[i][0] - side[0], points[i][1] - side[1])], fill=255)
    # Toile : segments droits d'un rayon à l'autre, et quelques morceaux pleins
    for ring in (2, 3, 5, 7, 9):
        for k in range(count):
            one, two = rays[k], rays[(k + 1) % count]
            if rng.random() < 0.74 and ring < min(len(one), len(two)) - 1:
                a, b = one[ring], two[ring + rng.choice([0, 0, 1, -1])]
                draw.line([a, b], fill=255, width=max(2, int(S * rng.uniform(0.0016, 0.0042))))
                if rng.random() < 0.3:
                    c = one[ring + 1]
                    g = ((a[0] + b[0] + c[0]) / 3, (a[1] + b[1] + c[1]) / 3)
                    draw.polygon([(p[0] + (g[0] - p[0]) * 0.16, p[1] + (g[1] - p[1]) * 0.16) for p in (a, b, c)], fill=255)
    draw.polygon(star(rng, 13, 0.05, 0.19), fill=255)
    save(folder, "cracks", image)


def shards(folder):
    rng = random.Random(9)
    image, draw = canvas()
    for index in range(150):
        a, far = (index * 0.618 + rng.uniform(-0.02, 0.02)) * math.tau, rng.uniform(0.2, 1.3)
        size = C * (0.018 + 0.16 * (far / 1.25) ** 1.7) * rng.uniform(0.45, 1.15)
        x, y = polar(a, C * far)
        turn = a + rng.gauss(0, 0.5)
        kind = rng.choice([3, 3, 4])
        points = []
        for k in range(kind):
            b = turn + k / kind * math.tau + rng.uniform(-0.35, 0.35)
            r = size * (1.5 if k == 0 else rng.uniform(0.35, 0.75))
            points.append((x + math.cos(b) * r, y + math.sin(b) * r))
        draw.polygon(points, fill=255)
    save(folder, "shards", image)


def tongue(rng, angle, root, reach, wide, curl):
    """Langue de flamme : un côté bombé, un côté creux, la pointe qui se rabat."""
    left, right = [], []
    for k in range(34):
        t = k / 33
        r = root + (reach - root) * t
        a = angle + curl * t**2 + 0.05 * math.sin(t * 7 + angle * 5)
        w = wide * (1 - t) ** 0.85 * (0.75 + 0.45 * math.sin(t * math.pi * 0.9)) * C / max(r, 1)
        left.append(polar(a - w, r))
        right.append(polar(a + w * 0.8, r))
    return left + right[::-1]


def flames(folder):
    rng = random.Random(40)
    image, draw = canvas()
    count = 22
    for ring, (root, low, high, wide) in enumerate([(0.26, 0.62, 1.0, 0.1), (0.22, 0.42, 0.66, 0.075)]):
        for k in range(count):
            a = (k + ring * 0.5 + rng.uniform(-0.25, 0.25)) / count * math.tau
            reach = C * rng.uniform(low, high)
            curl = rng.uniform(0.12, 0.42)
            draw.polygon(tongue(rng, a, C * root, reach, wide * rng.uniform(0.75, 1.25), curl), fill=255)
            if ring == 0:  # entaille d'encre dans la flamme
                draw.polygon(tongue(rng, a + 0.02, C * 0.46, C * 0.46 + (reach - C * 0.46) * 0.62, wide * 0.3, curl * 0.6), fill=0)
    for _ in range(44):
        a, r = rng.random() * math.tau, C * rng.uniform(0.7, 1.0)
        x, y = polar(a, r)
        drop(draw, x, y, C * rng.uniform(0.004, 0.015), a + 0.5, 3)
    draw.ellipse([C * 0.66, C * 0.66, C * 1.34, C * 1.34], fill=255)
    save(folder, "flames", image)


def bolts(folder):
    rng = random.Random(77)
    image, draw = canvas()

    def bolt(x, y, angle, reach, thick, depth):
        points, gone = [(x, y)], 0.0
        side = rng.choice([-1, 1])
        while gone < reach:
            step = reach * rng.uniform(0.07, 0.16)
            a = angle + side * rng.uniform(0.35, 0.85)
            side = -side
            x, y = x + math.cos(a) * step, y + math.sin(a) * step
            gone += step * 0.78
            points.append((x, y))
            if depth and rng.random() < 0.45:
                bolt(x, y, angle + side * rng.uniform(0.4, 0.8), reach * rng.uniform(0.18, 0.4), thick * 0.45, depth - 1)
        left, right = [], []
        for k, p in enumerate(points):
            q = points[min(k + 1, len(points) - 1)] if k + 1 < len(points) else p
            o = points[k - 1] if k else p
            d = math.atan2(q[1] - o[1], q[0] - o[0]) + math.pi / 2
            w = thick * (1 - k / (len(points) - 1)) ** 0.8 * rng.uniform(0.6, 1.3)
            left.append((p[0] + math.cos(d) * w, p[1] + math.sin(d) * w))
            right.append((p[0] - math.cos(d) * w, p[1] - math.sin(d) * w))
        draw.polygon(left + right[::-1], fill=255)

    for k in range(9):
        a = (k + rng.uniform(-0.28, 0.28)) / 9 * math.tau
        bolt(*polar(a, C * 0.1), a, C * rng.uniform(0.85, 1.3), S * rng.uniform(0.012, 0.024), 2)
    draw.polygon(star(rng, 15, 0.1, 0.3), fill=255)
    save(folder, "bolts", image)


def dots(folder):
    image, draw = canvas()
    pitch = S / 34
    for i in range(-40, 41):
        for j in range(-40, 41):
            x, y = C + (i + j) * pitch / 2, C + (i - j) * pitch / 2
            far = math.hypot(x - C, y - C) / C
            r = pitch * 0.5 * min(max((far - 0.2) / 0.95, 0), 1) ** 0.75
            if r > 3:
                draw.ellipse([x - r, y - r, x + r, y + r], fill=255)
    save(folder, "dots", image)


def vortex(folder):
    rng = random.Random(55)
    image, draw = canvas()
    for k in range(9):
        base = k / 9 * math.tau + rng.uniform(-0.15, 0.15)
        turns = rng.uniform(0.42, 0.62) * math.tau
        near, far = rng.uniform(0.1, 0.16), rng.uniform(0.9, 1.25)

        def path(t, base=base, turns=turns, near=near, far=far):
            return polar(base + turns * t, C * near * (far / near) ** t)

        size = S * rng.uniform(0.022, 0.05)
        brush(draw, rng, path, lambda t, size=size: size * (0.12 + t**0.9) * (1 - max(t - 0.8, 0) * 2), 60, 0.42, steps=200)
    save(folder, "vortex", image)


def petals(folder):
    rng = random.Random(3)
    image, draw = canvas()
    for _ in range(96):
        a, far = rng.random() * math.tau, 0.2 + 1.0 * rng.random() ** 0.75
        size = C * (0.025 + 0.085 * (far / 1.2) ** 1.4) * rng.uniform(0.7, 1.25)
        x, y = polar(a + far * 0.5, C * far)
        turn, flat = a + far * 0.5 + rng.gauss(0.5, 0.5), rng.uniform(0.35, 0.95)
        points = []
        for k in range(48):  # pétale de cerisier : pointe à la base, encoche au bout
            t = k / 48 * math.tau
            r = 1 - 0.28 * math.exp(-((math.remainder(t, math.tau)) / 0.22) ** 2)
            px = math.cos(t) * r * 1.25
            py = math.sin(t) * 0.72 * flat * (0.62 + 0.38 * math.cos(t * 0.5) ** 2 + 0.12 * math.cos(t))
            points.append((x + size * (px * math.cos(turn) - py * math.sin(turn)), y + size * (px * math.sin(turn) + py * math.cos(turn))))
        draw.polygon(points, fill=255)
        if size > C * 0.05:
            b = (x - size * 1.0 * math.cos(turn), y - size * 1.0 * math.sin(turn))
            e = (x + size * 0.3 * math.cos(turn), y + size * 0.3 * math.sin(turn))
            draw.line([b, e], fill=0, width=int(S * 0.0016))
    save(folder, "petals", image)


def scratch(folder):
    rng = random.Random(66)
    image, draw = canvas()
    for _ in range(26):
        x, y = C + S * rng.gauss(0, 0.2), C + S * rng.gauss(0, 0.24)
        tilt, long = math.radians(-32 + rng.gauss(0, 5)), S * rng.uniform(0.25, 0.75)
        sag = S * rng.uniform(-0.02, 0.02)

        def path(t, x=x, y=y, tilt=tilt, long=long, sag=sag):
            u = (t - 0.5) * long
            v = math.sin(t * math.pi) * sag
            return x + u * math.cos(tilt) - v * math.sin(tilt), y + u * math.sin(tilt) + v * math.cos(tilt)

        size = S * rng.choice([0.003, 0.005, 0.008, 0.014])
        brush(draw, rng, path, lambda t, size=size: size * math.sin(math.pi * min(t + 0.04, 1)) ** 0.6 + 1.5, 14, 0.5, steps=90)
    save(folder, "scratch", image)


ALL = [burst, focus, splash, stroke, crescent, cracks, shards, flames, bolts, dots, vortex, petals, scratch]

if __name__ == "__main__":
    out = sys.argv[1]
    Path(out).mkdir(parents=True, exist_ok=True)
    for make in ALL:
        if len(sys.argv) < 3 or make.__name__ in sys.argv[2:]:
            make(out)
            print(make.__name__)
