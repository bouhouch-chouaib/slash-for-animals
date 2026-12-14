import math

# Créatures des Ruines antiques (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le
# lancer (remplacer meadow_animals.py par ruins_animals.py). Chacune va dans ReplicatedStorage/Assets/Animals/<Id> ;
# son œuf en briques est dans ruins_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# À partir de cette zone, ce sont des créatures de légende (archétypes libres, doc 03 §4 bis). Le décor est en
# pierre dorée, lierre, jade et or.

MANDRAKE = dict(
    skin=fur("#EBC2A8"), skinDark=fur("#D49E86"), blush=flat("#FF8FA3"), mouth=flat("#6B2335"), tongue=flat("#FF7A8A"),
    leaf=fur("#5FCB4A"), leafLight=fur("#8FE06A"), leafDark=fur("#3E9A3A"), rune=flat("#FFC93A"), jade=flat("#5CF2C8"),
)

GOLEM = dict(
    stone=fur("#C9B48C"), stoneDark=fur("#A8946E"), stoneLight=fur("#E0CFA8"), crack=flat("#7C6A4C"), socket=flat("#4A3E2A"),
    moss=fur("#5FAE3E"), mossLight=fur("#7FCB52"), ivy=fur("#3FA34D"), flower=flat("#FFFFFF"), heart=flat("#FFD23F"),
    jade=flat("#3FF0C0"),
)

BASILISK = dict(
    scale=fur("#2FB36A"), scaleDark=fur("#1F8A50"), belly=fur("#F2E6A0"), gold=flat("#FFC93A"),
    tongue=flat("#FF4F6A"), stone=fur("#9A9A94"), stoneDark=fur("#74746E"), crack=flat("#4E4E4A"), jade=flat("#3FF0C0"),
)

GRIFFIN = dict(
    feather=fur("#F6F1E4"), featherShade=fur("#D9D2C2"), tawny=fur("#D9A55B"), tawnyLight=fur("#EBC88A"),
    tawnyDark=fur("#8A5A2B"), beak=flat("#FFC23A"), beakDark=flat("#E0962A"), gold=fur("#F2B632"),
    goldDark=fur("#C98A1E"), amber=flat("#FF9F1C"), jade=flat("#3FF0C0"), sun=flat("#FFE680"),
)

CHIMERA = dict(
    fur=fur("#D9783A"), furLight=fur("#F0B27A"), mane=fur("#C9361E"), maneDark=fur("#8E2414"), nose=flat("#3A2218"),
    mouth=flat("#4A1414"), amber=flat("#FFB21C"), goat=fur("#B9B9B4"), goatDark=fur("#7E7E7A"), horn=fur("#2A2420"),
    snake=fur("#3FA34D"), snakeLight=fur("#9BD86A"), snakeEye=flat("#FFE14D"), tongue=flat("#FF4F6A"),
    flame=flat("#FFA22E"),
)

JADE_LION = dict(
    jade=fur("#3FB58A"), jadeLight=fur("#8FE3BC"), jadeDark=fur("#23805E"), gold=fur("#F2C14E"), goldDark=fur("#C9952A"),
    mouth=flat("#1F4A3A"), glow=flat("#6CFFD0"),
)

DEVOURER = dict(
    croc=fur("#6F8F3A"), crocDark=fur("#4E6A28"), crocBelly=fur("#C9C98A"), lion=fur("#C99A52"), mane=fur("#D9A23A"),
    maneDark=fur("#A8741E"), hippo=fur("#8A7F96"), hippoLight=fur("#B3A8BD"), hippoDark=fur("#625870"),
    mouth=flat("#5A1A1A"), gold=fur("#FFC93A"), eye=flat("#FF6A2A"), ember=flat("#FFD24A"), stone=flat("#3FF0C0"),
)

FEATHERED = dict(
    jade=fur("#2FB37A"), jadeDark=fur("#1E8058"), turquoise=fur("#3FD6D0"), gold=fur("#FFC93A"), goldDark=fur("#D99A1E"),
    belly=fur("#FFE08A"), mouth=flat("#1F4A3A"), sun=flat("#FFE680"), glowJade=flat("#6CFFE0"),
)


def mandrake():
    # Mandragore (Légendaire) : petite racine vivante dodue comme un navet beige rosé, joues roses, debout sur deux
    # racines-jambes, deux bras-radicelles levés en panique ; elle crie, bouche grande ouverte et yeux plissés en
    # « > < ». Grosse touffe de feuilles sur la tête (Head). Élément fantastique : une fleur de jade lumineuse au
    # milieu des feuilles (HeadGlowA) et des runes dorées lumineuses gravées sur sa racine (BodyGlowA)
    m = new("Mandrake", **MANDRAKE)
    # Racine : gros bulbe arrondi, petit bout qui s'affine vers les jambes, épaules arrondies sous les feuilles
    m.box("Body__main", size=(6.6, 5.6, 6.2), at=(0, 0, 5.1), role="skin", chamfer=1.7)
    m.box("Body__bottom", size=(3.4, 3.0, 0.7), at=(0, 0, 1.85), role="skin", chamfer=0.3, taper=0.6, rot=(180, 0, 0))
    m.box("Body__top", size=(3.8, 3.4, 0.9), at=(0, 0, 8.3), role="skin", chamfer=0.35, taper=0.6)
    # Rides de racine sur les flancs et le dos (jamais sur le visage)
    for k, z in enumerate((3.85, 6.4)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__ring{side}{k}", size=(0.16, 2.0, 0.2), at=(s * 3.32, 0.1, z), role="skinDark")
    m.box("Body__ringBack", size=(3.0, 0.16, 0.2), at=(0, 2.82, 3.85), role="skinDark")
    # Petite radicelle derrière, en guise de queue
    m.beam("Body__rootlet", start=(0, 1.2, 2.2), end=(0.5, 2.5, 0.5), role="skinDark", width=0.45, depth=0.45, taper=0.4)
    # Visage qui crie : yeux plissés en « > < », grande bouche ronde ouverte, langue, joues roses
    fy = -2.82
    for side, s in (("L", 1), ("R", -1)):
        out, inner = s * 1.55, s * 0.7
        m.beam(f"Body__eyeTop{side}", start=(out, fy, 6.35), end=(inner, fy, 6.0), role="ink", width=0.24, depth=0.2)
        m.beam(f"Body__eyeLow{side}", start=(inner, fy, 6.0), end=(out, fy, 5.65), role="ink", width=0.24, depth=0.2)
        m.box(f"Body__blush{side}", size=(0.6, 0.14, 0.4), at=(s * 1.25, fy - 0.02, 5.05), role="blush", chamfer=0.1)
    m.box("Body__mouth", size=(1.5, 0.3, 1.8), at=(0, fy, 4.55), role="mouth", chamfer=0.5)
    m.box("Body__tongue", size=(0.95, 0.12, 0.55), at=(0, fy - 0.18, 3.98), role="tongue", chamfer=0.12)
    # Runes dorées lumineuses gravées : une sur chaque flanc, une spirale carrée dans le dos
    for side, s in (("L", 1), ("R", -1)):
        x = s * 3.34
        m.box(f"BodyGlowA__rune{side}Bar", size=(0.12, 0.22, 1.5), at=(x, -0.6, 5.0), role="rune")
        m.beam(f"BodyGlowA__rune{side}Up", start=(x, -0.6, 5.5), end=(x, 0.4, 6.0), role="rune", width=0.12, depth=0.2)
        m.beam(f"BodyGlowA__rune{side}Low", start=(x, -0.6, 4.6), end=(x, 0.4, 4.1), role="rune", width=0.12, depth=0.2)
        m.box(f"BodyGlowA__rune{side}Dot", size=(0.12, 0.3, 0.3), at=(x, 0.85, 5.05), role="rune")
    by = 2.84
    for k, (cx, cz, w, h) in enumerate(((0, 6.1, 2.0, 0.2), (0.9, 5.25, 0.2, 1.5), (-0.05, 4.4, 1.9, 0.2), (-0.9, 4.95, 0.2, 1.0), (-0.15, 5.4, 1.3, 0.2))):
        m.box(f"BodyGlowA__runeBack{k}", size=(w, 0.12, h), at=(cx, by, cz), role="rune")
    # Racines-jambes courtes, pieds dont le bout se recourbe
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.beam(f"{leg}__main", start=(s * 1.1, 0.1, 2.4), end=(s * 1.45, -0.15, 0.55), role="skin", width=1.2, depth=1.2, taper=0.75, chamfer=0.25)
        m.box(f"{leg}__foot", size=(1.25, 1.9, 0.6), at=(s * 1.5, -0.45, 0.3), role="skinDark", chamfer=0.25)
        m.box(f"{leg}__toe", size=(0.7, 0.6, 0.5), at=(s * 1.5, -1.45, 0.55), role="skinDark", chamfer=0.15, rot=(-30, 0, 0))
    # Bras-radicelles levés en panique, trois doigts écartés
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        sh, hand = (s * 3.05, -0.3, 5.5), (s * 4.3, -0.75, 7.2)
        m.beam(f"{arm}__main", start=sh, end=hand, role="skin", width=0.8, depth=0.8, taper=0.65, chamfer=0.15)
        for k, (dx, dz) in enumerate(((0.55, 0.15), (0.25, 0.7), (-0.25, 0.75))):
            m.beam(f"{arm}__finger{k}", start=hand, end=(hand[0] + s * dx, hand[1] - 0.15, hand[2] + dz), role="skinDark", width=0.3, depth=0.3, taper=0.5)
    # Touffe de feuilles (Head) : larges feuilles plates qui montent puis retombent tout autour, deux droites au milieu,
    # nervure plus foncée. Chaque feuille : (angle autour, inclinaison du bas et du bout depuis la verticale, longueurs)
    base = (0, 0.1, 8.7)

    def blade(name, start, azimuth, lean, length, width, role, taper):
        a, t = math.radians(azimuth), math.radians(lean)
        d = (math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t))
        at = tuple(start[i] + d[i] * length / 2 for i in range(3))
        m.box(name, size=(width, 0.4, length), at=at, role=role, chamfer=0.12, taper=taper, rot=(lean, 0, azimuth + 90))
        return tuple(start[i] + d[i] * (length - 0.3) for i in range(3))

    leaves = [(a, 38, 100, 3.3, 2.8, "leaf" if k % 2 else "leafLight") for k, a in enumerate((0, 55, 110, 160, 205, 335))]
    leaves += [(270, 30, 92, 2.8, 2.0, "leafLight"), (80, 14, 34, 3.4, 2.0, "leaf"), (200, 12, 30, 3.2, 1.9, "leafLight"), (320, 16, 36, 3.0, 1.8, "leaf")]
    for k, (az, lean, droop, l1, l2, role) in enumerate(leaves):
        bend = blade(f"Head__leaf{k}", base, az, lean, l1, 2.3, role, 0.95)
        blade(f"Head__leafTip{k}", bend, az, droop, l2, 2.2, role, 0.3)
        blade(f"Head__rib{k}", (base[0], base[1], base[2] + 0.05), az, lean - 4, l1 - 0.3, 0.25, "leafDark", 1.0)
    m.prism("Head__crown", radius=1.0, height=0.8, at=(0, 0.1, 8.8), role="leafDark", sides=8, turn=22.5)
    # Fleur de jade lumineuse sur une tige au milieu : coupe en tulipe ouverte vers le haut, cinq pétales
    m.beam("Head__stem", start=(0, 0.1, 8.9), end=(0.2, 0.35, 14.1), role="leafDark", width=0.32, depth=0.32)
    m.box("HeadGlowA__cup", size=(1.8, 1.8, 1.4), at=(0.2, 0.35, 14.6), role="jade", chamfer=0.4, taper=0.55, rot=(180, 0, 0))
    for k in range(5):
        t = math.radians(90 + 72 * k)
        m.beam(f"HeadGlowA__petal{k}", start=(0.2 + 0.55 * math.cos(t), 0.35 + 0.55 * math.sin(t), 15.0), end=(0.2 + 1.15 * math.cos(t), 0.35 + 1.15 * math.sin(t), 15.8), role="jade", width=0.6, depth=0.25, taper=0.45)
    return m


