# Arches-portails des biomes au kit stud de Ropilot (doc 03 §5 « Transition entre biomes »).
# Une arche par biome, au thème du biome dans lequel on ENTRE. Elle enjambe le couloir (70 studs).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python) :
#   exec(open(r"<dépôt>/tools/stud/arch_props.py", encoding="utf-8").read()); m = BUILDERS["ArchSavanna"]()
# Unités : studs, +Z en haut, z = 0 au sol du couloir, x = travers du couloir. La face -Y regarde le hub :
# c'est elle qui porte le panneau du nom (plaque sombre, le texte est posé par le code).
# Les arches vont dans ServerStorage/Assets/Props/<Biome>, pivot au sol, au milieu du couloir.

HALF, PILLAR, CLEAR, BEAM, DEPTH = 35.0, 6.0, 34.0, 8.0, 4.5  # demi-largeur, pilier, passage, poutre
PX = HALF - PILLAR / 2  # axe d'un pilier
TOP = CLEAR + BEAM
SIGN_W, SIGN_H = 30.0, 5.5
STUDS = (1.0, 1.0, "stud")
INK, WARM_WHITE, WOOD, WOOD_DARK = "#0B0E1A", "#FFF8EC", "#B39A62", "#76461C"


def new(name, **roles):
    m = ropilot.model(name, px=8, studs=STUDS, symmetric=False, reset=True)  # noqa: F821
    roles.setdefault("sign", dict(color="#3A2A1C", noise=0.02, shade=0.08, studs=False))
    roles.setdefault("sign_edge", dict(color=WOOD_DARK, noise=0.03, shade=0.12, studs=False))
    m.palette(**roles)
    return m


def sign(m, edge="sign_edge", back=None):
    if back:  # poutre ronde : un dos plat relie la plaque au rondin
        m.box("sign_back", size=(SIGN_W + 1.0, DEPTH / 2 + 0.6, SIGN_H), at=(0, -DEPTH / 4 - 0.2, CLEAR + BEAM / 2), role=back)
    # Plaque du nom, au milieu de la poutre, face au hub
    m.box("sign_frame", size=(SIGN_W + 1.6, 0.6, SIGN_H + 1.6), at=(0, -DEPTH / 2 - 0.25, CLEAR + BEAM / 2), role=edge, chamfer=0.15)
    m.box("sign", size=(SIGN_W, 0.5, SIGN_H), at=(0, -DEPTH / 2 - 0.55, CLEAR + BEAM / 2), role="sign")


def block_pillar(m, tag, s, roles, rows=6, w=PILLAR, d=DEPTH, jitter=0.35):
    # Pilier en assises de blocs légèrement décalées
    h = CLEAR / rows
    for i in range(rows):
        dx = jitter * (1 if i % 2 else -1) * 0.5
        m.box(f"p{tag}{i}", size=(w + (0.5 if i % 2 == 0 else 0), d + (0.5 if i % 2 == 0 else 0), h + 0.04),
              at=(s * PX + dx * s, 0, h * i + h / 2), role=roles[i % len(roles)], chamfer=0.25)


def beam(m, role, extra=0.0, d=DEPTH):
    m.box("beam", size=(HALF * 2 + extra, d, BEAM), at=(0, 0, CLEAR + BEAM / 2), role=role, chamfer=0.3)


def r(color, **kw):
    kw.setdefault("noise", 0.03)
    kw.setdefault("shade", 0.14)
    return dict(color=color, **kw)


def flat(color, **kw):
    return dict(color=color, noise=0.02, shade=0.1, studs=False, **kw)


def savanna():
    # Portail de village : faisceaux de troncs liés à la corde, poutres de rondins, toit de chaume, défenses
    m = new("ArchSavanna", wood=r(WOOD, streaks=("#8F7A48", 0.3, "v")), wood_dark=r(WOOD_DARK, streaks=("#5A3414", 0.3, "v")),
            straw=r("#F7D98B", top=0.1), gold=r("#F2C14E", top=0.1), rope=flat("#E6B03E"), ochre=flat("#C9783A"),
            ochre_dark=flat("#A85F2A"), bone=flat(WARM_WHITE), blue=flat("#2E9BFF"))
    for s in (-1, 1):
        for i, (dx, dy, h) in enumerate([(-1.7, 0.6, CLEAR + 3), (1.7, 0.6, CLEAR + 1), (0, -1.0, CLEAR + 5)]):
            m.prism(f"pole{s}{i}", radius=1.5, height=h, at=(s * PX + dx, dy, h / 2), role="wood_dark" if i == 2 else "wood", sides=8, turn=22.5)
        for j, z in enumerate((5.0, 17.0, 29.0)):
            m.box(f"rope{s}{j}", size=(6.6, 4.6, 1.0), at=(s * PX, -0.1, z), role="rope", chamfer=0.2)
        m.box(f"foot{s}", size=(8.0, 6.0, 1.6), at=(s * PX, 0, 0.8), role="ochre_dark", chamfer=0.3)
        m.box(f"shield{s}", size=(4.2, 0.6, 5.6), at=(s * PX, -2.6, 22.0), role="ochre", chamfer=0.6)
        m.box(f"shield_mark{s}", size=(1.6, 0.4, 1.6), at=(s * PX, -3.0, 22.0), role="blue", rot=(0, 45, 0))
        m.beam(f"tusk{s}", start=(s * 30.0, -0.4, TOP + 1.6), end=(s * 38.5, -0.4, TOP + 9.5), role="bone", width=1.5, taper=0.35)
    for i, z in enumerate((CLEAR + 2.0, CLEAR + 6.0)):
        m.prism(f"log{i}", radius=2.0, height=HALF * 2 + 3 - i * 2, at=(0, 0, z), role="wood" if i else "wood_dark", sides=8, rot=(0, 90, 0))
    m.box("thatch_a", size=(HALF * 2 + 8, 8.0, 2.0), at=(0, 0, TOP + 0.5), role="straw", chamfer=0.4)
    m.box("thatch_b", size=(HALF * 2 + 2, 6.0, 2.0), at=(0, 0, TOP + 2.3), role="gold", chamfer=0.4)
    m.box("thatch_c", size=(HALF * 2 - 6, 3.6, 1.8), at=(0, 0, TOP + 4.0), role="straw", chamfer=0.4)
    for i in range(-8, 9):
        m.box(f"fringe{i}", size=(2.2, 0.5, 1.6 + (i % 3) * 0.5), at=(i * 4.4, -3.7, TOP - 0.6 - (i % 3) * 0.25), role="gold" if i % 2 else "straw")
    sign(m, back="wood_dark")
    return m


def jungle():
    # Portail de la jungle : piliers de roche moussue, poutre-tronc, lianes qui pendent, grandes feuilles, fleurs
    m = new("ArchJungle", rock=r("#4E6B4A", top=0.12), rock_dark=r("#3E5A44"), moss=r("#6BEA4F", top=0.12), trunk=r(WOOD_DARK, streaks=("#5A3414", 0.3, "h")),
            leaf=r("#33AA3E", top=0.14), leaf_light=r("#3FBF4A", top=0.14), vine=flat("#2E8B57"), red=flat("#FF3B4E"), yellow=flat("#FFD23F"))
    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["rock", "rock_dark", "rock"], rows=5, jitter=0.8)
        m.box(f"moss_cap{s}", size=(5.0, 3.4, 0.5), at=(s * (PX - 0.6), -0.8, 6.9), role="moss", chamfer=0.15)
        m.box(f"boulder{s}", size=(5.0, 4.4, 3.4), at=(s * (PX - 4.6), -1.2, 1.7), role="rock_dark", chamfer=0.6, taper=0.8)
        m.box(f"boulder_moss{s}", size=(3.2, 2.8, 0.5), at=(s * (PX - 4.6), -1.2, 3.55), role="moss", chamfer=0.15)
        for j, (dx, h) in enumerate([(-2.2, 14.0), (0.2, 22.0), (2.3, 9.0)]):
            m.box(f"pvine{s}{j}", size=(0.7, 0.5, h), at=(s * PX + dx, -2.75, CLEAR - h / 2 + 1), role="vine")
        m.box(f"canopy{s}", size=(13.0, 8.0, 4.6), at=(s * 30.0, 0, TOP + 1.5), role="leaf", chamfer=1.4)
        m.box(f"canopy_top{s}", size=(8.0, 5.6, 2.6), at=(s * 31.0, 0.2, TOP + 4.9), role="leaf_light", chamfer=0.9, taper=0.85)
        m.box(f"flower{s}", size=(1.6, 1.6, 1.0), at=(s * 27.0, -3.6, TOP + 2.3), role="red", chamfer=0.3)
        m.box(f"flower_heart{s}", size=(0.7, 0.5, 0.7), at=(s * 27.0, -4.2, TOP + 2.3), role="yellow")
    # Tronc couché, équarri : sa face avant reste derrière la plaque du nom
    m.box("trunk", size=(HALF * 2 + 2, DEPTH + 0.4, BEAM), at=(0, 0, CLEAR + BEAM / 2), role="trunk", chamfer=1.0)
    for i, (x, w) in enumerate([(-20.0, 9.0), (-6.0, 7.0), (9.0, 10.0), (21.0, 6.0)]):
        m.box(f"beam_moss{i}", size=(w, 4.4, 0.6), at=(x, 0, TOP + 0.1), role="moss", chamfer=0.15)
    for i, (x, h) in enumerate([(-26.0, 9.0), (-22.5, 5.0), (-18.5, 12.0), (18.0, 7.0), (21.5, 13.0), (25.5, 6.0), (-17.0, 3.5), (16.6, 3.5)]):
        m.box(f"vine{i}", size=(0.7, 0.6, h), at=(x, -1.0 + (i % 2) * 1.6, CLEAR + 0.6 - h / 2), role="vine")
        m.box(f"vleaf{i}", size=(1.6, 0.6, 1.0), at=(x, -1.0 + (i % 2) * 1.6, CLEAR + 0.6 - h + 0.3), role="leaf_light")
    sign(m)
    return m


def desert():
    # Porte du désert : tours de grès à bandes, créneaux, dômes dorés, fanions
    m = new("ArchDesert", stone=r("#D98C4A", top=0.1), stone_dark=r("#C9783A"), band=r("#A85F2A"), sand=r("#F7D98B", top=0.1),
            gold=flat("#FFD23F"), pink=flat("#FF7BD5"), blue=flat("#2E9BFF"), white=flat(WARM_WHITE))
    for s in (-1, 1):
        m.box(f"base{s}", size=(8.4, 6.8, 3.0), at=(s * PX, 0, 1.5), role="band", chamfer=0.3)
        m.box(f"tower{s}", size=(7.0, 5.4, TOP + 3.0), at=(s * PX, 0, (TOP + 3.0) / 2 + 1.5), role="stone", chamfer=0.3, taper=0.92)
        for j, z in enumerate((11.0, 22.0, 33.0)):
            m.box(f"tband{s}{j}", size=(7.2, 5.7, 1.2), at=(s * PX, 0, z), role="band" if j % 2 else "sand", chamfer=0.1)
        m.box(f"window{s}", size=(1.6, 0.5, 3.4), at=(s * PX, -2.75, 27.0), role="sign", chamfer=0.4)
        m.box(f"deck{s}", size=(9.0, 7.2, 1.4), at=(s * PX, 0, TOP + 5.0), role="stone_dark", chamfer=0.2)
        for j, dx in enumerate((-3.4, 0, 3.4)):
            m.box(f"merlon{s}{j}", size=(1.8, 7.2, 1.6), at=(s * PX + dx, 0, TOP + 6.5), role="stone")
        m.prism(f"dome{s}", radius=3.0, height=3.2, at=(s * PX, 0, TOP + 7.6), role="gold", sides=8, turn=22.5, taper=0.45)
        m.box(f"spire{s}", size=(0.7, 0.7, 3.0), at=(s * PX, 0, TOP + 10.4), role="gold", taper=0.4)
    beam(m, "stone_dark")
    m.box("beam_band_low", size=(HALF * 2 - 12, DEPTH + 0.4, 1.0), at=(0, 0, CLEAR + 0.7), role="band")
    m.box("beam_band_top", size=(HALF * 2 - 12, DEPTH + 0.6, 1.2), at=(0, 0, TOP - 0.4), role="sand", chamfer=0.1)
    for i in range(-6, 7):
        m.box(f"merlon_b{i}", size=(2.4, DEPTH + 0.6, 1.6), at=(i * 4.6, 0, TOP + 1.0), role="stone" if i % 2 else "sand")
    for i, x in enumerate((-24.0, -19.5, 19.5, 24.0)):
        m.box(f"flag{i}", size=(3.0, 0.4, 6.0 - (i % 2) * 1.5), at=(x, -2.5, CLEAR - 2.6 + (i % 2) * 0.75), role=("pink", "blue")[i % 2], taper=0.5, rot=(180, 0, 0))
        m.box(f"flag_rod{i}", size=(3.6, 0.6, 0.6), at=(x, -2.5, CLEAR + 0.6), role="gold")
    sign(m, edge="band")
    return m


