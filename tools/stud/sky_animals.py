import math

from mathutils import Euler, Vector

# Animaux des Cimes célestes (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par sky_animals.py). Chaque animal va dans ReplicatedStorage/Assets/Animals/<Id> ; son
# œuf en briques est dans sky_eggs.py (egg_kit.py). Ses animations sont dans Config/AnimalAnims.
# Le décor est blanc, bleu pâle et or : des robes franches et colorées, et pour chacun sa propre couleur de lumière.

WOLPERTINGER = dict(
    coat=fur("#D98545"), light=fur("#F2AE6C"), dark=fur("#A85C33"), cream=fur("#FFF0D6"), inner=flat("#FF9E8C"), blush=flat("#FF8A7A"),
    horn=flat("#7A4A3A"), hornLight=flat("#A06A4C"), deep=fur("#1F6F86"), teal=fur("#2FA6A8"), tip=flat("#FFE9B8"), petal=flat("#FFFDF2"), heart=flat("#FFC93C"),
    glow=flat("#4FD2FF"),
)

# Plumes bleu nuit ; `gold` (ventre), `metal` (bouts des plumes, comme du cuivre poli), `beak`. Dans la place, sa lumière (Neon) est à
# vérifier : le jaune vire au citron
ALICANTO = dict(
    navy=fur("#2C3F92"), light=fur("#4A63C4"), dark=fur("#1F2C6A"), gold=fur("#F5B73A"), pale=fur("#FFE08A"), metal=flat("#E39A3B"), shine=flat("#FFD27A"),
    beak=flat("#C97A2E"), beakDark=flat("#8E4F22"), leg=flat("#F08A3C"), ring=flat("#FFC54A"), blush=flat("#FF8FA6"), glow=flat("#FFC23A"),
)

# Laine rose franc (le décor a des arbres rose pâle), tête et pattes crème, chaussettes cacao ; sa lumière est violette : les gentianes
# qui poussent dans sa laine et la pointe de ses cornes (dans Studio, Neon #5A14D8 : le violet clair d'ici y vire au rose pâle)
DAHU = dict(
    wool=fur("#FF86B8"), light=fur("#FFB3D4"), dark=fur("#E05C98"), cream=fur("#FFE8CC"), shade=flat("#F2C79E"), sock=flat("#7A4A3A"), hoof=flat("#4A2C2A"),
    horn=flat("#A86F48"), ridge=flat("#D9A26A"), inner=flat("#FF9E8C"), blush=flat("#FF7F9E"), petal=flat("#5B4BE0"), stem=flat("#3FA65A"),
    strap=flat("#2F6FD6"), bell=flat("#F2B134"), bellDark=flat("#B97A1E"), glow=flat("#B56BFF"),
)


def tuft(m, name, at, way, long, wide, role, flat=0.6):
    # Mèche de pelage : large à la racine, en pointe
    m.beam(name, start=at, end=tuple(p + d * long for p, d in zip(at, way)), role=role, width=wide, depth=wide * flat, taper=0.28, chamfer=wide * 0.14)


def quill(m, piece, name, at, deg, long, wide, roles, s, depth=0.4, bow=9):
    # Plume plate dans le plan de l'aile, ouverte à `deg` degrés au-dessus de l'horizontale : trois segments qui
    # s'arquent un peu vers le bas, le dernier en pointe claire. `at` = (côté, hauteur, avancée)
    u, v, y = at
    for k, (part, w, end) in enumerate(((0.34, 0.85, 1.0), (0.34, 1.0, 0.92), (0.32, 0.92, 0.4))):
        t = math.radians(deg - bow * k)
        nu, nv = u + math.cos(t) * long * part, v + math.sin(t) * long * part
        back = 0.1 if k else 0  # les segments se chevauchent
        m.beam(f"{piece}__{name}{k}", start=(s * (u - (nu - u) * back), y, v - (nv - v) * back), end=(s * nu, y, nv), role=roles[k], width=depth, depth=wide * w, taper=end / w)
        u, v = nu, nv


def path(m, piece, name, points, role, width, end):
    # Suite de segments qui s'affinent de `width` à `end`
    n = len(points) - 1
    for k in range(n):
        a, b = (width + (end - width) * j / n for j in (k, k + 1))
        m.beam(f"{piece}__{name}{k}", start=points[k], end=points[k + 1], role=role, width=a, depth=a, taper=b / a, chamfer=a * 0.2)


