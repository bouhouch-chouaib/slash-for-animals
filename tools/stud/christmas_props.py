# Décor et objets de l'event de Noël (doc 13) : le traîneau, les trois cadeaux, leur parachute, le grand sapin.
# Dans le Blender de Ropilot, après animal_kit.py, dans le MÊME espace de noms :
#   ns = {"ropilot": ropilot, "bpy": bpy}
#   for f in ("animal_kit.py", "christmas_props.py"): exec(open(rf"<dépôt>/tools/stud/{f}", encoding="utf-8").read(), ns)
#   m = ns["CHRISTMAS"]["Sleigh"](); m.build(); print(ns["finish"]("Sleigh"))
# Le même fichier se lit sans Blender : tools/stud/christmas_parts.py en tire des blocs simples, pour essayer la mise en
# scène dans une copie locale avant tout envoi sur Roblox.
# Repère du kit : +Z en haut, posé à z = 0, l'avant vers -Y, sa gauche en +X. Une pièce par préfixe (« Lid__bow »),
# « <Pièce>Glow<Lettre> » : partie lumineuse, d'une seule couleur (GLOWS), passée en Neon.

import math

NOEL = dict(
    red=fur("#D9263A"), redDark=fur("#9E1630"), redLight=fur("#F2495A"), gold=flat("#FFC233"), goldDark=flat("#D98A12"),  # noqa: F821
    snow=fur("#F4F8FF"), snowFlat=flat("#FFFFFF"), green=fur("#1F8A4C"), greenDark=fur("#136238"), greenLight=fur("#35B565"),  # noqa: F821
    wood=fur("#8A5230"), woodDark=fur("#5E3520"), night=fur("#33308F"), nightDark=fur("#221F66"), cream=flat("#FFF0CF"),  # noqa: F821
    glow=flat("#FFE27A"), blue=flat("#3FA9FF"), pink=flat("#FF5FA2"), cyan=flat("#8FF0FF"), leather=flat("#5A2A1C"),  # noqa: F821
)

# Couleur des parties lumineuses de chaque modèle
GLOWS = {
    "Sleigh": {"BodyGlowA": "#FFD85A", "BodyGlowB": "#FFF3B0"},
    "GiftStar": {"BodyGlowA": "#8FF0FF", "LidGlowA": "#FFE27A"},
    "ChristmasTree": {"StarGlowA": "#FFE27A"},
}
TREE_LIGHTS = ["#FF4D5E", "#FFD23F", "#4FC3FF", "#FF7AD1"]
for _tier in range(6):
    for _k in range(2):
        GLOWS["ChristmasTree"][f"BodyGlow{chr(65 + _tier * 2 + _k)}"] = TREE_LIGHTS[(_tier + _k * 2) % 4]


def star(m, name, at, size, role, depth=0.8, axis="y"):
    # Étoile à cinq branches, à plat face à `axis` : un cœur et cinq pointes
    x, y, z = at
    for k in range(5):
        a = math.radians(90 + 72 * k)
        dx, dz = math.cos(a), math.sin(a)
        end = (x + dx * size, y, z + dz * size) if axis == "y" else (x, y + dx * size, z + dz * size)
        m.beam(f"{name}ray{k}", start=(x, y, z), end=end, role=role, width=size * 0.62, depth=depth, chamfer=0.05, taper=0.12)


