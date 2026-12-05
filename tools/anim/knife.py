"""Set d'entraînement Couteau (doc 05 §5, doc 07 §1 E) : agile et joueur, prise inversée.

Mannequin à 14 studs devant (Y), socle de 3,6 (son bord est à 12,2) : il frappe le bassin à 11.
Repère et conventions : voir rig.py. Les « events » sont les repères lus par le jeu (Config/Choreo) :
  Hit = impact (gain affiché, mannequin touché) ; Dash / DashEnd = ruée (images rémanentes) ;
  Jump / Land = saut ; Slide / SlideEnd = glissade au sol (poussière) ;
  Spin / SpinEnd = la lame tourne entre les doigts ; Grip = passe en prise inversée ;
  Throw = la lame part vers le mannequin (Stick = elle s'y plante) ; Toss = lancée en l'air ;
  Catch = elle revient dans la main ; Sheathe = rangée à la hanche.
"""
import copy
import math

STRIKE_Y = 11.0  # bassin quand il frappe : pied avant à 11,8, bord du socle à 12,2
BEHIND_Y = 17.0  # même distance, de l'autre côté du mannequin


def merge(*parts):
    out = {}
    for p in parts:
        for k, v in p.items():
            if isinstance(v, dict) and isinstance(out.get(k), dict):
                out[k] = merge(out[k], v)
            else:
                out[k] = copy.deepcopy(v)
    return out


def feet(r, l, rel=0.0):
    """Chevilles droite / gauche ([x, y, z] dans le repère personnage), rel = 1 : suivent le corps."""
    return {"legR": {"foot": r, "rel": rel}, "legL": {"foot": l, "rel": rel}}


STAND = merge(
    {"root": {"pos": [0, 0, 0], "rot": [0, 0, 0]}, "spine": [0, 0, 0], "neck": [0, 0, 0]},
    {"armR": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0]}, "armL": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0]}},
    feet([0.5, 0, 0], [-0.5, 0, 0]),
)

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


def stance(x=0.0, y=STRIKE_Y, face=0.0, yaw=0.0, spine_yaw=0.0, z=-0.5, lean=-14.0, lift=0.0, roll=0.0,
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


FPS_ANIM = 30


def snap(t):
    """Sur une image exacte (30 i/s) : l'impact tombe pile sur une image clé, et l'event avec."""
    return round(round(t * FPS_ANIM) / FPS_ANIM, 4)


def key(t, pose, ease="inout", **extra):
    k = merge(pose, extra)
    k["t"] = snap(t)
    k["ease"] = ease
    return k


CLIPS = {}


class Clip:
    def __init__(self, name, duration, span=(-3, 15), loop=False):
        self.d = {"duration": duration, "span": list(span), "dummy": 14, "loop": loop, "events": [], "keys": []}
        CLIPS[name] = self.d

    def k(self, t, pose, ease="inout", **extra):
        self.d["keys"].append(key(t, pose, ease, **extra))
        return self

    def ev(self, name, t):
        self.d["events"].append([name, snap(t)])
        return self

    def done(self):
        self.d["keys"].sort(key=lambda k: k["t"])
        # Angles du corps déroulés : chaque clé prend le tour le plus proche de la précédente
        # (un salto finit à 350, la garde suivante à -10 : sans ça il referait un tour à l'envers)
        prev = None
        for k in self.d["keys"]:
            r = k.get("root", {}).get("rot")
            if r is None:
                continue
            if prev is not None:
                for i in range(3):
                    r[i] += 360 * round((prev[i] - r[i]) / 360)
            prev = r
        self.d["events"].sort(key=lambda e: e[1])
        return self.d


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
CUTS = {"hook": HOOK, "back": BACKHAND}


def cut_pose(kind, phase, **st):
    arm, yaw, spine_yaw, arm_l = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), {"armR": arm, "armL": arm_l})


def windup(c, kind, t, **st):
    c.k(t, cut_pose(kind, "wind", **st), "out")


