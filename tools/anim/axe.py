"""Set d'entraînement Hache (doc 05 §5, doc 07 §1 E) : lancer et retour.

_intent : hache de jet tenue à une main, près du bout du manche ; au repos la tête est haute, devant
lui, le tranchant vers le mannequin ; elle frappe de haut en bas (le poids de la tête arrive en
dernier) et se lance bout par-dessus bout (boomerang vertical) ou à plat (de côté). Elle revient
toujours dans sa main : il la rattrape en pivotant, dans le dos, ou après trois tours du mannequin.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""

STRIKE_Y = 10.4  # bassin quand il frappe : la tête de la hache (2,1 studs) entre dans le mannequin
THROW_Y = 4.4  # bassin quand il lance : deux grands pas en avant du cercle
stance = None  # défini après GUARD

# Garde : appuis larges, hache tenue basse à droite, tête haute devant ; poing gauche levé
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.5], "rot": [-8, 0, 14]}, "spine": [-6, 0, 8], "neck": [4, 0, -12]},
    hand([0.85, 0.9, 0.55], [-10, 40, 0]),
    {"armL": {"sh": [60, 14, -14], "el": 75, "wr": [0, 0, 0], "two": 0}},
    feet([0.8, -0.6, 0], [-0.6, 0.7, 0]),
)
GUARD_LOW = merge(GUARD, {"root": {"pos": [0, 0, -0.6]}, "spine": [-9, 0, 8]}, hand([0.85, 0.95, 0.45], [-10, 34, 0]))
stance = make_stance(GUARD, STRIKE_Y)

CARRY = hand([0.85, 0.6, 0.55], [-10, 25, 0])  # hache portée en courant
SHOULDER = hand([0.7, 0.0, 2.2], [0, 165, 0])  # manche sur l'épaule, tête derrière
EMPTY_R = {"armR": {"ik": 0, "sh": [35, -10, 10], "el": 40}}  # main vide, prête à rattraper
OVERHEAD = hand([0.6, -0.5, 2.9], [-8, 158, 0])  # armée au-dessus de la tête, tranchant vers l'avant


def walk_home(c, t, y, carry=None):
    """Retour au cercle d'une ruée à reculons, face au mannequin, puis remise en garde."""
    carry = carry or CARRY
    c.k(t, merge(stance(y=y, z=-0.5), carry), "out")
    return dash_home(c, t, y, carry=carry)


def overhand_throw(c, t, y, kind="Boomerang"):
    """Lancer par-dessus la tête : armé à t, lâché à t + 0.16 (repère `kind`). Renvoie l'instant du lâcher."""
    c.k(t, merge(stance(y=y, z=-0.45, lean=8, yaw=-28, spine_yaw=-14), OVERHEAD), "out",
        armL={"sh": [90, 0, 10], "el": 5})
    t += 0.16
    c.k(t, merge(stance(y=y + 0.3, z=-0.7, lean=-22, yaw=14, spine_yaw=10), hand([0.4, 1.9, 1.7], [0, -5, 0])), "in",
        armL={"sh": [25, 20, 20], "el": 60})
    c.ev(kind, t - 0.02)
    c.k(t + 0.12, merge(stance(y=y + 0.3, z=-0.75, lean=-24, yaw=18, spine_yaw=12), hand([0.2, 1.5, 0.4], [10, -60, 0])), "out")
    return t


def pivot_catch(c, t0, t1, y, t_catch, direction=1, end=None):
    """Pivot d'un tour complet de t0 à t1 sur place ; la main droite tendue rattrape la hache à t_catch."""
    end = end or merge(stance(y=y, z=-0.75, lean=-16), hand([0.8, 1.3, 1.0], [-15, 30, 0]))
    reach = merge(hand([1.7, 0.4, 1.4], [-80, 10, 0]))
    steps = 4
    for i in range(1, steps + 1):
        u = i / steps
        tk = t0 + (t1 - t0) * u
        arm = reach if tk <= t_catch + 0.12 else merge(hand([1.3, 0.8, 1.2], [-60, 20, 0]))
        if i == steps:
            c.k(tk, end, "out", armL={"sh": [60, 14, -14], "el": 75})
        else:
            c.k(tk, merge(stance(y=y, z=-0.6, face=direction * 360 * u, lean=-6, lift=0.35 if i % 2 else 0), arm), "linear",
                armL={"sh": [70, 40, 0], "el": 30})
    c.ev("Catch", t_catch)


# ---------------- Entrée : la hache quitte l'épaule, grand moulinet, la tête frappe le sol ----------------
c = Clip("AxeEntry", 1.3, span=(-3, 5))
c.k(0.0, merge(STAND, SHOULDER, {"armL": {"sh": [10, 10, 10], "el": 20}}))
# Elle bascule devant lui et fait un tour complet à côté de sa jambe
for t, pitch in ((0.14, 110), (0.26, 40), (0.38, -40), (0.5, -120), (0.62, -200)):
    c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [-3, 0, 6]}, "neck": [-6, 0, 10]}), "linear",
        **hand([1.05, 0.45, 0.9], [-8, pitch, 0]))
