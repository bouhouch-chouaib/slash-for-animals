# Props du Château au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/castle_props.py", encoding="utf-8").read()); m = BUILDERS["CastleTurret"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (pierre grise, toits bleus,
# bannières rouge et or). Château de conte générique : aucun blason ni édifice existant.
# Les props vont dans ServerStorage/Assets/Props/Castle, pivot au sol.

STONE, STONE_DARK, STONE_LIGHT = "#A4ADBC", "#7C8698", "#C6CDD8"
ROOF, ROOF_DARK = "#2E6BD6", "#1F4FA8"
RED, RED_DARK, GOLD, WHITE = "#E03B3B", "#B02828", "#FFD23F", "#FFF8EC"
WOOD, WOOD_DARK = "#B39A62", "#76461C"
LEAF, LEAF_DARK, STRAW, IRON = "#4FB84A", "#3A9A3C", "#F2C14E", "#2A2D3A"
WATER = "#2E9BFF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.03)
        k.setdefault("shade", 0.14)
        return dict(color=c, **k)

    def f(c):
        return dict(color=c, noise=0.02, shade=0.08, studs=False)

    m.palette(
        stone=r(STONE, top=0.1), stone_dark=r(STONE_DARK), stone_light=r(STONE_LIGHT, top=0.1),
        roof=r(ROOF, top=0.1), roof_dark=r(ROOF_DARK), red=f(RED), red_dark=f(RED_DARK), gold=f(GOLD), white=f(WHITE),
        wood=r(WOOD, streaks=("#8F7A48", 0.3, "v")), wood_dark=r(WOOD_DARK, streaks=("#5A3414", 0.3, "v")),
        leaf=r(LEAF, top=0.14), leaf_dark=r(LEAF_DARK, top=0.1), straw=r(STRAW, top=0.1), iron=f(IRON), water=f(WATER), dark=f("#1A1C26"),
    )
    return m


def crenels(m, tag, x, y, z, w, d, role="stone_light", n=3):
    # Créneaux sur le pourtour d'un rectangle w x d posé à la hauteur z
    for i in range(n):
        dx = -w / 2 + w / (2 * n) + i * w / n
        if i % 2 == 0:
            m.box(f"cr{tag}f{i}", size=(w / n, 0.9, 1.2), at=(x + dx, y - d / 2 + 0.45, z + 0.6), role=role)
            m.box(f"cr{tag}b{i}", size=(w / n, 0.9, 1.2), at=(x + dx, y + d / 2 - 0.45, z + 0.6), role=role)
    for s in (-1, 1):
        m.box(f"cr{tag}s{s}", size=(0.9, d / 3, 1.2), at=(x + s * (w / 2 - 0.45), y, z + 0.6), role=role)


def tower(m, tag, x, y, w, h, flag=None):
    # Tour carrée : socle, fût à bandeau et meurtrière, chemin de ronde à créneaux, toit bleu pointu
    m.box(f"tw_base{tag}", size=(w + 1.0, w + 1.0, 1.6), at=(x, y, 0.8), role="stone_dark", chamfer=0.2)
    m.box(f"tw{tag}", size=(w, w, h), at=(x, y, 1.6 + h / 2), role="stone", chamfer=0.2)
    m.box(f"tw_band{tag}", size=(w + 0.3, w + 0.3, 0.7), at=(x, y, 1.6 + h * 0.55), role="stone_light")
    m.box(f"tw_slit{tag}", size=(0.6, 0.4, 2.0), at=(x, y - w / 2 - 0.05, 1.6 + h * 0.75), role="dark")
    top = 1.6 + h
    m.box(f"tw_deck{tag}", size=(w + 1.4, w + 1.4, 1.0), at=(x, y, top + 0.5), role="stone_dark", chamfer=0.15)
    crenels(m, tag, x, y, top + 1.0, w + 1.4, w + 1.4)
    m.box(f"tw_roof{tag}", size=(w, w, w * 1.3), at=(x, y, top + 1.0 + w * 0.65), role="roof", taper=0.12)
    m.box(f"tw_tip{tag}", size=(0.4, 0.4, 2.0), at=(x, y, top + 1.0 + w * 1.3 + 0.6), role="gold")
    if flag:
        m.box(f"tw_flag{tag}", size=(1.8, 0.2, 1.1), at=(x + 1.0, y, top + 1.0 + w * 1.3 + 1.1), role=flag)


def turret():
    # Tourelle de guet à créneaux, toit bleu pointu, fanion
    m = new("CastleTurret")
    tower(m, "A", 0, 0, 3.4, 6.0, flag="red")
    return m