def cut(c, kind, t, follow=0.06, **st):
    """Coup qui touche à t (accélère jusqu'à l'impact), puis l'accompagnement."""
    c.k(t, cut_pose(kind, "hit", **st), "in")
    c.k(t + follow, cut_pose(kind, "follow", **st), "out")
    c.ev("Hit", t)


def rising(c, t, **st):
    """Taille montante : il se ramasse très bas, lame près du sol, et remonte d'un coup."""
    base = {k: v for k, v in st.items() if k not in ("z", "lean")}
    c.k(t - 0.08, stance(yaw=-5, spine_yaw=-5, z=-0.95, lean=-24, **base), "out", armR={"sh": [20, 0, -15], "el": 100})
    c.k(t, stance(yaw=5, spine_yaw=5, z=-0.15, lean=2, **base), "in", armR={"sh": [150, 0, 0], "el": 15})
    c.ev("Hit", t)


def spin_keys(c, t0, t1, x, y, face0, turn, arm, lift=0.35, z=-0.3, ease_last="out"):
    """Pivot sur place de `turn` degrés : une clé tous les 90° pour que les pieds tournent autour du bassin."""
    steps = max(1, round(abs(turn) / 90))
    for i in range(1, steps + 1):
        u = i / steps
        last = i == steps
        c.k(
            t0 + (t1 - t0) * u,
            stance(x=x, y=y, face=face0 + turn * u, z=z, lean=-6, lift=0 if last else lift),
            ease_last if last else "linear",
            armR=arm,
        )


# ---------------- Entrée : il se met en garde et fait tourner la lame entre ses doigts ----------------
c = Clip("KnifeEntry", 1.0, span=(-3, 3))
c.k(0.0, STAND)
c.k(0.2, STAND, "out", root={"pos": [0, 0, 0.05], "rot": [0, 0, 6]}, armR={"sh": [70, -8, 20], "el": 110}, neck=[-12, 0, 8])
c.k(0.42, STAND, "inout", root={"pos": [0, 0, -0.1], "rot": [-4, 0, 10]}, armR={"sh": [84, -2, 28], "el": 120, "wr": [0, 0, 20]}, neck=[-8, 0, 0])
# Il plonge en garde, un peu trop bas, puis se cale
c.k(0.62, merge(GUARD, {"root": {"pos": [0, 0, -0.78]}, "spine": [-14, 0, 6]}), "in")
c.k(0.82, GUARD, "out")
c.k(1.0, GUARD)
c.ev("Spin", 0.12).ev("SpinEnd", 0.5).ev("Grip", 0.5).done()

# ---------------- Garde : respiration en boucle entre deux phrases ----------------
c = Clip("KnifeGuard", 1.2, span=(-3, 3), loop=True)
c.k(0.0, GUARD)
c.k(0.6, merge(GUARD_LOW, {"armR": {"sh": [55, -22, 10]}, "armL": {"sh": [70, 14, -6]}}))
c.k(1.2, GUARD)
c.done()


# ---------------- Phrase A : ruée-rafale, puis salto arrière jusqu'au cercle ----------------
DASH_ARMS = {"armR": {"sh": [-45, -18, 0], "el": 25, "wr": [0, 0, 0]}, "armL": {"sh": [-45, 18, 0], "el": 25}}
TUCK_ARMS = {"armR": {"sh": [60, -20, 0], "el": 120}, "armL": {"sh": [60, 20, 0], "el": 120}}


def dash_in(c, t0=0.0, to_y=STRIKE_Y):
    """Anticipation, ruée très basse avec les bras en arrière, freinage devant le mannequin."""
    c.k(t0, GUARD)
    c.k(t0 + 0.16, merge(GUARD, {"root": {"pos": [0, -0.3, -0.85], "rot": [-24, 0, 10]}, "spine": [-14, 0, -8]}), "out", armR={"sh": [10, -30, 0], "el": 110})
    c.k(
        t0 + 0.3,
        merge(
            {"root": {"pos": [0, to_y * 0.52, -0.75], "rot": [-38, 0, 4]}, "spine": [-10, 0, 0], "neck": [20, 0, -4]},
            DASH_ARMS,
            feet([0.6, to_y * 0.4, 0.25], [-0.6, to_y * 0.6, 0.35]),
        ),
        "in",
    )
    c.ev("Dash", t0 + 0.18).ev("DashEnd", t0 + 0.4)


