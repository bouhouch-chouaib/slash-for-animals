"""Outils communs aux sept sets d'entraînement (couteau, machette, hache, katana, épée géante, faux, doubles).
Chargé avant chaque fichier de set, dans le même espace de noms :
    exec(open(r"<repo>/tools/anim/common.py", encoding="utf-8").read())
    exec(open(r"<repo>/tools/anim/machete.py", encoding="utf-8").read())

Règle d'or : AUCUN temps mort. Une phrase est un enchaînement continu (Flow) : chaque coup part de la fin
du précédent, la phrase finit par une finition (Heavy) et rend la main tout de suite à la suivante. Deux
coups ne sont jamais séparés de plus de 0,5 s (vérifié par Tests/EconomyTest).

Les mains se placent de deux façons :
  - angles (armR.sh / el / wr) ;
  - position (armR.ik = 1) : la main va en armR.at (studs depuis le bassin, repère du corps : X sa
    droite, Y devant, Z en haut) et l'arme pointe selon armR.aim = [lacet, tangage, roulis] (à zéro :
    lame devant, tranchant en bas). C'est ce qu'on utilise pour les coups : on pense « où est la
    lame », pas « quels angles ».
  - armL.two = 1 : la main gauche se ferme sur le manche, armL.gap studs sous la droite.

Repères lus par le jeu (Config/ChoreoClips, Config/Choreo) :
  Hit = coup ; Heavy = finition (gros impact, arrêt sur image, secousse) ;
  Dash / DashEnd = ruée ; Slide / SlideEnd = glissade ; Spin / SpinEnd = tour ; Jump, Land = saut, réception ;
  Ground = l'arme frappe le sol ; Slashes = traits de coupe sur le mannequin ;
  Sheathe / Draw = la lame est rengainée / dégainée ; Throw, Stick, Orbit, Catch = arme lancée, plantée,
  qui tourne autour du mannequin, rattrapée ; Grip = changement de prise.
"""
import copy
import math

FPS_ANIM = 30
DUMMY_Y = 7.0  # centre du mannequin (Config/Dummies.StandDistance) ; son corps fait 2 x 1,4, son socle 3,6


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
    {"armR": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0], "ik": 0, "full": 0},
     "armL": {"sh": [0, 0, 0], "el": 0, "wr": [0, 0, 0], "two": 0, "ik": 0, "full": 0}},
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


# ---------------- Enchaînements ----------------
# Une phrase est une suite de coups sans temps mort : chaque mouvement part de l'impact précédent et
# finit sur le sien. Le personnage ne rentre plus au centre du cercle entre deux phrases : il reste au
# contact, à `reach` studs du mannequin, et tourne autour de lui. `face` (degrés) dit où il est : 0
# devant (côté cercle), 180 derrière ; il regarde toujours le mannequin. Chaque phrase commence et
# finit à face = 0, dans la pose `ready` du set : elles s'enchaînent donc dans n'importe quel ordre.
FRAME = 1.0 / FPS_ANIM
JUMP = 1.6  # studs de hauteur pour `up` = 1


def fwd(face):
    a = math.radians(face)
    return -math.sin(a), math.cos(a)


def station(face, r):
    """Place du bassin à `r` studs du mannequin, en le regardant dans la direction `face`."""
    fx, fy = fwd(face)
    return -fx * r, DUMMY_Y - fy * r


