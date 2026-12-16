"""Set d'entraînement Épée géante (doc 05 §5, doc 07 §1 E) : le poids, qui ne s'arrête plus.

_intent : épée à deux mains plus longue que lui ; la droite contre la garde, la gauche au bout du
manche. En garde, tenue basse devant lui à droite, la pointe presque au sol : on sent qu'elle pèse.
Les coups partent des hanches et de tout le corps ; l'arme arrive en dernier et continue après
l'impact : cet élan sert au coup suivant, il ne la freine jamais (common.Flow). Coups moins nombreux
que les autres armes mais bien plus lourds.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
REACH_Y = 5.2  # du bassin au mannequin quand il frappe : la lame (5,4 studs) l'atteint
GAP = WEAPONS["Greatsword"]["Gap"]

LOW = hand([0.45, 1.0, 0.4], [-15, -15, 0])  # garde basse, pointe près du sol devant à droite
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.55], "rot": [-8, 0, 10]}, "spine": [-8, 0, 4], "neck": [6, 0, -10]},
    LOW,
    two(GAP),
    feet([0.75, -0.85, 0], [-0.6, 0.8, 0]),
)
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)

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
    # Retour du fauchage, de gauche à droite
    "back": {
        "wind": ([-1.0, 0.3, 1.3], [125, 4, -90], 42, 20),
        "hit": ([0.1, 1.6, 1.2], [-5, 0, -90], -4, -2),
        "follow": ([1.1, -0.2, 1.3], [-120, 4, -90], -42, -20),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), two(GAP))


FREE = {"armL": {"two": 0, "sh": [60, -40, 0], "el": 30}}  # bras gauche écarté, l'épée d'une main
STYLE = make_style(
    stance, cut_pose, REACH_Y, merge(hand([0.4, 0.5, 1.6], [-20, 105, 30]), two(GAP)),
    whirl=merge(hand([1.25, 0.5, 1.1], [-75, -4, 90]), two(GAP)), blade=-75, follow=0.13,
    lash={
        "wind": merge(hand([1.0, -0.7, 0.8], [-160, -14, 110]), FREE),
        "hit": merge(hand([1.2, 0.4, 1.1], [-82, 0, 90]), two(GAP)),
        "follow": merge(hand([0.2, 1.4, 1.4], [30, 30, 90]), two(GAP)),
        "flip": merge(hand([0.7, 0.3, 2.2], [-80, 45, 90], full=1), FREE),
    },
)


# ---------------- Entrée : l'épée bascule de l'épaule, bond, elle s'abat ----------------
def flourish(c):
    c.k(0.0, merge(STAND, hand([0.6, 0.25, 2.0], [28, 170, 90]), {"armL": {"two": 0}}))
    c.k(0.26, merge(stance(y=0, z=-0.4, lean=-2), hand([0.3, 0.9, 1.2], [0, 20, 40]), two(GAP)), "strike")


entry("GreatswordEnter", STYLE, flourish, "slam", t_dash=0.46, dt=0.27)
guard_loop("GreatswordReady", STYLE, 1.6)

# ---------------- Marteau : fauchage, retour, montant qui le soulève, l'épée s'abat ----------------
f = Flow("GreatswordHammer", STYLE)
f.cut("sweep", 0.37).cut("back", 0.4).cut("rise", 0.4, up=1.5).cut("slam", 0.47, heavy=True, ev=("Land", "Ground"))
f.cut("rise", 0.43).cut("slam", 0.43, heavy=True, ev=("Ground",))
f.end()

# ---------------- Toupie : deux tours emportés, elle finit dans le mannequin ----------------
f = Flow("GreatswordWheel", STYLE)
f.cut("back", 0.37).whirl(2, 0.45, finish="sweep").cut("rise", 0.47, up=1.0).cut("slam", 0.47, heavy=True, ev=("Land", "Ground"))
f.end()

# ---------------- Charge : il traverse lame traînante, se retourne et abat, retraverse ----------------
f = Flow("GreatswordPlow", STYLE)
f.cut("sweep", 0.37).through(0.4, side=2.4).cut("slam", 0.47, heavy=True, ev=("Ground",)).through(0.43, side=2.4)
f.cut("slam", 0.47, heavy=True, ev=("Ground",))
f.end()

# ---------------- x1,5 : marteau enragé ----------------
f = Flow("GreatswordHammerPlus", STYLE)
f.cut("sweep", 0.33).cut("back", 0.33, turn=30).cut("sweep", 0.33, turn=-30).whirl(1, 0.4, finish="sweep")
f.cut("rise", 0.4, up=1.8).cut("slam", 0.43, heavy=True, ev=("Land", "Ground")).through(0.4, side=2.4)
f.cut("rise", 0.43, up=1.2).cut("slam", 0.43, heavy=True, ev=("Land", "Ground")).through(0.4, side=2.4)
f.cut("slam", 0.43, heavy=True, ev=("Ground",))
f.end()

# ---------------- x2 : cataclysme ; toupie en l'air, quatre abattus ----------------
f = Flow("GreatswordCataclysm", STYLE)
f.cut("rise", 0.33, up=1.2).whirl(3, 0.36, up=1.7, finish="sweep").cut("rise", 0.37, up=2.0)
f.cut("slam", 0.43, heavy=True, ev=("Land", "Ground")).through(0.37, side=2.4).flip(0.43, high=3.2)
f.cut("slam", 0.4, heavy=True, ev=("Ground",)).cut("back", 0.37).whirl(1, 0.36, finish="sweep")
f.cut("slam", 0.43, heavy=True, ev=("Ground",))
f.end()
