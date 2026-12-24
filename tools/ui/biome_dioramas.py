"""Images de l'Index (doc 04 §4.3) : un mini-décor par biome (cube de sol à damier et éléments du couloir) et
l'objet de chaque traînée de récompense. Rendu dans un Blender à part, sans toucher à celui de Ropilot :

  <blender de Ropilot> --background --factory-startup --python tools/ui/biome_dioramas.py -- <sortie> [Biome...]

Écrit <sortie>/<Biome>.png (mini-décor) et <sortie>/<Biome>_item.png (objet seul). Contour noir, détourage et
traînées : tools/ui/index_images.py. Les éléments viennent de tools/stud/*_props.py, les couleurs de Config/Biomes.
"""
import math
import os
import re
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
ADAPTER = Path(os.environ["APPDATA"]) / "ropilot/blender/ropilot_blender_adapter.py"
OUT = Path(sys.argv[sys.argv.index("--") + 1])
ONLY = sys.argv[sys.argv.index("--") + 2:]

SIDE = 16.0  # côté du cube de sol
TURF, EARTH = 1.6, 4.6  # épaisseur du sol, de la terre dessous
CELLS = 8  # cases du damier

# Biome : fichier d'éléments, éléments posés (nom, x, y, hauteur voulue, angle), objet de la traînée (nom, angle).
# x vers la droite de l'image, y vers la gauche (vue isométrique) ; le point (-,-) est devant
SCENES = {
    "Meadow": ("meadow", [("RoundTree", 2.2, 2.2, 13, 20), ("FlowerPatch", -4, 3.4, 3.4, 30), ("Rock", 3.6, -4.6, 2.8, 0),
                          ("Bush", -4.4, -3.6, 2.8, 60)], ("FlowerPatch", 20)),
    "Savanna": ("savanna", [("Acacia", 1.8, 2, 12, 20), ("TermiteMound", -4.6, 3.6, 5, 0), ("TallGrass", 4.6, -4.2, 3.4, 0),
                            ("SavannaRock", -3.8, -4, 2.6, 30)], ("Acacia", 20)),
    "Jungle": ("jungle", [("JungleTree", 2.6, 2.6, 13.5, 20), ("GiantFlower", -4.2, 2.6, 5, 0), ("Fern", 4.2, -4.4, 3.4, 0),
                          ("Mushroom", -3.8, -4, 3.2, 0)], ("GiantFlower", 0)),
    "Desert": ("desert", [("Cactus", 2.4, 2.4, 11, 45), ("SandstoneRock", -4, 4, 5, 0), ("DesertSkull", -3.4, -3.8, 3, 45),
                          ("BarrelCactus", 4.8, -4.2, 2.8, 0)], ("Cactus", 35)),
    "Tundra": ("tundra", [("SnowPine", 2.8, 2.8, 12.5, 0), ("Igloo", -3.2, -2.6, 4.4, -45), ("IceSpikes", 4.8, -4.4, 4.2, 0),
                          ("SnowRock", -5, 4.8, 2.4, 0)], ("IceSpikes", 0)),
    "Swamp": ("swamp", [("Willow", 2.2, 2.2, 12, 0), ("Reeds", -5, 3.8, 5, 0), ("MossyStump", -3.8, -3.8, 3.4, 0),
                        ("Reeds", 5.2, -4.8, 4.2, 70)], ("Reeds", 0)),
    "Reef": ("reef", [("BranchCoral", 2.4, 2.8, 9, 30), ("TubeCoral", -4.4, 3.6, 5.6, 0), ("GiantShell", -4.2, -4.6, 3, -45),
                      ("BrainCoral", 4.8, -3.8, 3, 0)], ("BranchCoral", 20)),
    "Volcano": ("volcano", [("VolcanoCone", 1.2, 1.2, 10, 0), ("LavaRock", -5, -5, 2.6, 0), ("ObsidianShards", 5.4, -5.2, 3.6, 0),
                            ("CharredTree", -5.6, 5, 4.6, 0)], ("LavaRock", 0)),
    "AncientRuins": ("ruins", [("StoneHead", 2.4, 2.4, 9, -45), ("BrokenColumn", -5, 4, 7, 0), ("Urns", -3.8, -4, 3, 0),
                               ("RuinWall", 4.8, -4.4, 3.6, 0)], ("Urns", 0)),
    "SkyPeaks": ("sky", [("SkyShrine", 2, 2, 10, -45), ("Cloud", -4.2, -4.4, 2.8, 20), ("SkyCrystal", 5.2, -4.8, 4, 0),
                         ("WindFlags", -5, 4.8, 5.6, 45)], ("Cloud", 10)),
    "ShadowRealm": ("shadow", [("ShadowTree", 2.4, 2.4, 12, 0), ("ShadowCrystal", -4.4, 3.6, 5.6, 0),
                               ("GlowMushrooms", -3.8, -4, 3.2, 0), ("RuneStone", 4.8, -4.2, 4.2, -45)], ("ShadowCrystal", 0)),
    "Cosmos": ("cosmos", [("Rocket", 2.4, 2.4, 12, 0), ("MoonRock", -4.2, -4, 2.8, 0), ("AlienPlant", 5, -4.4, 4.4, 0),
                          ("StarShards", -4.6, 4.2, 4.6, 0)], ("RingedPlanet", 0)),
    "Castle": ("castle", [("CastleTurret", 2.4, 2.4, 12, -45), ("BannerPole", -5, 4.4, 7.4, -45), ("CastleWell", -3.6, -3.8, 4, 0),
                          ("ArcheryTarget", 4.8, -4.4, 3.8, -45)], ("CastleTurret", -25)),
    "FeudalJapan": ("japan", [("Sakura", 3, 2.4, 10.5, 0), ("Pagoda", -4, 3.4, 8, -45), ("StoneLantern", -3.8, -4.2, 4.2, -45),
                              ("Bamboo", 5.2, -4.8, 5.4, 0)], ("Sakura", 0)),
    "PirateCove": ("pirate", [("LeaningPalm", 2.6, 2.8, 11, 0), ("TreasureChest", -3.2, -3.4, 3.8, -45), ("PirateBarrels", 4.6, -4.4, 3.4, 0),
                              ("PirateFlag", -5, 4.6, 8, -45)], ("TreasureChest", -25)),
    "CandyKingdom": ("candy", [("CottonCandyTree", 2.6, 2.6, 11, 0), ("Lollipop", -5, 3.4, 7.6, -45), ("Cupcake", -3.4, -3.8, 4.2, 0),
                               ("Gumdrops", 4.8, -4.4, 2.8, 0)], ("Lollipop", -20)),
    "DinoValley": ("dino", [("ScaleTree", 2.8, 2.8, 12, 0), ("TyrantSkull", -3, -2.6, 4.8, -45), ("GiantFern", 5, -4.6, 4, 0),
                            ("DinoNest", -4.8, 4.6, 2.6, 0)], ("DinoNest", 0)),
    "NeonCity": ("neon", [("NeonTower", 3.2, 3.2, 14, -45), ("NeonTowerRound", -4, 3.8, 10, 0), ("HoloTree", -3.8, -3.8, 5.4, 0),
                          ("VendingMachine", 4.6, -4, 4, -45)], ("HoloTree", 0)),
    "Inferno": ("inferno", [("HornTower", 2.8, 2.8, 12, -45), ("GiantTrident", -5, 3.8, 8.4, -45), ("BubblingCauldron", -3.4, -3.6, 4, 0),
                            ("FireBrazier", 5, -4.6, 4.6, 0)], ("FireBrazier", 0)),
    "Paradise": ("paradise", [("MarbleRotunda", 2.2, 2.2, 10.5, -45), ("PearlTree", -4.8, 4, 7.4, 0), ("RoseTopiary", 4.8, -4.4, 4.6, 0),
                              ("GoldenHarp", -3.8, -3.8, 4.6, -45)], ("GoldenBell", -20)),
    # Rangée Noël : la neige du lobby, son sapin et le chalet ; sa traînée est dessinée par trail_sprites.py
    "Christmas": ("christmas", [("ChristmasTree", 2.6, 2.8, 12, 0), ("SantaChalet", -2.8, -2.6, 7.6, -45), ("CandyLamp", 5.6, -5.2, 6.6, -45),
                                ("GiftRed", -5.6, 4.8, 3.2, 20)], None),
}
CHRISTMAS_GROUND = ("#FFFFFF", "#D5E6FA", "#8A5230")  # pas un biome : absente de Config/Biomes


