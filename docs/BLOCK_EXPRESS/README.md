# BLOCK EXPRESS — Conception complète (GDD, architecture, roadmap)

BLOCK EXPRESS est un jeu Roblox multijoueur cosy dans un univers entièrement voxel : chaque joueur
possède un train personnalisable qui voyage entre cinq mondes, explore des îles, récolte des
ressources, apprivoise des créatures (« Échos »), construit des wagons et améliore sa locomotive.

**Statut (24/12/2026)** : conception terminée, documentée et versionnée. **Phases 1 à 9 codées et
vérifiées automatiquement** dans la limite « sans PC » ; **62 tâches sur 84** sont cochées dans
[roadmap.html](roadmap.html). Livrés : prototype jouable, sauvegarde v1, assemblage du train,
île Forêt (secret, événement, quêtes), Échos et Laboratoire, crafting, progression, jardin,
quotidien, Bestiaire, **phase 4 récolte et inventaire** (20 nœuds, 5 nœuds rares, **5 grandes
veines co-op**, maillets T0 1,2 s / T1 0,9 s / T2 0,7 s avec +1 ressource sur 3, soute 150–550,
inventaire et barre rapide, tests ; voir [HARVEST_RULES.md](HARVEST_RULES.md)), **phase 7
multijoueur** (tableau des départs, convoi 8 joueurs, bonus +5 %/passager plafonné à +25 %,
droits chef/passagers, émotes, coups de cœur, invitations, déconnexions, 8 quais, `RemoteGuard`
final ; voir [PHASE7_MULTIPLAYER.md](PHASE7_MULTIPLAYER.md)), **phase 8 interface** (thème,
7 écrans finaux + 4 écrans historiques intégrés, HUD, notifications, réglages FR/EN persistants,
boutique, tableau des départs, butin automatique, 45 icônes SVG + logo + carte ; voir
[PHASE8_UI.md](PHASE8_UI.md)), **phase 9 optimisation et robustesse** pour sa partie
automatisable (budgets de triangles/textures et streaming 256/1024, 12 PNG procéduraux,
endurance 8 joueurs 1 h simulée, pannes DataStore, `BindToClose`, reprise de verrou, audit
d'exploits et fuites, `validate-content` et `audit-assets` ; voir
[PHASE9_ROBUSTESSE.md](PHASE9_ROBUSTESSE.md)) et les **biomes 2 à 5** (Désert de cristal, Royaume
glacé, Îles célestes, Monde volcanique : îles 160 × 160, kits, 4 ressources et 2 coffres par
biome, secret et événement, 25 Échos au total, cloches et ponts de nuages, carte à 5 nœuds,
bestiaire 25/25 ; voir [BIOMES_2_5.md](BIOMES_2_5.md)). **Il reste 22 tâches ouvertes**, toutes
bloquées sans PC/Studio/appareils/joueurs : imports et uploads Roblox, tests visuels réels,
matrice d'entrées, test de compréhension avec 3 nouveaux joueurs, MicroProfiler/Performance,
mesures CPU/mémoire mobile, 3 passes de QA, tests à 3/5 testeurs et phase 10 (publication).
Tout est préparé pour le PC dans [GUIDE_TEST_STUDIO.md](GUIDE_TEST_STUDIO.md) et
[ETAT_FINAL.md](ETAT_FINAL.md).

## Sommaire

