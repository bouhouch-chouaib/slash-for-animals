# Props de la Toundra au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/tundra_props.py", encoding="utf-8").read()); m = BUILDERS["SnowPine"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (neige, glace, sapins).
# Les props vont dans ServerStorage/Assets/Props/Tundra, pivot au sol.
# `Aurora` est un modèle à part : le constructeur le pose au-dessus du repère, translucide.

import math

SNOW, SNOW_DARK = "#EAF4FF", "#D6E8FA"
ICE, ICE_DARK, ICE_LIGHT = "#9FD3F5", "#6FB4E6", "#CDEBFF"
PINE, PINE_DARK = "#2F6B4F", "#24553E"
ROCK, ROCK_DARK = "#C9CED6", "#8E97A6"
WOOD_DARK, WARM_WHITE = "#76461C", "#FFF8EC"
GREEN, PURPLE, BLUE = "#4CE05A", "#A24BFF", "#2E9BFF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    return ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821


def roles(m):
    m.palette(
        snow=dict(color=SNOW, noise=0.02, shade=0.12, top=0.06),
        snow_dark=dict(color=SNOW_DARK, noise=0.02, shade=0.12, top=0.06),
        ice=dict(color=ICE, noise=0.025, shade=0.16, top=0.14, studs=False),
        ice_dark=dict(color=ICE_DARK, noise=0.025, shade=0.14, studs=False),
        ice_light=dict(color=ICE_LIGHT, noise=0.02, shade=0.1, studs=False),
        pine=dict(color=PINE, noise=0.025, shade=0.14, top=0.12),
        pine_dark=dict(color=PINE_DARK, noise=0.025, shade=0.14, top=0.1),
        trunk=dict(color=WOOD_DARK, noise=0.03, shade=0.15, streaks=("#5A3414", 0.3, "v")),
        rock=dict(color=ROCK, noise=0.03, shade=0.18, top=0.12),
        rock_dark=dict(color=ROCK_DARK, noise=0.03, shade=0.16, top=0.1),
    )


def snow_pine():
    # Sapin enneigé : quatre étages de branches qui rétrécissent, une coiffe de neige sur chacun
    m = new("SnowPine")
    roles(m)
    m.box("trunk", size=(1.6, 1.6, 3.4), at=(0, 0, 1.7), role="trunk", taper=0.85, chamfer=0.15)
    tiers = [(8.4, 2.8, 2.6), (6.8, 2.6, 5.2), (5.0, 2.6, 7.7), (3.2, 2.4, 10.1)]
    for i, (w, h, z) in enumerate(tiers):
        m.box(f"tier{i}", size=(w, w, h), at=(0, 0, z + h / 2), role="pine" if i % 2 else "pine_dark", taper=0.55, chamfer=0.35)
        top = w * 0.62
        m.box(f"snow{i}", size=(top, top, 0.6), at=(0.15 * (1 if i % 2 else -1), 0.1, z + h + 0.05), role="snow", chamfer=0.2)
        # Paquets de neige sur le bord des branches
        for j, a in enumerate((35 + i * 50, 170 + i * 40, 290 + i * 30)):
            r = w * 0.42
            m.box(f"clump{i}{j}", size=(1.3, 1.1, 0.6), at=(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r, z + h * 0.42),
                  role="snow_dark", chamfer=0.18)
    m.box("tip", size=(1.2, 1.2, 1.8), at=(0, 0, 13.2), role="pine", taper=0.3, chamfer=0.15)
    m.box("tip_snow", size=(0.8, 0.8, 0.5), at=(0, 0, 14.1), role="snow", chamfer=0.15)
    return m


def ice_spikes():
    # Stalagmites de glace : pointes penchées de hauteurs inégales sur un socle de neige
    m = new("IceSpikes")
    roles(m)
    m.box("base", size=(5.0, 4.0, 0.6), at=(0, 0, 0.3), role="snow", chamfer=0.2)
    spikes = [(0.0, 0.2, 6.4, 1.8, (0.5, 0.2), "ice"), (-1.6, -0.5, 4.2, 1.4, (-0.7, -0.2), "ice_dark"),
              (1.5, -0.7, 3.4, 1.3, (0.8, -0.3), "ice_light"), (0.8, 1.2, 2.6, 1.1, (0.4, 0.6), "ice_dark"),
              (-0.9, 1.2, 1.9, 0.9, (-0.4, 0.5), "ice")]
    for i, (x, y, h, w, (lx, ly), role) in enumerate(spikes):
        m.beam(f"spike{i}", start=(x, y, 0.4), end=(x + lx, y + ly, h), role=role, width=w, taper=0.15)
    return m