def backflip_home(c, t):
    """Salto arrière groupé depuis le mannequin, réception accroupie au centre du cercle."""
    c.k(t, merge(stance(z=0.15, lean=8, back=(0.6, -0.5), front=(-0.6, 0.1)), {"spine": [10, 0, 0]}), "out", armR={"sh": [170, 0, 0], "el": 0})
    c.ev("Jump", t)
    c.k(t + 0.12, merge({"root": {"pos": [0, STRIKE_Y - 2.2, 2.0], "rot": [110, 0, 4]}, "spine": [-20, 0, 0], "neck": [-10, 0, 0]}, TUCK_ARMS, feet([0.45, 0.6, 1.4], [-0.45, 0.6, 1.4], rel=1.0)), "out")
    c.k(t + 0.32, merge({"root": {"pos": [0, STRIKE_Y * 0.5, 3.2], "rot": [250, 0, 8]}, "spine": [-24, 0, 0], "neck": [-10, 0, 0]}, TUCK_ARMS, feet([0.45, 0.8, 1.6], [-0.45, 0.8, 1.6], rel=1.0)), "linear")
    c.k(
        t + 0.5,
        merge(
            {"root": {"pos": [0, 0.9, 0.9], "rot": [345, 0, 12]}, "spine": [-6, 0, 2], "neck": [0, 0, -10]},
            {"armR": {"sh": [40, -40, 0], "el": 60}, "armL": {"sh": [40, 40, 0], "el": 60}},
            feet([0.7, 0.4, 0.3], [-0.6, 1.2, 0.3], rel=1.0),
        ),
        "in",
    )
    # Réception accroupie, il glisse un peu en arrière puis remonte en garde
    c.k(t + 0.62, merge(GUARD, {"root": {"pos": [0, 0.3, -1.05], "rot": [345, 0, 14]}, "spine": [-18, 0, 4]}, feet([0.85, -0.3, 0], [-0.65, 0.9, 0])), "out", armL={"sh": [30, 50, 0], "el": 20})
    c.ev("Land", t + 0.6)
    c.k(t + 0.9, merge(GUARD, {"root": {"pos": [0, 0, -0.7], "rot": [350, 0, 14]}}))
    c.k(t + 1.2, merge(GUARD, {"root": {"rot": [350, 0, 14]}}))
    return t + 1.2


def dash_back(c, t, y0):
    """Ruée à reculons de y0 jusqu'au cercle (ramassé, glissade arrière pieds devant, freinage),
    puis remise en garde. Même gabarit que dash() de common.py (48 studs/s)."""
    dur = max(0.14, min(0.32, y0 / 48.0))
    tw = t + 0.06
    c.k(tw, stance(y=y0, z=-0.85, lean=-16, back=(0.8, -0.8), front=(-0.65, 0.8)), "out")
    c.k(tw + dur * 0.55, stance(y=y0 * 0.45, z=-0.7, lean=-6, lift=0.25, back=(0.7, -0.5), front=(-0.6, 1.3)), "linear",
        armL=DASH_ARMS["armL"])
    c.k(tw + dur, stance(y=0.0, z=-0.85, lean=-18, back=(0.8, -1.0), front=(-0.65, 0.9)), "out")
    c.ev("Dash", tw - 0.02).ev("DashEnd", tw + dur)
    c.k(tw + dur + 0.22, GUARD, "inout")
    return snap(tw + dur + 0.22)


def dash_phrase(name, kinds, gap):
    c = Clip(name, 0, span=(-3, 15))
    dash_in(c)
    t = 0.52
    windup(c, kinds[0], 0.42, z=-0.7, lean=-16)
    for kind in kinds:
        if kind == "rise":
            rising(c, t)
            t += 0.1
        else:
            cut(c, kind, t)
            t += gap
    c.d["duration"] = round(backflip_home(c, t), 3)
    return c.done()


