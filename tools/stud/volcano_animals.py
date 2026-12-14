import math

from mathutils import Matrix, Vector

# Animaux du Volcan (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par volcano_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans volcano_eggs.py (egg_kit.py). Ses
# animations sont dans Config/AnimalAnims.
# Le décor est noir et orange : chaque animal a sa propre couleur de lumière, et une robe jamais plus sombre que le sol.

# En Neon, ce jaune vire au citron : dans la place, ses pièces lumineuses sont en #FF8200 (Colors de rig-animal.lua)
SALAMANDER = dict(
    skin=fur("#4A3F66"), dark=flat("#382F52"), belly=fur("#FF9A3D"), toe=flat("#FFB65C"), blush=flat("#FF6A4D"),
    flame=flat("#FF4F1F"), flameLight=flat("#FF9A1F"), spot=flat("#FFC814"),
)
# Ligne de la queue, de la croupe au bout : (x, y, z, largeur). Elle serpente sur le côté puis se relève
SALAMANDER_TAIL = (
    (0, 4.5, 2.6, 2.6), (0.4, 6.0, 2.4, 2.35), (1.4, 7.4, 2.3, 2.1), (2.5, 8.7, 2.7, 1.8), (2.7, 10.0, 3.7, 1.5), (1.9, 10.9, 4.9, 1.15), (0.9, 11.1, 6.0, 0.55),
)

# Dans la place, sa lave (Neon) est en #FF5200 : plus claire, elle vire au jaune
ARMADILLO = dict(
    basalt=fur("#6C6580"), light=fur("#8A839E"), dark=fur("#4B455C"), skin=fur("#EE9C8E"), pale=flat("#FFD3C2"),
    claw=flat("#FFF1DC"), blush=flat("#FF6F6F"), nose=flat("#C8506A"), lava=flat("#FF7A1E"),
)
ARMADILLO_HUB = (0, 0.4, 4.2)  # centre de la boule : les deux boucliers tournent autour
ARMADILLO_R = 3.2

# Dans la place, sa braise (Neon) est en #FF2F4C : plus claire, elle vire au rose vif. `char` : pas plus sombre, sinon
# les mutations le prennent pour de l'encre et l'arc-en-ciel se raye de noir
BAT = dict(
    fur=fur("#B4ACBA"), light=fur("#DDD5DA"), dark=fur("#857B90"), wing=fur("#77627F"), char=flat("#4F3D4C"), ember=flat("#B3263F"),
    glow=flat("#FF4A66"), inner=flat("#E58A9B"), blush=flat("#FF7F8E"), claw=flat("#F3E9E4"),
)
# Aile à plat, dans son plan : (côté, hauteur) comptés depuis l'épaule. Poignet, bouts des doigts, attache au corps
BAT_WRIST = (5.6, 3.6)
BAT_FINGERS = ((11.6, 2.2), (10.6, -3.4), (6.6, -5.2))
BAT_ROOT = (1.2, -3.6)
BAT_CELL = 0.5
BAT_LEAN = 24  # l'aile pend vers l'arrière, en degrés
# Trous brûlés dans la membrane : (côté, hauteur, rayon), différents sur les deux ailes
BAT_HOLES = {"L": ((8.3, -0.9, 0.55), (4.2, -1.9, 0.4)), "R": ((7.4, -1.9, 0.45), (9.2, 0.5, 0.4))}

# `glass` : pas plus sombre, sinon les mutations le prennent pour de l'encre (voir BAT)
RAM = dict(
    wool=fur("#A497B0"), light=fur("#C9BDD0"), dark=fur("#7D7090"), face=fur("#F0E2E4"), pale=flat("#FFF3F0"), glass=flat("#382C54"),
    deep=flat("#43316A"), shine=flat("#8F6BE0"), glow=flat("#C06BFF"), blush=flat("#F08FB4"), nose=flat("#7A4E86"),
)
RAM_HORN = (5.0, 8.9)  # centre de la spirale : (avancée, hauteur)

CRAB = dict(
    red=fur("#E5392F"), light=fur("#FF6A4A"), dark=fur("#A8222E"), cream=flat("#FFE3C4"), tip=flat("#FFF6E6"), blush=flat("#FF9FB0"),
    rock=fur("#75637A"), pale=fur("#9C879C"), deep=fur("#574760"), hole=flat("#50364A"), smoke=fur("#CFC4D2"), puff=fur("#F1E9EE"),
    lava=flat("#FF4FA0"),
)
# Le cône du volcan : (hauteur, rayon) du bas au cratère ; son axe recule un peu en montant
CRAB_CONE = ((2.0, 4.5), (3.4, 4.75), (5.2, 4.1), (7.2, 3.1), (9.2, 2.35), (11.2, 1.95))

# `dark` : pas plus sombre, sinon les mutations le prennent pour de l'encre (voir BAT). Le feu : `deep` au pied, `blue`, `azure`, `ice` au bout
WOLF = dict(
    coal=fur("#565C78"), light=fur("#7A829E"), dark=fur("#3C4157"), ash=fur("#AEB6CC"), mask=flat("#343A50"), maw=flat("#2A2450"), tongue=flat("#5B4FB0"),
    tooth=flat("#F4F1E6"), claw=flat("#DDE3F0"), nose=flat("#1C2030"), scar=flat("#8E97B4"), deep=flat("#1E4FE0"), blue=flat("#2478F5"), azure=flat("#3FA6FF"), ice=flat("#8FDEFF"),
    glow=flat("#4FC3FF"),
)
# Plumes : `garnet` (bec, serres), `deep` et `rose` au dos et à la base des ailes, `coral`, `gold`, `light`, `cream` au bout et au poitrail
PHOENIX = dict(
    gold=fur("#FFB52E"), light=fur("#FFD873"), cream=fur("#FFF0C8"), rose=fur("#F23A7C"), deep=fur("#B31B5A"), garnet=flat("#6A1B45"), horn=flat("#93305C"),
    coral=flat("#FF7A5C"), mask=flat("#7A1746"), tip=flat("#FFCB45"), flame=flat("#FF4F8E"), talon=flat("#FFE3A3"), maw=flat("#8C1230"), glow=flat("#FFF3C4"),
    ash=flat("#8F859C"), cinder=flat("#6C627A"),
)
PHOENIX_FIRE = ("deep", "flame", "coral", "tip")
PHOENIX_SPINE = ((0, 3.2, 6.1), (0, -2.4, 9.5))  # du croupion au poitrail : le corps est penché vers le haut
PHOENIX_WRIST, PHOENIX_HAND = (4.4, 2.3), (7.2, 3.1)  # dans le plan de l'aile : (vers le dehors, vers le haut)

# Roche noire réchauffée de rouge (le Tatou est beige, le Loup bleuté), assez claire pour se lire dans le couloir. `glass` : voir RAM
BEHEMOTH = dict(
    rock=fur("#574550"), light=fur("#7E6168"), dark=fur("#43343F"), pale=fur("#B0938F"), scorch=fur("#7A3038"), glass=flat("#3A2B3C"), shine=flat("#7A5A6C"), maw=flat("#5A1420"),
    ember=flat("#A81E22"), molten=flat("#F0421C"), tooth=flat("#F3E6D2"), bronze=flat("#D9942F"), brass=flat("#F6C45C"), smoke=flat("#BDB2BB"), glow=flat("#FF4A10"),
)
# Le tronc, du poitrail à la croupe : (avancée, demi-largeur, demi-hauteur, hauteur du milieu, dalles par anneau)
BEHEMOTH_TRUNK = (
    (-5.7, 3.5, 3.7, 8.9, 8), (-3.8, 4.5, 4.7, 9.5, 10), (-1.6, 4.6, 5.0, 9.8, 10), (0.6, 4.1, 4.3, 9.3, 9), (2.7, 3.5, 3.5, 8.8, 8), (4.8, 3.5, 3.4, 8.6, 8), (6.7, 2.9, 2.8, 8.3, 7),
)


def lick(m, name, at, high, wide, lean=0.45, side=0.0):
    # Langue de flamme : un pied large qui se courbe vers l'arrière, une pointe claire
    x, y, z = at
    mid = (x + side * high * 0.3, y + high * lean * 0.5, z + high * 0.55)
    top = (x + side * high * 0.35, y + high * lean * 1.5, z + high)
    m.beam(f"{name}Low", start=at, end=mid, role="flame", width=wide * 0.62, depth=wide, taper=0.82, chamfer=wide * 0.16)
    m.beam(f"{name}Top", start=(mid[0], mid[1] - 0.05, mid[2] - 0.12), end=top, role="flameLight", width=wide * 0.5, depth=wide * 0.8, taper=0.14, chamfer=wide * 0.08)


def blot(m, name, at, w, long, face, turn=0):
    # Tache de lave irrégulière : deux pavés décalés, posés à plat (« top ») ou sur le flanc (« side »)
    x, y, z = at
    for k, (u, v, a, b) in enumerate(((0, 0, 1.0, 1.0), (0.42, 0.45, 0.66, 0.62))):
        t = math.radians(turn)
        du, dv = (u * w * math.cos(t) - v * long * math.sin(t)), (u * w * math.sin(t) + v * long * math.cos(t))
        if face == "top":
            m.box(f"{name}{k}", size=(w * a, long * b, 0.34 - k * 0.06), at=(x + du, y + dv, z), role="spot", chamfer=0.1)
        else:
            m.box(f"{name}{k}", size=(0.34 - k * 0.06, w * a, long * b), at=(x, y + du, z + dv), role="spot", chamfer=0.1)


def salamander():
    # Salamandre de feu (Légendaire) : petite, basse et longue, tête large et plate, gros yeux en saillie cernés de
    # clair, dos couvert de taches jaunes, queue qui serpente et se relève. Élément fantastique : ses taches sont de
    # la lave, elles brillent et coulent sur ses flancs ; une crête de flammes court de la nuque à la croupe
    m = new("FireSalamander", **SALAMANDER)
    # Corps en deux bosses, ventre de braise
    m.box("Body__chest", size=(4.5, 3.9, 3.0), at=(0, -0.5, 2.75), role="skin", chamfer=0.95)
    m.box("Body__waist", size=(3.7, 2.4, 2.6), at=(0, 1.7, 2.6), role="skin", chamfer=0.8)
    m.box("Body__hips", size=(4.2, 3.1, 2.8), at=(0, 3.4, 2.65), role="skin", chamfer=0.9)
    m.box("Body__belly", size=(2.9, 6.4, 0.5), at=(0, 1.3, 1.32), role="belly", chamfer=0.2)
    # Taches de lave : sur le dos de chaque côté de la crête, puis sur les flancs, avec une goutte qui coule
    for side, s in (("L", 1), ("R", -1)):
        for k, (x, y, z, w, long) in enumerate(((1.35, -1.1, 4.25, 1.0, 1.2), (1.1, 1.5, 3.9, 0.75, 0.9), (1.3, 3.4, 4.05, 1.0, 1.1))):
            blot(m, f"BodyGlowA__spot{side}{k}", (s * x, y + 0.5 * (s < 0), z), w, long, "top", 180 * (k % 2))
        for k, (x, y, z, w, drop) in enumerate(((2.25, -1.0, 3.05, 1.25, 0.8), (1.86, 1.5, 2.95, 0.9, 0.0), (2.1, 3.3, 2.95, 1.2, 0.9))):
            y += 0.4 * (s < 0)
            blot(m, f"BodyGlowA__side{side}{k}", (s * x, y, z), w, 0.8, "side", 0 if k % 2 else 180)
            if drop:
                m.box(f"BodyGlowA__drip{side}{k}", size=(0.26, 0.4, drop), at=(s * (x - 0.01), y + w * 0.16, z - 0.3 - drop / 2), role="spot", chamfer=0.08)
                m.box(f"BodyGlowA__drop{side}{k}", size=(0.36, 0.58, 0.46), at=(s * (x - 0.01), y + w * 0.16, z - 0.3 - drop), role="spot", chamfer=0.12)
    # Crête de flammes, la plus haute au milieu du dos
    for k, (y, high, wide) in enumerate(((-1.5, 1.9, 1.3), (-0.2, 2.8, 1.6), (1.2, 2.3, 1.4), (2.6, 2.7, 1.5), (3.9, 1.7, 1.2))):
        lick(m, f"Body__flame{k}", (0, y, (4.05 if y < 1 else 3.7)), high, wide, side=0.3 * (-1) ** k)
    # Tête large et plate, museau rond plus bas que le front, gorge claire
    cz = 4.1
    m.box("Head__main", size=(6.4, 4.2, 3.0), at=(0, -3.9, cz), role="skin", chamfer=1.15)
    m.box("Head__snout", size=(5.4, 2.6, 2.1), at=(0, -5.8, cz - 0.35), role="skin", chamfer=0.9)
    m.box("Head__chin", size=(4.3, 4.6, 0.7), at=(0, -4.5, cz - 1.3), role="belly", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        # Gros yeux : une bosse de peau, un cerne clair, la tache de lave en chapeau
        m.box(f"Head__lid{side}", size=(2.3, 2.1, 2.5), at=(s * 2.05, -5.0, cz + 1.15), role="skin", chamfer=0.7)
        m.box(f"Head__ring{side}", size=(1.75, 0.3, 2.0), at=(s * 2.05, -6.0, cz + 1.2), role="toe", chamfer=0.14)
        m.box(f"HeadGlowA__brow{side}", size=(1.5, 1.3, 0.4), at=(s * 2.05, -4.95, cz + 2.38), role="spot", chamfer=0.14)
        blot(m, f"HeadGlowA__neck{side}", (s * 1.75, -2.9, cz + 1.5), 1.1, 1.2, "top", 180 * (s < 0))
        blot(m, f"HeadGlowA__temple{side}", (s * 3.2, -3.5, cz + 0.2), 1.3, 0.95, "side", 180)
        m.box(f"Head__nostril{side}", size=(0.36, 0.24, 0.26), at=(s * 0.6, -7.08, cz + 0.1), role="toe")
        m.box(f"Head__cheek{side}", size=(0.9, 0.3, 0.55), at=(s * 1.75, -7.02, cz - 0.3), role="blush", chamfer=0.12)
        m.box(f"Head__mouthEnd{side}", size=(0.8, 0.3, 0.26), at=(s * 1.2, -7.04, cz - 0.6), role="toe", rot=(0, -s * 36, 0))
    eyes(m, 2.05, -6.1, cz + 1.2, 1.35, 1.6)
    # Sourire clair : en encre, il se perdrait sur la peau sombre
    m.box("Head__mouth", size=(1.95, 0.3, 0.26), at=(0, -7.04, cz - 0.8), role="toe")
    lick(m, "Head__flame", (0, -3.3, cz + 1.3), 2.3, 1.5, side=-0.2)
    # Pattes écartées, une tache sur chacune, trois doigts de braise
    for leg, y, turn in (("F", -0.9, 20), ("B", 3.6, -10)):
        for side, s in (("L", 1), ("R", -1)):
            m.beam(f"Leg{leg}{side}__arm", start=(s * 1.5, y, 2.3), end=(s * 3.0, y, 1.1), role="skin", width=1.5, depth=1.5, chamfer=0.4)
            m.box(f"Leg{leg}{side}__foot", size=(1.5, 1.5, 1.2), at=(s * 2.95, y, 0.72), role="skin", chamfer=0.38)
            m.box(f"Leg{leg}{side}GlowA__spot", size=(0.95, 0.8, 0.3), at=(s * 2.62, y, 2.12), role="spot", chamfer=0.1, rot=(0, s * 39, 0))
            for k, a in enumerate((-34, 0, 34)):
                t = math.radians(a + s * turn)
                m.box(f"Leg{leg}{side}__toe{k}", size=(0.62, 1.2, 0.5), at=(s * 3.0 + math.sin(t) * 1.0, y - 0.1 - math.cos(t) * 1.0, 0.25), role="toe", chamfer=0.18, rot=(0, 0, math.degrees(t)))
    # Queue : des tronçons qui se recouvrent, trois anneaux de lave, un bout clair relevé
    for k, (a, b) in enumerate(zip(SALAMANDER_TAIL, SALAMANDER_TAIL[1:])):
        piece = "Tail" if k < 3 else "TailTip"
        way = tuple((q - p) / math.dist(a[:3], b[:3]) for p, q in zip(a[:3], b[:3]))
        start = tuple(p - w * 0.45 for p, w in zip(a[:3], way))
        m.beam(f"{piece}__seg{k}", start=start, end=b[:3], role="toe" if k == 5 else "skin", width=a[3], depth=a[3] * 0.95, taper=b[3] / a[3], chamfer=a[3] * 0.3)
        if k in (0, 2, 4):
            mid = tuple(p + (q - p) * 0.5 for p, q in zip(a[:3], b[:3]))
            w = (a[3] + b[3]) / 2 + 0.08
            m.beam(f"{piece}GlowA__ring{k}", start=tuple(p - q * 0.3 for p, q in zip(mid, way)), end=tuple(p + q * 0.3 for p, q in zip(mid, way)), role="spot", width=w, depth=w * 0.95, chamfer=w * 0.3)
    return m


def tilt(phi, lean=0.0):
    # Angles d'une pièce posée sur une roue d'axe X : `phi` = 0 en haut, négatif vers l'avant ; `lean` = penchée de côté
    e = (Matrix.Rotation(math.radians(-phi), 3, "X") @ Matrix.Rotation(math.radians(lean), 3, "Y")).to_euler("XYZ")
    return tuple(math.degrees(v) for v in e)


def wheel(phi, r, x=0.0, along=0.0):
    # Point de la roue : à `r` du centre de la boule, décalé de `x` sur le côté et de `along` dans le sens de la roue
    v = Matrix.Rotation(math.radians(-phi), 3, "X") @ Vector((x, along, r))
    return tuple(a + b for a, b in zip(ARMADILLO_HUB, v))


def band_plates(m, name, phi, span, r, role, half=3.0, thick=0.7, gap=0.16):
    # Une bande de carapace : plaque du dessus, deux épaules penchées, deux flancs en éventail jusqu'au moyeu
    long = 2 * r * math.tan(math.radians(span / 2)) - gap
    m.box(f"{name}T", size=(half * 1.15, long, thick), at=wheel(phi, r - thick / 2), role=role, chamfer=0.14, rot=tilt(phi))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"{name}S{side}", size=(half * 0.62, long * 0.96, thick), at=wheel(phi, r - thick / 2 - half * 0.17, s * half * 0.8), role=role, chamfer=0.14, rot=tilt(phi, s * 38))
        low, high = 0.75, r - half * 0.3
        w0, w1 = (max(0.14, 2 * k * math.tan(math.radians(span / 2)) - gap) for k in (low, high))
        m.box(f"{name}F{side}", size=(0.5, w0, high - low), at=wheel(phi, (low + high) / 2, s * half * 0.98), role=role, taper=(1, w1 / w0), rot=tilt(phi, -s * 7))


