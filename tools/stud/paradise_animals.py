import math

# Créatures du Paradis (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par paradise_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans paradise_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# La cour céleste des légendes (liste du 16 déc. avec Alexandre) : petits anges, bêtes sacrées dorées, gardiens ailés,
# jusqu'au souverain sur son trône de nuages. Ailes et auréoles oui ; ni croix, ni mains jointes, ni texte sacré (doc 03).
# Couloir blanc, or et lavande, très clair : chaque créature a des couleurs qui s'en détachent, et sa propre lumière.


def ring(m, name, center, radius, tilt, role, n=12, width=0.42, depth=0.34):
    # Anneau de n poutres (auréole) autour de `center`, couché à plat puis penché de `tilt` = (roulis, tangage) en degrés
    roll, pitch = (math.radians(a) for a in tilt)
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        x, y, z = math.cos(a) * radius, math.sin(a) * radius, 0.0
        x, z = x * math.cos(roll) - z * math.sin(roll), x * math.sin(roll) + z * math.cos(roll)
        y, z = y * math.cos(pitch) - z * math.sin(pitch), y * math.sin(pitch) + z * math.cos(pitch)
        pts.append((center[0] + x, center[1] + y, center[2] + z))
    for k in range(n):
        a, b = pts[k], pts[(k + 1) % n]
        m.beam(f"{name}{k}", start=a, end=tuple(p + (q - p) * 1.08 for p, q in zip(a, b)), role=role, width=width, depth=depth)
    return pts


def feather_wing(m, side, s, root, tips, role="wing", tip="wingTip", width=0.8, depth=0.3):
    # Petite aile de plumes : une plume par bout (blanche, bout lavande), un duvet à la racine
    w = f"Wing{side}"
    m.box(f"{w}__down", size=(1.0, 0.9, 1.0), at=(s * root[0], root[1], root[2]), role=role, chamfer=0.3)
    for k, (x, y, z) in enumerate(tips):
        a, b = (s * root[0], root[1], root[2]), (s * x, y, z)
        mid = tuple(p + (q - p) * 0.72 for p, q in zip(a, b))
        m.beam(f"{w}__quill{k}", start=a, end=mid, role=role, width=width, depth=depth, chamfer=0.1)
        m.beam(f"{w}__tip{k}", start=mid, end=b, role=tip, width=width * 0.85, depth=depth, taper=0.45, chamfer=0.08)


# Angelot : peau pêche, boucles caramel cuivré, toge de nuage blanche ombrée de lavande, trompette de laiton, auréole
# d'une lumière jaune or
ANGEL = dict(
    skin=fur("#FFC9A8"), skinShade=fur("#F2A988"), curl=fur("#C8743A"), curlLight=fur("#E0924E"), curlDark=fur("#9A5226"),
    toga=fur("#FBF8FF"), togaShade=fur("#D3C8F0"), togaDeep=fur("#B2A4E0"), wing=fur("#FFFDF8"), wingTip=fur("#B7A8E6"),
    belt=flat("#D9A53A"), brass=flat("#E8A030"), brassDark=flat("#A8701C"), blush=flat("#FF8FA8"), mouth=flat("#C9506E"),
    note=flat("#5E4CB0"), glow=flat("#FFD23A"),
)
ANGEL_HIDE = (0.0, 0.0, 3.4)  # le cœur de la toge, où dorment les fausses notes
ANGEL_HALO = (0.25, -0.1, 10.55)  # le centre de l'auréole, penchée sur les boucles
ANGEL_GRIP = (-2.75, -1.55, 3.75)  # la main droite, qui tient la trompette


def little_angel():
    # Angelot (Divin) : petit ange tout rond et dodu, grosse tête ronde, grosses boucles caramel cuivré et une mèche en
    # crochet sur le front, joues roses, bouche en cul-de-poule. Toge de nuage à gros bourrelets, blanche aux creux
    # lavande, drapé sur l'épaule, cordelière d'or terne. Ailes minuscules (WingL, WingR), plumes blanches au bout lavande.
    # Auréole trop grande pour lui (Halo), penchée sur ses boucles, d'une lumière jaune or. Sa main droite (ArmR) tient
    # une petite trompette de laiton (Horn). Cachées dans la toge : trois fausses notes (Note1…3)
    m = new("LittleAngel", **ANGEL)  # noqa: F821
    # Toge de nuage : trois étages ronds, bourrelets tout autour de l'ourlet et de la taille
    for k, (r, h, z, role, taper) in enumerate(((2.35, 1.1, 2.05, "toga", 1.08), (2.55, 1.6, 3.35, "toga", 0.95), (2.25, 1.1, 4.7, "toga", 0.82))):
        m.prism(f"Body__tier{k}", radius=r, height=h, at=(0, 0, z), role=role, sides=10, taper=taper)
    for k in range(10):
        a = math.radians(k * 36 + 18)
        m.box(f"Body__hem{k}", size=(1.35, 1.0, 1.0), at=(math.cos(a) * 2.35, math.sin(a) * 2.35, 1.75), role="togaShade" if k % 2 else "toga", chamfer=0.4, rot=(0, 0, k * 36 + 108))
    for k in range(8):
        a = math.radians(k * 45)
        m.box(f"Body__puff{k}", size=(1.2, 0.9, 0.9), at=(math.cos(a) * 2.5, math.sin(a) * 2.5, 3.0), role="toga", chamfer=0.38, rot=(0, 0, k * 45 + 90))
        m.box(f"Body__fold{k}", size=(0.9, 0.5, 0.5), at=(math.cos(a) * 2.6, math.sin(a) * 2.6, 2.45), role="togaDeep", chamfer=0.18, rot=(0, 0, k * 45 + 90))
    # Cordelière d'or terne, drapé lavande sur l'épaule gauche
    m.prism("Body__belt", radius=2.52, height=0.3, at=(0, 0, 4.15), role="belt", sides=10)
    m.box("Body__knot", size=(0.55, 0.35, 0.55), at=(0.7, -2.45, 4.1), role="belt", chamfer=0.12)
    m.beam("Body__tassel", start=(0.7, -2.5, 3.9), end=(0.85, -2.55, 3.1), role="belt", width=0.22, depth=0.22)
    m.beam("Body__drape", start=(1.5, -1.6, 5.3), end=(-0.9, -2.2, 3.4), role="togaShade", width=0.9, depth=0.4, chamfer=0.2)
    m.beam("Body__drapeBack", start=(1.5, 1.6, 5.3), end=(-0.9, 2.2, 3.4), role="togaShade", width=0.9, depth=0.4, chamfer=0.2)
    m.box("Body__neck", size=(1.3, 1.3, 0.7), at=(0, -0.1, 5.4), role="skin", chamfer=0.3)
    for k in range(3):
        m.box(f"Note{k + 1}__head", size=(0.6, 0.34, 0.5), at=ANGEL_HIDE, role="note", chamfer=0.14)
        m.beam(f"Note{k + 1}__stem", start=(ANGEL_HIDE[0] + 0.24, ANGEL_HIDE[1], ANGEL_HIDE[2]), end=(ANGEL_HIDE[0] + 0.24, ANGEL_HIDE[1], ANGEL_HIDE[2] + 1.0), role="note", width=0.14, depth=0.14)
        m.box(f"Note{k + 1}__flag", size=(0.42, 0.14, 0.22), at=(ANGEL_HIDE[0] + 0.4, ANGEL_HIDE[1], ANGEL_HIDE[2] + 0.9), role="note", rot=(0, 25, 0))

    # Grosse tête ronde, petit nez, joues roses, bouche ronde
    m.box("Head__skull", size=(4.6, 4.2, 4.2), at=(0, -0.2, 7.65), role="skin", chamfer=1.45)
    m.box("Head__chin", size=(2.6, 1.0, 0.8), at=(0, -1.75, 6.0), role="skin", chamfer=0.35)
    m.box("Head__nose", size=(0.5, 0.3, 0.38), at=(0, -2.42, 7.1), role="skinShade", chamfer=0.12)
    m.box("Head__mouth", size=(0.46, 0.2, 0.42), at=(0, -2.36, 6.45), role="mouth", chamfer=0.12)
    eyes(m, 0.92, -2.3, 7.75, w=0.82, h=1.1)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.85, 0.2, 0.5), at=(s * 1.5, -2.22, 6.85), role="blush", chamfer=0.12)
        m.box(f"Head__brow{side}", size=(0.6, 0.2, 0.18), at=(s * 0.92, -2.32, 8.7), role="curlDark", chamfer=0.05)
        m.box(f"Head__ear{side}", size=(0.5, 0.95, 1.05), at=(s * 2.35, -0.15, 7.45), role="skin", chamfer=0.22)
    # Boucles caramel : calotte, arrière, une couronne de bouclettes, la mèche en crochet sur le front
    m.box("Head__cap", size=(4.75, 4.3, 1.45), at=(0, 0.05, 9.4), role="curl", chamfer=0.6)
    m.box("Head__back", size=(4.6, 1.2, 3.3), at=(0, 1.55, 8.05), role="curl", chamfer=0.5)
    for k in range(14):
        a = math.radians(k * 360 / 14 - 90)
        role = ("curlLight", "curl", "curlDark")[k % 3]
        z = 9.0 + 0.25 * ((k * 5) % 3)
        if math.sin(a) < -0.55:
            z += 0.45  # front dégagé
        m.box(f"Head__lock{k}", size=(1.1, 1.1, 1.0), at=(math.cos(a) * 2.3, math.sin(a) * 2.2 - 0.05, z), role=role, chamfer=0.42, rot=(0, 0, k * 25))
    for k, (x, y) in enumerate(((-1.2, -0.9), (0.3, -1.2), (1.4, -0.4), (-0.6, 0.5), (0.8, 0.9), (-1.5, 1.2), (0.1, 1.7))):
        m.box(f"Head__top{k}", size=(1.25, 1.2, 0.7), at=(x, y, 10.2), role=("curlLight", "curl", "curlDark")[k % 3], chamfer=0.32, rot=(0, 0, k * 33))
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((0.6, 8.0), (1.3, 7.2))):
            m.box(f"Head__side{side}{k}", size=(0.9, 1.0, 1.0), at=(s * 2.35, y, z), role="curlLight" if k else "curl", chamfer=0.38)
    for k, (x, y, z) in enumerate(((0.0, -1.7, 10.1), (0.25, -2.05, 10.5), (0.05, -2.3, 10.85), (-0.3, -2.15, 10.7))):
        m.box(f"Head__hook{k}", size=(0.55, 0.55, 0.5), at=(x, y, z), role="curlLight" if k % 2 else "curl", chamfer=0.2)

    # Auréole trop grande, penchée, posée sur les boucles côté gauche
    pts = ring(m, "HaloGlowA__seg", ANGEL_HALO, 2.75, (11, 4), "glow")
    m.box("Halo__core", size=(0.2, 0.2, 0.2), at=pts[0], role="belt")

    # Ailes minuscules
    for side, s in (("L", 1), ("R", -1)):
        feather_wing(m, side, s, (0.95, 2.1, 5.0), ((2.6, 2.9, 6.4), (2.9, 3.0, 5.5), (2.4, 2.9, 4.6)))

    # Bras dodus : le gauche le long du corps, le droit tient la trompette, pavillon vers l'avant
    m.beam("ArmL__arm", start=(2.0, -0.2, 4.95), end=(2.65, -0.75, 3.75), role="skin", width=0.95, depth=0.95, chamfer=0.3)
    m.box("ArmL__hand", size=(0.9, 0.9, 0.85), at=(2.75, -0.95, 3.45), role="skin", chamfer=0.32)
    m.box("ArmL__sleeve", size=(1.25, 1.2, 0.9), at=(2.0, -0.15, 4.95), role="toga", chamfer=0.38)
    m.beam("ArmR__arm", start=(-2.0, -0.2, 4.95), end=(-2.7, -1.35, 3.95), role="skin", width=0.95, depth=0.95, chamfer=0.3)
    m.box("ArmR__hand", size=(0.9, 0.9, 0.9), at=ANGEL_GRIP, role="skin", chamfer=0.32)
    m.box("ArmR__sleeve", size=(1.25, 1.2, 0.9), at=(-2.0, -0.15, 4.95), role="toga", chamfer=0.38)
    gx, gy, gz = ANGEL_GRIP
    m.box("Horn__mouthpiece", size=(0.3, 0.45, 0.3), at=(gx, gy + 0.7, gz + 0.05), role="brassDark", chamfer=0.06)
    m.beam("Horn__tube", start=(gx, gy + 0.5, gz + 0.02), end=(gx, gy - 2.2, gz - 0.35), role="brass", width=0.34, depth=0.34)
    m.beam("Horn__loop", start=(gx, gy - 0.4, gz - 0.3), end=(gx, gy - 1.6, gz - 0.5), role="brass", width=0.28, depth=0.28)
    for k in range(3):
        m.box(f"Horn__valve{k}", size=(0.26, 0.3, 0.55), at=(gx, gy - 0.55 - 0.34 * k, gz + 0.18 - 0.05 * k), role="brassDark", chamfer=0.05)
    m.prism("Horn__bell", radius=0.42, height=0.9, at=(gx, gy - 2.55, gz - 0.4), role="brass", sides=8, taper=2.0, rot=(90, 0, 0))
    m.prism("Horn__rim", radius=0.86, height=0.12, at=(gx, gy - 3.02, gz - 0.4), role="brassDark", sides=8, rot=(90, 0, 0))

    # Petites jambes dodues, pieds nus
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegF{side}__leg", size=(0.95, 0.95, 1.2), at=(s * 0.85, 0.0, 1.15), role="skin", chamfer=0.3)
        m.box(f"LegF{side}__foot", size=(1.05, 1.45, 0.65), at=(s * 0.88, -0.3, 0.33), role="skin", chamfer=0.28)
        m.box(f"LegF{side}__toes", size=(0.8, 0.2, 0.25), at=(s * 0.88, -1.04, 0.3), role="skinShade", chamfer=0.05)
    return m


