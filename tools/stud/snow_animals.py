# Animaux de l'événement météo « Tempête de neige » (doc 05 §3 ter), avec le kit commun tools/stud/animal_kit.py : voir
# son en-tête pour le lancer (remplacer meadow_animals.py par snow_animals.py). Chacun va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans snow_eggs.py. Ses animations sont dans
# Config/AnimalAnims. Ils traversent tous les biomes pendant l'événement : sombres dessous, glace et neige dessus, pour
# se lire sur la neige du lobby comme sur l'herbe.


# Pelage bleu ardoise, masque blanc, piquants de glace du bleu profond au blanc, pointes cyan lumineuses
HEDGEHOG = dict(
    fur=fur("#3B4F7A"), furDark=fur("#2A3858"), face=fur("#EAF4FF"), belly=fur("#C9DCF2"), ice=flat("#BFEBFF"),
    iceMid=flat("#62B8EC"), iceDark=flat("#2E78BE"), nose=flat("#141A2C"), claw=flat("#DDF3FF"), inner=flat("#F29AB4"),
    brow=flat("#22304E"), snow=fur("#F8FCFF"), glow=flat("#3FE4FF"),
)


def quill(m, piece, name, at, out, length, role, width, glow=False):
    # Un piquant de glace : un fût qui s'effile, sa pointe plus claire ; `out` : sa direction
    d = Vector(out).normalized()
    a, b = Vector(at), Vector(at) + d * length
    m.beam(f"{piece}__{name}", start=tuple(a), end=tuple(b), role=role, width=width, depth=width, taper=0.22)
    if glow:
        c, e = a + d * length * 0.66, b + d * length * 0.06
        m.beam(f"{piece}GlowA__{name}", start=tuple(c), end=tuple(e), role="glow", width=width * 0.6, depth=width * 0.6, taper=0.42)


