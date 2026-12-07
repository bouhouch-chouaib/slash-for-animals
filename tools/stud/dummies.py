# Mannequins d'entraînement au kit stud de Ropilot (doc 03 §1, doc 05 §7).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/dummies.py", encoding="utf-8").read()); m = BUILDERS["StrawBale"]()
# Unités : studs, +Z en haut, le mannequin regarde -Y (il regarde +Z une fois importé dans Roblox).
# Le pied (z = 0) se pose sur le socle construit par DummyModel ; la taille finale est mise à
# Config/Dummies.Height par le jeu.

import math

INK = "#3A2414"  # coutures et yeux


def target_rows(n=11):
    # Cible en pixel art : rouge, blanc, rouge
    c = (n - 1) / 2
    rows = []
    for j in range(n):
        row = ""
        for i in range(n):
            d = math.hypot(i - c, j - c)
            row += "R" if d <= 1.6 else "W" if d <= 3.3 else "R" if d <= 5.2 else "."
        rows.append(row)
    return rows


def straw_bale():
    # Botte de paille : sac de paille ficelé, tête aux yeux en X cousus, touffe sur le crâne,
    # bras courts finis en bouquets de brins, cible peinte sur la poitrine, poteau en bois
    m = ropilot.model("StrawBale", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        straw=dict(color="#E8B84A", noise=0.03, shade=0.16, top=0.14, streaks=("#C48A2A", 0.35, "v")),
        face=dict(color="#EDC25A", noise=0.025, shade=0.1, streaks=("#C48A2A", 0.25, "v"), studs=False),
        straw_dark=dict(
            color="#C9932F", noise=0.03, shade=0.14, top=0.12, streaks=("#A06E1E", 0.35, "v"), studs=False
        ),
        rope=dict(color="#8A5A3C", noise=0.03, shade=0.12, streaks=("#5E3A22", 0.4, "u"), studs=False),
        wood=dict(color="#7A4E2E", noise=0.03, shade=0.15, top=0.15, streaks=("#5A3820", 0.3, "v")),
    )
    m.box("post", size=(0.9, 0.9, 1.0), at=(0, 0, 0.5), role="wood", chamfer=0.1)
    m.box(
        "body", size=(3.0, 2.7, 2.5), at=(0, 0, 2.15), role="straw", chamfer=0.45, taper=(0.9, 0.9),
        faces={"front": "face"},
    )
    m.box("band", size=(3.02, 2.72, 0.34), at=(0, 0, 1.6), role="rope", chamfer=0.4)
    m.box("neck", size=(1.4, 1.3, 0.3), at=(0, 0, 3.42), role="rope", chamfer=0.15)
    m.box(
        "head", size=(2.2, 1.9, 1.6), at=(0, 0, 4.27), role="straw", chamfer=0.2, taper=(0.95, 0.95),
        faces={"front": "face"},
    )
    m.box("arm_R", size=(1.1, 0.85, 0.85), at=(1.85, 0, 2.55), role="straw", chamfer=0.2, mirror=True)
    m.box("wrist_R", size=(0.26, 0.95, 0.95), at=(2.42, 0, 2.55), role="rope", chamfer=0.1, mirror=True)
    for i, (dy, dz, ly, lz) in enumerate(
        [(0.0, 0.18, 0.0, 0.35), (0.2, -0.05, 0.35, -0.15), (-0.2, 0.0, -0.35, 0.05), (0.05, -0.22, 0.1, -0.45)]
    ):
        m.beam(
            f"straw{i}_R", start=(2.45, dy * 0.5, 2.55 + dz * 0.5), end=(3.05, dy + ly * 0.6, 2.55 + dz + lz * 0.6),
            role="straw_dark", width=0.24, taper=0.4, mirror=True,
        )
    tufts = [
        (0, 0, 1.0, (0.05, 0.0)), (-0.3, 0.1, 0.75, (-0.35, 0.05)), (0.3, -0.05, 0.8, (0.4, -0.05)),
        (0.12, 0.3, 0.65, (0.1, 0.35)), (-0.12, -0.28, 0.6, (-0.1, -0.3)), (-0.05, 0.15, 0.85, (-0.12, 0.15)),
    ]
    for i, (x, y, h, lean) in enumerate(tufts):
        m.beam(
            f"tuft{i}", start=(x * 0.5, y * 0.5, 5.0), end=(x + lean[0], y + lean[1], 5.0 + h),
            role="straw_dark", width=0.22, taper=0.35, solo=True,
        )
    # Visage : yeux en X cousus, bouche cousue
    eye = ["X...X", ".X.X.", "..X..", ".X.X.", "X...X"]
    for sx in (-0.42, 0.42):
        m.stamp("head", "front", at=(sx, 0.15), rows=eye, legend={"X": INK})
    m.stamp("head", "front", at=(0, -0.33), rows=[".X.X.X.X.", "XXXXXXXXX", ".X.X.X.X."], legend={"X": INK})
    # Cible sur la poitrine, reprise cousue sur le flanc (détail ajouté)
    m.stamp("body", "front", at=(0, 0.2), rows=target_rows(), legend={"R": "#E0403A", "W": "#FFF8EC"})
    m.rect("body", "right", at=(0.25, 0.25), size=(0.7, 0.6), color="#B88A3A")
    m.stitch("body", "right", start=(-0.1, -0.05), end=(0.6, 0.55), color=INK, ticks=3, tick=0.18)
    return m


def slash_marks(m, part, face, marks, light, dark):
    # Entailles de lame : un trait clair (bois frais) bordé d'un trait sombre en dessous
    for (x0, y0), (x1, y1) in marks:
        m.line(part, face, [(x0, y0 - 0.14), (x1, y1 - 0.14)], dark, width=2)
        m.line(part, face, [(x0, y0), (x1, y1)], light, width=2)


def wooden_dummy():
    # Mannequin de bois : billot sur un pied, barre d'épaules qui le traverse (bois en croix), bouts
    # de bras emmaillotés de tissu, cerclages de fer rivetés, tête sculptée aux sourcils froncés,
    # entailles de lame sur la poitrine
    m = ropilot.model("WoodenDummy", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        wood=dict(color="#B07A44", noise=0.03, shade=0.16, top=0.16, streaks=("#8A5A2E", 0.35, "v")),
        face=dict(color="#B88250", noise=0.025, shade=0.1, streaks=("#8A5A2E", 0.25, "v"), studs=False),
        wood_dark=dict(color="#7A4A26", noise=0.03, shade=0.15, top=0.15, streaks=("#5A3418", 0.35, "u")),
        metal=dict(color="#6B7280", noise=0.03, shade=0.14, top=0.12, studs=False),
        cloth=dict(color="#E6D8B8", noise=0.03, shade=0.12, streaks=("#BFAE8A", 0.35, "u"), studs=False),
    )
    # Pied et jambe
    m.box("foot", size=(1.9, 1.7, 0.5), at=(0, 0, 0.25), role="wood_dark", chamfer=0.12)
    m.box("leg", size=(0.95, 0.95, 1.2), at=(0, 0, 1.05), role="wood", chamfer=0.1)
    # Billot (corps), cerclé de fer en haut et en bas
    m.box(
        "body", size=(2.5, 2.1, 2.5), at=(0, 0, 2.65), role="wood", chamfer=0.4, taper=(0.92, 0.92),
        faces={"front": "face"},
    )
    m.box("band_lo", size=(2.54, 2.14, 0.32), at=(0, 0, 1.68), role="metal", chamfer=0.38)
    m.box("band_hi", size=(2.36, 1.98, 0.32), at=(0, 0, 3.6), role="metal", chamfer=0.36)
    # Barre d'épaules : traverse le haut du billot, bouts emmaillotés
    m.box("bar_R", size=(1.55, 0.6, 0.6), at=(1.75, 0, 3.15), role="wood_dark", chamfer=0.08, mirror=True)
    m.box("wrap_R", size=(0.6, 0.72, 0.72), at=(2.3, 0, 3.15), role="cloth", chamfer=0.1, mirror=True)
    m.box("cap_R", size=(0.2, 0.66, 0.66), at=(2.62, 0, 3.15), role="wood_dark", chamfer=0.06, mirror=True)
    # Cou et tête
    m.box("neck", size=(0.85, 0.85, 0.4), at=(0, 0, 4.05), role="wood_dark", chamfer=0.08)
    m.box(
        "head", size=(2.0, 1.75, 1.65), at=(0, 0, 4.98), role="wood", chamfer=0.22, taper=(0.94, 0.94),
        faces={"front": "face"},
    )
    m.box("knob", size=(0.7, 0.7, 0.3), at=(0, 0, 5.86), role="wood_dark", chamfer=0.08)
    # Visage sculpté : yeux ronds, sourcils froncés, bouche serrée
    m.stamp("head", "front", at=(-0.42, 0.02), rows=[".XX.", "XoXX", "XXXX", ".XX."], legend={"X": INK, "o": "#FFF3DC"})
    m.stamp("head", "front", at=(0.42, 0.02), rows=[".XX.", "XXoX", "XXXX", ".XX."], legend={"X": INK, "o": "#FFF3DC"})
    m.stamp("head", "front", at=(-0.42, 0.42), rows=["XX...", "..XXX"], legend={"X": INK})
    m.stamp("head", "front", at=(0.42, 0.42), rows=["...XX", "XXX.."], legend={"X": INK})
    m.stamp("head", "front", at=(0, -0.42), rows=["..XXXX..", ".X....X."], legend={"X": INK})
    # Rivets sur les cerclages
    for x in (-0.9, -0.3, 0.3, 0.9):
        for band in ("band_lo", "band_hi"):
            m.rect(band, "front", at=(x, 0), size=(0.18, 0.18), color="#C9CED6")
    # Entailles de lame sur la poitrine, pansement sur la tête (détails ajoutés)
    slash_marks(
        m, "body", "front", [((-0.7, 0.7), (0.7, -0.6)), ((0.7, 0.7), (-0.7, -0.6))], "#FFE2B0", "#4A2A12",
    )
    m.rect("head", "front", at=(0.62, 0.66), size=(0.55, 0.22), color="#E6D8B8")
    m.rect("head", "front", at=(0.62, 0.66), size=(0.22, 0.5), color="#E6D8B8")
    return m


def bamboo_post():
    # Poteau de bambou : trois tiges ficelées dans un bac, une perche en travers pour les bras,
    # masque de papier peint noué sur la tige du milieu, chapeau conique de paille, feuilles
    m = ropilot.model("BambooPost", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        bamboo=dict(color="#93C24E", noise=0.03, shade=0.16, top=0.14, streaks=("#6E9A34", 0.35, "v")),
        node=dict(color="#5E8A2E", noise=0.03, shade=0.14, top=0.12, studs=False),
        rope=dict(color="#8A5A3C", noise=0.03, shade=0.12, streaks=("#5E3A22", 0.4, "u"), studs=False),
        paper=dict(color="#F4EAD2", noise=0.02, shade=0.08, studs=False),
        hat=dict(color="#D9B46A", noise=0.03, shade=0.14, top=0.12, streaks=("#A8843E", 0.4, "v"), studs=False),
        tub=dict(color="#6E4426", noise=0.03, shade=0.15, top=0.15, streaks=("#4E2E14", 0.3, "v")),
        leaf=dict(color="#4FA23A", noise=0.03, shade=0.12, studs=False),
    )
    # Bac en bois
    m.box("tub", size=(2.6, 1.9, 0.6), at=(0, 0, 0.3), role="tub", chamfer=0.12, taper=(1.06, 1.06))
    m.box("tub_rim", size=(2.8, 2.06, 0.18), at=(0, 0, 0.66), role="rope", chamfer=0.06)
    # Tiges : celle du milieu porte le masque, les deux autres sont plus courtes
    m.box("stalk", size=(1.1, 1.1, 4.4), at=(0, 0, 2.85), role="bamboo", chamfer=0.14)
    for i, z in enumerate((1.45, 2.45, 3.45, 4.45)):
        m.box(f"node{i}", size=(1.22, 1.22, 0.16), at=(0, 0, z), role="node", chamfer=0.05)
    m.box("side_R", size=(0.72, 0.72, 2.5), at=(0.9, 0, 1.91), role="bamboo", chamfer=0.1, mirror=True)
    for i, z in enumerate((1.5, 2.5)):
        m.box(f"side_node{i}_R", size=(0.82, 0.82, 0.14), at=(0.9, 0, z), role="node", chamfer=0.04, mirror=True)
    m.box("side_top_R", size=(0.56, 0.56, 0.1), at=(0.9, 0, 3.18), role="node", mirror=True)
    # Ficelles qui tiennent le fagot
    m.box("tie_lo", size=(2.62, 1.24, 0.28), at=(0, 0, 1.95), role="rope", chamfer=0.1)
    m.box("tie_hi", size=(2.62, 1.24, 0.28), at=(0, 0, 2.85), role="rope", chamfer=0.1)
    # Perche des bras, nouée en croix sur la tige
    m.box("pole_R", size=(1.95, 0.5, 0.5), at=(1.5, 0.05, 3.7), role="bamboo", chamfer=0.06, mirror=True)
    m.box("pole_node_R", size=(0.14, 0.58, 0.58), at=(2.1, 0.05, 3.7), role="node", mirror=True)
    m.box("pole_end_R", size=(0.1, 0.44, 0.44), at=(2.5, 0.05, 3.7), role="node", mirror=True)
    m.box("pole_tie", size=(1.3, 1.3, 0.62), at=(0, 0, 3.7), role="rope", chamfer=0.12)
    # Feuilles qui sortent des tiges et de la perche
    m.beam("leaf0_R", start=(1.0, -0.1, 3.1), end=(1.45, -0.4, 3.55), role="leaf", width=0.1, depth=0.5, taper=0.2, mirror=True)
    m.beam("leaf1", start=(-2.05, 0.05, 3.9), end=(-2.45, -0.2, 4.55), role="leaf", width=0.1, depth=0.46, taper=0.2, solo=True)
    m.beam("leaf2", start=(1.9, 0.05, 3.5), end=(2.35, -0.25, 2.95), role="leaf", width=0.1, depth=0.46, taper=0.2, solo=True)
    # Masque de papier noué sur la tige
    m.box("mask", size=(1.6, 0.14, 1.35), at=(0, -0.6, 4.4), role="paper", chamfer=0.04)
    m.box("mask_tie", size=(1.18, 1.18, 0.16), at=(0, 0, 4.95), role="rope", chamfer=0.04)
    # Chapeau conique de paille
    m.pyramid("hat", size=(3.1, 2.7, 0.95), at=(0, 0, 5.5), role="hat")
    # Visage peint au pinceau : yeux plissés, sourcils, bouche en moue, point rouge
    m.stamp("mask", "front", at=(-0.36, 0.05), rows=["XXX..", "..XXX"], legend={"X": INK})
    m.stamp("mask", "front", at=(0.36, 0.05), rows=["..XXX", "XXX.."], legend={"X": INK})
    m.stamp("mask", "front", at=(0, -0.35), rows=[".XXXXX.", "X.....X"], legend={"X": INK})
    m.stamp("mask", "front", at=(0, 0.4), rows=[".RRR.", "RRRRR", "RRRRR", "RRRRR", ".RRR."], legend={"R": "#D8402F"})
    return m


