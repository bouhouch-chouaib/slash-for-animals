import math

from mathutils import Euler, Matrix, Vector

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

# Bleu roi (l'Alicanto est bleu nuit), museau et bas des pattes bleu glace, sabots et harnais d'or. Crinière, queue et bouts des ailes :
# l'aurore boréale, du vert au turquoise puis au violet, jamais toutes les couleurs de l'arc-en-ciel. Sa lumière est verte
# (dans Studio, Neon #1FE05A : le vert d'ici y vire au cyan)
PEGASUS = dict(
    coat=fur("#2F63E6"), light=fur("#5B8CFF"), dark=fur("#2347B0"), ice=fur("#BFE3FF"), iceFlat=flat("#A6D2F7"), hole=flat("#3E5E9E"), inner=flat("#8FC2FF"), blush=flat("#FF8FB0"),
    sky=flat("#8CC6FF"), mint=flat("#86F5B6"), green=flat("#34DE8A"), teal=flat("#22BFC0"), violet=flat("#8A5CF0"), gold=flat("#F5B83A"), goldDark=flat("#C07F22"), glow=flat("#4DFFA0"),
)

# Turquoise franc et ventre crème (le Pégase a le bleu roi) ; sur le dos, une île d'herbe vive, un arbre rose. Sa lumière est rose : les
# fleurs de l'arbre et les taches de ses flancs (dans Studio, Neon #FF3D6E : le rose d'ici y vire au mauve). `r0`…`r5` : le jet d'arc-en-ciel, caché dans la tête au repos
CLOUD_WHALE = dict(
    teal=fur("#1FB5B8"), light=fur("#57D6CB"), dark=fur("#14808F"), cream=fur("#FFF0D2"), groove=flat("#E6C795"), lip=flat("#0F6170"), blush=flat("#FF8FA6"),
    grass=fur("#6CCB4A"), grassDark=fur("#469E3C"), earth=fur("#9A6A44"), earthDark=fur("#74492F"), water=flat("#3FA9F5"), foam=flat("#CDEEFF"),
    trunk=flat("#7A4A3A"), bloom=fur("#FF7FB2"), bloomLight=fur("#FFA9CC"), bloomDark=fur("#E0558F"), wall=flat("#FFE7BE"), roof=flat("#E8533F"), door=flat("#8E4F22"), lamp=flat("#FFC93C"),
    cloud=fur("#D8E9FB"), cloudShade=fur("#B4D0EE"), glow=flat("#FF5FA8"),
    r0=flat("#FF4D4D"), r1=flat("#FF9A2E"), r2=flat("#FFD93B"), r3=flat("#4CD964"), r4=flat("#3FA9F5"), r5=flat("#8A5CF0"),
)

# Violet d'orage, ventre lilas, rayures en éclairs jaunes (mates) ; nuages et plumes gris bleuté. Sa lumière est jaune électrique : yeux,
# éclair du front, éclairs des ailes et du bout de la queue
THUNDER_TIGER = dict(
    coat=fur("#5B34B5"), light=fur("#7C55DB"), dark=fur("#3E2288"), deep=fur("#2A1762"), lilac=fur("#D3BEFF"), bolt=flat("#FFC41F"), claw=flat("#FFD966"),
    storm=fur("#5C6688"), stormLight=fur("#8590B5"), stormDark=fur("#3D4565"), quill=fur("#6E7BC4"), quillDark=fur("#4A4F96"),
    maw=flat("#5A1030"), tongue=flat("#FF6F91"), nose=flat("#1E1038"), tooth=flat("#FFF6E0"), mask=flat("#1E1038"), glow=flat("#FFE22E"),
)

# Gris orage tirant sur le bleu, poitrail clair barré, pointes cramoisies ; pattes et bec ocre. Sa lumière est rouge : yeux, griffes et
# éclairs des nuages
STORM_ROC = dict(
    slate=fur("#4A5878"), dark=fur("#2B3450"), steel=fur("#7286AD"), pale=fur("#C3CFE6"), bar=fur("#8C9CC0"), red=fur("#C8243C"),
    foot=flat("#E39A2E"), footLight=flat("#F7BE55"), beak=flat("#F0A232"), claw=flat("#2A2030"),
    cloud=fur("#434B69"), cloudLight=fur("#606A8C"), cloudDark=fur("#343B59"), maw=flat("#5A1030"), tongue=flat("#FF6F91"), mask=flat("#171425"), glow=flat("#FF3A24"),
)


# Plaques bleu nuit bordées d'or, voiles bleu roi. Sa lumière est orange, comme un soleil couchant : yeux, cœur et éclats du soleil brisé
# (dans le jeu, le Neon jaunit l'orange : ses pièces lumineuses y sont en #FF5608)
ZENITH_DRAGON = dict(
    night=fur("#222F74"), royal=fur("#2F45A3"), royalLight=fur("#5573D8"), veil=flat("#4866D2"), veilDark=flat("#26367F"), gold=fur("#F0AE2C"), goldLight=fur("#FFD468"), ember=flat("#D9701F"),
    maw=flat("#5A1030"), tongue=flat("#FF6F91"), tooth=flat("#FFF6E0"), mask=flat("#171425"), glow=flat("#FF8A1C"),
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


def blade(m, name, start, end, normal, role, wide, thick, taper=1.0, chamfer=0.0):
    # Lame plate de `start` à `end`, dont la tranche fine suit `normal`
    a, b = Vector(start), Vector(end)
    z = (b - a).normalized()
    x = Vector(normal).cross(z).normalized()
    y = z.cross(x)
    turn = Matrix((x, y, z)).transposed()
    m.box(name, size=(wide, thick, (b - a).length), at=tuple(a), role=role, taper=taper, chamfer=chamfer, rot=[math.degrees(c) for c in turn.to_euler("XYZ")], pivot="bottom")


def ribbon(m, piece, name, points, normal, roles, wide, thick, end=0.25):
    # Ruban d'aurore : il suit `points` en s'affinant vers sa pointe, une couleur par tronçon
    n = len(points) - 1
    for k in range(n):
        a, b = Vector(points[k]), Vector(points[k + 1])
        w0, w1 = (wide * (1 - (1 - end) * (j / n) ** 1.5) for j in (k, k + 1))
        blade(m, f"{piece}__{name}{k}", tuple(a - (b - a) * (0.1 if k else 0)), tuple(b), normal, roles[min(k, len(roles) - 1)], w0, thick * (1 - 0.1 * k), w1 / w0, 0.1)


def pegasus_wing(m, side, s):
    # Aile levée en V et portée vers l'arrière : le bras et les plumes courtes (Wing), puis la main et les cinq grandes plumes (WingTip)
    lean, back = math.radians(34), math.radians(20)
    up = Vector((s * math.sin(lean), math.sin(back) * math.cos(lean), math.cos(back) * math.cos(lean))).normalized()
    rear = Vector((s * 0.2, 1, 0))
    rear = (rear - up * rear.dot(up)).normalized()
    out = up.cross(rear).normalized() * s
    root = Vector((s * 2.0, -0.9, 8.3))
    at = lambda u, b, h=0.0: root + up * u + rear * b + out * h  # noqa: E731
    W, T = f"Wing{side}", f"WingTip{side}"

    def feather(piece, name, u, b, deg, long, wide, roles, h, thick=0.36):
        # `deg` : 0 = dans le sens du bras, 90 = vers l'arrière ; les trois tronçons s'arquent vers l'arrière
        for k, (part, w, end) in enumerate(((0.4, 0.86, 1.16), (0.34, 1.0, 0.9), (0.26, 0.9, 0.3))):
            t = math.radians(deg + 7 * k)
            nu, nb = u + math.cos(t) * long * part, b + math.sin(t) * long * part
            lap = 0.12 if k else 0
            blade(m, f"{piece}GlowA__{name}{k}" if roles[k] == "glow" else f"{piece}__{name}{k}", tuple(at(u - (nu - u) * lap, b - (nb - b) * lap, h)), tuple(at(nu, nb, h)), out, roles[k], wide * w, thick, end, 0.08)
            u, b = nu, nb

    blade(m, f"{W}__arm", tuple(at(-1.0, 0.3)), tuple(at(4.3, -0.9)), out, "coat", 2.1, 1.35, 0.8, 0.4)
    m.box(f"{W}__shoulder", size=(2.1, 3.0, 2.7), at=tuple(at(0, 0.5)), role="coat", chamfer=0.7)
    for k in range(4):
        feather(W, f"long{k}", 0.2 + 1.2 * k, 0.6 - 0.2 * k, 98 - 10 * k, 4.7 + 0.5 * k, 1.75, ("light", "sky", "teal"), -0.1 + 0.2 * (k % 2), 0.42)
    for k in range(3):
        for n, h in enumerate((0.5, -0.5)):
            feather(W, f"short{k}{n}", 0.4 + 1.4 * k, 0.2 - 0.2 * k, 94 - 9 * k, 2.8, 1.75, ("coat", "coat", "light"), h, 0.34)
    blade(m, f"{T}__hand", tuple(at(3.9, -0.8)), tuple(at(6.6, 0.1)), out, "coat", 1.75, 1.2, 0.65, 0.34)
    for k in range(5):
        f = k / 4
        feather(T, f"long{k}", 6.2 - 2.1 * f, 0.1 - 0.6 * f, 10 + 13 * k, 7.0 - 0.35 * k, 1.75, ("light", "sky", "glow"), -0.1 + 0.2 * (k % 2), 0.42)
    for k in range(3):
        for n, h in enumerate((0.46, -0.46)):
            feather(T, f"short{k}{n}", 6.0 - 0.8 * k, 0.1 - 0.25 * k, 16 + 17 * k, 3.2, 1.65, ("coat", "coat", "light"), h, 0.32)


def pegasus():
    # Pégase (Exotique) : cheval ailé bleu roi, haut sur pattes, encolure arquée et grandes ailes levées. Élément fantastique : sa crinière
    # et sa queue sont une aurore boréale qui flotte, du vert au violet ; le bout des grandes plumes et l'éclat du front luisent
    # vert. Harnais et sabots d'or
    m = new("Pegasus", **PEGASUS)
    veil = (("green", "green", "teal", "violet", "violet"), ("mint", "green", "green", "teal", "violet"))
    m.box("Body__main", size=(4.3, 7.0, 4.0), at=(0, 0.9, 7.0), role="coat", chamfer=1.5)
    m.box("Body__rump", size=(5.0, 3.9, 4.7), at=(0, 3.5, 7.1), role="coat", chamfer=1.75)
    m.box("Body__chest", size=(4.7, 3.7, 4.9), at=(0, -2.3, 7.3), role="coat", chamfer=1.75)
    m.box("Body__belly", size=(2.6, 4.0, 0.5), at=(0, 0.7, 4.86), role="light", chamfer=0.2)
    # Étoiles claires sur la croupe
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, w) in enumerate(((3.6, 7.7, 0.8), (4.4, 6.7, 0.5), (2.7, 6.6, 0.45))):
            m.box(f"Body__star{side}{k}", size=(0.3, w, w), at=(s * 2.42, y, z), role="iceFlat", rot=(45, 0, 0))
    # Harnais d'or et sa pierre
    m.box("Body__strap", size=(4.95, 0.8, 5.15), at=(0, -1.8, 7.3), role="gold", chamfer=1.75)
    m.box("Body__setting", size=(1.5, 0.5, 1.5), at=(0, -4.15, 7.0), role="gold", rot=(0, 45, 0), chamfer=0.12)
    m.box("BodyGlowA__gem", size=(0.85, 0.4, 0.85), at=(0, -4.4, 7.0), role="glow", rot=(0, 45, 0))
    # Encolure arquée (Head) et tête
    m.beam("Head__neck", start=(0, -2.1, 7.9), end=(0, -3.9, 10.6), role="coat", width=3.3, depth=3.9, taper=0.88, chamfer=0.95)
    m.beam("Head__nape", start=(0, -3.7, 10.0), end=(0, -5.0, 13.2), role="coat", width=3.0, depth=3.2, taper=0.9, chamfer=0.85)
    cy, cz = -5.9, 13.0
    m.box("Head__main", size=(3.9, 4.1, 3.8), at=(0, cy, cz), role="coat", chamfer=1.05)
    m.box("Head__muzzle", size=(2.9, 2.2, 2.1), at=(0, cy - 2.75, cz - 0.95), role="ice", chamfer=0.65)
    m.box("Head__mouth", size=(1.3, 0.2, 0.2), at=(0, cy - 3.88, cz - 1.45), role="hole")
    m.box("Head__blaze", size=(0.95, 0.3, 1.9), at=(0, cy - 2.05, cz + 0.25), role="ice", chamfer=0.1)
    eyes(m, 1.18, cy - 2.05, cz + 0.55, 1.0, 1.35)
    m.box("HeadGlowA__star", size=(0.85, 0.4, 0.85), at=(0, cy - 2.05, cz + 1.25), role="glow", rot=(0, 45, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.36, 0.2, 0.42), at=(s * 0.62, cy - 3.87, cz - 0.65), role="hole", chamfer=0.06)
        m.box(f"Head__blush{side}", size=(0.6, 0.25, 0.42), at=(s * 1.6, cy - 2.05, cz - 0.45), role="blush", chamfer=0.1)
        E = f"Ear{side}"
        m.beam(f"{E}__main", start=(s * 1.15, cy + 0.5, cz + 1.5), end=(s * 1.8, cy + 0.5, cz + 3.3), role="coat", width=1.35, depth=0.8, taper=0.3, chamfer=0.15)
        m.beam(f"{E}__inner", start=(s * 1.22, cy + 0.06, cz + 1.8), end=(s * 1.68, cy + 0.12, cz + 2.8), role="inner", width=0.7, depth=0.25, taper=0.4)
    # Toupet : deux mèches qui tombent de part et d'autre de l'éclat
    for k, (x, pts) in enumerate(((0.5, ((0.3, 0.2, 1.9), (0.9, -1.4, 2.6), (1.6, -2.3, 1.9), (2.1, -2.5, 0.9))), (-0.5, ((-0.3, 0.2, 1.9), (-0.8, -1.4, 2.8), (-1.4, -2.4, 2.3), (-1.7, -2.6, 1.5))))):
        ribbon(m, "Head", f"fore{k}", [(px, cy + py, cz + pz) for px, py, pz in pts], (0, -0.6, 1), ("green", "green", "teal"), 1.7, 0.7)
    # Crinière : de larges rubans partent de la crête, gonflent vers le haut puis ondulent vers l'arrière comme un voile de lumière
    crest = [(cy + 0.6, cz + 1.75, 1.0), (cy + 1.8, cz + 1.0, 1.12), (cy + 2.5, cz - 0.6, 1.05), (cy + 3.1, cz - 2.2, 0.85)]
    for k, (y, z, long) in enumerate(crest):
        for side, s in (("L", 1), ("R", -1)):
            up = long * (1.0 if (k % 2 == 0) == (s > 0) else 0.84)
            wave = 0.35 * (1 if (k + (s > 0)) % 2 else -1)
            pts = [(0.3, -0.5, -0.5), (0.75, 1.0, 0.95), (1.0, 2.5, 1.35 + wave), (1.15, 3.9, 0.75 + wave), (1.0, 5.2, 0.9), (1.2, 6.5, 1.7 - wave)]
            pts = [(s * px, y + py * up, z + pz * up) for px, py, pz in pts]
            ribbon(m, "Mane", f"lock{k}{side}", pts, (1, 0, 0), veil[(k + (s > 0)) % 2], 2.1, 0.75, 0.16)
    # Queue : un grand panache de rubans qui ondulent
    m.beam("Tail__root", start=(0, 4.8, 8.2), end=(0, 6.0, 8.9), role="coat", width=1.3, depth=1.3, chamfer=0.3)
    for k, (x, rise, long, w) in enumerate(((0, 0.9, 1.05, 2.1), (0.8, 0.2, 0.95, 2.0), (-0.8, 0.2, 0.95, 2.0), (0, -0.9, 0.85, 1.9))):
        pts = [(x * 0.3, 5.5, 8.6 + rise * 0.3), (x, 5.5 + 1.8 * long, 9.6 + rise), (x * 1.3, 5.5 + 3.5 * long, 8.6 + rise), (x * 1.3, 5.5 + 4.7 * long, 6.7 + rise), (x * 1.2, 5.5 + 6.1 * long, 5.6 + rise), (x * 1.5, 5.5 + 7.6 * long, 6.0 + rise)]
        ribbon(m, "Tail", f"lock{k}", pts, (1, 0, 0), veil[k % 2], w, 0.95, 0.16)
    for side, s in (("L", 1), ("R", -1)):
        for end, y, top in (("F", -2.1, 5.6), ("B", 3.7, 5.8)):
            L, x = f"Leg{end}{side}", s * 1.45
            knee = -0.15 if end == "F" else 0.45
            m.beam(f"{L}__thigh", start=(x, y, top), end=(x, y + knee, 3.0), role="coat", width=1.9, depth=2.2, taper=0.72, chamfer=0.5)
            m.beam(f"{L}__shin", start=(x, y + knee, 3.3), end=(x, y, 1.1), role="coat", width=1.3, depth=1.35, taper=0.95, chamfer=0.28)
            # Fanon d'aurore au-dessus du sabot
            for k, (dx, dy) in enumerate(((0.75, 0.1), (-0.75, 0.1), (0, 0.8))):
                m.beam(f"{L}__fringe{k}", start=(x + dx * 0.6, y + dy * 0.6, 1.75), end=(x + dx * 1.35, y + dy * 1.5, 0.75), role="green" if k < 2 else "teal", width=0.85, depth=0.6, taper=0.4, chamfer=0.1)
            m.prism(f"{L}__hoof", radius=1.08, height=0.95, at=(x, y - 0.1, 0.475), role="gold", sides=8, taper=0.84)
        pegasus_wing(m, side, s)
    return m


