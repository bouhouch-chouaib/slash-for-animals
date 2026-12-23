# Le village de Noël du lobby (doc 13 §4) : le chalet du Père Noël, le lampadaire en sucre d'orge, la machine du pôle Nord
# prise dans la glace, et la neige du stand de vente. À charger après christmas_props.py, dans le MÊME espace de noms :
#   for f in ("animal_kit.py", "christmas_props.py", "christmas_village.py"): exec(...)
# Une unité = un stud du jeu. Même repère que les autres modèles : l'avant vers -Y, +Z en haut. Dans le lobby, ils sont
# tournés vers la pelouse : +X va vers la bande de lancement. Lu aussi sans Blender par christmas_parts.py.

import math

GLOWS.update({  # noqa: F821
    "SantaChalet": {"BodyGlowA": "#FFD36B", "BodyGlowB": "#FF5566", "BodyGlowC": "#6BE07A", "StarGlowA": "#FFE27A"},
    "CandyLamp": {"BodyGlowA": "#FFE08A"},
    "NorthPoleMachine": {"BodyGlowA": "#FF9A3C", "BodyGlowB": "#8FF0FF"},
    "SellSnow": {"BodyGlowA": "#FFD36B", "BodyGlowB": "#FF5566", "BodyGlowC": "#6BE07A"},
})
VILLAGE = dict(
    NOEL,  # noqa: F821
    woodLight=fur("#B0713F"), log=fur("#7A4628"), logDark=fur("#5A321E"), roof=fur("#8E1B2E"),  # noqa: F821
    paper=flat("#FFF3D6"), inkSoft=flat("#8A6B4A"), greenLamp=flat("#6BE07A"), redLamp=flat("#FF5566"),  # noqa: F821
    iron=fur("#3A4266"), ironDark=fur("#272D4A"), ice=flat("#A9E4FF"), iceLight=flat("#DDF6FF"), fire=flat("#FF9A3C"),  # noqa: F821
)
LAMPS = (("A", "glow"), ("B", "redLamp"), ("C", "greenLamp"))


def garland(m, name, points, thick=0.6, every=1):
    # Guirlande de sapin d'un point à l'autre, une ampoule sous chaque point
    for k in range(len(points) - 1):
        m.beam(f"Body__{name}{k}", start=points[k], end=points[k + 1], role="green" if k % 2 else "greenDark", width=thick, depth=thick, chamfer=0.15)
    for k, (x, y, z) in enumerate(points):
        if k % every == 0:
            letter, role = LAMPS[k // every % 3]
            m.box(f"BodyGlow{letter}__{name}lamp{k}", size=(0.5, 0.5, 0.6), at=(x, y - 0.2, z - thick * 0.75), role=role, chamfer=0.15)


def cane(m, name, x, y, z, height, width, reach, steps=8):
    # Sucre d'orge planté : un fût rayé, puis la crosse qui part du côté `reach` (en X). Rend le bout de la crosse
    for k in range(steps):
        a, b = z + height * k / steps, z + height * (k + 1) / steps
        m.beam(f"{name}{k}", start=(x, y, a - 0.03), end=(x, y, b), role="snowFlat" if k % 2 else "red", width=width, depth=width, chamfer=width * 0.22)
    r, last = reach / 2, (x, y, z + height)
    for k in range(6):
        a = math.pi - (k + 1) * math.pi * 1.08 / 6
        end = (x + r + r * math.cos(a), y, z + height + abs(r) * math.sin(a))
        m.beam(f"{name}hook{k}", start=last, end=end, role="red" if k % 2 == steps % 2 else "snowFlat", width=width, depth=width, chamfer=width * 0.22)
        last = end
    return last


def parcel(m, name, at, size, role, ribbon, turn=0):
    x, y, z = at
    m.box(f"{name}box", size=(size, size, size * 0.86), at=(x, y, z + size * 0.43), role=role, chamfer=size * 0.06, rot=(0, 0, turn))
    m.box(f"{name}ribA", size=(size * 0.24, size * 1.05, size * 0.89), at=(x, y, z + size * 0.44), role=ribbon, chamfer=0.03, rot=(0, 0, turn))
    m.box(f"{name}ribB", size=(size * 1.05, size * 0.24, size * 0.89), at=(x, y, z + size * 0.44), role=ribbon, chamfer=0.03, rot=(0, 0, turn))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"{name}bow{side}", size=(size * 0.4, size * 0.24, size * 0.26), at=(x + s * size * 0.2, y, z + size * 0.98), role=ribbon, chamfer=size * 0.07, rot=(0, -s * 24, 0))