class Flow:
    """Compose une phrase. `cut_pose(kind, phase, **appuis)` : poses de coup du set ; `ready(**appuis)` :
    pose d'attente armée ; `whirl` : bras pendant les tours (lame tendue sur le côté) ; `lash` : bras
    quand il passe à côté du mannequin, lame tendue à sa droite ; `blade` : lacet de la lame pendant les
    tours (degrés, dans le repère du corps)."""

    def __init__(self, name, style, start_y=None):
        self.c = Clip(name, span=(-6, 14))
        self.s = style
        self.t = 0.0  # dernier impact
        self.face = 0.0
        self.r = style["reach"]
        self.tail = None  # accompagnement du dernier coup, posé quand on sait combien de temps il a
        self.busy = 0.0  # temps après l'impact pendant lequel il finit son passage ou retombe
        self.air = 0.0  # hauteur où l'a emporté le dernier coup montant : le suivant s'arme là-haut
        if start_y is None:
            x, y = station(0, self.r)
            self.c.k(0.0, style["ready"](x=x, y=y))

    def _at(self, face=None, r=None, u=None, frm=None):
        return station(self.face if face is None else face, self.r if r is None else r)

    def _flush(self, dt):
        """Accompagnement du coup d'avant : court si le suivant arrive vite."""
        if not self.tail:
            return 0.0
        f = min(self.s.get("follow", 0.09), dt * 0.34)
        f = max(FRAME, snap(f))
        if dt > 4.5 * FRAME:
            pose, ease = self.tail
            self.c.k(self.t + f, pose, ease)
        self.tail = None
        return f

    def cut(self, kind, dt, turn=0.0, r=None, heavy=False, up=0.0, wind=None, hit=None, ev=None, lean=None, follow_up=None):
        """Coup `kind` qui touche `dt` s après l'impact précédent. `turn` : il se déplace de tant de
        degrés autour du mannequin en armant. `up` : hauteur du bassin à l'impact (coup porté en l'air)."""
        dt = snap(max(dt, self.busy + 0.14) if self.busy else dt)
        up *= JUMP
        f = max(self._flush(dt), self.busy)
        self.busy = 0.0
        face1 = self.face + turn
        r1 = self.r if r is None else r
        tw = min(dt - FRAME, max(f + FRAME, snap(dt * (0.62 if not heavy else 0.58))))
        u = 0.75
        fm = self.face + turn * u
        x, y = station(fm, self.r + (r1 - self.r) * u)
        moved = abs(turn) > 30 or abs(r1 - self.r) > 1.2
        high = max(self.air, up * 0.25)
        self.air = 0.0
        wz = {"z": -0.25 + high, "lean": 4 if heavy else -4, "lift": max(0.3 if moved else 0.0, high * 0.8)}
        wz.update(wind or {})
        self.c.k(self.t + tw, self.s["cut"](kind, "wind", x=x, y=y, face=fm, **wz), "arm")
        T = self.t + dt
        x, y = station(face1, r1)
        # Le coup touche en montant ; le saut continue après lui
        hz = {"z": (-0.95 if heavy else -0.6) + up * 0.45, "lean": -24 if heavy else -16, "lift": up * 0.35}
        hz.update(hit or {})
        self.c.k(T, self.s["cut"](kind, "hit", x=x, y=y, face=face1, **hz), "strike")
        fz = dict(hz)
        fz["z"] = hz["z"] + (0.05 if follow_up is None else follow_up) + up * 0.4
        fz["lift"] = up * 0.75
        self.air = up
        self.tail = (self.s["cut"](kind, "follow", x=x, y=y, face=face1, **fz), "arm")
        self.c.ev("Heavy" if heavy else "Hit", T)
        for e in ev or ():
            self.c.ev(e, T)
        self.t, self.face, self.r = snap(T), face1, r1
        return self

    def flurry(self, kinds, every, turn=0.0, **kw):
        """Rafale : un coup toutes les `every` s, il glisse de `turn` degrés en tout."""
        for k in kinds:
            self.cut(k, every, turn=turn / len(kinds), **kw)
        return self

    def whirl(self, turns, per, r=None, up=0.0, drift=0.0, finish=None, heavy=True, start=0.12, both=False):
        """Tours sur lui-même, lame tendue : elle passe sur le mannequin à chaque tour (deux fois avec
        une lame de chaque côté). `finish` : coup qui prolonge le dernier tour dans le même sens.
        `up` : hauteur en l'air ; `drift` : il tourne aussi de tant de degrés autour du mannequin."""
        start = snap(max(start, self.busy + 0.1))
        self._flush(start)
        self.busy = self.air = 0.0
        f0, r0 = self.face, self.r
        r1 = self.s.get("whirl_reach", self.r) if r is None else r
        t0 = self.t + start
        b0 = -70.0
        x, y = station(f0, r1)
        blade = self.s.get("blade", -90)
        arms = self.s["whirl"]
        self.c.k(t0, merge(self.s["stance"](x=x, y=y, face=f0 + b0, z=-0.7 + up * 0.5, lean=-12, lift=up * 0.5), arms), "out")
        speed = 360.0 / per
        first = -blade  # angle du corps quand la lame pointe vers le mannequin
        hits = []
        step = 180 if both else 360
        k = 0
        while first + k * step <= first + (turns - 1) * 360 + (180 if both else 0) + 1:
            hits.append(first + k * step)
            k += 1
        last = hits[-1]
        end = last + (360 - last % 360 - 70 if finish else 60)
        marks = sorted(set([float(v) for v in range(int(b0) + 90, int(end), 90)] + [float(h) for h in hits] + [float(end)]))
        for i, b in enumerate(marks):
            u = (b - b0) / (end - b0)
            fc = f0 + drift * u
            x, y = station(fc, r1)
            z = -0.5 + up * math.sin(min(1.0, u * 1.15) * math.pi * 0.62)
            self.c.k(t0 + (b - b0) / speed, merge(self.s["stance"](x=x, y=y, face=fc + b, z=z, lean=-6,
                     lift=max(0.0, z + 0.5) * 0.8 + (0.3 if i % 2 else 0.0)), arms), "linear")
        for h in hits:
            self.c.ev("Hit", t0 + (h - b0) / speed)
        t_last = snap(t0 + (hits[-1] - b0) / speed)
        self.c.ev("Dash", t0)
        self.face = f0 + drift
        self.r = r1
        self.t = t_last
        if finish:
            t_end = t0 + (end - b0) / speed
            whole = end + 70  # tours complets
            T = snap(t_end + max(0.12, per * 0.22))
            x, y = station(self.face, r0)
            self.c.k(T, self.s["cut"](finish, "hit", x=x, y=y, face=self.face + whole, z=-0.95 if heavy else -0.6,
                                      lean=-24 if heavy else -16), "in")
            self.tail = (self.s["cut"](finish, "follow", x=x, y=y, face=self.face + whole, z=-0.85, lean=-18), "out")
            self.c.ev("Heavy" if heavy else "Hit", T)
            if up > 0.5:
                self.c.ev("Land", T)
            self.t = T
            self.face += whole
            self.r = r0
        else:
            self.face += 360 * round(end / 360)
            self.r = r0
        return self

    def through(self, dt, side=2.1, heavy=False, low=False, span=0.1, r=None):
        """Il passe en trombe à côté du mannequin, lame tendue, et s'arrête derrière lui : le coup tombe
        au passage. Le prochain coup commence par un demi-tour."""
        dt = snap(max(dt, self.busy + span + 0.04))
        self._flush(dt)
        self.busy = self.air = 0.0
        f, r0 = self.face, self.r
        r1 = self.s["reach"] if r is None else r
        T = self.t + dt
        fx, fy = fwd(f)
        rx, ry = fy, -fx  # sa droite : le mannequin passe à sa droite
        z = -1.3 if low else -0.9
        x, y = station(f, r0 + 0.4)
        st, lash = self.s["stance"], self.s["lash"]
        self.c.k(T - span, merge(st(x=x - rx * side * 0.35, y=y - ry * side * 0.35, face=f, z=z, lean=-32, yaw=-14,
                                    back=(0.7, -1.7), front=(-0.6, 0.6)), lash["wind"]), "out")
        self.c.ev("Dash", T - span)
        if low:
            self.c.ev("Slide", T - span).ev("SlideEnd", T + span)
        pose = st(x=-rx * side, y=DUMMY_Y - ry * side, face=f, z=z + 0.12, lean=20 if low else -40, lift=0.1 if low else 0.4,
                  back=(0.6, -1.9), front=(-0.5, 1.3), yaw=6)
        self.c.k(T, merge(pose, lash["hit"]), "linear")
        x, y = station(f, -r1 - 0.3)
        self.c.k(T + span, merge(st(x=x, y=y, face=f, z=-1.0, lean=-8, yaw=26, back=(0.85, -1.4), front=(-0.65, 1.3)), lash["follow"]), "out")
        self.c.ev("Heavy" if heavy else "Hit", T).ev("DashEnd", T + span)
        self.t, self.face, self.r = snap(T), f + 180, r1
        self.busy = span
        return self

    def flip(self, dt, side=1.9, heavy=False, high=2.6):
        """Salto avant par-dessus l'épaule du mannequin : la lame le coupe au sommet, il retombe derrière."""
        dt = snap(max(dt, self.busy + 0.21))
        self._flush(dt)
        self.busy = self.air = 0.0
        f, r0, r1 = self.face, self.r, self.s["reach"]
        T = self.t + dt
        fx, fy = fwd(f)
        rx, ry = fy, -fx
        st, lash = self.s["stance"], self.s["lash"]

        def at(u, off):
            d = -r0 + (r0 + r1) * u
            return {"x": fx * d - rx * side * off, "y": DUMMY_Y + fy * d - ry * side * off}

        self.c.k(T - 0.17, merge(st(face=f, z=-1.1, lean=-26, **at(0.0, 0.2)), lash["wind"]), "out")
        self.c.ev("Jump", T - 0.15)
        self.c.k(T - 0.07, merge(st(face=f, z=high * 0.65, lean=-110, lift=1.3, **at(0.28, 0.8)), lash["wind"]), "linear")
        self.c.k(T, merge(st(face=f, z=high, lean=-190, lift=1.5, **at(0.52, 1.0)), lash["flip"]), "linear")
        self.c.k(T + 0.09, merge(st(face=f, z=high * 0.55, lean=-290, lift=1.2, **at(0.8, 0.7)), lash["follow"]), "linear")
        self.c.k(T + 0.17, merge(st(face=f, z=-1.05, lean=-378, **at(1.0, 0.1)), lash["follow"]), "out")
        self.c.ev("Heavy" if heavy else "Hit", T).ev("Land", T + 0.17)
        self.t, self.face, self.r = snap(T), f + 180, r1
        self.busy = 0.17
        return self

    def end(self, tail=0.23):
        """Retour à la pose d'attente, de face : la phrase suivante la prend en fondu."""
        assert abs(self.face % 360) < 1e-6, f"{self.c.name} finit à {self.face}"
        tail = max(tail, self.busy + 0.14)
        self._flush(tail)
        x, y = station(0, self.s["reach"])
        self.c.k(self.t + tail, self.s["ready"](x=x, y=y, face=self.face), "inout")
        return self.c.done()


