# Slash For Animals — instructions pour Claude

Jeu Roblox de capture d'animaux. Le joueur entraîne sa **Range** : son perso slashe un mannequin tout seul (coups selon sa lame, gains qui montent avec la durée, bulle x2 à cliquer), arrête une jauge 0–25 sur la plateforme, puis capture dans un couloir-canyon (biome selon la distance), de deux façons :
- **Lancer** : il jette sa lame, qui frappe un animal au hasard, avec parfois un REBOND ;
- **Sniper** : il saute, et avant l'atterrissage un ralenti de 7 s en 1re personne lui fait choisir sa proie.

Une attaque façon anime suit, plus longue quand la prise est rare. La mutation se révèle sur l'animal et un **œuf sort de l'animal**. Le joueur rentre poser l'animal sur son plot pour gagner de l'argent. Inspiré de la boucle de Snipe For Animals et Throw Food For Animals.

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

## Outils

- **Code** : dans les fichiers du dépôt (VS Code), synchronisés vers Studio par **Rojo**, poussés sur https://github.com/bouhouch-chouaib/slash-for-animals (`main`). Ne jamais écrire de script directement dans Studio. Avant chaque commit : `stylua src tests`, `selene src tests`, `lune run tests/run-tests` (voir `docs/06-architecture.md` §7).
- **Ropilot** (MCP) : instances dans Studio, playtests, captures, Blender (modélisation voxel, rig, animations), génération d'images, UI art et textures VFX.
- **Eclipse** (plugin d'animation) : utilisé à la main par Chouaib pour retoucher des animations ; Claude ne le pilote pas.
- Sons : Creator Store Roblox (Audio). Demander les IDs à Chouaib si besoin.
