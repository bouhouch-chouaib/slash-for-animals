"""Écrit, depuis tools/anim/*.py :
  - src/ReplicatedStorage/Config/ChoreoClips.luau : durée et repères (Hit, Dash, Throw…) de chaque
    animation d'entraînement ;
  - src/ReplicatedStorage/Config/TrainingWeapons.luau : les armes provisoires tenues pendant ces
    animations (common.py, WEAPONS), pour que le jeu tienne exactement l'arme que l'animation suppose.
Ne jamais modifier ces fichiers à la main : relancer ce script après avoir changé un clip ou une arme :
    python tools/anim/export_clips.py
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SETS = ["knife.py", "machete.py", "axe.py", "katana.py", "greatsword.py", "scythe.py", "dual.py"]  # un fichier par catégorie d'arme (tous sauf knife.py chargent common.py)
FPS = 30


def run(name, ns):
    with open(os.path.join(HERE, name), encoding="utf-8") as f:
        exec(f.read(), ns)
    return ns


def load(name):
    ns = {}
    if name != "knife.py":
        run("common.py", ns)
    run(name, ns)
    if "finalize" in ns:
        ns["finalize"]()  # ruées étirées (common.py, dash)
    return ns["CLIPS"]


def lua(v, indent):
    """Valeur Python -> Luau (listes, dicts, nombres, textes, booléens)."""
    pad = "\t" * indent
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return num(float(v))
    if isinstance(v, str):
        return f'"{v}"'
    if isinstance(v, list):
        if all(not isinstance(x, (list, dict)) for x in v):
            return "{ " + ", ".join(lua(x, 0) for x in v) + " }"
        inner = "".join(f"{pad}\t{lua(x, indent + 1)},\n" for x in v)
        return "{\n" + inner + pad + "}"
    if isinstance(v, dict):
        if all(not isinstance(x, (list, dict)) for x in v.values()) or all(
            isinstance(x, list) and all(not isinstance(y, (list, dict)) for y in x) for x in v.values()
        ):
            return "{ " + ", ".join(f"{k} = {lua(x, 0)}" for k, x in v.items()) + " }"
        inner = "".join(f"{pad}\t{k} = {lua(x, indent + 1)},\n" for k, x in v.items())
        return "{\n" + inner + pad + "}"
    raise TypeError(v)


def weapons():
    ns = run("common.py", {})
    lines = [
        "--!strict",
        "-- GÉNÉRÉ par tools/anim/export_clips.py depuis tools/anim/common.py (WEAPONS) : ne pas modifier",
        "-- à la main. Armes PROVISOIRES tenues pendant les chorégraphies d'entraînement (doc 07 §1 E), en",
        "-- attendant les modèles voxel de l'étape 9 bis. Repère du modèle : Y = le long de la lame, Z = dos",
        "-- de la lame (tranchant côté -Z), origine = point de prise de la main droite.",
        "-- Gap : écart des deux mains (prise à deux mains, posée par l'animation) ; Spot : segment qui",
        "-- touche (Y début, Y fin, Z) ; Trail : bas et haut de la traînée ; Pair : une lame par main ;",
        "-- Scabbard : fourreau sur le bas du torse (ScabbardAt : position, inclinaison en degrés).",
        "",
        "export type Block = { Name: string, Size: { number }, Offset: { number }, Color: string }",
        "export type Weapon = {",
        "\tBlocks: { Block },",
        "\tSpot: { number },",
        "\tTrail: { number },",
        "\tGap: number?,",
        "\tPair: boolean?,",
        "\tScabbard: { Block }?,",
        "\tScabbardAt: { Position: { number }, Pitch: number }?,",
        "}",
        "",
        "local TrainingWeapons: { [string]: Weapon } = {",
    ]
    for cat, w in ns["WEAPONS"].items():
        lines.append(f"\t{cat} = {lua(w, 1)},")
    lines += ["}", "", "return TrainingWeapons", ""]
    out = os.path.join(REPO, "src", "ReplicatedStorage", "Config", "TrainingWeapons.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"{len(ns['WEAPONS'])} armes -> {out}")


def num(v):
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return s if s else "0"


def main():
    clips = {}
    for name in SETS:
        clips.update(load(name))
    lines = [
        "--!strict",
        "-- GÉNÉRÉ par tools/anim/export_clips.py depuis tools/anim/*.py : ne pas modifier à la main.",
        "-- Durée (s, calée sur les images à 30 i/s) et repères de chaque animation d'entraînement",
        "-- (doc 07 §1 E). Les noms de repères sont décrits en tête de tools/anim/knife.py et common.py.",
        "",
        "export type Event = { Name: string, Time: number }",
        "export type Clip = { Length: number, Loop: boolean, Events: { Event } }",
        "",
        "local ChoreoClips: { [string]: Clip } = {",
    ]
    for cname in sorted(clips):
        c = clips[cname]
        length = round(c["duration"] * FPS) / FPS
        events = ", ".join(f'{{ Name = "{e}", Time = {num(t)} }}' for e, t in c["events"])
        loop = "true" if c.get("loop") else "false"
        lines.append(f"\t{cname} = {{")
        lines.append(f"\t\tLength = {num(length)},")
        lines.append(f"\t\tLoop = {loop},")
        lines.append(f"\t\tEvents = {{ {events} }}," if events else "\t\tEvents = {},")
        lines.append("\t},")
    lines += ["}", "", "return ChoreoClips", ""]
    out = os.path.join(REPO, "src", "ReplicatedStorage", "Config", "ChoreoClips.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"{len(clips)} clips -> {out}")
    weapons()


if __name__ == "__main__":
    main()
