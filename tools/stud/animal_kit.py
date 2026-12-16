# Kit commun des animaux et de leurs œufs (doc 03 §4, doc 05 §3), au-dessus du kit stud de Ropilot.
# Dans le Blender de Ropilot (ropilot_blender_run_python), exécuter ce fichier puis celui de la zone dans
# le MÊME espace de noms :
#   ns = {"ropilot": ropilot, "bpy": bpy}
#   for f in ("animal_kit.py", "meadow_animals.py"): exec(open(rf"<dépôt>/tools/stud/{f}", encoding="utf-8").read(), ns)
#   m = ns["BUILDERS"]["Chick"](); m.build(); print(ns["finish"]("Chick"))
#   ns["skins"]("Chick", ns["variants"]("Chick", dossier))   # textures des mutations ; pareil (sans) pour l'œuf
#   ns["rainbow_mask"]("Chick", dossier, variantes)          # calque de l'arc-en-ciel (tools/stud/rainbow-skins.lua)
# Puis importer Chick, ChickEgg et ChickSkins (A_Chick…) et les monter avec tools/stud/rig-animal.lua.
# Unités : studs, +Z en haut, pieds à z = 0, l'animal regarde -Y. Échelle de modélisation : environ
# 4 fois la taille en jeu (un tenon par stud ici), la hauteur finale vient du rang de l'espèce.
# Pièces rigides : le nom de chaque bloc commence par sa pièce, « Head__eyeL » va dans `Head` ; `finish` les
# joint par pièce. Elles tournent autour des pivots de PIVOTS. Gauche / droite = celles de l'animal
# (sa gauche est +X).
# Parties lumineuses : une pièce « <Pièce>Glow<Lettre> » (« HeadGlowA__petal ») forme un mesh à part, d'une
# seule couleur, que rig-animal.lua passe en Neon et soude à <Pièce> ; elle garde sa couleur sous les mutations.

import math
import os

import numpy as np
from mathutils import Vector

STUDS = (1.0, 1.0, "stud")
INK, WHITE = "#0B0E1A", "#FFFFFF"


def new(name, **roles):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821
    m.palette(ink=flat(INK), white=flat(WHITE), **roles)
    return m


def fur(color, **k):
    # Matière à tenons : grain léger, dessus éclairci
    return dict(color=color, noise=0.02, shade=0.1, top=0.06, **k)


def flat(color):
    # Petites pièces lisses : yeux, bec, joues
    return dict(color=color, noise=0.0, shade=0.05, studs=False)


def eyes(m, x, y, z, w=1.2, h=1.5):
    # Yeux encre avec un reflet blanc en haut, du même côté sur les deux (doc 03 §4). y = face du visage
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(w, 0.4, h), at=(s * x, y - 0.1, z), role="ink", chamfer=0.12)
        m.box(f"Head__shine{side}", size=(w * 0.42, 0.2, h * 0.36), at=(s * x - w * 0.2, y - 0.32, z + h * 0.24), role="white")


# Coquille : (bas, hauteur, rayon bas, rayon haut). Haute de 8 studs, large de 5,1 : les fissures du jeu
# (Config/Provisional.Egg) sont calées dessus
SHELL = [(0.0, 1.1, 1.5, 2.3), (1.1, 1.3, 2.3, 2.77), (2.4, 2.0, 2.77, 2.72), (4.4, 1.8, 2.72, 2.1), (6.2, 1.2, 2.1, 1.25), (7.4, 0.6, 1.25, 0.6)]
FACE = math.cos(math.radians(22.5))  # du rayon à la face plate, sur un prisme à 8 côtés


def shell_radius(z):
    for z0, h, a, b in SHELL:
        if z <= z0 + h:
            return a + (b - a) * (z - z0) / h
    return SHELL[-1][3]


