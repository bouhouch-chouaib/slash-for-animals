# 14 — Event du Nouvel An 2027 : le boss

Feuille de route commune à Chouaib, à Alexandre et à leurs deux Claude. **À lire en entier avant de toucher à l'event.** Version 1, 29 déc. 2026. Rien n'est encore codé.

**Décidé par Chouaib et Alexandre** : un combat de boss à la souls, sorti le **samedi 2 janvier 2027**. On entre par un portail ; cinématique ; un homme refuse que l'année passe ; il lance deux vagues de monstres, puis attaque lui-même et propulse les joueurs avec sa machine électrique ; à sa mort, deuxième cinématique, un œuf spécial et exclusif pour chacun, et un badge. Une lame plus avancée fait plus de dégâts. Une attaque pas esquivée étourdit. Plus on participe, plus l'œuf est puissant, dans la limite de l'économie du joueur. Frapper en maintenant ou en cliquant. Trois gros œufs par jour. Ouvert dès la fin du tutoriel. Un animal du boss garanti au bout d'un certain nombre de victoires.

**Proposé par Claude, à valider ou à régler en jouant** : tous les chiffres, l'horaire, les trois attaques, le score, les 10 victoires, le nom du boss. Les points qui attendent une réponse sont au §10.

## 1. Dates

| | Heure de Paris | Unix |
|---|---|---|
| Portail fermé, avec compte à rebours (si prêt) | jeudi 31 déc. 2026, 18 h | `1798736400` |
| Ouverture | samedi 2 janv. 2027, 18 h | `1798909200` |
| Fin, en même temps que le traîneau | nuit du 10 au 11 janv. 2027, 1 h | `1799625600` |

Tout part et s'arrête seul à l'heure. On publie avant, puis on redémarre les serveurs. Avant l'heure, rien ne se voit.

**L'horaire** : le portail s'ouvre à **h:07, h:22, h:37 et h:52**, le même pour tous les serveurs. Le traîneau passe à h:00, h:15, h:30 et h:45 et reste 3 minutes : ils ne se croisent pas.

## 2. Le déroulé

| Étape | Durée visée | Au plus | Ce qui se passe |
|---|---|---|---|
| Portail | 45 s | 45 s | Annonce, compte à rebours, on entre à pied. Un joueur en plein lancer n'est pas dérangé |
| Cinématique d'arrivée | 6 s | 6 s | Il branche sa machine, l'horloge se bloque à 23:59. À passer dès la 2ᵉ fois |
| Vague 1 | 30 s | 45 s | Petits monstres : on apprend à frapper et à rouler |
| Vague 2 | 40 s | 60 s | Plus nombreux, avec des costauds |
| Le boss | 1 min 30 | 2 min 30 | Trois attaques, et des moments où il est sonné |
| Cinématique de fin | 8 s | 8 s | La machine explose, minuit sonne, feux d'artifice « 2027 ! » |
| Score et œuf | | | Retour devant sa base, œuf en main |

Au plus 5 min 15 en tout : fini avant le traîneau suivant.

- **Un combat par serveur**, tous ensemble (6 joueurs au plus). Il se joue aussi seul.
- **Retardataires** : on peut entrer pendant les vagues, plus après.
- **Vague trop longue** : au bout du temps, les monstres restants disparaissent et on passe à la suite.
- **Temps écoulé contre le boss** : il s'en va en riant. Petit œuf quand même, mais ni victoire ni badge.
- **Quitter** : un bouton ramène au lobby à tout moment. On garde l'œuf de son score si le boss tombe pendant qu'on est encore sur le serveur.
- **On ne meurt pas.** Pas de barre de vie pour le joueur.

## 3. Se battre

| | Valeur de départ |
|---|---|
| Frapper | maintenir, ou cliquer : 2 coups par seconde **au plus** dans les deux cas |
| Portée | 9 studs devant soi |
| Roulade | 14 studs ; intouchable 0,35 s ; de nouveau prête 1 s après |
| Touché | propulsé en arrière, étourdi 1,5 s, puis protégé 1,5 s |

