# Animaux de l'event de Noël (doc 13 §2), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (ou `zone("christmas")` de tools/animals/atelier.py). Chacun va dans ReplicatedStorage/Assets/Animals/<Id> ; son œuf
# en briques est dans christmas_eggs.py (les autres sortent des cadeaux du traîneau). On les voit sur un
# lobby enneigé : des robes foncées ou chaudes, jamais blanches, et des lumières qui se voient de loin.


# Dos brun, poitrail orange (pas rouge : ce serait le Rubis), liseré gris-bleu, couronne de houx aux baies lumineuses
ROBIN = dict(
    back=fur("#7A5A3C"), backDark=fur("#573D29"), backLight=fur("#A17C54"), breast=fur("#FF7A2A"), breastLight=fur("#FF9A4A"),
    edge=fur("#8FA6C0"), belly=fur("#FFF0D8"), beak=flat("#3A3440"), throat=flat("#8E2436"), leg=flat("#5A3A34"), brow=flat("#3E2A1E"),
    leaf=flat("#1F8A3C"), leafDark=flat("#12602E"), leafLight=flat("#4FBF55"), ribbon=flat("#D81E3C"), ribbonDark=flat("#9C1230"),
    gold=flat("#FFC63A"), goldDark=flat("#C98412"), glow=flat("#FF2A48"),
)


def holly(m, piece, name, at, out, length, role, width=1.15):
    # Une feuille de houx : large au milieu, deux dents de chaque côté, la pointe qui s'effile
    d, a = Vector(out).normalized(), Vector(at)
    side = d.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 0.1 else Vector((1, 0, 0))
    m.beam(f"{piece}__{name}", start=tuple(a), end=tuple(a + d * length * 0.68), role=role, width=width, depth=0.5, chamfer=0.12)
    m.beam(f"{piece}__{name}Tip", start=tuple(a + d * length * 0.6), end=tuple(a + d * length), role=role, width=width * 0.75, depth=0.42, taper=0.2)
    for k, (u, e) in enumerate(((0.3, 1), (0.3, -1), (0.58, 1), (0.58, -1))):
        b = a + d * length * u
        m.beam(f"{piece}__{name}Tooth{k}", start=tuple(b), end=tuple(b + side * e * width * 0.85 + d * 0.3), role=role, width=0.45, depth=0.4, taper=0.25)


def wreath_robin():
    # Rouge-gorge à la couronne : une boule de plumes gonflée contre le froid, qui défend son coin de jardin. Grande tête,
    # masque et poitrail orange bordés de gris-bleu, sourcils froncés, queue dressée. Autour du cou, une grosse couronne de
    # houx (Wreath, elle peut tourner) : feuilles à dents, baies qui luisent, nœud rouge et cloche dorée (Bell)
    m = new("WreathRobin", **ROBIN)  # noqa: F821
    m.box("Body__main", size=(8.4, 7.6, 6.2), at=(0, 0.4, 5.0), role="back", chamfer=2.1)
    m.box("Body__shoulders", size=(6.2, 5.8, 1.6), at=(0, 0.2, 7.8), role="back", chamfer=0.6)
    m.box("Body__edge", size=(7.2, 3.0, 5.0), at=(0, -2.0, 5.3), role="edge", chamfer=1.3)
    m.box("Body__breast", size=(6.2, 2.8, 4.4), at=(0, -2.5, 5.5), role="breast", chamfer=1.1)
    m.box("Body__belly", size=(5.4, 5.6, 1.2), at=(0, -0.1, 2.0), role="belly", chamfer=0.5)
    m.box("Body__bellyFront", size=(5.4, 2.4, 2.0), at=(0, -2.3, 3.0), role="belly", chamfer=0.8)
    m.box("Body__rump", size=(4.8, 1.8, 3.6), at=(0, 3.9, 5.0), role="backDark", chamfer=0.6)
    for k, x in enumerate((-1.5, 0, 1.5)):
        m.box(f"Body__tuft{k}", size=(1.1, 0.4, 0.9), at=(x, -3.8, 4.1 - (0.25 if k == 1 else 0)), role="breastLight", chamfer=0.15)

    # Tête : presque un cube, masque orange qui descend sur le poitrail
    m.box("Head__skull", size=(7.0, 6.2, 5.2), at=(0, -0.2, 10.8), role="back", chamfer=1.6)
    m.box("Head__crown", size=(3.0, 3.4, 0.7), at=(0, -0.2, 13.4), role="backDark", chamfer=0.2)
    m.box("Head__edge", size=(6.5, 2.6, 4.5), at=(0, -2.15, 10.55), role="edge", chamfer=1.0)
    m.box("Head__face", size=(5.8, 2.4, 3.9), at=(0, -2.6, 10.45), role="breast", chamfer=0.8)
    eyes(m, 1.6, -3.75, 11.1, w=1.15, h=1.45)  # noqa: F821
    m.beam("Head__beak", start=(0, -3.6, 10.15), end=(0, -5.7, 9.75), role="beak", width=1.5, depth=0.95, taper=0.35, chamfer=0.15)
    m.beam("Jaw__beak", start=(0, -3.6, 9.5), end=(0, -5.1, 9.4), role="beak", width=1.15, depth=0.5, taper=0.4, chamfer=0.1)
    m.box("Head__throat", size=(0.9, 0.5, 0.35), at=(0, -3.75, 9.65), role="throat")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.7, 0.5, 0.5), at=(s * 1.65, -3.95, 12.1), role="brow", chamfer=0.12, rot=(0, -s * 16, 0))
        m.box(f"Head__cheek{side}", size=(1.0, 0.3, 0.65), at=(s * 2.05, -3.75, 9.75), role="breastLight", chamfer=0.12)
        # Aile : épaule, barre claire, trois longues plumes vers l'arrière
        W = f"Wing{side}"
        m.box(f"{W}__shoulder", size=(1.1, 4.0, 3.2), at=(s * 4.3, 0.0, 6.0), role="backDark", chamfer=0.45)
        m.box(f"{W}__bar", size=(1.22, 3.6, 0.6), at=(s * 4.32, 0.1, 5.3), role="backLight", chamfer=0.15)
        for k, (y, z, ey, ez) in enumerate(((0.6, 6.3, 5.4, 4.9), (0.3, 5.2, 4.6, 3.6), (-0.5, 4.3, 3.3, 2.7))):
            m.beam(f"{W}__feather{k}", start=(s * (4.3 - k * 0.06), y, z), end=(s * (4.45 - k * 0.12), ey, ez), role=("back", "backDark", "back")[k], width=0.75, depth=1.9, taper=0.5, chamfer=0.15)
        # Patte fine, trois doigts devant, un derrière
        L = f"LegF{side}"
        m.box(f"{L}__thigh", size=(1.6, 1.6, 1.0), at=(s * 1.6, 0.1, 1.9), role="belly", chamfer=0.35)
        m.box(f"{L}__shin", size=(0.65, 0.65, 1.7), at=(s * 1.6, 0.1, 1.0), role="leg", chamfer=0.12)
        for k, (dx, dy) in enumerate(((-0.75, -1.5), (0, -1.8), (0.75, -1.5), (0, 1.1))):
            m.beam(f"{L}__toe{k}", start=(s * 1.6, 0.1, 0.24), end=(s * 1.6 + dx, 0.1 + dy, 0.2), role="leg", width=0.52, depth=0.46, taper=0.7, chamfer=0.08)
    # Queue dressée, en trois plumes
    for k, (x, up) in enumerate(((-1.3, 7.7), (1.3, 7.7), (0, 8.2))):
        m.beam(f"Tail__feather{k}", start=(x * 0.5, 4.0, 5.4), end=(x * 1.15, 6.9, up), role=("back", "back", "backDark")[k], width=1.9, depth=0.7 + 0.12 * k, chamfer=0.15)
        m.box(f"Tail__tip{k}", size=(1.95, 0.9, 0.9), at=(x * 1.15, 6.95, up + 0.05), role="backLight", chamfer=0.15, rot=(45, 0, 0))

    # Couronne : un anneau de branches, deux rangs de feuilles, des baies par trois
    cz, r = 8.0, 4.3
    ring = lambda deg, rr, z: (math.sin(math.radians(deg)) * rr, -0.2 - math.cos(math.radians(deg)) * rr, z)  # noqa: E731
    for k in range(12):
        a = k * 30
        m.beam(f"Wreath__ring{k}", start=ring(a - 17, r, cz), end=ring(a + 17, r, cz), role="leafDark", width=1.5, depth=1.5, chamfer=0.35)
        t = math.radians(a + 15)
        out = Vector((math.sin(t), -math.cos(t), 0))
        turn = Vector((math.cos(t), math.sin(t), 0)) * (0.7 if k % 2 else -0.7)
        if k in (0, 11):
            continue  # la place du nœud
        holly(m, "Wreath", f"up{k}", ring(a + 15, r + 0.3, cz + 0.3), out + turn + Vector((0, 0, 0.55)), 2.1, "leafLight" if k % 3 == 0 else "leaf")
        holly(m, "Wreath", f"low{k}", ring(a, r + 0.3, cz - 0.3), out - turn + Vector((0, 0, -0.5)), 2.0, "leaf" if k % 2 else "leafDark")
    for k, a in enumerate((48, 100, 152, 208, 260, 312)):
        for j, (da, dz) in enumerate(((-6, 0.1), (6, 0.1), (0, 0.8))):
            m.box(f"WreathGlowA__berry{k}{j}", size=(0.8, 0.8, 0.8), at=ring(a + da * 0.9, r + 1.0, cz + dz), role="glow", chamfer=0.22, rot=(0, 0, a))
    # Nœud et cloche, devant
    fy = -r - 1.15
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Wreath__loop{side}", size=(1.9, 0.7, 1.4), at=(s * 1.25, fy, cz + 0.15), role="ribbon", chamfer=0.3, rot=(0, -s * 14, 0))
        m.box(f"Wreath__loopIn{side}", size=(0.9, 0.3, 0.6), at=(s * 1.35, fy - 0.3, cz + 0.17), role="ribbonDark", chamfer=0.1, rot=(0, -s * 14, 0))
        m.beam(f"Wreath__end{side}", start=(s * 0.4, fy + 0.05, cz - 0.2), end=(s * 1.7, fy - 0.05, cz - 2.2), role="ribbon", width=0.4, depth=0.95, chamfer=0.1)
    m.box("Wreath__knot", size=(0.95, 1.5, 1.0), at=(0, fy + 0.2, cz + 0.1), role="ribbonDark", chamfer=0.25)
    m.box("Bell__top", size=(0.9, 0.9, 0.5), at=(0, fy - 0.1, cz - 0.65), role="goldDark", chamfer=0.15)
    m.box("Bell__cup", size=(1.7, 1.5, 1.4), at=(0, fy - 0.1, cz - 1.45), role="gold", chamfer=0.4)
    m.box("Bell__rim", size=(2.1, 1.9, 0.45), at=(0, fy - 0.1, cz - 2.15), role="gold", chamfer=0.15)
    m.box("Bell__clapper", size=(0.6, 0.6, 0.55), at=(0, fy - 0.1, cz - 2.55), role="goldDark", chamfer=0.15)
    # Brin de houx sur la tête
    for k, (x, y, z) in enumerate(((1.0, -0.2, 0.75), (-1.0, -0.2, 0.75), (0.1, 1.0, 0.9))):
        holly(m, "Head", f"sprig{k}", (0, -0.6, 13.75), (x, y, z), 2.3, ("leaf", "leafLight", "leafDark")[k])
    for j, (x, y) in enumerate(((-0.42, -0.95), (0.42, -0.95), (0, -0.35))):
        m.box(f"HeadGlowA__sprig{j}", size=(0.8, 0.8, 0.8), at=(x, y, 14.15 + (0.45 if j == 2 else 0)), role="glow", chamfer=0.22)
    return m


