"""Outils communs aux sets d'entraînement (machette, hache, katana, épée géante, faux, doubles lames).

Le couteau (knife.py, le premier) a ses propres copies : il est publié tel quel.
Chargé avant chaque fichier de set, dans le même espace de noms :
    exec(open(r"<repo>/tools/anim/common.py", encoding="utf-8").read())
    exec(open(r"<repo>/tools/anim/machete.py", encoding="utf-8").read())

Les mains se placent de deux façons :
  - angles (armR.sh / el / wr), comme pour le couteau ;
  - position (armR.ik = 1) : la main va en armR.at (studs depuis le bassin, repère du corps : X sa
    droite, Y devant, Z en haut) et l'arme pointe selon armR.aim = [lacet, tangage, roulis] (à zéro :
    lame devant, tranchant en bas). C'est ce qu'on utilise pour les coups : on pense « où est la
    lame », pas « quels angles ».
  - armL.two = 1 : la main gauche se ferme sur le manche, armL.gap studs sous la droite.

Repères lus par le jeu (Config/ChoreoClips, Config/Choreo) : ceux du couteau (Hit, Dash/DashEnd,
Jump/Land, Slide/SlideEnd, Spin/SpinEnd, Toss, Catch, Sheathe, Throw/Stick), plus :
  Draw = l'arme réapparaît (dégainée) ; Ground = l'arme frappe le sol (poussière à la pointe) ;
  Drag / DragEnd = la pointe traîne au sol ;
  Wave = lame d'air verticale qui file vers le mannequin le long du rail (Crescent : à plat) ;
  Shock = onde de choc au sol vers le mannequin (pour ces trois-là, le Hit suivant est l'arrivée) ;
  Slashes = traits de coupe qui apparaissent sur le mannequin ;
  Boomerang / Sidearm / Orbit = l'arme lancée revient (vertical, de côté, tours autour du
  mannequin), Catch quand elle est rattrapée ; Roll = l'arme roule autour de la nuque ;
  Swap = les deux lames changent de main ; Crack = la nuque craque (son) ;
  Flick = coup sec pour secouer la lame (son).
"""
import copy
import math

FPS_ANIM = 30
DUMMY_Y = 14.0  # centre du mannequin ; son corps fait 2 x 1,4, son socle 3,6 (bord à 12,2)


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
    {"armR": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0], "ik": 0}, "armL": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0], "two": 0}},
    feet([0.5, 0, 0], [-0.5, 0, 0]),
)


def hand(at, aim, ik=1.0, **extra):
    """Main droite placée : prise en `at` (depuis le bassin), arme orientée `aim`."""
    return {"armR": merge({"ik": ik, "at": list(at), "aim": list(aim)}, extra)}


def hand_l(at, aim, ik=1.0, **extra):
    return {"armL": merge({"ik": ik, "at": list(at), "aim": list(aim)}, extra)}


def two(gap, w=1.0, **extra):
    """Main gauche sur le manche, `gap` studs sous la droite."""
    return {"armL": merge({"two": w, "gap": gap}, extra)}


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
    def __init__(self, name, duration=0.0, span=(-3, 15), loop=False):
        self.name = name
        self.d = {"duration": duration, "span": list(span), "dummy": DUMMY_Y, "loop": loop, "events": [], "keys": []}
        CLIPS[name] = self.d

    def k(self, t, pose, ease="inout", **extra):
        self.d["keys"].append(key(t, pose, ease, **extra))
        return self

    def ev(self, name, t):
        self.d["events"].append([name, snap(t)])
        return self

    def end(self):
        return max(k["t"] for k in self.d["keys"]) if self.d["keys"] else 0.0

    def shift(self, after, by):
        """Décale de `by` secondes toutes les clés et tous les repères posés après `after` (pour
        raccourcir la suite d'un clip quand un déplacement devient plus court)."""
        for k in self.d["keys"]:
            if k["t"] > after + 1e-6:
                k["t"] = snap(k["t"] + by)
        for e in self.d["events"]:
            if e[1] > after + 1e-6:
                e[1] = snap(e[1] + by)
        if self.d["duration"] and self.d["duration"] > after:
            self.d["duration"] = round(self.d["duration"] + by, 4)
        for w in self.d.get("warps", []):
            if w[0] > after + 1e-6:
                w[0] += by
        return self

    def done(self, duration=None):
        if duration is not None:
            self.d["duration"] = round(duration, 4)
        elif not self.d["duration"]:
            self.d["duration"] = self.end()
        self.d["keys"].sort(key=lambda k: k["t"])
        # Angles du corps déroulés : chaque clé prend le tour le plus proche de la précédente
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