def moss_golem():
    # Golem de mousse (Mythique) : petite statue vivante de pierre dorée, trapue, torse en gros bloc, bras énormes aux
    # poings qui traînent presque par terre, petites jambes courtes, petite tête cubique posée entre les épaules.
    # Pas de bouche : deux yeux ronds de jade lumineux sous un front en surplomb, l'air doux et un peu perdu. Coussins
    # de mousse sur la tête et les épaules, petites fleurs blanches, brin de lierre qui pend d'un bras ; fissures
    # dans la pierre. Élément fantastique : grosse rune de jade lumineuse sur le ventre (BodyGlowA), fines lignes de
    # jade dans les jointures des bras (Arm..GlowA) et yeux de jade (HeadGlowA)
    m = new("MossGolem", **GOLEM)
    # Torse, épaules larges, bassin
    m.box("Body__torso", size=(7.0, 5.0, 5.4), at=(0, 0.2, 5.0), role="stone", chamfer=1.0)
    m.box("Body__shoulders", size=(8.8, 5.0, 1.9), at=(0, 0.2, 7.5), role="stoneLight", chamfer=0.7)
    m.box("Body__pelvis", size=(5.0, 4.2, 1.3), at=(0, 0.2, 2.4), role="stoneDark", chamfer=0.4)
    # Fissures et pierres taillées sur les flancs et le dos
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__crack{side}", start=(s * 3.52, -0.8, 6.2), end=(s * 3.52, 0.6, 4.4), role="crack", width=0.14, depth=0.2)
        m.beam(f"Body__crack{side}2", start=(s * 3.52, 0.6, 4.4), end=(s * 3.52, 0.2, 3.4), role="crack", width=0.14, depth=0.2)
    m.box("Body__seamBack", size=(5.0, 0.16, 0.18), at=(0, 2.72, 5.0), role="stoneDark")
    m.box("Body__seamBack2", size=(0.18, 0.16, 2.4), at=(0.6, 2.72, 6.2), role="stoneDark")
    m.box("Body__seamBack3", size=(0.18, 0.16, 2.2), at=(-1.4, 2.72, 3.9), role="stoneDark")
    # Grosse rune de jade lumineuse sur le ventre : losange, cœur, rayons
    fy = -2.32
    for k, (a, b) in enumerate((((0, 6.6), (1.6, 5.0)), ((1.6, 5.0), (0, 3.4)), ((0, 3.4), (-1.6, 5.0)), ((-1.6, 5.0), (0, 6.6)))):
        m.beam(f"BodyGlowA__diamond{k}", start=(a[0], fy, a[1]), end=(b[0], fy, b[1]), role="jade", width=0.3, depth=0.2)
    m.box("BodyGlowA__heart", size=(0.8, 0.2, 0.8), at=(0, fy, 5.0), role="jade", rot=(0, 45, 0))
    for k, (x0, x1) in enumerate(((1.95, 2.6), (-1.95, -2.6))):
        m.box(f"BodyGlowA__ray{k}", size=(abs(x1 - x0), 0.2, 0.26), at=((x0 + x1) / 2, fy, 5.0), role="jade")
    m.box("BodyGlowA__rayUp", size=(0.26, 0.2, 0.55), at=(0, fy, 7.0), role="jade")
    m.box("BodyGlowA__rayLow", size=(0.26, 0.2, 0.5), at=(0, fy, 3.0), role="jade")
    # Mousse sur les épaules et dans le dos
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__mossShoulder{side}", size=(2.8, 3.6, 0.5), at=(s * 3.0, 0.4, 8.6), role="moss", chamfer=0.2)
        m.box(f"Body__mossTuft{side}", size=(1.4, 1.6, 0.4), at=(s * 3.4, 0.9, 9.0), role="mossLight", chamfer=0.15)
    m.box("Body__mossBack", size=(3.0, 0.4, 2.0), at=(-0.8, 2.8, 6.8), role="moss", chamfer=0.15)
    for k, (x, y) in enumerate(((3.6, -0.6), (-2.6, 1.4))):
        m.box(f"Body__flower{k}", size=(0.7, 0.7, 0.22), at=(x, y, 8.95), role="flower", chamfer=0.08, rot=(0, 0, 45))
        m.box(f"Body__flowerHeart{k}", size=(0.3, 0.3, 0.12), at=(x, y, 9.1), role="heart")
    # Petite tête cubique entre les épaules, front en surplomb, deux yeux de jade dans leurs orbites
    m.box("Head__main", size=(3.2, 3.0, 2.6), at=(0, -0.6, 9.4), role="stone", chamfer=0.6)
    m.box("Head__brow", size=(3.4, 1.0, 0.7), at=(0, -1.75, 10.15), role="stoneLight", chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__socket{side}", size=(1.05, 0.14, 1.0), at=(s * 0.75, -2.12, 9.25), role="socket", chamfer=0.15)
        m.box(f"HeadGlowA__eye{side}", size=(0.8, 0.16, 0.8), at=(s * 0.75, -2.2, 9.25), role="jade", chamfer=0.26)
    m.box("Head__crack", size=(0.14, 0.16, 0.9), at=(1.2, -2.12, 8.55), role="crack")
    # Coussin de mousse sur la tête, une fleur blanche et un brin
    m.box("Head__moss", size=(3.0, 2.8, 0.5), at=(0, -0.5, 10.85), role="moss", chamfer=0.2)
    m.box("Head__mossTop", size=(1.8, 1.6, 0.4), at=(-0.3, -0.3, 11.25), role="mossLight", chamfer=0.15)
    m.box("Head__flower", size=(0.9, 0.9, 0.25), at=(0.8, -1.0, 11.2), role="flower", chamfer=0.1, rot=(0, 0, 45))
    m.box("Head__flowerHeart", size=(0.38, 0.38, 0.14), at=(0.8, -1.0, 11.38), role="heart")
    m.beam("Head__sprout", start=(-0.6, -0.2, 11.4), end=(-0.9, -0.4, 12.4), role="ivy", width=0.22, depth=0.22)
    m.box("Head__sproutLeaf", size=(0.7, 0.2, 0.45), at=(-1.15, -0.45, 12.4), role="mossLight", chamfer=0.08, rot=(0, -25, 0))
    # Bras énormes : épaule, gros bras qui descend, jointure de jade, poing massif près du sol
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}"
        m.box(f"{arm}__shoulder", size=(2.4, 2.8, 2.2), at=(s * 4.6, 0.2, 7.3), role="stoneLight", chamfer=0.6)
        m.beam(f"{arm}__upper", start=(s * 4.7, 0.1, 7.0), end=(s * 5.0, -0.3, 4.45), role="stone", width=2.1, depth=2.1, taper=0.9, chamfer=0.4)
        m.box(f"{arm}GlowA__joint", size=(1.9, 1.9, 0.4), at=(s * 5.0, -0.35, 4.45), role="jade")
        m.box(f"{arm}__fist", size=(2.9, 2.9, 3.0), at=(s * 5.05, -0.45, 2.8), role="stone", chamfer=0.75)
        for k, z in enumerate((2.0, 2.8, 3.6)):
            m.box(f"{arm}__knuckle{k}", size=(1.4, 0.14, 0.16), at=(s * 5.05, -1.92, z), role="stoneDark")
    # Brin de lierre qui pend de l'épaule gauche le long du bras, quatre feuilles
    m.beam("ArmL__ivy", start=(5.0, -1.27, 7.6), end=(5.3, -1.27, 4.9), role="ivy", width=0.2, depth=0.2)
    for k, z in enumerate((7.0, 6.3, 5.6, 5.0)):
        x = 5.0 + 0.3 * (7.6 - z) / 2.7
        m.box(f"ArmL__ivyLeaf{k}", size=(0.7, 0.2, 0.55), at=(x + (0.3 if k % 2 else -0.3), -1.3, z), role="ivy" if k % 2 else "mossLight", chamfer=0.08, rot=(0, 30 if k % 2 else -30, 0))
    # Petites jambes courtes et larges, pieds en dalle
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__main", size=(2.0, 2.2, 1.9), at=(s * 1.5, 0.2, 1.4), role="stoneDark", chamfer=0.45)
        m.box(f"{leg}__foot", size=(2.4, 2.9, 0.7), at=(s * 1.55, -0.1, 0.35), role="stone", chamfer=0.25)
    return m


