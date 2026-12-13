# Mannequins 27 à 38, deux par biome du Repaire des pirates au Paradis (doc 05 §7), au kit stud.
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/dummies_epic.py", encoding="utf-8").read()); m = BUILDERS["KrakenLord"]()
# Unités : studs, +Z en haut, le mannequin regarde -Y, pied à z = 0.
# Plus spectaculaires que les 26 premiers : silhouettes vivantes (tentacules, ailes, plusieurs têtes),
# grande pièce dans le dos, plusieurs pièces animées. Une pièce dont le nom commence par « spa_ », « spb_ »
# ou « spc_ » appartient à un groupe qui tourne : finish() en fait un mesh à part (Config/Dummies.Spinners).
# Aucune œuvre existante, aucun symbole religieux, rien de macabre.

import math

INK = "#1A1420"


# --- Aides -------------------------------------------------------------------------------------------------------


def R(color, **k):  # matière à tenons
    k.setdefault("noise", 0.025)
    k.setdefault("shade", 0.17)
    k.setdefault("top", 0.14)
    return dict(color=color, **k)


def F(color, **k):  # matière lisse (métal, os, glaçage)
    k.setdefault("noise", 0.02)
    k.setdefault("shade", 0.14)
    k.setdefault("top", 0.14)
    return dict(color=color, studs=False, **k)


def G(color):  # lumineux (Neon dans le jeu)
    return dict(color=color, glow=True)


def new(name, **roles):
    m = ropilot.model(name, px=8, studs=(0.5, 1.0, "stud"), symmetric=False, reset=True)  # noqa: F821
    m.palette(**roles)
    return m


def curve(ctrl, n=10):
    # Courbe qui passe par tous les points de contrôle (Catmull-Rom), n segments en tout
    p = [tuple(2 * a - b for a, b in zip(ctrl[0], ctrl[1]))] + list(ctrl)
    p.append(tuple(2 * a - b for a, b in zip(ctrl[-1], ctrl[-2])))
    spans, out = len(ctrl) - 1, []
    for i in range(n + 1):
        u = i / n * spans
        k = min(int(u), spans - 1)
        t = u - k
        a, b, c, d = p[k], p[k + 1], p[k + 2], p[k + 3]
        out.append(tuple(
            0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t**3)
            for j in range(3)
        ))
    return out


def tube(m, name, pts, role, w0, w1, mirror=False, alt=None, flat=1.0, chamfer=0.22):
    # Suite de poutres qui s'affinent ; `alt` = rôle d'un segment sur deux. `name` finit par _R si mirror
    base, suffix = (name[:-2], name[-2:]) if name.endswith(("_R", "_L")) else (name, "")
    n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        wa, wb = w0 + (w1 - w0) * i / n, w0 + (w1 - w0) * (i + 1) / n
        length = math.dist(a, b)
        over = min(0.22 * wa, 0.4 * length) / length
        start = tuple(x - (y - x) * over for x, y in zip(a, b))
        end = tuple(y + (y - x) * over for x, y in zip(a, b))
        m.beam(f"{base}{i}{suffix}", start=start, end=end, role=alt if alt and i % 2 else role, width=wa, depth=wa * flat,
               taper=max(0.3, wb / wa), chamfer=wa * chamfer if wa > 0.3 else 0, mirror=mirror)


def ring(m, name, center, radius, n, role, width, depth, tilt=0.0, skip=(), alt=None):
    # Anneau couché (tilt = 0) ou debout (tilt = 90)
    cx, cy, cz = center
    t = math.radians(tilt)
    pts = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        x, y = radius * math.cos(a), radius * math.sin(a)
        pts.append((cx + x, cy + y * math.cos(t), cz + y * math.sin(t)))
    for i in range(n):
        if i not in skip:
            m.beam(f"{name}{i}", start=pts[i], end=pts[i + 1], role=alt if alt and i % 2 else role, width=width, depth=depth)
    return pts


def feather(m, name, start, angle, length, role, tip, width, thick=0.16, mirror=True, share=0.3):
    # Plume dans le plan face à nous : angle en degrés depuis l'horizontale, pointe d'une autre couleur
    x, y, z = start
    a = math.radians(angle)
    dx, dz = math.cos(a), math.sin(a)
    cut = length * (1 - share)
    m.beam(f"{name}_R", start=start, end=(x + dx * cut, y, z + dz * cut), role=role, width=thick, depth=width, taper=0.95, mirror=mirror)
    m.beam(f"{name}t_R", start=(x + dx * (cut - 0.05), y, z + dz * (cut - 0.05)), end=(x + dx * length, y, z + dz * length), role=tip,
           width=thick * 1.15, depth=width, taper=0.25, mirror=mirror)


def gem(m, name, at, s, rim, glow, depth=0.14):
    x, y, z = at
    m.box(f"{name}_rim", size=(s * 1.45, depth, s * 1.45), at=(x, y, z), role=rim, rot=(0, 45, 0))
    m.box(name, size=(s, depth, s), at=(x, y - depth * 0.6, z), role=glow, rot=(0, 45, 0))


def orbit_points(n, radius, offset=0.0):
    return [(radius * math.cos(a), radius * math.sin(a), math.degrees(a)) for a in (math.radians(offset + 360 * i / n) for i in range(n))]


