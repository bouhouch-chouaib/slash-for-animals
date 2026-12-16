# Animaux de l'événement météo « Pluie de météores » (doc 05 §3 ter), avec le kit commun tools/stud/animal_kit.py : voir
# son en-tête pour le lancer (remplacer meadow_animals.py par meteors_animals.py). Chacun va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans meteors_eggs.py. Ses animations sont dans
# Config/AnimalAnims. Le ciel de l'événement est violet et orange : le premier porte la roche et la braise, le second
# tranche en turquoise.


# Écailles de roche violette, dessous sable, braise orange entre les écailles
PANGOLIN = dict(
    scale=fur("#5A4182"), scaleLight=fur("#7C5EAB"), scaleDark=fur("#3C2A5C"), skin=fur("#E2B98A"), skinDark=fur("#B98A60"),
    core=flat("#FF7A2E"), claw=flat("#2A1D3C"), nose=flat("#3A2230"), inner=flat("#F0A08A"), crater=flat("#2B1D44"),
    glow=flat("#FF7A2E"),
)


def plate(m, piece, name, at, size, role, pitch, roll=0.0, turn=0.0):
    # Une écaille de roche : une plaque relevée vers l'arrière, un liseré plus clair au bord
    m.box(f"{piece}__{name}", size=size, at=at, role=role, chamfer=0.16, rot=(pitch, roll, turn))


