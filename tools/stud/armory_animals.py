import math

from mathutils import Vector

# Bêtes-lames : les trois animaux exclusifs de l'œuf de la boutique (doc 05 §9), avec le kit commun
# tools/stud/animal_kit.py. Une partie de leur corps est une arme. Le même acier pour les trois, et une lumière à
# chacun : braise pour le Sanglier-hache, bleu glacier pour le Faucon-sabre, rouge sang pour l'Ours aux mille épées.
# Ils partagent un seul œuf (armory_eggs.py).

STEEL = dict(
    steel=flat("#AEBBD0"), steelShade=flat("#7F8DA8"), steelDark=flat("#4C566E"), edge=flat("#EEF4FF"),  # noqa: F821
    gold=flat("#F2B533"), goldShade=flat("#B97A1C"), leather=flat("#5A3524"), leatherLight=flat("#8A5636"),  # noqa: F821
)

# Pelage brique et crinière d'éclats ; yeux et cœur des haches couleur de braise (Neon)
AXE_BOAR = dict(
    coat=fur("#9A4E30"), coatShade=fur("#7C3B26"), coatDark=fur("#54281D"), belly=fur("#C98A5C"), snout=fur("#E39A86"),  # noqa: F821
    nostril=flat("#5E2A28"), tusk=flat("#FFF0D2"), tuskShade=flat("#DDBE8E"), mouth=flat("#3A1414"), glow=flat("#FF8A1E"), **STEEL,  # noqa: F821
)

# Dos bleu canard, poitrine crème barrée, bec et bords des lames dorés ; un filet de glace court dans chaque lame (Neon)
SABER_FALCON = dict(
    plume=fur("#1E5C73"), plumeShade=fur("#17485C"), plumeDark=fur("#10303F"), plumeLight=fur("#2F7F98"),  # noqa: F821
    breast=flat("#F3E6CC"), breastShade=flat("#DFCBA6"), bar=flat("#7A5A3C"), skin=flat("#F0B23C"), beakDark=flat("#3A4258"),  # noqa: F821
    glow=flat("#2FD8FF"), **STEEL,  # noqa: F821
)

# Pelage de nuit, mufle et poitrail gris cendre, vieilles cicatrices roses ; les plaies des épées luisent (Neon rouge)
SWORD_BEAR = dict(
    coat=fur("#454A60"), coatShade=fur("#363A4E"), coatDark=fur("#272A3A"), coatLight=fur("#5E6480"), ash=fur("#8C90A6"),  # noqa: F821
    ashLight=fur("#B4B7C8"), scar=flat("#D98A94"), tooth=flat("#FFF4E0"), mouth=flat("#4A1018"), tongue=flat("#C2485A"),  # noqa: F821
    cloth=flat("#C4203A"), clothDark=flat("#8A1228"), wrap=flat("#2B2F42"), glow=flat("#FF1F2E"), **STEEL,  # noqa: F821
)


# La forge ---------------------------------------------------------------------------------------------

def slab(m, name, a, b, role, wide, thick, normal, **k):
    # Plaque de `a` à `b`, large de `wide`, mince dans la direction `normal` : une lame montre toujours son plat
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    turn = axis.to_track_quat("Z", "Y").to_matrix()
    flat_side = Vector(normal) - axis * Vector(normal).dot(axis)
    roll = math.degrees(math.atan2(-flat_side.dot(turn.col[0]), flat_side.dot(turn.col[1])))
    m.beam(name, start=tuple(a), end=tuple(b), role=role, width=wide, depth=thick, roll=roll, **k)


def blade(m, piece, n, base, tip, wide, normal, rib="steelShade", glow=None, edge="edge", body="steel", point=0.24):
    # Une lame : tranchants clairs, cœur plus épais, gorge au milieu (lumineuse si `glow`), pointe
    base, tip = Vector(base), Vector(tip)
    at = lambda u: base + (tip - base) * u  # noqa: E731
    thick = max(wide * 0.16, 0.2)
    slab(m, f"{piece}__{n}edge", base, at(1 - point), edge, wide, thick, normal)
    slab(m, f"{piece}__{n}point", at(1 - point - 0.01), tip, edge, wide * 0.995, thick * 0.98, normal, taper=0.12)
    slab(m, f"{piece}__{n}body", base, at(1 - point * 0.9), body, wide * 0.66, thick * 1.6, normal)
    slab(m, f"{piece}__{n}bodyTip", at(1 - point * 0.92), at(1 - point * 0.2), body, wide * 0.65, thick * 1.55, normal, taper=0.15)
    if glow:
        slab(m, f"{piece}GlowA__{n}line", at(0.06), at(1 - point * 1.1), glow, wide * 0.17, thick * 2.3, normal)
    else:
        slab(m, f"{piece}__{n}rib", at(0.03), at(1 - point * 1.05), rib, wide * 0.2, thick * 2.1, normal)


def hilt(m, piece, n, guard, out, normal, size, style):
    # Garde, poignée et pommeau ; `out` : direction de la poignée (la lame part dans l'autre sens)
    guard, out, normal = Vector(guard), Vector(out).normalized(), Vector(normal)
    side = out.cross(normal).normalized()
    at = lambda d, s=0.0: guard + out * d * size + side * s * size  # noqa: E731
    grip, wrap, metal, dark = {
        "great": ("leather", "leatherLight", "gold", "goldShade"),
        "katana": ("cloth", "wrap", "steelDark", "gold"),
        "knight": ("wrap", "cloth", "steelShade", "steelDark"),
        "dagger": ("leatherLight", "leather", "steelDark", "gold"),
    }[style]
    long = {"great": 2.5, "katana": 2.6, "knight": 2.1, "dagger": 1.5}[style]
    if style == "katana":
        slab(m, f"{piece}__{n}guard", at(-0.14), at(0.2), metal, 1.5 * size, 1.15 * size, normal, chamfer=0.1)
        slab(m, f"{piece}__{n}collar", at(-0.34), at(-0.12), dark, 0.8 * size, 0.5 * size, normal)
    else:
        arm = {"great": 1.75, "knight": 1.35, "dagger": 0.8}[style]
        slab(m, f"{piece}__{n}guard", at(0, -arm), at(0, arm), metal, 0.5 * size, 0.6 * size, normal, chamfer=0.08)
        for s in (-1, 1):
            slab(m, f"{piece}__{n}quillon{s}", at(0.08, s * arm * 0.82), at(-0.62, s * arm * 1.12), metal, 0.46 * size, 0.5 * size, normal, taper=0.6)
        m.box(f"{piece}__{n}gem", size=(0.62 * size,) * 3, at=tuple(at(0)), role=dark, chamfer=0.14 * size)
    slab(m, f"{piece}__{n}grip", at(0.1), at(long), grip, 0.52 * size, 0.46 * size, normal, chamfer=0.06)
    for k in range(3):
        d = 0.45 + k * (long - 0.75) / 2.4
        slab(m, f"{piece}__{n}wrap{k}", at(d), at(d + 0.2), wrap, 0.62 * size, 0.56 * size, normal)
    slab(m, f"{piece}__{n}pommel", at(long - 0.05), at(long + 0.5), metal if style != "katana" else dark, 0.8 * size, 0.7 * size, normal, chamfer=0.14 * size)


