# BLOCK EXPRESS — Partie 4 : interface, plan de développement, livrables et publication

[Sommaire](README.md) · [Partie 1](GDD_1_MONDE_TRAIN_ECHOS.md) ·
[Partie 2](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) ·
[Partie 3](GDD_3_ARCHITECTURE_TECHNIQUE.md) · [Annexe budget polygones](ANNEXE_BUDGET_POLYGONES.md) ·
[Démo coffre](demo/README.md)

## 10. Interface utilisateur

**Design system.** Grille de 8 px, coins arrondis 12 px, panneaux crème et encre, accent corail, or
pour les raretés. Titres `FredokaOne`, corps `Gotham`. Cibles tactiles ≥ 44 px, texte ≥ 16 px mis à
l'échelle par `UIScale`, marges sûres via `GuiService:GetGuiInset`. Navigation gamepad :
`Selectable`, `SelectionGroup`, focus initial sur le bouton principal. Raccourcis PC : `Tab`
inventaire, `M` carte, `T` train, `B` bestiaire, `J` quêtes, `G` émotes, `Échap` menu. Mobile :
barre inférieure à 5 accès + bouton menu. Animations 150–220 ms (apparition, rebond léger), son
discret, animations désactivables. Transitions entre écrans sans rechargement.

**HUD permanent** : quête suivie (haut gauche), nom du biome et compte à rebours de départ, jauge de
soute, barre rapide (outil, appâts, scanner), bouton menu.

**Les 11 interfaces**

| Interface | Accès | Apparence et contenu | Boutons et fonctionnement |
| --- | --- | --- | --- |
| **Menu principal** | ☰ / `Échap` | Panneau « billet de train » : carte de profil (avatar, rang, XP, titre), heure de jeu | Boutons : Inventaire, Carte, Train, Bestiaire, Boutique, Quêtes, Paramètres, Inviter des amis, Fermer. N'interrompt pas la partie |
| **Inventaire** | `Tab` / HUD | Grille à 4 colonnes (3 sur mobile), onglets Ressources / Objets / Plans, barre de soute | Sélection → panneau de détail (description, usage) ; « Poser » pour appâts et graines ; tri ; Fermer |
| **Carte des biomes** | `M` / menu / tableau des départs | Carte illustrée : 5 nœuds reliés par une voie, état verrouillé/débloqué, aperçu ressources et Échos, conditions | « Choisir comme destination » (si débloqué et chef), « Voir les conditions » ; retour |
| **Interface du train** | `T` / Atelier / quai | 4 onglets : Locomotive (palier, stats, coût suivant), Wagons (emplacements, ordre, niveaux), Apparence (palettes, motifs, topper, décors), Exposition (socles) | « Améliorer », « Construire », « Monter/Descendre » (réordonner), « Appliquer » ; aperçu 3D à droite ; actions bloquées si le train roule |
| **Bestiaire** | `B` / menu | Pages par biome, grille de fiches : silhouette ou portrait, rareté, nom, appât, anecdote, badge chromatique, compteurs (ex. 7/25) | Filtres biome/rareté ; clic → fiche détaillée ; « Où le trouver ? » donne l'indice après découverte |
| **Boutique** | Menu / Prismes | 3 onglets : Cosmétiques, Pass, Saison ; cartes avec aperçu, prix en Robux, mention « aucun avantage de jeu » ; solde de Prismes | « Acheter » (prompt Roblox), « Équiper » ; état « Possédé » ; Fermer |
| **Quêtes** | `J` / notification | 3 onglets : Ligne, Biome, Quotidien ; cartes avec objectifs, barre de progression, récompenses | « Suivre » (affiche dans le HUD), « Réclamer » (activé quand terminé), « Tout réclamer » |
| **Paramètres** | Menu | Sections Audio, Graphismes, Commandes, Accessibilité, Langue | Curseurs (volumes), bascules (particules réduites, secousse caméra, animations UI), qualité Auto/Haute/Performance, langue FR/EN ; sauvegarde immédiate |
| **Notifications** | Automatique | Pile de 3 toasts en haut à droite (info, succès, alerte) ; bandeau central pour les grands événements | Disparition après 3–5 s, clic pour ouvrir l'écran concerné, bouton fermer ; file d'attente si plus de 3 |
| **Interface de récolte** | Approche d'un nœud | Prompt contextuel « Maintenir pour récolter » avec anneau de progression ; popup « +2 Bois de Sylve » ; jauge de résistance du nœud | Automatique sur PC, mobile et console ; la barre rapide permet de changer d'outil ou d'appât |
| **Interface d'amélioration** | Onglet Locomotive / Atelier | Liste des paliers et améliorations, comparaison « avant → après », coûts détaillés en icônes | « Améliorer » avec maintien 1,5 s puis confirmation pour les paliers ; animation de 3 s ; état verrouillé avec condition |