def icicle_hedgehog():
    # Hérisson-glaçon (Mythique) : un hérisson trapu dont les piquants sont des glaçons. Trois nappes qui se hérissent
    # chacune : le dos (Quills), les flancs (QuillL, QuillR). Les plus grands, en crête, ont la pointe cyan lumineuse.
    # Masque blanc, museau pointu, regard noir sous des arcades froncées, plaque de neige entre les oreilles
    m = new("IcicleHedgehog", **HEDGEHOG)  # noqa: F821
    m.box("Body__torso", size=(5.4, 6.6, 4.0), at=(0, 0.6, 3.4), role="fur", chamfer=1.2)
    m.box("Body__back", size=(4.6, 5.4, 1.2), at=(0, 1.0, 5.5), role="furDark", chamfer=0.5)
    m.box("Body__belly", size=(3.9, 5.0, 0.6), at=(0, 0.2, 1.45), role="belly", chamfer=0.25)
    m.box("Body__rump", size=(3.8, 1.2, 2.8), at=(0, 4.1, 3.2), role="furDark", chamfer=0.5)
    # Crête : cinq rangs le long du dos, de plus en plus couchés vers l'arrière
    roles = ("iceMid", "ice", "iceDark")
    for r, (y, z, n, tall) in enumerate(((-1.7, 5.2, 4, 2.9), (-0.3, 5.7, 5, 3.7), (1.2, 5.8, 4, 4.2), (2.6, 5.4, 5, 3.8), (3.8, 4.6, 4, 3.2))):
        for k in range(n):
            u = (k - (n - 1) / 2) / max((n - 1) / 2, 1)
            lean = 0.12 + r * 0.26
            quill(m, "Quills", f"q{r}{k}", (u * 1.9, y, z - abs(u) * 0.55), (u * 0.62, lean, 1.0 - r * 0.08),
                  tall * (1 - abs(u) * 0.18), roles[(r + k) % 3], 1.05, glow=abs(u) < 0.6 and r in (1, 2, 3))
    # Flancs : trois rangs en quinconce
    for side, s in (("L", 1), ("R", -1)):
        P = f"Quill{side}"
        for r, (z, up, ln) in enumerate(((4.9, 0.62, 2.9), (3.8, 0.2, 2.6), (2.8, -0.12, 2.0))):
            for k in range(4 - (r % 2)):
                y = -1.5 + (r % 2) * 0.75 + k * 1.5
                quill(m, P, f"q{r}{k}", (s * 2.2, y, z), (s, 0.34 + k * 0.12, up), ln, roles[(r * 2 + k) % 3], 0.95)
    # Tête : masque blanc, long museau, arcades froncées
    m.box("Head__skull", size=(4.0, 2.8, 3.4), at=(0, -3.2, 3.7), role="fur", chamfer=0.8)
    m.box("Head__mask", size=(3.5, 1.0, 2.7), at=(0, -4.35, 3.45), role="face", chamfer=0.5)
    m.beam("Head__muzzle", start=(0, -4.4, 3.0), end=(0, -6.5, 2.75), role="face", width=2.0, depth=1.7, taper=0.5, chamfer=0.35)
    m.box("Head__nose", size=(0.95, 0.75, 0.8), at=(0, -6.7, 2.9), role="nose", chamfer=0.25)
    m.box("Head__mouth", size=(1.1, 1.1, 0.16), at=(0, -5.3, 2.12), role="nose")
    eyes(m, 1.05, -4.85, 4.0, w=0.8, h=1.05)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.4, 0.5, 0.42), at=(s * 1.05, -4.95, 4.75), role="brow", chamfer=0.1, rot=(0, -s * 20, 0))
        m.box(f"Head__fang{side}", size=(0.3, 0.3, 0.55), at=(s * 0.5, -5.55, 1.95), role="claw", chamfer=0.06)
        m.box(f"Head__ear{side}", size=(1.15, 0.6, 1.2), at=(s * 1.65, -3.4, 5.5), role="furDark", chamfer=0.3)
        m.box(f"Head__earIn{side}", size=(0.6, 0.2, 0.65), at=(s * 1.65, -3.75, 5.5), role="inner", chamfer=0.12)
        for k, z in enumerate((2.9, 3.7)):
            quill(m, "Head", f"cheek{side}{k}", (s * 1.5, -3.6, z), (s, 0.1, -0.15 + k * 0.3), 1.5, ("iceMid", "ice")[k], 0.7)
        # Pattes courtes à trois griffes de glace
        for leg, y in (("F", -1.7), ("B", 2.7)):
            L = f"Leg{leg}{side}"
            m.box(f"{L}__leg", size=(1.4, 1.5, 2.0), at=(s * 1.7, y, 1.3), role="furDark", chamfer=0.35)
            m.box(f"{L}__paw", size=(1.6, 2.0, 0.7), at=(s * 1.7, y - 0.3, 0.36), role="fur", chamfer=0.22)
            for j in range(3):
                x = s * 1.7 + (j - 1) * 0.5
                m.beam(f"{L}__claw{j}", start=(x, y - 1.15, 0.4), end=(x, y - 1.85, 0.08), role="claw", width=0.34, depth=0.34, taper=0.25)
    m.box("Head__snow", size=(2.0, 1.7, 0.6), at=(0, -3.5, 5.55), role="snow", chamfer=0.2)
    m.box("Head__snowTop", size=(1.1, 1.0, 0.5), at=(0.1, -3.4, 6.0), role="snow", chamfer=0.15)
    return m


# Laine brun chocolat aux mèches givrées, manteau de neige, cornes de glace, aurore verte dans les yeux et les cornes
YAK = dict(
    wool=fur("#5A3B34"), woolDark=fur("#3E2825"), woolLight=fur("#7A5348"), frost=fur("#CFE3F5"), snow=fur("#F8FCFF"),
    snowShade=fur("#D6E6F6"), muzzle=fur("#B99A8A"), nose=flat("#241614"), hoof=flat("#1E1A26"), horn=flat("#A9DEFF"),
    hornMid=flat("#5FAEE6"), hornDark=flat("#2F6FB0"), ice=flat("#C6EEFF"), brow=flat("#2A1917"), maw=flat("#1C0F12"),
    tooth=flat("#FFF6EA"), glow=flat("#57FFB0"),
)