def banner_pole():
    # Mât à bannière rouge et or
    m = new("BannerPole")
    m.box("foot", size=(1.8, 1.8, 0.8), at=(0, 0, 0.4), role="stone_dark", chamfer=0.15)
    m.box("pole", size=(0.5, 0.5, 9.0), at=(0, 0, 5.3), role="wood_dark")
    m.box("arm", size=(3.4, 0.4, 0.4), at=(0, 0, 8.6), role="wood_dark")
    m.box("tip", size=(0.9, 0.9, 1.0), at=(0, 0, 10.2), role="gold", taper=0.3)
    m.box("cloth", size=(3.0, 0.25, 4.4), at=(0, -0.1, 6.3), role="red")
    m.box("cloth_tail", size=(3.0, 0.25, 1.4), at=(0, -0.1, 3.6), role="red_dark", taper=0.3, rot=(180, 0, 0))
    m.box("stripe", size=(3.0, 0.3, 0.6), at=(0, -0.14, 7.9), role="gold")
    m.box("mark", size=(1.3, 0.3, 1.3), at=(0, -0.14, 6.0), role="gold", rot=(0, 45, 0))
    return m


def catapult():
    # Catapulte : châssis de bois à roues, bras levé, panier et boulet
    m = new("Catapult")
    for s in (-1, 1):
        m.box(f"rail{s}", size=(7.0, 0.7, 0.8), at=(0, s * 1.6, 1.4), role="wood_dark")
        for j, x in enumerate((-2.4, 2.4)):
            m.prism(f"wheel{s}{j}", radius=1.2, height=0.6, at=(x, s * 2.2, 1.2), role="wood", sides=8, rot=(90, 0, 0))
            m.box(f"hub{s}{j}", size=(0.6, 0.8, 0.6), at=(x, s * 2.2, 1.2), role="iron")
        m.beam(f"post{s}", start=(0.6, s * 1.6, 1.6), end=(0.6, s * 1.6, 5.4), role="wood", width=0.7)
        m.beam(f"brace{s}", start=(-2.6, s * 1.6, 1.6), end=(0.6, s * 1.6, 4.8), role="wood_dark", width=0.5)
    m.box("axle", size=(0.6, 4.2, 0.6), at=(0.6, 0, 5.2), role="iron")
    m.box("wheel_axle_a", size=(0.4, 4.6, 0.4), at=(-2.4, 0, 1.2), role="iron")
    m.box("wheel_axle_b", size=(0.4, 4.6, 0.4), at=(2.4, 0, 1.2), role="iron")
    m.box("cross_a", size=(0.7, 3.4, 0.7), at=(-3.0, 0, 1.4), role="wood")
    m.box("cross_b", size=(0.7, 3.4, 0.7), at=(3.0, 0, 1.4), role="wood")
    m.beam("arm", start=(-3.4, 0, 2.2), end=(3.2, 0, 7.4), role="wood", width=0.7)
    m.box("basket", size=(1.8, 1.8, 0.8), at=(3.5, 0, 7.5), role="wood_dark", chamfer=0.15, rot=(0, -38, 0))
    m.box("ball", size=(1.3, 1.3, 1.3), at=(3.2, 0, 8.4), role="stone_dark", chamfer=0.4)
    m.box("weight", size=(1.6, 1.6, 1.6), at=(-3.3, 0, 2.0), role="stone", chamfer=0.3)
    return m


def well():
    # Puits de pierre à toit de bois, seau suspendu
    m = new("CastleWell")
    m.prism("wall", radius=2.4, height=2.2, at=(0, 0, 1.1), role="stone", sides=8, turn=22.5)
    m.prism("rim", radius=2.7, height=0.6, at=(0, 0, 2.5), role="stone_light", sides=8, turn=22.5)
    m.prism("water", radius=1.7, height=0.3, at=(0, 0, 2.75), role="water", sides=8, turn=22.5)
    for s in (-1, 1):
        m.box(f"post{s}", size=(0.6, 0.6, 4.6), at=(s * 2.1, 0, 4.7), role="wood_dark")
    m.box("bar", size=(4.8, 0.5, 0.5), at=(0, 0, 6.0), role="wood")
    m.box("roof_a", size=(6.0, 4.0, 0.7), at=(0, 0, 7.2), role="roof", chamfer=0.15)
    m.box("roof_b", size=(4.4, 2.6, 0.8), at=(0, 0, 7.9), role="roof_dark", chamfer=0.15, taper=0.7)
    m.box("rope", size=(0.2, 0.2, 2.0), at=(0.4, 0, 4.9), role="white")
    m.box("bucket", size=(1.1, 1.1, 1.0), at=(0.4, 0, 3.5), role="wood", taper=1.2)
    return m