def chalet():
    # Façade de rondins sous un gros toit de neige : fenêtre allumée à gauche, porte à couronne au milieu, tableau des
    # quêtes à droite. Le Père Noël se tient devant
    m = new("SantaChalet", **VILLAGE)  # noqa: F821
    m.box("Body__drift", size=(16.4, 6.6, 0.7), at=(0, -0.3, 0.35), role="snow", chamfer=0.3)
    m.box("Body__deck", size=(14.6, 5.6, 0.5), at=(0, -0.2, 0.85), role="woodLight", chamfer=0.12)
    for k in range(7):
        m.box(f"Body__log{k}", size=(13.6 + 0.5 * (k % 2), 1.2, 1.32), at=(0, 2.1, 1.7 + 1.26 * k), role="log" if k % 2 else "wood", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        for k in range(7):
            m.box(f"Body__wall{side}{k}", size=(1.0, 3.2 + 0.4 * (k % 2), 1.3), at=(s * 6.5, 0.9, 1.75 + 1.26 * k), role="wood" if k % 2 else "log", chamfer=0.28)
        # Poteau en sucre d'orge, sur un pied doré
        m.box(f"Body__foot{side}", size=(1.9, 1.9, 0.7), at=(s * 6.5, -2.3, 1.2), role="gold", chamfer=0.18)
        for k in range(7):
            m.box(f"Body__pole{side}{k}", size=(1.25, 1.25, 1.12), at=(s * 6.5, -2.3, 2.05 + 1.08 * k), role="snowFlat" if k % 2 else "red", chamfer=0.22)
        m.box(f"Body__cap{side}", size=(1.8, 1.8, 0.6), at=(s * 6.5, -2.3, 9.35), role="gold", chamfer=0.16)
        # Un pan de toit, sa neige épaisse, ses bourrelets et ses glaçons
        lean = 31
        nx, nz = math.sin(math.radians(lean)), math.cos(math.radians(lean))
        cx, cz = s * 4.1, 12.05
        m.box(f"Body__roof{side}", size=(10.0, 7.0, 0.9), at=(cx, -0.5, cz), role="roof", chamfer=0.2, rot=(0, s * lean, 0))
        m.box(f"Body__roofGold{side}", size=(10.1, 0.5, 1.1), at=(cx, -4.05, cz), role="gold", chamfer=0.12, rot=(0, s * lean, 0))
        m.box(f"Body__roofSnow{side}", size=(10.1, 7.2, 1.3), at=(cx + s * nx * 0.95, -0.5, cz + nz * 0.95), role="snow", chamfer=0.45, rot=(0, s * lean, 0))
        for k, (q, size) in enumerate(((-3.9, 1.7), (-1.7, 1.3), (0.4, 1.9), (2.5, 1.4), (4.3, 1.8))):
            m.box(f"Body__roofLip{side}{k}", size=(size, 1.1, 1.3), at=(cx + s * (nz * q + nx * 0.55), -4.15, cz - nx * q + nz * 0.55), role="snow", chamfer=0.4, rot=(0, s * lean, 0))
        for k, (x, h) in enumerate(((8.1, 1.3), (7.1, 0.8), (8.0, 0.9))):
            y = (-3.6, -2.0, 0.6)[k]
            m.beam(f"Body__icicle{side}{k}", start=(s * x, y, 9.6), end=(s * x, y, 9.4 - h), role="iceLight", width=0.42, depth=0.42, taper=0.15)
    # Pignon
    for k in range(4):
        z = 10.1 + 1.05 * k
        m.box(f"Body__gable{k}", size=((14.35 - z) * 3.1, 0.8, 1.08), at=(0, -2.5, z), role="woodLight" if k % 2 else "wood", chamfer=0.18)
    m.box("Body__beam", size=(14.6, 1.0, 0.9), at=(0, -2.5, 9.5), role="logDark", chamfer=0.2)
    m.box("Body__ridge", size=(2.6, 7.7, 1.5), at=(0, -0.5, 15.35), role="snow", chamfer=0.5)
    star(m, "StarGlowA__star", (0, -4.7, 15.6), 1.75, "glow", depth=0.7)  # noqa: F821
    # Médaillon du pignon : un renne ne se lirait pas de loin, une étoile de givre si
    for k in range(3):
        a = math.radians(k * 60)
        dx, dz = math.cos(a) * 1.15, math.sin(a) * 1.15
        m.beam(f"Body__flake{k}", start=(-dx, -3.05, 11.7 - dz), end=(dx, -3.05, 11.7 + dz), role="snowFlat", width=0.34, depth=0.34, chamfer=0.05)
    # Fenêtre allumée
    m.box("Body__frame", size=(4.0, 0.5, 4.0), at=(-3.9, 1.35, 5.7), role="logDark", chamfer=0.14)
    m.box("BodyGlowA__pane", size=(3.1, 0.5, 3.1), at=(-3.9, 1.2, 5.7), role="glow", chamfer=0.05)
    m.box("Body__barV", size=(0.35, 0.6, 3.2), at=(-3.9, 1.1, 5.7), role="logDark", chamfer=0.05)
    m.box("Body__barH", size=(3.2, 0.6, 0.35), at=(-3.9, 1.1, 5.7), role="logDark", chamfer=0.05)
    m.box("Body__sill", size=(4.5, 1.1, 0.7), at=(-3.9, 1.0, 3.6), role="snow", chamfer=0.28)
    m.box("Body__sillTop", size=(4.3, 0.8, 0.6), at=(-3.9, 1.1, 7.9), role="snow", chamfer=0.25)
    # Porte et couronne
    m.box("Body__doorFrame", size=(3.7, 0.5, 6.9), at=(0, 1.4, 4.5), role="gold", chamfer=0.14)
    m.box("Body__door", size=(3.0, 0.6, 6.3), at=(0, 1.25, 4.25), role="redDark", chamfer=0.12)
    for k in range(8):
        a = math.radians(k * 45)
        m.box(f"Body__wreath{k}", size=(0.95, 0.6, 0.75), at=(math.cos(a) * 0.95, 0.75, 5.7 + math.sin(a) * 0.95), role="greenLight" if k % 2 else "green", chamfer=0.2, rot=(0, -k * 45 + 90, 0))
    m.box("Body__wreathBow", size=(1.2, 0.5, 0.6), at=(0, 0.45, 4.75), role="redLight", chamfer=0.18)
    # Tableau des quêtes : trois parchemins à cachet rouge
    m.box("Body__board", size=(4.3, 0.5, 4.4), at=(3.95, 1.35, 5.8), role="logDark", chamfer=0.14)
    m.box("Body__boardIn", size=(3.7, 0.5, 3.8), at=(3.95, 1.25, 5.8), role="woodLight", chamfer=0.08)
    m.box("Body__boardSnow", size=(4.6, 0.9, 0.65), at=(3.95, 1.1, 8.1), role="snow", chamfer=0.26)
    for k, (x, z, w, h, turn) in enumerate(((3.05, 6.3, 1.5, 2.2, 5), (4.85, 6.5, 1.4, 1.8, -6), (4.7, 4.7, 1.6, 1.3, 3))):
        m.box(f"Body__paper{k}", size=(w, 0.2, h), at=(x, 0.95, z), role="paper", chamfer=0.03, rot=(0, turn, 0))
        for j in range(2):
            m.box(f"Body__line{k}{j}", size=(w * 0.65, 0.12, 0.15), at=(x, 0.83, z + h * 0.22 - 0.38 * j), role="inkSoft", rot=(0, turn, 0))
        m.box(f"Body__seal{k}", size=(0.4, 0.2, 0.4), at=(x + w * 0.22, 0.82, z - h * 0.3), role="redLight", chamfer=0.08)
    # Guirlande de poteau à poteau
    garland(m, "swag", [(-6.4, -3.15, 9.2), (-5.0, -3.2, 8.4), (-3.4, -3.2, 8.1), (-1.7, -3.2, 8.5), (0, -3.15, 9.1), (1.7, -3.2, 8.5), (3.4, -3.2, 8.1), (5.0, -3.2, 8.4), (6.4, -3.15, 9.2)])
    # Cadeaux et hotte sur le plancher
    parcel(m, "Body__p0", (4.6, -1.3, 1.1), 2.0, "blue", "snowFlat", 14)
    parcel(m, "Body__p1", (3.0, -1.7, 1.1), 1.35, "gold", "red", -20)
    m.box("Body__sack", size=(2.7, 2.3, 2.6), at=(-4.6, -0.9, 2.4), role="greenLight", chamfer=0.65)
    m.box("Body__sackNeck", size=(1.9, 1.6, 0.5), at=(-4.6, -0.9, 3.9), role="gold", chamfer=0.18)
    m.box("Body__sackLip", size=(2.4, 2.0, 0.7), at=(-4.6, -0.9, 4.35), role="green", chamfer=0.25)
    return m


def lamp():
    m = new("CandyLamp", **VILLAGE)  # noqa: F821
    m.prism("Body__drift", radius=1.7, height=0.6, at=(0, 0, 0.3), role="snow", sides=8, turn=22.5, taper=0.8)
    m.prism("Body__foot", radius=1.0, height=0.8, at=(0, 0, 0.8), role="gold", sides=8, turn=22.5, taper=0.85)
    x, y, z = cane(m, "Body__cane", 0, 0, 1.1, 7.6, 0.85, 3.3)
    m.box("Body__link", size=(0.25, 0.25, 0.7), at=(x, y, z - 0.35), role="goldDark", chamfer=0.05)
    m.box("Body__top", size=(1.6, 1.6, 0.45), at=(x, y, z - 0.85), role="gold", chamfer=0.14, taper=0.6)
    m.box("Body__topSnow", size=(1.3, 1.3, 0.35), at=(x, y, z - 0.55), role="snow", chamfer=0.13)
    m.box("BodyGlowA__lamp", size=(1.15, 1.15, 1.3), at=(x, y, z - 1.7), role="glow", chamfer=0.2)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        m.box(f"Body__bar{k}", size=(0.2, 0.2, 1.4), at=(x + math.cos(a) * 0.84, y + math.sin(a) * 0.84, z - 1.7), role="goldDark", chamfer=0.04)
    m.box("Body__bottom", size=(1.5, 1.5, 0.35), at=(x, y, z - 2.5), role="gold", chamfer=0.12)
    # Nœud et houx
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__bow{side}", size=(1.15, 0.6, 0.8), at=(s * 0.7, -0.55, 6.3), role="redLight", chamfer=0.22, rot=(0, -s * 22, 0))
        m.box(f"Body__tail{side}", size=(0.45, 0.3, 1.3), at=(s * 0.38, -0.55, 5.4), role="redLight", chamfer=0.08, rot=(0, -s * 14, 0))
        m.box(f"Body__leaf{side}", size=(1.0, 0.3, 0.5), at=(s * 0.75, -0.6, 7.0), role="green", chamfer=0.14, rot=(0, -s * 28, 0))
    m.box("Body__knot", size=(0.55, 0.7, 0.6), at=(0, -0.6, 6.3), role="gold", chamfer=0.14)
    return m


def machine():
    # Le poêle-usine du pôle Nord : chaudière rouge cerclée d'or, hublot de feu, cadran, cheminée rayée, un tapis roulant
    # qui entre et un qui sort. La pièce « Ice » est la glace qui le bloque jusqu'à l'étape 2
    m = new("NorthPoleMachine", **VILLAGE)  # noqa: F821
    m.box("Body__drift", size=(17.6, 9.4, 0.8), at=(0, 0, 0.4), role="snow", chamfer=0.35)
    m.box("Body__base", size=(11.4, 8.0, 1.3), at=(0, 0, 1.2), role="iron", chamfer=0.25)
    m.box("Body__baseGold", size=(11.7, 8.3, 0.4), at=(0, 0, 1.75), role="gold", chamfer=0.12)
    # Chaudière
    m.prism("Body__drum", radius=4.2, height=8.4, at=(0, 0, 6.1), role="red", sides=8, turn=22.5)
    for k, z in enumerate((2.4, 7.4, 10.2)):
        m.prism(f"Body__band{k}", radius=4.5, height=0.7, at=(0, 0, z), role="gold", sides=8, turn=22.5)
        for j in range(8):
            a = math.radians(j * 45 + 22.5)
            m.box(f"Body__rivet{k}{j}", size=(0.6, 0.6, 0.5), at=(math.cos(a) * 4.42, math.sin(a) * 4.42, z), role="goldDark", chamfer=0.12, rot=(0, 0, j * 45 + 22.5))
    m.prism("Body__dome", radius=4.1, height=2.6, at=(0, 0, 11.8), role="redLight", sides=8, turn=22.5, taper=0.55)
    m.prism("Body__domeSnow", radius=3.0, height=1.0, at=(0, 0, 13.1), role="snow", sides=8, turn=22.5, taper=0.72)
    for k, (a, w) in enumerate(((20, 1.6), (95, 1.9), (160, 1.4), (235, 2.0), (310, 1.5))):
        t = math.radians(a)
        m.box(f"Body__domeDrip{k}", size=(w, 1.0, 1.2), at=(math.cos(t) * 2.95, math.sin(t) * 2.95, 12.3), role="snow", chamfer=0.38, rot=(30, 0, a + 90))
    # Cheminée rayée
    for k in range(5):
        m.prism(f"Body__stack{k}", radius=1.35, height=1.05, at=(0, 0, 14.0 + 1.03 * k), role="snowFlat" if k % 2 else "red", sides=8, turn=22.5)
    m.prism("Body__stackRim", radius=1.85, height=0.7, at=(0, 0, 19.0), role="gold", sides=8, turn=22.5)
    m.prism("Body__stackSnow", radius=1.6, height=0.5, at=(0, 0, 19.5), role="snow", sides=8, turn=22.5, taper=0.8)
    # Hublot de feu
    m.box("Body__hatch", size=(4.6, 1.0, 3.7), at=(0, -4.0, 4.9), role="gold", chamfer=0.7)
    m.box("BodyGlowA__fire", size=(3.4, 1.0, 2.5), at=(0, -4.25, 4.9), role="fire", chamfer=0.5)
    for k, x in enumerate((-0.95, 0, 0.95)):
        m.box(f"Body__grate{k}", size=(0.32, 0.4, 2.7), at=(x, -4.75, 4.9), role="ironDark", chamfer=0.08)
    m.box("Body__ledge", size=(4.9, 1.5, 0.6), at=(0, -4.3, 2.75), role="iron", chamfer=0.16)
    # Cadran
    for k in range(4):
        m.box(f"Body__dialRim{k}", size=(3.1, 0.7, 1.284), at=(0, -4.05 - 0.012 * k, 8.85), role="gold", rot=(0, k * 45, 0))
        m.box(f"Body__dial{k}", size=(2.5, 0.7, 1.036), at=(0, -4.2 - 0.012 * k, 8.85), role="cream", rot=(0, k * 45, 0))
    for k in range(5):
        a = math.radians(180 - k * 45)
        m.box(f"Body__tick{k}", size=(0.4, 0.2, 0.22), at=(math.cos(a) * 0.95, -4.6, 8.75 + math.sin(a) * 0.95), role="red" if k == 4 else "ironDark", rot=(0, -math.degrees(a), 0))
    m.beam("Body__needle", start=(0.15, -4.65, 8.65), end=(-0.75, -4.65, 9.3), role="redDark", width=0.28, depth=0.2, taper=0.4)
    # Flocon de givre au front du dôme
    for k in range(3):
        a = math.radians(k * 60 + 30)
        dx, dz = math.cos(a) * 1.35, math.sin(a) * 1.35
        m.beam(f"BodyGlowB__flake{k}", start=(-dx, -3.95, 11.75 - dz), end=(dx, -3.95, 11.75 + dz), role="cyan", width=0.42, depth=0.5, chamfer=0.06)
    # Tapis : la bête entre par la droite du lobby (+X), ressort de l'autre côté
    for side, s in (("In", 1), ("Out", -1)):
        m.box(f"Body__arch{side}", size=(1.5, 5.4, 5.6), at=(s * 4.5, 0, 4.9), role="goldDark", chamfer=0.5)
        m.box(f"Body__hole{side}", size=(1.5, 4.0, 4.3), at=(s * 4.65, 0, 4.9), role="ironDark", chamfer=0.4)
        for k in range(4):
            m.box(f"Body__fringe{side}{k}", size=(0.25, 0.85, 1.9), at=(s * 5.45, -1.45 + 0.97 * k, 6.1), role="snowFlat" if k % 2 else "red", chamfer=0.06)
        m.box(f"Body__belt{side}", size=(4.4, 3.8, 0.7), at=(s * 7.0, 0, 2.7), role="ironDark", chamfer=0.25)
        for k in range(4):
            m.box(f"Body__slat{side}{k}", size=(0.4, 3.5, 0.2), at=(s * (5.6 + 1.0 * k), 0, 3.1), role="iron", chamfer=0.05)
        for face, y in (("F", -2.05), ("B", 2.05)):
            m.box(f"Body__rail{side}{face}", size=(4.7, 0.5, 1.0), at=(s * 7.0, y, 2.9), role="gold", chamfer=0.16)
            m.box(f"Body__leg{side}{face}", size=(0.8, 0.8, 2.2), at=(s * 8.6, y, 1.6), role="iron", chamfer=0.16)
        # Tuyau rayé : du haut de la chaudière au socle
        pipe = [(s * 2.8, 2.6, 10.8), (s * 4.6, 2.9, 12.2), (s * 6.2, 3.0, 11.4), (s * 6.5, 3.0, 9.6), (s * 6.5, 3.0, 7.7), (s * 6.5, 3.0, 5.8), (s * 6.5, 3.0, 3.9), (s * 6.3, 3.0, 1.2)]
        for k in range(len(pipe) - 1):
            m.beam(f"Body__pipe{side}{k}", start=pipe[k], end=pipe[k + 1], role="snowFlat" if k % 2 else "red", width=1.05, depth=1.05, chamfer=0.24)
    # Levier
    m.box("Body__leverFoot", size=(1.2, 1.0, 1.0), at=(3.9, -3.6, 2.3), role="iron", chamfer=0.2)
    m.beam("Body__lever", start=(3.9, -3.7, 2.6), end=(4.6, -4.0, 5.2), role="gold", width=0.4, depth=0.4, chamfer=0.08)
    m.box("Body__leverBall", size=(1.0, 1.0, 1.0), at=(4.7, -4.05, 5.5), role="redLight", chamfer=0.33)
    # La glace : elle monte du socle et bouche le hublot et les deux tapis
    # x, y, largeur, hauteur, penche de côté (degrés), avance vers nous
    shards = [
        (-1.3, -4.9, 2.3, 6.4, -13, 0.5), (0.9, -5.0, 2.5, 5.2, 9, 0.6), (-2.9, -4.7, 1.8, 4.6, -26, 0.5), (2.7, -4.8, 1.7, 3.9, 24, 0.4),
        (-0.2, -5.5, 1.7, 3.6, -3, 0.7), (1.9, -5.4, 1.4, 2.7, 18, 0.7), (-2.0, -5.5, 1.4, 2.8, -19, 0.6),
        (-4.9, -4.3, 1.7, 5.0, -16, 0.4), (5.1, -4.2, 1.6, 4.3, 19, 0.4), (-6.2, -3.6, 1.3, 3.2, -28, 0.3), (6.3, -3.5, 1.2, 2.8, 30, 0.3),
    ]
    for k, (x, y, w, h, lean, out) in enumerate(shards):
        t = math.radians(lean)
        tip = (x + math.sin(t) * h, y - out, 0.5 + math.cos(t) * h)
        neck = tuple(a + (b - a) * 0.72 for a, b in zip((x, y, 0.5), tip))
        role = ("ice", "iceLight", "ice")[k % 3]
        m.beam(f"Ice__shard{k}", start=(x, y, 0.5), end=neck, role=role, width=w, depth=w * 0.85, chamfer=w * 0.2, taper=0.86)
        m.beam(f"Ice__tip{k}", start=neck, end=tip, role=role, width=w * 0.84, depth=w * 0.72, chamfer=w * 0.12, taper=0.12)
    for side, s in (("In", 1), ("Out", -1)):
        m.box(f"Ice__plug{side}", size=(2.4, 4.4, 3.9), at=(s * 6.0, 0, 4.7), role="ice", chamfer=0.7, rot=(0, s * 10, 6))
        m.box(f"Ice__lump{side}", size=(2.6, 3.4, 1.9), at=(s * 7.8, 0.2, 3.6), role="iceLight", chamfer=0.6, rot=(0, s * 16, -8))
        for k in range(4):
            m.beam(f"Ice__drip{side}{k}", start=(s * (5.6 + 0.95 * k), -2.35, 2.6), end=(s * (5.6 + 0.95 * k), -2.35, 1.5 - 0.35 * (k % 2)), role="iceLight", width=0.45, depth=0.4, taper=0.15)
    return m


def sell_snow():
    # Posé sur le stand de vente (toile en trois rangs, 14 studs de large) : neige, glaçons, guirlande
    m = new("SellSnow", **VILLAGE)  # noqa: F821
    m.box("Body__back", size=(14.6, 2.7, 0.9), at=(0, -1.4, 9.2), role="snow", chamfer=0.36)
    m.box("Body__mid", size=(14.4, 2.2, 0.8), at=(0, -3.5, 8.65), role="snow", chamfer=0.34)
    for k in range(8):
        x = -6.2 + 1.77 * k
        w, d = 1.9 + 0.3 * (k % 3), 1.5 + 0.5 * (k * 2 % 3)
        m.box(f"Body__lump{k}", size=(w, d, 0.75), at=(x, -4.7 - d * 0.18, 8.25), role="snow", chamfer=0.32)
    for k, (x, h) in enumerate(((-6.6, 0.9), (-5.2, 0.6), (-2.1, 0.8), (0.9, 0.55), (3.9, 0.95), (6.7, 0.7))):
        m.beam(f"Body__icicle{k}", start=(x, -7.15, 6.85), end=(x, -7.15, 6.6 - h), role="iceLight", width=0.36, depth=0.36, taper=0.15)
    points = []
    for k in range(13):
        t = k / 12
        points.append((-6.9 + 13.8 * t, -7.35, 7.5 - 0.75 * abs(math.sin(t * 3 * math.pi))))
    garland(m, "swag", points, thick=0.5)
    parcel(m, "Body__p0", (-5.4, -4.4, 3.1), 0.95, "redLight", "snowFlat", 12)
    parcel(m, "Body__p1", (5.6, -4.6, 3.1), 0.8, "greenLight", "gold", -16)
    return m


CHRISTMAS.update({  # noqa: F821
    "SantaChalet": chalet,
    "CandyLamp": lamp,
    "NorthPoleMachine": machine,
    "SellSnow": sell_snow,
})
