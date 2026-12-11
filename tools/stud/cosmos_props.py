# Props du Cosmos au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/cosmos_props.py", encoding="utf-8").read()); m = BUILDERS["MoonRock"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (roche lunaire, nuit, étoiles).
# Les props vont dans ServerStorage/Assets/Props/Cosmos, pivot au sol.

MOON, MOON_DARK, MOON_LIGHT = "#C9CED6", "#8E97A6", "#E6EAF0"
NIGHT, NIGHT_DARK = "#2A2F6A", "#141A3A"
STAR, WHITE = "#FFD23F", "#FFF8EC"
ORANGE, ORANGE_DARK, PINK, CYAN, CYAN_DARK, PURPLE, GREEN, RED, BLUE = "#FF8A3C", "#E0531A", "#FF7BD5", "#7FE3FF", "#2E9BFF", "#A24BFF", "#4CE05A", "#FF3B4E", "#2E9BFF"
STUDS = (1.0, 1.0, "stud")  # un tenon par stud, comme les blocs du décor construits par le code


def new(name):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821

    def r(c, **k):
        k.setdefault("noise", 0.03)
        k.setdefault("shade", 0.14)
        return dict(color=c, **k)

    def f(c):
        return dict(color=c, noise=0.02, shade=0.08, studs=False)

    def glow(c):
        return dict(color=c, noise=0.0, shade=0.0, studs=False)

    m.palette(
        moon=r(MOON, top=0.1), moon_dark=r(MOON_DARK), moon_light=r(MOON_LIGHT, top=0.08), crater=f(MOON_DARK),
        night=r(NIGHT), night_dark=f(NIGHT_DARK), star=glow(STAR), white=f(WHITE), glass=glow(CYAN),
        orange=r(ORANGE), orange_dark=f(ORANGE_DARK), pink=f(PINK), cyan=glow(CYAN), cyan_dark=f(CYAN_DARK),
        purple=r(PURPLE), green=glow(GREEN), red=f(RED), blue=f(BLUE), metal=r("#D8DEE9", top=0.08), metal_dark=f("#2A2D3A"),
    )
    return m


def moon_rock():
    # Rocher lunaire à cratères
    m = new("MoonRock")
    m.box("body", size=(5.6, 4.6, 3.6), at=(0, 0, 1.8), role="moon", chamfer=0.8, taper=0.85)
    m.box("bump", size=(3.0, 2.8, 2.4), at=(-2.6, 0.6, 1.2), role="moon_dark", chamfer=0.6, taper=0.8)
    m.box("top", size=(3.0, 2.6, 1.2), at=(0.4, 0, 4.0), role="moon_light", chamfer=0.4, taper=0.8)
    m.box("crater_a", size=(1.4, 0.3, 1.2), at=(0.8, -2.2, 2.0), role="crater", chamfer=0.3)
    m.box("crater_b", size=(1.2, 1.0, 0.25), at=(0.4, 0, 4.6), role="crater", chamfer=0.2)
    m.box("crater_c", size=(0.8, 0.3, 0.7), at=(-1.2, -2.05, 1.2), role="crater", chamfer=0.2)
    return m


