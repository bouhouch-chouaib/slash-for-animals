# Audit stratégique et technique : Cleave for Animals

22 décembre 2026. Audit en lecture seule : aucun fichier du jeu n'a été modifié.

**Comment lire les preuves**

- **[Code]** : constaté dans le dépôt, avec le fichier.
- **[Simulé]** : calculé avec les vrais fichiers `Config`, à partir de profils de joueurs que j'ai supposés.
- **[Hypothèse]** : plausible, mais seule une mesure ou un test en jeu peut trancher.
- **[Externe]** : doc Roblox ou site tiers. Les chiffres de sites tiers sont des instantanés non garantis.

**Ce que je n'ai pas pu vérifier** : le ressenti sur un vrai téléphone, les FPS, la mémoire, le temps de chargement réel, la latence, les visuels de la publicité, la page du jeu, le D1/D7 et le réglage « joueurs max » de la place publiée. La place ouverte dans Studio était une place vide, pas le jeu.

---

## 1. Verdict général

**Le jeu n'est pas prêt pour 500 à 1 000 CCU, et le budget publicitaire ne peut pas y mener.** La réalisation est nettement au-dessus de la structure de jeu.

1. **Le tutoriel est bon, la suite est vide.** En 2 minutes environ, le joueur capture, pose, s'entraîne et achète une lame. Ensuite, un joueur moyen attend 4 à 5 minutes de plus avant le premier nouveau biome, sans objectif affiché en permanence.
2. **La session moyenne (4 min 24 s) finit avant la première vraie récompense de progression.** La Savane arrive vers 5 min pour un expert, 6,4 min pour un joueur moyen, 9 min sur mobile et 15 min pour un débutant [Simulé].
3. **Capturer ne fait pas avancer.** L'action amusante ne donne aucune Range. Hors quêtes et achats, seul le mannequin, passif, ouvre les biomes. Un joueur qui préfère capturer est puni : c'est le défaut structurel principal.
4. **Le jeu est trop proche de Snipe For Animals.** Mêmes seuils de Range sur les cinq premiers paliers, mêmes 8 places de départ, même coffre gratuit, même système de traînées. L'original affichait environ 209 000 joueurs [Externe]. Il faut une raison de jouer à celui-ci.
5. **Le studio est aveugle.** Aucun appel à `AnalyticsService` dans tout `src` [Code]. Personne ne peut dire aujourd'hui où les joueurs partent, moi compris.

**Le calcul qui cadre tout** (CCU moyen = sessions par jour × minutes par session ÷ 1 440) :

| Objectif | Sessions/jour à 4,4 min | à 8 min | à 15 min |
|---|---:|---:|---:|
| 500 CCU | 163 600 | 90 000 | 48 000 |
| 1 000 CCU | 327 300 | 180 000 | 96 000 |

À 0,161 $ par partie, acheter 500 CCU avec des sessions de 4,4 min coûterait environ 26 000 $ par jour. De plus, l'engagement des joueurs venus de la publicité est **exclu** du classement « Recommended for You » [Externe, [FAQ Discovery](https://create.roblox.com/docs/discovery-faq)]. La publicité sert donc de laboratoire, pas de moteur.

## 2. Notes par composante