def basalt_shield(m, piece, start, end, rows):
    # Bouclier (épaules ou croupe) : un fond de lave, des orgues de basalte dressées dessus, plus ou moins hautes
    mid, span = (start + end) / 2, end - start
    n = round(span / 16)
    for k in range(n):
        phi = start + span * (k + 0.5) / n
        long = 2 * ARMADILLO_R * math.tan(math.radians(span / n / 2)) + 0.1
        m.box(f"{piece}GlowA__bed{k}T", size=(3.9, long, 0.5), at=wheel(phi, ARMADILLO_R + 0.0), role="lava", rot=tilt(phi))
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"{piece}GlowA__bed{k}S{side}", size=(2.1, long * 0.98, 0.5), at=wheel(phi, ARMADILLO_R - 0.58, s * 2.5), role="lava", rot=tilt(phi, s * 38))
    # Flancs : une grande plaque en éventail de chaque côté
    for side, s in (("L", 1), ("R", -1)):
        for k in range(2):
            phi = start + span * (k + 0.5) / 2
            w0, w1 = (2 * r * math.tan(math.radians(span / 4)) - 0.14 for r in (0.9, ARMADILLO_R - 0.55))
            m.box(f"{piece}__flank{side}{k}", size=(0.62, w0, ARMADILLO_R - 1.45), at=wheel(phi, (ARMADILLO_R + 0.35) / 2, s * 3.3), role="dark" if k else "basalt", taper=(1, w1 / w0), chamfer=0.05, rot=tilt(phi, -s * 6))
    for k, (phi, x, high, role) in enumerate(rows):
        lean = 0 if abs(x) < 1.6 else math.copysign(38, x)
        r = ARMADILLO_R + 0.1 if lean == 0 else ARMADILLO_R - 0.5
        m.prism(f"{piece}__col{k}", radius=0.74, height=high + 0.5, at=wheel(phi, r + high / 2, x), role=role, sides=6, turn=0, rot=tilt(phi, lean))