def stuck(m, piece, n, entry, out, show, wide, normal, style, size=1.0, notch=False):
    # Épée plantée : `entry` sur la peau, `out` vers la poignée, `show` = longueur de lame visible
    entry, out = Vector(entry), Vector(out).normalized()
    guard = entry + out * show
    deep = entry - out * min(1.6, show * 0.5)
    thick = max(wide * 0.16, 0.2)
    if style == "katana":
        # Lame à un seul tranchant, un peu courbe
        side = out.cross(Vector(normal)).normalized()
        mid = (guard + deep) / 2 + side * wide * 0.22
        for k, (a, b) in enumerate(((guard, mid), (mid, deep))):
            slab(m, f"{piece}__{n}back{k}", a, b, "steelShade", wide, thick * 1.3, normal)
            slab(m, f"{piece}__{n}cut{k}", a - side * wide * 0.36, b - side * wide * 0.36, "edge", wide * 0.42, thick, normal)
    else:
        slab(m, f"{piece}__{n}edge", guard, deep, "edge", wide, thick, normal)
        slab(m, f"{piece}__{n}body", guard, deep, "steel", wide * 0.66, thick * 1.6, normal)
        slab(m, f"{piece}__{n}rib", guard, deep, "steelShade", wide * 0.2, thick * 2.1, normal)
    if notch:
        # Ébréchée : deux entailles sombres sur le tranchant
        side = out.cross(Vector(normal)).normalized()
        for k, u in enumerate((0.35, 0.68)):
            at = entry + out * show * u + side * wide * 0.46 * (1 if k else -1)
            slab(m, f"{piece}__{n}notch{k}", at - out * 0.16, at + out * 0.16, "steelDark", wide * 0.2, thick * 1.2, normal)
    hilt(m, piece, n, guard, out, normal, size, style)


def axe_head(m, piece, at, face, up, size, normal, glow=None):
    # Fer de hache : l'œil contre la défense, la joue qui s'évase, puis un grand tranchant en croissant vers `face`
    at, face, up, normal = Vector(at), Vector(face).normalized(), Vector(up).normalized(), Vector(normal)
    p = lambda f, u: at + (face * f + up * u) * size  # noqa: E731
    slab(m, f"{piece}__axeEye", p(0, -0.95), p(0, 0.95), "steelDark", 1.15 * size, 0.95 * size, normal, chamfer=0.14)
    for s in (-1, 1):
        slab(m, f"{piece}__axeBand{s}", p(0, s * 0.62), p(0, s * 0.86), "gold", 1.3 * size, 1.08 * size, normal)
    slab(m, f"{piece}__axePoll", p(-0.45, 0), p(-1.35, 0), "steelDark", 0.9 * size, 0.7 * size, normal, taper=0.35)
    # La joue : trois rayons qui s'ouvrent
    for k, (u0, u1) in enumerate(((-0.3, -1.25), (0.0, 0.0), (0.3, 1.25))):
        slab(m, f"{piece}__axeCheek{k}", p(0.3, u0), p(2.1, u1), ("steelShade", "steel", "steelShade")[k], 1.25 * size, (0.46, 0.54, 0.46)[k] * size, normal)
    arc = [(1.35, -3.0), (2.15, -1.95), (2.6, -0.75), (2.6, 0.75), (2.15, 1.95), (1.35, 3.0)]
    for k, (a, b) in enumerate(zip(arc, arc[1:])):
        end = k in (0, 4)
        a, b = (b, a) if k == 0 else (a, b)
        grow = 0.06
        a, b = (a[0] - (b[0] - a[0]) * grow, a[1] - (b[1] - a[1]) * grow), (b[0] + (b[0] - a[0]) * grow, b[1] + (b[1] - a[1]) * grow)
        slab(m, f"{piece}__axeBack{k}", p(a[0] - 0.42, a[1] * 0.96), p(b[0] - 0.42, b[1] * 0.96), "steel", 0.95 * size, 0.42 * size, normal, taper=0.3 if end else 1)
        slab(m, f"{piece}__axeEdge{k}", p(*a), p(*b), "edge", 0.62 * size, 0.28 * size, normal, taper=0.25 if end else 1)
    if glow:
        # Trois entailles de braise dans la joue, comme des griffures
        for k, u in enumerate((-0.62, 0.0, 0.62)):
            slab(m, f"{piece}GlowA__cut{k}", p(0.85, u * 0.8 - 0.22), p(2.0 - abs(u) * 0.3, u * 1.5 + 0.22), glow, 0.24 * size, 0.72 * size, normal, taper=0.4)


def vein(m, piece, points, width=0.3, deep=0.25):
    # Fissure lumineuse posée sur la peau
    for k, (a, b) in enumerate(zip(points, points[1:])):
        m.beam(f"{piece}k{k}", start=a, end=b, role="glow", width=width * (1 - 0.12 * k), depth=deep, chamfer=0.03)


def grow_head(m, center, factor):
    # Agrandit la tête, sa mâchoire et ses oreilles autour d'un point du cou
    names = [n for n in m.parts if n.startswith(("Head", "Jaw", "Ear"))]
    m.scale(factor, names)
    for n in names:
        m.parts[n]["at"] = [a + c * (1 - factor) for a, c in zip(m.parts[n]["at"], center)]


SIDES = (("L", 1), ("R", -1))


