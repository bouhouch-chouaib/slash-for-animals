"""Prépare l'envoi du code vers Studio, sans Rojo.

La correspondance fichiers -> Studio vient de default.project.json (même format que Rojo) :
  - X.server.luau = Script, X.client.luau = LocalScript, X.luau = ModuleScript ;
  - un dossier avec init.luau = ModuleScript (ou Script) qui contient ses enfants, sinon Folder.

Usage, depuis la racine du dépôt :
  python tools/studio_push.py            fichiers modifiés depuis le dernier envoi confirmé
  python tools/studio_push.py A.luau B   seulement ces fichiers (fin de leur chemin), mêmes contrôles : sert
                                         quand l'autre a un travail en cours dans la place sur un autre fichier
  python tools/studio_push.py --all      tout le code, et supprime dans Studio les scripts absents du dépôt
  python tools/studio_push.py --confirm  à lancer quand Studio a bien tout reçu : mémorise l'envoi

La place est partagée. Deux contrôles évitent d'y remettre une vieille version d'un fichier :
  - refus si la copie n'a pas tout origin/main (git fetch, puis git merge origin/main) ;
  - chaque fichier part avec les empreintes des versions que cette copie connaît. Si Studio contient
    une autre version, quelqu'un d'autre l'a modifiée : push-to-studio.lua n'envoie alors rien.

Écrit .studio-push/plan.json (le code compris), lu par tools/push-to-studio.lua (servi par
`python -m http.server 34873 --bind 127.0.0.1` lancé à la racine du dépôt).
"""

import hashlib
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / ".studio-push"
PLAN = OUT / "plan.json"
PENDING = OUT / "pending.json"
SENT = OUT / "sent.json"
EXTENSIONS = (".luau", ".lua")
SERVICES = {"ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterPlayer", "Workspace"}


def script_name_and_class(file_name):
    """Nom de l'instance et sa classe, d'après le nom du fichier."""
    for ext in EXTENSIONS:
        if file_name.endswith(ext):
            stem = file_name[: -len(ext)]
            break
    else:
        return None, None
    if stem.endswith(".server"):
        return stem[: -len(".server")], "Script"
    if stem.endswith(".client"):
        return stem[: -len(".client")], "LocalScript"
    return stem, "ModuleScript"


def init_class(directory):
    """Classe du dossier s'il contient un init.*, sinon None (Folder)."""
    for child in directory.iterdir():
        if child.is_file() and child.name.split(".")[0] == "init":
            name, cls = script_name_and_class(child.name)
            if name is not None:
                return cls
    return None


def mappings():
    """(chemin dans le dépôt, chemin dans Studio [noms], attributs) pour chaque $path du projet."""
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    found = []

    def walk(node, studio_path):
        for key, value in node.items():
            if key.startswith("$") or not isinstance(value, dict):
                continue
            path = studio_path + [key]
            if "$path" in value:
                found.append((ROOT / value["$path"], path, value.get("$attributes", {})))
            walk(value, path)

    walk(project["tree"], [])
    return found


def anchor(studio_path):
    """Segments qui existent déjà dans Studio (services, StarterPlayerScripts)."""
    segments = []
    for i, name in enumerate(studio_path):
        segments.append({"name": name, "class": "Service" if i == 0 else "Existing"})
    return segments


def collect():
    """Tous les scripts du projet : {fichier: segments Studio}, et les racines à surveiller."""
    items = {}
    roots = []
    for fs_path, studio_path, attributes in mappings():
        if not fs_path.exists():
            continue
        base = anchor(studio_path[:-1])
        leaf = studio_path[-1]
        if fs_path.is_file():
            _, cls = script_name_and_class(fs_path.name)
            items[fs_path] = base + [{"name": leaf, "class": cls}]
            continue
        root_class = init_class(fs_path) or "Folder"
        root_segment = {"name": leaf, "class": root_class, "attributes": attributes}
        roots.append(base + [root_segment])
        walk_dir(fs_path, base + [root_segment], items)
    return items, roots


def walk_dir(directory, segments, items):
    """Parcourt un dossier comme Rojo : init.* = le dossier lui-même, sous-projet = un seul module."""
    for child in sorted(directory.iterdir()):
        if child.is_dir():
            sub_project = child / "default.project.json"
            if sub_project.exists():
                # Paquet Wally : le dossier devient le module pointé par son projet
                target = child / json.loads(sub_project.read_text(encoding="utf-8"))["tree"]["$path"]
                _, cls = script_name_and_class(target.name)
                items[target] = segments + [{"name": child.name, "class": cls}]
            else:
                walk_dir(child, segments + [{"name": child.name, "class": init_class(child) or "Folder"}], items)
            continue
        name, cls = script_name_and_class(child.name)
        if name is None:
            continue
        if name == "init":
            items[child] = segments[:-1] + [dict(segments[-1], **{"class": cls})]
        else:
            items[child] = segments + [{"name": name, "class": cls}]


def digest_bytes(data):
    # On ignore les \r : le même fichier en CRLF ou en LF donne le même script
    return hashlib.sha1(data.replace(b"\r", b"")).hexdigest()


def digest(path):
    return digest_bytes(path.read_bytes())


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True)