def entry(name, style, flourish, hit_kind, t_dash=0.5, dt=0.2):
    """Mise en garde : `flourish(c)` pose le moulinet d'arrivée (le mannequin part sur son rail), puis
    il lui tombe dessus d'un bond et le premier coup part."""
    fl = Flow(name, style, start_y=0)
    flourish(fl.c)
    fl.t = t_dash
    fl.r = DUMMY_Y - 0.4
    st = style["stance"]
    fl.c.k(t_dash, merge(st(y=0.1, z=-1.05, lean=-26, back=(0.8, -1.2), front=(-0.6, 0.8)), style["arms"]), "out")
    fl.c.ev("Dash", t_dash + 0.02)
    fl.cut(hit_kind, dt, r=style["reach"], heavy=True, wind={"lift": 0.7, "z": 0.5}, ev=("Land",))
    fl.c.ev("DashEnd", fl.t)
    return fl.end()


def make_style(stance, cut, reach, arms, whirl, lash, **extra):
    """Réglages d'un set pour Flow. `arms` : bras de la pose d'attente ; `lash` : bras quand il passe à
    côté du mannequin (wind, hit, follow) et dans le salto (flip)."""
    return dict(stance=stance, cut=cut, reach=reach, arms=arms, whirl=whirl, lash=lash,
                ready=lambda **st: merge(stance(**st), arms), **extra)


def guard_loop(name, style, seconds=1.2):
    """Garde en boucle, à portée du mannequin : elle ne se voit que si une phrase tarde à charger."""
    x, y = station(0, style["reach"])
    c = Clip(name, seconds, span=(-3, 9), loop=True)
    pose = style["ready"](x=x, y=y)
    c.k(0.0, pose)
    c.k(seconds / 2, merge(pose, {"root": {"pos": [x, y, pose["root"]["pos"][2] - 0.14]}}))
    c.k(seconds, pose)
    return c.done()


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
