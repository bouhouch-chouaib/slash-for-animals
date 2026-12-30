# Version du jeu : faces cachées supprimées, une seule texture de 256 px pour tout le décor et les personnages, un
# maillage par pièce rigide (+ un par couleur lumineuse, à passer en Neon). Après kit/professor/titan, même espace de noms.
import math
import re

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

GLOW = ("glow", "glowL", "warn", "hot")
RIGID = (  # premier motif qui correspond ; les pièces d'un même nom bougent ensemble
    ("Titan", r"Head_", "Head"), ("Titan", r"Halo_(in|tooth)", "HaloIn"), ("Titan", r"Halo_", "HaloOut"), ("Titan", r"Sword_", "Sword"),
    ("Titan", r"Arm(L|R)_(pad|emblem|spire)", "Shoulder{0}"), ("Titan", r"Arm(L|R)_(sleeve|ram|brace)", "Upper{0}"),
    ("Titan", r"Arm(L|R)_(elbow|fore|scale)", "Lower{0}"), ("Titan", r"Arm(L|R)_", "Hand{0}"),
    ("Titan", r"Body_(dialGear)", "DialGear"), ("Titan", r"Body_hand(0|1)", "ClockHand{0}"), ("Titan", r"Body_", "Body"),
    ("Arena", r"Debris_gear(\d)", "Gear{0}"), ("Arena", r"Debris_", "Debris"), ("Arena", r"(Cloud|Bolt)_", "{0}"), ("Arena", r"(Warn|Crack)_", "{0}"), ("Arena", r"Floor_", "Floor"),
    ("Shatter", r"([A-Z][a-z]+\d*)_", "{0}"),
    ("Portal", r"(Frame|Face|HandHour|HandMinute|VeilA|VeilB|VeilC)_", "{0}"), ("Panel", r"Board_", "Board"), ("Hat", r"Hat_", "Hat"),
    ("Professor", r"Head_", "Head"), ("Professor", r"(Coat|Collar)", "Coat"), ("Professor", r"Leg(L|R)", "Leg{0}"), ("Professor", r"(Staff|ArmL)", "ArmL"),
    ("Professor", r"(ArmR|HandR|Pad\d|Pad_)", "ArmR"), ("Professor", r".", "Body"),
)


def _dirs(n):
    # Hémisphère +Z, serrée vers la normale
    out = []
    for k in range(n):
        z = math.sqrt(1 - (k + 0.5) / n)
        a = k * 2.39996
        q = math.sqrt(1 - z * z)
        out.append((q * math.cos(a), q * math.sin(a), z))
    return out


def lean(col, reach):
    # Range les objets par pièce, retire les faces que rien ne peut voir, calcule les creux
    group = {}
    for o in bpy.data.collections[col].all_objects:
        base = o.name.split(".")[0]
        for c, pat, to in RIGID:
            m = re.match(pat, base) if c == col else None
            if m:
                group.setdefault(to.format(*m.groups()), []).append(o)
                break
    D, A, out, flipped = _dirs(40), _dirs(14), {}, {}
    for piece, objs in group.items():
        V, F, info = [], [], []
        for o in objs:
            me, b = o.data, len(V)
            V += [v.co.copy() for v in me.vertices]
            tint = me.color_attributes["tint"].data
            sharp = {tuple(sorted(e.vertices)) for e, s in zip(me.edges, me.attributes["sharp_edge"].data) if s.value} if "sharp_edge" in me.attributes else set()
            me.calc_loop_triangles()
            for p in me.loop_triangles:
                # Par triangle : une facette gauche se cacherait elle-même
                f = [b + i for i in p.vertices]
                F.append(f)
                name = me.materials[p.material_index].name.split(".")[0][2:]
                e = [tuple(sorted((p.vertices[i], p.vertices[i - 1]))) for i in range(3)]
                info.append((name, p.normal.copy(), (V[f[0]] + V[f[1]] + V[f[2]]) / 3, sum(tint[i].color[0] for i in p.loops) / 3, {(b + i, b + j) for i, j in e if (i, j) in sharp}))
        tree = BVHTree.FromPolygons(V, F)
        keep = []
        for f, (name, n, c, g, sh) in zip(F, info):
            if n.length < 0.5:
                continue
            x = n.orthogonal().normalized()
            y = n.cross(x)
            pts = [c] + [V[i].lerp(c, 0.12) for i in f]
            seen = lambda d, x=x, y=y, pts=pts: any(tree.ray_cast(p + d * 0.012, x * a + y * b + d * z)[0] is None for a, b, z in D for p in pts)  # noqa: E731
            if not seen(n):
                # Vue seulement par derrière : elle est à l'envers (Roblox n'affiche que l'endroit), on la retourne
                if not seen(-n):
                    continue
                n, f = -n, f[::-1]
                flipped[piece] = flipped.get(piece, 0) + 1
            t = []
            H = [x * a + y * b + n * z for a, b, z in A]
            for i in f:
                p = V[i].lerp(c, 0.08) + n * 0.012
                ao = 1.0 if name in GLOW else sum((lambda h: 1.0 if h is None else h / reach)(tree.ray_cast(p, w, reach)[3]) for w in H) / len(H)
                t.append(min(1.0, max(0.0, 0.76 * (0.25 + 0.75 * ao) * g + 0.35 * (g - 1))))
            keep.append((f, name, t, sh))
        long = max((V[f[i]] - V[f[i - 1]]).length for f, *_ in keep for i in range(len(f)))
        assert long < 14, f"{piece} : une arête de {long:.0f} unités, géométrie éclatée"
        out[piece] = (V, keep)
    print(col, "faces retournées :", flipped)
    return out


