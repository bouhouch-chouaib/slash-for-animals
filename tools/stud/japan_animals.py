import math

from mathutils import Vector

# Animaux du Japon féodal (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par japan_animals.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans japan_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Créatures des légendes japonaises (liste du 15 déc. avec Chouaib). Décor rosé de fin d'après-midi, vermillon et
# cerisiers : chacune a sa propre couleur de lumière.

# Papier violet à bande crème, bambou, perles de lumière rose (dans le jeu, le Neon est en #EE6A98)
UMBRELLA = dict(
    paper=fur("#7A3FC4"), paperLight=fur("#9557DC"), paperDark=fur("#572A96"), cream=fur("#FFEFD2"), inside=flat("#2E1650"),
    wood=fur("#B9793F"), woodDark=fur("#7C4A26"), skin=fur("#F7D3AE"), skinShade=fur("#E5B78C"), tongue=fur("#FF7FA6"),
    tongueDark=flat("#DB5580"), iris=flat("#8A4BDB"), blush=flat("#FF8FB2"), strap=flat("#E0452B"), glow=flat("#FF7AC8"),
)
UMBRELLA_TOP = (0, 0, 11.2)  # haut du manche : les huit pans pivotent autour
UMBRELLA_REST = 24  # inclinaison des pans au repos (degrés) ; ouverts, ils montent vers 45
UMBRELLA_EDGE = 0.55  # du manche au haut d'un pan


def umbrella_pan(az, tilt=UMBRELLA_REST):
    # Repère d'un pan : (u en travers, s vers le bas le long du pan, v vers le dehors) → place et rotation d'un bloc
    t, a = math.radians(tilt), math.radians(az)

    def at(u, s, v=0.0):
        x, y, z = u, -(UMBRELLA_EDGE + s * math.sin(t) + v * math.cos(t)), -s * math.cos(t) + v * math.sin(t)
        return (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), UMBRELLA_TOP[2] + z)

    return at, (-tilt, 0, az)