def make_stance(guard, strike_y):
    """Fabrique la fonction stance() d'un set : appuis posés autour du bassin (x, y), le corps tourné
    vers `face` (0 : le mannequin devant, 180 : dos au cercle) ; `yaw` tourne le corps sans bouger
    les pieds ; `lift` décolle les pieds."""

    def stance(x=0.0, y=strike_y, face=0.0, yaw=0.0, spine_yaw=0.0, z=-0.5, lean=-12.0, lift=0.0, roll=0.0,
               back=(0.8, -0.9), front=(-0.65, 0.8), spine_pitch=-6.0):
        a = math.radians(face)

        def place(o):
            return [x + o[0] * math.cos(a) - o[1] * math.sin(a), y + o[0] * math.sin(a) + o[1] * math.cos(a), lift]

        return merge(
            guard,
            {"root": {"pos": [x, y, z], "rot": [lean, roll, face + yaw]}, "spine": [spine_pitch, 0, spine_yaw]},
            feet(place(back), place(front)),
        )

    return stance


def turn_keys(c, stance, t0, t1, face0, turn, lift=0.4, last_ease="out", **st):
    """Pivot de `turn` degrés : une clé tous les 90° pour que les pieds tournent autour du bassin.
    `st` : autres réglages de stance et de bras (repris à chaque clé)."""
    arms = {k: st.pop(k) for k in list(st) if k in ("armR", "armL")}
    steps = max(1, round(abs(turn) / 90))
    for i in range(1, steps + 1):
        u = i / steps
        last = i == steps
        c.k(t0 + (t1 - t0) * u, merge(stance(face=face0 + turn * u, lift=0 if last else lift, **st), arms),
            last_ease if last else "linear")


DASH_ARMS = {"armL": {"ik": 0, "sh": [-45, 18, 0], "el": 25, "wr": [0, 0, 0], "two": 0}}  # bras gauche rejeté en arrière
# Ruée : chaque clip est écrit sur l'ancien gabarit (ramassé de `wind`, puis la course à 48 studs/s,
# 0,14 à 0,32 s). La ruée jouée est plus lisible : ramassé de DASH_WIND, course à DASH_SPEED (0,22 à
# 0,4 s). dash() pose ses clés dans la fenêtre de l'ancien gabarit et note un « warp » : finalize()
# étire cette fenêtre et décale toute la suite du clip (clés, repères, Hit mesurés, durée).
OLD_DASH_SPEED = 48.0
DASH_SPEED = 36.0  # studs par seconde pendant une ruée (10 studs en ~0,28 s)
DASH_WIND = 0.12  # ramassé avant de partir
DASH_CURVE = 2.4  # écart de l'arc des ruées droites, vers la droite du corps (la caméra est à gauche)
DASH_CURVE_FROM = 6.0  # ruées droites plus longues que ça (studs) : en arc


def _along(points, f):
    """Point à la fraction f (0..1) de la longueur d'une ligne brisée."""
    segs = [(a, b, math.hypot(b[0] - a[0], b[1] - a[1])) for a, b in zip(points, points[1:])]
    total = sum(l for _, _, l in segs) or 1.0
    d = f * total
    for a, b, l in segs:
        if d <= l or (a, b, l) == segs[-1]:
            u = 0.0 if l < 1e-6 else min(1.0, d / l)
            return a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
        d -= l
    return points[-1]