def egg(m, low, high, zigzag, spot):
    # Œuf commun : bas et haut de deux couleurs, séparés par une coque en zigzag, avec des taches (spot=None :
    # sans taches, quand un décor en relief les remplace)
    for i, (z0, h, a, b) in enumerate(SHELL):
        m.prism(f"Shell__layer{i}", radius=a, height=h, at=(0, 0, z0 + h / 2), role=low if i < 2 else high, sides=8, turn=22.5, taper=b / a)
    for i in range(8):
        # Une dent de zigzag par face
        t0, t1, t2 = (math.radians(i * 45 - 22.5), math.radians(i * 45), math.radians(i * 45 + 22.5))
        r = 2.77
        a, c = ((math.cos(t) * r, math.sin(t) * r, 2.35) for t in (t0, t2))
        b = (math.cos(t1) * r * FACE, math.sin(t1) * r * FACE, 3.5)
        m.beam(f"Shell__zigA{i}", start=a, end=b, role=zigzag, width=0.5, depth=0.5)
        m.beam(f"Shell__zigB{i}", start=b, end=c, role=zigzag, width=0.5, depth=0.5)
    if spot is None:
        return
    for i, (deg, z, w) in enumerate([(-90, 5.2, 1.0), (-45, 4.4, 0.7), (0, 5.4, 0.9), (45, 4.5, 0.8), (90, 5.2, 1.0), (135, 4.4, 0.7), (180, 5.3, 0.9), (225, 4.6, 0.8),
                                     (-68, 1.5, 0.6), (22, 1.5, 0.7), (112, 1.5, 0.6), (202, 1.5, 0.7)]):
        t = math.radians(deg)
        r = shell_radius(z) * (FACE if deg % 45 == 0 else 0.97)
        lean = math.degrees(math.atan2(shell_radius(z - 0.3) - shell_radius(z + 0.3), 0.6))  # couchée sur la pente
        m.box(f"Shell__spot{i}", size=(w, 0.5, w), at=(math.cos(t) * r, math.sin(t) * r, z), role=spot, chamfer=0.12, rot=(-lean, 0, deg + 90))


def finish(name):
    # Joint les blocs par pièce et renomme : « <Nom>_<Pièce> ». Rend la boîte du modèle (bas, haut)
    col = bpy.data.collections[name]  # noqa: F821
    groups = {}
    for o in [o for o in col.all_objects if o.type == "MESH"]:
        groups.setdefault(o.name.split("__")[0], []).append(o)
    lo, hi = [1e9] * 3, [-1e9] * 3
    for piece, objs in groups.items():
        with bpy.context.temp_override(active_object=objs[0], object=objs[0], selected_objects=objs, selected_editable_objects=objs):  # noqa: F821
            if len(objs) > 1:
                bpy.ops.object.join()  # noqa: F821
        o = objs[0]
        o.name = f"{name}_{piece}"
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            for k in range(3):
                lo[k], hi[k] = min(lo[k], p[k]), max(hi[k], p[k])
    return [round(v, 3) for v in lo], [round(v, 3) for v in hi], sorted(groups)