def stone_golem():
    # Golem de pierre : masse trapue, épaules en rochers, petite tête enfoncée sous une arcade,
    # poings énormes qui pendent presque au sol, mousse sur le dessus, fissures et entailles
    m = ropilot.model("StoneGolem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        stone=dict(color="#8F909C", noise=0.03, shade=0.16, top=0.15, mottle=("#7A7B88", 0.2, 5)),
        stone_dark=dict(color="#676876", noise=0.03, shade=0.15, top=0.14, mottle=("#585966", 0.2, 5)),
        face=dict(color="#9597A3", noise=0.025, shade=0.1, mottle=("#7A7B88", 0.18, 5), studs=False),
        moss=dict(color="#5E9E3A", noise=0.04, shade=0.1, top=0.12, mottle=("#4A8030", 0.3, 3), studs=False),
    )
    # Jambes courtes et bassin
    m.box("leg_R", size=(1.15, 1.25, 1.2), at=(0.78, 0, 0.6), role="stone_dark", chamfer=0.18, mirror=True)
    m.box("hips", size=(2.7, 1.8, 0.7), at=(0, 0, 1.5), role="stone_dark", chamfer=0.2)
    # Torse qui s'élargit vers les épaules
    m.box(
        "torso", size=(3.0, 2.2, 2.3), at=(0, 0, 2.95), role="stone", chamfer=0.38, taper=(1.15, 1.0),
        faces={"front": "face"},
    )
    m.box("shoulder_R", size=(1.45, 1.7, 1.25), at=(2.0, 0, 3.95), role="stone", chamfer=0.32, mirror=True)
    # Bras et poings qui pendent
    m.box("arm_R", size=(0.95, 1.05, 1.5), at=(2.2, 0, 2.75), role="stone_dark", chamfer=0.15, mirror=True)
    m.box("fist_R", size=(1.4, 1.45, 1.25), at=(2.25, -0.05, 1.45), role="stone", chamfer=0.26, mirror=True)
    # Tête enfoncée entre les épaules, arcade en surplomb
    m.box(
        "head", size=(1.8, 1.5, 1.35), at=(0, -0.15, 4.67), role="stone", chamfer=0.2,
        faces={"front": "face"},
    )
    m.box("brow", size=(2.0, 0.45, 0.32), at=(0, -0.8, 5.06), role="stone_dark", chamfer=0.08)
    # Mousse sur les épaules et le crâne
    m.box("moss_R", size=(1.1, 1.2, 0.16), at=(2.05, 0.05, 4.6), role="moss", chamfer=0.04, mirror=True)
    m.box("moss_head", size=(1.1, 0.9, 0.14), at=(0.15, 0.0, 5.37), role="moss", chamfer=0.04, solo=True)
    # Visage : orbites sombres aux yeux pâles, bouche fendue
    m.stamp("head", "front", at=(-0.36, -0.02), rows=["XXXX", "XooX", "XXXX"], legend={"X": INK, "o": "#BFE8FF"})
    m.stamp("head", "front", at=(0.36, -0.02), rows=["XXXX", "XooX", "XXXX"], legend={"X": INK, "o": "#BFE8FF"})
    m.stamp("head", "front", at=(0, -0.38), rows=["XXXXXXX", ".X...X."], legend={"X": INK})
    # Fissures et entailles sur la poitrine, fissure sur un poing (détails ajoutés)
    m.line("torso", "front", [(0.9, 1.0), (0.6, 0.55), (0.75, 0.2), (0.5, -0.15)], "#55566A", width=1)
    slash_marks(m, "torso", "front", [((-0.7, 0.45), (0.1, -0.35)), ((-0.15, 0.5), (0.55, -0.2))], "#B8BAC6", "#4A4B5A")
    m.line("fist_R", "front", [(-0.4, 0.4), (-0.1, 0.05), (0.25, 0.15)], "#55566A", width=1)
    return m


def dojo_armor():
    # Armure de dojo : armure laquée rouge sur un support de bois. Cuirasse à lamelles, jupe de
    # plaques évasée, épaulières qui pendent, gantelets au bout de la traverse, casque à couvre-nuque,
    # masque de fer au rictus, petite crête en V
    m = ropilot.model("DojoArmor", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        lacquer=dict(color="#C23A2C", noise=0.025, shade=0.16, top=0.14),
        plate=dict(color="#C8402F", noise=0.02, shade=0.1, studs=False),
        lacquer_dark=dict(color="#8E2620", noise=0.025, shade=0.15, top=0.12),
        iron=dict(color="#3E4352", noise=0.03, shade=0.14, top=0.14, studs=False),
        mask=dict(color="#2E323E", noise=0.02, shade=0.08, studs=False),
        trim=dict(color="#F2C14E", noise=0.02, shade=0.12, top=0.1, studs=False),
        cloth=dict(color="#2E3A66", noise=0.03, shade=0.12, streaks=("#222B4E", 0.3, "u"), studs=False),
        wood=dict(color="#7A4E2E", noise=0.03, shade=0.15, top=0.15, streaks=("#5A3820", 0.3, "v")),
    )
    # Support de bois
    m.box("base", size=(2.0, 1.7, 0.4), at=(0, 0, 0.2), role="wood", chamfer=0.1)
    m.box("pole", size=(0.55, 0.55, 1.0), at=(0, 0, 0.85), role="wood", chamfer=0.06)
    # Jupe de plaques évasée vers le bas, ceinture
    m.box(
        "skirt", size=(2.7, 2.0, 1.15), at=(0, 0, 1.85), role="lacquer", chamfer=0.12, taper=(0.86, 0.86),
        faces={"front": "plate"},
    )
    m.box("belt", size=(2.42, 1.8, 0.32), at=(0, 0, 2.55), role="cloth", chamfer=0.08)
    # Cuirasse
    m.box(
        "chest", size=(2.5, 1.85, 1.75), at=(0, 0, 3.55), role="lacquer", chamfer=0.3, taper=(1.08, 1.0),
        faces={"front": "plate"},
    )
    m.box("collar", size=(1.7, 1.4, 0.28), at=(0, 0, 4.52), role="iron", chamfer=0.08)
    # Épaulières : un couvre-épaule et une plaque qui pend, évasée vers le bas
    m.box("pad_R", size=(1.0, 1.5, 0.32), at=(1.3, 0, 4.35), role="lacquer_dark", chamfer=0.08, mirror=True)
    m.box(
        "sode_R", size=(0.3, 1.5, 1.35), at=(1.62, 0, 3.6), role="lacquer", chamfer=0.06, rot=(0, -12, 0),
        mirror=True,
    )
    m.box("sode_trim_R", size=(0.34, 1.54, 0.16), at=(1.72, 0, 3.0), role="trim", rot=(0, -12, 0), mirror=True)
    # Traverse et gantelets
    m.box("arm_R", size=(0.9, 0.42, 0.42), at=(2.1, 0, 4.0), role="wood", chamfer=0.05, mirror=True)
    m.box("gauntlet_R", size=(0.62, 0.72, 0.72), at=(2.62, 0, 4.0), role="iron", chamfer=0.1, mirror=True)
    m.box("cuff_R", size=(0.14, 0.78, 0.78), at=(2.3, 0, 4.0), role="trim", mirror=True)
    # Tête : masque de fer, casque, couvre-nuque, visière, crête
    m.box("neck", size=(0.7, 0.7, 0.3), at=(0, 0, 4.78), role="wood")
    m.box("head", size=(1.35, 1.25, 1.05), at=(0, -0.05, 5.3), role="iron", chamfer=0.12, faces={"front": "mask"})
    m.box("neckguard", size=(2.1, 1.65, 0.55), at=(0, 0.18, 5.4), role="lacquer", chamfer=0.1, taper=(0.82, 0.82))
    m.box("bowl", size=(1.65, 1.55, 0.6), at=(0, 0.05, 5.95), role="lacquer_dark", chamfer=0.22, taper=(0.8, 0.8))
    m.box("visor", size=(1.75, 0.34, 0.16), at=(0, -0.74, 5.74), role="iron", chamfer=0.04)
    m.box("crest_base", size=(0.36, 0.2, 0.3), at=(0, -0.82, 5.95), role="trim")
    m.beam("crest_R", start=(0.1, -0.86, 6.0), end=(0.62, -0.95, 6.6), role="trim", width=0.16, depth=0.12, taper=0.5, mirror=True)
    # Masque : yeux blancs dans l'ombre de la visière, rictus aux dents serrées
    m.stamp("head", "front", at=(-0.32, 0.2), rows=["WWW.", ".WWW"], legend={"W": "#FFF3DC"})
    m.stamp("head", "front", at=(0.32, 0.2), rows=[".WWW", "WWW."], legend={"W": "#FFF3DC"})
    m.stamp("head", "front", at=(0, -0.22), rows=["RRRRRRR", "RWRWRWR", "RRRRRRR"], legend={"R": "#7A1E18", "W": "#FFF3DC"})
    # Lamelles de la cuirasse et de la jupe, laçage doré, entailles (détails ajoutés)
    for v in (0.35, -0.05, -0.45):
        m.rect("chest", "front", at=(0, v), size=(2.3, 0.08), color="#7A1E18")
    for v in (0.2, -0.2):
        m.rect("skirt", "front", at=(0, v), size=(2.5, 0.08), color="#7A1E18")
    for u in (-0.8, 0, 0.8):
        m.rect("chest", "front", at=(u, 0.6), size=(0.16, 0.16), color="#F2C14E")
        m.rect("skirt", "front", at=(u, 0.0), size=(0.16, 0.16), color="#F2C14E")
    m.rect("chest", "front", at=(0, 0.74), size=(2.4, 0.12), color="#F2C14E")
    slash_marks(m, "chest", "front", [((-0.55, 0.3), (0.45, -0.55))], "#F4C0A8", "#5A1410")
    return m


def crystal_totem():
    # Totem de cristal : trois blocs de pierre sculptés empilés, ailes de pierre au bout desquelles
    # poussent des cristaux, gros cristaux violets en couronne. Pas encore de lumière (niveau 6) :
    # le cristal est mat, ses facettes claires et sombres font l'éclat
    m = ropilot.model("CrystalTotem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        stone=dict(color="#7A7592", noise=0.03, shade=0.16, top=0.15, mottle=("#6A6582", 0.15, 5)),
        stone_dark=dict(color="#5A5672", noise=0.03, shade=0.15, top=0.14, mottle=("#4C4864", 0.15, 5)),
        face=dict(color="#837D9C", noise=0.025, shade=0.1, studs=False),
        crystal=dict(color="#B98CFF", noise=0.02, shade=0.22, top=0.2),
        crystal_dark=dict(color="#8A55F0", noise=0.02, shade=0.2, top=0.2),
    )
    # Socle et blocs empilés
    m.box("base", size=(2.5, 2.1, 0.5), at=(0, 0, 0.25), role="stone_dark", chamfer=0.12)
    m.box("block1", size=(1.95, 1.7, 1.3), at=(0, 0, 1.15), role="stone", chamfer=0.18, faces={"front": "face"})
    m.box("ring1", size=(2.1, 1.85, 0.2), at=(0, 0, 1.85), role="stone_dark", chamfer=0.05)
    m.box("block2", size=(2.35, 1.95, 1.55), at=(0, 0, 2.7), role="stone", chamfer=0.22, faces={"front": "face"})
    m.box("ring2", size=(2.0, 1.75, 0.2), at=(0, 0, 3.55), role="stone_dark", chamfer=0.05)
    m.box("block3", size=(1.75, 1.6, 0.95), at=(0, 0, 4.1), role="stone", chamfer=0.18, faces={"front": "face"})
    # Ailes de pierre, cristaux au bout
    m.box("wing_R", size=(1.1, 0.9, 0.7), at=(1.65, 0, 2.95), role="stone_dark", chamfer=0.12, slope=(0.35, 0), mirror=True)
    m.crystal("wing_xtal_R", radius=0.36, height=1.3, at=(2.05, 0, 3.2), role="crystal", rot=(0, 35, 0), mirror=True)
    m.crystal("wing_xtal2_R", radius=0.24, height=0.8, at=(1.85, -0.15, 3.25), role="crystal_dark", rot=(-10, 10, 0), mirror=True)
    # Couronne de cristaux
    m.crystal("crown", radius=0.62, height=2.0, at=(0, 0.05, 4.5), role="crystal")
    m.crystal("crown_R", radius=0.42, height=1.35, at=(0.55, 0.1, 4.5), role="crystal_dark", rot=(0, 22, 0), mirror=True)
    m.crystal("crown_back", radius=0.36, height=1.1, at=(0.0, 0.55, 4.5), role="crystal_dark", rot=(-22, 0, 0))
    m.crystal("crown_front", radius=0.26, height=0.7, at=(-0.3, -0.5, 4.5), role="crystal", rot=(18, -10, 0), solo=True)
    # Visage : yeux incrustés de cristal, arcades lourdes, bouche en fente
    eye = [".XXXX.", "XLPPPX", "XPPPPX", "XPPPDX", ".XXXX."]
    legend = {"X": "#2A2738", "P": "#A97BFF", "L": "#E3D3FF", "D": "#6A35C8"}
    for sx in (-0.5, 0.5):
        m.stamp("block2", "front", at=(sx, 0.18), rows=eye, legend=legend)
    m.rect("block2", "front", at=(-0.5, 0.52), size=(0.75, 0.14), color="#2A2738")
    m.rect("block2", "front", at=(0.5, 0.52), size=(0.75, 0.14), color="#2A2738")
    m.stamp("block2", "front", at=(0, -0.4), rows=["XXXXXXXX", "XPPPPPPX", "XXXXXXXX"], legend=legend)
    # Gravures : losange sur le bloc du haut, entailles (détails ajoutés)
    m.stamp("block3", "front", at=(0, 0), rows=["..X..", ".XPX.", "XPLPX", ".XPX.", "..X.."], legend=legend)
    slash_marks(m, "block1", "front", [((-0.55, 0.35), (0.5, -0.35))], "#D8D0F0", "#2A2738")
    return m


GEAR = [
    # Engrenage dessiné à la main : 8 dents, couronne, trou, moyeu
    ".....GGG.....",
    "..GG.GGG.GG..",
    "..GGGGGGGGG..",
    "...GGGGGGG...",
    ".GGGG...GGGG.",
    "GGGG..H..GGGG",
    "GGGG.HHH.GGGG",
    "GGGG..H..GGGG",
    ".GGGG...GGGG.",
    "...GGGGGGG...",
    "..GGGGGGGGG..",
    "..GG.GGG.GG..",
    ".....GGG.....",
]


def bronze_automaton():
    # Automate de bronze : poitrine en tonneau riveté avec un engrenage gravé, grosse clé à remonter
    # dans le dos, tête au grand œil-lentille, antenne, bras en tuyaux finis en pinces, cheminée
    m = ropilot.model("BronzeAutomaton", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        bronze=dict(color="#C88A4A", noise=0.025, shade=0.18, top=0.16),
        plate=dict(color="#CF9152", noise=0.02, shade=0.1, studs=False),
        bronze_dark=dict(color="#9A5E2C", noise=0.025, shade=0.16, top=0.14),
        iron=dict(color="#4A4E5A", noise=0.03, shade=0.14, top=0.14, studs=False),
        lens=dict(color="#5FD3C8", noise=0.015, shade=0.06, studs=False),
    )
    # Socle et jambes-pistons
    m.box("base", size=(2.4, 1.9, 0.4), at=(0, 0, 0.2), role="bronze_dark", chamfer=0.1)
    m.box("leg_R", size=(0.6, 0.7, 1.05), at=(0.6, 0, 0.9), role="iron", chamfer=0.06, mirror=True)
    m.box("knee_R", size=(0.75, 0.85, 0.22), at=(0.6, 0, 0.95), role="bronze_dark", chamfer=0.05, mirror=True)
    m.box("hips", size=(1.9, 1.5, 0.45), at=(0, 0, 1.6), role="bronze_dark", chamfer=0.1)
    # Poitrine en tonneau
    m.box(
        "chest", size=(2.6, 2.0, 2.0), at=(0, 0, 2.8), role="bronze", chamfer=0.25, taper=(1.05, 1.05),
        faces={"front": "plate"},
    )
    m.box("chest_band", size=(2.64, 2.04, 0.22), at=(0, 0, 2.05), role="bronze_dark", chamfer=0.24)
    # Épaules, bras en tuyaux, pinces
    m.box("shoulder_R", size=(0.9, 1.2, 0.9), at=(1.6, 0, 3.4), role="bronze_dark", chamfer=0.25, mirror=True)
    m.beam("arm_R", start=(1.8, 0, 3.1), end=(2.15, -0.1, 2.05), role="iron", width=0.45, mirror=True)
    m.box("hand_R", size=(0.8, 0.8, 0.65), at=(2.18, -0.1, 1.8), role="bronze", chamfer=0.14, mirror=True)
    m.box("claw_a_R", size=(0.18, 0.5, 0.5), at=(2.0, -0.1, 1.3), role="iron", mirror=True)
    m.box("claw_b_R", size=(0.18, 0.5, 0.5), at=(2.36, -0.1, 1.3), role="iron", mirror=True)
    # Cheminée sur une épaule (détail ajouté)
    m.box("chimney", size=(0.42, 0.42, 0.85), at=(-1.62, 0.2, 4.25), role="iron", solo=True)
    m.box("chimney_cap", size=(0.6, 0.6, 0.16), at=(-1.62, 0.2, 4.72), role="bronze_dark", solo=True)
    # Tête, grand œil, antenne
    m.box("neck", size=(0.8, 0.8, 0.32), at=(0, 0, 3.94), role="iron")
    m.box(
        "head", size=(1.75, 1.5, 1.35), at=(0, 0, 4.76), role="bronze", chamfer=0.3,
        faces={"front": "plate"},
    )
    m.box("eye_rim", size=(1.05, 0.14, 1.05), at=(0, -0.78, 4.86), role="iron", chamfer=0.12)
    m.box("eye", size=(0.82, 0.12, 0.82), at=(0, -0.86, 4.86), role="lens", chamfer=0.1)
    m.beam("antenna", start=(0, 0, 5.4), end=(0, 0, 6.0), role="iron", width=0.12)
    m.box("antenna_tip", size=(0.3, 0.3, 0.3), at=(0, 0, 6.08), role="bronze_dark")
    # Clé à remonter dans le dos
    m.box("key_shaft", size=(0.22, 0.6, 0.22), at=(0, 1.22, 2.9), role="iron")
    m.box("key_bow_R", size=(0.6, 0.16, 0.75), at=(0.36, 1.57, 2.9), role="bronze_dark", chamfer=0.12, mirror=True)
    # Peinture : pupille, grille de bouche, engrenage, rivets, entaille
    m.stamp("eye", "front", at=(0, 0), rows=["XXX", "XXX", "XXX"], legend={"X": "#1E3A40"})
    m.rect("eye", "front", at=(-0.25, 0.25), size=(0.12, 0.12), color="#E8FFFB")
    for u in (-0.3, -0.1, 0.1, 0.3):
        m.rect("head", "front", at=(u, -0.5), size=(0.1, 0.22), color="#5A3418")
    m.stamp("chest", "front", at=(-0.2, 0.1), rows=GEAR, legend={"G": "#7A4620", "H": "#4A2A12"}, cell=0.1)
    for u in (-1.0, 1.0):
        for v in (0.75, -0.55):
            m.rect("chest", "front", at=(u, v), size=(0.16, 0.16), color="#F0C48A")
    slash_marks(m, "chest", "front", [((0.45, -0.1), (0.95, -0.6))], "#FFE0B0", "#5A3418")
    return m