def meteor_pangolin():
    # Pangolin météore (Mythique) : un pangolin au dos rond dont les écailles sont des éclats de météore. Entre elles, la
    # braise affleure (BodyGlowA, TailGlowA). Tête fine en pointe, coiffée d'un casque d'écailles, longue queue lourde en
    # deux pièces (Tail, TailTip), grandes griffes de fouisseur aux pattes avant. Il se roule en boule et devient un météore
    m = new("MeteorPangolin", **PANGOLIN)  # noqa: F821
    m.box("Body__torso", size=(4.2, 6.2, 3.4), at=(0, 0.2, 3.9), role="skinDark", chamfer=1.0)
    m.box("Body__arch", size=(3.8, 4.6, 1.6), at=(0, 0.5, 5.8), role="scaleDark", chamfer=0.6)
    m.box("Body__belly", size=(3.2, 5.4, 0.6), at=(0, 0.0, 2.2), role="skin", chamfer=0.25)
    m.box("Body__chest", size=(2.8, 0.8, 2.4), at=(0, -2.9, 3.6), role="skin", chamfer=0.35)
    m.box("BodyGlowA__heart", size=(4.5, 5.9, 1.7), at=(0, 0.45, 4.6), role="glow", chamfer=0.5)
    m.box("BodyGlowA__ridge", size=(3.1, 3.4, 1.3), at=(0, 0.45, 5.72), role="glow", chamfer=0.6)
    roles = ("scale", "scaleLight", "scaleDark")
    # Dos : cinq rangs d'écailles qui se recouvrent, cinq par rang autour de la voûte
    for r, (y, top, wide) in enumerate(((-2.3, 6.0, 1.95), (-0.95, 6.75, 2.25), (0.45, 7.0, 2.35), (1.85, 6.65, 2.25), (3.15, 5.8, 1.95))):
        tilt = (16, 8, -4, -16, -30)[r]
        for k, deg in enumerate((-88, -44, 0, 44, 88)):
            t = math.radians(deg)  # noqa: F821
            x, z = math.sin(t) * wide * 1.12, top - 2.0 + math.cos(t) * 1.75  # noqa: F821
            plate(m, "Body", f"plate{r}{k}", (x, y, z), (1.44, 1.5, 0.62), roles[(r + k) % 3], 14 + tilt, deg)
    # Deux cratères sur les plus grandes écailles
    for k, (x, y, z) in enumerate(((0.35, 0.2, 7.12), (-0.3, -1.15, 6.85))):
        m.prism(f"Body__crater{k}", radius=0.42, height=0.2, at=(x, y, z), role="crater", sides=8, turn=22.5, taper=0.8)
    # Tête en pointe, casque d'écailles
    m.box("Head__skull", size=(2.7, 2.6, 2.3), at=(0, -4.1, 4.6), role="skin", chamfer=0.6)
    m.beam("Head__snout", start=(0, -4.9, 4.4), end=(0, -7.6, 3.6), role="skin", width=1.9, depth=1.7, taper=0.55, chamfer=0.3)
    m.box("Head__nose", size=(0.95, 0.5, 0.75), at=(0, -7.65, 3.65), role="nose", chamfer=0.2)
    m.box("Head__smile", size=(1.0, 1.1, 0.14), at=(0, -6.5, 3.22), role="nose")
    for k, (y, z, w, p) in enumerate(((-3.3, 6.0, 1.9, 4), (-4.4, 5.95, 1.7, 14), (-5.45, 5.45, 1.35, 28))):
        plate(m, "Head", f"helm{k}", (0, y, z), (w, 1.45, 0.5), roles[k % 3], p)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((-3.2, 5.45), (-4.3, 5.4))):
            plate(m, "Head", f"helm{side}{k}", (s * 1.28, y, z), (0.5, 1.35, 1.2), roles[(k + 1) % 3], 8, -s * 22)
        m.box(f"Head__ear{side}", size=(0.5, 0.8, 0.9), at=(s * 1.5, -3.6, 4.5), role="skinDark", chamfer=0.2)
        # Yeux sur les côtés du museau, vers l'avant
        m.box(f"Head__eye{side}", size=(0.75, 0.4, 0.9), at=(s * 0.92, -5.35, 4.65), role="ink", chamfer=0.1)
        m.box(f"Head__shine{side}", size=(0.28, 0.18, 0.3), at=(s * 0.92 - 0.14, -5.58, 4.85), role="white")
        m.box(f"Head__brow{side}", size=(1.05, 0.5, 0.32), at=(s * 0.95, -5.4, 5.25), role="scaleDark", chamfer=0.08, rot=(0, -s * 20, 0))
        # Pattes avant : poignets forts, trois longues griffes
        F, B = f"LegF{side}", f"LegB{side}"
        m.box(f"{F}__arm", size=(1.5, 1.7, 2.6), at=(s * 1.8, -2.0, 2.0), role="skinDark", chamfer=0.4)
        plate(m, F, "guard", (s * 2.5, -2.0, 2.6), (0.45, 1.7, 1.9), "scale", 0, s * 8)
        m.box(f"{F}__paw", size=(1.7, 1.8, 0.9), at=(s * 1.8, -2.5, 0.65), role="skin", chamfer=0.25)
        for j in range(3):
            x = s * 1.8 + (j - 1) * 0.55
            m.beam(f"{F}__claw{j}", start=(x, -3.2, 0.75), end=(x, -4.7, 0.1), role="claw", width=0.46, depth=0.5, taper=0.25)
        m.box(f"{B}__leg", size=(1.6, 1.9, 2.4), at=(s * 1.75, 2.3, 1.9), role="skinDark", chamfer=0.4)
        plate(m, B, "guard", (s * 2.5, 2.3, 2.5), (0.45, 1.9, 1.9), "scaleLight", 0, s * 8)
        m.box(f"{B}__paw", size=(1.7, 2.2, 0.8), at=(s * 1.75, 2.0, 0.5), role="skin", chamfer=0.25)
        for j in range(3):
            x = s * 1.75 + (j - 1) * 0.5
            m.beam(f"{B}__claw{j}", start=(x, 1.1, 0.5), end=(x, 0.45, 0.08), role="claw", width=0.36, depth=0.36, taper=0.25)
    # Queue lourde et large, qui traîne : deux pièces, trois écailles par rang
    for piece, rows in (("Tail", ((3.9, 4.6, 3.0), (5.2, 3.7, 2.8), (6.4, 2.9, 2.5))), ("TailTip", ((7.6, 2.2, 2.1), (8.7, 1.7, 1.7), (9.7, 1.3, 1.2)))):
        for r, (y, z, w) in enumerate(rows):
            m.box(f"{piece}__core{r}", size=(w * 0.82, 1.7, w * 0.5), at=(0, y, z), role="skinDark", chamfer=0.2, rot=(-34 if piece == "Tail" else -22, 0, 0))
            m.box(f"{piece}GlowA__seam{r}", size=(w * 0.9, 0.5, w * 0.56), at=(0, y + 0.35, z + 0.1), role="glow", chamfer=0.1, rot=(-34 if piece == "Tail" else -22, 0, 0))
            for k, u in enumerate((-1, 0, 1)):
                plate(m, piece, f"plate{r}{k}", (u * w * 0.36, y, z + w * (0.36 if u == 0 else 0.22)), (w * 0.5, 1.6, 0.5), roles[(r + k + 1) % 3], -22 if piece == "Tail" else -12, u * 34)
    m.beam("TailTip__point", start=(0, 10.0, 1.15), end=(0, 11.2, 0.75), role="scaleDark", width=1.0, depth=0.7, taper=0.3, chamfer=0.1)
    return m


