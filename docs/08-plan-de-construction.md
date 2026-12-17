# 08 — Plan de construction (vertical slice V0)

Chaque étape = **une session avec Claude Code**. Copie le prompt tel quel. Ne passe à l'étape suivante que si les critères « Fini quand » sont tous vrais en playtest.

Avant chaque étape, Claude doit relire `CLAUDE.md` et les docs citées.

---

### Étape 1 — Fondations et données
**Prompt :**
> Lis CLAUDE.md, docs/05-bestiaire-economie.md et docs/06-architecture.md. Crée l'arborescence de l'architecture, les modules Config (Zones, Animals pour les 3 biomes de la V0, Blades 1 à 15 avec `V0` sur 1 à 6, Dummies 1 à 8 avec `V0` sur 1 à 4, Launch, Rolls, Plot), Shared/Strings, Shared/NumberFormat, Shared/RollMath (tirage pondéré, chance = produit des dés, ajustement p × L^0,25 puis renormalisation de tout le tableau, cote « 1 sur N »), Shared/LaneMath (Range effective → zone et position, doc 02 §4.3) et DataService avec ProfileStore et le schéma de sauvegarde du doc 05. Écris un test serveur qui fait 100 000 tirages avec L = 1, 8 et 150 et affiche les pourcentages obtenus à côté de ceux attendus.

**Fini quand :** les pourcentages correspondent au calcul exact (±0,3 %, graine fixe), LaneMath donne Prairie pour Range 0, Savane pour 600 et Jungle pour 3 000, et les données se sauvegardent et se rechargent après avoir quitté.