def tundra():
    # Porte de glace : blocs de glace empilés, poutre de roche enneigée, stalactites, cristaux au sommet
    m = new("ArchTundra", ice=r("#9FD3F5", top=0.12), ice_dark=r("#6FB4E6"), ice_light=r("#CDEBFF", top=0.1), snow=r("#EAF4FF", top=0.06, shade=0.08),
            rock=r("#8E97A6"), rock_light=r("#C9CED6"), crystal=flat("#CDEBFF"), crystal_dark=flat("#6FB4E6"), glow=flat("#A24BFF"),
            sign=flat("#24405E"), sign_edge=flat("#6FB4E6"))
    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["ice", "ice_light", "ice_dark"], rows=6, w=6.4, d=5.0, jitter=0.7)
        m.box(f"drift{s}", size=(10.0, 7.0, 2.2), at=(s * (PX - 1.4), 0, 1.1), role="snow", chamfer=0.7, taper=0.8)
        m.box(f"ledge_snow{s}", size=(7.4, 5.6, 0.6), at=(s * PX, 0, CLEAR / 6 * 3 + 0.2), role="snow", chamfer=0.2)
        for j, (dx, h, w) in enumerate([(-1.6, 9.0, 2.4), (1.2, 6.0, 2.0), (3.2, 4.0, 1.6)]):
            m.box(f"spike{s}{j}", size=(w, w, h), at=(s * (PX + dx * 0.9), 0.2, TOP + 1.0 + h / 2), role=("crystal", "crystal_dark", "crystal")[j], taper=0.15, rot=(0, s * (6 + j * 5), 0))
    beam(m, "rock")
    m.box("beam_face", size=(HALF * 2 - 10, DEPTH + 0.5, BEAM - 3.0), at=(0, 0, CLEAR + BEAM / 2), role="rock_light", chamfer=0.2)
    m.box("snow_top", size=(HALF * 2 + 2, DEPTH + 1.6, 1.4), at=(0, 0, TOP + 0.5), role="snow", chamfer=0.45)
    for i, (x, w) in enumerate([(-18.0, 9.0), (2.0, 12.0), (20.0, 7.0)]):
        m.box(f"snow_lump{i}", size=(w, DEPTH, 1.2), at=(x, 0, TOP + 1.6), role="snow", chamfer=0.4)
    for i in range(-9, 10):
        if abs(i) < 1:
            continue
        h = (2.0, 4.6, 3.0, 6.2)[abs(i * 7) % 4]
        m.box(f"icicle{i}", size=(1.4, 1.2, h), at=(i * 3.0, 0.2 - (i % 2) * 0.6, CLEAR - h / 2 + 0.05), role="ice_light" if i % 2 else "ice", taper=0.15, rot=(180, 0, 0))
    m.box("gem", size=(2.4, 0.6, 2.4), at=(0, -2.3, TOP + 2.6), role="glow", rot=(0, 45, 0))
    m.box("gem_back", size=(4.4, 2.0, 3.6), at=(0, -0.6, TOP + 2.6), role="ice_dark", chamfer=0.5)
    sign(m)
    return m


def swamp():
    # Porte du marais : troncs morts tordus, poutre de bois flotté, rideaux de saule, lanternes
    m = new("ArchSwamp", dead=r("#8A7A6A", streaks=("#6A5C4E", 0.3, "v")), dead_dark=r("#6A5C4E", streaks=("#4E4238", 0.3, "v")), mud=r("#7A6450"),
            moss=r("#5E7F4A", top=0.12), willow=flat("#7FA05A"), willow_dark=flat("#5F8246"), willow_light=flat("#9DBF6E"),
            glow=dict(color="#FFD23F", noise=0.0, shade=0.0, studs=False), iron=flat("#2A2D3A"), cattail=flat(WOOD_DARK), reed=flat("#8FA65A"))
    for s in (-1, 1):
        m.box(f"mound{s}", size=(11.0, 8.0, 2.4), at=(s * (PX - 1.0), 0, 1.2), role="mud", chamfer=0.7, taper=0.8)
        m.box(f"mound_moss{s}", size=(7.0, 5.0, 0.5), at=(s * (PX - 2.4), -0.6, 2.6), role="moss", chamfer=0.15)
        m.beam(f"trunk_a{s}", start=(s * (PX + 0.6), 0.4, 1.0), end=(s * (PX - 1.2), 0, 20.0), role="dead", width=5.0, taper=0.85)
        m.beam(f"trunk_b{s}", start=(s * (PX - 1.2), 0, 19.0), end=(s * (PX + 0.4), 0, TOP + 1.0), role="dead_dark", width=4.4, taper=0.85)
        m.beam(f"branch_a{s}", start=(s * (PX - 0.4), 0, 27.0), end=(s * (PX + 6.0), 1.0, TOP + 9.0), role="dead", width=1.8, taper=0.5)
        m.beam(f"branch_b{s}", start=(s * PX, 0, TOP - 1.0), end=(s * (PX - 6.5), -0.6, TOP + 8.0), role="dead_dark", width=1.6, taper=0.5)
        m.beam(f"root{s}", start=(s * (PX - 1.0), -0.6, 6.0), end=(s * (PX - 6.5), -2.0, 0.6), role="dead_dark", width=1.8, taper=0.6)
        for j, (dx, h) in enumerate([(-1.6, 5.0), (0.0, 6.6), (1.4, 4.4)]):
            m.box(f"reed{s}{j}", size=(0.5, 0.5, h), at=(s * (PX - 4.6) + dx, -2.6, h / 2 + 0.3), role="reed")
            m.box(f"cattail{s}{j}", size=(0.9, 0.9, 1.6), at=(s * (PX - 4.6) + dx, -2.6, h + 0.6), role="cattail", chamfer=0.25)
    m.prism("log_a", radius=3.2, height=HALF * 2 + 4, at=(0, 0.2, CLEAR + 3.2), role="dead", sides=8, turn=22.5, rot=(0, 90, 0))
    m.prism("log_b", radius=1.8, height=HALF * 2 - 8, at=(1.0, 0.6, CLEAR + 7.2), role="dead_dark", sides=8, turn=22.5, rot=(0, 88, 0))
    for i, (x, w) in enumerate([(-22.0, 8.0), (-4.0, 11.0), (16.0, 9.0)]):
        m.box(f"log_moss{i}", size=(w, 4.0, 0.6), at=(x, 0.5, TOP + 0.5), role="moss", chamfer=0.15)
    for i in range(-8, 9):
        if abs(i) < 1:
            continue
        h = (4.0, 9.0, 6.0, 12.0, 7.0)[abs(i * 3) % 5] * (1.0 if abs(i) > 2 else 0.5)
        m.box(f"strand{i}", size=(0.8, 0.5, h), at=(i * 3.3 + 0.6, 1.2 - (i % 3) * 0.9, CLEAR + 0.4 - h / 2), role=("willow", "willow_dark", "willow_light")[i % 3])
    for i, (x, drop) in enumerate([(-24.5, 6.0), (-14.5, 9.5), (14.5, 8.0), (24.5, 5.0)]):
        m.box(f"chain{i}", size=(0.3, 0.3, drop + 1.6), at=(x, -1.8, CLEAR + 1.2 - drop / 2), role="iron")
        m.box(f"lamp_top{i}", size=(2.0, 2.0, 0.5), at=(x, -1.8, CLEAR + 0.4 - drop), role="iron", chamfer=0.1)
        m.box(f"lamp{i}", size=(1.5, 1.5, 2.0), at=(x, -1.8, CLEAR - 0.8 - drop), role="glow")
        m.box(f"lamp_bot{i}", size=(2.0, 2.0, 0.5), at=(x, -1.8, CLEAR - 2.0 - drop), role="iron", chamfer=0.1)
    sign(m, back="dead_dark")
    return m


def reef():
    # Porte du récif : piliers de roche bleue couverts de coraux, arche de roche, coquillages, algues
    m = new("ArchReef", rock=r("#4A7FA8", top=0.1), rock_dark=r("#3A678C"), sand=r("#FFE9B8", top=0.08), pink=flat("#FF7BD5"), pink_dark=flat("#E05CB8"),
            orange=r("#FF6A2B"), orange_dark=flat("#E0531A"), purple=flat("#A24BFF"), purple_dark=flat("#8338D6"), kelp=flat("#2E8B57"), kelp_dark=flat("#237046"),
            shell=flat("#FFF8EC"), shell_pink=flat("#F2C9D6"), tip=flat("#FFF8EC"), sign=flat("#1F3F5C"), sign_edge=flat("#FFE9B8"))
    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["rock", "rock_dark", "rock"], rows=5, w=6.6, d=5.2, jitter=0.9)
        m.box(f"sand{s}", size=(11.0, 8.0, 1.4), at=(s * (PX - 1.2), 0, 0.7), role="sand", chamfer=0.45, taper=0.85)
        m.box(f"brain{s}", size=(4.6, 3.8, 2.8), at=(s * (PX - 5.2), -1.6, 2.6), role="orange", chamfer=0.9)
        m.box(f"brain_line{s}", size=(3.0, 0.5, 0.5), at=(s * (PX - 5.2), -3.4, 2.8), role="orange_dark")
        for j, (dx, h) in enumerate([(-2.4, 16.0), (-1.2, 22.0), (2.6, 12.0)]):
            m.box(f"kelp{s}{j}", size=(1.1, 0.5, h), at=(s * PX + dx, -3.0, 1.2 + h / 2), role="kelp" if j % 2 else "kelp_dark", shear=(0.06 * (1 if j % 2 else -1), 0))
        for j, (z, dx) in enumerate([(12.0, 1.0), (26.0, -1.4)]):
            m.prism(f"tube{s}{j}", radius=0.9, height=3.0, at=(s * PX + dx, -3.6, z), role="purple", sides=8, rot=(60, 0, 0))
            m.prism(f"tube_b{s}{j}", radius=0.7, height=2.2, at=(s * PX + dx + 1.5, -3.4, z - 0.6), role="purple_dark", sides=8, rot=(60, 0, 0))
        base = (s * (PX + 0.5), 0, TOP)
        for j, (ex, ez) in enumerate([(-4.5, 8.0), (0.0, 11.0), (4.5, 7.0)]):
            m.beam(f"coral{s}{j}", start=(base[0], 0, base[2] - 1.0), end=(base[0] + ex, 0.4 * (j - 1), base[2] + ez), role="pink" if j != 1 else "pink_dark", width=1.6, taper=0.6)
            m.box(f"coral_tip{s}{j}", size=(1.0, 1.0, 0.8), at=(base[0] + ex, 0.4 * (j - 1), base[2] + ez + 0.2), role="tip")
        m.box(f"star{s}", size=(2.2, 0.5, 2.2), at=(s * PX, -2.9, 19.0), role="orange_dark", rot=(0, 45, 0))
    # Arche de roche : poutre en trois blocs, un peu bombée
    m.box("arch_l", size=(26.0, 5.0, BEAM), at=(-23.0, 0, CLEAR + BEAM / 2), role="rock", chamfer=0.5)
    m.box("arch_r", size=(26.0, 5.0, BEAM), at=(23.0, 0, CLEAR + BEAM / 2), role="rock", chamfer=0.5)
    m.box("arch_c", size=(36.0, 5.4, BEAM + 1.6), at=(0, 0, CLEAR + BEAM / 2 + 0.8), role="rock_dark", chamfer=0.6)
    m.box("arch_sand", size=(30.0, 4.4, 0.6), at=(0, 0, TOP + 1.8), role="sand", chamfer=0.2)
    for s in (-1, 1):
        m.box(f"shell_base{s}", size=(5.0, 2.6, 0.9), at=(s * 20.5, -1.4, TOP + 0.4), role="shell_pink", chamfer=0.3)
        for j, dx in enumerate((-1.8, 0, 1.8)):
            m.box(f"shell_rib{s}{j}", size=(1.4, 1.0, 3.4 - abs(j - 1) * 0.8), at=(s * 20.5 + dx, -1.2, TOP + 2.2 - abs(j - 1) * 0.4), role="shell", chamfer=0.4)
    for i, (x, kind) in enumerate([(-9.0, "purple"), (-3.0, "orange"), (4.0, "pink"), (10.0, "purple_dark")]):
        m.box(f"top_coral{i}", size=(2.2, 2.0, 2.6 + (i % 2)), at=(x, 0.3, TOP + 3.2 + (i % 2) * 0.5), role=kind, chamfer=0.6, taper=0.7)
    for i, (x, h) in enumerate([(-27.0, 7.0), (-17.0, 4.0), (17.5, 6.0), (26.5, 9.0)]):
        m.box(f"hang{i}", size=(1.0, 0.5, h), at=(x, 0.6, CLEAR + 0.3 - h / 2), role="kelp" if i % 2 else "kelp_dark")
    sign(m)
    return m