# Robe brun foncé, chaussettes et mufle sable, bois en sapins enneigés, guirlande à trois couleurs d'ampoules
MOOSE = dict(
    fur=fur("#6A4634"), furDark=fur("#472E26"), furLight=fur("#8C634A"), sand=fur("#D3BB9A"), sandDark=fur("#A98C6C"), hoof=flat("#2A2028"),
    nose=flat("#2C1E22"), brow=flat("#33201B"), iris=flat("#FFB52E"), maw=flat("#5A1A22"), tooth=flat("#FFF6EA"), wood=flat("#7A5236"),
    woodDark=flat("#553724"), fir=fur("#1F7A46"), firDark=fur("#145634"), firLight=fur("#3FA65A"), snow=dict(color="#FBFDFF", noise=0.0, shade=0.03), wire=flat("#12382A"),
    cap=flat("#C98A2A"), glowA=flat("#FFC02E"), glowB=flat("#FF3048"), glowC=flat("#1F6BFF"),
)


def fir(m, piece, name, at, out, length, width, bulbs="", snow=True):
    # Un petit sapin planté le long de `out` : tronc, trois étages qui s'effilent, neige au bout de chacun.
    # `bulbs` : une lettre de couleur par ampoule, accrochées au bord des étages
    d, a = Vector(out).normalized(), Vector(at)
    m.beam(f"{piece}__{name}Trunk", start=tuple(a - d * 0.4), end=tuple(a + d * length * 0.4), role="wood", width=width * 0.34, depth=width * 0.34, chamfer=0.08)
    side = d.cross(Vector((0, 1, 0))).normalized()
    front = side.cross(d).normalized()
    front = front if front.y < 0 else -front
    for k, (u, v, w, end) in enumerate(((0.1, 0.52, 1.0, 0.5), (0.38, 0.77, 0.8, 0.45), (0.64, 1.0, 0.6, 0.12))):
        m.beam(f"{piece}__{name}Tier{k}", start=tuple(a + d * length * u), end=tuple(a + d * length * v), role=("firDark", "fir", "firLight")[k], width=width * w, depth=width * w, taper=end, chamfer=0.1)
        if snow and k < 2:
            q = 0.4
            wide = width * w * (1 - (1 - end) * q) + 0.14
            m.beam(f"{piece}__{name}Snow{k}", start=tuple(a + d * length * (u + (v - u) * q)), end=tuple(a + d * length * (u + (v - u) * 0.9)), role="snow", width=wide, depth=wide, taper=0.66, chamfer=0.08)
    for k, letter in enumerate(bulbs):
        u, w, x = ((0.16, 1.0, 0.36), (0.44, 0.8, -0.42), (0.68, 0.6, 0.35), (0.16, 1.0, -0.42))[k]
        p = a + d * length * u + side * width * w * x + front * (width * w * 0.5 + 0.02)
        bulb(m, piece, f"{name}{k}", p, letter)
        if k == 1:
            back = p - front * (width * w * 0.78 + 0.02) - side * width * w * x * 2
            bulb(m, piece, f"{name}Back", back, bulbs[0])


def bulb(m, piece, name, at, letter, size=0.78):
    # Une ampoule : culot doré, verre lumineux dessous
    x, y, z = at
    m.box(f"{piece}__cap{name}", size=(size * 0.62, size * 0.62, 0.4), at=(x, y, z + size * 0.6), role="cap", chamfer=0.08)
    m.box(f"{piece}Glow{letter}__bulb{name}", size=(size, size, size * 1.2), at=(x, y, z), role="glow" + letter, chamfer=size * 0.26)


def fir_moose():
    # Élan-sapin : un géant sorti de la forêt. Épaules en bosse, long mufle tombant, regard d'ambre sous des arcades basses,
    # fanon sous la gorge. Ses bois (AntlerL, AntlerR) sont deux branches qui portent chacune cinq sapins enneigés ; une
    # crinière de branches lui descend le dos, et la guirlande qu'il a arrachée au passage brille encore sur ses flancs.
    # Snow1 à Snow4 : paquets de neige cachés dans le corps, pour le moment où il s'ébroue
    m = new("FirMoose", **MOOSE)  # noqa: F821
    m.box("Body__barrel", size=(6.4, 9.6, 5.4), at=(0, 1.6, 9.0), role="fur", chamfer=1.3)
    m.box("Body__shoulders", size=(7.2, 5.2, 6.6), at=(0, -1.6, 9.6), role="fur", chamfer=1.4)
    m.box("Body__hump", size=(6.0, 6.0, 3.0), at=(0, -0.9, 12.6), role="furDark", chamfer=1.3)
    m.beam("Body__slope", start=(0, 1.0, 12.0), end=(0, 6.0, 10.2), role="fur", width=5.2, depth=2.8, taper=0.95, chamfer=0.9)
    # Neige tombée sur la bosse et la croupe, qui déborde en coulures
    m.box("Body__snowHump", size=(5.0, 5.0, 0.9), at=(0, -0.9, 14.1), role="snow", chamfer=0.35)
    m.box("Body__snowRump", size=(4.2, 2.6, 0.7), at=(0, 5.7, 11.5), role="snow", chamfer=0.25)
    for k, (x, y, z, h) in enumerate(((2.65, -2.3, 13.5, 1.5), (2.7, -0.6, 13.2, 2.1), (2.6, 0.9, 13.5, 1.3), (-2.65, -1.9, 13.3, 1.9), (-2.7, -0.3, 13.5, 1.4), (-2.6, 1.0, 13.2, 1.9))):
        m.box(f"Body__drip{k}", size=(0.8, 1.3, h), at=(x, y, z), role="snow", chamfer=0.18)
    m.box("Body__rump", size=(6.0, 2.6, 4.8), at=(0, 6.2, 8.9), role="furDark", chamfer=1.0)
    m.box("Body__under", size=(4.8, 8.6, 1.0), at=(0, 1.2, 6.1), role="furDark", chamfer=0.35)
    m.box("Body__breast", size=(5.0, 2.4, 4.8), at=(0, -4.2, 8.8), role="furDark", chamfer=0.9)
    for k, (x, y, z) in enumerate(((0, 0.6, 9.4), (0.7, 2.8, 9.2), (-0.7, 4.6, 9.0), (0, -1.6, 9.6))):
        m.box(f"Snow{k + 1}__clump", size=(1.7, 1.6, 1.5), at=(x, y, z), role="snow", chamfer=0.35)
        m.box(f"Snow{k + 1}__crumb", size=(0.9, 0.9, 0.9), at=(x + 0.8, y - 0.6, z + 0.6), role="snow", chamfer=0.2)

    for side, s in (("L", 1), ("R", -1)):
        # Pattes hautes : cuisse brune, chaussette sable, sabot fendu
        for leg, y in (("F", -2.3), ("B", 5.4)):
            L = f"Leg{leg}{side}"
            m.box(f"{L}__thigh", size=(2.6, 3.0, 3.6), at=(s * 2.2, y, 6.6), role="fur", chamfer=0.6)
            m.box(f"{L}__shin", size=(1.8, 1.9, 4.6), at=(s * 2.2, y, 3.2), role="sand", chamfer=0.35)
            m.box(f"{L}__knee", size=(2.1, 2.2, 1.0), at=(s * 2.2, y, 4.8), role="sandDark", chamfer=0.3)
            m.box(f"{L}__fetlock", size=(2.2, 2.3, 0.8), at=(s * 2.2, y, 1.5), role="sandDark", chamfer=0.25)
            for j, dx in enumerate((-0.58, 0.58)):
                m.box(f"{L}__hoof{j}", size=(1.06, 2.5, 1.2), at=(s * 2.2 + dx, y - 0.25, 0.6), role="hoof", chamfer=0.22)
        # Guirlande : deux festons sur chaque flanc
        line = [(3.4, -3.4, 12.4), (3.85, -2.4, 10.4), (3.9, -0.6, 9.5), (3.75, 1.1, 10.2), (3.0, 2.5, 11.7), (3.4, 3.9, 9.9), (3.4, 5.3, 9.3), (3.15, 6.6, 10.4), (1.9, 7.2, 11.2)]
        line = [Vector((s * x, y, z)) for x, y, z in line]
        for k, (a, b) in enumerate(zip(line, line[1:])):
            m.beam(f"Body__wire{side}{k}", start=tuple(a), end=tuple(b), role="wire", width=0.34, depth=0.34)
        for k, p in enumerate(line[1:-1]):
            bulb(m, "Body", f"{side}{k}", p + Vector((s * 0.25, 0, -0.65)), "ABC"[k % 3], 0.85)

    # Crinière de branches de sapin sur la nuque et la bosse, couchées vers l'arrière, neige dessus
    for k, (y, z, ln, w) in enumerate(((-2.9, 14.2, 3.4, 2.3), (-0.9, 14.5, 3.8, 2.6), (1.1, 13.8, 3.6, 2.4), (3.1, 12.2, 3.0, 2.1))):
        for j, x in enumerate((-1.45, 0, 1.45)):
            up = 1.0 if x == 0 else 0.7
            fir(m, "Body", f"mane{k}{j}", (x, y, z - abs(x) * 0.35), (x * 0.42, 1.0, up), ln * (1 if x == 0 else 0.85), w * (1 if x == 0 else 0.85), snow=x == 0 or k % 2 == 0)

    # Cou, tête, long mufle qui tombe
    m.beam("Head__neck", start=(0, -2.8, 10.9), end=(0, -6.6, 13.2), role="furDark", width=4.6, depth=5.0, taper=0.9, chamfer=0.8)
    m.box("Head__skull", size=(4.4, 4.0, 4.4), at=(0, -7.6, 13.9), role="fur", chamfer=0.9)
    m.beam("Head__bridge", start=(0, -8.4, 12.9), end=(0, -12.4, 11.6), role="fur", width=3.3, depth=2.9, taper=1.05, chamfer=0.6)
    m.box("Head__nose", size=(4.1, 3.2, 3.6), at=(0, -12.9, 11.0), role="sand", chamfer=1.0)
    m.box("Head__lip", size=(3.3, 1.2, 0.9), at=(0, -13.4, 9.2), role="sandDark", chamfer=0.3)
    m.box("Head__maw", size=(2.3, 3.4, 0.4), at=(0, -11.4, 10.0), role="maw")
    m.beam("Jaw__bone", start=(0, -8.6, 10.9), end=(0, -12.6, 9.4), role="furDark", width=2.5, depth=1.0, chamfer=0.3)
    m.box("Jaw__chin", size=(2.3, 1.2, 1.0), at=(0, -12.3, 9.1), role="sandDark", chamfer=0.3)
    for k, x in enumerate((-0.75, -0.25, 0.25, 0.75)):
        m.box(f"Jaw__tooth{k}", size=(0.42, 0.35, 0.45), at=(x, -12.6, 9.75), role="tooth", chamfer=0.08)
    m.beam("Head__dewlap", start=(0, -7.0, 11.6), end=(0, -7.6, 7.6), role="furLight", width=2.0, depth=2.2, taper=0.5, chamfer=0.4)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(0.85, 0.35, 0.7), at=(s * 1.0, -14.45, 11.6), role="nose", chamfer=0.18)
        m.box(f"Head__socket{side}", size=(1.5, 0.4, 1.25), at=(s * 1.35, -9.6, 14.55), role="brow", chamfer=0.2)
        m.box(f"Head__eye{side}", size=(1.15, 0.35, 0.85), at=(s * 1.35, -9.78, 14.5), role="iris", chamfer=0.15)
        m.box(f"Head__pupil{side}", size=(0.45, 0.25, 0.8), at=(s * 1.2, -9.92, 14.5), role="ink", chamfer=0.08)
        m.box(f"Head__shine{side}", size=(0.24, 0.14, 0.24), at=(s * 1.2 - 0.28, -9.98, 14.75), role="white")
        m.box(f"Head__brow{side}", size=(2.1, 1.0, 0.75), at=(s * 1.35, -9.65, 15.35), role="furDark", chamfer=0.2, rot=(0, -s * 18, 0))
        # Oreilles sous les bois
        m.beam(f"Ear{side}__ear", start=(s * 1.9, -6.6, 14.2), end=(s * 4.6, -5.9, 14.0), role="fur", width=0.8, depth=1.7, taper=0.5, chamfer=0.2)
        m.beam(f"Ear{side}__in", start=(s * 2.4, -7.0, 14.15), end=(s * 4.1, -6.4, 14.02), role="sandDark", width=0.4, depth=1.0, taper=0.5)
        # Bois : une branche maîtresse qui s'ouvre, cinq sapins plantés dessus
        A = f"Antler{side}"
        pts = [(1.3, -7.2, 15.6), (3.6, -6.9, 16.6), (6.2, -6.2, 17.3), (8.6, -6.0, 18.8)]
        wide = (1.6, 1.5, 1.25, 0.8)
        for k in range(3):
            a, b = ((s * q[0], q[1], q[2]) for q in pts[k : k + 2])
            m.beam(f"{A}__branch{k}", start=a, end=b, role="wood" if k else "woodDark", width=wide[k], depth=wide[k], taper=wide[k + 1] / wide[k], chamfer=0.2)
        m.box(f"{A}__burr", size=(1.9, 1.9, 0.8), at=(s * 1.4, -7.2, 15.8), role="woodDark", chamfer=0.25, rot=(0, s * 40, 0))
        for k, (x, y, z, dx, dy, dz, ln, w, lamps) in enumerate((
            (2.9, -7.4, 16.4, 0.15, -1.0, 0.75, 3.6, 1.9, "BA"),
            (3.4, -6.8, 16.8, -0.12, 0.05, 1.0, 4.6, 2.5, "CBA"),
            (6.0, -6.2, 17.4, 0.12, 0.1, 1.0, 5.2, 2.7, "ACB"),
            (8.3, -6.0, 18.6, 0.6, 0.1, 1.0, 4.4, 2.3, "BAC"),
            (7.0, -6.1, 17.7, 1.0, -0.15, 0.2, 3.8, 2.0, "CA"),
        )):
            fir(m, A, f"fir{k}", (s * x, y, z), (s * dx, dy, dz), ln, w, bulbs=lamps)
        m.box(f"{A}__snow", size=(2.2, 1.3, 0.5), at=(s * 4.8, -6.6, 17.65), role="snow", chamfer=0.15, rot=(0, -s * 15, 0))
    # Queue courte
    m.beam("Tail__tuft", start=(0, 7.2, 10.4), end=(0, 8.4, 8.4), role="furLight", width=1.5, depth=1.1, taper=0.5, chamfer=0.25)
    return m