dash_phrase("KnifeDash", ["hook", "back", "rise"], 0.18)
# Palier x1.5 : la même, avec une rafale de cinq
dash_phrase("KnifeDashPlus", ["hook", "back", "hook", "back", "rise"], 0.15)


# ---------------- Phrase B : lancer-rappel ----------------
c = Clip("KnifeThrow", 0, span=(-3, 15))
c.k(0.0, GUARD)
# Armé : lame au-dessus de l'épaule, main gauche pointée vers le mannequin
c.k(0.16, stance(y=0, yaw=-30, spine_yaw=-20, z=-0.6, back=(0.85, -0.55), front=(-0.65, 0.55)), "out",
    armR={"sh": [150, 0, -30], "el": 90}, armL={"sh": [85, 0, 10], "el": 5})
# Lâcher : tout le corps fouette vers l'avant
c.k(0.28, stance(y=0.3, yaw=25, spine_yaw=15, lean=-18, back=(0.85, -0.55), front=(-0.65, 0.55)), "in",
    armR={"sh": [95, 0, 10], "el": 0}, armL={"sh": [20, 20, 20], "el": 60})
c.ev("Throw", 0.27).ev("Stick", 0.42).ev("Hit", 0.42)
c.k(0.4, stance(y=0.3, yaw=30, spine_yaw=18, lean=-20, back=(0.85, -0.55), front=(-0.65, 0.55)), "out",
    armR={"sh": [60, 0, 25], "el": 20})
# Ruée vers sa lame, main tendue
c.k(0.48, merge(GUARD, {"root": {"pos": [0, 0.1, -0.85], "rot": [-24, 0, 10]}}), "inout", armR={"sh": [30, 0, 0], "el": 60})
c.k(0.58, merge({"root": {"pos": [0, 5.8, -0.75], "rot": [-38, 0, 4]}, "spine": [-10, 0, 0], "neck": [20, 0, -4]}, DASH_ARMS, feet([0.6, 4.5, 0.25], [-0.6, 6.8, 0.35])), "in")
c.ev("Dash", 0.5).ev("DashEnd", 0.68)
c.k(0.68, stance(lean=-20, z=-0.6), "out", armR={"sh": [100, 0, -10], "el": 15}, armL={"sh": [40, 20, 20], "el": 60})
c.ev("Catch", 0.7)
# Il l'arrache en tournant : un tour complet, bras tendu, la lame passe devant le mannequin à 90°
c.k(0.76, stance(yaw=-25, spine_yaw=-15, z=-0.7, lean=-12), "out", armR={"sh": [70, 0, -20], "el": 90})
spin_keys(c, 0.76, 1.04, 0, STRIKE_Y, 0, 360, {"sh": [90, 0, -90], "el": 0})
c.ev("Hit", 0.83)
# Ruée à reculons jusqu'au cercle, d'un trait, face au mannequin
dash_back(c, 1.06, STRIKE_Y)
c.d["duration"] = 1.6
c.done()


# ---------------- Phrase C : slalom, puis glissade au sol jusqu'au cercle ----------------
c = Clip("KnifeSlalom", 0, span=(-3, 15))
c.k(0.0, GUARD)
# Ruée d'un trait, en biais, qui finit sur la droite du mannequin
c.k(0.08, stance(y=0, z=-0.95, lean=-24, back=(0.8, -1.0), front=(-0.65, 0.7)), "out")
c.ev("Dash", 0.06)
c.k(0.18, merge(stance(x=0.7, y=5.4, z=-0.75, lean=-40, lift=0.35, back=(0.55, -1.7), front=(-0.55, 0.3)), DASH_ARMS), "linear")
c.k(0.27, stance(x=1.3, y=9.2, z=-0.8, lean=-20, roll=-12), "out", armR={"sh": [40, 0, -30], "el": 70})
c.ev("DashEnd", 0.27)
# Un coup à chaque changement d'appui, en glissant de part et d'autre du mannequin
windup(c, "hook", 0.34, x=0.4, z=-0.6)
cut(c, "hook", 0.42, x=-0.3)
cut(c, "back", 0.6, x=-1.0)
cut(c, "hook", 0.78, x=-0.2)
# Glissade sur le genou, en arrière, d'un trait jusqu'au centre du cercle
c.k(0.88, stance(y=STRIKE_Y - 0.4, z=-1.0, lean=8, back=(0.7, -1.4), front=(-0.6, 0.9)), "out",
    armR={"sh": [70, 0, -70], "el": 30}, armL={"sh": [40, 0, 60], "el": 20})