### Étape 2 — Hub et couloir en greybox
**Prompt :**
> Lis docs/03-art-bible.md sections 5 et 3. Construis en greybox (Parts simples, couleurs de la palette) : le hub en cuvette avec 6 plots clôturés en rangée face au canyon, la bande de lancement commune en travers de l'entrée du canyon, le stand Blade Shop et le PNJ Vente adossés au mur avant, les classements et le panneau d'événement sur les murs latéraux ; puis le couloir-canyon en contrebas (largeur 70, falaise 25 puis terrasses jusqu'à 45) avec les zones Prairie, Savane, Jungle de 400 studs chacune, les arches-portails nommées entre les zones. Ajoute le LightingController avec les presets du doc. Fais une capture de la base et une du couloir depuis la bande de lancement et compare-les à refs/_analyse/s03.jpg et s11.jpg.

**Fini quand :** depuis la bande de lancement on voit le couloir jusqu'à la Jungle, chaque zone a ses couleurs de sol, et l'éclairage change en y entrant.

### Étape 3 — Plot, revenu, entraînement
**Prompt :**
> Lis docs/02-gdd.md sections 10 et 11. Implémente PlotService (attribution, 8 emplacements, revenu chaque seconde, revente à 60 s de revenu) et TrainingService + TrainingController (mannequin à côté du plot amélioré sur place : Botte de paille / Mannequin de bois / Poteau de bambou / Golem de pierre en provisoire ; prompt S'ENTRAÎNER, mise en garde, coups automatiques toutes les 0,45 s comptés par le serveur, 3 coups provisoires du set Light, réaction du mannequin, série qui monte jusqu'à ×3, bulle « x2 » cliquable, panneau d'amélioration physique, bouton QUITTER, barre « RANGE : X · PROCHAIN : BIOME »). Donne-moi une commande de debug pour ajouter un animal sur mon plot.

**Fini quand :** l'argent monte avec un animal posé, le perso frappe tout seul et le mannequin réagit, avec un « +X » ; la série monte puis repart à ×1 après QUITTER ; un client modifié ne peut pas gagner plus vite ; la bulle x2 double les gains ; l'amélioration du mannequin marche et persiste.

**Commandes de debug** (chat, en Studio ou pour le créateur du jeu) : `/addanimal [Espèce] [Mutation] [Taille]` (sans argument : `Chick Gold Large`) pose un animal sur son plot ; `/cash <montant>` ajoute de l'argent ; `/mutation <Mutation>` force la mutation de la prochaine capture (`/mutation Diamond` pour voir la scène de l'Impératrice, `/mutation off` pour annuler). Les lames trop chères s'essaient depuis le menu Lames (bouton ESSAYER, doc 04 §4.1).

### Étape 4 — Plateforme, jauge et mode Lancer
**Prompt :**
> Lis docs/02-gdd.md sections 4, 5 et 7, docs/06-architecture.md sections 3 et 4 et docs/07-cinematique-vfx-sfx.md parties A et B1. Implémente LaunchService, LaunchController et ThrowController : sélecteur de mode, jauge 0–25 calculée côté serveur (zone EXCEPTIONNELLE 20–25 étroite et rapide), marqueur « RANGE MAX », lancer de la lame avec caméra qui la suit, bandeaux de biome, REBOND (25 %, fenêtre 1 s), tirage de l'espèce à l'impact (animal provisoire en blocs colorés de la bonne taille, PAS de sphères), animaux d'ambiance dans le couloir.

**Fini quand :** avec Range 0 la lame tombe en Prairie, avec 600 en Savane, avec 3 000 en Jungle ; une jauge à 10 va environ deux fois moins loin dans la zone qu'une jauge à 20 ; l'EXCEPTIONNEL va plus loin sans dépasser le dernier biome débloqué ; envoyer une fausse valeur de jauge depuis le client ne change rien ; les rares sortent rarement (vérifier sur 200 lancers).

**Commande de debug** : `/range <montant>` fixe la Range (0, 600, 3000… pour tester chaque biome).

### Étape 5 — Mode Sniper
**Prompt :**
> Lis docs/02-gdd.md section 6, docs/06-architecture.md section 4 et docs/07-cinematique-vfx-sfx.md partie B2. Implémente SniperController et la partie Sniper de LaunchService : saut en cloche, 7 animaux provisoires autour du point d'arrivée, mode concentration (1re personne, ralenti simulé, vignette, chrono 7 s), étiquettes de rareté, Highlight et cote au survol, aimant de visée sur mobile et manette, verrouillage au clic, animal au hasard à la fin du chrono.

**Fini quand :** la transition vers la 1re personne est fluide, le ralenti dure 7 s réelles, on vise facilement en émulation mobile, un joueur qui ne clique pas reçoit quand même un animal, et la caméra revient toujours au joueur.

### Étape 6 — Dés et attaques par palier
**Prompt :**
> Lis docs/02-gdd.md section 8 et docs/07-cinematique-vfx-sfx.md partie C1. Implémente CaptureService (dés, tirage mutation/taille, cote, palier d'attaque, remise immédiate de l'animal, Lucky Slash) et le CinematicController sous forme de séquenceur d'étapes : bandes cinéma, coup de pinceau, dés avec multiplicateur par dé puis total, les 4 paliers d'attaque (provisoires, avec le set Light), coup final avec éclatement en voxels, bouton PASSER. Ajoute une commande de debug qui force un palier.

**Fini quand :** chaque palier se déclenche aux bons seuils, un palier 4 dure nettement plus longtemps qu'un palier 1, le serveur décide de tout, et la caméra revient toujours au joueur, même si on clique PASSER.

**Fait le 4 déc.** Les dés sont montrés comme des rouleaux de machine à sous (demande de Chouaib). Commande de debug : `/tier <1-4>`. La prise est présentée provisoirement après l'éclatement et posée d'office sur un emplacement libre, en attendant l'étape 7.

### Étape 7 — Mutation, œuf, révélation, retour
**Prompt :**
> Lis docs/07-cinematique-vfx-sfx.md parties C2 et D. Implémente la révélation de la mutation sur la silhouette de l'animal, l'œuf qui en sort aux couleurs de l'espèce, la cote qui monte cran par cran avec les gros « BIG! / LARGE! / HUGE! », les tremblements, l'éclosion, la révélation (nom lettre par lettre avec dégradé de mutation, rareté, $/s, taille), « CLIQUE POUR CONTINUER », le retour (Lancer : sur place ; Sniper : fondu puis plot), l'animal qui suit, le toast de capture et l'ajout à l'Index.

**Fini quand :** une capture commune en Lancer dure environ 10 s après la jauge, une prise rare en Sniper environ 25 s, et il ne se passe jamais plus de 1,5 s sans événement.

**Fait le 4 déc.** Mesuré en playtest, de l'arrêt de la jauge à « CLIQUE POUR CONTINUER » : 10,3 s pour une prise commune en Lancer, 25,9 s pour une grosse prise en Sniper (palier 4, mutation, 4 crans de taille). `CaptureTest` vérifie l'écart maximal de 1,5 s entre deux événements pour tous les cas (palier, mutation, 0 à 6 crans). Œuf, rayons et confettis sont provisoires (blocs, couleur de la rareté) jusqu'aux étapes 9 et 10 ; les sons ont leurs emplacements vides dans `Config/Sounds` (étape 11). L'écran Index arrive à l'étape 8 : pour l'instant l'espèce est notée dans le profil et le toast de capture annonce une nouvelle espèce.

### Étape 8 — UI complète
**Prompt :**
> Lis docs/04-ui-spec.md en entier. Crée le module UIKit (Button, Panel, Card, DiceRow, Toast, UnlockPopup, ProgressBar, FloatingText, RarityTag) puis le HUD, le Blade Shop, l'Index, Mes animaux, Vente, Paramètres. Fais une capture de chaque écran et compare-la à refs/_analyse (s05 à s10, s13) : liste les écarts de qualité et corrige-les.

**Fini quand :** aucun élément d'UI par défaut de Roblox n'est visible, tout s'ouvre et se ferme avec animation et son, ça marche en 1920×1080 et en émulation mobile.

**Fait le 4 déc.** Les six écrans et la popup de déblocage sont vérifiés en 1920×1080 et en émulation iPhone (ouverture, fermeture, achat, équipement, vente, réglages). Restent visibles : le logo, le menu et le chat de Roblox, comme dans le jeu de référence. Laissés pour après la V0 (GDD §16) : tuile Shop Robux, Lucky Slash, météo, récompense de biome de l'Index, « cinématiques rapides », coffre gratuit. Provisoire : icônes du HUD dessinées en code (`Config/Icons` accepte une image), aperçus de lames et d'animaux en blocs (étapes 9 et 9 bis), lame en main identique pour toutes les lames (étape 9 bis), interrupteur Musique sans musique (étape 11).

### Étape 9 — Art : animaux voxel
**Prompt :**
> Lis docs/03-art-bible.md section 4. Avec Ropilot et Blender, crée le pipeline voxel : un script Python Blender qui construit un animal à partir d'une description en couches de voxels, fusionne, supprime les faces internes, mappe les UV sur la texture-palette 32×32 partagée, découpe en pièces (Body, Head, 4 pattes, queue) et exporte. Commence par le Poussin, le Renard et le Lion solaire, puis montre-moi des captures sous 3 angles avant de faire les 21 autres. Ajoute les animations Idle, Walk, Hit, Roar, Spawn, et l'œuf recoloré aux couleurs de chaque espèce.

**En cours (11 déc.)** : animaux en briques à tenons (doc 03 §1), un par un et complets (modèle, marche, vie dans la base, mutations, œuf) ; objectif 8 par zone. Prairie : Poussin fait.

**Fini quand :** les 24 animaux sont reconnaissables en silhouette, < 1 500 triangles, animés, avec les variantes de mutation et leur œuf.

### Étape 9 bis — Lames et leurs VFX
**Prompt :**
> Lis docs/03-art-bible.md §4 bis, docs/05-bestiaire-economie.md §5 et docs/07-cinematique-vfx-sfx.md §3 bis. Modélise en low-poly lisse (art bible §4 bis) les lames 1 à 6 (Couteau de poche → Croc de Braise) avec Ropilot/Blender, montre-moi des captures avant de continuer (les autres lames sont modélisées par lots dans la foulée, mais restent hors du Blade Shop tant qu'elles ne sont pas `V0`). Puis crée les 5 couches de VFX de chaque lame (aura, traînée, arc, impact, technique signature) dans ReplicatedStorage/Assets/VFX/Blades, branche-les au CinematicController, crée les sets d'attaque Light et Katana (variantes aérienne pour le Sniper, lame lancée pour le Lancer, 4 paliers, et entraînement : 3 coups en boucle sur le mannequin, avec traînée et arc de la lame), modélise les 4 mannequins de la V0, et la mini-cinématique « nouvelle lame ». Vérifie que chaque lame est clairement plus impressionnante que la précédente et qu'aucune ne ressemble à une arme précise d'une œuvre existante.

**Avancement (10 déc.)** : les 25 lames sont modélisées et ont leur aura (en main et au Blade Shop). Restent la traînée, l'arc, l'impact et la technique signature de chaque lame, les sets d'attaque et la mini-cinématique « nouvelle lame ».

**Fini quand :** sur le mannequin, on reconnaît la lame équipée rien qu'à ses coups ; en enchaînant une capture de chaque palier avec chaque lame, la montée en puissance se sent nettement, un palier 4 donne un vrai moment « anime », et le Croc de Braise donne envie de l'acheter rien qu'en le voyant en main chez un autre joueur.

### Étape 10 — Art : environnement et éclairage
**Prompt :**
> Lis docs/03-art-bible.md sections 3, 5 et 6. Remplace la greybox du hub et des 3 biomes par des décors voxel (falaises en escalier avec rebord d'herbe, arches, 5 à 8 props par biome, sol en bandes), le Blade Shop et le PNJ Vente en voxel. Règle l'éclairage. Fais 6 captures (hub, plateforme, chaque biome, plot rempli) et auto-critique-les selon les règles anti-slop.

### Étape 11 — Game feel et sons
**Prompt :**
> Lis docs/07-cinematique-vfx-sfx.md sections 3 et 4. Produis les textures VFX manquantes avec Ropilot (style trait d'encre, palette du jeu), câble tous les sons listés (je te fournirai les IDs audio ; en attendant, crée le SoundController avec des emplacements nommés), et vérifie que chaque action du jeu a un retour son + mouvement + particule.

### Étape 12 — Tutoriel ✅ (16 déc. 2026, validé par Chouaib ; déroulé à jour dans docs/02 §15)
**Prompt :**
> Lis docs/02-gdd.md section 15. Implémente TutorialService et l'affichage des objectifs, le chemin lumineux au sol, la main qui pointe la jauge, la 1re capture forcée en Lancer (Poussin OR LARGE), la 2e en Sniper avec 3 animaux et une flèche sur le Renard, et la barre « Tutoriel terminé ! ». Teste avec un profil neuf.

**Fini quand :** un joueur neuf fait 2 captures en moins de 90 s sans lire autre chose que les objectifs.

### Étape 13 — Playtest et équilibrage
**Prompt :**
> Joue 15 minutes en simulant un joueur (playtest Ropilot), note le temps pour atteindre la Savane puis la Jungle, l'argent par minute et les moments où on attend sans rien faire. Propose des ajustements chiffrés dans les fichiers Config uniquement.

**Cibles (17 déc., doc 05 §12) :** Savane vers 5–6 min, Jungle vers 11–24 min, Désert vers 21–51 min selon qu'on s'entraîne beaucoup ou peu, jamais plus de 2 min sans achat possible. Pour comparer : Snipe atteint la Savane vers 6 min et la Jungle vers 8 min (vidéo coupée, doc 09 §4).

---

## Après la V0
~~Monétisation~~ (achats faits le 16 déc., doc 05 §9 ; restent la création des produits sur Roblox, un vrai achat de test et l'ouverture de la vente), refonte de la boutique et œuf exclusif, ~~météo~~ (faite le 16 déc., doc 02 §14), ~~animaux mystère~~ (faits le 16 déc., doc 02 §14), ~~classements~~ (faits le 16 déc., doc 02 §14), ~~coffre gratuit~~ et quêtes du jour (faits le 16 déc., doc 02 §12 et §14), ~~récompenses du jour~~ (faites le 16 déc., doc 02 §14), trails, biomes 4 à 6, annonces serveur, codes, miniature et icône du jeu.