# Plumage gris-brun, paquet bleu canard à flocons crème, ruban jaune ; bec et pattes orange
GOOSE = dict(
    down=fur("#9A8674"), downDark=fur("#6B5A4E"), downLight=fur("#C2AE98"), cream=fur("#FFF1DC"), paper=fur("#1F8C88"), paperDark=fur("#146662"),
    flake=flat("#DDF3EA"), ribbon=flat("#FFC63A"), ribbonDark=flat("#D08A18"), beak=flat("#FF8A2B"), beakDark=flat("#CC5A14"), maw=flat("#8E2436"),
    brow=flat("#3E3028"), card=flat("#FFF1DC"), seal=flat("#D81E3C"), string=flat("#C98412"), chick=fur("#FFD84A"), chickDark=fur("#E8AC24"),
)


def flake(m, piece, name, at, axis, size=1.8):
    # Un flocon en relief sur le papier, sur une face tournée vers `axis` (« x » ou « y ») : une croix droite, une en biais
    for k, turn in enumerate((0, 45)):
        for j, tall in enumerate((True, False)):
            long, thin = size * (1 if k == 0 else 0.72), 0.32
            w, h = (thin, long) if tall else (long, thin)
            m.box(f"{piece}__{name}{k}{j}", size=(0.3 + 0.03 * k, w, h) if axis == "x" else (w, 0.3 + 0.03 * k, h), at=at, role="flake", rot=(turn, 0, 0) if axis == "x" else (0, turn, 0))