def magma_golem():
    # Golem de magma : basalte sombre fissuré de lave, tête en petit volcan au cratère de lave,
    # pointes d'obsidienne aux épaules et sur la tête, cœur de lave dans la poitrine, jointures en
    # fusion. Pas encore de Neon (niveau 8) : la lave est peinte en orange et jaune vifs
    m = ropilot.model("MagmaGolem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        basalt=dict(color="#5E4A44", noise=0.03, shade=0.16, top=0.14, mottle=("#4E3D38", 0.2, 5)),
        basalt_dark=dict(color="#3B2E2C", noise=0.03, shade=0.15, top=0.14, mottle=("#2F2523", 0.2, 5)),
        face=dict(color="#64504A", noise=0.025, shade=0.1, mottle=("#4A3A35", 0.15, 5), studs=False),
        lava=dict(color="#FF7A1A", noise=0.03, shade=0.08, top=0.15, mottle=("#FFC23A", 0.3, 3), studs=False),
        obsidian=dict(color="#3A2E52", noise=0.02, shade=0.2, top=0.2),
    )
    # Jambes, bassin
    m.box("leg_R", size=(1.05, 1.15, 1.3), at=(0.72, 0, 0.65), role="basalt_dark", chamfer=0.16, mirror=True)
    m.box("hips", size=(2.5, 1.75, 0.6), at=(0, 0, 1.55), role="basalt_dark", chamfer=0.18)
    # Torse, cœur de lave
    m.box(
        "torso", size=(2.8, 2.1, 2.2), at=(0, 0, 2.95), role="basalt", chamfer=0.3, taper=(1.12, 1.0),
        faces={"front": "face"},
    )
    m.box("core", size=(0.95, 0.16, 0.85), at=(0, -1.04, 3.0), role="lava", chamfer=0.06)
    # Épaules à pointes d'obsidienne, bras, poings aux jointures en fusion
    m.box("shoulder_R", size=(1.35, 1.55, 1.1), at=(1.9, 0, 3.85), role="basalt", chamfer=0.28, mirror=True)
    m.crystal("spike_R", radius=0.32, height=1.0, at=(2.05, 0.1, 4.3), role="obsidian", rot=(0, 25, 0), mirror=True)
    m.crystal("spike2_R", radius=0.22, height=0.65, at=(1.6, 0.35, 4.3), role="obsidian", rot=(-15, 15, 0), mirror=True)
    m.box("arm_R", size=(0.9, 1.0, 1.3), at=(2.1, 0, 2.75), role="basalt_dark", chamfer=0.14, mirror=True)
    m.box("fist_R", size=(1.4, 1.45, 1.25), at=(2.15, -0.05, 1.5), role="basalt", chamfer=0.26, mirror=True)
    m.box("knuckles_R", size=(1.0, 0.14, 0.32), at=(2.15, -0.8, 1.72), role="lava", mirror=True)
    # Tête en volcan : cône tronqué, cratère de lave, pointes
    m.box("head", size=(1.85, 1.6, 1.3), at=(0, 0, 4.7), role="basalt", chamfer=0.14, taper=(0.62, 0.62), faces={"front": "face"})
    m.box("crater", size=(0.95, 0.8, 0.12), at=(0, 0, 5.36), role="lava")
    m.crystal("horn_R", radius=0.2, height=0.7, at=(0.62, 0.1, 4.9), role="obsidian", rot=(0, 30, 0), mirror=True)
    # Visage : yeux de braise, gueule de lave
    m.stamp("head", "front", at=(-0.3, -0.05), rows=["XX.", "XYX"], legend={"X": "#FF7A1A", "Y": "#FFD35A"})
    m.stamp("head", "front", at=(0.3, -0.05), rows=[".XX", "XYX"], legend={"X": "#FF7A1A", "Y": "#FFD35A"})
    m.stamp("head", "front", at=(0, -0.42), rows=["X.X.X.X", "XXXXXXX"], legend={"X": "#FF7A1A"})
    m.stamp("head", "front", at=(0.12, 0.42), rows=["X", "X", ".", "X"], legend={"X": "#FF7A1A"})  # coulée sous le cratère
    # Fissures de lave sur la poitrine et les poings, entaille (détails ajoutés)
    lava_crack = "#FF8A2B"
    m.line("torso", "front", [(-1.0, 0.75), (-0.7, 0.4), (-0.45, 0.35), (-0.5, 0.0)], lava_crack, width=1)
    m.line("torso", "front", [(1.0, 0.7), (0.75, 0.45), (0.55, 0.5)], lava_crack, width=1)
    m.line("torso", "front", [(-0.9, -0.75), (-0.6, -0.45), (-0.35, -0.5)], lava_crack, width=1)
    m.line("torso", "front", [(0.95, -0.7), (0.65, -0.35), (0.45, -0.3)], lava_crack, width=1)
    m.line("fist_R", "front", [(-0.45, -0.4), (-0.15, -0.1), (0.2, -0.25)], lava_crack, width=1)
    slash_marks(m, "torso", "front", [((0.25, 0.85), (1.0, 0.15))], "#FFC23A", "#2F2523")
    m.line("torso", "back", [(-0.9, 0.8), (-0.4, 0.3), (0.1, 0.4), (0.3, -0.2), (0.8, -0.5)], lava_crack, width=2)
    m.line("torso", "back", [(-0.4, 0.3), (-0.6, -0.4)], lava_crack, width=1)
    return m


def ancient_colossus():
    # Colosse des ruines : statue de temple. Jambes en colonnes, linteau fissuré en guise
    # d'épaules, bras et poings de pierre, tête-masque sous une arcade. Premier mannequin lumineux
    # (niveau 9) : yeux, rune de poitrine et runes des poings en Neon turquoise. Mousse et lianes
    m = ropilot.model("AncientColossus", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        stone=dict(color="#A6A28C", noise=0.03, shade=0.16, top=0.15, mottle=("#918D78", 0.2, 5)),
        stone_dark=dict(color="#7E7B68", noise=0.03, shade=0.15, top=0.14, mottle=("#6C6958", 0.2, 5)),
        face=dict(color="#ADA993", noise=0.025, shade=0.1, mottle=("#99957F", 0.15, 5), studs=False),
        moss=dict(color="#5E9E3A", noise=0.04, shade=0.1, top=0.12, mottle=("#4A8030", 0.3, 3), studs=False),
        rune=dict(color="#2FD8C0", glow=True),
    )
    # Pieds et jambes en colonnes
    m.box("foot_R", size=(1.15, 1.35, 0.45), at=(0.75, 0, 0.225), role="stone_dark", chamfer=0.1, mirror=True)
    m.box("leg_R", size=(0.85, 0.85, 1.3), at=(0.75, 0, 1.1), role="stone", chamfer=0.08, mirror=True)
    m.box("leg_band_R", size=(1.0, 1.0, 0.2), at=(0.75, 0, 1.6), role="stone_dark", chamfer=0.05, mirror=True)
    m.box("pelvis", size=(2.4, 1.6, 0.55), at=(0, 0, 2.0), role="stone_dark", chamfer=0.12)
    # Torse en dalle, linteau d'épaules
    m.box("torso", size=(2.5, 1.75, 1.85), at=(0, 0, 3.2), role="stone", chamfer=0.18, faces={"front": "face"})
    m.box("lintel", size=(4.2, 2.0, 0.6), at=(0, 0, 4.4), role="stone_dark", chamfer=0.1)
    # Bras et poings
    m.box("arm_R", size=(0.9, 1.0, 1.55), at=(1.7, 0, 3.35), role="stone", chamfer=0.1, mirror=True)
    m.box("fist_R", size=(1.25, 1.3, 1.05), at=(1.75, -0.05, 2.1), role="stone", chamfer=0.2, mirror=True)
    # Tête-masque sous une arcade
    m.box("head", size=(1.55, 1.45, 1.3), at=(0, -0.05, 5.35), role="stone", chamfer=0.14, faces={"front": "face"})
    m.box("brow", size=(1.75, 0.4, 0.3), at=(0, -0.7, 5.62), role="stone_dark", chamfer=0.06)
    m.box("crown", size=(1.0, 1.0, 0.3), at=(0, 0, 6.12), role="stone_dark", chamfer=0.08)
    # Mousse sur le linteau et la tête, lianes qui pendent
    m.box("moss_R", size=(1.2, 1.4, 0.14), at=(1.35, 0.1, 4.75), role="moss", chamfer=0.04, mirror=True)
    m.box("moss_head", size=(0.9, 0.8, 0.12), at=(-0.1, 0.05, 6.31), role="moss", solo=True)
    m.beam("vine0", start=(-1.85, -0.95, 4.6), end=(-1.95, -1.02, 3.6), role="moss", width=0.14, depth=0.1, solo=True)
    m.beam("vine1", start=(1.2, -1.0, 4.45), end=(1.3, -1.04, 3.85), role="moss", width=0.12, depth=0.1, solo=True)
    # Runes lumineuses : yeux, symbole de poitrine, traits sur les poings
    m.box("eye_R", size=(0.36, 0.1, 0.16), at=(0.34, -0.8, 5.36), role="rune", mirror=True)
    # Losange de rune avec un point au centre
    cz, r, y = 3.25, 0.5, -0.9
    for i, ((x0, z0), (x1, z1)) in enumerate([((0, r), (r, 0)), ((r, 0), (0, -r))]):
        m.beam(
            f"rune{i}_R", start=(x0, y, cz + z0), end=(x1, y, cz + z1), role="rune", width=0.14, depth=0.1,
            mirror=True,
        )
    m.box("rune_dot", size=(0.22, 0.1, 0.22), at=(0, y, cz), role="rune")
    m.box("rune_fist_R", size=(0.7, 0.1, 0.12), at=(1.75, -0.73, 2.2), role="rune", mirror=True)
    # Bouche, fissures, entaille (détails ajoutés)
    m.rect("head", "front", at=(0, -0.35), size=(0.6, 0.1), color="#55523F")
    m.line("lintel", "front", [(-1.4, 0.3), (-1.2, 0.0), (-1.35, -0.3)], "#55523F", width=1)
    m.line("torso", "front", [(0.9, 0.85), (0.7, 0.5), (0.85, 0.2)], "#6A6754", width=1)
    slash_marks(m, "torso", "front", [((-1.0, -0.15), (-0.35, -0.8))], "#E6E2CC", "#55523F")
    return m


def jade_guardian():
    # Gardien de jade : statue de jade en robe, épaulières rondes cerclées d'ivoire, disque d'ivoire
    # sur la poitrine au cœur lumineux, casque à bouton d'ivoire. Neon : yeux, cœur du disque,
    # bracelets
    m = ropilot.model("JadeGuardian", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        jade=dict(color="#3FA372", noise=0.025, shade=0.17, top=0.16, mottle=("#35946A", 0.18, 4)),
        jade_dark=dict(color="#2B7A55", noise=0.025, shade=0.16, top=0.15),
        plate=dict(color="#46AB7A", noise=0.02, shade=0.1, mottle=("#3C9C6E", 0.15, 4), studs=False),
        ivory=dict(color="#E8D7A0", noise=0.025, shade=0.14, top=0.12, studs=False),
        glow=dict(color="#2EE88A", glow=True),
    )
    m.box("base", size=(2.5, 2.0, 0.4), at=(0, 0, 0.2), role="ivory", chamfer=0.1)
    # Robe évasée, ceinture
    m.box("robe", size=(2.5, 1.9, 1.5), at=(0, 0, 1.15), role="jade_dark", chamfer=0.15, taper=(0.8, 0.82))
    m.box("belt", size=(2.1, 1.65, 0.28), at=(0, 0, 1.98), role="ivory", chamfer=0.08)
    # Torse et disque
    m.box("torso", size=(2.3, 1.7, 1.6), at=(0, 0, 2.88), role="jade", chamfer=0.28, faces={"front": "plate"})
    m.box("disc", size=(1.05, 0.14, 1.05), at=(0, -0.9, 2.9), role="ivory", chamfer=0.28)
    m.box("disc_core", size=(0.4, 0.1, 0.4), at=(0, -0.98, 2.9), role="glow", chamfer=0.1)
    # Épaulières rondes cerclées d'ivoire, bras, mains, bracelets lumineux
    m.box("pauldron_R", size=(1.25, 1.35, 1.15), at=(1.55, 0, 3.45), role="jade_dark", chamfer=0.42, mirror=True)
    m.box("pauldron_rim_R", size=(1.29, 1.39, 0.18), at=(1.55, 0, 3.12), role="ivory", chamfer=0.3, mirror=True)
    m.box("arm_R", size=(0.75, 0.85, 1.15), at=(1.62, 0, 2.45), role="jade", chamfer=0.1, mirror=True)
    m.box("cuff_R", size=(0.84, 0.94, 0.16), at=(1.62, 0, 1.98), role="glow", mirror=True)
    m.box("hand_R", size=(0.8, 0.85, 0.6), at=(1.62, -0.05, 1.6), role="jade_dark", chamfer=0.14, mirror=True)
    # Tête, casque, bouton
    m.box("head", size=(1.5, 1.4, 1.3), at=(0, -0.05, 4.3), role="jade", chamfer=0.18, faces={"front": "plate"})
    m.box("helmet", size=(1.75, 1.6, 0.55), at=(0, 0, 4.95), role="jade_dark", chamfer=0.2, taper=(0.82, 0.82))
    m.box("helmet_rim", size=(1.8, 1.65, 0.14), at=(0, 0, 4.7), role="ivory", chamfer=0.06)
    m.box("knob", size=(0.5, 0.5, 0.4), at=(0, 0, 5.4), role="ivory", chamfer=0.12)
    m.box("eye_R", size=(0.3, 0.1, 0.14), at=(0.32, -0.77, 4.34), role="glow", mirror=True)
    # Barbiche sculptée, motif de vagues gravé sur la robe, entaille (détails ajoutés)
    m.rect("head", "front", at=(0, -0.2), size=(0.5, 0.1), color="#1E5A3E")
    m.stamp("head", "front", at=(0, -0.45), rows=["XXXXXXX", ".XXXXX.", "..XXX.."], legend={"X": "#E8D7A0"})
    m.line("robe", "front", [(-0.8, -0.5), (-0.5, -0.3), (-0.2, -0.5), (0.1, -0.3), (0.4, -0.5), (0.7, -0.3)], "#E8D7A0", width=1)
    slash_marks(m, "robe", "front", [((0.1, 0.5), (0.7, 0.0))], "#B8F0D0", "#1E5A3E")
    return m