# Chaton chérubin : crème tigré caramel, museau et ventre blancs, nez rose, ailes de plumes blanches au bout lavande,
# petite auréole d'or mate penchée ; la plume d'or qu'il chasse laisse une traînée rose framboise qui brille
KITTEN = dict(
    fur=fur("#FFE4C2"), furLight=fur("#FFF8EE"), stripe=fur("#D98A45"), stripeDark=fur("#B0652A"), nose=flat("#FF7F9E"),
    earIn=flat("#FFB0C2"), wing=fur("#FFFDF8"), wingTip=fur("#B7A8E6"), halo=flat("#F0BE3A"), quill=flat("#F5C542"),
    quillDark=flat("#C8902A"), glow=flat("#FF4F9A"),
)
KIT_HIDE = (0.0, 0.6, 3.6)  # le cœur du corps, où dort la plume d'or
KIT_HALO = (1.15, -3.05, 10.05)  # le centre de l'auréole, penchée sur l'oreille gauche
KIT_LEGS = {"F": (1.15, -1.55), "B": (1.2, 2.55)}


def cherub_kitten():
    # Chaton chérubin (Divin) : chaton dodu à grosse tête, debout sur ses quatre pattes, crème tigré caramel (rayures sur
    # le dos, la queue et le front), museau, plastron, ventre et chaussettes blancs, nez rose, grands yeux. Oreilles crème
    # au bout caramel, dedans rose. Ailes de plumes (WingL, WingR) blanches au bout lavande, repliées vers le haut. Petite
    # auréole d'or mate (Halo), penchée sur l'oreille gauche. Queue en point d'interrogation. Cachée dans le corps : la
    # plume d'or (Feather) à traînée rose framboise lumineuse, qu'il chasse
    m = new("CherubKitten", **KITTEN)  # noqa: F821
    # Corps : tonneau crème, ventre blanc, plastron duveteux, rayures caramel sur le dos
    m.box("Body__main", size=(3.6, 6.0, 3.0), at=(0, 0.6, 3.6), role="fur", chamfer=1.0)
    m.box("Body__belly", size=(2.6, 4.2, 0.6), at=(0, 0.6, 2.2), role="furLight", chamfer=0.25)
    m.box("Body__chest", size=(2.8, 1.1, 2.3), at=(0, -2.35, 3.7), role="furLight", chamfer=0.5)
    for k, y in enumerate((-1.2, 0.2, 1.6, 2.9)):
        m.box(f"Body__stripe{k}", size=(3.7, 0.55, 1.5), at=(0, y, 4.45), role="stripe" if k % 2 == 0 else "stripeDark", chamfer=0.22)
    m.box("Body__spine", size=(0.7, 5.0, 0.3), at=(0, 0.8, 5.12), role="stripeDark", chamfer=0.1)
    # La plume d'or, à plat dans un plan vertical, couchée le long du corps (le bout vers l'avant) ; sa traînée rose
    # framboise brille derrière le tuyau
    hx, hy, hz = KIT_HIDE
    m.box("Feather__shaft", size=(0.12, 3.4, 0.14), at=(hx, hy, hz), role="quillDark")
    for k, (dy, h, role) in enumerate(((-1.25, 0.55, "quill"), (-0.6, 1.0, "quill"), (0.1, 1.2, "quill"), (0.75, 1.0, "quillDark"), (1.25, 0.6, "quill"))):
        m.box(f"Feather__vane{k}", size=(0.14, 0.7, h), at=(hx, hy + dy, hz + 0.05), role=role, chamfer=0.05)
    for k in range(3):
        m.box(f"FeatherGlowA__trail{k}", size=(0.16, 0.42, 0.42 - 0.1 * k), at=(hx, hy + 1.85 + 0.35 * k, hz), role="glow", chamfer=0.05)

    # Grosse tête ronde de chaton
    m.box("Head__skull", size=(4.6, 3.8, 3.9), at=(0, -3.3, 6.65), role="fur", chamfer=1.3)
    m.box("Head__muzzle", size=(2.2, 0.6, 1.3), at=(0, -5.25, 5.85), role="furLight", chamfer=0.45)
    m.box("Head__chin", size=(1.3, 0.5, 0.5), at=(0, -5.05, 5.1), role="furLight", chamfer=0.2)
    m.box("Head__nose", size=(0.62, 0.3, 0.42), at=(0, -5.6, 6.3), role="nose", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouth{side}", size=(0.42, 0.15, 0.13), at=(s * 0.22, -5.58, 5.78), role="ink", rot=(0, -s * 25, 0))
        m.box(f"Head__fluff{side}", size=(0.9, 1.6, 1.3), at=(s * 2.3, -3.9, 5.75), role="furLight", chamfer=0.4)
        m.box(f"Head__whisker{side}", size=(1.2, 0.12, 0.12), at=(s * 1.65, -5.35, 6.0), role="stripeDark", rot=(0, -s * 8, 0))
    eyes(m, 1.05, -5.2, 7.0, w=1.0, h=1.25)  # noqa: F821
    # Le « M » tigré sur le front, rayures sur les joues
    m.box("Head__mark", size=(0.4, 0.3, 1.0), at=(0, -5.1, 8.05), role="stripe", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__markSide{side}", size=(0.35, 0.3, 0.8), at=(s * 0.62, -5.0, 8.15), role="stripe", chamfer=0.08, rot=(0, s * 14, 0))
        m.box(f"Head__cheekStripe{side}", size=(0.3, 0.8, 0.22), at=(s * 2.32, -3.3, 6.9), role="stripe", chamfer=0.06)
        # Oreilles crème au bout caramel, dedans rose
        m.beam(f"Head__ear{side}", start=(s * 1.4, -2.95, 8.2), end=(s * 1.85, -2.95, 9.6), role="fur", width=1.6, depth=0.7, taper=0.35, chamfer=0.15)
        m.beam(f"Head__earTip{side}", start=(s * 1.85, -2.95, 9.55), end=(s * 1.95, -2.95, 10.1), role="stripe", width=0.6, depth=0.7, taper=0.4, chamfer=0.08)
        m.beam(f"Head__earIn{side}", start=(s * 1.42, -3.32, 8.35), end=(s * 1.78, -3.32, 9.35), role="earIn", width=0.95, depth=0.2, taper=0.35)

    # Petite auréole d'or mate, penchée sur l'oreille gauche
    pts = ring(m, "Halo__seg", KIT_HALO, 1.15, (-24, 6), "halo", n=10, width=0.32, depth=0.26)
    m.box("Halo__core", size=(0.2, 0.2, 0.2), at=pts[0], role="halo")

    # Ailes de plumes repliées vers le haut et l'arrière
    for side, s in (("L", 1), ("R", -1)):
        feather_wing(m, side, s, (1.55, -0.5, 5.05), ((3.5, 0.7, 7.7), (3.85, 1.5, 6.9), (3.75, 2.2, 6.0), (3.3, 2.5, 5.2)), width=0.9, depth=0.32)

    # Pattes : chaussettes blanches ; les arrière plus épaisses
    for end, (x, y) in KIT_LEGS.items():
        for side, s in (("L", 1), ("R", -1)):
            L = f"Leg{end}{side}"
            if end == "B":
                m.box(f"{L}__thigh", size=(1.35, 2.0, 1.9), at=(s * (x + 0.15), y, 3.1), role="fur", chamfer=0.6)
                m.box(f"{L}__stripe", size=(1.42, 0.35, 1.2), at=(s * (x + 0.15), y + 0.2, 3.3), role="stripe", chamfer=0.1)
            m.beam(f"{L}__leg", start=(s * x, y, 3.0), end=(s * x, y, 0.6), role="fur", width=1.05, depth=1.05, chamfer=0.3)
            m.box(f"{L}__paw", size=(1.2, 1.45, 0.75), at=(s * x, y - 0.15, 0.38), role="furLight", chamfer=0.3)
            for j in (-1, 1):
                m.box(f"{L}__toe{j}", size=(0.14, 0.2, 0.32), at=(s * x + j * 0.22, y - 0.88, 0.4), role="earIn")

    # Queue en point d'interrogation, rayée, bout caramel foncé
    tail = ((0, 3.45, 4.2), (0, 4.55, 5.4), (0, 4.9, 6.9), (0, 4.55, 8.1), (0, 3.95, 8.55))
    for k, (a, b) in enumerate(zip(tail, tail[1:])):
        m.beam(f"Tail__seg{k}", start=a, end=b, role=("fur", "stripe", "fur", "stripeDark")[k], width=0.9 - 0.06 * k, depth=0.9 - 0.06 * k, chamfer=0.25)
    return m



# Qilin d'or : robe vert jade aux écailles bordées d'or, ventre crème, bois blancs, crinière et barbe de nuage, sabots
# d'or posés sur des petits nuages ; yeux et cœurs des fleurs d'une lumière menthe
QILIN = dict(
    jade=fur("#2FA67A"), jadeLight=fur("#5CCB9A"), jadeDark=fur("#1E7A58"), gold=flat("#F2B533"), goldDark=flat("#C08420"),
    belly=fur("#F3E7C6"), cloud=fur("#FFFFFF"), cloudShade=fur("#D6CCF0"), antler=fur("#FBF7EE"), nose=flat("#1A4A38"),
    glow=flat("#6CFFC4"),
)
QILIN_HIDE = (0.0, 0.3, 5.6)  # le cœur du ventre, où dorment les fleurs d'or
QILIN_LEGS = {"F": (1.1, -2.2), "B": (1.15, 2.6)}


def cloud_puffs(m, name, spots, size=1.2, shade_every=3):
    # Bourrelets de nuage : blancs, un sur `shade_every` ombré de lavande
    for k, (x, y, z) in enumerate(spots):
        role = "cloudShade" if k % shade_every == shade_every - 1 else "cloud"
        m.box(f"{name}{k}", size=(size, size, size * 0.85), at=(x, y, z), role=role, chamfer=size * 0.34)


def golden_qilin():
    # Qilin d'or (Oméga) : cerf-dragon élancé et noble, robe vert jade couverte d'écailles bordées d'or, ventre et gorge
    # en plaques crème, petites écailles d'or le long du dos. Tête de dragon-cerf : chanfrein long, naseaux, deux longs
    # barbillons d'or, barbiche de nuage, bois blancs ramifiés, yeux d'une lumière menthe. Crinière de nuage blanche
    # ombrée de lavande le long de l'encolure, queue de lion au toupet de nuage. Pattes fines, sabots d'or posés sur des
    # petits nuages (ils suivent les pas). Cachées dans le ventre : six fleurs d'or au cœur menthe (Flower1…6)
    m = new("GoldenQilin", **QILIN)  # noqa: F821
    # Corps : poitrail, tonneau, croupe
    m.box("Body__barrel", size=(2.8, 6.2, 2.6), at=(0, 0.3, 5.6), role="jade", chamfer=0.9)
    m.box("Body__chest", size=(2.8, 1.8, 2.9), at=(0, -2.4, 5.85), role="jade", chamfer=0.9)
    m.box("Body__rump", size=(3.0, 2.4, 2.6), at=(0, 2.8, 6.0), role="jade", chamfer=0.9)
    for k in range(5):
        m.box(f"Body__plate{k}", size=(2.0, 0.85, 0.4), at=(0, -1.9 + 1.0 * k, 4.28), role="belly", chamfer=0.12)
    # Écailles jade clair bordées d'or sur les flancs, en quinconce
    for side, s in (("L", 1), ("R", -1)):
        for r, z in enumerate((6.4, 5.7, 5.0)):
            for k in range(5 if r % 2 == 0 else 4):
                y = -1.9 + 1.1 * k + (0.55 if r % 2 else 0)
                m.box(f"Body__scale{side}{r}{k}", size=(0.14, 0.9, 0.55), at=(s * 1.42, y, z), role="jadeLight", chamfer=0.04)
                m.box(f"Body__edge{side}{r}{k}", size=(0.18, 0.9, 0.13), at=(s * 1.44, y, z - 0.33), role="gold")
    for k in range(6):
        m.box(f"Body__ridge{k}", size=(0.5, 0.6, 0.35), at=(0, -1.6 + 1.0 * k, 6.95 - 0.04 * k), role="gold", chamfer=0.12, rot=(0, 0, 45))
    # Encolure qui monte vers l'avant, gorge crème, crinière de nuage derrière
    m.beam("Body__neck", start=(0, -2.3, 6.3), end=(0, -3.75, 9.5), role="jade", width=1.6, depth=1.9, taper=0.85, chamfer=0.5)
    m.beam("Body__throat", start=(0, -3.0, 6.2), end=(0, -4.35, 9.0), role="belly", width=1.1, depth=0.6, chamfer=0.2)
    cloud_puffs(m, "Body__mane", [(0, -2.25 - 0.3 * k, 7.4 + 0.65 * k) for k in range(5)], size=1.35)
    cloud_puffs(m, "Body__maneSide", [(s * 0.55, -2.0 - 0.3 * k, 7.0 + 0.7 * k) for k in range(4) for s in (1, -1)], size=0.9, shade_every=2)
    # Tête de dragon-cerf
    m.box("Head__brow", size=(1.9, 2.0, 1.8), at=(0, -4.2, 10.1), role="jade", chamfer=0.55)
    m.beam("Head__snout", start=(0, -4.9, 10.2), end=(0, -6.5, 9.55), role="jade", width=1.4, depth=1.35, taper=0.9, chamfer=0.4)
    m.box("Head__nose", size=(1.5, 0.9, 1.1), at=(0, -6.75, 9.45), role="jadeLight", chamfer=0.35)
    m.box("Head__jaw", size=(1.2, 1.8, 0.5), at=(0, -5.9, 8.9), role="belly", chamfer=0.18)
    m.box("Head__mouth", size=(1.0, 0.14, 0.12), at=(0, -7.2, 9.08), role="nose")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.3, 0.2, 0.25), at=(s * 0.38, -7.22, 9.65), role="nose", chamfer=0.05)
        m.box(f"HeadGlowA__eye{side}", size=(0.3, 0.75, 0.5), at=(s * 0.95, -4.95, 10.35), role="glow", chamfer=0.08)
        m.box(f"Head__pupil{side}", size=(0.12, 0.3, 0.42), at=(s * 1.1, -5.0, 10.35), role="ink")
        m.box(f"Head__browGold{side}", size=(0.5, 0.9, 0.22), at=(s * 0.85, -4.95, 10.8), role="gold", chamfer=0.05, rot=(-12, 0, 0))
        m.beam(f"Head__ear{side}", start=(s * 0.85, -3.7, 10.7), end=(s * 1.75, -3.35, 11.15), role="jade", width=0.35, depth=0.6, taper=0.3, chamfer=0.08)
        # Barbillons d'or qui partent du museau et flottent en arrière
        m.beam(f"Head__barbel{side}", start=(s * 0.7, -6.6, 9.35), end=(s * 1.5, -5.7, 8.5), role="gold", width=0.2, depth=0.2)
        m.beam(f"Head__barbelTip{side}", start=(s * 1.5, -5.7, 8.5), end=(s * 2.0, -4.5, 8.8), role="gold", width=0.18, depth=0.18, taper=0.4)
        # Bois blancs ramifiés
        a, b, c = (s * 0.55, -3.9, 10.9), (s * 0.95, -3.4, 12.4), (s * 1.35, -2.6, 13.3)
        m.beam(f"Head__antler{side}", start=a, end=b, role="antler", width=0.42, depth=0.42, chamfer=0.08)
        m.beam(f"Head__antlerTop{side}", start=b, end=c, role="antler", width=0.36, depth=0.36, taper=0.4, chamfer=0.06)
        m.beam(f"Head__tine{side}0", start=(s * 0.8, -3.6, 11.8), end=(s * 1.15, -4.35, 12.65), role="antler", width=0.3, depth=0.3, taper=0.35)
        m.beam(f"Head__tine{side}1", start=(s * 1.1, -3.1, 12.75), end=(s * 1.9, -3.35, 13.35), role="antler", width=0.28, depth=0.28, taper=0.35)
    cloud_puffs(m, "Head__beard", [(0, -6.0, 8.55), (0, -5.6, 8.2)], size=0.85)
    cloud_puffs(m, "Head__forelock", [(0, -4.6, 11.05), (0.3, -4.1, 11.2)], size=0.8)
    # Pattes fines, sabots d'or sur des petits nuages
    for side, s in (("L", 1), ("R", -1)):
        for end, (x, y) in QILIN_LEGS.items():
            L, x = f"Leg{end}{side}", s * x
            if end == "F":
                m.beam(f"{L}__arm", start=(x, y, 5.0), end=(x, y - 0.05, 2.9), role="jade", width=1.0, depth=1.15, taper=0.8, chamfer=0.25)
                m.box(f"{L}__knee", size=(0.9, 1.0, 0.65), at=(x, y - 0.05, 2.85), role="jadeLight", chamfer=0.25)
                m.beam(f"{L}__cannon", start=(x, y - 0.05, 2.6), end=(x, y - 0.1, 1.15), role="jade", width=0.68, depth=0.78, chamfer=0.18)
                hy = y - 0.1
            else:
                m.box(f"{L}__thigh", size=(1.2, 2.2, 2.4), at=(x, y + 0.1, 5.2), role="jade", chamfer=0.55)
                m.beam(f"{L}__gaskin", start=(x, y + 0.3, 4.3), end=(x, y + 0.7, 2.7), role="jade", width=0.9, depth=1.05, taper=0.75, chamfer=0.22)
                m.box(f"{L}__hock", size=(0.85, 0.9, 0.65), at=(x, y + 0.65, 2.65), role="jadeLight", chamfer=0.22)
                m.beam(f"{L}__cannon", start=(x, y + 0.6, 2.5), end=(x, y + 0.05, 1.15), role="jade", width=0.68, depth=0.78, chamfer=0.18)
                hy = y + 0.05
            m.box(f"{L}__hoof", size=(0.95, 1.05, 0.55), at=(x, hy, 0.95), role="gold", chamfer=0.12)
            m.box(f"{L}__cloud", size=(1.5, 1.6, 0.7), at=(x, hy, 0.35), role="cloud", chamfer=0.3)
            for k, (dx, dy) in enumerate(((0.65, 0.5), (-0.65, -0.45))):
                m.box(f"{L}__puff{k}", size=(0.75, 0.75, 0.55), at=(x + s * dx, hy + dy, 0.35), role="cloudShade", chamfer=0.22)
    # Queue de lion, toupet de nuage
    m.beam("Tail__root", start=(0, 3.9, 6.6), end=(0, 5.0, 6.0), role="jade", width=0.55, depth=0.55, chamfer=0.15)
    m.beam("Tail__mid", start=(0, 5.0, 6.0), end=(0, 5.55, 5.0), role="jade", width=0.5, depth=0.5, chamfer=0.12)
    cloud_puffs(m, "Tail__tuft", [(0, 5.7, 4.6), (0.35, 5.95, 4.15), (-0.3, 5.5, 4.05)], size=0.85)
    # Cachées : six fleurs d'or debout, cœur menthe, tige jade
    hx, hy, hz = QILIN_HIDE
    for k in range(6):
        F = f"Flower{k + 1}"
        m.beam(f"{F}__stem", start=(hx, hy, hz - 1.1), end=(hx, hy, hz + 0.55), role="jadeDark", width=0.24, depth=0.24)
        m.box(f"{F}__leaf", size=(0.7, 0.18, 0.3), at=(hx + 0.35, hy, hz - 0.45), role="jade", rot=(0, -30, 0))
        for j in range(5):
            a = math.radians(j * 72)
            m.box(f"{F}__petal{j}", size=(0.6, 0.16, 0.75), at=(hx + 0.45 * math.cos(a), hy + 0.45 * math.sin(a), hz + 0.72), role="gold", chamfer=0.07, rot=(0, 0, j * 72 + 90))
        m.box(f"{F}GlowA__heart", size=(0.46, 0.46, 0.4), at=(hx, hy, hz + 0.68), role="glow", chamfer=0.08)
    return m