def finish(name):
    # Après m.build() : un mesh par matière et par groupe qui tourne. La pièce principale garde le nom du modèle
    import bpy

    coll = bpy.data.collections[name]
    bpy.context.view_layer.update()
    low = min((o.matrix_world @ v.co).z for o in coll.objects for v in o.data.vertices)
    for o in coll.objects:  # point le plus bas exactement à z = 0
        o.location.z -= low
    groups = {}
    for o in coll.objects:
        spin = o.name[:3] if o.name[:4] in ("spa_", "spb_", "spc_") else ""
        groups.setdefault(spin, {}).setdefault(o.material_slots[0].material.name, []).append(o)
    joined = []
    for spin, mats in groups.items():
        # La pièce de tête d'un groupe (<Id>, <Id>_Spa…) est la matière principale, pas une lueur ; les
        # autres sont nommées <tête>_<Lueur> : le jeu les soude à la tête (Config/Dummies.Spinners)
        lead = name + (f"_{spin.capitalize()}" if spin else "")
        order = sorted(mats, key=lambda mat: (mat.endswith("_glow"), -len(mats[mat])))
        for i, mat in enumerate(order):
            objs = mats[mat]
            if len(objs) > 1:
                with bpy.context.temp_override(active_object=objs[0], selected_objects=objs, selected_editable_objects=objs):
                    bpy.ops.object.join()
            joined.append((objs[0], lead if i == 0 else f"{lead}_{mat[len(name) + 1:].removesuffix('_glow').capitalize()}"))
    for o, _ in joined:
        o.name = "tmp_piece"
    for o, title in joined:
        old = bpy.data.objects.get(title)
        if old:
            old.name = "ancien_" + title
        o.name = o.data.name = title
    return sorted(o.name for o in coll.objects)


# --- 27 et 28 : Repaire des pirates ------------------------------------------------------------------------------


def kraken_lord():
    # Seigneur kraken : colosse des abysses, quatre grands bras-tentacules enroulés, barbe de tentacules,
    # couronne d'or engloutie, épaulières en bordage d'épave. Des pièces d'or et une vague tournent autour
    m = new(
        "KrakenLord",
        skin=R("#2E9C98", mottle=("#26898A", 0.2, 5)), dark=R("#17606E"), belly=F("#FF9E8E"), gold=F("#F7BC3E"), gold_dark=F("#B87A22"),
        wood=R("#7A4B2C", streaks=("#5E3820", 0.35, "u")), ink=F(INK), glow=G("#4DFFD8"), eye=G("#FFC933"), wave=G("#4DC8FF"),
    )
    # Tentacules posés au sol, en étoile, bouts relevés
    for i, deg in enumerate((-68, -112, -20, 200, 35, 145, 90)):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        reach = 1.0 if i < 2 else 1.12
        pts = curve([(c * r * reach, s * r * reach, z) for r, z in ((0.7, 1.1), (1.5, 0.45), (2.2, 0.25), (2.75, 0.45), (2.8, 0.95), (2.45, 1.1))], 8)
        tube(m, f"leg{i}", pts, "dark" if i in (0, 1, 6) else "skin", 0.85, 0.2)
    m.box("hips", size=(2.2, 1.9, 1.0), at=(0, 0, 1.2), role="dark", chamfer=0.3)
    # Torse, ventre strié, ceinture d'or et sa gemme
    m.box("torso", size=(2.6, 1.9, 1.9), at=(0, 0, 2.5), role="skin", chamfer=0.35, taper=(1.18, 1.0))
    for i in range(3):
        m.box(f"rib{i}", size=(1.5 + 0.18 * i, 0.16, 0.34), at=(0, -0.97, 2.2 + 0.42 * i), role="belly", chamfer=0.05)
    m.box("belt", size=(2.55, 2.0, 0.34), at=(0, 0, 1.68), role="gold", chamfer=0.08)
    gem(m, "buckle", (0, -1.06, 1.68), 0.42, "gold_dark", "glow")
    # Épaulières : trois planches d'épave cerclées d'or
    for i in range(3):
        m.box(f"plank{i}_R", size=(1.25, 1.9 - 0.2 * i, 0.3), at=(1.65 + 0.1 * i, 0.05, 3.2 + 0.28 * i), role="wood", rot=(0, 18, 0), chamfer=0.05, mirror=True)
    m.box("plank_band_R", size=(0.28, 2.0, 0.95), at=(1.75, 0.05, 3.5), role="gold", rot=(0, 18, 0), chamfer=0.05, mirror=True)
    # Grands bras du haut, enroulés en crosse ; ventouses face à nous
    up = curve([(1.5, 0, 3.15), (2.5, -0.15, 2.95), (3.25, -0.3, 3.7), (3.35, -0.4, 4.9), (2.75, -0.45, 5.75), (2.0, -0.45, 5.4), (2.1, -0.45, 4.75), (2.55, -0.45, 4.85)], 16)
    tube(m, "arm_R", up, "skin", 0.98, 0.2, mirror=True)
    low = curve([(1.3, -0.1, 2.3), (2.2, -0.75, 1.75), (2.85, -1.2, 2.05), (2.75, -1.35, 2.75), (2.2, -1.35, 2.75), (2.2, -1.35, 2.35)], 11)
    tube(m, "low_R", low, "dark", 0.72, 0.18, mirror=True)
    for tag, pts, w0, w1, start in (("su", up, 0.98, 0.2, 3), ("sl", low, 0.72, 0.18, 4)):
        for i in range(start, len(pts) - 1):
            w = w0 + (w1 - w0) * i / (len(pts) - 1)
            x, y, z = pts[i]
            m.prism(f"{tag}{i}_R", radius=max(0.09, w * 0.27), height=0.16, at=(x, y - w * 0.5, z), role="belly", sides=8, rot=(90, 0, 0), mirror=True)
    # Tête : joues, long manteau bombé vers l'arrière, taches
    m.box("cheeks", size=(2.35, 2.0, 1.3), at=(0, -0.1, 4.05), role="skin", chamfer=0.4)
    m.box("dome", size=(2.7, 2.6, 1.9), at=(0, 0.25, 5.2), role="skin", chamfer=0.62)
    m.box("mantle", size=(2.0, 2.1, 1.3), at=(0, 0.65, 6.35), role="skin", chamfer=0.5, taper=0.75)
    m.box("mantle_tip", size=(1.1, 1.2, 0.8), at=(0, 1.05, 7.0), role="dark", chamfer=0.3, taper=0.6)
    for i, (x, z, r) in enumerate(((-0.8, 0.45, 0.28), (0.75, 0.6, 0.22), (-0.15, 0.7, 0.16))):
        m.blob("dome", "front", at=(x, z - 0.2), radius=r, color="#17606E", seed=i)
    m.box("eye_R", size=(0.72, 0.14, 0.4), at=(0.62, -1.1, 4.5), role="eye", rot=(0, 16, 0), chamfer=0.05, mirror=True)
    m.box("pupil_R", size=(0.15, 0.08, 0.4), at=(0.52, -1.19, 4.48), role="ink", rot=(0, 16, 0), mirror=True)
    m.box("brow_R", size=(1.05, 0.4, 0.3), at=(0.66, -1.05, 4.84), role="dark", rot=(0, -20, 0), chamfer=0.08, mirror=True)
    # Barbe de tentacules
    for i, x in enumerate((0.16, 0.5, 0.86)):
        drop = (1.55, 1.3, 0.95)[i]
        pts = curve([(x, -0.95, 3.75), (x * 1.15, -1.3, 3.4), (x * 1.3, -1.38, 3.75 - drop), (x * 1.55 + 0.1, -1.6, 3.6 - drop), (x * 1.6 + 0.3, -1.65, 3.85 - drop)], 6)
        tube(m, f"beard{i}_R", pts, "belly" if i == 1 else "skin", 0.42, 0.13, mirror=True)
    # Couronne engloutie
    m.box("crown", size=(2.35, 2.35, 0.4), at=(0, 0.45, 5.98), role="gold", chamfer=0.1, rot=(-8, 0, 0))
    for i, x in enumerate((0.0, 0.62, 1.05)):
        h = (1.15, 0.85, 0.65)[i]
        y = -0.68 if i < 2 else -0.35
        for side in ((1,) if i == 0 else (1, -1)):
            m.box(f"spike{i}{side}", size=(0.46, 0.2, h), at=(x * side, y, 6.05 + h / 2), role="gold", taper=0.2, rot=(6, 10 * side * i, 0))
    m.box("crown_gem", size=(0.34, 0.16, 0.34), at=(0, -0.83, 6.22), role="glow", rot=(0, 45, 0))
    m.box("crown_gem_R", size=(0.24, 0.16, 0.24), at=(0.66, -0.8, 6.2), role="eye", rot=(0, 45, 0), mirror=True)
    # Groupe a : pièces d'or debout ; groupe b : vague en arcs
    for i, (x, y, deg) in enumerate(orbit_points(8, 3.75, 22)):
        m.prism(f"spa_coin{i}", radius=0.36, height=0.14, at=(x, y, 3.0 + 0.45 * (i % 2)), role="gold", sides=8, rot=(90, 0, deg + 90))
        m.prism(f"spa_coin_in{i}", radius=0.22, height=0.2, at=(x, y, 3.0 + 0.45 * (i % 2)), role="gold_dark", sides=8, rot=(90, 0, deg + 90))
    ring(m, "spb_wave", (0, 0, 1.5), 3.7, 24, "wave", 0.42, 0.14, tilt=8, skip=(0, 1, 7, 8, 9, 15, 16, 17, 23))
    return m


