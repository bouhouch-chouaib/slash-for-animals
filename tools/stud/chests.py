# Les coffres à ouvrir (doc 02 §12, §14) : le coffre gratuit et les quatre coffres de Kitsu. Même famille que le coffre
# du test (doc 03 §1) : caisse creuse, couvercle bombé à part, gemme lumineuse, lueur au fond.
# Dans le Blender de Ropilot, après animal_kit.py, dans le MÊME espace de noms : BUILDERS_CHEST["Free"]() puis
# finish("ChestFree"). Unités : studs du jeu, façade côté -Y, pied à z = 0.
# Pièces : Body, Lid (tourne autour de HINGE), BodyGlowA (la lueur), LidGlowA (la gemme).

import math

HINGE = (0.0, 1.85, 2.45)

LOOKS = {
    # caisse, caisse foncée, ferrures, ferrures foncées, ferrures claires, doublure, gemme, lueur
    "Free": ("#B9713C", "#8A4E28", "#FFC21A", "#E08A00", "#FFE27A", "#C8243C", "#FF2E9A", "#FFE36B"),
    "Wood": ("#C98B4E", "#96602F", "#7E8798", "#565E70", "#AEB7C6", "#5C7A3A", "#5BEA2E", "#D9FF7A"),
    "Silver": ("#3F6FC4", "#2C4F96", "#DDE4EF", "#9AA6BC", "#FFFFFF", "#23407E", "#43C8FF", "#BFF0FF"),
    "Gold": ("#B3242F", "#7E1522", "#FFC21A", "#E08A00", "#FFE98A", "#6A0F1C", "#FF8A2B", "#FFE36B"),
    "Dragon": ("#4B2A86", "#331A60", "#2B2E44", "#1B1D30", "#6A4BC0", "#2A0F4A", "#FF5A2B", "#FF9A3C"),
}


