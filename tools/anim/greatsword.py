"""Set d'entraînement Épée géante (doc 05 §5, doc 07 §1 E) : le poids. Peu d'impacts, gains groupés.

_intent : épée à deux mains plus longue que lui ; la droite contre la garde, la gauche au bout du
manche. En garde, tenue basse devant lui à droite, la pointe presque au sol : on sent qu'elle pèse.
Portée, elle repose à plat sur l'épaule droite, la lame vers l'arrière. Les coups partent des hanches
et de tout le corps ; l'arme arrive en dernier et continue après l'impact : c'est elle qui l'emporte,
il doit la freiner, faire un pas, se rattraper. En courant, il la traîne d'une main, pointe au sol.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
STRIKE_Y = 8.6  # bassin quand il frappe : la lame (5,4 studs) atteint le mannequin
GAP = WEAPONS["Greatsword"]["Gap"]

LOW = hand([0.45, 1.0, 0.4], [-15, -15, 0])  # garde basse, pointe près du sol devant à droite
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.55], "rot": [-8, 0, 10]}, "spine": [-8, 0, 4], "neck": [6, 0, -10]},
    LOW,
    two(GAP),
    feet([0.75, -0.85, 0], [-0.6, 0.8, 0]),
)
stance = make_stance(GUARD, STRIKE_Y)

# Sur l'épaule droite, à deux mains (le pommeau devant), puis d'une main
SHOULDER = merge(hand([0.55, 0.3, 1.95], [30, 168, 90]), two(GAP))
SHOULDER_ONE = merge(hand([0.6, 0.25, 2.0], [28, 170, 90]), {"armL": {"two": 0, "sh": [10, 10, 10], "el": 20}})
# Traînée d'une main en courant, pointe au sol derrière lui à droite
DRAG = merge(hand([1.0, -0.8, 0.45], [-165, -24, 135]), {"armL": {"two": 0}})
# Portée basse à deux mains en courant
LOW_RUN = merge(hand([0.6, 0.9, 0.5], [-20, -10, 0]), two(GAP))
CARRY = LOW_RUN
# Levée devant lui, à deux mains : passage obligé entre l'épaule et la garde basse (l'épée bascule devant)
RAISED = merge(hand([0.15, 0.8, 1.6], [0, 70, 0]), two(GAP))
# Retombée en garde, la pointe touche le sol
PLANT_LOW = merge(hand([0.45, 1.05, 0.35], [-15, -17, 0]), two(GAP))

# ---------------- Coups à deux mains ----------------
# kind -> phase -> (prise, visée, lacet du corps, lacet du buste)
CUTS = {
    # Montant : de bas à droite derrière lui vers haut à gauche
    "rise": {
        "wind": ([1.0, -0.5, 0.35], [-150, -21, 135], -35, -18),
        "hit": ([0.1, 1.6, 1.1], [10, 15, 135], 6, 3),
        "follow": ([-0.6, 0.7, 2.6], [60, 110, 135], 32, 16),
    },
    # Abattu : de haut en bas, droit, jusqu'au sol
    "slam": {
        "wind": ([0.15, -0.3, 2.8], [0, 150, 0], 0, 0),
        "hit": ([0.05, 1.6, 1.05], [0, -8, 0], 0, 0),
        "follow": ([0.05, 1.45, 0.3], [0, -20, 0], 0, 0),
    },
    # Fauchage : à l'horizontale, de droite à gauche
    "sweep": {
        "wind": ([1.1, -0.3, 1.2], [-125, 0, 90], -40, -18),
        "hit": ([0.1, 1.6, 1.1], [5, 0, 90], 5, 2),
        "follow": ([-1.0, 0.4, 1.2], [125, 0, 90], 42, 20),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), two(GAP))


def windup(c, kind, t, **st):
    c.k(t, cut_pose(kind, "wind", **st), "out")


def cut(c, kind, t, follow=0.12, **st):
    """Coup lourd : il accélère jusqu'à l'impact, l'accompagnement est long (elle l'emporte)."""
    c.k(t, cut_pose(kind, "hit", **st), "in")
    c.k(t + follow, cut_pose(kind, "follow", **st), "out")
    c.ev("Hit", t)


def drop_to_guard(c, t, y=0.0):
    """De l'épaule, l'épée bascule devant lui et retombe pointe au sol ; il se remet en garde."""
    c.k(t, merge(stance(y=y, z=-0.45, lean=-4), RAISED), "inout")
    c.k(t + 0.18, merge(GUARD, {"root": {"pos": [0, y, -0.75]}}, PLANT_LOW), "in")
    c.ev("Ground", t + 0.18)
    c.k(t + 0.5, merge(GUARD, {"root": {"pos": [0, y, -0.55]}}))
    return t + 0.5


def walk_home(c, t, y0, x0=0.0):
    """Épée sur l'épaule, face au mannequin : ruée à reculons jusqu'au cercle, puis remise en garde."""
    ta = dash(c, t, y0, 0.0, x0=x0, carry=SHOULDER_ONE)
    return drop_to_guard(c, ta + 0.04, y=0.0)


def walk_back(c, t, y0):
    """Il hisse l'épée sur l'épaule et rentre au cercle d'une ruée à reculons."""
    c.k(t + 0.2, merge(stance(y=y0, z=-0.45), SHOULDER), "inout")
    return walk_home(c, t + 0.2, y0)


