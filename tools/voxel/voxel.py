"""Pipeline voxel des animaux (doc 03 §4) — partie pure, sans Blender.

Un animal est décrit pièce par pièce (Body, Head, LegFL…) en voxels de 0,25 stud. Ce module :
  - remplit les pièces (boîtes, couches dessinées, miroir gauche/droite, yeux) ;
  - supprime les faces internes et fusionne les faces voisines de même couleur (peu de triangles) ;
  - place chaque couleur dans une case de la texture-palette 32×32 partagée (`palette.json`) ;
  - calcule les mesures vérifiées par `check.py` (hauteur, part de la tête, triangles, couleurs).

Repère d'une description : x = droite de l'animal, y = avant (le museau), z = haut ; pieds à z = 0.
Les boîtes sont semi-ouvertes : box((x0, y0, z0), (x1, y1, z1)) remplit x0 ≤ x < x1, etc.
"""

from __future__ import annotations

import json
import os

UNIT = 0.25  # studs par voxel
PALETTE_SIZE = 32  # cases par côté
HERE = os.path.dirname(os.path.abspath(__file__))
PALETTE_FILE = os.path.join(HERE, "palette.json")

INK = "#0B0E1A!"  # yeux ; le « ! » marque une case que les mutations ne recolorent pas
SHINE = "#FFFFFF!"  # reflet de l'œil

PIECES = ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR", "Tail", "WingL", "WingR", "Glow")


class Piece:
    """Une pièce rigide du modèle. `pivot` : son articulation, en voxels."""

    def __init__(self, animal, name, pivot, parent, neon=None):
        self.animal = animal
        self.name = name
        self.pivot = tuple(pivot)
        self.parent = parent
        self.neon = neon  # couleur d'une pièce lumineuse (matériau Neon, sans texture)
        self.voxels = {}

    def _color(self, color):
        return self.animal.colors.get(color, color)

    def box(self, lo, hi, color, mirror=False):
        hexa = self._color(color)
        for x in range(lo[0], hi[0]):
            for y in range(lo[1], hi[1]):
                for z in range(lo[2], hi[2]):
                    self.voxels[(x, y, z)] = hexa
        if mirror:
            self.box((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]), color)
        return self

    def rounded(self, lo, hi, color, mirror=False):
        """Boîte aux arêtes adoucies : les voxels des 12 arêtes sont retirés."""
        hexa = self._color(color)
        for x in range(lo[0], hi[0]):
            for y in range(lo[1], hi[1]):
                for z in range(lo[2], hi[2]):
                    point = (x, y, z)
                    edges = sum(1 for i in range(3) if point[i] == lo[i] or point[i] == hi[i] - 1)
                    if edges < 2:
                        self.voxels[point] = hexa
        if mirror:
            self.rounded((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]), color)
        return self

    def ball(self, lo, hi, color, flat="", mirror=False):
        """Ellipsoïde inscrit dans la boîte. Les axes cités dans `flat` ("x", "y", "z") restent
        droits : flat="y" donne un disque debout, face à l'avant."""
        hexa = self._color(color)
        center = [(lo[i] + hi[i]) / 2 for i in range(3)]
        radius = [(hi[i] - lo[i]) / 2 for i in range(3)]
        curved = [i for i in range(3) if "xyz"[i] not in flat]
        for x in range(lo[0], hi[0]):
            for y in range(lo[1], hi[1]):
                for z in range(lo[2], hi[2]):
                    point = (x, y, z)
                    if sum(((point[i] + 0.5 - center[i]) / radius[i]) ** 2 for i in curved) <= 1:
                        self.voxels[point] = hexa
        if mirror:
            self.ball((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]), color, flat)
        return self

    def paint(self, lo, hi, color, mirror=False):
        """Recolore les voxels déjà posés dans la boîte."""
        hexa = self._color(color)
        for x in range(lo[0], hi[0]):
            for y in range(lo[1], hi[1]):
                for z in range(lo[2], hi[2]):
                    if (x, y, z) in self.voxels:
                        self.voxels[(x, y, z)] = hexa
        if mirror:
            self.paint((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]), color)
        return self

    def carve(self, lo, hi, mirror=False):
        for x in range(lo[0], hi[0]):
            for y in range(lo[1], hi[1]):
                for z in range(lo[2], hi[2]):
                    self.voxels.pop((x, y, z), None)
        if mirror:
            self.carve((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]))
        return self

    def layers(self, origin, rows_by_layer, legend):
        """Couches dessinées, du bas vers le haut. Chaque couche est une liste de lignes (de l'avant
        vers l'arrière), chaque caractère un voxel de gauche à droite ; « . » = vide."""
        ox, oy, oz = origin
        for dz, rows in enumerate(rows_by_layer):
            for dy, row in enumerate(rows):
                for dx, char in enumerate(row):
                    if char != ".":
                        self.voxels[(ox + dx, oy - dy, oz + dz)] = self._color(legend[char])
        return self

    def eyes(self, x0, y, z0):
        """Deux yeux de 2×2 voxels sur la couche y (face avant), symétriques, reflet blanc en haut à
        gauche de chacun pour qui regarde l'animal de face."""
        for x in (x0, x0 + 1, -x0 - 2, -x0 - 1):
            for z in (z0, z0 + 1):
                self.voxels[(x, y, z)] = INK
        self.voxels[(x0 + 1, y, z0 + 1)] = SHINE
        self.voxels[(-x0 - 1, y, z0 + 1)] = SHINE
        return self

    def bounds(self):
        xs, ys, zs = zip(*self.voxels)
        return (min(xs), min(ys), min(zs)), (max(xs) + 1, max(ys) + 1, max(zs) + 1)


