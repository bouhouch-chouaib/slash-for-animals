"""Port de la lame hors des séquences (hub, plots, couloir) : repos et course, par catégorie d'arme.

_intent (katana) : katana d'une main (pointe à 3,5 à 5 studs de la main), porté DEVANT lui, prêt
(Chouaib, 11 déc. : « il doit la porter en avant, pas rangée »). Au repos, le bras droit pend, détendu, la
main basse sur le côté de la cuisse, la lame pointée vers l'avant, relevée de 30°, tranchant en bas ;
le manche passe à l'extérieur de la jambe ;
le corps détendu, de trois quarts. En courant, il la garde devant lui, pointe en avant qui mène la
course, relevée de 20° ; buste penché, le bras gauche pompe. Les clips sont faits pour la lame la plus
longue (5) ; le jeu redresse un peu la pointe des plus courtes (Config/Choreo.Carry, Short), tenues
plus droites, comme un poignard.

_intent (épée géante) : une épée à deux mains plus longue que lui (6,7 à 8,1 studs). Au repos, elle
repose à plat sur l'épaule droite, la lame vers l'arrière et un peu relevée, la main droite à la
garde devant l'épaule ; la main gauche pend, libre. Le poids le fait pencher un peu à droite et
respirer lourdement. En courant, l'épée reste sur l'épaule et rebondit avec lui ; foulées
appuyées, bassin bas, buste penché ; le bras gauche pompe.

Charger common.py avant (voir son en-tête), comme un set d'entraînement :
    exec(open(r"<repo>/tools/anim/common.py", encoding="utf-8").read())
    exec(open(r"<repo>/tools/anim/carry.py", encoding="utf-8").read())

Les clips de course sont sur place (le bassin n'avance pas : les pieds glissent sous lui) et
réglés pour RUN_SPEED studs/s ; le jeu les accélère ou les ralentit selon la vitesse réelle
(Config/Carry). Le saut et la chute restent ceux de Roblox ; la prise de l'arme est tenue
pendant ce temps par le clip « Hold » (seulement le bras qui porte, réglé dans Studio).
"""
import math

RUN_SPEED = 24.0  # Config/World.WalkSpeed


def run_cycle(c, period, carry, duty=0.38, stride_x=0.45, lift=0.75, bob=0.13, z0=-0.3, lean=-14.0,
              twist=6.0, arm_l=True, carry_bob=0.0):
    """Une boucle de course sur place, une clé par image (30 i/s). Pied droit posé au début.
    duty : part du cycle où un pied touche le sol ; pendant ce temps il recule de 2A sous le bassin,
    A = vitesse * duty * period / 2. carry : pose de l'arme (dict de clé), carry_bob : la lame
    rebondit en retard sur le corps (degrés de tangage)."""
    n = round(period * FPS_ANIM)
    reach = RUN_SPEED * duty * period / 2

    def foot(p):
        p %= 1.0
        if p < duty:  # au sol, il recule
            return [0.0, reach - 2 * reach * p / duty, 0.0]
        s = (p - duty) / (1 - duty)  # en l'air : talon vers l'arrière, puis le genou ramène le pied devant
        y = -reach + 2 * reach * (0.5 - 0.5 * math.cos(math.pi * s))
        z = lift * math.sin(math.pi * s) ** 0.8 * (1.0 + 0.3 * math.sin(math.pi * s * 0.7))
        return [0.0, y - 0.35 * math.sin(math.pi * s), z]

    for i in range(n + 1):
        t = i / n
        fr, fl = foot(t), foot(t + 0.5)
        fr[0], fl[0] = stride_x, -stride_x
        # Le bassin descend quand un pied se pose (deux fois par cycle)
        z = z0 - bob * math.cos(2 * math.pi * 2 * (t - duty / 2))
        swing = math.cos(2 * math.pi * t)  # 1 : pied droit devant
        body = {
            "root": {"pos": [0, 0, z], "rot": [lean, 2.5 * swing, twist * swing]},
            "spine": [-3, 0, -1.4 * twist * swing],
            "neck": [6, 0, 0.4 * twist * swing],
        }
        pose = merge(STAND, body, feet(fr, fl))
        k = merge(pose, carry)
        if carry_bob:
            aim = list(k["armR"]["aim"])
            aim[1] += carry_bob * math.cos(2 * math.pi * 2 * (t - duty / 2) - 0.9)
            k["armR"]["aim"] = aim
        if arm_l:
            k = merge(k, {"armL": {"two": 0, "ik": 0, "sh": [20 + 48 * swing, 12, -8], "el": 75 - 15 * swing, "wr": [0, 0, 0]}})
        c.k(i / FPS_ANIM, k, "linear")