def dash(c, t, y0, y1, face=0.0, x0=0.0, x1=None, via=None, dur=None, carry=None, wind=0.08, end_lean=None, brake=True):
    """Ruée d'un trait de (x0, y0) à (x1, y1) : ramassé bas, départ en flèche (corps couché, jambe
    arrière tendue, bras rejetés), glisse, freinage en glissade. Le corps reste tourné vers `face` ;
    s'il part à reculons (face au mannequin en revenant), il glisse en arrière, pieds devant.
    `via` = (x, y) : point de passage (pour contourner le mannequin). Repères Dash / DashEnd
    (traînée, images rémanentes, poussière). `carry` : pose de l'arme (par défaut CARRY du set).
    brake=False : pas de clé d'arrivée (la phrase enchaîne avec sa propre pose, en (x1, y1), à
    l'instant renvoyé). Renvoie l'instant (sur l'ancien gabarit, voir finalize) où il est arrivé."""
    st = globals()["stance"]
    carry = carry or globals()["CARRY"]
    x1 = x0 if x1 is None else x1
    pts = [(x0, y0)] + ([tuple(via)] if via else []) + [(x1, y1)]
    old_dist = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
    if not via and abs(x1 - x0) < 0.5 and abs(y1 - y0) > DASH_CURVE_FROM:
        # Ruée en arc, côté opposé à la caméra : la traînée se voit de biais, pas de face
        pts = [(x0, y0), (x0 + DASH_CURVE, y0 + (y1 - y0) * 0.5), (x1, y1)]
    dist = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
    old_dur = dur or max(0.14, min(0.32, old_dist / OLD_DASH_SPEED))
    old_total = wind + old_dur
    new_dur = dur * 1.25 if dur else max(0.22, min(0.4, dist / DASH_SPEED))
    new_total = DASH_WIND + new_dur
    c.d.setdefault("warps", []).append([t, old_total, new_total])

    def at(offset):
        """Instant (ancien gabarit) qui deviendra t + offset une fois étiré."""
        return t + offset / new_total * old_total

    class _Raw:
        """Clés et repères posés sans arrondi à l'image : finalize() arrondit après l'étirement."""

        def k(self, time, pose, ease):
            k = key(0.0, pose, ease)
            k["t"] = time
            c.d["keys"].append(k)

        def ev(self, name, time):
            c.d["events"].append([name, time])
            return self

    raw = _Raw()

    a = math.radians(face)
    backward = (x1 - x0) * -math.sin(a) + (y1 - y0) * math.cos(a) < 0
    arms = merge(DASH_ARMS, carry)
    w, d = DASH_WIND, new_dur
    if backward:
        raw.k(at(w), merge(st(x=x0, y=y0, face=face, z=-0.95, lean=-20, back=(0.8, -0.8), front=(-0.65, 0.85)), carry), "out")
        px, py = _along(pts, 0.32)
        raw.k(at(w + d * 0.2), merge(st(x=px, y=py, face=face, z=-0.72, lean=-8, lift=0.3, back=(0.7, -0.4), front=(-0.6, 1.45)), arms), "linear")
        px, py = _along(pts, 0.86)
        raw.k(at(w + d * 0.65), merge(st(x=px, y=py, face=face, z=-0.75, lean=-12, lift=0.25, back=(0.7, -0.5), front=(-0.6, 1.5)), arms), "linear")
        if brake:
            raw.k(at(w + d), merge(st(x=x1, y=y1, face=face, z=-0.9, lean=-20 if end_lean is None else end_lean,
                                    back=(0.8, -1.0), front=(-0.65, 0.95)), carry), "out")
    else:
        # Ramassé : bas, buste penché, l'arme ramenée
        raw.k(at(w), merge(st(x=x0, y=y0, face=face, z=-1.15, lean=-28, back=(0.85, -1.35), front=(-0.65, 0.75), spine_pitch=-14), carry), "out")
        # Départ en flèche : couché vers l'avant, jambe arrière tendue, pieds décollés
        px, py = _along(pts, 0.3)
        raw.k(at(w + d * 0.2), merge(st(x=px, y=py, face=face, z=-0.62, lean=-44, lift=0.35, back=(0.5, -2.3), front=(-0.5, 0.75), spine_pitch=-8), arms), "linear")
        px, py = _along(pts, 0.85)
        raw.k(at(w + d * 0.65), merge(st(x=px, y=py, face=face, z=-0.68, lean=-40, lift=0.4, back=(0.55, -2.0), front=(-0.5, 1.0), spine_pitch=-8), arms), "linear")
        if brake:
            # Freinage : le pied avant loin devant, le buste se redresse
            raw.k(at(w + d), merge(st(x=x1, y=y1, face=face, z=-1.05, lean=-6 if end_lean is None else end_lean,
                                    back=(0.85, -1.4), front=(-0.65, 1.35)), carry), "out")
    raw.ev("Dash", at(w - 0.02)).ev("DashEnd", at(w + d))
    return t + old_total


def finalize():
    """Étire les ruées de chaque clip (voir dash) : la fenêtre de chaque ruée passe de l'ancien au
    nouveau gabarit, tout ce qui suit est décalé d'autant. À appeler une fois le fichier de set chargé
    (les Hit mesurés ajoutés), avant d'exporter ou de cuire les clips."""
    for d in CLIPS.values():
        warps = d.pop("warps", None)
        if not warps:
            continue

        def remap(t, warps=warps):
            out = t
            for s, o, n in warps:
                if t >= s + o - 1e-6:
                    out += n - o
                elif t > s + 1e-6:
                    out += (t - s) * (n / o - 1.0)
            return out

        for k in d["keys"]:
            k["t"] = snap(remap(k["t"]))
        for e in d["events"]:
            e[1] = snap(remap(e[1]))
        d["events"].sort(key=lambda e: e[1])
        if d["duration"]:
            d["duration"] = round(snap(remap(d["duration"])), 4)


