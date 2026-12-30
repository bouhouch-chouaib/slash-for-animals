# 13 — Event de Noël 2026 : le traîneau

> **En pause du 31 décembre, 20 h, au 2 janvier, midi** : l'event du Nouvel An prend sa place (doc 14). Noël reprend ensuite où il en était.

Feuille de route commune à Chouaib, à Alexandre et à leurs deux Claude. **À lire en entier avant de toucher à l'event.** Version 2, 23 déc. 2026 au soir ; elle remplace la première, faite sans connaître leurs idées.

**Demandé par Chouaib et Alexandre** : le traîneau qui lâche des cadeaux toutes les 15 min dans le lobby et les biomes, qu'on vise ; 6 animaux de Noël dans les cadeaux, ouverts comme des œufs, meilleurs si le cadeau est rare ; une quête de Noël qui montre les animaux, avec des récompenses selon le nombre trouvé et une traînée exclusive à 6 ; des sucres d'orge dans les petits cadeaux, pour une mutation spéciale qui multiplie le revenu par 3 ; le Père Noël à la place du renard pour les quêtes ; une machine inspirée du pôle Nord pour la mutation ; la gauche du lobby, côté ligne du couloir, réaménagée pour tout y mettre ; une courte cinématique très stylée au passage du traîneau, pour ceux qui ne sont pas en train de lancer ; un badge « OG Christmas ».

**Proposé par Claude, à valider** : les dates, la sortie en deux temps, les 6 espèces, tous les chiffres, l'emplacement exact, la météo, le découpage de la cinématique, la répartition.

## 1. Dates

| | Heure de Paris | Unix |
|---|---|---|
| Début | jeudi 24 déc. 2026, 18 h | `1798131600` |
| Deuxième temps | samedi 26 déc. 2026, 18 h | `1798304400` |
| Fin du traîneau | nuit du 10 au 11 janv. 2027, 1 h | `1799625600` |
| Fermeture de la machine et de la quête | 13 janv. 2027, 1 h | `1799798400` |

| 24 décembre | 26 décembre |
|---|---|
| lobby de Noël, traîneau et cinématique, cadeaux, 4 animaux, Père Noël et sa quête, sucres d'orge, machine **visible mais gelée**, badge | les 2 animaux les plus rares, la machine se met en marche, la traînée devient possible |

Pourquoi deux temps : le plus de monde arrive après le 25, et la machine gelée avec « 26 décembre » donne une raison de revenir. Tout part seul aux dates (`Config/Season`, attribut `Season` du Workspace). On publie une fois par temps, avant l'heure, puis on redémarre les serveurs. Avant l'heure, rien ne se voit.

## 2. Le passage du traîneau

- **Toutes les 15 min** (h:00, h:15, h:30, h:45), le même pour tous les serveurs. Les cadeaux restent **3 minutes**.
- Il remplace la météo pendant l'event : plus de météores ; la tempête de neige se lève avec lui, et ses deux animaux passent toujours dans le couloir. Les météores reviennent le 11 janvier.
- **Dans les biomes** : cadeaux sous un parachute, comme des ballons de ravitaillement. Au Sniper, on les vise ; au Lancer, le tir a une chance d'en toucher un. Il y en a dans tous les biomes à la portée du joueur.
- **Dans le lobby** : 3 cadeaux à ramasser à pied, pour que tout le monde en ait, même sans bien viser.
- **À chacun les siens** : ce qu'un joueur prend ne retire rien aux autres. Le serveur tire les cadeaux, retient ceux déjà pris et vérifie chaque prise.
- Le panneau « Events » du mur gauche affiche le compte à rebours du prochain passage.

### Cadeaux

| | Rouge | Or | Étoile |
|---|---|---|---|
| Part des cadeaux | 70 % | 25 % | 5 % |
| Sucres d'orge | 75 % : 3 à 5 | 50 % : 10 à 15 | jamais |
| Animal de Noël | 25 % | 50 % | 100 % |

Un cadeau qui cache un animal s'ouvre comme un œuf (secousses, éclat, animal qui sort), avec les mutations et les tailles habituelles.

