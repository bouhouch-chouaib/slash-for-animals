"""Partie Blender du pipeline voxel : un objet par pièce, une collection par animal.

À lancer dans Blender (Ropilot : `ropilot_blender_run_python`) :

    import sys; sys.path.insert(0, r"<dépôt>/tools/voxel")
    import build_blender; build_blender.reload(); print(build_blender.build())

Chaque pièce a son origine sur son articulation (pivot) et ses UV sur la texture-palette partagée.
Les animaux regardent vers +Y dans Blender, donc vers l'avant (−Z) une fois dans Roblox.
"""

import importlib
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import animals  # noqa: E402
import voxel  # noqa: E402

SPACING = 14  # studs entre deux animaux, pour les voir côte à côte
PALETTE_PNG = os.path.join(HERE, "out", "palette.png")


def reload():
    importlib.reload(voxel)
    importlib.reload(animals)


def _principled(material):
    material.use_nodes = True
    nodes = material.node_tree.nodes
    bsdf = next((node for node in nodes if node.type == "BSDF_PRINCIPLED"), None)
    if not bsdf:
        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        output = next((node for node in nodes if node.type == "OUTPUT_MATERIAL"), None)
        output = output or nodes.new("ShaderNodeOutputMaterial")
        material.node_tree.links.new(bsdf.outputs[0], output.inputs[0])
    bsdf.inputs["Roughness"].default_value = 0.9
    return bsdf


def palette_material(palette):
    voxel.write_palette_png(PALETTE_PNG, palette.cells)
    image = bpy.data.images.get("VoxelPalette")
    if image:
        image.filepath = PALETTE_PNG
        image.reload()
    else:
        image = bpy.data.images.load(PALETTE_PNG)
        image.name = "VoxelPalette"
    material = bpy.data.materials.get("VoxelPalette") or bpy.data.materials.new("VoxelPalette")
    bsdf = _principled(material)
    nodes = material.node_tree.nodes
    texture = next((node for node in nodes if node.type == "TEX_IMAGE"), None)
    texture = texture or nodes.new("ShaderNodeTexImage")
    texture.image = image
    texture.interpolation = "Closest"
    material.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def neon_material(color):
    name = "VoxelNeon_" + color.strip("#!")
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    bsdf = _principled(material)
    red, green, blue = (channel / 255 for channel in voxel.rgb(color))
    bsdf.inputs["Base Color"].default_value = (red, green, blue, 1)
    bsdf.inputs["Emission Color"].default_value = (red, green, blue, 1)
    bsdf.inputs["Emission Strength"].default_value = 2
    material.diffuse_color = (red, green, blue, 1)  # couleur des aperçus sans éclairage
    return material


def _collection(name):
    collection = bpy.data.collections.get(name)
    if collection:
        for obj in list(collection.objects):
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if data and data.users == 0:
                bpy.data.meshes.remove(data)
    else:
        collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(collection)
    return collection


def build_animal(animal, palette, material, offset_x):
    collection = _collection(animal.id)
    triangles = 0
    for piece in animal.pieces.values():
        vertices, index, faces, colors = [], {}, [], []
        for corners, color in voxel.mesh(piece.voxels):
            face = []
            for corner in corners:
                if corner not in index:
                    index[corner] = len(vertices)
                    vertices.append(tuple((corner[i] - piece.pivot[i]) * voxel.UNIT for i in range(3)))
                face.append(index[corner])
            faces.append(face)
            colors.append(palette.uv(color))
        name = animal.id + "_" + piece.name
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for polygon in mesh.polygons:
            for loop in polygon.loop_indices:
                layer.data[loop].uv = colors[polygon.index]
        mesh.materials.append(neon_material(piece.neon) if piece.neon else material)
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        obj.location = (
            piece.pivot[0] * voxel.UNIT + offset_x,
            piece.pivot[1] * voxel.UNIT,
            piece.pivot[2] * voxel.UNIT,
        )
        obj["pivot"] = list(piece.pivot)
        obj["parent_piece"] = piece.parent or ""
        collection.objects.link(obj)
        triangles += 2 * len(faces)
    return triangles


def build(names=None):
    """Construit les animaux demandés (tous par défaut). Rend {espèce: triangles}."""
    palette = voxel.Palette()
    built = [animals.ALL[name]() for name in (names or animals.ALL)]
    for animal in built:  # toutes les couleurs d'abord : la texture doit être complète
        for piece in animal.pieces.values():
            for color in piece.voxels.values():
                palette.index(color)
    palette.save()
    material = palette_material(palette)
    result = {}
    for position, animal in enumerate(built):
        result[animal.id] = build_animal(animal, palette, material, position * SPACING)
    return result


def preview_mutations(name, mutations=("Silver", "Gold", "Ruby", "Rainbow1"), gap=10):
    """Copies d'un animal déjà construit, une par mutation, pour juger les palettes recolorées.
    Rend les noms des collections créées (« Fox_Gold »…)."""
    palettes = voxel.mutation_palettes()
    source = bpy.data.collections[name]
    created = []
    for row, mutation in enumerate(mutations, start=1):
        key = "palette_" + mutation
        path = os.path.join(HERE, "out", key + ".png")
        voxel.write_palette_png(path, palettes[key])
        image = bpy.data.images.get(key)
        if image:
            image.reload()
        else:
            image = bpy.data.images.load(path)
            image.name = key
        material = bpy.data.materials.get(key) or bpy.data.materials.new(key)
        bsdf = _principled(material)
        nodes = material.node_tree.nodes
        texture = next((node for node in nodes if node.type == "TEX_IMAGE"), None)
        texture = texture or nodes.new("ShaderNodeTexImage")
        texture.image = image
        texture.interpolation = "Closest"
        material.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
        collection = _collection(name + "_" + mutation)
        for obj in source.objects:
            copy = obj.copy()
            copy.data = obj.data.copy()
            copy.name = obj.name.replace(name, name + "_" + mutation, 1)
            if copy.data.materials and copy.data.materials[0].name == "VoxelPalette":
                copy.data.materials[0] = material
            copy.location.y -= row * gap
            collection.objects.link(copy)
        created.append(collection.name)
    return created
