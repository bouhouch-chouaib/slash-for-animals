import math
# Animaux du Récif (doc 05 §3), avec le kit commun tools/stud/animal_kit.py : voir son en-tête pour le lancer
# (remplacer meadow_animals.py par reef_animals.py). Chaque animal va dans
# ReplicatedStorage/Assets/Animals/<Id> ; son œuf en briques est dans reef_eggs.py (egg_kit.py). Ses
# animations sont dans Config/AnimalAnims.
# Un poisson du Récif nage : il flotte un peu au-dessus du sol (piste Root d'AnimalAnims), sans pattes.

CLOWNFISH = dict(
    orange=fur("#FF7A1C"), light=fur("#FFB24D"), band=fur("#FFFFFF"), edge=flat("#22203A"), blush=flat("#FF5A5A"),
    foot=fur("#B9479F"), stem=flat("#8A55E0"), stemLight=flat("#B583F5"), tip=flat("#4FF0DC"),
)

AXOLOTL = dict(
    pink=fur("#FF9CC2"), light=fur("#FFE1EA"), coral=flat("#E23A86"), coralLight=flat("#FF6FAE"), fin=flat("#A874F2"),
    freckle=flat("#EE6AA0"), blush=flat("#FF5F8E"), pearl=flat("#FFD94A"),
)

SEAHORSE = dict(
    mint=fur("#34D6A0"), ring=flat("#159C7C"), cream=fur("#FFF1B8"), coral=flat("#FF6F4F"), coralLight=flat("#FFA27A"),
    blush=flat("#FF7F7F"), gem=flat("#FF7BE5"),
)

TURTLE = dict(
    skin=fur("#5CCBEA"), patch=flat("#2C86B8"), cream=fur("#FFF0CF"), shell=fur("#8E3F7A"), rim=fur("#642A5C"),
    coral=flat("#FF7A4D"), coralLight=flat("#FFB08A"), blush=flat("#FF8FA6"), gold=flat("#FFDD55"),
)

OCTOPUS = dict(
    skin=fur("#7A52E8"), dark=flat("#4B2BB0"), night=flat("#2A1670"), cream=fur("#FFD3EC"), blush=flat("#FF86C8"),
    ring=flat("#45F2DC"), bronze=flat("#B8742C"), bronzeDark=flat("#7E4A1C"), lamp=flat("#FFC23D"),
)

MANTA = dict(
    night=fur("#233A9E"), dusk=fur("#5A5CE0"), rose=fur("#E58AE8"), cream=fur("#F4F1FF"), blush=flat("#FF8FC0"),
    star=flat("#FFCB45"), gill=flat("#B9B4E6"), comet=flat("#7F8CF2"),
)

HAMMERHEAD = dict(
    skin=fur("#43546E"), dark=fur("#27324A"), belly=fur("#C3CCD8"), scar=flat("#93A3BC"), maw=flat("#4A0F1C"), tooth=flat("#FBF6E6"),
    iron=flat("#767F8C"), ironDark=flat("#3C434F"), rust=flat("#A5532A"), wood=flat("#6E4A2C"), rope=flat("#C9A869"), rage=flat("#FF2438"),
)

LEVIATHAN = dict(
    skin=fur("#1E5560"), dark=fur("#174450"), scale=flat("#37969A"), bone=flat("#E6D3AC"), coral=fur("#F0432F"), tip=flat("#FF9A6B"),
    web=flat("#7A1F5C"), vein=flat("#B23A7E"), maw=flat("#3A0B1E"), tooth=flat("#FFF8E2"), abyss=flat("#14F060"),
)
# Ligne du corps, de la nuque au bout de la queue : (x, y, z, épaisseur). Il se dresse comme un cobra, puis ondule
LEVIATHAN_SPINE = (
    (0, -6.2, 25.4, 5.8), (0, -2.4, 24.8, 6.2), (0, 0.4, 21.4, 6.8), (0, 0.2, 17.0, 7.8), (0, -2.0, 12.6, 9.4), (0, -2.8, 8.4, 9.6),
    (0, 0.0, 4.9, 8.6), (0.8, 4.8, 4.2, 7.4), (2.6, 8.6, 7.0, 6.4), (3.8, 11.2, 10.4, 5.6), (3.2, 14.4, 10.4, 4.9), (0.8, 16.6, 7.0, 4.1),
    (-2.2, 18.0, 4.6, 3.3), (-4.6, 19.4, 5.6, 2.5),
)


def band(m, name, y, width, half, cut, thick, role):
    # Anneau plat qui fait le tour d'un bloc aux coins coupés : `half` = demi-largeur et demi-hauteur à suivre,
    # `cut` = taille des coins, `half[2]` = hauteur du centre
    hx, hz, cz = half
    pts = [(hx - cut, hz), (hx, hz - cut), (hx, cut - hz), (hx - cut, -hz), (cut - hx, -hz), (-hx, cut - hz), (-hx, hz - cut), (cut - hx, hz)]
    for i, (x0, z0) in enumerate(pts):
        x1, z1 = pts[(i + 1) % 8]
        long = math.hypot(x1 - x0, z1 - z0)
        m.box(f"{name}{i}", size=(long + thick * 0.8, width, thick), at=((x0 + x1) / 2, y, cz + (z0 + z1) / 2), role=role, rot=(0, -math.degrees(math.atan2(z1 - z0, x1 - x0)), 0))


def fin(m, name, at, blades, thick, role, edge, base=0.5, turn=0):
    # Nageoire pleine, en éventail : des lames étroites à la base, larges au bout, qui se recouvrent, avec un
    # liseré foncé au bout. `blades` = [(angle, longueur, largeur au bout)] ; angle dans un plan vertical, 0 = vers
    # le haut, -90 = vers l'arrière ; `turn` = ce plan tourné autour de la verticale (0 : dans l'axe du corps)
    for k, (a, long, wide) in enumerate(blades):
        t, u = math.radians(a), math.radians(turn)
        d = (math.sin(t) * math.sin(u), -math.sin(t) * math.cos(u), math.cos(t))
        rot, deep = (a, 0, turn), thick + (k % 2) * 0.12  # deux épaisseurs : deux lames ne se battent pas au même endroit
        m.box(f"{name}blade{k}", size=(deep, wide * base, long), at=tuple(at[n] + d[n] * long / 2 for n in range(3)), role=role, chamfer=0.14, taper=(1, 1 / base), rot=rot)
        m.box(f"{name}edge{k}", size=(deep * 0.92, wide * 0.97, 0.5), at=tuple(at[n] + d[n] * (long + 0.12) for n in range(3)), role=edge, chamfer=0.16, rot=rot)


def clownfish():
    # Poisson-clown (Épique) : petit poisson rond et dodu, orange vif, ventre plus clair, deux bandes blanches
    # bordées de bleu nuit (pas trois), sans pattes. Élément
    # fantastique : une anémone violette lui pousse sur la tête en houppe, ses bouts turquoise brillent
    m = new("Clownfish", **CLOWNFISH)
    cz = 4.3
    # Corps haut et arrondi, ventre clair, attache de la queue
    m.box("Body__main", size=(4.4, 5.2, 5.8), at=(0, 0.9, cz), role="orange", chamfer=1.5)
    m.box("Body__belly", size=(2.6, 4.4, 0.6), at=(0, 0.7, cz - 2.75), role="light", chamfer=0.25)
    m.box("Body__rear", size=(2.8, 2.4, 3.4), at=(0, 3.9, cz + 0.1), role="orange", chamfer=0.9)
    # Bandes blanches, chacune entre deux liserés (le kit coupe les coins à 0,72 fois `chamfer`)
    for n, (y, w, hx, hz, cut, z) in enumerate(((-0.75, 1.3, 2.28, 2.94, 1.08, cz), (4.0, 1.0, 1.44, 1.74, 0.6, cz + 0.1))):
        band(m, f"Body__edge{n}", y, w + 0.5, (hx, hz, z), cut, 0.22, "edge")
        band(m, f"Body__band{n}", y, w, (hx + 0.03, hz + 0.03, z), cut, 0.28, "band")
    # Nageoire du dos, couchée vers l'arrière, et petite nageoire sous la queue
    fin(m, "Body__dorsal", (0, 1.5, cz + 2.3), ((-22, 2.3, 2.0), (-48, 2.5, 1.9), (-72, 2.4, 1.5)), 0.5, "orange", "edge", base=0.7)
    fin(m, "Body__anal", (0, 2.2, cz - 2.1), ((-112, 1.9, 1.3), (-138, 1.6, 1.3)), 0.45, "orange", "edge", base=0.7)
    # Tête : museau rond, grands yeux devant, sourire, joues
    m.box("Head__main", size=(4.5, 3.4, 5.0), at=(0, -2.5, cz), role="orange", chamfer=1.5)
    # Petites lèvres rondes de poisson, la bouche en sourire entre les deux
    m.box("Head__lipTop", size=(1.35, 0.6, 0.4), at=(0, -4.35, cz - 0.82), role="light", chamfer=0.19)
    m.box("Head__lipLow", size=(1.15, 0.6, 0.42), at=(0, -4.32, cz - 1.42), role="light", chamfer=0.19)
    m.box("Head__mouth", size=(1.9, 0.5, 0.26), at=(0, -4.32, cz - 1.13), role="ink")
    eyes(m, 1.22, -4.2, cz + 0.65, 1.25, 1.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.28, 0.5, 0.62), at=(s * 0.98, -4.3, cz - 0.94), role="ink")
        m.box(f"Head__cheek{side}", size=(0.7, 0.4, 0.5), at=(s * 1.78, -3.72, cz - 0.62), role="blush", chamfer=0.12)
        # Nageoires des côtés, écartées vers l'arrière
        fin(m, f"Wing{side}__", (s * 2.1, 0.5, cz - 0.7), ((-62, 2.4, 1.6), (-92, 2.6, 1.7), (-122, 2.3, 1.5)), 0.42, "orange", "edge", turn=s * -52)
        # Deux palmes sous le ventre, RETIRÉES dans la place (DROPPED) : encore construites ici pour que les
        # textures déjà envoyées gardent leur découpe. À supprimer le jour où tout le poisson est renvoyé
        m.box(f"LegF{side}__leg", size=(1.1, 1.1, 1.3), at=(s * 1.15, 0.2, 1.0), role="orange", chamfer=0.3)
        for k, a in enumerate((-17, 17)):
            t = math.radians(a + s * 14)
            x0, y0, h = s * 1.15, 0.5, 0.5 + k * 0.08
            m.box(f"LegF{side}__palm{k}", size=(0.9, 2.2, h), at=(x0 + math.sin(t) * 1.1, y0 - math.cos(t) * 1.1, h / 2), role="orange", chamfer=0.16, axis="y", taper=(1.35, 1), rot=(0, 0, math.degrees(t)))
            m.box(f"LegF{side}__palmEdge{k}", size=(1.15, 0.45, h * 0.9), at=(x0 + math.sin(t) * 2.3, y0 - math.cos(t) * 2.3, h / 2), role="edge", chamfer=0.14, rot=(0, 0, math.degrees(t)))
    # Queue en éventail, debout
    fin(m, "Tail__", (0, 4.6, cz + 0.1), ((-48, 3.4, 2.0), (-76, 3.1, 1.8), (-104, 3.1, 1.8), (-132, 3.4, 2.0)), 0.5, "orange", "edge")
    # Anémone : un pied rond sur la tête et trois touffes de tentacules qui ondulent, bouts ronds lumineux
    top = cz + 2.5
    m.prism("Head__anemone", radius=1.55, height=0.8, at=(0, -2.3, top + 0.15), role="foot", sides=8, turn=22.5, taper=0.8)
    tufts = {
        "TuftM": [((0, -2.5), (0.25, -3.1, 2.1), (-0.1, -3.5, 3.0)), ((0.15, -2.0), (-0.35, -1.7, 2.5), (0.1, -1.3, 3.5)), ((0, -1.7), (0.4, -0.7, 1.7), (0.3, -0.1, 2.3))],
        "TuftL": [((0.7, -2.7), (1.4, -3.3, 1.6), (2.1, -3.5, 2.1)), ((0.9, -2.2), (1.7, -2.1, 2.0), (1.9, -2.0, 3.0)), ((0.7, -1.7), (1.4, -1.0, 1.5), (2.1, -0.7, 1.9))],
        "TuftR": [((-0.7, -2.7), (-1.5, -3.2, 1.8), (-1.8, -3.3, 2.7)), ((-0.9, -2.2), (-1.9, -2.2, 1.5), (-2.7, -2.1, 1.9)), ((-0.7, -1.7), (-1.3, -1.1, 1.9), (-1.6, -0.8, 2.8))],
    }
    for piece, stems in tufts.items():
        for k, ((x, y), mid, end) in enumerate(stems):
            a, b, c = (x, y, top + 0.3), (mid[0], mid[1], top + mid[2] * 0.62), (end[0], end[1], top + end[2] * 0.8)
            m.beam(f"{piece}__low{k}", start=a, end=b, role="stem", width=0.75, depth=0.75, chamfer=0.2)
            m.beam(f"{piece}__high{k}", start=b, end=c, role="stemLight", width=0.62, depth=0.62, chamfer=0.18)
            m.box(f"{piece}GlowA__tip{k}", size=(0.88, 0.88, 0.88), at=(c[0], c[1], c[2] + 0.18), role="tip", chamfer=0.3)
    return m