def armadillo():
    # Tatou de basalte (Légendaire) : une petite boule de roche sur pattes ; longue frimousse pêche, grandes oreilles.
    # Élément fantastique : sa carapace est en orgues de basalte (colonnes à six côtés) et la lave brille dans les joints.
    # Pour se rouler en boule, la tête, les pattes et la queue rentrent dans le corps, et les deux boucliers (Front, Rear)
    # tournent autour du centre de la boule jusqu'à se fermer dessous
    m = new("BasaltArmadillo", **ARMADILLO)
    hub = ARMADILLO_HUB
    # Coeur : un tambour de lave, qu'on ne voit que par les joints
    m.prism("BodyGlowA__core", radius=2.5, height=4.7, at=hub, role="lava", sides=16, rot=(0, 90, 0))
    # Bandes du milieu, puis bandes cachées sous les boucliers, qu'on découvre quand il se ferme ; ventre clair
    for k, phi in enumerate((-27, -9, 9, 27)):
        band_plates(m, f"Body__band{k}", phi, 18, ARMADILLO_R, "light" if k % 2 else "basalt")
    for k, phi in enumerate((-46, -66, -86, -106)):
        band_plates(m, f"Body__fore{k}", phi, 20, ARMADILLO_R - 0.28, "dark" if k % 2 else "basalt", half=2.75)
    for k, phi in enumerate((46, 66, 86, 106)):
        band_plates(m, f"Body__aft{k}", phi, 20, ARMADILLO_R - 0.28, "dark" if k % 2 else "basalt", half=2.75)
    for k, phi in enumerate((-129, -154, 180, 154, 129)):
        band_plates(m, f"Body__belly{k}", phi, 26, ARMADILLO_R - 0.3, "skin", half=2.75, gap=0.0)
    for side, s in (("L", 1), ("R", -1)):
        # Moyeu : un petit orgue sur chaque flanc, cerclé de lave
        m.prism(f"BodyGlowA__ring{side}", radius=1.0, height=0.5, at=(s * 3.2, hub[1], hub[2]), role="lava", sides=6, rot=(0, 90, 0))
        m.prism(f"Body__hub{side}", radius=0.78, height=0.7, at=(s * 3.3, hub[1], hub[2]), role="light", sides=6, rot=(0, 90, 0))
    # Boucliers
    front = [(-44, 0, 0.5, "light"), (-44, 2.5, 0.35, "basalt"), (-44, -2.5, 0.45, "dark"), (-56, 1.25, 0.75, "basalt"), (-56, -1.25, 0.55, "light"),
             (-68, 0, 0.85, "dark"), (-68, 2.5, 0.5, "light"), (-68, -2.5, 0.35, "basalt"), (-79, 1.25, 0.4, "light"), (-79, -1.25, 0.55, "basalt")]
    rear = [(44, 0, 0.45, "dark"), (44, 2.5, 0.45, "light"), (44, -2.5, 0.35, "basalt"), (56, 1.25, 0.6, "light"), (56, -1.25, 0.8, "basalt"),
            (68, 0, 0.9, "light"), (68, 2.5, 0.4, "basalt"), (68, -2.5, 0.5, "dark"), (80, 1.25, 0.6, "dark"), (80, -1.25, 0.45, "light"), (91, 0, 0.35, "basalt")]
    basalt_shield(m, "Front", -84, -36, front)
    basalt_shield(m, "Rear", 36, 98, rear)
    # Tête : petite, front bombé, long museau fin qui plonge, casque d'orgues jusqu'aux sourcils
    cz = 3.55
    m.box("Head__neck", size=(2.5, 1.9, 2.1), at=(0, -3.2, cz - 0.1), role="skin", chamfer=0.55)
    m.box("Head__main", size=(3.3, 2.7, 2.7), at=(0, -4.5, cz), role="skin", chamfer=0.9)
    m.beam("Head__snout", start=(0, -5.2, cz - 0.3), end=(0, -7.6, cz - 1.15), role="skin", width=2.0, depth=1.75, taper=0.62, chamfer=0.4)
    m.beam("Head__muzzle", start=(0, -7.3, cz - 1.05), end=(0, -8.5, cz - 1.42), role="pale", width=1.3, depth=1.15, taper=0.8, chamfer=0.3)
    m.box("Head__nose", size=(0.75, 0.45, 0.5), at=(0, -8.6, cz - 1.22), role="nose", chamfer=0.16)
    m.box("Head__throat", size=(2.2, 2.4, 0.5), at=(0, -4.5, cz - 1.25), role="pale", chamfer=0.2)
    eyes(m, 1.12, -5.75, cz + 0.2, 0.85, 1.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.5, 0.3, 0.42), at=(s * 1.28, -5.72, cz - 0.72), role="blush", chamfer=0.1)
        m.beam(f"Head__smile{side}", start=(s * 0.57, -8.1, cz - 1.5), end=(s * 0.7, -7.35, cz - 1.12), role="nose", width=0.12, depth=0.14)
    m.box("HeadGlowA__cap", size=(3.0, 2.6, 0.5), at=(0, -4.55, cz + 1.28), role="lava", chamfer=0.12)
    for k, (x, y, high, role) in enumerate(((0.68, -5.45, 0.4, "light"), (-0.68, -5.45, 0.3, "basalt"), (0, -4.35, 0.75, "basalt"), (1.3, -4.3, 0.4, "dark"), (-1.3, -4.3, 0.5, "light"))):
        m.prism(f"Head__cap{k}", radius=0.74, height=high + 0.5, at=(x, y, cz + 1.3 + high / 2), role=role, sides=6)
    for side, s in (("L", 1), ("R", -1)):
        # Oreilles : longues feuilles étroites, dressées derrière le casque
        m.box(f"Ear{side}__main", size=(1.15, 0.5, 2.7), at=(s * 1.15, -3.45, cz + 2.4), role="skin", chamfer=0.25, rot=(0, s * 16, 0))
        m.box(f"Ear{side}__inner", size=(0.62, 0.2, 1.9), at=(s * 1.15, -3.72, cz + 2.4), role="nose", chamfer=0.09, rot=(0, s * 16, 0))
    # Pattes courtes, trois grosses griffes
    for leg, y in (("F", -1.6), ("B", 2.5)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Leg{leg}{side}__main", size=(1.6, 1.7, 2.3), at=(s * 1.8, y, 1.15), role="skin", chamfer=0.45)
            m.prism(f"Leg{leg}{side}__guard", radius=0.62, height=0.4, at=(s * 2.6, y, 1.25), role="dark", sides=6, rot=(0, 90, 0))
            for k in (-1, 0, 1):
                m.box(f"Leg{leg}{side}__claw{k + 1}", size=(0.42, 0.85, 0.5), at=(s * 1.8 + k * 0.5, y - 0.95, 0.27), role="claw", chamfer=0.12)
    # Queue : anneaux de roche qui s'emboîtent, joints de lave
    line = ((3.2, 3.1, 1.7), (4.3, 2.75, 1.5), (5.4, 2.35, 1.25), (6.5, 2.05, 1.0), (7.5, 1.95, 0.75), (8.5, 2.1, 0.4))
    for k, (a, b) in enumerate(zip(line, line[1:])):
        piece = "Tail" if k < 2 else "TailTip"
        m.beam(f"{piece}__ring{k}", start=(0, a[0] + 0.08, a[1]), end=(0, b[0] - 0.08, b[1]), role=("basalt", "light", "dark")[k % 3], width=a[2], depth=a[2], taper=b[2] / a[2] * 1.08, chamfer=a[2] * 0.2)
        if k:
            m.beam(f"{piece}GlowA__joint{k}", start=(0, a[0] - 0.22, a[1]), end=(0, a[0] + 0.22, a[1]), role="lava", width=a[2] * 0.86, depth=a[2] * 0.86, chamfer=a[2] * 0.16)
    return m


def bat_edge():
    # Bord brûlé de l'aile : des festons creusés entre les bouts des doigts, découpés en petits segments
    ends = (*BAT_FINGERS, BAT_ROOT)
    line = []
    for (x0, z0), (x1, z1) in zip(ends, ends[1:]):
        mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
        cx, cz = mx + (BAT_WRIST[0] - mx) * 0.62, mz + (BAT_WRIST[1] - mz) * 0.62
        for k in range(12):
            t = k / 12
            line.append(((1 - t) ** 2 * x0 + 2 * t * (1 - t) * cx + t * t * x1, (1 - t) ** 2 * z0 + 2 * t * (1 - t) * cz + t * t * z1))
    return line + [BAT_ROOT]


def bat_wing(m, side, s, at):
    # Membrane en petites briques : prune au milieu, noircie puis rougeoyante au bord, comme du papier qui brûle
    edge = bat_edge()
    shape = [(1.2, 0.2), BAT_WRIST, *edge]
    c = BAT_CELL
    lean = math.radians(BAT_LEAN)

    def place(x, z, out=0.0):
        # Du plan de l'aile au modèle ; `out` = devant la membrane
        return (s * x, at[1] - z * math.sin(lean) - out * math.cos(lean), at[2] + z * math.cos(lean) - out * math.sin(lean))

    def inside(x, z):
        hit = False
        for (x0, z0), (x1, z1) in zip(shape, shape[1:] + shape[:1]):
            if (z0 > z) != (z1 > z) and x < (x1 - x0) * (z - z0) / (z1 - z0) + x0:
                hit = not hit
        return hit

    def role(x, z):
        if not inside(x, z):
            return None
        far = min(math.dist((x, z), p) for p in edge)
        for hx, hz, r in BAT_HOLES[side]:
            far = min(far, math.dist((x, z), (hx, hz)) - r)
        if far < 0:
            return None
        # Irrégulier : la braise avance plus ou moins loin dans la membrane
        far += 0.28 * math.sin(x * 2.9 + (1 if s > 0 else 4)) + 0.22 * math.sin(z * 3.7 + x * 1.3)
        return "glow" if far < 0.5 else "ember" if far < 0.95 else "char" if far < 1.55 else "wing"

    for j in range(-12, 9):
        z = (j + 0.5) * c
        run = None
        for i in range(2, 25):
            x = (i + 0.5) * c
            now = role(x, z) if i < 24 else None
            piece = f"Wing{side}" if x < BAT_WRIST[0] else f"WingTip{side}"
            if run and (now != run[0] or piece != run[1]):
                long = (i - run[2]) * c
                name = run[1] + ("GlowA" if run[0] == "glow" else "")
                m.box(f"{name}__skin{j + 12}_{run[2]}", size=(long + 0.04, {"glow": 0.5, "ember": 0.42}.get(run[0], 0.34), c + 0.04), at=place((run[2] + i) / 2 * c, z), role=run[0], rot=(BAT_LEAN, 0, 0))
                run = None
            if now and not run:
                run = (now, piece, i)
    # Bras velu, poignet et son pouce griffu, trois longs doigts qui tendent la membrane
    m.beam(f"Wing{side}__arm", start=place(0.8, 0.0), end=place(*BAT_WRIST), role="fur", width=1.15, depth=1.1, taper=0.72, chamfer=0.3)
    m.box(f"WingTip{side}__wrist", size=(1.15, 1.1, 1.15), at=place(*BAT_WRIST), role="dark", chamfer=0.3, rot=(BAT_LEAN, 0, 0))
    m.beam(f"WingTip{side}__thumb", start=place(BAT_WRIST[0], BAT_WRIST[1] + 0.3), end=place(BAT_WRIST[0] + 0.35, BAT_WRIST[1] + 1.5, 0.35), role="claw", width=0.55, depth=0.55, taper=0.3, chamfer=0.1)
    for k, (x, z) in enumerate(BAT_FINGERS):
        mid = ((BAT_WRIST[0] + x) / 2 + (0.5 if k < 2 else 0.15), (BAT_WRIST[1] + z) / 2 + (0.5 if k == 0 else 0.2))
        piece = f"WingTip{side}"
        m.beam(f"{piece}__bone{k}a", start=place(*BAT_WRIST), end=place(*mid), role="dark", width=0.62, depth=0.72, taper=0.85, chamfer=0.14)
        m.beam(f"{piece}__bone{k}b", start=place(*mid), end=place(x, z), role="dark", width=0.54, depth=0.64, taper=0.5, chamfer=0.12)


def bat():
    # Chauve-souris de cendres (Mythique) : une boule de fourrure gris cendre, oreilles immenses, gros yeux, deux petits
    # crocs. Élément fantastique : elle se consume sans fin comme une feuille de papier, le bord de ses ailes et la
    # pointe de ses oreilles rougeoient, avec des trous brûlés dans la membrane
    m = new("AshBat", **BAT)
    # Petit corps rond, ventre clair
    m.box("Body__main", size=(4.4, 3.9, 3.9), at=(0, 0.3, 3.2), role="fur", chamfer=1.35)
    m.box("Body__side", size=(4.9, 3.0, 2.2), at=(0, 0.3, 3.1), role="fur", chamfer=0.9)
    m.box("Body__belly", size=(2.7, 0.8, 2.5), at=(0, -1.5, 2.75), role="light", chamfer=0.39)
    m.beam("Tail__main", start=(0, 1.7, 1.9), end=(0, 3.5, 1.2), role="dark", width=1.3, depth=1.0, taper=0.4, chamfer=0.25)
    # Tête : large et ronde, posée sur une collerette de poils clairs en pointes
    cz = 6.9
    m.box("Head__main", size=(6.2, 4.7, 4.3), at=(0, -0.5, cz), role="fur", chamfer=1.45)
    m.box("Head__wide", size=(6.8, 3.4, 2.7), at=(0, -0.4, cz - 0.3), role="fur", chamfer=1.05)
    for k in range(10):
        t = math.radians(-90 + (k - 4.5) * 32)
        x, y = math.cos(t), math.sin(t)
        drop = 0.35 * (k % 2)
        m.beam(f"Head__ruff{k}", start=(x * 1.7, 0.1 + y * 1.5, cz - 1.5), end=(x * 3.0, 0.1 + y * 2.75, cz - 2.9 - drop), role="light", width=1.6, depth=1.6, taper=0.22, chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        for k, (z, long) in enumerate(((-0.15, 1.2), (-1.05, 0.9))):
            m.beam(f"Head__tuft{side}{k}", start=(s * 2.7, -1.0, cz + z), end=(s * (3.3 + long * 0.75), -0.8, cz + z + 0.15 - 0.45 * k), role="light", width=1.2, depth=1.0, taper=0.25, chamfer=0.2)
        m.box(f"Head__cheek{side}", size=(0.8, 0.3, 0.5), at=(s * 2.05, -2.84, cz - 0.95), role="blush", chamfer=0.12)
        m.box(f"Head__brow{side}", size=(1.1, 0.35, 0.42), at=(s * 1.5, -2.75, cz + 1.5), role="dark", chamfer=0.12, rot=(0, -s * 12, 0))
        # Crocs
        m.beam(f"Head__fang{side}", start=(s * 0.6, -3.45, cz - 1.25), end=(s * 0.56, -3.45, cz - 2.1), role="claw", width=0.46, depth=0.36, taper=0.35)
        # Oreilles immenses, en grandes feuilles triangulaires tournées vers l'avant ; leur pointe se consume
        base, way = (s * 1.95, -0.5, cz + 1.3), (s * 0.45, 0.06, 0.89)
        at = [tuple(b + w * h for b, w in zip(base, way)) for h in (0, 1.5, 3.3, 3.8, 4.25, 4.9)]
        m.beam(f"Ear{side}__low", start=at[0], end=at[1], role="fur", width=2.9, depth=0.9, taper=1.12, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__mid", start=at[1], end=at[2], role="fur", width=3.25, depth=0.9, taper=0.5, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__char", start=at[2], end=at[3], role="char", width=1.66, depth=0.86, taper=0.78, chamfer=0.18, roll=90)
        m.beam(f"Ear{side}__ember", start=at[3], end=at[4], role="ember", width=1.3, depth=0.82, taper=0.7, chamfer=0.14, roll=90)
        m.beam(f"Ear{side}GlowA__tip", start=at[4], end=at[5], role="glow", width=0.92, depth=0.76, taper=0.25, chamfer=0.1, roll=90)
        inner = [(x, y - 0.42, z) for x, y, z in at]
        m.beam(f"Ear{side}__inA", start=inner[0], end=inner[1], role="inner", width=1.75, depth=0.34, taper=1.12, roll=90)
        m.beam(f"Ear{side}__inB", start=inner[1], end=tuple(p * 0.15 + q * 0.85 for p, q in zip(inner[1], inner[2])), role="inner", width=1.96, depth=0.34, taper=0.4, roll=90)
    # Épi sur le front
    for k, (x, high) in enumerate(((-0.75, 0.9), (0, 1.5), (0.75, 1.0))):
        m.beam(f"Head__tip{k}", start=(x * 0.7, -1.3, cz + 1.7), end=(x * 1.5 + 0.15, -1.9, cz + 2.0 + high), role="fur", width=1.05, depth=0.95, taper=0.22, chamfer=0.18)
    eyes(m, 1.45, -2.82, cz + 0.2, 1.35, 1.8)
    # Museau court et clair, nez rose, petite bouche
    m.box("Head__muzzle", size=(2.3, 1.0, 1.3), at=(0, -3.0, cz - 1.0), role="light", chamfer=0.38)
    m.box("Head__nose", size=(0.95, 0.4, 0.55), at=(0, -3.55, cz - 0.62), role="inner", chamfer=0.16)
    m.box("Head__mouth", size=(1.5, 0.24, 0.2), at=(0, -3.51, cz - 1.25), role="ink")
    # Pattes pendantes, trois griffes
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"LegB{side}__leg", size=(1.1, 1.1, 1.3), at=(s * 1.15, -0.1, 0.95), role="dark", chamfer=0.28)
        for k in (-1, 0, 1):
            m.box(f"LegB{side}__claw{k + 1}", size=(0.4, 0.9, 0.42), at=(s * 1.15 + k * 0.46, -0.65, 0.22), role="claw", chamfer=0.1)
        bat_wing(m, side, s, (0, 0.9, 4.85))
    return m


def ram_horn(m, side, s):
    # Corne en spirale, un tour et un quart : part du front, monte, passe derrière l'oreille, revient sous la joue et
    # finit en pointe vers l'extérieur. Tronçons de verre taillé, éclat violet sur la tranche, braise dans des joints
    n = 15
    line = []
    for k in range(n + 1):
        t = k / n
        a = math.radians(58 + 445 * t)
        r = 2.75 - 1.35 * t
        line.append(((s * (1.45 + 3.75 * t ** 0.85), -RAM_HORN[0] - r * math.cos(a), RAM_HORN[1] + r * math.sin(a)), 2.0 * (1 - t) ** 0.62 + 0.15, a))
    for k, ((p, w, a), (q, v, _b)) in enumerate(zip(line, line[1:])):
        way = [(y - x) / math.dist(p, q) for x, y in zip(p, q)]
        start = tuple(x - d * w * 0.16 for x, d in zip(p, way))
        m.beam(f"Head__horn{side}{k}", start=start, end=q, role="glass" if k % 2 else "deep", width=w * 1.06, depth=w * 1.06, taper=v / w * 0.94, chamfer=w * 0.25)
        # Reflet : une arête claire sur le dos de la corne
        if k < n - 2:
            out = (0, -math.cos(a + 0.25), math.sin(a + 0.25))
            mid = [(x + y) / 2 + d * w * 0.46 for x, y, d in zip(p, q, out)]
            half = math.dist(p, q) * 0.36
            m.beam(f"Head__shine{side}{k}", start=tuple(x - d * half for x, d in zip(mid, way)), end=tuple(x + d * half for x, d in zip(mid, way)), role="shine", width=w * 0.3, depth=w * 0.3, taper=0.8)
        if k in (3, 6, 9, 12):
            m.beam(f"HeadGlowA__joint{side}{k}", start=tuple(x - d * 0.16 for x, d in zip(p, way)), end=tuple(x + d * 0.16 for x, d in zip(p, way)), role="glow", width=w * 1.16, depth=w * 1.16, chamfer=w * 0.28)


def shard(m, name, at, high, wide, back=0.35, side=0.0, glow=None):
    # Éclat d'obsidienne planté dans la toison : un pied sombre, une arête claire, une lueur à la base
    x, y, z = at
    top = (x + side * high, y + back * high, z + high)
    m.beam(f"{name}a", start=at, end=top, role="glass", width=wide, depth=wide * 1.25, taper=0.12, chamfer=wide * 0.2)
    m.beam(f"{name}b", start=(x, y - wide * 0.5, z), end=(top[0], top[1] - wide * 0.05, top[2] - high * 0.12), role="shine", width=wide * 0.34, depth=wide * 0.5, taper=0.2)
    if glow:
        m.box(glow, size=(wide * 1.5, wide * 1.8, 0.5), at=(x, y, z + 0.28), role="glow", chamfer=0.14)


def ram():
    # Bélier d'obsidienne (Mythique) : massif de l'avant, toison en grosses boucles, visage clair et fier. Élément
    # fantastique : cornes, front et sabots en verre volcanique noir à reflets violets ; des éclats percent sa toison
    m = new("ObsidianRam", **RAM)
    m.box("Body__core", size=(5.8, 9.0, 5.0), at=(0, 0.4, 5.9), role="wool", chamfer=1.4)
    m.box("Body__belly", size=(4.0, 7.0, 0.8), at=(0, 0.4, 3.3), role="dark", chamfer=0.3)
    tones = ("wool", "light", "wool", "dark", "light", "wool", "wool", "light", "dark")
    n = 0
    for j, y in enumerate((-3.6, -2.0, -0.4, 1.2, 2.8, 4.3)):
        # Anneaux de boucles décalées ; l'avant est plus large et plus haut que la croupe
        wide, high = (3.35, 3.3, 3.1, 2.95, 2.9, 2.5)[j], (3.15, 3.05, 2.75, 2.6, 2.55, 2.1)[j]
        for i in range(8 - j % 2):
            phi = -119 + 34 * i + 17 * (j % 2)
            t = math.radians(phi)
            at = (math.sin(t) * wide, y, 5.9 + math.cos(t) * high)
            n += 1
            size = 2.0 + 0.25 * math.sin(n * 2.3)
            m.box(f"Body__curl{j}{i}", size=(size, size * 0.95, 1.3), at=at, role=tones[(n * 5 + j) % 9], chamfer=0.46, rot=(0, phi, 12 * math.sin(n * 1.7)))
    for k, (x, z) in enumerate(((0, 6.9), (1.7, 6.2), (-1.7, 6.2), (0, 5.0), (1.5, 4.4), (-1.5, 4.4), (0, 3.5))):
        # Plastron : boucles claires du poitrail ; puis la croupe
        m.box(f"Body__chest{k}", size=(2.1, 1.3, 2.0), at=(x, -4.45 - (0.25 if x == 0 else 0), z), role="light" if k in (0, 3, 4, 5) else "wool", chamfer=0.46, rot=(0, 10 * x, 0))
        if k < 6:
            m.box(f"Body__rump{k}", size=(2.1, 1.2, 2.0), at=(x * 0.95, 5.0, z + 0.2), role="wool" if k % 2 else "dark", chamfer=0.46)
    # Éclats le long du dos, les plus grands sur les épaules
    for k, (x, y, z, high, wide) in enumerate(((0.3, -1.6, 8.8, 3.3, 1.5), (-1.7, -0.6, 8.1, 2.2, 1.1), (1.6, 0.1, 8.0, 2.5, 1.2), (-0.3, 1.4, 8.4, 2.9, 1.4), (1.4, 2.8, 7.7, 1.9, 1.0), (-1.3, 3.5, 7.6, 2.0, 1.05))):
        shard(m, f"Body__shard{k}", (x, y, z), high, wide, side=x * 0.16, glow=f"BodyGlowA__vein{k}")
    # Encolure et tête : front haut, long chanfrein clair qui descend, joues rondes
    cz = 8.4
    m.box("Head__neck", size=(3.7, 2.6, 3.6), at=(0, -4.7, cz - 0.9), role="wool", chamfer=0.9, rot=(-18, 0, 0))
    m.box("Head__main", size=(3.7, 3.1, 3.7), at=(0, -6.2, cz), role="face", chamfer=0.95)
    m.beam("Head__bridge", start=(0, -7.1, cz - 0.2), end=(0, -8.9, cz - 1.6), role="face", width=2.5, depth=2.3, taper=0.86, chamfer=0.6)
    m.box("Head__muzzle", size=(2.45, 1.5, 1.6), at=(0, -8.9, cz - 1.75), role="pale", chamfer=0.5)
    m.box("Head__nose", size=(1.15, 0.4, 0.55), at=(0, -9.65, cz - 1.4), role="nose", chamfer=0.17)
    m.box("Head__mouth", size=(1.3, 0.24, 0.2), at=(0, -9.62, cz - 2.1), role="nose")
    eyes(m, 1.32, -7.62, cz + 0.25, 0.95, 1.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.25, 0.4, 0.42), at=(s * 1.3, -7.7, cz + 1.2), role="dark", chamfer=0.13, rot=(0, -s * 16, 0))
        m.box(f"Head__cheek{side}", size=(0.3, 0.75, 0.5), at=(s * 1.83, -6.9, cz - 0.75), role="blush", chamfer=0.1)
        # Oreille sous la corne, tombante
        m.beam(f"Ear{side}__main", start=(s * 1.7, -5.7, cz + 0.2), end=(s * 3.5, -5.9, cz - 0.9), role="face", width=1.1, depth=0.6, taper=0.6, chamfer=0.2)
        ram_horn(m, side, s)
    # Toupet bouclé et diadème de verre entre les cornes
    for k, (x, y, z) in enumerate(((0, -6.4, 2.25), (0.95, -5.6, 2.2), (-0.95, -5.6, 2.2), (0, -4.8, 2.1))):
        m.box(f"Head__tuft{k}", size=(1.6, 1.5, 1.2), at=(x, y, cz + z), role=("light", "wool", "wool", "dark")[k], chamfer=0.42)
    m.prism("Head__gem", radius=0.72, height=0.6, at=(0, -7.75, cz + 1.75), role="glass", sides=6, rot=(90, 0, 0))
    m.prism("HeadGlowA__gem", radius=0.42, height=0.6, at=(0, -7.9, cz + 1.75), role="glow", sides=6, rot=(90, 0, 0))
    # Pattes solides : culotte de laine, canon clair, sabot de verre fendu
    for leg, y in (("F", -2.6), ("B", 3.3)):
        for side, s in (("L", 1), ("R", -1)):
            x = s * 1.85
            m.box(f"Leg{leg}{side}__top", size=(2.3, 2.5, 2.0), at=(x, y, 3.45), role="dark" if leg == "B" else "wool", chamfer=0.6)
            m.box(f"Leg{leg}{side}__cuff", size=(2.0, 2.0, 0.9), at=(x, y, 2.45), role="light", chamfer=0.34)
            m.box(f"Leg{leg}{side}__shank", size=(1.35, 1.35, 2.0), at=(x, y, 1.6), role="face", chamfer=0.34)
            for k in (-1, 1):
                m.box(f"Leg{leg}{side}__hoof{k + 1}", size=(0.82, 1.75, 1.0), at=(x + k * 0.44, y - 0.12, 0.5), role="glass", chamfer=0.2)
            m.box(f"Leg{leg}{side}GlowA__band", size=(1.5, 1.5, 0.26), at=(x, y, 1.08), role="glow", chamfer=0.08)
    m.box("Tail__main", size=(1.5, 1.6, 1.5), at=(0, 5.9, 6.6), role="light", chamfer=0.46, rot=(-20, 0, 0))
    m.box("Tail__tip", size=(1.1, 1.1, 1.1), at=(0, 6.6, 6.1), role="wool", chamfer=0.36)
    return m