**Cadeau de sucres d'orge** (demandé par Chouaib le 24 déc. ; `Gifts.Cut`, `Gifts.Land`, `Gifts.Spill`, `GiftController/Slice` et `Spill`) : pas de cinématique, le joueur garde sa caméra. Il s'élance et **tranche le paquet** ; les deux moitiés tombent, les sucres d'orge jaillissent et rebondissent au sol. **Marcher dessus les ramasse**, une note plus haut à chaque fois, et le compteur monte un par un. Une canne = un sucre d'orge ; les petits bonbons de couleur sont là pour le plaisir. Le serveur a déjà tout donné : partir, lancer ou attendre 22 s ne fait rien perdre. Pris au Sniper ou au Lancer, le cadeau tombe devant le joueur une fois rentré, quand il a posé son animal (40 s au plus) : moins d'une seconde après, il peut le trancher (28 déc. ; avant : près de 3 s, des joueurs croyaient à un lag).

**Couleurs dès la première image** : les cadeaux, les 6 animaux et leurs œufs se chargent avant les autres, puis sont dessinés une fois, minuscules, en bas de l'écran (`Controllers/Warmup`). Sans ça, un modèle récent reste gris une à deux secondes à sa première apparition.

**Fait le 23 déc.** (`Config/Gifts`, `Shared/GiftMath`, `GiftService`, `GiftController`) :

- Places et sortes calculées depuis l'heure du passage : le serveur et les joueurs trouvent les mêmes sans rien s'envoyer. Seul le contenu est tiré par le serveur, au moment de la prise.
- 3 cadeaux dans le lobby, 3 par biome ouvert au joueur. Un cadeau pris est retenu dans `Season.Taken` jusqu'au passage suivant : quitter et revenir ne le redonne pas.
- Sniper : le tir tranche le parachute, le joueur rentre et l'ouvre ; la baie, la chance et la malchance en cours ne sont pas dépensées. Lancer : 35 % de chances d'en décrocher un **en plus** de l'animal.
- La jauge des sucres d'orge est au-dessus de la Range pendant l'event, cachée sur la bande de lancer : « 23 / 60 », le prix de la machine du pôle Nord (`CandyMachine.Cost`). Pleine, elle passe à l'or et brille (24 déc., demande d'Alexandre).
- Essais : `/gift red|gold|star`, `/candy 50`, `/sleigh`.

### Les 6 animaux

Chance de chacun quand le cadeau donne un animal ; avant le 26, les parts des deux derniers vont aux quatre autres.

| Id | Nom | Rouge | Or | Étoile | Revenu × base du biome | Idée |
|---|---|---|---|---|---|---|
| `WreathRobin` | Rouge-gorge à la couronne | 50 | 30 | 5 | 8 | rond, couronne de houx au cou |
| `ParcelGoose` | Oie-cadeau | 30 | 30 | 15 | 12 | corps en paquet, nœud de ruban |
| `NutcrackerSquirrel` | Écureuil casse-noisette | 14 | 22 | 30 | 18 | uniforme, grande mâchoire, queue en panache |
| `SnowglobeTortoise` | Tortue boule à neige | 5 | 13 | 30 | 26 | un petit village sous le dôme de sa carapace |
| `ChimeOx` (26 déc.) | Bœuf-carillon | 0,9 | 4 | 14 | 40 | massif et féroce, cloches à chaque pas |
| `FirMoose` (26 déc.) | Élan-sapin | 0,1 | 1 | 6 | 60 | géant, bois en branches de sapin allumées |

Rareté `Exclusive` (déjà prête), rangée « Noël » dans l'Index, gardés pour toujours. Docs 10 et 11 : blocs à tenons, jamais de socle, pas de robe toute dorée ou rouge.

## 3. La cinématique du traîneau

Environ 7 s, **priorité n° 1 côté image**. Elle doit donner envie d'attendre la suivante.