def dash_home(c, t, y, x=0.0, carry=None, guard=None):
    """Ruée à reculons jusqu'au cercle, face au mannequin, puis remise en garde. Renvoie la fin."""
    guard = guard or globals()["GUARD"]
    ta = dash(c, t, y, 0.0, x0=x, x1=0.0, carry=carry)
    c.k(ta + 0.22, guard, "inout")
    return snap(ta + 0.22)


def jog(c, t0, y0, y1, n, dur, face=0.0, lean=-16.0, z=-0.3, lift=0.45, carry=None, feet0=None, guard=None, x0=0.0, x1=None):
    """n foulées de y0 à y1 (le pied le plus en arrière passe devant à chaque foulée), corps tourné
    vers `face` (0 : vers le mannequin, 180 : dos à lui). `guard` / `carry` : pose de base du set et
    arme portée (par défaut GUARD et CARRY du fichier de set). x0 -> x1 : il dérive sur le côté (pour
    contourner le mannequin). Renvoie la position des pieds à la fin."""
    guard = guard or globals()["GUARD"]
    carry = carry or globals()["CARRY"]
    direction = 1 if y1 >= y0 else -1
    x1 = x0 if x1 is None else x1
    fr, fl = feet0 or ([x0 + 0.8, y0 - 0.6, 0], [x0 - 0.6, y0 + 0.7, 0])
    fr, fl = list(fr), list(fl)
    for k in range(1, n + 1):
        y = y0 + (y1 - y0) * k / n
        ym = y0 + (y1 - y0) * (k - 0.5) / n
        x = x0 + (x1 - x0) * k / n
        xm = x0 + (x1 - x0) * (k - 0.5) / n
        moving_r = direction * fr[1] <= direction * fl[1]
        foot = fr if moving_r else fl
        x_side = (0.45 if moving_r else -0.45) + x
        new = [x_side, y + direction * 0.75, 0]
        mid = [x_side, (foot[1] + new[1]) / 2, lift]
        pump = 1 if moving_r else -1
        arm_l = {"sh": [45 + 25 * pump, 10, -10], "el": 70}
        tm = t0 + dur * (k - 0.5) / n
        tk = t0 + dur * k / n
        body = {"root": {"pos": [xm, ym, z + 0.2], "rot": [lean, 0, face + 4 * pump]}, "spine": [-4, 0, -6 * pump]}
        c.k(tm, merge(guard, body, carry, feet(mid if moving_r else fr, fl if moving_r else mid)), "linear", armL=arm_l)
        foot[0], foot[1], foot[2] = new
        body = {"root": {"pos": [x, y, z - 0.1], "rot": [lean, 0, face]}, "spine": [-6, 0, 0]}
        c.k(tk, merge(guard, body, carry, feet(fr, fl)), "linear", armL=arm_l)
    return fr, fl