# Lamassu : corps bleu lapis profond, barbe et boucles tressées bleu nuit, visage ivoire chaud, ailes à plumes or et
# blanc, haute couronne d'or à cornes, sabots d'or ; yeux, joyau de la couronne et mur de lumière turquoise
LAMASSU = dict(
    lapis=fur("#2F55B8"), lapisLight=fur("#4D74D2"), lapisDark=fur("#203C8C"), night=fur("#1A2452"), nightLight=fur("#2C3A78"),
    gold=flat("#F2B533"), goldDark=flat("#B98322"), face=fur("#EBCFA8"), faceShade=fur("#D4B288"), lip=flat("#B4605A"),
    wing=fur("#FFFFFF"), wingShade=fur("#E2DAF0"), glow=flat("#2FE6E0"),
)
LAM_HIDE = (0.0, 0.4, 6.4)  # le cœur du ventre, où dorment les pans du mur de lumière (2 rangs de 4, en arc devant lui)
LAM_LEGS = {"F": (1.45, -2.7), "B": (1.55, 3.2)}


def lamassu_wing(m, side, s):
    # Grande aile repliée le long du flanc, qui monte au-dessus du dos et part en arrière : chaque plume a sa base d'or
    # (couvertures), son long corps blanc et sa pointe d'or
    w, n = f"Wing{side}", 7
    a, b = (s * 2.15, -2.1, 8.3), (s * 2.3, -1.2, 12.3)
    m.box(f"{w}__shoulder", size=(0.7, 1.6, 1.6), at=(s * 2.1, -2.0, 8.6), role="gold", chamfer=0.3)
    for k in range(n):
        u = k / (n - 1)
        r = tuple(p + (q - p) * u for p, q in zip(a, b))
        tip = (s * 2.45, 3.0 + 0.45 * k, r[2] + 0.4 + 0.3 * k)
        mid = tuple(p + (q - p) * 0.3 for p, q in zip(r, tip))
        end = tuple(p + (q - p) * 0.88 for p, q in zip(r, tip))
        m.beam(f"{w}__covert{k}", start=r, end=mid, role="gold" if k % 2 else "goldDark", width=0.34, depth=0.95, chamfer=0.08)
        m.beam(f"{w}__feather{k}", start=mid, end=end, role="wing" if k % 2 == 0 else "wingShade", width=0.3, depth=0.9, chamfer=0.08)
        m.beam(f"{w}__tip{k}", start=end, end=tip, role="gold", width=0.3, depth=0.8, taper=0.5, chamfer=0.06)