**Flux complémentaires** : le **Tableau des départs** (destination, bouton « Lancer le convoi »,
compte à rebours, liste des passagers, bouton « Rejoindre ») et l'**Écran de butin** (butin, XP,
découvertes, progression de quêtes, bouton « Continuer »).

## 11. Plan de développement

**Hypothèse d'équipe** : 1 développeur Luau + 1 artiste voxel/builder + le directeur de jeu à temps
partiel, avec agents IA pour le code, les tests et la documentation. Durées indicatives ; en solo,
multiplier par 1,8 à 2,2. **Total V1 : 24 à 30 semaines**, chantier des biomes 2 à 5 en parallèle.

| Phase | Durée | Livrable clé |
| --- | --- | --- |
| 1. Prototype jouable | 2–3 sem. | Boucle gare → train → île → récolte → retour |
| 2. Premier train | 2 sem. | Train complet sauvegardé, 7 voitures |
| 3. Premier biome | 3 sem. | Forêt géante complète + pipeline biomes |
| 4. Récolte et inventaire | 2–3 sem. | 20 ressources, soute, outils |
| 5. Créatures | 3 sem. | Système d'Échos + 10 créatures |
| 6. Progression et crafting | 2–3 sem. | Recettes, paliers, quêtes, déblocages |
| Chantier parallèle | 4–6 sem. | Biomes 2–5 + 15 Échos |
| 7. Multijoueur | 2–3 sem. | Convoi 8 joueurs, co-op, social |
| 8. Interface | 3 sem. | 11 écrans finaux, FR/EN, 3 entrées |
| 9. Optimisation | 2–3 sem. | Budgets tenus, robustesse, audit |
| 10. Publication | 1–2 sem. | Lancement public et suivi |

### Phase 1 — Prototype jouable (2–3 semaines)

- **Objectif** : valider le plaisir du trajet et du transport des joueurs dans le train, sur une
  boîte grise.
- **Tâches** : gare minimale, voie de 600 studs, île 64 × 64 en cubes, 3 nœuds, 1 coffre, HUD
  minimal, machine à états d'expédition v0, garde de remote minimale.
- **Objets** : locomotive 40 parties, 2 voitures, quai, île grise, 3 nœuds, 1 coffre, panneau
  (placeholders en couleur unie admis).
- **Scripts** : `Bootstrap.server`, `Bootstrap.client`, `RailPath`, `TrainMotion`,
  `TrainAssembler` v0, `ExpeditionService` v0, `HarvestService` v0, `IslandBuilder` v0,
  `RemoteGuard` v0, `TrainRideController` v0, HUD.