def living_sarcophagus():
    # Sarcophage vivant : cercueil de pierre dressé, couvercle fendu d'où filtre une lumière
    # turquoise, masque de métal terni aux yeux lumineux, bras emmaillotés qui sortent sur les côtés,
    # bandelettes qui pendent
    m = ropilot.model("LivingSarcophagus", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        sand=dict(color="#C8A874", noise=0.03, shade=0.16, top=0.15, mottle=("#B8986A", 0.18, 4)),
        sand_dark=dict(color="#9C7E50", noise=0.03, shade=0.15, top=0.14),
        lid=dict(color="#D2B27E", noise=0.025, shade=0.1, mottle=("#C0A070", 0.15, 4), studs=False),
        mask=dict(color="#C9A04A", noise=0.025, shade=0.12, mottle=("#9AA066", 0.12, 3), studs=False),
        cloth=dict(color="#E6DCC2", noise=0.03, shade=0.12, streaks=("#C2B694", 0.4, "u"), studs=False),
        glow=dict(color="#22D6C4", glow=True),
    )
    m.box("base", size=(2.4, 1.9, 0.35), at=(0, 0, 0.175), role="sand_dark", chamfer=0.08)
    # Cercueil qui s'élargit vers les épaules
    m.box(
        "coffin", size=(1.9, 1.5, 3.4), at=(0, 0, 2.05), role="sand", chamfer=0.2, taper=(1.18, 1.1),
        faces={"front": "lid"},
    )
    m.box("coffin_head", size=(2.1, 1.7, 1.55), at=(0, 0, 4.5), role="sand", chamfer=0.25, faces={"front": "lid"})
    m.box("mask", size=(1.25, 0.2, 1.3), at=(0, -0.9, 4.48), role="mask", chamfer=0.14)
    m.box("chin", size=(0.32, 0.16, 0.45), at=(0, -0.95, 3.7), role="mask")
    m.box("eye_R", size=(0.28, 0.1, 0.12), at=(0.27, -1.03, 4.6), role="glow", mirror=True)
    # Fentes lumineuses du couvercle
    m.beam("crack0", start=(-0.55, -0.79, 3.3), end=(0.1, -0.79, 2.55), role="glow", width=0.09, depth=0.06, solo=True)
    m.beam("crack1", start=(0.1, -0.79, 2.55), end=(-0.15, -0.79, 1.7), role="glow", width=0.09, depth=0.06, solo=True)
    m.beam("crack2", start=(0.1, -0.79, 2.55), end=(0.5, -0.79, 2.2), role="glow", width=0.07, depth=0.06, solo=True)
    m.beam("crack_back0", start=(0.5, 0.8, 3.4), end=(-0.1, 0.8, 2.6), role="glow", width=0.09, depth=0.06, solo=True)
    m.beam("crack_back1", start=(-0.1, 0.8, 2.6), end=(0.3, 0.8, 1.6), role="glow", width=0.09, depth=0.06, solo=True)
    # Bras emmaillotés
    m.beam("arm_R", start=(1.0, 0, 3.35), end=(1.75, -0.55, 2.85), role="cloth", width=0.55, depth=0.55, mirror=True)
    m.box("hand_R", size=(0.6, 0.6, 0.55), at=(1.85, -0.65, 2.72), role="cloth", chamfer=0.12, mirror=True)
    # Bandelettes qui pendent
    m.beam("strip0", start=(0.6, -0.78, 1.5), end=(0.75, -0.95, 0.6), role="cloth", width=0.22, depth=0.06, solo=True)
    m.beam("strip1", start=(-0.75, -0.7, 3.0), end=(-0.95, -0.85, 2.1), role="cloth", width=0.2, depth=0.06, solo=True)
    m.beam("strip2", start=(1.75, -0.65, 2.5), end=(1.7, -0.75, 1.8), role="cloth", width=0.18, depth=0.06, solo=True)
    # Couvercle peint : coiffe rayée, bandes, motifs ; fissure du masque (détails ajoutés)
    for u in (-0.85, -0.6, 0.6, 0.85):
        m.rect("coffin_head", "front", at=(u, 0), size=(0.14, 1.3), color="#2F7C9A")
    for v in (0.9, 0.3, -0.3, -0.9):
        m.rect("coffin", "front", at=(0, v), size=(1.9, 0.12), color="#2F7C9A")
    for u in (-0.55, 0, 0.55):
        m.rect("coffin", "front", at=(u, 1.25), size=(0.2, 0.2), color="#8A3A22")
    for sx in (-0.27, 0.27):
        m.rect("mask", "front", at=(sx, 0.12), size=(0.46, 0.26), color="#3A2E18")
    m.rect("mask", "front", at=(0, -0.08), size=(0.1, 0.3), color="#8A6A2A")
    m.rect("mask", "front", at=(0, -0.38), size=(0.34, 0.08), color="#3A2E18")
    m.line("mask", "front", [(0.45, 0.5), (0.3, 0.2), (0.4, -0.05)], "#4A3A1E", width=1)
    slash_marks(m, "coffin", "front", [((0.25, -0.5), (0.75, -1.15))], "#FFF0C8", "#5A4628")
    return m


def sun_idol():
    # Idole solaire : idole de terre cuite trapue au gros ventre, mains posées dessus, bandeau
    # turquoise, grand disque solaire lumineux dans le dos avec ses rayons (Neon)
    m = ropilot.model("SunIdol", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        clay=dict(color="#C0702A", noise=0.03, shade=0.17, top=0.15, mottle=("#B0642A", 0.18, 4)),
        clay_dark=dict(color="#8E4E1C", noise=0.03, shade=0.15, top=0.14),
        plate=dict(color="#C87A34", noise=0.025, shade=0.1, mottle=("#B86C2C", 0.15, 4), studs=False),
        band=dict(color="#3FA0A8", noise=0.025, shade=0.12, studs=False),
        sun=dict(color="#FFB020", glow=True),
    )
    m.box("base", size=(2.5, 2.0, 0.45), at=(0, 0, 0.225), role="clay_dark", chamfer=0.1)
    m.box("leg_R", size=(0.95, 1.05, 0.7), at=(0.62, 0, 0.8), role="clay_dark", chamfer=0.14, mirror=True)
    # Gros ventre, mains posées dessus
    m.box("belly", size=(2.7, 2.0, 1.95), at=(0, 0, 2.08), role="clay", chamfer=0.55, faces={"front": "plate"})
    m.box("arm_R", size=(0.8, 0.9, 1.2), at=(1.5, -0.1, 2.35), role="clay", chamfer=0.2, mirror=True)
    m.box("hand_R", size=(0.75, 0.55, 0.5), at=(1.0, -0.95, 1.85), role="clay_dark", chamfer=0.12, mirror=True)
    # Tête, bandeau
    m.box("head", size=(2.0, 1.7, 1.55), at=(0, -0.05, 3.8), role="clay", chamfer=0.3, faces={"front": "plate"})
    m.box("headband", size=(2.05, 1.75, 0.26), at=(0, -0.05, 4.32), role="band", chamfer=0.12)
    # Disque solaire et rayons
    m.prism("sun", radius=1.75, height=0.22, at=(0, 0.95, 3.85), role="sun", sides=12, rot=(90, 0, 0))
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        x0, z0 = math.cos(a) * 1.65, math.sin(a) * 1.65
        x1, z1 = math.cos(a) * 2.45, math.sin(a) * 2.45
        if z1 < -0.9:
            continue  # pas de rayon sous le ventre
        m.beam(f"ray{i}", start=(x0, 0.95, 3.85 + z0), end=(x1, 0.95, 3.85 + z1), role="sun", width=0.16, depth=0.6, taper=0.15, solo=True)
    # Visage : yeux fermés, sereins, bouche ronde ; soleil gravé sur le ventre ; entaille (détails ajoutés)
    for sx in (-0.42, 0.42):
        m.stamp("head", "front", at=(sx, 0.0), rows=["X...X", ".XXX."], legend={"X": "#3A1E0C"})
    m.stamp("head", "front", at=(0, -0.42), rows=[".XX.", "X..X", ".XX."], legend={"X": "#3A1E0C"})
    sun_rows = ["..X..", "X.X.X", ".XXX.", "XXXXX", ".XXX.", "X.X.X", "..X.."]
    m.stamp("belly", "front", at=(0.15, 0.05), rows=sun_rows, legend={"X": "#F2B040"}, cell=0.14)
    slash_marks(m, "belly", "front", [((-0.8, 0.35), (-0.4, -0.15))], "#F4C08A", "#5A2A0C")
    return m


def cloud_sentinel():
    # Sentinelle des nuages : gardien de marbre blanc posé sur un nuage, ailes de plumes aux
    # pointes bleues, crête bleue, visière et gemme de poitrine lumineuses (Neon)
    m = ropilot.model("CloudSentinel", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        marble=dict(color="#F2F5FA", noise=0.02, shade=0.13, top=0.08, mottle=("#E2E8F2", 0.12, 5)),
        plate=dict(color="#EEF2F8", noise=0.02, shade=0.1, studs=False),
        trim=dict(color="#6FA8F0", noise=0.02, shade=0.14, top=0.12, studs=False),
        cloud=dict(color="#FFFFFF", noise=0.012, shade=0.08, studs=False),
        feather=dict(color="#F4F6FA", noise=0.02, shade=0.16, streaks=("#D6DDEA", 0.35, "u"), studs=False),
        glow=dict(color="#3AA8FF", glow=True),
    )
    # Nuage
    m.box("cloud", size=(2.8, 2.2, 0.8), at=(0, 0, 0.4), role="cloud", chamfer=0.35)
    m.box("puff_R", size=(1.2, 1.3, 1.0), at=(1.25, -0.2, 0.55), role="cloud", chamfer=0.4, mirror=True)
    m.box("puff_front", size=(1.3, 1.0, 0.9), at=(0.3, -0.95, 0.5), role="cloud", chamfer=0.4, solo=True)
    m.box("puff_back", size=(1.2, 1.0, 0.95), at=(-0.4, 1.0, 0.5), role="cloud", chamfer=0.4, solo=True)
    # Bas du corps qui sort du nuage, ceinture, torse
    m.box("waist", size=(1.6, 1.3, 1.2), at=(0, 0, 1.35), role="marble", chamfer=0.15, taper=(1.25, 1.18))
    m.box("belt", size=(2.0, 1.55, 0.22), at=(0, 0, 2.0), role="trim", chamfer=0.08)
    m.box("torso", size=(2.2, 1.6, 1.6), at=(0, 0, 2.9), role="marble", chamfer=0.28, faces={"front": "plate"})
    m.box("gem", size=(0.46, 0.1, 0.46), at=(0, -0.84, 3.0), role="glow", rot=(0, 45, 0))
    # Épaules, bras, mains
    m.box("shoulder_R", size=(1.0, 1.25, 0.8), at=(1.4, 0, 3.5), role="marble", chamfer=0.25, mirror=True)
    m.box("shoulder_trim_R", size=(1.04, 1.29, 0.14), at=(1.4, 0, 3.15), role="trim", chamfer=0.1, mirror=True)
    m.box("arm_R", size=(0.7, 0.8, 1.15), at=(1.5, 0, 2.5), role="marble", chamfer=0.1, mirror=True)
    m.box("hand_R", size=(0.75, 0.8, 0.55), at=(1.5, -0.05, 1.7), role="trim", chamfer=0.12, mirror=True)
    # Ailes : trois rangées de plumes, pointes bleues
    for i, (ex, ez, sz) in enumerate([(1.9, 5.9, 3.55), (2.45, 5.15, 3.35), (2.75, 4.3, 3.15)]):
        sx, ey = 0.5, 1.15 + i * 0.1
        m.beam(f"wing{i}_R", start=(sx, 0.85, sz), end=(ex, ey, ez), role="feather", width=0.2, depth=0.85, taper=0.75, mirror=True)
        dx, dz = ex - sx, ez - sz
        k = 0.42 / math.hypot(dx, dz)
        m.beam(
            f"tip{i}_R", start=(ex - dx * k, ey, ez - dz * k), end=(ex + dx * k * 0.5, ey, ez + dz * k * 0.5),
            role="trim", width=0.22, depth=0.62, taper=0.3, mirror=True,
        )
    # Tête, crête, visière lumineuse
    m.box("head", size=(1.4, 1.3, 1.3), at=(0, -0.05, 4.35), role="marble", chamfer=0.2, faces={"front": "plate"})
    m.box("crest", size=(0.26, 1.4, 0.55), at=(0, 0.05, 5.2), role="trim", chamfer=0.08)
    m.box("visor", size=(1.05, 0.1, 0.17), at=(0, -0.73, 4.45), role="glow")
    # Liseré bleu, entaille (détails ajoutés)
    m.rect("torso", "front", at=(0, 0.7), size=(2.0, 0.1), color="#6FA8F0")
    slash_marks(m, "torso", "front", [((-0.9, 0.4), (-0.3, -0.45))], "#FFFFFF", "#9AA6BC")
    return m


def feather_wing(m, name, root, tips, role, tip_role, width=0.85):
    # Aile de plumes : une plume par bout, de la racine (dans le dos) vers chaque bout, pointe colorée
    sx, sy, sz = root
    for i, (ex, ey, ez) in enumerate(tips):
        m.beam(f"{name}{i}_R", start=(sx, sy, sz - i * 0.2), end=(ex, ey, ez), role=role, width=0.2, depth=width, taper=0.75, mirror=True)
        dx, dz = ex - sx, ez - (sz - i * 0.2)
        k = 0.42 / math.hypot(dx, dz)
        m.beam(
            f"{name}_tip{i}_R", start=(ex - dx * k, ey, ez - dz * k), end=(ex + dx * k * 0.5, ey, ez + dz * k * 0.5),
            role=tip_role, width=0.22, depth=width * 0.72, taper=0.3, mirror=True,
        )


def zigzag(m, name, points, y, role, width=0.12):
    # Trait lumineux brisé (éclair, fissure) posé sur une face avant, à la profondeur y
    for i in range(len(points) - 1):
        (x0, z0), (x1, z1) = points[i], points[i + 1]
        m.beam(f"{name}{i}", start=(x0, y, z0), end=(x1, y, z1), role=role, width=width, depth=0.08, solo=True)


