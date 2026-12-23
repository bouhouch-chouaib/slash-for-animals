# Atelier des animaux, côté Blender (doc 11) : modéliser, montrer et exporter un LOT d'animaux en peu d'appels.
# Dans le Blender de Ropilot (ropilot_blender_run_python, timeout 400) :
#   REPO = r"<dépôt>"; exec(open(REPO + "/tools/animals/atelier.py", encoding="utf-8").read(), globals())
#   zone("japan")                          # relit animal_kit, egg_kit et les fichiers de la zone
#   make("Tengu")                          # construit l'animal, contrôle les pièces qui flottent, rend ses mesures
#   preview({"Tengu": [POSE, POSE]})       # planche du lot : angles, œuf, 4 mutations, poses marquantes
#   export("Tengu", "Autre")               # après accord : textures, calque, œufs et plan pour studio.lua
# `preview` et les planches remplissent la collection « Close » : la rendre avec ropilot_blender_render
# (items ["Close"], style clean, yaw 0, pitch 10, lens 130, padding 0.02), puis ouvrir l'image UNE fois.
# Une pose : { pièce: (tangage, lacet, roulis, x, y, z) }, repère de Config/AnimalAnims.

import contextlib
import io
import json
import math
import os

import bmesh
from mathutils import Matrix, Vector

_docs = os.path.join(os.path.dirname(REPO), "Ropilot")  # noqa: F821
OUT = os.path.join(_docs if os.path.isdir(_docs) else os.path.expanduser("~/Documents/Ropilot"), "Blender", "animaux")
os.makedirs(OUT, exist_ok=True)
# Pièces posées au sol plutôt que tenues par le corps : la même liste que ON_ROOT de tools/stud/rig-animal.lua
ON_ROOT = lambda p: p in ("Body", "Orb", "Ledge") or p.startswith("Leg")  # noqa: E731
BOXES = {}
BACKDROP = {"ground": (0.35, 0.6, 0.25, 1)}


def _source(name):
    return open(f"{REPO}/tools/stud/{name}", encoding="utf-8").read()  # noqa: F821


def zone(name):
    # Deux espaces de noms, comme le demandent les deux kits
    global ZONE, ns, eg
    ZONE, ns, eg = name, {"ropilot": ropilot, "bpy": bpy}, {"bpy": bpy}  # noqa: F821
    for f in dict.fromkeys(("animal_kit.py", "meadow_animals.py", f"{name}_animals.py")):
        exec(_source(f), ns)
    for f in dict.fromkeys(("egg_kit.py", "eggs.py", "eggs.py" if name == "meadow" else f"{name}_eggs.py")):
        if os.path.exists(f"{REPO}/tools/stud/{f}"):  # noqa: F821
            exec(_source(f), eg)


def meshes(name):
    return [o for o in bpy.data.collections[name].all_objects if o.type == "MESH"]  # noqa: F821


def piece_of(o):
    return o.name.split("_")[1].split(".")[0].split("Glow")[0]


def wipe(name):
    col = bpy.data.collections.get(name)  # noqa: F821
    if col:
        for o in list(col.all_objects):
            bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.collections.remove(col)  # noqa: F821


def egg_of(name):
    # Nom de son œuf : le sien, ou celui qu'il partage (EGG_OF du fichier de la zone : les animaux mystère)
    return ns.get("EGG_OF", {}).get(name, name)


def glaze(name):
    # Verre (GLASS du fichier de la zone) : la pièce perd ses faces à plat, cachées dedans, et devient transparente
    piece, clear = ns.get("GLASS", {}).get(name, (None, 0))
    for o in meshes(name) if piece else []:
        if o.name.split("_")[1].split(".")[0] == piece:
            b = bmesh.new()
            b.from_mesh(o.data)
            bmesh.ops.delete(b, geom=[f for f in b.faces if abs(f.normal.z) > 0.98], context="FACES")
            b.to_mesh(o.data)
            b.free()
            mat = o.active_material.copy()
            next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 1 - clear
            if hasattr(mat, "surface_render_method"):
                mat.surface_render_method = "BLENDED"
            o.data.materials[0] = mat


