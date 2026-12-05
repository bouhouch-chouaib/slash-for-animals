"""Set d'entraînement Doubles lames (doc 05 §5, doc 07 §1 E) : rythme et acrobaties.

_intent : une lame courte dans chaque main, prise marteau ; en garde les deux mains devant, lames
inclinées vers le haut et l'avant, légèrement croisées. Les coups alternent droite et gauche en
diagonale, très vite, portés par la rotation des épaules (un tambour) ; les finales croisent les deux
lames en X. Beaucoup d'air : vrilles (tours sur lui-même en sautant, bras écartés, lames vers
l'extérieur), roue, saltos arrière.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
STRIKE_Y = 10.2  # bassin quand il frappe : les lames (2,7 studs) atteignent le mannequin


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
stance = make_stance(GUARD, STRIKE_Y)
CARRY = both([0.75, 0.5, 0.6], [-20, -10, 0])  # en courant : lames basses, pointes vers l'arrière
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


def drum(c, t, n, every=0.15, **st):
    """Tambour : n diagonales alternées droite/gauche, une toutes les `every` secondes."""
    c.k(t, strike_pose("R", "wind", **st), "out")
    for i in range(n):
        side = "R" if i % 2 == 0 else "L"
        other = "L" if side == "R" else "R"
        th = t + 0.08 + i * every
        c.k(th, strike_pose(side, "hit", **st), "in")
        c.ev("Hit", th)
        # Pendant que l'une accompagne, l'autre s'arme
        if i + 1 < n:
            c.k(th + every * 0.55, strike_pose(other, "wind", **st), "out")
        else:
            c.k(th + 0.07, strike_pose(side, "follow", **st), "out")
    return t + 0.08 + (n - 1) * every + 0.07


def cross_x(c, t, y=STRIKE_Y, z=-0.5):
    """Finale en X : les deux lames montent, puis tombent ensemble en se croisant."""
    c.k(t, merge(stance(y=y, z=z + 0.1, lean=4), both(*FORE["wind"])), "out")
    c.k(t + 0.12, merge(stance(y=y, z=z - 0.1, lean=-14), both(*FORE["hit"])), "in")
    c.ev("Hit", t + 0.12)
    c.k(t + 0.22, merge(stance(y=y, z=z - 0.25, lean=-20), both(*FORE["follow"])), "out")
    return t + 0.22


def backflips(c, t, y0, y1, n=2):
    """n saltos arrière de y0 à y1 ; renvoie l'instant de la dernière réception."""
    for i in range(n):
        ya = y0 + (y1 - y0) * (i + 0.5) / n
        yb = y0 + (y1 - y0) * (i + 1) / n
        c.k(t + 0.06, merge(stance(y=y0 + (y1 - y0) * i / n, z=-0.9, lean=-10), CARRY), "out")
        c.ev("Jump", t + 0.08)
        c.k(t + 0.2, merge(stance(y=ya, z=1.8, lean=180, lift=1.2), CARRY), "linear")
        c.k(t + 0.36, merge(stance(y=yb, z=-0.8, lean=350), CARRY), "out")
        c.ev("Land", t + 0.36)
        t += 0.36
    return t


def spins(c, t, p0, p1, face0, turns, dur, z0, z1, arms=SPREAD):
    """Vrille : tours sur lui-même en l'air de p0 à p1 (x, y), bras écartés."""
    steps = 4 * turns
    for i in range(1, steps + 1):
        u = i / steps
        x = p0[0] + (p1[0] - p0[0]) * u
        y = p0[1] + (p1[1] - p0[1]) * u
        z = z0 + (z1 - z0) * u
        c.k(t + dur * u, merge(stance(x=x, y=y, face=face0 + 360 * turns * u, z=z, lean=-4, lift=1.0), arms), "linear")
    return t + dur, face0 + 360 * turns


# ---------------- Entrée : la lame droite tourne entre les doigts, puis les deux en garde ----------------
c = Clip("DualEntry", 1.2, span=(-3, 6))
c.k(0.0, merge(STAND, both([0.85, 0.35, 0.1], [-5, -40, 0])))
c.ev("Spin", 0.08)
c.k(0.4, merge(STAND, {"root": {"pos": [0, 0, -0.1]}}, both([0.8, 0.8, 0.9], [-10, 60, 0], [-0.85, 0.35, 0.1], [5, -40, 0])), "inout")
c.ev("SpinEnd", 0.56)
c.k(0.7, merge(GUARD, {"root": {"pos": [0, 0, -0.6]}}, both([0.6, 0.9, 0.75], [-25, 25, 0])), "out")
c.k(1.2, GUARD)
c.done()