| Composante | Note | Raison |
|---|---:|---|
| Premières 60 secondes | 7/10 | Guidage clair, première prise garantie. Cinématique non passable |
| Minutes 2 à 6 | 3/10 | Pas d'objectif permanent, grosse attente, prises qui se ressemblent |
| Boucle principale | 4/10 | Spectacle fort, peu de décisions, capture et progression séparées |
| Progression et économie | 5/10 | Cohérente à long terme, trop lente au début, punit le débutant |
| Combat, effets, son | 8/10 | Vraie force du jeu (sur la base du code, pas d'une séance récente) |
| Mobile | 5/10 | Interface adaptée, mais boutons trop petits ; performances non mesurées |
| Rétention longue | 6/10 | Quêtes, cadeaux du jour, hors ligne, Index : déjà beaucoup |
| Social | 3/10 | Classements et annonces, presque rien à faire ensemble |
| Originalité | 3/10 | Structure et chiffres très proches de Snipe |
| Mesure | 0/10 | Aucun événement |
| Architecture du code | 8/10 | Serveur autoritaire, config centralisée, tests |
| Monétisation | 6/10 | Complète, mais l'offre de départ arrive trop tôt |

## 3. Les 10 problèmes majeurs

| # | Problème | Preuve | Priorité | Effort | Confiance |
|---|---|---|---|---|---|
| 1 | Aucune mesure des abandons | Zéro appel `AnalyticsService` [Code] | P0 | 1 j | Certaine |
| 2 | La capture ne rapporte aucune Range | `TrainingService.strike` est la source normale ; `CaptureService.Capture` n'en donne pas [Code] | P0 | 1 à 2 j | Élevée |
| 3 | Aucun objectif permanent après le tutoriel | Le prochain biome n'apparaît que dans `TrainingHud`, donc pendant l'entraînement [Code] | P0 | 1 à 2 j | Élevée |
| 4 | Premier biome trop loin | Savane à 750, mannequin 1 à +1 par coup, mannequin 2 à 1 500 $ [Code + Simulé] | P0 | 0,5 j | Élevée |
| 5 | Cinématique imposée au tutoriel | Pas de SKIP si `InTutorial()` (`CinematicController`) [Code] | P0 | 0,5 j | Moyenne |
| 6 | Prises sans valeur ressentie | 37 à 47 % des prises des 15 premières minutes valent moins de 10 % du revenu, sauf expert (15 %) et débutant (35 %) [Simulé] | P1 | 2 j | Moyenne |
| 7 | La 2ᵉ lame ne change presque rien | Dé 1–6 → 2–6 et `LuckExponent = 0.25` [Code] | P1 | 0,5 j | Élevée |
| 8 | Ressemblance avec Snipe | Seuils 750 / 3K / 15K / 50K / 200K identiques | P1 | Continu | Élevée |
| 9 | Boutons trop petits sur téléphone | SKIP ≈ 20 px de haut, réglages ≈ 32 px sur un écran 844×390 [Code, calculé] | P1 | 0,5 j | Élevée |
| 10 | Offre à 49 Robux dès la 3ᵉ prise | `Products.Moments.Starter.Caught = 3` : juste après le tutoriel [Code] | P1 | 5 min | Moyenne |

**À contrôler tout de suite, sans code** : le jeu a 6 bases (`World.Hub.PlotCount = 6`). Si la place publiée accepte plus de 6 joueurs, le 7ᵉ n'a pas de base et seul un `warn` le signale (`PlotService`, ligne 211). Il ne pourrait ni poser d'animal ni s'entraîner. Vérifiez « Max Players = 6 ».

## 4. Causes probables des 4 min 24 s

Les données sont cohérentes entre elles : 139 parties × 4,4 min ≈ 10,3 h. Mais une moyenne est tirée vers le haut par quelques longues sessions. **Le joueur médian est probablement resté moins longtemps** [Hypothèse].

| Cause | Poids estimé | Nature |
|---|---|---|
| Creux entre la fin du tutoriel (1 min 15 à 2 min) et la Savane (5 à 15 min) | Fort | Simulé |
| Capture répétée sans progression ni choix | Fort | Code, ressenti à tester |
| Joueurs perdus au chargement ou avant la première prise | **Inconnu** | À mesurer |
| Promesse de la publicité différente du jeu | **Inconnu** | Visuels non vus |
| Joueurs ayant déjà Snipe comme alternative | Moyen | Hypothèse |
| Ralentissements sur téléphone | **Inconnu** | À mesurer |

Les trois « inconnu » expliquent pourquoi la mesure passe en premier. Si 40 % des joueurs partent avant 60 s, le chargement et l'accueil passent devant l'équilibrage.

### A. Les 60 premières secondes, vues par un enfant sur téléphone

| Temps (joueur moyen) | Ce qui se passe | Jugement |
|---|---|---|
| 0 s | Il apparaît devant sa base, face au canyon. « CATCH YOUR FIRST ANIMAL! », flèches au sol | Clair |
| ~2 à 6 s | Il marche environ 50 studs | Bon |
| ~6 à 9 s | Scène de préparation (2 s), puis jauge | Un écran de trop pour un premier essai |
| ~11 à 26 s | Rouleaux, vol, impact, œuf, révélation | Beau, mais ~15 s sans rien décider ni pouvoir passer |
| ~26 s | Poussin doré géant : +4,5 $/s | Très bonne récompense |
| ~32 s | Animal posé, l'argent monte | Bon |
| ~38 à 55 s | Mannequin, entraînement jusqu'à 10 Range, départ, 2ᵉ lame | Trois apprentissages en 20 s : dense |
| 60 s | Direction le deuxième lancer, en Sniper | Bon rythme |

Ces temps partent du moment où le joueur **contrôle** son personnage. Le chargement s'ajoute et n'est pas mesuré.

**Réponses directes.** Le but est compris en moins de 5 s si le hub est affiché. La première action et la première récompense sont bonnes. **Ce tutoriel n'est pas à refaire.** Il faut le raccourcir (SKIP après la première révélation) et surtout soigner ce qui suit.

**Après 60 s**, le joueur sait quoi faire. **Après 2 min**, plus personne ne le lui dit.

## 5. Simulations détaillées

**Méthode** : 200 parties par profil, médianes, vrais fichiers `Config`. Sans Robux, coffre, quêtes ni événements. Le tutoriel est chronométré étape par étape. Les médianes de colonnes différentes ne viennent pas forcément de la même partie. La Range affichée est celle du début de l'action en cours.

| Profil supposé | Durée d'une prise | Jauge | Bulles cliquées | Comportement |
|---|---:|---|---:|---|
| Débutant peu efficace | 48 s | 4–18 | 10 % | Séances de 60 s, achète les lames d'abord |
| Joueur moyen | 34 s | 11–20 | 60 % | Séances de 3 min |
| Expert | 28 s | 17–20 | 100 % | Séances de 5 min |
| Mobile | 40 s | 9–19 | 35 % | Séances de 2 min |

### Joueur moyen

| Temps | Puissance (Range) | Argent | Épée | Animaux obtenus | Prochain objectif |
|---|---:|---:|---|---:|---|
| 30 s | 0 | 15 $ | Canif | 1 (en main) | Poser l'animal |
| 1 min | 11 | 87 $ | Couteau de chasse | 1 | 2ᵉ capture |
| 2 min | 11 | 570 $ | Couteau de chasse | 2 | Mannequin 2 (1 500 $), non affiché |
| 3 min | 11 | 1 380 $ | Couteau de chasse | 4 | Mannequin 2 |
| 5 min | 367 | 3 289 $ | Couteau de chasse | 6 | Savane (750) |
| 10 min | 755 | 11 463 $ | Lame 4 | 12 | Mannequin 3 (25 000 $) |
| 15 min | 755 | 53 371 $ | Lame 4 | 20 | Jungle (3 000) |
| 30 min | 3 006 | 337 K$ | Lame 6 | 40 | Mannequin 5, puis Désert |
| 1 h | 15 030 | 71,5 M$ | Lame 9 | 81 | Toundra |

### Débutant peu efficace

| Temps | Puissance (Range) | Argent | Épée | Animaux obtenus | Prochain objectif |
|---|---:|---:|---|---:|---|
| 30 s | 0 | 15 $ | Canif | 0 | 1re capture |
| 1 min | 11 | 102 $ | Canif | 1 | Couteau de chasse (50 $) |
| 2 min | 11 | 455 $ | Couteau de chasse | 2 | Mannequin 2, non affiché |
| 3 min | 11 | 928 $ | Couteau de chasse | 3 | Mannequin 2 ou lame 3 (2 000 $) |
| 5 min | **11** | 1 187 $ | Couteau de chasse | 5 | Le même |
| 10 min | 283 | 9 203 $ | Lame 3 | 10 | Lame 4 (10 000 $), Savane |
| 15 min | 732 | 13 390 $ | Lame 4 | 14 | Savane |
| 30 min | 750 | 57 411 $ | Lame 4 | 32 | Jungle |
| 1 h | 750 | 280 K$ | Lame 6 | 69 | Jungle (atteinte vers 90 min) |

### Expert

| Temps | Puissance (Range) | Argent | Épée | Animaux obtenus | Prochain objectif |
|---|---:|---:|---|---:|---|
| 30 s | 0 | 27 $ | Canif | 1 | Mannequin 1 |
| 1 min | 11 | 111 $ | Couteau de chasse | 1 | 2ᵉ capture |
| 2 min | 137 | 809 $ | Couteau de chasse | 2 | Mannequin 2 |
| 3 min | 303 | 1 294 $ | Couteau de chasse | 2 | Mannequin 2 |
| 5 min | 746 | 1 473 $ | Couteau de chasse | 3 | Savane |
| 10 min | 1 726 | 58 646 $ | Lame 4 | 8 | Jungle |
| 15 min | 3 255 | 448 K$ | Lame 5 | 12 | Mannequin 5 |
| 30 min | 24 915 | 54,4 M$ | Lame 8 | 18 | Toundra |
| 1 h | 212 173 | 20,5 Md$ | Lame 11 | 29 | Biome 7 |

### Mobile

| Temps | Puissance (Range) | Argent | Épée | Animaux obtenus | Prochain objectif |
|---|---:|---:|---|---:|---|
| 30 s | 0 | 15 $ | Canif | 1 (en main) | Poser l'animal |
| 1 min | 11 | 70 $ | Couteau de chasse | 1 | 2ᵉ capture |
| 2 min | 11 | 507 $ | Couteau de chasse | 2 | Mannequin 2, non affiché |
| 3 min | 11 | 1 092 $ | Couteau de chasse | 3 | Mannequin 2 |
| 5 min | 173 | 1 724 $ | Couteau de chasse | 6 | Savane |
| 10 min | 753 | 7 509 $ | Lame 3 | 9 | Lame 4 |
| 15 min | 753 | 18 655 $ | Lame 4 | 16 | Mannequin 3 |
| 30 min | 753 | 117 K$ | Lame 5 | 39 | Jungle |
| 1 h | 3 004 | 2,73 M$ | Lame 7 | 78 | Désert |

### Ce que ces chiffres montrent

| Mesure sur 15 min | Débutant | Moyen | Expert | Mobile |
|---|---:|---:|---:|---:|
| Savane atteinte | 15,4 min | 6,4 min | 5,1 min | 8,9 min |
| Jungle atteinte | 90 min | 27,9 min | 12,5 min | 42,2 min |
| Plus long trou sans achat ni biome | 6 min 11 | 3 min 27 | 3 min 51 | 4 min 19 |
| Prises valant moins de 10 % du revenu | 35 % | 47 % | 15 % | 37 % |

- **Mur n° 1 : 0 → 750 Range.** Le mannequin 1 donne environ 2,2 Range/s, donc près de 5 min 30 d'entraînement sans série ni bulle.
- **Mur n° 2 : Savane → Jungle.** 21 min pour un joueur moyen, 33 sur mobile. Avec les quêtes et les événements, le simulateur du projet donne plutôt 13 min pour un joueur normal.
- **Trop de monnaie sans usage.** À 5 min, le joueur moyen a 3 289 $ et sa seule dépense utile suivante est loin.
- **Le débutant est puni d'aimer capturer.** À 5 min il a toujours 11 de Range. Rien ne lui dit que ses captures ne l'avancent pas.
- **La jauge ne change rien au début.** Sous 250 de Range environ, on reste dans le premier secteur de porte : bien viser ne change pas les espèces accessibles. Seul l'exceptionnel compte.
- **Raretés.** L'espèce la plus rare d'un biome est à 1 sur 600 : bon rêve lointain, invisible dans une première session. La première prise Or et Grande est si forte que les suivantes déçoivent.

**Limites** : ces profils sont des hypothèses, pas des joueurs observés. Le classement des problèmes est solide, les minutes exactes ne le sont pas.

## 6. Analyse de la boucle, du mobile et de la rétention

### C. « Est-ce assez amusant pour 15 minutes ? » Non, pas aujourd'hui

- **Actif ou passif ?** Dans un Lancer, le joueur décide environ 2 s (la jauge) pour 15 à 17 s de spectacle. L'entraînement est automatique, avec une bulle à cliquer toutes les 7 s.
- **Répétition.** 12 à 20 prises en 15 min, avec les mêmes étapes.
- **Compétence.** La jauge exceptionnelle double la chance, mais avec l'exposant 0,25 cela ne donne qu'environ ×1,19 sur les tirages. Le joueur habile ne le sentira pas.
- **Le Sniper est la meilleure mécanique** : on choisit sa cible parmi de vrais animaux. C'est là que se trouve l'identité du jeu.

**Changement structurel recommandé : l'Élan de chasse.** Chaque capture donne de la Range, davantage si la jauge est bien arrêtée. L'entraînement reste le moyen le plus rapide par seconde, mais chasser fait toujours avancer. Un seul système à ajouter, et il relie les deux moitiés du jeu.

### D. Mobile et performances

**Constaté dans le code**

- Bon : `StreamingService` envoie le hub puis les biomes un par un, `Preloader`, encoches gérées, aide à la visée tactile de 80 px, mouvements réduits en partie respectés.
- SKIP ≈ 20 px de haut et réglages ≈ 32 px sur un téléphone 844×390. Visez 44 px au minimum.
- Aucun écran de chargement personnalisé trouvé (`ReplicatedFirst` n'est pas utilisé). Le lobby peut attendre jusqu'à 15 s (`Loading.LobbySeconds`).
- `AnimalAnims.luau` compte 86 069 lignes. Coût mémoire et temps de chargement à mesurer.
- Aucun réglage de qualité des effets trouvé pour les appareils faibles.

**À tester sur un téléphone d'entrée de gamme** : temps jusqu'au premier contrôle, FPS pendant l'explosion et avec 6 bases pleines, mémoire après 15 min, lisibilité, appui sur la jauge avec 150 ms de latence.

Je ne recommande **aucune optimisation à l'aveugle**. Mesurez d'abord avec le tableau de performances Roblox et le MicroProfiler.

### E. Rétention

Le jeu a déjà : 4 quêtes par jour, cadeaux sur 7 jours, coffre gratuit, météo 5 min sur 30, animaux mystère, 3 classements, Index, traînées, revenu hors ligne. **N'en ajoutez pas d'autre maintenant** : ils n'aident pas un joueur qui part à 4 min.

| Horizon | À garder ou ajouter | Pourquoi |
|---|---|---|
| Session | Objectif permanent + Élan de chasse | Corrige le creux des minutes 2 à 6 |
| Lendemain | « Demain : un ŒUF » montré avant 10 min | Le cadeau du jour 2 existe déjà mais n'est pas assez annoncé |
| Semaine | Index et traînées, mieux visibles | Objectif long déjà construit |
| Social (P2) | Bonus d'équipe quand un ami est dans le serveur | La co-présence compte dans le classement Roblox |
| Plus tard (P3) | Renaissance | Inutile tant que presque personne n'atteint le Marais |

Un jour manqué remet les cadeaux au jour 1. C'est punitif : tolérez au moins un jour raté (`Daily.MissedAllowed`, aujourd'hui 0).

### F. Concurrence

| Jeu | Fait relevé | Leçon |
|---|---|---|
| Snipe For Animals | ~209 K joueurs, 95,5 % d'avis positifs, créé le 14 nov. 2026 ([Bloxodes](https://bloxodes.com/stats/games/snipe-for-animals-10776692342)) | Mises à jour très fréquentes : impossible de le battre sur le contenu |
| Snipe, économie | Seuils 750 / 3K / 15K ([guide](https://allthings.how/snipe-for-animals-starter-guide-savanna-to-desert/)) | Seuils identiques aux nôtres |
| Snipe, mannequins | +10 pour 15 K$, +25 pour 250 K$ (même guide ; relevés contradictoires selon les pages) | **Nous donnons +3 pour 25 K$ et +5 pour 200 K$** : mêmes murs, progression apparemment plus lente |
| Jump for Animals | Pic à 375 K, puis environ 70 joueurs ; session moyenne de 9,5 min ([RoTrends](https://www.rotrends.com/game/10690360998/Jump-for-Animals), date incertaine) | Un clone du genre peut monter puis disparaître en quelques mois |

La cadence de coups de Snipe n'a pas été mesurée : la comparaison des gains par coup est indicative.

**Conclusion stratégique.** Roblox réduit l'exposition des jeux trop semblables à un autre [Externe]. Votre différence crédible est la **lame et son attaque façon anime** : aucune autre partie du jeu n'est aussi distinctive. Miniature, titre, première prise et progression des lames doivent toutes vendre cela.

Je n'ai pas trouvé de données fiables sur les jeux de lancer et les simulateurs de puissance comparables. Je ne donne donc aucun chiffre pour eux.

### Votre tableau de rythme idéal

| Votre cible | Aujourd'hui (moyen) | Mon avis |
|---|---|---|
| 0–5 s : comprendre | Oui, hors chargement | Garder |
| 5–15 s : premier lancer | ~10 s | Atteint |
| 15–30 s : premier animal | ~26 s | Atteint |
| 30–60 s : amélioration importante | Mannequin à 38 s, lame à 55 s | Atteint, mais l'effet n'est **pas ressenti** |
| 1–2 min : nouvelle épée | 55 s | Atteint |
| 2–3 min : récompense intéressante | Mannequin 2 vers 2 min 40 | Faible : **trou réel** |
| 3–5 min : objectif intermédiaire | Rien d'affiché | **Manqué** |
| 5–8 min : nouvelle zone | 6,4 min (mobile 8,9 ; débutant 15,4) | Trop tard : visez **4 à 5 min**, avant la session moyenne |
| 8–12 min : objectif majeur | Rien | À créer : première prise de Savane rare |
| 12–15 min : nouvelle perspective | Jungle à 28 min | Visez **10 à 13 min** |

Votre tableau est bon jusqu'à 2 min et trop lent ensuite. Le jeu respecte déjà la partie facile et rate exactement la partie qui compte.

## 7. Modifications précises

| # | Modification | Priorité | Effort | Confiance | Mesure de réussite |
|---|---|---|---|---|---|
| M1 | Entonnoir de 14 étapes et survie par minute | P0 | 1 j | Certaine | Données visibles sous 24 h |
| M2 | Vérifier Max Players = 6 | P0 | 5 min | Certaine | Zéro avertissement « Aucun plot libre » |
| M3 | Objectif permanent en haut de l'écran : une ligne, une barre, un appui qui guide | P0 | 1 à 2 j | Élevée | Survie à 5 min |
| M4 | Élan de chasse : 15 s de gain du mannequin par capture, ×2 si jauge exceptionnelle | P0 | 1 à 2 j | Élevée | Délai d'arrivée en Savane, survie à 8 min |
| M5 | Savane à 500, mannequins 2 à 5 plus forts | P0 | 0,5 j | Élevée | % de nouveaux en Savane avant 6 min |
| M6 | SKIP au tutoriel dès la 2ᵉ capture, et SKIP à 44 px minimum | P0 | 0,5 j | Moyenne | Passage de l'étape 9 à l'étape 11 |
| M7 | Fête d'arrivée en Savane : bandeau, son, aperçu des 8 animaux | P1 | 1 j | Moyenne | Survie dans les 3 min suivantes |
| M8 | Offre de départ repoussée après la Savane | P1 | 0,5 j | Moyenne | Survie à 3 min, achat par joueur |
| M9 | 2ᵉ lame ressentie : dé 3–6 et phrase « + de chance » avec avant/après | P1 | 1 j | Moyenne | Achat de la 3ᵉ lame |
| M10 | Animaux en double : barre de collection par espèce au lieu d'une prise « vide » | P2 | 2 à 3 j | Moyenne | Prises par session |
| M11 | Un jour raté toléré dans la série de cadeaux | P2 | 5 min | Moyenne | D7 |

M5 revient sur votre choix du 17 décembre de ralentir le jeu. Je le recommande parce que ce ralentissement place le premier biome après la session moyenne.

**Effet simulé de M4 + M5**

| Profil | Savane avant → après | Jungle avant → après |
|---|---|---|
| Débutant | 15,4 → **7,3 min** | 90 → **18,3 min** |
| Moyen | 6,4 → **4,6 min** | 27,9 → **10,7 min** |
| Expert | 5,1 → **4,0 min** | 12,5 → **8,4 min** |
| Mobile | 8,9 → **5,3 min** | 42,2 → **12,7 min** |

Ce tableau ne prouve pas que les joueurs resteront. Il prouve seulement que la récompense arrivera plus tôt. À 1 h, le joueur moyen serait au Marais et non au Désert : les biomes suivants seront consommés plus vite, à surveiller. Le doublement en cas de jauge exceptionnelle n'est pas inclus dans la simulation.

**Baisser le seuil seul ne suffit pas** : à 400, le débutant arrive encore en Savane à 11,4 min. C'est l'Élan de chasse qui l'aide vraiment.

**Sauvegardes** : aucune migration nécessaire. Range, argent et achats sont conservés ; un joueur entre 500 et 749 de Range débloque simplement la Savane.

## 8. Fichiers et fonctions concernés

| Modification | Fichiers et fonctions |
|---|---|
| M1 | Nouveau `Services/MetricsService` ; `TutorialService.advance` et `finish` ; `CaptureService.Captured` ; `PlotService:Place` ; `BladeService` (achat) ; `TrainingService.buyDummy` et `strike` ; `DataService` (chargement) |
| M2 | Réglages de la place ; `Config/World` (`PlotCount`), `PlotService/init.luau:211` |
| M3 | Nouveau `Shared/GoalMath` (pur, testé) ; `HudController` ; repères de `GroundMarksController` ; `Shared/Strings` (EN et FR) |
| M4 | `Config/Launch` (nouveau bloc `Momentum`) ; abonnement à `CaptureService.Captured` ; `Shared/TrainingMath` ; retour visuel dans `CatchController` |
| M5 | `Config/Zones.luau:26` ; `Config/Dummies.luau:23-26` ; `docs/05` ; tests d'économie |
| M6 | `CinematicController/init.luau:288` ; `Config/Cinematic.luau:40` |
| M7 | `TrainingController/TrainingHud` (barre atteinte), `AmbientController`, `UIController/Unlocks` |
| M8 | `Config/Products.luau:128` ; condition côté `MonetizationService` ; `UIController/Offers.starter` |
| M9 | `Config/Rolls.luau:16` (`DiceFaces` : 3–6 est aujourd'hui le dé arc-en-ciel, réservé aux lames chères ; créer un type à part), `Config/Blades.luau:39` ; `UIController/BladeShop` |
| M11 | `Config/Daily.luau:18` (`MissedAllowed` de 0 à 1 : un jour raté ne casse plus la série) |

## 9. Valeurs actuelles → recommandées

| Valeur | Fichier | Actuelle | Recommandée | Statut |
|---|---|---:|---:|---|
| Range de la Savane | `Zones` | 750 | **500** | Simulé |
| Range de la Jungle | `Zones` | 3 000 | 3 000 | À garder |
| Mannequin 2, gain | `Dummies` | 2 | **3** | Simulé |
| Mannequin 3, gain | `Dummies` | 3 | **6** | Simulé |
| Mannequin 4, gain | `Dummies` | 5 | **10** | Simulé |
| Mannequin 5, gain | `Dummies` | 8 | **14** | Simulé |
| Mannequin 6, gain | `Dummies` | 15 | **20** | Non simulé (évite un palier à +1) |
| Mannequin 2, prix | `Dummies` | 1 500 $ | 1 500 $ | 900 $ testé : gain négligeable |
| Range par capture | `Launch` | 0 | **15 s du mannequin** | Simulé |
| Range si exceptionnel | `Launch` | 0 | **30 s du mannequin** | À tester |
| Hauteur de SKIP (design) | `Cinematic` | 44 | **96** (≈ 45 px au téléphone) | Calculé |
| Offre de départ | `Products` | 3ᵉ prise | **Savane atteinte et 8 min de jeu** | À tester |
| Dé de la 2ᵉ lame | `Blades` | 2–6 | **3–6** | À simuler avant |
| Exposant de chance | `Rolls` | 0,25 | 0,25 | Ne pas toucher : effet énorme sur les lames chères |

## 10. À supprimer, simplifier, ajouter

**Supprimer ou couper pour les nouveaux** : l'offre Robux avant la Savane ; la scène de préparation (2 s) pendant les 3 premiers lancers.

**Simplifier** : un seul message d'objectif à la fois ; pas de panneau de cadeau dans les 20 s après le tutoriel, mais après la Savane.

**Ajouter** : objectif permanent, Élan de chasse, fête d'arrivée dans un biome, mesures. Rien d'autre pendant 14 jours.

**Ne pas faire maintenant** : renaissance, échanges, clans, passe de combat, nouveaux biomes, nouvelles lames, nouvelles mutations. Vous avez 20 biomes et la session moyenne s'arrête avant le deuxième.

## 11. Plan analytics

**État (22 déc.)** : codé (`MetricsService`, `Config/Metrics`). Différences avec le plan ci-dessous : 12 étapes d'accueil, celles par lesquelles tout le monde passe ; le mannequin 2 et la Savane sont des événements à part (`SecondDummyAt`, `SavannaAt`), car leur ordre varie. L'arrivée sur la bande est mesurée à l'ouverture de la jauge. L'appareil n'est pas envoyé : Roblox sait déjà filtrer par plateforme. Pas encore codés : valeur des prises, cinématiques passées, économie.

**Règles Roblox** [Externe, [événements](https://create.roblox.com/docs/production/analytics/event-types)] : envoi depuis le serveur, jeu publié seulement, 10 entonnoirs au plus, 3 champs personnalisés, 120 + 20 × CCU requêtes par minute, graphiques sous 24 h environ.

### Entonnoir d'accueil (`LogOnboardingFunnelStepEvent`, nouveaux joueurs seulement)

| Étape | Nom | Déclencheur serveur |
|---:|---|---|
| 1 | DataLoaded | Sauvegarde chargée, joueur neuf |
| 2 | HasControl | Le client signale que le joueur peut bouger |
| 3 | ReachedStrip | Arrivée sur la bande de lancer |
| 4 | FirstGauge | Première jauge validée |
| 5 | FirstCatch | `CaptureService.Captured` |
| 6 | FirstPlace | `PlotService:Place` réussi |
| 7 | FirstDummy | Mannequin 1 acheté |
| 8 | FirstTraining | 10 de Range atteints |
| 9 | FirstBlade | Couteau de chasse acheté |
| 10 | SecondCatch | 2ᵉ capture |
| 11 | TutorialDone | `TutorialService.finish` |
| 12 | FirstFreeCatch | 1re capture sans guidage |
| 13 | SecondDummy | Mannequin 2 acheté |
| 14 | ReachedSavanna | Seuil franchi |

Les étapes sont à usage unique et une étape sautée valide les précédentes : l'ordre doit suivre exactement `Config/Tutorial`.

### Survie (`LogFunnelStepEvent`, entonnoir « FirstSession »)

Étapes à 0 s, 15 s, 30 s, 1, 2, 3, 5, 10, 15 et 30 min, comptées depuis `HasControl`. Une boucle serveur suffit. Le tableau Roblox « First Session Retention » servira de contrôle.

### Premier départ (`LogFunnelStepEvent`, entonnoir « FirstSteps »)

Ajouté le 27 déc. (version `v5-debut`, publiée sous le nom `v6-biomes` si les trois biomes enchaînés partent avec) : 17 % des téléphones Android n'ouvraient pas la première jauge. Étapes : `Arrived`, `TextShown`, `FirstTouch`, `FirstStep`, `LineReached`, `GaugeOpened` (`Metrics.FirstSteps`). Le client annonce les deux du milieu, le serveur voit le reste. Un joueur qui marche sans avoir vu la consigne reste compté à `Arrived`. L'événement `TextShownAt` donne le temps d'attente avant la consigne.

### Arrivée (`LogFunnelStepEvent`, entonnoir « Arrival »)

Ajouté le 28 déc. (version `v10-chargement`). Relevé du 28 déc. : 49 téléphones Android sur 359 n'ont jamais vu la consigne, contre 1 appareil iOS sur 81, et presque personne ne part une fois qu'elle est affichée. `Arrived` ne disait pas pourquoi : les vieilles versions de l'appli Roblox se disent connectées sans attendre la fin du chargement ([`Player.Presence`](https://create.roblox.com/docs/reference/engine/classes/Player)). Étapes : `Joined` (vu par le serveur), `ClientStarted` (premier script chez lui, donc jeu chargé), `ControllersReady`, `TextShown` (`Metrics.Arrival`). Une perte entre les deux premières = l'écran de chargement ; après = notre démarrage. L'événement `ClientStartedAt` donne le temps de chargement.

### Champs et événements complémentaires

- **Champs** : version (`v1`, `v2`), appareil (tactile, clavier, manette), tranche de chargement (`<5 s`, `5–10`, `10–20`, `>20`).
- **Événements** : `CatchSkipped`, `CatchValueShare`, `TrainingSeconds`, `LoadSeconds`, `LeaveState` (ce que faisait le joueur en partant).
- **Économie** : argent gagné et dépensé par source, regroupé par minute pour respecter la limite.

`LeaveState` est le plus précieux : il dit si le joueur est parti pendant une cinématique, un entraînement ou sans rien faire.

## 12. Feuille de route de 14 jours

| Jours | Travail | Sortie |
|---|---|---|
| 1 | M1, M2 ; vérification sur le jeu publié | Mesure en ligne |
| 2–3 | **Aucun changement de jeu.** Relevé de base ; 5 enfants filmés sur téléphone, avec accord des parents, sans aide | Point d'abandon réel |
| 4–5 | M3 | Objectif permanent |
| 6–7 | M4 et M5, tests et simulateur | Version v2 |
| 8 | M6 et M8, publication | v2 en ligne |
| 9–11 | Mesure ; correction du plus gros abandon seulement | Comparaison v1/v2 |
| 12 | M7 | Fête d'arrivée en Savane |
| 13 | 3 miniatures centrées sur la lame et l'attaque | Test de CTR |
| 14 | Décision : continuer, corriger ou repositionner | Bilan écrit |

**Si le relevé montre plus de 30 % de pertes avant la première capture**, repoussez M4 et M5 et traitez d'abord le chargement et l'accueil. Ce seuil de 30 % est mon choix, pas une norme Roblox.

## 13. Protocole de mesure

1. **Une version à la fois.** Notez l'heure de chaque publication, gardez publicité et ciblage identiques.
2. **Comparez des nouveaux joueurs**, mêmes jours de semaine si possible. Le mois de décembre est atypique (vacances).
3. **Attendez assez de monde.** 139 parties ne suffisent pas : un D1 mesuré à 15 % sur 139 joueurs peut valoir de 9 à 21 %.

| Changement à détecter | Nouveaux joueurs par version |
|---|---:|
| Survie à 3 min de 50 % à 60 % | ~385 |
| D1 de 15 % à 20 % | ~900 |

Calcul : 95 % de confiance, 80 % de puissance. À 0,161 $ la partie, 385 joueurs coûtent environ 62 $ par version et 900 environ 145 $. **Gardez donc le budget actuel** et jugez d'abord la survie à 3 et 5 min.

| Mesure | Aujourd'hui | Cible à 14 jours | Arrêter ou revoir si |
|---|---:|---:|---|
| Session moyenne | 4 min 24 | 6 à 7 min | Moins de 5 min |
| 1re capture réussie | Inconnu | > 85 % | < 70 % |
| Savane avant 6 min | ≈ profils rapides seulement | > 35 % des nouveaux | < 20 % |
| D1 | Inconnu | Établir la base, puis 15 % | Pas de hausse après v2 |
| CTR | 1,6 % | 2 % | Pas de hausse après 3 miniatures |

Ces cibles sont mes propositions. Vos 8 min puis 15 min sont ambitieuses pour deux semaines : Jump for Animals est relevé à 9,5 min.

## 14. Demain matin : les cinq premiers changements

| Ordre | Changement | Pourquoi à cette place |
|---:|---|---|
| **1** | **Mesurer** (entonnoir, survie, état au départ) et vérifier Max Players = 6 | Sans cela, les quatre suivants sont des paris. Un jour de travail |
| **2** | **Objectif permanent à l'écran** | Traite le premier vide, juste après le tutoriel, sans toucher à l'équilibre |
| **3** | **Élan de chasse** | Seul changement qui corrige la boucle elle-même : l'action amusante fait enfin progresser |
| **4** | **Savane à 500 et mannequins renforcés** | Place la première grande récompense vers 4 min 30, près de la session moyenne actuelle |
| **5** | **SKIP dès la 2ᵉ capture, bouton à 44 px, offre Robux après la Savane** | Retire les frictions les moins chères à retirer |

Pour atteindre 1 000 CCU, il faudra ensuite se différencier de Snipe. Mais tant que les joueurs partent avant le deuxième biome, une meilleure miniature ne ferait qu'amener plus de monde dans la même fuite.

**Je n'accélérerais la publicité qu'après** une session moyenne au-dessus de 8 min et un D1 mesuré d'au moins 15 %.

## 15. Version `v4-oeuf` (26 déc. 2026)

D1 mesuré : **4,95 %** (repère du genre : 8 à 15 %). Deux changements publiés ensemble : l'œuf du lendemain et la Range gagnée à chaque prise (doc 02 §14 bis). À publier **après** avoir relevé les mesures de `v3-noel`, les 29 et 30 décembre.

Ce qu'on regarde ensuite : D1, survie à 5 et 15 min, et l'événement `TomorrowEggHatched` (combien de joueurs sont revenus ouvrir leur œuf, et combien de temps après). Les deux changements ne pourront pas être séparés dans les courbes générales ; `TomorrowEggHatched` ne mesure que l'œuf.

## 16. Version `v7-flamme` (28 déc. 2026)

Deux changements : la deuxième prise du tutoriel sort toujours Arc-en-ciel, et la flamme du jour remplace le calendrier de sept jours et l'œuf du lendemain (doc 02 §14). Les remarques plus haut sur `Daily.MissedAllowed` ne valent plus : un jour raté fait perdre 2 jours, jamais tout.

Ce qu'on regarde : D1 et D7, la part des joueurs qui passent de la 2ᵉ à la 3ᵉ prise, `TomorrowEggHatched` (l'œuf du jour a été ouvert, combien de temps après) et `FlameDay` (à quel jour en est la flamme).

## 17. Version `v8-latence` (28 déc. 2026)

Des joueurs décrivaient un délai à chaque appui. La jauge s'arrête maintenant à la valeur vue (avant, une erreur de 0,08 s sur le trajet faisait passer de 25 à 20,6), un animal se pose sans attendre le serveur, et un cadeau s'ouvre en moins d'une seconde.

Ce qu'on regarde : la part des joueurs qui passent de `GaugeStopped` à la 2ᵉ puis à la 3ᵉ prise, et la survie à 5 min. Plus d'arrêts EXCEPTIONNELS sont attendus : le joueur obtient ce qu'il vise.