# Remontée, puis la tête s'abat devant lui : poussière
c.k(0.74, merge(stance(y=0, z=-0.4, lean=4), OVERHEAD), "out", armL={"sh": [80, 10, -10], "el": 30})
c.k(0.86, merge(stance(y=0, z=-0.9, lean=-26), hand([0.5, 1.4, 0.95], [0, -62, 0])), "in", armL={"sh": [40, 20, 10], "el": 60})
c.ev("Ground", 0.86)
c.k(1.02, merge(stance(y=0, z=-0.85, lean=-22), hand([0.55, 1.4, 1.05], [0, -58, 0])), "out")
c.k(1.3, GUARD, "inout")
c.done()

# ---------------- Garde : respiration en boucle ----------------
c = Clip("AxeGuard", 1.4, span=(-3, 4), loop=True)
c.k(0.0, GUARD)
c.k(0.7, merge(GUARD_LOW, {"armL": {"sh": [57, 14, -12]}}))
c.k(1.4, GUARD)
c.done()


# ---------------- Phrase A : boomerang vertical, rattrapé en pivotant ----------------
def boomerang_phrase(name, throws):
    c = Clip(name, span=(-3, 15))
    c.k(0.0, GUARD)
    t_in = dash(c, 0.0, 0.0, THROW_Y, brake=False)
    t = overhand_throw(c, 0.42, THROW_Y)
    for i in range(throws):
        flight = 0.8
        c.ev("Hit", t - 0.02 + flight / 2)
        # Il la regarde partir, accroupi, la main tendue ; elle revient, il pivote et la cueille
        c.k(t + 0.36, merge(stance(y=THROW_Y + 0.3, z=-0.8, lean=-12), EMPTY_R), "inout",
            armL={"sh": [60, 14, -14], "el": 75}, neck=[-8, 0, 0])
        t_catch = t - 0.02 + flight
        last = i == throws - 1
        if last:
            pivot_catch(c, t_catch - 0.2, t_catch + 0.28, THROW_Y + 0.3, t_catch)
            t = t_catch + 0.28
        else:
            # Pivot, rattrapée, et relancée dans le même tour
            pivot_catch(c, t_catch - 0.2, t_catch + 0.24, THROW_Y + 0.3, t_catch,
                        end=merge(stance(y=THROW_Y + 0.3, z=-0.45, lean=8, yaw=-28, spine_yaw=-14), OVERHEAD))
            t = t_catch + 0.24
            c.k(t + 0.16,merge(stance(y=THROW_Y + 0.6, z=-0.7, lean=-22, yaw=14, spine_yaw=10),
                                hand([0.4, 1.9, 1.7], [0, -5, 0])), "in", armL={"sh": [25, 20, 20], "el": 60})
            c.ev("Boomerang", t + 0.14)
            t += 0.16
    # Petit coup de poignet : la hache tourne une fois dans la main, puis il rentre
    c.k(t + 0.2, merge(stance(y=THROW_Y + 0.3, z=-0.6, lean=-8), hand([0.9, 1.1, 0.9], [-10, 70, 0])), "inout")
    walk_home(c, t + 0.3, THROW_Y + 0.3)
    c.shift(t_in, t_in + 0.06 - 0.42)  # l'armé suit la ruée
    return c.done()


boomerang_phrase("AxeBoomerang", 1)
# Palier x1.5 : rattrapée et relancée dans le même pivot, deux allers-retours
boomerang_phrase("AxeBoomerangPlus", 2)


# ---------------- Phrase B : lancer de côté, elle frappe à l'aller et au retour ----------------
c = Clip("AxeSidearm", span=(-3, 15))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, THROW_Y, brake=False)
# Armé : le corps se tord à droite, la hache à plat derrière la hanche
c.k(0.46, merge(stance(y=THROW_Y, z=-0.75, lean=-10, yaw=-60, spine_yaw=-24), hand([1.3, -0.9, 1.0], [-140, 0, 90])), "out",
    armL={"sh": [85, -20, 30], "el": 10})
# Il déroule tout le corps : la hache part à plat
c.k(0.62, merge(stance(y=THROW_Y + 0.3, z=-0.8, lean=-16, yaw=30, spine_yaw=14), hand([0.0, 1.9, 1.1], [10, 0, 90])), "in",
    armL={"sh": [30, 30, 30], "el": 70})
