"""Vérifie les règles de l'art bible sur chaque animal décrit : python tools/voxel/check.py"""

import sys

import animals
import voxel

GABARITS = {"petit": (8, 10), "moyen": (12, 16), "grand": (20, 26), "geant": (28, 36)}
MAX_TRIANGLES = 1500
MAX_COLORS = 4

failed = 0
for name, build in animals.ALL.items():
    animal = build()
    s = voxel.stats(animal)
    low, high = GABARITS[animal.gabarit]
    problems = []
    if not low <= s["height"] <= high:
        problems.append(f"hauteur {s['height']} hors du gabarit {animal.gabarit} ({low}-{high})")
    if s["total"] >= MAX_TRIANGLES:
        problems.append(f"{s['total']} triangles")
    if s["colors"] > MAX_COLORS:
        problems.append(f"{s['colors']} couleurs principales")
    if not 0.35 <= s["head_ratio"] <= 0.45:
        problems.append(f"tête à {s['head_ratio']:.0%} de la hauteur")
    for piece in animal.pieces.values():
        if piece.name != "Body" and piece.parent not in animal.pieces:
            problems.append(f"{piece.name} sans parent")
    line = f"{name:10} hauteur {s['height']:2} voxels, tête {s['head_ratio']:.0%}, {s['total']:4} triangles, {s['colors']} couleurs"
    print(line + ("" if not problems else "  ÉCHEC : " + " ; ".join(problems)))
    failed += len(problems)
print(f"VoxelCheck : {len(animals.ALL)} animaux, {failed} échec(s)")
sys.exit(1 if failed else 0)