- **Dépendances** : infrastructure existante (Rojo, Lune, CI, `verify-project`).
- **Tests** : unités `RailPath` (longueur d'arc, continuité, positions des voitures) ; 2 clients en
  Studio à 60 studs/s avec 200 ms de latence ; chronométrage du parcours par 3 testeurs.
- **Critère de fin** : un joueur boucle gare → trajet → île → récolte → retour en moins de 5 min
  sans erreur ; personne ne tombe du train ; aucune confiance au client ; CI verte.

### Phase 2 — Premier train (2 semaines)

- **Objectif** : train complet, sauvegardé et personnalisable.
- **Tâches** : 4 modèles de voitures (locomotive, Maison, Stockage, Atelier) et intérieurs,
  assemblage depuis le profil, couleurs, paliers, quai de la gare, sauvegarde v1.
- **Objets** : locomotive T0, 3 wagons, intérieurs, quai, fanions (4 teintes par face ; budgets
  locomotive ≤ 2 500 tris, wagon ≤ 1 600 tris).
- **Scripts** : `ProfileTemplate`, `ProfileStoreAdapter`, `Migrations`, `TrainService`,
  `TrainAssembler`, `TrainMotion`, `TrainRideController`, `TrainScreen` v0, `CarEffects`.
- **Dépendances** : phase 1.
- **Tests** : aller-retour sauvegarde/chargement ; 8 joueurs, 7 voitures ; déconnexion du chef en
  trajet ; migration d'un profil de test ; marche dans toutes les voitures.
- **Critère de fin** : le train se reconstruit depuis le profil, roule avec 7 voitures et des
  joueurs debout dedans ; apparence et chargement persistent ; aucun test en échec.

### Phase 3 — Premier biome : Forêt géante (3 semaines)

- **Objectif** : tranche verticale complète et pipeline réutilisable pour les 4 autres biomes.
- **Tâches** : plan d'île conçu à la main, terrain voxel, 4 ressources, 2 coffres, secret (totems +
  voûte), événement Pluie de spores, ambiance lumineuse et sonore, quêtes 1 à 5.
- **Objets** : kit Forêt (~15 modèles : arbres géants, champignons, rochers, buissons, quai, coffres,
  totems, voûte, Graine de Sylve), particules, sons d'ambiance. Chaque modèle est détaillé en
  4 teintes par face et tient dans l'annexe budget de polygones.
- **Scripts** : `IslandBuilder`, `BiomeService`, `EnvironmentController`, `EventService` v0,
  `ChestService`, `SecretService`, `LootRules`, `QuestService` v0, `GameConfig`, `BiomeDefs` ;
  première version de `scripts/audit-assets.luau` et `tests/unit/AssetBudget.test.luau`.
- **Dépendances** : phases 1 et 2.
- **Tests** : unités `LootRules` et machine du secret ; budget île ≤ 25 000 triangles (plafond
  30 000) et manifeste d'assets validé ; 3 testeurs résolvent le secret sans guide en moins de
  4 min ; mesure i/s en émulation mobile Studio.
- **Critère de fin** : la Forêt se termine en 6–10 min, secret inclus ; l'événement se déclenche ;
  le script des 5 premières minutes passe ; budget de polygones respecté ; le pipeline est documenté
  pour les autres biomes.

### Phase 4 — Récolte et inventaire (2–3 semaines)

- **Objectif** : toutes les ressources, la soute et les outils.
- **Tâches** : 20 nœuds + rares + grandes veines, rendement et temps par outil, inventaire, soute,
  plafond et messages, barre rapide, persistance.
- **Objets** : 20 nœuds (60–150 tris), 5 nœuds rares (≤ 300 tris), 5 grandes veines (≤ 500 tris),
  3 maillets, 20 icônes (4 teintes par face).
- **Scripts** : `HarvestService`, `InventoryService`, `InventoryRules`, `HarvestRules`, `ItemDefs`,
  `InventoryController`, écran Inventaire.
- **Dépendances** : phase 3.
- **Tests** : unités ajout/retrait/plafond/débordement ; spam de prompts et distance refusés ;
  inventaire utilisable sur PC, mobile et gamepad.
- **Critère de fin** : les 20 ressources sont récoltables, la soute et la persistance fonctionnent,
  aucun test d'abus ne passe.

### Phase 5 — Créatures (3 semaines)

- **Objectif** : système complet d'Échos + 10 créatures (Forêt et Désert).
- **Tâches** : spawners par zone et par biome, appâts, apprivoisement, bestiaire, variantes
  chromatiques, Wagon Exposition, animations et VFX de rareté, 10 rigs.