c.ev("Slide", 0.88)
c.k(1.2, stance(y=0.6, z=-1.05, lean=14, back=(0.7, -1.4), front=(-0.6, 0.9)), "out",
    armR={"sh": [60, 0, -60], "el": 40}, armL={"sh": [30, 0, 50], "el": 30})
c.ev("SlideEnd", 1.18)
c.k(1.42, merge(GUARD, {"root": {"pos": [0, 0.2, -0.7]}}), "inout")
c.k(1.62, GUARD)
c.d["duration"] = 1.62
c.done()


# ---------------- Tour : lame lancée en l'air, pirouette, rattrapée dans le dos ----------------
c = Clip("KnifeTrick", 1.7, span=(-3, 3))
c.k(0.0, GUARD)
c.k(0.14, stance(y=0, z=-0.75, back=(0.85, -0.55), front=(-0.65, 0.55)), "out", armR={"sh": [40, 0, 0], "el": 60})
c.k(0.25, stance(y=0, z=0.0, lean=2, back=(0.85, -0.55), front=(-0.65, 0.55)), "in", armR={"sh": [165, 0, 0], "el": 0}, neck=[-30, 0, 0])
c.ev("Toss", 0.25)
spin_keys(c, 0.3, 0.78, 0, 0, 0, 360, {"sh": [20, -40, 0], "el": 30}, lift=0.45, z=0.1)
# Rattrapée dans le dos : bras droit derrière les reins, regard par-dessus l'épaule
c.k(0.9, stance(y=0, z=-0.45, back=(0.85, -0.55), front=(-0.65, 0.55)), "out",
    armR={"sh": [-55, 0, 35], "el": 85}, armL={"sh": [75, 14, -8], "el": 40}, neck=[-10, 0, 25])
c.ev("Catch", 0.95)
c.k(1.15, stance(y=0, z=-0.45, back=(0.85, -0.55), front=(-0.65, 0.55)), "inout",
    armR={"sh": [-50, 0, 30], "el": 85}, neck=[0, 0, 15])
# La lame repasse devant en tournant
c.k(1.4, GUARD, "inout", armR={"sh": [75, -10, 20], "el": 110})
c.ev("Spin", 1.2).ev("SpinEnd", 1.45)
c.k(1.7, GUARD)
c.done()