class Animal:
    def __init__(self, animal_id, colors, gabarit):
        self.id = animal_id
        self.colors = {name: hexa.upper() for name, hexa in colors.items()}
        self.gabarit = gabarit  # "petit", "moyen", "grand", "geant"
        self.pieces = {}
        self.egg = []  # 2 ou 3 couleurs de l'œuf, par nom

    def piece(self, name, pivot, parent="Body", neon=None):
        assert name in PIECES, name
        piece = Piece(self, name, pivot, None if name == "Body" else parent, neon)
        if neon:
            piece.neon = self.colors.get(neon, neon)
        self.pieces[name] = piece
        return piece

    def mirror(self, source, target):
        """Copie une pièce de gauche (x < 0) en miroir pour faire celle de droite."""
        left = self.pieces[source]
        right = self.piece(target, (-left.pivot[0], left.pivot[1], left.pivot[2]), left.parent)
        for (x, y, z), color in left.voxels.items():
            right.voxels[(-1 - x, y, z)] = color
        return right

    def height(self):
        return max(piece.bounds()[1][2] for piece in self.pieces.values())

    def main_colors(self):
        used = set()
        for piece in self.pieces.values():
            if not piece.neon:
                used.update(color for color in piece.voxels.values() if not color.endswith("!"))
        return used


def mesh(voxels):
    """Faces visibles d'une pièce, fusionnées en rectangles. Rend une liste de
    (4 coins en voxels, couleur), coins dans le sens trigonométrique vus de l'extérieur."""
    quads = []
    for axis in range(3):
        u_axis, v_axis = (axis + 1) % 3, (axis + 2) % 3
        for sign in (1, -1):
            slices = {}
            for pos, color in voxels.items():
                neighbour = list(pos)
                neighbour[axis] += sign
                if tuple(neighbour) not in voxels:
                    slices.setdefault(pos[axis], {})[(pos[u_axis], pos[v_axis])] = color
            for level, cells in slices.items():
                done = set()
                for u, v in sorted(cells, key=lambda cell: (cell[1], cell[0])):
                    if (u, v) in done:
                        continue
                    color = cells[(u, v)]
                    width = 1
                    while cells.get((u + width, v)) == color and (u + width, v) not in done:
                        width += 1
                    height = 1
                    while all(
                        cells.get((u + i, v + height)) == color and (u + i, v + height) not in done
                        for i in range(width)
                    ):
                        height += 1
                    for i in range(width):
                        for j in range(height):
                            done.add((u + i, v + j))
                    plane = level + (1 if sign > 0 else 0)
                    corners = []
                    for du, dv in ((0, 0), (width, 0), (width, height), (0, height)):
                        point = [0, 0, 0]
                        point[axis], point[u_axis], point[v_axis] = plane, u + du, v + dv
                        corners.append(tuple(point))
                    if sign < 0:
                        corners.reverse()
                    quads.append((corners, color))
    return quads


