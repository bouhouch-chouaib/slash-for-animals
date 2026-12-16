"""Set d'entraînement Machette (doc 05 §5, doc 07 §1 E) : brute de jungle.

_intent : machette tenue à une main, prise marteau ; au repos lame inclinée vers le haut et l'avant
depuis une main basse ; les coups sont des taillades diagonales portées par tout le bras et la
rotation du buste, de haut à droite vers bas à gauche (coup droit), l'inverse en revers. Il reste
au contact et débroussaille sans s'arrêter (common.Flow).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
import math

REACH_Y = 4.0  # du bassin au mannequin quand il frappe : la lame (3,3 studs) l'atteint
stance = None  # défini après GUARD

# Garde : appuis larges, machette basse à droite, pointe vers le mannequin ; main gauche ouverte devant
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.45], "rot": [-8, 0, 15]}, "spine": [-6, 0, 8], "neck": [4, 0, -14]},
    hand([0.8, 1.0, 0.5], [-12, 28, 0]),
    {"armL": {"sh": [55, 12, -12], "el": 55, "wr": [0, 0, 0], "two": 0}},
    feet([0.8, -0.6, 0], [-0.6, 0.7, 0]),
)
GUARD_LOW = merge(GUARD, {"root": {"pos": [0, 0, -0.55]}, "spine": [-9, 0, 8]}, hand([0.8, 1.05, 0.4], [-12, 24, 0]))
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)

# ---------------- Coups (position de la prise depuis le bassin, orientation de la lame) ----------------
# kind -> phase -> (prise, visée, lacet du corps, lacet du buste, bras gauche)
CUTS = {
    # Coup droit : de haut à droite vers bas à gauche
    "fore": {
        "wind": ([1.0, -0.3, 2.4], [-35, 135, 45], -28, -16, {"sh": [80, 0, 15], "el": 10}),
        "hit": ([0.2, 1.9, 1.2], [8, -12, 45], 6, 4, {"sh": [25, 20, 30], "el": 80}),
        "follow": ([-0.7, 1.1, 0.1], [55, -55, 45], 26, 16, {"sh": [20, 20, 35], "el": 90}),
    },
    # Revers descendant : de haut à gauche vers bas à droite
    "back": {
        "wind": ([-0.5, 0.3, 2.3], [50, 130, -45], 24, 14, {"sh": [20, 20, 30], "el": 90}),
        "hit": ([0.2, 1.9, 1.2], [-10, -12, -45], -6, -4, {"sh": [70, 10, -10], "el": 30}),
        "follow": ([1.0, 1.0, 0.2], [-55, -50, -45], -26, -16, {"sh": [75, 10, -15], "el": 20}),
    },
    # Revers montant : de bas à gauche vers haut à droite
    "rise": {
        "wind": ([-0.6, 0.9, 0.0], [45, -45, -135], 22, 12, {"sh": [20, 20, 30], "el": 90}),
        "hit": ([0.3, 1.9, 1.5], [-8, 18, -135], 0, 0, {"sh": [60, 10, -20], "el": 30}),
        "follow": ([1.0, 0.6, 2.7], [-45, 100, -135], -24, -14, {"sh": [70, 10, -25], "el": 20}),
    },
    # Hachoir : de haut en bas, tout le corps tombe avec
    "chop": {
        "wind": ([0.5, -0.5, 2.9], [-8, 155, 0], -8, -4, {"sh": [110, 0, 20], "el": 10}),
        "hit": ([0.15, 1.9, 1.3], [2, -10, 0], 4, 2, {"sh": [20, 20, 30], "el": 90}),
        "follow": ([0.0, 1.5, 0.2], [5, -50, 0], 10, 6, {"sh": [10, 25, 30], "el": 80}),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw, arm_l = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), {"armL": arm_l})


SWEEP = hand([1.3, 0.5, 1.0], [-90, -4, 90])  # bras tendu à droite, tranchant devant quand il tourne
STYLE = make_style(
    stance, cut_pose, REACH_Y, hand([0.9, 0.5, 1.6], [-20, 80, 30]),
    whirl=merge(SWEEP, {"armL": {"sh": [70, -40, 0], "el": 30}}),
    lash={
        "wind": merge(hand([0.9, -0.7, 0.9], [-160, -10, 90]), {"armL": {"sh": [40, 20, 0], "el": 60}}),
        "hit": merge(hand([1.4, 0.4, 1.1], [-85, 2, 90]), {"armL": {"sh": [-40, 25, 0], "el": 20}}),
        "follow": merge(hand([0.2, 1.6, 1.4], [30, 20, 90]), {"armL": {"sh": [-30, 35, 0], "el": 30}}),
        "flip": hand([1.0, 0.2, 2.3], [-80, 45, 90], full=1),
    },
)

# ---------------- Entrée : moulinet de la machette à côté de lui, bond ----------------
def flourish(c):
    c.k(0.0, merge(STAND, hand([0.9, 0.3, 0.0], [-5, -10, 0], ik=1.0)))
    for t, pitch in ((0.1, 80), (0.2, 180), (0.3, 280), (0.4, 388)):
        c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.15], "rot": [-3, 0, 6]}, "neck": [-6, 0, 10]}),
            "linear", **hand([1.05, 0.45, 0.6], [-8, pitch, 0]))


entry("MacheteEnter", STYLE, flourish, "chop")
guard_loop("MacheteReady", STYLE)

# ---------------- Débroussaillage : taillades larges qui tournent autour du mannequin, hachoir ----------------
f = Flow("MacheteClear", STYLE)
f.cut("fore", 0.23).cut("back", 0.23).cut("fore", 0.23, turn=35).cut("rise", 0.27, up=0.9)
f.cut("chop", 0.37, turn=-35, heavy=True, ev=("Land", "Ground"))
f.cut("back", 0.27, turn=-35).cut("fore", 0.23, turn=35).cut("chop", 0.37, heavy=True)
f.end()

# ---------------- Glissade : il passe au ras du sol, remonte de l'autre côté, retraverse ----------------
f = Flow("MacheteSlide", STYLE)
f.cut("fore", 0.23).through(0.27, low=True).cut("rise", 0.33, up=1.0).cut("chop", 0.37, heavy=True, ev=("Land", "Ground"))
f.cut("back", 0.27).through(0.27).cut("fore", 0.3).cut("rise", 0.23, up=0.4).cut("fore", 0.33, heavy=True)
f.end()

# ---------------- Tornade courte : deux tours, la lame fauche à chaque passage ----------------
f = Flow("MacheteTwister", STYLE)
f.cut("back", 0.23).whirl(2, 0.37, finish="fore").cut("back", 0.27, turn=30).cut("rise", 0.27, turn=-30, up=0.8)
f.cut("chop", 0.37, heavy=True, ev=("Land", "Ground"))
f.end()

# ---------------- x1,5 : huit taillades d'affilée en tournant autour, bond, hachoir ----------------
f = Flow("MacheteClearPlus", STYLE)
f.flurry(["fore", "back"] * 2, 0.17, turn=50).flurry(["fore", "back"] * 2, 0.17, turn=-100)
f.cut("rise", 0.27, turn=50, up=1.4).cut("chop", 0.37, heavy=True, ev=("Land", "Ground"))
f.through(0.3).flurry(["fore", "back"], 0.2).through(0.3).cut("chop", 0.4, heavy=True, ev=("Ground",))
f.end()

# ---------------- x2 : ouragan ; trois tours en l'air, traversées, hachoir ----------------
f = Flow("MacheteHurricane", STYLE)
f.cut("rise", 0.23, up=0.8).whirl(3, 0.3, up=1.5, finish="fore").through(0.27).through(0.3).through(0.3, low=True)
f.cut("rise", 0.3, up=1.0).whirl(2, 0.27, up=1.0, finish="fore").through(0.27).flurry(["fore", "back", "fore"], 0.15)
f.cut("chop", 0.37, heavy=True, ev=("Ground",))
f.end()