def ghost_helmsman():
    # Timonier fantôme : manteau d'amiral en lambeaux qui finit en feu follet, grand chapeau à plume, barbe
    # de flammes froides, sabre et lanterne. Une barre de navire géante tourne dans son dos
    m = new(
        "GhostHelmsman",
        coat=R("#2F4A86", streaks=("#294276", 0.3, "v")), coat_dark=R("#1E2F5C"), lining=F("#B8324A"), gold=F("#F7BC3E"), gold_dark=F("#B87A22"),
        wood=R("#8A5632", streaks=("#6B4024", 0.35, "v"), studs=False), face=F("#173A44"), steel=F("#C2D6E8", shade=0.02, top=0.0, noise=0.008), white=F("#EAF6F4", shade=0.04, top=0.0, noise=0.01),
        ghost=F("#6FD8C4"), ink=F(INK), glow=G("#00BE68"), pale=G("#5CD68A"),
    )
    # Traîne de feu follet : le manteau se change en flammes qui s'enroulent jusqu'au sol
    m.box("wisp_core", size=(1.6, 1.35, 0.9), at=(0, 0, 2.0), role="ghost", chamfer=0.3)
    tail = curve([(0, 0, 1.9), (-0.45, 0.05, 1.35), (-0.1, -0.15, 0.85), (0.75, -0.25, 0.5), (1.45, -0.6, 0.22), (2.2, -0.9, 0.3), (2.35, -0.95, 0.85), (1.95, -0.95, 1.0)], 14)
    tube(m, "wisp_tail", tail, "ghost", 1.4, 0.14, alt="glow")
    for i, (deg, r, z) in enumerate(((-125, 1.0, 0.5), (115, 1.0, 0.45), (185, 1.35, 0.75))):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        tube(m, f"wisp{i}", curve([(c * 0.4, s * 0.4, 1.9), (c * r, s * r, 1.2), (c * r * 1.1, s * r * 1.1, z), (c * r * 1.7, s * r * 1.7, z), (c * r * 1.75, s * r * 1.75, z + 0.45)], 7), "glow", 0.55, 0.1)
    # Manteau : pans en lambeaux, torse, revers rouges, boutons, ceinture
    for i, (x, y, rx, ry, h) in enumerate(((0.78, -0.75, -14, 10, 1.6), (1.12, 0.0, 0, 18, 1.9), (0.75, 0.75, 14, 10, 2.2))):
        m.box(f"flap{i}_R", size=(0.85, 0.3, h) if i != 1 else (0.3, 1.1, h), at=(x, y, 2.75), role="coat", pivot="top", rot=(rx, -ry, 0), taper=(1.25, 1.1) if i != 1 else (1.1, 1.25), chamfer=0.05, mirror=True)
        m.box(f"flap_hem{i}_R", size=(0.9, 0.36, 0.16) if i != 1 else (0.36, 1.2, 0.16), at=(x * 1.0, y, 2.62), role="gold", mirror=True)
    m.box("torso", size=(2.15, 1.55, 1.95), at=(0, 0, 3.5), role="coat", chamfer=0.25, taper=(1.22, 1.05))
    m.box("shirt", size=(0.85, 0.16, 1.75), at=(0, -0.8, 3.55), role="white")
    m.box("lapel_R", size=(0.42, 0.2, 1.8), at=(0.55, -0.84, 3.6), role="lining", rot=(0, 8, 0), chamfer=0.04, mirror=True)
    m.box("sash", size=(2.3, 1.7, 0.38), at=(0, 0, 2.62), role="lining", chamfer=0.08)
    m.box("buckle", size=(0.62, 0.16, 0.52), at=(0, -0.88, 2.62), role="gold", chamfer=0.05)
    m.box("buckle_in", size=(0.3, 0.2, 0.24), at=(0, -0.9, 2.62), role="ink")
    m.beam("baldric", start=(-1.05, -0.84, 4.25), end=(0.95, -0.94, 2.75), role="wood", width=0.16, depth=0.34)
    for i in range(3):
        m.box(f"button{i}_R", size=(0.16, 0.12, 0.16), at=(0.86, -0.86, 3.2 + 0.42 * i), role="gold", mirror=True)
    # Épaulettes à franges d'or
    m.box("epaulet_R", size=(1.15, 1.35, 0.3), at=(1.45, 0, 4.5), role="gold", chamfer=0.1, rot=(0, 8, 0), mirror=True)
    for i in range(5):
        m.box(f"fringe{i}_R", size=(0.16, 0.2, 0.42), at=(1.98, -0.52 + 0.26 * i, 4.2), role="gold_dark", mirror=True)
    # Bras droit levé, sabre au clair ; bras gauche qui tend la lanterne
    tube(m, "armr", curve([(1.4, 0, 4.15), (2.2, -0.3, 4.05), (2.65, -0.7, 4.75)], 3), "coat", 0.82, 0.74)
    m.box("cuffr", size=(0.95, 0.95, 0.42), at=(2.68, -0.75, 4.85), role="lining", rot=(20, 12, 0), chamfer=0.08)
    m.box("handr", size=(0.58, 0.58, 0.6), at=(2.75, -0.88, 5.25), role="ghost", rot=(20, 12, 0), chamfer=0.12)
    m.beam("guard", start=(2.4, -1.0, 5.5), end=(3.15, -0.9, 5.6), role="gold", width=0.5, depth=0.16)
    blade = curve([(2.7, -1.0, 5.5), (3.1, -1.05, 6.3), (3.1, -1.1, 7.2), (2.7, -1.1, 8.0)], 7)
    tube(m, "blade", blade, "steel", 0.17, 0.13, flat=3.2, chamfer=0)
    m.beam("blade_tip", start=blade[-1], end=(2.25, -1.1, 8.55), role="steel", width=0.13, depth=0.42, taper=0.1)
    tube(m, "blade_edge", [(x + 0.2, y, z + 0.03) for x, y, z in blade], "glow", 0.12, 0.07, flat=1.2, chamfer=0)
    tube(m, "arml", curve([(-1.4, 0, 4.15), (-2.1, -0.45, 3.7), (-2.6, -1.05, 4.0)], 3), "coat", 0.82, 0.74)
    m.box("cuffl", size=(0.95, 0.95, 0.42), at=(-2.62, -1.1, 4.05), role="lining", rot=(45, -15, 0), chamfer=0.08)
    m.box("handl", size=(0.55, 0.55, 0.55), at=(-2.7, -1.4, 4.3), role="ghost", chamfer=0.12)
    m.beam("chain", start=(-2.7, -1.5, 4.2), end=(-2.72, -1.5, 3.5), role="gold_dark", width=0.1)
    m.box("lamp_top", size=(0.85, 0.85, 0.28), at=(-2.72, -1.5, 3.42), role="gold", taper=0.4)
    m.box("lamp_light", size=(0.56, 0.56, 0.75), at=(-2.72, -1.5, 2.92), role="pale", chamfer=0.1)
    for i, (dx, dy) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        m.box(f"lamp_bar{i}", size=(0.1, 0.1, 0.8), at=(-2.72 + 0.3 * dx, -1.5 + 0.3 * dy, 2.92), role="gold_dark")
    m.box("lamp_base", size=(0.8, 0.8, 0.2), at=(-2.72, -1.5, 2.48), role="gold", chamfer=0.05)
    # Tête : visage d'ombre, yeux de feu, barbe de flammes
    m.box("collar", size=(1.75, 1.45, 0.55), at=(0, 0.12, 4.72), role="lining", chamfer=0.12, taper=1.12)
    m.box("head", size=(1.35, 1.25, 1.25), at=(0, -0.05, 5.35), role="face", chamfer=0.2)
    m.box("eye_R", size=(0.4, 0.12, 0.26), at=(0.33, -0.7, 5.5), role="pale", rot=(0, 18, 0), mirror=True)
    for i, x in enumerate((0.0, 0.3, 0.58)):
        low = (3.75, 4.05, 4.4)[i]
        pts = curve([(x, -0.62, 5.05), (x * 1.15, -0.98, 4.75), (x * 1.1, -1.08, low + 0.2), (x * 0.9 + 0.04, -1.2, low)], 4)
        tube(m, f"beard{i}_R", pts, "ghost" if i % 2 == 0 else "glow", 0.46, 0.1, mirror=True)
    m.box("stache_R", size=(0.62, 0.2, 0.24), at=(0.3, -0.78, 5.15), role="glow", rot=(0, 18, 0), taper=0.8, mirror=True)
    # Chapeau à bords relevés, galon d'or, plume
    m.box("brim", size=(3.0, 2.3, 0.26), at=(0, -0.1, 6.05), role="coat_dark", chamfer=0.08)
    m.box("brim_side_R", size=(0.3, 2.0, 0.95), at=(1.42, -0.05, 6.4), role="coat_dark", rot=(0, 24, 0), chamfer=0.08, mirror=True)
    m.box("brim_gold_R", size=(0.36, 2.06, 0.16), at=(1.62, -0.05, 6.84), role="gold", rot=(0, 24, 0), mirror=True)
    m.box("brim_front", size=(2.7, 0.28, 0.85), at=(0, -1.15, 6.4), role="coat_dark", rot=(16, 0, 0), chamfer=0.08)
    m.box("brim_front_gold", size=(2.75, 0.34, 0.16), at=(0, -1.27, 6.8), role="gold", rot=(16, 0, 0))
    m.box("hat", size=(1.75, 1.6, 1.0), at=(0, 0, 6.6), role="coat", chamfer=0.25, taper=0.85)
    gem(m, "cockade", (0, -1.36, 6.42), 0.36, "gold", "glow")
    tube(m, "plume", curve([(-0.95, 0.1, 6.7), (-1.3, 0.2, 7.5), (-0.75, 0.3, 8.1), (0.1, 0.35, 8.05), (0.6, 0.35, 7.6)], 9), "white", 0.5, 0.16, flat=1.5)
    # Groupe a : barre de navire, dans le dos, face à nous
    cy, cz, rad = 1.35, 4.35, 2.75
    ring(m, "spa_rim", (0, cy, cz), rad, 16, "wood", 0.36, 0.46, tilt=90)
    ring(m, "spa_rim_in", (0, cy - 0.06, cz), rad - 0.02, 16, "gold", 0.4, 0.14, tilt=90)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        c, s = math.cos(a), math.sin(a)
        m.beam(f"spa_spoke{i}", start=(0, cy, cz), end=(c * rad, cy, cz + s * rad), role="wood", width=0.24, depth=0.28)
        m.beam(f"spa_grip{i}", start=(c * (rad + 0.15), cy, cz + s * (rad + 0.15)), end=(c * (rad + 1.0), cy, cz + s * (rad + 1.0)), role="wood", width=0.32, depth=0.34, taper=0.75, chamfer=0.06)
        m.beam(f"spa_fire{i}", start=(c * (rad + 0.95), cy, cz + s * (rad + 0.95)), end=(c * (rad + 1.45), cy, cz + s * (rad + 1.45)), role="glow", width=0.3, depth=0.34, taper=0.2)
    m.prism("spa_hub", radius=0.75, height=0.5, at=(0, cy, cz), role="gold", sides=8, rot=(90, 0, 0))
    return m