def volcano():
    # Porte du volcan : orgues de basalte, poutre fissurée, coulées de lave qui gouttent, éclats d'obsidienne
    m = new("ArchVolcano", basalt=r("#4A4450", top=0.1), basalt_dark=r("#2A2D3A"), basalt_light=r("#6A6470", top=0.1), ash=r("#5A5058"),
            lava=dict(color="#FF6A2B", noise=0.02, shade=0.0, studs=False), lava_hot=dict(color="#FFD23F", noise=0.0, shade=0.0, studs=False),
            lava_dark=flat("#E0531A"), ember=flat("#FF3B4E"), obsidian=flat("#3A2A5A"), obsidian_edge=flat("#A24BFF"),
            sign=flat("#1A1418"), sign_edge=flat("#E0531A"))
    for s in (-1, 1):
        cols = [(-2.0, 1.0, CLEAR + 4.0, "basalt"), (1.6, 1.0, CLEAR + 1.0, "basalt_dark"), (0.0, -1.2, CLEAR + 7.0, "basalt_light"),
                (-4.6, -0.6, 14.0, "basalt_dark"), (-6.6, 0.8, 7.0, "basalt"), (3.4, -1.0, 22.0, "basalt")]
        for j, (dx, dy, h, role) in enumerate(cols):
            m.prism(f"col{s}{j}", radius=2.1, height=h, at=(s * (PX + dx * 0.9), dy, h / 2), role=role, sides=6)
        m.box(f"vein{s}", size=(0.7, 0.5, 18.0), at=(s * PX, -3.05, 14.0), role="lava")
        m.box(f"vein_b{s}", size=(3.0, 0.5, 0.7), at=(s * (PX - 1.2), -3.05, 22.6), role="lava")
        m.box(f"vein_c{s}", size=(0.7, 0.5, 6.0), at=(s * (PX - 2.4), -3.05, 25.6), role="lava_dark")
        m.box(f"pool{s}", size=(7.0, 5.0, 0.6), at=(s * (PX - 7.0), -2.4, 0.3), role="lava", chamfer=0.2)
        m.box(f"pool_hot{s}", size=(3.6, 2.4, 0.3), at=(s * (PX - 7.0), -2.4, 0.66), role="lava_hot")
        for j, (dx, h, tilt) in enumerate([(-2.6, 9.0, -14), (0.6, 12.0, 4), (3.4, 7.0, 18)]):
            m.box(f"shard{s}{j}", size=(2.2, 2.0, h), at=(s * (PX + dx), 0.2, TOP + 2.0 + h / 2), role="obsidian", taper=0.12, rot=(0, s * tilt, 0))
            m.box(f"shard_edge{s}{j}", size=(0.5, 2.1, h * 0.6), at=(s * (PX + dx), 0.2, TOP + 2.0 + h * 0.35), role="obsidian_edge", taper=0.3, rot=(0, s * tilt, 0))
    beam(m, "basalt_dark", extra=2.0, d=5.0)
    m.box("beam_top", size=(HALF * 2 - 4, 5.6, 2.2), at=(0, 0, TOP + 0.9), role="basalt", chamfer=0.4)
    m.box("crack", size=(HALF * 2 - 14, 5.2, 0.8), at=(0, 0, CLEAR + 1.0), role="lava")
    for i in range(-8, 9):
        if abs(i) < 1:
            continue
        h = (3.0, 7.0, 4.6, 9.0)[abs(i * 5) % 4]
        m.box(f"drip{i}", size=(1.5, 1.3, h), at=(i * 3.2, -0.2 + (i % 2) * 0.5, CLEAR + 0.7 - h / 2), role="lava" if i % 2 else "lava_dark", taper=0.3, rot=(180, 0, 0))
        m.box(f"drop{i}", size=(0.8, 0.8, 0.9), at=(i * 3.2, -0.2 + (i % 2) * 0.5, CLEAR + 0.3 - h), role="lava_hot", chamfer=0.2)
    for i, (x, w) in enumerate([(-19.0, 5.0), (-6.0, 3.0), (8.0, 4.0), (20.0, 6.0)]):
        m.box(f"flow{i}", size=(w, 0.5, BEAM - 1.0), at=(x, -2.7, CLEAR + BEAM / 2 + 0.6), role="lava" if i % 2 else "lava_dark") if abs(x) > SIGN_W / 2 + 3 else None
        m.box(f"top_glow{i}", size=(w, 3.0, 0.5), at=(x, 0, TOP + 2.1), role="lava_hot" if i % 2 else "lava")
    m.box("ember", size=(2.6, 0.6, 2.6), at=(0, -2.9, TOP + 3.4), role="ember", rot=(0, 45, 0))
    m.box("ember_back", size=(5.0, 3.0, 4.0), at=(0, -0.8, TOP + 3.2), role="basalt_light", chamfer=0.6)
    sign(m)
    return m


def ruins():
    # Porte des ruines : colonnes cannelées jumelles, linteau à frise, fronton en gradins, soleil d'or, lierre
    m = new("ArchAncientRuins", stone=r("#C9B48C", top=0.12, shade=0.18), stone_dark=r("#A8946E"), stone_light=r("#E0CFA8", top=0.1), slab=r("#94805C"),
            groove=flat("#94805C"), ivy=flat("#3FA34D"), ivy_dark=flat("#2F8A3D"), moss=r("#6BEA4F", top=0.12), jade=flat("#2EC4A0"),
            jade_light=dict(color="#7FF0D0", noise=0.0, shade=0.0, studs=False), gold=flat("#FFD23F"), sign=flat("#4A3E2A"), sign_edge=flat("#FFD23F"))
    for s in (-1, 1):
        m.box(f"plinth{s}", size=(9.0, 7.0, 2.4), at=(s * (PX - 0.6), 0, 1.2), role="stone_dark", chamfer=0.3)
        m.box(f"plinth_b{s}", size=(8.0, 6.0, 1.2), at=(s * (PX - 0.6), 0, 3.0), role="stone", chamfer=0.2)
        for k, dx in enumerate((-2.6, 1.6)):
            drums = 6
            dh = (CLEAR - 5.6) / drums
            for i in range(drums):
                z = 3.6 + i * dh + dh / 2
                m.prism(f"drum{s}{k}{i}", radius=1.9, height=dh + 0.02, at=(s * (PX + dx), 0, z), role="stone_light" if (i + k) % 2 else "stone", sides=8, turn=22.5)
                m.prism(f"joint{s}{k}{i}", radius=1.96, height=0.2, at=(s * (PX + dx), 0, z + dh / 2 - 0.1), role="groove", sides=8, turn=22.5)
        m.box(f"cap{s}", size=(9.4, 6.4, 2.0), at=(s * (PX - 0.5), 0, CLEAR - 1.0), role="stone_dark", chamfer=0.3)
        for j, (dx, h) in enumerate([(-2.6, 13.0), (1.6, 8.0), (-1.0, 5.0)]):
            m.box(f"ivy{s}{j}", size=(0.8, 0.5, h), at=(s * (PX + dx), -2.2, CLEAR - 2.0 - h / 2), role="ivy" if j % 2 else "ivy_dark")
        m.box(f"rubble{s}", size=(3.6, 3.0, 2.2), at=(s * (PX - 6.8), -2.0, 1.1), role="stone_light", chamfer=0.4, rot=(0, 0, s * 20))
        m.box(f"moss{s}", size=(2.4, 2.0, 0.4), at=(s * (PX - 6.8), -2.0, 2.35), role="moss", chamfer=0.1)
        m.box(f"brazier{s}", size=(3.0, 3.0, 1.0), at=(s * 31.0, 0, TOP + 1.7), role="gold", chamfer=0.2, taper=1.25)
        m.box(f"flame{s}", size=(1.6, 1.6, 2.6), at=(s * 31.0, 0, TOP + 3.4), role="jade_light", chamfer=0.3, taper=0.35)
        m.box(f"jade{s}", size=(2.0, 0.5, 2.0), at=(s * 22.0, -2.5, CLEAR + BEAM / 2), role="jade", rot=(0, 45, 0))
    beam(m, "stone", extra=3.0, d=5.0)
    m.box("frieze_low", size=(HALF * 2 + 4, 5.6, 1.2), at=(0, 0, CLEAR + 0.6), role="stone_dark", chamfer=0.15)
    m.box("frieze_top", size=(HALF * 2 + 5, 6.0, 1.4), at=(0, 0, TOP + 0.5), role="stone_light", chamfer=0.2)
    for i, w in enumerate((54.0, 40.0, 26.0, 12.0)):
        m.box(f"pediment{i}", size=(w, 4.4 - i * 0.3, 2.0), at=(0, 0, TOP + 2.2 + i * 2.0), role=("stone", "stone_dark")[i % 2], chamfer=0.25)
    m.box("sun", size=(3.4, 0.6, 3.4), at=(0, -2.3, TOP + 5.2), role="gold", rot=(0, 45, 0))
    for i, (dx, dz) in enumerate([(3.6, 0), (-3.6, 0), (0, 3.4)]):
        m.box(f"ray{i}", size=(1.0, 0.6, 1.0), at=(dx, -2.2, TOP + 5.2 + dz * 0.0), role="gold") if dz == 0 else None
    for i, (x, h) in enumerate([(-28.0, 6.0), (-19.0, 4.0), (19.5, 7.0), (27.0, 4.5), (-24.0, 3.0)]):
        m.box(f"hang{i}", size=(0.8, 0.5, h), at=(x, -2.9, CLEAR + 1.4 - h / 2), role="ivy" if i % 2 else "ivy_dark")
    m.box("moss_top", size=(8.0, 3.0, 0.4), at=(-16.0, 0, TOP + 3.3), role="moss", chamfer=0.1)
    sign(m)
    return m