def storm_griffin():
    # Griffon de tempête : statue d'ardoise dressée sur ses pattes arrière, tête d'aigle au bec
    # jaune, aigrettes, grandes ailes aux pointes jaunes, pattes avant levées. Neon : yeux et éclair
    # sur le poitrail ; éclairs peints sur les flancs
    m = ropilot.model("StormGriffin", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        slate=dict(color="#5E6A88", noise=0.03, shade=0.17, top=0.15, mottle=("#525D7A", 0.18, 4)),
        slate_dark=dict(color="#454F68", noise=0.03, shade=0.15, top=0.14),
        feather=dict(color="#8A94AE", noise=0.025, shade=0.15, top=0.12, streaks=("#77819C", 0.3, "u"), studs=False),
        feather_light=dict(color="#B4BCD0", noise=0.025, shade=0.13, top=0.1, studs=False),
        beak=dict(color="#E8B830", noise=0.025, shade=0.15, top=0.12, studs=False),
        glow=dict(color="#FFD83A", glow=True),
    )
    m.box("base", size=(2.5, 2.1, 0.4), at=(0, 0, 0.2), role="slate_dark", chamfer=0.1)
    # Pattes arrière de lion, corps dressé, poitrail de plumes
    m.box("haunch_R", size=(1.0, 1.5, 1.05), at=(0.72, 0.2, 0.92), role="slate", chamfer=0.25, mirror=True)
    m.box("foot_R", size=(0.75, 0.95, 0.3), at=(0.72, -0.45, 0.55), role="slate_dark", chamfer=0.08, mirror=True)
    m.box("body", size=(2.0, 1.7, 2.0), at=(0, 0.05, 2.35), role="slate", chamfer=0.35, taper=(0.92, 0.92))
    m.box("chest", size=(1.55, 0.35, 1.35), at=(0, -0.8, 2.75), role="feather_light", chamfer=0.15)
    # Pattes avant levées, serres
    m.beam("foreleg_R", start=(0.7, -0.55, 3.0), end=(1.05, -1.2, 2.35), role="slate", width=0.5, depth=0.5, mirror=True)
    m.box("talon_R", size=(0.55, 0.55, 0.42), at=(1.08, -1.28, 2.2), role="beak", chamfer=0.1, mirror=True)
    # Cou, tête d'aigle, bec, aigrettes
    m.box("neck", size=(1.15, 1.15, 0.5), at=(0, -0.05, 3.55), role="feather")
    m.box("head", size=(1.35, 1.5, 1.2), at=(0, -0.1, 4.3), role="feather_light", chamfer=0.2)
    m.box("beak", size=(0.5, 0.72, 0.42), at=(0, -1.15, 4.12), role="beak", taper=(0.7, 0.8), axis="y")
    m.box("beak_hook", size=(0.34, 0.28, 0.4), at=(0, -1.42, 3.97), role="beak")
    m.beam("tuft_R", start=(0.42, 0.25, 4.8), end=(0.68, 0.75, 5.45), role="feather", width=0.24, depth=0.3, taper=0.3, mirror=True)
    m.box("eye_R", size=(0.28, 0.1, 0.18), at=(0.44, -0.88, 4.62), role="glow", mirror=True)
    # Ailes
    feather_wing(m, "wing", (0.55, 0.85, 3.4), [(1.7, 1.25, 6.0), (2.35, 1.3, 5.3), (2.75, 1.35, 4.45)], "feather", "beak", width=0.95)
    # Éclair lumineux sur le poitrail
    zigzag(m, "bolt", [(0.2, 3.35), (-0.25, 2.8), (0.2, 2.65), (-0.2, 2.1)], -1.0, "glow", width=0.14)
    # Éclairs peints sur les flancs, plumes du poitrail, entaille (détails ajoutés)
    bolt = ["....XX", "...XX.", "..XX..", ".XXXXX", "...XX.", "..XX..", ".XX...", "XX...."]
    for side in ("left", "right"):
        m.stamp("body", side, at=(0, 0.1), rows=bolt, legend={"X": "#FFD83A"}, cell=0.14)
    for v in (0.35, -0.05, -0.45):
        m.line("chest", "front", [(-0.6, v + 0.15), (0, v - 0.05), (0.6, v + 0.15)], "#8A94AE", width=1)
    slash_marks(m, "chest", "front", [((0.15, 0.55), (0.65, 0.0))], "#FFFFFF", "#5E6A88")
    return m


def thunder_golem():
    # Golem de foudre : roc bleu nuit anguleux parcouru de fissures électriques lumineuses, cœur en
    # losange, tiges de métal aux épaules dont le bout brille, tête en coin à visière lumineuse
    m = ropilot.model("ThunderGolem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        rock=dict(color="#4A5684", noise=0.03, shade=0.17, top=0.15, mottle=("#404B76", 0.2, 5)),
        rock_dark=dict(color="#36406A", noise=0.03, shade=0.15, top=0.14),
        face=dict(color="#525E8E", noise=0.025, shade=0.1, mottle=("#48548A", 0.15, 5), studs=False),
        metal=dict(color="#9AA3B8", noise=0.02, shade=0.15, top=0.15, studs=False),
        glow=dict(color="#5FE8FF", glow=True),
    )
    m.box("leg_R", size=(1.05, 1.15, 1.25), at=(0.72, 0, 0.625), role="rock_dark", chamfer=0.16, mirror=True)
    m.box("hips", size=(2.4, 1.7, 0.55), at=(0, 0, 1.5), role="rock_dark", chamfer=0.15)
    m.box("torso", size=(2.8, 2.0, 2.2), at=(0, 0, 2.85), role="rock", chamfer=0.3, taper=(1.15, 1.0), faces={"front": "face"})
    m.box("core", size=(0.75, 0.12, 0.75), at=(0, -1.02, 2.95), role="glow", rot=(0, 45, 0))
    # Épaules, tiges, bras, poings
    m.box("shoulder_R", size=(1.3, 1.5, 1.1), at=(1.95, 0, 3.85), role="rock", chamfer=0.25, mirror=True)
    m.beam("rod_R", start=(2.05, 0.3, 4.3), end=(2.35, 0.55, 5.35), role="metal", width=0.16, mirror=True)
    m.box("rod_ring_R", size=(0.34, 0.34, 0.1), at=(2.2, 0.42, 4.8), role="metal", mirror=True)
    m.box("rod_tip_R", size=(0.3, 0.3, 0.3), at=(2.37, 0.56, 5.45), role="glow", mirror=True)
    m.box("arm_R", size=(0.95, 1.0, 1.4), at=(2.15, 0, 2.75), role="rock_dark", chamfer=0.14, mirror=True)
    m.box("fist_R", size=(1.4, 1.45, 1.2), at=(2.2, -0.05, 1.5), role="rock", chamfer=0.25, mirror=True)
    # Tête en coin, visière
    m.box("head", size=(1.65, 1.45, 1.2), at=(0, -0.1, 4.55), role="rock", chamfer=0.18, taper=(0.82, 0.9), faces={"front": "face"})
    m.box("visor", size=(1.1, 0.1, 0.18), at=(0, -0.84, 4.6), role="glow")
    # Fissures électriques : poitrine (depuis le cœur), poings, tête
    y = -1.0
    zigzag(m, "crack_a", [(0.35, 3.25), (0.7, 3.5), (0.6, 3.75), (1.0, 3.9)], y, "glow")
    zigzag(m, "crack_b", [(-0.35, 2.7), (-0.75, 2.45), (-0.6, 2.15), (-1.0, 1.95)], y, "glow")
    zigzag(m, "crack_c", [(-0.3, 3.3), (-0.55, 3.6), (-0.85, 3.55)], y, "glow")
    zigzag(m, "crack_d", [(0.3, 2.6), (0.55, 2.3), (0.9, 2.35)], y, "glow")
    zigzag(m, "crack_fr", [(1.9, 1.85), (2.2, 1.6), (2.05, 1.38), (2.35, 1.18)], -0.79, "glow", width=0.1)
    zigzag(m, "crack_fl", [(-1.95, 1.85), (-2.25, 1.6), (-2.1, 1.35)], -0.79, "glow", width=0.1)
    zigzag(m, "crack_h", [(0.45, 5.05), (0.25, 4.85), (0.4, 4.75)], -0.76, "glow", width=0.08)
    slash_marks(m, "torso", "front", [((-0.95, -0.05), (-0.45, -0.75))], "#8A9AD0", "#262E50")
    return m


def sky_titan():
    # Titan céleste : géant de marbre barbu en toge, écharpe et cape bleues, auréole
    # dorée qui flotte au-dessus de la tête (Neon), fermoir lumineux à l'épaule
    m = ropilot.model("SkyTitan", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        marble=dict(color="#E8E2D0", noise=0.02, shade=0.15, top=0.1, mottle=("#DAD3BE", 0.15, 5)),
        marble_dark=dict(color="#C8C0AA", noise=0.025, shade=0.14, top=0.12),
        plate=dict(color="#EEE8D8", noise=0.02, shade=0.1, studs=False),
        cloth=dict(color="#DCE6F5", noise=0.02, shade=0.14, streaks=("#C4D2EA", 0.35, "v"), studs=False),
        sash=dict(color="#6F98D8", noise=0.02, shade=0.12, studs=False),
        beard=dict(color="#F6F2E8", noise=0.025, shade=0.12, streaks=("#DDD6C6", 0.4, "v"), studs=False),
        glow=dict(color="#FFD45A", glow=True),
    )
    m.box("base", size=(2.6, 2.0, 0.4), at=(0, 0, 0.2), role="marble_dark", chamfer=0.1)
    m.box("leg_R", size=(0.95, 1.05, 1.3), at=(0.62, 0, 1.05), role="marble", chamfer=0.1, mirror=True)
    m.box("toga", size=(2.3, 1.65, 0.95), at=(0, 0, 1.95), role="cloth", chamfer=0.12, taper=(0.95, 0.95))
    m.box("torso", size=(2.6, 1.8, 1.9), at=(0, 0, 3.3), role="marble", chamfer=0.3, taper=(1.12, 1.0), faces={"front": "plate"})
    m.beam("sash", start=(-1.05, -0.93, 2.5), end=(0.95, -0.93, 4.05), role="sash", width=0.52, depth=0.1)
    m.box("clasp", size=(0.36, 0.1, 0.36), at=(0.78, -1.0, 3.9), role="glow", rot=(0, 45, 0), solo=True)
    m.box("shoulder_R", size=(1.1, 1.3, 0.95), at=(1.65, 0, 3.85), role="marble", chamfer=0.25, mirror=True)
    m.box("arm_R", size=(0.85, 0.95, 1.5), at=(1.8, 0, 2.85), role="marble", chamfer=0.12, mirror=True)
    m.box("hand_R", size=(0.85, 0.9, 0.7), at=(1.8, -0.05, 1.85), role="marble_dark", chamfer=0.14, mirror=True)
    m.box("neck", size=(0.8, 0.8, 0.3), at=(0, 0, 4.4), role="marble")
    m.box("head", size=(1.5, 1.4, 1.35), at=(0, -0.05, 5.05), role="marble", chamfer=0.18, faces={"front": "plate"})
    m.box("beard", size=(0.85, 0.38, 1.0), at=(0, -0.78, 4.42), role="beard", chamfer=0.1, taper=(1.65, 1.0))
    m.box("moustache", size=(1.05, 0.16, 0.2), at=(0, -0.98, 4.86), role="beard", chamfer=0.05)
    m.box("cape", size=(2.7, 0.22, 3.0), at=(0, 1.0, 2.75), role="sash", chamfer=0.06, taper=(0.82, 1.0))
    m.box("hair", size=(1.62, 1.52, 0.35), at=(0, -0.05, 5.72), role="beard", chamfer=0.12)
    # Auréole : octogone de Neon qui flotte au-dessus de la tête
    r, hz = 0.85, 6.3
    pts = [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for a in range(0, 360, 45)]
    for i in range(8):
        (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % 8]
        m.beam(f"halo{i}", start=(x0, y0, hz), end=(x1, y1, hz), role="glow", width=0.16, depth=0.16, solo=True)  # flotte : soudée en jeu
    # Visage sévère, plis de toge, entaille (détails ajoutés)
    for sx in (-0.33, 0.33):
        m.rect("head", "front", at=(sx, 0.22), size=(0.3, 0.12), color="#5A6A8A")
    m.rect("head", "front", at=(0, 0.42), size=(1.0, 0.08), color="#B8AE94")
    for u in (-0.6, 0, 0.6):
        m.rect("toga", "front", at=(u, -0.05), size=(0.08, 0.7), color="#B8C8E2")
    slash_marks(m, "torso", "front", [((-1.0, -0.2), (-0.45, -0.75))], "#FFFFFF", "#9A927C")
    return m


def shadow_wraith():
    # Spectre d'ombre : cape violette en lambeaux, mantelet, capuche pointue au visage vide où
    # brillent deux yeux, longues manches aux griffes sombres, amulette lumineuse. L'aura de volutes
    # et d'étincelles est ajoutée par le jeu (Config/Dummies.Auras)
    m = ropilot.model("ShadowWraith", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        cloak=dict(color="#54446E", noise=0.03, shade=0.18, top=0.12, streaks=("#483A60", 0.35, "v")),
        cloak_dark=dict(color="#3A2E50", noise=0.03, shade=0.16, top=0.12),
        void=dict(color="#0C0814", noise=0.01, shade=0.02, studs=False),
        claw=dict(color="#4A4458", noise=0.025, shade=0.15, top=0.12, studs=False),
        glow=dict(color="#9A6BFF", glow=True),
    )
    m.box("base", size=(1.9, 1.7, 0.3), at=(0, 0, 0.15), role="cloak_dark", chamfer=0.08)
    # Le spectre flotte : un filet d'ombre relie le socle à la cape, lambeaux en pointes sous l'ourlet
    m.box("wisp", size=(0.9, 0.8, 0.65), at=(0, 0, 0.62), role="cloak_dark", taper=(1.7, 1.7))
    m.box("robe", size=(2.3, 1.85, 1.75), at=(0, 0, 1.82), role="cloak", chamfer=0.15, taper=(0.8, 0.82))
    hem = [(-0.85, -0.72), (-0.28, -0.72), (0.28, -0.72), (0.85, -0.72), (-0.85, 0.72), (0.0, 0.72), (0.85, 0.72), (-1.0, 0.0), (1.0, 0.0)]
    for i, (x, y) in enumerate(hem):
        m.pyramid(f"tatter{i}", size=(0.5, 0.42, 0.6), at=(x, y, 0.7), role="cloak", rot=(180, 0, 0), solo=True)
    m.box("chest", size=(1.95, 1.55, 1.3), at=(0, 0, 3.2), role="cloak", chamfer=0.22)
    m.box("mantle", size=(2.8, 1.75, 0.5), at=(0, 0, 3.9), role="cloak_dark", chamfer=0.18)
    m.box("amulet", size=(0.3, 0.1, 0.42), at=(0, -0.82, 3.3), role="glow")
    # Manches et griffes
    m.beam("sleeve_R", start=(1.1, 0, 3.75), end=(1.8, -0.45, 2.55), role="cloak", width=0.75, depth=0.75, mirror=True)
    m.box("cuff_R", size=(0.7, 0.7, 0.25), at=(1.84, -0.48, 2.42), role="cloak_dark", chamfer=0.06, mirror=True)
    for i, dx in enumerate((-0.2, 0.0, 0.2)):
        m.beam(f"claw{i}_R", start=(1.84 + dx, -0.5, 2.35), end=(1.84 + dx * 1.6, -0.7, 1.75), role="claw", width=0.12, taper=0.3, mirror=True)
    # Capuche, visage vide, yeux, pointe rejetée en arrière
    m.box("hood", size=(1.75, 1.7, 1.7), at=(0, 0.05, 4.9), role="cloak", chamfer=0.25, taper=(0.42, 0.7))
    m.box("void", size=(1.05, 0.12, 0.95), at=(0, -0.74, 4.7), role="void", chamfer=0.1)
    m.box("brim", size=(1.45, 0.42, 0.28), at=(0, -0.74, 5.3), role="cloak_dark", chamfer=0.08)
    m.box("flap_R", size=(0.3, 0.42, 1.05), at=(0.66, -0.78, 4.7), role="cloak_dark", chamfer=0.06, mirror=True)
    m.box("eye_R", size=(0.24, 0.1, 0.14), at=(0.25, -0.82, 4.8), role="glow", mirror=True)
    m.beam("hood_tip", start=(0, 0.2, 5.6), end=(0, 0.95, 6.25), role="cloak", width=0.7, depth=0.6, taper=0.1)
    # Liseré violet sur l'ourlet, entaille (détails ajoutés)
    m.rect("robe", "front", at=(0, -0.72), size=(2.2, 0.1), color="#8A6AD0")
    m.rect("mantle", "front", at=(0, -0.12), size=(2.6, 0.08), color="#8A6AD0")
    slash_marks(m, "chest", "front", [((-0.75, 0.4), (-0.2, -0.35))], "#7A6A96", "#140E1E")
    return m