# ---------------- Palier x2 : saut par-dessus le mannequin, rafale de six dans son dos ----------------
c = Clip("KnifeLeap", 0, span=(-3, 21))
dash_in(c, to_y=9.5)
c.k(0.4, stance(y=9.5, z=-0.85, lean=-22, back=(0.7, -0.6), front=(-0.6, 0.6)), "out", **DASH_ARMS)
c.ev("Jump", 0.42)
# Salto avant : tête en bas au-dessus du mannequin, coup vers le bas
c.k(0.52, merge({"root": {"pos": [0, 11.6, 3.4], "rot": [-70, 0, 0]}, "spine": [-10, 0, 0]}, TUCK_ARMS, feet([0.45, 0.4, 1.2], [-0.45, 0.4, 1.2], rel=1.0)), "out")
c.k(0.6, merge({"root": {"pos": [0, 13.2, 6.4], "rot": [-150, 0, 0]}, "spine": [8, 0, 0]}, {"armR": {"sh": [150, 0, -45], "el": 40}}, feet([0.5, -0.2, 0.6], [-0.5, -0.2, 0.6], rel=1.0)), "linear")
c.k(0.68, merge({"root": {"pos": [0, 14.4, 6.6], "rot": [-190, 0, 0]}, "spine": [8, 0, 0]}, {"armR": {"sh": [175, 0, 40], "el": 10}}, feet([0.5, -0.2, 0.6], [-0.5, -0.2, 0.6], rel=1.0)), "in")
c.ev("Hit", 0.68)
c.k(0.82, merge({"root": {"pos": [0, 16.6, 3.0], "rot": [-300, 0, 0]}, "spine": [-14, 0, 0]}, TUCK_ARMS, feet([0.45, 0.6, 1.2], [-0.45, 0.6, 1.2], rel=1.0)), "linear")
# Réception de l'autre côté, dos au mannequin, puis demi-tour
c.k(0.94, merge(stance(y=18.4, z=-0.9, lean=-16), {"root": {"rot": [-376, 0, 10]}}), "in", **GUARD_ARMS)
c.ev("Land", 0.94)
c.k(1.0, merge(stance(y=18.2, face=90, z=-0.5, lift=0.3), {"root": {"rot": [-366, 0, 100]}}), "linear")
c.k(1.08, merge(stance(y=BEHIND_Y, face=180, z=-0.6), {"root": {"rot": [-370, 0, 190]}}), "out")
# Rafale de six, de l'autre côté
windup(c, "hook", 1.12, y=BEHIND_Y, face=180)
for i, kind in enumerate(["hook", "back", "hook", "back", "hook", "back"]):
    cut(c, kind, 1.2 + i * 0.12, follow=0.05, y=BEHIND_Y, face=180)
# Il repasse à côté du socle en ruée et revient au cercle, puis se retourne
t = 1.2 + 5 * 0.12 + 0.1
c.k(t + 0.06, merge(stance(y=BEHIND_Y, face=180, z=-0.85, lean=-24), DASH_ARMS), "out")
c.ev("Dash", t + 0.08)
c.k(t + 0.18, merge(stance(x=2.4, y=15.6, face=180, z=-0.75, lean=-36, lift=0.3), DASH_ARMS), "linear")
c.k(t + 0.28, merge(stance(x=3.2, y=12.0, face=180, z=-0.75, lean=-36, lift=0.3), DASH_ARMS), "linear")
c.k(t + 0.44, merge(stance(x=1.0, y=1.6, face=180, z=-0.75, lean=-30, lift=0.3), DASH_ARMS), "in")
c.ev("DashEnd", t + 0.5)
c.k(t + 0.54, stance(x=0, y=0.6, face=200, z=-0.9, lean=-6), "out", armR={"sh": [40, -40, 0], "el": 60}, armL={"sh": [40, 40, 0], "el": 60})
c.k(t + 0.64, stance(x=0, y=0.2, face=270, z=-0.6, lift=0.3), "linear")
c.k(t + 0.74, merge(GUARD, {"root": {"rot": [-10, 0, 374]}}), "out")
c.k(t + 1.0, merge(GUARD, {"root": {"rot": [-10, 0, 374]}}))
c.d["duration"] = round(t + 1.0, 3)
c.done()


# ---------------- Sortie (QUITTER) : la lame virevolte et rentre à la hanche ----------------
c = Clip("KnifeExit", 1.1, span=(-3, 3))
c.k(0.0, GUARD)
c.k(0.25, STAND, "out", root={"pos": [0, 0, -0.1], "rot": [0, 0, 8]}, armR={"sh": [70, 0, 10], "el": 100}, neck=[-10, 0, 6])
c.ev("Spin", 0.25).ev("SpinEnd", 0.62)
c.k(0.6, STAND, "inout", root={"pos": [0, 0, 0], "rot": [0, 0, 4]}, armR={"sh": [80, 0, 0], "el": 110})
c.k(0.78, STAND, "in", armR={"sh": [-15, -10, 0], "el": 25})
c.ev("Sheathe", 0.78)
c.k(1.1, STAND)
c.done()