def require_up_to_date():
    """Arrête tout si origin/main contient des commits absents de cette copie."""
    fetched = git("fetch", "--quiet", "origin", "main")
    if fetched.returncode != 0:
        sys.exit("REFUS : git fetch a échoué, impossible de savoir si la copie est à jour.\n" + fetched.stderr.decode())
    if git("merge-base", "--is-ancestor", "FETCH_HEAD", "HEAD").returncode != 0:
        late = git("rev-list", "--count", "HEAD..FETCH_HEAD").stdout.decode().strip()
        sys.exit(f"REFUS : copie en retard de {late} commit(s) sur origin/main. Lancer : git merge origin/main")


def known_versions(rels):
    """{fichier: empreintes de toutes ses versions dans l'historique de cette copie}.

    Deux appels à git pour tout le lot : un par version prenait plusieurs minutes avec --all.
    """
    found = {rel: set() for rel in rels}
    if not rels:
        return found
    log = git("log", "--format=", "--raw", "-m", "--no-renames", "--no-abbrev", "--full-history", "-z", "HEAD")
    if log.returncode != 0:
        sys.exit("REFUS : historique git illisible.\n" + log.stderr.decode())
    # « :mode mode avant après état », puis le chemin. Avant compris : une copie git incomplète ne remonte pas au début
    versions = {}
    fields = log.stdout.decode("utf-8", "replace").split("\0")
    for index, field in enumerate(fields[:-1]):
        meta = field.strip()
        rel = fields[index + 1]
        if meta.startswith(":") and rel in found:
            for blob in meta.split()[2:4]:
                if blob.strip("0"):
                    versions.setdefault(blob, set()).add(rel)

    blobs = list(versions)
    batch = subprocess.run(
        ["git", "cat-file", "--batch"], cwd=ROOT, capture_output=True, input="\n".join(blobs).encode() + b"\n"
    ).stdout
    at = 0
    for blob in blobs:
        end = batch.index(b"\n", at)
        head = batch[at:end].split()
        if head[-1] == b"missing":
            at = end + 1
            continue
        size = int(head[2])
        text = digest_bytes(batch[end + 1 : end + 1 + size])
        at = end + 1 + size + 1
        for rel in versions[blob]:
            found[rel].add(text)
    return found


def main():
    args = sys.argv[1:]
    OUT.mkdir(exist_ok=True)

    if "--confirm" in args:
        if not PENDING.exists():
            print("Rien à confirmer.")
            return
        PENDING.replace(SENT)
        print("Envoi confirmé.")
        return

    PLAN.unlink(missing_ok=True)  # un refus ne doit pas laisser l'ancien plan utilisable
    require_up_to_date()

    full = "--all" in args
    only = [a.replace("\\", "/") for a in args if not a.startswith("--")]
    if full and only:
        sys.exit("REFUS : --all et une liste de fichiers ne vont pas ensemble.")
    items, roots = collect()
    hashes = {f.relative_to(ROOT).as_posix(): digest(f) for f in items}
    paths = {f.relative_to(ROOT).as_posix(): [s["name"] for s in seg] for f, seg in items.items()}
    sent = json.loads(SENT.read_text(encoding="utf-8")) if SENT.exists() else {"hashes": {}, "paths": {}}

    for name in only:
        if not any(("/" + rel).endswith("/" + name) for rel in hashes):
            sys.exit(f"REFUS : fichier introuvable dans le projet : {name}")

    chosen = []
    for file, segments in items.items():
        rel = file.relative_to(ROOT).as_posix()
        if only and not any(("/" + rel).endswith("/" + name) for name in only):
            continue
        if full or sent["hashes"].get(rel) != hashes[rel]:
            chosen.append((rel, segments))
    history = known_versions([rel for rel, _ in chosen])
    plan_items = []
    for rel, segments in chosen:
        known = history[rel] | {hashes[rel]}
        if rel in sent["hashes"]:
            known.add(sent["hashes"][rel])
        text = (ROOT / rel).read_bytes().replace(b"\r", b"").decode("utf-8")
        plan_items.append({"file": rel, "path": segments, "known": sorted(known), "text": text})

    # Fichiers supprimés du dépôt depuis le dernier envoi confirmé : à retirer de Studio
    removed = [] if only else [sent["paths"][rel] for rel in sent["paths"] if rel not in hashes]

    plan = {
        "items": plan_items,
        "remove": removed,
        # Envoi complet : tout script de ces racines absent du dépôt est supprimé dans Studio
        "prune": roots if full else [],
        "keep": list(paths.values()) if full else [],
    }
    PLAN.write_text(json.dumps(plan, ensure_ascii=False), encoding="utf-8")
    if only:  # seuls ces fichiers seront mémorisés comme envoyés
        done = [item["file"] for item in plan_items]
        hashes = {**sent["hashes"], **{rel: hashes[rel] for rel in done}}
        paths = {**sent["paths"], **{rel: paths[rel] for rel in done}}
    PENDING.write_text(json.dumps({"hashes": hashes, "paths": paths}, ensure_ascii=False), encoding="utf-8")
    suffix = " (envoi complet)" if full else ""
    print(f"{len(plan_items)} fichier(s) à envoyer, {len(removed)} à retirer{suffix}")
    for item in plan_items:
        print("  " + item["file"])

if __name__ == "__main__":
    main()
