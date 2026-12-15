# Pets du Cosmos (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par cosmos_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans cosmos_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Le Petit extraterrestre et le Chien astronaute ont des formes un peu moins cubiques (`soft`, `limb`, `disc`, `eye`) :
# essai abandonné par Chouaib le 15 déc. À partir de la Méduse nébuleuse, retour au style des zones d'avant (doc 03 §4).

import math

from mathutils import Matrix, Vector

# (dans le jeu, le Neon violace le rose : les boules des antennes y sont en #FF5080)
LITTLE_ALIEN = dict(
    skin=fur("#9FE02B"), shade=fur("#74B81F"), belly=fur("#E6F79A"), spot=fur("#2BA39B"), maw=flat("#390E2C"),
    tongue=flat("#FF7FA8"), glow=flat("#FF4FC3"),
)

ASTRO_PUP = dict(
    fur=fur("#FFEFD6"), brown=fur("#8A5230"), brownDark=fur("#6B3D22"), suit=fur("#FF7A1F"), suitDark=fur("#D4570F"),
    shell=fur("#E6EAF4"), metal=fur("#6C7696"), visor=flat("#4FB4EE"), visorLight=flat("#BDEBFF"), yellow=flat("#FFC23D"), pink=flat("#FF8FA8"),
    red=flat("#FF3B4E"), green=flat("#4CE05A"), glow=flat("#3FE4FF"),
)

NEBULA_JELLY = dict(
    rose=fur("#FF6FB5"), orchid=fur("#C94FD6"), violet=fur("#7B3FD0"), night=fur("#43249A"), frill=fur("#FFB3DC"),
    under=fur("#5A2C9E"), cloud=fur("#E58BEA"), star=flat("#FFF1B0"), pink=flat("#FF9CCB"), maw=flat("#5A1048"),
    blush=flat("#F0357F"), glow=flat("#FFD84A"),
)

PLANET_CAT = dict(
    caramel=fur("#F0A04B"), rust=fur("#C96A2B"), cream=fur("#FFEBC8"), ear=flat("#FF9FB0"), nose=flat("#FF6F8E"),
    blush=flat("#FF8A70"), ring=fur("#8E6BE8"), ringLight=fur("#CDB8FF"), ice=fur("#7FE3F2"), moon=fur("#F4EFD9"),
    crater=fur("#CFC6A6"),
)

GALAXY_PEACOCK = dict(
    teal=fur("#16A6A8"), deep=fur("#0D6F8C"), night=fur("#2E2C86"), gold=fur("#FFC23D"), goldDark=fur("#D98E1F"), cream=fur("#FFF0D0"),
    pink=fur("#FF86D0"), violet=fur("#9A5BFF"),
)

# (dans le jeu, le Neon jaunit le vert : #B8FF2E y devient citron)
COMET_MANTIS = dict(
    red=fur("#E5352C"), dark=fur("#A01C33"), deep=fur("#561029"), belly=fur("#FFC07A"), lime=fur("#A6E81C"), limeDark=fur("#4F9E1A"),
    pale=fur("#E2FB7C"), frost=fur("#F4FFC9"), horn=fur("#FFF0D0"), glow=flat("#5BF02A"),
)

STAR_CENTAUR = dict(
    coat=fur("#B45F30"), coatDark=fur("#7A3A1E"), blue=fur("#2A62EE"), blueDark=fur("#183C9C"), night=fur("#131A4A"), gold=fur("#FFC23D"),
    goldDark=fur("#C9811B"), mane=fur("#DCE6FF"), sky=fur("#94B8FF"), maw=flat("#3A1020"), glow=flat("#EAF3FF"),
)

# (dans le jeu, le Neon jaunit l'orange : ses parties lumineuses y sont en #E85F0C)
STAR_DEVOURER = dict(
    violet=fur("#5526C2"), dark=fur("#30157C"), night=fur("#1C0D45"), plate=fur("#9A74FF"), horn=fur("#FFE3B8"), maw=flat("#2A0A30"),
    glow=flat("#FF8A1F"), flare=flat("#FFD98A"), ice=fur("#6FDDF2"), frost=fur("#DCE6FF"), rose=fur("#FF6F8E"), roseDark=fur("#C93A68"),
    sand=fur("#FFC23D"), sandDark=fur("#D98E1F"),
)

# Sous les mutations, ses gros yeux restent blancs jusqu'au bord, un peu ombré
KEEP["LittleAlien"] = lambda c: c.min(-1) > 0.86  # noqa: F821


def soft(m, name, size, at, role, cut=0.36, rot=None, taper=1.0, inner=0.86):
    # Gros volume presque rond : deux blocs l'un dans l'autre, aux angles largement coupés. Le second, plus étroit et
    # plus haut, casse le plat du dessus et du dessous
    x, y, z = size
    m.box(name, size=size, at=at, role=role, chamfer=cut * min(size), rot=rot, taper=taper)
    if inner:
        a = (x * inner, y * inner, z * 1.1)
        m.box(name + "Core", size=a, at=at, role=role, chamfer=cut * min(a), rot=rot, taper=taper)


def limb(m, name, points, role, start, end):
    # Membre à huit pans qui s'affine de `start` à `end` (largeurs), avec une articulation ronde à chaque pli
    n = len(points) - 1
    width = [start + (end - start) * i / n for i in range(n + 1)]
    for i in range(n):
        m.beam(f"{name}{i}", start=points[i], end=points[i + 1], role=role, width=width[i], depth=width[i], taper=width[i + 1] / width[i], chamfer=width[i + 1] * 0.28)
        if i:
            w = width[i] * 1.04
            m.box(f"{name}Joint{i}", size=(w, w, w), at=points[i], role=role, chamfer=w * 0.33)


def disc(m, name, at, radius, role, rot=(90, 0, 0), thick=0.5):
    # Rond à huit côtés posé sur une face : tache, iris. rot=(90, 0, 0) regarde devant ou derrière, (0, 90, 0) sur le côté
    m.prism(name, radius=radius, height=thick, at=at, role=role, sides=8, turn=22.5, rot=rot)


def eye(m, piece, at, w, lid):
    # Œil rond à facettes, coiffé d'une paupière en dôme. `lid` : jusqu'où elle descend (0 = grand ouvert, 1 = mi-clos)
    x, y, z = at
    m.box(f"{piece}__ball", size=(w, w, w), at=at, role="white", chamfer=w * 0.31)
    r, low = w * 0.67, z + w * (0.24 - 0.2 * lid)
    top = z + w * 0.36
    m.prism(f"{piece}__lid", radius=r, height=top - low, at=(x, y, (top + low) / 2), role="skin", sides=8, turn=22.5)
    m.prism(f"{piece}__lidTop", radius=r, height=w * 0.26, at=(x, y, top + w * 0.13), role="skin", sides=8, turn=22.5, taper=0.55)
    front = y - w * 0.5
    disc(m, f"{piece}__iris", (x, front, z - w * 0.1), w * 0.3, "ink", thick=0.3)
    disc(m, f"{piece}__shine", (x - w * 0.1, front - 0.12, z), w * 0.11, "white", thick=0.2)


def plate(m, name, start, end, normal, role, wide, thick, taper=1.0, chamfer=0.0):
    # Plaque d'un point à un autre, son plat tourné vers `normal`
    a, b = Vector(start), Vector(end)
    z = (b - a).normalized()
    y = Vector(normal)
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    e = Matrix((x, y, z)).transposed().to_euler("XYZ")
    m.box(name, size=(wide, thick, (b - a).length), at=tuple((a + b) / 2), role=role, taper=taper, chamfer=chamfer, rot=tuple(math.degrees(v) for v in e))


def little_alien():
    # Petit extraterrestre (Exotique) : une grosse bille vert citron sur deux pieds dodus, tout en rondeurs. Trois yeux
    # sur tiges, chacun sa pièce (EyeL, EyeM, EyeR) pour regarder chacun de son côté ; grand sourire à deux quenottes,
    # taches bleu-vert, petites mains à trois doigts. Élément fantastique : deux antennes aux boules roses qui brillent
    m = new("LittleAlien", **LITTLE_ALIEN)
    soft(m, "Body__belly", (5.2, 4.6, 3.9), (0, 0.1, 3.4), "skin", cut=0.4)
    m.box("Body__bib", size=(3.5, 2.2, 2.9), at=(0, -1.35, 3.35), role="belly", chamfer=0.95)
    for k, (x, y, z, r, rot) in enumerate(((2.5, 0.8, 4.0, 0.6, (0, 90, 0)), (-2.5, 0.6, 2.9, 0.5, (0, 90, 0)), (-0.8, 2.3, 3.9, 0.65, (90, 0, 0)), (1.0, 2.3, 2.9, 0.45, (90, 0, 0)))):
        disc(m, f"Body__spot{k}", (x, y, z), r, "spot", rot)
    limb(m, "Tail__stub", [(0, 1.9, 2.3), (0, 2.9, 2.1), (0, 3.6, 2.6)], "shade", 1.2, 0.7)

    # Tête : la grosse bille, joues, sourire ouvert
    soft(m, "Head__ball", (7.0, 5.9, 4.7), (0, 0, 7.1), "skin", cut=0.4)
    m.box("Head__muzzle", size=(5.2, 2.6, 3.0), at=(0, -2.1, 6.3), role="belly", chamfer=1.05)
    m.box("Head__maw", size=(3.0, 1.4, 1.9), at=(0, -2.85, 6.2), role="maw", chamfer=0.6)
    m.box("Head__tongue", size=(1.7, 0.8, 0.8), at=(0, -3.28, 5.75), role="tongue", chamfer=0.28)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__tooth{side}", size=(0.55, 0.4, 0.6), at=(s * 0.55, -3.5, 6.85), role="white", chamfer=0.15)
        disc(m, f"Head__cheek{side}", (s * 2.75, -2.35, 7.2), 0.5, "tongue", rot=(90, 0, s * 35), thick=0.6)
    for k, (x, y, z, r, rot) in enumerate(((3.45, 0.6, 7.7, 0.8, (0, 90, 0)), (3.45, 1.3, 6.4, 0.45, (0, 90, 0)), (-3.45, 0.3, 6.7, 0.75, (0, 90, 0)), (-3.45, 1.2, 7.9, 0.45, (0, 90, 0)), (1.1, 2.9, 7.8, 0.8, (90, 0, 0)), (-1.1, 2.9, 6.7, 0.6, (90, 0, 0)))):
        disc(m, f"Head__spot{k}", (x, y, z), r, "spot", rot)

    # Trois yeux sur tiges, celui du milieu plus haut et plus gros ; une paupière verte les coiffe
    for piece, x, y, z, w, lean, lid in (("EyeL", 2.1, -0.5, 11.0, 2.1, 0.6, 0.7), ("EyeM", 0, -0.2, 12.4, 2.5, 0, 0), ("EyeR", -2.1, -0.5, 11.2, 2.1, -0.6, 0.15)):
        limb(m, f"{piece}__stalk", [(x - lean, y + 0.3, 8.9), (x - lean * 0.2, y + 0.3, 9.9), (x, y + 0.1, z)], "shade", 1.0, 0.75)
        eye(m, piece, (x, y, z), w, lid)

    for side, s in (("L", 1), ("R", -1)):
        # Antennes : elles partent des tempes et remontent en arc
        limb(m, f"Ear{side}__rod", [(s * 2.7, 0.7, 8.3), (s * 4.1, 0.9, 8.9), (s * 4.9, 0.9, 10.2)], "shade", 0.75, 0.45)
        m.box(f"Ear{side}GlowA__bulb", size=(1.3, 1.3, 1.3), at=(s * 5.0, 0.9, 10.75), role="glow", chamfer=0.43)
        # Bras courts, mains à trois doigts ronds
        limb(m, f"Arm{side}__arm", [(s * 1.9, -0.1, 4.2), (s * 3.0, -0.4, 3.5), (s * 3.4, -1.0, 2.7)], "skin", 1.25, 1.0)
        m.box(f"Arm{side}__palm", size=(1.25, 1.25, 1.1), at=(s * 3.45, -1.1, 2.5), role="shade", chamfer=0.4)
        for k, (dx, dy) in enumerate(((0.55, -0.15), (0.05, -0.6), (-0.5, -0.2))):
            m.box(f"Arm{side}__finger{k}", size=(0.6, 0.6, 0.75), at=(s * (3.45 + dx), -1.1 + dy, 1.95), role="shade", chamfer=0.2)
        # Pieds dodus, trois orteils
        limb(m, f"LegB{side}__leg", [(s * 1.25, 0.1, 2.3), (s * 1.35, 0, 0.8)], "skin", 1.6, 1.5)
        m.box(f"LegB{side}__foot", size=(2.1, 2.6, 1.0), at=(s * 1.4, -0.35, 0.5), role="shade", chamfer=0.36)
        for k, dx in enumerate((-0.65, 0, 0.65)):
            m.box(f"LegB{side}__toe{k}", size=(0.72, 0.8, 0.72), at=(s * 1.4 + dx, -1.6 - (0.15 if dx == 0 else 0), 0.36), role="belly", chamfer=0.24)
    return m


