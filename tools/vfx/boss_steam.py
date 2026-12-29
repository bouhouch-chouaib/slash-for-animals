"""Vapeur du boss du Nouvel An (doc 14 §5) : une bouffée en gros nuages à facettes, comme le titan.

Dans le Blender de Ropilot : exec(open(REPO + "/tools/vfx/boss_steam.py", encoding="utf8").read()); build()
Sortie : <Ropilot>/Blender/boss/steam.png, 4 × 4 images de 256 px, blanches (le jeu les teinte).

Six boules à facettes gonflent ensemble, roulent, puis se séparent et rétrécissent : elles disparaissent en
devenant petites, jamais en pâlissant. Une première version simulée (vraie fumée) a été jugée trop réaliste.
"""

import math
import os
import random

import bpy
import numpy as np
from PIL import Image

# (direction, distance, taille, départ) : la grosse au milieu, les autres autour
LUMPS = (
    ((0, 0, 0), 0.0, 0.62, 0.0),
    ((0.9, 0.2, 0.25), 0.62, 0.44, 0.03),
    ((-0.85, 0.3, 0.1), 0.6, 0.47, 0.05),
    ((0.25, -0.3, 0.9), 0.62, 0.42, 0.07),
    ((-0.35, -0.4, -0.8), 0.55, 0.38, 0.04),
    ((0.55, -0.5, -0.6), 0.6, 0.33, 0.09),
)


def build(folder=None):
    folder = folder or os.path.join(ropilot.FILES_DIR, "boss")  # noqa: F821 (fourni par Ropilot)
    old = bpy.data.scenes.get("Puffs")
    if old:
        bpy.data.scenes.remove(old)
    sc = bpy.data.scenes.new("Puffs")
    bpy.context.window.scene = sc
    mat = bpy.data.materials.new("Puff")
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    # Trois teintes franches selon l'orientation de la facette : clair en haut, bleu pâle en bas
    out, emit = tree.nodes.new("ShaderNodeOutputMaterial"), tree.nodes.new("ShaderNodeEmission")
    geo, dot, ramp = tree.nodes.new("ShaderNodeNewGeometry"), tree.nodes.new("ShaderNodeVectorMath"), tree.nodes.new("ShaderNodeValToRGB")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = (-0.42, -0.45, 0.79)
    scale = tree.nodes.new("ShaderNodeMapRange")
    scale.inputs["From Min"].default_value = -1
    tree.links.new(geo.outputs["True Normal"], dot.inputs[0])
    tree.links.new(dot.outputs["Value"], scale.inputs["Value"])
    tree.links.new(scale.outputs["Result"], ramp.inputs["Fac"])
    tree.links.new(ramp.outputs["Color"], emit.inputs["Color"])
    tree.links.new(emit.outputs[0], out.inputs["Surface"])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.25, (0.36, 0.42, 0.62, 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.92, (1, 1, 1, 1)
    mid = ramp.color_ramp.elements.new(0.6)
    mid.color = (0.72, 0.77, 0.9, 1)

    rng, lumps = random.Random(2), []
    for _ in LUMPS:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
        ball = bpy.context.object
        for v in ball.data.vertices:
            v.co *= rng.uniform(0.9, 1.08)
        ball.data.materials.clear()
        ball.data.materials.append(mat)
        lumps.append((ball, [rng.uniform(-1, 1) for _ in range(3)]))

    cam = bpy.data.objects.new("PuffCam", bpy.data.cameras.new("PuffCam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.9
    cam.location, cam.rotation_euler = (0, -8, 0), (math.pi / 2, 0, 0)
    r = sc.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x = r.resolution_y = 512
    r.film_transparent, r.image_settings.color_mode = True, "RGBA"
    sc.view_settings.view_transform = "Standard"

    cells, tmp = [], os.path.join(folder, "_cell.png")
    for i in range(16):
        t = i / 15
        for (way, far, size, late), (ball, turn) in zip(LUMPS, lumps):
            grow = 1 - (1 - min(1, max(0, (t - late) / 0.3))) ** 3
            fade = min(1, max(0, (t - 0.42 - late * 1.8) / (0.5 - late * 0.6)))
            s = size * (0.45 + 0.55 * grow) * (1 - fade**1.5) if t >= late * 0.5 else 0
            ball.scale = [max(s, 1e-4)] * 3
            d = far * (0.35 + 0.65 * grow) * (1 + 0.45 * t)
            ball.location = [c * d for c in way]
            ball.rotation_euler = [a * t * 1.6 for a in turn]
        r.filepath = tmp
        bpy.ops.render.render(write_still=True, scene=sc.name)
        cells.append(np.asarray(Image.open(tmp).convert("RGBA").resize((256, 256), Image.LANCZOS)).copy())
    os.remove(tmp)
    sheet = np.vstack([np.hstack(cells[k : k + 4]) for k in range(0, 16, 4)])
    sheet[sheet[..., 3] < 3] = (225, 230, 245, 0)
    Image.fromarray(sheet, "RGBA").save(os.path.join(folder, "steam.png"))
    edge = max(max(c[0, :, 3].max(), c[-1, :, 3].max(), c[:, 0, 3].max(), c[:, -1, 3].max()) for c in cells)
    print("steam.png", sheet.shape, "au bord :", edge)