def parcel_goose():
    # Oie-cadeau : une oie sauvage au caractère de chien de garde, livrée dans son paquet. Le corps est une vraie boîte
    # creuse (Body) avec son couvercle à charnière (Lid) et son gros nœud ; dedans se cache un oison (Gosling), qui passe la
    # tête quand le couvercle se soulève. Long cou en S, étiquette pendue au cou (Tag), ailes repliées sur les flancs
    m = new("ParcelGoose", **GOOSE)  # noqa: F821
    x0, y0, y1, z0, z1 = 4.1, -3.4, 5.6, 3.0, 9.2
    cy, ly, cz, lz = (y0 + y1) / 2, y1 - y0, (z0 + z1) / 2, z1 - z0
    m.box("Body__floor", size=(x0 * 2, ly, 0.8), at=(0, cy, z0 + 0.4), role="paperDark", chamfer=0.15)
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Body__wall{side}", size=(0.7, ly, lz), at=(s * (x0 - 0.35), cy, cz), role="paper", chamfer=0.15)
        m.box(f"Body__band{side}", size=(0.4, 1.7, lz), at=(s * (x0 + 0.08), cy, cz), role="ribbon", chamfer=0.1)
    m.box("Body__wallF", size=(x0 * 2 - 0.2, 0.7, lz), at=(0, y0 + 0.35, cz), role="paper", chamfer=0.15)
    m.box("Body__wallB", size=(x0 * 2 - 0.2, 0.7, lz), at=(0, y1 - 0.35, cz), role="paper", chamfer=0.15)
    m.box("Body__bandB", size=(1.7, 0.4, lz), at=(0, y1 + 0.08, cz), role="ribbon", chamfer=0.1)
    for s in (1, -1):
        flake(m, "Body", f"flakeF{s}", (s * 3.05, y0 - 0.08, 7.6), "y", 1.5)
        flake(m, "Body", f"flakeB{s}", (s * 2.6, y1 + 0.08, 7.5), "y")
        flake(m, "Body", f"flakeC{s}", (s * 2.9, y1 + 0.08, 4.6), "y", 1.3)
        flake(m, "Body", f"flakeS{s}", (s * (x0 + 0.08), 4.2, 4.6), "x", 1.6)
        flake(m, "Body", f"flakeT{s}", (s * (x0 + 0.08), -1.7, 4.4), "x", 1.5)
    # Poitrail de plumes, qui sort du paquet
    m.box("Body__breast", size=(5.2, 2.6, 4.8), at=(0, y0 - 0.5, 5.8), role="downLight", chamfer=1.0)
    m.box("Body__breastLow", size=(4.4, 2.2, 1.8), at=(0, y0 - 0.3, 3.5), role="cream", chamfer=0.6)
    for k, (x, z) in enumerate(((-1.5, 5.0), (0, 4.6), (1.5, 5.0), (-0.8, 6.2), (0.8, 6.2))):
        m.box(f"Body__scale{k}", size=(1.2, 0.4, 0.9), at=(x, y0 - 1.85, z), role="cream", chamfer=0.18)

    # Couvercle, un peu plus large que la boîte
    m.box("Lid__top", size=(x0 * 2 + 1.0, ly + 1.0, 1.7), at=(0, cy, z1 + 0.85), role="paper", chamfer=0.3)
    m.box("Lid__bandX", size=(x0 * 2 + 1.3, 1.7, 1.95), at=(0, cy, z1 + 0.85), role="ribbon", chamfer=0.3)
    m.box("Lid__bandY", size=(1.7, ly + 1.3, 1.9), at=(0, cy, z1 + 0.85), role="ribbon", chamfer=0.3)
    top = z1 + 1.8
    for s, side in ((1, "L"), (-1, "R")):
        # Nœud : deux grandes boucles creuses, deux petites derrière, deux bouts
        a, b, c = (s * 0.5, cy, top + 0.5), (s * 3.3, cy, top + 2.6), (s * 3.7, cy, top + 0.7)
        for k, (p, q) in enumerate(((a, b), (b, c), (c, a))):
            m.beam(f"Lid__loop{side}{k}", start=p, end=q, role="ribbon" if k != 1 else "ribbonDark", width=0.55, depth=1.9, chamfer=0.14)
        m.beam(f"Lid__end{side}", start=(s * 0.3, cy - 0.7, top + 0.35), end=(s * 2.5, cy - 3.3, top + 0.25), role="ribbon", width=1.3, depth=0.4, chamfer=0.1)
        m.beam(f"Lid__rear{side}", start=(s * 0.3, cy + 0.6, top + 0.4), end=(s * 1.9, cy + 2.6, top + 1.9), role="ribbonDark", width=1.4, depth=0.5, chamfer=0.12)
    m.box("Lid__knot", size=(1.5, 1.9, 1.5), at=(0, cy, top + 0.65), role="ribbonDark", chamfer=0.4)

    # Cou en S, bague de plumes sombres, tête basse et bec solide
    m.beam("Neck__low", start=(0, y0 + 0.3, 7.0), end=(0, -6.4, 9.6), role="down", width=3.3, depth=3.3, taper=0.85, chamfer=0.7)
    m.beam("Neck__high", start=(0, -6.0, 8.9), end=(0, -6.0, 14.4), role="down", width=2.7, depth=2.7, taper=0.95, chamfer=0.6)
    m.box("Neck__ring", size=(3.1, 3.1, 0.7), at=(0, -6.0, 12.2), role="cream", chamfer=0.4)
    m.box("Neck__string", size=(3.3, 3.3, 0.4), at=(0, -6.05, 10.5), role="string", chamfer=0.3)
    m.box("Tag__card", size=(2.2, 0.3, 1.7), at=(0, -7.8, 9.2), role="card", chamfer=0.1)
    m.box("Tag__tip", size=(1.2, 0.3, 0.7), at=(0, -7.8, 10.2), role="card", chamfer=0.1)
    m.box("Tag__seal", size=(0.9, 0.2, 0.9), at=(0, -7.98, 9.2), role="seal", chamfer=0.2, rot=(0, 45, 0))
    m.box("Head__skull", size=(4.4, 4.4, 3.8), at=(0, -6.4, 15.8), role="down", chamfer=1.0)
    m.box("Head__cap", size=(2.6, 3.4, 0.6), at=(0, -6.2, 17.75), role="downDark", chamfer=0.2)
    m.box("Head__mask", size=(3.6, 0.8, 1.6), at=(0, -8.45, 14.95), role="cream", chamfer=0.25)
    m.beam("Head__beak", start=(0, -8.4, 15.2), end=(0, -11.6, 14.6), role="beak", width=2.2, depth=1.3, taper=0.65, chamfer=0.25)
    m.box("Head__nail", size=(1.1, 0.7, 0.8), at=(0, -11.55, 14.5), role="beakDark", chamfer=0.2)
    m.box("Head__maw", size=(1.5, 2.4, 0.3), at=(0, -9.8, 14.25), role="maw")
    m.beam("Jaw__beak", start=(0, -8.4, 13.9), end=(0, -11.1, 13.75), role="beakDark", width=1.8, depth=0.7, taper=0.7, chamfer=0.15)
    m.beam("Jaw__tongue", start=(0, -8.6, 14.25), end=(0, -10.6, 14.15), role="maw", width=0.8, depth=0.3)
    eyes(m, 1.25, -8.6, 16.3, w=1.0, h=1.3)  # noqa: F821
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__brow{side}", size=(1.7, 0.6, 0.55), at=(s * 1.3, -8.75, 17.2), role="brow", chamfer=0.12, rot=(0, -s * 20, 0))
        m.box(f"Head__nostril{side}", size=(0.3, 0.6, 0.25), at=(s * 0.75, -9.4, 15.55), role="beakDark")
        # Aile repliée sur le flanc : épaule, deux rangs de couvertures, quatre longues rémiges
        W = f"Wing{side}"
        m.box(f"{W}__shoulder", size=(1.3, 3.0, 3.4), at=(s * 4.9, -1.9, 7.2), role="down", chamfer=0.5)
        m.box(f"{W}__cover", size=(1.1, 3.8, 2.8), at=(s * 4.85, 0.4, 7.3), role="downLight", chamfer=0.4)
        m.box(f"{W}__edge", size=(1.2, 3.4, 0.5), at=(s * 4.9, 0.4, 6.0), role="cream", chamfer=0.15)
        for k, (z, ey, ez) in enumerate(((8.1, 7.6, 8.9), (7.3, 7.0, 7.5), (6.5, 6.1, 6.2), (5.8, 5.0, 5.1))):
            m.beam(f"{W}__feather{k}", start=(s * (4.95 - k * 0.05), 0.6, z), end=(s * (4.95 - k * 0.08), ey, ez), role=("downDark", "down")[k % 2], width=0.8, depth=1.5, taper=0.6, chamfer=0.15)
        # Pattes palmées
        L = f"LegF{side}"
        m.box(f"{L}__thigh", size=(2.0, 2.0, 1.2), at=(s * 2.0, 0.9, 2.8), role="down", chamfer=0.35)
        m.box(f"{L}__shin", size=(0.9, 0.9, 2.2), at=(s * 2.0, 0.9, 1.4), role="beak", chamfer=0.18)
        m.box(f"{L}__web", size=(2.1, 2.1, 0.4), at=(s * 2.0, -0.4, 0.2), role="beak", chamfer=0.12)
        for k, dx in enumerate((-0.85, 0, 0.85)):
            m.beam(f"{L}__toe{k}", start=(s * 2.0 + dx * 0.4, 0.9, 0.3), end=(s * 2.0 + dx * 1.2, -2.0 - (0.3 if dx == 0 else 0), 0.24), role="beakDark", width=0.55, depth=0.48, chamfer=0.1)
    # Queue en éventail
    for k, x in enumerate((-1.8, 1.8, -0.9, 0.9, 0)):
        m.beam(f"Tail__feather{k}", start=(x * 0.5, 5.6, 6.4), end=(x * 1.3, 8.4 + (0.5 if k == 4 else 0), 7.7 + 0.12 * k), role=("downDark", "downDark", "down", "down", "downDark")[k], width=1.5, depth=0.55, chamfer=0.12)
        m.box(f"Tail__tip{k}", size=(1.55, 0.8, 0.6), at=(x * 1.3, 8.3 + (0.5 if k == 4 else 0), 7.65 + 0.12 * k), role="cream", chamfer=0.12, rot=(25, 0, 0))
    # L'oison, caché dans la boîte
    gy = cy + 0.2
    m.box("Gosling__body", size=(3.2, 2.8, 2.0), at=(0, gy, 5.1), role="chickDark", chamfer=0.6)
    m.box("Gosling__head", size=(3.4, 3.0, 2.7), at=(0, gy - 0.1, 7.2), role="chick", chamfer=0.7)
    m.beam("Gosling__beak", start=(0, gy - 1.5, 6.9), end=(0, gy - 2.5, 6.8), role="beak", width=1.1, depth=0.6, taper=0.7, chamfer=0.12)
    m.beam("Gosling__tuft", start=(0, gy, 8.4), end=(0, gy + 0.5, 9.1), role="chickDark", width=0.6, depth=0.5, taper=0.4)
    for s, side in ((1, "L"), (-1, "R")):
        m.box(f"Gosling__eye{side}", size=(0.7, 0.35, 0.9), at=(s * 0.95, gy - 1.6, 7.5), role="ink", chamfer=0.1)
        m.box(f"Gosling__shine{side}", size=(0.3, 0.2, 0.3), at=(s * 0.95 - 0.15, gy - 1.76, 7.75), role="white")
    return m


# Pelage roux, ventre crème ; habit bleu nuit à brandebourgs dorés, culotte ivoire, bottes et shako noirs
SQUIRREL = dict(
    fur=fur("#C2622E"), furDark=fur("#8C3F20"), furLight=fur("#E48A48"), cream=fur("#FFE6C4"), coat=fur("#2C4C9E"), coatDark=fur("#1F3474"),
    ivory=fur("#F2E6D0"), black=fur("#4B4560"), blackDark=flat("#221E2A"), gold=flat("#FFC63A"), goldDark=flat("#C98412"), red=flat("#E0263E"), redDark=flat("#9C1230"),
    tooth=flat("#FFFDF2"), gum=flat("#5A1420"), nose=flat("#3A1E1E"), brow=flat("#4A2014"), nut=fur("#B98A54"), nutDark=flat("#7C5630"), iris=flat("#5BD46A"),
)


