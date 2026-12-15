"""Contrôle et livre un lot d'animaux (doc 11), à lancer à la racine du dépôt.

  python tools/animals/livrer.py                                contrôles seulement (format, lint, tests, doc 05)
  python tools/animals/livrer.py "Japon féodal" Araignée-démon "Renarde à neuf queues" --push
      après l'accord pour pousser : deux commits (modèles, puis code et docs), push de la branche, et le lien de la
      pull request. --note "…" ajoute une ligne à sa description.
  … la même commande avec --merge à la place de --push
      ouvre aussi la pull request, la fusionne et remet la copie à jour sur main (lots de Chouaib, doc 10 §3). Demande
      `gh` connecté. On peut la relancer : elle reprend là où elle s'est arrêtée.

Refuse si la copie est en retard sur origin/main, si un contrôle échoue, si on est sur main, ou si un fichier qui n'est
pas d'un lot d'animaux a changé : ce travail-là se livre à part. --merge refuse aussi un conflit avec main, et ne
fusionne que le commit qui vient d'être contrôlé.
"""

import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path
from urllib.parse import quote

ROOT = Path(__file__).resolve().parents[2]
REPO_URL = "https://github.com/bouhouch-chouaib/slash-for-animals"
SIGNATURE = "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
MODELS = ("tools/stud/",)
CODE = (
    "docs/05-bestiaire-economie.md", "docs/10-pipeline-pets.md", "docs/11-atelier-animaux.md", "src/ReplicatedStorage/Config/Animals.luau",
    "src/ReplicatedStorage/Config/AnimalAnims.luau", "src/ReplicatedStorage/Config/AnimalMoves.luau",
    "src/ReplicatedStorage/Shared/Strings/", "src/ServerScriptService/Tests/AnimalTest.luau",
)  # fmt: skip
sys.stdout.reconfigure(encoding="utf-8")