- Cliquer très vite ne frappe pas plus vite : sinon un auto-clicker gagne.
- Touches : clic pour frapper, **Q** pour rouler ; deux gros boutons à droite sur téléphone. Ni Maj (verrouillage de la souris) ni clic droit (caméra) : Roblox s'en sert déjà. Manette : à prévoir.
- **Dégâts** : `10 × 1,07^(rang de la lame − 1)`. Les 25 lames vont de 10 à environ 50. L'écart reste petit exprès : sans ça, un ancien tuerait tout et les autres n'auraient rien à frapper.

### Les points de vie

Comptés en **coups de la lame moyenne** des joueurs présents, au début de l'étape. S'il part un joueur, sa part de vie part avec lui.

| | Vie, en coups | Nombre |
|---|---|---|
| Petit monstre | 4 | 4 par joueur à chaque vague |
| Costaud | 12 | 1 par joueur, vague 2 (2 au moins) |
| Le boss | 110 par joueur | 1 |

### Les monstres

Trois **animaux du jeu, électrisés** : yeux allumés, petits éclairs, teinte bleutée. Leurs modèles et leurs animations existent déjà. Ils foncent sur le joueur le plus proche et s'annoncent par une pause de 0,8 s. À leur mort, l'électricité s'échappe et l'animal, libéré, s'enfuit.

### Les attaques du boss

Une toutes les 4,5 s environ. Chacune se lit **au sol** avant de partir.

| Id | Attaque | Annonce | Comment l'éviter |
|---|---|---|---|
| `Beam` | Un rayon balaie l'arène | 1 s | Rouler au travers |
| `Shock` | Un anneau part de la machine et s'étend | 0,9 s | Rouler quand il arrive |
| `Bolts` | Des éclairs tombent, un cercle sous chaque joueur | 1,2 s | Sortir du cercle |

- Après chaque `Shock`, la machine **surchauffe** 4 s : il ne bouge plus et prend **2 fois plus de dégâts**. C'est là qu'on tape fort.
- Jamais deux attaques qui s'empilent sans issue.

## 4. Le score et l'œuf

Score sur 100, personnel :

- **60 pour les coups** : `60 × min(1, coups réussis / 100)`, monstres et boss confondus. On compte les coups, pas les dégâts : une petite lame donne le même score.
- **40 pour les esquives** : `40 × part des attaques du boss évitées × min(1, coups réussis / 30)`. Rester dans un coin ne rapporte rien.

Un seul modèle d'œuf, exclusif : l'**Œuf 2027**. Son contenu et son aura changent avec le score.

| Id | Score | Part du revenu de la base visée | Plafond |
|---|---|---|---|
| `YearBronze` | 10 | 3 % | taille Large, mutation Or |
| `YearSilver` | 40 | 8 % | taille Huge, mutation Rubis |
| `YearGold` | 70 | 15 % | taille Massive, mutation Arc-en-ciel |
| `YearMidnight` | 90 | 25 % | taille Massive, mutation Arc-en-ciel, et 5 % de chance d'avoir l'animal du boss |

- **La limite de l'éco** est celle des œufs de la flamme : `Quests.Eggs[…].Worth` et `QuestMath.lift`, donnés par `QuestService:Grant`. L'animal est tiré dans le dernier biome du joueur, et sa taille et sa mutation montent jusqu'à la part voulue, sans dépasser le plafond. Pour comparer, la flamme donne 20 à 40 %, une fois par jour.
- **Trois gros œufs par jour** (Argent et plus), jour UTC comme les quêtes. Ensuite, toujours un Bronze. Le compteur est affiché au portail : « Gros œufs : 2 / 3 ».
- **L'animal du boss est garanti à la 10ᵉ victoire**, s'il n'est pas encore sorti. Toutes les victoires comptent, même après les trois gros œufs. L'event dure 9 jours : quelqu'un qui vient trois ou quatre jours peut l'avoir.
- **L'animal du boss** : rareté `Exclusive`, revenu 60 × la base du biome, comme `FirMoose`. Gardé pour toujours, sa place dans l'Index.
- **Badge** à la première victoire, avec un score de 10 au moins.
- Rien n'est vendu en Robux dans cet event.

## 5. Le boss

Nom de travail : **Professeur Minuit** (`ProfessorMidnight`). Un inventeur vexé qui refuse que 2026 se termine. Il pilote une machine d'horloger bricolée : cadran bloqué à 23:59, bobines, câbles, aiguilles géantes.

