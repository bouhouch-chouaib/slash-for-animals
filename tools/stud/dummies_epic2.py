# Mannequins 31 à 34 : Vallée des dinosaures et Ville néon. Suite de dummies_epic.py, à lancer après lui (aides
# et conventions y sont décrites) :
#   exec(open(r"<dépôt>/tools/stud/dummies_epic2.py", encoding="utf-8").read())


# --- 31 et 32 : Vallée des dinosaures ----------------------------------------------------------------------------


def fossil_tyrant():
    # Tyran fossile : squelette de grand carnassier réveillé par l'ambre, gueule ouverte, cage thoracique autour
    # d'un cœur d'ambre, plaques lumineuses le long du dos, longue queue. Des blocs d'ambre tournent autour
    m = new(
        "FossilTyrant",
        bone=F("#F4E6C6", streaks=("#E2D0A8", 0.2, "v")), bone_dark=F("#CDB58A"), rock=R("#8A7058", mottle=("#7A624C", 0.25, 5)), rock_dark=R("#5E4A3A"),
        moss=R("#6DB544"), leaf=F("#3F9A3E"), ink=F("#3A2418"), amber=G("#E86400"), eye=G("#FFC21F"),
    )
    # Roche où il est encore pris, mousse, fougères
    m.box("slab", size=(3.6, 3.0, 0.5), at=(0, 0.1, 0.25), role="rock", chamfer=0.16)
    m.box("slab2", size=(2.6, 2.1, 0.4), at=(0.1, 0.15, 0.62), role="rock_dark", chamfer=0.12)
    for i, (x, y, sx, sy) in enumerate(((-1.3, -1.0, 0.9, 0.7), (1.35, 0.9, 0.8, 0.9), (1.2, -1.2, 0.6, 0.5))):
        m.box(f"moss{i}", size=(sx, sy, 0.16), at=(x, y, 0.54), role="moss", chamfer=0.05)
    for j, (x, y) in enumerate(((-1.75, -1.25), (1.8, -1.1))):
        for i in range(5):
            a = math.radians(72 * i + 20)
            tube(m, f"fern{j}{i}", [(x, y, 0.4), (x + 0.35 * math.cos(a), y + 0.35 * math.sin(a), 0.85), (x + 0.8 * math.cos(a), y + 0.8 * math.sin(a), 0.75)], "leaf", 0.24, 0.08, flat=0.5)
    # Pattes : fémur, tibia, pied à trois griffes
    for side, dy in ((1, -0.15), (-1, 0.25)):
        x = 0.95 * side
        m.beam(f"femur{side}", start=(x * 0.75, 0.35, 2.75), end=(x * 1.35, -0.45 + dy, 1.85), role="bone", width=0.52, depth=0.6, chamfer=0.1)
        m.box(f"knee{side}", size=(0.6, 0.62, 0.55), at=(x * 1.35, -0.48 + dy, 1.82), role="bone_dark", chamfer=0.15)
        m.beam(f"shin{side}", start=(x * 1.35, -0.4 + dy, 1.8), end=(x * 1.25, 0.2 + dy, 0.95), role="bone", width=0.4, depth=0.42, chamfer=0.07)
        m.box(f"foot{side}", size=(0.85, 1.0, 0.34), at=(x * 1.25, -0.12 + dy, 0.95), role="bone", chamfer=0.1)
        for k in (-1, 0, 1):
            m.beam(f"toe{side}{k}", start=(x * 1.25 + 0.28 * k, -0.5 + dy, 0.95), end=(x * 1.25 + 0.4 * k, -1.15 + dy, 0.72), role="bone_dark", width=0.26, depth=0.26, taper=0.2)
    m.box("pelvis", size=(1.6, 1.0, 0.8), at=(0, 0.45, 2.8), role="bone", chamfer=0.22)
    # Colonne en S jusqu'au crâne, queue qui s'enroule sur le côté
    spine = curve([(0, 0.6, 2.9), (0, 0.75, 3.7), (0, 0.55, 4.6), (0, 0.35, 5.3), (0, 0.1, 5.85)], 10)
    tube(m, "spine", spine, "bone", 0.62, 0.56, alt="bone_dark")
    tail = curve([(0, 0.8, 2.75), (-0.5, 1.6, 2.3), (-1.7, 1.9, 1.75), (-2.9, 1.2, 1.5), (-3.3, 0.0, 1.9), (-3.0, -0.75, 2.7)], 15)
    tube(m, "tail", tail, "bone", 0.62, 0.16, alt="bone_dark")
    for i, (x, y, z) in enumerate(tail[2:-2]):
        m.box(f"tail_fin{i}", size=(0.14, 0.26, 0.42 - 0.02 * i), at=(x, y, z + 0.4 - 0.02 * i), role="bone", taper=0.3)
    # Plaques d'ambre le long du dos
    for i, (x, y, z) in enumerate(spine[1:-1]):
        h = 0.65 + 0.5 * math.sin(math.pi * (i + 1) / 10)
        m.beam(f"plate{i}", start=(0, y + 0.2, z), end=(0.001, y + 0.3 + h, z + 0.35 + h * 0.3), role="amber", width=0.2, depth=0.55, taper=0.1)
    # Cage thoracique autour du cœur
    for i in range(5):
        z = 3.35 + 0.42 * i
        w = (0.85, 1.12, 1.25, 1.2, 1.0)[i]
        tube(m, f"rib{i}_R", curve([(0.15, 0.65, z + 0.12), (w, 0.45, z + 0.1), (w * 1.08, -0.45, z - 0.12), (w * 0.35, -0.95, z - 0.3)], 5), "bone", 0.3, 0.2, mirror=True)
    m.box("sternum", size=(0.26, 0.24, 1.75), at=(0, -0.98, 3.95), role="bone_dark", chamfer=0.06)
    m.crystal("heart", radius=0.88, height=2.1, at=(0, -0.2, 3.2), role="amber", base_tip=0.35)
    m.box("clavicle_R", size=(0.9, 0.34, 0.34), at=(0.75, -0.35, 5.2), role="bone", rot=(0, 14, 0), chamfer=0.08, mirror=True)
    # Petits bras griffus, tendus
    tube(m, "arm_R", [(1.15, -0.4, 5.05), (1.75, -0.75, 4.55), (1.55, -1.5, 4.75)], "bone", 0.36, 0.3, mirror=True)
    for k in (-1, 0, 1):
        m.beam(f"claw{k}_R", start=(1.55 + 0.12 * k, -1.5, 4.78), end=(1.5 + 0.26 * k, -2.1, 4.5), role="bone_dark", width=0.16, depth=0.18, taper=0.15, mirror=True)
    # Crâne énorme, gueule ouverte
    m.box("skull", size=(1.95, 1.7, 1.25), at=(0, -0.1, 6.5), role="bone", chamfer=0.28)
    m.box("snout", size=(1.6, 1.9, 0.85), at=(0, -1.65, 6.35), role="bone", chamfer=0.2, taper=(0.82, 0.8), axis="y")
    m.box("nose", size=(0.9, 0.5, 0.34), at=(0, -2.3, 6.75), role="bone_dark", chamfer=0.1)
    m.box("nostril_R", size=(0.2, 0.14, 0.18), at=(0.3, -2.58, 6.62), role="ink", mirror=True)
    m.box("ridge_R", size=(0.36, 1.35, 0.36), at=(0.66, -0.75, 7.1), role="bone_dark", rot=(10, 12, 0), chamfer=0.08, mirror=True)
    m.box("socket_R", size=(0.16, 0.62, 0.5), at=(0.95, -0.62, 6.62), role="ink", chamfer=0.04, mirror=True)
    m.box("socket_f_R", size=(0.5, 0.2, 0.4), at=(0.64, -0.94, 6.78), role="ink", mirror=True)
    m.box("eye_R", size=(0.2, 0.34, 0.26), at=(0.99, -0.66, 6.64), role="eye", mirror=True)
    m.box("eye_f_R", size=(0.3, 0.2, 0.22), at=(0.66, -1.0, 6.82), role="eye", mirror=True)
    m.box("jaw", size=(1.45, 2.3, 0.42), at=(0, -1.15, 5.35), role="bone", chamfer=0.12, taper=(0.8, 1.0), axis="y", rot=(24, 0, 0))
    m.box("hinge_R", size=(0.34, 0.6, 1.1), at=(0.78, -0.2, 5.85), role="bone_dark", chamfer=0.1, mirror=True)
    m.box("throat", size=(1.0, 0.5, 0.6), at=(0, -0.65, 5.85), role="amber", chamfer=0.1)
    for i in range(6):
        y = -0.95 - 0.28 * i
        m.prism(f"tooth{i}_R", radius=0.13, height=0.42 if i % 2 else 0.32, at=(0.68 - 0.02 * i, y, 5.82), role="bone", sides=4, taper=0.05, rot=(180, 0, 0), mirror=True)
        yy, zz = -0.55 - 0.3 * i, 5.75 - 0.14 * i
        m.prism(f"tooth_low{i}_R", radius=0.12, height=0.32, at=(0.6 - 0.025 * i, yy, zz), role="bone", sides=4, taper=0.05, mirror=True)
    for i, x in enumerate((-0.4, -0.13, 0.13, 0.4)):
        m.prism(f"fang{i}", radius=0.14, height=0.5 if i in (0, 3) else 0.34, at=(x, -2.48, 5.78), role="bone", sides=4, taper=0.05, rot=(180, 0, 0))
    # Crête de cristal
    for i, (y, h) in enumerate(((-0.45, 0.75), (0.05, 1.0), (0.5, 0.8))):
        m.crystal(f"crest{i}", radius=0.26, height=h, at=(0, y, 7.02), role="amber", rot=(-14 * i, 0, 0))
    # Groupe a : blocs d'ambre ; groupe b : éclats de roche
    for i, (x, y, deg) in enumerate(orbit_points(5, 3.95, 18)):
        m.crystal(f"spa_amber{i}", radius=0.42, height=1.0, at=(x, y, 3.4 + 0.5 * (i % 2)), role="amber", base_tip=0.3, rot=(12, 0, deg))
    for i, (x, y, deg) in enumerate(orbit_points(7, 3.7, 0)):
        m.box(f"spb_stone{i}", size=(0.5 + 0.12 * (i % 3), 0.42, 0.4), at=(x, y, 1.5 + 0.22 * (i % 3)), role="rock" if i % 2 else "rock_dark", chamfer=0.12, rot=(20 * i, 15, deg))
    return m


