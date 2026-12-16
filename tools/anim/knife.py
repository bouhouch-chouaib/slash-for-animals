"""Set d'entraînement Couteau (doc 05 §5, doc 07 §1 E) : agile et joueur, prise inversée.

_intent : couteau en prise inversée, la lame sort du poing côté petit doigt ; c'est le corps qui
tourne et porte la lame, le bras vise (angles, pas de main placée). Il ne tient pas en place : crochets
et revers en rafale, traversées, saltos par-dessus l'épaule du mannequin, lame plantée puis arrachée
en passant. Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
REACH_Y = 2.6  # du bassin au mannequin quand il frappe

# Garde basse : pied gauche devant, corps un peu tourné, lame en prise inversée devant la poitrine,
# main gauche ouverte devant
GUARD_ARMS = {
    "armR": {"sh": [58, -22, 12], "el": 88, "wr": [0, 0, -10]},
    "armL": {"sh": [72, 14, -8], "el": 58, "wr": [0, 0, 0]},
}
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.42], "rot": [-10, 0, 14]}, "spine": [-8, 0, 4], "neck": [6, 0, -16]},
    GUARD_ARMS,
    feet([0.85, -0.45, 0], [-0.65, 0.55, 0]),
)
GUARD_LOW = merge(GUARD, {"root": {"pos": [0, 0, -0.5]}, "spine": [-10, 0, 4]})


def stance(x=0.0, y=DUMMY_Y - REACH_Y, face=0.0, yaw=0.0, spine_yaw=0.0, z=-0.5, lean=-14.0, lift=0.0, roll=0.0,
           back=(0.8, -0.9), front=(-0.65, 0.8)):
    """Appuis posés autour du bassin (x, y), le corps tourné vers `face` (0 : le mannequin devant,
    180 : dos au cercle). `yaw` tourne le corps sans déplacer les pieds (c'est lui qui porte la lame).
    `lift` décolle les pieds (sauts, pivots)."""
    a = math.radians(face)

    def place(o):
        return [x + o[0] * math.cos(a) - o[1] * math.sin(a), y + o[0] * math.sin(a) + o[1] * math.cos(a), lift]

    return merge(
        GUARD,
        {"root": {"pos": [x, y, z], "rot": [lean, roll, face + 10 + yaw]}, "spine": [-6, 0, spine_yaw]},
        feet(place(back), place(front)),
    )


# ---------------- Coups (prise inversée) : c'est le corps qui tourne et porte la lame ----------------
# (bras droit, rotation du corps, rotation du buste, bras gauche en contre)
# Le bras vise : (lacet du corps + 10) + lacet du buste + lacet de l'épaule. À l'impact il vise le
# mannequin (~0°), à l'armé ~90° sur le côté, à l'accompagnement ~80° de l'autre côté.
HOOK = {
    "wind": ({"sh": [80, 0, -60], "el": 80}, -25, -15, {"sh": [72, 14, -8], "el": 58}),
    "hit": ({"sh": [92, 0, -15], "el": 10}, 10, 0, {"sh": [30, 20, 20], "el": 70}),
    "follow": ({"sh": [80, 0, 25], "el": 60}, 30, 18, {"sh": [25, 20, 25], "el": 80}),
}
BACKHAND = {
    "wind": ({"sh": [86, 0, 45], "el": 115}, 25, 15, {"sh": [30, 20, 20], "el": 70}),
    "hit": ({"sh": [92, 0, 15], "el": 5}, -12, -8, {"sh": [75, 14, -10], "el": 50}),
    "follow": ({"sh": [82, 0, -45], "el": 15}, -30, -20, {"sh": [78, 14, -12], "el": 45}),
}
# Montante : lame près du sol, il remonte d'un coup
RISE = {
    "wind": ({"sh": [20, 0, -15], "el": 100}, -10, -6, {"sh": [60, 14, -8], "el": 60}),
    "hit": ({"sh": [110, 0, 0], "el": 10}, 4, 2, {"sh": [30, 20, 20], "el": 70}),
    "follow": ({"sh": [172, 0, 0], "el": 5}, 8, 5, {"sh": [-20, 30, 0], "el": 30}),
}
# Plantée : de haut en bas, la pointe vers le bas, tout le corps tombe avec
STAB = {
    "wind": ({"sh": [185, 0, -12], "el": 45}, -10, -6, {"sh": [95, 0, 10], "el": 10}),
    "hit": ({"sh": [88, 0, -2], "el": 18}, 6, 4, {"sh": [15, 25, 25], "el": 80}),
    "follow": ({"sh": [45, 0, 8], "el": 25}, 12, 8, {"sh": [10, 25, 30], "el": 80}),
}
CUTS = {"hook": HOOK, "back": BACKHAND, "rise": RISE, "stab": STAB}


def cut_pose(kind, phase, **st):
    arm, yaw, spine_yaw, arm_l = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), {"armR": arm, "armL": arm_l})


STYLE = make_style(
    stance, cut_pose, REACH_Y, {"armR": {"sh": [75, -10, -35], "el": 95}, "armL": {"sh": [72, 14, -8], "el": 58}},
    whirl={"armR": {"sh": [90, 0, -90], "el": 0}, "armL": {"sh": [60, -30, 0], "el": 60}}, follow=0.06,
    lash={
        "wind": {"armR": {"sh": [-45, -18, 0], "el": 25}, "armL": {"sh": [-45, 18, 0], "el": 25}},
        "hit": {"armR": {"sh": [88, 0, -80], "el": 0}, "armL": {"sh": [-45, 18, 0], "el": 25}},
        "follow": {"armR": {"sh": [80, 0, 10], "el": 40}, "armL": {"sh": [-30, 40, 0], "el": 30}},
        "flip": {"armR": {"sh": [90, 0, -60], "el": 0}, "armL": {"sh": [60, 20, 0], "el": 120}},
    },
)


def stick(f, dt=0.23, flight=0.1):
    """Il lance le couteau à bout portant (il se plante), traverse et l'arrache au passage."""
    f._flush(dt)
    at = dict(zip(("x", "y"), station(f.face, f.r)))
    f.c.k(f.t + dt * 0.5, stance(yaw=-30, spine_yaw=-20, z=-0.4, lean=2, face=f.face, **at), "arm",
          armR={"sh": [160, 0, -30], "el": 90}, armL={"sh": [85, 0, 10], "el": 5})
    f.c.k(f.t + dt - flight * 0.4, stance(yaw=25, spine_yaw=15, z=-0.7, lean=-20, face=f.face, **at), "strike",
          armR={"sh": [95, 0, 10], "el": 0}, armL={"sh": [20, 20, 20], "el": 60})
    T = snap(f.t + dt + flight)
    f.c.ev("Throw", f.t + dt - flight * 0.4).ev("Stick", T).ev("Hit", T)
    f.t = T
    f.through(0.3)
    f.c.ev("Catch", f.t)
    return f


# ---------------- Entrée : la lame tourne entre ses doigts, il plonge ----------------
def flourish(c):
    c.k(0.0, STAND)
    c.ev("Spin", 0.04)
    c.k(0.22, STAND, "arm", root={"pos": [0, 0, -0.15], "rot": [-4, 0, 10]}, armR={"sh": [84, -2, 28], "el": 120, "wr": [0, 0, 20]}, neck=[-8, 0, 0])
    c.ev("SpinEnd", 0.38).ev("Grip", 0.38)
    c.k(0.42, merge(GUARD, {"root": {"pos": [0, 0, -0.7]}, "spine": [-12, 0, 6]}), "strike")


entry("KnifeEnter", STYLE, flourish, "stab")
guard_loop("KnifeReady", STYLE)

# ---------------- Ruée : rafale, traversée, rafale dans le dos, traversée, lame plantée ----------------
f = Flow("KnifeRush", STYLE)
f.cut("hook", 0.2).cut("back", 0.16).cut("hook", 0.16, turn=30).cut("back", 0.16, turn=-30).cut("rise", 0.2, up=0.5).through(0.27)
f.flurry(["hook", "back", "hook"], 0.16).through(0.27).cut("stab", 0.33, heavy=True)
f.end()

# ---------------- Lancer-rappel : lame plantée, arrachée en passant, salto de retour ----------------
f = Flow("KnifeStick", STYLE)
f.cut("hook", 0.2).cut("back", 0.16)
stick(f)
f.flurry(["hook", "back", "hook"], 0.16).flip(0.33).cut("stab", 0.33, heavy=True)
f.end()

# ---------------- Slalom : il glisse d'un côté à l'autre, passe au ras du sol ----------------
f = Flow("KnifeSlither", STYLE)
f.cut("hook", 0.2, turn=45).cut("back", 0.2, turn=-90).cut("hook", 0.2, turn=90).cut("back", 0.2, turn=-45).through(0.27, low=True)
f.cut("rise", 0.3, up=0.9).cut("back", 0.2).through(0.27).cut("hook", 0.27).cut("back", 0.16).cut("stab", 0.3, heavy=True)
f.end()

# ---------------- x1,5 : la rafale double, un tour complet au milieu ----------------
f = Flow("KnifeRushPlus", STYLE)
f.flurry(["hook", "back"] * 3, 0.12, turn=40).whirl(1, 0.27, finish="hook", heavy=False, drift=-40).cut("rise", 0.2, up=1.0).through(0.25)
f.flurry(["hook", "back"] * 2, 0.12).flip(0.3).flurry(["back", "hook"], 0.16).cut("stab", 0.3, heavy=True)
f.end()

# ---------------- x2 : essaim ; traversées et saltos de tous les côtés, rafale de huit ----------------
f = Flow("KnifeSwarm", STYLE)
f.cut("rise", 0.18, up=1.0).through(0.23).through(0.23).flip(0.3).through(0.25).flurry(["hook", "back"] * 4, 0.1)
f.whirl(2, 0.25, up=1.2, finish="hook").flip(0.3).through(0.25).flurry(["hook", "back", "hook"], 0.11).cut("stab", 0.3, heavy=True)
f.end()
