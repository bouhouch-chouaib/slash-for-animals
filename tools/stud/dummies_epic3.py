# Mannequins 35 à 38 : Enfer et Paradis. Suite de dummies_epic.py, à lancer après lui (aides et conventions y sont
# décrites) :
#   exec(open(r"<dépôt>/tools/stud/dummies_epic3.py", encoding="utf-8").read())


# --- 35 et 36 : Enfer --------------------------------------------------------------------------------------------


def ember_phoenix():
    # Phénix des braises : immense oiseau de feu aux ailes déployées en trois rangs de plumes, longue traîne à
    # ocelles, posé sur un brasier de fer. Un cercle de flammes et des braises tournent autour de lui
    m = new(
        "EmberPhoenix",
        red=F("#E5322B", shade=0.2), crimson=R("#A81C2E"), orange=F("#FF7A22", shade=0.16), gold=F("#FFC236", shade=0.1), cream=F("#FFEFC0"), beak=F("#FFB02E"), iron=R("#453C4C"),
        iron_light=F("#7A6C84"), ink=F(INK), flame=G("#FF6A0A"), hot=G("#FFC81F"), eye=G("#4DF0FF"),
    )
    # Brasier : pied, vasque hérissée, braises
    m.prism("base", radius=1.7, height=0.4, at=(0, 0, 0.2), role="iron", sides=8, taper=0.85)
    m.prism("stem", radius=0.75, height=0.7, at=(0, 0, 0.7), role="iron", sides=8)
    m.prism("bowl", radius=1.35, height=0.75, at=(0, 0, 1.35), role="iron", sides=8, taper=1.5)
    m.prism("bowl_rim", radius=2.12, height=0.24, at=(0, 0, 1.78), role="iron_light", sides=8)
    m.prism("coals", radius=1.8, height=0.2, at=(0, 0, 1.86), role="flame", sides=8)
    for i, (x, y, deg) in enumerate(orbit_points(8, 2.1, 22.5)):
        m.beam(f"spike{i}", start=(x * 0.95, y * 0.95, 1.75), end=(x * 1.3, y * 1.3, 2.5), role="iron", width=0.34, depth=0.34, taper=0.1)
    for i, (x, y, deg) in enumerate(orbit_points(9, 1.45, 10)):
        h = 0.9 + 0.35 * (i % 3)
        tube(m, f"fire{i}", curve([(x, y, 1.85), (x * 1.18, y * 1.18, 1.85 + h * 0.5), (x * 0.95, y * 0.95, 1.85 + h)], 3), "hot" if i % 2 else "flame", 0.5, 0.1)
    # Serres
    m.beam("leg_R", start=(0.5, 0.1, 3.1), end=(0.62, -0.25, 2.15), role="beak", width=0.34, depth=0.34, mirror=True)
    for k in (-1, 0, 1):
        m.beam(f"talon{k}_R", start=(0.62 + 0.16 * k, -0.3, 2.15), end=(0.62 + 0.36 * k, -1.0, 1.9), role="beak", width=0.24, depth=0.24, taper=0.2, mirror=True)
    # Corps : ventre, plastron de plumes en écailles
    m.box("body", size=(2.0, 1.7, 2.1), at=(0, 0.1, 3.9), role="crimson", chamfer=0.45, taper=(1.15, 1.0))
    for row in range(4):
        n = 4 - row % 2
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.48
            m.box(f"scale{row}{i}", size=(0.52, 0.22, 0.62), at=(x, -0.86 + 0.02 * row, 3.35 + 0.42 * row), role=("gold", "orange", "red", "orange")[row], rot=(12, 180, 0), taper=0.55, chamfer=0.05)
    # Cou en S, tête, bec, aigrette
    tube(m, "neck", curve([(0, 0.1, 4.7), (0, -0.3, 5.3), (0, -0.1, 5.95), (0, -0.35, 6.45)], 6), "red", 1.15, 0.85, alt="orange")
    m.box("head", size=(1.2, 1.35, 1.1), at=(0, -0.55, 6.85), role="red", chamfer=0.28)
    m.box("cheek_R", size=(0.2, 0.75, 0.5), at=(0.6, -0.6, 6.65), role="gold", chamfer=0.06, mirror=True)
    m.box("beak_up", size=(0.6, 0.95, 0.4), at=(0, -1.5, 6.85), role="beak", chamfer=0.08, taper=(0.35, 0.5), axis="y", rot=(8, 0, 0))
    m.beam("beak_hook", start=(0, -1.85, 6.8), end=(0, -2.05, 6.4), role="beak", width=0.2, depth=0.24, taper=0.2)
    m.box("beak_low", size=(0.44, 0.6, 0.18), at=(0, -1.35, 6.5), role="cream", chamfer=0.04)
    m.box("eye_R", size=(0.3, 0.12, 0.24), at=(0.42, -1.22, 7.0), role="eye", rot=(0, 18, 0), mirror=True)
    m.box("eye_side_R", size=(0.12, 0.36, 0.26), at=(0.61, -0.95, 7.02), role="eye", mirror=True)
    m.box("brow_R", size=(0.5, 0.7, 0.18), at=(0.45, -0.95, 7.24), role="crimson", rot=(14, -14, 0), chamfer=0.04, mirror=True)
    for i, (x, l, role) in enumerate(((0.0, 2.1, "hot"), (0.28, 1.75, "flame"), (0.5, 1.3, "hot"))):
        pts = curve([(x, -0.5, 7.3), (x * 1.3, -0.2, 7.3 + l * 0.6), (x * 2.2, 0.5, 7.3 + l)], 4)
        tube(m, f"crest{i}" if i == 0 else f"crest{i}_R", pts, role, 0.42, 0.14, mirror=i > 0)
    # Ailes : os, puis rémiges, secondaires et couvertures
    m.beam("wing_bone_R", start=(0.8, 0.35, 4.6), end=(2.3, 0.55, 5.9), role="crimson", width=0.6, depth=0.85, chamfer=0.14, mirror=True)
    m.box("wrist_R", size=(0.95, 0.6, 0.95), at=(2.35, 0.55, 5.95), role="gold", chamfer=0.2, mirror=True)
    for i, (deg, l) in enumerate(((98, 3.1), (84, 3.5), (70, 3.75), (56, 3.8), (42, 3.65), (28, 3.4), (14, 3.1))):
        feather(m, f"prim{i}", (2.3, 0.75 + 0.03 * i, 5.9), deg, l, "red" if i % 2 else "crimson", "hot" if i % 2 else "flame", 0.72)
    for i, (t, deg, l) in enumerate(((1.0, 0, 2.7), (0.75, -14, 2.7), (0.5, -28, 2.55), (0.25, -42, 2.3), (0.05, -58, 1.95))):
        feather(m, f"sec{i}", (0.9 + 1.4 * t, 0.72 - 0.04 * i, 4.6 + 1.25 * t), deg, l, "orange" if i % 2 else "red", "flame" if i % 2 else "hot", 0.66)
    for i, (t, deg, l) in enumerate(((1.0, 72, 1.9), (1.0, 44, 1.95), (1.0, 16, 1.8), (0.75, -10, 1.7), (0.45, -28, 1.55), (0.15, -48, 1.35))):
        feather(m, f"cov{i}", (0.9 + 1.4 * t, 0.42 - 0.02 * i, 4.6 + 1.25 * t), deg, l, "gold" if i % 2 else "orange", "cream", 0.6)
    # Traîne : longues plumes à ocelles qui retombent de chaque côté et derrière
    for i, (dx, dy, z) in enumerate(((1.3, 1.2, 0.6), (2.5, 1.0, 0.75), (3.4, 0.4, 1.3))):
        pts = curve([(0.25, 0.85, 3.3), (dx * 0.5, 1.5 + dy * 0.3, 3.0), (dx * 0.95, 1.3 + dy * 0.4, z + 0.7), (dx * 1.15, 0.7 + dy * 0.4, z)], 7)
        tube(m, f"train{i}_R", pts, "red" if i % 2 else "orange", 0.42, 0.3, flat=0.6, mirror=True)
        x, y, zz = pts[-1]
        m.box(f"eyelet{i}_R", size=(0.85, 0.2, 0.85), at=(x, y - 0.05, zz), role="gold", rot=(0, 45, 0), chamfer=0.06, mirror=True)
        m.box(f"eyelet_in{i}_R", size=(0.48, 0.2, 0.48), at=(x, y - 0.14, zz), role="flame", rot=(0, 45, 0), mirror=True)
    # Groupe a : cercle de flammes ; groupe b : braises à contre-sens
    for i, (x, y, deg) in enumerate(orbit_points(14, 3.5, 0)):
        a = math.radians(deg)
        tx, ty = -math.sin(a), math.cos(a)
        m.beam(f"spa_fl{i}", start=(x, y, 1.2), end=(x - tx * 0.95, y - ty * 0.95, 1.5 + 0.3 * (i % 2)), role="flame" if i % 2 else "hot", width=0.28, depth=0.5, taper=0.15)
    for i, (x, y, deg) in enumerate(orbit_points(7, 4.0, 12)):
        m.box(f"spb_em{i}", size=(0.34, 0.34, 0.34), at=(x, y, 2.6 + 0.8 * (i % 3)), role="hot" if i % 2 else "flame", rot=(45, 35, deg))
    return m


