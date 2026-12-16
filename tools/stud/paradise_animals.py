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


BUILDERS = {"LittleAngel": little_angel, "CherubKitten": cherub_kitten}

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
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "LittleAngel": {"Halo": "Head", "Horn": "ArmR"},
    "CherubKitten": {"Halo": "Head"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