def axe_boar():
    # Sanglier-hache : court, trapu, tout en épaules, la tête basse prête à charger. Ses défenses sont deux fers de
    # hache ; sa crinière, des éclats de lame ; au bout de sa queue, une petite hache
    m = new("AxeBoar", **AXE_BOAR)  # noqa: F821
    m.box("Body__chest", size=(6.6, 5.4, 6.2), at=(0, -1.6, 6.9), role="coat", chamfer=1.2)
    m.box("Body__hump", size=(5.4, 4.6, 1.8), at=(0, -1.3, 10.1), role="coat", chamfer=0.7)
    m.box("Body__barrel", size=(6.0, 4.6, 5.2), at=(0, 1.9, 6.5), role="coatShade", chamfer=1.1)
    m.box("Body__rump", size=(5.4, 3.4, 4.6), at=(0, 4.4, 6.2), role="coat", chamfer=1.1)
    m.box("Body__belly", size=(4.2, 7.4, 0.8), at=(0, 1.0, 3.9), role="belly", chamfer=0.3)
    m.box("Body__bib", size=(4.4, 0.8, 3.6), at=(0, -4.25, 5.8), role="belly", chamfer=0.35)
    for k, x in enumerate((-1.4, 0, 1.4)):
        m.beam(f"Body__bibTuft{k}", start=(x, -4.4, 4.8), end=(x * 1.1, -4.6, 3.3), role="belly", width=1.1, depth=0.8, taper=0.3)
    m.box("Body__saddle", size=(4.6, 7.6, 0.7), at=(0, 2.2, 8.75), role="coatDark", chamfer=0.25)
    for k, x in enumerate((-1.6, 0, 1.6)):
        m.beam(f"Body__rumpTuft{k}", start=(x, 5.6, 8.0), end=(x * 1.2, 6.9, 5.8), role=("coatDark", "coatShade")[k % 2], width=1.5, depth=0.8, taper=0.3)
    for side, s in SIDES:
        # Poils raides aux épaules et aux flancs
        for k, (y, z, w) in enumerate(((-2.6, 8.6, 1.3), (-0.6, 8.9, 1.4), (1.6, 7.9, 1.2), (3.4, 7.3, 1.1), (-1.7, 6.6, 1.2), (0.6, 6.4, 1.2))):
            m.beam(f"Body__tuft{side}{k}", start=(s * 2.8, y, z), end=(s * 3.75, y + 1.9, z - 1.7), role=("coatDark", "coatShade", "coat")[k % 3], width=0.8, depth=w * 1.35, taper=0.3)
        # Plaque d'acier rivetée à l'épaule, une vieille entaille dessus
        m.box(f"Body__plate{side}", size=(0.5, 3.0, 2.7), at=(s * 3.3, -2.0, 8.0), role="steelShade", chamfer=0.16, rot=(8, 0, 0))
        m.box(f"Body__plateIn{side}", size=(0.62, 2.3, 2.0), at=(s * 3.3, -2.0, 8.0), role="steel", chamfer=0.14, rot=(8, 0, 0))
        for k, (dy, dz) in enumerate(((-1.15, 1.0), (1.15, 1.0), (-1.15, -1.0), (1.15, -1.0))):
            m.box(f"Body__rivet{side}{k}", size=(0.75, 0.36, 0.36), at=(s * 3.3, -2.0 + dy, 8.0 + dz), role="gold", chamfer=0.08)
        m.beam(f"Body__dent{side}", start=(s * 3.64, -2.6, 8.7), end=(s * 3.64, -1.3, 7.3), role="steelDark", width=0.12, depth=0.2)
        # Pattes courtes et épaisses, sabots ferrés
        for P, x, y, z, top in (("F", 2.0, -2.4, 5.6, 2.9), ("B", 1.9, 4.3, 5.2, 2.7)):
            leg = f"Leg{P}{side}__"
            m.box(leg + "thigh", size=(top * 0.9, top, 3.4), at=(s * x, y, z - 0.9), role="coat" if P == "F" else "coatShade", chamfer=0.6)
            m.box(leg + "shin", size=(1.75, 1.9, 2.2), at=(s * x, y - 0.1, 1.9), role="coatDark", chamfer=0.3)
            m.box(leg + "cuff", size=(2.05, 2.2, 0.45), at=(s * x, y - 0.1, 2.5), role="leather", chamfer=0.1)
            m.box(leg + "stud", size=(0.5, 0.3, 0.5), at=(s * x, y - 1.25, 2.5), role="gold", chamfer=0.08)
            for j in (-1, 1):
                m.box(leg + f"hoof{j}", size=(0.95, 2.3, 1.0), at=(s * x + j * 0.52, y - 0.25, 0.5), role="steelDark", chamfer=0.2)
                m.box(leg + f"toe{j}", size=(0.8, 0.5, 0.5), at=(s * x + j * 0.52, y - 1.35, 0.35), role="steel", chamfer=0.1)

    # Crinière : trois rangs d'éclats de lame, de la nuque à la croupe, les plus grands aux épaules
    for k in range(8):
        u = k / 7
        y, z = -3.6 + u * 8.4, 10.6 - 2.6 * max(u - 0.35, 0) ** 1.1 / 0.65
        tall = (1.9, 2.7, 3.2, 3.1, 2.6, 2.1, 1.7, 1.3)[k]
        blade(m, "Body", f"mane{k}", (0, y, z - 0.5), (0, y + tall * 0.75, z + tall), (1.5, 1.7, 1.8, 1.7, 1.6, 1.4, 1.2, 1.0)[k], (1, 0, 0), point=0.5)
        if k < 7:
            for side, s in SIDES:
                slab(m, f"Body__shard{side}{k}", (s * 1.2, y + 0.5, z - 0.6), (s * (2.0 + 0.2 * (k % 2)), y + 0.5 + tall * 0.6, z + tall * 0.62), ("steelShade", "steel")[k % 2], 1.1, 0.3, (1, 0, 0.2), taper=0.15)
                slab(m, f"Body__root{side}{k}", (s * 1.9, y + 0.2, z - 0.9), (s * 2.6, y + 1.3, z + 0.3), "coatDark", 1.2, 0.6, (1, 0, 0), taper=0.3)

    # Tête : un gros coin, front plat, petits yeux de braise sous des arcades lourdes
    hy, hz = -5.6, 6.6
    m.box("Head__skull", size=(5.2, 4.2, 4.6), at=(0, hy, hz), role="coat", chamfer=0.9)
    m.box("Head__crown", size=(3.6, 3.0, 0.8), at=(0, hy + 0.3, hz + 2.4), role="coatDark", chamfer=0.25)
    m.beam("Head__muzzle", start=(0, hy - 1.4, hz - 0.5), end=(0, hy - 4.6, hz - 1.2), role="coatShade", width=3.5, depth=2.9, taper=0.86, chamfer=0.45)
    m.beam("Head__bridge", start=(0, hy - 1.2, hz + 1.75), end=(0, hy - 4.3, hz + 0.3), role="coatDark", width=1.8, depth=0.6, taper=0.8, chamfer=0.15)
    m.box("Head__snout", size=(3.1, 0.9, 2.6), at=(0, hy - 4.95, hz - 1.2), role="snout", chamfer=0.4, rot=(-10, 0, 0))
    m.box("Head__ring", size=(1.5, 0.3, 0.3), at=(0, hy - 5.75, hz - 2.35), role="gold", chamfer=0.08)
    for side, s in SIDES:
        m.box(f"Head__ringArm{side}", size=(0.3, 0.3, 1.0), at=(s * 0.62, hy - 5.6, hz - 1.9), role="gold", chamfer=0.08)
        m.box(f"Head__nostril{side}", size=(0.62, 0.3, 0.95), at=(s * 0.72, hy - 5.38, hz - 1.15), role="nostril", chamfer=0.12, rot=(-10, 0, 0))
        m.box(f"Head__brow{side}", size=(2.1, 0.9, 0.75), at=(s * 1.45, hy - 2.05, hz + 1.55), role="coatDark", chamfer=0.16, rot=(0, -s * 24, 0))
        m.box(f"Head__mask{side}", size=(1.7, 0.4, 1.05), at=(s * 1.6, hy - 2.0, hz + 0.75), role="nostril", chamfer=0.12, rot=(0, -s * 12, 0))
        m.box(f"HeadGlowB__eye{side}", size=(1.15, 0.34, 0.62), at=(s * 1.55, hy - 2.12, hz + 0.78), role="glow", rot=(0, -s * 12, 0))
        for k, (z, e) in enumerate(((1.0, 0.2), (-0.1, -0.7), (-1.2, -1.6))):
            m.beam(f"Head__cheek{side}{k}", start=(s * 2.2, hy + 0.3, hz + z), end=(s * 3.5, hy + 1.7, hz + z + e - 0.2), role=("coatDark", "coatShade", "belly")[k], width=0.8, depth=1.4, taper=0.3)
        # Oreille, la gauche déchirée
        ear = f"Ear{side}__"
        m.beam(ear + "main", start=(s * 1.7, hy + 0.7, hz + 1.9), end=(s * 3.2, hy + 1.3, hz + 4.0), role="coatShade", width=0.7, depth=1.7, taper=0.35, chamfer=0.15)
        m.beam(ear + "inner", start=(s * 1.85, hy + 0.35, hz + 2.1), end=(s * 3.0, hy + 0.95, hz + 3.6), role="snout", width=0.4, depth=0.9, taper=0.35)
        if s > 0:
            m.box(ear + "ringTag", size=(0.6, 0.6, 0.6), at=(3.0, hy + 0.9, hz + 3.1), role="gold", chamfer=0.14)
        # Défense : une racine d'ivoire qui sort de la mâchoire et s'ouvre, cerclée d'or, puis le fer de hache
        a, b, c = Vector((s * 1.5, hy - 3.1, hz - 2.0)), Vector((s * 2.9, hy - 4.1, hz - 1.9)), Vector((s * 4.1, hy - 4.5, hz - 0.6))
        m.beam(f"Axe{side}__root", start=tuple(a), end=tuple(b), role="tuskShade", width=1.15, depth=1.15, chamfer=0.25)
        m.beam(f"Axe{side}__tusk", start=tuple(b - (c - b) * 0.15), end=tuple(c), role="tusk", width=1.0, depth=1.0, chamfer=0.22)
        m.beam(f"Axe{side}__ring", start=tuple(b + (c - b) * 0.3), end=tuple(b + (c - b) * 0.52), role="gold", width=1.25, depth=1.25, chamfer=0.1)
        axe_head(m, f"Axe{side}", (s * 4.35, hy - 4.6, hz + 0.35), (s * 0.95, -1, 0.06), (0, 0, 1), 1.05, (1, s * 0.95, 0), glow="glow")
        m.beam(f"Axe{side}__spike", start=(s * 4.35, hy - 4.6, hz + 1.2), end=(s * 4.5, hy - 4.6, hz + 2.9), role="tusk", width=0.7, depth=0.7, taper=0.15)
        m.beam(f"Head__tooth{side}", start=(s * 0.75, hy - 4.2, hz - 2.4), end=(s * 0.8, hy - 4.5, hz - 1.5), role="tusk", width=0.4, depth=0.4, taper=0.3)
    m.beam("Jaw__bone", start=(0, hy - 0.8, hz - 2.2), end=(0, hy - 4.3, hz - 2.75), role="coatDark", width=2.7, depth=0.9, taper=0.85, chamfer=0.25)
    m.box("Jaw__lip", size=(2.0, 0.6, 0.5), at=(0, hy - 4.35, hz - 2.6), role="snout", chamfer=0.14)
    for k, x in enumerate((-0.8, 0, 0.8)):
        m.beam(f"Jaw__beard{k}", start=(x, hy - 3.2, hz - 2.9), end=(x, hy - 3.0, hz - 4.0), role="belly", width=0.8, depth=0.6, taper=0.3)

    # Queue en tire-bouchon, une petite hache au bout
    pts = [(0, 5.7, 7.4), (0, 6.7, 8.2), (0.2, 7.5, 7.7), (0.2, 8.3, 8.3)]
    for k in range(3):
        m.beam(f"Tail__seg{k}", start=pts[k], end=pts[k + 1], role=("coat", "coatShade", "coatDark")[k], width=0.75, depth=0.75, chamfer=0.16)
    axe_head(m, "Tail", (0.2, 8.5, 8.6), (0, 1, 0.5), (0, -0.5, 1), 0.48, (1, 0, 0))
    return m