| Document | Contenu |
| --- | --- |
| [Partie 1 — Monde, train et Échos](GDD_1_MONDE_TRAIN_ECHOS.md) | §1 Concept, §2 Direction artistique et audio, §3 Les cinq biomes, §4 Le train, §5 Les Échos |
| [Partie 2 — Gameplay, multijoueur, monétisation](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) | §6 Gameplay (récolte, inventaire, crafting, progression, quêtes, coffres, événements, quotidien, social, sauvegarde), §7 Multijoueur, §8 Monétisation |
| [Partie 3 — Architecture technique](GDD_3_ARCHITECTURE_TECHNIQUE.md) | §9 Organisation Studio, serveur/client, remotes, DataStore, sécurité, budgets, streaming, scripts, modèles |
| [Partie 4 — Interface, phases, publication](GDD_4_UI_PHASES_PUBLICATION.md) | §10 Interface, §11 Plan de développement en 10 phases, §12 Livrables et plan de publication |
| [Annexe — Budget de polygones](ANNEXE_BUDGET_POLYGONES.md) | Triangles par asset et par scène, technique des 4 teintes par voxel, palettes, atlas, contrôle |
| [Pipeline d'assets — GeoMeshy (Rhai)](PIPELINE_ASSETS.md) | Source Rhai → GLB du coffre, script de rebuild, réglages d'import Studio |
| [Modèles voxel GeoMeshy — galerie et audit](MODELES_VOXEL.html) | 127 modèles refaits (Rhai → GLB + aperçus), manifeste, budgets, limites ; guide et audit dans [MODELES_VOXEL.md](MODELES_VOXEL.md) |
| [Démo — Coffre voxel 1 / 2 / 4 / 16 teintes](demo/README.md) | Comparaison rendue : 1 couleur, 2 teintes, 4 teintes, 16 teintes par face, référence haute densité |
| [Phase 1 — Prototype jouable](PHASE_1_PROTOTYPE.md) | Boucle gare → trajet → île → récolte → retour : code, commandes, limites, test Studio |
| [Sauvegarde v1 — Profils (phase 2)](SAVE_V1.md) | ProfileTemplate, Migrations, ProfileStoreAdapter, TrainService, ProfileStore Wally, tests |
| [Assemblage du train — Profils (phase 2)](TRAIN_ASSEMBLY.md) | TrainRules, TrainAssembler depuis le profil, paliers, couleurs, plan des voitures, tests |
| [Client train — TrainScreen v0, CarEffects, 7 véhicules (phase 2)](TRAIN_CLIENT.md) | Panneau train, effets vapeur/poussière/roues, contrôleur de trajet 7 véhicules, déconnexion du chef, tests |
| [Quai de la gare (phase 2)](STATION_QUAY.md) | Modèle Quay (tablier, bandeau, fanion, panneau, lampadaires, banc), attributs, test headless |
| [Règles de récolte, soute et trajet](HARVEST_RULES.md) | Rendement par palier, capacité de soute 150–550, surplus perdu, vitesse effective, grandes veines co-op, maillets T0/T1/T2, tests |
| [Île Forêt — plan, terrain, ressources, coffres (phase 3)](FOREST_ISLAND.md) | BiomeDefs, plan 160 × 160, 4 ressources, 2 coffres, LootRules, budget d'île, tests |
| [Forêt — secret et événement Pluie de spores (phase 3)](FOREST_SECRET_EVENT.md) | Totems/voûte/Moussarbre, EventRules/EventService, ambiance par attributs, tests |
| [Forêt — quêtes de ligne 1 à 5 (phase 3)](FOREST_QUESTS.md) | QuestDefs/QuestRules/QuestService, événements serveur, récompenses, claims idempotents |
| [Phase 6 — progression, crafting, quêtes, jardin et quotidien](PHASE6_PROGRESSION.md) | 35 recettes, XP/rangs, 12 quêtes + secondaires + quotidiennes, Jardin, récompenses quotidiennes, UpgradeScreen, Bestiaire dédié, tests |
| [Phase 7 — multijoueur, convoi et social](PHASE7_MULTIPLAYER.md) | 8 quais, tableau des départs, embarquement 30 s/immédiat, bonus +5 %/passager plafonné +25 %, droits, compteurs coopératifs, émotes, cœurs, invitations, RemoteGuard final, tests |
| [Phase 8 — interface finale](PHASE8_UI.md) | Thème, composants, 7 nouveaux écrans + 4 historiques intégrés, HUD, notifications, UIService, réglages FR/EN persistants, boutique, départs, butin automatique, 45 icônes SVG + logo + carte, tests matrice 4 profils |
| [Phase 9 — optimisation et robustesse](PHASE9_ROBUSTESSE.md) | Streaming et budgets, textures § 7, endurance 8 joueurs, pannes DataStore, reprise de verrou, audit d'exploits et fuites, validate-content, audit-assets |
| [Biomes 2 à 5](BIOMES_2_5.md) | Désert, Royaume glacé, Îles célestes, Monde volcanique : plans, kits, ressources, secrets, événements, butins, Échos, cloches, ambiances, tests |
| [Guide de test Studio et préparation PC](GUIDE_TEST_STUDIO.md) | Imports/coffre GLB, upload des 25 WAV, 45 icônes SVG + logo/carte, 12 textures PNG, checklist des 3 passes de QA, préparation phase 10 |
| [État final du projet](ETAT_FINAL.md) | Tableau de bord 62/84 tâches, livrables, vérifications, assets prêts, tâches bloquées sans PC, limites connues |
| [Étagère du développement](roadmap.html) | Page HTML : toutes les tâches restantes sur des étagères, livres cliquables et cases à cocher |

## Décisions de cadrage (V1)

| Sujet | Choix | Raison |
| --- | --- | --- |
| Plateforme | 1 expérience Roblox, PC / mobile / console | Roblox gère les trois entrées ; l'UI s'adapte |
| Serveur | 8 joueurs maximum en V1 | Performance des îles et du train ; 12 joueurs en V1.1 après mesures |
| Monde | 1 place unique avec `StreamingEnabled` : gare centrale + 5 zones-biomes éloignées | Voyage sans téléportation, les joueurs restent ensemble |
| Train | Chaque joueur possède son train ; il invite jusqu'à 7 passagers | Simple à sauvegarder et à équilibrer ; le train du chef sert à tous |
| Ton | Aventure cosy, sans combat, sans énergie, sans pay-to-win | Adapté à tous publics, solo possible, co-op valorisé |
| V1 | 5 biomes (1 île chacun), 25 Échos, 6 wagons, 6 paliers de locomotive, 20 ressources, 12 quêtes de ligne, 5 événements, 5 secrets majeurs | Contenu complet mais maîtrisé |
| Assets | Voxels de 4 studs ; **4 teintes par face** (0 triangle en plus) ; budgets de triangles par asset | Beaucoup de détail perçu pour peu de polygones |
| Après V1 | 2e île par biome, Échos supplémentaires, décoration libre, échanges | Mises à jour mensuelles |

## Budgets et couleurs : l'essentiel

- **Détail par la couleur** : chaque face de voxel (1 quad = 2 triangles) reçoit une tuile 2 × 2 de
  4 teintes (clair, base, foncé, très foncé) prise dans un atlas (`SurfaceAppearance`, `ColorMap`,
  `ResamplerMode = Pixelated`). Une face montre ainsi 4 sous-blocs de 2 studs : ×4 de détail perçu,
  0 triangle ajouté. 4 teintes par défaut ; 2 teintes tolérées pour les petits décors ≤ 80 triangles ;
  1 couleur réservée aux placeholders.
- **Budgets triangles (extraits)** : île 25 000 triangles visés (plafond 30 000) ; convoi de
  7 voitures 9 500 (plafond 12 000) ; Écho 300 à 1 500 selon la rareté ; coffre 150 (plafond 350) ;
  scène d'exploration 55 000 visés, plafond 120 000 sur mobile. Détail complet dans
  [l'annexe](ANNEXE_BUDGET_POLYGONES.md).
- **Preuve par la démo** : le coffre tient en 144 triangles dans toutes les variantes ; avec
  4 teintes par face il affiche 288 zones perçues, avec 16 teintes 1 152 zones perçues (0,125
  triangle par zone), contre 576 triangles pour la même finesse réelle avec des voxels de 2 studs
  ([démo](demo/README.md)).

## Outillage du dépôt

Le dépôt fournit déjà l'infrastructure Roblox cloud (Rojo, Lune, Selene, StyLua, luau-lsp, Wally,
CI GitHub Actions, `verify-project`, tests, sauvegardes et publication manuelle approuvée). Voir
[`docs/DEVELOPMENT.md`](../DEVELOPMENT.md), [`docs/CI_CD.md`](../CI_CD.md),
[`docs/SETUP.md`](../SETUP.md) et [`docs/TESTING.md`](../TESTING.md). Sculta (modélisation 3D
headless) est documenté dans [`.agents/skills/sculta/SKILL.md`](../../.agents/skills/sculta/SKILL.md).
Les assets 3D du jeu passent par **GeoMeshy en Rhai** : source `assets/BLOCK_EXPRESS/chest/chest.rhai`,
GLB suivi `assets/BLOCK_EXPRESS/chest/chest.glb`, rebuild avec `lune run scripts/build-asset.luau`,
manifeste `assets/assets-budget.json` et audit `lune run scripts/audit-assets.luau`
(voir [PIPELINE_ASSETS.md](PIPELINE_ASSETS.md)).

## Prochaine étape

1. Tester la phase 1 dans Roblox Studio avec `build/place.rbxl` : boucle complète et test
   « 2 clients dans le train » (voir [PHASE_1_PROTOTYPE.md](PHASE_1_PROTOTYPE.md)).
2. Valider les points de game design : modèle du convoi (train du chef + passagers), chiffres
   d'équilibrage, noms des Échos.
3. ~~Manifeste d'assets, `scripts/audit-assets.luau` et `tests/unit/AssetBudget.test.luau`~~ :
   faits (manifeste `assets/assets-budget.json`, audit en CI, 10 tests unitaires). Il reste à
   déclarer les scènes dans `scenes` quand la génération de carte existera (phase 3).
4. ~~Phase 2 faisable sans PC : modèles procéduraux (locomotive, Maison, Atelier, Stockage), quai
   de la gare, TrainScreen v0, CarEffects, TrainRideController 7 véhicules, tests 8 joueurs /
   déconnexion du chef / marche dans les voitures~~ : fait (6/6 tâches phase 2 cochées). Restent
   le test Studio réel (bloqué sans PC), l'audio, les actions de TrainScreen et les statistiques
   branchées sur la récolte, la soute et le trajet.
5. Passer aux phases suivantes du GDD (partie 4, §11) une fois la phase 1 validée en jeu.