def ring(m, name, radius, z, thick, high, role, start=0, sweep=360, n=18):
    # Anneau de serpent posé au sol : n segments qui se recouvrent largement (bords arrondis cachés dans le voisin),
    # de l'angle start (0 = devant, -y) sur sweep degrés
    pts = []
    for k in range(n + 1):
        a = math.radians(start + sweep * k / n)
        pts.append((math.sin(a) * radius, -math.cos(a) * radius))
    for k in range(n):
        (x0, y0), (x1, y1) = pts[k], pts[k + 1]
        dx, dy = x1 - x0, y1 - y0
        ext = 0.55 / max(math.hypot(dx, dy), 1e-6)
        m.beam(f"{name}{k}", start=(x0 - dx * ext, y0 - dy * ext, z), end=(x1 + dx * ext, y1 + dy * ext, z), role=role, width=thick, depth=high, chamfer=min(thick, high) * 0.36)
    return pts


def basilisk():
    # Basilic (Mythique) : petit serpent-roi dodu, enroulé en deux anneaux au sol, le haut du corps dressé en S et la
    # grosse tête bien droite, fière. Écailles vert émeraude, ventre jaune pâle, losanges et crête d'écailles dorées
    # dressées en couronne sur le crâne. Ce qu'il fixe se change en pierre : le bout de sa queue est déjà en pierre
    # fissurée (TailTip), et un petit oiseau de pierre est perché sur ses anneaux. Élément fantastique : deux grands
    # yeux de jade lumineux à pupille fendue (HeadGlowA)
    m = new("Basilisk", **BASILISK)
    # Deux anneaux : le gros au sol, le petit posé dessus ; des losanges dorés sur le dessus du gros
    ring(m, "Body__coilLow", 3.0, 1.1, 2.3, 2.2, "scale", start=35, sweep=325)
    ring(m, "Body__coilHigh", 1.75, 3.0, 2.0, 1.85, "scaleDark", start=-15, sweep=315, n=14)
    for k in range(6):
        a = math.radians(80 + k * 42)
        m.box(f"Body__diamond{k}", size=(0.65, 0.65, 0.2), at=(math.sin(a) * 3.0, -math.cos(a) * 3.0, 2.2), role="gold", rot=(0, 0, 45 + math.degrees(a)))
    # Petit oiseau de pierre perché sur le gros anneau, devant à droite (pour qui le regarde : à gauche), tourné vers
    # le Basilic ; il est fissuré
    bx, by, bz, turn = 2.55, -1.95, 2.18, 40
    def bird(name, size, at, role, chamfer=0.0, rot=(0, 0, 0)):
        c, s2 = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        x, y, z = at
        m.box(f"Body__bird{name}", size=size, at=(bx + x * c - y * s2, by + x * s2 + y * c, bz + z), role=role, chamfer=chamfer, rot=(rot[0], rot[1], rot[2] + turn))
    bird("Body", (1.3, 1.8, 1.25), (0, 0, 0.62), "stone", 0.45)
    bird("Head", (1.05, 1.0, 0.95), (0, -0.75, 1.5), "stone", 0.32)
    bird("Beak", (0.3, 0.55, 0.26), (0, -1.45, 1.42), "stoneDark", 0.06)
    bird("Tail", (0.75, 0.9, 0.22), (0, 1.15, 1.05), "stoneDark", 0.08, (-30, 0, 0))
    for side in (1, -1):
        bird(f"Wing{side}", (0.2, 1.2, 0.75), (side * 0.66, 0.05, 0.7), "stoneDark", 0.08)
        bird(f"Eye{side}", (0.16, 0.18, 0.18), (side * 0.3, -1.26, 1.62), "crack")
    bird("Crack", (0.1, 0.12, 0.7), (0.25, -0.91, 0.55), "crack", 0, (0, 20, 0))
    bird("Crack2", (0.1, 0.12, 0.45), (0.38, -0.82, 1.2), "crack", 0, (0, -25, 0))
    # Haut du corps dressé en S (Head) : il sort du devant du petit anneau, ventre jaune pâle en bande continue
    spine = [(0, -1.75, 3.1), (0, -2.35, 4.8), (0, -2.25, 6.5), (0, -1.75, 7.9)]
    widths = [2.4, 2.3, 2.2, 2.15]
    for k in range(3):
        (x0, y0, z0), (x1, y1, z1) = spine[k], spine[k + 1]
        dy, dz = y1 - y0, z1 - z0
        e = 0.35 / math.hypot(dy, dz)
        m.beam(f"Head__neck{k}", start=(0, y0 - dy * e, z0 - dz * e), end=(0, y1 + dy * e, z1 + dz * e), role="scale", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=0.7)
        m.beam(f"Head__belly{k}", start=(0, y0 - widths[k] / 2 + 0.12, z0 - dz * e), end=(0, y1 - widths[k + 1] / 2 + 0.12, z1 + dz * e), role="belly", width=widths[k] * 0.62, depth=0.3, chamfer=0.1)
    m.box("Head__backDiamond0", size=(0.6, 0.2, 0.6), at=(0, -2.35 + 1.2, 4.9), role="gold", rot=(0, 45, 0))
    m.box("Head__backDiamond1", size=(0.6, 0.2, 0.6), at=(0, -2.25 + 1.14, 6.5), role="gold", rot=(0, 45, 0))
    # Grosse tête : crâne arrondi, museau court, grands yeux ronds de jade lumineux à pupille fendue, narines,
    # langue fourchue
    m.box("Head__skull", size=(3.5, 3.2, 2.7), at=(0, -1.8, 9.25), role="scale", chamfer=0.95)
    m.box("Head__snout", size=(2.5, 1.5, 1.35), at=(0, -3.6, 8.75), role="scale", chamfer=0.5)
    m.box("Head__chin", size=(1.9, 1.4, 0.4), at=(0, -3.45, 8.1), role="belly", chamfer=0.15)
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"HeadGlowA__eye{side}", size=(1.15, 0.24, 1.15), at=(sx * 0.92, -3.39, 9.85), role="jade", chamfer=0.4)
        m.box(f"Head__pupil{side}", size=(0.24, 0.12, 0.8), at=(sx * 0.92, -3.52, 9.85), role="ink")
        m.box(f"Head__shine{side}", size=(0.26, 0.1, 0.26), at=(sx * 0.92 + 0.28, -3.54, 10.15), role="white")
        m.box(f"Head__nostril{side}", size=(0.24, 0.2, 0.16), at=(sx * 0.48, -4.1, 9.42), role="scaleDark")
    m.box("Head__tongue", size=(0.32, 1.0, 0.12), at=(0, -4.75, 8.4), role="tongue")
    for side in (1, -1):
        m.box(f"Head__fork{side}", size=(0.22, 0.55, 0.12), at=(side * 0.2, -5.3, 8.4), role="tongue", rot=(0, 0, side * 25))
    # Crête d'écailles dorées dressées en couronne : cinq pointes en arc sur un bandeau, la plus haute au milieu
    m.box("Head__crownBand", size=(2.7, 1.5, 0.32), at=(0, -1.6, 10.58), role="gold", chamfer=0.12)
    for k, (x, y, tall, lean) in enumerate(((0, -1.75, 1.9, 0), (0.85, -1.6, 1.45, -14), (-0.85, -1.6, 1.45, 14), (1.3, -1.2, 1.05, -24), (-1.3, -1.2, 1.05, 24))):
        m.prism(f"Head__crown{k}", radius=0.42, height=tall, at=(x, y, 10.6 + tall / 2), role="gold", sides=4, turn=45, taper=0.15, rot=(0, lean, 0))
    # Queue : sort de l'arrière du gros anneau et s'étire au sol en s'affinant ; le bout est en pierre fissurée
    m.beam("Tail__main", start=(2.3, 2.0, 0.95), end=(4.4, 3.7, 0.75), role="scale", width=1.7, depth=1.6, taper=0.72, chamfer=0.45)
    m.box("Tail__diamond", size=(0.5, 0.5, 0.18), at=(3.4, 2.9, 1.55), role="gold", rot=(0, 0, 80))
    m.beam("TailTip__stone", start=(4.25, 3.58, 0.73), end=(6.2, 4.95, 0.5), role="stone", width=1.25, depth=1.15, taper=0.3, chamfer=0.3)
    m.beam("TailTip__crack", start=(4.8, 3.65, 1.25), end=(5.35, 4.25, 1.05), role="crack", width=0.1, depth=0.14)
    m.beam("TailTip__crack2", start=(5.35, 4.25, 1.05), end=(5.55, 4.15, 0.8), role="crack", width=0.1, depth=0.14)
    m.box("TailTip__line", size=(0.14, 1.32, 1.27), at=(4.35, 3.65, 0.73), role="stoneDark", rot=(0, 0, 55))
    return m