def gargoyle():
    # Gargouille : accroupie sur son perchoir, ailes de chauve-souris repliées vers le haut, cornes
    # couchées en arrière, museau aux crocs, yeux et fissure de poitrine rouges lumineux, griffes
    # posées sur les genoux. L'aura (poussière de pierre, braises) est ajoutée par le jeu
    m = ropilot.model("Gargoyle", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        stone=dict(color="#8C8C98", noise=0.035, shade=0.18, top=0.15, mottle=("#7E7E8A", 0.25, 5)),
        stone_dark=dict(color="#666672", noise=0.03, shade=0.16, top=0.14),
        face=dict(color="#94949F", noise=0.03, shade=0.1, mottle=("#86868F", 0.2, 5), studs=False),
        membrane=dict(color="#5C5A6A", noise=0.03, shade=0.14, streaks=("#4E4C5A", 0.3, "v"), studs=False),
        horn=dict(color="#D6CFBC", noise=0.025, shade=0.14, top=0.12, studs=False),
        glow=dict(color="#FF3B3B", glow=True),
    )
    m.box("perch", size=(2.3, 2.0, 0.6), at=(0, 0, 0.3), role="stone_dark", chamfer=0.12)
    # Pattes accroupies : pieds, cuisses, griffes d'orteils
    m.box("foot_R", size=(0.85, 1.2, 0.45), at=(0.72, -0.3, 0.82), role="stone_dark", chamfer=0.1, mirror=True)
    for i, dx in enumerate((-0.25, 0.0, 0.25)):
        m.pyramid(f"toe{i}_R", size=(0.2, 0.3, 0.22), at=(0.72 + dx, -0.98, 0.72), role="horn", rot=(90, 0, 0), mirror=True)
    m.box("thigh_R", size=(0.95, 1.55, 1.05), at=(0.85, -0.1, 1.55), role="stone", chamfer=0.22, mirror=True)
    # Corps voûté
    m.box("torso", size=(2.3, 1.7, 2.0), at=(0, 0.2, 2.75), role="stone", chamfer=0.3, taper=(1.12, 1.0), faces={"front": "face"})
    m.box("hump", size=(1.9, 0.6, 1.0), at=(0, 1.15, 3.35), role="stone_dark", chamfer=0.2)
    # Bras posés sur les genoux, griffes
    m.beam("arm_R", start=(1.3, 0.0, 3.45), end=(1.05, -0.75, 2.15), role="stone", width=0.6, depth=0.6, mirror=True)
    m.box("hand_R", size=(0.65, 0.65, 0.42), at=(1.05, -0.8, 2.05), role="stone_dark", chamfer=0.08, mirror=True)
    for i, dx in enumerate((-0.2, 0.0, 0.2)):
        m.beam(f"claw{i}_R", start=(1.05 + dx, -1.0, 2.0), end=(1.05 + dx * 1.3, -1.25, 1.62), role="horn", width=0.11, taper=0.3, mirror=True)
    # Tête : museau, crocs, sourcils, yeux, cornes
    m.box("head", size=(1.65, 1.5, 1.3), at=(0, -0.35, 4.35), role="stone", chamfer=0.22, taper=(0.9, 0.92), faces={"front": "face"})
    m.box("snout", size=(1.05, 0.55, 0.6), at=(0, -1.25, 4.05), role="stone", chamfer=0.12)
    m.box("nose", size=(0.5, 0.2, 0.22), at=(0, -1.55, 4.28), role="stone_dark", chamfer=0.05)
    m.pyramid("fang_R", size=(0.16, 0.16, 0.28), at=(0.3, -1.45, 3.65), role="horn", rot=(180, 0, 0), mirror=True)
    m.box("brow", size=(1.5, 0.3, 0.22), at=(0, -1.12, 4.78), role="stone_dark", chamfer=0.06)
    m.box("eye_R", size=(0.32, 0.1, 0.17), at=(0.36, -1.12, 4.55), role="glow", mirror=True)
    m.beam("horn_R", start=(0.5, -0.2, 4.9), end=(0.95, 0.45, 5.95), role="horn", width=0.32, taper=0.2, mirror=True)
    m.beam("ear_R", start=(0.8, -0.3, 4.6), end=(1.35, -0.1, 4.95), role="stone_dark", width=0.18, depth=0.4, taper=0.3, mirror=True)
    # Ailes repliées vers le haut, griffe au bout de chaque nervure
    feather_wing(m, "wing", (0.7, 0.95, 3.9), [(2.3, 1.35, 5.85), (2.65, 1.25, 4.6), (2.25, 1.15, 3.35)], "membrane", "stone_dark", width=0.8)
    # Queue en pointe
    m.beam("tail", start=(0, 1.0, 1.4), end=(-0.9, 1.45, 0.75), role="stone_dark", width=0.3, taper=0.5, solo=True)
    m.pyramid("tail_tip", size=(0.35, 0.35, 0.4), at=(-1.05, 1.5, 0.72), role="stone_dark", rot=(0, -90, 0), solo=True)
    # Fissure rouge sur la poitrine, entaille (détails ajoutés)
    zigzag(m, "crack", [(-0.2, 3.4), (0.15, 3.05), (-0.1, 2.75), (0.25, 2.4)], -0.68, "glow", width=0.12)
    slash_marks(m, "torso", "front", [((0.35, 0.65), (0.85, 0.1))], "#B8B8C2", "#3A3A44")
    return m


def abyss_demon():
    # Démon de l'abîme : colosse cramoisi aux sabots, épaulières à pointes, cornes en deux coudes au
    # bout lumineux, couronne de flammes violettes, gueule aux crocs, runes violettes sur la
    # poitrine, queue en pique. L'aura (flammes violettes, braises) est ajoutée par le jeu
    m = ropilot.model("AbyssDemon", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        skin=dict(color="#9A3352", noise=0.03, shade=0.18, top=0.14, mottle=("#8A2C49", 0.2, 5)),
        skin_dark=dict(color="#6E2340", noise=0.03, shade=0.16, top=0.13),
        face=dict(color="#A2375A", noise=0.025, shade=0.1, mottle=("#93304F", 0.15, 5), studs=False),
        armor=dict(color="#3E3348", noise=0.025, shade=0.16, top=0.15, studs=False),
        horn=dict(color="#2E2430", noise=0.02, shade=0.14, top=0.12, studs=False),
        void=dict(color="#140810", noise=0.01, shade=0.02, studs=False),
        bone=dict(color="#E6DCC8", noise=0.02, shade=0.12, studs=False),
        glow=dict(color="#C44BFF", glow=True),
    )
    # Sabots, jambes, ceinture
    m.box("hoof_R", size=(0.85, 1.05, 0.42), at=(0.68, -0.05, 0.21), role="horn", chamfer=0.08, mirror=True)
    m.box("shin_R", size=(0.75, 0.8, 1.05), at=(0.68, 0.1, 0.94), role="skin_dark", chamfer=0.12, mirror=True)
    m.box("thigh_R", size=(1.0, 1.15, 0.95), at=(0.72, -0.05, 1.9), role="skin", chamfer=0.18, mirror=True)
    m.box("belt", size=(2.3, 1.55, 0.45), at=(0, 0, 2.5), role="armor", chamfer=0.1)
    m.box("buckle", size=(0.45, 0.1, 0.32), at=(0, -0.8, 2.5), role="glow")
    # Torse massif, épaulières à pointes
    m.box("torso", size=(2.9, 1.8, 1.85), at=(0, 0, 3.6), role="skin", chamfer=0.3, taper=(1.2, 1.0), faces={"front": "face"})
    m.box("shoulder_R", size=(1.15, 1.45, 0.85), at=(1.9, 0, 4.4), role="armor", chamfer=0.18, mirror=True)
    for i, dy in enumerate((-0.4, 0.0, 0.4)):
        m.pyramid(f"spike{i}_R", size=(0.3, 0.3, 0.5), at=(1.95, dy, 5.05), role="bone", mirror=True)
    # Bras et griffes
    m.beam("arm_R", start=(1.95, 0, 4.0), end=(2.2, -0.3, 2.75), role="skin", width=0.78, depth=0.78, mirror=True)
    m.box("hand_R", size=(0.9, 0.9, 0.7), at=(2.25, -0.35, 2.4), role="skin_dark", chamfer=0.15, mirror=True)
    for i, dx in enumerate((-0.25, 0.0, 0.25)):
        m.beam(f"claw{i}_R", start=(2.25 + dx, -0.6, 2.1), end=(2.25 + dx * 1.3, -0.85, 1.6), role="bone", width=0.12, taper=0.3, mirror=True)
    # Tête : gueule, crocs, sourcils, yeux, cornes, couronne de flammes
    m.box("head", size=(1.55, 1.4, 1.2), at=(0, -0.2, 5.1), role="skin", chamfer=0.2, taper=(0.9, 0.92), faces={"front": "face"})
    m.box("jaw", size=(1.25, 0.55, 0.42), at=(0, -0.78, 4.55), role="skin_dark", chamfer=0.1)
    m.box("maw", size=(0.95, 0.1, 0.32), at=(0, -0.93, 4.7), role="void")
    m.pyramid("fang_R", size=(0.18, 0.12, 0.34), at=(0.3, -0.99, 4.68), role="bone", mirror=True)
    m.box("brow", size=(1.35, 0.25, 0.2), at=(0, -0.9, 5.42), role="skin_dark", chamfer=0.05)
    m.box("eye_R", size=(0.36, 0.1, 0.18), at=(0.34, -0.93, 5.18), role="glow", mirror=True)
    m.beam("horn_a_R", start=(0.5, -0.1, 5.5), end=(1.3, 0.1, 5.95), role="horn", width=0.4, taper=0.7, mirror=True)
    m.beam("horn_b_R", start=(1.25, 0.1, 5.85), end=(1.2, 0.25, 6.65), role="horn", width=0.3, taper=0.45, mirror=True)
    m.pyramid("horn_tip_R", size=(0.16, 0.16, 0.3), at=(1.2, 0.25, 6.7), role="glow", mirror=True)
    for i, (x, h) in enumerate(((-0.32, 0.5), (0.0, 0.75), (0.32, 0.5))):
        m.pyramid(f"flame{i}", size=(0.4, 0.4, h), at=(x, 0.0, 5.7 + h / 2), role="glow", solo=True)
    # Queue en pique
    m.beam("tail", start=(0, 0.75, 2.5), end=(0.95, 1.6, 1.5), role="skin_dark", width=0.3, taper=0.5, solo=True)
    m.pyramid("tail_tip", size=(0.4, 0.4, 0.5), at=(1.05, 1.7, 1.35), role="glow", rot=(180, 0, 0), solo=True)
    # Runes violettes sur la poitrine, entaille (détails ajoutés)
    y = -0.92
    zigzag(m, "rune", [(0.0, 4.2), (0.45, 3.75), (0.0, 3.3), (-0.45, 3.75), (0.0, 4.2)], y, "glow", width=0.11)
    m.box("rune_eye", size=(0.22, 0.1, 0.22), at=(0, y, 3.75), role="glow", rot=(0, 45, 0))
    zigzag(m, "rune_ray_R", [(0.6, 3.75), (0.95, 3.75)], y, "glow", width=0.09)
    zigzag(m, "rune_ray_L", [(-0.6, 3.75), (-0.95, 3.75)], y, "glow", width=0.09)
    slash_marks(m, "torso", "front", [((-1.05, -0.2), (-0.55, -0.75))], "#D0708A", "#3A1020")
    return m


def void_reaper():
    # Faucheur du vide : longue robe sombre et plastron de métal, épaulières, capuche au masque d'os
    # fendu de deux yeux cyan, grande faux plantée au sol dont la lame brille. L'aura (fumée du vide,
    # éclats cyan) est ajoutée par le jeu
    m = ropilot.model("VoidReaper", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        cloth=dict(color="#3C3858", noise=0.03, shade=0.18, top=0.12, streaks=("#34304E", 0.35, "v")),
        cloth_dark=dict(color="#28243A", noise=0.03, shade=0.16, top=0.12),
        metal=dict(color="#6E7590", noise=0.025, shade=0.16, top=0.16, studs=False),
        bone=dict(color="#DDD8CA", noise=0.025, shade=0.12, top=0.1, studs=False),
        shaft=dict(color="#4A3A34", noise=0.03, shade=0.14, streaks=("#3A2C28", 0.35, "v"), studs=False),
        glow=dict(color="#5AF0FF", glow=True),
    )
    # Robe jusqu'au sol, ourlet, ceinture
    m.box("robe", size=(2.2, 1.8, 2.5), at=(0, 0, 1.25), role="cloth", chamfer=0.15, taper=(0.78, 0.8))
    m.box("hem", size=(2.3, 1.9, 0.3), at=(0, 0, 0.15), role="cloth_dark", chamfer=0.08)
    m.box("belt", size=(1.85, 1.5, 0.35), at=(0, 0, 2.6), role="metal", chamfer=0.08)
    m.box("gem", size=(0.3, 0.1, 0.3), at=(0, -0.78, 2.6), role="glow", rot=(0, 45, 0))
    # Plastron, épaulières, col
    m.box("chest", size=(2.05, 1.55, 1.4), at=(0, 0, 3.45), role="metal", chamfer=0.22, taper=(1.1, 1.0))
    m.box("plate_R", size=(1.0, 1.5, 0.45), at=(1.3, 0, 4.15), role="metal", chamfer=0.12, mirror=True)
    m.box("plate_edge_R", size=(1.05, 1.55, 0.12), at=(1.3, 0, 3.9), role="cloth_dark", mirror=True)
    m.box("collar", size=(1.9, 1.6, 0.4), at=(0, 0.1, 4.25), role="cloth_dark", chamfer=0.1)
    # Bras droit qui tient la faux, bras gauche le long du corps
    m.beam("arm_R", start=(1.35, 0, 3.95), end=(1.65, -0.35, 3.0), role="cloth", width=0.62, depth=0.62)
    m.box("hand_R", size=(0.55, 0.55, 0.55), at=(1.75, -0.4, 2.9), role="bone", chamfer=0.1)
    m.beam("arm_L", start=(-1.35, 0, 3.95), end=(-1.5, -0.15, 2.6), role="cloth", width=0.62, depth=0.62)
    m.box("hand_L", size=(0.5, 0.5, 0.45), at=(-1.52, -0.2, 2.35), role="bone", chamfer=0.1)
    for i, dx in enumerate((-0.15, 0.0, 0.15)):
        m.beam(f"claw{i}_L", start=(-1.52 + dx, -0.3, 2.15), end=(-1.52 + dx * 1.4, -0.45, 1.75), role="bone", width=0.09, taper=0.3, solo=True)
    # Faux : manche planté au sol, bague, lame courbe lumineuse au-dessus de la tête
    m.beam("shaft", start=(1.75, -0.4, 0.0), end=(1.85, -0.45, 6.25), role="shaft", width=0.2, solo=True)
    m.box("ring", size=(0.32, 0.32, 0.18), at=(1.84, -0.45, 5.75), role="metal", solo=True)
    m.box("socket", size=(0.4, 0.4, 0.35), at=(1.85, -0.45, 6.2), role="metal", chamfer=0.05, solo=True)
    for i, ((x0, z0), (x1, z1), w) in enumerate((
        ((1.75, 6.25), (0.95, 6.55), 0.62), ((1.0, 6.55), (0.2, 6.45), 0.5), ((0.25, 6.47), (-0.45, 6.05), 0.36),
    )):
        m.beam(f"blade{i}", start=(x0, -0.45, z0), end=(x1, -0.45, z1), role="glow", width=0.08, depth=w, taper=0.8, solo=True)
    m.box("blade_back", size=(0.9, 0.12, 0.12), at=(1.3, -0.45, 6.5), role="metal", rot=(0, 20, 0), solo=True)
    # Capuche et masque d'os aux yeux fendus
    m.box("hood", size=(1.75, 1.7, 1.75), at=(0, 0.05, 5.05), role="cloth", chamfer=0.25, taper=(0.5, 0.72))
    m.box("brim", size=(1.4, 0.4, 0.26), at=(0, -0.76, 5.5), role="cloth_dark", chamfer=0.06)
    m.box("mask", size=(1.05, 0.14, 1.05), at=(0, -0.8, 4.85), role="bone", chamfer=0.1, faces={"front": "bone"})
    m.box("eye_R", size=(0.28, 0.1, 0.1), at=(0.24, -0.88, 5.02), role="glow", mirror=True)
    m.stamp("mask", "front", at=(0, -0.55), rows=["X.X.X.X", "X.X.X.X"], legend={"X": "#3A3446"})
    m.rect("mask", "front", at=(0, 0.05), size=(0.12, 0.3), color="#3A3446")
    # Liseré cyan sur l'ourlet, entaille (détails ajoutés)
    m.rect("robe", "front", at=(0, -0.85), size=(1.9, 0.08), color="#5ABED0")
    slash_marks(m, "chest", "front", [((-0.7, 0.4), (-0.15, -0.35))], "#B8C0D8", "#22263A")
    return m