def igloo():
    # Igloo : dôme de blocs de neige en gradins, tunnel d'entrée sombre, petite cheminée
    m = new("Igloo")
    roles(m)
    m.palette(dark=dict(color="#2A2D3A", noise=0.02, studs=False))
    m.prism("ring0", radius=4.6, height=1.8, at=(0, 0, 0.9), role="snow", sides=8, turn=22.5)
    m.prism("ring1", radius=4.1, height=1.6, at=(0, 0, 2.5), role="snow_dark", sides=8, turn=22.5, taper=0.92)
    m.prism("ring2", radius=3.3, height=1.3, at=(0, 0, 3.9), role="snow", sides=8, turn=22.5, taper=0.85)
    m.prism("ring3", radius=2.2, height=0.9, at=(0, 0, 4.95), role="snow_dark", sides=8, turn=22.5, taper=0.7)
    m.box("cap", size=(1.6, 1.6, 0.5), at=(0, 0, 5.6), role="snow", chamfer=0.15)
    # Tunnel d'entrée, côté couloir
    m.box("tunnel", size=(3.4, 3.0, 2.8), at=(0, -4.8, 1.4), role="snow", chamfer=0.4)
    m.box("tunnel_top", size=(2.4, 2.8, 0.6), at=(0, -4.8, 2.95), role="snow_dark", chamfer=0.2)
    m.box("door", size=(1.8, 0.3, 2.0), at=(0, -6.3, 1.0), role="dark")
    m.box("drift_a", size=(2.6, 2.0, 0.9), at=(3.9, -2.6, 0.45), role="snow_dark", chamfer=0.3)
    m.box("drift_b", size=(2.0, 1.8, 0.7), at=(-4.0, -2.2, 0.35), role="snow_dark", chamfer=0.25)
    for i, (x, y, z) in enumerate([(2.6, -3.35, 1.2), (-2.9, -3.1, 2.2), (3.5, -2.3, 2.6)]):
        m.box(f"ice{i}", size=(0.9, 0.5, 0.7), at=(x, y, z), role="ice", chamfer=0.1)
    return m


def snow_rock():
    # Rocher gris coiffé de neige, un glaçon sur le flanc
    m = new("SnowRock")
    roles(m)
    m.box("big", size=(4.8, 4.0, 3.2), at=(0, 0, 1.6), role="rock_dark", chamfer=0.45, taper=(0.82, 0.85))
    m.box("mid", size=(2.8, 2.6, 1.8), at=(3.0, 0.8, 0.9), role="rock", chamfer=0.3, taper=0.8)
    m.box("small", size=(1.8, 1.6, 1.1), at=(-2.8, -1.2, 0.55), role="rock", chamfer=0.25, taper=0.85)
    m.box("snow_big", size=(3.6, 3.0, 0.7), at=(0, 0, 3.4), role="snow", chamfer=0.25)
    m.box("snow_drip", size=(1.2, 0.6, 1.0), at=(0.8, -1.5, 2.8), role="snow")
    m.box("snow_mid", size=(2.0, 1.8, 0.5), at=(3.0, 0.8, 1.95), role="snow", chamfer=0.18)
    m.box("snow_small", size=(1.3, 1.1, 0.4), at=(-2.8, -1.2, 1.25), role="snow", chamfer=0.12)
    m.beam("icicle_a", start=(-0.9, -1.75, 2.6), end=(-0.9, -1.8, 1.2), role="ice", width=0.45, taper=0.2)
    m.beam("icicle_b", start=(-0.3, -1.75, 2.6), end=(-0.3, -1.8, 1.7), role="ice_light", width=0.4, taper=0.2)
    return m


def snowman():
    # Bonhomme de neige : trois boules, carotte, bras en branches, écharpe rouge
    m = new("Snowman")
    roles(m)
    m.palette(
        nose=dict(color="#FF6A2B", noise=0.02, studs=False),
        coal=dict(color="#2A2D3A", noise=0.02, studs=False),
        scarf=dict(color="#FF3B4E", noise=0.02, shade=0.1, studs=False),
    )
    m.box("drift", size=(4.2, 3.8, 0.5), at=(0, 0, 0.25), role="snow_dark", chamfer=0.2)
    m.box("bottom", size=(3.0, 3.0, 2.6), at=(0, 0, 1.6), role="snow", chamfer=0.7)
    m.box("middle", size=(2.2, 2.2, 2.0), at=(0, 0, 3.7), role="snow", chamfer=0.55)
    m.box("scarf", size=(2.0, 2.0, 0.5), at=(0, 0, 4.75), role="scarf", chamfer=0.12)
    m.box("scarf_end", size=(0.5, 0.35, 1.3), at=(0.6, -1.05, 4.2), role="scarf")
    m.box("head", size=(1.7, 1.7, 1.6), at=(0, 0, 5.7), role="snow", chamfer=0.45)
    m.beam("nose", start=(0, -0.8, 5.7), end=(0, -1.7, 5.6), role="nose", width=0.4, taper=0.25)
    for s in (-1, 1):
        m.box(f"eye{s}", size=(0.3, 0.2, 0.3), at=(s * 0.4, -0.9, 6.05), role="coal")
        m.beam(f"arm{s}", start=(s * 1.0, 0, 3.9), end=(s * 2.6, -0.2, 5.0), role="trunk", width=0.35, taper=0.6)
        m.beam(f"twig{s}", start=(s * 2.1, -0.15, 4.65), end=(s * 2.5, -0.1, 4.2), role="trunk", width=0.25, taper=0.5)
    for i, z in enumerate((3.2, 3.8, 4.3)):
        m.box(f"button{i}", size=(0.3, 0.2, 0.3), at=(0, -1.15, z), role="coal")
    return m