def griffin():
    # Griffon (Exotique) : grand et noble, massif, poitrail bombé et tête haute au regard fier. Avant d'aigle : tête et
    # poitrail de plumes blanc crème en écailles, bec jaune crochu, yeux ambre sous un sourcil sévère, touffes de plumes
    # dressées comme des oreilles de chat, pattes avant à serres jaunes aux griffes noires. Arrière de lion fauve,
    # pattes de lion, queue à pompon brun. Grandes ailes aux plumes dorées repliées le long des flancs. Élément
    # fantastique : le bout des grandes plumes brille d'une lumière de soleil (Wing..GlowA) et un joyau de jade, porté
    # par un diadème d'or, orne son front (HeadGlowA)
    m = new("Griffin", **GRIFFIN)
    # Corps : torse large, poitrail blanc bombé couvert de plumes en écailles, arrière-train de lion, ventre clair
    m.box("Body__torso", size=(5.6, 7.2, 4.6), at=(0, 0.9, 5.7), role="tawny", chamfer=1.5)
    m.box("Body__haunch", size=(6.0, 3.6, 5.0), at=(0, 3.6, 5.4), role="tawny", chamfer=1.6)
    m.box("Body__belly", size=(3.8, 5.4, 0.5), at=(0, 1.2, 3.42), role="tawnyLight", chamfer=0.2)
    m.box("Body__chest", size=(5.4, 3.4, 5.6), at=(0, -2.4, 6.5), role="feather", chamfer=1.75)
    fy = -4.12
    for row, (z, xs) in enumerate(((7.6, (-0.75, 0.75)), (6.8, (-1.5, 0, 1.5)), (6.0, (-0.75, 0.75)), (5.2, (0,)))):
        for n, x in enumerate(xs):
            m.box(f"Body__scale{row}{n}", size=(0.85, 0.3, 0.85), at=(x, fy, z), role="featherShade", rot=(0, 45, 0))
    # Collerette de plumes blanches sur la nuque, par-dessus le dos
    for k, (x, y) in enumerate(((0, -0.6), (1.2, -0.9), (-1.2, -0.9))):
        m.box(f"Body__ruff{k}", size=(1.6, 1.8, 0.6), at=(x, y, 7.95), role="feather", chamfer=0.25, rot=(-12, 0, 0))
    # Cou et tête (Head) : cou blanc épais, crâne, bec jaune bien crochu, yeux ambre sous un sourcil sévère
    m.beam("Head__neck", start=(0, -2.5, 7.4), end=(0, -3.6, 10.0), role="feather", width=3.1, depth=3.0, taper=0.9, chamfer=1.0)
    m.box("Head__skull", size=(3.3, 3.5, 3.3), at=(0, -4.3, 11.1), role="feather", chamfer=1.0)
    m.box("Head__cheek", size=(2.9, 1.8, 1.1), at=(0, -4.2, 9.85), role="featherShade", chamfer=0.4)
    m.box("Head__beakBase", size=(1.8, 1.5, 1.5), at=(0, -6.45, 10.75), role="beak", chamfer=0.4)
    m.box("Head__beakHook", size=(1.4, 1.1, 1.3), at=(0, -7.35, 10.45), role="beak", chamfer=0.35, rot=(-28, 0, 0))
    m.box("Head__beakTip", size=(0.8, 0.7, 0.95), at=(0, -7.75, 9.8), role="beakDark", chamfer=0.2, rot=(-15, 0, 0))
    m.box("Head__lowerBeak", size=(1.3, 1.4, 0.5), at=(0, -6.6, 9.95), role="beakDark", chamfer=0.15)
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.2, 0.3, 0.16), at=(sx * 0.45, -6.95, 11.5), role="beakDark")
        m.box(f"Head__eye{side}", size=(0.18, 1.0, 0.9), at=(sx * 1.67, -5.3, 11.25), role="amber", chamfer=0.12)
        m.box(f"Head__pupil{side}", size=(0.14, 0.48, 0.52), at=(sx * 1.75, -5.42, 11.22), role="ink")
        m.box(f"Head__shine{side}", size=(0.12, 0.2, 0.2), at=(sx * 1.81, -5.6, 11.48), role="white")
        m.box(f"Head__brow{side}", size=(0.55, 1.7, 0.42), at=(sx * 1.45, -5.4, 11.88), role="featherShade", chamfer=0.1, rot=(0, sx * -14, 0))
        # Touffes de plumes dressées comme des oreilles de chat
        m.prism(f"Head__tuft{side}", radius=0.6, height=2.0, at=(sx * 1.1, -3.6, 13.3), role="feather", sides=4, turn=45, taper=0.15, rot=(-20, sx * 18, 0))
        m.prism(f"Head__tuftIn{side}", radius=0.32, height=1.3, at=(sx * 1.05, -3.85, 13.05), role="featherShade", sides=4, turn=45, taper=0.2, rot=(-20, sx * 18, 0))
    # Diadème d'or sur le front, qui porte le joyau de jade
    m.box("Head__diadem", size=(3.0, 0.9, 0.5), at=(0, -5.6, 12.35), role="gold", chamfer=0.12)
    m.box("Head__setting", size=(1.05, 0.3, 1.05), at=(0, -6.08, 12.45), role="gold", rot=(0, 45, 0))
    m.box("HeadGlowA__gem", size=(0.62, 0.3, 0.62), at=(0, -6.2, 12.45), role="jade", rot=(0, 45, 0))
    # Pattes avant d'aigle : cuisse emplumée blanche, patte écailleuse jaune, serres à griffes noires
    for side, sx in (("L", 1), ("R", -1)):
        leg = f"LegF{side}"
        m.beam(f"{leg}__thigh", start=(sx * 1.7, -2.4, 4.8), end=(sx * 1.75, -2.8, 2.0), role="feather", width=2.0, depth=2.1, taper=0.8, chamfer=0.6)
        m.beam(f"{leg}__shin", start=(sx * 1.75, -2.8, 2.3), end=(sx * 1.75, -2.95, 0.7), role="beak", width=1.0, depth=1.0, chamfer=0.25)
        m.box(f"{leg}__foot", size=(1.3, 1.2, 0.55), at=(sx * 1.75, -3.0, 0.45), role="beak", chamfer=0.15)
        for k, ox in enumerate((-0.48, 0, 0.48)):
            m.beam(f"{leg}__toe{k}", start=(sx * 1.75 + ox, -3.2, 0.3), end=(sx * 1.75 + ox * 1.5, -4.45, 0.2), role="beak", width=0.38, depth=0.38)
            # Griffe longue et crochue : une base épaisse au bout de l'orteil, puis la pointe qui plonge vers le sol
            cx = sx * 1.75 + ox * 1.5
            m.box(f"{leg}__claw{k}", size=(0.36, 0.7, 0.42), at=(cx, -4.75, 0.3), role="ink", chamfer=0.08)
            m.box(f"{leg}__clawTip{k}", size=(0.26, 0.55, 0.3), at=(cx, -5.12, 0.29), role="ink", chamfer=0.06, rot=(-40, 0, 0))
        m.beam(f"{leg}__backToe", start=(sx * 1.75, -2.7, 0.3), end=(sx * 1.75, -1.95, 0.22), role="beak", width=0.34, depth=0.32)
        m.box(f"{leg}__backClaw", size=(0.3, 0.6, 0.34), at=(sx * 1.75, -1.68, 0.3), role="ink", chamfer=0.06, rot=(30, 0, 0))
    # Pattes arrière de lion : grosse cuisse fauve, patte, gros coussinet
    for side, sx in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.beam(f"{leg}__thigh", start=(sx * 2.05, 3.6, 4.6), end=(sx * 2.05, 4.3, 1.8), role="tawny", width=2.2, depth=2.6, taper=0.75, chamfer=0.7)
        m.beam(f"{leg}__shin", start=(sx * 2.05, 4.3, 2.2), end=(sx * 2.05, 3.95, 0.8), role="tawny", width=1.5, depth=1.5, chamfer=0.45)
        m.box(f"{leg}__paw", size=(1.8, 2.2, 1.0), at=(sx * 2.05, 3.6, 0.5), role="tawny", chamfer=0.45)
        for k, ox in enumerate((-0.45, 0.45)):
            m.box(f"{leg}__toeLine{k}", size=(0.1, 0.5, 0.6), at=(sx * 2.05 + ox, 2.52, 0.55), role="tawnyDark")
    # Queue de lion qui remonte en arc, pompon brun
    m.beam("Tail__base", start=(0, 5.1, 6.4), end=(0, 6.6, 7.4), role="tawny", width=0.85, depth=0.85, chamfer=0.25)
    m.beam("Tail__mid", start=(0, 6.5, 7.3), end=(0, 7.2, 9.0), role="tawny", width=0.8, depth=0.8, chamfer=0.25)
    m.box("Tail__tuft", size=(1.4, 1.4, 1.7), at=(0, 7.3, 9.75), role="tawnyDark", chamfer=0.5)
    # Grandes ailes dorées repliées le long des flancs : couvertures, poignet relevé à l'avant, quatre grandes plumes
    # vers l'arrière dont la pointe remonte et brille
    for side, sx in (("L", 1), ("R", -1)):
        wing = f"Wing{side}"
        x = sx * 3.05
        m.box(f"{wing}__covert", size=(0.8, 5.4, 3.4), at=(x, 0.4, 7.7), role="gold", chamfer=0.3)
        m.box(f"{wing}__wrist", size=(1.0, 2.0, 1.7), at=(x, -1.9, 9.3), role="gold", chamfer=0.4, rot=(18, 0, 0))
        m.box(f"{wing}__shoulderRow", size=(0.9, 5.0, 0.6), at=(x, 0.3, 9.25), role="goldDark", chamfer=0.18)
        for k in range(3):
            # Trois larges plumes qui se recouvrent, de plus en plus longues vers le bas : le bout descend en marches
            z = 8.4 - k * 1.05
            tip = 4.9 + k * 0.75
            xx = x + sx * (0.06 + 0.05 * k)
            m.box(f"{wing}__primary{k}", size=(0.62, tip + 0.4, 1.3), at=(xx, tip / 2 - 0.2, z), role="goldDark" if k % 2 else "gold", chamfer=0.2)
            m.box(f"{wing}GlowA__tip{k}", size=(0.6, 1.1, 1.24), at=(xx, tip + 0.5, z), role="sun", chamfer=0.2)
    return m


