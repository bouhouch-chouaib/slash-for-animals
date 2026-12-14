# Œufs des animaux en petites briques (doc 07 §C2), demande du 14 déc. 2026 : ronds, aux couleurs et au
# pelage de l'animal, avec ses oreilles, sa crête, ses bois ou sa queue ; chaque œuf est l'animal roulé en boule.
# La coquille est une vraie coque creuse, découpée en éclats qui se détachent un à un pendant l'éclosion :
# les joints suivent les briques, on ne les voit pas avant.
# Dans le Blender de Ropilot (ropilot_blender_run_python) ; un fichier d'œufs par zone, eggs.py (Prairie) d'abord :
#   ns = {"bpy": bpy}
#   for f in ("egg_kit.py", "eggs.py", "savanna_eggs.py", "jungle_eggs.py", "desert_eggs.py", "tundra_eggs.py"):
#       exec(open(rf"<dépôt>/tools/stud/{f}", encoding="utf-8").read(), ns)
#   print(ns["EGGS"]["Chick"]())      # collection « ChickEgg » : Shell, Shard1…Shard9
#   print(ns["import_table"]())       # puis ropilot_blender_import de chaque collection et tools/stud/import-eggs.lua
# Unités : studs, +Z en haut, œuf posé à z = 0, sa face avant (le ventre) vers -Y, sa gauche en +X.
# Tout se raisonne en briques : (i, j, k) entiers, i et j comptés depuis l'axe, k depuis le sol.

import functools
import math

import bmesh
import numpy as np

BRICK = 0.4  # côté d'une brique
LAYERS = 20  # 8 studs de haut (attribut ShellHeight)
RADIUS = 8.7  # plus grand demi-tour, en briques : presque aussi large que haut
BELLY = 0.41  # hauteur du plus large, en part de la hauteur
TILE, PAD = 32, 4  # dessin d'une brique et sa marge dans la texture, en pixels
SHADES = (1.0, 0.95, 1.05)  # trois tons par couleur : les briques ne sont pas toutes pareilles

# Éclats : (angle autour de l'œuf, hauteur de 0 à 1). 0° = devant, positif vers sa gauche. Dans l'ordre où ils
# tombent : répartis sur la face que la caméra voit
SHARDS = [(18, 0.63), (-38, 0.42), (48, 0.36), (-8, 0.22), (-30, 0.8), (70, 0.68), (-78, 0.62), (6, 0.45), (35, 0.88)]
SHARD_SIZE = 3.5  # rayon d'un éclat, en briques