def antler(m, side, s, cz):
    # Petit bois de cerf : un merrain qui s'ouvre puis se referme, deux andouillers ; chaque pointe est un cristal de ciel
    at = lambda x, y, z: (s * x, y, cz + z)  # noqa: E731
    path(m, "Head", f"horn{side}", [at(0.95, -1.2, 1.9), at(1.25, -1.35, 3.0), at(2.1, -1.4, 4.1), at(2.75, -1.35, 5.3)], "horn", 0.85, 0.58)
    path(m, "Head", f"tineA{side}", [at(1.2, -1.4, 2.75), at(1.05, -2.3, 3.25), at(1.1, -2.65, 3.9)], "hornLight", 0.6, 0.46)
    path(m, "Head", f"tineB{side}", [at(2.0, -1.4, 4.0), at(1.35, -1.45, 4.75), at(1.2, -1.45, 5.3)], "hornLight", 0.6, 0.46)
    m.prism(f"Head__burr{side}", radius=0.62, height=0.4, at=at(0.97, -1.2, 2.1), role="hornLight", sides=8)
    for k, (p, way, long, w) in enumerate((((2.75, -1.35, 5.2), (0.12, 0.02, 1), 1.25, 0.72), ((1.1, -2.65, 3.8), (0.02, -0.12, 1), 0.9, 0.58), ((1.2, -1.45, 5.2), (-0.1, 0, 1), 0.95, 0.58))):
        a = at(*p)
        mid = tuple(c + d * long * 0.35 for c, d in zip(a, (s * way[0], way[1], way[2])))
        top = tuple(c + d * long for c, d in zip(a, (s * way[0], way[1], way[2])))
        m.beam(f"HeadGlowA__tip{side}{k}a", start=a, end=mid, role="glow", width=w * 0.8, depth=w * 0.8, taper=1.25)
        m.beam(f"HeadGlowA__tip{side}{k}b", start=mid, end=top, role="glow", width=w, depth=w, taper=0.12)