def run(*args, check=True):
    env = {**os.environ, "GIT_TERMINAL_PROMPT": "0"}
    done = subprocess.run(args, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace", env=env)
    if check and done.returncode:
        sys.exit(f"ÉCHEC : {' '.join(args[:3])}\n{(done.stdout + done.stderr)[-2500:]}")
    return done.stdout


def changed():
    # -z : noms exacts, même avec des accents
    found = [line[3:] for line in run("git", "status", "--porcelain", "-z", "-uall").split("\0") if line]
    return sorted(found)


def control():
    run("git", "fetch", "--quiet", "origin")
    late = run("git", "rev-list", "--count", "HEAD..origin/main").strip()
    if late != "0":
        sys.exit(f"REFUS : copie en retard de {late} commit(s). Lancer : git merge origin/main")
    run("stylua", "src", "tests")
    run("selene", "src", "tests")
    out = run("lune", "run", "tests/run-tests", check=False)
    failed = [line for line in out.splitlines() if "ÉCHEC" in line or re.search(r"[1-9]\d* échec", line)]
    suites = len(re.findall(r"\b0 échec", out))
    if failed or not suites:
        sys.exit("ÉCHEC des tests\n" + "\n".join(failed[:20] or out.splitlines()[-20:]))
    print(f"Format, lint et {suites} suites de tests : OK. À jour avec origin/main.")


def publish(branch):
    """Pousse la branche et vérifie que GitHub a bien le commit d'ici. Rend ce commit."""
    run("git", "push", "-u", "origin", branch)
    here, there = run("git", "rev-parse", "HEAD").strip(), run("git", "ls-remote", "origin", f"refs/heads/{branch}").split()[0]
    if here != there:
        sys.exit("ÉCHEC : la branche sur GitHub n'est pas celle d'ici.")
    return here


def merge(branch, commit, title, body):
    """Ouvre la pull request (ou reprend celle qui est ouverte), la fusionne et met la copie à jour sur main."""
    repo = ("--repo", REPO_URL)
    found = json.loads(run("gh", "pr", "list", *repo, "--head", branch, "--base", "main", "--state", "open", "--json", "url"))
    url = found[0]["url"] if found else run("gh", "pr", "create", *repo, "--base", "main", "--head", branch, "--title", title, "--body", body).split()[-1]
    print(f"Pull request : {url}")
    for _ in range(20):  # GitHub met quelques secondes à chercher les conflits
        state = json.loads(run("gh", "pr", "view", url, "--json", "mergeable,mergeStateStatus"))
        if state["mergeable"] != "UNKNOWN":
            break
        time.sleep(2)
    if state["mergeable"] != "MERGEABLE" or state["mergeStateStatus"] != "CLEAN":
        sys.exit(f"REFUS : pas fusionnable ({state['mergeable']}, {state['mergeStateStatus']}). Rien n'est fusionné : demander au dev.")
    run("gh", "pr", "merge", url, "--merge", "--match-head-commit", commit)
    done = json.loads(run("gh", "pr", "view", url, "--json", "state,mergeCommit"))
    if done["state"] != "MERGED":
        sys.exit(f"ÉCHEC : la pull request est {done['state']}, pas fusionnée.")
    run("git", "fetch", "--quiet", "origin")
    run("git", "merge", "--ff-only", "origin/main")
    print(f"Fusionnée dans main : {done['mergeCommit']['oid'][:7]}. Copie à jour : envoyer main dans la place (CLAUDE.md).")


def main():
    args = sys.argv[1:]
    fuse = "--merge" in args
    push = fuse or "--push" in args
    args = [a for a in args if a not in ("--push", "--merge")]
    note = ""
    if "--note" in args:
        i = args.index("--note")
        note = args[i + 1]
        del args[i : i + 2]
    control()
    files = changed()
    models = [f for f in files if f.startswith(MODELS)]
    code = [f for f in files if f.startswith(CODE)]
    other = [f for f in files if f not in models and f not in code]
    print("Modèles :", ", ".join(models) or "—", "\nCode et docs :", ", ".join(code) or "—")
    if other:
        print("Hors lot :", ", ".join(other))
    if not args:
        return
    zone, names = args[0], args[1:]
    bestiary = (ROOT / "docs/05-bestiaire-economie.md").read_text(encoding="utf-8")
    missing = [n for n in names if f"| {n} |" not in bestiary]
    if missing or not names:
        sys.exit(f"REFUS : pas dans le doc 05 : {', '.join(missing) or '(aucun animal donné)'}")
    if not push:
        print("Prêt. Ensuite : la même commande avec --push, ou --merge pour un lot de Chouaib (doc 10 §3).")
        return
    branch = run("git", "branch", "--show-current").strip()
    if branch in ("", "main"):
        sys.exit("REFUS : créer d'abord une branche (animaux/<zone>-<lot>).")
    if other:
        sys.exit("REFUS : livrer les fichiers hors lot à part.")
    if fuse:
        # Avant de pousser quoi que ce soit : gh connecté, et rien d'étranger au lot dans les commits déjà faits
        run("gh", "auth", "status", "--hostname", "github.com")
        strange = [f for f in run("git", "diff", "--name-only", "-z", "origin/main...HEAD").split("\0") if f and not f.startswith(MODELS + CODE)]
        if strange:
            sys.exit(f"REFUS : la branche contient des fichiers hors lot : {', '.join(strange)}")
    listed = ", ".join(names)
    for group, title in ((models, f"{listed} : modèles Blender et œufs"), (code, f"{listed} : config, noms, déplacements et animations")):
        if group:
            run("git", "add", "--", *group)
            run("git", "commit", "-m", title, "-m", SIGNATURE)
    if run("git", "rev-list", "--count", "origin/main..HEAD").strip() == "0":
        sys.exit("Rien à livrer : la branche n'a rien de plus que main.")
    sent = [f for f in run("git", "diff", "--name-only", "-z", "origin/main...HEAD").split("\0") if f.startswith("src/")]
    here = publish(branch)
    body = "\n".join([
        f"Lot d'animaux de la zone « {zone} » :", "", *(f"- {n}" for n in names), "",
        "Pour chacun : modèle, œuf en briques et 4 mutations (déjà dans la place), marche, vie dans la base, noms anglais et français, docs.", "",
        "**Fichiers communs modifiés** : " + ", ".join(Path(f).name for f in sent) + ".", "",
        "**Vérifié** : stylua, selene, tests.", *([note] if note else []),
        "**Après la fusion** : envoyer `main` dans la place commune.", "", "🤖 Generated with [Claude Code](https://claude.com/claude-code)",
    ])  # fmt: skip
    title = f"{listed} ({zone})"
    if fuse:
        merge(branch, here, title, body)
        return
    print(f"Poussé : {branch} {here[:7]}\n{REPO_URL}/compare/main...{branch}?quick_pull=1&title={quote(title, safe='')}&body={quote(body, safe='')}")


if __name__ == "__main__":
    main()
