# Props du Royaume des ombres au kit stud de Ropilot (doc 03 §1 « Matière », §3 et §5).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/shadow_props.py", encoding="utf-8").read()); m = BUILDERS["ShadowTree"]()
# Unités : studs, +Z en haut, z = 0 au sol. Couleurs : palette du doc 03 (pierre d'ombre, violet, cyan).
# Les props vont dans ServerStorage/Assets/Props/ShadowRealm, pivot au sol. Ambiance mystérieuse,
# jamais macabre : pas d'os ni de tombes.

STONE, STONE_DARK, STONE_LIGHT = "#4A3A6A", "#33264D", "#6A5A8E"
BARK, BARK_DARK = "#2A2038", "#1C1528"
VIOLET, VIOLET_DARK, MAGENTA = "#A24BFF", "#7A2FD6", "#FF4FD8"
CYAN, CYAN_LIGHT = "#3FE8D0", "#B8FFF2"
MIST, WHITE, GOLD = "#8E7FBF", "#FFF8EC", "#FFD23F"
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
        stone=r(STONE, top=0.1), stone_dark=r(STONE_DARK), stone_light=r(STONE_LIGHT, top=0.1),
        bark=r(BARK, streaks=(BARK_DARK, 0.3, "v")), bark_dark=r(BARK_DARK),
        violet=glow(VIOLET), violet_dark=f(VIOLET_DARK), magenta=glow(MAGENTA), leaf=r(VIOLET_DARK, top=0.12), leaf_light=r(VIOLET, top=0.1),
        cyan=glow(CYAN), cyan_light=glow(CYAN_LIGHT), mist=f(MIST), white=f(WHITE), gold=f(GOLD), iron=f("#1C1528"),
    )
    return m


def shadow_tree():
    # Arbre d'ombre : tronc noir tordu, feuillage violet, fruits lumineux
    m = new("ShadowTree")
    m.box("root", size=(3.4, 3.0, 1.0), at=(0, 0, 0.5), role="bark_dark", chamfer=0.3, taper=0.8)
    m.beam("trunk_a", start=(0, 0, 0.8), end=(0.8, 0, 5.0), role="bark", width=2.0, taper=0.85)
    m.beam("trunk_b", start=(0.8, 0, 4.6), end=(-0.4, 0.2, 9.0), role="bark", width=1.6, taper=0.8)
    m.beam("branch_a", start=(0.4, 0, 6.6), end=(4.0, 0.6, 9.6), role="bark_dark", width=0.9, taper=0.6)
    m.beam("branch_b", start=(-0.2, 0.1, 7.6), end=(-3.8, -0.6, 10.2), role="bark_dark", width=0.9, taper=0.6)
    m.box("crown", size=(8.4, 7.2, 3.2), at=(0, 0, 11.0), role="leaf", chamfer=1.1)
    m.box("crown_top", size=(5.0, 4.4, 2.2), at=(-0.4, 0, 13.3), role="leaf_light", chamfer=0.8, taper=0.8)
    for i, (x, y, z, s) in enumerate([(4.2, -0.8, 9.9, 2.6), (-4.2, 0.8, 10.4, 2.6), (0.4, 3.4, 10.4, 2.4)]):
        m.box(f"lump{i}", size=(s, s, s * 0.8), at=(x, y, z), role="leaf_light" if i % 2 else "leaf", chamfer=0.5)
    for i, (x, y) in enumerate([(2.6, -2.6), (-2.2, -3.0), (-3.4, 2.4), (3.0, 2.6)]):
        m.box(f"stem{i}", size=(0.2, 0.2, 1.4), at=(x, y, 8.9), role="bark_dark")
        m.box(f"fruit{i}", size=(0.8, 0.8, 0.9), at=(x, y, 7.9), role="cyan" if i % 2 else "magenta", chamfer=0.2)
    return m


def shadow_crystal():
    # Gerbe de cristaux violets sur un socle de pierre d'ombre
    m = new("ShadowCrystal")
    m.box("base", size=(4.4, 3.8, 1.2), at=(0, 0, 0.6), role="stone_dark", chamfer=0.3, taper=0.85)
    for i, (x, y, h, w, tilt) in enumerate([(0, 0, 6.4, 1.8, 2), (1.4, 0.3, 4.2, 1.3, 18), (-1.3, -0.2, 3.6, 1.2, -20), (0.3, 1.0, 2.8, 1.0, 6)]):
        m.box(f"shard{i}", size=(w, w, h), at=(x, y, 1.0 + h / 2), role=("violet", "violet_dark", "violet_dark", "magenta")[i], taper=0.15, rot=(0, tilt, 0))
    m.box("spark", size=(0.7, 0.3, 0.7), at=(0.1, -0.6, 5.0), role="white", rot=(0, 45, 0))
    return m