# Couleurs des mutations (doc 03 §2), du sombre au clair
RAMPS = {
    "Silver": ["#5C6680", "#98A4BA", "#D3DBE8", "#FFFFFF"],
    "Gold": ["#8A4A00", "#D98200", "#FFB90F", "#FFF1A0"],
    "Ruby": ["#5E0524", "#B30C40", "#FF2E63", "#FFB0C4"],
}
# Couleurs qu'un animal garde sous toutes ses mutations (le feu du Loup des flammes bleues), en plus de l'encre et du
# blanc : nom → fonction, des couleurs de l'atlas (0 à 1) au masque de ce qui ne change pas. Rempli par le fichier de la zone
KEEP = {}
# Couleurs très sombres qui prennent quand même la mutation (robe noire) : {nom: fonction(couleurs) -> masque}
FREE = {}
BOWS = ["#FF3B4E", "#FF8A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF"]


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def variants(name, folder):
    # Une texture par mutation, à partir de l'atlas : les yeux gardent leur encre et leur reflet.
    # Métaux et rubis : dégradé sombre → clair + reflets en diagonale ; arc-en-ciel : bandes en diagonale
    col = bpy.data.collections[name]  # noqa: F821
    objs = [o for o in col.all_objects if o.type == "MESH"]
    image = next(n.image for n in objs[0].active_material.node_tree.nodes if n.type == "TEX_IMAGE")
    w, h = image.size
    px = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, 4)
    where = np.zeros((h, w), dtype=np.float32)  # position le long de la diagonale du modèle, en studs
    for o in objs:
        uvs = o.data.uv_layers[0].data
        for poly in o.data.polygons:
            uv = np.array([uvs[i].uv[:] for i in poly.loop_indices])
            at = np.array([(o.matrix_world @ o.data.vertices[v].co)[:] for v in poly.vertices])
            fit, *_ = np.linalg.lstsq(np.c_[uv, np.ones(len(uv))], at @ np.array([0.45, 0.25, 1.0]), rcond=None)
            x0, y0 = np.floor(uv.min(0) * (w, h)).astype(int) - 1
            x1, y1 = np.ceil(uv.max(0) * (w, h)).astype(int) + 1
            x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h)
            gx, gy = np.meshgrid((np.arange(x0, x1) + 0.5) / w, (np.arange(y0, y1) + 0.5) / h)
            where[y0:y1, x0:x1] = gx * fit[0] + gy * fit[1] + fit[2]
    c = px[..., :3]
    lum = c @ np.array([0.3, 0.59, 0.11])
    keep = (c.max(-1) < 0.25) | (c.min(-1) > 0.95)
    if name in KEEP:
        keep |= KEEP[name](c)
    if name in FREE:
        keep &= ~FREE[name](c)
    paths = {}
    for mutation in [*RAMPS, "Rainbow"]:
        if mutation == "Rainbow":
            t = (where / 1.7) % len(BOWS)
            i = t.astype(int) % len(BOWS)
            f = np.clip((t - np.floor(t) - 0.6) / 0.4, 0, 1)[..., None]
            table = np.array([rgb(b) for b in BOWS])
            out = (table[i] * (1 - f) + table[(i + 1) % len(BOWS)] * f) * np.clip(0.55 + lum * 0.55, 0.5, 1.1)[..., None]
        else:
            ramp = np.array([rgb(b) for b in RAMPS[mutation]])
            gloss = np.clip(1 - np.abs((where % 4.2) - 1.0) / 0.55, 0, 1) * 0.16
            v = np.clip(lum + gloss, 0, 1)
            out = np.stack([np.interp(v, [0.15, 0.5, 0.84, 1.0], ramp[:, k]) for k in range(3)], -1)
        result = px.copy()
        result[..., :3] = np.where(keep[..., None], c, np.clip(out, 0, 1))
        new_image = bpy.data.images.new(f"{name}_{mutation}", w, h)  # noqa: F821
        new_image.pixels = result.ravel().tolist()
        path = os.path.join(folder, f"{name}_{mutation}.png")
        new_image.filepath_raw, new_image.file_format = path, "PNG"
        new_image.save()
        paths[mutation] = path
    return paths


def _faces(name, w, h):
    # Rectangle de chaque face dans l'atlas : (y0, y1, x0, x1)
    for o in bpy.data.collections[name].all_objects:  # noqa: F821
        if o.type != "MESH":
            continue
        uvs = o.data.uv_layers[0].data
        for poly in o.data.polygons:
            uv = np.array([uvs[i].uv[:] for i in poly.loop_indices])
            x0, y0 = np.round(uv.min(0) * (w, h)).astype(int)
            x1, y1 = np.round(uv.max(0) * (w, h)).astype(int)
            if x1 > x0 and y1 > y0:
                yield y0, y1, x0, x1


def _furry(name, c, keep):
    # Pelage presque noir ou presque blanc (Panthère, Harfang, Phoque) : son grain passe et repasse la limite de
    # `keep`, qui garderait un pixel sur deux. Ces faces entières prennent l'arc-en-ciel, et les autres du même pelage
    h, w = keep.shape
    faces, tones = list(_faces(name, w, h)), []
    out = np.zeros((h, w), dtype=bool)
    for y0, y1, x0, x1 in faces:
        part = keep[y0:y1, x0:x1]
        if x1 - x0 > 2 and (part[:, 1:] != part[:, :-1]).mean() > 0.02:
            out[y0:y1, x0:x1] = True
            tones.append(np.median(c[y0:y1, x0:x1].reshape(-1, 3), 0))
    for y0, y1, x0, x1 in faces if tones else []:
        block = c[y0:y1, x0:x1].reshape(-1, 3)
        if block.std(0).max() > 0.012 and np.abs(np.array(tones) - np.median(block, 0)).max(1).min() < 0.05:
            out[y0:y1, x0:x1] = True
    return out