def blizzard_yak():
    # Yack du blizzard (Secret) : une montagne de laine. Bosse énorme sous un manteau de neige, rideau de longues mèches
    # givrées qui balaie le sol (SkirtL, SkirtR), cornes de glace immenses cerclées d'aurore, tête basse prête à
    # charger, frange sur des yeux d'aurore, barbe de glaçons. Il souffle la tempête par la gueule (Jaw)
    m = new("BlizzardYak", **YAK)  # noqa: F821
    m.box("Body__barrel", size=(6.6, 8.6, 5.8), at=(0, 1.0, 6.6), role="wool", chamfer=1.5)
    m.box("Body__shoulders", size=(7.0, 4.6, 6.0), at=(0, -1.6, 8.0), role="wool", chamfer=1.5)
    m.box("Body__hump", size=(5.6, 6.0, 2.8), at=(0, -1.4, 11.2), role="woolDark", chamfer=1.1)
    m.beam("Body__slope", start=(0, 0.6, 10.6), end=(0, 5.4, 7.6), role="wool", width=5.4, depth=3.0, taper=0.95, chamfer=0.9)
    m.box("Body__breast", size=(5.2, 3.4, 5.0), at=(0, -3.9, 5.9), role="wool", chamfer=1.0)
    m.box("Body__rump", size=(5.8, 2.2, 5.0), at=(0, 5.0, 6.4), role="woolDark", chamfer=1.0)
    m.box("Body__under", size=(5.0, 7.6, 1.2), at=(0, 0.8, 3.6), role="woolDark", chamfer=0.4)
    # Manteau de neige, en plaques qui débordent sur les flancs
    m.box("Body__snowHump", size=(4.9, 5.2, 1.0), at=(0, -1.3, 12.75), role="snow", chamfer=0.4)
    m.box("Body__snowTop", size=(3.2, 3.4, 0.7), at=(0.2, -1.4, 13.45), role="snow", chamfer=0.25)
    m.box("Body__snowBack", size=(5.2, 3.6, 1.0), at=(0, 3.1, 10.35), role="snow", chamfer=0.35, rot=(-32, 0, 0))
    m.box("Body__snowRump", size=(3.8, 1.6, 0.8), at=(0, 5.1, 8.95), role="snowShade", chamfer=0.3)
    for k, (x, y, z, h) in enumerate(((2.75, -2.4, 11.9, 1.5), (2.8, -0.7, 11.6, 2.1), (-2.8, -1.9, 11.7, 1.9), (-2.75, -0.2, 11.9, 1.3),
                                      (2.75, -3.6, 11.8, 1.9), (2.7, 2.5, 10.0, 1.8), (-2.75, -3.4, 11.9, 1.4), (-2.7, 2.9, 9.8, 2.0))):
        m.box(f"Body__drip{k}", size=(0.7, 1.4, h), at=(x, y, z), role=("snow", "snowShade")[k % 2], chamfer=0.15)
    # Rideau de mèches : deux épaisseurs, la mèche du dessus plus claire, le bout givré
    for side, s in (("L", 1), ("R", -1)):
        P = f"Skirt{side}"
        m.box(f"{P}__band", size=(1.0, 9.4, 1.8), at=(s * 3.35, 0.9, 5.7), role="wool", chamfer=0.3)
        m.box(f"{P}__inner", size=(0.7, 9.0, 3.0), at=(s * 3.2, 0.9, 4.0), role="woolDark", chamfer=0.2)
        for k in range(8):
            y = -3.4 + k * 1.22
            low = 1.35 + (k * 5 % 3) * 0.4
            role = ("woolLight", "wool", "woolDark")[k % 3]
            m.beam(f"{P}__lock{k}", start=(s * 3.55, y, 5.6), end=(s * (3.95 + (k % 2) * 0.25), y + 0.15, low + 0.7), role=role, width=1.5, depth=1.0, taper=0.85, chamfer=0.15)
            m.beam(f"{P}__frost{k}", start=(s * (3.9 + (k % 2) * 0.25), y + 0.15, low + 0.95), end=(s * (3.95 + (k % 2) * 0.25), y + 0.18, low - 0.5), role="frost", width=1.15, depth=0.8, taper=0.25)
        # Pattes massives, sabots fendus
        for leg, y in (("F", -2.6), ("B", 4.0)):
            L = f"Leg{leg}{side}"
            m.box(f"{L}__leg", size=(2.1, 2.3, 4.0), at=(s * 2.1, y, 2.8), role="woolDark", chamfer=0.45)
            m.box(f"{L}__cuff", size=(2.5, 2.7, 1.2), at=(s * 2.1, y, 1.55), role="woolLight", chamfer=0.35)
            for j, dx in enumerate((-0.6, 0.6)):
                m.box(f"{L}__hoof{j}", size=(1.1, 2.4, 1.0), at=(s * 2.1 + dx, y - 0.15, 0.5), role="hoof", chamfer=0.2)
    # Cou et crinière de poitrail, jusqu'aux genoux
    m.box("Body__neck", size=(5.4, 3.6, 5.0), at=(0, -4.2, 8.6), role="woolDark", chamfer=1.0)
    for k in range(5):
        x = (k - 2) * 1.05
        m.beam(f"Body__bib{k}", start=(x, -5.2, 6.8), end=(x * 1.05, -5.4, 3.0 + abs(k - 2) * 0.6), role=("wool", "woolLight")[k % 2], width=1.25, depth=0.9, taper=0.45, chamfer=0.15)
    # Tête basse, large, arcades et frange au-dessus des yeux d'aurore
    hy, hz = -6.6, 8.2
    m.box("Head__skull", size=(4.2, 3.2, 3.8), at=(0, hy, hz), role="wool", chamfer=0.9)
    m.beam("Head__face", start=(0, hy - 1.0, hz - 0.3), end=(0, hy - 3.2, hz - 1.5), role="wool", width=3.2, depth=2.8, taper=0.9, chamfer=0.5)
    m.box("Head__muzzle", size=(3.2, 1.7, 2.0), at=(0, hy - 3.3, hz - 1.6), role="muzzle", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.7, 0.3, 0.6), at=(s * 0.8, hy - 4.15, hz - 1.25), role="nose", chamfer=0.12)
        m.box(f"Head__mask{side}", size=(1.4, 0.4, 1.1), at=(s * 1.35, hy - 1.75, hz + 0.45), role="brow", chamfer=0.12)
        m.box(f"HeadGlowA__eye{side}", size=(1.1, 0.35, 0.62), at=(s * 1.35, hy - 1.98, hz + 0.4), role="glow", rot=(0, -s * 14, 0))
        m.box(f"Head__brow{side}", size=(1.9, 0.9, 0.65), at=(s * 1.3, hy - 1.85, hz + 1.1), role="brow", chamfer=0.15, rot=(0, -s * 20, 0))
        m.beam(f"Head__ear{side}", start=(s * 2.0, hy + 0.5, hz + 0.6), end=(s * 3.9, hy + 1.0, hz - 0.3), role="woolLight", width=1.2, depth=0.6, taper=0.55, chamfer=0.15)
        # Corne de glace : sort sur le côté, descend un peu, puis remonte très haut, pointe en avant
        pts = [(1.7, 0.3, 1.5), (3.6, 0.2, 1.4), (5.2, -0.4, 2.5), (5.8, -1.1, 4.4), (5.2, -2.0, 6.2)]
        wide = (1.75, 1.6, 1.35, 1.0, 0.3)
        for k in range(4):
            a, b = ((s * q[0], hy + q[1], hz + q[2]) for q in pts[k : k + 2])
            m.beam(f"Head__horn{side}{k}", start=a, end=b, role=("hornDark", "hornMid", "horn", "ice")[k], width=wide[k], depth=wide[k], taper=wide[k + 1] / wide[k], chamfer=wide[k] * 0.18)
        for k in (1, 2, 3):
            x, y, z = pts[k]
            m.box(f"HeadGlowA__ring{side}{k}", size=(wide[k] + 0.22, wide[k] + 0.22, 0.34), at=(s * x, hy + y, hz + z), role="glow", chamfer=0.1, rot=(0, s * (62, 28, -8)[k - 1], 0))
    for k in range(5):
        x = (k - 2) * 0.72
        m.beam(f"Head__fringe{k}", start=(x, hy - 0.9, hz + 1.9), end=(x * 1.15, hy - 2.15, hz + (0.5 if k in (1, 3) else 0.95)), role=("woolDark", "woolLight")[k % 2], width=0.85, depth=0.6, taper=0.4)
    m.box("Head__snow", size=(2.6, 2.2, 0.7), at=(0, hy + 0.2, hz + 2.1), role="snow", chamfer=0.25)
    # Mâchoire : dents, barbe de glaçons
    m.box("Head__maw", size=(2.4, 1.6, 0.3), at=(0, hy - 3.0, hz - 2.6), role="maw")
    m.box("Jaw__bone", size=(2.6, 2.4, 0.9), at=(0, hy - 2.8, hz - 3.1), role="woolDark", chamfer=0.3)
    for k, x in enumerate((-0.8, -0.27, 0.27, 0.8)):
        m.box(f"Jaw__tooth{k}", size=(0.42, 0.3, 0.45), at=(x, hy - 3.75, hz - 2.55), role="tooth", chamfer=0.06)
    for k, (x, ln) in enumerate(((-0.95, 1.5), (-0.35, 2.4), (0.35, 2.0), (0.95, 1.3))):
        m.beam(f"Jaw__icicle{k}", start=(x, hy - 2.9, hz - 3.3), end=(x, hy - 3.0, hz - 3.4 - ln), role=("ice", "horn")[k % 2], width=0.62, depth=0.62, taper=0.15)
    # Queue en plumeau givré
    m.beam("Tail__base", start=(0, 5.9, 8.0), end=(0, 7.1, 5.6), role="woolDark", width=1.1, depth=1.1, taper=0.9, chamfer=0.2)
    m.beam("Tail__plume", start=(0, 7.0, 5.9), end=(0, 7.5, 2.6), role="woolLight", width=1.7, depth=1.7, taper=0.8, chamfer=0.35)
    m.beam("Tail__tip", start=(0, 7.45, 2.9), end=(0, 7.55, 1.4), role="frost", width=1.3, depth=1.3, taper=0.25)
    return m