def cone_radius(z):
    for (z0, r0), (z1, r1) in zip(CRAB_CONE, CRAB_CONE[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * max(0, z - z0) / (z1 - z0)
    return CRAB_CONE[-1][1]


def cone(deg, z, out=0.0):
    # Point du flanc du volcan : `deg` = -90 devant, 0 à sa gauche ; `out` = décalé vers l'extérieur
    a, r = math.radians(deg), cone_radius(z) + out
    return (math.cos(a) * r, 1.9 + 0.13 * (z - 2) + math.sin(a) * r, z)


def cone_rot(deg, z, roll=0.0):
    # Angles d'une plaque couchée sur la pente, face vers l'extérieur
    lean = math.degrees(math.atan2(cone_radius(z - 0.4) - cone_radius(z + 0.4), 0.8))
    return (-lean, roll, deg + 90)


def volcano(m):
    # Coquille : un cœur sombre, et des dalles de roche posées en spirale du pied au cratère, comme les tours d'une
    # vraie coquille ; une fine veine de lave brille dans le joint de la spirale
    for k, ((z0, r0), (z1, r1)) in enumerate(zip(CRAB_CONE, CRAB_CONE[1:])):
        mid = cone(0, (z0 + z1) / 2)
        m.prism(f"Body__core{k}", radius=r0 - 0.15, height=z1 - z0, at=(0, mid[1], (z0 + z1) / 2), role="hole", sides=12, taper=(r1 - 0.15) / (r0 - 0.15))
    m.prism("Body__floor", radius=4.5, height=0.7, at=(0, 1.9, 1.9), role="deep", sides=12)
    z, deg, n, rise = 2.75, -50.0, 0, 1.72
    tones = ("rock", "pale", "rock", "deep", "rock", "rock", "pale", "deep", "rock")
    while z < 10.7:
        wide = min(2.5, 0.62 * cone_radius(z) + 0.5)
        step = math.degrees(wide / cone_radius(z))
        front = abs((deg + 90 + 180) % 360 - 180)
        # L'ouverture reste libre devant
        if not (front < 44 and z < 5.3):
            thick = 1.0 + 0.3 * math.sin(n * 1.9)
            m.box(f"Body__slab{n}", size=(wide * 1.07, thick, rise - 0.12), at=cone(deg, z, 0.08 * math.sin(n * 2.7)), role=tones[(n * 4) % 9], chamfer=0.2, rot=cone_rot(deg, z, -4))
            if 3.4 < z < 9.6 and n % 5 not in (1, 2):
                a, b = (cone(deg + d * step, z + rise * (0.5 + d * step / 360), 0.38) for d in (-0.52, 0.52))
                m.beam(f"BodyGlowA__vein{n}", start=a, end=b, role="lava", width=0.4, depth=0.3)
        deg += step
        z += rise * step / 360
        n += 1
    # Cratère : couronne de rochers inégaux autour d'un lac de lave
    m.prism("BodyGlowA__lake", radius=1.75, height=0.5, at=(0, cone(0, 11.2)[1], 11.3), role="lava", sides=12)
    for k in range(10):
        deg = 36 * k + 12
        high = (1.9, 1.3, 2.2, 1.5, 1.1, 2.0, 1.4, 1.7, 1.2, 1.6)[k]
        x, y, _z = cone(deg, 11.2, 0.1)
        m.box(f"Body__rim{k}", size=(1.35, 0.95, high), at=(x, y, 10.7 + high / 2), role=("pale", "rock", "pale", "deep", "rock")[k % 5], taper=(0.72, 0.7), chamfer=0.16, rot=(8, 0, deg + 90))
    # Coulées : elles débordent du cratère et descendent la pente, une grosse goutte au bout
    for k, (deg, low, wide) in enumerate(((-74, 6.5, 0.9), (-118, 8.6, 0.6), (-8, 7.6, 0.7), (64, 5.4, 0.85), (140, 8.4, 0.6), (196, 6.4, 0.8))):
        line = [cone(deg, 11.75, -0.15)] + [cone(deg + 4 * math.sin(j * 1.8 + k), q, 0.52) for j, q in enumerate([10.9 - i * 1.5 for i in range(9)]) if q > low] + [cone(deg, low, 0.55)]
        for j, (a, b) in enumerate(zip(line, line[1:])):
            m.beam(f"BodyGlowA__flow{k}{j}", start=a, end=b, role="lava", width=wide, depth=0.5, chamfer=0.14)
        m.box(f"BodyGlowA__drop{k}", size=(wide * 1.45, 0.75, wide * 1.5), at=line[-1], role="lava", chamfer=0.26, rot=cone_rot(deg, low))
    # Petites cheminées accrochées aux flancs, comme des balanes
    for k, (deg, z, size) in enumerate(((-38, 8.0, 0.8), (8, 4.2, 1.15), (20, 6.2, 0.75), (70, 7.4, 0.9), (135, 4.0, 1.1), (185, 5.0, 1.0), (-140, 6.8, 0.85))):
        a = cone(deg, z, 0.1)
        b = cone(deg, z, 1.35 * size)
        b = (b[0], b[1], b[2] + 1.15 * size)
        way = [(q - p) / math.dist(a, b) for p, q in zip(a, b)]
        m.beam(f"Body__vent{k}", start=a, end=b, role="deep" if k % 2 else "pale", width=1.7 * size, depth=1.7 * size, taper=0.58, chamfer=0.4 * size)
        m.beam(f"BodyGlowA__vent{k}", start=tuple(q - d * 0.2 for q, d in zip(b, way)), end=tuple(q + d * 0.12 for q, d in zip(b, way)), role="lava", width=0.62 * size, depth=0.62 * size)
    # Ouverture : fond sombre et arche de pierres claires
    m.box("Body__hole", size=(5.4, 1.2, 3.6), at=(0, -1.2, 3.7), role="hole", chamfer=0.5)
    for k in range(9):
        a = math.radians(-12 + 25.5 * k)
        m.box(f"Body__arch{k}", size=(1.5, 1.7, 1.15), at=(3.25 * math.cos(a), -2.35 + 0.35 * math.sin(a), 3.15 + 2.75 * math.sin(a)), role=("pale", "rock")[k % 2], chamfer=0.24, rot=(0, 90 - math.degrees(a), 0))


def claw(m, side, s, size):
    # Pince dressée devant lui : bras, grosse paume bombée, doigt fixe dehors, doigt mobile dedans (Pincer)
    elbow, wrist = (s * 4.7, -4.9, 3.0), (s * 4.75, -6.2, 4.0)
    m.beam(f"Arm{side}__upper", start=(s * 1.9, -3.5, 2.7), end=elbow, role="dark", width=1.5, depth=1.5, taper=0.95, chamfer=0.35)
    m.box(f"Arm{side}__elbow", size=(1.7, 1.7, 1.7), at=elbow, role="red", chamfer=0.45)
    q = size
    up = (wrist[0] - s * 0.1 * q, wrist[1] - 0.7 * q, wrist[2] + 2.5 * q)
    m.beam(f"Forearm{side}__wrist", start=elbow, end=(wrist[0], wrist[1], wrist[2] + 0.3), role="light", width=1.3 * q, depth=1.3 * q, chamfer=0.3)
    m.box(f"Forearm{side}__palm", size=(3.3 * q, 2.3 * q, 2.9 * q), at=(wrist[0], wrist[1] - 0.45 * q, wrist[2] + 1.5 * q), role="red", taper=(1.12, 0.95), chamfer=0.7 * q, rot=(14, 0, 0))
    for k, (dx, dz) in enumerate(((0.75, 1.0), (-0.6, 1.5), (0.35, 2.1), (-0.8, 0.65))):
        m.box(f"Forearm{side}__wart{k}", size=(0.6 * q, 0.5, 0.6 * q), at=(wrist[0] + s * dx * q, wrist[1] - 1.5 * q - 0.08 * dz, wrist[2] + dz * q), role="light", chamfer=0.14, rot=(14, 0, 0))
    out = (up[0] + s * 1.0 * q, up[1], up[2] + 0.2)
    m.beam(f"Forearm{side}__fingerA", start=out, end=(out[0] + s * 0.55 * q, out[1] - 0.35 * q, out[2] + 1.8 * q), role="red", width=1.65 * q, depth=1.7 * q, taper=0.8, chamfer=0.35 * q)
    m.beam(f"Forearm{side}__fingerB", start=(out[0] + s * 0.5 * q, out[1] - 0.32 * q, out[2] + 1.55 * q), end=(out[0] - s * 0.5 * q, out[1] - 0.8 * q, out[2] + 3.3 * q), role="tip", width=1.3 * q, depth=1.35 * q, taper=0.3, chamfer=0.25 * q)
    hinge = (up[0] - s * 0.95 * q, up[1], up[2] + 0.1)
    m.beam(f"Pincer{side}__a", start=hinge, end=(hinge[0] - s * 0.65 * q, hinge[1] - 0.3 * q, hinge[2] + 1.4 * q), role="light", width=1.25 * q, depth=1.4 * q, taper=0.85, chamfer=0.3 * q)
    m.beam(f"Pincer{side}__b", start=(hinge[0] - s * 0.6 * q, hinge[1] - 0.28 * q, hinge[2] + 1.2 * q), end=(hinge[0] + s * 0.2 * q, hinge[1] - 0.65 * q, hinge[2] + 2.75 * q), role="tip", width=1.0 * q, depth=1.1 * q, taper=0.3, chamfer=0.22 * q)
    for k in range(3):
        # Dents de la pince, entre les deux doigts
        m.box(f"Forearm{side}__tooth{k}", size=(0.45 * q, 0.6 * q, 0.42 * q), at=(out[0] - s * (0.62 - 0.12 * k) * q, out[1] - (0.1 + 0.2 * k) * q, out[2] + (0.35 + 0.6 * k) * q), role="tip", chamfer=0.1 * q)


def crab():
    # Bernard-l'ermite volcan (Exotique) : petit crabe rouge vif, une pince énorme, des yeux sur tiges, l'air décidé.
    # Élément fantastique : sa coquille est un vrai volcan, roche en spirale et lave rose, qui fume sans arrêt.
    # La gerbe (Plume) et les bombes (Bomb1 à Bomb4) sont cachées dans le cône : elles sortent pendant l'éruption
    m = new("VolcanoCrab", **CRAB)
    volcano(m)
    # Corps : il sort de l'arche ; carapace bombée, plastron clair
    m.box("Head__thorax", size=(5.0, 4.6, 2.9), at=(0, -3.4, 3.1), role="red", chamfer=0.9)
    m.box("Head__front", size=(4.4, 1.6, 2.3), at=(0, -5.5, 3.2), role="red", chamfer=0.65)
    m.box("Head__bib", size=(3.5, 2.6, 0.9), at=(0, -4.9, 1.85), role="cream", chamfer=0.3)
    for k, (x, w) in enumerate(((0, 1.5), (1.45, 1.2), (-1.45, 1.2))):
        m.box(f"Head__plate{k}", size=(w, 1.9, 0.5), at=(x, -4.3 + abs(x) * 0.15, 4.6 - abs(x) * 0.1), role="light" if k == 0 else "dark", chamfer=0.16, rot=(0, x * 6, 0))
    # Visage : sourire en coin, joues, deux petites mandibules
    y = -6.3
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.75, 0.25, 0.5), at=(s * 1.5, y - 0.02, 3.0), role="blush", chamfer=0.1)
        m.beam(f"Head__jaw{side}", start=(s * 0.95, y + 0.1, 2.3), end=(s * 0.3, y - 0.55, 1.75), role="light", width=0.6, depth=0.6, taper=0.6, chamfer=0.14)
        m.beam(f"Head__smile{side}", start=(0, y - 0.08, 2.85), end=(s * 0.62, y - 0.02, 3.12), role="ink", width=0.16, depth=0.2)
        # Antennes : longues, souples, rejetées sur les côtés
        a, b, c = (s * 0.14, -5.7, 4.4), (s * 0.3, -6.5, 7.4), (s * 1.7, -7.4, 9.0)
        m.beam(f"Head__feelerA{side}", start=a, end=b, role="dark", width=0.34, depth=0.34, taper=0.8)
        m.beam(f"Head__feelerB{side}", start=b, end=c, role="light", width=0.27, depth=0.27, taper=0.5)
        # Yeux sur tiges : gros, sourcil penché
        e = (s * 1.15, -5.75, 6.15)
        m.beam(f"Stalk{side}__stem", start=(s * 0.85, -5.1, 4.1), end=(e[0], e[1] + 0.15, e[2] - 0.5), role="light", width=0.8, depth=0.8, chamfer=0.2)
        m.box(f"Stalk{side}__ball", size=(1.7, 1.45, 1.85), at=e, role="red", chamfer=0.45)
        m.box(f"Stalk{side}__eye", size=(1.15, 0.35, 1.35), at=(e[0], e[1] - 0.68, e[2] - 0.08), role="ink", chamfer=0.14)
        m.box(f"Stalk{side}__shine", size=(0.46, 0.2, 0.46), at=(e[0] - 0.2, e[1] - 0.83, e[2] + 0.26), role="white")
        m.box(f"Stalk{side}__lid", size=(1.75, 0.6, 0.5), at=(e[0], e[1] - 0.6, e[2] + 0.72), role="dark", chamfer=0.15, rot=(0, -s * 14, 0))
        claw(m, side, s, 1.0 if s > 0 else 0.7)
        # Pattes : deux paires en arc, genou haut, bout clair et pointu
        for leg, (hip, knee, foot) in (("F", ((2.1, -3.1, 2.5), (5.1, -2.9, 4.0), (6.1, -3.5, 0))), ("B", ((2.7, -1.2, 2.2), (5.6, 0.2, 3.6), (6.4, 0.7, 0)))):
            hip, knee, foot = ((s * v[0], v[1], v[2]) for v in (hip, knee, foot))
            shin = tuple(p + (q - p) * 0.6 for p, q in zip(knee, foot))
            m.beam(f"Leg{leg}{side}__thigh", start=hip, end=knee, role="red", width=1.35, depth=1.5, taper=0.85, chamfer=0.35)
            m.box(f"Leg{leg}{side}__knee", size=(1.45, 1.45, 1.4), at=knee, role="light", chamfer=0.4)
            m.beam(f"Leg{leg}{side}__shin", start=knee, end=shin, role="red", width=1.15, depth=1.2, taper=0.82, chamfer=0.28)
            m.beam(f"Leg{leg}{side}__toe", start=(shin[0], shin[1], shin[2] + 0.1), end=foot, role="cream", width=0.9, depth=0.95, taper=0.42, chamfer=0.2)
    # Fumée : trois bouffées empilées qui dérivent vers l'arrière
    for n, (x, y, z, size) in enumerate(((0, 3.1, 12.5, 1.5), (0.35, 3.7, 14.1, 1.2), (-0.1, 4.6, 15.4, 0.85)), 1):
        for k, (dx, dy, dz, q) in enumerate(((0, 0, 0, 1), (0.75, 0.2, 0.25, 0.72), (-0.72, -0.1, 0.1, 0.78), (0.1, -0.6, 0.4, 0.66), (-0.1, 0.65, 0.15, 0.7))):
            m.box(f"Puff{n}__{k}", size=(1.6 * size * q,) * 3, at=(x + dx * size, y + dy * size, z + dz * size), role="puff" if k in (1, 3) or n == 3 else "smoke", chamfer=0.45 * size * q, rot=(0, 0, 20 * k + 15 * n))
    # Éruption, cachée dans le cône
    a, b = (0, 2.45, 5.2), (0, 2.85, 10.2)
    m.prism("Plume__root", radius=0.9, height=0.4, at=(0, 2.45, 5.0), role="deep", sides=8)
    m.beam("PlumeGlowA__jet", start=a, end=b, role="lava", width=2.1, depth=2.1, taper=0.9, chamfer=0.5)
    for k in range(6):
        t = math.radians(60 * k + 30)
        low, high = 7.6 + 0.5 * (k % 2), 10.1 + 0.8 * (k % 3) / 2
        m.beam(f"PlumeGlowA__spray{k}", start=(0.5 * math.cos(t), 2.7 + 0.5 * math.sin(t), low), end=(1.5 * math.cos(t), 2.85 + 1.5 * math.sin(t), high), role="lava", width=1.15, depth=1.15, taper=0.5, chamfer=0.25)
    for n in range(1, 5):
        t = math.radians(90 * n + 45)
        at = (1.25 * math.cos(t), 2.5 + 1.25 * math.sin(t), 6.4)
        m.box(f"Bomb{n}__rock", size=(1.5, 1.5, 1.5), at=at, role="deep", chamfer=0.4, rot=(20, 30, 10 * n))
        for k in range(3):
            # Croix de lave qui perce la roche sur ses six faces
            size = [0.8, 0.8, 0.8]
            size[k] = 1.72
            m.box(f"Bomb{n}GlowA__core{k}", size=tuple(size), at=at, role="lava", chamfer=0.12, rot=(20, 30, 10 * n))
    return m


def tongue(m, piece, name, at, out, high, wide, sweep=0.5, glow=False, roles=("deep", "blue", "azure", "ice"), cut=0.24, rise=1.0):
    # `cut` : coins coupés, en part de la largeur (0 : simple, pour les petites, nombreuses) ; `rise` : combien la pointe se redresse
    # Langue de feu (bleue par défaut), d'un seul profil : elle gonfle au pied, se couche vers l'arrière, puis sa longue pointe se redresse
    size = math.sqrt(sum(c * c for c in out))
    way = tuple(c / size for c in out)
    p = [tuple(at)]
    for along, back, up in ((0.27, 0.02, 0.0), (0.24, 0.3, 0.0), (0.12, 0.42, 0.14), (0.02, 0.16, 0.34)):
        p.append(tuple(c + (w * along + e) * high for c, w, e in zip(p[-1], way, (0, back * sweep, up * rise))))
    for k, (role, (w, end)) in enumerate(zip(roles, ((0.8, 1.0), (1.0, 0.8), (0.8, 0.46), (0.46, 0.06)))):
        a, b = p[k], p[k + 1]
        start = tuple(u - (v - u) * (0.1 if k else 0) for u, v in zip(a, b))
        tip = glow and k == 3
        m.beam(f"{piece}{'GlowA' if tip else ''}__{name}{k}", start=start, end=b, role="glow" if tip else role, width=wide * w, depth=wide * w, taper=end / w, chamfer=wide * min(w, end) * cut)


def jet(m, piece, start, end, wide, roles=("blue", "azure", "glow", "ice")):
    # Jet de feu droit, pour le souffle : il gonfle, puis s'effile en pointe claire, avec deux petites langues sur les côtés
    def at(t, x=0.0, z=0.0):
        return tuple(a + (b - a) * t + e for a, b, e in zip(start, end, (x, 0, z)))

    for k, (t, u, w, v, role) in enumerate(((0, 0.3, 0.6, 1.0, roles[0]), (0.27, 0.62, 1.0, 0.72, roles[1]), (0.59, 1, 0.72, 0.06, roles[2]))):
        m.beam(f"{piece}{'GlowA' if k == 2 else ''}__core{k}", start=at(t), end=at(u), role=role, width=wide * w, depth=wide * w, taper=v / w, chamfer=wide * min(w, v) * 0.24)
    for k, (x, z) in enumerate(((0.45, 0.2), (-0.45, -0.1), (0.05, 0.45))):
        m.beam(f"{piece}__lick{k}", start=at(0.2, x * wide * 0.4, z * wide * 0.4), end=at(0.72, x * wide, z * wide), role=roles[3], width=wide * 0.5, depth=wide * 0.5, taper=0.1, chamfer=0.08)


class Grown:
    # Le même modèle, agrandi `k` fois autour d'un point : pour grossir la tête sans recompter ses pièces
    def __init__(self, m, at, k):
        self.m, self.at, self.k = m, at, k

    def grow(self, v):
        return tuple(c + (p - c) * self.k for p, c in zip(v, self.at))

    def scaled(self, o):
        return {n: (self.grow(v) if n in ("at", "start", "end") else tuple(c * self.k for c in v) if n == "size" else v * self.k if n in ("width", "depth", "chamfer", "radius", "height") else v) for n, v in o.items()}

    def box(self, name, **o):
        self.m.box(name, **self.scaled(o))

    def beam(self, name, **o):
        self.m.beam(name, **self.scaled(o))

    def prism(self, name, **o):
        self.m.prism(name, **self.scaled(o))


class Moved(Grown):
    # Le même modèle, décalé
    def __init__(self, m, by):
        super().__init__(m, (0, 0, 0), 1)
        self.by = by

    def grow(self, v):
        return tuple(p + d for p, d in zip(v, self.by))


