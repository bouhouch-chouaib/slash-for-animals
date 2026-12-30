# 10 — Démarche pour faire un pet (animal)

À lire avant de toucher à un animal. **Depuis le 15 déc., on travaille par lots avec les outils de `tools/animals/` : la marche à suivre est dans la fiche `11-atelier-animaux.md`.** Ce doc dit **dans quel ordre** on travaille et **quand demander** ; les règles de style restent dans `03-art-bible.md` §1 et §4, les chiffres dans `05-bestiaire-economie.md` §3, le contrat des modèles dans `06-architecture.md`.

## 1. Qui fait quoi

- Nous sommes deux sur le projet. Les pets se partagent **par zone** (14 déc. : Alexandre a fait le Marais et prend les Ruines antiques, Chouaib a fait le Récif et le Volcan, et prend les Cimes célestes le 15 déc. ; ensuite le Château pour Alexandre, le Cosmos, le Japon féodal et le Repaire des pirates pour Chouaib ; le Royaume des bonbons pour Alexandre le 15 déc.), faits **zone par zone** (Prairie, puis Savane, puis Jungle…) et **par lots de 2 à 4 animaux** (deux au maximum à partir de Secret) dans l'ordre des rangs du doc 05 §3.
- Le Poussin (`Chick`, PR #22) est l'animal de référence : on part toujours de lui (code, taille, finition).

## 2. Quand un pet est fini

Un pet est fini quand il a **les cinq** ; on ne commence pas le lot suivant avant que tous ceux du lot le soient :

1. **Son modèle** en briques à tenons (`tools/stud/<zone>_animals.py`), avec ses 4 textures de mutation (Argent, Or, Rubis, Arc-en-ciel).
2. **Son œuf** en petites briques (`tools/stud/<zone>_eggs.py`, kit `tools/stud/egg_kit.py` ; `eggs.py` pour la Prairie) : l'animal roulé en boule, avec son pelage et un ou deux reliefs (oreilles, crête, bois, queue). On doit lire un œuf d'abord, l'espèce ensuite. Coquille creuse, découpée en `Shell` + 9 éclats (nouveaux œufs du 14 déc. 2026 ; ils remplacent ceux de `<zone>_animals.py`).
3. **Sa marche** dans le couloir où les pets apparaissent (au retour, il est porté au-dessus de la tête : pattes droites, il doit tenir debout) : piste `Walk` de `Config/AnimalAnims`.
4. **Sa vie dans la base** du joueur : piste `Idle` de `Config/AnimalAnims`, avec des gestes propres à l'espèce (le Poussin regarde autour, picore, bat des ailes en sautillant).
5. **Les vérifications** passées (§4, étape 8).

## 3. Les trois moments où Claude demande

Claude **s'arrête et demande** à chaque fois, même si l'étape d'avant a été validée :

| Moment | Ce que Claude demande |
|---|---|
| Avant de commencer un lot (ou une zone) | « Je peux prendre <animaux> ? » : l'autre dev est peut-être déjà dessus. Claude regarde d'abord les branches et PR ouvertes (`git ls-remote --heads origin`). |
| Avant d'importer un modèle dans Studio | Claude montre une **préview** du lot (rendu Blender de chaque animal de face, de 3/4, de profil et de dos, son œuf, ses 4 mutations et une pose marquante) et attend l'accord, animal par animal. On corrige autant de fois que demandé. |
| Avant chaque `git push` | Claude montre ce qui part (fichiers, captures) et attend l'accord. **Sauf pour les lots de Chouaib**, voir ci-dessous. |

**Lots de Chouaib : il ne valide que la préview** (décision du 15 déc.). Elle montre alors aussi les moments forts des animations. Après son accord, Claude enchaîne seul : envoi sur Roblox, animations, essai en jeu, `livrer.py … --merge` (push, pull request, fusion), envoi de `main` dans la place, puis il montre le résultat fini. Un défaut vu après coup se corrige dans un nouveau lot. Claude s'arrête quand même et demande si :

- un contrôle échoue, ou la console montre une erreur ou un avertissement nouveau ;
- `main` est en conflit, ou l'autre dev a modifié les mêmes scripts dans la place ;
- le lot change autre chose que des animaux, ou une décision de jeu manque (une rareté pas encore prête, par exemple).

Cette règle ne vaut que pour les sessions ouvertes par Chouaib et pour ses zones. Les lots d'Alexandre gardent les trois moments du tableau.

## 4. Étapes pour un pet

Le détail de chaque étape. Les commandes toutes prêtes (`make`, `preview`, `export`, `A.mount`, `install`, `livrer.py`) font les étapes 3 à 9 pour tout un lot : voir la fiche `11-atelier-animaux.md`.

1. **Se mettre à jour** : `git fetch`, nouvelle branche depuis `origin/main` : `animaux/<zone>-<animal>` (ex. `animaux/prairie-lapin`).
2. **Lire** : la ligne de l'animal (doc 05 §3 : rang, rareté, signe distinctif), doc 03 §4 (proportions chibi, yeux, 4 couleurs max, silhouette, éléments distinctifs selon la rareté) et §4 bis (jamais un personnage ou une mascotte reconnaissable). **Jamais de socle** sous un animal (rocher, perchoir, base) : il tient sur ses propres pattes (15 déc.).
3. **Modéliser** dans `tools/stud/<zone>_animals.py` : une fonction pour l'animal, une pour l'œuf, ses `PIVOTS` (pièces rigides : `Body`, `Head`, `LegFL`/`LegFR`/`LegBL`/`LegBR`, `Tail`, `WingL`/`WingR`, `EarL`/`EarR`, `ArmL`/`ArmR`…), le tout ajouté à `BUILDERS` ; une pièce tenue par une autre que le corps (les oreilles du Lapin, tenues par la tête) va dans `PARENTS`. Une partie **lumineuse** (les fleurs du Cerf des clairières) est une pièce `<Pièce>Glow<Lettre>` d'une seule couleur (`HeadGlowA__petal`) : `rig-animal.lua` la passe en Neon, sans texture, soudée à `<Pièce>`, et elle garde sa couleur sous les mutations ; sa couleur Neon se donne dans `Colors`. Lancer dans le Blender de Ropilot comme l'explique l'en-tête de `tools/stud/animal_kit.py`, puis `finish("<Id>")` (il rend la boîte et la liste des pièces).
4. **Préview → accord du dev des pets** (§3). Pas d'import sans accord.
5. **Textures de mutation** : `variants` puis `skins` (en-tête de `animal_kit.py`). Préview des 4 mutations, même règle. Puis `rainbow_mask` : le calque de l'arc-en-ciel qui coule (doc 03 §2), à envoyer comme image et à ranger avec `tools/stud/rainbow-skins.lua`.
6. **Importer et monter** directement dans la **place commune** « Slash For Animals » (décision du 12 déc. 2026, valable pour tous les pets ; le code, lui, suit la règle 4 de CLAUDE.md) : `ropilot_blender_import` de `<Id>`, `<Id>Egg` et `<Id>Skins`, puis `tools/stud/rig-animal.lua` (boîte de `finish`, `PIVOTS`, `PARENTS`, couleur des éclats par pièce). Résultat : `ReplicatedStorage/Assets/Animals/<Id>` et `Assets/Eggs/<Id>`. L'œuf en briques s'importe à part : collection `<Id>Egg` de `egg_kit.py`, puis `tools/stud/import-eggs.lua` avec la table de `import_table` (ne pas donner `Egg` à `rig-animal.lua`). Ces modèles **vivent dans la place**, pas dans le dépôt : le dépôt garde de quoi les refaire (`<zone>_animals.py`).
7. **Animer** : ajouter `Walk` et `Idle` de l'espèce dans `Config/AnimalAnims` (format expliqué en tête du fichier ; `Stride` réglé pour que les pattes ne glissent pas ; `JoyAt` = moment le plus joyeux d'`Idle`, joué à la révélation). Envoyer le code dans Studio (CLAUDE.md, « Envoi du code vers Studio »).
8. **Vérifier** :
   - `stylua src tests`, `selene src tests`, `lune run tests/run-tests` (dont `AnimalTest`) ;
   - playtest, console sans erreur ni nouveau warning ;
   - captures ou vidéo : l'animal qui **marche dans le couloir**, qui **suit le joueur**, qui **vit dans la base** (`/addanimal <Id> None Normal`, puis une mutation), et sa **capture** jusqu'à l'œuf et la révélation ; comparées au Poussin et à `refs/_analyse`.
   - Montrer le résultat au dev des pets.