def nutcracker_squirrel():
    # Écureuil casse-noisette : un petit soldat raide comme du bois. Shako à plumet, habit bleu à brandebourgs, épaulettes ;
    # énorme mâchoire carrée à articulation dorée (Jaw), deux rangées de dents en blocs. Il tient une noix en deux moitiés
    # (NutL, NutR) qu'il lance et broie. Derrière lui, une queue en panache plus grande que lui (Tail, puis Tail2)
    m = new("NutcrackerSquirrel", **SQUIRREL)  # noqa: F821
    m.box("Body__coat", size=(6.0, 4.6, 5.0), at=(0, 0, 6.6), role="coat", chamfer=0.7)
    m.box("Body__skirt", size=(6.5, 5.1, 1.5), at=(0, 0.05, 4.4), role="coatDark", chamfer=0.35)
    m.box("Body__belt", size=(6.25, 4.85, 0.8), at=(0, 0, 5.35), role="ivory", chamfer=0.25)
    m.box("Body__buckle", size=(1.5, 0.4, 1.1), at=(0, -2.5, 5.35), role="gold", chamfer=0.15)
    m.box("Body__plastron", size=(2.9, 0.4, 3.0), at=(0, -2.3, 7.4), role="red", chamfer=0.12)
    for k, z in enumerate((6.5, 7.5, 8.5)):
        m.box(f"Body__braid{k}", size=(3.8, 0.3, 0.36), at=(0, -2.5, z), role="gold", chamfer=0.08)
        for s in (1, -1):
            m.box(f"Body__button{k}{s}", size=(0.6, 0.4, 0.6), at=(s * 1.85, -2.55, z), role="goldDark", chamfer=0.15)
    m.box("Body__collar", size=(4.4, 4.0, 0.9), at=(0, 0, 9.3), role="red", chamfer=0.3)
    for s in (1, -1):
        m.beam(f"Body__tails{s}", start=(s * 1.6, 2.2, 5.0), end=(s * 1.9, 3.3, 2.3), role="coat", width=2.0, depth=0.6, chamfer=0.15)

    # Tête large, joues crème, moustaches de vieux soldat, dents en blocs
    m.box("Head__skull", size=(7.4, 5.8, 4.8), at=(0, -0.1, 12.6), role="fur", chamfer=1.2)
    m.box("Head__muzzle", size=(4.8, 1.8, 1.7), at=(0, -3.4, 11.7), role="cream", chamfer=0.45)
    m.box("Head__nose", size=(1.2, 0.7, 0.8), at=(0, -4.4, 12.4), role="nose", chamfer=0.2)
    m.box("Head__gum", size=(4.0, 1.4, 0.5), at=(0, -3.3, 10.75), role="gum")
    for k in range(4):
        x = (k - 1.5) * 0.98
        m.box(f"Head__tooth{k}", size=(0.88, 0.6, 1.0), at=(x, -4.0, 10.5), role="tooth", chamfer=0.1)
        m.box(f"Jaw__tooth{k}", size=(0.88, 0.6, 0.8), at=(x, -3.95, 9.65), role="tooth", chamfer=0.1)
    m.box("Jaw__block", size=(5.0, 3.6, 1.5), at=(0, -2.7, 8.75), role="cream", chamfer=0.3)
    m.box("Jaw__gum", size=(4.0, 2.6, 0.4), at=(0, -2.9, 9.5), role="gum")
    m.box("Jaw__beard", size=(2.8, 1.0, 1.7), at=(0, -4.3, 7.9), role="ivory", chamfer=0.3, taper=0.7)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Jaw__hinge{side}", size=(0.8, 2.0, 2.2), at=(s * 2.75, -1.7, 9.4), role="cream", chamfer=0.25)
        m.prism(f"Head__pin{side}", radius=0.8, height=0.7, at=(s * 3.55, -1.6, 10.6), role="gold", sides=8, rot=(0, 90, 0))
        m.box(f"Head__cheek{side}", size=(1.6, 1.6, 1.9), at=(s * 2.9, -2.4, 11.5), role="furLight", chamfer=0.5)
        m.beam(f"Head__stache{side}a", start=(s * 0.3, -4.45, 11.5), end=(s * 2.6, -4.1, 11.05), role="ivory", width=1.0, depth=0.9, chamfer=0.2)
        m.beam(f"Head__stache{side}b", start=(s * 2.4, -4.1, 11.0), end=(s * 3.9, -3.7, 12.3), role="ivory", width=0.8, depth=0.75, taper=0.4, chamfer=0.15)
        # Regard vert sous des sourcils de bois
        m.box(f"Head__eye{side}", size=(1.4, 0.4, 1.3), at=(s * 1.75, -3.0, 13.4), role="ink", chamfer=0.14)
        m.box(f"Head__iris{side}", size=(0.8, 0.25, 0.75), at=(s * 1.6, -3.16, 13.3), role="iris", chamfer=0.14)
        m.box(f"Head__shine{side}", size=(0.4, 0.16, 0.38), at=(s * 1.6 - 0.3, -3.3, 13.7), role="white")
        m.box(f"Head__brow{side}", size=(2.2, 0.7, 0.65), at=(s * 1.8, -3.1, 14.35), role="brow", chamfer=0.15, rot=(0, -s * 18, 0))
        # Oreilles à pinceau, de chaque côté du shako
        m.beam(f"Ear{side}__ear", start=(s * 3.0, 0.2, 14.2), end=(s * 4.3, 0.3, 17.0), role="fur", width=1.7, depth=1.0, taper=0.6, chamfer=0.25)
        m.beam(f"Ear{side}__in", start=(s * 3.2, -0.35, 14.6), end=(s * 4.1, -0.25, 16.4), role="cream", width=0.9, depth=0.35, taper=0.6)
        m.beam(f"Ear{side}__tuft", start=(s * 4.2, 0.3, 16.7), end=(s * 4.9, 0.5, 18.6), role="furDark", width=0.8, depth=0.7, taper=0.3, chamfer=0.1)
        # Bras pliés, épaulette dorée à franges, manchette rouge ; les mains tiennent la noix
        A = f"Arm{side}"
        m.box(f"{A}__pad", size=(2.2, 2.6, 0.7), at=(s * 3.6, -0.1, 9.0), role="gold", chamfer=0.25)
        for k, y in enumerate((-1.0, -0.1, 0.8)):
            m.box(f"{A}__fringe{k}", size=(0.5, 0.65, 0.9), at=(s * 4.55, y, 8.5), role="goldDark", chamfer=0.1)
        m.beam(f"{A}__upper", start=(s * 3.6, -0.1, 8.8), end=(s * 3.9, -0.9, 6.2), role="coat", width=1.7, depth=1.8, chamfer=0.35)
        m.beam(f"{A}__fore", start=(s * 3.9, -0.7, 6.3), end=(s * 2.5, -3.9, 6.6), role="coat", width=1.6, depth=1.6, chamfer=0.3)
        m.beam(f"{A}__cuff", start=(s * 2.95, -2.9, 6.5), end=(s * 2.55, -3.8, 6.6), role="red", width=1.9, depth=1.9, chamfer=0.25)
        m.box(f"{A}__paw", size=(1.5, 1.5, 1.4), at=(s * 1.95, -4.6, 6.7), role="furDark", chamfer=0.35)
        # La noix, en deux moitiés
        N = f"Nut{side}"
        m.box(f"{N}__shell", size=(1.25, 2.2, 2.2), at=(s * 0.63, -5.0, 7.1), role="nut", chamfer=0.55)
        m.box(f"{N}__seam", size=(0.22, 2.4, 2.4), at=(s * 0.11, -5.0, 7.1), role="nutDark", chamfer=0.09)
        # Jambes raides : culotte ivoire, haute botte à revers doré
        L = f"LegF{side}"
        m.box(f"{L}__thigh", size=(2.3, 2.6, 2.0), at=(s * 1.6, 0, 3.4), role="ivory", chamfer=0.35)
        m.box(f"{L}__boot", size=(2.2, 2.4, 2.4), at=(s * 1.6, 0, 1.5), role="black", chamfer=0.3)
        m.box(f"{L}__cuff", size=(2.5, 2.7, 0.5), at=(s * 1.6, 0, 2.7), role="gold", chamfer=0.15)
        m.box(f"{L}__toe", size=(2.3, 3.6, 1.1), at=(s * 1.6, -0.8, 0.55), role="black", chamfer=0.3)
    # Shako : tambour noir, visière, plaque et cordon dorés, plumet rouge
    m.box("Head__shako", size=(5.0, 4.8, 3.4), at=(0, 0, 16.4), role="black", chamfer=0.6)
    m.box("Head__shakoTop", size=(5.5, 5.3, 0.7), at=(0, 0, 18.2), role="coat", chamfer=0.25)
    m.box("Head__shakoBand", size=(5.3, 5.1, 0.7), at=(0, 0, 15.0), role="gold", chamfer=0.25)
    m.box("Head__visor", size=(4.6, 1.8, 0.45), at=(0, -2.9, 14.95), role="blackDark", chamfer=0.15, rot=(12, 0, 0))
    m.box("Head__plate", size=(1.8, 0.4, 1.8), at=(0, -2.5, 16.7), role="gold", chamfer=0.3, rot=(0, 45, 0))
    m.box("Head__plateIn", size=(0.9, 0.3, 0.9), at=(0, -2.72, 16.7), role="red", chamfer=0.15, rot=(0, 45, 0))
    m.box("Head__plumeCup", size=(1.1, 1.0, 0.8), at=(0, -2.1, 18.7), role="goldDark", chamfer=0.2)
    m.beam("Head__plumeA", start=(0, -2.1, 18.8), end=(0, -1.9, 21.2), role="red", width=1.7, depth=1.6, taper=1.15, chamfer=0.4)
    m.beam("Head__plumeB", start=(0, -1.9, 21.0), end=(0, -1.0, 22.6), role="ivory", width=1.7, depth=1.6, taper=0.5, chamfer=0.35)

    # Queue en panache : elle monte dans le dos, s'élargit et se recourbe vers l'arrière
    path = [(2.2, 4.0, 2.4), (5.4, 4.2, 4.6), (7.9, 7.6, 6.6), (7.9, 12.0, 7.8), (7.0, 16.4, 7.2), (8.6, 19.8, 5.6), (11.8, 20.4, 3.0)]
    for k in range(6):
        (ya, za, wa), (yb, zb, wb) = path[k], path[k + 1]
        piece = "Tail" if k < 3 else "Tail2"
        over = Vector((0, yb - ya, zb - za)).normalized() * 0.5
        a, b = Vector((0, ya, za)) - over, Vector((0, yb, zb)) + over
        m.beam(f"{piece}__plume{k}", start=tuple(a), end=tuple(b), role="fur", width=wa, depth=wa * 0.8, taper=max(min(wb / wa, 1.3), 0.5), chamfer=0.7)
        n = Vector((0, over.z, -over.y)).normalized()  # vers l'arrière
        w = (wa + wb) / 2
        m.beam(f"{piece}__stripe{k}", start=tuple(a + n * w * 0.36), end=tuple(b + n * w * 0.36), role="furDark", width=w * 0.45, depth=w * 0.2, chamfer=0.2)
        for s in (1, -1):
            for j, (u, e) in enumerate(((-0.2, 0.05), (0.22, -0.22)) if 0 < k < 5 else ()):
                # Mèches qui s'écartent, sur deux rangs
                p = (a + b) / 2 + Vector((s * w * 0.42, 0, 0)) + n * w * e + over * u * 6
                m.beam(f"{piece}__lock{k}{s}{j}", start=tuple(p - over * 2), end=tuple(p + over * 4.4 + Vector((s * 1.5, 0, 0)) + n * 0.5), role=("furLight", "fur")[j], width=1.3, depth=w * 0.34, taper=0.35, chamfer=0.22)
    m.box("Tail2__tip", size=(3.2, 2.2, 2.8), at=(0, 12.0, 20.4), role="cream", chamfer=0.45)
    return m


# Peau violet gris, socle de boule en noyer cerclé d'or, neige et village dessous, verre bleu pâle
GLOBE = dict(
    skin=fur("#7D6CA6"), skinDark=fur("#574A7C"), skinLight=fur("#A897CC"), claw=flat("#F2E6D0"), wood=fur("#7C4A2C"), woodDark=fur("#54301F"), woodLight=fur("#A46A3E"),
    gold=flat("#FFC63A"), goldDark=flat("#C98412"), snow=dict(color="#FBFDFF", noise=0.0, shade=0.03, studs=False), ice=flat("#A8DDF6"), beak=flat("#4A3C5E"), maw=flat("#6A1A30"),
    brick=flat("#C8443A"), timber=flat("#D99A54"), slate=flat("#4A5FA8"), door=flat("#5A3424"), fir=fur("#1F7A46"), firDark=fur("#145634"), firLight=fur("#3FA65A"),
    cap=flat("#C98A2A"), iris=flat("#6FE0FF"), glowA=flat("#FFC02E"), glass=flat("#BFE8FF"), white2=flat("#FFFFFF"),
)


def house(m, name, at, size, wall, turn=0, tower=False):
    # Une maison du village : murs, toit enneigé, porte, fenêtres allumées sur ses quatre faces
    x, y, z = at
    w, d, h = size
    r = math.radians(turn)
    put = lambda dx, dy, dz: (x + dx * math.cos(r) - dy * math.sin(r), y + dx * math.sin(r) + dy * math.cos(r), z + dz)  # noqa: E731
    m.box(f"Body__{name}Wall", size=(w, d, h), at=put(0, 0, h / 2), role=wall, chamfer=0.06, rot=(0, 0, turn))
    if tower:
        m.prism(f"Body__{name}Roof", radius=w * 0.82, height=w * 1.6, at=put(0, 0, h + w * 0.8), role="slate", sides=4, turn=45 + turn, taper=0.08)
        m.prism(f"Body__{name}Cap", radius=w * 0.5, height=w * 0.7, at=put(0, 0, h + w * 1.3), role="snow", sides=4, turn=45 + turn, taper=0.1)
    else:
        for s in (1, -1):
            m.beam(f"Body__{name}Roof{s}", start=put(s * w * 0.66, 0, h - 0.1), end=put(0, 0, h + w * 0.52), role="snow", width=d * 1.2 if turn % 180 == 0 else 0.4, depth=0.4 if turn % 180 == 0 else d * 1.2, chamfer=0.08)
        m.box(f"Body__{name}Gable", size=(w * 0.62, d * 0.96, w * 0.42), at=put(0, 0, h + w * 0.14), role=wall, rot=(0, 0, turn), taper=(0.35, 1))
    m.box(f"Body__{name}Door", size=(w * 0.26, d + 0.12, h * 0.5), at=put(0, 0, h * 0.25), role="door", rot=(0, 0, turn))
    for k, (dx, dz) in enumerate(((-0.3, 0.62), (0.3, 0.62))):
        m.box(f"BodyGlowA__{name}WinY{k}", size=(w * 0.22, d + 0.16, h * 0.28), at=put(dx * w, 0, dz * h), role="glowA", rot=(0, 0, turn))
        m.box(f"BodyGlowA__{name}WinX{k}", size=(w + 0.16, d * 0.22, h * 0.28), at=put(0, dx * d, dz * h), role="glowA", rot=(0, 0, turn))