def atlas():
    # Une bande par matière : ombre à gauche, couleur au milieu, lumière à droite
    names = [k for k in PAL if k not in GLOW]
    rgb = lambda h: np.array([int(h[k : k + 2], 16) for k in (1, 3, 5)]) / 255  # noqa: E731
    im, row = np.ones((256, 256, 4), np.float32), {}
    h = 256 // len(names)
    for i, k in enumerate(names):
        c = rgb(PAL[k][0])
        d = rgb(PAL[k][1]) if PAL[k][1] else c * np.array([0.58, 0.56, 0.72])
        t = np.linspace(0, 1, 256)[:, None]
        ramp = np.where(t < 0.72, d + (c - d) * (t / 0.72), c + (np.minimum(1, c * 1.22 + 0.05) - c) * ((t - 0.72) / 0.28))
        im[i * h : (i + 1) * h, :, :3] = ramp[None]
        row[k] = (i + 0.5) * h / 256
    return im, row


def pack(name, parts, folder):
    # parts : {"Titan": reach, …} → collection <name>, un objet par pièce et par matière lumineuse
    old = bpy.data.collections.get(name)
    if old:
        for o in list(old.all_objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(old)
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    im, row = atlas()
    img = bpy.data.images.new(name + "Palette", 256, 256)
    img.pixels.foreach_set(im.ravel())
    img.filepath_raw, img.file_format = f"{folder}/{name}Palette.png", "PNG"
    img.save()
    skin = bpy.data.materials.new(name + "Skin")
    skin.use_nodes = True
    p = next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    tx = skin.node_tree.nodes.new("ShaderNodeTexImage")
    tx.image = img
    skin.node_tree.links.new(tx.outputs[0], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.55
    neon = {}
    for k in GLOW:
        if k in PAL:
            m = neon[k] = bpy.data.materials.new(f"{name}_{k}")
            m.use_nodes = True
            q = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            c = tuple((int(PAL[k][0][j : j + 2], 16) / 255) ** 2.2 for j in (1, 3, 5))
            q.inputs["Base Color"].default_value = q.inputs["Emission Color"].default_value = (*c, 1)
            q.inputs["Emission Strength"].default_value = PAL[k][2]
    report = {}
    for part, reach in parts.items():
        for piece, (V, keep) in lean(part, reach).items():
            for kind in ("skin", *GLOW):
                Q = [q for q in keep if (q[1] == kind if kind in GLOW else q[1] not in GLOW)]
                if not Q:
                    continue
                ids = sorted({i for q in Q for i in q[0]})
                at = {i: k for k, i in enumerate(ids)}
                full = f"{part}__{piece}" + ("" if kind == "skin" else f"__{kind}")
                me = bpy.data.meshes.new(full)
                me.from_pydata([V[i] for i in ids], [], [[at[i] for i in q[0]] for q in Q])
                me.materials.append(skin if kind == "skin" else neon[kind])
                uv = me.uv_layers.new(name="UVMap").data
                j = 0
                for f, m, t, _ in Q:
                    for u in t:
                        uv[j].uv = (0.01 + 0.98 * u, row.get(m, 0.5))
                        j += 1
                me.shade_smooth()
                sh = {tuple(sorted((at[a], at[b]))) for q in Q for a, b in q[3] if a in at and b in at}
                for e in me.edges:
                    e.use_edge_sharp = tuple(sorted(e.vertices)) in sh
                o = bpy.data.objects.new(full, me)
                col.objects.link(o)
                report[full] = sum(len(q[0]) - 2 for q in Q)
    return report


def build(folder):
    # Tout refaire dans le Blender de Ropilot (40 s environ), dans un espace de noms neuf :
    #   g = {}
    #   for f in ("kit.py", "professor.py", "titan.py", "export.py"): exec(open(f"{REPO}/tools/sculpt/{f}", encoding="utf-8").read(), g)
    #   print(g["build"](DOSSIER_DES_TEXTURES))
    # puis importer MidnightBoss (échelle 4) et MidnightProfessor (échelle 0,34), et lancer stage.lua dans une place vide.
    LOW[0] = True
    PAL.clear()
    titan()
    arena()
    boss = pack("MidnightBoss", {"Titan": 2.2, "Arena": 2.2}, folder)
    PAL.clear()
    professor()
    man = pack("MidnightProfessor", {"Professor": 1.5}, folder)
    return {"MidnightBoss": (len(boss), sum(boss.values())), "MidnightProfessor": (len(man), sum(man.values()))}