def infernal_king():
    # Roi de la fournaise : colosse de fer dont la poitrine est une chaudière, cornes de bélier géantes, couronne
    # de flammes, épée de braise dans une main et boule de feu dans l'autre. Derrière lui tourne une roue de huit
    # épées brûlantes ; des maillons de chaîne tournent autour de ses jambes
    m = new(
        "InfernalKing",
        iron=R("#51465A"), iron_dark=R("#352C3E"), iron_light=F("#8A7C98"), red=R("#D22E34", mottle=("#BE2630", 0.2, 5)), red_dark=F("#8E1A2C"), gold=F("#FFBC33"), gold_dark=F("#C07A1E"),
        horn=F("#F6E3BE"), horn_dark=F("#C9A878"), cape=R("#7A1430"), ink=F("#1E0E14"), white=F("#FFF4E0"), flame=G("#FF5A08"), hot=G("#FFC21A"),
    )
    # Bottes, jambes, jupe de mailles
    m.box("boot_R", size=(1.35, 1.65, 0.7), at=(1.0, -0.2, 0.35), role="iron_dark", chamfer=0.14, mirror=True)
    m.box("toe_R", size=(0.9, 0.5, 0.5), at=(1.0, -1.15, 0.28), role="gold", chamfer=0.1, taper=(0.7, 0.8), mirror=True)
    m.box("leg_R", size=(1.1, 1.25, 1.5), at=(0.95, 0, 1.35), role="iron", chamfer=0.16, mirror=True)
    m.box("greave_R", size=(0.9, 0.3, 0.9), at=(0.97, -0.7, 1.35), role="iron_light", chamfer=0.1, mirror=True)
    m.box("greave_fire_R", size=(0.16, 0.14, 0.6), at=(0.97, -0.87, 1.35), role="flame", mirror=True)
    m.box("hips", size=(2.5, 1.8, 0.75), at=(0, 0, 2.25), role="iron_dark", chamfer=0.16)
    m.box("belt", size=(2.75, 2.0, 0.36), at=(0, 0, 2.6), role="gold", chamfer=0.08)
    m.box("tabard", size=(0.95, 0.24, 1.25), at=(0, -1.02, 1.95), role="cape", chamfer=0.05)
    m.box("tabard_hem", size=(1.0, 0.28, 0.16), at=(0, -1.02, 1.36), role="gold")
    # Buckle en tête de diablotin rigolo
    m.box("imp", size=(0.85, 0.35, 0.7), at=(0, -1.12, 2.65), role="gold", chamfer=0.14)
    m.box("imp_eye_R", size=(0.2, 0.1, 0.14), at=(0.2, -1.31, 2.74), role="flame", rot=(0, -20, 0), mirror=True)
    m.box("imp_horn_R", size=(0.2, 0.2, 0.4), at=(0.36, -1.12, 3.05), role="gold_dark", taper=0.15, rot=(0, 24, 0), mirror=True)
    m.box("imp_mouth", size=(0.44, 0.08, 0.12), at=(0, -1.31, 2.5), role="ink")
    # Chaudière : coque, gueule voûtée, feu, grille, rivets
    m.box("torso", size=(3.2, 2.2, 2.3), at=(0, 0.05, 3.95), role="iron", chamfer=0.35, taper=(1.18, 1.0))
    m.box("door", size=(1.9, 0.26, 1.35), at=(0, -1.1, 3.75), role="iron_light", chamfer=0.1)
    m.box("door_top", size=(1.3, 0.26, 0.4), at=(0, -1.1, 4.55), role="iron_light", chamfer=0.1)
    m.box("pit", size=(1.5, 0.2, 1.1), at=(0, -1.18, 3.7), role="flame")
    m.box("pit_top", size=(0.95, 0.2, 0.36), at=(0, -1.18, 4.4), role="flame")
    for i, (x, h) in enumerate(((-0.45, 0.75), (-0.12, 1.05), (0.2, 0.85), (0.5, 0.6))):
        m.box(f"pit_fire{i}", size=(0.32, 0.12, h), at=(x, -1.25, 3.2 + h / 2), role="hot", taper=0.2)
    for i in range(4):
        m.box(f"bar{i}", size=(0.13, 0.2, 1.5), at=(-0.54 + 0.36 * i, -1.34, 3.85), role="iron_dark")
    m.box("bar_h", size=(1.7, 0.2, 0.14), at=(0, -1.38, 3.95), role="iron_dark")
    for i, (x, z) in enumerate(((1.25, 3.2), (1.4, 4.0), (1.5, 4.75))):
        m.box(f"rivet{i}_R", size=(0.24, 0.16, 0.24), at=(x, -1.08, z), role="gold", chamfer=0.06, mirror=True)
    # Cheminées d'épaules, flammes, pauldrons à pointes
    m.box("pauldron_R", size=(1.7, 1.95, 0.95), at=(2.2, 0.05, 4.85), role="iron_dark", chamfer=0.28, rot=(0, 14, 0), mirror=True)
    m.box("pauldron_trim_R", size=(1.8, 2.05, 0.2), at=(2.15, 0.05, 4.48), role="gold", chamfer=0.06, rot=(0, 14, 0), mirror=True)
    for k, (x, h) in enumerate(((1.75, 0.9), (2.3, 1.2), (2.85, 0.95))):
        tube(m, f"pfire{k}_R", curve([(x, 0.05, 5.2), (x + 0.16, 0.1, 5.2 + h * 0.6), (x + 0.02, 0.15, 5.25 + h)], 3), "flame" if k != 1 else "hot", 0.56, 0.12, mirror=True)
    # Cape
    m.box("cape", size=(3.4, 0.3, 4.2), at=(0, 1.35, 2.95), role="cape", chamfer=0.08, rot=(-7, 0, 0))
    for i in range(5):
        m.box(f"cape_tip{i}", size=(0.66, 0.28, 0.7), at=(-1.36 + 0.68 * i, 1.6, 0.75 - 0.12 * (i % 2)), role="cape", rot=(-7, 180, 0), taper=0.25)
    # Bras : droit levé avec l'épée, gauche tendu avec la boule de feu
    tube(m, "armr", curve([(2.0, 0, 4.45), (2.85, -0.4, 3.8), (3.2, -1.1, 4.2)], 4), "red", 0.95, 0.85)
    m.box("bracerr", size=(1.1, 1.1, 0.7), at=(3.12, -0.95, 4.05), role="iron", chamfer=0.12, rot=(40, 10, 0))
    m.box("handr", size=(0.8, 0.8, 0.75), at=(3.3, -1.35, 4.6), role="red", chamfer=0.16)
    m.beam("hilt", start=(3.28, -1.35, 3.75), end=(3.42, -1.4, 5.15), role="ink", width=0.3, depth=0.3)
    m.box("pommel", size=(0.45, 0.45, 0.45), at=(3.26, -1.35, 3.65), role="gold", rot=(0, 45, 0))
    m.box("guard", size=(1.7, 0.45, 0.36), at=(3.42, -1.4, 5.2), role="gold", chamfer=0.08, rot=(0, 6, 0))
    m.beam("sword", start=(3.42, -1.4, 5.25), end=(3.75, -1.5, 8.35), role="iron_dark", width=0.22, depth=0.85, taper=0.9)
    m.beam("sword_tip", start=(3.74, -1.5, 8.3), end=(3.85, -1.53, 9.2), role="iron_dark", width=0.22, depth=0.77, taper=0.08)
    m.beam("sword_core", start=(3.43, -1.4, 5.4), end=(3.77, -1.5, 8.7), role="hot", width=0.32, depth=0.26, taper=0.3)
    for k in range(5):
        z = 5.6 + 0.6 * k
        x = 3.42 + 0.33 * (z - 5.25) / 3.1
        for side in (-1, 1):
            m.beam(f"sfire{k}{side}", start=(x + side * 0.36, -1.45, z), end=(x + side * 0.8, -1.45, z + 0.62), role="flame", width=0.2, depth=0.42, taper=0.12)
    tube(m, "arml", curve([(-2.0, 0, 4.45), (-2.9, -0.35, 3.9), (-3.15, -1.2, 3.9)], 4), "red", 0.95, 0.85)
    m.box("bracerl", size=(1.1, 1.1, 0.7), at=(-3.1, -1.0, 3.88), role="iron", chamfer=0.12, rot=(80, -5, 0))
    m.box("handl", size=(0.9, 0.9, 0.4), at=(-3.18, -1.65, 3.95), role="red", chamfer=0.12)
    for k, (dx, dy) in enumerate(((-0.4, 0.1), (0.4, 0.1), (-0.2, -0.45), (0.2, -0.45))):
        m.beam(f"fingerl{k}", start=(-3.18 + dx, -1.65 + dy, 4.0), end=(-3.18 + dx * 1.25, -1.65 + dy * 1.2, 4.5), role="red_dark", width=0.2, depth=0.2, taper=0.6)
    m.box("ball", size=(0.95, 0.95, 0.95), at=(-3.18, -1.65, 4.9), role="hot", chamfer=0.3)
    for k in range(6):
        a = math.radians(60 * k)
        tube(m, f"ball_fire{k}", [(-3.18 + 0.38 * math.cos(a), -1.65 + 0.38 * math.sin(a), 4.75), (-3.18 + 0.62 * math.cos(a), -1.65 + 0.62 * math.sin(a), 5.25), (-3.18 + 0.3 * math.cos(a), -1.65 + 0.3 * math.sin(a), 5.95 + 0.25 * (k % 2))], "flame", 0.46, 0.12)
    # Tête : mâchoire carrée, crocs, barbe de feu
    m.box("gorget", size=(2.0, 1.7, 0.5), at=(0, 0.05, 5.25), role="gold", chamfer=0.12, taper=0.9)
    m.box("head", size=(1.7, 1.5, 1.5), at=(0, -0.15, 6.2), role="red", chamfer=0.26)
    m.box("jaw", size=(1.5, 0.5, 0.55), at=(0, -0.85, 5.72), role="red_dark", chamfer=0.12)
    m.box("grin", size=(1.1, 0.14, 0.24), at=(0, -1.06, 5.84), role="ink")
    for i in range(4):
        m.box(f"tooth{i}", size=(0.18, 0.12, 0.16), at=(-0.36 + 0.24 * i, -1.12, 5.88), role="white")
    m.box("fang_R", size=(0.22, 0.2, 0.5), at=(0.6, -1.08, 5.98), role="white", taper=0.2, mirror=True)
    m.box("nose", size=(0.4, 0.3, 0.3), at=(0, -0.98, 6.2), role="red_dark", chamfer=0.07)
    m.box("eye_R", size=(0.42, 0.14, 0.22), at=(0.42, -0.94, 6.46), role="hot", rot=(0, -16, 0), mirror=True)
    m.box("brow_R", size=(0.85, 0.36, 0.26), at=(0.46, -0.9, 6.74), role="red_dark", rot=(0, -22, 0), chamfer=0.08, mirror=True)
    for i, (x, zz) in enumerate(((0.0, 4.6), (0.36, 4.9))):
        pts = curve([(x, -0.95, 5.5), (x * 1.1, -1.3, 5.15), (x * 0.8, -1.35, zz)], 3)
        tube(m, "beard0" if i == 0 else "beard1_R", pts, "flame" if i else "hot", 0.46, 0.1, mirror=i > 0)
    # Cornes de bélier enroulées
    horn = curve([(0.75, 0.0, 6.75), (1.5, 0.15, 7.2), (2.25, 0.05, 6.95), (2.45, -0.35, 6.2), (1.95, -0.75, 5.75), (1.5, -0.95, 6.1), (1.6, -1.05, 6.5)], 14)
    tube(m, "horn_R", horn, "horn", 0.82, 0.2, mirror=True, alt="horn_dark")
    # Couronne de fer, flammes
    m.box("crown", size=(1.75, 1.6, 0.4), at=(0, -0.1, 7.05), role="gold", chamfer=0.08)
    for i, (x, y) in enumerate(((0, -0.8), (-0.65, -0.75), (0.65, -0.75), (-0.75, 0.0), (0.75, 0.0), (0, 0.6))):
        h = 0.95 if i == 0 else 0.7
        m.box(f"cspike{i}", size=(0.4, 0.3, h), at=(x, y, 7.2 + h / 2), role="gold", taper=0.2)
    m.box("crown_gem", size=(0.34, 0.14, 0.34), at=(0, -0.95, 7.08), role="hot", rot=(0, 45, 0))
    for i, (x, y, h) in enumerate(((0.02, -0.1, 1.9), (-0.42, 0.0, 1.4), (0.42, 0.0, 1.45), (0.1, 0.35, 1.5))):
        tube(m, f"cfire{i}", curve([(x, y, 7.1), (x * 1.5 + 0.08, y, 7.1 + h * 0.6), (x * 1.1 - 0.05, y, 7.1 + h)], 3), "flame" if i else "hot", 0.62, 0.12)
    # Groupe a : roue d'épées ; groupe b : maillons de chaîne
    cy, cz = 1.95, 5.9
    m.prism("spa_hub", radius=1.1, height=0.4, at=(0, cy, cz), role="iron_dark", sides=8, rot=(90, 0, 0))
    ring(m, "spa_rim", (0, cy, cz), 1.9, 16, "gold", 0.3, 0.26, tilt=90)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        c, s = math.cos(a), math.sin(a)

        def q(r, side=0.0, dy=0.0, c=c, s=s):
            return (r * c - side * s, cy + dy, cz + r * s + side * c)

        m.beam(f"spa_hilt{i}", start=q(0.9), end=q(1.95), role="ink", width=0.24, depth=0.26)
        m.beam(f"spa_guard{i}", start=q(2.0, -0.5), end=q(2.0, 0.5), role="gold", width=0.36, depth=0.26)
        m.beam(f"spa_blade{i}", start=q(2.05), end=q(4.1), role="iron_light", width=0.18, depth=0.62, taper=0.9)
        m.beam(f"spa_tip{i}", start=q(4.08), end=q(4.8), role="iron_light", width=0.18, depth=0.55, taper=0.08)
        m.beam(f"spa_core{i}", start=q(2.1, 0, -0.06), end=q(4.4, 0, -0.06), role="hot" if i % 2 else "flame", width=0.22, depth=0.2, taper=0.3)
    for i, (x, y, deg) in enumerate(orbit_points(18, 3.6, 0)):
        if i % 6 == 5:
            continue
        m.box(f"spb_link{i}", size=(0.95, 0.3, 0.5) if i % 2 else (0.95, 0.5, 0.3), at=(x, y, 1.1 + 0.15 * math.sin(math.radians(2 * deg))), role="iron_light" if i % 2 else "iron_dark", chamfer=0.1, rot=(0, 0, deg + 90))
    return m