# ---------------- Entrée : il soulève l'épée posée pointe au sol, la hisse sur l'épaule, la laisse retomber ----------------
c = Clip("GreatswordEntry", 1.4, span=(-3, 6))
c.k(0.0, merge(STAND, hand([0.8, 0.7, 0.35], [-20, -25, 0]), {"armL": {"two": 0}}))
c.k(0.26, merge(STAND, {"root": {"pos": [0, 0, -0.4], "rot": [-12, 0, 5]}, "spine": [-10, 0, 0]},
                hand([0.6, 0.8, 0.35], [-15, -20, 0]), two(GAP)), "inout")
c.k(0.44, merge(GUARD, {"root": {"pos": [0, 0, -0.3], "rot": [-4, 0, 10]}}, RAISED), "inout")
c.k(0.64, merge(stance(y=0, z=-0.3, lean=-2, yaw=6), SHOULDER), "out")
drop_to_guard(c, 0.86)
c.k(1.4, GUARD)
c.done()

# ---------------- Garde : souffle lourd, les épaules montent et descendent ----------------
c = Clip("GreatswordGuard", 1.8, span=(-3, 6), loop=True)
c.k(0.0, GUARD)
c.k(0.9, merge(GUARD, {"root": {"pos": [0, 0, -0.66]}, "spine": [-11, 0, 4]}, hand([0.45, 1.0, 0.36], [-15, -17, 0])))
c.k(1.8, GUARD)
c.done()


# ---------------- Phrase A : charge en traînant la lame, coup montant (puis abattu dès x1,5) ----------------
def charge_phrase(name, kinds):
    c = Clip(name, span=(-3, 13))
    c.k(0.0, GUARD)
    # Il lâche la main gauche, la lame tombe derrière lui pointe au sol, et il part
    c.k(0.24, merge(stance(y=0, z=-0.65, yaw=-20), DRAG, {"armL": {"sh": [40, 10, -10], "el": 60}}), "inout")
    c.ev("Drag", 0.26)
    t = dash(c, 0.2, 0.0, STRIKE_Y - 1.0, carry=DRAG, brake=False)  # ruée, la pointe raye le sol
    c.ev("DragEnd", t)
    windup(c, kinds[0], t + 0.06, y=STRIKE_Y - 0.5)
    t += 0.26
    for i, kind in enumerate(kinds):
        cut(c, kind, t)
        if kind == "slam":
            c.ev("Ground", t + 0.12)
        nxt = kinds[i + 1] if i + 1 < len(kinds) else None
        if nxt:
            windup(c, nxt, t + 0.38)
            t += 0.52
    # Elle l'emporte : un pas pour se rattraper, l'épée relevée devant lui
    c.k(t + 0.3, merge(stance(z=-0.7, lean=-18, yaw=30, front=(-0.7, 1.3)), hand([-0.2, 0.9, 1.9], [30, 85, 90]), two(GAP)), "out")
    return c, t + 0.3