def meteor_golem():
    # Golem météore : roc sombre criblé de cratères, cœur en fusion visible au fond d'un cratère de
    # poitrine, gros poings de pierre, tête basse aux yeux orange d'où part une traînée de feu vers
    # l'arrière. Quatre boules de feu tournent autour de lui : elles sont dans un mesh à part
    # (rôle « orbit » -> MeteorGolem_Orbit) que le jeu fait tourner (Config/Dummies.Spinners).
    # Elles sont placées en croix autour de l'axe pour garder la boîte du modèle centrée sur le pied.
    m = ropilot.model("MeteorGolem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        rock=dict(color="#7A6A64", noise=0.035, shade=0.18, top=0.15, mottle=("#6C5E58", 0.25, 5)),
        rock_dark=dict(color="#4A3E3B", noise=0.03, shade=0.16, top=0.14),
        face=dict(color="#827270", noise=0.03, shade=0.1, mottle=("#746562", 0.2, 5), studs=False),
        glow=dict(color="#FF8A2B", glow=True),
        orbit=dict(color="#FFB347", glow=True),
    )
    crater = ["..XXXX..", ".XooooX.", "XoooooHX", "XoooooHX", "XoooooHX", "XoooooHX", ".XHHHHX.", "..XXXX.."]
    craters = {"X": "#2E2624", "o": "#4A3E3A", "H": "#9A8A82"}
    # Jambes, bassin
    m.box("leg_R", size=(1.1, 1.2, 1.3), at=(0.72, 0, 0.65), role="rock_dark", chamfer=0.2, mirror=True)
    m.box("hips", size=(2.3, 1.6, 0.6), at=(0, 0, 1.55), role="rock_dark", chamfer=0.15)
    # Torse et cratère du cœur
    m.box("torso", size=(3.0, 2.1, 2.3), at=(0, 0, 3.0), role="rock", chamfer=0.35, taper=(1.12, 1.0), faces={"front": "face"})
    m.box("rim", size=(1.25, 0.18, 1.25), at=(0, -1.08, 3.1), role="rock_dark", chamfer=0.1)
    m.box("core", size=(0.8, 0.14, 0.8), at=(0, -1.12, 3.1), role="glow", chamfer=0.08)
    m.stamp("torso", "front", at=(0.75, -0.55), rows=crater, legend=craters)
    m.stamp("torso", "front", at=(-0.8, 0.6), rows=crater, legend=craters)
    # Épaules, bras, poings
    m.box("shoulder_R", size=(1.2, 1.5, 1.1), at=(1.95, 0, 3.85), role="rock", chamfer=0.28, mirror=True)
    m.box("arm_R", size=(0.9, 0.95, 1.3), at=(2.1, 0, 2.75), role="rock_dark", chamfer=0.15, mirror=True)
    m.box("fist_R", size=(1.4, 1.45, 1.25), at=(2.15, -0.05, 1.55), role="rock", chamfer=0.3, mirror=True)
    m.box("knuckle_R", size=(0.9, 0.12, 0.2), at=(2.15, -0.79, 1.8), role="glow", mirror=True)
    # Tête basse, yeux, traînée de feu
    m.box("head", size=(1.55, 1.45, 1.2), at=(0, -0.2, 4.6), role="rock", chamfer=0.25, taper=(0.88, 0.9), faces={"front": "face"})
    m.box("brow", size=(1.35, 0.3, 0.22), at=(0, -0.92, 4.9), role="rock_dark", chamfer=0.06)
    m.box("eye_R", size=(0.32, 0.1, 0.16), at=(0.33, -0.95, 4.68), role="glow", mirror=True)
    for i, (x, z0, l) in enumerate(((0.0, 5.15, 1.5), (-0.38, 5.05, 1.1), (0.38, 5.05, 1.1))):
        m.beam(f"trail{i}", start=(x, -0.3, z0), end=(x * 1.3, 0.9 + l * 0.6, z0 + l), role="glow", width=0.42 - 0.08 * (i > 0), taper=0.15, solo=True)
    # Fissures en fusion (détails ajoutés)
    zigzag(m, "crack_a", [(0.62, 3.1), (0.95, 3.4), (0.85, 3.75)], -1.07, "glow", width=0.1)
    zigzag(m, "crack_b", [(-0.62, 3.0), (-0.95, 2.7), (-0.8, 2.35)], -1.07, "glow", width=0.1)
    # Boules de feu en orbite (mesh à part qui tourne) : traînée vers l'arrière de leur course
    radius = 3.15
    for i, (deg, z) in enumerate(((45, 2.5), (135, 4.6), (225, 3.4), (315, 5.4))):
        a = math.radians(deg)
        x, y = radius * math.cos(a), radius * math.sin(a)
        tx, ty = math.sin(a), -math.cos(a)  # vers l'arrière de la course (sens des angles croissants)
        m.box(f"meteor{i}", size=(0.55, 0.55, 0.55), at=(x, y, z), role="orbit", chamfer=0.12, rot=(0, 0, deg), solo=True)
        m.beam(f"meteor_tail{i}", start=(x, y, z), end=(x + tx * 1.4, y + ty * 1.4, z + 0.2), role="orbit", width=0.34, taper=0.15, solo=True)
    return m


def ring_beams(m, name, center, radius, segments, role, width, depth, tilt=0.0, skip=()):
    # Anneau fait de poutres entre points d'un cercle horizontal (incliné de `tilt` degrés autour de x)
    cx, cy, cz = center
    t = math.radians(tilt)
    pts = []
    for i in range(segments + 1):
        a = 2 * math.pi * i / segments
        x, y = radius * math.cos(a), radius * math.sin(a)
        pts.append((cx + x, cy + y * math.cos(t), cz + y * math.sin(t)))
    for i in range(segments):
        if i in skip:
            continue
        m.beam(f"{name}{i}", start=pts[i], end=pts[i + 1], role=role, width=width, depth=depth, solo=True)
    return pts


def nebula_totem():
    # Totem nébuleuse : trois blocs de pierre indigo semés de taches de nébuleuse et d'étoiles,
    # anneaux roses lumineux entre les blocs, yeux et troisième œil roses, couronne et ailes de
    # cristaux. Six cristaux cyan tournent autour (mesh « orbit » -> NebulaTotem_Orbit)
    m = ropilot.model("NebulaTotem", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        stone=dict(color="#4A3F8E", noise=0.03, shade=0.16, top=0.15, mottle=("#5A3F96", 0.3, 4)),
        stone_dark=dict(color="#332A6A", noise=0.03, shade=0.15, top=0.14),
        face=dict(color="#4E4294", noise=0.03, shade=0.1, mottle=("#6A4AA8", 0.35, 4), studs=False),
        crystal=dict(color="#A88CFF", noise=0.02, shade=0.22, top=0.2),
        glow=dict(color="#FF7AD9", glow=True),
        orbit=dict(color="#7AE8FF", glow=True),
    )
    m.box("base", size=(2.6, 2.2, 0.5), at=(0, 0, 0.25), role="stone_dark", chamfer=0.12)
    m.box("block1", size=(2.0, 1.75, 1.3), at=(0, 0, 1.15), role="stone", chamfer=0.18, faces={"front": "face"})
    m.box("ring1", size=(2.08, 1.83, 0.14), at=(0, 0, 1.87), role="glow")
    m.box("block2", size=(2.45, 2.0, 1.6), at=(0, 0, 2.74), role="stone", chamfer=0.22, faces={"front": "face"})
    m.box("ring2", size=(2.0, 1.75, 0.14), at=(0, 0, 3.6), role="glow")
    m.box("block3", size=(1.8, 1.6, 1.0), at=(0, 0, 4.17), role="stone", chamfer=0.18, faces={"front": "face"})
    # Visage : yeux, arcades, bouche, troisième œil
    m.box("eye_R", size=(0.42, 0.1, 0.22), at=(0.5, -1.02, 2.9), role="glow", mirror=True)
    m.box("brow_R", size=(0.6, 0.16, 0.16), at=(0.5, -1.02, 3.17), role="stone_dark", mirror=True)
    m.box("mouth", size=(0.9, 0.1, 0.12), at=(0, -1.02, 2.3), role="stone_dark")
    m.box("third_eye", size=(0.34, 0.1, 0.34), at=(0, -0.82, 4.2), role="glow", rot=(0, 45, 0))
    # Ailes de pierre, cristaux
    m.box("wing_R", size=(1.1, 0.9, 0.7), at=(1.7, 0, 3.0), role="stone_dark", chamfer=0.12, slope=(0.35, 0), mirror=True)
    m.crystal("wing_xtal_R", radius=0.36, height=1.3, at=(2.1, 0, 3.25), role="crystal", rot=(0, 35, 0), mirror=True)
    m.crystal("crown", radius=0.6, height=1.9, at=(0, 0.05, 4.62), role="glow")
    m.crystal("crown_R", radius=0.4, height=1.3, at=(0.55, 0.1, 4.62), role="crystal", rot=(0, 22, 0), mirror=True)
    # Taches de nébuleuse et étoiles (peintes)
    for part, spots in (("block1", ((-0.55, 0.2), (0.6, -0.3))), ("block3", ((-0.6, -0.2), (0.62, 0.25)))):
        for x, y in spots:
            m.rect(part, "front", at=(x, y), size=(0.4, 0.3), color="#8A4FC8")
            m.rect(part, "front", at=(x + 0.1, y - 0.05), size=(0.2, 0.15), color="#E07BD0")
    for x, y in ((-0.85, 0.55), (0.8, 0.6), (-0.2, -0.65), (0.3, 0.5), (0.9, -0.6)):
        m.rect("block2", "front", at=(x, y), size=(0.1, 0.1), color="#FFFFFF")
    slash_marks(m, "block1", "front", [((-0.3, 0.45), (0.25, -0.4))], "#B8A8F0", "#1E1840")
    # Cristaux en orbite (mesh à part qui tourne), en croix pour garder le modèle centré
    for i in range(6):
        a = math.radians(30 + 60 * i)
        x, y = 2.75 * math.cos(a), 2.75 * math.sin(a)
        m.crystal(f"orbit{i}", radius=0.24, height=0.75, at=(x, y, 2.9 + 0.7 * (i % 2)), role="orbit", rot=(15, 0, 60 * i), solo=True)
    return m


def star_warden():
    # Gardien stellaire : statue en longue robe bleu nuit semée de constellations, haut col, visage
    # lisse aux yeux d'étoile, bâton surmonté d'une étoile. Derrière sa tête, une grande étoile à huit
    # branches tourne face à nous (mesh « halo » -> StarWarden_Halo, axe avant)
    m = ropilot.model("StarWarden", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        robe=dict(color="#3A4CA8", noise=0.03, shade=0.18, top=0.12, streaks=("#33449A", 0.3, "v")),
        robe_dark=dict(color="#26326E", noise=0.03, shade=0.16, top=0.12),
        mask=dict(color="#D4DAF2", noise=0.02, shade=0.12, top=0.1, studs=False),
        trim=dict(color="#C9D4FF", noise=0.02, shade=0.14, top=0.12, studs=False),
        glow=dict(color="#FFF2A8", glow=True),
        halo=dict(color="#FFF2A8", glow=True),
    )
    m.box("hem", size=(2.5, 2.0, 0.3), at=(0, 0, 0.15), role="robe_dark", chamfer=0.08)
    m.box("robe", size=(2.4, 1.9, 2.6), at=(0, 0, 1.6), role="robe", chamfer=0.15, taper=(0.78, 0.8))
    m.box("belt", size=(1.95, 1.55, 0.3), at=(0, 0, 2.95), role="trim", chamfer=0.06)
    m.box("chest", size=(2.0, 1.55, 1.2), at=(0, 0, 3.7), role="robe", chamfer=0.2, taper=(1.12, 1.0))
    m.box("cape", size=(2.9, 1.75, 0.42), at=(0, 0.05, 4.35), role="robe_dark", chamfer=0.14)
    m.box("collar", size=(1.55, 1.35, 0.6), at=(0, 0.05, 4.8), role="trim", chamfer=0.1)
    # Bras : le droit tient le bâton, le gauche posé sur la poitrine
    m.beam("arm_R", start=(1.25, 0, 4.15), end=(1.55, -0.35, 3.1), role="robe", width=0.6, depth=0.6, solo=True)
    m.box("hand_R", size=(0.5, 0.5, 0.5), at=(1.6, -0.4, 3.0), role="mask", chamfer=0.1, solo=True)
    m.beam("arm_L", start=(-1.25, 0, 4.15), end=(-0.6, -0.85, 3.6), role="robe", width=0.6, depth=0.6, solo=True)
    m.box("hand_L", size=(0.5, 0.4, 0.5), at=(-0.45, -0.95, 3.6), role="mask", chamfer=0.1, solo=True)
    m.beam("staff", start=(1.6, -0.4, 0.0), end=(1.6, -0.4, 5.6), role="trim", width=0.18, solo=True)
    for i, a in enumerate((0, 90, 45, 135)):
        r = math.radians(a)
        dx, dz = math.cos(r) * (0.45 if a % 90 == 0 else 0.3), math.sin(r) * (0.45 if a % 90 == 0 else 0.3)
        m.beam(f"staff_star{i}", start=(1.6 - dx, -0.4, 5.85 - dz), end=(1.6 + dx, -0.4, 5.85 + dz), role="glow", width=0.1, depth=0.22, taper=1.0, solo=True)
    # Tête : visage lisse, yeux d'étoile, diadème
    m.box("head", size=(1.15, 1.1, 1.2), at=(0, -0.05, 5.55), role="mask", chamfer=0.22, taper=(0.92, 0.92))
    m.box("eye_R", size=(0.24, 0.1, 0.24), at=(0.25, -0.61, 5.6), role="glow", rot=(0, 45, 0), mirror=True)
    m.box("cowl", size=(1.5, 1.15, 1.45), at=(0, 0.12, 5.6), role="robe_dark", chamfer=0.2, taper=(0.7, 0.85))
    m.box("cowl_side_R", size=(0.18, 0.5, 1.2), at=(0.66, -0.4, 5.5), role="robe_dark", chamfer=0.05, mirror=True)
    m.box("diadem", size=(1.0, 0.1, 0.16), at=(0, -0.62, 5.98), role="trim")
    m.box("diadem_gem", size=(0.2, 0.1, 0.2), at=(0, -0.66, 5.98), role="glow", rot=(0, 45, 0))
    # Constellations peintes sur la robe
    stars = [(-0.6, 0.5), (-0.25, 0.15), (0.2, 0.35), (0.55, -0.1), (0.15, -0.5), (-0.4, -0.45)]
    m.line("robe", "front", stars[:4], "#8FA0E8", width=1)
    m.line("robe", "front", [stars[3], stars[4], stars[5]], "#8FA0E8", width=1)
    for x, y in stars:
        m.rect("robe", "front", at=(x, y), size=(0.12, 0.12), color="#FFF6C8")
    slash_marks(m, "chest", "front", [((-0.75, 0.4), (-0.2, -0.35))], "#A8B8F0", "#141C40")
    # Étoile à huit branches derrière la tête (mesh à part, tourne autour de son centre face à nous)
    cx, cy, cz = 0.0, 0.8, 5.5
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        length = 2.15 if i % 2 == 0 else 1.4
        m.beam(f"halo{i}", start=(cx, cy, cz), end=(cx + math.cos(a) * length, cy, cz + math.sin(a) * length), role="halo", width=0.14, depth=0.75 if i % 2 == 0 else 0.5, taper=0.1, solo=True)
    m.prism("halo_core", radius=0.7, height=0.2, at=(cx, cy - 0.05, cz), role="halo", sides=8, rot=(90, 0, 0), solo=True)
    return m


