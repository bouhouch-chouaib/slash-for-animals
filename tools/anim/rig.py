"""Chorégraphies d'entraînement : poses lisibles -> images clés du mannequin R15 de Ropilot.

Lancé DANS le Blender de Ropilot (ropilot_blender_run_python) après ropilot_blender_import_rig :
    exec(open(r"<repo>/tools/anim/rig.py", encoding="utf-8").read())
    exec(open(r"<repo>/tools/anim/common.py", encoding="utf-8").read())
    exec(open(r"<repo>/tools/anim/knife.py", encoding="utf-8").read())
    bake(CLIPS["KnifeRush"])             # pose chaque image de l'action
    sheet(CLIPS["KnifeRush"], out)       # planche de rendu pour vérifier à l'œil

Repère « personnage » (celui de toutes les valeurs des clips) : X = sa droite, Y = devant lui,
Z = en haut, en studs ; il regarde +Y (c'est le -Z de Roblox). Angles en degrés :
  x = tangage (bras et jambes : + monte vers l'avant ; buste et bassin : + penche en ARRIÈRE),
  y = roulis (bras droit : - s'écarte sur le côté ; bras gauche : + s'écarte),
  z = lacet (+ tourne vers sa gauche).
Chaque rotation est relative au parent (le bras suit le buste, qui suit le bassin).

Une clé : {"t": s, "ease": "in"|"out"|"inout"|"linear"|"const", "root": {"pos": [x,y,z], "rot": [..]},
           "spine": [..], "neck": [..], "armR": {"sh": [..], "el": deg, "wr": [..]}, "armL": {...},
           "legR": {"foot": [x,y,z], "yaw": deg} ou {"hip": [..], "knee": deg, "ankle": [..]}, "legL": ...}
- root.pos : déplacement du bassin depuis la pose de repos (y = vers l'avant : les ruées) ;
- root.rot : rotation du corps entier autour de son centre (salto : x de 0 à -360) ;
- foot : position de la cheville dans le repère personnage (sol : z = 0 ; au repos : [±0.5, 0, 0]),
  résolue par cinématique inverse, genou vers l'avant, pied à plat sauf "foot_pitch".
Une valeur absente d'une clé est interpolée entre les clés qui la donnent.
"""
import bpy, math, os
from mathutils import Matrix, Vector, Quaternion, Euler

ARM = bpy.data.objects["__RopilotDummy_Armature"]
FPS = 30
BONES = {b.name: b for b in ARM.data.bones}
REST = {n: b.matrix_local.to_3x3() for n, b in BONES.items()}
HEAD = {n: Vector(b.head_local) for n, b in BONES.items()}
ANKLE_Z = HEAD["RightFoot"].z  # hauteur de la cheville au repos (au-dessus du bas du pied)
# Le sol : bas des pieds au repos (on remet le rig au repos avant de mesurer : un clip déjà cuit
# laisse les pieds ailleurs)
if ARM.animation_data:
    ARM.animation_data.action = None
for _pb in ARM.pose.bones:
    _pb.rotation_mode = "QUATERNION"
    _pb.rotation_quaternion = (1, 0, 0, 0)
    _pb.location = (0, 0, 0)
bpy.context.view_layer.update()
GROUND = min(
    (o.matrix_world @ Vector(c)).z
    for o in bpy.data.objects
    if o.type == "MESH" and "Foot" in o.name
    for c in o.bound_box
)
CENTER = Vector((0, 0, (HEAD["LowerTorso"].z + HEAD["UpperTorso"].z) / 2 + 0.3))  # pivot des saltos