def cloud_whale():
    # Baleine des nuages (Éthérée) : énorme, ronde et paisible, elle flotte sur de petits nuages. Sur son dos pousse une île : un arbre rose,
    # une maisonnette à toit rouge et un ruisseau qui tombe en cascade de chaque côté. Élément fantastique : elle souffle un jet
    # d'arc-en-ciel (Plume, caché dans sa tête) ; les fleurs de l'arbre et les taches de ses flancs luisent rose
    m = new("CloudWhale", **CLOUD_WHALE)
    # Corps en goutte : large devant, qui s'affine vers la queue
    m.box("Body__mid", size=(9.4, 9.0, 7.8), at=(0, 1.0, 5.6), role="teal", chamfer=2.6)
    m.box("Body__rear", size=(7.4, 6.2, 6.3), at=(0, 6.6, 6.0), role="teal", chamfer=2.1)
    m.box("Body__neck", size=(8.9, 6.4, 7.3), at=(0, -2.6, 5.5), role="teal", chamfer=2.3)
    m.box("Body__belly", size=(7.2, 9.4, 2.2), at=(0, 0.6, 2.25), role="cream", chamfer=0.9)
    m.box("Body__bellyRear", size=(5.2, 4.6, 1.8), at=(0, 6.2, 3.3), role="cream", chamfer=0.8)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, z, w) in enumerate(((3.6, 6.6, 0.95), (2.2, 5.4, 0.6), (7.6, 5.2, 0.5), (6.9, 7.0, 0.75))):
            x = 4.62 if y < 4 else 3.62
            m.box(f"BodyGlowA__spot{side}{k}", size=(0.4, w, w), at=(s * x, y, z), role="glow", rot=(45, 0, 0))
            m.box(f"Body__ring{side}{k}", size=(0.36, w * 1.55, w * 1.55), at=(s * (x - 0.06), y, z), role="light", rot=(45, 0, 0))
    # Tête (Head) ronde, en volumes emboîtés ; gorge crème plissée (Jaw), plus étroite, sous un large sourire
    hy, hz = -5.3, 5.5
    m.box("Head__main", size=(9.4, 7.4, 6.6), at=(0, hy + 0.4, hz + 0.3), role="teal", chamfer=2.5)
    m.box("Head__front", size=(7.0, 4.0, 5.2), at=(0, hy - 2.5, hz + 0.1), role="teal", chamfer=1.9)
    m.box("Head__crown", size=(6.2, 5.6, 1.6), at=(0, hy + 0.2, hz + 3.3), role="teal", chamfer=0.75)
    for k, (x, z, w) in enumerate(((-1.35, 1.55, 0.8), (-0.45, 1.95, 0.5), (1.25, 1.65, 0.65))):  # taches de rousseur claires
        m.box(f"Head__freckle{k}", size=(w, 0.3, w), at=(x, hy - 4.5, hz + z), role="light", chamfer=0.1)
    m.box("Jaw__main", size=(9.0, 7.4, 4.2), at=(0, hy + 0.4, 3.5), role="cream", chamfer=1.2)
    m.box("Jaw__front", size=(6.8, 4.0, 4.2), at=(0, hy - 2.42, 3.5), role="cream", chamfer=1.2)
    for k in range(5):
        x = (k - 2) * 1.02
        m.box(f"Jaw__groove{k}", size=(0.24, 0.2, 1.5), at=(x, hy - 4.42, 3.3), role="groove")
        m.box(f"Jaw__under{k}", size=(0.24, 5.4, 0.2), at=(x, hy - 0.2, 1.4), role="groove")
    # Le sourire : à la jointure du bleu et du crème, il remonte sur la joue
    for side, s in (("L", 1), ("R", -1)):
        path(m, "Head", f"smile{side}", [(0, hy - 4.5, 4.55), (s * 1.75, hy - 4.5, 4.6), (s * 3.3, hy - 3.75, 4.7), (s * 4.2, hy - 2.35, 4.9), (s * 4.74, hy - 0.8, 5.25), (s * 4.74, hy + 0.5, 5.9)], "lip", 0.5, 0.44)
    for side, s in (("L", 1), ("R", -1)):
        # Grands yeux sur l'arrondi, vus de face comme de côté
        c, n = Vector((s * 3.5, hy - 2.2, hz + 1.1)), Vector((s * 0.7071, -0.7071, 0))
        turn = (0, 0, s * 45)
        side_ = Vector((s * 0.7071, 0.7071, 0))
        m.box(f"Head__eye{side}", size=(1.75, 0.7, 2.3), at=tuple(c + n * 0.5), role="ink", chamfer=0.28, rot=turn)
        m.box(f"Head__shine{side}", size=(0.75, 0.2, 0.85), at=tuple(c + n * 0.86 - side_ * 0.3 + Vector((0, 0, 0.55))), role="white", chamfer=0.07, rot=turn)
        m.box(f"Head__glint{side}", size=(0.38, 0.2, 0.38), at=tuple(c + n * 0.86 + side_ * 0.4 - Vector((0, 0, 0.6))), role="white", rot=turn)
        m.box(f"Head__lid{side}", size=(2.1, 0.8, 0.45), at=tuple(c + n * 0.5 + Vector((0, 0, 1.3))), role="dark", chamfer=0.14, rot=turn)
        m.box(f"Head__blush{side}", size=(0.5, 1.3, 0.75), at=(s * 4.68, hy + 0.1, hz + 1.5), role="blush", chamfer=0.14)
        # Nageoires
        W = f"Wing{side}"
        out = (s * 0.25, 0, 1)
        blade(m, f"{W}__arm", (s * 4.0, -1.2, 3.9), (s * 7.6, 0.6, 2.9), out, "teal", 3.0, 1.0, 1.0, 0.36)
        blade(m, f"{W}__edge", (s * 4.2, -2.6, 3.95), (s * 10.0, 1.6, 2.65), out, "dark", 0.8, 1.0, 0.7, 0.5)
        blade(m, f"{W}__hand", (s * 7.3, 0.45, 2.98), (s * 10.6, 3.0, 2.5), out, "light", 3.0, 0.85, 0.42, 0.3)
    # Évent et son jet : six rubans qui montent puis retombent en palmier
    m.prism("Head__hole", radius=1.15, height=0.5, at=(0, hy + 0.6, hz + 3.85), role="dark", sides=8)
    m.prism("Head__holeIn", radius=0.75, height=0.5, at=(0, hy + 0.6, hz + 3.92), role="lip", sides=8)
    py = hy + 0.6
    for k in range(6):
        x = (k - 2.5) * 0.4
        o = (k - 2.5) / 2.5
        q = abs(o)
        pts = [(x, py, 1.95), (x, py, 5.4), (x + o * 0.45, py, 6.9 - q * 0.2), (x + o * 1.4, py, 7.95 - q * 0.45), (x + o * 2.4, py, 7.6 - q * 0.75), (x + o * 3.0, py, 6.4 - q * 0.8), (x + o * 3.1, py, 5.2 - q * 0.6)]
        for n in range(6):
            blade(m, f"Plume__band{k}{n}", pts[n], pts[n + 1], (0, 1, 0), f"r{k}", 0.46 + 0.13 * n, 1.6, 1.08, 0.06)
    # Queue : tige, puis large nageoire horizontale
    m.beam("Tail__stem", start=(0, 8.6, 6.1), end=(0, 13.2, 7.3), role="teal", width=4.6, depth=4.2, taper=0.5, chamfer=1.1)
    m.beam("Tail__under", start=(0, 8.4, 4.35), end=(0, 11.6, 5.85), role="cream", width=2.6, depth=0.9, taper=0.5, chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        blade(m, f"TailTip__a{side}", (0, 12.8, 7.3), (s * 3.2, 14.4, 7.9), (0, -0.2, 1), "teal", 2.8, 1.0, 1.05, 0.34)
        blade(m, f"TailTip__b{side}", (s * 2.9, 14.25, 7.85), (s * 5.6, 16.6, 8.5), (0, -0.2, 1), "light", 2.8, 0.85, 0.3, 0.26)
    # Île : terre, herbe qui déborde, ruisseau en travers et deux cascades
    top = 10.35
    m.prism("Body__earth", radius=4.3, height=1.3, at=(0, 2.0, 9.3), role="earth", sides=10, taper=1.06)
    m.prism("Body__grass", radius=4.75, height=0.75, at=(0, 2.0, 10.0), role="grass", sides=10)
    for k in range(10):
        t = math.radians(36 * k + 18)
        if abs(math.cos(t) * 4.5 + 0.0) < 2.2 and abs(math.sin(t)) > 0.9:
            continue
        m.box(f"Body__drip{k}", size=(1.5, 0.5, 1.0 + 0.4 * (k % 3)), at=(math.sin(t) * 4.42, 2.0 - math.cos(t) * 4.42, 9.4), role="grassDark", chamfer=0.16, rot=(0, 0, math.degrees(t)))
    m.box("Body__stream", size=(9.5, 1.7, 0.3), at=(0, 0.6, top + 0.06), role="water", chamfer=0.08)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__lip{side}", size=(0.8, 2.5, 0.8), at=(s * 4.8, 0.6, top - 0.2), role="foam", chamfer=0.26)
        m.box(f"Body__fallTop{side}", size=(0.6, 2.2, 2.8), at=(s * 4.9, 0.6, 8.75), role="water", chamfer=0.14)
        m.box(f"Body__cliff{side}", size=(1.8, 3.4, 3.2), at=(s * 3.85, 0.6, 8.3), role="earth", chamfer=0.4)
        m.box(f"Body__ledge{side}", size=(1.6, 3.8, 0.9), at=(s * 4.75, 0.6, 7.0), role="earth", chamfer=0.3)
        m.box(f"Body__moss{side}", size=(1.65, 3.9, 0.34), at=(s * 4.8, 0.6, 7.5), role="grass", chamfer=0.12)
        m.box(f"Body__basin{side}", size=(1.3, 2.5, 0.3), at=(s * 4.95, 0.6, 7.62), role="water", chamfer=0.1)
        m.box(f"Body__fallLow{side}", size=(1.0, 2.6, 3.4), at=(s * 5.15, 0.6, 6.0), role="water", chamfer=0.14)
        for k, (x, dy, z, h) in enumerate(((5.22, -0.6, 9.0, 1.7), (5.22, 0.35, 8.7, 1.9), (5.67, -0.85, 6.3, 2.0), (5.67, 0.1, 5.8, 2.1), (5.67, 0.85, 6.5, 1.6))):
            m.box(f"Body__streak{side}{k}", size=(0.18, 0.34, h), at=(s * x, 0.6 + dy, z), role="foam")
        for k, (x, dy, z, w) in enumerate(((5.3, -0.5, 7.85, 0.9), (5.35, 0.5, 7.85, 0.8), (5.2, -1.0, 4.3, 1.4), (5.3, 0.15, 4.15, 1.7), (5.2, 1.2, 4.35, 1.3))):
            m.box(f"Body__foam{side}{k}", size=(w, w, w * 0.85), at=(s * x, 0.6 + dy, z), role="foam", chamfer=w * 0.28, rot=(0, 0, 20 * k))
        m.box(f"Body__bank{side}", size=(1.1, 0.7, 0.6), at=(s * 2.9, 1.75, top + 0.2), role="earthDark", chamfer=0.2, rot=(0, 0, 18 * s))
    for k, x in enumerate((-0.55, 0, 0.55)):  # petit pont
        m.box(f"Body__plank{k}", size=(0.56, 2.3, 0.26), at=(-1.2 + x, 0.6, top + 0.3), role="trunk", chamfer=0.06)
    # Maisonnette
    hx, hy2 = 1.75, -1.15
    m.box("Body__wall", size=(1.9, 1.5, 1.6), at=(hx, hy2, top + 0.75), role="wall", chamfer=0.1)
    for s in (1, -1):
        m.box(f"Body__roof{s + 1}", size=(1.65, 2.0, 0.36), at=(hx + s * 0.62, hy2, top + 2.0), role="roof", chamfer=0.1, rot=(0, s * 42, 0))
    m.box("Body__gable", size=(1.1, 1.4, 1.1), at=(hx, hy2, top + 1.6), role="wall", rot=(0, 45, 0))
    m.box("Body__chimney", size=(0.45, 0.45, 1.0), at=(hx + 0.75, hy2 + 0.3, top + 2.5), role="earthDark", chamfer=0.08)
    m.box("Body__door", size=(0.62, 0.2, 1.0), at=(hx - 0.35, hy2 - 0.78, top + 0.6), role="door", chamfer=0.08)
    for k, (dx, dy, sz) in enumerate(((0.5, -0.78, (0.5, 0.2, 0.5)), (0.98, 0, (0.2, 0.55, 0.55)))):
        m.box(f"Body__window{k}", size=sz, at=(hx + dx, hy2 + dy, top + 0.95), role="lamp", chamfer=0.05)
    for k, (x, y) in enumerate(((-2.3, -1.2), (-3.2, 3.0), (3.2, 3.6), (0.2, -1.9))):  # touffes d'herbe
        m.prism(f"Body__tuft{k}", radius=0.5, height=0.8, at=(x, y, top + 0.35), role="grassDark", sides=5, taper=0.25)
    # Arbre rose : tronc tordu, gros bouquets, fleurs qui luisent
    path(m, "Tree", "trunk", [(-0.6, 4.2, top - 0.3), (-0.2, 4.0, top + 1.8), (-0.8, 3.7, top + 3.4), (-0.5, 3.6, top + 4.8)], "trunk", 1.5, 0.85)
    path(m, "Tree", "branchL", [(-0.5, 3.8, top + 2.7), (1.1, 3.6, top + 3.6), (1.9, 3.5, top + 4.4)], "trunk", 0.8, 0.5)
    path(m, "Tree", "branchR", [(-0.7, 3.7, top + 3.2), (-2.2, 4.0, top + 4.0)], "trunk", 0.7, 0.5)
    for k, (x, y, z, w, role) in enumerate(((-0.5, 3.6, 5.6, 3.9, "bloom"), (1.9, 3.3, 4.9, 2.9, "bloom"), (-2.8, 4.0, 4.6, 2.8, "bloomDark"), (0.4, 5.0, 4.7, 2.8, "bloomDark"), (-0.9, 2.3, 4.7, 2.6, "bloom"), (0.4, 3.4, 7.0, 2.8, "bloomLight"), (-1.7, 3.7, 6.5, 2.4, "bloomLight"))):
        m.box(f"Tree__puff{k}", size=(w, w, w * 0.82), at=(x, y, top + z), role=role, chamfer=w * 0.27, rot=(0, 0, 14 * (k % 3 - 1)))
    for k, (x, y, z) in enumerate(((1.9, 1.78, 5.2), (-1.1, 0.93, 4.9), (-2.9, 2.55, 4.7), (3.42, 3.4, 5.0), (-4.25, 4.1, 4.8), (0.5, 1.95, 7.1), (0.7, 6.42, 4.9), (-2.5, 4.95, 6.4), (1.85, 3.6, 7.1))):
        m.box(f"TreeGlowA__flower{k}", size=(0.72, 0.72, 0.72), at=(x, y, top + z), role="glow", chamfer=0.14, rot=(45, 35, 10 * k))
    # Petits nuages qui la portent
    for n, (cx, cy, cz) in enumerate(((4.0, -3.6, 1.1), (-4.0, 1.6, 1.1), (1.6, 6.6, 1.7)), 1):
        for k, (dx, dy, dz, w) in enumerate(((0, 0, 0, 2.7), (1.7, 0.5, -0.1, 2.1), (-1.6, 0.6, -0.1, 2.1), (0.3, -1.6, -0.05, 2.0), (0.2, 1.7, 0, 2.1))):
            m.box(f"Puff{n}__{k}", size=(w, w, w * 0.8), at=(cx + dx, cy + dy, cz + dz), role="cloud" if k % 2 == 0 else "cloudShade", chamfer=w * 0.28, rot=(0, 0, 15 * k))
    return m


def zigzag(m, name, points, normals, role, wide, thick=0.5, end=0.15):
    # Éclair : des lames qui suivent `points` et s'affinent jusqu'à la pointe ; `normals` = une direction pour tout l'éclair, ou une par tronçon
    n = len(points) - 1
    for k in range(n):
        w0, w1 = (wide * (1 - (1 - end) * (j / n) ** 1.6) for j in (k, k + 1))
        a, b = Vector(points[k]), Vector(points[k + 1])
        lap = (b - a).normalized() * w0 * 0.22
        blade(m, f"{name}{k}", tuple(a - (lap if k else Vector((0, 0, 0)))), tuple(b + (lap if k < n - 1 else Vector((0, 0, 0)))), normals[k] if isinstance(normals, list) else normals, role, w0, thick, w1 / w0, 0.06)


def tiger_leg(m, side, s):
    # Pattes de fauve : avant en colonne, épaule massive ; arrière à jarret cassé ; larges pattes griffues, manchettes de rayures
    def paw(leg, x, y):
        m.box(f"{leg}__paw", size=(2.6, 2.7, 1.3), at=(x, y, 0.7), role="light", chamfer=0.42)
        for k in (-1, 0, 1):
            long = 0.25 if k == 0 else 0
            m.box(f"{leg}__toe{k + 1}", size=(0.92, 1.3, 1.05), at=(x + k * 0.86, y - 1.3 - long, 0.55), role="light", chamfer=0.3)
            m.beam(f"{leg}__claw{k + 1}", start=(x + k * 0.86, y - 1.8 - long, 0.55), end=(x + k * 0.9, y - 2.65 - long, 0.1), role="claw", width=0.46, depth=0.46, taper=0.2)

    f, b = f"LegF{side}", f"LegB{side}"
    x = s * 2.25
    m.beam(f"{f}__shoulder", start=(s * 2.3, -2.2, 9.0), end=(x, -3.0, 5.2), role="coat", width=2.5, depth=3.8, taper=0.74, chamfer=0.7)
    m.beam(f"{f}__arm", start=(x, -3.0, 5.9), end=(x, -3.1, 0.9), role="coat", width=2.25, depth=2.5, taper=0.88, chamfer=0.5)
    paw(f, x, -3.5)
    m.beam(f"{b}__thigh", start=(s * 2.0, 4.6, 8.4), end=(s * 2.2, 3.6, 4.4), role="coat", width=2.5, depth=4.2, taper=0.64, chamfer=0.7)
    m.beam(f"{b}__shank", start=(s * 2.2, 3.4, 5.0), end=(s * 2.2, 5.5, 3.1), role="coat", width=2.05, depth=2.4, taper=0.76, chamfer=0.46)
    m.beam(f"{b}__hock", start=(s * 2.2, 5.5, 3.5), end=(s * 2.2, 4.7, 0.8), role="coat", width=1.75, depth=1.85, taper=0.98, chamfer=0.38)
    paw(b, s * 2.2, 4.3)
    side_ = (s, 0, 0)
    zigzag(m, f"{f}__boltA", [(s * 3.5, -3.6, 8.2), (s * 3.45, -2.1, 7.1), (s * 3.3, -3.4, 6.4), (s * 3.2, -2.4, 4.7)], side_, "bolt", 0.95)
    zigzag(m, f"{f}__boltB", [(s * 3.32, -4.0, 3.9), (s * 3.3, -2.9, 3.3), (s * 3.28, -3.5, 2.9), (s * 3.26, -2.2, 2.1)], side_, "bolt", 0.6)
    zigzag(m, f"{b}__boltA", [(s * 3.2, 3.9, 8.1), (s * 3.3, 5.3, 7.0), (s * 3.25, 3.7, 6.3), (s * 3.1, 4.5, 4.7)], side_, "bolt", 0.95)
    zigzag(m, f"{b}__boltB", [(s * 3.1, 4.6, 3.6), (s * 3.08, 5.6, 2.9), (s * 3.05, 4.5, 2.4), (s * 3.02, 5.2, 1.6)], side_, "bolt", 0.5)
    for k, (z, y, long) in enumerate(((5.4, -1.8, 1.9), (3.9, -2.0, 1.6))):
        tuft(m, f"{f}__fringe{k}", (x, y, z), (s * 0.1, 0.75, -0.6), long, 1.5, ("dark", "coat")[k])
    for k, (z, y, long) in enumerate(((6.6, 5.9, 1.9), (4.6, 5.3, 1.6))):
        tuft(m, f"{b}__fringe{k}", (s * 2.1, y, z), (s * 0.1, 0.72, -0.65), long, 1.5, ("dark", "coat")[k])


def storm_wing(m, side, s):
    # Aile d'orage : le bras est une traînée de nuages noirs ; de longues plumes ardoise en sortent, et un éclair jaillit entre chacune
    lean, back = math.radians(38), math.radians(16)
    up = Vector((s * math.sin(lean), math.sin(back) * math.cos(lean), math.cos(back) * math.cos(lean))).normalized()
    rear = Vector((s * 0.25, 1, 0))
    rear = (rear - up * rear.dot(up)).normalized()
    out = up.cross(rear).normalized() * s
    root = Vector((s * 2.0, -1.4, 9.6))
    at = lambda u, b, h=0.0: tuple(root + up * u + rear * b + out * h)  # noqa: E731
    W, T = f"Wing{side}", f"WingTip{side}"

    def puff(piece, k, u, b, w, role):
        m.box(f"{piece}__puff{k}", size=(w, w, w), at=at(u, b), role=role, chamfer=w * 0.28, rot=(17 * k, 23 * k, 31 * k))

    def feather(piece, k, u, b, deg, long, wide, role, h):
        for n, (part, w, end) in enumerate(((0.55, 0.9, 1.1), (0.45, 1.0, 0.2))):
            t = math.radians(deg + 8 * n)
            nu, nb = u + math.cos(t) * long * part, b + math.sin(t) * long * part
            blade(m, f"{piece}__quill{k}{n}", at(u - (0.2 if n else 0) * math.cos(t), b - (0.2 if n else 0) * math.sin(t), h), at(nu, nb, h), tuple(out), role if n == 0 else "quill", wide * w, 0.42, end, 0.1)
            u, b = nu, nb

    def spark(piece, k, u, b, deg, long, wide):
        # Éclair dans le plan de l'aile : trois tronçons en dents de scie autour de la direction `deg`
        t = math.radians(deg)
        along, across = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
        pts = [at(u + along[0] * long * q + across[0] * d, b + along[1] * long * q + across[1] * d) for q, d in ((0, 0), (0.42, 0.75), (0.5, -0.45), (1, 0.35))]
        zigzag(m, f"{piece}GlowA__spark{k}", pts, tuple(out), "glow", wide, 0.56)

    for k, (u, b, w, role) in enumerate(((0.1, 0.2, 3.5, "storm"), (1.8, -0.5, 3.2, "stormDark"), (1.5, 1.3, 2.7, "stormLight"), (3.4, -0.1, 3.0, "storm"), (3.2, 1.5, 2.2, "stormDark"))):
        puff(W, k, u, b, w, role)
    for k, (u, b, deg, long) in enumerate(((0.3, 0.9, 104, 5.6), (1.8, 0.9, 92, 6.4), (3.2, 0.8, 80, 7.0))):
        feather(W, k, u, b, deg, long, 1.9, "quillDark", 0.1 * (k % 2))
    for k, (u, b, deg, long) in enumerate(((1.0, 1.4, 98, 6.2), (2.5, 1.4, 86, 7.0))):
        spark(W, k, u, b, deg, long, 1.15)
    for k, (u, b, w, role) in enumerate(((4.9, 0.1, 2.9, "stormLight"), (6.2, 0.5, 2.5, "storm"), (5.4, 1.5, 2.0, "stormDark"), (7.2, 1.0, 1.8, "stormLight"))):
        puff(T, k, u, b, w, role)
    for k, (u, b, deg, long) in enumerate(((4.7, 0.9, 66, 7.4), (5.8, 0.9, 48, 7.6), (6.6, 0.7, 28, 7.2))):
        feather(T, k, u, b, deg, long, 1.9, "quillDark", 0.1 * (k % 2))
    for k, (u, b, deg, long) in enumerate(((4.1, 1.4, 74, 7.4), (5.4, 1.4, 57, 7.9), (6.5, 1.1, 38, 8.0))):
        spark(T, k, u, b, deg, long, 1.2)


def thunder_tiger():
    # Tigre-foudre (Éthéré) : le premier féroce des Cimes. Il avance tête basse, épaules hautes, gueule ouverte sur ses crocs ; violet
    # d'orage, rayures en éclairs jaunes, collerette de mèches hérissées. Élément fantastique : des ailes de nuages noirs d'où jaillissent
    # des éclairs (lumineux), comme le bout de sa queue
    m = new("ThunderTiger", **THUNDER_TIGER)
    # Torse : poitrail profond, taille creusée, croupe puissante
    m.box("Body__chest", size=(5.4, 6.0, 5.6), at=(0, -1.9, 7.9), role="coat", chamfer=1.5)
    m.box("Body__waist", size=(4.5, 4.6, 4.3), at=(0, 1.9, 8.0), role="coat", chamfer=1.2)
    m.box("Body__hips", size=(5.0, 4.4, 4.9), at=(0, 4.7, 8.0), role="coat", chamfer=1.4)
    m.box("Body__belly", size=(3.4, 9.0, 0.9), at=(0, 0.6, 5.5), role="lilac", chamfer=0.35)
    m.box("Body__spine", size=(1.5, 8.6, 0.7), at=(0, 1.6, 10.35), role="dark", chamfer=0.3, rot=(-1, 0, 0))
    for k, (x, z, long) in enumerate(((0, 8.9, 2.5), (1.3, 8.3, 2.2), (-1.3, 8.3, 2.2), (0.65, 7.0, 2.2), (-0.65, 7.0, 2.2))):  # jabot lilas
        tuft(m, f"Body__bib{k}", (x, -4.6, z), (x * 0.06, -0.35, -0.95), long, 1.7, "lilac", flat=0.6)
    for side, s in (("L", 1), ("R", -1)):
        for k, (y, w, top) in enumerate(((0.75, 2.25, 10.15), (2.6, 2.25, 10.15), (6.0, 2.5, 10.45))):
            pts = [(s * 0.75, y, top), (s * (w - 0.75), y + 0.5, top - 0.1), (s * (w + 0.02), y - 0.45, top - 1.4), (s * (w + 0.04), y + 0.55, top - 2.3), (s * (w + 0.02), y - 0.2, top - 3.7)]
            zigzag(m, f"Body__bolt{side}{k}", pts, [(0, 0, 1), (s * 0.7, 0, 0.7), (s, 0, 0), (s, 0, 0)], "bolt", 0.95)
        tiger_leg(m, side, s)
        storm_wing(m, side, s)
    # Encolure et tête : large crâne de tigre, museau court et carré, babines lilas
    m.beam("Head__neck", start=(0, -3.0, 9.0), end=(0, -6.0, 9.8), role="coat", width=4.4, depth=4.6, taper=0.95, chamfer=1.1)
    hy, hz = -6.9, 10.2
    m.box("Head__skull", size=(5.6, 4.4, 4.6), at=(0, hy, hz), role="coat", chamfer=1.3)
    m.box("Head__crown", size=(3.6, 3.4, 0.9), at=(0, hy + 0.1, hz + 2.2), role="light", chamfer=0.35)
    m.box("Head__muzzle", size=(3.5, 2.7, 1.9), at=(0, hy - 2.9, hz - 0.75), role="lilac", chamfer=0.6)
    m.beam("Head__bridge", start=(0, hy - 1.6, hz + 0.9), end=(0, hy - 4.0, hz + 0.1), role="light", width=1.9, depth=0.9, taper=0.85, chamfer=0.28)
    m.box("Head__nose", size=(1.5, 0.6, 0.8), at=(0, hy - 4.2, hz + 0.02), role="nose", chamfer=0.22)
    for k in range(2):  # museau plissé
        m.box(f"Head__snarl{k}", size=(2.0 - k * 0.2, 0.34, 0.32), at=(0, hy - 2.5 - k * 0.7, hz + 1.06 - k * 0.24), role="dark", chamfer=0.1, rot=(18, 0, 0))
    m.box("Head__palate", size=(2.8, 3.0, 0.3), at=(0, hy - 2.5, hz - 1.75), role="maw")
    m.box("Head__gullet", size=(3.0, 1.1, 2.2), at=(0, hy - 1.3, hz - 2.2), role="maw", chamfer=0.2)
    m.box("Jaw__main", size=(3.0, 3.6, 1.0), at=(0, hy - 2.1, hz - 3.55), role="lilac", chamfer=0.4, rot=(20, 0, 0))
    m.box("Jaw__gum", size=(2.3, 2.9, 0.3), at=(0, hy - 2.1, hz - 3.05), role="maw", rot=(20, 0, 0))
    m.box("Jaw__tongue", size=(1.4, 2.6, 0.4), at=(0, hy - 2.2, hz - 2.9), role="tongue", chamfer=0.14, rot=(16, 0, 0))
    m.box("Jaw__beard", size=(1.8, 1.0, 1.2), at=(0, hy - 2.9, hz - 4.5), role="lilac", chamfer=0.3, taper=0.5, rot=(200, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        m.prism(f"Head__fang{side}", radius=0.5, height=2.0, at=(s * 1.2, hy - 3.75, hz - 2.45), role="tooth", sides=4, taper=0.06, rot=(180, 0, 0))
        m.prism(f"Jaw__fang{side}", radius=0.42, height=1.4, at=(s * 0.95, hy - 3.4, hz - 3.3), role="tooth", sides=4, taper=0.08)
        for k in range(3):
            m.prism(f"Head__tooth{side}{k}", radius=0.32, height=0.8, at=(s * 1.3, hy - 1.7 - k * 0.6, hz - 1.95), role="tooth", sides=4, taper=0.1, rot=(180, 0, 0))
        # Œil : fente jaune électrique dans un masque sombre, sous une lourde arcade
        m.box(f"Head__mask{side}", size=(2.0, 0.6, 1.7), at=(s * 1.75, hy - 2.06, hz + 0.75), role="mask", chamfer=0.24, rot=(0, -s * 20, s * 16))
        m.box(f"HeadGlowA__eye{side}", size=(1.5, 0.4, 0.85), at=(s * 1.8, hy - 2.3, hz + 0.68), role="glow", chamfer=0.12, rot=(0, -s * 22, s * 16))
        m.box(f"Head__pupil{side}", size=(0.34, 0.3, 0.85), at=(s * 1.62, hy - 2.5, hz + 0.68), role="mask", chamfer=0.06, rot=(0, 0, s * 16))
        m.box(f"Head__brow{side}", size=(2.4, 1.1, 0.7), at=(s * 1.7, hy - 2.1, hz + 1.6), role="dark", chamfer=0.24, rot=(0, -s * 25, s * 14))
        # Joues : favoris lilas puis mèches violettes ; deux éclairs sur chaque pommette
        for k, (z, long, role) in enumerate(((0.3, 2.6, "coat"), (-0.7, 2.9, "lilac"), (-1.7, 2.4, "lilac"))):
            tuft(m, f"Head__cheek{side}{k}", (s * 2.2, hy - 0.6, hz + z), (s * 0.72, 0.45, -0.4), long, 1.7, role)
        zigzag(m, f"Head__boltA{side}", [(s * 2.84, hy - 1.2, hz + 1.2), (s * 2.86, hy - 0.2, hz + 0.6), (s * 2.86, hy - 0.8, hz + 0.1), (s * 2.86, hy + 0.5, hz - 0.5)], (s, 0, 0), "bolt", 0.6)
        zigzag(m, f"Head__boltB{side}", [(s * 0.9, hy - 1.6, hz + 2.45), (s * 1.5, hy - 0.8, hz + 2.6), (s * 1.0, hy - 0.2, hz + 2.65), (s * 1.6, hy + 0.9, hz + 2.6)], (0, 0, 1), "bolt", 0.5)
        # Oreilles rondes de tigre, plaquées en arrière
        m.box(f"Ear{side}__main", size=(1.9, 0.9, 2.0), at=(s * 2.2, hy + 0.6, hz + 2.9), role="coat", chamfer=0.6, rot=(-18, s * 24, 0))
        m.box(f"Ear{side}__inner", size=(1.15, 0.4, 1.2), at=(s * 2.22, hy + 0.12, hz + 2.8), role="lilac", chamfer=0.3, rot=(-18, s * 24, 0))
    # Éclair du front
    zigzag(m, "HeadGlowA__mark", [(0.25, hy - 1.45, hz + 2.75), (-0.35, hy - 2.1, hz + 1.95), (0.4, hy - 2.3, hz + 1.85), (-0.1, hy - 2.75, hz + 1.0)], (0, -0.8, 0.6), "glow", 0.7, 0.5)
    # Collerette : deux rangs de mèches hérissées derrière la tête
    for j, (y, z, r, fan, long) in enumerate(((-5.4, 10.0, 2.1, (-125, -95, -66, -38, -12, 14, 40, 68, 97, 127), 3.3), (-4.3, 9.6, 2.2, (-110, -80, -50, -22, 0, 22, 50, 80, 110), 3.6))):
        for k, phi in enumerate(fan):
            t = math.radians(phi)
            size = long * (1 + 0.14 * math.sin(j * 2 + k * 2.3))
            tuft(m, f"Head__mane{j}{k}", (math.sin(t) * r, y, z + math.cos(t) * r), (math.sin(t) * 0.75, 0.62, math.cos(t) * 0.75), size, 1.85, ("dark", "deep")[j] if k % 3 else "light", flat=0.55)
    # Queue en S, annelée, terminée par un grand éclair
    pts = [(0, 6.2, 8.8), (0, 8.4, 8.2), (0, 10.4, 8.6), (0, 11.6, 10.2), (0, 11.9, 12.0)]
    for k in range(4):
        piece = "Tail" if k < 2 else "TailTip"
        m.beam(f"{piece}__s{k}", start=pts[k], end=pts[k + 1], role=("coat", "dark")[k % 2], width=2.1 - 0.16 * k, depth=2.1 - 0.16 * k, taper=0.92, chamfer=0.5)
        c = (Vector(pts[k]) + Vector(pts[k + 1])) / 2
        w = 2.24 - 0.16 * k
        m.box(f"{piece}__ring{k}", size=(w, 0.5, w), at=tuple(c), role="bolt", chamfer=0.1, rot=(math.degrees(math.atan2(pts[k + 1][2] - pts[k][2], pts[k + 1][1] - pts[k][1])), 0, 0))
    for k, (x, dy) in enumerate(((0.7, 0.5), (-0.7, 0.5), (0, -0.7), (0, 1.2))):
        tuft(m, f"TailTip__tuft{k}", (0, 11.9, 11.7), (x * 0.7, dy * 0.6, 0.9), 2.3, 1.3, "deep" if k % 2 else "light")
    # Pour le rugissement, cachés dans le corps et couchés dans sa longueur : deux éclairs, qui se dressent et frappent le sol à ses côtés
    for n, x in ((1, 0.95), (2, -0.95)):
        pts = [(x, 6.5, 8.3), (x, 2.9, 7.4), (x, 3.3, 9.2), (x, -0.4, 7.2), (x, 0.0, 8.8), (x, -4.5, 7.7)]
        zigzag(m, f"Flare{n}__edge", pts, (1, 0, 0), "bolt", 1.5, 0.5)
        zigzag(m, f"Flare{n}GlowA__core", pts, (1, 0, 0), "glow", 0.95, 0.75)
    zigzag(m, "TailTipGlowA__bolt", [(0, 11.9, 12.2), (0, 13.1, 14.2), (0, 11.9, 14.4), (0, 13.0, 17.6)], (1, 0, 0), "glow", 1.5, 0.7)
    return m


def plume(m, name, at, way, normal, long, wide, roles, thick=0.34, droop=0.0):
    # Plume plate en deux lames : large jusqu'aux deux tiers, puis en pointe ; `droop` fait retomber la pointe
    a, w = Vector(at), Vector(way).normalized()
    b = a + w * long * 0.62
    c = b + (w + Vector((0, 0, -droop))).normalized() * long * 0.38
    blade(m, f"{name}a", tuple(a), tuple(b), normal, roles[0], wide * 0.82, thick, 1.2)
    blade(m, f"{name}b", tuple(b - (b - a) * 0.06), tuple(c), normal, roles[1], wide * 0.98, thick * 0.96, 0.22)


def roc_wing(m, side, s):
    # Aile en bouclier : le bras monte jusqu'au poignet, la main part vers l'extérieur, les longues rémiges s'ouvrent comme des doigts
    # jusqu'à pendre le long du bras ; deux rangs de petites plumes devant et derrière couvrent leur racine
    W, T = f"Wing{side}", f"WingTip{side}"
    root, wrist, hand = Vector((s * 2.0, -0.9, 12.0)), Vector((s * 5.6, -0.3, 15.6)), Vector((s * 8.6, 0.5, 15.5))
    face = Vector((s * -0.12, -0.8, -0.28)).normalized()  # le dessous de l'aile, tourné vers l'avant
    m.beam(f"{W}__arm", start=tuple(root - Vector((s * 0.8, 0, 0.8))), end=tuple(wrist), role="dark", width=1.9, depth=2.3, taper=0.8, chamfer=0.5)
    m.box(f"{T}__wrist", size=(2.0, 1.7, 2.0), at=tuple(wrist), role="dark", chamfer=0.55)
    m.beam(f"{T}__hand", start=tuple(wrist), end=tuple(hand), role="dark", width=1.6, depth=1.7, taper=0.7, chamfer=0.42)
    m.beam(f"{T}__spur", start=tuple(wrist + Vector((s * 0.1, -0.4, 0.5))), end=tuple(wrist + Vector((s * 0.5, -1.6, 2.1))), role="claw", width=0.85, depth=0.85, taper=0.12)

    def way(deg):
        # Direction dans le plan de l'aile : 0 = vers l'extérieur, 90 = vers le haut
        t = math.radians(deg)
        v = Vector((s * math.cos(t), 0.22, math.sin(t)))
        return (v - face * v.dot(face)).normalized()

    along = lambda t: hand + (wrist - hand) * t  # noqa: E731
    arm = lambda t: wrist + (root - wrist) * t  # noqa: E731
    for k in range(8):
        t = k / 7
        plume(m, f"{T}__primary{k}", along(t * 0.95) - face * (0.1 + 0.14 * (k % 2)), way(26 - 116 * t), tuple(face), 8.4 - 1.5 * t, 1.75, ("slate", "red"))
    for k in range(6):
        t = k / 5
        plume(m, f"{W}__second{k}", arm(0.06 + 0.8 * t) - face * (0.1 + 0.14 * (k % 2)), way(-88 - 9 * t), tuple(face), 6.7 - 1.3 * t, 1.75, ("slate", "red"))
    for where, out in (("front", 0.4), ("back", -0.75)):
        for row, (off, long, roles) in enumerate(((1.0, 4.6, ("dark", "steel")), (1.7, 2.7, ("steel", "pale")))):
            for k in range(8):
                t = (k + 0.5 * row) / 8
                plume(m, f"{T}__{where}{row}{k}", along(t) + face * out * off, way(30 - 122 * t), tuple(face), long, 1.65, roles, 0.3)
            for k in range(5):
                t = (k + 0.5 * row) / 5
                plume(m, f"{W}__{where}{row}{k}", arm(0.02 + 0.84 * t) + face * out * off, way(-88 - 10 * t), tuple(face), long * 0.92, 1.65, roles, 0.3)
    # Sous chaque aile, un petit nuage noir d'où pendent deux éclairs rouges
    P = f"Puff{1 if s > 0 else 2}"
    cx, cy, cz = s * 8.6, 2.3, 7.5
    for k, (dx, dy, dz, w, role) in enumerate(((0, 0, 0.2, 3.6, "cloud"), (2.0, 0.4, -0.3, 2.6, "cloudDark"), (-2.0, 0.3, -0.25, 2.6, "cloudLight"), (0.6, 1.6, -0.1, 2.5, "cloudDark"), (-0.5, -1.4, -0.35, 2.4, "cloudLight"), (0.9, -0.2, 1.5, 2.3, "cloudLight"), (-0.9, 0.5, 1.3, 2.0, "cloud"))):
        m.box(f"{P}__{k}", size=(w, w, w * 0.92), at=(cx + s * dx, cy + dy, cz + dz), role=role, chamfer=w * 0.28, rot=(9 * k, 13 * k, 17 * k))
    for k, (dx, dy, long) in enumerate(((-0.9, -0.7, 3.3), (1.3, 0.2, 2.7))):
        x, y = cx + s * dx, cy + dy
        zigzag(m, f"{P}GlowA__bolt{k}", [(x, y, cz - 0.6), (x + s * 0.7, y, cz - 0.6 - long * 0.42), (x - s * 0.5, y, cz - 0.6 - long * 0.5), (x + s * 0.3, y, cz - 0.6 - long)], (0, -1, 0), "glow", 1.0, 0.5)


def storm_roc():
    # Roc des tempêtes (Céleste) : le rapace géant des contes, campé sur ses serres que la foudre a chauffées au rouge, les ailes
    # ouvertes en bouclier. Plumage ardoise, pointes cramoisies, poitrail clair barré ; l'orage vit sous ses ailes
    base = new("StormRoc", **STORM_ROC)
    m = Placed(base, by=(0, 0, -3.35))  # dessiné plus haut, puis descendu : ses serres touchent le sol
    # Corps penché vers l'avant, large poitrail
    low, high = Vector((0, 3.4, 9.3)), Vector((0, -2.4, 11.7))
    axis = (high - low).normalized()
    up = Vector((0, axis.z, -axis.y))
    m.beam("Body__core", start=tuple(low), end=tuple(high), role="slate", width=4.6, depth=4.6, taper=1.1, chamfer=1.3)
    m.box("Body__breast", size=(5.0, 3.6, 5.0), at=(0, -2.3, 10.9), role="pale", chamfer=1.4, rot=(-24, 0, 0))

    def skin(t, phi, r):
        a = math.radians(phi)
        out = Vector((math.sin(a), math.cos(a) * up.y, math.cos(a) * up.z))
        return low + (high - low) * t + out * r, out

    for j in range(8):
        t, r = 1.2 - j * 0.16, (2.3, 2.65, 2.75, 2.7, 2.6, 2.45, 2.2, 1.8)[j]
        for i in range(12):
            phi = -165 + 30 * i + 15 * (j % 2)
            at, out = skin(t, phi, r * 0.92)
            far = abs((phi + 180) % 360 - 180)
            roles = ("dark", "steel") if far < 55 else ("slate", "steel") if far < 100 else ("pale", ("bar", "pale")[j % 2])
            plume(m, f"Body__plume{j}{i}", at, -axis * 0.95 + out * 0.3, tuple(out), 2.5, 1.75, roles, 0.34)
    for j, (z, y, half) in enumerate(((8.9, -2.4, 1), (9.5, -4.0, 1), (10.3, -4.6, 2))):  # bas du poitrail
        for k in range(-half, half + 1):
            plume(m, f"Body__belly{j}{k + half}", (k * 1.0, y + 0.22 * abs(k), z), (k * 0.1, 0.3, -1), (k * 0.15, -1, -0.3), 2.5, 1.7, ("pale", ("pale", "bar", "pale")[j]), 0.4)
    for side, s in (("L", 1), ("R", -1)):
        # Pattes : culotte de plumes, long tarse écailleux, trois serres devant et une derrière, griffes rougies
        L = f"LegB{side}"
        m.beam(f"{L}__thigh", start=(s * 1.9, 0.6, 10.4), end=(s * 2.5, -0.6, 6.9), role="slate", width=3.5, depth=4.0, taper=0.62, chamfer=0.8)
        for j, k in ((j, k) for j in range(2) for k in range(8)):
            a = math.radians(45 * k + 22 * j)
            o = Vector((math.sin(a), math.cos(a), 0))
            plume(m, f"{L}__breech{j}{k}", Vector((s * (2.1 + 0.2 * j), 0.1 - 0.2 * j, 9.4 - 1.2 * j)) + o * (1.5 - 0.25 * j), (o.x * 0.1 + s * 0.12, o.y * 0.1 - 0.12, -1), (o.x, o.y, 0.1), 2.7, 1.65, ("steel", "pale") if (j + k) % 2 else ("dark", "steel"), 0.4)
        m.beam(f"{L}__shin", start=(s * 2.45, -0.4, 7.4), end=(s * 2.6, -0.7, 3.9), role="foot", width=1.75, depth=1.8, taper=0.9, chamfer=0.24)
        for k in range(3):
            m.box(f"{L}__scale{k}", size=(1.9, 0.55, 0.5), at=(s * (2.5 + 0.03 * k), -1.35, 5.9 - 0.62 * k), role="footLight", chamfer=0.12)
        m.box(f"{L}__foot", size=(2.2, 2.2, 1.2), at=(s * 2.6, -0.7, 4.1), role="foot", chamfer=0.35)
        for k, deg in enumerate((-34, 0, 34, 180)):
            a = math.radians(deg + s * 12)
            d = Vector((math.sin(a), -math.cos(a), 0))
            b = Vector((s * 2.6, -0.7, 4.0))
            knee, tip = b + d * 1.9 + Vector((0, 0, 0.55)), b + d * 2.8 + Vector((0, 0, 0.1))
            m.beam(f"{L}__toe{k}", start=tuple(b), end=tuple(knee), role="foot", width=1.15, depth=1.15, taper=0.9, chamfer=0.2)
            m.beam(f"{L}__knuckle{k}", start=tuple(knee - d * 0.15), end=tuple(tip), role="footLight", width=1.1, depth=1.1, taper=0.85, chamfer=0.18)
            m.beam(f"{L}GlowA__claw{k}", start=tuple(tip - d * 0.1), end=tuple(tip + d * 1.5 + Vector((0, 0, -0.65))), role="glow", width=0.95, depth=0.95, taper=0.12)
        roc_wing(m, side, s)
    # Cou et camail de longues plumes hérissées, clair devant, sombre derrière
    neck, nape = Vector((0, -2.0, 11.8)), Vector((0, -4.6, 15.4))
    m.beam("Head__neck", start=tuple(neck), end=tuple(nape), role="steel", width=3.7, depth=3.7, taper=0.8, chamfer=0.9)
    for j in range(4):
        c, r = nape + (neck - nape) * (0.12 + 0.24 * j), 1.45 + 0.26 * j
        for i in range(10):
            a = math.radians(36 * i + 18 * (j % 2))
            o = Vector((math.sin(a), math.cos(a) * 0.9, math.cos(a) * 0.4))
            w = math.cos(a)  # > 0 : derrière
            roles = ("dark", "red") if w > 0.5 else ("slate", "steel") if w > -0.35 else ("pale", "pale")
            plume(m, f"Head__hackle{j}{i}", c + o * r * 0.85, (o.x * 0.5, 0.35 + o.y * 0.45, -0.8 + 0.35 * max(0, w)), tuple(o), 2.7, 1.5, roles, 0.4)
    # Tête d'aigle : crâne plat, arcades en surplomb, énorme bec crochu ouvert
    hy, hz = -5.4, 16.4
    m.box("Head__skull", size=(3.9, 4.0, 3.2), at=(0, hy, hz), role="slate", chamfer=0.9)
    m.box("Head__crown", size=(2.8, 3.4, 0.8), at=(0, hy + 0.1, hz + 1.6), role="dark", chamfer=0.3)
    m.box("Head__cheeks", size=(3.5, 2.4, 1.5), at=(0, hy - 0.5, hz - 1.2), role="pale", chamfer=0.5)
    m.box("Head__cere", size=(2.1, 1.0, 2.1), at=(0, hy - 2.1, hz + 0.05), role="footLight", chamfer=0.36)
    m.beam("Head__beakA", start=(0, hy - 2.1, hz + 0.2), end=(0, hy - 3.8, hz + 0.1), role="beak", width=1.9, depth=1.9, taper=0.88, chamfer=0.42)
    m.beam("Head__beakB", start=(0, hy - 3.5, hz + 0.2), end=(0, hy - 4.9, hz - 0.6), role="beak", width=1.6, depth=1.6, taper=0.76, chamfer=0.32)
    m.beam("Head__beakC", start=(0, hy - 4.65, hz - 0.1), end=(0, hy - 5.0, hz - 2.4), role="claw", width=1.15, depth=1.2, taper=0.12, chamfer=0.1)
    m.beam("Head__ridge", start=(0, hy - 2.2, hz + 1.2), end=(0, hy - 4.3, hz + 0.65), role="claw", width=0.75, depth=0.45, taper=0.75, chamfer=0.1)
    m.box("Head__maw", size=(1.7, 1.8, 0.9), at=(0, hy - 2.2, hz - 1.2), role="maw")
    m.beam("Jaw__main", start=(0, hy - 1.6, hz - 1.6), end=(0, hy - 3.9, hz - 2.7), role="beak", width=1.6, depth=0.8, taper=0.5, chamfer=0.2)
    m.beam("Jaw__tongue", start=(0, hy - 1.8, hz - 1.25), end=(0, hy - 3.5, hz - 2.05), role="tongue", width=0.85, depth=0.32, taper=0.5)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.2, 0.5, 0.3), at=(s * 1.03, hy - 2.3, hz + 0.45), role="mask", rot=(20, 0, 0))
        m.box(f"Head__mask{side}", size=(1.9, 0.7, 1.6), at=(s * 1.45, hy - 1.75, hz + 0.35), role="mask", chamfer=0.22, rot=(0, -s * 18, s * 34))
        m.box(f"HeadGlowA__eye{side}", size=(1.45, 0.5, 0.75), at=(s * 1.55, hy - 1.95, hz + 0.28), role="glow", chamfer=0.1, rot=(0, -s * 24, s * 34))
        m.box(f"Head__pupil{side}", size=(0.4, 0.4, 0.75), at=(s * 1.45, hy - 2.2, hz + 0.28), role="mask", chamfer=0.06, rot=(0, 0, s * 34))
        m.box(f"Head__brow{side}", size=(2.5, 1.2, 0.75), at=(s * 1.45, hy - 1.75, hz + 1.2), role="dark", chamfer=0.24, rot=(0, -s * 27, s * 28))
        # Cornes de plumes : une longue rouge, une courte sombre, couchées en arrière
        plume(m, f"Ear{side}__horn", (s * 1.5, hy - 0.6, hz + 1.5), (s * 0.45, 0.72, 0.62), (s * 0.5, -0.5, 0.75), 4.8, 1.5, ("dark", "red"), 0.6)
        plume(m, f"Ear{side}__low", (s * 1.8, hy + 0.2, hz + 0.9), (s * 0.62, 0.8, 0.2), (s * 0.7, -0.5, 0.4), 3.6, 1.4, ("slate", "steel"), 0.55)
    for k, (x, y, rise, long) in enumerate(((0, -0.9, 0.8, 3.6), (0.75, 0.1, 0.62, 3.4), (-0.75, 0.1, 0.62, 3.4), (0, 1.1, 0.45, 3.6))):
        plume(m, f"Head__crest{k}", (x, hy + y, hz + 1.6), (x * 0.25, 0.8, rise), (x * 0.4, -0.6, 0.8), long, 1.4, ("dark", "red") if k in (0, 3) else ("slate", "steel"), 0.55)
    # Queue en éventail, barrée, à pointes rouges
    for k in range(9):
        a = math.radians((k - 4) * 13)
        d = (math.sin(a) * 1.0, math.cos(a) * 0.85, -0.42)
        plume(m, f"Tail__fan{k}", (math.sin(a) * 1.2, 3.4, 9.2 + 0.12 * (k % 2)), d, (0, 0.45, 0.9), 7.6 - 0.22 * abs(k - 4), 1.75, ("slate", "red"), 0.36)
        plume(m, f"Tail__over{k}", (math.sin(a) * 1.1, 3.1, 9.6 + 0.1 * (k % 2)), d, (0, 0.45, 0.9), 4.2, 1.6, ("dark", "steel"), 0.36)
    return base


def fan_wing(m, pieces, side, s, root, wrist, tips, thumb, wide):
    # Aile de dragon : `pieces` = (bras, main) ; bras doré en plaques, doigts dorés en éventail, voiles bleu nuit festonnées en deux tons.
    # Points pour le côté gauche (x > 0) ; tips du plus haut au plus près du corps
    W, T = pieces
    p = lambda v: Vector((s * v[0], v[1], v[2]))  # noqa: E731
    root, wrist, tips = p(root), p(wrist), [p(t) for t in tips]
    face = (tips[0] - wrist).cross(tips[-1] - wrist).normalized()
    if face.y > 0:
        face = -face  # le dessous, tourné vers l'avant
    m.beam(f"{W}__arm", start=tuple(root), end=tuple(wrist), role="night", width=wide * 1.25, depth=wide * 1.35, taper=0.72, chamfer=wide * 0.3)
    way = (wrist - root).normalized()
    long = (wrist - root).length
    for k in range(3):  # brassards dorés
        at = root + way * long * (0.3 + 0.24 * k)
        m.beam(f"{W}__band{k}", start=tuple(at), end=tuple(at + way * long * 0.12), role="gold", width=wide * (1.45 - 0.17 * k), depth=wide * (1.55 - 0.17 * k), taper=0.95, chamfer=wide * 0.3)
    m.box(f"{T}__wrist", size=(wide * 1.25,) * 3, at=tuple(wrist), role="gold", chamfer=wide * 0.36)
    m.beam(f"{T}__thumb", start=tuple(wrist), end=tuple(wrist + p(thumb)), role="goldLight", width=wide * 0.8, depth=wide * 0.8, taper=0.1)
    for k, t in enumerate(tips):
        knee = wrist + (t - wrist) * 0.7
        m.beam(f"{T}__finger{k}a", start=tuple(wrist), end=tuple(knee), role="night", width=wide * 0.66, depth=wide * 0.95, taper=0.85, chamfer=0.14)
        m.beam(f"{T}__finger{k}b", start=tuple(knee), end=tuple(t), role="goldLight", width=wide * 0.56, depth=wide * 0.8, taper=0.1)

    def web(name, a, b, role, far, lift):
        # Pan de voile en éventail depuis le poignet, large entre les directions a et b
        a, b = wrist + (a - wrist) * far, wrist + (b - wrist) * far
        blade(m, name, tuple(wrist - face * lift), tuple((a + b) / 2 - face * lift), tuple(face), role, 0.3, 0.34, ((b - a).length * 1.04 / 0.3, 1))

    def gap(piece, k, a, b, reach, dip):
        # Voile entre deux doigts : un fond en deux pans, puis une pointe couchée contre chaque doigt ; le bord dessine un arc ourlé d'or
        u, v = (a - wrist).normalized(), (b - wrist).normalized()
        la, lb = (a - wrist).length * reach, (b - wrist).length * reach
        mid = (u + v).normalized()
        deep = min(la, lb) * dip
        low = wrist + mid * deep
        c = math.sqrt((1 + u.dot(v)) / 2)
        ends = (wrist + u * deep / c, low, wrist + v * deep / c)
        for j in range(2):
            web(f"{piece}__web{k}{j}", ends[j], ends[j + 1], "veil", 1.0, 0.03 * j)
            web(f"{piece}__veil{k}{j}", ends[j], ends[j + 1], "veilDark", 0.62, -0.08 - 0.03 * j)
        for j, (way, long) in enumerate(((u, la), (v, lb))):
            foot = deep * c
            tip = wrist + way * long
            blade(m, f"{piece}__point{k}{j}", tuple(wrist + way * foot - face * 0.04), tuple(low - face * 0.04), tuple(face), "veil", min(long - foot, foot * 1.3) * 2, 0.4, (0.03, 1))
            blade(m, f"{piece}__hem{k}{j}", tuple(tip), tuple(low + (low - tip).normalized() * 0.15), tuple(face), "gold", 0.42, 0.66, 1.0)
        for j, (q, far, size) in enumerate(((0.36, 0.82, 0.8), (0.64, 0.5, 0.5))):  # étoiles dorées des deux côtés de la voile
            at = wrist + (u * (1 - q) + v * q).normalized() * deep * far
            turn = Matrix((mid.cross(face), mid, face)).transposed() @ Matrix.Rotation(math.radians(45), 3, "Z")
            m.box(f"{piece}__star{k}{j}", size=(size, size, 0.75), at=tuple(at), role="goldLight", rot=[math.degrees(c) for c in turn.to_euler("XYZ")])

    for k in range(len(tips) - 1):
        gap(T, k, tips[k], tips[k + 1], 0.86, 0.8)
    gap(W, 9, tips[-1], root, 0.84, 0.66)


def broken_sun(m, at, r):
    # Le soleil brisé : couronne dorée en huit éclats disjoints, chacun avec son rayon ; au cœur, huit fragments de lumière.
    # Tout se répète à chaque quart de tour : l'animation peut reboucler tous les 90 degrés
    cx, cy, cz = at
    for k in range(8):
        deg = 45 * k + 22.5
        t = math.radians(deg)
        odd = k % 2
        o = Vector((math.sin(t), 0, math.cos(t)))
        u = Vector((math.cos(t), 0, -math.sin(t)))
        c = Vector((cx, cy + (0.25 if odd else -0.05), cz)) + o * (r + (0.32 if odd else 0))
        turn = deg + (7 if odd else -5)
        m.box(f"Orb__arc{k}", size=(r * 0.7, 0.95, 1.25), at=tuple(c), role="gold", chamfer=0.22, rot=(0, turn, 0))
        m.box(f"Orb__rim{k}", size=(r * 0.5, 1.15, 0.45), at=tuple(c + o * 0.1), role="goldLight", chamfer=0.1, rot=(0, turn, 0))
        long = 2.5 if odd else 3.7
        blade(m, f"Orb__ray{k}", tuple(c + o * 0.45 + u * (0.15 if odd else 0)), tuple(c + o * (0.45 + long)), (0, -1, 0), "gold", 2.1, 0.7, 0.08)
        blade(m, f"Orb__rayIn{k}", tuple(c + o * 0.4 + Vector((0, -0.12, 0))), tuple(c + o * (0.4 + long * 0.62) + Vector((0, -0.12, 0))), (0, -1, 0), "ember", 1.0, 0.7, 0.08)
        # fragment de lumière, pointe vers l'extérieur
        g = Vector((cx, cy, cz)) + o * (r * 0.3)
        blade(m, f"OrbGlowA__shard{k}", tuple(g), tuple(g + o * r * (0.36 if odd else 0.46)), (0, -1, 0), "glow", 0.75, 0.6, (2.7, 1))


def dragon_leg(m, leg, s, front):
    # Patte en armure : cuisse massive sous trois plaques bordées d'or, jambière dorée, large pied à trois griffes et un ergot
    if front:
        top, knee, ankle, x = Vector((s * 2.7, -2.6, 10.6)), Vector((s * 3.4, -2.2, 5.4)), Vector((s * 3.4, -3.4, 1.6)), 3.4
    else:
        top, knee, ankle, x = Vector((s * 2.5, 4.8, 9.6)), Vector((s * 3.4, 3.3, 5.2)), Vector((s * 3.4, 5.0, 1.9)), 3.4
    m.beam(f"{leg}__thigh", start=tuple(top), end=tuple(knee), role="royal", width=3.6, depth=4.6, taper=0.66, chamfer=0.9)
    m.beam(f"{leg}__shin", start=tuple(knee + (knee - ankle) * 0.12), end=tuple(ankle), role="royal", width=2.6, depth=2.9, taper=0.82, chamfer=0.6)
    m.box(f"{leg}__knee", size=(2.5, 1.5, 2.3), at=(knee.x, knee.y - 1.1, knee.z + 0.1), role="gold", chamfer=0.5, rot=(12, 0, 0))
    way = (ankle - knee).normalized()
    m.beam(f"{leg}__greave", start=tuple(knee + way * 1.2 + Vector((0, -1.0, 0))), end=tuple(ankle + Vector((0, -0.9, 0.2))), role="gold", width=2.0, depth=1.2, taper=0.85, chamfer=0.3)
    m.beam(f"{leg}__spike", start=tuple(knee + Vector((0, 0.9, 0.3))), end=tuple(knee + Vector((s * 0.3, 3.0, 1.4))), role="goldLight", width=1.1, depth=1.1, taper=0.1)
    for k in range(3):  # plaques de la cuisse, en tuiles
        c = top + (knee - top) * (0.02 + 0.26 * k) + Vector((s * (1.75 - 0.12 * k), 0, 0.4))
        for j in (-1, 0, 1):
            plume(m, f"{leg}__plate{k}{j + 1}", c + Vector((s * -0.25 * abs(j), j * 1.35, -0.15 * abs(j))), (s * 0.36, j * 0.16, -1), (s, j * 0.25, 0.36), 2.6 - 0.15 * k, 1.75, ("night", "gold"), 0.55)
    fy = ankle.y - 0.8
    m.box(f"{leg}__foot", size=(3.2, 3.4, 1.8), at=(s * x, fy, 0.98), role="royal", chamfer=0.6)
    for k in (-1, 0, 1):
        tx, ty = s * x + k * 1.1, fy - 1.7 - (0.35 if k == 0 else 0)
        m.box(f"{leg}__toe{k + 1}", size=(1.15, 1.7, 1.35), at=(tx, ty, 0.75), role="night", chamfer=0.36)
        m.beam(f"{leg}__claw{k + 1}", start=(tx, ty - 0.6, 0.85), end=(tx + k * 0.12, ty - 2.5, 0.1), role="goldLight", width=1.0, depth=1.1, taper=0.12)
    m.beam(f"{leg}__dew", start=(s * x, fy + 1.3, 1.2), end=(s * x, fy + 2.7, 0.2), role="goldLight", width=0.8, depth=0.8, taper=0.12)


def zenith_dragon():
    # Dragon du zénith (Céleste) : le roi des Cimes. Dragon cuirassé bleu nuit bordé d'or, campé sur quatre lourdes pattes, le cou dressé ;
    # six ailes ouvertes en rayons (WingL/R, Arm1L/R, Arm2L/R), et derrière sa tête un soleil brisé qui tourne (Orb)
    m = new("ZenithDragon", **ZENITH_DRAGON)
    m.box("Body__chest", size=(6.6, 6.4, 7.0), at=(0, -2.5, 10.2), role="royal", chamfer=1.8, rot=(-8, 0, 0))
    m.box("Body__waist", size=(5.2, 5.4, 5.2), at=(0, 1.8, 9.4), role="royal", chamfer=1.4)
    m.box("Body__hips", size=(6.0, 5.2, 5.6), at=(0, 5.0, 9.0), role="royal", chamfer=1.6)
    # Plastron doré en écailles larges, un éclat de soleil au milieu
    for k, (y, z, w) in enumerate(((-6.0, 13.0, 4.4), (-6.2, 11.4, 4.8), (-5.9, 9.8, 4.6), (-5.2, 8.3, 4.0), (-4.2, 7.1, 3.4))):
        m.box(f"Body__plate{k}", size=(w, 1.0, 1.9), at=(0, y, z), role="gold" if k % 2 == 0 else "goldLight", chamfer=0.38, rot=(-6 + 14 * k, 0, 0))
    for k in range(3):
        m.box(f"Body__under{k}", size=(3.4, 2.6, 0.8), at=(0, -1.6 + 2.5 * k, 6.75 - 0.12 * k), role=("goldLight", "gold")[k % 2], chamfer=0.3)
    m.box("Body__gemFrame", size=(2.5, 0.8, 2.5), at=(0, -6.75, 11.6), role="ember", chamfer=0.25, rot=(0, 45, 0))
    m.box("BodyGlowA__gem", size=(1.6, 0.8, 1.6), at=(0, -7.05, 11.6), role="glow", chamfer=0.2, rot=(0, 45, 0))
    # Dos : trois rangs de plaques qui se recouvrent, arête de pointes dorées
    for j in range(6):
        y, top, half = -4.6 + 2.1 * j, (13.9, 13.7, 13.0, 12.3, 12.0, 11.7)[j], (3.3, 3.3, 2.9, 2.7, 2.9, 2.9)[j]
        plume(m, f"Body__back{j}", (0, y, top - 0.2), (0, 1, 0.3), (0, -0.3, 1), 3.2, 2.6, ("night", "gold"), 0.6)
        for side, s in (("L", 1), ("R", -1)):
            plume(m, f"Body__side{side}{j}a", (s * (half * 0.62), y + 0.5, top - 0.75), (s * 0.3, 1, 0.12), (s * 0.6, -0.3, 0.8), 3.0, 2.4, ("night", "gold"), 0.6)
            plume(m, f"Body__side{side}{j}b", (s * (half - 0.05), y + 0.9, top - 2.4), (s * 0.36, 1, -0.2), (s, -0.36, 0.25), 2.9, 2.4, ("night", "royalLight"), 0.6)
        m.beam(f"Body__spike{j}", start=(0, y + 0.6, top - 0.1), end=(0, y + 2.0, top + 2.1 - 0.16 * j), role="goldLight", width=0.95, depth=1.3, taper=0.1)
    # Cou dressé : plastron d'or devant, plaques derrière
    neck = [Vector(p) for p in ((0, -3.6, 12.2), (0, -5.6, 14.6), (0, -6.0, 17.2))]
    for k in range(2):
        m.beam(f"Neck__seg{k}", start=tuple(neck[k]), end=tuple(neck[k + 1]), role="royal", width=4.4 - 0.5 * k, depth=4.6 - 0.6 * k, taper=0.88, chamfer=1.1)
    for k, (y, z, w) in enumerate(((-7.3, 13.9, 3.2), (-7.9, 15.2, 3.0), (-8.0, 16.4, 2.7))):
        m.box(f"Neck__throat{k}", size=(w, 0.9, 1.5), at=(0, y, z), role=("goldLight", "gold")[k % 2], chamfer=0.32, rot=(-30 + 14 * k, 0, 0))
    for k, (y, z) in enumerate(((-3.6, 17.2), (-3.3, 15.5), (-2.4, 13.9))):
        plume(m, f"Neck__back{k}", (0, y - 0.5, z + 0.9), (0, 0.55, -0.8), (0, 0.9, 0.5), 3.0, 2.2, ("night", "gold"), 0.6)
        for side, s in (("L", 1), ("R", -1)):
            plume(m, f"Neck__side{side}{k}", (s * 1.75, y - 1.3, z + 0.8), (s * 0.18, 0.5, -0.85), (s, 0.25, 0.2), 2.9, 2.1, ("night", "gold"), 0.6)
    # Tête : long museau carré, arcades en surplomb, crocs, couronne de cornes dorées
    hy, hz = -7.2, 18.6
    m.box("Head__skull", size=(4.9, 4.8, 4.0), at=(0, hy, hz), role="royal", chamfer=1.1)
    m.beam("Head__snout", start=(0, hy - 1.8, hz - 0.3), end=(0, hy - 6.0, hz - 0.75), role="royal", width=3.5, depth=2.5, taper=0.8, chamfer=0.6)
    m.beam("Head__bridge", start=(0, hy - 1.0, hz + 1.5), end=(0, hy - 5.7, hz + 0.35), role="gold", width=1.9, depth=0.9, taper=0.7, chamfer=0.25)
    m.box("Head__crown", size=(2.7, 3.6, 0.9), at=(0, hy + 0.2, hz + 2.05), role="night", chamfer=0.3)
    m.box("Head__nose", size=(2.6, 1.0, 1.5), at=(0, hy - 5.9, hz - 0.35), role="night", chamfer=0.36)
    m.beam("Head__horn", start=(0, hy - 5.3, hz + 0.4), end=(0, hy - 6.1, hz + 2.2), role="goldLight", width=1.1, depth=1.1, taper=0.1)
    m.box("Head__palate", size=(2.6, 4.2, 0.3), at=(0, hy - 3.6, hz - 1.65), role="maw")
    m.box("Head__gullet", size=(2.8, 1.4, 1.9), at=(0, hy - 1.6, hz - 2.0), role="maw", chamfer=0.2)
    m.beam("Jaw__main", start=(0, hy - 0.6, hz - 2.4), end=(0, hy - 5.1, hz - 3.9), role="royal", width=3.0, depth=1.3, taper=0.74, chamfer=0.38)
    m.beam("Jaw__plate", start=(0, hy - 1.0, hz - 3.2), end=(0, hy - 4.7, hz - 4.4), role="gold", width=2.1, depth=0.7, taper=0.7, chamfer=0.2)
    m.beam("Jaw__tongue", start=(0, hy - 1.4, hz - 1.95), end=(0, hy - 4.4, hz - 2.95), role="tongue", width=1.3, depth=0.4, taper=0.6, chamfer=0.1)
    for k, (y, z, long) in enumerate(((-4.4, -4.1, 2.2), (-2.6, -3.6, 1.8))):
        m.beam(f"Jaw__beard{k}", start=(0, hy + y, hz + z), end=(0, hy + y + 0.9, hz + z - long), role="goldLight", width=1.0, depth=1.0, taper=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.55, 0.3, 0.4), at=(s * 0.7, hy - 6.4, hz - 0.1), role="mask", chamfer=0.1, rot=(0, s * 20, 0))
        for k, (x, y, long) in enumerate(((1.2, -6.0, 1.5), (1.45, -4.7, 1.0), (1.55, -3.4, 0.8))):
            m.beam(f"Head__fang{side}{k}", start=(s * x, hy + y, hz - 1.3 + 0.1 * k), end=(s * x, hy + y - 0.1, hz - 1.5 - long), role="tooth", width=0.62, depth=0.62, taper=0.12)
        for k, (x, y, z, long) in enumerate(((0.95, -4.9, -3.4, 1.3), (1.15, -3.7, -3.0, 0.8))):
            m.beam(f"Jaw__fang{side}{k}", start=(s * x, hy + y, hz + z), end=(s * x, hy + y - 0.1, hz + z + long), role="tooth", width=0.55, depth=0.55, taper=0.12)
        m.box(f"Head__mask{side}", size=(2.3, 0.9, 1.7), at=(s * 1.75, hy - 2.05, hz + 0.6), role="mask", chamfer=0.25, rot=(0, -s * 18, s * 34))
        m.box(f"HeadGlowA__eye{side}", size=(1.75, 0.6, 0.8), at=(s * 1.85, hy - 2.35, hz + 0.5), role="glow", chamfer=0.1, rot=(0, -s * 24, s * 34))
        m.box(f"Head__pupil{side}", size=(0.4, 0.5, 0.8), at=(s * 1.75, hy - 2.6, hz + 0.5), role="mask", chamfer=0.06, rot=(0, 0, s * 34))
        m.box(f"Head__brow{side}", size=(3.1, 1.5, 0.95), at=(s * 1.75, hy - 2.1, hz + 1.65), role="gold", chamfer=0.3, rot=(0, -s * 27, s * 28))
        # Cornes : une grande paire qui recule puis se dresse, une pointe à la joue, une collerette de piquants
        path(m, "Head", f"horn{side}", [(s * 1.7, hy - 0.4, hz + 1.5), (s * 2.9, hy + 1.2, hz + 3.0), (s * 3.5, hy + 1.6, hz + 5.2), (s * 3.2, hy + 0.9, hz + 7.4)], "goldLight", 1.9, 0.25)
        for k, (y, z, way, long) in enumerate(((0.3, 0.4, (0.85, 0.62, 0.35), 3.2), (0.5, -0.8, (0.85, 0.66, -0.1), 2.8), (0.1, -1.7, (0.7, 0.5, -0.55), 2.2))):
            a = Vector((s * 2.1, hy + y, hz + z))
            d = Vector((s * way[0], way[1], way[2])).normalized()
            m.beam(f"Ear{side}__frill{k}", start=tuple(a), end=tuple(a + d * long), role=("gold", "goldLight", "gold")[k], width=1.15, depth=0.95, taper=0.1)
        dragon_leg(m, f"LegF{side}", s, True)
        dragon_leg(m, f"LegB{side}", s, False)
        fan_wing(m, (f"Wing{side}", f"WingTip{side}"), side, s, (1.9, 0.0, 13.2), (7.6, 1.2, 18.4), [(11.6, 1.8, 30.4), (17.6, 2.3, 27.0), (19.4, 2.5, 19.8), (12.6, 2.2, 12.4)], (-0.2, -1.6, 2.3), 1.45)
        fan_wing(m, (f"Arm1{side}", f"Tip1{side}"), side, s, (2.6, 2.2, 11.8), (7.6, 3.6, 13.2), [(19.2, 4.8, 17.4), (19.8, 5.0, 11.0), (15.4, 4.9, 5.4), (9.4, 4.4, 4.6)], (0.4, -1.5, 1.5), 1.2)
        fan_wing(m, (f"Arm2{side}", f"Tip2{side}"), side, s, (2.5, 5.0, 10.6), (6.6, 6.6, 9.6), [(16.4, 8.2, 8.4), (14.6, 8.4, 3.0), (8.4, 7.8, 0.9)], (0.6, -1.3, 1.2), 1.05)
    broken_sun(m, (0, -3.4, 21.6), 5.4)
    # Queue : elle part bas, remonte, et finit en éclat de soleil
    tail = [Vector(p) for p in ((0, 6.8, 9.4), (0, 10.0, 7.2), (0, 13.2, 6.2), (0, 16.2, 7.0), (0, 18.2, 9.2))]
    for k in range(4):
        piece = "Tail" if k < 2 else "TailTip"
        w0, w1 = (4.2, 3.3, 2.5, 1.8, 1.1)[k], (4.2, 3.3, 2.5, 1.8, 1.1)[k + 1]
        m.beam(f"{piece}__seg{k}", start=tuple(tail[k]), end=tuple(tail[k + 1]), role="royal", width=w0, depth=w0, taper=w1 / w0, chamfer=w0 * 0.24)
        d = (tail[k + 1] - tail[k]).normalized()
        n = Vector((0, -d.z, d.y))
        for j in range(2):
            c = tail[k] + (tail[k + 1] - tail[k]) * (0.05 + 0.5 * j)
            w = w0 + (w1 - w0) * (0.05 + 0.5 * j)
            plume(m, f"{piece}__scute{k}{j}", c + n * w * 0.46, d + n * 0.12, n, 2.7 - 0.3 * k, w * 0.72, ("night", "gold"), 0.55)
            m.beam(f"{piece}__spike{k}{j}", start=tuple(c + n * w * 0.5), end=tuple(c + n * (w * 0.5 + 1.7 - 0.2 * k) + d * 1.1), role="goldLight", width=0.8, depth=1.0, taper=0.1)
            for side, s in (("L", 1), ("R", -1)):
                plume(m, f"{piece}__flank{side}{k}{j}", c + Vector((s * w * 0.46, 0, 0)), d + Vector((s * 0.22, 0, 0)), (s, -0.2, 0.1), 2.6 - 0.3 * k, w * 0.7, ("night", "royalLight"), 0.5)
    end, d = tail[-1], (tail[-1] - tail[-2]).normalized()
    n = Vector((0, -d.z, d.y))
    for k, (deg, long) in enumerate(((0, 4.4), (48, 3.2), (-48, 3.2), (100, 2.0), (-100, 2.0))):
        t = math.radians(deg)
        w = d * math.cos(t) + Vector((math.sin(t), 0, 0))
        blade(m, f"TailTip__star{k}", tuple(end), tuple(end + w * long), tuple(n), ("goldLight", "gold", "gold", "ember", "ember")[k], 1.5, 0.8, 0.08)
    blade(m, "TailTipGlowA__heart", tuple(end - d * 0.8), tuple(end + d * 2.2), tuple(n), "glow", 0.8, 1.15, 0.2)
    return m