def axolotl():
    # Axolotl (Légendaire) : bas et long, grosse tête large et plate, sourire d'une joue à l'autre, petites pattes
    # écartées, longue queue plate bordée d'une nageoire violette. Élément fantastique : ses six branchies sont des
    # branches de corail rose vif, chacune finit par une perle dorée lumineuse
    m = new("Axolotl", **AXOLOTL)
    # Corps, ventre clair, attache de la queue
    m.box("Body__main", size=(4.4, 5.6, 3.5), at=(0, 1.3, 3.0), role="pink", chamfer=1.1)
    m.box("Body__belly", size=(3.0, 4.8, 0.5), at=(0, 1.1, 1.32), role="light", chamfer=0.2)
    m.box("Body__rear", size=(2.9, 2.0, 2.7), at=(0, 4.4, 2.95), role="pink", chamfer=0.8)
    # Nageoire du dos, en lames couchées, qui continue sur la queue
    for k, (y, h) in enumerate(((0.4, 0.7), (1.5, 1.15), (2.6, 1.5), (3.7, 1.7), (4.8, 1.75))):
        m.box(f"Body__fin{k}", size=(0.5 + (k % 2) * 0.1, 1.9, h + 0.8), at=(0, y, 4.3 + h / 2), role="fin", chamfer=0.3, rot=(-12, 0, 0))
    for k, (x, y, z) in enumerate(((2.2, 0.4, 3.5), (2.2, 1.7, 3.0), (2.2, 2.8, 3.7))):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__freckle{side}{k}", size=(0.14, 0.55, 0.55), at=(s * x, y, z), role="freckle", chamfer=0.05)
    # Tête : large, aplatie, dessous clair
    cz = 4.7
    m.box("Head__main", size=(7.2, 4.6, 4.5), at=(0, -3.4, cz), role="pink", chamfer=1.45)
    m.box("Head__chin", size=(4.9, 3.0, 0.7), at=(0, -3.4, cz - 2.1), role="light", chamfer=0.3)
    eyes(m, 1.8, -5.65, cz + 0.5, 1.3, 1.65)
    # Grand sourire : un trait, deux coins qui remontent
    m.box("Head__mouth", size=(2.0, 0.3, 0.26), at=(0, -5.72, cz - 1.12), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.75, 0.3, 0.26), at=(s * 1.2, -5.72, cz - 0.94), role="ink", rot=(0, -s * 38, 0))
        m.box(f"Head__cheek{side}", size=(0.8, 0.3, 0.5), at=(s * 2.25, -5.68, cz - 0.72), role="blush", chamfer=0.12)
        for k, (x, y, w) in enumerate(((1.3, -4.4, 0.6), (2.1, -3.5, 0.5), (1.0, -3.0, 0.45))):
            m.box(f"Head__freckle{side}{k}", size=(w, w, 0.14), at=(s * x, y, cz + 2.26), role="freckle", chamfer=0.05)
        # Branchies : trois branches par côté, du haut vers le bas, avec leurs rameaux
        for k, (z0, mid, end) in enumerate((
            (cz + 1.5, (4.1, -2.1, cz + 2.9), (5.0, -1.3, cz + 4.5)),
            (cz + 0.4, (4.9, -1.9, cz + 1.0), (6.5, -1.0, cz + 2.0)),
            (cz - 0.8, (4.8, -1.8, cz - 0.9), (6.3, -0.9, cz - 0.6)),
        )):
            a = (s * 3.0, -2.5, z0)
            b, c = (s * mid[0], mid[1], mid[2]), (s * end[0], end[1], end[2])
            m.beam(f"Gill{side}__low{k}", start=a, end=b, role="coral", width=0.95, depth=0.95, chamfer=0.25)
            m.beam(f"Gill{side}__high{k}", start=b, end=c, role="coral", width=0.75, depth=0.75, chamfer=0.2)
            m.box(f"Gill{side}GlowA__pearl{k}", size=(1.1, 1.1, 1.1), at=c, role="pearl", chamfer=0.36)
            # Rameaux, de part et d'autre de la branche, dans le plan de la face
            for n, (p, q, t, long) in enumerate(((a, b, 0.7, 1.25), (b, c, 0.15, 1.2), (b, c, 0.6, 0.95))):
                at = tuple(p[i] + (q[i] - p[i]) * t for i in range(3))
                dx, dz = q[0] - p[0], q[2] - p[2]
                d = math.hypot(dx, dz)
                for e, w in (("u", 1), ("d", -1)):
                    tip = (at[0] + (dx / d * 0.55 - w * dz / d * 0.85) * long, at[1] + 0.12, at[2] + (dz / d * 0.55 + w * dx / d * 0.85) * long)
                    m.beam(f"Gill{side}__twig{k}{n}{e}", start=at, end=tip, role="coralLight", width=0.46, depth=0.46, chamfer=0.12)
    # Pattes courtes, écartées, trois doigts ronds
    for leg, y, turn in (("F", -0.6, 18), ("B", 3.3, -8)):
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Leg{leg}{side}__leg", size=(1.5, 1.5, 2.1), at=(s * 2.1, y, 1.25), role="pink", chamfer=0.4)
            for k, a in enumerate((-32, 0, 32)):
                t = math.radians(a + s * turn)
                m.box(f"Leg{leg}{side}__toe{k}", size=(0.62, 1.2, 0.55), at=(s * 2.15 + math.sin(t) * 0.95, y - 0.1 - math.cos(t) * 0.95, 0.28), role="light", chamfer=0.18, rot=(0, 0, math.degrees(t)))
    # Queue en deux morceaux qui ondulent, plate, nageoire dessus et dessous
    for piece, y, long, w, h, drop in (("Tail", 5.9, 2.8, 1.7, 2.1, 0.0), ("TailTip", 8.2, 2.6, 1.1, 1.4, 0.15)):
        m.box(f"{piece}__main", size=(w, long, h), at=(0, y, 2.95 + drop), role="pink", chamfer=0.45)
    for k, (piece, y, up, low) in enumerate((("Tail", 5.8, 2.1, 1.0), ("Tail", 6.8, 2.0, 1.3), ("TailTip", 7.9, 1.7, 1.3), ("TailTip", 8.9, 1.3, 1.1))):
        m.box(f"{piece}__finUp{k}", size=(0.5 + (k % 2) * 0.1, 1.9, up), at=(0, y, 4.55 - k * 0.15), role="fin", chamfer=0.3, rot=(-12 - k * 3, 0, 0))
        m.box(f"{piece}__finLow{k}", size=(0.5 + (k % 2) * 0.1, 1.8, low), at=(0, y, 1.6 + k * 0.1), role="fin", chamfer=0.3, rot=(12, 0, 0))
    m.box("TailTip__finEnd", size=(0.55, 1.5, 2.1), at=(0, 9.75, 3.1), role="fin", chamfer=0.4)
    return m