def frozen_peak():
    # Repère de la Toundra : un pic de glace géant, grappe de cristaux penchés autour d'une aiguille
    # centrale, et à son pied un petit lac gelé aux reflets clairs. Regarde le couloir (-Y).
    m = new("FrozenPeak")
    roles(m)
    m.box("mound", size=(15.0, 12.0, 1.6), at=(0, 1.0, 0.8), role="snow", chamfer=0.6)
    m.box("mound_top", size=(10.0, 8.0, 1.2), at=(0, 1.4, 2.0), role="snow_dark", chamfer=0.5)
    crystals = [(0.0, 1.5, 24.0, 4.4, (0.6, 0.2), "ice"), (-3.6, 0.8, 16.0, 3.4, (-2.4, -0.4), "ice_dark"),
                (3.4, 1.0, 18.5, 3.6, (2.0, -0.2), "ice_light"), (1.0, 4.0, 14.0, 3.0, (0.8, 1.6), "ice_dark"),
                (-1.6, 3.6, 11.0, 2.6, (-1.2, 1.8), "ice"), (-5.4, -0.8, 8.5, 2.2, (-3.0, -1.2), "ice_light"),
                (5.6, -0.4, 9.5, 2.4, (3.2, -1.0), "ice_dark"), (1.6, -1.8, 7.0, 2.0, (1.0, -1.8), "ice"),
                (-1.8, -1.6, 5.5, 1.8, (-1.2, -1.6), "ice_light")]
    for i, (x, y, h, w, (lx, ly), role) in enumerate(crystals):
        m.beam(f"crystal{i}", start=(x, y, 1.6), end=(x + lx, y + ly, h), role=role, width=w, taper=0.12)
    for i, (x, y, s) in enumerate([(-6.6, 3.0, 2.2), (6.4, 3.4, 2.0), (0.0, 6.4, 1.8)]):
        m.box(f"drift{i}", size=(s * 1.6, s * 1.3, s * 0.6), at=(x, y, 1.6 + s * 0.3), role="snow", chamfer=0.3)
    # Lac gelé devant le pic
    px, py = 0.5, -9.5
    m.box("lake_rim", size=(14.0, 8.0, 0.6), at=(px, py, 0.3), role="snow_dark", chamfer=0.25)
    m.box("lake", size=(12.0, 6.2, 0.3), at=(px, py, 0.6), role="ice", chamfer=0.05)
    m.box("lake_shine_a", size=(4.4, 0.5, 0.15), at=(px - 1.6, py + 0.9, 0.78), role="ice_light", rot=(0, 0, 18))
    m.box("lake_shine_b", size=(3.0, 0.4, 0.15), at=(px + 2.2, py - 1.1, 0.78), role="ice_light", rot=(0, 0, 18))
    m.box("lake_crack", size=(2.6, 0.25, 0.12), at=(px + 0.6, py + 0.1, 0.77), role="ice_dark", rot=(0, 0, -30))
    for i, (dx, dy, s) in enumerate([(-7.0, 2.8, 1.8), (6.8, 3.0, 1.5), (7.0, -3.0, 1.6), (-6.4, -3.4, 1.3)]):
        m.box(f"bank{i}", size=(s, s, s * 0.7), at=(px + dx, py + dy, s * 0.35), role="snow", chamfer=0.25, taper=0.8)
    return m


def aurora():
    # Aurore : trois rubans ondulés en marches, vert, bleu et violet, qui flottent au-dessus du pic.
    # Modèle centré sur son milieu, posé translucide par le constructeur.
    m = new("Aurora")
    m.palette(
        green=dict(color=GREEN, noise=0.02, studs=False),
        blue=dict(color=BLUE, noise=0.02, studs=False),
        purple=dict(color=PURPLE, noise=0.02, studs=False),
    )
    bands = [("green", 0.0, 0.0, 9.0, 0.0), ("blue", 3.0, 3.5, 7.0, 1.2), ("purple", -3.0, 6.5, 5.5, 2.4)]
    for name, y, z, height, phase in bands:
        for i in range(12):
            x = -27.5 + i * 5.0
            wave = math.sin(i * 0.75 + phase)
            m.box(f"{name}{i}", size=(5.2, 1.4, height + wave * 1.5), at=(x, y + wave * 1.4, z + 12 + math.cos(i * 0.5 + phase) * 1.6),
                  role=name)
    return m


BUILDERS = {
    "SnowPine": snow_pine,
    "IceSpikes": ice_spikes,
    "Igloo": igloo,
    "SnowRock": snow_rock,
    "Snowman": snowman,
    "FrozenPeak": frozen_peak,
    "Aurora": aurora,
}
