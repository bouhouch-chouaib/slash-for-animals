"""Planches d'images de l'Index (doc 04 §4.3) à partir des rendus de tools/ui/biome_dioramas.py.

  python tools/ui/index_images.py <dossier des rendus> <sortie>

Écrit index_biomes_1.png et index_biomes_2.png (mini-décors, 4 × 3 cases de 256 × 341), dans l'ordre de
Config/Zones. Les Id des images envoyées sur Roblox sont dans Config/Icons (Icons.Sheets). Les icônes des traînées
viennent de tools/ui/trail_sprites.py.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageFilter

INK = (11, 14, 26, 255)
ORDER = (
    "Meadow", "Savanna", "Jungle", "Desert", "Tundra", "Swamp", "Reef", "Volcano", "AncientRuins", "SkyPeaks",
    "ShadowRealm", "Cosmos", "Castle", "FeudalJapan", "PirateCove", "CandyKingdom", "DinoValley", "NeonCity", "Inferno",
    "Paradise",
)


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


def biome_cell(path, size, line=3):
    """Contour épais de `line` px une fois l'image réduite à sa case."""
    over = 3
    image = outlined(fit(cut(path), ((size[0] - line * 4) * over, (size[1] - line * 4) * over)), line * over)
    image = fit(image, (size[0] - 2, size[1] - 2))
    cell = Image.new("RGBA", size, (0, 0, 0, 0))
    cell.alpha_composite(image, ((size[0] - image.width) // 2, size[1] - image.height - 1))
    return cell


def sheet(cells, columns, rows, size):
    page = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        page.paste(cell, ((i % columns) * size[0], (i // columns) * size[1]))
    return page


if __name__ == "__main__":
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    # Rangée Noël : image à elle (Icons.Images.IndexChristmas), refaite sans toucher aux planches si elle est seule
    if (source / "Christmas.png").exists():
        biome_cell(source / "Christmas.png", (512, 682), 6).save(out / "index_christmas.png")
    if not (source / "Meadow.png").exists():
        sys.exit()
    cells = [biome_cell(source / f"{name}.png", (256, 341)) for name in ORDER]
    sheet(cells[:12], 4, 3, (256, 341)).save(out / "index_biomes_1.png")
    sheet(cells[12:], 4, 3, (256, 341)).save(out / "index_biomes_2.png")
