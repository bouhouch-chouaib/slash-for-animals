"""Set d'entraînement Machette (doc 05 §5, doc 07 §1 E) : brute de jungle.

_intent : machette tenue à une main, prise marteau ; au repos lame inclinée vers le haut et l'avant
depuis une main basse ; les coups sont des taillades diagonales portées par tout le bras et la
rotation du buste, de haut à droite vers bas à gauche (coup droit), l'inverse en revers. Il va au
mannequin et en revient d'une seule ruée (common.dash).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
import math

STRIKE_Y = 9.8  # bassin quand il frappe : la lame (3,3 studs) atteint le mannequin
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
stance = make_stance(GUARD, STRIKE_Y)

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
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw, arm_l = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), {"armL": arm_l})


def windup(c, kind, t, **st):
    c.k(t, cut_pose(kind, "wind", **st), "out")


def cut(c, kind, t, follow=0.08, **st):
    """Coup qui touche à t (accélère jusqu'à l'impact), puis l'accompagnement."""
    c.k(t, cut_pose(kind, "hit", **st), "in")
    c.k(t + follow, cut_pose(kind, "follow", **st), "out")
    c.ev("Hit", t)


# ---------------- Pas : il marche et court vraiment ----------------
CARRY = hand([0.85, 0.7, 0.6], [-10, 15, 0])  # machette portée en courant


# ---------------- Entrée : moulinet de la machette à côté de lui, puis garde ----------------
c = Clip("MacheteEntry", 1.1, span=(-3, 4))
c.k(0.0, merge(STAND, hand([0.9, 0.3, 0.0], [-5, -10, 0], ik=1.0)))
# Moulinet : la lame fait un tour complet à côté de sa jambe, le poignet souple
for t, pitch in ((0.16, 60), (0.28, 150), (0.4, 240), (0.52, 330), (0.64, 388)):
    c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [-3, 0, 6]}, "neck": [-6, 0, 10]}),
        "linear" if t < 0.6 else "out", **hand([1.05, 0.45, 0.6], [-8, pitch, 0]))
c.k(0.82, merge(GUARD, {"root": {"pos": [0, 0, -0.7]}, "spine": [-12, 0, 8]}), "in", **hand([0.8, 1.0, 0.4], [-12, 388, 0]))
c.k(1.1, merge(GUARD, hand([0.8, 1.0, 0.5], [-12, 388, 0])))
c.done()

# ---------------- Garde : respiration en boucle ----------------
c = Clip("MacheteGuard", 1.4, span=(-3, 4), loop=True)
c.k(0.0, GUARD)
c.k(0.7, merge(GUARD_LOW, {"armL": {"sh": [52, 12, -10]}}))
c.k(1.4, GUARD)
c.done()


# ---------------- Phrase A : il avance à grands pas et débroussaille (deux taillades, un revers) ----------------
def clear_phrase(name, kinds):
    c = Clip(name, span=(-3, 13))
    c.k(0.0, GUARD)
    t = dash(c, 0.0, 0.0, STRIKE_Y - 0.2)
    windup(c, kinds[0], t + 0.06, y=STRIKE_Y - 0.2)
    t += 0.18
    for i, kind in enumerate(kinds):
        cut(c, kind, t, y=STRIKE_Y)
        nxt = kinds[i + 1] if i + 1 < len(kinds) else None
        if nxt:
            windup(c, nxt, t + 0.16, y=STRIKE_Y)
            t += 0.26
    # Retour au cercle d'une ruée à reculons, face au mannequin
    t += 0.14
    c.k(t, merge(stance(y=STRIKE_Y, z=-0.5), CARRY))
    dash_home(c, t, STRIKE_Y)
    return c.done()


clear_phrase("MacheteClear", ["fore", "fore", "rise"])
# Palier x1.5 : la même, quatre taillades avant le revers
clear_phrase("MacheteClearPlus", ["fore", "back", "fore", "back", "rise"])


# ---------------- Phrase B : glissade au sol puis coup montant ----------------
c = Clip("MacheteSlide", span=(-3, 13))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 4.2, brake=False)
# Glissade sur la hanche, pieds devant, machette en arrière
c.k(0.44, merge(GUARD, {"root": {"pos": [0, 5.4, -1.35], "rot": [28, 0, 0]}, "spine": [-24, 0, 0], "neck": [18, 0, 0]},
                hand([0.9, -0.3, 0.2], [-30, -20, -135]), feet([0.45, 7.0, 0.1], [-0.5, 6.2, 0.05])), "out",
    armL={"sh": [40, 40, 0], "el": 20})