def chimera():
    # Chimère (Exotique) : déjà un peu féroce. Un lion roux musclé (Body, Head) à grosse crinière rouge-orangé, crocs
    # visibles et sourcils froncés, l'air fier ; griffes blanches aux pattes avant. Sur son dos, une petite chèvre grise
    # grincheuse (NeckM, HeadM) aux grandes cornes noires recourbées, paupières lourdes et barbiche. Sa queue est un
    # serpent vert farceur (Tail, TailTip) qui se dresse et tire sa langue fourchue vers la chèvre. Élément
    # fantastique : une petite flamme lumineuse au coin de la gueule du lion (HeadGlowA)
    m = new("Chimera", **CHIMERA)
    # Corps de lion : torse, poitrail, arrière-train, ventre clair
    m.box("Body__torso", size=(5.4, 7.6, 4.6), at=(0, 1.0, 5.6), role="fur", chamfer=1.5)
    m.box("Body__chest", size=(5.4, 3.0, 5.2), at=(0, -2.2, 6.1), role="fur", chamfer=1.6)
    m.box("Body__haunch", size=(5.8, 3.4, 5.0), at=(0, 3.8, 5.4), role="fur", chamfer=1.6)
    m.box("Body__belly", size=(3.6, 6.0, 0.5), at=(0, 1.0, 3.32), role="furLight", chamfer=0.2)
    # Tête de lion (Head) : grosse crinière rouge-orangé en mèches, visage, museau, crocs, sourcils froncés
    m.box("Head__mane", size=(5.8, 2.8, 5.8), at=(0, -3.5, 9.1), role="mane", chamfer=2.0)
    m.box("Head__maneBack", size=(5.0, 1.6, 5.0), at=(0, -1.9, 8.9), role="maneDark", chamfer=1.6)
    for k in range(14):
        a = math.radians(k * 360 / 14 + 13)
        r = 3.05 if k % 2 else 2.8
        m.box(f"Head__lock{k}", size=(1.7, 2.2 if k % 2 else 2.5, 1.3), at=(math.sin(a) * r, -3.3 if k % 2 else -3.6, 9.1 + math.cos(a) * r), role="maneDark" if k % 2 else "mane", chamfer=0.4, rot=(0, -math.degrees(a), 0))
    m.box("Head__face", size=(3.7, 2.4, 3.3), at=(0, -5.5, 9.0), role="fur", chamfer=0.95)
    m.box("Head__muzzle", size=(2.5, 1.5, 1.6), at=(0, -7.1, 8.25), role="furLight", chamfer=0.5)
    m.box("Head__nose", size=(1.1, 0.5, 0.65), at=(0, -7.85, 8.85), role="nose", chamfer=0.15)
    # Gueule fermée en sourire en coin, sûr de lui : un côté remonte
    m.box("Head__mouth", size=(1.9, 0.28, 0.22), at=(0, -7.85, 7.9), role="mouth", rot=(0, -9, 0))
    m.box("Head__jaw", size=(2.1, 1.3, 0.55), at=(0, -6.95, 7.25), role="furLight", chamfer=0.2)
    for side, sx in (("L", 1), ("R", -1)):
        m.prism(f"Head__fang{side}", radius=0.22, height=0.6, at=(sx * 0.62, -7.9, 7.62), role="white", sides=4, turn=45, taper=0.2, rot=(180, 0, 0))
        # Yeux mi-clos sous une paupière lourde, sourcils froncés qui descendent vers le milieu : fier et féroce
        m.box(f"Head__eye{side}", size=(0.85, 0.18, 0.5), at=(sx * 0.95, -6.75, 9.6), role="amber", chamfer=0.08)
        m.box(f"Head__pupil{side}", size=(0.3, 0.12, 0.42), at=(sx * 0.85, -6.86, 9.58), role="ink")
        m.box(f"Head__lid{side}", size=(0.95, 0.22, 0.22), at=(sx * 0.95, -6.8, 9.84), role="fur")
        m.box(f"Head__brow{side}", size=(1.25, 0.32, 0.32), at=(sx * 0.95, -6.8, 10.12), role="maneDark", rot=(0, -sx * 22, 0))
        m.box(f"Head__ear{side}", size=(1.0, 0.6, 1.0), at=(sx * 1.55, -5.15, 10.9), role="fur", chamfer=0.3)
        m.box(f"Head__earIn{side}", size=(0.55, 0.2, 0.55), at=(sx * 1.55, -5.5, 10.95), role="maneDark")
    # La petite flamme au coin de la gueule
    m.box("HeadGlowA__flame", size=(0.55, 0.55, 0.7), at=(1.15, -7.75, 7.95), role="flame", chamfer=0.12, rot=(0, 20, 0))
    m.box("HeadGlowA__flameTip", size=(0.32, 0.32, 0.55), at=(1.35, -7.9, 8.5), role="flame", chamfer=0.08, rot=(0, 30, 0))
    # Pattes de lion musclées, griffes blanches devant
    for side, sx in (("L", 1), ("R", -1)):
        for leg, y, y2, w in ((f"LegF{side}", -2.2, -2.5, 1.9), (f"LegB{side}", 3.8, 4.3, 2.2)):
            m.beam(f"{leg}__thigh", start=(sx * 1.85, y, 4.6), end=(sx * 1.9, y2, 1.8), role="fur", width=w, depth=w + 0.3, taper=0.78, chamfer=0.6)
            m.beam(f"{leg}__shin", start=(sx * 1.9, y2, 2.2), end=(sx * 1.9, y2 - 0.3, 0.8), role="fur", width=1.4, depth=1.4, chamfer=0.4)
            m.box(f"{leg}__paw", size=(1.9, 2.2, 1.0), at=(sx * 1.9, y2 - 0.6, 0.5), role="furLight", chamfer=0.45)
        for k, ox in enumerate((-0.55, 0, 0.55)):
            m.box(f"LegF{side}__claw{k}", size=(0.26, 0.45, 0.3), at=(sx * 1.9 + ox, -4.12, 0.2), role="white", chamfer=0.05)
    # Petite chèvre grincheuse sur le dos (NeckM : le cou ; HeadM : la tête), tournée un peu de côté
    # Le buste de la chèvre sort du dos, poitrail et crinière de poils plus sombres sur la nuque ; cou épais et court
    m.box("NeckM__bust", size=(2.6, 2.6, 2.2), at=(0, 1.9, 8.6), role="goat", chamfer=0.75)
    m.beam("NeckM__neck", start=(0, 1.7, 9.2), end=(0.1, 1.3, 11.6), role="goat", width=1.9, depth=1.9, taper=0.9, chamfer=0.55)
    m.beam("NeckM__ridge", start=(0, 2.55, 9.4), end=(0.1, 2.15, 11.8), role="goatDark", width=0.8, depth=0.5, chamfer=0.15)
    m.box("HeadM__skull", size=(2.3, 2.7, 2.1), at=(0.1, 0.75, 12.6), role="goat", chamfer=0.65)
    m.box("HeadM__snout", size=(1.5, 1.3, 1.25), at=(0.1, -1.0, 12.2), role="goat", chamfer=0.4)
    m.box("HeadM__nose", size=(0.9, 0.2, 0.4), at=(0.1, -1.66, 12.5), role="goatDark")
    m.box("HeadM__mouth", size=(0.8, 0.2, 0.12), at=(0.1, -1.66, 11.9), role="ink", rot=(0, 10, 0))
    m.box("HeadM__beard", size=(0.7, 0.6, 1.2), at=(0.1, -1.0, 11.05), role="goatDark", chamfer=0.18)
    for side, sx in (("L", 1), ("R", -1)):
        x = 0.1 + sx * 0.72
        # Paupières lourdes à moitié fermées : l'air grincheux
        m.box(f"HeadM__eye{side}", size=(0.6, 0.14, 0.36), at=(x, -0.62, 12.95), role="amber")
        m.box(f"HeadM__pupil{side}", size=(0.5, 0.1, 0.12), at=(x, -0.7, 12.9), role="ink")
        m.box(f"HeadM__lid{side}", size=(0.75, 0.2, 0.26), at=(x, -0.66, 13.17), role="goatDark", rot=(0, sx * -16, 0))
        m.box(f"HeadM__ear{side}", size=(1.2, 0.55, 0.4), at=(0.1 + sx * 1.6, 0.8, 12.75), role="goat", chamfer=0.12, rot=(0, sx * -24, 0))
        # Grandes cornes noires, épaisses à la base, qui partent en arrière et se recourbent vers le bas
        h0 = (0.1 + sx * 0.55, 0.6, 13.45)
        h1 = (0.1 + sx * 0.95, 1.6, 14.55)
        h2 = (0.1 + sx * 1.35, 2.85, 14.45)
        h3 = (0.1 + sx * 1.55, 3.5, 13.4)
        m.beam(f"HeadM__horn{side}", start=h0, end=h1, role="horn", width=0.75, depth=0.75, taper=0.85, chamfer=0.18)
        m.beam(f"HeadM__hornMid{side}", start=(h1[0], h1[1] - 0.1, h1[2]), end=h2, role="horn", width=0.62, depth=0.62, taper=0.8, chamfer=0.15)
        m.beam(f"HeadM__hornTip{side}", start=(h2[0], h2[1] - 0.1, h2[2] + 0.05), end=h3, role="horn", width=0.5, depth=0.5, taper=0.45, chamfer=0.1)
    # Queue-serpent (Tail) qui se dresse derrière, ventre clair ; sa tête (TailTip) tournée vers la chèvre
    m.beam("Tail__base", start=(0, 5.3, 6.4), end=(0, 7.0, 7.6), role="snake", width=1.1, depth=1.1, chamfer=0.3)
    m.beam("Tail__rise", start=(0, 6.9, 7.5), end=(0, 7.5, 9.8), role="snake", width=1.05, depth=1.05, chamfer=0.3)
    m.box("Tail__belly", size=(0.7, 0.2, 2.0), at=(0, 6.65, 8.7), role="snakeLight", rot=(-15, 0, 0))
    m.box("TailTip__head", size=(1.5, 2.1, 1.15), at=(0, 6.9, 10.35), role="snake", chamfer=0.4)
    m.box("TailTip__jaw", size=(1.2, 1.4, 0.35), at=(0, 6.6, 9.75), role="snakeLight", chamfer=0.1)
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"TailTip__eye{side}", size=(0.14, 0.6, 0.55), at=(sx * 0.78, 6.4, 10.55), role="snakeEye", chamfer=0.08)
        m.box(f"TailTip__pupil{side}", size=(0.1, 0.16, 0.45), at=(sx * 0.84, 6.4, 10.55), role="ink")
    m.box("TailTip__tongue", size=(0.24, 0.9, 0.1), at=(0, 5.5, 10.0), role="tongue")
    for side in (1, -1):
        m.box(f"TailTip__fork{side}", size=(0.18, 0.45, 0.1), at=(side * 0.16, 4.95, 10.0), role="tongue", rot=(0, 0, side * 25))
    return m