def seahorse():
    # Hippocampe (Légendaire) : debout, sans pattes, il flotte et avance penché. Corps vert menthe cerclé d'anneaux,
    # plastron crème à plaques, museau en trompette, queue enroulée vers l'avant, crête et nageoires corail. Élément
    # fantastique : une couronne de corail d'où sortent cinq cristaux roses lumineux
    m = new("Seahorse", **SEAHORSE)
    # Torse bombé, bas du ventre plus fin, cou
    m.box("Body__chest", size=(4.2, 4.0, 4.4), at=(0, 0.2, 7.6), role="mint", chamfer=1.2)
    m.box("Body__low", size=(3.1, 3.0, 2.8), at=(0, 0.6, 5.0), role="mint", chamfer=0.85)
    m.box("Body__neck", size=(3.0, 2.9, 2.2), at=(0, 0.1, 10.0), role="mint", chamfer=0.7)
    # Anneaux, avec une petite bosse de chaque côté
    for k, (y, z, w, d) in enumerate(((0.6, 4.6, 3.2, 3.1), (0.4, 6.2, 3.9, 3.7), (0.2, 7.7, 4.2, 4.0), (0.2, 9.15, 3.7, 3.5))):
        m.prism(f"Body__ring{k}", radius=(w / 2 * 1.17, d / 2 * 1.17), height=0.45, at=(0, y, z), role="ring", sides=8, turn=22.5)
        for side, s in (("L", 1), ("R", -1)):
            m.box(f"Body__knob{side}{k}", size=(0.6, 0.7, 0.7), at=(s * w / 2 * 1.08, y, z), role="ring", chamfer=0.2)
    # Plastron : des plaques crème qui se recouvrent
    for k, (y, z, w, h) in enumerate(((-0.85, 4.75, 1.8, 1.0), (-1.2, 5.75, 2.2, 1.0), (-1.75, 6.85, 2.6, 1.1), (-1.85, 7.95, 2.7, 1.1), (-1.65, 9.0, 2.3, 1.0), (-1.35, 10.0, 1.9, 1.0))):
        m.box(f"Body__plate{k}", size=(w, 0.75, h - 0.08), at=(0, y, z), role="cream", chamfer=0.22)
    # Queue : elle descend puis s'enroule vers l'avant, de plus en plus fine
    spiral = [(0.8, 4.3), (1.2, 3.1), (1.15, 1.95), (0.5, 1.15), (-0.55, 0.75), (-1.65, 0.95), (-2.35, 1.75), (-2.2, 2.75), (-1.4, 3.15), (-0.8, 2.6)]
    for k in range(len(spiral) - 1):
        (y0, z0), (y1, z1) = spiral[k], spiral[k + 1]
        long = math.hypot(y1 - y0, z1 - z0)
        w = 2.3 - k * 0.18
        dy, dz = (y1 - y0) / long * 0.2, (z1 - z0) / long * 0.2
        piece = "Tail" if k < 3 else "TailTip"
        m.beam(f"{piece}__part{k}", start=(0, y0 - dy, z0 - dz), end=(0, y1 + dy, z1 + dz), role="mint", width=w, depth=w * 0.82, taper=0.94, chamfer=0.3)
        if k:
            m.box(f"{piece}__ring{k}", size=(w + 0.16, w * 0.82 + 0.16, 0.34), at=(0, y0, z0), role="ring", chamfer=0.1, rot=(math.degrees(math.atan2(-(y1 - y0), z1 - z0)), 0, 0))
    # Tête chibi, museau en trompette, joues
    hz = 12.9
    m.box("Head__main", size=(5.4, 4.4, 4.3), at=(0, -0.9, hz), role="mint", chamfer=1.0)
    m.box("Head__snout", size=(1.7, 2.2, 1.5), at=(0, -3.9, hz - 0.95), role="mint", chamfer=0.35)
    m.box("Head__lip", size=(2.15, 0.75, 1.95), at=(0, -5.1, hz - 0.95), role="cream", chamfer=0.45)
    m.box("Head__mouth", size=(0.95, 0.2, 0.7), at=(0, -5.5, hz - 0.95), role="ink", chamfer=0.08)
    eyes(m, 1.4, -3.05, hz + 0.45, 1.2, 1.6)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__cheek{side}", size=(0.7, 0.35, 0.5), at=(s * 1.65, -3.05, hz - 0.9), role="blush", chamfer=0.12)
        # Petites nageoires derrière les joues, qui battent vite
        fin(m, f"Wing{side}__", (s * 2.5, 0.3, hz - 0.4), ((-48, 2.0, 1.3), (-78, 2.3, 1.4), (-108, 2.0, 1.3)), 0.4, "coral", "coralLight", turn=s * -55)
    # Crête derrière la tête et le cou, nageoire du dos en éventail
    for k, (y, z, a, long) in enumerate(((1.2, hz + 1.2, -50, 1.5), (1.3, hz - 0.1, -72, 1.6), (1.25, hz - 1.4, -92, 1.5), (1.2, hz - 2.6, -104, 1.3))):
        t = math.radians(a)
        piece = "Head" if k < 3 else "Body"
        m.box(f"{piece}__crest{k}", size=(0.7, 1.2, long), at=(0, y - math.sin(t) * long / 2, z + math.cos(t) * long / 2), role="coral", chamfer=0.2, taper=(0.8, 0.5), rot=(a, 0, 0))
    fin(m, "Dorsal__", (0, 1.8, 7.3), ((-38, 2.7, 1.7), (-64, 3.2, 1.8), (-90, 3.2, 1.8), (-116, 2.7, 1.7)), 0.5, "coral", "coralLight")
    # Couronne : un socle de corail, cinq cristaux
    top = hz + 2.1
    m.prism("Head__crown", radius=1.75, height=0.75, at=(0, -0.7, top + 0.2), role="coral", sides=8, turn=22.5, taper=1.12)
    m.prism("HeadGlowA__gemM", radius=0.72, height=2.6, at=(0, -0.7, top + 1.75), role="gem", sides=6, taper=0.12)
    for k in range(4):
        t = math.radians(45 + 90 * k)
        x, y = math.cos(t) * 1.2, math.sin(t) * 1.2
        m.prism(f"HeadGlowA__gem{k}", radius=0.5, height=1.7, at=(x * 1.12, -0.7 + y * 1.12, top + 1.2), role="gem", sides=6, taper=0.12, rot=(-y * 13, x * 13, 0))
    return m


def turtle():
    # Tortue marine (Mythique) : grosse tortue qui nage, longues nageoires comme des ailes, peau turquoise tachée de
    # bleu, carapace prune. Élément fantastique : de la lumière dorée coule entre les plaques de sa carapace, où a
    # poussé un bout de récif ; au sommet, une coquille ouverte garde une grosse perle lumineuse
    m = new("SeaTurtle", **TURTLE)
    # Ventre, bord de la carapace, puis un dôme de lumière sous deux rangs de plaques
    m.prism("Body__belly", radius=5.0, height=1.0, at=(0, 0.6, 0.5), role="cream", sides=8, turn=22.5, taper=1.08)
    m.prism("Body__rim", radius=6.0, height=0.9, at=(0, 0.6, 1.4), role="rim", sides=8, turn=22.5, taper=0.97)
    m.prism("BodyGlowA__low", radius=5.35, height=1.9, at=(0, 0.6, 2.7), role="gold", sides=8, turn=22.5, taper=0.82)
    m.prism("BodyGlowA__high", radius=4.39, height=1.4, at=(0, 0.6, 4.3), role="gold", sides=8, turn=22.5, taper=0.55)
    for row, (z0, high, a, b) in enumerate(((1.75, 1.9, 5.35, 4.39), (3.6, 1.4, 4.39, 2.41))):
        flat_ = math.cos(math.radians(22.5))
        lean = math.degrees(math.atan2((a - b) * flat_, high))
        long = math.hypot((a - b) * flat_, high)
        for k in range(8):
            t = math.radians(45 * k)
            d = (a + b) / 2 * flat_ + 0.06
            side = 2 * a * math.sin(math.radians(22.5))
            m.box(f"Body__plate{row}{k}", size=(side - 0.45, 0.62, long - 0.28), at=(math.cos(t) * d, 0.6 + math.sin(t) * d, z0 + high / 2 + 0.05), role="shell", chamfer=0.2, taper=((b * 0.765 - 0.4) / (side - 0.45), 1), rot=(-lean, 0, 45 * k + 90))
    m.prism("Body__cap", radius=2.2, height=0.6, at=(0, 0.6, 5.05), role="shell", sides=8, turn=22.5, taper=0.88)
    # Coquille ouverte et sa perle
    m.prism("Body__clam", radius=1.35, height=0.8, at=(0, 0.3, 5.6), role="coral", sides=8, turn=22.5, taper=1.3)
    for k, a in enumerate((-64, -32, 0, 32, 64)):
        t = math.radians(a)
        m.box(f"Body__clamTop{k}", size=(1.15, 0.5 + (k % 2) * 0.1, 2.3), at=(math.sin(t) * 1.15, 1.75, 5.8 + math.cos(t) * 1.15), role="coral" if k % 2 == 0 else "coralLight", chamfer=0.2, taper=(1.35, 1), rot=(-16, a, 0))
    m.box("BodyGlowA__pearl", size=(1.75, 1.75, 1.75), at=(0, 0.35, 6.6), role="gold", chamfer=0.6)
    # Récif : des branches de corail sur les épaules et l'arrière de la carapace
    for n, (x, y, z, h) in enumerate(((3.0, -1.9, 3.8, 1.7), (-3.2, 2.6, 3.7, 1.9), (2.9, 3.4, 3.6, 1.4), (-3.1, -1.7, 3.8, 1.3))):
        s = 1 if x > 0 else -1
        a, b = (x, y, z), (x + s * 0.5, y, z + h)
        role = "coral" if n % 2 == 0 else "coralLight"
        m.beam(f"Body__reef{n}", start=a, end=b, role=role, width=0.65, depth=0.65, chamfer=0.16)
        for e, (dx, dz) in enumerate(((0.95, 0.8), (-0.8, 0.95))):
            at = (x + s * 0.28, y, z + h * 0.5 + e * 0.25)
            m.beam(f"Body__reefTwig{n}{e}", start=at, end=(at[0] + dx, y + 0.15, at[2] + dz), role=role, width=0.5, depth=0.5, chamfer=0.12)
    # Cou et grosse tête, bec crème, taches sur le crâne
    hz = 3.1
    m.box("Head__neck", size=(2.7, 3.0, 2.3), at=(0, -5.4, 2.0), role="skin", chamfer=0.7)
    m.box("Head__main", size=(5.2, 4.6, 4.5), at=(0, -8.0, hz), role="skin", chamfer=0.9)
    m.box("Head__beak", size=(2.3, 0.9, 1.35), at=(0, -10.4, hz - 1.0), role="cream", chamfer=0.35)
    m.box("Head__mouth", size=(1.6, 0.2, 0.24), at=(0, -10.82, hz - 1.15), role="ink")
    eyes(m, 1.2, -10.1, hz + 0.6, 1.15, 1.55)
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.24, 0.2, 0.42), at=(s * 0.78, -10.82, hz - 1.0), role="ink")
        m.box(f"Head__cheek{side}", size=(0.6, 0.3, 0.45), at=(s * 1.6, -10.2, hz - 0.65), role="blush", chamfer=0.1)
        for k, (x, y, w) in enumerate(((0.75, -8.9, 1.1), (1.0, -7.3, 1.3))):
            m.box(f"Head__patch{side}{k}", size=(w, w, 0.2), at=(s * x, y, hz + 2.24), role="patch", chamfer=0.08)
        for k, (y, z, w) in enumerate(((-8.4, hz + 0.3, 1.1), (-7.1, hz - 0.7, 0.9))):
            m.box(f"Head__side{side}{k}", size=(0.2, w, w), at=(s * 2.6, y, z), role="patch", chamfer=0.08)
        # Nageoires avant : longues, plates, pliées au coude vers l'arrière, taches sur le dessus
        a, b, c = (s * 3.9, -3.0, 1.3), (s * 7.2, -3.9, 1.2), (s * 10.0, -0.9, 0.9)
        m.beam(f"Wing{side}__arm", start=a, end=b, role="skin", width=0.95, depth=2.9, chamfer=0.32, roll=90)
        m.beam(f"Wing{side}__hand", start=(s * 6.6, -3.7, 1.2), end=c, role="skin", width=0.85, depth=2.7, taper=0.5, chamfer=0.3, roll=90)
        for k, (x, y, w) in enumerate(((4.9, -3.4, 1.1), (6.5, -3.5, 1.3), (7.9, -2.6, 1.1), (9.0, -1.7, 0.8))):
            m.box(f"Wing{side}__patch{k}", size=(w, w, 1.24 if k < 2 else 1.04), at=(s * x, y, 1.22 - k * 0.05), role="patch", chamfer=0.08, rot=(0, 0, s * (20 if k > 1 else -15)))
        # Nageoires arrière, courtes, et leur tache
        m.beam(f"Paddle{side}__main", start=(s * 2.9, 4.5, 1.0), end=(s * 5.3, 7.4, 0.7), role="skin", width=0.8, depth=2.1, taper=0.75, chamfer=0.3, roll=90)
        m.box(f"Paddle{side}__patch", size=(0.95, 0.95, 0.96), at=(s * 4.4, 6.3, 0.8), role="patch", chamfer=0.08, rot=(0, 0, s * -38))
    m.box("Tail__main", size=(1.2, 2.2, 0.9), at=(0, 6.7, 1.0), role="skin", chamfer=0.3, axis="y")
    return m