c.ev("Sidearm", 0.6)
FLIGHT = 1.1
# Aller : elle traverse le mannequin au tiers du vol ; retour : vers les deux tiers (Blade.Sidearm)
c.ev("Hit", 0.6 + 0.32 * FLIGHT).ev("Hit", 0.6 + 0.68 * FLIGHT)
c.k(0.78, merge(stance(y=THROW_Y + 0.3, z=-0.75, lean=-14, yaw=40, spine_yaw=16), EMPTY_R), "out")
c.k(1.3, merge(stance(y=THROW_Y + 0.3, z=-0.6, lean=-6, yaw=10), EMPTY_R), "inout", neck=[-6, 0, 6])
# Elle revient droit sur lui : il la cueille d'un revers, bras en travers du corps, et la ramène d'un tour de poignet
c.k(1.66, merge(stance(y=THROW_Y + 0.3, z=-0.65, lean=-8, yaw=24, spine_yaw=10), hand([-0.3, 1.2, 1.3], [60, 10, 90])), "out")
c.ev("Catch", 1.7)
c.k(1.9, merge(stance(y=THROW_Y + 0.3, z=-0.6, lean=-10, yaw=-10), hand([0.9, 1.0, 1.0], [-20, 50, 0])), "inout")
walk_home(c, 1.96, THROW_Y + 0.3)
c.shift(t_in, t_in + 0.08 - 0.46)
c.done()


# ---------------- Phrase C : bond, frappe plantée, arrachée du pied, salto arrière ----------------
c = Clip("AxeLeap", span=(-3, 15))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, 6.4, brake=False)
c.k(0.56, merge(stance(y=6.6, z=-0.95, lean=-22), hand([0.8, 0.4, 1.4], [-10, 80, 0])), "out", armL={"sh": [80, 0, 10], "el": 10})
c.ev("Jump", 0.56)
# En l'air : hache haut derrière la tête, le corps cambré
c.k(0.76, merge(stance(y=8.8, z=1.7, lean=10, lift=1.4), OVERHEAD), "out", armL={"sh": [120, 0, 20], "el": 10})
# Il retombe et l'abat : la tête se plante dans le mannequin
CHOP = hand([0.2, 1.9, 1.8], [0, -18, 0])
c.k(0.9, merge(stance(y=STRIKE_Y, z=-0.65, lean=-20), CHOP), "in", armL={"sh": [20, 20, 30], "el": 90})
c.ev("Hit", 0.9).ev("Land", 0.9)
c.k(1.08, merge(stance(y=STRIKE_Y, z=-0.55, lean=-14), CHOP), "out")
# Le pied gauche se pose sur le mannequin, il tire en arrière
PLANT = stance(y=STRIKE_Y + 0.3, z=-0.2, lean=14, front=(-0.5, 2.4))
PLANT["legL"]["foot"] = [-0.4, 13.05, 1.7]
c.k(1.22, merge(PLANT, hand([0.25, 1.6, 1.35], [0, -15, 0])), "inout", armL={"sh": [60, 30, -10], "el": 50})
# Arrachée : il pousse du pied, la hache sort vers le haut
c.k(1.32, merge(stance(y=STRIKE_Y - 0.4, z=0.6, lean=30, lift=0.6), hand([0.6, 0.5, 2.6], [0, 130, 0])), "in",
    armL={"sh": [120, 20, 20], "el": 20})
c.ev("Hit", 1.3).ev("Jump", 1.3)
# Salto arrière, groupé, la hache tenue loin du corps
c.k(1.46, merge(stance(y=STRIKE_Y - 1.6, z=2.4, lean=150, lift=1.3), CARRY), "linear", armL={"sh": [60, 20, 0], "el": 70})
c.k(1.6, merge(stance(y=STRIKE_Y - 2.8, z=1.8, lean=270, lift=1.1), CARRY), "linear")
c.k(1.74, merge(stance(y=STRIKE_Y - 3.6, z=-0.9, lean=348), CARRY), "out")
c.ev("Land", 1.74)
walk_home(c, 1.84, STRIKE_Y - 3.6)
c.shift(t_in, t_in + 0.06 - 0.56)  # l'appel du bond suit la ruée
c.done()