# --- 29 et 30 : Royaume des bonbons ------------------------------------------------------------------------------


def drips(m, name, part_w, part_d, z, role, n, drop=(0.5, 0.25, 0.65, 0.35, 0.55), y_only=False):
    # Coulures de glaçage le long du bord d'un étage carré
    for side, (w, d, sx, sy) in enumerate(((part_w, part_d, 0, -1), (part_w, part_d, 0, 1), (part_d, part_w, 1, 0), (part_d, part_w, -1, 0))):
        step = w / n
        for i in range(n):
            h = drop[(i + side * 2) % len(drop)]
            t = -w / 2 + step * (i + 0.5)
            at = (t, sy * d / 2, z - h / 2) if sy else (sx * d / 2, t, z - h / 2)
            size = (step * 0.86, 0.22, h) if sy else (0.22, step * 0.86, h)
            m.box(f"{name}{side}{i}", size=size, at=at, role=role, chamfer=0.07)


def cake_colossus():
    # Gâteau colossal : pièce montée vivante, trois étages qui dégoulinent de glaçage, bras en rouleaux de
    # biscuit, poings donuts, bougies en couronne. Des macarons tournent autour, les flammes brillent
    m = new(
        "CakeColossus",
        sponge=R("#F4C27A", mottle=("#E8B068", 0.2, 4)), choco=R("#7A4630"), choco_dark=F("#54301F"), pink=F("#FF7FBE"), cream=F("#FFF4E2", shade=0.1),
        mint=F("#7CEBC4"), sky=F("#7CC8FF"), lemon=F("#FFE066"), red=F("#F2384E"), stem=F("#4FA83E"), ink=F("#3A1C22"), flame=G("#FF9A1F"), eye=G("#FFE23D"),
    )
    # Pieds en brownie, étages
    m.box("foot_R", size=(1.25, 1.5, 0.75), at=(0.85, -0.15, 0.375), role="choco", chamfer=0.15, mirror=True)
    m.box("foot_ice_R", size=(1.35, 1.6, 0.22), at=(0.85, -0.15, 0.78), role="pink", chamfer=0.07, mirror=True)
    m.box("tier1", size=(3.6, 2.9, 1.5), at=(0, 0, 1.55), role="choco", chamfer=0.16)
    m.box("ice1", size=(3.75, 3.05, 0.34), at=(0, 0, 2.3), role="pink", chamfer=0.12)
    drips(m, "drip1_", 3.5, 2.95, 2.3, "pink", 6)
    m.box("layer", size=(3.35, 2.65, 0.3), at=(0, 0, 2.6), role="cream", chamfer=0.1)
    m.box("tier2", size=(3.1, 2.5, 1.75), at=(0, 0, 3.55), role="sponge", chamfer=0.16)
    m.box("ice2", size=(3.25, 2.65, 0.34), at=(0, 0, 4.4), role="mint", chamfer=0.12)
    drips(m, "drip2_", 3.0, 2.55, 4.4, "mint", 5, drop=(0.3, 0.5, 0.25, 0.45, 0.35))
    m.box("head", size=(2.3, 1.95, 1.45), at=(0, 0, 5.2), role="pink", chamfer=0.16)
    m.box("ice3", size=(2.45, 2.1, 0.32), at=(0, 0, 5.9), role="cream", chamfer=0.12)
    drips(m, "drip3_", 2.25, 2.0, 5.9, "cream", 4, drop=(0.25, 0.42, 0.2, 0.35))
    # Perles de crème entre les étages
    for tag, w, d, z, n in (("a", 3.3, 2.6, 2.82, 7), ("b", 2.65, 2.25, 4.66, 6)):
        for i in range(n):
            x = -w / 2 + w * i / (n - 1)
            for sy in (-1, 1):
                m.box(f"pearl{tag}{i}{'f' if sy < 0 else 'b'}", size=(0.4, 0.4, 0.36), at=(x, sy * d / 2, z), role="cream", chamfer=0.13)
    # Visage : yeux en dragée, gueule ouverte aux dents de sucre
    m.box("eye_R", size=(0.5, 0.14, 0.5), at=(0.55, -1.0, 5.38), role="eye", chamfer=0.08, mirror=True)
    m.box("pupil_R", size=(0.18, 0.1, 0.28), at=(0.47, -1.1, 5.34), role="ink", mirror=True)
    m.box("brow_R", size=(0.85, 0.26, 0.2), at=(0.58, -1.05, 5.7), role="choco_dark", rot=(0, -18, 0), chamfer=0.05, mirror=True)
    m.box("mouth", size=(1.3, 0.16, 0.5), at=(0, -0.96, 4.83), role="ink", chamfer=0.05)
    for i in range(4):
        m.box(f"tooth{i}", size=(0.22, 0.14, 0.22), at=(-0.45 + 0.3 * i, -1.05, 4.97), role="cream", taper=0.8)
    for i in range(3):
        m.box(f"tooth_low{i}", size=(0.22, 0.14, 0.18), at=(-0.3 + 0.3 * i, -1.05, 4.68), role="cream", taper=0.7)
    # Ventre : grand cœur de glaçage, vermicelles
    m.stamp("tier2", "front", at=(0, -0.1), rows=[".RR.RR.", "RWRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..."], legend={"R": "#F2384E", "W": "#FFC2CC"}, cell=0.16)
    for i, (x, z, c, r) in enumerate(((-1.2, 1.35, "lemon", 30), (-0.7, 1.05, "sky", -40), (-0.1, 1.4, "mint", 70), (0.5, 1.1, "lemon", -20), (1.1, 1.4, "sky", 45), (1.35, 1.0, "pink", 0), (-1.4, 0.98, "pink", 80))):
        m.box(f"sprinkle{i}", size=(0.32, 0.12, 0.12), at=(x, -1.48, z), role=c, rot=(0, r, 0))
    # Bras : rouleaux de biscuit rayés, manchette de crème, poing donut
    arm = curve([(1.6, 0, 4.0), (2.4, -0.1, 4.05), (2.85, -0.45, 3.3), (2.9, -0.85, 2.7)], 7)
    tube(m, "arm_R", arm, "sponge", 0.82, 0.82, alt="choco", mirror=True)
    m.box("shoulder_R", size=(1.15, 1.35, 0.8), at=(1.75, 0, 4.3), role="cream", chamfer=0.3, mirror=True)
    m.box("berry_R", size=(0.6, 0.6, 0.7), at=(1.8, -0.05, 4.95), role="red", chamfer=0.16, taper=0.6, mirror=True)
    m.box("berry_leaf_R", size=(0.5, 0.5, 0.12), at=(1.8, -0.05, 4.66), role="stem", mirror=True)
    m.box("cuff_R", size=(1.1, 1.1, 0.34), at=(2.9, -0.85, 2.72), role="cream", chamfer=0.12, mirror=True)
    for i in range(10):
        a = 2 * math.pi * i / 10
        b = 2 * math.pi * (i + 1) / 10
        for role, y, w, r in (("sponge", -0.8, 0.62, 0.62), ("pink" if i % 1 == 0 else "pink", -1.1, 0.3, 0.62)):
            m.beam(f"donut_{role}{i}_R", start=(2.9 + r * math.cos(a), y, 1.75 + r * math.sin(a)), end=(2.9 + r * math.cos(b), y, 1.75 + r * math.sin(b)),
                   role=role, width=w, depth=0.58 if role == "sponge" else 0.62, chamfer=0.1, mirror=True)
    for i, (x, z, c) in enumerate(((2.55, 2.25, "lemon"), (3.4, 2.0, "sky"), (3.2, 1.2, "mint"), (2.45, 1.4, "cream"))):
        m.box(f"donut_spk{i}_R", size=(0.26, 0.1, 0.1), at=(x, -1.28, z), role=c, rot=(0, 50 * i + 20, 0), mirror=True)
    # Couronne de bougies, grosse cerise sur un tourbillon de crème
    for i, s in enumerate((1.5, 1.1, 0.7)):
        m.box(f"swirl{i}", size=(s, s, 0.36), at=(0, 0.1, 6.15 + 0.3 * i), role="cream", chamfer=0.13, rot=(0, 0, 25 * i))
    m.box("cherry", size=(0.72, 0.72, 0.68), at=(0, 0.1, 7.15), role="red", chamfer=0.2)
    m.box("cherry_shine", size=(0.2, 0.06, 0.2), at=(-0.16, -0.27, 7.28), role="cream")
    tube(m, "stalk", curve([(0, 0.1, 7.4), (0.1, 0.1, 7.75), (0.4, 0.1, 8.0)], 3), "stem", 0.13, 0.1)
    for i, (x, y) in enumerate(((-0.95, -0.75), (0.95, -0.75), (-0.95, 0.8), (0.95, 0.8), (0, -0.88))):
        h = 0.95 if i < 4 else 0.7
        c = ("sky", "lemon", "mint", "sky", "mint")[i]
        for k in range(3):
            m.box(f"candle{i}{k}", size=(0.26, 0.26, h / 3), at=(x, y, 6.02 + h * (k + 0.5) / 3), role=c if k % 2 == 0 else "cream")
        m.box(f"flame{i}", size=(0.32, 0.32, 0.5), at=(x, y, 6.3 + h), role="flame", chamfer=0.08, taper=0.25)
    # Groupe a : macarons debout ; groupe b : ruban de sucre lumineux
    for i, (x, y, deg) in enumerate(orbit_points(6, 3.9, 30)):
        c = ("mint", "lemon", "sky")[i % 3]
        z = 3.3 + 0.5 * (i % 2)
        a = math.radians(deg)
        for k, (off, role, r) in enumerate(((-0.17, c, 0.44), (0.0, "cream", 0.38), (0.17, c, 0.44))):
            m.prism(f"spa_mac{i}{k}", radius=r, height=0.18, at=(x + off * math.cos(a), y + off * math.sin(a), z), role=role, sides=8, rot=(90, 0, deg + 90))
    return m


