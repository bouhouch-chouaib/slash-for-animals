# Kitsu, le gardien des quêtes du jour (doc 02 §14) : un renard rônin à chapeau de paille, son panneau d'affichage et
# ses coffres (voir chests.py). Création à nous : ni nom, ni tenue, ni motif d'une œuvre existante (doc 03 §4 bis).
# Dans le Blender de Ropilot, après animal_kit.py, dans le MÊME espace de noms :
#   ns = {"ropilot": ropilot, "bpy": bpy}
#   for f in ("animal_kit.py", "quest_giver.py"): exec(open(rf"<dépôt>/tools/stud/{f}", encoding="utf-8").read(), ns)
#   m = ns["kitsu"](); m.build(); print(ns["finish"]("Kitsu"))
# Unités du kit : il fait 22 de haut ici, Config/World.Hub.Quests.Height en jeu. Il regarde -Y, sa gauche est +X.
# Pièces rigides animées chez le client (NpcController) : Body, Head, ArmL, ArmR, LegL, LegR, TailA, TailB, EarL, EarR.

import math

KITSU = dict(
    fur=fur("#FF8A33"), furDark=fur("#DE6418"), cream=fur("#FFF3DF"), creamFlat=flat("#FFF8EC"),  # noqa: F821
    sock=fur("#4A2A2A"), haori=fur("#2F3F8F"), haoriDark=fur("#232F6E"), haoriLight=fur("#4A5EC0"),  # noqa: F821
    hakama=fur("#3B3F58"), hakamaDark=fur("#2B2E44"), trim=flat("#FFC21A"), sash=flat("#FF4B35"), sashDark=flat("#C22A1E"),  # noqa: F821
    straw=fur("#F2CE7E"), strawDark=fur("#D3A650"), strawLight=flat("#FFE6A8"), wood=fur("#8A5A34"), paper=flat("#FFF3D6"),  # noqa: F821
    iris=flat("#FFC93A"), lid=flat("#B84A12"), nose=flat("#2A1A22"), blush=flat("#FF6E4A"), steel=flat("#D8DEE9"), sheath=flat("#B3202A"),  # noqa: F821
)


