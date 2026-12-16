# Bases de mouvements des animaux (doc 11), à exécuter après atelier.py, dans le même espace de noms :
#   exec(open(REPO + "/tools/animals/mouvements.py", encoding="utf-8").read(), globals())
#   begin("Tengu")
#   def step(t): K = biped(t, amp=27); K["Fan"] = (...); return plant(K)     # un cycle, t de 0 à 1
#   def idle(t): ...; return K                                               # 10 s ; idle(10) = idle(0)
#   W = walk(step); I = life(idle, dense=[(2.7, 5.2, .05)], loose=("Gust1",))
#   verify(W, I); board([(W, 0), (W, .25), (I, 4.2)])                        # puis rendre « Close »
#   install(...)                                                             # écrit Config, Strings, doc 10 et tests
# Les bases donnent un départ juste (pieds au sol, inertie) ; les gestes propres à l'animal s'écrivent par-dessus.
# Repère : tangage + = le nez monte, une patte part en avant ; lacet + = vers sa gauche ; roulis + = penche à gauche.
# Une pièce gauche s'ouvre ou se lève avec un roulis NÉGATIF, une pièce droite avec un roulis POSITIF.
# « Root » déplace aussi le corps et les pattes : ne pas ajouter son décalage aux pattes.

import re

import numpy as np

sin, cos, pi = math.sin, math.cos, math.pi
SIDE = {"L": 1, "R": -1}


def begin(name):
    global ID, H, PIV, LEGS, VERTS, _turns
    if name not in BOXES:
        make(name, egg=False)
    ID, H, PIV, _turns = name, BOXES[name][1][2], ns["PIVOTS"][name], {}
    LEGS = tuple(p for p in PIV if p.startswith("Leg"))
    points = {}
    for o in meshes(name):
        m, v = np.array(o.matrix_world), np.empty(len(o.data.vertices) * 3)
        o.data.vertices.foreach_get("co", v)
        points.setdefault(piece_of(o), []).append(v.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3])
    VERTS = {p: np.vstack(v) for p, v in points.items()}


# ------------------------------------------------------------------ outils
def smooth(u):
    u = max(0, min(1, u))
    return u * u * (3 - 2 * u)


def C(t, *keys):
    # Courbe douce : C(t, (0, 0), (1, 5), (2, 0))
    if t <= keys[0][0]:
        return keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if a[0] <= t <= b[0]:
            return a[1] + (b[1] - a[1]) * smooth((t - a[0]) / (b[0] - a[0]))
    return keys[-1][1]


def add(K, piece, *v):
    # Ajoute un geste par-dessus la base
    K[piece] = tuple(a + b for a, b in zip(six(K.get(piece, ())), six(v)))


def low(K, pieces=None):
    # Point le plus bas de chaque pièce, en unités du modèle (0 = le sol)
    mat, out = solver(ID, K), {}
    for p in pieces or VERTS:
        m = np.array(mat(p))
        out[p] = float((VERTS[p] @ m[2, :3] + m[2, 3]).min())
    return out


def ground(K):
    # Remonte les pattes qui traversent le sol
    for p in LEGS:
        z = low(K, (p,))[p]
        if z < 0:
            add(K, p, 0, 0, 0, 0, -z / H)
    return K


def plant(K):
    # Pose l'animal : la patte la plus basse touche le sol (marche à deux pattes, fentes)
    add(K, "Root", 0, 0, 0, 0, -min(low(K, LEGS).values()) / H)
    return ground(K)


def world(K, piece, x, y, z, spin=0):
    # Place une pièce cachée dans le corps à un endroit du monde (roches, tourbillons, projectiles), quelle que soit la
    # pose du corps. Décalage en unités du modèle depuis sa place au repos (-y = devant) ; spin = degrés sur elle-même
    body = solver(ID, K)("Body")
    at = Vector(PIV[piece])
    target = Matrix.Translation((x, y, z)) @ Matrix.Translation(at) @ Matrix.Rotation(math.radians(spin), 4, "Z") @ Matrix.Translation(-at)
    local = body.inverted() @ target
    off, g, deg = M3 @ (local @ at - at) / H, M3 @ local.to_3x3() @ M3.transposed(), math.degrees
    yaw = deg(math.atan2(g[0][2], g[2][2]))
    yaw += 360 * round((_turns.get(piece, 0) - yaw) / 360)  # pas de demi-tour brusque d'une clé à l'autre
    _turns[piece] = yaw
    K[piece] = (deg(math.asin(max(-1, min(1, -g[1][2])))), yaw, deg(math.atan2(g[1][0], g[1][1]))) + tuple(off)