def snowglobe_tortoise():
    # Tortue boule à neige : une ancêtre qui porte son village. La carapace est un socle de noyer cerclé d'or, plaques
    # sculptées et glaçons au bord, surmonté d'un dôme de verre (BodyGlowB, rendu transparent : voir GLASS). Dessous, un
    # village sous la neige, fenêtres allumées. Flake1 à Flake4 : la neige de la boule, qui tourbillonne quand elle s'ébroue
    m = new("SnowglobeTortoise", **GLOBE)  # noqa: F821
    m.box("Body__belly", size=(8.6, 10.0, 1.6), at=(0, 0, 3.5), role="skinDark", chamfer=0.5)
    m.prism("Body__under", radius=7.0, height=1.2, at=(0, 0, 4.4), role="woodDark", sides=12, turn=15, taper=1.08)
    m.prism("Body__base", radius=7.7, height=1.9, at=(0, 0, 5.8), role="wood", sides=12, turn=15, taper=0.95)
    m.prism("Body__ringLow", radius=7.85, height=0.45, at=(0, 0, 5.0), role="gold", sides=12, turn=15)
    m.prism("Body__ringTop", radius=7.35, height=0.6, at=(0, 0, 6.95), role="gold", sides=12, turn=15)
    for k in range(12):
        a = math.radians(k * 30)
        c, s = math.cos(a), math.sin(a)
        m.box(f"Body__scute{k}", size=(0.7, 2.5, 1.15), at=(c * 7.4, s * 7.4, 5.95), role="woodLight" if k % 2 else "woodDark", chamfer=0.25, rot=(0, 0, k * 30))
        if k % 2:
            m.box(f"Body__stud{k}", size=(0.4, 0.8, 0.8), at=(c * 7.8, s * 7.8, 5.95), role="goldDark", chamfer=0.2, rot=(0, 0, k * 30))
        if k not in (9,):
            for j, (da, ln) in enumerate(((-7, 1.3), (5, 0.8 + 0.5 * (k % 3)))):
                b = math.radians(k * 30 + da)
                m.beam(f"Body__icicle{k}{j}", start=(math.cos(b) * 7.3, math.sin(b) * 7.3, 4.95), end=(math.cos(b) * 7.3, math.sin(b) * 7.3, 4.8 - ln), role="ice", width=0.6, depth=0.6, taper=0.15, chamfer=0.08)
    # Le sol du village
    m.prism("Body__ground", radius=6.5, height=0.7, at=(0, 0, 7.3), role="snow", sides=12, turn=15)
    m.prism("Body__hill", radius=3.9, height=1.0, at=(0.4, 1.2, 8.0), role="snow", sides=10, taper=0.7)
    m.prism("Body__pond", radius=1.3, height=0.12, at=(-1.4, -3.9, 7.7), role="ice", sides=8)
    house(m, "church", (0.4, 1.6, 8.4), (1.9, 1.9, 3.0), "timber", tower=True)
    house(m, "nave", (2.3, 1.6, 8.0), (2.0, 2.2, 1.8), "timber")
    house(m, "red", (2.6, -2.6, 7.6), (2.3, 2.2, 1.8), "brick")
    house(m, "blue", (-3.5, -1.0, 7.6), (2.2, 2.4, 2.0), "slate")
    house(m, "small", (-2.4, 3.7, 7.6), (2.1, 2.0, 1.7), "brick")
    for k, (x, y, z, ln, w) in enumerate(((0.3, -2.4, 7.6, 3.2, 1.7), (4.7, 0.2, 7.6, 2.8, 1.5), (-1.7, 0.9, 8.3, 3.2, 1.6), (3.3, 3.9, 7.6, 3.0, 1.6), (0.4, 4.7, 7.6, 2.6, 1.4), (-4.7, 1.9, 7.6, 2.6, 1.4))):
        fir(m, "Body", f"tree{k}", (x, y, z), (0, 0, 1), ln, w)
    # Neige en suspension : quatre volées de flocons
    for n in range(4):
        for j in range(5):
            a = math.radians(n * 90 + j * 67)
            r = 1.6 + ((n * 3 + j * 2) % 5) * 0.75
            z = 10.4 + ((n + j * 2) % 5) * 0.62
            r = min(r, 5.2 - max(0, z - 10.5) * 0.75)
            m.box(f"Flake{n + 1}__bit{j}", size=(0.36, 0.36, 0.36), at=(math.cos(a) * r, math.sin(a) * r, z), role="white2", chamfer=0.1, rot=(20 * j, 30, 45))
    # Dôme de verre, en facettes
    for k, (z0, z1, a, b) in enumerate(((7.1, 9.4, 6.75, 7.0), (9.4, 11.7, 7.0, 6.2), (11.7, 13.7, 6.2, 4.4), (13.7, 14.9, 4.4, 2.0))):
        m.prism(f"BodyGlowB__glass{k}", radius=a, height=z1 - z0, at=(0, 0, (z0 + z1) / 2), role="glass", sides=12, turn=15, taper=b / a)
    m.prism("Body__finial", radius=2.2, height=0.45, at=(0, 0, 15.0), role="gold", sides=12, turn=15, taper=0.8)
    m.prism("Body__snowcap", radius=1.7, height=0.7, at=(0, 0, 15.5), role="snow", sides=8, taper=0.6)
    # Cou plissé, grosse tête d'ancêtre : bec crochu, sourcils et barbe de neige, yeux de glace
    m.beam("Head__neck", start=(0, -5.4, 4.4), end=(0, -9.4, 6.0), role="skin", width=3.8, depth=3.6, taper=0.95, chamfer=0.7)
    for k, (y, z) in enumerate(((-7.5, 5.2), (-8.6, 5.65))):
        m.box(f"Head__fold{k}", size=(4.1, 0.6, 3.8), at=(0, y, z), role="skinDark", chamfer=0.5, rot=(-22, 0, 0))
    m.box("Head__skull", size=(5.6, 5.0, 4.4), at=(0, -11.2, 7.4), role="skin", chamfer=1.1)
    m.box("Head__plate", size=(3.6, 3.6, 0.7), at=(0, -11.0, 9.6), role="skinDark", chamfer=0.25)
    m.box("Head__plateTop", size=(1.8, 1.8, 0.5), at=(0, -11.0, 10.0), role="skinLight", chamfer=0.2)
    m.box("Head__snout", size=(4.2, 1.9, 2.0), at=(0, -14.0, 7.0), role="skinLight", chamfer=0.55)
    m.beam("Head__hook", start=(0, -14.7, 7.4), end=(0, -15.5, 5.6), role="beak", width=2.0, depth=1.2, taper=0.45, chamfer=0.2)
    m.box("Head__maw", size=(3.0, 3.0, 0.3), at=(0, -13.0, 5.75), role="maw")
    m.box("Jaw__jaw", size=(3.8, 4.4, 1.0), at=(0, -12.4, 5.1), role="skinDark", chamfer=0.35)
    m.beam("Jaw__beard", start=(0, -13.8, 4.9), end=(0, -14.3, 2.5), role="snow", width=2.4, depth=1.0, taper=0.35, chamfer=0.25)
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Jaw__beard{side}", start=(s * 1.4, -13.2, 4.9), end=(s * 1.7, -13.6, 3.3), role="snow", width=1.2, depth=0.9, taper=0.4, chamfer=0.2)
        m.box(f"Head__nostril{side}", size=(0.4, 0.3, 0.35), at=(s * 1.35, -15.0, 7.4), role="skinDark")
        m.box(f"Head__eye{side}", size=(1.4, 0.4, 1.3), at=(s * 1.75, -13.7, 8.3), role="ink", chamfer=0.14)
        m.box(f"Head__iris{side}", size=(0.85, 0.25, 0.8), at=(s * 1.6, -13.87, 8.2), role="iris", chamfer=0.14)
        m.box(f"Head__pupil{side}", size=(0.36, 0.2, 0.6), at=(s * 1.55, -13.98, 8.2), role="ink")
        m.box(f"Head__shine{side}", size=(0.32, 0.16, 0.32), at=(s * 1.6 - 0.3, -14.02, 8.55), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.7, -13.9, 8.9), end=(s * 3.5, -13.5, 9.9), role="snow", width=1.0, depth=1.0, taper=0.6, chamfer=0.2)
        m.beam(f"Head__browTip{side}", start=(s * 3.3, -13.5, 9.8), end=(s * 4.2, -13.0, 8.9), role="snow", width=0.6, depth=0.6, taper=0.4, chamfer=0.1)
        # Pattes d'éléphant à trois griffes, une plaque de bois ferrée d'or sur le devant
        for leg, y in (("F", -4.6), ("B", 4.6)):
            L = f"Leg{leg}{side}"
            m.box(f"{L}__main", size=(3.4, 3.4, 4.4), at=(s * 5.0, y, 2.2), role="skin", chamfer=0.7)
            m.box(f"{L}__foot", size=(3.8, 3.9, 1.3), at=(s * 5.0, y - 0.1, 0.65), role="skinDark", chamfer=0.4)
            m.box(f"{L}__plate", size=(2.2, 0.6, 1.7), at=(s * 5.0, y - 1.65, 2.8), role="skinLight", chamfer=0.25)
            for k in (-1, 0, 1):
                m.box(f"{L}__claw{k + 1}", size=(0.85, 0.8, 0.8), at=(s * 5.0 + k * 1.1, y - 2.05, 0.4), role="claw", chamfer=0.2)
    m.beam("Tail__tail", start=(0, 5.4, 3.7), end=(0, 9.4, 2.4), role="skin", width=2.0, depth=1.6, taper=0.4, chamfer=0.35)
    m.box("Tail__snow", size=(1.2, 1.4, 0.4), at=(0, 6.9, 4.05), role="snow", chamfer=0.12, rot=(-18, 0, 0))
    return m


# Robe de minuit, presque noire et bleutée (le yack et l'élan sont bruns), harnais rouge, cloches de bronze doré
CHIME = dict(
    hide=fur("#353C5E"), hideDark=fur("#252A45"), hideLight=fur("#4D5782"), wool=fur("#5F6A9A"), muzzle=fur("#CDBBB4"), muzzleDark=fur("#A08C88"),
    maw=flat("#6E1626"), tooth=flat("#FFF6E2"), nose=flat("#2A1A22"), brow=flat("#171B30"), horn=flat("#F1E2C4"), hornTip=flat("#4A3A3A"), hoof=flat("#1B1E30"),
    red=fur("#C81E34"), redDark=fur("#8E1228"), gold=flat("#FFC63A"), goldDark=flat("#C98412"), goldLight=flat("#FFE28A"), wood=fur("#7A4A2C"), woodDark=fur("#55301C"),
    snow=fur("#F7FAFF"), flake=flat("#FFC63A"), steam=flat("#FFFFFF"), ember=flat("#FFA21F"), star=flat("#FFD84A"),
)