- **C'est la machine qu'on frappe, jamais lui.** Il est assis dans la cabine. À la fin elle explose et il s'enfuit, noirci et vexé, sans être blessé. Roblox a déjà refusé deux fois notre classification : on ne montre pas un humain qui prend des coups de lame.
- **Doc 03, à relire** : jamais de rouge au moment d'un coup, aucune forme liquide. Électricité bleue et blanche, éclats dorés, boulons. Les zones au sol sont **orange**, puis blanches quand elles frappent.
- **Rien de copié** (doc 03 §4 bis) : pas de savant connu, ni sa coiffure, ni sa tenue, ni sa machine.
- Silhouette lisible de loin, 18 à 22 studs de haut. Animations à prévoir : repos, `Beam`, `Shock`, `Bolts`, surchauffe, coup reçu, fin.

## 6. L'arène

- Ronde, 90 studs de diamètre, sol plat et dégagé : le décor reste autour. Une grande horloge au-dessus sert de chrono.
- Loin de la carte, dans la même place (pas de téléportation vers une autre place). Le jeu charge la carte par morceaux : l'arène ne part que chez ceux qui entrent, et **personne n'y est posé avant qu'elle soit chargée chez lui**.
- Des murs invisibles, et un retour au centre si quelqu'un tombe.
- Le portail est dans le lobby, visible de l'arrivée, hors du chemin de la ligne de lancement et du village de Noël. Place exacte à montrer en capture.

## 7. Le lag : la règle la plus importante

Le 28 décembre, la jauge donnait une autre valeur que celle vue par le joueur, à cause du trajet. Dans un combat d'esquive, ce serait pire. Donc :

1. **Le serveur annonce chaque attaque à l'avance** : sorte, graine, heure de départ (`Workspace:GetServerTimeNow()`). Le client et le serveur calculent les mêmes zones avec le même module pur, `Shared/BossMath`.
2. **Le client juge s'il est touché**, avec ce que le joueur voit, et joue la réaction tout de suite.
3. **Le serveur vérifie que c'est crédible** : il garde les dernières positions et les roulades de chacun. Si le client dit « évité » alors que le joueur était en plein milieu de la zone, sans roulade, pendant toute la marge, c'est touché. La marge est dans la config.
4. **Les coups** : le client les envoie, le serveur vérifie la distance et la cadence, et calcule seul les dégâts. L'effet et le son partent dès l'appui.
5. **Le score, l'œuf, le badge et les compteurs** sont décidés par le serveur seul, et l'œuf est enregistré avant d'être montré.

Un tricheur peut gagner un peu sur ses esquives. C'est accepté : au pire, trois œufs par jour limités par son économie.

## 8. Contrat entre les deux Claude

**Noms** : saison du boss `NewYear` ; œufs `YearBronze`, `YearSilver`, `YearGold`, `YearMidnight` ; attaques `Beam`, `Shock`, `Bolts` ; modèles `ProfessorMidnight`, `MidnightMachine`, `NewYearPortal`, `NewYearArena`, `NewYearEgg` dans `ReplicatedStorage/Assets/NewYear`. L'Id de l'animal du boss est à choisir par celui qui le modélise, avant la première sauvegarde : il ne changera plus.

**Sauvegarde** : une nouvelle clé, `Boss = { Day = 0, Big = 0, Wins = 0, Pet = false }`. Ne pas toucher à `Season` : elle ne garde qu'un seul event à la fois, et Noël s'en sert jusqu'au 13 janvier. Pour la même raison, les dates du boss vont dans `Config/Boss`, pas dans `Season.List`. Le nom du store ne change pas.

**Remotes** : `BossEnter`, `BossLeave`, `BossSwing`, `BossRoll`, `BossTouched` (client vers serveur) ; `BossState`, `BossAttack`, `BossResult` (serveur vers client).

| Qui | Quoi, dans l'ordre | Fichiers |
|---|---|---|
| **Alexandre** | le combat avec un cube à la place du boss ; vagues ; score, œufs, badge ; écrans du combat ; essais avec du lag | `Config/Boss`, `Shared/BossMath`, `BossService`, `BossController/`, `Tests/BossTest`, les quatre œufs dans `Config/Quests` |
| **Chouaib** | look du boss ; machine et animations ; arène ; portail ; Œuf 2027 et animal du boss ; les deux cinématiques ; sons | `tools/`, `Assets/NewYear`, `Config/BossScene`, `Config/Animals`, constructeur de l'arène |