def planet_colossus():
    # Colosse planétaire : géant de roche bleue, tête en planète (océans, continents, nuages) aux
    # yeux lumineux, gros poings. Un anneau incliné avec deux lunes tourne autour de lui (mesh
    # « ring » -> PlanetColossus_Ring)
    m = ropilot.model("PlanetColossus", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        rock=dict(color="#6878B0", noise=0.035, shade=0.18, top=0.15, mottle=("#5C6CA4", 0.25, 5)),
        rock_dark=dict(color="#4A5688", noise=0.03, shade=0.16, top=0.14),
        face=dict(color="#7080B8", noise=0.03, shade=0.1, mottle=("#6474AC", 0.2, 5), studs=False),
        planet=dict(color="#3E86D8", noise=0.03, shade=0.18, top=0.12, mottle=("#4FA0E8", 0.3, 4), studs=False),
        glow=dict(color="#FFC46A", glow=True),
        ring=dict(color="#FFC46A", glow=True),
    )
    m.box("leg_R", size=(1.1, 1.2, 1.35), at=(0.75, 0, 0.675), role="rock_dark", chamfer=0.2, mirror=True)
    m.box("hips", size=(2.3, 1.6, 0.6), at=(0, 0, 1.6), role="rock_dark", chamfer=0.15)
    m.box("torso", size=(2.9, 2.0, 2.2), at=(0, 0, 3.0), role="rock", chamfer=0.32, taper=(1.15, 1.0), faces={"front": "face"})
    m.box("core", size=(0.6, 0.12, 0.6), at=(0, -1.02, 3.2), role="glow", rot=(0, 45, 0))
    m.box("shoulder_R", size=(1.2, 1.45, 1.05), at=(1.95, 0, 3.85), role="rock", chamfer=0.28, mirror=True)
    m.box("arm_R", size=(0.9, 0.95, 1.3), at=(2.1, 0, 2.75), role="rock_dark", chamfer=0.15, mirror=True)
    m.box("fist_R", size=(1.35, 1.4, 1.2), at=(2.15, -0.05, 1.6), role="rock", chamfer=0.3, mirror=True)
    # Tête planète : continents et nuages peints, yeux
    m.box("head", size=(1.85, 1.8, 1.8), at=(0, -0.05, 5.0), role="planet", chamfer=0.55)
    for face, spots in (("front", ((-0.5, 0.5, 0.6, 0.4), (0.55, -0.55, 0.7, 0.35), (-0.6, -0.5, 0.35, 0.3))), ("right", ((0.0, 0.2, 0.7, 0.45),)), ("left", ((0.1, -0.3, 0.6, 0.4),)), ("top", ((0.2, 0.1, 0.8, 0.5),))):
        for x, y, w, h in spots:
            m.rect("head", face, at=(x, y), size=(w, h), color="#6CD46A")
    m.rect("head", "front", at=(0.3, 0.62), size=(0.7, 0.12), color="#F2F6FF")
    m.rect("head", "right", at=(-0.3, -0.5), size=(0.8, 0.12), color="#F2F6FF")
    m.box("eye_R", size=(0.34, 0.1, 0.2), at=(0.38, -0.97, 5.05), role="glow", mirror=True)
    for x, y in ((-0.75, 0.55), (0.8, 0.45), (-0.6, -0.6)):
        m.rect("torso", "front", at=(x, y), size=(0.12, 0.12), color="#FFF2C8")
    slash_marks(m, "torso", "front", [((0.35, 0.6), (0.85, 0.05))], "#A8B4E0", "#202A50")
    # Anneau incliné et deux lunes (mesh à part qui tourne)
    ring_beams(m, "ring", (0, 0, 3.0), 3.25, 24, "ring", width=0.3, depth=0.1, tilt=14, skip=(0, 12))
    for i, a in enumerate((0, 180)):
        r = math.radians(a + 7.5)
        x, y = 3.25 * math.cos(r), 3.25 * math.sin(r)
        t = math.radians(14)
        m.box(f"moon{i}", size=(0.7, 0.7, 0.7), at=(x, y * math.cos(t), 3.0 + y * math.sin(t)), role="ring", chamfer=0.22, solo=True)
    return m


def black_hole_idol():
    # Idole du trou noir : statue d'obsidienne aux runes orange, bras levés qui tiennent au-dessus de
    # sa tête une boule de vide noir ; le disque d'accrétion orange tourne autour (mesh « disc » ->
    # BlackHoleIdol_Disc, sur l'axe du mannequin)
    m = ropilot.model("BlackHoleIdol", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    m.palette(
        obsidian=dict(color="#4A4060", noise=0.03, shade=0.2, top=0.16, mottle=("#40385A", 0.2, 5)),
        obsidian_dark=dict(color="#2E2840", noise=0.03, shade=0.16, top=0.14),
        face=dict(color="#524868", noise=0.025, shade=0.1, studs=False),
        void=dict(color="#05040A", noise=0.005, shade=0.02, studs=False),
        glow=dict(color="#FF9A3C", glow=True),
        disc=dict(color="#FFB25A", glow=True),
    )
    m.box("base", size=(2.4, 2.0, 0.45), at=(0, 0, 0.225), role="obsidian_dark", chamfer=0.1)
    m.box("legs", size=(1.9, 1.5, 1.5), at=(0, 0, 1.2), role="obsidian", chamfer=0.18, taper=(1.15, 1.0))
    m.box("belt", size=(2.1, 1.65, 0.3), at=(0, 0, 2.05), role="obsidian_dark", chamfer=0.06)
    m.box("torso", size=(2.3, 1.7, 1.8), at=(0, 0, 3.1), role="obsidian", chamfer=0.28, taper=(1.15, 1.0), faces={"front": "face"})
    # Bras levés vers la boule
    m.box("shoulder_R", size=(0.95, 1.2, 0.8), at=(1.5, 0, 3.75), role="obsidian_dark", chamfer=0.15, mirror=True)
    m.beam("arm_R", start=(1.55, 0, 3.9), end=(1.25, -0.1, 5.15), role="obsidian", width=0.6, depth=0.6, mirror=True)
    m.box("hand_R", size=(0.6, 0.6, 0.55), at=(1.15, -0.1, 5.35), role="obsidian_dark", chamfer=0.12, mirror=True)
    # Tête sous la boule
    m.box("head", size=(1.3, 1.2, 1.05), at=(0, -0.1, 4.55), role="obsidian", chamfer=0.2, taper=(0.9, 0.92), faces={"front": "face"})
    m.box("eye_R", size=(0.3, 0.1, 0.14), at=(0.28, -0.72, 4.6), role="glow", mirror=True)
    m.box("crest", size=(0.3, 1.0, 0.35), at=(0, -0.1, 5.2), role="obsidian_dark", chamfer=0.06)
    # Trou noir : boule de vide et liseré lumineux
    m.box("hole", size=(1.15, 1.15, 1.15), at=(0, 0, 5.95), role="void", chamfer=0.38)
    m.box("hole_rim", size=(1.2, 1.2, 0.08), at=(0, 0, 5.95), role="glow", chamfer=0.38)
    # Runes orange sur le torse
    zigzag(m, "rune", [(-0.45, 3.55), (0.0, 3.85), (0.45, 3.55), (0.0, 3.25), (-0.45, 3.55)], -0.87, "glow", width=0.1)
    zigzag(m, "rune_v", [(0.0, 3.1), (0.0, 2.55)], -0.87, "glow", width=0.1)
    slash_marks(m, "torso", "front", [((0.45, 0.55), (0.95, 0.0))], "#8A7AA8", "#141020")
    # Disque d'accrétion en arcs de longueurs inégales (pour voir qu'il tourne)
    ring_beams(m, "disc", (0, 0, 5.95), 1.15, 14, "disc", width=0.55, depth=0.12, tilt=-12, skip=(3, 4, 10))
    ring_beams(m, "disc_out", (0, 0, 5.95), 1.75, 18, "disc", width=0.35, depth=0.1, tilt=-12, skip=(1, 2, 6, 10, 11, 15))
    return m


def infinity_titan():
    # Titan de l'infini : géant de nacre, épaules et couronne de cristaux aux couleurs de l'arc-en-ciel,
    # gemme rose lumineuse au cœur, yeux roses. Dans son dos, un grand signe infini lumineux tourne face
    # à nous (« halo » -> InfinityTitan_Halo) ; trois anneaux de cristaux (rouge, jaune, bleu) tournent
    # autour de lui à des hauteurs et des vitesses différentes (« orbita/b/c » -> InfinityTitan_Orbita…).
    # Tout est placé symétriquement autour de l'axe pour garder la boîte du modèle centrée sur le pied
    m = ropilot.model("InfinityTitan", px=8, studs=(0.5, 1.0, "stud"), reset=True)  # noqa: F821
    xtal = dict(noise=0.02, shade=0.22, top=0.2)
    m.palette(
        pearl=dict(color="#EEEAF8", noise=0.025, shade=0.16, top=0.12, mottle=("#E4DEF4", 0.25, 5)),
        pearl_dark=dict(color="#C9C0E6", noise=0.025, shade=0.15, top=0.12),
        face=dict(color="#F4F0FC", noise=0.02, shade=0.08, studs=False),
        trim=dict(color="#A890E8", noise=0.02, shade=0.14, top=0.12, studs=False),
        cr_red=dict(color="#FF6A7A", **xtal),
        cr_orange=dict(color="#FFA54A", **xtal),
        cr_yellow=dict(color="#FFE45A", **xtal),
        cr_green=dict(color="#6AE87A", **xtal),
        cr_blue=dict(color="#5AA8FF", **xtal),
        cr_violet=dict(color="#B07AFF", **xtal),
        glow=dict(color="#FF5AC8", glow=True),
        halo=dict(color="#7AF0FF", glow=True),
        orbita=dict(color="#FF6A7A", glow=True),
        orbitb=dict(color="#FFE45A", glow=True),
        orbitc=dict(color="#5AA8FF", glow=True),
    )
    # Jambes, ceinture
    m.box("boot_R", size=(1.0, 1.25, 0.55), at=(0.68, -0.08, 0.275), role="pearl_dark", chamfer=0.12, mirror=True)
    m.box("leg_R", size=(0.85, 0.95, 1.45), at=(0.66, 0, 1.25), role="pearl", chamfer=0.15, mirror=True)
    m.box("belt", size=(2.2, 1.55, 0.4), at=(0, 0, 2.15), role="trim", chamfer=0.08)
    m.box("buckle", size=(0.4, 0.1, 0.3), at=(0, -0.8, 2.15), role="glow", rot=(0, 45, 0))
    # Torse en V, gemme du cœur
    m.box("torso", size=(2.9, 1.8, 2.0), at=(0, 0, 3.35), role="pearl", chamfer=0.28, taper=(1.25, 1.0), faces={"front": "face"})
    m.box("gem_rim", size=(0.95, 0.12, 0.95), at=(0, -0.92, 3.45), role="trim", rot=(0, 45, 0))
    m.box("gem", size=(0.65, 0.16, 0.65), at=(0, -0.95, 3.45), role="glow", rot=(0, 45, 0))
    for i, (x, z) in enumerate(((-0.75, 3.95), (0.75, 3.95))):
        m.box(f"plate{i}", size=(0.75, 0.1, 0.18), at=(x, -0.92, z), role="trim", solo=True)
    # Épaules de cristaux, bras, poings
    m.box("shoulder_R", size=(1.1, 1.35, 0.85), at=(1.95, 0, 4.15), role="pearl_dark", chamfer=0.22, mirror=True)
    m.crystal("sh_a_R", radius=0.36, height=1.2, at=(2.05, 0.0, 4.5), role="cr_red", rot=(0, 25, 0), mirror=True)
    m.crystal("sh_b_R", radius=0.28, height=0.9, at=(1.75, -0.3, 4.5), role="cr_yellow", rot=(-15, 10, 0), mirror=True)
    m.crystal("sh_c_R", radius=0.26, height=0.85, at=(2.15, 0.35, 4.5), role="cr_blue", rot=(15, 30, 0), mirror=True)
    m.box("arm_R", size=(0.8, 0.9, 1.4), at=(2.05, 0, 3.0), role="pearl", chamfer=0.14, mirror=True)
    m.box("fist_R", size=(1.05, 1.1, 0.9), at=(2.08, -0.05, 1.95), role="pearl_dark", chamfer=0.2, mirror=True)
    m.box("knuckle_R", size=(0.7, 0.1, 0.18), at=(2.08, -0.62, 2.12), role="glow", mirror=True)
    # Tête, yeux, couronne de cristaux en arc-en-ciel
    m.box("neck", size=(0.8, 0.8, 0.35), at=(0, 0, 4.5), role="pearl_dark", chamfer=0.08)
    m.box("head", size=(1.3, 1.25, 1.25), at=(0, -0.05, 5.25), role="pearl", chamfer=0.25, taper=(0.92, 0.92), faces={"front": "face"})
    m.box("eye_R", size=(0.3, 0.1, 0.14), at=(0.28, -0.69, 5.3), role="glow", mirror=True)
    m.box("brow", size=(1.1, 0.16, 0.14), at=(0, -0.68, 5.5), role="trim")
    crown = (("cr_red", -0.6, 0.75, -28), ("cr_orange", -0.36, 0.95, -15), ("cr_yellow", -0.12, 1.1, -5),
             ("cr_green", 0.12, 1.1, 5), ("cr_blue", 0.36, 0.95, 15), ("cr_violet", 0.6, 0.75, 28))
    for i, (role, x, h, tilt) in enumerate(crown):
        m.crystal(f"crown{i}", radius=0.2, height=h, at=(x, 0.1, 5.75), role=role, rot=(0, tilt, 0), solo=True)
    slash_marks(m, "torso", "front", [((-1.1, -0.1), (-0.6, -0.7))], "#FFFFFF", "#8A7AB8")
    # Signe infini dans le dos, à hauteur d'épaules, ses boucles dépassent comme des ailes (tourne face
    # à nous sur son centre)
    a, cy, cz, n = 2.9, 1.05, 4.4, 40
    pts = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        d = 1 + math.sin(t) ** 2
        pts.append((a * math.cos(t) / d, cy, cz + a * math.sin(t) * math.cos(t) / d))
    for i in range(n):
        m.beam(f"halo{i}", start=pts[i], end=pts[i + 1], role="halo", width=0.18, depth=0.42, solo=True)
    # Trois anneaux de cristaux en orbite, quatre cristaux chacun, en croix
    for ring, (role, radius, z, offset) in enumerate((("orbita", 3.0, 1.9, 0), ("orbitb", 3.35, 3.3, 45), ("orbitc", 3.0, 4.7, 0))):
        for k in range(4):
            ang = math.radians(offset + 90 * k)
            x, y = radius * math.cos(ang), radius * math.sin(ang)
            m.crystal(f"{role}{k}", radius=0.24, height=0.8, at=(x, y, z - 0.4), role=role, rot=(20, 0, 90 * k + offset), solo=True)
    return m


BUILDERS = {
    "StrawBale": straw_bale,
    "WoodenDummy": wooden_dummy,
    "BambooPost": bamboo_post,
    "StoneGolem": stone_golem,
    "DojoArmor": dojo_armor,
    "CrystalTotem": crystal_totem,
    "BronzeAutomaton": bronze_automaton,
    "MagmaGolem": magma_golem,
    "AncientColossus": ancient_colossus,
    "JadeGuardian": jade_guardian,
    "LivingSarcophagus": living_sarcophagus,
    "SunIdol": sun_idol,
    "CloudSentinel": cloud_sentinel,
    "StormGriffin": storm_griffin,
    "ThunderGolem": thunder_golem,
    "SkyTitan": sky_titan,
    "ShadowWraith": shadow_wraith,
    "Gargoyle": gargoyle,
    "AbyssDemon": abyss_demon,
    "VoidReaper": void_reaper,
    "MeteorGolem": meteor_golem,
    "NebulaTotem": nebula_totem,
    "StarWarden": star_warden,
    "PlanetColossus": planet_colossus,
    "BlackHoleIdol": black_hole_idol,
    "InfinityTitan": infinity_titan,
}