c, t = charge_phrase("GreatswordCharge", ["rise"])
walk_back(c, t, STRIKE_Y)
c.done()
# Palier x1,5 : montant, abattu jusqu'au sol, fauchage
c, t = charge_phrase("GreatswordChargePlus", ["rise", "slam", "sweep"])
walk_back(c, t, STRIKE_Y)
c.done()


# ---------------- Phrase B : grand saut, l'épée s'abat au sol, une onde de choc file le long du rail ----------------
def slam_jump(c, t, y0, y1, height=3.0):
    """Saut de y0 à y1, épée au-dessus de la tête, abattue au sol à la réception (t + 0.56)."""
    c.k(t, merge(stance(y=y0, z=-1.05, lean=-22, back=(0.75, -1.0), front=(-0.6, 0.9)),
                 hand([0.3, -0.4, 1.4], [-10, 172, 0]), two(GAP)), "out")
    c.ev("Jump", t + 0.06)
    c.k(t + 0.32, merge(stance(y=(y0 + y1) / 2, z=height, lean=8, lift=1.4), hand([0.1, -0.4, 3.0], [0, 150, 0]), two(GAP)), "out")
    c.k(t + 0.56, merge(stance(y=y1, z=-1.15, lean=-32, back=(0.75, -1.1), front=(-0.6, 1.0)),
                        hand([0.05, 1.5, 0.3], [0, -13, 0]), two(GAP)), "in")
    c.ev("Land", t + 0.56).ev("Ground", t + 0.56).ev("Shock", t + 0.56)
    return t + 0.56


c = Clip("GreatswordLeap", span=(-3, 13))
c.k(0.0, GUARD)
c.k(0.14, merge(stance(y=0, z=-0.7, lean=-8), RAISED), "inout")
t = slam_jump(c, 0.32, 0.0, 2.0)
c.ev("Hit", t + 0.3)  # l'onde arrive au mannequin
# Plantée : il force deux fois pour l'arracher, puis la hisse sur l'épaule
c.k(t + 0.4, merge(stance(y=2.0, z=-1.05, lean=-26, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.05, 1.45, 0.32], [0, -15, 0]), two(GAP)), "inout")
c.k(t + 0.52, merge(stance(y=1.9, z=-0.8, lean=-8, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.05, 1.3, 0.5], [0, -19, 0]), two(GAP)), "out")
c.k(t + 0.64, merge(stance(y=2.0, z=-1.0, lean=-20, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.05, 1.45, 0.34], [0, -15, 0]), two(GAP)), "in")
c.k(t + 0.8, merge(stance(y=1.8, z=-0.55, lean=4, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.2, 0.6, 1.8], [0, 80, 0]), two(GAP)), "out")
c.k(t + 1.0, merge(stance(y=1.6, z=-0.4, lean=-2), SHOULDER), "inout")
# Glissade en arrière jusqu'au cercle, face au mannequin, et l'épée retombe en garde
ta = dash(c, t + 0.92, 1.6, 0.0, carry=SHOULDER)
drop_to_guard(c, ta + 0.04)
c.done()


# ---------------- Phrase C : tour emporté, il titube ----------------
SPIN_ARMS = merge(hand([1.25, 0.5, 1.1], [-75, -4, 90]), two(GAP))  # bras tendus, lame à plat, tranchant devant