def rainbow_mask(name, folder, paths, all_fur=True):
    # Calque de l'arc-en-ciel qui coule (Config/MutationGlow.Flow), posé par-dessus le dégradé : yeux, bandes et
    # contours opaques, relief du pelage en ombres et reflets transparents, rien ailleurs. `paths` : rendu de `variants`.
    # all_fur=False garde blanches (ou noires) les grandes zones à tenons : les bandes du Poisson-clown
    def read(path):
        image = bpy.data.images.load(path)  # noqa: F821
        w, h = image.size
        px = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, 4)
        bpy.data.images.remove(image)  # noqa: F821
        return px

    silver, gold, ruby = (read(paths[m]) for m in ("Silver", "Gold", "Ruby"))
    changed = np.abs(gold[..., :3] - ruby[..., :3]).max(-1) > 0.08  # ce que les mutations recolorent
    lum = silver[..., :3].mean(-1)
    # Pelages au bord du noir ou du blanc : recolorés eux aussi, avec la même échelle de clarté
    part = next(o for o in bpy.data.collections[name].all_objects if o.type == "MESH")  # noqa: F821
    image = next(n.image for n in part.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
    c = np.array(image.pixels[:], dtype=np.float32).reshape(*lum.shape, 4)[..., :3]
    fur_too = _furry(name, c, (c.max(-1) < 0.25) | (c.min(-1) > 0.95)) & ~changed
    ramp = [rgb(b).mean() for b in RAMPS["Silver"]]
    if all_fur:
        lum = np.where(fur_too, np.interp(c @ np.array([0.3, 0.59, 0.11]), [0.15, 0.5, 0.84, 1.0], ramp), lum)
        changed |= fur_too
    k = lum / max(float(np.median(lum[changed])), 0.01)
    out = silver.copy()
    out[..., 3] = 1
    veil = np.maximum(np.clip((1 - k) * 1.1, 0, 0.75), np.clip((k - 1) * 1.6, 0, 0.5))
    # Jamais à moitié opaque : en qualité graphique basse, Roblox rend plein tout ce qui dépasse 0,5, et un pelage
    # sombre redevenait un damier noir
    veil = 0.44 * (1 - np.exp(-veil / 0.44))
    out[changed] = np.stack([*[np.where(k > 1, 1.0, 0.0)] * 3, veil], -1)[changed]
    h, w = out.shape[:2]
    image = bpy.data.images.new(f"{name}_Mask", w, h, alpha=True)  # noqa: F821
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels = out.ravel().tolist()
    path = os.path.join(folder, f"{name}_Mask.png")
    image.filepath_raw, image.file_format = path, "PNG"
    image.save()
    return path


def skins(name, paths):
    # Porte-textures des mutations : une petite pièce de l'animal par texture, « Skin_<Mutation> », à importer
    # sous A_<Id>Skins. Envoyées en simples images, la place refuse de les charger
    cname = name + "Skins"
    old = bpy.data.collections.get(cname)  # noqa: F821
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.collections.remove(old)  # noqa: F821
    col = bpy.data.collections.new(cname)  # noqa: F821
    bpy.context.scene.collection.children.link(col)  # noqa: F821
    src = min((o for o in bpy.data.collections[name].all_objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))  # noqa: F821
    for i, (mutation, path) in enumerate(paths.items()):
        o = src.copy()
        o.data = src.data.copy()
        o.name = f"Skin_{mutation}"
        o.location.x += i * 8
        mat = src.active_material.copy()
        next(n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE").image = bpy.data.images.load(path)  # noqa: F821
        o.data.materials[0] = mat
        col.objects.link(o)
    return cname