def chest(look):
    base, dark, metal, metal_dark, metal_light, lining, gem, glow = LOOKS[look]
    R = lambda c, **k: dict(color=c, noise=0.02, shade=0.14, top=0.1, **k)  # noqa: E731
    m = ropilot.model("Chest" + look, px=8, studs=(0.5, 1.0, "stud"), symmetric=False, reset=True)  # noqa: F821
    m.palette(box=R(base), boxDark=R(dark), metal=R(metal), metalDark=R(metal_dark), light=R(metal_light, studs=False), lining=R(lining, studs=False),
              ink=R("#1A1420", studs=False), gem=dict(color=gem, glow=True), glow=dict(color=glow, glow=True), bone=R("#FFE9C4", studs=False))
    W, D, H = 5.2, 3.8, 2.4  # caisse
    # Caisse creuse : fond, quatre parois, doublure
    m.box("Body__floor", size=(W - 0.3, D - 0.3, 0.4), at=(0, 0, 0.55), role="boxDark", chamfer=0.08)
    for side, y in (("F", -1), ("B", 1)):
        m.box(f"Body__wall{side}", size=(W - 0.2, 0.4, H - 0.4), at=(0, y * (D / 2 - 0.25), 0.4 + (H - 0.4) / 2), role="box", chamfer=0.06)
        m.box(f"Body__lining{side}", size=(W - 0.9, 0.1, H - 0.8), at=(0, y * (D / 2 - 0.5), 1.45), role="lining")
        m.box(f"Body__sill{side}", size=(W + 0.1, 0.55, 0.45), at=(0, y * (D / 2 - 0.18), 0.5), role="metal", chamfer=0.1)
        m.box(f"Body__rim{side}", size=(W + 0.1, 0.6, 0.4), at=(0, y * (D / 2 - 0.2), H - 0.1), role="metal", chamfer=0.1)
    for side, x in (("L", 1), ("R", -1)):
        m.box(f"Body__wall{side}", size=(0.4, D - 0.4, H - 0.4), at=(x * (W / 2 - 0.25), 0, 0.4 + (H - 0.4) / 2), role="box", chamfer=0.06)
        m.box(f"Body__lining{side}", size=(0.1, D - 0.9, H - 0.8), at=(x * (W / 2 - 0.5), 0, 1.45), role="lining")
        m.box(f"Body__sill{side}", size=(0.55, D + 0.1, 0.45), at=(x * (W / 2 - 0.18), 0, 0.5), role="metal", chamfer=0.1)
        m.box(f"Body__rim{side}", size=(0.6, D + 0.1, 0.4), at=(x * (W / 2 - 0.2), 0, H - 0.1), role="metal", chamfer=0.1)
        # Poignée de côté
        m.box(f"Body__plate{side}", size=(0.2, 1.1, 0.8), at=(x * (W / 2 + 0.02), 0, 1.5), role="metalDark", chamfer=0.06)
        m.box(f"Body__grip{side}", size=(0.3, 1.3, 0.3), at=(x * (W / 2 + 0.22), 0, 1.35), role="light", chamfer=0.1)
        for end, y in (("F", -1), ("B", 1)):
            m.box(f"Body__post{side}{end}", size=(0.75, 0.75, H - 0.2), at=(x * (W / 2 - 0.2), y * (D / 2 - 0.2), 0.3 + (H - 0.2) / 2), role="metal", chamfer=0.14)
            m.box(f"Body__foot{side}{end}", size=(1.05, 1.05, 0.5), at=(x * (W / 2 - 0.15), y * (D / 2 - 0.15), 0.25), role="metalDark", chamfer=0.14, taper=0.86)
            m.box(f"Body__rivet{side}{end}", size=(0.32, 0.16, 0.32), at=(x * (W / 2 - 0.2), y * (D / 2 + 0.2), 1.45), role="light", chamfer=0.07, rot=(0, 45, 0))
        for end, y in (("F", -1), ("B", 1)):
            m.box(f"Body__strap{side}{end}", size=(0.6, 0.3, H - 0.6), at=(x * 1.3, y * (D / 2 - 0.02), 1.4), role="metal", chamfer=0.07)
            for k, z in enumerate((1.0, 1.85)):
                m.box(f"Body__nail{side}{end}{k}", size=(0.26, 0.16, 0.26), at=(x * 1.3, y * (D / 2 + 0.15), z), role="light", chamfer=0.06)
    m.box("BodyGlowA__pool", size=(W - 1.0, D - 1.0, 0.3), at=(0, 0, 1.55), role="glow")

    # Couvercle bombé, creux : cinq pans, deux joues, trois cerclages
    z0, half = H + 0.12, D / 2
    arc = [(-half, 0.0), (-half + 0.18, 0.75), (-half * 0.5, 1.5), (half * 0.5, 1.5), (half - 0.18, 0.75), (half, 0.0)]
    for k in range(5):
        (ya, za), (yb, zb) = arc[k], arc[k + 1]
        a, b = (0, ya, z0 + za), (0, yb, z0 + zb)
        over = 0.06
        sa = (0, ya - (yb - ya) * over, z0 + za - (zb - za) * over)
        sb = (0, yb + (yb - ya) * over, z0 + zb + (zb - za) * over)
        # Largeur dans le sens de X : la poutre va d'avant en arrière
        m.beam(f"Lid__pan{k}", start=sa, end=sb, role="box" if k % 2 == 0 else "boxDark", width=W - 0.3, depth=0.36, chamfer=0.05)
        for j, x in enumerate((-(W / 2 - 0.2), -1.3, 1.3, W / 2 - 0.2)):
            edge = j in (0, 3)
            m.beam(f"Lid__hoop{k}{j}", start=(x, sa[1], sa[2] + 0.06), end=(x, sb[1], sb[2] + 0.06), role="metal", width=0.78 if edge else 0.6, depth=0.62 if edge else 0.54, chamfer=0.12)
    for side, x in (("L", 1), ("R", -1)):
        cx = x * (W / 2 - 0.35)
        for k, (d, z, h) in enumerate(((D - 0.3, 0.36, 0.72), (D - 0.9, 0.95, 0.6), (D * 0.5, 1.3, 0.4))):
            m.box(f"Lid__cheek{side}{k}", size=(0.3, d, h), at=(cx, 0, z0 + z), role="boxDark" if k % 2 else "box")
        for end, y in (("F", -1), ("B", 1)):
            m.box(f"Lid__knob{side}{end}", size=(0.4, 0.4, 0.4), at=(x * (W / 2 - 0.2), y * half * 0.5, z0 + 1.85), role="light", chamfer=0.13)
    m.box("Lid__lipF", size=(W + 0.1, 0.55, 0.34), at=(0, -half + 0.12, z0 + 0.1), role="metal", chamfer=0.09)
    m.box("Lid__lipB", size=(W + 0.1, 0.55, 0.34), at=(0, half - 0.12, z0 + 0.1), role="metal", chamfer=0.09)
    # Serrure et gemme
    m.box("Lid__lock", size=(1.35, 0.5, 1.5), at=(0, -half - 0.2, z0 - 0.25), role="metalDark", chamfer=0.18)
    m.box("Lid__face", size=(0.95, 0.3, 1.0), at=(0, -half - 0.45, z0 - 0.38), role="light", chamfer=0.12)
    m.box("Lid__hole", size=(0.26, 0.12, 0.3), at=(0, -half - 0.62, z0 - 0.25), role="ink")
    m.box("Lid__slot", size=(0.14, 0.12, 0.42), at=(0, -half - 0.62, z0 - 0.5), role="ink")
    m.box("Lid__gemRim", size=(0.85, 0.4, 0.85), at=(0, -half - 0.22, z0 + 0.62), role="light", chamfer=0.1, rot=(0, 45, 0))
    m.box("LidGlowA__gem", size=(0.56, 0.34, 0.56), at=(0, -half - 0.4, z0 + 0.62), role="gem", rot=(0, 45, 0))

    if look == "Gold":
        # Couronne sur le couvercle
        for k in range(5):
            x = -0.9 + k * 0.45
            m.pyramid(f"Lid__crown{k}", size=(0.42, 0.42, 0.85 if k % 2 == 0 else 0.6), at=(x, 0, z0 + 2.1 + (0.12 if k % 2 == 0 else 0)), role="light")
        m.box("Lid__crownBase", size=(2.4, 0.6, 0.4), at=(0, 0, z0 + 1.82), role="metal", chamfer=0.1)
    if look == "Dragon":
        # Cornes, crocs, crête et braises : c'est le dernier coffre
        for side, x in (("L", 1), ("R", -1)):
            m.beam(f"Lid__hornA{side}", start=(x * 1.7, -0.4, z0 + 1.5), end=(x * 2.7, -0.2, z0 + 2.5), role="bone", width=0.66, depth=0.66, chamfer=0.14, taper=0.78)
            m.beam(f"Lid__hornB{side}", start=(x * 2.6, -0.2, z0 + 2.38), end=(x * 2.75, -0.5, z0 + 3.6), role="bone", width=0.52, depth=0.52, chamfer=0.1, taper=0.25)
            for k, dx in enumerate((0.95, 1.75, 2.35)):
                tip = (x * dx, -half - 0.2, z0 - (0.62 if k else 0.85))
                m.beam(f"Lid__tooth{side}{k}", start=(x * dx, -half - 0.12, z0 + 0.02), end=tip, role="bone", width=0.36, depth=0.3, taper=0.2)
            m.box(f"LidGlowA__eye{side}", size=(0.7, 0.3, 0.3), at=(x * 0.95, -half + 0.02, z0 + 1.02), role="gem", rot=(-24, x * -18, 0))
        for k in range(4):
            m.pyramid(f"Lid__crest{k}", size=(0.4, 0.75, 0.95 - k * 0.1), at=(0, -0.9 + k * 0.75, z0 + 2.05), role="light", apex=(0, 0.25))
    return m


BUILDERS_CHEST = {look: (lambda look=look: chest(look)) for look in LOOKS}


def open_lid(name, degrees):
    # Pour les images : ouvre (ou referme) le couvercle d'un coffre déjà passé par finish()
    from mathutils import Matrix, Vector

    col = bpy.data.collections[name]  # noqa: F821
    h = Vector(HINGE)
    turn = Matrix.Translation(h) @ Matrix.Rotation(math.radians(-degrees), 4, "X") @ Matrix.Translation(-h)
    for o in col.all_objects:
        if "_Lid" in o.name:
            o.matrix_world = turn @ o.matrix_world