def tuft(m, name, at, way, long, wide, role, flat=0.55):
    # Mèche de pelage : large à la racine, en pointe
    m.beam(name, start=at, end=tuple(p + d * long for p, d in zip(at, way)), role=role, width=wide, depth=wide * flat, taper=0.28, chamfer=wide * 0.14)


def wolf_leg(m, side, s):
    # Patte avant : épaule massive, avant-bras sec, grosse patte griffue ; patte arrière : cuisse, jarret cassé
    def paw(leg, x, y):
        m.box(f"{leg}__paw", size=(2.15, 2.3, 1.1), at=(x, y, 0.62), role="dark", chamfer=0.34)
        for k in (-1, 0, 1):
            long = 0.22 if k == 0 else 0
            m.box(f"{leg}__toe{k + 1}", size=(0.78, 1.15, 0.9), at=(x + k * 0.72, y - 1.2 - long, 0.47), role="coal", chamfer=0.26)
            m.beam(f"{leg}__claw{k + 1}", start=(x + k * 0.72, y - 1.6 - long, 0.5), end=(x + k * 0.78, y - 2.45 - long, 0.08), role="claw", width=0.42, depth=0.42, taper=0.2)

    f, b = f"LegF{side}", f"LegB{side}"
    x = s * 2.05
    m.beam(f"{f}__shoulder", start=(s * 2.15, -2.0, 8.0), end=(x, -3.1, 5.0), role="coal", width=2.1, depth=3.1, taper=0.78, chamfer=0.6)
    m.beam(f"{f}__arm", start=(x, -3.0, 5.5), end=(x, -2.9, 2.2), role="coal", width=1.9, depth=2.15, taper=0.82, chamfer=0.42)
    m.beam(f"{f}__shin", start=(x, -2.9, 2.7), end=(x, -3.15, 0.8), role="dark", width=1.6, depth=1.75, taper=0.95, chamfer=0.34)
    paw(f, x, -3.4)
    for k, (z, y, long) in enumerate(((6.6, -1.3, 1.9), (5.2, -2.0, 1.7), (4.0, -2.1, 1.4))):
        tuft(m, f"{f}__fringe{k}", (x, y, z), (s * 0.12, 0.75, -0.6), long, 1.35, ("light", "coal", "dark")[k])
    m.box(f"{f}__plate", size=(0.6, 2.3, 2.7), at=(s * 3.15, -2.45, 6.8), role="light", chamfer=0.27, rot=(-38, 0, 0), taper=0.8)
    m.beam(f"{b}__thigh", start=(s * 1.8, 3.4, 7.7), end=(s * 2.0, 2.5, 4.2), role="coal", width=2.25, depth=3.5, taper=0.62, chamfer=0.6)
    m.beam(f"{b}__shank", start=(s * 2.0, 2.3, 4.8), end=(s * 2.0, 4.5, 2.9), role="coal", width=1.75, depth=2.0, taper=0.72, chamfer=0.4)
    m.beam(f"{b}__hock", start=(s * 2.0, 4.5, 3.3), end=(s * 2.0, 3.8, 0.7), role="dark", width=1.4, depth=1.5, taper=0.95, chamfer=0.3)
    paw(b, s * 2.0, 3.4)
    m.box(f"{b}__plate", size=(0.6, 2.3, 2.5), at=(s * 2.9, 3.1, 6.4), role="light", chamfer=0.27, rot=(34, 0, 0), taper=0.8)
    for k, (z, y, long) in enumerate(((6.3, 4.5, 1.9), (4.9, 3.8, 1.6))):
        tuft(m, f"{b}__fringe{k}", (s * 2.0, y, z), (s * 0.1, 0.72, -0.65), long, 1.4, ("light", "dark")[k])
    # Fentes de braise dans le pelage, et un petit feu au talon
    for leg, spots in ((f, ((3.0, -3.0, 4.5, 24), (2.92, -2.7, 3.45, -20))), (b, ((3.1, 2.7, 4.9, -22), (2.86, 3.5, 3.85, 46)))):
        for k, (gx, gy, gz, turn) in enumerate(spots):
            m.box(f"{leg}GlowA__crack{k}", size=(0.3, 0.3, 1.25), at=(s * gx, gy, gz), role="glow", rot=(turn, 0, 0))
    tongue(m, f, "fire0", (x, -2.5, 1.5), (s * 0.25, 0.8, 0.5), 2.6, 1.05, glow=True)
    tongue(m, b, "fire0", (s * 2.0, 4.2, 1.5), (s * 0.25, 0.8, 0.5), 2.6, 1.05, glow=True)


def wolf():
    # Loup des flammes bleues (Exotique) : le premier féroce du biome. Il marche tête basse, épaules hautes, gueule
    # entrouverte ; pelage charbon fendu de braise bleue ; crinière, queue et talons en feu bleu
    m = new("BlueflameWolf", **WOLF)
    # Torse : poitrail profond, ventre rentré, hanches sèches
    m.box("Body__chest", size=(4.9, 5.2, 5.2), at=(0, -2.1, 7.0), role="coal", chamfer=1.2)
    m.box("Body__waist", size=(3.6, 4.2, 3.6), at=(0, 1.0, 7.2), role="dark", chamfer=0.9)
    m.box("Body__hips", size=(4.1, 3.7, 4.0), at=(0, 3.4, 6.9), role="coal", chamfer=1.0)
    tones = ("coal", "light", "dark", "coal", "coal", "light")
    n = 0
    for j, y in enumerate((-3.5, -2.2, -0.95, 0.2, 1.3, 2.5, 3.6)):
        wide, high, mid = ((2.45, 2.6, 7.0), (2.5, 2.65, 7.0), (2.3, 2.4, 7.1), (1.95, 1.95, 7.2), (1.85, 1.85, 7.2), (2.0, 1.95, 7.05), (2.1, 2.0, 6.9))[j]
        for i in range(8):
            # Écailles de pelage couchées vers l'arrière, en quinconce, plus sombres sous le ventre
            phi = -122 + 33 * i + 14 * (j % 2)
            t = math.radians(phi)
            n += 1
            at = (math.sin(t) * wide * 0.92, y, mid + math.cos(t) * high * 0.92)
            way = (math.sin(t) * 0.3, 0.9, math.cos(t) * 0.22 - 0.12)
            tuft(m, f"Body__fur{j}{i}", at, way, 2.1 + 0.35 * math.sin(n * 2.1), 1.6, "dark" if abs(phi) > 105 else tones[(n * 5 + j) % 6], flat=0.62)
    for k, (x, z, long) in enumerate(((0, 8.6, 2.2), (1.35, 8.0, 2.0), (-1.35, 8.0, 2.0), (0.7, 6.9, 2.3), (-0.7, 6.9, 2.3), (1.7, 6.2, 1.8), (-1.7, 6.2, 1.8), (0, 5.7, 2.3))):
        # Jabot cendré, en mèches qui tombent
        tuft(m, f"Body__bib{k}", (x, -4.3, z), (x * 0.06, -0.42, -0.9), long, 1.65, "ash" if k in (0, 3, 4, 7) else "light", flat=0.6)
    for side, s in (("L", 1), ("R", -1)):
        for k, (x, y, z, turn, long) in enumerate(((1.98, 0.1, 7.5, 34, 1.9), (1.95, 0.95, 6.8, -38, 1.5), (1.98, 1.7, 7.4, 30, 1.5))):
            m.box(f"BodyGlowA__crack{side}{k}", size=(0.62, 0.32, long), at=(s * x, y, z), role="glow", rot=(turn, 0, 0))
        wolf_leg(m, side, s)
    # Encolure et tête : long crâne plat, arcades en colère, museau carré plissé, crocs
    m.beam("Head__neck", start=(0, -3.0, 8.0), end=(0, -6.4, 9.0), role="coal", width=3.9, depth=4.2, taper=0.9, chamfer=0.9)
    hy, hz = -7.1, 9.1
    body, m = m, Grown(m, (0, hy, hz), 1.16)
    m.box("Head__skull", size=(3.7, 3.2, 2.9), at=(0, hy, hz), role="coal", chamfer=0.7)
    m.box("Head__crown", size=(2.2, 2.6, 0.7), at=(0, hy - 0.1, hz + 1.5), role="light", chamfer=0.25)
    m.beam("Head__muzzle", start=(0, hy - 1.2, hz - 0.2), end=(0, hy - 4.4, hz - 0.62), role="coal", width=2.35, depth=1.7, taper=0.82, chamfer=0.36)
    m.beam("Head__bridge", start=(0, hy - 1.2, hz + 0.75), end=(0, hy - 4.2, hz + 0.1), role="light", width=1.25, depth=0.7, taper=0.8, chamfer=0.2)
    m.box("Head__nose", size=(1.15, 0.7, 0.75), at=(0, hy - 4.35, hz - 0.12), role="nose", chamfer=0.2)
    m.box("Head__palate", size=(1.75, 3.4, 0.3), at=(0, hy - 2.7, hz - 1.18), role="maw")
    for k in range(3):
        # Babines retroussées : des plis en travers du museau
        m.box(f"Head__snarl{k}", size=(1.5 - k * 0.12, 0.34, 0.3), at=(0, hy - 2.1 - k * 0.6, hz + 0.66 - k * 0.145), role="dark", chamfer=0.1, rot=(12, 0, 0))
    m.box("Jaw__main", size=(1.85, 3.9, 0.8), at=(0, hy - 2.3, hz - 2.35), role="dark", chamfer=0.28, rot=(17, 0, 0))
    m.box("Jaw__gum", size=(1.4, 3.2, 0.25), at=(0, hy - 2.35, hz - 1.95), role="maw", rot=(17, 0, 0))
    m.box("Jaw__tongue", size=(0.95, 2.9, 0.3), at=(0, hy - 2.6, hz - 1.85), role="tongue", chamfer=0.1, rot=(14, 0, 0))
    m.box("Head__gullet", size=(1.9, 1.1, 1.3), at=(0, hy - 0.7, hz - 1.55), role="maw", chamfer=0.2)
    m.box("HeadGlowA__throat", size=(1.5, 0.3, 1.1), at=(0, hy - 1.2, hz - 1.75), role="glow")
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__canine{side}", radius=0.42, height=1.5, at=(s * 0.78, hy - 3.95, hz - 1.85), role="tooth", sides=4, taper=0.08, rot=(180, 0, 0))
        m.prism(f"Jaw__canine{side}", radius=0.36, height=1.15, at=(s * 0.62, hy - 3.95, hz - 2.0), role="tooth", sides=4, taper=0.08)
        for k in range(4):
            m.prism(f"Head__tooth{side}{k}", radius=0.3, height=0.7, at=(s * 0.92, hy - 1.75 - k * 0.5, hz - 1.4), role="tooth", sides=4, taper=0.1, rot=(180, 0, 0))
            if k < 3:
                m.prism(f"Jaw__tooth{side}{k}", radius=0.26, height=0.55, at=(s * 0.72, hy - 2.0 - k * 0.55, hz - 1.9 - k * 0.14), role="tooth", sides=4, taper=0.1)
        # Œil : fente de braise dans un masque sombre, sous une arcade lourde
        m.box(f"Head__mask{side}", size=(1.55, 0.5, 1.35), at=(s * 1.12, hy - 1.52, hz + 0.28), role="mask", chamfer=0.16, rot=(0, -s * 20, s * 14))
        m.box(f"HeadGlowA__eye{side}", size=(1.2, 0.4, 0.58), at=(s * 1.16, hy - 1.68, hz + 0.2), role="glow", chamfer=0.08, rot=(0, -s * 24, s * 14))
        m.box(f"Head__brow{side}", size=(1.75, 0.95, 0.55), at=(s * 1.1, hy - 1.6, hz + 0.86), role="light", chamfer=0.18, rot=(0, -s * 26, s * 14))
        for k, (z, long, role) in enumerate(((0.0, 2.2, "light"), (-0.9, 2.0, "ash"), (-1.6, 1.6, "ash"))):
            tuft(m, f"Head__cheek{side}{k}", (s * 1.5, hy - 0.5, hz + z), (s * 0.5, 0.72, -0.35), long, 1.3, role)
        # Oreille dressée, couchée en arrière, l'intérieur braise sombre
        m.beam(f"Ear{side}__main", start=(s * 1.25, hy + 0.2, hz + 1.1), end=(s * 2.1, hy + 1.2, hz + 4.0), role="coal", width=1.5, depth=1.05, taper=0.16, chamfer=0.22)
        m.beam(f"Ear{side}__inner", start=(s * 1.3, hy - 0.3, hz + 1.3), end=(s * 1.95, hy + 0.65, hz + 3.2), role="deep", width=0.85, depth=0.35, taper=0.2)
    # Cicatrice sur l'œil droit
    m.beam("Head__scar0", start=(-1.5, hy - 1.95, hz + 1.2), end=(-1.05, hy - 2.2, hz + 0.62), role="ash", width=0.22, depth=0.3)
    m.beam("Head__scar1", start=(-0.95, hy - 1.95, hz - 0.05), end=(-0.8, hy - 2.1, hz - 0.75), role="ash", width=0.22, depth=0.9)
    m = body
    # Crinière de feu : des rangées de langues en éventail, du front au garrot ; celles de devant suivent la tête
    for j, (piece, y, z, r, fan, high) in enumerate((
        ("Head", -6.6, 9.9, 1.2, (-24, 24), 3.2), ("Head", -5.4, 9.2, 1.7, (-104, -70, -36, 0, 36, 70, 104), 4.9), ("Head", -4.2, 8.6, 1.9, (-120, -88, -54, -18, 18, 54, 88, 120), 5.4),
        ("Body", -2.9, 7.9, 2.2, (-104, -70, -35, 0, 35, 70, 104), 5.5), ("Body", -1.6, 7.8, 2.1, (-76, -46, -15, 15, 46, 76), 4.9), ("Body", -0.2, 7.8, 1.7, (-44, 0, 44), 3.9), ("Body", 1.2, 7.8, 1.3, (-20, 20), 2.9), ("Body", 2.5, 7.9, 1.0, (0,), 2.2),
    )):
        for k, phi in enumerate(fan):
            t = math.radians(phi)
            size = high * (1 - abs(phi) / 260) * (1 + 0.12 * math.sin(j * 2.7 + k * 1.9))
            tongue(m, piece, f"mane{j}{k}", (math.sin(t) * r, y, z + math.cos(t) * r), (math.sin(t), 0.1, math.cos(t)), size, 1.75 - abs(phi) / 260, glow=(j * 2 + k) % 3 == 0)
    # Pour le hurlement, cachés dans le corps : trois grandes flammes sous le dos, trois jets de feu dans la gorge
    for k, (x, y, high) in enumerate(((0, -2.6, 6.0), (0.8, -1.0, 5.6), (-0.8, -0.8, 5.4))):
        tongue(m, f"Flare{k + 1}", "fire", (x, y, 4.9), (x * 0.1, 0, 1), high, 2.4, sweep=0.12, glow=True)
    jet(m, "Breath1", (0, -3.0, 7.7), (0, -8.0, 8.1), 2.1)
    jet(m, "Breath2", (0, -2.8, 7.8), (0, -7.8, 8.2), 2.5)
    jet(m, "Breath3", (0, -2.6, 7.9), (0, -7.4, 8.3), 1.9)
    # Queue : un moignon de pelage, puis un panache de feu qui se redresse
    m.beam("Tail__root", start=(0, 4.6, 7.7), end=(0, 6.2, 8.3), role="coal", width=1.7, depth=1.7, taper=0.95, chamfer=0.4)
    flame = ((0, 5.8, 8.2, 1.3), (0, 7.1, 9.2, 2.3), (0, 7.7, 10.8, 2.5), (0, 7.4, 12.4, 1.8), (0, 7.5, 14.6, 0.12))
    for k, (a, b) in enumerate(zip(flame, flame[1:])):
        m.beam("TailGlowA__top" if k == 3 else f"Tail__fire{k}", start=a[:3], end=b[:3], role=("deep", "blue", "azure", "glow")[k], width=a[3], depth=a[3], taper=b[3] / a[3], chamfer=min(a[3], b[3] + 0.3) * 0.26)
    for k, (x, y, z, out, high) in enumerate(((0.7, 6.7, 8.8, (0.8, 0.5, 0.5), 3.4), (-0.7, 6.7, 8.8, (-0.8, 0.5, 0.5), 3.4), (0, 7.6, 9.2, (0, 0.8, 0.5), 3.2), (0.8, 7.5, 10.4, (0.6, 0.1, 0.9), 3.4), (-0.8, 7.5, 10.4, (-0.6, 0.1, 0.9), 3.4), (0, 6.9, 10.2, (0, -0.6, 0.9), 3.2))):
        tongue(m, "Tail", f"side{k}", (x, y, z), out, high, 1.4, sweep=0.15, glow=k % 3 == 1)
    return m