def hide(K, piece):
    K[piece] = six(())
    _turns[piece] = 0


def carry(K, legs=None, hang=None):
    # Les pattes suivent le corps comme soudées (vol, cabrade). hang = { patte: (tangage, lacet, roulis) } pour les
    # laisser pendre
    body = six(K.get("Body", ()))
    r = Matrix.Rotation(math.radians(body[1]), 3, "Y") @ Matrix.Rotation(math.radians(body[0]), 3, "X") @ Matrix.Rotation(math.radians(body[2]), 3, "Z")
    for p in legs or LEGS:
        d = M3 @ (Vector(PIV[p]) - Vector(PIV["Body"]))
        K[p] = tuple((hang or {}).get(p, body[:3])) + tuple((r @ d - d) / H + Vector(body[3:]))


# ------------------------------------------------------------------ bases de marche (t de 0 à 1)
def foot(t, amp, duty, lift):
    # Appui régulier (le pied ne glisse pas), puis retour levé
    t %= 1
    if t < duty:
        return amp * (1 - 2 * t / duty), 0
    u = (t - duty) / (1 - duty)
    return amp * (-1 + 2 * smooth(u)), lift * sin(pi * u)


def legs(t, phases, amp, duty, lift):
    K = {}
    for p, phase in phases.items():
        a, up = foot(t + phase, amp, duty, lift)
        K[p] = (a, 0, 0, 0, up, 0)
    return K


def upper(K, t, bob=1.0, sway=1.0):
    # Haut du corps qui suit les pas avec un temps de retard, pour les pièces que l'animal a
    w = 2 * pi * t
    base = {"Head": (-1 - 1.4 * bob * sin(2 * w), 4 * sway * cos(w), -1.6 * sway * sin(w + 0.3)), "Jaw": (-2 - 1.5 * bob * sin(2 * w - 0.8),),
            "Tail": (4 * bob * sin(2 * w - 0.9), 6 * sway * sin(w - 0.6)), "TailTip": (3 * bob * sin(2 * w - 1.6), 8 * sway * sin(w - 1.3))}
    for s, c in SIDE.items():
        base["Arm" + s] = (-c * 18 * sway * cos(w - 0.2), 0, -c * 4)
        base["Forearm" + s] = (8 - c * 8 * sway * cos(w - 0.7),)
        base["Wing" + s] = (0, c * (5 + 3 * sin(2 * w - 0.6)), -c * (1 + 4 * bob * sin(2 * w - 0.4)))
        base["WingTip" + s] = (0, c * (4 + 4 * sin(2 * w - 1.4)), -c * 5 * bob * sin(2 * w - 1.3))
        base["Ear" + s] = (4 * bob * sin(2 * w - 1.0), 0, -c * 3 * bob * sin(2 * w - 1.2))
    for p, v in base.items():
        if p in PIV and p not in K:
            K[p] = v
    return K


def biped(t, amp=27, duty=0.56, lift=0.045, bob=1.0, sway=1.0):
    # Deux pattes (LegFL, LegFR) : le corps roule d'une jambe sur l'autre. Finir par plant(K)
    w = 2 * pi * t
    K = legs(t, {"LegFL": 0, "LegFR": 0.5}, amp, duty, lift)
    K["Root"] = (0, 0, 0, -0.012 * sway * sin(w + 0.5))
    K["Body"] = (1.5 * bob * (1 + sin(2 * w + 0.6)), -5 * sway * cos(w), 2 * sway * sin(w + 0.5))
    return upper(K, t, bob, sway)


GAITS = {  # décalage de chaque patte dans le cycle
    "pas": {"LegBL": 0, "LegFL": 0.25, "LegBR": 0.5, "LegFR": 0.75},  # lourd, trois pattes au sol
    "trot": {"LegBL": 0, "LegFR": 0.04, "LegBR": 0.5, "LegFL": 0.54},  # vif, en diagonale
    "galop": {"LegBL": 0, "LegBR": 0.1, "LegFL": 0.5, "LegFR": 0.6},
    "huit": {"LegFL": 0, "LegMR": 0.04, "LegNL": 0.08, "LegBR": 0.12, "LegFR": 0.5, "LegML": 0.54, "LegNR": 0.58, "LegBL": 0.62},  # araignée (N : entre M et B)
    "six": {"LegFL": 0, "LegMR": 0.04, "LegBL": 0.08, "LegFR": 0.5, "LegML": 0.54, "LegBR": 0.58},  # insecte
}