def rune_stone():
    # Pierre levée gravée de runes qui luisent (signes simples : traits et losanges)
    m = new("RuneStone")
    m.box("foot", size=(4.0, 3.0, 1.0), at=(0, 0, 0.5), role="stone_dark", chamfer=0.25)
    m.box("stone", size=(3.0, 2.0, 7.0), at=(0, 0, 4.4), role="stone", chamfer=0.4, taper=0.8)
    m.box("cap", size=(2.0, 1.6, 0.8), at=(0, 0, 8.2), role="stone_light", chamfer=0.25, taper=0.7)
    m.box("rune_a", size=(1.5, 0.5, 0.4), at=(0, -0.92, 6.6), role="cyan")
    m.box("rune_b", size=(1.0, 0.5, 1.0), at=(0, -0.98, 5.2), role="cyan", rot=(0, 45, 0))
    m.box("rune_c", size=(0.5, 0.5, 0.5), at=(0, -1.06, 3.7), role="cyan_light", rot=(0, 45, 0))
    m.box("rune_d", size=(1.6, 0.5, 0.4), at=(0, -1.1, 2.2), role="cyan")
    m.box("chip", size=(1.4, 1.2, 0.9), at=(2.4, -0.8, 0.45), role="stone_light", chamfer=0.25, rot=(0, 0, 25))
    return m


def ghost_lantern():
    # Lanterne du royaume : potence de fer, cage et flamme cyan
    m = new("GhostLantern")
    m.box("foot", size=(1.8, 1.8, 0.8), at=(0, 0, 0.4), role="stone_dark", chamfer=0.2)
    m.box("post", size=(0.6, 0.6, 7.0), at=(0, 0, 4.3), role="iron")
    m.box("arm", size=(2.6, 0.5, 0.5), at=(1.0, 0, 7.6), role="iron")
    m.box("hook", size=(0.3, 0.3, 1.0), at=(2.0, 0, 6.9), role="iron")
    m.box("lamp_top", size=(1.6, 1.6, 0.4), at=(2.0, 0, 6.3), role="iron", chamfer=0.1)
    m.box("flame", size=(1.1, 1.1, 1.6), at=(2.0, 0, 5.4), role="cyan", chamfer=0.25, taper=0.6)
    m.box("flame_core", size=(0.5, 1.2, 0.8), at=(2.0, 0, 5.2), role="cyan_light")
    m.box("lamp_bot", size=(1.6, 1.6, 0.4), at=(2.0, 0, 4.5), role="iron", chamfer=0.1)
    m.box("tip", size=(0.9, 0.9, 0.9), at=(0, 0, 8.2), role="violet_dark", taper=0.3)
    return m


def glow_mushrooms():
    # Champignons lumineux : trois chapeaux violets à pois cyan
    m = new("GlowMushrooms")
    for i, (x, y, h, w) in enumerate([(0, 0, 3.4, 3.6), (2.0, -0.8, 1.8, 2.2), (-1.8, 0.8, 1.2, 1.8)]):
        m.box(f"stem{i}", size=(w * 0.3, w * 0.3, h), at=(x, y, h / 2), role="mist")
        m.box(f"cap{i}", size=(w, w, w * 0.4), at=(x, y, h + w * 0.15), role="violet_dark" if i != 1 else "leaf_light", chamfer=w * 0.14, taper=0.75)
        m.box(f"dot{i}", size=(w * 0.22, w * 0.22, 0.2), at=(x + w * 0.18, y - w * 0.15, h + w * 0.36), role="cyan")
        m.box(f"dot_b{i}", size=(w * 0.16, w * 0.16, 0.2), at=(x - w * 0.2, y + w * 0.1, h + w * 0.36), role="cyan_light")
    return m