# ---------------- Armes provisoires (en blocs) ----------------
# Repère du modèle : Y = le long de la lame (vers la pointe), Z = le dos de la lame (le tranchant
# est côté -Z), X = l'épaisseur ; origine = point de prise de la main droite. Exportées dans
# Config/TrainingWeapons par export_clips.py : le jeu tient exactement l'arme que l'animation suppose.
# Gap = écart des deux mains sur le manche (prise à deux mains) ; Spot = segment du tranchant qui
# compte pour toucher (début, fin, en Y, et décalage Z), vérifié par probe() ; Trail = bas et haut de
# la traînée le long de Y.
WEAPONS = {
    "Machete": {
        "Blocks": [
            {"Name": "Handle", "Size": [0.22, 1.2, 0.3], "Offset": [0, 0, 0], "Color": "#5A3A28"},
            {"Name": "Guard", "Size": [0.3, 0.14, 0.5], "Offset": [0, 0.67, 0], "Color": "#3A3E4E"},
            {"Name": "Blade", "Size": [0.1, 2.0, 0.48], "Offset": [0, 1.74, 0], "Color": "#C9CED6"},
            {"Name": "Tip", "Size": [0.1, 0.6, 0.62], "Offset": [0, 3.04, -0.07], "Color": "#C9CED6"},
        ],
        "Spot": [1.2, 3.2, 0.0],
        "Trail": [1.0, 3.3],
    },
    "Axe": {
        "Blocks": [
            {"Name": "Haft", "Size": [0.24, 2.7, 0.28], "Offset": [0, 0.55, 0], "Color": "#7A5236"},
            {"Name": "Head", "Size": [0.26, 0.55, 0.5], "Offset": [0, 1.6, 0.05], "Color": "#3A3E4E"},
            {"Name": "Bit", "Size": [0.12, 1.0, 0.75], "Offset": [0, 1.6, -0.55], "Color": "#C9CED6"},
            {"Name": "Spike", "Size": [0.16, 0.25, 0.4], "Offset": [0, 1.6, 0.45], "Color": "#3A3E4E"},
        ],
        "Spot": [1.2, 2.1, -0.6],
        "Trail": [1.1, 2.1],
    },
    "Katana": {
        "Blocks": [
            {"Name": "Handle", "Size": [0.24, 1.9, 0.3], "Offset": [0, -0.35, 0], "Color": "#2B2238"},
            {"Name": "Guard", "Size": [0.5, 0.1, 0.55], "Offset": [0, 0.66, 0], "Color": "#B88A2E"},
            {"Name": "Blade", "Size": [0.08, 2.0, 0.3], "Offset": [0, 1.71, 0], "Color": "#DDE2EA"},
            {"Name": "Point", "Size": [0.08, 1.8, 0.26], "Offset": [0, 3.6, 0.05], "Color": "#DDE2EA"},
        ],
        "Gap": 0.85,
        "Spot": [1.4, 4.4, 0.0],
        "Trail": [1.0, 4.5],
        # Fourreau à la hanche gauche (repère du bas du torse : X droite, Y haut, Z arrière)
        "Scabbard": [
            {"Name": "Saya", "Size": [0.3, 3.6, 0.38], "Offset": [0, 0, 0], "Color": "#2B2238"},
            {"Name": "Mouth", "Size": [0.36, 0.2, 0.44], "Offset": [0, 1.75, 0], "Color": "#B88A2E"},
        ],
        # Centre du fourreau dans le repère du bas du torse, inclinaison (bouche vers l'avant et le haut)
        "ScabbardAt": {"Position": [-1.0, -0.7, 0.95], "Pitch": -70},
    },
    "Greatsword": {
        "Blocks": [
            {"Name": "Handle", "Size": [0.3, 2.0, 0.34], "Offset": [0, -0.4, 0], "Color": "#3A2A20"},
            {"Name": "Guard", "Size": [0.4, 0.35, 1.9], "Offset": [0, 0.78, 0], "Color": "#3A3E4E"},
            {"Name": "Blade", "Size": [0.22, 4.0, 1.1], "Offset": [0, 2.95, 0], "Color": "#B8BEC8"},
            {"Name": "Tip", "Size": [0.2, 0.5, 0.6], "Offset": [0, 5.2, 0], "Color": "#B8BEC8"},
        ],
        "Gap": 0.95,
        "Spot": [1.6, 5.3, 0.0],
        "Trail": [1.2, 5.4],
    },
    "Scythe": {
        "Blocks": [
            {"Name": "Shaft", "Size": [0.22, 5.4, 0.22], "Offset": [0, 0.4, 0], "Color": "#4A3A5E"},
            {"Name": "Collar", "Size": [0.32, 0.35, 0.4], "Offset": [0, 2.95, 0], "Color": "#3A3E4E"},
            {"Name": "Blade", "Size": [0.1, 0.55, 1.7], "Offset": [0, 3.0, -1.0], "Color": "#C9CED6"},
            {"Name": "Curve", "Size": [0.1, 0.45, 1.1], "Offset": [0, 2.75, -2.2], "Color": "#C9CED6"},
            {"Name": "Point", "Size": [0.1, 0.4, 0.6], "Offset": [0, 2.45, -2.85], "Color": "#C9CED6"},
        ],
        "Gap": 1.3,
        # La lame est perpendiculaire au manche : le point qui touche est sur elle (Z négatif)
        "Spot": [2.5, 3.1, -1.8],
        "Trail": [2.6, 3.2],
    },
    "Dual": {
        "Blocks": [
            {"Name": "Handle", "Size": [0.2, 1.1, 0.26], "Offset": [0, 0, 0], "Color": "#3A2A20"},
            {"Name": "Guard", "Size": [0.36, 0.1, 0.5], "Offset": [0, 0.6, 0], "Color": "#B88A2E"},
            {"Name": "Blade", "Size": [0.08, 2.1, 0.34], "Offset": [0, 1.7, 0], "Color": "#DDE2EA"},
        ],
        "Pair": True,  # une lame dans chaque main
        "Spot": [0.9, 2.7, 0.0],
        "Trail": [0.9, 2.75],
    },
}