def beast(t, gait="trot", amp=24, duty=0.56, lift=0.05, bob=1.0, sway=1.0):
    # Quatre ou six pattes. Finir par ground(K)
    w, K = 2 * pi * t, legs(t, GAITS[gait], amp, duty, lift)
    K["Root"] = (0, 0, 0, 0, 0.01 * bob * (1 - cos(2 * w)) / 2)
    K["Body"] = ((6 if gait == "galop" else 1.5) * bob * sin(w if gait == "galop" else 2 * w), 0, 2 * sway * sin(w))
    return upper(K, t, bob, sway)


def wave(K, t, pieces, amp=14, lag=0.16, cycles=1):
    # Ondulation qui descend une chaîne de pièces (serpent, poisson, longue queue)
    for i, p in enumerate(pieces):
        add(K, p, 0, amp * (0.6 + 0.4 * i / max(len(pieces) - 1, 1)) * sin(2 * pi * (cycles * t - lag * i)))


def flap(K, t, rate, force=1.0, up=22, beat=30, tip=34):
    # Battement d'ailes : l'épaule mène, la pointe suit. `rate` en battements par unité de t
    ph = 2 * pi * rate * t
    for s, c in SIDE.items():
        if "Wing" + s in PIV:
            add(K, "Wing" + s, 0, c * 9 * force, -c * (up + beat * cos(ph)) * force)
        if "WingTip" + s in PIV:
            add(K, "WingTip" + s, 0, c * 6 * force, -c * (4 + tip * cos(ph - 0.9)) * force)
    add(K, "Root", 0, 0, 0, 0, -0.022 * force * sin(ph))


def breathe(K, t, force=1.0):
    # Respiration au repos, quatre fois en 10 s : à mettre sous tous les gestes de la base
    b = 2 * pi * t / 2.5
    add(K, "Body", 0.6 * force * sin(b), 0, 0, 0, 0.002 * force * sin(b))
    for p, v in {"Head": (1.2 * sin(b - 0.6),), "Jaw": (-1.5 * sin(b - 0.5),), "Tail": (2 * sin(b - 0.8), 4 * sin(b - 0.5)), "ArmL": (2 * sin(b - 0.7),), "ArmR": (2 * sin(b - 0.7),)}.items():
        if p in PIV:
            add(K, p, *(x * force for x in v))


def stride(amp=27, duty=0.56, reach=None):
    # Longueur du pas (en hauteurs) pour que les pieds ne glissent pas
    long = reach or max(PIV[p][2] for p in LEGS)
    return round(2 * long * sin(math.radians(amp)) / duty / H, 2)


# ------------------------------------------------------------------ des fonctions aux pistes
def at(track, t):
    for a, b in zip(track, track[1:]):
        if a[0] <= t <= b[0]:
            u = (1 - cos(pi * (t - a[0]) / max(b[0] - a[0], 1e-6))) / 2
            return tuple(x + (y - x) * u for x, y in zip(six(a[1:]), six(b[1:])))
    return six(track[-1][1:])


def pose(tracks, t):
    return {p: at(k, t) for p, k in tracks.items()}


def slim(keys, tol):
    # Enlève les clés que l'adoucissement du jeu retrouve tout seul
    out, a = [keys[0]], 0
    while a < len(keys) - 1:
        b = a + 1
        while b + 1 < len(keys) and all(
            all(abs(x - y) <= e for x, y, e in zip(at([keys[a], keys[b + 1]], keys[m][0]), keys[m][1:], tol)) for m in range(a + 1, b + 1)
        ):
            b += 1
        out.append(keys[b])
        a = b
    return out


def _tracks(frames, loose=()):
    order = ["Root"] + [p for p in PIV if not p.startswith("Leg")] + list(LEGS)
    used = [p for p in order if any(p in K for K in frames.values())]
    fine, rough = (0.8, 0.8, 0.8, 0.0025, 0.0025, 0.0025), (5, 5, 5, 0.006, 0.006, 0.006)
    return {p: slim([(t,) + six(K.get(p, ())) for t, K in frames.items()], rough if p in loose else fine) for p in used}


def walk(step, n=16):
    return _tracks({i / n: step((i % n) / n) for i in range(n + 1)})