# Bras du Poulpe : côté gauche, de l'avant à l'arrière, en degrés depuis l'avant ; les droits sont le miroir
OCTOPUS_ARMS = (24, 68, 112, 156)
OCTOPUS_LAMP = ("L", 2)  # le bras qui tient la lanterne


def octopus():
    # Poulpe (Mythique) : grosse tête ronde violette posée sur huit bras dodus au bout enroulé, ventouses roses.
    # Élément fantastique : des anneaux turquoise lumineux sur la peau, et une vieille lanterne de bronze, trouvée
    # dans une épave, qu'il tient levée devant lui : il éclaire le fond de la mer
    m = new("Octopus", **OCTOPUS)

    def ring(name, at, rot, size=1.0):
        # Anneau : un disque sombre, l'anneau, un petit disque sombre au milieu. L'axe du disque est Z avant `rot`
        axis = {(90, 0, 0): (0, -1, 0), (-90, 0, 0): (0, 1, 0), (0, 90, 0): (1, 0, 0), (0, -90, 0): (-1, 0, 0), (0, 0, 0): (0, 0, 1)}[rot]
        for part, radius, role, out in ((f"Head__{name}Edge", 1.05, "night", 0.0), (f"HeadGlowA__{name}", 0.8, "ring", 0.08), (f"Head__{name}Core", 0.42, "night", 0.16)):
            m.prism(part, radius=radius * size, height=0.36, at=tuple(a + d * out for a, d in zip(at, axis)), role=role, sides=8, turn=22.5, rot=rot)

    # Jupe où s'attachent les bras, dessous crème
    m.prism("Body__under", radius=2.7, height=0.7, at=(0, 0, 1.3), role="cream", sides=8, turn=22.5, taper=1.15)
    m.prism("Body__skirt", radius=3.5, height=1.9, at=(0, 0, 2.5), role="skin", sides=8, turn=22.5, taper=0.74)
    # Tête : le visage en bas, le manteau bombé au-dessus, un peu en arrière
    m.box("Head__face", size=(6.9, 6.2, 4.4), at=(0, 0, 5.2), role="skin", chamfer=1.1)
    m.box("Head__brow", size=(6.96, 6.5, 3.4), at=(0, 0.5, 7.0), role="skin", chamfer=1.25)  # comble le creux entre les deux
    m.box("Head__mantle", size=(7.5, 7.2, 5.4), at=(0, 1.0, 8.8), role="skin", chamfer=1.7)
    m.box("Head__top", size=(5.0, 4.7, 1.1), at=(0, 1.2, 11.95), role="skin", chamfer=0.35, taper=0.66)
    eyes(m, 1.55, -3.05, 5.65, 1.4, 1.95)
    m.box("Head__mouth", size=(1.3, 0.24, 0.26), at=(0, -3.14, 4.2), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.26, 0.24, 0.4), at=(s * 0.65, -3.14, 4.35), role="ink")
        m.box(f"Head__cheek{side}", size=(0.6, 0.26, 0.45), at=(s * 2.1, -3.08, 4.4), role="blush", chamfer=0.1)
        # Siphon : un petit tuyau de chaque côté du cou
        m.beam(f"Head__siphon{side}", start=(s * 3.0, 1.0, 4.7), end=(s * 4.3, 1.4, 5.4), role="skin", width=1.2, depth=1.2, chamfer=0.3)
        m.beam(f"Head__siphonEnd{side}", start=(s * 4.0, 1.31, 5.24), end=(s * 4.5, 1.46, 5.5), role="dark", width=0.85, depth=0.85, chamfer=0.2)
        ring(f"side{side}", (s * 3.62, 0.8, 9.0), (0, s * 90, 0), 1.2)
        ring(f"front{side}", (s * 1.3, -2.47, 8.75 + (0.75 if s > 0 else 0)), (90, 0, 0), 1.0 if s > 0 else 0.8)
    ring("back", (0.6, 4.47, 9.0), (-90, 0, 0), 1.25)
    ring("top", (0, 1.2, 12.4), (0, 0, 0), 1.1)
    # Bras : une première moitié qui descend jusqu'au sol, une seconde (pièce Tip) qui file puis s'enroule vers le haut
    for side, s in (("L", 1), ("R", -1)):
        for n, angle in enumerate(OCTOPUS_ARMS, 1):
            t = math.radians(angle)
            dx, dy = s * math.sin(t), -math.cos(t)

            def at(r, z):
                return (dx * r, dy * r, z)

            arm, tip = f"Arm{n}{side}", f"Tip{n}{side}"
            if (side, n) == OCTOPUS_LAMP:
                # Bras à la lanterne : il monte sur le côté, sans cacher le visage, le bout fait crochet
                m.beam(f"{arm}__a", start=at(2.2, 2.3), end=at(5.2, 2.6), role="skin", width=2.0, depth=2.0, taper=0.86, chamfer=0.45)
                m.beam(f"{tip}__a", start=at(4.8, 2.4), end=at(6.0, 6.2), role="skin", width=1.7, depth=1.7, taper=0.8, chamfer=0.38)
                m.beam(f"{tip}__b", start=at(5.85, 5.9), end=at(7.6, 7.2), role="skin", width=1.35, depth=1.35, taper=0.8, chamfer=0.3)
                for k, (r, z) in enumerate(((5.9, 3.5), (6.25, 4.7))):
                    m.box(f"{tip}__sucker{k}", size=(0.6, 0.6, 0.6), at=at(r, z), role="cream", chamfer=0.18, rot=(0, 0, s * angle))
                x, y, _z = at(7.35, 0)
                m.box(f"{tip}__hook", size=(0.3, 0.3, 1.0), at=(x, y, 6.3), role="bronzeDark")
                m.prism(f"{tip}__roof", radius=1.25, height=0.7, at=(x, y, 5.6), role="bronze", sides=8, turn=22.5, taper=0.5)
                m.prism(f"{tip}GlowA__lamp", radius=0.92, height=1.5, at=(x, y, 4.5), role="lamp", sides=8, turn=22.5)
                for k in range(4):
                    a = math.radians(45 + 90 * k)
                    m.box(f"{tip}__bar{k}", size=(0.26, 0.26, 1.6), at=(x + math.cos(a) * 0.92, y + math.sin(a) * 0.92, 4.5), role="bronzeDark", rot=(0, 0, 45))
                m.prism(f"{tip}__base", radius=1.15, height=0.5, at=(x, y, 3.55), role="bronze", sides=8, turn=22.5, taper=0.85)
                continue
            m.beam(f"{arm}__a", start=at(2.1, 2.3), end=at(5.0, 1.05), role="skin", width=2.1, depth=2.1, taper=0.86, chamfer=0.45)
            m.box(f"{arm}__spot", size=(0.95, 0.95, 0.3), at=at(3.9, 2.45), role="ring", chamfer=0.12, rot=(0, 0, s * angle))
            m.beam(f"{tip}__a", start=at(4.6, 0.95), end=at(7.2, 0.86), role="skin", width=1.8, depth=1.7, taper=0.84, chamfer=0.38)
            m.beam(f"{tip}__b", start=at(6.9, 0.85), end=at(8.2, 2.2), role="skin", width=1.5, depth=1.5, taper=0.85, chamfer=0.3)
            m.beam(f"{tip}__c", start=at(8.2, 1.95), end=at(7.2, 3.0), role="skin", width=1.2, depth=1.2, taper=0.75, chamfer=0.25)
            for k, (r, z) in enumerate(((8.0, 1.0), (8.68, 1.95))):
                m.box(f"{tip}__sucker{k}", size=(0.55, 0.55, 0.55), at=at(r, z), role="cream", chamfer=0.16, rot=(0, 0, s * angle))
    return m


# Étoiles des ailes de la Raie manta : (distance au milieu, avant/arrière, taille), reliées dans l'ordre
MANTA_STARS = {
    "L": ((4.4, -2.0, 1.0), (5.5, 0.3, 1.5), (4.5, 2.6, 0.9), (6.6, 2.2, 1.1)),
    "R": ((4.3, 2.4, 1.0), (4.6, -0.6, 1.2), (6.0, -1.6, 0.9), (6.3, 1.2, 1.5)),
}