def lamassu():
    # Lamassu (Oméga) : le gardien de la grande porte d'or. Taureau ailé colossal, corps bleu lapis massif, poitrail
    # large, garrot puissant ; pattes en colonnes, bracelets et sabots d'or, touffes de poils bleu nuit tressées derrière les
    # pattes. Tête de roi barbu au visage ivoire : yeux d'une lumière turquoise, sourcils et moustache bleu nuit, longue
    # barbe carrée tressée en rangs de boucles barrée de deux bandes d'or, boucles en rangs sur la nuque, boucles d'oreilles
    # d'or. Haute couronne d'or cylindrique à cornes et joyau turquoise. Grandes ailes repliées (WingL, WingR), plumes or et
    # blanc qui montent au-dessus du dos. Queue tressée. Cachés dans le ventre : huit pans du mur de lumière (Wall1…8)
    m = new("Lamassu", **LAMASSU)  # noqa: F821
    m.box("Body__barrel", size=(4.0, 7.4, 3.8), at=(0, 0.4, 6.4), role="lapis", chamfer=1.2)
    m.box("Body__chest", size=(4.1, 2.4, 4.3), at=(0, -2.9, 6.85), role="lapis", chamfer=1.2)
    m.box("Body__withers", size=(3.6, 2.8, 1.4), at=(0, -1.7, 8.55), role="lapis", chamfer=0.6)
    m.box("Body__rump", size=(4.2, 2.8, 3.8), at=(0, 3.6, 6.6), role="lapis", chamfer=1.2)
    m.box("Body__belly", size=(3.0, 5.2, 0.5), at=(0, 0.5, 4.6), role="lapisLight", chamfer=0.2)
    # Rangs de boucles bleu nuit sur le flanc (comme les statues), collier d'or au pied du cou
    for side, s in (("L", 1), ("R", -1)):
        for r, z in enumerate((7.6, 6.7)):
            for k in range(4):
                m.box(f"Body__curl{side}{r}{k}", size=(0.2, 0.7, 0.6), at=(s * 2.02, -0.6 + 1.3 * k + 0.65 * r, z), role="lapisDark", chamfer=0.12)
    m.box("Body__collar", size=(3.4, 0.6, 3.0), at=(0, -3.65, 8.5), role="gold", chamfer=0.25, rot=(-30, 0, 0))
    m.beam("Body__neck", start=(0, -3.2, 8.2), end=(0, -4.25, 10.2), role="lapis", width=2.3, depth=2.3, chamfer=0.7)
    # Tête de roi : visage ivoire, nez droit, yeux turquoise, sourcils, moustache, lèvres
    m.box("Head__face", size=(2.4, 2.2, 2.6), at=(0, -4.8, 11.05), role="face", chamfer=0.6)
    m.box("Head__nose", size=(0.5, 0.5, 0.85), at=(0, -6.0, 11.0), role="faceShade", chamfer=0.15)
    m.box("Head__lip", size=(0.6, 0.15, 0.16), at=(0, -5.95, 10.25), role="lip")
    m.box("Head__mustache", size=(1.5, 0.35, 0.32), at=(0, -6.0, 10.55), role="night", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.55, 0.2, 0.3), at=(s * 0.55, -5.95, 11.45), role="glow", chamfer=0.05)
        m.box(f"Head__pupil{side}", size=(0.2, 0.1, 0.28), at=(s * 0.55, -6.07, 11.45), role="ink")
        m.box(f"Head__brow{side}", size=(0.85, 0.25, 0.22), at=(s * 0.55, -5.95, 11.85), role="night", rot=(0, s * 8, 0))
        m.box(f"Head__mustacheCurl{side}", size=(0.4, 0.35, 0.4), at=(s * 0.85, -5.95, 10.4), role="nightLight", chamfer=0.12)
        m.box(f"Head__ear{side}", size=(0.35, 0.6, 0.85), at=(s * 1.25, -4.7, 11.1), role="faceShade", chamfer=0.12)
        m.box(f"Head__earring{side}", size=(0.3, 0.3, 0.45), at=(s * 1.3, -4.75, 10.45), role="gold", chamfer=0.08)
        # Boucles de la nuque, en rangs, de part et d'autre
        for r in range(3):
            m.box(f"Head__lock{side}{r}", size=(0.6, 1.5, 0.6), at=(s * 1.2, -3.9, 10.6 - 0.65 * r), role="night" if r % 2 == 0 else "nightLight", chamfer=0.18)
    m.box("Head__hair", size=(2.6, 1.5, 2.6), at=(0, -3.9, 11.0), role="night", chamfer=0.4)
    # Longue barbe carrée tressée : rangs de boucles, deux bandes d'or
    m.box("Head__beard", size=(2.2, 1.0, 2.9), at=(0, -5.5, 8.75), role="night", chamfer=0.25)
    for r in range(5):
        z = 9.85 - 0.55 * r
        if r in (1, 3):
            m.box(f"Head__beardBand{r}", size=(2.3, 1.08, 0.2), at=(0, -5.5, z + 0.27), role="gold")
        for k in range(4):
            m.box(f"Head__beardCurl{r}{k}", size=(0.45, 0.2, 0.42), at=(-0.78 + 0.52 * k, -6.05, z), role="nightLight" if (r + k) % 2 else "night", chamfer=0.1)
    # Haute couronne d'or : cylindre, anneaux de cornes, crête, joyau turquoise
    m.prism("Head__crown", radius=1.35, height=2.0, at=(0, -4.75, 13.3), role="gold", sides=8, turn=22.5, taper=1.08)
    for k, z in enumerate((12.65, 13.3, 13.95)):
        m.prism(f"Head__hornRing{k}", radius=1.42 + 0.03 * k, height=0.18, at=(0, -4.75, z), role="goldDark", sides=8, turn=22.5)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__horn{side}", start=(s * 1.0, -5.65, 12.5), end=(s * 0.3, -5.95, 13.7), role="goldDark", width=0.22, depth=0.22, taper=0.5)
    for k in range(8):
        a = math.radians(k * 45)
        m.box(f"Head__crest{k}", size=(0.4, 0.4, 0.5), at=(math.cos(a) * 1.25, -4.75 + math.sin(a) * 1.25, 14.5), role="gold", chamfer=0.1, rot=(0, 0, k * 45))
    m.box("HeadGlowA__jewel", size=(0.5, 0.2, 0.55), at=(0, -6.05, 13.3), role="glow", chamfer=0.08, rot=(0, 45, 0))
    # Ailes
    for side, s in (("L", 1), ("R", -1)):
        lamassu_wing(m, side, s)
    # Pattes en colonnes : bracelets et sabots d'or, touffes tressées derrière
    for side, s in (("L", 1), ("R", -1)):
        for end, (x, y) in LAM_LEGS.items():
            L, x = f"Leg{end}{side}", s * x
            if end == "F":
                m.beam(f"{L}__arm", start=(x, y, 5.6), end=(x, y, 1.6), role="lapis", width=1.5, depth=1.65, taper=0.85, chamfer=0.4)
                m.box(f"{L}__tuft", size=(0.8, 0.6, 1.6), at=(x, y + 0.85, 3.5), role="night", chamfer=0.2)
                hy = y
            else:
                m.box(f"{L}__thigh", size=(1.7, 2.8, 3.0), at=(x, y + 0.1, 5.6), role="lapis", chamfer=0.7)
                m.beam(f"{L}__hock", start=(x, y + 0.3, 4.4), end=(x, y + 0.65, 2.4), role="lapis", width=1.35, depth=1.5, taper=0.85, chamfer=0.35)
                m.beam(f"{L}__cannon", start=(x, y + 0.65, 2.45), end=(x, y + 0.15, 1.5), role="lapis", width=1.2, depth=1.3, chamfer=0.3)
                m.box(f"{L}__tuft", size=(0.8, 0.6, 1.4), at=(x, y + 1.35, 2.5), role="night", chamfer=0.2)
                hy = y + 0.15
            m.box(f"{L}__band", size=(1.7, 1.8, 0.5), at=(x, hy, 1.45), role="gold", chamfer=0.12)
            m.box(f"{L}__hoof", size=(1.7, 1.95, 1.25), at=(x, hy - 0.08, 0.625), role="gold", chamfer=0.25)
            m.box(f"{L}__cleft", size=(0.14, 0.12, 1.0), at=(x, hy - 1.07, 0.6), role="goldDark")
    # Queue tressée
    m.beam("Tail__root", start=(0, 4.95, 7.8), end=(0, 5.6, 5.7), role="lapisDark", width=0.5, depth=0.5, chamfer=0.12)
    m.box("Tail__braid", size=(0.75, 0.75, 1.5), at=(0, 5.7, 4.95), role="night", chamfer=0.2)
    m.box("Tail__band", size=(0.85, 0.85, 0.22), at=(0, 5.7, 5.6), role="gold")
    # Cachés : huit pans du mur de lumière, couchés dans le ventre (un bandeau d'or en haut)
    hx, hy, hz = LAM_HIDE
    for k in range(8):
        P = f"Wall{k + 1}"
        m.box(f"{P}GlowA__light", size=(0.25, 5.6, 3.2), at=(hx, hy, hz - 0.05), role="glow")
        m.box(f"{P}__cap", size=(0.4, 5.6, 0.3), at=(hx, hy, hz + 1.7), role="gold")
    return m



# Paladin céleste : armure d'acier bleuté aux filets d'or, cape et tabard lavande profond, ailes blanches au bout
# lavande, visière sombre ; l'épée de lumière et les yeux bleu ciel
PALADIN = dict(
    steel=flat("#7C8AA8"), steelLight=flat("#A7B3CC"), steelDark=flat("#56627E"), gold=flat("#F2B533"), goldDark=flat("#B98322"),
    cape=fur("#9C84D8"), capeDark=fur("#7A63B8"), wing=fur("#FFFFFF"), wingTip=fur("#D6CCF0"), visor=flat("#232842"),
    leather=flat("#5A4636"), glow=flat("#5CC8FF"),
)
PAL_GRIP = (-2.85, -0.95, 5.85)  # le gantelet droit qui tient l'épée
PAL_SHIELD = (3.3, -1.0, 6.8)  # le milieu du bouclier, sur l'avant-bras gauche
PAL_CAPE = (0.0, 1.75, 6.4)  # le milieu de la cape, où dorment les grands pans du dôme
PAL_HIDE = (0.0, 0.3, 8.45)  # le milieu du plastron, où dorment les pans penchés du dôme
PAL_TALL, PAL_TILTED = 8, 8  # pans du dôme : un étage de grands cadres debout, une couronne de cadres penchés
PAL_CROWN = (2.8, 3.6, 55)  # un pan penché : largeur, hauteur, inclinaison vers le milieu (degrés)
PAL_SHIELD_N = (math.sqrt(0.5), -math.sqrt(0.5), 0.0)  # vers où regarde le bouclier (devant, à gauche)
PAL_SHIELD_T = (math.sqrt(0.5), math.sqrt(0.5), 0.0)  # sa largeur


def ward_frame(m, piece, center, width, height, tilt=0.0):
    # Pan du dôme : un cadre de lumière vide (on voit le paladin au travers), penché de `tilt` degrés (le haut vers
    # l'arrière, +y) ; un petit noyau qui ne brille pas, au milieu d'un montant
    cx, cy, cz = center
    t = math.radians(tilt)
    up = (0.0, math.sin(t), math.cos(t))

    def at(u, v):
        return (cx + u, cy + up[1] * v, cz + up[2] * v)

    w, h = width / 2, height / 2
    corners = [at(-w, -h), at(w, -h), at(w, h), at(-w, h)]
    for k in range(4):
        a, b = corners[k], corners[(k + 1) % 4]
        m.beam(f"{piece}GlowA__edge{k}", start=a, end=b, role="glow", width=0.22, depth=0.14)
    m.beam(f"{piece}GlowA__mid", start=at(-w, 0), end=at(w, 0), role="glow", width=0.14, depth=0.1)
    m.box(f"{piece}__core", size=(0.1, 0.06, 0.1), at=at(-w, 0), role="steelDark")  # la pièce non lumineuse


def shield_at(u, v, w=0.0):
    # Point du bouclier : u le long de sa largeur, v en hauteur, w vers l'avant
    c, n, t = PAL_SHIELD, PAL_SHIELD_N, PAL_SHIELD_T
    return (c[0] + t[0] * u + n[0] * w, c[1] + t[1] * u + n[1] * w, c[2] + v)