- **Objets** : 10 rigs (commun ≤ 450 tris, rare ≤ 650, épique ≤ 1 000, légendaire ≤ 1 500 ; ≤ 4
  MeshParts, ≤ 25 parties, 4 teintes par face), 5 appâts, 2 appâts royaux, socles, auras, sons.
- **Scripts** : `CreatureService`, `BestiaryService`, `TameRules`, `CreatureDefs`,
  `CollectionRules`, `CreatureController`, `BestiaryController`, écran Bestiaire, `SpawnManager`.
- **Dépendances** : phases 3 et 4 (soute, appâts via crafting).
- **Tests** : simulation de 10 000 spawns (poids des raretés) ; règles d'apprivoisement ;
  persistance du bestiaire ; budget de 10 créatures actives (≤ 9 000 tris) ; animation de fête et
  chroma.
- **Critère de fin** : les 5 Échos de la Forêt sont découvrables et apprivoisables, dont le
  légendaire par le secret ; le bestiaire persiste ; l'Exposition affiche les Échos ; aucune
  régression de performance.

### Phase 6 — Progression et crafting (2–3 semaines)

- **Objectif** : boucle longue complète, de T0 à T5 et aux 5 biomes.
- **Tâches** : recettes, améliorations, XP et rangs, 12 quêtes de ligne, quêtes de biome et
  quotidiennes, récompenses quotidiennes, Jardin, déblocages par Noyau et billet, équilibrage.
- **Objets** : plans, billets, Noyaux, graines, coffres finaux, établi, parcelles.
- **Scripts** : `CraftingService`, `CraftRules`, `RecipeDefs`, `ProgressionService`,
  `ProgressionRules`, `QuestService`, `QuestRules`, `QuestDefs`, `DailyRewardService`,
  `GardenService`, `GardenRules`, `UpgradeScreen`, écran Quêtes.
- **Dépendances** : phases 4 et 5.
- **Tests** : atomicité du craft, double-clic, ingrédients manquants ; courbe d'XP ; idempotence des
  réclamations ; horloge simulée pour le quotidien et les quêtes journalières ; partie simulée
  complète jusqu'à T5 ; rythme validé par 5 testeurs.
- **Critère de fin** : un compte neuf atteint T5 et les 5 biomes uniquement par le jeu ; les
  12 quêtes sont terminables ; aucune impasse ; récompenses quotidiennes vérifiées.

### Chantier parallèle — Biomes 2 à 5 et 15 Échos (4–6 semaines, du milieu de la phase 4 à la phase 7)

- **Tâches** : appliquer le pipeline de la Forêt au Désert de cristal, au Royaume glacé, aux Îles
  célestes et au Monde volcanique ; 5 Échos par biome ; secrets ; événements ; coffres ; ambiances et
  sons ; plans d'îles.
- **Objets** : 4 kits de biome, 15 rigs, 4 quais, éléments interactifs propres (cristaux résonants,
  socles de givre, cloches, girouettes, vannes).
- **Dépendances** : phase 3 (pipeline), puis phase 5 (créatures) et phase 6 (recettes).
- **Tests** : budget de parties par île (≤ 25 000 tris, plafond 30 000) ; chaque secret résolu sans
  guide ; chaque événement déclenché ; validation de contenu (`scripts/validate-content.luau`).
- **Critère de fin** : 5 biomes complets, 25 Échos, 5 secrets, 5 événements, bestiaire 25/25,
  aucune référence manquante, tous les budgets de triangles respectés.

### Phase 7 — Multijoueur (2–3 semaines)

- **Objectif** : convoi à 8 joueurs et interactions sociales.
- **Tâches** : tableau des départs, embarquement, droits chef/passagers, bonus de convoi, compteurs
  coopératifs, émotes, coups de cœur, invitations, gestion des déconnexions, quais de la gare.