def saber_falcon():
    # Faucon-sabre : dressé, buste bombé, il ouvre ses ailes en deux éventails de sabres. Chaque rémige est une lame à
    # tranchant clair, cerclée d'or à la racine, où court un filet de glace ; queue, huppe et serres sont de l'acier
    m = new("SaberFalcon", **SABER_FALCON)  # noqa: F821
    m.box("Body__chest", size=(5.4, 4.6, 5.2), at=(0, -0.6, 8.4), role="plume", chamfer=1.1)
    m.box("Body__back", size=(4.8, 2.6, 5.4), at=(0, 1.3, 7.8), role="plumeShade", chamfer=0.8)
    m.box("Body__hips", size=(4.6, 4.0, 2.8), at=(0, 0.3, 5.4), role="plumeShade", chamfer=0.8)
    # Poitrine crème, plumes en écailles barrées de brun
    m.box("Body__breast", size=(4.6, 1.0, 5.0), at=(0, -2.75, 8.0), role="breast", chamfer=0.45)
    for r, (z, n, w) in enumerate(((9.7, 3, 1.35), (8.6, 4, 1.15), (7.5, 3, 1.35), (6.4, 4, 1.05), (5.5, 3, 1.1))):
        for k in range(n):
            # Plumes en pointe, chaque rang par-dessus celui du dessous
            x = (k - (n - 1) / 2) * w
            y = -3.1 - 0.06 * (4 - r)
            m.beam(f"Body__scale{r}{k}", start=(x, y, z + 0.75), end=(x, y - 0.42, z - 1.05), role="breast" if r % 2 else "breastShade", width=w * 1.04, depth=0.42, taper=(0.3, 0.8))
            for q, s in enumerate((-1, 1)):
                m.beam(f"Body__bar{r}{k}{q}", start=(x + s * w * 0.36, y - 0.36, z + 0.12), end=(x, y - 0.5, z - 0.38), role="bar", width=0.2, depth=0.24)
    # Gorgerin d'acier, une pierre de glace au milieu
    m.box("Body__collar", size=(5.0, 4.4, 0.9), at=(0, -0.6, 11.1), role="steelShade", chamfer=0.3)
    m.box("Body__collarGold", size=(5.15, 4.55, 0.3), at=(0, -0.6, 10.85), role="gold", chamfer=0.08)
    for side, s in SIDES:
        slab(m, f"Body__gorget{side}", (s * 0.2, -3.1, 10.3), (s * 2.5, -2.5, 11.2), "steel", 1.2, 0.5, (0, -1, 0.2), chamfer=0.1)
    m.box("Body__setting", size=(1.3, 0.7, 1.3), at=(0, -3.35, 10.5), role="gold", chamfer=0.25, rot=(0, 45, 0))
    m.box("BodyGlowA__gem", size=(0.8, 0.5, 0.8), at=(0, -3.65, 10.5), role="glow", chamfer=0.12, rot=(0, 45, 0))

    for side, s in SIDES:
        # Culottes de plumes, tarses, serres en crochets d'acier
        leg = f"LegF{side}__"
        m.box(leg + "thigh", size=(2.2, 2.6, 2.6), at=(s * 1.6, -0.1, 4.5), role="plume", chamfer=0.5)
        for k, (x, y) in enumerate(((-0.6, -1.2), (0.5, -1.2), (1.0, 0.1), (0.1, 1.2))):
            m.beam(leg + f"pant{k}", start=(s * (1.6 + x * 0.8), -0.1 + y * 0.8, 4.2), end=(s * (1.6 + x), -0.1 + y, 2.5), role=("breast", "plumeLight")[k % 2], width=1.0, depth=0.6, taper=0.35)
        m.box(leg + "shank", size=(0.95, 1.0, 2.8), at=(s * 1.6, -0.1, 2.2), role="skin", chamfer=0.2)
        m.box(leg + "greave", size=(1.2, 0.5, 1.7), at=(s * 1.6, -0.65, 2.0), role="steel", chamfer=0.14)
        m.box(leg + "greaveBand", size=(1.35, 1.2, 0.3), at=(s * 1.6, -0.25, 2.6), role="gold", chamfer=0.08)
        m.box(leg + "foot", size=(1.6, 1.6, 0.8), at=(s * 1.6, -0.3, 0.75), role="skin", chamfer=0.2)
        for k, (x, y) in enumerate(((-0.75, -1.7), (0.1, -2.0), (0.95, -1.7), (0.1, 1.5))):
            a, b = Vector((s * (1.6 + x * 0.5), -0.3 + y * 0.35, 0.7)), Vector((s * (1.6 + x * 1.1), -0.3 + y, 0.62))
            m.beam(leg + f"toe{k}", start=tuple(a), end=tuple(b), role="skin", width=0.62, depth=0.62, chamfer=0.12)
            c = b + (b - a).normalized() * 0.75
            m.beam(leg + f"claw{k}", start=tuple(b - (b - a) * 0.12 + Vector((0, 0, 0.08))), end=(c.x, c.y, 0.5), role="steelShade", width=0.5, depth=0.66)
            d = b + (b - a).normalized() * 1.35
            m.beam(leg + f"hook{k}", start=(c.x, c.y, 0.6), end=(d.x, d.y, 0.02), role="edge", width=0.42, depth=0.5, taper=0.2)

    # Tête : capuchon sombre, joues crème à moustache noire, arcades d'acier, gros bec crochu
    hy, hz = -1.1, 13.4
    m.box("Head__skull", size=(4.2, 4.0, 3.8), at=(0, hy, hz), role="plume", chamfer=0.9)
    m.box("Head__neck", size=(3.8, 3.4, 1.6), at=(0, hy + 0.4, hz - 1.9), role="plumeShade", chamfer=0.4)
    m.box("Head__face", size=(3.2, 0.8, 2.0), at=(0, hy - 1.85, hz - 0.75), role="breast", chamfer=0.3)
    m.box("Head__helm", size=(3.5, 3.6, 0.8), at=(0, hy + 0.1, hz + 1.85), role="steelShade", chamfer=0.3)
    m.beam("Head__helmRidge", start=(0, hy - 2.1, hz + 1.5), end=(0, hy + 1.9, hz + 2.35), role="gold", width=0.6, depth=0.6, chamfer=0.14)
    for side, s in SIDES:
        slab(m, f"Head__brow{side}", (s * 0.35, hy - 2.25, hz + 0.75), (s * 2.35, hy - 1.75, hz + 1.75), "steel", 0.85, 0.75, (0, 0, 1), chamfer=0.12)
        m.box(f"Head__socket{side}", size=(1.4, 0.4, 1.15), at=(s * 1.2, hy - 2.0, hz + 0.3), role="plumeDark", chamfer=0.14, rot=(0, -s * 16, 0))
        m.box(f"HeadGlowA__eye{side}", size=(1.0, 0.32, 0.6), at=(s * 1.2, hy - 2.16, hz + 0.34), role="glow", rot=(0, -s * 16, 0))
        m.beam(f"Head__stripe{side}", start=(s * 1.55, hy - 2.1, hz - 0.1), end=(s * 1.75, hy - 1.9, hz - 1.9), role="plumeDark", width=0.8, depth=0.5, taper=0.4)
        for k, (z, l) in enumerate(((0.6, 2.2), (-0.4, 1.9), (-1.3, 1.5))):
            m.beam(f"Head__ruff{side}{k}", start=(s * 1.7, hy + 0.4, hz + z), end=(s * 2.8, hy + 0.4 + l, hz + z - 0.5), role=("plumeLight", "plume", "plumeShade")[k], width=0.6, depth=1.1, taper=0.3)
    m.beam("Head__beak", start=(0, hy - 1.8, hz - 0.15), end=(0, hy - 3.5, hz - 0.35), role="skin", width=1.6, depth=1.4, taper=0.8, chamfer=0.25)
    m.beam("Head__beakTop", start=(0, hy - 1.8, hz + 0.5), end=(0, hy - 3.55, hz + 0.2), role="steelShade", width=1.1, depth=0.5, taper=0.8, chamfer=0.1)
    m.beam("Head__hook", start=(0, hy - 3.3, hz - 0.2), end=(0, hy - 3.9, hz - 1.75), role="steelDark", width=1.05, depth=1.0, taper=0.3, chamfer=0.1)
    m.beam("Jaw__beak", start=(0, hy - 1.7, hz - 1.15), end=(0, hy - 3.05, hz - 1.3), role="skin", width=1.2, depth=0.5, taper=0.7, chamfer=0.1)
    # Huppe : cinq lames couchées vers l'arrière
    for k, (x, l, up) in enumerate(((0, 4.2, 2.2), (0.95, 3.4, 1.7), (-0.95, 3.4, 1.7), (1.7, 2.6, 1.0), (-1.7, 2.6, 1.0))):
        blade(m, "Head", f"crest{k}", (x, hy + 0.9, hz + 1.7 - abs(x) * 0.25), (x * 1.6, hy + 0.9 + l, hz + 1.7 + up), 0.95 - abs(x) * 0.12, (1, 0, 0), point=0.4)

    # Ailes : un bras de plumes, une épaulière, puis des lames. Le bras porte les courtes (Wing), la main l'éventail
    for side, s in SIDES:
        fl = lambda p: (s * p[0], p[1], p[2])  # noqa: E731, B023
        pt = lambda a, b, u: tuple(a[q] + (b[q] - a[q]) * u for q in range(3))  # noqa: E731
        root, wrist = (2.2, 0.7, 10.0), (6.6, 1.5, 13.4)
        W, T = f"Wing{side}", f"WingTip{side}"
        m.beam(f"{W}__arm", start=fl(root), end=fl(wrist), role="plume", width=1.7, depth=2.0, chamfer=0.4)
        m.beam(f"{W}__armTop", start=fl((2.8, 0.5, 11.3)), end=fl((6.5, 1.3, 14.2)), role="steelShade", width=1.3, depth=0.7, chamfer=0.16)
        m.box(f"{W}__pauldron", size=(2.2, 2.6, 1.7), at=fl((3.2, 0.5, 11.0)), role="steel", chamfer=0.4, rot=(0, -s * 36, 0))
        m.box(f"{W}__pauldronRim", size=(2.35, 2.75, 0.35), at=fl((3.35, 0.5, 10.5)), role="gold", chamfer=0.1, rot=(0, -s * 36, 0))
        for k, (u, ex, ez, w) in enumerate(((0.12, 4.0, 4.6, 1.25), (0.34, 5.7, 4.5, 1.35), (0.56, 7.4, 4.9, 1.4), (0.78, 9.0, 5.7, 1.45))):
            a = pt(root, wrist, u)
            a, b = (a[0], 1.5 + 0.16 * k, a[2] - 0.3), (ex, 2.2 + 0.16 * k, ez)
            blade(m, W, f"cut{k}", fl(pt(a, b, 0.22)), fl(b), w, (0, 1, 0), glow="glow" if k % 2 else None)
            slab(m, f"{W}__root{k}", fl(a), fl(pt(a, b, 0.32)), "plumeLight" if k % 2 else "plume", w * 0.95, 0.6, (0, 1, 0), chamfer=0.14)
            slab(m, f"{W}__band{k}", fl(pt(a, b, 0.27)), fl(pt(a, b, 0.34)), "gold", w * 1.1, 0.7, (0, 1, 0))
            slab(m, f"{W}__cover{k}", fl((a[0], 0.75, a[2])), fl((a[0] + 0.7, 1.0, a[2] - 2.1)), ("plumeLight", "plumeShade")[k % 2], 1.6, 0.5, (0, 1, 0), taper=0.55, chamfer=0.14)
        m.box(f"{T}__wrist", size=(2.1, 2.0, 2.1), at=fl(wrist), role="steelShade", chamfer=0.5)
        m.box(f"{T}__boss", size=(1.2, 0.6, 1.2), at=fl((6.6, 0.45, 13.4)), role="gold", chamfer=0.25, rot=(0, 45, 0))
        m.box(f"{T}GlowB__bossGem", size=(0.7, 0.4, 0.7), at=fl((6.6, 0.15, 13.4)), role="glow", chamfer=0.1, rot=(0, 45, 0))
        for k in range(7):
            t = math.radians(82 - k * 21)
            long = (8.2, 8.8, 9.0, 8.8, 8.2, 7.4, 6.6)[k]
            d = (math.cos(t), math.sin(t))
            y = 1.4 + 0.2 * k
            ray = lambda r: fl((6.6 + d[0] * r, y + r * 0.04, 13.4 + d[1] * r))  # noqa: E731, B023
            blade(m, T, f"saber{k}", ray(2.0), ray(long), 1.65, (0, 1, 0), glow="glow", point=0.3)
            slab(m, f"{T}__sleeve{k}", ray(0.5), ray(2.7), "plume" if k % 2 else "plumeLight", 1.3, 0.66, (0, 1, 0), chamfer=0.16)
            slab(m, f"{T}__band{k}", ray(2.45), ray(2.85), "gold", 1.85, 0.78, (0, 1, 0), chamfer=0.06)
    # Queue : cinq lames en éventail, vers l'arrière et le bas
    m.box("Tail__root", size=(3.0, 1.8, 1.6), at=(0, 2.2, 5.4), role="plumeShade", chamfer=0.4)
    for k in range(5):
        x = k - 2
        a, b = (x * 0.55, 2.4, 5.4 + 0.12 * (k % 2)), (x * 1.75, 7.6 - abs(x) * 0.5, 2.0 + abs(x) * 0.15)
        blade(m, "Tail", f"vane{k}", pt(a, b, 0.2), b, 1.45, (0, 0.5, 1), glow="glow" if x == 0 else None)
        slab(m, f"Tail__plume{k}", a, pt(a, b, 0.34), ("plume", "plumeLight")[k % 2], 1.3, 0.6, (0, 0.5, 1), chamfer=0.14)
        slab(m, f"Tail__band{k}", pt(a, b, 0.3), pt(a, b, 0.36), "gold", 1.55, 0.7, (0, 0.5, 1))
    return m


