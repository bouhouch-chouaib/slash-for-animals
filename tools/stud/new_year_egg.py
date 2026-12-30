# L'Œuf 2027 (doc 14 §4), demande de Chouaib du 30 déc. 2026 : « divin », en briques comme les autres œufs du jeu, sans les
# couleurs du titan, avec une aura à lui. Kit tools/stud/egg_kit.py, à lancer après eggs.py ; import par import-eggs.lua.
# Un œuf d'or lumineux, serré dans deux grandes ailes blanches repliées ; « 2027 » en blanc sur le devant.
# L'aura est à part (collection « NewYearAura », même repère que l'œuf) : elle tourne et flotte autour, sans jamais tomber avec
# un éclat. Nimbus : la rosace de rayons derrière lui. Halo : l'auréole au-dessus. Medal : un médaillon de la roue des
# six animaux, à l'éclosion.
from mathutils import Matrix

NEW_YEAR = {
    "light": "#FFF6B8", "glow": "#FFE066", "gold": "#FFC526", "amber": "#F79A12", "deep": "#FFB31F",
    "wing": "#FFFFFF", "feather": "#E9F1FF", "wingShade": "#C9DBFF", "white": "#FFFFFF",
}
DIGITS = {"2": ["aaa", "..a", "aaa", "a..", "aaa"], "0": ["aaa", "a.a", "a.a", "a.a", "aaa"], "7": ["aaa", "..a", "..a", ".a.", ".a."]}


