# Slash For Animals — instructions pour Claude

Jeu Roblox de capture d'animaux. Le joueur entraîne sa **Range** : son perso slashe un mannequin tout seul (coups selon sa lame, gains qui montent avec la durée, bulle x2 à cliquer), arrête une jauge 0–25 sur la plateforme, puis capture dans un couloir-canyon (biome selon la distance), de deux façons :
- **Lancer** : il jette sa lame, qui frappe un animal au hasard, avec parfois un REBOND ;
- **Sniper** : il saute, et avant l'atterrissage il a 7 s en 1re personne pour viser un des animaux qui traversent déjà le couloir, à vitesse normale. Au-delà du mur rouge de sa Range, c'est trop loin.

Une attaque façon anime suit, plus longue quand la prise est rare. L'animal part en fumée, un **œuf apparaît à sa place** ; chaque craquement monte sa taille d'un cran, puis il explose et l'animal en sort avec sa mutation. Le joueur rentre poser l'animal sur son plot pour gagner de l'argent. Inspiré de la boucle de Snipe For Animals et Throw Food For Animals.

## Documents (à lire avant toute tâche concernée)

| Fichier | Contenu |
|---|---|
| `docs/01-analyse-references.md` | Ce qui marche chez les jeux de référence, chiffres et timings mesurés |
| `docs/02-gdd.md` | Game design complet, boucle, systèmes, tutoriel, périmètre V0 |
| `docs/03-art-bible.md` | Style, palette, éclairage, règles de modélisation, **règles anti-slop** |
| `docs/04-ui-spec.md` | Composants UI, HUD, chaque écran, mouvements |
| `docs/05-bestiaire-economie.md` | Tous les chiffres : zones, animaux, lames, mannequins, tirages, sauvegarde |
| `docs/06-architecture.md` | Arborescence, services, remotes, conventions |
| `docs/07-cinematique-vfx-sfx.md` | Timeline seconde par seconde : jauge, Lancer, Sniper, dés, attaques, mutation, œuf, révélation ; listes VFX/SFX |
| `docs/08-plan-de-construction.md` | Étapes de la V0 avec critères de fin |
| `docs/10-pipeline-pets.md` | **Pets** : qui les fait, quand un pet est fini, quand demander (avant de commencer, préview avant import, avant push), étapes et avancement |
| `docs/14-event-nouvel-an.md` | **Boss du Nouvel An** (2 janv. 2027) : combat, œufs, contrat entre les deux Claude, planning |
| `refs/_analyse/*.jpg` | Captures du jeu de référence (planches horodatées) |

## Règles non négociables

1. **Serveur autoritaire** : argent, stats, tirages, PV, captures, achats sont décidés côté serveur. Le client envoie des intentions et joue le spectacle.
2. **Aucun chiffre de gameplay en dur** : tout vient de `ReplicatedStorage/Config`.
3. **Respecter l'art bible** : palette, polices (FredokaOne / LuckiestGuy), composants UIKit. Aucune UI Roblox par défaut, aucun personnage en Parts primitives.
4. **Chaque action a un retour** : son + tween + particule ou texte.
5. **Boucle visuelle obligatoire** pour tout travail visible : faire une capture (`ropilot_studio_screenshot`), la comparer à la doc et à `refs/_analyse`, lister les écarts, corriger, recommencer. Ne pas annoncer « terminé » sans capture.
6. **Playtester** (`ropilot_test_start_playtest`) après chaque fonctionnalité et vérifier la sortie console : zéro erreur, zéro warning nouveau.
7. **Petites étapes** : une fonctionnalité à la fois, en suivant `docs/08-plan-de-construction.md`. Si une demande sort du périmètre V0, le signaler avant de la faire.
8. Code en Luau `--!strict` quand c'est possible, services `:Init()`/`:Start()`, `task.*` (jamais `wait()`), validation de tous les arguments de Remotes.
9. **Propriété intellectuelle** : lames, animaux, noms et visuels s'inspirent d'archétypes mais ne reproduisent jamais une œuvre existante (nom, silhouette, couleurs signatures). Voir `docs/03-art-bible.md` §4 bis.
10. Si un doc et une demande se contredisent, **demander** avant de choisir.
11. Les textes d'UI écrits dans les docs sont en français pour la lisibilité. Dans le jeu, tous les textes passent par un module `Shared/Strings` avec une version **anglaise par défaut** (la majorité des joueurs Roblox) et une version **française** choisie selon la langue du joueur (`LocalizationService`). Commentaires de code en français.

## Travail à deux

Deux personnes travaillent sur ce dépôt en même temps, chacune avec son Claude Code.

