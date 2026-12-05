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


BUILDERS = {"StrawBale": straw_bale}