def celestial_paladin():
    # Paladin céleste (Cosmique) : féroce. Un chevalier en armure de plates d'acier bleuté aux bords d'or, haut et droit.
    # Grand heaume fermé à visière sombre d'où brillent deux yeux bleu ciel, deux petites ailes d'or sur les tempes, crête
    # d'or. Grosses épaulières rondes, plastron bombé au petit soleil d'or, ceinture d'or, tassettes, tabard lavande devant,
    # cape lavande profond derrière, grandes ailes blanches repliées au bout lavande. À gauche, un bouclier au soleil ailé
    # d'or ; à droite, l'épée de lumière bleu ciel tenue droite, garde en ailes relevées (jamais une croix). Cachés : les
    # pans du dôme de lumière, huit grands dans la cape (Ward1…8), huit penchés dans le plastron (Ward9…16)
    m = new("CelestialPaladin", **PALADIN)  # noqa: F821
    # Tassettes, ceinture, ventre de plates, plastron bombé, gorgerin
    m.box("Body__faulds", size=(3.7, 2.7, 1.7), at=(0, 0.1, 4.75), role="steel", chamfer=0.35, taper=(0.9, 0.9))
    m.box("Body__fauldRim", size=(3.8, 2.8, 0.25), at=(0, 0.1, 3.95), role="gold", chamfer=0.08)
    m.box("Body__belt", size=(3.6, 2.6, 0.5), at=(0, 0.1, 5.75), role="gold", chamfer=0.12)
    m.box("Body__buckle", size=(0.8, 0.2, 0.6), at=(0, -1.25, 5.75), role="goldDark", chamfer=0.08)
    m.box("Body__plackart", size=(3.4, 2.5, 1.5), at=(0, 0.1, 6.6), role="steel", chamfer=0.45)
    m.box("Body__chest", size=(4.3, 2.9, 2.8), at=(0, 0.1, 8.3), role="steel", chamfer=0.7)
    m.box("Body__chestPlate", size=(3.2, 0.3, 2.0), at=(0, -1.35, 8.35), role="steelLight", chamfer=0.25)
    m.box("Body__chestRim", size=(4.4, 3.0, 0.25), at=(0, 0.1, 7.0), role="gold", chamfer=0.08)
    m.box("Body__gorget", size=(2.4, 2.1, 0.75), at=(0, 0.1, 9.95), role="steelDark", chamfer=0.25)
    m.box("Body__gorgetRim", size=(2.5, 2.2, 0.2), at=(0, 0.1, 9.65), role="gold", chamfer=0.06)
    # Petit soleil d'or au milieu du plastron : un disque et sa couronne de rayons
    m.box("Body__sun", size=(0.8, 0.2, 0.8), at=(0, -1.55, 8.4), role="gold", chamfer=0.22)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        m.box(f"Body__ray{k}", size=(0.22, 0.14, 0.22), at=(0.68 * math.cos(a), -1.52, 8.4 + 0.68 * math.sin(a)), role="gold", chamfer=0.04)
    # Tabard lavande qui tombe devant, entre les jambes ; cape derrière, des épaules aux mollets
    m.box("Body__tabard", size=(1.7, 0.25, 3.2), at=(0, -1.35, 4.3), role="cape", chamfer=0.06, taper=(1.15, 1))
    m.box("Body__tabardHem", size=(1.75, 0.3, 0.22), at=(0, -1.37, 2.8), role="gold")
    m.box("Body__cape", size=(4.6, 0.4, 8.2), at=(0, 1.75, 6.4), role="cape", chamfer=0.1, taper=(0.85, 1))
    m.box("Body__capeFold", size=(0.5, 0.2, 7.6), at=(1.0, 1.98, 6.2), role="capeDark")
    m.box("Body__capeFold2", size=(0.5, 0.2, 7.6), at=(-1.0, 1.98, 6.2), role="capeDark")
    m.box("Body__capeHem", size=(4.6, 0.45, 0.25), at=(0, 1.75, 2.35), role="gold")
    m.box("Body__capeTop", size=(4.0, 0.9, 0.5), at=(0, 1.45, 10.2), role="capeDark", chamfer=0.15)
    # Heaume : cloche, visière sombre aux yeux bleu ciel, bord d'or, crête d'or, petites ailes d'or aux tempes
    m.box("Head__helm", size=(2.2, 2.3, 2.5), at=(0, 0.0, 11.5), role="steel", chamfer=0.6)
    m.box("Head__dome", size=(1.9, 2.0, 0.6), at=(0, 0.05, 12.85), role="steelLight", chamfer=0.25)
    m.box("Head__visor", size=(1.8, 0.3, 1.1), at=(0, -1.15, 11.4), role="visor", chamfer=0.12)
    m.box("Head__snout", size=(1.0, 0.35, 0.7), at=(0, -1.25, 10.85), role="steelDark", chamfer=0.12)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.55, 0.2, 0.22), at=(s * 0.45, -1.3, 11.55), role="glow")
        m.box(f"Head__trim{side}", size=(0.18, 2.3, 2.3), at=(s * 1.08, 0.0, 11.45), role="gold", chamfer=0.05)
        for k, (dy, dz, h) in enumerate(((0.0, 0.0, 1.3), (0.35, -0.15, 1.0), (0.7, -0.3, 0.75))):
            m.beam(f"Head__wing{side}{k}", start=(s * 1.15, 0.1 + dy, 11.9 + dz), end=(s * 1.55, 0.45 + dy * 1.4, 11.9 + dz + h), role="gold", width=0.2, depth=0.38, taper=0.4)
    m.box("Head__crest", size=(0.3, 2.2, 0.55), at=(0, 0.15, 13.3), role="gold", chamfer=0.08)
    m.box("Head__brow", size=(2.3, 0.3, 0.25), at=(0, -1.18, 12.05), role="gold")
    # Épaulières, bras de plates, coudières d'or, gantelets
    for side, s in (("L", 1), ("R", -1)):
        A = f"Arm{side}"
        m.box(f"{A}__pauldron", size=(1.9, 2.5, 1.3), at=(s * 2.55, 0.1, 9.75), role="steel", chamfer=0.5)
        m.box(f"{A}__pauldronTop", size=(1.5, 2.1, 0.45), at=(s * 2.55, 0.1, 10.45), role="steelLight", chamfer=0.18)
        m.box(f"{A}__pauldronRim", size=(2.0, 2.6, 0.22), at=(s * 2.6, 0.1, 9.15), role="gold", chamfer=0.06)
        m.beam(f"{A}__upper", start=(s * 2.6, 0.1, 9.3), end=(s * 2.75, 0.0, 7.6), role="steelDark", width=1.0, depth=1.05, chamfer=0.25)
        m.box(f"{A}__elbow", size=(1.15, 1.2, 0.7), at=(s * 2.75, 0.0, 7.6), role="gold", chamfer=0.25)
        m.beam(f"{A}__vambrace", start=(s * 2.75, 0.0, 7.5), end=(s * 2.85, -0.8, 6.15), role="steel", width=1.05, depth=1.1, taper=0.9, chamfer=0.25)
        m.box(f"{A}__gauntlet", size=(1.1, 1.2, 1.0), at=(s * 2.85, -0.92, 5.85), role="steelDark", chamfer=0.3)
    # Jambes : cuissards, genouillères d'or, grèves, solerets
    for side, s in (("L", 1), ("R", -1)):
        L = f"LegF{side}"
        m.beam(f"{L}__cuisse", start=(s * 1.05, 0.05, 5.0), end=(s * 1.1, -0.05, 3.0), role="steel", width=1.35, depth=1.45, taper=0.85, chamfer=0.35)
        m.box(f"{L}__knee", size=(1.25, 1.15, 0.85), at=(s * 1.1, -0.35, 2.9), role="gold", chamfer=0.3)
        m.beam(f"{L}__greave", start=(s * 1.1, -0.05, 2.8), end=(s * 1.1, 0.0, 0.85), role="steel", width=1.15, depth=1.25, chamfer=0.3)
        m.box(f"{L}__sabaton", size=(1.25, 2.0, 0.75), at=(s * 1.1, -0.35, 0.375), role="steelDark", chamfer=0.22)
        m.box(f"{L}__toe", size=(1.0, 0.7, 0.5), at=(s * 1.1, -1.35, 0.3), role="steelLight", chamfer=0.15)
        m.box(f"{L}__cuff", size=(1.3, 1.4, 0.25), at=(s * 1.1, 0.0, 0.85), role="gold", chamfer=0.06)
    # Ailes repliées dans le dos : un bord d'attaque qui monte au-dessus de l'épaule, des pennes qui retombent jusqu'aux mollets
    for side, s in (("L", 1), ("R", -1)):
        W = f"Wing{side}"
        root, wrist = (s * 0.9, 1.8, 9.6), (s * 1.75, 3.3, 12.0)
        m.box(f"{W}__base", size=(0.8, 0.8, 0.9), at=(s * 0.9, 1.95, 9.6), role="wing", chamfer=0.25)
        m.beam(f"{W}__edge", start=root, end=wrist, role="wing", width=0.5, depth=0.75, chamfer=0.15)
        n = 7
        for k in range(n):
            u = k / (n - 1)
            p = tuple(a + (b - a) * u for a, b in zip(root, wrist))
            tip = (s * (1.25 + 0.4 * u), 2.5 + 2.2 * u, 6.8 - 3.6 * u)
            mid = tuple(a + (b - a) * 0.78 for a, b in zip(p, tip))
            m.beam(f"{W}__feather{k}", start=p, end=mid, role="wing", width=0.26, depth=0.78, chamfer=0.06)
            m.beam(f"{W}__tip{k}", start=mid, end=tip, role="wingTip", width=0.24, depth=0.7, taper=0.45, chamfer=0.05)
    # L'épée de lumière tenue droite : poignée de cuir, pommeau d'or, garde en ailes relevées, lame bleu ciel
    gx, gy, gz = PAL_GRIP
    m.beam("Sword__grip", start=(gx, gy, gz - 0.75), end=(gx, gy, gz + 0.65), role="leather", width=0.32, depth=0.32)
    m.box("Sword__pommel", size=(0.5, 0.5, 0.45), at=(gx, gy, gz - 0.85), role="gold", chamfer=0.14)
    m.box("Sword__collar", size=(0.62, 0.45, 0.35), at=(gx, gy, gz + 0.75), role="gold", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Sword__guard{side}", start=(gx, gy, gz + 0.72), end=(gx + s * 0.7, gy, gz + 1.25), role="gold", width=0.3, depth=0.3, taper=0.5)
        m.beam(f"Sword__guardTip{side}", start=(gx + s * 0.68, gy, gz + 1.22), end=(gx + s * 0.85, gy, gz + 1.75), role="goldDark", width=0.2, depth=0.2, taper=0.3)
    m.beam("SwordGlowA__blade", start=(gx, gy, gz + 0.9), end=(gx, gy, gz + 5.9), role="glow", width=0.55, depth=0.16, taper=0.75)
    m.beam("SwordGlowA__point", start=(gx, gy, gz + 5.85), end=(gx, gy, gz + 6.55), role="glow", width=0.41, depth=0.13, taper=0.05)
    # Le bouclier au soleil ailé sur l'avant-bras gauche : acier bleuté bordé d'or, pointe en bas
    q = math.degrees(math.atan2(PAL_SHIELD_N[0], -PAL_SHIELD_N[1]))
    m.box("Shield__rim", size=(3.1, 0.26, 2.3), at=shield_at(0, 0.45, -0.06), role="gold", chamfer=0.12, rot=(0, 0, q))
    m.box("Shield__face", size=(2.8, 0.3, 2.1), at=shield_at(0, 0.45, 0.0), role="steel", chamfer=0.1, rot=(0, 0, q))
    m.beam("Shield__rimPoint", start=shield_at(0, -0.55, -0.06), end=shield_at(0, -2.25, -0.06), role="gold", width=3.1, depth=0.26, taper=0.12, roll=-q)
    m.beam("Shield__point", start=shield_at(0, -0.55, 0.0), end=shield_at(0, -2.05, 0.0), role="steel", width=2.8, depth=0.3, taper=0.1, roll=-q)
    m.box("Shield__sun", size=(0.95, 0.2, 0.95), at=shield_at(0, 0.0, 0.22), role="gold", chamfer=0.28, rot=(0, 0, q))
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        m.box(f"Shield__ray{k}", size=(0.26, 0.16, 0.26), at=shield_at(0.8 * math.cos(a), 0.8 * math.sin(a), 0.2), role="gold", chamfer=0.05, rot=(0, 0, q))
    for side, s in (("L", 1), ("R", -1)):
        for k, (u, v) in enumerate(((0.75, 0.3), (1.0, 0.65), (1.2, 1.0))):
            m.box(f"Shield__wing{side}{k}", size=(0.55, 0.16, 0.24), at=shield_at(s * u, v - 0.15, 0.2), role="goldDark" if k % 2 else "gold", chamfer=0.04, rot=(0, 0, q))
    m.beam("Shield__strap", start=(2.82, -0.55, 6.85), end=shield_at(0, 0.05, -0.12), role="leather", width=0.35, depth=0.35)
    # Cachés : les pans du dôme, grands dans la cape, penchés dans le plastron
    for k in range(PAL_TALL):
        ward_frame(m, f"Ward{k + 1}", PAL_CAPE, 3.4, 7.6)
    for k in range(PAL_TILTED):
        ward_frame(m, f"Ward{PAL_TALL + k + 1}", PAL_HIDE, PAL_CROWN[0], PAL_CROWN[1], tilt=PAL_CROWN[2])
    return m


# Roue céleste : anneaux or à face bleu nuit, couverts d'yeux blancs aux iris violets, paupières d'or ; flamme blanche au
# cœur violet ; le rayon violet
WHEEL = dict(
    gold=flat("#F2B533"), goldDark=flat("#B98322"), navy=flat("#1C2457"), sclera=flat("#FFFFFF"), flame=flat("#FFFFFF"),
    flameShade=flat("#E6DCFF"), glow=flat("#A45CFF"),
)
WHEEL_C = (0.0, 0.0, 6.76)  # le centre des anneaux et de la flamme
WHEEL_RINGS = {  # anneau : (rayon, plan, segments, yeux)
    "A": (6.6, "yz", 22, 8),
    "B": (4.75, "xz", 18, 6),
    "C": (2.95, "xy", 14, 4),
}
WHEEL_BAND = 1.25  # du bord d'or extérieur au bord intérieur
WHEEL_TILT = math.radians(30)  # le petit anneau, penché au repos autour de ses tourillons (jamais une croix vue de face)


def wheel_dir(plane, a):
    # Direction dans le plan de l'anneau, et son axe
    c, s = math.cos(a), math.sin(a)
    ct, st = math.cos(WHEEL_TILT), math.sin(WHEEL_TILT)
    return {"yz": ((0, c, s), (1, 0, 0)), "xz": ((c, 0, s), (0, 1, 0)), "xy": ((c, s * ct, s * st), (0, -st, ct))}[plane]


def wheel_point(plane, r, a, w=0.0):
    d, n = wheel_dir(plane, a)
    return tuple(WHEEL_C[i] + d[i] * r + n[i] * w for i in range(3))


def wheel_box(m, name, plane, r, a, w, radial, tangent, axial, role, chamfer=0.0):
    # Petit bloc posé sur l'anneau, tourné avec lui : `radial`, `tangent`, `axial` = ses tailles
    deg = math.degrees(a)
    size, rot = {
        "yz": ((axial, radial, tangent), (deg, 0, 0)),
        "xz": ((radial, axial, tangent), (0, -deg, 0)),
        "xy": ((radial, tangent, axial), None),
    }[plane]
    if rot is None:  # le petit anneau penché : tourner dans son plan, puis le pencher autour de x
        from mathutils import Matrix

        e = (Matrix.Rotation(WHEEL_TILT, 3, "X") @ Matrix.Rotation(a, 3, "Z")).to_euler("XYZ")
        rot = tuple(math.degrees(v) for v in e)
    m.box(name, size=size, at=wheel_point(plane, r, a, w), role=role, chamfer=chamfer, rot=rot)


def celestial_wheel():
    # Roue céleste (Cosmique) : féroce, étrange. Trois anneaux imbriqués comme un gyroscope : le grand (RingA) debout de
    # profil, qui roule comme une roue ; le moyen (RingB) de face, qui frotte le grand en haut et en bas (il tourne autour de
    # la verticale, sans suivre le grand quand il roule) ; le petit (RingC) à plat, tenu au moyen sur les côtés. Chaque anneau : deux bords d'or et une large face
    # bleu nuit, couverte d'yeux sur ses deux faces (blanc, iris violet qui brille, pupille fendue) ; des paupières d'or
    # (LidA, LidB, LidC) qui glissent le long de l'anneau pour les fermer. Au centre, une flamme blanche au cœur violet.
    # Cachés dans la flamme : six tronçons du rayon (Ray1…6)
    m = new("CelestialWheel", **WHEEL)  # noqa: F821
    cx, cy, cz = WHEEL_C
    # La flamme : un bloc blanc haut, des langues courtes, un cœur violet (elle tient dans le petit anneau qui tourne)
    m.box("Body__flame", size=(1.45, 1.45, 2.25), at=(cx, cy, cz), role="flame", chamfer=0.5)
    m.box("Body__flameShade", size=(1.3, 1.3, 0.6), at=(cx, cy, cz - 0.75), role="flameShade", chamfer=0.25)
    for k, (dx, dy) in enumerate(((0.3, -0.2), (-0.3, 0.15), (0.05, 0.3))):
        m.beam(f"Body__tongue{k}", start=(cx + dx, cy + dy, cz + 0.6), end=(cx + dx * 1.2, cy + dy * 1.2, cz + 1.45), role="flame", width=0.45, depth=0.45, taper=0.15)
    m.box("BodyGlowA__heart", size=(0.95, 0.95, 1.2), at=(cx, cy, cz - 0.1), role="glow", chamfer=0.25)
    for ring, (R, plane, n, eyes) in WHEEL_RINGS.items():
        P = f"Ring{ring}"
        mid = R - WHEEL_BAND / 2
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1.08) / n
            m.beam(f"{P}__out{k}", start=wheel_point(plane, R, a), end=wheel_point(plane, R, b), role="gold", width=0.44, depth=0.44)
            m.beam(f"{P}__in{k}", start=wheel_point(plane, R - WHEEL_BAND, a), end=wheel_point(plane, R - WHEEL_BAND, b), role="goldDark", width=0.44, depth=0.44)
            chord = 2 * mid * math.sin(math.pi / n) * 1.12
            wheel_box(m, f"{P}__face{k}", plane, mid, 2 * math.pi * (k + 0.5) / n, 0, 0.95, chord, 0.4, "navy")
        # Les yeux, sur les deux faces, et leurs paupières ouvertes (posées entre deux yeux)
        for k in range(eyes):
            a = 2 * math.pi * (k + 0.25) / eyes
            lid = a + math.pi / eyes
            for f, w in (("F", 1), ("B", -1)):
                wheel_box(m, f"{P}__eye{f}{k}", plane, mid, a, w * 0.27, 0.85, 1.1, 0.16, "sclera", chamfer=0.08)
                wheel_box(m, f"{P}GlowA__iris{f}{k}", plane, mid, a, w * 0.35, 0.55, 0.55, 0.12, "glow", chamfer=0.06)
                wheel_box(m, f"{P}__pupil{f}{k}", plane, mid, a, w * 0.41, 0.46, 0.16, 0.08, "ink")
                wheel_box(m, f"Lid{ring}__lid{f}{k}", plane, mid, lid, w * 0.33, 0.95, 1.2, 0.3, "gold", chamfer=0.08)
                wheel_box(m, f"Lid{ring}__lash{f}{k}", plane, mid, lid, w * 0.49, 0.08, 1.0, 0.05, "goldDark")
    # Tourillons : le moyen tenu au grand en haut et en bas, le petit tenu au moyen sur les côtés ; un palier d'or en face
    ra, rb, rc = (WHEEL_RINGS[r][0] for r in "ABC")
    for s, tag in ((1, "T"), (-1, "D")):
        m.beam(f"RingB__pin{tag}", start=(cx, cy, cz + s * (rb - 0.1)), end=(cx, cy, cz + s * (ra - WHEEL_BAND + 0.05)), role="goldDark", width=0.42, depth=0.42)
        m.box(f"RingB__cap{tag}", size=(0.7, 0.7, 0.3), at=(cx, cy, cz + s * (ra - WHEEL_BAND - 0.35)), role="gold", chamfer=0.1)
    for s, tag in ((1, "L"), (-1, "R")):
        m.beam(f"RingC__pin{tag}", start=(cx + s * (rc - 0.1), cy, cz), end=(cx + s * (rb - WHEEL_BAND + 0.05), cy, cz), role="goldDark", width=0.38, depth=0.38)
        m.box(f"RingB__bearing{tag}", size=(0.5, 0.7, 0.7), at=(cx + s * (rb - WHEEL_BAND - 0.05), cy, cz), role="gold", chamfer=0.12)
    # Cachés dans la flamme : les tronçons du rayon
    for k in range(6):
        m.box(f"Ray{k + 1}GlowA__beam", size=(0.95, 0.95, 2.0), at=(cx, cy, cz), role="glow")
        m.box(f"Ray{k + 1}__core", size=(0.2, 0.2, 1.6), at=(cx, cy, cz), role="flame")  # la pièce non lumineuse
    return m



