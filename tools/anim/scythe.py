"""Set d'entraînement Faux (doc 05 §5, doc 07 §1 E) : rotation et allonge.

_intent : faux de guerre tenue à deux mains, la droite haute sur le manche, la gauche 1,3 stud plus
bas vers le talon. En garde, manche presque droit à côté de lui, la lame en haut penchée vers l'avant
au-dessus de sa tête (la silhouette de la faucheuse). La lame est perpendiculaire au manche : elle ne
tranche pas en frappant de face, elle ACCROCHE en passant, tirée vers lui ; tous les coups sont des
balayages larges où la lame mène, le corps tourne avec, sans jamais casser la rotation (common.Flow).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
REACH_Y = 5.0  # du bassin au mannequin quand il balaie : la lame (3 studs au bout du manche) l'atteint
GAP = WEAPONS["Scythe"]["Gap"]

REAPER = merge(hand([0.5, 0.8, 1.5], [-25, 55, 0]), two(GAP))  # manche dressé, lame au-dessus, vers l'avant
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.35], "rot": [-6, 0, 12]}, "spine": [-4, 0, 6], "neck": [4, 0, -10]},
    REAPER,
    {"armR": {"full": 0}},  # positions de main dans le repère du seul lacet (1 : du corps entier, salto)
    feet([0.7, -0.7, 0], [-0.5, 0.75, 0]),
)
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)
# Bras tendus à droite pour tourner : manche à plat vers l'extérieur, lame devant (sens inverse des aiguilles)
HELIX = merge(hand([1.0, 0.4, 1.0], [-85, 2, 90]), two(GAP))

# ---------------- Balayages ----------------
# kind -> phase -> (prise, visée, lacet du corps, lacet du buste)
CUTS = {
    # De droite à gauche, la lame mène vers la gauche
    "sweep": {
        "wind": ([1.1, -0.4, 1.1], [-130, 4, 90], -45, -20),
        "hit": ([0.5, 1.0, 1.05], [-25, 0, 90], 0, 0),
        "follow": ([-0.9, 0.7, 1.0], [60, -4, 90], 45, 20),
    },
    # Revers, de gauche à droite, la lame mène vers la droite
    "back": {
        "wind": ([-0.9, 0.6, 1.2], [70, 4, -90], 45, 20),
        "hit": ([-0.5, 1.0, 1.1], [25, 0, -90], 0, 0),
        "follow": ([1.0, 0.4, 1.0], [-90, -4, -90], -45, -20),
    },
    # Fauchée de haut en bas : la lame tombe sur lui et l'accroche
    "reap": {
        "wind": ([0.4, -0.2, 2.5], [0, 135, 0], 0, 0),
        "hit": ([0.3, 1.2, 1.5], [0, 22, 0], 0, 0),
        "follow": ([0.3, 1.0, 0.8], [0, -10, 0], 0, 0),
    },
    # Remontée : la pointe accroche par en dessous et soulève
    "rise": {
        "wind": ([0.7, 0.3, 0.6], [-20, -60, 180], -20, -10),
        "hit": ([0.4, 1.5, 0.9], [-5, -20, 180], 4, 2),
        "follow": ([0.4, 0.5, 2.5], [0, 95, 180], 18, 8),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), two(GAP))


FREE = {"armL": {"two": 0, "sh": [60, -40, 0], "el": 30}}  # bras gauche écarté, faux d'une main
STYLE = make_style(
    stance, cut_pose, REACH_Y, merge(hand([0.6, 0.4, 1.8], [-30, 80, 20]), two(GAP)),
    whirl=HELIX, blade=-60, whirl_reach=3.9, follow=0.12,
    lash={
        "wind": merge(hand([0.9, -0.6, 1.0], [-150, 0, 90]), FREE),
        "hit": merge(hand([0.8, 0.8, 1.1], [-150, 0, 90]), FREE),
        "follow": merge(hand([0.5, 1.2, 1.3], [-10, 30, 90]), two(GAP)),
        "flip": merge(hand([0.7, 0.4, 1.5], [-150, 25, 90], full=1), FREE),
    },
)


# ---------------- Entrée : moulinet devant lui comme un bâton, bond, elle tombe sur lui ----------------
def flourish(c):
    c.k(0.0, merge(STAND, hand([0.5, 0.9, 1.2], [-90, 60, 0]), {"armL": {"two": 0}}))
    for t, pitch in ((0.1, 180), (0.2, 290), (0.3, 400), (0.4, 480)):
        c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.2], "rot": [-3, 0, 6]}}, hand([0.45, 1.0, 1.3], [-60, pitch, 0]),
                     {"armL": {"two": 0, "sh": [40, 20, -20], "el": 40}}), "linear")


entry("ScytheEnter", STYLE, flourish, "reap", t_dash=0.5, dt=0.23)
guard_loop("ScytheReady", STYLE, 1.6)

# ---------------- Moisson : balayages croisés, la pointe soulève, puis tombe ----------------
f = Flow("ScytheHarvest", STYLE)
f.cut("sweep", 0.33).cut("back", 0.33, turn=30).cut("sweep", 0.33, turn=-30).cut("rise", 0.37, up=1.4)
f.cut("reap", 0.43, heavy=True, ev=("Land", "Ground")).cut("back", 0.37).cut("sweep", 0.37, heavy=True)
f.end()

# ---------------- Hélice : deux tours, la lame accroche à chaque passage ----------------
f = Flow("ScytheWhirl", STYLE)
f.cut("back", 0.33).whirl(2, 0.4, finish="sweep").cut("back", 0.37).whirl(1, 0.37, up=1.0, finish="sweep")
f.cut("reap", 0.43, heavy=True, ev=("Ground",))
f.end()

# ---------------- Voltige : salto au-dessus de l'épaule du mannequin, fauchée dans le dos ----------------
f = Flow("ScytheLeap", STYLE)
f.cut("sweep", 0.33).flip(0.43, high=3.2, side=2.6).cut("reap", 0.43, heavy=True, ev=("Ground",)).cut("back", 0.33).through(0.37, side=2.8)
f.cut("sweep", 0.37).cut("reap", 0.4, heavy=True, ev=("Ground",))
f.end()

# ---------------- x1,5 : moisson en ronde ----------------
f = Flow("ScytheHarvestPlus", STYLE)
f.flurry(["sweep", "back", "sweep", "back"], 0.28, turn=60).whirl(3, 0.33, finish="sweep", drift=-60)
f.cut("rise", 0.33, up=1.6).cut("reap", 0.4, heavy=True, ev=("Land", "Ground")).through(0.33, side=2.8).through(0.33, side=2.8)
f.cut("reap", 0.37, heavy=True, ev=("Ground",))
f.end()

# ---------------- x2 : faucheuse ; quatre tours en l'air, voltiges, moisson ----------------
f = Flow("ScytheReaper", STYLE)
f.cut("rise", 0.3, up=1.2).whirl(4, 0.3, up=1.8, finish="sweep").flip(0.37, high=3.2, side=2.6).cut("reap", 0.4, heavy=True, ev=("Ground",))
f.through(0.33, side=2.8).whirl(2, 0.3, up=0.8, finish="sweep").cut("rise", 0.33, up=1.6).cut("reap", 0.4, heavy=True, ev=("Land", "Ground"))
f.end()