def jade_lion():
    # Lionne-dragon de jade (Éthéré) : gardienne de temple assise droite comme une statue, sereine (yeux mi-clos qui
    # luisent, léger sourire). Corps de lionne à écailles de jade, crinière en volutes de pierre dorée qui descend sur
    # le poitrail. Côté dragon : petites cornes dorées recourbées, longues moustaches qui pendent du museau, crête de
    # piques dorées le long du dos, queue écailleuse enroulée au sol finie par une volute. Sa patte avant gauche est
    # posée sur sa boule sculptée (Orb) : une perle de jade lumineuse (OrbGlowA) cerclée de bandes d'or
    m = new("JadeLion", **JADE_LION)
    # Corps assis : croupe au sol, torse qui monte en biais vers le poitrail
    m.box("Body__rump", size=(4.6, 3.8, 3.4), at=(0, 2.1, 2.0), role="jade", chamfer=1.4)
    m.beam("Body__torso", start=(0, 2.0, 2.4), end=(0, -0.5, 8.0), role="jade", width=4.2, depth=3.6, chamfer=1.3)
    m.beam("Body__chest", start=(0, 0.6, 3.2), end=(0, -1.3, 7.4), role="jadeLight", width=3.3, depth=2.7, chamfer=1.0)
    # Écailles plus sombres sur les flancs, en quinconce
    for side, sx in (("L", 1), ("R", -1)):
        for k, (y, z) in enumerate(((1.9, 3.4), (1.2, 4.9), (0.5, 6.4), (2.7, 4.4), (2.0, 5.9))):
            m.box(f"Body__scale{side}{k}", size=(0.3, 1.0, 0.8), at=(sx * 2.05, y, z), role="jadeDark", chamfer=0.12, rot=(-25, 0, 0))
    # Crête de piques dorées le long du dos
    for k in range(4):
        f = (k + 0.5) / 4
        bx, by, bz = 0, 3.6 - 2.3 * f, 3.0 + 5.2 * f
        m.beam(f"Body__spike{k}", start=(bx, by - 0.4, bz), end=(bx, by + 0.7, bz + 0.6), role="gold", width=0.55, depth=0.8, taper=0.25, chamfer=0.1)
    # Pattes arrière repliées au sol (LegBL, LegBR)
    for side, sx in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.box(f"{leg}__thigh", size=(1.6, 3.4, 3.0), at=(sx * 2.15, 1.9, 1.7), role="jade", chamfer=0.9)
        m.box(f"{leg}__foot", size=(1.5, 2.2, 0.9), at=(sx * 2.15, -0.2, 0.45), role="jadeLight", chamfer=0.35)
        for k, ox in enumerate((-0.45, 0, 0.45)):
            m.box(f"{leg}__claw{k}", size=(0.3, 0.35, 0.3), at=(sx * 2.15 + ox, -1.38, 0.2), role="gold", chamfer=0.05)
    # Pattes avant : la droite droite au sol, la gauche posée sur la boule ; bracelet d'or
    m.beam("LegFR__arm", start=(-1.55, -0.9, 6.6), end=(-1.7, -1.6, 0.9), role="jade", width=1.85, depth=1.9, taper=0.85, chamfer=0.55)
    m.box("LegFR__band", size=(1.7, 1.8, 0.4), at=(-1.68, -1.5, 2.1), role="gold", chamfer=0.12)
    m.box("LegFR__paw", size=(1.7, 2.0, 1.0), at=(-1.7, -2.0, 0.5), role="jadeLight", chamfer=0.4)
    for k, ox in enumerate((-0.5, 0, 0.5)):
        m.box(f"LegFR__claw{k}", size=(0.3, 0.35, 0.3), at=(-1.7 + ox, -3.05, 0.2), role="gold", chamfer=0.05)
    m.beam("LegFL__arm", start=(1.55, -0.9, 6.6), end=(1.95, -3.7, 3.3), role="jade", width=1.85, depth=1.9, taper=0.85, chamfer=0.55)
    m.box("LegFL__band", size=(1.7, 0.5, 1.7), at=(1.88, -3.15, 4.0), role="gold", chamfer=0.12, rot=(-40, 0, 0))
    m.box("LegFL__paw", size=(1.7, 2.0, 0.9), at=(1.95, -4.0, 3.0), role="jadeLight", chamfer=0.38)
    for k, ox in enumerate((-0.5, 0, 0.5)):
        m.box(f"LegFL__claw{k}", size=(0.3, 0.35, 0.3), at=(1.95 + ox, -5.05, 2.75), role="gold", chamfer=0.05)
    # Boule sculptée (Orb) : perle de jade lumineuse cerclée d'or, avec des volutes en relief
    oc = (1.95, -4.3, 1.25)
    m.box("OrbGlowA__pearl", size=(2.4, 2.4, 2.4), at=oc, role="glow", chamfer=0.95)
    m.box("Orb__bandH", size=(2.6, 2.6, 0.42), at=oc, role="gold", chamfer=0.85)
    m.box("Orb__bandV", size=(0.42, 2.6, 2.6), at=oc, role="gold", chamfer=0.85)
    for k, (dx, dy) in enumerate(((0.75, -0.75), (-0.75, -0.75), (0.75, 0.75), (-0.75, 0.75))):
        m.box(f"Orb__curl{k}", size=(0.5, 0.5, 0.5), at=(oc[0] + dx * 1.22, oc[1] + dy * 1.22, oc[2]), role="goldDark", chamfer=0.12, rot=(0, 0, 45))
    # Tête de lionne (Head) : grosse crinière en volutes de pierre dorée, face sereine
    # Crinière ronde : un gros bloc arrondi, une couronne de volutes devant, une autre sur le pourtour et derrière
    m.box("Head__mane", size=(4.8, 3.6, 4.6), at=(0, -0.2, 10.1), role="gold", chamfer=1.9)
    for k in range(10):
        a = math.radians(k * 36)
        x, z = math.sin(a) * 2.65, 10.1 + math.cos(a) * 2.55
        m.box(f"Head__volute{k}", size=(1.45, 1.6, 1.45), at=(x, -1.0, z), role="gold", chamfer=0.4, rot=(0, -math.degrees(a) + 45, 0))
        m.box(f"Head__voluteEye{k}", size=(0.6, 0.2, 0.6), at=(x, -1.86, z), role="goldDark", chamfer=0.1, rot=(0, -math.degrees(a) + 45, 0))
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        x, z = math.sin(a) * 2.45, 10.1 + math.cos(a) * 2.35
        m.box(f"Head__curl{k}", size=(1.35, 1.6, 1.35), at=(x, 0.7, z), role="goldDark" if k % 2 else "gold", chamfer=0.4, rot=(0, -math.degrees(a) + 45, 0))
    for k, (x, z) in enumerate(((0, 11.1), (0.95, 9.6), (-0.95, 9.6))):
        m.box(f"Head__backCurl{k}", size=(1.4, 0.8, 1.4), at=(x, 1.75, z), role="gold", chamfer=0.35, rot=(0, 45, 0))
        m.box(f"Head__backCurlEye{k}", size=(0.6, 0.2, 0.6), at=(x, 2.2, z), role="goldDark", chamfer=0.1, rot=(0, 45, 0))
    # Volutes qui descendent sur le poitrail
    for k, (x, z) in enumerate(((0, 7.4), (0.95, 8.1), (-0.95, 8.1))):
        m.box(f"Head__bib{k}", size=(1.2, 1.0, 1.2), at=(x, -1.9, z), role="gold", chamfer=0.35, rot=(0, 45, 0))
        m.box(f"Head__bibEye{k}", size=(0.5, 0.2, 0.5), at=(x, -2.45, z), role="goldDark", chamfer=0.08, rot=(0, 45, 0))
    m.box("Head__face", size=(3.4, 2.6, 3.0), at=(0, -2.0, 10.2), role="jade", chamfer=0.95)
    m.box("Head__muzzle", size=(2.3, 1.5, 1.5), at=(0, -3.6, 9.5), role="jadeLight", chamfer=0.5)
    m.box("Head__nose", size=(1.0, 0.5, 0.55), at=(0, -4.35, 9.95), role="goldDark", chamfer=0.15)
    # Léger sourire serein : une ligne fine aux coins qui remontent
    m.box("Head__mouth", size=(0.8, 0.2, 0.16), at=(0, -4.36, 9.2), role="mouth")
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Head__smile{side}", size=(0.5, 0.2, 0.16), at=(sx * 0.58, -4.34, 9.3), role="mouth", rot=(0, -sx * 28, 0))
        # Yeux mi-clos qui luisent de jade, paupière lourde au-dessus
        m.box(f"HeadGlowA__eye{side}", size=(0.85, 0.16, 0.28), at=(sx * 0.9, -3.33, 10.7), role="glow")
        m.box(f"Head__lid{side}", size=(1.0, 0.22, 0.34), at=(sx * 0.9, -3.37, 10.98), role="jadeDark", chamfer=0.06)
        m.box(f"Head__ear{side}", size=(0.9, 0.6, 0.9), at=(sx * 1.35, -1.9, 11.95), role="jade", chamfer=0.25)
        # Cornes de dragon dorées, recourbées vers l'arrière
        m.beam(f"Head__horn{side}", start=(sx * 0.75, -2.4, 11.4), end=(sx * 1.0, -1.6, 13.4), role="goldDark", width=0.7, depth=0.7, taper=0.75, chamfer=0.15)
        m.beam(f"Head__hornTip{side}", start=(sx * 1.0, -1.65, 13.3), end=(sx * 1.15, -0.4, 14.1), role="goldDark", width=0.52, depth=0.52, taper=0.35, chamfer=0.1)
        # Moustaches de dragon qui pendent du museau et se recourbent
        m.beam(f"Head__whisker{side}", start=(sx * 1.05, -4.05, 9.3), end=(sx * 1.75, -4.35, 8.4), role="gold", width=0.36, depth=0.36, chamfer=0.08)
        m.beam(f"Head__whiskerTip{side}", start=(sx * 1.75, -4.35, 8.45), end=(sx * 1.55, -4.2, 7.55), role="gold", width=0.32, depth=0.32, taper=0.5, chamfer=0.07)
    # Queue de dragon écailleuse, enroulée au sol sur le côté droit ; finie par une volute (TailTip)
    m.beam("Tail__base", start=(-0.8, 3.7, 0.7), end=(-2.9, 2.4, 0.55), role="jade", width=1.0, depth=1.0, chamfer=0.3)
    m.beam("Tail__crest", start=(-1.3, 3.5, 1.15), end=(-2.6, 2.6, 1.05), role="gold", width=0.25, depth=0.4, chamfer=0.05)
    m.beam("TailTip__end", start=(-2.95, 2.45, 0.5), end=(-3.25, 0.4, 0.5), role="jade", width=0.85, depth=0.85, taper=0.8, chamfer=0.25)
    m.box("TailTip__volute", size=(1.4, 1.4, 1.4), at=(-3.3, -0.1, 0.9), role="gold", chamfer=0.4, rot=(0, 0, 45))
    m.box("TailTip__voluteEye", size=(0.6, 0.6, 0.2), at=(-3.3, -0.1, 1.62), role="goldDark", chamfer=0.1, rot=(0, 0, 45))
    return m


