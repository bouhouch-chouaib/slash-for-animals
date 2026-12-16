"""Set d'entraînement Katana (doc 05 §5, doc 07 §1 E) : l'éclair, sans jamais s'arrêter.

_intent : katana tenu à deux mains, la droite contre la garde, la gauche au bout du manche ; en garde
(chudan) les mains devant le nombril, la pointe vers la gorge du mannequin. Fourreau à la hanche
gauche, tranchant vers le haut : on dégaine d'un trait à l'horizontale d'une main (nukitsuke), on
rengaine en la ramenant vers la hanche (noto) pendant que les coupes des traversées éclatent encore.
Les coups sont portés par les deux bras et les hanches, la lame suit, la pointe mène.
Charger common.py avant (voir son en-tête). Repères : voir common.py.
"""
import math

REACH_Y = 4.6  # du bassin au mannequin quand il frappe : la lame (4,4 studs) l'atteint
GAP = WEAPONS["Katana"]["Gap"]

CHUDAN = hand([0.25, 1.45, 0.75], [-8, 22, 0])
GUARD = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.4], "rot": [-6, 0, 8]}, "spine": [-4, 0, 2], "neck": [2, 0, -8]},
    CHUDAN,
    two(GAP),
    feet([0.55, -0.75, 0], [-0.45, 0.75, 0]),
)
stance = make_stance(GUARD, DUMMY_Y - REACH_Y)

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


ONE = {"armL": {"two": 0, "sh": [-35, 25, 0], "el": 25}}  # bras gauche rejeté, lame d'une main
STYLE = make_style(
    stance, cut_pose, REACH_Y, merge(hand([0.45, 0.6, 1.7], [-12, 85, 20]), two(GAP)),
    whirl=merge(hand([1.3, 0.7, 1.1], [-80, 2, 90]), ONE), blade=-80,
    lash={
        "wind": merge(hand([1.0, -0.7, 0.6], [-160, -10, 90]), ONE),
        "hit": merge(hand([1.3, 0.5, 1.1], [-82, 2, 90]), ONE),
        "follow": merge(hand([0.6, 1.5, 1.4], [10, 25, 90]), ONE),
        "flip": merge(hand([1.0, 0.2, 2.2], [-80, 45, 90], full=1), ONE),
    },
)


def rain(f, n, every=0.07):
    """Il rengaine en glissant vers l'arrière pendant que `n` coupes éclatent l'une après l'autre, puis
    bondit et dégaine d'un trait, à l'horizontale : le coup le plus fort de la phrase."""
    f._flush(0.2)
    t0 = f.t
    at = dict(zip(("x", "y"), station(f.face, f.r)), face=f.face)
    far = dict(zip(("x", "y"), station(f.face, f.r + 2.6)), face=f.face)  # jamais immobile : il recule
    low = {"back": (0.75, -1.1), "front": (-0.6, 1.0)}
    f.c.k(t0 + 0.14, merge(stance(z=-0.8, lean=-14, yaw=24, **low, **at), NOTO), "arm")
    f.c.ev("Slashes", t0 + 0.12).ev("Sheathe", t0 + 0.13)
    for i in range(n):
        f.c.ev("Hit", t0 + 0.14 + every * i)
    t = snap(t0 + 0.14 + every * (n - 1))
    f.c.k(max(t + 0.06, t0 + 0.3), merge(stance(z=-1.05, lean=-26, yaw=34, **low, **far), HILT), "linear")
    T = snap(max(t + 0.06, t0 + 0.3) + 0.2)
    f.c.ev("Draw", T - 0.12)
    f.c.k(T, merge(stance(z=-0.8, lean=-18, yaw=-12, **low, **at), hand([0.3, 1.8, 1.3], [4, 2, 90]), ONE), "strike")
    f.tail = (merge(stance(z=-0.8, lean=-14, yaw=-34, **low, **at), DRAWN), "arm")
    f.c.ev("Heavy", T)
    f.t = T
    return f


# ---------------- Entrée : il dégaine en bondissant ----------------
def flourish(c):
    c.k(0.0, merge(STAND, hand([0.9, 0.5, 0.2], [-5, -40, 0]), {"armL": {"two": 0}}))
    c.k(0.2, merge(stance(y=0, z=-0.5, yaw=15, lean=-6), hand([0.9, 0.9, 1.6], [-30, 70, 60]), {"armL": {"two": 0}}), "arm")
    c.k(0.36, merge(stance(y=0, z=-0.6, yaw=-10, lean=-8), hand([0.9, 0.8, 0.7], [-60, -30, 60]), {"armL": {"two": 0}}), "strike")


entry("KatanaEnter", STYLE, flourish, "kesa")
guard_loop("KatanaReady", STYLE, 1.4)

# ---------------- Valse : six coupes liées qui tournent autour de lui, la dernière tombe du ciel ----------------
f = Flow("KatanaWaltz", STYLE)
f.cut("kesa", 0.23).cut("gyaku", 0.2).cut("yoko", 0.2, turn=35).cut("kesa", 0.23, turn=-35).cut("gyaku", 0.23, up=1.2)
f.cut("shomen", 0.37, heavy=True, ev=("Land",)).cut("gyaku", 0.23).cut("yoko", 0.27, heavy=True)
f.end()

# ---------------- Éclairs : quatre traversées, il rengaine pendant que les coupes éclatent ----------------
f = Flow("KatanaLightning", STYLE)
f.cut("kesa", 0.23).through(0.27).through(0.27).through(0.27).through(0.27)
rain(f, 5)
f.end()

# ---------------- Lune : tour complet, salto, traversée ----------------
f = Flow("KatanaMoon", STYLE)
f.cut("yoko", 0.23).whirl(1, 0.33, finish="yoko", heavy=False).cut("gyaku", 0.23, up=0.8).flip(0.37).cut("kesa", 0.33)
f.through(0.3).cut("gyaku", 0.3).cut("shomen", 0.33, heavy=True)
f.end()

# ---------------- x1,5 : douze coupes sans respirer ----------------
f = Flow("KatanaWaltzPlus", STYLE)
f.flurry(["kesa", "gyaku", "yoko", "kesa"], 0.16, turn=45).flurry(["gyaku", "kesa", "gyaku", "yoko"], 0.16, turn=-90)
f.cut("gyaku", 0.23, turn=45, up=1.4).cut("shomen", 0.37, heavy=True, ev=("Land",)).through(0.27).through(0.27)
f.flurry(["yoko", "kesa", "gyaku"], 0.17).cut("shomen", 0.33, heavy=True)
f.end()

# ---------------- x2 : orage ; tours en l'air, six éclairs, pluie de coupes, dégainage ----------------
f = Flow("KatanaTempest", STYLE)
f.cut("gyaku", 0.2, up=1.0).whirl(2, 0.27, up=1.4, finish="yoko").through(0.23).through(0.23).through(0.23).through(0.23)
f.through(0.23).through(0.23)
rain(f, 9, 0.06)
f.flurry(["kesa", "gyaku", "kesa"], 0.15).cut("shomen", 0.33, heavy=True)
f.end()