def idle_loop(c, period, stance, carry, breath=0.05, sway=1.5):
    """Repos : il respire (bassin et buste), l'arme suit la poitrine."""
    n = 8
    for i in range(n + 1):
        t = i / n
        b = math.sin(2 * math.pi * t)
        body = {
            "root": {"pos": [0, 0, stance["root"]["pos"][2] - breath * b], "rot": stance["root"]["rot"]},
            "spine": [stance["spine"][0] - 2.5 * b, stance["spine"][1], stance["spine"][2] + sway * math.sin(2 * math.pi * t + 1)],
        }
        c.k(t * period, merge(stance, body, carry), "inout")


# ---------------- Épée géante ----------------
GS_GAP = WEAPONS["Greatsword"]["Gap"]
# Sur l'épaule droite d'une main : la garde devant la poitrine, la lame à plat qui repose sur le haut de
# l'épaule (sa ligne passe 0,1 stud au-dessus) et monte vers l'arrière à 40° (mesuré par probe dans Blender)
GS_SHOULDER = merge(hand([0.9, 1.0, 1.42], [11, 140, 90]))
GS_LEFT_FREE = {"armL": {"two": 0, "ik": 0, "sh": [6, 10, 4], "el": 18, "wr": [0, 0, 0]}}
GS_STAND = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.12], "rot": [-2, 3, 4]}, "spine": [-4, 2, 6], "neck": [4, 0, -6]},
    GS_LEFT_FREE,
    feet([0.7, -0.15, 0], [-0.6, 0.2, 0]),
)