def manta():
    # Raie manta (Exotique) : immense, plate, ventre blanc, deux cornes souples devant la bouche. Élément fantastique :
    # elle porte le ciel de nuit sur son dos, du bleu nuit au rose de l'aube au bout des ailes, avec des constellations
    # lumineuses, et un croissant de lune brille au bout de sa queue
    m = new("MantaRay", **MANTA)

    def star(piece, name, x, y, z, size, lean=0):
        # Étoile posée à plat, quatre branches en pointe ; `lean` = ce que l'aile monte par stud vers l'extérieur
        for n, (dx, dy) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1))):
            long = size * (0.95 if dy else 0.75)
            m.beam(f"{piece}GlowA__{name}{n}", start=(x - dx * 0.1, y - dy * 0.1, z), end=(x + dx * long, y + dy * long, z + dx * long * lean), role="star", width=size * 0.5, depth=0.2, taper=(0.12, 0.8))

    # Corps : dos bombé, ventre blanc avec ses fentes, petite nageoire au départ de la queue
    m.box("Body__main", size=(7.0, 9.6, 3.2), at=(0, 0.6, 2.7), role="night", chamfer=1.0)
    m.box("Body__back", size=(4.8, 7.2, 1.1), at=(0, 0.8, 4.55), role="night", chamfer=0.5, taper=0.8)
    m.box("Body__belly", size=(5.6, 8.2, 1.0), at=(0, 0.3, 1.0), role="cream", chamfer=0.4)
    m.box("Body__fin", size=(0.8, 2.0, 1.5), at=(0, 4.0, 5.0), role="dusk", chamfer=0.25, taper=0.6, rot=(-20, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        for k in range(3):
            m.box(f"Body__gill{side}{k}", size=(1.5, 0.3, 0.16), at=(s * 1.5, -2.2 + k * 0.9, 0.48), role="gill", rot=(0, 0, s * 18))
    star("Body", "big", 0.5, -0.4, 5.14, 1.7)
    star("Body", "small", -1.0, 1.7, 5.14, 0.9)
    m.beam("BodyGlowA__line", start=(0.4, -0.2, 5.13), end=(-1.0, 1.7, 5.13), role="star", width=0.16, depth=0.12)
    # Tête large, bas du visage blanc, grand sourire ; cornes souples tournées vers l'avant
    m.box("Head__main", size=(6.8, 4.4, 4.6), at=(0, -5.2, 3.2), role="night", chamfer=1.0)
    m.box("Head__jaw", size=(5.4, 4.2, 1.7), at=(0, -5.35, 1.35), role="cream", chamfer=0.6)
    eyes(m, 1.6, -7.35, 4.05, 1.4, 1.85)
    m.box("Head__mouth", size=(1.3, 0.24, 0.26), at=(0, -7.42, 2.65), role="ink")
    for side, s in (("L", 1), ("R", -1)):
        m.box(f"Head__mouthEnd{side}", size=(0.26, 0.24, 0.42), at=(s * 0.65, -7.42, 2.82), role="ink")
        m.box(f"Head__cheek{side}", size=(0.65, 0.26, 0.45), at=(s * 2.0, -7.36, 2.75), role="blush", chamfer=0.1)
        m.box(f"Head__spot{side}", size=(0.85, 0.85, 0.24), at=(s * 1.35, -5.0, 5.5), role="comet", chamfer=0.1, rot=(0, 0, 45))
        m.beam(f"Lobe{side}__a", start=(s * 3.3, -5.6, 2.7), end=(s * 4.1, -8.3, 2.5), role="night", width=0.95, depth=1.9, taper=0.9, chamfer=0.3)
        m.beam(f"Lobe{side}__b", start=(s * 4.05, -7.9, 2.5), end=(s * 3.5, -9.7, 2.1), role="dusk", width=0.85, depth=1.65, taper=0.7, chamfer=0.28)
        # Aile : une moitié large contre le corps, puis le bout, tourné vers l'arrière ; dessous blanc, bord d'attaque clair
        m.beam(f"Wing{side}__main", start=(s * 2.6, 0.2, 2.8), end=(s * 8.0, 0.9, 3.1), role="night", width=1.8, depth=8.6, taper=0.66, chamfer=0.5, roll=90)
        m.beam(f"Wing{side}__under", start=(s * 2.8, 0.2, 2.1), end=(s * 8.0, 0.9, 2.62), role="cream", width=0.9, depth=7.2, taper=0.66, chamfer=0.3, roll=90)
        m.beam(f"Wing{side}__edge", start=(s * 2.9, -3.75, 2.9), end=(s * 7.9, -1.85, 3.1), role="dusk", width=1.0, depth=1.1, taper=0.85, chamfer=0.28)
        m.beam(f"WingTip{side}__main", start=(s * 7.5, 0.85, 3.1), end=(s * 10.6, 2.3, 3.25), role="dusk", width=1.2, depth=5.6, taper=0.55, chamfer=0.38, roll=90)
        m.beam(f"WingTip{side}__end", start=(s * 10.2, 2.1, 3.23), end=(s * 12.4, 4.0, 3.3), role="rose", width=0.85, depth=3.1, taper=0.4, chamfer=0.28, roll=90)
        m.beam(f"WingTip{side}__under", start=(s * 7.6, 0.85, 2.66), end=(s * 10.6, 2.3, 2.98), role="cream", width=0.55, depth=5.0, taper=0.55, chamfer=0.2, roll=90)

        def top(x):
            # Dessus de l'aile, à la distance x du milieu
            u = (x - 2.6) / 5.4
            return 2.8 + 0.3 * u + 0.9 * (1 - 0.34 * u) + 0.03

        stars = MANTA_STARS[side]
        for k, (x, y, w) in enumerate(stars):
            star(f"Wing{side}", f"star{k}", s * x, y, top(x), w, s * -0.0011)
            if k:
                x0, y0, _w = stars[k - 1]
                m.beam(f"Wing{side}GlowA__line{k}", start=(s * x0, y0, top(x0)), end=(s * x, y, top(x)), role="star", width=0.16, depth=0.12)
        star(f"WingTip{side}", "star", s * 9.0, 1.2 if s > 0 else 2.4, 3.7, 1.1)
    # Queue qui remonte, et son croissant de lune, dans l'ouverture duquel brille une étoile
    m.beam("Tail__main", start=(0, 4.8, 2.9), end=(0, 8.6, 3.5), role="night", width=1.2, depth=1.2, taper=0.7, chamfer=0.3)
    m.beam("TailTip__main", start=(0, 8.3, 3.4), end=(0, 10.0, 6.2), role="dusk", width=0.85, depth=0.85, taper=0.75, chamfer=0.22)
    ends = 19
    for k in range(ends):
        # Croissant : deux cercles décentrés, de plus en plus fin vers ses deux pointes, ouvert en haut à gauche
        a = math.radians(-195 + 245 * (k + 0.5) / ends + 12)
        fat = 0.14 + 1.15 * math.sin(math.pi * (k + 0.5) / ends)
        r = 1.95 - fat / 2
        m.box(f"TailTipGlowA__moon{k}", size=(0.58, 0.5 + fat * 0.35, fat), at=(math.cos(a) * r, 10.1, 8.0 + math.sin(a) * r), role="star", rot=(0, 90 - math.degrees(a), 0))
    return m


def hammerhead():
    # Requin-marteau (Exotique) : un prédateur, pas une peluche. Corps anguleux ardoise, dos noir, vraies dents, pas de
    # joues ni de sourire. Élément fantastique : c'est la terreur des épaves ; son marteau est blindé de plaques rivetées
    # arrachées à un navire, un vieux harpon reste planté dans son dos, une chaîne brisée pend à son flanc ; ses yeux
    # étroits et ses ouïes brûlent d'une lumière rouge
    m = new("Hammerhead", **HAMMERHEAD)

    # Corps en torpille, épaules hautes
    m.box("Body__main", size=(6.4, 8.8, 5.4), at=(0, -1.4, 4.6), role="skin", chamfer=1.4)
    m.box("Body__belly", size=(4.8, 8.0, 1.2), at=(0, -1.5, 2.0), role="belly", chamfer=0.45)
    m.box("Body__hump", size=(4.4, 6.6, 1.3), at=(0, -1.0, 7.45), role="dark", chamfer=0.55)
    m.beam("Body__rear", start=(0, 1.6, 4.7), end=(0, 7.4, 5.1), role="skin", width=5.5, depth=4.9, taper=0.56, chamfer=0.9)
    m.beam("Body__rearBack", start=(0, 2.0, 6.75), end=(0, 7.2, 6.25), role="dark", width=3.4, depth=0.9, taper=0.6, chamfer=0.3)
    # Aileron du dos, haut et tranchant
    m.beam("Dorsal__blade", start=(0, -0.9, 7.4), end=(0, 1.9, 12.0), role="dark", width=0.95, depth=4.6, taper=0.3, chamfer=0.22)
    for side, s in (("L", 1), ("R", -1)):
        # Ouïes : quatre fentes rouges
        for k in range(4):
            m.box(f"Body__gillEdge{side}{k}", size=(0.3, 0.62, 2.5 - k * 0.22), at=(s * 3.16, -4.2 + k * 0.95, 4.7), role="dark", rot=(-16, 0, 0))
            m.box(f"BodyGlowA__gill{side}{k}", size=(0.34, 0.24, 1.9 - k * 0.22), at=(s * 3.22, -4.2 + k * 0.95, 4.7), role="rage", rot=(-16, 0, 0))
        # Nageoires en lames, pointe noire
        m.beam(f"Wing{side}__main", start=(s * 2.4, -2.2, 3.1), end=(s * 6.6, 0.4, 1.7), role="skin", width=1.05, depth=3.9, taper=0.6, chamfer=0.3, roll=90)
        m.beam(f"Wing{side}__tip", start=(s * 6.3, 0.2, 1.8), end=(s * 8.9, 2.6, 0.9), role="dark", width=0.8, depth=2.5, taper=0.2, chamfer=0.2, roll=90)
        m.beam(f"Body__pelvic{side}", start=(s * 1.3, 4.6, 3.6), end=(s * 2.9, 6.3, 2.2), role="dark", width=0.6, depth=1.6, taper=0.35, chamfer=0.16, roll=90)
    # Trois griffures sur l'épaule gauche, une entaille à droite
    for k in range(3):
        m.box(f"Body__claw{k}", size=(0.2, 2.8 - k * 0.4, 0.28), at=(3.2, 1.0 + k * 0.25, 6.0 - k * 0.75), role="scar", rot=(26, 0, 0))
    m.box("Body__cut", size=(0.2, 2.4, 0.3), at=(-3.2, 1.3, 4.8), role="scar", rot=(-34, 0, 0))
    # Harpon planté dans le dos, un bout de corde au manche
    a, b = (-1.2, 2.2, 6.4), (-3.6, 5.6, 11.4)
    m.beam("Body__harpoon", start=a, end=b, role="wood", width=0.5, depth=0.5, chamfer=0.12)

    def along(t):
        return tuple(p + (q - p) * t for p, q in zip(a, b))

    m.beam("Body__harpoonIron", start=along(0.05), end=along(0.34), role="iron", width=0.78, depth=0.78, chamfer=0.18)
    for k, t in enumerate((0.72, 0.78, 0.84)):
        m.beam(f"Body__rope{k}", start=along(t), end=along(t + 0.045), role="rope", width=0.74, depth=0.74, chamfer=0.16)
    m.beam("Body__ropeEnd", start=along(0.8), end=(-3.5, 6.2, 7.9), role="rope", width=0.26, depth=0.26)
    # Chaîne : un tour derrière l'aileron, puis le bout cassé qui pend à gauche
    links = 20
    for k in range(links):
        t = 2 * math.pi * k / links
        m.box(f"Body__link{k}", size=(1.1, 0.8 if k % 2 else 0.42, 0.42 if k % 2 else 0.8), at=(math.cos(t) * 2.95, 3.55, 4.85 + math.sin(t) * 2.62), role="iron" if k % 2 else "ironDark", chamfer=0.12, rot=(0, 90 - math.degrees(t), 0))
    for k in range(4):
        m.box(f"Body__hang{k}", size=(0.42 if k % 2 else 0.75, 0.75 if k % 2 else 0.42, 0.95), at=(3.25 + k * 0.06, 3.6 + k * 0.1, 3.9 - k * 0.72), role="iron" if k % 2 else "ironDark", chamfer=0.12)
    # Tête : crâne, gueule sombre, et le marteau qui pointe un peu vers l'arrière
    m.box("Head__skull", size=(5.2, 5.6, 3.4), at=(0, -7.2, 5.5), role="skin", chamfer=0.8)
    m.box("Head__maw", size=(3.9, 4.6, 1.5), at=(0, -7.1, 3.5), role="maw")
    for side, s in (("L", 1), ("R", -1)):
        m.beam(f"Head__hammer{side}", start=(s * -0.3, -10.3, 5.9), end=(s * 7.4, -9.0, 5.9), role="skin", width=3.5, depth=2.5, taper=0.92, chamfer=0.55, roll=90)
        # Blindage : le bout du marteau et une bande, rivetés, une trace de rouille
        m.box(f"Head__plate{side}", size=(2.1, 4.0, 3.0), at=(s * 7.0, -9.05, 5.9), role="iron", chamfer=0.4, rot=(0, 0, s * 9.6))
        m.box(f"Head__band{side}", size=(0.8, 4.05, 2.95), at=(s * 2.35, -9.85, 5.9), role="ironDark", chamfer=0.25, rot=(0, 0, s * 9.6))
        m.box(f"Head__rust{side}", size=(1.1, 0.3, 0.7), at=(s * 7.3, -11.0, 5.1), role="rust", chamfer=0.1, rot=(0, 0, s * 9.6))
        for k, (x, z) in enumerate(((6.4, 6.8), (7.6, 6.8), (6.4, 5.0))):
            m.box(f"Head__rivet{side}{k}", size=(0.4, 0.3, 0.4), at=(s * x, -11.12 + (x - 6.4) * 0.17, z), role="ironDark", chamfer=0.1)
        for k, (x, y) in enumerate(((6.5, -10.2), (7.5, -10.0), (6.8, -8.2), (7.7, -8.1))):
            m.box(f"Head__rivetTop{side}{k}", size=(0.42, 0.42, 0.25), at=(s * x, y, 7.45), role="ironDark", chamfer=0.1)
        # Œil : une fente rouge sous une arcade en colère
        m.box(f"Head__socket{side}", size=(2.2, 0.34, 1.35), at=(s * 4.35, -11.18, 5.85), role="ink", chamfer=0.12, rot=(0, -s * 12, s * 9.6))
        m.box(f"HeadGlowA__eye{side}", size=(1.55, 0.36, 0.5), at=(s * 4.35, -11.26, 5.75), role="rage", rot=(0, -s * 12, s * 9.6))
        m.box(f"Head__brow{side}", size=(2.7, 0.9, 0.62), at=(s * 4.35, -11.2, 6.72), role="dark", chamfer=0.16, rot=(0, -s * 17, s * 9.6))
        # Dents du haut, sur les côtés
        for k in range(3):
            m.prism(f"Head__fang{side}{k}", radius=0.46, height=1.0, at=(s * 1.9, -8.6 + k * 1.15, 3.4), role="tooth", sides=4, taper=0.08, rot=(180, 0, 0))
            m.prism(f"Jaw__fang{side}{k}", radius=0.44, height=0.95, at=(s * 1.75, -8.1 + k * 1.15, 2.35), role="tooth", sides=4, taper=0.08)
    m.box("Head__scar", size=(0.3, 2.9, 0.2), at=(0.9, -8.3, 7.2), role="scar", rot=(0, 0, 28))
    for k, x in enumerate((-1.55, -0.78, 0, 0.78, 1.55)):
        big = 1.35 if abs(x) == 0.78 else 1.05
        m.prism(f"Head__tooth{k}", radius=0.5, height=big, at=(x, -9.45, 4.0 - big / 2), role="tooth", sides=4, taper=0.08, rot=(180, 0, 0))
    # Mâchoire du bas, ouverte
    m.box("Jaw__main", size=(4.3, 5.2, 1.1), at=(0, -6.9, 1.6), role="belly", chamfer=0.4, rot=(6, 0, 0))
    m.box("Jaw__gum", size=(3.5, 4.4, 0.3), at=(0, -6.9, 2.1), role="maw", rot=(6, 0, 0))
    for k, x in enumerate((-1.2, -0.4, 0.4, 1.2)):
        m.prism(f"Jaw__tooth{k}", radius=0.46, height=1.1, at=(x, -9.05, 2.15), role="tooth", sides=4, taper=0.08)
    # Queue : pédoncule, puis la grande faux
    m.beam("Tail__main", start=(0, 6.8, 5.1), end=(0, 11.0, 5.5), role="skin", width=2.8, depth=2.6, taper=0.6, chamfer=0.5)
    m.beam("Tail__fin", start=(0, 8.2, 6.0), end=(0, 9.8, 7.6), role="dark", width=0.6, depth=1.5, taper=0.35, chamfer=0.14)
    m.beam("TailTip__top", start=(0, 10.5, 5.2), end=(0, 14.2, 10.8), role="dark", width=0.95, depth=2.9, taper=0.28, chamfer=0.22)
    m.beam("TailTip__low", start=(0, 10.6, 5.8), end=(0, 13.0, 2.2), role="dark", width=0.85, depth=2.1, taper=0.28, chamfer=0.2)
    return m


def leviathan_line():
    # La ligne du corps, lissée : deux tronçons par point
    pts, out = LEVIATHAN_SPINE, []
    for k in range(len(pts) - 1):
        a, b, c, d = pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]
        for t in (0, 0.5):
            out.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - e) * t * t + (3 * q - p - 3 * r + e) * t**3) for p, q, r, e in zip(a, b, c, d)))
    return out + [pts[-1]]