c.ev("Slide", 0.42)
c.k(0.8, merge(GUARD, {"root": {"pos": [0, STRIKE_Y - 1.6, -1.4], "rot": [24, 0, 0]}, "spine": [-24, 0, 0], "neck": [18, 0, 0]},
               hand([0.6, 0.2, 0.0], [40, -45, -135]), feet([0.45, STRIKE_Y - 0.1, 0.1], [-0.5, STRIKE_Y - 0.8, 0.05])), "out",
    armL={"sh": [40, 40, 0], "el": 20})
c.ev("SlideEnd", 0.78)
# Il se relève d'un coup et taille vers le haut en sautant
c.k(0.9, merge(stance(y=STRIKE_Y - 0.8, z=-1.0, lean=-26), hand(*CUTS["rise"]["wind"][:2])), "out", armL={"sh": [20, 20, 30], "el": 90})
c.k(1.0, merge(stance(y=STRIKE_Y - 0.4, z=0.35, lean=4, lift=0.5), hand(*CUTS["rise"]["hit"][:2])), "in", armL={"sh": [60, 10, -20], "el": 30})
c.ev("Hit", 1.0).ev("Jump", 0.94)
c.k(1.14, merge(stance(y=STRIKE_Y - 0.6, z=0.7, lean=8, lift=0.7), hand(*CUTS["rise"]["follow"][:2])), "out", armL={"sh": [70, 10, -25], "el": 20})
c.k(1.3, merge(stance(y=STRIKE_Y - 0.8, z=-0.75), CARRY), "in")
c.ev("Land", 1.3)
dash_home(c, 1.3, STRIKE_Y - 0.8)
c.shift(t_in, t_in + 0.06 - 0.44)  # la glissade part dès la fin de la ruée
c.done()


# ---------------- Phrase C : frappe sautée, lame plantée, arrachée ----------------
c = Clip("MacheteChop", span=(-3, 13))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 6.6, brake=False)
c.k(0.56, merge(stance(y=7.0, z=-0.9, lean=-22), hand([0.8, 0.4, 1.2], [-20, 60, 45])), "out", armL={"sh": [80, 0, 10], "el": 10})
c.ev("Jump", 0.56)
# En l'air : machette haut derrière la tête
c.k(0.74, merge(stance(y=8.6, z=1.6, lean=6, lift=1.4), hand([0.6, -0.4, 3.0], [-15, 150, 30])), "out", armL={"sh": [100, 0, 20], "el": 10})
# Il retombe et l'abat : elle se plante dans le mannequin
c.k(0.86, merge(stance(y=STRIKE_Y, z=-0.75, lean=-22), hand([0.2, 2.0, 1.7], [4, -18, 30])), "in", armL={"sh": [20, 20, 30], "el": 90})
c.ev("Hit", 0.86).ev("Land", 0.86)
# Elle résiste : deux coups de reins en arrière, le bras tendu reste sur la lame
c.k(1.02, merge(stance(y=STRIKE_Y - 0.2, z=-0.6, lean=6, front=(-0.6, 1.4)), hand([0.25, 2.2, 1.6], [4, -18, 30])), "out",
    armL={"sh": [70, 0, -10], "el": 40})
c.k(1.14, merge(stance(y=STRIKE_Y - 0.1, z=-0.75, lean=-6, front=(-0.6, 1.4)), hand([0.2, 2.05, 1.65], [4, -18, 30])), "inout")
c.k(1.28, merge(stance(y=STRIKE_Y - 0.3, z=-0.55, lean=10, front=(-0.6, 1.4)), hand([0.25, 2.3, 1.55], [4, -18, 30])), "out")
# Arrachée d'un grand revers qui remonte
c.k(1.4, merge(stance(y=STRIKE_Y - 0.4, z=-0.4, lean=4, yaw=-20, spine_yaw=-12), hand([0.9, 1.3, 2.6], [-40, 80, -135])), "in",
    armL={"sh": [40, 30, 20], "el": 60})
c.ev("Hit", 1.36)
# Machette sur l'épaule, ruée à reculons jusqu'au cercle
SHOULDER = hand([0.7, 0.1, 2.2], [0, 160, 90])
c.k(1.56, merge(stance(y=STRIKE_Y - 0.5, z=-0.5), SHOULDER), "inout", armL={"sh": [10, 10, 10], "el": 20})
dash_home(c, 1.56, STRIKE_Y - 0.5, carry=SHOULDER)
c.shift(t_in, t_in + 0.06 - 0.56)  # l'appel du saut suit la ruée
c.done()


# ---------------- Tour : il tapote le plat de la lame au sol, la fait sauter sur l'épaule ----------------
c = Clip("MacheteTrick", 2.0, span=(-3, 5))
c.k(0.0, GUARD)
FLAT = [-5, -32, 90]  # plat de la lame vers le sol
c.k(0.24, merge(stance(y=0, z=-0.9, lean=-24, back=(0.8, -0.6), front=(-0.6, 0.7)), hand([0.7, 1.1, -0.3], [-5, -5, 90])), "out",
    armL={"sh": [30, 10, 20], "el": 70}, neck=[14, 0, -6])