1. **Se mettre à jour** : `git fetch`, puis intégrer `origin/main` avant de commencer une tâche, avant de pousser et avant chaque envoi vers Studio.
2. **Une branche par tâche**, fusionnée dans `main` par une pull request. Pas de commit direct sur `main`, jamais de push forcé sur `main`.
3. **Se répartir les zones** (par exemple l'un les animaux, l'autre l'UI). Avant de toucher à un fichier commun (`Config/`, `Shared/Strings`, `default.project.json`, `CLAUDE.md`), regarder les branches et pull requests ouvertes et dire à l'utilisateur de prévenir l'autre.
4. **Studio** : tester chacun dans sa propre copie de la place. N'envoyer vers la place commune que depuis `main` à jour : un envoi depuis une copie en retard écrase le code de l'autre, et `--all` supprime les scripts absents de cette copie. Si on ne sait pas quelle place est ouverte, demander avant d'envoyer.

## Outils

- **Code** : dans les fichiers du dépôt (VS Code), poussés sur https://github.com/bouhouch-chouaib/slash-for-animals (une branche par tâche, puis pull request vers `main`, voir « Travail à deux »). Ne jamais écrire de script directement dans Studio. **Pas de Rojo** : Claude recopie lui-même le code dans Studio après chaque modification (voir « Envoi du code vers Studio »). Avant chaque commit : `stylua src tests`, `selene src tests`, `lune run tests/run-tests` (voir `docs/06-architecture.md` §7).
- **Ropilot** (MCP) : instances dans Studio, playtests, captures, Blender (modélisation voxel, rig, animations), génération d'images, UI art et textures VFX.
- **Eclipse** (plugin d'animation) : utilisé à la main par Chouaib pour retoucher des animations ; Claude ne le pilote pas.
- Sons : Creator Store Roblox (Audio). Demander les IDs à Chouaib si besoin.

## Envoi du code vers Studio (sans Rojo)

`default.project.json` reste la carte fichiers → Studio (format Rojo : `X.server.luau` = Script, `X.client.luau` = LocalScript, `X.luau` = ModuleScript, dossier avec `init.luau` = le module lui-même). Studio a la vraie version du jeu ; Claude y recopie le dépôt **après chaque modification**, sans rien demander, sauf pour la place commune (voir « Travail à deux », règle 4) :

1. Lancer en arrière-plan (`run_in_background`), **à la racine du dépôt** : `python -m http.server 34873 --bind 127.0.0.1`.
2. `python tools/studio_push.py` (fichiers modifiés depuis le dernier envoi) ou `--all` (tout, et supprime dans Studio les scripts absents du dépôt). Écrit `.studio-push/plan.json`.
3. Lancer `tools/push-to-studio.lua` avec `mcp__Ropilot__ropilot_edit_ctx_run_command` (paramètre `lua`), sans recopier le fichier : `loadstring(game:GetService("HttpService"):GetAsync("http://localhost:34873/tools/push-to-studio.lua", true))()`. Il crée ou met à jour chaque script avec `ScriptEditorService:UpdateSourceAsync` et vérifie que Studio a le même texte. Attendu : `0 échec(s)`.
4. `python tools/studio_push.py --confirm` pour mémoriser l'envoi, puis arrêter le serveur (TaskStop) quand on a fini.

Pièges connus :
- `ropilot_sourcecontrol_commitscript` échoue (« source was not injected ») : ne pas l'utiliser.
- `mcp__Roblox_Studio__execute_luau` (MCP officiel) bloque les requêtes vers le PC : l'envoi passe par Ropilot. Sans Ropilot, rejouer les modifications avec `mcp__Roblox_Studio__multi_edit`.
- Il tourne aussi dans un contexte limité : il ne peut pas lire ni écrire `Lighting.Technology`, par exemple.
- En mode édition, `require` garde en cache l'ancienne version d'un module : faire `require(module:Clone())` pour lancer un module qu'on vient d'envoyer.
- Quand Studio redémarre, son identifiant MCP change : rappeler `list_roblox_studios`. Ropilot se reconnecte seul en ~20 s.
- Dans Studio, écrire `localhost` et jamais `127.0.0.1` : depuis janvier 2027, Studio refuse les adresses en chiffres (« Request to private/reserved IP addresses is not allowed »). Le serveur, lui, garde `--bind 127.0.0.1` : il reste invisible du réseau.
- Si Studio refuse la requête vers localhost, vérifier « Allow HTTP Requests » (Game Settings > Security) ; aujourd'hui l'envoi marche sans.
- Décor : après un changement de `Config/World`, `Config/Biomes` ou du constructeur, reconstruire avec `print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).build())` (même commande Ropilot, après l'envoi).
- `ropilot_test_run_client_lua` / `_server_lua` expirent au bout de 10 s : découper les vérifications longues en plusieurs appels.
- Captures, clics en playtest (`user_mouse_input` avec `instance_path`) et vérifications : MCP officiel Roblox Studio. Si `ropilot_test_start_playtest` plante, lancer le playtest avec `start_stop_play`.
