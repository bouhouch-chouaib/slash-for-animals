"""Set d'entraînement Katana (doc 05 §5, doc 07 §1 E) : immobilité, puis l'éclair.

_intent : katana tenu à deux mains, la droite contre la garde, la gauche au bout du manche ; en garde
(chudan) les mains devant le nombril, la pointe vers la gorge du mannequin. Fourreau à la hanche
gauche, tranchant vers le haut : on dégaine d'un trait à l'horizontale d'une main (nukitsuke), on
secoue la lame d'un coup sec (chiburi), on rengaine lentement en la ramenant vers la hanche (noto).
Les coups sont portés par les deux bras et les hanches, la lame suit, la pointe mène.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
import math

STRIKE_Y = 9.4  # bassin quand il frappe : la lame (4,4 studs) atteint le mannequin
BEHIND_Y = 19.0  # après la traversée, de l'autre côté du mannequin
GAP = WEAPONS["Katana"]["Gap"]

CHUDAN = hand([0.25, 1.45, 0.75], [-8, 22, 0])
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.4], "rot": [-6, 0, 8]}, "spine": [-4, 0, 2], "neck": [2, 0, -8]},
    CHUDAN,
    two(GAP),
    feet([0.55, -0.75, 0], [-0.45, 0.75, 0]),
)
stance = make_stance(GUARD, STRIKE_Y)

# Main sur la poignée rengainée (hanche gauche), main gauche tient le fourreau ; la lame est cachée
HILT = merge(hand([-0.5, 0.9, 0.35], [175, -15, 180]), {"armL": {"two": 0, "sh": [20, 10, 30], "el": 60, "wr": [0, 0, 0]}})
# Juste dégainée : lame tendue à droite, à l'horizontale, d'une main
DRAWN = merge(hand([1.3, 1.1, 1.1], [-75, 4, 90]), {"armL": {"two": 0, "sh": [30, 10, 40], "el": 60}})
# Rengainage : lame ramenée en arrière vers la hanche gauche, tranchant en haut
NOTO = merge(hand([-0.2, 1.1, 0.5], [170, -18, 180]), {"armL": {"two": 0, "sh": [25, 10, 35], "el": 70}})

# ---------------- Coups à deux mains ----------------
CUTS = {
    # Kesa : diagonale de l'épaule droite vers la hanche gauche
    "kesa": {
        "wind": ([0.45, 0.2, 2.3], [-30, 125, 45], -24, -12),
        "hit": ([0.1, 1.6, 1.3], [10, 0, 45], 8, 4),
        "follow": ([-0.5, 1.0, 0.3], [50, -50, 45], 24, 12),
    },
    # Gyaku-kesa : remonte de la hanche gauche vers l'épaule droite
    "gyaku": {
        "wind": ([-0.5, 0.9, 0.2], [55, -45, -135], 22, 12),
        "hit": ([0.2, 1.7, 1.4], [-10, 15, -135], 0, 0),
        "follow": ([0.7, 0.6, 2.4], [-50, 100, -135], -22, -12),
    },
    # Shomen : de haut en bas, droit
    "shomen": {
        "wind": ([0.1, 0.0, 2.7], [0, 140, 0], 0, 0),
        "hit": ([0.05, 1.7, 1.25], [0, -4, 0], 0, 0),
        "follow": ([0.05, 1.3, 0.3], [0, -45, 0], 0, 0),
    },
    # Yoko : à l'horizontale, de droite à gauche
    "yoko": {
        "wind": ([1.0, 0.4, 1.3], [-100, 0, 90], -30, -14),
        "hit": ([0.1, 1.7, 1.3], [5, 0, 90], 4, 2),
        "follow": ([-0.9, 0.6, 1.3], [100, 0, 90], 32, 16),
    },
}


def cut_pose(kind, phase, **st):
    at, aim, yaw, spine_yaw = CUTS[kind][phase]
    return merge(stance(yaw=yaw, spine_yaw=spine_yaw, **st), hand(at, aim), two(GAP))


def windup(c, kind, t, **st):
    c.k(t, cut_pose(kind, "wind", **st), "out")


def cut(c, kind, t, follow=0.07, **st):
    c.k(t, cut_pose(kind, "hit", **st), "in")
    c.k(t + follow, cut_pose(kind, "follow", **st), "out")
    c.ev("Hit", t)


def face_to(dx, dy):
    """Lacet du corps pour regarder dans la direction (dx, dy) : 0 = vers le mannequin, + = à gauche."""
    return math.degrees(math.atan2(-dx, dy))


FLASH_ARMS = merge(hand([1.0, -0.7, 0.5], [-160, -12, 90]), {"armL": {"two": 0, "sh": [-40, 20, 0], "el": 20}})


def flash(c, t0, t1, p0, p1, face=None, z=-0.85):
    """Traversée éclair de p0 à p1 (bassin), très bas, la lame tendue en arrière."""
    f = face if face is not None else face_to(p1[0] - p0[0], p1[1] - p0[1])
    c.k(t0, merge(stance(x=p0[0], y=p0[1], face=f, z=z, lean=-30, lift=0.0), FLASH_ARMS), "in")
    mid = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2)
    c.k((t0 + t1) / 2, merge(stance(x=mid[0], y=mid[1], face=f, z=z + 0.1, lean=-38, lift=0.35), FLASH_ARMS), "linear")
    c.k(t1, merge(stance(x=p1[0], y=p1[1], face=f, z=z, lean=-26), FLASH_ARMS), "out")
    return f


# ---------------- Entrée : il salue d'un signe de tête et se met en garde, lentement ----------------
c = Clip("KatanaEntry", 1.3, span=(-3, 4))
c.k(0.0, merge(STAND, hand([0.9, 0.5, 0.2], [-5, -40, 0]), {"armL": {"two": 0}}))
c.k(0.3, merge(STAND, {"neck": [22, 0, 0], "spine": [10, 0, 0]}, hand([0.85, 0.6, 0.25], [-5, -40, 0])), "inout")
c.k(0.62, merge(GUARD, {"root": {"pos": [0, 0, -0.15]}}, hand([0.4, 1.2, 0.5], [-8, 5, 0]), two(GAP, 0.6)), "inout")
c.k(0.95, merge(GUARD, {"root": {"pos": [0, 0, -0.55]}}, hand([0.25, 1.5, 0.7], [-8, 26, 0]), two(GAP)), "out")
c.k(1.3, GUARD)
c.done()

# ---------------- Garde : immobile, seule la pointe vit ----------------
c = Clip("KatanaGuard", 1.6, span=(-3, 4), loop=True)
c.k(0.0, GUARD)
c.k(0.8, merge(GUARD, {"root": {"pos": [0, 0, -0.45]}}, hand([0.25, 1.45, 0.72], [-8, 20, 0])))
c.k(1.6, GUARD)
c.done()


# ---------------- Phrase A : rengaine, traverse d'un éclair, « tchak », les coups tombent après ----------------
c = Clip("KatanaFlash", span=(-3, 21))
c.k(0.0, GUARD)
c.k(0.22, merge(stance(y=0, z=-0.6, yaw=20), NOTO), "out")
c.ev("Sheathe", 0.2)
c.k(0.42, merge(stance(y=0, z=-0.95, lean=-22, yaw=25, back=(0.7, -1.0), front=(-0.6, 0.9)), HILT), "out")
# L'éclair : il dégaine en partant, passe à côté du mannequin, s'arrête dos à lui
c.ev("Draw", 0.46).ev("Dash", 0.46)
flash(c, 0.46, 0.68, (0.0, 0.0), (2.6, 13.6), face=0)
c.k(0.8, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.9, lean=-20, back=(0.7, -1.0), front=(-0.6, 1.0)), DRAWN), "out")
c.ev("DashEnd", 0.8)
# Immobile, dos au mannequin : il secoue la lame, la rengaine lentement… tchak
c.k(1.05, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.8, lean=-14), DRAWN), "inout")
c.k(1.16, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.75, lean=-12), hand([1.2, 1.2, 0.5], [-60, -25, 90]), {"armL": {"two": 0}}), "in")
c.ev("Flick", 1.16)
c.k(1.6, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.6, lean=-8, yaw=15), NOTO), "inout")
c.ev("Sheathe", 1.62)
c.k(1.7, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.55, lean=-6, yaw=12), HILT), "out")
# …et les coups tombent sur le mannequin, derrière lui
c.ev("Slashes", 1.66).ev("Hit", 1.68).ev("Hit", 1.78).ev("Hit", 1.88)
# Il revient au cercle d'un second éclair, par l'autre côté, et redégaine en garde
c.k(2.05, merge(stance(x=0.6, y=BEHIND_Y, face=0, z=-0.85, lean=-20), HILT), "inout")
c.ev("Dash", 2.08)
flash(c, 2.08, 2.32, (0.6, BEHIND_Y), (-2.6, 1.2), face=180)
c.k(2.44, merge(stance(x=0, y=0.4, face=90, z=-0.75, lift=0.3), HILT), "linear")
c.k(2.56, merge(stance(x=0, y=0, face=0, z=-0.8, lean=-18), HILT), "out")
c.ev("DashEnd", 2.5).ev("Draw", 2.6)
c.k(2.8, merge(GUARD, {"root": {"pos": [0, 0, -0.6]}}, hand([0.6, 1.3, 0.8], [-50, 10, 45]), two(GAP, 0.3)), "out")
c.k(3.1, GUARD)
c.done()


# ---------------- Phrase B : dégainage sur place, une lame d'air file le long du rail ----------------
c = Clip("KatanaDraw", span=(-3, 15))
c.k(0.0, GUARD)
c.k(0.22, merge(stance(y=0, z=-0.6, yaw=20), NOTO), "out")
c.ev("Sheathe", 0.2)
# Iai : très bas, la main sur la poignée, il attend…
c.k(0.45, merge(stance(y=0, z=-1.0, lean=-24, yaw=28, back=(0.75, -1.1), front=(-0.6, 1.0)), HILT), "out")
c.k(0.8, merge(stance(y=0, z=-1.05, lean=-25, yaw=30, back=(0.75, -1.1), front=(-0.6, 1.0)), HILT), "inout")
# …et dégaine d'un trait à l'horizontale ; la lame d'air part
c.ev("Draw", 0.82)
c.k(0.92, merge(stance(y=0.3, z=-0.8, lean=-18, yaw=-25, back=(0.75, -1.1), front=(-0.6, 1.3)), DRAWN), "in")
c.ev("Wave", 0.9).ev("Hit", 1.2)
c.k(1.3, merge(stance(y=0.3, z=-0.75, lean=-14, yaw=-30, back=(0.75, -1.1), front=(-0.6, 1.3)), DRAWN), "out")
# Chiburi, puis retour en garde à deux mains
c.k(1.5, merge(stance(y=0.2, z=-0.6, yaw=-10), hand([0.9, 1.4, 1.6], [-40, 60, 90]), {"armL": {"two": 0}}), "inout")
c.k(1.6, merge(stance(y=0.2, z=-0.65, yaw=-5), hand([1.1, 1.1, 0.4], [-50, -30, 90]), {"armL": {"two": 0}}), "in")
c.ev("Flick", 1.6)
c.k(1.9, merge(GUARD, {"root": {"pos": [0, 0, -0.55]}}, hand([0.4, 1.3, 0.7], [-20, 15, 30]), two(GAP, 0.6)), "inout")
c.k(2.2, GUARD)
c.done()


# ---------------- Phrase C : combo en trois coups ----------------
def combo_phrase(name, kinds):
    c = Clip(name, span=(-3, 13))
    c.k(0.0, GUARD)
    # Ruée d'un trait jusqu'au mannequin, lame basse ; il arrive armé
    t = dash(c, 0.0, 0.0, STRIKE_Y - 0.2, carry=merge(CHUDAN, two(GAP)), brake=False)
    windup(c, kinds[0], t, y=STRIKE_Y - 0.2)
    t += 0.1
    for i, kind in enumerate(kinds):
        cut(c, kind, t)
        nxt = kinds[i + 1] if i + 1 < len(kinds) else None
        if nxt:
            windup(c, nxt, t + 0.14)
            t += 0.22
    # Zanshin : un court instant en fin de coup, puis ruée à reculons jusqu'au cercle
    t += 0.16
    c.k(t, merge(stance(z=-0.7), CHUDAN, two(GAP)), "inout")
    dash_home(c, t, STRIKE_Y, carry=merge(CHUDAN, two(GAP)))
    return c.done()


combo_phrase("KatanaCombo", ["kesa", "gyaku", "shomen"])
# Palier x1.5 : cinq coups
combo_phrase("KatanaComboPlus", ["kesa", "gyaku", "yoko", "kesa", "shomen"])


# ---------------- Tour : chiburi d'un coup sec, rengainage lent, redégainé ----------------
c = Clip("KatanaTrick", 2.3, span=(-3, 4))
c.k(0.0, GUARD)
c.k(0.25, merge(stance(y=0, z=-0.45, yaw=-10), hand([0.9, 1.0, 1.9], [-40, 75, 90]), {"armL": {"two": 0, "sh": [30, 10, 30], "el": 60}}), "out")
c.k(0.34, merge(stance(y=0, z=-0.6, yaw=-5), hand([1.1, 1.1, 0.4], [-55, -35, 90]), {"armL": {"two": 0}}), "in")
c.ev("Flick", 0.34)
c.k(0.7, merge(stance(y=0, z=-0.55, yaw=5), hand([1.1, 1.15, 0.45], [-55, -35, 90]), {"armL": {"two": 0}}), "inout")
c.k(1.25, merge(stance(y=0, z=-0.5, yaw=15), NOTO), "inout")
c.ev("Sheathe", 1.28)
c.k(1.4, merge(stance(y=0, z=-0.5, yaw=12), HILT), "out")
c.k(1.7, merge(stance(y=0, z=-0.55, yaw=12), HILT), "inout")
c.ev("Draw", 1.74)
c.k(1.95, merge(GUARD, hand([0.6, 1.3, 0.8], [-40, 10, 45]), two(GAP, 0.4)), "out")
c.k(2.3, GUARD)
c.done()


# ---------------- Palier x2 : images multiples, quatre éclairs, des dizaines de traits au rengainage ----------------
c = Clip("KatanaStorm", span=(-4, 21))
c.k(0.0, GUARD)
c.k(0.16, merge(stance(y=0, z=-0.95, lean=-24, yaw=25), FLASH_ARMS), "out")
c.ev("Dash", 0.18)
pts = [(0.0, 0.0), (2.4, 19.0), (-3.2, 10.0), (3.2, 10.5), (-1.8, 19.0), (0.0, 0.0)]
t = 0.18
for (a, b) in zip(pts, pts[1:]):
    f = flash(c, t, t + 0.16, a, b)
    t += 0.24
c.ev("DashEnd", t - 0.04)
# De retour au cercle, il se retourne vers le mannequin et rengaine très lentement
c.k(t + 0.08, merge(stance(y=0, face=0, z=-0.9, lean=-18), DRAWN), "out")
c.k(t + 0.9, merge(stance(y=0, z=-0.6, lean=-8, yaw=15), NOTO), "inout")
c.ev("Sheathe", t + 0.92)
c.k(t + 1.0, merge(stance(y=0, z=-0.55, lean=-6, yaw=12), HILT), "out")
c.ev("Slashes", t + 0.96)
for i in range(6):
    c.ev("Hit", t + 0.98 + i * 0.09)
c.k(t + 1.6, merge(stance(y=0, z=-0.6, yaw=12), HILT), "inout")
c.ev("Draw", t + 1.64)
c.k(t + 1.85, merge(GUARD, hand([0.6, 1.3, 0.8], [-40, 10, 45]), two(GAP, 0.4)), "out")
c.k(t + 2.15, GUARD)
c.done()


# ---------------- Sortie (QUITTER) : chiburi, rengainage, main posée sur la poignée ----------------
c = Clip("KatanaExit", 1.5, span=(-3, 4))
c.k(0.0, GUARD)
c.k(0.18, merge(stance(y=0, z=-0.5, yaw=-8), hand([1.1, 1.1, 0.4], [-55, -35, 90]), {"armL": {"two": 0}}), "in")
c.ev("Flick", 0.18)
c.k(0.7, merge(STAND, {"root": {"rot": [0, 0, 12]}}, NOTO), "inout")
c.ev("Sheathe", 0.72)
c.k(0.85, merge(STAND, {"root": {"rot": [0, 0, 8]}}, HILT), "out")
c.k(1.5, merge(STAND, {"root": {"rot": [0, 0, 0]}}, HILT))
c.done()