def astro_pup():
    # Chien astronaute (Exotique) : chiot crème et chocolat en combinaison orange rebondie, grosses bottes. Casque blanc
    # ouvert d'où sortent ses oreilles tombantes ; la visière de verre bleu (Visor) est relevée et peut retomber sur ses yeux.
    # Langue pendante (Jaw). Élément fantastique : deux réacteurs sur le dos ; leurs flammes cyan (FlameL, FlameR)
    # rentrent dans le tube quand ils sont éteints
    m = new("AstroPup", **ASTRO_PUP)
    soft(m, "Body__suit", (4.5, 5.9, 3.9), (0, 0.6, 4.4), "suit", cut=0.4)
    m.box("Body__belt", size=(4.66, 0.8, 4.0), at=(0, 1.7, 4.4), role="suitDark", chamfer=0.38)
    m.prism("Body__collar", radius=2.55, height=0.75, at=(0, -1.75, 6.0), role="metal", sides=8, turn=22.5, rot=(18, 0, 0))
    # Tableau de bord sur le poitrail
    m.box("Body__panel", size=(2.2, 0.8, 1.35), at=(0, -2.3, 4.35), role="shell", chamfer=0.26)
    for k, role in enumerate(("red", "yellow", "green")):
        disc(m, f"Body__button{k}", ((k - 1) * 0.6, -2.74, 4.55), 0.23, role, thick=0.2)
    m.box("Body__slot", size=(1.3, 0.12, 0.2), at=(0, -2.72, 4.05), role="metal")
    # Réacteur : deux tubes inclinés, tuyères vers l'arrière
    m.box("Body__pack", size=(2.3, 2.6, 1.3), at=(0, 1.3, 6.55), role="metal", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        x = s * 1.15
        m.prism(f"Body__tank{side}", radius=0.98, height=3.1, at=(x, 1.45, 7.15), role="shell", sides=8, turn=22.5, rot=(-105, 0, 0))
        m.prism(f"Body__nose{side}", radius=0.98, height=0.75, at=(x, -0.4, 7.65), role="suit", sides=8, turn=22.5, rot=(75, 0, 0), taper=0.45)
        m.prism(f"Body__ring{side}", radius=1.08, height=0.35, at=(x, 1.2, 7.22), role="suitDark", sides=8, turn=22.5, rot=(-105, 0, 0))
        m.prism(f"Body__nozzle{side}", radius=0.72, height=0.7, at=(x, 3.2, 6.68), role="metal", sides=8, turn=22.5, rot=(-105, 0, 0), taper=1.42)
        # Flamme : un cœur caché dans le tube, la pointe lumineuse dehors
        m.prism(f"Flame{side}__core", radius=0.3, height=0.5, at=(x, 2.9, 6.76), role="metal", sides=8, rot=(-105, 0, 0))
        m.prism(f"Flame{side}GlowA__base", radius=0.5, height=0.55, at=(x, 3.55, 6.59), role="glow", sides=8, turn=22.5, rot=(-105, 0, 0), taper=1.15)
        m.prism(f"Flame{side}GlowA__tip", radius=0.575, height=1.5, at=(x, 4.54, 6.32), role="glow", sides=8, turn=22.5, rot=(-105, 0, 0), taper=0.12)

    # Tête et casque
    soft(m, "Head__skull", (5.3, 4.4, 4.4), (0, -3.3, 8.6), "fur", cut=0.38)
    soft(m, "Head__helmet", (6.5, 4.2, 5.9), (0, -2.1, 8.75), "shell", cut=0.47, inner=0)
    m.prism("Head__rim", radius=3.2, height=0.6, at=(0, -4.1, 8.65), role="metal", sides=8, turn=22.5, rot=(90, 0, 0))
    m.box("Head__stripe", size=(1.2, 4.3, 6.0), at=(0, -2.05, 8.75), role="suit", chamfer=0.42)
    for side, s in (("L", 1), ("R", -1)):
        disc(m, f"Head__hinge{side}", (s * 3.3, -2.9, 8.8), 0.75, "metal", rot=(0, 90, 0), thick=0.6)
        disc(m, f"Head__bolt{side}", (s * 3.65, -2.9, 8.8), 0.36, "suit", rot=(0, 90, 0), thick=0.3)
    # Visage : tache chocolat autour d'un œil, museau court, truffe
    m.box("Head__patch", size=(2.2, 2.0, 2.6), at=(1.35, -4.63, 9.35), role="brown", chamfer=0.78)
    m.box("Head__muzzle", size=(2.9, 1.9, 1.7), at=(0, -5.75, 7.75), role="fur", chamfer=0.6)
    m.box("Head__nose", size=(1.15, 0.6, 0.75), at=(0, -6.65, 8.25), role="ink", chamfer=0.24)
    m.box("Head__noseShine", size=(0.3, 0.12, 0.18), at=(-0.2, -6.96, 8.42), role="white")
    for side, s in (("L", 1), ("R", -1)):
        front = -5.66 if s > 0 else -5.52
        disc(m, f"Head__eye{side}", (s * 1.3, front, 9.2), 0.62, "ink", thick=0.36)
        disc(m, f"Head__shine{side}", (s * 1.3 - 0.2, front - 0.2, 9.45), 0.2, "white", thick=0.12)
        disc(m, f"Head__cheek{side}", (s * 2.05, -5.42, 7.95), 0.36, "pink", thick=0.3)
        m.beam(f"Head__lip{side}", start=(0, -6.72, 7.72), end=(s * 0.72, -6.66, 7.4), role="ink", width=0.16, depth=0.16)
    m.beam("Head__lipMid", start=(0, -6.7, 8.0), end=(0, -6.72, 7.7), role="ink", width=0.16, depth=0.16)
    m.box("Jaw__chin", size=(1.9, 1.5, 0.75), at=(0, -5.75, 6.8), role="fur", chamfer=0.28)
    m.box("Jaw__tongue", size=(0.85, 0.95, 0.3), at=(0, -6.5, 7.08), role="pink", chamfer=0.1)
    m.box("Jaw__tongueTip", size=(0.85, 0.28, 0.95), at=(0, -6.92, 6.7), role="pink", chamfer=0.1)

    # Visière de verre, relevée au-dessus du front ; elle tourne autour des charnières du casque
    a = math.radians(64)
    out, up = Vector((0, -math.cos(a), math.sin(a))), Vector((0, math.sin(a), math.cos(a)))
    hinge = Vector((0, -2.9, 8.8))
    mid = hinge + out * 3.35
    plate(m, "Visor__mid", mid - up * 1.2, mid + up * 1.2, out, "visor", 3.9, 0.45, chamfer=0.16)
    for k, (x, w) in enumerate(((-0.75, 0.6), (0.05, 0.28))):  # reflets en biais
        e = Vector((0.45, 0, 0))
        plate(m, f"Visor__gleam{k}", mid + Vector((x, 0, 0)) - e - up * 0.8 + out * 0.2, mid + Vector((x, 0, 0)) + e + up * 0.8 + out * 0.2, out, "visorLight", w, 0.2)
    for k, v in enumerate((-1.2, 1.2)):  # cerclage
        plate(m, f"Visor__trim{k}", mid + up * v - Vector((2.05, 0, 0)), mid + up * v + Vector((2.05, 0, 0)), out, "metal", 0.42, 0.62, chamfer=0.12)
        for side, s in (("L", 1), ("R", -1)):
            e = Vector((s, 0, 0))
            plate(m, f"Visor__trim{k}{side}", mid + up * v + e * 1.9, hinge + up * v + e * 3.2 + out * 2.3, out + e * 0.75, "metal", 0.42, 0.62, chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        e = Vector((s, 0, 0))
        plate(m, f"Visor__side{side}", mid + e * 1.75, hinge + e * 3.2 + out * 2.3, out + e * 0.75, "visor", 2.4, 0.45, chamfer=0.14)
        plate(m, f"Visor__arm{side}", hinge + e * 3.3 + out * 2.5, hinge + e * 3.5, e, "metal", 0.8, 0.4, chamfer=0.12)

    for side, s in (("L", 1), ("R", -1)):
        # Oreilles tombantes, sorties par le haut du casque
        m.box(f"Ear{side}__hole", size=(1.7, 1.7, 0.7), at=(s * 2.15, -1.9, 11.05), role="metal", chamfer=0.28, rot=(0, s * 32, 0))
        lay = (s * 0.5, -1, 0.35)
        plate(m, f"Ear{side}__root", (s * 1.95, -1.9, 10.9), (s * 3.5, -2.1, 12.0), lay, "brown", 1.5, 1.0, taper=(1.25, 1), chamfer=0.34)
        plate(m, f"Ear{side}__flap", (s * 3.0, -2.1, 12.0), (s * 4.45, -2.5, 10.2), lay, "brown", 1.9, 1.0, taper=(1.15, 1), chamfer=0.36)
        plate(m, f"Ear{side}__lobe", (s * 4.15, -2.45, 10.7), (s * 4.75, -2.8, 8.7), lay, "brownDark", 2.15, 1.0, taper=(0.72, 0.85), chamfer=0.38)
        for leg, y in (("F", -1.35), ("B", 2.55)):
            n = f"Leg{leg}{side}"
            limb(m, f"{n}__leg", [(s * 1.45, y, 3.7), (s * 1.55, y - 0.05, 1.2)], "suit", 2.0, 1.6)
            m.prism(f"{n}__cuff", radius=1.12, height=0.45, at=(s * 1.55, y - 0.05, 1.5), role="metal", sides=8, turn=22.5)
            m.box(f"{n}__boot", size=(1.95, 2.3, 1.3), at=(s * 1.55, y - 0.2, 0.75), role="shell", chamfer=0.45)
            m.box(f"{n}__sole", size=(2.05, 2.4, 0.4), at=(s * 1.55, y - 0.2, 0.2), role="suitDark", chamfer=0.15)
    limb(m, "Tail__tail", [(0, 3.1, 4.9), (0, 4.5, 5.5), (0, 5.2, 6.9)], "brown", 1.0, 0.8)
    m.box("Tail__tip", size=(0.95, 0.95, 1.1), at=(0, 5.3, 7.3), role="fur", chamfer=0.34)
    return m


def star(m, name, at, out, size, role, thick=0.3, turn=90):
    # Étoile à cinq branches posée en `at`, son plat tourné vers `out`
    n = Vector(out).normalized()
    u = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((0, 1, 0))).normalized()
    v = u.cross(n)
    c = Vector(at)
    for k in range(5):
        t = math.radians(turn + 72 * k)
        plate(m, f"{name}p{k}", c, c + (u * math.cos(t) + v * math.sin(t)) * size, n, role, size * 0.8, thick, taper=(0.24, 1))


class Raised:
    # Le même modèle, monté de `up` studs
    def __init__(self, m, up):
        self.m, self.up = m, up

    def at(self, p):
        return (p[0], p[1], p[2] + self.up)

    def box(self, name, at, **o):
        self.m.box(name, at=self.at(at), **o)

    def beam(self, name, start, end, **o):
        self.m.beam(name, start=self.at(start), end=self.at(end), **o)


def nebula_jelly():
    # Dans Studio, ses pièces « Glow » prennent #FF8A1E : le Neon tire vers le jaune, et le doré y vire au citron
    # Méduse nébuleuse (Éthéré) : grosse cloche en blocs comme le Poulpe, rose en bas, violette puis bleu nuit au
    # sommet, à taches carrées ; grands yeux et sourire en trait. Jupon en quatre volants à festons (FlapF, B, L, R) qui
    # s'ouvrent quand elle se gonfle. Quatre tentacules carrés (Arm1, Arm2, bout Tip) finis par une boule dorée, deux
    # voiles au milieu (Arm3). Élément fantastique : sa pluie d'étoiles (Star1 à Star4), cachées dans la cloche
    made = new("NebulaJelly", **NEBULA_JELLY)
    m = Raised(made, 0.7)
    m.box("Head__face", size=(9.6, 9.2, 5.0), at=(0, 0, 9.9), role="rose", chamfer=1.1)
    m.box("Head__brow", size=(9.66, 9.26, 3.4), at=(0, 0, 11.6), role="rose", chamfer=1.1)  # comble le creux entre les deux
    m.box("Head__mantle", size=(9.9, 9.5, 3.6), at=(0, 0, 12.95), role="violet", chamfer=1.15)
    m.box("Head__dome", size=(8.9, 8.5, 3.4), at=(0, 0, 14.4), role="violet", chamfer=1.5)
    m.box("Head__top", size=(6.4, 6.0, 1.1), at=(0, 0, 16.5), role="night", chamfer=0.34, taper=0.68)
    eyes(m, 1.95, -4.6, 10.2, 1.6, 2.05)  # noqa: F821
    m.box("Head__mouth", size=(1.3, 0.26, 0.28), at=(0, -4.66, 9.4), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.28, 0.26, 0.46), at=(s * 0.66, -4.66, 9.58), role="ink")
        m.box(f"Head__cheek{side}", size=(0.8, 0.3, 0.56), at=(s * 3.2, -4.6, 9.48), role="blush", chamfer=0.1)
    # Taches claires, carrées et de tailles mêlées, en petits groupes
    spots = [((-3.1, -4.72, 13.1), (0, -1, 0), 1.0), ((-2.2, -4.72, 13.7), (0, -1, 0), 0.5), ((2.7, -4.72, 13.4), (0, -1, 0), 0.7)]
    spots += [((1.4, 4.72, 13.0), (0, 1, 0), 1.25), ((2.6, 4.72, 13.5), (0, 1, 0), 0.6), ((-2.4, 4.72, 13.3), (0, 1, 0), 0.85), ((-1.5, 4.58, 10.5), (0, 1, 0), 0.7), ((-2.4, 4.58, 10.0), (0, 1, 0), 0.45)]
    spots += [((1.3, -1.2, 17.02), (0, 0, 1), 1.0), ((-0.9, 0.8, 17.02), (0, 0, 1), 0.7), ((0.5, 0.4, 17.02), (0, 0, 1), 0.45)]
    for s in (1, -1):
        spots += [((s * 4.92, -0.6 * s, 13.0), (s, 0, 0), 1.25), ((s * 4.92, -1.8 * s, 13.5), (s, 0, 0), 0.6), ((s * 4.92, 2.5 * s, 13.3), (s, 0, 0), 0.8), ((s * 4.78, 1.4 * s, 10.5), (s, 0, 0), 0.7), ((s * 4.78, 2.3 * s, 10.1), (s, 0, 0), 0.45)]
    for k, (at, out, w) in enumerate(spots):
        size = tuple(0.34 if abs(c) else w for c in out)
        m.box(f"Head__spot{k}", size=size, at=at, role="cloud" if at[2] > 12 else "frill", chamfer=0.1)
    # Dessous de la cloche
    m.box("Body__under", size=(8.2, 7.8, 1.3), at=(0, 0, 7.45), role="under", chamfer=0.3)
    m.box("Body__heart", size=(4.4, 3.8, 1.1), at=(0, 0, 6.6), role="orchid", chamfer=0.3)
    # Jupon : un volant par côté, bordé de gros festons ; les coins suivent ceux de devant et de derrière
    z = Vector((0, 0, 1))
    for piece, a, wide in (("FlapF", 0, 6.4), ("FlapL", 90, 6.0), ("FlapB", 180, 6.4), ("FlapR", 270, 6.0)):
        t = math.radians(a)
        n, x = Vector((math.sin(t), -math.cos(t), 0)), Vector((math.cos(t), math.sin(t), 0))
        reach = 4.25 if a % 180 == 0 else 4.45
        top, low = n * reach + z * 8.75, n * (reach + 1.25) + z * 7.15
        plate(m, f"{piece}__cloth", top, low, n + z * 0.75, "orchid", wide, 0.9, chamfer=0.2)
        for i in range(4):
            m.box(f"{piece}__frill{i}", size=(wide / 4 + 0.06, 1.15, 1.2), at=tuple(low + x * (i - 1.5) * wide / 4 - z * 0.1), role="frill", chamfer=0.26, rot=(0, 0, a))
        if a % 180 == 0:
            for j, s in enumerate((1, -1)):
                out = (n + x * s).normalized()
                c = n * 3.75 + x * s * 3.95
                plate(m, f"{piece}__corner{j}", c + z * 8.75, c + out * 1.3 + z * 7.15, out + z * 0.75, "orchid", 2.3, 0.9, chamfer=0.2)
                m.box(f"{piece}__cornerFrill{j}", size=(1.95, 1.15, 1.2), at=tuple(c + out * 1.3 + z * 7.05), role="frill", chamfer=0.26, rot=(0, 0, a + 45 * s))
    for side, s in (("L", 1), ("R", -1)):
        for arm, way in (("1", -1), ("2", 1)):
            # Tentacule : segments carrés qui serpentent et s'ouvrent vers le dehors, pastilles roses, la boule lumineuse au bout.
            # Ceux de derrière sont plus courts
            spread = ((2.5, 2.3, 7.4), (3.2, 2.7, 5.2), (2.7, 2.2, 3.2), (3.5, 2.7, 1.2), (4.7, 3.3, 0.0)) if way < 0 else ((2.7, 2.4, 7.4), (3.7, 3.0, 5.6), (3.3, 2.7, 4.0), (4.1, 3.4, 2.5), (5.1, 4.2, 1.8))
            line = [Vector((s * x, way * y, h)) for x, y, h in spread]
            for j, (piece, role, w) in enumerate((("Arm", "orchid", 1.5), ("Arm", "orchid", 1.35), ("Tip", "rose", 1.16), ("Tip", "rose", 0.94))):
                a, b = line[j], line[j + 1]
                m.beam(f"{piece}{arm}{side}__s{j}", start=tuple(a + (a - b).normalized() * (w * 0.3 if j else 0)), end=tuple(b), role=role, width=w, depth=w, taper=0.88, chamfer=w * 0.2)
                if j < 3:
                    out = Vector((s * 0.5, way, 0)).normalized()
                    m.box(f"{piece}{arm}{side}__dot{j}", size=(w * 0.36,) * 3, at=tuple((a + b) / 2 + out * w * 0.46), role="frill", chamfer=w * 0.07, rot=(0, 0, math.degrees(math.atan2(-out.x, out.y))))
            m.box(f"Tip{arm}{side}GlowA__bulb", size=(1.5, 1.5, 1.5), at=tuple(line[4] + Vector((s * 0.35, way * 0.2, 0.05))), role="glow", chamfer=0.42)
        # Voiles du milieu : plaques larges en zigzag, une bande rose dessus
        points = [(s * 1.05, 0, 6.6), (s * 1.3, -0.55, 5.0), (s * 1.05, 0.4, 3.4), (s * 1.3, -0.4, 1.8), (s * 1.1, 0.3, 0.5)]
        for j in range(4):
            piece = f"Arm3{side}" if j < 2 else f"Tip3{side}"
            a, b = Vector(points[j]), Vector(points[j + 1])
            wide = 1.8 - 0.25 * j
            plate(m, f"{piece}__veil{j}", a + (a - b) * 0.14, b, (0, -1, 0), "frill", wide, 0.75, chamfer=0.18)
            plate(m, f"{piece}__band{j}", a + (a - b) * 0.04, b - (b - a) * 0.1, (0, -1, 0), "orchid", wide * 0.4, 0.95, chamfer=0.1)
    for k, (x, y) in enumerate(((1.6, -1.5), (-1.6, -1.3), (1.5, 1.5), (-1.5, 1.6))):
        m.box(f"Star{k + 1}__core", size=(0.5, 0.5, 0.5), at=(x, y, 12.0), role="star", chamfer=0.12)
        star(m, f"Star{k + 1}GlowA__star", (x, y, 12.0), (0, -1, 0), 1.35, "glow", thick=0.8)
    return made