9. **Pousser** (après accord, ou directement pour un lot de Chouaib, §3), puis pull request vers `main`. Mettre à jour la ligne « fait » de la zone dans `08-plan-de-construction.md` si besoin.

## 5. Avancement

| Zone | Fait | Reste |
|---|---|---|
| Prairie | Poussin, Lapin, Grenouille, Mouton, Cochon, Renard, Poney, Cerf des clairières | — |
| Savane | Suricate, Phacochère, Zèbre, Autruche, Girafe, Rhinocéros, Éléphant, Lion solaire | — |
| Jungle | Grenouille dard, Toucan, Paresseux, Singe, Tapir, Panthère noire, Tigre, Gorille de jade | — |
| Désert | Gerboise, Fennec, Lézard à collerette, Tortue du désert, Dromadaire, Serpent à sonnette, Chat momie, Scorpion d'ambre | — |
| Toundra | Lemming, Harfang des neiges, Manchot, Bébé phoque, Renne, Ours polaire, Mammouth de givre, Dragon de givre | — |
| Marais | Escargot nénuphar, Castor, Libellule géante, Héron cendré, Alligator, Hippopotame des marais, Saule ancien, Hydre des marais | — |
| Récif | Poisson-clown, Axolotl, Hippocampe, Tortue marine, Poulpe, Raie manta, Requin-marteau, Léviathan de corail | — |
| Volcan | Salamandre de feu, Tatou de basalte, Chauve-souris de cendres, Bélier d'obsidienne, Bernard-l'ermite volcan, Loup des flammes bleues, Phénix, Béhémoth de magma | — |
| Ruines antiques | Mandragore, Golem de mousse, Basilic, Griffon, Chimère, Lionne-dragon de jade, Dévoreuse, Serpent à plumes | — |
| Cimes célestes | Wolpertinger, Alicanto, Dahu, Pégase, Baleine des nuages, Tigre-foudre, Roc des tempêtes, Dragon du zénith | — |
| Royaume d'ombre | Petit squelette, Fantôme en drap, Zombie recousu, Épouvantail-citrouille, Vampire, Dame blanche, Cavalier sans tête, Dragon d'os | — |
| Cosmos | Petit extraterrestre, Chien astronaute, Méduse nébuleuse, Chat-planète, Paon galactique, Mante des comètes, Centaure des constellations, Dévoreur d'étoiles | — |
| Château | Mimique, Éale, Amphisbène, Gargouille, Licorne, Bête du Gévaudan, Mélusine, Tarasque | — |
| Japon féodal | Parapluie hanté, Tanuki tambour, Belette des vents, Scarabée samouraï, Poisson-chat des séismes, Tengu, Araignée-démon, Renarde à neuf queues | — |
| Repaire des pirates | Poisson-globe, Pélican chapardeur, Lutin de cale, Narval bretteur, Morse canonnier, Baudroie des épaves, Charybde, Galion maudit | — |
| Royaume des bonbons | Bonhomme de pain d'épices, Gelée tremblotante, Fée Dragée, Yéti barbe-à-papa, Krampus en sucre d'orge, Manticore acidulée, Maison de pain d'épices, Dragon de sucre filé | — |
| Vallée des dinosaures | Compsognathus des fougères, Pachycéphalosaure géode, Parasaurolophus flûtiste, Stégosaure d'ambre, Ankylosaure de basalte, Ptéranodon d'orage, Spinosaure des marées, Brachiosaure-forêt | — |
| Ville néon | Chat glitch, Gremlin des câbles, Homme-papillon des enseignes, Génie d'enseigne, Raijū, Minotaure de l'arcade, Sphinx-écran, Mécha géant | — |
| Enfer | Diablotin à la guimauve, Feu follet, Kobold des forges, Passeur du Styx, Cauchemar, Cyclope forgeron, Hécatonchire, Cerbère | — |
| Paradis | Angelot, Chaton chérubin, Qilin d'or, Lamassu, Paladin céleste, Roue céleste, Séraphin, Souverain céleste | — |
| Événements météo | Hérisson-glaçon, Yack du blizzard, Pangolin météore, Tamanoir-comète | — |
| Event de Noël | Rouge-gorge à la couronne, Élan-sapin, Oie-cadeau, Écureuil casse-noisette, Tortue boule à neige, Bœuf-carillon ; les 6 œufs aussi (`tools/stud/christmas_eggs.py`) | — |
| Boss du Nouvel An | Porc-épic fusées, Panda disco, Coq de l'aube, Cobra-sablier, Hibou-horloge, Mini-Titan de Minuit ; un seul œuf, l'Œuf 2027 (`tools/stud/new_year_egg.py`) | — |
| Animaux mystère | Caméléon en erreur, Ornithorynque mal assemblé, Cheval de Troie, Cerbère désynchronisé (œuf partagé) | — |
| Boutique (Œuf de lames) | Sanglier-hache, Faucon-sabre, Ours aux mille épées (œuf partagé) | — |
