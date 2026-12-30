import math

# Animaux du boss du Nouvel An (doc 14 §4), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (ou `zone("newyear")` de tools/animals/atelier.py). Ils vont dans ReplicatedStorage/Assets/Animals/<Id> ; leurs œufs
# et l'Œuf 2027 sont dans newyear_eggs.py. Leurs animations sont dans Config/AnimalAnims.

# Plumage indigo (ni bleu nuit du ciel de l'arène, ni noir), cadran ivoire, laiton orangé (pas l'or de la mutation), et une
# seule lumière : le bleu électrique du boss
OWL = dict(
    plume=fur("#4B43B8"), plumeDark=fur("#322A86"), plumeLight=fur("#7670E2"), down=fur("#B9B4F6"), dial=flat("#FFF0CF"), dialShade=flat("#E2C99A"),
    brass=flat("#DE9234"), brassLight=flat("#FFC062"), brassDark=flat("#935420"), hand=flat("#141034"), socket=flat("#1D1850"), beak=flat("#F0A040"), glow=flat("#22D3FF"),
)
OWL_DIAL = (0, -4.35, 7.5)  # milieu du cadran : les deux aiguilles tournent autour
OWL_HALO = (0, 4.9, 16.6)  # moyeu du grand engrenage, derrière la tête


def clock_hand(m, piece, name, start, end, wide=0.75):
    # Une plume du bout de l'aile : une aiguille d'horloge, sa tige, son losange et sa pointe
    a, b = Vector(start), Vector(end)  # noqa: F821
    at = lambda u: tuple(a + (b - a) * u)  # noqa: E731
    m.beam(f"{piece}__{name}Stem", start=at(0), end=at(0.72), role="brass", width=0.5, depth=wide, chamfer=0.14)
    m.beam(f"{piece}__{name}Low", start=at(0.6), end=at(0.76), role="brassLight", width=0.62, depth=wide * 2.3, chamfer=0.18)
    m.beam(f"{piece}__{name}Tip", start=at(0.73), end=at(1), role="brassLight", width=0.56, depth=wide * 2.0, chamfer=0.12, taper=0.12)


