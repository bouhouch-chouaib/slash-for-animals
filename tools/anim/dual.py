"""Set d'entraînement Doubles lames (doc 05 §5, doc 07 §1 E) : rythme et acrobaties.

_intent : une lame courte dans chaque main, prise marteau ; en garde les deux mains devant, lames
inclinées vers le haut et l'avant, légèrement croisées. Les coups alternent droite et gauche en
diagonale, très vite, portés par la rotation des épaules (un tambour) ; les finales croisent les deux
lames en X. Beaucoup d'air : vrilles (tours sur lui-même en sautant, bras écartés, lames vers
l'extérieur) et saltos par-dessus l'épaule du mannequin ; jamais de retour au centre (common.Flow).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
REACH_Y = 3.8  # du bassin au mannequin quand il frappe : les lames (2,7 studs) l'atteignent


def mirror(at, aim):
    """Pose de la main gauche, symétrique de celle de la droite."""
    return [-at[0], at[1], at[2]], [-aim[0], aim[1], -aim[2]]


def both(at, aim, at_l=None, aim_l=None, full=0):
    """Les deux mains placées ; la gauche en miroir de la droite si on ne la donne pas."""
    ml, mal = mirror(at, aim)
    return merge(hand(at, aim, full=full), hand_l(at_l or ml, aim_l or mal, full=full), {"armL": {"two": 0}})


GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.45], "rot": [-10, 0, 0]}, "spine": [-6, 0, 0], "neck": [4, 0, 0]},
    both([0.55, 0.95, 0.8], [-15, 32, 0]),
    feet([0.65, -0.6, 0], [-0.55, 0.65, 0]),
)
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)
SPREAD = both([1.5, 0.2, 1.4], [-90, 0, 90])  # bras écartés, lames vers l'extérieur, tranchant devant (tours)

# ---------------- Coups (main droite ; la gauche en miroir) ----------------
FORE = {
    "wind": ([1.0, -0.2, 2.2], [-35, 130, 45]),
    "hit": ([0.25, 1.9, 1.2], [8, -12, 45]),
    "follow": ([-0.5, 1.1, 0.3], [55, -55, 45]),
}
OFF_HAND = ([0.7, 0.6, 0.9], [-20, 20, 0])  # la main qui ne frappe pas revient près du corps


def strike_pose(side, phase, **st):
    """Diagonale de la main `side` ; l'autre main reste armée près du corps."""
    at, aim = FORE[phase]
    rest_at, rest_aim = OFF_HAND
    yaw = {"wind": -18, "hit": 6, "follow": 22}[phase]
    if side == "R":
        return merge(stance(yaw=yaw, spine_yaw=yaw * 0.6, **st), both(at, aim, *mirror(rest_at, rest_aim)))
    l_at, l_aim = mirror(at, aim)
    return merge(stance(yaw=-yaw, spine_yaw=-yaw * 0.6, **st), both(rest_at, rest_aim, l_at, l_aim))


UPPER = {  # coup montant, la main droite (la gauche en miroir)
    "wind": ([0.9, 0.1, 0.2], [-20, -70, 160]),
    "hit": ([0.35, 1.8, 1.5], [4, 14, 160]),
    "follow": ([0.5, 0.6, 2.8], [-10, 110, 160]),
}


def cut_pose(kind, phase, **st):
    """R et L : diagonale d'une main ; X : les deux tombent en se croisant ; U : les deux remontent."""
    if kind in ("R", "L"):
        return strike_pose(kind, phase, **st)
    at, aim = (FORE if kind == "X" else UPPER)[phase]
    return merge(stance(**st), both(at, aim))


STYLE = make_style(
    stance, cut_pose, REACH_Y, both([0.75, 0.6, 1.5], [-18, 75, 20]),
    whirl=SPREAD, follow=0.07,
    lash={
        "wind": both([0.8, -0.7, 0.7], [-165, -5, 60]),
        "hit": both([1.4, 0.3, 1.2], [-85, 0, 90], [-0.6, 1.2, 1.2], [-70, 5, 90]),
        "follow": both([0.9, 1.0, 1.3], [-40, 20, 60]),
        "flip": both([1.0, 0.2, 2.2], [-80, 45, 90], [-0.2, 0.6, 2.2], [-70, 50, 90], full=1),
    },
)


# ---------------- Entrée : les lames tournent entre les doigts, bond, croix ----------------
def flourish(c):
    c.k(0.0, merge(STAND, both([0.85, 0.35, 0.1], [-5, -40, 0])))
    c.ev("Spin", 0.04)
    c.k(0.24, merge(STAND, {"root": {"pos": [0, 0, -0.2]}}, both([0.9, 0.8, 1.3], [-20, 60, 0])), "arm")
    c.ev("SpinEnd", 0.36)
    c.k(0.4, merge(stance(y=0, z=-0.6), both([0.7, 0.7, 0.9], [-20, 30, 0])), "strike")


entry("DualEnter", STYLE, flourish, "X")
guard_loop("DualReady", STYLE, 1.0)

# ---------------- Tambour : gauche-droite sans fin autour de lui, croix ----------------
f = Flow("DualRoll", STYLE)
f.cut("R", 0.2).flurry(["L", "R", "L"], 0.13, turn=40).flurry(["R", "L", "R", "L"], 0.13, turn=-80).cut("U", 0.27, turn=40, up=1.1)
f.cut("X", 0.33, heavy=True, ev=("Land",)).flurry(["R", "L", "R"], 0.13).cut("X", 0.3, heavy=True)
f.end()

# ---------------- Vrille : les deux lames tranchent à chaque demi-tour ----------------
f = Flow("DualSpiral", STYLE)
f.cut("R", 0.2).cut("L", 0.15).whirl(2, 0.36, up=1.0, both=True, finish="X").through(0.27).flurry(["R", "L", "R", "L"], 0.13)
f.through(0.3).cut("X", 0.33, heavy=True)
f.end()

# ---------------- Voltige : saltos aller et retour par-dessus son épaule ----------------
f = Flow("DualVault", STYLE)
f.flurry(["R", "L", "R"], 0.16).flip(0.33).cut("X", 0.33, heavy=True).flurry(["R", "L"], 0.14).flip(0.33).cut("R", 0.3).cut("L", 0.13)
f.cut("X", 0.3, heavy=True)
f.end()

# ---------------- x1,5 : seize coups de tambour ----------------
f = Flow("DualRollPlus", STYLE)
f.cut("R", 0.18).flurry(["L", "R", "L", "R", "L"], 0.11, turn=50).flurry(["R", "L", "R", "L", "R", "L"], 0.11, turn=-100)
f.cut("U", 0.25, turn=50, up=1.3).whirl(1, 0.33, up=1.2, both=True, finish="X").through(0.25).through(0.25)
f.flurry(["R", "L", "R", "L"], 0.11).cut("X", 0.3, heavy=True)
f.end()

# ---------------- x2 : ouragan de lames ; la vrille reste en l'air sur lui ----------------
f = Flow("DualMaelstrom", STYLE)
f.cut("U", 0.2, up=1.2).whirl(4, 0.3, up=1.7, both=True, finish="X").flip(0.3).flurry(["R", "L", "R", "L"], 0.1).through(0.25)
f.through(0.25).flip(0.3).cut("X", 0.33, heavy=True).flurry(["R", "L", "R", "L", "R", "L"], 0.1).cut("X", 0.3, heavy=True)
f.end()