Fichiers communs (`Shared/Strings`, `Shared/Net`, `Config/Badges`, `Config/Metrics`, `DataService/Template`, `Shared/Types`) : prévenir l'autre avant.

Branches : `event/boss-…` (Alexandre), `event/boss-visuel-…` (Chouaib). Le combat marche avec un cube tant que le modèle n'est pas là, et prend le vrai dès qu'il existe dans `Assets/NewYear`. Envoi vers la place depuis `main` à jour, une personne à la fois.

## 9. Le planning

| Jour | Alexandre | Chouaib | On passe à la suite si… |
|---|---|---|---|
| **Mar. 29** | plan validé | dessin du boss validé à deux | le look du boss est choisi |
| **Mer. 30** | frapper, rouler, étourdir, `Shock` et `Bolts` contre un cube | machine et boss | **c'est amusant avec le cube.** Sinon on change le combat, pas les visuels |
| **Jeu. 31** | `Beam`, vagues, score, œufs, badge | animations, arène, portail | un combat entier se joue du portail à l'œuf |
| **Ven. 1ᵉʳ** | assemblage, puis essai à plusieurs | cinématiques, œuf, animal | l'essai du dessous passe |
| **Sam. 2** | corrections le matin ; 15 h, plus rien de nouveau ; 17 h, publier et redémarrer les serveurs | pareil | 18 h, premier combat regardé sur un vrai serveur |

**Si on est en retard**, on coupe dans cet ordre : portail du 31, vague 2, décor autour de l'arène, cinématique d'arrivée réduite à 3 s, `Beam`. **Jamais l'esquive, ni les essais avec du lag.** Si l'essai du vendredi ne passe pas, on sort le dimanche 3 plutôt que buggé le samedi.

Essai complet :

- [ ] Event éteint : le jeu est exactement celui d'avant.
- [ ] Seul, à deux et à six ; première lame à côté d'une lame du Paradis.
- [ ] 150 et 300 ms de retard simulé : une roulade réussie à l'écran n'est **jamais** comptée touchée.
- [ ] Téléphone : les deux boutons, l'image fluide, l'arène chargée avant d'arriver.
- [ ] Entrer en portant un animal, menu ouvert, à l'entraînement, juste avant un lancer.
- [ ] Quitter, se déconnecter, ou réinitialiser son personnage à chaque étape.
- [ ] Sans rien faire : score sous 10, pas d'œuf, pas de badge.
- [ ] 4ᵉ combat du jour : Bronze. Changement de jour en plein combat. 10ᵉ victoire : l'animal du boss, une seule fois.
- [ ] Revenu d'un débutant et d'un joueur du Paradis avant et après un `YearMidnight` : dans les parts du §4.
- [ ] Nouveau joueur : ni portail ni annonce pendant le tutoriel.
- [ ] Français et anglais.
- [ ] Tests, `stylua`, `selene`, console sans erreur. `Metrics.Version` change.

**Mesures** : entrées, vague atteinte, victoires, score, temps du combat, appareil. On saura si les gens reviennent en faire un deuxième.

Commandes d'essai prévues : `/boss` (ouvre le portail), `/boss 2` (vague 2), `/boss fight` (le boss), `/boss win`, `/boss reset` (compteurs).

## 10. Ce qui reste à trancher

**Décidé le 29 déc.** : la répartition du §8 (Alexandre le combat, Chouaib le visuel).

Encore ouvert ; rien de tout ça ne bloque le combat avec le cube :

1. Le **look et le nom** du boss (§5) : avant de modéliser, donc au plus tôt. « Professeur Minuit » n'est qu'un nom de travail.
2. L'**animal du boss** : lequel ? Idée : un hibou-horloge, cadran sur le ventre, aiguilles dans les ailes. Son Id doit être fixé avant la première sauvegarde.
3. Le **badge** : c'est Chouaib qui le crée sur Roblox, avant le 2 janvier. Nom proposé : « Happy New Year 2027 ». Sans lui, `Asset = 0` et il n'est pas donné.