BUILDERS = {"IcicleHedgehog": icicle_hedgehog, "BlizzardYak": blizzard_yak}

PIVOTS = {
    "IcicleHedgehog": {
        "Body": (0, 0.6, 2.2), "Head": (0, -2.2, 3.4), "Quills": (0, 1.0, 4.6), "QuillL": (1.9, 0.6, 3.8), "QuillR": (-1.9, 0.6, 3.8),
        "LegFL": (1.7, -1.7, 2.2), "LegFR": (-1.7, -1.7, 2.2), "LegBL": (1.7, 2.7, 2.2), "LegBR": (-1.7, 2.7, 2.2),
    },
    "BlizzardYak": {
        "Body": (0, 1.0, 5.0), "Head": (0, -5.2, 8.2), "Jaw": (0, -7.8, 5.6), "SkirtL": (3.2, 0.9, 6.4), "SkirtR": (-3.2, 0.9, 6.4),
        "Tail": (0, 5.8, 8.2), "LegFL": (2.1, -2.6, 4.6), "LegFR": (-2.1, -2.6, 4.6), "LegBL": (2.1, 4.0, 4.6), "LegBR": (-2.1, 4.0, 4.6),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {"IcicleHedgehog": {}, "BlizzardYak": {"Jaw": "Head"}}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