def sky_peaks():
    # Porte des cimes : piliers de pierre du ciel sortant des nuages, poutre dorée, arc-en-ciel, fanions
    m = new("ArchSkyPeaks", stone=r("#A9B6DC", top=0.1), stone_dark=r("#8090C0"), stone_light=r("#CDD6F0", top=0.1),
            cloud=r("#FFFFFF", shade=0.06, top=0.04), cloud_shade=r("#DCE8FA", shade=0.06), gold=flat("#FFD23F"), pink=flat("#FF8FC0"),
            red=flat("#FF3B4E"), orange=flat("#FF6A2B"), yellow=flat("#FFD23F"), green=flat("#4CE05A"), blue=flat("#2E9BFF"), purple=flat("#A24BFF"),
            crystal=flat("#9FD3F5"), sign=flat("#3A4A8A"), sign_edge=flat("#FFD23F"))
    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["stone_light", "stone", "stone_light", "stone_dark"], rows=6, jitter=0.5)
        for j, (dx, dy, z, sz) in enumerate([(-1.0, -0.6, 2.0, 8.0), (-5.0, 0.6, 1.5, 5.4), (1.6, 1.2, 1.4, 5.0), (-2.6, -2.2, 4.4, 4.4)]):
            m.box(f"cloud{s}{j}", size=(sz, sz * 0.85, sz * 0.62), at=(s * (PX + dx), dy, z), role="cloud_shade" if j == 1 else "cloud", chamfer=sz * 0.2)
        m.box(f"band{s}", size=(6.8, DEPTH + 0.6, 1.0), at=(s * PX, 0, 20.0), role="gold")
        m.box(f"cap{s}", size=(8.0, 6.0, 1.4), at=(s * PX, 0, TOP + 0.7), role="gold", chamfer=0.25)
        m.box(f"spire{s}", size=(3.4, 3.4, 6.0), at=(s * PX, 0, TOP + 4.4), role="pink", taper=0.15)
        m.box(f"crystal{s}", size=(1.6, 0.5, 1.6), at=(s * PX, -2.6, 27.0), role="crystal", rot=(0, 45, 0))
    beam(m, "stone_light")
    m.box("beam_low", size=(HALF * 2 - 12, DEPTH + 0.5, 1.0), at=(0, 0, CLEAR + 0.6), role="gold")
    m.box("beam_top", size=(HALF * 2 - 12, DEPTH + 0.7, 1.0), at=(0, 0, TOP - 0.3), role="gold")
    # Arc-en-ciel en gradins au-dessus de la poutre
    for k, c in enumerate(("red", "orange", "yellow", "green", "blue", "purple")):
        for j in range(-6, 7):
            m.box(f"bow{k}_{j}", size=(3.9, 2.4, 0.8), at=(j * 3.8, 0, TOP + 10.2 - (j * j) * 0.16 - k * 0.7), role=c)
    for i, (x, sz) in enumerate([(-24.5, 6.0), (24.5, 6.0), (-19.5, 4.0), (19.5, 4.0)]):
        m.box(f"bow_cloud{i}", size=(sz, sz * 0.7, sz * 0.6), at=(x, 0, TOP + 1.4), role="cloud", chamfer=sz * 0.2)
    for i, x in enumerate((-25.0, -21.0, -17.5, 17.5, 21.0, 25.0)):
        m.box(f"flag{i}", size=(2.4, 0.4, 3.6 - (i % 2)), at=(x, -1.6, CLEAR - 1.7 + (i % 2) * 0.5), role=("red", "yellow", "blue")[i % 3], taper=0.5, rot=(180, 0, 0))
    sign(m)
    return m


def shadow_realm():
    # Porte des ombres : pierre sombre à runes cyan, pointes violettes, cristaux suspendus, joyau magenta
    m = new("ArchShadowRealm", stone=r("#4A3A6A", top=0.1), stone_dark=r("#33264D"), stone_light=r("#6A5A8E", top=0.1),
            violet=dict(color="#A24BFF", noise=0.0, shade=0.0, studs=False), violet_dark=flat("#7A2FD6"),
            magenta=dict(color="#FF4FD8", noise=0.0, shade=0.0, studs=False), cyan=dict(color="#3FE8D0", noise=0.0, shade=0.0, studs=False),
            iron=flat("#1C1528"), white=flat(WARM_WHITE), sign=flat("#1C1528"), sign_edge=flat("#A24BFF"))
    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["stone_dark", "stone", "stone_dark", "stone_light"], rows=6, w=6.6, d=5.0, jitter=0.7)
        m.box(f"foot{s}", size=(9.0, 7.0, 2.0), at=(s * (PX - 0.6), 0, 1.0), role="stone_dark", chamfer=0.4, taper=0.85)
        for j, (z, kind) in enumerate([(8.0, "bar"), (14.0, "gem"), (20.0, "bar"), (26.0, "gem")]):
            if kind == "bar":
                m.box(f"rune{s}{j}", size=(2.4, 0.5, 0.5), at=(s * PX, -2.75, z + 0.6), role="cyan")
                m.box(f"rune_h{s}{j}", size=(1.4, 0.5, 0.5), at=(s * PX, -2.75, z - 0.6), role="cyan")
            else:
                m.box(f"rune{s}{j}", size=(1.6, 0.5, 1.6), at=(s * PX, -2.75, z), role="cyan", rot=(0, 45, 0))
        for j, (dx, h, tilt) in enumerate([(-2.4, 8.0, -12), (0.4, 12.0, 3), (2.8, 6.0, 16)]):
            m.box(f"spike{s}{j}", size=(2.2, 2.0, h), at=(s * (PX + dx), 0, TOP + 0.6 + h / 2), role="violet_dark" if j != 1 else "violet", taper=0.1, rot=(0, s * tilt, 0))
        m.box(f"crystal{s}", size=(2.0, 2.0, 5.6), at=(s * (PX - 5.4), -1.6, 3.4), role="violet", taper=0.15, rot=(0, s * -14, 0))
        m.box(f"flame_cup{s}", size=(2.0, 2.0, 0.6), at=(s * 22.0, 0, TOP + 1.6), role="iron", taper=1.3)
        m.box(f"flame{s}", size=(1.4, 1.4, 2.6), at=(s * 22.0, 0, TOP + 3.1), role="cyan", chamfer=0.3, taper=0.35)
    beam(m, "stone_dark", extra=2.0, d=5.0)
    m.box("beam_top", size=(HALF * 2 - 6, 5.6, 1.6), at=(0, 0, TOP + 0.6), role="stone", chamfer=0.3)
    m.box("beam_glow", size=(HALF * 2 - 14, 5.2, 0.6), at=(0, 0, CLEAR + 0.9), role="violet")
    for i in range(-8, 9):
        if abs(i) < 1:
            continue
        h = (2.6, 5.4, 3.6, 7.0)[abs(i * 5) % 4]
        m.box(f"hang{i}", size=(1.3, 1.2, h), at=(i * 3.2, 0, CLEAR + 0.6 - h / 2), role="violet" if i % 2 else "violet_dark", taper=0.12, rot=(180, 0, 0))
    m.box("eye_back", size=(7.0, 3.0, 5.0), at=(0, -0.6, TOP + 3.6), role="stone_light", chamfer=1.2)
    m.box("eye", size=(3.4, 0.6, 3.4), at=(0, -2.2, TOP + 3.6), role="magenta", rot=(0, 45, 0))
    m.box("eye_core", size=(1.2, 0.7, 1.2), at=(0, -2.3, TOP + 3.6), role="white", rot=(0, 45, 0))
    sign(m)
    return m


def cosmos():
    # Porte du cosmos : pylônes de métal bleu nuit à bandes lumineuses, planète annelée au sommet, étoiles
    m = new("ArchCosmos", night=r("#2A2F6A", top=0.08), night_dark=r("#141A3A"), metal=r("#D8DEE9", top=0.08), metal_dark=flat("#2A2D3A"),
            star=dict(color="#FFD23F", noise=0.0, shade=0.0, studs=False), cyan=dict(color="#7FE3FF", noise=0.0, shade=0.0, studs=False),
            orange=r("#FF8A3C"), orange_dark=flat("#E0531A"), pink=flat("#FF7BD5"), white=flat(WARM_WHITE), purple=flat("#A24BFF"),
            moon=r("#C9CED6", top=0.1), crater=flat("#8E97A6"), red=flat("#FF3B4E"), sign=flat("#0B0E1A"), sign_edge=flat("#7FE3FF"))
    for s in (-1, 1):
        m.box(f"foot{s}", size=(9.0, 7.0, 2.4), at=(s * (PX - 0.5), 0, 1.2), role="metal_dark", chamfer=0.4, taper=0.85)
        m.box(f"pylon{s}", size=(6.0, 5.0, CLEAR - 2.0), at=(s * PX, 0, 2.2 + (CLEAR - 2.0) / 2), role="night", chamfer=0.5)
        m.box(f"strip{s}", size=(0.8, 0.5, CLEAR - 8.0), at=(s * PX, -2.6, CLEAR / 2 + 1.5), role="cyan")
        for j, z in enumerate((8.0, 18.0, 28.0)):
            m.box(f"collar{s}{j}", size=(6.8, 5.8, 1.2), at=(s * PX, 0, z), role="metal", chamfer=0.2)
        m.box(f"rock{s}", size=(5.0, 4.2, 3.0), at=(s * (PX - 5.6), -1.4, 1.5), role="moon", chamfer=0.7, taper=0.8)
        m.box(f"rock_crater{s}", size=(1.6, 1.4, 0.25), at=(s * (PX - 5.6), -1.4, 3.05), role="crater", chamfer=0.2)
        m.box(f"mast{s}", size=(0.8, 0.8, 7.0), at=(s * PX, 0, TOP + 3.5), role="metal")
        m.box(f"mast_light{s}", size=(1.4, 1.4, 1.4), at=(s * PX, 0, TOP + 7.4), role="red", chamfer=0.3)
        m.box(f"dish{s}", size=(4.4, 0.8, 4.4), at=(s * (PX - 0.4), -1.2, TOP + 3.0), role="metal", chamfer=0.9, rot=(-20, 0, 0))
    beam(m, "night_dark", extra=2.0, d=5.0)
    m.box("beam_low", size=(HALF * 2 - 12, 5.4, 0.8), at=(0, 0, CLEAR + 0.6), role="cyan")
    m.box("beam_top", size=(HALF * 2 - 4, 5.6, 1.2), at=(0, 0, TOP + 0.3), role="metal", chamfer=0.2)
    for i, x in enumerate((-27.0, -22.0, 22.0, 27.0)):
        m.box(f"beam_star{i}", size=(1.6, 0.5, 1.6), at=(x, -2.6, CLEAR + BEAM / 2), role="star", rot=(0, 45, 0))
    # Planète annelée au sommet
    m.box("stand", size=(3.0, 3.0, 1.6), at=(0, 0, TOP + 1.6), role="metal_dark", chamfer=0.3)
    m.box("planet", size=(6.4, 6.4, 6.4), at=(0, 0, TOP + 5.4), role="orange", chamfer=1.9)
    m.box("planet_band", size=(6.5, 6.5, 1.0), at=(0, 0, TOP + 6.4), role="orange_dark", chamfer=1.9)
    m.prism("ring", radius=6.4, height=0.5, at=(0, 0, TOP + 5.4), role="pink", sides=12, rot=(16, 8, 0))
    m.prism("ring_in", radius=4.8, height=0.6, at=(0, 0, TOP + 5.4), role="white", sides=12, rot=(16, 8, 0))
    for i, (x, sz, role) in enumerate([(-14.0, 3.0, "moon"), (13.0, 2.4, "purple")]):
        m.box(f"moonlet{i}", size=(sz, sz, sz), at=(x, 0, TOP + 0.8 + sz / 2), role=role, chamfer=sz * 0.3)
    # Étoiles suspendues
    for i, (x, drop, sz) in enumerate([(-25.0, 5.0, 2.0), (-19.5, 8.0, 1.5), (-16.5, 3.5, 1.2), (16.5, 4.0, 1.2), (19.5, 7.0, 1.5), (25.0, 5.5, 2.0)]):
        m.box(f"wire{i}", size=(0.2, 0.2, drop), at=(x, 0, CLEAR + 0.2 - drop / 2), role="metal")
        m.box(f"star{i}", size=(sz, 0.6, sz), at=(x, 0, CLEAR - drop), role="star", rot=(0, 45, 0))
        m.box(f"star_h{i}", size=(sz * 1.7, 0.5, sz * 0.35), at=(x, 0, CLEAR - drop), role="star")
        m.box(f"star_v{i}", size=(sz * 0.35, 0.5, sz * 1.7), at=(x, 0, CLEAR - drop), role="star")
    sign(m)
    return m