# Épées qu'il peut faire jaillir de son dos (pièces à part) : entrée, direction de la poignée, lame visible, largeur,
# plat tourné vers, style, taille
RISING = [
    ((0.0, 0.6, 13.2), (0.0, 0.34, 1.0), 4.4, 1.7, (1, 0.0, 0), "great", 1.25),
    ((2.2, -1.0, 12.8), (0.42, 0.1, 1.0), 3.3, 1.15, (0.5, 1, 0), "katana", 1.0),
    ((-2.2, -0.6, 12.8), (-0.46, 0.16, 1.0), 3.5, 1.35, (-0.4, 1, 0), "knight", 1.1),
    ((1.8, 3.6, 11.0), (0.34, 0.62, 1.0), 3.6, 1.3, (1, -0.3, 0), "knight", 1.05),
    ((-1.7, 3.8, 11.0), (-0.36, 0.66, 1.0), 3.4, 1.1, (1, 0.3, 0), "katana", 1.0),
]
# Celles qui restent plantées
PLANTED = [
    ((0.0, -2.8, 13.0), (0.0, -0.1, 1.0), 2.2, 0.9, (1, 0, 0), "dagger", 0.95),
    ((3.4, 1.0, 11.3), (0.9, 0.2, 0.75), 2.6, 1.0, (0, 1, -0.3), "dagger", 1.0),
    ((-3.4, 1.4, 11.3), (-0.95, 0.25, 0.7), 2.8, 1.1, (0, 1, 0.3), "great", 0.85),
    ((3.6, -2.6, 10.9), (0.95, -0.15, 0.6), 2.2, 0.95, (0, 1, 0.2), "knight", 0.85),
    ((-3.6, -2.4, 10.8), (-0.95, -0.1, 0.62), 2.3, 0.9, (0, 1, 0.2), "katana", 0.85),
    ((0.0, 6.2, 9.8), (0.08, 0.95, 0.8), 2.8, 1.15, (1, 0, 0), "great", 0.9),
    ((3.5, 4.8, 8.6), (0.95, 0.5, 0.45), 2.0, 0.9, (0, 0.4, 1), "dagger", 0.9),
    ((-3.5, 5.0, 8.6), (-0.9, 0.55, 0.45), 2.2, 0.95, (0, 0.4, 1), "knight", 0.8),
    ((1.2, -3.2, 12.8), (0.3, -0.25, 1.0), 2.6, 1.0, (1, 0.4, 0), "great", 0.9),
    ((-1.3, -3.0, 12.8), (-0.35, -0.2, 1.0), 2.9, 0.95, (1, -0.4, 0), "katana", 0.95),
    ((2.9, 1.2, 12.2), (0.75, 0.35, 0.9), 3.1, 1.15, (0.2, 1, -0.2), "great", 0.95),
    ((-2.9, 1.6, 12.2), (-0.75, 0.4, 0.95), 3.0, 1.05, (-0.2, 1, 0.2), "katana", 0.95),
    ((0.6, 4.6, 10.6), (0.12, 0.75, 1.0), 2.5, 0.9, (1, 0, 0), "dagger", 1.0),
    ((-1.4, 6.0, 10.0), (-0.3, 0.9, 0.7), 2.4, 0.95, (1, 0.2, 0), "knight", 0.85),
]