def toward(p, v, n):
    # Le point à n studs de p dans la direction v
    size = math.sqrt(sum(c * c for c in v))
    return tuple(a + c / size * n for a, c in zip(p, v))


def veil(m, name, pivot, a, b, role, thick=0.3):
    # Voile tendu entre deux piques parties du même point : un triangle plein, de pivot au bord a-b
    from mathutils import Matrix

    pivot, a, b = Vector(pivot), Vector(a), Vector(b)  # noqa: F821
    mid = (a + b) / 2
    long = (mid - pivot).normalized()
    side = (b - a) - long * (b - a).dot(long)
    wide = side.length
    side.normalize()
    turn = Matrix((long.cross(side), long, side)).transposed().to_euler("XYZ")
    m.box(name, size=(thick, (mid - pivot).length, wide), at=tuple((pivot + mid) / 2), role=role, taper=0.06, axis="y", rot=tuple(math.degrees(c) for c in turn))


def branch(m, name, start, way, long, thick, forks):
    # Bois de corail : une tige et ses fourches, bouts clairs. `forks` : (où sur la tige, direction, longueur)
    end = toward(start, way, long)
    m.beam(f"{name}", start=start, end=end, role="coral", width=thick, depth=thick, taper=0.62, chamfer=thick * 0.22)
    m.beam(f"{name}Tip", start=toward(end, way, -0.3), end=toward(end, way, long * 0.28), role="tip", width=thick * 0.62, depth=thick * 0.62, taper=0.2, chamfer=0.08)
    for k, (at, v, n) in enumerate(forks):
        a = toward(start, way, long * at)
        b = toward(a, v, n)
        m.beam(f"{name}Fork{k}", start=a, end=b, role="coral", width=thick * 0.66, depth=thick * 0.66, taper=0.7, chamfer=0.14)
        m.beam(f"{name}ForkTip{k}", start=toward(b, v, -0.2), end=toward(b, v, n * 0.34), role="tip", width=thick * 0.46, depth=thick * 0.46, taper=0.2, chamfer=0.08)


def tubes(m, name, at, way, size=1.0):
    # Bouquet d'éponges en tube, la lumière des abysses au fond de chacune. `name` : « <Pièce>__… »
    piece, label = name.split("__")
    for k, (dx, dy, long, r) in enumerate(((0, 0, 2.4, 0.72), (1.0, 0.5, 1.7, 0.58), (-0.7, 0.9, 1.4, 0.52), (0.4, -1.0, 1.2, 0.48))):
        a = (at[0] + dx * size, at[1] + dy * size, at[2])
        v = (way[0] + dx * 0.25, way[1] + dy * 0.25, way[2])
        b = toward(a, v, long * size)
        m.beam(f"{name}{k}", start=a, end=b, role="web", width=r * 1.7 * size, depth=r * 1.7 * size, taper=1.2, chamfer=r * 0.45 * size)
        m.beam(f"{piece}GlowA__{label}{k}", start=toward(b, v, -0.2), end=toward(b, v, 0.1), role="abyss", width=r * 1.15 * size, depth=r * 1.15 * size)


class Grown:
    # Construit plus grand autour d'un point : la tête est dessinée à l'échelle 1, puis agrandie d'un bloc
    def __init__(self, m, pivot, k):
        self.m, self.pivot, self.k = m, pivot, k

    def at(self, p):
        return tuple(o + (c - o) * self.k for c, o in zip(p, self.pivot))

    def size(self, kw, *names):
        for name in names:
            if kw.get(name):
                kw[name] = tuple(c * self.k for c in kw[name]) if isinstance(kw[name], tuple) else kw[name] * self.k
        return kw

    def box(self, name, size, at, **kw):
        self.m.box(name, size=tuple(c * self.k for c in size), at=self.at(at), **self.size(kw, "chamfer"))

    def prism(self, name, at, **kw):
        self.m.prism(name, at=self.at(at), **self.size(kw, "radius", "height"))

    def beam(self, name, start, end, **kw):
        self.m.beam(name, start=self.at(start), end=self.at(end), **self.size(kw, "width", "depth", "chamfer"))


