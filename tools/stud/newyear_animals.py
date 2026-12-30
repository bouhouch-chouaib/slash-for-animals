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

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