def life(idle, dense=(), times=(), loose=(), every=0.09):
    # Échantillonne les 10 s de la base. dense = [(début, fin, pas)] pour les gestes rapides, times = instants exacts
    # (impact, apparition), loose = pièces projetées, moins de clés
    _turns.clear()
    ts = {round(i * every, 3) for i in range(int(10 / every) + 1)} | {0, 10} | set(times)
    for a, b, dt in dense:
        ts = {t for t in ts if not a < t < b} | {round(a + i * dt, 3) for i in range(int((b - a) / dt) + 1)} | {b} | {t for t in times if a < t < b}
    frames = {t: idle(t) for t in sorted(t for t in ts if t <= 10)}
    jump = {p: [round(a - b, 2) for a, b in zip(six(frames[10].get(p, ())), six(frames[0].get(p, ())))] for p in frames[0]}
    jump = {p: v for p, v in jump.items() if max(map(abs, v[:3])) > 1 or max(map(abs, v[3:])) > 0.01}
    if jump:
        print("!! la boucle ne se referme pas :", jump)
    frames[10] = dict(frames[0])
    return _tracks(frames, loose)


def verify(W, I, hidden=()):
    # Ce qui passe sous le sol (pièces cachées mises à part), pieds pendant la marche, nombre de clés
    body, bad = [p for p in VERTS if p not in hidden], {}
    for i in range(201):
        for p, z in low(pose(I, i / 20), body).items():
            if z < bad.get(p, (-0.12,))[0]:
                bad[p] = (round(z, 2), i / 20)
    print("sous le sol :", bad or "rien", "| pas :", [round(min(low(pose(W, i / 12), body).values()), 2) for i in range(12)])
    print("clés :", sum(map(len, I.values())), "+", sum(map(len, W.values())))