def new_year():
    year = [".".join(DIGITS[d][row] for d in "2027") for row in range(5)]
    star = ["...a...", "...a...", "..aaa..", "aaaaaaa", "..aaa..", "...a...", "...a..."]
    written = {(-8 + m, 10 - n) for n, row in enumerate(year) for m, c in enumerate(row) if c == "a"}

    def edge(h):
        # Bord avant de l'aile : elle s'ouvre sur l'année et se referme sous l'œuf, plume contre plume
        k = h * LAYERS  # noqa: F821
        if k < 5:
            return 14 + 50 * (max(k, 0) / 5) ** 1.5
        return 64 + 1.2 * (k - 5) + max(0, k - 13) ** 2 * 1.1

    def on_wing(angle, h):
        return edge(h) < abs(angle) < 172 and h < 0.93

    def plume(angle, h):
        # Rangs de plumes en écailles : bout ombré, liseré d'or au bord de l'aile
        a, k = abs(angle), h * LAYERS  # noqa: F821
        if a - edge(h) < 7:
            return "gold"
        slant = k + (a - 60) * 0.045
        row = int(slant // 3)
        turn = (a / 15 + (row % 2) * 0.5) % 1
        if slant % 3 < 1:
            return "wingShade"
        return "feather" if turn < 0.22 else "wing"

    def paint(angle, h, i, j, k):
        if j < 0 and abs(angle) < 75 and any((i + a, k + b) in written for a in (-1, 0, 1) for b in (-1, 0)):
            return "amber"  # ombre portée des chiffres
        # Dégradé d'or : il s'éclaire vers le haut, une brique sur trois mêle deux étages
        level = k + (0.9 if (i * 7 + j * 13) % 3 == 0 else 0)
        return "deep" if level < 1.5 else "gold" if level < 12 else "glow" if level < 16 else "light"

    wings = bump(on_wing, plume)  # noqa: F821
    # Trois plumes dépassent de chaque côté et partent vers l'arrière
    rows = [
        ".....gg",
        "...wwwg",
        ".wwwww.",
        "wwwss..",
        "ww..ggg",
        "wwwwwwg",
        "wwwwww.",
        "wwsss..",
        "ww.ggg.",
        "wwwwwg.",
        "wwwww..",
        ".sss...",
    ]
    tips = {}
    for n, row in enumerate(rows):
        for m, c in enumerate(row):
            for d in range(2):
                if c != ".":
                    tips[(7 + m, 1 + m // 2 + d, 18 - n)] = {"w": "wing", "g": "gold", "s": "wingShade"}[c]
    crown = blocks(("gold", (-2, 1), (-2, 1), (20, 20)), ("light", (-1, 0), (-1, 0), (21, 22)))  # noqa: F821
    badge = {**stamp(star, -4, 18, {"a": "white"}), **stamp(year, -8, 10, {"a": "white"}, depth=2)}  # noqa: F821
    return egg("NewYear", NEW_YEAR, paint, {**wings, **both(tips), **crown, **badge})  # noqa: F821


def ringed(name, bricks, uv, mat, col):
    # Des briques tournées une à une : (matrice, couleur, côtés en briques), réunies en une seule pièce
    out = bmesh.new()  # noqa: F821
    for n, (place, role, size) in enumerate(bricks):
        cells = {(i, j, k): role for i in range(size[0]) for j in range(size[1]) for k in range(size[2])}
        mesh("_brick", cells, uv, mat, col)  # noqa: F821
        o = bpy.data.objects["_brick"]  # noqa: F821
        o.data.transform(place @ Matrix.Translation([-s * BRICK / 2 for s in size]))  # noqa: F821
        out.from_mesh(o.data)
        data = o.data
        bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.meshes.remove(data)  # noqa: F821
    data = bpy.data.meshes.new(name)  # noqa: F821
    out.to_mesh(data)
    out.free()
    data.materials.append(mat)
    col.objects.link(bpy.data.objects.new(name, data))  # noqa: F821
    return len(data.polygons) * 2


def new_year_aura():
    name = "NewYearAura"
    old = bpy.data.collections.get(name)  # noqa: F821
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.collections.remove(old)  # noqa: F821
    col = bpy.data.collections.new(name)  # noqa: F821
    bpy.context.scene.collection.children.link(col)  # noqa: F821
    image, uv = atlas(name, NEW_YEAR)  # noqa: F821
    mat = material(name, image)  # noqa: F821
    turn = lambda n, many, axis: Matrix.Rotation(2 * math.pi * n / many, 4, axis)  # noqa: E731, F821
    middle = Matrix.Translation((0, 2.4, 4.4))
    at = lambda n, many, r: middle @ turn(n, many, "Y") @ Matrix.Translation((0, 0, r))  # noqa: E731
    rays = [(at(n, 36, 5.7), "gold", (2, 1, 2)) for n in range(36)]
    for n in range(24):
        # Trois longueurs ; chaque rayon s'affine d'une brique à l'autre
        long = 8 if n % 6 == 0 else 5 if n % 2 == 0 else 3
        for q in range(long):
            wide = max(0.35, 1 - q / long)
            rays.append((at(n, 24, 6.75 + q * 0.42) @ Matrix.Diagonal((wide * (2 if n % 2 == 0 else 1.2), 1, 1, 1)), "light" if q < long - 1 else "gold", (1, 1, 1)))
    tilt = Matrix.Translation((0, 0.2, 10.6)) @ Matrix.Rotation(math.radians(-12), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Y")  # noqa: F821
    halo = [(tilt @ turn(n, 22, "Z") @ Matrix.Translation((0, 2.7, 0)), "glow" if n % 2 else "light", (2, 2, 1)) for n in range(22)]
    halo += [(tilt @ turn(n, 4, "Z") @ Matrix.Translation((0, 2.7, 0.35)), "light", (1, 1, 2)) for n in range(4)]
    # Médaillon de la roue des animaux 2027 : un disque clair cerclé d'or, posé loin de l'œuf (import à part)
    side = Matrix.Translation((30, 0, 4.4))
    medal = [(side @ turn(n, 20, "Y") @ Matrix.Translation((0, 0, 2.1)), "gold" if n % 5 else "light", (2, 2, 1)) for n in range(20)]
    medal += [(side @ Matrix.Translation((i * BRICK, 0.1, q * BRICK)), "white", (1, 1, 1)) for i in range(-5, 6) for q in range(-5, 6) if math.hypot(i, q) < 5]  # noqa: F821
    return [ringed(f"NewYearAura_{n}", b, uv, mat, col) for n, b in (("Nimbus", rays), ("Halo", halo), ("Medal", medal))]


def year_star():
    # Étoile à cinq branches, bombée : elle tourne autour de la tête du joueur sonné. Collection « NewYearStar », échelle 1
    name = "NewYearStar"
    old = bpy.data.collections.get(name)  # noqa: F821
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o)  # noqa: F821
        bpy.data.collections.remove(old)  # noqa: F821
    col = bpy.data.collections.new(name)  # noqa: F821
    bpy.context.scene.collection.children.link(col)  # noqa: F821
    b = bmesh.new()  # noqa: F821
    arm = lambda k: 1 if k % 2 == 0 else 0.5  # noqa: E731
    rim = [b.verts.new((arm(k) * math.sin(k * math.pi / 5), 0, arm(k) * math.cos(k * math.pi / 5))) for k in range(10)]
    for y in (-0.38, 0.38):
        tip = b.verts.new((0, y, 0))
        for k in range(10):
            b.faces.new((rim[k], rim[(k + 1) % 10], tip))
    bmesh.ops.recalc_face_normals(b, faces=b.faces)  # noqa: F821
    mesh = bpy.data.meshes.new(name)  # noqa: F821
    b.to_mesh(mesh)
    b.free()
    mat = bpy.data.materials.new(name)  # noqa: F821
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (1, 0.68, 0.07, 1)
    mesh.materials.append(mat)
    col.objects.link(bpy.data.objects.new("NewYearStar_Star", mesh))  # noqa: F821


EGGS.update({"NewYear": new_year})  # noqa: F821