def chime(m, piece, name, at, r, h, ribbon=False):
    # Une cloche qui pend : `at` est son attache. Anneau, épaule, robe, lèvre évasée, battant qui dépasse
    x, y, z = at
    m.box(f"{piece}__{name}Loop", size=(r * 0.5, r * 0.34, h * 0.2), at=(x, y, z - h * 0.06), role="goldDark", chamfer=0.08)
    for k, (z0, z1, a, b, role) in enumerate(((0.12, 0.3, 0.42, 0.68, "gold"), (0.3, 0.74, 0.68, 0.8, "gold"), (0.74, 0.93, 0.8, 1.05, "goldLight"), (0.93, 1.0, 1.08, 1.08, "goldDark"))):
        m.prism(f"{piece}__{name}{k}", radius=r * b, height=h * (z1 - z0), at=(x, y, z - h * (z0 + z1) / 2), role=role, sides=8, turn=22.5, taper=a / b)
    m.prism(f"{piece}__{name}Band", radius=r * 0.8, height=h * 0.07, at=(x, y, z - h * 0.5), role="goldDark", sides=8, turn=22.5)
    m.box(f"{piece}__{name}Clapper", size=(r * 0.5,) * 3, at=(x, y, z - h * 1.04), role="hoof", chamfer=r * 0.12)
    if ribbon:
        for k, e in enumerate((1, -1)):
            m.box(f"{piece}__{name}Bow{k}", size=(r * 0.85, r * 0.45, r * 0.6), at=(x + e * r * 0.5, y - r * 0.35, z - h * 0.1), role="red", chamfer=0.1, rot=(0, e * 24, 0))


def chime_ox():
    # Bœuf-carillon : le taureau de minuit qui porte le clocher. Une masse de muscles, tête basse, cornes énormes cerclées
    # d'or, anneau au mufle, regard de braise. Sur son dos, un petit clocher de bois au toit enneigé, une étoile qui luit au
    # sommet et trois cloches qui se balancent (Bell1 à Bell3, du grave à l'aigu) ; une cloche pend à chaque corne (ChimeL,
    # ChimeR). Puff1 et Puff2 : la vapeur de ses naseaux, cachée dans le mufle
    m = new("ChimeOx", **CHIME)  # noqa: F821
    m.box("Body__barrel", size=(7.4, 10.0, 6.0), at=(0, 1.8, 7.4), role="hide", chamfer=1.5)
    m.box("Body__shoulders", size=(9.0, 5.8, 7.6), at=(0, -2.2, 8.4), role="hide", chamfer=1.8)
    m.box("Body__hump", size=(6.6, 5.0, 2.6), at=(0, -2.4, 12.0), role="hideLight", chamfer=1.0)
    m.box("Body__breast", size=(6.4, 2.6, 5.2), at=(0, -5.0, 6.8), role="hideLight", chamfer=1.0)
    m.box("Body__rump", size=(7.8, 3.6, 6.0), at=(0, 5.8, 7.4), role="hideDark", chamfer=1.4)
    m.box("Body__under", size=(5.4, 9.0, 1.2), at=(0, 1.4, 4.4), role="hideDark", chamfer=0.4)
    # Laine frisée de la bosse et du poitrail
    for k, (x, y, z, w) in enumerate(((-2.0, -4.3, 12.3, 1.9), (0, -4.7, 12.7, 2.1), (2.0, -4.3, 12.3, 1.9), (-1.1, -2.8, 13.3, 1.9), (1.1, -2.8, 13.3, 1.9), (-1.9, -6.1, 5.0, 1.8), (0, -6.4, 4.4, 2.0), (1.9, -6.1, 5.0, 1.8))):
        m.box(f"Body__curl{k}", size=(w, w * 0.9, w * 0.8), at=(x, y, z), role="wool", chamfer=0.45, rot=(12, 0, 20 if k % 2 else -20))

    # Harnais : collier rouge clouté d'or autour des épaules, sangle du ventre, tapis à franges sous le clocher
    m.box("Body__collar", size=(9.35, 1.5, 7.9), at=(0, -3.6, 8.4), role="red", chamfer=1.75)
    m.box("Body__collarTop", size=(7.0, 1.5, 3.0), at=(0, -3.6, 12.15), role="red", chamfer=1.0)
    m.box("Body__girth", size=(7.75, 1.2, 6.3), at=(0, 2.6, 7.4), role="redDark", chamfer=1.5)
    m.box("Body__rug", size=(7.9, 6.0, 1.0), at=(0, 3.0, 10.4), role="red", chamfer=0.3)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Body__rugSide{side}", size=(0.5, 5.8, 3.0), at=(s * 3.95, 3.0, 9.0), role="red", chamfer=0.15)
        m.box(f"Body__rugEdge{side}", size=(0.65, 6.0, 0.6), at=(s * 3.98, 3.0, 7.5), role="gold", chamfer=0.12)
        for k in range(5):
            m.box(f"Body__fringe{side}{k}", size=(0.4, 0.7, 0.9), at=(s * 3.98, 0.7 + k * 1.15, 6.9), role="goldDark", chamfer=0.12)
        flake(m, "Body", f"flake{side}", (s * 4.25, 3.0, 9.1), "x", 2.0)
        # Grelots du collier, de l'épaule au poitrail
        for k, (x, z) in enumerate(((4.75, 10.2), (4.8, 8.2), (4.6, 6.2), (3.4, 4.9))):
            m.box(f"Body__jingle{side}{k}", size=(1.0, 1.0, 1.0), at=(s * x, -3.7, z), role="gold", chamfer=0.32)
            m.box(f"Body__slot{side}{k}", size=(0.75, 0.3, 0.2), at=(s * x, -4.15, z - 0.12), role="hoof")

    # Clocher : quatre poteaux, poutre, toit à deux pentes sous la neige, étoile
    for side, s in (("L", 1), ("R", -1)):
        for k, y in enumerate((1.0, 5.0)):
            m.box(f"Body__post{side}{k}", size=(0.9, 0.9, 6.0), at=(s * 3.5, y, 13.4), role="wood", chamfer=0.15)
            m.box(f"Body__cap{side}{k}", size=(1.15, 1.15, 0.5), at=(s * 3.5, y, 11.2), role="gold", chamfer=0.12)
            m.beam(f"Body__brace{side}{k}", start=(s * 3.4, y, 14.4), end=(s * 2.1, y, 15.9), role="woodDark", width=0.5, depth=0.5)
        m.box(f"Body__sill{side}", size=(0.8, 4.9, 0.7), at=(s * 3.5, 3.0, 11.3), role="woodDark", chamfer=0.15)
        m.box(f"Body__plate{side}", size=(0.9, 5.4, 0.8), at=(s * 3.5, 3.0, 16.2), role="woodDark", chamfer=0.15)
        m.box(f"Body__roof{side}", size=(5.4, 6.4, 0.7), at=(s * 2.25, 3.0, 17.7), role="red", chamfer=0.15, rot=(0, s * 32, 0))
        m.box(f"Body__roofSnow{side}", size=(4.4, 5.9, 0.6), at=(s * 1.95, 3.0, 18.4), role="snow", chamfer=0.22, rot=(0, s * 32, 0))
        for k, (y, h) in enumerate(((0.35, 1.2), (1.9, 0.8), (3.4, 1.4), (5.2, 0.9))):
            m.box(f"Body__icicle{side}{k}", size=(0.5, 0.6, h), at=(s * 4.3, y, 16.5 - h / 2), role="snow", chamfer=0.14)
    m.box("Body__beam", size=(7.0, 0.9, 0.9), at=(0, 3.0, 16.3), role="woodDark", chamfer=0.15)
    for k, y in enumerate((0.5, 5.5)):
        m.box(f"Body__gable{k}", size=(6.4, 0.5, 0.7), at=(0, y, 16.4), role="wood", chamfer=0.12)
        m.box(f"Body__king{k}", size=(0.8, 0.5, 2.2), at=(0, y, 17.6), role="wood", chamfer=0.12)
        m.box(f"Body__rose{k}", size=(1.5, 0.4, 1.5), at=(0, y + (-0.25 if k == 0 else 0.25), 17.4), role="gold", chamfer=0.4, rot=(0, 45, 0))
    m.box("Body__ridge", size=(1.0, 6.6, 0.7), at=(0, 3.0, 19.3), role="snow", chamfer=0.25)
    m.box("Body__stem", size=(0.6, 0.6, 1.7), at=(0, 3.0, 20.1), role="goldDark", chamfer=0.12)
    m.box("BodyGlowB__core", size=(1.1, 0.7, 1.1), at=(0, 3.0, 21.3), role="star", chamfer=0.25)
    for k in range(5):
        t = math.radians(90 + 72 * k)
        m.beam(f"BodyGlowB__ray{k}", start=(math.cos(t) * 0.2, 3.0, 21.3 + math.sin(t) * 0.2), end=(math.cos(t) * 1.6, 3.0, 21.3 + math.sin(t) * 1.6), role="star", width=1.0, depth=0.6, taper=0.12)
    chime(m, "Bell1", "big", (0, 3.0, 16.0), 1.75, 4.0)
    chime(m, "Bell2", "mid", (2.35, 3.0, 16.0), 1.05, 2.6)
    chime(m, "Bell3", "low", (-2.35, 3.0, 16.0), 1.05, 2.6)

    # Encolure, tête basse et large
    m.beam("Head__neck", start=(0, -4.2, 9.2), end=(0, -8.0, 9.4), role="hide", width=6.0, depth=6.0, taper=0.85, chamfer=1.1)
    m.box("Head__skull", size=(5.4, 4.4, 5.0), at=(0, -9.0, 9.6), role="hide", chamfer=1.0)
    m.beam("Head__bridge", start=(0, -10.2, 8.9), end=(0, -13.0, 8.0), role="hideLight", width=3.6, depth=2.6, taper=1.0, chamfer=0.6)
    m.box("Head__muzzle", size=(4.8, 3.0, 3.4), at=(0, -13.4, 7.6), role="muzzle", chamfer=0.9)
    m.box("Head__throat", size=(4.2, 4.6, 2.6), at=(0, -9.6, 6.9), role="hideDark", chamfer=0.6)
    m.box("Head__maw", size=(3.0, 3.0, 0.5), at=(0, -12.4, 5.95), role="maw")
    m.box("Jaw__bone", size=(3.6, 4.8, 1.1), at=(0, -11.7, 5.4), role="hideDark", chamfer=0.35)
    m.box("Jaw__lip", size=(3.7, 1.4, 1.1), at=(0, -13.8, 5.5), role="muzzleDark", chamfer=0.35)
    for k, x in enumerate((-1.05, -0.35, 0.35, 1.05)):
        m.box(f"Jaw__tooth{k}", size=(0.6, 0.4, 0.6), at=(x, -14.05, 6.1), role="tooth", chamfer=0.1)
    # Frisure entre les cornes, plaque de front dorée
    for k, (x, y, z) in enumerate(((-1.3, -10.2, 12.0), (0, -10.6, 12.3), (1.3, -10.2, 12.0), (-0.6, -11.1, 11.3), (0.6, -11.1, 11.3))):
        m.box(f"Head__curl{k}", size=(1.6, 1.6, 1.5), at=(x, y, z), role="wool", chamfer=0.4, rot=(10, 0, 18 if k % 2 else -18))
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__nostril{side}", size=(1.1, 0.35, 0.95), at=(s * 1.3, -14.85, 8.0), role="nose", chamfer=0.22, rot=(0, s * 18, 0))
        m.box(f"Head__socket{side}", size=(2.2, 0.5, 1.8), at=(s * 1.8, -11.15, 10.15), role="brow", chamfer=0.25)
        m.box(f"HeadGlowA__iris{side}", size=(1.7, 0.35, 1.3), at=(s * 1.8, -11.4, 10.15), role="ember", chamfer=0.18)
        m.box(f"Head__pupil{side}", size=(0.55, 0.25, 1.15), at=(s * 1.6, -11.55, 10.15), role="ink", chamfer=0.08)
        m.box(f"Head__shine{side}", size=(0.28, 0.14, 0.28), at=(s * 1.6 - 0.32, -11.64, 10.5), role="white")
        m.beam(f"Head__brow{side}", start=(s * 0.5, -11.5, 10.85), end=(s * 3.0, -11.0, 11.9), role="hideDark", width=1.1, depth=1.1, chamfer=0.25)
        m.box(f"Head__cheek{side}", size=(1.2, 2.6, 2.8), at=(s * 2.6, -9.6, 7.8), role="hideDark", chamfer=0.4)
        # Oreilles sous les cornes
        m.beam(f"Ear{side}__ear", start=(s * 2.4, -8.0, 10.4), end=(s * 5.3, -7.4, 9.4), role="hide", width=1.9, depth=0.9, taper=0.5, chamfer=0.2)
        m.beam(f"Ear{side}__in", start=(s * 2.9, -8.45, 10.2), end=(s * 4.7, -8.0, 9.55), role="muzzleDark", width=1.1, depth=0.4, taper=0.5)
        # Cornes : larges à la base, elles partent de côté puis se relèvent vers l'avant
        pts = [(2.0, -8.9, 11.4), (4.6, -9.0, 12.2), (6.7, -9.9, 13.2), (7.7, -11.4, 15.0), (7.4, -13.0, 17.0)]
        wide = (2.3, 2.0, 1.6, 1.15, 0.3)
        for k in range(4):
            a, b = ((s * q[0], q[1], q[2]) for q in pts[k : k + 2])
            m.beam(f"Head__horn{side}{k}", start=a, end=b, role="hornTip" if k == 3 else "horn", width=wide[k], depth=wide[k], taper=wide[k + 1] / wide[k], chamfer=wide[k] * 0.22)
        for k, (i, u) in enumerate(((0, 0.35), (1, 0.45), (2, 0.6))):
            a, b = Vector(pts[i]), Vector(pts[i + 1])
            c, d = a + (b - a) * u, a + (b - a) * (u + 0.2)
            w = (wide[i] + (wide[i + 1] - wide[i]) * u) * 1.16
            m.beam(f"Head__band{side}{k}", start=(s * c.x, c.y, c.z), end=(s * d.x, d.y, d.z), role="gold", width=w, depth=w, chamfer=w * 0.22)
        chime(m, f"Chime{side}", "horn", (s * 6.0, -9.6, 12.2), 1.0, 2.3, ribbon=True)
        # Vapeur des naseaux, cachée dans le mufle
        n = 1 if s > 0 else 2
        m.box(f"Puff{n}__clump", size=(1.4, 1.4, 1.3), at=(s * 1.1, -13.4, 7.6), role="steam", chamfer=0.35)
        m.box(f"Puff{n}__crumb", size=(0.9, 0.9, 0.9), at=(s * 1.5, -13.0, 8.2), role="steam", chamfer=0.22)
        # Pattes courtes et épaisses, fanon de laine, sabot ferré d'or
        for leg, y in (("F", -2.6), ("B", 5.6)):
            L = f"Leg{leg}{side}"
            m.box(f"{L}__thigh", size=(3.2, 3.6, 4.0), at=(s * 2.75, y, 5.2), role="hide" if leg == "F" else "hideDark", chamfer=0.8)
            m.box(f"{L}__shin", size=(2.3, 2.5, 3.0), at=(s * 2.75, y, 2.6), role="hideDark", chamfer=0.4)
            m.box(f"{L}__cuff", size=(2.8, 3.0, 1.2), at=(s * 2.75, y, 1.9), role="wool", chamfer=0.4)
            m.box(f"{L}__hoof", size=(2.7, 3.0, 1.1), at=(s * 2.75, y - 0.15, 0.65), role="hoof", chamfer=0.25)
            m.box(f"{L}__shoe", size=(2.85, 3.15, 0.35), at=(s * 2.75, y - 0.15, 0.18), role="gold", chamfer=0.08)
    # Anneau d'or au mufle
    ring = [(math.cos(math.radians(t)) * 1.0, -15.0, 6.4 + math.sin(math.radians(t)) * 1.0) for t in range(150, 391, 40)]
    for k, (a, b) in enumerate(zip(ring, ring[1:])):
        m.beam(f"Ring__arc{k}", start=a, end=b, role="gold", width=0.42, depth=0.42, chamfer=0.1)
    m.box("Ring__pin", size=(1.9, 0.6, 0.4), at=(0, -14.85, 6.9), role="goldDark", chamfer=0.1)
    # Queue en fouet, nœud rouge
    m.beam("Tail__rope", start=(0, 7.4, 9.0), end=(0, 9.0, 5.0), role="hideDark", width=0.8, depth=0.8, chamfer=0.18)
    m.box("Tail__bow", size=(1.7, 0.8, 0.8), at=(0, 8.9, 5.2), role="red", chamfer=0.2)
    m.beam("Tail__tuft", start=(0, 8.9, 5.1), end=(0, 9.4, 2.4), role="wool", width=1.6, depth=1.4, taper=0.4, chamfer=0.35)
    return m