def castle():
    # Porte du château : deux tours à créneaux et toits bleus, courtine, herse levée, bannières
    m = new("ArchCastle", stone=r("#A4ADBC", top=0.1), stone_dark=r("#7C8698"), stone_light=r("#C6CDD8", top=0.1), roof=r("#2E6BD6", top=0.1),
            red=flat("#E03B3B"), red_dark=flat("#B02828"), gold=flat("#FFD23F"), iron=flat("#2A2D3A"), dark=flat("#1A1C26"),
            sign=flat("#3A2A1C"), sign_edge=flat("#FFD23F"))
    for s in (-1, 1):
        m.box(f"base{s}", size=(8.6, 7.0, 3.0), at=(s * PX, 0, 1.5), role="stone_dark", chamfer=0.3)
        m.box(f"tower{s}", size=(7.0, 5.6, TOP + 2.0), at=(s * PX, 0, (TOP + 2.0) / 2 + 2.0), role="stone", chamfer=0.25)
        for j, z in enumerate((12.0, 24.0)):
            m.box(f"band{s}{j}", size=(7.3, 5.9, 0.9), at=(s * PX, 0, z), role="stone_light")
        m.box(f"slit{s}", size=(0.8, 0.5, 3.0), at=(s * PX, -2.85, 18.0), role="dark")
        m.box(f"slit_b{s}", size=(0.8, 0.5, 3.0), at=(s * PX, -2.85, 30.0), role="dark")
        m.box(f"deck{s}", size=(9.0, 7.4, 1.4), at=(s * PX, 0, TOP + 4.7), role="stone_dark", chamfer=0.2)
        for j, dx in enumerate((-3.5, 0, 3.5)):
            m.box(f"merlon{s}{j}", size=(1.8, 7.4, 1.6), at=(s * PX + dx, 0, TOP + 6.2), role="stone_light")
        m.box(f"roof{s}", size=(6.0, 5.0, 8.0), at=(s * PX, 0, TOP + 9.4), role="roof", taper=0.1)
        m.box(f"mast{s}", size=(0.4, 0.4, 3.0), at=(s * PX, 0, TOP + 14.6), role="gold")
        m.box(f"flag{s}", size=(2.4, 0.25, 1.4), at=(s * PX + 1.3, 0, TOP + 15.3), role="red")
        m.box(f"banner{s}", size=(2.6, 0.3, 8.0), at=(s * 22.5, -2.4, CLEAR - 3.9), role="red")
        m.box(f"banner_tail{s}", size=(2.6, 0.3, 1.6), at=(s * 22.5, -2.4, CLEAR - 8.7), role="red_dark", taper=0.3, rot=(180, 0, 0))
        m.box(f"banner_mark{s}", size=(1.3, 0.35, 1.3), at=(s * 22.5, -2.45, CLEAR - 3.0), role="gold", rot=(0, 45, 0))
    beam(m, "stone")
    m.box("beam_low", size=(HALF * 2 - 12, DEPTH + 0.5, 1.0), at=(0, 0, CLEAR + 0.6), role="stone_dark")
    m.box("walk", size=(HALF * 2 - 12, DEPTH + 1.4, 1.2), at=(0, 0, TOP + 0.3), role="stone_dark", chamfer=0.15)
    for i in range(-6, 7):
        if i % 2 == 0:
            m.box(f"merlon_b{i}", size=(2.6, DEPTH + 1.4, 1.6), at=(i * 4.4, 0, TOP + 1.7), role="stone_light")
    # Herse levée : pointes de fer qui dépassent sous la poutre
    for i in range(-7, 8):
        if abs(i) > 0:
            m.box(f"bar{i}", size=(0.6, 0.6, 3.4), at=(i * 3.4, 0.6, CLEAR - 1.5), role="iron", taper=0.3, rot=(180, 0, 0))
    m.box("bar_h", size=(HALF * 2 - 14, 0.6, 0.6), at=(0, 0.6, CLEAR - 0.2), role="iron")
    sign(m)
    return m


def feudal_japan():
    # Grand portique vermillon : piliers sur socles de pierre, double linteau à pointes relevées, lanternes
    m = new("ArchFeudalJapan", red=r("#E0452B", top=0.08), red_dark=flat("#B83420"), roof=r("#2A4050"), roof_light=flat("#56788C"),
            stone=r("#A8ADB4", top=0.1), stone_dark=r("#80868F"), gold=flat("#FFD23F"),
            paper=dict(color="#FFF3D6", noise=0.0, shade=0.0, studs=False), wood=r("#4A2E1F"),
            pink=r("#FFB7D0", top=0.1), pink_dark=r("#FF8FB8"), rope=flat("#F2E2B0"), sign=flat("#2A1A12"), sign_edge=flat("#FFD23F"))
    for s in (-1, 1):
        m.box(f"plinth{s}", size=(8.4, 7.0, 2.4), at=(s * PX, 0, 1.2), role="stone_dark", chamfer=0.4)
        m.box(f"plinth_b{s}", size=(7.0, 5.6, 1.4), at=(s * PX, 0, 3.0), role="stone", chamfer=0.3)
        m.prism(f"pillar{s}", radius=2.6, height=TOP - 2.0, at=(s * PX, 0, 3.4 + (TOP - 2.0) / 2), role="red", sides=8, turn=22.5, taper=0.9)
        m.prism(f"collar{s}", radius=2.9, height=1.6, at=(s * PX, 0, 5.4), role="roof", sides=8, turn=22.5)
        m.box(f"wedge{s}", size=(6.4, 5.4, 1.4), at=(s * PX, 0, CLEAR - 0.9), role="red_dark", chamfer=0.2)
        # Lanterne de papier suspendue
        m.box(f"cord{s}", size=(0.25, 0.25, 3.6), at=(s * 23.0, -1.0, CLEAR - 1.4), role="wood")
        m.box(f"lamp_top{s}", size=(2.4, 2.4, 0.5), at=(s * 23.0, -1.0, CLEAR - 3.3), role="wood")
        m.box(f"lamp{s}", size=(2.0, 2.0, 3.0), at=(s * 23.0, -1.0, CLEAR - 5.0), role="paper", chamfer=0.4)
        m.box(f"lamp_band{s}", size=(2.1, 2.1, 0.4), at=(s * 23.0, -1.0, CLEAR - 5.0), role="red_dark")
        m.box(f"lamp_bot{s}", size=(2.4, 2.4, 0.5), at=(s * 23.0, -1.0, CLEAR - 6.7), role="wood")
        # Branche de cerisier au-dessus du toit
        m.box(f"blossom{s}", size=(7.0, 5.6, 3.4), at=(s * (PX + 1.0), 0.4, TOP + 7.2), role="pink", chamfer=1.1)
        m.box(f"blossom_b{s}", size=(4.0, 3.6, 2.2), at=(s * (PX - 1.6), -0.6, TOP + 9.4), role="pink_dark", chamfer=0.7)
    # Linteau bas (droit) : c'est lui qui porte la plaque du nom
    beam(m, "red", extra=4.0)
    # Linteau haut : poutre rouge sous un toit sombre débordant, bouts relevés
    m.box("kasagi", size=(HALF * 2 + 14, 5.6, 2.4), at=(0, 0, TOP + 3.2), role="red", chamfer=0.3)
    m.box("kasagi_roof", size=(HALF * 2 + 18, 6.6, 1.6), at=(0, 0, TOP + 5.0), role="roof", chamfer=0.3)
    m.box("kasagi_edge", size=(HALF * 2 + 18.4, 7.0, 0.4), at=(0, 0, TOP + 4.4), role="roof_light")
    for s in (-1, 1):
        m.box(f"post{s}", size=(3.0, 3.6, 2.2), at=(s * PX, 0, TOP + 1.0), role="red_dark")
        m.box(f"horn{s}", size=(7.0, 6.6, 1.6), at=(s * (HALF + 7.2), 0, TOP + 6.0), role="roof", chamfer=0.3, rot=(0, -s * 16, 0))
        m.box(f"horn_tip{s}", size=(1.2, 1.2, 1.2), at=(s * (HALF + 10.4), 0, TOP + 7.2), role="gold", chamfer=0.3)
    m.box("strut", size=(3.0, 3.6, 2.2), at=(0, 0, TOP + 1.0), role="red_dark")
    m.box("crest", size=(2.6, 0.5, 2.6), at=(0, -2.9, TOP + 3.2), role="gold", rot=(0, 45, 0))
    # Corde et ses franges de papier, sous le linteau
    m.box("rope", size=(HALF * 2 - 16, 0.8, 0.8), at=(0, -0.4, CLEAR - 0.3), role="rope")
    for i in range(-5, 6):
        if abs(i) > 0:
            m.box(f"fringe{i}", size=(1.4, 0.3, 2.4), at=(i * 4.2, -0.4, CLEAR - 1.8), role="paper", taper=0.5, rot=(180, 0, 0))
    sign(m)
    return m