def kitsu():
    m = new("Kitsu", **KITSU)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"Leg{side}__"
        # Sandale de bois à deux dents, patte sombre, hakama large resserré au mollet
        for k, y in enumerate((-1.1, 0.9)):
            m.box(leg + f"tooth{k}", size=(2.2, 0.6, 0.9), at=(s * 2.2, y, 0.45), role="wood", chamfer=0.1)
        m.box(leg + "board", size=(2.5, 4.0, 0.5), at=(s * 2.2, -0.3, 1.1), role="strawDark", chamfer=0.15)
        m.box(leg + "foot", size=(2.0, 3.0, 1.1), at=(s * 2.2, -0.5, 1.9), role="sock", chamfer=0.35)
        m.box(leg + "strap", size=(2.15, 0.55, 0.5), at=(s * 2.2, -0.9, 2.35), role="sash", chamfer=0.1)
        m.box(leg + "shin", size=(1.7, 1.8, 1.4), at=(s * 2.2, 0.2, 2.9), role="sock", chamfer=0.3)
        m.box(leg + "cuff", size=(2.5, 2.7, 0.7), at=(s * 2.15, 0.2, 3.7), role="sash", chamfer=0.2)
        m.box(leg + "hakama", size=(3.6, 4.0, 3.2), at=(s * 2.05, 0.2, 5.4), role="hakama", chamfer=0.6)
        for k, x in enumerate((-1.0, 0.1, 1.2)):
            m.box(leg + f"pleat{k}", size=(0.4, 0.3, 2.6), at=(s * (2.05 + x), -1.85, 5.3), role="hakamaDark", chamfer=0.08)

    # Tronc : bassin, grosse corde nouée, poitrail crème dans l'ouverture du haori
    m.box("Body__hips", size=(7.0, 4.6, 1.8), at=(0, 0.1, 7.2), role="hakama", chamfer=0.5)
    m.box("Body__sash", size=(7.1, 4.9, 1.2), at=(0, 0.1, 8.3), role="sash", chamfer=0.35)
    m.box("Body__sashLine", size=(7.2, 5.0, 0.3), at=(0, 0.1, 8.3), role="creamFlat", chamfer=0.06)
    m.box("Body__knot", size=(1.9, 1.1, 1.7), at=(-0.9, -2.6, 8.3), role="sash", chamfer=0.4)
    m.box("Body__tie0", size=(0.8, 0.45, 2.5), at=(-1.5, -2.6, 6.6), role="sash", chamfer=0.12, rot=(0, 10, 0))
    m.box("Body__tie1", size=(0.8, 0.45, 1.9), at=(-0.4, -2.65, 6.8), role="sashDark", chamfer=0.12, rot=(0, -8, 0))
    m.box("Body__chest", size=(6.2, 4.2, 4.0), at=(0, 0.1, 10.6), role="cream", chamfer=0.8)
    for k, (x, z, w) in enumerate(((0, 11.9, 2.6), (-0.9, 11.0, 1.6), (0.9, 11.0, 1.6), (0, 10.2, 1.8))):
        m.box(f"Body__tuft{k}", size=(w, 0.9, 1.5), at=(x, -2.3 - 0.12 * (k % 2), z), role="cream", chamfer=0.4, rot=(12, 0, 0))
    # Haori : deux pans ouverts, dos, col doré
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__front{side}", size=(2.5, 4.9, 4.8), at=(s * 2.75, 0.15, 10.5), role="haori", chamfer=0.6)
        m.box(f"Body__skirt{side}", size=(2.7, 5.4, 2.6), at=(s * 2.9, 0.4, 6.9), role="haoriDark", chamfer=0.45, rot=(0, s * -6, 0))
        m.box(f"Body__hem{side}", size=(2.8, 5.5, 0.5), at=(s * 3.03, 0.4, 5.75), role="trim", chamfer=0.1, rot=(0, s * -6, 0))
        m.beam(f"Body__lapel{side}", start=(s * 2.2, -2.55, 12.8), end=(s * 1.75, -2.65, 8.9), role="trim", width=0.75, depth=0.5, chamfer=0.12)
        m.box(f"Body__cord{side}", size=(0.9, 0.6, 0.9), at=(s * 1.7, -2.95, 10.2), role="creamFlat", chamfer=0.25, rot=(0, 45, 0))
    m.beam("Body__cord", start=(-1.6, -2.95, 10.2), end=(1.6, -2.95, 10.2), role="creamFlat", width=0.35, depth=0.35, chamfer=0.08)
    m.box("Body__back", size=(6.6, 1.2, 6.8), at=(0, 2.4, 9.2), role="haori", chamfer=0.4)
    m.box("Body__collar", size=(5.4, 3.8, 0.9), at=(0, 0.6, 12.9), role="trim", chamfer=0.3)
    # Au dos : le grand rouleau des quêtes, en travers, porté par une corde
    m.beam("Body__scroll", start=(-3.6, 3.9, 7.4), end=(5.6, 3.9, 13.6), role="paper", width=1.9, depth=1.9, chamfer=0.5)
    for k, t in enumerate((-0.02, 0.97)):
        a = (-3.6 + 9.2 * t, 3.9, 7.4 + 6.2 * t)
        b = (-3.6 + 9.2 * (t + 0.06), 3.9, 7.4 + 6.2 * (t + 0.06))
        m.beam(f"Body__scrollCap{k}", start=a, end=b, role="sash", width=2.2, depth=2.2, chamfer=0.4)
    m.beam("Body__scrollKnob0", start=(-4.5, 3.9, 6.8), end=(-3.6, 3.9, 7.4), role="trim", width=0.9, depth=0.9, chamfer=0.2)
    m.beam("Body__scrollKnob1", start=(5.8, 3.9, 13.75), end=(6.7, 3.9, 14.35), role="trim", width=0.9, depth=0.9, chamfer=0.2)
    m.beam("Body__scrollBand", start=(0.5, 3.9, 10.16), end=(1.5, 3.9, 10.84), role="sash", width=2.05, depth=2.05, chamfer=0.4)
    m.beam("Body__strap", start=(-2.6, -2.75, 12.9), end=(2.7, -2.8, 8.8), role="strawDark", width=0.5, depth=0.35, chamfer=0.08)
    # À la hanche gauche : le katana dans son fourreau, garde dorée vers l'avant
    m.beam("Body__sheath", start=(3.9, -1.6, 8.5), end=(5.6, 6.4, 6.0), role="sheath", width=0.8, depth=1.1, chamfer=0.22)
    m.beam("Body__sheathTip", start=(5.55, 6.2, 6.07), end=(5.75, 7.1, 5.78), role="trim", width=0.9, depth=1.2, chamfer=0.2)
    m.beam("Body__guard", start=(3.87, -1.85, 8.58), end=(3.8, -1.5, 8.5), role="trim", width=1.5, depth=1.9, chamfer=0.25)
    m.beam("Body__hilt", start=(3.4, -4.3, 9.35), end=(3.87, -1.85, 8.58), role="hakamaDark", width=0.7, depth=0.9, chamfer=0.18)
    for k in range(3):
        t = 0.2 + k * 0.28
        m.box(f"Body__wrap{k}", size=(0.78, 0.5, 0.5), at=(3.4 + 0.47 * t, -4.3 + 2.45 * t, 9.35 - 0.77 * t), role="creamFlat", chamfer=0.1, rot=(45, 0, 0))
    m.box("Body__pommel", size=(0.85, 0.45, 1.05), at=(3.36, -4.45, 9.4), role="trim", chamfer=0.15)

    # Tête : crâne, joues de fourrure, museau fin, sourire en coin, œil balafré
    m.box("Head__skull", size=(7.0, 5.6, 5.2), at=(0, 0.2, 15.7), role="fur", chamfer=1.1)
    m.box("Head__mask", size=(6.2, 1.4, 2.4), at=(0, -2.35, 14.3), role="cream", chamfer=0.6)
    m.box("Head__muzzle", size=(3.2, 3.0, 1.8), at=(0, -3.9, 14.4), role="cream", chamfer=0.55, axis="y", taper=(0.72, 0.8))
    m.box("Head__bridge", size=(2.0, 2.9, 0.9), at=(0, -3.7, 15.45), role="fur", chamfer=0.35, axis="y", taper=(0.75, 0.7))
    m.box("Head__nose", size=(1.2, 0.8, 0.85), at=(0, -5.5, 15.1), role="nose", chamfer=0.25)
    m.box("Head__smile", size=(1.9, 0.3, 0.28), at=(0.35, -5.42, 14.0), role="nose", chamfer=0.08, rot=(0, -10, 0))
    m.beam("Head__smirk", start=(1.1, -5.35, 14.12), end=(1.48, -4.6, 14.6), role="nose", width=0.28, depth=0.28)
    m.box("Head__fang", size=(0.38, 0.3, 0.55), at=(0.95, -5.45, 13.8), role="white", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        # Yeux en amande, mi-clos sous un sourcil sombre : sûr de lui
        m.box(f"Head__socket{side}", size=(2.0, 0.4, 1.7), at=(s * 2.0, -2.75, 16.1), role="creamFlat", chamfer=0.35)
        m.box(f"Head__iris{side}", size=(1.25, 0.35, 1.45), at=(s * 1.85, -2.95, 16.0), role="iris", chamfer=0.22)
        m.box(f"Head__pupil{side}", size=(0.55, 0.3, 1.25), at=(s * 1.75, -3.1, 15.98), role="ink", chamfer=0.12)
        m.box(f"Head__shine{side}", size=(0.36, 0.2, 0.4), at=(s * 1.75 - 0.3, -3.24, 16.4), role="white")
        m.beam(f"Head__lid{side}", start=(s * 0.85, -2.95, 16.75), end=(s * 3.2, -2.85, 17.25), role="lid", width=0.75, depth=0.7, chamfer=0.18)
        m.box(f"Head__blush{side}", size=(1.1, 0.35, 0.6), at=(s * 2.65, -3.0, 14.75), role="blush", chamfer=0.15)
        for k, (a, b, w) in enumerate((((2.9, -0.9, 14.9), (4.9, 0.4, 15.6), 1.6), ((2.8, -0.8, 14.0), (4.7, 0.6, 14.0), 1.5), ((2.4, -0.7, 13.3), (3.9, 0.6, 12.6), 1.3))):
            m.beam(f"Head__cheek{side}{k}", start=(s * a[0], a[1], a[2]), end=(s * b[0], b[1], b[2]), role="cream" if k else "fur", width=0.9, depth=w, chamfer=0.25, taper=0.4)
    m.beam("Head__scar", start=(-2.7, -3.12, 17.2), end=(-2.45, -3.12, 14.9), role="blush", width=0.28, depth=0.25)
    # Chapeau de paille en cône, incliné vers l'avant, corde rouge et médaille
    for k, (z, h, a, b, role) in enumerate(((17.9, 0.5, 6.4, 6.4, "strawDark"), (18.35, 0.95, 6.2, 4.6, "straw"), (19.25, 0.95, 4.7, 3.0, "straw"), (20.15, 0.9, 3.1, 1.5, "straw"), (21.0, 0.55, 1.5, 0.7, "strawDark"))):
        m.prism(f"Head__kasa{k}", radius=a, height=h, at=(0, -0.2, z + h / 2 - 0.2), role=role, sides=8, turn=22.5, taper=b / a)
    for k in range(8):
        t = math.radians(22.5 + k * 45)
        m.beam(f"Head__rib{k}", start=(math.cos(t) * 6.1, -0.2 + math.sin(t) * 6.1, 18.3), end=(math.cos(t) * 1.4, -0.2 + math.sin(t) * 1.4, 20.95), role="strawLight", width=0.36, depth=0.3)
    m.prism("Head__band", radius=5.45, height=0.6, at=(0, -0.2, 19.05), role="sash", sides=8, turn=22.5, taper=0.86)
    m.box("Head__badge", size=(1.9, 0.6, 1.9), at=(0, -5.15, 19.15), role="trim", chamfer=0.5, rot=(-32, 0, 0))
    m.beam("Head__badgeA", start=(-0.5, -5.72, 18.85), end=(0.5, -5.3, 19.65), role="sash", width=0.28, depth=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__tieCord{side}", start=(s * 3.7, -0.9, 17.8), end=(s * 2.3, -1.9, 13.0), role="sash", width=0.35, depth=0.3)
    # Oreilles qui percent le chapeau
    for side, s in (("L", 1), ("R", -1)):
        m.pyramid(f"Ear{side}__out", size=(2.7, 1.8, 4.4), at=(s * 3.0, 0.5, 18.6 + 1.5), role="fur", apex=(s * 0.8, 0.2))
        m.pyramid(f"Ear{side}__in", size=(1.6, 0.8, 3.2), at=(s * 3.05, -0.25, 18.6 + 1.2), role="cream", apex=(s * 0.6, 0.35))
        m.pyramid(f"Ear{side}__tip", size=(1.45, 1.05, 2.1), at=(s * 3.43, 0.6, 18.6 + 2.85), role="sock", apex=(s * 0.42, 0.1))

    # Bras : manches larges à bord doré ; le droit levé tient un rouleau de quête, le gauche sur la garde du katana
    for side, s in (("L", 1), ("R", -1)):
        elbow = (s * 5.6, -0.8, 9.6)
        hand = (3.9, -3.6, 9.1) if s > 0 else (-6.0, -4.6, 11.4)
        arm = f"Arm{side}__"
        m.box(arm + "shoulder", size=(2.6, 3.2, 2.8), at=(s * 4.1, 0.2, 11.7), role="haoriLight", chamfer=0.7)
        m.beam(arm + "upper", start=(s * 4.2, 0.1, 11.6), end=elbow, role="haori", width=2.4, depth=2.5, chamfer=0.55)
        lerp = lambda t: tuple(elbow[q] + (hand[q] - elbow[q]) * t for q in range(3))  # noqa: E731, B023
        m.beam(arm + "sleeve", start=lerp(-0.15), end=lerp(0.66), role="haori", width=2.7, depth=3.0, chamfer=0.45)
        m.beam(arm + "edge", start=lerp(0.6), end=lerp(0.74), role="trim", width=2.9, depth=3.2, chamfer=0.35)
        d = lerp(0.35)
        m.box(arm + "drape", size=(1.2, 2.3, 2.4), at=(d[0], d[1] + 0.2, d[2] - 1.8), role="haoriDark", chamfer=0.3)
        m.beam(arm + "wrist", start=lerp(0.7), end=lerp(0.92), role="sock", width=1.5, depth=1.5, chamfer=0.3)
        m.box(arm + "hand", size=(1.9, 1.9, 1.8), at=hand, role="sock", chamfer=0.5)
    m.beam("ArmR__paper", start=(-6.1, -5.1, 9.6), end=(-6.1, -5.1, 14.0), role="paper", width=1.3, depth=1.3, chamfer=0.35)
    for k, z in enumerate((9.5, 13.9)):
        m.box(f"ArmR__cap{k}", size=(1.6, 1.6, 0.6), at=(-6.1, -5.1, z), role="sash", chamfer=0.25)
        m.box(f"ArmR__knob{k}", size=(0.7, 0.7, 0.7), at=(-6.1, -5.1, z + (-0.5 if k == 0 else 0.5)), role="trim", chamfer=0.15)
    m.box("ArmR__thumb", size=(1.9, 0.7, 0.7), at=(-6.1, -5.75, 11.4), role="sock", chamfer=0.2)

    # Grande queue touffue qui remonte derrière lui, bout crème
    def puff(piece, name, pts, widths, role):
        for k in range(len(pts) - 1):
            m.beam(f"{piece}__{name}{k}", start=pts[k], end=pts[k + 1], role=role if isinstance(role, str) else role[k], width=widths[k], depth=widths[k], chamfer=widths[k] * 0.24, taper=widths[k + 1] / widths[k])

    puff("TailA", "a", [(-0.6, 2.3, 6.9), (-2.4, 5.4, 6.2), (-4.6, 7.6, 7.6)], [1.5, 2.9, 3.6], ["furDark", "fur"])
    puff("TailB", "b", [(-4.2, 7.3, 7.0), (-6.4, 8.2, 10.4), (-6.9, 7.6, 14.0), (-5.6, 6.8, 16.8), (-3.6, 6.4, 18.2)], [3.7, 4.2, 3.7, 2.5, 0.8], ["fur", "fur", "cream", "cream"])
    for k, (a, b) in enumerate((((-7.2, 7.6, 12.2), (-9.0, 7.4, 14.6)), ((-5.2, 8.6, 12.0), (-4.6, 9.6, 14.4)), ((-8.0, 8.4, 9.8), (-9.4, 8.6, 11.8)))):
        m.beam(f"TailB__lock{k}", start=a, end=b, role="cream" if k < 2 else "fur", width=1.7, depth=1.5, chamfer=0.35, taper=0.35)
    return m


BOARD = dict(
    wood=dict(color="#A9713F", noise=0.03, shade=0.16, top=0.12), woodDark=dict(color="#6E4426", noise=0.03, shade=0.16, top=0.1),
    woodLight=dict(color="#D9AE72", noise=0.03, shade=0.12, top=0.1), roof=dict(color="#2F3F8F", noise=0.02, shade=0.14, top=0.12),
    roofDark=dict(color="#232F6E", noise=0.02, shade=0.12), trim=dict(color="#FFC21A", noise=0.02, shade=0.12, studs=False),
    stone=dict(color="#C9CED6", noise=0.03, shade=0.14, top=0.1), red=dict(color="#FF4B35", noise=0.02, studs=False), redDark=dict(color="#C22A1E", noise=0.02, studs=False),
    paper=dict(color="#FFF3D6", noise=0.01, studs=False), paperB=dict(color="#FFE2A0", noise=0.01, studs=False), ink=dict(color="#2A2D3A", noise=0.0, studs=False),
    green=dict(color="#7CC850", noise=0.02, shade=0.14), greenDark=dict(color="#4F9A34", noise=0.02, shade=0.12), orange=dict(color="#FF7A2E", noise=0.02, studs=False),
    blue=dict(color="#2E9BFF", noise=0.02, studs=False), purple=dict(color="#A24BFF", noise=0.02, studs=False), lamp=dict(color="#FFB23A", glow=True),
)


def board():
    # Panneau d'affichage derrière lui, en studs du jeu : 12 de large, 11 de haut. Façade côté -Y
    m = ropilot.model("QuestBoard", px=8, studs=(0.8, 1.0, "stud"), symmetric=False, reset=True)  # noqa: F821
    m.palette(**BOARD)
    m.box("base", size=(13.4, 4.2, 0.5), at=(0, 0, 0.25), role="stone", chamfer=0.14)
    m.box("step", size=(7.0, 3.0, 0.35), at=(0, -2.9, 0.17), role="stone", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"foot{side}", size=(1.6, 1.6, 0.8), at=(s * 5.2, 0.6, 0.8), role="stone", chamfer=0.16)
        m.box(f"post{side}", size=(1.0, 1.0, 10.0), at=(s * 5.2, 0.6, 5.7), role="woodDark", chamfer=0.16)
        for k, z in enumerate((2.0, 7.4)):
            m.box(f"ring{side}{k}", size=(1.2, 1.2, 0.4), at=(s * 5.2, 0.6, z), role="trim", chamfer=0.08)
        m.beam(f"brace{side}", start=(s * 5.0, 0.6, 7.6), end=(s * 6.6, 0.6, 9.0), role="woodDark", width=0.5, depth=0.5)
    for k in range(5):
        m.box(f"plank{k}", size=(9.6, 0.5, 1.16), at=(0, 0.6, 2.5 + k * 1.2), role="wood" if k % 2 else "woodLight", chamfer=0.08)
    m.box("railLow", size=(10.0, 0.9, 0.5), at=(0, 0.6, 1.75), role="woodDark", chamfer=0.1)
    m.box("railHigh", size=(10.0, 0.9, 0.5), at=(0, 0.6, 8.15), role="woodDark", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"rafter{side}", size=(0.7, 5.4, 0.6), at=(s * 5.2, 0.6, 8.75), role="woodDark", chamfer=0.1)
        m.box(f"gable{side}", size=(0.5, 2.6, 1.1), at=(s * 5.2, 0.6, 9.5), role="wood", chamfer=0.1)
    # Toit à deux pentes : tuiles indigo, faîtage doré, coins relevés
    for side, y in (("F", -1), ("B", 1)):
        for k in range(3):
            m.box(f"tile{side}{k}", size=(13.6 - k * 0.5, 1.15, 0.5), at=(0, 0.6 + y * (2.35 - k * 0.95), 9.05 + k * 0.5), role="roof" if k % 2 == 0 else "roofDark", chamfer=0.12, rot=(y * 24, 0, 0))
    m.box("ridge", size=(13.2, 0.9, 0.7), at=(0, 0.6, 10.65), role="roofDark", chamfer=0.15)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"horn{side}", start=(s * 6.2, 0.6, 10.7), end=(s * 7.6, 0.6, 11.6), role="trim", width=0.8, depth=0.7, chamfer=0.15, taper=0.5)
        for k, y in enumerate((-2.0, 3.2)):
            m.beam(f"eave{side}{k}", start=(s * 6.3, y, 8.95), end=(s * 7.4, y, 9.5), role="trim", width=0.6, depth=0.5, chamfer=0.1, taper=0.6)
    # Avis de quête épinglés
    fy = 0.28
    for k, (x, z, w, h, turn, role, pin, sign) in enumerate((
        (-3.5, 6.2, 2.1, 2.5, -5, "paper", "red", "paw"), (-0.9, 6.5, 2.0, 2.1, 4, "paperB", "blue", "line"), (3.4, 6.1, 2.4, 2.7, 3, "paper", "orange", "slash"),
        (-3.6, 3.3, 2.3, 2.2, 4, "paperB", "purple", "line"), (3.6, 3.1, 2.1, 2.1, -6, "paperB", "red", "coin"), (1.3, 6.9, 1.5, 1.6, -7, "paper", "red", "coin"))):
        m.box(f"note{k}", size=(w, 0.12, h), at=(x, fy, z), role=role, rot=(0, turn, 0))
        m.box(f"pin{k}", size=(0.4, 0.3, 0.4), at=(x, fy - 0.15, z + h * 0.4), role=pin, chamfer=0.1)
        y = fy - 0.1
        if sign == "paw":
            m.box(f"paw{k}", size=(0.9, 0.08, 0.75), at=(x, y, z - 0.35), role="orange", chamfer=0.03)
            for j, dx in enumerate((-0.6, 0.0, 0.6)):
                m.box(f"toe{k}{j}", size=(0.4, 0.08, 0.45), at=(x + dx, y, z + 0.35 + (0.15 if j == 1 else 0)), role="orange")
        elif sign == "slash":
            for j in range(3):
                m.beam(f"cut{k}{j}", start=(x - 0.6 + j * 0.5, y, z - 0.9), end=(x - 0.1 + j * 0.5, y, z + 0.6), role="red", width=0.2, depth=0.08)
        elif sign == "coin":
            m.prism(f"coin{k}", radius=0.55, height=0.1, at=(x, y, z - 0.15), role="trim", sides=8, rot=(90, 0, 0))
        else:
            for j in range(3):
                m.box(f"line{k}{j}", size=(w * (0.7 if j < 2 else 0.45), 0.08, 0.18), at=(x - (0 if j < 2 else w * 0.12), y, z + 0.3 - j * 0.48), role="ink")
    # Lanterne ronde sous chaque coin du toit
    for side, s in (("L", 1), ("R", -1)):
        x, y = s * 6.3, -1.6
        m.box(f"rod{side}", size=(0.14, 0.14, 1.0), at=(x, y, 8.6), role="ink")
        m.prism(f"capT{side}", radius=0.62, height=0.25, at=(x, y, 8.05), role="ink", sides=8, turn=22.5)
        for k, (z, r0, r1) in enumerate(((7.72, 0.95, 0.7), (7.25, 0.95, 0.95), (6.78, 0.7, 0.95))):
            m.prism(f"lamp{side}{k}", radius=r0, height=0.46, at=(x, y, z), role="lamp", sides=8, turn=22.5, taper=r1 / r0)
        for k, z in enumerate((7.49, 7.01)):
            m.prism(f"hoop{side}{k}", radius=1.0, height=0.12, at=(x, y, z), role="red", sides=8, turn=22.5)
        m.prism(f"capB{side}", radius=0.62, height=0.25, at=(x, y, 6.45), role="ink", sides=8, turn=22.5)
        m.box(f"tassel{side}", size=(0.3, 0.3, 0.9), at=(x, y, 5.9), role="red", chamfer=0.06)
    # Bambous d'un côté, rouleaux dans une jarre de l'autre
    for k, (x, y, h, lean) in enumerate(((6.9, 1.6, 8.4, 3), (7.8, 0.9, 6.6, -4), (7.4, 2.4, 7.4, 6))):
        n = int(h / 1.3)
        for j in range(n):
            m.prism(f"bam{k}{j}", radius=0.34, height=1.22, at=(x + math.sin(math.radians(lean)) * j * 1.3, y, 0.65 + j * 1.3), role="green", sides=6)
            m.prism(f"knot{k}{j}", radius=0.42, height=0.14, at=(x + math.sin(math.radians(lean)) * (j + 0.5) * 1.3, y, 1.3 + j * 1.3), role="greenDark", sides=6)
        top = (x + math.sin(math.radians(lean)) * n * 1.3, y, n * 1.3)
        for j, (dx, dz) in enumerate(((-1.3, -0.4), (1.2, 0.3), (0.2, 1.1), (1.0, -1.2))):
            m.beam(f"leaf{k}{j}", start=(top[0], top[1], top[2] - 0.3 * j), end=(top[0] + dx, top[1] - 0.3, top[2] + dz - 0.3 * j), role="green" if j % 2 else "greenDark", width=0.5, depth=0.14, taper=0.2)
    m.prism("jar", radius=1.15, height=1.9, at=(-7.0, -0.2, 1.0), role="roof", sides=8, turn=22.5, taper=0.85)
    m.prism("jarRim", radius=1.1, height=0.3, at=(-7.0, -0.2, 2.0), role="trim", sides=8, turn=22.5)
    for k, (dx, dy, tx, ty, h) in enumerate(((-0.4, 0.2, -0.9, 0.3, 2.2), (0.35, 0.3, 0.8, 0.5, 2.6), (0.0, -0.4, 0.1, -0.8, 1.9))):
        a, b = (-7.0 + dx, -0.2 + dy, 1.6), (-7.0 + tx, -0.2 + ty, 1.9 + h)
        m.beam(f"roll{k}", start=a, end=b, role="paper", width=0.62, depth=0.62, chamfer=0.14)
        m.beam(f"rollCap{k}", start=tuple(a[q] + (b[q] - a[q]) * 0.93 for q in range(3)), end=tuple(a[q] + (b[q] - a[q]) * 1.06 for q in range(3)), role=("red", "orange", "blue")[k], width=0.72, depth=0.72, chamfer=0.14)
    return m


# Articulations (doc 11 : mêmes conventions que les animaux), pour tools/stud/import-quest-props.lua
PIVOTS = dict(Body=(0, 0.1, 7.2), Head=(0, 0.4, 13.0), ArmL=(4.2, 0.1, 11.8), ArmR=(-4.2, 0.1, 11.8), LegL=(2.1, 0.2, 6.6), LegR=(-2.1, 0.2, 6.6),
              TailA=(-0.4, 2.2, 7.0), TailB=(-4.4, 7.5, 7.3), EarL=(3.0, 0.5, 18.4), EarR=(-3.0, 0.5, 18.4))
PARENTS = dict(TailB="TailA", EarL="Head", EarR="Head")


def finish_board():
    # Deux pièces : le panneau, et ses lanternes lumineuses
    for o in bpy.data.collections["QuestBoard"].all_objects:  # noqa: F821
        o.name = ("BoardGlowA__" if o.name.startswith("lamp") else "Board__") + o.name
    return finish("QuestBoard")  # noqa: F821