def clock_owl():
    # Hibou-horloge (Exclusif) : le gardien de minuit. Grand hibou campé sur deux serres de laiton, sourcils froncés, deux
    # aigrettes en cornes, des yeux électriques cerclés d'engrenages. Sur le ventre, un cadran bloqué à minuit moins une ;
    # derrière la tête, une grande roue dentée. Ses ailes à moitié ouvertes finissent en aiguilles d'horloge, un
    # balancier pend sous le ventre. Cachés dans le corps : quatre éclairs, pour les douze coups
    m = new("ClockOwl", **OWL)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.box(leg + "thigh", size=(3.4, 3.8, 2.8), at=(s * 2.6, 0.1, 3.4), role="plumeDark", chamfer=0.7)
        m.box(leg + "cuff", size=(2.5, 2.7, 0.7), at=(s * 2.6, -0.1, 2.0), role="down", chamfer=0.2)
        m.box(leg + "foot", size=(2.0, 2.3, 1.8), at=(s * 2.6, -0.3, 0.9), role="brassDark", chamfer=0.3)
        for k, x in enumerate((-1.0, 0.0, 1.0)):
            m.beam(leg + f"toe{k}", start=(s * 2.6 + x * 0.7, -1.1, 0.95), end=(s * 2.6 + x * 1.25, -3.0, 0.75), role="brass", width=0.85, depth=0.9, chamfer=0.2)
            m.beam(leg + f"claw{k}", start=(s * 2.6 + x * 1.22, -2.8, 0.85), end=(s * 2.6 + x * 1.4, -4.1, 0.12), role="hand", width=0.55, depth=0.6, chamfer=0.12, taper=0.3)
        m.beam(leg + "spur", start=(s * 2.6, 0.7, 0.9), end=(s * 2.6, 2.2, 0.3), role="brass", width=0.75, depth=0.7, chamfer=0.16, taper=0.4)

    # Corps en œuf, trois blocs ; le dos porte des rangs de plumes
    m.box("Body__low", size=(8.4, 6.8, 3.4), at=(0, 0.1, 4.9), role="plumeDark", chamfer=1.1)
    m.box("Body__main", size=(9.8, 7.8, 5.4), at=(0, 0.1, 7.9), role="plume", chamfer=1.3)
    m.box("Body__top", size=(8.6, 7.0, 3.2), at=(0, 0.1, 11.0), role="plume", chamfer=0.9)
    for row, (z, y, n) in enumerate(((10.6, 3.65, 3), (8.6, 4.0, 4), (6.6, 3.9, 3))):
        for k in range(n):
            x = (k - (n - 1) / 2) * 2.15
            m.box(f"Body__scale{row}{k}", size=(1.9, 0.6, 1.9), at=(x, y, z), role="plumeLight" if (k + row) % 2 else "plumeDark", chamfer=0.3, rot=(-8, 0, 0))
    # Collerette de duvet, en pointes
    m.box("Body__ruff", size=(8.2, 6.8, 1.2), at=(0, -0.1, 12.2), role="down", chamfer=0.4)
    for k, x in enumerate((-3.2, -1.6, 0.0, 1.6, 3.2)):
        m.box(f"Body__ruffTip{k}", size=(1.35, 0.8, 1.35), at=(x, -3.45 + abs(x) * 0.12, 11.75), role="down", chamfer=0.25, rot=(0, 45, 0))

    # Le cadran : une lunette de laiton crantée, un fond ivoire, douze repères ; celui de minuit brille
    x0, y0, z0 = OWL_DIAL
    face = dict(sides=12, turn=15, rot=(90, 0, 0))
    m.prism("Body__bezel", radius=4.15, height=0.9, at=(0, y0 + 0.55, z0), role="brassDark", **face)
    m.prism("Body__rim", radius=3.85, height=0.7, at=(0, y0 + 0.28, z0), role="brass", **face)
    m.prism("Body__dial", radius=3.3, height=0.5, at=(0, y0 + 0.1, z0), role="dial", **face)
    m.prism("Body__inner", radius=1.35, height=0.16, at=(0, y0 - 0.18, z0), role="dialShade", **face)
    for k in range(12):
        t = math.radians(k * 30)
        at = lambda r, y: (math.sin(t) * r, y, z0 + math.cos(t) * r)  # noqa: E731, B023
        m.box(f"Body__cog{k}", size=(1.1, 0.8, 0.8), at=at(4.15, y0 + 0.5), role="brass", chamfer=0.18, rot=(0, k * 30, 0))
        if k == 0:
            m.box("BodyGlowA__midnight", size=(0.72, 0.34, 1.05), at=at(2.62, y0 - 0.25), role="glow", chamfer=0.14)
        else:
            big = k % 3 == 0
            m.box(f"Body__mark{k}", size=(0.58 if big else 0.32, 0.22, 0.95 if big else 0.62), at=at(2.62, y0 - 0.2), role="hand", chamfer=0.06, rot=(0, k * 30, 0))
    # Minuit moins une : la grande aiguille s'arrête juste avant l'autre
    for piece, turn, long, wide, y in (("HandH", 0, 2.0, 0.62, -0.38), ("HandM", -15, 3.1, 0.42, -0.62)):
        t = math.radians(turn)
        at = lambda r: (math.sin(t) * r, y0 + y, z0 + math.cos(t) * r)  # noqa: E731, B023
        m.box(f"{piece}__stem", size=(wide * 0.7, 0.2, long), at=at(long * 0.5 - 0.3), role="hand", chamfer=0.05, rot=(0, turn, 0))
        m.box(f"{piece}__head", size=(wide * 1.45, 0.24, wide * 1.45), at=at(long * 0.66), role="hand", chamfer=0.05, rot=(0, turn + 45, 0))
        m.prism(f"{piece}__hub", radius=0.55 if piece == "HandH" else 0.4, height=0.24, at=(0, y0 + y, z0), role="brass" if piece == "HandM" else "hand", sides=8, turn=22.5, rot=(90, 0, 0))

    # Balancier, sous le cadran
    m.box("Pendulum__rod", size=(0.45, 0.4, 2.4), at=(0, -2.9, 3.1), role="brassDark", chamfer=0.1)
    m.prism("Pendulum__disc", radius=1.05, height=0.6, at=(0, -2.95, 1.7), role="brass", sides=8, turn=22.5, rot=(90, 0, 0))
    m.prism("Pendulum__boss", radius=0.55, height=0.3, at=(0, -3.3, 1.7), role="brassLight", sides=8, turn=22.5, rot=(90, 0, 0))

    # Tête : large, carrée, masque clair ; deux yeux en engrenages sous des sourcils de rapace
    m.box("Head__skull", size=(9.0, 6.8, 6.4), at=(0, 0.0, 15.6), role="plume", chamfer=1.2)
    m.box("Head__cap", size=(6.6, 5.4, 1.2), at=(0, 0.2, 18.9), role="plumeDark", chamfer=0.4)
    m.box("Head__nape", size=(6.4, 0.9, 4.4), at=(0, 3.3, 15.4), role="plumeDark", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        eye = dict(rot=(90, 0, 0))
        m.box(f"Head__mask{side}", size=(4.0, 0.7, 4.8), at=(s * 2.1, -3.35, 15.2), role="down", chamfer=0.7)
        m.prism(f"Head__cog{side}", radius=2.0, height=0.6, at=(s * 2.1, -3.75, 15.6), role="brassDark", sides=8, turn=22.5, **eye)
        for k in range(8):
            t = math.radians(k * 45)
            m.box(f"Head__tooth{side}{k}", size=(0.75, 0.55, 0.6), at=(s * 2.1 + math.sin(t) * 1.98, -3.75, 15.6 + math.cos(t) * 1.98), role="brass", chamfer=0.12, rot=(0, k * 45, 0))
        m.prism(f"Head__ring{side}", radius=1.72, height=0.3, at=(s * 2.1, -4.1, 15.6), role="brass", sides=8, turn=22.5, **eye)
        m.prism(f"HeadGlowA__iris{side}", radius=1.38, height=0.3, at=(s * 2.1, -4.25, 15.6), role="glow", sides=8, turn=22.5, **eye)
        m.box(f"Head__pupil{side}", size=(0.72, 0.24, 1.5), at=(s * 1.8, -4.46, 15.45), role="ink", chamfer=0.16)
        m.box(f"Head__shine{side}", size=(0.32, 0.14, 0.36), at=(s * 1.8 - 0.16, -4.6, 15.8), role="white")
        # Le sourcil coupe le haut de l'œil et file dans l'aigrette
        m.beam(f"Head__brow{side}", start=(s * 0.35, -4.5, 15.95), end=(s * 4.3, -4.0, 18.2), role="plumeDark", width=1.3, depth=1.35, chamfer=0.3)
        m.beam(f"Head__browEdge{side}", start=(s * 0.5, -5.05, 15.65), end=(s * 4.0, -4.6, 17.65), role="brass", width=0.4, depth=0.42, chamfer=0.1)
        m.beam(f"Head__horn{side}", start=(s * 3.2, -2.6, 17.9), end=(s * 5.6, -1.2, 21.4), role="plume", width=2.0, depth=2.0, chamfer=0.4, taper=0.6)
        m.beam(f"Head__hornTip{side}", start=(s * 5.4, -1.3, 21.1), end=(s * 6.5, -0.5, 23.6), role="brassLight", width=1.15, depth=1.15, chamfer=0.2, taper=0.2)
        m.beam(f"Head__hornBack{side}", start=(s * 3.2, -0.6, 17.9), end=(s * 5.0, 1.4, 20.6), role="plumeLight", width=1.6, depth=1.5, chamfer=0.3, taper=0.3)
        for k, (z, w) in enumerate(((14.2, 1.7), (13.0, 1.4))):
            m.beam(f"Head__cheek{side}{k}", start=(s * 3.9, -1.6, z + 0.5), end=(s * (5.9 - k * 0.5), -0.6, z - 0.7), role=("plumeLight", "plumeDark")[k], width=w, depth=1.1, chamfer=0.25, taper=0.35)
    m.beam("Head__beak", start=(0, -4.1, 14.9), end=(0, -5.7, 13.9), role="beak", width=1.5, depth=1.6, chamfer=0.3, taper=0.75)
    m.beam("Head__hook", start=(0, -5.45, 14.2), end=(0, -5.75, 12.5), role="brassDark", width=0.95, depth=0.9, chamfer=0.18, taper=0.25)
    m.beam("Jaw__beak", start=(0, -3.4, 13.45), end=(0, -5.0, 12.95), role="beak", width=1.0, depth=0.6, chamfer=0.15, taper=0.6)

    # La grande roue : une couronne à douze dents, six rayons, un moyeu tenu au dos par un bras de laiton
    hx, hy, hz = OWL_HALO
    m.beam("Body__arm", start=(0, 3.2, 11.0), end=(0, hy - 0.2, hz), role="brassDark", width=1.1, depth=0.9, chamfer=0.2)
    ring = 6.2
    for k in range(12):
        t, u = math.radians(k * 30 - 15), math.radians(k * 30 + 15)
        a, b = ((math.sin(q) * ring, hy + 0.1, hz + math.cos(q) * ring) for q in (t, u))
        m.beam(f"Halo__arc{k}", start=a, end=b, role="brass", width=0.85, depth=1.15, chamfer=0.16)
        t = math.radians(k * 30)
        m.box(f"Halo__tooth{k}", size=(1.35, 0.8, 1.5), at=(math.sin(t) * 6.95, hy + 0.1, hz + math.cos(t) * 6.95), role="brassLight" if k % 3 == 0 else "brass", chamfer=0.2, rot=(0, k * 30, 0))
        if k % 2 == 0:
            m.box(f"Halo__spoke{k}", size=(0.7, 0.5, 5.2), at=(math.sin(t) * 3.4, hy + 0.1, hz + math.cos(t) * 3.4), role="brassDark", chamfer=0.12, rot=(0, k * 30, 0))
        if k % 3 == 0:
            for q, y in enumerate((hy - 0.4, hy + 0.6)):
                m.box(f"HaloGlowA__gem{k}{q}", size=(0.75, 0.3, 0.75), at=(math.sin(t) * 6.35, y, hz + math.cos(t) * 6.35), role="glow", chamfer=0.12, rot=(0, k * 30 + 45, 0))
    m.prism("Halo__hub", radius=1.35, height=0.95, at=(0, hy + 0.1, hz), role="brass", sides=8, turn=22.5, rot=(90, 0, 0))

    # Ailes : un bras qui monte, un bout qui s'ouvre ; des plumes indigo, puis des aiguilles de laiton
    for side, s in (("L", 1), ("R", -1)):
        root, wrist, end = (3.4, 1.9, 11.2), (8.0, 2.4, 14.4), (11.2, 2.6, 13.2)
        pt = lambda a, b, u: tuple(a[q] + (b[q] - a[q]) * u for q in range(3))  # noqa: E731
        fl = lambda p: (s * p[0], p[1], p[2])  # noqa: E731, B023
        m.box(f"Wing{side}__shoulder", size=(2.6, 3.0, 2.8), at=fl((4.4, 1.4, 11.2)), role="plumeLight", chamfer=0.6)
        m.beam(f"Wing{side}__bone", start=fl(root), end=fl(wrist), role="plumeLight", width=1.6, depth=2.1, chamfer=0.45)
        m.prism(f"Wing{side}__gear", radius=1.35, height=1.9, at=fl(wrist), role="brass", sides=8, turn=22.5, rot=(90, 0, 0))
        m.prism(f"Wing{side}__pin", radius=0.65, height=2.3, at=fl(wrist), role="brassDark", sides=8, turn=22.5, rot=(90, 0, 0))
        m.beam(f"WingTip{side}__bone", start=fl(wrist), end=fl(end), role="plumeLight", width=1.3, depth=1.7, chamfer=0.35)
        for k, (u, ex, ez) in enumerate(((0.2, 5.6, 4.6), (0.5, 7.0, 4.9), (0.82, 8.3, 5.6))):
            a, b = pt(root, wrist, u), (ex, 2.9 + 0.15 * k, ez)
            m.beam(f"Wing{side}__long{k}", start=fl((a[0], a[1] + 0.45, a[2])), end=fl(pt(a, b, 0.82)), role="plume" if k % 2 else "plumeDark", width=0.6, depth=2.3, chamfer=0.2)
            m.beam(f"Wing{side}__longTip{k}", start=fl(pt(a, b, 0.78)), end=fl(b), role="plumeLight", width=0.5, depth=1.9, chamfer=0.16, taper=0.35)
            c = pt(a, b, 0.42)
            m.beam(f"Wing{side}__cover{k}", start=fl((a[0], a[1] - 0.3, a[2])), end=fl((c[0], c[1] - 0.4, c[2])), role="plumeLight" if k % 2 else "plume", width=0.6, depth=2.1, chamfer=0.2)
        for k, (u, ex, ez) in enumerate(((0.12, 9.8, 5.0), (0.42, 11.6, 5.6), (0.72, 13.0, 7.0), (0.98, 13.9, 9.0))):
            a, b = pt(wrist, end, u), (ex, 3.0 + 0.12 * k, ez)
            clock_hand(m, f"WingTip{side}", f"hand{k}", fl((a[0], a[1] + 0.35, a[2])), fl(b))
            c = pt(a, b, 0.45)
            m.beam(f"WingTip{side}__cover{k}", start=fl((a[0], a[1] - 0.2, a[2])), end=fl((c[0], c[1] - 0.3, c[2])), role="plume" if k % 2 else "plumeLight", width=0.55, depth=1.7, chamfer=0.16, taper=0.75)

    # Queue courte, en éventail vers le bas
    for k in range(5):
        x = (k - 2) * 1.35
        m.beam(f"Tail__vane{k}", start=(x * 0.5, 2.6, 5.6), end=(x, 5.6 - abs(k - 2) * 0.25, 2.6), role="plume" if k % 2 else "plumeDark", width=1.6, depth=0.6, chamfer=0.18)
        m.beam(f"Tail__tip{k}", start=(x * 0.96, 5.4 - abs(k - 2) * 0.25, 2.8), end=(x * 1.12, 6.5 - abs(k - 2) * 0.3, 1.6), role="brass", width=1.3, depth=0.5, chamfer=0.14, taper=0.4)

    # Quatre éclairs, cachés dans le corps au repos
    for n in range(1, 5):
        dots = [(-0.5, 5.4), (0.75, 6.9), (-0.6, 7.5), (0.8, 9.2), (0.0, 10.8)]
        for k, (a, b) in enumerate(zip(dots, dots[1:])):
            wide = (0.7, 1.35, 1.5, 0.85)[k]
            m.beam(f"Bolt{n}GlowA__zig{k}", start=(a[0], 0.1, a[1]), end=(b[0], 0.1, b[1]), role="glow", width=0.7, depth=wide, chamfer=0.1)
        m.box(f"Bolt{n}__core", size=(0.3, 0.25, 0.3), at=(0, 0.1, 7.3), role="white")
    return m


# Acier bleu roi, laiton doré et lumière électrique : les couleurs du Titan de Minuit (tools/sculpt/titan.py)
TITAN = dict(
    steel=fur("#3F56C0"), steelDark=fur("#25317C"), steelLight=fur("#93A8F0"), gold=flat("#FFB52E"), goldLight=flat("#FFDC7A"), goldDark=flat("#B4691C"),
    copper=flat("#CE7840"), dark=flat("#10143A"), glow=flat("#1FC4FF"),
)
TITAN_DIAL = (0, -3.75, 9.3)  # milieu du cadran de la poitrine
TITAN_HALO = (0, 4.7, 15.2)  # centre du cadran brisé, dans le dos
TITAN_GRIP = (-10.9, -2.6, 13.6)  # poing droit : l'épée tourne autour


def spear(m, piece, name, start, end, wide=1.5):
    # Aiguille d'horloge en fer de lance : bague, base évasée, longue pointe
    a, b = Vector(start), Vector(end)  # noqa: F821
    at = lambda u: tuple(a + (b - a) * u)  # noqa: E731
    m.beam(f"{piece}__{name}Neck", start=at(0), end=at(0.2), role="goldDark", width=wide * 0.55, depth=wide * 0.55, chamfer=0.12)
    m.beam(f"{piece}__{name}Low", start=at(0.36), end=at(0.12), role="gold", width=wide, depth=wide, chamfer=0.2, taper=0.45)
    m.beam(f"{piece}__{name}Tip", start=at(0.34), end=at(1), role="goldLight", width=wide, depth=wide, chamfer=0.16, taper=0.1)


def cog(m, piece, name, at, radius, depth, teeth, role, rot=(90, 0, 0)):
    # Roue dentée debout, de face
    m.prism(f"{piece}__{name}", radius=radius, height=depth, at=at, role=role, sides=8, turn=22.5, rot=rot)
    for k in range(teeth):
        t = 2 * math.pi * k / teeth
        m.box(f"{piece}__{name}Tooth{k}", size=(radius * 0.42, depth * 0.85, radius * 0.36), at=(at[0] + math.sin(t) * radius * 1.04, at[1], at[2] + math.cos(t) * radius * 1.04), role=role, chamfer=0.1, rot=(0, math.degrees(t), 0))


def mini_titan():
    # Mini-Titan (Exclusif) : le Titan de Minuit en modèle réduit, trapu, posé sur deux bottes à griffes. Heaume à étrave
    # dorée, yeux en V, dents de lumière, deux grandes cornes et une couronne d'aiguilles ; cadran noir sur la poitrine ;
    # épaulières hérissées ; l'épée levée à droite, la main griffue à gauche ; dans le dos, le cadran brisé du monde.
    # Cachées dans le corps : quatre aiguilles géantes, qui jaillissent du sol quand il plante son épée
    m = new("MiniTitan", **TITAN)  # noqa: F821
    front = dict(rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        x = s * 2.75
        m.box(leg + "thigh", size=(2.6, 3.0, 2.2), at=(x, 0.3, 5.1), role="dark", chamfer=0.4)
        m.box(leg + "shin", size=(3.5, 3.9, 3.0), at=(x, 0.2, 2.9), role="steel", chamfer=0.6)
        m.box(leg + "plate", size=(2.3, 0.7, 2.6), at=(x, -1.95, 3.2), role="steelLight", chamfer=0.25)
        m.box(leg + "cuff", size=(3.9, 4.3, 0.7), at=(x, 0.2, 4.35), role="gold", chamfer=0.2)
        cog(m, f"LegF{side}", "knee", (x, -2.35, 4.4), 0.95, 0.6, 6, "goldLight")
        m.prism(f"LegF{side}GlowA__knee", radius=0.5, height=0.3, at=(x, -2.75, 4.4), role="glow", sides=8, turn=22.5, **front)
        m.box(leg + "sole", size=(3.9, 4.7, 1.3), at=(x, -0.2, 0.95), role="steelDark", chamfer=0.35)
        for k, d in enumerate((-1.15, 0.0, 1.15)):
            m.beam(leg + f"claw{k}", start=(x + d, -2.1, 1.05), end=(x + d * 1.35, -4.6, 0.32), role="goldLight" if k == 1 else "gold", width=1.05, depth=1.1, chamfer=0.2, taper=0.25)
        m.beam(leg + "spur", start=(x, 1.9, 1.2), end=(x, 3.7, 1.9), role="gold", width=0.9, depth=0.9, chamfer=0.2, taper=0.25)

    # Taille annelée, puis le torse en V
    m.box("Body__hip", size=(6.6, 4.4, 1.5), at=(0, 0.3, 5.9), role="steelDark", chamfer=0.45)
    m.box("Body__buckle", size=(2.0, 0.8, 1.7), at=(0, -2.1, 5.6), role="gold", chamfer=0.25, rot=(0, 45, 0))
    m.box("Body__chest", size=(10.2, 6.6, 5.4), at=(0, 0.2, 9.9), role="steel", chamfer=1.0)
    m.box("Body__belly", size=(7.6, 5.4, 2.2), at=(0, 0.2, 7.2), role="steelDark", chamfer=0.7)
    m.box("Body__collar", size=(8.2, 5.8, 1.0), at=(0, 0.3, 12.7), role="dark", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        # Plaque de poitrine claire, lèvre d'or, trois fentes de lumière ; côtes dorées à la taille
        m.box(f"Body__plate{side}", size=(3.0, 0.8, 3.2), at=(s * 3.75, -3.15, 11.0), role="steelLight", chamfer=0.35)
        m.beam(f"Body__lip{side}", start=(s * 5.3, -3.3, 9.9), end=(s * 2.4, -3.6, 8.2), role="gold", width=0.7, depth=0.75, chamfer=0.15)
        for k in range(3):
            m.box(f"BodyGlowA__slit{side}{k}", size=(0.42, 0.3, 1.3), at=(s * (3.1 + k * 0.62), -3.62, 11.7 - k * 0.12), role="glow", chamfer=0.1, rot=(0, s * -14, 0))
        for k, z in enumerate((7.5, 6.5)):
            m.beam(f"Body__rib{side}{k}", start=(s * 1.6, -2.75, z - 0.5), end=(s * (4.3 - k * 0.5), -1.4, z + 0.25), role=("gold", "steelLight")[k], width=0.8, depth=0.75, chamfer=0.16, taper=0.45)
        # Pistons de cuivre, derrière les épaules
        m.prism(f"Body__coil{side}", radius=0.75, height=2.6, at=(s * 3.9, 2.4, 14.0), role="copper", sides=8, turn=22.5)
        m.prism(f"BodyGlowA__coil{side}", radius=0.6, height=0.6, at=(s * 3.9, 2.4, 15.55), role="glow", sides=8, turn=22.5)
    for k in range(3):
        m.box(f"Body__spine{k}", size=(2.4 - k * 0.3, 1.0, 1.7), at=(0, 3.6, 11.4 - k * 2.0), role=("gold", "steelLight", "gold")[k], chamfer=0.3)

    # Le cadran : lunette d'or crantée, fond noir, douze repères de lumière, un rouage et le cœur allumé
    x0, y0, z0 = TITAN_DIAL
    face = dict(sides=12, turn=15, rot=(90, 0, 0))
    m.prism("Body__bezel", radius=3.45, height=0.9, at=(0, y0 + 0.45, z0), role="goldDark", **face)
    m.prism("Body__rim", radius=3.2, height=0.7, at=(0, y0 + 0.2, z0), role="gold", **face)
    m.prism("Body__dial", radius=2.65, height=0.5, at=(0, y0 + 0.02, z0), role="dark", **face)
    cog(m, "Body", "wheel", (0, y0 - 0.22, z0), 1.15, 0.2, 8, "goldDark")
    m.prism("BodyGlowA__heart", radius=0.72, height=0.24, at=(0, y0 - 0.34, z0), role="glow", sides=8, turn=22.5, **front)
    for k in range(12):
        t = math.radians(k * 30)
        at = lambda r, y: (math.sin(t) * r, y, z0 + math.cos(t) * r)  # noqa: E731, B023
        if k % 2 == 0:
            m.box(f"Body__stud{k}", size=(0.8, 0.6, 0.7), at=at(3.4, y0 + 0.35), role="goldLight", chamfer=0.15, rot=(0, k * 30, 0))
        big = k % 3 == 0
        m.box(f"BodyGlowA__mark{k}", size=(0.42 if big else 0.24, 0.24, 0.72 if big else 0.5), at=at(2.1, y0 - 0.26), role="glow", chamfer=0.06, rot=(0, k * 30, 0))
    for piece, turn, long, wide, y, role in (("HandH", 0, 1.9, 0.85, -0.5, "goldLight"), ("HandM", -30, 2.7, 0.7, -0.68, "gold")):
        t = math.radians(turn)
        at = lambda r: (math.sin(t) * r, y0 + y, z0 + math.cos(t) * r)  # noqa: E731, B023
        m.box(f"{piece}__stem", size=(wide * 0.6, 0.18, long), at=at(long * 0.42), role=role, chamfer=0.05, rot=(0, turn, 0))
        m.box(f"{piece}__head", size=(wide * 1.3, 0.2, wide * 1.3), at=at(long * 0.66), role=role, chamfer=0.05, rot=(0, turn + 45, 0))
        m.prism(f"{piece}__hub", radius=0.36, height=0.2, at=(0, y0 + y, z0), role=role, sides=8, turn=22.5, **front)

    # Heaume : crâne d'acier, joues sombres qui descendent en pointe, étrave dorée du front au menton
    m.box("Head__skull", size=(7.6, 6.6, 5.6), at=(0, 0.2, 16.6), role="steel", chamfer=1.1)
    m.box("Head__dome", size=(5.4, 5.2, 1.0), at=(0, 0.4, 19.6), role="steelDark", chamfer=0.35)
    m.box("Head__nape", size=(5.8, 1.0, 4.6), at=(0, 3.4, 16.0), role="steelDark", chamfer=0.35)
    m.box("Head__socket", size=(6.6, 0.7, 3.2), at=(0, -3.1, 15.9), role="dark", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"HeadGlowA__eye{side}", start=(s * 0.75, -3.75, 15.15), end=(s * 3.55, -3.35, 17.0), role="glow", width=0.6, depth=1.15, chamfer=0.15)
        m.beam(f"Head__brow{side}", start=(s * 0.2, -4.0, 16.4), end=(s * 4.1, -3.3, 18.7), role="steelLight", width=1.1, depth=1.6, chamfer=0.3)
        m.beam(f"Head__browEdge{side}", start=(s * 0.35, -4.45, 15.85), end=(s * 4.15, -3.75, 18.05), role="gold", width=0.5, depth=0.5, chamfer=0.12)
        m.beam(f"Head__cheek{side}", start=(s * 3.55, -2.3, 16.4), end=(s * 1.75, -3.4, 12.9), role="steelDark", width=1.5, depth=1.9, chamfer=0.35, taper=0.6)
        m.beam(f"Head__cheekEdge{side}", start=(s * 4.0, -2.75, 16.2), end=(s * 2.15, -4.0, 12.8), role="steelLight", width=0.5, depth=0.55, chamfer=0.12, taper=0.6)
        # Cornes : bague, montée vers l'extérieur, puis la pointe revient
        cog(m, "Head", f"ear{side}", (s * 4.1, 0.3, 17.2), 1.25, 0.9, 6, "goldDark", rot=(90, 0, 0))
        pts = [(3.7, 0.2, 17.5), (6.2, 0.0, 18.6), (7.1, -0.2, 21.0), (6.0, -0.4, 24.4)]
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            wide = (1.9, 1.6, 1.25)[k]
            m.beam(f"Head__horn{side}{k}", start=(s * a[0], a[1], a[2]), end=(s * b[0], b[1], b[2]), role=("goldDark", "gold", "goldLight")[k], width=wide, depth=wide, chamfer=0.28, taper=(0.85, 0.8, 0.15)[k])
    m.beam("Head__ridge", start=(0, -4.2, 18.8), end=(0, -5.1, 14.6), role="gold", width=0.95, depth=0.9, chamfer=0.2, taper=0.5)
    # L'œil de verre du front, avec sa petite silhouette
    m.prism("Head__lensRing", radius=1.4, height=0.7, at=(0, -3.9, 19.0), role="gold", sides=8, turn=22.5, **front)
    m.prism("HeadGlowA__lens", radius=0.98, height=0.3, at=(0, -4.25, 19.0), role="glow", sides=8, turn=22.5, **front)
    m.box("Head__shadow", size=(0.75, 0.2, 0.8), at=(0, -4.42, 18.75), role="dark", chamfer=0.1)
    # Couronne : cinq aiguilles en éventail
    for k, (x, tall) in enumerate(((-2.9, 2.7), (-1.55, 3.6), (0, 5.4), (1.55, 3.6), (2.9, 2.7))):
        spear(m, "Head", f"crown{k}", (x * 0.8, -1.7, 19.6), (x * 1.35, -1.5, 19.9 + tall), wide=1.25 if k != 2 else 1.55)
    # Mâchoire : la grille de lumière, dans une pièce à part pour qu'il rugisse
    m.box("Jaw__grill", size=(2.9, 0.9, 2.1), at=(0, -3.2, 13.7), role="dark", chamfer=0.3)
    m.box("Jaw__chin", size=(2.1, 1.3, 0.9), at=(0, -3.4, 12.6), role="steelDark", chamfer=0.25)
    for k in range(5):
        x = (k - 2) * 0.55
        m.box(f"JawGlowA__tooth{k}", size=(0.3, 0.26, 1.5 - abs(k - 2) * 0.22), at=(x, -3.75, 13.75), role="glow", chamfer=0.07)

    # Le cadran brisé : dix arcs sur douze (un manque, un autre s'est décroché), filet et chiffres de lumière, des aiguilles
    hx, hy, hz = TITAN_HALO
    m.beam("Body__arm", start=(0, 3.0, 11.2), end=(0, hy - 0.1, hz - 1.0), role="goldDark", width=1.1, depth=1.3, chamfer=0.2)
    cog(m, "Halo", "hub", (0, hy, hz), 1.5, 0.9, 8, "goldDark")
    ring = 8.4
    for k in range(12):
        if k == 2:
            continue
        push = 0.5 if k == 1 else 0
        t, u = math.radians(k * 30 + 2), math.radians(k * 30 + 28)
        mid = math.radians(k * 30 + 15)
        shift = (math.sin(mid) * push, math.cos(mid) * push)
        a, b = ((math.sin(q) * ring + shift[0], hy, hz + math.cos(q) * ring + shift[1]) for q in (t, u))
        m.beam(f"Halo__arc{k}", start=a, end=b, role="gold" if k % 2 else "goldDark", width=0.95, depth=1.2, chamfer=0.18)
        if k != 1:
            a, b = ((math.sin(q) * (ring - 0.8), hy - 0.05, hz + math.cos(q) * (ring - 0.8)) for q in (t, u))
            m.beam(f"HaloGlowA__line{k}", start=a, end=b, role="glow", width=0.4, depth=0.4, chamfer=0.08)
    for k in range(12):
        t = math.radians(k * 30)
        at = lambda r: (math.sin(t) * r, hy, hz + math.cos(t) * r)  # noqa: E731, B023
        if k != 2:
            m.box(f"Halo__knot{k}", size=(1.4, 1.35, 1.35), at=at(ring), role="goldLight" if k % 3 == 0 else "copper", chamfer=0.25, rot=(0, k * 30, 0))
        if k in (0, 3, 6, 9):
            m.box(f"Halo__spoke{k}", size=(0.75, 0.6, 7.2), at=at(4.6), role="copper", chamfer=0.14, rot=(0, k * 30, 0))
        if k in (11, 0, 1, 10, 3, 9):
            spear(m, "Halo", f"spike{k}", at(ring + 0.2), at(ring + (3.4 if k == 0 else 2.5)), wide=1.5 if k == 0 else 1.25)

    # Épaulières à lèvres d'or, un emblème, trois lances ; elles tiennent le bras
    for side, s in (("L", 1), ("R", -1)):
        arm = f"Arm{side}__"
        m.box(arm + "pad", size=(4.4, 5.4, 3.0), at=(s * 7.1, 0.3, 11.9), role="steel", chamfer=0.8)
        m.box(arm + "cap", size=(3.7, 4.6, 0.9), at=(s * 7.0, 0.3, 13.5), role="steelLight", chamfer=0.35)
        m.box(arm + "lip", size=(4.8, 5.8, 0.7), at=(s * 7.2, 0.3, 10.5), role="gold", chamfer=0.22)
        m.prism(arm + "badge", radius=1.25, height=0.6, at=(s * 7.3, -2.5, 12.0), role="gold", sides=8, turn=22.5, **front)
        m.prism(f"Arm{side}GlowA__badge", radius=0.82, height=0.26, at=(s * 7.3, -2.82, 12.0), role="glow", sides=8, turn=22.5, **front)
        m.box(arm + "needle", size=(0.34, 0.2, 1.1), at=(s * 7.3, -2.98, 12.0), role="goldDark", chamfer=0.06)
        for k, (x, y, dx, tall) in enumerate(((6.1, -0.6, 0.5, 2.8), (7.5, 0.4, 1.4, 3.6), (8.7, 1.2, 2.7, 2.9))):
            spear(m, f"Arm{side}", f"spike{k}", (s * x, y, 13.7), (s * (x + dx), y + 0.3, 13.8 + tall), wide=1.3)
    # Bras gauche plié devant lui : coude en rouage, avant-bras clair, grande main à griffes
    m.beam("ArmL__upper", start=(7.6, 0.2, 10.4), end=(9.1, 0.4, 7.9), role="dark", width=1.9, depth=1.9, chamfer=0.35)
    cog(m, "ForeL", "elbow", (9.3, 0.3, 7.6), 1.3, 2.1, 6, "goldDark")
    m.beam("ForeL__arm", start=(9.4, -0.3, 7.5), end=(9.8, -4.1, 6.4), role="steel", width=2.7, depth=2.6, chamfer=0.5)
    m.beam("ForeL__fin", start=(9.6, -0.9, 8.6), end=(9.9, -3.7, 7.7), role="steelLight", width=1.7, depth=0.9, chamfer=0.25)
    m.beam("ForeL__cuff", start=(9.8, -3.6, 6.5), end=(9.87, -4.4, 6.27), role="gold", width=3.1, depth=3.0, chamfer=0.3)
    m.box("ForeL__palm", size=(3.3, 2.0, 2.3), at=(9.9, -5.3, 6.0), role="steelDark", chamfer=0.45)
    m.box("ForeLGlowA__palm", size=(1.1, 1.0, 0.3), at=(9.9, -5.3, 7.2), role="glow", chamfer=0.12)
    for k, d in enumerate((-1.2, -0.05, 1.1)):
        m.beam(f"ForeL__knuckle{k}", start=(9.9 + d, -6.0, 6.3), end=(9.9 + d * 1.25, -7.2, 5.7), role="goldDark", width=0.95, depth=1.0, chamfer=0.2)
        m.beam(f"ForeL__claw{k}", start=(9.9 + d * 1.25, -7.0, 5.9), end=(9.9 + d * 1.5, -8.0, 2.9), role="goldLight" if k == 1 else "gold", width=0.95, depth=1.0, chamfer=0.18, taper=0.12)
    m.beam("ForeL__thumb", start=(8.5, -5.2, 5.9), end=(7.2, -6.9, 4.2), role="gold", width=0.95, depth=1.0, chamfer=0.18, taper=0.15)
    # Bras droit levé, poing doré
    gx, gy, gz = TITAN_GRIP
    m.beam("ArmR__upper", start=(-7.8, 0.2, 10.6), end=(-10.2, -0.2, 9.3), role="dark", width=1.9, depth=1.9, chamfer=0.35)
    cog(m, "ForeR", "elbow", (-10.5, -0.3, 9.1), 1.3, 2.1, 6, "goldDark")
    m.beam("ForeR__arm", start=(-10.5, -0.5, 9.3), end=(-10.8, -2.1, 12.2), role="steel", width=2.7, depth=2.6, chamfer=0.5)
    m.beam("ForeR__fin", start=(-12.0, -0.6, 9.8), end=(-12.2, -1.9, 12.2), role="steelLight", width=1.6, depth=0.7, chamfer=0.2)
    m.beam("ForeR__cuff", start=(-10.77, -1.95, 11.8), end=(-10.86, -2.3, 12.6), role="gold", width=3.1, depth=3.0, chamfer=0.3)
    m.box("ForeR__fist", size=(2.7, 2.6, 2.1), at=(gx, gy, gz), role="steelDark", chamfer=0.45)
    for k in range(3):
        m.box(f"ForeR__finger{k}", size=(0.78, 0.7, 1.5), at=(gx + (k - 1) * 0.86, gy - 1.35, gz), role="gold", chamfer=0.18)

    # L'épée, grande aiguille des minutes : pommeau, garde en cadran avec deux croissants, lame à gouttière allumée
    up = Vector((-0.2, -0.04, 1)).normalized()  # noqa: F821
    side_way = Vector((1, 0, 0.2)).normalized()  # noqa: F821
    on = lambda u, v=0.0, y=0.0: tuple(Vector(TITAN_GRIP) + up * u + side_way * v + Vector((0, y, 0)))  # noqa: E731, F821
    m.beam("Sword__grip", start=on(-1.9), end=on(1.8), role="copper", width=0.85, depth=0.85, chamfer=0.15)
    m.prism("Sword__pommel", radius=0.8, height=0.9, at=on(-2.1), role="goldLight", sides=8, turn=22.5, **front)
    m.prism("Sword__guard", radius=1.65, height=1.2, at=on(2.7), role="gold", sides=8, turn=22.5, **front)
    m.prism("Sword__guardDark", radius=1.15, height=1.4, at=on(2.7), role="dark", sides=8, turn=22.5, **front)
    m.prism("SwordGlowA__guard", radius=0.7, height=1.6, at=on(2.7), role="glow", sides=8, turn=22.5, **front)
    for n, s in enumerate((1, -1)):
        m.beam(f"Sword__crescent{n}", start=on(2.5, s * 1.3), end=on(2.7, s * 3.0), role="gold", width=0.9, depth=1.1, chamfer=0.2)
        m.beam(f"Sword__crescentTip{n}", start=on(2.55, s * 2.8), end=on(4.6, s * 3.7), role="goldLight", width=0.8, depth=1.0, chamfer=0.18, taper=0.15)
    m.beam("Sword__blade", start=on(3.8), end=on(9.6), role="steelLight", width=0.7, depth=2.5, chamfer=0.2)
    m.beam("Sword__point", start=on(9.4), end=on(12.6), role="steelLight", width=0.7, depth=2.5, chamfer=0.2, taper=0.1)
    m.beam("Sword__core", start=on(3.9), end=on(9.3), role="steelDark", width=0.86, depth=1.35, chamfer=0.12)
    m.beam("SwordGlowA__core", start=on(4.2), end=on(10.4), role="glow", width=1.02, depth=0.5, chamfer=0.1, taper=0.7)

    # Quatre aiguilles géantes, cachées dans le torse au repos
    for n in range(1, 5):
        m.beam(f"Spire{n}__stem", start=(0, 0.6, 6.0), end=(0, 0.6, 8.0), role="goldDark", width=0.9, depth=0.9, chamfer=0.16)
        m.beam(f"Spire{n}__low", start=(0, 0.6, 9.0), end=(0, 0.6, 7.4), role="gold", width=2.0, depth=2.0, chamfer=0.25, taper=0.45)
        m.beam(f"Spire{n}__tip", start=(0, 0.6, 8.9), end=(0, 0.6, 12.4), role="goldLight", width=2.0, depth=2.0, chamfer=0.2, taper=0.1)
        m.box(f"Spire{n}GlowA__gem", size=(0.7, 2.3, 0.7), at=(0, 0.6, 8.9), role="glow", chamfer=0.14, rot=(0, 45, 0))
    return m


BUILDERS = {"ClockOwl": clock_owl, "MiniTitan": mini_titan}

PIVOTS = {
    "ClockOwl": {
        "Body": (0, 0.1, 4.0), "Head": (0, 0.0, 12.6), "Jaw": (0, -3.6, 13.5), "Halo": OWL_HALO, "HandH": OWL_DIAL, "HandM": OWL_DIAL, "Pendulum": (0, -2.9, 4.3),
        "WingL": (3.6, 1.7, 11.2), "WingR": (-3.6, 1.7, 11.2), "WingTipL": (8.0, 2.4, 14.4), "WingTipR": (-8.0, 2.4, 14.4), "Tail": (0, 2.8, 5.4),
        "Bolt1": (0, 0.1, 8.0), "Bolt2": (0, 0.1, 8.0), "Bolt3": (0, 0.1, 8.0), "Bolt4": (0, 0.1, 8.0), "LegFL": (2.6, 0.1, 4.0), "LegFR": (-2.6, 0.1, 4.0),
    },
    "MiniTitan": {
        "Body": (0, 0.3, 5.6), "Head": (0, 0.4, 13.2), "Jaw": (0, -1.6, 14.2), "Halo": TITAN_HALO, "HandH": TITAN_DIAL, "HandM": TITAN_DIAL,
        "ArmL": (5.6, 0.3, 12.0), "ArmR": (-5.6, 0.3, 12.0), "ForeL": (9.3, 0.3, 7.6), "ForeR": (-10.5, -0.3, 9.1), "Sword": TITAN_GRIP,
        "Spire1": (0, 0.6, 9.0), "Spire2": (0, 0.6, 9.0), "Spire3": (0, 0.6, 9.0), "Spire4": (0, 0.6, 9.0), "LegFL": (2.75, 0.3, 5.4), "LegFR": (-2.75, 0.3, 5.4),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "ClockOwl": {"Jaw": "Head", "WingTipL": "WingL", "WingTipR": "WingR"},
    "MiniTitan": {"Jaw": "Head", "ForeL": "ArmL", "ForeR": "ArmR", "Sword": "ForeR"},
}

# Porc-épic fusées : pelage prune-magenta, ventre crème ; ses fusées portent les couleurs de la fête
PORCUPINE = dict(
    plum=fur("#BC3FA6"), plumDark=fur("#7A2478"), plumLight=fur("#E67BD0"), cream=fur("#FFE9CF"), quill=flat("#3A1440"), quillTip=flat("#FFF3DC"),
    paper=flat("#FFF8EA"), teal=flat("#19BFB0"), sun=flat("#FFC93C"), orange=flat("#FF8A34"), sky=flat("#4F8BFF"), strap=flat("#2B1B4E"), brass=flat("#E39A36"), claw=flat("#FFF3DC"),
    rope=flat("#D9B27C"), ropeDark=flat("#A87B48"), glow=flat("#FFB52E"),
)


def digits(m, piece, text, at, px, role, depth=0.3, flank=0):
    # Chiffres en petits pavés, centrés sur `at`, face à -Y ; `flank` : 1 sur son flanc gauche (+X), -1 sur le droit
    font = {"2": ("111", "001", "111", "100", "111"), "0": ("111", "101", "101", "101", "111"), "7": ("111", "001", "001", "010", "010")}
    wide = len(text) * 4 - 1
    for n, c in enumerate(text):
        for r, row in enumerate(font[c]):
            for k, bit in enumerate(row):
                if bit == "1":
                    # On lit de gauche à droite en regardant l'animal en face : +X est à droite de l'image
                    d, z = (n * 4 + k - (wide - 1) / 2) * px, at[2] + (2 - r) * px
                    where = (at[0], at[1] + d * flank, z) if flank else (at[0] + d, at[1], z)
                    m.box(f"{piece}__num{flank}{n}{r}{k}", size=(depth, px * 1.02, px * 1.02) if flank else (px * 1.02, depth, px * 1.02), at=where, role=role)


def rocket(m, piece, name, base, way, long, r, role):
    # Une fusée : tuyère, tube de papier à deux bandes, ogive, deux ailerons
    a, d = Vector(base), Vector(way).normalized()  # noqa: F821
    at = lambda u: tuple(a + d * (u * long))  # noqa: E731
    seg = lambda n, u, v, role, w, **k: m.beam(f"{piece}__{name}{n}", start=at(u), end=at(v), role=role, width=w, depth=w, **k)  # noqa: E731
    seg("Nozzle", -0.1, 0.1, "quill", r * 1.5, chamfer=0.15)
    seg("Tube", 0.08, 0.72, "paper", r * 2, chamfer=0.28)
    seg("BandA", 0.1, 0.24, role, r * 2.22, chamfer=0.28)
    seg("BandB", 0.44, 0.56, role, r * 2.14, chamfer=0.28)
    seg("Lip", 0.68, 0.76, "brass", r * 2.5, chamfer=0.25)
    seg("Tip", 0.75, 1.02, role, r * 2.4, chamfer=0.25, taper=0.08)


def rocket_porcupine():
    # Porc-épic fusées (Exclusif) : une bête trapue et mauvaise, dont les piquants sont des fusées de feu d'artifice,
    # tenues par un harnais marqué « 27 ». Sa queue est une mèche, déjà allumée. Entre les fusées, de vrais piquants
    # noirs à pointe claire. Les cinq fusées du milieu sont des pièces à part : elles décollent
    m = new("RocketPorcupine", **PORCUPINE)  # noqa: F821
    m.box("Body__main", size=(9.8, 11.0, 7.4), at=(0, 0.8, 6.4), role="plum", chamfer=1.5)
    m.box("Body__rump", size=(8.4, 4.4, 6.0), at=(0, 6.2, 5.9), role="plum", chamfer=1.4)
    m.box("Body__saddle", size=(8.2, 11.6, 1.6), at=(0, 2.0, 10.0), role="plumDark", chamfer=0.6)
    m.box("Body__belly", size=(7.4, 9.6, 1.2), at=(0, 0.8, 2.7), role="cream", chamfer=0.4)
    m.box("Body__bib", size=(6.6, 1.4, 4.6), at=(0, -4.7, 4.9), role="cream", chamfer=0.6)
    for k, x in enumerate((-2.1, 0, 2.1)):
        m.beam(f"Body__tuft{k}", start=(x, -5.3, 4.4), end=(x * 1.05, -5.8, 2.0), role="cream", width=1.7, depth=1.1, chamfer=0.25, taper=0.3)
    # Harnais : deux sangles et une plaque de laiton
    for k, y in enumerate((-2.9, 4.4)):
        m.box(f"Body__strap{k}", size=(10.15, 1.3, 7.6), at=(0, y, 6.45), role="strap", chamfer=1.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__rail{side}", size=(0.7, 8.4, 1.1), at=(s * 4.95, 0.7, 8.4), role="strap", chamfer=0.2)
        for k, y in enumerate((-2.9, 4.4)):
            m.box(f"Body__ring{side}{k}", size=(0.8, 2.0, 2.0), at=(s * 5.05, y, 8.4), role="brass", chamfer=0.3, rot=(45, 0, 0))

    # Fusées en éventail, trois rangs ; les cinq du milieu décollent
    colours = ("teal", "sun", "orange", "sky")
    n = 0
    for row, (y, count, long, spread, lean) in enumerate(((-2.2, 4, 7.6, 50, 0.12), (1.4, 5, 9.6, 62, 0.42), (5.0, 4, 8.8, 54, 0.85))):
        for k in range(count):
            t = math.radians((k / (count - 1) * 2 - 1) * spread)
            base = (math.sin(t) * 4.1, y, 7.2 + math.cos(t) * 3.0)
            piece = f"Rocket{k + 1}" if row == 1 else "Body"
            rocket(m, piece, f"r{row}{k}", base, (math.sin(t), lean, math.cos(t)), long, 1.02, colours[(n + row) % 4])
            n += 1
    # Vrais piquants, entre les fusées, puis sur la croupe et les flancs
    for row, (y, count, long, spread, lean) in enumerate(((-4.2, 5, 4.2, 58, 0.0), (-0.4, 6, 5.4, 78, 0.28), (3.2, 6, 5.8, 80, 0.6), (6.6, 6, 6.0, 78, 1.2), (7.6, 5, 4.8, 62, 2.6))):
        for k in range(count):
            t = math.radians((k / (count - 1) * 2 - 1) * spread)
            a, d = Vector((math.sin(t) * 4.0, y, 6.8 + math.cos(t) * 3.0)), Vector((math.sin(t), lean, math.cos(t))).normalized()  # noqa: F821
            m.beam(f"Body__quill{row}{k}", start=tuple(a), end=tuple(a + d * long * 0.74), role="quill", width=0.95, depth=0.95, chamfer=0.15, taper=0.75)
            m.beam(f"Body__quillTip{row}{k}", start=tuple(a + d * long * 0.7), end=tuple(a + d * long), role="quillTip", width=0.72, depth=0.72, chamfer=0.1, taper=0.12)

    # Tête : large, front bas, museau carré, deux incisives ; une houppe de piquants couchée en arrière
    m.box("Head__skull", size=(7.6, 5.6, 6.0), at=(0, -7.6, 6.9), role="plum", chamfer=1.1)
    m.box("Head__mask", size=(6.4, 0.8, 3.6), at=(0, -10.3, 6.0), role="cream", chamfer=0.5)
    m.box("Head__snout", size=(4.4, 2.8, 2.8), at=(0, -11.4, 5.4), role="cream", chamfer=0.6)
    m.box("Head__nose", size=(2.0, 1.0, 1.3), at=(0, -12.8, 6.3), role="ink", chamfer=0.3)
    m.box("Head__noseShine", size=(0.6, 0.2, 0.35), at=(-0.35, -13.32, 6.6), role="white")
    m.box("Head__grin", size=(3.3, 0.4, 0.45), at=(0, -12.75, 4.65), role="ink", chamfer=0.08)
    m.box("Jaw__chin", size=(3.4, 2.4, 1.1), at=(0, -11.2, 3.6), role="cream", chamfer=0.35)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__tooth{side}", size=(0.95, 0.6, 1.7), at=(s * 0.55, -12.9, 3.9), role="white", chamfer=0.12)
        m.box(f"Head__eye{side}", size=(1.6, 0.4, 1.6), at=(s * 2.45, -10.75, 7.5), role="ink", chamfer=0.15)
        m.box(f"HeadGlowA__iris{side}", size=(1.0, 0.24, 1.1), at=(s * 2.3, -10.95, 7.35), role="glow", chamfer=0.12)
        m.box(f"Head__pupil{side}", size=(0.4, 0.2, 0.9), at=(s * 2.2, -11.08, 7.35), role="ink")
        m.box(f"Head__shine{side}", size=(0.36, 0.14, 0.36), at=(s * 2.2 - 0.3, -11.16, 7.75), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.4, -11.0, 8.0), end=(s * 4.2, -10.3, 9.9), role="plumDark", width=1.3, depth=1.4, chamfer=0.3)
        m.box(f"Head__cheek{side}", size=(1.4, 3.4, 2.4), at=(s * 3.9, -8.6, 5.2), role="plumLight", chamfer=0.4)
        for k in range(2):
            m.beam(f"Head__whisk{side}{k}", start=(s * 4.0, -8.8 + k * 1.6, 5.5 - k * 0.2), end=(s * 6.0, -8.2 + k * 1.8, 5.0 - k * 0.6), role="plumLight", width=1.1, depth=1.2, chamfer=0.2, taper=0.25)
        m.box(f"Ear{side}__main", size=(1.9, 1.3, 2.0), at=(s * 3.6, -6.6, 10.1), role="plumDark", chamfer=0.4, rot=(0, s * 20, 0))
        m.box(f"Ear{side}__in", size=(1.0, 0.3, 1.1), at=(s * 3.62, -7.35, 10.1), role="plumLight", chamfer=0.2, rot=(0, s * 20, 0))
    for k, (x, h) in enumerate(((-1.7, 2.6), (0, 3.8), (1.7, 2.6))):
        m.beam(f"Head__quill{k}", start=(x, -9.0, 9.4), end=(x * 1.5, -7.0, 9.6 + h * 0.75), role="quill", width=1.1, depth=1.1, chamfer=0.18, taper=0.8)
        m.beam(f"Head__quillTip{k}", start=(x * 1.45, -7.1, 9.5 + h * 0.7), end=(x * 1.7, -6.2, 9.8 + h * 1.15), role="quillTip", width=0.85, depth=0.85, chamfer=0.12, taper=0.12)

    for name, x, y in (("LegFL", 3.7, -3.0), ("LegFR", -3.7, -3.0), ("LegBL", 3.5, 5.2), ("LegBR", -3.5, 5.2)):
        m.box(f"{name}__leg", size=(3.2, 3.6, 3.6), at=(x, y, 2.9), role="plumDark", chamfer=0.6)
        m.box(f"{name}__paw", size=(3.5, 4.2, 1.6), at=(x, y - 0.5, 0.85), role="cream", chamfer=0.45)
        for k, dx in enumerate((-1.1, 0, 1.1)):
            m.beam(f"{name}__claw{k}", start=(x + dx, y - 2.3, 0.95), end=(x + dx * 1.15, y - 3.9, 0.3), role="claw", width=0.8, depth=0.85, chamfer=0.14, taper=0.25)

    # La mèche : une corde qui remonte derrière lui, et son étincelle
    pts = [(0, 7.6, 4.6), (0, 10.0, 4.4), (0.4, 11.9, 5.6), (0.2, 12.8, 7.8), (-0.6, 12.6, 9.8)]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        m.beam(f"Tail__rope{k}", start=a, end=b, role="rope" if k % 2 else "ropeDark", width=1.3 - k * 0.1, depth=1.3 - k * 0.1, chamfer=0.25)
    tip = (-0.8, 12.55, 10.6)
    m.box("Tail__ember", size=(0.9, 0.9, 0.9), at=tip, role="orange", chamfer=0.2)
    for k in range(4):
        m.box(f"TailGlowA__ray{k}", size=(0.55, 0.55, 4.0 if k % 2 == 0 else 2.7), at=tip, role="glow", chamfer=0.1, rot=(0, k * 45, 0))
    m.box("TailGlowA__side", size=(0.55, 3.0, 0.55), at=tip, role="glow", chamfer=0.1)
    # Le numéro, sur une plaque de laiton à chaque flanc
    for s in (1, -1):
        m.box(f"Body__badge{s}", size=(0.8, 4.8, 3.2), at=(s * 5.15, 0.75, 6.3), role="brass", chamfer=0.35)
        digits(m, "Body", "27", (s * 5.6, 0.75, 6.3), 0.46, "strap", 0.24, flank=s)
    return m


# Panda disco : blanc et prune (pas de noir : il resterait noir sous les mutations), casque turquoise
PANDA = dict(
    white2=fur("#FFF6F0"), shade=fur("#E4D6EE"), dark=fur("#4A2A7A"), darkLight=fur("#6E45A8"), pad=flat("#FF9BC8"), mouth=flat("#7A1E50"), nose=flat("#1B1030"),
    cup=flat("#12B5C9"), cupDark=flat("#0B6E86"), brass=flat("#F0A23C"), brassDark=flat("#A9621F"), core=flat("#5B6590"),
    silver=flat("#D5DDF2"), silverLight=flat("#F6F8FF"), silverDark=flat("#94A0C8"), pink=flat("#FF7CC4"), aqua=flat("#5FE0E8"), lemon=flat("#FFE066"), glow=flat("#FF4FC3"),
)
PANDA_BALL = (0, -0.6, 27.6)
BALL_R = 5.2


def disco_panda():
    # Panda disco (Exclusif) : c'est lui qui porte la boule de minuit. Un colosse campé sur ses pattes, les deux bras levés,
    # la boule à facettes au-dessus de la tête ; casque de DJ, sourire carnassier, regard rose sous ses taches, médaille
    # « 27 » au cou. La boule est une pièce à part : elle tourne, il la lance et la rattrape
    m = new("DiscoPanda", **PANDA)  # noqa: F821
    front = dict(rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        m.box(leg + "thigh", size=(4.6, 5.2, 4.2), at=(s * 3.1, 0.0, 3.6), role="dark", chamfer=0.9)
        m.box(leg + "foot", size=(4.8, 6.6, 2.0), at=(s * 3.2, -0.8, 1.0), role="dark", chamfer=0.6)
        for k, dx in enumerate((-1.4, 0, 1.4)):
            m.beam(leg + f"claw{k}", start=(s * 3.2 + dx, -3.8, 1.0), end=(s * 3.2 + dx * 1.1, -5.4, 0.35), role="shade", width=0.95, depth=0.95, chamfer=0.16, taper=0.3)
    m.box("Body__main", size=(11.4, 9.0, 8.4), at=(0, 0.2, 8.6), role="white2", chamfer=1.7)
    m.box("Body__belly", size=(8.0, 1.2, 5.8), at=(0, -4.5, 7.7), role="shade", chamfer=0.6)
    m.box("Body__band", size=(11.0, 8.8, 3.0), at=(0, 0.2, 12.4), role="dark", chamfer=1.0)
    m.box("Tail__puff", size=(2.8, 2.4, 2.6), at=(0, 5.3, 6.6), role="dark", chamfer=0.7)
    # Médaille au bout d'un collier de laiton
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Body__chain{side}", start=(s * 3.9, -4.3, 13.2), end=(s * 1.0, -5.0, 10.9), role="brass", width=0.6, depth=0.8, chamfer=0.12)
    m.prism("Body__medalRim", radius=2.5, height=0.8, at=(0, -5.1, 9.2), role="brassDark", sides=8, turn=22.5, **front)
    m.prism("Body__medal", radius=2.1, height=0.8, at=(0, -5.3, 9.2), role="brass", sides=8, turn=22.5, **front)
    digits(m, "Body", "27", (0, -5.8, 9.2), 0.4, "nose", 0.24)

    # Tête
    m.box("Head__skull", size=(10.6, 8.2, 7.6), at=(0, -0.4, 17.0), role="white2", chamfer=1.6)
    m.box("Head__muzzle", size=(5.4, 1.8, 3.4), at=(0, -4.9, 15.2), role="white2", chamfer=0.6)
    m.box("Head__nose", size=(2.2, 0.8, 1.2), at=(0, -5.9, 16.5), role="nose", chamfer=0.3)
    m.box("Head__noseShine", size=(0.6, 0.2, 0.32), at=(-0.4, -6.33, 16.8), role="white")
    m.box("Head__mouth", size=(4.0, 0.5, 1.7), at=(0, -5.75, 14.7), role="mouth", chamfer=0.3)
    for k in range(4):
        m.box(f"Head__tooth{k}", size=(0.86, 0.34, 0.6), at=((k - 1.5) * 0.92, -5.98, 15.25), role="white", chamfer=0.06)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__fang{side}", start=(s * 1.5, -6.0, 15.4), end=(s * 1.45, -6.05, 14.1), role="white", width=0.6, depth=0.5, chamfer=0.08, taper=0.3)
        m.box(f"Head__patch{side}", size=(3.4, 0.7, 3.9), at=(s * 2.85, -4.45, 17.7), role="dark", chamfer=0.7, rot=(0, s * -24, 0))
        m.box(f"HeadGlowA__eye{side}", size=(1.7, 0.4, 1.35), at=(s * 2.6, -4.95, 17.8), role="glow", chamfer=0.16, rot=(0, s * -14, 0))
        m.box(f"Head__pupil{side}", size=(0.62, 0.3, 1.2), at=(s * 2.4, -5.12, 17.8), role="nose", chamfer=0.08)
        m.box(f"Head__shine{side}", size=(0.4, 0.2, 0.4), at=(s * 2.4 - 0.32, -5.26, 18.15), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.7, -5.0, 18.3), end=(s * 4.4, -4.5, 20.0), role="dark", width=1.0, depth=1.0, chamfer=0.25)
        m.box(f"Head__cheek{side}", size=(1.7, 0.4, 0.9), at=(s * 4.1, -4.45, 14.9), role="pad", chamfer=0.2)
        m.box(f"Ear{side}__main", size=(3.4, 1.8, 3.0), at=(s * 4.2, 1.7, 21.4), role="dark", chamfer=0.8)
        m.box(f"Ear{side}__in", size=(1.8, 0.4, 1.5), at=(s * 4.2, 0.75, 21.4), role="darkLight", chamfer=0.35)
        # Casque : oreillette crantée, anneau de lumière
        ear = dict(sides=8, turn=22.5, rot=(0, 90, 0))
        m.prism(f"Head__cup{side}", radius=2.5, height=1.7, at=(s * 5.7, -0.8, 16.8), role="cupDark", **ear)
        m.prism(f"Head__cupOut{side}", radius=2.0, height=0.8, at=(s * 6.8, -0.8, 16.8), role="cup", **ear)
        m.prism(f"HeadGlowA__cup{side}", radius=1.15, height=0.4, at=(s * 7.3, -0.8, 16.8), role="glow", **ear)
        m.beam(f"Head__arm{side}", start=(s * 5.8, -0.8, 18.6), end=(s * 4.6, -0.8, 21.4), role="cup", width=1.6, depth=0.9, chamfer=0.2)
    m.box("Head__headband", size=(9.8, 1.8, 0.9), at=(0, -0.8, 21.5), role="cup", chamfer=0.25)
    m.box("Head__headpad", size=(6.0, 2.1, 0.7), at=(0, -0.8, 21.1), role="cupDark", chamfer=0.2)

    # Bras levés, paumes sous la boule
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Arm{side}__shoulder", size=(3.8, 4.6, 3.8), at=(s * 6.3, 0.0, 12.4), role="dark", chamfer=0.9)
        m.beam(f"Arm{side}__upper", start=(s * 6.6, 0.0, 12.6), end=(s * 9.6, -0.4, 17.4), role="dark", width=3.6, depth=3.4, chamfer=0.7)
        m.beam(f"Fore{side}__arm", start=(s * 9.7, -0.4, 16.8), end=(s * 6.6, -0.8, 22.6), role="dark", width=3.4, depth=3.2, chamfer=0.6)
        m.beam(f"Fore{side}__cuff", start=(s * 9.0, -0.5, 18.2), end=(s * 8.4, -0.6, 19.3), role="cup", width=3.8, depth=3.6, chamfer=0.4)
        m.box(f"Fore{side}__palm", size=(3.4, 3.8, 1.9), at=(s * 5.8, -0.8, 23.4), role="dark", chamfer=0.6, rot=(0, s * -42, 0))
        for k, dy in enumerate((-1.3, 0, 1.3)):
            m.beam(f"Fore{side}__claw{k}", start=(s * 6.5, -0.8 + dy, 24.0), end=(s * 6.5, -0.8 + dy * 1.1, 26.0), role="shade", width=0.85, depth=0.9, chamfer=0.15, taper=0.35)

    # La boule de minuit : un cœur sombre, des facettes rangées en cercles, quelques-unes allumées
    x0, y0, z0 = PANDA_BALL
    for k, (z, r) in enumerate(((-3.9, 3.7), (-1.9, 5.0), (0, 5.35), (1.9, 5.0), (3.9, 3.7))):
        m.prism(f"Ball__core{k}", radius=r, height=2.0 if k != 2 else 1.9, at=(x0, y0, z0 + z), role="core", sides=8, turn=22.5)
    tints = ("silver", "silverLight", "aqua", "silver", "silverDark", "pink", "silverLight", "silver", "lemon", "silverDark")
    for r, lat in enumerate((-66, -44, -22, 0, 22, 44, 66)):
        c, up = math.cos(math.radians(lat)), math.sin(math.radians(lat))
        count = max(6, round(16 * c))
        for k in range(count):
            deg = k * 360 / count + (r % 2) * 180 / count - 90
            t = math.radians(deg)
            at = (x0 + math.cos(t) * c * BALL_R, y0 + math.sin(t) * c * BALL_R, z0 + up * BALL_R)
            size = (2 * math.pi * BALL_R * c / count * 0.93, 0.8, BALL_R * math.radians(22) * 0.93)
            lit = (k * 5 + r * 3) % 11 == 0
            m.box(f"BallGlowA__tile{r}{k}" if lit else f"Ball__tile{r}{k}", size=size, at=at, role="glow" if lit else tints[(k * 3 + r * 7) % 10], chamfer=0.16, rot=(-lat, 0, deg + 90))
    m.prism("Ball__cap", radius=1.7, height=1.0, at=(x0, y0, z0 + BALL_R + 0.2), role="brass", sides=8, turn=22.5)
    m.prism("Ball__knob", radius=0.8, height=1.0, at=(x0, y0, z0 + BALL_R + 1.0), role="brassDark", sides=8, turn=22.5)
    return m


# Coq de l'aube : du violet de la nuit (pattes, ailes) au crème du jour (tête), en passant par le corail
ROOSTER = dict(
    night=fur("#5A3AA6"), nightDark=fur("#3B2378"), rose=fur("#E0559B"), coral=fur("#FF7D5C"), coralDark=fur("#D9543F"), apricot=fur("#FFAE63"), apricotLight=fur("#FFD08C"), day=fur("#FFF3DB"),
    comb=flat("#FF5B2E"), combTip=flat("#FFC04A"), beak=flat("#F5A02B"), beakDark=flat("#A85A17"), leg=flat("#F0932A"), talon=flat("#2A1650"), eye=flat("#2A1650"), glow=flat("#FFC23D"),
)
ROOSTER_SUN = (0, 6.4, 17.4)


def dawn_rooster():
    # Coq de l'aube (Exclusif) : le premier matin de 2027, la réponse au Hibou-horloge. Poitrail bombé, camail en pointes,
    # crête en flammes, ergots de combat. Le soleil se lève dans son dos, et sa queue retombe en neuf grandes faucilles
    # qui passent du corail au violet de la nuit
    m = new("DawnRooster", **ROOSTER)  # noqa: F821
    front = dict(rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        leg = f"LegF{side}__"
        x = s * 2.7
        m.box(leg + "thigh", size=(3.7, 4.4, 4.0), at=(x, 0.4, 6.2), role="night", chamfer=0.9)
        for k, dx in enumerate((-1.0, 1.0)):
            m.beam(leg + f"tuft{k}", start=(x + dx, -1.2, 5.4), end=(x + dx * 1.1, -1.4, 3.2), role="nightDark", width=1.5, depth=1.2, chamfer=0.25, taper=0.35)
        m.box(leg + "shank", size=(1.6, 1.8, 3.8), at=(x, 0.4, 2.6), role="leg", chamfer=0.35)
        m.box(leg + "ankle", size=(2.2, 2.4, 1.3), at=(x, 0.2, 0.95), role="beakDark", chamfer=0.35)
        for k, dx in enumerate((-1.0, 0, 1.0)):
            m.beam(leg + f"toe{k}", start=(x + dx * 0.6, -0.6, 0.85), end=(x + dx * 1.5, -3.4, 0.65), role="leg", width=1.0, depth=1.05, chamfer=0.22)
            m.beam(leg + f"claw{k}", start=(x + dx * 1.46, -3.2, 0.8), end=(x + dx * 1.7, -4.8, 0.15), role="talon", width=0.75, depth=0.8, chamfer=0.14, taper=0.2)
        m.beam(leg + "spur", start=(x, 1.0, 2.7), end=(x, 3.9, 3.9), role="talon", width=0.95, depth=1.1, chamfer=0.18, taper=0.12)

    # Corps bombé, du corail au rose
    m.box("Body__main", size=(8.8, 9.4, 6.4), at=(0, 0.4, 10.4), role="coral", chamfer=1.5)
    m.box("Body__breast", size=(7.4, 3.0, 5.6), at=(0, -4.4, 11.2), role="coral", chamfer=1.1)
    m.box("Body__keel", size=(6.4, 6.6, 1.6), at=(0, -0.6, 7.2), role="coralDark", chamfer=0.5)
    m.box("Body__rump", size=(6.8, 4.2, 5.4), at=(0, 5.0, 11.4), role="rose", chamfer=1.1)
    for row, (z, y, n) in enumerate(((12.6, -5.95, 3), (10.6, -6.0, 4), (8.8, -5.4, 3))):
        for k in range(n):
            m.box(f"Body__scale{row}{k}", size=(1.75, 0.6, 1.75), at=((k - (n - 1) / 2) * 1.75, y, z), role=("apricot", "coralDark")[(k + row) % 2], chamfer=0.25, rot=(0, 45, 0))
    # Camail : trois collerettes en pointes, de plus en plus claires
    for row, (z, w, d, y, role, n) in enumerate(((13.9, 8.0, 7.6, -0.9, "coral", 5), (15.6, 7.2, 6.9, -1.2, "apricot", 5), (17.2, 6.2, 6.2, -1.5, "apricotLight", 4))):
        m.box(f"Body__hackle{row}" if row == 0 else f"Head__hackle{row}", size=(w, d, 2.0), at=(0, y, z), role=role, chamfer=0.6)
        for k in range(n):
            x = (k - (n - 1) / 2) * w / n
            m.beam(("Body" if row == 0 else "Head") + f"__point{row}{k}", start=(x, y - d / 2 - 0.05, z - 0.2), end=(x * 1.08, y - d / 2 - 0.5, z - 2.3), role=role, width=w / n * 0.95, depth=0.9, chamfer=0.2, taper=0.2)
        for side, s in (("L", 1), ("R", -1)):
            for k in range(3):
                yy = y + (k - 1) * d / 3.2
                m.beam(("Body" if row == 0 else "Head") + f"__side{row}{side}{k}", start=(s * (w / 2 - 0.1), yy, z), end=(s * (w / 2 + 0.7), yy + 0.3, z - 2.2), role=role, width=d / 3.4, depth=0.9, chamfer=0.2, taper=0.25)

    # Tête : crème, bec en crochet, regard dur, crête en flammes
    m.box("Head__skull", size=(5.8, 6.0, 5.0), at=(0, -1.9, 19.6), role="day", chamfer=0.9)
    m.beam("Head__beak", start=(0, -4.6, 19.5), end=(0, -7.8, 18.7), role="beak", width=2.5, depth=2.1, chamfer=0.35, taper=0.6)
    m.beam("Head__hook", start=(0, -7.3, 19.0), end=(0, -8.3, 16.9), role="beak", width=1.5, depth=1.3, chamfer=0.25, taper=0.2)
    m.beam("Jaw__beak", start=(0, -4.6, 17.9), end=(0, -7.0, 17.3), role="beakDark", width=1.8, depth=0.9, chamfer=0.2, taper=0.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__lobe{side}", size=(0.6, 2.2, 2.6), at=(s * 2.95, -2.4, 18.6), role="comb", chamfer=0.35)
        m.box(f"Head__eyeF{side}", size=(1.35, 0.4, 1.5), at=(s * 2.05, -4.95, 20.1), role="eye", chamfer=0.15)
        m.box(f"HeadGlowA__iris{side}", size=(0.85, 0.24, 1.0), at=(s * 1.92, -5.15, 20.0), role="glow", chamfer=0.1)
        m.box(f"Head__pupil{side}", size=(0.36, 0.2, 0.84), at=(s * 1.82, -5.28, 20.0), role="eye")
        m.box(f"Head__shine{side}", size=(0.32, 0.14, 0.32), at=(s * 1.82 - 0.22, -5.36, 20.35), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.4, -5.3, 20.4), end=(s * 3.3, -4.6, 22.0), role="night", width=1.0, depth=1.05, chamfer=0.22)
        m.beam(f"Head__browBack{side}", start=(s * 3.2, -4.7, 21.9), end=(s * 3.5, -1.0, 22.5), role="night", width=0.9, depth=0.95, chamfer=0.2, taper=0.3)
        m.beam(f"Jaw__wattle{side}", start=(s * 0.7, -5.2, 17.6), end=(s * 0.95, -5.4, 15.5), role="comb", width=1.2, depth=1.0, chamfer=0.3, taper=0.8)
    for k, (y, h, back) in enumerate(((-4.2, 2.6, 0.2), (-2.7, 4.0, 0.7), (-1.0, 5.0, 1.4), (0.8, 4.2, 2.2), (2.2, 2.8, 2.6))):
        m.beam(f"Head__comb{k}", start=(0, y, 21.4), end=(0, y + back * 0.6, 21.8 + h * 0.62), role="comb", width=1.9, depth=2.1, chamfer=0.3, taper=0.8)
        m.beam(f"Head__combTip{k}", start=(0, y + back * 0.55, 21.7 + h * 0.56), end=(0, y + back * 1.25, 21.9 + h * 1.12), role="combTip", width=1.5, depth=1.6, chamfer=0.22, taper=0.12)

    # Ailes entrouvertes, plumes en lames
    for side, s in (("L", 1), ("R", -1)):
        W = f"Wing{side}__"
        m.box(W + "shoulder", size=(2.4, 5.0, 4.0), at=(s * 5.0, -0.8, 12.0), role="night", chamfer=0.8)
        m.box(W + "plate", size=(1.0, 3.6, 2.6), at=(s * 6.2, -1.0, 12.3), role="rose", chamfer=0.4)
        for k in range(5):
            a = Vector((s * 5.4, -1.8 + k * 0.95, 11.6 - k * 0.1))  # noqa: F821
            b = Vector((s * (10.6 - k * 0.55), 0.6 + k * 1.75, 7.2 + k * 0.35))  # noqa: F821
            p = lambda u: tuple(a + (b - a) * u)  # noqa: E731, B023
            m.beam(W + f"long{k}", start=p(0), end=p(0.62), role="night" if k % 2 == 0 else "nightDark", width=1.7, depth=0.9, chamfer=0.25)
            m.beam(W + f"mid{k}", start=p(0.52), end=p(0.84), role="rose", width=1.55, depth=0.8, chamfer=0.22)
            m.beam(W + f"tip{k}", start=p(0.78), end=p(1.05), role="apricot", width=1.4, depth=0.7, chamfer=0.18, taper=0.2)

    # Le soleil se lève dans son dos : un disque allumé, de courts rayons
    x0, y0, z0 = ROOSTER_SUN
    m.beam("Tail__root", start=(0, 5.0, 12.4), end=(0, 8.4, 14.6), role="rose", width=4.4, depth=4.0, chamfer=0.7)
    m.prism("Tail__rim", radius=6.3, height=1.0, at=(0, y0, z0), role="comb", sides=12, turn=15, **front)
    m.prism("TailGlowA__sun", radius=5.6, height=1.5, at=(0, y0, z0), role="glow", sides=12, turn=15, **front)
    for k in range(9):
        t = math.radians((k - 4) * 25)
        at = lambda r: (math.sin(t) * r, y0, z0 + math.cos(t) * r)  # noqa: E731, B023
        far = 9.2 if k % 2 == 0 else 7.9
        w = dict(width=1.0, depth=1.7) if k != 4 else dict(width=1.7, depth=1.0)
        m.beam(f"Tail__ray{k}", start=at(5.9), end=at(far), role="combTip", chamfer=0.2, taper=0.2, **w)
    # Neuf grandes faucilles : elles montent derrière lui, se courbent et retombent, du corail au violet
    roles = ("coral", "rose", "rose", "night", "nightDark")
    for n, (x, back, tall, w) in enumerate(((0, 9.5, 12.2, 2.5), (3.4, 9.0, 11.2, 2.4), (-3.4, 9.0, 11.2, 2.4), (6.8, 8.2, 9.0, 2.3), (-6.8, 8.2, 9.0, 2.3), (9.4, 7.0, 6.2, 2.1), (-9.4, 7.0, 6.2, 2.1), (10.4, 5.6, 2.6, 1.9), (-10.4, 5.6, 2.6, 1.9))):
        # x : écart, tall : sommet de la courbe ; un arc qui dépasse son sommet et redescend
        dots = [(x * u ** 0.85, 7.4 + back * u ** 1.5, 13.6 + tall * math.sin(u * 2.35) / 1.0) for u in (0, 0.2, 0.42, 0.65, 0.86, 1.06)]
        for k, (a, b) in enumerate(zip(dots, dots[1:])):
            wide = w * (0.75, 1.0, 1.1, 1.05, 0.9)[k]
            m.beam(f"Tail__sickle{n}{k}", start=a, end=b, role=roles[k], width=wide, depth=0.9, chamfer=0.22, taper=0.12 if k == 4 else 1.0)
    return m


# Cobra-sablier : émeraude et ivoire, monture de laiton ; son sable est la seule lumière
COBRA = dict(
    scale=fur("#139A7C"), scaleDark=fur("#0C5F5C"), scaleLight=fur("#4FD1A0"), belly=fur("#FFEFC9"), bellyShade=fur("#E8C88C"), gold=flat("#DE9234"), goldLight=flat("#FFC868"), goldDark=flat("#8E4F1E"),
    glass=flat("#CFF5EE"), fang=flat("#FFFBEF"), maw=flat("#7B2350"), hand=flat("#10243A"), glow=flat("#FFB01F"),
)
COBRA_GLASS = (0, -3.3, 13.0)  # milieu du sablier : il se retourne autour


def hourglass_cobra():
    # Cobra-sablier (Exclusif) : il garde le temps qui reste. Dressé sur deux anneaux, capuchon grand ouvert bordé de laiton,
    # un sablier entre les deux pans, du sable allumé qui coule. Gueule ouverte, longs crocs, couronne d'aiguilles, et la
    # queue finit en aiguille d'horloge. Le sablier est une pièce à part : il le retourne
    m = new("HourglassCobra", **COBRA)  # noqa: F821
    # Deux anneaux, le dos marqué, le ventre clair dehors en bas
    for ring, (R, z, w, cy, n) in enumerate(((6.0, 2.1, 4.2, 1.2, 12), (3.9, 5.5, 3.7, 1.6, 10))):
        for k in range(n):
            t, u = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            a, b = ((math.cos(q) * R, cy + math.sin(q) * R, z) for q in (t, u))
            m.beam(f"Body__coil{ring}{k}", start=a, end=b, role="scale" if k % 2 else "scaleDark", width=w, depth=w, chamfer=0.9)
            mid = (t + u) / 2
            out = R + w / 2 - 0.05
            m.box(f"Body__plate{ring}{k}", size=(R * 0.5, 0.5, w * 0.42), at=(math.cos(mid) * out * 0.985, cy + math.sin(mid) * out * 0.985, z - w * 0.2), role="belly" if k % 2 else "bellyShade", chamfer=0.15, rot=(0, 0, math.degrees(mid) + 90))
            m.box(f"Body__gem{ring}{k}", size=(1.35, 1.35, 0.4), at=(math.cos(mid) * R, cy + math.sin(mid) * R, z + w / 2), role="scaleLight", chamfer=0.12, rot=(0, 0, math.degrees(mid) + 45))
    m.prism("Body__fill", radius=4.6, height=3.6, at=(0, 1.4, 3.0), role="scaleDark", sides=8, turn=22.5)
    # Cou : il monte au fond, puis revient en avant
    neck = [(0, 3.4, 6.2), (0, 3.2, 9.6), (0, 1.6, 13.2), (0, 0.2, 17.0), (0, -0.6, 20.6)]
    for k, (a, b) in enumerate(zip(neck, neck[1:])):
        w = 4.4 - k * 0.25
        m.beam(f"Hood__neck{k}", start=a, end=b, role="scale" if k % 2 else "scaleDark", width=w, depth=3.6, chamfer=0.7)

    # Capuchon : un écu de plaques, plus large en haut, ivoire devant, émeraude derrière, bord de laiton
    for side, s in (("L", 1), ("R", -1)):
        rows = ((9.6, 3.6, 2.6), (12.0, 5.6, 2.7), (14.6, 7.0, 2.8), (17.2, 7.2, 2.7), (19.5, 5.6, 2.3))
        for k, (z, wide, h) in enumerate(rows):
            y = 2.0 - (z - 9.6) * 0.23
            m.box(f"Hood__back{side}{k}", size=(wide, 1.3, h), at=(s * wide / 2, y + 0.4, z), role="scale" if k % 2 else "scaleDark", chamfer=0.35, rot=(12, 0, 0))
            m.box(f"Hood__front{side}{k}", size=(wide - 0.7, 0.8, h * 0.94), at=(s * (wide - 0.7) / 2, y - 0.55, z), role="belly" if k % 2 else "bellyShade", chamfer=0.25, rot=(12, 0, 0))
        edge = [(s * 2.8, 2.6, 7.9), (s * 4.0, 1.9, 9.8), (s * 6.0, 1.4, 12.2), (s * 7.4, 0.8, 14.8), (s * 7.5, 0.2, 17.6), (s * 5.6, -0.4, 20.6)]
        for k, (a, b) in enumerate(zip(edge, edge[1:])):
            m.beam(f"Hood__edge{side}{k}", start=a, end=b, role="gold", width=1.9, depth=0.9, chamfer=0.2)
        for k in (1, 2, 3, 4):
            a = Vector(edge[k])  # noqa: F821
            m.beam(f"Hood__spike{side}{k}", start=tuple(a), end=tuple(a + Vector((s * (2.3 if k > 1 else 1.7), 0.3, (0.2, 0.2, 0.6, 1.3, 2.0)[k]))), role="goldLight", width=1.1, depth=1.2, chamfer=0.18, taper=0.12)  # noqa: F821
        # Écailles claires au dos du capuchon, comme deux yeux
        m.prism(f"Hood__mark{side}", radius=2.0, height=0.5, at=(s * 3.9, 1.85, 16.2), role="scaleLight", sides=8, turn=22.5, rot=(90 + 12, 0, 0))
        m.prism(f"Hood__markIn{side}", radius=1.0, height=0.6, at=(s * 3.9, 2.0, 16.2), role="gold", sides=8, turn=22.5, rot=(90 + 12, 0, 0))

    # Le sablier
    x0, y0, z0 = COBRA_GLASS
    for n, s in enumerate((1, -1)):
        m.prism(f"Glass__base{n}", radius=3.0, height=0.9, at=(x0, y0, z0 + s * 5.0), role="gold", sides=8, turn=22.5)
        m.prism(f"Glass__lip{n}", radius=2.6, height=0.6, at=(x0, y0, z0 + s * 4.4), role="goldDark", sides=8, turn=22.5)
        m.prism(f"Glass__bulb{n}", radius=2.15, height=2.0, at=(x0, y0, z0 + s * 3.2), role="glass", sides=8, turn=22.5)
        m.prism(f"Glass__cone{n}", radius=2.15 if s < 0 else 0.55, height=2.2, at=(x0, y0, z0 + s * 1.15), role="glass", sides=8, turn=22.5, taper=0.55 / 2.15 if s < 0 else 2.15 / 0.55)
        for k in range(4):
            t = math.radians(45 + k * 90)
            m.box(f"Glass__post{n}{k}", size=(0.6, 0.6, 5.0), at=(x0 + math.cos(t) * 2.7, y0 + math.sin(t) * 2.7, z0 + s * 2.4), role="goldLight", chamfer=0.12)
    m.prism("Glass__waist", radius=0.9, height=0.7, at=(x0, y0, z0), role="gold", sides=8, turn=22.5)
    # Le sable, un peu plus large que le verre : on le voit de partout
    m.prism("GlassGlowA__heap", radius=2.22, height=1.5, at=(x0, y0, z0 - 3.4), role="glow", sides=8, turn=22.5)
    m.prism("GlassGlowA__dune", radius=2.2, height=1.1, at=(x0, y0, z0 - 2.15), role="glow", sides=8, turn=22.5, taper=0.55)
    m.prism("GlassGlowA__top", radius=0.62, height=2.1, at=(x0, y0, z0 + 1.2), role="glow", sides=8, turn=22.5, taper=3.4)
    m.prism("GlassGlowA__fill", radius=2.22, height=0.8, at=(x0, y0, z0 + 2.6), role="glow", sides=8, turn=22.5)

    # Tête : large, plate, menaçante
    m.box("Head__skull", size=(7.0, 6.4, 3.4), at=(0, -2.4, 22.6), role="scale", chamfer=0.9)
    m.box("Head__crown", size=(5.4, 5.4, 0.9), at=(0, -2.0, 24.4), role="scaleDark", chamfer=0.35)
    m.box("Head__snout", size=(5.2, 3.6, 2.4), at=(0, -6.7, 22.3), role="scale", chamfer=0.6)
    m.box("Head__lip", size=(5.6, 4.2, 0.7), at=(0, -6.4, 21.1), role="belly", chamfer=0.2)
    m.box("Head__palate", size=(4.2, 4.6, 0.4), at=(0, -5.8, 20.7), role="maw", chamfer=0.1)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__fang{side}", start=(s * 1.75, -7.6, 21.0), end=(s * 1.65, -7.3, 17.5), role="fang", width=0.95, depth=0.95, chamfer=0.16, taper=0.12)
        m.box(f"Head__nostril{side}", size=(0.5, 0.3, 0.4), at=(s * 1.2, -8.5, 22.8), role="hand")
        m.box(f"Head__socket{side}", size=(2.4, 1.5, 1.7), at=(s * 2.75, -4.9, 23.2), role="hand", chamfer=0.3)
        m.box(f"HeadGlowA__eye{side}", size=(1.7, 0.6, 1.1), at=(s * 2.75, -5.6, 23.1), role="glow", chamfer=0.14, rot=(0, s * -14, 0))
        m.box(f"HeadGlowA__eyeS{side}", size=(0.5, 1.3, 1.1), at=(s * 3.85, -4.9, 23.1), role="glow", chamfer=0.14)
        m.box(f"Head__slit{side}", size=(0.34, 0.4, 1.15), at=(s * 2.6, -5.8, 23.1), role="hand")
        m.beam(f"Head__brow{side}", start=(s * 0.9, -6.3, 23.5), end=(s * 4.4, -4.8, 25.0), role="gold", width=1.2, depth=1.1, chamfer=0.22)
        m.beam(f"Head__horn{side}", start=(s * 4.0, -4.6, 24.8), end=(s * 5.6, -0.6, 27.0), role="goldLight", width=1.2, depth=1.2, chamfer=0.2, taper=0.12)
        m.box(f"Head__cheek{side}", size=(1.5, 4.2, 2.2), at=(s * 3.6, -1.8, 21.8), role="scaleLight", chamfer=0.4)
    # Couronne : trois aiguilles d'horloge
    for k, (x, tall) in enumerate(((-1.9, 3.0), (0, 4.8), (1.9, 3.0))):
        spear(m, "Head", f"needle{k}", (x, -2.6, 24.6), (x * 1.5, -1.4, 24.8 + tall), wide=1.4 if k == 1 else 1.15)
    m.box("Jaw__low", size=(4.8, 6.0, 1.0), at=(0, -5.4, 18.5), role="scale", chamfer=0.3, rot=(16, 0, 0))
    m.box("Jaw__in", size=(3.8, 5.2, 0.4), at=(0, -5.5, 19.05), role="maw", chamfer=0.1, rot=(16, 0, 0))
    m.box("Jaw__hinge", size=(4.6, 2.0, 2.8), at=(0, -2.4, 20.2), role="maw", chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Jaw__fang{side}", start=(s * 1.6, -7.7, 18.2), end=(s * 1.55, -7.9, 19.8), role="fang", width=0.65, depth=0.65, chamfer=0.1, taper=0.2)
        m.beam(f"Jaw__tongue{side}", start=(s * 0.1, -8.6, 18.2), end=(s * 1.0, -10.6, 18.0), role="hand", width=0.45, depth=0.4, chamfer=0.06, taper=0.4)
    m.beam("Jaw__tongue", start=(0, -4.6, 19.4), end=(0, -8.8, 18.2), role="hand", width=0.8, depth=0.45, chamfer=0.08)

    # Queue : elle sort sur sa gauche et se dresse, le bout en aiguille
    tail = [(4.6, -3.2, 1.6), (8.4, -4.0, 1.4), (10.9, -2.6, 2.6), (11.8, -1.2, 5.4)]
    for k, (a, b) in enumerate(zip(tail, tail[1:])):
        w = 3.0 - k * 0.6
        m.beam(f"Tail__part{k}", start=a, end=b, role="scale" if k % 2 else "scaleDark", width=w, depth=w, chamfer=0.45)
    m.box("Tail__knot", size=(1.9, 1.9, 1.0), at=(11.9, -1.1, 5.9), role="gold", chamfer=0.25)
    spear(m, "Tail", "needle", (11.9, -1.0, 6.2), (12.4, -0.2, 12.0), wide=1.9)
    return m


BUILDERS.update({"RocketPorcupine": rocket_porcupine, "DiscoPanda": disco_panda, "DawnRooster": dawn_rooster, "HourglassCobra": hourglass_cobra})
PIVOTS.update({
    "RocketPorcupine": {
        "Body": (0, 0.8, 3.4), "Head": (0, -5.0, 6.6), "Jaw": (0, -9.8, 4.2), "EarL": (3.4, -6.4, 9.3), "EarR": (-3.4, -6.4, 9.3), "Tail": (0, 7.4, 4.8),
        "LegFL": (3.7, -3.0, 4.4), "LegFR": (-3.7, -3.0, 4.4), "LegBL": (3.5, 5.2, 4.4), "LegBR": (-3.5, 5.2, 4.4),
        **{f"Rocket{k + 1}": (math.sin(math.radians((k / 2 - 1) * 62)) * 4.1, 1.4, 7.2 + math.cos(math.radians((k / 2 - 1) * 62)) * 3.0) for k in range(5)},
    },
    "DiscoPanda": {
        "Body": (0, 0.2, 5.0), "Head": (0, 0.2, 13.4), "EarL": (4.2, 1.7, 20.2), "EarR": (-4.2, 1.7, 20.2), "Tail": (0, 4.4, 6.6), "Ball": PANDA_BALL,
        "ArmL": (6.0, 0.0, 12.4), "ArmR": (-6.0, 0.0, 12.4), "ForeL": (9.7, -0.4, 17.2), "ForeR": (-9.7, -0.4, 17.2), "LegFL": (3.1, 0.0, 5.2), "LegFR": (-3.1, 0.0, 5.2),
    },
    "DawnRooster": {
        "Body": (0, 0.4, 7.6), "Head": (0, -0.8, 14.6), "Jaw": (0, -4.4, 18.2), "WingL": (4.6, -0.8, 12.6), "WingR": (-4.6, -0.8, 12.6), "Tail": (0, 5.0, 12.4),
        "LegFL": (2.7, 0.4, 7.2), "LegFR": (-2.7, 0.4, 7.2),
    },
    "HourglassCobra": {"Body": (0, 1.4, 2.0), "Hood": (0, 3.3, 6.8), "Glass": COBRA_GLASS, "Head": (0, 0.0, 20.6), "Jaw": (0, -2.2, 20.2), "Tail": (5.0, -3.2, 1.6)},
})
PARENTS.update({
    "RocketPorcupine": {"Jaw": "Head", "EarL": "Head", "EarR": "Head"},
    "DiscoPanda": {"EarL": "Head", "EarR": "Head", "ForeL": "ArmL", "ForeR": "ArmR"},
    "DawnRooster": {"Jaw": "Head"},
    "HourglassCobra": {"Head": "Hood", "Jaw": "Head", "Glass": "Hood"},
})

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {"RocketPorcupine": "#FF9424", "DawnRooster": "#FF9A2B", "HourglassCobra": "#FF8F14"}