def make(name, egg=True, height=None):
    # Reconstruit l'animal et son œuf. `height` (studs en jeu) : annonce sa largeur et sa longueur en jeu
    zone(ZONE)
    wipe(name)
    wipe(egg_of(name) + "Egg")
    text = io.StringIO()
    with contextlib.redirect_stdout(text):
        ns["BUILDERS"][name]().build()
        ropilot.check_model(collection=name)  # noqa: F821
        low, high, pieces = BOXES[name] = ns["finish"](name)
        glaze(name)
        if egg:
            eg["EGGS"][egg_of(name)]()
    floats = [line.strip() for line in text.getvalue().splitlines() if "FLOAT" in line]
    print(f"{name} : boîte {low} {high}, long {(high[1] - low[1]) / high[2]:.2f}, {len(floats)} pièce(s) qui flottent")
    print("\n".join(floats)[:900])
    k = (height or 0) / high[2]
    if height:
        wide, long = (high[0] - low[0]) * k, (high[1] - low[1]) * k
        print(f"  en jeu : {wide:.1f} de large, {long:.1f} de long" + ("  !! plus de 18 studs" if long > 18 else ""))
    known = {p.split("Glow")[0] for p in pieces}
    if known != set(ns["PIVOTS"][name]):
        print("  !! PIVOTS et pièces ne vont pas ensemble :", known ^ set(ns["PIVOTS"][name]))
    print("  points :", sum(len(o.data.vertices) for o in meshes(name)), " pièces :", " ".join(pieces))


# ------------------------------------------------------------------ poses
M3 = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender → repère du jeu


def six(k):
    return tuple(k) + (0,) * (6 - len(k))


def turned(pitch, yaw, roll):
    r = Matrix.Rotation(math.radians(yaw), 3, "Y") @ Matrix.Rotation(math.radians(pitch), 3, "X") @ Matrix.Rotation(math.radians(roll), 3, "Z")
    return M3.transposed() @ r @ M3


def solver(name, pose):
    # Rend une fonction pièce → matrice, exactement comme Shared/AnimalRig monte les articulations
    pivots, parents, tall = ns["PIVOTS"][name], ns.get("PARENTS", {}).get(name, {}), BOXES[name][1][2]
    root, done = Vector(six(pose.get("Root", ()))[3:]) * tall, {}

    def mat(p):
        if p not in done:
            k, at = six(pose.get(p, ())), Vector(pivots[p])
            off = Vector(k[3:]) * tall + (root if ON_ROOT(p) else Vector())
            local = Matrix.Translation(at + M3.transposed() @ off) @ turned(*k[:3]).to_4x4() @ Matrix.Translation(-at)
            done[p] = local if ON_ROOT(p) else mat(parents.get(p, "Body")) @ local
        return done[p]

    return mat


# ------------------------------------------------------------------ planches
def sheet():
    wipe("Close")
    col = bpy.data.collections.new("Close")  # noqa: F821
    bpy.context.scene.collection.children.link(col)  # noqa: F821
    return col


def copies(name, turn=0, scale=1, pose=None, texture=None):
    # Copies de l'animal (tourné, posé, sous une mutation) ajoutées à « Close »
    col, out = bpy.data.collections["Close"], []  # noqa: F821
    base = Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)
    mat = solver(name, pose) if pose else None
    image = bpy.data.images.load(texture, check_existing=True) if texture else None  # noqa: F821
    if image:
        image.reload()  # sinon un deuxième `preview` montre les mutations du modèle d'avant
    for o in meshes(name):
        c = o.copy()
        c.matrix_world = base @ (mat(piece_of(o)) if mat else Matrix()) @ o.matrix_world
        if image and "Glow" not in o.name:
            c.data = o.data.copy()
            for i, slot in enumerate(c.data.materials):
                new = slot.copy()
                for node in new.node_tree.nodes:
                    if node.type == "TEX_IMAGE":
                        node.image = image
                c.data.materials[i] = new
        col.objects.link(c)
        out.append(c)
    return out


def span(objs):
    pts = [o.matrix_world @ Vector(b) for o in objs for b in o.bound_box]
    return min(p.x for p in pts), max(p.x for p in pts), min(p.z for p in pts), max(p.z for p in pts)


def move(objs, x, z):
    for o in objs:
        o.matrix_world = Matrix.Translation((x, 0, z)) @ o.matrix_world


def ground_at(x, z, width, depth=40):
    # Sol vert : montre ce qui s'enfonce ou flotte
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, 0, z - 0.15))  # noqa: F821
    o = bpy.context.object  # noqa: F821
    o.scale = (width, depth, 0.3)
    for c in list(o.users_collection):
        c.objects.unlink(o)
    bpy.data.collections["Close"].objects.link(o)  # noqa: F821
    m = bpy.data.materials.get("AtelierSol") or bpy.data.materials.new("AtelierSol")  # noqa: F821
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = BACKDROP["ground"]
    o.data.materials.append(m)


def rows(lines, gap=3, air=3):
    # Range des groupes d'objets côte à côte, une ligne sous l'autre ; chaque ligne garde son sol
    z = 0.0
    for line in lines:
        spans = [span(g) for g in line]
        top = max(s[3] for s in spans)
        z -= top
        x = 0.0
        for g, s in zip(line, spans):
            move(g, x - s[0], z)
            x += s[1] - s[0] + gap
        z -= air