def horned_titan():
    # Titan cornu : colosse à collerette peinte et trois cornes, armure de temple moussue, un volcan en éruption
    # sur le dos, queue-massue. Un anneau de tablettes gravées tourne autour de lui
    m = new(
        "HornedTitan",
        hide=R("#4FA65A", mottle=("#449550", 0.22, 5)), hide_dark=R("#2F7046"), belly=F("#F2D88A"), frill=F("#FF8A3A"), frill_in=F("#C43A3A"), horn=F("#FFF3D6"), horn_dark=F("#D8B98A"),
        stone=R("#8E8A7C", mottle=("#7E7A6C", 0.25, 5)), stone_dark=R("#5F5C54"), basalt=R("#4A3C3E"), moss=R("#86C840"), gold=F("#F7BC3E"), ink=F(INK), lava=G("#FF6A14"), rune=G("#2FE8D0"),
    )
    # Jambes, pieds griffus, jupe de pierre
    m.box("foot_R", size=(1.35, 1.6, 0.6), at=(0.98, -0.2, 0.3), role="hide_dark", chamfer=0.16, mirror=True)
    for k in (-1, 0, 1):
        m.box(f"nail{k}_R", size=(0.32, 0.34, 0.36), at=(0.98 + 0.4 * k, -1.05, 0.2), role="horn", chamfer=0.08, mirror=True)
    m.box("leg_R", size=(1.15, 1.3, 1.4), at=(0.92, 0, 1.2), role="hide", chamfer=0.25, mirror=True)
    m.box("kneecap_R", size=(0.8, 0.3, 0.65), at=(0.95, -0.7, 1.3), role="stone", chamfer=0.1, mirror=True)
    m.box("hips", size=(2.6, 1.9, 0.75), at=(0, 0, 2.05), role="hide_dark", chamfer=0.2)
    m.box("skirt", size=(1.1, 0.3, 1.1), at=(0, -1.0, 1.75), role="stone", chamfer=0.08)
    m.stamp("skirt", "front", at=(0, 0), rows=["XXXXX", "X...X", "X.X.X", "X.XXX", "X...."], legend={"X": "#4E4A42"}, cell=0.14)
    m.box("belt", size=(2.75, 2.05, 0.32), at=(0, 0, 2.35), role="gold", chamfer=0.08)
    # Torse massif, ventre clair, plastron de temple
    m.box("torso", size=(3.0, 2.2, 2.1), at=(0, 0.1, 3.5), role="hide", chamfer=0.38, taper=(1.15, 1.0))
    for i in range(3):
        m.box(f"belly{i}", size=(1.5 + 0.12 * i, 0.18, 0.36), at=(0, -1.02, 2.78 + 0.42 * i), role="belly", chamfer=0.06)
    m.box("plate", size=(1.9, 0.3, 0.85), at=(0, -1.12, 4.2), role="stone", chamfer=0.1)
    gem(m, "core", (0, -1.32, 4.2), 0.46, "gold", "rune")
    # Épaulières en blocs de temple moussus, bras, poings
    m.box("pauldron_R", size=(1.65, 1.9, 0.75), at=(2.1, 0.05, 4.65), role="stone", chamfer=0.15, rot=(0, 10, 0), mirror=True)
    m.box("pauldron2_R", size=(1.25, 1.5, 0.5), at=(2.05, 0.05, 5.2), role="stone_dark", chamfer=0.12, rot=(0, 10, 0), mirror=True)
    m.box("pmoss_R", size=(1.3, 1.1, 0.18), at=(2.0, 0.2, 5.48), role="moss", chamfer=0.06, rot=(0, 10, 0), mirror=True)
    m.box("prune_R", size=(0.7, 0.14, 0.16), at=(2.15, -0.94, 4.65), role="rune", rot=(0, 10, 0), mirror=True)
    m.prism("pspike_R", radius=0.3, height=1.0, at=(2.95, 0.05, 4.95), role="horn", sides=6, taper=0.05, rot=(0, 55, 0), mirror=True)
    tube(m, "arm_R", curve([(1.9, 0, 4.35), (2.6, -0.2, 3.6), (2.7, -0.65, 2.7)], 4), "hide", 1.05, 0.95, mirror=True)
    m.box("bracer_R", size=(1.3, 1.3, 0.75), at=(2.7, -0.55, 2.9), role="stone", chamfer=0.14, mirror=True)
    m.box("bracer_rune_R", size=(0.65, 0.14, 0.14), at=(2.7, -1.23, 2.9), role="rune", mirror=True)
    m.box("fist_R", size=(1.25, 1.3, 1.0), at=(2.72, -0.75, 2.0), role="hide_dark", chamfer=0.25, mirror=True)
    for k in (-1, 0, 1):
        m.box(f"claw{k}_R", size=(0.26, 0.4, 0.3), at=(2.72 + 0.36 * k, -1.45, 1.75), role="horn", taper=0.6, mirror=True)
    # Collerette : éventail de plaques, pointes, motif peint
    n = 11
    for i in range(n):
        a = math.radians(-22 + 224 * i / (n - 1))
        c, s = math.cos(a), math.sin(a)
        m.beam(f"frill{i}", start=(c * 0.5, 0.1, 5.5 + s * 0.5), end=(c * 2.15, 0.35, 5.5 + s * 2.0), role="frill", width=0.34, depth=0.98, taper=1.15, chamfer=0.06)
        m.beam(f"frill_in{i}", start=(c * 0.9, -0.02, 5.5 + s * 0.85), end=(c * 1.65, 0.1, 5.5 + s * 1.55), role="frill_in" if i % 2 else "belly", width=0.3, depth=0.46)
        m.beam(f"frill_tip{i}", start=(c * 2.1, 0.35, 5.5 + s * 1.95), end=(c * 2.75, 0.4, 5.5 + s * 2.55), role="horn", width=0.34, depth=0.5, taper=0.1)
    # Tête : museau à bec, cornes, yeux
    m.box("head", size=(1.75, 1.6, 1.35), at=(0, -0.65, 5.45), role="hide", chamfer=0.3)
    m.box("snout", size=(1.25, 1.1, 0.95), at=(0, -1.75, 5.2), role="hide", chamfer=0.22, taper=(0.8, 0.85), axis="y")
    m.box("beak", size=(0.8, 0.7, 0.7), at=(0, -2.4, 5.1), role="horn_dark", chamfer=0.14, taper=(0.5, 0.6), axis="y")
    m.box("beak_low", size=(0.7, 0.9, 0.24), at=(0, -2.05, 4.68), role="horn_dark", chamfer=0.06)
    m.box("eye_R", size=(0.42, 0.16, 0.26), at=(0.6, -1.48, 5.68), role="lava", rot=(0, 18, 0), mirror=True)
    m.box("brow_R", size=(0.75, 0.5, 0.28), at=(0.6, -1.35, 5.95), role="hide_dark", rot=(0, -16, 0), chamfer=0.08, mirror=True)
    horn = curve([(0.6, -1.0, 6.0), (0.95, -1.6, 6.65), (1.2, -2.4, 7.1), (1.2, -3.1, 7.75)], 7)
    tube(m, "horn_R", horn, "horn", 0.62, 0.12, mirror=True)
    m.box("horn_ring_R", size=(0.78, 0.78, 0.28), at=(0.68, -1.12, 6.12), role="gold", chamfer=0.08, rot=(42, 18, 0), mirror=True)
    tube(m, "nose_horn", curve([(0, -1.95, 5.6), (0, -2.15, 6.05), (0.001, -2.6, 6.5)], 3), "horn", 0.46, 0.12)
    # Volcan dans le dos, coulées et gerbe de lave
    m.box("cone0", size=(2.7, 1.6, 1.3), at=(0, 1.55, 4.1), role="basalt", chamfer=0.25, taper=(0.8, 0.85))
    m.box("cone1", size=(2.0, 1.4, 1.2), at=(0, 1.6, 5.25), role="basalt", chamfer=0.22, taper=(0.75, 0.85))
    m.box("cone2", size=(1.4, 1.2, 1.2), at=(0, 1.65, 6.35), role="basalt", chamfer=0.18, taper=(0.8, 0.85))
    m.box("cone3", size=(1.2, 1.1, 1.1), at=(0, 1.65, 7.3), role="basalt", chamfer=0.16, taper=(1.15, 1.1))
    m.box("crater", size=(1.0, 0.95, 0.2), at=(0, 1.65, 7.85), role="lava", chamfer=0.05)
    for i, (x0, x1, x2) in enumerate(((0.0, 0.25, -0.1), (-0.45, -0.75, -0.6), (0.45, 0.7, 1.0))):
        tube(m, f"flow{i}", [(x0, 2.2, 7.8), (x1, 2.3, 6.0), (x2, 2.42, 4.6), (x2 * 1.1, 2.45, 3.7)], "lava", 0.3, 0.22, chamfer=0)
    for i, (dx, dy, h) in enumerate(((0.02, 0, 1.6), (-0.5, 0.1, 1.15), (0.5, 0.1, 1.2), (-0.95, 0.2, 0.6), (0.95, 0.2, 0.65))):
        tube(m, f"burst{i}", curve([(dx * 0.3, 1.65, 7.8), (dx * 0.7, 1.65 + dy, 7.8 + h * 0.6), (dx * 1.35, 1.65 + dy * 2, 7.8 + h)], 3), "lava", 0.46, 0.12)
    # Queue-massue
    tube(m, "tail", curve([(0, 1.1, 2.2), (0.6, 2.0, 1.6), (1.7, 2.5, 1.2), (2.7, 2.1, 1.35)], 7), "hide", 0.95, 0.5, alt="hide_dark")
    m.box("club", size=(1.0, 1.0, 0.95), at=(3.05, 1.85, 1.5), role="stone", chamfer=0.24)
    for i, (dx, dy, dz, rx, ry) in enumerate(((0.55, 0, 0, 0, 90), (0, -0.55, 0, 90, 0), (0, 0, 0.5, 0, 0))):
        m.prism(f"club_spike{i}", radius=0.2, height=0.5, at=(3.05 + dx, 1.85 + dy, 1.5 + dz), role="horn", sides=4, taper=0.05, rot=(rx, ry, 0))
    # Groupe a : tablettes gravées ; leurs runes forment la partie lumineuse du groupe
    for i, (x, y, deg) in enumerate(orbit_points(8, 4.1, 10)):
        a = math.radians(deg)
        m.box(f"spa_tab{i}", size=(1.15, 0.28, 0.8), at=(x, y, 1.15), role="stone" if i % 2 else "stone_dark", chamfer=0.08, rot=(0, 0, deg + 90))
        m.box(f"spa_rune{i}", size=(0.4, 0.14, 0.4), at=(x + 0.14 * math.cos(a), y + 0.14 * math.sin(a), 1.15), role="rune", rot=(0, 45 * (i % 2), deg + 90))
    return m