def rot(xyz):
    """Rotation « personnage » (x d'abord, puis y, puis z)."""
    x, y, z = (math.radians(v) for v in xyz)
    return (Matrix.Rotation(z, 3, "Z") @ Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X"))


def set_bone(name, delta_local, loc=None):
    """delta_local : rotation de l'os par rapport à son parent, dans le repère personnage."""
    m = REST[name]
    b = m.inverted() @ delta_local @ m
    pb = ARM.pose.bones[name]
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = b.to_quaternion()
    if loc is not None:
        pb.location = m.inverted() @ loc


def ease(kind, a):
    if kind == "const":
        return 0.0
    if kind == "in":
        return a * a * a
    if kind == "out":
        return 1 - (1 - a) ** 3
    if kind == "strike":  # part doucement mais ne s'arrête jamais : coups enchaînés
        return a**1.9
    if kind == "arm":  # armé qui ralentit sans se figer
        return 1 - (1 - a) ** 1.6
    if kind == "inout":
        return a * a * (3 - 2 * a)
    if kind == "back":  # dépasse un peu puis revient
        s = 1.7
        a -= 1
        return a * a * ((s + 1) * a + s) + 1
    return a


def flat(d, prefix=""):
    out = {}
    for k, v in d.items():
        if k in ("t", "ease", "events"):
            continue
        key = f"{prefix}{k}"
        if isinstance(v, dict):
            out.update(flat(v, key + "."))
        elif isinstance(v, (list, tuple)):
            for i, x in enumerate(v):
                out[f"{key}.{i}"] = float(x)
        else:
            out[key] = float(v)
    return out


def sample(clip, t):
    """Valeurs de toutes les pistes à l'instant t (chaque piste interpolée entre ses propres clés)."""
    keys = clip["keys"]
    tracks = {}
    for k in keys:
        for name, v in flat(k).items():
            tracks.setdefault(name, []).append((k["t"], v, k.get("ease", "inout")))
    vals = {}
    for name, pts in tracks.items():
        if t <= pts[0][0]:
            vals[name] = pts[0][1]
            continue
        if t >= pts[-1][0]:
            vals[name] = pts[-1][1]
            continue
        for (t0, v0, _), (t1, v1, e1) in zip(pts, pts[1:]):
            if t0 <= t <= t1:
                a = 0 if t1 == t0 else (t - t0) / (t1 - t0)
                vals[name] = v0 + (v1 - v0) * ease(e1, a)
                break
    return vals


def vec(vals, name, n=3, default=0.0):
    return [vals.get(f"{name}.{i}", default) for i in range(n)]


def solve_leg(side, vals, root_delta, root_loc):
    """Cinématique inverse d'une jambe : cheville sur sa cible, genou vers l'avant, pied à plat."""
    s = "Right" if side == "R" else "Left"
    up, lo, ft = f"{s}UpperLeg", f"{s}LowerLeg", f"{s}Foot"
    hip_rest = HEAD[up]
    lt = HEAD["LowerTorso"]
    hip = lt + root_loc + root_delta @ (hip_rest - lt)
    foot = vec(vals, f"leg{side}.foot")
    ground_ankle = Vector((foot[0], foot[1], ANKLE_Z + foot[2]))
    # rel = 1 : la cible suit le corps (jambes groupées en l'air) ; entre 0 et 1, mélange des deux
    rel = vals.get(f"leg{side}.rel", 0.0)
    body_ankle = lt + root_loc + root_delta @ (ground_ankle - lt)
    ankle = ground_ankle.lerp(body_ankle, rel)
    l1 = (HEAD[up] - HEAD[lo]).length
    l2 = (HEAD[lo] - HEAD[ft]).length
    d = ankle - hip
    dist = min(d.length, l1 + l2 - 1e-4)
    dn = d.normalized()
    # Angle à la hanche entre la direction hanche->cheville et la cuisse
    cos_a = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
    a = math.acos(max(-1, min(1, cos_a)))
    yaw = math.radians(vals.get(f"leg{side}.yaw", 0.0))
    fwd = Matrix.Rotation(yaw, 3, "Z") @ (root_delta @ Vector((0, 1, 0)))
    side_axis = dn.cross(fwd).normalized()  # axe de pliage (latéral)
    thigh = (Matrix.Rotation(a, 3, side_axis) @ dn).normalized()  # le genou part vers l'avant
    knee = hip + thigh * l1
    shin = (ankle - knee).normalized()
    # Orientation monde de la cuisse : bas = thigh, devant = perpendiculaire à l'axe de pliage
    def frame(down, axis):
        f = axis.cross(down).normalized()  # devant
        x = f.cross(-down).normalized()
        return Matrix((x, f, -down)).transposed()  # colonnes : X, Y(devant), Z(haut)
    w_thigh = frame(thigh, side_axis)
    w_shin = frame(shin, side_axis)
    d_thigh = w_thigh  # rotation par rapport au repos (repos : bas = -Z, devant = +Y)
    d_shin = w_shin
    set_bone(up, root_delta.inverted() @ d_thigh)
    set_bone(lo, d_thigh.inverted() @ d_shin)
    # Pied à plat (lacet du bassin + yaw), sauf inclinaison demandée
    pitch = vals.get(f"leg{side}.foot_pitch", 0.0)
    flat_w = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(root_yaw(root_delta), 3, "Z") @ rot([pitch, 0, 0])
    set_bone(ft, d_shin.inverted() @ flat_w)


def root_yaw(m):
    f = m @ Vector((0, 1, 0))
    return math.atan2(-f.x, f.y)


def pose_at(clip, t):
    vals = sample(clip, t)
    r = rot(vec(vals, "root.rot"))
    pos = Vector(vec(vals, "root.pos"))
    lt = HEAD["LowerTorso"]
    # Rotation autour du centre du corps (pas de la hanche) : les saltos tournent sur eux-mêmes
    loc = pos + CENTER + r @ (lt - CENTER) - lt
    set_bone("LowerTorso", r, loc)
    set_bone("UpperTorso", rot(vec(vals, "spine")))
    set_bone("Head", rot(vec(vals, "neck")))
    for side, s in (("R", "Right"), ("L", "Left")):
        set_bone(f"{s}UpperArm", rot(vec(vals, f"arm{side}.sh")))
        set_bone(f"{s}LowerArm", rot([vals.get(f"arm{side}.el", 0.0), 0, 0]))
        set_bone(f"{s}Hand", rot(vec(vals, f"arm{side}.wr")))
        if f"leg{side}.foot.0" in vals:
            solve_leg(side, vals, r, loc)
        else:
            set_bone(f"{s}UpperLeg", rot(vec(vals, f"leg{side}.hip")))
            set_bone(f"{s}LowerLeg", rot([-vals.get(f"leg{side}.knee", 0.0), 0, 0]))
            set_bone(f"{s}Foot", rot(vec(vals, f"leg{side}.ankle")))
    for side in ("R", "L"):
        if vals.get(f"arm{side}.ik", 0.0) > 0.0:
            solve_hand(side, vals)
    if vals.get("armL.two", 0.0) > 0.0:
        solve_grip(vals)


# ---------- Prise à deux mains : la main gauche se pose sur le manche, sous la droite ----------
# Point de prise du jeu (RightGripAttachment) : bas de la main, 0,29 sous le poignet. L'arme (axe +Y
# du modèle, Config/Provisional) en sort vers l'avant de la main (-Z local de l'os) en prise normale ;
# le pommeau est donc vers +Z local.
GRIP_LOCAL = Vector((0, 0.289, 0))
REACH = {"err": 0.0}  # écart de la main gauche à sa cible (bras trop court), lu par probe()


def fk(name):
    """Matrice (repère armature) d'un os d'après ses canaux posés, sans évaluer la scène."""
    b = BONES[name]
    pb = ARM.pose.bones[name]
    if b.parent is None:
        return b.matrix_local @ pb.matrix_basis
    return fk(b.parent.name) @ b.parent.matrix_local.inverted() @ b.matrix_local @ pb.matrix_basis


def wdelta(name):
    """Rotation de l'os depuis le repos, dans le repère personnage (celle qu'empile set_bone)."""
    return fk(name).to_3x3() @ REST[name].inverted()


def grip_point(side="R"):
    """Point de prise et direction de la lame (prise normale) de la main `side`."""
    m = fk("RightHand" if side == "R" else "LeftHand")
    return m @ GRIP_LOCAL, (m.to_3x3() @ Vector((0, 0, -1))).normalized()


def _seg_frame(d, n):
    n = (n - n.dot(d) * d).normalized()
    z = -d
    return Matrix((n, z.cross(n), z)).transposed()


def blade_rot(aim):
    """Orientation de l'arme : [lacet, tangage, roulis]. À zéro, lame vers l'avant, tranchant en bas ;
    le roulis tourne le tranchant autour de la lame, puis le tangage lève la pointe, puis le lacet
    la tourne vers la gauche (+)."""
    yaw, pitch, roll = (math.radians(v) for v in aim)
    return Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(roll, 3, "Y")


def solve_arm(side, wrist, w_hand, pole, weight, fkv):
    """Bras `side` par cinématique inverse : poignet sur `wrist`, coude vers `pole` (monde), main
    tournée de `w_hand` depuis le repos ; mélangé à `weight` avec les angles donnés (fkv)."""
    s = "Right" if side == "R" else "Left"
    up, lo, hd = f"{s}UpperArm", f"{s}LowerArm", f"{s}Hand"
    shoulder = fk(up).translation
    l1 = (HEAD[lo] - HEAD[up]).length
    l2 = (HEAD[hd] - HEAD[lo]).length
    d = wrist - shoulder
    err = max(0.0, d.length - (l1 + l2 - 1e-3))
    dist = max(1e-3, min(d.length, l1 + l2 - 1e-3))
    dn = d.normalized()
    p = pole - pole.dot(dn) * dn
    p = p.normalized() if p.length > 1e-4 else Vector((0, -1, 0))
    cos_a = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
    a = math.acos(max(-1.0, min(1.0, cos_a)))
    u = (math.cos(a) * dn + math.sin(a) * p).normalized()
    elbow = shoulder + u * l1
    fw = (shoulder + dn * dist - elbow).normalized()
    n = p.cross(dn).normalized()
    x = Vector((1, 0, 0))
    w_up = _seg_frame(u, n) @ _seg_frame((HEAD[lo] - HEAD[up]).normalized(), x).transposed()
    w_lo = _seg_frame(fw, n) @ _seg_frame((HEAD[hd] - HEAD[lo]).normalized(), x).transposed()
    w_torso = wdelta("UpperTorso")
    ik = {up: w_torso.inverted() @ w_up, lo: w_up.inverted() @ w_lo, hd: w_lo.inverted() @ w_hand}
    for name in (up, lo, hd):
        q = fkv[name].to_quaternion().slerp(ik[name].to_quaternion(), weight)
        set_bone(name, q.to_matrix())
    return err


def _fk_angles(vals, side):
    s = "Right" if side == "R" else "Left"
    return {
        f"{s}UpperArm": rot(vec(vals, f"arm{side}.sh")),
        f"{s}LowerArm": rot([vals.get(f"arm{side}.el", 0.0), 0, 0]),
        f"{s}Hand": rot(vec(vals, f"arm{side}.wr")),
    }


def body_frame(vals):
    """Repère des positions de main : bassin, tourné du seul lacet du corps (armR.full = 1 : de toute
    sa rotation, pour les saltos)."""
    r = rot(vec(vals, "root.rot"))
    yaw_only = Matrix.Rotation(root_yaw(r), 3, "Z")
    full = vals.get("armR.full", 0.0)
    m = yaw_only.to_quaternion().slerp(r.to_quaternion(), full).to_matrix()
    pelvis = fk("LowerTorso").translation
    return pelvis, m


def solve_hand(side, vals):
    """`arm{side}.ik` (0 à 1) : la main va en `arm{side}.at` (studs, depuis le bassin, repère du
    corps) et l'arme pointe selon `arm{side}.aim` (blade_rot). Le point de prise est sur `at`."""
    weight = max(0.0, min(1.0, vals.get(f"arm{side}.ik", 0.0)))
    pelvis, m = body_frame(vals)
    grip = pelvis + m @ Vector(vec(vals, f"arm{side}.at"))
    w_hand = m @ blade_rot(vec(vals, f"arm{side}.aim"))
    wrist = grip - w_hand @ REST["RightHand" if side == "R" else "LeftHand"] @ GRIP_LOCAL
    sx = 1 if side == "R" else -1
    default_pole = (0.6 * sx, -0.5, -1.0)
    pole_body = Vector(vec(vals, f"arm{side}.pole")) if f"arm{side}.pole.0" in vals else Vector(default_pole)
    return solve_arm(side, wrist, w_hand, (m @ pole_body).normalized(), weight, _fk_angles(vals, side))


def solve_grip(vals):
    """Bras gauche par cinématique inverse : sa main se ferme sur le manche, `armL.gap` studs sous la
    droite (vers le pommeau), même orientation que la droite. `armL.two` (0 à 1) mélange avec les
    angles donnés (passage d'une main à deux). `armL.pole` : où pointe le coude (repère du corps)."""
    w = max(0.0, min(1.0, vals.get("armL.two", 0.0)))
    gap = vals.get("armL.gap", 0.85)
    grip_r, blade = grip_point("R")
    target = grip_r - blade * gap
    w_hand = wdelta("RightHand")
    wrist = target - w_hand @ REST["LeftHand"] @ GRIP_LOCAL
    _, m = body_frame(vals)
    pole_body = Vector(vec(vals, "armL.pole")) if "armL.pole.0" in vals else Vector((-0.7, -0.3, -1.0))
    REACH["err"] = solve_arm("L", wrist, w_hand, (m @ pole_body).normalized(), w, _fk_angles(vals, "L"))


def preview_weapon(blocks, side="R", reverse=False, name="PreviewWeapon"):
    """Arme en blocs dans la main (mêmes blocs que Config/Provisional.TrainingWeapons : Size et
    Offset dans le repère du modèle, Y = lame, Z = dos de la lame, origine = point de prise).
    Repère de l'os de la main : X = gauche du perso, Y = vers les doigts, Z = arrière ; le modèle
    Roblox : X -> -X os, Y -> -Z os (prise normale), Z -> -Y os."""
    for o in [o for o in bpy.data.objects if o.name.startswith(name)]:
        bpy.data.objects.remove(o)
    bone = "RightHand" if side == "R" else "LeftHand"
    length = BONES[bone].length
    mat = bpy.data.materials.get("BladeMat") or bpy.data.materials.new("BladeMat")
    mat.diffuse_color = (0.85, 0.88, 0.95, 1)
    s = -1 if reverse else 1
    objs = []
    for i, b in enumerate(blocks):
        sx, sy, sz = b["Size"]
        ox, oy, oz = b["Offset"]
        mesh = bpy.data.meshes.new(f"{name}{i}")
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bm.to_mesh(mesh)
        obj = bpy.data.objects.new(f"{name}_{side}{i}", mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = ARM
        obj.parent_type = "BONE"
        obj.parent_bone = bone
        ang = math.radians(b.get("Angle", 0))  # inclinaison dans le plan de la lame (autour de X)
        # bone parent : origine à la queue de l'os ; point de prise à GRIP_LOCAL depuis la tête
        obj.location = (-ox, GRIP_LOCAL.y - length - oz * s, -oy * s)
        obj.rotation_euler = (s * ang, 0, 0)
        obj.scale = (sx, sz, sy)
        obj.data.materials.append(mat)
        objs.append(obj)
    return objs


def dummy_gap(p):
    """Distance d'un point au corps du mannequin (0 : dedans). Repère personnage, sol à z = 0."""
    cx, cy = 0.0, float(globals().get("DUMMY_Y", 7.0))
    lo = Vector((cx - 1.0, cy - 0.7, 0.85))
    hi = Vector((cx + 1.0, cy + 0.7, 5.0))
    q = Vector((p.x, p.y, p.z - GROUND))
    d = Vector((max(lo.x - q.x, 0, q.x - hi.x), max(lo.y - q.y, 0, q.y - hi.y), max(lo.z - q.z, 0, q.z - hi.z)))
    return d.length


def weapon_point(side, y, z=0.0):
    """Point (0, y, z) du modèle de l'arme tenue en prise normale, en coordonnées monde."""
    m = fk("RightHand" if side == "R" else "LeftHand")
    return m @ (GRIP_LOCAL + Vector((0, -z, -y)))


def probe(clip, spot=(0.5, 1.6, 0.0), sides="R"):
    """À chaque Hit : distance au mannequin du tranchant (segment `spot` = (y début, y fin, z) du
    modèle de l'arme) ; puis le pied le plus bas et l'écart de la main gauche sur le manche."""
    out = []
    worst_reach = 0.0
    worst_t = 0.0
    n = round(clip["duration"] * FPS)
    for f in range(n + 1):
        REACH["err"] = 0.0
        pose_at(clip, f / FPS)
        if REACH["err"] > worst_reach:
            worst_reach, worst_t = REACH["err"], f / FPS
    for name, t in clip["events"]:
        if name not in ("Hit", "Heavy"):
            continue
        pose_at(clip, t)
        best = 99.0
        for side in sides:
            for i in range(9):
                p = weapon_point(side, spot[0] + (spot[1] - spot[0]) * i / 8, spot[2])
                best = min(best, dummy_gap(p))
        tip = weapon_point(sides[0], spot[1], spot[2])
        out.append(f"{name} {t:.2f}: gap {best:.2f}  pointe ({tip.x:.1f}, {tip.y:.1f}, {tip.z - GROUND:.1f})")
    # Repères où la pointe doit toucher le sol : sa hauteur (0 = au sol)
    for name, t in clip["events"]:
        if name in ("Ground", "Shock", "Drag", "DragEnd"):
            pose_at(clip, t)
            tip = weapon_point(sides[0], spot[1], spot[2])
            out.append(f"{name} {t:.2f}: pointe à {tip.z - GROUND:+.2f} du sol (y {tip.y:.1f})")
    low = 99.0
    for f in range(0, n + 1, 2):
        pose_at(clip, f / FPS)
        for s in ("Right", "Left"):
            low = min(low, fk(f"{s}Foot").translation.z - ANKLE_Z)
    out.append(f"pied le plus bas {low:+.2f} ; main gauche hors d'atteinte {worst_reach:.2f} (à {worst_t:.2f}s)")
    return chr(10).join(out)


def gaps(clip, t0, t1, spot, sides="R"):
    """Écart du tranchant au mannequin à chaque image de t0 à t1 : [(t, écart)] (0 : il touche)."""
    res = []
    for f in range(round(t0 * FPS), round(t1 * FPS) + 1):
        pose_at(clip, f / FPS)
        best = 99.0
        for side in sides:
            for i in range(9):
                best = min(best, dummy_gap(weapon_point(side, spot[0] + (spot[1] - spot[0]) * i / 8, spot[2])))
        res.append((round(f / FPS, 3), round(best, 2)))
    return res


# ---------- Cuisson : une image clé par image (ce que lit ropilot_blender_import_animation) ----------
def bake(clip):
    """Pose chaque image du clip et la garde en image clé ; règle l'étendue de la scène."""
    sc = bpy.context.scene
    sc.render.fps = FPS
    n = round(clip["duration"] * FPS)
    sc.frame_start, sc.frame_end = 0, n
    if ARM.animation_data and ARM.animation_data.action:
        ARM.animation_data.action = None
    for pb in ARM.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    for f in range(n + 1):
        pose_at(clip, f / FPS)
        for pb in ARM.pose.bones:
            if pb.name == "HumanoidRootPart":
                continue
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if pb.name == "LowerTorso":
                pb.keyframe_insert("location", frame=f)
    act = ARM.animation_data.action
    for fc in getattr(act, "fcurves", []):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    return n


# ---------- Planche de rendu ----------
VIEWS = {
    "side": Vector((1, 0, 0.05)),  # de profil, côté droit du personnage
    "tq": Vector((0.75, -0.55, 0.45)),  # trois quarts arrière, en surplomb
    "front": Vector((1.0, 0.55, 0.3)),  # trois quarts avant : on voit son visage et sa lame
    "left": Vector((-1, 0.15, 0.15)),  # de profil, côté gauche
}


def sheet(clip, out_dir, views=("side", "tq"), every=2, size=260, cols=8, frames=None, span=None, name="sheet"):
    """Rend une image toutes les `every` images (ou `frames` = (début, fin) en secondes), en planche.
    `span` = étendue en Y à cadrer (par défaut celle du clip) : resserrer pour voir les détails."""
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = size
    sc.render.resolution_y = size
    sc.render.film_transparent = False
    n = sc.frame_end
    cam = bpy.data.objects.get("AnimCam")
    if not cam:
        cam = bpy.data.objects.new("AnimCam", bpy.data.cameras.new("AnimCam"))
        sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    span = span or clip.get("span", [-2, 16])  # étendue en Y à cadrer (le mannequin est à 7 studs)
    mid_y = (span[0] + span[1]) / 2
    cam.data.ortho_scale = (span[1] - span[0]) + 3
    # Le mannequin : socle de 3,6 (haut 0,85) et corps de ~2 x 1,4 x 4,2 (Config/Dummies)
    dummy_y = clip.get("dummy", 7)
    for name_, scale, z in (
        ("DummyMarker", (2.0, 1.4, 4.15), 0.85 + 4.15 / 2),
        ("PlinthMarker", (3.6, 3.6, 0.85), 0.85 / 2),
    ):
        marker = bpy.data.objects.get(name_)
        if not marker:
            bpy.ops.mesh.primitive_cube_add(size=1)
            marker = bpy.context.active_object
            marker.name = name_
        marker.scale = scale
        marker.location = (0, dummy_y, GROUND + z)
    floor = bpy.data.objects.get("FloorMarker")
    if not floor:
        bpy.ops.mesh.primitive_cube_add(size=1)
        floor = bpy.context.active_object
        floor.name = "FloorMarker"
    floor.scale = (3, span[1] - span[0] + 4, 0.05)
    floor.location = (0, mid_y, GROUND - 0.03)
    tiles = []
    for view in views:
        target = Vector((0, mid_y, GROUND + 2.6))
        cam.location = target + VIEWS[view].normalized() * 60
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        f0, f1 = (0, n) if frames is None else (round(frames[0] * FPS), round(frames[1] * FPS))
        imgs = []
        for f in range(f0, f1 + 1, every):
            sc.frame_set(f)
            path = os.path.join(out_dir, f"{view}_{f:03d}.png")
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
            im = Image.open(path).convert("RGB")
            ImageDraw.Draw(im).text((4, 4), f"{f / FPS:.2f}s", fill=(255, 0, 0))
            imgs.append(im)
        tiles.append(imgs)
    rows = []
    for imgs in tiles:
        for i in range(0, len(imgs), cols):
            rows.append(imgs[i:i + cols])
    W = cols * size
    H = len(rows) * size
    board = Image.new("RGB", (W, H), "white")
    for r, row in enumerate(rows):
        for c, im in enumerate(row):
            board.paste(im, (c * size, r * size))
    path = os.path.join(out_dir, f"{name}.jpg")
    board.save(path, quality=80)
    return path
