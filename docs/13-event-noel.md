# 13 — Event de Noël 2026

Feuille de route commune à Chouaib, à Alexandre et à leurs deux Claude. **À lire en entier avant de toucher à l'event.** Écrite le 23 déc. 2026 au soir.

État : **proposition**. Ce qui vient de Chouaib : un event de Noël, à partir du 24 décembre, pour une durée normale sur Roblox, prêt à publier le 24, avec un départ automatique si possible. Tout le reste (contenu, chiffres, noms, répartition) est proposé par Claude et peut changer. L'event sort du périmètre V0 (doc 08) : il est demandé par Chouaib.

## 1. Dates

| | Heure de Paris | UTC | Unix |
|---|---|---|---|
| Début | jeudi 24 déc. 2026, 18 h | 17 h | `1798131600` |
| Fin de la récolte de cadeaux | nuit du dimanche 10 au lundi 11 janv. 2027, 1 h | 11 janv., 0 h | `1799625600` |
| Fermeture de l'échange | 13 janv. 2027, 1 h | 13 janv., 0 h | `1799798400` |

- **Durée** : 17 jours. Les events longs de cette année finissent entre le 31 décembre et le 16 janvier (Dress to Impress 31 déc., BedWars 1er janv., Brookhaven 2 janv., RIVALS 9 janv., Fisch et Fish It 10 janv., Bloxburg 11 janv.), d'après un calendrier de presse, pas les pages officielles.
- **18 h** : la journée du 24 reste libre pour finir, et c'est l'après-midi aux États-Unis.
- **48 h de plus pour échanger** : personne ne perd ses cadeaux parce qu'il a raté le dernier soir.

## 2. Départ automatique

1. Les dates sont dans `Config/Season`. Le serveur compare l'heure (`Workspace:GetServerTimeNow()`) et publie l'attribut `Season` du Workspace (« » ou « Christmas »), comme `WeatherService` le fait déjà pour la météo.
2. Avant l'heure, **rien ne se voit** : ni décor, ni animaux dans l'Index, ni échange. On peut donc publier en avance.
3. Un serveur déjà ouvert garde l'ancienne version : après la publication, il faut **redémarrer les serveurs** une fois. Ensuite tout démarre et s'arrête seul, même en pleine partie.
4. Publié après 18 h, l'event démarre dès le redémarrage.
5. Secours, si on a le temps : une clé `ConfigService` `ChristmasEvent` (`auto`, `on`, `off`) pour couper l'event en ligne sans republier. Sans clé, le code suit les dates.
6. Essai : `/season on`, `/season off`, `/season auto` (créateur et Studio seulement).

## 3. Contenu

Principe : réutiliser ce qui marche. Chaque ligne se coupe sans casser les autres ; on coupe **par le bas**.

| # | Quoi | S'appuie sur | Qui |
|---|---|---|---|
| 1 | **Moteur** : dates, attribut, `/season`, textes, tests | `WeatherService`, `WeatherMath` | Chouaib |
| 2 | **Lobby de Noël** pendant tout l'event : neige, grand sapin, guirlandes, paquets ; musique de Noël | `WeatherDecor`, `Scenery`, `Falls`, `MusicController` | Chouaib |
| 3 | **« Nuit de Noël »** : remplace la neige dans le cycle météo (5 min par heure), ciel de nuit, avec 2 animaux de Noël | `Config/Weather`, `WeatherMath` | code Chouaib, animaux Alexandre |
| 4 | **Cadeaux** : chaque prise en donne ; plus l'animal est rare, plus il en donne | `CaptureService`, `DataService` | Chouaib |
| 5 | **Échange chez Kitsu** (bonnet de Noël) : cadeaux contre baies, Lucky Slash et œuf de Noël | `EggService`, `BerryService`, UIKit | Chouaib |
| 6 | **Œuf de Noël** : 3 animaux exclusifs, gardés pour toujours | `Products.Eggs` (forme), `EggService` | Alexandre |
| 7 | **Badge** de Noël | `Config/Badges`, `BadgeMath` | Chouaib |
| 8 | Traînée de Noël (petits objets, sans lignes) | `Config/Trails` | le premier libre |

Pas pour cette fois : une nouvelle mutation (il faudrait des textures pour tous les animaux), une nouvelle rareté, un nouveau biome, une nouvelle scène d'attaque, la vente de l'œuf en Robux (à décider à part : prix, chances affichées, produits à créer).

### Animaux

Espèces absentes du jeu. Déjà pris : Renne, Manchot, Bonhomme de pain d'épices, Krampus en sucre d'orge, Maison de pain d'épices.

| Id | Nom | Où | Rareté | Idée |
|---|---|---|---|---|
| `WreathRobin` | Rouge-gorge à la couronne | Nuit de Noël, courant | `Weather` | rond, couronne de houx autour du cou |
| `FirMoose` | Élan-sapin | Nuit de Noël, rare | `Weather` | géant, bois en branches de sapin, ampoules allumées |
| `ParcelGoose` | Oie-cadeau | œuf, 70 % | `Exclusive` | corps en paquet, ruban en nœud |
| `NutcrackerSquirrel` | Écureuil casse-noisette | œuf, 25 % | `Exclusive` | uniforme, grande mâchoire, queue en panache |
| `ChimeOx` | Bœuf-carillon | œuf, 5 % | `Exclusive` | massif et féroce, cloches qui sonnent à chaque pas |

