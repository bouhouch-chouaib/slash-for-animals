# 11 — Atelier des animaux : la fiche

Tout ce qu'il faut pour faire un lot d'animaux **dans une session neuve**, sans relire l'historique. Lire cette fiche, la liste de la zone (doc 05 §3), doc 03 §4 et §4 bis, et **une** fonction d'exemple (`tengu()` dans `tools/stud/japan_animals.py` et `japan_eggs.py`). Rien d'autre. Les règles d'accord et l'avancement sont dans le doc 10.

La méthode est la même pour les deux devs et pour toutes les zones : les outils ont été essayés sur les animaux du Château, du Japon et du Royaume d'ombre. L'exemple à lire peut être le dernier animal de **sa** zone (`gevaudan()` dans `castle_animals.py` et `castle_eggs.py`) au lieu de `tengu()`.

**La première fois sur un ordinateur** : `git fetch` puis intégrer `origin/main` (les outils y sont depuis le 15 déc.) ; Blender ouvert avec Ropilot et Studio sur la place. Aucun chemin n'est à changer dans les fichiers : on donne seulement `REPO`, le dossier du dépôt sur cet ordinateur. Pour vérifier, `zone("castle"); make("Gevaudan")` doit afficher ses mesures sans erreur.

## 1. Un lot

- **2 à 4 animaux** d'une même zone ; les Secrets, Divins et plus vont par **deux au maximum**.
- Une branche (`animaux/<zone>-<lot>`), une préview, un envoi, une pull request. Chaque animal garde son modèle, son œuf et ses gestes à lui : un lot partage les étapes, jamais le dessin.
- Le dev des pets peut refuser ou corriger **un seul** animal : les autres continuent.
- Une session par lot : quand il est livré, on en ouvre une autre. Ne pas faire travailler plusieurs agents à la fois, ils partageraient le même Blender et le même Studio.

## 2. Le chemin