def quill(m, piece, name, at, deg, long, wide, roles, s, depth=0.36, glow=False, bow=10, shaft=None):
    # Grande plume plate dans le plan de l'aile, ouverte à `deg` degrés au-dessus de l'horizontale : trois segments qui
    # s'arquent un peu vers le bas, le dernier en pointe claire
    u, v, y = at
    for k, (part, w, end) in enumerate(((0.32, 0.8, 1.0), (0.32, 1.0, 0.9), (0.36, 0.9, 0.12))):
        t = math.radians(deg - bow * k)
        nu, nv = u + math.cos(t) * long * part, v + math.sin(t) * long * part
        back = 0.1 if k else 0  # les segments se chevauchent
        tip = glow and k == 2
        ny = y + 0.02 * long * k
        m.beam(
            f"{piece}{'GlowA' if tip else ''}__{name}{k}", start=(s * (u - (nu - u) * back), y, v - (nv - v) * back), end=(s * nu, ny, nv),
            role="glow" if tip else roles[k], width=depth, depth=wide * w, taper=end / w,
        )
        if shaft and k < 2:
            m.beam(f"{piece}__{name}s{k}", start=(s * u, y, v), end=(s * nu, ny, nv), role=shaft, width=depth + 0.14, depth=0.24)
        u, v, y = nu, nv, ny


def phoenix_wing(m, side, s):
    # Aile déployée, face à nous : bras et main épais, grandes rémiges en éventail au bout, plus courtes le long du bras,
    # puis deux rangs de petites plumes qui couvrent leur racine, devant et derrière
    ox, oy, oz = 1.6, 0.5, 9.5
    wing, tip = f"Wing{side}", f"WingTip{side}"
    (wu, wv), (hu, hv) = PHOENIX_WRIST, PHOENIX_HAND

    def arm(t):
        return ox + wu * t, oz + wv * t

    def hand(t):
        return ox + wu + (hu - wu) * t, oz + wv + (hv - wv) * t

    def place(p, out=0.0):
        return (s * p[0], oy - out, p[1])

    m.beam(f"{wing}__arm", start=place((ox - 0.6, oz - 0.4)), end=place(arm(1)), role="deep", width=1.7, depth=2.0, taper=0.78, chamfer=0.45)
    m.box(f"{tip}__wrist", size=(1.7, 1.45, 1.7), at=place(arm(1)), role="deep", chamfer=0.45)
    m.beam(f"{tip}__hand", start=place(arm(1)), end=place(hand(1)), role="deep", width=1.35, depth=1.5, taper=0.6, chamfer=0.36)
    fire = ("rose", "coral", "tip")
    for k in range(9):
        t = k / 8
        u, v = hand(1 - 0.95 * t)
        quill(m, tip, f"primary{k}", (u, v, oy + 0.1 + 0.11 * (k % 3)), 36 - 114 * t, 8.2 - 2.3 * t, 1.5, fire, s, glow=k % 2 == 0, shaft="tip")
    for k in range(6):
        t = k / 5
        u, v = arm(0.94 - 0.84 * t)
        quill(m, wing, f"secondary{k}", (u, v, oy + 0.12 + 0.12 * (k % 2)), -80 - 10 * t, 5.5 - 0.9 * t, 1.5, fire, s, glow=k % 2 == 1, bow=3)
    for face, out in (("front", 0.42), ("back", -0.62)):
        for k in range(8):
            t = k / 7
            u, v = hand(1 - 0.95 * t)
            quill(m, tip, f"{face}A{k}", (u, v, oy - out), 40 - 120 * t, 4.2 - 0.7 * t, 1.5, ("deep", "rose", "coral"), s, bow=8)
            if k < 7:
                quill(m, tip, f"{face}B{k}", (u, v + 0.15, oy - out * 1.45), 44 - 124 * t, 2.4, 1.3, ("gold", "light", "cream"), s, bow=6)
        for k in range(6):
            t = k / 5
            u, v = arm(0.9 - 0.8 * t)
            quill(m, wing, f"{face}A{k}", (u, v, oy - out), -78 - 14 * t, 3.5 - 0.3 * t, 1.45, ("deep", "rose", "coral"), s, bow=3)
            quill(m, wing, f"{face}B{k}", (u, v + 0.3, oy - out * 1.45), -76 - 14 * t, 2.1, 1.35, ("gold", "light", "cream"), s, bow=3)
    # Fer de l'aile : une ligne de petites flammes qui court sur le bord d'attaque
    for k in range(7):
        t = k / 6
        u, v = arm(0.25 + 1.5 * t) if t < 0.5 else hand(2 * t - 1)
        tongue(m, wing if t < 0.5 else tip, f"edge{k}", place((u, v + 0.45)), (s * 0.45, 0.15, 0.9), 2.0 + 0.5 * math.sin(k * 2.2), 0.75, sweep=0.5, roles=PHOENIX_FIRE, cut=0)


def phoenix_train(m):
    # Traîne : cinq longues plumes de feu qui retombent en éventail et se relèvent au bout, chacune finie par une braise
    for k in (-2, -1, 0, 1, 2):
        far = abs(k)
        long = 1 - 0.09 * far
        line = [(0.45 * k, 2.6, 6.5), (1.2 * k, 5.6, 7.5 - 0.5 * far), (1.9 * k, 2.6 + 5.6 * long, 6.2 - 0.6 * far), (2.5 * k, 2.6 + 7.9 * long, 3.8 - 0.3 * far), (2.9 * k, 2.6 + 9.9 * long, 2.4), (3.1 * k, 2.6 + 11.3 * long, 3.0)]
        wide = (1.2, 1.5, 1.7, 1.6, 1.2, 0.8)
        for j, (a, b) in enumerate(zip(line, line[1:])):
            piece = "Tail" if j < 2 else "TailTip"
            start = tuple(u - (v - u) * (0.08 if j else 0) for u, v in zip(a, b))
            m.beam(f"{piece}__plume{k + 2}{j}", start=start, end=b, role=("deep", "rose", "rose", "coral", "tip")[j], width=wide[j], depth=0.62, taper=wide[j + 1] / wide[j], chamfer=0.16)
            if j:
                # Barbes de feu de chaque côté
                way = [v - u for u, v in zip(a, b)]
                size = math.dist(a, b)
                for s in (1, -1):
                    for n, t in enumerate((0.2, 0.7)):
                        at = tuple(u + w * t for u, w in zip(a, way))
                        out = (s * 0.62, way[1] / size, way[2] / size + 0.12)
                        tongue(m, piece, f"barb{k + 2}{j}{n}{'L' if s > 0 else 'R'}", at, out, 2.8 - 0.15 * j, 0.85, sweep=0.2, rise=0.12, roles=("rose", "flame", "coral", "tip") if j < 3 else ("flame", "coral", "tip", "talon"), cut=0)
        x, y, z = line[-1]
        # Braise du bout, dans une petite couronne de flammes
        m.box(f"TailTipGlowA__ember{k + 2}", size=(1.7, 1.7, 1.7), at=(x, y + 0.2, z + 0.25), role="glow", chamfer=0.5, rot=(45, 0, 0))
        for n, (dx, dy, dz) in enumerate(((0.7, 0.5, 0.5), (-0.7, 0.5, 0.5), (0, 1, 0.15), (0, 0.3, 1))):
            tongue(m, "TailTip", f"crown{k + 2}{n}", (x + dx * 0.4, y + dy * 0.3, z + dz * 0.3), (dx, dy, dz), 2.0, 0.95, sweep=0.2, roles=("flame", "coral", "tip", "talon"), cut=0)


def phoenix():
    # Phénix (Éthéré) : grand rapace dressé, poitrail or et crème, dos et ailes rose profond qui passent au corail puis à
    # l'or ; crête et longue traîne de feu ; regard dur sous l'arcade, bec crochu, serres. Sa lumière est d'un blanc doré
    m = new("Phoenix", **PHOENIX)
    (bx, by, bz), (cx, cy, cz) = PHOENIX_SPINE
    size = math.dist(*PHOENIX_SPINE)
    axis = (0, (cy - by) / size, (cz - bz) / size)
    up = (0, axis[2], -axis[1])

    def skin(t, phi, r):
        # Point de la peau : `t` du croupion (0) au poitrail (1), `phi` autour (0 = dos, 180 = ventre)
        a = math.radians(phi)
        mid = (0, by + (cy - by) * t, bz + (cz - bz) * t)
        out = (math.sin(a), math.cos(a) * up[1], math.cos(a) * up[2])
        return tuple(c + o * r for c, o in zip(mid, out)), out

    m.beam("Body__core", start=PHOENIX_SPINE[0], end=PHOENIX_SPINE[1], role="gold", width=4.2, depth=4.2, taper=1.05, chamfer=1.1)
    m.box("Body__breast", size=(4.0, 2.6, 4.0), at=(0, -2.5, 9.0), role="light", chamfer=1.0, rot=(-30, 0, 0))
    for j in range(8):
        t = 1.12 - j * 0.155
        r = (1.9, 2.2, 2.3, 2.3, 2.2, 2.05, 1.85, 1.5)[j]
        for i in range(11):
            # Plumes en écailles, en quinconce, couchées vers la queue : crème au ventre, or aux flancs, rose au dos
            phi = -164 + 32.7 * i + 16 * (j % 2)
            at, out = skin(t, phi, r * 0.9)
            side = abs((phi + 180) % 360 - 180)
            role = ("deep", "rose")[(i + j) % 2] if side < 52 else ("rose", "gold")[(i + j) % 2] if side < 78 else ("gold", "light")[(i + j) % 2] if side < 128 else ("light", "cream")[(i * 2 + j) % 2]
            way = tuple(-a * 0.9 + o * 0.3 for a, o in zip(axis, out))
            tuft(m, f"Body__plume{j}{i}", at, way, 2.0, 1.55, role, flat=0.5)
    # Cou en S, avec un camail de plumes claires qui retombe sur le poitrail
    neck = ((0, -1.4, 9.2), (0, -3.1, 11.6), (0, -3.6, 14.4))
    m.beam("Neck__low", start=neck[0], end=neck[1], role="gold", width=3.0, depth=3.0, taper=0.76, chamfer=0.75)
    m.beam("Neck__high", start=tuple(a * 0.85 + b * 0.15 for a, b in zip(neck[1], neck[2])), end=neck[2], role="gold", width=2.3, depth=2.4, taper=0.9, chamfer=0.6)
    for j, (z, y, r, long) in enumerate(((13.8, -3.45, 1.0, 1.8), (12.8, -3.25, 1.08, 2.0), (11.8, -2.95, 1.25, 2.2), (10.8, -2.45, 1.5, 2.4), (9.9, -1.95, 1.85, 2.4))):
        for i in range(9):
            a = math.radians(40 * i + 20 * (j % 2))
            x, w = math.sin(a), math.cos(a)  # w > 0 : derrière
            role = ("rose", "deep")[(i + j) % 2] if w > 0.55 else ("gold", "light")[(i + j) % 2] if w > -0.3 else ("cream", "light")[(i + j) % 2]
            tuft(m, f"Neck__hackle{j}{i}", (x * r * 0.9, y + w * r * 0.9, z), (x * 0.3, w * 0.3 - 0.06, -0.95), long, 1.3, role, flat=0.5)
    # Tête : crâne plat, arcades lourdes, yeux en fente dans un masque grenat, bec crochu entrouvert
    hy, hz = -4.4, 15.2
    body, m = m, Grown(m, (0, hy, hz), 1.12)
    m.box("Head__skull", size=(2.9, 3.2, 2.5), at=(0, hy, hz), role="gold", chamfer=0.62)
    m.box("Head__crown", size=(2.0, 2.7, 0.6), at=(0, hy + 0.1, hz + 1.3), role="rose", chamfer=0.22)
    m.box("Head__chin", size=(1.9, 1.9, 0.9), at=(0, hy - 0.4, hz - 1.35), role="cream", chamfer=0.28)
    m.box("Head__cere", size=(1.25, 0.8, 1.6), at=(0, hy - 1.75, hz + 0.05), role="light", chamfer=0.24)
    m.beam("Head__beakA", start=(0, hy - 1.8, hz + 0.22), end=(0, hy - 2.9, hz + 0.15), role="garnet", width=1.25, depth=1.3, taper=0.86, chamfer=0.28)
    m.beam("Head__beakB", start=(0, hy - 2.7, hz + 0.22), end=(0, hy - 3.6, hz - 0.3), role="garnet", width=1.05, depth=1.05, taper=0.74, chamfer=0.2)
    m.beam("Head__beakC", start=(0, hy - 3.42, hz + 0.0), end=(0, hy - 3.72, hz - 1.35), role="horn", width=0.74, depth=0.74, taper=0.14, chamfer=0.1)
    m.beam("Head__ridge", start=(0, hy - 1.9, hz + 0.95), end=(0, hy - 3.3, hz + 0.4), role="horn", width=0.6, depth=0.4, taper=0.7, chamfer=0.1)
    m.beam("Jaw__main", start=(0, hy - 1.5, hz - 0.85), end=(0, hy - 2.95, hz - 1.35), role="garnet", width=1.0, depth=0.55, taper=0.5, chamfer=0.14)
    m.beam("Jaw__tongue", start=(0, hy - 1.6, hz - 0.62), end=(0, hy - 2.65, hz - 0.98), role="flame", width=0.6, depth=0.24, taper=0.5)
    m.box("Head__maw", size=(1.1, 1.0, 0.6), at=(0, hy - 1.7, hz - 0.75), role="maw")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mask{side}", size=(1.5, 0.6, 1.35), at=(s * 1.08, hy - 1.42, hz + 0.18), role="mask", chamfer=0.16, rot=(0, -s * 18, s * 34))
        m.box(f"HeadGlowA__eye{side}", size=(1.15, 0.5, 0.6), at=(s * 1.16, hy - 1.56, hz + 0.1), role="glow", chamfer=0.08, rot=(0, -s * 24, s * 34))
        m.beam(f"Head__brow{side}", start=(s * 0.62, hy - 2.15, hz + 0.5), end=(s * 1.95, hy - 0.1, hz + 1.35), role="deep", width=0.62, depth=0.95, taper=0.7, chamfer=0.18)
        for k, (z, long, role) in enumerate(((0.55, 2.3, "rose"), (-0.3, 2.1, "gold"), (-1.0, 1.7, "light"))):
            tuft(m, f"Head__cheek{side}{k}", (s * 1.25, hy + 0.5, hz + z), (s * 0.4, 0.85, -0.12 - 0.12 * k), long, 1.15, role)
    # Crête de feu couchée vers l'arrière
    for k, (x, y, z, out, high) in enumerate(((0, -0.7, 1.25, (0, 1, 0.42), 4.2), (0, 0.4, 1.2, (0, 1, 0.2), 5.6), (0, 1.1, 0.5, (0, 1, -0.1), 5.2), (0.75, -0.2, 1.05, (0.22, 1, 0.22), 4.6), (-0.75, -0.2, 1.05, (-0.22, 1, 0.22), 4.6), (0.95, 0.8, 0.5, (0.3, 1, -0.05), 4.2), (-0.95, 0.8, 0.5, (-0.3, 1, -0.05), 4.2))):
        tongue(m, "Head", f"crest{k}", (x, hy + y, hz + z), out, high, 1.1, sweep=0.4, glow=k in (1, 3, 4), roles=PHOENIX_FIRE, rise=0.3)
    m = body
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegB{side}"
        # Cuisse en plumes, tarse grenat, serres
        m.beam(f"{leg}__thigh", start=(s * 1.5, 0.9, 6.6), end=(s * 1.75, 0.0, 3.6), role="gold", width=2.3, depth=2.6, taper=0.6, chamfer=0.55)
        for k, (dx, dy, z, role) in enumerate(((0.85, -0.6, 6.0, "light"), (0.95, 0.6, 5.8, "rose"), (0.2, -1.1, 5.4, "cream"), (0.7, 0.0, 4.5, "gold"), (0.1, 0.9, 4.8, "rose"), (-0.6, -0.4, 4.8, "light"))):
            tuft(m, f"{leg}__feather{k}", (s * (1.55 + dx), 0.4 + dy, z), (s * 0.1, -0.06 + dy * 0.1, -1), 2.2, 1.35, role, flat=0.5)
        m.beam(f"{leg}__shank", start=(s * 1.75, 0.0, 4.0), end=(s * 1.75, -0.3, 0.7), role="garnet", width=1.3, depth=1.35, taper=0.82, chamfer=0.28)
        for k in range(3):
            m.box(f"{leg}__scale{k}", size=(0.95, 0.4, 0.62), at=(s * 1.75, -0.75 - 0.02 * k, 3.1 - 0.72 * k), role="horn", chamfer=0.14, rot=(12, 0, 0))
        m.box(f"{leg}__foot", size=(1.3, 1.3, 0.75), at=(s * 1.75, -0.35, 0.55), role="garnet", chamfer=0.24)
        for k, turn in enumerate((-28, 0, 28, 180)):
            t = math.radians(turn)
            dx, dy = math.sin(t), -math.cos(t)
            long = 1.9 if k < 3 else 1.3
            a = (s * 1.75 + dx * 0.4, -0.35 + dy * 0.4, 0.55)
            b = (a[0] + dx * long, a[1] + dy * long, 0.42)
            m.beam(f"{leg}__toe{k}", start=a, end=b, role="horn", width=0.9, depth=0.8, taper=0.82, chamfer=0.2)
            m.beam(f"{leg}__talon{k}", start=(b[0] - dx * 0.15, b[1] - dy * 0.15, 0.5), end=(b[0] + dx * 0.95, b[1] + dy * 0.95, 0.04), role="talon", width=0.6, depth=0.6, taper=0.12)
        phoenix_wing(m, side, s)
    # Croupion : des flammes courtes qui cachent la racine de la traîne
    for k, (x, z, out) in enumerate(((0, 7.6, (0, 0.8, 0.6)), (1.0, 7.1, (0.4, 0.9, 0.35)), (-1.0, 7.1, (-0.4, 0.9, 0.35)), (1.3, 6.0, (0.6, 0.9, 0)), (-1.3, 6.0, (-0.6, 0.9, 0)))):
        tongue(m, "Tail", f"rump{k}", (x, 2.5, z), out, 3.4, 1.4, sweep=0.25, roles=PHOENIX_FIRE)
    phoenix_train(m)
    # Pour la renaissance, cachés dans le torse : trois grandes flammes couchées le long du dos, quatre tas de cendre
    for k, (x, y, z) in enumerate(((0, 2.6, 6.5), (0.6, 2.3, 6.5), (-0.6, 2.3, 6.5))):
        jet(m, f"Flare{k + 1}", (x, y, z), tuple(c + a * 7.2 for c, a in zip((x * 0.6, y, z), axis)), 2.7, roles=("flame", "coral", "glow", "tip"))
    for k in range(4):
        x, y = ((0.5, -0.4), (-0.5, -0.4), (0.5, 0.5), (-0.5, 0.5))[k]
        for n in range(9):
            # Un petit tas de mottes de travers, deux braises dessus
            a, r = math.radians(n * 137 + 50 * k), (0.0 if n == 8 else 1.15)
            big = 1.5 + 0.35 * math.sin(n * 2.3 + k)
            at = (x * 0.5 + math.cos(a) * r, 0.4 + y * 0.5 + math.sin(a) * r, 7.3 + (0.9 if n == 8 else 0.45 * (n % 2)))
            m.box(f"Ash{k + 1}__clod{n}", size=(big, big, big * 0.8), at=at, role="coral" if n in (3, 6) else "cinder" if n % 3 == 1 else "ash", chamfer=0.3, rot=(n * 17 % 30, n * 11 % 26, n * 41 + k * 20))
    return m