def sleigh():
    # Haut de caisse en vague (dossier haut, creux, proue qui remonte), patins dorés en volute, bord de neige, étoile sur
    # chaque flanc, lanternes à l'avant, hotte ouverte débordant de cadeaux à l'arrière
    m = new("Sleigh", **NOEL)  # noqa: F821
    m.box("Body__floor", size=(8.4, 17.5, 1.1), at=(0, 0.8, 4.2), role="redDark", chamfer=0.3)
    m.box("Body__keel", size=(6.2, 15.0, 0.8), at=(0, 0.8, 3.4), role="woodDark", chamfer=0.25)
    # Flancs : (y du milieu, longueur, haut) de la proue au dossier
    waves = [(-8.2, 2.6, 9.6), (-5.9, 2.6, 8.2), (-3.5, 2.8, 7.2), (-0.8, 3.2, 7.5), (2.3, 3.6, 8.8), (5.6, 3.6, 10.8), (8.7, 3.2, 12.8)]
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, length, top) in enumerate(waves):
            m.box(f"Body__side{side}{k}", size=(1.3, length, top - 4.0), at=(s * 4.35, y, (top + 4.0) / 2), role="red", chamfer=0.3)
            m.box(f"Body__sill{side}{k}", size=(1.55, length, 0.8), at=(s * 4.35, y, 4.3), role="gold", chamfer=0.15)
        for k in range(len(waves) - 1):
            (y0, _, z0), (y1, _, z1) = waves[k], waves[k + 1]
            m.beam(f"Body__rim{side}{k}", start=(s * 4.35, y0, z0 + 0.3), end=(s * 4.35, y1, z1 + 0.3), role="snow", width=2.0, depth=1.9, chamfer=0.35)
        for k in range(len(waves) - 1):
            (y0, _, z0), (y1, _, z1) = waves[k], waves[k + 1]
            m.beam(f"Body__frieze{side}{k}", start=(s * 5.0, y0, z0 - 1.5), end=(s * 5.0, y1, z1 - 1.5), role="gold", width=0.35, depth=0.45, chamfer=0.08)
        # Patin : longue lame dorée, relevée derrière, en volute devant
        rail = [(12.6, 2.0), (10.8, 0.8), (-8.6, 0.7), (-11.4, 1.5), (-13.2, 3.4), (-13.6, 5.8), (-12.6, 7.9), (-10.8, 8.5), (-9.6, 7.4), (-10.2, 6.2)]
        for k in range(len(rail) - 1):
            (y0, z0), (y1, z1) = rail[k], rail[k + 1]
            m.beam(f"Body__rail{side}{k}", start=(s * 4.5, y0, z0), end=(s * 4.5, y1, z1), role="gold", width=1.0, depth=1.0, chamfer=0.2)
        for k, y in enumerate((-6.6, -1.2, 4.2, 8.6)):
            m.beam(f"Body__strut{side}{k}", start=(s * 4.5, y - 0.7, 0.9), end=(s * 4.0, y + 0.5, 3.9), role="goldDark", width=0.8, depth=0.8, chamfer=0.15)
        star(m, f"Body__star{side}", (s * 5.1, 4.6, 6.9), 1.7, "gold", depth=0.5, axis="x")
        # Lanterne sur la proue
        m.beam(f"Body__post{side}", start=(s * 4.35, -8.4, 9.6), end=(s * 4.35, -8.4, 12.0), role="goldDark", width=0.55, depth=0.55, chamfer=0.1)
        m.box(f"Body__lampFoot{side}", size=(1.7, 1.7, 0.4), at=(s * 4.35, -8.4, 12.1), role="gold", chamfer=0.1)
        m.box(f"BodyGlowA__lamp{side}", size=(1.3, 1.3, 1.6), at=(s * 4.35, -8.4, 13.1), role="glow", chamfer=0.25)
        m.box(f"Body__lampTop{side}", size=(1.9, 1.9, 0.5), at=(s * 4.35, -8.4, 14.1), role="gold", chamfer=0.15, taper=0.5)
    # Proue : tablier bombé, étoile lumineuse et houx
    for k, (y, z, lean, h) in enumerate(((-9.3, 8.4, -18, 2.6), (-9.4, 6.4, 0, 2.4), (-8.8, 4.8, 28, 2.2))):
        m.box(f"Body__prow{k}", size=(8.6, 1.3, h), at=(0, y, z), role="red" if k else "redLight", chamfer=0.3, rot=(lean, 0, 0))
    m.box("Body__prowRim", size=(9.6, 1.7, 1.2), at=(0, -8.9, 9.8), role="snow", chamfer=0.4)
    star(m, "BodyGlowB__star", (0, -10.25, 7.0), 1.9, "glow", depth=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__holly{side}", size=(2.4, 0.5, 1.1), at=(s * 2.6, -10.2, 6.6), role="green", chamfer=0.35, rot=(0, s * 24, 0))
        m.box(f"Body__berry{side}", size=(0.8, 0.8, 0.8), at=(s * 1.75, -10.35, 5.6), role="redLight", chamfer=0.28)
    # Dossier haut, banquette verte capitonnée d'or
    m.box("Body__back", size=(8.8, 1.4, 9.4), at=(0, 9.9, 8.4), role="red", chamfer=0.4)
    m.box("Body__backSill", size=(9.0, 1.6, 0.8), at=(0, 9.95, 4.3), role="gold", chamfer=0.15)
    star(m, "Body__backStar", (0, 10.75, 8.4), 2.4, "gold", depth=0.5)
    m.box("Body__backRim", size=(10.2, 2.0, 1.5), at=(0, 9.7, 13.3), role="snow", chamfer=0.5)
    m.box("Body__seat", size=(7.4, 3.8, 1.8), at=(0, 0.2, 5.9), role="greenDark", chamfer=0.5)
    m.box("Body__rest", size=(7.4, 1.4, 4.6), at=(0, 2.7, 8.2), role="green", chamfer=0.5, rot=(-8, 0, 0))
    for k, x in enumerate((-2.2, 0, 2.2)):
        m.box(f"Body__button{k}", size=(0.6, 0.35, 0.6), at=(x, 1.95, 8.6), role="gold", chamfer=0.15)
    # Hotte : velours vert, corde dorée, gueule ouverte vers le haut
    m.box("Sack__low", size=(7.4, 6.0, 5.0), at=(0, 6.4, 7.4), role="greenLight", chamfer=1.3)
    m.box("Sack__mid", size=(8.6, 6.8, 5.0), at=(0, 6.5, 11.6), role="greenLight", chamfer=1.5)
    m.box("Sack__neck", size=(6.8, 5.6, 1.2), at=(0, 6.6, 14.4), role="gold", chamfer=0.45)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Sack__lip{k}", size=(2.6, 0.9, 1.9), at=(math.cos(a) * 3.2, 6.6 + math.sin(a) * 2.7, 15.5), role="green", chamfer=0.35, rot=(-16, 0, k * 45 + 22.5 + 90))
    gifts = [((-1.9, 5.4, 16.4), 3.0, "redLight", "snowFlat", (8, -10, 12)), ((1.9, 5.9, 16.9), 3.3, "gold", "red", (-6, 12, -14)), ((0.0, 8.0, 17.2), 3.1, "blue", "snowFlat", (-12, 4, 30)), ((-2.1, 7.9, 15.9), 2.3, "pink", "gold", (0, -16, 40))]
    for k, (at, size, role, ribbon, rot) in enumerate(gifts):
        m.box(f"Sack__gift{k}", size=(size, size, size), at=at, role=role, chamfer=0.2, rot=rot)
        m.box(f"Sack__ribA{k}", size=(size * 1.04, size * 0.24, size * 1.04), at=at, role=ribbon, chamfer=0.04, rot=rot)
        m.box(f"Sack__ribB{k}", size=(size * 0.24, size * 1.04, size * 1.04), at=at, role=ribbon, chamfer=0.04, rot=rot)
    # Un sucre d'orge qui dépasse
    cane = [(2.3, 8.2, 14.8), (2.6, 8.5, 16.6), (2.9, 8.8, 18.4), (3.2, 9.1, 20.0), (3.0, 9.0, 21.1), (2.2, 8.5, 21.4), (1.6, 8.1, 20.7)]
    for k in range(len(cane) - 1):
        m.beam(f"Sack__cane{k}", start=cane[k], end=cane[k + 1], role="snowFlat" if k % 2 else "red", width=0.95, depth=0.95, chamfer=0.25)
    # Anneau d'attelage
    m.box("Body__hitch", size=(2.6, 1.6, 0.9), at=(0, -9.9, 3.9), role="gold", chamfer=0.25)
    return m


def gift(name, box, dark, lid, ribbon, ribbonDark, starry=False):
    m = new(name, **NOEL)  # noqa: F821
    m.box("Body__box", size=(7.0, 7.0, 5.6), at=(0, 0, 2.8), role=box, chamfer=0.35)
    m.box("Body__foot", size=(7.2, 7.2, 0.7), at=(0, 0, 0.35), role=dark, chamfer=0.2)
    rib = "BodyGlowA__" if starry else "Body__"
    m.box(rib + "ribA", size=(1.6, 7.35, 5.5), at=(0, 0, 2.85), role=ribbon, chamfer=0.1)
    m.box(rib + "ribB", size=(7.35, 1.6, 5.5), at=(0, 0, 2.85), role=ribbon, chamfer=0.1)
    m.box("Lid__top", size=(7.9, 7.9, 1.7), at=(0, 0, 6.3), role=lid, chamfer=0.4)
    m.box("Lid__ribA", size=(1.7, 8.1, 1.8), at=(0, 0, 6.33), role=ribbon, chamfer=0.1)
    m.box("Lid__ribB", size=(8.1, 1.7, 1.8), at=(0, 0, 6.33), role=ribbon, chamfer=0.1)
    # Nœud : deux grandes boucles, deux pans, un cœur
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Lid__loop{side}", size=(3.1, 1.7, 2.2), at=(s * 1.9, 0, 8.4), role=ribbon, chamfer=0.6, rot=(0, -s * 24, 0))
        m.box(f"Lid__hole{side}", size=(1.4, 1.8, 0.8), at=(s * 2.1, 0, 8.5), role=ribbonDark, chamfer=0.25, rot=(0, -s * 24, 0))
        m.box(f"Lid__tail{side}", size=(1.3, 3.0, 0.5), at=(s * 1.3, -1.9, 7.5), role=ribbon, chamfer=0.15, rot=(14, 0, s * 24))
    if starry:
        star(m, "LidGlowA__star", (0, 0, 10.6), 2.6, "glow", depth=1.1)
        m.box("Lid__heart", size=(1.6, 1.9, 1.7), at=(0, 0, 8.3), role=ribbonDark, chamfer=0.4)
        for k, (x, y, z, r) in enumerate(((2.3, -3.55, 3.9, 0.55), (-2.4, -3.55, 1.9, 0.45), (2.2, -3.55, 1.5, 0.35), (-2.1, -3.55, 4.4, 0.35), (2.3, 3.55, 1.9, 0.5), (-2.3, 3.55, 3.9, 0.5))):
            m.box(f"Body__spark{k}", size=(r * 1.5, 0.25, r * 1.5), at=(x, y, z), role="cream", rot=(0, 45, 0))
    else:
        m.box("Lid__heart", size=(1.6, 1.9, 1.7), at=(0, 0, 8.3), role=ribbonDark, chamfer=0.4)
        for k, (x, z) in enumerate(((2.2, 1.6), (-2.2, 1.6), (2.2, 4.0), (-2.2, 4.0))):
            for face, y in enumerate((-3.52, 3.52)):
                m.box(f"Body__dot{k}{face}", size=(0.85, 0.22, 0.85), at=(x, y, z), role=ribbon, chamfer=0.08, rot=(0, 45, 0))
    return m


def chute():
    # Parachute : huit pans rouges et blancs, liseré doré, quatre suspentes. Son bas est au nœud du cadeau (z = 0)
    m = new("GiftChute", **NOEL)  # noqa: F821
    arc = [(7.6, 9.4), (6.6, 12.0), (4.4, 13.9), (0.6, 14.8)]  # (rayon, hauteur) du bord au sommet
    for k in range(8):
        a = math.radians(k * 45)
        role = "red" if k % 2 else "snow"
        for j in range(3):
            (r0, z0), (r1, z1) = arc[j], arc[j + 1]
            wide = 2 * math.tan(math.radians(22.5))
            m.beam(f"Body__gore{k}{j}", start=(math.cos(a) * r0, math.sin(a) * r0, z0), end=(math.cos(a) * r1, math.sin(a) * r1, z1), role=role, width=max(r0, r1) * wide * 0.98, depth=0.7, chamfer=0.12, taper=max(r1 / r0, 0.2))
        m.box(f"Body__hem{k}", size=(0.9, 7.6 * 2 * math.tan(math.radians(22.5)), 0.7), at=(math.cos(a) * 7.5, math.sin(a) * 7.5, 9.3), role="gold", chamfer=0.15, rot=(0, 0, k * 45))
    m.prism("Body__cap", radius=1.3, height=0.9, at=(0, 0, 15.0), role="gold", sides=8, turn=22.5, taper=0.6)
    for k in range(4):
        a = math.radians(45 + k * 90)
        m.beam(f"Body__rope{k}", start=(0, 0, 0.2), end=(math.cos(a) * 7.2, math.sin(a) * 7.2, 9.2), role="cream", width=0.28, depth=0.28)
    return m


def tree():
    # Grand sapin : six étages à pointes enneigées, guirlandes d'or, boules, et des lumières étage par étage (BodyGlowA et B
    # pour le premier, C et D pour le deuxième…) : elles s'allument de bas en haut au passage du traîneau
    m = new("ChristmasTree", **NOEL)  # noqa: F821
    m.prism("Body__pot", radius=5.4, height=3.6, at=(0, 0, 1.8), role="red", sides=8, turn=22.5, taper=1.12)
    m.prism("Body__potRim", radius=6.5, height=1.1, at=(0, 0, 3.8), role="gold", sides=8, turn=22.5)
    m.prism("Body__potSnow", radius=5.7, height=0.6, at=(0, 0, 4.4), role="snow", sides=8, turn=22.5)
    m.prism("Body__trunk", radius=2.3, height=5.0, at=(0, 0, 6.4), role="wood", sides=8, turn=22.5)
    tiers = [(8.0, 15.5, 8.4), (13.4, 13.4, 7.8), (18.6, 11.2, 7.2), (23.4, 9.0, 6.6), (27.8, 6.8, 6.0), (31.8, 4.6, 5.6)]  # (bas, rayon, hauteur)
    for i, (z, r, h) in enumerate(tiers):
        turn = 22.5 * (i % 2)
        m.prism(f"Body__tier{i}", radius=r * 0.86, height=h, at=(0, 0, z + h / 2), role="green" if i % 2 else "greenLight", sides=8, turn=turn + 22.5, taper=0.42)
        m.prism(f"Body__under{i}", radius=r * 0.8, height=0.9, at=(0, 0, z), role="greenDark", sides=8, turn=turn + 22.5)
        for k in range(8):
            a = math.radians(turn + k * 45)
            c, s = math.cos(a), math.sin(a)
            # Branche large qui retombe, épaisse neige sur sa moitié basse, un bourrelet au bout
            low, high = z - 0.5, z + h * 0.42

            def at(q, up=0.0):
                t = (q - 0.5) / 0.5
                return (c * r * q, s * r * q, high + (low - high) * t + up)

            m.beam(f"Body__branch{i}{k}", start=at(0.5), end=at(1.0), role="greenLight" if i % 2 else "green", width=r * 0.62, depth=1.7, chamfer=0.45, taper=0.72)
            m.beam(f"Body__snow{i}{k}", start=at(0.76, 0.55), end=at(1.02, 0.35), role="snow", width=r * 0.58, depth=1.5, chamfer=0.5, taper=0.82)
            m.box(f"Body__puff{i}{k}", size=(r * 0.3, r * 0.2, 1.5), at=at(0.78, 0.75), role="snow", chamfer=0.45, rot=(0, 0, math.degrees(a) + 90))
            # Une lumière au bout d'une branche sur deux par couleur
            letter = chr(65 + i * 2 + k % 2)
            m.box(f"BodyGlow{letter}__light{k}", size=(1.25, 1.25, 1.5), at=(c * r * 1.0, s * r * 1.0, z - 1.3), role=("redLight", "glow", "blue", "pink")[(i + (k % 2) * 2) % 4], chamfer=0.4)
            # Guirlande dorée d'une branche à l'autre
            b = math.radians(turn + (k + 1) * 45)
            q, up = 0.66, high + (low - high) * 0.32 + 1.15
            m.beam(f"Body__garland{i}{k}", start=(c * r * q, s * r * q, up), end=(math.cos(b) * r * q, math.sin(b) * r * q, up), role="gold", width=0.7, depth=0.7, chamfer=0.15)
    star(m, "StarGlowA__star", (0, 0, 40.6), 3.8, "glow", depth=1.5)
    m.prism("Body__tip", radius=0.9, height=2.6, at=(0, 0, 37.6), role="gold", sides=8, turn=22.5, taper=0.7)
    return m


def harness():
    # Harnais d'un renne, dans le repère du renne de tundra_animals.py (corps 4,6 × 9 × 4,2 à z = 9) : couverture rouge
    # à franges d'or, collier à grelots
    m = new("Harness", **NOEL)  # noqa: F821
    m.box("Body__blanket", size=(5.0, 3.6, 4.5), at=(0, 1.0, 9.15), role="red", chamfer=0.9)
    for k, y in enumerate((-0.9, 2.9)):
        m.box(f"Body__hem{k}", size=(5.15, 0.5, 4.6), at=(0, y, 9.15), role="gold", chamfer=0.9)
    m.box("Body__girth", size=(5.1, 1.0, 4.8), at=(0, 1.0, 8.95), role="leather", chamfer=0.9)
    m.box("Body__collar", size=(3.3, 0.9, 3.7), at=(0, -3.7, 10.9), role="red", chamfer=0.7, rot=(-32, 0, 0))
    m.box("Body__collarGold", size=(3.45, 0.4, 3.85), at=(0, -3.75, 10.88), role="gold", chamfer=0.7, rot=(-32, 0, 0))
    for k, x in enumerate((-1.2, 0, 1.2)):
        m.box(f"Body__bell{k}", size=(0.85, 0.85, 0.85), at=(x, -5.0, 9.25 - 0.35 * (x == 0)), role="gold", chamfer=0.28)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__trace{side}", start=(s * 2.5, -3.2, 9.6), end=(s * 2.65, 4.6, 8.9), role="leather", width=0.4, depth=0.55, chamfer=0.1)
        m.box(f"Body__ring{side}", size=(0.5, 0.8, 0.8), at=(s * 2.7, 1.0, 10.2), role="gold", chamfer=0.2)
    return m


CHRISTMAS = {
    "Sleigh": sleigh,
    "GiftRed": lambda: gift("GiftRed", "red", "redDark", "redLight", "snowFlat", "cream"),
    "GiftGold": lambda: gift("GiftGold", "gold", "goldDark", "gold", "red", "redDark"),
    "GiftStar": lambda: gift("GiftStar", "night", "nightDark", "night", "cyan", "blue", starry=True),
    "GiftChute": chute,
    "ChristmasTree": tree,
    "Harness": harness,
}