| Étape | Commande | Pause |
|---|---|---|
| 1. Branche à jour | `git fetch`, branche depuis `origin/main`, regarder les branches ouvertes | |
| 2. Modeler tout le lot | une fonction par animal et par œuf, `PIVOTS`, `PARENTS`, `BUILDERS`, `KEEP`, `EGGS` | |
| 3. Préview | `make` pour chacun, puis **une** planche `preview({...})` avec 1 ou 2 poses marquantes (lot de Chouaib : les moments forts de chaque animation, c'est sa seule validation) | **accord pour l'envoi sur Roblox** (c'est définitif) |
| 4. Export et import | `export(...)`, 3 imports par animal, les calques, puis `A.mount({...})` | |
| 5. Animer | `begin`, `step`, `idle`, `verify`, une planche `board`, `install(...)` | |
| 6. Docs et tests | ligne du doc 05, puis `python tools/animals/livrer.py` | |
| 7. Décor | `A.stage` : 2 poses et les 4 mutations ; `A.glow` si une lumière change de teinte | |
| 8. Essai en jeu | `A.try`, playtest, `T.show`, `T.reveal` ; puis `A.finish()` | **accord pour pousser** (pas pour un lot de Chouaib, doc 10 §3) |
| 9. Livrer | `python tools/animals/livrer.py "<zone>" <noms…> --push` ; lot de Chouaib : `--merge`, qui fusionne aussi | fusion par le dev (`--push`) |
| 10. Après la fusion | envoyer `main` dans la place (CLAUDE.md), rappeler d'enregistrer la place | |

L'essai en jeu se fait **avant** la fusion : `A.try` pose un module provisoire lu chez le seul joueur qui teste. Le code de la place commune n'est pas touché (règle 4 de CLAUDE.md), et `A.finish()` l'enlève.

## 3. Les commandes

**Blender** (`ropilot_blender_run_python`, timeout 400) ; les variables restent d'un appel à l'autre :

```python
REPO = r"<dépôt>"
exec(open(REPO + "/tools/animals/atelier.py", encoding="utf-8").read(), globals())
zone("japan"); make("Tengu", height=12); make("Autre", height=13)
preview({"Tengu": [POSE], "Autre": [POSE]})
```

Rendre avec `ropilot_blender_render` : items `["Close"]`, style `clean`, yaw 0, pitch 10, lens 130, padding 0.02, size `[1800, 1300]`, background assorti au décor. **Regrouper** dans le même message : modifier le fichier, `make` + `preview`, rendre, lire l'image.

```python
export("Tengu", "Autre")    # après l'accord : dit quoi importer et quels calques envoyer
exec(open(REPO + "/tools/animals/mouvements.py", encoding="utf-8").read(), globals())
begin("Tengu")
```

| Base | Pour |
|---|---|
| `plant(biped(t, amp=27))` | deux pattes |
| `ground(beast(t, "pas" / "trot" / "galop" / "six" / "huit"))` | quatre, six ou huit pattes |
| `wave(K, t, [pièces])` | serpent, poisson, longue queue |
| `flap(K, t, rate, force)` et `carry(K, hang={...})` | vol, pattes pendantes |
| `world(K, pièce, x, y, z, spin)` et `hide(K, pièce)` | roches, tourbillons, projectiles cachés dans le corps |
| `breathe(K, t)`, `C(t, (0, 0), (1, 5))`, `add(K, pièce, ...)` | respiration, courbe douce, geste ajouté |
| `life(idle, dense=[(a, b, pas)], times=[...], loose=(...))` | les 10 s de la base |

Écrire les mouvements dans un fichier provisoire hors du dépôt, l'exécuter, regarder **une** planche, corriger, puis `install(...)`.

**Studio**, serveur du dépôt allumé (CLAUDE.md) : `A = loadstring(...studio.lua...)()` puis `A.mount`, `A.stage`, `A.glow`, `A.try`, `A.finish` ; en jeu `T = require(game.ReplicatedStorage.AtelierAnimaux_<compte>)` (ligne exacte affichée par `A.try` ; scène et essai portent le numéro du compte Studio, pour ne pas effacer ceux de l'autre). Le mode d'emploi est en tête de chaque fichier de `tools/animals/`.

## 4. Ce qui plaît, ce qui est refusé

- **Style en blocs à tenons** des premières zones (Poulpe, Axolotl). L'essai « moins cubique » a été refusé.
- **Jamais de socle** : ni rocher, ni perchoir. Des chaussures qui suivent les pas sont permises.
- Les rares sont **féroces** : détails, présence, vraie silhouette. Pas « mignon en plus grand ».
- Peu de Neon : un accent par animal, d'une couleur que personne d'autre n'a dans la zone. Peu de motifs d'étoiles.
- Pas de robe toute dorée, argentée ou rouge : elle se confondrait avec une mutation.
- La couleur de l'animal doit trancher sur son décor, et chaque partie sur celle qui est derrière (un éventail sombre devant une aile sombre disparaît).
- Dans la base : des gestes propres à l'espèce et **un clou** (il s'envole, rugit, fait jaillir des roches…). `joy` se place juste avant, pour que la révélation le montre.
- Rien qui rappelle un personnage connu (doc 03 §4 bis). Les géants ne sont jamais réduits.

## 5. Limites et pièges

- Hauteur 2 à 15 studs, `Long` entre 0,5 et 3, hauteur × `Long` ≤ 18 (`make(..., height=)` prévient).
- Deux animaux n'ont jamais le même mélange `Speed`, `Path`, `Amp`, `Turns` (test). `Dash.Chance` va de 0 à 1.
- Une pièce gauche s'ouvre avec un roulis négatif, une droite avec un roulis positif. « Root » décale déjà les pattes.
- `KEEP` garde les yeux sous les mutations : le régler au plus juste, sinon des points clairs restent ailleurs.
- Une couleur très sombre (aucune composante au-dessus de 0,25) garde sa teinte sous les mutations, comme l'encre. Une robe noire resterait donc noire en Or ou en Diamant : `FREE["<Id>"] = lambda c: c.max(-1) > 0.14` dans le fichier de la zone lui fait prendre la mutation, en gardant les noirs plus profonds (exemple : `Nightmare` dans `inferno_animals.py`).
- Une pièce cachée doit tenir **entièrement** dans le corps au repos, et disparaître sous le sol ou derrière lui.
- Chaque pièce (empreintes, étincelles, éclair…) a besoin d'au moins une partie qui ne brille pas, même minuscule et noyée dans la partie lumineuse : sinon `A.mount` s'arrête sur « pièce X introuvable pour XGlowA ». Exemple : `Spark1__core` dans `Spark1GlowA__spark`.
- Œuf partagé par plusieurs animaux (les mystères) : `EGG_OF = {animal: œuf}` dans le fichier de la zone, et `Egg` dans leur fiche de `Config/Animals`.
- Le Neon change de teinte dans Studio : `A.glow` pour essayer, puis la noter dans `NEON` du fichier de la zone.
- Textures brouillées ou lumières absentes sur une capture d'édition : elles chargent encore. Reprendre la capture avant de chercher un défaut.
- Seul avertissement connu en jeu : `203785492`. Tester chez le client, pas avec `/addanimal` qui écrit dans la sauvegarde.
- **Raretés** prêtes pour les animaux : jusqu'à **Cosmique**. Une nouvelle rareté (Suprême) se complète avant son premier animal : `Theme` (`Rarity`, `RarityCard`, `RarityName`, `RarityShine`, `RarityDuo`), `Cinematic` (`GoldBand`, `ExtraBursts`), `SniperFocus.Prey.Pillar`, `Launch.AttackTiers`, `SoundCues.reveal_<Id>`, `Strings`, et les listes de raretés de `ShopTest`, `CaptureTest`, `SoundTest`.
- Les images coûtent cher : une planche par question. Un nombre (sol, largeur, pièces qui flottent) se lit, il ne se regarde pas.

## 6. Message pour ouvrir une session de lot

> Lis `docs/11-atelier-animaux.md` et fais le lot suivant : <zone>, <animaux>. Montre-moi la préview du lot avant tout envoi sur Roblox.