def slab(m, name, ring, phi, wide, long, thick, role, out=0.0, turn=0.0):
    # Dalle de roche posée sur le tronc (un anneau de BEHEMOTH_TRUNK), tournée comme la surface
    y, a, b, z = ring[:4]
    t = math.radians(phi)
    lean = math.degrees(math.atan2(math.sin(t) / a, math.cos(t) / b))
    n = math.radians(lean)
    m.box(name, size=(wide, long, thick), at=(math.sin(t) * a + math.sin(n) * out, y, z + math.cos(t) * b + math.cos(n) * out), role=role, chamfer=min(0.46, thick * 0.34), rot=(0, lean, turn))


def column(m, piece, name, at, way, high, r, role, cap=None):
    # Orgue basaltique : un fût à six pans, plus clair en haut, parfois plein de lave
    size = math.sqrt(sum(c * c for c in way))
    way = tuple(c / size for c in way)
    end = tuple(p + d * high for p, d in zip(at, way))
    rot = (math.degrees(math.asin(-way[1])) if abs(way[1]) < 1 else 0, math.degrees(math.atan2(way[0], way[2])), 0)
    mid = tuple((p + q) / 2 for p, q in zip(at, end))
    m.prism(f"{piece}__{name}", radius=r, height=high, at=mid, role=role, sides=6, rot=rot, turn=30)
    m.prism(f"{piece}__{name}top", radius=r * 1.02, height=0.4, at=tuple(q - d * 0.1 for q, d in zip(end, way)), role="pale" if role == "light" else "light", sides=6, rot=rot, turn=30)
    if cap:
        m.prism(f"{piece}GlowA__{name}lava", radius=r * 0.72, height=0.3, at=tuple(q + d * 0.14 for q, d in zip(end, way)), role="glow", sides=6, rot=rot, turn=30)


def behemoth_horn(m, side, s):
    # Corne de taureau : part à plat vers le dehors, puis se relève vers l'avant. Verre noir, puis rouge sombre, puis la
    # pointe en fusion ; deux joints de lave la cerclent
    key = ((0.6, -9.9, 10.5), (1.8, -9.9, 10.8), (4.4, -9.6, 11.0), (6.8, -10.0, 11.9), (8.2, -11.3, 13.5), (8.3, -12.7, 15.5), (7.5, -13.6, 17.5), (6.6, -14.2, 19.2))
    line = []
    for k in range(5):
        a, b, c, d = key[k : k + 4]
        for t in (0.0, 0.5):
            line.append(tuple(0.5 * (2 * q + (o - p) * t + (2 * p - 5 * q + 4 * o - e) * t * t + (3 * q - p - 3 * o + e) * t ** 3) for p, q, o, e in zip(a, b, c, d)))
    line.append(key[6])
    n = len(line) - 1
    wide = [3.0 * (1 - (k / n) ** 1.7) + 0.1 for k in range(n + 1)]
    for k in range(n):
        a, b = ((s * q[0], q[1], q[2]) for q in line[k : k + 2])
        way = [(v - u) / math.dist(a, b) for u, v in zip(a, b)]
        start = tuple(u - w * wide[k] * 0.14 for u, w in zip(a, way))
        hot = k >= n - 2
        role = "glow" if hot else ("glass", "glass", "glass", "glass", "glass", "ember", "ember", "molten")[k]
        m.beam(f"HeadGlowA__tip{side}{k}" if hot else f"Head__horn{side}{k}", start=start, end=b, role=role, width=wide[k], depth=wide[k], taper=wide[k + 1] / wide[k], chamfer=wide[k] * 0.29)
        if k < 5:
            # Arête claire sur le dessus
            m.beam(f"Head__edge{side}{k}", start=(a[0], a[1], a[2] + wide[k] * 0.47), end=(b[0], b[1], b[2] + wide[k + 1] * 0.47), role="shine", width=wide[k] * 0.3, depth=0.3, taper=0.9)
        if k in (2, 5):
            m.beam(f"HeadGlowA__ring{side}{k}", start=tuple(u - w * 0.17 for u, w in zip(a, way)), end=tuple(u + w * 0.17 for u, w in zip(a, way)), role="glow", width=wide[k] * 1.05, depth=wide[k] * 1.05, chamfer=wide[k] * 0.33)
    # Collier de roche à la racine
    for k in range(6):
        t = math.radians(60 * k + 30)
        m.box(f"Head__root{side}{k}", size=(1.0, 1.25, 0.8), at=(s * 2.45, -9.9 + math.cos(t) * 1.45, 10.85 + math.sin(t) * 1.45), role="pale" if k % 2 else "light", chamfer=0.22, rot=(math.degrees(t) - 90, 0, 0))


def hexes(m, piece, side, x, rows):
    # Boucliers à six pans sur le flanc d'une patte, qui se recouvrent du haut vers le bas, comme la tranche des orgues
    for k, (dx, y, z, radius, tilt, role) in enumerate(rows):
        s = 1 if x > 0 else -1
        m.prism(f"{piece}__hex{k}", radius=radius, height=1.15, at=(x + s * dx, y, z), role=role, sides=6, taper=0.82, rot=(0, s * (90 - tilt), 0))


def behemoth_hoof(m, leg, x, y, w):
    # Sabot fendu en verre noir, la fente pleine de lave, des éclats de roche au paturon
    for k in (-1, 1):
        m.box(f"{leg}__hoof{k + 1}", size=(w * 0.47, w * 1.12, 1.5), at=(x + k * w * 0.27, y - 0.25, 0.76), role="glass", chamfer=0.34, taper=0.86)
    m.box(f"{leg}GlowA__split", size=(w * 0.3, w * 0.86, 1.1), at=(x, y - 0.2, 0.72), role="glow")
    for k in range(5):
        t = math.radians(-90 + (k - 2) * 52)
        m.box(f"{leg}__cuff{k}", size=(w * 0.42, 0.6, 1.15), at=(x + math.cos(t) * w * 0.46, y + math.sin(t) * w * 0.46, 1.95), role="light" if k % 2 else "pale", chamfer=0.2, rot=(-16, 0, math.degrees(t) + 90), taper=0.7)


def behemoth_leg(m, side, s):
    f, a, b = f"LegF{side}", f"Forearm{side}", f"LegB{side}"
    x = s * 3.35
    # Devant : une épaule en bouclier, un bras court, un avant-bras en colonne
    m.beam(f"{f}__arm", start=(s * 3.1, -3.0, 9.4), end=(x, -3.5, 4.4), role="dark", width=3.0, depth=3.7, taper=0.84, chamfer=0.8)
    hexes(m, f, side, x, ((1.15, -3.3, 5.5, 1.5, -10, "scorch"), (1.35, -4.5, 7.3, 1.5, 0, "rock"), (1.3, -2.0, 7.2, 1.45, 0, "dark"), (1.55, -3.3, 9.6, 2.35, 12, "light")))
    m.box(f"{f}GlowA__under", size=(1.3, 3.3, 4.2), at=(s * 4.0, -3.3, 7.3), role="glow", chamfer=0.3)
    m.box(f"{f}__front", size=(2.5, 0.9, 3.0), at=(x, -5.35, 7.2), role="rock", chamfer=0.32, rot=(-8, 0, 0))
    m.beam(f"{a}__shin", start=(x, -3.5, 5.2), end=(x, -3.6, 1.6), role="rock", width=2.6, depth=2.9, taper=0.86, chamfer=0.6)
    m.box(f"{a}__knee", size=(2.4, 1.0, 2.0), at=(x, -4.95, 4.7), role="pale", chamfer=0.4, rot=(-10, 0, 0))
    m.box(f"{a}__shield", size=(0.7, 2.2, 2.1), at=(x + s * 1.3, -3.6, 3.4), role="light", chamfer=0.27, rot=(8, 0, 0))
    for k, (dx, y, z, long, turn) in enumerate(((1.22, -4.4, 3.2, 1.9, 28), (-0.4, -4.98, 2.9, 1.5, 0), (0.45, -5.0, 2.4, 1.0, 0))):
        m.box(f"{a}GlowA__crack{k}", size=(0.34, 0.34, long), at=(x + s * dx, y, z), role="glow", rot=(turn, 24 if k == 1 else -20 if k == 2 else 0, 0))
    behemoth_hoof(m, a, x, -3.8, 3.3)
    # Derrière : cuisse ronde, jarret cassé
    x = s * 2.75
    m.beam(f"{b}__thigh", start=(s * 2.5, 5.3, 9.0), end=(x, 4.5, 4.6), role="dark", width=2.8, depth=4.2, taper=0.66, chamfer=0.8)
    hexes(m, b, side, x, ((1.0, 4.2, 5.7, 1.35, -8, "scorch"), (1.05, 6.3, 6.5, 1.3, 0, "dark"), (1.2, 5.3, 8.3, 2.0, 10, "rock")))
    m.box(f"{b}GlowA__under", size=(1.2, 3.0, 3.4), at=(s * 3.35, 5.2, 7.0), role="glow", chamfer=0.3, rot=(12, 0, 0))
    m.beam(f"{b}__shank", start=(x, 4.2, 5.3), end=(x, 6.2, 3.5), role="rock", width=2.2, depth=2.5, taper=0.82, chamfer=0.5)
    m.beam(f"{b}__hock", start=(x, 6.1, 4.1), end=(x, 5.6, 1.5), role="rock", width=2.0, depth=2.2, taper=0.94, chamfer=0.45)
    m.box(f"{b}__point", size=(1.6, 1.0, 1.5), at=(x, 7.15, 4.0), role="pale", chamfer=0.34, rot=(24, 0, 0))
    m.box(f"{b}GlowA__crack", size=(0.34, 0.34, 1.7), at=(x + s * 0.96, 5.5, 2.9), role="glow", rot=(24, 0, 0))
    behemoth_hoof(m, b, x, 5.3, 2.9)


def rift(m, piece, at, spikes):
    # Le sol qui éclate sous ses sabots : des lames de roche en éventail, du magma à leur pied (caché dans le torse au repos)
    x, y, z = at
    m.prism(f"{piece}GlowA__pool", radius=1.7, height=0.5, at=(x, y, z + 0.35), role="glow", sides=7)
    for k, (deg, out, high, wide) in enumerate(spikes):
        t = math.radians(deg)
        a = (x + math.cos(t) * out, y + math.sin(t) * out, z)
        b = (x + math.cos(t) * (out + high * 0.36), y + math.sin(t) * (out + high * 0.36), z + high)
        m.beam(f"{piece}__spike{k}", start=a, end=b, role=("rock", "dark", "light")[k % 3], width=wide, depth=wide * 0.8, taper=0.16, chamfer=wide * 0.16)
        m.box(f"{piece}__clod{k}", size=(1.1, 0.9, 0.7), at=(x + math.cos(t + 0.5) * 2.1, y + math.sin(t + 0.5) * 2.1, z + 0.3), role=("dark", "light")[k % 2], chamfer=0.2, rot=(k * 13 % 25, k * 17 % 25, k * 50))