def sundae_queen():
    # Reine Sundae : robe en boules de glace étagées, corset de gaufrette, coiffure en chantilly, couronne
    # en cornet, éventail de gaufrettes et de sucres d'orge, sceptre-sucette. Une sucette géante tourne derrière
    m = new(
        "SundaeQueen",
        berry=R("#FF8FB8", mottle=("#F57FAC", 0.2, 4)), vanilla=R("#FFEFC4"), mint=R("#8CEBC8"), waffle=F("#E8A552"), waffle_dark=F("#B87432"), cream=F("#FFF8EE", shade=0.1),
        choco=F("#6B3A28"), red=F("#F2384E"), white=F("#FFFFFF", shade=0.06), violet=F("#A86CF0"), skin=F("#F2B98C"), hot=F("#FF4FA0"), ink=F("#3A1C32"), eye=G("#5CE0FF"), glow=G("#FF5CB8"),
    )
    # Coupe en gaufrette et robe en trois boules
    m.prism("cup", radius=2.0, height=0.45, at=(0, 0, 0.225), role="waffle", sides=12, taper=1.1)
    for tag, rad, z, h, role, sauce, n in (("s1", 2.15, 0.35, 1.5, "mint", "cream", 13), ("s2", 1.72, 1.5, 1.35, "vanilla", "choco", 11), ("s3", 1.3, 2.5, 1.2, "berry", "cream", 9)):
        m.prism(f"{tag}_low", radius=rad * 0.9, height=h * 0.4, at=(0, 0, z + h * 0.2), role=role, sides=12, taper=1.12)
        m.prism(f"{tag}_mid", radius=rad * 1.01, height=h * 0.3, at=(0, 0, z + h * 0.55), role=role, sides=12, taper=0.97)
        m.prism(f"{tag}_top", radius=rad * 0.99, height=h * 0.38, at=(0, 0, z + h * 0.87), role=sauce, sides=12, taper=0.7)
        for i in range(n):  # coulis autour de la boule
            a = 2 * math.pi * (i + 0.5) / n - math.pi / 2
            d = (0.55, 0.9, 0.4, 0.75, 0.5)[i % 5] * h * 0.62
            m.box(f"{tag}_drip{i}", size=(2 * math.pi * rad / n * 0.8, 0.26, d), at=(rad * 0.98 * math.cos(a), rad * 0.98 * math.sin(a), z + h * 0.76 - d / 2), role=sauce, chamfer=0.08, rot=(0, 0, math.degrees(a) + 90))
    for i, (deg, k, c) in enumerate(((-128, 0, "red"), (-104, 0, "violet"), (-78, 0, "hot"), (-50, 0, "red"), (-115, 1, "hot"), (-84, 1, "red"), (-58, 1, "violet"), (-150, 0, "hot"), (-28, 0, "violet"))):
        a = math.radians(deg)
        rad, z = ((2.18, 0.72), (1.76, 1.82))[k]
        m.box(f"drop{i}", size=(0.3, 0.2, 0.3), at=(rad * math.cos(a), rad * math.sin(a), z), role=c, rot=(0, 45, deg + 90))
    # Corset de gaufrette quadrillée, gemme, bras
    m.box("corset", size=(1.6, 1.25, 1.35), at=(0, 0, 4.1), role="waffle", chamfer=0.18, taper=(1.2, 1.05))
    for k in range(-2, 3):
        m.line("corset", "front", [(k * 0.4 - 0.5, -0.6), (k * 0.4 + 0.5, 0.6)], "#B87432")
        m.line("corset", "front", [(k * 0.4 + 0.5, -0.6), (k * 0.4 - 0.5, 0.6)], "#B87432")
    gem(m, "heart", (0, -0.72, 4.35), 0.42, "cream", "glow")
    m.box("puff_R", size=(1.05, 1.05, 0.9), at=(1.2, 0, 4.6), role="berry", chamfer=0.32, mirror=True)
    tube(m, "armr", curve([(1.35, -0.05, 4.45), (2.0, -0.4, 4.0), (2.45, -0.95, 4.35)], 4), "skin", 0.46, 0.4)
    m.box("cuffr", size=(0.62, 0.62, 0.3), at=(2.42, -0.95, 4.3), role="cream", chamfer=0.1, rot=(30, 20, 0))
    m.box("handr", size=(0.5, 0.5, 0.5), at=(2.55, -1.12, 4.6), role="skin", chamfer=0.12)
    tube(m, "arml", curve([(-1.35, -0.05, 4.45), (-2.0, -0.25, 3.85), (-1.5, -0.8, 3.45)], 4), "skin", 0.46, 0.4)
    m.box("handl", size=(0.46, 0.46, 0.46), at=(-1.4, -0.92, 3.42), role="skin", chamfer=0.12)
    # Sceptre-sucette
    for k in range(6):
        m.beam(f"staff{k}", start=(2.62, -1.15, 1.5 + 0.8 * k), end=(2.62, -1.15 - 0.001, 2.3 + 0.8 * k), role="white" if k % 2 else "hot", width=0.24, depth=0.24)
    for k, (r, role, h) in enumerate(((0.85, "hot", 0.28), (0.62, "white", 0.36), (0.4, "glow", 0.44), (0.2, "white", 0.52))):
        m.prism(f"lolly{k}", radius=r, height=h, at=(2.62, -1.15, 6.75), role=role, sides=10, rot=(90, 0, 0))
    # Tête, cils, joues, cheveux de chantilly
    m.box("neck", size=(0.55, 0.55, 0.4), at=(0, 0, 4.95), role="skin")
    m.box("ruff", size=(1.6, 1.4, 0.28), at=(0, 0, 4.88), role="cream", chamfer=0.1)
    m.box("head", size=(1.5, 1.35, 1.35), at=(0, -0.05, 5.75), role="skin", chamfer=0.3)
    m.box("eye_R", size=(0.32, 0.12, 0.42), at=(0.36, -0.74, 5.78), role="eye", chamfer=0.05, mirror=True)
    m.box("lash_R", size=(0.5, 0.18, 0.14), at=(0.4, -0.75, 6.05), role="ink", rot=(0, -14, 0), mirror=True)
    m.box("cheek_R", size=(0.28, 0.08, 0.16), at=(0.5, -0.73, 5.45), role="berry", mirror=True)
    m.box("lips", size=(0.34, 0.12, 0.14), at=(0, -0.74, 5.32), role="red")
    m.box("hair_back", size=(1.95, 1.1, 1.9), at=(0, 0.45, 5.75), role="berry", chamfer=0.35)
    m.box("hair_side_R", size=(0.5, 1.2, 1.35), at=(0.92, 0.0, 5.75), role="berry", chamfer=0.18, mirror=True)
    tube(m, "curl_R", curve([(1.0, 0.1, 5.3), (1.45, 0.05, 4.95), (1.6, 0.0, 5.35), (1.35, 0.0, 5.5)], 6), "hot", 0.55, 0.2, mirror=True, alt="cream")
    for i, (s, z, dx) in enumerate(((1.95, 6.55, 0.0), (1.6, 6.95, 0.06), (1.2, 7.3, -0.05), (0.8, 7.62, 0.05))):
        m.box(f"whip{i}", size=(s, s * 0.9, 0.46), at=(dx, 0.1, z), role="berry" if i % 2 == 0 else "cream", chamfer=0.17, rot=(0, 0, 22 * i))
    # Couronne en cornet, cerise au sommet
    for i, (x, h) in enumerate(((-0.72, 0.6), (-0.36, 0.8), (0.0, 1.0), (0.36, 0.8), (0.72, 0.6))):
        m.box(f"cone{i}", size=(0.34, 0.2, h), at=(x, -0.82, 6.4 + h / 2), role="waffle", taper=0.15, rot=(4, x * 14, 0))
        m.box(f"cone_gem{i}", size=(0.17, 0.12, 0.17), at=(x, -0.95, 6.5), role="red" if i % 2 else "glow", rot=(0, 45, 0))
    m.box("cone_band", size=(1.9, 0.3, 0.24), at=(0, -0.78, 6.36), role="waffle_dark", chamfer=0.05)
    m.box("cherry", size=(0.6, 0.6, 0.58), at=(0.05, 0.1, 8.05), role="red", chamfer=0.18)
    tube(m, "stalk", curve([(0.05, 0.1, 8.25), (0.15, 0.1, 8.6), (0.45, 0.1, 8.8)], 3), "waffle_dark", 0.12, 0.09)
    # Éventail dans le dos : gaufrettes et sucres d'orge
    for i, (deg, l) in enumerate(((-8, 3.0), (10, 3.5), (28, 3.9), (46, 4.1), (64, 4.2))):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        n = 6
        for k in range(n):
            m.beam(f"fan{i}{k}_R", start=(0.75 + c * l * k / n, 0.95, 4.3 + s * l * k / n), end=(0.75 + c * l * (k + 1) / n, 0.95, 4.3 + s * l * (k + 1) / n),
                   role=("waffle" if k % 2 else "waffle_dark") if i % 2 == 0 else ("red" if k % 2 else "white"), width=0.3, depth=0.62 if i % 2 == 0 else 0.4, mirror=True)
        m.box(f"fan_tip{i}_R", size=(0.6, 0.45, 0.6), at=(0.75 + c * (l + 0.15), 0.95, 4.3 + s * (l + 0.15)), role="cream" if i % 2 == 0 else "glow", chamfer=0.18, mirror=True)
    # Groupe a : sucette géante en spirale, derrière la tête
    cy, cz = 1.55, 5.6
    for k in range(3):
        for j in range(9):
            t0, t1 = j / 9, (j + 1) / 9
            a0, a1 = (math.radians(120 * k + 150 * t) for t in (t0, t1))
            r0, r1 = 0.35 + 2.1 * t0, 0.35 + 2.1 * t1
            m.beam(f"spa_swirl{k}{j}", start=(r0 * math.cos(a0), cy - 0.1, cz + r0 * math.sin(a0)), end=(r1 * math.cos(a1), cy - 0.1, cz + r1 * math.sin(a1)),
                   role=("hot", "violet", "glow")[k], width=0.3, depth=0.45 + 0.55 * t0)
    m.prism("spa_disc", radius=2.6, height=0.24, at=(0, cy + 0.05, cz), role="white", sides=16, rot=(90, 0, 0))
    ring(m, "spa_edge", (0, cy, cz), 2.62, 16, "hot", 0.44, 0.3, tilt=90, alt="white")
    return m


BUILDERS = {
    "CakeColossus": cake_colossus,
    "SundaeQueen": sundae_queen,
    "KrakenLord": kraken_lord,
    "GhostHelmsman": ghost_helmsman,
}