# ---------------- Garde : léger sautillement de boxeur ----------------
c = Clip("DualGuard", 1.2, span=(-3, 6), loop=True)
c.k(0.0, GUARD)
c.k(0.3, merge(GUARD, {"root": {"pos": [0, 0, -0.3]}}, both([0.55, 0.95, 0.85], [-15, 34, 0])), "inout")
c.k(0.6, merge(GUARD, {"root": {"pos": [0, 0, -0.55]}}), "inout")
c.k(0.9, merge(GUARD, {"root": {"pos": [0, 0, -0.3]}}, both([0.55, 0.95, 0.85], [-15, 34, 0])), "inout")
c.k(1.2, GUARD)
c.done()


# ---------------- Phrase A : vrille qui traverse (il passe à côté du mannequin en tournant) ----------------
def drill_phrase(name, hover):
    c = Clip(name, span=(-3, 21) if not hover else (-3, 14))
    c.k(0.0, GUARD)
    t_in = dash(c, 0.0, 0.0, 4.0, brake=False)  # un seul trait vers le mannequin
    c.k(0.4, merge(stance(y=5.0, z=-1.0, lean=-24, yaw=-40), SPREAD), "out")
    c.ev("Jump", 0.42).ev("Dash", 0.42)
    if not hover:
        # Il traverse : passe à droite du mannequin en trois tours, retombe derrière lui
        t, face = spins(c, 0.42, (0.0, 5.0), (2.2, 18.0), -40, 3, 0.72, 0.4, 0.6)
        c.ev("DashEnd", t)
        c.k(t + 0.12, merge(stance(x=2.2, y=18.6, face=face + 40, z=-0.85, lean=-16), CARRY), "out")
        c.ev("Land", t + 0.12)
        # Il rentre d'un trait en contournant le mannequin
        c.k(t + 0.3, merge(stance(x=2.2, y=18.6, face=180, z=-0.5), CARRY), "out")
        t = dash(c, t + 0.3, 18.6, 0.3, face=180, x0=2.2, x1=0.0, via=(3.4, 12.0))
        turn_keys(c, stance, t + 0.04, t + 0.3, 180, 180, y=0.3, z=-0.5, armR=CARRY["armR"], armL=CARRY["armL"])
        c.k(t + 0.5, GUARD, "out")
    else:
        # Palier x2 : la vrille reste sur le mannequin, quatre tours sur place en l'air, puis X en retombant
        t, face = spins(c, 0.42, (0.0, 5.0), (0.0, STRIKE_Y - 0.2), -40, 1, 0.3, 0.4, 0.8)
        t, face = spins(c, t, (0.0, STRIKE_Y - 0.2), (0.0, STRIKE_Y), face, 4, 1.0, 0.8, 1.0)
        c.ev("DashEnd", t)
        t = cross_x(c, t + 0.06, y=STRIKE_Y, z=0.6)
        c.k(t + 0.14, merge(stance(y=STRIKE_Y, z=-0.85, lean=-16), CARRY), "in")
        c.ev("Land", t + 0.14)
        t = backflips(c, t + 0.2, STRIKE_Y, 4.0, 2)
        dash_home(c, t, 4.0)
    SHIFT[name] = t_in + 0.06 - 0.4
    c.shift(t_in, SHIFT[name])  # la suite part dès l'arrivée de la ruée
    return c


SHIFT = {}  # décalage depuis la mesure des Hit (HITS plus bas), après la ruée d'approche
drill_phrase("DualDrill", hover=False).done()  # les Hit des tours sont posés après mesure (HITS plus bas)


# ---------------- Phrase B : tambour gauche-droite, fini en X ----------------
def drum_phrase(name, n):
    c = Clip(name, span=(-3, 13))
    c.k(0.0, GUARD)
    c.k(0.12, merge(GUARD, {"root": {"pos": [0, -0.2, -0.75]}}), "out")
    c.ev("Dash", 0.14)
    c.k(0.3, merge(stance(y=STRIKE_Y * 0.6, z=-0.6, lean=-26, lift=0.3), CARRY), "linear")
    c.ev("DashEnd", 0.42)
    t = drum(c, 0.42, n, y=STRIKE_Y)
    t = cross_x(c, t + 0.1, y=STRIKE_Y)
    c.k(t + 0.25, merge(stance(z=-0.8, lean=-18), both(*FORE["follow"])), "inout")
    t = backflips(c, t + 0.3, STRIKE_Y, 2.0, 2)
    dash_home(c, t, 2.0)
    return c.done()


drum_phrase("DualDrum", 6)
# Palier x1,5 : dix coups avant le X
drum_phrase("DualDrumPlus", 10)