Œuf : modèle `Christmas` dans `Assets/Eggs`, partagé par les trois. Fichiers : `tools/stud/christmas_animals.py` et `christmas_eggs.py`. Règles des docs 10 et 11 : blocs à tenons, jamais de socle, pas de robe toute dorée ou rouge.

Ordre : `WreathRobin` et `FirMoose` d'abord (la ligne 3 en dépend), puis l'œuf. S'il manque du temps, l'œuf sort avec les animaux prêts, et ses chances sont refaites pour ceux-là.

## 4. Contrat entre les deux Claude

Ces noms sont fixés pour que chacun avance sans attendre l'autre :

- Saison `Christmas` ; événement météo `Christmas` ; les cinq Id du tableau ; œuf `Christmas`.
- `Season.active(now): boolean` (module pur) et attribut `Season` du Workspace. Personne d'autre ne compare des dates.
- Sauvegarde : une seule clé nouvelle, `Season = { Id = "", Gifts = 0 }`, ajoutée au `Template` et à `Types`. `Reconcile` la crée chez les anciens joueurs. Le nom du store ne change pas.
- Serveur seul maître des cadeaux et de l'échange : le client envoie une intention, le serveur vérifie la date, le solde et la distance.
- `Weather.ById` garde `Christmas` toute l'année, sinon l'Index et la base cassent pour ceux qui ont ces animaux. Seul le **cycle** (`Weather.List`) change avec la saison.
- Avant le début, l'Index ne montre pas les animaux de Noël. Après la fin, il les montre à ceux qui les ont.

| Fichier commun | Qui l'écrit |
|---|---|
| `Config/Animals`, `AnimalAnims`, `AnimalMoves` | Alexandre |
| `Config/Weather`, `WeatherDecor`, `Music`, `Badges`, `Theme`, `Types`, `Template` | Chouaib |
| `Shared/Strings/En` et `Fr` | les deux : noms d'animaux pour Alexandre, le reste pour Chouaib, chacun dans son bloc |

Branches : `event/noel-moteur`, `event/noel-lobby`, `event/noel-echange` (Chouaib), `animaux/noel-nuit`, `animaux/noel-oeuf` (Alexandre). Le moteur est fusionné en premier. Envoi vers la place commune depuis `main` à jour seulement, une personne à la fois : on se prévient avant.

## 5. Pièges à vérifier

- **Deux décors à la fois** : `Scenery` et `LightingController` ne tiennent qu'une météo. La saison doit passer en couche de fond, et la pluie de météores par-dessus, puis revenir à la neige de Noël. C'est la partie la plus risquée du moteur.
- `Scenery` ne repeint que les verts du lobby : les cadeaux et le sapin sont des `Items` à poser hors des passages.
- « Jingle Bells » joue déjà pendant la neige : le garder pour toute la saison et choisir un autre morceau pour la Nuit de Noël.
- Mobile : flocons en permanence, donc moins nombreux que pendant l'événement de neige.
- Tutoriel : aucune annonce de l'event pendant.
- Un `Config` dont la forme change : chercher tous ses lecteurs et **ouvrir tous les menus** avant l'envoi (panne de l'Index du 23 déc.).
- Mesures : l'event change le comportement des joueurs. Passer `Metrics.Version` de `v2` à `v2-noel` au début, et ne pas comparer la v2 seule pendant l'event.
- Père Noël : personnage libre, mais ne copier aucune version de marque.

## 6. Le 24 décembre

| Heure de Paris | Quoi | Qui |
|---|---|---|
| dès que possible | page d'event Roblox (Creator Dashboard > Engagement > Events & Updates), dates du §1, image à part : elle donne le bouton « Notify Me » | Chouaib |
| 12 h | moteur, lobby et Nuit de Noël fusionnés | les deux |
| 15 h | **plus rien de nouveau** : ce qui n'est pas prêt attend une mise à jour | les deux |
| 15 h – 16 h 30 | `main` dans la place, essai complet (liste ci-dessous) | les deux |
| 17 h | publier, puis redémarrer les serveurs | Chouaib |
| 18 h | départ automatique ; regarder un vrai serveur | les deux |

Essai complet :

- [ ] `/season off` : le jeu est exactement celui d'avant.
- [ ] `/season on` en pleine partie, puis `off` : le décor vient et repart, sans reste.
- [ ] Nuit de Noël, puis météores, puis retour au lobby de Noël.
- [ ] Prise en Lancer et en Sniper : cadeaux gagnés, les 2 animaux se capturent.
- [ ] Échange : trop pauvre, juste assez, double clic, sac plein.
- [ ] Quitter et revenir : cadeaux et animaux gardés.
- [ ] Nouveau joueur : tutoriel sans annonce de l'event.
- [ ] Tous les menus ouverts, en français et en anglais, sur téléphone et ordinateur.
- [ ] Heure de fin simulée : récolte fermée, échange ouvert 48 h, puis fermé.
- [ ] `lune run tests/run-tests`, `stylua`, `selene` ; console sans erreur.

## 7. Message pour ouvrir la session d'Alexandre

> On prépare l'event de Noël avec Chouaib, départ le 24 décembre à 18 h. Fais `git fetch`, puis lis `docs/13-event-noel.md` en entier, et `docs/10` et `docs/11` pour les animaux. Tu prends les lignes « Alexandre » : d'abord `WreathRobin` et `FirMoose`, ensuite l'œuf de Noël et ses trois animaux. Respecte les noms du §4 et ne touche pas aux fichiers de Chouaib. Regarde les branches ouvertes, puis montre-moi la préview du premier lot avant tout envoi sur Roblox.