for t_up, t_tap in ((0.32, 0.42), (0.56, 0.66)):
    c.k(t_up, merge(stance(y=0, z=-0.9, lean=-24, back=(0.8, -0.6), front=(-0.6, 0.7)), hand([0.7, 1.1, -0.2], [-5, 0, 90])), "out")
    c.k(t_tap, merge(stance(y=0, z=-0.95, lean=-25, back=(0.8, -0.6), front=(-0.6, 0.7)), hand([0.7, 1.1, -0.45], FLAT)), "in")
    c.ev("Ground", t_tap)
# Petit coup de poignet : elle saute, il la rattrape sur l'épaule
c.k(0.82, merge(stance(y=0, z=-0.5, lean=-8), hand([0.8, 0.9, 0.9], [-5, 90, 90])), "in")
c.k(1.0, merge(stance(y=0, z=-0.3, lean=-2), hand([0.7, 0.1, 2.2], [0, 160, 90])), "out", armL={"sh": [10, 10, 10], "el": 20}, neck=[-6, 0, -20])
c.k(1.5, merge(stance(y=0, z=-0.35, lean=-2), hand([0.7, 0.1, 2.15], [0, 162, 90])), "inout", neck=[-2, 0, -26])
c.k(1.76, merge(GUARD, hand([0.8, 1.0, 0.45], [-12, 388, 0])), "inout")
c.k(2.0, merge(GUARD, hand([0.8, 1.0, 0.5], [-12, 388, 0])))
c.done()


# ---------------- Palier x2 : tornade de trois tours, la machette tendue ----------------
c = Clip("MacheteTornado", span=(-3, 13))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 7.6, brake=False)
SWEEP = hand([1.3, 0.5, 1.0], [-90, -4, 90])  # bras tendu à droite, tranchant devant quand il tourne
c.k(0.58, merge(stance(y=8.4, z=-0.75, lean=-14, yaw=-40), hand([1.0, -0.4, 1.1], [-130, 0, 90])), "out", armL={"sh": [80, -10, 30], "el": 10})
c.ev("Dash", 0.6)
# Trois tours en avançant ; la lame passe devant le mannequin quand il regarde à gauche (+90)
t0, t1 = 0.6, 1.68
for i in range(1, 13):
    u = i / 12
    face = -30 + 1110 * u
    y = 8.4 + (STRIKE_Y - 8.4) * min(1, u * 12)
    c.k(t0 + (t1 - t0) * u, merge(stance(y=y, face=face, z=-0.45, lean=-6, lift=0 if i % 2 == 0 else 0.4), SWEEP),
        "linear" if i < 12 else "out", armL={"sh": [70, -40, 0], "el": 30})
# La lame passe devant le mannequin à chaque tour (instants mesurés par probe/gaps)
c.ev("Hit", 0.7).ev("Hit", 1.0667).ev("Hit", 1.4)
c.ev("DashEnd", 1.7)
# Dernier tour : il se plante face au mannequin, puis rentre à reculons
c.k(1.86, merge(stance(y=STRIKE_Y, face=0, z=-0.8, lean=-16), hand([0.9, 1.4, 0.6], [-30, 10, 45])), "out", armL={"sh": [60, 10, -10], "el": 50})
c.ev("Land", 1.8)
dash_home(c, 1.9, STRIKE_Y)
c.shift(t_in, t_in + 0.04 - 0.58)  # la tornade part dans l'élan de la ruée
c.done()


# ---------------- Sortie (QUITTER) : il essuie la lame sur son avant-bras et la range à la hanche ----------------
c = Clip("MacheteExit", 1.3, span=(-3, 4))
c.k(0.0, GUARD)
c.k(0.25, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [0, 0, 10]}, "neck": [10, 0, 10]}), "out",
    **hand([0.0, 1.2, 1.3], [80, 0, 90]), armL={"sh": [80, 10, -60], "el": 80})
c.k(0.55, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [0, 0, 10]}, "neck": [10, 0, 10]}), "inout",
    **hand([0.9, 1.0, 1.3], [80, 0, 90]), armL={"sh": [80, 10, -60], "el": 80})
c.k(0.85, merge(STAND, {"root": {"rot": [0, 0, 4]}}), "inout", **hand([0.9, -0.1, -0.2], [180, -60, 0]))
c.ev("Sheathe", 0.85)
c.k(1.3, merge(STAND, {"armR": {"ik": 0}}))
c.done()