def behemoth():
    # Béhémoth de magma (Éthéré), roi du Volcan : un taureau énorme de l'avant, tête basse prête à charger. Son corps est de
    # lave ; des dalles de roche noire flottent dessus, et on la voit dans leurs joints. Une couronne d'orgues basaltiques
    # pleins de lave pousse sur son garrot
    m = new("MagmaBehemoth", **BEHEMOTH)
    trunk = BEHEMOTH_TRUNK
    for k, (p, q) in enumerate(zip(trunk, trunk[1:])):
        w, h = min(p[1], q[1]) * 1.6, min(p[2], q[2]) * 1.6
        m.beam(f"BodyGlowA__core{k}", start=(0, p[0] - 0.4, p[3]), end=(0, q[0] + 0.4, q[3]), role="glow", width=w, depth=h, chamfer=min(w, h) * 0.3)
    tones = ("rock", "dark", "light", "rock", "rock", "dark", "light", "rock", "dark")
    n = 0
    for j, ring in enumerate(trunk):
        count = ring[4]
        step = 360 / count
        around = math.pi * (ring[1] + ring[2])
        long = (trunk[j + 1][0] - ring[0] if j < len(trunk) - 1 else 1.9)
        for i in range(count):
            n += 1
            phi = step * (i + 0.5 * (j % 2))
            side = abs((phi + 180) % 360 - 180)
            # Roche noire sur le dos, rougie par la chaleur sous le ventre ; largeur et biais irréguliers
            role = "scorch" if side > 112 else tones[(n * 4 + j) % 9]
            slab(m, f"Body__slab{j}{i}", ring, phi, around / count * (0.9 + 0.06 * math.sin(n * 2.3)), long * (0.9 + 0.06 * math.sin(n * 1.7)), 1.7, role, out=-0.42 + 0.2 * math.sin(n * 3.1), turn=6 * math.sin(n * 1.9))
    # Poitrail : un plastron de dalles en pointe, fendu au milieu
    for k, (x, z, w, h, role) in enumerate(((1.25, 11.0, 2.3, 2.2, "rock"), (-1.25, 11.0, 2.3, 2.2, "dark"), (1.35, 8.6, 2.5, 2.3, "light"), (-1.35, 8.6, 2.5, 2.3, "rock"), (0.95, 6.5, 1.7, 1.7, "scorch"), (-0.95, 6.5, 1.7, 1.7, "scorch"))):
        m.box(f"Body__chest{k}", size=(w, 1.2, h), at=(x, -6.75 + abs(z - 8.6) * 0.16, z), role=role, chamfer=0.36, rot=((8.6 - z) * 7, 5 * math.sin(k * 2.1), -x * 10))
    for k, (x, z, w, h) in enumerate(((1.1, 9.3, 2.0, 2.2), (-1.1, 9.3, 2.0, 2.2), (0, 7.1, 2.4, 1.9))):
        m.box(f"Body__rump{k}", size=(w, 1.0, h), at=(x, 7.7, z), role=("rock", "dark", "light")[k], chamfer=0.34, rot=((z - 8.6) * 8, 0, x * 12))
    # Couronne d'orgues basaltiques : des fûts serrés comme les cellules d'une ruche, les plus hauts au centre, quelques-uns
    # pleins de lave qui déborde ; elle descend en escalier le long de l'échine
    tall = (5.3, 3.6, 4.4, 3.2, 4.7, 3.9, 2.8)
    for row in range(8):
        for col in range(-2, 3):
            x, y = (col + 0.5 * (row % 2)) * 1.62, -5.0 + row * 1.42
            far = math.hypot(x / 3.3, (y + 2.2) / (2.9 if y < -2.2 else 7.2))
            if far > 1:
                continue
            n += 1
            ring = min(trunk, key=lambda q: abs(q[0] - y))
            z = ring[3] + ring[2] * math.sqrt(max(0.15, 1 - (x / ring[1]) ** 2)) - 0.9
            high = 1.5 + tall[n * 3 % 7] * (1 - far ** 1.5) + 0.35 * math.sin(n * 2.9)
            cap = (row, col) in ((1, 0), (1, -2), (3, -1), (2, 2), (4, 1), (5, -2), (6, 0))
            column(m, "Body", f"pipe{row}{col + 2}", (x, y, z), (x * 0.07, (y + 2.2) * 0.035, 1), high, 0.98, ("rock", "dark", "light", "rock", "dark")[n * 2 % 5], cap)
            if cap:
                # Coulée devant le fût
                long = min(high - 0.6, 1.3 + 0.5 * (n % 3))
                m.box(f"BodyGlowA__drip{row}{col + 2}", size=(0.5, 0.3, long), at=(x * (1 + 0.07 * high / 2), y - 0.92, z + high - long / 2), role="glow", chamfer=0.08)
    body, m = m, Moved(m, (0, 1.1, 0.2))
    # Encolure : une lave centrale, des dalles en collier
    m.beam("HeadGlowA__neck", start=(0, -5.0, 10.2), end=(0, -9.2, 9.7), role="glow", width=4.4, depth=4.8, chamfer=1.1)
    for j, (y, a, b, z, count) in enumerate(((-6.6, 3.0, 3.1, 10.2, 8), (-8.4, 2.75, 2.8, 9.9, 8))):
        for i in range(count):
            phi = 360 / count * (i + 0.5 * j)
            n += 1
            slab(m, f"Head__collar{j}{i}", (y, a, b, z), phi, 2.15, 1.75, 1.15, "scorch" if 120 < phi < 240 else tones[(n * 4) % 9], out=-0.15, turn=6 * math.sin(n * 2.1))
    # Tête : large front en bélier, arcades lourdes, long mufle carré
    m.box("Head__skull", size=(4.7, 3.6, 4.1), at=(0, -10.5, 9.2), role="rock", chamfer=0.9)
    m.box("Head__brow", size=(4.1, 1.5, 2.2), at=(0, -11.9, 10.7), role="light", chamfer=0.5, rot=(24, 0, 0))
    m.box("Head__crest", size=(2.3, 2.8, 1.1), at=(0, -10.4, 11.5), role="pale", chamfer=0.36)
    m.beam("Head__muzzle", start=(0, -11.4, 8.4), end=(0, -15.0, 6.9), role="rock", width=3.1, depth=2.8, taper=0.9, chamfer=0.6)
    for k, t in enumerate((0.25, 0.55, 0.85)):
        m.box(f"Head__bridge{k}", size=(2.1 - k * 0.2, 1.35, 0.75), at=(0, -11.7 - 3.2 * t, 10.0 - 1.5 * t - 0.1), role=("light", "pale", "light")[k], chamfer=0.24, rot=(24, 0, 0))
    m.box("Head__nose", size=(3.4, 1.2, 2.1), at=(0, -15.0, 6.9), role="dark", chamfer=0.5)
    m.box("Head__palate", size=(2.6, 3.6, 0.4), at=(0, -12.9, 6.2), role="maw", rot=(20, 0, 0))
    m.box("HeadGlowA__throat", size=(2.3, 0.4, 1.4), at=(0, -11.3, 6.5), role="glow")
    m.beam("Jaw__main", start=(0, -10.6, 6.5), end=(0, -14.1, 4.9), role="dark", width=2.9, depth=1.3, taper=0.84, chamfer=0.34)
    m.beam("Jaw__gum", start=(0, -11.2, 6.95), end=(0, -14.0, 5.6), role="maw", width=2.1, depth=0.4)
    for k, (x, y, z, long) in enumerate(((0, -13.4, 4.8, 2.0), (0.8, -12.3, 5.2, 1.5), (-0.8, -12.3, 5.2, 1.5))):
        # Barbiche de roche
        m.beam(f"Jaw__beard{k}", start=(x, y, z), end=(x * 1.2, y + 0.7, z - long), role=("rock", "dark", "dark")[k], width=1.1, depth=1.0, taper=0.24, chamfer=0.18)
    for side, s in (("L", 1), ("R", -1)):
        # Œil : fente de lave enfoncée sous l'arcade, tournée vers l'avant et le côté
        m.box(f"Head__socket{side}", size=(2.3, 0.9, 1.9), at=(s * 1.9, -12.1, 9.3), role="glass", chamfer=0.2, rot=(0, -s * 16, s * 30))
        m.box(f"HeadGlowA__eye{side}", size=(1.6, 0.6, 0.85), at=(s * 1.98, -12.42, 9.2), role="glow", chamfer=0.12, rot=(0, -s * 24, s * 30))
        m.box(f"Head__lid{side}", size=(2.7, 1.5, 0.85), at=(s * 1.85, -12.25, 10.25), role="pale", chamfer=0.26, rot=(0, -s * 28, s * 26))
        m.box(f"Head__cheek{side}", size=(0.9, 2.3, 2.4), at=(s * 2.35, -10.9, 7.9), role="light", chamfer=0.3, rot=(20, 0, 0))
        m.box(f"HeadGlowA__nostril{side}", size=(0.9, 0.3, 0.62), at=(s * 1.0, -15.5, 7.3), role="glow", chamfer=0.1, rot=(0, s * 28, 0))
        m.box(f"Head__flank{side}", size=(0.5, 2.3, 1.2), at=(s * 1.65, -13.2, 7.5), role="dark", chamfer=0.16, rot=(24, 0, 0))
        m.beam(f"Jaw__tusk{side}", start=(s * 1.3, -13.2, 5.6), end=(s * 2.2, -14.5, 7.7), role="tooth", width=0.85, depth=0.85, taper=0.16, chamfer=0.16)
        for k in range(3):
            m.prism(f"Jaw__tooth{side}{k}", radius=0.34, height=0.7, at=(s * 0.85, -12.3 - k * 0.65, 6.65 - k * 0.3), role="tooth", sides=4, taper=0.3)
        # Oreille tombante, sous la corne
        m.beam(f"Ear{side}__main", start=(s * 2.2, -9.7, 9.5), end=(s * 5.0, -9.3, 8.4), role="rock", width=1.6, depth=0.8, taper=0.4, chamfer=0.22)
        m.beam(f"Ear{side}__inner", start=(s * 2.5, -10.1, 9.4), end=(s * 4.5, -9.75, 8.6), role="ember", width=0.85, depth=0.3, taper=0.4)
        behemoth_horn(m, side, s)
        behemoth_leg(body, side, s)
        # Nuage de cendre qu'il souffle par les naseaux, caché dans le crâne
        c = (s * 0.8, -10.9, 9.0)
        for k, (dx, dy, dz, r) in enumerate(((0, 0, 0, 1.5), (0.5, -0.7, 0.35, 1.1), (-0.45, 0.55, -0.4, 1.1), (0.2, 0.45, 0.6, 0.9))):
            m.box(f"Puff{1 if s > 0 else 2}__ball{k}", size=(r, r, r), at=(c[0] + s * dx * 0.8, c[1] + dy, c[2] + dz), role="smoke", chamfer=r * 0.28, rot=(k * 20, k * 31, k * 47))
    # Anneau de bronze dans les naseaux
    ring = [(math.sin(t) * 0.95, -15.75 - 0.25 * math.cos(t), 5.95 + math.cos(t) * 0.95) for t in (2 * math.pi * k / 10 for k in range(10))]
    for k in range(10):
        m.beam(f"Head__hoop{k}", start=ring[k], end=ring[(k + 1) % 10], role="brass" if k in (8, 9, 0) else "bronze", width=0.42, depth=0.42, chamfer=0.1)
    m = body
    # Queue : des vertèbres de roche, puis une masse en fusion hérissée d'éclats
    tail = ((0, 7.2, 10.4), (0, 8.4, 10.5), (0, 9.1, 9.0), (0, 9.2, 7.2), (0, 9.1, 5.6))
    for k, (p, q) in enumerate(zip(tail, tail[1:])):
        piece = "Tail" if k < 3 else "TailTip"
        m.beam(f"{piece}__bone{k}", start=p, end=q, role=("rock", "light", "dark", "rock")[k], width=1.5 - k * 0.16, depth=1.5 - k * 0.16, taper=0.84, chamfer=0.3)
    m.prism("TailTipGlowA__core", radius=1.2, height=2.0, at=(0, 9.1, 4.6), role="glow", sides=6)
    for k in range(6):
        t = math.radians(k * 60 + 20)
        m.beam(f"TailTip__shard{k}", start=(math.cos(t) * 0.85, 9.1 + math.sin(t) * 0.85, 5.6), end=(math.cos(t) * 1.25, 9.1 + math.sin(t) * 1.25, 2.6 + 0.5 * (k % 2)), role=("rock", "light", "dark")[k % 3], width=1.05, depth=0.8, taper=0.3, chamfer=0.18)
    rift(m, "Rift1", (0, -3.0, 7.4), ((-90, 0.7, 4.2, 1.7), (-20, 0.8, 3.1, 1.4), (45, 0.7, 2.6, 1.3), (130, 0.7, 3.0, 1.4), (200, 0.8, 3.3, 1.4)))
    rift(m, "Rift2", (0.7, -1.4, 7.4), ((-60, 0.7, 3.8, 1.6), (20, 0.8, 2.8, 1.3), (110, 0.7, 2.4, 1.2), (200, 0.7, 3.0, 1.4)))
    rift(m, "Rift3", (-0.7, -1.4, 7.4), ((-120, 0.7, 3.6, 1.6), (160, 0.8, 2.9, 1.3), (70, 0.7, 2.5, 1.2), (-20, 0.7, 3.1, 1.4)))
    return m


BUILDERS = {
    "AshBat": bat,
    "BasaltArmadillo": armadillo,
    "BlueflameWolf": wolf,
    "FireSalamander": salamander,
    "MagmaBehemoth": behemoth,
    "ObsidianRam": ram,
    "Phoenix": phoenix,
    "VolcanoCrab": crab,
}

# Son feu reste bleu sous toutes les mutations : seul le pelage change
KEEP["BlueflameWolf"] = lambda c: c[..., 2] - c[..., 0] > 0.38  # noqa: F821
# Ses cornes restent de verre noir, rouges puis en fusion vers la pointe
KEEP["MagmaBehemoth"] = lambda c: (c[..., 0] - c[..., 1] > 0.36) & (c[..., 0] - c[..., 2] > 0.36)  # noqa: F821

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "AshBat": {
        "Body": (0, 0.3, 3.4),
        "Head": (0, -0.1, 5.0),
        "EarL": (1.95, -0.5, 8.4),
        "EarR": (-1.95, -0.5, 8.4),
        "WingL": (1.6, 0.8, 5.1),
        "WingR": (-1.6, 0.8, 5.1),
        "WingTipL": (5.6, -0.56, 8.14),
        "WingTipR": (-5.6, -0.56, 8.14),
        "LegBL": (1.15, -0.1, 1.5),
        "LegBR": (-1.15, -0.1, 1.5),
        "Tail": (0, 1.7, 1.9),
    },
    "BasaltArmadillo": {
        "Body": ARMADILLO_HUB,
        "Front": ARMADILLO_HUB,
        "Rear": ARMADILLO_HUB,
        "Head": (0, -2.9, 3.3),
        "EarL": (0.85, -3.45, 4.8),
        "EarR": (-0.85, -3.45, 4.8),
        "LegFL": (1.8, -1.6, 2.0),
        "LegFR": (-1.8, -1.6, 2.0),
        "LegBL": (1.8, 2.5, 2.0),
        "LegBR": (-1.8, 2.5, 2.0),
        "Tail": (0, 3.2, 3.1),
        "TailTip": (0, 5.4, 2.35),
    },
    "BlueflameWolf": {
        "Body": (0, 1.0, 6.4),
        "Head": (0, -3.4, 8.2),
        "Jaw": (0, -7.9, 7.1),
        "EarL": (1.45, -6.9, 10.4),
        "EarR": (-1.45, -6.9, 10.4),
        "LegFL": (2.1, -2.2, 7.4),
        "LegFR": (-2.1, -2.2, 7.4),
        "LegBL": (1.8, 3.3, 7.0),
        "LegBR": (-1.8, 3.3, 7.0),
        "Tail": (0, 4.8, 7.8),
        "Flare1": (0, -2.6, 4.9),
        "Flare2": (0.8, -1.0, 4.9),
        "Flare3": (-0.8, -0.8, 4.9),
        "Breath1": (0, -3.0, 7.7),
        "Breath2": (0, -2.8, 7.8),
        "Breath3": (0, -2.6, 7.9),
    },
    "FireSalamander": {
        "Body": (0, 1.2, 2.5),
        "Head": (0, -1.9, 3.6),
        "LegFL": (1.6, -0.9, 2.2),
        "LegFR": (-1.6, -0.9, 2.2),
        "LegBL": (1.6, 3.6, 2.2),
        "LegBR": (-1.6, 3.6, 2.2),
        "Tail": (0, 4.5, 2.6),
        "TailTip": (2.5, 8.7, 2.7),
    },
    "MagmaBehemoth": {
        "Body": (0, 4.6, 8.0),
        "Head": (0, -4.4, 10.4),
        "Jaw": (0, -9.5, 6.9),
        "EarL": (2.3, -8.6, 9.7),
        "EarR": (-2.3, -8.6, 9.7),
        "LegFL": (3.2, -3.1, 9.0),
        "LegFR": (-3.2, -3.1, 9.0),
        "ForearmL": (3.35, -3.5, 4.9),
        "ForearmR": (-3.35, -3.5, 4.9),
        "LegBL": (2.6, 5.2, 8.4),
        "LegBR": (-2.6, 5.2, 8.4),
        "Tail": (0, 7.2, 10.4),
        "TailTip": (0, 9.2, 7.2),
        "Puff1": (0.8, -9.8, 9.2),
        "Puff2": (-0.8, -9.8, 9.2),
        "Rift1": (0, -3.0, 7.4),
        "Rift2": (0.7, -1.4, 7.4),
        "Rift3": (-0.7, -1.4, 7.4),
    },
    "ObsidianRam": {
        "Body": (0, 0.6, 4.6),
        "Head": (0, -4.0, 7.2),
        "EarL": (1.7, -5.7, 8.6),
        "EarR": (-1.7, -5.7, 8.6),
        "LegFL": (1.85, -2.6, 3.9),
        "LegFR": (-1.85, -2.6, 3.9),
        "LegBL": (1.85, 3.3, 3.9),
        "LegBR": (-1.85, 3.3, 3.9),
        "Tail": (0, 5.2, 6.8),
    },
    "Phoenix": {
        "Body": (0, 0.6, 7.2),
        "Neck": (0, -1.4, 9.2),
        "Head": (0, -3.6, 14.2),
        "Jaw": (0, -6.1, 14.25),
        "WingL": (1.6, 0.5, 9.5),
        "WingR": (-1.6, 0.5, 9.5),
        "WingTipL": (6.0, 0.5, 11.8),
        "WingTipR": (-6.0, 0.5, 11.8),
        "LegBL": (1.5, 0.8, 6.2),
        "LegBR": (-1.5, 0.8, 6.2),
        "Tail": (0, 2.6, 6.5),
        "TailTip": (0, 7.9, 6.0),
        "Flare1": (0, 2.6, 6.5),
        "Flare2": (0.6, 2.3, 6.5),
        "Flare3": (-0.6, 2.3, 6.5),
        "Ash1": (0.3, 0.16, 7.0),
        "Ash2": (-0.3, 0.16, 7.0),
        "Ash3": (0.3, 0.7, 7.0),
        "Ash4": (-0.3, 0.7, 7.0),
    },
    "VolcanoCrab": {
        "Body": (0, 1.9, 2.2),
        "Head": (0, -1.8, 3.0),
        "StalkL": (0.85, -5.1, 4.2),
        "StalkR": (-0.85, -5.1, 4.2),
        "ArmL": (1.9, -3.5, 2.7),
        "ArmR": (-1.9, -3.5, 2.7),
        "ForearmL": (4.7, -4.9, 3.0),
        "ForearmR": (-4.7, -4.9, 3.0),
        "PincerL": (3.7, -6.9, 6.6),
        "PincerR": (-4.0, -6.69, 5.85),
        "LegFL": (2.1, -3.1, 2.5),
        "LegFR": (-2.1, -3.1, 2.5),
        "LegBL": (2.7, -1.2, 2.2),
        "LegBR": (-2.7, -1.2, 2.2),
        "Puff1": (0, 3.1, 12.5),
        "Puff2": (0.35, 3.7, 14.1),
        "Puff3": (-0.1, 4.6, 15.4),
        "Plume": (0, 2.45, 5.2),
        "Bomb1": (-0.88, 3.38, 6.4),
        "Bomb2": (-0.88, 1.62, 6.4),
        "Bomb3": (0.88, 1.62, 6.4),
        "Bomb4": (0.88, 3.38, 6.4),
    },
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "AshBat": {"EarL": "Head", "EarR": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "BasaltArmadillo": {"EarL": "Head", "EarR": "Head", "TailTip": "Tail"},
    "BlueflameWolf": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "Breath1": "Head", "Breath2": "Head", "Breath3": "Head"},
    "FireSalamander": {"TailTip": "Tail"},
    "MagmaBehemoth": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "Puff1": "Head", "Puff2": "Head", "ForearmL": "LegFL", "ForearmR": "LegFR", "TailTip": "Tail"},
    "ObsidianRam": {"EarL": "Head", "EarR": "Head"},
    "Phoenix": {"Head": "Neck", "Jaw": "Head", "WingTipL": "WingL", "WingTipR": "WingR", "TailTip": "Tail"},
    "VolcanoCrab": {
        "StalkL": "Head", "StalkR": "Head", "ArmL": "Head", "ArmR": "Head", "ForearmL": "ArmL", "ForearmR": "ArmR", "PincerL": "ForearmL", "PincerR": "ForearmR",
    },
}