# Pelage prune sombre, large bande crème, panache de comète turquoise qui file vers le blanc et le rose
ANTEATER = dict(
    coat=fur("#4A3350"), coatDark=fur("#33223A"), coatLight=fur("#6B4C72"), cream=fur("#FFE9C9"), creamShade=fur("#E5C49E"),
    snout=fur("#8A6A86"), nose=flat("#20121F"), claw=flat("#FFF3DC"), tongue=flat("#FF6E8E"), comet=flat("#22B8C8"),
    cometLight=flat("#8FF2EE"), cometDark=flat("#147A9A"), pink=flat("#FF8AC2"), white2=flat("#F4FFFE"), brow=flat("#22142A"),
    rock=fur("#6A5A86"), glow=flat("#2CF2E2"),
)


def comet_anteater():
    # Tamanoir-comète (Secret) : un fourmilier géant dont la queue est une comète. Énorme panache dressé derrière lui en
    # traînées turquoise, blanches et roses (Tail, TailTip), noyau de lumière à sa base, crinière de filaments sur le
    # dos (Mane), museau interminable, large bande crème de la gorge à l'épaule, poings aux griffes démesurées. La langue
    # (Tongue) reste cachée dans le museau
    m = new("CometAnteater", **ANTEATER)  # noqa: F821
    m.box("Body__chest", size=(5.8, 4.8, 5.4), at=(0, -1.9, 6.7), role="coat", chamfer=1.4)
    m.beam("Body__back", start=(0, -1.0, 7.5), end=(0, 4.0, 6.8), role="coat", width=5.4, depth=4.6, taper=0.98, chamfer=1.2)
    m.box("Body__hips", size=(5.8, 3.8, 4.8), at=(0, 3.6, 6.2), role="coatDark", chamfer=1.3)
    m.box("Body__belly", size=(4.2, 6.2, 0.8), at=(0, 0.8, 4.1), role="coatDark", chamfer=0.3)
    m.beam("Body__neck", start=(0, -3.2, 7.6), end=(0, -5.4, 8.5), role="coat", width=4.2, depth=4.0, taper=0.82, chamfer=1.0)
    for side, s in (("L", 1), ("R", -1)):
        # Bande crème en biais, de la gorge au milieu du dos, bordée de sombre
        m.beam(f"Body__stripe{side}", start=(s * 2.75, -4.0, 5.6), end=(s * 2.6, 1.6, 8.9), role="cream", width=0.6, depth=1.9, taper=0.45, chamfer=0.1)
        m.beam(f"Body__edge{side}", start=(s * 2.74, -3.4, 4.6), end=(s * 2.6, 2.2, 7.9), role="coatDark", width=0.6, depth=0.7, taper=0.5)
        # Longs poils des flancs et des cuisses, en franges
        for k in range(5):
            y = -0.6 + k * 1.2
            m.beam(f"Body__hair{side}{k}", start=(s * 2.6, y, 5.4), end=(s * (3.05 + (k % 2) * 0.2), y + 0.5, 2.5 + (k * 3 % 2) * 0.7), role=("coatDark", "coat", "coatLight")[k % 3], width=1.4, depth=0.8, taper=0.3, chamfer=0.12)
        # Pattes avant : larges, crème, posées sur les poings ; trois griffes énormes
        F, B = f"LegF{side}", f"LegB{side}"
        m.box(f"{F}__shoulder", size=(2.2, 3.2, 3.0), at=(s * 2.6, -2.6, 6.0), role="cream", chamfer=0.7)
        m.beam(f"{F}__arm", start=(s * 2.6, -2.6, 6.0), end=(s * 2.7, -3.0, 2.2), role="cream", width=2.3, depth=2.8, taper=1.0, chamfer=0.5)
        m.box(f"{F}__band", size=(2.7, 3.2, 0.9), at=(s * 2.7, -3.0, 2.6), role="coatDark", chamfer=0.25)
        m.box(f"{F}__fist", size=(2.8, 3.1, 2.2), at=(s * 2.7, -3.2, 1.15), role="creamShade", chamfer=0.55)
        for j in range(3):
            x = s * 2.7 + (j - 1) * 0.78
            m.beam(f"{F}__claw{j}", start=(x, -4.5, 1.2), end=(x - s * 0.15, -6.6 - (j == 1) * 0.5, 0.15), role="claw", width=0.74, depth=0.8, taper=0.2)
        m.beam(f"{B}__thigh", start=(s * 2.2, 3.8, 6.0), end=(s * 2.4, 3.6, 2.2), role="coatDark", width=2.6, depth=3.3, taper=0.8, chamfer=0.6)
        m.box(f"{B}__shin", size=(2.0, 2.3, 2.2), at=(s * 2.4, 3.7, 1.7), role="coat", chamfer=0.4)
        m.box(f"{B}__foot", size=(2.3, 3.2, 1.0), at=(s * 2.4, 3.1, 0.5), role="coatLight", chamfer=0.25)
        for j in range(3):
            x = s * 2.4 + (j - 1) * 0.68
            m.beam(f"{B}__claw{j}", start=(x, 1.7, 0.6), end=(x, 0.8, 0.08), role="claw", width=0.5, depth=0.5, taper=0.25)
    # Tête étroite, museau interminable qui plonge, trait crème, yeux de lumière froncés
    m.box("Head__skull", size=(3.4, 3.0, 3.0), at=(0, -6.0, 8.8), role="coat", chamfer=0.8)
    m.beam("Head__snout0", start=(0, -6.9, 8.7), end=(0, -9.3, 7.3), role="coatLight", width=2.5, depth=2.4, taper=0.78, chamfer=0.45)
    m.beam("Head__snout1", start=(0, -9.1, 7.45), end=(0, -11.4, 5.5), role="snout", width=1.95, depth=1.85, taper=0.7, chamfer=0.35)
    m.box("Head__nose", size=(1.45, 0.65, 1.15), at=(0, -11.45, 5.5), role="nose", chamfer=0.25, rot=(-36, 0, 0))
    m.beam("Head__ridge", start=(0, -6.0, 10.4), end=(0, -9.2, 8.55), role="cream", width=0.8, depth=0.3, taper=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__eyeBase{side}", size=(0.5, 1.5, 1.3), at=(s * 1.5, -7.2, 9.1), role="brow", chamfer=0.12)
        m.box(f"HeadGlowA__eye{side}", size=(0.4, 1.05, 0.72), at=(s * 1.68, -7.3, 9.05), role="glow", rot=(-18, 0, 0))
        m.box(f"Head__brow{side}", size=(0.85, 1.9, 0.5), at=(s * 1.5, -7.2, 9.8), role="brow", chamfer=0.1, rot=(22, 0, 0))
        m.box(f"Head__ear{side}", size=(0.8, 1.1, 1.5), at=(s * 1.75, -5.2, 10.4), role="coatDark", chamfer=0.28, rot=(0, s * 16, 0))
    m.beam("Tongue__tongue", start=(0, -9.2, 7.35), end=(0, -11.0, 5.8), role="tongue", width=0.5, depth=0.4, taper=0.8)
    # Crinière de filaments, de la nuque aux reins, couchée vers l'arrière
    for k in range(6):
        y, z = -4.6 + k * 1.35, (10.2, 10.1, 9.9, 9.8, 9.6, 9.3)[k]
        for j, dx in enumerate((-0.55, 0.55)):
            m.beam(f"Mane__hair{k}{j}", start=(dx, y, z - 0.6), end=(dx * 1.6, y + 2.1, z + 1.3 + (k % 2) * 0.45), role=("comet", "cometDark", "cometLight")[(k + j) % 3], width=0.95, depth=0.65, taper=0.2)
    # Noyau de la comète : lumière serrée dans une couronne de roches
    m.beam("Tail__base", start=(0, 4.8, 6.8), end=(0, 6.4, 8.0), role="coatDark", width=3.0, depth=3.0, taper=0.9, chamfer=0.6)
    m.box("TailGlowA__core", size=(3.4, 3.0, 3.4), at=(0, 6.9, 8.7), role="glow", chamfer=0.8)
    for k in range(6):
        t = math.radians(k * 60 + 30)  # noqa: F821
        m.box(f"Tail__rock{k}", size=(1.5, 1.8, 1.5), at=(math.cos(t) * 1.9, 6.4, 8.5 + math.sin(t) * 1.9), role=("rock", "coatLight")[k % 2], chamfer=0.25, rot=(0, -k * 60, 0))  # noqa: F821
    # Panache : deux rangs de traînées en éventail, larges comme des flammes, qui montent au-dessus du dos
    for layer, (count, back, tall, wide) in enumerate(((5, 0.16, 11.2, 2.3), (6, 0.5, 9.4, 2.1))):
        for k in range(count):
            u = (k - (count - 1) / 2) / ((count - 1) / 2)
            ln = tall * (1 - 0.22 * u * u) * (1 if (k + layer) % 2 else 0.9)
            a = Vector((u * 1.3, 6.9 + layer * 0.9, 9.4))
            d = Vector((u * 0.58, back, 1.0)).normalized()
            mid = a + d * ln * 0.5
            end = mid + Vector((u * 0.42, back + 0.42, 1.0)).normalized() * ln * 0.55
            low = ("comet", "cometDark")[(k + layer) % 2]
            high = ("white2", "cometLight", "pink")[0 if abs(u) < 0.3 else (1 if abs(u) < 0.75 else 2)]
            m.beam(f"Tail__streak{layer}{k}", start=tuple(a), end=tuple(mid), role=low, width=wide * 0.8, depth=1.5, taper=1.25, chamfer=0.25)
            m.beam(f"TailTip__streak{layer}{k}", start=tuple(mid - d * 0.5), end=tuple(end), role=high, width=wide, depth=1.35, taper=0.12, chamfer=0.2)
    # Traînées basses, qui filent derrière
    for k, (x, ln) in enumerate(((-1.5, 4.4), (1.5, 4.8), (-0.6, 5.2), (0.7, 4.6))):
        a = Vector((x * 0.7, 7.8, 8.2))
        d = Vector((x * 0.34, 1.0, 0.2 + (k > 1) * 0.5)).normalized()
        m.beam(f"Tail__low{k}", start=tuple(a), end=tuple(a + d * ln), role=("comet", "cometDark", "pink", "cometLight")[k], width=1.5, depth=1.1, taper=0.15, chamfer=0.15)
    return m


BUILDERS = {"MeteorPangolin": meteor_pangolin, "CometAnteater": comet_anteater}

PIVOTS = {
    "MeteorPangolin": {
        "Body": (0, 0.4, 3.0), "Head": (0, -3.0, 4.6), "Tail": (0, 3.2, 4.6), "TailTip": (0, 6.9, 2.6),
        "LegFL": (1.8, -2.0, 3.2), "LegFR": (-1.8, -2.0, 3.2), "LegBL": (1.75, 2.3, 3.0), "LegBR": (-1.75, 2.3, 3.0),
    },
    "CometAnteater": {
        "Body": (0, 0.8, 5.0), "Head": (0, -4.9, 8.4), "Tongue": (0, -9.2, 7.35), "Mane": (0, -1.0, 9.2), "Tail": (0, 5.0, 7.0),
        "TailTip": (0, 8.6, 14.0), "LegFL": (2.6, -2.5, 6.4), "LegFR": (-2.6, -2.5, 6.4), "LegBL": (2.2, 3.8, 5.6), "LegBR": (-2.2, 3.8, 5.6),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {"MeteorPangolin": {"TailTip": "Tail"}, "CometAnteater": {"TailTip": "Tail", "Tongue": "Head"}}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