# --- 37 et 38 : Paradis ------------------------------------------------------------------------------------------


def solar_lion():
    # Lion solaire : statue de marbre assise, crinière en rayons d'or sur trois rangs, six ailes blanches à pointes
    # dorées, plastron d'or au cœur de lumière. Un soleil tourne derrière sa tête, des étoiles autour de lui
    m = new(
        "SolarLion",
        marble=R("#FFE9C2", shade=0.16), marble_dark=R("#D6CEEE"), smooth=F("#FFF0D2", shade=0.12), white=F("#FFFFFF", shade=0.08), lilac=F("#D9CFF2"), gold=F("#FFC22E"), gold_dark=F("#E0801A"), gold_light=F("#FFE48A"), cloud=F("#FFFFFF", shade=0.16),
        blush=F("#F2B8C6"), ink=F("#5A3A2A"), sun=G("#FFB81A"), sky=G("#3FD8FF"),
    )
    # Nuage et socle de marbre
    for i, (x, y, s, h) in enumerate(((-1.6, -0.6, 1.3, 0.6), (1.6, -0.7, 1.35, 0.62), (-1.45, 0.9, 1.4, 0.7), (1.5, 0.95, 1.35, 0.66), (0, -1.45, 1.5, 0.5), (0, 1.35, 1.6, 0.75))):
        m.box(f"cloud{i}", size=(s, s * 0.9, h), at=(x, y, h / 2), role="cloud", chamfer=0.22)
    m.box("plinth", size=(2.8, 2.5, 0.5), at=(0, 0, 0.6), role="marble_dark", chamfer=0.12)
    m.box("plinth_gold", size=(2.9, 2.6, 0.18), at=(0, 0, 0.82), role="gold", chamfer=0.05)
    # Arrière-train, pattes arrière, queue
    m.box("rump", size=(2.5, 1.7, 1.9), at=(0, 0.65, 1.85), role="marble", chamfer=0.45)
    m.box("haunch_R", size=(0.95, 1.6, 1.5), at=(1.2, 0.3, 1.65), role="marble", chamfer=0.35, mirror=True)
    m.box("hindpaw_R", size=(0.85, 1.15, 0.5), at=(1.3, -0.65, 1.15), role="smooth", chamfer=0.14, mirror=True)
    tube(m, "tail", curve([(0.6, 1.4, 1.6), (1.7, 1.8, 1.5), (2.5, 1.3, 2.0), (2.6, 0.9, 2.9)], 8), "marble", 0.42, 0.32)
    for i, (dx, dz, h) in enumerate(((0.0, 0.0, 1.0), (-0.28, -0.1, 0.75), (0.28, -0.1, 0.75))):
        m.box(f"tuft{i}", size=(0.46, 0.46, h), at=(2.6 + dx, 0.9, 3.15 + dz + h / 2 - 0.2), role="gold" if i else "sun", taper=0.15, rot=(0, 18 * (1 if dx > 0 else -1 if dx < 0 else 0), 0))
    # Poitrail, pattes avant, bracelets
    m.box("chest", size=(2.2, 1.8, 2.3), at=(0, -0.15, 3.0), role="marble", chamfer=0.4, taper=(1.12, 1.0))
    m.box("foreleg_R", size=(0.85, 0.95, 2.1), at=(0.68, -0.85, 2.0), role="marble", chamfer=0.18, mirror=True)
    m.box("paw_R", size=(1.0, 1.25, 0.55), at=(0.7, -1.05, 1.18), role="smooth", chamfer=0.16, mirror=True)
    for k in (-1, 0, 1):
        m.box(f"toe{k}_R", size=(0.2, 0.2, 0.2), at=(0.7 + 0.28 * k, -1.7, 1.05), role="gold", mirror=True)
    m.box("anklet_R", size=(1.0, 1.1, 0.3), at=(0.69, -0.86, 1.75), role="gold", chamfer=0.07, mirror=True)
    m.box("anklet_gem_R", size=(0.24, 0.12, 0.24), at=(0.69, -1.45, 1.75), role="sky", rot=(0, 45, 0), mirror=True)
    for i, (w, z) in enumerate(((1.95, 3.75), (1.5, 3.4), (1.0, 3.08))):
        m.box(f"bib{i}", size=(w, 0.24, 0.42), at=(0, -1.12 - 0.03 * i, z), role=("gold", "gold_light", "gold")[i], chamfer=0.08)
    gem(m, "core", (0, -1.34, 3.55), 0.55, "gold_dark", "sky")
    # Crinière : trois rangs de rayons qui entourent la tête
    hx, hy, hz = 0.0, -0.45, 5.15
    for row, (n, r0, r1, y, role, w) in enumerate(((16, 0.9, 2.75, 0.3, "gold_dark", 0.86), (14, 0.85, 2.3, -0.1, "gold", 0.8), (12, 0.8, 1.85, -0.5, "gold_light", 0.74))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (row % 2)) / n + 0.02
            c, s = math.cos(a), math.sin(a)
            long = r1 * (1.0 if i % 2 == 0 else 0.86)
            m.beam(f"mane{row}_{i}", start=(hx + c * r0 * 0.5, hy + y, hz + s * r0 * 0.5), end=(hx + c * r1 * 0.62, hy + y, hz + s * r1 * 0.62), role=role, width=0.34, depth=w, taper=1.05)
            m.beam(f"manet{row}_{i}", start=(hx + c * r1 * 0.6, hy + y, hz + s * r1 * 0.6), end=(hx + c * long, hy + y - 0.12, hz + s * long), role=role, width=0.34, depth=w * 1.03, taper=0.1)
    # Tête
    m.box("head", size=(1.6, 1.5, 1.5), at=(hx, hy - 0.6, hz), role="smooth", chamfer=0.32)
    m.box("bridge", size=(0.62, 0.8, 0.85), at=(hx, hy - 1.35, hz + 0.1), role="smooth", chamfer=0.14, taper=(0.85, 0.75))
    m.box("pad_R", size=(0.62, 0.62, 0.52), at=(0.29, hy - 1.6, hz - 0.36), role="white", chamfer=0.18, mirror=True)
    m.box("nose", size=(0.56, 0.3, 0.3), at=(hx, hy - 1.8, hz + 0.02), role="ink", chamfer=0.08, rot=(0, 180, 0), taper=0.6)
    for k in range(3):
        m.box(f"whisk{k}_R", size=(0.08, 0.08, 0.08), at=(0.26 + 0.14 * k, hy - 1.92, hz - 0.36 + 0.07 * (k % 2)), role="ink", mirror=True)
    m.box("maw", size=(0.6, 0.4, 0.24), at=(hx, hy - 1.45, hz - 0.66), role="ink")
    m.box("fang_R", size=(0.16, 0.14, 0.26), at=(0.22, hy - 1.72, hz - 0.68), role="white", rot=(0, 180, 0), taper=0.3, mirror=True)
    m.box("chin", size=(0.66, 0.5, 0.26), at=(hx, hy - 1.4, hz - 0.88), role="white", chamfer=0.09)
    m.box("goatee", size=(0.5, 0.36, 0.7), at=(hx, hy - 1.4, hz - 1.25), role="gold", rot=(0, 180, 0), taper=0.25)
    m.box("eye_R", size=(0.42, 0.14, 0.24), at=(0.52, hy - 1.36, hz + 0.26), role="sky", rot=(0, -16, 0), mirror=True)
    m.box("brow_R", size=(0.72, 0.3, 0.2), at=(0.52, hy - 1.34, hz + 0.5), role="gold_dark", rot=(0, -22, 0), chamfer=0.05, mirror=True)
    m.box("ear_R", size=(0.5, 0.3, 0.55), at=(0.82, hy - 0.95, hz + 0.92), role="smooth", chamfer=0.1, rot=(0, 28, 0), taper=0.7, mirror=True)
    m.box("ear_in_R", size=(0.26, 0.12, 0.32), at=(0.82, hy - 1.1, hz + 0.9), role="blush", rot=(0, 28, 0), mirror=True)
    # Couronne
    m.box("diadem", size=(1.35, 0.26, 0.26), at=(hx, hy - 1.28, hz + 0.8), role="gold", chamfer=0.05)
    for i, (x, h) in enumerate(((0, 0.8), (-0.42, 0.55), (0.42, 0.55))):
        m.box(f"dspike{i}", size=(0.32, 0.2, h), at=(x, hy - 1.28, hz + 0.88 + h / 2), role="gold", taper=0.15)
    m.box("diadem_gem", size=(0.26, 0.14, 0.26), at=(hx, hy - 1.43, hz + 0.82), role="sky", rot=(0, 45, 0))
    # Trois paires d'ailes
    for w, (root, fan) in enumerate((
        ((0.95, 0.75, 4.1), ((74, 3.9), (62, 4.3), (50, 4.45), (38, 4.3), (26, 3.9))),
        ((1.05, 0.6, 3.4), ((16, 3.7), (5, 3.85), (-6, 3.65), (-17, 3.2))),
        ((1.1, 0.75, 2.6), ((-14, 2.7), (-26, 2.55), (-38, 2.2))),
    )):
        m.box(f"wroot{w}_R", size=(1.0, 0.65, 1.0 - 0.15 * w), at=root, role="gold", chamfer=0.22, rot=(0, -35 + 25 * w, 0), mirror=True)
        for i, (deg, l) in enumerate(fan):
            feather(m, f"wing{w}{i}", (root[0], root[1] + 0.12 + 0.05 * i, root[2]), deg, l, "white", "gold", 0.78 - 0.06 * w, share=0.22)
            feather(m, f"wcov{w}{i}", (root[0], root[1] - 0.1 + 0.03 * i, root[2]), deg, l * 0.52, "lilac" if i % 2 else "white", "gold_light", 0.6 - 0.05 * w, share=0.2)
    # Groupe a : soleil derrière la tête ; groupe b : auréole et étoiles en orbite
    cy, cz = 1.3, 5.3
    ring(m, "spa_sun", (0, cy, cz), 2.75, 20, "sun", 0.22, 0.28, tilt=90)
    for i in range(12):
        a = math.radians(30 * i)
        c, s = math.cos(a), math.sin(a)
        l = 1.3 if i % 2 == 0 else 0.75
        m.beam(f"spa_ray{i}", start=(c * 2.85, cy, cz + s * 2.85), end=(c * (2.85 + l), cy, cz + s * (2.85 + l)), role="sun" if i % 2 == 0 else "gold", width=0.22, depth=0.62 if i % 2 == 0 else 0.5, taper=0.1)
    for i, (x, y, deg) in enumerate(orbit_points(8, 3.7, 10)):
        z = 1.5 + 0.35 * (i % 2)
        m.box(f"spb_star{i}", size=(0.42, 0.18, 0.42), at=(x, y, z), role="sun", rot=(0, 45, deg + 90))
        m.box(f"spb_starb{i}", size=(0.16, 0.14, 0.95), at=(x, y, z), role="sun", rot=(0, 0, deg + 90))
    ring(m, "spb_trail", (0, 0, 1.2), 3.7, 24, "sky", 0.16, 0.1, skip=(2, 3, 8, 9, 14, 15, 20, 21))
    return m