def devourer():
    # Dévoreuse (Éthérée) : la première bête féroce des Ruines, massive et basse. Longue gueule de crocodile vert olive
    # entrouverte sur une rangée de dents blanches, mâchoire articulée (Jaw) qui claque ; grosse crinière de lion
    # dorée autour du cou ; avant de lion fauve aux pattes courtes, gros arrière-train d'hippopotame gris-violet.
    # Éléments fantastiques : yeux rouge-orangé lumineux et lueur dorée au fond de la gueule (HeadGlowA), collier d'or
    # aux pierres de jade lumineuses (BodyGlowA), bracelets d'or aux pattes avant avec une pierre lumineuse
    m = new("Devourer", **DEVOURER)
    # Arrière-train d'hippopotame, gros et rond ; avant de lion
    m.box("Body__rear", size=(6.2, 5.8, 5.4), at=(0, 4.0, 3.7), role="hippo", chamfer=2.6)
    m.box("Body__haunchL", size=(0.6, 3.6, 3.2), at=(2.95, 4.2, 3.4), role="hippoDark", chamfer=0.3)
    m.box("Body__haunchR", size=(0.6, 3.6, 3.2), at=(-2.95, 4.2, 3.4), role="hippoDark", chamfer=0.3)
    m.box("Body__belly", size=(4.4, 4.6, 0.5), at=(0, 3.8, 1.05), role="hippoLight", chamfer=0.2)
    m.box("Body__front", size=(4.8, 5.2, 4.2), at=(0, -0.4, 3.7), role="lion", chamfer=1.5)
    m.box("Body__chest", size=(3.6, 0.5, 2.4), at=(0, -3.1, 2.8), role="lion", chamfer=0.2)
    # Grosse crinière de lion dorée autour du cou, en mèches
    m.box("Body__mane", size=(5.6, 3.0, 5.4), at=(0, -2.5, 4.8), role="mane", chamfer=2.2)
    for k in range(14):
        a = math.radians(k * 360 / 14 + 13)
        r = 3.0 if k % 2 else 2.7
        m.box(f"Body__lock{k}", size=(1.8, 2.4 if k % 2 else 2.8, 1.4), at=(math.sin(a) * r, -2.3 if k % 2 else -2.6, 4.8 + math.cos(a) * r), role="maneDark" if k % 2 else "mane", chamfer=0.45, rot=(0, -math.degrees(a), 0))
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        m.box(f"Body__backLock{k}", size=(1.6, 2.2, 1.3), at=(math.sin(a) * 2.5, -0.9, 4.8 + math.cos(a) * 2.4), role="mane" if k % 2 else "maneDark", chamfer=0.4, rot=(0, -math.degrees(a), 0))
    # Collier d'or autour du cou, trois pierres de jade lumineuses devant
    m.box("Body__collar", size=(3.8, 0.8, 3.0), at=(0, -4.05, 4.7), role="gold", chamfer=0.4)
    for k, x in enumerate((-1.1, 0, 1.1)):
        m.box(f"BodyGlowA__stone{k}", size=(0.6, 0.25, 0.6), at=(x, -4.5, 4.2 if k != 1 else 3.95), role="stone", chamfer=0.1)
    # Tête de crocodile (Head) : crâne, bosses des yeux, long museau aux écailles sur le dessus, narines au bout
    m.box("Head__skull", size=(3.6, 2.8, 2.6), at=(0, -5.4, 5.1), role="croc", chamfer=0.9)
    m.box("Head__snout", size=(2.5, 4.2, 1.35), at=(0, -8.6, 5.1), role="croc", chamfer=0.5)
    m.box("Head__snoutTip", size=(2.8, 1.3, 1.45), at=(0, -10.9, 5.12), role="croc", chamfer=0.55)
    for k in range(3):
        m.box(f"Head__scute{k}", size=(0.7, 0.8, 0.3), at=(0, -7.1 - k * 1.2, 5.85), role="crocDark", chamfer=0.1)
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.45, 0.45, 0.25), at=(sx * 0.55, -11.1, 5.92), role="crocDark", chamfer=0.08)
        m.box(f"Head__brow{side}", size=(1.1, 1.2, 0.9), at=(sx * 1.05, -5.2, 6.5), role="crocDark", chamfer=0.3)
        # Yeux rouge-orangé lumineux sous un sourcil dur
        m.box(f"HeadGlowA__eye{side}", size=(0.6, 0.2, 0.45), at=(sx * 1.05, -5.86, 6.5), role="eye")
        m.box(f"Head__lid{side}", size=(0.75, 0.24, 0.22), at=(sx * 1.05, -5.9, 6.82), role="crocDark", rot=(0, sx * 18, 0))
        # Rangée de dents blanches carrées en haut
        for k in range(5):
            m.box(f"Head__tooth{side}{k}", size=(0.32, 0.4, 0.45), at=(sx * 1.05, -7.0 - k * 0.9, 4.25), role="white", chamfer=0.05)
    for k, x in enumerate((-0.55, 0.55)):
        m.box(f"Head__tipTooth{k}", size=(0.36, 0.3, 0.45), at=(x, -11.35, 4.25), role="white", chamfer=0.05)
    # Lueur dorée au fond de la gueule
    m.box("Head__throat", size=(2.6, 0.4, 1.4), at=(0, -6.5, 4.3), role="mouth", chamfer=0.1)
    m.box("HeadGlowA__ember", size=(1.8, 0.2, 0.8), at=(0, -6.75, 4.25), role="ember")
    # Mâchoire (Jaw) : intérieur rouge sombre, rangée de dents blanches en bas
    m.box("Jaw__jaw", size=(2.5, 5.0, 0.8), at=(0, -8.75, 3.3), role="croc", chamfer=0.3)
    m.box("Jaw__chin", size=(2.6, 0.8, 0.7), at=(0, -6.4, 3.45), role="crocBelly", chamfer=0.2)
    m.box("Jaw__mouth", size=(2.0, 4.4, 0.2), at=(0, -8.75, 3.75), role="mouth")
    for side, sx in (("L", 1), ("R", -1)):
        for k in range(5):
            m.box(f"Jaw__tooth{side}{k}", size=(0.32, 0.4, 0.45), at=(sx * 0.95, -7.45 - k * 0.9, 3.95), role="white", chamfer=0.05)
    # Pattes avant de lion, courtes et épaisses, bracelet d'or à pierre lumineuse
    for side, sx in (("L", 1), ("R", -1)):
        leg = f"LegF{side}"
        m.beam(f"{leg}__arm", start=(sx * 2.0, -1.4, 3.6), end=(sx * 2.15, -1.9, 0.9), role="lion", width=2.0, depth=2.1, taper=0.85, chamfer=0.6)
        m.box(f"{leg}__paw", size=(2.2, 2.4, 1.0), at=(sx * 2.15, -2.4, 0.5), role="lion", chamfer=0.45)
        for k, ox in enumerate((-0.6, 0, 0.6)):
            m.box(f"{leg}__claw{k}", size=(0.34, 0.45, 0.34), at=(sx * 2.15 + ox, -3.75, 0.25), role="white", chamfer=0.06)
        m.box(f"{leg}__band", size=(2.05, 2.1, 0.5), at=(sx * 2.12, -1.75, 1.9), role="gold", chamfer=0.15)
        m.box(f"{leg}GlowA__stone", size=(0.5, 0.22, 0.45), at=(sx * 2.12, -2.85, 1.9), role="stone", chamfer=0.08)
    # Pattes arrière d'hippopotame, courtes et énormes
    for side, sx in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        m.beam(f"{leg}__thigh", start=(sx * 2.25, 4.8, 3.2), end=(sx * 2.3, 4.9, 0.9), role="hippo", width=2.5, depth=2.7, taper=0.92, chamfer=0.8)
        m.box(f"{leg}__foot", size=(2.7, 2.7, 0.8), at=(sx * 2.3, 4.8, 0.4), role="hippoDark", chamfer=0.35)
        for k, ox in enumerate((-0.75, 0, 0.75)):
            m.box(f"{leg}__nail{k}", size=(0.5, 0.3, 0.4), at=(sx * 2.3 + ox, 3.4, 0.3), role="hippoLight", chamfer=0.06)
    # Petite queue plate d'hippopotame, touffe sombre
    m.beam("Tail__tail", start=(0, 6.5, 4.6), end=(0, 7.7, 3.4), role="hippo", width=0.9, depth=0.6, taper=0.8, chamfer=0.2)
    m.box("Tail__tuft", size=(0.8, 0.7, 0.9), at=(0, 7.85, 3.05), role="hippoDark", chamfer=0.22)
    return m