# --- 33 et 34 : Ville néon ---------------------------------------------------------------------------------------


def edge_box(m, name, size, at, role, line, t=0.1, **k):
    # Plaque sombre dont l'arête du bas et celle du haut, côté face, sont des tubes lumineux
    x, y, z = at
    w, d, h = size
    m.box(name, size=size, at=at, role=role, **k)
    tag, suf = (name[:-2], "_R") if name.endswith("_R") else (name, "")
    for j, dz in ((0, -h / 2 + t), (1, h / 2 - t)):
        m.box(f"{tag}_ln{j}{suf}", size=(w * 0.82, t, t), at=(x, y - d / 2 - t * 0.2, z + dz), role=line, mirror=k.get("mirror", False))


def neon_oni():
    # Oni néon : masque d'ogre aux grandes cornes lumineuses, armure laquée noire bordée de tubes, crinière de
    # câbles, deux massues d'énergie. Un cercle de huit haut-parleurs-tambours tourne dans son dos
    m = new(
        "NeonOni",
        armor=R("#3E3A78"), armor_dark=R("#28244E"), plate=F("#5A54B4"), mask=F("#F02E54"), mask_dark=F("#A81440"), white=F("#FFF6E8"), black=F("#1B1834"),
        ink=F(INK), pink=G("#FF2FB4"), cyan=G("#1FE0FF"), yellow=G("#FFD91F"),
    )
    # Jambes : bottes, genouillères, tubes
    edge_box(m, "boot_R", (1.2, 1.5, 0.75), (0.95, -0.15, 0.375), "armor_dark", "cyan", chamfer=0.12, mirror=True)
    m.box("leg_R", size=(1.0, 1.1, 1.3), at=(0.92, 0, 1.35), role="armor", chamfer=0.16, mirror=True)
    edge_box(m, "knee_R", (1.05, 0.5, 0.7), (0.95, -0.55, 1.55), "plate", "pink", chamfer=0.1, mirror=True)
    # Jupe de plaques étagées
    for i, (x, rz) in enumerate(((0.0, 0), (0.85, 8), (1.5, 20))):
        suf = "_R" if i else ""
        for k in range(2):
            m.box(f"skirt{i}{k}{suf}", size=(0.85, 0.3, 0.62), at=(x, -0.95 + 0.3 * i, 2.35 - 0.5 * k), role="plate" if k else "armor", chamfer=0.06, rot=(-10, -rz, 0), mirror=i > 0)
            m.box(f"skirt_ln{i}{k}{suf}", size=(0.7, 0.12, 0.1), at=(x * 1.02, -1.1 + 0.3 * i - 0.06 * k, 2.1 - 0.5 * k), role="pink" if k else "cyan", rot=(-10, -rz, 0), mirror=i > 0)
    m.box("waist", size=(2.1, 1.5, 0.9), at=(0, 0, 2.45), role="black", chamfer=0.15)
    m.box("rope", size=(2.4, 1.8, 0.42), at=(0, 0, 2.85), role="white", chamfer=0.14)
    for i, x in enumerate((-0.7, 0.0, 0.7)):
        m.box(f"tag{i}", size=(0.34, 0.1, 0.6), at=(x, -0.98, 2.5), role="yellow")
    # Torse laqué, poitrail à équaliseur
    m.box("torso", size=(2.8, 1.9, 1.9), at=(0, 0, 3.85), role="armor", chamfer=0.28, taper=(1.2, 1.0))
    m.box("screen", size=(1.9, 0.2, 1.1), at=(0, -0.98, 3.95), role="black", chamfer=0.08)
    for i, h in enumerate((0.35, 0.6, 0.85, 0.5, 0.75, 0.95, 0.45)):
        m.box(f"eq{i}", size=(0.16, 0.12, h), at=(-0.69 + 0.23 * i, -1.1, 3.48 + h / 2), role=("cyan", "pink", "yellow")[i % 3])
    m.box("collar", size=(2.0, 1.7, 0.4), at=(0, 0.05, 4.95), role="plate", chamfer=0.1)
    # Épaulières en trois lames
    for k in range(3):
        m.box(f"sode{k}_R", size=(1.5 - 0.12 * k, 1.75 - 0.15 * k, 0.4), at=(2.15 + 0.18 * k, 0, 4.85 - 0.45 * k), role="armor" if k % 2 == 0 else "plate", rot=(0, 24, 0), chamfer=0.09, mirror=True)
        m.box(f"sode_ln{k}_R", size=(1.3 - 0.12 * k, 0.12, 0.1), at=(2.2 + 0.18 * k, -0.9 + 0.075 * k, 4.72 - 0.45 * k), role="pink" if k % 2 == 0 else "cyan", rot=(0, 24, 0), mirror=True)
    # Bras levés, massues d'énergie à pointes
    tube(m, "arm_R", curve([(1.9, 0, 4.3), (2.75, -0.25, 3.95), (3.15, -0.8, 4.6)], 4), "armor_dark", 0.86, 0.78, mirror=True)
    m.box("bracer_R", size=(0.98, 0.98, 0.62), at=(3.1, -0.72, 4.45), role="plate", chamfer=0.1, rot=(30, 12, 0), mirror=True)
    m.box("hand_R", size=(0.7, 0.7, 0.62), at=(3.28, -1.05, 4.95), role="mask", chamfer=0.14, rot=(20, 12, 0), mirror=True)
    c0, c1 = (3.15, -1.0, 4.4), (4.0, -1.55, 7.3)

    def at(t):
        return tuple(a + (b - a) * t for a, b in zip(c0, c1))

    m.beam("grip_R", start=c0, end=at(0.34), role="black", width=0.3, depth=0.3, mirror=True)
    m.beam("club_R", start=at(0.32), end=c1, role="plate", width=0.52, depth=0.52, taper=1.5, chamfer=0.1, mirror=True)
    for k, t in enumerate((0.42, 0.6, 0.78, 0.95)):
        w = 0.52 * (1 + 0.5 * (t - 0.32) / 0.68) + 0.14
        m.beam(f"band{k}_R", start=at(t - 0.022), end=at(t + 0.022), role="cyan" if k % 2 else "pink", width=w, depth=w, mirror=True)
    for k, t in enumerate((0.51, 0.69, 0.87)):
        x, y, z = at(t)
        for j, (dx, dy) in enumerate(((0.55, 0), (-0.55, 0), (0, -0.55))):
            m.beam(f"stud{k}{j}_R", start=(x, y, z), end=(x + dx, y + dy, z + 0.1), role="yellow", width=0.26, depth=0.26, taper=0.15, mirror=True)
    # Masque d'ogre
    m.box("head", size=(1.9, 1.6, 1.6), at=(0, 0, 5.85), role="black", chamfer=0.25)
    m.box("mask", size=(1.85, 0.5, 1.55), at=(0, -0.75, 5.85), role="mask", chamfer=0.2)
    m.box("cheek_R", size=(0.5, 0.35, 0.6), at=(0.72, -0.95, 5.5), role="mask_dark", chamfer=0.12, mirror=True)
    m.box("brow_R", size=(1.0, 0.4, 0.32), at=(0.48, -1.0, 6.3), role="mask_dark", rot=(0, -22, 0), chamfer=0.1, mirror=True)
    m.box("eye_R", size=(0.5, 0.16, 0.24), at=(0.46, -1.03, 6.0), role="yellow", rot=(0, -14, 0), mirror=True)
    m.box("nose", size=(0.42, 0.45, 0.36), at=(0, -1.08, 5.75), role="mask", chamfer=0.1)
    m.box("grin", size=(1.3, 0.2, 0.46), at=(0, -0.98, 5.32), role="ink", chamfer=0.06)
    for i in range(5):
        m.box(f"tooth{i}", size=(0.2, 0.14, 0.2), at=(-0.44 + 0.22 * i, -1.1, 5.42), role="white")
    m.box("tusk_R", size=(0.24, 0.24, 0.62), at=(0.55, -1.12, 5.48), role="white", taper=0.2, rot=(0, 10, 0), mirror=True)
    # Grandes cornes à segments lumineux
    horn = curve([(0.65, -0.35, 6.5), (1.35, -0.45, 6.95), (1.75, -0.5, 7.8), (1.35, -0.55, 8.7)], 8)
    tube(m, "horn_R", horn, "armor_dark", 0.6, 0.16, mirror=True, alt="pink")
    m.box("crest", size=(0.5, 0.3, 0.9), at=(0, -0.72, 6.85), role="yellow", taper=0.2)
    # Crinière de câbles
    for i, (x, ln) in enumerate(((0.2, 2.6), (0.6, 2.9), (0.95, 2.4))):
        pts = curve([(x, 0.6, 6.5), (x * 1.5, 1.3, 6.3), (x * 1.8, 1.5, 6.3 - ln * 0.5), (x * 2.1, 1.9, 6.4 - ln)], 6)
        tube(m, f"cable{i}_R", pts, "black" if i % 2 == 0 else "plate", 0.4, 0.2, mirror=True, alt="cyan" if i % 2 else "pink")
    # Groupe a : cercle de haut-parleurs
    cy, cz, rad = 2.1, 5.3, 3.35
    ring(m, "spa_ring", (0, cy, cz), rad, 16, "black", 0.3, 0.3, tilt=90)
    ring(m, "spa_tube", (0, cy - 0.16, cz), rad, 16, "cyan", 0.12, 0.12, tilt=90)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        x, z = rad * math.cos(a), cz + rad * math.sin(a)
        m.prism(f"spa_drum{i}", radius=0.86, height=0.62, at=(x, cy, z), role="plate" if i % 2 else "mask", sides=10, rot=(90, 0, 0))
        m.prism(f"spa_skin{i}", radius=0.68, height=0.16, at=(x, cy - 0.32, z), role="black", sides=10, rot=(90, 0, 0))
        m.prism(f"spa_glow{i}", radius=0.5, height=0.16, at=(x, cy - 0.38, z), role="pink" if i % 2 else "yellow", sides=10, rot=(90, 0, 0))
        m.prism(f"spa_dot{i}", radius=0.24, height=0.2, at=(x, cy - 0.42, z), role="black", sides=8, rot=(90, 0, 0))
    return m