def pirate_cove():
    # Porte du repaire : deux mâts cerclés de corde, poutre de planches, voile noire à crâne, vigies et lanternes
    m = new("ArchPirateCove", wood=r("#8A5A34", streaks=("#5A3722", 0.25, "h")), wood_dark=r("#5A3722"), wood_light=r("#B98A56", top=0.08),
            rock=r("#4A5A6C", top=0.1), rock_dark=r("#36434F"), sail=flat("#2B2C3A"), sail_dark=flat("#1C1D28"), bone=flat("#FFF3DC"),
            rope=flat("#E0C48A"), red=flat("#C8323A"), gold=flat("#FFD23F"), iron=flat("#2A2D3A"),
            lantern=dict(color="#FFA23C", noise=0.0, shade=0.0, studs=False), sign=flat("#2A1A12"), sign_edge=flat("#FFD23F"))
    mast_top = TOP + 17.0
    for s in (-1, 1):
        m.box(f"rock{s}", size=(9.0, 7.4, 3.0), at=(s * PX, 0, 1.5), role="rock_dark", chamfer=0.6, taper=0.9)
        m.box(f"rock_b{s}", size=(7.0, 6.0, 2.0), at=(s * PX, 0, 3.8), role="rock", chamfer=0.5, taper=0.85)
        m.prism(f"mast{s}", radius=2.3, height=mast_top - 4.0, at=(s * PX, 0, (mast_top + 4.0) / 2), role="wood", sides=8, turn=22.5, taper=0.8)
        for j, z in enumerate((9.0, 18.0, 27.0)):
            m.prism(f"hoop{s}{j}", radius=2.7, height=1.2, at=(s * PX, 0, z), role="rope" if j != 1 else "iron", sides=8, turn=22.5)
        # Vigie et fanion
        m.box(f"nest{s}", size=(6.4, 5.6, 2.4), at=(s * PX, 0, TOP + 3.4), role="wood_dark", chamfer=0.3)
        m.box(f"nest_rim{s}", size=(7.0, 6.2, 0.7), at=(s * PX, 0, TOP + 4.8), role="gold")
        m.box(f"tip{s}", size=(1.4, 1.4, 1.4), at=(s * PX, 0, mast_top + 0.6), role="gold", chamfer=0.3)
        m.box(f"pennant{s}", size=(5.0, 0.3, 2.2), at=(s * (PX + 3.4), 0, mast_top - 1.6), role="red")
        # Lanterne suspendue sous la poutre
        m.box(f"cord{s}", size=(0.3, 0.3, 3.4), at=(s * 23.0, -1.0, CLEAR - 1.5), role="iron")
        m.box(f"lamp_top{s}", size=(2.8, 2.8, 0.7), at=(s * 23.0, -1.0, CLEAR - 3.3), role="iron")
        m.box(f"lamp{s}", size=(2.1, 2.1, 2.8), at=(s * 23.0, -1.0, CLEAR - 4.9), role="lantern")
        m.box(f"lamp_bot{s}", size=(2.8, 2.8, 0.7), at=(s * 23.0, -1.0, CLEAR - 6.5), role="iron")
        # Haubans : de la poutre au sommet du mât
        m.beam(f"stay{s}", start=(s * 18.0, 0.6, TOP), end=(s * (PX - 0.8), 0.6, mast_top - 1.0), role="rope", width=0.5)
        # Tonneau au pied du mât
        m.prism(f"barrel{s}", radius=1.9, height=4.4, at=(s * (PX - 6.0), -0.6, 2.2), role="wood_light", sides=8, turn=22.5)
        for j, z in enumerate((1.0, 3.4)):
            m.prism(f"barrel_hoop{s}{j}", radius=2.05, height=0.5, at=(s * (PX - 6.0), -0.6, z), role="iron", sides=8, turn=22.5)
    beam(m, "wood")
    m.box("beam_low", size=(HALF * 2 - 8, DEPTH + 0.5, 0.9), at=(0, 0, CLEAR + 0.5), role="wood_dark")
    m.box("beam_top", size=(HALF * 2 - 8, DEPTH + 0.5, 0.9), at=(0, 0, TOP - 0.2), role="wood_dark")
    # Voile noire tendue au-dessus de la poutre, entre sa vergue et la poutre
    m.box("yard", size=(34.0, 1.2, 1.2), at=(0, 0, TOP + 13.4), role="wood_dark", chamfer=0.2)
    m.box("sail", size=(28.0, 0.6, 13.2), at=(0, -0.4, TOP + 6.6), role="sail_dark")
    m.box("sail_mid", size=(25.6, 0.8, 10.4), at=(0, -0.9, TOP + 7.0), role="sail", chamfer=0.25)
    for s in (-1, 1):
        m.box(f"yard_post{s}", size=(1.2, 1.2, 14.0), at=(s * 14.6, 0, TOP + 6.8), role="wood")
        m.box(f"yard_cap{s}", size=(1.5, 1.5, 1.5), at=(s * 17.2, 0, TOP + 13.4), role="gold", chamfer=0.3)
    # Crâne stylisé et os croisés
    z = TOP + 7.2
    for i, a in enumerate((-30, 30)):
        m.box(f"bone{i}", size=(15.0, 0.4, 1.5), at=(0, -1.35 - i * 0.05, z - 1.4), role="bone", rot=(0, a, 0))
    m.box("skull", size=(7.2, 0.9, 5.4), at=(0, -1.6, z + 0.9), role="bone", chamfer=0.4)
    m.box("jaw", size=(4.4, 0.9, 2.2), at=(0, -1.6, z - 2.6), role="bone", chamfer=0.15)
    for s in (-1, 1):
        m.box(f"eye{s}", size=(1.9, 0.6, 1.9), at=(s * 1.7, -1.95, z + 0.5), role="sail_dark", chamfer=0.2)
        m.box(f"tooth{s}", size=(0.4, 0.6, 1.4), at=(s * 0.8, -1.95, z - 2.9), role="sail_dark")
    m.box("nose", size=(0.8, 0.6, 0.8), at=(0, -1.95, z - 1.0), role="sail_dark", rot=(0, 45, 0))
    sign(m)
    return m


def candy_kingdom():
    # Porte des bonbons : piliers en sucre d'orge, poutre de chocolat nappée de glaçage, sucettes et donut au sommet
    import math

    m = new("ArchCandyKingdom", red=flat("#F0405A"), white=flat("#FFFFFF"), choco=r("#7A4632", top=0.08), choco_dark=r("#5A3022"),
            pink=r("#FF7BC0", top=0.1), pink_f=flat("#FF7BC0"), pink_light=r("#FFC2E0", top=0.06), mint=r("#7FE8C8", top=0.08), mint_f=flat("#7FE8C8"),
            violet=r("#B98AFF", top=0.08), lemon=flat("#FFE066"), blue=flat("#6AC8FF"), caramel=flat("#E0A050"), sign=flat("#4A2418"), sign_edge=flat("#FFFFFF"))
    dots = ("red", "lemon", "mint_f", "blue", "white")
    n = 12
    h = (TOP + 2.0) / n
    for s in (-1, 1):
        for i in range(n):  # rayures du sucre d'orge, une sur deux plus large
            m.prism(f"cane{s}{i}", radius=3.0 if i % 2 == 0 else 2.85, height=h + 0.05, at=(s * PX, 0, h * (i + 0.5)), role="red" if i % 2 == 0 else "white", sides=8, turn=22.5)
        # Tas de boules de gomme au pied
        for j, (dx, dy, w, c) in enumerate([(-4.2, -1.2, 4.4, "pink"), (-4.6, 2.0, 3.2, "mint"), (3.6, -2.0, 3.4, "violet")]):
            m.box(f"gum{s}{j}", size=(w, w, w * 0.62), at=(s * (PX + dx), dy, w * 0.31), role=c, chamfer=0.4, taper=0.85)
            m.box(f"gum_top{s}{j}", size=(w * 0.76, w * 0.76, w * 0.3), at=(s * (PX + dx), dy, w * 0.74), role=c, chamfer=0.35, taper=0.6)
        # Sucette au sommet de chaque pilier
        m.box(f"stick{s}", size=(1.0, 1.0, 6.0), at=(s * PX, 0, TOP + 4.6), role="white")
        for i, c in enumerate(("mint_f", "white", "mint_f", "white", "mint_f")):
            m.prism(f"lolly{s}{i}", radius=5.0 * (1 - i / 5), height=1.5 + i * 0.25, at=(s * PX, 0, TOP + 11.6), role=c, sides=12, rot=(90, 0, 0))
    # Poutre : tablette de chocolat à carrés en relief (hors de la plaque du nom)
    beam(m, "choco")
    for s in (-1, 1):
        for j in range(2):
            m.box(f"square{s}{j}", size=(5.0, 0.5, 4.4), at=(s * (20.0 + j * 6.0), -DEPTH / 2 - 0.15, CLEAR + 3.2), role="choco_dark", chamfer=0.18)
    # Glaçage : nappe sur le dessus, coulures de chaque côté de la plaque, franges sous la poutre
    m.box("icing", size=(HALF * 2 + 1.5, DEPTH + 1.4, 1.8), at=(0, 0, TOP + 0.5), role="pink", chamfer=0.5)
    for i in range(-11, 12):
        x = i * 3.0
        if abs(x) > 17.0:
            d = 1.8 + (i % 3) * 0.9
            m.box(f"drip{i}", size=(1.7, 0.8, d), at=(x, -DEPTH / 2 - 0.45, TOP - d / 2 + 0.1), role="pink", chamfer=0.25)
    for i in range(-9, 10):
        m.box(f"cream{i}", size=(2.4, 2.4, 1.6 if i % 2 else 1.1), at=(i * 3.1, 0.4, CLEAR - (0.5 if i % 2 else 0.3)), role="pink_light", chamfer=0.35)
    for i in range(-9, 10):
        if abs(i) > 2:
            m.box(f"sprinkle{i}", size=(1.4, 0.6, 0.6), at=(i * 3.1, -1.4 + (i % 3) * 1.2, TOP + 1.6), role=dots[i % 5], rot=(0, 0, i * 37 % 180))
    # Donut debout au centre
    k, cz, rad, th = 14, TOP + 8.2, 5.2, 3.6
    pts = [(rad * math.cos(2 * math.pi * i / k), cz + rad * math.sin(2 * math.pi * i / k)) for i in range(k)]
    for i in range(k):
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % k]
        m.beam(f"dough{i}", start=(x0, 0.3, z0), end=(x1, 0.3, z1), role="caramel", width=th)
        m.beam(f"glaze{i}", start=(x0, -0.9, z0), end=(x1, -0.9, z1), role="pink_f", width=th * 0.8, depth=th * 0.8)
        a = 2 * math.pi * (i + 0.5) / k
        q = rad + (0.7 if i % 2 else -0.6)
        m.box(f"topping{i}", size=(1.4, 0.5, 0.55), at=(q * math.cos(a), -2.4, cz + q * math.sin(a)), role=dots[i % 5], rot=(0, i * 53 % 180, 0))
    sign(m)
    return m


def dino_valley():
    # Porte de la vallée : piliers de roche rouge pris dans des côtes géantes, poutre-os, crâne à trois cornes au sommet
    import math

    m = new("ArchDinoValley", rock=r("#A85A44", top=0.1), rock_dark=r("#7E4034"), rock_light=r("#CC7C5A", top=0.1), bone=r("#FFF0D2", top=0.06),
            bone_dark=r("#DCC59A"), bone_f=flat("#FFF0D2"), fern=flat("#5FB04A"), fern_light=flat("#9BD05A"), fern_dark=flat("#3F8A3C"),
            dark=flat("#2A1A18"), amber=flat("#FF9E2C"), sign=flat("#3A201A"), sign_edge=flat("#FFF0D2"))

    def fronds(tag, x, y, z, n, reach, rise, drop, w):
        for i in range(n):
            a = math.radians(i * 360 / n + 12)
            ux, uy = math.cos(a), math.sin(a)
            role = "fern" if i % 2 else "fern_light"
            mid = (x + ux * reach * 0.55, y + uy * reach * 0.55, z + rise)
            m.beam(f"fr{tag}{i}", start=(x, y, z), end=mid, role=role, width=w, depth=0.6)
            m.beam(f"frt{tag}{i}", start=(mid[0] - ux * 0.3, mid[1] - uy * 0.3, mid[2]), end=(x + ux * reach, y + uy * reach, z + rise - drop), role=role, width=w, depth=0.6, taper=0.3)

    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["rock", "rock_dark", "rock_light"], rows=6, jitter=0.9)
        m.box(f"base{s}", size=(9.0, 7.0, 2.6), at=(s * PX, 0, 1.3), role="rock_dark", chamfer=0.6, taper=0.9)
        # Côtes qui enserrent le pilier, côté passage
        for j, z in enumerate((9.0, 16.0, 23.0)):
            m.beam(f"rib{s}{j}", start=(s * (PX + 2.6), -2.7, z + 2.4), end=(s * (PX - 2.2), -2.9, z + 1.0), role="bone_f", width=1.3)
            m.beam(f"ribt{s}{j}", start=(s * (PX - 2.0), -2.9, z + 1.2), end=(s * (PX - 4.6), -2.4, z - 2.6), role="bone_f", width=1.3, taper=0.35)
        # Défense au sommet, courbée vers l'extérieur
        m.beam(f"tusk{s}", start=(s * 26.0, 0, TOP + 0.4), end=(s * 33.0, 0, TOP + 7.0), role="bone_f", width=2.6, taper=0.85)
        m.beam(f"tusk_t{s}", start=(s * 32.6, 0, TOP + 6.4), end=(s * 34.0, 0, TOP + 14.0), role="bone_f", width=2.2, taper=0.25)
        m.box(f"amber{s}", size=(2.2, 2.0, 3.4), at=(s * (PX - 4.8), -1.4, 1.6), role="amber", chamfer=0.4, taper=0.6)
        fronds(f"P{s}", s * (PX - 1.0), -1.0, TOP + 0.4, 8, 6.0, 2.2, 3.0, 1.6)
        fronds(f"G{s}", s * (PX + 1.5), -3.6, 2.2, 5, 4.2, 1.8, 2.2, 1.2)
    # Poutre : dalle de roche coiffée d'une colonne vertébrale
    beam(m, "rock")
    m.box("beam_low", size=(HALF * 2 - 10, DEPTH + 0.5, 1.0), at=(0, 0, CLEAR + 0.5), role="rock_dark", chamfer=0.15)
    for i in range(-6, 7):
        if abs(i) > 1:
            m.box(f"vert{i}", size=(3.4, 3.6, 2.2), at=(i * 3.9, 0, TOP + 0.9), role="bone" if i % 2 else "bone_dark", chamfer=0.4)
            m.box(f"spike{i}", size=(1.3, 1.2, 2.8), at=(i * 3.9, 0, TOP + 3.2), role="bone_f", taper=0.35)
    # Crâne à trois cornes, de face
    z = TOP + 3.5
    for i, a in enumerate((-72, -48, -24, 0, 24, 48, 72)):
        t = math.radians(a)
        m.box(f"frill{i}", size=(4.2, 1.6, 8.4), at=(math.sin(t) * 5.2, 0.8, z + 1.6 + math.cos(t) * 5.2), role="bone_dark" if i % 2 else "bone", chamfer=0.4, rot=(0, a, 0))
        m.box(f"frill_tip{i}", size=(1.6, 1.2, 1.8), at=(math.sin(t) * 10.0, 0.8, z + 1.6 + math.cos(t) * 10.0), role="amber", taper=0.4, rot=(0, a, 0))
    m.box("face", size=(8.0, 4.4, 7.0), at=(0, -0.8, z + 1.4), role="bone", chamfer=0.8)
    m.box("beak", size=(4.6, 3.4, 4.2), at=(0, -2.4, z - 1.6), role="bone_dark", chamfer=0.6, taper=1.2)
    m.beam("horn_nose", start=(0, -3.0, z + 0.4), end=(0, -5.2, z + 3.4), role="bone_f", width=1.5, taper=0.25)
    for s in (-1, 1):
        m.beam(f"horn{s}", start=(s * 2.4, -2.0, z + 4.0), end=(s * 4.6, -5.6, z + 9.6), role="bone_f", width=1.8, taper=0.2)
        m.box(f"eye{s}", size=(1.8, 0.8, 1.8), at=(s * 2.4, -2.8, z + 1.8), role="dark", chamfer=0.25)
        m.box(f"nostril{s}", size=(0.8, 0.6, 0.8), at=(s * 1.1, -4.1, z - 1.2), role="dark")
    sign(m)
    return m


