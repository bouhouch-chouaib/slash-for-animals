# Props de la Ville néon au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/neon_props.py", encoding="utf-8").read()); m = BUILDERS["NeonTower"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (béton bleu nuit, tubes cyan,
# magenta et jaune). Ville futuriste générique : aucune marque, aucun texte, aucun film ni jeu existant.
# Les props vont dans ServerStorage/Assets/Props/NeonCity, pivot au sol.

import math
import random

WALL, WALL_DARK, WALL_LIGHT, INK = "#3A4670", "#252E50", "#5A689A", "#12162A"
CYAN, MAGENTA, YELLOW, GREEN, VIOLET, ORANGE = "#2FF3FF", "#FF3FB4", "#FFE04A", "#5BFF8A", "#9A5BFF", "#FF8A3C"
CHROME, WHITE, LIT = "#C8D4E8", "#FFFFFF", "#FFE9A8"
LILAC, TEAL = "#6E5FB0", "#2E6E8A"  # façades des variantes d'immeuble
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.02)
        k.setdefault("shade", 0.12)
        return dict(color=c, **k)

    def f(c):  # tubes et écrans : couleur pure, presque sans ombrage
        return dict(color=c, noise=0.0, shade=0.02, studs=False)

    m.palette(
        wall=r(WALL, top=0.1), wall_dark=r(WALL_DARK), wall_light=r(WALL_LIGHT, top=0.08), lilac=r(LILAC, top=0.08), teal=r(TEAL, top=0.08), chrome=r(CHROME, top=0.06), chrome_f=f(CHROME),
        ink=f(INK), dark_f=f(WALL_DARK), cyan=f(CYAN), magenta=f(MAGENTA), yellow=f(YELLOW), green=f(GREEN), violet=f(VIOLET), orange=f(ORANGE),
        white=f(WHITE), lit=f(LIT), leaf_a=r(CYAN, top=0.08), leaf_b=r(VIOLET, top=0.08), leaf_c=r(MAGENTA, top=0.08),
    )
    return m