def spin_into(c, t, y, turns, dur):
    """Tour(s) à plat en avançant jusqu'à y (sens inverse des aiguilles), puis l'épée l'emporte encore
    d'un demi-tour : il finit dos au mannequin. Renvoie l'instant où il est arrêté."""
    c.k(t, merge(stance(y=y - 1.6, z=-0.8, lean=-14, yaw=-70, spine_yaw=-20), hand([1.0, -0.6, 1.0], [-150, 0, 90]), two(GAP)), "out")
    face0, face1 = -70, -70 + 360 * turns
    steps = 4 * turns
    t0 = t + 0.04
    for i in range(1, steps + 1):
        u = i / steps
        c.k(t0 + dur * u, merge(stance(y=y - 1.6 + 1.6 * min(1, u * 2), face=face0 + (face1 - face0) * u, z=-0.55, lean=-6,
                                       lift=0 if i % 2 == 0 else 0.35), SPIN_ARMS), "linear")
    # Emporté : encore ~250° de plus en ralentissant, les pas désordonnés
    t = t0 + dur
    carry = [(0.16, 90, 0.4, -10, 0.5), (0.34, 170, 0.0, 8, 0.0), (0.52, 230, 0.35, -12, 0.9)]
    for dt, extra, lift, roll, x in carry:
        c.k(t + dt, merge(stance(x=x, y=y, face=face1 + extra, z=-0.6, lean=-4, roll=roll, lift=lift),
                          hand([1.0, 0.7, 0.6], [-60, -20, 90]), two(GAP)), "linear" if dt < 0.5 else "out")
    return t + 0.52, face1 + 230


def stagger_home(c, t, face, shakes=2):
    """Arrêté par la pointe plantée, il secoue la tête, hisse l'épée sur l'épaule et rentre."""
    face = face - 50  # il se rattrape en pivotant un peu en arrière
    plant = hand([0.5, 1.0, 0.4], [-10, -17, 0])
    c.k(t + 0.22, merge(stance(x=0.9, y=STRIKE_Y, face=face, z=-0.8, lean=-20), plant, two(GAP)), "in")
    c.ev("Ground", t + 0.22)
    t += 0.22
    for i in range(shakes):
        c.k(t + 0.16, merge(stance(x=0.9, y=STRIKE_Y, face=face, z=-0.75, lean=-16), plant, two(GAP)), "inout",
            neck=[10, 0, 25 if i % 2 == 0 else -25])
        t += 0.16
    c.k(t + 0.18, merge(stance(x=0.9, y=STRIKE_Y, face=face, z=-0.6, lean=-8), plant, two(GAP)), "out")
    c.k(t + 0.36, merge(stance(x=0.7, y=STRIKE_Y, face=face + 20, z=-0.5), RAISED), "inout")
    c.k(t + 0.5, merge(stance(x=0.4, y=STRIKE_Y, face=360, z=-0.45), SHOULDER_ONE), "inout")
    return walk_home(c, t + 0.5, STRIKE_Y, x0=0.4)


def spin_phrase(name, turns):
    c = Clip(name, span=(-3, 14))
    c.k(0.0, GUARD)
    t_in = dash(c, 0.0, 0.0, STRIKE_Y - 2.2, carry=LOW_RUN, brake=False)
    SPIN_SHIFT[name] = t_in + 0.04 - 0.68  # les tours partent dans l'élan de la ruée
    t, face = spin_into(c, t_in + 0.04, STRIKE_Y, turns, 0.5 * turns)
    stagger_home(c, t, face)
    c.done()
    return c


SPIN_SHIFT = {}  # décalage des tours par rapport à la mesure des Hit (HITS plus bas)
spin_phrase("GreatswordSpin", 1)  # les Hit sont posés après mesure (voir HITS plus bas)


# ---------------- Tour : épée sur l'épaule, la nuque craque ----------------
c = Clip("GreatswordTrick", 2.4, span=(-3, 6))
c.k(0.0, GUARD)
c.k(0.18, merge(stance(y=0, z=-0.45, lean=-4), RAISED), "inout")
c.k(0.36, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER), "inout")
c.k(0.46, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER_ONE), "out")
c.k(0.62, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER_ONE), "inout", neck=[0, 28, 0])
c.ev("Crack", 0.64)
c.k(0.92, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER_ONE), "inout", neck=[0, 0, 0])
c.k(1.14, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER_ONE), "inout", neck=[0, -28, 0])
c.ev("Crack", 1.16)
# Il roule l'épaule libre, puis l'épée retombe en garde
c.k(1.45, merge(stance(y=0, z=-0.35, lean=0), SHOULDER_ONE), "inout", neck=[-6, 0, 0], armL={"sh": [60, 40, 20], "el": 80})
c.k(1.66, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER), "inout")
drop_to_guard(c, 1.84)
c.k(2.4, GUARD)
c.done()