def thorn_arch():
    # Ronces d'ombre : tiges noires arquées, épines violettes
    m = new("Thorns")
    pts = [(-3.2, 0, 0.0), (-2.4, 0.2, 3.2), (-0.4, 0, 4.8), (1.8, -0.2, 3.6), (3.0, 0, 0.0)]
    for i in range(len(pts) - 1):
        m.beam(f"stem{i}", start=pts[i], end=pts[i + 1], role="bark", width=0.9)
    m.beam("stem_b", start=(-1.2, 0.9, 0.0), end=(-0.6, 0.1, 4.4), role="bark_dark", width=0.7, taper=0.6)
    for i, (x, y, z, tilt) in enumerate([(-2.9, 0.1, 2.0, -50), (-1.4, 0.1, 4.6, -20), (0.8, -0.1, 4.8, 20), (2.6, -0.1, 2.4, 55), (-0.9, 0.5, 2.2, -30)]):
        m.box(f"thorn{i}", size=(0.5, 0.5, 1.4), at=(x, y, z + 0.4), role="violet_dark", taper=0.1, rot=(0, tilt, 0))
    m.box("bud", size=(0.9, 0.9, 0.9), at=(-0.4, 0, 5.5), role="magenta", chamfer=0.25)
    return m


def shadow_gate():
    # Repère : le grand portail d'ombre, anneau de pierre hérissé autour d'un disque violet qui luit
    m = new("ShadowGate")
    m.box("dais_a", size=(22.0, 12.0, 1.6), at=(0, 0, 0.8), role="stone_dark", chamfer=0.3)
    m.box("dais_b", size=(17.0, 9.0, 1.4), at=(0, 0, 2.3), role="stone", chamfer=0.3)
    m.box("stairs", size=(7.0, 4.0, 1.5), at=(0, -6.4, 0.75), role="stone_light", chamfer=0.2, slope=(0, -1.2))
    import math
    cz, R = 13.9, 9.5
    n = 14
    for i in range(n):
        a = math.radians(i * 360 / n)
        x, z = math.cos(a) * R, cz + math.sin(a) * R
        m.box(f"ring{i}", size=(4.8, 3.4, 3.4), at=(x, 0, z), role=("stone", "stone_light", "stone_dark")[i % 3], chamfer=0.4, rot=(0, -math.degrees(a) + 90, 0))
        if i % 2 == 0 and math.sin(a) > -0.6:
            xo, zo = math.cos(a) * (R + 3.2), cz + math.sin(a) * (R + 3.2)
            m.box(f"spike{i}", size=(1.4, 1.4, 4.4), at=(xo, 0, zo), role="violet_dark", taper=0.12, rot=(0, -math.degrees(a) + 90, 0))
        if i % 2 == 1:
            m.box(f"rune{i}", size=(0.9, 0.4, 0.9), at=(x, -1.75, z), role="cyan", rot=(0, 45, 0))
    m.prism("disc", radius=8.2, height=0.8, at=(0, 0, cz), role="violet", sides=14, rot=(90, 0, 0))
    m.prism("disc_mid", radius=5.4, height=1.1, at=(0, 0, cz), role="violet_dark", sides=10, rot=(90, 0, 0))
    m.prism("disc_core", radius=2.6, height=1.4, at=(0, 0, cz), role="magenta", sides=8, rot=(90, 0, 0))
    m.box("star", size=(1.4, 1.6, 1.4), at=(0, 0, cz), role="white", rot=(0, 45, 0))
    for s in (-1, 1):
        m.box(f"pylon{s}", size=(3.0, 3.0, 9.0), at=(s * 11.8, 0, 4.5), role="stone", chamfer=0.4, taper=0.75)
        m.box(f"pylon_cap{s}", size=(2.0, 2.0, 0.8), at=(s * 11.8, 0, 9.3), role="iron")
        m.box(f"pylon_flame{s}", size=(1.4, 1.4, 2.4), at=(s * 11.8, 0, 10.8), role="cyan", chamfer=0.3, taper=0.4)
        m.box(f"crystal{s}", size=(1.8, 1.8, 5.0), at=(s * 8.6, -3.6, 5.2), role="violet", taper=0.15, rot=(0, s * 12, 0))
    return m


BUILDERS = {
    "ShadowTree": shadow_tree,
    "ShadowCrystal": shadow_crystal,
    "RuneStone": rune_stone,
    "GhostLantern": ghost_lantern,
    "GlowMushrooms": glow_mushrooms,
    "Thorns": thorn_arch,
    "ShadowGate": shadow_gate,
}