| Temps | Plan | Son |
|---|---|---|
| 0,0 s | Bandes noires. Le jour tombe d'un coup sur le lobby, les gens et les stands passent en bleu nuit. Derrière l'épaule du joueur, qui lève la tête. | tout se coupe, puis des grelots, très loin |
| 1,2 s | Très longue focale sur la lune : l'attelage passe devant, en ombre chinoise. | grelots plus proches, un souffle |
| 2,4 s | Caméra lancée au ras de l'attelage : rennes au galop, patins qui sèment des étincelles, le Père Noël se retourne vers nous. | galop, vent, la musique monte |
| 3,8 s | Contre-plongée au sol : le traîneau rase le grand sapin et passe au-dessus du joueur. Rafale de neige, la caméra tremble, le sapin s'allume de bas en haut. | passage grave, puis silence d'une demi-seconde |
| 5,0 s | Presque à l'arrêt : le sac s'ouvre, les cadeaux restent suspendus, l'étoile accroche la lumière. Puis tout repart et les parachutes claquent. | tintement seul, puis l'impact |
| 6,2 s | Le traîneau plonge dans le couloir, traînée d'or au-dessus des biomes. La caméra revient dans le dos du joueur. | la musique de Noël reprend |

Règles :

- **Qui la voit** : les joueurs dans le lobby, libres. Pas pendant un lancer, une capture, le retour avec un animal, un menu ouvert, un achat ou le tutoriel : ceux-là ont seulement les grelots et l'annonce en haut de l'écran, et leurs cadeaux les attendent.
- Bouton PASSER dès le début. Déjà vue au passage d'avant : version courte de 3 s (plans 4 et 5), sinon elle lasse toutes les 15 min. La longue revient à la première visite de la journée.
- L'entraînement automatique continue pendant.
- Outils : `Sequencer`, `Stage`, `CameraShake`, `LightingController:SetMood`, partition `SoundCues`. Les rennes sont le Renne de la Toundra, déjà animé. Jugée plan par plan sur planche-contact, avec les images préchauffées.

## 4. Le village de Noël : de chaque côté de la ligne

Disposition revue le 24 déc. à la demande de Chouaib : la machine bien visible, le sapin de l'autre côté du lobby. De gauche à droite :

| x | Quoi |
|---|---|
| −117 | panneau « Events » : compte à rebours du traîneau |
| −86 | stand de vente, **décalé pendant l'event** (sa place normale : −60), avec neige et guirlande |
| −66 | **machine du pôle Nord**, tournée vers la ligne, rien devant ; prise dans la glace jusqu'au 26 |
| −43 | **Père Noël**, à la place de Kitsu, devant un chalet aux couleurs de son panneau |
| 42 | panneau de rappel, avant chaque rendez-vous |
| 60 | Blade Shop, à sa place |
| 77 | coffre gratuit, à droite du Blade Shop toute l'année |
| 88 | **grand sapin**, visible depuis tous les plots ; il s'allume au passage du traîneau |

Un chemin de neige tassée bordé de lampadaires en sucre d'orge relie la ligne de lancement à la machine puis à la vente (`Config/Season`, `Props` et `Path`), jamais un lampadaire entre le lobby et le Père Noël ou la machine. Rien devant la ligne, les plots ni les zones d'interaction. Le reste du lobby est enneigé (décor de la tempête, déjà fait), avec le ciel de jour et **sans brume dans le couloir** : on doit voir les biomes suivants depuis la ligne.

Le stand de vente est déplacé par le serveur pendant l'event, puis remis (`Season.Moves`, `SeasonService`) ; les rochers du mur à cet endroit sont rangés le temps de l'event. Tout le reste est posé chez le joueur, comme le décor météo : la place n'est pas modifiée, et Kitsu revient seul le 13 janvier : pendant l'event, il est rangé sous la carte avec son panneau (`QuestController`).

**Sa voix** : un « Ho ho ho ! » simple quand on lui parle ; un autre, avec réverbération, au hasard toutes les 45 à 110 s (`QuestGiver.Santa.Laugh`, jamais pendant une séquence) ; et dans la cinématique, quand il se retourne vers nous et quand il plonge dans le couloir.