ISLANDS = (  # une île miniature par biome : dessus, accent, forme de l'accent
    ("#6CD44A", "#2FA04A", "tree"), ("#E8C04A", "#B0702A", "tree"), ("#2FA048", "#F2D23A", "tree"), ("#F2CE7E", "#3FA85A", "cactus"), ("#EAF6FF", "#7CC8F0", "spike"),
    ("#7A8A4A", "#9A5CC8", "ball"), ("#FFDE9A", "#FF6E8E", "cactus"), ("#4A3C40", "#FF6A1E", "spike"), ("#8FA07A", "#D8C89A", "tower"), ("#BFE6FF", "#FFFFFF", "ball"),
    ("#5A4684", "#B07CFF", "spike"), ("#34347A", "#FFD45A", "ball"), ("#8FC86A", "#A8B4CC", "tower"), ("#C8E08A", "#FF9AC0", "tree"), ("#3FB8B0", "#7A4B2C", "tower"),
    ("#FFB0D8", "#7CEBC4", "ball"), ("#5CA84A", "#FF8A3A", "spike"), ("#3A3278", "#2FE8FF", "tower"), ("#8C2434", "#FF7A1E", "spike"), ("#FFFFFF", "#FFCB3A", "tower"),
)


def world_maker():
    # Faiseur de mondes, le dernier mannequin : géant de marbre et d'or à quatre bras, drapé de nuit étoilée, qui
    # porte une île au-dessus de sa tête. Les vingt biomes du jeu tournent autour de lui en deux anneaux d'îles
    # miniatures, et un astrolabe d'or tourne dans son dos
    roles = {}
    for i, (top, accent, _) in enumerate(ISLANDS):
        roles[f"it{i}"] = F(top)
        roles[f"ia{i}"] = F(accent)
    m = new(
        "WorldMaker",
        marble=R("#FFFFFF", shade=0.15), marble_dark=R("#CFC6EA"), smooth=F("#FFFDF8", shade=0.1), gold=F("#FFC22E"), gold_dark=F("#D98A1C"), night=R("#2E3A92", mottle=("#3A4AAA", 0.2, 5)), night_dark=R("#1C2464"),
        rock=F("#9A8CC0"), rock_dark=F("#6E62A0"), grass=R("#62D050"), leaf=F("#FF9AC8"), trunk=F("#8A5A3A"), ink=F(INK), star=G("#FFD84A"), sky=G("#35D6FF"), **roles,
    )
    # Robe de nuit étoilée, ourlet d'or, pans de marbre
    m.prism("hem", radius=2.0, height=0.34, at=(0, 0, 0.17), role="gold", sides=10)
    m.prism("robe", radius=1.95, height=1.7, at=(0, 0, 1.15), role="night", sides=10, taper=0.78)
    m.prism("robe_up", radius=1.55, height=1.1, at=(0, 0, 2.45), role="night", sides=10, taper=0.82)
    for i in range(10):  # étoiles de la robe
        a = math.radians(36 * i + 18)
        r = 1.72 - 0.1 * (i % 3)
        m.box(f"rstar{i}", size=(0.24, 0.14, 0.24), at=(r * math.cos(a), r * math.sin(a), 0.75 + 0.55 * (i % 3)), role="star", rot=(0, 45, 36 * i + 108))
    m.box("panel", size=(1.1, 0.34, 2.5), at=(0, -1.62, 1.5), role="smooth", chamfer=0.08, rot=(-9, 0, 0), taper=(0.8, 1.0))
    m.box("panel_hem", size=(1.2, 0.4, 0.22), at=(0, -1.82, 0.42), role="gold", chamfer=0.05)
    gem(m, "panel_gem", (0, -1.85, 1.5), 0.42, "gold", "sky")
    m.box("sash", size=(2.5, 1.95, 0.42), at=(0, 0, 3.0), role="gold", chamfer=0.1)
    # Torse de marbre aux veines d'or, cœur de lumière
    m.box("torso", size=(2.5, 1.75, 1.9), at=(0, 0, 4.05), role="marble", chamfer=0.32, taper=(1.28, 1.05))
    for pts in (((-1.15, 4.75), (-0.75, 4.35), (-0.85, 3.95), (-0.5, 3.5)), ((1.2, 4.6), (0.85, 4.2), (0.95, 3.75))):
        for i in range(len(pts) - 1):
            m.beam(f"vein{pts[0][0]}{i}", start=(pts[i][0], -0.93, pts[i][1]), end=(pts[i + 1][0], -0.9, pts[i + 1][1]), role="gold", width=0.1, depth=0.12)
    m.prism("heart_rim", radius=0.62, height=0.22, at=(0, -0.95, 4.25), role="gold", sides=8, rot=(90, 0, 0))
    m.prism("heart", radius=0.44, height=0.24, at=(0, -1.02, 4.25), role="sky", sides=8, rot=(90, 0, 0))
    m.box("mantle_R", size=(1.45, 1.75, 0.6), at=(1.7, 0, 5.0), role="gold", chamfer=0.2, rot=(0, 12, 0), mirror=True)
    m.box("mantle2_R", size=(1.1, 1.4, 0.4), at=(1.65, 0, 5.38), role="smooth", chamfer=0.14, rot=(0, 12, 0), mirror=True)
    m.box("mantle_star_R", size=(0.34, 0.14, 0.34), at=(1.75, -0.92, 5.0), role="star", rot=(0, 45, 0), mirror=True)
    # Cape de nuit
    m.box("cape", size=(3.3, 0.3, 4.4), at=(0, 1.3, 2.75), role="night_dark", chamfer=0.1, rot=(-6, 0, 0))
    # Bras du haut, qui portent le monde ; bras du bas, paumes ouvertes sur une étoile
    up = curve([(1.75, 0, 5.0), (2.65, -0.1, 5.6), (2.55, -0.15, 6.8), (1.5, -0.1, 7.95)], 6)
    tube(m, "armu_R", up, "marble", 0.9, 0.62, mirror=True)
    m.box("cuffu_R", size=(0.95, 0.95, 0.36), at=(1.95, -0.12, 7.45), role="gold", chamfer=0.08, rot=(0, -42, 0), mirror=True)
    m.box("handu_R", size=(0.85, 0.8, 0.34), at=(1.3, -0.1, 8.15), role="smooth", chamfer=0.1, rot=(0, -14, 0), mirror=True)
    down = curve([(1.45, -0.1, 4.1), (2.3, -0.45, 3.35), (2.65, -1.3, 3.5)], 5)
    tube(m, "armd_R", down, "marble_dark", 0.78, 0.6, mirror=True)
    m.box("cuffd_R", size=(0.85, 0.5, 0.85), at=(2.62, -1.12, 3.46), role="gold", chamfer=0.08, rot=(8, 0, 0), mirror=True)
    m.box("handd_R", size=(0.75, 0.85, 0.28), at=(2.68, -1.7, 3.52), role="smooth", chamfer=0.09, mirror=True)
    m.box("palm_star_R", size=(0.46, 0.46, 0.46), at=(2.68, -1.7, 4.15), role="star", rot=(45, 35, 0), mirror=True)
    m.box("palm_ray_R", size=(0.13, 0.13, 1.15), at=(2.68, -1.7, 4.15), role="star", mirror=True)
    # Tête : visage lisse, yeux de ciel, voile de nuit, couronne de rayons
    m.box("neck", size=(0.75, 0.75, 0.4), at=(0, 0, 5.15), role="gold", chamfer=0.08)
    m.box("head", size=(1.35, 1.25, 1.45), at=(0, -0.1, 5.95), role="smooth", chamfer=0.3)
    m.box("veil", size=(1.75, 1.2, 1.75), at=(0, 0.25, 6.0), role="night", chamfer=0.28)
    m.box("veil_side_R", size=(0.28, 0.9, 1.5), at=(0.78, -0.2, 5.85), role="night", chamfer=0.08, mirror=True)
    m.box("eye_R", size=(0.36, 0.12, 0.16), at=(0.32, -0.74, 6.0), role="sky", rot=(0, -8, 0), mirror=True)
    m.box("brow", size=(1.15, 0.2, 0.16), at=(0, -0.72, 6.26), role="gold", chamfer=0.04)
    m.box("bridge", size=(0.16, 0.18, 0.5), at=(0, -0.75, 5.95), role="gold")
    m.box("third_eye", size=(0.26, 0.14, 0.26), at=(0, -0.78, 6.48), role="star", rot=(0, 45, 0))
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        l = 1.0 if i % 2 else 0.72
        m.beam(f"ray{i}", start=(math.sin(a) * 0.75, -0.35, 6.2 + math.cos(a) * 0.55), end=(math.sin(a) * (0.75 + l), -0.35, 6.2 + math.cos(a) * (0.55 + l)), role="gold", width=0.22, depth=0.36, taper=0.12)
    # Le monde qu'il porte : île flottante, arbre en fleurs, cascade, lueur
    z = 8.95
    m.prism("w_glow", radius=1.2, height=0.14, at=(0, 0, z - 0.62), role="sky", sides=10)
    m.prism("w_rock", radius=0.75, height=0.75, at=(0, 0, z - 0.4), role="rock", sides=10, taper=2.2)
    m.prism("w_rock_tip", radius=0.22, height=0.6, at=(0, 0, z - 1.0), role="rock_dark", sides=8, taper=3.2)
    m.prism("w_grass", radius=1.75, height=0.34, at=(0, 0, z + 0.1), role="grass", sides=10)
    m.box("w_trunk", size=(0.32, 0.32, 0.9), at=(-0.45, 0.1, z + 0.65), role="trunk")
    m.box("w_leaf", size=(1.35, 1.25, 0.75), at=(-0.45, 0.1, z + 1.3), role="leaf", chamfer=0.24)
    m.box("w_leaf2", size=(0.85, 0.8, 0.5), at=(-0.4, 0.1, z + 1.8), role="leaf", chamfer=0.18)
    m.box("w_mount", size=(1.0, 0.9, 1.0), at=(0.75, 0.35, z + 0.7), role="rock", taper=0.35)
    m.box("w_snow", size=(0.5, 0.46, 0.36), at=(0.75, 0.35, z + 1.18), role="smooth", taper=0.5)
    m.box("w_river", size=(0.4, 1.5, 0.1), at=(0.55, -0.85, z + 0.27), role="sky")
    m.box("w_fall", size=(0.4, 0.12, 1.3), at=(0.55, -1.68, z - 0.4), role="sky", taper=0.8)
    # Groupes a et b : les vingt biomes en miniature
    for i, (_, _, shape) in enumerate(ISLANDS):
        inner = i % 2 == 0
        grp, rad, h = ("spa", 3.75, 1.35) if inner else ("spb", 4.35, 7.3)
        a = math.radians(36 * (i // 2) + (0 if inner else 18))
        x, y, zz = rad * math.cos(a), rad * math.sin(a), h + 0.25 * math.sin(3 * a)
        deg = math.degrees(a)
        m.prism(f"{grp}_rk{i}", radius=0.2, height=0.5, at=(x, y, zz - 0.36), role="rock" if i % 4 < 2 else "rock_dark", sides=6, taper=2.5)
        m.prism(f"{grp}_tp{i}", radius=0.56, height=0.22, at=(x, y, zz), role=f"it{i}", sides=6, turn=deg)
        if shape == "tree":
            m.box(f"{grp}_tk{i}", size=(0.14, 0.14, 0.34), at=(x, y, zz + 0.25), role="trunk")
            m.box(f"{grp}_ac{i}", size=(0.52, 0.52, 0.4), at=(x, y, zz + 0.58), role=f"ia{i}", chamfer=0.1, rot=(0, 0, deg))
        elif shape == "cactus":
            m.box(f"{grp}_ac{i}", size=(0.2, 0.2, 0.7), at=(x, y, zz + 0.42), role=f"ia{i}", chamfer=0.05)
            # Un seul bras, en L : deux bras droits feraient une croix
            ax, ay = math.cos(a + 0.9), math.sin(a + 0.9)
            m.box(f"{grp}_ad{i}", size=(0.34, 0.15, 0.15), at=(x + 0.2 * ax, y + 0.2 * ay, zz + 0.32), role=f"ia{i}", rot=(0, 0, deg + 51.6))
            m.box(f"{grp}_ae{i}", size=(0.15, 0.15, 0.34), at=(x + 0.34 * ax, y + 0.34 * ay, zz + 0.45), role=f"ia{i}", rot=(0, 0, deg + 51.6))
        elif shape == "spike":
            m.prism(f"{grp}_ac{i}", radius=0.3, height=0.75, at=(x, y, zz + 0.46), role=f"ia{i}", sides=5, taper=0.1)
            m.prism(f"{grp}_ad{i}", radius=0.16, height=0.4, at=(x + 0.26 * math.sin(a), y - 0.26 * math.cos(a), zz + 0.28), role=f"ia{i}", sides=5, taper=0.1)
        elif shape == "ball":
            m.box(f"{grp}_ac{i}", size=(0.5, 0.5, 0.46), at=(x, y, zz + 0.34), role=f"ia{i}", chamfer=0.15)
        else:
            m.box(f"{grp}_ac{i}", size=(0.34, 0.34, 0.65), at=(x, y, zz + 0.42), role=f"ia{i}", rot=(0, 0, deg))
            m.box(f"{grp}_ad{i}", size=(0.46, 0.46, 0.16), at=(x, y, zz + 0.76), role=f"ia{i}", rot=(0, 0, deg))
    ring(m, "spa_path", (0, 0, 1.25), 3.75, 30, "star", 0.09, 0.07)
    ring(m, "spb_path", (0, 0, 7.2), 4.35, 30, "sky", 0.09, 0.07)
    # Groupe c : astrolabe d'or
    cy, cz = 1.75, 5.6
    ring(m, "spc_out", (0, cy, cz), 3.0, 24, "gold", 0.26, 0.3, tilt=90)
    ring(m, "spc_in", (0, cy - 0.05, cz), 2.45, 20, "star", 0.14, 0.14, tilt=90)
    for i in range(24):
        a = math.radians(15 * i)
        c, s = math.cos(a), math.sin(a)
        big = i % 3 == 0
        m.beam(f"spc_tick{i}", start=(c * (2.45 if big else 2.7), cy, cz + s * (2.45 if big else 2.7)), end=(c * (3.65 if big else 3.25), cy, cz + s * (3.65 if big else 3.25)),
               role="gold" if big else "gold_dark", width=0.2, depth=0.3 if big else 0.16, taper=0.3 if big else 1.0)
    for i in range(4):
        a = math.radians(90 * i + 45)
        c, s = math.cos(a), math.sin(a)
        m.beam(f"spc_star{i}", start=(c * 3.1, cy - 0.06, cz + s * 3.1), end=(c * 4.3, cy - 0.06, cz + s * 4.3), role="star", width=0.22, depth=0.7, taper=0.06)
        m.beam(f"spc_spoke{i}", start=(0, cy, cz), end=(c * 2.45, cy, cz + s * 2.45), role="gold_dark", width=0.16, depth=0.2)
    return m


BUILDERS.update({  # noqa: F821
    "EmberPhoenix": ember_phoenix,
    "InfernalKing": infernal_king,
    "SolarLion": solar_lion,
    "WorldMaker": world_maker,
})