def sword_bear():
    # Ours aux mille épées : un colosse balafré que toutes les lames du monde n'ont pas arrêté. Dix-neuf épées plantées
    # dans le dos comme une crinière, la peau fendue de rouge autour ; un œil barré d'une cicatrice, la gueule ouverte
    m = new("ThousandSwordBear", **SWORD_BEAR)  # noqa: F821
    m.box("Body__chest", size=(8.6, 6.6, 7.6), at=(0, -2.0, 8.7), role="coat", chamfer=1.5)
    m.box("Body__hump", size=(7.0, 6.2, 2.6), at=(0, -0.9, 12.1), role="coat", chamfer=1.0)
    m.box("Body__barrel", size=(7.8, 5.2, 6.6), at=(0, 2.2, 8.0), role="coatShade", chamfer=1.4)
    m.box("Body__rump", size=(7.4, 4.6, 6.0), at=(0, 5.0, 7.4), role="coat", chamfer=1.5)
    m.box("Body__belly", size=(5.4, 8.6, 0.9), at=(0, 1.2, 4.6), role="coatDark", chamfer=0.35)
    m.box("Body__bib", size=(5.4, 0.9, 4.6), at=(0, -5.0, 7.4), role="ash", chamfer=0.45)
    for k, x in enumerate((-1.9, -0.65, 0.65, 1.9)):
        m.beam(f"Body__bibTuft{k}", start=(x, -5.2, 6.2), end=(x * 1.05, -5.5, 4.0), role=("ash", "ashLight")[k % 2], width=1.2, depth=0.9, taper=0.3)
        m.beam(f"Body__bibTop{k}", start=(x, -5.2, 8.6), end=(x * 1.1, -5.7, 6.9), role=("ashLight", "ash")[k % 2], width=1.2, depth=0.8, taper=0.35)
    m.box("Body__stub", size=(1.8, 1.4, 1.6), at=(0, 7.5, 8.4), role="coatDark", chamfer=0.45)
    for side, s in SIDES:
        # Toison : de grosses mèches en rangs, plus sombres vers le bas ; la lumière des plaies passe entre elles
        for r, (z, x, tone) in enumerate(((11.6, 3.5, "coatLight"), (9.4, 4.15, "coat"), (7.0, 4.15, "coatShade"))):
            for k, y in enumerate((-4.4, -2.1, 2.5, 6.0) if r else (-3.0, -0.4, 2.0)):
                m.beam(f"Body__fur{side}{r}{k}", start=(s * (x - 0.5), y, z), end=(s * (x + 0.45), y + 1.5, z - 2.6), role=tone, width=0.9, depth=2.2, taper=0.3, chamfer=0.14)
        # Crinière autour du cou : deux couronnes de mèches couchées vers l'arrière
        for r, (y, z0, reach) in enumerate(((-5.6, 10.3, 3.3), (-4.2, 10.4, 3.7))):
            for k, deg in enumerate((78, 45, 12, -22, -52)):
                a = math.radians(deg)
                c, e = math.cos(a), math.sin(a)
                m.beam(f"Body__mane{side}{r}{k}", start=(s * c * (reach - 0.9), y, z0 + e * (reach - 1.0)), end=(s * c * (reach + 0.8), y + 2.3, z0 + e * (reach + 0.5) - 0.5),
                       role=("coatLight", "coatDark")[r] if deg > -20 else "ash", width=2.1, depth=0.9, taper=0.35, chamfer=0.16)
    for k, (x, z) in enumerate(((-2.3, 9.2), (-0.8, 9.6), (0.8, 9.6), (2.3, 9.2), (-1.6, 7.0), (0, 7.2), (1.6, 7.0))):
        m.beam(f"Body__rumpFur{k}", start=(x, 7.0, z), end=(x * 1.15, 8.0, z - 2.5), role=("coatShade", "coatDark")[k % 2], width=1.7, depth=0.9, taper=0.35, chamfer=0.14)
    # Les plaies : des fissures rouges qui courent sur le dos et les flancs, autour des lames
    for n, (x, y) in enumerate(((0, 0.6), (2.2, -1.0), (-2.2, -0.6))):
        for q, deg in enumerate((20, 140, 260)):
            t = math.radians(deg + n * 37)
            a = (x + math.cos(t) * 0.4, y + math.sin(t) * 0.4, 13.42)
            b = (x + math.cos(t + 0.3) * 1.3, y + math.sin(t + 0.3) * 1.3, 13.42)
            if abs(b[0]) < 2.9:
                vein(m, f"BodyGlowA__top{n}{q}", [a, b], 0.32, 0.3)
    for side, s in SIDES:
        for n, pts in enumerate((
            [(3.75, -3.9, 10.6), (4.5, -3.3, 9.5), (4.62, -3.9, 8.4), (4.62, -3.1, 7.3)],
            [(4.1, 0.6, 10.6), (4.36, 1.4, 9.4), (4.36, 0.7, 8.3), (4.25, 1.6, 7.1)],
            [(4.2, 4.6, 8.9), (4.5, 4.0, 7.7), (4.4, 4.9, 6.6)],
        )):
            vein(m, f"BodyGlowA__flank{side}{n}", [(s * x, y, z) for x, y, z in pts], 0.42, 0.4)

    for side, s in SIDES:
        # Pattes avant : énormes, brassard d'acier cabossé sanglé de cuir, griffes en lames
        F = f"LegF{side}__"
        m.beam(F + "shoulder", start=(s * 3.2, -2.6, 9.6), end=(s * 3.3, -3.0, 4.6), role="coat", width=3.3, depth=3.9, taper=0.9, chamfer=0.8)
        m.beam(F + "arm", start=(s * 3.3, -3.0, 5.2), end=(s * 3.3, -3.2, 1.0), role="coatShade", width=2.9, depth=3.1, chamfer=0.5)
        for k, (y, z) in enumerate(((-4.4, 6.2), (-3.2, 5.9), (-2.0, 6.1))):
            m.beam(F + f"tuft{k}", start=(s * 4.6, y, z + 0.8), end=(s * 5.1, y + 0.5, z - 0.9), role=("coatLight", "coat")[k % 2], width=0.6, depth=1.3, taper=0.35)
        m.box(F + "bracer", size=(3.3, 3.5, 2.0), at=(s * 3.3, -3.15, 3.2), role="steelShade", chamfer=0.35)
        m.box(F + "bracerFront", size=(2.2, 0.6, 1.8), at=(s * 3.3, -4.95, 3.2), role="steel", chamfer=0.16)
        for k, z in enumerate((2.35, 4.05)):
            m.box(F + f"rim{k}", size=(3.5, 3.7, 0.32), at=(s * 3.3, -3.15, z), role="gold", chamfer=0.1)
        m.beam(F + "spike0", start=(s * 3.3, -5.1, 3.5), end=(s * 3.3, -6.4, 4.1), role="edge", width=0.7, depth=0.7, taper=0.15)
        m.beam(F + "spike1", start=(s * 4.8, -3.15, 3.3), end=(s * 6.1, -3.15, 3.9), role="edge", width=0.7, depth=0.7, taper=0.15)
        m.box(F + "paw", size=(3.5, 4.0, 1.5), at=(s * 3.3, -3.7, 0.78), role="coatDark", chamfer=0.45)
        for j in range(4):
            x = s * 3.3 + (j - 1.5) * 0.86
            m.box(F + f"toe{j}", size=(0.8, 0.9, 0.95), at=(x, -5.5, 0.62), role="coat", chamfer=0.2)
            slab(m, F + f"claw{j}", (x, -5.6, 0.85), (x * 1.01, -7.5, 0.1), "edge", 0.7, 0.36, (1, 0, 0), taper=0.15)
            slab(m, F + f"clawBack{j}", (x, -5.6, 1.05), (x, -6.7, 0.65), "steelShade", 0.5, 0.46, (1, 0, 0), taper=0.4)
        # Pattes arrière
        B = f"LegB{side}__"
        m.beam(B + "thigh", start=(s * 2.8, 5.0, 7.6), end=(s * 3.0, 4.5, 3.4), role="coat", width=3.0, depth=4.0, taper=0.82, chamfer=0.75)
        m.beam(B + "shank", start=(s * 3.0, 4.6, 4.0), end=(s * 3.0, 4.7, 0.9), role="coatShade", width=2.5, depth=2.8, chamfer=0.45)
        m.box(B + "paw", size=(2.9, 3.6, 1.3), at=(s * 3.0, 4.1, 0.68), role="coatDark", chamfer=0.4)
        m.box(B + "strap", size=(2.75, 3.0, 0.5), at=(s * 3.0, 4.65, 2.5), role="leather", chamfer=0.12)
        m.box(B + "buckle", size=(0.9, 0.4, 0.8), at=(s * 3.0, 3.05, 2.5), role="gold", chamfer=0.12)
        for j in range(3):
            x = s * 3.0 + (j - 1) * 0.85
            slab(m, B + f"claw{j}", (x, 2.5, 0.75), (x, 1.1, 0.08), "edge", 0.6, 0.34, (1, 0, 0), taper=0.18)

    # Encolure et tête basse : crâne massif, petites oreilles rondes, mufle cendré, gueule qui gronde
    m.beam("Body__neck", start=(0, -3.6, 10.6), end=(0, -7.0, 10.2), role="coat", width=6.0, depth=5.6, taper=0.9, chamfer=1.1)
    hy, hz = -8.4, 10.0
    m.box("Head__skull", size=(5.6, 4.6, 4.8), at=(0, hy, hz), role="coat", chamfer=1.1)
    m.box("Head__forehead", size=(3.8, 2.4, 0.9), at=(0, hy - 0.9, hz + 2.3), role="coatLight", chamfer=0.3)
    m.beam("Head__muzzle", start=(0, hy - 1.8, hz - 0.5), end=(0, hy - 4.5, hz - 0.75), role="ash", width=3.3, depth=2.0, taper=0.86, chamfer=0.4)
    m.beam("Head__bridge", start=(0, hy - 1.6, hz + 0.95), end=(0, hy - 4.3, hz + 0.3), role="coatShade", width=1.7, depth=0.7, taper=0.8, chamfer=0.16)
    m.box("Head__nose", size=(1.9, 0.9, 1.1), at=(0, hy - 4.6, hz - 0.15), role="coatDark", chamfer=0.28)
    m.box("Head__gum", size=(2.5, 2.7, 0.3), at=(0, hy - 3.1, hz - 1.6), role="mouth")
    for side, s in SIDES:
        m.box(f"Head__brow{side}", size=(2.4, 1.0, 0.85), at=(s * 1.45, hy - 2.2, hz + 1.45), role="coatDark", chamfer=0.18, rot=(0, -s * 24, 0))
        m.box(f"Head__socket{side}", size=(1.9, 0.5, 1.2), at=(s * 1.5, hy - 2.2, hz + 0.62), role="wrap", chamfer=0.14, rot=(0, -s * 14, 0))
        m.box(f"HeadGlowA__eye{side}", size=(1.35, 0.34, 0.68), at=(s * 1.5, hy - 2.42, hz + 0.66), role="glow", rot=(0, -s * 14, 0))
        for k, (z, e) in enumerate(((1.3, 0.1), (0.0, -0.6), (-1.3, -1.3))):
            m.beam(f"Head__cheek{side}{k}", start=(s * 2.4, hy - 0.2, hz + z), end=(s * 3.9, hy + 1.2, hz + z + e - 0.3), role=("coatLight", "ash", "ashLight")[k], width=0.9, depth=1.7, taper=0.3)
        for k, (x, y, l) in enumerate(((1.15, 4.1, 1.5), (1.3, 3.1, 0.8), (1.35, 2.3, 0.7))):
            m.beam(f"Head__fang{side}{k}", start=(s * x, hy - y, hz - 1.3), end=(s * x, hy - y - 0.1, hz - 1.45 - l), role="tooth", width=(0.65, 0.45, 0.45)[k], depth=(0.65, 0.45, 0.45)[k], taper=0.2)
        ear = f"Ear{side}__"
        m.box(ear + "main", size=(1.8, 1.0, 1.8), at=(s * 2.2, hy + 0.7, hz + 2.8), role="coatShade", chamfer=0.45, rot=(0, s * 18, 0))
        m.box(ear + "inner", size=(1.0, 0.4, 1.0), at=(s * 2.2, hy + 0.15, hz + 2.75), role="ash", chamfer=0.2, rot=(0, s * 18, 0))
    # Cicatrices : une en travers de l'œil gauche, trois griffures sur le mufle
    m.beam("Head__scarA", start=(0.7, hy - 2.72, hz + 2.1), end=(1.55, hy - 2.78, hz + 1.1), role="scar", width=0.34, depth=0.3)
    m.beam("Head__scarB", start=(1.75, hy - 2.5, hz + 0.25), end=(2.1, hy - 2.35, hz - 0.8), role="scar", width=0.34, depth=0.36)
    for k in range(3):
        m.beam(f"Head__scratch{k}", start=(-1.5, hy - 2.6 - k * 0.55, hz + 0.35 - k * 0.08), end=(-1.62, hy - 2.9 - k * 0.55, hz - 0.9 - k * 0.05), role="scar", width=0.22, depth=0.26)
    m.beam("Jaw__bone", start=(0, hy - 0.9, hz - 2.4), end=(0, hy - 4.1, hz - 3.2), role="ash", width=2.9, depth=1.0, taper=0.85, chamfer=0.28)
    m.beam("Jaw__tongue", start=(0, hy - 1.4, hz - 1.95), end=(0, hy - 3.9, hz - 2.6), role="tongue", width=1.5, depth=0.4, taper=0.8, chamfer=0.12)
    for side, s in SIDES:
        m.beam(f"Jaw__fang{side}", start=(s * 0.95, hy - 3.8, hz - 2.8), end=(s * 0.95, hy - 3.95, hz - 1.6), role="tooth", width=0.55, depth=0.55, taper=0.2)
        m.beam(f"Jaw__tooth{side}", start=(s * 1.1, hy - 2.9, hz - 2.5), end=(s * 1.1, hy - 2.95, hz - 1.9), role="tooth", width=0.38, depth=0.38, taper=0.3)
        m.beam(f"Jaw__beard{side}", start=(s * 0.7, hy - 2.6, hz - 3.1), end=(s * 0.8, hy - 2.4, hz - 4.6), role="ashLight", width=1.2, depth=0.8, taper=0.3)

    grow_head(m, (0, -7.0, 10.0), 1.16)
    for n, (entry, out, show, wide, normal, style, size) in enumerate(PLANTED):
        stuck(m, "Body", f"sword{n}", entry, out, show, wide, normal, style, size, notch=n % 3 == 1)
    for n, (entry, out, show, wide, normal, style, size) in enumerate(RISING):
        stuck(m, f"Sword{n + 1}", "s", entry, out, show, wide, normal, style, size, notch=n in (0, 3))
    # Étoffe déchirée nouée à la grande épée : deux pans qui claquent
    top = Vector(RISING[0][0]) + Vector(RISING[0][1]).normalized() * (RISING[0][2] + 0.9)
    for k, (dx, dz, w) in enumerate(((0.7, -1.5, 1.0), (-0.5, -0.9, 0.8))):
        a, b = top, top + Vector((dx, 1.9, dz * 0.5))
        c = b + Vector((-dx * 0.6, 1.8, dz))
        slab(m, f"Sword1__cloth{k}a", a, b, "cloth", w, 0.2, (0.3, 0.2, 1))
        slab(m, f"Sword1__cloth{k}b", b - (c - b) * 0.08, c, ("clothDark", "cloth")[k], w * 0.95, 0.2, (0.3, 0.6, 1), taper=0.35)
    m.box("Sword1__knot", size=(0.95, 0.95, 0.7), at=tuple(top), role="clothDark", chamfer=0.16)
    return m


