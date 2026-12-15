# Pets du Cosmos (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par cosmos_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans cosmos_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# À partir de cette zone, les formes sont un peu moins cubiques (demande de Chouaib du 15 déc., doc 03 §4) : toujours du
# low-poly à facettes, mais les gros volumes ont des angles largement coupés (`soft`) et les membres s'affinent (`limb`).

# (dans le jeu, le Neon violace le rose : les boules des antennes y sont en #FF5080)
LITTLE_ALIEN = dict(
    skin=fur("#9FE02B"), shade=fur("#74B81F"), belly=fur("#E6F79A"), spot=fur("#2BA39B"), maw=flat("#390E2C"),
    tongue=flat("#FF7FA8"), glow=flat("#FF4FC3"),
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


BUILDERS = {"LittleAlien": little_alien}

# Pivot de chaque pièce, en unités du modèle
PIVOTS = {
    "LittleAlien": {
        "Body": (0, 0, 3.0), "Head": (0, 0.2, 5.0), "Tail": (0, 1.9, 2.3), "ArmL": (1.9, -0.1, 4.2), "ArmR": (-1.9, -0.1, 4.2),
        "LegBL": (1.25, 0.1, 2.3), "LegBR": (-1.25, 0.1, 2.3), "EarL": (2.7, 0.7, 8.3), "EarR": (-2.7, 0.7, 8.3),
        "EyeL": (1.5, -0.2, 9.0), "EyeM": (0, 0.1, 9.0), "EyeR": (-1.5, -0.2, 9.0),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "LittleAlien": {"EarL": "Head", "EarR": "Head", "EyeL": "Head", "EyeM": "Head", "EyeR": "Head"},
}