def holo_hydra():
    # Hydre holographique : trois têtes de dragon mécaniques sur de longs cous à anneaux de lumière, cœur de
    # données, ailes d'écrans hexagonaux, projecteur au sol. Deux anneaux d'hologramme tournent en sens inverse
    m = new(
        "HoloHydra",
        chrome=F("#C8D4F0", shade=0.2), chrome_dark=F("#6E7CB4", shade=0.18), navy=R("#3A4590"), navy_dark=R("#232A5E"), black=F("#15152E"),
        cyan=G("#1FD6FF"), pink=G("#FF38C0"), lime=G("#4CC81A"), violet=G("#9A5CFF"),
    )
    # Projecteur au sol
    m.prism("pad", radius=2.15, height=0.36, at=(0, 0, 0.18), role="navy_dark", sides=12)
    m.prism("pad_glow", radius=1.8, height=0.1, at=(0, 0, 0.4), role="cyan", sides=12)
    m.prism("pad_top", radius=1.5, height=0.2, at=(0, 0, 0.46), role="navy", sides=12)
    # Queue-corps enroulée en spirale qui monte du projecteur
    coil = []
    for i in range(17):
        a = math.radians(60 + 40 * i)
        r = 1.35 - 0.02 * i
        coil.append((r * math.cos(a), r * math.sin(a), 0.75 + 0.105 * i))
    tube(m, "coil", coil, "navy", 0.85, 1.05, alt="chrome_dark")
    m.box("torso", size=(2.3, 1.8, 1.8), at=(0, 0, 3.2), role="navy", chamfer=0.32, taper=(1.2, 1.05))
    for i in range(3):
        m.box(f"chest{i}", size=(1.45 + 0.15 * i, 0.22, 0.4), at=(0, -0.95, 2.6 + 0.48 * i), role="chrome", chamfer=0.07)
    m.prism("core_rim", radius=0.62, height=0.2, at=(0, -1.06, 3.3), role="black", sides=6, rot=(90, 0, 0))
    m.prism("core", radius=0.45, height=0.2, at=(0, -1.14, 3.3), role="pink", sides=6, rot=(90, 0, 0))
    m.box("shoulder_R", size=(1.2, 1.4, 1.0), at=(1.5, 0, 3.95), role="chrome", chamfer=0.24, mirror=True)
    m.box("shoulder_ln_R", size=(0.8, 0.12, 0.14), at=(1.5, -0.72, 3.95), role="cyan", mirror=True)
    # Pattes avant griffues
    tube(m, "arm_R", curve([(1.7, -0.1, 3.7), (2.35, -0.5, 3.1), (2.15, -1.25, 2.75)], 4), "chrome_dark", 0.62, 0.5, mirror=True)
    for k in (-1, 0, 1):
        m.beam(f"claw{k}_R", start=(2.12 + 0.18 * k, -1.3, 2.75), end=(2.05 + 0.36 * k, -1.95, 2.45), role="cyan", width=0.18, depth=0.2, taper=0.15, mirror=True)

    def head(tag, x, y, z, yaw, s, glow):
        # Tête de dragon tournée de `yaw` degrés ; les pièces sont placées dans son repère
        a = math.radians(yaw)

        def p(dx, dy, dz):
            return (x + (dx * math.cos(a) - dy * math.sin(a)) * s, y + (dx * math.sin(a) + dy * math.cos(a)) * s, z + dz * s)

        def b(nm, size, d, role, rx=0, **k):
            if k.get("chamfer"):
                k["chamfer"] *= s
            m.box(f"{nm}{tag}", size=tuple(v * s for v in size), at=p(*d), role=role, rot=(rx, 0, yaw), **k)

        b("skull", (1.35, 1.3, 1.0), (0, 0, 0), "navy", chamfer=0.22)
        b("cheek1", (0.3, 0.9, 0.7), (0.72, 0.05, -0.1), "chrome", chamfer=0.08)
        b("cheek2", (0.3, 0.9, 0.7), (-0.72, 0.05, -0.1), "chrome", chamfer=0.08)
        b("muzzle", (1.0, 1.25, 0.55), (0, -1.1, 0.05), "chrome", chamfer=0.14)
        b("nose", (0.7, 0.4, 0.25), (0, -1.55, 0.4), "navy_dark", chamfer=0.06)
        b("jaw", (0.85, 1.3, 0.28), (0, -0.95, -0.62), "chrome_dark", rx=16, chamfer=0.07)
        b("mouth", (0.62, 0.95, 0.2), (0, -0.85, -0.33), glow)
        b("visor", (1.3, 0.22, 0.3), (0, -0.62, 0.28), glow)
        b("brow", (1.45, 0.5, 0.2), (0, -0.5, 0.5), "navy_dark", chamfer=0.05)
        for j, dx in enumerate((-0.38, 0.38)):
            b(f"fang{j}", (0.16, 0.16, 0.34), (dx, -1.55, -0.35), "chrome", taper=2.2)
        for j, side in enumerate((-1, 1)):
            q0, q1, q2 = p(side * 0.45, 0.3, 0.45), p(side * 0.75, 0.95, 0.95), p(side * 0.8, 1.6, 1.75)
            m.beam(f"horn{j}{tag}", start=q0, end=q1, role="chrome_dark", width=0.34 * s, depth=0.34 * s, taper=0.8)
            m.beam(f"hornt{j}{tag}", start=q1, end=q2, role=glow, width=0.28 * s, depth=0.28 * s, taper=0.15)
        for j in range(3):
            b(f"fin{j}", (0.14, 0.42, 0.6 - 0.1 * j), (0, -0.1 + 0.45 * j, 0.72 - 0.06 * j), glow, rx=-25, taper=0.2)

    # Trois cous : segments de métal, anneaux lumineux
    necks = (
        ("c", [(0, 0.2, 4.0), (0, 0.75, 4.9), (0, 0.6, 5.9), (0, -0.1, 6.75)], "cyan", 0.95, 0.78),
        ("r", [(0.7, 0.1, 4.0), (1.85, 0.45, 4.6), (2.75, 0.2, 5.3), (2.6, -0.7, 5.85)], "pink", 0.82, 0.62),
        ("l", [(-0.7, 0.1, 4.0), (-1.85, 0.45, 4.6), (-2.75, 0.2, 5.3), (-2.6, -0.7, 5.85)], "lime", 0.82, 0.62),
    )
    for tag, ctrl, glow, w0, w1 in necks:
        pts = curve(ctrl, 10)
        tube(m, f"neck{tag}", pts, "navy", w0, w1, alt="chrome_dark")
        for i in range(1, 10, 2):  # bague lumineuse au bout de chaque segment
            (x0, y0, z0), (x1, y1, z1) = pts[i], pts[i + 1]
            w = (w0 + (w1 - w0) * i / 10) * 1.1
            m.beam(f"halo{tag}{i}", start=pts[i], end=(x0 + (x1 - x0) * 0.35, y0 + (y1 - y0) * 0.35, z0 + (z1 - z0) * 0.35), role=glow, width=w, depth=w, chamfer=0.2 * w)
    head("c", 0, -0.6, 7.15, 0, 1.12, "cyan")
    head("r", 2.6, -1.15, 6.1, 22, 0.88, "pink")
    head("l", -2.6, -1.15, 6.1, -22, 0.88, "lime")
    # Ailes d'écrans hexagonaux
    m.beam("spar_R", start=(1.2, 0.85, 4.2), end=(3.7, 1.4, 5.0), role="chrome_dark", width=0.3, depth=0.36, taper=0.6, mirror=True)
    for i, (x, z, rad, role) in enumerate(((2.15, 3.7, 0.72, "violet"), (3.35, 4.35, 0.78, "cyan"), (3.3, 2.95, 0.66, "pink"), (4.4, 5.15, 0.66, "violet"), (4.35, 3.75, 0.56, "cyan"))):
        y = 1.15 + 0.06 * i
        m.prism(f"hex{i}_R", radius=rad, height=0.14, at=(x, y, z), role=role, sides=6, rot=(90, 0, 0), mirror=True)
        m.prism(f"hexin{i}_R", radius=rad * 0.8, height=0.2, at=(x, y - 0.02, z), role="navy_dark", sides=6, rot=(90, 0, 0), mirror=True)
        for j in range(2):
            m.box(f"code{i}{j}_R", size=(rad * (0.8 - 0.3 * j), 0.1, 0.1), at=(x - 0.08 * j, y - 0.14, z + 0.16 - 0.3 * j), role=role, mirror=True)
    # Groupes a et b : anneaux d'hologramme
    ring(m, "spa_holo", (0, 0, 1.15), 3.3, 24, "cyan", 0.34, 0.1, skip=(2, 3, 8, 13, 14, 19, 20))
    ring(m, "spa_holo2", (0, 0, 1.15), 2.85, 20, "cyan", 0.14, 0.1, skip=(5, 11, 16))
    ring(m, "spb_holo", (0, 0, 2.1), 3.75, 28, "pink", 0.2, 0.1, skip=(0, 1, 2, 9, 10, 15, 16, 17, 23))
    for i, (x, y, deg) in enumerate(orbit_points(4, 3.75, 45)):
        m.box(f"spb_cube{i}", size=(0.46, 0.46, 0.46), at=(x, y, 2.35), role="pink", rot=(35, 35, deg))
    return m


BUILDERS.update({  # noqa: F821
    "FossilTyrant": fossil_tyrant,
    "HornedTitan": horned_titan,
    "NeonOni": neon_oni,
    "HoloHydra": holo_hydra,
})