- **Objets** : 8 quais, fanions, panneaux, bulles d'émote.
- **Scripts** : `BoardingService`, `ExpeditionService` complet, `SocialService`, `EmoteController`,
  `EmotePlayed`, `RemoteGuard` final (coups de cœur dans `SocialService`).
- **Dépendances** : phases 2, 3, 5 et 6.
- **Tests** : 2, 4 et 8 clients ; départ du chef à chaque phase ; passager qui part ; arrivée en
  cours d'expédition ; isolation des profils ; spam de requêtes ; latence simulée.
- **Critère de fin** : 2 à 8 joueurs terminent une expédition ensemble sans erreur ; le départ du
  chef est géré ; les gains des passagers sont conservés ; toutes les interactions marchent sur les
  3 entrées.

### Phase 8 — Interface (3 semaines)

- **Objectif** : remplacer tous les prototypes par les 11 écrans finaux.
- **Tâches** : thème, composants, 11 écrans + tableau des départs + écran de butin, icônes,
  animations, sons d'UI, navigation gamepad, adaptation mobile, FR/EN, accessibilité.
- **Objets** : 45 icônes, logo, carte illustrée, sons d'UI.
- **Scripts** : `Theme`, composants, tous les `Screens/*`, contrôleurs finaux,
  `UILocalizationController`, chaînes FR/EN.
- **Dépendances** : phases 4 à 7 (toutes les données à afficher).
- **Tests** : matrice d'écrans (téléphone, tablette, 1080p, 4K), navigation gamepad seule, tactile
  seul, clavier seul ; aucun texte coupé en FR ou EN ; contraste vérifié ; test de compréhension
  avec 3 nouveaux joueurs.
- **Critère de fin** : les 11 écrans sont finaux, testés sur les 3 modes d'entrée, sans texte
  tronqué ni erreur ; aucun élément « placeholder ».

### Phase 9 — Optimisation et robustesse (2–3 semaines)

- **Objectif** : tenir les budgets et résister aux pannes.
- **Tâches** : profilage MicroProfiler et onglet Performance, budget de triangles et de textures
  (annexe), réglage du streaming, test d'endurance 8 joueurs (1 h), pannes DataStore simulées,
  `BindToClose`, reprise de verrou de session, audit d'exploits, fuites de connexions, tests mobile
  réels si possible.
- **Outils et scripts** : aucun nouveau système ; ajustements ciblés, instrumentation temporaire,
  `scripts/validate-content.luau`, `scripts/audit-assets.luau`.
- **Dépendances** : toutes les phases de contenu et d'interface.
- **Tests** : CPU serveur moyen < 8 ms ; construction d'île < 2 s ; mémoire mobile < 1 200 Mo ;
  scènes sous les plafonds de l'annexe (gare ≤ 100 000 tris mobile, exploration ≤ 120 000, voyage
  ≤ 90 000) ; 3 passes de QA complètes ; tests d'abus ; reprise après coupure.
- **Critère de fin** : tous les budgets sont respectés ou justifiés, aucun bug P0/P1 connu, toutes
  les vérifications automatiques sont vertes.

### Phase 10 — Publication (1–2 semaines)

- **Objectif** : lancement public maîtrisé.
- **Tâches** : test privé avec 10–20 joueurs, icônes et miniatures (3 variantes à comparer), fiche
  du jeu FR/EN, badges, questionnaire d'âge, création des passes et produits, achats de test,
  lancement, suivi 48 h, répétition du retour arrière.
- **Dépendances** : phase 9 validée.
- **Tests** : parcours d'achat de test, vérification des récompenses, test sur mobile et console,
  vérification de la sauvegarde après redéploiement.
- **Critère de fin** : jeu public, aucun bug P0 sur 48 h, indicateurs du tunnel des 5 premières
  minutes mesurés, retour arrière testé, sauvegarde de secours publiée.

**Définition de « terminé » pour chaque tâche** : PR relue, CI verte (StyLua, Selene, luau-lsp,
`verify-project`, tests unitaires, tests mock, build Rojo), tests ajoutés, budgets respectés,
documentation mise à jour, aucun secret, aucune publication automatique.

