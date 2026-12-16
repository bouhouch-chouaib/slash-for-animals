"""Set d'entraînement Hache (doc 05 §5, doc 07 §1 E) : lancer et retour.

_intent : hache de jet tenue à une main, près du bout du manche ; au repos la tête est haute, devant
lui, le tranchant vers le mannequin ; elle frappe de haut en bas (le poids de la tête arrive en
dernier) et se lance à bout portant : elle tourne autour du mannequin pendant qu'il le frappe du pied,
et revient toujours dans sa main pour le coup suivant. Il ne s'éloigne jamais (common.Flow).
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""

REACH_Y = 3.4  # du bassin au mannequin quand il frappe : la tête de la hache (2,1 studs) y entre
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
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)


# ---------------- Coups : kind -> phase -> (prise, visée, lacet du corps, lacet du buste, bras gauche) ----------------
CUTS = {
    # Cognée : de haut en bas, la tête arrive en dernier
    "chop": {
        "wind": ([0.6, -0.5, 2.9], [-8, 158, 0], -10, -6, {"sh": [105, 0, 10], "el": 10}),
        "hit": ([0.2, 1.8, 1.7], [0, -14, 0], 6, 4, {"sh": [20, 20, 30], "el": 90}),
        "follow": ([0.1, 1.4, 0.5], [5, -58, 0], 12, 8, {"sh": [10, 25, 30], "el": 80}),
    },
    # Bûcheron : à plat, de droite à gauche, porté par les hanches
    "side": {
        "wind": ([1.3, -0.8, 1.3], [-140, 8, 90], -45, -22, {"sh": [85, -20, 30], "el": 10}),
        "hit": ([0.4, 1.7, 1.4], [-10, 0, 90], 8, 4, {"sh": [30, 30, 30], "el": 70}),
        "follow": ([-0.8, 1.0, 1.4], [85, 10, 90], 42, 20, {"sh": [-20, 40, 0], "el": 40}),
    },
    # Revers à plat
    "back": {
        "wind": ([-0.6, 0.7, 1.5], [85, 10, -90], 38, 20, {"sh": [20, 20, 30], "el": 90}),
        "hit": ([0.1, 1.7, 1.5], [8, 0, -90], -4, -2, {"sh": [60, 20, -10], "el": 40}),
        "follow": ([1.3, 0.4, 1.6], [-95, 10, -90], -40, -20, {"sh": [75, 20, -15], "el": 20}),
    },
    # Arrachée : de bas en haut
    "rise": {
        "wind": ([0.7, 0.2, 0.2], [-10, -70, 180], -14, -8, {"sh": [40, 20, 10], "el": 60}),
        "hit": ([0.3, 1.7, 1.5], [0, 12, 180], 4, 2, {"sh": [50, 20, 10], "el": 50}),
        "follow": ([0.5, 0.6, 2.9], [0, 110, 180], 12, 6, {"sh": [-20, 35, 0], "el": 30}),
    },
    # La hache est en l'air : coup de pied haut, jambe gauche tendue (la main droite l'attend)
    "kick": {
        "wind": ([1.0, 0.4, 1.2], [-60, 20, 0], -30, -10, {"sh": [60, 40, 0], "el": 60}),
        "hit": ([1.4, -0.3, 1.3], [-90, 10, 0], 30, 10, {"sh": [40, 60, 0], "el": 20}),
        "follow": ([1.2, 0.2, 1.3], [-80, 10, 0], 40, 16, {"sh": [50, 40, 0], "el": 40}),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw, arm_l = CUTS[kind][phase]
    pose = merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), {"armL": arm_l})
    if kind == "kick" and phase == "hit":
        # Pied gauche sur le mannequin, à hauteur de poitrine ; le buste part en arrière
        fx, fy = fwd(st.get("face", 0.0))
        pose["legL"]["foot"] = [st["x"] + fx * 2.3, st["y"] + fy * 2.3, 2.6]
        pose["root"]["rot"][0] = 22
    return pose


FLAT = hand([1.5, 0.2, 1.1], [-90, 0, 90])  # bras tendu, hache à plat
STYLE = make_style(
    stance, cut_pose, REACH_Y, hand([0.85, 0.6, 1.5], [-12, 80, 0]),
    whirl=merge(FLAT, {"armL": {"sh": [70, -40, 0], "el": 30}}),
    lash={
        "wind": merge(hand([1.0, -0.6, 1.0], [-150, 0, 90]), {"armL": {"sh": [40, 20, 0], "el": 60}}),
        "hit": merge(hand([1.5, 0.3, 1.2], [-88, 2, 90]), {"armL": {"sh": [-40, 25, 0], "el": 20}}),
        "follow": merge(hand([0.3, 1.5, 1.5], [20, 20, 90]), {"armL": {"sh": [-30, 35, 0], "el": 30}}),
        "flip": hand([1.2, 0.2, 1.4], [-110, 0, 90], full=1),
    },
)


def orbit(f, laps, lap, dt=0.27):
    """Il lance la hache à plat en frappant : elle fait `laps` tours du mannequin (un coup par tour) et
    revient ; pendant ce temps, coup de pied, puis il la cueille en vol."""
    f.cut("side", dt)
    t0 = f.t
    start = snap(t0 + 0.07)
    f.c.ev("Orbit", start)
    flight = lap * (laps + 0.5)
    for k in range(laps):
        f.c.ev("Hit", start + lap * (k + 0.7))
    f.cut("kick", max(0.3, flight * 0.55))
    f.c.ev("Catch", start + flight)
    f.wait = max(0.0, start + flight - f.t)
    return f


# ---------------- Entrée : grand moulinet, bond, cognée ----------------
def flourish(c):
    c.k(0.0, merge(STAND, hand([0.7, 0.0, 2.2], [0, 165, 0])))
    for t, pitch in ((0.1, 80), (0.2, -20), (0.3, -110), (0.4, -200)):
        c.k(t, merge(STAND, {"root": {"pos": [0, 0, -0.15], "rot": [-3, 0, 6]}, "neck": [-6, 0, 10]}), "linear",
            **hand([1.05, 0.45, 0.9], [-8, pitch, 0]))


entry("AxeEnter", STYLE, flourish, "chop")
guard_loop("AxeReady", STYLE)

# ---------------- Bûcheron : il l'abat des deux côtés, l'arrache, saute et cogne ----------------
f = Flow("AxeHew", STYLE)
f.cut("side", 0.27).cut("back", 0.27).cut("side", 0.27, turn=40).cut("rise", 0.3, up=1.1)
f.cut("chop", 0.4, turn=-40, heavy=True, ev=("Land", "Ground"))
f.cut("rise", 0.3, up=0.3).cut("chop", 0.4, heavy=True, ev=("Ground",))
f.end()

# ---------------- Orbite : la hache tourne autour du mannequin, coup de pied, cueillie, cognée ----------------
f = Flow("AxeOrbitShort", STYLE)
f.cut("back", 0.27)
orbit(f, 2, 0.24)
f.cut("chop", f.wait + 0.3, heavy=True, ev=("Ground",)).cut("rise", 0.3, up=0.5).cut("side", 0.33, heavy=True)
f.end()

# ---------------- Passage : il traverse, la tête accroche au passage, revient par les airs ----------------
f = Flow("AxeCross", STYLE)
f.cut("side", 0.27).through(0.3).cut("chop", 0.37, heavy=True, ev=("Ground",)).cut("rise", 0.3, up=0.4)
f.flip(0.4).cut("chop", 0.43, heavy=True, ev=("Ground",))
f.end()

# ---------------- x1,5 : toupie de bûcheron, traversées ----------------
f = Flow("AxeHewPlus", STYLE)
f.flurry(["side", "back", "side", "back"], 0.22, turn=40).whirl(2, 0.36, finish="side", drift=-40)
f.cut("rise", 0.3, up=1.3).cut("chop", 0.4, heavy=True, ev=("Land", "Ground")).through(0.3).cut("side", 0.3)
f.through(0.3).cut("chop", 0.4, heavy=True, ev=("Ground",))
f.end()

# ---------------- x2 : tempête ; hache en orbite, toupie en l'air, salto, cognée ----------------
f = Flow("AxeTempest", STYLE)
f.cut("back", 0.23)
orbit(f, 3, 0.2)
f.cut("rise", f.wait + 0.3, up=1.2).whirl(3, 0.3, up=1.4, finish="side").through(0.27).cut("chop", 0.37, heavy=True, ev=("Ground",))
f.flip(0.37).cut("rise", 0.37, up=1.0).cut("chop", 0.4, heavy=True, ev=("Land", "Ground"))
f.end()