def archery_target():
    # Cible de tir à l'arc sur chevalet, botte de paille
    m = new("ArcheryTarget")
    for s in (-1, 1):
        m.beam(f"leg{s}", start=(s * 1.8, 0.8, 0), end=(s * 0.6, 0.2, 4.6), role="wood_dark", width=0.5)
    m.beam("leg_back", start=(0, 2.2, 0), end=(0, 0.3, 4.4), role="wood_dark", width=0.5)
    m.prism("straw", radius=2.4, height=1.0, at=(0, -0.2, 3.6), role="straw", sides=10, rot=(90, 0, 0))
    m.prism("ring_a", radius=1.9, height=1.1, at=(0, -0.25, 3.6), role="white", sides=10, rot=(90, 0, 0))
    m.prism("ring_b", radius=1.3, height=1.2, at=(0, -0.3, 3.6), role="red", sides=10, rot=(90, 0, 0))
    m.prism("ring_c", radius=0.6, height=1.3, at=(0, -0.35, 3.6), role="gold", sides=8, rot=(90, 0, 0))
    m.box("arrow", size=(0.2, 2.2, 0.2), at=(0.5, -1.8, 3.9), role="wood")
    m.box("fletch", size=(0.7, 0.5, 0.7), at=(0.5, -2.8, 3.9), role="red")
    m.box("bale", size=(3.0, 2.0, 1.6), at=(3.3, 0.6, 0.8), role="straw", chamfer=0.25)
    m.box("bale_tie", size=(0.4, 2.1, 1.7), at=(3.3, 0.6, 0.8), role="wood_dark")
    return m


def oak():
    # Chêne du royaume : gros tronc, houppier rond en trois étages
    m = new("RoyalOak")
    m.box("root", size=(3.4, 3.2, 1.0), at=(0, 0, 0.5), role="wood_dark", chamfer=0.3, taper=0.8)
    m.box("trunk", size=(2.2, 2.2, 6.6), at=(0, 0, 4.0), role="wood_dark", chamfer=0.25, taper=0.85)
    m.beam("branch_a", start=(0, 0, 5.4), end=(3.0, 0.4, 7.8), role="wood_dark", width=0.9, taper=0.7)
    m.beam("branch_b", start=(0, 0, 5.0), end=(-3.0, -0.4, 7.4), role="wood_dark", width=0.9, taper=0.7)
    m.box("crown", size=(10.0, 9.0, 4.4), at=(0, 0, 9.2), role="leaf", chamfer=1.5)
    m.box("crown_mid", size=(7.4, 6.6, 3.0), at=(0.3, 0, 12.4), role="leaf_dark", chamfer=1.1)
    m.box("crown_top", size=(4.4, 4.0, 2.0), at=(0, 0.2, 14.6), role="leaf", chamfer=0.7, taper=0.8)
    for i, (x, y, z, s) in enumerate([(4.8, -1.2, 8.4, 3.0), (-4.8, 1.2, 8.8, 2.8), (0.6, 4.4, 8.8, 2.8)]):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="leaf_dark" if i % 2 else "leaf", chamfer=0.6)
    return m


def weapon_rack():
    # Râtelier : deux boucliers, lances dressées (formes simples, sans blason)
    m = new("WeaponRack")
    for s in (-1, 1):
        m.box(f"post{s}", size=(0.6, 0.6, 4.0), at=(s * 2.6, 0, 2.0), role="wood_dark")
        m.box(f"foot{s}", size=(0.8, 2.2, 0.5), at=(s * 2.6, 0, 0.25), role="wood_dark")
    m.box("bar_top", size=(5.8, 0.5, 0.5), at=(0, 0, 3.6), role="wood")
    m.box("bar_low", size=(5.8, 0.5, 0.5), at=(0, 0, 1.2), role="wood")
    for i, x in enumerate((-1.6, 0, 1.6)):
        m.box(f"spear{i}", size=(0.3, 0.3, 6.4), at=(x, 0.35, 3.2), role="wood")
        m.box(f"spear_tip{i}", size=(0.6, 0.3, 1.2), at=(x, 0.35, 6.9), role="stone_light", taper=0.15)
    for i, (x, c) in enumerate([(-1.3, "red"), (1.3, "roof")]):
        m.box(f"shield{i}", size=(2.0, 0.4, 2.4), at=(x, -0.4, 2.4), role=c, chamfer=0.5)
        m.box(f"shield_rim{i}", size=(2.0, 0.45, 0.5), at=(x, -0.43, 3.2), role="gold")
        m.box(f"shield_boss{i}", size=(0.7, 0.5, 0.7), at=(x, -0.45, 2.2), role="gold", rot=(0, 45, 0))
    return m