def haunted_umbrella():
    # Parapluie hanté (Éthéré) : un vieux parapluie de papier à moitié fermé, posé sur une seule jambe chaussée d'une
    # sandale de bois. Huit pans en gradins autour du manche : celui de devant porte le visage (Head : un seul gros œil,
    # une bouche de travers, la langue qui pend), les sept autres (Flap1 à Flap7) s'écartent quand il s'ouvre ; un pan
    # sur deux passe dessous, comme des plis. Une bande crème fait le tour, deux pièces recousues, une perle de lumière
    # rose au bout de chaque baleine (elles font une ronde quand il s'ouvre)
    m = new("HauntedUmbrella", **UMBRELLA)  # noqa: F821
    top = UMBRELLA_TOP[2]
    # Manche, doublure sombre (on ne voit pas le vide entre les pans), capuchon et pointe nouée
    m.prism("Body__shaft", radius=0.42, height=6.8, at=(0, 0, 7.8), role="wood", sides=8)
    for k, (r, z) in enumerate(((2.0, 5.5), (1.6, 6.9), (1.1, 8.3), (0.75, 9.7))):
        m.prism(f"Body__lining{k}", radius=r, height=1.5, at=(0, 0, z), role="inside", sides=8, turn=22.5)
    m.prism("Body__cap", radius=1.35, height=0.7, at=(0, 0, top + 0.15), role="paperDark", sides=8, turn=22.5)
    m.prism("Body__cap2", radius=0.95, height=0.5, at=(0, 0, top + 0.7), role="cream", sides=8, turn=22.5)
    m.box("Body__tip", size=(0.7, 0.7, 1.1), at=(0, 0, top + 1.4), role="wood", chamfer=0.15)
    m.box("Body__knot", size=(1.0, 1.0, 0.35), at=(0, 0, top + 1.15), role="strap", chamfer=0.1)

    rows = [(0.0, 1.5), (1.25, 2.15), (2.5, 2.8), (3.75, 3.45), (5.0, 4.05), (6.25, 4.6)]
    for n in range(8):
        piece = "Head" if n == 0 else f"Flap{n}"
        at, rot = umbrella_pan(n * 45)
        under = -0.5 if n % 2 else 0.0
        for k, (s, w) in enumerate(rows):
            role = "cream" if k == 4 else "paperDark" if k == 5 else ("paper" if n % 2 else "paperLight")
            m.box(f"{piece}__row{k}", size=(w * 0.96 if n % 2 else w, 0.5, 1.3), at=at(0, s + 0.65, under), role=role, chamfer=0.12, rot=rot)
        if n == 0:
            continue
        # Baleine de bambou et sa perle
        m.box(f"{piece}__rib", size=(0.3, 0.3, 7.4), at=at(0, 3.9, under + 0.32), role="wood", chamfer=0.08, rot=rot)
        m.box(f"{piece}GlowA__drop", size=(0.75, 0.75, 0.95), at=at(0, 7.95, under + 0.3), role="glow", chamfer=0.18, rot=rot)
    # Pièces recousues, à gros points
    for n, u, down, role in ((2, 0.85, 3.3, "cream"), (4, -0.95, 3.2, "blush"), (6, 0.9, 2.9, "cream")):
        at, rot = umbrella_pan(n * 45)
        v = 0.3
        m.box(f"Flap{n}__patch", size=(1.2, 0.2, 1.2), at=at(u, down, v), role=role, chamfer=0.06, rot=rot)
        for k, (du, ds) in enumerate(((-0.6, 0), (0.6, 0), (0, -0.6), (0, 0.6))):
            m.box(f"Flap{n}__stitch{k}", size=(0.4, 0.14, 0.14) if ds == 0 else (0.14, 0.14, 0.4), at=at(u + du, down + ds, v + 0.1), role="ink", rot=rot)

    # Visage sur le pan de devant : un œil énorme, sa paupière, une bouche de travers avec une dent
    at, rot = umbrella_pan(0)
    # L'œil est rond en gradins : deux blocs croisés par couche
    for k, (w, h) in enumerate(((3.2, 2.1), (2.4, 2.9))):
        m.box(f"Head__white{k}", size=(w, 0.75, h), at=at(0, 2.85, 0.3 + 0.01 * k), role="white", chamfer=0.2, rot=rot)
    for k, (w, h) in enumerate(((2.1, 1.4), (1.5, 2.0))):
        m.box(f"Head__iris{k}", size=(w, 0.3, h), at=at(0, 2.95, 0.66 + 0.01 * k), role="iris", chamfer=0.1, rot=rot)
    m.box("Head__pupil", size=(1.0, 0.25, 1.35), at=at(0, 2.95, 0.82), role="ink", chamfer=0.15, rot=rot)
    m.box("Head__shine", size=(0.6, 0.2, 0.6), at=at(-0.45, 2.45, 0.92), role="white", chamfer=0.1, rot=rot)
    # Grosse paupière qui pend d'un côté : il a l'air de préparer une farce
    m.box("Head__lid", size=(3.1, 1.0, 0.75), at=at(0, 1.45, 0.4), role="paperDark", chamfer=0.2, rot=(rot[0], 7, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__blush{side}", size=(0.75, 0.2, 0.45), at=at(s * 1.45, 4.6, 0.3), role="blush", chamfer=0.06, rot=rot)
    m.box("Head__mouth", size=(2.4, 0.4, 0.8), at=at(0, 5.6, 0.25), role="ink", chamfer=0.1, rot=rot)
    m.box("Head__tooth", size=(0.5, 0.2, 0.4), at=at(-0.75, 5.4, 0.45), role="white", chamfer=0.06, rot=rot)
    # Langue, trop longue
    a, b, c = Vector(at(0.4, 5.75, 0.3)), Vector(at(0.4, 6.3, 0.95)), Vector(at(0.4, 8.0, 1.05))
    m.beam("Tongue__root", start=tuple(a), end=tuple(b), role="tongue", width=1.2, depth=0.35, chamfer=0.1)
    m.beam("Tongue__tip", start=tuple(b), end=tuple(c), role="tongue", width=1.25, depth=0.38, chamfer=0.14)
    m.beam("Tongue__line", start=tuple(b + Vector((0, -0.2, 0))), end=tuple(b.lerp(c, 0.7) + Vector((0, -0.2, 0))), role="tongueDark", width=0.16, depth=0.12)

    # Sa seule jambe : cuisse, genou, mollet, pied dans une sandale à deux dents
    m.box("Leg__thigh", size=(1.45, 1.45, 2.4), at=(0, 0, 4.3), role="skin", chamfer=0.25)
    m.box("Leg__calf", size=(1.25, 1.25, 1.8), at=(0, 0, 2.3), role="skin", chamfer=0.2)
    m.box("Leg__foot", size=(1.5, 2.3, 0.8), at=(0, -0.35, 1.25), role="skin", chamfer=0.25)
    for k, x in enumerate((-0.48, 0, 0.48)):
        m.box(f"Leg__toe{k}", size=(0.42, 0.4, 0.45), at=(x, -1.6, 1.1), role="skinShade", chamfer=0.1)
    m.box("Leg__sole", size=(2.1, 3.2, 0.4), at=(0, -0.4, 0.75), role="wood", chamfer=0.1)
    for k, y in enumerate((-1.2, 0.4)):
        m.box(f"Leg__tooth{k}", size=(1.9, 0.5, 0.6), at=(0, y, 0.3), role="woodDark", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Leg__strap{side}", start=(0, -1.35, 1.65), end=(s * 0.8, 0.2, 1.55), role="strap", width=0.3, depth=0.25, chamfer=0.06)
    return m


BUILDERS = {"HauntedUmbrella": haunted_umbrella}

PIVOTS = {
    "HauntedUmbrella": {
        "Body": (0, 0, 4.6), "Head": UMBRELLA_TOP, "Tongue": umbrella_pan(0)[0](0.4, 5.75, 0.3), "Leg": (0, 0, 4.6),
        **{f"Flap{n}": UMBRELLA_TOP for n in range(1, 8)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {"HauntedUmbrella": {"Tongue": "Head"}}