def neon_city():
    # Porte de la ville : deux gratte-ciel allumés, poutre d'acier bordée de tubes, chevrons vers le centre, patte en néon au sommet
    import math
    import random

    def glow(c):
        return dict(color=c, noise=0.0, shade=0.02, studs=False)

    m = new("ArchNeonCity", wall=r("#3A4670", top=0.1), wall_dark=r("#252E50"), wall_light=r("#5A689A", top=0.08), chrome=r("#C8D4E8", top=0.06),
            ink=glow("#12162A"), cyan=glow("#2FF3FF"), magenta=glow("#FF3FB4"), yellow=glow("#FFE04A"), violet=glow("#9A5BFF"), lit=glow("#FFE9A8"),
            sign=flat("#12162A"), sign_edge=glow("#2FF3FF"))
    rng = random.Random(18)
    lights = ["lit"] * 5 + ["cyan"] * 2 + ["magenta"] + ["ink"] * 2
    for s in (-1, 1):
        x = s * PX
        m.box(f"base{s}", size=(8.4, 6.8, 2.4), at=(x, 0, 1.2), role="wall_light", chamfer=0.3)
        m.box(f"pillar{s}", size=(PILLAR, DEPTH, CLEAR), at=(x, 0, CLEAR / 2), role="wall")
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.box(f"edge{s}{sx}{sy}", size=(0.7, 0.7, CLEAR - 2.4), at=(x + sx * PILLAR / 2, sy * DEPTH / 2, CLEAR / 2 + 1.2), role="cyan" if s < 0 else "magenta")
        # Fenêtres : face au hub, dos et côté passage
        for row in range(11):
            z = 5.2 + row * 2.6
            for c in (-1, 0, 1):
                m.box(f"wf{s}{row}{c}", size=(1.2, 0.4, 1.5), at=(x + c * 1.7, -DEPTH / 2, z), role=rng.choice(lights))
                m.box(f"wb{s}{row}{c}", size=(1.2, 0.4, 1.5), at=(x + c * 1.7, DEPTH / 2, z), role=rng.choice(lights))
            for c in (-1, 1):
                m.box(f"wi{s}{row}{c}", size=(0.4, 1.2, 1.5), at=(x - s * PILLAR / 2, c * 0.95, z), role=rng.choice(lights))
        # Tourelle au-dessus du pilier, antenne
        m.box(f"top{s}", size=(7.0, 5.4, 7.0), at=(x, 0, TOP + 3.5), role="wall_dark")
        m.box(f"top_band{s}", size=(7.5, 5.9, 0.8), at=(x, 0, TOP + 7.0), role="magenta" if s < 0 else "cyan")
        for row in range(2):
            for c in (-1, 0, 1):
                m.box(f"wt{s}{row}{c}", size=(1.3, 0.4, 1.5), at=(x + c * 2.0, -2.7, TOP + 2.2 + row * 2.6), role=rng.choice(lights))
        m.box(f"cap{s}", size=(4.4, 3.6, 2.0), at=(x, 0, TOP + 8.2), role="wall_light", chamfer=0.3)
        m.box(f"mast{s}", size=(0.9, 0.9, 8.0), at=(x, 0, TOP + 13.0), role="chrome")
        m.box(f"mast_l{s}", size=(1.8, 1.8, 1.8), at=(x, 0, TOP + 17.4), role="yellow", chamfer=0.45)
    # Poutre : acier sombre, tubes en haut et en bas, chevrons de chaque côté du nom
    beam(m, "wall_dark")
    m.box("tube_low", size=(HALF * 2 - PILLAR * 2, DEPTH + 0.6, 0.7), at=(0, 0, CLEAR + 0.2), role="magenta")
    m.box("tube_top", size=(HALF * 2 - 7.4, DEPTH + 0.6, 0.7), at=(0, 0, TOP + 0.2), role="cyan")
    for s in (-1, 1):
        for i, c in enumerate(("yellow", "magenta", "yellow")):
            x0 = s * (29.4 - i * 4.0)
            for k in (-1, 1):
                m.beam(f"chev{s}{i}{k}", start=(x0, -DEPTH / 2 - 0.1, CLEAR + BEAM / 2 + k * 2.2), end=(x0 - s * 2.2, -DEPTH / 2 - 0.1, CLEAR + BEAM / 2), role=c, width=0.9)
    # Emblème : anneau de tubes et patte d'animal
    cz, rad, k = TOP + 10.0, 8.6, 16
    m.box("emblem_foot", size=(9.0, 3.4, 2.2), at=(0, 0, TOP + 1.2), role="wall_light", chamfer=0.35)
    m.prism("emblem_back", radius=8.4, height=1.4, at=(0, 0.2, cz), role="ink", sides=16, rot=(90, 0, 0))
    pts = [(rad * math.cos(2 * math.pi * (i + 0.5) / k), cz + rad * math.sin(2 * math.pi * (i + 0.5) / k)) for i in range(k)]
    for i in range(k):
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % k]
        m.beam(f"ring{i}", start=(x0, 0, z0), end=(x1, 0, z1), role="cyan", width=1.6)
    m.prism("pad", radius=3.1, height=1.0, at=(0, -0.8, cz - 1.8), role="magenta", sides=8, rot=(90, 0, 0))
    for i, (dx, dz) in enumerate([(-4.2, 1.2), (-1.6, 3.8), (1.6, 3.8), (4.2, 1.2)]):
        m.prism(f"toe{i}", radius=1.45, height=1.0, at=(dx, -0.8, cz + dz), role="magenta", sides=8, rot=(90, 0, 0))
    # Petits immeubles entre l'emblème et les piliers
    for s in (-1, 1):
        for i, (x, w, h, c) in enumerate([(13.0, 4.4, 5.0, "magenta"), (18.2, 4.8, 8.4, "yellow"), (23.6, 4.6, 6.2, "violet")]):
            m.box(f"block{s}{i}", size=(w, 3.6, h), at=(s * x, 0, TOP + h / 2), role="wall" if i % 2 else "wall_light")
            m.box(f"block_t{s}{i}", size=(w + 0.4, 4.0, 0.6), at=(s * x, 0, TOP + h), role=c)
            for row in range(int((h - 1.6) // 2.2)):
                for col in (-1, 1):
                    m.box(f"wk{s}{i}{row}{col}", size=(1.1, 0.4, 1.2), at=(s * x + col * 1.0, -1.8, TOP + 2.2 + row * 2.2), role=rng.choice(lights))
    sign(m)
    return m


def inferno():
    # Porte de l'Enfer : piliers de brique cramoisie cerclés de fer, herse à pointes, flammes, tête de diablotin à grandes cornes
    def glow(c):
        return dict(color=c, noise=0.0, shade=0.0, studs=False)

    m = new("ArchInferno", brick=r("#8C2434", top=0.1), brick_dark=r("#561424"), brick_light=r("#B84452", top=0.1), iron=r("#3E3644", top=0.1),
            iron_dark=r("#262030"), iron_light=r("#665C70", top=0.1), iron_lf=flat("#665C70"), bone=flat("#FFF0D2"), flame=glow("#FF7A1E"), hot=glow("#FFD23F"),
            ember=glow("#F0401E"), imp=r("#E8384A", top=0.06), imp_dark=flat("#A81E38"), ink=flat("#1A1018"), sign=flat("#1A1018"), sign_edge=glow("#FF7A1E"))

    def fire(tag, x, y, z, k):
        m.box(f"fa{tag}", size=(2.0 * k, 1.8 * k, 2.4 * k), at=(x, y, z + 1.1 * k), role="ember", taper=0.45, chamfer=0.2 * k)
        m.box(f"fb{tag}", size=(1.4 * k, 1.9 * k, 2.9 * k), at=(x + 0.1 * k, y, z + 1.4 * k), role="flame", taper=0.3)
        m.box(f"fc{tag}", size=(0.8 * k, 2.0 * k, 1.7 * k), at=(x, y, z + 0.8 * k), role="hot", taper=0.5)

    def horn(tag, pts, w):
        n = len(pts) - 1
        for i in range(n):
            m.beam(f"h{tag}{i}", start=pts[i], end=pts[i + 1], role="bone", width=w * (1 - 0.7 * i / n), taper=0.3 if i == n - 1 else 0.82)

    for s in (-1, 1):
        block_pillar(m, "L" if s < 0 else "R", s, ["brick", "brick_dark", "brick_light"], rows=6, jitter=0.2)
        m.box(f"foot{s}", size=(8.8, 7.0, 2.6), at=(s * PX, 0, 1.3), role="iron", chamfer=0.4)
        for j, z in enumerate((8.6, 20.0, 31.0)):
            m.box(f"belt{s}{j}", size=(7.2, 5.8, 1.1), at=(s * PX, 0, z), role="iron_light", chamfer=0.15)
            for k in (-1, 0, 1):
                m.box(f"stud{s}{j}{k}", size=(0.9, 1.3, 0.9), at=(s * PX + k * 2.2, -3.1, z), role="bone", taper=0.15, rot=(90, 0, 0))
        # Visage en feu dans le pilier
        for k in (-1, 1):
            m.box(f"peye{s}{k}", size=(1.5, 0.5, 1.2), at=(s * PX + k * 1.4, -2.5, 16.6), role="hot", rot=(0, -k * 18, 0))
        m.box(f"pgrin{s}", size=(3.8, 0.5, 1.2), at=(s * PX, -2.5, 13.4), role="flame", chamfer=0.15)
        # Vasque et flamme au sommet
        m.box(f"bowl_a{s}", size=(5.6, 5.0, 1.8), at=(s * PX, 0, TOP + 0.9), role="iron", taper=1.25)
        m.box(f"bowl_b{s}", size=(7.6, 6.8, 0.9), at=(s * PX, 0, TOP + 2.0), role="iron_light", chamfer=0.2)
        fire(f"P{s}", s * PX, 0, TOP + 2.2, 3.0)
        # Chaîne qui pend de la poutre
        for j in range(7):
            m.box(f"link{s}{j}", size=(1.5, 0.5, 1.5) if j % 2 else (0.5, 1.5, 1.5), at=(s * 25.6, 0, CLEAR - 0.4 - j * 1.15), role="iron_lf", chamfer=0.1)
        m.box(f"hook{s}", size=(2.2, 2.2, 2.0), at=(s * 25.6, 0, CLEAR - 8.9), role="iron_light", chamfer=0.35)
        # Petites flammes sur la poutre
        for j, x in enumerate((15.0, 20.0, 25.0)):
            m.box(f"cup{s}{j}", size=(3.0, 3.4, 1.0), at=(s * x, 0, TOP + 0.5), role="iron_light", chamfer=0.15)
            fire(f"B{s}{j}", s * x, 0, TOP + 0.8, 1.3 if j % 2 else 1.7)
    beam(m, "iron_dark")
    m.box("beam_low", size=(HALF * 2 - 12, DEPTH + 0.5, 1.2), at=(0, 0, CLEAR + 0.6), role="brick")
    m.box("beam_top", size=(HALF * 2 - 12, DEPTH + 0.5, 1.2), at=(0, 0, TOP - 0.4), role="brick")
    for i in range(-11, 12):  # herse relevée : pointes sous la poutre
        if abs(i) <= 10:
            h = 2.6 if i % 2 else 1.7
            m.box(f"tooth{i}", size=(1.2, 1.2, h), at=(i * 2.2, 0, CLEAR - h / 2 + 0.2), role="iron_lf", taper=0.12, rot=(180, 0, 0))
    for s in (-1, 1):
        for j in range(3):
            m.box(f"rivet{s}{j}", size=(1.3, 0.6, 1.3), at=(s * (19.0 + j * 4.2), -DEPTH / 2 - 0.1, CLEAR + BEAM / 2), role="iron_light", chamfer=0.25)
    # Tête de diablotin
    z = TOP + 4.7
    m.box("head", size=(13.0, 6.4, 9.6), at=(0, 0, z), role="imp", chamfer=1.3)
    for k in (-1, 1):
        m.box(f"eye{k}", size=(3.4, 0.7, 3.0), at=(k * 3.1, -3.3, z + 1.2), role="hot", rot=(0, -k * 14, 0))
        m.box(f"pupil{k}", size=(1.2, 0.6, 1.9), at=(k * 2.8, -3.6, z + 1.0), role="ink")
        m.box(f"brow{k}", size=(4.6, 1.2, 1.2), at=(k * 3.2, -3.4, z + 3.2), role="imp_dark", chamfer=0.15, rot=(0, -k * 16, 0))
        m.box(f"fang{k}", size=(1.1, 0.7, 1.8), at=(k * 2.6, -3.4, z - 3.6), role="bone", taper=0.2, rot=(180, 0, 0))
        m.beam(f"ear{k}", start=(k * 6.0, 0, z + 0.6), end=(k * 10.4, 0, z + 2.6), role="imp_dark", width=2.6, depth=1.2, taper=0.2)
        horn(f"H{k}", [(k * 3.8, 0, z + 4.2), (k * 6.4, 0, z + 7.4), (k * 6.8, 0, z + 11.0), (k * 4.8, 0, z + 14.0)], 2.8)
    m.box("grin", size=(7.6, 0.6, 1.4), at=(0, -3.2, z - 2.6), role="ink", chamfer=0.2)
    m.box("nose", size=(1.4, 0.9, 1.0), at=(0, -3.4, z - 0.6), role="imp_dark", chamfer=0.2)
    sign(m)
    return m


def paradise():
    # Porte du Paradis : colonnes de marbre à guirlandes d'or, poutre blanc et or, soleil à auréole entre deux grandes ailes
    import math

    m = new("ArchParadise", marble=r("#FBF7F2", top=0.05), marble_dark=r("#DCD6EC", top=0.05), white=dict(color="#FFFFFF", noise=0.01, shade=0.14, studs=False),
            gold=r("#FFCB3A", top=0.1), gold_f=flat("#FFCB3A"), gold_dark=flat("#E09A22"), gold_light=flat("#FFE58A"), rose=flat("#FFFFFF"), rose_dark=flat("#FFE58A"), gem=flat("#6CD4F4"),
            leaf=flat("#FFE58A"), hedge=r("#FBF6FF", top=0.1), sign=flat("#4A4A9A"), sign_edge=flat("#FFCB3A"))

    def rose(tag, x, y, z, k, role="rose"):
        m.box(f"rs{tag}", size=(k, k, 0.9 * k), at=(x, y, z), role=role, chamfer=0.22 * k)
        m.box(f"rc{tag}", size=(0.5 * k, 1.15 * k, 0.45 * k), at=(x, y, z), role="rose_dark" if role == "rose" else "rose")

    for s in (-1, 1):
        x = s * PX
        m.box(f"base{s}", size=(9.0, 7.4, 2.0), at=(x, 0, 1.0), role="marble_dark", chamfer=0.3)
        m.prism(f"torus{s}", radius=3.5, height=1.2, at=(x, 0, 2.5), role="gold", sides=12)
        m.prism(f"shaft{s}", radius=2.8, height=CLEAR - 4.6, at=(x, 0, 2.8 + (CLEAR - 4.6) / 2), role="marble", sides=12)
        m.prism(f"neck{s}", radius=3.3, height=0.9, at=(x, 0, CLEAR - 2.0), role="gold", sides=12)
        m.box(f"capital{s}", size=(7.6, 6.2, 1.8), at=(x, 0, CLEAR - 0.8), role="gold", chamfer=0.35)
        # Guirlande en spirale
        for i in range(22):
            a = math.radians(-90 + i * 40)
            px, py, z = x + math.cos(a) * 2.9, math.sin(a) * 2.9, 5.0 + i * 1.12
            m.box(f"leaf{s}{i}", size=(2.2, 1.2, 1.3), at=(px, py, z), role="leaf", chamfer=0.25, rot=(0, 0, i * 40))
            if i % 2 == 0:
                rose(f"G{s}{i}", x + math.cos(a) * 3.4, math.sin(a) * 3.4, z + 0.2, 1.5, role="rose" if i % 4 else "rose_dark")
        # Massif au pied, côté extérieur du passage
        m.box(f"hedge{s}", size=(5.6, 4.4, 3.0), at=(s * (PX - 6.4), 0.2, 1.5), role="hedge", chamfer=0.6)
        for i, (dx, dy, z) in enumerate([(-1.4, -2.2, 1.6), (1.2, -2.2, 2.2), (0, -0.4, 3.1)]):
            rose(f"H{s}{i}", s * (PX - 6.4) + dx, dy, z, 1.4, role="rose" if i % 2 else "rose_dark")
        # Vase fleuri au sommet
        m.box(f"cap{s}", size=(8.0, 6.2, 1.2), at=(x, 0, TOP + 0.6), role="gold", chamfer=0.25)
        m.box(f"urn{s}", size=(3.6, 3.4, 3.4), at=(x, 0, TOP + 2.8), role="white", taper=1.35)
        m.box(f"bush{s}", size=(6.4, 5.4, 3.8), at=(x, 0, TOP + 6.0), role="hedge", chamfer=0.9)
        for i, (dx, dy, z) in enumerate([(-1.8, -2.7, 5.8), (1.4, -2.7, 6.8), (0, -1.0, 8.0), (-2.4, -0.6, 7.4), (2.6, -0.4, 5.6)]):
            rose(f"T{s}{i}", x + dx, dy, TOP + z, 1.7, role="rose" if i % 2 else "rose_dark")
        # Médaillons sur la poutre, de chaque côté du nom
        for j, dx in enumerate((20.0, 26.0)):
            m.prism(f"medal{s}{j}", radius=2.2, height=0.8, at=(s * dx, -DEPTH / 2 - 0.1, CLEAR + BEAM / 2), role="gold_f", sides=10, rot=(90, 0, 0))
            m.prism(f"medal_c{s}{j}", radius=1.2, height=1.1, at=(s * dx, -DEPTH / 2 - 0.1, CLEAR + BEAM / 2), role="gem", sides=8, rot=(90, 0, 0))
        # Grande aile
        for i, (a, length) in enumerate([(66, 13.0), (48, 15.5), (32, 16.5), (17, 15.5), (4, 13.0)]):
            t = math.radians(a)
            dx, dz = s * math.cos(t), math.sin(t)
            y0, z0 = 0.6 + (i - 2) * 0.16, TOP + 4.6
            m.beam(f"feather{s}{i}", start=(s * 2.6 + dx, y0, z0 + dz), end=(s * 2.6 + dx * length, y0, z0 + dz * length), role="white", width=1.0, depth=4.4, taper=0.95)
            m.beam(f"feather_t{s}{i}", start=(s * 2.6 + dx * (length - 1.0), y0, z0 + dz * (length - 1.0)), end=(s * 2.6 + dx * (length + 2.2), y0, z0 + dz * (length + 2.2)), role="gold_light", width=1.1, depth=4.1, taper=0.45)
    beam(m, "marble")
    m.box("trim_low", size=(HALF * 2 - 10, DEPTH + 0.6, 1.0), at=(0, 0, CLEAR + 0.5), role="gold")
    m.box("trim_top", size=(HALF * 2 - 8, DEPTH + 0.9, 1.0), at=(0, 0, TOP + 0.1), role="gold")
    # Feston de feuilles et de roses sous la poutre
    for i in range(-12, 13):
        sag = 1.0 + 1.3 * abs(math.sin(i * math.pi / 6))
        m.box(f"festoon{i}", size=(2.4, 1.8, sag + 0.6), at=(i * 2.1, 0, CLEAR + 0.3 - sag / 2), role="leaf", chamfer=0.3)
        if i % 3 == 0:
            rose(f"F{i}", i * 2.1, -0.9, CLEAR - sag + 0.4, 1.4, role="rose" if i % 2 else "rose_dark")
    # Soleil et patte
    cz = TOP + 8.6
    m.box("sun_foot", size=(8.0, 4.0, 3.4), at=(0, 0, TOP + 1.6), role="gold", chamfer=0.4)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        c, s = math.cos(a), math.sin(a)
        length = 12.0 if i % 2 else 9.2
        if s > -0.5:
            m.beam(f"ray{i}", start=(c * 5.4, -0.6, cz + s * 5.4), end=(c * length, -0.6, cz + s * length), role="gold_light" if i % 2 else "gold_f", width=1.0, depth=2.4, taper=0.3)
    m.prism("sun_back", radius=6.8, height=2.6, at=(0, -0.4, cz), role="gold_f", sides=12, rot=(90, 0, 0))
    m.prism("sun", radius=5.6, height=3.4, at=(0, -0.4, cz), role="gold_light", sides=12, rot=(90, 0, 0))
    m.prism("pad", radius=2.1, height=0.9, at=(0, -2.2, cz - 1.2), role="gem", sides=8, rot=(90, 0, 0))
    for i, (dx, dz) in enumerate([(-2.7, 0.8), (-1.05, 2.4), (1.05, 2.4), (2.7, 0.8)]):
        m.prism(f"toe{i}", radius=0.95, height=0.9, at=(dx, -2.2, cz + dz), role="gem", sides=8, rot=(90, 0, 0))
    # Auréole : arc doré autour du soleil
    pts = [(math.cos(math.radians(a)) * 12.4, -0.6, cz + math.sin(math.radians(a)) * 12.4) for a in range(-12, 193, 12)]
    for i in range(len(pts) - 1):
        m.beam(f"halo{i}", start=pts[i], end=pts[i + 1], role="gold_light", width=0.9, depth=1.3)
    sign(m)
    return m


BUILDERS = {
    "ArchSavanna": savanna,
    "ArchJungle": jungle,
    "ArchDesert": desert,
    "ArchTundra": tundra,
    "ArchSwamp": swamp,
    "ArchReef": reef,
    "ArchVolcano": volcano,
    "ArchAncientRuins": ruins,
    "ArchSkyPeaks": sky_peaks,
    "ArchShadowRealm": shadow_realm,
    "ArchCosmos": cosmos,
    "ArchCastle": castle,
    "ArchFeudalJapan": feudal_japan,
    "ArchPirateCove": pirate_cove,
    "ArchCandyKingdom": candy_kingdom,
    "ArchDinoValley": dino_valley,
    "ArchNeonCity": neon_city,
    "ArchInferno": inferno,
    "ArchParadise": paradise,
}
