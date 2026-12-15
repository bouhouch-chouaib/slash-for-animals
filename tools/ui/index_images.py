"""Planches d'images de l'Index (doc 04 §4.3) à partir des rendus de tools/ui/biome_dioramas.py.

  python tools/ui/index_images.py <dossier des rendus> <sortie>

Écrit index_biomes_1.png et index_biomes_2.png (mini-décors, 4 × 3 cases de 256 × 341) et index_trails.png
(traînées de récompense, 5 × 4 cases de 204), dans l'ordre de Config/Zones. Les Id des images envoyées sur Roblox
sont dans Config/Icons (Icons.Sheets).
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

INK = (11, 14, 26, 255)
# Biome : couleur claire puis foncée de la traînée
TRAILS = {
    "Meadow": ("#FFB6E6", "#FF5CC8"), "Savanna": ("#FFE08A", "#F29A2E"), "Jungle": ("#A8F07A", "#2FA84A"),
    "Desert": ("#FFE9A8", "#E8A84A"), "Tundra": ("#E6FAFF", "#6CC6FF"), "Swamp": ("#CDE88A", "#6E9A3C"),
    "Reef": ("#9AF5EE", "#1FB0C8"), "Volcano": ("#FFD23F", "#FF4A1F"), "AncientRuins": ("#F2E6B8", "#B8954E"),
    "SkyPeaks": ("#FFFFFF", "#9CC8F5"), "ShadowRealm": ("#C79BFF", "#5A2BB0"), "Cosmos": ("#B9C6FF", "#4A4FE0"),
    "Castle": ("#9CC8FF", "#2E6FD1"), "FeudalJapan": ("#FFD6EA", "#F07AB0"), "PirateCove": ("#FFE27A", "#D98A1F"),
    "CandyKingdom": ("#FFC2E6", "#FF6BB8"), "DinoValley": ("#FFC48A", "#C8602E"), "NeonCity": ("#7DF7FF", "#FF2EB8"),
    "Inferno": ("#FFB03A", "#E0142C"), "Paradise": ("#FFF6C8", "#FFC23A"),
}


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (1, 3, 5))


def cut(path):
    image = Image.open(path).convert("RGBA")
    return image.crop(image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox())


def outlined(image, width):
    """Contour encre autour de la silhouette, comme les contours de l'UI."""
    pad = width + 2
    canvas = Image.new("RGBA", (image.width + pad * 2, image.height + pad * 2), (0, 0, 0, 0))
    canvas.alpha_composite(image, (pad, pad))
    mask = Image.new("L", canvas.size, 0)
    alpha = canvas.getchannel("A")
    for i in range(32):
        a = i / 32 * math.tau
        mask.paste(255, (round(math.cos(a) * width), round(math.sin(a) * width)), alpha)
    mask.paste(255, (0, 0), alpha)
    ink = Image.new("RGBA", canvas.size, INK)
    ink.putalpha(mask.filter(ImageFilter.GaussianBlur(0.8)))
    ink.alpha_composite(canvas)
    return ink


def fit(image, size):
    scale = min(size[0] / image.width, size[1] / image.height)
    return image.resize((max(1, round(image.width * scale)), max(1, round(image.height * scale))), Image.LANCZOS)


def biome_cell(path, size):
    """Contour épais de 3 px une fois l'image réduite à sa case."""
    over = 3
    image = outlined(fit(cut(path), ((size[0] - 12) * over, (size[1] - 12) * over)), 3 * over)
    image = fit(image, (size[0] - 2, size[1] - 2))
    cell = Image.new("RGBA", size, (0, 0, 0, 0))
    cell.alpha_composite(image, ((size[0] - image.width) // 2, size[1] - image.height - 1))
    return cell


def band(draw, start, bend, end, thick):
    """Bande courbe : pointue en bas à gauche, pleine près de l'objet."""
    left, right = [], []
    steps = 48
    for i in range(steps + 1):
        t = i / steps
        x = (1 - t) ** 2 * start[0] + 2 * (1 - t) * t * bend[0] + t * t * end[0]
        y = (1 - t) ** 2 * start[1] + 2 * (1 - t) * t * bend[1] + t * t * end[1]
        dx = 2 * (1 - t) * (bend[0] - start[0]) + 2 * t * (end[0] - bend[0])
        dy = 2 * (1 - t) * (bend[1] - start[1]) + 2 * t * (end[1] - bend[1])
        n = math.hypot(dx, dy)
        w = thick / 2 * math.sin(min(1, t * 1.25) * math.pi / 2)
        left.append((x - dy / n * w, y + dx / n * w))
        right.append((x + dy / n * w, y - dx / n * w))
    draw.polygon(left + right[::-1], fill=255)


def trail_cell(path, colors, size):
    over = 4
    n = size * over
    light, dark = rgb(colors[0]), rgb(colors[1])
    swoosh = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ramp = Image.new("RGBA", (n, n))
    pixels = ImageDraw.Draw(ramp)
    for y in range(n):
        t = y / n
        pixels.line([(0, y), (n, y)], fill=tuple(round(light[k] + (dark[k] - light[k]) * t) for k in range(3)) + (255,))
    for start, bend, end, thick in (
        ((0.06, 0.95), (0.12, 0.5), (0.62, 0.34), 0.25),
        ((0.3, 0.96), (0.36, 0.7), (0.7, 0.5), 0.15),
        ((0.03, 0.62), (0.12, 0.34), (0.45, 0.2), 0.1),
    ):
        mask = Image.new("L", (n, n), 0)
        band(ImageDraw.Draw(mask), *[(p[0] * n, p[1] * n) for p in (start, bend, end)], thick * n)
        piece = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        piece.paste(ramp, (0, 0), mask)
        swoosh.alpha_composite(piece)
        shine = Image.new("L", (n, n), 0)
        band(ImageDraw.Draw(shine), *[((p[0] - 0.012) * n, (p[1] - 0.03) * n) for p in (start, bend, end)], thick * n * 0.28)
        swoosh.paste(Image.new("RGBA", (n, n), tuple(round(c + (255 - c) * 0.6) for c in light) + (255,)), (0, 0),
                     Image.composite(shine, Image.new("L", (n, n), 0), mask))
    width = 4 * over
    back = outlined(swoosh, width)
    front = outlined(fit(cut(path), (round(n * 0.62), round(n * 0.66))), width)
    cell = Image.new("RGBA", (back.width, back.height), (0, 0, 0, 0))
    cell.alpha_composite(back)
    centre = (round(back.width * 0.66), round(back.height * 0.36))
    cell.alpha_composite(front, (min(back.width - front.width, max(0, centre[0] - front.width // 2)), max(0, centre[1] - front.height // 2)))
    return cell.resize((size, size), Image.LANCZOS)


def sheet(cells, columns, rows, size):
    page = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        page.paste(cell, ((i % columns) * size[0], (i // columns) * size[1]))
    return page


if __name__ == "__main__":
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    order = list(TRAILS)
    cells = [biome_cell(source / f"{name}.png", (256, 341)) for name in order]
    sheet(cells[:12], 4, 3, (256, 341)).save(out / "index_biomes_1.png")
    sheet(cells[12:], 4, 3, (256, 341)).save(out / "index_biomes_2.png")
    trails = [trail_cell(source / f"{name}_item.png", TRAILS[name], 204) for name in order]
    sheet(trails, 5, 4, (204, 204)).save(out / "index_trails.png")