def planet(m, r, z, body, band, ring=None, tilt=22.0, moon=None):
    # Planète en tranches (boule à facettes) sur une tige fine ; anneau fin détaché de la boule
    import math

    m.box("foot", size=(2.2, 2.0, 0.7), at=(0, 0, 0.35), role="moon_dark", chamfer=0.25, taper=0.8)
    m.box("stem", size=(0.35, 0.35, z - r * 0.9), at=(0, 0, (z - r * 0.9) / 2 + 0.3), role="metal_dark")
    h = r * 0.4
    for i, k in enumerate((0.5, 0.86, 1.0, 0.86, 0.5)):
        m.prism(f"slice{i}", radius=r * k, height=h + 0.02, at=(0, 0, z + (i - 2) * h), role=band if i in (1, 3) else body, sides=10)
    if ring:
        big, t, n = r * 1.75, math.radians(tilt), 14
        pts = [(big * math.cos(2 * math.pi * j / n), big * math.sin(2 * math.pi * j / n) * math.cos(t), z + big * math.sin(2 * math.pi * j / n) * math.sin(t)) for j in range(n)]
        for j in range(n):
            m.beam(f"ring{j}", start=pts[j], end=pts[(j + 1) % n], role=ring, width=r * 0.3, depth=0.3)
        for j, a in enumerate((0, math.pi)):  # deux attaches discrètes : l'anneau tient à la boule
            m.beam(f"tie{j}", start=(r * 0.9 * math.cos(a), 0, z), end=(big * math.cos(a), 0, z), role="metal_dark", width=0.2)
    if moon:
        m.beam("moon_arm", start=(r * 0.8, 0, z + r * 0.4), end=(r * 1.9, 0.6, z + r * 1.1), role="metal_dark", width=0.2)
        m.box("moon", size=(r * 0.6, r * 0.6, r * 0.6), at=(r * 1.9, 0.6, z + r * 1.1), role=moon, chamfer=r * 0.18)


def ringed_planet():
    # Géante orange à bandes, anneau clair
    m = new("RingedPlanet")
    planet(m, 2.4, 6.0, "orange", "orange_dark", ring="white")
    return m


def ice_planet():
    # Planète de glace bleue, anneau rose incliné dans l'autre sens
    m = new("IcePlanet")
    planet(m, 2.0, 5.2, "cyan_dark", "glass", ring="pink", tilt=-28.0)
    return m


def moon_planet():
    # Petite planète violette et sa lune
    m = new("MoonPlanet")
    planet(m, 1.8, 4.6, "purple", "pink", moon="moon_light")
    return m


def star_shards():
    # Éclats d'étoile plantés dans le sol
    m = new("StarShards")
    m.box("base", size=(3.6, 3.0, 0.7), at=(0, 0, 0.35), role="moon_dark", chamfer=0.2)
    for i, (x, y, z, s) in enumerate([(0, 0.4, 5.0, 2.2), (2.2, -0.4, 2.8, 1.4), (-2.0, -0.6, 2.2, 1.2)]):
        m.box(f"stem{i}", size=(0.3, 0.3, z), at=(x, y, z / 2), role="metal_dark")
        m.box(f"star{i}", size=(s, 0.6, s), at=(x, y, z), role="star", rot=(0, 45, 0))
        m.box(f"star_v{i}", size=(s * 0.3, 0.5, s * 2.0), at=(x, y, z), role="star")
        m.box(f"star_h{i}", size=(s * 2.0, 0.5, s * 0.3), at=(x, y, z), role="star")
        m.box(f"star_c{i}", size=(s * 0.35, 0.75, s * 0.35), at=(x, y, z), role="white", rot=(0, 45, 0))
    return m


def comet():
    # Comète tombée : noyau de glace cyan planté en biais, traînée qui remonte
    m = new("Comet")
    m.box("crater", size=(5.0, 4.4, 0.8), at=(0, 0, 0.4), role="moon_dark", chamfer=0.25, taper=1.15)
    m.box("rim", size=(3.4, 3.0, 0.5), at=(0, 0, 0.75), role="crater")
    m.box("core", size=(2.6, 2.6, 2.6), at=(0.2, 0, 1.9), role="cyan", chamfer=0.7, rot=(0, 20, 0))
    m.box("core_in", size=(1.2, 2.7, 1.2), at=(0.2, 0, 1.9), role="white", rot=(0, 20, 0))
    for i, (o, w, role) in enumerate([(0.0, 1.8, "cyan_dark"), (0.7, 1.2, "cyan"), (-0.7, 1.0, "purple")]):
        m.beam(f"tail{i}", start=(0.6, o * 0.6, 2.6), end=(4.6 + i * 0.6, o, 7.6 - i * 0.4), role=role, width=w, taper=0.25)
    return m