# ---------------- Phrase C : roue jusqu'au mannequin, puis saltos arrière ----------------
c = Clip("DualWheel", span=(-3, 13))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 4.0, brake=False)
# Roue : de profil (tourné vers la gauche), il bascule sur le côté, deux fois, lames tendues
c.k(0.4, merge(stance(y=4.6, face=90, z=-0.6, lean=-6), both([1.2, 0.1, 2.2], [-60, 60, 90], full=1)), "out")
c.ev("Jump", 0.42)
t = 0.42
for i, y in enumerate((7.6, 10.7)):
    for k, roll in enumerate((90, 180, 270, 360)):
        yy = y - 2.8 + 2.8 * (k + 1) / 4
        c.k(t + 0.09 * (k + 1), merge(stance(y=yy, face=90, z=-0.2 + 0.6 * (k in (1, 2)), lean=-4, roll=360 * i + roll, lift=0.8),
                                      both([1.4, 0.1, 2.0], [-60, 60, 90], full=1)), "linear")
    t += 0.36
c.k(t + 0.14, merge(stance(y=STRIKE_Y - 0.6, face=40, z=-0.8, lean=-16, roll=720), both(*FORE["follow"])), "out")
c.ev("Land", t + 0.14)
t = cross_x(c, t + 0.2, y=STRIKE_Y - 0.4)
t = backflips(c, t + 0.12, STRIKE_Y - 0.4, 1.0, 3)
c.k(t + 0.35, GUARD, "out")
SHIFT["DualWheel"] = t_in + 0.06 - 0.4
c.shift(t_in, SHIFT["DualWheel"])
c.done()


# ---------------- Tour : lames lancées en l'air, croisées, rattrapées dans l'autre main ----------------
c = Clip("DualTrick", 2.2, span=(-3, 6))
c.k(0.0, GUARD)
c.k(0.22, merge(stance(y=0, z=-0.7, lean=-6), both([0.6, 0.6, 0.6], [-10, 10, 0])), "out")
c.k(0.36, merge(stance(y=0, z=-0.3, lean=4), both([0.5, 0.5, 2.2], [0, 80, 0])), "in")
c.ev("Toss", 0.36).ev("Swap", 0.38)
c.k(0.7, merge(stance(y=0, z=-0.4, lean=6), both([0.6, 0.4, 1.6], [0, 60, 0])), "out", neck=[-30, 0, 0])
c.k(1.2, merge(stance(y=0, z=-0.45, lean=4), both([0.55, 0.4, 2.0], [0, 70, 0])), "inout", neck=[-34, 0, 0])
c.ev("Catch", 1.36)
c.k(1.4, merge(stance(y=0, z=-0.75, lean=-8), both([0.6, 0.6, 1.4], [0, 50, 0])), "in", neck=[-6, 0, 0])
c.k(1.7, merge(GUARD, {"root": {"pos": [0, 0, -0.6]}}, both([0.6, 0.9, 0.75], [-25, 25, 0])), "out")
c.k(2.2, GUARD)
c.done()


# Passages des lames sur le mannequin pendant les vrilles (mesurés avec gaps(), au trentième)
HITS = {
    "DualDrill": [0.7667, 0.9333, 1.0667],
    "DualStorm": [0.6667, 0.8, 0.9333, 1.0667, 1.2, 1.3, 1.4333, 1.5667, 1.7],
    "DualWheel": [0.9],  # la lame passe sur le mannequin pendant la deuxième roue
}


# ---------------- Palier x2 : la vrille reste sur le mannequin ----------------
drill_phrase("DualStorm", hover=True).done()

for clip_name, hits in HITS.items():
    for h in hits:
        CLIPS[clip_name]["events"].append(["Hit", snap(h + SHIFT[clip_name])])
    CLIPS[clip_name]["events"].sort(key=lambda e: e[1])


# ---------------- Sortie (QUITTER) : les deux lames tournent et rentrent aux hanches ----------------
c = Clip("DualExit", 1.3, span=(-3, 6))
c.k(0.0, GUARD)
c.ev("Spin", 0.1)
c.k(0.4, merge(STAND, {"root": {"pos": [0, 0, -0.1]}}, both([0.8, 0.7, 0.8], [-10, 50, 0])), "inout")
c.k(0.7, merge(STAND, both([1.0, 0.0, -0.2], [180, -70, 0])), "inout")
c.ev("SpinEnd", 0.68).ev("Sheathe", 0.72)
c.k(1.0, merge(STAND, {"armR": {"ik": 0}, "armL": {"ik": 0}}), "out")
c.k(1.3, merge(STAND, {"armR": {"ik": 0}, "armL": {"ik": 0}}))
c.done()