def load_ropilot():
    """Le kit de construction de Ropilot, sans démarrer son serveur."""
    source = ADAPTER.read_text(encoding="utf-8")
    assert source.rstrip().endswith("\nstart()")
    module = type(sys)("ropilot_adapter")
    module.__file__ = str(ADAPTER)
    sys.modules["ropilot_adapter"] = module
    exec(compile(source.rstrip()[: -len("start()")], str(ADAPTER), "exec"), module.__dict__)
    return module.ropilot


ropilot = load_ropilot()


def builders(file):
    space = {"ropilot": ropilot, "bpy": bpy}
    if file == "christmas":
        for name in ("animal_kit", "christmas_props", "christmas_village"):
            exec((ROOT / f"tools/stud/{name}.py").read_text(encoding="utf-8"), space)
        return space["CHRISTMAS"]
    exec((ROOT / f"tools/stud/{file}_props.py").read_text(encoding="utf-8"), space)
    return space["BUILDERS"]


def biome_colors():
    text = (ROOT / "src/ReplicatedStorage/Config/Biomes.luau").read_text(encoding="utf-8")
    found = re.findall(r'\t(\w+) = \{\n\t\tGround = \{ "(#\w+)", "(#\w+)" \},\n\t\tWall = "(#\w+)"', text)
    return {name: (a, b, wall) for name, a, b, wall in found}