def belt(m, name, z, high, half, cut, role, front=None):
    # Bande qui fait le tour d'un bloc aux angles coupés : `half` = ses demi-largeurs (x, y), `cut` = la coupe des angles.
    # `front` : où elle commence sur les côtés (y) ; sans lui, elle passe aussi devant
    x, y = half
    edge, t = 0.12, 0.4
    a, b = (-(y - cut) if front is None else front), y - cut
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"{name}Side{side}", size=(t, b - a + 0.1, high), at=(s * (x + edge - t / 2), (a + b) / 2, z), role=role, chamfer=0.06)
        for way, c in ((1, "Back"), (-1, "Front")):
            if way > 0 or front is None:
                out = (edge - t / 2) / math.sqrt(2)
                m.box(f"{name}{c}{side}", size=(cut * math.sqrt(2) + 0.2, t, high), at=(s * (x - cut / 2 + out), way * (y - cut / 2 + out), z), role=role, rot=(0, 0, -45 * s * way), chamfer=0.06)
    for way, c in ((1, "Back"), (-1, "Front")):
        if way > 0 or front is None:
            m.box(f"{name}{c}", size=(2 * (x - cut) + 0.1, t, high), at=(0, way * (y + edge - t / 2), z), role=role, chamfer=0.06)


def planet_cat():
    # Chat-planète (Éthéré) : un gros chat rond comme une planète, en deux blocs : le bas (Body) et le haut, qui porte la
    # bouille (Head). Rayures caramel et crème tout autour, comme les bandes d'une planète, arrêtées aux joues ; quatre
    # petites pattes, queue annelée. Éléments fantastiques : l'anneau (Ring, posé à plat ici, penché par ses animations)
    # et la petite lune à cratères (Moon), qui tournent autour de lui. Leur pivot est au centre du chat
    m = new("PlanetCat", **PLANET_CAT)
    m.box("Body__base", size=(9.2, 8.6, 3.0), at=(0, 0, 2.9), role="cream", chamfer=1.0)
    m.box("Body__belly", size=(11.2, 10.6, 4.8), at=(0, 0, 4.8), role="caramel", chamfer=1.5)
    belt(m, "Body__band", 4.3, 0.7, (5.6, 5.3), 1.5, "rust")
    m.box("Head__main", size=(11.4, 10.8, 6.4), at=(0, 0, 8.4), role="caramel", chamfer=1.7)
    m.box("Head__top", size=(7.6, 7.0, 0.9), at=(0, 0.1, 11.9), role="rust", chamfer=0.3, taper=0.8)
    for j, (z, h, front, role) in enumerate(((9.5, 0.62, -1.6, "cream"), (8.4, 0.85, -2.6, "rust"), (7.3, 0.62, -1.6, "cream"))):
        # Elles font le tour par derrière et s'arrêtent avant les joues
        belt(m, f"Head__band{j}", z, h, (5.7, 5.4), 1.7, role, front)
    # Visage : grands yeux, museau crème, nez rose, sourire de chat, moustaches
    eyes(m, 2.2, -5.4, 9.0, 1.7, 2.1)  # noqa: F821
    m.box("Head__muzzle", size=(3.4, 0.7, 1.7), at=(0, -5.5, 7.45), role="cream", chamfer=0.3)
    m.box("Head__nose", size=(0.9, 0.4, 0.5), at=(0, -5.85, 8.05), role="nose", chamfer=0.1)
    m.box("Head__lip", size=(0.24, 0.22, 0.5), at=(0, -5.88, 7.6), role="ink")
    for j, x in enumerate((-0.6, 0, 0.6)):
        m.box(f"Head__mark{j}", size=(0.42, 0.3, 1.3 if x == 0 else 0.95), at=(x * 1.5, -5.36, 10.35 if x == 0 else 10.5), role="rust", rot=(-14, 0, 0), chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__smile{side}", size=(0.75, 0.22, 0.24), at=(s * 0.45, -5.88, 7.3), role="ink")
        m.box(f"Head__smileEnd{side}", size=(0.24, 0.22, 0.4), at=(s * 0.86, -5.88, 7.44), role="ink")
        m.box(f"Head__cheek{side}", size=(0.95, 0.3, 0.6), at=(s * 3.75, -5.4, 7.75), role="blush", chamfer=0.1)
        for j, z in enumerate((8.3, 7.5)):
            m.box(f"Head__whisker{side}{j}", size=(1.9, 0.24, 0.26), at=(s * 5.9, -4.6, z), role="cream", rot=(0, (-9 if j == 0 else 9) * s, 0))
        # Oreilles en pointe, larges, l'intérieur rose
        m.box(f"Ear{side}__out", size=(3.3, 1.7, 2.9), at=(s * 3.2, -1.2, 12.4), role="caramel", chamfer=0.35, taper=0.42, rot=(0, s * 12, 0))
        m.box(f"Ear{side}__in", size=(1.9, 0.5, 1.9), at=(s * 3.15, -1.92, 12.15), role="ear", chamfer=0.12, taper=0.42, rot=(-12, s * 12, 0))
        # Pattes : courtes et carrées, le bout crème, deux plis pour les doigts
        for leg, y in (("F", -2.6), ("B", 2.9)):
            m.box(f"Leg{leg}{side}__shin", size=(2.7, 2.7, 2.0), at=(s * 3.0, y, 1.8), role="caramel", chamfer=0.4)
            m.box(f"Leg{leg}{side}__paw", size=(3.0, 3.2, 1.3), at=(s * 3.0, y - 0.3, 0.65), role="cream", chamfer=0.35)
            for j, x in enumerate((-0.5, 0.5)):
                m.box(f"Leg{leg}{side}__toe{j}", size=(0.2, 0.2, 0.6), at=(s * 3.0 + x, y - 1.88, 0.55), role="rust")
    # Queue : elle sort sous l'anneau, passe derrière et remonte en crosse
    tail = [(0, 4.2, 3.0), (0, 7.2, 2.4), (0, 10.0, 3.4), (0, 11.4, 5.8), (0, 11.0, 8.4), (0, 9.8, 10.2)]
    for j in range(5):
        a, b = Vector(tail[j]), Vector(tail[j + 1])
        w = 2.0 - 0.1 * j
        m.beam(f"Tail__s{j}", start=tuple(a - (b - a).normalized() * (0.45 if j else 0)), end=tuple(b), role=("caramel", "cream", "caramel", "cream", "rust")[j], width=w, depth=w, chamfer=w * 0.2)
    # Anneau : deux pistes de plaques, violette dehors et lilas dedans, avec des blocs de glace qui montrent qu'il tourne
    n = 16
    for i in range(n):
        a = 360 / n * i
        t = math.radians(a)
        for lane, radius, wide, thick, role in (("In", 7.05, 1.0, 0.5, "ringLight"), ("Out", 8.2, 1.3, 0.7, "ring")):
            m.box(f"Ring__{lane}{i}", size=(2 * (radius + wide / 2) * math.tan(math.pi / n), wide, thick), at=(math.sin(t) * radius, -math.cos(t) * radius, 5.9), role=role, rot=(0, 0, a), chamfer=0.08)
    for i, (a, radius, w) in enumerate(((20, 8.2, 1.0), (31, 8.5, 0.6), (112, 8.1, 0.8), (190, 8.3, 1.1), (203, 8.0, 0.6), (285, 8.2, 0.9))):
        t = math.radians(a)
        m.box(f"Ring__ice{i}", size=(w, w, w), at=(math.sin(t) * radius, -math.cos(t) * radius, 6.15 + w * 0.3), role="ice", rot=(0, 0, a + 20), chamfer=w * 0.16)
    # Lune
    at = Vector((8.6, -5.4, 11.6))
    m.box("Moon__ball", size=(2.8, 2.8, 2.8), at=tuple(at), role="moon", chamfer=0.75)
    for j, (out, up, w) in enumerate((((0, -1, 0), (0.3, 0, 0.35), 0.9), ((0, -1, 0), (-0.55, 0, -0.45), 0.5), ((1, 0, 0), (0, 0.2, 0.2), 0.9), ((-1, 0, 0), (0, -0.2, 0.3), 0.8), ((0, 1, 0), (0.1, 0, 0), 1.0), ((0, 0, 1), (0.2, 0.2, 0), 0.8))):
        size = tuple(0.3 if c else w for c in out)
        m.box(f"Moon__crater{j}", size=size, at=tuple(at + Vector(out) * 1.36 + Vector(up)), role="crater", chamfer=0.08)
    return m


PEACOCK_HUB = Vector((0, 4.7, 7.8))  # attache des plumes de la queue
PEACOCK_PLUMES = 14


def peacock_plume(m, k):
    # Plume de la queue (Fan1 à Fan14) : modelée à sa place dans l'éventail ouvert en demi-cercle. Un ocelle carré au bout,
    # et un carré clair un peu plus loin du centre à chaque plume : quand la queue s'ouvre en cercle entier et tourne, ils
    # dessinent les deux bras d'une spirale. Une plume sur deux est un peu en arrière
    piece = f"Fan{k + 1}"
    a = math.radians(-94 + 188 * k / (PEACOCK_PLUMES - 1))
    out = Vector((math.sin(a), 0, math.cos(a)))
    hub = PEACOCK_HUB + Vector((0, 0.4 * (k % 2), 0))
    front = Vector((0, -1, 0))
    blade, rim = ("teal", "deep") if k % 2 else ("deep", "teal")
    plate(m, f"{piece}__high", hub + out * 8.8, hub + out * 4.6, front, "night", 2.8, 0.36, taper=0.76)
    plate(m, f"{piece}__low", hub + out * 4.8, hub + out * 1.0, front, blade, 2.15, 0.36, taper=0.5)
    plate(m, f"{piece}__shaft", hub + out * 1.4 + front * 0.1, hub + out * 5.0 + front * 0.1, front, rim, 0.4, 0.4)
    eye = hub + out * 9.5
    for j, (w, role) in enumerate(((3.1, "gold"), (2.2, "night"), (1.2, "pink"))):
        c = eye + front * 0.16 * j
        plate(m, f"{piece}__eye{j}", c - out * w / 2, c + out * w / 2, front, role, w, 0.6, chamfer=0.22 if j < 2 else 0.12)
    plate(m, f"{piece}__tip", hub + out * 10.9, hub + out * 11.9, front, "gold", 1.0, 0.5, chamfer=0.14)
    step = k % 7
    far, w = 3.0 + 0.74 * step, 1.15 + 0.11 * step
    c = hub + out * far + front * 0.26
    plate(m, f"{piece}__arm", c - out * w / 2, c + out * w / 2, front, ("cream", "cream", "pink", "pink", "pink", "violet", "violet")[step], w, 0.5, chamfer=0.12)


def galaxy_peacock():
    # Paon galactique (Céleste) : gros corps en bloc bleu canard, long cou à collier d'or, grosse tête au regard hautain,
    # aigrette, ailes repliées. Élément fantastique : sa queue, quatorze plumes à ocelles (Fan1 à Fan14, tenues par Tail),
    # fermée en traîne quand il marche ; elle s'ouvre en roue, puis en cercle entier qui tourne comme une galaxie
    m = new("GalaxyPeacock", **GALAXY_PEACOCK)
    m.box("Body__main", size=(7.2, 8.0, 6.2), at=(0, 0, 6.5), role="teal", chamfer=1.35)
    m.box("Body__belly", size=(5.4, 5.6, 0.9), at=(0, 0.2, 3.4), role="deep", chamfer=0.3)
    m.box("Body__breast", size=(5.2, 1.6, 4.4), at=(0, -3.5, 6.9), role="deep", chamfer=0.5)
    # Plastron : un ocelle comme ceux de la queue, pendu au collier, entre deux rangs de plumes dorées
    for j, (w, role) in enumerate(((2.7, "gold"), (1.9, "night"), (1.0, "pink"))):
        m.box(f"Body__eye{j}", size=(w, 0.4, w), at=(0, -4.3 - 0.16 * j, 7.0), role=role, chamfer=0.2 if j < 2 else 0.12)
    for side, s in (("L", 1), ("R", -1)):
        for j, (x, z) in enumerate(((1.95, 8.35), (2.05, 5.75))):
            m.box(f"Body__scale{side}{j}", size=(0.95, 0.36, 0.95), at=(s * x, -4.26, z), role="goldDark" if j else "cream", chamfer=0.16, rot=(0, 45, 0))
    # Cou et tête
    m.box("Head__neck", size=(4.4, 4.2, 4.2), at=(0, -2.3, 10.2), role="teal", chamfer=0.7)
    m.box("Head__collar", size=(4.9, 4.7, 0.8), at=(0, -2.3, 9.9), role="gold", chamfer=0.25)
    m.box("Head__main", size=(6.0, 5.6, 5.0), at=(0, -2.9, 13.7), role="teal", chamfer=1.1)
    m.box("Head__cap", size=(4.4, 4.2, 0.6), at=(0, -2.8, 16.3), role="deep", chamfer=0.2, taper=0.86)
    eyes(m, 1.75, -5.7, 13.9, 1.4, 1.7)  # noqa: F821
    m.box("Head__beak", size=(1.7, 1.6, 1.0), at=(0, -6.3, 12.9), role="gold", chamfer=0.24)
    m.box("Head__beakTip", size=(1.1, 0.9, 1.0), at=(0, -7.2, 12.55), role="gold", chamfer=0.24)
    m.box("Head__beakLow", size=(1.2, 1.2, 0.5), at=(0, -6.1, 12.25), role="goldDark", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        # Paupière lourde, baissée vers le bec : il se sait beau ; joue crème sous l'œil
        m.box(f"Head__lid{side}", size=(1.9, 0.62, 0.7), at=(s * 1.75, -5.85, 14.75), role="deep", chamfer=0.12, rot=(0, -s * 11, 0))
        m.box(f"Head__cheek{side}", size=(1.3, 0.34, 0.5), at=(s * 1.95, -5.7, 12.7), role="cream", chamfer=0.1)
        m.box(f"Head__side{side}", size=(0.34, 2.2, 1.3), at=(s * 2.98, -3.0, 13.4), role="deep", chamfer=0.12)
        # Ailes repliées : épaule, puis deux rangs de plumes aux bouts dorés
        m.box(f"Wing{side}__arm", size=(1.2, 5.2, 4.0), at=(s * 3.95, -0.6, 7.0), role="deep", chamfer=0.42)
        for j, (y, z, long) in enumerate(((2.2, 7.9, 3.0), (2.5, 6.7, 3.4), (2.0, 5.5, 3.0))):
            m.box(f"Wing{side}__quill{j}", size=(0.8, long, 1.15), at=(s * (4.1 - 0.06 * j), y, z), role="teal", chamfer=0.2)
            m.box(f"Wing{side}__end{j}", size=(0.9, 0.9, 1.2), at=(s * (4.1 - 0.06 * j), y + long / 2, z), role="gold", chamfer=0.2)
        m.box(f"Wing{side}__patch", size=(0.3, 1.5, 1.5), at=(s * 4.58, -1.4, 7.4), role="gold", chamfer=0.14)
        m.box(f"Wing{side}__patchIn", size=(0.3, 0.8, 0.8), at=(s * 4.7, -1.4, 7.4), role="pink", chamfer=0.1)
        # Pattes
        m.box(f"LegB{side}__thigh", size=(2.2, 2.4, 1.6), at=(s * 1.7, 0.2, 3.1), role="teal", chamfer=0.4)
        m.box(f"LegB{side}__shin", size=(0.95, 0.95, 2.4), at=(s * 1.7, 0.2, 1.5), role="gold", chamfer=0.15)
        m.box(f"LegB{side}__foot", size=(1.5, 1.4, 0.7), at=(s * 1.7, 0.0, 0.35), role="goldDark", chamfer=0.18)
        for j, x in enumerate((-0.62, 0, 0.62)):
            m.box(f"LegB{side}__toe{j}", size=(0.52, 1.5, 0.55), at=(s * 1.7 + x * 1.1, -1.1, 0.28), role="gold", rot=(0, 0, x * 28), chamfer=0.12)
        m.box(f"LegB{side}__spur", size=(0.5, 1.0, 0.5), at=(s * 1.7, 1.0, 0.26), role="gold", chamfer=0.12)
    # Aigrette : cinq tiges en éventail, un cube au bout
    for j, a in enumerate((-40, -20, 0, 20, 40)):
        t = math.radians(a)
        b = Vector((0.3 * (j - 2), -2.6, 16.4))
        e = b + Vector((math.sin(t), 0.12, math.cos(t))) * (2.3 - 0.12 * abs(j - 2))
        m.beam(f"Plume__stem{j}", start=tuple(b), end=tuple(e), role="deep", width=0.34, depth=0.34)
        m.box(f"Plume__bead{j}", size=(0.95, 0.8, 0.95), at=tuple(e), role=("gold", "pink", "gold", "pink", "gold")[j], chamfer=0.18, rot=(0, a, 0))
    # Croupion : le disque qui tient les plumes
    x, y, z = PEACOCK_HUB
    m.box("Tail__root", size=(5.0, 1.8, 4.6), at=(0, y - 1.0, z - 0.6), role="deep", chamfer=0.5)
    m.prism("Tail__disc", radius=2.7, height=0.5, at=(0, y + 0.75, z), role="goldDark", sides=8, turn=22.5, rot=(90, 0, 0))
    for k in range(PEACOCK_PLUMES):
        peacock_plume(m, k)
    return m


def mantis_scythe(m, side, s):
    # Faux : le bras (Arm), puis l'avant-bras dressé et sa grande lame courbe (Forearm), tournée en avant et vers
    # l'extérieur ; au poignet, le noyau de la comète, d'où part la traînée (Flame)
    fore = f"Forearm{side}"
    shoulder, elbow, wrist = Vector((s * 2.2, -3.4, 11.2)), Vector((s * 5.6, -4.6, 9.4)), Vector((s * 6.9, -4.2, 15.4))
    m.box(f"Arm{side}__shoulder", size=(2.4, 2.4, 2.4), at=tuple(shoulder), role="dark", chamfer=0.5)
    m.beam(f"Arm{side}__arm", start=tuple(shoulder), end=tuple(elbow), role="red", width=1.9, depth=1.9, chamfer=0.4)
    m.box(f"{fore}__elbow", size=(2.2, 2.2, 2.2), at=tuple(elbow), role="deep", chamfer=0.5)
    m.beam(f"{fore}__arm", start=tuple(elbow), end=tuple(wrist), role="red", width=1.7, depth=2.1, taper=1.15, chamfer=0.4)
    out = Vector((s * 0.6, -0.8, 0))
    side_on = Vector((s * 0.8, 0.6, 0))  # à plat sur la lame
    up = Vector((0, 0, 1))
    for j in range(3):
        # Piquants de l'avant-bras, tournés vers la lame
        c = elbow.lerp(wrist, 0.3 + 0.22 * j)
        plate(m, f"{fore}__thorn{j}", c + out * 0.7, c + out * 2.2 - up * 0.5, side_on, "horn", 0.8, 0.6, taper=0.4, chamfer=0.1)
    m.box(f"{fore}__core", size=(2.8, 2.8, 2.6), at=tuple(wrist + up * 0.5), role="deep", chamfer=0.6)
    for j, (w, role) in enumerate(((1.9, "limeDark"), (1.2, "pale"))):
        # Le noyau de la comète, serti des deux côtés du poignet
        plate(m, f"{fore}__gem{j}", wrist + up * (0.5 - w / 2), wrist + up * (0.5 + w / 2), side_on, role, w, 3.3 + 0.3 * j, chamfer=0.2)
    # Lame en croissant : dos sombre, plat vert, tranchant lumineux ; la pointe finit en aiguille
    line = [(-0.4, 1.0), (2.6, 3.0), (6.0, 3.2), (8.8, 1.2), (10.2, -2.2), (10.0, -6.4)]
    wide = (1.9, 2.6, 2.7, 2.3, 1.6, 0.25)
    pts = [wrist + out * u + up * v for u, v in line]
    heart = wrist + out * 4.5 - up * 4
    for j, (a, b) in enumerate(zip(pts, pts[1:])):
        way = (b - a).normalized()
        inner = way.cross(side_on).normalized()
        if inner.dot(heart - a) < 0:
            inner = -inner
        a0 = a - way * (0.4 if j else 0)
        t = wide[j + 1] / wide[j]
        plate(m, f"{fore}__blade{j}", a0, b, side_on, "lime", wide[j], 0.7, taper=t)
        plate(m, f"{fore}__spine{j}", a0 - inner * wide[j] * 0.44, b - inner * wide[j + 1] * 0.44, side_on, "deep", 0.95 * (1 - 0.14 * j), 1.1, taper=0.86 if j < 4 else 0.3, chamfer=0.1)
        plate(m, f"{fore}GlowA__edge{j}", a0 + inner * wide[j] * 0.48, b + inner * wide[j + 1] * 0.48, side_on, "glow", 0.6, 0.45, taper=1 if j < 4 else 0.3)
    # Traînée de comète : trois longues flammes plates qui filent derrière le poignet, du vert au blanc
    for j, (lift, spread, long, w0) in enumerate(((0.3, 0.0, 1.15, 2.4), (-0.02, 0.35, 0.82, 1.6), (0.62, -0.2, 0.72, 1.4))):
        way = Vector((s * spread * 0.4, 1, lift)).normalized()
        a = wrist + up * (0.5 + 0.6 * lift) + Vector((s * spread, 0.5, 0))
        tall = Vector((1, 0, 0))
        for k, (u, v, role, w, t) in enumerate(((0, 2.4, "lime", 1.0, 0.95), (2.1, 5.2, "pale", 0.86, 0.72), (4.9, 8.4, "frost", 0.56, 0.15))):
            rise = Vector((0, 0, 0.035 * long))
            plate(m, f"Flame{side}__t{j}{k}", a + way * u * long + rise * u * u, a + way * v * long + rise * v * v, tall, role, w0 * w, 0.9 - 0.2 * k, taper=t)
            if k < 2 and j == 0:
                # Cœur lumineux de la grande flamme
                u1, v1 = u + 0.3, v + (0.8 if k else 0)
                plate(m, f"Flame{side}GlowA__heart{k}", a + way * u1 * long + rise * u1 * u1, a + way * v1 * long + rise * v1 * v1, tall, "glow", 0.9 - 0.2 * k, 1.15, taper=0.8 if k == 0 else 0.2)


def comet_mantis():
    # Mante des comètes (Céleste), la première bête féroce du Cosmos : quatre pattes hautes, buste dressé, tête en
    # triangle aux gros yeux verts sous des arcades dures. Carapace rouge. Élément fantastique : deux grandes faux vert
    # acide, au tranchant lumineux, avec une traînée de comète ; des ailes vives cachées sous ses élytres
    m = new("CometMantis", **COMET_MANTIS)
    m.box("Body__core", size=(5.0, 6.4, 3.9), at=(0, 1.0, 7.0), role="red", chamfer=0.85)
    m.box("Body__under", size=(3.6, 5.0, 0.8), at=(0, 1.0, 5.1), role="belly", chamfer=0.25)
    m.beam("Body__chest", start=(0, -0.9, 6.9), end=(0, -3.3, 12.4), role="red", width=4.0, depth=3.6, taper=0.9, chamfer=0.8)
    for j in range(4):
        # Plaques du ventre, en escalier
        t = 0.2 + 0.2 * j
        m.box(f"Body__plate{j}", size=(2.8 - 0.15 * j, 0.6, 1.0), at=(0, -0.9 - 2.4 * t - 1.75, 6.5 + 5.5 * t), role="belly", chamfer=0.2, rot=(-23, 0, 0))
    m.box("Body__collar", size=(5.0, 4.0, 1.3), at=(0, -3.1, 11.9), role="dark", chamfer=0.4, rot=(-15, 0, 0))
    for j in range(3):
        # Épines du dos
        t = 0.35 + 0.27 * j
        m.box(f"Body__spike{j}", size=(0.9, 0.9, 1.7), at=(0, -0.9 - 2.4 * t + 2.2, 7.6 + 5.5 * t), role="horn", taper=0.4, chamfer=0.1, rot=(-48, 0, 0))

    # Tête en triangle : large en haut, étroite au menton
    m.box("Head__main", size=(6.6, 4.4, 4.3), at=(0, -4.3, 14.9), role="red", chamfer=0.7, taper=0.5, rot=(180, 0, 0))
    m.box("Head__top", size=(5.4, 3.9, 1.0), at=(0, -4.1, 17.1), role="dark", chamfer=0.3, taper=0.8)
    m.box("Head__crest", size=(0.9, 2.6, 1.6), at=(0, -4.3, 17.9), role="horn", chamfer=0.2, taper=0.5, rot=(-20, 0, 0))
    m.box("Head__face", size=(1.7, 0.7, 2.7), at=(0, -6.42, 14.6), role="dark", chamfer=0.2)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eye{side}", size=(2.3, 2.4, 2.5), at=(s * 2.6, -5.6, 15.5), role="lime", chamfer=0.45, rot=(0, s * 12, 0))
        m.box(f"Head__pupil{side}", size=(0.8, 0.4, 1.6), at=(s * 2.3, -6.8, 15.2), role="ink", chamfer=0.1, rot=(0, s * 12, 0))
        m.box(f"Head__shine{side}", size=(0.36, 0.3, 0.45), at=(s * 2.3 - 0.15, -7.0, 15.6), role="white")
        m.box(f"Head__brow{side}", size=(3.1, 2.4, 0.8), at=(s * 2.45, -5.9, 16.65), role="dark", chamfer=0.2, rot=(0, -s * 20, 0))
        # Mandibules
        m.box(f"Jaw__side{side}", size=(0.9, 1.7, 1.3), at=(s * 0.9, -5.6, 12.65), role="deep", chamfer=0.22, rot=(0, -s * 8, 0))
        m.box(f"Jaw__fang{side}", size=(0.55, 0.6, 1.3), at=(s * 0.7, -6.1, 11.8), role="horn", chamfer=0.1, taper=0.4, rot=(180, s * 14, 0))
        # Antennes rejetées en arrière
        rod = [(s * 1.2, -4.6, 17.4), (s * 2.2, -4.2, 19.6), (s * 3.2, -2.2, 21.0), (s * 3.9, 0.4, 21.2)]
        for j in range(3):
            m.beam(f"Ear{side}__rod{j}", start=rod[j], end=rod[j + 1], role=("deep", "dark", "deep")[j], width=0.6 - 0.07 * j, depth=0.6 - 0.07 * j)
        m.box(f"Ear{side}__tip", size=(0.95, 0.95, 0.95), at=rod[3], role="lime", chamfer=0.2)
        mantis_scythe(m, side, s)
        # Pattes : cuisse qui monte au genou, tibia qui plonge, griffe
        for leg, hip, knee, foot in (("F", (2.0, -0.9, 6.4), (5.2, -2.2, 8.4), (6.6, -3.4, 0.9)), ("B", (2.0, 2.9, 6.4), (5.2, 5.0, 8.8), (6.8, 7.0, 0.9))):
            p = f"Leg{leg}{side}"
            h, k, f = ((s * a, b, c) for a, b, c in (hip, knee, foot))
            m.beam(f"{p}__thigh", start=h, end=k, role="red", width=1.8, depth=1.8, taper=0.85, chamfer=0.4)
            m.box(f"{p}__knee", size=(1.9, 1.9, 1.9), at=k, role="deep", chamfer=0.45)
            m.beam(f"{p}__shin", start=k, end=f, role="dark", width=1.4, depth=1.4, taper=0.72, chamfer=0.25)
            m.box(f"{p}__spur", size=(0.6, 0.6, 1.4), at=(s * (knee[0] + 0.7), knee[1], knee[2] + 1.3), role="horn", chamfer=0.1, taper=0.4, rot=(0, s * 24, 0))
            m.box(f"{p}__foot", size=(1.5, 1.9, 0.9), at=(f[0], f[1] - 0.1, 0.45), role="deep", chamfer=0.22)
            for j, x in enumerate((-0.42, 0.42)):
                m.box(f"{p}__claw{j}", size=(0.5, 1.1, 0.5), at=(f[0] + x, f[1] - 1.3, 0.26), role="horn", chamfer=0.1)
        # Ailes : élytre rouge (Wing), et dessous l'aile vive repliée (WingTip)
        a, b = Vector((s * 1.5, 0.4, 9.5)), Vector((s * 2.2, 10.4, 10.1))
        plate(m, f"Wing{side}__case", a, b, (s * 0.25, 0, 1), "dark", 3.1, 0.7, taper=0.72, chamfer=0.22)
        plate(m, f"Wing{side}__rib", a.lerp(b, 0.06) + Vector((0, 0, 0.3)), a.lerp(b, 0.94) + Vector((0, 0, 0.3)), (s * 0.25, 0, 1), "red", 1.2, 0.6, taper=0.7, chamfer=0.15)
        for j, (dx, long, role) in enumerate(((-0.7, 8.6, "pale"), (0.1, 9.6, "lime"), (0.9, 8.2, "limeDark"))):
            a1 = Vector((s * 1.5, 0.9, 9.05 - 0.14 * j))
            plate(m, f"WingTip{side}__v{j}", a1, a1 + Vector((s * dx, long, 0.35)), (0, 0, 1), role, 1.5, 0.3, taper=1.5, chamfer=0.08)

    # Abdomen : cinq anneaux qui remontent puis retombent, plaques claires dessous, deux pointes au bout
    rings = ((3.9, 7.0, 4.6, 4.0), (6.0, 7.1, 5.4, 4.4), (8.2, 7.0, 5.2, 4.2), (10.3, 6.6, 4.4, 3.6), (12.1, 6.0, 3.2, 2.8))
    for j, (y, z, w, h) in enumerate(rings):
        piece = "Tail" if j < 3 else "TailTip"
        m.box(f"{piece}__ring{j}", size=(w, 2.5, h), at=(0, y, z), role="dark" if j % 2 else "red", chamfer=0.6, rot=((0, 0, -4, -12, -20)[j], 0, 0))
        m.box(f"{piece}__under{j}", size=(w * 0.62, 1.7, 0.7), at=(0, y, z - h / 2 + 0.05), role="belly", chamfer=0.2, rot=((0, 0, -4, -12, -20)[j], 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"TailTip__sting{side}", start=(s * 0.8, 12.8, 5.8), end=(s * 1.6, 15.0, 6.2), role="horn", width=0.8, depth=0.8, taper=0.35)
    return m


def lock(m, name, pts, normal, roles, wide, thick, start=0):
    # Mèche plate qui suit `pts`, de plus en plus fine, une couleur par tronçon
    pts = [Vector(p) for p in pts]
    n = len(pts) - 1
    w = [wide * (1 - 0.8 * (i / n) ** 2.2) for i in range(n + 1)]
    for i in range(n):
        way = (pts[i + 1] - pts[i]) * (0.14 if i else 0)
        plate(m, f"{name}{start + i}", pts[i] - way, pts[i + 1], normal, roles[min(i, len(roles) - 1)], w[i], thick * (1 - 0.1 * i), taper=w[i + 1] / w[i], chamfer=0.12)


# L'arc, tenu dans la main gauche : la poignée, le sens de la flèche au repos (vers l'extérieur) et la demi-corde
BOW_GRIP, BOW_AIM, BOW_STRING = Vector((6.8, -6.6, 9.6)), Vector((1, 0, 0)), 7.6
ARROW_NOCK, ARROW_WAY, ARROW_LONG = Vector((-3.9, 0.2, 18.8)), Vector((0.46, 0.04, -0.9)).normalized(), 11.2


def centaur_bow(m):
    up, flat_on = Vector((0, 0, 1)), Vector((0, 1, 0))
    at = lambda u, v: tuple(BOW_GRIP + up * u - BOW_AIM * v)  # noqa: E731
    m.box("Bow__grip", size=(1.15, 1.25, 2.6), at=at(0, 0), role="goldDark", chamfer=0.25)
    m.box("Bow__star", size=(0.5, 1.7, 1.5), at=at(0, -0.65), role="gold", rot=(45, 0, 0), chamfer=0.1)
    for end, s in (("U", 1), ("D", -1)):
        P = f"Bow{end}"
        line = [(0.9, 0.0), (3.0, -0.55), (5.2, 0.35), (6.9, 1.75), (8.1, 1.7)]
        wide = (1.7, 1.75, 1.55, 1.2, 0.8)
        for j, (a, b) in enumerate(zip(line, line[1:])):
            plate(m, f"{P}__limb{j}", at(s * (a[0] - (0.2 if j else 0)), a[1]), at(s * b[0], b[1]), flat_on, ("blue", "blue", "blueDark", "gold")[j], wide[j], 1.15 - 0.12 * j, taper=wide[j + 1] / wide[j], chamfer=0.2)
        m.box(f"{P}__ring", size=(1.75, 1.45, 0.6), at=at(s * 2.9, -0.5), role="gold", chamfer=0.15)
        m.box(f"{P}__nock", size=(0.75, 0.9, 0.75), at=at(s * BOW_STRING, 1.95), role="goldDark", chamfer=0.15)
        # Demi-corde : elle pivote au bout de la branche
        C = f"String{end}"
        m.box(f"{C}__knot", size=(0.5, 0.5, 0.5), at=at(s * BOW_STRING, 1.95), role="gold")
        m.beam(f"{C}GlowA__line", start=at(s * BOW_STRING, 1.95), end=at(0, 1.95), role="glow", width=0.24, depth=0.24)


def centaur_arrow(m):
    # Flèche, rangée la pointe en bas dans le carquois : sa pointe est une étoile, son empennage une queue de comète
    at = lambda d: ARROW_NOCK + ARROW_WAY * d  # noqa: E731
    side = ARROW_WAY.cross(Vector((0, 1, 0))).normalized()
    front = side.cross(ARROW_WAY).normalized()
    m.beam("Arrow__shaft", start=tuple(at(0)), end=tuple(at(ARROW_LONG - 1)), role="gold", width=0.5, depth=0.5)
    for k, n in enumerate((side, front)):
        plate(m, f"Arrow__fletch{k}", at(0.2), at(2.5), n, "mane", 1.9, 0.3, taper=0.45)
        plate(m, f"ArrowGlowA__tip{k}", at(ARROW_LONG - 2.1), at(ARROW_LONG), n, "glow", 1.8, 0.5, taper=0.12)
    plate(m, "Arrow__flame", at(-0.9), at(0.6), front, "sky", 0.5, 0.5, taper=2.0)


def star_centaur():
    # Centaure des constellations (Secret), l'archer du Cosmos : robe châtaigne, armure bleu roi bordée d'or, casque à
    # cimier et barbe blanche. Élément fantastique : une constellation de lumière blanche sur les flancs de son armure,
    # un arc à corde de lumière et une flèche à pointe d'étoile
    m = new("StarCentaur", **STAR_CENTAUR)
    # Cheval
    m.box("Body__main", size=(5.8, 9.6, 5.0), at=(0, 2.8, 7.5), role="coat", chamfer=1.2)
    m.box("Body__rump", size=(6.6, 4.8, 5.5), at=(0, 6.6, 7.7), role="coat", chamfer=1.4)
    m.box("Body__chest", size=(6.6, 4.8, 5.8), at=(0, -2.5, 7.7), role="coat", chamfer=1.3)
    m.box("Body__peytral", size=(4.9, 1.0, 4.0), at=(0, -4.8, 7.7), role="blue", chamfer=0.4, taper=0.62, rot=(180, 0, 0))
    m.box("Body__peytralRim", size=(5.3, 0.8, 0.6), at=(0, -4.85, 9.6), role="gold", chamfer=0.15)
    m.box("Body__setting", size=(2.0, 0.5, 2.0), at=(0, -5.35, 7.9), role="gold", rot=(0, 45, 0), chamfer=0.15)
    m.box("BodyGlowA__gem", size=(1.15, 0.4, 1.15), at=(0, -5.65, 7.9), role="glow", rot=(0, 45, 0))
    # Armure du dos et de la croupe, en plaques qui se recouvrent
    m.box("Body__cloth", size=(6.5, 5.6, 1.5), at=(0, 2.0, 9.7), role="blue", chamfer=0.55)
    for j, (y, z, w) in enumerate(((5.0, 10.1, 6.8), (6.9, 9.95, 6.4), (8.5, 9.1, 5.4))):
        m.box(f"Body__croup{j}", size=(w, 2.3, 1.3), at=(0, y, z), role="blue", chamfer=0.45, rot=(-6 - 16 * j, 0, 0))
        m.box(f"Body__croupRim{j}", size=(w + 0.2, 0.5, 1.15), at=(0, y + 1.05, z - 0.15 - 0.2 * j), role="gold", chamfer=0.2, rot=(-6 - 16 * j, 0, 0))
    stars = ((0.4, 9.1, 0.95), (2.0, 7.8, 0.7), (3.8, 8.6, 1.15), (5.7, 7.9, 0.75), (5.0, 6.2, 0.7), (2.8, 6.0, 0.95))
    for side, s in (("L", 1), ("R", -1)):
        # Caparaçon : un pan de nuit bordé d'or, découpé en trois pointes
        m.box(f"Body__panel{side}", size=(0.9, 7.8, 4.6), at=(s * 3.0, 3.1, 7.7), role="night", chamfer=0.35)
        for j, y in enumerate((-0.8, 7.0)):
            m.box(f"Body__panelEnd{side}{j}", size=(1.0, 0.6, 4.7), at=(s * 3.0, y, 7.7), role="gold", chamfer=0.15)
        for j in range(3):
            y = 0.5 + 2.6 * j
            plate(m, f"Body__dag{side}{j}", (s * 3.0, y, 5.7), (s * 3.0, y, 3.7), (1, 0, 0), "night", 2.6, 0.8, taper=0.3, chamfer=0.15)
            for k, d in enumerate((-1, 1)):
                m.beam(f"Body__dagRim{side}{j}{k}", start=(s * 3.0, y + d * 1.3, 5.5), end=(s * 3.0, y, 3.55), role="gold", width=0.95, depth=0.5)
        x = s * 3.5
        for j, (a, b) in enumerate(((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 1))):
            m.beam(f"BodyGlowA__line{side}{j}", start=(x, *stars[a][:2]), end=(x, *stars[b][:2]), role="glow", width=0.2, depth=0.2)
        for j, (y, z, w) in enumerate(stars):
            m.box(f"BodyGlowA__star{side}{j}", size=(0.36, w * 0.8, w * 0.8), at=(x, y, z), role="glow", rot=(45, 0, 0))

    # Buste d'homme
    m.box("Torso__waist", size=(4.6, 3.5, 2.6), at=(0, -2.9, 10.6), role="coat", chamfer=0.6)
    m.box("Torso__belt", size=(5.0, 3.9, 0.9), at=(0, -2.9, 10.5), role="gold", chamfer=0.3)
    m.box("Torso__main", size=(7.0, 4.1, 4.6), at=(0, -2.9, 13.4), role="blue", chamfer=0.8, taper=0.72, rot=(180, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Torso__pec{side}", size=(2.9, 0.8, 2.1), at=(s * 1.5, -4.85, 14.2), role="blue", chamfer=0.35, rot=(0, s * 8, 0))
        m.box(f"Torso__edge{side}", size=(3.0, 0.6, 0.5), at=(s * 1.45, -4.95, 12.95), role="gold", chamfer=0.12, rot=(0, s * 14, 0))
        m.box(f"Torso__tasset{side}", size=(1.5, 0.6, 1.9), at=(s * 2.5, -4.75, 9.6), role="coatDark", chamfer=0.2, rot=(0, s * 12, 0))
    m.box("Torso__gorget", size=(4.4, 3.6, 1.0), at=(0, -2.9, 15.8), role="gold", chamfer=0.35)
    # Carquois en travers du dos
    a, b = ARROW_NOCK + ARROW_WAY * 2.5, ARROW_NOCK + ARROW_WAY * 10.2
    plate(m, "Torso__quiver", a, b, (0, 1, 0), "blueDark", 2.4, 2.1, taper=0.85, chamfer=0.4)
    plate(m, "Torso__quiverRim", a - ARROW_WAY * 0.2, a + ARROW_WAY * 0.7, (0, 1, 0), "gold", 2.8, 2.5, chamfer=0.3)
    plate(m, "Torso__quiverEnd", b - ARROW_WAY * 0.9, b + ARROW_WAY * 0.1, (0, 1, 0), "gold", 2.35, 2.1, chamfer=0.35)
    centaur_arrow(m)

    # Tête : visage sous un casque à nasal, sourcils durs
    y, z = -3.2, 18.3
    m.box("Head__main", size=(4.7, 4.1, 4.4), at=(0, y, z), role="coat", chamfer=0.7)
    m.box("Head__helm", size=(5.5, 4.9, 2.6), at=(0, y + 0.15, z + 1.75), role="blue", chamfer=0.9)
    m.box("Head__nape", size=(5.3, 1.6, 4.2), at=(0, y + 1.85, z - 0.2), role="blue", chamfer=0.5)
    m.box("Head__nasal", size=(0.95, 0.8, 2.5), at=(0, y - 2.35, z + 0.2), role="gold", chamfer=0.2)
    m.box("Head__mouth", size=(2.2, 0.3, 1.1), at=(0, y - 2.0, z - 1.65), role="maw")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.9, 3.0, 3.5), at=(s * 2.45, y - 0.7, z - 0.65), role="blue", chamfer=0.3, rot=(0, 0, 0))
        m.box(f"Head__cheekRim{side}", size=(1.0, 0.5, 3.3), at=(s * 2.42, y - 2.2, z - 0.7), role="gold", chamfer=0.15)
        m.box(f"Head__brow{side}", size=(2.9, 0.9, 0.85), at=(s * 1.4, y - 2.4, z + 1.1), role="gold", chamfer=0.2, rot=(0, -s * 19, 0))
        m.box(f"Head__eye{side}", size=(1.45, 0.35, 1.35), at=(s * 1.25, y - 2.03, z + 0.2), role="white", chamfer=0.1)
        m.box(f"Head__pupil{side}", size=(0.65, 0.3, 0.95), at=(s * 1.02, y - 2.2, z + 0.1), role="ink", chamfer=0.06)
        m.box(f"Head__shine{side}", size=(0.26, 0.2, 0.3), at=(s * 1.02 - 0.12, y - 2.36, z + 0.35), role="white")
        m.box(f"Head__stache{side}", size=(1.7, 0.7, 0.8), at=(s * 0.85, y - 2.3, z - 1.05), role="mane", chamfer=0.18, rot=(0, s * 20, 0))
        # Oreilles de cheval, par-dessus le casque
        m.beam(f"Ear{side}__main", start=(s * 2.4, y + 0.6, z + 1.9), end=(s * 4.0, y + 0.9, z + 3.9), role="coat", width=1.35, depth=0.85, taper=0.35, chamfer=0.15)
        m.beam(f"Ear{side}__inner", start=(s * 2.7, y + 0.15, z + 2.2), end=(s * 3.75, y + 0.4, z + 3.5), role="coatDark", width=0.7, depth=0.25, taper=0.4)
    # Barbe en trois étages (Jaw)
    for j, (w, dy, dz, h) in enumerate(((4.3, -1.5, -2.4, 1.5), (3.4, -1.8, -3.6, 1.7), (2.0, -1.95, -5.0, 1.8))):
        m.box(f"Jaw__beard{j}", size=(w, 1.7 - 0.3 * j, h), at=(0, y + dy, z + dz), role=("mane", "mane", "sky")[j], chamfer=0.3)
    # Cimier : une crinière dressée, du blanc au bleu ciel, qui retombe dans la nuque
    m.box("Plume__rail", size=(1.0, 4.6, 0.8), at=(0, y + 0.3, z + 3.15), role="gold", chamfer=0.2)
    for j in range(8):
        f = j / 7
        t = math.radians(38 - 150 * f)
        way = Vector((0, -math.sin(t), math.cos(t)))
        a = Vector((0, y + 0.5, z + 0.9)) + Vector((0, way.y * 2.3, way.z * 2.2))
        long = 2.5 + 1.9 * math.sin(math.pi * min(1, 0.25 + 0.75 * f))
        plate(m, f"Plume__root{j}", a, a + way * long * 0.66, (1, 0, 0), "mane", 1.5, 1.35 - 0.1 * (j % 2), taper=1.45, chamfer=0.15)
        plate(m, f"Plume__tip{j}", a + way * long * 0.6, a + way * long, (1, 0, 0), "sky", 2.1, 1.15 - 0.1 * (j % 2), taper=0.7, chamfer=0.25)

    for side, s in (("L", 1), ("R", -1)):
        # Bras : épaulière à deux étages, bras nu, canon d'avant-bras, poing
        sh, el, ha = Vector((s * 4.5, -2.9, 14.5)), Vector((s * 6.3, -2.7, 10.9)), Vector((s * 6.8, -6.0, 9.6))
        A, F = f"Arm{side}", f"Forearm{side}"
        m.box(f"{A}__pauldron", size=(3.3, 3.7, 2.3), at=tuple(sh + Vector((s * 0.4, 0, 0.7))), role="blue", chamfer=0.6, rot=(0, s * 16, 0))
        m.box(f"{A}__pauldronRim", size=(3.2, 3.9, 0.6), at=tuple(sh + Vector((s * 0.75, 0, -0.45))), role="gold", chamfer=0.2, rot=(0, s * 16, 0))
        m.box(f"{A}__spike", size=(1.0, 1.0, 1.6), at=tuple(sh + Vector((s * 1.1, 0, 2.2))), role="gold", taper=0.35, chamfer=0.12, rot=(0, s * 24, 0))
        m.beam(f"{A}__arm", start=tuple(sh), end=tuple(el), role="coat", width=2.0, depth=2.0, chamfer=0.45)
        m.box(f"{F}__elbow", size=(2.0, 2.0, 2.0), at=tuple(el), role="coat", chamfer=0.5)
        m.beam(f"{F}__arm", start=tuple(el), end=tuple(ha), role="coat", width=1.7, depth=1.7, chamfer=0.35)
        m.beam(f"{F}__bracer", start=tuple(el.lerp(ha, 0.3)), end=tuple(el.lerp(ha, 0.78)), role="blue", width=2.2, depth=2.2, taper=0.88, chamfer=0.4)
        m.beam(f"{F}__cuff", start=tuple(el.lerp(ha, 0.24)), end=tuple(el.lerp(ha, 0.38)), role="gold", width=2.4, depth=2.4, chamfer=0.4)
        m.box(f"{F}__fist", size=(1.9, 1.8, 1.9), at=tuple(ha + Vector((0, -0.5, 0))), role="coat", chamfer=0.4)
        # Jambes : cuisse, genouillère et jambière d'armure, fanon blanc, sabot
        for end, ly in (("F", -2.6), ("B", 7.0)):
            L, x, k = f"Leg{end}{side}", s * 2.2, (-0.25 if end == "F" else 0.55)
            m.beam(f"{L}__thigh", start=(x, ly, 6.4), end=(x, ly + k, 3.6), role="coat", width=2.6, depth=3.2, taper=0.76, chamfer=0.65)
            m.beam(f"{L}__shin", start=(x, ly + k, 3.8), end=(x, ly, 1.0), role="coatDark", width=1.5, depth=1.6, chamfer=0.3)
            m.beam(f"{L}__greave", start=(x, ly + k - 0.35, 3.7), end=(x, ly - 0.4, 1.7), role="blue", width=1.9, depth=1.5, taper=0.9, chamfer=0.3)
            m.box(f"{L}__knee", size=(1.9, 1.5, 1.3), at=(x, ly + k - 0.65, 4.0), role="gold", chamfer=0.35)
            for j, (dx, dy) in enumerate(((0.8, 0.2), (-0.8, 0.2), (0, 0.95))):
                m.beam(f"{L}__fringe{j}", start=(x + dx * 0.6, ly + dy * 0.6, 1.9), end=(x + dx * 1.35, ly + dy * 1.4, 0.8), role="mane", width=0.95, depth=0.65, taper=0.4, chamfer=0.1)
            m.prism(f"{L}__hoof", radius=1.25, height=1.0, at=(x, ly - 0.15, 0.5), role="goldDark", sides=8, taper=0.84)
    centaur_bow(m)
    # Queue : un panache de comète
    m.beam("Tail__root", start=(0, 8.4, 8.7), end=(0, 9.8, 9.7), role="coat", width=1.7, depth=1.7, chamfer=0.35)
    for j, (x, lift, long, w) in enumerate(((0, 0.4, 1.1, 3.4), (0.7, -0.2, 1.03, 3.4), (-0.7, -0.2, 1.03, 3.4), (0.25, -0.9, 0.93, 3.3), (-0.25, -1.5, 0.84, 3.2))):
        pts = [(x * 0.4, 9.3, 9.4 + 0.3 * lift), (x, 9.3 + 1.7 * long, 10.3 + lift), (x * 1.1, 9.3 + 3.2 * long, 9.2 + lift), (x * 1.2, 9.3 + 3.7 * long, 7.0 + lift * 0.6), (x * 0.7, 9.3 + 4.1 * long, 4.4 + lift * 0.2)]
        lock(m, f"Tail__lock{j}", pts, (1, 0, 0), ("mane", "mane", "sky", "sky"), w, 1.15 - 0.1 * (j % 2))
    m.box("Tail__heart", size=(2.9, 3.6, 3.4), at=(0, 11.6, 10.5), role="mane", chamfer=0.95)
    return m


# Centre du trou noir, et plan de son disque (penché vers l'avant et sur le côté)
HOLE = Vector((0, -4.5, 13.0))
DISK_TILT = Matrix.Rotation(math.radians(13), 3, "Y") @ Matrix.Rotation(math.radians(13), 3, "X")
MOON_HUB, MOON_FAR = Vector((0, -1.5, 27.0)), 11.4  # les petites planètes tournent autour des cornes
MOONS = {f"Moon{k + 1}": MOON_HUB + Vector((math.cos(a), math.sin(a), 0)) * MOON_FAR for k, a in enumerate(map(math.radians, (-32, 208, 88)))}


def devourer_hole(m):
    # Trou noir : un puits d'encre bordé de roche, un anneau de feu en tourbillon (Ring) et un disque qui passe devant (Disk)
    front = Vector((0, -1, 0))
    for j in range(10):
        a = math.radians(36 * j + 18)
        c = HOLE + Vector((math.cos(a) * 4.35, 0.35, math.sin(a) * 4.35))
        m.box(f"Torso__rim{j}", size=(3.0, 2.2, 1.7), at=tuple(c), role="night", chamfer=0.35, rot=(0, -math.degrees(a) + 90, 0))
    m.prism("Torso__well", radius=3.9, height=1.6, at=tuple(HOLE + Vector((0, 0.25, 0))), role="ink", sides=12, rot=(90, 0, 0))
    m.prism("Ring__core", radius=3.2, height=0.5, at=tuple(HOLE + front * 0.65), role="ink", sides=12, rot=(90, 0, 0))
    for j in range(12):
        a = math.radians(30 * j)
        way = Vector((-math.sin(a), 0, math.cos(a)))
        out = Vector((math.cos(a), 0, math.sin(a)))
        c = HOLE + out * 3.3 + front * 0.75
        tail = 0.75 if j % 3 == 0 else 0.3  # trois bras plus longs, pour voir l'anneau tourner
        plate(m, f"RingGlowA__arm{j}", c - way * 1.15 + out * 0.25, c + way * 1.15 - out * tail, (0, 1, 0), "glow", 1.15, 0.5)
    n = 16
    for j in range(n):
        a = math.radians(360 / n * j)
        out = DISK_TILT @ Vector((math.cos(a), math.sin(a), 0))
        way = DISK_TILT @ Vector((-math.sin(a), math.cos(a), 0))
        up = DISK_TILT @ Vector((0, 0, 1))
        wide = 1.5 if j % 4 else 2.1
        plate(m, f"DiskGlowA__b{j}", HOLE + out * 4.7 - way * 1.05, HOLE + out * 4.7 + way * 1.05, up, "glow", wide, 0.5)
        plate(m, f"Disk__in{j}", HOLE + out * 3.75 - way * 0.85, HOLE + out * 3.75 + way * 0.85, up, "flare", 0.8, 0.62)


def devourer_hand(m, piece, at, way, s, size):
    # Poing ouvert : paume et trois griffes qui partent dans le sens `way`, pouce vers l'intérieur
    way = Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(way).normalized()
    at = Vector(at)
    plate(m, f"{piece}__palm", at - way * size * 0.5, at + way * size * 0.55, up, "violet", size * 1.25, size * 0.8, chamfer=size * 0.16)
    for j, d in enumerate((-0.42, 0, 0.42)):
        a = at + side * d * size + way * size * 0.4
        b = a + way * size * 0.65 + side * d * size * 0.25
        plate(m, f"{piece}__finger{j}", a, b, up, "dark", size * 0.4, size * 0.48, chamfer=size * 0.08)
        plate(m, f"{piece}__claw{j}", b - way * 0.1, b + way * size * 0.6 - up * size * 0.22, up, "horn", size * 0.34, size * 0.36, taper=0.25)
    inner = side if side.x * s < 0 else -side
    a = at + inner * size * 0.55 - way * size * 0.1
    plate(m, f"{piece}__thumb", a, a + (inner * 0.7 + way) * size * 0.45, up, "dark", size * 0.4, size * 0.45, chamfer=size * 0.08)


def star_devourer():
    # Dévoreur d'étoiles (Secret), le roi du Cosmos : un colosse violet voûté, quatre bras, quatre yeux de braise, deux
    # grandes cornes et une gueule à crocs. Élément fantastique : un trou noir dans la poitrine, son disque de feu
    # orange, et trois petites planètes qui tournent autour de ses cornes en attendant d'être avalées
    m = new("StarDevourer", **STAR_DEVOURER)
    # Bassin et jambes courtes
    m.box("Body__pelvis", size=(7.6, 5.6, 4.0), at=(0, 0.6, 8.0), role="dark", chamfer=0.9)
    m.box("Body__belt", size=(3.0, 1.0, 3.4), at=(0, -2.5, 7.2), role="plate", chamfer=0.35, taper=0.55, rot=(180, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        L, x = f"LegB{side}", s * 3.5
        m.beam(f"{L}__thigh", start=(x * 0.92, 0.6, 8.0), end=(x * 1.12, -0.7, 4.4), role="violet", width=4.3, depth=4.6, taper=0.86, chamfer=0.9)
        m.beam(f"{L}__shin", start=(x * 1.12, -0.5, 4.6), end=(x * 1.15, 0.3, 1.2), role="dark", width=3.3, depth=3.5, taper=1.1, chamfer=0.6)
        m.box(f"{L}__knee", size=(3.0, 1.4, 2.6), at=(x * 1.13, -2.5, 4.5), role="plate", chamfer=0.45, taper=0.7)
        m.box(f"{L}__foot", size=(4.4, 5.4, 1.9), at=(x * 1.16, -0.6, 0.95), role="violet", chamfer=0.5)
        for j, d in enumerate((-1.4, 0, 1.4)):
            m.box(f"{L}__toe{j}", size=(1.15, 1.9, 1.15), at=(x * 1.16 + d, -3.8, 0.88), role="horn", chamfer=0.25, taper=0.5, rot=(90, 0, 0))

    # Buste : taille serrée, dos et épaules énormes, penché en avant
    m.box("Torso__waist", size=(7.2, 5.4, 4.2), at=(0, 0.2, 10.6), role="violet", chamfer=0.9)
    m.box("Torso__main", size=(12.4, 7.4, 8.0), at=(0, -0.4, 15.4), role="violet", chamfer=1.4, taper=0.72, rot=(180, 0, 0))
    m.box("Torso__hump", size=(10.4, 6.0, 4.4), at=(0, 1.6, 19.0), role="dark", chamfer=1.3)
    for j in range(2):
        m.box(f"Torso__ab{j}", size=(4.6 - 0.8 * j, 0.9, 1.1), at=(0, -2.7 + 0.1 * j, 10.3 - 1.4 * j), role="dark", chamfer=0.25)
    # Épines du dos, du cou aux reins, fendues de braise
    for j, (y, z, h, t) in enumerate(((2.6, 21.6, 3.4, -24), (5.0, 19.4, 4.2, -52), (4.5, 15.8, 3.6, -74), (3.3, 12.4, 2.8, -88))):
        m.box(f"Torso__spine{j}", size=(1.9, 2.0, h), at=(0, y, z), role="plate", taper=0.35, chamfer=0.25, rot=(t, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        # Omoplates et plaque de reins, fissures de braise de chaque côté des épines
        m.box(f"Torso__blade{side}", size=(3.6, 1.8, 4.4), at=(s * 3.3, 3.9, 18.2), role="plate", chamfer=0.6, rot=(-14, 0, s * 14))
        m.box(f"Torso__flank{side}", size=(1.5, 4.6, 3.4), at=(s * 4.0, 0.6, 11.4), role="dark", chamfer=0.4, rot=(0, s * 14, 0))
        for j, (x0, z0, x1, z1) in enumerate(((3.3, 16.2, 2.3, 14.8), (2.3, 15.0, 3.3, 13.5), (3.3, 13.7, 2.5, 12.2))):
            plate(m, f"TorsoGlowA__crack{side}{j}", (s * x0, 3.0, z0), (s * x1, 3.0, z1), (0, 1, 0), "glow", 0.55, 0.9 + 0.4 * j)
        # Fissures de la poitrine, qui partent du trou noir
        for j, (x0, z0, x1, z1) in enumerate(((3.6, 16.2, 4.5, 17.1), (4.4, 16.9, 4.5, 18.1), (4.6, 14.6, 5.7, 15.3))):
            plate(m, f"TorsoGlowA__chest{side}{j}", (s * x0, -4.05, z0), (s * x1, -4.05, z1), (0, 1, 0), "glow", 0.5, 0.5)
    m.box("Body__tailplate", size=(3.4, 1.2, 3.6), at=(0, 3.3, 7.4), role="plate", chamfer=0.4, taper=0.5, rot=(180, 0, 0))
    devourer_hole(m)

    # Tête basse, en avant des épaules
    y, z = -4.4, 22.0
    m.box("Head__neck", size=(5.6, 4.8, 4.6), at=(0, -2.1, 20.4), role="dark", chamfer=0.8)
    m.box("Head__main", size=(7.6, 6.2, 4.6), at=(0, y, z + 0.9), role="violet", chamfer=1.0)
    m.box("Head__crown", size=(5.4, 5.0, 1.4), at=(0, y + 0.3, z + 3.3), role="plate", chamfer=0.5, taper=0.75)
    m.box("Head__muzzle", size=(5.6, 1.6, 1.9), at=(0, y - 3.4, z - 0.35), role="violet", chamfer=0.45)
    m.box("Head__maw", size=(5.8, 4.6, 1.6), at=(0, y - 0.8, z - 1.7), role="maw")
    for d in (-0.55, 0.55):
        m.box(f"Head__nostril{'L' if d > 0 else 'R'}", size=(0.5, 0.3, 0.6), at=(d, y - 4.2, z + 0.05), role="ink")
    m.box("Jaw__main", size=(7.0, 5.6, 1.9), at=(0, y - 0.9, z - 3.0), role="dark", chamfer=0.6)
    m.box("Jaw__chin", size=(3.4, 1.2, 1.9), at=(0, y - 3.8, z - 3.3), role="plate", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(3.9, 1.6, 1.2), at=(s * 2.0, y - 3.0, z + 2.5), role="plate", chamfer=0.3, rot=(0, -s * 24, 0))
        for j, (ex, ez, w, h) in enumerate(((1.75, 1.35, 2.0, 0.95), (3.1, 0.2, 1.0, 0.6))):
            # Yeux : deux fentes de braise de chaque côté, dans une orbite noire
            m.box(f"Head__socket{side}{j}", size=(w + 0.6, 0.4, h + 0.55), at=(s * ex, y - 3.05, z + ez), role="ink", chamfer=0.12, rot=(0, -s * 20, 0))
            m.box(f"HeadGlowA__eye{side}{j}", size=(w, 0.4, h), at=(s * ex, y - 3.25, z + ez), role="glow", rot=(0, -s * 20, 0))
        for j, (dx, h) in enumerate(((0.8, 1.2), (2.3, 1.8))):
            m.box(f"Head__fang{side}{j}", size=(0.9, 0.9, h), at=(s * dx, y - 3.6, z - 1.3 - h / 2), role="horn", taper=0.3, rot=(180, 0, 0))
        m.box(f"Jaw__tusk{side}", size=(1.3, 1.3, 3.0), at=(s * 3.1, y - 3.3, z - 1.3), role="horn", taper=0.3, chamfer=0.15, rot=(8, s * 10, 0))
        # Cornes en croissant : elles sortent des tempes, s'écartent puis se referment au-dessus de la tête
        line = [(3.0, -4.0, 23.4), (5.4, -3.8, 23.9), (7.0, -4.0, 26.0), (6.8, -4.4, 28.6), (5.0, -5.0, 30.6)]
        wide = (2.5, 2.3, 1.9, 1.4, 0.3)
        pts = [Vector((s * a, b, c)) for a, b, c in line]
        for j in range(4):
            way = (pts[j + 1] - pts[j]) * (0.1 if j else 0)
            plate(m, f"Head__horn{side}{j}", pts[j] - way, pts[j + 1], (0, 1, 0), ("plate", "horn", "horn", "horn")[j], wide[j], wide[j] * 0.92, taper=wide[j + 1] / wide[j], chamfer=0.2)

        # Grands bras : épaule en plaques, avant-bras énorme fendu de braise
        sh, el, ha = Vector((s * 6.8, 0.2, 17.8)), Vector((s * 11.0, 1.0, 12.8)), Vector((s * 11.7, -2.4, 7.8))
        A, F = f"Arm{side}", f"Forearm{side}"
        m.beam(f"{A}__arm", start=tuple(sh), end=tuple(el), role="violet", width=3.9, depth=4.1, taper=0.86, chamfer=0.8)
        m.box(f"{A}__pad", size=(5.2, 6.0, 3.4), at=(s * 8.0, 0.2, 19.2), role="plate", chamfer=1.0, rot=(0, s * 24, 0))
        m.box(f"{A}__pad2", size=(4.6, 5.2, 2.2), at=(s * 9.3, 0.3, 16.9), role="dark", chamfer=0.6, rot=(0, s * 30, 0))
        for j, (dx, dy, h) in enumerate(((0.2, -1.4, 2.6), (0.9, 1.4, 3.2))):
            m.box(f"{A}__spike{j}", size=(1.5, 1.5, h), at=(s * (8.6 + dx), dy, 21.6 + 0.1 * j), role="horn", taper=0.3, chamfer=0.15, rot=(0, s * 24, 0))
        m.box(f"{F}__elbow", size=(3.5, 3.5, 3.5), at=tuple(el), role="dark", chamfer=0.8)
        m.beam(f"{F}__arm", start=tuple(el), end=tuple(ha), role="violet", width=4.0, depth=4.2, taper=1.12, chamfer=0.8)
        d = (ha - el).normalized()
        out = Vector((s, 0, 0))
        m.beam(f"{F}__guard", start=tuple(el.lerp(ha, 0.2) + out * 1.2), end=tuple(el.lerp(ha, 0.95) + out * 1.3), role="plate", width=2.8, depth=3.4, taper=1.1, chamfer=0.6)
        for j in range(2):
            c = el.lerp(ha, 0.42 + 0.34 * j) + out * 2.75
            plate(m, f"{F}GlowA__crack{j}", c - d * 0.8 + Vector((0, 0.7, 0)), c + d * 0.8 - Vector((0, 0.7, 0)), out, "glow", 0.55, 0.5)
        devourer_hand(m, F, ha + d * 1.6, (d + Vector((0, -0.25, -0.1))), s, 3.0)

        # Petits bras : ils encadrent le trou noir, griffes tendues vers lui
        sh, el, ha = Vector((s * 4.4, -0.8, 11.4)), Vector((s * 7.4, -3.4, 8.6)), Vector((s * 7.6, -7.6, 10.4))
        A, F = f"ArmB{side}", f"ForearmB{side}"
        m.beam(f"{A}__arm", start=tuple(sh), end=tuple(el), role="dark", width=2.4, depth=2.4, chamfer=0.5)
        m.box(f"{F}__elbow", size=(2.3, 2.3, 2.3), at=tuple(el), role="dark", chamfer=0.5)
        m.beam(f"{F}__arm", start=tuple(el), end=tuple(ha), role="violet", width=2.2, depth=2.2, chamfer=0.45)
        m.beam(f"{F}__cuff", start=tuple(el.lerp(ha, 0.45)), end=tuple(el.lerp(ha, 0.85)), role="plate", width=2.8, depth=2.8, chamfer=0.5)
        devourer_hand(m, F, ha + Vector((-s * 0.1, -0.7, 0.7)), (-s * 0.55, -0.45, 0.75), s, 2.1)

    # Petites planètes : une de glace à anneau, une rose à cratères, une de sable rayée
    for name, role, r in (("Moon1", "ice", 1.75), ("Moon2", "rose", 1.6), ("Moon3", "sand", 1.9)):
        c = MOONS[name]
        for j, (a, b) in enumerate(((2, 1.5), (1.5, 2))):
            m.box(f"{name}__ball{j}", size=(r * a, r * a, r * b), at=tuple(c), role=role, chamfer=r * 0.36)
        m.box(f"{name}__ballY", size=(r * 1.5, r * 1.9, r * 1.5), at=tuple(c), role=role, chamfer=r * 0.3)
    m.prism("Moon1__ring", radius=3.1, height=0.4, at=tuple(MOONS["Moon1"]), role="frost", sides=10, rot=(16, 14, 0))
    for j, (x, y, z, w) in enumerate(((0.5, -1, 0.35, 1.0), (-0.55, -1, -0.45, 0.7), (-1, 0.2, 0.4, 0.9), (1, 0.3, -0.3, 1.0), (0.2, 1, 0.3, 1.1))):
        flat_x = abs(x) == 1
        m.box(f"Moon2__crater{j}", size=(0.4 if flat_x else w, w if flat_x else 0.4, w), at=tuple(MOONS["Moon2"] + Vector((x, y, z)) * 1.55), role="roseDark", chamfer=0.1)
    for j, (dz, w) in enumerate(((0.75, 3.75), (-0.35, 4.0))):
        m.prism(f"Moon3__band{j}", radius=w / 2 * 1.13, height=0.6, at=tuple(MOONS["Moon3"] + Vector((0, 0, dz))), role="sandDark", sides=8, turn=22.5)
    return m


BUILDERS = {"LittleAlien": little_alien, "AstroPup": astro_pup, "NebulaJelly": nebula_jelly, "PlanetCat": planet_cat, "GalaxyPeacock": galaxy_peacock, "CometMantis": comet_mantis, "StarCentaur": star_centaur, "StarDevourer": star_devourer}

# Pivot de chaque pièce, en unités du modèle
PIVOTS = {
    "LittleAlien": {
        "Body": (0, 0, 3.0), "Head": (0, 0.2, 5.0), "Tail": (0, 1.9, 2.3), "ArmL": (1.9, -0.1, 4.2), "ArmR": (-1.9, -0.1, 4.2),
        "LegBL": (1.25, 0.1, 2.3), "LegBR": (-1.25, 0.1, 2.3), "EarL": (2.7, 0.7, 8.3), "EarR": (-2.7, 0.7, 8.3),
        "EyeL": (1.5, -0.2, 9.0), "EyeM": (0, 0.1, 9.0), "EyeR": (-1.5, -0.2, 9.0),
    },
    "AstroPup": {
        "Body": (0, 0.6, 3.2), "Head": (0, -1.8, 6.4), "Jaw": (0, -5.1, 7.1), "Visor": (0, -2.9, 8.8), "Tail": (0, 3.1, 4.9),
        "EarL": (2.1, -1.9, 10.9), "EarR": (-2.1, -1.9, 10.9), "LegFL": (1.45, -1.35, 3.7), "LegFR": (-1.45, -1.35, 3.7),
        "LegBL": (1.45, 2.55, 3.7), "LegBR": (-1.45, 2.55, 3.7), "FlameL": (1.15, 3.2, 6.68), "FlameR": (-1.15, 3.2, 6.68),
    },
    "NebulaJelly": {
        "Body": (0, 0, 8.2), "Head": (0, 0, 9.1), "FlapF": (0, -4.25, 9.45), "FlapB": (0, 4.25, 9.45), "FlapL": (4.45, 0, 9.45),
        "FlapR": (-4.45, 0, 9.45), "Arm1L": (2.5, -2.3, 8.1), "Tip1L": (2.7, -2.2, 4.0), "Arm1R": (-2.5, -2.3, 8.1), "Tip1R": (-2.7, -2.2, 4.0),
        "Arm2L": (2.7, 2.4, 8.1), "Tip2L": (3.3, 2.7, 4.8), "Arm2R": (-2.7, 2.4, 8.1), "Tip2R": (-3.3, 2.7, 4.8), "Arm3L": (1.05, 0, 7.5),
        "Tip3L": (1.05, 0.4, 4.2), "Arm3R": (-1.05, 0, 7.5), "Tip3R": (-1.05, 0.4, 4.2), "Star1": (1.6, -1.5, 12.7), "Star2": (-1.6, -1.3, 12.7),
        "Star3": (1.5, 1.5, 12.7), "Star4": (-1.5, 1.6, 12.7),
    },
    "PlanetCat": {
        "Body": (0, 0, 3.2), "Head": (0, 0.6, 6.0), "EarL": (3.0, -1.2, 11.3), "EarR": (-3.0, -1.2, 11.3), "Tail": (0, 4.6, 3.0),
        "LegFL": (3.0, -2.4, 2.7), "LegFR": (-3.0, -2.4, 2.7), "LegBL": (3.0, 2.9, 2.7), "LegBR": (-3.0, 2.9, 2.7),
        "Ring": (0, 0, 5.9), "Moon": (0, 0, 7.5),
    },
    "GalaxyPeacock": {
        "Body": (0, 0.2, 4.2), "Head": (0, -1.8, 8.9), "Plume": (0, -2.6, 16.3), "WingL": (3.6, -2.2, 8.2), "WingR": (-3.6, -2.2, 8.2),
        "LegBL": (1.7, 0.2, 3.6), "LegBR": (-1.7, 0.2, 3.6), "Tail": tuple(PEACOCK_HUB), **{f"Fan{k + 1}": tuple(PEACOCK_HUB) for k in range(PEACOCK_PLUMES)},
    },
    "CometMantis": {
        "Body": (0, 1.0, 7.0), "Head": (0, -3.5, 12.9), "Jaw": (0, -5.4, 13.0), "EarL": (1.2, -4.6, 17.4), "EarR": (-1.2, -4.6, 17.4),
        "ArmL": (2.2, -3.4, 11.2), "ArmR": (-2.2, -3.4, 11.2), "ForearmL": (5.6, -4.6, 9.4), "ForearmR": (-5.6, -4.6, 9.4),
        "FlameL": (6.9, -4.2, 16.0), "FlameR": (-6.9, -4.2, 16.0), "Tail": (0, 3.2, 7.2), "TailTip": (0, 9.3, 6.9),
        "LegFL": (2.0, -0.9, 6.4), "LegFR": (-2.0, -0.9, 6.4), "LegBL": (2.0, 2.9, 6.4), "LegBR": (-2.0, 2.9, 6.4),
        "WingL": (1.5, 0.6, 9.4), "WingR": (-1.5, 0.6, 9.4), "WingTipL": (1.5, 0.9, 9.0), "WingTipR": (-1.5, 0.9, 9.0),
    },
    "StarCentaur": {
        "Body": (0, 2.2, 7.4), "Torso": (0, -2.9, 10.2), "Head": (0, -2.9, 16.2), "Jaw": (0, -3.4, 16.8), "Plume": (0, -2.9, 21.2),
        "EarL": (2.4, -2.6, 20.2), "EarR": (-2.4, -2.6, 20.2), "ArmL": (4.5, -2.9, 14.5), "ArmR": (-4.5, -2.9, 14.5),
        "ForearmL": (6.3, -2.7, 10.9), "ForearmR": (-6.3, -2.7, 10.9), "Bow": tuple(BOW_GRIP), "BowU": (6.8, -6.6, 10.5), "BowD": (6.8, -6.6, 8.7),
        "StringU": (4.85, -6.6, 17.2), "StringD": (4.85, -6.6, 2.0), "Arrow": tuple(ARROW_NOCK), "Tail": (0, 8.8, 8.9),
        "LegFL": (2.2, -2.6, 6.2), "LegFR": (-2.2, -2.6, 6.2), "LegBL": (2.2, 7.0, 6.2), "LegBR": (-2.2, 7.0, 6.2),
    },
    "StarDevourer": {
        "Body": (0, 0.6, 8.0), "Torso": (0, 0.4, 9.6), "Head": (0, -1.6, 20.2), "Jaw": (0, -2.8, 19.8), "Ring": tuple(HOLE), "Disk": tuple(HOLE),
        "ArmL": (6.8, 0.2, 17.8), "ArmR": (-6.8, 0.2, 17.8), "ForearmL": (11.0, 1.0, 12.8), "ForearmR": (-11.0, 1.0, 12.8),
        "ArmBL": (4.4, -0.8, 11.4), "ArmBR": (-4.4, -0.8, 11.4), "ForearmBL": (7.4, -3.4, 8.6), "ForearmBR": (-7.4, -3.4, 8.6),
        "LegBL": (3.2, 0.6, 7.6), "LegBR": (-3.2, 0.6, 7.6), **{k: tuple(v) for k, v in MOONS.items()},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "LittleAlien": {"EarL": "Head", "EarR": "Head", "EyeL": "Head", "EyeM": "Head", "EyeR": "Head"},
    "AstroPup": {"Jaw": "Head", "Visor": "Head", "EarL": "Head", "EarR": "Head"},
    "NebulaJelly": {
        "FlapF": "Head", "FlapB": "Head", "FlapL": "Head", "FlapR": "Head",
        "Tip1L": "Arm1L", "Tip1R": "Arm1R", "Tip2L": "Arm2L", "Tip2R": "Arm2R", "Tip3L": "Arm3L", "Tip3R": "Arm3R",
    },
    "PlanetCat": {"EarL": "Head", "EarR": "Head"},
    "GalaxyPeacock": {"Plume": "Head", **{f"Fan{k + 1}": "Tail" for k in range(PEACOCK_PLUMES)}},
    "CometMantis": {
        "Jaw": "Head", "EarL": "Head", "EarR": "Head", "ForearmL": "ArmL", "ForearmR": "ArmR", "FlameL": "ForearmL", "FlameR": "ForearmR",
        "TailTip": "Tail",
    },
    "StarCentaur": {
        "Head": "Torso", "Jaw": "Head", "Plume": "Head", "EarL": "Head", "EarR": "Head", "ArmL": "Torso", "ArmR": "Torso", "ForearmL": "ArmL",
        "ForearmR": "ArmR", "Bow": "ForearmL", "BowU": "Bow", "BowD": "Bow", "StringU": "BowU", "StringD": "BowD", "Arrow": "Torso",
    },
    "StarDevourer": {
        "Head": "Torso", "Jaw": "Head", "Ring": "Torso", "Disk": "Torso", "ArmL": "Torso", "ArmR": "Torso", "ForearmL": "ArmL", "ForearmR": "ArmR",
        "ArmBL": "Torso", "ArmBR": "Torso", "ForearmBL": "ArmBL", "ForearmBR": "ArmBR", "Moon1": "Torso", "Moon2": "Torso", "Moon3": "Torso",
    },
}