def wolpertinger():
    # Wolpertinger (Mythique) : le lièvre des légendes alpines, dressé sur ses grandes pattes, trop fier pour sa taille :
    # bois de cerf, ailes de canard bien trop petites, deux petits crocs, un edelweiss derrière l'oreille.
    # Élément fantastique : la pointe de ses bois est en cristal bleu ciel lumineux
    m = new("Wolpertinger", **WOLPERTINGER)
    # Corps en poire, redressé : croupe large, poitrail étroit et gonflé
    m.box("Body__rump", size=(5.3, 5.0, 4.4), at=(0, 1.5, 3.0), role="coat", chamfer=1.35)
    m.box("Body__main", size=(4.6, 4.3, 4.6), at=(0, 0.35, 4.3), role="coat", chamfer=1.2, rot=(18, 0, 0))
    # Dos plus foncé, tacheté de clair comme un faon
    for k, (y, z, w, deg) in enumerate(((0.6, 6.45, 2.6, -8), (2.35, 5.5, 3.3, -38), (3.75, 4.25, 2.8, -58))):
        m.box(f"Body__saddle{k}", size=(w, 1.9, 0.7), at=(0, y, z), role="dark", chamfer=0.28, rot=(deg, 0, 0))
    for i, (x, y, z, w) in enumerate(((-0.85, 1.85, 6.05, 0.75), (0.8, 2.5, 5.6, 0.85), (-0.55, 3.2, 4.95, 0.85), (0.6, 3.85, 4.3, 0.75))):
        m.box(f"Body__spot{i}", size=(w, w, 0.5), at=(x, y, z), role="light", chamfer=0.16, rot=(-46, 0, 0))
    m.box("Body__belly", size=(3.3, 0.9, 2.6), at=(0, -1.35, 3.2), role="cream", chamfer=0.4)
    # Jabot crème, gonflé : de larges mèches qui se recouvrent comme des tuiles
    m.box("Body__bib", size=(3.1, 1.2, 2.4), at=(0, -1.65, 5.0), role="cream", chamfer=0.55)
    for r, (z, y, spots) in enumerate(((5.5, -2.05, (-1.3, -0.45, 0.45, 1.3)), (4.75, -2.2, (-0.9, 0, 0.9)), (4.1, -2.1, (-0.5, 0.5)))):
        for k, x in enumerate(spots):
            m.beam(f"Body__ruff{r}{k}", start=(x, y + 0.14 * abs(x), z), end=(x * 1.04, y - 0.12 + 0.14 * abs(x), z - 1.35), role="cream", width=1.1, depth=0.5, taper=0.42, chamfer=0.16)
    # Tête : grosse, joues larges
    cz = 8.5
    m.box("Head__main", size=(5.7, 4.7, 4.3), at=(0, -1.3, cz), role="coat", chamfer=1.3)
    m.box("Head__wide", size=(6.3, 3.5, 2.6), at=(0, -1.3, cz - 0.55), role="coat", chamfer=1.0)
    m.box("Head__crown", size=(2.2, 3.2, 0.6), at=(0, -0.9, cz + 2.0), role="dark", chamfer=0.25)
    m.box("Head__mask", size=(1.1, 0.5, 2.0), at=(0, -3.58, cz + 0.8), role="light", chamfer=0.2)
    for k, (x, high) in enumerate(((-0.55, 0.8), (0.05, 1.25), (0.6, 0.85))):
        tuft(m, f"Head__tuft{k}", (x, -2.2, cz + 1.85), (x * 0.4, -0.35, 1), high, 0.8, "light")
    eyes(m, 1.6, -3.6, cz + 0.15, 1.35, 1.85)
    m.box("Head__muzzle", size=(2.7, 1.2, 1.5), at=(0, -3.8, cz - 1.15), role="cream", chamfer=0.45)
    m.box("Head__nose", size=(0.95, 0.4, 0.6), at=(0, -4.45, cz - 0.65), role="inner", chamfer=0.16)
    m.box("Head__mouth", size=(1.5, 0.24, 0.2), at=(0, -4.37, cz - 1.4), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.95, 0.3, 0.55), at=(s * 2.2, -3.62, cz - 1.05), role="blush", chamfer=0.12)
        m.box(f"Head__brow{side}", size=(1.1, 0.35, 0.45), at=(s * 1.6, -3.55, cz + 1.45), role="cream", chamfer=0.14, rot=(0, -s * 16, 0))
        m.beam(f"Head__fang{side}", start=(s * 0.5, -4.36, cz - 1.45), end=(s * 0.47, -4.36, cz - 2.25), role="white", width=0.46, depth=0.34, taper=0.4)
        for k, (z, way) in enumerate(((-0.7, (0.9, 0.2, -0.25)), (-1.4, (0.75, 0.2, -0.6)))):
            tuft(m, f"Head__whisk{side}{k}", (s * 2.75, -1.6, cz + z), (s * way[0], way[1], way[2]), 1.35, 1.1, "light")
        antler(m, side, s, cz)
        # Oreilles de lièvre, ouvertes sur les côtés pour laisser la place aux bois ; bout noirci
        base, way = (s * 2.1, 0.2, cz + 1.2), (s * 0.76, 0.2, 0.62)
        at = [tuple(b + w * h for b, w in zip(base, way)) for h in (0, 1.7, 3.8, 5.3)]
        m.beam(f"Ear{side}__low", start=at[0], end=at[1], role="coat", width=1.55, depth=0.9, taper=1.3, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__mid", start=at[1], end=at[2], role="coat", width=2.0, depth=0.9, taper=0.82, chamfer=0.26, roll=90)
        m.beam(f"Ear{side}__tip", start=at[2], end=at[3], role="dark", width=1.66, depth=0.86, taper=0.3, chamfer=0.2, roll=90)
        inner = [(x, y - 0.42, z) for x, y, z in at]
        m.beam(f"Ear{side}__inA", start=inner[0], end=inner[1], role="inner", width=0.9, depth=0.32, taper=1.3, roll=90)
        m.beam(f"Ear{side}__inB", start=inner[1], end=tuple(p * 0.12 + q * 0.88 for p, q in zip(inner[1], inner[2])), role="inner", width=1.18, depth=0.32, taper=0.6, roll=90)
        # Ailes de canard, minuscules : épaule couverte de petites plumes, miroir sarcelle, bouts crème
        W = f"Wing{side}"
        m.box(f"{W}__arm", size=(2.1, 0.95, 1.5), at=(s * 3.0, 1.15, 5.75), role="deep", chamfer=0.35, rot=(0, -s * 28, 0))
        for k, (deg, long) in enumerate(((46, 3.3), (24, 3.4), (2, 3.0), (-20, 2.4))):
            quill(m, W, f"quill{k}", (2.9 - 0.12 * k, 5.95 - 0.42 * k, 1.3 + 0.12 * k), deg, long, 1.15, ("deep", "teal", "tip"), s)
        for k, (u, v) in enumerate(((2.7, 5.2), (3.35, 5.75), (3.9, 6.3))):
            m.box(f"{W}__cover{k}", size=(0.95, 0.4, 0.95), at=(s * u, 0.72, v), role="teal", chamfer=0.24, rot=(0, -s * 35, 0))
        # Pattes avant fines, bout crème
        m.box(f"LegF{side}__shin", size=(1.2, 1.25, 3.0), at=(s * 1.2, -1.35, 2.0), role="coat", chamfer=0.28)
        m.box(f"LegF{side}__paw", size=(1.4, 1.7, 0.8), at=(s * 1.2, -1.65, 0.4), role="cream", chamfer=0.24)
        # Pattes arrière de lièvre : cuisse ronde, très long pied
        m.box(f"LegB{side}__thigh", size=(1.8, 3.5, 3.3), at=(s * 2.65, 1.7, 2.6), role="coat", chamfer=0.75)
        m.box(f"LegB{side}__mark", size=(0.4, 1.7, 1.5), at=(s * 3.46, 1.9, 2.95), role="light", chamfer=0.18)
        m.box(f"LegB{side}__foot", size=(1.6, 4.1, 1.0), at=(s * 2.5, 0.2, 0.5), role="dark", chamfer=0.28)
        m.box(f"LegB{side}__toes", size=(1.66, 1.1, 0.9), at=(s * 2.5, -1.5, 0.46), role="cream", chamfer=0.26)
    # Edelweiss piqué devant l'oreille gauche
    fx, fy, fz = 2.45, -2.1, cz + 1.75
    for k in range(6):
        t = math.radians(k * 60 + 15)
        m.beam(f"Head__petal{k}", start=(fx, fy - 0.15, fz), end=(fx + math.cos(t) * 0.95, fy - 0.35, fz + math.sin(t) * 0.95), role="petal", width=0.8, depth=0.3, taper=0.6, chamfer=0.08, roll=90)
    m.box("Head__heart", size=(0.62, 0.4, 0.62), at=(fx, fy - 0.36, fz), role="heart", chamfer=0.2)
    # Queue : pompon crème, une mèche foncée dessus
    m.box("Tail__pom", size=(2.2, 2.1, 2.2), at=(0, 4.5, 3.3), role="cream", chamfer=0.8)
    tuft(m, "Tail__tuft", (0, 4.6, 4.0), (0, 0.55, 0.85), 1.3, 1.3, "dark")
    return m


def alicanto_feather(m, piece, name, start, way, long, wide, s, roles=("navy", "light", "metal"), depth=0.42):
    # Plume plate qui s'affine : trois segments, le dernier en métal ; `way` = direction (dans le repère de l'animal)
    n = math.sqrt(sum(c * c for c in way))
    way = tuple(c / n for c in way)
    at = start
    for k, (part, w, end) in enumerate(((0.38, 0.85, 1.0), (0.36, 1.0, 0.85), (0.26, 0.85, 0.5))):
        nxt = tuple(p + d * long * part for p, d in zip(at, way))
        m.beam(f"{piece}__{name}{k}", start=at, end=nxt, role=roles[k], width=wide * w, depth=depth, taper=end / w, chamfer=0.1)
        at = tuple(p - d * 0.12 for p, d in zip(nxt, way))


def alicanto():
    # Alicanto (Mythique) : l'oiseau des mines des légendes andines, qui se nourrit d'or. Il en a tant mangé qu'il est tout rond :
    # plumes bleu nuit, ventre d'or qui luit par endroits, plumes à bout de cuivre poli, yeux cerclés d'or, huppe à pointes de
    # lumière ; il est trop lourd pour voler
    m = new("Alicanto", **ALICANTO)
    # Corps : une boule, ventre d'or en écailles
    m.box("Body__main", size=(7.4, 7.0, 6.6), at=(0, 0.5, 4.3), role="navy", chamfer=2.5)
    m.box("Body__wide", size=(8.0, 5.6, 5.0), at=(0, 0.5, 4.2), role="navy", chamfer=1.9)
    # Ventre d'or : une mosaïque serrée de losanges posée sur la boule, en ovale ; l'or qu'il a mangé luit dans quelques-uns
    lit = {(1, 2), (3, 1), (3, 4), (5, 2)}
    for r in range(7):
        z = 6.1 - r * 0.68
        xs = [x * 1.0 - 2.5 for x in range(6)] if r % 2 else [x * 1.0 - 3.0 for x in range(7)]
        for k, x in enumerate(xs):
            if (x / 2.75) ** 2 + ((z - 4.05) / 2.45) ** 2 > 1:
                continue
            # La boule est plate devant (x ±2,08, z 2,6 à 6) puis fuit à 45°
            back = max(0.0, abs(x) - 2.08) + max(0.0, abs(z - 4.3) - 1.68)
            role = "glow" if (r, k) in lit else ("pale" if (r * 3 + k) % 5 == 0 else "gold")
            name = f"BodyGlowA__gem{r}{k}" if role == "glow" else f"Body__scale{r}{k}"
            m.box(name, size=(0.95, 0.5, 0.95), at=(x, -3.08 + back, z), role=role, chamfer=0.12, rot=(0, 45, 0))
    # Tête posée sur la boule, sans cou
    cz = 8.75
    m.box("Head__main", size=(5.2, 4.6, 4.2), at=(0, -1.3, cz), role="navy", chamfer=1.5)
    m.box("Head__cap", size=(3.4, 3.2, 1.0), at=(0, -0.9, cz + 1.75), role="dark", chamfer=0.4)
    m.box("Head__face", size=(4.0, 0.6, 2.6), at=(0, -3.4, cz - 0.1), role="light", chamfer=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__ring{side}", size=(1.95, 0.4, 2.35), at=(s * 1.25, -3.62, cz + 0.25), role="ring", chamfer=0.4)
        m.box(f"Head__cheek{side}", size=(0.9, 0.3, 0.5), at=(s * 1.85, -3.78, cz - 1.0), role="blush", chamfer=0.12)
        m.box(f"Head__brow{side}", size=(1.4, 0.4, 0.4), at=(s * 1.3, -3.62, cz + 1.65), role="dark", chamfer=0.12, rot=(0, -s * 4, 0))
        # Miettes d'or au coin du bec
        m.box(f"Head__crumb{side}", size=(0.4, 0.3, 0.4), at=(s * 0.82, -4.15, cz - 1.35), role="pale", chamfer=0.08)
    eyes(m, 1.25, -3.85, cz + 0.25, 1.2, 1.6)
    # Bec court et crochu, en deux : le haut avec la tête, le bas (Jaw) s'ouvre
    m.beam("Head__beak", start=(0, -3.7, cz - 0.35), end=(0, -5.25, cz - 0.95), role="beak", width=1.7, depth=1.25, taper=0.32, chamfer=0.2)
    m.beam("Head__hook", start=(0, -5.0, cz - 0.85), end=(0, -5.35, cz - 1.45), role="beakDark", width=0.62, depth=0.6, taper=0.4, chamfer=0.1)
    m.box("Jaw__low", size=(1.3, 1.2, 0.5), at=(0, -4.2, cz - 1.3), role="beakDark", chamfer=0.16)
    # Huppe : trois plumes qui se recourbent vers l'arrière, la pointe luit
    for k, (x, lean, long) in enumerate(((-0.7, -8, 2.6), (0, 0, 3.2), (0.7, 8, 2.6))):
        a = (x, -1.6, cz + 1.9)
        b = (x + lean * 0.03, -1.3, cz + 1.9 + long * 0.6)
        c = (x + lean * 0.07, -0.3, cz + 1.9 + long)
        m.beam(f"Head__crest{k}a", start=a, end=b, role="light", width=0.8, depth=0.5, taper=0.9, chamfer=0.1)
        m.beam(f"Head__crest{k}b", start=b, end=c, role="light", width=0.72, depth=0.48, taper=0.75, chamfer=0.1)
        m.beam(f"HeadGlowA__crest{k}", start=c, end=(x + lean * 0.09, 0.45, cz + 1.95 + long * 1.18), role="glow", width=0.62, depth=0.46, taper=0.3)
    for side, s in (("L", 1), ("R", -1)):
        # Ailes pliées sur les flancs : couvertures rondes, rémiges à bout de cuivre qui descendent vers la queue
        W = f"Wing{side}"
        m.box(f"{W}__cover", size=(1.0, 4.2, 3.4), at=(s * 3.95, 0.2, 5.1), role="light", chamfer=0.45, rot=(-14, 0, -s * 6))
        m.beam(f"{W}__edge", start=(s * 4.2, -1.6, 6.3), end=(s * 4.2, 1.9, 6.75), role="metal", width=0.45, depth=0.5, taper=0.7, chamfer=0.12)
        for k, (z, long) in enumerate(((5.6, 6.2), (4.7, 5.6), (3.8, 4.8))):
            alicanto_feather(m, W, f"quill{k}", (s * (4.1 - 0.1 * k), -0.8 + 0.3 * k, z), (s * 0.05, 1, -0.42 - 0.08 * k), long, 1.25, s)
        # Pattes courtes, trois doigts devant, un derrière
        L = f"LegB{side}"
        m.beam(f"{L}__shin", start=(s * 1.5, 0.45, 3.3), end=(s * 1.55, 0.1, 0.3), role="leg", width=0.75, depth=0.75, chamfer=0.15)
        for k, deg in enumerate((-30, 0, 30)):
            t = math.radians(deg)
            m.beam(f"{L}__toe{k}", start=(s * 1.55, 0.0, 0.25), end=(s * 1.55 + math.sin(t) * 1.25, -math.cos(t) * 1.25, 0.25), role="leg", width=0.42, depth=0.42, taper=0.6, chamfer=0.08)
        m.beam(f"{L}__heel", start=(s * 1.55, 0.2, 0.25), end=(s * 1.55, 0.95, 0.25), role="leg", width=0.4, depth=0.4, taper=0.6)
    # Queue en grand éventail dressé derrière lui, qu'on voit de face : neuf plumes, un œil d'or près du bout
    for k in range(9):
        deg = (k - 4) * 18
        t = math.radians(deg)
        long = 8.6 - 0.45 * abs(k - 4)
        way = (math.sin(t) * 0.95, 0.3, math.cos(t))
        start = (math.sin(t) * 0.4, 3.6, 4.4)
        alicanto_feather(m, "Tail", f"fan{k}", start, way, long, 2.05, 1, roles=("dark", "navy", "metal"), depth=0.36)
        n = math.sqrt(sum(c * c for c in way))
        eye = tuple(p + d / n * long * 0.66 + (0, 0.22, 0)[i] for i, (p, d) in enumerate(zip(start, way)))
        m.beam(f"Tail__eye{k}", start=tuple(p - d / n * 0.4 for p, d in zip(eye, way)), end=tuple(p + d / n * 0.4 for p, d in zip(eye, way)), role="gold", width=0.95, depth=0.5, chamfer=0.16)
    return m


class Placed:
    # Le même modèle, penché de `tilt` degrés autour de `pivot` (le côté gauche monte si tilt < 0), puis décalé de `by`
    def __init__(self, m, pivot=(0, 0, 0), tilt=0, by=(0, 0, 0)):
        self.m, self.pivot, self.tilt, self.by = m, pivot, tilt, by

    def at(self, p):
        t = math.radians(self.tilt)
        x, y, z = (c - o for c, o in zip(p, self.pivot))
        q = (x * math.cos(t) + z * math.sin(t), y, -x * math.sin(t) + z * math.cos(t))
        return tuple(c + o + d for c, o, d in zip(q, self.pivot, self.by))

    def turned(self, o):
        o = {n: self.at(v) if n in ("at", "start", "end") else v for n, v in o.items()}
        if self.tilt and "at" in o:
            own = Euler([math.radians(a) for a in o.get("rot") or (0, 0, 0)]).to_matrix()
            whole = Euler((0, math.radians(self.tilt), 0)).to_matrix() @ own
            o["rot"] = tuple(math.degrees(a) for a in whole.to_euler())
        return o

    def box(self, name, **o):
        self.m.box(name, **self.turned(o))

    def beam(self, name, **o):
        self.m.beam(name, **self.turned(o))

    def prism(self, name, **o):
        self.m.prism(name, **self.turned(o))


def gentian(m, piece, name, at, out, size=1.0):
    # Gentiane : cinq pétales ouverts autour de `out` (direction qui sort de la laine), le cœur luit
    n = Vector(out).normalized()
    u = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.8 else Vector((0, 1, 0))).normalized()
    v = n.cross(u)
    c = Vector(at)
    for k in range(5):
        t = math.radians(90 + 72 * k)
        way = u * math.cos(t) + v * math.sin(t)
        m.beam(f"{piece}__{name}p{k}", start=tuple(c + way * 0.12 * size), end=tuple(c + (way * 0.95 + n * 0.22) * size), role="petal", width=0.62 * size, depth=0.34 * size, taper=1.45, chamfer=0.1)
    m.beam(f"{piece}GlowA__{name}", start=tuple(c - n * 0.1 * size), end=tuple(c + n * 0.42 * size), role="glow", width=0.6 * size, depth=0.6 * size, taper=0.8, chamfer=0.08)


def dahu():
    # Dahu (Exotique) : la chèvre des farces de montagne, aux pattes plus courtes d'un côté à force de tourner autour des sommets.
    # Sur du plat elle penche, et garde la tête droite, l'air sûre d'elle : laine rose en nuage où poussent des gentianes, grandes
    # cornes annelées, cloche au cou, une fleur au coin des lèvres. Élément fantastique : gentianes et pointes de cornes luisent
    m = new("Dahu", **DAHU)
    b = Placed(m, (0, 0, 5.4), -22)
    # Nuage de laine : un cœur, et des boules serrées tout autour, plus claires en haut, plus foncées dessous
    mid, half = (0, 0.9, 6.7), (3.0, 4.0, 2.7)
    b.box("Body__main", size=(6.0, 7.8, 5.2), at=mid, role="wool", chamfer=1.6)
    k = 0
    for elev, n, w, role, turn in ((-34, 9, 2.35, "dark", 0), (6, 10, 2.75, "wool", 18), (44, 8, 2.6, "light", 0), (80, 2, 2.7, "light", 90)):
        for i in range(n):
            t, e = math.radians(360 * i / n + turn), math.radians(elev)
            out = (math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e))
            size = w * (1 + 0.1 * ((k * 5) % 3 - 1))
            b.box(f"Body__puff{k}", size=(size, size, size * 0.92), at=tuple(c + h * o * 0.93 for c, h, o in zip(mid, half, out)), role=role, chamfer=size * 0.29, rot=(0, 0, math.degrees(t) + 8 * (k % 3)))
            k += 1
    # Gentianes dans la laine
    for i, (deg, elev, size) in enumerate(((62, 34, 1.05), (112, 8, 0.9), (150, 48, 1.0), (-70, 30, 1.0), (-118, 12, 1.05), (-160, 40, 0.85))):
        t, e = math.radians(deg), math.radians(elev)
        out = (math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e))
        gentian(b, "Body", f"bloom{i}", tuple(c + (h + 1.1) * o for c, h, o in zip(mid, half, out)), out, size)
    # Queue : un pompon dressé
    b.beam("Tail__root", start=(0, 4.6, 7.6), end=(0, 6.0, 8.5), role="wool", width=1.3, depth=1.3, chamfer=0.3)
    b.box("Tail__pom", size=(2.1, 2.0, 2.0), at=(0, 6.4, 8.8), role="light", chamfer=0.6)
    b.box("Tail__pomTip", size=(1.3, 1.2, 1.2), at=(0, 6.8, 9.8), role="light", chamfer=0.36)
    # Cou, collier et cloche
    b.box("Body__neck", size=(3.4, 2.8, 3.2), at=(0, -3.3, 8.2), role="wool", chamfer=0.9)
    h = Placed(m, by=(-1.15, 0, 0))
    h.box("Body__strap", size=(3.7, 3.3, 0.8), at=(0, -3.55, 7.2), role="strap", chamfer=0.3)
    h.box("Bell__ring", size=(0.7, 0.4, 0.7), at=(0, -5.30, 7.0), role="bellDark", chamfer=0.14)
    h.prism("Bell__cup", radius=0.85, height=0.8, at=(0, -5.50, 6.3), role="bell", sides=8)
    h.prism("Bell__lip", radius=1.12, height=0.5, at=(0, -5.50, 5.75), role="bell", sides=8)
    h.box("Bell__clapper", size=(0.5, 0.5, 0.6), at=(0, -5.50, 5.35), role="bellDark", chamfer=0.14)
    # Tête droite, malgré le corps penché
    cz = 9.9
    h.box("Head__main", size=(4.5, 4.2, 4.1), at=(0, -5.1, cz), role="cream", chamfer=1.15)
    h.box("Head__muzzle", size=(3.2, 1.7, 1.9), at=(0, -7.3, cz - 0.95), role="cream", chamfer=0.6)
    h.box("Head__nose", size=(1.3, 0.4, 0.65), at=(0, -8.2, cz - 0.4), role="blush", chamfer=0.18)
    h.box("Head__mouth", size=(1.5, 0.2, 0.22), at=(0.1, -8.15, cz - 1.3), role="ink", rot=(0, -8, 0))
    h.beam("Head__beard", start=(0, -7.2, cz - 1.7), end=(0, -7.0, cz - 3.2), role="shade", width=1.2, depth=0.9, taper=0.3, chamfer=0.16)
    eyes(h, 1.3, -7.15, cz + 0.5, 1.1, 1.5)
    for side, s in (("L", 1), ("R", -1)):
        h.box(f"Head__cheek{side}", size=(0.75, 0.3, 0.5), at=(s * 1.75, -7.2, cz - 0.62), role="blush", chamfer=0.12)
        # Une paupière tombante, l'autre sourcil levé : l'air sûre d'elle
        h.box(f"Head__lid{side}", size=(1.4, 0.55, 0.42), at=(s * 1.3, -7.3, cz + (1.2 if s > 0 else 1.62)), role="shade", chamfer=0.12, rot=(0, 0 if s > 0 else 9, 0))
    # Toupet de laine entre les cornes, une gentiane piquée dedans
    for i, (x, y, z, w) in enumerate(((0, -6.3, 2.15, 2.0), (1.15, -5.7, 2.2, 1.7), (-1.15, -5.7, 2.2, 1.7), (0, -4.6, 2.5, 2.3), (0, -3.5, 1.6, 2.4), (1.6, -3.9, 0.9, 2.0), (-1.6, -3.9, 0.9, 2.0))):
        h.box(f"Head__mop{i}", size=(w, w, w * 0.9), at=(x, y, cz + z), role="light" if i < 4 else "wool", chamfer=w * 0.29, rot=(0, 0, 10 * (i % 3 - 1)))
    gentian(h, "Head", "bloom", (-1.35, -6.75, cz + 2.35), (-0.45, -0.8, 0.4), 0.85)
    # Fleur au coin des lèvres
    h.beam("Head__stem", start=(0.75, -8.0, cz - 1.25), end=(2.5, -8.75, cz - 1.0), role="stem", width=0.28, depth=0.28)
    gentian(h, "Head", "snack", (2.6, -8.8, cz - 0.95), (0.6, -0.75, 0.3), 0.7)
    for side, s in (("L", 1), ("R", -1)):
        # Grandes cornes annelées, qui montent puis s'enroulent vers l'arrière et l'extérieur
        pts = [(0.95, -4.9, 1.9), (1.25, -4.7, 3.4), (1.75, -3.9, 4.55), (2.4, -2.75, 4.95), (3.0, -1.7, 4.5)]
        pts = [(s * x, y, cz + z) for x, y, z in pts]
        path(h, "Head", f"horn{side}", pts, "horn", 1.3, 0.8)
        for i in range(8):
            f = 0.35 + i * 0.46
            a, c = pts[int(f)], pts[int(f) + 1]
            at = [p + (q - p) * (f - int(f)) for p, q in zip(a, c)]
            way = Vector(c) - Vector(a)
            way.normalize()
            w = 1.3 - 0.125 * f + 0.22
            h.beam(f"Head__ridge{side}{i}", start=tuple(p - d * 0.14 for p, d in zip(at, way)), end=tuple(p + d * 0.14 for p, d in zip(at, way)), role="ridge", width=w, depth=w, chamfer=0.18)
        a, c = Vector(pts[-2]), Vector(pts[-1])
        way = (c - a).normalized() + Vector((s * 0.15, 0, -0.1))
        h.beam(f"HeadGlowA__tip{side}", start=tuple(c - way * 0.1), end=tuple(c + way * 1.35), role="glow", width=0.82, depth=0.82, taper=0.15, chamfer=0.1)
        # Oreilles tombantes
        E = f"Ear{side}"
        h.beam(f"{E}__main", start=(s * 1.9, -4.8, cz + 0.8), end=(s * 4.1, -5.0, cz - 0.1), role="cream", width=1.35, depth=0.7, taper=0.6, chamfer=0.2)
        h.beam(f"{E}__inner", start=(s * 2.2, -5.2, cz + 0.65), end=(s * 3.75, -5.35, cz + 0.02), role="inner", width=0.75, depth=0.3, taper=0.6)
    # Pattes : longues à gauche, courtes à droite ; chaussette cacao et sabot fendu
    for side, s, x, hip in (("L", 1, 2.25, 5.6), ("R", -1, -1.75, 3.9)):
        for end, y in (("F", -1.9), ("B", 3.6)):
            L = f"Leg{end}{side}"
            m.beam(f"{L}__upper", start=(x, y, hip), end=(x, y, 1.6), role="cream", width=1.55, depth=1.6, taper=0.82, chamfer=0.35)
            # Culotte de laine, qui fond la patte dans le nuage
            m.box(f"{L}__puff", size=(2.5, 2.7, 2.1), at=(x - s * 0.1, y, hip - 0.75), role="dark", chamfer=0.72)
            m.box(f"{L}__sock", size=(1.5, 1.55, 1.2), at=(x, y - 0.03, 1.25), role="sock", chamfer=0.3)
            for j in (-1, 1):
                m.box(f"{L}__hoof{j + 1}", size=(0.82, 1.75, 0.75), at=(x + j * 0.42, y - 0.15, 0.375), role="hoof", chamfer=0.2)
    return m