class Palette:
    """Texture-palette partagée : une couleur par case. Le fichier garde l'ordre des cases, pour
    que les UV des modèles déjà exportés restent justes quand on ajoute une espèce."""

    def __init__(self, path=PALETTE_FILE):
        self.path = path
        self.cells = [INK, SHINE]
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                self.cells = json.load(handle)["cells"]

    def index(self, color):
        if color not in self.cells:
            assert len(self.cells) < PALETTE_SIZE * PALETTE_SIZE, "palette pleine"
            self.cells.append(color)
        return self.cells.index(color)

    def uv(self, color):
        index = self.index(color)
        column, row = index % PALETTE_SIZE, index // PALETTE_SIZE
        return ((column + 0.5) / PALETTE_SIZE, 1 - (row + 0.5) / PALETTE_SIZE)

    def save(self):
        with open(self.path, "w", encoding="utf-8", newline="\n") as handle:
            json.dump({"size": PALETTE_SIZE, "cells": self.cells}, handle, indent="\t")
            handle.write("\n")


CELL_PIXELS = 8  # pixels par case : la texture fait 256 px pour que les couleurs voisines ne se
# mélangent pas quand Roblox réduit l'image de loin (mipmaps)


def write_palette_png(path, cells):
    """Écrit la texture-palette en PNG (sans bibliothèque externe)."""
    import struct
    import zlib

    side = PALETTE_SIZE * CELL_PIXELS
    raw = bytearray()
    for y in range(side):
        raw.append(0)
        for x in range(side):
            index = (y // CELL_PIXELS) * PALETTE_SIZE + x // CELL_PIXELS
            raw.extend(rgb(cells[index]) if index < len(cells) else (128, 128, 128))

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", struct.pack(">IIBBBBB", side, side, 8, 2, 0, 0, 0)))
        handle.write(chunk(b"IDAT", zlib.compress(bytes(raw), 9)))
        handle.write(chunk(b"IEND", b""))


# Mutations (doc 03 §2) : la même palette, recolorée. Les cases marquées « ! » (yeux) ne changent pas.
MUTATION_TINTS = {"Silver": "#D8DEE9", "Gold": "#FFD23F", "Ruby": "#FF2E63"}
RAINBOW_HUES = ("#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF")


def tint(color, target):
    """Recolore une couleur vers la teinte `target` en gardant son contraste : le sombre reste
    sombre, le très clair tire vers le blanc (le bout de queue blanc reste lisible)."""
    red, green, blue = rgb(color)
    light = (0.299 * red + 0.587 * green + 0.114 * blue) / 255
    gain = 0.45 + 0.6 * light
    white = max(0.0, light - 0.75) * 2
    channels = []
    for channel in rgb(target):
        value = min(255.0, channel * gain)
        channels.append(round(value + (255 - value) * white))
    return "#%02X%02X%02X" % tuple(channels)


def mutation_cells(cells, mutation, phase=0):
    """Cases de la palette pour une mutation. Arc-en-ciel : chaque case prend une des 6 teintes,
    décalée de `phase` (6 textures qu'on fait défiler en jeu)."""
    result = []
    for index, color in enumerate(cells):
        if color.endswith("!"):
            result.append(color)
        elif mutation == "Rainbow":
            result.append(tint(color, RAINBOW_HUES[(index + phase) % len(RAINBOW_HUES)]))
        else:
            result.append(tint(color, MUTATION_TINTS[mutation]))
    return result


def mutation_palettes():
    """{nom de fichier sans extension: cases} pour toutes les variantes de mutation."""
    cells = Palette().cells
    palettes = {"palette_" + name: mutation_cells(cells, name) for name in MUTATION_TINTS}
    for phase in range(len(RAINBOW_HUES)):
        palettes["palette_Rainbow%d" % (phase + 1)] = mutation_cells(cells, "Rainbow", phase)
    return palettes


def skull(piece):
    """Hauteur du crâne : les couches de la tête au moins à moitié aussi pleines que la plus pleine
    (oreilles, crête et rayons ne comptent pas)."""
    counts = {}
    for _, _, z in piece.voxels:
        counts[z] = counts.get(z, 0) + 1
    limit = max(counts.values()) / 2
    return sum(1 for count in counts.values() if count >= limit)


def rgb(color):
    hexa = color.rstrip("!").lstrip("#")
    return tuple(int(hexa[i : i + 2], 16) for i in (0, 2, 4))


def stats(animal):
    """Mesures d'un animal : hauteur, part de la tête, triangles par pièce, couleurs."""
    triangles = {name: 2 * len(mesh(piece.voxels)) for name, piece in animal.pieces.items()}
    height = animal.height()
    return {
        "id": animal.id,
        "height": height,
        "head_ratio": skull(animal.pieces["Head"]) / height,
        "triangles": triangles,
        "total": sum(triangles.values()),
        "colors": len(animal.main_colors()),
    }