# Séraphin : armure et jupe de plumes prune profond aux filets d'or, masque d'or aux fentes corail, longs cheveux
# ivoire, six ailes blanches au bout ambre, épée de flammes blanches au cœur corail
SERAPH = dict(
    plum=fur("#5E2350"), plumLight=fur("#7E3A6E"), plumDark=fur("#3F1636"), gold=flat("#F2B533"), goldDark=flat("#B98322"),
    hair=fur("#F4E9D8"), hairShade=fur("#D9C7AE"), wing=fur("#FFFFFF"), wingShade=fur("#EDE6F5"), wingTip=fur("#FFB45A"),
    flame=flat("#FFFFFF"), flameShade=flat("#FFE2D6"), slit=flat("#2A0F24"), glow=flat("#FF5A3C"),
)
SER_GRIP = (-2.7, -1.0, 6.0)  # le gantelet droit qui tient l'épée
SER_HIDE = (0.0, 0.3, 7.6)  # le milieu du plastron, où dorment les plumes de la gerbe
SER_FEATHER_TILT = 18  # pente des plumes de la gerbe, en degrés
SER_WINGS = {  # paire : (racine, poignet, (première pointe, dernière pointe), plumes), entrouvertes dans le dos
    "WingTop": ((0.75, 1.55, 10.4), (2.9, 2.4, 13.8), ((2.0, 2.4, 10.6), (3.9, 3.0, 12.4)), 6),
    "Wing": ((0.95, 1.7, 9.5), (3.4, 3.0, 12.0), ((1.6, 2.6, 4.8), (4.6, 4.0, 7.6)), 9),
    "WingLow": ((0.85, 1.55, 7.7), (3.0, 2.4, 6.6), ((1.4, 2.2, 3.6), (3.8, 2.8, 3.2)), 6),
}


def lerp(a, b, u):
    return tuple(p + (q - p) * u for p, q in zip(a, b))


def seraph_wing(m, piece, s, root, wrist, tips, n):
    # Aile entrouverte : bord d'attaque de la racine au poignet, plumes qui retombent, blanches au bout ambre
    r, w = (s * root[0], root[1], root[2]), (s * wrist[0], wrist[1], wrist[2])
    t0, t1 = (s * tips[0][0], tips[0][1], tips[0][2]), (s * tips[1][0], tips[1][1], tips[1][2])
    m.box(f"{piece}__base", size=(0.7, 0.7, 0.8), at=r, role="wing", chamfer=0.22)
    m.beam(f"{piece}__edge", start=r, end=w, role="wing", width=0.45, depth=0.65, chamfer=0.14)
    for k in range(n):
        u = k / (n - 1)
        p, tip = lerp(r, w, u), lerp(t0, t1, u)
        mid = lerp(p, tip, 0.74)
        m.beam(f"{piece}__feather{k}", start=p, end=mid, role="wing" if k % 2 == 0 else "wingShade", width=0.26, depth=0.72, chamfer=0.06)
        m.beam(f"{piece}__tip{k}", start=mid, end=tip, role="wingTip", width=0.24, depth=0.64, taper=0.45, chamfer=0.05)