BUILDERS = {
    "Alicanto": alicanto,
    "Dahu": dahu,
    "Wolpertinger": wolpertinger,
}

# Centres de rotation des pièces (Blender), pour rig-animal.lua
PIVOTS = {
    "Dahu": {
        "Body": (0.2, 0.9, 4.2), "Head": (-1.15, -3.6, 8.8), "EarL": (0.75, -4.8, 10.7), "EarR": (-3.05, -4.8, 10.7), "Bell": (-1.15, -5.2, 7.2),
        "LegFL": (2.35, -1.9, 5.0), "LegBL": (2.35, 3.6, 5.0), "LegFR": (-1.75, -1.9, 3.6), "LegBR": (-1.75, 3.6, 3.6), "Tail": (-0.75, 4.7, 7.6),
    },
    "Alicanto": {
        "Body": (0, 0.5, 2.0), "Head": (0, -1.2, 7.0), "Jaw": (0, -3.7, 7.55), "WingL": (3.7, -0.8, 6.1), "WingR": (-3.7, -0.8, 6.1),
        "LegBL": (1.5, 0.4, 1.9), "LegBR": (-1.5, 0.4, 1.9), "Tail": (0, 3.2, 4.8),
    },
    "Wolpertinger": {
        "Body": (0, 1.0, 3.0), "Head": (0, -0.6, 6.7), "EarL": (2.1, 0.2, 9.7), "EarR": (-2.1, 0.2, 9.7),
        "WingL": (2.2, 1.15, 5.5), "WingR": (-2.2, 1.15, 5.5),
        "LegFL": (1.2, -1.2, 3.3), "LegFR": (-1.2, -1.2, 3.3), "LegBL": (2.5, 2.0, 2.2), "LegBR": (-2.5, 2.0, 2.2),
        "Tail": (0, 3.7, 3.3),
    },
}
PARENTS = {
    "Dahu": {"EarL": "Head", "EarR": "Head"},
    "Alicanto": {"Jaw": "Head"},
    "Wolpertinger": {"EarL": "Head", "EarR": "Head"},
}