c = Clip("CarryGreatswordIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.4, GS_STAND, GS_SHOULDER)
c.done(2.4)

c = Clip("CarryGreatswordRun", span=(-4, 4), loop=True)
run_cycle(c, 0.4, GS_SHOULDER, duty=0.4, lift=0.7, bob=0.16, z0=-0.35, lean=-15.0, twist=5.0, carry_bob=4.0)
c.done(0.4)


# ---------------- Katana ----------------
# Bras détendu : il pend le long du corps (22° de la verticale), coude plié de 35° vers l'arrière, la
# main basse sur le côté de la cuisse, poignet neutre ; la lame part devant lui, relevée de 30°. La
# main étant sur le côté, le manche (jusqu'à 1,8 stud derrière elle) passe à l'extérieur de la jambe.
# Refusées par Chouaib (11 déc.) : main devant la hanche (pommeau dans la cuisse), puis bras levé et
# coude écarté (« pas naturel »)
KT_FRONT = merge(hand([1.3, 0.6, 0.0], [0, 30, 0]))
KT_STAND = merge(
    STAND,
    {"root": {"pos": [0, 0, -0.1], "rot": [-3, 0, -6]}, "spine": [-3, 0, 4], "neck": [3, 0, 2]},
    {"armL": {"two": 0, "ik": 0, "sh": [4, 8, 2], "el": 12, "wr": [0, 0, 0]}},
    feet([0.65, -0.25, 0], [-0.55, 0.3, 0]),
)
# En courant : toujours devant, la pointe qui mène, relevée de 20° (0,3 stud des jambes au plus près)
KT_LEAD = merge(hand([1.35, 0.7, 0.05], [0, 20, 0]))

c = Clip("CarryKatanaIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.6, KT_STAND, KT_FRONT, breath=0.04, sway=1.0)
c.done(2.6)

c = Clip("CarryKatanaRun", span=(-4, 4), loop=True)
run_cycle(c, 10 / FPS_ANIM, KT_LEAD, duty=0.36, lift=0.8, bob=0.1, z0=-0.4, lean=-20.0, twist=4.0, carry_bob=3.0)
c.done(10 / FPS_ANIM)  # une boucle = un nombre entier d'images


# ---------------- Hache ----------------
# Deux variantes selon la taille (de la main au haut de la tête : Hachette 2,0, Nord 2,5, Colosse 3,1,
# Éclipse 3,9 ; le jeu choisit, Config/Choreo.Carry.Sets.Axe.Big).
# Petites : comme le katana, bras détendu, main basse sur le côté de la cuisse, la tête haute devant lui
# (manche relevé de 30°), le tranchant vers le bas et l'avant. Essayée et écartée : la hache pendue au
# bout du bras, tête en bas, car le bout du manche (0,75 à 1 stud derrière la main) rentre dans le bras.
AX_FRONT = merge(hand([1.3, 0.6, 0.0], [0, 30, 0]))
AX_LEAD = merge(hand([1.3, 0.9, 0.1], [0, 35, 0]))  # en courant : avant-bras levé, tête qui mène

c = Clip("CarryAxeIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.6, KT_STAND, AX_FRONT, breath=0.04, sway=1.0)
c.done(2.6)

c = Clip("CarryAxeRun", span=(-4, 4), loop=True)
run_cycle(c, 10 / FPS_ANIM, AX_LEAD, duty=0.36, lift=0.8, bob=0.11, z0=-0.4, lean=-18.0, twist=5.0, carry_bob=4.0)
c.done(10 / FPS_ANIM)

# Grandes : le port du bûcheron, le manche sur l'épaule droite, la tête derrière, à plat contre le dos
# (le plan de la tête est vertical), la main devant l'épaule qui tient le bas du manche ; le manche
# monte de 25° vers l'arrière. Le bras gauche pend, libre, comme pour l'épée géante.
BAX_SHOULDER = merge(hand([1.2, 1.0, 1.2], [15, 155, 0]))

c = Clip("CarryBigAxeIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.4, GS_STAND, BAX_SHOULDER)
c.done(2.4)

c = Clip("CarryBigAxeRun", span=(-4, 4), loop=True)
run_cycle(c, 0.4, BAX_SHOULDER, duty=0.4, lift=0.7, bob=0.16, z0=-0.35, lean=-15.0, twist=5.0, carry_bob=4.0)
c.done(0.4)


# ---------------- Couteau ----------------
# Prise inversée (Config/Choreo.Carry.Sets.Knife.Reverse) : la lame sort du poing côté petit doigt.
# Le bras pend, détendu (19° de la verticale, coude plié de 14°), le poing sur le côté de la cuisse ;
# la lame part vers l'arrière, un peu vers le bas, le long de la jambe. `aim` donne le sens de la prise
# normale : en prise inversée, la lame pointe à l'opposé. Essayée et écartée : la lame couchée le
# long de l'avant-bras levé, qui rentrait dans le haut du bras.
KN_SIDE = merge(hand([1.4, 0.3, -0.1], [0, 15, 0]))
KN_RUN = merge(hand([1.4, 0.35, -0.05], [0, 10, 0]))  # en courant : coude un peu plus plié

c = Clip("CarryKnifeIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.6, KT_STAND, KN_SIDE, breath=0.04, sway=1.0)
c.done(2.6)

c = Clip("CarryKnifeRun", span=(-4, 4), loop=True)
run_cycle(c, 10 / FPS_ANIM, KN_RUN, duty=0.36, lift=0.8, bob=0.1, z0=-0.4, lean=-18.0, twist=6.0, carry_bob=4.0)
c.done(10 / FPS_ANIM)


# ---------------- Machette ----------------
# Choix de Chouaib (12 déc.) entre la main basse et l'épaule : sur l'épaule pour toutes. La main tient
# le manche devant l'épaule droite, la lame repose à plat sur l'épaule et monte vers l'arrière à 40°,
# comme on la porte en marchant dans la jungle ; le bras gauche pend, libre.
MC_SHOULDER = merge(hand([1.2, 1.3, 1.7], [8, 140, -90]))  # 40° vers l'arrière, posée sur l'épaule

c = Clip("CarryMacheteIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.4, GS_STAND, MC_SHOULDER, breath=0.045, sway=1.2)
c.done(2.4)

c = Clip("CarryMacheteRun", span=(-4, 4), loop=True)
run_cycle(c, 10 / FPS_ANIM, MC_SHOULDER, duty=0.37, lift=0.75, bob=0.12, z0=-0.38, lean=-16.0, twist=5.0, carry_bob=3.0)
c.done(10 / FPS_ANIM)


# ---------------- Faux ----------------
# La faucheuse : la faux debout à côté de lui comme un bâton, tenue d'une main à hauteur de poitrine,
# le talon près du sol, la lame au-dessus de sa tête, tournée vers l'avant (même silhouette que la
# garde de l'entraînement, tools/anim/scythe.py) ; le bras gauche pend. Le manche penche de 15° vers
# l'avant et un peu vers l'extérieur.
SC_STAFF = merge(hand([1.5, 0.7, 1.0], [15, 75, 0]))
# En courant : la main remonte à la poitrine et le manche penche davantage (35° vers l'avant), la lame
# mène au-dessus de lui ; le talon reste à 0,1 stud du sol au plus bas de la foulée
SC_LEAD = merge(hand([1.5, 0.7, 1.1], [15, 55, 0]))

c = Clip("CarryScytheIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.6, KT_STAND, SC_STAFF, breath=0.04, sway=1.0)
c.done(2.6)

c = Clip("CarryScytheRun", span=(-4, 4), loop=True)
run_cycle(c, 0.4, SC_LEAD, duty=0.4, lift=0.7, bob=0.12, z0=-0.35, lean=-14.0, twist=4.0, carry_bob=3.0)
c.done(0.4)


# ---------------- Doubles lames ----------------
def both_hands(at, aim):
    """Les deux mains placées, la gauche en miroir de la droite (comme tools/anim/dual.py)."""
    at_l, aim_l = [-at[0], at[1], at[2]], [-aim[0], aim[1], -aim[2]]
    return merge(hand(at, aim), hand_l(at_l, aim_l), {"armL": {"two": 0}})


# Au repos : le katana validé, des deux côtés ; les deux bras pendent, détendus, les mains basses sur
# le côté des cuisses, chaque lame part devant lui, relevée de 25° et tournée de 30° vers l'extérieur
# (la plume des Crocs du Vent, au dos de la lame, s'écarte ainsi du bras).
DU_SIDES = both_hands([1.4, 1.0, 0.2], [5, 25, -30])
# En course : la course du ninja, les deux bras tendus en arrière, les lames qui suivent derrière lui,
# relevées de 25°, tranchant en haut, tournées de 30° vers l'extérieur
DU_NINJA = both_hands([1.3, -1.0, 0.4], [-25, 155, 210])

c = Clip("CarryDualIdle", span=(-4, 4), loop=True)
idle_loop(c, 2.6, KT_STAND, DU_SIDES, breath=0.04, sway=1.0)
c.done(2.6)

c = Clip("CarryDualRun", span=(-4, 4), loop=True)
run_cycle(c, 10 / FPS_ANIM, DU_NINJA, duty=0.36, lift=0.85, bob=0.1, z0=-0.45, lean=-26.0, twist=3.0, arm_l=False)
c.done(10 / FPS_ANIM)