## 12. Livrables et plan de publication

### 12.1 Récapitulatif des livrables

| # | Livrable | Où le trouver |
| --- | --- | --- |
| 1 | Game Design Document complet | Parties 1 à 4 |
| 2 | Liste exhaustive des fonctionnalités | § 12.2 |
| 3 | Architecture détaillée des dossiers Studio | Partie 3, § 9.1 |
| 4 | Liste des modèles 3D à créer | Partie 3, § 9.9 |
| 5 | Liste des scripts nécessaires | Partie 3, § 9.8 |
| 6 | Système de progression complet | Partie 1 § 3 et 4.3 ; partie 2 § 6.4 et 6.5 |
| 7 | Description détaillée de chaque biome | Partie 1, § 3 |
| 8 | Roadmap de développement | Partie 4, § 11 |
| 9 | Stratégie d'optimisation | Partie 3 § 9.6 et 9.7 ; phase 9 ; [annexe](ANNEXE_BUDGET_POLYGONES.md) |
| 10 | Plan de publication Roblox | § 12.3 |
| 11 | Annexe budget de polygones | [ANNEXE_BUDGET_POLYGONES.md](ANNEXE_BUDGET_POLYGONES.md) |
| 12 | Démo comparative 1 / 2 / 4 / 16 teintes par face | [demo/README.md](demo/README.md) |

### 12.2 Liste exhaustive des fonctionnalités

**V1 (lancement)**

- 5 biomes (1 île chacun), 5 événements, 5 secrets majeurs, 10 coffres, 25 Échos + variantes
  chromatiques, 20 ressources + 5 Noyaux.
- Train personnel : 6 paliers de locomotive, 6 types de wagons, personnalisation (palettes, motifs,
  toppers, décors), 7 voitures maximum, déplacement cinématique, effets et sons.
- Récolte (maillet 3 paliers, nœuds, nœuds rares, grandes veines), inventaire et soute (max 550),
  crafting, améliorations, appâts, jardin.
- Progression : rangs 1–30, 12 quêtes de ligne, quêtes de biome, 3 quêtes quotidiennes, récompenses
  quotidiennes 7 jours, succès.
- Multijoueur 8 joueurs : convoi du chef, passagers, bonus de convoi, événements partagés, émotes,
  coups de cœur, invitations.
- Interface : 11 écrans, HUD, tableau des départs, écran de butin, FR/EN, PC/mobile/console.
- Sauvegarde verrouillée par session, achats cosmétiques Roblox uniquement.
- Outils : Rojo, Lune, CI, tests, `verify-project`, `validate-content`, `audit-assets`, budgets de
  polygones et règle des 4 teintes par voxel.

**V1.1 (2–3 mois après le lancement)**

- 2e île par biome (variantes de plans et de graines), 10 nouveaux Échos, nouveaux décors.
- Noms de train personnalisés filtrés, wagon personnel du passager, 12 joueurs si les mesures le
  permettent, 2 expéditions en parallèle si la performance suit.
- Nouvelles quêtes de biome, 2 nouveaux événements, rotation saisonnière.
- Succès publics et statistiques de collection.

**V2 (plus tard)**

- 1 à 2 nouveaux biomes (ex. Marais des Brumes, Cité Engloutie), saisons narratives, décorations
  libres par briques sur les wagons, échanges encadrés entre joueurs (si la sécurité suit), musée
  des convois.