def feathered_serpent():
    # Serpent à plumes (Céleste) : le roi des Ruines, un dieu ancien majestueux et bienveillant. Long serpent vert
    # jade enroulé en deux anneaux au sol, le haut du corps dressé en S (Neck, Head), ventre doré, losanges d'or. Sa
    # tête noble au petit sourire porte une crête de plumes dorées ; derrière elle s'ouvre une collerette de plumes en
    # soleil (Plume) ; deux grandes ailes de plumes jade et turquoise déployées (WingL, WingR) ; la queue finit en
    # touffe de plumes (TailTip). Éléments fantastiques : yeux d'or lumineux (HeadGlowA), pointes de la collerette
    # (PlumeGlowA) et des grandes plumes des ailes (WingLGlowA, WingRGlowA) qui brillent comme le soleil
    m = new("FeatheredSerpent", **FEATHERED)
    # Deux anneaux au sol, losanges d'or sur le dessus
    ring(m, "Body__coilLow", 3.4, 1.2, 2.5, 2.4, "jade", start=35, sweep=325)
    ring(m, "Body__coilHigh", 2.0, 3.2, 2.2, 2.0, "jadeDark", start=-15, sweep=315, n=14)
    for k in range(7):
        a = math.radians(75 + k * 38)
        m.box(f"Body__diamond{k}", size=(0.7, 0.7, 0.2), at=(math.sin(a) * 3.4, -math.cos(a) * 3.4, 2.42), role="gold", rot=(0, 0, 45 + math.degrees(a)))
    # Haut du corps dressé en S : le bas (Neck), le haut avec la tête (Head) ; ventre doré en bande continue
    spine = [(0, -2.0, 3.4), (0, -2.9, 5.6), (0, -2.6, 7.8), (0, -2.0, 9.9)]
    widths = [2.5, 2.4, 2.3, 2.2]
    for k in range(3):
        (x0, y0, z0), (x1, y1, z1) = spine[k], spine[k + 1]
        dy, dz = y1 - y0, z1 - z0
        e = 0.35 / math.hypot(dy, dz)
        piece = "Neck" if k < 2 else "Head"
        m.beam(f"{piece}__neck{k}", start=(0, y0 - dy * e, z0 - dz * e), end=(0, y1 + dy * e, z1 + dz * e), role="jade", width=widths[k], depth=widths[k], taper=widths[k + 1] / widths[k], chamfer=0.75)
        m.beam(f"{piece}__belly{k}", start=(0, y0 - widths[k] / 2 + 0.12, z0 - dz * e), end=(0, y1 - widths[k + 1] / 2 + 0.12, z1 + dz * e), role="belly", width=widths[k] * 0.62, depth=0.3, chamfer=0.1)
    m.box("Neck__diamond0", size=(0.6, 0.2, 0.6), at=(0, -2.9 + 1.22, 5.6), role="gold", rot=(0, 45, 0))
    m.box("Neck__diamond1", size=(0.6, 0.2, 0.6), at=(0, -2.6 + 1.17, 7.6), role="gold", rot=(0, 45, 0))
    # Tête noble : crâne, museau, yeux d'or lumineux sous un sourcil doux, petit sourire, crête de plumes dorées
    m.box("Head__skull", size=(3.0, 3.0, 2.4), at=(0, -2.5, 11.1), role="jade", chamfer=0.85)
    m.box("Head__snout", size=(2.2, 1.7, 1.25), at=(0, -4.3, 10.75), role="jade", chamfer=0.45)
    m.box("Head__chin", size=(1.8, 1.6, 0.35), at=(0, -4.0, 10.08), role="belly", chamfer=0.12)
    m.box("Head__smile", size=(1.2, 0.18, 0.16), at=(0, -5.16, 10.45), role="mouth")
    for side, sx in (("L", 1), ("R", -1)):
        m.box(f"Head__smileEnd{side}", size=(0.45, 0.18, 0.16), at=(sx * 0.72, -5.12, 10.54), role="mouth", rot=(0, -sx * 28, 0))
        m.box(f"HeadGlowA__eye{side}", size=(0.75, 0.22, 0.6), at=(sx * 0.85, -4.06, 11.55), role="sun", chamfer=0.15)
        m.box(f"Head__pupil{side}", size=(0.2, 0.12, 0.45), at=(sx * 0.85, -4.18, 11.55), role="ink")
        m.box(f"Head__brow{side}", size=(0.95, 0.3, 0.22), at=(sx * 0.85, -4.1, 12.0), role="jadeDark", rot=(0, sx * 10, 0))
        m.box(f"Head__nostril{side}", size=(0.22, 0.2, 0.16), at=(sx * 0.45, -5.16, 11.1), role="jadeDark")
    for k, (x, tall, lean) in enumerate(((0, 2.0, 0), (0.7, 1.6, -18), (-0.7, 1.6, 18))):
        m.beam(f"Head__crest{k}", start=(x, -2.4, 12.2), end=(x + math.sin(math.radians(-lean)) * tall, -1.9, 12.2 + tall), role="gold" if k == 0 else "turquoise", width=0.3, depth=0.7, taper=0.4, chamfer=0.08)
    # Collerette de plumes en soleil derrière la tête (Plume) : rayons jade et turquoise, pointes qui brillent
    pc = (0, -1.1, 11.1)
    m.box("Plume__disc", size=(3.4, 0.45, 3.4), at=pc, role="gold", chamfer=1.1)
    m.box("Plume__disc2", size=(3.4, 0.4, 3.4), at=(pc[0], pc[1] + 0.02, pc[2]), role="goldDark", chamfer=1.1, rot=(0, 45, 0))
    for k in range(14):
        a = math.radians(k * 360 / 14)
        ca, sa = math.cos(a), math.sin(a)
        r0, r1 = 1.4, 3.6 if k % 2 == 0 else 3.1
        m.beam(f"Plume__ray{k}", start=(sa * r0, pc[1] + 0.05, pc[2] + ca * r0), end=(sa * r1, pc[1] + 0.05, pc[2] + ca * r1), role="jade" if k % 2 == 0 else "turquoise", width=0.3, depth=1.15, taper=0.75, chamfer=0.1)
        m.box(f"PlumeGlowA__tip{k}", size=(0.55, 0.3, 0.55), at=(sa * (r1 + 0.15), pc[1] + 0.05, pc[2] + ca * (r1 + 0.15)), role="sun", chamfer=0.12, rot=(0, -math.degrees(a) + 45, 0))
    # Grandes ailes déployées (WingL, WingR), accrochées au cou : bras doré, grandes plumes jade et turquoise
    for side, sx in (("L", 1), ("R", -1)):
        w = f"Wing{side}"
        sh, el, tip = (sx * 0.9, -1.9, 7.2), (sx * 3.9, -1.6, 9.4), (sx * 7.0, -1.3, 10.2)
        m.beam(f"{w}__arm", start=sh, end=el, role="gold", width=0.75, depth=0.6, chamfer=0.18)
        m.beam(f"{w}__hand", start=el, end=tip, role="gold", width=0.6, depth=0.5, taper=0.7, chamfer=0.15)
        m.beam(f"{w}__covert", start=(sx * 1.4, -1.75, 7.6), end=(sx * 6.4, -1.45, 9.7), role="jadeDark", width=0.35, depth=1.6, chamfer=0.12)
        for k in range(6):
            f = (k + 1) / 6
            bx = sh[0] + (tip[0] - sh[0]) * f
            bz = sh[2] + (tip[2] - sh[2]) * f
            length = 2.0 + 4.2 * f
            end = (bx + sx * 2.2 * f, -1.55, bz - length)
            m.beam(f"{w}__feather{k}", start=(bx, -1.55, bz), end=end, role="jade" if k % 2 else "turquoise", width=0.28, depth=1.55, taper=0.7, chamfer=0.1)
            m.box(f"{w}GlowA__tip{k}", size=(0.75, 0.3, 0.75), at=(end[0], -1.55, end[2] - 0.2), role="sun", chamfer=0.14, rot=(0, 45, 0))
    # Queue : sort de l'arrière du gros anneau et finit en touffe de plumes (TailTip)
    m.beam("Tail__main", start=(2.6, 2.2, 1.0), end=(4.6, 4.0, 0.8), role="jade", width=1.8, depth=1.7, taper=0.7, chamfer=0.45)
    m.box("Tail__diamond", size=(0.5, 0.5, 0.18), at=(3.6, 3.1, 1.65), role="gold", rot=(0, 0, 80))
    for k, (dx, dy, dz, role) in enumerate(((1.4, 1.6, 0.9, "turquoise"), (1.9, 1.0, 0.5, "jade"), (0.9, 2.0, 0.6, "gold"))):
        m.beam(f"TailTip__feather{k}", start=(4.5, 3.9, 0.85), end=(4.5 + dx, 3.9 + dy, 0.85 + dz), role=role, width=0.7, depth=0.25, taper=0.5, chamfer=0.08)
    return m


BUILDERS = {
    "Mandrake": mandrake,
    "MossGolem": moss_golem,
    "Basilisk": basilisk,
    "Griffin": griffin,
    "Chimera": chimera,
    "JadeLion": jade_lion,
    "Devourer": devourer,
    "FeatheredSerpent": feathered_serpent,
}

PIVOTS = {
    "Mandrake": {
        "Body": (0, 0, 2.6),
        "Head": (0, 0.1, 8.6),
        "ArmL": (3.05, -0.3, 5.5),
        "ArmR": (-3.05, -0.3, 5.5),
        "LegBL": (1.1, 0.1, 2.4),
        "LegBR": (-1.1, 0.1, 2.4),
    },
    "MossGolem": {
        "Body": (0, 0.2, 2.4),
        "Head": (0, -0.6, 8.4),
        "ArmL": (4.6, 0.2, 7.3),
        "ArmR": (-4.6, 0.2, 7.3),
        "LegBL": (1.5, 0.2, 2.2),
        "LegBR": (-1.5, 0.2, 2.2),
    },
    "Basilisk": {
        "Body": (0, 0, 0.5),
        "Head": (0, -1.75, 3.1),
        "Tail": (2.3, 2.0, 0.95),
        "TailTip": (4.3, 3.62, 0.73),
    },
    "Griffin": {
        "Body": (0, 0.6, 3.6),
        "Head": (0, -2.5, 7.4),
        "LegFL": (1.7, -2.4, 4.6),
        "LegFR": (-1.7, -2.4, 4.6),
        "LegBL": (2.05, 3.6, 4.4),
        "LegBR": (-2.05, 3.6, 4.4),
        "Tail": (0, 5.1, 6.4),
        "WingL": (3.05, -1.6, 8.8),
        "WingR": (-3.05, -1.6, 8.8),
    },
    "Chimera": {
        "Body": (0, 1.0, 3.6),
        "Head": (0, -3.2, 7.6),
        "LegFL": (1.85, -2.2, 4.6),
        "LegFR": (-1.85, -2.2, 4.6),
        "LegBL": (1.85, 3.8, 4.6),
        "LegBR": (-1.85, 3.8, 4.6),
        "Tail": (0, 5.3, 6.4),
        "TailTip": (0, 7.4, 9.7),
        "NeckM": (0, 1.9, 7.6),
        "HeadM": (0.1, 1.2, 11.8),
    },
    "JadeLion": {
        "Body": (0, 1.6, 2.0),
        "Head": (0, -1.0, 9.0),
        "LegFL": (1.6, -0.9, 6.6),
        "LegFR": (-1.6, -0.9, 6.6),
        "LegBL": (2.15, 2.4, 2.4),
        "LegBR": (-2.15, 2.4, 2.4),
        "Tail": (-0.8, 3.7, 0.7),
        "TailTip": (-2.95, 2.45, 0.5),
        "Orb": (1.95, -4.3, 1.25),
    },
    "Devourer": {
        "Body": (0, 1.0, 3.4),
        "Head": (0, -4.2, 4.9),
        "Jaw": (0, -6.0, 3.9),
        "LegFL": (2.0, -1.4, 3.6),
        "LegFR": (-2.0, -1.4, 3.6),
        "LegBL": (2.25, 4.8, 3.2),
        "LegBR": (-2.25, 4.8, 3.2),
        "Tail": (0, 6.6, 4.6),
    },
    "FeatheredSerpent": {
        "Body": (0, 0, 0.5),
        "Neck": (0, -2.0, 3.4),
        "Head": (0, -2.6, 7.8),
        "Plume": (0, -1.1, 11.1),
        "WingL": (0.9, -1.9, 7.2),
        "WingR": (-0.9, -1.9, 7.2),
        "Tail": (2.6, 2.2, 1.0),
        "TailTip": (4.5, 3.9, 0.85),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Mandrake": {"ArmL": "Body", "ArmR": "Body"},
    "MossGolem": {"ArmL": "Body", "ArmR": "Body"},
    "Basilisk": {"TailTip": "Tail"},
    "Chimera": {"TailTip": "Tail", "HeadM": "NeckM"},
    "JadeLion": {"TailTip": "Tail"},
    "Devourer": {"Jaw": "Head"},
    "FeatheredSerpent": {"Neck": "Body", "Head": "Neck", "Plume": "Head", "WingL": "Neck", "WingR": "Neck", "TailTip": "Tail"},
}