def preview(lot, scale=0.78):
    # Une planche pour tout le lot. lot = { Id: [poses marquantes] } ; chaque Id doit être passé par `make`
    sheet()
    lines = []
    for name, poses in lot.items():
        skins = ns["variants"](name, OUT)
        tall = BOXES[name][1][2]
        k = 14 / tall  # toutes les lignes à la même hauteur, quelle que soit l'échelle de modélisation
        line = [copies(name, t, k) for t in (0, -38, -90, 145)]
        if bpy.data.collections.get(egg_of(name) + "Egg"):  # noqa: F821
            line.append(egg_copies(name, -28, k * tall / 10.5))
        lines.append(line)
        lines.append([copies(name, -35, k * scale, texture=t) for t in skins.values()] + [copies(name, -40, k * scale, pose=p) for p in poses])
    rows(lines)


def egg_copies(name, turn, scale):
    col, out = bpy.data.collections["Close"], []  # noqa: F821
    for o in meshes(egg_of(name) + "Egg"):
        c = o.copy()
        c.matrix_world = Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4) @ o.matrix_world
        col.objects.link(c)
        out.append(c)
    return out


# ------------------------------------------------------------------ envoi
def main_color(o):
    # Couleur la plus étendue d'une pièce : celle de ses éclats, et de ses lumières
    image = next(n.image for n in o.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
    w, h = image.size
    if image.name not in main_color.cache:
        main_color.cache[image.name] = list(image.pixels)
    px, uvs, found = main_color.cache[image.name], o.data.uv_layers[0].data, {}
    for poly in o.data.polygons:
        u = sum(uvs[i].uv[0] for i in poly.loop_indices) / poly.loop_total
        v = sum(uvs[i].uv[1] for i in poly.loop_indices) / poly.loop_total
        i = (min(int(v * h), h - 1) * w + min(int(u * w), w - 1)) * 4
        c = px[i : i + 3]
        group = found.setdefault(tuple(round(x * 10) for x in c), [0, 0, 0, 0])
        for n, x in enumerate((1, *c)):
            group[n] += x * poly.area
    best = max(found.values())
    return "#" + "".join(f"{round(min(max(x / best[0], 0), 1) * 255):02X}" for x in best[1:])


main_color.cache = {}


def export(*names):
    # Textures, calques et plan (.studio-push/animals.json, lu par studio.lua). À lancer APRÈS l'accord sur la préview.
    # La couleur Neon réglée en jeu se note dans NEON = { Id: "#RRGGBB" } du fichier de la zone
    folder = f"{REPO}/.studio-push"  # noqa: F821
    os.makedirs(folder, exist_ok=True)
    main_color.cache.clear()
    plan, imports, masks = {}, [], []
    for name in names:
        paths = ns["variants"](name, OUT)
        masks.append(ns["rainbow_mask"](name, OUT, paths).replace("\\", "/"))
        ns["skins"](name, paths)
        low, high, _ = BOXES[name]
        neon = ns.get("NEON", {}).get(name)
        colors = {o.name.split("_")[1].split(".")[0]: main_color(o) for o in meshes(name)}
        colors = {p: neon if neon and "Glow" in p else c for p, c in colors.items()}
        shell = egg_of(name) + "Egg"
        egg = None  # sans œuf à lui : les animaux des cadeaux de Noël
        if shell in bpy.data.collections:  # noqa: F821
            points = [v.co for o in meshes(shell) for v in o.data.vertices]
            box = [f(p[a] for p in points) for a in range(3) for f in (min, max)]
            egg = [round(v, 2) for v in box[:5]] + [bpy.data.collections[shell]["color"]]  # noqa: F821
        plan[name] = dict(
            Low=low, High=high, Pivots={p: list(v) for p, v in ns["PIVOTS"][name].items()}, Parents=ns.get("PARENTS", {}).get(name, {}),
            Colors=colors,
        )
        if egg:
            plan[name].update(Egg=egg, EggId=egg_of(name))
        if name in ns.get("GLASS", {}):
            plan[name]["Glass"] = dict([ns["GLASS"][name]])
        imports += [(name, f"A_{name}"), (name + "Skins", f"A_{name}Skins")] + ([(shell, shell)] if egg else [])
    json.dump(plan, open(folder + "/animals.json", "w", encoding="utf-8"), ensure_ascii=False)
    bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/{'-'.join(names)}.blend", copy=True)  # noqa: F821
    print("À importer (ropilot_blender_import, collection → nom, positions écartées de 60 à x=0, y=300, z=200) :")
    print("\n".join(f"  {a} → {b}" for a, b in dict.fromkeys(imports)))
    print("Calques à envoyer (ropilot_blender_upload_images) :\n  " + "\n  ".join(masks))