- Mode « expédition longue » (2–3 îles d'affilée), classements cosmétiques.

**Hors périmètre (assumé)**

- Combat, PvP, énergie, pay-to-win, caisses aléatoires payantes, échanges en V1, construction libre
  en V1, UGC, quêtes vocales.

### 12.3 Plan de publication Roblox

**Avant lancement (J-14 à J-0)**

- Test privé avec 10–20 joueurs (amis et testeurs), recueil des retours sur les 5 premières minutes,
  l'équilibrage et les bugs.
- Fiche du jeu : titre « BLOCK EXPRESS », description FR/EN claire (train voxel, 5 mondes, 25 Échos,
  collection, co-op), genres, icônes et miniatures (3 variantes, testées auprès des testeurs).
- Badges : Première expédition, Secret de la Sylve, 5/5 Forêt, 25/25 Échos, T5, Premier coup de
  cœur reçu.
- Questionnaire d'âge et conformité aux règles Roblox ; aucune caisse aléatoire, aucun avantage
  payant.
- Création des passes et produits dans le tableau de bord Créateur ; achats de test ; vérification
  des reçus.
- Vérification technique : mobile, tablette, console (émulation), PC ; manette et tactile ;
  sauvegarde après redéploiement.
- Sécurité de publication : le pipeline existant est conservé — PR → CI →
  `prepare-deployment.yml` → `publish-production.yml` avec confirmation typée `PUBLISH-PRODUCTION`
  et approbation de l'environnement `production`. Aucune publication automatique. Une release de
  sauvegarde (`backup.yml`) est créée avant le lancement.

**Jour du lancement**

- Publication via le workflow manuel approuvé, puis passage en public.
- Surveillance renforcée pendant 48 h : erreurs, plantages, durée de session, tunnel des 5 premières
  minutes, échecs de sauvegarde.

**Après lancement**

- Hotfix sous 24–48 h pour tout bug P0 ; correctifs d'équilibrage hebdomadaires ; mise de contenu
  mensuelle ; saison toutes les 8–10 semaines.
- Suivi des indicateurs : taux de complétion de la première expédition ≥ 70 %, D1 ≥ 25 %, D7
  ≥ 10 %, session moyenne ≥ 12 min, sessions sans plantage ≥ 99 %, part des joueurs atteignant T1
  ≥ 40 % (objectifs internes à mesurer, pas des promesses).
- Retour arrière : version de place précédente conservée, redéploiement de l'artefact de release
  précédent par le pipeline, migrations de données toujours rétrocompatibles.

### 12.4 Risques principaux et parades

| Risque | Parade | Quand on le vérifie |
| --- | --- | --- |
| Transport des joueurs dans le train instable | Prototype cinématique + transport local, repli sur sièges | Phases 1 et 2 |
| Streaming : île pas prête à l'arrivée | `RequestStreamAroundAsync`, rayon 512, trajet de 20–35 s, zone unique | Phases 3 et 9 |
| Performance mobile insuffisante | Budgets de triangles par asset, un seul biome actif, pool d'effets, qualité Auto/Performance | Phases 3, 5 et 9 |
| Assets trop gourmands ou trop plats | 4 teintes par face (0 triangle en plus), atlas partagés, manifeste + audit en CI | Phase 3 et suite |
| Charge de contenu (5 biomes, 25 Échos) | Pipeline unique + chantier parallèle + kits réutilisables ; 1 île par biome en V1 | Phase 3 puis chantier parallèle |
| Perte ou corruption de données | ProfileStore, verrou de session, sauvegardes fréquentes, migrations testées, reçus idempotents | Phases 2 et 9 |
| Exploits et duplication | Tout serveur, aucune confiance client, tests d'abus, pas d'échange en V1 | Continu, audit en phase 9 |
| Solo pénalisé par le co-op | Tous les événements et secrets sont faisables seul ; le co-op donne seulement des bonus | Phases 3, 6 et 7 |
| Dépendance aux API Roblox et au téléversement d'assets | Sons et modèles de secours locaux ; assets créés tôt (phases 3–5) | Avant phase 8 |

### 12.5 Prochaine étape

1. Valider ce GDD : modèle de convoi (train du chef + passagers), chiffres d'équilibrage, noms des
   Échos.
2. Lancer la phase 1 : prototype gare → train → île → récolte → retour, avec le test prioritaire du
   transport des joueurs dans le train.
3. Mettre en place le manifeste d'assets et les contrôles de budgets (`scripts/audit-assets.luau`,
   `tests/unit/AssetBudget.test.luau`) dès la phase 3.

[Retour au sommaire](README.md)
