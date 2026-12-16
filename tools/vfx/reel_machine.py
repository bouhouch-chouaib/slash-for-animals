"""Machine à chance (doc 07 §C1) : pièces modélisées et rendues dans Blender, rangées dans un atlas.

blender -b --python tools/vfx/reel_machine.py -- <dossier>
    -> reel_body.png, reel_crown.png, reel_token.png, reel_gem.png (rendus bruts)
Puis l'atlas et les chiffres : python tools/vfx/reel_atlas.py <dossier>

Unité : 1 = 100 px du jeu (écran de référence 1920 × 1080). Vue de face, caméra orthographique sur -Y.
Le corps est rendu avec trois fenêtres ; l'atlas en coupe le bout gauche, la fenêtre du milieu (répétable)
et le bout droit : la machine s'allonge d'un rouleau par dé de la lame.
"""
import math
import sys

import bpy
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1]
PPU = 200  # pixels rendus par unité (2 × la taille en jeu)
CAP, MODULE, MODULES = 0.95, 1.5, 3
TOP, BOTTOM = 1.34, -1.35
WINDOW = (1.16, 1.66)
WINDOW_Z = 0.12


def srgb(hexa):
    out = []
    for i in (1, 3, 5):
        c = int(hexa[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1)


def material(name, hexa, rough=0.3, metal=0.0, coat=0.0, low=None):
    """`low` : couleur en bas de la pièce, pour un dégradé de laque."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    node.inputs["Base Color"].default_value = srgb(hexa)
    node.inputs["Roughness"].default_value = rough
    node.inputs["Metallic"].default_value = metal
    node.inputs["Coat Weight"].default_value = coat
    node.inputs["Coat Roughness"].default_value = 0.08
    if low:
        tree = mat.node_tree
        place = tree.nodes.new("ShaderNodeNewGeometry")
        split = tree.nodes.new("ShaderNodeSeparateXYZ")
        ramp = tree.nodes.new("ShaderNodeMapRange")
        ramp.inputs["From Min"].default_value, ramp.inputs["From Max"].default_value = low[1], low[2]
        mix = tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        colors = [i for i in mix.inputs if i.type == "RGBA"]
        colors[0].default_value, colors[1].default_value = srgb(low[0]), srgb(hexa)
        tree.links.new(place.outputs["Position"], split.inputs[0])
        tree.links.new(split.outputs["Z"], ramp.inputs["Value"])
        tree.links.new(ramp.outputs[0], mix.inputs[0])
        tree.links.new(next(o for o in mix.outputs if o.type == "RGBA"), node.inputs["Base Color"])
    return mat


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 160
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    back = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    # Un reflet plus sombre de face qu'en haut : les bords brillent, les faces gardent leur couleur
    tree = world.node_tree
    way = tree.nodes.new("ShaderNodeTexCoord")
    split = tree.nodes.new("ShaderNodeSeparateXYZ")
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.08, (0.03, 0.04, 0.09, 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.75, (1, 1, 1, 1)
    tree.links.new(way.outputs["Generated"], split.inputs[0])
    tree.links.new(split.outputs["Z"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], back.inputs[0])
    back.inputs[1].default_value = 0.55

    def area(name, at, size, power, color, shine=True):
        data = bpy.data.lights.new(name, "AREA")
        data.shape = "RECTANGLE"
        data.size, data.size_y = size
        data.energy, data.color = power, color
        ob = bpy.data.objects.new(name, data)
        ob.location = at
        ob.rotation_euler = (Vector((0, 0, 0)) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
        ob.visible_glossy = shine  # de face : éclaire sans voiler les faces plates
        scene.collection.objects.link(ob)

    area("Cle", (-3, -7, 7), (9, 2.5), 900, (1, 0.96, 0.88))
    area("Face", (0, -9, 1), (8, 5), 420, (1, 1, 1), False)
    area("Dessous", (2, -5, -6), (10, 2), 260, (1, 0.6, 0.35))
    return scene


def outline(w, h, r, n=10, cx=0.0, cz=0.0):
    pts = []
    for sx, sz, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + sx * (w / 2 - r) + r * math.cos(a), cz + sz * (h / 2 - r) + r * math.sin(a)))
    return pts


def plate(name, loops, depth, mat, y=0.0, bevel=0.05):
    """Plaque épaisse aux bords arrondis ; les contours après le premier sont des trous."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = depth / 2
    curve.bevel_depth = bevel
    curve.bevel_resolution = 6
    curve.offset = -bevel
    for pts in loops:
        spline = curve.splines.new("POLY")
        spline.points.add(len(pts) - 1)
        for point, (x, z) in zip(spline.points, pts):
            point.co = (x, z, 0, 1)
        spline.use_cyclic_u = True
    ob = bpy.data.objects.new(name, curve)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    ob.location = (0, y, 0)
    curve.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tube(name, pts, radius, mat, y=0.0, flat=1.0):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 8
    spline = curve.splines.new("POLY")
    spline.points.add(len(pts) - 1)
    for point, (x, z) in zip(spline.points, pts):
        point.co = (x, 0, z, 1)
    spline.use_cyclic_u = True
    curve.materials.append(mat)
    ob = bpy.data.objects.new(name, curve)
    ob.location = (0, y, 0)
    ob.scale = (1, flat, 1)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def ball(name, at, size, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, location=at)
    ob = bpy.context.object
    ob.name = name
    ob.scale = size
    bpy.ops.object.shade_smooth()
    ob.data.materials.append(mat)
    return ob


def shoot(scene, name, cx, cz, w, h):
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(w, h)
    cam.location = (cx, -12, cz)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = round(w * PPU), round(h * PPU)
    scene.render.filepath = f"{OUT}/reel_{name}.png"
    bpy.ops.render.render(write_still=True)


def palette():
    return {
        "ink": material("Encre", "#3A4A96", 0.3, 0.0, 1.0, ("#151A3C", -1.2, 1.2)),
        "deep": material("Fond", "#070A18", 0.8),
        "gold": material("Or", "#FFB81F", 0.24, 0.45, 0.8),
        "orange": material("Orange", "#FF5214", 0.3, 0.0, 0.7),
        "cream": material("Creme", "#FFF0D6", 0.4, 0.0, 0.5),
        "pink": material("Rose", "#FF9DB0", 0.45, 0.0, 0.4),
        "green": material("Trefle", "#2FD45F", 0.25, 0.0, 1.0),
        "dark": material("Vert", "#12803A", 0.4),
    }


def body():
    scene = reset()
    m = palette()
    width = CAP * 2 + MODULE * MODULES
    height, mid = TOP - BOTTOM, (TOP + BOTTOM) / 2
    centers = [(i - (MODULES - 1) / 2) * MODULE for i in range(MODULES)]
    holes = [outline(WINDOW[0] + 0.1, WINDOW[1] + 0.1, 0.24, cx=x, cz=WINDOW_Z) for x in centers]
    plate("Corps", [outline(width, height, 0.46, cz=mid)] + holes, 0.5, m["ink"], bevel=0.12)
    # Filet d'or tout autour, en retrait du bord
    tube("Filet", outline(width - 0.27, height - 0.27, 0.36, cz=mid), 0.045, m["gold"], y=-0.36)
    for x in centers:
        # Encadrement : un jonc d'or épais, un liseré orange dehors
        tube("Jonc", outline(WINDOW[0] + 0.07, WINDOW[1] + 0.07, 0.23, cx=x, cz=WINDOW_Z), 0.085, m["gold"], y=-0.36)
        tube("Lisere", outline(WINDOW[0] + 0.27, WINDOW[1] + 0.27, 0.31, cx=x, cz=WINDOW_Z), 0.03, m["orange"], y=-0.36)
        # Socle de la lampe, sous la fenêtre
        ball("Socle", (x, -0.33, -1.06), (0.17, 0.1, 0.17), m["gold"])
        ball("Creux", (x, -0.4, -1.06), (0.125, 0.06, 0.125), m["deep"])
    for side in (-1, 1):
        x = side * (width / 2 - 0.47)
        plate("Joue", [outline(0.46, 1.5, 0.2, cx=x, cz=WINDOW_Z)], 0.1, m["orange"], y=-0.36, bevel=0.05)
        # Empreinte de patte en relief
        for z in (WINDOW_Z - 0.02,):
            ball("Paume", (x, -0.46, z - 0.06), (0.135, 0.06, 0.11), m["cream"])
            for dx, dz in ((-0.145, 0.07), (-0.052, 0.16), (0.052, 0.16), (0.145, 0.07)):
                ball("Doigt", (x + dx, -0.46, z + dz), (0.043, 0.04, 0.06), m["cream"])
        # Rivets
        for z in (WINDOW_Z + 0.58, WINDOW_Z - 0.58):
            ball("Rivet", (x, -0.43, z), (0.06, 0.05, 0.06), m["gold"])
        # Pattes qui portent la machine
        ball("Patte", (x, -0.25, BOTTOM - 0.06), (0.36, 0.34, 0.2), m["cream"])
        for dx in (-0.17, 0, 0.17):
            ball("Orteil", (x + dx, -0.5, BOTTOM - 0.12), (0.1, 0.12, 0.11), m["cream"])
    shoot(scene, "body", 0, -0.14, width + 0.2, 3.2)


def crown():
    scene = reset()
    m = palette()
    plate("Fronton", [outline(3.6, 1.0, 0.34, cz=0)], 0.5, m["ink"], bevel=0.12)
    tube("Filet", outline(3.6 - 0.2, 1.0 - 0.2, 0.28, cz=0), 0.06, m["gold"], y=-0.36)
    plate("Ecran", [outline(3.1, 0.62, 0.2, cz=0)], 0.04, m["deep"], y=-0.36, bevel=0.02)

    def ear(x, side):
        def tri(scale, dz):
            raw = [(-0.52, 0), (0.06 * side, 0.92), (0.52, 0)]
            pts = []
            # Coins arrondis
            for i, (px, pz) in enumerate(raw):
                a, b = Vector(raw[i - 1]), Vector(raw[(i + 1) % 3])
                p = Vector((px, pz))
                r = 0.26
                p1, p2 = p.lerp(a, r), p.lerp(b, r)
                for k in range(9):
                    t = k / 8
                    q = p1 * (1 - t) ** 2 + p * 2 * t * (1 - t) + p2 * t * t
                    pts.append((x + q.x * scale, 0.36 + dz + q.y * scale))
            return pts[::-1]
        plate("Oreille", [tri(1.0, 0)], 0.3, m["orange"], y=0.12, bevel=0.1)
        plate("Dedans", [tri(0.6, 0.1)], 0.08, m["pink"], y=-0.1, bevel=0.05)

    ear(-1.22, -1)
    ear(1.22, 1)
    # Trèfle à quatre feuilles en cœur, un peu plus sombre derrière
    for i in range(4):
        turn = math.radians(90 * i + 45)
        for grow, y, mat in ((1.0, -0.12, m["dark"]), (0.8, -0.26, m["green"])):
            heart = []
            for k in range(60):
                t = k / 60 * math.tau
                if abs(t - math.pi) < 0.75:
                    continue  # la pointe, trop aiguë pour son arrondi
                hx = 16 * math.sin(t) ** 3
                hz = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
                hx, hz = hx * 0.0195 * grow, (hz + 17) * 0.0175 * grow - 0.05 + (1 - grow) * 0.3
                heart.append((hx * math.cos(turn) - hz * math.sin(turn), 0.82 + hx * math.sin(turn) + hz * math.cos(turn)))
            plate("Feuille", [heart[::-1]], 0.14, mat, y=y, bevel=0.06)
    ball("Milieu", (0, -0.34, 0.82), (0.31, 0.12, 0.31), m["green"])
    ball("Bouton", (0, -0.46, 0.82), (0.12, 0.07, 0.12), m["gold"])
    shoot(scene, "crown", 0, 0.42, 3.9, 2.1)


def token():
    scene = reset()
    m = palette()
    n = 14
    star = []
    for i in range(n * 8):
        a = i / (n * 8) * math.tau
        r = 0.52 + 0.035 * math.cos(a * n)
        star.append((r * math.cos(a), r * math.sin(a)))
    plate("Piece", [star], 0.16, m["gold"], bevel=0.06)
    circle = [(0.4 * math.cos(i / 64 * math.tau), 0.4 * math.sin(i / 64 * math.tau)) for i in range(64)]
    plate("Coeur", [circle], 0.04, m["orange"], y=-0.14, bevel=0.03)
    tube("Cercle", circle, 0.035, m["gold"], y=-0.17)
    shoot(scene, "token", 0, 0, 1.2, 1.2)


def gem():
    scene = reset()
    mat = material("Verre", "#F4F4F4", 0.12, 0.0, 1.0)
    ball("Lampe", (0, 0, 0), (0.15, 0.09, 0.15), mat)
    shoot(scene, "gem", 0, 0, 0.36, 0.36)


if __name__ == "__main__":  # importé aussi par tools/ui/shop_reels.py
    body()
    crown()
    token()
    gem()