def seraph():
    # Séraphin (Suprême) : féroce. Grand ange guerrier, haut et mince, en armure prune profond aux bords d'or : plastron
    # bombé au joyau corail, deux chevrons d'or en V, ceinture d'or, jupe de grandes plumes prune aux pointes d'or,
    # grèves prune, bottes d'or. Visage caché par un masque d'or aux fentes corail, longs cheveux ivoire, diadème à trois
    # flammèches d'or, auréole d'or. Six ailes entrouvertes dans le dos (WingTop, Wing, WingLow), blanches au bout ambre.
    # À droite, l'épée de flammes blanches au cœur corail, garde en ailes relevées (jamais une croix). Cachées dans le
    # plastron : dix plumes de la gerbe (Feather1…10)
    m = new("Seraph", **SERAPH)  # noqa: F821
    # Jupe de plumes : douze grandes plumes prune autour de la taille, pointes d'or
    for k in range(12):
        a = math.radians(k * 30 + 15)
        x, y = math.cos(a) * 1.85, math.sin(a) * 1.75 + 0.1
        m.box(f"Body__skirt{k}", size=(1.0, 0.35, 2.4), at=(x, y, 4.4), role="plum" if k % 2 else "plumLight", chamfer=0.12, rot=(0, 0, k * 30 + 105))
        m.box(f"Body__skirtTip{k}", size=(0.7, 0.36, 0.4), at=(x * 1.02, y * 1.02, 3.1), role="gold", chamfer=0.1, rot=(0, 0, k * 30 + 105))
    # Hanches, ceinture, plastron bombé, chevrons, joyau, gorgerin
    m.box("Body__hips", size=(3.4, 2.4, 1.4), at=(0, 0.1, 5.2), role="plumDark", chamfer=0.35)
    m.box("Body__belt", size=(3.6, 2.6, 0.45), at=(0, 0.1, 5.95), role="gold", chamfer=0.12)
    m.box("Body__chest", size=(4.0, 2.7, 2.8), at=(0, 0.1, 7.6), role="plum", chamfer=0.65)
    m.box("Body__plate", size=(3.0, 0.3, 1.9), at=(0, -1.3, 7.75), role="plumLight", chamfer=0.25)
    m.box("Body__rim", size=(4.1, 2.8, 0.22), at=(0, 0.1, 6.3), role="gold", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__chevron{side}", start=(s * 1.35, -1.47, 8.75), end=(s * 0.12, -1.47, 7.35), role="gold", width=0.24, depth=0.18)
    m.box("Body__setting", size=(1.0, 0.22, 1.0), at=(0, -1.5, 7.95), role="goldDark", chamfer=0.25)
    m.box("BodyGlowA__gem", size=(0.62, 0.24, 0.62), at=(0, -1.6, 7.95), role="glow", chamfer=0.18)
    m.box("Body__gorget", size=(2.2, 2.0, 0.6), at=(0, 0.1, 9.25), role="gold", chamfer=0.2)
    # Tête : cheveux ivoire, masque d'or aux fentes corail, diadème, auréole
    m.box("Head__hair", size=(2.3, 2.4, 2.4), at=(0, 0.3, 10.9), role="hair", chamfer=0.6)
    m.beam("Head__mane", start=(0, 1.05, 11.4), end=(0, 1.45, 8.4), role="hair", width=2.0, depth=0.8, taper=0.8, chamfer=0.2)
    for k, x in enumerate((-0.6, 0.0, 0.6)):
        m.beam(f"Head__strand{k}", start=(x, 1.5, 11.0), end=(x * 1.1, 1.9, 8.3), role="hairShade", width=0.24, depth=0.2)
    m.box("Head__mask", size=(2.0, 0.4, 2.1), at=(0, -0.95, 10.75), role="gold", chamfer=0.3)
    m.box("Head__brow", size=(2.1, 0.3, 0.3), at=(0, -1.18, 11.35), role="goldDark", chamfer=0.08)
    m.box("Head__nose", size=(0.32, 0.3, 0.75), at=(0, -1.2, 10.6), role="goldDark", chamfer=0.08)
    m.box("Head__mouth", size=(0.62, 0.15, 0.12), at=(0, -1.17, 10.05), role="slit")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(0.55, 0.2, 0.18), at=(s * 0.48, -1.17, 10.95), role="glow")
        m.box(f"Head__cheek{side}", size=(0.5, 0.2, 0.45), at=(s * 0.7, -1.15, 10.3), role="goldDark", chamfer=0.1)
    m.box("Head__circlet", size=(2.45, 2.6, 0.32), at=(0, 0.3, 11.8), role="gold", chamfer=0.08)
    for k, (x, h) in enumerate(((-0.55, 0.55), (0.0, 0.85), (0.55, 0.55))):
        m.beam(f"Head__spark{k}", start=(x, -0.95, 11.85), end=(x * 1.2, -1.05, 11.85 + h), role="gold", width=0.28, depth=0.2, taper=0.2)
    halo = ring(m, "Head__halo", (0, 0.55, 12.75), 1.45, (0, -14), "gold", n=12, width=0.3, depth=0.26)
    m.beam("Head__haloStem", start=(0, 1.2, 11.9), end=halo[3], role="goldDark", width=0.2, depth=0.2)
    # Épaulières en plumes d'or, bras prune, canons d'or, gantelets d'or
    for side, s in (("L", 1), ("R", -1)):
        A = f"Arm{side}"
        m.box(f"{A}__pauldron", size=(1.6, 2.2, 1.0), at=(s * 2.35, 0.1, 9.1), role="gold", chamfer=0.4)
        for k in range(3):
            m.box(f"{A}__plume{k}", size=(0.5, 1.8, 0.9), at=(s * (2.75 + 0.18 * k), 0.1, 8.75 - 0.3 * k), role="goldDark" if k % 2 else "gold", chamfer=0.15)
        m.beam(f"{A}__upper", start=(s * 2.45, 0.1, 8.9), end=(s * 2.6, 0.0, 7.4), role="plum", width=0.95, depth=1.0, chamfer=0.25)
        m.beam(f"{A}__bracer", start=(s * 2.6, 0.0, 7.35), end=(s * 2.7, -0.82, 6.2), role="gold", width=1.0, depth=1.05, taper=0.9, chamfer=0.25)
        m.box(f"{A}__hand", size=(1.0, 1.1, 0.9), at=(s * 2.7, -0.95, 6.0), role="goldDark", chamfer=0.3)
    # Jambes : grèves prune, genouillères d'or, bottes d'or
    for side, s in (("L", 1), ("R", -1)):
        L = f"LegF{side}"
        m.beam(f"{L}__greave", start=(s * 1.0, 0.05, 5.2), end=(s * 1.0, 0.0, 0.7), role="plumDark", width=1.1, depth=1.2, taper=0.9, chamfer=0.3)
        m.box(f"{L}__knee", size=(1.15, 1.0, 0.8), at=(s * 1.0, -0.45, 2.75), role="gold", chamfer=0.28)
        m.box(f"{L}__boot", size=(1.2, 1.9, 0.8), at=(s * 1.0, -0.3, 0.4), role="gold", chamfer=0.22)
        m.box(f"{L}__toe", size=(0.95, 0.6, 0.45), at=(s * 1.0, -1.3, 0.28), role="goldDark", chamfer=0.14)
        m.box(f"{L}__cuff", size=(1.25, 1.3, 0.25), at=(s * 1.0, 0.0, 0.88), role="goldDark", chamfer=0.06)
    # Six ailes entrouvertes
    for name, (root, wrist, tips, n) in SER_WINGS.items():
        for side, s in (("L", 1), ("R", -1)):
            seraph_wing(m, f"{name}{side}", s, root, wrist, tips, n)
    # L'épée de flammes blanches : poignée, pommeau, garde en ailes relevées, cœur corail, flammes en dents de scie
    gx, gy, gz = SER_GRIP
    m.beam("Sword__grip", start=(gx, gy, gz - 0.75), end=(gx, gy, gz + 0.65), role="plumDark", width=0.32, depth=0.32)
    m.box("Sword__pommel", size=(0.5, 0.5, 0.45), at=(gx, gy, gz - 0.85), role="gold", chamfer=0.14)
    m.box("Sword__collar", size=(0.62, 0.45, 0.35), at=(gx, gy, gz + 0.75), role="gold", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Sword__guard{side}", start=(gx, gy, gz + 0.72), end=(gx + s * 0.75, gy, gz + 1.3), role="gold", width=0.3, depth=0.3, taper=0.5)
        m.beam(f"Sword__guardTip{side}", start=(gx + s * 0.72, gy, gz + 1.27), end=(gx + s * 0.88, gy, gz + 1.85), role="goldDark", width=0.2, depth=0.2, taper=0.3)
    m.beam("SwordGlowA__core", start=(gx, gy, gz + 0.85), end=(gx, gy, gz + 6.4), role="glow", width=0.26, depth=0.3)
    for k in range(7):
        s = 1 if k % 2 else -1
        m.box(f"Sword__flame{k}", size=(0.5, 0.22, 0.8), at=(gx + s * 0.16, gy, gz + 1.2 + 0.78 * k), role="flame" if k % 3 else "flameShade", chamfer=0.06, rot=(0, s * 14, 0))
    m.beam("Sword__flameTip", start=(gx, gy, gz + 6.2), end=(gx + 0.1, gy, gz + 7.1), role="flame", width=0.4, depth=0.22, taper=0.1)
    # Cachées dans le plastron : les plumes de la gerbe
    hx, hy, hz = SER_HIDE
    # Couchées presque à plat (penchées de SER_FEATHER_TILT) : elles tournoient en tombant et se posent à plat
    dx, dz = math.cos(math.radians(SER_FEATHER_TILT)), math.sin(math.radians(SER_FEATHER_TILT))
    for k in range(10):
        m.beam(f"Feather{k + 1}__vane", start=(hx - 1.0 * dx, hy, hz - 1.0 * dz), end=(hx + 0.4 * dx, hy, hz + 0.4 * dz), role="wing", width=0.55, depth=0.14)
        m.beam(f"Feather{k + 1}__tip", start=(hx + 0.4 * dx, hy, hz + 0.4 * dz), end=(hx + 1.0 * dx, hy, hz + 1.0 * dz), role="wingTip", width=0.5, depth=0.13, taper=0.45)
    return m


# Souverain céleste : titan à peau bleu ciel, cheveux de nuage, yeux ambre ; manteau pourpre royal bordé d'or, col de
# nuage ; couronne-auréole d'or à rayons ; quatre immenses ailes blanches au bout ambre ; sceptre-soleil ; trône de nuages
SOVEREIGN = dict(
    skin=fur("#9ED2F5"), skinShade=fur("#74B2E0"), lip=flat("#4F8FC4"), hair=fur("#FFFFFF"), hairShade=fur("#D6CCF0"),
    purple=fur("#4B2A8C"), purpleLight=fur("#6A45B0"), purpleDark=fur("#33196A"), gold=flat("#F2B533"), goldDark=flat("#B98322"),
    cloud=fur("#FFFFFF"), cloudShade=fur("#D6CCF0"), cloudDeep=fur("#B9ADE0"), wing=fur("#FFFFFF"), wingShade=fur("#EEE8F8"),
    wingTip=fur("#FFC46B"), glow=flat("#FF9A1F"),
)
SOV_HIP = (0.0, 0.4, 5.6)  # la hanche, assis
SOV_KNEE = -2.5  # y des genoux, assis (cuisses à l'horizontale)
SOV_THIGH = 2.9  # longueur de la cuisse : debout, la hanche monte d'autant et avance d'autant
SOV_GRIP = (-3.25, -1.95, 6.95)  # la main droite qui tient le sceptre
SOV_HIDE = (0.0, 0.5, 2.7)  # le cœur du siège de nuage : soleil, rayons, plumes d'or
SOV_RAYS = 8
SOV_FEATHER = 1.2  # demi-longueur des plumes d'or
SOV_SUN_R = 1.7  # rayon du disque du soleil
SOV_WINGS = {  # aile : (racine, poignet, pointe), plumes, (longueur au poignet, au bout)
    "Wing": (((1.3, 2.0, 9.8), (4.2, 3.2, 14.2), (7.2, 4.0, 12.8)), 11, (3.2, 4.4)),
    "WingLow": (((1.2, 2.0, 8.3), (3.8, 3.0, 9.2), (5.8, 3.6, 7.4)), 8, (2.0, 2.8)),
}


def big_wing(m, piece, s, pts, n, drop):
    # Grande aile levée et ouverte : un bras de la racine au poignet puis à la pointe, des plumes qui retombent vers
    # l'extérieur, base d'or, corps blanc, bout ambre
    pts = [(s * x, y, z) for x, y, z in pts]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        m.beam(f"{piece}__arm{k}", start=a, end=b, role="wing", width=0.7, depth=0.7, chamfer=0.2)
        m.beam(f"{piece}__edge{k}", start=(a[0], a[1], a[2] + 0.35), end=(b[0], b[1], b[2] + 0.35), role="goldDark", width=0.3, depth=0.4)
    m.box(f"{piece}__base", size=(1.0, 1.0, 1.1), at=pts[0], role="gold", chamfer=0.3)
    seg = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    total = sum(seg)
    d = (s * 0.18, 0.3, -1.0)
    d = tuple(c / math.hypot(*d) for c in d)  # vers où retombent les plumes
    for k in range(n):
        t = total * k / (n - 1)
        i = 0 if t <= seg[0] else 1
        u = t / seg[0] if i == 0 else (t - seg[0]) / seg[1]
        p = lerp(pts[i], pts[i + 1], min(1, u))
        long = drop[0] + (drop[1] - drop[0]) * (k / (n - 1)) if k else drop[0] * 0.8
        end = tuple(p[j] + d[j] * long for j in range(3))
        a, b = lerp(p, end, 0.22), lerp(p, end, 0.76)
        m.beam(f"{piece}__covert{k}", start=p, end=a, role="gold" if k % 2 else "goldDark", width=0.8, depth=0.3, chamfer=0.08)
        m.beam(f"{piece}__feather{k}", start=a, end=b, role="wing" if k % 2 == 0 else "wingShade", width=0.78, depth=0.28, chamfer=0.08)
        m.beam(f"{piece}__tip{k}", start=b, end=end, role="wingTip", width=0.74, depth=0.26, taper=0.45, chamfer=0.06)


def celestial_sovereign():
    # Souverain céleste (Suprême) : le roi. Titan assis sur un trône de nuages (le corps : siège, accoudoirs bordés d'or,
    # dossier bas, repose-pieds). Lui (Torso) : manteau pourpre royal bordé d'or, col de nuage, ceinture d'or, petit soleil
    # d'ambre sur la poitrine ; peau bleu ciel, cheveux de nuage, yeux ambre (Head) ; couronne-auréole d'or à rayons et
    # grand anneau d'or derrière la tête. Bras sur les accoudoirs (ArmL, ArmR), le droit tient le sceptre-soleil (Scepter).
    # Cuisses (ThighL, ThighR) et tibias (ShinL, ShinR) pour qu'il se lève, pieds posés sur le repose-pieds. Quatre
    # immenses ailes levées (WingL, WingR, WingLowL, WingLowR). Cachés dans le siège : le soleil (Sun), ses rayons
    # (SunRay1…8) et huit plumes d'or (GoldFeather1…8)
    m = new("CelestialSovereign", **SOVEREIGN)  # noqa: F821
    # Trône : siège de nuage, bourrelets au sol, coussins, accoudoirs bordés d'or, dossier bas, repose-pieds
    m.box("Body__seat", size=(6.4, 5.4, 4.2), at=(0, 0.7, 2.5), role="cloud", chamfer=1.3)
    for k in range(10):
        a = math.radians(k * 36 + 18)
        m.box(f"Body__puff{k}", size=(1.9, 1.7, 1.4), at=(math.cos(a) * 3.15, 0.7 + math.sin(a) * 2.7, 0.7), role=("cloudShade", "cloud", "cloudDeep")[k % 3], chamfer=0.6, rot=(0, 0, k * 36 + 90))
    for k, (x, y) in enumerate(((-1.6, -0.9), (1.6, -0.9), (-1.5, 1.4), (1.5, 1.4))):
        m.box(f"Body__cushion{k}", size=(2.4, 2.2, 1.2), at=(x, y, 4.5), role="cloud" if k % 2 else "cloudShade", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__arm{side}", size=(1.6, 4.0, 1.8), at=(s * 3.5, 0.5, 5.4), role="cloud", chamfer=0.7)
        m.box(f"Body__armPuff{side}", size=(1.7, 1.4, 1.5), at=(s * 3.55, -1.4, 5.2), role="cloudShade", chamfer=0.6)
        m.beam(f"Body__rail{side}", start=(s * 3.5, -1.7, 6.4), end=(s * 3.5, 2.4, 6.4), role="gold", width=0.5, depth=0.4)
        m.box(f"Body__scroll{side}", size=(0.6, 0.6, 0.6), at=(s * 3.5, -1.85, 6.35), role="goldDark", chamfer=0.18)
    m.box("Body__back", size=(6.2, 1.8, 2.8), at=(0, 3.2, 6.0), role="cloud", chamfer=0.8)
    for k, x in enumerate((-2.3, -0.8, 0.8, 2.3)):
        m.box(f"Body__backPuff{k}", size=(1.7, 1.6, 1.3), at=(x, 3.3, 7.5), role="cloudShade" if k % 2 else "cloud", chamfer=0.55)
    m.beam("Body__backRail", start=(-3.0, 2.25, 7.2), end=(3.0, 2.25, 7.2), role="gold", width=0.35, depth=0.35)
    m.box("Body__footrest", size=(3.6, 2.2, 1.0), at=(0, -2.75, 0.5), role="cloudShade", chamfer=0.4)
    for k, x in enumerate((-1.4, 1.4)):
        m.box(f"Body__footPuff{k}", size=(1.4, 1.4, 0.9), at=(x, -3.2, 0.45), role="cloud", chamfer=0.4)
    # Lui : bassin, ceinture, poitrine, devant brodé d'or, petit soleil, dos du manteau, col de nuage
    m.box("Torso__pelvis", size=(3.6, 2.6, 1.4), at=(0, 0.5, 5.75), role="purple", chamfer=0.4)
    m.box("Torso__sash", size=(3.8, 2.8, 0.45), at=(0, 0.5, 6.6), role="gold", chamfer=0.12)
    m.box("Torso__chest", size=(4.4, 2.8, 3.2), at=(0, 0.5, 8.3), role="purple", chamfer=0.8)
    m.box("Torso__front", size=(2.2, 0.3, 3.0), at=(0, -0.95, 8.15), role="purpleLight", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Torso__trim{side}", start=(s * 1.15, -1.0, 6.75), end=(s * 1.15, -1.0, 9.7), role="gold", width=0.25, depth=0.3)
    m.box("Torso__sun", size=(0.95, 0.2, 0.95), at=(0, -1.15, 8.6), role="gold", chamfer=0.28)
    m.box("TorsoGlowA__sunCore", size=(0.5, 0.2, 0.5), at=(0, -1.25, 8.6), role="glow", chamfer=0.14)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        m.box(f"Torso__ray{k}", size=(0.22, 0.14, 0.22), at=(0.72 * math.cos(a), -1.13, 8.6 + 0.72 * math.sin(a)), role="gold", chamfer=0.04)
    m.box("Torso__mantle", size=(4.8, 0.6, 4.6), at=(0, 1.95, 7.6), role="purpleDark", chamfer=0.2)
    m.box("Torso__mantleHem", size=(4.85, 0.65, 0.3), at=(0, 1.95, 5.4), role="gold")
    m.box("Torso__collar", size=(5.2, 3.2, 0.9), at=(0, 0.5, 10.0), role="hair", chamfer=0.4)
    for k in range(6):
        a = math.radians(k * 60)
        m.box(f"Torso__collarPuff{k}", size=(1.1, 1.1, 0.8), at=(math.cos(a) * 2.3, 0.5 + math.sin(a) * 1.4, 10.25), role="hairShade" if k % 2 else "hair", chamfer=0.35)
    # Tête : cou, visage bleu ciel, yeux ambre, sourcils de nuage, cheveux de nuage, couronne-auréole à rayons, anneau
    m.box("Head__neck", size=(1.3, 1.3, 0.8), at=(0, 0.5, 10.6), role="skinShade", chamfer=0.3)
    m.box("Head__face", size=(2.8, 2.6, 3.0), at=(0, 0.35, 12.3), role="skin", chamfer=0.75)
    m.box("Head__jaw", size=(2.0, 1.2, 0.7), at=(0, -0.45, 11.0), role="skin", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__white{side}", size=(0.75, 0.2, 0.45), at=(s * 0.62, -0.96, 12.45), role="white", chamfer=0.08)
        m.box(f"HeadGlowA__eye{side}", size=(0.38, 0.2, 0.4), at=(s * 0.55, -1.03, 12.45), role="glow", chamfer=0.06)
        m.box(f"Head__brow{side}", size=(0.85, 0.25, 0.22), at=(s * 0.62, -1.0, 12.95), role="hair", chamfer=0.06)
        m.box(f"Head__ear{side}", size=(0.35, 0.8, 0.9), at=(s * 1.45, 0.35, 12.25), role="skinShade", chamfer=0.12)
    m.box("Head__nose", size=(0.45, 0.4, 0.7), at=(0, -1.05, 12.0), role="skinShade", chamfer=0.12)
    m.box("Head__mouth", size=(0.8, 0.2, 0.18), at=(0, -1.0, 11.35), role="lip", chamfer=0.05)
    m.box("Head__hairBack", size=(3.0, 1.6, 3.0), at=(0, 1.35, 12.3), role="hair", chamfer=0.7)
    m.beam("Head__hairFall", start=(0, 1.6, 11.6), end=(0, 1.9, 9.9), role="hairShade", width=2.6, depth=0.9, taper=0.8, chamfer=0.25)
    for k, (x, y) in enumerate(((-0.9, -0.3), (0.2, -0.5), (1.0, 0.2), (-0.6, 0.9), (0.6, 1.1), (-1.2, 0.4))):
        m.box(f"Head__top{k}", size=(1.4, 1.3, 0.9), at=(x, y + 0.35, 13.75), role="hair" if k % 2 else "hairShade", chamfer=0.35, rot=(0, 0, k * 27))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__side{side}", size=(0.8, 1.4, 1.5), at=(s * 1.55, 0.75, 12.9), role="hair", chamfer=0.35)
    m.box("Head__crown", size=(3.0, 2.8, 0.45), at=(0, 0.35, 14.0), role="gold", chamfer=0.15)
    for k in range(7):
        a = math.radians(-60 + 20 * k)
        h = 1.9 - 0.25 * abs(k - 3)
        m.beam(f"Head__spike{k}", start=(1.05 * math.sin(a), -0.4, 14.15), end=(2.4 * math.sin(a), -0.4, 14.15 + h * math.cos(a)), role="gold" if k % 2 == 0 else "goldDark", width=0.34, depth=0.3, taper=0.25)
    ring(m, "Head__halo", (0, 1.95, 13.1), 2.3, (0, 90), "gold", n=14, width=0.34, depth=0.3)
    # Bras : épaules de manteau, manches, poignets d'or, mains sur les accoudoirs
    for side, s in (("L", 1), ("R", -1)):
        A = f"Arm{side}"
        m.box(f"{A}__shoulder", size=(1.9, 3.0, 1.3), at=(s * 2.6, 0.5, 9.6), role="purple", chamfer=0.5)
        m.box(f"{A}__rim", size=(2.0, 3.1, 0.22), at=(s * 2.6, 0.5, 9.0), role="gold", chamfer=0.06)
        m.beam(f"{A}__upper", start=(s * 2.75, 0.5, 9.2), end=(s * 3.1, 0.3, 7.3), role="purple", width=1.2, depth=1.3, chamfer=0.3)
        m.beam(f"{A}__sleeve", start=(s * 3.1, 0.3, 7.15), end=(s * 3.25, -1.45, 7.0), role="purpleLight", width=1.35, depth=1.3, chamfer=0.3)
        m.box(f"{A}__cuff", size=(1.45, 0.35, 1.45), at=(s * 3.25, -1.5, 7.0), role="gold", chamfer=0.1)
        m.box(f"{A}__hand", size=(0.95, 1.0, 0.95), at=(s * 3.25, -1.95, 6.95), role="skin", chamfer=0.3)
    # Le sceptre-soleil
    gx, gy, gz = SOV_GRIP
    m.beam("Scepter__staff", start=(gx, gy, gz - 2.4), end=(gx, gy, gz + 4.0), role="gold", width=0.32, depth=0.32)
    for k, z in enumerate((gz - 2.4, gz + 1.2, gz + 3.8)):
        m.box(f"Scepter__band{k}", size=(0.48, 0.48, 0.3), at=(gx, gy, z), role="goldDark", chamfer=0.08)
    m.box("Scepter__disc", size=(1.25, 0.3, 1.25), at=(gx, gy, gz + 4.65), role="gold", chamfer=0.36)
    m.box("ScepterGlowA__core", size=(0.62, 0.36, 0.62), at=(gx, gy, gz + 4.65), role="glow", chamfer=0.18)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        m.beam(f"Scepter__ray{k}", start=(gx + 0.62 * math.cos(a), gy, gz + 4.65 + 0.62 * math.sin(a)), end=(gx + 1.15 * math.cos(a), gy, gz + 4.65 + 1.15 * math.sin(a)), role="gold", width=0.2, depth=0.2, taper=0.3)
    # Cuisses et tibias : la robe pourpre, ourlet d'or, sandales d'or, pieds sur le repose-pieds
    hx, hy, hz = SOV_HIP
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Thigh{side}__robe", start=(s * 1.15, hy, hz), end=(s * 1.2, SOV_KNEE - 0.1, hz), role="purple", width=1.5, depth=1.5, chamfer=0.35)
        m.beam(f"Shin{side}__robe", start=(s * 1.2, SOV_KNEE, hz + 0.15), end=(s * 1.2, SOV_KNEE - 0.1, 1.75), role="purple", width=1.45, depth=1.5, chamfer=0.3)
        m.box(f"Shin{side}__hem", size=(1.6, 1.65, 0.3), at=(s * 1.2, SOV_KNEE - 0.1, 1.95), role="gold", chamfer=0.06)
        m.box(f"Shin{side}__foot", size=(1.1, 1.7, 0.55), at=(s * 1.2, SOV_KNEE - 0.45, 1.5), role="skin", chamfer=0.2)
        m.box(f"Shin{side}__sole", size=(1.25, 1.85, 0.25), at=(s * 1.2, SOV_KNEE - 0.45, 1.125), role="gold", chamfer=0.06)
    # Quatre immenses ailes levées
    for name, (pts, n, drop) in SOV_WINGS.items():
        for side, s in (("L", 1), ("R", -1)):
            big_wing(m, f"{name}{side}", s, pts, n, drop)
    # Cachés dans le siège : le soleil, ses rayons (déjà penchés à leur place autour du disque), les plumes d'or
    cx, cy, cz = SOV_HIDE
    m.box("SunGlowA__disc", size=(2.9, 0.34, 2.9), at=SOV_HIDE, role="glow", chamfer=0.8)
    for k in range(8):
        a, b = math.radians(22.5 + 45 * k), math.radians(67.5 + 45 * k)
        m.beam(f"Sun__rim{k}", start=(cx + SOV_SUN_R * math.cos(a), cy, cz + SOV_SUN_R * math.sin(a)), end=(cx + SOV_SUN_R * math.cos(b), cy, cz + SOV_SUN_R * math.sin(b)), role="gold", width=0.36, depth=0.36)
    for k in range(SOV_RAYS):
        a = math.radians(360 * k / SOV_RAYS)
        d = (math.cos(a), 0, math.sin(a))
        m.beam(f"SunRay{k + 1}GlowA__beam", start=(cx - d[0] * 1.1, cy, cz - d[2] * 1.1), end=(cx + d[0] * 1.1, cy, cz + d[2] * 1.1), role="glow", width=0.55, depth=0.3, taper=0.3)
        m.box(f"SunRay{k + 1}__core", size=(0.16, 0.16, 0.16), at=SOV_HIDE, role="gold")
    dx, dz = math.cos(math.radians(SER_FEATHER_TILT)), math.sin(math.radians(SER_FEATHER_TILT))  # presque à plat
    for k in range(8):
        m.beam(f"GoldFeather{k + 1}__vane", start=(cx - SOV_FEATHER * dx, cy, cz - SOV_FEATHER * dz), end=(cx + SOV_FEATHER * dx, cy, cz + SOV_FEATHER * dz), role="gold", width=0.8, depth=0.16, taper=0.45)
        m.beam(f"GoldFeather{k + 1}__shaft", start=(cx - 1.4 * dx, cy, cz - 1.4 * dz + 0.08), end=(cx + 0.8 * dx, cy, cz + 0.8 * dz + 0.08), role="goldDark", width=0.14, depth=0.1)
    return m


BUILDERS = {"LittleAngel": little_angel, "CherubKitten": cherub_kitten, "GoldenQilin": golden_qilin, "Lamassu": lamassu,
            "CelestialPaladin": celestial_paladin, "CelestialWheel": celestial_wheel,
            "Seraph": seraph, "CelestialSovereign": celestial_sovereign}

PIVOTS = {
    "LittleAngel": {
        "Body": (0, 0, 1.6), "Head": (0, -0.2, 5.5), "Halo": ANGEL_HALO, "ArmL": (2.0, -0.2, 4.95), "ArmR": (-2.0, -0.2, 4.95),
        "Horn": ANGEL_GRIP, "WingL": (0.95, 2.1, 5.0), "WingR": (-0.95, 2.1, 5.0), "LegFL": (0.85, 0, 1.8), "LegFR": (-0.85, 0, 1.8),
        **{f"Note{k + 1}": ANGEL_HIDE for k in range(3)},
    },
    "CherubKitten": {
        "Body": (0, 0.6, 3.6), "Head": (0, -2.4, 5.6), "Halo": KIT_HALO, "Tail": (0, 3.45, 4.2), "Feather": KIT_HIDE,
        "WingL": (1.55, -0.5, 5.05), "WingR": (-1.55, -0.5, 5.05),
        **{f"Leg{e}{s}": (c * x, y, 3.0) for e, (x, y) in KIT_LEGS.items() for s, c in (("L", 1), ("R", -1))},
    },
    "GoldenQilin": {
        "Body": (0, 0.3, 5.0), "Head": (0, -3.9, 9.3), "Tail": (0, 3.9, 6.6),
        **{f"Leg{e}{s}": (c * x, y, 5.0) for e, (x, y) in QILIN_LEGS.items() for s, c in (("L", 1), ("R", -1))},
        **{f"Flower{k + 1}": QILIN_HIDE for k in range(6)},
    },
    "Lamassu": {
        "Body": (0, 0.4, 5.6), "Head": (0, -4.3, 9.9), "Tail": (0, 4.95, 7.8), "WingL": (2.1, -2.0, 8.6), "WingR": (-2.1, -2.0, 8.6),
        **{f"Leg{e}{s}": (c * x, y, 5.6) for e, (x, y) in LAM_LEGS.items() for s, c in (("L", 1), ("R", -1))},
        **{f"Wall{k + 1}": LAM_HIDE for k in range(8)},
    },
    "CelestialPaladin": {
        "Body": (0, 0.1, 5.0), "Head": (0, 0.05, 10.2), "ArmL": (2.45, 0.1, 9.4), "ArmR": (-2.45, 0.1, 9.4),
        "LegFL": (1.05, 0.0, 5.0), "LegFR": (-1.05, 0.0, 5.0), "WingL": (0.9, 1.8, 9.6), "WingR": (-0.9, 1.8, 9.6),
        "Sword": PAL_GRIP, "Shield": PAL_SHIELD,
        **{f"Ward{k + 1}": PAL_CAPE for k in range(PAL_TALL)}, **{f"Ward{PAL_TALL + k + 1}": PAL_HIDE for k in range(PAL_TILTED)},
    },
    "Seraph": {
        "Body": (0, 0.1, 5.2), "Head": (0, 0.1, 9.6), "ArmL": (2.35, 0.1, 9.1), "ArmR": (-2.35, 0.1, 9.1),
        "LegFL": (1.0, 0.0, 5.2), "LegFR": (-1.0, 0.0, 5.2), "Sword": SER_GRIP,
        **{f"{w}{side}": (s * SER_WINGS[w][0][0], SER_WINGS[w][0][1], SER_WINGS[w][0][2]) for w in SER_WINGS for side, s in (("L", 1), ("R", -1))},
        **{f"Feather{k + 1}": SER_HIDE for k in range(10)},
    },
    "CelestialSovereign": {
        "Body": (0, 0.7, 2.5), "Torso": SOV_HIP, "Head": (0, 0.5, 10.4), "ArmL": (2.55, 0.5, 9.6), "ArmR": (-2.55, 0.5, 9.6),
        "ThighL": (1.15, SOV_HIP[1], SOV_HIP[2]), "ThighR": (-1.15, SOV_HIP[1], SOV_HIP[2]),
        "ShinL": (1.2, SOV_KNEE, SOV_HIP[2]), "ShinR": (-1.2, SOV_KNEE, SOV_HIP[2]), "Scepter": SOV_GRIP,
        **{f"{w}{side}": (s * SOV_WINGS[w][0][0][0], SOV_WINGS[w][0][0][1], SOV_WINGS[w][0][0][2]) for w in SOV_WINGS for side, s in (("L", 1), ("R", -1))},
        "Sun": SOV_HIDE, **{f"SunRay{k + 1}": SOV_HIDE for k in range(SOV_RAYS)}, **{f"GoldFeather{k + 1}": SOV_HIDE for k in range(8)},
    },
    "CelestialWheel": {
        "Body": WHEEL_C, **{f"Ring{r}": WHEEL_C for r in WHEEL_RINGS}, **{f"Lid{r}": WHEEL_C for r in WHEEL_RINGS},
        **{f"Ray{k + 1}": WHEEL_C for k in range(6)},
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "LittleAngel": {"Halo": "Head", "Horn": "ArmR"},
    "CherubKitten": {"Halo": "Head"},
    "GoldenQilin": {},
    "Lamassu": {},
    "CelestialPaladin": {"Sword": "ArmR", "Shield": "ArmL"},
    "Seraph": {"Sword": "ArmR"},
    "CelestialSovereign": {
        "Head": "Torso", "ArmL": "Torso", "ArmR": "Torso", "ThighL": "Torso", "ThighR": "Torso", "ShinL": "ThighL", "ShinR": "ThighR",
        "WingL": "Torso", "WingR": "Torso", "WingLowL": "Torso", "WingLowR": "Torso", "Scepter": "ArmR",
    },
    "CelestialWheel": {"RingC": "RingB", "LidA": "RingA", "LidB": "RingB", "LidC": "RingC"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {  # en Neon, le bleu ciel virait au cyan (trop près du turquoise du Lamassu), le violet au magenta
    "CelestialPaladin": "#2A55FF",
    "CelestialWheel": "#5530FF",
    "Seraph": "#FF3A3A",  # le corail virait à l'orange en Neon
    "CelestialSovereign": "#FF6A00",  # l'ambre virait au jaune de l'Angelot en Neon
}