BUILDERS = {
    "Alicanto": alicanto,
    "Dahu": dahu,
    "Pegasus": pegasus,
    "CloudWhale": cloud_whale,
    "ThunderTiger": thunder_tiger,
    "StormRoc": storm_roc,
    "ZenithDragon": zenith_dragon,
    "Wolpertinger": wolpertinger,
}

# Centres de rotation des pièces (Blender), pour rig-animal.lua
PIVOTS = {
    "ZenithDragon": {
        "Body": (0, 0.8, 8.5), "Neck": (0, -3.4, 12.0), "Head": (0, -5.9, 17.2), "Jaw": (0, -7.6, 16.4), "EarL": (2.0, -6.9, 18.2), "EarR": (-2.0, -6.9, 18.2),
        "Orb": (0, -3.4, 21.6), "Tail": (0, 6.6, 9.4), "TailTip": (0, 13.2, 6.2), "LegFL": (2.9, -2.6, 9.6), "LegFR": (-2.9, -2.6, 9.6),
        "LegBL": (2.7, 4.6, 8.8), "LegBR": (-2.7, 4.6, 8.8), "WingL": (1.9, 0, 13.2), "WingR": (-1.9, 0, 13.2), "WingTipL": (7.6, 1.2, 18.4), "WingTipR": (-7.6, 1.2, 18.4),
        "Arm1L": (2.6, 2.2, 11.8), "Arm1R": (-2.6, 2.2, 11.8), "Tip1L": (7.6, 3.6, 13.2), "Tip1R": (-7.6, 3.6, 13.2), "Arm2L": (2.5, 5.0, 10.6), "Arm2R": (-2.5, 5.0, 10.6),
        "Tip2L": (6.6, 6.6, 9.6), "Tip2R": (-6.6, 6.6, 9.6),
    },
    "StormRoc": {
        "Body": (0, 0.4, 6.85), "Head": (0, -2.4, 9.05), "Jaw": (0, -7.0, 11.55), "EarL": (1.6, -5.9, 14.45), "EarR": (-1.6, -5.9, 14.45), "Tail": (0, 3.2, 6.05), "LegBL": (2.0, 0.2, 5.95), "LegBR": (-2.0, 0.2, 5.95),
        "WingL": (2.0, -0.9, 8.65), "WingR": (-2.0, -0.9, 8.65), "WingTipL": (5.6, -0.3, 12.25), "WingTipR": (-5.6, -0.3, 12.25), "Puff1": (8.6, 2.3, 4.15), "Puff2": (-8.6, 2.3, 4.15),
    },
    "ThunderTiger": {
        "Body": (0, 0.6, 7.0), "Head": (0, -3.4, 9.2), "Jaw": (0, -7.6, 7.6), "EarL": (2.1, -6.3, 12.2), "EarR": (-2.1, -6.3, 12.2), "Tail": (0, 6.4, 8.8), "TailTip": (0, 10.3, 8.6),
        "LegFL": (2.25, -2.5, 8.0), "LegFR": (-2.25, -2.5, 8.0), "LegBL": (2.1, 4.4, 7.6), "LegBR": (-2.1, 4.4, 7.6), "WingL": (2.0, -1.4, 9.6), "WingR": (-2.0, -1.4, 9.6), "WingTipL": (4.6, -0.3, 12.6), "WingTipR": (-4.6, -0.3, 12.6),
        "Flare1": (0.95, 1.0, 8.0), "Flare2": (-0.95, 1.0, 8.0),
    },
    "CloudWhale": {
        "Body": (0, 1.5, 5.0), "Head": (0, -2.4, 5.2), "Jaw": (0, -2.2, 3.9), "Plume": (0, -4.7, 4.0), "WingL": (4.0, -1.0, 3.9), "WingR": (-4.0, -1.0, 3.9),
        "Tail": (0, 8.8, 6.1), "TailTip": (0, 12.7, 7.2), "Tree": (-0.6, 4.2, 10.3), "Puff1": (4.0, -3.6, 1.1), "Puff2": (-4.0, 1.6, 1.1), "Puff3": (1.6, 6.6, 1.7),
    },
    "Pegasus": {
        "Body": (0, 0.9, 5.2), "Head": (0, -2.2, 8.2), "EarL": (1.2, -5.4, 14.6), "EarR": (-1.2, -5.4, 14.6), "Mane": (0, -3.6, 12.2), "Tail": (0, 5.0, 8.3),
        "LegFL": (1.45, -2.1, 5.2), "LegFR": (-1.45, -2.1, 5.2), "LegBL": (1.45, 3.7, 5.4), "LegBR": (-1.45, 3.7, 5.4),
        "WingL": (2.0, -0.9, 8.3), "WingR": (-2.0, -0.9, 8.3), "WingTipL": (4.1, -0.4, 11.6), "WingTipR": (-4.1, -0.4, 11.6),
    },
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
    "ZenithDragon": {
        "Head": "Neck", "Jaw": "Head", "EarL": "Head", "EarR": "Head", "Orb": "Head", "TailTip": "Tail",
        "WingTipL": "WingL", "WingTipR": "WingR", "Tip1L": "Arm1L", "Tip1R": "Arm1R", "Tip2L": "Arm2L", "Tip2R": "Arm2R",
    },
    "StormRoc": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "ThunderTiger": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "TailTip": "Tail", "WingTipL": "WingL", "WingTipR": "WingR"},
    "CloudWhale": {"Jaw": "Head", "Plume": "Head", "TailTip": "Tail"},
    "Pegasus": {"EarL": "Head", "EarR": "Head", "Mane": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "Dahu": {"EarL": "Head", "EarR": "Head"},
    "Alicanto": {"Jaw": "Head"},
    "Wolpertinger": {"EarL": "Head", "EarR": "Head"},
}