BUILDERS = {
    "WreathRobin": wreath_robin, "ParcelGoose": parcel_goose, "NutcrackerSquirrel": nutcracker_squirrel, "SnowglobeTortoise": snowglobe_tortoise,
    "ChimeOx": chime_ox, "FirMoose": fir_moose,
}

# Pièces de verre : { Id: (pièce, transparence en jeu) }. Lu par tools/animals/atelier.py, qui les rend creuses et
# transparentes ; elles gardent leur couleur sous les mutations, comme les lumières
GLASS = {"SnowglobeTortoise": ("BodyGlowB", 0.72)}

PIVOTS = {
    "ParcelGoose": {
        "Body": (0, 1.1, 3.0), "Lid": (0, 6.0, 9.2), "Neck": (0, -3.6, 7.4), "Head": (0, -6.0, 14.2), "Jaw": (0, -8.3, 14.1), "Tag": (0, -7.7, 10.5),
        "Gosling": (0, 1.3, 5.0), "WingL": (4.5, -2.6, 8.0), "WingR": (-4.5, -2.6, 8.0), "Tail": (0, 5.4, 6.4), "LegFL": (2.0, 0.9, 3.0), "LegFR": (-2.0, 0.9, 3.0),
    },
    "NutcrackerSquirrel": {
        "Body": (0, 0, 4.2), "Head": (0, 0.2, 9.8), "Jaw": (0, -1.6, 10.4), "EarL": (3.0, 0.2, 14.2), "EarR": (-3.0, 0.2, 14.2), "ArmL": (3.4, -0.1, 8.8), "ArmR": (-3.4, -0.1, 8.8),
        "NutL": (0.6, -5.0, 7.1), "NutR": (-0.6, -5.0, 7.1), "Tail": (0, 2.2, 4.2), "Tail2": (0, 7.6, 11.6), "LegFL": (1.6, 0, 4.0), "LegFR": (-1.6, 0, 4.0),
    },
    "SnowglobeTortoise": {
        "Body": (0, 0, 3.6), "Head": (0, -5.6, 4.6), "Jaw": (0, -10.6, 5.6), "Tail": (0, 5.2, 3.6), "Flake1": (0, 0, 11), "Flake2": (0, 0, 11), "Flake3": (0, 0, 11), "Flake4": (0, 0, 11),
        "LegFL": (5.0, -4.6, 4.0), "LegFR": (-5.0, -4.6, 4.0), "LegBL": (5.0, 4.6, 4.0), "LegBR": (-5.0, 4.6, 4.0),
    },
    "WreathRobin": {
        "Body": (0, 0.3, 2.4), "Head": (0, -0.2, 8.6), "Jaw": (0, -3.6, 9.6), "Wreath": (0, -0.2, 8.0), "Bell": (0, -5.55, 7.55),
        "WingL": (4.0, -1.5, 7.0), "WingR": (-4.0, -1.5, 7.0), "Tail": (0, 4.0, 5.4), "LegFL": (1.6, 0.1, 2.2), "LegFR": (-1.6, 0.1, 2.2),
    },
    "ChimeOx": {
        "Body": (0, 1.6, 5.4), "Head": (0, -4.6, 9.4), "Jaw": (0, -9.6, 6.0), "Ring": (0, -14.9, 6.9), "EarL": (2.4, -8.0, 10.4), "EarR": (-2.4, -8.0, 10.4),
        "ChimeL": (6.0, -9.6, 12.4), "ChimeR": (-6.0, -9.6, 12.4), "Bell1": (0, 3.0, 16.2), "Bell2": (2.35, 3.0, 16.2), "Bell3": (-2.35, 3.0, 16.2),
        "Puff1": (1.1, -13.4, 7.6), "Puff2": (-1.1, -13.4, 7.6), "Tail": (0, 7.2, 9.2), "LegFL": (2.75, -2.6, 6.2), "LegFR": (-2.75, -2.6, 6.2),
        "LegBL": (2.75, 5.6, 6.2), "LegBR": (-2.75, 5.6, 6.2),
    },
    "FirMoose": {
        "Body": (0, 1.6, 7.0), "Head": (0, -3.2, 11.2), "Jaw": (0, -8.8, 10.9), "AntlerL": (1.3, -7.2, 15.6), "AntlerR": (-1.3, -7.2, 15.6),
        "EarL": (1.9, -6.6, 14.2), "EarR": (-1.9, -6.6, 14.2), "Tail": (0, 7.2, 10.4), "Snow1": (0, 0.6, 9.4), "Snow2": (0.7, 2.8, 9.2),
        "Snow3": (-0.7, 4.6, 9.0), "Snow4": (0, -1.6, 9.6), "LegFL": (2.2, -2.3, 7.4), "LegFR": (-2.2, -2.3, 7.4), "LegBL": (2.2, 5.4, 7.4),
        "LegBR": (-2.2, 5.4, 7.4),
    },
}

# Pièces tenues par une autre que le corps
PARENTS = {
    "ParcelGoose": {"Head": "Neck", "Jaw": "Head", "Tag": "Neck"},
    "NutcrackerSquirrel": {"Jaw": "Head", "EarL": "Head", "EarR": "Head", "Tail2": "Tail"},
    "SnowglobeTortoise": {"Jaw": "Head"},
    "WreathRobin": {"Jaw": "Head", "Bell": "Wreath"},
    "ChimeOx": {"Jaw": "Head", "Ring": "Head", "EarL": "Head", "EarR": "Head", "ChimeL": "Head", "ChimeR": "Head", "Puff1": "Head", "Puff2": "Head"},
    "FirMoose": {"Jaw": "Head", "AntlerL": "Head", "AntlerR": "Head", "EarL": "Head", "EarR": "Head"},
}

# Lumières réglées en jeu : le Neon de Studio change les teintes (lu par tools/animals/atelier.py, `export`)
NEON = {}