def board(shots, turn=-38, per=5, width=None):
    # Planche des mouvements, avec le sol. shots = [(pistes, instant)] ; plusieurs angles : turn = (-38, 0)
    sheet()
    cell = width or (BOXES[ID][1][0] - BOXES[ID][0][0]) + 5
    angles = turn if isinstance(turn, (tuple, list)) else (turn,)
    shots = [(T, t, a) for a in angles for T, t in shots]
    for i, (T, t, a) in enumerate(shots):
        x, z = (i % per) * cell, -(i // per) * H * 1.9
        move(copies(ID, a, 1, pose=pose(T, t)), x, z)
        ground_at(x, z, cell * 0.97, 1.2 * cell)


# ------------------------------------------------------------------ écriture dans le dépôt
def _read(path):
    return open(f"{REPO}/{path}", encoding="utf-8").read()  # noqa: F821


def _write(path, text):
    open(f"{REPO}/{path}", "w", encoding="utf-8", newline="\n").write(text)  # noqa: F821


def _num(x):
    text = f"{x:.4f}" if abs(x) < 1 else f"{x:.2f}"
    text = text.rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def _clip(name, seconds, tracks):
    out = f"\t\t{name} = {{\n\t\t\tSeconds = {seconds},\n\t\t\tTracks = {{\n"
    for p, keys in tracks.items():
        lines = "".join("\t\t\t\t\t{ " + ", ".join([f"{k[0]:.4f}".rstrip("0").rstrip(".") or "0"] + [_num(v) for v in six(k[1:])]) + " },\n" for k in keys)
        out += f"\t\t\t\t{p} = {{\n{lines}\t\t\t\t}},\n"
    return out + "\t\t\t},\n\t\t},\n"


def _entry(path, block, end):
    # Remplace l'entrée « <ID> = { » (avec son commentaire) ou l'ajoute à la fin de la table
    text = _read(path)
    found = re.search(rf"(?:^\t--[^\n]*\n)*^\t{ID} = \{{\n.*?^\t\}},\n", text, re.S | re.M)
    if found:
        text = text[: found.start()] + block + text[found.end() :]
    else:
        i = text.index("\n" + end) + 1
        text = text[:i] + block + text[i:]
    _write(path, text)


def install(W, I, stride, joy, names, zone_id, rank, rarity, income, height, about, move_about, move):
    # Écrit tout ce qu'un animal demande au dépôt. names = (anglais, français) ; move = dict de Config/AnimalMoves
    # about : ce que fait l'animal, en une phrase ; joy : instant d'Idle où la révélation commence (juste avant le clou)
    _entry("src/ReplicatedStorage/Config/AnimalAnims.luau", f"\t-- {names[1]} : {about}\n\t{ID} = {{\n\t\tStride = {stride},\n\t\tJoyAt = {joy},\n"
           + _clip("Walk", 1, W) + _clip("Idle", 10, I) + "\t},\n", "} :: { [string]: Set }")
    lua = lambda v: "{ " + ", ".join(f"{k} = {x}" for k, x in v.items()) + " }" if isinstance(v, dict) else "{ " + ", ".join(map(str, v)) + " }" if isinstance(v, (list, tuple)) else f'"{v}"' if isinstance(v, str) else str(v)  # noqa: E731
    _entry("src/ReplicatedStorage/Config/AnimalMoves.luau", f"\t-- {move_about}\n\t{ID} = {{\n" + "".join(f"\t\t{k} = {lua(v)},\n" for k, v in move.items()) + "\t},\n", "} :: { [string]: Move }")

    path = "src/ReplicatedStorage/Config/Animals.luau"
    text, long = _read(path), round((BOXES[ID][1][1] - BOXES[ID][0][1]) / H, 2)
    block = f'\t{{\n\t\tId = "{ID}",\n\t\tZone = "{zone_id}",\n\t\tRank = {rank},\n\t\tRarity = "{rarity}",\n\t\tIncome = {income:_},\n\t\tHeight = {height},\n\t\tLong = {long},\n\t}},\n'
    entries = list(re.finditer(r'^\t\{\n\t\tId = "(\w+)",\n\t\tZone = "(\w+)",.*?^\t\},\n', text, re.S | re.M))
    mine = next((e for e in entries if e[1] == ID), None)
    if mine:  # animal d'un événement, et œuf partagé
        kept = "".join(re.findall(r'\t\t(?:Event|Egg|Home) = "\w+",\n', mine[0]))
        block = block.replace("\t\tRank =", kept + "\t\tRank =", 1)
    # Premier animal d'un biome : à la fin de Animals.List, jamais dans Animals.Event (météo), où le biome ne le verrait pas
    biome = f'Id = "{zone_id}"' in _read("src/ReplicatedStorage/Config/Zones.luau")
    end = text.index("\nAnimals.Event = {") if biome else len(text)
    last = next((e for e in reversed(entries) if e[2] == zone_id and e[1] != ID), [e for e in entries if e.start() < end][-1])
    text = text[: mine.start()] + block + text[mine.end() :] if mine else text[: last.end()] + block + text[last.end() :]
    _write(path, text)

    for language, name in zip(("En", "Fr"), names):
        path = f"src/ReplicatedStorage/Shared/Strings/{language}.luau"
        text, line = _read(path), f'\t["Animal.{ID}"] = "{name}",\n'
        text, done = re.subn(rf'^\t\["Animal\.{ID}"\][^\n]*\n', line, text, flags=re.M)
        if not done:
            i = text.index("\n", text.index(f'\t["Animal.{last[1]}"]')) + 1
            text = text[:i] + line + text[i:]
        _write(path, text)

    # Doc 10 : le nom passe de « Reste » à « Fait »
    out = []
    for line in _read("docs/10-pipeline-pets.md").split("\n"):
        cells = line.split(" | ")
        todo = cells[2].removesuffix(" |").split(", ") if len(cells) == 3 and line.startswith("| ") else []
        if names[1] in todo:
            todo.remove(names[1])
            line = f"{cells[0]} | {', '.join(([] if cells[1] == '—' else [cells[1]]) + [names[1]])} | {', '.join(todo) or '—'} |"
        out.append(line)
    _write("docs/10-pipeline-pets.md", "\n".join(out))

    # Tests : les pièces que personne n'avait encore utilisées
    path = "src/ServerScriptService/Tests/AnimalTest.luau"
    text = _read(path)
    known = text[: text.index("local EPSILON")]
    new = [p for p in PIV if (p in W or p in I) and not re.search(rf'(\t{p} = true|"{p}"|PIECES\.{p} |`{re.sub(r"[0-9]+", "{n}", p)}`)', known)]
    if new:
        i = text.index("local EPSILON")
        listed = ", ".join(f'"{p}"' for p in new)
        _write(path, text[:i] + f"for _, piece in {{ {listed} }} do -- {names[1]}\n\tPIECES[piece] = true\nend\n" + text[i:])
    print(f"{ID} écrit (long {long}, pièces nouvelles : {', '.join(new) or 'aucune'}). Reste : sa ligne dans docs/05, puis stylua")