FACES = [
    ((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
    ((-1, 0, 0), [(0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1)]),
    ((0, 1, 0), [(1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1)]),
    ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
    ((0, 0, -1), [(0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)]),
]


def radius(h):
    # Rayon (briques) à la hauteur h (0 à 1) : une boule, un peu plus pointue en haut
    if h < BELLY:
        u = (BELLY - h) / (BELLY + 0.035)
        return RADIUS * (1 - u**2.3) ** (1 / 2.3)
    u = (h - BELLY) / (1 - BELLY + 0.02)
    return RADIUS * (1 - u**1.95) ** (1 / 1.95)


def where(i, j, k):
    # Place d'une brique : angle (0° devant, + vers sa gauche), hauteur de 0 à 1, distance à l'axe
    x, y = i + 0.5, j + 0.5
    return math.degrees(math.atan2(x, -y)), (k + 0.5) / LAYERS, math.hypot(x, y)


@functools.cache
def solid(shrink=0.0):
    cells = set()
    n = int(RADIUS) + 2
    for k in range(LAYERS):
        r = radius((k + 0.5) / LAYERS) - shrink
        for i in range(-n, n):
            for j in range(-n, n):
                if math.hypot(i + 0.5, j + 0.5) <= r:
                    cells.add((i, j, k))
    return cells


def shell():
    # Coque : toute brique dont une voisine est dehors (deux briques d'épaisseur en diagonale, aucun jour)
    cells = solid()
    return {c for c in cells if any((c[0] + a, c[1] + b, c[2] + d) not in cells for a in (-1, 0, 1) for b in (-1, 0, 1) for d in (-1, 0, 1))}


def atlas(name, colors):
    # Une case par couleur et par ton : la brique, son tenon et ses arêtes claires et sombres
    roles = list(colors)
    step = TILE + 2 * PAD
    size = 2 ** math.ceil(math.log2(step * max(len(SHADES), 4)))
    cols = size // step
    px = np.ones((size, size, 4), dtype=np.float32)
    uv = {}
    y, x = np.mgrid[0:step, 0:step].astype(float) + 0.5 - PAD
    x, y = np.clip(x, 0.5, TILE - 0.5) / TILE, np.clip(y, 0.5, TILE - 0.5) / TILE
    for n, (role, tone) in enumerate((r, t) for r in roles for t in range(len(SHADES))):
        h = colors[role]
        c = np.array([int(h[q : q + 2], 16) / 255 for q in (1, 3, 5)]) * SHADES[tone]
        light = np.ones_like(x)
        light[(y > 0.93) | (x < 0.07)] = 1.1  # arête éclairée
        light[(y < 0.07) | (x > 0.93)] = 0.82  # joint dans l'ombre
        d = np.maximum(abs(x - 0.5), abs(y - 0.5))
        stud = d < 0.27
        light[stud] = 1.05
        light[stud & (d > 0.2) & ((y - 0.5) > abs(x - 0.5) - 0.01)] = 1.16
        light[stud & (d > 0.2) & ((y - 0.5) < -abs(x - 0.5) + 0.01)] = 0.84
        tile = np.clip(c[None, None] * light[..., None] + np.maximum(light - 1, 0)[..., None] * 0.35, 0, 1)
        col, row = n % cols, n // cols
        assert (row + 1) * step <= size, "trop de couleurs pour la texture"
        px[row * step : (row + 1) * step, col * step : (col + 1) * step, :3] = tile
        uv[(role, tone)] = ((col * step + PAD) / size, (row * step + PAD) / size, TILE / size)
    old = bpy.data.images.get(name)  # noqa: F821
    if old:
        bpy.data.images.remove(old)  # noqa: F821
    image = bpy.data.images.new(name, size, size)  # noqa: F821
    image.pixels = px.ravel().tolist()
    image.pack()
    return image, uv


def material(name, image):
    mat = bpy.data.materials.new(name)  # noqa: F821
    mat.use_nodes = True
    tree = mat.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.75
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.interpolation = "Closest"
    tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return mat


def mesh(name, cells, uv, mat, col):
    # Les faces à l'air d'un groupe de briques, une case de la texture par face
    bm = bmesh.new()
    layer = bm.loops.layers.uv.new()
    verts = {}
    for (i, j, k), role in sorted(cells.items()):
        u0, v0, s = uv[(role, (i * 7 + j * 13 + k * 5) % 11 % len(SHADES))]
        for (a, b, d), corners in FACES:
            if (i + a, j + b, k + d) in cells:
                continue
            face = []
            for p, q, r in corners:
                at = (i + p, j + q, k + r)
                if at not in verts:
                    verts[at] = bm.verts.new([c * BRICK for c in at])
                face.append(verts[at])
            f = bm.faces.new(face)
            for loop, (p, q) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                loop[layer].uv = (u0 + p * s, v0 + q * s)
    data = bpy.data.meshes.new(name)  # noqa: F821
    bm.to_mesh(data)
    bm.free()
    data.materials.append(mat)
    o = bpy.data.objects.new(name, data)  # noqa: F821
    col.objects.link(o)
    return len(data.polygons) * 2


def groups(cells):
    # Morceaux d'un seul tenant (briques qui se touchent par une face), le plus gros d'abord
    left, out = set(cells), []
    while left:
        todo, group = [left.pop()], set()
        while todo:
            c = todo.pop()
            group.add(c)
            for (a, b, d), _c in FACES:
                q = (c[0] + a, c[1] + b, c[2] + d)
                if q in left:
                    left.remove(q)
                    todo.append(q)
        out.append(group)
    return sorted(out, key=len, reverse=True)


def attach(pieces):
    # Rien ne flotte. D'abord l'œuf entier : un relief isolé est relié au plus proche par quelques briques.
    # Ensuite chaque pièce : un morceau détaché du reste passe à la pièce qu'il touche le plus (il tombe avec elle)
    while True:
        every = {c: p for p, cells in pieces.items() for c in cells}
        parts = groups(every)
        if len(parts) == 1:
            break
        main, small = parts[0], parts[-1]
        a, b = min(((x, y) for x in small for y in main), key=lambda pair: (math.dist(*pair), pair))
        here = list(a)
        for axis in (2, 1, 0):
            while here[axis] != b[axis]:
                here[axis] += 1 if b[axis] > here[axis] else -1
                if tuple(here) not in every:
                    pieces[every[b]][tuple(here)] = pieces[every[a]][a]
    for _ in range(6):
        moved = False
        for name in sorted(pieces):
            for group in groups(pieces[name])[1:]:
                touch = {}
                for i, j, k in group:
                    for (a, b, d), _c in FACES:
                        for other, cells in pieces.items():
                            if other != name and (i + a, j + b, k + d) in cells:
                                touch[other] = touch.get(other, 0) + 1
                to = max(sorted(touch), key=touch.get)
                for c in group:
                    pieces[to][c] = pieces[name].pop(c)
                moved = True
        if not moved:
            break


def egg(animal, colors, paint, extras):
    # `paint(angle, hauteur, i, j, k)` : couleur d'une brique de coquille ; `extras` : {(i, j, k): couleur} en relief.
    # La coquille dedans est crème (couleur « inside »)
    name = animal + "Egg"
    old = bpy.data.collections.get(name)  # noqa: F821
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.collections.remove(old)  # noqa: F821
    col = bpy.data.collections.new(name)  # noqa: F821
    bpy.context.scene.collection.children.link(col)  # noqa: F821
    colors = {"inside": "#FFF6DC", **colors}
    image, uv = atlas(name, colors)
    mat = material(name, image)

    hull = shell()
    full = solid()
    pieces = {"Shell": {}}
    centers = []
    for angle, h in SHARDS:
        t, r = math.radians(angle), radius(h)
        centers.append((math.sin(t) * r, -math.cos(t) * r, h * LAYERS))
    for cell in hull:
        i, j, k = cell
        angle, h, _ = where(i, j, k)
        outside = any((i + a, j + b, k + d) not in full for (a, b, d), _c in FACES)
        role = paint(angle, h, i, j, k) if outside else "inside"
        best, piece = SHARD_SIZE, "Shell"
        for n, (x, y, z) in enumerate(centers):
            d = math.dist((i + 0.5, j + 0.5, k + 0.5), (x, y, z)) + 0.35 * math.sin(i * 2.3 + j * 1.7 + k * 3.1)  # bord irrégulier
            if d < best:
                best, piece = d, f"Shard{n + 1}"
        pieces.setdefault(piece, {})[cell] = role
    for cell, role in extras.items():
        if cell in full:
            continue
        # Un relief tombe avec l'éclat qui le porte, s'il le touche
        near = [p for p, cells in pieces.items() if p != "Shell" and any((cell[0] + a, cell[1] + b, cell[2] + d) in cells for (a, b, d), _c in FACES)]
        pieces[near[0] if near else "Shell"][cell] = role
    attach(pieces)
    tris = {p: mesh(f"{name}_{p}", cells, uv, mat, col) for p, cells in sorted(pieces.items())}
    roles = [r for cells in pieces.values() for r in cells.values() if r != "inside"]
    col["color"] = colors[max(sorted(set(roles)), key=roles.count)]
    return tris, sum(tris.values())


# Reliefs ---------------------------------------------------------------------------------------------

def blocks(*boxes):
    # {(i, j, k): couleur} à partir de boîtes (couleur, (i0, i1), (j0, j1), (k0, k1)), bornes comprises
    out = {}
    for role, (i0, i1), (j0, j1), (k0, k1) in boxes:
        for i in range(i0, i1 + 1):
            for j in range(j0, j1 + 1):
                for k in range(k0, k1 + 1):
                    out[(i, j, k)] = role
    return out


def both(cells):
    # Ajoute le symétrique (i → -1 - i)
    return {**cells, **{(-1 - i, j, k): role for (i, j, k), role in cells.items()}}


def bump(test, role):
    # Une épaisseur de briques posée sur la coquille partout où test(angle, hauteur) est vrai ; `role` : couleur ou
    # fonction (angle, hauteur) → couleur
    full, out = solid(), {}
    for i, j, k in shell():
        for (a, b, d), _c in FACES:
            cell = (i + a, j + b, k + d)
            if cell in full or cell[2] < 0:
                continue
            angle, h, _ = where(*cell)
            if test(angle, h):
                out[cell] = role(angle, h) if callable(role) else role
    return out


# Dessins en lettres ----------------------------------------------------------------------------------
# `rows` : lignes de haut en bas, une lettre par brique (« . » ou espace : vide), `key` : {lettre: couleur}

def sprite(rows, i0, top, depth, key):
    # Vu de face : la première lettre de la première ligne est en (i0, top), sur les rangs j de `depth` (compris)
    out = {}
    for n, row in enumerate(rows):
        for m, c in enumerate(row):
            if c in key:
                for j in range(depth[0], depth[1] + 1):
                    out[(i0 + m, j, top - n)] = key[c]
    return out


def profile(rows, j0, top, width, key):
    # Vu de son côté, l'avant à gauche : la première lettre est en (j0, top), sur les rangs i de `width` (compris)
    out = {}
    for n, row in enumerate(rows):
        for m, c in enumerate(row):
            if c in key:
                for i in range(width[0], width[1] + 1):
                    out[(i, j0 + m, top - n)] = key[c]
    return out


def front(i, k):
    # Rang j de la brique la plus en avant de la coquille (None hors de l'œuf)
    js = [c[1] for c in solid() if c[0] == i and c[2] == k]
    return min(js) if js else None


def stamp(rows, i0, top, key, depth=1):
    # Dessin posé sur le devant, en relief de `depth` briques, qui suit l'arrondi
    out = {}
    for n, row in enumerate(rows):
        for m, c in enumerate(row):
            j = front(i0 + m, top - n) if c in key else None
            if j is not None:
                for d in range(1, depth + 1):
                    out[(i0 + m, j - d, top - n)] = key[c]
    return out


def decal(rows, i0, top, key):
    # Dessin peint à plat sur le devant : {(i, k): couleur}, à lire dans `paint` avec `seen`
    return {(i0 + m, top - n): key[c] for n, row in enumerate(rows) for m, c in enumerate(row) if c in key}


def seen(drawing, i, j, k):
    return drawing.get((i, k)) if j < 0 and math.hypot(i + 0.5, j + 0.5) > abs(i + 0.5) * 1.15 else None


def mirror(rows):
    # Dessin symétrique à partir de sa moitié droite (première lettre : contre l'axe)
    return [row[::-1] + row for row in rows]


def thick(cells, grow=1, role=None):
    # Ajoute des épaisseurs vers l'extérieur
    out = dict(cells)
    for _ in range(grow):
        for (i, j, k), r in list(out.items()):
            for (a, b, _d), _c in FACES[:4]:
                cell = (i + a, j + b, k)
                if cell not in out and where(*cell)[2] > where(i, j, k)[2] + 0.4:
                    out[cell] = role or r
    return out


def ball(center, r, role, squash=1.0):
    # Boule de briques
    x, y, z = center
    n = int(r) + 2
    return {
        (i, j, k): role
        for i in range(int(x) - n, int(x) + n + 1)
        for j in range(int(y) - n, int(y) + n + 1)
        for k in range(max(0, int(z) - n), int(z) + n + 1)
        if math.dist((i + 0.5, j + 0.5, (k + 0.5 - z) / squash + z), (x, y, z)) <= r
    }


def spot(angle, h, places, size):
    # Vrai sur une tache : `places` = [(angle, hauteur)], `size` = rayon en briques (le même des deux côtés)
    return any(math.hypot((abs(angle) - a) * radius(m) * 0.01745, (h - m) * LAYERS) < size for a, m in places)


def wrap(angle, h, start, end, low, high, width, inner=0.0):
    # Queue enroulée : de l'angle `start` (0-360, derrière = 180) à `end` en passant par sa gauche, sa hauteur va de
    # `low` à `high`, demi-largeur `width` (parts de la hauteur). Renvoie l'avancée (0 à 1) ou None
    t = angle % 360
    t = t - 360 if t > start + 20 else t
    if not end < t < start:
        return None
    along = (start - t) / (start - end)
    half = width * (1 if along < 0.8 else math.sqrt(max(0, (1 - along) / 0.2)))
    return along if abs(h - (low + (high - low) * along)) < half - inner else None


def crystal(x, y, base, tall, light, dark, lean=0.0, side=0.0):
    # Cristal dressé : section en carré qui finit en pointe, une face claire et une foncée
    out = {}
    for n in range(tall):
        half = 1 if n < tall * 0.65 else 0
        cx, cy = x + lean * n, y + side * n
        for a in range(-half, 2 if half else 1):
            for b in range(-half, 2 if half else 1):
                out[(round(cx) + a, round(cy) + b, base + n)] = light if a <= 0 else dark
    return out


def import_table(names=None):
    # Table à donner à tools/stud/import-eggs.lua : la boîte de chaque œuf (l'import Roblox pose le centre du
    # dessous de la boîte, pas l'origine) et sa couleur principale
    lines = []
    for name in names or EGGS:  # noqa: F821
        objects = bpy.data.collections[name + "Egg"].objects  # noqa: F821
        points = [v.co for o in objects for v in o.data.vertices]
        low, high = [min(p[a] for p in points) for a in range(3)], [max(p[a] for p in points) for a in range(3)]
        lines.append(f'{name} = {{ {low[0]:.2f}, {high[0]:.2f}, {low[1]:.2f}, {high[1]:.2f}, {low[2]:.2f}, "{bpy.data.collections[name + "Egg"]["color"]}" }},')  # noqa: F821
    return "\n".join(lines)