# ---------------- Tour : lancée par-dessus l'épaule, rattrapée dans le dos sans regarder ----------------
c = Clip("AxeTrick", 2.3, span=(-3, 5))
c.k(0.0, GUARD)
c.k(0.2, merge(stance(y=0, z=-0.75, lean=-10), hand([0.8, 1.2, 0.3], [-10, -20, 0])), "out")
# Coup de poignet vers l'arrière : elle passe au-dessus de son épaule
c.k(0.36, merge(stance(y=0, z=-0.45, lean=4), hand([0.7, 0.3, 2.4], [0, 120, 0])), "in")
c.ev("Toss", 0.36)
# Il regarde ailleurs, la main gauche sur la hanche ; la droite part se placer dans son dos
BEHIND = hand([0.2, -0.9, 1.0], [180, 20, 0])  # main dans le dos, au creux des reins
c.k(0.7, merge(stance(y=0, z=-0.45, lean=-2), EMPTY_R), "inout", neck=[6, 0, 30], armL={"sh": [-10, 60, 0], "el": 110})
c.k(1.1, merge(stance(y=0, z=-0.5, lean=-4), BEHIND), "inout", neck=[4, 0, 34])
c.k(1.34, merge(stance(y=0, z=-0.55, lean=-6), BEHIND), "out", neck=[4, 0, 30])
c.ev("Catch", 1.34)
# Il la ramène devant d'un tour de bras
c.k(1.62, merge(stance(y=0, z=-0.5, lean=-4), hand([1.2, 0.3, 1.2], [-70, 30, 0])), "inout", neck=[0, 0, 10])
c.k(1.95, merge(GUARD, {"root": {"pos": [0, 0, -0.65]}}), "out")
c.k(2.3, GUARD)
c.done()


# ---------------- Palier x2 : lancée en orbite, trois tours du mannequin avant de revenir ----------------
c = Clip("AxeOrbit", span=(-3, 15))
c.k(0.0, GUARD)
t_in = dash(c, 0.0, 0.0, THROW_Y, brake=False)
# Demi-tour d'élan, la hache à plat bras tendu
c.k(0.44, merge(stance(y=THROW_Y, z=-0.7, lean=-8, face=-120), hand([1.5, 0.2, 1.1], [-90, 0, 90])), "linear",
    armL={"sh": [70, -40, 0], "el": 30})
c.ev("Dash", 0.42)
c.k(0.58, merge(stance(y=THROW_Y + 0.2, z=-0.7, lean=-10, face=-260, lift=0.4), hand([1.5, 0.2, 1.1], [-90, 0, 90])), "linear",
    armL={"sh": [70, -40, 0], "el": 30})
c.k(0.72, merge(stance(y=THROW_Y + 0.4, z=-0.8, lean=-18, face=-360), hand([0.4, 1.9, 1.2], [0, 0, 90])), "in",
    armL={"sh": [30, 30, 30], "el": 70})
c.ev("Orbit", 0.7).ev("DashEnd", 0.74)
ORBIT = 2.4  # vol (s) : 15 % pour rejoindre le cercle, 70 % pour les trois tours, 15 % pour revenir
lap = 0.7 * ORBIT / 3
for k in range(3):
    c.ev("Hit", 0.7 + 0.15 * ORBIT + lap * (k + 0.5))
c.ev("Slashes", 0.7 + 0.85 * ORBIT)
# Il la guide du bras tendu, qui suit ses tours ; le corps tourne à peine
GUIDE = {"armR": {"ik": 0, "sh": [85, -10, 0], "el": 5, "wr": [0, 0, 0]}}
c.k(1.0, merge(stance(y=THROW_Y + 0.4, z=-0.6, lean=-8), GUIDE), "out", armL={"sh": [40, 30, 10], "el": 60}, neck=[-6, 0, 0])
for i, t in enumerate((1.5, 2.0, 2.5)):
    c.k(t, merge(stance(y=THROW_Y + 0.4, z=-0.6, lean=-8, yaw=12 if i % 2 == 0 else -12),
                 {"armR": {"ik": 0, "sh": [85, -30 if i % 2 == 0 else 10, 0], "el": 5}}), "inout")
t_catch = 0.7 + ORBIT
pivot_catch(c, t_catch - 0.2, t_catch + 0.28, THROW_Y + 0.4, t_catch)
c.k(t_catch + 0.48, merge(stance(y=THROW_Y + 0.4, z=-0.6, lean=-8), hand([0.9, 1.1, 0.9], [-10, 70, 0])), "inout")
walk_home(c, t_catch + 0.56, THROW_Y + 0.4)
c.shift(t_in, t_in + 0.06 - 0.44)
c.done()


# ---------------- Sortie (QUITTER) : la hache sur l'épaule, puis rangée à la ceinture ----------------
c = Clip("AxeExit", 1.3, span=(-3, 4))
c.k(0.0, GUARD)
c.k(0.3, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [0, 0, 6]}, "neck": [6, 0, 6]}, SHOULDER), "out",
    armL={"sh": [10, 10, 10], "el": 20})
c.k(0.6, merge(STAND, {"root": {"pos": [0, 0, -0.1], "rot": [0, 0, 6]}, "neck": [2, 0, 10]}, SHOULDER), "inout")
c.k(0.88, merge(STAND, {"root": {"rot": [0, 0, 4]}}), "inout", **hand([0.9, -0.1, -0.2], [180, -60, 0]))
c.ev("Sheathe", 0.88)
c.k(1.3, merge(STAND, {"armR": {"ik": 0}}))
c.done()