def clear():
    for block in (bpy.data.objects, bpy.data.meshes, bpy.data.collections, bpy.data.materials, bpy.data.images, bpy.data.texts):
        for item in list(block):
            block.remove(item)


def matte():
    """Matières mates : les couleurs de la palette restent lisibles en petit."""
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        for node in material.node_tree.nodes:
            if node.type != "BSDF_PRINCIPLED":
                continue
            node.inputs["Roughness"].default_value = 0.75


def prop(build, name):
    """Un élément construit, ramené à un objet vide parent de toutes ses pièces, posé à l'origine."""
    model = build[name]()
    model.build(save=False)
    pieces = [o for o in bpy.data.collections[model.name].all_objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    corners = [o.matrix_world @ Vector(c) for o in pieces for c in o.bound_box]
    low = Vector([min(c[i] for c in corners) for i in range(3)])
    high = Vector([max(c[i] for c in corners) for i in range(3)])
    return pieces, low, high


def place(pieces, low, high, x, y, z, height, angle, room=None):
    size = high - low
    scale = height / size.z
    if room:
        scale = min(scale, room / max(size.x, size.y))
    centre = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    move = Matrix.Translation((x, y, z)) @ Euler((0, 0, math.radians(angle))).to_matrix().to_4x4()
    move = move @ Matrix.Scale(scale, 4) @ Matrix.Translation(-centre)
    copies = []
    for piece in pieces:
        copy = piece.copy()
        copy.parent = None
        copy.matrix_world = move @ piece.matrix_world
        bpy.context.scene.collection.objects.link(copy)
        copies.append(copy)
    return copies


def ground(colors):
    """Cube de sol : damier de deux tons dessus, terre dessous, bord du sol qui retombe en dents."""
    light, dark, wall = colors
    m = ropilot.model("DioramaGround", px=8, studs=False, symmetric=False, reset=True)
    m.palette(
        light=dict(color=light, noise=0.015, shade=0.05, top=0.1),
        dark=dict(color=dark, noise=0.015, shade=0.22, top=0.0),
        turf=dict(color=dark, noise=0.02, shade=0.12),
        earth=dict(color=wall, noise=0.03, shade=0.12),
        earth_dark=dict(color=wall, noise=0.03, shade=0.3),
    )
    cell = SIDE / CELLS
    for i in range(CELLS):
        for j in range(CELLS):
            m.box(f"c{i}_{j}", size=(cell, cell, TURF), at=((i + 0.5) * cell - SIDE / 2, (j + 0.5) * cell - SIDE / 2, -TURF / 2),
                  role="light" if (i + j) % 2 else "dark")
    m.box("earth", size=(SIDE - 0.1, SIDE - 0.1, EARTH), at=(0, 0, -TURF - EARTH / 2), role="earth")
    drops = [1.0, 0.35, 0.8, 1.3, 0.3, 0.9, 0.5, 1.15]
    for i in range(CELLS):
        along = (i + 0.5) * cell - SIDE / 2
        for k, (x, y, w, d) in enumerate(((along, -SIDE / 2 + 0.15, cell, 0.5), (-SIDE / 2 + 0.15, along, 0.5, cell))):
            h = drops[(i + k * 3) % len(drops)]
            m.box(f"d{k}_{i}", size=(w, d, h), at=(x, y, -TURF - h / 2), role="turf")
    for i, (k, along, z) in enumerate([(0, -4.6, 2.6), (0, 2.4, 3.4), (0, 6, 2.2), (1, -3, 3.3), (1, 3.4, 2.5), (1, -6.4, 2)]):
        at = (along, -SIDE / 2, -TURF - z) if k == 0 else (-SIDE / 2, along, -TURF - z)
        m.box(f"stone{i}", size=(1.6, 0.3, 0.8) if k == 0 else (0.3, 1.6, 0.8), at=at, role="earth_dark")
    m.build(save=False)
    bpy.context.view_layer.update()  # sinon toutes les pièces restent à l'origine
    for piece in list(bpy.data.collections["DioramaGround"].all_objects):
        if piece.type == "MESH":
            copy = piece.copy()
            copy.parent = None
            copy.matrix_world = piece.matrix_world
            bpy.context.scene.collection.objects.link(copy)


def hide_sources():
    for collection in list(bpy.context.scene.collection.children):
        collection.hide_render = True


def light_and_camera(points, yaw, pitch):
    scene = bpy.context.scene
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    for node in world.node_tree.nodes:
        if node.type == "BACKGROUND":
            node.inputs[0].default_value = (1, 1, 1, 1)
            node.inputs[1].default_value = 0.75
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy = 2.6
    sun.angle = math.radians(6)
    lamp = bpy.data.objects.new("Sun", sun)
    lamp.rotation_euler = Vector((0.25, 0.9, -1.25)).to_track_quat("-Z", "Y").to_euler()  # le côté droit est à l'ombre
    scene.collection.objects.link(lamp)

    camera = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    camera.data.type = "ORTHO"
    a, p = math.radians(yaw), math.radians(pitch)
    away = Vector((math.cos(p) * math.cos(a), math.cos(p) * math.sin(a), math.sin(p)))
    camera.rotation_euler = away.to_track_quat("Z", "Y").to_euler()
    right = camera.rotation_euler.to_matrix() @ Vector((1, 0, 0))
    up = camera.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    xs, ys = [c.dot(right) for c in points], [c.dot(up) for c in points]
    centre = right * (min(xs) + max(xs)) / 2 + up * (min(ys) + max(ys)) / 2
    camera.location = centre + away * 200
    camera.data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.1
    camera.data.clip_end = 500
    scene.collection.objects.link(camera)
    scene.camera = camera


def render(path):
    scene = bpy.context.scene
    try:
        scene.render.engine = "BLENDER_EEVEE"
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def corners_of(objects):
    bpy.context.view_layer.update()
    return [o.matrix_world @ Vector(c) for o in objects if o.type == "MESH" for c in o.bound_box]


def diorama(name, colors):
    file, items, _ = SCENES[name]
    clear()
    build = builders(file)
    ground(colors)
    for item, x, y, height, angle in items:
        pieces, low, high = prop(build, item)
        place(pieces, low, high, x, y, -0.02, height, angle)
    matte()
    hide_sources()
    light_and_camera(corners_of(bpy.context.scene.collection.objects), -135, 32)
    render(OUT / f"{name}.png")


def reward(name):
    file, _, (item, angle) = SCENES[name]
    clear()
    pieces, low, high = prop(builders(file), item)
    place(pieces, low, high, 0, 0, 0, 10, angle)
    matte()
    hide_sources()
    light_and_camera(corners_of(bpy.context.scene.collection.objects), -105, 18)
    render(OUT / f"{name}_item.png")


OUT.mkdir(parents=True, exist_ok=True)
palette = biome_colors()
palette["Christmas"] = CHRISTMAS_GROUND
for biome in SCENES:
    if not ONLY or biome in ONLY:
        diorama(biome, palette[biome])
        if SCENES[biome][2]:
            reward(biome)
        print("RENDU", biome, flush=True)