def alien_plant():
    # Plante d'ailleurs : tige violette, bulbes verts lumineux
    m = new("AlienPlant")
    m.box("mound", size=(3.0, 2.6, 0.7), at=(0, 0, 0.35), role="moon_dark", chamfer=0.2)
    m.beam("stem_a", start=(0, 0, 0.5), end=(0.6, 0, 3.4), role="purple", width=0.8)
    m.beam("stem_b", start=(0.6, 0, 3.2), end=(-0.4, 0.2, 5.8), role="purple", width=0.7, taper=0.8)
    m.box("bulb", size=(1.8, 1.8, 2.0), at=(-0.4, 0.2, 6.6), role="green", chamfer=0.5)
    m.box("bulb_tip", size=(0.6, 0.6, 0.8), at=(-0.4, 0.2, 7.8), role="pink", taper=0.3)
    m.beam("arm_a", start=(0.4, 0, 2.6), end=(2.4, -0.4, 3.8), role="purple", width=0.5)
    m.box("bulb_a", size=(1.1, 1.1, 1.2), at=(2.5, -0.4, 4.3), role="green", chamfer=0.3)
    m.beam("arm_b", start=(0.3, 0, 1.8), end=(-1.8, 0.4, 2.6), role="purple", width=0.5)
    m.box("bulb_b", size=(0.9, 0.9, 1.0), at=(-1.9, 0.4, 3.0), role="green", chamfer=0.25)
    return m


def antenna():
    # Balise lunaire : trépied, parabole et voyant
    m = new("MoonBeacon")
    m.box("pad", size=(4.0, 4.0, 0.5), at=(0, 0, 0.25), role="metal_dark", chamfer=0.15)
    for i, (dx, dy) in enumerate([(1.4, -1.2), (-1.4, -1.2), (0, 1.5)]):
        m.beam(f"leg{i}", start=(dx, dy, 0.4), end=(0, 0, 3.4), role="metal", width=0.4)
    m.box("mast", size=(0.6, 0.6, 3.6), at=(0, 0, 4.8), role="metal")
    m.box("dish", size=(3.4, 0.6, 3.4), at=(0, -0.5, 6.2), role="moon_light", chamfer=0.7, rot=(-25, 0, 0))
    m.box("dish_in", size=(2.2, 0.5, 2.2), at=(0, -0.75, 6.3), role="night", chamfer=0.5, rot=(-25, 0, 0))
    m.box("horn", size=(0.3, 1.4, 0.3), at=(0, -1.3, 6.6), role="metal_dark", rot=(-25, 0, 0))
    m.box("light", size=(0.7, 0.7, 0.7), at=(0, 0, 7.0), role="red", chamfer=0.15)
    m.box("panel", size=(2.6, 0.3, 1.4), at=(1.9, 0.6, 3.6), role="cyan_dark", rot=(0, -20, 0))
    m.box("panel_arm", size=(1.6, 0.3, 0.3), at=(0.9, 0.3, 3.4), role="metal_dark")
    return m