def keep():
    # Repère : le château, donjon central, quatre tours d'angle à toits bleus, remparts, grande porte
    m = new("CastleKeep")
    m.box("mound", size=(30.0, 24.0, 1.6), at=(0, 0, 0.8), role="stone_dark", chamfer=0.4)
    m.box("wall_front", size=(22.0, 2.4, 9.0), at=(0, -8.6, 6.1), role="stone", chamfer=0.15)
    m.box("wall_back", size=(22.0, 2.4, 9.0), at=(0, 8.6, 6.1), role="stone", chamfer=0.15)
    for s in (-1, 1):
        m.box(f"wall_side{s}", size=(2.4, 15.0, 9.0), at=(s * 11.0, 0, 6.1), role="stone_dark", chamfer=0.15)
    for i in range(-4, 5):
        if i % 2 == 0 and abs(i) > 1:
            m.box(f"merlon_f{i}", size=(2.0, 2.4, 1.3), at=(i * 2.2, -8.6, 11.2), role="stone_light")
            m.box(f"merlon_b{i}", size=(2.0, 2.4, 1.3), at=(i * 2.2, 8.6, 11.2), role="stone_light")
    # Porte et sa herse
    m.box("gate_frame", size=(7.0, 3.2, 10.6), at=(0, -9.0, 6.9), role="stone_light", chamfer=0.2)
    m.box("gate", size=(4.2, 0.6, 6.6), at=(0, -10.6, 4.9), role="wood_dark", chamfer=0.6)
    for i, x in enumerate((-1.4, 0, 1.4)):
        m.box(f"gate_bar{i}", size=(0.3, 0.3, 6.0), at=(x, -10.95, 4.8), role="iron")
    m.box("gate_band", size=(4.2, 0.3, 0.5), at=(0, -10.95, 5.6), role="iron")
    m.box("gate_top", size=(8.0, 3.6, 1.2), at=(0, -9.0, 12.8), role="stone_dark", chamfer=0.15)
    for i, x in enumerate((-3.0, 0, 3.0)):
        m.box(f"gate_merlon{i}", size=(1.6, 3.6, 1.2), at=(x, -9.0, 14.0), role="stone_light")
    m.box("bridge", size=(5.0, 4.0, 0.6), at=(0, -12.4, 1.3), role="wood")
    for s in (-1, 1):
        m.box(f"banner{s}", size=(1.8, 0.3, 5.0), at=(s * 5.4, -9.9, 8.4), role="red")
        m.box(f"banner_mark{s}", size=(0.9, 0.35, 0.9), at=(s * 5.4, -9.95, 9.2), role="gold", rot=(0, 45, 0))
    # Tours d'angle
    for i, (x, y) in enumerate([(-11.0, -8.6), (11.0, -8.6), (-11.0, 8.6), (11.0, 8.6)]):
        tower(m, f"C{i}", x, y, 4.6, 12.0 + (2.0 if y > 0 else 0), flag=("red" if i % 2 == 0 else None))
    # Donjon
    m.box("keep", size=(10.0, 8.0, 17.0), at=(0, 2.0, 10.1), role="stone_light", chamfer=0.2)
    m.box("keep_band", size=(10.3, 8.3, 0.9), at=(0, 2.0, 12.0), role="stone")
    for i, x in enumerate((-2.4, 2.4)):
        m.box(f"keep_win{i}", size=(1.2, 0.4, 2.6), at=(x, -2.05, 15.0), role="dark", chamfer=0.5)
    m.box("keep_deck", size=(11.4, 9.4, 1.0), at=(0, 2.0, 19.1), role="stone_dark", chamfer=0.15)
    crenels(m, "K", 0, 2.0, 19.6, 11.4, 9.4, n=5)
    m.box("keep_roof", size=(8.0, 6.0, 7.0), at=(0, 2.0, 23.1), role="roof", taper=0.1)
    m.box("keep_tip", size=(0.5, 0.5, 3.0), at=(0, 2.0, 27.6), role="gold")
    m.box("keep_flag", size=(2.8, 0.25, 1.6), at=(1.5, 2.0, 28.2), role="red")
    return m


BUILDERS = {
    "CastleTurret": turret,
    "BannerPole": banner_pole,
    "Catapult": catapult,
    "CastleWell": well,
    "ArcheryTarget": archery_target,
    "RoyalOak": oak,
    "WeaponRack": weapon_rack,
    "CastleKeep": keep,
}
