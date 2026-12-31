# 14 — Event du Nouvel An 2027 : le boss

Feuille de route commune à Chouaib, à Alexandre et à leurs deux Claude. **À lire en entier avant de toucher à l'event.** Version 2, 29 déc. 2026 au soir : le look est choisi et les modèles existent (§5 et §6). Une première version du combat est codée, contre un géant provisoire (§5, « Le combat aujourd'hui »).

**Décidé par Chouaib et Alexandre** : un combat de boss à la souls, ouvert du **31 décembre 2026, 20 h, au 2 janvier 2027, midi** (dates changées par Chouaib le 30 déc.). On entre par un portail ; cinématique ; un homme refuse que l'année passe ; il lance deux vagues de monstres, puis attaque lui-même et propulse les joueurs avec sa machine électrique ; à sa mort, deuxième cinématique, un œuf spécial et exclusif pour chacun, et un badge. Une lame plus avancée fait plus de dégâts. Une attaque pas esquivée étourdit. Plus on participe, plus l'œuf est puissant, dans la limite de l'économie du joueur. Frapper en maintenant ou en cliquant. Trois gros œufs par jour. Ouvert dès la fin du tutoriel. Un animal du boss garanti au bout d'un certain nombre de victoires.

**Proposé par Claude, à valider ou à régler en jouant** : tous les chiffres, l'horaire, les trois attaques, le score, les 10 victoires, le nom du boss, et la façon dont le titan porte les attaques (§5). Les points qui attendent une réponse sont au §10.

## 1. Dates

Dates choisies par Chouaib le 30 décembre ; elles remplacent celles du premier plan (2 au 10 janvier). **Noël est en pause pendant tout l'event**, puis reprend où il en était.

| | Heure de Paris | Unix |
|---|---|---|
| Début : portail, quêtes 2027, lobby de fête ; le traîneau, la machine et le Père Noël s'arrêtent | jeudi 31 déc. 2026, 20 h | `1798743600` |
| Minuit : grand feu d'artifice « 2027 » au-dessus du lobby | vendredi 1ᵉʳ janv. 2027, 0 h | `1798758000` |
| Fin ; Noël reprend jusqu'à sa propre fin | samedi 2 janv. 2027, 12 h | `1798887600` |

Tout part et s'arrête seul à l'heure (`Config/Boss`, `Config/Season` « NewYear »). On publie avant le 31 à 20 h, puis on redémarre les serveurs. Avant l'heure, rien ne se voit. Une récompense de quête gagnée et oubliée est donnée au retour du joueur.

**L'horaire** : le portail s'ouvre **toutes les 10 minutes** (h:00, h:10…), le même pour tous les serveurs, et reste ouvert 45 s.
**Ce qui est codé** : `BossService/Schedule` ouvre le portail à ces heures et publie les attributs `BossNextAt` et `BossOpenUntil` du Workspace ; `BossController/Portal` dessine le portail chez chaque joueur.
- **Dans le lobby** : à gauche, à la place de la machine du pôle Nord, face aux bases (`Config/Boss.Portal` : `X`, `Z`, `Yaw`). Au-dessus : le nom, « Ouvre dans 2:41 » ou « ENTRE VITE ! 0:38 », et les gros œufs du jour.
- **Annonces** à tous, 60 s avant puis à l'ouverture. Pendant une scène, elles attendent ; trop tard, elles se perdent.
- **Pendant le tutoriel** : ni portail, ni annonce.
- **Secours sans republier** : clé `BossMode` (Creator Hub > Configs), `on`, `off` ou `auto`. `off` n'ouvre plus rien, un combat commencé se finit.
- **Le portail** : une horloge de 27 studs qu'on traverse, cadran à chiffres romains, aiguilles à l'heure du compte à rebours, deux mortiers à fusées (`ReplicatedStorage/Assets/NewYear/NewYearPortal`, fait par `tools/sculpt/lobby.py`). Fermé : cadran sombre. À l'ouverture, les aiguilles filent à minuit, le voile s'allume et les fusées partent (`Config/Fireworks.Opening`).

## 2. Le déroulé

| Étape | Durée visée | Au plus | Ce qui se passe |
|---|---|---|---|
| Portail | 45 s | 45 s | Annonce, compte à rebours, on entre à pied. Un joueur en plein lancer n'est pas dérangé |
| Cinématique d'arrivée | 6 s | 6 s | Le professeur, à pied, bloque l'horloge à 23:59. À passer dès la 2ᵉ fois |
| Vague 1 | 30 s | 45 s | Petits monstres : on apprend à frapper et à rouler |
| Vague 2 | 40 s | 60 s | Plus nombreux, avec des costauds |
| Il monte dans le titan | 8 s | 8 s | Le professeur parle et frappe le sol, le titan sort du vide derrière l'arène, le professeur entre dans l'œil de verre de son front, les yeux s'allument. À passer dès la 2ᵉ fois |
| Le boss | 1 min 30 | 2 min 30 | Trois attaques, et des moments où il est sonné |
| Cinématique de fin | 8 s | 8 s | Le titan explose, minuit sonne, feux d'artifice « 2027 ! » |
| L'œuf 2027 | 17 s | 17 s | Il descend du ciel dans les mains du joueur, l'arène s'effondre (§5, « Après l'explosion ») |
| Éclosion et score | | | Dans le lobby : il casse son œuf géant à l'épée, puis l'écran de score |

Au plus 5 min 39 dans l'arène, et 6 min 40 jusqu'au score s'il ne touche pas à son œuf : fini avant le traîneau suivant, 8 min après l'ouverture.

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
| Touché | propulsé en arrière, étourdi 1,5 s, puis protégé 0,8 s |

- Cliquer très vite ne frappe pas plus vite : sinon un auto-clicker gagne.
- Touches : clic pour frapper, **Q** pour rouler (« A » sur un clavier français), Espace pour sauter ; sur téléphone, deux gros boutons, FRAPPER et ROULER, autour du bouton de saut de Roblox. Ni Maj (verrouillage de la souris) ni clic droit (caméra) : Roblox s'en sert déjà. Manette : à prévoir.
- **Dégâts** : `10 × 1,07^(rang de la lame − 1)`. Les 25 lames vont de 10 à environ 50. L'écart reste petit exprès : sans ça, un ancien tuerait tout et les autres n'auraient rien à frapper.

### Les points de vie

Comptés en **coups de la lame moyenne** des joueurs présents, au début de l'étape. S'il part un joueur, sa part de vie part avec lui.