def windows(m, tag, w, d, z0, rows, at=(0, 0), step=1.7, size=(0.9, 1.0), margin=1.0, seed=1, skip_front=()):
    # Fenêtres sur les quatre faces d'un immeuble : la plupart allumées, quelques-unes éteintes ou colorées
    rng = random.Random(seed)
    roles = ["lit"] * 5 + ["cyan"] * 2 + ["magenta"] + ["ink"] * 3
    for face in range(4):
        span, dist = (w, d / 2) if face % 2 == 0 else (d, w / 2)
        n = max(1, int((span - 2 * margin) // step) + 1)
        for row in range(rows):
            if face == 0 and row in skip_front:
                continue
            for c in range(n):
                u = (c - (n - 1) / 2) * step
                x, y = ((u, -dist), (dist, u), (-u, dist), (-dist, -u))[face]
                box = (size[0], 0.36, size[1]) if face % 2 == 0 else (0.36, size[0], size[1])
                m.box(f"win{tag}{face}{row}{c}", size=box, at=(at[0] + x, at[1] + y, z0 + row * step), role=rng.choice(roles))


def edges(m, tag, w, d, z0, z1, role, at=(0, 0), t=0.45):
    # Tubes néon sur les quatre arêtes
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(f"tube{tag}{sx}{sy}", size=(t, t, z1 - z0), at=(at[0] + sx * w / 2, at[1] + sy * d / 2, (z0 + z1) / 2), role=role)


def band(m, tag, w, d, z, role, at=(0, 0), h=0.45):
    # Anneau néon qui fait le tour d'un étage
    m.box(f"band{tag}", size=(w + 0.5, d + 0.5, h), at=(at[0], at[1], z), role=role)


def paw(m, tag, x, y, z, s, role, depth=0.5):
    # Patte d'animal, l'emblème du jeu, face à -Y
    m.prism(f"pad{tag}", radius=1.25 * s, height=depth, at=(x, y, z - 0.55 * s), role=role, sides=8, rot=(90, 0, 0))
    for i, (dx, dz) in enumerate([(-1.6, 0.6), (-0.6, 1.5), (0.6, 1.5), (1.6, 0.6)]):
        m.prism(f"toe{tag}{i}", radius=0.55 * s, height=depth, at=(x + dx * s, y, z + dz * s), role=role, sides=8, rot=(90, 0, 0))


def ring(m, tag, x, y, z, rad, width, role, n=12, upright=True):
    # Anneau de tubes, debout face à -Y ou couché
    pts = []
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        pts.append((x + rad * math.cos(a), y, z + rad * math.sin(a)) if upright else (x + rad * math.cos(a), y + rad * math.sin(a), z))
    for i in range(n):
        m.beam(f"ring{tag}{i}", start=pts[i], end=pts[(i + 1) % n], role=role, width=width)


def floors(m, tag, w, d, z0, rows, role, at=(0, 0), step=2.2, h=1.0):
    # Fenêtres en bandeaux : une ligne allumée continue par étage, sur les quatre faces
    for i in range(rows):
        m.box(f"floor{tag}{i}", size=(w + 0.24, d + 0.24, h), at=(at[0], at[1], z0 + i * step), role=role)


def piers(m, tag, w, d, z0, z1, role, at=(0, 0), t=1.1):
    # Piliers d'angle : ils coupent les bandeaux et donnent une arête nette
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box(f"pier{tag}{sx}{sy}", size=(t, t, z1 - z0), at=(at[0] + sx * (w / 2 - t / 2 + 0.25), at[1] + sy * (d / 2 - t / 2 + 0.25), (z0 + z1) / 2), role=role)


def tower():
    # Variante cyan : tour élancée à un retrait, couronne lumineuse et antenne
    m = new("NeonTower")
    m.box("base", size=(8.6, 7.8, 1.2), at=(0, 0, 0.6), role="wall_light", chamfer=0.2)
    m.box("body", size=(7.0, 6.2, 13.0), at=(0, 0, 7.6), role="wall")
    floors(m, "A", 7.0, 6.2, 5.4, 4, "lit")
    piers(m, "A", 7.0, 6.2, 1.2, 14.1, "wall_dark")
    band(m, "A", 7.2, 6.4, 14.2, "cyan", h=0.6)
    m.box("upper", size=(5.0, 4.4, 5.6), at=(0, 0, 17.2), role="wall_dark")
    floors(m, "B", 5.0, 4.4, 16.4, 2, "lit")
    piers(m, "B", 5.0, 4.4, 14.5, 20.0, "wall", t=0.8)
    band(m, "B", 5.2, 4.6, 20.1, "cyan", h=0.6)
    m.box("roof", size=(3.0, 2.6, 1.0), at=(0, 0, 20.8), role="wall_light", chamfer=0.2)
    m.box("mast", size=(0.5, 0.5, 4.0), at=(0, 0, 23.2), role="chrome_f")
    m.box("mast_light", size=(1.0, 1.0, 1.0), at=(0, 0, 25.4), role="cyan", chamfer=0.25)
    m.box("door", size=(2.4, 0.5, 2.4), at=(0, -3.15, 2.4), role="lit")
    m.box("awning", size=(3.6, 1.4, 0.4), at=(0, -3.5, 3.8), role="cyan")
    return m


def tower_twin():
    # Variante magenta : deux lames de hauteurs différentes, façade lilas, trait lumineux entre les deux
    m = new("NeonTowerTwin")
    m.box("base", size=(10.4, 7.6, 1.2), at=(0, 0, 0.6), role="wall_light", chamfer=0.2)
    m.box("slab_a", size=(4.6, 6.0, 17.0), at=(-2.4, 0, 9.6), role="lilac")
    m.box("slab_b", size=(4.0, 5.2, 11.0), at=(2.4, 0, 6.6), role="wall_dark")
    floors(m, "A", 4.6, 6.0, 5.6, 5, "lit", at=(-2.4, 0), step=2.4)
    piers(m, "A", 4.6, 6.0, 1.2, 18.0, "lilac", at=(-2.4, 0), t=0.9)
    floors(m, "B", 4.0, 5.2, 4.4, 3, "lit", at=(2.4, 0), step=2.4)
    piers(m, "B", 4.0, 5.2, 1.2, 12.0, "wall_dark", at=(2.4, 0), t=0.9)
    m.box("line", size=(0.6, 6.8, 16.4), at=(0.2, 0, 9.4), role="magenta")
    band(m, "A", 4.8, 6.2, 18.2, "magenta", at=(-2.4, 0), h=0.6)
    band(m, "B", 4.2, 5.4, 12.2, "magenta", at=(2.4, 0), h=0.6)
    m.box("garden", size=(3.2, 4.2, 1.0), at=(2.5, 0, 12.9), role="leaf_a", chamfer=0.3)
    m.box("tank", size=(2.4, 2.8, 1.6), at=(-2.4, 0.4, 19.2), role="wall_light", chamfer=0.25)
    m.box("door", size=(2.0, 0.5, 2.4), at=(-2.4, -3.05, 2.4), role="lit")
    m.box("awning", size=(3.2, 1.4, 0.4), at=(-2.4, -3.4, 3.8), role="magenta")
    return m


def tower_round():
    # Variante jaune : petite tour octogonale bleu canard, anneaux lumineux, piste d'atterrissage sur le toit
    m = new("NeonTowerRound")
    m.prism("base", radius=5.0, height=1.2, at=(0, 0, 0.6), role="wall_light", sides=8, turn=22.5)
    m.prism("body", radius=4.0, height=10.4, at=(0, 0, 6.2), role="teal", sides=8, turn=22.5)
    for i in range(3):
        m.prism(f"glass{i}", radius=4.16, height=1.1, at=(0, 0, 5.4 + i * 2.4), role="lit", sides=8, turn=22.5)
    m.prism("ring", radius=4.5, height=0.6, at=(0, 0, 11.6), role="yellow", sides=8, turn=22.5)
    m.prism("pad", radius=4.8, height=0.8, at=(0, 0, 12.2), role="wall_dark", sides=8, turn=22.5)
    m.prism("pad_mark", radius=3.2, height=0.3, at=(0, 0, 12.7), role="yellow", sides=8, turn=22.5)
    m.prism("pad_in", radius=2.5, height=0.3, at=(0, 0, 12.8), role="wall_dark", sides=8, turn=22.5)
    m.box("pad_dot", size=(1.6, 1.6, 0.3), at=(0, 0, 12.95), role="yellow")
    m.box("door", size=(2.2, 0.8, 2.4), at=(0, -3.7, 2.4), role="lit")
    m.box("awning", size=(3.2, 1.6, 0.4), at=(0, -4.0, 3.8), role="yellow")
    return m


def noodle_shop():
    # Échoppe de rue : comptoir éclairé, auvent rayé, bol fumant en néon sur le toit
    m = new("NoodleShop")
    m.box("floor", size=(10.0, 7.6, 0.6), at=(0, 0, 0.3), role="wall_light", chamfer=0.15)
    m.box("back", size=(8.6, 3.2, 5.6), at=(0, 1.6, 3.4), role="wall")
    for s in (-1, 1):
        m.box(f"side{s}", size=(0.9, 5.4, 5.6), at=(s * 3.9, 0.5, 3.4), role="wall_dark")
        m.box(f"tube{s}", size=(0.4, 0.4, 5.4), at=(s * 4.1, -2.3, 3.3), role="cyan")
    m.box("glow", size=(6.8, 0.3, 2.6), at=(0, -0.1, 4.2), role="lit")
    for i, c in enumerate(("orange", "green", "magenta", "cyan", "yellow")):
        m.box(f"jar{i}", size=(0.7, 0.7, 1.0), at=(-2.4 + i * 1.2, -0.5, 3.4), role=c, chamfer=0.15)
    m.box("shelf", size=(6.9, 1.0, 0.3), at=(0, -0.5, 2.8), role="chrome_f")
    m.box("counter", size=(6.9, 1.4, 2.0), at=(0, -1.7, 1.6), role="wall_light")
    m.box("counter_top", size=(7.0, 1.8, 0.3), at=(0, -1.8, 2.7), role="magenta")
    for i in range(3):
        m.box(f"stool{i}", size=(0.4, 0.4, 1.1), at=(-2.2 + i * 2.2, -3.1, 1.1), role="chrome_f")
        m.prism(f"seat{i}", radius=0.7, height=0.4, at=(-2.2 + i * 2.2, -3.1, 1.8), role="yellow", sides=8)
    for i in range(8):
        m.box(f"awn{i}", size=(1.18, 2.6, 0.4), at=(-4.1 + i * 1.17, -2.2, 5.7), role="magenta" if i % 2 == 0 else "white", rot=(14, 0, 0))
    m.box("roof", size=(9.4, 5.6, 0.8), at=(0, 0.6, 6.5), role="wall_dark", chamfer=0.15)
    # Enseigne : bol, nouilles, baguettes, vapeur
    m.box("post", size=(4.8, 0.5, 0.6), at=(0, 0, 7.1), role="chrome_f")
    m.box("bowl", size=(4.4, 0.7, 1.4), at=(0, 0, 8.0), role="cyan", taper=1.35)
    m.box("bowl_rim", size=(6.2, 0.9, 0.45), at=(0, 0, 8.85), role="white")
    for i in range(4):
        m.box(f"noodle{i}", size=(0.8, 0.7, 0.8), at=(-1.8 + i * 1.2, 0, 9.4), role="yellow", chamfer=0.2)
    for s in (0, 1):
        m.beam(f"stick{s}", start=(0.9 + s * 0.8, -0.1, 9.2), end=(2.9 + s * 0.8, -0.1, 12.2), role="orange", width=0.35)
    for i, (x, h) in enumerate([(-2.0, 1.6), (-0.9, 2.3), (0.1, 1.5)]):
        m.box(f"steam{i}", size=(0.4, 0.5, h), at=(x, 0, 9.6 + h / 2), role="white")
    return m


def holo_tree():
    # Arbre-hologramme : bac blanc lumineux, tronc-câble, feuillage en plateaux cyan, violet et magenta
    m = new("HoloTree")
    m.prism("pot", radius=2.5, height=1.6, at=(0, 0, 0.8), role="chrome", sides=8, turn=22.5)
    m.prism("pot_glow", radius=2.65, height=0.4, at=(0, 0, 1.2), role="cyan", sides=8, turn=22.5)
    m.prism("soil", radius=2.0, height=0.4, at=(0, 0, 1.7), role="ink", sides=8, turn=22.5)
    m.box("trunk", size=(1.2, 1.2, 5.6), at=(0, 0, 4.4), role="wall_dark")
    for i in range(3):
        m.box(f"vein{i}", size=(1.4, 1.4, 0.35), at=(0, 0, 3.0 + i * 1.4), role="magenta")
    m.beam("arm_a", start=(0, 0, 5.4), end=(2.8, 0.2, 7.4), role="wall_dark", width=0.7)
    m.beam("arm_b", start=(0, 0, 4.8), end=(-2.7, -0.2, 6.9), role="wall_dark", width=0.7)
    m.box("puff_a", size=(6.6, 6.0, 2.2), at=(0, 0, 8.2), role="leaf_a", chamfer=0.7)
    m.box("puff_b", size=(5.0, 4.6, 2.0), at=(0.2, 0, 10.2), role="leaf_b", chamfer=0.6)
    m.box("puff_c", size=(3.0, 2.8, 1.8), at=(0, 0, 12.0), role="leaf_c", chamfer=0.5)
    m.box("lump_a", size=(2.8, 2.6, 1.9), at=(3.4, 0.2, 7.8), role="leaf_b", chamfer=0.5)
    m.box("lump_b", size=(2.6, 2.4, 1.8), at=(-3.3, -0.2, 7.3), role="leaf_c", chamfer=0.5)
    for i, (x, y, z) in enumerate([(-2.0, -3.1, 8.4), (1.6, -3.1, 8.0), (1.2, -2.4, 10.4), (-1.0, -2.4, 10.0), (3.4, -1.2, 7.9), (0.2, -1.5, 12.1)]):
        m.box(f"pixel{i}", size=(0.7, 0.5, 0.7), at=(x, y, z), role="white" if i % 2 else "yellow")
    return m


def lamp():
    # Lampadaire : mât à anneaux, crosse double, ampoules cyan et magenta
    m = new("NeonLamp")
    m.prism("foot", radius=1.5, height=0.8, at=(0, 0, 0.4), role="wall_dark", sides=8, turn=22.5)
    m.prism("foot_glow", radius=1.2, height=0.3, at=(0, 0, 0.95), role="cyan", sides=8, turn=22.5)
    m.box("pole", size=(0.8, 0.8, 9.4), at=(0, 0, 5.6), role="wall_light")
    for i in range(3):
        m.box(f"cuff{i}", size=(1.1, 1.1, 0.35), at=(0, 0, 3.0 + i * 2.4), role="magenta" if i % 2 else "cyan")
    for s, c in ((-1, "cyan"), (1, "magenta")):
        m.beam(f"arm{s}", start=(0, 0, 9.8), end=(s * 2.2, 0, 11.2), role="wall_light", width=0.6)
        m.beam(f"arm2{s}", start=(s * 2.0, 0, 11.1), end=(s * 3.6, 0, 10.8), role="wall_light", width=0.6)
        m.box(f"shade{s}", size=(2.4, 1.6, 0.6), at=(s * 3.6, 0, 10.5), role="wall_dark", chamfer=0.15)
        m.box(f"bulb{s}", size=(2.0, 1.3, 0.7), at=(s * 3.6, 0, 9.95), role=c, chamfer=0.2)
    m.box("finial", size=(0.9, 0.9, 0.9), at=(0, 0, 10.6), role="yellow", chamfer=0.25)
    return m


def vending():
    # Distributeur : vitrine de canettes colorées, boutons, trappe
    m = new("VendingMachine")
    m.box("slab", size=(5.6, 4.0, 0.5), at=(0, 0, 0.25), role="wall_light", chamfer=0.12)
    m.box("body", size=(4.6, 3.0, 7.0), at=(0, 0.1, 4.0), role="leaf_c")
    m.box("head", size=(4.8, 3.2, 1.9), at=(0, 0.1, 8.3), role="white", chamfer=0.15)
    paw(m, "H", 0, -1.6, 8.25, 0.34, "magenta", depth=0.3)
    m.box("glass", size=(3.0, 0.3, 4.2), at=(-0.5, -1.45, 4.8), role="ink")
    cans = ("cyan", "yellow", "green", "orange", "white", "violet", "magenta")
    for row in range(3):
        m.box(f"shelf{row}", size=(2.8, 0.4, 0.2), at=(-0.5, -1.6, 3.1 + row * 1.35), role="chrome_f")
        for c in range(3):
            m.box(f"can{row}{c}", size=(0.6, 0.35, 0.85), at=(-1.4 + c * 0.9, -1.7, 3.6 + row * 1.35), role=cans[(row * 3 + c) % 7])
    for i, c in enumerate(("green", "yellow", "cyan")):
        m.box(f"button{i}", size=(0.6, 0.3, 0.5), at=(1.6, -1.45, 5.8 - i * 0.8), role=c)
    m.box("slot", size=(0.6, 0.3, 0.9), at=(1.6, -1.45, 3.3), role="ink")
    m.box("flap", size=(3.0, 0.3, 1.0), at=(-0.5, -1.45, 1.6), role="ink")
    m.box("can_out", size=(1.0, 0.6, 0.6), at=(0.2, -1.7, 1.45), role="cyan", chamfer=0.12)
    return m


def hover_car():
    # Voiture volante sur son plot de recharge, coussins lumineux
    m = new("HoverCar")
    m.prism("pad", radius=4.6, height=0.6, at=(0, 0, 0.3), role="wall_dark", sides=8, turn=22.5)
    m.prism("pad_glow", radius=3.6, height=0.3, at=(0, 0, 0.7), role="cyan", sides=8, turn=22.5)
    m.prism("pad_in", radius=2.9, height=0.3, at=(0, 0, 0.8), role="wall", sides=8, turn=22.5)
    m.prism("beam_up", radius=1.3, height=1.8, at=(0, 0, 1.6), role="cyan", sides=8, taper=1.3)
    # Caisse : bas de caisse, capot plongeant, coffre, habitacle vitré à montants
    m.box("hull", size=(10.0, 4.4, 1.3), at=(0, 0, 3.1), role="leaf_c", chamfer=0.3)
    m.box("skirt", size=(9.0, 4.6, 0.4), at=(0, 0, 2.5), role="ink")
    m.box("hood", size=(3.2, 4.0, 0.7), at=(-3.1, 0, 3.9), role="leaf_c", chamfer=0.2, rot=(0, -7, 0))
    m.box("trunk", size=(2.4, 4.0, 0.8), at=(3.5, 0, 4.0), role="leaf_c", chamfer=0.2)
    m.box("cabin", size=(4.8, 3.6, 1.8), at=(0.3, 0, 4.6), role="cyan", taper=0.72)
    m.box("roof", size=(3.5, 2.8, 0.4), at=(0.3, 0, 5.6), role="leaf_c", chamfer=0.1)
    for s in (-1, 1):
        m.box(f"pillar{s}", size=(0.4, 0.5, 1.8), at=(0.5, s * 1.58, 4.6), role="ink", rot=(s * 15, 0, 0))
        m.box(f"light{s}", size=(0.4, 1.1, 0.6), at=(-5.0, s * 1.3, 3.2), role="yellow")
        m.box(f"tail{s}", size=(0.4, 1.3, 0.5), at=(5.0, s * 1.2, 3.3), role="orange")
        m.box(f"wing_leg{s}", size=(0.6, 0.4, 1.2), at=(4.0, s * 1.5, 4.8), role="ink")
        m.box(f"stripe{s}", size=(7.6, 0.3, 0.35), at=(0, s * 2.2, 3.2), role="white")
        # Roues couchées : coussins d'air lumineux sous des passages de roue sombres
        for i, x in enumerate((-3.0, 3.0)):
            m.prism(f"wheel{s}{i}", radius=1.25, height=0.8, at=(x, s * 2.0, 2.4), role="ink", sides=8, turn=22.5)
            m.prism(f"jet{s}{i}", radius=0.95, height=0.5, at=(x, s * 2.0, 1.9), role="cyan", sides=8, turn=22.5)
    m.box("grille", size=(0.4, 1.4, 0.4), at=(-5.0, 0, 3.0), role="ink")
    m.box("wing", size=(1.4, 4.8, 0.35), at=(4.1, 0, 5.5), role="yellow")
    return m


def arcade():
    # Borne d'arcade : écran à patte, manette, boutons, fronton lumineux
    m = new("ArcadeCabinet")
    m.box("slab", size=(5.0, 5.0, 0.5), at=(0, 0, 0.25), role="wall_light", chamfer=0.12)
    m.box("base", size=(3.8, 3.4, 3.4), at=(0, 0.2, 2.2), role="leaf_b")
    m.box("desk", size=(4.0, 2.2, 0.8), at=(0, -1.0, 4.0), role="wall_dark", rot=(14, 0, 0))
    m.box("tower", size=(3.8, 2.4, 4.6), at=(0, 0.7, 5.8), role="leaf_b")
    m.box("screen_frame", size=(3.4, 0.4, 2.9), at=(0, -0.6, 5.9), role="ink")
    m.box("screen", size=(2.9, 0.3, 2.4), at=(0, -0.75, 5.9), role="green")
    paw(m, "S", 0, -0.95, 5.85, 0.55, "ink", depth=0.25)
    m.box("marquee", size=(4.0, 3.0, 1.2), at=(0, 0.4, 8.5), role="yellow", chamfer=0.15)
    for i, c in enumerate(("magenta", "cyan", "magenta")):
        m.box(f"mark{i}", size=(0.7, 0.3, 0.6), at=(-1.1 + i * 1.1, -1.2, 8.5), role=c)
    m.box("joy", size=(0.25, 0.25, 0.9), at=(-1.1, -1.3, 4.7), role="chrome_f")
    m.box("joy_ball", size=(0.6, 0.6, 0.6), at=(-1.1, -1.3, 5.2), role="magenta", chamfer=0.15)
    for i, c in enumerate(("cyan", "yellow", "green")):
        m.box(f"btn{i}", size=(0.5, 0.5, 0.4), at=(0.2 + i * 0.65, -1.3, 4.45), role=c)
    m.box("coin", size=(1.2, 0.3, 1.2), at=(0, -1.6, 2.0), role="ink")
    for s in (-1, 1):
        m.box(f"coin_slot{s}", size=(0.25, 0.3, 0.6), at=(s * 0.3, -1.75, 2.0), role="orange")
        m.box(f"trim{s}", size=(0.35, 0.35, 7.6), at=(s * 1.95, 1.9, 4.6), role="cyan")
    return m


def arrow_sign():
    # Panneau fléché : trois chevrons qui pointent vers le fond du couloir
    m = new("ArrowSign")
    m.box("foot", size=(3.4, 2.6, 0.7), at=(0, 0, 0.35), role="wall_dark", chamfer=0.2)
    for s in (-1, 1):
        m.box(f"leg{s}", size=(0.6, 0.6, 4.4), at=(s * 1.1, 0, 2.8), role="wall_light")
    m.box("panel", size=(8.0, 0.9, 4.2), at=(0, 0, 6.8), role="ink", chamfer=0.2)
    for s in (-1, 1):
        m.box(f"rim_h{s}", size=(8.4, 1.1, 0.4), at=(0, 0, 6.8 + s * 2.1), role="magenta")
        m.box(f"rim_v{s}", size=(0.4, 1.1, 4.6), at=(s * 4.1, 0, 6.8), role="magenta")
    for f in (-1, 1):  # lisible des deux côtés
        for i, c in enumerate(("cyan", "yellow", "cyan")):
            x = -2.4 + i * 2.2
            for s in (-1, 1):
                m.beam(f"chev{f}{i}{s}", start=(x, f * 0.55, 6.8 + s * 1.2), end=(x + 1.2, f * 0.55, 6.8), role=c, width=0.5)
    return m


def mega_tower():
    # Repère : la tour centrale à étages, deux tours reliées par des passerelles, grand écran à patte, anneau au sommet
    m = new("MegaTower")
    m.box("plaza", size=(34.0, 22.0, 1.4), at=(0, 0, 0.7), role="wall_light", chamfer=0.3)
    m.box("plaza_glow", size=(32.0, 20.0, 0.5), at=(0, 0, 1.5), role="cyan")
    m.box("plaza_top", size=(31.0, 19.0, 0.6), at=(0, 0, 1.6), role="wall", chamfer=0.15)
    # Tour centrale
    tiers = [(13.0, 11.0, 1.8, 15.0, "wall", "cyan"), (10.0, 8.6, 16.8, 9.0, "wall_dark", "magenta"), (7.0, 6.0, 25.8, 6.0, "wall", "cyan")]
    for i, (w, d, z, h, role, tube) in enumerate(tiers):
        m.box(f"tier{i}", size=(w, d, h), at=(0, 0, z + h / 2), role=role)
        edges(m, f"T{i}", w, d, z, z + h, tube, t=0.7)
        band(m, f"T{i}", w, d, z + h - 0.1, tube, h=0.7)
    windows(m, "T1", 10.0, 8.6, 18.6, 3, step=2.3, size=(1.3, 1.4), margin=1.6, seed=5)
    windows(m, "T2", 7.0, 6.0, 27.4, 2, step=2.2, size=(1.2, 1.3), margin=1.3, seed=6)
    # Grand écran sur la face avant, fenêtres derrière et sur les côtés
    windows(m, "T0", 13.0, 11.0, 4.6, 5, step=2.4, size=(1.4, 1.4), margin=1.8, seed=4, skip_front=(0, 1, 2, 3, 4))
    m.box("screen_frame", size=(11.0, 0.8, 9.4), at=(0, -5.7, 10.8), role="ink", chamfer=0.2)
    m.box("screen", size=(9.8, 0.4, 8.2), at=(0, -6.15, 10.8), role="violet")
    paw(m, "S", 0, -6.4, 10.5, 2.0, "yellow", depth=0.5)
    m.box("gate", size=(5.0, 0.8, 3.4), at=(0, -5.6, 3.5), role="lit")
    for i in (-1, 0, 1):
        m.box(f"gate_bar{i}", size=(0.35, 1.0, 3.4), at=(i * 1.6, -5.65, 3.5), role="ink")
    m.box("gate_top", size=(6.4, 2.0, 0.6), at=(0, -6.2, 5.4), role="magenta")
    # Tours latérales et passerelles
    for s, h, tube, seed in ((-1, 20.0, "magenta", 11), (1, 15.5, "yellow", 12)):
        x = s * 11.8
        m.box(f"side{s}", size=(6.4, 7.0, h), at=(x, 1.0, 1.8 + h / 2), role="wall_dark" if s < 0 else "wall_light")
        windows(m, f"S{s}", 6.4, 7.0, 4.8, int((h - 4) // 2.2), at=(x, 1.0), step=2.2, size=(1.2, 1.3), margin=1.2, seed=seed)
        edges(m, f"S{s}", 6.4, 7.0, 1.8, 1.8 + h, tube, at=(x, 1.0), t=0.6)
        band(m, f"S{s}", 6.4, 7.0, 1.8 + h, tube, at=(x, 1.0), h=0.7)
        m.box(f"cap{s}", size=(4.0, 4.4, 1.6), at=(x, 1.0, 2.6 + h), role="wall_light", chamfer=0.25)
        m.box(f"mast{s}", size=(0.6, 0.6, 5.0), at=(x, 1.0, 5.6 + h), role="chrome_f")
        m.box(f"mast_l{s}", size=(1.2, 1.2, 1.2), at=(x, 1.0, 8.4 + h), role=tube, chamfer=0.3)
        m.box(f"bridge{s}", size=(3.4, 3.0, 2.0), at=(s * 7.4, 1.0, 13.0), role="chrome")
        m.box(f"bridge_l{s}", size=(3.4, 3.2, 0.5), at=(s * 7.4, 1.0, 13.1), role="cyan")
    # Sommet : socle, anneau debout et flèche
    m.box("crown", size=(4.4, 4.0, 1.8), at=(0, 0, 32.6), role="chrome", chamfer=0.35)
    ring(m, "H", 0, 0, 37.6, 4.4, 0.9, "magenta", n=14)
    m.box("spire", size=(0.9, 0.9, 12.4), at=(0, 0, 39.0), role="chrome_f", taper=0.4)
    m.box("spire_core", size=(2.4, 2.4, 2.4), at=(0, 0, 37.6), role="cyan", chamfer=0.6)
    # Arbres et bornes de la place
    for i, (x, y) in enumerate([(-9.0, -7.4), (9.0, -7.4)]):
        m.box(f"pot{i}", size=(2.6, 2.6, 1.2), at=(x, y, 2.4), role="chrome", chamfer=0.2)
        m.box(f"trunk{i}", size=(0.7, 0.7, 2.4), at=(x, y, 4.0), role="ink")
        m.box(f"leaf{i}", size=(3.4, 3.2, 2.4), at=(x, y, 6.0), role="leaf_a" if i else "leaf_c", chamfer=0.7)
        m.box(f"leaf_t{i}", size=(2.0, 1.9, 1.4), at=(x, y, 7.7), role="leaf_b", chamfer=0.45)
    return m


BUILDERS = {
    "NeonTower": tower,
    "NeonTowerTwin": tower_twin,
    "NeonTowerRound": tower_round,
    "NoodleShop": noodle_shop,
    "HoloTree": holo_tree,
    "NeonLamp": lamp,
    "VendingMachine": vending,
    "HoverCar": hover_car,
    "ArcadeCabinet": arcade,
    "ArrowSign": arrow_sign,
    "MegaTower": mega_tower,
}