def leviathan():
    # Léviathan de corail (Éthéré) : le roi du Récif, un serpent des abysses si vieux que le corail a poussé sur lui.
    # Dressé comme un cobra, torse énorme, grosse tête couronnée de bois de corail, large collerette et grandes
    # nageoires voilées de pourpre. Élément fantastique : la lumière verte des grands fonds brûle en lui ; on la voit
    # entre ses côtes, au fond de sa gueule, dans ses quatre yeux, sur ses flancs et au bout de ses piques
    m = new("CoralLeviathan", **LEVIATHAN)
    line = leviathan_line()
    last = len(line) - 1

    def piece(k):
        return "Neck" if k < 8 else "Body" if k < 15 else "Tail" if k < 20 else "TailTip"

    for k in range(last):
        a, b = line[k], line[k + 1]
        wide = (a[3] + b[3]) / 2
        size = math.dist(a[:3], b[:3])
        t = [(q - p) / size for p, q in zip(a[:3], b[:3])]
        flat_size = math.hypot(t[1], t[2]) or 1
        under = (0, t[2] / flat_size, -t[1] / flat_size)  # vers le ventre

        def at(along, out, side=0.0, a=a, t=t, under=under):
            return tuple(a[n] + t[n] * along + under[n] * out + (side if n == 0 else 0) for n in range(3))

        p = piece(k)
        m.beam(f"{p}__seg{k}", start=at(-0.35, 0), end=at(size + 0.35, 0), role="skin" if k % 2 else "dark", width=wide * (1.0 if k % 2 else 0.95), depth=wide * (0.96 if k % 2 else 0.91), chamfer=wide * 0.2)
        # Ventre : la lumière, et par-dessus des côtes d'os en chevron qui la laissent passer
        if k < 21:
            m.beam(f"{p}GlowA__seam{k}", start=at(-0.1, wide * 0.44), end=at(size + 0.1, wide * 0.44), role="abyss", width=wide * 0.5, depth=0.6)
            for side, s in (("L", 1), ("R", -1)):
                m.beam(f"{p}__rib{side}{k}", start=at(size * 0.86, wide * 0.53, -s * wide * 0.03), end=at(size * 0.42, wide * 0.45, s * wide * 0.46), role="bone", width=max(size * 0.6, 1.1), depth=1.15, taper=0.72, chamfer=0.22, roll=90)
        for side, s in (("L", 1), ("R", -1)):
            # Flancs : deux rangs d'écailles en pointe qui se recouvrent, un éclat de lumière entre les deux
            for row, (out, deep) in enumerate(((-0.27, 0.25), (0.15, 0.25))):
                m.beam(f"{p}__scale{side}{row}{k}", start=at(-0.1, wide * out, s * wide * 0.47), end=at(size * 1.1, wide * out, s * (wide * 0.5 + 0.22)), role="scale", width=0.4, depth=wide * deep, taper=0.42)
            if k % 2 == 0 and 2 <= k < 24:
                m.beam(f"{p}GlowA__rune{side}{k}", start=at(size * 0.1, -wide * 0.06, s * wide * 0.485), end=at(size * 0.9, -wide * 0.06, s * wide * 0.485), role="abyss", width=0.42, depth=wide * 0.12, taper=0.3)
        # Dos : cuirasse de corail en tuiles, une pique sur deux
        m.beam(f"{p}__shield{k}", start=at(-0.3, -wide * 0.45), end=at(size + 0.4, -wide * 0.53), role="coral", width=wide * (0.66 if k % 2 else 0.54), depth=1.0, taper=0.82, chamfer=0.3)
        if 0 < k < last - 1:
            # Une pique par tuile, et derrière elle une lame pourpre qui touche la suivante : une voile dentelée, haute
            # sur les épaules
            high = (1.6 + 3.0 * math.sin(math.pi * min(1, (k + 3) / 23)) ** 1.5) * (1 if k % 2 else 0.72)
            foot, way = at(size * 0.3, -wide * 0.48), tuple(-u + c * 0.6 for u, c in zip(under, t))
            top = toward(foot, way, high)
            m.beam(f"{p}__spike{k}", start=foot, end=top, role="coral", width=0.5 + wide * 0.06, depth=0.6 + wide * 0.07, taper=0.5, chamfer=0.12)
            m.beam(f"{p}__spikeTip{k}", start=toward(top, way, -0.2), end=toward(top, way, high * 0.34), role="tip", width=0.45, depth=0.55, taper=0.12)
            back = at(size * 0.85, -wide * 0.44)
            m.beam(f"{p}__sail{k}", start=back, end=toward(back, way, high * 0.95), role="web", width=0.42, depth=size * 1.25, taper=(1, 0.45))

    for side, s in (("L", 1), ("R", -1)):
        # Épaulières : trois plaques de corail qui se recouvrent, la dernière hérissée
        for n, (x, y, z, w) in enumerate(((4.5, -2.4, 13.9, 4.6), (5.3, -2.1, 12.5, 4.2), (5.9, -1.8, 11.0, 3.6))):
            m.box(f"Body__pauldron{side}{n}", size=(2.6, w, 1.5), at=(s * x, y, z), role="coral", chamfer=0.42, rot=(0, s * (38 + n * 14), 0))
        for n, y in enumerate((-4.0, -2.2, -0.4)):
            m.beam(f"Body__stud{side}{n}", start=(s * 4.8, y, 14.2), end=(s * (6.9 + (n == 1) * 0.6), y + 0.3, 16.4 + (n == 1) * 0.9), role="tip", width=0.8, depth=0.8, taper=0.12, chamfer=0.12)
        # Coraux et éponges sur le dos et la croupe
        branch(m, f"Body__reef{side}", (s * 3.6, 2.2, 10.6), (s * 0.8, 0.8, 1.0), 2.8, 1.1, ((0.5, (s * 1.0, -0.2, 0.2), 1.6), (0.6, (s * 0.1, 0.8, 0.8), 1.5), (0.9, (s * 0.9, 0.2, 0.9), 1.1)))
        tubes(m, f"Body__tube{side}", (s * 3.0, 4.6, 7.6), (s * 0.9, 0.1, 1.0), 1.0)
        tubes(m, f"Tail__tube{side}", (line[17][0] + s * 1.9, line[17][1], line[17][2] + 1.4), (s * 0.8, 0.2, 1.0), 0.8)
        # Grandes nageoires ouvertes comme des ailes : quatre os de corail, les voiles, un point de lumière au bout
        base = (s * 4.6, -1.6, 10.8)
        tips = ((s * 14.2, -2.6, 20.6), (s * 17.0, 0.6, 15.6), (s * 16.2, 3.0, 10.2), (s * 12.0, 4.4, 5.4))
        for n, end in enumerate(tips):
            v = [q - p for p, q in zip(base, end)]
            long = math.dist(base, end)
            m.beam(f"Wing{side}__bone{n}", start=base, end=end, role="coral", width=1.15 - n * 0.12, depth=1.15 - n * 0.12, taper=0.4, chamfer=0.24)
            m.beam(f"Wing{side}GlowA__tip{n}", start=toward(end, v, -0.3), end=toward(end, v, 1.5), role="abyss", width=0.46, depth=0.46, taper=0.1)
            m.box(f"Wing{side}__knuckle{n}", size=(1.1, 1.1, 1.1), at=toward(base, v, long * 0.55), role="tip", chamfer=0.3, rot=(45, 0, 45))
            if n:
                before = tips[n - 1]
                veil(m, f"Wing{side}__veil{n}", base, toward(base, [q - p for p, q in zip(base, before)], math.dist(base, before) * 0.93), toward(base, v, long * 0.93), "web", 0.4)
                middle = [(p + q) / 2 for p, q in zip(before, end)]
                w = [q - p for p, q in zip(base, middle)]
                m.beam(f"Wing{side}__vein{n}", start=base, end=toward(base, w, math.dist(base, middle) * 0.84), role="vein", width=0.56, depth=0.5, taper=0.4)

    # Tête, dessinée à l'échelle 1 puis agrandie : c'est elle qu'on regarde
    h, z = Grown(m, (0, -6.6, 25.2), 1.3), 26.0
    h.box("Head__skull", size=(6.6, 6.2, 5.0), at=(0, -8.4, z), role="skin", chamfer=1.3)
    h.box("Head__snout", size=(4.3, 6.6, 2.9), at=(0, -13.6, z - 0.3), role="skin", chamfer=0.8)
    h.box("Head__beak", size=(2.9, 2.0, 2.0), at=(0, -17.0, z - 0.7), role="dark", chamfer=0.55, rot=(18, 0, 0))
    h.box("Head__helmet", size=(4.8, 5.0, 1.3), at=(0, -8.0, z + 2.6), role="coral", chamfer=0.45)
    for k, (y, w) in enumerate(((-11.2, 2.8), (-12.7, 2.4), (-14.1, 2.0))):  # plaques du museau, en tuiles
        h.box(f"Head__plate{k}", size=(w, 1.9, 0.8), at=(0, y, z + 1.5 - k * 0.14), role="coral", chamfer=0.26, rot=(16, 0, 0))
    h.beam("Head__noseHorn", start=(0, -15.2, z + 0.9), end=(0, -16.8, z + 4.2), role="coral", width=1.1, depth=1.5, taper=0.5, chamfer=0.24)
    h.beam("Head__noseHornTip", start=(0, -16.7, z + 4.0), end=(0, -17.1, z + 5.8), role="tip", width=0.58, depth=0.8, taper=0.12, chamfer=0.1)
    h.beam("HeadGlowA__crown", start=(0, -9.8, z + 3.0), end=(0, -9.2, z + 5.6), role="abyss", width=1.0, depth=1.0, taper=0.12, roll=45)
    h.box("Head__crownBase", size=(1.9, 1.9, 0.7), at=(0, -9.8, z + 3.25), role="bone", chamfer=0.2, rot=(0, 0, 45))
    h.box("Head__maw", size=(3.9, 7.6, 0.9), at=(0, -12.6, z - 1.9), role="maw", chamfer=0.15)
    h.box("Head__throat", size=(4.4, 1.0, 3.2), at=(0, -9.4, z - 3.1), role="maw", chamfer=0.2)
    h.prism("HeadGlowA__fire", radius=1.5, height=0.5, at=(0, -10.0, z - 3.1), role="abyss", sides=8, rot=(90, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        h.box(f"Head__nostril{side}", size=(0.3, 0.9, 0.35), at=(s * 1.42, -16.9, z - 0.2), role="maw", chamfer=0.1, rot=(24, 0, 0))
        h.box(f"Head__lip{side}", size=(0.5, 6.2, 0.75), at=(s * 2.1, -13.6, z - 1.45), role="dark", chamfer=0.16)
        # Quatre yeux : deux grands tournés vers l'avant, sous des arcades hérissées, et deux petits
        h.box(f"Head__socket{side}", size=(2.8, 0.6, 1.9), at=(s * 2.75, -11.25, z + 0.85), role="maw", chamfer=0.16, rot=(0, -s * 16, s * 38))
        h.box(f"HeadGlowA__eye{side}", size=(2.15, 0.66, 0.85), at=(s * 2.8, -11.35, z + 0.75), role="abyss", rot=(0, -s * 16, s * 38))
        h.box(f"Head__brow{side}", size=(3.7, 1.6, 1.0), at=(s * 2.75, -11.2, z + 2.05), role="coral", chamfer=0.28, rot=(0, -s * 20, s * 38))
        for k in range(3):
            x, y = s * (2.5 + k * 0.85), -11.3 + k * 0.75
            h.beam(f"Head__browSpike{side}{k}", start=(x, y, z + 2.0 + k * 0.2), end=(x + s * 0.8, y + 0.5, z + 3.5 + k * 0.45), role="tip", width=0.55, depth=0.55, taper=0.12, chamfer=0.08)
        h.box(f"Head__socketB{side}", size=(0.4, 1.7, 1.1), at=(s * 3.3, -8.6, z + 0.7), role="maw", chamfer=0.12, rot=(16, 0, 0))
        h.box(f"HeadGlowA__eyeB{side}", size=(0.4, 1.15, 0.46), at=(s * 3.4, -8.65, z + 0.65), role="abyss", rot=(16, 0, 0))
        # Joue : trois écailles d'armure, et le muscle de la mâchoire
        for k, (y, dz) in enumerate(((-9.9, -0.9), (-8.5, -0.8), (-7.1, -0.7))):
            h.box(f"Head__cheek{side}{k}", size=(0.6, 1.7, 1.7), at=(s * 3.3, y, z + dz), role="scale", chamfer=0.2, rot=(45, 0, 0))
        # Crocs en sabre devant, puis une rangée de dents inégales
        h.beam(f"Head__saber{side}", start=(s * 1.6, -16.2, z - 1.4), end=(s * 1.8, -16.8, z - 5.2), role="tooth", width=0.9, depth=1.0, taper=0.1, chamfer=0.16)
        for k, n in enumerate((1.2, 1.8, 1.1, 1.6, 0.9, 1.2)):
            h.prism(f"Head__tooth{side}{k}", radius=0.42, height=n, at=(s * 1.95, -15.1 + k * 1.0, z - 1.8 - n / 2), role="tooth", sides=4, taper=0.08, rot=(180, 0, 0))
        for k, n in enumerate((1.5, 1.0, 1.4, 0.9, 1.2)):
            h.prism(f"Jaw__tooth{side}{k}", radius=0.4, height=n, at=(s * 1.75, -15.6 + k * 1.1, z - 5.5 + k * 0.31 + n / 2), role="tooth", sides=4, taper=0.08)
        # Défenses d'os et pointes de corail de la mâchoire
        h.beam(f"Jaw__tusk{side}", start=(s * 2.1, -9.8, z - 4.8), end=(s * 4.4, -12.4, z - 5.0), role="bone", width=1.3, depth=1.3, taper=0.75, chamfer=0.26)
        h.beam(f"Jaw__tuskEnd{side}", start=(s * 4.25, -12.2, z - 5.0), end=(s * 4.6, -16.4, z - 2.9), role="bone", width=0.95, depth=0.95, taper=0.1, chamfer=0.18)
        for k in range(3):
            h.beam(f"Jaw__barb{side}{k}", start=(s * 1.9, -14.6 + k * 1.9, z - 5.9 + k * 0.5), end=(s * 2.7, -14.1 + k * 1.9, z - 7.5 + k * 0.5), role="coral", width=0.7, depth=0.8, taper=0.15, chamfer=0.12)
        # Grands bois de corail, et une paire plus basse couchée vers l'arrière
        branch(h, f"Head__horn{side}", (s * 2.0, -7.4, z + 2.7), (s * 0.8, 0.45, 1.0), 5.6, 1.7, ((0.3, (s * 0.35, -1.0, 0.75), 3.0), (0.55, (s * 1.0, 0.1, 0.15), 2.8), (0.76, (s * -0.35, -0.3, 1.0), 2.5), (0.9, (s * 0.5, -0.9, 0.7), 2.0), (0.98, (s * 1.0, 0.6, 0.3), 1.8)))
        branch(h, f"Head__hornLow{side}", (s * 2.9, -6.4, z + 1.6), (s * 0.8, 1.0, 0.55), 3.2, 1.0, ((0.5, (s * 0.9, 0.1, 0.9), 1.5),))
        # Collerette : cinq piques, leurs voiles veinés, un point de lumière au bout
        base = h.at((s * 2.5, -6.2, z - 0.4))
        ends = []
        for n, (angle, long) in enumerate(((58, 8.6), (31, 9.8), (5, 10.0), (-22, 9.0), (-50, 7.0))):
            c = math.radians(angle)
            ends.append(toward(base, (s * math.cos(c), 0.38, math.sin(c)), long))
            v = [q - p for p, q in zip(base, ends[n])]
            m.beam(f"Frill{side}__spine{n}", start=base, end=ends[n], role="coral", width=0.95, depth=0.95, taper=0.35, chamfer=0.2)
            m.beam(f"Frill{side}GlowA__tip{n}", start=toward(ends[n], v, -0.3), end=toward(ends[n], v, 1.1), role="abyss", width=0.4, depth=0.4, taper=0.1)
            if n:
                v0 = [q - p for p, q in zip(base, ends[n - 1])]
                veil(m, f"Frill{side}__veil{n}", base, toward(base, v0, math.dist(base, ends[n - 1]) * 0.86), toward(base, v, long * 0.86), "web", 0.36)
                middle = [(p + q) / 2 for p, q in zip(ends[n - 1], ends[n])]
                m.beam(f"Frill{side}__vein{n}", start=base, end=toward(base, [q - p for p, q in zip(base, middle)], math.dist(base, middle) * 0.78), role="vein", width=0.46, depth=0.46, taper=0.4)
    # Mâchoire grande ouverte, langue fourchue
    h.box("Jaw__main", size=(4.4, 8.0, 1.4), at=(0, -12.4, z - 5.6), role="skin", chamfer=0.45, rot=(16, 0, 0))
    h.box("Jaw__bone", size=(3.4, 6.8, 0.7), at=(0, -12.2, z - 6.35), role="bone", chamfer=0.22, rot=(16, 0, 0))
    h.box("Jaw__gum", size=(3.4, 7.0, 0.4), at=(0, -12.2, z - 4.8), role="maw", chamfer=0.1, rot=(16, 0, 0))
    h.beam("Jaw__tongue", start=(0, -9.8, z - 3.9), end=(0, -14.2, z - 4.5), role="web", width=1.5, depth=0.6, taper=0.7, chamfer=0.16)
    for k, x in enumerate((-0.85, 0, 0.85)):
        h.prism(f"Jaw__front{k}", radius=0.42, height=1.7 if x else 1.1, at=(x, -16.1, z - 5.4), role="tooth", sides=4, taper=0.08)
    # Bout de la queue : un éventail de corail à cinq branches, voilé
    end, ends = LEVIATHAN_SPINE[-1][:3], []
    for n, (v, long) in enumerate((((-0.1, 0.1, 1.0), 5.6), ((-0.45, 0.55, 0.9), 6.4), ((-0.7, 0.8, 0.25), 6.0), ((-0.6, 0.75, -0.3), 5.0), ((-0.35, 0.5, -0.75), 4.0))):
        ends.append(toward(end, v, long))
        m.beam(f"TailTip__prong{n}", start=end, end=ends[n], role="coral", width=0.8, depth=0.9, taper=0.4, chamfer=0.18)
        m.beam(f"TailTipGlowA__prongTip{n}", start=toward(ends[n], v, -0.3), end=toward(ends[n], v, 1.1), role="abyss", width=0.4, depth=0.4, taper=0.1)
        if n:
            veil(m, f"TailTip__veil{n}", end, toward(end, [q - p for p, q in zip(end, ends[n - 1])], math.dist(end, ends[n - 1]) * 0.84), toward(end, v, long * 0.84), "web", 0.34)
    return m


BUILDERS = {
    "Clownfish": clownfish,
    "Axolotl": axolotl,
    "Seahorse": seahorse,
    "SeaTurtle": turtle,
    "Octopus": octopus,
    "MantaRay": manta,
    "Hammerhead": hammerhead,
    "CoralLeviathan": leviathan,
}

# Pivots des pièces (où chacune tourne), en coordonnées de modélisation
PIVOTS = {
    "Clownfish": {
        "Body": (0, 0.4, 4.3),
        "Head": (0, -1.0, 4.3),
        "TuftM": (0, -2.2, 6.9),
        "TuftL": (0.8, -2.2, 6.9),
        "TuftR": (-0.8, -2.2, 6.9),
        "WingL": (2.1, 0.5, 3.6),
        "WingR": (-2.1, 0.5, 3.6),
        "Tail": (0, 4.6, 4.4),
    },
    "Axolotl": {
        "Body": (0, 1.3, 2.6),
        "Head": (0, -1.3, 3.6),
        "GillL": (3.1, -2.5, 5.0),
        "GillR": (-3.1, -2.5, 5.0),
        "LegFL": (2.1, -0.6, 2.2),
        "LegFR": (-2.1, -0.6, 2.2),
        "LegBL": (2.1, 3.3, 2.2),
        "LegBR": (-2.1, 3.3, 2.2),
        "Tail": (0, 4.9, 2.95),
        "TailTip": (0, 7.1, 3.0),
    },
    "Seahorse": {
        "Body": (0, 0.4, 7.4),
        "Head": (0, 0.1, 10.9),
        "WingL": (2.5, 0.3, 12.5),
        "WingR": (-2.5, 0.3, 12.5),
        "Dorsal": (0, 1.8, 7.3),
        "Tail": (0, 0.8, 4.1),
        "TailTip": (0, 0.5, 1.05),
    },
    "SeaTurtle": {
        "Body": (0, 0.6, 1.7),
        "Head": (0, -4.6, 2.0),
        "WingL": (4.2, -3.0, 1.3),
        "WingR": (-4.2, -3.0, 1.3),
        "PaddleL": (3.2, 4.8, 1.0),
        "PaddleR": (-3.2, 4.8, 1.0),
        "Tail": (0, 5.8, 1.0),
    },
    "CoralLeviathan": {
        "Body": (0, 0, 5.2),
        "Neck": (0, -2.0, 12.6),
        "Head": (0, -5.6, 25.4),
        "Jaw": (0, -9.7, 21.2),
        "FrillL": (3.2, -6.1, 25.7),
        "FrillR": (-3.2, -6.1, 25.7),
        "WingL": (4.6, -1.6, 10.8),
        "WingR": (-4.6, -1.6, 10.8),
        "Tail": (1.6, 6.9, 5.5),
        "TailTip": (3.2, 14.4, 10.4),
    },
    "Hammerhead": {
        "Body": (0, 0, 4.6),
        "Head": (0, -4.8, 5.0),
        "Jaw": (0, -4.9, 2.4),
        "Dorsal": (0, -0.4, 7.4),
        "WingL": (2.6, -2.2, 3.1),
        "WingR": (-2.6, -2.2, 3.1),
        "Tail": (0, 7.0, 5.1),
        "TailTip": (0, 10.7, 5.5),
    },
    "MantaRay": {
        "Body": (0, 0.4, 2.7),
        "Head": (0, -3.4, 2.8),
        "LobeL": (3.3, -5.8, 2.7),
        "LobeR": (-3.3, -5.8, 2.7),
        "WingL": (3.0, 0.4, 2.8),
        "WingR": (-3.0, 0.4, 2.8),
        "WingTipL": (7.7, 1.0, 3.1),
        "WingTipR": (-7.7, 1.0, 3.1),
        "Tail": (0, 5.0, 2.9),
        "TailTip": (0, 8.4, 3.5),
    },
    "Octopus": {
        "Body": (0, 0, 2.4),
        "Head": (0, 0, 3.4),
        **{
            f"{piece}{n}{side}": (round(s * r * math.sin(math.radians(a)), 3), round(-r * math.cos(math.radians(a)), 3), z)
            for side, s in (("L", 1), ("R", -1))
            for n, a in enumerate(OCTOPUS_ARMS, 1)
            for piece, r, z in (("Arm", 2.4, 2.2), ("Tip", 4.8, 2.5 if (side, n) == OCTOPUS_LAMP else 0.9))
        },
    },
}

# Pièces à retirer du modèle après l'import, avant rig-animal.lua
DROPPED = {
    "Clownfish": ("LegFL", "LegFR"),
}

# Pièces tenues par une autre pièce que le corps
PARENTS = {
    "Clownfish": {"TuftM": "Head", "TuftL": "Head", "TuftR": "Head"},
    "Axolotl": {"GillL": "Head", "GillR": "Head", "TailTip": "Tail"},
    "Seahorse": {"WingL": "Head", "WingR": "Head", "TailTip": "Tail"},
    "Hammerhead": {"Jaw": "Head", "TailTip": "Tail"},
    "CoralLeviathan": {"Head": "Neck", "Jaw": "Head", "FrillL": "Head", "FrillR": "Head", "TailTip": "Tail"},
    "MantaRay": {"LobeL": "Head", "LobeR": "Head", "WingTipL": "WingL", "WingTipR": "WingR", "TailTip": "Tail"},
    "Octopus": {f"Tip{n}{side}": f"Arm{n}{side}" for side in "LR" for n in range(1, 5)},
}