| | Vie, en coups | Nombre |
|---|---|---|
| Petit monstre | 4 | 4 par joueur à chaque vague |
| Costaud | 12 | 1 par joueur, vague 2 (2 au moins) |
| Le boss | 195 par joueur (essai du 29 déc. : 110 était bien trop facile ; 205 avant le rayon, pendant lequel on ne peut pas frapper) | 1 |

### Les monstres

Trois **animaux du jeu, électrisés** : yeux allumés, petits éclairs, teinte bleutée. Leurs modèles et leurs animations existent déjà. Ils foncent sur le joueur le plus proche et s'annoncent par une pause de 0,8 s. À leur mort, l'électricité s'échappe et l'animal, libéré, s'enfuit.

**Ce qui est codé (30 déc.) : les deux vagues.** Chiffres dans `Config/Boss` (`Waves`, `Wave`, `Mobs`, `Charge`, `Ram`), calculs dans `Shared/BossWave` (pur, `BossTest`), dessin dans `BossController/Wave`.

- **Animaux** (idée d'Alexandre) : chaque joueur amène les siens, tirés au hasard parmi ceux du **dernier biome qu'il a débloqué**. Un nouveau voit donc, dans l'arène, les animaux des biomes qui l'attendent. Tirage côté serveur à l'entrée (`BossWave.draw`), puis un animal de chaque joueur à tour de rôle (`BossWave.queue`) ; la vague 2 commence par ceux qu'on n'a pas encore vus.
- **Petits** : rangs 0 à 5 du biome. **Costauds** : les deux plus rares (rangs 6 et 7). Tous ramenés à la même taille par sorte (`Mobs.<sorte>.Tall` et `Wide`) : la taille dit la sorte, quel que soit l'animal. Vie, vitesse et charge ne dépendent pas de l'espèce.
- **Look** : contour bleu, petits éclairs, et un voile très léger (`Theme.Boss.Mob.Veil`) : on doit reconnaître l'animal à ses couleurs.
- **Vague 1** : deux à la fois par joueur, quatre par joueur en tout.
- **Vague 2** : autant de petits, plus un **costaud** par joueur (deux au moins), et un animal de plus à la fois. Le costaud est plus gros, plus lent, 12 coups. Sa charge (`Ram`) est plus large (11 studs) mais annoncée 1,1 s, et il reste essoufflé 2,2 s.
- **Entre les deux** : 1,6 s de repos, puis « VAGUE 2 ! ». Vague 1 trop longue : ceux qui restent disparaissent, et la vague 2 arrive quand même.
- **Ils approchent, tournent autour du joueur, puis chargent** (`Charge`) : ils se tassent 0,8 s devant une bande orange, et foncent tout droit. Un pas de côté ou une roulade suffit. Jamais deux charges à la fois sur le même joueur, ni sur un joueur étourdi, et aucune cachette, même contre le mur.
- **Essoufflés 1,3 s** après une charge : c'est là qu'on les frappe. Libéré pendant son annonce, un animal ne charge pas.
- **Contre le lag** : chaque trajet part du serveur 0,4 s à l'avance ; tous voient l'animal au même endroit à la même heure. Le client dit lequel il a touché, le serveur vérifie la portée.
- **Score** : les coups comptent, pas les charges évitées ni reçues.
- **Ensuite, l'entrée du titan** (cinématique `Arrive`, §5), 1,6 s après le dernier animal de la vague 2. Tous sont replacés face à lui pendant la scène, puis c'est le combat, sans second compte à rebours. Tant qu'il n'est pas sorti du vide, le serveur envoie `hidden`.
- **Retardataires** : le portail reste ouvert jusqu'à la fin de la vague 2. Celui dont l'arène charge encore ne fait plus attendre les autres. Sorti puis revenu, il garde ses coups.
- **Libéré pile quand sa charge part** : celui qui a vu le choc sur son écran garde son étourdissement et sa protection ; pour les autres, la charge n'a pas eu lieu.
- **Durée mesurée**, seul, avec un robot : vague 1, 15 à 19 s ; vague 2, 27 à 31 s. Moins que les 30 et 40 s visées, à juger avec de vrais joueurs (`Waves`, `Mobs.<sorte>.Hits`).

### Les attaques du boss

Une toutes les 3 s, puis de plus en plus vite quand il faiblit (2,4 s). Chacune se lit **au sol** avant de partir.

| Id | Attaque | Annonce | Comment l'éviter |
|---|---|---|---|
| `Beam` | Un rayon balaie l'arène | 1 s | Rouler au travers |
| `Shock` | Un anneau part du point où le titan frappe et s'étend | 0,9 s | Sauter par-dessus, ou rouler, quand il arrive |
| `Bolts` | Des éclairs tombent, un cercle sous chaque joueur | 1,2 s | Sortir du cercle |
| `Claw` | La main gauche se lève et s'abat sur un joueur, dans un grand rectangle | 1,2 s | Sortir du rectangle, ou rouler |
| `Sword` | L'épée tranche l'arène en ligne, à travers un joueur | 0,95 s | Faire un pas de côté, ou rouler |

- Après un `Claw` ou un `Sword`, la main ou l'épée reste **coincée 2,2 s** et prend **2 fois plus de dégâts**. L'épée ne se frappe que plantée ; la main, à tout moment quand elle est posée. Sous 50 % de vie, l'autre bras suit 1,9 s après.
- Après chaque `Shock`, la machine **surchauffe** : elle s'effondre et son cœur est à portée 4 s, avec **2 fois plus de dégâts**. C'est là qu'on tape fort. La main se frappe toujours, à dégâts normaux.
- **`Beam`, codé le 29 déc.** : il écarte les bras, puis son cœur balaie l'arène d'un côté à l'autre en 1,7 s, dans un sens ou l'autre. Rouler quand il arrive suffit, n'importe où et dans n'importe quelle direction ; sauter ne sert à rien. La ligne orange de l'annonce montre le sens du balayage. Pendant ce geste, ni la main ni l'épée ne sont là : rien à frapper pendant 4 s.
- **Quand** : jamais avant la première onde, une fois au plus entre deux ondes, et toujours après deux ondes sans rayon (`Attacks.BeamChance`, `MostBeforeBeam`). Aucune autre attaque ne commence avant que ses bras soient revenus.
- La première onde et le premier rayon d'un combat disent quoi faire à l'écran.
- Jamais deux attaques qui s'empilent sans issue.

## 4. Le score et l'œuf

Score sur 100, personnel :

- **60 pour les coups** : `60 × min(1, coups réussis / 100)`, monstres et boss confondus. On compte les coups, pas les dégâts : une petite lame donne le même score.
- **40 pour les esquives** : `40 × part des attaques du boss évitées × min(1, coups réussis / 30)`. Rester dans un coin ne rapporte rien.

Un seul modèle d'œuf, exclusif : l'**Œuf 2027**. Son contenu et son aura changent avec le score.

L'Œuf 2027 contient **toujours un des six animaux de 2027**. Le score joue sur la chance des plus rares, la mutation et la taille. Toutes les chances : `docs/05-bestiaire-economie.md` §3 septies.

| Id | Score | Part du revenu de la base visée | Plafond | Hibou-horloge | Mini-Titan |
|---|---|---|---|---|---|
| `YearBronze` | 10 | 3 % | taille Large, mutation Or | 1 % | — |
| `YearSilver` | 40 | 8 % | taille Huge, mutation Rubis | 3 % | — |
| `YearGold` | 70 | 15 % | taille Massive, mutation Arc-en-ciel | 5 % | 2 % |
| `YearMidnight` | 90 | 25 % | taille Massive, mutation Arc-en-ciel | 10 % | 5 % |

- **La limite de l'éco** est celle des œufs de la flamme : `Quests.Eggs[…].Worth` et `QuestMath.lift`, donnés par `QuestService:Grant`. L'animal est un des six (`Config/Boss.Pets`), son revenu suit le dernier biome du joueur, et sa taille et sa mutation montent jusqu'à la part voulue, sans dépasser le plafond. Pour comparer, la flamme donne 20 à 40 %, une fois par jour.
- **Trois gros œufs par jour** (Argent et plus), jour UTC comme les quêtes. Ensuite, toujours un Bronze. Le compteur est affiché au portail : « Gros œufs aujourd'hui : 2 / 3 », avec dessous ce qu'il faut faire (« Score 40 ou plus = gros œuf ! »), puis, à 3 / 3, « Reviens demain pour 3 de plus ! ».
- **Le Hibou-horloge est garanti à la 10ᵉ victoire, le Mini-Titan de Minuit à la 25ᵉ**, même si on l'a déjà eu par chance, et il est alors **au moins en Or** (`Config/Boss.Pets`). Sorti par chance, il a la mutation et la taille de son œuf. On peut en avoir plusieurs. Boss enfui : un des quatre autres, jamais ces deux-là. Toutes les victoires comptent, même après les trois gros œufs. L'event dure 9 jours : quelqu'un qui vient trois ou quatre jours peut l'avoir.
- **Les animaux du boss** : rareté `Exclusive`, revenu 60 × la base du biome pour le hibou (comme `FirMoose`), 100 × pour le Mini-Titan, 5 à 20 × pour les quatre autres : l'œuf rapporte alors presque autant qu'avec un animal du dernier biome. Gardés pour toujours, leur place dans l'Index.
- **Badge** à la première victoire, avec un score de 10 au moins.
- Rien n'est vendu en Robux dans cet event.

**Ce qui est codé (29 déc.)** : `Config/Boss.Score`, `Eggs`, `BigPerDay`, `Pets` ; calculs `BossMath.score` et `BossMath.reward` (purs, `BossTest`) ; dons dans `BossService`.

- La sauvegarde est changée **avant** de donner l'œuf : le client ne décide de rien, il reçoit `BossReward` et l'affiche.
- **Score sous 10** : pas d'œuf, et la victoire ne compte pas.
- **Le boss s'en va** (temps écoulé) : un Bronze si le score atteint 10, pas de victoire, pas de gros œuf compté.
- **Parti avant la fin** : son œuf l'attend si le boss tombe pendant qu'il est encore sur le serveur ; rien si le boss s'en va.
- **À l'écran** : la suite de l'explosion (§5, « Après l'explosion »), l'éclosion dans le lobby, puis 8 s sur le tableau du score (coups, esquives, total qui monte, nom de l'œuf, « Gros œufs aujourd'hui : 1 / 3 » et, en doré, le score qui en donne un). Sans œuf : le tableau tout de suite, puis retour au lobby. On ne peut pas être envoyé dans l'arène pendant une éclosion.
- **Revenu mesuré** (part de la base, médiane) : avec les six animaux, base moyenne à grosse : Bronze 4 à 8 %, Argent 11 à 17 %, Or 24 à 39 %, Minuit 42 à 69 % ; une petite base de débutant gagne plus. C'est plus que la part visée, comme pour la flamme (33 à 48 %, et 44 à 91 % pour la meilleure).
- **Pas encore là** : le badge (à créer sur Roblox ; les victoires sont déjà gardées, il pourra être donné après coup).
- **Fait (30 déc.)** : l'Œuf 2027 (`Assets/Eggs/NewYearEgg`) et les animaux du boss, le **Hibou-horloge** (`ClockOwl`) et le **Mini-Titan de Minuit** (`MiniTitan`), dans `Config/Boss.Pets`. Modèles : `tools/stud/newyear_animals.py` et `newyear_eggs.py` ; rangée « Nouvel An » dans l'Index, avec la façon de les avoir ; elle reste cachée tant que le portail n'est pas dans le lobby (`BossMath.revealed`). Leurs Ids sont dans les sauvegardes : ils ne changent plus. Les modèles sont dans la copie locale d'Alexandre : à copier dans la place commune avant la sortie (`Assets/Animals`, `Assets/Eggs`, `Assets/RainbowSkins`).
- **Les quatre autres animaux de 2027 (30 déc.)**, dessinés et animés pour Chouaib : **Porc-épic fusées** (`RocketPorcupine`), **Panda disco** (`DiscoPanda`), **Coq de l'aube** (`DawnRooster`), **Cobra-sablier** (`HourglassCobra`). Modèles sur Roblox, montés dans la copie locale de Chouaib : à copier aussi dans la place commune.
- **À dire à Alexandre avant de fusionner** : l'Œuf 2027 donne maintenant toujours un des six animaux (décidé par Chouaib), plus jamais un animal du dernier biome ; et on garde l'œuf « divin » de `new_year_egg.py`, blanc et or, sur lequel la fin est réglée, pas celui de `newyear_eggs.py`, sous le même nom `Assets/Eggs/NewYearEgg`.

## 5. Le boss

Nom de travail : **Professeur Minuit** (`ProfessorMidnight`). Un savant fou et inquiétant, qui refuse que 2026 se termine : sourire dément, un œil derrière une lunette de laiton, gantelet griffu, sceptre en aiguille d'horloge. Il se tient dans l'arène au début, puis **monte dans son titan juste avant le combat**.

**Le Titan de Minuit** (`MidnightMachine`) : un colosse coupé à la taille, qui sort du vide **derrière** l'arène. Il ne marche pas, donc pas de jambes à animer. Look validé par Chouaib le 29 déc. ; il a refusé une première machine de 22 studs, « pas assez spectaculaire ». On vise l'effet d'un event Fortnite.

- **C'est la machine qu'on frappe, jamais lui.** Il est dans la cabine, au front du titan. À la fin elle explose et il s'enfuit, noirci et vexé, sans être blessé. Roblox a déjà refusé deux fois notre classification : on ne montre pas un humain qui prend des coups de lame.
- **Doc 03, à relire** : jamais de rouge au moment d'un coup, aucune forme liquide. Le titan garde ses lumières cyan ; ses **attaques sont dorées** (choix de Chouaib, 29 déc.) : colonne de lumière striée, éclairs brisés aux bords nets, branches qui s'affinent, vapeur en facettes. Les zones au sol sont **orange**, puis blanches quand elles frappent.
- **Rien de copié** (doc 03 §4 bis) : pas de savant connu, ni sa coiffure, ni sa tenue, ni sa machine.
- **Style** : low-poly lisse, à facettes, sans briques ni tenons. Seulement pour cet event : les animaux du jeu gardent leur style en blocs.

### Mesures, pour coder avec un cube

En studs depuis le **centre du sol de l'arène** : X vers la gauche du titan, donc la droite du joueur qui lui fait face ; Y vers le haut ; le titan est du côté **−Z** et regarde vers +Z.

| Repère | Centre | Taille | Remarque |
|---|---|---|---|
| Sol où l'on marche | 0, 0, 0 | rayon 45 | plat |
| Main gauche `HandL` | 37, 8, −24 | 45 × 21 × 40 | posée sur le bord de l'arène, **à portée de lame** |
| Cœur-horloge `DialGear` | 0, 32, −52 | 20 de diamètre | hors de l'arène et en hauteur : **hors de portée** quand il est debout |
| Tête `Head` | 0, 85, −67 | 70 × 74 × 34 | sommet vers 120 studs ; la cabine est au front |
| Épée `Sword` | −62, 100, −30 | 74 de haut | main droite, levée |
| Couronne `HaloOut` | 0, 75, −94 | 195 de diamètre | sommet vers 170 studs |

### Comment il porte les trois attaques (proposé par Claude, à valider par Alexandre)

Les annonces, les durées et les esquives du §3 ne changent pas.

| Id | Ce qu'on voit | Pour le code |
|---|---|---|
| `Shock` | Il abat son épée au milieu de l'arène | L'anneau part du centre, 0, 0, 0 |
| `Beam` | Le cœur-horloge tire et balaie le sol | Le rayon part de 0, 32, −52 |
| `Bolts` | Il lève l'épée, la foudre tombe | Inchangé |
| Surchauffe, 4 s | Il s'effondre sur le bord de l'arène, le cœur arrive à hauteur de joueur | Dégâts × 2 sur le cœur |

**Où frapper** : deux boîtes invisibles dans le modèle, déplacées par les animations. La distance se mesure jusqu'au **bord** de la boîte, pas jusqu'à son centre : elles sont très grandes.

| Boîte | Quand | Place de départ, à régler | Taille |
|---|---|---|---|
| `HitHand` | toujours | 32, 6, −22 | 34 × 12 × 30 |
| `HitHeart` | surchauffe seulement | 1, 8, −34 | 24 × 16 × 16 |

Les joueurs se retrouvent donc tous du même côté, près de la main. Si c'est trop serré à six, on ajoutera la main droite, qui reste plantée un moment après `Shock`.

### Le combat aujourd'hui (Alexandre, 29 déc.)

Le combat joue les gestes de `BossPose` et les effets de `BossFx`. Le vrai titan est dans la place commune depuis le 29 déc. ; sans lui, un corps provisoire (`BossController/StandIn`) porte les mêmes noms de pièces et bouge par le même code.

**Pour le reposer** (nouvelle version, autre place) : `tools/sculpt/install.lua`, qui le range dans `ServerStorage/NewYear/MidnightMachine`.

- Un `Model` avec seulement les pièces `Titan__…` (l'arène et le professeur à part), dans leur pose d'origine, à l'échelle du jeu, néons compris.
- **Son pivot au centre du sol de l'arène** (`WorldPivot`), la face du titan vers +Z : c'est par là que le serveur le pose (`BossService/Arena`).
- Une pièce qui manque ou un pivot mal placé : un avertissement dans la console, et le corps provisoire revient.

- **Le titan reste au bord, seuls ses bras bougent** (décidé par Alexandre).
- **La main gauche** est posée sur l'arène : c'est la cible de tout le combat. Boîte de frappe 34 × 30, à X = 32 et Z = −22. Elle arrête les joueurs.
- **`Claw`** : elle se lève, s'abat dans un rectangle de 36 × 32 et reste **coincée 2,2 s** (dégâts × 2). Elle n'atteint pas le fond de l'arène : là, c'est l'épée qui vient.
- **`Sword`**, nouvelle attaque : l'épée tombe sur une ligne de 12 × 54 qui part de l'épaule droite, et reste **plantée 2,2 s** (dégâts × 2). Elle va partout.
- **`Shock`** : mêmes temps et mêmes poses que `Config.Clips.Shock` de Chouaib (impact à 0,9 s, l'anneau part du centre). L'anneau est **bas (2,6 studs)** : on saute par-dessus ou on roule (demandé par Alexandre). L'épée se frappe pendant qu'elle est plantée.
- **Surchauffe** : le geste `Overheat` de Chouaib part 1,05 s après l'impact de `Shock`, quand l'épée se libère et que l'anneau arrive au bord. Le cœur se frappe de `Down` à `Up` ; le buste à terre barre le bord de l'arène et pousse les joueurs devant lui. Zones et temps : `Config/Boss.Overheat` (geste de Chouaib, retenu par Alexandre).
- La place de la main et de l'épée est calculée par `BossMath.handAt` / `swordAt` à partir de l'heure du serveur, comme `BossPose` : ce qu'on voit est ce que le serveur croit, même avec du lag.

Essayé le 29 déc. avec un modèle de test rangé à cette place et 150 ms de retard dans chaque sens : un robot gagne en 89 s, 23 esquives sur 23, aucune refusée, 60 images par seconde sur PC.

Reste à accorder avec Chouaib :

| Sujet | Combat d'aujourd'hui | Côté titan |
|---|---|---|
| `Claw` | la main se lève et va jusqu'à 36 studs du centre | **fait** : `BossPose.strikes`, mêmes temps, la main tombe au milieu du rectangle |
| `Sword` | la lame tombe sur une ligne qui change à chaque fois, poignée vers 11 studs de haut | **fait** : `BossPose.strikes`, même ligne, le buste se penche juste ce qu'il faut |

### Les pièces

Chaque pièce est séparée et peut être animée. Les parties lumineuses sont des pièces à part, en Neon, qui portent le même nom suivi de `__glow` ou `__glowL`.

- **Titan** : `Body`, `Head`, `HaloOut`, `HaloIn`, `ShoulderL` / `R`, `UpperL` / `R`, `LowerL` / `R`, `HandL` / `R`, `Sword`, `DialGear`, `ClockHand0` (heures), `ClockHand1` (minutes).
- **Professeur** : `Body`, `Head`, `Coat`, `ArmL` (avec le sceptre), `ArmR` (le gantelet), `LegL` / `R`. 10,7 studs de haut avec les cheveux et le sceptre.
- **Animations faites** : repos, les cinq attaques, surchauffe, coup reçu, entrée (le professeur parle et monte dedans), fin (avec sa fuite).
- **Animations à faire** : l'arrivée des joueurs dans l'arène ; le départ en riant quand le temps est écoulé.

### Jouer un geste

Les gestes sont calculés par code (`Shared/BossPose`, réglages dans `Config/BossScene`), pas envoyés sur Roblox comme animations. Une pose ne dépend que de l'heure : le serveur et tous les joueurs ont la même au même instant, et rien ne passe par le réseau.

```lua
local rig = BossPose.new(titan, centreDeLArene) -- une fois, chez chaque joueur ; le titan est ancré
local now = workspace:GetServerTimeNow() -- puis à chaque image
local since = now - heureDeDepart -- celle annoncée par le serveur
BossPose.apply(rig, if since < duree then BossPose.clip("Shock", since, now) else BossPose.idle(now), now)
```

- `Config.Clips.Shock` : `Seconds` = 3,4 s ; `Events` donne `Impact` à **0,9 s**, la fin de l'annonce. L'anneau part à ce moment-là, de 0, 0, 0.
- `BossPose.solve(pose, now).Sword` et les autres donnent la place des pièces sans modèle : utilisable côté serveur.
- Gestes prêts : `Shock`, `Beam` (4 s, tir de 1 s à 2,7 s), `Bolts` (3 s, impact à 1,2 s), `Overheat` (5,6 s, à terre de 0,55 s à 4,55 s). Les instants sont dans `Config/BossScene.Clips.<geste>.Events` : le combat doit les lire là, pas les recopier.
- `Beam` peut balayer dans les deux sens : `way` vaut 1 ou -1, le même pour tous. `BossPose.ray(since, way)` donne le segment dangereux au sol, ou rien quand il ne tire pas. Pendant ce geste, la main gauche quitte l'arène : pas de `HitHand`.

Les effets des attaques sont dans `Shared/BossFx` (chez chaque joueur seulement ; réglages dans `Config/BossFx`) :

```lua
local fx = BossFx.new(centreDeLArene)
fx:play("Bolts", debut, { Targets = cibles, Seed = graine }) -- cibles : positions dans le repère de l'arène
fx:play("Beam", debut, { Way = sens, Seed = graine })
fx:step(pose, now) -- à chaque image, juste après BossPose.apply
```

- Le cercle d'annonce de la foudre fait 7 studs de rayon (`Config/BossFx.Bolts.Radius`) : à garder égal à la zone de dégâts (`Config/Boss.Bolts.Radius`, `BossTest` compare).

**La main et l'épée**, `Claw` et `Sword`, visent un endroit différent à chaque fois. Elles s'ajoutent à une pose de départ, et peuvent frapper en même temps (sous la moitié de la vie) :

```lua
local cote = { Name = attack.Kind, At = milieu, Axis = sens, Elapsed = now - attack.StartAt + Boss[attack.Kind].Warn }
-- milieu : Vector3.new(attack.X - Boss.Arena.X, 0, attack.Z - Boss.Arena.Z) ; sens : Vector3.new(attack.Axis.X, 0, attack.Axis.Z)
pose = BossPose.strikes(BossPose.idle(now), { coteMain, coteEpee }) -- celles en cours ; une finie ne change rien
fx:play("Claw", attack.StartAt - Boss.Claw.Warn, { At = milieu, Axis = sens, Seed = graine }) -- une fois, à l'annonce
```

- Temps : `Config/BossScene.Strikes`, égaux à `Config/Boss.Claw` et `Sword` ; `tests/boss-pose` compare et vise partout avec `BossMath.slamSpot`.
- Les effets ne dessinent pas la zone orange : c'est `BossController/Marks` qui le fait. La vapeur est légère, pour ne pas cacher la zone suivante.

**Coup reçu** : il s'ajoute au geste en cours sans l'interrompre, et les mains ne bougent pas : les zones à frapper non plus.

```lua
fx:hit(place, 1, now) -- place du coup dans le repère de l'arène ; force 1, ou 1,6 sur le cœur ; pour les coups de tous
pose = fx:flinch(pose, now) -- à chaque image, juste avant BossPose.apply
```

**L'entrée**, `Arrive`, 8 s : le professeur parle, frappe le sol de son sceptre (2,35 s), le titan éteint agrippe le bord de l'arène (3,1 s) et se hisse, le professeur s'envole (4,55 s) et entre dans l'œil de verre (5,5 s), les yeux s'allument, il lève son épée sous la foudre (6,4 s), puis repose la main (7,5 s) et finit au repos : le combat peut partir à 8 s.

```lua
local actor = BossActor.new(copieDuProfesseur, centreDeLArene)
fx:play("Arrive", debut, { Seed = graine })
-- à chaque image, avec since = now - debut :
BossPose.apply(rig, BossPose.clip("Arrive", since, now), now)
BossActor.apply(actor, since, "Arrive")
local vue, angle = BossPose.camera("Arrive", since)
```

- Avant et pendant, le titan est sous l'arène : ne pas l'afficher au repos avant `debut`.
- Il se tient à 12 studs derrière le centre et la caméra passe au milieu : cacher les joueurs pendant la cinématique.
- Ce qu'il dit : `Config/BossScene.Lines.Arrive` (clé de `Shared/Strings`, début, fin), affiché dans la bande noire du bas (`CinematicHud:Line`).

**La fin**, `Defeat`, 8 s : il convulse, l'aiguille passe à minuit (2,6 s), un silence, il explose (3 s), son épée se plante au centre (5,4 s), feux d'artifice et « 2027 » (5,9 s). Le professeur est éjecté, noirci, et disparaît au loin dans une étoile.

```lua
local actor = BossActor.new(copieDuProfesseur, centreDeLArene) -- une copie neuve à chaque fin : elle reste noircie
fx:play("Defeat", debut, { Seed = graine })
-- à chaque image, avec since = now - debut :
BossPose.apply(rig, BossPose.clip("Defeat", since, now), now) -- même après 8 s : il ne revient pas au repos
BossActor.apply(actor, since)
local vue, angle = BossPose.camera("Defeat", since) -- caméra de la cinématique, dans le repère de l'arène
```

- L'épée tombe à moins de 10 studs du centre : écarter les joueurs avant 5,4 s, ou les cacher pendant la cinématique.
- Les effets durent 13 s en tout : attendre avant `fx:destroy()`.
- Au moment où il explose, les nuages s'écartent et laissent voir les étoiles : « 2027 » s'écrit dans un ciel dégagé.

**Après l'explosion** (30 déc., `BossController/Finale`, réglages dans `Config/BossFinale`) : neuf plans, chacun chez soi, avec les autres combattants à l'écran.

| Plan | Ce qui se passe |
|---|---|
| 1. Le front | Il s'essuie le front et sourit, « 2027 » dans le ciel |
| 2. Le cadeau | Les nuages s'ouvrent, un rayon et un œuf descendent sur chaque joueur |
| 3. Dans les bras | Il le serre contre lui |
| 4. L'arène casse | Le cadran se brise, tout le monde tombe |
| 5. La chute | À travers les nuages, jusqu'au lobby |
| 6. Sonné | Assis dans son cratère, des étoiles autour de la tête |
| 7. Le voilà | Il tourne la tête : son œuf géant est planté dans le sol |
| 8. À lui de jouer | « FRAPPE TON ŒUF ! » : trois coups d'épée (clic, doigt, manette). Il casse tout seul au bout de 25 s |
| 9. L'éclosion | L'œuf éclate en briques, la roue des six animaux tourne, le sien tombe. Chaque médaille montre un des six ; celle de l'animal gagné tombe |

- PASSER : pendant les plans 1 à 7, il va aux trois coups ; pendant la roue, à l'animal. Les trois coups ne se passent pas.
- Le joueur quitte l'arène au plan 4 (`BossLeave`). Le serveur garde l'arène `BossFinale.ArenaSeconds` de plus.
- `Puppet` : la doublure animée du joueur, avec les visages de la boutique Roblox. `Props` : œuf, rayons, nuages, cratère, briques.
- Modèles : `Assets/Eggs/NewYearEgg` (`tools/stud/new_year_egg.py`) et le cadran brisé `ServerStorage/NewYear` (`tools/sculpt/shatter.py`, posé par `install_shatter.lua`).
- Sans œuf (score sous 10) : pas de cette suite.
- Essayé seul, avec PASSER, sans rien toucher, sans œuf, après un vrai combat, et avec quatre doublures à l'écran. **Reste à essayer** : à plusieurs vrais joueurs, et sur téléphone.

**Dans le combat** (branché le 29 déc.) : le serveur a une phase de plus, `Intro`, entre la vague et le combat (`Gather`, `Ready`, `Wave`, `Intro`, `Fight`, `End`), et retarde l'écran de score de la durée de `Defeat`. Il envoie l'heure du début (`sceneAt`), la même pour tous ; chaque client joue la scène à cette heure (`BossController/Scene`).

- Pendant une scène : caméra de la scène, bandes noires, bouton PASSER, joueurs cachés et commandes coupées. L'interface du combat revient après.
- **PASSER** (`BossSkip`) ne passe la scène que chez celui qui appuie. Le combat commence plus tôt seulement si **tout le monde** a passé.
- Pendant l'attente, avant la vague, l'écran dit « LE BOSS ARRIVE ! » avec le compte à rebours : ni son nom ni sa vie, pour garder la surprise.
- Temps écoulé : pas de scène pour l'instant, seulement le message et le score.
- Les sons des deux scènes (`BossScene.Cues`) sont provisoires, pris parmi ceux du jeu.

**La caméra du combat** (`BossController/View`, réglages `BossScene.View`) : celle de Roblox, le joueur la tourne toujours lui-même, mais plus loin, plus large et un peu relevée, pour voir la tête du titan sous la barre de vie.

`lune run tests/boss-pose` vérifie les gestes, et `lune run tests/boss-gestures` leur enchaînement pendant le combat (`BossController/Gesture`). `tools/sculpt/stage_play.lua` les joue en boucle dans la place d'essai.

### Fabrication

Scripts Blender dans `tools/sculpt/` : `kit.py` (outils), `professor.py`, `titan.py` (titan et arène), `export.py` (version du jeu ; mode d'emploi dans `build`), `stage.lua` (place d'essai).

| | Triangles | Maillages |
|---|---|---|
| Titan | 31 000 | 32 |
| Arène | 16 000 | 14 |
| Professeur | 20 000 | 17 |

Essayé le 29 déc. dans une place vide, sur le PC de Chouaib : 60 images par seconde, +0,8 ms de GPU et 63 appels de dessin. **Pas encore essayé sur téléphone.** Les modèles sont dans la place commune depuis le 29 déc., dans `ServerStorage/NewYear`. Leur pivot est le centre du sol de l'arène :

```lua
local centre = CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
local titan = ServerStorage.NewYear.MidnightMachine:Clone()
titan:PivotTo(centre) -- pareil pour l'arène et le professeur ; ensuite BossPose.new(titan, centre)
```

- Tout est ancré et sans collision, sauf `Arena__Ground`, le sol plein de 92 studs juste sous les dalles. Les murs invisibles restent à la charge du combat.
- `Arena__Light1` à `4` portent les lumières de l'orage.

## 6. L'arène

- Ronde, 90 studs de diamètre, sol plat et dégagé : un grand cadran qui flotte dans l'orage, le décor reste autour. L'horloge du torse du titan peut servir de chrono.
- **Chargement** : le joueur reste au lobby tant qu'il n'a pas toutes les pièces, puis leurs maillages et textures (10 s au plus, `Config/Boss.Flow.MeshSeconds`). Après 1 s d'attente, un message le lui dit. Au bout de 20 s, il reste au lobby.
- Loin de la carte, dans la même place (pas de téléportation vers une autre place). Le jeu charge la carte par morceaux : l'arène ne part que chez ceux qui entrent, et **personne n'y est posé avant qu'elle soit chargée chez lui**.
- **Où sont les modèles** : tous les trois dans `ServerStorage/NewYear` (posés le 29 déc. par `tools/sculpt/install.lua`). `BossService/Arena` copie les trois dans `Workspace` à chaque ouverture du portail, ajoute les murs invisibles, et retire tout après le combat. Sans eux : une arène et un géant provisoires, en blocs. Le professeur attend 200 studs plus bas : chaque joueur en anime une copie pendant les cinématiques. **Pas dans `ReplicatedStorage`** : tout le monde les téléchargerait en arrivant, alors qu'on vient de ramener l'arrivée de 10,5 à 3,9 Mo (PR 355).
- **Le sol** est une pièce pleine et opaque, juste sous les dalles. Invisible, elle laisse passer la caméra des joueurs, qui se retrouve sous l'arène (vu à l'essai).
- Le cercle orange du sol (`Warn`) est un exemple d'annonce, pas un décor : à retirer ou à piloter par le code.
- Des murs invisibles, et un retour au centre si quelqu'un tombe.
- **Le ciel d'orage** (`BossController/Storm`, réglages `BossScene.Storm`) : lumière, ciel étoilé, quatre couronnes de nuages à facettes qui tournent, foudre au loin. Tout est chez le joueur qui est dans l'arène ; en sortant, le ciel et la lumière du lobby reviennent.
- Le portail est dans le lobby, visible de l'arrivée, hors du chemin de la ligne de lancement et du village de Noël. Place : §1.

## 7. Le lag : la règle la plus importante

Le 28 décembre, la jauge donnait une autre valeur que celle vue par le joueur, à cause du trajet. Dans un combat d'esquive, ce serait pire. Donc :

1. **Le serveur annonce chaque attaque à l'avance** : sorte, graine, heure de départ (`Workspace:GetServerTimeNow()`). Le client et le serveur calculent les mêmes zones avec le même module pur, `Shared/BossMath`.
2. **Le client juge s'il est touché**, avec ce que le joueur voit, et joue la réaction tout de suite.
3. **Le serveur vérifie que c'est crédible** : il garde les dernières positions et les roulades de chacun. Si le client dit « évité » alors que le joueur était en plein milieu de la zone, sans roulade, pendant toute la marge, c'est touché. La marge est dans la config.
4. **Les coups** : le client les envoie, le serveur vérifie la distance et la cadence, et calcule seul les dégâts. L'effet et le son partent dès l'appui.
5. **Le score, l'œuf, le badge et les compteurs** sont décidés par le serveur seul, et l'œuf est enregistré avant d'être montré.

Un tricheur peut gagner un peu sur ses esquives. C'est accepté : au pire, trois œufs par jour limités par son économie.

## 8. Contrat entre les deux Claude

**Noms** : saison du boss `NewYear` ; œufs `YearBronze`, `YearSilver`, `YearGold`, `YearMidnight` ; attaques `Beam`, `Shock`, `Bolts`, `Claw`, `Sword`, et `Charge` et `Ram` pour les monstres ; modèles `ProfessorMidnight`, `MidnightMachine`, `NewYearPortal`, `NewYearArena`, `NewYearEgg`. Rangement : `NewYearArena`, `MidnightMachine` et `ProfessorMidnight` dans `ServerStorage/NewYear` (raison au §6), `NewYearPortal` dans `ReplicatedStorage/Assets/NewYear`, `NewYearEgg` dans `ReplicatedStorage/Assets/Eggs` (là où le jeu cherche tous ses œufs). L'Id de l'animal du boss est à choisir par celui qui le modélise, avant la première sauvegarde : il ne changera plus.

**Sauvegarde** : une nouvelle clé, `Boss = { Day = 0, Big = 0, Wins = 0, Pet = false }`. Ne pas toucher à `Season` : elle ne garde qu'un seul event à la fois, et Noël s'en sert jusqu'au 13 janvier. Pour la même raison, les dates du boss vont dans `Config/Boss`, pas dans `Season.List`. Le nom du store ne change pas.

**Remotes** : `BossEnter`, `BossLeave`, `BossSwing`, `BossRoll`, `BossTouched`, `BossSkip` (client vers serveur) ; `BossState`, `BossAttack`, `BossResult`, `BossReward` (serveur vers client).

| Qui | Quoi, dans l'ordre | Fichiers |
|---|---|---|
| **Alexandre** | le combat avec un cube à la place du boss ; vagues ; score, œufs, badge ; écrans du combat ; essais avec du lag | `Config/Boss`, `Shared/BossMath`, `Shared/BossWave`, `BossService`, `BossController/`, `Tests/BossTest`, les quatre œufs dans `Config/Quests` |
| **Chouaib** | look du boss ; machine et animations ; arène ; portail (Œuf 2027 et animal du boss : repris par Alexandre le 30 déc.) ; les deux cinématiques ; sons | `tools/sculpt/`, `Assets/NewYear`, `ServerStorage/NewYear`, `Config/BossScene`, `Config/Animals`, constructeur de l'arène |

Fichiers communs (`Shared/Strings`, `Shared/Net`, `Config/Badges`, `Config/Metrics`, `DataService/Template`, `Shared/Types`) : prévenir l'autre avant.

Branches : `event/boss-…` (Alexandre), `event/boss-visuel-…` (Chouaib). Le combat marche avec un cube tant que le modèle n'est pas là, et prend le vrai dès qu'il existe dans `ServerStorage/NewYear`. Envoi vers la place depuis `main` à jour, une personne à la fois.

## 9. Le planning

*Planning d'origine, écrit avant le changement de dates. Ce qui compte maintenant : tout doit être publié avant le 31 décembre, 20 h (§1).*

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
- [ ] 4ᵉ combat du jour : Bronze. Changement de jour en plein combat. 10ᵉ victoire : le hibou garanti, une seule fois ; 25ᵉ : le Mini-Titan.
- [ ] Revenu d'un débutant et d'un joueur du Paradis avant et après un `YearMidnight` : dans les parts du §4.
- [ ] Nouveau joueur : ni portail ni annonce pendant le tutoriel.
- [ ] Français et anglais.
- [ ] Tests, `stylua`, `selene`, console sans erreur. `Metrics.Version` change.

**Mesures** : entrées, vague atteinte, victoires, score, temps du combat, appareil. On saura si les gens reviennent en faire un deuxième.

Commandes d'essai : `/boss` (ouvre le portail du lobby tout de suite), `/boss on|off|auto` (l'horaire sans la date, jamais, ou selon la date), `/boss 1` et `/boss 2` (seul, depuis cette vague), `/boss fight` (seul, sans les vagues : l'entrée du titan, puis le combat), `/boss reset` (arrête le combat), `/boss win [coups] [esquives %]` (seul dans l'arène, le titan explose tout de suite : toute la fin, jusqu'à l'œuf) et `/boss egg [coups] [esquives %]` (le score et l'œuf d'une victoire, sans jouer).

## 10. Ce qui reste à trancher

**Décidé le 29 déc.** : la répartition du §8 (Alexandre le combat, Chouaib le visuel) ; le look du boss, du titan et de l'arène (§5 et §6).

Encore ouvert ; rien de tout ça ne bloque le combat avec le cube :

1. Le **nom** du boss : « Professeur Minuit » n'est qu'un nom de travail. Et, pour Alexandre, la façon dont le titan porte les attaques et les deux zones à frapper, à accorder avec le combat déjà codé (§5, « Le combat aujourd'hui »).
2. ~~L'animal du boss : lequel ?~~ Le **Hibou-horloge** (`ClockOwl`) et le **Mini-Titan de Minuit** (`MiniTitan`, le boss en miniature), choisis par Alexandre le 30 déc. et faits de son côté, avec l'Œuf 2027.
3. Le **badge** : c'est Chouaib qui le crée sur Roblox, avant le 31 décembre, 20 h. Nom proposé : « Happy New Year 2027 ». Sans lui, `Asset = 0` et il n'est pas donné.

**Minuit** (`Config/Fireworks.Midnight`) : bandeau « BONNE ANNÉE 2027 ! », cloches, l'année en or dans le ciel au-dessus du lobby et 35 s de fusées. Le spectacle suit la saison « NewYear », pas le portail : `BossMode` sur `off` ne l'éteint pas. Pour l'essayer, avancer `At` dans une copie locale, avec `/season on NewYear`, tutoriel fini.

## 11. Les quêtes 2027

Chez le **Professeur Minuit**, qui prend la place de Kitsu pendant l'event (demande de Chouaib du 31 déc.), devant son panneau (`NewYearBoard`). Il met le joueur au défi de battre son Titan. Son modèle est une copie articulée de celui des cinématiques, rangée dans `Assets/NewYear` par `tools/sculpt/install_giver.lua` ; gestes : `Config/QuestGiver.Professor` ; répliques : `NewYear.Say.*` et `Clé@NewYear`. Kitsu revient tout seul à la fin. Réglages : `Config/NewYear` ; règles pures : `Shared/NewYearMath` ; serveur : `NewYearQuestService`. Huit quêtes, toutes ouvertes en même temps, dès la fin du tutoriel :

| Quête | But |
|---|---|
| Libère les monstres | 20 animaux électrisés libérés (compte pour toute l'équipe) |
| Esquive le Titan | 25 attaques évitées |
| Vise son cœur | 30 coups pendant une surchauffe |
| Bats le Titan | 2 victoires |
| Chasseur de fête | 12 captures |
| Jauge parfaite | 5 jauges exceptionnelles |
| Animaux mutants | 4 captures avec une mutation |
| Bulles de fête | 20 bulles x2 à l'entraînement |

| Quêtes réussies | Récompense |
|---|---|
| 2 | 3 Lucky Slash |
| 4 | un animal de 2027 qu'on n'a pas |
| 6 | l'épée **Bouquet Final** |
| 8 | le plus rare des animaux de 2027 qui manquent |

**Le menu est une frise qu'on descend** (demande de Chouaib : « une frise de haut en bas, un peu plus d'explication par quête, et la preview des plus grosses récompenses »). Une carte par quête : image, titre, une phrase qui dit quoi faire, compteur. Les réussies passent en haut, en vert ; les récompenses sont sur le chemin, avec leur coffre, dorées quand on peut les prendre. À droite, toujours en vue : l'épée et les animaux de 2027. À l'ouverture, la frise s'arrête sur la récompense à prendre, ou sur la première quête à faire. Un essai en grille avec un ou deux mots par quête a été refusé : on ne comprenait pas quoi faire.

**Sur téléphone**, le professeur laisse sa place à la frise : cartes et textes plus gros, temps qui reste sous les deux grosses récompenses (`Theme.NewYear.Phone`).

Les images du Titan (tête, main, cœur) sont des morceaux de son vrai modèle, rangés par `tools/sculpt/install_pictures.lua` dans `Assets/NewYear`. **À relancer dans la place si le titan change.** Pareil pour `install_giver.lua` si le professeur change.

**Notifications** (demande de Chouaib du 31 déc.) : quand le joueur parle à celui qui donne les quêtes, toute l'année, la fenêtre standard de Roblox lui propose d'activer les notifications, par-dessus le menu (`QuestController`, `ExperienceNotificationService`). Jamais pendant le tutoriel, une fois par partie au plus. Roblox ne la montre qu'aux 13 ans et plus qui ne les ont pas activées, et pas plus d'une fois tous les 30 jours. Le jeu ne donne rien en échange : Roblox interdit de rendre les notifications obligatoires pour jouer. Pour écrire à ceux qui ont dit oui : Creator Hub > Engagement > Events & Updates, 60 caractères, une annonce tous les 3 jours.

## 12. L'épée Bouquet Final

`GrandFinale` : une épée feu d'artifice, avec sa gerbe d'étincelles autour de la garde. Toujours un cran au-dessus de la meilleure lame du joueur (`Shared/CurrentBlade`), donc jamais dépassée. Elle ne s'achète pas. Elle garde ses effets après l'event. Au Blade Shop, sa carte est juste après la meilleure lame du joueur, là où la fenêtre s'ouvre.

- **Quand on la reçoit** : elle monte du coffre dans le ciel, la caméra au ras du sol, son nom en grand, un bouquet derrière elle (`Config/Fireworks.Reveal`).
- **Son lancer** : quatre fusées partent de la lame, se croisent sur l'animal et éclatent en bouquet (`Config/ThrowScenes`).

## 13. Les sons

Refaits en entier le 30 déc. dans `Config/NewYearCues` : combat, entrée du titan, cinématique de fin, portail, feux d'artifice, minuit, quêtes et épée. Rien que des sons fournis par Roblox. Même méthode que la capture (doc 07) : plusieurs couches par son, un silence juste avant l'impact, une montée qui finit pile dessus. Les sons `Season = "NewYear"` ne se chargent que pendant l'event. Musiques : `Config/Music`, `NewYear` au lobby et `Boss` dans l'arène.

Commandes d'essai : `/season on NewYear`, `/newyear <0 à 8>` (quêtes réussies, aucune récompense prise).
