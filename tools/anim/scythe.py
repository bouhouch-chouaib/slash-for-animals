"""Set d'entraînement Faux (doc 05 §5, doc 07 §1 E) : rotation et allonge.

_intent : faux de guerre tenue à deux mains, la droite haute sur le manche, la gauche 1,3 stud plus
bas vers le talon. En garde, manche presque droit à côté de lui, la lame en haut penchée vers l'avant
au-dessus de sa tête (la silhouette de la faucheuse). La lame est perpendiculaire au manche : elle ne
tranche pas en frappant de face, elle ACCROCHE en passant, tirée vers lui ; tous les coups sont des
balayages larges où la lame mène, le corps tourne avec. Le manche long sert aussi d'appui (perche).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
STRIKE_Y = 8.6  # bassin quand il balaie : la lame (3 studs au bout du manche) atteint le mannequin
GAP = WEAPONS["Scythe"]["Gap"]

REAPER = merge(hand([0.5, 0.8, 1.5], [-25, 55, 0]), two(GAP))  # manche dressé, lame au-dessus, vers l'avant
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.35], "rot": [-6, 0, 12]}, "spine": [-4, 0, 6], "neck": [4, 0, -10]},
    REAPER,
    {"armR": {"full": 0}},  # positions de main dans le repère du seul lacet (1 : du corps entier, salto)
    feet([0.7, -0.7, 0], [-0.5, 0.75, 0]),
)
stance = make_stance(GUARD, STRIKE_Y)
# Portée basse en courant : manche en travers devant lui, lame derrière à droite
CARRY = merge(hand([0.6, 0.5, 0.7], [-120, 10, -90]), two(GAP))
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
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), two(GAP))


def windup(c, kind, t, **st):
    c.k(t, cut_pose(kind, "wind", **st), "out")


def cut(c, kind, t, follow=0.1, hit=True, **st):
    c.k(t, cut_pose(kind, "hit", **st), "in")
    c.k(t + follow, cut_pose(kind, "follow", **st), "out")
    if hit:
        c.ev("Hit", t)


def back_to_guard(c, t, y=0.0):
    """Petit moulinet de la faux devant lui, et la garde de faucheuse."""
    c.k(t, merge(stance(y=y, z=-0.45, lean=-6), hand([0.6, 0.9, 1.0], [-90, 40, 0]), two(GAP)), "inout")
    c.k(t + 0.22, merge(stance(y=y, z=-0.5, lean=-6), hand([0.4, 0.7, 1.2], [-55, 60, 0]), two(GAP)), "inout")
    c.k(t + 0.45, merge(GUARD, {"root": {"pos": [0, y, -0.45]}}), "out")
    c.k(t + 0.7, merge(GUARD, {"root": {"pos": [0, y, -0.35]}}))
    return t + 0.7


def spin_turns(c, t, y0, y1, face0, turns, dur, z=-0.5, lift=0.35):
    """Tours sur lui-même (sens inverse des aiguilles) en allant de y0 à y1, bras et faux tendus."""
    face1 = face0 + 360 * turns
    steps = 4 * turns
    for i in range(1, steps + 1):
        u = i / steps
        c.k(t + dur * u, merge(stance(y=y0 + (y1 - y0) * u, face=face0 + (face1 - face0) * u, z=z, lean=-4,
                                      lift=0 if i % 2 == 0 else lift), HELIX), "linear")
    return t + dur, face1


# ---------------- Entrée : moulinet devant lui comme un bâton, talon posé au sol, garde ----------------
c = Clip("ScytheEntry", 1.4, span=(-3, 6))
c.k(0.0, merge(STAND, hand([0.8, 0.5, 0.6], [-15, 75, 0]), {"armL": {"two": 0}}))
for t, pitch in ((0.14, 90), (0.26, 180), (0.38, 270), (0.5, 360), (0.62, 450)):
    c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.15], "rot": [-3, 0, 6]}}, hand([0.45, 1.0, 1.2], [-90, pitch, 0]),
                 {"armL": {"two": 0, "sh": [40, 20, -20], "el": 40}}), "linear")
c.k(0.78, merge(GUARD, {"root": {"pos": [0, 0, -0.6]}}, hand([0.5, 0.8, 1.3], [-25, 60, 0]), two(GAP, 0.0)), "out")
c.k(0.9, merge(GUARD, {"root": {"pos": [0, 0, -0.55]}}, hand([0.5, 0.8, 1.35], [-25, 58, 0]), two(GAP)), "inout")
c.k(1.05, merge(GUARD, {"root": {"pos": [0, 0, -0.45]}}), "inout")
c.k(1.4, GUARD)
c.done()

# ---------------- Garde : la faucheuse, la lame oscille à peine ----------------
c = Clip("ScytheGuard", 1.8, span=(-3, 6), loop=True)
c.k(0.0, GUARD)
c.k(0.9, merge(GUARD, {"root": {"pos": [0, 0, -0.42]}, "spine": [-6, 0, 6]}, hand([0.5, 0.8, 1.45], [-25, 52, 0]), two(GAP)))
c.k(1.8, GUARD)
c.done()


# ---------------- Phrase A : hélice qui avance, la lame accroche le mannequin, il tire ----------------
def helix_phrase(name, turns):
    c = Clip(name, span=(-3, 13))
    c.k(0.0, GUARD)
    t_in = dash(c, 0.0, 0.0, STRIKE_Y - 1.0, brake=False)  # un seul trait jusqu'au mannequin
    c.k(0.6, merge(stance(y=STRIKE_Y - 0.4, z=-0.7, lean=-12, yaw=-60, spine_yaw=-20), hand([1.0, -0.5, 1.0], [-150, 2, 90]), two(GAP)), "out")
    c.ev("Dash", 0.62)
    t, face = spin_turns(c, 0.64, STRIKE_Y - 0.2, STRIKE_Y + 0.6, -60, turns, 0.42 * turns)
    c.ev("DashEnd", t)
    # Dernier quart : la lame se plante derrière lui (dans le dos du mannequin) et il tire
    c.k(t + 0.14, merge(stance(y=STRIKE_Y, face=face + 60, z=-0.7, lean=-10), hand([0.6, 1.1, 1.0], [-25, 0, 90]), two(GAP)), "out")
    c.k(t + 0.3, merge(stance(y=STRIKE_Y - 0.4, face=face + 60, z=-0.75, lean=14, front=(-0.6, 1.2)), hand([0.5, 0.6, 1.0], [-15, 2, 90]), two(GAP)), "out")
    c.k(t + 0.42, merge(stance(y=STRIKE_Y - 0.2, face=face + 60, z=-0.65, lean=4, front=(-0.6, 1.2)), hand([0.55, 0.9, 1.0], [-12, 0, 90]), two(GAP)), "in")
    c.k(t + 0.56, merge(stance(y=STRIKE_Y - 0.6, face=face + 60, z=-0.75, lean=18, front=(-0.6, 1.2)), hand([0.4, 0.4, 1.0], [-20, 4, 90]), two(GAP)), "out")
    c.ev("Hit", t + 0.56)  # arrachée
    # Il se dégage d'un saut arrière, puis rentre à reculons
    c.k(t + 0.72, merge(stance(y=STRIKE_Y - 2.6, z=0.6, lean=14, lift=0.8), hand([0.7, 0.6, 1.3], [-40, 50, 0]), two(GAP)), "out")
    c.ev("Jump", t + 0.58)
    c.k(t + 0.88, merge(stance(y=STRIKE_Y - 3.8, z=-0.7, lean=-6), REAPER), "in")
    c.ev("Land", t + 0.88)
    ta = dash(c, t + 0.88, STRIKE_Y - 3.8, 0.0, carry=REAPER)  # retour à reculons d'un trait
    back_to_guard(c, ta + 0.06)
    HELIX_SHIFT[name] = t_in + 0.06 - 0.6
    c.shift(t_in, HELIX_SHIFT[name])  # la suite part dès l'arrivée de la ruée
    c.done()
    return c


HELIX_SHIFT = {}  # décalage de l'hélice depuis la mesure des Hit (HITS plus bas)
helix_phrase("ScytheHelix", 2)  # les Hit des tours sont posés après mesure (HITS plus bas)
# Palier x1,5 : trois tours
helix_phrase("ScytheHelixPlus", 3)


# ---------------- Phrase B : croissant d'énergie, sur place, d'un grand balayage sauté ----------------
c = Clip("ScytheCrescent", span=(-3, 13))
c.k(0.0, GUARD)
windup(c, "sweep", 0.3, y=0, z=-0.95, lean=-16, back=(0.8, -0.9), front=(-0.65, 0.9))
c.ev("Jump", 0.36)
# En l'air, le grand balayage : le croissant part quand la lame passe devant lui
c.k(0.5, merge(stance(y=0.6, z=0.9, lean=0, yaw=-30, lift=0.8), HELIX), "in")
cut(c, "sweep", 0.58, follow=0.14, hit=False, y=0.9, z=1.0, lean=2, lift=0.8)
c.ev("Crescent", 0.58).ev("Hit", 0.88)
c.k(0.86, merge(cut_pose("sweep", "follow", y=1.2, z=-0.8, lean=-14), {"root": {"rot": [-14, 0, 70]}}), "in")
c.ev("Land", 0.86)
c.k(1.2, merge(cut_pose("sweep", "follow", y=1.2, z=-0.7, lean=-10)), "inout")
back_to_guard(c, 1.4, y=0.4)
c.k(2.35, GUARD)
c.done()


# ---------------- Phrase C : saut à la perche par-dessus le mannequin, fauchée en passant ----------------
c = Clip("ScytheVault", span=(-3, 21))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 7.6, brake=False)
# Il plante la lame dans le sol devant le socle, mains hautes sur le manche
c.k(0.62, merge(stance(y=9.0, z=0.25, lean=-22), hand([0.3, 0.8, 1.2], [0, -50, 0]), two(GAP)), "out")
c.ev("Jump", 0.64)
# Il monte en équilibre sur les mains au bout du manche dressé (repère du corps entier : il est à l'envers)
c.k(0.84, merge(stance(y=10.4, z=1.8, lean=-100, lift=0.8), hand([0.25, 0.3, 2.8], [0, 90, 0], full=1), two(GAP)), "out")
c.k(1.0, merge(stance(y=11.3, z=4.0, lean=-180, lift=0.6), hand([0.25, 0.0, 2.9], [0, 90, 0], full=1), two(GAP)), "linear")
# Il bascule par-dessus le mannequin, arrache la faux et le fauche dans le dos en passant
c.k(1.18, merge(stance(y=14.0, z=4.4, lean=-250, lift=0.8), hand([0.0, -0.3, 1.5], [0, -140, 0], full=1), two(GAP)), "linear")
c.ev("Hit", 1.18)
c.k(1.36, merge(stance(y=17.0, z=2.2, lean=-320, lift=0.9), hand([0.4, 0.8, 2.0], [0, 100, 0], full=1), two(GAP)), "linear")
c.k(1.5, merge(stance(y=18.6, z=-0.85, lean=-380, face=0), REAPER), "out")
c.ev("Land", 1.5)
# Il se retourne et rentre d'un trait en contournant le mannequin par la droite
c.k(1.64, merge(stance(y=18.6, z=-0.55, face=90), CARRY), "inout")
c.k(1.76, merge(stance(y=18.6, z=-0.45, face=180), CARRY), "out")
ta = dash(c, 1.76, 18.6, 0.3, face=180, via=(-3.4, 12.0))
turn_keys(c, stance, ta + 0.04, ta + 0.3, 180, 180, y=0.3, z=-0.5, armR=CARRY["armR"], armL=CARRY["armL"])
back_to_guard(c, ta + 0.4)
c.shift(t_in, t_in + 0.08 - 0.62)
c.done()


# ---------------- Tour : la faux roule autour de sa nuque ----------------
c = Clip("ScytheTrick", 2.4, span=(-3, 6))
c.k(0.0, GUARD)
c.k(0.18, merge(stance(y=0, z=-0.5, lean=-4), hand([0.5, 0.2, 1.9], [-90, 4, 0]), two(GAP)), "out")
c.k(0.28, merge(stance(y=0, z=-0.5, lean=-4), hand([0.55, 0.2, 1.9], [-90, 4, 0]), {"armL": {"two": 0, "sh": [30, 10, 30], "el": 40}}), "out")
c.ev("Roll", 0.3)
ARMS_OUT = merge(hand([1.6, 0.2, 1.7], [0, 0, 0]), hand_l([-1.6, 0.2, 1.7], [0, 0, 0]), {"armL": {"two": 0}})
c.k(0.5, merge(stance(y=0, z=-0.45, lean=-2), ARMS_OUT), "out", neck=[-10, 0, 0])
c.k(1.1, merge(stance(y=0, z=-0.4, lean=0), ARMS_OUT), "inout", neck=[-14, 0, 0])
c.k(1.3, merge(stance(y=0, z=-0.45, lean=-2), hand([0.6, 0.3, 1.8], [-90, 4, 0]), {"armL": {"ik": 0, "two": 0, "sh": [20, 10, 10], "el": 30}}), "in")
c.ev("Catch", 1.32)
c.k(1.6, merge(stance(y=0, z=-0.5, lean=-4), hand([0.6, 0.8, 1.2], [-70, 40, 0]), two(GAP)), "inout")
back_to_guard(c, 1.7)
c.done()


# ---------------- Palier x2 : cercle de croissants, il tourne sur place et en lâche à chaque tour ----------------
c = Clip("ScytheCircle", span=(-3, 13))
c.k(0.0, GUARD)
c.k(0.26, merge(stance(y=0, z=-0.9, lean=-12, yaw=-60, spine_yaw=-20), hand([1.0, -0.5, 1.0], [-150, 2, 90]), two(GAP)), "out")
t, face = spin_turns(c, 0.3, 0.0, 0.0, -60, 3, 1.26, z=-0.55, lift=0.3)
# Dernier tour sauté, plus large
c.k(t + 0.14, merge(stance(y=0.4, face=face + 90, z=1.0, lean=0, lift=0.9), HELIX), "linear")
c.k(t + 0.28, merge(stance(y=0.8, face=face + 180, z=1.2, lean=0, lift=0.9), HELIX), "linear")
c.k(t + 0.42, merge(stance(y=1.0, face=face + 270, z=0.6, lean=0, lift=0.7), HELIX), "linear")
c.k(t + 0.58, merge(stance(y=1.0, face=face + 360, z=-0.85, lean=-14), hand([0.6, 1.1, 1.0], [-25, 0, 90]), two(GAP)), "out")
c.ev("Jump", t + 0.04).ev("Land", t + 0.58)
c.k(t + 0.9, merge(stance(y=1.0, face=face + 360, z=-0.7, lean=-10), hand([0.6, 1.0, 1.05], [-25, 2, 90]), two(GAP)), "inout")
back_to_guard(c, t + 1.06, y=0.6)
c.k(t + 2.0, GUARD)
c.done()


# Passages de la lame sur le mannequin (tours de l'hélice), et lâchers de croissants (cercle) : mesurés
HITS = {"ScytheHelix": [0.7667, 1.2, 1.6333], "ScytheHelixPlus": [0.7667, 1.2, 1.6333, 2.0333]}  # le dernier : la lame accroche
CRESCENTS = {"ScytheCircle": [0.4333, 0.8667, 1.2667, 1.7667]}  # instant du lâcher ; le Hit arrive 0,3 s plus tard
for clip_name, hits in HITS.items():
    for h in hits:
        CLIPS[clip_name]["events"].append(["Hit", snap(h + HELIX_SHIFT[clip_name])])
for clip_name, times in CRESCENTS.items():
    for h in times:
        CLIPS[clip_name]["events"].append(["Crescent", snap(h)])
        CLIPS[clip_name]["events"].append(["Hit", snap(h + 0.3)])
for clip_name in list(HITS) + list(CRESCENTS):
    CLIPS[clip_name]["events"].sort(key=lambda e: e[1])


# ---------------- Sortie (QUITTER) : la faux passe dans son dos ----------------
c = Clip("ScytheExit", 1.5, span=(-3, 6))
c.k(0.0, GUARD)
c.k(0.3, merge(STAND, {"root": {"rot": [0, 0, 8]}}, hand([0.5, 0.8, 1.5], [-25, 55, 0]), two(GAP, 0.6)), "inout")
c.k(0.62, merge(STAND, {"root": {"rot": [0, 0, 4]}}, hand([0.5, -0.1, 2.0], [20, 150, 0]), {"armL": {"two": 0}}), "inout")
c.ev("Sheathe", 0.66)
c.k(0.95, merge(STAND, {"armR": {"ik": 0}}), "out")
c.k(1.5, merge(STAND, {"armR": {"ik": 0}}))
c.done()