**Panneau de rappel** (24 déc., demande d'Alexandre ; `Config/Reminder`, `ReminderController`, `ReminderService`) : entre la bande de lancement et le Blade Shop, à l'ancienne place du coffre gratuit (caché pendant la jauge et le lancer), il affiche le temps avant le prochain rendez-vous (`SeasonMath.next` : le 24, puis le 26) et ouvre la fenêtre de rappel de Roblox.

- Il n'apparaît que si un event **à venir** est public sur la page du jeu : Roblox refuse un rappel dès que l'event a commencé. Il faut donc un event Roblox pour le 24 **et un autre pour le 26**.
- Récompense : 10 minutes du revenu du joueur, avec un minimum, une fois par rendez-vous (`Reminders` dans la sauvegarde). Roblox ne dit pas au serveur si le rappel est activé : c'est sur l'honneur, donc de l'argent du jeu seulement.
- Posé chez le joueur, la place n'est pas modifiée. Dans Studio, sans event public, un faux event sert aux essais. Essai : `/remind`.

## 5. Le Père Noël et la quête de Noël

- Il reprend tout ce que fait Kitsu : quêtes du jour, coffres, coffre gratuit. Rien ne se perd.
- Son menu a deux onglets, **Quête de Noël** (ouverte d'abord) et **Quêtes du jour**, avec une pastille quand il y a quelque chose à prendre. La page de Noël : les 6 animaux en 3D, en silhouette tant qu'ils ne sont pas trouvés, et la barre des récompenses. Les deux derniers affichent « 26 décembre » avant l'heure. Sous le Père Noël, le temps avant le prochain traîneau.
- Les récompenses se prennent une par une, dans l'ordre, près de lui (`Config/SeasonQuest`, `SeasonQuestService`). Essai : `/found <n>`.
- Ses répliques et les textes qui nomment Kitsu ont une version de Noël : `Clé@Christmas` dans `Strings`.

| Animaux différents trouvés | Récompense |
|---|---|
| 1 | 10 sucres d'orge |
| 2 | 1 Lucky Slash |
| 3 | 20 sucres d'orge |
| 4 | 1 baie Arc-en-ciel |
| 5 | 40 sucres d'orge |
| 6 | **traînée de Noël**, exclusive : étoiles, cadeaux, cloches et sucres d'orge qui tombent derrière le joueur, sans lignes |

La traînée est **gardée pour toujours** : `TrailService` la note dans `TrailsUnlocked` dès que la 6e récompense est prise (`Config/Trails.Seasonal`). Sans bonus : elle se porte pour le style. La popup « NOUVELLE TRAÎNÉE ! » propose de l'équiper, puis elle s'équipe dans la rangée **Noël** de l'Index, toute l'année. Dessin : `tools/ui/trail_sprites.py` (`EVENTS`). Essai : `/trail Christmas`.

- Père Noël en briques, dessiné par nous, sans copier celui d'une marque. **Mêmes pièces et mêmes noms d'articulations que Kitsu**, pour garder tous ses gestes (`Config/QuestGiver`).
- Badge **OG Christmas** : ouvrir un cadeau pendant l'event. Créé le 24 déc. (0 Robux), image de Chouaib dans `tools/ui/badges`.

## 6. La machine du pôle Nord et la mutation « Sucre d'orge »

- La machine : une grosse chaudière de briques rouges et jaunes, tuyaux rayés, cadran, feu derrière sa grille, tapis roulant de chaque côté. **Prise dans la glace jusqu'au 26 à 18 h** (étape 2 de la saison) : son panneau le dit. À l'heure, la glace fond devant ceux qui sont là.
- Tout est dans `Config/CandyMachine` ; menu `UIController/CandyMachine`, contrôleur et scène `CandyController`, serveur `CandyMachineService`.
- On choisit un animal, on paie **60 sucres d'orge** (environ une heure de jeu : 4 passages, 4 cadeaux chacun), le jeu demande confirmation. La ligne montre le revenu d'avant et celui d'après.
- La scène (8 s, un clic la termine dès que le texte est là) : l'animal saute sur le tapis et entre, les sucres d'orge tombent dans la cheminée, la chaudière bondit de plus en plus vite, silence, puis elle éclate de confettis et il jaillit de l'autre côté, rayé, à côté de son nouveau revenu.
- **Revenu × 3, en plus de sa mutation et de sa taille** (`Rolls.CandyMult`). Une seule fois par animal. Il garde sa mutation, son nom et son éclat : un Diamant reste Diamant.
- À l'image : rayures qui coulent sur le corps, par le système de l'Arc-en-ciel (`AnimalRig.flow`, `MutationGlow.Candy`), à la couleur de sa mutation, et un petit sucre d'orge sur sa vignette et son étiquette. Image : `tools/vfx/candy_stripes.py`.
- Le serveur vérifie la date, l'animal, la distance et le solde, puis marque l'animal (`Candy = true`). `PlotMath.animalIncome` est le seul endroit qui multiplie. L'animal reste rayé après l'event.
- Les sucres d'orge ne se vendent pas en Robux.
- Essai : `/season on 1` (gelée), `/season on 2` (dégel), `/candy <n>`.

## 7. Contrat entre les deux Claude

- Saison `Christmas` ; les six Id du §2 ; modèles `GiftRed`, `GiftGold`, `GiftStar`, `Santa`, `Sleigh`, `NorthPoleMachine`, `ChristmasTree`.
- `SeasonMath.at(now, Config/Season)` (module pur) et attributs `Season`, `SeasonStage` (1 ou 2). Personne d'autre ne compare des dates.
- Sauvegarde : `Season = { Id = "", Candy = 0, Found = {}, Claimed = 0, Pass = 0, Taken = {} }` et `Candy` sur un animal. Le nom du store ne change pas.
- Les animaux de Noël restent dans `Animals.ById` toute l'année, sinon l'Index et les bases cassent.

| Qui | Quoi, dans l'ordre |
|---|---|
| **Alexandre** | les 4 premiers animaux ; le Père Noël ; puis `ChimeOx` et `FirMoose` pour le 26. Fichiers : `tools/stud/christmas_animals.py`, `Config/Animals`, `AnimalAnims`, `AnimalMoves`, noms des animaux dans `Strings` |
| **Chouaib** | moteur et dates ; traîneau, cadeaux et **cinématique** ; village ; quête ; puis machine, mutation et traînée pour le 26. Fichiers : tout le reste |

Branches : `event/noel-…` (Chouaib), `animaux/noel-…` (Alexandre). Envoi vers la place depuis `main` à jour, une personne à la fois, en se prévenant.

Si le 24 manque de temps, on coupe dans cet ordre : cadeaux au Lancer (Sniper et lobby restent), version courte de la cinématique, `SnowglobeTortoise` (passe au 26), chalet du Père Noël. **Jamais la cinématique ni la quête.**

## 8. Le 24 décembre

| Heure | Quoi | Qui |
|---|---|---|
| dès que possible | page d'event Roblox (Creator Dashboard > Engagement > Events & Updates), avec les dates du §1 : elle donne le bouton « Notify Me » | Chouaib |
| 15 h | plus rien de nouveau ; `main` dans la place, essai complet | les deux |
| 17 h | publier, puis redémarrer les serveurs | Chouaib |
| 18 h | premier passage du traîneau, à regarder sur un vrai serveur | les deux |

Essai complet :

- [ ] Event éteint (`/season off`) : le jeu est exactement celui d'avant, Kitsu compris.
- [ ] `/season on` en pleine partie, `/sleigh` pour appeler un passage, puis `off` : tout vient et repart.
- [ ] Cinématique : dans le lobby, pendant un lancer, menu ouvert, à l'entraînement, passée au milieu, sur téléphone.
- [ ] Cadeau pris au Sniper, au Lancer, à pied ; deux fois le même ; sac plein ; joueur arrivé en cours de passage.
- [ ] Quête : récompenses prises une seule fois, gardées après avoir quitté.
- [ ] Nouveau joueur : tutoriel sans traîneau ni annonce.
- [ ] Tous les menus ouverts, en français et en anglais, téléphone et ordinateur.
- [ ] Dates simulées : 26 décembre, fin du traîneau, fermeture de la machine.
- [ ] Tests, `stylua`, `selene`, console sans erreur. `Metrics.Version` passe à `v2-noel`.

## 9. Message pour ouvrir la session d'Alexandre

> On prépare l'event de Noël avec Chouaib, départ le 24 décembre à 18 h. Fais `git fetch` et intègre `origin/main`, puis lis `docs/13-event-noel.md` en entier (version 2, le traîneau), et `docs/10` et `docs/11` pour les animaux. Tu prends la ligne « Alexandre » du §7 : d'abord les 4 premiers animaux, ensuite le Père Noël, avec les mêmes articulations que Kitsu. Respecte les noms du §7 et ne touche pas aux fichiers de Chouaib. Montre-moi la préview du premier lot avant tout envoi sur Roblox.