def rocket():
    # Repère : la fusée rétro sur son pas de tir, hublots, ailerons rouges, tour de lancement
    m = new("Rocket")
    m.box("pad", size=(18.0, 16.0, 1.4), at=(0, 0, 0.7), role="moon_dark", chamfer=0.3)
    m.box("pad_top", size=(13.0, 12.0, 0.8), at=(0, 0, 1.8), role="metal_dark", chamfer=0.2)
    for i in range(4):
        m.box(f"mark{i}", size=(2.0, 0.6, 0.2), at=(-4.5 + i * 3.0, -5.4, 2.25), role="star")
    z0 = 4.6
    m.prism("engine", radius=2.6, height=2.4, at=(0, 0, z0 - 1.2), role="metal_dark", sides=8, turn=22.5, taper=1.3)
    m.prism("body_a", radius=3.4, height=10.0, at=(0, 0, z0 + 5.0), role="moon_light", sides=8, turn=22.5)
    m.prism("stripe", radius=3.48, height=1.6, at=(0, 0, z0 + 8.0), role="red", sides=8, turn=22.5)
    m.prism("body_b", radius=3.4, height=6.0, at=(0, 0, z0 + 13.0), role="moon", sides=8, turn=22.5, taper=0.8)
    m.prism("nose", radius=2.7, height=6.0, at=(0, 0, z0 + 19.0), role="red", sides=8, turn=22.5, taper=0.2)
    m.box("tip", size=(0.5, 0.5, 2.4), at=(0, 0, z0 + 23.0), role="metal")
    m.box("tip_light", size=(0.9, 0.9, 0.9), at=(0, 0, z0 + 24.4), role="star", chamfer=0.2)
    for i, z in enumerate((z0 + 4.4, z0 + 12.4)):
        m.box(f"port_ring{i}", size=(2.4, 0.5, 2.4), at=(0, -3.2, z), role="metal", chamfer=0.6)
        m.box(f"port{i}", size=(1.5, 0.5, 1.5), at=(0, -3.4, z), role="glass", chamfer=0.4)
    for i, (dx, dy) in enumerate([(1, 0), (-1, 0), (0, 1), (0, -1)]):
        m.box(f"fin{i}", size=(4.2 if dx else 1.0, 4.2 if dy else 1.0, 6.6), at=(dx * 4.6, dy * 4.6, z0 + 2.2), role="red", chamfer=0.25,
              slope=(0, 0), taper=0.55)
        m.box(f"fin_foot{i}", size=(1.6, 1.6, 0.8), at=(dx * 5.8, dy * 5.8, 2.5), role="metal_dark")
    # Tour de lancement et passerelle
    for i, (dx, dy) in enumerate([(-0.9, -0.9), (0.9, -0.9), (-0.9, 0.9), (0.9, 0.9)]):
        m.box(f"tower_leg{i}", size=(0.5, 0.5, 20.0), at=(7.4 + dx, 3.0 + dy, 12.2), role="metal")
    for i in range(5):
        m.box(f"tower_ring{i}", size=(2.6, 2.6, 0.5), at=(7.4, 3.0, 5.0 + i * 4.2), role="metal_dark")
    m.box("tower_top", size=(3.2, 3.2, 0.8), at=(7.4, 3.0, 22.6), role="red", chamfer=0.15)
    m.box("tower_light", size=(0.8, 0.8, 0.9), at=(7.4, 3.0, 23.4), role="star", chamfer=0.2)
    m.beam("gangway", start=(6.2, 2.6, 17.6), end=(2.6, 1.0, 17.6), role="metal_dark", width=1.2, depth=0.4)
    # Planète et étoiles décoratives sur le pas de tir
    m.box("crate", size=(2.4, 2.4, 2.0), at=(-6.4, -4.0, 3.2), role="orange", chamfer=0.2)
    m.box("crate_b", size=(1.8, 1.8, 1.4), at=(-6.2, -1.4, 2.9), role="cyan_dark", chamfer=0.2)
    m.box("tank", size=(2.2, 2.2, 4.0), at=(-6.4, 4.4, 4.2), role="moon_light", chamfer=0.6)
    m.box("tank_cap", size=(1.2, 1.2, 0.6), at=(-6.4, 4.4, 6.4), role="metal_dark")
    return m


BUILDERS = {
    "MoonRock": moon_rock,
    "RingedPlanet": ringed_planet,
    "IcePlanet": ice_planet,
    "MoonPlanet": moon_planet,
    "StarShards": star_shards,
    "Comet": comet,
    "AlienPlant": alien_plant,
    "MoonBeacon": antenna,
    "Rocket": rocket,
}