# ---------------- Palier x2 : double onde depuis le cercle, puis deux tours emportés ----------------
c = Clip("GreatswordFury", span=(-3, 14))
c.k(0.0, GUARD)
# Deux abattus au sol sur place : deux ondes
c.k(0.3, merge(stance(y=0, z=-0.5, lean=4), hand([0.15, -0.3, 2.8], [0, 150, 0]), two(GAP)), "out")
c.k(0.46, merge(stance(y=0.4, z=-1.1, lean=-30, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.05, 1.5, 0.3], [0, -13, 0]), two(GAP)), "in")
c.ev("Ground", 0.46).ev("Shock", 0.46).ev("Hit", 0.78)
c.k(0.74, merge(stance(y=0.4, z=-0.5, lean=4), hand([0.15, -0.3, 2.8], [0, 150, 0]), two(GAP)), "out")
c.k(0.9, merge(stance(y=0.8, z=-1.1, lean=-30, back=(0.75, -1.1), front=(-0.6, 1.0)), hand([0.05, 1.5, 0.3], [0, -13, 0]), two(GAP)), "in")
c.ev("Ground", 0.9).ev("Shock", 0.9).ev("Hit", 1.2)
# Il l'arrache, la traîne et charge, deux tours emportés
c.k(1.1, merge(stance(y=0.8, z=-0.7, yaw=-20), DRAG, {"armL": {"sh": [40, 10, -10], "el": 60}}), "out")
c.ev("Drag", 1.12)
ta = dash(c, 1.04, 0.8, STRIKE_Y - 2.2, carry=DRAG, brake=False)
c.ev("DragEnd", ta)
SPIN_SHIFT["GreatswordFury"] = ta + 0.04 - 1.72
t, face = spin_into(c, ta + 0.04, STRIKE_Y, 2, 0.95)
stagger_home(c, t, face, shakes=1)
c.done()


# Instants où la lame passe sur le mannequin pendant les tours (mesurés avec gaps(), au trentième,
# quand les tours partaient à 0,68 / 1,72 ; SPIN_SHIFT les recale sur la ruée) ; le dernier tombe
# dans le tour emporté : elle le frôle encore en l'entraînant
HITS = {"GreatswordSpin": [0.9, 1.4667], "GreatswordFury": [1.9333, 2.4333, 2.9667]}
for clip_name, hits in HITS.items():
    for h in hits:
        CLIPS[clip_name]["events"].append(["Hit", snap(h + SPIN_SHIFT[clip_name])])
    CLIPS[clip_name]["events"].sort(key=lambda e: e[1])


# ---------------- Sortie (QUITTER) : sur l'épaule, puis passée dans le dos ----------------
c = Clip("GreatswordExit", 1.6, span=(-3, 6))
c.k(0.0, GUARD)
c.k(0.2, merge(stance(y=0, z=-0.45, lean=-4), RAISED), "inout")
c.k(0.4, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER), "inout")
c.k(0.5, merge(stance(y=0, z=-0.4, lean=-2), SHOULDER_ONE), "inout")
c.k(0.75, merge(STAND, {"root": {"rot": [0, 0, 6]}}, hand([0.5, -0.1, 2.3], [10, 200, 90]), {"armL": {"two": 0}}), "inout")
c.ev("Sheathe", 0.78)
c.k(1.05, merge(STAND, {"armR": {"ik": 0}, "root": {"rot": [0, 0, 2]}}), "out")
c.k(1.6, merge(STAND, {"armR": {"ik": 0}}))
c.done()