# Pelage de nuit : il prend la mutation, en gardant les creux les plus noirs (doc 11 §5)
FREE["ThousandSwordBear"] = lambda c: c.max(-1) > 0.14  # noqa: F821

BUILDERS = {"AxeBoar": axe_boar, "SaberFalcon": saber_falcon, "ThousandSwordBear": sword_bear}

PIVOTS = {
    "AxeBoar": {
        "Body": (0, 0.6, 6.2), "Head": (0, -3.8, 7.2), "Jaw": (0, -6.2, 4.6), "EarL": (1.8, -4.9, 8.6), "EarR": (-1.8, -4.9, 8.6),
        "AxeL": (1.6, -8.6, 4.7), "AxeR": (-1.6, -8.6, 4.7), "Tail": (0, 5.7, 7.4),
        "LegFL": (2.0, -2.4, 5.8), "LegFR": (-2.0, -2.4, 5.8), "LegBL": (1.9, 4.3, 5.4), "LegBR": (-1.9, 4.3, 5.4),
    },
    "SaberFalcon": {
        "Body": (0, 0.2, 5.6), "Head": (0, -0.6, 11.4), "Jaw": (0, -2.6, 12.3), "WingL": (2.2, 0.7, 10.0), "WingR": (-2.2, 0.7, 10.0),
        "WingTipL": (6.6, 1.5, 13.4), "WingTipR": (-6.6, 1.5, 13.4), "Tail": (0, 2.0, 5.5), "LegFL": (1.6, -0.1, 5.0), "LegFR": (-1.6, -0.1, 5.0),
    },
    "ThousandSwordBear": {
        "Body": (0, 3.6, 7.4), "Head": (0, -6.2, 10.4), "Jaw": (0, -9.2, 7.8), "EarL": (2.0, -7.7, 12.2), "EarR": (-2.0, -7.7, 12.2),
        "LegFL": (3.2, -2.6, 9.0), "LegFR": (-3.2, -2.6, 9.0), "LegBL": (2.9, 4.9, 7.2), "LegBR": (-2.9, 4.9, 7.2),
        **{f"Sword{n + 1}": sword[0] for n, sword in enumerate(RISING)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "AxeBoar": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "AxeL": "Head", "AxeR": "Head"},
    "SaberFalcon": {"Jaw": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "ThousandSwordBear": {"Jaw": "Head", "EarL": "Head", "EarR": "Head"},
}

# Le même œuf pour les trois (armory_eggs.py, lu par tools/animals/atelier.py)
EGG_OF = {name: "Blade" for name in BUILDERS}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
